# Slices 7 + 10: invites and the Friend Egg (plan)

Opus (Sol), 2026-12-13. Spencer 2026-12-13: "Start invites next". Sources: SCOPE.md "Spencer's decisions" (the Friend Egg
is the invite reward; the inviter is paid only when the friend returns on day 2, cap 3; the invite line goes back to
Spencer before it goes into Creator Hub), the architect table rows (Mailbox, S2, PalCard), sections S2 and "Shared pieces",
Part C rows 7 and 10; SOCIAL-DESIGN.md section 2 (and 4 for "Beat Sam"); audit-2026-12-13/FABLE-AUDIT.md section 4 and
row 9, PLAN.md item 10. Slice 6 is built (beta 88 = 447a2de6): `days` (DaysState/DaysHost) is the "day 2" fact.
Line anchors at 0bcbf285 (src/ and scripts/ same as beta 88). Plan only: nothing built, no Studio.

## Split: two slices, 7 ships alone

Together this is M-L: a prompt and a landing, a save record, a second DataStore with its own idempotency, a cross-server
nudge, a new rack bank and three places in the most-touched client code. Split:

| Slice | What | Size | Ships alone? |
|---|---|---|---|
| **7** | Invite prompt (3 places), join read (`ReferredByPlayerId`), landing, `invite` record on a new save, `Invite` analytics, "Beat Sam" line | S-M | **Yes.** Nothing is promised or paid. Invites recorded while 7 is live are paid when 10 lands (a pleasant surprise, never a promise). |
| **10** | Friend Egg for both, Mailbox DataStore + claim ring, MessagingService nudge, rack bank `friend`, Creator Hub banner | M | needs 7 |

**PalCard writing is deferred to slice 12** (the architect's row said "from slice 7"; this is a deliberate change for
the architect to accept or overrule). Reasons: no reader exists until the Pals app; at 13 players a day and 2 friend
plays in 56 days (FABLE-AUDIT section 1) almost no card written now would ever be read before slice 12; writing now
freezes a schema before its reader is designed; and it adds a periodic write when the audit's standing order is to cut
save writes (PLAN.md "Pause"). **"Beat Sam" (S4 line) is in slice 7**: client-only, one pure function and one label on
an existing data feed, its own switch, droppable without touching the invite.

## Policy finding (checked 2026-12-13)

