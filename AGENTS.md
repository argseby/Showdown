# AGENTS.md — Showdown

Self-hosted Texas Hold'em (No-Limit) for private groups. Go backend, Flutter web
frontend built with `shadcn_flutter`, deployed with a single `docker compose up`.

This file is the project brief and the standing instructions for Codex. It was
written before any code existed. §1–§3 are binding. §4–§14 are the spec to implement,
in the order given in §12. When reality contradicts this file: say so in chat, record it
in `docs/STATUS.md`, and change §1–§3 only after the owner agrees.

"Showdown" is a working title. Renaming is a single find-and-replace and is the owner's
call.

---

## 1. Non-negotiable rules

1. **No version-control actions, ever.** Never run `git commit`, `git push`, `git tag`,
   `git merge`, `git rebase`, `git reset`, `git stash`, `git cherry-pick`, or
   `git checkout` / `git switch` / `git restore` that touches tracked files — nothing
   that changes history, the index, remotes, branches, or the working tree through git.
   Read-only git is fine (`status`, `diff`, `log`, `show`, `blame`).
   Never write commit messages, PR titles or descriptions, release notes for a commit,
   or `Co-Authored-By` / `Signed-off-by` trailers — not even as a "draft" and not even
   when asked. The owner does all version control. If a task seems to need a commit,
   finish the code and stop.
2. **No AI attribution** anywhere: not in code, comments, docs, package metadata, or
   generated files.
3. **Stay in scope.** Implement the current task. No unrelated refactors, renames, or
   deletions. No dependencies beyond §3 without asking first (state the reason, wait).
4. **§3 decisions are locked.** Propose changes in chat with reasons; never deviate
   silently.
5. **Nothing destructive without asking:** no `rm -rf` outside build output
   (`build/`, `.dart_tool/`, `bin/`), no `docker system prune`, no `docker volume rm`,
   no dropping or truncating tables, no `flutter clean` unless the build is actually
   broken.
6. **No secrets** in code, tests, fixtures, docs, or Dockerfiles. Only `.env.example`
   with placeholders.
7. **Done means the quality gate (§11) passed** and you actually ran it. If something
   could not be run, say so explicitly instead of implying it passed.
8. **The server is the sole authority** for game state, randomness, and chips. The
   client renders state and sends intents; it never decides an outcome.
9. **End every task with a short report:** files changed, what was verified (exact
   commands and results), open questions. Then stop — no commit.
10. **Keep `docs/STATUS.md` current** (what is done, what is known-broken, next step).
    It is the memory between sessions.

---

## 2. Product summary

- Anyone on the instance creates a **table** (no account, no shared password) and
  becomes its **host/admin**: the creating device stores a per-table admin token, and
  the host gets an **Admin** tab at the table (settings, lifecycle, players, chat
  moderation, hands). The host shares the link `https://<host>/t/<tableId>`.
  *(Owner decision 2026-09-05; replaces the single admin password.)*
- A **player** opens the link, enters the table password (if set) and a display name,
  and plays in the browser. Reconnecting after a refresh or network drop returns them to
  their seat.
- A **spectator** can watch a table (and chat) without a seat if the admin allows it.
- Everything happens in real time over one WebSocket per client. All game logic, dealing,
  and pot math run on the server.
- The service ships as two containers: `web` (static Flutter build + reverse proxy,
  the only exposed port) and `api` (Go, internal network only), plus one data volume.

Non-goals for v1 are listed in §13. Do not build them.

---

## 3. Locked decisions

