# Plan: Showdown wins in Munkki, Munkki's half

Written 2026-12-26 from reading `huddle-app` (7.17.2). Steps 1 and 2 are built there since,
neither committed nor deployed. Steps 3 to 5 are open.
Showdown's half is done; what the two say to each other is in [munkki.md](munkki.md).
Paths below are in `huddle-app` unless they say otherwise.

## What the player gets

1. In Showdown they open "Wins in Munkki" and scan the code, or tap the link on the phone.
2. Munkki asks: "Connect Showdown (poker.example)?" They approve.
3. They win a round. Their phone says: "You won the round. Tell your huddle?"
4. A tap opens Munkki's create page in status mode, with the line already written:
   "🏆 Won the poker round! 6 players, 84 hands". They change it or pick huddles, and post.

Nothing is posted without that tap. Munkki's server never sees a huddle key, and an
iPhone can't be relied on to encrypt and post while the app is closed.

## Why a status

| Where | Fits? |
|---|---|
| **Status** | Yes. Whole huddle or several, 80 characters, optional photo, gone after a day. `wishStore.postStatus` already seals it per huddle. |
| Munkki (nudge) | No. The composer is deliberately for one person ("not a broadcast"). |
| Memory | Too heavy for every win. |
| Gaming session | Good later: a win could show in the evening's memory. |

One catch: a new status replaces the one you have. If you have one, the page has to say so
before you post.

## Before starting

- Done: what was open in `huddle-app`, the Steam function included, is committed
  (`9a8958d2`, not pushed). Only the scratch folder `tmp/` was left out.

## Step 1: Server (built)

In `supabase/functions/showdown/`, `migrations/2026_12_26_showdown.sql` and `config.toml`.
Checked with its own tests, and with the real Showdown server playing a round against it on
a throwaway Supabase Postgres. Not checked: a push arriving on a phone.

New function `supabase/functions/showdown/`, split like `steam` (`handler.ts` testable
without Deno, `index.ts` wiring, `push.ts` texts, `handler.test.ts`). Its own function,
because it is called by servers that strangers run.

**From Showdown** (`Authorization: Bearer <secret>`, body has `type`):

| `type` | Does |
|---|---|
| `status` | 200 if the secret's hash is connected, else 401. Marks it as used. |
| `event` | Stores the win, pushes once, answers 200. Same `id` again: 200, no second push. |
| `disconnect` | Deletes the connection. |

**From the app** (signed in, body has `action`): `connect {hash, name}`, `list`,
`disconnect {id}`, `wins`, `done {id}`.

Rules:

- The hash is the base64url SHA-256 of the secret. The `sha256` helper in
  `steam/codes.ts` returns hex, so it can't be reused as it is.
- A hash somebody else has approved is refused. The same user again is fine (a second tap).
- Body at most 4 KB. An unknown `kind` gets 200 and is ignored. Numbers and suit are
  checked; text from the message is never shown.
- At most 5 connections per user, and 30 wins per connection and day (422 above that).
- If the push fails, the win stays stored and the answer is still 200. The app finds it
  through `wins` when it opens.

**Migration** `migrations/<date>_showdown.sql`, closed to the app like the Steam tables
(RLS without a policy, grants revoked):

- `showdown_connections`: `id`, `user_id` (goes with the account), `secret_hash` (unique),
  `name`, `connected_at`, `used_at`. Never used after 15 minutes: deleted.
- `showdown_wins`: `id`, `connection_id` and `event_id` (together unique), `kind`, `won_at`,
  `data`, `received_at`. After `done` only the id stays, so that a late repeat doesn't ask again.
  Everything goes after three days.

`config.toml`: `[functions.showdown]` with `verify_jwt = false`, since the secret is no JWT.

Tests with `node --test`: each row above, repeats, limits, someone else's connection, a hash
connected twice, push failure. The byte format is pinned by the example in Showdown's
`internal/munkki/munkki_test.go`.

## Step 2: Connecting in the app (built)

- **Link** `munkki://showdown?connect=…&name=…`: iOS already passed on every `munkki://`
  link; on Android the manifest and `SteamReturnActivity` now let `showdown` through too.
  `HomeWidgetSync._handleLink` hands it to `openShowdownFromLink`.
- **Where it opens:** the Memory details page, over whatever is open, so a memory being
  written stays underneath. Not a waiting `pendingSession`: a drawer only lies over its own
  page, and somebody in the settings would have seen nothing happen. Before sign-in and
  unlocking it waits, like an invite link.
- **Approval drawer:** names the server in quotes, cleaned like on the server, and says to
  connect only if you opened the code yourself. Then it asks for notifications.
- **Memory details**, below Steam: connected servers (tap to disconnect) and "Connect
  Showdown" with the scanner. Hidden until the `showdown` function answers.
- Files: `lib/integrations/showdown/`, `test/integrations/showdown_connection_test.dart`,
  `test/router/showdown_link_test.dart`.

Not checked: a real phone, so neither the camera nor the link from the browser.

## Step 3: Telling the huddle

- **Push** `kind: showdown_win`, drawn like the Steam question: iOS shows it itself, on
  Android the app does (`main.dart`, `PushNotificationService`).
- **Tap** opens `CreateMode.status` with the line filled in. `StatusComposeController.text`
  can be set; `MemoryFormSheet` needs a parameter for it, and `homeStore` a `pendingWin`
  next to `pendingSession`.
- **Posted or dismissed** sends `done`. Wins still open show as one quiet card in the app, so
  a swiped-away push is not lost.
- **Texts** in German and English. Bots are named honestly ("4 players, 2 of them bots").
  A royal flush names the suit, and says so when it was Royal Hold'em.

## Step 4: Win card (optional)

The phone draws a picture, trophy or the five royal cards, and puts it on the status as its
photo (`StatusPhotoDraft`). It is encrypted like any status photo. Showdown sends nothing
more for this.

## Step 5: Release

1. Run the migration.
2. Deploy the function.
3. Check with `curl` that a wrong secret gets **our** 401, not the gateway's.
4. Release the app.
5. Set `MUNKKI_URL=https://<project>.supabase.co/functions/v1/showdown` in Showdown.

Showdown comes last: before that its button would lead to an app that can't answer. Also
due: the privacy policy (Munkki stores instance name and wins for up to three days; the push
text passes through Apple and Google unencrypted, like Steam's), "What's new", and `TODO.md`.

**Test on real phones:** iPhone and Android, app closed and open, app locked, code from the
camera and from the scanner, two huddles, an existing status, disconnecting from each side.

## Size

| Step | Size | Usable alone? |
|---|---|---|
| 1 Server | medium | testable against the real Showdown |
| 2 Connecting | medium | yes, wins are stored but not shown |
| 3 Telling | medium | this is the feature |
| 4 Win card | small | extra |

## Open decisions

1. **Status as the target?** Recommended, for the reasons above.
2. **Rounds won only against bots?** Showdown reports them. Recommended: no push for them,
   but royal flushes always count.
3. **Win card in the first version?** Recommended: after steps 1 to 3 work.
