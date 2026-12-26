# Wins in Munkki

What Showdown and Munkki say to each other when a player has their wins sent to
Munkki. Showdown's half is `backend/internal/munkki` and
`backend/internal/server/munkki.go`; this page is what the receiver has to do.

`MUNKKI_URL` is the receiver's one address. Empty (the default) switches the feature
off: no route answers, nothing is stored and nothing is sent. It needs
`ACCOUNTS=true`, because a win belongs to a profile, never to a guest.

## What this is not

Showdown never holds a huddle key and never writes into a huddle. It tells Munkki that
something happened; the player's phone encrypts and posts. The messages below are
readable by the receiver, so they carry no table name, no table id (a table's address
is an invitation), no player names and no chip amounts.

## Connecting

1. Showdown makes a secret of 32 random bytes (base64url) and keeps it.
2. The page shows `munkki://showdown?connect=<hash>&name=<instance>` as a QR code and
   as a link. `<hash>` is the base64url SHA-256 of the secret's text, 43 characters. The
   secret itself never leaves the server except in the `Authorization` header below.
3. The player opens the link in Munkki, sees `name`, and approves. The app, signed in,
   hands the hash to its server, which stores it with the user. A hash that is already
   taken must be refused.
4. Showdown asks with `status` every couple of seconds while the page is open. The
   receiver hashes the bearer token and looks it up. Once it answers 200, the profile
   is connected. Showdown gives up after ten minutes; the receiver should not let a
   hash that was approved but never used live much longer than that.

`name` is chosen by the instance: show it as text, and trust nothing about it.

## Requests

Always `POST MUNKKI_URL`, `Content-Type: application/json`,
`Authorization: Bearer <secret>`. The bearer token is not a JWT, so a Supabase function
has to be deployed with `--no-verify-jwt`.

| `type` | Body | Meaning |
|---|---|---|
| `status` | `{"v":1,"type":"status"}` | is this secret connected? |
| `event` | see below | a win |
| `disconnect` | `{"v":1,"type":"disconnect"}` | the player ended it in Showdown: forget the hash |

```json
{ "v": 1, "type": "event", "id": "K3J5…", "kind": "round_won", "at": 1789000000000,
  "data": { "players": 6, "bots": 1, "hands": 84, "tournament": true } }
```

```json
{ "v": 1, "type": "event", "id": "Q8XA…", "kind": "royal_flush", "at": 1789000000000,
  "data": { "suit": "h", "variant": "holdem" } }
```

- `id` names the win. The same win can arrive more than once (an answer that got lost, a
  restart), always with the same `id`: count it once and answer 200 again.
- `at` is Unix milliseconds, UTC: when it happened, not when it was sent.
- `round_won`: first place in a finished round, with more chips than were bought in and at
  least one hand dealt. `players` counts everybody in the round, the winner and the bots
  included.
- `royal_flush`: the player won a hand with a royal flush that used at least one of their
  own two cards. `suit` is `s`, `h`, `d` or `c`. `variant` is `holdem` or `royal`; in Royal
  Hold'em (only Ten to Ace in the deck) it is far less rare.
- Ignore a `kind` or a field you do not know, and answer 200.

## Answers

| Status | Showdown |
|---|---|
| 2xx | done |
| 401, 410 | the connection is over: Showdown stops, drops what is waiting and tells the player to connect again |
| 400, 409, 413, 422 | this message will never be taken: Showdown drops it |
| anything else, or none within 10 s | Showdown tries again after 10 s, 30 s, 2 min, 10 min, 30 min, then hourly |

A win that could not be delivered within 24 hours is dropped. Redirects are not followed.
