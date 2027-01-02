// Package server wires the HTTP mux: middleware, REST handlers and the
// WebSocket transport. It never touches game state directly; everything goes
// through the table registry.
package server

import (
	"context"
	"log/slog"
	"net/http"
	"sync"
	"time"

	"showdown/internal/buildinfo"
	"showdown/internal/config"
	"showdown/internal/muffin"
	"showdown/internal/munkki"
	"showdown/internal/revokedauth"
	"showdown/internal/store"
	"showdown/internal/table"
)

// Server holds the dependencies shared by all handlers.
type Server struct {
	cfg      config.Config
	store    *store.Store
	registry *table.Registry
	log      *slog.Logger
	mux      *http.ServeMux
	now      func() time.Time

	limJoin   *limiter
	limInfo   *limiter
	limWS     *limiter
	limCreate *limiter
	// Sign-up and sign-in: fast enough for a mistyped password, far too
	// slow to guess one (bcrypt costs the guesser ~50 ms on top).
	limAccount *limiter
	// A page waiting for a sign-in asks every couple of seconds, and a table
	// of players on one connection may all sign in at once.
	limRevokedWait *limiter

	// revoked talks to the revoked servers players sign in with; nil when
	// the instance does not offer it. revokedFlows holds the sign-ins
	// that have been started and not yet come back.
	revoked      *revokedauth.Client
	revokedFlows *revokedFlows
	// revokedConnects holds the vault connections players have started
	// and not yet approved; nil when this instance does not offer the
	// table link. npDirty collects the profiles the publisher should
	// look at next, and npWake nudges it.
	revokedConnects *revokedConnects
	npMu            sync.Mutex
	npDirty         map[string]bool
	npWake          chan struct{}

	// munkki sends players' recaps; nil when the instance does not offer it.
	// munkkiConnects holds the connections waiting for approval.
	munkki         *munkki.Client
	munkkiConnects *munkkiConnects

	// muffin shows profiles in the Muffin portal; nil when the instance does
	// not offer it.
	muffin *muffin.Client

	// apps knows how the apps of kiunke.dev are doing, for the badge in the
	// footer; nil when the instance does not ask.
	apps *appStatus

	// users holds the open user sockets (/ws/me), one profile to many
	// devices; nil is fine and simply means nobody is reachable.
	users *userHub

	connMu    sync.Mutex
	connsByIP map[string]int
}

// New builds a Server and registers all routes.
func New(cfg config.Config, st *store.Store, reg *table.Registry, log *slog.Logger) *Server {
	s := &Server{
		cfg: cfg, store: st, registry: reg, log: log, mux: http.NewServeMux(), now: time.Now,
		limJoin:        newLimiter(10, 10),
		limInfo:        newLimiter(60, 60),
		limWS:          newLimiter(30, 30),
		limCreate:      newLimiter(5, 5),
		limAccount:     newLimiter(30, 15),
		limRevokedWait: newLimiter(300, 60),
		users:          newUserHub(),
		npWake:         make(chan struct{}, 1),
		connsByIP:      map[string]int{},
	}
	if cfg.Accounts && cfg.RevokedSignIn {
		rc, err := revokedauth.New(revokedauth.Options{
			Issuers:             cfg.RevokedIssuers,
			AllowPrivateNetwork: cfg.RevokedAllowPrivateNetwork,
		})
		if err != nil {
			// Config validation has already checked the list, so this is
			// a bug rather than a typo: say so and leave the sign-in off
			// rather than starting with a client nobody checked.
			log.Error("revoked sign-in disabled", "err", err)
		} else {
			s.revoked, s.revokedFlows = rc, newRevokedFlows()
			if cfg.RevokedNowPlaying {
				s.revokedConnects = newRevokedConnects()
			}
		}
	}
	if cfg.Accounts && cfg.MunkkiURL != "" {
		s.munkki = munkki.New(cfg.MunkkiURL)
		s.munkkiConnects = &munkkiConnects{open: map[string]munkkiPending{}}
		reg.BeforeDelete(s.recapDeletedTable)
	}
	if cfg.Accounts && cfg.MuffinURL != "" {
		s.muffin = muffin.New(cfg.MuffinURL, cfg.MuffinSecret, cfg.MuffinAppURL)
	}
	if cfg.AppStatusURL != "" {
		s.apps = newAppStatus(cfg.AppStatusURL)
	}
	s.routes()
	return s
}

