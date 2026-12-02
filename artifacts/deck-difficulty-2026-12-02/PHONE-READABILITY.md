# Deck v2 phone readability (Fable, 2026-12-02)

Spencer: "make sure everything is readable on mobile, especially the results screen, something may have to be tightened or culled."

Source shots: `phone-audit/before-results-phones.jpg`, `phone-audit/before-picker-board-phones.jpg`. Everything here applies when `view.phone == true` unless a row says "desktop too". Sizes are points.

Pane sizes read off the shots (±3): 

| Phone | Payout `Lw` | Star `Mw` | Goals `Rw` | Pane height `H` |
|---|---|---|---|---|
| 667x375 | 108 | 140 | 108 | 225 |
| 750x402 | 125 | 163 | 125 | 260 |
| 844x390 | 122 | 158 | 122 | 254 |

## Phone rules (all deck v2 surfaces)

1. No text under 13 pt. Numbers the player cares about (total, count, scores) 16 or more.
2. No `soft` / `dim` colour under 14 pt. Small text is white or Star gold `#FFD86B`.
3. Nothing wraps unless the row says "2 lines". Fit order: short phone copy, then one size step down (never under the floor), then truncate.
4. Anything that does not fit is culled, not shrunk.

## Confirmed problems, in build order

| # | Problem | Fix |
|---|---|---|
| P0 | "Today's board" button covers PAYOUT and row 1 | A3: it becomes the Star pane's foot chip |
| P0 | Stamp line 12 pt, truncated; best note and Daily line never show | A2: glyph stamps, note at the Star pane's foot |
| P1 | Payout labels wrap ("Round / win", "Tidy / stack", "Daily first / finish"), 11-12 pt captions | A1: short labels, 14 pt, eyebrow and "34 earned" culled |
| P1 | Second goal clipped (844 loss); one goal at 667 | A4: one line a goal |
| P1 | Picker selected card: white on yellow | B |
| P2 | Hatch / Leave keys fall to 11 pt at 667 | A4 |
| P2 | Today's board rows 14 pt, a third of the card empty, scores ragged | C |
| P2 | In-round tag and callouts at their 11 / 18 pt floors | D |
| new | "PERFECT ROUND!" will scale to about 17 pt in a 140 pane | A2 headline row |
| new | Open goals at 25% fade and the round name at 12 pt soft read as grey | A2, A4 |
| risk | With the Coming up strip on, panes lose 54 pt: `H` = 171 at 667. Not in the shots | A5; please render it |

## A. Results card (phone)

### A1. Payout pane (left)

Pad 8 (was 10). Amount column 30 wide (was 44), right-aligned. Name width = `Lw - 50` (58 at 667, 75 at 750).

| Element | Phone rule | Size | Position |
|---|---|---|---|
| "PAYOUT" eyebrow | Culled | | |
| Rows (max 5) | One line, `TextWrapped=false`, short labels below, white (Welcome row gold) | 14 Medium; step to 13 if the short label is still over; then truncate | First row y 8, pitch 22 |
| Amounts | White, bold | 14 | Right edge `Lw - 8` |
| Rule | Stays | 1 | 4 under the last row |
| Total "Total ★ 20" | Stays, gold | 16 bold | 8 under the rule, 22 high |
| "★ 34 earned" today line | Culled (the wallet chip is the running total) | | |
| Stat gains ("Power +2") | Stay, always two to a line (dot + gain, level disc on a level-up); name hidden | 13 bold | 6 under the total, pitch 18 |
| TOMORROW phone block (live strip) | Stays; its lines follow rule 1 (13 min, white) | 13 | Under the stats |
| Wallet chip | Stays as is | 28 | Foot |
| "No Stars this time" | 2 lines allowed | 14 | y 8 |

