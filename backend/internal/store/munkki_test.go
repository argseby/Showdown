package store

import (
	"context"
	"errors"
	"testing"
)

func link(t *testing.T, s *Store, accountID, secret string) {
	t.Helper()
	if err := s.SaveMunkkiLink(context.Background(), MunkkiLinkRow{AccountID: accountID, Secret: secret, RecapKey: "key-" + secret, CreatedAt: 1}); err != nil {
		t.Fatal(err)
	}
}

func queue(t *testing.T, s *Store, id, accountID string, at int64) {
	t.Helper()
	err := s.QueueRecaps(context.Background(), "no table", 1, []MunkkiEventRow{
		{ID: id, AccountID: accountID, Kind: "session_recap", Data: []byte(`{}`), At: at},
	})
	if err != nil {
		t.Fatal(err)
	}
}

func dueIDs(t *testing.T, s *Store, now int64) string {
	t.Helper()
	rows, err := s.DueMunkkiEvents(context.Background(), now, 10)
	if err != nil {
		t.Fatal(err)
	}
	ids := ""
	for _, r := range rows {
		ids += r.ID + ":" + r.Secret + " "
	}
	return ids
}

func TestMunkkiQueue(t *testing.T) {
	t.Parallel()
	ctx := context.Background()
	s := openTest(t, t.TempDir())
	account(t, s, ctx, "u1", "ann")
	account(t, s, ctx, "u2", "ben")
	link(t, s, "u1", "one")

	// Ben never connected: nothing about him is kept.
	queue(t, s, "e2", "u1", 20)
	queue(t, s, "e1", "u1", 10)
	queue(t, s, "e3", "u2", 10)
	if got := dueIDs(t, s, 20); got != "e1:one e2:one " {
		t.Fatalf("due = %q", got)
	}
	if n, _ := s.CountMunkkiEvents(ctx, "u1"); n != 2 {
		t.Errorf("waiting = %d", n)
	}

	if err := s.PostponeMunkkiEvent(ctx, "e1", 100); err != nil {
		t.Fatal(err)
	}
	if got := dueIDs(t, s, 99); got != "e2:one " {
		t.Errorf("due before the retry = %q", got)
	}
	rows, _ := s.DueMunkkiEvents(ctx, 100, 10)
	if len(rows) != 2 || rows[0].ID != "e1" || rows[0].Attempts != 1 || rows[0].RecapKey != "key-one" {
		t.Errorf("due at the retry = %+v", rows)
	}
	if err := s.DeleteMunkkiEvent(ctx, "e1"); err != nil {
		t.Fatal(err)
	}
	if n, err := s.ExpireMunkkiEvents(ctx, 21); err != nil || n != 1 {
		t.Errorf("expired %d, %v", n, err)
	}
}

func TestMunkkiLinkEnds(t *testing.T) {
	t.Parallel()
	ctx := context.Background()
	s := openTest(t, t.TempDir())
	account(t, s, ctx, "u1", "ann")
	link(t, s, "u1", "old")
	queue(t, s, "e1", "u1", 10)

	// Connecting again starts clean.
	link(t, s, "u1", "new")
	if got := dueIDs(t, s, 100); got != "" {
		t.Errorf("recaps of the old connection stayed: %q", got)
	}

	// An answer about the old connection does not touch the new one.
	queue(t, s, "e2", "u1", 10)
	if err := s.EndMunkkiLink(ctx, "u1", "old"); err != nil {
		t.Fatal(err)
	}
	if got := dueIDs(t, s, 100); got != "e2:new " {
		t.Errorf("due = %q", got)
	}

	if err := s.EndMunkkiLink(ctx, "u1", "new"); err != nil {
		t.Fatal(err)
	}
	queue(t, s, "e3", "u1", 10)
	if n, _ := s.CountMunkkiEvents(ctx, "u1"); n != 0 {
		t.Errorf("%d recaps wait for a connection that is gone", n)
	}
	if l, err := s.MunkkiLink(ctx, "u1"); err != nil || l.Trouble != "gone" {
		t.Errorf("link = %+v, %v", l, err)
	}
	if err := s.DeleteMunkkiLink(ctx, "u1"); err != nil {
		t.Fatal(err)
	}
	if _, err := s.MunkkiLink(ctx, "u1"); !errors.Is(err, ErrNotFound) {
		t.Errorf("after deleting: %v", err)
	}
}
