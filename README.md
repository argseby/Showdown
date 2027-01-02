# Showdown

Self-hosted No-Limit Texas Hold'em for friends. One `docker compose up`, no sign-up,
no external requests. Anyone on your instance creates a table, shares the link, and
plays in the browser. Player profiles are optional and off by default; guests can
always play.

![A full table in Showdown: nine players, the flop, bets on the table and the hand log](promo.png)

**Features**

- Real No-Limit rules: side pots, odd chips, min-raise rules, staged showdown, optional
  straddle and run-it-twice, blind schedule, time bank, all-in equity. Royal Hold'em
  (only Ten to Ace in the deck) as a per-table game variant.
- Up to 10 seats per table, reconnect into your seat after a refresh, spectators, seat
  changes between hands. A rules card on joining shows how the table is set up. Seats
  have fixed places so everyone sees the same table; a preference rotates you to the
  bottom instead.
- Tournament mode: no chip adjustments, and once a hand is dealt the money settings and
  the seats are locked, for the host too. A new round unlocks them again.
- When a table ends, the host can open a new round on it: same link, same seats,
  everyone keeps their place without joining again, stacks and blinds start over. The
  standings of the finished round stay on screen until each player closes them, and in
  the leaderboard after that.
- Host controls at the table: settings, start/pause/end, new round, kick, chips, mute,
  chat moderation, switching off a player's microphone or camera, hand history.
- A menu on every player: volume, mute, hide their video, hat, win streak, stickers or
  drawings, just for you.
- Voice chat and a small video tile per player, browser to browser (WebRTC). The server
  only relays the handshake; a TURN relay is supported for strict networks.
- Avatars with hats, a fire ring for players on a win streak, animated stickers and
  quick phrases, pencil drawings on the table (per table on or off, hidden per player
  or erased by anyone).
- Help while you learn, asked for by name when you join: a line that says what you are
  holding, the hand rankings a tap away with your own hand marked, the cards on the
  felt that make it ringed, the board read out in words — three hearts out there, a
  pair on the board, one card from a straight — and, on your turn, how often the hand
  wins against what the call is asking for, with the line the house strategy would
  take. Four answers —
  from "new to poker" to "no help" — set the lot, and each part is still a switch of
  its own under Settings. None of it says anything about anyone else's cards. The
  advice is the same brain the bots play with, so it is a tutor and not an oracle: the
  host allows it per table (`allow_advice`), and `PLAYER_ADVICE=false` takes it off a
  whole instance. Reading your own cards back to you is never withheld.
- Hand log with replay and export, per-table leaderboard with statistics, turn sound and
  notifications, English and German.
- Keyboard shortcuts for every action (press `?` at the table), and a game controller
  works too: X folds, A checks or calls, Y raises, the D-pad moves through the menus.
- Optional player profiles (`ACCOUNTS=true`): a name, a password and a recovery
  code — no mail server, no third party. A profile marks your seat and keeps your
  record: hands, winnings, the hands you made and the milestones you reached. Every
  section is private until you share it — with your friends or with everyone — and
  playing as a guest stays possible everywhere.
