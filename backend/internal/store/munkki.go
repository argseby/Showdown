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
	// RecapKey is what recaps are encrypted with. Only the phone has it too.
	RecapKey string
	// Trouble is "gone" once Munkki no longer knows the connection.
	Trouble   string
	CreatedAt int64
}

// MunkkiEventRow is one recap on its way to Munkki.
type MunkkiEventRow struct {
	ID        string
	AccountID string
	Kind      string
	// Data is the recap as JSON, not encrypted yet.
	Data     []byte
	At       int64
	Attempts int
	// Secret and RecapKey are the connection's, filled in by DueMunkkiEvents.
	Secret   string
	RecapKey string
}

// SaveMunkkiLink connects a profile, in place of whatever it had. Recaps
// still waiting for the connection before go with it.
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
		`INSERT INTO account_munkki_links (account_id, secret, recap_key, trouble, created_at) VALUES (?, ?, ?, ?, ?)`,
		l.AccountID, l.Secret, l.RecapKey, l.Trouble, l.CreatedAt); err != nil {
		return fmt.Errorf("save munkki link: %w", err)
	}
	return tx.Commit()
}

// MunkkiLink loads one profile's connection.
func (s *Store) MunkkiLink(ctx context.Context, accountID string) (MunkkiLinkRow, error) {
	var l MunkkiLinkRow
	err := s.db.QueryRowContext(ctx,
		`SELECT account_id, secret, recap_key, trouble, created_at FROM account_munkki_links WHERE account_id = ?`, accountID).
		Scan(&l.AccountID, &l.Secret, &l.RecapKey, &l.Trouble, &l.CreatedAt)
	if errors.Is(err, sql.ErrNoRows) {
		return MunkkiLinkRow{}, ErrNotFound
	}
	if err != nil {
		return MunkkiLinkRow{}, fmt.Errorf("munkki link: %w", err)
	}
	return l, nil
}

// DeleteMunkkiLink forgets a connection and the recaps waiting for it.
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

// RecapTableRow is a table with finished rounds that are in no recap yet.
type RecapTableRow struct {
	TableID string
	Variant string
	// RecapRound is the last round that is in one.
	RecapRound int
	// LastHand is the number of the last hand dealt, LastDealt when that was.
	LastHand  int
	LastDealt int64
}

const recapTables = `
	SELECT t.id, s.variant, t.recap_round,
		COALESCE((SELECT MAX(number) FROM hands WHERE table_id = t.id), 0),
		COALESCE((SELECT MAX(started_at) FROM hands WHERE table_id = t.id), 0)
	FROM tables t JOIN table_settings s ON s.table_id = t.id
	WHERE EXISTS (SELECT 1 FROM round_standings r WHERE r.table_id = t.id AND r.round_index > t.recap_round)`

// RecapTables lists the tables that have something to recap; one table only
// when tableID is given.
func (s *Store) RecapTables(ctx context.Context, tableID string) ([]RecapTableRow, error) {
	query, args := recapTables, []any{}
	if tableID != "" {
		query, args = query+` AND t.id = ?`, append(args, tableID)
	}
	rows, err := s.db.QueryContext(ctx, query, args...)
	if err != nil {
		return nil, fmt.Errorf("recap tables: %w", err)
	}
	defer func() { _ = rows.Close() }()
	var out []RecapTableRow
	for rows.Next() {
		var r RecapTableRow
		if err := rows.Scan(&r.TableID, &r.Variant, &r.RecapRound, &r.LastHand, &r.LastDealt); err != nil {
			return nil, fmt.Errorf("recap tables: %w", err)
		}
		out = append(out, r)
	}
	return out, rows.Err()
}

// FinishedHands returns the hands first to last of a table that were played
// to their end, in order.
func (s *Store) FinishedHands(ctx context.Context, tableID string, first, last int) ([]HandRow, error) {
	rows, err := s.db.QueryContext(ctx, `
		SELECT number, started_at, events, results FROM hands
		WHERE table_id = ? AND number BETWEEN ? AND ? AND voided = 0 AND results IS NOT NULL
		ORDER BY number`, tableID, first, last)
	if err != nil {
		return nil, fmt.Errorf("finished hands: %w", err)
	}
	defer func() { _ = rows.Close() }()
	var out []HandRow
	for rows.Next() {
		h := HandRow{TableID: tableID}
		if err := rows.Scan(&h.Number, &h.StartedAt, &h.Events, &h.Results); err != nil {
			return nil, fmt.Errorf("finished hands: %w", err)
		}
		out = append(out, h)
	}
	return out, rows.Err()
}

