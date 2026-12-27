package table

import (
	"context"
	"errors"
	"log/slog"
	"testing"
	"time"

	"showdown/internal/poker"
	"showdown/internal/store"
)

// botSettings gives the bots a turn clock they can comfortably act inside.
// The pause itself is already out of the way — testDelays thinks for
// milliseconds — but a busy -race run can still take its time between the
// snapshot and the action, and a seat that misses its turn stops playing.
func botSettings() Settings {
	s := testSettings()
	s.TurnTime = 5
	s.SitOutAfterMissedTurns = 3
	return s
}

// playSeat checks and folds for a person until the test is over, so that the
// table has somebody at it without the turn clock slowing every hand down.
func playSeat(t *testing.T, tbl *Table, playerID string) {
	t.Helper()
	stop, done := make(chan struct{}), make(chan struct{})
	go func() {
		defer close(done)
		for {
			select {
			case <-stop:
				return
			case <-time.After(2 * time.Millisecond):
			}
			if id, _ := toAct(tbl); id == playerID {
				if tbl.Action(playerID, poker.Action{Kind: "check"}) != nil {
					_ = tbl.Action(playerID, poker.Action{Kind: "fold"})
				}
			}
		}
	}()
	// Registered after the table's own cleanup, so it runs before it.
	t.Cleanup(func() { close(stop); <-done })
}

// botsConnected counts the seated bots that are attached.
func botsConnected(tbl *Table) int {
	n := 0
	tbl.call(func() {
		for _, p := range tbl.seats[:maxSeats] {
			if p != nil && p.Bot && p.Connected {
				n++
			}
		}
	})
	return n
}

// staysIdle fails when a hand is dealt within several hand delays.
func staysIdle(t *testing.T, tbl *Table) {
	t.Helper()
	before := handNumber(tbl)
	time.Sleep(10 * time.Duration(botSettings().HandDelayMs) * time.Millisecond)
	if n := handNumber(tbl); n != before || handRunning(tbl) {
		t.Fatalf("hand %d was dealt after hand %d with only the server's bots at the table", n, before)
	}
}

// TestBotsAloneAreNotDealt: the server's bots wait for a person. Tables left
// to them played on for months and filled the database with their hands.
func TestBotsAloneAreNotDealt(t *testing.T) {
	t.Parallel()
	tbl := newTestTableShuffled(t, botSettings(), poker.SecureShuffle)
	for range 3 {
		if _, err := tbl.AddBot(); err != nil {
			t.Fatal(err)
		}
	}
	waitFor(t, "the bots to connect", func() bool { return botsConnected(tbl) == 3 })
	staysIdle(t, tbl)

	alice, conn := join(t, tbl, "Alice")
	playSeat(t, tbl, alice.PlayerID)
	waitFor(t, "hands with a person", func() bool { return handNumber(tbl) >= 2 })

	if err := tbl.SitOut(alice.PlayerID); err != nil {
		t.Fatal(err)
	}
	idle := func() bool {
		var none bool
		tbl.call(func() { none = tbl.hand == nil })
		return none
	}
	waitFor(t, "the last hand to finish", idle)
	staysIdle(t, tbl)
	if next := conn.lastSnapshot(t).Table.NextHandTS; next != 0 {
		t.Errorf("a next hand is announced for %d although none is due", next)
	}

	n := handNumber(tbl)
	if err := tbl.SitIn(alice.PlayerID); err != nil {
		t.Fatal(err)
	}
	waitFor(t, "play to go on", func() bool { return handNumber(tbl) > n })
}

// TestBotProgramsPlayAlone: programs that join from outside (cmd/bot, the
// load test) are somebody's doing and need no person, but only while they
// are connected.
func TestBotProgramsPlayAlone(t *testing.T) {
	t.Parallel()
	tbl := newTestTableShuffled(t, botSettings(), poker.SecureShuffle)
	var clients []*Client
	for _, name := range []string{"Program A", "Program B"} {
		res, err := tbl.Join(name, -1, -1, "", Profile{}, true)
		if err != nil {
			t.Fatal(err)
		}
		playSeat(t, tbl, res.PlayerID)
		clients = append(clients, &Client{Conn: &fakeConn{}, Role: RolePlayer, PlayerID: res.PlayerID})
	}
	staysIdle(t, tbl)
	for _, c := range clients {
		if err := tbl.Attach(c); err != nil {
			t.Fatal(err)
		}
	}
	waitFor(t, "hands between programs", func() bool { return handNumber(tbl) >= 2 })
	for _, c := range clients {
		tbl.Detach(c)
	}
	waitFor(t, "the last hand to finish", func() bool {
		var none bool
		tbl.call(func() { none = tbl.hand == nil })
		return none
	})
	staysIdle(t, tbl)
}

