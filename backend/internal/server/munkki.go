package server

import (
	"context"
	"errors"
	"net/http"
	"sync"
	"time"

	"showdown/internal/munkki"
	"showdown/internal/protocol"
	"showdown/internal/store"
)

const (
	// munkkiEvery is how often the evenings and the waiting recaps are
	// looked over: two small queries, and often enough for the first retry.
	munkkiEvery = 5 * time.Second
	munkkiBatch = 50
	// munkkiKeep is how long an evening is worth telling about.
	munkkiKeep = 24 * time.Hour
	// munkkiConnectLifetime is how long a code on the screen is good for.
	munkkiConnectLifetime = 10 * time.Minute
	// munkkiAskEvery keeps a page that asks too often from being passed on
	// to Munkki.
	munkkiAskEvery = time.Second
)

// munkkiBackoff is the wait after each failed attempt; the last one repeats.
var munkkiBackoff = []time.Duration{
	10 * time.Second, 30 * time.Second, 2 * time.Minute, 10 * time.Minute, 30 * time.Minute, time.Hour,
}

// munkkiPending is a connection on the player's screen that they have not
// approved yet.
type munkkiPending struct {
	secret  string
	key     string
	expires time.Time
	asked   time.Time
}

// munkkiConnects holds those, one per profile. None outlives a restart: the
// player opens the dialog again.
type munkkiConnects struct {
	mu   sync.Mutex
	open map[string]munkkiPending
}

// start hands out the profile's code. One that is still on a screen
// somewhere stays the same, so that two open pages do not spoil each other.
func (c *munkkiConnects) start(accountID string, now time.Time) munkkiPending {
	c.mu.Lock()
	defer c.mu.Unlock()
	for id, p := range c.open {
		if now.After(p.expires) {
			delete(c.open, id)
		}
	}
	if p, ok := c.open[accountID]; ok && p.expires.Sub(now) > munkkiConnectLifetime/2 {
		return p
	}
	p := munkkiPending{secret: munkki.NewSecret(), key: munkki.NewRecapKey(), expires: now.Add(munkkiConnectLifetime)}
	c.open[accountID] = p
	return p
}

// ask returns the open connection and whether it is time to ask Munkki.
func (c *munkkiConnects) ask(accountID string, now time.Time) (p munkkiPending, due, ok bool) {
	c.mu.Lock()
	defer c.mu.Unlock()
	p, ok = c.open[accountID]
	if !ok || now.After(p.expires) {
		delete(c.open, accountID)
		return munkkiPending{}, false, false
	}
	if now.Sub(p.asked) < munkkiAskEvery {
		return p, false, true
	}
	p.asked = now
	c.open[accountID] = p
	return p, true, true
}

// finish takes the connection out. True for one caller only, however many
// pages were asking.
func (c *munkkiConnects) finish(accountID, secret string) bool {
	c.mu.Lock()
	defer c.mu.Unlock()
	if c.open[accountID].secret != secret {
		return false
	}
	delete(c.open, accountID)
	return true
}

func (c *munkkiConnects) drop(accountID string) {
	c.mu.Lock()
	defer c.mu.Unlock()
	delete(c.open, accountID)
}

// requireMunkki answers for a request that needs the feature and a profile.
func (s *Server) requireMunkki(w http.ResponseWriter, r *http.Request) (store.AccountRow, bool) {
	if !s.accountsOn(w) {
		return store.AccountRow{}, false
	}
	if s.munkki == nil {
		writeError(w, http.StatusNotFound, protocol.ErrMunkkiOff, "this instance does not send recaps to Munkki")
		return store.AccountRow{}, false
	}
	return s.requireAccount(w, r)
}

// handleMunkkiConnect prepares a connection for the page to show.
func (s *Server) handleMunkkiConnect(w http.ResponseWriter, r *http.Request) {
	a, ok := s.requireMunkki(w, r)
	if !ok {
		return
	}
	p := s.munkkiConnects.start(a.ID, s.now())
	writeJSON(w, http.StatusOK, map[string]any{
		"app_link":   munkki.AppLink(p.secret, p.key, s.nowPlayingName()),
		"expires_at": p.expires.UnixMilli(),
	})
}

// handleMunkkiWait is what the page asks while it shows the code.
func (s *Server) handleMunkkiWait(w http.ResponseWriter, r *http.Request) {
	a, ok := s.requireMunkki(w, r)
	if !ok {
		return
	}
	p, due, ok := s.munkkiConnects.ask(a.ID, s.now())
	if !ok {
		// Another page of theirs may have finished it.
		if l, err := s.store.MunkkiLink(r.Context(), a.ID); err == nil && l.Trouble == "" {
			writeJSON(w, http.StatusOK, map[string]any{"done": true, "reachable": true})
			return
		}
		writeError(w, http.StatusGone, protocol.ErrMunkkiExpired, "that code is no longer valid")
		return
	}
	if !due {
		writeJSON(w, http.StatusOK, map[string]any{"done": false, "reachable": true})
		return
	}
	switch err := s.munkki.Status(r.Context(), p.secret); {
	case errors.Is(err, munkki.ErrNotConnected):
		writeJSON(w, http.StatusOK, map[string]any{"done": false, "reachable": true})
		return
	case err != nil:
		s.log.Warn("munkki status", "err", err)
		writeJSON(w, http.StatusOK, map[string]any{"done": false, "reachable": false})
		return
	}
	if s.munkkiConnects.finish(a.ID, p.secret) {
		row := store.MunkkiLinkRow{AccountID: a.ID, Secret: p.secret, RecapKey: p.key, CreatedAt: s.now().UnixMilli()}
		if err := s.store.SaveMunkkiLink(r.Context(), row); err != nil {
			s.log.Error("save munkki link", "err", err)
			writeError(w, http.StatusInternalServerError, protocol.ErrInternal, "could not save the connection")
			return
		}
		s.audit(r, "munkki_connected", "", "", map[string]any{"account": a.ID})
	}
	writeJSON(w, http.StatusOK, map[string]any{"done": true, "reachable": true})
}

