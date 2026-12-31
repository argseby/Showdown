package store

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"strings"
)

// ErrNotFound is returned when a row does not exist.
var ErrNotFound = errors.New("store: not found")

func nullInt(v int64) any {
	if v == 0 {
		return nil
	}
	return v
}

func scanNullInt(v sql.NullInt64) int64 {
	if v.Valid {
		return v.Int64
	}
	return 0
}

func b2i(b bool) int {
	if b {
		return 1
	}
	return 0
}

// ---- tables ---------------------------------------------------------------------

// CreateTable inserts a table together with its settings.
func (s *Store) CreateTable(ctx context.Context, t TableRow, st SettingsRow) error {
	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	defer func() { _ = tx.Rollback() }()
	if _, err := tx.ExecContext(ctx, `
		INSERT INTO tables (id, name, state, created_at, ended_at, hand_number, button_seat, admin_token_hash,
			round_start_hand, last_round, round_best)
		VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
		t.ID, t.Name, t.State, t.CreatedAt, nullInt(t.EndedAt), t.HandNumber, t.ButtonSeat, t.AdminTokenHash,
		t.RoundStartHand, t.LastRound, t.RoundBest); err != nil {
		return fmt.Errorf("insert table: %w", err)
	}
	st.TableID = t.ID
	if err := upsertSettings(ctx, tx, st); err != nil {
		return err
	}
	return tx.Commit()
}

type execer interface {
	ExecContext(ctx context.Context, query string, args ...any) (sql.Result, error)
}

func upsertSettings(ctx context.Context, ex execer, st SettingsRow) error {
	_, err := ex.ExecContext(ctx, `
		INSERT INTO table_settings (table_id, password_hash, max_players, start_money, small_blind, big_blind, ante,
			turn_time, disconnected_turn_time, sit_out_after_missed_turns, join_policy, allow_spectators,
			spectator_chat, chat_enabled, allow_rebuy, showdown_reveal, auto_start, hand_delay_ms,
			allow_rabbit_hunt, blinds_up_minutes, blinds_up_percent, time_bank_seconds, allow_straddle, run_it_twice,
			time_bank_refill_seconds, variant, allow_drawing, tournament,
			start_small_blind, start_big_blind, start_ante, allow_advice)
		VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(table_id) DO UPDATE SET
			password_hash = excluded.password_hash, max_players = excluded.max_players,
			start_money = excluded.start_money, small_blind = excluded.small_blind,
			big_blind = excluded.big_blind, ante = excluded.ante, turn_time = excluded.turn_time,
			disconnected_turn_time = excluded.disconnected_turn_time,
			sit_out_after_missed_turns = excluded.sit_out_after_missed_turns,
			join_policy = excluded.join_policy, allow_spectators = excluded.allow_spectators,
			spectator_chat = excluded.spectator_chat, chat_enabled = excluded.chat_enabled,
			allow_rebuy = excluded.allow_rebuy, showdown_reveal = excluded.showdown_reveal,
			auto_start = excluded.auto_start, hand_delay_ms = excluded.hand_delay_ms,
			allow_rabbit_hunt = excluded.allow_rabbit_hunt, blinds_up_minutes = excluded.blinds_up_minutes,
			blinds_up_percent = excluded.blinds_up_percent, time_bank_seconds = excluded.time_bank_seconds,
			allow_straddle = excluded.allow_straddle, run_it_twice = excluded.run_it_twice,
			time_bank_refill_seconds = excluded.time_bank_refill_seconds, variant = excluded.variant,
			allow_drawing = excluded.allow_drawing, tournament = excluded.tournament,
			start_small_blind = excluded.start_small_blind, start_big_blind = excluded.start_big_blind,
			start_ante = excluded.start_ante, allow_advice = excluded.allow_advice`,
		st.TableID, st.PasswordHash, st.MaxPlayers, st.StartMoney, st.SmallBlind, st.BigBlind, st.Ante,
		st.TurnTime, st.DisconnectedTurnTime, st.SitOutAfterMissedTurns, st.JoinPolicy, b2i(st.AllowSpectators),
		b2i(st.SpectatorChat), b2i(st.ChatEnabled), b2i(st.AllowRebuy), st.ShowdownReveal, b2i(st.AutoStart), st.HandDelayMs,
		b2i(st.AllowRabbitHunt), st.BlindsUpMinutes, st.BlindsUpPercent, st.TimeBankSeconds, b2i(st.AllowStraddle), b2i(st.RunItTwice),
		st.TimeBankRefillSeconds, st.Variant, b2i(st.AllowDrawing), b2i(st.Tournament),
		st.StartSmallBlind, st.StartBigBlind, st.StartAnte, b2i(st.AllowAdvice))
	if err != nil {
		return fmt.Errorf("upsert settings: %w", err)
	}
	return nil
}

// SaveSettings replaces the settings of a table.
func (s *Store) SaveSettings(ctx context.Context, st SettingsRow) error {
	return upsertSettings(ctx, s.db, st)
}

// UpdateTable writes the mutable table columns.
func (s *Store) UpdateTable(ctx context.Context, t TableRow) error {
	res, err := s.db.ExecContext(ctx, `
		UPDATE tables SET name = ?, state = ?, ended_at = ?, hand_number = ?, button_seat = ?, admin_token_hash = ?,
			round_start_hand = ?, last_round = ?, round_best = ? WHERE id = ?`,
		t.Name, t.State, nullInt(t.EndedAt), t.HandNumber, t.ButtonSeat, t.AdminTokenHash,
		t.RoundStartHand, t.LastRound, t.RoundBest, t.ID)
	if err != nil {
		return fmt.Errorf("update table: %w", err)
	}
	if n, _ := res.RowsAffected(); n == 0 {
		return ErrNotFound
	}
	return nil
}

const tableCols = `id, name, state, created_at, ended_at, hand_number, button_seat, admin_token_hash,
	round_start_hand, last_round, round_best`

func scanTable(row interface{ Scan(...any) error }) (TableRow, error) {
	var t TableRow
	var ended sql.NullInt64
	err := row.Scan(&t.ID, &t.Name, &t.State, &t.CreatedAt, &ended, &t.HandNumber, &t.ButtonSeat, &t.AdminTokenHash,
		&t.RoundStartHand, &t.LastRound, &t.RoundBest)
	t.EndedAt = scanNullInt(ended)
	return t, err
}

// GetTable loads one table and its settings.
func (s *Store) GetTable(ctx context.Context, id string) (TableRow, SettingsRow, error) {
	t, err := scanTable(s.db.QueryRowContext(ctx, `SELECT `+tableCols+` FROM tables WHERE id = ?`, id))
	if errors.Is(err, sql.ErrNoRows) {
		return TableRow{}, SettingsRow{}, ErrNotFound
	}
	if err != nil {
		return TableRow{}, SettingsRow{}, fmt.Errorf("get table: %w", err)
	}
	st, err := s.getSettings(ctx, id)
	return t, st, err
}

const settingsCols = `table_id, password_hash, max_players, start_money, small_blind, big_blind, ante,
	turn_time, disconnected_turn_time, sit_out_after_missed_turns, join_policy, allow_spectators,
	spectator_chat, chat_enabled, allow_rebuy, showdown_reveal, auto_start, hand_delay_ms,
	allow_rabbit_hunt, blinds_up_minutes, blinds_up_percent, time_bank_seconds, allow_straddle, run_it_twice,
	time_bank_refill_seconds, variant, allow_drawing, tournament,
	start_small_blind, start_big_blind, start_ante, allow_advice`

func (s *Store) getSettings(ctx context.Context, id string) (SettingsRow, error) {
	var st SettingsRow
	var allowSpec, specChat, chat, rebuy, auto, rabbit, straddle, rit, drawing, tourney, advice int
	err := s.db.QueryRowContext(ctx, `SELECT `+settingsCols+` FROM table_settings WHERE table_id = ?`, id).Scan(
		&st.TableID, &st.PasswordHash, &st.MaxPlayers, &st.StartMoney, &st.SmallBlind, &st.BigBlind, &st.Ante,
		&st.TurnTime, &st.DisconnectedTurnTime, &st.SitOutAfterMissedTurns, &st.JoinPolicy, &allowSpec,
		&specChat, &chat, &rebuy, &st.ShowdownReveal, &auto, &st.HandDelayMs, &rabbit, &st.BlindsUpMinutes, &st.BlindsUpPercent,
		&st.TimeBankSeconds, &straddle, &rit, &st.TimeBankRefillSeconds, &st.Variant, &drawing, &tourney,
		&st.StartSmallBlind, &st.StartBigBlind, &st.StartAnte, &advice)
	if errors.Is(err, sql.ErrNoRows) {
		return SettingsRow{}, ErrNotFound
	}
	if err != nil {
		return SettingsRow{}, fmt.Errorf("get settings: %w", err)
	}
	st.AllowSpectators, st.SpectatorChat, st.ChatEnabled, st.AllowRebuy, st.AutoStart, st.AllowRabbitHunt =
		allowSpec == 1, specChat == 1, chat == 1, rebuy == 1, auto == 1, rabbit == 1
	st.AllowStraddle, st.RunItTwice, st.AllowDrawing, st.Tournament = straddle == 1, rit == 1, drawing == 1, tourney == 1
	st.AllowAdvice = advice == 1
	return st, nil
}

// ListTables returns all tables (ended included when includeEnded), newest first.
func (s *Store) ListTables(ctx context.Context, includeEnded bool) ([]TableRow, error) {
	q := `SELECT ` + tableCols + ` FROM tables`
	if !includeEnded {
		q += ` WHERE state <> 'ended'`
	}
	q += ` ORDER BY created_at DESC, id`
	rows, err := s.db.QueryContext(ctx, q)
	if err != nil {
		return nil, fmt.Errorf("list tables: %w", err)
	}
	defer rows.Close()
	var out []TableRow
	for rows.Next() {
		t, err := scanTable(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, t)
	}
	return out, rows.Err()
}

// DeleteTable removes a table and everything that references it.
func (s *Store) DeleteTable(ctx context.Context, id string) error {
	res, err := s.db.ExecContext(ctx, `DELETE FROM tables WHERE id = ?`, id)
	if err != nil {
		return fmt.Errorf("delete table: %w", err)
	}
	if n, _ := res.RowsAffected(); n == 0 {
		return ErrNotFound
	}
	return nil
}

// CountTablesByState returns a state -> count map.
func (s *Store) CountTablesByState(ctx context.Context) (map[string]int, error) {
	rows, err := s.db.QueryContext(ctx, `SELECT state, COUNT(*) FROM tables GROUP BY state`)
	if err != nil {
		return nil, fmt.Errorf("count tables: %w", err)
	}
	defer rows.Close()
	out := map[string]int{}
	for rows.Next() {
		var state string
		var n int
		if err := rows.Scan(&state, &n); err != nil {
			return nil, err
		}
		out[state] = n
	}
	return out, rows.Err()
}

// ---- players --------------------------------------------------------------------

// UpsertPlayer inserts or fully updates a player.
func (s *Store) UpsertPlayer(ctx context.Context, p PlayerRow) error {
	_, err := s.db.ExecContext(ctx, `
		INSERT INTO players (id, table_id, name, seat, stack, status, muted, missed_turns, buy_in_total,
			hands_played, hands_won, biggest_pot, joined_at, left_at, avatar, hat, win_streak,
			vpip_hands, showdowns, showdowns_won, time_bank, place, account_id, account_handle, bot)
		VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(id) DO UPDATE SET
			name = excluded.name, seat = excluded.seat, stack = excluded.stack, status = excluded.status,
			muted = excluded.muted, missed_turns = excluded.missed_turns, buy_in_total = excluded.buy_in_total,
			hands_played = excluded.hands_played, hands_won = excluded.hands_won, biggest_pot = excluded.biggest_pot,
			joined_at = excluded.joined_at, left_at = excluded.left_at, avatar = excluded.avatar, hat = excluded.hat,
			win_streak = excluded.win_streak,
			vpip_hands = excluded.vpip_hands, showdowns = excluded.showdowns, showdowns_won = excluded.showdowns_won,
			time_bank = excluded.time_bank, place = excluded.place, account_id = excluded.account_id,
			account_handle = excluded.account_handle, bot = excluded.bot`,
		p.ID, p.TableID, p.Name, p.Seat, p.Stack, p.Status, b2i(p.Muted), p.MissedTurns, p.BuyInTotal,
		p.HandsPlayed, p.HandsWon, p.BiggestPot, p.JoinedAt, nullInt(p.LeftAt), p.Avatar, p.Hat, p.WinStreak,
		p.VPIPHands, p.Showdowns, p.ShowdownsWon, p.TimeBank, p.Place, p.AccountID, p.AccountHandle, b2i(p.Bot))
	if err != nil {
		return fmt.Errorf("upsert player: %w", err)
	}
	return nil
}

// ListPlayers returns every player row of a table (including left ones), by seat.
func (s *Store) ListPlayers(ctx context.Context, tableID string) ([]PlayerRow, error) {
	rows, err := s.db.QueryContext(ctx, `
		SELECT id, table_id, name, seat, stack, status, muted, missed_turns, buy_in_total,
			hands_played, hands_won, biggest_pot, joined_at, left_at, avatar, hat, win_streak,
			vpip_hands, showdowns, showdowns_won, time_bank, place, account_id, account_handle, bot
		FROM players WHERE table_id = ? ORDER BY seat, joined_at`, tableID)
	if err != nil {
		return nil, fmt.Errorf("list players: %w", err)
	}
	defer rows.Close()
	var out []PlayerRow
	for rows.Next() {
		var p PlayerRow
		var muted, bot int
		var left sql.NullInt64
		if err := rows.Scan(&p.ID, &p.TableID, &p.Name, &p.Seat, &p.Stack, &p.Status, &muted, &p.MissedTurns,
			&p.BuyInTotal, &p.HandsPlayed, &p.HandsWon, &p.BiggestPot, &p.JoinedAt, &left, &p.Avatar, &p.Hat, &p.WinStreak,
			&p.VPIPHands, &p.Showdowns, &p.ShowdownsWon, &p.TimeBank, &p.Place, &p.AccountID,
			&p.AccountHandle, &bot); err != nil {
			return nil, err
		}
		p.Muted, p.Bot = muted == 1, bot == 1
		p.LeftAt = scanNullInt(left)
		out = append(out, p)
	}
	return out, rows.Err()
}

// ---- accounts -------------------------------------------------------------------

const accountCols = `id, handle, handle_key, display_name, password_hash, recovery_hash, created_at,
	vis_profile, vis_winnings, vis_best_hands, vis_achievements, vis_activity`

func scanAccount(row interface{ Scan(...any) error }) (AccountRow, error) {
	var a AccountRow
	err := row.Scan(&a.ID, &a.Handle, &a.HandleKey, &a.DisplayName, &a.PasswordHash, &a.RecoveryHash,
		&a.CreatedAt, &a.VisProfile, &a.VisWinnings, &a.VisBestHands, &a.VisAchievements, &a.VisActivity)
	return a, err
}

// ErrHandleTaken is returned when the folded handle already exists.
var ErrHandleTaken = errors.New("store: handle taken")

// CreateAccount inserts a profile; a handle that folds onto an existing one
// is refused with ErrHandleTaken.
func (s *Store) CreateAccount(ctx context.Context, a AccountRow) error {
	_, err := s.db.ExecContext(ctx, `
		INSERT INTO accounts (`+accountCols+`)
		VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
		a.ID, a.Handle, a.HandleKey, a.DisplayName, a.PasswordHash, a.RecoveryHash, a.CreatedAt,
		a.VisProfile, a.VisWinnings, a.VisBestHands, a.VisAchievements, a.VisActivity)
	if err != nil {
		if strings.Contains(err.Error(), "UNIQUE") {
			return ErrHandleTaken
		}
		return fmt.Errorf("create account: %w", err)
	}
	return nil
}

