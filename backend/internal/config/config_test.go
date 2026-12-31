package config

import (
	"log/slog"
	"reflect"
	"strings"
	"testing"
)

func env(m map[string]string) func(string) string {
	return func(k string) string { return m[k] }
}

func TestLoadDefaults(t *testing.T) {
	t.Parallel()
	cfg, err := Load(env(map[string]string{}))
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	want := Config{
		ListenAddr:           ":8080",
		DataDir:              "/data",
		TableRetentionDays:   90,
		MaxTables:            100,
		MaxConnectionsPerIP:  50,
		TrustProxy:           true,
		PlayerAdvice:         true,
		RevokedDefaultIssuer: "https://api.revoked.link",
		LogLevel:             "info",
		LogFormat:            "json",
	}
	if !reflect.DeepEqual(cfg, want) {
		t.Fatalf("defaults mismatch:\n got %+v\nwant %+v", cfg, want)
	}
}

func TestLoadOverrides(t *testing.T) {
	t.Parallel()
	cfg, err := Load(env(map[string]string{
		"LISTEN_ADDR":            "127.0.0.1:9090",
		"DATA_DIR":               "/tmp/x",
		"TABLE_RETENTION_DAYS":   "0",
		"MAX_TABLES":             "5",
		"MAX_CONNECTIONS_PER_IP": "7",
		"TRUST_PROXY":            "0",
		"DEV_CORS_ORIGIN":        "http://localhost:3000",
		"LOG_LEVEL":              "DEBUG",
		"LOG_FORMAT":             "text",
		"PLAYER_ADVICE":          "false",
	}))
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if cfg.ListenAddr != "127.0.0.1:9090" || cfg.DataDir != "/tmp/x" ||
		cfg.TableRetentionDays != 0 || cfg.MaxTables != 5 || cfg.MaxConnectionsPerIP != 7 ||
		cfg.TrustProxy || cfg.DevCORSOrigin != "http://localhost:3000" ||
		cfg.LogLevel != "debug" || cfg.LogFormat != "text" || cfg.PlayerAdvice {
		t.Fatalf("overrides not applied: %+v", cfg)
	}
	if cfg.SlogLevel() != slog.LevelDebug {
		t.Fatalf("SlogLevel = %v, want debug", cfg.SlogLevel())
	}
}

func TestLoadValidation(t *testing.T) {
	t.Parallel()
	base := map[string]string{}
	cases := []struct {
		name    string
		env     map[string]string
		wantErr string
	}{
		{"bad bool", merge(base, "TRUST_PROXY", "maybe"), "TRUST_PROXY must be a boolean"},
		{"bad int", merge(base, "MAX_TABLES", "ten"), "MAX_TABLES must be an integer"},
		{"zero tables", merge(base, "MAX_TABLES", "0"), "MAX_TABLES must be >= 1"},
		{"negative retention", merge(base, "TABLE_RETENTION_DAYS", "-1"), "TABLE_RETENTION_DAYS"},
		{"zero conns", merge(base, "MAX_CONNECTIONS_PER_IP", "0"), "MAX_CONNECTIONS_PER_IP"},
		{"cors with path", merge(base, "DEV_CORS_ORIGIN", "http://localhost:3000/app"), "DEV_CORS_ORIGIN"},
		{"cors bad scheme", merge(base, "DEV_CORS_ORIGIN", "ftp://localhost"), "DEV_CORS_ORIGIN"},
		{"cors no scheme", merge(base, "DEV_CORS_ORIGIN", "localhost:3000"), "DEV_CORS_ORIGIN"},
		{"bad level", merge(base, "LOG_LEVEL", "verbose"), "LOG_LEVEL"},
		{"bad format", merge(base, "LOG_FORMAT", "xml"), "LOG_FORMAT"},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			_, err := Load(env(tc.env))
			if err == nil {
				t.Fatalf("expected error containing %q, got nil", tc.wantErr)
			}
			if !strings.Contains(err.Error(), tc.wantErr) {
				t.Fatalf("error %q does not contain %q", err.Error(), tc.wantErr)
			}
		})
	}
}

func TestLoadReportsAllErrors(t *testing.T) {
	t.Parallel()
	_, err := Load(env(map[string]string{"MAX_TABLES": "0", "LOG_FORMAT": "xml"}))
	if err == nil {
		t.Fatal("expected error")
	}
	for _, want := range []string{"MAX_TABLES", "LOG_FORMAT"} {
		if !strings.Contains(err.Error(), want) {
			t.Errorf("error %q missing %q", err.Error(), want)
		}
	}
}