// TableHandResults returns what signed-in players did in the hands first to
// last of a table, in order.
func (s *Store) TableHandResults(ctx context.Context, tableID string, first, last int) ([]HandResultRow, error) {
	rows, err := s.db.QueryContext(ctx, `
		SELECT account_id, hand_number, net, won, folded, showdown, description, best_cards
		FROM hand_results WHERE table_id = ? AND hand_number BETWEEN ? AND ?
		ORDER BY hand_number, id`, tableID, first, last)
	if err != nil {
		return nil, fmt.Errorf("table hand results: %w", err)
	}
	defer func() { _ = rows.Close() }()
	var out []HandResultRow
	for rows.Next() {
		r := HandResultRow{TableID: tableID}
		if err := rows.Scan(&r.AccountID, &r.HandNumber, &r.Net, &r.Won, &r.Folded, &r.Showdown,
			&r.Description, &r.BestCards); err != nil {
			return nil, fmt.Errorf("table hand results: %w", err)
		}
		out = append(out, r)
	}
	return out, rows.Err()
}

// QueueRecaps keeps recaps to be sent, for the profiles that have a working
// connection (everybody else's are not written at all), and notes that the
// table's rounds up to round are told. Both or neither: a crash in between
// would tell an evening twice, or never.
func (s *Store) QueueRecaps(ctx context.Context, tableID string, round int, rows []MunkkiEventRow) error {
	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return fmt.Errorf("queue recaps: %w", err)
	}
	defer func() { _ = tx.Rollback() }()
	for _, r := range rows {
		if _, err := tx.ExecContext(ctx, `
			INSERT INTO munkki_events (id, account_id, kind, data, at, next_at)
			SELECT ?, account_id, ?, ?, ?, ? FROM account_munkki_links
			WHERE account_id = ? AND trouble = ''`,
			r.ID, r.Kind, string(r.Data), r.At, r.At, r.AccountID); err != nil {
			return fmt.Errorf("queue recap: %w", err)
		}
	}
	if _, err := tx.ExecContext(ctx,
		`UPDATE tables SET recap_round = ? WHERE id = ? AND recap_round < ?`, round, tableID, round); err != nil {
		return fmt.Errorf("note recap: %w", err)
	}
	return tx.Commit()
}

// DueMunkkiEvents lists the recaps to send now, oldest first.
func (s *Store) DueMunkkiEvents(ctx context.Context, now int64, limit int) ([]MunkkiEventRow, error) {
	rows, err := s.db.QueryContext(ctx, `
		SELECT e.id, e.account_id, e.kind, e.data, e.at, e.attempts, l.secret, l.recap_key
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
		if err := rows.Scan(&r.ID, &r.AccountID, &r.Kind, &r.Data, &r.At, &r.Attempts, &r.Secret, &r.RecapKey); err != nil {
			return nil, fmt.Errorf("due munkki events: %w", err)
		}
		out = append(out, r)
	}
	return out, rows.Err()
}

// CountMunkkiEvents is how many of a profile's recaps are still waiting.
func (s *Store) CountMunkkiEvents(ctx context.Context, accountID string) (int, error) {
	var n int
	if err := s.db.QueryRowContext(ctx,
		`SELECT COUNT(*) FROM munkki_events WHERE account_id = ?`, accountID).Scan(&n); err != nil {
		return 0, fmt.Errorf("count munkki events: %w", err)
	}
	return n, nil
}

// DeleteMunkkiEvent forgets a recap that has arrived, or never will.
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

// ExpireMunkkiEvents drops the recaps from before the cutoff and says how many.
func (s *Store) ExpireMunkkiEvents(ctx context.Context, cutoff int64) (int64, error) {
	res, err := s.db.ExecContext(ctx, `DELETE FROM munkki_events WHERE at < ?`, cutoff)
	if err != nil {
		return 0, fmt.Errorf("expire munkki events: %w", err)
	}
	return res.RowsAffected()
}
