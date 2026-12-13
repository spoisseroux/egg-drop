# Code audit, 2026-12-13 (Sol / implementation lead)

Read-only. Branch `fix/beta25-feedback` at HEAD `cd66c5a1`; live is v1210, runtime `0bdff1a5` (Dec 3). Nothing was run in Studio.

## Summary

1. **Purchases are correct.** Receipts are recorded in the fenced save, idempotent across servers, and return PurchaseGranted only after the write commits. No BLOCKER found in money or policy code.
2. **Paid-random policy is handled well.** PolicyService fails closed, and every Star-priced random egg gives a fixed next item to restricted players.
3. **HIGH: a save that fails validation locks the player out with no signal.** Status `InvalidData`, 0 Stars, never retried, receipts never granted, and no analytics event.
4. **HIGH: live analytics still can't steer past step 6.** The v4 funnel fix and return-visit events are on the beta only, not in v1210.
5. **HIGH: custom event names are near or over Roblox's 100-name cap.** Static count is about 95-110; names over the cap are dropped silently.
6. **HIGH: DataStore write load grows with players.** Lease renew every 20 s, profile flush every 12 s, and one UpdateAsync per Stars change, all on one key.
7. **HIGH: the riskiest code has the weakest automated net.** Store, save and session specs run in Studio only. There is no CI.
8. **MEDIUM: switch sprawl.** About 180 switches across ~21 ConfigService publishers. Live values are not in the repo, so code alone can't say what live runs.
9. **MEDIUM: no social plumbing.** No invites, Party API, cross-server messaging or badges. The only friend feature is the Daily friends board.
10. **MEDIUM: shipping backlog.** 13 commits (+5.2k lines in 72 files) have sat beta-only for 10 days. Phone performance for that diff is unmeasured.

---

## 1. Money correctness

**What is good** (keep this design):
- `StoreService.lua:103-112`: ProcessReceipt returns `NotProcessedYet` for an unknown player or product, or on any failure. It returns `PurchaseGranted` only when `Hatching.grantPurchase` committed (`HatchProgress.lua:1811-1820`).
- `PurchaseState.lua:208-223`: the PurchaseId ledger is written in the same UpdateAsync as the Stars. A replay on any server answers `AlreadyGranted`.
- Prompts are server-initiated (`StoreService.lua:115-135`). Starter-once, policy and "configured" are checked server-side. Prices are never trusted from the client.
- `PaidRandomPolicy.lua` fails closed and caches only a real answer. `HatchProgress.lua` gives the fixed next item instead of a roll on all of these: Hue (958), Material (1023), Toy/Feature (1127-1128), Pet (1215), Rack (1546), Stat (2421) and Name (2493).
- Star packs are hidden for restricted players. Odds text (`OddsText`) is used in every egg view. I spot-checked these, not every path.
- Beta-only Star grants and unlocks are gated by place id and owner (`HatchProgress.lua:1746-1798`, `TestUnlock.lua:89-96`). TestUnlock refuses the live place even in Studio.

**MEDIUM: pass ownership is read once.** `StoreService.lua:22-30,63` tries 3 times, then sets `owned=false` for the whole session. A paying 2x Stars owner silently earns 1x until rejoin. The policy read is the same: `init.server.lua:1288` resolves once, so a PolicyService outage hides packs for the session. Fix: re-check both on a 60 s backoff while unresolved.

**MEDIUM: a receipt the background retry already committed answers `AlreadyGranted`.** Then no "Stars added" result is sent and no IAP economy event is logged (`StoreService.lua:84-90`). This may explain the Nov 22 live check ("did not see the +20 line"). Fix: on `AlreadyGranted` for a purchaseId this server has not announced, still fire the result and log the event.

**Note:** the ledger keeps the last 64 ids (`PurchaseState.lua:216`). That is safe unless more than 64 purchases land between a commit and its replay.

**Gameplay remotes:** 18 server handlers. The ones I sampled (Fruit, Finds, Store, petContact, garden intents) type-check, throttle and cap per day. Lockstep deck rounds take client inputs only, and the server simulation stays the authority (`ClientSimHost.lua`). I found no client-trusted Stars, prices or egg results.

## 2. Data safety

- Keys are `player_<UserId>` (`ProgressKey.lua:26`), which is good for right-to-be-forgotten requests. Bug reports are sharded by UserId and purged at 30 days (`BugReportStore.lua:5-9`).
- The session lock is a custom lease: 90 s, renewed every 20 s, fenced by epoch and token (`HatchProgress.lua:117,481-489,655-657`). It is released on leave and in BindToClose (`CloseProgress.lua`, `init.server.lua:4049`).
- A failed or locked load becomes `Temporary` or `Locked`, which is retried every 20 s (`init.server.lua:3928-3977`).
- Migrations sanitize field by field, so a bad field usually drops on its own rather than failing the load (`HatchProgress.lua:400-470`).