| Area | Decision | Why |
|---|---|---|
| Repo | Monorepo: `backend/`, `frontend/`, `deploy/`, `docs/` | one compose file, one issue tracker, shared protocol fixtures |
| Backend language | Go, latest stable at project start; pin the exact version in `go.mod` and in the Dockerfile | required |
| HTTP | Standard library `net/http` with Go ≥1.22 method+path patterns (`"GET /api/tables/{id}"`, `r.PathValue`). No web framework. | fewest deps, nothing to learn |
| WebSocket | `github.com/coder/websocket` (+ `wsjson`) | small, context-aware, maintained |
| Wire format | JSON envelopes, protocol version integer, **full personalized snapshots** after every state change (plus an event list for log/animation) | ≤10 seats → snapshots are tiny; eliminates client-side reconciliation bugs |
| Persistence | SQLite via `modernc.org/sqlite` (pure Go, `CGO_ENABLED=0`), `database/sql`, WAL mode, embedded numbered SQL migrations applied at startup | single-binary, single-volume self-hosting; no DB container |
| Concurrency | One goroutine per table (actor). All mutations enter through the table's inbox channel; timers post into the same inbox. No shared-memory locking of game state. | race-free by construction |
| Randomness | `crypto/rand` Fisher–Yates; engine takes an injectable shuffle for deterministic tests | fairness + testability |
| Chips | `int64`, integer chips only, no decimals | exact split-pot math |
| Passwords | Table passwords: bcrypt (cost 10). Table admin token: 32 random bytes, base64url, handed to the creator once, only the SHA-256 stored with the table, constant-time compare. Session tokens likewise | standard |
| Logging / config | `log/slog` (JSON in prod, text in dev); configuration exclusively from environment variables, validated at startup, fail fast | 12-factor |
| Frontend | Flutter stable (pin in `pubspec.yaml` `environment` and the Dockerfile tag), **web is the only build target in v1**; code stays platform-neutral (no `dart:html`; `package:web` only behind an interface) | required; keeps mobile builds possible later |
| UI kit | `shadcn_flutter` **exclusively**. No `material_ui` / Material / Cupertino imports anywhere. Icons: `LucideIcons` bundled with shadcn_flutter. Use `shadcn_flutter_material` only if a hard blocker appears — ask first. | required; the package is Material-free by design and the two APIs collide |
| Routing | `go_router` with `ShadcnApp.router` | URL-addressable tables and admin pages |
| State | `flutter_riverpod` 3.x with `Notifier` / `AsyncNotifier`; no code generation for providers, no legacy providers | predictable, testable |
| Models | `freezed` 3.x + `json_serializable`; generated files are **checked in**; `make check-gen` fails when they are stale | immutable state, exhaustive `switch` on sealed message types |
| Other Flutter deps | Beyond the packages named in this table (plus `build_runner`, `freezed_annotation`, `json_annotation`, `flutter_localizations`): `web_socket_channel`, `http`, `shared_preferences`, `intl`, `qr_flutter`, `flutter_lints`. That is the whole allow-list. | |
| i18n | Flutter `gen-l10n` with `app_en.arb` (default) and `app_de.arb`, both complete at all times | owner and players are German-speaking; cost is near zero if done from day 1 |
| Reverse proxy / static | Caddy (`caddy:2-alpine`) serves the Flutter build and proxies `/api/*` and `/ws/*` to `api`. Plain HTTP on the exposed port by default; optional built-in auto-HTTPS via `SITE_ADDRESS` | 20-line config; sits behind Traefik/Dokploy/nginx unchanged |
| Images | `api`: multi-stage `golang:<ver>-alpine` → `gcr.io/distroless/static-debian12:nonroot`. `web`: `ghcr.io/cirruslabs/flutter:<ver>` → `caddy:2-alpine`. Both non-root. | small, no shell in prod |
| Time | Server-authoritative. All timestamps are Unix milliseconds UTC. Snapshots carry `server_ts`; the client computes an offset and drives countdowns from it. | consistent timers |
| Button rule | Simplified moving button (see §7.2), not the casino dead-button rule | correctness with far less state; documented deviation |
| Testing | Go: stdlib `testing`, table-driven, `go test -race`; `golangci-lint`. Flutter: `flutter analyze` (strict), `flutter test`. Shared protocol fixtures parsed by both sides. | |
| License | Owner's decision. Do not add a LICENSE file. | |

Before writing any `shadcn_flutter` widget code, read its component reference — the API
is not Material's (`PrimaryButton`, not `ElevatedButton`; its own `showDialog`, `Toast`,
`TextField`, `Select`, etc.). The reference lives at
`https://sunarya-thito.github.io/shadcn_flutter/llms-full.txt` (download it to
`.Codex/reference/`, which is git-ignored) and the package also offers an agent skill
(`npx skills add sunarya-thito/shadcn_flutter`). Do not guess widget names.

---

## 4. Repository layout

```
AGENTS.md
README.md                     self-hosting guide (M6)
Makefile                      every command in §10 exists here
docker-compose.yml            the single compose file (§9)
.env.example
.gitignore                    includes .Codex/reference/, .env, build outputs
.github/workflows/ci.yml      lint + test + compose build (M6; owner wires secrets)
backend/
  go.mod  go.sum  Dockerfile  .golangci.yml
  cmd/server/main.go          wiring only
  cmd/bot/main.go             test bots that join a table and play (§10)
  internal/
    config/                   env parsing + validation
    poker/                    PURE engine, no I/O: cards, deck, eval, hand state machine, pots
    table/                    table actor: seats, settings, timers, snapshots, events, persistence hooks
    protocol/                 wire types (JSON), version, fixtures test
    server/                   mux, handlers (public/admin), ws transport, auth, rate limits, middleware
    store/                    sqlite: migrations/*.sql (embedded), repositories
    leaderboard/              aggregation queries
    botclient/                shared by cmd/bot and integration tests
frontend/
  pubspec.yaml  analysis_options.yaml  l10n.yaml  Dockerfile
  web/                        index.html, manifest, icons (no external resources)
  lib/
    main.dart
    app/                      ShadcnApp, router, theme, l10n bootstrap
    core/                     config (API_BASE), rest client, ws client, session store, time sync, formatting
    protocol/                 freezed models mirroring docs/protocol.md
    features/
      landing/  join/  table/  admin/  leaderboard/
      table/widgets/          table_view, seat, community_cards, pots, action_bar, raise_control,
                              chat_panel, hand_log, table_leaderboard, shortcuts_overlay
    shared/                   playing_card, chip_stack, kbd_hint, connection_banner, confirm_dialog
    l10n/                     app_en.arb, app_de.arb
  test/
deploy/
  Caddyfile
  docker-compose.tls.yml      override for standalone auto-HTTPS
docs/
  STATUS.md                   living status (rule 10)
  protocol.md                 wire protocol — source of truth (extracted from §8 in M0)
  rules.md                    poker rules — source of truth (extracted from §7 in M0)
  protocol/fixtures/*.json    one file per message type, parsed by Go and Dart tests
```

