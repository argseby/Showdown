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

	"showdown/internal/muffin"
)

const muffinSecret = "a-shared-secret-of-32-characters"

// fakeMuffin is the other side of docs/muffin.md.
type fakeMuffin struct {
	*httptest.Server
	mu sync.Mutex
	// connected holds the profiles whose code was entered, by name.
	connected map[string]string
	down      bool
	got       []string
	families  []muffin.Family
}

func newFakeMuffin(t *testing.T) *fakeMuffin {
	f := &fakeMuffin{connected: map[string]string{}}
	f.Server = httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		f.mu.Lock()
		defer f.mu.Unlock()
		raw, _ := io.ReadAll(r.Body)
		if muffin.Sign(muffinSecret, raw, signedAt(r)) != r.Header.Get("X-Muffin-Signature") {
			w.WriteHeader(http.StatusBadRequest)
			return
		}
		if f.down {
			w.WriteHeader(http.StatusInternalServerError)
			return
		}
		var m struct {
			Action  string
			Account muffin.Account
		}
		_ = json.Unmarshal(raw, &m)
		f.got = append(f.got, m.Action+" "+m.Account.Name)
		_, known := f.connected[m.Account.Ref]
		if m.Account.Family != nil {
			f.families = append(f.families, *m.Account.Family)
			if m.Account.Family.Subject == "shared-1" {
				f.connected[m.Account.Ref] = m.Account.Name
				_, _ = io.WriteString(w, `{"connected":true}`)
				return
			}
		}
		switch m.Action {
		case "code":
			_, _ = io.WriteString(w, `{"code":"MK47TQ","expires_at":"2099-01-01T00:00:00Z"}`)
			return
		case "update":
			if known {
				f.connected[m.Account.Ref] = m.Account.Name
			}
		case "remove":
			delete(f.connected, m.Account.Ref)
			known = false
		}
		_ = json.NewEncoder(w).Encode(map[string]bool{"connected": known})
	}))
	t.Cleanup(f.Close)
	return f
}

func signedAt(r *http.Request) time.Time {
	t, _, _ := strings.Cut(strings.TrimPrefix(r.Header.Get("X-Muffin-Signature"), "t="), ",")
	var sec int64
	_ = json.Unmarshal([]byte(t), &sec)
	return time.Unix(sec, 0)
}

func (f *fakeMuffin) with(do func()) {
	f.mu.Lock()
	defer f.mu.Unlock()
	do()
}

func muffinHarness(t *testing.T) (*harness, *fakeMuffin) {
	t.Helper()
	f := newFakeMuffin(t)
	h := newHarness(t, t.TempDir(), "", map[string]string{
		"ACCOUNTS": "true", "MUFFIN_URL": f.URL, "MUFFIN_SECRET": muffinSecret, "MUFFIN_APP_URL": "https://muffin.example",
	})
	t.Cleanup(h.stop)
	return h, f
}

const muffinPath = "/api/accounts/me/muffin"

func TestMuffinOffByDefault(t *testing.T) {
	t.Parallel()
	h := newHarness(t, t.TempDir(), "", map[string]string{"ACCOUNTS": "true"})
	defer h.stop()
	ann := signUp(t, h, "ann")
	if _, cfg := h.request(http.MethodGet, "/api/config", "", nil); cfg["muffin"] != false {
		t.Errorf("config: %v", cfg)
	}
	if status, out := h.request(http.MethodPost, muffinPath+"/code", ann, nil); status != http.StatusNotFound || errCode(out) != "muffin_disabled" {
		t.Errorf("code: %d %v", status, out)
	}
	h.s.RunMuffin(context.Background())
}

func TestMuffinNeedsAProfile(t *testing.T) {
	t.Parallel()
	h, f := muffinHarness(t)
	for _, r := range [][2]string{{http.MethodGet, ""}, {http.MethodDelete, ""}, {http.MethodPost, "/code"}} {
		if status, _ := h.request(r[0], muffinPath+r[1], "", nil); status != http.StatusUnauthorized {
			t.Errorf("%s %s without a profile: %d", r[0], r[1], status)
		}
	}
	// Muffin does not hear of a player who never asked.
	ann := signUp(t, h, "ann")
	if status, out := h.request(http.MethodGet, muffinPath, ann, nil); status != http.StatusOK || out["connected"] != false {
		t.Errorf("state: %d %v", status, out)
	}
	h.s.RunMuffin(context.Background())
	f.with(func() {
		if len(f.got) != 0 {
			t.Errorf("sent %v", f.got)
		}
	})
}

