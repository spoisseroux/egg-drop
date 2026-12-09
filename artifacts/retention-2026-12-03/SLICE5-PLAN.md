# Slice 5: R6 the first-session handoff cuts (plan)

Opus (Sol), 2026-12-09. Source: SCOPE.md R6, R2-STOPWATCH.md (cuts 2, 5, 6; cut 3 is Fable's). Client only, one switch.
Line anchors at 2f62de57.

## Goal

Cut the game's own dead time in the first session. Measure: the R2 stopwatch again with the switch on (target about
15 s of game hold from hatch to hat with R3 + R4 on), V4 PetOpened / FirstPet.

## The switch

- `Onboard.lua`: feature `handoff` in Features (:75), Attributes `Onboard_handoff` (:76), Keys `onboard_handoff` (:79),
  **Defaults `handoff=false`** (:121), `switches` (:152). OnboardConfig needs nothing (Config.Features clones
  Onboard.Features; `/onboard handoff on|off|clear` and `all` parse as for `petfirst`). The server never reads it.
- New `src/client/OnboardHandoff.lua`: `Handoff.session()` reads `Onboard.on("handoff")` once (first call, as
  `sessionFollow`) so the three cuts never disagree mid-session; constants and the pure rules below.
- **Off: every site takes today's constant path** (no new deps called, `Ritual.new` without the new option).

## 1. The petting screen closes 1.6 s after "First hello!"

**Today.** With `petfirst` on (the live target), the first visit is "instant": burst at 0.25 s, plate at 0.35 s
(`PetCuddle.Instant`, PetCuddle.lua:27; `helloDue` :106 -> `deps.hello` PetCuddleUI.lua:689 -> `roomView.cuddleHello`
init.client.lua:790 -> `Cuddle:helloPlate` PetCuddleUI.lua:418, held `helloHold` 1.6 s), and the screen closes on
`C.idleCloseDue` (PetCuddle.lua:79): **`Instant.idle` = 4 s after the later of the burst and the last rub**
(PetCuddleUI.lua:698). Plate to close is about 3.9 s plus the 0.3 s exit ease (`C.Exit`).
With `petfirst` off (the stopwatch run), the close is `C.closeDue` (:74): **0.8 s after the 3 s heart's burst**
(`C.First`, :17). The award lands before the heart is full, so the measured 5.3 s was the rub finishing the heart; a
player who stops rubbing after the award never bursts and the screen never closes itself.

**Change (petfirst on and handoff on only).** `Handoff.petCloseDue(s)` in the close check at PetCuddleUI.lua:698, OR'd
with today's two rules: true when the visit is instant, the plate showed at `plateAt` (new field set in `helloPlate`),
`paid` is true (first seen at `paidAt`, the `deps.paid` poll at :694), and
- `now - plateAt >= Handoff.PetClose` (**1.6 = the plate's own hold**: 1.5 would clip Fable's plate by 0.1 s);
- `now - paidAt >= Handoff.PaidGrace` (0.3: a late answer is seen before the screen goes);
- **no contact for `Handoff.RubGrace` (0.5 s)**: a new `lastContactAt`, set on every frame with `contact` (the finger or
  mouse down on the pet, E or X held), not only `rubbing`, so a resting finger on a phone also holds it.
A player still stroking keeps today's rule (4 s after the last rub). Same `back()` and retry path (:699-711). No plate
shown (FirstHelloBonus off): no cut.
Wiring: RoomView reads `cuddleHandoff` once in `focusPet` (RoomView.lua:1319), cuddle deps (:211-216); init sets
`roomView.cuddleHandoffOn` beside `cuddlePetFirst` (init.client.lua:6943): a table field, no new top-level local.

## 2. "Pet me!" as the reveal card closes; the round toast held

