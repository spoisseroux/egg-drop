# Slice H: save, analytics and write-load hardening, then live ship L1 (2026-12-13)

Spencer, 2026-12-13, on `PLAN.md`: "I agree with everything except the deck is too small on phone. Fix the rest. Skip ads for now. Thousands. Pass [on] new pets for now."

Goal: before any new traffic, no player can be silently locked out of their save or their Robux, live analytics can steer, and the built retention fixes reach live players.

## H1. No silent save lockout (CODE-AUDIT HIGH 1)

Today `acquire` in `src/server/HatchProgress.lua` returns `InvalidData` when the ~25-validator AND in `valid` (line ~272) fails (line ~464). The handle gets a throwaway state with `nectar=0` (lines ~510-515), the renew loop (`init.server.lua:3932`) never retries `InvalidData`, there is no player message (`init.server.lua:2373-2384`), StoreService never grants receipts (`StoreService.lua:78`), and nothing is logged.

Change:
1. `valid` becomes a named list `{name, fn}` so a helper `Hatching.failingValidators(state)` returns the names that fail. `valid` keeps its exact truth value (spec pins equivalence on fixtures).
2. Repair before reject, inside the acquire callback on the clone: for each failing validator whose module is optional/additive (nil is valid: e.g. PlayDate, Coach, TeachMarks, StarterBonus, FirstHello, WelcomeGift, Bond, Stats, StatEggs, Names, BallThemes, deckDailyDay, Onboard arm, PaintPots...), call its `sanitize` if one exists, else drop that subtree to nil; re-check. **Never** drop or reset: version, lease/epoch/revision, nectar (Stars), Purchases ledger, Guard. If a core validator fails, do not repair.
3. Each repair is recorded (`state.repairLog`, capped, names + day) and logged once per load as one analytics event `SaveLoad` with the validator name in a custom field, plus `warn`.
4. If still invalid: status `InvalidData` as today, but: log `SaveLoad` (reason `invalid`, failing names), retry the acquire on the renew loop (a later build may repair it), and send the player a calm notice ("Your save is being checked. Your Stars are safe.") via the existing status path. Purchases keep returning `NotProcessedYet` (Roblox retries; nothing is lost).
5. Confirm (architect): the throwaway state is never written over the real record while not Ready.

## H2. Live analytics can steer (HIGH 2 + 3)

1. FirstSession v4 + Return events (`df1564d1`, `FeatureFlags.FirstSessionV4` / `ReturnVisit`) ship live (they are already on this line; check their live default).
2. Fold every prefix family into one event name with the suffix in a custom field: `Early_*`, `FunnelOutOfOrder_*`, `EggOpened_*`, `PassPurchased_*`, `TeachGraduated_*`, `OnbWatchdog_*`, `Onboard.Events` where they are per-name. Retire the v3 funnel steps on live now that v4 replaces them (keep its code path off, or delete if trivial). Target: distinct custom event names ≤ 70, pinned by a spec that counts the names statically.
3. Money funnel: log `StorePrompt` (product, result) on PromptProductPurchaseFinished / pass finished, and a `FirstPurchase` marker field. One name each.

## H3. Write load (HIGH 4)

1. Lease renew every 45 s, lease length 150 s (was 20 s / 90 s). Architect: check rejoin-after-crash wait vs throttling; Roblox's current DataStore limits.
2. Profile flush (`PlayerProgress.lua:536-541`) at 30 s, and skipped when a hatching write happened in the last 10 s if the two can share (architect: are they the same key/record? fold if so).
3. Stars changes: coalesce non-purchase Stars grants (round wins, Dash, finds) into at most one write per 5 s per player; purchases and spends stay immediate.
4. Once a minute per server, log the UpdateAsync budget low-water mark (warn only when it goes under 20).

## H4. Money mediums

1. Pass ownership and PolicyService: re-check on a 60 s backoff while unresolved (`StoreService.lua:22-30,63`; `init.server.lua:1288`).
2. `AlreadyGranted` for a purchaseId this server has not announced: still fire the "Stars added" result and log the economy event (`StoreService.lua:84-90`).

## H5. Switch truth

1. One server-start log line: count of switches on/off by group.
2. Fix `Alive.Defaults` missing `grove` (resolves ON wherever ConfigService has no key, including live). Decide with the live state: grove has shipped live since v1204? Architect/implementer to check and pin it explicitly.

## L1. The live ship (after H passes)