func merge(base map[string]string, k, v string) map[string]string {
	out := make(map[string]string, len(base)+1)
	for kk, vv := range base {
		out[kk] = vv
	}
	out[k] = v
	return out
}

func TestStunURLs(t *testing.T) {
	t.Parallel()
	cfg, err := Load(env(map[string]string{"WEBRTC_STUN_URLS": " stun:stun.example.org:3478 , stuns:b.example.org "}))
	if err != nil {
		t.Fatal(err)
	}
	if len(cfg.StunURLs) != 2 || cfg.StunURLs[0] != "stun:stun.example.org:3478" || cfg.StunURLs[1] != "stuns:b.example.org" {
		t.Fatalf("urls = %v", cfg.StunURLs)
	}
	if _, err := Load(env(map[string]string{"WEBRTC_STUN_URLS": "https://not-stun"})); err == nil {
		t.Fatal("non-stun url must be rejected")
	}
	if cfg, _ := Load(env(map[string]string{})); len(cfg.StunURLs) != 0 {
		t.Fatal("default is no STUN")
	}
	// The name of the first release keeps working; the new name wins when both are set.
	if cfg, err := Load(env(map[string]string{"VOICE_STUN_URLS": "stun:old.example.org"})); err != nil || len(cfg.StunURLs) != 1 || cfg.StunURLs[0] != "stun:old.example.org" {
		t.Fatalf("old name: %v %v", cfg.StunURLs, err)
	}
	if cfg, _ := Load(env(map[string]string{"VOICE_STUN_URLS": "stun:old.example.org", "WEBRTC_STUN_URLS": "stun:new.example.org"})); len(cfg.StunURLs) != 1 || cfg.StunURLs[0] != "stun:new.example.org" {
		t.Fatalf("new name must win: %v", cfg.StunURLs)
	}
	if _, err := Load(env(map[string]string{"WEBRTC_STUN_URLS": "turn:relay.example.org:3478"})); err == nil || !strings.Contains(err.Error(), "WEBRTC_TURN_URLS") {
		t.Fatalf("a turn: url in the stun list must point at WEBRTC_TURN_URLS, got %v", err)
	}
}

func TestTurn(t *testing.T) {
	t.Parallel()
	full := map[string]string{
		"WEBRTC_TURN_URLS":       "turn:relay.example.org:3478?transport=udp, turns:relay.example.org:5349",
		"WEBRTC_TURN_USERNAME":   "showdown",
		"WEBRTC_TURN_CREDENTIAL": "secret",
	}
	cfg, err := Load(env(full))
	if err != nil {
		t.Fatal(err)
	}
	if len(cfg.TurnURLs) != 2 || cfg.TurnURLs[1] != "turns:relay.example.org:5349" ||
		cfg.TurnUsername != "showdown" || cfg.TurnCredential != "secret" {
		t.Fatalf("turn = %v %q %q", cfg.TurnURLs, cfg.TurnUsername, cfg.TurnCredential)
	}
	bad := []map[string]string{
		merge(full, "WEBRTC_TURN_URLS", "stun:relay.example.org"),
		merge(full, "WEBRTC_TURN_USERNAME", ""),
		merge(full, "WEBRTC_TURN_CREDENTIAL", ""),
		{"WEBRTC_TURN_USERNAME": "orphan"},
	}
	for i, e := range bad {
		if _, err := Load(env(e)); err == nil {
			t.Fatalf("case %d must be rejected", i)
		}
	}
}