// GetAccount loads a profile by id.
func (s *Store) GetAccount(ctx context.Context, id string) (AccountRow, error) {
	a, err := scanAccount(s.db.QueryRowContext(ctx, `SELECT `+accountCols+` FROM accounts WHERE id = ?`, id))
	if errors.Is(err, sql.ErrNoRows) {
		return AccountRow{}, ErrNotFound
	}
	if err != nil {
		return AccountRow{}, fmt.Errorf("get account: %w", err)
	}
	return a, nil
}

// GetAccountByHandle loads a profile by the folded form of its handle.
func (s *Store) GetAccountByHandle(ctx context.Context, handleKey string) (AccountRow, error) {
	a, err := scanAccount(s.db.QueryRowContext(ctx, `SELECT `+accountCols+` FROM accounts WHERE handle_key = ?`, handleKey))
	if errors.Is(err, sql.ErrNoRows) {
		return AccountRow{}, ErrNotFound
	}
	if err != nil {
		return AccountRow{}, fmt.Errorf("get account by handle: %w", err)
	}
	return a, nil
}

// ErrIdentityLinked is returned when the (issuer, subject) pair already
// belongs to a profile.
var ErrIdentityLinked = errors.New("store: identity already linked")

// GetAccountByIdentity loads the profile a revoked identity signs in to.
func (s *Store) GetAccountByIdentity(ctx context.Context, issuer, subject string) (AccountRow, error) {
	a, err := scanAccount(s.db.QueryRowContext(ctx, `
		SELECT `+accountCols+` FROM accounts
		WHERE id = (SELECT account_id FROM account_identities WHERE issuer = ? AND subject = ?)`,
		issuer, subject))
	if errors.Is(err, sql.ErrNoRows) {
		return AccountRow{}, ErrNotFound
	}
	if err != nil {
		return AccountRow{}, fmt.Errorf("get account by identity: %w", err)
	}
	return a, nil
}

