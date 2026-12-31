# Profiles in Muffin

[Muffin](https://muffin.kiunke.dev) shows the apps of kiunke.dev in one place: status, releases, bug
reports and wishes. A player with a profile can connect it, so that Muffin knows which version and
browser a report is about. Off unless `MUFFIN_URL`, `MUFFIN_SECRET` and `MUFFIN_APP_URL` are set
(`.env.example`).

## How a player connects

1. In the profile, or on `/muffin` when they come from Muffin, they choose **Connect to Muffin**.
2. This server asks Muffin for a code and opens
   `<MUFFIN_APP_URL>/#/apps/showdown/verbinden?code=<code>`.
3. They confirm in Muffin. The code works once and for ten minutes.

A player who signs in here with revoked and allowed the shared ID (`REVOKED_FAMILY`) needs no code if
they did the same in Muffin: step 1 is enough.

Nothing is sent about a player who has never asked for a code.

## What this server sends

`POST <MUFFIN_URL>` with JSON:

```json
{"v":1,"app":"showdown","action":"code","account":{"ref":"…","name":"Robin","version":"v1.11.0","device":"Firefox, Windows"}}
```

| `action` | when | answer |
|---|---|---|
| `code` | the player asks for one | `{"code","expires_at"}`, `{"connected":true}` if the shared ID was enough, or 409 while Muffin takes no connections |
| `update` | a new display name, a server start, a look at the connection | `{"connected":bool}` |
| `remove` | the player disconnects | 200 |

`ref` is the profile's id. `code` also carries `"family":{"issuer","id","sub"}` when the player allowed
the shared ID at their last sign-in with revoked. An update carries no `device`; Muffin then keeps the one it has. Tables,
chats, hands and statistics are never sent.

## Signature

`X-Muffin-Signature: t=<unix seconds>,v1=<hex>`, where `v1` is HMAC-SHA256 with `MUFFIN_SECRET`
over `<t>.<body>`. Example, for the secret `secret`, the body `{"v":1}` and `t=1798700000`:

```
t=1798700000,v1=ab2fc9451cbca8250b1d65849a14b91c1bd8ca97fac47ebcb137a3226116fc0c
```