// TestBotsFinishAGameWithoutRebuys: such a game ends by itself, and the
// people who are out wait for the final standings.
func TestBotsFinishAGameWithoutRebuys(t *testing.T) {
	t.Parallel()
	s := botSettings()
	s.AllowRebuy = false
	tbl := newTestTableShuffled(t, s, poker.SecureShuffle)
	for range 2 {
		if _, err := tbl.AddBot(); err != nil {
			t.Fatal(err)
		}
	}
	waitFor(t, "the bots to connect", func() bool { return botsConnected(tbl) == 2 })
	staysIdle(t, tbl) // it takes a person to begin one

	alice, _ := join(t, tbl, "Alice")
	playSeat(t, tbl, alice.PlayerID)
	waitFor(t, "the first hand", func() bool { return handNumber(tbl) >= 1 })
	if err := tbl.Leave(alice.PlayerID); err != nil {
		t.Fatal(err)
	}
	waitFor(t, "the bots to play on", func() bool {
		var ended bool
		tbl.call(func() { ended = tbl.state == StateEnded })
		return ended || handNumber(tbl) >= 3
	})
}

func TestAddBotSeatsAPlayerThatPlays(t *testing.T) {
	t.Parallel()
	tbl := newTestTableShuffled(t, botSettings(), poker.SecureShuffle)

	first, err := tbl.AddBot()
	if err != nil {
		t.Fatalf("AddBot: %v", err)
	}
	second, err := tbl.AddBot()
	if err != nil {
		t.Fatalf("AddBot: %v", err)
	}
	if first.Name != "Bot 1" || second.Name != "Bot 2" {
		t.Fatalf("names = %q %q, want Bot 1 and Bot 2", first.Name, second.Name)
	}

	// The bots attach themselves, so the seats come up connected...
	waitFor(t, "both bots connected", func() bool { return botsConnected(tbl) == 2 })
	// ...and then play by themselves, once a person is at the table.
	alice, _ := join(t, tbl, "Alice")
	playSeat(t, tbl, alice.PlayerID)
	waitFor(t, "three hands", func() bool { return handNumber(tbl) >= 3 })

	// Playing means acting, not letting the clock run out.
	var missed int
	tbl.call(func() {
		for _, p := range tbl.seats[:2] {
			if p != nil {
				missed += p.MissedTurns
			}
		}
	})
	if missed != 0 {
		t.Errorf("bots missed %d turns: they are not acting in time", missed)
	}
}

func TestKickedBotStopsPlaying(t *testing.T) {
	t.Parallel()
	tbl := newTestTableShuffled(t, botSettings(), poker.SecureShuffle)
	bot, err := tbl.AddBot()
	if err != nil {
		t.Fatal(err)
	}
	if _, err := tbl.AddBot(); err != nil {
		t.Fatal(err)
	}
	alice, _ := join(t, tbl, "Alice")
	playSeat(t, tbl, alice.PlayerID)
	waitFor(t, "a hand", func() bool { return handNumber(tbl) >= 1 })

	if err := tbl.Kick(bot.PlayerID); err != nil {
		t.Fatalf("Kick: %v", err)
	}
	waitFor(t, "the seat to clear", func() bool { return !tbl.HasPlayer(bot.PlayerID) })
	// A kicked bot must not keep acting: its own connection was closed, so
	// every further action is refused.
	if err := tbl.Action(bot.PlayerID, poker.Action{Kind: "check"}); err == nil {
		t.Error("a kicked bot could still act")
	}
	// A name stays reserved once it has been used, here as anywhere else,
	// so the next bot takes the next free number rather than the seat's.
	next, err := tbl.AddBot()
	if err != nil {
		t.Fatalf("AddBot after kick: %v", err)
	}
	if next.Name != "Bot 3" {
		t.Errorf("name after kick = %q, want the next free number", next.Name)
	}
}

