package server

import (
	"context"
	"encoding/json"
	"io"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strings"
	"sync"
	"testing"
	"time"

	"showdown/internal/munkki"
	"showdown/internal/store"
)

// fakeMunkki is the receiver of docs/munkki.md. Like the real one it only
// ever holds fingerprints.
type fakeMunkki struct {
	*httptest.Server
	mu       sync.Mutex
	approved map[string]bool
	// status, when set, is the answer to everything.
	status int
	got    []gotEvent
	asked  int
}

type gotEvent struct {
	fingerprint, id, kind, raw string
}

func newFakeMunkki(t *testing.T) *fakeMunkki {
	f := &fakeMunkki{approved: map[string]bool{}}
	f.Server = httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		f.mu.Lock()
		defer f.mu.Unlock()
		f.asked++
		raw, _ := io.ReadAll(r.Body)
		var m struct {
			V              int
			Type, ID, Kind string
		}
		if err := json.Unmarshal(raw, &m); err != nil || m.V != 1 {
			w.WriteHeader(http.StatusBadRequest)
			return
		}
		who := munkki.Fingerprint(strings.TrimPrefix(r.Header.Get("Authorization"), "Bearer "))
		if m.Type == "event" {
			f.got = append(f.got, gotEvent{who, m.ID, m.Kind, string(raw)})
		}
		switch {
		case f.status != 0:
			w.WriteHeader(f.status)
		case !f.approved[who]:
			w.WriteHeader(http.StatusUnauthorized)
		case m.Type == "disconnect":
			delete(f.approved, who)
		}
	}))
	t.Cleanup(f.Close)
	return f
}

func (f *fakeMunkki) answer(status int) {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.status = status
}

func (f *fakeMunkki) approve(fingerprint string, yes bool) {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.approved[fingerprint] = yes
}

func (f *fakeMunkki) isApproved(fingerprint string) bool {
	f.mu.Lock()
	defer f.mu.Unlock()
	return f.approved[fingerprint]
}

func (f *fakeMunkki) recaps() []gotEvent {
	f.mu.Lock()
	defer f.mu.Unlock()
	return append([]gotEvent{}, f.got...)
}

func munkkiHarness(t *testing.T) (*harness, *fakeMunkki, *time.Time) {
	t.Helper()
	f := newFakeMunkki(t)
	h := newHarness(t, t.TempDir(), "", map[string]string{"ACCOUNTS": "true", "MUNKKI_URL": f.URL})
	t.Cleanup(h.stop)
	// Moved by hand: the waits between attempts are up to an hour.
	clock := time.Now()
	h.s.now = func() time.Time { return clock }
	return h, f, &clock
}

// connectMunkki takes a player through it and returns the fingerprint their
// phone approved.
func connectMunkki(t *testing.T, h *harness, f *fakeMunkki, clock *time.Time, token string) string {
	t.Helper()
	status, out := h.request(http.MethodPost, "/api/accounts/me/munkki/connect", token, nil)
	if status != http.StatusOK {
		t.Fatalf("connect: %d %v", status, out)
	}
	link, err := url.Parse(out["app_link"].(string))
	if err != nil || link.Scheme != "munkki" {
		t.Fatalf("link %v: %v", out["app_link"], err)
	}
	fingerprint := link.Query().Get("connect")
	wait := func() map[string]any {
		*clock = clock.Add(2 * time.Second)
		status, out := h.request(http.MethodPost, "/api/accounts/me/munkki/wait", token, nil)
		if status != http.StatusOK {
			t.Fatalf("wait: %d %v", status, out)
		}
		return out
	}
	if out := wait(); out["done"] != false || out["reachable"] != true {
		t.Fatalf("before the approval: %v", out)
	}
	f.approve(fingerprint, true)
	if out := wait(); out["done"] != true {
		t.Fatalf("after the approval: %v", out)
	}
	return fingerprint
}

func munkkiState(t *testing.T, h *harness, token string) map[string]any {
	t.Helper()
	status, out := h.request(http.MethodGet, "/api/accounts/me/munkki", token, nil)
	if status != http.StatusOK {
		t.Fatalf("state: %d %v", status, out)
	}
	return out
}

func accountID(t *testing.T, h *harness, handle string) string {
	t.Helper()
	a, err := h.st.GetAccountByHandle(context.Background(), handle)
	if err != nil {
		t.Fatal(err)
	}
	return a.ID
}

