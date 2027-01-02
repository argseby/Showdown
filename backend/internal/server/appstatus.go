package server

import (
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"sync"
	"time"
)

// appStatus passes on what Muffin knows about the apps of kiunke.dev, for the
// badge in the footer of the start page. One answer serves everyone for a
// minute, so the number of visitors makes no difference to the other side.
type appStatus struct {
	url  string
	http *http.Client

	mu    sync.Mutex
	asked time.Time
	last  json.RawMessage
}

// The list is small; anything larger is not the list.
const (
	appStatusKeep     = time.Minute
	appStatusMaxBytes = 64 << 10
)

func newAppStatus(url string) *appStatus {
	return &appStatus{url: url, last: json.RawMessage("[]"), http: &http.Client{
		Timeout:       3 * time.Second,
		CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse },
	}}
}

// get returns the last good answer. When the other side is silent it stays:
// every state carries its own time, and the client ignores old ones.
func (a *appStatus) get(now time.Time) json.RawMessage {
	a.mu.Lock()
	defer a.mu.Unlock()
	if a.asked.IsZero() || now.Sub(a.asked) >= appStatusKeep {
		a.asked = now
		if list, err := a.ask(); err == nil {
			a.last = list
		}
	}
	return a.last
}

func (a *appStatus) ask() (json.RawMessage, error) {
	resp, err := a.http.Get(a.url)
	if err != nil {
		return nil, err
	}
	defer func() { _ = resp.Body.Close() }()
	if resp.StatusCode != http.StatusOK {
		return nil, errors.New(resp.Status)
	}
	raw, err := io.ReadAll(io.LimitReader(resp.Body, appStatusMaxBytes))
	if err != nil {
		return nil, err
	}
	var list []json.RawMessage
	if err := json.Unmarshal(raw, &list); err != nil {
		return nil, err
	}
	return raw, nil
}

// handleApps answers with an empty list where the operator named no address,
// and then nothing is ever asked.
func (s *Server) handleApps(w http.ResponseWriter, _ *http.Request) {
	list := json.RawMessage("[]")
	if s.apps != nil {
		list = s.apps.get(s.now())
	}
	w.Header().Set("Cache-Control", "no-cache")
	writeJSON(w, http.StatusOK, list)
}
