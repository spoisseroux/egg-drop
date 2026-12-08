# Slice 3, fixes 3 to 6: render review

Fable, 2026-12-08. Twelve phone frames (17 to 28), iPhone 17 Pro landscape, Studio. No sound, no Reduced Motion, one camera heading.

## Verdict: go for the beta publish

Nothing here blocks. Three small fixes follow in the next beta build.

## The four fixes

- **Fix 3, heart: pass.** Full and pink at 0.15 s and 0.3 s (17, 18). At rest it shows a clear pink base under a pale top (19, 20). The old clip (21) reads as an empty white heart, so the remap was needed.
- **Fix 4, Hatch eggs timing and prompt: pass, can't tell on the dial.** The machine stands clear in 25 and 26, the screen is up at 1.55 s with the free Outfit Egg selected (27), and no prompt plate shows in 22 to 26. It returns in 28. The dial turn is not visible in any frame.
- **Fix 5, hop ring: pass on the close and the opening, fix on the start.** 23 and 24 are a real ring hugging the player; 25 is solid and 26 fades as asked. In 22 the 6-stud ring fills the screen's height, its top dots run under the top bar, and it reads as confetti.
- **Fix 6, hint: pass.** "Touch Bear!" fades at 0.15 s and is gone by 0.3 s (17, 18). "Keep rubbing!" is at full opacity at 1.0 s and 2.5 s (19, 20).

## The area-mapped heart

Right, for every visit. A heart holds little in its tip, so a fifth of the heart is about two fifths of its height. The pink you see now equals the progress. Keep fill^0.6 and the 12% to 91% band everywhere. One frame of a normal visit at 50% on the beta will confirm it.

## New fixes, in priority order

1. **The move shows through the white (23).** The machine area is already visible at about 0.4 white, before the peak in 24. If the frame times are right, the cut is seen. Bring the white to 0.83 by 0.50 s, hold it to 0.62 s, move the player at 0.56 s, then clear over 0.3 s.
2. **Ring start on a phone (22).** Cap the start radius at 35% of the screen's height, or 6 studs, whichever is smaller. No dot may start above the top bar.
3. **Hint size on a phone (19, 20).** "Keep rubbing!" is about 10 px. Make it 14 px ExtraBold, pill height 32 px.

## Can't tell, capture on the beta

- **The Bear at the landing (25, 26).** I can't find it on the phone. White on white tile, or out of shot. One frame at 0.75 s with the Bear pointed out.
- The dial turn at 0.8 s to 1.2 s: a short clip.
- `spin_whoosh` at 0.3 and `bear_boop` at 0.4, by ear.
- Reduced Motion, and two other camera headings.

## Note

28: two plates stack over the player after the shop closes ("Open the egg machine!" and "Egg machine / Free egg!"). They say the same thing. Not in this slice; show one.
