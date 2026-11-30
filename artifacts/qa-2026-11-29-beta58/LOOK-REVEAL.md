# LOOK-REVEAL: the reveal's right column (free stage)

Fable, 29 Nov 2026. Spencer: "fill the space and make the desc font bigger / more fun".
Design px on `ItemStageLayout`'s 844 x 390. Phone 733 x 391 is s = 0.80; desktop caps at 1.35.

| Part | Rect (x, y, w, h) | Look | Text px: design, phone, desktop |
|---|---|---|---|
| Card (new `L.card`) | 412, 24, 408, 250 | `Stage.Cream`, 3 px `Stage.Ink` stroke, radius 16; foot 12 above the keys | |
| Rarity chip | 428, 38, auto, 28 | as now, `Label` | 14, 12, 19 |
| NEW! sticker | 56 square, centre 800, 30, turned 10° | lemon 12-point star, ink stroke, `Kit.DisplayFace`. First time owned only | 16, 13, 22 |
| Name | 428, 72, 376, 48 | `Kit.DisplayFace`, `Stage.Ink`, no stroke; shrinks to one line, floor 28 | 44, 35, 59 |
| Description | 428, 126, 376, 92 | new Kit role `Fun` = {22, 18, Kit.DisplayFace}, in `DisplayRoles`; ink; up to 3 lines | 22, 18, 30 |
| Odds pill | 428, 228, auto, 32 | tier dot 14 + "Common · 17%", `Strong`, `Stage.Lemon`, 2 px ink stroke | 15, 12, 20 |
| Egg pill | right of it, gap 8 | egg icon 24 + "Paint Egg", `Strong`, white | 15, 12, 20 |

- `L.text`: name 44, new `fun` = max(16, 22 x s), sticker 14. The description is `line1`; the odds pill replaces `line2`.
- Motion: the card rises 12 px with the sticker ramp; NEW! wobbles once.
- Portrait: the same card at 16, 370, 358 wide; keys 16 under it.
- Odds-tray stages: no card; only name 40 and `Fun` 18.
- Copy: one new key, "NEW!". No timers, no pressure words.