// LinkAccountIdentity points a revoked identity at an existing profile.
func (s *Store) LinkAccountIdentity(ctx context.Context, i AccountIdentityRow) error {
	_, err := s.db.ExecContext(ctx, `
		INSERT INTO account_identities (issuer, subject, account_id, created_at, name, family, family_subject)
		VALUES (?, ?, ?, ?, ?, ?, ?)`,
		i.Issuer, i.Subject, i.AccountID, i.CreatedAt, i.Name, i.Family, i.FamilySubject)
	if err != nil {
		if strings.Contains(err.Error(), "UNIQUE") || strings.Contains(err.Error(), "PRIMARY KEY") {
			return ErrIdentityLinked
		}
		return fmt.Errorf("link account identity: %w", err)
	}
	return nil
}

// CreateAccountWithIdentity creates a profile and its revoked link together,
// so a half-made profile cannot outlive a failed sign-in.
func (s *Store) CreateAccountWithIdentity(ctx context.Context, a AccountRow, i AccountIdentityRow) error {
	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return fmt.Errorf("create account with identity: %w", err)
	}
	defer func() { _ = tx.Rollback() }()

	if _, err := tx.ExecContext(ctx, `
		INSERT INTO accounts (`+accountCols+`)
		VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
		a.ID, a.Handle, a.HandleKey, a.DisplayName, a.PasswordHash, a.RecoveryHash, a.CreatedAt,
		a.VisProfile, a.VisWinnings, a.VisBestHands, a.VisAchievements, a.VisActivity); err != nil {
		if strings.Contains(err.Error(), "UNIQUE") {
			return ErrHandleTaken
		}
		return fmt.Errorf("create account with identity: %w", err)
	}
	if _, err := tx.ExecContext(ctx, `
		INSERT INTO account_identities (issuer, subject, account_id, created_at, name, family, family_subject)
		VALUES (?, ?, ?, ?, ?, ?, ?)`,
		i.Issuer, i.Subject, a.ID, i.CreatedAt, i.Name, i.Family, i.FamilySubject); err != nil {
		if strings.Contains(err.Error(), "UNIQUE") || strings.Contains(err.Error(), "PRIMARY KEY") {
			return ErrIdentityLinked
		}
		return fmt.Errorf("create account with identity: %w", err)
	}
	return tx.Commit()
}

// SetIdentityFamily keeps what the last sign-in said about the shared ID.
// Empty values forget it.
func (s *Store) SetIdentityFamily(ctx context.Context, issuer, subject, family, familySubject string) error {
	if _, err := s.db.ExecContext(ctx,
		`UPDATE account_identities SET family = ?, family_subject = ? WHERE issuer = ? AND subject = ?`,
		family, familySubject, issuer, subject); err != nil {
		return fmt.Errorf("set identity family: %w", err)
	}
	return nil
}

// AccountIdentities lists the revoked links of one profile, oldest first.
func (s *Store) AccountIdentities(ctx context.Context, accountID string) ([]AccountIdentityRow, error) {
	rows, err := s.db.QueryContext(ctx, `
		SELECT issuer, subject, account_id, created_at, name, family, family_subject FROM account_identities
		WHERE account_id = ? ORDER BY created_at`, accountID)
	if err != nil {
		return nil, fmt.Errorf("account identities: %w", err)
	}
	defer func() { _ = rows.Close() }()

	var out []AccountIdentityRow
	for rows.Next() {
		var i AccountIdentityRow
		if err := rows.Scan(&i.Issuer, &i.Subject, &i.AccountID, &i.CreatedAt, &i.Name, &i.Family, &i.FamilySubject); err != nil {
			return nil, fmt.Errorf("account identities: %w", err)
		}
		out = append(out, i)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("account identities: %w", err)
	}
	return out, nil
}

// UpdateAccountSecrets writes a new password and recovery hash.
func (s *Store) UpdateAccountSecrets(ctx context.Context, id, passwordHash, recoveryHash string) error {
	res, err := s.db.ExecContext(ctx,
		`UPDATE accounts SET password_hash = ?, recovery_hash = ? WHERE id = ?`, passwordHash, recoveryHash, id)
	if err != nil {
		return fmt.Errorf("update account secrets: %w", err)
	}
	if n, _ := res.RowsAffected(); n == 0 {
		return ErrNotFound
	}
	return nil
}

// UpdateAccountProfile writes the display name and the visibility choices.
func (s *Store) UpdateAccountProfile(ctx context.Context, a AccountRow) error {
	res, err := s.db.ExecContext(ctx, `
		UPDATE accounts SET display_name = ?, vis_profile = ?, vis_winnings = ?, vis_best_hands = ?,
			vis_achievements = ?, vis_activity = ? WHERE id = ?`,
		a.DisplayName, a.VisProfile, a.VisWinnings, a.VisBestHands, a.VisAchievements, a.VisActivity, a.ID)
	if err != nil {
		return fmt.Errorf("update account profile: %w", err)
	}
	if n, _ := res.RowsAffected(); n == 0 {
		return ErrNotFound
	}
	return nil
}

// CreateAccountSession stores a profile login.
func (s *Store) CreateAccountSession(ctx context.Context, r AccountSessionRow) error {
	_, err := s.db.ExecContext(ctx, `
		INSERT INTO account_sessions (token_hash, account_id, created_at, expires_at) VALUES (?, ?, ?, ?)`,
		r.TokenHash, r.AccountID, r.CreatedAt, r.ExpiresAt)
	if err != nil {
		return fmt.Errorf("create account session: %w", err)
	}
	return nil
}

// AccountForSession resolves a profile token; expired sessions are gone.
func (s *Store) AccountForSession(ctx context.Context, tokenHash string, now int64) (AccountRow, error) {
	a, err := scanAccount(s.db.QueryRowContext(ctx, `
		SELECT `+prefixed(accountCols, "a.")+` FROM account_sessions s
		JOIN accounts a ON a.id = s.account_id
		WHERE s.token_hash = ? AND s.expires_at > ?`, tokenHash, now))
	if errors.Is(err, sql.ErrNoRows) {
		return AccountRow{}, ErrNotFound
	}
	if err != nil {
		return AccountRow{}, fmt.Errorf("account for session: %w", err)
	}
	return a, nil
}

// DeleteAccountSession logs one device out.
func (s *Store) DeleteAccountSession(ctx context.Context, tokenHash string) error {
	_, err := s.db.ExecContext(ctx, `DELETE FROM account_sessions WHERE token_hash = ?`, tokenHash)
	if err != nil {
		return fmt.Errorf("delete account session: %w", err)
	}
	return nil
}

// DeleteAccountSessions logs a profile out everywhere (after a password or
// recovery-code change).
func (s *Store) DeleteAccountSessions(ctx context.Context, accountID string) error {
	_, err := s.db.ExecContext(ctx, `DELETE FROM account_sessions WHERE account_id = ?`, accountID)
	if err != nil {
		return fmt.Errorf("delete account sessions: %w", err)
	}
	return nil
}

// prefixed qualifies a column list for a join.
func prefixed(cols, prefix string) string {
	parts := strings.Split(cols, ",")
	for i, c := range parts {
		parts[i] = prefix + strings.TrimSpace(c)
	}
	return strings.Join(parts, ", ")
}

// ---- results --------------------------------------------------------------------

// InsertHandResults records what every signed-in player did in one hand.
func (s *Store) InsertHandResults(ctx context.Context, rows []HandResultRow) error {
	if len(rows) == 0 {
		return nil
	}
	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	defer func() { _ = tx.Rollback() }()
	for _, r := range rows {
		if _, err := tx.ExecContext(ctx, `
			INSERT INTO hand_results (account_id, table_id, table_name, hand_number, ended_at, big_blind,
				net, won, dealt_in, folded, vpip, showdown, showdown_won, all_in,
				category, royal, shown, description, best_cards, profiles)
			VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
			r.AccountID, r.TableID, r.TableName, r.HandNumber, r.EndedAt, r.BigBlind,
			r.Net, r.Won, b2i(r.DealtIn), b2i(r.Folded), b2i(r.VPIP), b2i(r.Showdown),
			b2i(r.ShowdownWon), b2i(r.AllIn), r.Category, b2i(r.Royal), b2i(r.Shown),
			r.Description, r.BestCards, r.Profiles); err != nil {
			return fmt.Errorf("insert hand result: %w", err)
		}
	}
	return tx.Commit()
}

