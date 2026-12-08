# Slice 4: R5 order4 split + the Favourite prompt (plan)

Opus (Sol), 2026-12-08. Source: SCOPE.md R5 and its review table row "R5 split"; RESEARCH.md items B and E. Decision on
record: "tuck before the deck". Beta first; the split's live share is a later call.

## Goal

A new player arms the tomorrow hook (the Bonus Egg tucked) before the deck tour, where sessions end, and is asked once to
Favourite the game. Measure: "Bonus Egg tucked" from 27% to over 45% in the order4 arm; the Favourite result rate; D1 by
arm over two weeks.

order4 = pet -> first gift (hat) -> **Bonus Egg card, "Tuck it in"** (camera cut to the nest, the tuck plays) -> toast
"Sweet dreams! Come back tomorrow to hatch it." -> **Favourite line, then Roblox's prompt** -> deck tour ("Let's learn
to play!") -> stamp book -> "Tutorial complete!". order3 (today) = pet -> gift -> deck tour -> tuck -> Bonus Egg card
(after) -> stamp book.

## Changes

### 1. The switch and the arm (shared + server)
- `Onboard.lua`: feature `order4`, key `onboard_order4`, **its own share parser** `Onboard.share(raw)` -> 0..1 (number
  0..1; 1 < n <= 100 read as percent; true -> 1; false, nil, junk -> 0). Never through `resolve` (any non-boolean there
  reads as on). Default **0 (everyone control)**. OnboardConfig takes the number through AliveConfig's `accept` hook (as
  WelcomeSimConfig:67). `/onboard order4 on|off|clear` (beta/Studio) overrides the share to 1/0/config.
- `Onboard.pickArm(userId, share)`: pure, a salted hash (`"r5-2026-12"`) of the userId to [0,1); < share -> "order4",
  else "order3". Same user, same arm, every server.
- **Saved**: `state.onboardArm` ("order4" | "order3"; nil = not picked). Picked once in HatchProgress acquire **before
  the teach backfill (:408)**, only when `order3On()` and the save is **new** (no teach bits, no hello, no gift). A save
  with any progress gets "order3" (never switched mid-course). If OnboardConfig hasn't loaded at acquire, the pick waits:
  `armFor(handle)` picks at the first read after the load, as long as the save has not reached the divergence point
  (the first gift opened); past it, "order3".
- `Onboard.order4For(state)` = `state.onboardArm == "order4" and order3On()`. order4 builds on order3: every
  `order3On()` site stays as it is.
- Published per player as the board folder attribute `OnboardArm` (as `OwnedPets` / `Mode`); the client reads it.
- `valid()` (HatchProgress:272) accepts the field; the public snapshot carries it.

### 2. The sequence where it differs (only these sites)
| Site | order3 today | order4 |
|---|---|---|
| `BearNeeds.available` needNest (:111) | waits for the deck tour | waits only for the first gift seen (or none coming), not the tour |
| `GiftChain` deck step (:293-298, headline :339, locked :370) | after the gift | after the tuck (`tucked` or `tuckWaived`) |
| `TeachLessons.ready("deck")` (:157) | after the Outfit seen | the same **and** tucked (or waived) |
| `OnboardGuard` ladder | `Ladder3` hi, tour, tuck, stamp, allset | `Ladder4` hi, tuck, tour, stamp, allset (`ctx.order4`); TuckAfter's 5-minute waiver unchanged |
| the Bonus Egg card | `explain` after the tuck (init.client:6763) | **before** the tuck, with the button; after the tuck, no card (`bonusEgg` already marked) |
- Server context builders (`guardOnboarding` init.server:2417, `giftContext` HatchProgress:1426) add `order4` from the
  save's arm.

### 3. The Bonus Egg card with "Tuck it in" (client, new UI: Fable look)
- After the hat reveal closes and the garden is free (no menu, Mode Room), once: a small card over the garden, title "A
  second egg!", line "It hatches while you're away.", one button "Tuck it in". Marks `bonusEgg` on show.