Ship the current line to live with these on by **code default** (so live behaviour is in the repo, not only in ConfigService):
- `FirstSessionV4`, `ReturnVisit`;
- Onboard `petfirst`, `gifthere`, `handoff` on; `order4` share 0.5;
- Alive `mine`, `come`, `petcam` on; `pet_scale` live default 1.39;
- `deckfeel2` stays off until Spencer's phone check.
Live ConfigService keys, if set, still override; read the live Studio console for "Config value not found" to confirm the keys are missing.

Publish per `live-publish-team-create`: download the dev copy, close every window, restore the published live version, open fresh, Rojo the live line, strip the lock and ZZSpecs, Play Solo check, Publish. Then the store listing audit (draft only; Spencer OKs public text).

## Not in this slice

Pal Egg / new species (Spencer: pass for now). Deck well zoom (Spencer: the deck size is fine). Ads (Spencer: skip for now). Night-one pal + Days together (slice 6), invite + Friend Egg (slices 7 and 10), game-page drafts, income passes: next slices.

## Tests

- Offline specs: `failingValidators` names, repair keeps nectar/purchases, a core failure stays InvalidData with a retry, equivalence of `valid` on existing fixtures; event-name count ≤ 70; lease timings; coalescer flushes on leave and BindToClose; AlreadyGranted announce.
- Full suite `PYTHONIOENCODING=utf-8 python scripts/run_dash_server_specs.py`.
- Studio: a fresh save; a save with a corrupted optional field (repaired, Stars kept); a save with a corrupted core field (notice, no wipe, nothing written); a purchase in Studio test mode; console clean; the onboarding course end to end with the L1 defaults.

## Risks

- Repair that drops a subtree the player cares about (names, bond). Mitigation: sanitize first, drop last, log every drop.
- Longer lease: a crashed server holds the lock longer before a rejoin can load.
- Coalesced Stars lost on a crash (≤5 s of round rewards). Purchases never coalesced.
- The L1 switches have no real-phone run yet.

## Architect review (2026-12-13): GO WITH CHANGES, all applied

| Plan | Revised |
|---|---|
| H1 repair many optional validators | Most optional fields are already sanitized before `valid` (`HatchProgress.lua:395-457`); the rest guard bought items and exactly-once proofs. Repair **only** `deckDailyDay`; log the drops that already happen silently (`:416,434,444-456`); everything else stays `InvalidData`. |
| (none) | Stamp each write with a build number; never repair a record written by a newer build (old servers reject newer catalogue ids). Use "Migrate to latest update" after L1. |
| repairLog in the save | No saved log. Reset the repair list at the top of every acquire run; log `SaveLoad` only in the committed branch (`:498`); `failingValidators` pcalls each check. |
| Retry InvalidData on the renew loop | Retry slowly (≥120 s), log once per session. Reuse `client/SaveNotice.lua:11` ("Save unreadable") with rejoin wording, not terminal. |
| Renew 45 s / lease 150 s | Kept, but split the loop: Locked/Unavailable/Temporary retries stay ≤20 s. |
| Profile flush folded into hatching writes | Not folded (same key, but the profile must save while hatching isn't Ready); flush interval 30 s. |
| H3.3 coalesce Stars | **Cut.** Breaks one-write-one-proof (receipts, Lifetime.record, teach latches, spend ordering). Measure with the budget log first. |
| Fold all prefix families | Fold `Onboard.Events` (19), the ClientSim family (`ClientSimHost.lua:683-691`, ~14), `TeachGraduated_`, `OnbWatchdog_`, `PassPurchased_`. Keep `EggOpened_*` (already uses all 3 custom fields). Target ~60. |
| Retire v3 funnel | Stop `LogOnboardingFunnelStepEvent` entirely; `v3On=false` alone falls back to the 9-step table (`FirstSession.lua:301-303`). |
| FirstSessionV4/ReturnVisit defaults | Already true (`FeatureFlags.lua:142`); only missing from the live runtime. |
| grove | ON live today: pin `grove=true` explicitly, fix comments `Alive.lua:39-41,59`. |
| L1 by code defaults | Plus: `PetCamera.zoomPlace` and `PetScale.beta` check the beta id: switch to `Places.on` / live default 1.39; `order4` 0.5 applies only after config load when the key is missing (`Onboard.lua:136`); flip the "off when missing" specs. Existing players re-run nothing; `gifthere`'s "Egg time!" shows once to graduated players with no spend who can afford an egg: accepted (a nudge to their first egg). |
