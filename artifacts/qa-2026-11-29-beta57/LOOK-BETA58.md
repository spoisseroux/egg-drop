# Look brief, beta (58): picks sheet and reveal keys (Fable)

## What the shots show

- Phone cards are ~380 x 350 in a ~190 px window: no card ever fits. RackPicks' "card middle in the window" rule then detaches the preview, so the head "vanishes" and the fallback disc shows as a half-circle.
- Reveal keys sit on the 844 x 390 design at y 322-370, a row below the well (ends 312).
- `reveal-beanie`: the pet has its back to us (tail showing). It must face the camera.

## 1. Picks sheet (RackPicks)

**Shell.** `panel` root. One header row: title (`Title`) left, "New picks every day" (`Body`, soft) beside it on the same baseline, InfoCard's close x top right (44 hit). Notice banner (`selected`) stays under it. Footer line "Missed one? They come back." becomes the last item inside the scroll. Phone: no bottom bar, the x closes. Desktop: keep the green B key bottom right.

| | Phone (compact) | Desktop |
|---|---|---|
| Pad / header | 12 / 40 | 24 / 64 |
| Title / line | 20 / 14 | 26 / 15 |
| Close x | 32 | 40 |
| Notice | 26 | 32 |
| Columns, gap | 2, 8 | 3 (4 at >= 960 wide), 12 |
| Card (`raised`, r12) | horizontal, 76 high | vertical, well + 64 |
| Well (`well`, r10) | 64 x 64, left, 6 inset | square, max 176 |
| Name (`Body`) | 14, one line, truncated | 15 |
| Pill (Kit.chip) | 20 high, text 12 | 22, text 13 |
| % (`Counter`) | 14, right | 16, right |

Phone card: well left; right of it the name on top, pill bottom left, % bottom right (owned: Kit.check + soft %). Three rows (six picks) show without scrolling. Locked toy: the one soft line replaces pill and %.

**Framing, fixed per slot, fitted to width and height, 10% headroom, pet facing camera at the 3/4 yaw:**
- hat / head / face: head and shoulders (PetHeadshot)
- neck: head to belly
- back / wings: whole pet, the existing wings pose
- body, feet, paint, finish: whole pet, ears to feet

Bounds include the worn item. Nothing touches the well edge.

**Colours.** The pet painted, whole, plus a true-colour chip: 18 px disc (22 desktop), 2 px white ring, bottom right of the well, 4 inset. Before the preview is built the well itself fills with the colour (rounded square), never a floating disc.

**Scrolling.** A card keeps its preview while any part of it is in the window, plus one row above and below. Live cap: phone 10, desktop 12. A preview is never swapped for the fallback while visible. Opening lands on a row top, never mid-card.

## 2. Reveal keys (HatchItemStage geometry, used by GiftStage / HueItemReveal)

When the stage has no Hatch another, pity tray or odds tray:

- Landscape (844 x 390 design): well 24, 24, 380, 310 (bottom 334). Keys 48 high at y 286, bottoms level with the well's bottom, under the text column: Later 420-616, primary 626-820. One key ("So cute!"): 240 wide, left at x 420.
- Foot margin 56 x scale, never under 24 + safe-area bottom. Side margins 24 + safe.
- Description text ends 12 above the keys.
- Portrait: keys 16 under the text block, foot at least 32 + safe bottom.
- Stages with the odds tray keep today's layout, but the same foot rule.

No timers, no "hurry" words anywhere; copy unchanged.
