package server

import (
	"context"
	"errors"
	"net/http"
	"time"

	"showdown/internal/buildinfo"
	"showdown/internal/muffin"
	"showdown/internal/protocol"
	"showdown/internal/store"
)

// muffinCodeLifetime is how long Muffin keeps a code. Until then "not
// connected" may only mean that it was not entered yet.
const muffinCodeLifetime = 10 * time.Minute

// requireMuffin answers for a request that needs the feature and a profile.
func (s *Server) requireMuffin(w http.ResponseWriter, r *http.Request) (store.AccountRow, bool) {
	if !s.accountsOn(w) {
		return store.AccountRow{}, false
	}
	if s.muffin == nil {
		writeError(w, http.StatusNotFound, protocol.ErrMuffinOff, "this instance does not work with Muffin")
		return store.AccountRow{}, false
	}
	return s.requireAccount(w, r)
}

func muffinAccount(id, name string) muffin.Account {
	return muffin.Account{Ref: id, Name: name, Version: buildinfo.Version()}
}

// handleMuffinCode gets a code that connects the profile in Muffin. This is
// the first time Muffin hears of it.
func (s *Server) handleMuffinCode(w http.ResponseWriter, r *http.Request) {
	a, ok := s.requireMuffin(w, r)
	if !ok {
		return
	}
	// First, so that a profile Muffin knows of is never without its row.
	if err := s.store.SaveMuffinLink(r.Context(), a.ID, s.now().UnixMilli()); err != nil {
		s.log.Error("save muffin link", "err", err)
		writeError(w, http.StatusInternalServerError, protocol.ErrInternal, "could not prepare the connection")
		return
	}
	account := muffinAccount(a.ID, a.DisplayName)
	account.Device = muffin.Browser(r.UserAgent())
	idents, err := s.store.AccountIdentities(r.Context(), a.ID)
	if err != nil {
		s.log.Error("account identities", "err", err)
	}
	for _, i := range idents {
		if i.Family != "" {
			account.Family = &muffin.Family{Issuer: i.Issuer, ID: i.Family, Subject: i.FamilySubject}
		}
	}
	code, err := s.muffin.NewCode(r.Context(), account)
	if err != nil {
		s.log.Warn("muffin code", "err", err)
		writeError(w, http.StatusBadGateway, protocol.ErrMuffinUnreachable, "Muffin has no code at the moment")
		return
	}
	s.audit(r, "muffin_code", "", "", map[string]any{"account": a.ID})
	if code.Connected {
		writeJSON(w, http.StatusOK, map[string]any{"connected": true})
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{
		"code": code.Code, "expires_at": code.ExpiresAt.UnixMilli(), "link": s.muffin.Link(code.Code),
	})
}

// handleMuffin says whether the profile is connected. Muffin is only asked
// about a profile it has heard of before.
func (s *Server) handleMuffin(w http.ResponseWriter, r *http.Request) {
	a, ok := s.requireMuffin(w, r)
	if !ok {
		return
	}
	l, err := s.store.MuffinLink(r.Context(), a.ID)
	if errors.Is(err, store.ErrNotFound) {
		writeJSON(w, http.StatusOK, map[string]any{"connected": false})
		return
	}
	if err != nil {
		s.log.Error("muffin link", "err", err)
		writeError(w, http.StatusInternalServerError, protocol.ErrInternal, "could not read the connection")
		return
	}
	connected, err := s.tellMuffin(r.Context(), l)
	if err != nil {
		s.log.Warn("muffin update", "err", err)
		writeError(w, http.StatusBadGateway, protocol.ErrMuffinUnreachable, "Muffin does not answer at the moment")
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"connected": connected})
}

// handleMuffinOff ends the connection. Only Muffin can do that, so it has to
// have answered.
func (s *Server) handleMuffinOff(w http.ResponseWriter, r *http.Request) {
	a, ok := s.requireMuffin(w, r)
	if !ok {
		return
	}
	if err := s.muffin.Remove(r.Context(), a.ID); err != nil {
		s.log.Warn("muffin remove", "err", err)
		writeError(w, http.StatusBadGateway, protocol.ErrMuffinUnreachable, "Muffin does not answer at the moment")
		return
	}
	if err := s.store.DeleteMuffinLink(r.Context(), a.ID); err != nil {
		s.log.Error("delete muffin link", "err", err)
		writeError(w, http.StatusInternalServerError, protocol.ErrInternal, "could not end the connection")
		return
	}
	s.audit(r, "muffin_disconnected", "", "", map[string]any{"account": a.ID})
	w.WriteHeader(http.StatusNoContent)
}

// tellMuffin sends the name and the version of a profile, and forgets the
// profile when it is not connected any more.
func (s *Server) tellMuffin(ctx context.Context, l store.MuffinLinkRow) (bool, error) {
	connected, err := s.muffin.Update(ctx, muffinAccount(l.AccountID, l.DisplayName))
	if err != nil {
		return false, err
	}
	if !connected && s.now().Sub(time.UnixMilli(l.AskedAt)) > muffinCodeLifetime {
		return false, s.store.DeleteMuffinLink(ctx, l.AccountID)
	}
	return connected, nil
}

// muffinRenamed passes on a new name, without anybody waiting for it. If
// Muffin does not answer, it hears of it at the next start.
func (s *Server) muffinRenamed(ctx context.Context, accountID string) {
	if s.muffin == nil {
		return
	}
	ctx = context.WithoutCancel(ctx)
	go func() {
		l, err := s.store.MuffinLink(ctx, accountID)
		if err == nil {
			_, err = s.tellMuffin(ctx, l)
		}
		if err != nil && !errors.Is(err, store.ErrNotFound) {
			s.log.Warn("muffin update", "err", err)
		}
	}()
}

// RunMuffin tells Muffin once about every connected profile. A new version
// comes with a start, so nothing has to be watched afterwards.
func (s *Server) RunMuffin(ctx context.Context) {
	if s.muffin == nil {
		return
	}
	links, err := s.store.MuffinLinks(ctx)
	if err != nil {
		s.log.Error("muffin links", "err", err)
		return
	}
	for _, l := range links {
		if ctx.Err() != nil {
			return
		}
		if _, err := s.tellMuffin(ctx, l); err != nil {
			s.log.Warn("muffin update", "err", err)
		}
	}
}