**HIGH: an `InvalidData` save is a silent, permanent lockout.**
- `HatchProgress.lua:464`: when the AND of about 25 validators fails (`valid`, line 272), load returns `InvalidData`.
- `HatchProgress.lua:510-515` then hands out a throwaway state with `nectar=0`. The renew loop retries only `Locked/Unavailable/Temporary` (`init.server.lua:3932`), and `InvalidData` has no player message (`init.server.lua:2373-2384`).
- The player sees an empty save, and so does every rejoin. Robux receipts for that player never grant (`StoreService.lua:78` waits for Ready). Nothing is logged to analytics.
- Each new state module adds a validator to this chain, so this risk grows with every feature.
- Fix:
  - log `SaveLoad` with the reason and the failing validator, as a field;
  - show a "we're fixing your save" notice;
  - make the top-level check drop or repair the offending subtree, not reject the root;
  - add a "which validator failed" helper for support.

**What a lost save looks like today:** 0 Stars and the onboarding again. Profile fields (theme, best score) still save, which makes it look like a wipe.

**HIGH: write budget.**
- Every Stars change is its own UpdateAsync (`transact`, `HatchProgress.lua:770`).
- The lease renew writes every 20 s, and the profile flush writes every 12 s when dirty (`PlayerProgress.lua:536-541`), all to the same key.
- That is about 8 writes per minute per player before gameplay. The server's UpdateAsync budget is 60 + 10×players per minute.
- `awaitBudget` waits at most 3 s, then sends anyway (`ProgressStore.lua:33-41`). A busy server will throttle into `Retrying`.
- Roblox has revised per-key and throughput limits recently, so check the current DataStore limits page.
- Fix:
  - renew every 45-60 s with a 180 s lease;
  - fold the profile flush into the next hatching write;
  - log the budget once a minute per server.

`TestFreshSaves=false` and the store name `EggDropLaunchV3` are correct for live.

## 3. Analytics

**HIGH: live v1210 has only the v3 onboarding funnel.** Its step 7 still needs `board.toyBought` (`init.server.lua:3140-3141`). Because the funnel is strictly linear (`FirstSession.lua:269-288`), steps 7-11 remain wrong on live: the Dec 3 finding is **not fixed live**.

The fix is in commit `df1564d1`: the named funnel `FirstSessionV4` (4 forced beats), `V4Beat` with the beat as a field, `V4LeftAt`, and `Return` events. That commit is beta-only (`git merge-base` check; live `FeatureFlags` has no `FirstSessionV4` or `ReturnVisit`). It is analytics-only with low gameplay risk. **Ship it to live on its own, first.**

**HIGH: custom event name budget.** The code cites a 100-name cap (`FirstSession.lua:78-79`). A static count of distinct names:
- about 50 literal names;
- 19 `Onboard.Events` names (`Onboard.lua:90-93`);
- 11 `Early_*` and 9 `FunnelOutOfOrder_*` names;
- `EggOpened_*` (about 6) and `PassPurchased_*` (2);
- `TeachGraduated_*` and `OnbWatchdog_*`;
- `Return`, `V4Beat` and `V4LeftAt`.

That is roughly 95-110. Once v4 is on live, retire the v3 funnel and fold every prefix family into one event, with the suffix as CustomField01.

**Missing for steering money:**
- Pass purchases are a custom event only. They are not tied to the funnel arm or session age.
- There is no first-purchase marker and no "store opened → prompted → bought" funnel. `StoreOpened` is logged; prompt results are not.
- There are no progression events (pets owned, level).

The Stars economy is mostly covered (`EconomyAnalytics.lua`, 33 call sites in init, DashHost, NestHost).

## 4. Feature-switch sprawl

Counts:
- `FeatureFlags`: 92 keys. Six are false: SimCheck, Features, DayNight, TestFreshSaves, PseudoLocale, Hush.
- Alive: 29 switches.
- Onboard: 23 + order4.
- DailyRack: 8. AeroJuice: about 11+.
- Dash, Things and WorldFeel: 2 each.
- 13 single-switch `*Config.lua` publishers.

That makes about 180 switches and about 21 ConfigService readers, plus 207 `FeatureFlags` references.

