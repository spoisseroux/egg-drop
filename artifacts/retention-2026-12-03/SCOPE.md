# Retention + social scope (2026-12-03)

Spencer, 2026-12-03, on Fable's RESEARCH.md: "Let's do all that, maybe a friends/social thing too? Streaks? Invite friends? Gift friends? See friends pets from friends list etc, stats? Scope all this out".

He approved all nine retention items, including the two that were his call:
- R5: tuck before the deck tour. This reverses the beta 60 order.
- R8: the first Bonus Egg hatches a second pal.

Social design is Fable's, in `SOCIAL-DESIGN.md`. This file is the engineering scope (Opus) for both: what changes where, the risks, and the order of the slices. Everything goes to the beta first, behind a switch, with review-driven-build per slice.

Code facts below come from a read of the tree on 2026-12-03. File:line references are at that commit (579623c6).

## Spencer's decisions (2026-12-03)

"Otherwise go forward with all recommended, getting reviews done, and fable reviews for any new ui."

Taken as Fable's recommendation on every call:
- Days together is a count that never breaks, with eggs on days 3, 7 and 14 and a charm on day 30.
- The Friend Egg is the invite reward. The inviter is paid only when the friend returns on day 2, with a cap of 3.
- The invite line is "{displayName} wants you to meet their pal in {experienceName}!". It is shown to him again before it goes into Creator Hub.
- Treats replace Lucky Blossoms.
- When a player has no friends present, empty gardens are filled from the Top today board.
- The Together bonus is on: +1 Star per round, 5 a day.

Every new UI gets a Fable review of real renders. Every slice gets a code review.

Open Cloud (R7): he asked whether we can make it ourselves. The key is created in Creator Hub, and he pastes the secret where it goes, because agents never type API keys. The host is a Cloudflare Worker cron (recommended) unless he says otherwise.

## Architect review (2026-12-03): changes applied to this plan

Verdict: the shape is mostly right. Two real bugs, both fixed below.

