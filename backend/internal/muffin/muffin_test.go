package muffin

import (
	"context"
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"
)

// The same example stands in docs/muffin.md.
func TestSign(t *testing.T) {
	got := Sign("secret", []byte(`{"v":1}`), time.Unix(1798700000, 0))
	const want = "t=1798700000,v1=ab2fc9451cbca8250b1d65849a14b91c1bd8ca97fac47ebcb137a3226116fc0c"
	if got != want {
		t.Errorf("got %s", got)
	}
}

func TestClient(t *testing.T) {
	var body, signature string
	status, answer := http.StatusOK, `{"code":"MK47TQ","expires_at":"2026-12-31T12:10:00+00:00"}`
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		raw, _ := io.ReadAll(r.Body)
		body, signature = string(raw), r.Header.Get("X-Muffin-Signature")
		w.WriteHeader(status)
		_, _ = io.WriteString(w, answer)
	}))
	defer srv.Close()
	c := New(srv.URL, "secret", "https://muffin.example/")
	at := time.Unix(1798700000, 0)
	c.now = func() time.Time { return at }
	ctx := context.Background()

	code, err := c.NewCode(ctx, Account{Ref: "a1", Name: "Robin", Version: "1.11.0"})
	if err != nil || code.Code != "MK47TQ" || code.ExpiresAt.Unix() != 1798719000 {
		t.Fatalf("code %+v: %v", code, err)
	}
	if want := `{"v":1,"app":"showdown","action":"code","account":{"ref":"a1","name":"Robin","version":"1.11.0"}}`; body != want {
		t.Errorf("body %s", body)
	}
	if signature != Sign("secret", []byte(body), at) {
		t.Errorf("signature %s", signature)
	}
	if got := c.Link(code.Code); got != "https://muffin.example/#/apps/showdown/verbinden?code=MK47TQ" {
		t.Errorf("link %s", got)
	}

	answer = `{"connected":true}`
	if ok, err := c.Update(ctx, Account{Ref: "a1", Name: "Robin"}); !ok || err != nil {
		t.Errorf("update: %v %v", ok, err)
	}
	if err := c.Remove(ctx, "a1"); err != nil {
		t.Errorf("remove: %v", err)
	}
	status = http.StatusConflict
	if _, err := c.NewCode(ctx, Account{Ref: "a1", Name: "Robin"}); !errors.Is(err, ErrOff) {
		t.Errorf("switched off: %v", err)
	}
	status = http.StatusBadRequest
	if err := c.Remove(ctx, "a1"); err == nil {
		t.Error("a refused message counts as sent")
	}
}

func TestBrowser(t *testing.T) {
	for agent, want := range map[string]string{
		"Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36":                   "Chrome, Mac",
		"Mozilla/5.0 (iPhone; CPU iPhone OS 26_2 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.2 Mobile/15E148 Safari/604.1": "Safari, iPhone",
		"Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:146.0) Gecko/20100101 Firefox/146.0":                                                        "Firefox, Windows",
		"Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36 Edg/143.0.0.0":           "Edge, Windows",
		"curl/8.7.1": "",
	} {
		if got := Browser(agent); got != want {
			t.Errorf("%s: %q", agent, got)
		}
	}
}