func TestAddBotRefusedOnAFullTable(t *testing.T) {
	t.Parallel()
	s := botSettings()
	s.MaxPlayers = 2
	s.AutoStart = false
	tbl := newTestTable(t, s)
	if _, err := tbl.AddBot(); err != nil {
		t.Fatal(err)
	}
	if _, err := tbl.AddBot(); err != nil {
		t.Fatal(err)
	}
	if _, err := tbl.AddBot(); !errors.Is(err, ErrTableFull) {
		t.Fatalf("third bot at a two-seat table: %v, want ErrTableFull", err)
	}
}

func TestBotSeatsComeBackAfterARestart(t *testing.T) {
	t.Parallel()
	ctx := context.Background()
	dir := t.TempDir()
	st, err := store.Open(ctx, dir, slog.New(slog.DiscardHandler))
	if err != nil {
		t.Fatal(err)
	}
	deps := Deps{Store: st, Log: slog.New(slog.DiscardHandler), Delays: testDelays}
	reg := NewRegistry(deps, 10)
	// A registry validates what it is given, so this table takes the real
	// minimums rather than the sped-up ones the other tests use.
	s := botSettings()
	s.DisconnectedTurnTime, s.HandDelayMs = 3, 2000
	tbl, err := reg.Create(ctx, "Bots", s, "hash")
	if err != nil {
		t.Fatal(err)
	}
	person, _ := join(t, tbl, "Alice")
	bot, err := tbl.AddBot()
	if err != nil {
		t.Fatal(err)
	}
	waitFor(t, "a hand", func() bool { return handNumber(tbl) >= 1 })

	shutdownCtx, cancel := context.WithTimeout(ctx, 3*time.Second)
	defer cancel()
	reg.Shutdown(shutdownCtx)

	reg2 := NewRegistry(deps, 10)
	if err := reg2.LoadAll(ctx); err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { reg2.Shutdown(context.Background()) })
	restored, ok := reg2.Get(tbl.ID)
	if !ok {
		t.Fatal("table not restored")
	}
	// The bot's goroutine did not survive the restart, but the seat did, so
	// the table starts playing it again on its own. Alice's browser has to
	// come back by itself, as before.
	waitFor(t, "the bot to reconnect", func() bool {
		var connected bool
		restored.call(func() {
			for _, p := range restored.seats[:restored.settings.MaxPlayers] {
				if p != nil && p.ID == bot.PlayerID {
					connected = p.Connected && p.Bot
				}
			}
		})
		return connected
	})
	var personConnected bool
	restored.call(func() {
		for _, p := range restored.seats[:restored.settings.MaxPlayers] {
			if p != nil && p.ID == person.PlayerID {
				personConnected = p.Connected
			}
		}
	})
	if personConnected {
		t.Error("a person's seat came back connected; only bots reconnect themselves")
	}
}

// TestBotsStayIdleAfterARestart: a table whose only person sits out is not
// set going again by a server restart.
func TestBotsStayIdleAfterARestart(t *testing.T) {
	t.Parallel()
	ctx := context.Background()
	st, err := store.Open(ctx, t.TempDir(), slog.New(slog.DiscardHandler))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = st.Close() })
	deps := Deps{Store: st, Log: slog.New(slog.DiscardHandler), Delays: testDelays}
	reg := NewRegistry(deps, 10)
	s := botSettings()
	s.DisconnectedTurnTime, s.HandDelayMs = 3, 2000
	tbl, err := reg.Create(ctx, "Bots", s, "hash")
	if err != nil {
		t.Fatal(err)
	}
	person, _ := join(t, tbl, "Alice")
	if err := tbl.SitOut(person.PlayerID); err != nil {
		t.Fatal(err)
	}
	for range 3 {
		if _, err := tbl.AddBot(); err != nil {
			t.Fatal(err)
		}
	}
	if err := tbl.Start(); err != nil {
		t.Fatal(err)
	}
	shutdownCtx, cancel := context.WithTimeout(ctx, 3*time.Second)
	defer cancel()
	reg.Shutdown(shutdownCtx)

	reg2 := NewRegistry(deps, 10)
	if err := reg2.LoadAll(ctx); err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { reg2.Shutdown(context.Background()) })
	restored, ok := reg2.Get(tbl.ID)
	if !ok {
		t.Fatal("table not restored")
	}
	waitFor(t, "the bots to reconnect", func() bool { return botsConnected(restored) == 3 })
	restored.call(func() {
		if restored.state != StateRunning || restored.startPending || restored.hand != nil || len(restored.contenders()) != 0 {
			t.Errorf("state %s, start pending %v, contenders %d: want a running table that waits",
				restored.state, restored.startPending, len(restored.contenders()))
		}
	})
}
