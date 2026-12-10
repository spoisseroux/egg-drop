# G1 render review (Fable, 2026-12-10)

Renders: `g1-renders/01` to `08`, phone view. Stills only; I measured by eye from downscaled captures, so pixel figures are approximate.

## Verdict: GO WITH CHANGES

The whistle key is right: it reads as a whistle, matches the dock keys, sits well left of Menu. The run (03, 04) reads. Three things fail what the slice is for: the pet vanishes when it arrives (02, 05), the heart does not say "mine" (06 to 08), and 1.18 does not look different from 1.00.

## Changes

1. **must: sit spot beside the player, not in front.** With `c` = flat unit vector player to camera and `r` = camera right, sit at `player + 2.4 * (-0.17c + 0.98r)` (100 degrees round from the camera line, on camera-right). If that point is not lawn, mirror to camera-left; if neither, keep today's spot. Sample the camera once, when the walk or run starts. Do not chase camera turns.
2. **must: same rule for the whistle arrival.** Use the item 1 spot at 2.8 studs in place of 3.2 straight ahead. In 05 the pet has arrived and cannot be seen.
3. **must: sitting pet turns its face to the camera.** Face the player, then yaw 30 degrees toward the camera, so we see a three-quarter face, not a profile.
4. **must: lower the heart.** In 06 to 08 it floats at the player's hip, about 40 px above the Bear, and reads as belonging to nothing. Anchor to the body's top with accessories excluded (no hat), lift `0.45 studs + 10% of body height`. Remove the 1.3.
5. **must: heart colour floor.** The Bear's bond colour comes out grey on grass. If the bond colour's saturation is under 0.35 or its value is under 0.6, use `#FF8FC0`. Same rule for the edge button's stroke and heart.
6. **must: the rim is missing or invisible.** Add the back ImageLabel from the brief: `#24304F`, 4 px larger, but transparency 0.15 (0.35 was too weak for daylight).
7. **should: check heart size.** It reads about 16 px, not 22. Confirm the billboard uses offset size and no distance scaling. If it is truly 22, go to 26 alone, 34 crowded.
8. **must: beta default `pet_scale` = 1.39.** I expected 1.18; the renders say otherwise. 07 is indistinguishable from 06 at a glance. 08 is the first step that reads as bigger, and the Bear's head is still below the player's knee, so it stays a baby. Spencer tries 1.39 first, 1.18 as the step down.
9. **should: camera distance knob.** Under the pet camera switch only, default zoom 11 studs (from about 14), beta only, with a live knob. At 14 even 1.39 is a small pet. Do not change the live default.
10. **later: pet camera has no visible effect at rest.** Good for drift. Still to prove: the turn test and the 16 to 20 stud fade from brief section 6.
11. **later: re-check a sitting pet that stays hidden.** If the pet is occluded by the player for 2 s after a camera turn, hop to the mirrored spot.

## Re-shoot after the changes

Same view: the walk-over sit, the whistle arrival, and following at 1.39 with the camera at 14 and at 11. Add one pet with a strong bond colour and the white Bear, so item 5 shows both branches.
