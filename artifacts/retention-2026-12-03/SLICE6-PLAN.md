# Slice 6: R8 night one hatches a pal + S1 Days together + the stamp-seven Paint Egg + the come-back card (plan)

Opus (Sol), 2026-12-13. Sources: SCOPE.md "Spencer's decisions", R8, S1, Part C row 6 and the architect review's R8 row;
SOCIAL-DESIGN.md section 1 (Days together, the milestone table); audit-2026-12-13/FABLE-AUDIT.md section 7 item 5 (the
come-back card). Spencer 2026-12-13: "Pass on new pets for now": the night-one pal is the existing Bunny (`blip`), no new
species, no Pal Egg. Server + client, two switches. Line anchors at ed2c349d (= HEAD d214ecc5 for src/ and scripts/).

## Goal

Give the one tomorrow hook a reason to come back for, and give day two a number and a gift.
- The first Bonus Egg (nest egg 1) holds the Bunny, shown as a "?" pal until it hatches.
- A Days together count goes up once a game day and never breaks. It pays eggs on days 3, 7 and 14, and a charm on day 30.
- Stamp seven pays a free Paint Egg. The Bunny has moved to the nest.
- One card at the natural end of the first session says a new pal is coming.

Measure: `Return` field 2 = `pal` (below) share of returns; D1 on the beta then live (audit target 2.6% to 5%); `DayCount`
day 2 / day 3 / day 7 shares; the V4 funnel unchanged (no step moves).

## The switches

Two new Onboard features, appended **last** to `Onboard.Features` (src/shared/Onboard.lua:76), Attributes (:77), Keys
(:80), `switches` (:158), parsed by `/onboard <name> on|off|clear` and `all` (OnboardConfig.parse needs nothing):

| Feature | Attribute / ConfigService key | Owns |
|---|---|---|
| `nestpal` (NestPal) | `Onboard_nestPal` / `onboard_nestpal` | nest egg 1 stores the pal at land; the stamp-seven Paint Egg; the come-back card |
| `days` (DaysTogether) | `Onboard_days` / `onboard_days` | the day tick write, milestone eggs, the day-30 charm rule, `public.days`, the chip and card |

**Live default: OFF in code** (`Onboard.Defaults` :127 gets `nestpal=false, days=false`, so a missing key resolves off).
The beta sets both keys true in its own universe's ConfigService. **The live ship flips both Defaults to true in the
live-ship commit** (the L1 rule: live behaviour lives in the repo) and uses Creator Hub "Migrate to latest update" (see
Risks: an older server pays a stored pal as 10 Stars). They ship together: Fable's build order ties Days together to the
day-two pal.
Both are server facts. The server is off until OnboardConfig's first load (Onboard.lua:158). The nest land is gated on
`nest`, which loads at the same moment, so no egg 1 lands before `nestpal` is known. The client never reads either
switch. It reads `public.nest.gift.kind == "pet"` and `public.days`.
**Spec pins to update** (slice 5 lesson): scripts/CoachMask.spec.lua:209 (asserts `handoff` is the last Feature) and
scripts/OnboardGuard.spec.lua:235 (`order3 == #Features-3`). Both move by 2.

## 1. Nest egg 1 holds the pal (server)

**Today.** `Nest.Gifts[1] = {kind="hat",stars=10,perPet=true}` (src/shared/Nest.lua:51). `NestState.pick` stores the hat
id (or a Stars number) at land (src/server/NestState.lua:72-85, called from `land` :172). `NestState.resolve` dispatches on
the **row** (`Nest.gift(entry.n)`, :90). This is the architect's R8 bug: a stored hat would be read through a pet row and
paid as Stars. `claim` pays at :221-236.