// handleMunkki says where the profile's connection stands.
func (s *Server) handleMunkki(w http.ResponseWriter, r *http.Request) {
	a, ok := s.requireMunkki(w, r)
	if !ok {
		return
	}
	l, err := s.store.MunkkiLink(r.Context(), a.ID)
	if errors.Is(err, store.ErrNotFound) {
		writeJSON(w, http.StatusOK, map[string]any{"connected": false, "trouble": "", "waiting": 0})
		return
	}
	waiting := 0
	if err == nil {
		waiting, err = s.store.CountMunkkiEvents(r.Context(), a.ID)
	}
	if err != nil {
		s.log.Error("munkki link", "err", err)
		writeError(w, http.StatusInternalServerError, protocol.ErrInternal, "could not read the connection")
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"connected": l.Trouble == "", "trouble": l.Trouble, "waiting": waiting})
}

// handleMunkkiOff ends the connection. Munkki is told, but the player asked
// for this to stop, so it stops here whether or not Munkki answers.
func (s *Server) handleMunkkiOff(w http.ResponseWriter, r *http.Request) {
	a, ok := s.requireMunkki(w, r)
	if !ok {
		return
	}
	s.munkkiConnects.drop(a.ID)
	l, err := s.store.MunkkiLink(r.Context(), a.ID)
	if errors.Is(err, store.ErrNotFound) {
		w.WriteHeader(http.StatusNoContent)
		return
	}
	if err == nil {
		err = s.store.DeleteMunkkiLink(r.Context(), a.ID)
	}
	if err != nil {
		s.log.Error("end munkki link", "err", err)
		writeError(w, http.StatusInternalServerError, protocol.ErrInternal, "could not end the connection")
		return
	}
	if l.Trouble == "" {
		if err := s.munkki.Disconnect(r.Context(), l.Secret); err != nil && !errors.Is(err, munkki.ErrNotConnected) {
			s.log.Warn("munkki disconnect", "err", err)
		}
	}
	s.audit(r, "munkki_disconnected", "", "", map[string]any{"account": a.ID})
	w.WriteHeader(http.StatusNoContent)
}

// RunMunkki makes and sends recaps until ctx is done. It is started by the
// binary and does nothing on an instance without MUNKKI_URL.
func (s *Server) RunMunkki(ctx context.Context) {
	if s.munkki == nil {
		return
	}
	ticker := time.NewTicker(munkkiEvery)
	defer ticker.Stop()
	for {
		s.makeRecaps(ctx)
		s.sendRecaps(ctx)
		select {
		case <-ctx.Done():
			return
		case <-ticker.C:
		}
	}
}

// sendRecaps sends what is due. When Munkki cannot be reached it stops at the
// first recap instead of waiting for every one of them in turn.
func (s *Server) sendRecaps(ctx context.Context) {
	if s.munkki == nil || ctx.Err() != nil {
		return
	}
	if n, err := s.store.ExpireMunkkiEvents(ctx, s.now().Add(-munkkiKeep).UnixMilli()); err != nil {
		s.log.Error("expire munkki events", "err", err)
	} else if n > 0 {
		s.log.Warn("recaps not delivered to munkki in time", "count", n)
	}
	due, err := s.store.DueMunkkiEvents(ctx, s.now().UnixMilli(), munkkiBatch)
	if err != nil {
		s.log.Error("due munkki events", "err", err)
		return
	}
	ended := map[string]bool{}
	for _, e := range due {
		if ended[e.AccountID] {
			continue
		}
		box, err := munkki.Seal(e.RecapKey, e.ID, e.Data)
		if err != nil {
			s.log.Error("seal recap", "err", err)
			if err := s.store.DeleteMunkkiEvent(ctx, e.ID); err != nil {
				s.log.Error("munkki event", "err", err)
				return
			}
			continue
		}
		err = s.munkki.Send(ctx, e.Secret, munkki.Event{ID: e.ID, Kind: e.Kind, At: e.At, Data: box})
		switch {
		case ctx.Err() != nil:
			// Shutting down: the recap stays and is sent after the restart.
			return
		case errors.Is(err, munkki.ErrNotConnected):
			ended[e.AccountID] = true
			err = s.store.EndMunkkiLink(ctx, e.AccountID, e.Secret)
		case errors.Is(err, munkki.ErrRefused):
			s.log.Warn("munkki refused a recap", "kind", e.Kind, "err", err)
			err = s.store.DeleteMunkkiEvent(ctx, e.ID)
		case err != nil:
			s.log.Warn("munkki unreachable; will retry", "attempt", e.Attempts+1, "err", err)
			wait := munkkiBackoff[min(e.Attempts, len(munkkiBackoff)-1)]
			if err := s.store.PostponeMunkkiEvent(ctx, e.ID, s.now().Add(wait).UnixMilli()); err != nil {
				s.log.Error("postpone munkki event", "err", err)
			}
			return
		default:
			err = s.store.DeleteMunkkiEvent(ctx, e.ID)
		}
		if err != nil {
			s.log.Error("munkki event", "err", err)
			return
		}
	}
}
