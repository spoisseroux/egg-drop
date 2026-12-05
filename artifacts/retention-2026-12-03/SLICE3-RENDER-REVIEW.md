# Slice 3 render review

Fable, 2026-12-05. Twelve desktop Studio frames (1201 x 486), fresh save. No phone frames.

## Verdict: go with fixes

Fixes 1 and 2 land before the beta publish. Fixes 3 to 6 can follow in the next beta build.

## The six checks

1. **First touch: pass on desktop, can't tell on a phone.** The burst starts by 0.3 s and is full at 0.6 s. The full heart is never seen: it is already draining at 0.3 s and empty at 0.6 s. That is my brief's fault. Fix 3.
2. **Plate against hint at 568 x 320: can't tell.** No overlap on desktop (plate at 39% height, hint at 96%). Needs one phone frame after fix 1.
3. **The hop: can't tell on the dip, fix on the Bear.** No frame at the white's peak, so the hidden move is unproven; 08 shows nothing wrong. The Bear is not in the landing shot. Fix 2.
4. **Hatch eggs against the machine's hello: fix.** Fix 4.
5. **"Egg time!" bubble: not captured.** Does not block the beta. Capture it on the beta with `/unlockall` Stars before live.
6. **Reduced Motion: not captured.** Does not block the beta. Blocks live until seen on a device.

## Fixes

1. **Gold plate (02, 03).** It sits 260 px right of the Bear over a bush, dark, with about 9 px text. It reads as a world label and the +3 is missed. Centre it on the screen in the "Pet / Heart" pill's slot (hide that pill for the 1.6 s hold). Text 20 px ExtraBold on a computer, 16 px on a phone. Pop 0 to 1.1 to 1.0 in 0.2 s.
2. **Bear in the landing shot (09).** "3 studs to the player's right" put it behind the globe. Try 3 studs at plus and minus 90 degrees from the player-to-machine line; take the side with a clear ray from the camera. If neither is clear, 3 studs toward the camera, 30 degrees off the line. It must be on screen by 0.7 s.
3. **Heart.** Hold full for 0.25 s before the drop, then rest at 20%, not empty.
4. **Hatch eggs timing (10).** The machine is clear for about 0.3 s before the scrim covers it. Open the screen at 1.5 s, dial nudge at 0.8 s. Hide the "Egg machine / Free egg!" prompt plate from the tap until the screen closes; it covers the player in 08 and 09.
5. **Hop ring (07).** The sparkles are 4 to 6 px dots, scattered, not a ring. Double their size, 12 of them, start radius 6 studs closing to 1. No opening ring shows at the landing (08, 09); add it.
6. **Hint (04).** "Keep rubbing!" is nearly gone at 1.6 s, leaving no instruction until the 4 s close. Hold it at full opacity until rubbing starts or the screen closes. At 0.3 s it reads "Bear loves this!"; show "Keep rubbing!" from 0.6 s.

## Other notes

- 05, 06: the avatar hides the Bear, so both bubbles look like they belong to the player. Step the Bear 2 studs to the camera-visible side when a bubble shows.
- 10: the wallet shows 1,023 Stars on a fresh save. If that is not a test grant, "+3" means nothing.
- 06: an unexplained paw ring on the path, lower left.

## Hop sound

There is no `poof` in the kit. Keep `spin_whoosh` at 0.3 on the way out. Add `bear_boop` at 0.4 on the landing. Neither is heard yet; confirm by ear on the beta.

## Re-check of fixes 1 and 2 (frames 13 to 16)

- **Fix 1, gold plate: pass.** It is centred in the name pill's slot, gold, and readable at 0.45 s and 0.85 s; the pill is back at 1.7 s. Still needs one phone frame for check 2.
- **Fix 2, Bear in the landing shot: pass for the beta.** The Bear is on screen right of the player at 0.75 s. Two things to watch, neither blocking: it is white on white tile and small, so the landing squash and ring (fix 5) matter more now; and only one camera heading was captured with no ray test, so try the hop from two other garden headings on the beta.

Beta publish: go. Fixes 3 to 6 stay for the next beta build.
