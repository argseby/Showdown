package server

import (
	"io"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync/atomic"
	"testing"
	"time"
)

func TestAppsIsEmptyWithoutAnAddress(t *testing.T) {
	rec := do(t, newTestServer(t, "").Handler(), http.MethodGet, "/api/apps", nil)
	if got := strings.TrimSpace(rec.Body.String()); rec.Code != http.StatusOK || got != "[]" {
		t.Fatalf("got %d %s, want 200 []", rec.Code, got)
	}
}

func TestAppsAsksOnceAMinuteAndKeepsTheLastAnswer(t *testing.T) {
	const list = `[{"id":"showdown","version":"1.11.0","status":null}]`
	var asked atomic.Int32
	var answer atomic.Value
	answer.Store(list)
	other := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		asked.Add(1)
		_, _ = io.WriteString(w, answer.Load().(string))
	}))
	defer other.Close()

	s := newTestServer(t, "")
	now := time.Now()
	s.now = func() time.Time { return now }
	s.apps = newAppStatus(other.URL)
	check := func(wantAsked int32) {
		t.Helper()
		rec := do(t, s.Handler(), http.MethodGet, "/api/apps", nil)
		if got := strings.TrimSpace(rec.Body.String()); got != list {
			t.Errorf("got %s, want %s", got, list)
		}
		if got := asked.Load(); got != wantAsked {
			t.Errorf("asked %d times, want %d", got, wantAsked)
		}
	}
	check(1)
	check(1)
	// A page instead of the list changes nothing.
	answer.Store("<!doctype html>")
	now = now.Add(appStatusKeep)
	check(2)
}