// InsertRoundResults records the end of a round for every signed-in player.
func (s *Store) InsertRoundResults(ctx context.Context, rows []RoundResultRow) error {
	if len(rows) == 0 {
		return nil
	}
	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	defer func() { _ = tx.Rollback() }()
	for _, r := range rows {
		if _, err := tx.ExecContext(ctx, `
			INSERT INTO round_results (account_id, table_id, table_name, round_start, ended_at,
				big_blind, net, place, players, tournament)
			VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
			r.AccountID, r.TableID, r.TableName, r.RoundStart, r.EndedAt, r.BigBlind,
			r.Net, r.Place, r.Players, b2i(r.Tournament)); err != nil {
			return fmt.Errorf("insert round result: %w", err)
		}
	}
	return tx.Commit()
}

// InsertRoundStandings records a finished round of one table for every
// player who sat in it, guests included. All rows of one call belong to the
// same round and are given the table's next round index; best, when there
// is one, is the biggest pot of that round and is stored under the same
// index.
func (s *Store) InsertRoundStandings(ctx context.Context, rows []RoundStandingRow, best *RoundHighlightRow) error {
	if len(rows) == 0 {
		return nil
	}
	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	defer func() { _ = tx.Rollback() }()
	var idx int
	if err := tx.QueryRowContext(ctx,
		`SELECT COALESCE(MAX(round_index), 0) + 1 FROM round_standings WHERE table_id = ?`,
		rows[0].TableID).Scan(&idx); err != nil {
		return fmt.Errorf("next round index: %w", err)
	}
	for _, r := range rows {
		if _, err := tx.ExecContext(ctx, `
			INSERT INTO round_standings (table_id, table_name, round_index, round_start, hands, ended_at,
				big_blind, player_id, account_id, name, name_key, avatar, bot, stack, buy_in_total, net,
				place, players, hands_played, hands_won, biggest_pot, vpip_hands, showdowns, showdowns_won)
			VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
			r.TableID, r.TableName, idx, r.RoundStart, r.Hands, r.EndedAt,
			r.BigBlind, r.PlayerID, r.AccountID, r.Name, r.NameKey, r.Avatar, b2i(r.Bot),
			r.Stack, r.BuyInTotal, r.Net, r.Place, r.Players, r.HandsPlayed, r.HandsWon,
			r.BiggestPot, r.VPIPHands, r.Showdowns, r.ShowdownsWon); err != nil {
			return fmt.Errorf("insert round standing: %w", err)
		}
	}
	if best != nil {
		winners, err := json.Marshal(best.Winners)
		if err != nil {
			return err
		}
		if _, err := tx.ExecContext(ctx, `
			INSERT INTO round_highlights (table_id, round_index, hand, amount, winners, description)
			VALUES (?, ?, ?, ?, ?, ?)`,
			rows[0].TableID, idx, best.Hand, best.Amount, string(winners), best.Description); err != nil {
			return fmt.Errorf("insert round highlight: %w", err)
		}
	}
	return tx.Commit()
}