**Change (the architect's fix: dispatch on the stored value, before the row).**
- **Land.** `Host:tick` / `Host:check` (src/server/NestHost.lua:187, :234) capture `pal = Onboard.on("nestpal")` into the
  land queue item. `Hatching.nestLand` (src/server/HatchProgress.lua:2412) freezes it in the candidate and adds it to the
  digest. `NestState.land` (:165) stores `gift = "pet:blip"` when all of these hold:
  - `captured.pal`;
  - `entry.n == 0`;
  - `EarnedPets.enabled("blip")` (src/shared/EarnedPets.lua:21);
  - the save does not own the Bunny.

  Otherwise it calls today's `pick`. The pal id comes from a new `NestState.Pal = "blip"`. `Nest.Gifts` is **unchanged**,
  so egg 1's row stays the hat row and is the fallback.
- **Resolve** (:89) begins with: `if type(gift)=="string" and gift:sub(1,4)=="pet:"`. If the pet is known, enabled and
  not owned, the answer is `{kind="pet", item=petId, stars=row.stars}` (10). If not (adopted meanwhile, stamp-seven safety
  net, SecondPet off), it is **the hat row's own pick made now** (`State.pick(state,row,entry.pet)` resolved as today).
  Nobody loses the egg's value.
- **Claim** (:221-236): a `pet` gift ORs `Catalog.bit(petId)` into `inventoryMask` **inside the claim's own write**. It is
  not a second `grantEarnedPet` write; the ownership bit is the receipt, as in grantEarnedPet (HatchProgress.lua:1732-1752).
  The 10 Stars go into `nectar` as before. The receipt is `{kind="pet", item="blip", ...}`. `receiptOf` (:117-123) accepts
  kind `pet` when the item is a PetCatalog id. Next egg: `pet` = the claim's companion (:238), unchanged.
- **Public** (:265-273): a `pet` gift is sent as `{kind="pet", stars=10}` with **no item** until it hatches. The surprise is
  the point, and nothing depends on the client knowing.
- **Adopt guard**: `adoptApply` (HatchProgress.lua:1764) refuses `InNest` while the nest holds an unclaimed `pet:<id>` for
  that pet. This keeps a stale client from spending 400 Stars on a pal that is already on its way.
- **Analytics**: `Host:answer` (NestHost.lua:266-281) logs `PetEarned` with `{petId, "nest"}` for a `pet` receipt. This is
  the existing name (init.server.lua:1205, :2645). Field 2 is new: `stamp` / `adopt` / `nest`.
- `EarnedPets.Rules.blip = {stamps=7,stars=400}` (EarnedPets.lua:19) **stays**. The 7th-stamp grant loop
  (init.server.lua:1196-1235) is the safety net for saves whose egg 1 never held the pal. A save that owns the Bunny gets
  nothing from it, as today.

## 2. The pal's hatch and arrival (client)

**Today.** A claim plays the nest crack (`Client:claimed`, src/client/NestClient.lua:1484), then `Client:reward` (:1490)
opens NestReveal (GiftStage) at 0.6 s. The arrival hatch (PetArrivalHatch, src/client/PetArrivalHatch.lua:86) is started
by CoachCards when the Bunny is owned and coach bit `petArrived` is unsaved (`Cards.arrivalDue` CoachCards.lua:136-148,
branch :741-749). The host publishes the inventory right after `claimed` (NestHost.lua:279-280). **Both would play.**

**Change.**
- `NestClient.parse` / `GiftKinds` (:133-149) accept kind `pet` with no item.
- The label's `inside` (:202-210), the Peek disc (`Draw.silhouette(disc, "pet")`, :1353), the TomorrowStrip nest chip and
  the egg ticket show the "?" pal (Fable art). They never show a name.
- `Client:reward` with `receipt.kind=="pet"` calls a new dep `palHatch(petId, done)` instead of NestReveal. The nest crack
  plays first. `done` runs `revealClosed` (:1525), so the next egg lands after it, as GiftStage's close does now.
- init wires `palHatch` to a new `clientUI.coach:arrivalFrom(petId, done)` in CoachCards. It reuses `startArrivalHatch`
  (:517) with `{shell="nest"}` passed through `PetArrivalHatch:play`. Meet switches the companion (`sayHi`). The
  `petArrived` bit is saved either way, so CoachCards never plays a second arrival.
- **Suppression:** `Cards.arrivalDue` returns nil while `options.nestPalBusy()` is true, meaning NestClient has a `pet`
  claim in `hatching` or `revealing`. A player who leaves mid-reveal still has `petArrived` unsaved. Their next join plays
  the normal arrival hatch, so the pal is never missed.
- **CompanionsHub** adopt card (src/client/CompanionsHub.lua:156-184). While `public.nest.gift.kind=="pet"`, the Bunny's
  card reads "Napping in your Bonus Egg" with the buy button off. Today's 7-stamp / 400-Star line returns if the egg holds
  no pal.
- **Register limit.** init.client.lua sits at the 200 local-register limit. All new logic goes in modules (NestClient,
  CoachCards, the new DaysClient and ComeBack below). The init edits add only table fields on `clientUI`, inside the
  existing `do` blocks at :3786-3793 and :5762-5782, and add no top-level locals. Run
  `build/luau-cli/luau-compile.exe --binary src/client/init.client.lua` after every init edit.

## 3. Days together (server)

**New `src/server/DaysState.lua`** (pure, specs). Save field on the hatching save:

```
days = {v=1, n=<days visited, 1..>, day="<game day string, DailyContracts.dayOf>", paid=<bitmask>,
        eggs={toy=<0..9>, paint=<0..9>, outfit=<0..9>}}
paid bits: toy3=1, paint7=2, outfit14=4   (day 30 is a charm RULE, no bit; day 2 is the pal: a label, no grant)
```

- **Tick** `DaysState.tick(state, {day, stamps, pal})`:
  - It refuses `AlreadyToday` (no write) when `day <= days.day`. The count never moves backwards, and a stored day more
    than one day ahead was already repaired at load.
  - Otherwise `n += 1`, `day = today`.
  - Each milestone `n >= 3 / 7 / 14` whose bit is clear sets its bit and adds 1 to `eggs[kind]` (capped at 9; a full
    bank leaves the bit clear, so the egg is owed, never lost).
  - **First tick of an existing save** (no `days`): `n = max(1, stamps)`, and every milestone at or below n is closed
    **without paying**. A veteran's first join never brings three eggs at once. The day-30 charm still follows its rule.
- **The write**: `Hatching.daysTick(handle)` is one `transact` with signature `days:<day>` and the switch and day frozen in
  the candidate, in the shape of `nestTuck`. **New `src/server/DaysHost.lua`** runs it once per board when the save is
  Ready and `Onboard.on("days")`. It runs again when `dayOf(now)` changes mid-session. Its loop follows `grantEarned`
  (init.server.lua:1196-1235): it waits for a 3 s quiet window, skips while busy or pending, and retries every 2 s.
  Success logs `DayCount` and publishes. This is +1 write per player per game day.
  Counting at join in `acquire` was rejected: slice H hardened that path, the config may not have loaded by then, and a
  session that crosses 05:00 UTC would never count.
- **Stamp seven**: the `daily` action (HatchProgress.lua:1316-1330) has `pal` frozen in its command candidate. When the
  claim makes `stamps == 7`, `pal` is on and bit `paint7` is clear, it sets the bit and adds 1 to `eggs.paint` in the same
  write. **Day 7 and stamp 7 are one Paint Egg, one bit, whichever comes first.** SOCIAL-DESIGN says "replaces the pet on
  stamp seven", and SCOPE S1 says "the same R8 change". `nestpal` owns the stamp trigger and `days` owns the day trigger.
- **Spending: a second free bank on the rack.** `RackState.apply` (src/server/RackState.lua:202-243) today takes
  `c.free` for `paint` only, from `deckDailyEggs` (:211-212, :219-231):
  - Add `c.bank = "daily" | "days"`, frozen in the candidate and in the digest (`:free:days`).
  - `days` allows `paint`, `toy` (daily Toy Egg) and `outfit`, and spends `DaysState.spend(state, egg)` in the same write.
  - `rack.last` keeps `free=true` and adds `src="days"`. Unknown keys in `last` are kept by older builds (RackState.lua:10).
  - `Hatching.rackEgg` (HatchProgress.lua:1609-1650): `request.free` with `request.bank=="days"` skips the paint-only and
    `DailyEgg.on()` checks and requires `Onboard.on("days")` or a banked egg.
  - Any refusal before the spend (RackDone, ClosetFull, PoolChanged, policy) spends nothing, so the egg stays banked.
- **The day-30 charm**: a new PetCharmCatalog shape with rule `days30` (kind `days`, need 30, read from `days.n`; the
  monotonic rule, src/shared/PetCharmCatalog.lua:11-26). It is held back (:36) until Fable's mesh ships. It joins
  `/unlockall` (memory "testing unlocks everything").
- **Public** (HatchProgress.public :639, beside the nest at :679), only while `Onboard.on("days")`:
  `public.days = {n, today = days.day == today, ticked = <this session's tick wrote>, next = {day, kind}, eggs = {...},
  stampEgg = <paint7 clear and nestpal on>}`.
  `stampEgg` lets the stamp chip show the Paint Egg instead of the Bunny (TomorrowChips.lua:56-61, `stampPet`
  UICopy.lua:559).
- **Return** (src/server/ReturnVisit.lua:30-48) gets a new field-2 value: `pal` when the ready egg holds the pal, else
  `egg` as today. No new name.

## 4. Days together (client)

New `src/client/DaysClient.lua`. It is snapshot-driven and reads `public.days` only; a missing key means nothing shows.
- **The chip**: a heart and "Day {n}", placed by Fable (see the Fable items).
- **The day's first tick** (`ticked`): once a session, the chip ticks up with the chime, the pet runs over (GardenCome's
  come-to-me, live), and today's stamp is one tap away (the stamp card).
