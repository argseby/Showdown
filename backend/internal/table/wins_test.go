package table

import (
	"context"
	"log/slog"
	"strings"
	"testing"
	"time"

	"showdown/internal/poker"
	"showdown/internal/store"
)

// winsTable is a heads-up table whose first hand is laid out: the hole cards
// of seat 0 and seat 1, and the board. Alice sits in seat 0 and Bob in seat
// 1; both are signed in and connected to Munkki unless guests is set.
func winsTable(t *testing.T, deps Deps, seat0, seat1, board string, guests bool) (*Table, *store.Store) {
	t.Helper()
	ctx := context.Background()
	st, err := store.Open(ctx, t.TempDir(), slog.New(slog.DiscardHandler))
	if err != nil {
		t.Fatal(err)
	}
	h0, h1 := poker.MustParseCards(seat0), poker.MustParseCards(seat1)
	// The button is seat 0, so seat 1 is dealt to first.
	top := append([]poker.Card{h1[0], h0[0], h1[1], h0[1]}, poker.MustParseCards(board)...)
	deps.Store, deps.Log, deps.Delays = st, slog.New(slog.DiscardHandler), testDelays
	deps.RandIntn = func(int) int { return 0 }
	deps.Shuffle = func(deck []poker.Card) {
		for i, c := range top {
			for j := i; j < len(deck); j++ {
				if deck[j] == c {
					deck[i], deck[j] = deck[j], deck[i]
					break
				}
			}
		}
	}
	reg := NewRegistry(deps, 5)
	t.Cleanup(func() {
		ctx, cancel := context.WithTimeout(ctx, 5*time.Second)
		defer cancel()
		reg.Shutdown(ctx)
		_ = st.Close()
	})
	s := testSettings()
	s.TurnTime, s.DisconnectedTurnTime, s.HandDelayMs = 5, 5, 2000
	s.AllowRebuy, s.AutoStart = false, false
	tbl, err := reg.Create(ctx, "Secret Friday", s, "hash")
	if err != nil {
		t.Fatal(err)
	}
	for seat, name := range []string{"alice", "bob"} {
		who := Profile{}
		if !guests {
			who = Profile{ID: "acc-" + name, Handle: name}
			err := st.CreateAccount(ctx, store.AccountRow{
				ID: who.ID, Handle: name, HandleKey: name, DisplayName: name, PasswordHash: "x", CreatedAt: 1,
				VisProfile: "private", VisWinnings: "private", VisBestHands: "private",
				VisAchievements: "private", VisActivity: "private",
			})
			if err != nil {
				t.Fatal(err)
			}
			if err := st.SaveMunkkiLink(ctx, store.MunkkiLinkRow{AccountID: who.ID, Secret: name, CreatedAt: 1}); err != nil {
				t.Fatal(err)
			}
		}
		if _, err := tbl.Join(name, seat, -1, "", who, false); err != nil {
			t.Fatal(err)
		}
	}
	return tbl, st
}

// playHand starts the table and has everybody act the same way until the
// first hand is over.
func playHand(t *testing.T, tbl *Table, kinds ...poker.ActionKind) {
	t.Helper()
	if err := tbl.Start(); err != nil {
		t.Fatal(err)
	}
	waitFor(t, "the hand", func() bool { return handRunning(tbl) })
	waitFor(t, "the end of the hand", func() bool {
		if id, _ := toAct(tbl); id != "" {
			for _, k := range kinds {
				if tbl.Action(id, poker.Action{Kind: k}) == nil {
					break
				}
			}
		}
		done := false
		tbl.call(func() { done = tbl.hand == nil || tbl.hand.Done() })
		return done
	})
}

// queued waits until everything the table has to write is written, and says
// which wins are waiting: "account kind data".
func queued(t *testing.T, tbl *Table, st *store.Store) []string {
	t.Helper()
	written := make(chan struct{})
	tbl.call(func() {
		tbl.persist.enqueue(func(context.Context, *store.Store, *persister) error { close(written); return nil })
	})
	select {
	case <-written:
	case <-time.After(10 * time.Second):
		t.Fatal("the persister is stuck")
	}
	rows, err := st.DueMunkkiEvents(context.Background(), time.Now().Add(time.Hour).UnixMilli(), 10)
	if err != nil {
		t.Fatal(err)
	}
	out := []string{}
	for _, r := range rows {
		if r.At == 0 || len(r.ID) < 20 {
			t.Errorf("event %+v", r)
		}
		out = append(out, r.AccountID+" "+r.Kind+" "+string(r.Data))
	}
	return out
}

func expect(t *testing.T, got []string, want ...string) {
	t.Helper()
	if strings.Join(got, "\n") != strings.Join(want, "\n") {
		t.Errorf("wins:\n%s\nwant:\n%s", strings.Join(got, "\n"), strings.Join(want, "\n"))
	}
}

func TestRoyalFlushAndRoundWinAreQueued(t *testing.T) {
	t.Parallel()
	tbl, st := winsTable(t, Deps{Wins: true}, "Ah Kh", "2c 2d", "Qh Jh Th 3s 4s", false)
	playHand(t, tbl, poker.AllIn, poker.Call)
	waitFor(t, "the round to end", func() bool { return tbl.State() == StateEnded })
	expect(t, queued(t, tbl, st),
		`acc-alice royal_flush {"suit":"h","variant":"holdem"}`,
		`acc-alice round_won {"players":2,"bots":0,"hands":1,"tournament":false}`)
}

func TestRoyalFlushOnTheBoardIsNobodys(t *testing.T) {
	t.Parallel()
	tbl, st := winsTable(t, Deps{Wins: true}, "2c 2d", "3c 3d", "Ah Kh Qh Jh Th", false)
	playHand(t, tbl, poker.AllIn, poker.Call)
	expect(t, queued(t, tbl, st))
	// Both got their chips back: first place, but nothing won.
	endNow(t, tbl)
	expect(t, queued(t, tbl, st))
}

func TestNoWinWithoutAHand(t *testing.T) {
	t.Parallel()
	tbl, st := winsTable(t, Deps{Wins: true}, "Ah Kh", "2c 2d", "Qh Jh Th 3s 4s", false)
	endNow(t, tbl)
	expect(t, queued(t, tbl, st))
}

func TestGuestsWinQuietly(t *testing.T) {
	t.Parallel()
	tbl, st := winsTable(t, Deps{Wins: true}, "Ah Kh", "2c 2d", "Qh Jh Th 3s 4s", true)
	playHand(t, tbl, poker.AllIn, poker.Call)
	waitFor(t, "the round to end", func() bool { return tbl.State() == StateEnded })
	expect(t, queued(t, tbl, st))
}

func TestWinsAreOffByDefault(t *testing.T) {
	t.Parallel()
	tbl, st := winsTable(t, Deps{}, "Ah Kh", "2c 2d", "Qh Jh Th 3s 4s", false)
	playHand(t, tbl, poker.AllIn, poker.Call)
	waitFor(t, "the round to end", func() bool { return tbl.State() == StateEnded })
	expect(t, queued(t, tbl, st))
}
