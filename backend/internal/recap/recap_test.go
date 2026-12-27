package recap

import (
	"encoding/base64"
	"encoding/json"
	"fmt"
	"strings"
	"testing"
	"time"

	"showdown/internal/protocol"
	"showdown/internal/store"
)

// seat is one player's part in a made-up hand.
type seat struct {
	name        string
	best        string // the five cards, "" for a hand that never got there
	description string
	won, net    int64
	shown       bool
	folded      bool
}

func dealt(t *testing.T, number int, board string, seats ...seat) store.HandRow {
	t.Helper()
	res := protocol.HandResults{Seats: map[string]protocol.SeatResult{}}
	var events []protocol.Event
	pot := protocol.PotResult{}
	for i, s := range seats {
		events = append(events, protocol.Event{Kind: "hole_cards_dealt", Seat: protocol.Int(i), Name: s.name})
		r := protocol.SeatResult{Net: s.net, Won: s.won, Folded: s.folded, Revealed: s.shown}
		if s.shown {
			r.Best, r.Description = strings.Fields(s.best), s.description
		}
		res.Seats[fmt.Sprint(i)] = r
		if s.won > 0 {
			pot.Winners = append(pot.Winners, protocol.PotWinner{Seat: i, Amount: s.won})
		}
	}
	res.Pots = []protocol.PotResult{pot}
	events = append(events, protocol.Event{Kind: "street_dealt", Cards: strings.Fields(board)})
	e, err := json.Marshal(events)
	if err != nil {
		t.Fatal(err)
	}
	r, err := json.Marshal(res)
	if err != nil {
		t.Fatal(err)
	}
	return store.HandRow{Number: number, StartedAt: int64(number) * 1000, Events: e, Results: r}
}

func round(index, start, hands int, end int64, players ...store.RoundStandingRow) []store.RoundStandingRow {
	for i := range players {
		p := &players[i]
		p.RoundIndex, p.RoundStart, p.Hands, p.EndedAt, p.Place = index, start, hands, end, i+1
		p.NameKey = strings.ToLower(p.Name)
	}
	return players
}

