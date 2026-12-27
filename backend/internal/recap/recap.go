// Package recap sums up an evening at one table for the players who were
// there: the leaderboard, the biggest pot, the best hand that won and the
// best one that lost. What it says and to whom is docs/munkki.md.
//
// It only reads what the table has already stored. The part everybody gets
// is built from what everybody saw; a hand a player never showed appears in
// that player's own part and nowhere else.
package recap

import (
	"encoding/json"
	"maps"
	"slices"
	"sort"
	"strconv"
	"strings"
	"time"

	"showdown/internal/poker"
	"showdown/internal/protocol"
	"showdown/internal/store"
)

// Version is the version of the recap's own fields.
const Version = 1

// maxPlayers bounds the leaderboard, and with it the size of a message.
const maxPlayers = 20

// Recap is one player's view of an evening.
type Recap struct {
	V    int   `json:"v"`
	From int64 `json:"from"`
	To   int64 `json:"to"`

	Variant string `json:"variant"`
	Rounds  int    `json:"rounds"`
	Hands   int    `json:"hands"`
	// You is the player's place in Players; nil for somebody who left before
	// any round ended.
	You     *int       `json:"you,omitempty"`
	Players []Player   `json:"players"`
	Table   Highlights `json:"table"`
	Mine    Mine       `json:"mine"`
}

// Player is one line of the leaderboard, summed over the evening.
type Player struct {
	Name        string `json:"name"`
	Bot         bool   `json:"bot,omitempty"`
	Net         int64  `json:"net"`
	BoughtIn    int64  `json:"bought_in"`
	Rounds      int    `json:"rounds"`
	RoundsWon   int    `json:"rounds_won"`
	HandsPlayed int    `json:"hands_played"`
	HandsWon    int    `json:"hands_won"`
}

// Highlights are the hands the whole table saw.
type Highlights struct {
	BiggestPot *Pot  `json:"biggest_pot,omitempty"`
	BestWin    *Hand `json:"best_win,omitempty"`
	BestLoss   *Hand `json:"best_loss,omitempty"`
}

// Mine is the player's own record, shown to the table or not.
type Mine struct {
	BestWin      *Hand    `json:"best_win,omitempty"`
	BestLoss     *Hand    `json:"best_loss,omitempty"`
	RoyalFlushes []string `json:"royal_flushes,omitempty"`
}

// Pot is the biggest pot of the evening.
type Pot struct {
	Amount  int64    `json:"amount"`
	Winners []string `json:"winners"`
	Hand    string   `json:"hand,omitempty"`
}

// Hand is one hand worth telling about.
type Hand struct {
	Name  string   `json:"name,omitempty"`
	Hand  string   `json:"hand"`
	Cards []string `json:"cards"`
	// Chips is what it brought, or cost when negative.
	Chips int64 `json:"chips"`
	// To is who won a hand that lost.
	To []string `json:"to,omitempty"`
}

// Evening is everything stored about it.
type Evening struct {
	Variant string
	// Rounds are the standings of its rounds, oldest round first.
	Rounds []store.RoundStandingRow
	// Pots are the biggest pots of those rounds.
	Pots []store.RoundHighlightRow
	// Hands are the hands dealt in it that counted, in order.
	Hands []store.HandRow
	// Results are the parts signed-in players had in those hands.
	Results []store.HandResultRow
}

// Evenings splits rounds, oldest first, wherever more than gap lies between
// the end of one and the end of the next.
func Evenings(rows []store.RoundStandingRow, gap time.Duration) [][]store.RoundStandingRow {
	var out [][]store.RoundStandingRow
	start := 0
	for i := 1; i < len(rows); i++ {
		if rows[i].EndedAt-rows[i-1].EndedAt > gap.Milliseconds() {
			out = append(out, rows[start:i])
			start = i
		}
	}
	if start < len(rows) {
		out = append(out, rows[start:])
	}
	return out
}

// HandRange is the first and the last hand number of an evening.
func HandRange(rounds []store.RoundStandingRow) (first, last int) {
	if len(rounds) == 0 {
		return 0, 0
	}
	end := rounds[len(rounds)-1]
	return rounds[0].RoundStart + 1, end.RoundStart + end.Hands
}

