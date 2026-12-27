# Poker nights in Munkki

What Showdown and Munkki say to each other when a player has their poker nights sent to
Munkki. Showdown's half is `backend/internal/munkki`, `backend/internal/recap` and
`backend/internal/server/munkki.go`; this page is what the receiver and the app have to
do.

`MUNKKI_URL` is the receiver's one address. Empty (the default) switches the feature
off: no route answers, nothing is stored and nothing is sent. It needs
`ACCOUNTS=true`, because a recap goes to a profile, never to a guest.

## What this is not

Showdown never holds a huddle key and never writes into a huddle. It hands the player a
recap of their evening; the player's phone makes a memory of it, and only when they say
so.

The recap names the other players and their chips, so the receiver must not be able to
read it. It is encrypted with a key that goes from Showdown's page to the phone inside
the QR code and never passes the receiver. What the receiver does see: that a recap
arrived for this player, when the evening ended, and roughly how long the recap is.

## Connecting

1. Showdown makes a secret and a recap key, each 32 random bytes (base64url, 43
   characters), and keeps both. Neither can be worked out from the other: the receiver
   sees the secret with every request.
2. The page shows `munkki://showdown?connect=<hash>&key=<recap key>&name=<instance>` as a
   QR code and as a link. `<hash>` is the base64url SHA-256 of the secret's text. The
   secret itself never leaves the server except in the `Authorization` header below.
3. The player opens the link in Munkki, sees `name`, and approves. The app, signed in,
   hands **the hash only** to its server, which stores it with the user. A hash that is
   already taken must be refused.
4. The app keeps `key` with the connection, on the phone or in storage only the user can
   decrypt. It must not reach the receiver, a log or a crash report.
5. Showdown asks with `status` every couple of seconds while the page is open. The
   receiver hashes the bearer token and looks it up. Once it answers 200, the profile
   is connected. Showdown gives up after ten minutes; the receiver should not let a
   hash that was approved but never used live much longer than that.

`name` is chosen by the instance: show it as text, and trust nothing about it. A link
without a `key` comes from an older Showdown, which sends no recaps.

Whoever photographs the code gets the key but nothing to open with it: the receiver
hands a recap only to the user who approved the connection.

## Requests

Always `POST MUNKKI_URL`, `Content-Type: application/json`,
`Authorization: Bearer <secret>`. The bearer token is not a JWT, so a Supabase function
has to be deployed with `--no-verify-jwt`. A body can be up to 16 KB.

| `type` | Body | Meaning |
|---|---|---|
| `status` | `{"v":1,"type":"status"}` | is this secret connected? |
| `event` | see below | a recap |
| `disconnect` | `{"v":1,"type":"disconnect"}` | the player ended it in Showdown: forget the hash |

```json
{ "v": 1, "type": "event", "id": "K3J5…", "kind": "session_recap", "at": 1789000000000,
  "data": { "box": "AAEC…" } }
```

- `id` names the recap. The same recap can arrive more than once (an answer that got
  lost, a restart), always with the same `id`: count it once and answer 200 again. The
  `box` is sealed anew each time and differs.
- `at` is Unix milliseconds, UTC: when the evening ended, not when it was sent.
- Ignore a `kind` or a field you do not know, and answer 200.

## Opening the box

`box` is base64url without padding: 12 bytes nonce, then the AES-256-GCM ciphertext with
its 16 byte tag at the end. The key is the 32 bytes `key` stands for. The additional
data is the text `showdown:session_recap:` followed by the event's `id`, so a box only
opens under the id it was sent with.

An example to test against, with the key bytes 0 to 31, the nonce bytes 0 to 11, and
the id `e1`:

```
key   AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8
box   AAECAwQFBgcICQoLPCCgOf_Uv2Gxdvv_OTULED9jGx5DJg4
text  {"v":1}
```

## The recap

```json
{
  "v": 1, "from": 1788985600000, "to": 1789000000000,
  "variant": "holdem", "rounds": 2, "hands": 84, "you": 0,
  "players": [
    { "name": "Alice", "net": 12000, "bought_in": 20000, "rounds": 2, "rounds_won": 1,
      "hands_played": 80, "hands_won": 21 },
    { "name": "Robo", "bot": true, "net": -12000, "bought_in": 30000, "rounds": 2,
      "rounds_won": 1, "hands_played": 84, "hands_won": 17 }
  ],
  "table": {
    "biggest_pot": { "amount": 18400, "winners": ["Alice"], "hand": "Full House, Kings full of Nines" },
    "best_win": { "name": "Alice", "hand": "Full House, Kings full of Nines",
                  "cards": ["Kh", "Ks", "Kd", "9c", "9s"], "chips": 9200 },
    "best_loss": { "name": "Robo", "hand": "Flush, Ace high",
                   "cards": ["As", "Js", "9s", "4s", "2s"], "chips": -9200, "to": ["Alice"] }
  },
  "mine": {
    "best_win": { "…": "like above, without name" },
    "best_loss": { "…": "like above, without name" },
    "royal_flushes": ["h"]
  }
}
```

- `from` is when the first hand was dealt, `to` when the last round ended. An evening is
  every finished round of one table with less than six hours between one end and the next.
- `players` is the leaderboard, best first by `net`. `net` and `bought_in` are chips, the
  table's own play money, never a currency. Everybody is listed who was still seated at
  the end of a round; at most 20. `bot` is absent for people.
- `you` is the player's own place in `players`, counted from 0. It is absent for somebody
  who left before any round ended.
- `biggest_pot.hand` is absent when nobody had to show. Two winners split the pot.
- `chips` is what the hand brought (`best_win`) or cost (`best_loss`, negative), `to` who
  won it. `cards` are the five that make the hand: rank `2-9 T J Q K A`, suit `s h d c`.
  `hand` is English; word it from `cards` for any other language.
- `table` holds only hands the whole table saw. `mine` is the player's own record and may
  be a hand nobody else was shown: say so before it is posted.
- A hand that lies on the board entirely is nobody's and never appears.
- `royal_flushes` are the suits of the player's own. `variant` is `holdem` or `royal`; in
  Royal Hold'em (only Ten to Ace in the deck) they are far less rare.
- Everything but `v`, `from`, `to`, `variant`, `rounds`, `hands` and `players` can be
  absent. Names are typed by the players: show them as text.

## When it is sent

Once per evening, to every connected player who was dealt a hand in it, including one
who left early: 30 minutes after the last round ended, if no new round is being played.
While one is, Showdown waits for it to end, or until no hand was dealt for two hours. A
host who deletes the table ends the evening at once.

- Only finished rounds count. A round nobody ends is in no recap.
- An evening against bots alone is not sent, except to a player who made a royal flush.
- An evening that ended more than 24 hours ago is not sent any more.

## Answers

| Status | Showdown |
|---|---|
| 2xx | done |
| 401, 410 | the connection is over: Showdown stops, drops what is waiting and tells the player to connect again |
| 400, 409, 413, 422 | this message will never be taken: Showdown drops it |
| anything else, or none within 10 s | Showdown tries again after 10 s, 30 s, 2 min, 10 min, 30 min, then hourly |

A recap that could not be delivered within 24 hours of the evening's end is dropped.
Redirects are not followed.