// ListRoundHighlights returns the biggest pot of every recorded round of a
// table, oldest round first. Rounds recorded before highlights were kept
// have none.
func (s *Store) ListRoundHighlights(ctx context.Context, tableID string) ([]RoundHighlightRow, error) {
	rows, err := s.db.QueryContext(ctx, `
		SELECT round_index, hand, amount, winners, description
		FROM round_highlights WHERE table_id = ? ORDER BY round_index`, tableID)
	if err != nil {
		return nil, fmt.Errorf("list round highlights: %w", err)
	}
	defer func() { _ = rows.Close() }()
	var out []RoundHighlightRow
	for rows.Next() {
		var r RoundHighlightRow
		var winners string
		if err := rows.Scan(&r.RoundIndex, &r.Hand, &r.Amount, &winners, &r.Description); err != nil {
			return nil, err
		}
		if err := json.Unmarshal([]byte(winners), &r.Winners); err != nil {
			return nil, fmt.Errorf("round highlight winners: %w", err)
		}
		out = append(out, r)
	}
	return out, rows.Err()
}

// ListRoundStandings returns every recorded round of a table, oldest round
// first and inside a round by placement then net.
func (s *Store) ListRoundStandings(ctx context.Context, tableID string) ([]RoundStandingRow, error) {
	rows, err := s.db.QueryContext(ctx, `
		SELECT table_id, table_name, round_index, round_start, hands, ended_at, big_blind,
		       player_id, account_id, name, name_key, avatar, bot, stack, buy_in_total, net,
		       place, players, hands_played, hands_won, biggest_pot, vpip_hands, showdowns, showdowns_won
		FROM round_standings WHERE table_id = ?
		ORDER BY round_index, CASE WHEN place = 0 THEN 1 ELSE 0 END, place, net DESC, id`, tableID)
	if err != nil {
		return nil, fmt.Errorf("list round standings: %w", err)
	}
	defer func() { _ = rows.Close() }()
	var out []RoundStandingRow
	for rows.Next() {
		var r RoundStandingRow
		var bot int
		if err := rows.Scan(&r.TableID, &r.TableName, &r.RoundIndex, &r.RoundStart, &r.Hands,
			&r.EndedAt, &r.BigBlind, &r.PlayerID, &r.AccountID, &r.Name, &r.NameKey, &r.Avatar,
			&bot, &r.Stack, &r.BuyInTotal, &r.Net, &r.Place, &r.Players, &r.HandsPlayed,
			&r.HandsWon, &r.BiggestPot, &r.VPIPHands, &r.Showdowns, &r.ShowdownsWon); err != nil {
			return nil, err
		}
		r.Bot = bot != 0
		out = append(out, r)
	}
	return out, rows.Err()
}

