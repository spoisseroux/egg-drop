# Slice 4 render review

Fable, 2026-12-08. Frames 01-08 in `slice4-renders/`, against SLICE4-BRIEF.md.

**Verdict: GO for the beta. Fixes 1-3 before live.**

Passes: the card's proportions (2.5:1; button 3.4:1; hero near square), copy, green key, cream X, ink stroke. The
plate is about 360x49, about 30 above the bottom, with the right copy. Timing fits: on the nest at 0.8 s and 2 s,
back with the plate by 3 s, the prompt at 4.5 s. The sign faces the camera and reads. 07 and 08 carry on cleanly.

## Fixes, by importance

1. **Tuck toast is cut off (04):** "Sweet dreams! It hatches in 8..." loses the hours. Make `onbLead.toast`
   `Sweet dreams! Back in {hours} h.` (26 characters; about 27 fit in the 260 rail).
2. **Camera (03):** the egg sits half behind the twigs, and the machine's pink egg is right behind it, so the two
   merge. Pitch 20 to 32 degrees, distance 9 to 8, swing 15 to 30 degrees; keep FOV 50 and the +1.2 look-at. The
   egg should then sit against paving, top at least 60 px under the HUD. Hide the yellow marker spikes at the bottom
   edge during the cut. Re-render to confirm.
3. **Clutter (01, 05, 06):** from the hat reveal closing until the Favorite prompt returns:
   - disable the machine's prompt plate ("Free egg!" argues with "A second egg!");
   - hold unrelated toasts ("New picks every day!");
   - show the nest's "Tucked in!" bubble 0.5 s after the prompt returns. It repeats the toast and sits beside
     Roblox's dialog in 06.

   That leaves 05 with one toast and the plate.
4. **Heart (05):** about 14 px and reads as a triangle. Make it 22, a true heart, `#FF5A4D`.
5. **Card hero (02):** the egg is plain grey; the nest egg is teal with a star. Use the same egg.
6. **Card line (02):** measures near 13 px; confirm 15.
7. **Plate fade:** it leaves when the prompt opens, not when it returns. Keep that; the brief is amended.