---

## 5. Roles and domain model

**Admin (host)** — whoever created the table; identified by the table's admin token.
Manages that table only: players, settings, lifecycle, chat. Usually sits at the table as
a normal player (the `hello` carries both tokens, `you.is_admin` is set) and **never
receives other players' hole cards** (this is tested). The token may also be presented
alone for a seatless live view.

**Player** — seated at exactly one table per browser session. Identity is the display name
plus a per-table `player_token`.

**Spectator** — connected to a table without a seat. Can chat if allowed; can take a seat
via the join flow when the join policy permits.

### 5.1 Table

`id` (10 chars from `abcdefghjkmnpqrstuvwxyz23456789`, `crypto/rand`), `name`
(1–40 chars), `created_at`, `state`:

| State | Meaning |
|---|---|
| `waiting` | created, no hand has ever started |
| `running` | hands are dealt whenever ≥2 players are eligible; otherwise idle-but-running |
| `paused` | current hand finishes, then no new hands |
| `ended` | final; stacks frozen and recorded; no joins, no actions; leaderboard finalized |

Transitions: `waiting→running` (admin Start, or `auto_start`), `running↔paused` (admin),
`{waiting,running,paused}→ended` (admin End: after current hand, or "End now" which voids
the current hand and returns bets). `ended` is terminal. Delete is allowed in any state
except `running`.

### 5.2 Table settings

All settings are editable live in the admin panel. "Applies" tells the server when a
change takes effect. Validation errors are returned per field.

| Setting | Type | Default | Constraints | Applies |
|---|---|---|---|---|
| `password` | string or null | null | 0 or 4–64 chars; stored as bcrypt; `requires_password` is what clients see | next join attempt |
| `max_players` | int | 9 | 2–10; not below currently seated count (incl. busted, sitting out) | immediately |
| `start_money` | int64 | 10000 | 1–10^12 | future joins and rebuys |
| `small_blind` | int64 | 50 | ≥1 | next hand |
| `big_blind` | int64 | 100 | ≥ `small_blind` | next hand |
| `ante` | int64 | 0 | ≥0 | next hand |
| `turn_time` | int seconds | 30 | 5–600 | next hand |
| `disconnected_turn_time` | int seconds | 10 | 3–`turn_time` | next hand |
| `sit_out_after_missed_turns` | int | 2 | 1–10 | immediately |
| `join_policy` | enum | `always` | `always` (seat now, dealt in next hand) · `before_start` (only while `waiting`) · `closed` (no new players; reconnects and spectators unaffected) | immediately |
| `allow_spectators` | bool | true | | immediately (existing spectators are disconnected when set to false) |
| `spectator_chat` | bool | true | | immediately |
| `chat_enabled` | bool | true | | immediately |
| `allow_rebuy` | bool | true | busted players may re-buy `start_money` between hands | immediately |
| `showdown_reveal` | enum | `all` | `all` · `winners_only` | next hand |
| `auto_start` | bool | true | start the first hand automatically when ≥2 players are eligible | immediately |
| `hand_delay_ms` | int | 5000 | 2000–15000; pause between hand end and next deal | next hand |

Server constants (not settings): `street_delay_ms=800`, `runout_delay_ms=1200`,
`showdown_delay_ms=3500`, `hello_timeout=5s`, `ws_ping_interval=20s`.

### 5.3 Player (per table)

`id`, `name` (see §5.6), `seat` (0..`max_players`−1, lowest free seat assigned by the
server), `stack`, `status` ∈ {`active`, `sitting_out`, `busted`, `left`}, `connected`,
`muted`, `missed_turns`, `buy_in_total` (start money + all rebuys + admin additions),
`joined_at`, `left_at`. Per-hand fields live in the hand state, not here.

### 5.4 Chat message

`id`, `table_id`, `author_kind` ∈ {`player`, `spectator`, `admin`, `system`}, `author_name`,
`text` (1–300 chars, control characters stripped, plain text only — no markup/links
rendering), `ts`. The server keeps the last 200 per table and sends the last 50 on
connect. Rate limit: 1 message/s with a burst of 5 per connection.

### 5.5 Hand record

