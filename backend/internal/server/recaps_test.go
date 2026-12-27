package server

import (
	"context"
	"crypto/aes"
	"crypto/cipher"
	"encoding/base64"
	"encoding/json"
	"net/http"
	"net/url"
	"strings"
	"testing"
	"time"

	"showdown/internal/poker"
	"showdown/internal/recap"
	"showdown/internal/table"
)

// openBox does what the player's phone does with a recap.
func openBox(t *testing.T, key string, e gotEvent) recap.Recap {
	t.Helper()
	var m struct {
		Data struct{ Box string }
	}
	if err := json.Unmarshal([]byte(e.raw), &m); err != nil {
		t.Fatal(err)
	}
	k, errK := base64.RawURLEncoding.DecodeString(key)
	box, errB := base64.RawURLEncoding.DecodeString(m.Data.Box)
	if errK != nil || errB != nil || len(box) < 28 {
		t.Fatalf("key %v, box %v: %s", errK, errB, e.raw)
	}
	block, err := aes.NewCipher(k)
	if err != nil {
		t.Fatal(err)
	}
	gcm, err := cipher.NewGCM(block)
	if err != nil {
		t.Fatal(err)
	}
	text, err := gcm.Open(nil, box[:12], box[12:], []byte("showdown:session_recap:"+e.id))
	if err != nil {
		t.Fatalf("the box does not open: %v", err)
	}
	var r recap.Recap
	if err := json.Unmarshal(text, &r); err != nil {
		t.Fatal(err)
	}
	return r
}

type recapNight struct {
	h     *harness
	f     *fakeMunkki
	clock *time.Time
	tbl   *table.Table
	admin string
	// By name: the recap key their phone holds and the fingerprint it approved.
	keys, prints map[string]string
	ids          map[string]string
}

// newRecapNight is a table of ann and ben, both connected, whose every hand
// is the same: ann makes a royal flush, ben loses three of a kind to it.
func newRecapNight(t *testing.T) *recapNight {
	t.Helper()
	// The button is seat 0, so seat 1 is dealt to first.
	top := poker.MustParseCards("2c Ah 2d Kh Qh Jh Th 2s 4s")
	f := newFakeMunkki(t)
	h := newHarnessWith(t, t.TempDir(), "", table.Deps{
		RandIntn: func(int) int { return 0 },
		Shuffle: func(deck []poker.Card) {
			for i, c := range top {
				for j := i; j < len(deck); j++ {
					if deck[j] == c {
						deck[i], deck[j] = deck[j], deck[i]
						break
					}
				}
			}
		},
	}, map[string]string{"ACCOUNTS": "true", "MUNKKI_URL": f.URL})
	t.Cleanup(h.stop)
	clock := time.Now()
	h.s.now = func() time.Time { return clock }
	n := &recapNight{h: h, f: f, clock: &clock, keys: map[string]string{}, prints: map[string]string{}, ids: map[string]string{}}

	settings := fastSettings()
	settings["allow_rebuy"], settings["auto_start"] = false, false
	id, admin := h.createTable(settings)
	n.admin = admin
	tbl, ok := h.reg.Get(id)
	if !ok {
		t.Fatal("no table")
	}
	n.tbl = tbl
	for seat, name := range []string{"ann", "ben"} {
		token := signUp(t, h, name)
		_, out := h.request(http.MethodPost, "/api/accounts/me/munkki/connect", token, nil)
		link, err := url.Parse(out["app_link"].(string))
		if err != nil {
			t.Fatal(err)
		}
		n.keys[name] = link.Query().Get("key")
		n.prints[name] = connectMunkki(t, h, f, &clock, token)
		p, err := tbl.Join(name, seat, -1, "", table.Profile{ID: accountID(t, h, name), Handle: name}, false)
		if err != nil {
			t.Fatal(err)
		}
		n.ids[name] = p.PlayerID
	}
	return n
}

// playRound has both go all-in: one hand, and the round is over.
func (n *recapNight) playRound(t *testing.T, rounds int) {
	t.Helper()
	if err := n.tbl.Start(); err != nil {
		t.Fatal(err)
	}
	deadline := time.Now().Add(15 * time.Second)
	for time.Now().Before(deadline) {
		for _, id := range n.ids {
			if n.tbl.Action(id, poker.Action{Kind: poker.AllIn}) != nil {
				_ = n.tbl.Action(id, poker.Action{Kind: poker.Call})
			}
		}
		rows, err := n.h.st.ListRoundStandings(context.Background(), n.tbl.ID)
		if err != nil {
			t.Fatal(err)
		}
		if len(rows) == 2*rounds {
			return
		}
		time.Sleep(10 * time.Millisecond)
	}
	t.Fatal("the round did not end")
}

// pass moves the clock and returns what Munkki has been sent so far.
func (n *recapNight) pass(d time.Duration) []gotEvent {
	*n.clock = n.clock.Add(d)
	n.h.s.makeRecaps(context.Background())
	n.h.s.sendRecaps(context.Background())
	return n.f.recaps()
}