- Sign in with [revoked](https://docs.revoked.link) (`REVOKED_SIGN_IN=true`)
  instead of a password, from **any** revoked server. The sign-in starts with
  `api.revoked.link`, and a player on another server changes it right there.
  Nothing is registered in advance: the button is revoked's own
  [`revoked_sign_in`](https://pub.dev/packages/revoked_sign_in), which shows the
  request as a QR code for a phone and a link for this device, and the player
  approves in their Revoked app. The client id is this instance's own origin
  and PKCE is the only credential. A profile made this way has no password and
  no recovery code; the revoked server is how its owner proves who they are.
- Your table in your own vault (`REVOKED_NOW_PLAYING=true`): a player who signs in
  with revoked can connect this instance to their vault as a tool. It is given a
  section of its own there and keeps one entry in it saying which table they are at,
  with the stakes and the way in. A share over that entry resolves at read time, so
  the one link they get always points at the table they are at now — paste it in a
  chat, a forum signature or a stream overlay. It never reads anything of theirs, a
  closed table is named without its address, and the player pauses, narrows or revokes
  it in their Revoked app at any time.
- Poker nights in Munkki (`MUNKKI_URL`): a player with a profile can connect their
  Munkki account by scanning a code, and this instance then sends them a recap after
  every evening: the leaderboard, the biggest pot, the best hand that won and the best
  one that lost. The recap names the players and their chips, so it is encrypted with a
  key that only the phone gets, inside the code; Munkki's server cannot read it, and the
  phone decides what is posted. Munkki has to support it; what it must do is in
  [docs/munkki.md](docs/munkki.md).
- Friends: find someone by name or from their seat, and see where your friends are
  playing with the free seats and a way in. A friend at a table can call you over;
  requests and invitations reach you wherever you are in the app. Anyone can be
  declined quietly or blocked for good.
- Bots: short a player, the host adds one from the invite dialog. It reads its
  cards, weighs its chances against the price it is being offered, and folds,
  calls or raises accordingly — no solver, but a long way from random. Its seat
  says it is a bot, and the host kicks it like anyone else.
- Two containers, one SQLite file, images published on GitHub's registry.

## Install

You need Docker with the Compose plugin. Nothing is compiled on your machine.

**1. Get the compose files**

```
mkdir showdown && cd showdown
curl -fsSLO https://raw.githubusercontent.com/sbkiunke/Showdown/main/docker-compose.yml
curl -fsSL https://raw.githubusercontent.com/sbkiunke/Showdown/main/deploy/docker-compose.port.yml -o docker-compose.override.yml
```

The second file publishes port 8080. Leave it out if a reverse proxy in Docker reaches the
stack over its own network (see below).

**2. Optional: settings**

```
curl -fsSL https://raw.githubusercontent.com/sbkiunke/Showdown/main/.env.example -o .env
```

Edit `.env` if you want a different port, limits, a pinned release or STUN/TURN servers
for voice and video across networks (see [Settings](#settings)).

**3. Start**

```
docker compose up -d
```

Open `http://localhost:8080`, create a table and share the link with your group (the
**Invite** button at the table copies it and shows a QR code).

**Update**

```
docker compose pull && docker compose up -d
```

With a pinned release, change `IMAGE_TAG` in `.env` first.

Migrations run at start. A restart voids the hand that was in progress; players
reconnect into their seats.

## Reach it from the internet

Browsers only allow the microphone and camera on HTTPS (or `localhost`), so for voice
and video you need one of these.

**Behind your existing reverse proxy** (Traefik, nginx, Caddy, Nginx Proxy Manager,
Dokploy): point it at the `web` container on port 80 and let it terminate TLS.
WebSockets on `/ws/*` must be forwarded (Traefik and Caddy do that by default; nginx
needs the usual `Upgrade`/`Connection` headers).

If the proxy has its own Docker network (say `proxy-network`), attach `web` to it
instead of publishing a port. Download `deploy/docker-compose.proxy.yml` next to the
compose file and put this in `.env`:

```
PROXY_NETWORK=proxy-network
COMPOSE_FILE=docker-compose.yml:deploy/docker-compose.proxy.yml
```

Then `docker compose up -d` as usual and point the proxy at `showdown-web-1:80` (the
container name is `<stack name>-web-1`).

Point the proxy at the **web** container, never at `api` — the web container
terminates `/api/*` and `/ws/*` itself and reaches the API over the stack's own
private network. The API is deliberately not on the proxy network.

**Standalone with automatic HTTPS**: if nothing sits in front of the stack and ports
80/443 are reachable from the internet, download `deploy/docker-compose.tls.yml` and:

```
echo "SITE_ADDRESS=poker.example.com" >> .env
docker compose -f docker-compose.yml -f deploy/docker-compose.tls.yml up -d
```

Caddy obtains and renews the certificate.

**Portainer**: add a repository stack with compose path `docker-compose.yml` and set
the variables from `.env` in the stack environment. To update, set `IMAGE_TAG` to the new
release and redeploy. With `latest`, redeploy with "re-pull image" switched on.

## Settings

All settings live in `.env`; everything has a default.

| Variable | Default | Meaning |
|---|---|---|
| `WEB_PORT` | `8080` | port published on the host (with `deploy/docker-compose.port.yml`) |
| `SITE_ADDRESS` | `:80` | keep `:80` behind a proxy; a host name switches on automatic HTTPS |
| `WEBRTC_STUN_URLS` | empty | STUN servers for voice and video across networks, comma-separated, e.g. `stun:stun.l.google.com:19302` (public, no account needed). STUN only tells browsers their public address; audio and video stay browser to browser. Empty = same network only. Two servers, e.g. `stun:stun.l.google.com:19302,stun:stun1.l.google.com:19302`, let the app recognise a symmetric NAT and tell the player that a relay is needed. The old name `VOICE_STUN_URLS` still works |
| `WEBRTC_TURN_URLS` | empty | TURN relay for players whose networks block direct connections (strict NAT, mobile carriers), `turn:`/`turns:` URLs, comma-separated. Media then passes through that relay, so it needs your own coturn or a hosted TURN service. Requires `WEBRTC_TURN_USERNAME` and `WEBRTC_TURN_CREDENTIAL` |
| `TABLE_RETENTION_DAYS` | `90` | hands and chat of ended tables are deleted after this many days; tables and final standings stay |
| `TABLE_MAX_HOURS` | `0` | close a table automatically once it has run this long. The table is told in its chat ten minutes before, then ends after the hand it is playing; one that cannot finish that hand is ended five minutes later anyway, which is what frees a table nobody can play on. A new round on the same table starts the clock over. `0` = no limit |
| `MAX_TABLES` | `100` | cap on tables that have not ended |
| `PLAYER_ADVICE` | `true` | whether a player may be told what to do on their turn — fold, check, call or raise — by the same strategy the bots play. `false` withholds the recommendation for the whole instance; hosts can also refuse it per table. It governs the recommendation alone: what a player's own cards make is read back to them either way |
| `IMAGE_TAG` | `latest` | `latest` = newest release, `v1.1.0` = a fixed release, `edge` = the same as `latest`, for older setups |
| `IMAGE_OWNER` | `sbkiunke` | only for a fork that publishes its own images |
| `PROXY_NETWORK` | – | with the proxy override: the Docker network of your reverse proxy |
| `API_UPSTREAM` | `showdown-api:8080` | what the web container proxies `/api` and `/ws` to |
| `REVOKED_SIGN_IN` | `false` | offer sign-in with revoked (needs `ACCOUNTS` and `PUBLIC_ORIGIN`) |
| `PUBLIC_ORIGIN` | – | the address players reach this instance at, no path |
| `REVOKED_ISSUERS` | – | only these revoked servers; empty accepts any |
| `REVOKED_ONLY` | `false` | the one server in `REVOKED_ISSUERS` is the only way to a new profile; profiles with a password keep it |
| `REVOKED_DEFAULT_ISSUER` | `https://api.revoked.link` | the revoked server the sign-in starts with; players can change it |
| `REVOKED_FAMILY` | – | the address that lists the operator's own apps; a player can allow them to recognise the same person |
| `REVOKED_NOW_PLAYING` | `false` | let a player keep the table they are at in their own revoked vault (needs `REVOKED_SIGN_IN`) |
| `MUNKKI_URL` | – | the address of Munkki's receiver for players' recaps (`https`, no query; needs `ACCOUNTS`). Empty = off, nothing is sent |
| `APP_STATUS_URL` | – | only for the official instance: where the badge in the footer gets the state of Showdown from, asked at most once a minute. Empty = off, and the badge shows the version |

Rarely needed, add them to the `api` service environment: `MAX_CONNECTIONS_PER_IP`
(50), `TRUST_PROXY` (`true`, rate limiting uses `X-Forwarded-For`), `LOG_LEVEL`
(`info`), `LOG_FORMAT` (`json` or `text`).

Table settings (game variant, blinds, antes, turn time, time bank, rebuys, straddle,
run it twice, showdown reveal, blind schedule, tournament mode and more) are set per
table by its host under Settings at the table.

## Hosting a table

There is no admin account. Whoever creates a table is its host: the creating browser
stores an **admin key** for that table and shows the host pages (table rules, players,
hands) under **Settings** at the table. Copy the key from there to manage the table from
another device (the join page has an "I host this table" field). Anyone with the key can manage the table, so share it only
with co-hosts. Each table has its own leaderboard; there is no instance-wide one, since
display names are chosen freely and are not identities.

## Backups

The whole state is one SQLite file in the `data` volume. `deploy/backup.sh` writes a
consistent copy while the server keeps running:

```
deploy/backup.sh                      # -> backups/showdown-<timestamp>.sqlite
```

Pass your compose flags after the script name if you use overrides. To restore, stop the
stack, replace `showdown.db` in the volume with the backup (delete `showdown.db-wal` and
`showdown.db-shm`), start again.

## Building from source

For development or a fork. The web image compiles the Flutter client: a few minutes and
about 2 GB of disk.

```
git clone https://github.com/sbkiunke/Showdown.git && cd Showdown
cp .env.example .env
make up      # = docker compose -f docker-compose.yml -f deploy/docker-compose.build.yml up -d --build
```

Releases: every push to `main` is tested, and when the app itself changed (`backend/`,
`frontend/`, `deploy/Caddyfile`), the same CI run publishes both images as the next version
and `latest`, then creates the tag and the GitHub release. The commit messages decide the
number: `fix:` raises the last one, `feat:` the middle one, `feat!:` or `breaking:` the
first. Other messages release nothing. Do not push tags by hand. A fork publishes under its own
owner and sets `IMAGE_OWNER`; make the packages public so they can be pulled without a
login.

## Development

```
make dev-api          # Go API on :8081 with CORS for the dev web server
make dev-web          # flutter run in Chrome on :3000, talking to :8081
make lint test check-gen
make bots TABLE=<id>  # scripted players
```

Poker rules: `docs/rules.md`. Wire protocol: `docs/protocol.md`. Load test: see
`deploy/docker-compose.loadtest.yml` and `make loadtest`. The server is a single process
by design (one goroutine per table); there is no horizontal scaling.

## Licence

Showdown is free to use, copy and modify, but not to sell: it is licensed under
the [GNU AGPL v3](LICENSE) with the Commons Clause. Changes must be published,
also when a modified version is only hosted, and nobody may charge for the
software or a service built on it. Bundled third-party material is listed in
[NOTICE](NOTICE).