func TestMuffinConnection(t *testing.T) {
	t.Parallel()
	h, f := muffinHarness(t)
	ann := signUp(t, h, "ann")
	id := accountID(t, h, "ann")
	status, out := h.request(http.MethodPost, muffinPath+"/code", ann, nil)
	if status != http.StatusOK || out["code"] != "MK47TQ" || out["link"] != "https://muffin.example/#/apps/showdown/verbinden?code=MK47TQ" {
		t.Fatalf("code: %d %v", status, out)
	}
	state := func() any {
		t.Helper()
		status, out := h.request(http.MethodGet, muffinPath, ann, nil)
		if status != http.StatusOK {
			t.Fatalf("state: %d %v", status, out)
		}
		return out["connected"]
	}
	if state() != false {
		t.Error("connected before the code was entered")
	}
	f.with(func() { f.connected[id] = "ann" })
	if state() != true {
		t.Error("not connected afterwards")
	}

	// A new name arrives without anybody asking.
	if status, _ := h.request(http.MethodPatch, "/api/accounts/me", ann, map[string]any{"display_name": "Anna"}); status != http.StatusOK {
		t.Fatalf("rename: %d", status)
	}
	deadline := time.Now().Add(5 * time.Second)
	for renamed := false; !renamed; {
		f.with(func() { renamed = f.connected[id] == "Anna" })
		if time.Now().After(deadline) {
			t.Fatal("the new name never arrived")
		}
		time.Sleep(10 * time.Millisecond)
	}

	// While Muffin is down, nothing claims to be disconnected.
	f.with(func() { f.down = true })
	if status, out := h.request(http.MethodDelete, muffinPath, ann, nil); status != http.StatusBadGateway || errCode(out) != "muffin_unreachable" {
		t.Errorf("off while down: %d %v", status, out)
	}
	f.with(func() { f.down = false })
	if status, _ := h.request(http.MethodDelete, muffinPath, ann, nil); status != http.StatusNoContent {
		t.Errorf("off: %d", status)
	}
	f.with(func() {
		if len(f.connected) != 0 {
			t.Error("still connected")
		}
		f.got = nil
	})
	h.s.RunMuffin(context.Background())
	f.with(func() {
		if len(f.got) != 0 {
			t.Errorf("sent after the end: %v", f.got)
		}
	})
}

// A code nobody entered is forgotten, but not before it has expired.
func TestMuffinForgetsAnUnusedCode(t *testing.T) {
	t.Parallel()
	h, f := muffinHarness(t)
	clock := time.Now()
	h.s.now = func() time.Time { return clock }
	ann := signUp(t, h, "ann")
	h.request(http.MethodPost, muffinPath+"/code", ann, nil)
	sent := func() (n int) {
		f.with(func() { f.got = nil })
		h.s.RunMuffin(context.Background())
		f.with(func() { n = len(f.got) })
		return n
	}
	if sent() != 1 {
		t.Error("forgotten too early")
	}
	clock = clock.Add(11 * time.Minute)
	if sent() != 1 || sent() != 0 {
		t.Error("an unused code is not forgotten")
	}
}

// TestMuffinSharedID: whoever allows the shared ID in revoked connects
// without a code, for as long as they allow it.
func TestMuffinSharedID(t *testing.T) {
	t.Parallel()
	const family = "https://operator.example"
	f, issuer := newFakeMuffin(t), newFakeRevoked(t)
	env := map[string]string{
		"REVOKED_ALLOW_PRIVATE_NETWORK": "true", "REVOKED_FAMILY": family,
		"MUFFIN_URL": f.URL, "MUFFIN_SECRET": muffinSecret, "MUFFIN_APP_URL": "https://muffin.example",
	}
	for k, v := range revokedOn {
		env[k] = v
	}
	h := newHarness(t, t.TempDir(), "", env)
	defer h.stop()

	signIn := func(shared map[string]string) map[string]any {
		t.Helper()
		_, out := h.request(http.MethodPost, "/api/accounts/revoked/start", "", map[string]string{})
		link, err := url.Parse(out["app_link"].(string))
		if err != nil {
			t.Fatal(err)
		}
		q := link.Query()
		if want := `"id_token":{"revoked_family":{"value":"` + family + `"}}`; !strings.Contains(q.Get("claims"), want) {
			t.Fatalf("claims = %s", q.Get("claims"))
		}
		issuer.nonce, issuer.family = q.Get("nonce"), shared
		deliverRevoked(t, h, url.Values{"code": {"c"}, "state": {q.Get("state")}, "iss": {issuer.URL}})
		_, res := h.request(http.MethodPost, "/api/accounts/revoked/wait", "", map[string]string{"wait": out["wait"].(string)})
		status, out := h.request(http.MethodPost, "/api/accounts/revoked/finish", "", map[string]string{"code": res["code"].(string)})
		if status != http.StatusOK {
			t.Fatalf("finish: %d %v", status, out)
		}
		return out
	}
	code := func(token string) map[string]any {
		t.Helper()
		status, out := h.request(http.MethodPost, muffinPath+"/code", token, nil)
		if status != http.StatusOK {
			t.Fatalf("code: %d %v", status, out)
		}
		return out
	}

	shared := map[string]string{"id": family, "sub": "shared-1"}
	_, out := h.request(http.MethodPost, "/api/accounts/revoked/claim", "", map[string]string{
		"claim": signIn(shared)["claim"].(string), "handle": "robin",
	})
	if out := code(out["token"].(string)); out["connected"] != true || out["code"] != nil {
		t.Errorf("with the shared ID: %v", out)
	}
	f.with(func() {
		if want := (muffin.Family{Issuer: issuer.URL, ID: family, Subject: "shared-1"}); len(f.families) != 1 || f.families[0] != want {
			t.Errorf("sent %v, want %v", f.families, want)
		}
		f.families = nil
	})

	// Not allowed any more, or for the apps of someone else: a code, and
	// Muffin hears nothing about it.
	for _, other := range []map[string]string{{"id": "https://other.example", "sub": "shared-1"}, nil} {
		if out := code(signIn(other)["token"].(string)); out["code"] != "MK47TQ" {
			t.Errorf("family %v: %v", other, out)
		}
	}
	f.with(func() {
		if len(f.families) != 0 {
			t.Errorf("still sent %v", f.families)
		}
	})
}