- **The card** opens from the chip: this week's seven stamp pips (StampCardView), the next milestone, and one line.
- **Free eggs** banked in `days.eggs` show the rack's FREE sticker. EggHatchView :1524 / :1671 and `RackShop.dailyTile`
  (RackShop.lua:172) take the `days` bank beside the daily one, and the tap sends `free=true, bank="days"`.
- Pure rules (`DaysClient.chip`, `.cardModel`, `.celebrate(snapshot, session)`) are covered by specs.

## 5. The come-back card (Fable item 5)

There is **no reliable "about to leave" hook on Roblox.** `GuiService.MenuOpened` fires, but the Roblox menu covers the
game, so a card shown then is never seen. The card takes the existing session-end moments instead.

- **T1, the tuck.** With egg 1 holding the pal, the copy changes. NestClient `tuckedFirst` (NestClient.lua:1666,
  UICopy.lua:343) becomes the pal variant, and so do the order4 Bonus Egg card (Order4.lua:124-125, `onb4.card`
  UICopy.lua:508) and the nest's `how` line (UICopy.lua:337-338). This is copy only.
- **T2, the session end.** This is CoachCards' "tomorrow" slot (:756-766). With the nest on it shows nothing today
  (`v3Tomorrow` :564). It fires once a session, in a free settled garden, after a results screen or 240 s in
  (`Chips.railDue`, TomorrowChips.lua:144-147). Conditions: the nest egg holds the pal and is not ready.
  - A new pure `ComeBack.due(snapshot, session)` decides it, and `src/client/ComeBack.lua` builds the card.
  - Its time is the egg's real clock: `Nest.countdown` gives hours or minutes.
  - **Untucked** (`paused`): the card's line asks for the tuck and its button is "Show me" (the NestLead trail).