- **Rewarding the inviter and the invitee is allowed.** Roblox's own Friend Invite Reward System guide
  (create.roblox.com/docs/production/promotion/referral-system) recommends rewards for both. Its guidance, which this
  design follows: reward each invitee once; consider a cooldown before an inviter can earn again (ours: 1 a day); an
  optional per-inviter limit (ours: 3, entered as the banner's reward limit); watch for abuse. The banner rule: "Make sure
  that the published banner accurately describes the referral system you have implemented in Studio." One banner live at
  a time. Eligibility: the experience has been live 1 day and follows the Community Standards.
- `ReferredByPlayerId` is read from `Player:GetJoinData()` and, per that guide, "automatically populates for all types of
  invitations" (our prompt, Roblox's own menu invite, a referral link). Referral links "never expire" and are **not
  limited to friends**, so the server checks friendship itself. The engine reference page does not document the field;
  the two-account beta test confirms its shape.
- **Never reward off-platform posting.** The reward is for a Roblox friend's in-experience behaviour: joining through a
  Roblox invitation, finishing the course, and coming back on a second day. No copy asks anyone to post or share a link
  outside Roblox. A stranger who joins from a link posted elsewhere pays nothing (the friendship gate). A friend who
  arrives through a link that was shared elsewhere is treated the same way Roblox treats every invitation type, so the
  posting itself earns nothing extra.
- **Under-13s:** these slices send **no experience notifications** (that is R7, slice 8). The invite is Roblox's own UI.
  `SocialService:CanSendGameInviteAsync` decides who may send, and our buttons hide when it says no. The MessagingService
  nudge is server-to-server and never reaches a player.
- Unrelated rule checked: Roblox Kids/Select's Aug 2026 ban on rewarded media feeds does not touch invites.
- `Player:IsFriendsWith` is **deprecated** on the engine reference. Use `Player:IsFriendsWithAsync` (pcall'd). There is a
  DevForum report of it returning false for real friends (a fix was announced), so a false answer **waits** and never
  refuses at once (see the abuse table).

## Goal and measure

Give a kid one easy, well-timed way to bring a friend, and pay for a friend who stays.
- Slice 7 measure: `Invite` shown / sent / joined per day; Creator Hub plays from the Friends source; D1 of `joined`
  players against ad players.
- Slice 10 measure: Friend Eggs credited (invitee) / sent / claimed (inviter); the share of recorded invitees reaching
  day 2.
- Honest frame (Fable): with about 13 daily players the volume is tiny. This is the only free traffic we can make, and
  it is cheap.

## The switches

New Onboard features, appended **last** to `Onboard.Features` (src/shared/Onboard.lua:76), and added to Attributes
(:77), Keys (:82), the server `switches` table (:164) and `Defaults` (:133). The same pattern as slice 6.

| Feature | Attribute / key | Slice | Owns | Repo default (live) |
|---|---|---|---|---|
| `invite` | `Onboard_invite` / `onboard_invite` | 7 | the three offers and the button, the join read, the record write, the landing, `Invite` analytics | **false** until Spencer OKs the line; the live-ship commit flips it to true |
| `dailybeat` | `Onboard_dailyBeat` / `onboard_dailybeat` | 7 | the "Beat Sam" line and its friends fetch | **false**; flipped true in the live-ship commit after Fable's render review |
| `invitereward` | `Onboard_inviteReward` / `onboard_invitereward` | 10 | the Friend Egg credit, send and claim, the rack `friend` bank, the mailbox, the nudge | **false**; turned on live **the same day Spencer publishes the Referral Rewards banner** (the banner must match) |

- The beta sets all three keys true in its own universe's ConfigService.
- **Spec pins** (the slice 5 lesson): scripts/CoachMask.spec.lua:209 asserts `days` is the last Feature, and
  scripts/OnboardGuard.spec.lua:235 asserts `order3 == #Features-5`. Slice 7 moves both by 2; slice 10 moves them by 1
  more.
- **What a spent switch keeps.** The record (`invite.by`) is data and is never removed by a switch. Banked Friend Eggs
  stay spendable with `invitereward` off, as the `days` bank does (HatchProgress.lua:1651).

## Slice 7

### 7.1 Shared: `src/shared/Invite.lua` (new, pure)

- `Invite.MessageIds = {[Places.Beta]=nil, [Places.Live]=nil}` (src/shared/Places.lua:9-10). These are the Creator Hub
  notification-string asset ids, one per universe. They are not secrets. `nil` leaves `InviteMessageId` unset, so
  Roblox's default text is used.
- `Invite.launchData(where)` returns `HttpService:JSONEncode({k="inv",w=where})` (well under 200 chars). It carries **no
  user id.** LaunchData can be forged, so it is an analytics label only.
- `Invite.parseLaunch(s)`: a whitelist decode (`w` in `pal|park|menu`), anything else returns nil.
- `Invite.refOf(joinData, selfId)` returns `inviterId` or nil plus a reason. The inviter must be a positive integer below
  2^53, not equal to `selfId`; 0 or missing gives nil. Reasons: `none`, `self`, `bad`.
- Field enums for `Invite` (7.6).

### 7.2 The prompt (client): `src/client/InviteClient.lua` (new)

- `InviteClient:available()` caches `pcall(SocialService.CanSendGameInviteAsync, SocialService, LocalPlayer)` for 60 s.
  False or an error hides every invite button and offer.
- `InviteClient:prompt(where)`: builds `Instance.new("ExperienceInviteOptions")` with `PromptMessage` (UICopy
  `invite.prompt`), `LaunchData = Invite.launchData(where)`, and `InviteMessageId` when set. Then
  `pcall(SocialService.PromptGameInvite, SocialService, LocalPlayer, options)`. It reports `shown`.
- `SocialService.GameInvitePromptClosed(player, recipientIds)`: the client reports `sent` with `#recipientIds`, or `closed`
  when the list is empty. Ids are never sent to the server. **Verify on the beta** that the list fills: older DevForum
  threads say it did not. If it is always empty, `sent` reads as `closed` and the metric is only `shown`.
- **The three offers** (SOCIAL-DESIGN 2; placement and copy are Fable's):
  1. **After a pal's arrival hatch** (the day-two nest pal, or a 7th-stamp Bunny). Hook: `Cards:startArrivalHatch`'s
     `done` (src/client/CoachCards.lua:521-530), after `mark("petArrived")`, calls a new `options.afterArrival(petId)`.
     init wires that to `InviteClient:offer("pal")`. The offer is a small card, "Show a friend your new pal?" with
     [Invite] [Not now], **once per save**: TeachMarks `inviteAsked=26` (src/shared/TeachMarks.lua:19-46, the next free
     bit), added to `Teach.AfterDone` (:49) because it comes after graduation. It is marked on show, as FavPrompt does
     with `favAsked` (src/client/FavPrompt.lua:10).
  2. **The Pet Park when alone**: the park chip (ParkClient.lua:251-253, `ownerInside`) with no other player inside
     shows "Play dates need two pals. Invite a friend?" **Once a session.**
  3. **A permanent button**, never pushed: Fable picks the Pocket menu (src/client/PocketMenu.lua:14-17 items) or the
     CompanionsHub header. The Pals app (slice 12) takes it over later.
- The client reads `Onboard_invite` only to show or hide these. Nothing here is a server fact.
- **Register limit:** init.client.lua is at 200 local registers. The init edits are only table fields on `clientUI`
  (`clientUI.invite = clientUI.invite or require(script.InviteClient).new(...)`) inside existing `do` blocks, plus the
  `afterArrival` option on the CoachCards constructor. Run `build/luau-cli/luau-compile.exe --binary
  src/client/init.client.lua` after every init edit.

### 7.3 The join read and the record (server)

**New `src/server/InviteState.lua`** (pure, specs). It owns one top-level save field, `invite`, which is **NOT part of
`HatchProgress.valid`**: there is no validator, no acquire sanitize and no SliceH list edit (slice 6's architect rule 1).

```
invite = {v=1, by=<inviterId>, at=<unix s>, day="<game day>", f=<0|1: friends at join>}      -- slice 7
         + slice 10: paid=<bits me=1, sent=2, dlv=4>, eggs=<0..9>, got={<inviteeId>, ...}, gotDay="<game day>"
```

- `InviteState.read(state)` is total and **fails closed**:
  - A bad `by` or `at` means no invite: nothing is paid on either side.
  - A bad `paid` means every bit is set: nothing is ever paid twice or sent twice.
  - A bad `eggs` reads 0.
  - A bad `got` reads as full: no more inviter rewards.
  - Unknown keys are a newer build's data and are kept on write.
- `InviteState.record(state, c)` refuses `AlreadyRecorded` when `by` is present. `by` never changes once written.

**New `src/server/InviteHost.lua`.** It mounts in a `do` block beside DaysHost (init.server.lua:3593-3600) and follows
DaysHost's loop rules: 3 s quiet, never busy, pending or mid-round, retried on Busy/Pending/RevisionChanged, protected
connection, MaxErrors.
- **Join read.** For each new board, read `player:GetJoinData()` once, then poll up to 10 times at 1 s while the
  referral is 0 and LaunchData is empty. The invite-prompts guide says launch data "can take a few seconds"; we assume the
  referral can lag the same way. `Invite.refOf` gives the inviter.
- Log `Invite` `joined` with field 2 = `new` (`profile.newSave`, PlayerProgress.lua:157), `returning` or `self`, and
  field 3 = `here`/`away` (inviter in this server).
- **Record:** only when `board.profile.newSave == true`, the switch is on, and the save has no `invite`.
  1. One `IsFriendsWithAsync(inviterId)` call, pcall'd, frozen into the candidate as `f`. A failed call gives `f=0`.
  2. `Hatching.inviteRecord(handle, by, f)`, a new `transact` with signature `invite:<by>` and day and time frozen in the
     candidate, in the shape of `nestTuck` (HatchProgress.lua:2470-2480).
  3. The join reference is kept on the board until the write lands. A player who leaves first loses it: Roblox sends the
     referral only with that join. This is accepted and visible as `joined` without `recorded`.
- **Landing** (S2: "land beside them"):
  - **A new save is never moved.** Its course (stork, lead, nest) is spatial, and moving the character would break it.
    The invitee gets a toast, "{name} invited you! They're in the garden.", and after graduation a one-time "Find them"
    LeadTrail (Fable).
  - **A returning save** that joins while the inviter is in this server, in Room mode and not in the Park, Dash or a
    deck round, is pivoted beside the inviter's character once, within 15 s of the first spawn. This uses the safe-spot
    rules of the Lounge spawn path (init.server.lua:1575-1586); "beside" uses the same ground probe.
  - **The inviter** (same server only) gets a toast, "{name} joined from your invite!", through a board attribute
    `InviteJoined` (the invitee's display name).
  - Pets running to each other and waving is **cut**: PetHello is viewer-to-pet (src/server/PetHello.lua:1-12), not
    pet-to-pet.
- **Public:** `public.invite = {by=<inviter display name or nil>}` while `invite` is on. Slice 10 adds eggs. The
  `names` helper is the dailyBoard's `UserService:GetUserInfosByUserIdsAsync` (init.server.lua:68-73).
- **Beta commands** (`/days` family, init.server.lua:1440-1450; refused on live by `TestUnlock.placeAllowed`):
  `/invite from <userId>` runs the join path as if the join carried that referral, and skips the newSave gate only after
  a `/freshsave`. `/invite clear` drops `invite`.

### 7.4 "Beat Sam" (client, `dailybeat`)

- New pure `src/client/DailyBeat.lua`. `DailyBeat.line(list, myId, myBest)` takes the DailyFriends list `{n, s, u}`
  (published at init.server.lua:2254-2256). It returns the friend with the lowest score above mine. If I have no score
  today, it returns the top friend. With no friend score it returns nil, so no line shows.
- DifficultyPicker's Daily row (`Picker:buildDaily`, src/client/DifficultyPicker.lua:212-218): when the row shows and
  the attribute is on, it fires the existing `dailyFriends` action once per open. The server already throttles that to
  60 s a player and 4 fetches server-wide (init.server.lua:2224-2234). The row then reads the attribute the way
  DailyBoardView does (DailyBoardView.lua:139-140) and shows `daily.beat` "Beat {name}: {score}".
- The weekly Daily egg's pips already sit under the Daily button (:124-129), so Fable places the line.
- No new event name. `DeckRoundStart` field 3 (DeckEvents.lua:40-41, `guided`/`chosen`) gains `beat` for a Daily round
  started while the line showed. Dashboards that sum `chosen` must add it.

### 7.5 The `invite` client action (analytics only)

A new branch in the request handler beside `onboardEvent` (init.server.lua:2009): `invite` with `{stage, where, n}`.
- `stage` is one of `shown|sent|closed`, `where` one of `pal|park|menu`, and `n` is an integer from 0 to 20.
- The server checks the types against the whitelist, caps each stage at 6 a session, and logs `Invite`.
- Nothing is granted or saved. A forged `sent` earns nothing.
- The `inviteAsked` latch rides the existing teach-latch action (FavPrompt's path).

### 7.6 Analytics (Cap 70, scripts/EventNames.spec.lua:13; **59 today**, run 2026-12-13)

| Name | Slice | New? | Value / fields |
|---|---|---|---|
| `Invite` | 7 | **new (60)** | value: recipients for `sent`, else 1. f1 stage: `shown` / `sent` / `closed` / `joined` / `recorded`. f2: where (`pal`/`park`/`menu`) for the client stages; `new`/`returning`/`self` for `joined`. f3: `here`/`away` for `joined`; `friends`/`notFriends` for `recorded`; the LaunchData `w` label when present |
| `FriendEgg` | 10 | **new (61)** | value 1. f1 side: `invitee` / `inviter`. f2 outcome: `credited` / `sent` / `claimed` / `opened` / `waitDaily` / `capped` / `notFriends` / `young` / `full`. f3: `same`/`other` server for `claimed`, the game days since the record for `sent` |
| `DeckRoundStart` | 7 | existing | f3 gains `beat` |

Both new names are literal at their send sites (`Economy.event(player,"Invite",...)`), so the scanner counts them
(run_dash_server_specs.py:565-595). Total 61 of 70.

## Slice 10

### 10.1 The Friend Egg

- **It is a free Outfit Egg pull from the rack**, not a new egg type. SOCIAL-DESIGN: "a free Outfit Egg with its odds
  shown". The Outfit Egg (RackState.lua:82) already has a tile, odds, the crank (memory: all eggs crank, every egg has a
  Hatch eggs tile) and the PaidRandomPolicy fixed mode for restricted players.
- **New rack bank `friend`**, the `days` bank's twin:
  - RackState.apply (RackState.lua:213-248) allows `bank="friend"` for `outfit` only. The spend is
    `InviteState.spend(state)` in the same write, and `last.src="friend"`.
  - `Hatching.rackEgg` (HatchProgress.lua:1634-1636, :1651) adds the friend bank; the bank is bound in the digest.
  - The init request (init.server.lua:2725-2727) passes the bank. The log (:2761-2763) sends `FriendEgg` `opened`, not
    `DailyEggHatched`.
  - The client: `Rack.freeBank` (src/client/RackShop.lua:185-188) returns `friend`, then the FREE sticker plus a FRIEND
    ribbon (:386-391, :414, :482).
  - Every refusal before the spend (ClosetFull, PoolChanged, policy) spends nothing, so the egg stays banked.
- `public.invite` adds `eggs` (banked Friend Eggs) and `from` (the display name on the latest credit, for the toast),
  beside `public.days` (HatchProgress.lua:683-688).

### 10.2 The invitee's own egg ("at Tutorial complete")

InviteHost writes `Hatching.inviteCredit(handle)` when all of these hold:
- `invite.by` is present and `paid.me` is clear;
- the save has graduated: `TeachMarks.graduated(state.teachMask)` (src/shared/TeachMarks.lua:304), the deck tour's end;
- the pair are friends now, or `f==1` at join.

The write sets `paid.me` and adds 1 to `eggs` (a full bank of 9 leaves it owed). It logs `FriendEgg` invitee
`credited`. **No account-age gate on the invitee's own egg**: an alt only rewards itself, and a kid who has just made a
Roblox account to join a friend should get it. This changes SCOPE S2's gate list and needs the architect's OK.

### 10.3 The inviter's egg ("when the friend returns on day 2")

On the invitee's server, InviteHost checks when all of these hold:
- `paid.sent` is clear;
- `days.n >= 2` (DaysState.read, src/server/DaysState.lua:50);
- `now - invite.at >= 16 h`. Two game days alone can be two minutes apart across 05:00 UTC.
- `player.AccountAge >= 7`. A younger account keeps the send owed and checks again each session, so a real new kid pays
  their inviter once their account is a week old.
- `IsFriendsWithAsync(by)` is true now. If false or an error, the send stays owed.

SCOPE S2 also asked that "their second pal has hatched". **The plan drops that condition** (Spencer to confirm). The
16 h floor already does the anti-alt work, and a friend who never tucks the egg would otherwise never pay their inviter.

Then, in the architect's order (op marked in the invitee's save first):
1. `Hatching.inviteMark(handle, "sent")` sets `paid.sent`. It is frozen at the decision.
2. `Mailbox.append(by, {op="inv:"..inviteeId, k="inv", from=inviteeId, at=now})`.
3. On success, `Hatching.inviteMark(handle, "dlv")`, then the nudge (10.5).

If step 2 fails or the mailbox is full, `sent` without `dlv` retries the append on every later session. The append is
idempotent by `op`. Logs `FriendEgg` inviter `sent`.

### 10.4 The Mailbox DataStore (new `src/server/Mailbox.lua`)

- **Store:** standard DataStore `Mailbox_v1`. The beta universe has its own stores automatically. Key `u_<userId>`: the
  user id is in the key for automated RTBF (Roblox best practice). The UpdateAsync transform returns
  `(value, {userId})` so the key carries its user id.
- **Value:** `{v=1, items={{op, k, from, at}, ...}}`, at most **10 items**. Ops are at most 24 chars (`inv:<id>`); a
  value is far under every size limit.
- **`append(userId, item)`:** one UpdateAsync.
  - If an item with the same `op` is present, it returns `AlreadyThere` and writes nothing new (idempotent).
  - If 10 items are present, it returns `Full` and the transform aborts with nil, so nothing is written. **A full mailbox
    never drops a reward**: the writer keeps it owed.
  - Malformed stored data is never overwritten. It returns `Broken` and logs.
- **`remove(userId, ops)`:** one UpdateAsync that keeps every item whose op is not in `ops`. Removal is by op, so
  concurrent appends and removals cannot lose an item.
- **`get(userId)`:** GetAsync, and only when `GetRequestBudgetForRequestType(GetAsync)` is at least a 20-request reserve
  for save loads (the pattern at init.server.lua:67 and ProgressStore.lua:44). Otherwise it defers 30 s.
- **Studio:** an in-memory store, as dailyBoard does (init.server.lua:64-65). Every call is pcall'd. Budgets (Roblox
  limits page, 2026-12-13): writes 60 + 40 × players a minute a server, UpdateAsync counts against both reads and
  writes, and 4 MB a minute a key. Our load is one read per join plus a few writes per invite.

### 10.5 The claim (inviter) and the nudge (new `src/server/MailHost.lua`)

- **When:** once per session after the save is Ready and quiet (10 s after join); on a nudge for a player in this server
  (debounced 5 s); and never more than once a minute.
- **Claim:**
  1. `Mailbox.get`. Empty means done.
  2. For each `inv:` item, one `IsFriendsWithAsync(from)` (pcall'd, cached per pair for the session) is frozen into the
     candidate.
  3. One save write, `Hatching.mailClaim(handle, ops, friends, day)`. Per op, inside the write:

  | Case | Result |
  |---|---|
  | op in the `mail` ring, or `from` in `invite.got` | `dup`: remove |
  | `#got >= 3` | `capped`: ring, remove |
  | `gotDay == today` | `waitDaily`: leave it; it pays on a later day |
  | not friends, op younger than 7 days | wait |
  | not friends, op 7 days or older | `notFriends`: ring, remove |
  | `eggs == 9` | `full`: wait |
  | otherwise | `eggs += 1`, append `from` to `got`, `gotDay = today`, ring the op: `claimed` |

  4. After the write commits, `Mailbox.remove(userId, <ringed ops>)`. If that fails, the next claim sees them as `dup`
     and removes them.
- **Ring:** a new top-level field `mail = {v=1, ops={...}}`, the last **20** applied ops (the architect's row), outside
  `valid`. A malformed ring is reset to empty inside the claim write. That is safe for invites, because `invite.got` is
  the permanent receipt for `inv:` ops (at most 3 ids, stored limit 16). Treats (slice 11) will add their own permanent
  per-day receipt before sharing the ring.
- **Nudge:** MessagingService topic `mb`, payload the inviter's userId as a string.
  - The invitee's server publishes after a successful append, pcall'd.
  - Every server subscribes once at mount.
  - A message for a player in this server schedules a claim.
  - Delivery is best effort. The join claim is the guarantee.
  - Limits from the engine docs as last read, **re-check at build** (the page did not render today): 1 kB messages; sends
    of about 600 + 240 × players a minute a server; subscriptions of about 20 + 8 × players a server. We send at most
    one per invite.
- **Toasts:** inviter "{name} came back! A Friend Egg is waiting at the egg machine."; invitee "{name} invited you: a
  Friend Egg is waiting!". These are client-only from `public.invite` changes (Fable copy).

## Save fields

All outside `HatchProgress.valid`, total fail-closed reads, unknown keys kept. Bump `Hatching.Build`
(HatchProgress.lua:132).

| Field | Slice | Read (fails closed) | Older build (live v1211) |
|---|---|---|---|
| `invite.by/at/day/f` | 7 | a bad `by`/`at` means no invite (nothing paid either side) | ignores the unknown key, keeps it on write |
| `invite.paid/eggs/got/gotDay` | 10 | a bad `paid` means all bits set; bad `eggs` reads 0; bad `got` reads full | same |
| `mail.ops` | 10 | malformed resets to empty in the claim write (`got` still guards invites) | same |
| `rack.last.src = "friend"` | 10 | RackState keeps unknown keys (RackState.lua:10) | kept |
| TeachMarks `inviteAsked = 26` | 7 | a latch bit; older builds ignore unknown bits | kept |
| Mailbox `u_<id>` | 10 | `Broken` is never overwritten | not read |

## Abuse cases

| Case | Handling |
|---|---|
| Alt accounts | The invitee's account must be 7+ days old at send, the pair must be friends at claim, the friend needs 2 game days and 16 h, and the inviter earns at most 3 ever and 1 a day. The prize is one cosmetic Outfit Egg pull, no Stars and nothing tradeable. Worst case: 3 eggs per inviter, after a week-old alt plays two days. |
| Account age | `Player.AccountAge` (days, server only) is checked on the invitee's server at send. Under 7 keeps the send owed, not refused. |
| Self-invite | `refOf` refuses `ReferredByPlayerId == UserId`, logged as `self`. |
| Replayed join data (links never expire) | The record is made only on a new save's first session, and `by` is immutable. A later referral join logs `returning` and nothing else. |
| Forged LaunchData | Never read for identity, only as a whitelisted analytics label. |
| Inviter offline | The Mailbox; claimed at the next join. |
| Cross-server | The Mailbox, plus the nudge (best effort). |
| Cap and daily limit | Checked inside the inviter's save write. An op over the day's limit waits in the mailbox; one over the cap is removed and logged as `capped`. |
| Invitee already had a save | No record and no reward on either side; logged as `returning`. |
| Unfriended after joining, or a friends-API false negative | The op waits up to 7 days at claim, then is refused as `notFriends`. The invitee's send waits too. |
| Mailbox full | The writer refuses. `sent` without `dlv` retries every session; never dropped. |
| Duplicate append, a replayed claim, or a crash between the save write and the removal | The op id is fixed. The mailbox dedupes by op, and the inviter's ring plus the permanent `got` make a replay a no-op. |
| Two servers claiming (fast rejoin) | Only the server holding the save lease can write (fenced `transact`, HatchProgress.lua:887-891). Removal is by op, so concurrent removals are harmless. |
| Client spams the prompt or fakes "sent" | Roblox's own UI. Our offers are once a save or once a session. `invite` analytics are capped at 6 a stage a session, and nothing pays on `sent`. |
| Many invitees for one inviter | 1 a day, then 3 ever. Extra ops are refused as `capped`. |
| Restricted players | The free Outfit pull uses the fixed mode, as every free pull does. |
| The invitee's data under RTBF | Mailbox keys carry user ids. `invite.got` holds at most 3 friend ids in the inviter's save, and `from` is removed at claim. Noted for review. |

## Not in these slices

- PalCard writing (slice 12).
- The Pals app and its Invite button (slice 12).
- Pets running to each other or waving at the landing.
- Moving a new save's character.
- Any experience notification or ping, including "your friend came back" (R7/slice 8 owns the sender, and under-13s get
  none).
- Treats (slice 11), which will share the Mailbox and the ring.
- Visiting pals.
- The Together bonus.
- Any Stars reward for invites.
- Rewarding sends, shares or posts.
- A new egg type or species (Spencer: "pass on new pets").
- Store listing changes: they come at the live-ship audit as always, and the banner is Spencer's to post.

## Test plan

**Offline** (`PYTHONIOENCODING=utf-8 python scripts/run_dash_server_specs.py`):

New `scripts/Invite7Server.spec.lua` (SPECS list, run_dash_server_specs.py:29):
- `refOf` cases: 0, nil, self, negative, fractional, string, 2^53;
- `parseLaunch` whitelist and the 200-char limit;
- the record: new save only, already recorded, immutable `by`, `f` frozen;
- read totality: fuzzed `invite` tables never pay and never throw;
- the `invite` action whitelist and session caps;
- `Invite` fields.

New `scripts/Invite7.spec.lua` (CLIENT list):
- the offer rules: once per save via `inviteAsked`, hidden when CanSend is false, the park offer once a session;
- `DailyBeat.line`: no friends, I have no score, ties, I am top.

New `scripts/Invite10Server.spec.lua`:
- the Mailbox (in-memory): append dedupe, `Full`, `Broken` never overwritten, remove by op under a concurrent append;
- the claim table, every row: cap 3, `waitDaily`, notFriends younger and older than 7 days, `full`, dup via the ring and
  via `got`, malformed ring reset;
- the invitee: credit once, the send gate (days, 16 h, age 7, friends), the `dlv` retry, mark-before-append;
- the rack `friend` bank: spend, a refusal keeps the egg, the digest binds the bank;
- **cross-version against live `ed2c349d`** (the runner's LIVE default, run_dash_server_specs.py:25): a record with
  `invite`, `mail` and `rack.last.src="friend"` is Ready on the live tree and survives a live write.

Update existing specs:
- EventNames (61 ≤ 70);
- CoachMask.spec:209 and OnboardGuard.spec:235 (the Features tail);
- TeachMarks bit 26;
- SliceH stays unchanged (no validator).

Also run `luau-compile --binary src/client/init.client.lua`.

**Studio** (Rojo on 34873). Studio cannot send or receive real invites, and GetJoinData is empty there. Use the beta
commands: `/freshsave`, then `/invite from <id>`, which records, publishes and toasts. Then check:
- the three offers and their once rules;
- the arrival-hatch hook;
- the Beat line with the friends board;
- slice 10's `/days 1` with `/invite age` (a new beta command: moves `invite.at` back 16 h), credit and send to the
  in-memory mailbox, `/mail claim`, the FREE + FRIEND tile, the pull and crank, and `FriendEgg opened`;
- a console that stays clean.

**Beta with two real Roblox accounts** (only these prove the Roblox side):
- **A** = Spencer.
- **B** = a Roblox friend of A, account 7+ days old, never played Pocket Pals Beta, **with play access to the private
  beta**.

1. A sends from each offer and B gets the invite. The custom line shows once the beta's InviteMessageId is set.
2. B joins from it: `ReferredByPlayerId == A` on the server (log it), `Invite joined new`, a recorded save, and B
   lands in A's server (Roblox normally routes an invite to the sender's server; confirm). Both toasts show.
3. `GameInvitePromptClosed` fills `recipientIds` (or not: record which).
4. A rejoin by B through the same link: `returning` and no second record.
5. Slice 10: B finishes the course and gets B's Friend Egg. On B's day 2 (real, or `/days` + `/invite age` on B, which
   needs B to be an owner on the beta, else a real day), A gets the egg **in another server** within seconds (the
   nudge) and again with A offline (claimed at A's next join).
6. A third invitee on the same day waits (`waitDaily`).

Then a Fable render review of the offers, the toasts, the FRIEND tile and the Beat line; a code review per slice;
translations (export + sync the `invite.*`, `daily.beat`, `friendEgg.*` strings); a PLAY-BUILD entry; and V3-TEST-PASS
rows.

## Risks

- **`ReferredByPlayerId` is documented only in the referral guide.** Mitigation: log it raw on the beta, take it only
  through `refOf`, and never fall back to LaunchData.
- **`GameInvitePromptClosed` may not report recipients.** Mitigation: `shown` is the dependable number, and Creator
  Hub's Friends source counts joins.
- **`IsFriendsWithAsync` false negatives.** Mitigation: wait, never refuse at once; the 7-day window.
- **MessagingService is best effort.** Mitigation: the join claim.
- **The most-touched client code** (CoachCards, the Park chip, the Daily row) **and the register limit.** Mitigation:
  modules only, a compile check after every init edit, and a Fable render review.
- **The private beta** may block account B. Spencer grants access before the test.
- **Translations:** `PromptMessage` is our UICopy (translated). Whether Creator Hub notification strings are
  auto-translated is unknown; check in Creator Hub.
- **The banner must match the build.** Mitigation: turn `invitereward` on live the same day as the banner, and turn
  both off together if anything changes.
- **Volume:** the numbers are tiny, so read them over weeks, not days.

## Fable items needed

1. **Offer placement and copy:**
   - the after-arrival card ("Show a friend your new pal?", [Invite] [Not now]);
   - the Park-alone line;
   - the permanent button's home (Pocket menu or the CompanionsHub header);
   - `PromptMessage`, the sender-side line in Roblox's picker (it must be short: overflowing text is not shown);
   - "friend" vs Roblox's newer "connection" wording.
2. **Landing:** the invitee toast and the after-graduation "Find them" trail; the inviter toast. Should a returning
   invitee be moved beside the inviter at all?
3. **The Friend Egg's look:** the rack's own Outfit Egg shell with a FRIEND ribbon and the existing FREE sticker. No new
   egg model; the odds stay the Outfit Egg's. Toast copy for both sides. The reveal is the normal Outfit Egg crank.
4. **Banner:** the Referral Rewards icon (a Friend Egg render) and its name and description. Draft: "Invite a friend.
   They get a Friend Egg when they finish the tutorial; you get one when they come back another day. Up to 3." It must
   describe the build exactly.
5. **"Beat Sam":** the line's place beside the weekly Daily egg pips, at phone size.

## What Spencer must do

1. **OK the invite line** (it is public text): "{displayName} wants you to meet their pal in {experienceName}!"
2. **Create the notification string in Creator Hub, once per universe** (live 10774758591 and beta 10777916361). The
   path is Creator Hub > the experience > Engagement > Notifications > Create a Notification String; the text must
   contain `{experienceName}`. Then use Actions ⋯ > Copy Asset ID and send us the two ids (they go into
   `Invite.MessageIds`).
3. Slice 10: **OK, then publish, the Referral Rewards banner.** The path is Engagement > Referral Rewards > Add Reward
   Details: icon, name, start date the live day, description, reward limit 3. Do it the day `invitereward` goes live.
4. Confirm the gate changes: the inviter is paid on day 2 + 16 h + the friend's account a week old, **without** "their
   second pal has hatched"; the invitee's own egg has no account-age gate.
5. Provide **account B** for the two-account test, with access to the private beta.
6. Confirm that slice 7 may go live before slice 10 (the prompt with no reward).

## Open questions for the architect review

- Accept deferring PalCard to slice 12?
- Accept moving the account-age gate to the inviter's send only?
- The ring at 20, with `invite.got` as the permanent receipt for invites?
- One `invite` switch for the prompt and the record, or keep recording on with the build (Roblox's own menu invites set
  `ReferredByPlayerId` too, so recording while the prompt is off still catches some)?

## Fable calls (2026-12-13)

Fable, creative lead. Answers to "Fable items needed" 1-5, plus the Creator Hub text. Copy is paste-ready for UICopy;
keys are suggestions. Rules that hold for every line below: the word is **"friend"** (kids say friend; Roblox's own
picker can say "connection", ours never does); "Not now" is always the same size as "Invite"; nothing asks anyone to
post, share a link or leave the game; no offer is ever a blocker, a timer or a red dot.

### 1. The offers: where, when, words

| # | Where (`w`) | When | Copy | Rules |
|---|---|---|---|---|
| 1 | After a pal's arrival hatch (`pal`) | **After** the reveal card is closed and the new pal has walked out, about 2 s later. Never over the reveal. | `invite.pal.title` "Show a friend your new pal?" · buttons `invite.go` "Invite" / `invite.later` "Not now" | Once per save (plan's `inviteAsked`). A small card at the bottom, not a modal: the garden stays playable, and it closes itself after 12 s (counts as "Not now"). If `available()` is false, do **not** show and do **not** mark the bit, so a later arrival can ask. |
| 2 | Pet Park, alone (`park`) | Owner inside with no other player for 20 s. | `invite.park` "It's quiet today. Invite a friend to play?" with one small "Invite" on the park chip | Once a session. No "Not now" needed: the line leaves with the chip or after 10 s. **Changed from "Play dates need two pals"**: "need" reads as a locked feature, and the Park works alone. |
| 3 | Permanent button (`menu`) | Always there, never pushed. | `invite.button` "Invite a friend" | **Home: the CompanionsHub header**, a small secondary button, right side. **Not the Pocket menu**: that is the in-round pause menu (Resume / Restart / Quit), the wrong moment and it would sit beside "Quit". The Pals app takes the button over in slice 12. |
| 4 | **New, optional:** the Daily friends board's empty state (`daily`) | Only when the board has no friend score to show. | `invite.daily` "No friend scores yet. Invite a friend?" (the last three words are the tap target) | Passive text, no popup, no once-rule needed. It is the natural partner of "Beat Sam": the kid who has no Sam is told how to get one. Needs `daily` added to the `w` whitelist (7.1, 7.5). Opus may drop it if the board has no room at phone size; 1-3 stand without it. |

- **`PromptMessage`** (sender side, in Roblox's picker): `invite.prompt` **"Pick a friend to meet your pal!"** (30
  characters; check it is not cut at phone size on the beta).
- **Slice 7 (no reward yet): no copy anywhere mentions an egg.** The plan's "pleasant surprise" stands.
- **Slice 10, only while `invitereward` is on and the inviter has fewer than 3 in `got`:** offers 1 and 3 gain one
  sub-line, `invite.eggLine` **"They get a Friend Egg. You get one when they come back another day."** Hide it at the
  cap (never promise what the build will not pay). Offer 2 and 4 stay one line.
- Not chosen: the Bonus Egg nap screen, the Daily result card, any loss screen and the first session. A kid who has not
  met their own pal has nothing to show; an ask after a miss feels like a penalty.

### 2. Landing

- **Do not move anyone. One behaviour for new and returning saves:** a toast, plus the "Find them" trail. Dropping the
  returning-save pivot is my call: a character that jumps without being asked reads as a glitch to a kid, it can land
  mid-action for the inviter, and it deletes the riskiest server code in 7.3. Returning invite joins log `returning`
  as planned.
- **Invitee toast, inviter in this server:** `invite.land.here` **"{name} invited you! They're here in the garden."**
- **Invitee toast, inviter elsewhere:** `invite.land.away` **"{name} invited you. Welcome!"** (never say "they're in
  the garden" when they are not).
- **"Find them":** a chip `invite.find` **"Find {name}"** shown once, after graduation for a new save or 5 s after spawn
  for a returning one, only while the inviter is in this server. Tapping it starts the existing LeadTrail to the
  inviter's character; the trail ends within 6 studs or after 30 s, and stops if the inviter enters the Park, Dash or a
  deck round. Not tapped in 15 s: it goes away for good. No arrow on the screen edge, no repeat.
- **Inviter toast (same server):** `invite.land.joined` **"{name} is here! They came from your invite."**
- Toasts use the normal toast style and length, no sound beyond the standard toast tick, one each, never stacked on a
  hatch reveal (queue behind it).

### 3. The Friend Egg

- **Confirmed: the Outfit Egg's own shell, the existing FREE sticker, and a FRIEND ribbon.** No new model, no new
  texture, no generated art. The ribbon is the same ribbon/sticker component the free banks already use, text
  `friendEgg.ribbon` **"FRIEND"**, in the warm coral already in the UI palette so it does not read as the green FREE
  sticker twice. FREE top-left, FRIEND across the lower third; the egg stays fully visible between them.
- The tile keeps the name **"Outfit Egg"** and its odds button exactly as today (the odds are the Outfit Egg's; the
  ribbon is the only thing that says where it came from). Sub-line `friendEgg.from` **"A Friend Egg from {name}!"**;
  with more than one banked, `friendEgg.more` **"{count} Friend Eggs waiting"**. Hatch button: the existing
  `shop.hatch` "Hatch free!".
- The reveal is the normal crank and emerge (all eggs crank). No special reveal, no confetti variant.
- **Toasts (slice 10):**
  - invitee, on credit: `friendEgg.toast.invitee` **"A Friend Egg from {name}! It's at the egg machine."**
  - inviter, on claim: `friendEgg.toast.inviter` **"{name} came back! Your Friend Egg is at the egg machine."**
  - `capped`, `waitDaily`, `notFriends`, `young`, `full`: **no toast, no text.** Nothing tells a kid a friend "did not
    count". A `waitDaily` egg simply arrives the next day with the inviter toast.
- The machine's existing "Gift waiting / At the egg machine" bubble may point at a banked Friend Egg; no new bubble.

### 4. "Beat Sam"

- **Place:** one line directly **under the weekly egg pips**, centred, the width of the Daily button, in the small
  secondary text style. It is a label, not a button, and it adds no row height when absent (the picker must not jump
  when it appears: reserve nothing, and fade it in only if the fetch answers within 2 s of open; after that, skip it
  for this open).
- **Copy:** `daily.beat` **"Beat {name}: {score}"**, score with thousands separators ("Beat Sam: 1,950"). Names longer
  than 12 characters are cut with "…" so the score is never pushed off a phone screen.
- **When I am already top of my friends:** show nothing in slice 7. (A "You're ahead of {name}!" line is tempting but
  needs a second function path; park it for the Pals app.)
- No colour change, no badge, no notification. The existing words hold: "Daily", never "challenge"; no "streak".
- The render review checks it at 600x360 with a 12-character name and a 5-digit score.

### 5. Creator Hub: the invite message (Spencer must OK before it is entered)

- **Keep Spencer's approved line, unchanged:**
  **"{displayName} wants you to meet their pal in {experienceName}!"**
  With "Hatch a Handheld Pal" it reads "Sam wants you to meet their pal in Hatch a Handheld Pal!" (about 55-70
  characters with a typical name).
- **Only if Creator Hub refuses it for length:** **"Meet {displayName}'s pal in {experienceName}!"** This fallback is a
  new public line and goes back to Spencer before use.
- Same text in both universes (live and beta). No reward is mentioned in the invite message, in slice 7 or 10: the
  message must stay true if `invitereward` is ever switched off.
- It reaches only people Roblox lets the sender invite. We send no experience notifications in these slices, so
  under-13s get nothing from us.

### 6. Creator Hub: the Referral Rewards banner (slice 10; Spencer posts it)

It must say what the build pays, including the limits. Paste-ready:

- **Name:** **Friend Egg**
- **Description (primary):** **"Invite a friend who is new to the game. They get a Friend Egg after the tutorial. You
  get one when they come back on another day. Up to 3 friends, one a day. A Friend Egg is a free Outfit Egg."**
- **Short version, if the field is small:** **"A new friend gets a Friend Egg after the tutorial. You get one when
  they come back another day. Up to 3."**
- **Reward limit field:** 3.
- **What the words must keep matching (check at the live ship, and change the banner the same day if any of these
  change):** new players only; a Roblox friend; invitee paid at graduation; inviter paid on a later day; cap 3, one a
  day; the prize is one Outfit Egg pull. The 16-hour floor and the 7-day account-age wait are covered by "on another
  day" only loosely: a brand-new account's inviter can wait up to a week. If Spencer wants the banner stricter, add
  **"It can take a few days to arrive."** I recommend adding it.
- **Icon art direction (Ad direction v4, existing assets only, no AI art):** a Studio render of the **Outfit Egg shell
  with the FRIEND ribbon**, centred and large, with **two pastel two-tone pals** leaning in from either side (two
  different species from the launch roster, one waving). Gradient-and-rays background in the ad set's warm
  yellow-to-coral. No text besides the ribbon, no Stars, no Robux symbol, no handheld (this is the one image where the
  egg leads). It must read at the smallest banner size: egg and ribbon first, pals second. Fable reviews the actual
  render before Spencer uploads it.
- The banner and `invitereward` go on and off together (plan, Risks).

### Strings for the translation export

`invite.pal.title`, `invite.go`, `invite.later`, `invite.park`, `invite.button`, `invite.daily`, `invite.prompt`,
`invite.eggLine`, `invite.land.here`, `invite.land.away`, `invite.land.joined`, `invite.find`, `daily.beat`,
`friendEgg.ribbon`, `friendEgg.from`, `friendEgg.more`, `friendEgg.toast.invitee`, `friendEgg.toast.inviter`.
"FRIEND" on the ribbon is translated like "FREE"; check the longest languages still fit the ribbon.

### Changes this makes to the plan above (for Opus and the architect)

1. Permanent button: CompanionsHub header, not the Pocket menu (7.2 offer 3).
2. No character move for returning saves; "Find them" for both (7.3 Landing). The pivot code and its safe-spot probe
   are cut.
3. Two invitee toasts (`here` / `away`) instead of one.
4. Park line reworded; shown after 20 s alone.
5. Optional fourth offer `daily` (whitelist change in 7.1 and 7.5).
6. Offer 1 does not mark `inviteAsked` when `available()` is false.
7. `invite.eggLine` exists only in slice 10, gated on `invitereward` and on `#got < 3`.
8. No toast for any refused or waiting Friend Egg outcome.

### For Spencer

- OK the invite line as-is (section 5).
- OK the banner name and description, and say yes or no to "It can take a few days to arrive." (section 6).

## Architect review (2026-12-13): slice 7 GO WITH CHANGES, slice 10 GO WITH CHANGES (this table wins over the plan and Fable's calls)

| # | Slice | Change |
|---|---|---|
| 7.1 | 7 | Gate TeachMarks AfterDone latches per id (init.server.lua:3063-3066): `inviteAsked` follows `invite`, not `gifthere`. |
| 7.2 | 7 | No Pocket menu option (PocketMenu is the in-round pause menu); the permanent button goes in the CompanionsHub header. |
| 7.3 | 7 | Split the switch: recording the referral (`invitedBy`) default ON with the build, so no Roblox-menu invite is lost; `invite` (prompt + toasts) default OFF on live until Spencer's line, on for the beta. |
| 7.4 | 7 | "New save" = `profile.newSave==true and not loadFailed` (PlayerProgress.lua:157), including the reload promotion (init.server.lua:4006), with `invite==nil` re-checked inside the write. |
| 7.5 | 7 | Cut the pivot beside the inviter (gardens are per-player slots): toast + one-time "Find {name}" trail for everyone. |
| 7.6 | 7 | Drop `public.invite`; both toasts from one-shot board attributes. |
| 7.7 | 7 | Beat Sam: the path is src/server/DeckEvents.lua:40-41; `beat` is client-only (no new field). |
| 10.1 | 10 | Cut the `mail` ring; `invite.got` is the receipt for `inv:` ops; replays decide the same way. |
| 10.2 | 10 | Invitee side: append first, then one `sent` mark; drop `dlv`. |
| 10.3 | 10 | Inviter's day-2 gate: `today > invite.day` plus 16 h since `invite.at`, not `days.n`. |
| 10.4 | 10 | A full bank (eggs==9) leaves `paid.me` clear. |
| 10.6 | 10 | Mailbox read per join only while `invitereward` is on; re-check MessagingService limits at build. |
| 10.7 | 10 | Live v1211 refuses `bank="friend"` as InvalidRack (nothing charged); still Migrate to latest update. |
| — | both | `IsFriendsWithAsync`; ReferredByPlayerId needs the two-account beta test (not in the engine reference). Slice 10 on only the day Spencer publishes the banner. |