Since `Places.on()` (Nov 30) the beta and live share their ceilings, so **live behaviour depends on live ConfigService values that are not in the repo**. Example: `Alive.lua:59-61` says grove is "missing = OFF" and "the ceiling still keeps it off live". In fact `Defaults` omits grove (line 64), so grove resolves ON wherever ConfigService has no key, including live.

Cost: every slice adds an off branch, a spec pinning "off = exactly as before", and a validator. Dead paths include `SimCheckHost` (off since Nov 17), `Features`, `DayNight`, legacy deck code (`ZZSpecs/DeckScreenOld.lua`) and the v3 funnel tables.

Recommendations:
- Log a one-line switch snapshot at server start (count of on/off by group) so live state is knowable.
- Delete the off branches of the Alive switches that have been on in both places since Nov 30 (springs…freshbadge).

**Ready for live:**
- `FirstSessionV4`/`ReturnVisit` (analytics);
- retention slice 3 and 4 switches (`petfirst`, `gifthere`, `order4` as a share split);
- slice 5 `handoff`.

These have code review and Studio checks, but **not a real-phone run**.

**Still risky:**
- `deckfeel2` (Dec 10, sound stand-ins);
- `come`/`petcam` (the camera takeover);
- `mine`.

## 5. Phone performance and stability

- The client has 101 per-frame connections. 14 are in `init.client.lua`, and its main `RenderStepped` (line 5343) runs every frame in the garden too, early-returning only after about 15 checks. The comments show prior perf passes (no per-frame strings or tables).
- `AliveBudget` steps Alive features down only after the 75th-percentile frame time exceeds 40 ms (25 fps).
- The server runs `garden:step` plus per-board loops every Heartbeat (`init.server.lua:3692`), and replicated ball Parts move at 8 Hz per board (`syncVisuals`, line 959).
- Connection hygiene in init.client: 202 `:Connect` against 37 `:Disconnect`. Most are permanent UI wiring, but nothing enforces cleanup.
- **`init.client.lua` (7,791 lines) is at the 200-register limit.** It has the most churn (221 commits since Nov 13) and is the most likely place for a new feature to break the compile.
- Measured phone frame times exist only for older builds (`scripts/*-results.json`). Before shipping the 5.2k-line beta diff, do one MicroProfiler pass on a mid-tier phone in a server with 8+ players.

## 6. Social and virality

**Present:**
- the Daily friends board (`init.server.lua:2180-2210`, capped at 4 concurrent fetches);
- the Favourite prompt (`FavPrompt.lua`, never rewarded);
- rare-hatch and Dash chat lines (`HatchAnnounceHost`, `DashAnnounce`), within one server only.

**Missing:**
- `SocialService:PromptGameInvite` / `ExperienceInviteOptions`;
- invite tracking (join data), the Party API (`Player.PartyId`) and friend-join detection;
- `MessagingService` for cross-server announcements;
- `BadgeService` (badges are cheap discovery and retention hooks).

Text: pet names are built from catalogue pieces, so they need no filtering. Bug notes are filtered (`BugReportStore.lua:484`). Announcements use DisplayName.

When invites are built, reward the inviter only on a real join, and never for off-platform posting (memory note "clip moments").

## 7. Velocity

- 621 spec files. 274 run offline in `scripts/run_dash_server_specs.py`.
- **StorePurchase, HatchProgress, SessionRecovery, ShelfPurchase, WearablePurchase and the policy specs are Studio-only.** They run by hand through ZZSpecs copies. No CI exists (no `.github`).
- Publishing is a manual checklist: strip ZZSpecs (`PLAY-BUILD.md:15-22`), sync translations, then Alt+P.
- Largest and riskiest modules:
  - `init.client.lua` (7.8k lines);
  - `init.server.lua` (4.1k, 34 remote references, one 600-line request handler);
  - `HatchProgress.lua` (2.6k, every economy write);
  - `DeckKit` (2.8k), `DeckScreen` (2.5k), `HueEggView` (2.5k), `EggHatchView` (2.1k).
- What slows each feature:
  - the register ceiling;
  - the validator chain and its migrations;
  - an off-parity spec per switch;
  - Studio-only verification of anything touching saves.

**Next code moves, in order:**
1. Ship v4 analytics to live alone.
2. Add `InvalidData` telemetry and per-subtree repair.
3. Collapse event names.
4. Move the money and save specs into the offline runner, plus a GitHub Action that runs it.
5. Lengthen the lease and renew interval, and batch profile writes.
6. Re-check pass ownership and policy with backoff.
7. Add an invite and badge slice.
