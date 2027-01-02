// Package config loads and validates the server configuration from
// environment variables. Configuration comes exclusively from the environment;
// any invalid value fails startup.
package config

import (
	"errors"
	"fmt"
	"log/slog"
	"net"
	"net/url"
	"slices"
	"strconv"
	"strings"
)

// Config is the fully validated server configuration.
type Config struct {
	ListenAddr         string
	DataDir            string
	TableRetentionDays int
	// TableMaxHours ends a table automatically once it has run this long:
	// the players are told in the chat, the table ends after the hand it
	// is playing, and one that cannot finish that hand is ended anyway a
	// few minutes later. 0 (the default) lets a table live until somebody
	// ends it.
	TableMaxHours       int
	MaxTables           int
	MaxConnectionsPerIP int
	TrustProxy          bool
	DevCORSOrigin       string
	// Accounts enables optional player profiles (sign-up, sign-in, stats).
	// Off by default: a home game among friends never sees a sign-in.
	Accounts bool
	// PlayerAdvice lets a player be told what to do on their turn — fold,
	// check, call or raise — by the same strategy the bots play. On by
	// default; PLAYER_ADVICE=false withholds it for the whole instance,
	// and the host of a table can refuse it as well.
	//
	// It governs the recommendation and nothing else. Reading a player's
	// own cards back to them — the name of the hand, the five that make
	// it, what the board threatens — is not a recommendation and is never
	// withheld: the player is holding those cards.
	PlayerAdvice bool

	// RevokedSignIn offers "sign in with revoked" alongside the password.
	// Needs Accounts and PublicOrigin; off by default, like Accounts.
	RevokedSignIn bool
	// RevokedIssuers, when not empty, is the only set of revoked servers
	// accepted. Empty means any server a player names, which is the point
	// of the feature: a revoked server is something people run themselves.
	RevokedIssuers []string
	// RevokedDefaultIssuer is the revoked server the sign-in starts with.
	// Players can change it, unless RevokedIssuers says otherwise.
	RevokedDefaultIssuer string
	// RevokedOnly makes the one server in RevokedIssuers the only way to a
	// new profile. Profiles that have a password keep it, so nobody is
	// locked out.
	RevokedOnly bool
	// RevokedFamily is the operator whose apps may recognise a player by
	// the shared ID, as an origin. Empty, the default, never asks for it.
	RevokedFamily string
	// RevokedNowPlaying offers to keep the table a player is at in their
	// own revoked vault: this instance is connected as a tool, gets a
	// section of its own there, and writes one entry that a share of
	// theirs resolves at read time. Needs RevokedSignIn, because the
	// vault written to is always a server the profile signs in with.
	RevokedNowPlaying bool
	// RevokedAllowPrivateNetwork lets a revoked address resolve into a
	// private network. Development only — it turns the sign-in form into
	// a way to ask this server what it can reach.
	RevokedAllowPrivateNetwork bool
	// PublicOrigin is the address players reach this instance at, with no
	// path: "https://poker.example". It is this instance's OpenID client
	// id, and the revoked server checks that the address it sends the
	// player back to sits on it, so it cannot be guessed from a request.
	PublicOrigin string

	// MunkkiURL is where the recaps of players who connected their Munkki
	// account are sent (docs/munkki.md). Empty, the default, switches the
	// feature off. Needs Accounts: a recap belongs to a profile.
	MunkkiURL string

	// MuffinURL takes messages about the profiles of players who want to see
	// this instance in Muffin (docs/muffin.md), signed with MuffinSecret.
	// MuffinAppURL is where players open it. Empty, the default, switches
	// the feature off. Needs Accounts.
	MuffinURL    string
	MuffinSecret string
	MuffinAppURL string

	// AppStatusURL is where the badge "Powered by kiunke.dev" gets the state
	// of Showdown from. Empty, the default, asks nobody, and the badge only
	// shows the version.
	AppStatusURL string

	LogLevel  string
	LogFormat string
	// StunURLs are handed to browsers for the voice and video connections
	// (WebRTC ICE); empty means no STUN, which works within one network only.
	StunURLs []string
	// TurnURLs name a TURN relay for browsers that cannot reach each other
	// directly; the relay needs long-term credentials.
	TurnURLs       []string
	TurnUsername   string
	TurnCredential string
}