Short labels (new UICopy keys, phone only; desktop keeps today's names):

| Today | Phone |
|---|---|
| Round win | Win |
| Tidy stack | Tidy |
| Sharp | Sharp |
| 2× Stars | 2× Stars |
| Supporter | Supporter (steps to 13 at 667) |
| Daily first finish | Daily 1st |
| Good effort | Effort |
| Goal met | Goal met |
| Welcome bonus | Welcome |

### A2. Star pane (middle)

Top to bottom. `x` centred unless said.

| Element | Phone rule | Size | Position |
|---|---|---|---|
| Headline | Stays. If the fit scale would go under 0.8, use the short headline: "PERFECT!", "GREAT!", "YOU WON!" (new keys `deck.stars.headlineShort.*`). "NEW BEST!", "TOO TALL!", "SO CLOSE!" already fit | 24 display, never under 19 effective | Centre y 26 |
| Round name / stamp words line (`RoundTitle`) | Culled on phones, win or loss | | |
| Stamp row | Three glyphs, no words, fixed order Goals, Tidy, Sharp. Earned: `★` gold `#FFD86B`, UIStroke ink `#15143A` 2. Missed: `☆` white at 0.35 transparency, no stroke. Hidden on a loss or an unrated round | Glyph 26 in a 28x28 slot; gap 10 (8 when `Mw` < 150); row width 104 / 100 | Top y 44 |
| Stamp pop | Each earned glyph pops 1.6 to 1 over 0.18 s on its `cueStamps` thunk (0.55 s, then 0.35 apart); missed ones are there from the start. Reduced motion: no pop | | |
| 3D Star | Shrinks to fit. Band = y 76 (48 with no stamp row) to the count's top less 4. Size = clamp(min(`Mw` x 0.5, band x 0.9), 40, 96). Band under 40: hide the Star, the stamps carry the card | 62 at 667, about 80 at 750 | Centre of the band |
| Count "+20 ★" | Stays, gold | 24 bold, 28 high | Top = foot box top less 30. No foot box: top `H - 40` |
| Foot box | One of the notes below, by priority. Replaces the "saved" / next-egg line while a note exists | See A3 | x 8, y `H - 46`, w `Mw - 16`, h 38 |
| "Saved" / next-egg line | Only when no note has the foot. Gold when ready, else white | 13, 2 lines | Foot box |

Why no words on the stamps: the order never changes, the payout rows name Tidy and Sharp when they pay, and the foot note names the missed one. Three 26 pt glyphs read from arm's length; "★ Goals ★ Tidy ☆ Sharp" at 140 wide cannot.

### A3. The foot note (one at a time, first match wins)

| Priority | When | Content | Style |
|---|---|---|---|
| 0 | `data.pending` | "Saving…" | 13 white, 1 line |
| 1 | Daily round | **Board chip** (this is the "Today's board" button now). Line 1: "{best} · {place} here" e.g. "1180 · 2nd here" (no place yet: skip line 1 and centre line 2). Line 2: "Today's board ›" | Frame x 8, y `H - 50`, w `Mw - 16`, h 42; fill `#2B2F45`, UIStroke gold `#FFD86B` 1.5, radius 10. Line 1: 13 bold gold. Line 2: 13 bold white. Hit area an invisible button `Mw` x 48 at y `H - 52`. Count moves up to `H - 82` |
| 2 | `data.newBest` and `data.bestNote` | "Best 960 → 1180" / "New best: ★★★" / "Best saved: 960" | 13 bold gold, 2 lines allowed, centred |
| 3 | A stamp missed (`Results.stampHint`) | "Sharp: 1100 pts (you got 960)" / "Tidy: end under the gold line" | 13 bold white, 2 lines |
| 4 | Otherwise | Saved / next-egg line | 13, as above |

Delete the root-level `DailyBoardButton` on phones. Desktop too if cheap: put it under the Star pane's saved line, same chip, so it never floats over the Payout pane on any size.

### A4. Goals pane (right)

`G` = `H` less the action stack less 12 (65 at 667, 100 at 750, 94 at 844).

| Element | Phone rule | Size | Position |
|---|---|---|---|
| "Goals 2/2" title | Kept only when `G` >= 24 + goals x 24; else culled (the ticks say it). White, not soft | 13 bold | y 6 |
| Goal rows | Always one line. Tick + drawn ball + tiny place word: `✓ ● left`, `○ ● right` (`GoalWords.ball` dot in the tier colour, 14 pt; `deck.goal.whereTiny`). Merge and chain goals use the `tiny` words ("5 merges", "3 in a row"). Done: tick green `#43DB5F`. Open: `○` and words full white (drop the 25% fade on phones) | 14 bold | Pitch 24; with 3 goals and `G` < 80, pitch 20 at 13. First row y 6 (30 under a title) |
| Metrics line (score, best, chain) | Culled on phones (it already sits under the stack) | | |
| Action stack | Stays. Replay 15. Hatch / Leave: measure with 6 of padding instead of 12 and a 6 gap between the halves; floor 12, never 11. Difficulty key 13 | | As today |

This shows both goals at all three phones and three goals on Hard at 667 (4 + 3 x 20 = 64 of 65).

### A5. With the Coming up strip on (`H` about 171-206)

Not in the shots; rules so nothing breaks, then send me a render:

| Pane | Rule |
|---|---|
| Star | Band under 40 hides the 3D Star (A2). Headline, stamps, count and foot stay |
| Goals | `G` under goals x 20 + 8: one row "✓✓○ 2/3" (ticks then the count, 14 bold). `G` under 24: goals culled, the stack only |
| Payout | Already scrolls with the fade; with A1 five rows and the total need 142 |

## B. Difficulty picker (phone)

| Element | Now | Fix |
|---|---|---|
| Selected card: title ("Classic") | White on yellow | Ink `#15143A` while selected, white otherwise (repaint in `Picker:focus`) |
| Selected card: "Win pays 6 to 10" | White on yellow | Ink while selected |
| Selected card: "Perfect round pays 10" line | Hidden on phone | Show when the card is 150 or taller, 13; ink on selected, white otherwise |
| Selected card: hairline | White 90% clear | Ink at 0.8 transparency while selected |
| Selected card: difficulty bars | Orange on yellow, unlit ones vanish | While selected: lit bars ink, unlit ink at 0.8 transparency |
| Tone chip, Stars chip | Dark chips | No change, they read on both |
| Title (nickname) | 20 | 22 |
| "Win pays" | 14 | 16 bold |
| Goal line | "Goal this round: Green on the left", 14 soft | "Goal: Green on the left", 15 white; icon white |
| Daily button | 14 | Keep; if "★ Daily: {title}" is over its width use "★ Daily" (never truncate mid-title) |

Desktop too for the ink-on-selected rows: the regular picker paints the same `selected` fill.

## C. Today's board (phone)

Lay it out at native points; drop the UIScale shrink on phones.

| Element | Size | Position / rule |
|---|---|---|
| Card | `vp.X - 32` by `vp.Y - 24` (635x351 at 667x375) | Centred |
| Title "Today's board" | 22 | x 20, y 12 |
| Sub "Creek crossing · new Daily in 7 h" | 14 white | Same row as the title, right of it, baseline aligned; truncates |
| Close × | Glyph 26, hit 44x44 | Top right |
| Columns | 3 equal: (card w - 40 - 2 x 16) / 3, about 187 | Gap 16 |
| Column heads HERE / TOP TODAY / FRIENDS | 14 bold gold `#FFD86B` | y 52 |
| Rows | 6 on phones (desktop keeps 8), pitch 42 | First row y 80 |
| Row = three labels, not one string | Rank 17 bold, 26 wide. Name 17, flex, truncates. Score 18 bold, 58 wide, right-aligned | Scores line up down the column |
| Your row | Gold text plus a pill behind the row: `#FFD86B` at 0.85 transparency, radius 8, row height 34 | |
| You, below row 6 | Row 6 becomes your row ("14. You 880") with a hairline above it | Needs your rank in the list; if not available, skip |
| Empty column | "No scores yet. Win the Daily to post one!" 14 white, 2-3 lines | First row slot |

## D. Other deck v2 surfaces to check on phone

Minimums; send shots of each at 667x375 and I will sign off.

| Surface | Now | Phone minimum |
|---|---|---|
| In-round BEST chip ("BEST 960", "NEW BEST") | 13 dim | 14 bold white; "NEW BEST" gold. "No best yet": culled on phones |
| ★ TIDY tag on the dotted line | 11 bold, stroke 0.6 clear | 13 bold, ink stroke at 0.2. Dimmed state text at 0.25 transparency (was 0.45) |
| Dotted line itself | 2 pt dashes, 0.35 / 0.8 | 3 pt dashes, 0.15 lit / 0.65 dim |
| "Phew!", "Big one!" | clamp(board w x 0.1, 18, 32) | Floor 22 |
| "Direct hit!", "Direct hit x3!" | clamp(board w x 0.11, 18, 34) | Floor 20 |
| "JACKPOT!" | clamp(board w x 0.15, 18, 44) | Floor 30 |
| "DOUBLE JACKPOT!" | One 40 pt-high line | Two lines ("DOUBLE" / "JACKPOT!") when one line is over the board width at 30; label height 72 |
| Header Tidy stamp (dims over the line), if built | ? | Glyph 20 min, same gold / faded-white pair as A2 |
| Daily intro card, "Daily in N rounds" | ? | 14 min, white |
| Missed-stamp hint anywhere else | 12-16 soft | 13 white |
| Tier ladder | New | E |

## E. Tier ladder

Colours: read the equipped ball theme, `BallThemes.ramp(tier, themeId)` (`body`, `deep`, `light`), not `BoardConfig.Tiers[n].color`: those are the PICO-8 rule colours and tier V there is yellow, while the balls players see (and the goal words "blue", "green") come from the theme. Default Aero Glass:

| Pip | Body | Ring (deep) | Glint (light) |
|---|---|---|---|
| I | `#22B8F2` | `#0B74D1` | `#A6ECFF` |
| II | `#FFB52A` | `#EC7A0E` | `#FFEFA3` |
| III | `#2FCB5A` | `#0E8F45` | `#C4FF9A` |
| IV | `#FF6FA8` | `#D8327E` | `#FFD3E6` |
| V | `#7D5CF0` | `#4426C2` | `#D6CBFF` |
| Burst (Medium, Hard, Daily only) | `#FFC14D` | `#C98A1A` | white `✦` glyph centred, 60% of the pip |

No roman numerals on the pips (no ball theme draws them; at pip size they would be under 13 pt). A pip is a mini ball.

States:

| State | Look |
|---|---|
| Unlit | Fill = body at 0.8 transparency over the well colour; ring deep at 0.5 transparency, 1.5; no glint |
| Lit (tier <= biggest made this round; I and II lit from the first drop) | Full body, ring deep 2, glint dot (25% of the pip, light colour) upper left. On lighting: pop 1 to 1.35 to 1 in 0.18 s |
| One V on the board (heat has a burst pip) | Burst pip pulses: scale 1 to 1.18, sine, 1.2 Hz; gold UIStroke 2 to 4, transparency 0.2 to 0.6. V pip gets a steady white ring 2. Label shows |
| Jackpot (two Vs merged) | Burst pip lit solid, pop 1 to 1.6 to 1, stays lit for the round. Label hides |
| Reduced motion | No scale; burst pip gets a steady gold ring 3 plus the label |

Copy: new keys `deck.tension.another = "Make another!"`, `deck.tension.anotherShort = "One more!"`.

Placement:

| | Desktop / tablet | Phone |
|---|---|---|
| Where | A vertical column in the gutter left of the board, outside the board's frame, 8 from it, top-aligned 12 under the board's top. Top to bottom: burst, V, IV, III, II, I (so the burst pip sits by the spawn band, where the eye already is) | **Not beside the board: it gets no board space.** One horizontal row in the HUD column's score card, straight under the BEST chip, I on the left, burst on the right |
| Pip | 22, pitch 28 (column 28 x 164 with six) | Six pips fill the card's inner width: pip = floor((inner w - 5 x 3) / 6), clamped 12 to 16, gap 3. Row 20 high |
| Label | Pill to the right of the burst pip, over the board's top-left corner (above the overflow line): ink `#15143A` fill at 0.1 transparency, gold stroke 1.5, radius 999, h 24, "Make another!" 14 bold gold | The row itself: pips I-IV hide, V and the burst pip stay at the right, "One more!" 14 bold gold to their left. Back to six pips when the V is gone or after the jackpot |
| No room | Gutter under 30: use the phone row in the HUD column | No free 20 pt row in the score card: cull the pips, keep only the label state (V pip + pulsing burst pip + "One more!") in the BEST chip's row while one V is on the board |
| Hidden | Welcome round, a new save's first three rounds (same gate as the best chip), round over | Same |
| Easy | Five pips, no burst, no label | Same |

I have no in-round phone shot, so the phone slot is specified against the score card, not measured. Send one in-round render at 667x375 and 750x402 (score card visible) before building the phone row; the desktop column can go ahead.

## F. Review of the built renders, and the ladder's home (Fable, 2026-12-02)

Shots: `phone-audit/after-results-phones.jpg`, `after-picker-board-phones.jpg`, `inround-hud-667-750-1280.jpg`.

### F1. Sign-off: GO

The results card, picker and board are readable at 667, 750 and 844, strip on and off. Nothing below blocks the beta publish; fold these in with the ladder slice.

| # | Where | Seen | Fix |
|---|---|---|---|
| 1 | Picker, "Perfect round pays N" | Mono Counter face, about 11-12 pt, soft on the dark cards | BuilderSans Medium 13; white on dark cards, ink on the selected card |
| 2 | Picker, goal line | Still reads soft, about 13 | 15, white (icon white) |
| 3 | Today's board, sub line | About 12, soft | 14, white |
| 4 | Today's board, rows | Fixed pitch leaves 45-70 pt empty at the foot | Pitch = floor((card h - 88) / 6), clamped 38 to 46 |
| 5 | Results, Daily chip with the strip on (667) | 3 pt from the pane's foot | Chip h 38 (was 42), 6 clear under it; count moves with it |
| 6 | In-round phone HUD: goal progress "0/1", "x3", Quests "0/0" | About 11 | 13 bold white |
| 7 | Coming up strip chips ("1 h 30 m", "3 left") | About 12 | 13 bold. Outside deck v2; note for the strip's owner slice |
| 8 | Desktop (1280) HUD: "Quick merges score more", goal lines | Small and soft; the done goal fades to grey | 13 min, white; done goal keeps full white with its green tick. Desktop, so not part of this phone pass |

Accepted as built: goals as words ("Green left") instead of a drawn dot; goals culled to the stack with the strip on (the first stamp is the goals); the 3D Star hidden with the strip on; eyebrow pills (SCORE, GOALS, BALLS LEFT) at their size, since they are ink on a light pill.

### F2. Tier ladder placement (replaces E's "Placement" table; colours, states, copy and gates in E stand)

There is no gutter and no phone BEST chip, so the ladder lives in the **Difficulty card** (the "Medium" card, right column) at every size. The difficulty never changes mid-round and WIN PAYS under it already says what the round is worth, so that card is the cheapest space on the deck. The board loses nothing. When the Difficulty card is hidden (DeckCalm, the Welcome round, a new save's first three rounds), the ladder is hidden with it.

| | Phone (667, 750, 844) | Desktop / tablet |
|---|---|---|
| Card | Same rect as today's Difficulty card. The three bars and the "Medium" pill are culled in-round on phones | Difficulty card grows 24 taller; the NEXT card gives up the 24 (it has the air). Row 1 stays: bars + name pill |
| Pips | One row, centred in the card both ways. Pip = floor((inner w - 5 x 3) / 6), clamped 12 to 16; gap 3. Inner w = card w - 16 (about 89 at 667: pip 12; about 102 at 750: pip 14). Easy's five pips use the same pip size, centred | Row 2, left-aligned with the bars, 6 under row 1. Pip 18, gap 4 (six = 128 wide) |
| Order | I at the left, V, then the burst pip at the right | Same |
| One V on the board | The row is replaced by: the burst pip (16, pulsing) at the left, then "One more!" 14 bold gold `#FFD86B`, 6 to its right; the pair centred. Back to the pip row when the V is gone or the jackpot lands | Row 2 replaced by: burst pip (18, pulsing), then "Make another!" 14 bold gold |
| No room for the 24 | n/a | Use the phone treatment in the unchanged card: bars stay at the left, name pill culled, pips 13, gap 3, to the right of the bars |
| Difficulty shown where | Picker, WIN PAYS, the results Difficulty key | Row 1, as today |

Pip floor: 12. If a phone's card gives under 12 (inner w under 87), cull the pip row on that phone and keep only the "One more!" state, which is the part of the ladder that changes what the player does.

Please send one in-round render at 667 and 1280 with one V on the board (the "One more!" state) and one mid-round (three pips lit) once it is built.
