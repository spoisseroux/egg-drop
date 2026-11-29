# Onboarding guardrails audit (beta 52, note 6)

Read-only audit of `fix/beta25-feedback` at 13b15312. Spencer: "safe guardrails for onboarding non completion etc, no soft blocking". The stalls already found this session are taken as fixed; this audit looks for what is left.

**Verdict:**
- **One soft-lock:** the Welcome round's own focus flag.
- **Two stalls that keep the course from ever finishing**, though the game stays playable: the tuck, and a GiftChain error.
- **Missing guardrails:** no watchdog, no reconciliation on join.

## Matrix

Key: **L** soft-lock · **A!** the course never ends (the game stays playable) · **A** annoying · **F** fine. The numbers point to the evidence list below.

Risk columns:
- **a:** rejoin
- **b:** close or skip
- **c:** idle
- **d:** alt-tab
- **e:** respawn
- **f:** input
- **g:** out of reach
- **h:** save failure or restart
- **i:** client error
- **j:** switch flip
- **k:** second device

| Step | a | b | c | d | e | f | g | h | i | j | k |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Welcome round | A | A8 | F | **L1** | F | A8 | F | A | A9 | F | F |
| Grant/stork/reveal | A6 | F | F | F | F | F | F | A6 | F | F | F |
| Pet bubble, lead | A7 | F | A | F | F | F | A | F | A7 | F | F |
| Tuck | F | A | **A!2** | F | F | F | **A!2** | F | F | F | F |
| Gift chain | F | F | F | F | F | A | A10 | F | **A!3** | F | F |
| Bonus Egg card | A | F | F | F | F | F | F | A11 | F | F | F |
| DeckTour | A4 | A12 | F | F | F | A12 | F | A | F | F | F |
| All set + gift | A4 | F | **A!5** | F | F | F | A!2 | A4 | **A!5** | A | F |
| Lessons, cards | A4 | F | A13 | F | F | F | F | A4 | F | F | F |

## Evidence

1. **The Welcome round's focus flag is local.**
   - It is `local focused=true` (`init.client.lua:3727`), and only `WindowFocused` sets it back to true (`:3815`). Unlike `WindowFocus.lua:36-43`, no input restores it. `welcomeActive` needs this flag (`:3826`).
   - The server's blocked-spot refresh, the skip clock and the demo all need `welcomeWindowActive` (`init.server.lua:3019-3027`, `WelcomeState.lua:15-18,44`).
   - With no pet, Room is refused (`init.server.lua:1833`). A missed focus event leaves a pet-less player on a board that can jam, with no Skip.
2. **The tuck is the only key to everything after it.**
   - The only way to tuck is the nest ProximityPrompt (`NestClient.lua:83,668-669`). The server does not check distance (`NestHost.lua:237-239`).
   - Outfit and Paint (`GiftEggs.lua:192-212`), All set (`BearNeeds.lua:143-146`) and the welcome gift (`WelcomeGift.lua:77`) all wait on it, forever.
   - The nudges are "Never a skip" (`OnboardV2.lua:739`).
3. **A GiftChain error freezes the guide for the session.**
   - The heartbeat pcall only warns (`init.client.lua:6770-6776`).
   - `active` stays set, so `holds()` stays true (`GiftChain.lua:263-266`). Every Bear bubble and tip hides for the rest of the session.
4. **Coach and teach bits are lost on a quick leave.**
   - They save only after a 10 s quiet window (`init.server.lua:1985-1988`). The leave path never drains `coachPending` or `teachPending`, so a leave within about 10 s loses them.
   - Then the tour, All set, Skip the tips and the cards replay next session.
   - `welcomeGift` reads the pending teach bits but does not save them (`HatchProgress.lua:1170-1180`).
5. **`stepAllSet` has no ceiling and a leaky error path.**
   - It waits on `gardenFree()` with no time limit (`TeachWiring.lua:193-196`). An open card, a docked pet or a stuck `revealPending` holds the course open.
   - Its error branch sets `allSetDone` without calling `finish` (`:223-224`).
6. **Story edges.**
   - `toRoom` fires once (`FirstHatchStory.lua:164`). If the mode throttle drops it, the story falls back to Hatch eggs.
   - A missed ack replays the story on the next join (`:110-116,814`).
   - The grant retries every 2 s with no message (`init.server.lua:2703-2735`).