// ---- sessions -------------------------------------------------------------------

// CreateSession stores a token hash.
func (s *Store) CreateSession(ctx context.Context, r SessionRow) error {
	_, err := s.db.ExecContext(ctx, `
		INSERT INTO sessions (token_hash, kind, table_id, player_id, name, created_at, expires_at)
		VALUES (?, ?, ?, ?, ?, ?, ?)`,
		r.TokenHash, r.Kind, r.TableID, r.PlayerID, r.Name, r.CreatedAt, r.ExpiresAt)
	if err != nil {
		return fmt.Errorf("create session: %w", err)
	}
	return nil
}

// GetSession looks a token hash up. Expired sessions are reported as not found.
func (s *Store) GetSession(ctx context.Context, tokenHash string, now int64) (SessionRow, error) {
	var r SessionRow
	err := s.db.QueryRowContext(ctx, `
		SELECT token_hash, kind, table_id, player_id, name, created_at, expires_at
		FROM sessions WHERE token_hash = ? AND expires_at > ?`, tokenHash, now).Scan(
		&r.TokenHash, &r.Kind, &r.TableID, &r.PlayerID, &r.Name, &r.CreatedAt, &r.ExpiresAt)
	if errors.Is(err, sql.ErrNoRows) {
		return SessionRow{}, ErrNotFound
	}
	if err != nil {
		return SessionRow{}, fmt.Errorf("get session: %w", err)
	}
	return r, nil
}