// Handler returns the fully wrapped HTTP handler.
func (s *Server) Handler() http.Handler {
	var h http.Handler = http.HandlerFunc(s.dispatch)
	h = s.cors(h)
	h = s.securityHeaders(h)
	h = s.logging(h)
	h = s.recovery(h)
	h = requestID(h)
	return h
}

func (s *Server) routes() {
	s.mux.HandleFunc("GET /healthz", s.handleHealthz)
	s.mux.HandleFunc("GET /api/config", s.handleConfig)
	s.mux.HandleFunc("GET /api/apps", s.rateLimited(s.limInfo, s.handleApps))
	s.mux.HandleFunc("GET /readyz", s.handleReadyz)

	// Public API.
	s.mux.HandleFunc("GET /api/tables/{id}/info", s.rateLimited(s.limInfo, s.handleTableInfo))
	s.mux.HandleFunc("POST /api/tables/{id}/join", s.rateLimited(s.limJoin, s.handleJoin))
	s.mux.HandleFunc("POST /api/tables/{id}/spectate", s.rateLimited(s.limJoin, s.handleSpectate))
	s.mux.HandleFunc("POST /api/tables", s.rateLimited(s.limCreate, s.handleCreateTable))
	s.mux.HandleFunc("GET /api/tables/{id}/hands", s.rateLimited(s.limInfo, s.handleSessionHands))
	s.mux.HandleFunc("GET /api/tables/{id}/standings", s.rateLimited(s.limInfo, s.handleTableStandings))
	s.mux.HandleFunc("GET /api/tables/{id}/strength", s.rateLimited(s.limInfo, s.handleStrength))
	s.mux.HandleFunc("GET /ws/table/{id}", s.handleWS)

	// Player profiles (optional; every route answers 404 with ACCOUNTS off).
	s.mux.HandleFunc("POST /api/accounts", s.rateLimited(s.limAccount, s.handleRegister))
	s.mux.HandleFunc("POST /api/accounts/session", s.rateLimited(s.limAccount, s.handleLogin))
	s.mux.HandleFunc("DELETE /api/accounts/session", s.rateLimited(s.limInfo, s.handleLogout))
	s.mux.HandleFunc("GET /api/accounts/me", s.rateLimited(s.limInfo, s.handleAccountMe))
	s.mux.HandleFunc("GET /api/accounts/me/stats", s.rateLimited(s.limInfo, s.handleAccountStats))
	s.mux.HandleFunc("GET /api/accounts/me/highlights", s.rateLimited(s.limInfo, s.handleAccountHighlights))
	s.mux.HandleFunc("PATCH /api/accounts/me", s.rateLimited(s.limAccount, s.handleAccountUpdate))
	s.mux.HandleFunc("GET /api/friends", s.rateLimited(s.limInfo, s.handleFriends))
	s.mux.HandleFunc("GET /api/friends/search", s.rateLimited(s.limInfo, s.handleFriendSearch))
	s.mux.HandleFunc("POST /api/friends/requests", s.rateLimited(s.limAccount, s.handleFriendRequest))
	s.mux.HandleFunc("POST /api/friends/requests/{handle}/{answer}", s.rateLimited(s.limAccount, s.handleFriendAnswer))
	s.mux.HandleFunc("DELETE /api/friends/{handle}", s.rateLimited(s.limAccount, s.handleUnfriend))
	s.mux.HandleFunc("DELETE /api/friends/blocks/{handle}", s.rateLimited(s.limAccount, s.handleUnblock))
	s.mux.HandleFunc("GET /api/profiles/{handle}", s.rateLimited(s.limInfo, s.handleProfile))
	s.mux.HandleFunc("GET /api/friends/playing", s.rateLimited(s.limInfo, s.handleFriendsPlaying))
	s.mux.HandleFunc("POST /api/tables/{id}/invites", s.rateLimited(s.limAccount, s.handleInvite))
	s.mux.HandleFunc("DELETE /api/friends/invites/{id}", s.rateLimited(s.limAccount, s.handleInviteDismiss))
	s.mux.HandleFunc("GET /ws/me", s.handleUserWS)
	s.mux.HandleFunc("POST /api/accounts/password", s.rateLimited(s.limAccount, s.handleAccountPassword))
	s.mux.HandleFunc("POST /api/accounts/revoked/start", s.rateLimited(s.limAccount, s.handleRevokedStart))
	s.mux.HandleFunc("GET /api/accounts/revoked/callback", s.rateLimited(s.limAccount, s.handleRevokedCallback))
	s.mux.HandleFunc("POST /api/accounts/revoked/wait", s.rateLimited(s.limRevokedWait, s.handleRevokedWait))
	s.mux.HandleFunc("POST /api/accounts/revoked/finish", s.rateLimited(s.limAccount, s.handleRevokedFinish))
	s.mux.HandleFunc("POST /api/accounts/revoked/claim", s.rateLimited(s.limAccount, s.handleRevokedClaim))
	s.mux.HandleFunc("POST /api/accounts/revoked/connect/start", s.rateLimited(s.limAccount, s.handleRevokedConnectStart))
	s.mux.HandleFunc("GET /api/accounts/revoked/connect/callback", s.rateLimited(s.limAccount, s.handleRevokedConnectCallback))
	s.mux.HandleFunc("POST /api/accounts/revoked/connect/wait", s.rateLimited(s.limRevokedWait, s.handleRevokedConnectWait))
	s.mux.HandleFunc("GET /api/accounts/me/now-playing", s.rateLimited(s.limAccount, s.handleNowPlaying))
	s.mux.HandleFunc("DELETE /api/accounts/me/now-playing", s.rateLimited(s.limAccount, s.handleNowPlayingOff))

	s.mux.HandleFunc("POST /api/accounts/me/munkki/connect", s.rateLimited(s.limAccount, s.handleMunkkiConnect))
	s.mux.HandleFunc("POST /api/accounts/me/munkki/wait", s.rateLimited(s.limRevokedWait, s.handleMunkkiWait))
	s.mux.HandleFunc("GET /api/accounts/me/munkki", s.rateLimited(s.limInfo, s.handleMunkki))
	s.mux.HandleFunc("DELETE /api/accounts/me/munkki", s.rateLimited(s.limAccount, s.handleMunkkiOff))
	s.mux.HandleFunc("POST /api/accounts/me/muffin/code", s.rateLimited(s.limAccount, s.handleMuffinCode))
	s.mux.HandleFunc("GET /api/accounts/me/muffin", s.rateLimited(s.limInfo, s.handleMuffin))
	s.mux.HandleFunc("DELETE /api/accounts/me/muffin", s.rateLimited(s.limAccount, s.handleMuffinOff))

	// Table admin: every route is guarded by the table's own admin token.
	s.mux.HandleFunc("GET /api/admin/tables/{id}", s.requireTableAdmin(s.handleAdminGetTable))
	s.mux.HandleFunc("PATCH /api/admin/tables/{id}/settings", s.requireTableAdmin(s.handleAdminSettings))
	s.mux.HandleFunc("POST /api/admin/tables/{id}/start", s.requireTableAdmin(s.lifecycle("start")))
	s.mux.HandleFunc("POST /api/admin/tables/{id}/pause", s.requireTableAdmin(s.lifecycle("pause")))
	s.mux.HandleFunc("POST /api/admin/tables/{id}/resume", s.requireTableAdmin(s.lifecycle("resume")))
	s.mux.HandleFunc("POST /api/admin/tables/{id}/end", s.requireTableAdmin(s.lifecycle("end")))
	s.mux.HandleFunc("POST /api/admin/tables/{id}/restart", s.requireTableAdmin(s.lifecycle("restart")))
	s.mux.HandleFunc("POST /api/admin/tables/{id}/blinds-up", s.requireTableAdmin(s.handleAdminBlindsUp))
	s.mux.HandleFunc("DELETE /api/admin/tables/{id}", s.requireTableAdmin(s.handleAdminDeleteTable))
	s.mux.HandleFunc("POST /api/admin/tables/{id}/bots", s.requireTableAdmin(s.handleAdminAddBot))
	s.mux.HandleFunc("POST /api/admin/tables/{id}/players/{pid}/kick", s.requireTableAdmin(s.handleAdminKick))
	s.mux.HandleFunc("POST /api/admin/tables/{id}/players/{pid}/chips", s.requireTableAdmin(s.handleAdminChips))
	s.mux.HandleFunc("POST /api/admin/tables/{id}/players/{pid}/mute", s.requireTableAdmin(s.handleAdminMute))
	s.mux.HandleFunc("POST /api/admin/tables/{id}/players/{pid}/voice-mute", s.requireTableAdmin(s.handleAdminMuteVoice))
	s.mux.HandleFunc("POST /api/admin/tables/{id}/players/{pid}/camera-off", s.requireTableAdmin(s.handleAdminCameraOff))
	s.mux.HandleFunc("GET /api/admin/tables/{id}/hands", s.requireTableAdmin(s.handleAdminHands))
	s.mux.HandleFunc("DELETE /api/admin/chat/{table_id}/{msg_id}", s.requireTableAdmin(s.handleAdminDeleteChat))
}

