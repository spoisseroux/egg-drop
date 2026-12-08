# Slice 3: Fable's render-review fixes 3 to 6, plan

Source: `SLICE3-RENDER-REVIEW.md` (Fable, 2026-12-05). Spencer: "Fixes 3-6 first" (before slice 4). Beta only, behind the
same Onboard switches (`petfirst` for 3 and 6, `gifthere` for 4 and 5).

## Fix 3: the heart holds full, then rests at 20%

Today (`PetCuddle.step`, instant branch): the touch sets fill 1; at touchAge 0.25 the burst fires and fill drops to
`burstTo` (0.2) with `instant=false`. The UI eases the shown fill toward 1 over 0.25 s (95%), then straight back down, so
full is never seen. After the burst a normal visit drains 0.05/s while idle.

- `C.Instant.hold=.25`. At touchAge 0.25 the burst event fires as today (hearts, chime, `instant=false`; PetFocusUI's
  `instantFirst` unchanged) but the fill stays 1 and `state.holdLeft=.25`.
- `C.step` normal branch: while `holdLeft>0` it counts down (rubbing still adds `rubbed`), no fill change, no burst; at
  0 the fill drops to `burstTo`. This runs before the stage-3 check, so a full heart in its hold never bursts twice.
- An instant visit never drains below `burstTo` (`state.floor=C.Fill.burstTo` set at the burst; the drain clamps to it).
  Normal visits unchanged (floor nil = 0).
- Shown: the UI's ease after the burst is .15 s (as today); full reads by 0.25 s and holds to 0.5 s, 20% by ~0.65 s.
- Visual check: the clip fills from the bottom; the heart image's lowest 20% is its tip. If the render shows 20% as
  empty (padding below the tip), add `Cuddle.HeartBand` and map the clip through the image's visible band. Decided from
  the render, not guessed.

## Fix 4: the Hatch eggs screen at 1.5 s, the dial at 0.8 s, no prompt plate

Today (`GiftHop`): land at 0.6 calls `land()` = `machine:openCrank()`; done(true) at landAt+0.5 (1.1 s) opens the shop.
The TurnEggs ProximityPrompt ("Egg machine / Free egg!") shows over the player from the land until the shop's modal turns
ProximityPromptService off.

- `Hop.T.shop=1.5`, new `Hop.T.nudge=.8`. `Hop.next` gains `"nudge"` once at `landAt+(nudge-dip)` (c.nudged), before
  `"shop"`. `step` calls `d.nudge()` (init: `machine:openCrank()`, the dial's 90 degree turn and clicks, settled by
  ~1.2 s). `land()` no longer cranks.
- The prompt: `d.hidePrompt(on)`. On `start` (the tap): `hidePrompt(true)`. On `finish(false)`: `hidePrompt(false)`. On
  `finish(true)`: kept hidden; `step()` (it runs every frame even idle, throttled to 0.5 s only when the chain is idle)
  releases it once `d.covered()` (ProximityPromptService.Enabled == false: the shop's modal holds the prompts off) or
  `Hop.PromptCap=2` s after the finish. `destroy()` releases it.
- init: `hidePrompt` finds `TurnEggs` (same lookup as `syncPrompt`), stores the server's value on an attribute
  (`GiftHopEnabled`) and sets `Enabled=false` locally; release puts it back only if that attribute is set. A respawn or
  streaming rebuild of the prompt makes a fresh one (enabled), which is fine.

## Fix 5: the hop's ring is a ring, around the player, and it opens at the landing

Today: 10 screen-space 14 px diamonds around the screen centre, 260 to 40 px; the open phase is the white's 0.3 s
clear with the dots fading as they open.

- `Hop.T.ring=12`, dot size 28 px (`Hop.Sparkle=28`).
- Radius in studs: `Hop.RingStuds={wide=6,tight=1}`; `Hop.ring` returns `radius` in studs.
- The controller projects it: `d.anchor()` -> `(Vector2 screen centre, px per stud)` from the character's root
  (`camera:WorldToViewportPoint(root)` and the same for `root + camera.CFrame.RightVector`), or nil (then the screen
  centre and `Hop.PxPerStud=40`). Off-screen or behind the camera: the screen centre.
- Opening ring: `Hop.T.open=.45` s from the land (longer than the white's 0.3 s clear); dots solid for the first half,
  fading over the second; spin as today.
- Sound: `spin_whoosh` at 0.3 at the ask (as today); `bear_boop` at 0.4 at the land (in init's `land`).
- Reduced Motion: no ring (as today).

## Fix 6: the hint

Today: "Touch {pet}!" until the touch; "Rub {pet}!" between the touch and the burst (unless `showLoved` puts "{pet}
loves this!" over it: the head is the Bear's favourite, so a tap on the head shows it at 0.3 s); "Keep rubbing!" from
the burst, held for 1.5 s after the burst, then any rub fades it.

- On the touch, "Touch {pet}!" fades (today's fadeHint).
- `C.Instant.more=.6`: at touchAt+0.6 the hint becomes "Keep rubbing!" at full (rehint). `Cuddle.hintKey(state,touched,
  more)`: the third argument is now "0.6 s since the touch" instead of "burst".
- Held at full until rubbing starts: a pure `Cuddle.hintGone(rubFor)`: the hint fades once the player has rubbed (C.rubbing:
  contact and motion, never a still press) for `Cuddle.MoreRub=.25` s in total after "Keep rubbing!" shows. Else it
  stays until the screen closes.
- `showLoved` waits on an instant visit until "Keep rubbing!" has gone (then the favourite line is the reward for the
  rub, as on any visit).

## Edge cases

| Case | Expected |
|---|---|
| Rubbing through the touch, the burst and the hold | burst once at 0.25; fill held to 0.5; then the normal fill from 0.2; "Keep rubbing!" at 0.6 fades after 0.25 s of rubbing |
| Still press and release (a tap) | full held, rest at 20%, "Keep rubbing!" stays at full until a rub or the 4 s idle close |
| Normal (non-instant) visit | no hold (holdLeft only set by the instant burst), no floor, hint and loved as today |
| Hop refused or no answer | prompt back at once; no nudge |
| Hop lands but the garden is busy (chain no shop) | prompt released after 2 s (covered never true) |
| Hop lands, shop opens | prompt released when ProximityPromptService is off (shop modal); it comes back when the shop closes |
| Character missing or behind the camera during the ring | screen centre, 40 px per stud |
| Reduced Motion | no ring; nudge and the 1.5 s shop as on; plain fade |

## Not in this build

The avatar hiding the Bear under the Pet me and gift bubbles, and the unexplained paw ring (both noted by Fable, not in
3 to 6). "Egg time!" capture, the phone pass, other camera headings and Reduced Motion on a device stay on the list.

## Tests

- Offline: PetCuddle.spec (the burst at 0.25 with fill 1, held to 0.5, then burstTo; the floor holds while idle on an
  instant visit only; a normal visit drains to 0); PetCuddleUI spec (hintKey with `more`, hintGone); Retention3.spec
  (GiftHop: 12 dots, studs radius, open phase 0.45 s, nudge once at landAt+0.2, shop at landAt+0.9, the prompt hidden on
  start, released on fallback, kept on success until covered or the cap).
- Studio: fresh save, `petfirst` and `gifthere` on; frames of the heart at 0.25, 0.45, 0.7; the hint at 0.3, 0.7, 2.5
  (no rub); the hop at 0.45, 0.75, 0.85 (ring), 1.2 (dial, no prompt), 1.55 (shop). Fable reviews the frames.