// ListSessions returns the unexpired sessions of a table.
func (s *Store) ListSessions(ctx context.Context, tableID string, now int64) ([]SessionRow, error) {
	rows, err := s.db.QueryContext(ctx, `
		SELECT token_hash, kind, table_id, player_id, name, created_at, expires_at
		FROM sessions WHERE table_id = ? AND expires_at > ?`, tableID, now)
	if err != nil {
		return nil, fmt.Errorf("list sessions: %w", err)
	}
	defer rows.Close()
	var out []SessionRow
	for rows.Next() {
		var r SessionRow
		if err := rows.Scan(&r.TokenHash, &r.Kind, &r.TableID, &r.PlayerID, &r.Name, &r.CreatedAt, &r.ExpiresAt); err != nil {
			return nil, err
		}
		out = append(out, r)
	}
	return out, rows.Err()
}

// DeleteSessionsForPlayer invalidates every session of a player.
func (s *Store) DeleteSessionsForPlayer(ctx context.Context, tableID, playerID string) error {
	_, err := s.db.ExecContext(ctx, `DELETE FROM sessions WHERE table_id = ? AND player_id = ?`, tableID, playerID)
	if err != nil {
		return fmt.Errorf("delete sessions: %w", err)
	}
	return nil
}

// DeleteSession removes one session by token hash.
func (s *Store) DeleteSession(ctx context.Context, tokenHash string) error {
	_, err := s.db.ExecContext(ctx, `DELETE FROM sessions WHERE token_hash = ?`, tokenHash)
	if err != nil {
		return fmt.Errorf("delete session: %w", err)
	}
	return nil
}

// ---- chat -----------------------------------------------------------------------

// InsertChat stores a message and returns its id. A positive m.ID is used
// as the explicit id (the table actor numbers messages itself).
func (s *Store) InsertChat(ctx context.Context, m ChatRow) (int64, error) {
	// The id is the table's own counter (see table.postChat). Two tables
	// numbering from one is fine: the key is (table_id, id).
	if m.ID <= 0 {
		id, err := s.NextChatID(ctx, m.TableID)
		if err != nil {
			return 0, err
		}
		m.ID = id
	}
	if _, err := s.db.ExecContext(ctx, `
		INSERT INTO chat_messages (id, table_id, author_kind, author_name, text, ts)
		VALUES (?, ?, ?, ?, ?, ?)`,
		m.ID, m.TableID, m.AuthorKind, m.AuthorName, m.Text, m.TS); err != nil {
		return 0, fmt.Errorf("insert chat: %w", err)
	}
	return m.ID, nil
}

// NextChatID is the id after the highest one this table has used.
func (s *Store) NextChatID(ctx context.Context, tableID string) (int64, error) {
	var max sql.NullInt64
	if err := s.db.QueryRowContext(ctx,
		`SELECT MAX(id) FROM chat_messages WHERE table_id = ?`, tableID).Scan(&max); err != nil {
		return 0, fmt.Errorf("next chat id: %w", err)
	}
	return max.Int64 + 1, nil
}

// RecentChat returns the newest limit messages of a table in ascending order.
func (s *Store) RecentChat(ctx context.Context, tableID string, limit int) ([]ChatRow, error) {
	rows, err := s.db.QueryContext(ctx, `
		SELECT id, table_id, author_kind, author_name, text, ts FROM (
			SELECT id, table_id, author_kind, author_name, text, ts FROM chat_messages
			WHERE table_id = ? ORDER BY id DESC LIMIT ?
		) ORDER BY id ASC`, tableID, limit)
	if err != nil {
		return nil, fmt.Errorf("recent chat: %w", err)
	}
	defer rows.Close()
	var out []ChatRow
	for rows.Next() {
		var m ChatRow
		if err := rows.Scan(&m.ID, &m.TableID, &m.AuthorKind, &m.AuthorName, &m.Text, &m.TS); err != nil {
			return nil, err
		}
		out = append(out, m)
	}
	return out, rows.Err()
}

// DeleteChat removes one message.
func (s *Store) DeleteChat(ctx context.Context, tableID string, id int64) error {
	res, err := s.db.ExecContext(ctx, `DELETE FROM chat_messages WHERE table_id = ? AND id = ?`, tableID, id)
	if err != nil {
		return fmt.Errorf("delete chat: %w", err)
	}
	if n, _ := res.RowsAffected(); n == 0 {
		return ErrNotFound
	}
	return nil
}

// ---- hands ----------------------------------------------------------------------