7. **The guide resumes only when `lead` is on** (`BearNeeds.lua:127-132`). `abandon` leaves NestLead and the course open (`init.client.lua:6386-6393`). A stowed pet freezes the bubble with no hint (`BearNeeds.lua:449-451`).
8. **Skip tutorial has no key and hides in a small well** (`DeckScreen.lua:2215-2219`).
9. **Some Welcome code is not wrapped in pcall:** the RenderStepped handler (`init.client.lua:3917`) and the setup IIFEs (`:1776-1807,3720`). An error in an IIFE aborts the rest of init.client.
10. **The Outfit gift blocks forever on an unowned fallback pet** (`HatchProgress.lua:1217,1295`; `GiftEggs.lua:207-209`).
11. **The Bonus Egg card can be dropped or crowded.**
    - If the mode is not Room at +1.6 s, the card is dropped and not latched.
    - It also clashes with the Paint bubble at 1.5 s (`GiftChain.lua:31`; `init.client.lua:6273-6287`).
12. **The tour's sink covers the deck's Back** (`DeckTour.lua:48-53,204-220`), and Esc and Backspace are unbound (`:37`). Next, Skip, B and L1 still work. The `deckTour` latch is accepted only on a field round (`init.server.lua:2425`).
13. **A player who never opens the deck stays in the course** until 3 sessions or 12 rounds pass (`TeachMarks.lua:36-37,102-110`). Skip the tips shows only while `teach` is on (`TeachWiring.lua:80-83`), and it waives neither the tuck nor the guide.

**Already sound:**
- Every hold times out (`OnboardV2.lua:355-365`, `FirstHatchStory.lua:648,780`, `DeckTour.lua:42-47`).
- Every story exit releases movement (`FirstHatchStory.lua:865-873`).
- Gift cranks are idempotent (`GiftEggHost.lua:17-19`).
- Clocks count focused time only.
- Grants are UpdateAsync receipts, so a second device cannot pay twice.

## Fixes, prioritized

**P0**
1. **Welcome focus.**
   - Read `WindowFocus.focused()` instead of the local flag.
   - Run `needsRefresh` whether or not the round is active.
   - Add a server fallback for a pet-less player: skip ready at 120 s on Welcome, the Bear granted at 240 s.
   - Bind B and Backspace to Skip.
2. **Tuck waiver.**
   - Add a server `tuckWaived` latch, set after 2 parks or 5 focused minutes owed. `GiftEggs` and `trulyDone` count it as tucked.
   - Add a "Tuck it in" button on the parked chip that sends `tuck` from anywhere.
3. **GiftChain circuit breaker.** After 3 straight errors, set `active=nil` and `dead=true`, and make `holds()` return false.
4. **All set.** Call `finish()` silently after 90 s owed, and call `pcall(finish)` in the error branch.
5. **Leave drain.** Run one `Nursery.coachMark` with the pending bits before `CloseProgress.drain`. Make `welcomeGift` save the teach bits it captured.

**P1**

6. **Global watchdog.**
   - Trigger: 20 focused minutes with no step advanced, or the 3rd session stuck on one step.
   - Action: send `done:movedOn` (`TeachGraduated_movedOn` exists), latch `needs`, waive the tuck, and clear every hold and bubble.
   - Owed gifts stay on the ribbon.
7. **Reconcile on join (server).**
   - `trulyDone` → latch `needs`.
   - `done` → close the course.
   - `BearMet` → ack the starter receipt, so the stork never replays.
   - `totalWins>0` → backfill `deckTour`.
8. **Resume any unfinished guide.** On `abandon`, send `petLead stop` and end the guide steps.
9. **Skip the tips:** show it whenever the course is open, whatever the switch; it latches `needs` and waives the tuck.

**P2**

10. Resend `toRoom` every 2 s. Wrap the Welcome RenderStepped handler and both IIFEs in pcall.
11. **Outfit:** fall back to `profile.companionId`.
12. **Bonus Egg card:** hold the Paint invite while it is pending, wait for Room, and latch on show.
13. **DeckTour:** count Back as Skip, and bind Esc and Backspace.
14. **Hints:** "Bring {pet} out" after 20 s with no pet drawn; a SaveNotice after 5 failed grants.
15. **Specs:**
    - an unfocused Welcome board unjams
    - a save that never tucks graduates
    - a throwing chain stops holding
    - a quick leave keeps `done`
