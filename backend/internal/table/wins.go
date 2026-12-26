package table

import (
	"context"
	"crypto/rand"
	"slices"

	"showdown/internal/poker"
	"showdown/internal/store"
)

// The wins worth telling a player's Munkki about, see docs/munkki.md.
const (
	winRound      = "round_won"
	winRoyalFlush = "royal_flush"
)

type roundWonData struct {
	Players    int  `json:"players"`
	Bots       int  `json:"bots"`
	Hands      int  `json:"hands"`
	Tournament bool `json:"tournament"`
}

type royalFlushData struct {
	Suit    string `json:"suit"`
	Variant string `json:"variant"`
}

// queueWin keeps one win of a signed-in player. The id is chosen here, so a
// job the persister repeats is still one win. The store drops it when the
// player has no connection.
func (t *Table) queueWin(accountID, kind string, at int64, data any) {
	row := store.MunkkiEventRow{ID: rand.Text(), AccountID: accountID, Kind: kind, Data: marshalJSON(data), At: at}
	t.persist.enqueue(func(ctx context.Context, st *store.Store, _ *persister) error {
		return st.QueueMunkkiEvents(ctx, []store.MunkkiEventRow{row})
	})
}

// noteRoundWin runs from endTable, where the places are final. First place
// alone is not a win: a round ended before anything was played, or one the
// "winner" left with no more than they brought, has none.
func (t *Table) noteRoundWin() {
	if !t.deps.Wins {
		return
	}
	hands := t.handNumber - t.roundStartHand
	var winner *Player
	players, bots := 0, 0
	for _, p := range t.seats[:maxSeats] {
		if p == nil {
			continue
		}
		players++
		if p.Bot {
			bots++
		}
		if p.Place == 1 {
			winner = p
		}
	}
	if winner == nil || winner.AccountID == "" || hands < 1 || players < 2 || winner.Stack <= winner.BuyInTotal {
		return
	}
	t.queueWin(winner.AccountID, winRound, t.endedAt, roundWonData{
		Players: players, Bots: bots, Hands: hands, Tournament: t.settings.Tournament,
	})
}

// noteRoyalFlushes runs while the engine still holds the hand. A royal flush
// lying on the board belongs to nobody, so one of the player's own cards has
// to be in it.
func (t *Table) noteRoyalFlushes() {
	if !t.deps.Wins || t.hand == nil || t.hand.Results() == nil {
		return
	}
	res := t.hand.Results()
	board := append(t.hand.Board(), t.hand.Board2()...)
	for _, p := range t.seats[:maxSeats] {
		if p == nil || !p.inHand || p.AccountID == "" || res.Seats[p.Seat].Won <= 0 {
			continue
		}
		v, ok := t.hand.MadeHand(p.Seat)
		if !ok || !poker.IsRoyalFlush(v) {
			continue
		}
		if !slices.ContainsFunc(v.Best[:], func(c poker.Card) bool { return !slices.Contains(board, c) }) {
			continue
		}
		t.queueWin(p.AccountID, winRoyalFlush, t.nowMs(), royalFlushData{
			// "As" -> "s"
			Suit: v.Best[0].String()[1:], Variant: t.settings.Variant,
		})
	}
}