- **T3, the results screens.** The TomorrowStrip nest chip shows the "?" pal and its clock (art only).
- **Not on live in its current wording:** the house rule (UICopy.lua:400, :505-507) is **never "tomorrow"** for the nest,
  because the egg naps 8 h. Fable's line says "Come back tomorrow". Fable must re-word it (see the Fable items).
- `ComeBackShown` joins `Onboard.Events` and folds into the one `Onboard` event (no new name).

## Save fields and validators

| Field | Validator | At load | Older build (v1211) |
|---|---|---|---|
| `days` (new) | **`DaysState.valid`**: nil-valid. A table with `v` 1..255, `n` 1..1e6, a canonical `day`, `paid` 0..2^31, and `eggs` of known kinds 0..255. **Unknown keys and egg kinds are tolerated**: a newer build's record is never repaired (Build stamp, HatchProgress.lua:130) and must still pass. | **`DaysState.sanitize(state, today)`** in `acquire`, before `valid`, after the paintPots block (:515-519), `if not newer`, pcall'd. Subfield by subfield, failing closed: a bad `n` is recomputed from `stamps`, and a bad `paid` closes every milestone at or below `n` (never pays twice). A bad `eggs` entry becomes 0 (an unspent egg is lost; logged). A `day` more than 1 ahead of today becomes today. An error or a still-invalid result drops `days` to nil. Every repair calls `note("days")`, which feeds the `SaveLoad` event. | ignores the unknown top-level key and keeps it on write |
| Named validator | `{name="days", fn=DaysState.valid}` **appended last** to `Hatching.Validators` (:287-297). The SliceH equivalence spec on existing fixtures holds, because they carry no `days`. | | |
| `nest.gift = "pet:blip"`, `nest.receipt.kind = "pet"` | none: `nest` stays outside `valid` (NestState.lua:16-21, fails closed) | none | reads the gift as a malformed hat id and **pays 10 Stars, no pal**; reads the receipt as none (harmless) |
| `rack.last.src = "days"` | none (RackState fails closed, keeps unknown keys) | none | kept |
| PetCharm `days30` | rule only, no save data | none | unknown shape held back |

## Analytics (Cap 70 in scripts/EventNames.spec.lua:13; **58 today**)

| Name | New? | Value / fields |
|---|---|---|
| `DayCount` | **new** | value `n`; f1 `new`/`veteran` (backfilled on this tick); f2 the milestone credited or `none`; f3 Return bucket of the gap |
| `DaysMilestone` | **new** | value the day (3, 7, 14, 30); f1 `toy`/`paint`/`outfit`/`charm`; f2 `credited`/`opened`; f3 via `day`/`stamp` |
| `PetEarned` | existing | f2 source `nest` / `stamp` / `adopt` (new field) |
| `Return` | existing | f2 gains `pal` |
| `Onboard` | existing | `ComeBackShown`, `DaysCardOpened` (folded, once per save) |
| `DailyEggHatched` | existing | **not** logged for a `days` pull (`last.src`); `DaysMilestone` (`opened`) instead |

Total 60 of 70. The EventNames spec must pass with both names as literals at their send sites.

## Edge cases

| Case | Expected |
|---|---|
| Switches off | today's paths everywhere; no `days` field, no tick write, egg 1 is the hat; specs pin it |
| Already owns the Bunny at land (adopted, veteran) | `land` stores today's hat pick; no pal, no "?" |
| Adopts or gets stamp 7 between land and claim | resolve falls back to the hat row picked at claim; `InNest` blocks the adopt from current clients |
| Nest egg 1 already landed with a stored gift (any switch state) | the stored gift wins, never rewritten; the Bunny comes from stamp 7 (safety net) or 400 Stars |
| Mid-course when the switch flips (either way) | decided by what is stored at land; a stored pal pays even with `nestpal` off later (as the saved `wait` is honoured), unless SecondPet is off: then the hat fallback |
| Skips the tuck | egg 1 grows by itself after `Nest.WaitCap` 24 h (Nest.lua:107), ready 32 h after land; the come-back card asks for the tuck; Days ticks regardless |
| Time zones / day boundary | one global game day, 05:00 UTC (`DailyContracts.dayOf`); a US evening can span two game days (two ticks, both real); at most +1 per game day; the nest clock is unix time, so never "tomorrow" in nest copy |
| Rejoin the same day / server hop | `AlreadyToday`, no write, no chime; the chip shows quietly; the session lock means one writer |
| Session crosses 05:00 UTC | DaysHost re-checks the day each minute and ticks once |
| Server just booted (config not loaded) | the switches read off: no land, no tick; both happen once the config loads (same session) |
| Leaves during the pal reveal | the Bunny is owned and `petArrived` unsaved, so the next join plays the normal arrival hatch |
| Bunny made companion before the reveal | `arrivalAction` "mark" rules as today; the nest reveal still plays (it is the hatch) |
| Bank full (9) or the rack egg's switch off / pool done | the milestone bit stays clear (owed) or the egg stays banked; never spent on a refusal |
| Restricted player (PolicyService) | free pulls use the fixed mode, as the daily free egg does |
| Malformed `days` | sanitized at load as above; never InvalidData from `days` alone |
| Live v1211 server claims a stored pal | pays 10 Stars, no pal (see Risks); stamp 7 still gives the Bunny |
| Veteran with 14+ stamps | first tick `n = stamps`, milestones closed unpaid, charm at 30 by rule |