func TestAnEvening(t *testing.T) {
	t.Parallel()
	rounds := append(
		round(1, 0, 2, 5000,
			store.RoundStandingRow{Name: "Ann", AccountID: "ann", Net: 500, BuyInTotal: 1000, HandsPlayed: 2, HandsWon: 2},
			store.RoundStandingRow{Name: "Gus", Net: -500, BuyInTotal: 3000, HandsPlayed: 2}),
		round(2, 2, 2, 9000,
			store.RoundStandingRow{Name: "Gus", Net: 800, BuyInTotal: 1000, HandsPlayed: 2, HandsWon: 1},
			store.RoundStandingRow{Name: "Annie", AccountID: "ann", Net: -800, BuyInTotal: 2000, HandsPlayed: 2, HandsWon: 1})...)
	board := "Kd 9c 9s 4s 2s"
	got := Build(Evening{
		Variant: "holdem", Rounds: rounds,
		Pots: []store.RoundHighlightRow{
			{RoundIndex: 1, Amount: 900, Winners: []string{"Ann"}, Description: "Full House, Kings full of Nines"},
			{RoundIndex: 2, Amount: 400, Winners: []string{"Gus"}},
		},
		Hands: []store.HandRow{
			dealt(t, 1, board,
				seat{name: "Ann", best: "Kh Ks Kd 9c 9s", description: "Full House, Kings full of Nines", won: 900, net: 450, shown: true},
				seat{name: "Gus", best: "As Js 9s 4s 2s", description: "Flush, Ace high", net: -450, shown: true}),
			// Everybody plays the board: nobody's hand.
			dealt(t, 2, "Ah Kh Qh Jh Th",
				seat{name: "Ann", best: "Ah Kh Qh Jh Th", description: "Royal Flush", won: 50, shown: true},
				seat{name: "Gus", best: "Ah Kh Qh Jh Th", description: "Royal Flush", won: 50, shown: true}),
			// Ben lost quads and did not show them.
			dealt(t, 3, "9c 9s 9h 5d 5c",
				seat{name: "Gus", won: 400, net: 200, best: "9d 9c 9s 9h Ad", description: "Four of a Kind, Nines", shown: false},
				seat{name: "Ben", net: -200}),
		},
		Results: []store.HandResultRow{
			{AccountID: "ann", HandNumber: 1, Won: 900, Net: 450, Showdown: true, BestCards: "Kh Ks Kd 9c 9s", Description: "Full House, Kings full of Nines"},
			{AccountID: "ann", HandNumber: 2, Won: 50, Showdown: true, BestCards: "Ah Kh Qh Jh Th", Description: "Royal Flush"},
			{AccountID: "ben", HandNumber: 3, Net: -200, Showdown: true, BestCards: "5h 5s 5d 5c 9c", Description: "Four of a Kind, Fives"},
		},
	})

	ann, ok := got["ann"]
	if !ok || len(got) != 2 {
		t.Fatalf("recaps for %d players, want ann and ben", len(got))
	}
	if ann.From != 1000 || ann.To != 9000 || ann.Rounds != 2 || ann.Hands != 3 {
		t.Errorf("frame = %+v", ann)
	}
	// One line per player, under the latest name, the winner first.
	want := []Player{
		{Name: "Gus", Net: 300, BoughtIn: 4000, Rounds: 2, RoundsWon: 1, HandsPlayed: 4, HandsWon: 1},
		{Name: "Annie", Net: -300, BoughtIn: 3000, Rounds: 2, RoundsWon: 1, HandsPlayed: 4, HandsWon: 3},
	}
	if len(ann.Players) != 2 || ann.Players[0] != want[0] || ann.Players[1] != want[1] {
		t.Errorf("players = %+v", ann.Players)
	}
	if ann.You == nil || *ann.You != 1 {
		t.Errorf("you = %v", ann.You)
	}
	if p := ann.Table.BiggestPot; p == nil || p.Amount != 900 || p.Winners[0] != "Ann" {
		t.Errorf("biggest pot = %+v", p)
	}
	if w := ann.Table.BestWin; w == nil || w.Name != "Ann" || w.Chips != 450 || w.Cards[0] != "Kh" {
		t.Errorf("best win = %+v", w)
	}
	if l := ann.Table.BestLoss; l == nil || l.Name != "Gus" || l.Hand != "Flush, Ace high" || l.Chips != -450 || l.To[0] != "Ann" {
		t.Errorf("best loss = %+v", l)
	}
	if m := ann.Mine; m.BestWin == nil || m.BestWin.Hand != "Full House, Kings full of Nines" || m.BestLoss != nil || len(m.RoyalFlushes) != 0 {
		t.Errorf("ann's own = %+v", m)
	}

	// Ben left before a round ended: no line, but his evening and the quads
	// only he may know about.
	ben := got["ben"]
	if ben.You != nil || ben.Mine.BestLoss == nil || ben.Mine.BestLoss.Hand != "Four of a Kind, Fives" || ben.Mine.BestLoss.To[0] != "Gus" {
		t.Errorf("ben = %+v", ben)
	}
	raw, err := json.Marshal(ann)
	if err != nil {
		t.Fatal(err)
	}
	for _, secret := range []string{"Fives", "Nines\"", "5h", "9d", "Royal"} {
		if strings.Contains(strings.ReplaceAll(string(raw), "Kings full of Nines", ""), secret) {
			t.Errorf("ann was told %q: %s", secret, raw)
		}
	}
}