// InsertHand stores a started hand and returns its id.
func (s *Store) InsertHand(ctx context.Context, h HandRow) (int64, error) {
	res, err := s.db.ExecContext(ctx, `
		INSERT INTO hands (table_id, number, started_at, ended_at, button_seat, small_blind, big_blind, ante,
			stacks_at_start, events, results, voided)
		VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
		h.TableID, h.Number, h.StartedAt, nullInt(h.EndedAt), h.ButtonSeat, h.SmallBlind, h.BigBlind, h.Ante,
		string(h.StacksAtStart), string(orEmptyArray(h.Events)), nullBytes(h.Results), b2i(h.Voided))
	if err != nil {
		return 0, fmt.Errorf("insert hand: %w", err)
	}
	return res.LastInsertId()
}

func orEmptyArray(b []byte) []byte {
	if len(b) == 0 {
		return []byte("[]")
	}
	return b
}

func nullBytes(b []byte) any {
	if b == nil {
		return nil
	}
	return string(b)
}

// FinishHand records the outcome of a hand.
func (s *Store) FinishHand(ctx context.Context, id int64, endedAt int64, events, results []byte, voided bool) error {
	_, err := s.db.ExecContext(ctx, `UPDATE hands SET ended_at = ?, events = ?, results = ?, voided = ? WHERE id = ?`,
		endedAt, string(orEmptyArray(events)), nullBytes(results), b2i(voided), id)
	if err != nil {
		return fmt.Errorf("finish hand: %w", err)
	}
	return nil
}

// VoidOpenHands marks every unfinished hand of a table as voided and returns
// the affected hand numbers with their starting stacks.
func (s *Store) VoidOpenHands(ctx context.Context, tableID string, now int64) ([]HandRow, error) {
	rows, err := s.db.QueryContext(ctx, `
		SELECT id, number, stacks_at_start FROM hands WHERE table_id = ? AND ended_at IS NULL`, tableID)
	if err != nil {
		return nil, fmt.Errorf("open hands: %w", err)
	}
	var open []HandRow
	for rows.Next() {
		var h HandRow
		var stacks string
		if err := rows.Scan(&h.ID, &h.Number, &stacks); err != nil {
			_ = rows.Close()
			return nil, err
		}
		h.TableID = tableID
		h.StacksAtStart = []byte(stacks)
		open = append(open, h)
	}
	if err := errors.Join(rows.Err(), rows.Close()); err != nil {
		return nil, err
	}
	for i := range open {
		if _, err := s.db.ExecContext(ctx, `UPDATE hands SET ended_at = ?, voided = 1 WHERE id = ?`, now, open[i].ID); err != nil {
			return nil, fmt.Errorf("void hand: %w", err)
		}
		open[i].Voided = true
		open[i].EndedAt = now
	}
	return open, nil
}

// ListHands returns up to limit hands of a table with number < before (0 =
// newest), newest first.
func (s *Store) ListHands(ctx context.Context, tableID string, limit, before int) ([]HandRow, error) {
	if before <= 0 {
		before = 1 << 30
	}
	rows, err := s.db.QueryContext(ctx, `
		SELECT id, table_id, number, started_at, ended_at, button_seat, small_blind, big_blind, ante,
			stacks_at_start, events, results, voided
		FROM hands WHERE table_id = ? AND number < ? ORDER BY number DESC LIMIT ?`, tableID, before, limit)
	if err != nil {
		return nil, fmt.Errorf("list hands: %w", err)
	}
	defer rows.Close()
	var out []HandRow
	for rows.Next() {
		var h HandRow
		var ended sql.NullInt64
		var stacks, events string
		var results sql.NullString
		var voided int
		if err := rows.Scan(&h.ID, &h.TableID, &h.Number, &h.StartedAt, &ended, &h.ButtonSeat, &h.SmallBlind,
			&h.BigBlind, &h.Ante, &stacks, &events, &results, &voided); err != nil {
			return nil, err
		}
		h.EndedAt = scanNullInt(ended)
		h.StacksAtStart = []byte(stacks)
		h.Events = []byte(events)
		if results.Valid {
			h.Results = []byte(results.String)
		}
		h.Voided = voided == 1
		out = append(out, h)
	}
	return out, rows.Err()
}

// ---- player results & leaderboard ---------------------------------------------

// ---- admin audit ----------------------------------------------------------------

// InsertAdminAction appends to the audit log.
func (s *Store) InsertAdminAction(ctx context.Context, a AdminActionRow) error {
	details := a.Details
	if len(details) == 0 {
		details = []byte("{}")
	}
	_, err := s.db.ExecContext(ctx, `INSERT INTO admin_actions (ts, action, table_id, player_id, details) VALUES (?, ?, ?, ?, ?)`,
		a.TS, a.Action, a.TableID, a.PlayerID, string(details))
	if err != nil {
		return fmt.Errorf("insert admin action: %w", err)
	}
	return nil
}

// ---- retention ------------------------------------------------------------------

// PurgeEndedTableData deletes hands and chat of tables that ended before
// cutoff. The table and its players (the final standings) are kept. Returns
// the number of tables purged.
func (s *Store) PurgeEndedTableData(ctx context.Context, cutoff int64) (int, error) {
	rows, err := s.db.QueryContext(ctx, `SELECT id FROM tables WHERE state = 'ended' AND ended_at IS NOT NULL AND ended_at < ?`, cutoff)
	if err != nil {
		return 0, fmt.Errorf("purge query: %w", err)
	}
	var ids []string
	for rows.Next() {
		var id string
		if err := rows.Scan(&id); err != nil {
			_ = rows.Close()
			return 0, err
		}
		ids = append(ids, id)
	}
	if err := errors.Join(rows.Err(), rows.Close()); err != nil {
		return 0, err
	}
	for _, id := range ids {
		if _, err := s.db.ExecContext(ctx, `DELETE FROM hands WHERE table_id = ?`, id); err != nil {
			return 0, fmt.Errorf("purge hands: %w", err)
		}
		if _, err := s.db.ExecContext(ctx, `DELETE FROM chat_messages WHERE table_id = ?`, id); err != nil {
			return 0, fmt.Errorf("purge chat: %w", err)
		}
	}
	return len(ids), nil
}