## Not in this slice

New species or a Pal Egg (Spencer: pass). The invite prompt after the day-two hatch (slice 7). Pings (R7, slice 8). Away
finds (R9). Any streak that breaks, or a rest-day rule. Changes to nest eggs 2-7, the 400-Star adopt price, or
`EarnedPets.Rules`. Showing Days on other players' pets or PalCards (slice 12). A leave-intent hook. Store listing changes
(audited at the live ship, as always).

## Test plan

**Offline** (`PYTHONIOENCODING=utf-8 python scripts/run_dash_server_specs.py`):
- New `scripts/Retention6Server.spec.lua` (SPECS list, run_dash_server_specs.py:28):
  - land with or without `pal`, with the Bunny owned, n>0, SecondPet off;
  - resolve `pet:` → pet, adopted → the hat-row fallback;
  - the claim sets the bit, pays 10 once, and stays idempotent under replay and retry;
  - an older NestState.resolve fixture pays 10 Stars without error (cross-version);
  - `InNest`;
  - DaysState tick: the day order, `AlreadyToday`, backwards, far-future day, backfill closes passed milestones, bank cap;
  - stamp 7 and day 7 pay one Paint Egg in either order;
  - sanitize totality: fuzzed tables, every output `valid`, never a re-pay;
  - `valid` with unknown keys;
  - the RackState `days` bank: spend, refusal keeps the egg, digest binds the bank;
  - the `days30` rule.
- New `scripts/Retention6.spec.lua` (CLIENT list near :338; add `DaysClient.lua`, `ComeBack.lua` to the module list near
  :437):
  - `parse` of `pet`;
  - `ComeBack.due` (pal, untucked, ready, once);
  - `arrivalDue` suppressed while `nestPalBusy`;
  - the CompanionsHub adopt line;
  - `DaysClient` models;
  - TomorrowChips `stampEgg`.
- Update: SliceH (validator list names `days`; `failingValidators`), EventNames (count ≤ 70), CoachMask.spec:209,
  OnboardGuard.spec:235, NestReveal.spec (no record for `pet`), NestState/Nest specs.
- `luau-compile --binary src/client/init.client.lua`.

**Studio / beta** (beta place, both keys on; Rojo on 34873):
1. A fresh save through the course in both order arms. Egg 1 lands as "?"; the Peek shows the pal silhouette; the tuck
   copy is the pal variant; the come-back card fires once after the first results.