- The button: `NestClient:tuckFromChip()` (sends "tuck" from anywhere; the server never checks distance) and a **camera
  cut to the nest** for the tuck: Scriptable camera framing the nest for 1.6 s (the blanket unrolls), then back to
  Custom. Reduced Motion: a plain cut, no tween. Any open modal or a Mode change ends it and restores the camera.
- Closing the card without the button (X, or the deck opening): the existing lead ("Tuck the egg in!", NestLead, the
  parked chip "Tuck it in") carries on; the guard's waiver covers a stall.
- The tuck's toast (the existing `celebrate`) then the Favourite step.

### 4. The Favourite prompt (client + one server event)
- New `FavPrompt.lua`: order4 only, once per save on **teachMask bit 25 `favAsked`** (bits 25-30 are free; coachMask is
  full). Marked when shown, before the prompt, so it can never repeat.
- After the tuck toast (1.5 s), garden free: a toast with Fable's line "Favourite the game to find your egg tomorrow.",
  then `pcall(AvatarEditorService.PromptSetFavorite, AES, game.PlaceId, Enum.AvatarItemType.Asset, true)`. Roblox
  documents the method for avatar items; the place-id use is widely used but unofficial, so every call is pcall'd and a
  failure just skips. `PromptSetFavoriteCompleted` -> remote -> custom event `FavPrompt` (field: result). **No reward**
  for favouriting, ever.
- Then the chain's deck step ("Let's learn to play!").

### 5. The funnel
- `FirstSession.v4Arm(state)`: the save's arm ("order4" | "order3") or "base"; per player now (was global).
  CustomField01 of every V4 beat and LeftAt uses it.
- Return already uses its three fields; a second event `ReturnArm` (value away hours, fields {bucket, arm, waiting}) for
  saves with an arm, logged next to Return.