// dispatch routes through the mux but replaces its plain-text 404/405
// responses with the JSON error envelope.
func (s *Server) dispatch(w http.ResponseWriter, r *http.Request) {
	h, pattern := s.mux.Handler(r)
	if pattern != "" {
		// ServeMux.ServeHTTP (not h.ServeHTTP) so that path values are set.
		s.mux.ServeHTTP(w, r)
		return
	}
	probe := &probeWriter{header: http.Header{}}
	h.ServeHTTP(probe, r)
	if probe.status == http.StatusMethodNotAllowed {
		if allow := probe.header.Get("Allow"); allow != "" {
			w.Header().Set("Allow", allow)
		}
		writeError(w, http.StatusMethodNotAllowed, "method_not_allowed", "method not allowed")
		return
	}
	writeError(w, http.StatusNotFound, "not_found", "no such route")
}

// probeWriter captures the status and headers the mux's built-in handlers
// would have written, discarding the body.
type probeWriter struct {
	header http.Header
	status int
}

func (p *probeWriter) Header() http.Header         { return p.header }
func (p *probeWriter) WriteHeader(code int)        { p.status = code }
func (p *probeWriter) Write(b []byte) (int, error) { return len(b), nil }

func (s *Server) handleHealthz(w http.ResponseWriter, _ *http.Request) {
	writeJSON(w, http.StatusOK, map[string]string{"status": "ok"})
}