func TestAnEveningReachesEverybodysPhone(t *testing.T) {
	t.Parallel()
	n := newRecapNight(t)
	*n.clock = time.Now()
	n.playRound(t, 1)
	if got := n.pass(20 * time.Minute); len(got) != 0 {
		t.Fatalf("told after 20 minutes: %+v", got)
	}
	if err := n.tbl.Restart(); err != nil {
		t.Fatal(err)
	}
	n.playRound(t, 2)
	*n.clock = time.Now()

	got := n.pass(31 * time.Minute)
	if len(got) != 2 {
		t.Fatalf("%d recaps, want one each", len(got))
	}
	for _, e := range got {
		name := "ann"
		if e.fingerprint == n.prints["ben"] {
			name = "ben"
		}
		if e.kind != "session_recap" {
			t.Errorf("kind %q", e.kind)
		}
		// The receiver cannot read who played.
		for _, readable := range []string{"ann", "ben", "Royal", "players", "Integration", n.tbl.ID} {
			if strings.Contains(e.raw, `"`+readable) {
				t.Errorf("readable on the way: %q in %s", readable, e.raw)
			}
		}
		r := openBox(t, n.keys[name], e)
		if r.Rounds != 2 || r.Hands != 2 || len(r.Players) != 2 || r.Players[0].Name != "ann" ||
			r.Players[0].Net != 6000 || r.Players[0].RoundsWon != 2 || r.Players[1].BoughtIn != 6000 {
			t.Errorf("%s: %+v", name, r)
		}
		if r.Table.BiggestPot == nil || r.Table.BiggestPot.Amount != 6000 ||
			r.Table.BestWin == nil || r.Table.BestWin.Hand != "Royal Flush" || r.Table.BestWin.Name != "ann" ||
			r.Table.BestLoss == nil || r.Table.BestLoss.Name != "ben" || r.Table.BestLoss.To[0] != "ann" {
			t.Errorf("%s: table = %+v", name, r.Table)
		}
		switch name {
		case "ann":
			if *r.You != 0 || strings.Join(r.Mine.RoyalFlushes, "") != "hh" || r.Mine.BestLoss != nil {
				t.Errorf("ann's own: %+v", r.Mine)
			}
		case "ben":
			if *r.You != 1 || r.Mine.BestWin != nil || r.Mine.BestLoss == nil || r.Mine.BestLoss.Chips != -3000 {
				t.Errorf("ben's own: %+v", r.Mine)
			}
		}
	}
	if got := n.pass(time.Hour); len(got) != 2 {
		t.Errorf("the evening was told again: %d", len(got))
	}
}

func TestARoundBeingPlayedHoldsTheRecap(t *testing.T) {
	t.Parallel()
	n := newRecapNight(t)
	*n.clock = time.Now()
	n.playRound(t, 1)
	if err := n.tbl.Restart(); err != nil {
		t.Fatal(err)
	}
	if err := n.tbl.Start(); err != nil {
		t.Fatal(err)
	}
	for deadline := time.Now().Add(5 * time.Second); ; time.Sleep(10 * time.Millisecond) {
		tables, err := n.h.st.RecapTables(context.Background(), n.tbl.ID)
		if err != nil {
			t.Fatal(err)
		}
		if len(tables) == 1 && tables[0].LastHand == 2 {
			break
		}
		if time.Now().After(deadline) {
			t.Fatal("no second hand")
		}
	}
	if got := n.pass(time.Hour); len(got) != 0 {
		t.Errorf("told in the middle of a round: %d", len(got))
	}
	// Nobody came back to it.
	if got := n.pass(2 * time.Hour); len(got) != 2 {
		t.Errorf("%d recaps after a round was left lying, want 2", len(got))
	}
}

func TestDeletingTheTableEndsTheEvening(t *testing.T) {
	t.Parallel()
	n := newRecapNight(t)
	*n.clock = time.Now()
	n.playRound(t, 1)
	if status, out := n.h.request(http.MethodDelete, "/api/admin/tables/"+n.tbl.ID, n.admin, nil); status != http.StatusOK {
		t.Fatalf("delete: %d %v", status, out)
	}
	*n.clock = time.Now()
	got := n.pass(time.Second)
	if len(got) != 2 {
		t.Fatalf("%d recaps, want 2", len(got))
	}
}

func TestAnOldEveningIsNotTold(t *testing.T) {
	t.Parallel()
	n := newRecapNight(t)
	*n.clock = time.Now()
	n.playRound(t, 1)
	if got := n.pass(25 * time.Hour); len(got) != 0 {
		t.Errorf("told a day later: %d", len(got))
	}
	tables, err := n.h.st.RecapTables(context.Background(), "")
	if err != nil || len(tables) != 0 {
		t.Errorf("still waiting: %+v, %v", tables, err)
	}
}