// Build makes the recaps, by account: one for every signed-in player who
// was dealt a hand. Empty when no hand was played.
func Build(e Evening) map[string]Recap {
	if len(e.Rounds) == 0 || len(e.Hands) == 0 {
		return nil
	}
	played := readHands(e.Hands)
	board := leaderboard(e.Rounds)
	mine, people := ownRecords(e.Results, played)
	for _, l := range board {
		if !l.Bot {
			people[l.key] = true
		}
	}

	base := Recap{
		V: Version, From: e.Hands[0].StartedAt, To: e.Rounds[len(e.Rounds)-1].EndedAt,
		Variant: e.Variant, Hands: len(e.Hands), Table: tableHighlights(e.Pots, played),
	}
	seen := map[int]bool{}
	for _, r := range e.Rounds {
		if r.Hands > 0 {
			seen[r.RoundIndex] = true
		}
	}
	base.Rounds = len(seen)

	out := map[string]Recap{}
	for account, m := range mine {
		// An evening against bots is nobody's news, a royal flush always is.
		if len(people) < 2 && len(m.RoyalFlushes) == 0 {
			continue
		}
		r := base
		r.Mine = m
		r.Players, r.You = cut(board, profileKey(account))
		out[account] = r
	}
	return out
}

// ---- leaderboard ----------------------------------------------------------------

type line struct {
	Player
	key string
}

func profileKey(account string) string { return "a:" + account }

// leaderboard sums the rounds into one line per player, like the board of
// the session at the table: the profile says who somebody is, the name where
// there is none, and the latest name counts.
func leaderboard(rows []store.RoundStandingRow) []line {
	index := map[string]int{}
	var out []line
	for _, r := range rows {
		if r.Hands == 0 {
			continue
		}
		key := profileKey(r.AccountID)
		if r.AccountID == "" {
			key = "n:" + r.NameKey
		}
		i, ok := index[key]
		if !ok {
			i = len(out)
			index[key] = i
			out = append(out, line{key: key})
		}
		l := &out[i]
		l.Name = r.Name
		l.Bot = l.Bot || r.Bot
		l.Net += r.Net
		l.BoughtIn += r.BuyInTotal
		l.Rounds++
		if r.Place == 1 {
			l.RoundsWon++
		}
		l.HandsPlayed += r.HandsPlayed
		l.HandsWon += r.HandsWon
	}
	sort.SliceStable(out, func(i, j int) bool {
		a, b := out[i], out[j]
		switch {
		case a.Net != b.Net:
			return a.Net > b.Net
		case a.RoundsWon != b.RoundsWon:
			return a.RoundsWon > b.RoundsWon
		default:
			return strings.ToLower(a.Name) < strings.ToLower(b.Name)
		}
	})
	return out
}

// cut takes the top of the board and finds the player in it. Somebody
// further down than that takes its last line.
func cut(board []line, key string) (players []Player, you *int) {
	at := slices.IndexFunc(board, func(l line) bool { return l.key == key })
	players = []Player{}
	for _, l := range board[:min(len(board), maxPlayers)] {
		players = append(players, l.Player)
	}
	if at >= maxPlayers {
		players[maxPlayers-1] = board[at].Player
		at = maxPlayers - 1
	}
	if at >= 0 {
		you = &at
	}
	return players, you
}

// ---- hands ----------------------------------------------------------------------

// hand is what a stored hand says about who was in it.
type hand struct {
	names   map[int]string
	board   []string
	results protocol.HandResults
}

// readHands leaves out a hand it cannot read: the evening is still worth
// telling without it.
func readHands(rows []store.HandRow) map[int]hand {
	out := make(map[int]hand, len(rows))
	for _, r := range rows {
		h := hand{names: map[int]string{}}
		var events []protocol.Event
		if json.Unmarshal(r.Events, &events) != nil || json.Unmarshal(r.Results, &h.results) != nil {
			continue
		}
		for _, e := range events {
			switch e.Kind {
			case "hole_cards_dealt":
				if e.Seat != nil {
					h.names[*e.Seat] = e.Name
				}
			case "street_dealt":
				h.board = append(h.board, e.Cards...)
			}
		}
		out[r.Number] = h
	}
	return out
}