- `DeckLessonDone` custom event (the deck lesson's place depends on the arm, so it is out of the chain), field: arm.

## Edge cases
| Case | Expected |
|---|---|
| Config not loaded at acquire | arm picked at the first read after load if before the first gift; else "order3" |
| Existing mid-course save | "order3", unchanged course |
| Veteran save (course done) | arm "order3" (or nil), nothing shows |
| order3 switched off globally | order4For false: the base order, whatever the arm |
| Card's button with the egg not ready to tuck (none drawn, already tucked) | `tuckFromChip` false: the card closes, the lead carries on |
| Player leaves between the tuck and the deck | next join: the deck step next (tucked is saved); favAsked if shown |
| PromptSetFavorite errors (Studio, unsupported) | skipped, `FavPrompt` result "error", course continues |
| Favourite card under another modal | waits for the garden free, up to 10 s, then skips (bit stays unset: tries at the next free moment this session) |
| giftHere off (no hop) | the card shows where the player is; the camera cut frames the nest anyway |
| Reduced Motion | camera cut without tween |
| Guard: order4 player stalls on tuck 5 min | the existing TuckAfter waiver, then the tour |

## Not this slice
- The stork bringing two eggs (Fable animation): needs its asset; the nest already holds the egg.
- Notifications opt-in (slice 8). The live share (a later call; live stays 0 until the beta run passes).

## Test plan
- Unit (offline + Studio specs, new `Retention4.spec.lua`): share parser cases; pickArm stable and split near the share
  over 10 000 ids; acquire picks only for new saves and before backfill; late pick after config load and refusal past the
  gift; order4For needs order3; needNest/deck/TeachLessons/Guard Ladder4 ordering per arm; order3 and base unchanged
  (the existing specs pass untouched); FavPrompt once per save, marked before the prompt, pcall failure path; v4Arm per
  save; ReturnArm fields.
- Studio, phone viewport, fresh save, `/onboard order4 on` + petfirst + gifthere: pet -> hop -> hat -> card -> Tuck it in
  (camera cut, the blanket) -> toast -> Favourite line (prompt errors in Studio: logged) -> "Let's learn to play!" ->
  deck tour -> stamp book -> all set. Then order4 off: today's order exactly. Board attribute and `FavPrompt` /
  `ReturnArm` in the console.
- Fable: render review of the card, the camera cut and the Favourite line.

## Risks
- The most-touched code in the game: two orders alive at once. Mitigation: order4 only changes the five sites above;
  everything else reads order3.
- The pick timing against the async config load.
- PromptSetFavorite on a place id is unofficial: it can stop working without notice.
- New strings: translations sync before publish.

## Revised after the architect review (2026-12-08) and Fable's brief (SLICE4-BRIEF.md)

| Original | Revised (reason) |
|---|---|
| Arm picked at acquire, late pick until the first gift | **Picked and saved inside the hello transaction** (needHi / the first `lastPetAward`): both arms are identical up to it, the config has always loaded by then, and the lease makes the write single. No acquire pick, no `armFor`. A nil arm means "not yet": order4-only steps wait, they never fall back to order3 mid-course. |
| Backfill reads `order3On()` | `order3 = Onboard.order3On() or state.onboardArm ~= nil` (HatchProgress:408): a rejoin during a config reload would otherwise run `chainPastTuck` (TeachMarks:280) and waive an order4 tuck for good. |
| Ladder4 = hi, tuck, tour, stamp, allset | **The tuck clock starts only once the Outfit is granted (or none can come)**: TuckAfter (300 s) would otherwise count the walk, crank and reveal and waive the tuck before the card shows. |
| Guard context built at one site | **One helper builds the guard context** for all four sites (init.server:1923 LeadParked, :2417 guardOnboarding, :2965 park:tour/stamp, HatchProgress:1426 giftContext), each with `order4` from the save. |
| TeachLessons deck gate added below | The order4 tuck check goes **first**, above the `outfitSeen` / dress / `asked.deck` early return (:154). |
| Client reads the board attribute | **The arm rides in the public snapshot** (same message as the state it gates); no board attribute. |
| Camera: Scriptable 1.6 s, then back to Custom | Capture the camera (PetGreetingShot.capture/restore, as leaveDash), lock movement (MovementLock) for the cut, and **give it back only if it is still Scriptable at the CFrame the cut set** (EggMachineClient, DeckCameraLock, RoomView own it otherwise). |
| "Garden free" holds the deck bubble after the prompt | Roblox's prompt is not a menu (`MenuIsOpen`): **FavPrompt holds the chain** itself until PromptSetFavoriteCompleted, an error, or 20 s. |
| FavPrompt / ReturnArm / DeckLessonDone events | **No new event names** (cap of 100, ~54 used + generated): DeckLessonDone already exists as the V4Beat `V4_10_DeckLesson`; the Favourite goes as V4Beat beats (`FavShown`, `FavResult` with the result in a field, the server checks it against a fixed list); the arm already rides CustomField01 of every V4Beat and LeftAt. Return gets no arm this slice (it needs a field; read D1 by arm from V4 cohorts). |
| favAsked "never repeats" | teachMask bit 25, marked on show; can repeat once if the player leaves before the mark flushes (accepted). |
| Copy: "Favourite the game to find your egg tomorrow." / "Come back tomorrow to hatch it." | Fable: **"Favourite the game to find your egg again."**; the tuck toast stays `onbLead.toast` ("Sweet dreams! It hatches in {hours} h."); InfoCards bans "tomorrow" (the nap is {hours} h). |
| The card | Fable: a compact InfoCard (HowItWorks.openInfo), 420x168 phone / 500x208 desktop, the nest egg left, green #43DB5F "Tuck it in", close X, no tap-outside close. Camera 9 studs from the nest on the sign's side, 20 degrees up, FOV 50; in .45 s, hold 1.6 s, out .5 s; Reduced Motion a plain cut. Favourite: a bottom-centre plate 360x48 / 440x56 with a heart, 1.5 s after the tuck toast, 1.8 s before Roblox's prompt. |