// Load reads the configuration through getenv (usually os.Getenv), applies
// defaults and validates every field. All validation problems are reported
// together in the returned error.
func Load(getenv func(string) string) (Config, error) {
	l := loader{getenv: getenv}

	cfg := Config{
		ListenAddr:                 l.str("LISTEN_ADDR", ":8080"),
		DataDir:                    l.str("DATA_DIR", "/data"),
		TableRetentionDays:         l.integer("TABLE_RETENTION_DAYS", 90),
		TableMaxHours:              l.integer("TABLE_MAX_HOURS", 0),
		MaxTables:                  l.integer("MAX_TABLES", 100),
		MaxConnectionsPerIP:        l.integer("MAX_CONNECTIONS_PER_IP", 50),
		TrustProxy:                 l.boolean("TRUST_PROXY", true),
		Accounts:                   l.boolean("ACCOUNTS", false),
		PlayerAdvice:               l.boolean("PLAYER_ADVICE", true),
		RevokedSignIn:              l.boolean("REVOKED_SIGN_IN", false),
		RevokedIssuers:             splitList(l.str("REVOKED_ISSUERS", "")),
		RevokedDefaultIssuer:       strings.TrimRight(l.str("REVOKED_DEFAULT_ISSUER", "https://api.revoked.link"), "/"),
		RevokedOnly:                l.boolean("REVOKED_ONLY", false),
		RevokedFamily:              strings.TrimRight(l.str("REVOKED_FAMILY", ""), "/"),
		RevokedNowPlaying:          l.boolean("REVOKED_NOW_PLAYING", false),
		RevokedAllowPrivateNetwork: l.boolean("REVOKED_ALLOW_PRIVATE_NETWORK", false),
		PublicOrigin:               strings.TrimRight(l.str("PUBLIC_ORIGIN", ""), "/"),
		MunkkiURL:                  l.str("MUNKKI_URL", ""),
		MuffinURL:                  l.str("MUFFIN_URL", ""),
		MuffinSecret:               l.str("MUFFIN_SECRET", ""),
		MuffinAppURL:               strings.TrimRight(l.str("MUFFIN_APP_URL", ""), "/"),
		AppStatusURL:               l.str("APP_STATUS_URL", ""),
		DevCORSOrigin:              l.str("DEV_CORS_ORIGIN", ""),
		LogLevel:                   strings.ToLower(l.str("LOG_LEVEL", "info")),
		LogFormat:                  strings.ToLower(l.str("LOG_FORMAT", "json")),
		// VOICE_STUN_URLS is the name of the first release; still honoured.
		StunURLs:       splitList(l.str("WEBRTC_STUN_URLS", l.str("VOICE_STUN_URLS", ""))),
		TurnURLs:       splitList(l.str("WEBRTC_TURN_URLS", "")),
		TurnUsername:   l.str("WEBRTC_TURN_USERNAME", ""),
		TurnCredential: l.str("WEBRTC_TURN_CREDENTIAL", ""),
	}
	for _, u := range cfg.StunURLs {
		switch {
		case strings.HasPrefix(u, "stun:"), strings.HasPrefix(u, "stuns:"):
		case strings.HasPrefix(u, "turn:"), strings.HasPrefix(u, "turns:"):
			l.errorf("WEBRTC_STUN_URLS: %q is a TURN server; put it in WEBRTC_TURN_URLS", u)
		default:
			l.errorf("WEBRTC_STUN_URLS: %q must start with stun: or stuns:", u)
		}
	}
	for _, u := range cfg.TurnURLs {
		if !strings.HasPrefix(u, "turn:") && !strings.HasPrefix(u, "turns:") {
			l.errorf("WEBRTC_TURN_URLS: %q must start with turn: or turns:", u)
		}
	}
	if len(cfg.TurnURLs) > 0 && (cfg.TurnUsername == "" || cfg.TurnCredential == "") {
		l.errorf("WEBRTC_TURN_URLS needs WEBRTC_TURN_USERNAME and WEBRTC_TURN_CREDENTIAL")
	}
	if len(cfg.TurnURLs) == 0 && (cfg.TurnUsername != "" || cfg.TurnCredential != "") {
		l.errorf("WEBRTC_TURN_USERNAME / WEBRTC_TURN_CREDENTIAL are set but WEBRTC_TURN_URLS is empty")
	}

	if cfg.ListenAddr == "" {
		l.errorf("LISTEN_ADDR must not be empty")
	}
	if cfg.DataDir == "" {
		l.errorf("DATA_DIR must not be empty")
	}
	if cfg.TableRetentionDays < 0 {
		l.errorf("TABLE_RETENTION_DAYS must be >= 0")
	}
	if cfg.TableMaxHours < 0 {
		l.errorf("TABLE_MAX_HOURS must be >= 0 (0 = no limit)")
	}
	if cfg.MaxTables < 1 {
		l.errorf("MAX_TABLES must be >= 1")
	}
	if cfg.MaxConnectionsPerIP < 1 {
		l.errorf("MAX_CONNECTIONS_PER_IP must be >= 1")
	}
	if cfg.DevCORSOrigin != "" {
		if err := validateOrigin(cfg.DevCORSOrigin); err != nil {
			l.errorf("DEV_CORS_ORIGIN: %v", err)
		}
	}
	if cfg.PublicOrigin != "" {
		if err := validateOrigin(cfg.PublicOrigin); err != nil {
			l.errorf("PUBLIC_ORIGIN: %v", err)
		}
	}
	for _, iss := range cfg.RevokedIssuers {
		if err := validateOrigin(iss); err != nil {
			l.errorf("REVOKED_ISSUERS: %q: %v", iss, err)
		}
	}
	if err := validateOrigin(cfg.RevokedDefaultIssuer); err != nil {
		l.errorf("REVOKED_DEFAULT_ISSUER: %v", err)
	}
	if cfg.RevokedFamily != "" {
		if err := validateOrigin(cfg.RevokedFamily); err != nil {
			l.errorf("REVOKED_FAMILY: %v", err)
		}
	}
	// An allow-list that leaves the default out must not offer a server that
	// would then be refused.
	if len(cfg.RevokedIssuers) > 0 && !slices.Contains(cfg.RevokedIssuers, cfg.RevokedDefaultIssuer) {
		cfg.RevokedDefaultIssuer = cfg.RevokedIssuers[0]
	}
	if cfg.RevokedOnly && (!cfg.RevokedSignIn || len(cfg.RevokedIssuers) != 1) {
		l.errorf("REVOKED_ONLY needs REVOKED_SIGN_IN=true and exactly one server in REVOKED_ISSUERS: it is the only way in")
	}
	if cfg.RevokedNowPlaying && !cfg.RevokedSignIn {
		l.errorf("REVOKED_NOW_PLAYING needs REVOKED_SIGN_IN=true: the vault written to is the server a profile signs in with")
	}
	if cfg.RevokedSignIn {
		if !cfg.Accounts {
			l.errorf("REVOKED_SIGN_IN needs ACCOUNTS=true: there is nothing to sign in to without profiles")
		}
		if cfg.PublicOrigin == "" {
			l.errorf("REVOKED_SIGN_IN needs PUBLIC_ORIGIN: a revoked server is told this instance's address and checks it")
		}
	}

	if cfg.MunkkiURL != "" {
		if err := validateReceiver(cfg.MunkkiURL); err != nil {
			l.errorf("MUNKKI_URL: %v", err)
		}
		if !cfg.Accounts {
			l.errorf("MUNKKI_URL needs ACCOUNTS=true: a recap belongs to a profile")
		}
	}

	if cfg.MuffinURL != "" {
		if err := validateReceiver(cfg.MuffinURL); err != nil {
			l.errorf("MUFFIN_URL: %v", err)
		}
		if err := validateOrigin(cfg.MuffinAppURL); err != nil {
			l.errorf("MUFFIN_URL needs MUFFIN_APP_URL, where players open Muffin: %v", err)
		}
		if len(cfg.MuffinSecret) < 32 {
			l.errorf("MUFFIN_URL needs MUFFIN_SECRET with at least 32 characters")
		}
		if !cfg.Accounts {
			l.errorf("MUFFIN_URL needs ACCOUNTS=true: Muffin shows a profile")
		}
	}

	if cfg.AppStatusURL != "" {
		if err := validateReceiver(cfg.AppStatusURL); err != nil {
			l.errorf("APP_STATUS_URL: %v", err)
		}
	}

	switch cfg.LogLevel {
	case "debug", "info", "warn", "error":
	default:
		l.errorf("LOG_LEVEL must be one of debug, info, warn, error")
	}
	switch cfg.LogFormat {
	case "json", "text":
	default:
		l.errorf("LOG_FORMAT must be json or text")
	}

	if len(l.errs) > 0 {
		return Config{}, fmt.Errorf("invalid configuration: %w", errors.Join(l.errs...))
	}
	return cfg, nil
}

