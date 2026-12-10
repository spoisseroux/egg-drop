# G1 look and sound brief (Fable, 2026-12-10)

For Opus. Covers `PetMineMarker.lua`, `PetCome.lua`, `PetCamera.lua`. One idea ties it together: **the bond heart means "mine"** over the pet, on the edge button, and in the ring colour. No names anywhere.

## 1. Whistle button

- **Icon:** no image in the repo fits. Draw it like the dock glyphs (`Art.frame`, "text" colour, a 24 px `DockGlyph`), replacing "♪♪":
  - Body: 14x14 circle, 2 px stroke, no fill, at (1,9).
  - Mouthpiece: 11x6 bar, corner 2, filled, at (12,9).
  - Pea: 4x4 dot in the body's centre.
  - Two ticks over the body: 2x5 bars, corner 1, at (4,1) rotated -25 and (10,0) rotated 15.
- **Size:** 48 px key, 24 px glyph, on phone (750x381) and desktop. Same as the dock keys.
- **Place:** as built, left of Menu, 8 px gap, same row.
- **Pressed:** `Kit.pressScale(glyph,on,Kit.PressScale.round)` as Menu and Deck do. On a sent call the two ticks turn `#FF8FC0` for 0.3 s.
- **Cooldown (1.5 s):** glyph at 0.55 transparency and `AutoButtonColor=false`; over the last 0.2 s it returns to 0 with a 1.08 to 1 scale. No ring, no number.

## 2. Edge button

The first-session chip is a 36 px cream disc with a pink paw. This one differs in every part:

- 44 px disc in the dock's panel colour (`Art.bind` "panel", `dockTransparency`).
- 2 px `UIStroke` in the pet's bond colour (`Affection.bondColor(secondary)`).
- Centre: `PetAffection.BondHeartImage` (78220417355081), 22 px, bond colour. No paw.
- Pointer: the 10 px diamond, bond colour, ZIndex under the disc.
- On appearing: scale 1.12 to 1 over 0.25 s, once. No loop. Reduced Motion: none.
- Hidden while the trail chip shows.

## 3. Heart

- **Size:** 22 px alone, 32 px crowded. Keep 0.25 s.
- **Lift:** keep 0.55 studs + 10% of height. Re-check at scale 1.18.
- **Readability:** a second ImageLabel behind it, same image, `#24304F`, 4 px larger, transparency 0.35, sharing the fade. This is the rim for daylight and the pale Aero sky. `LightInfluence=0` and `AlwaysOnTop` cover night.
- **Idle:** bob of 0.08 studs, 2.4 s sine, on the anchor height. Off under Reduced Motion.
- **Show:** fade 0.2 s with scale 0.6 to 1 (Back, Out). **Hide:** fade 0.2 s, no scale.
- **On a call:** one pop to 1.25x over 0.12 s, back over 0.2 s.

## 4. Sound

The whistle is the player's voice, so it must not be the pet's chirp.

- **Call:** `count_blip` (108647439201867), twice: pitch 1.0 at 0 s, 1.335 at 0.13 s (a fourth up), volume 0.30.
- **Answer:** the pet's own cue (`pet`, 104178433438245), pitch 1.12, volume 0.26, when its action becomes `comeRun`. A refused call gets no answer.
- **Arrival:** `land` (114394270790206), pitch 1.3, volume 0.22, with the puff. Haptic `land` stays.
- I cannot hear these. If `count_blip` is not tonal, keep the chirp placeholder at 1.19 and 1.59.
- **Later, new asset:** a breathy two-note whistle, G5 to C6, 0.35 s, soft attack, tail under 0.15 s.

## 5. Scale test

Phone view 750x381, default zoom, day. At 1.0, 1.18 and 1.39 take:

1. Pet sitting at the feet, facing the camera, whole player in frame.
2. Walking, pet following.
3. Beside a second pet and the nest.
4. In a care dock and a nook.
5. Cuddle hold.
6. Night, at the size we keep.

Pass:
- Pet at least 40 px tall in shot 1.
- Its head top no higher than the player's hip (it still reads as a baby).
- Heart and need bubble clear of the head.
- No clipping in shots 4 and 5.

I expect 1.18 to ship. 1.39 only if 1.18 misses 40 px.

## 6. Camera

Pass, on the phone view:
- Player and pet both still: no visible drift.
- Pet hops and gait bob do not move the camera (use the un-animated origin).
- A full camera turn with the pet 10 studs beside: the player stays between 30% and 70% of screen width.
- No pop as the pet crosses 20 studs: fade the share from 16 to 20.
- The pet at the feet is never under the thumbstick or the dock.
- 60 s of walk, turn and jump with nothing noticed.

If any fails, try Share 0.25 and Cap 2 first.
