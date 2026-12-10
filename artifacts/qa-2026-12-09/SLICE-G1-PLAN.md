# Garden slice G1: mine / come / size (plan)

Spencer's notes 3, 4, 5 (`FEEDBACK.md` 2026-12-09); Fable's design `LIVING-GARDEN-DESIGN.md` sections 2-4. Beta first, every part behind its own switch, default off until checked.

## Goal

On the beta, with the switches on:
- the player picks out their own pet at a glance;
- the pet is bigger on screen and the camera keeps it in frame;
- the pet comes to the player when called, when the player stands still, and on arrival.

## What exists (code map, 2026-12-09)

**Drawing and movement**
- The pet is drawn client-side: `PetFactory.create` (hard 0.72, `PetFactory.lua:8`) feeds `GardenPetVisual.new`.
- Scale is baked into every part at build time (`GardenPetVisual.lua:51,119,206`). Nothing rescales live.
- Movement is decided on the server (`GardenState:decide` :321-425) and sent as the `Snapshot` attribute. The client samples it in `PetFollow.activity`.

**Already in place**
- Only your own pet gets `ownerPosition`, so only yours looks at you (`RoomView.lua:354`). Nothing new is needed for "only yours looks at you".
- Owner-still sit exists client-side: 6 s within 8 studs makes the pet sit **in place** (`PetSitPose.fromOwner`). A dozy face shows at 20 s and a sleepy face at 23 s.
- Lead "back" runs the pet to about 5 studs from the player (`GardenState:leadBack`, `init.server.lua:1940-1967`).
- `PetTrail` has an off-screen edge chip (`PetTrail.lua:113-126,207-220`) with `Active=false`.
- Heart sprite: `PetAffection.BondHeartImage`. Bond colour: `Affection.bondColor(secondary)`.
- No pet name plates in the garden, by rule (`RoomView.lua:376`).

**Cameras**
- `CameraClamp` runs at Camera+2 on a Custom camera.
- `ModalCursor` runs at Camera+1.
- Dash and deck take the camera Scriptable.

**Poses**
- The pose modules scale by `worldScale/.72`: ParkPetPose, DashPose, DashStage, PetCooPose and GardenPetVisual:383.

## Changes

### 1. `pet_scale` knob (shared `PetScale.lua`, server `PetScaleConfig.lua`)

- Copies the PlayerScale pattern:
  - workspace attribute `PetScale`;
  - ConfigService `pet_scale`;
  - owner chat `/petscale <x|clear>` (beta and Studio only);
  - FeatureFlags ceiling `PetScale`;
  - range 0.8 to 1.6, as a multiplier on 0.72.
