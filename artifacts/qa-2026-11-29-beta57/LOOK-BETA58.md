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

## 3. Restyle (Spencer: "not cute", "doesn't match the other UI")

The sheet is a flat navy rectangle with borderless navy cards. It must be built from the same parts as Hatch eggs (`EggHatchView` lines 1163-1178, 1384-1398). No new styles.

**Shell.**
- Phone: transparent root + `Kit.sheet(root,W,H)` (rim, `shellLip` lip, 3 px ink outline, r16, moving checker) + `Kit.halftone(root,"hatch",true)`. Content goes in a Body frame at `sheet.ZIndex+3`.
- Desktop: `Kit.frame(...,"panel",...,30)` + `Kit.stroke` + `Kit.halftone(panel,"hatch")` + the gradient, as Hatch eggs.
- Header: `Kit.header(body,{title=model.title,eyebrow=model.line,tint="hatch",compact=phone,width=W,left=24,wallet=false,help=false,onBack=close})`. That gives the orange title plate with sparkle and the round cream back key (`Kit.backArrow`). Delete the custom Title/Line labels and InfoCard's close x. No Stars capsule: nothing is bought here.
- Notice stays a `selected` capsule with `Kit.stroke`. Desktop B key stays (`Kit.button` primary).

**Cards.** `Kit.tile(list,"Card_"..id,{radius=12,compact=phone,selectable=false})` + `Kit.setTileLip(tile,Kit.tileLip(phone))`: cream face, ink outline, darker lip. They do not press, hover or take focus. Deck cards keep their accent trim on the tile's stroke.
- Well: `Kit.well(tile,"Well",pos,size,10)` (ink stroke, dot grid). Fill, preview and colour chip unchanged.
- Name: role `Name`, colour `text` (ink on cream), as `RecipeName`.
- Pill: the odds row's `Rarity` capsule: r999, `RackShop.Pill[rarity]` fill, white `Small` word, no outline.
- %: `Counter`, `text` (ink). Owned: `Kit.check` + `soft`. Locked line: `Small`, `soft`.
- Footer line: `Small`, `soft`, on the sheet.

**Numbers changed from section 1 (phone).** Sheet inset 8 (Kit.sheet). Header 60 (Kit.header compact), not 40. List starts x 3 inside its column so the 2 px outline is never clipped. Card stays 76; the 3 px lip sits inside the 8 px gap (desktop: 4 in 12). Everything else as section 1. If three rows no longer fit, show two and a clear peek of the third; never shrink the tile.

**Check on the phone shot:** every corner rounded, checker visible between cards, title plate and back key identical to Hatch eggs side by side.