**Today.** Two 2.5 s gates both start when the card's close clears `revealPending` (CoachCards.lua:671 `roomSince`):
- the needs controller's first ready needs `gate.roomFor >= Tips.Settle` (BearNeeds.lua:428, ThingsTips.lua:15 = 2.5);
- then the bubble needs `freeFor >= back`, `back = Needs.Return` (BearNeeds.lua:537, :549; :37 = 2.5).
The "First round cleared" toast is told at `Coach.GardenSettle` (CoachMarks.lua:174 = 2.5) through `beatMayStart`
(CoachCards.lua:212), at one of three sites (:696, :706, :715): the same moment.

**Change (handoff on, the guide on, needHi not closed, and the reveal seen this session).** `Handoff.HiSettle` = 0.3
replaces both 2.5 s for the first ready and the first show of "Pet me!" only (`Handoff.hiWait(on, revealSeen,
hiShown)`). `revealSeen`: the controller saw `gate.revealPending` before its first ready (set in the not-ready branch),
so a rejoin's fresh load keeps 2.5 s. `d.petShown()` and `Needs.Steady` still apply.
**The toast:** the three tell sites become one `self:tellStars(now)`. While `options.holdStars()` is true it sets
`starsPending` and `starsWantedAt` (no `toldStars`), and a check at the top of the step (outside the branch chain, so
`gardenDone` never strands it) tells it later. `Cards.starsHeld(wantedAt, now, pending)` = pending and
`now - wantedAt < Handoff.StarsHold` (6). `pending` = `clientUI.needs:hiPending()`: handoff on, the guide's needHi
open, the petting screen not yet opened since "Pet me!" showed (`d.greeting()`). Released when the petting screen opens,
or at 6 s. Not `Rail.quiet` (it holds every new line, and order4 owns a spell).

## 3. The untapped egg opens itself

**Today.** `Ritual.new(V2.Crack.stops, os.clock, V2.Crack.auto)` (FirstHatchStory.lua:527); `V2.Crack` auto = 7 s per
stop, three stops (OnboardV2.lua:661-662; `handAfter` 3 s); `Ritual:hold` releases each stop after 7 s
(CrackRitual.lua:47-55). Untouched: about 7 + 7 + 7 + 1 s = the measured 22 s (`V2.longest`, OnboardV2.lua:726).

**Change.** `Ritual.new(stops, clock, auto, {through=true})`: when a stop is released by its own clock **and
`taps == 0`**, every stop is released, so the egg plays tap 1, 2 and 3 at the clock's pace and pops (about 8.3 s from
the crack's start). Any tap first: today's 3-tap crack, untouched (a later untapped stop still waits 7 s). The hand at
3 s stays. Passed only when `Handoff.session()` and not `self.replaying`. HatchCinematic's ritual (:652) never passes it.
Optional measure: a beat `EggOpenedAlone` (Onboard.Beats + FirstSession.V4Beats as a non-chain beat, no new event name).

## 4. The stork (note only, Fable's lane)

The first-session flight is 5.0 s: `V2.Stork` glide 2.0, hover 3.1, release 3.7, **total 5.0**, skipAt 0.5
(OnboardV2.lua:385-397); the leave beats `V2.Leave` clacks .12/.34, nod .55, fly .75 after release (:471); the camera
beats `V2.StorkCam` pushAt 1.1, closeAt 1.9, thanksFor .75, thanksBlend .35 (:483-490). All absolute seconds: a 3 s stork
is **not one line today**. Proposal for that slice: `V2.Stork.pace` (1 today), and `t = self.since * pace` at
FirstHatchStory.lua:368 (stepStork) and :501 (`storkCamera`); 5/3 gives 3 s (wings and sounds scale; Skip stays on the
real clock). Reduced Motion is already about 1.9 s (:446-478).

## Edge cases

| Case | Expected |
|---|---|
| Switch off | today's constants everywhere; specs pin it |
| petfirst off | cut 1 inert (the 3 s heart and its 0.8 s close); cuts 2 and 3 apply |
| Reduced Motion | same timings; the exit's ease is today's |
| Rejoin before the hello | `revealSeen` false: "Pet me!" at 2.5 s; no toast hold beyond 6 s |
| Rejoin past the hello / paid save | no instant visit, needHi closed: nothing changes |
| Rejoin with the starter receipt pending | the story replays the crack: through applies |
| order4 / gifthere | after the hat / after the screen: untouched |
| Phone | the contact guard covers a resting finger; HiSettle gated on a drawn pet |
| Never paid (saving pill) | no handoff close; today's idle rule |