`id`, `table_id`, `number` (1-based per table), `started_at`, `ended_at`, `button_seat`,
`small_blind`, `big_blind`, `ante`, `stacks_at_start` (JSON, seat→stack), `events`
(JSON array, the full event log of §8.4), `results` (JSON: per seat net change, pots
won, hand description, cards revealed). `stacks_at_start` makes restart recovery
possible (§6.6).

### 5.6 Display names

Trim, collapse inner whitespace, 1–20 characters, Unicode letters/digits/space/`_ - .`
only, no control characters. Unique per table case-insensitively (across players and
spectators, including `left` players of the current table). Reserved: `system`, `admin`,
`dealer`.

---

## 6. Backend

### 6.1 Packages

- `internal/poker` — pure, deterministic, no goroutines, no time, no I/O. Sketch:

  ```go
  type Card uint8                          // 0..51; String() -> "As", "Td"; ParseCard("Td")
  type Category int                        // HighCard .. StraightFlush
  type HandValue struct { Category Category; Rank uint32; Best [5]Card }  // Rank: higher wins
  func Evaluate(cards []Card) HandValue    // 5, 6 or 7 cards -> best five
  func (h HandValue) Describe() string     // "Two Pair, Kings and Nines"

  type Hand struct{ /* one hand's full state */ }
  func NewHand(cfg HandConfig, players []Seat, shuffle func([]Card)) *Hand
  func (h *Hand) ToAct() (seat int, ok bool)
  func (h *Hand) Options(seat int) Options // fold/check/call amount/raise min-max/all-in
  func (h *Hand) Apply(seat int, a Action) ([]Event, error)
  func (h *Hand) Timeout(seat int) []Event // check if possible, else fold
  func (h *Hand) Done() bool
  func (h *Hand) Results() Results         // pots, winners, net per seat, revealed cards
  ```

- `internal/table` — the actor. Owns settings, seats, the current `*poker.Hand`, timers,
  connected clients, and produces personalized snapshots. Public API is a small set of
  typed commands sent through the inbox; every command returns a result through a reply
  channel. Persistence is delegated to a single ordered persister goroutine
  (`chan persistJob`) so slow disk never blocks the actor; the persister is drained on
  shutdown.
- `internal/server` — HTTP mux, middleware (request id, logging, recover, rate limit,
  security headers in dev), REST handlers, WebSocket transport (one reader goroutine and
  one writer goroutine per connection, bounded outbound queue of 64 messages; a full queue
  closes the connection with code 1008), admin auth.
- `internal/store` — SQLite. Tables: `tables`, `table_settings` (1:1), `players`,
  `sessions` (token hash, kind, table_id, player_id, expires_at), `chat_messages`,
  `hands`, `player_results` (denormalized final per-table results kept for the global
  leaderboard even after retention deletes `hands`/`chat_messages`), `admin_actions`
  (audit: chip adjustments, kicks, setting changes), `schema_migrations`.

### 6.2 Configuration (environment)

| Variable | Default | Notes |
|---|---|---|
| `LISTEN_ADDR` | `:8080` | |
| `DATA_DIR` | `/data` | SQLite file `showdown.db` + WAL files |
| `TABLE_RETENTION_DAYS` | `90` | ended tables: delete `hands` and `chat_messages` after N days; the table and its players (final standings) are kept |
| `MAX_TABLES` | `100` | non-ended tables |
| `MAX_CONNECTIONS_PER_IP` | `50` | |
| `TRUST_PROXY` | `true` | use `X-Forwarded-For` (set by Caddy) for rate limiting |
| `DEV_CORS_ORIGIN` | empty | dev only, e.g. `http://localhost:3000`; enables CORS for that origin |
| `WEBRTC_STUN_URLS` | empty | STUN servers handed to browsers for voice and video (`GET /api/config` → `ice_servers`); empty = same network only; `VOICE_STUN_URLS` (first releases) still accepted |
| `WEBRTC_TURN_URLS` / `WEBRTC_TURN_USERNAME` / `WEBRTC_TURN_CREDENTIAL` | empty | optional TURN relay with long-term credentials, all three together; part of `ice_servers` |
| `LOG_LEVEL` / `LOG_FORMAT` | `info` / `json` | `text` for dev |

### 6.3 Public REST API

All responses JSON. Errors: `{ "error": { "code": "<snake_case>", "message": "...", "field": "..."? } }`
with proper status codes. Codes are part of the protocol doc.

| Route | Purpose |
|---|---|
| `GET /healthz` | liveness, always 200 |
| `GET /readyz` | 200 when DB reachable |
| `GET /api/tables/{id}/info` | `{name, state, requires_password, join_policy, allow_spectators, seated, max_players, blinds}` for the join page |
| `POST /api/tables/{id}/join` `{name, password?}` | → `{player_token, player_id, seat}`. Errors: `wrong_password`, `name_taken`, `table_full`, `joins_closed`, `table_ended`, `invalid_name` |
| `POST /api/tables/{id}/spectate` `{name, password?}` | → `{spectator_token}`. Errors as above plus `spectators_disabled` |
| `POST /api/tables` `{name, settings}` | create a table; → table object plus `admin_token` (returned once). Errors: `validation_failed`, `too_many_tables` |
| `WS /ws/table/{id}` | the game connection (§8) |