| Area | Original | Revised (reviewer's reason) |
|---|---|---|
| R1 chain | 9 steps, petting and hat in the chain | **Only forced beats in the chain.** Skippable beats (petting opened/saved, hat on) become custom events. A skip would otherwise hold every later step forever under hold-and-flush. |
| R1 arm | on `LeftAt` only | **In every step's custom fields,** so each funnel step can be split by R5 arm. |
| R1 `LeftAt` | through `FirstSession:emit` | **Logged directly in the PlayerRemoving handler** (as `Economy.eventNow`, init.server:1626). `emit` defers, then drops it once the player has left. Best effort; the Minute events back it up. |
| R1 `Return` | in FirstSession | **Its own module.** `FirstSession.new()` is nil for anything but a new save. |
| `seen` | written at leave | **Written on the 20 s lease renew and in the release write** (HatchProgress:2497). A separate leave write fails on shutdown. |
| R5 split | share value in `onboard_order4` | **Own number parser, default control.** `Onboard.resolve` treats any non-boolean as on, which would put everyone in order4. **The arm is picked once from a salted userId hash before the teach backfill** (HatchProgress:408 writes permanent bits from the global switch), **saved in the save, read from the save at all 16 call sites,** and published as a player attribute. |
| R7 sender | queue on tuck/land | **Queue entry written at leave, removed on join or claim.** No ping while online or after a hatch. **The cron is the only sender** (a game server can call Open Cloud through HttpService, but two senders means double pings). The cron removes the entry before sending, so a ping is missed rather than doubled. Only players with a successful opt-in are queued. The beta has its own message, key and queue. |
| Mailbox | claim on join | **The save keeps a ring of the last 20 applied ops,** then removes them from the mailbox, so a replay is harmless. The invite reward's op is fixed (`inv:<inviteeId>`) and marked in the invitee's save first. The inviter's caps are checked at claim time. A full mailbox never drops a reward. A MessagingService nudge lets an online inviter claim at once. |
| PalCard reads | 25 per app open | **Check `GetRequestBudgetForRequestType`,** keep a reserve for save loads, and load the first 8 cards first. |
| **R8 (bug)** | `Nest.Gifts[1]` becomes `kind="pet"` | **`NestState.resolve` picks the row at claim, not at land.** A first egg that landed with a hat would hit the pet row and pay 10 Stars, losing the hat. Fix: store `gift="pet:blip"` at land and dispatch on the stored value before the row. Live v1210 servers would pay 10 Stars (soft, no crash). Set the Bunny's bit inside the claim's own write, not a second `grantEarnedPet` write. Give the stamp-seven Paint Egg its own receipt. On the live ship, migrate to the latest version. |
| S2 | `u` in LaunchData | **`GetJoinData().ReferredByPlayerId`** (LaunchData can be forged). **Record `invitedBy` from slice 7,** because the join data arrives only on the first join. Friend gates use `IsFriendsWith`, cached per pair, not the 25-friend list. |
| PalCard | written from slice 12 | **Written from slice 7,** so friends already have cards when the Pals app ships. |

---

## Part A: retention (Fable's items 1 to 9)

### R1. A truthful funnel: "First session v4" (S, server only)

**Fable's correction.** "First pet" is the first petting, not a hatch. "Toy given" fires only on a bought toy being equipped (`init.server.lua:3019`). Because the chain is linear, every step after it is capped.

**Build:**
- `FirstSession.V4Steps`, a new table that is never renumbered.
- **The chain stays order-agnostic,** so the R5 split doesn't need two funnels. The steps every course order shares, in order:
  1. Board ready
  2. First merge
  3. Bear hatched (today's BearMet hooks, 3275/3295)
  4. Petting opened (a new client event `PetOpened`, whitelisted in `Onboard.Events`)
  5. First petting saved (1452, `GardenCareHost:77`)
  6. First gift hatched (the outfit success inside the `giftEgg` handler, 2802-2850)
  7. Hat on (the same write, kept as its own step in case auto-wear ever changes)
  8. Hook armed (NestTucked, `NestHost:277`)
  9. Tutorial complete (AllSet, 1879)
- **The deck lesson round goes out of the chain.** Its position depends on the R5 arm, so it becomes the custom event `DeckLessonDone`.
- **Custom events, each once per session:**
  - `Minute1`, `Minute3`, `Minute5`, `Minute10`.
  - `PetBackedOut`.
  - `EggMachineFirstOpen` (today's step 6, 2868).
  - `LeftAt`: on PlayerRemoving, the value is session seconds, and the custom field is the last V4 step reached plus the R5 arm.
- **`Return`, on a join that isn't the first day.** The field says what was waiting: `egg`, `stamp`, `away` or `none`. `FromPing` is added when the join carries notification launch data (R7). This needs `seen`, a new additive save field written at leave (`HatchProgress`; there is no last-leave time today). R9 needs `seen` too.
- **The V3 table:** keep logging it for two weeks alongside V4, then retire it.

**Check:** V4 step 9 should come out at about 28% (matching `AllSet`).

### R2. Stopwatch playthrough (no build)

On a phone, with a fresh save on the beta. Spencer or me via the device simulator. A real phone is better. Record the second each beat starts (Fable's list). The result sizes R6.

### R3. The first petting cannot fail (S, client)

**Today:**
- `BearNeeds:step` closes "Pet me!" on the greeting alone (`BearNeeds.lua:359`).
- The first cuddle needs a 3 s rub (`PetCuddle.First={seconds=3,close=.8}`, `PetCuddle.lua:19`).

**Change:**
- The first contact pays at once (hearts, the purr, the existing award call).
- The rub stays as a bonus.
- "Pet me!" closes only when the save reports the first petting. A server fact goes to the client.
- Backing out re-asks after 2 s.
- The server award (`Nursery.awardPet`) is unchanged.

**Risk:** the double-award guard. `AlreadySaved` already covers it.

### R4. The first gift comes to the player (S to M, client + Fable)

**Today:**
- A tap on the gift away from the machine starts a lead (`GiftChain:tap` at 449, `Chain.Near=12`).
- The server has no distance check (`giftEgg` handler).

**Change:**
- For the free first gift (Outfit) only, the tap opens the hatch where the player is standing.
- The lead to the machine moves to "first time the player can afford an egg": a new GiftChain phase keyed on Stars ≥ the cheapest egg.

**Rule check:** "all eggs crank" (memory) means the crank and emerge play before any reveal. A crank away from the machine needs a portable presentation, such as the machine summoned in miniature, or the handheld showing the crank. **This needs Fable to design.** `MachineSummonHost.lua` exists and may already be most of it.

### R5. Arm the tomorrow hook before the first exit (M)

**Course order today:** the order is hard-coded in Needs, GiftChain and teach. `Onboard.order3` (`Onboard.lua:50-72`, key `onboard_order3`) picks between the two orders that exist.

**Change:**
- A new feature, `order4`: pet → gift (hat) → Bonus Egg card → "Tuck it in" (cuts to the nest and plays the tuck) → Favourite prompt → deck tour.
- **Split:** the ConfigService key `onboard_order4` takes a share value, and the arm is picked by a userId hash. The arm goes to `LeftAt` and `Return`.
- **Stork brings two eggs:** an animation from Fable.
- **Favourite:** `AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true)`, from the client, once per save, using a coach bit. **There are no free coach bits** (29 and 30 were the last), so this needs a new mask field. **Verify the enum against the docs before building.**

**Risk:** this is the most-touched code in the game. It needs a full onboarding E2E on the beta, in both arms.

### R6. Shorten the deck-to-garden handoff (sized by R2)

**Candidates:**
- The reveal card closes by itself.
- The stork flight is shorter.
- The garden is preloaded behind the Welcome round.
- "Pet me!" shows the moment the egg opens.

Pick from the stopwatch.

### R7. A ping when the egg is ready (M to L, needs Spencer for a key and a host)

**Opt-in:** `ExperienceNotificationService:CanPromptOptInAsync` / `PromptOptIn`, client side, after the tuck, with Fable's one line first. 13+ only; Roblox enforces that.

**Sending:** this is the hard part. Open Cloud user notifications send at call time, and with about 13 DAU there's often no server running when an egg ripens.

**Proposed design:**
- The game writes `userId → readyAt` into an OrderedDataStore `NestReady` when an egg is tucked or lands.
- A scheduled job outside Roblox runs every 15 minutes. It lists entries with readyAt ≤ now through the Open Cloud ordered data store API, sends `POST /cloud/v2/users/{id}/notifications` with the Creator Hub message id, and deletes the entry.
- Candidate hosts: a Cloudflare Worker cron, or the home box.

**Needs from Spencer:**
- An Open Cloud key with ordered-datastore read/write plus user-notification scopes (he creates it).
- The notification string, created in Creator Hub (Fable writes the copy).
- Which host to use.

**Rules:** one a day, no fake urgency, launch data `{k="nest"}` so a tap lands at the nest.

### R8. Night one hatches a pal (M, server + Fable)

**Today:**
- The Bunny is `blip`, granted on the 7th stamp (`EarnedPets.Rules.blip={stamps=7,stars=400}`).
- `grantEarnedPet` (`HatchProgress.lua:1606`) re-checks `stamps>=7` (1618), and `earnedFree` (1635) mirrors it.
- A save can already hold two pets and switch between them (`companionId`, `CompanionsHub`).

**Change:**
- `Nest.Gifts[1]` becomes `{kind="pet",item="blip",stars=10}`.
- The nest hatch (`NestHost:274`) grants through a new `grantEarnedPet(..., source="nest")` path that skips the stamp check.
- The Bunny arrival card plays (coach bit `petArrived`, 1604).
- If the player already owns the Bunny, the gift falls back to today's hat row.
- Stamp seven gets a new prize: a Paint Egg (the gacha rule).

**Saves:** saves whose first nest egg has already landed keep the gift stored at land, so nobody's egg changes under them. The card shows a pal silhouette and "?" (Fable).

### R9. The pet finds something while you're away (S to M)

**Today:** Finds (`Finds.lua`) are active-play only, and no away time is stored.

**Change:**
- Uses the `seen` field from R1.
- On a join at least 4 h after `seen`, roll a capped Stars find (pays once a day; the day comes from `DailyContracts.dayOf`).
- The pet runs to the player and drops it. This is a client animation from Fable.
- Fable's goodbye line, "{pet} will look for treasure while you're gone", shows at AllSet and when leaving the deck.

---

## Part B: social (engineering for Fable's SOCIAL-DESIGN.md)

### Shared pieces (build once)

| Piece | What | Used by |
|---|---|---|
| `seen` save field | Last-leave time, additive (R1). | R1 Return, R9, S1 |
| **Mailbox** DataStore | Key userId, list of at most 10 `{kind, from, at, op}`. UpdateAsync append. Claimed on join inside the save's own claim, idempotent by `op`. | invite reward (S2), treats (S3) |
| **PalCard** DataStore | Key userId, written at most once per 5 min when the save changes. Holds pet id, look (paint, outfit, charm), name id, levels, day count, today's Daily score. No wallet, no purchases, no free text. | Pals app (S4), visiting pals (S5) |
| **Sender** (R7) | One notification per user per day. Priority: egg ready > treat > beaten score. Queue in an OrderedDataStore, keyed `userId:kind`, score = due time. | R7, S3, S4 |
| Friend check | `Player:IsFriendsWith` (server, cached per session) for pairs, and the existing capped `GetFriendsAsync` for lists. | S2 to S6 |

### S1. Days together (S)

- **Save:** `days={n, day}`, additive. +1 on the first join of a game day (`DailyContracts.dayOf`). It never goes down.
- **Milestones:** days 3, 7, 14 pay free eggs through the existing free-egg path (`RackState`/`HatchProgress` free mode, as used by the weekly Daily egg). Day 30 pays a charm. Day 2 is the R8 pal: label only, no second grant.
- **Stamp seven:** the Paint Egg here is the same R8 change.
- **Client:** the chip, plus a card that reuses the stamp pips.

### S2. Invite (S, then M with the reward)

- **Prompt:** client side, `SocialService:CanSendGameInviteAsync` then `PromptGameInvite(ExperienceInviteOptions{LaunchData = json {k="inv", u=inviterId}})`. Shown at the day-two hatch, on the Pals app, and at the Park when alone.
- **Landing:** server `GetJoinData()` on join (tolerate late launch data). If the inviter is in the server, land beside them. Otherwise the join is a normal one.
- **Reward ledger:** the invitee's save holds `invitedBy=userId`.
  - The invitee's Friend Egg pays at AllSet.
  - The inviter's pays when the invitee's day count reaches 2 and their second pal has hatched. The invitee's server writes to the inviter's Mailbox.
- **Gates (server):**
  - the two are friends;
  - the invitee's save is new;
  - the invitee's `AccountAge >= 7`;
  - the inviter's `inviteRewards` has 3 or fewer in total and 1 a day (save field).
- **Creator Hub referral banner:** Spencer posts it (public text).

### S3. Treats (S same server, M with the Mailbox)

- **Action:** `treat` with `{to=userId}`.
- **Server checks:**
  - they are friends;
  - both have saves;
  - the sender's AccountAge is 7 or more;
  - sender caps: 3 a day, 1 per friend per day (save field `treats={day, sent={}}`).
- **Delivery:** in the same server, pay at once. Otherwise to the Mailbox.
- **Receiver:** at most 5 paid a day (+2 Stars and Heart XP each); the rest wait.
- **Thanks:** one tap, a sticker id from 3. Same server only, or Mailbox.
- **Lucky Blossoms:** retired from the v4 scope.

### S4. Pals app and the "Beat Sam" line (S line, M app)

- **"Beat Sam" line:** the client reads the existing `DailyFriends` attribute and shows the best friend score above the player's. No server work.
- **App:**
  - a Pocket Deck app;
  - the server reads PalCards for up to 25 friends, 4 reads at a time, cached for the session, under the same server-wide limiter as `dailyFriends`;
  - published to the client as JSON;
  - the Pal Card reuses `PetInspect`;
  - Compare is client only.

### S5. Visiting pals (M to L)

- **What:** an ownerless pet built from PalCard data (the `PetAppearance` path, plus a wander controller with the garden's walk rules and a name tag).
- **Limits:**
  - at most 2;
  - swapped every few minutes;
  - none when the real friend is present;
  - client only, with no server pet. A visitor is cosmetic and has no physics authority, so each client spawns its own.

### S6. Together (S, Spencer's call)

- `+1 Star` per deck round while a Roblox friend is in the server, at most 5 a day (save field). Stamp and sticker on the result.

---

## Part C: slice order

| # | Slice | Size | Beta switch | Needs Spencer |
|---|---|---|---|---|
| 1 | R1 funnel v4 + `seen` + Return/LeftAt events | S | `FirstSessionV4` | no |
| 2 | R2 stopwatch (no build) | – | – | ideally his phone |
| 3 | R3 first petting + R4 gift in place | S-M | `Onboard_petfirst`, `Onboard_giftHere` | Fable: portable crank look |
| 4 | R5 order4 split + Favourite prompt | M | `onboard_order4` (share) | no (approved) |
| 5 | R6 handoff cuts | S-M | per cut | no |
| 6 | R8 night-one pal + S1 Days together (+ stamp-seven Paint Egg) | M | `NestPal`, `DaysTogether` | milestone eggs (Fable's table) |
| 7 | S2 invite prompt + landing (+ record `invitedBy`), S4 "Beat Sam" line, start writing PalCards | S-M | `Invite`, `DailyBeat` | invite text |
| 8 | R7 sender + opt-in (shared queue) | M-L | `Pings` | **Open Cloud key, host, notification text** |
| 9 | R9 away finds | S-M | `AwayFinds` | no |
| 10 | S2 invite reward + Mailbox | M | `InviteReward` | Friend Egg, cap, banner |
| 11 | S3 treats (same server, then Mailbox, then ping) | S, then M | `Treats` | treats replace Lucky Blossoms |
| 12 | S4 Pals app + PalCard | M | `PalsApp` | no |
| 13 | S5 visiting pals | M-L | `Visitors` | Top-today fill |
| 14 | S6 Together | S | `Together` | +1 Star income |

**Read points:**
- Funnel steps after each of slices 3 to 5, with four days of traffic each.
- D1 in two-week blocks from slice 4 onward.
- Invite numbers before slices 11 to 14. They only pay off once friends exist.
