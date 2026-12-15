# The ping sender (retention slice 8)

A Cloudflare Worker on a 15-minute cron. It is the only thing that sends the game's pings. The game never sends one;
it writes a queue entry when a player leaves, and this Worker reads due entries, deletes each one, then sends it.

**Ships dark.** `DRY_RUN = "true"` in `wrangler.toml` (and any value other than `"false"` counts as on): it only lists
and logs what it would send. Nothing has been deployed, and no key exists yet.

## How it works

- Queue: ordered data store `Pings_v1`, scope `global`, entry `u_<userId>`, value `due minute (UTC) * 10 + kind`
  (1 new pal, 2 Bonus Egg). Written by `src/server/PingHost.lua` after the save's release at leave, deleted by the game
  at the next join. One key per player, so there is never more than one ping waiting.
- Every 15 minutes, two phases under one request budget:
  1. **Send**, per universe: list only the due window (`entry >= (now - 30 min) * 10 && entry <= now * 10 + 9`), oldest
     first. Junk and entries with no string id are deleted. Otherwise check the opt-in, then **delete, then send**. Only a
     2xx delete counts. A 404 means another run or the game's join took the entry, so it is not sent. A failed delete is
     not sent either. A failure misses a ping and never doubles one.
  2. **Clean**, with whatever budget is left: entries more than `LATE_MINUTES` (30) past due are deleted unsent. The game
     picks due times between 08:00 and 20:30 local (offsets in 15-minute steps, so +5:30 and +5:45 work), so a late send
     never lands at night.
  A dry run deletes nothing. It logs "would send" and "would delete". Stale entries are never in the send listing, so a
  backlog can't hide a due entry.
- Budget: `MAX_REQUESTS` (50, the Workers free plan's subrequest limit per run) and `MAX_SENDS` (15, at 3 requests a
  send). Raise both on a paid plan. Entries over the cap wait for the next run, which is still inside the 30-minute window.
- Send: `POST /cloud/v2/users/{id}/notifications` with `type: "MOMENT"`, the string's `messageId`, launch data
  `{"k":"nest"}` and no parameters (never a pet name).
- Quiet hours, the daily and weekly caps, the ask rules and an age gate are enforced in the game when it writes the
  entry. The age gate is a conservative PolicyService check: no entry unless `AreAdsAllowed` is true and, when present,
  `IsPhotoToAvatarAllowed` is true. An error means no entry. The game never records Roblox's opt-in, because
  `OptInPromptClosed` can't tell accept from decline. This Worker's opt-in check is the source of truth.

## Tests

```
npm test
```

Plain `node --test` against a fake Open Cloud. No network, no dependencies.

## What Spencer must create before this can send

1. **Notification strings** in Creator Hub, for each universe (beta `10777916361`, live `10774758591`):
   Engagement > Notifications > Create notification string.
   - "Your new pal is ready to hatch!" (kind `pal`)
   - "Your Bonus Egg is ready to hatch!" (kind `egg`)
   Copy each one's Asset ID into **both** `Pings.MessageIds` in `src/shared/Pings.lua` (beta and live) and `UNIVERSES` in
   `wrangler.toml`. While a place has no ids, the game never asks or queues there, even with the switch on.
   (Experience notifications need the experience to have at least 100 visits.)
2. **An Open Cloud API key** (Creator Hub > Open Cloud > API Keys), limited to both universes, with:
   - `universe.ordered-data-store.scope.entry:read` and `universe.ordered-data-store.scope.entry:write` (data store `Pings_v1`)
   - `user.user-notification:write`
   - `user.user-notification:read` (the opt-in check; keep it: the game does not record opt-ins)
   Restrict it to Cloudflare's egress if you like. Store it as a Worker secret, never in a file:
   `npx wrangler secret put ROBLOX_OPEN_CLOUD_KEY`
3. **Deploy** (`npx wrangler deploy`, logged in to his Cloudflare account). The cron in `wrangler.toml` is every 15 minutes.
   Watch a dry run's logs (`npx wrangler tail`) first.
4. **Go live** when the dry run looks right: set `DRY_RUN = "false"` and redeploy.
5. In the game: `/onboard pings on` turns the switch on for a test (beta or Studio, owner). The live switch is the
   `onboard_pings` key; it is off everywhere until set.
6. Optional: a right-to-erasure entry for the ordered data store `Pings_v1`, key pattern `u_{UserId}`.

## Not verified against the live API: check before setting DRY_RUN = "false"

- **The opt-in endpoint** (`GET /cloud/v2/notification-opt-in?user=users/{id}&universe=universes/{id}`, response
  `{isOptedIn}`, scope `user.user-notification:read`) is UNVERIFIED. Nothing has called it. It is the only opt-in
  check in the system. Before going live, call it with the key for a test account that opted in and one that didn't,
  and confirm both answers. If it returns 404 or another shape, every send falls through to Roblox's own check at send
  time. That works, but each send to a player who isn't opted in then costs a delete.
- The send body uses `messageId` (camelCase, per the API reference). One guide shows `message_id`. Send one real
  notification to a test account first.
- The list filters (`entry <= N`, `entry >= A && entry <= B`) and the response's `orderedDataStoreEntries` /
  `nextPageToken` names follow the Open Cloud v2 reference, and the fake in `test/` mirrors them. Check the dry run's
  "would send" lines against an entry you queued with `/ping due`.
- A 2xx from DELETE on an existing entry and a 404 on a missing one (the double-send guard depends on it).
- The PolicyService keys (`AreAdsAllowed`, `IsPhotoToAvatarAllowed`) come from the engine docs. Confirm `/ping due` on
  an adult test account doesn't say "PolicyService says no".