Rate limits (per IP): join/spectate 10/min, info 60/min, table creation 5/min, WebSocket
upgrades 30/min.

### 6.4 Table admin REST API

Every route requires `Authorization: Bearer <admin_token>` where the token is the one
returned when *that* table was created; a token of another table, or an unknown table,
answers 401. There is no login, no table list and no global admin.

| Route | Purpose |
|---|---|
| `GET /api/admin/tables/{id}` | full table incl. settings and players |
| `PATCH /api/admin/tables/{id}/settings` | partial update; per-field validation; response tells which fields apply next hand |
| `POST /api/admin/tables/{id}/start` · `/pause` · `/resume` · `/end` (`{immediate: bool}`) | lifecycle |
| `DELETE /api/admin/tables/{id}` | not while `running` |
| `POST /api/admin/tables/{id}/players/{pid}/kick` | fold if in hand, free seat after hand |
| `POST /api/admin/tables/{id}/players/{pid}/chips {delta, note}` | between hands only (queued until hand end); audited |
| `POST /api/admin/tables/{id}/players/{pid}/mute {muted}` | |
| `GET /api/admin/tables/{id}/hands?limit&before` | hand history |
| `DELETE /api/admin/chat/{table_id}/{msg_id}` | remove a chat message (broadcasts removal) |

The host normally plays: the `hello` carries the player token plus `admin_token`, and the
server sets `you.is_admin` and marks the host's chat lines as `admin`. Presenting the admin
token alone gives a seatless live view (`role: "admin"`).

### 6.5 Leaderboards

- **Table leaderboard** (inside the snapshot, always current): per player `name, stack,
  net = stack − buy_in_total, hands_won, biggest_pot`. Sorted by `net` desc.
- There is **no global leaderboard** (owner decision 2026-09-05): results stay inside
  the table (snapshot leaderboard, final standings on `table_ended`, admin detail of an
  ended table). Names are not authenticated identities — say so in the README.

### 6.6 Robustness

- **Restart recovery:** on boot, load every non-ended table with settings and players. A
  hand that was in progress is voided: stacks are reset from `stacks_at_start`, the hand
  row is marked `voided`, clients get a system chat line. Player and spectator sessions
  are restored from `sessions`, so everyone reconnects into their seats with their
  stored tokens.
- **Graceful shutdown:** on SIGTERM stop accepting, send `server_restarting` to all
  connections, drain the persister, exit within 10 s.
- **Disconnects:** a disconnected player keeps the seat and stack; their turns run with
  `disconnected_turn_time` and time out to check/fold; after
  `sit_out_after_missed_turns` consecutive timeouts (connected or not) the player is set
  to `sitting_out` and not dealt in. Reconnecting does not reset `missed_turns`; a manual
  action does.
- **Seat takeover:** a second connection with the same token replaces the first (the
  old one is closed with code 4004 `replaced`).
- **Invariant checks in production:** after every hand the table asserts chip
  conservation (§7.9); a violation logs at `error` with the full event log and pauses the
  table.

### 6.7 Security

- WebSocket upgrade requires `Origin` to match the request `Host` (same-origin through
  the proxy); dev origin allowed only via `DEV_CORS_ORIGIN`.
- Tokens are never accepted in query strings; they travel in the `hello` message or the
  `Authorization` header.
- Every inbound message has a size cap (8 KiB) and a rate cap (20 commands/s per
  connection, chat limits from §5.4).
- Admin never receives hole cards; spectators never receive hole cards; a player only
  ever receives their own hole cards until a reveal event. One test per statement.
- No outbound network calls from `api`, ever.

---

## 7. Poker rules (Texas Hold'em, No-Limit)

Moved verbatim to `docs/rules.md` in M0; that file is the source of truth.

---

## 8. Wire protocol (v1)

Moved verbatim to `docs/protocol.md` in M0; that file is the source of truth.

---

## 9. Deployment

### 9.1 `docker-compose.yml` (repo root)

```yaml
services:
  web:
    image: ghcr.io/OWNER/showdown-web:latest   # OWNER is set by the repo owner
    build: ./frontend
    ports:
      - "${WEB_PORT:-8080}:80"
    environment:
      SITE_ADDRESS: ${SITE_ADDRESS:-:80}
      API_UPSTREAM: api:8080
    depends_on:
      api:
        condition: service_healthy
    restart: unless-stopped
  api:
    image: ghcr.io/OWNER/showdown-api:latest
    build: ./backend
    environment:
      TABLE_RETENTION_DAYS: ${TABLE_RETENTION_DAYS:-90}
      MAX_TABLES: ${MAX_TABLES:-100}
      LOG_FORMAT: json
    volumes:
      - data:/data
    expose: ["8080"]            # no `ports:` — never reachable from outside
    healthcheck:
      test: ["CMD", "/showdown", "-healthcheck"]   # binary flag that GETs /readyz; distroless has no curl
      interval: 10s
      timeout: 3s
      retries: 5
    restart: unless-stopped
volumes:
  data:
```