// handleConfig exposes the few instance settings the client needs.
func (s *Server) handleConfig(w http.ResponseWriter, _ *http.Request) {
	stun := s.cfg.StunURLs
	// ICE servers in the shape RTCPeerConnection takes: STUN without
	// credentials, the TURN relay with its long-term credentials.
	ice := []map[string]any{}
	if len(stun) > 0 {
		ice = append(ice, map[string]any{"urls": stun})
	}
	if len(s.cfg.TurnURLs) > 0 {
		ice = append(ice, map[string]any{
			"urls":       s.cfg.TurnURLs,
			"username":   s.cfg.TurnUsername,
			"credential": s.cfg.TurnCredential,
		})
	}
	writeJSON(w, http.StatusOK, map[string]any{
		"ice_servers": ice,
		// The build this instance runs, shown on the client's start screen.
		"version": buildinfo.Version(),
		// Whether this instance offers player profiles at all; with it off
		// the client shows no sign-in anywhere.
		"accounts": s.cfg.Accounts,
		// Whether this instance offers "sign in with revoked" as well as
		// a password; the client shows the button only when it does.
		"revoked_sign_in": s.revoked != nil,
		// The revoked server the sign-in starts with; players can change it.
		"revoked_default_server": s.cfg.RevokedDefaultIssuer,
		// Whether that server is the only way to a new profile.
		"revoked_only": s.revoked != nil && s.cfg.RevokedOnly,
		// Whether a signed-in player can have this instance keep the
		// table they are at in their own revoked vault.
		"revoked_now_playing": s.nowPlayingOn(),
		// Whether a signed-in player can have their poker nights sent to Munkki.
		"munkki": s.munkki != nil,
		// Whether a signed-in player can see their profile in Muffin.
		"muffin": s.muffin != nil,
		// Whether this instance lets a player be told what to do on their
		// turn; with it off no client offers the recommendation. What a
		// player's own cards make is theirs either way.
		"player_advice": s.cfg.PlayerAdvice,
	})
}

func (s *Server) handleReadyz(w http.ResponseWriter, r *http.Request) {
	ctx, cancel := context.WithTimeout(r.Context(), 2*time.Second)
	defer cancel()
	if err := s.store.Ping(ctx); err != nil {
		s.log.Warn("readiness check failed", "err", err)
		writeError(w, http.StatusServiceUnavailable, "not_ready", "database unreachable")
		return
	}
	writeJSON(w, http.StatusOK, map[string]string{"status": "ready"})
}

func (s *Server) tableOr404(w http.ResponseWriter, id string) (*table.Table, bool) {
	t, ok := s.registry.Get(id)
	if !ok {
		writeError(w, http.StatusNotFound, "not_found", "table not found")
		return nil, false
	}
	return t, true
}
