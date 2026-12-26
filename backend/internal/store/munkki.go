package store

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
)

// MunkkiLinkRow is one profile's connection to their Munkki account.
type MunkkiLinkRow struct {
	AccountID string
	Secret    string
	// Trouble is "gone" once Munkki no longer knows the connection.
	Trouble   string
	CreatedAt int64
}

// MunkkiEventRow is one win on its way to Munkki.
type MunkkiEventRow struct {
	ID        string
	AccountID string
	Kind      string
	// Data is the event's own fields, as JSON.
	Data     []byte
	At       int64
	Attempts int
	// Secret is the connection's, filled in by DueMunkkiEvents.
	Secret string
}

// SaveMunkkiLink connects a profile, in place of whatever it had. Wins still
// waiting for the connection before go with it.
func (s *Store) SaveMunkkiLink(ctx context.Context, l MunkkiLinkRow) error {
	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return fmt.Errorf("save munkki link: %w", err)
	}
	defer func() { _ = tx.Rollback() }()
	if _, err := tx.ExecContext(ctx, `DELETE FROM account_munkki_links WHERE account_id = ?`, l.AccountID); err != nil {
		return fmt.Errorf("replace munkki link: %w", err)
	}
	if _, err := tx.ExecContext(ctx,
		`INSERT INTO account_munkki_links (account_id, secret, trouble, created_at) VALUES (?, ?, ?, ?)`,
		l.AccountID, l.Secret, l.Trouble, l.CreatedAt); err != nil {
		return fmt.Errorf("save munkki link: %w", err)
	}
	return tx.Commit()
}

// MunkkiLink loads one profile's connection.
func (s *Store) MunkkiLink(ctx context.Context, accountID string) (MunkkiLinkRow, error) {
	var l MunkkiLinkRow
	err := s.db.QueryRowContext(ctx,
		`SELECT account_id, secret, trouble, created_at FROM account_munkki_links WHERE account_id = ?`, accountID).
		Scan(&l.AccountID, &l.Secret, &l.Trouble, &l.CreatedAt)
	if errors.Is(err, sql.ErrNoRows) {
		return MunkkiLinkRow{}, ErrNotFound
	}
	if err != nil {
		return MunkkiLinkRow{}, fmt.Errorf("munkki link: %w", err)
	}
	return l, nil
}

// DeleteMunkkiLink forgets a connection and the wins waiting for it.
func (s *Store) DeleteMunkkiLink(ctx context.Context, accountID string) error {
	if _, err := s.db.ExecContext(ctx, `DELETE FROM account_munkki_links WHERE account_id = ?`, accountID); err != nil {
		return fmt.Errorf("delete munkki link: %w", err)
	}
	return nil
}

// EndMunkkiLink records that Munkki no longer knows a connection and drops
// what was waiting for it. The secret says which connection was meant: one
// the player has made since is left alone.
func (s *Store) EndMunkkiLink(ctx context.Context, accountID, secret string) error {
	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return fmt.Errorf("end munkki link: %w", err)
	}
	defer func() { _ = tx.Rollback() }()
	res, err := tx.ExecContext(ctx,
		`UPDATE account_munkki_links SET trouble = 'gone' WHERE account_id = ? AND secret = ?`, accountID, secret)
	if err != nil {
		return fmt.Errorf("end munkki link: %w", err)
	}
	if n, err := res.RowsAffected(); err != nil || n == 0 {
		return err
	}
	if _, err := tx.ExecContext(ctx, `DELETE FROM munkki_events WHERE account_id = ?`, accountID); err != nil {
		return fmt.Errorf("drop munkki events: %w", err)
	}
	return tx.Commit()
}

// QueueMunkkiEvents keeps wins to be sent, for the profiles that have a
// working connection; everybody else's are not written at all. An event that
// is there already stays as it is, so a repeated call adds nothing.
func (s *Store) QueueMunkkiEvents(ctx context.Context, rows []MunkkiEventRow) error {
	if len(rows) == 0 {
		return nil
	}
	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return fmt.Errorf("queue munkki events: %w", err)
	}
	defer func() { _ = tx.Rollback() }()
	for _, r := range rows {
		if _, err := tx.ExecContext(ctx, `
			INSERT INTO munkki_events (id, account_id, kind, data, at, next_at)
			SELECT ?, account_id, ?, ?, ?, ? FROM account_munkki_links
			WHERE account_id = ? AND trouble = ''
			ON CONFLICT(id) DO NOTHING`,
			r.ID, r.Kind, string(r.Data), r.At, r.At, r.AccountID); err != nil {
			return fmt.Errorf("queue munkki event: %w", err)
		}
	}
	return tx.Commit()
}

// DueMunkkiEvents lists the wins to send now, oldest first.
func (s *Store) DueMunkkiEvents(ctx context.Context, now int64, limit int) ([]MunkkiEventRow, error) {
	rows, err := s.db.QueryContext(ctx, `
		SELECT e.id, e.account_id, e.kind, e.data, e.at, e.attempts, l.secret
		FROM munkki_events e JOIN account_munkki_links l ON l.account_id = e.account_id
		WHERE e.next_at <= ? AND l.trouble = ''
		ORDER BY e.at, e.id LIMIT ?`, now, limit)
	if err != nil {
		return nil, fmt.Errorf("due munkki events: %w", err)
	}
	defer func() { _ = rows.Close() }()
	var out []MunkkiEventRow
	for rows.Next() {
		var r MunkkiEventRow
		if err := rows.Scan(&r.ID, &r.AccountID, &r.Kind, &r.Data, &r.At, &r.Attempts, &r.Secret); err != nil {
			return nil, fmt.Errorf("due munkki events: %w", err)
		}
		out = append(out, r)
	}
	return out, rows.Err()
}

// CountMunkkiEvents is how many of a profile's wins are still waiting.
func (s *Store) CountMunkkiEvents(ctx context.Context, accountID string) (int, error) {
	var n int
	if err := s.db.QueryRowContext(ctx,
		`SELECT COUNT(*) FROM munkki_events WHERE account_id = ?`, accountID).Scan(&n); err != nil {
		return 0, fmt.Errorf("count munkki events: %w", err)
	}
	return n, nil
}

// DeleteMunkkiEvent forgets a win that has arrived, or never will.
func (s *Store) DeleteMunkkiEvent(ctx context.Context, id string) error {
	if _, err := s.db.ExecContext(ctx, `DELETE FROM munkki_events WHERE id = ?`, id); err != nil {
		return fmt.Errorf("delete munkki event: %w", err)
	}
	return nil
}

// PostponeMunkkiEvent counts a failed attempt and says when to try again.
func (s *Store) PostponeMunkkiEvent(ctx context.Context, id string, next int64) error {
	if _, err := s.db.ExecContext(ctx,
		`UPDATE munkki_events SET attempts = attempts + 1, next_at = ? WHERE id = ?`, next, id); err != nil {
		return fmt.Errorf("postpone munkki event: %w", err)
	}
	return nil
}

// ExpireMunkkiEvents drops the wins from before the cutoff and says how many.
func (s *Store) ExpireMunkkiEvents(ctx context.Context, cutoff int64) (int64, error) {
	res, err := s.db.ExecContext(ctx, `DELETE FROM munkki_events WHERE at < ?`, cutoff)
	if err != nil {
		return 0, fmt.Errorf("expire munkki events: %w", err)
	}
	return res.RowsAffected()
}