2. `/nest ready` (**new owner-only beta/Studio command** in the `/dailyegg` family, init.server.lua:1419: moves the
   egg's clock start back `Nest.Seconds`): the crack, then the Bunny's hatch in the Bonus Egg shell, Meet → companion. No
   second arrival. Rejoin: nothing replays. The next egg lands with today's egg-2 row.
3. A leave mid-reveal, then a rejoin: the arrival hatch plays once.
4. `/days <n>` (**new**, same family: sets `days.n`/`day` for tests): 2 → 3 pays a Toy Egg (FREE sticker, pull, bank −1);
   6 → 7 the Paint Egg; then stamp 7 pays nothing more; 13 → 14 the Outfit Egg; 30 shows the charm in the book.
5. A veteran fixture (12 stamps, no `days`): first tick Day 12, no eggs.
6. A corrupted `days`: the load repairs it, `SaveLoad` logs `days`, and the Stars are kept.
7. Phone view for the chip, the card and the come-back card (Fable render review).
8. Console clean.

Then a Fable review of real renders, a code review, translations (export + sync, the new `days.*` / `comeBack.*` /
pal-variant strings), a PLAY-BUILD entry and V3-TEST-PASS rows.

## Risks

- **Old servers pay a stored pal as 10 Stars.** Mitigation: beta first; flip the live Defaults only in the ship commit;
  "Migrate to latest update" at the live ship; the stamp-7 safety net still delivers the Bunny.
- **A new validator in `valid` can lock a save out** if sanitize misses a shape. Mitigation: sanitize is pcall'd and
  falls back to dropping `days`; fuzz specs; the slice H `SaveLoad` log and the 120 s InvalidData retry stay as nets.
- **Two arrivals** (the nest reveal and CoachCards). Mitigation: the `nestPalBusy` guard, and the bit saved on close.
- **Two counters on screen** (Day n vs stamp n). Fable decides how the card shows the stamp pips beside the count.
- **The register limit**: modules only, and a compile check after every init edit.
- **The Onboard Features pins** and OnboardConfig chat parsing for the two new names.
- **Fake urgency**: every nest line says the real hours. "Tomorrow" is used only for the day count, which really is
  per game day.
- **Write load**: +1 tick write per player per game day, under the slice H budget log.

## Fable items needed

1. **The "?" pal silhouette.** Add `GiftArt.silhouette("pet")` for the Peek disc, the egg label, the TomorrowStrip chip
   and the ticket. Lines needed: "Inside: a new pal!", the pal variants of `tuckedFirst`, `onb4.card.line` and `how`
   ("Come back in {hours} h to meet a new pal"), and the stamp-chip "Stamp 7 Paint Egg + ★ 12". The 7th stamp pip needs
   a Paint Egg in place of the Bunny's paw.
2. **The come-back card.** It cannot say "tomorrow" (house rule: the egg naps {hours} h). Needed: the wording, the art and
   the placement; the untucked variant ("Show me"); confirm once a session, pal egg only.
3. **The pal hatch.**
   - The Bonus Egg's shell or the Companion Egg in PetArrivalHatch.
   - Does Meet switch the companion (it does today)? Or should the Bear stay out, with the Bunny joining the garden?
   - The sticker line ("A new pal!").
   - The CompanionsHub "Napping in your Bonus Egg" line.
4. **Days together.**
   - Where "by the pet's name" is: the HUD rail ticket, the pet focus header or the CompanionsHub header.
   - The card layout with seven stamp pips beside a count that can differ from the stamps.
   - The chime (Fable owns audio).
   - The "I missed you!" line after a gap.
5. **Milestones.** SOCIAL-DESIGN settles 3 Toy / 7 Paint / 14 Outfit / 30 charm. Open:
   - the day-30 charm's shape and mesh (it ships held back until then);
   - the Toy Egg is the daily Toy Egg (`toy`), not Toy Colour: confirm;
   - day 7 and stamp 7 are one Paint Egg (engineering's reading): confirm;
   - veterans' passed milestones close unpaid: confirm.

## Fable calls (2026-12-13)

Fable (creative lead). Answers to "Fable items needed". Copy is ready to paste; `{hours}` / `{minutes}` / `{clock}` are
always the egg's real clock, never typed. No new species, no notifications, nothing that rewards posting off-platform.

### 1. The "?" pal silhouette

- **Shape.** A sleeping baby-pal bust: one round head on a small bean body, about 1 : 0.8 wide to tall. **No ears, tail
  or any species cue** (the Bunny's ears would give it away, and the same art must serve a later pal). Two closed
  sleepy-eye arcs low on the head, and a bold "?" centred above them.
- **Colour.** One flat tint: the Bonus Egg shell colour darkened about 25%, "?" and eye arcs in the shell's cream. Matte,
  no gradient, no glow. It must read at 24 px (the strip chip), so nothing thinner than 2 px at that size.
- **Motion.** Peek disc only: a slow breathing scale (1.00 to 1.04, 3 s) and one small wiggle every 4 s. Chips and the
  ticket stay still.
- **Where.** Peek disc, egg label, TomorrowStrip nest chip, egg ticket. Never a name, never the Bunny's colours.
- **Stamp pip 7.** A small Paint Egg (the rack's own Paint Egg icon, no new art) replaces the Bunny's paw while
  `stampEgg` is true.

Copy:

| Key | String |
|---|---|
| `nest.insidePal` | `Inside: a new pal!` |
| `nest.kind.pet` | `a new pal` |
| `nest.howPal` | `{pet}'s egg naps for {hours} hours. Come back to meet a new pal!` |
| `nest.howPalPlain` | `This egg naps for {hours} hours. Come back to meet a new pal!` |
| `nest.tuckedFirstPal` | `Tucked in! Come back in {hours} hours to meet a new pal.` |
| `onb4.card` (pal) | title `A second egg!` (unchanged), line `A new pal hatches while you're away.`, button `Tuck it in` |
| `tomorrow.stampEgg` | `Stamp 7  Paint Egg + ★ {reward}` |
| `nestReveal.sticker.pal` | `A new pal!` |

### 2. The come-back card

- **Confirmed:** once a session, only while the nest egg holds the pal and is not ready. In-game only. It has no
  "remind me" or notification button for anyone, so under-13s see exactly what everyone sees.
- **Wording (no "tomorrow"):**

| Key | String |
|---|---|
| `comeBack.title` | `A new pal is on the way!` |
| `comeBack.line` | `It hatches in {hours} h. Come back and meet it!` |
| `comeBack.lineMinutes` | `It hatches in {minutes} min. Come back and meet it!` |
| `comeBack.button` | `Got it` |
| `comeBack.titleUntucked` | `A new pal is waiting!` |
| `comeBack.lineUntucked` | `Tuck the egg in so it can start its nap.` |
| `comeBack.buttonUntucked` | `Show me` |

- **Art.** The "?" pal on the left, sitting in the Bonus Egg's lower shell half, breathing as on the Peek disc. One
  clock pill under the title (the nest chip's own pill). No Stars, no confetti: it is a quiet card, not a reward.
- **Placement.** The CoachCards "tomorrow" slot, bottom centre above the HUD rail on phone, same width as the stamp
  toast; it never covers the pet or the egg machine. Slides up, stays until tapped or 8 s, then tucks into the nest chip
  (a short arc to the chip so the player learns where the clock lives). Never over a results screen: it waits for the
  settled garden.

### 3. The pal hatch

- **Shell: the Bonus Egg's own shell** (`{shell="nest"}`), not the Companion Egg. The player tucked this egg in and has
  watched it nap; a different egg appearing would break the promise. The nest crack is its crack (as every nest egg
  today), then the pal pops out of that same shell on the arrival stage. Use the full hatch sound stack and haptics of
  the arrival hatch (memory: cathartic hatch), not the lighter gift reveal.
- **Meet makes the Bunny the pet that's out. Yes.** The player came back for this pal; sending it to a menu would waste
  the moment. The first pet is not lost: one line after Meet says where it is.
- **Copy:**

| Key | String |
|---|---|
| `nestReveal.sticker.pal` | `A new pal!` |
| `arrived.titleNest` | `Your egg hatched a pal!` |
| `arrived.lineNest` | `{pet} came out of your Bonus Egg.` |
| `arrived.meet` | `Meet {pet}` (reuse `card.meet`) |
| `arrived.swapHint` | `{first} is in Pets. Swap any time.` |
| `companions.adopt.nestStatus` | `NAPPING` |
| `companions.adopt.nestLine` | `Napping in your Bonus Egg. Hatches in {hours} h.` |
| `companions.adopt.nestLineReady` | `Ready to hatch in your Bonus Egg!` |
| `companions.adopt.nestLineUntucked` | `In your Bonus Egg. Tuck it in to start its nap.` |

  Note: the adopt card may name the Bunny here because the Pets page already shows it; the nest itself still never does.

### 4. Days together

- **Placement: the pet focus header, right of the pet's name** (heart + `Day {n}`, pill the height of the name's cap
  line). Read-only twin on the CompanionsHub header. **Not on the HUD rail**: the rail already carries the stamp chip,
  and two counters side by side is the risk the plan names.
- **The day's first tick** happens in the garden, where the header is closed: a pop chip floats over the pet's head as it
  runs over (`♥ Day {n}!`, 3 s, counts n-1 to n), then shrinks toward the pet. Tapping the pop chip opens the card.
- **Card layout (top to bottom):**
  1. The heart and a big `Day {n}`, with `Days with {pet}` under it. This is the only large number on the card.
  2. A labelled row: `This week's stamps`, the seven StampCardView pips at small size, and the stamp button if today's
     is unclaimed. The label is what keeps the two numbers apart; the pips show no count of their own.
  3. The next milestone as one row: the egg's icon, `Day {day}: {gift}`, and a thin bar from the last milestone.
  4. One line at the bottom.
- **Copy:**

| Key | String |
|---|---|
| `days.chip` | `Day {n}` |
| `days.pop` | `Day {n}!` |
| `days.title` | `Day {n}` |
| `days.sub` | `Days with {pet}` |
| `days.stamps` | `This week's stamps` |
| `days.next` | `Day {day}: {gift}` |
| `days.gift.toy` / `.paint` / `.outfit` / `.charm` | `a free Toy Egg` / `a free Paint Egg` / `a free Outfit Egg` / `the Sunny charm` |
| `days.line` | `Come back tomorrow: Day {next}.` |
| `days.lineAll` | `Every day together counts. Miss a day, lose nothing.` (after day 30) |
| `days.missed` | `I missed you!` |
| `days.eggReady` | `Day {day} gift: {gift}! It's at the egg machine.` |
| `days.free` | `FREE` (reuse the rack sticker) |

  "Tomorrow" is allowed here only: the count really is per game day. House word is "days", never "streak".
- **"I missed you!"** A speech bubble over the pet on the first tick after a gap of 2 or more game days, before the pop
  chip. It never says how many days were missed and the count still goes up.
- **Chime (Fable audio).** Two soft marimba notes rising a fifth, under 0.6 s, one light haptic tap on the second note,
  about 6 dB under the hatch. A milestone day adds a third, higher note and a small sparkle. Until it is made, the
  stamp's own tick stands in; do not ship the live flip on the placeholder.
- **Chime made (Fable, 2026-12-13), not yet uploaded or wired.** `python scripts/synth_days_chime.py` (numpy sine
  partials and shaped noise on the hatch-rarity helpers; no samples, no AI audio; fixed seed). 44.1 kHz mono 16-bit WAV,
  peak -1 dBFS like every other one-shot in `assets/audio/custom/`:
  - `egg_drop_days_chime.wav`: yarn-mallet marimba, C5 then G5 (second note at 0.13 s, the haptic tap goes there).
    **0.58 s, RMS -15.1 dBFS.** Play at **Volume .28** (`rarity_common` is -15.4 dBFS RMS at .55, so about 6 dB under
    the hatch). No thunk, crunch or pop, and an octave under the stamp bells, so it is neither a stamp nor a hatch.
  - `egg_drop_days_chime_milestone.wav`: the same two notes, then C6 (at 0.26 s) and a six-ping sparkle. **0.95 s, RMS
    -14.5 dBFS**, Volume .30. Days 3, 7, 14, 30.
  - Cue names `days_chime` / `days_chime_milestone`. No pitch randomising (it plays once a day). Still to do before the
    live flip: upload both, wire the ids, and one listen in Studio on a phone speaker.

### 5. Milestones

- **Day 3 = the daily Toy Egg (`toy`). Confirmed.** Not Toy Colour.
- **Day 7 and stamp 7 are one Paint Egg, one bit, whichever comes first. Confirmed.** The day-7 row on the card shows a
  tick once the bit is set, whichever path paid it.
- **Day 14 = Outfit Egg. Confirmed.**
- **Existing players' passed milestones stay unpaid. Confirmed.** Their card opens on their real day with the next
  milestone ahead; it never lists passed gifts as missed. A veteran at 30+ wears the charm by rule straight away.
- **Day-30 charm: "Sunny", a small sun.** A day is a sun, and it sits apart from Heart (wardrobe), Star (weekly) and
  Leaf (14 stamps). **No existing mesh fits**: the only authored charm meshes are Dot, Heart, Star and Leaf, all in use,
  and reusing Heart would make two charms look the same. New mesh `Bear__CharmSun`: a fat disc with eight short rounded
  rays, chunky enough to read at charm size, matte, tinted by the pet's secondary palette like the others. Build it from
  `scripts/build_bear_charm_leaf.py` (same pivot, scale and pi-turn check). Catalogue: id `sun`, name `Sunny`, rule
  `days30`, in `Reserved` until the mesh is in the place. Earned only, never sold, never in an egg. Book line:
  `Spend 30 days together.`

### Rules checked

- Under-13s: no notification or opt-in anywhere in this slice; the card is in-game for everyone.
- No line asks for or rewards a post, share or invite (the invite prompt is slice 7).
- Gacha rule: every milestone is an egg or an earned charm; no direct colour or cosmetic grant, no Stars pile.
- Nest copy never says "tomorrow"; only `days.line` does.

## Architect review (2026-12-13): GO WITH CHANGES, all applied (this table wins over the plan and Fable's calls where they differ)

| # | Change |
|---|---|
| 1 | `days` stays OUT of `valid` (like `deckDailyEggs`, `rack`, `nest`). `DaysState.read` is total and fails closed: bad `n` rebuilt from stamps, bad `paid` closes every milestone, bad eggs read 0; the next tick writes the repaired form. No acquire sanitize, no SliceH validator-list edit. |
| 2 | One `DaysState.ensure(state, today, stampsBefore)` used by both writers (DaysHost tick and the stamp `daily` action ~:1316-1330); credit `paint7` after it runs. Gate the stamp-7 Paint Egg on `days`, not `nestpal`. |
| 3 | Days compared as numbers (`tonumber(dayOf(...))`); re-read the day inside the write, refuse `DayChanged` if it moved. |
| 4 | Bump `Hatching.Build`. |
| 5 | Both switches may ship default-on once 1 is done; "Migrate to latest update" after the live ship (consistency). Cross-version spec against live `ed2c349d` (update the runner's stale default LIVE `aeae2d9`): a new-build record on the live tree is Ready; `days`, `rack.last.src`, `nest.gift` survive a write; a stored pal pays 10 Stars. |
| 6 | No `DaysMilestone` name: credits in `DayCount` field 2, opens in `DailyEggHatched` with a source field; `DayCount` sent as `Economy.event(player,"DayCount",…)` so the scanner counts it (59 of 70). |
| 7 | Cuts: day-14 Outfit Egg and the day-30 charm (bits stay clear and owed for a later build; bank only `toy` and `paint`); `arrivalFrom` / `shell="nest"` (NestClient skips GiftStage after the crack; CoachCards' arrival hatch plays, held by `nestPalBusy` during the crack); ComeBack.lua card T2 cut: a pal variant of the existing tomorrow rail line (`v3Tomorrow`, CoachCards.lua:564) with Fable's T1 copy "A new pal is on the way! It hatches in {hours} h." The bank spend always requires a banked egg inside the write. |
