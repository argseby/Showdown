package munkki

import (
	"context"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strings"
	"testing"
)

func TestSendCarriesTheSecretAndTheEvent(t *testing.T) {
	t.Parallel()
	var auth, body string
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		b, _ := io.ReadAll(r.Body)
		auth, body = r.Header.Get("Authorization"), string(b)
	}))
	defer srv.Close()
	err := New(srv.URL).Send(context.Background(), "s3cret", Event{
		ID: "e1", Kind: KindRecap, At: 5, Data: json.RawMessage(`{"box":"AAEC"}`),
	})
	if err != nil {
		t.Fatal(err)
	}
	if auth != "Bearer s3cret" {
		t.Errorf("authorization = %q", auth)
	}
	if want := `{"v":1,"type":"event","id":"e1","kind":"session_recap","at":5,"data":{"box":"AAEC"}}`; body != want {
		t.Errorf("body = %s\nwant   %s", body, want)
	}
	if err := New(srv.URL).Status(context.Background(), "s3cret"); err != nil {
		t.Fatal(err)
	}
	if want := `{"v":1,"type":"status"}`; body != want {
		t.Errorf("status body = %s, want %s", body, want)
	}
}

func TestAnswers(t *testing.T) {
	t.Parallel()
	for status, want := range map[int]error{
		200: nil, 204: nil,
		401: ErrNotConnected, 410: ErrNotConnected,
		400: ErrRefused, 409: ErrRefused, 413: ErrRefused, 422: ErrRefused,
	} {
		srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) { w.WriteHeader(status) }))
		if err := New(srv.URL).Status(context.Background(), "s"); !errors.Is(err, want) {
			t.Errorf("%d: %v, want %v", status, err, want)
		}
		srv.Close()
	}
	// A bad moment is neither: it is tried again.
	for _, status := range []int{403, 404, 429, 500, 503} {
		srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) { w.WriteHeader(status) }))
		err := New(srv.URL).Status(context.Background(), "s")
		if err == nil || errors.Is(err, ErrNotConnected) || errors.Is(err, ErrRefused) {
			t.Errorf("%d: %v, want a plain error", status, err)
		}
		srv.Close()
	}
}

func TestRedirectIsNotFollowed(t *testing.T) {
	t.Parallel()
	reached := false
	other := httptest.NewServer(http.HandlerFunc(func(http.ResponseWriter, *http.Request) { reached = true }))
	defer other.Close()
	srv := httptest.NewServer(http.RedirectHandler(other.URL, http.StatusTemporaryRedirect))
	defer srv.Close()
	if err := New(srv.URL).Status(context.Background(), "s"); err == nil {
		t.Error("a redirect counted as an answer")
	}
	if reached {
		t.Error("the secret was carried to another address")
	}
}

func TestAppLinkCarriesNoSecret(t *testing.T) {
	t.Parallel()
	secret := NewSecret()
	if len(secret) != 43 || secret == NewSecret() {
		t.Fatalf("secret %q", secret)
	}
	key := NewRecapKey()
	if len(key) != 43 || key == secret || key == NewRecapKey() {
		t.Fatalf("key %q", key)
	}
	link := AppLink(secret, key, "Showdown (poker.example)")
	if strings.Contains(link, secret) {
		t.Fatal("the link shows the secret")
	}
	u, err := url.Parse(link)
	if err != nil || u.Scheme != "munkki" || u.Host != "showdown" {
		t.Fatalf("link %q: %v", link, err)
	}
	if u.Query().Get("connect") != Fingerprint(secret) || u.Query().Get("name") != "Showdown (poker.example)" ||
		u.Query().Get("key") != key {
		t.Errorf("query %v", u.Query())
	}
	// Pinned, because the receiver computes the same thing in another language.
	if got := Fingerprint("abc"); got != "ungWv48Bz-pBQUDeXa4iI7ADYaOWF3qctBD_YfIAFa0" {
		t.Errorf("fingerprint = %s", got)
	}
}

// TestSealIsWhatTheAppOpens pins the example in docs/munkki.md: the app opens
// the box in another language.
func TestSealIsWhatTheAppOpens(t *testing.T) {
	t.Parallel()
	const key = "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8"
	nonce := []byte{0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11}
	got, err := seal(key, "e1", []byte(`{"v":1}`), nonce)
	if err != nil {
		t.Fatal(err)
	}
	if want := `{"box":"AAECAwQFBgcICQoLPCCgOf_Uv2Gxdvv_OTULED9jGx5DJg4"}`; string(got) != want {
		t.Errorf("data = %s\nwant   %s", got, want)
	}

	// Never the same box twice, and no key is no box.
	a, errA := Seal(key, "e1", []byte(`{"v":1}`))
	b, errB := Seal(key, "e1", []byte(`{"v":1}`))
	if errA != nil || errB != nil || string(a) == string(b) {
		t.Errorf("%s and %s, %v, %v", a, b, errA, errB)
	}
	for _, bad := range []string{"", "AAEC", "not base64!"} {
		if _, err := Seal(bad, "e1", nil); err == nil {
			t.Errorf("sealed with %q", bad)
		}
	}
}