func TestRevokedSignIn(t *testing.T) {
	t.Parallel()
	// Off by default, and then nothing else about it matters.
	cfg, err := Load(env(map[string]string{}))
	if err != nil {
		t.Fatalf("defaults: %v", err)
	}
	if cfg.RevokedSignIn || cfg.PublicOrigin != "" || len(cfg.RevokedIssuers) != 0 {
		t.Fatalf("defaults carry revoked settings: %+v", cfg)
	}
	if cfg.RevokedDefaultIssuer != "https://api.revoked.link" {
		t.Fatalf("default server = %q", cfg.RevokedDefaultIssuer)
	}
	cfg, err = Load(env(map[string]string{"REVOKED_DEFAULT_ISSUER": "https://own.example/"}))
	if err != nil || cfg.RevokedDefaultIssuer != "https://own.example" {
		t.Fatalf("own default: %q, %v", cfg.RevokedDefaultIssuer, err)
	}
	// A default the allow-list would refuse is not offered.
	cfg, err = Load(env(map[string]string{"REVOKED_ISSUERS": "https://a.example,https://b.example"}))
	if err != nil || cfg.RevokedDefaultIssuer != "https://a.example" {
		t.Fatalf("default off the allow-list: %q, %v", cfg.RevokedDefaultIssuer, err)
	}
	if _, err = Load(env(map[string]string{"REVOKED_DEFAULT_ISSUER": "not an origin"})); err == nil {
		t.Fatal("a bad default server was accepted")
	}

	bad := map[string]struct {
		env     map[string]string
		wantErr string
	}{
		"without profiles there is nothing to sign in to": {
			map[string]string{"REVOKED_SIGN_IN": "true", "PUBLIC_ORIGIN": "https://poker.example"},
			"needs ACCOUNTS=true",
		},
		"the only way in needs its one server": {
			map[string]string{
				"REVOKED_SIGN_IN": "true", "ACCOUNTS": "true", "REVOKED_ONLY": "true",
				"PUBLIC_ORIGIN": "https://poker.example",
			},
			"REVOKED_ONLY needs",
		},
		"without an origin the client id is unknown": {
			map[string]string{"REVOKED_SIGN_IN": "true", "ACCOUNTS": "true"},
			"needs PUBLIC_ORIGIN",
		},
		"an origin with a path is not an origin": {
			map[string]string{"PUBLIC_ORIGIN": "https://poker.example/play"},
			"PUBLIC_ORIGIN",
		},
		"the vault entry needs the sign-in it is written for": {
			map[string]string{"REVOKED_NOW_PLAYING": "true", "ACCOUNTS": "true"},
			"REVOKED_NOW_PLAYING needs REVOKED_SIGN_IN",
		},
		"an allow-listed issuer must be an origin": {
			map[string]string{"REVOKED_ISSUERS": "revoked.example"},
			"REVOKED_ISSUERS",
		},
	}
	for name, tc := range bad {
		t.Run(name, func(t *testing.T) {
			t.Parallel()
			if _, err := Load(env(tc.env)); err == nil {
				t.Fatalf("expected an error containing %q, got nil", tc.wantErr)
			} else if !strings.Contains(err.Error(), tc.wantErr) {
				t.Fatalf("error %q does not contain %q", err.Error(), tc.wantErr)
			}
		})
	}

	// The whole set together, with the trailing slash taken off.
	cfg, err = Load(env(map[string]string{
		"ACCOUNTS": "true", "REVOKED_SIGN_IN": "true", "REVOKED_NOW_PLAYING": "true",
		"PUBLIC_ORIGIN":   "https://poker.example/",
		"REVOKED_ISSUERS": "https://a.example, https://b.example",
	}))
	if err != nil {
		t.Fatalf("valid configuration refused: %v", err)
	}
	if cfg.PublicOrigin != "https://poker.example" {
		t.Errorf("PublicOrigin = %q", cfg.PublicOrigin)
	}
	if !cfg.RevokedNowPlaying {
		t.Error("RevokedNowPlaying was not read")
	}
	if len(cfg.RevokedIssuers) != 2 || cfg.RevokedIssuers[1] != "https://b.example" {
		t.Errorf("RevokedIssuers = %v", cfg.RevokedIssuers)
	}
}

func TestMunkkiURL(t *testing.T) {
	t.Parallel()
	for value, ok := range map[string]bool{
		"https://example.com/functions/v1/showdown": true,
		"http://localhost:9999/hook":                true,
		"http://127.0.0.1:9999":                     true,
		"http://[::1]:9999":                         true,
		"http://example.com/hook":                   false,
		"http://localhost.example.com":              false,
		"https://user:pw@example.com":               false,
		"https://example.com/hook?key=1":            false,
		"ftp://localhost/hook":                      false,
		"example.com/hook":                          false,
	} {
		_, err := Load(env(map[string]string{"MUNKKI_URL": value, "ACCOUNTS": "true"}))
		if (err == nil) != ok {
			t.Errorf("%s: err = %v, want ok = %v", value, err, ok)
		}
	}
	_, err := Load(env(map[string]string{"MUNKKI_URL": "https://example.com/hook"}))
	if err == nil || !strings.Contains(err.Error(), "ACCOUNTS") {
		t.Errorf("without profiles: %v", err)
	}
}