- `api` has no published ports; `web` is the single entry point. Behind Dokploy/Traefik/
  nginx: point the proxy at `web` on port 80 and leave `SITE_ADDRESS=:80`.
- Standalone TLS: `deploy/docker-compose.tls.yml` overrides `web` to publish 80 and 443,
  add a `caddy_data` volume, and requires `SITE_ADDRESS=poker.example.com`.
- The api Dockerfile creates `/data` owned by `nonroot` in the build stage and copies it
  with `--chown` so the named volume is initialized writable for the non-root user.
- Frontend Dockerfile: `flutter build web --release --no-web-resources-cdn` so CanvasKit
  is served locally and the app makes **no external requests at all** (verify in the
  browser network tab as part of M3).

### 9.2 `deploy/Caddyfile`

```
{$SITE_ADDRESS}

encode zstd gzip
handle /api/* { reverse_proxy {$API_UPSTREAM} }
handle /ws/*  { reverse_proxy {$API_UPSTREAM} }
handle /healthz { respond "ok" 200 }
handle {
  root * /srv
  try_files {path} /index.html
  file_server
}
header {
  X-Content-Type-Options nosniff
  Referrer-Policy same-origin
  Permissions-Policy "camera=(), microphone=(), geolocation=()"
  Content-Security-Policy "default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; font-src 'self'; connect-src 'self'; frame-ancestors 'none'; base-uri 'self'"
}
@nocache path /index.html /flutter_bootstrap.js /version.json
header @nocache Cache-Control "no-cache"
```

If the Flutter build needs a CSP relaxation, make the smallest possible change and
document it in `docs/STATUS.md`. HSTS is added only in the TLS override.

### 9.3 `.env.example`

```
WEB_PORT=8080
SITE_ADDRESS=:80
MAX_TABLES=100
TABLE_RETENTION_DAYS=90
```

---

## 10. Frontend

### 10.1 Routes

| Route | Screen |
|---|---|
| `/` | landing: paste a table link/code, **Create a table** (settings dialog → stores the admin token → `/t/:tableId`) |
| `/t/:tableId` | join: table name, seats x/y, state, password field (if required), name field, **Join** / **Spectate**; "You host this table" badge for the creator, "I host this table: enter the admin key" for a host on another device; if a stored token for this table exists → skip straight to play and reconnect |
| `/t/:tableId/play` | the table |
| anything else | 404 with a link home |

### 10.2 Table screen

- **≥1024 px:** top bar (table name, blinds, hand #, connection indicator, a panel
  toggle with unread badge and one menu holding sound, deck colors, coins/BB,
  shortcuts, language, theme, take a seat / leave / other table; owner decision
  2026-09-05). Center: oval table with up to 10 seats, the viewer's
  seat rotated to bottom-center (spectators/admin: seat 0 at bottom). Community cards and
  pot chips in the middle with labels "Main pot" / "Side pot n". Bottom: action bar.
  Right: collapsible panel with tabs **Chat · Log · Leaderboard**, unread badge when
  collapsed.
- **<768 px:** table on top, action bar pinned to the bottom, panel as a bottom sheet.
  Everything must remain usable on a phone in portrait.