## Specs

New `scripts/Retention5.spec.lua` (client, offline: add "Retention5" to the CLIENT list, run_dash_server_specs.py:330,
and "OnboardHandoff.lua" to the module list near :421; Studio copy in ZZSpecs):
- the switch: in Features/Attributes/Keys, default off, `/onboard handoff` parses, `all` includes it, session capture;
- `petCloseDue`: off false; at 1.59 false, 1.6 true; contact 0.4 s ago false; unpaid false; paid 0.2 s ago false;
  not instant false;
- `hiWait`: off 2.5/2.5; on with the reveal 0.3; not revealSeen 2.5; after the first show 2.5 (Needs.Return);
- `starsHeld`: off never; pending false releases; 6 s caps; the deferred tell fires once after `gardenDone`;
- Ritual `through`: no taps, all stops pass after one auto; one tap, then today's per-stop 7 s; no option unchanged.
**CoachMask.spec.lua:209 asserts petfirst/gifthere are the last two Features**: update it for `handoff` (append last).

## Risks

- Cut 2 re-opens beta 61 row 5 (a show, a gap, a show) while the story Bear hands over (V2.Stand up to 2 s). Steady
  rides short breaks; Studio check on the phone view; fallback HiSettle 1.0.
- Fable's calls: the 1.6 s close; the toast over the opening petting screen ("until it closes" is one condition).

## Revised after the architect review (2026-12-09, GO WITH CHANGES)

| Original | Revised (reason) |
|---|---|
| Cut 1 closes after 0.5 s with no `contact` | `lastContactAt` also counts `focus.pointer ~= nil or held`: `contactValid()` drops 0.8 s after a finger stops moving (PetFocusUI.lua:429-433, :513, :767), so a resting finger would have been closed on |
| `Handoff.session()` captured on its first call | Capture at `Story:toCrack` or the needs' first ready (the Onboard.lua:286 warning); evaluate `session()` last in every condition, since CoachCards `holdStars`/`hiPending` and BearNeeds `hiWait` run every frame from boot, before the config loads, and a first read would lock the session off. Specs reset the capture |
| Only CoachMask.spec.lua:209 pins the Onboard list | Also OnboardGuard.spec.lua:235 (order3 = `#Features-2`) |
| Cut 2: a 0.3 s wait after the card (1.0 s fallback) | **Gate on the hand-off, not a timer:** no first show while `story:handing()` (the garden Bear stays invisible up to 2 s, `V2.Stand.wait`, while `petPart()` already finds it), then 0.3 s. The timer would bring back beta 37 note 1 (bubble over an invisible Bear) or the beta 61 show-gap-show |
| The toast held through a plain deferral | CoachCards.lua:713: `starsWantedAt = starsWantedAt or now` and the branch adds `not starsPending`, or it fires every frame, resets the 6 s cap and blocks the arrival, quest and park branches below it. The deferred tell sits after the `cardOpen` early return (:640-645) |
| Toast released when the petting screen opens | Released when the petting screen **closes** (or the 6 s cap), so "+14" never stacks on "First hello! +3" (Fable may revisit) |
| New `plateAt` | Reuse `helloUntil` (PetCuddleUI.lua:433) |
| `EggOpenedAlone` optional, client-only | **Required**, a V4 beat on the server too (FirstSession.lua:88 V4Beats), in `v4Timer` (:101) so LeftAt isn't skewed: the 8 s auto-open otherwise lowers the EggTapped rate for no real reason |
| Paths | PetCuddle.lua and CoachMarks.lua are in src/shared; compile-check init.client.lua after any new closure (200-register limit) |