// SlogLevel maps LogLevel to a slog.Level.
func (c Config) SlogLevel() slog.Level {
	switch c.LogLevel {
	case "debug":
		return slog.LevelDebug
	case "warn":
		return slog.LevelWarn
	case "error":
		return slog.LevelError
	default:
		return slog.LevelInfo
	}
}

type loader struct {
	getenv func(string) string
	errs   []error
}

func (l *loader) errorf(format string, args ...any) {
	l.errs = append(l.errs, fmt.Errorf(format, args...))
}

func (l *loader) str(key, def string) string {
	v := strings.TrimSpace(l.getenv(key))
	if v == "" {
		return def
	}
	return v
}

func (l *loader) boolean(key string, def bool) bool {
	v := strings.TrimSpace(l.getenv(key))
	if v == "" {
		return def
	}
	b, err := strconv.ParseBool(v)
	if err != nil {
		l.errorf("%s must be a boolean, got %q", key, v)
		return def
	}
	return b
}

func (l *loader) integer(key string, def int) int {
	v := strings.TrimSpace(l.getenv(key))
	if v == "" {
		return def
	}
	n, err := strconv.Atoi(v)
	if err != nil {
		l.errorf("%s must be an integer, got %q", key, v)
		return def
	}
	return n
}

// validateOrigin accepts exactly an origin: scheme://host[:port] with no
// path, query or fragment.
// splitList splits a comma-separated list, trimming blanks.
func splitList(s string) []string {
	var out []string
	for _, part := range strings.Split(s, ",") {
		if p := strings.TrimSpace(part); p != "" {
			out = append(out, p)
		}
	}
	return out
}

// validateReceiver accepts an https address. Players' secrets travel to it, so
// plain http is only good for a receiver on this very machine.
func validateReceiver(s string) error {
	u, err := url.Parse(s)
	if err != nil {
		return err
	}
	if u.Host == "" {
		return errors.New("must be a full address, like https://example.com/functions/v1/showdown")
	}
	if u.User != nil || u.RawQuery != "" || u.Fragment != "" {
		return errors.New("must not contain a user, a query or a fragment")
	}
	ip := net.ParseIP(u.Hostname())
	local := u.Hostname() == "localhost" || (ip != nil && ip.IsLoopback())
	if u.Scheme != "https" && (u.Scheme != "http" || !local) {
		return errors.New("scheme must be https (http only for localhost)")
	}
	return nil
}

func validateOrigin(s string) error {
	u, err := url.Parse(s)
	if err != nil {
		return err
	}
	if u.Scheme != "http" && u.Scheme != "https" {
		return errors.New("scheme must be http or https")
	}
	if u.Host == "" {
		return errors.New("host is required")
	}
	if u.Path != "" || u.RawQuery != "" || u.Fragment != "" || u.User != nil {
		return errors.New("must be an origin only (scheme://host[:port])")
	}
	return nil
}
