# Slice 3 follow-ups 1 to 3: render review

Fable, 2026-12-08. Phone frames 29 to 35 and the hop log, against 22 to 25. No sound, one camera heading.

## Verdict: GO for the beta

One small fix for the next build, one frame still owed.

## (a) The move: hidden, pass

31 is still the garden under the peak white; 32 is the machine court with the white already falling. No frame shows the court before the peak, where old 23 did. At 0.85 the arch still shows faintly in 31, so the cut reads as a white dissolve, not a blackout. That is fine. Optional: peak 0.92.

## (b) Ring start: can't tell from the frames

No frame shows the ring's first frame. 30 is already almost closed, about 40 px across on screen. The log's top dot at screen y 74 clears the 58 px bar, and the numbers put the start radius near 90 px, about 24% of the height, which should sit well. Capture one frame within 30 ms of the squash to confirm.

## (c) Worse: the tight ring is a solid gold blob

In 31 and 32 the closed ring is a filled disc or thick donut over the player's head and body. Old 23 showed separate diamonds. The log puts the tight radius near 25 px, and twelve 28 px sparkles can't fit round that.

Fix: floor the tight radius at 48 px on screen and shrink the sparkles to 16 px while tight, growing back to 28 px over the first 0.15 s of the opening.

## Follow-up 3

Accepted on the Studio reading (14 px ExtraBold, 103x32 pill). No frame here shows the hint.

## Unchanged

33 and 34 open and fade as before. 35 is right.

## Fix (c) re-check

Frames 36 to 40, harness draws at fixed t. **GO. No number to change.**

- **Start (36): pass.** The ring is centred on the player, about 132 px radius. Its top dots sit well under the top bar and the bottom dots stay on screen. It reads as a ring, not confetti.
- **Tight (38): pass.** Twelve separate 16 px diamonds at 48 px, and the player shows through the middle. The gold blob is gone.
- **Close and opening (37, 39, 40): pass.** The sparkles shrink and grow back smoothly; no step in size.
- The anchor fix is the bigger win: the ring now hugs the player instead of the screen centre.

Still owed: these are harness frames from the garden angle. One real run on the beta should show the ring following the player across the move, anchored at the machine court on the opening.