- **Seat widget:** name, stack (formatted with thousands separators via `intl`), initials
  avatar, badges (dealer button, SB/BB, sitting out, disconnected, all-in, "waiting for
  next hand"), current bet in front, hole cards (face-down for others until revealed),
  turn indicator with countdown ring driven by `deadline_ts` and the server time
  offset, last action label that fades.
- **Own hand:** shows `you.hand_description`; the five best cards are highlighted at
  showdown from `hands_revealed`/`pot_awarded` data.
- **Action bar:** `Fold` · `Check`/`Call n` · `Bet`/`Raise` (opens the raise control:
  slider + numeric input + presets Min · ½ Pot · ¾ Pot · Pot · All-in) · `All-in`. Buttons
  stay visible but disabled when it is not your turn so the layout never jumps. Illegal
  amounts are clamped and the reason is shown inline. Confirm with Enter.
- **Hand log:** one line per event, e.g. `Bob raises to 300`, `Flop: A♥ 7♣ 2♦`,
  `Alice wins 1,200 (main pot) with Two Pair, Aces and Sevens`. Copy-as-text button.
- **Chat:** single-line input, Enter sends, timestamps, deterministic per-name color,
  system lines for joins/leaves/results, admin lines highlighted, muted notice.
- **Connection banner:** "Reconnecting…" with attempt count; automatic reconnect with
  exponential backoff 0.5 s → 10 s with jitter, re-sending `hello` with the stored token.
- **Your turn:** browser tab title changes to "▶ Your turn — Showdown" while the tab is
  not focused (`SystemChrome.setApplicationSwitcherDescription`).
- **Cards and chips** are drawn with `CustomPainter` (no image assets): white cards,
  red/black suits, optional four-color deck toggle.
- **Animations:** subtle only — deal fade/slide, chips sliding to the pot at street end,
  winner highlight. Nothing that delays input.

### 10.3 Keyboard map

Shortcuts are the single source of truth in `lib/features/table/shortcuts.dart`, shown as
`kbd` hints on buttons and in the `?` overlay. They are **inactive while any text field
has focus**; `Esc` in a text field returns focus to the table. Every interactive control
is reachable with Tab and activatable with Space/Enter.

| Key | Action |
|---|---|
| `F` | fold |
| `C` | check / call |
| `R` | open raise control and focus the amount input |
| `A` | select all-in (requires Enter to confirm) |
| `1` `2` `3` `4` | presets Min · ½ Pot · ¾ Pot · Pot |
| `↑` / `↓` | ± one big blind; with `Shift` ± five big blinds |
| `Enter` | confirm bet/raise |
| `Esc` | cancel raise control / close overlay / leave text field |
| `T` | focus chat input |
| `L` | toggle Log tab |
| `B` | toggle Leaderboard tab |
| `M` | toggle sound |
| `?` | shortcuts overlay |

Admin panel forms need no special shortcuts beyond full Tab navigation and Enter to
submit.

### 10.4 Admin tab (host)

- No login. The **New table** dialog on the landing page has the full settings form
  (§5.2) with inline validation; the returned admin token is stored per table in
  `shared_preferences` (`adminTokenProvider(tableId)`).
- The side panel of the table shows an **Admin** tab only when the device holds the
  table's admin token: controls Start / Pause / Resume / End (confirm dialog with "after
  this hand" vs "now, void hand") / Delete (confirm), the admin key with copy, **Copy
  link** and **QR code** (`qr_flutter`), then tabs Settings (per-field "applies …" hints,
  server validation errors), Players (Kick · Adjust chips (amount + note) · Mute), Chat
  moderation (remove message), Recent hands (expandable event log).
- A 401 on any admin call drops the stored key (the tab disappears) and says so.

### 10.5 Client architecture

- `core/ws_client.dart`: connection state machine (`disconnected → connecting → hello_sent
  → ready`), typed send with `id` correlation and per-command `Future` completion, inbound
  stream of decoded messages, heartbeat, backoff.
- `core/session_store.dart`: `{tableId → token, role}` in `shared_preferences`.
- `core/time_sync.dart`: `offset = server_ts − local_now` updated on each snapshot/pong;
  countdowns use it.
- Riverpod: `wsConnectionProvider`, `snapshotProvider`, `handLogProvider` (ring buffer
  of 500 lines), `chatProvider`, `sessionProvider`, `adminApiProvider`,
  `settingsFormProvider(tableId)`, `localePreferenceProvider`, `themeModeProvider`,
  `soundEnabledProvider`.
- `protocol/`: freezed sealed `ServerMessage` / `ClientMessage` unions; `fromJson` throws
  a typed `ProtocolError` on unknown types; fixtures test.
- Theme: `ColorSchemes.darkZinc()` default, light variant, follows system by default,
  toggle in the top bar.
- Config: `API_BASE` via `--dart-define` (empty = same origin). WS URL derives from it
  (`http→ws`, `https→wss`).

---

## 11. Quality gate (definition of done for every task)

Run from the repo root; all must pass:

```
make lint      # gofmt -l (must print nothing), go vet, golangci-lint; dart format --set-exit-if-changed, flutter analyze
make test      # go test -race ./... ; flutter test
make check-gen # build_runner + gen-l10n produce no diff
```

Plus, when the touched area demands it:

- `internal/poker` keeps **≥90 % statement coverage** and contains:
  - the **exhaustive evaluator test**: all 2,598,960 five-card hands classified, counts
    equal exactly 1,302,540 high card · 1,098,240 one pair · 123,552 two pair ·
    54,912 trips · 10,200 straight · 5,108 flush · 3,744 full house · 624 quads ·
    40 straight flush (incl. 4 royal); plus tie-break tables (kickers, wheel,
    counterfeit two pair).
  - table-driven side-pot tests (2–5 all-ins, folded contributors, uncalled bets, odd
    chips across 2- and 3-way ties).
  - a **randomized simulation**: ≥10,000 hands with 2–10 random players, random legal
    actions, random stack sizes, asserting chip conservation after every event, legality
    of every offered option, termination, and that every hand ends with all chips in
    stacks.
- `internal/server` has an integration test that boots the server on a random port,
  creates a table through the admin API, connects 3–6 `botclient`s, plays 20 hands
  through timeouts/folds/all-ins, kills and reconnects a client mid-hand, and asserts the
  never-leak-hole-cards rules of §6.7.
- Frontend widget tests cover: action bar options → enabled buttons; keyboard map
  dispatch (incl. suppression while typing); join form validation; snapshot rendering
  with `hole_cards` omitted.
- `docker compose build` succeeds whenever a Dockerfile, the Caddyfile, or compose changed.
- `docs/protocol.md` / `docs/rules.md` updated whenever behavior they describe changed.

Makefile targets (all must exist by the end of M0/M2 as noted):

`dev-api` (M0: `go run ./cmd/server` with `DEV_CORS_ORIGIN=http://localhost:3000 LOG_FORMAT=text`),
`dev-web` (M0: `flutter run -d chrome --web-port 3000 --dart-define=API_BASE=http://localhost:8080`),
`gen`, `check-gen`, `lint`, `test`, `test-engine` (with coverage report), `build`, `up`,
`down`, `logs`, `bots` (M2: `go run ./cmd/bot -table <id> -password <pw> -count 6`).

---

## 12. Milestones

Work strictly in order. Each milestone ends with the quality gate, an updated
`docs/STATUS.md`, and a report — never a commit.

**M0 — Scaffold.** Repo layout of §4; Go module with `/healthz`, `/readyz`, config
loading, slog, SQLite open + empty migration; Flutter app with `ShadcnApp.router`, theme,
l10n (en/de), landing + 404 routes; Dockerfiles, Caddyfile, compose; Makefile; `docs/`
skeleton with §7 moved to `docs/rules.md` and §8 to `docs/protocol.md` verbatim (replace
them here with one-line pointers). Acceptance: `docker compose up --build` serves the
landing page on `WEB_PORT`; `docker compose port api 8080` reports nothing; `make lint
test` pass.

**M1 — Engine.** `internal/poker` complete per §7 with all tests of §11. No network, no
time. Acceptance: exhaustive evaluator test and 10k-hand simulation pass under `-race`.

**M2 — Server.** Table actor, persistence, public + admin REST, WebSocket protocol,
timers, reconnect, restart recovery, graceful shutdown, `cmd/bot`, integration test.
Acceptance: 6 bots play 100 hands against a running server with a restart in the middle
and no chips lost.

**M3 — Player UI.** Join flow, table screen, action bar with the full keyboard map, chat,
log, table leaderboard, reconnect banner, responsive layouts, no external requests
(verified in the browser network tab). Acceptance: two humans and four bots play a
session end-to-end in Chrome and Firefox; keyboard-only play works.

**M4 — Admin UI.** Login, table CRUD, live settings with apply-hints, lifecycle
controls, player management, chat moderation, link + QR, hands list. Acceptance: every
setting in §5.2 can be changed live and takes effect as specified.

**M5 — Leaderboards & polish.** Global leaderboard page and API, retention job,
animations, four-color deck, sound cue on your turn (optional, default off), German
strings reviewed. Acceptance: leaderboard correct across three ended tables with shared
names.

**M6 — Hardening & release.** Rate limits verified, CSP finalized, load test (20 tables ×
9 bots on 1 vCPU / 512 MB: p95 action→snapshot < 100 ms on LAN), README self-hosting
guide (Dokploy/Traefik and standalone TLS paths), `ci.yml` (lint, test, compose build;
image publishing job prepared but the owner adds registry secrets and tags).

---

## 13. Explicitly out of scope for v1

Omaha or any other variant · tournaments, blind schedules, payouts · time banks ·
run-it-twice, rabbit hunting · pre-actions (check/fold, call-any) · seat picking · user
accounts, OAuth, e-mail · native mobile builds (keep the code portable, don't build them)
· languages beyond en/de · emotes, avatars uploads · multiple admin roles · PostgreSQL ·
horizontal scaling (single process by design; document it) · hand replay animations ·
analytics of any kind.

If the owner asks for one of these, treat it as a new decision for §3/§13, not a quick
addition.

*Owner decisions 2026-09-05 (moved into scope, see `docs/rules.md` "Additions" and
`docs/STATUS.md`):* pre-actions (check/fold, call any), seat picking, rabbit hunting,
a time- or host-triggered blind schedule, hand replay (step-through of recorded events),
predefined avatars (20 painted icons, no uploads), a coins/big-blind display toggle.

---

## 14. Kickoff (first session)

1. Read this file completely. Check versions: `go version`, `flutter --version`,
   `docker compose version`. Record them in `docs/STATUS.md` and pin them where §3 says.
2. Fetch the `shadcn_flutter` reference into `.Codex/reference/` and skim the app,
   theming, button, input, dialog, and toast sections before writing UI code.
3. Implement **M0** exactly as specified. Do not start M1 in the same session unless M0's
   acceptance criteria pass.
4. Report per rule 9. Do not commit.