func queueRecap(t *testing.T, h *harness, id, account string, at time.Time) {
	t.Helper()
	err := h.st.QueueRecaps(context.Background(), "no table", 1, []store.MunkkiEventRow{
		{ID: id, AccountID: account, Kind: munkki.KindRecap, Data: []byte(`{"players":2}`), At: at.UnixMilli()},
	})
	if err != nil {
		t.Fatal(err)
	}
}

func TestMunkkiOffByDefault(t *testing.T) {
	t.Parallel()
	h := newHarness(t, t.TempDir(), "", map[string]string{"ACCOUNTS": "true"})
	defer h.stop()
	ann := signUp(t, h, "ann")
	if _, cfg := h.request(http.MethodGet, "/api/config", "", nil); cfg["munkki"] != false {
		t.Errorf("config: %v", cfg)
	}
	status, out := h.request(http.MethodPost, "/api/accounts/me/munkki/connect", ann, nil)
	if status != http.StatusNotFound || errCode(out) != "munkki_disabled" {
		t.Errorf("connect: %d %v", status, out)
	}
	// Returns at once instead of running.
	h.s.RunMunkki(context.Background())
}

func TestMunkkiNeedsAProfile(t *testing.T) {
	t.Parallel()
	h, _, _ := munkkiHarness(t)
	if _, cfg := h.request(http.MethodGet, "/api/config", "", nil); cfg["munkki"] != true {
		t.Errorf("config: %v", cfg)
	}
	for _, r := range [][2]string{
		{http.MethodGet, ""}, {http.MethodDelete, ""}, {http.MethodPost, "/connect"}, {http.MethodPost, "/wait"},
	} {
		if status, _ := h.request(r[0], "/api/accounts/me/munkki"+r[1], "", nil); status != http.StatusUnauthorized {
			t.Errorf("%s %s without a profile: %d", r[0], r[1], status)
		}
	}
}

// The whole way: two profiles connect, play a real round over the table, and
// the winner's Munkki — and nobody else's — hears about it, once.
func TestMunkkiOutageDelaysARecap(t *testing.T) {
	t.Parallel()
	h, f, clock := munkkiHarness(t)
	ann := signUp(t, h, "ann")
	connectMunkki(t, h, f, clock, ann)
	queueRecap(t, h, "w1", accountID(t, h, "ann"), *clock)

	f.answer(http.StatusServiceUnavailable)
	h.s.sendRecaps(context.Background())
	h.s.sendRecaps(context.Background()) // not due yet
	if n := len(f.recaps()); n != 1 {
		t.Fatalf("%d attempts, want 1", n)
	}
	*clock = clock.Add(11 * time.Second)
	h.s.sendRecaps(context.Background())
	*clock = clock.Add(11 * time.Second)
	h.s.sendRecaps(context.Background()) // the second wait is longer
	if n := len(f.recaps()); n != 2 {
		t.Fatalf("%d attempts, want 2", n)
	}
	f.answer(0)
	*clock = clock.Add(20 * time.Second)
	h.s.sendRecaps(context.Background())
	got := f.recaps()
	if len(got) != 3 || got[0].id != "w1" || got[2].id != "w1" {
		t.Fatalf("attempts: %+v", got)
	}
	if s := munkkiState(t, h, ann); s["waiting"] != 0.0 || s["connected"] != true {
		t.Errorf("state: %v", s)
	}

	// One that nobody wanted for a day is let go.
	queueRecap(t, h, "w2", accountID(t, h, "ann"), *clock)
	f.answer(http.StatusServiceUnavailable)
	*clock = clock.Add(25 * time.Hour)
	h.s.sendRecaps(context.Background())
	if s := munkkiState(t, h, ann); s["waiting"] != 0.0 || len(f.recaps()) != 3 {
		t.Errorf("an old recap was kept or sent: %v", s)
	}
}

func TestMunkkiRefusalDoesNotBlockTheNextRecap(t *testing.T) {
	t.Parallel()
	h, f, clock := munkkiHarness(t)
	ann := signUp(t, h, "ann")
	connectMunkki(t, h, f, clock, ann)
	queueRecap(t, h, "w1", accountID(t, h, "ann"), *clock)
	queueRecap(t, h, "w2", accountID(t, h, "ann"), *clock)
	f.answer(http.StatusUnprocessableEntity)
	h.s.sendRecaps(context.Background())
	if n := len(f.recaps()); n != 2 {
		t.Errorf("%d sent, want both", n)
	}
	if s := munkkiState(t, h, ann); s["waiting"] != 0.0 || s["connected"] != true {
		t.Errorf("state: %v", s)
	}
}