// winners are the names of everybody who took something from a pot.
func (h hand) winners() []string {
	var out []string
	for _, p := range h.results.Pots {
		for _, w := range p.Winners {
			if name := h.names[w.Seat]; name != "" && !slices.Contains(out, name) {
				out = append(out, name)
			}
		}
	}
	return out
}

// best keeps the strongest hand it is shown, the bigger one of two equals.
type best struct {
	hand  *Hand
	value poker.HandValue
}

func (b *best) offer(value poker.HandValue, h Hand) {
	if b.hand != nil {
		if c := value.Compare(b.value); c < 0 || (c == 0 && abs(h.Chips) <= abs(b.hand.Chips)) {
			return
		}
	}
	b.hand, b.value = &h, value
}

func abs(n int64) int64 { return max(n, -n) }

// madeOf reads the five cards of a made hand. Not ok for anything less, and
// for five that all lie on the board: everybody had that one.
func madeOf(cards, board []string) (v poker.HandValue, ok bool) {
	if len(cards) != 5 {
		return v, false
	}
	own := false
	parsed := make([]poker.Card, 0, 5)
	for _, s := range cards {
		c, err := poker.ParseCard(s)
		if err != nil {
			return v, false
		}
		parsed = append(parsed, c)
		own = own || !slices.Contains(board, s)
	}
	return poker.Evaluate(parsed), own
}

func tableHighlights(pots []store.RoundHighlightRow, played map[int]hand) Highlights {
	var out Highlights
	for _, p := range pots {
		if out.BiggestPot == nil || p.Amount > out.BiggestPot.Amount {
			out.BiggestPot = &Pot{Amount: p.Amount, Winners: append([]string{}, p.Winners...), Hand: p.Description}
		}
	}
	var win, loss best
	for _, number := range slices.Sorted(maps.Keys(played)) {
		h := played[number]
		for _, seat := range slices.Sorted(maps.Keys(h.names)) {
			r, ok := h.results.Seats[strconv.Itoa(seat)]
			if !ok || r.Folded || !r.Revealed {
				continue
			}
			v, ok := madeOf(r.Best, h.board)
			if !ok {
				continue
			}
			told := Hand{Name: h.names[seat], Hand: r.Description, Cards: r.Best, Chips: r.Net}
			if r.Won > 0 {
				win.offer(v, told)
			} else {
				told.To = h.winners()
				loss.offer(v, told)
			}
		}
	}
	out.BestWin, out.BestLoss = win.hand, loss.hand
	return out
}

// ownRecords finds every signed-in player's own best hands, and who of them
// was there at all.
func ownRecords(rows []store.HandResultRow, played map[int]hand) (mine map[string]Mine, people map[string]bool) {
	type record struct {
		win, loss best
		royals    []string
	}
	records := map[string]*record{}
	people = map[string]bool{}
	for _, r := range rows {
		h, ok := played[r.HandNumber]
		if !ok {
			continue
		}
		people[profileKey(r.AccountID)] = true
		rec := records[r.AccountID]
		if rec == nil {
			rec = &record{}
			records[r.AccountID] = rec
		}
		cards := strings.Fields(r.BestCards)
		v, ok := madeOf(cards, h.board)
		if !ok || r.Folded {
			continue
		}
		told := Hand{Hand: r.Description, Cards: cards, Chips: r.Net}
		switch {
		case r.Won > 0:
			rec.win.offer(v, told)
			if poker.IsRoyalFlush(v) {
				// "As" -> "s"
				rec.royals = append(rec.royals, cards[0][1:])
			}
		case r.Showdown:
			told.To = h.winners()
			rec.loss.offer(v, told)
		}
	}
	mine = make(map[string]Mine, len(records))
	for account, rec := range records {
		mine[account] = Mine{BestWin: rec.win.hand, BestLoss: rec.loss.hand, RoyalFlushes: rec.royals}
	}
	return mine, people
}