- **Default 1 (today's size).** Spencer's pick is "try 0.85"; Fable's 0.85 means 0.85 of authored size, which is 0.85/0.72 = 1.18 as a multiplier. On the beta we try 1.18 first, then 1.39 (authored 1.0).
- `PetFactory.create` multiplies its 0.72 by `PetScale.value()`. That covers your pet and other players' pets (RoomCompanions), so everyone is the same size.
- When the attribute changes, RoomView and RoomCompanions rebuild the visual through the existing `showPet` path. This is a deliberate pop; the knob is for testing and rarely changes in play.
- Poses already convert by `worldScale/.72`, so park, dash and co-op poses keep their proportions. Fable's "ease back to authored scale on gear" is **not** in G1.
  - In Studio I check each park gear piece, the dash and the cuddle hold at 1.18.
  - If one clips, that mode rebuilds at 0.72 while it runs. This is the fallback; the trigger is listed under risks.
- Click target (`PetClickTarget`) and the need-bubble anchors use rig bounds, so they follow the size.

### 2. Mine marker (`PetMineMarker.lua`, switch `alive_mine`)

- A small BillboardGui over your own pet only:
  - the bond heart in `Affection.bondColor(secondary)`, no name (Spencer: no labels, and garden pets have no name tags);
  - anchored like NeedBubble (top of the rig bounds plus a lift).
- About 22 px tall. It grows to about 32 px over 0.25 s when any other pet (another player's, or a guest later) is within 15 studs.
- Hidden whenever the need bubble is showing (so the two never overlap), while the pet is held or in a focus view, and during the dash or the deck.
- Fable reviews the render (size, colour, the gap above the head, night).

### 3. Come to you (switch `alive_come`)

**3a. Call**
- A whistle button sits in the HUD next to the existing chips (Fable picks the spot and icon). The edge chip becomes tappable (`Active=true`) and calls too.
- The client sends `GardenIntent {kind="call"}`. The server:
  - rate-limits it to once per 1.5 s;
  - ignores it while the pet is held, leading, in the dash or in a care pose;
  - runs `leadBack`'s path at Catchup speed to a "feet" spot 2.2 studs in front of the player, facing them;
  - marks the snapshot `called=true` until the pet arrives or 4 s pass.
- On the client:
  - two rising notes (Fable's audio; placeholder: the existing hello chirp pitched up twice);
  - ears up;
  - on arrival, a skid with a dust puff (the existing landing puff), a one-second ground ring flash, and a light haptic tick (where supported).

**3b. Stand still**
- The server tracks owner stillness itself: root moved less than 1 stud over 6 s, not seated, not in deck, dash or park.
- After 6 s, an idle pet walks (Walk speed) to the feet spot and sits facing the player. The existing client `Sit.fromOwner` takes over, with the dozy face at 20 s.
- Moving cancels it, and the normal follow resumes.
- The existing in-place sit stays as the fallback with the switch off.

**3c. Arrival**
- On the first spawn of a session (not a fresh save's first session, which onboarding owns), the server places the pet 12 studs ahead of the player, on walkable ground found with the existing safe-spot check. It runs to them at Catchup speed with the arrival hop.
- No camera takeover in G1, since `WorldFeel.arrival` already frames the join. Fable's 1.5 s pet shot is deferred to the Days-together arrival.

### 4. Pet-weighted camera (`PetCamera.lua`, switch `alive_petcam`)

- A RenderStep at Camera+0.5, before CameraClamp, so clamp sees the final spot. Custom camera only. Off in focus, dash, deck, first-person, or when the pet is more than 20 studs away.
- It translates the camera, without rotating it, by 35% of (pet - player) projected onto the camera's right and up axes. The shift is capped at 3 studs, with a 0.4 studs drop, and smoothed with a 0.35 s critically damped spring. It does not change zoom.
- The default camera recomputes from the subject every frame, so the translation does not build up.
- Reduced Motion: off.
- Motion-sickness check on the phone view: walk, turn and jump with the pet beside, behind, and in front.

## Switches

- `alive_mine`, `alive_come`, `alive_petcam`: Alive features, listed in `Defaults=false`.
- FeatureFlags ceilings `AliveMine`, `AliveCome`, `AlivePetcam`.
- `/alive <f> on|off|clear` on the beta.
- `pet_scale`: its own knob (above).
- Live gets none of this until Spencer says so.

## Edge cases

| Case | Expected |
|---|---|
| Call while the pet is held, cuddled, leading or in the dash | Ignored, no sound |
| Call spam | Once per 1.5 s; extra taps are a no-op with no sound |
| Stand still on the deck, the park gear or the hatch machine | No walk-over (not "idle") |
| Fresh save, first session | No arrival run; stand-still and call only after the first petting is saved (onboarding guard) |
| Feet spot inside a wall or off the island | Use the existing catch-up safe-spot test; else stay at the follow anchor |
| `pet_scale` changed mid-cuddle or mid-dash | The rebuild waits until the pose ends |
| Other players' pets | Same scale; no heart; they don't come to you |
| Marker and need bubble at once | Bubble wins; the heart hides |
| Night, Aero look | Heart readable (Fable review) |

## Not in this slice

- Fable's scale ease on gear (only if the check fails).
- The 1.5 s arrival pet shot.
- Guests: the heart's 15-stud grow already counts them.
- Growth stages and cute moments.
- The whistle's final sound (Fable owns audio; a placeholder ships).

## Tests

**Offline specs (`scripts/GardenG1.spec.lua`, `GardenG1Server.spec.lua`):**
- PetScale `resolve` and `parse`.
- Call gating: held, dash and rate limit.
- Stillness detector: 6 s, moving resets, seated or deck excluded.
- Feet spot plus the safe-spot fallback.
- Marker grow at 15 studs, and hidden with a bubble.
- PetCamera offset math: cap, projection, zero past 20 studs.
- Arrival skipped on the first session.

**Studio, beta place, phone view:**
- the heart over yours only;
- a second pet (a test companion) within 15 studs grows it;
- call from the button and from the edge chip;
- stand still 6 s;
- rejoin for the arrival;
- `/petscale 1.18`, with park gear, dash and cuddle checked;
- camera on and off;
- console clean.

**Fable render review:** heart, whistle button, scale 1.18 vs 1.39 against the player, camera feel.

## Risks

- Scale has broken poses before (`COMPANION-SCALE-REVIEW.md`). The worldScale conversion should hold, and the Studio check is the gate.
- Two camera writers. PetCamera must not fight CameraClamp or ModalCursor; the order is pinned in a spec.
- The server stillness check adds per-player work in `decide`. It's one position sample per tick, which is cheap.
- init.client.lua is at the 200-register limit. New wiring goes into RoomView and its own modules, never new top-level locals in init.

## Revised after the architect review (2026-12-09, GO WITH CHANGES)

| Plan said | Revised | Why (review) |
|---|---|---|
| Call runs `leadBack`'s path at Catchup speed | No `leadBack`. A **come anchor** in `decide`'s Room branch (after catchUp/toy/pair) replaces `input.anchor` wherever it is used (`:397`, leash); `transition` already runs at CatchupSpeed past 4 studs with `resolveTarget` floors. Feet spot computed in `gardenInput` via `groundAnchor`/`petAnchor` (`init.server.lua:338,614`). While the owner moves, the call targets the normal follow anchor; the feet spot only once still | `GardenState:159-164` releases any non-follow pet when the owner moves; leadBack needs lead points |
| Server stillness detector, new | Reuse: record `ownerStillSince` where `lastOwner` resets (`:159`). Skip the 3.5 s wander and the SitEvery settle while a come is pending; one walk-over latched per still spell | The wander fires before 6 s |
| Client `Sit.fromOwner` takes over at the feet | Server ends with a `rest` action `comeSit` (≥4 s) so `Sit.fromActivity` drives every client; `fromOwner` off for your own pet while `alive_come` is on; `LifePet.free` (`LifePet.lua:58`) refuses `comeSit` | Same-moment sit/stand/walk/sit flicker; local snack trot would drag the pet |
| `called=true` in the snapshot | Replicated `action`/`actionId`: `comeRun`, `comeSit` (as `leadRun`) | `called` isn't in `snapshot()` (`:893`) |
| PetCamera RenderStep at Camera+0.5 | The offset lives **inside `CameraClamp:step`** (`CameraClamp.lua:58`): shift CFrame and Focus, then the existing cast | Priorities are integers (collide at 200/201); Poppercam ran already, a 3-stud shift could sit in a prop |
| Edge chip `Active=true` calls | A new `PetCome.lua` (created by RoomView) owns the whistle button and its own edge button reusing `Trail.edge` | The trail chip only lives in the first session and is a Frame |
| Rebuild on `pet_scale` change via showPet | Rebuild deferred until out of focus, care, dash, deck and park; RoomCompanions adds the scale to its rebuild key; `FirstHatchStory.lua:719`'s .72 uses the knob too | showPet drops focus (`RoomView:537`); RoomCompanions has no showPet; the first-hatch pet would pop in size |
| Studio scale check: park gear, dash, cuddle | Plus care-bay docks and nooks (equipment doesn't scale; `KeepOut.Clearance=.6`) | |
| Guards | Call and walk-over also skip `standUntil` (first-hatch stand), `actor.lead` (incl. GiftBearRun), Focus and Board modes; seated and at-the-machine need new input flags; the arrival run latches per session **on the board**, not per actor (`characterId` changes on respawn) | |
| FeatureFlags ceilings keep live safe | `Places.on` includes Live; live safety = `Alive.Defaults` mine/come/petcam false and `PetScale.Default` 1, pinned by a spec | |
| Call intent | `kind=="call"` handled in `init.server.lua:1689` before the focus-only early return, through a new garden method | |
