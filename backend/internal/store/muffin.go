package store

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
)

// MuffinLinkRow is a profile that Muffin may be told about.
type MuffinLinkRow struct {
	AccountID   string
	DisplayName string
	AskedAt     int64
}

// SaveMuffinLink notes that a code was handed out for a profile.
func (s *Store) SaveMuffinLink(ctx context.Context, accountID string, askedAt int64) error {
	if _, err := s.db.ExecContext(ctx,
		`INSERT INTO account_muffin_links (account_id, asked_at) VALUES (?, ?)
		 ON CONFLICT (account_id) DO UPDATE SET asked_at = excluded.asked_at`, accountID, askedAt); err != nil {
		return fmt.Errorf("save muffin link: %w", err)
	}
	return nil
}

const muffinLinkQuery = `SELECT l.account_id, a.display_name, l.asked_at
	FROM account_muffin_links l JOIN accounts a ON a.id = l.account_id`

// MuffinLink loads one profile's row, or ErrNotFound.
func (s *Store) MuffinLink(ctx context.Context, accountID string) (MuffinLinkRow, error) {
	var l MuffinLinkRow
	err := s.db.QueryRowContext(ctx, muffinLinkQuery+` WHERE l.account_id = ?`, accountID).
		Scan(&l.AccountID, &l.DisplayName, &l.AskedAt)
	if errors.Is(err, sql.ErrNoRows) {
		return MuffinLinkRow{}, ErrNotFound
	}
	if err != nil {
		return MuffinLinkRow{}, fmt.Errorf("muffin link: %w", err)
	}
	return l, nil
}

// MuffinLinks loads all of them.
func (s *Store) MuffinLinks(ctx context.Context) ([]MuffinLinkRow, error) {
	rows, err := s.db.QueryContext(ctx, muffinLinkQuery+` ORDER BY l.account_id`)
	if err != nil {
		return nil, fmt.Errorf("muffin links: %w", err)
	}
	defer func() { _ = rows.Close() }()
	var out []MuffinLinkRow
	for rows.Next() {
		var l MuffinLinkRow
		if err := rows.Scan(&l.AccountID, &l.DisplayName, &l.AskedAt); err != nil {
			return nil, fmt.Errorf("muffin links: %w", err)
		}
		out = append(out, l)
	}
	return out, rows.Err()
}

// DeleteMuffinLink forgets that a profile may be connected.
func (s *Store) DeleteMuffinLink(ctx context.Context, accountID string) error {
	if _, err := s.db.ExecContext(ctx, `DELETE FROM account_muffin_links WHERE account_id = ?`, accountID); err != nil {
		return fmt.Errorf("delete muffin link: %w", err)
	}
	return nil
}