func TestBotsAreNoNewsButARoyalFlushIs(t *testing.T) {
	t.Parallel()
	e := Evening{
		Rounds: round(1, 0, 1, 5000,
			store.RoundStandingRow{Name: "Ann", AccountID: "ann", Net: 10},
			store.RoundStandingRow{Name: "Robo", Bot: true, Net: -10}),
		Hands: []store.HandRow{dealt(t, 1, "Qh Jh Th 3s 4s",
			seat{name: "Ann", won: 20, net: 10}, seat{name: "Robo", net: -10})},
		Results: []store.HandResultRow{{AccountID: "ann", HandNumber: 1, Won: 20, Net: 10, BestCards: "Ah 3s 4s Qh Jh", Description: "High Card, Ace"}},
	}
	if got := Build(e); len(got) != 0 {
		t.Errorf("an evening against a bot: %+v", got)
	}
	e.Results[0].BestCards = "Ah Kh Qh Jh Th"
	got := Build(e)["ann"]
	if len(got.Mine.RoyalFlushes) != 1 || got.Mine.RoyalFlushes[0] != "h" {
		t.Errorf("a royal flush against a bot: %+v", got)
	}
	e.Hands = nil
	if got := Build(e); len(got) != 0 {
		t.Errorf("nothing was played: %+v", got)
	}
}

func TestEveningsSplitAtALongBreak(t *testing.T) {
	t.Parallel()
	at := func(h float64) int64 { return int64(h * float64(time.Hour.Milliseconds())) }
	rows := append(round(1, 0, 3, at(1), store.RoundStandingRow{Name: "a"}, store.RoundStandingRow{Name: "b"}),
		append(round(2, 3, 4, at(7), store.RoundStandingRow{Name: "a"}),
			round(3, 7, 5, at(13.1), store.RoundStandingRow{Name: "a"})...)...)
	got := Evenings(rows, 6*time.Hour)
	if len(got) != 2 || len(got[0]) != 3 || len(got[1]) != 1 {
		t.Fatalf("evenings = %+v", got)
	}
	if first, last := HandRange(got[0]); first != 1 || last != 7 {
		t.Errorf("hands %d to %d", first, last)
	}
	if Evenings(nil, time.Hour) != nil {
		t.Error("an evening out of nothing")
	}
}

// TestTheLargestRecapFits: the contract promises 16 KB at most.
func TestTheLargestRecapFits(t *testing.T) {
	t.Parallel()
	name := func(i int) string { return fmt.Sprintf("%02d%s", i, strings.Repeat("\U00010400", 18)) }
	var players []store.RoundStandingRow
	for i := range 30 {
		players = append(players, store.RoundStandingRow{
			Name: name(i), AccountID: fmt.Sprint(i), Net: 999_999_999_999 - int64(i), BuyInTotal: 999_999_999_999, HandsPlayed: 9999, HandsWon: 9999,
		})
	}
	e := Evening{
		Variant: "holdem", Rounds: round(1, 0, 1, 1789000000000, players...),
		Pots: []store.RoundHighlightRow{{Amount: 999_999_999_999, Winners: []string{name(1), name(2), name(3)}, Description: "Full House, Queens full of Sevens"}},
		Hands: []store.HandRow{dealt(t, 1, "Kd 9c 9s 4s 2s",
			seat{name: name(1), best: "Kh Ks Kd 9c 9s", description: "Full House, Kings full of Nines", won: 9, net: 999_999_999_999, shown: true},
			seat{name: name(2), best: "As Js 9s 4s 2s", description: "Flush, Ace high", net: -999_999_999_999, shown: true})},
		Results: []store.HandResultRow{{AccountID: "29", HandNumber: 1, Net: -5, Showdown: true, BestCards: "As Js 9s 4s 2s", Description: "Flush, Ace high"}},
	}
	got := Build(e)["29"]
	if len(got.Players) != maxPlayers || got.You == nil || *got.You != maxPlayers-1 || got.Players[maxPlayers-1].Name != name(29) {
		t.Fatalf("%d players, you %v", len(got.Players), got.You)
	}
	raw, err := json.Marshal(got)
	if err != nil {
		t.Fatal(err)
	}
	if n := base64.RawURLEncoding.EncodedLen(len(raw)+28) + 200; n > 16<<10 {
		t.Errorf("%d bytes on the wire", n)
	}
}