func TestMunkkiEndedOnThePhone(t *testing.T) {
	t.Parallel()
	h, f, clock := munkkiHarness(t)
	ann, ben := signUp(t, h, "ann"), signUp(t, h, "ben")
	annsPhone := connectMunkki(t, h, f, clock, ann)
	connectMunkki(t, h, f, clock, ben)
	queueRecap(t, h, "a1", accountID(t, h, "ann"), *clock)
	queueRecap(t, h, "a2", accountID(t, h, "ann"), *clock)
	queueRecap(t, h, "b1", accountID(t, h, "ben"), clock.Add(time.Millisecond))
	*clock = clock.Add(time.Second)
	f.approve(annsPhone, false)
	h.s.sendRecaps(context.Background())
	if n := len(f.recaps()); n != 2 {
		t.Errorf("%d sent, want one of ann's and ben's: %+v", n, f.recaps())
	}
	if s := munkkiState(t, h, ann); s["connected"] != false || s["trouble"] != "gone" || s["waiting"] != 0.0 {
		t.Errorf("ann: %v", s)
	}
	if s := munkkiState(t, h, ben); s["connected"] != true || s["waiting"] != 0.0 {
		t.Errorf("ben: %v", s)
	}
	// Connecting again is all it takes.
	connectMunkki(t, h, f, clock, ann)
	if s := munkkiState(t, h, ann); s["connected"] != true || s["trouble"] != "" {
		t.Errorf("ann again: %v", s)
	}
}

func TestMunkkiTurnedOffInShowdown(t *testing.T) {
	t.Parallel()
	h, f, clock := munkkiHarness(t)
	ann := signUp(t, h, "ann")
	phone := connectMunkki(t, h, f, clock, ann)
	queueRecap(t, h, "w1", accountID(t, h, "ann"), *clock)
	if status, _ := h.request(http.MethodDelete, "/api/accounts/me/munkki", ann, nil); status != http.StatusNoContent {
		t.Fatalf("off: %d", status)
	}
	if f.isApproved(phone) {
		t.Error("munkki was not told")
	}
	h.s.sendRecaps(context.Background())
	if len(f.recaps()) != 0 {
		t.Error("a recap was sent after turning it off")
	}

	// It ends here even while Munkki is down.
	connectMunkki(t, h, f, clock, ann)
	f.answer(http.StatusServiceUnavailable)
	if status, _ := h.request(http.MethodDelete, "/api/accounts/me/munkki", ann, nil); status != http.StatusNoContent {
		t.Fatalf("off during an outage: %d", status)
	}
	if s := munkkiState(t, h, ann); s["connected"] != false || s["trouble"] != "" {
		t.Errorf("state: %v", s)
	}
}

func TestMunkkiCodeOnTheScreen(t *testing.T) {
	t.Parallel()
	h, f, clock := munkkiHarness(t)
	ann := signUp(t, h, "ann")
	code := func() string {
		_, out := h.request(http.MethodPost, "/api/accounts/me/munkki/connect", ann, nil)
		return out["app_link"].(string)
	}
	wait := func() (int, map[string]any) {
		return h.request(http.MethodPost, "/api/accounts/me/munkki/wait", ann, nil)
	}
	first := code()
	if code() != first {
		t.Error("a second page spoiled the first one's code")
	}
	// Asking all the time does not reach Munkki all the time.
	for range 5 {
		wait()
	}
	if f.asked != 1 {
		t.Errorf("munkki was asked %d times", f.asked)
	}
	f.answer(http.StatusBadGateway)
	*clock = clock.Add(2 * time.Second)
	if status, out := wait(); status != http.StatusOK || out["done"] != false || out["reachable"] != false {
		t.Errorf("munkki down: %d %v", status, out)
	}
	*clock = clock.Add(11 * time.Minute)
	if status, out := wait(); status != http.StatusGone || errCode(out) != "munkki_connect_expired" {
		t.Errorf("an old code: %d %v", status, out)
	}
	if code() == first {
		t.Error("an old code came back")
	}
}
