# Stars reveal: the preview well

Fable (creative lead), 2026-12-03. For FEEDBACK.md row 2 (Spencer: "the stars is just this really shitty texture and rotating stripes texture in the preview lmao", shot-1). Design only. Opus builds. No new art, no new audio uploads.

## What is wrong today

`HatchDisplayItem.nestArt` (the builder `GiftStage` passes for `result.starsAmount`) draws three flat things: `Item.Burst` (a sunburst image at 1.35x, gold at 35% transparency, turning 18 degrees a second), a "★" text glyph, and "+15" on top of it. On the Aero well's blue sky the gold sunburst goes beige and reads as stripes, and the glyph is the only "Star" in a game whose wallet and results card both have a real 3D one.

## What it becomes: "the egg was full of Stars"

The egg bursts and **real 3D Stars spill out**: one big Star pops up in the middle, a handful of small ones arc out and land in a pile on the grass, the count ticks up as each one lands, then a sparkle and the total chime. No sunburst, no rays, no glyph (except as the fallback).

Everything is the existing StarToken mesh (`EggModels.Star`, loaded once by `CelebrationKit.loadStarMesh`, cloned per Star) in **one** ViewportFrame.

## Build table

`S` = the side of the art holder (`NestGiftArt`, square). All sizes and positions are fractions of `S`, so phone and desktop match.

| Piece | Reuse | Size and place | Notes |
|---|---|---|---|
| **Remove** | | | For Stars: no `Burst` image, no "★" TextLabel, no "+N" over the Star. Delete the RenderStepped spin for this branch. |
| Viewport | new ViewportFrame in `nestArt`, lit like the results Star: `CelebrationKit.StarLight` (ambient, colour, direction) | fills the holder, `ZIndex z+1`, transparent | One camera, FOV 30, looking straight at the z = 0 plane where every Star sits. All Stars are clones of the `loadStarMesh` template (texture `Models.colorMap`, SmoothPlastic). At most 10 parts. |
| Glow | the soft round glow from `CelebrationKit.star` (a `C.Gold` circle with the radial transparency gradient) | 0.62 S circle at (0.5, 0.42), 55% transparent, `ZIndex z` | A soft disc, not rays. Breathes 0.55 to 0.65 transparency on a 3 s sine. |
| Hero Star | StarToken clone | 0.42 S tall, centre (0.5, 0.42) | Faces the camera. Idle: sways yaw -14 to +14 degrees on a 4 s sine and bobs 0.02 S on a 2.6 s sine. Never past 20 degrees (the wallet's edge-on sliver lesson). |
| Small Stars | StarToken clones | `n = min(amount, 9)`. Each 0.11 to 0.14 S tall. | Land in a loose pile on the grass under the hero: x from 0.26 to 0.74, y from 0.72 to 0.80, two rows, front row larger, overlapping a little. Each rests leaning: roll -20 to +20 degrees, yaw -25 to +25. Layout from a seed of `amount`, so the same reveal always looks the same (and a spec can check it). |
| Count chip | TextLabel, the display face (`CelebrationKit.display`), white with the `Item.StarsDeep` stroke 3 px | 0.15 S tall at (0.5, 0.92), `ZIndex z+3` | Text `Item.starsText(shown)` ("+7" ... "+15"). `AutoLocalize=false`. Under the pile, never over the hero's face. |
| Sparkles | `CelebrationKit.sparkle` (four-point), white-gold | 3 of them, 0.07 to 0.10 S, at (0.30, 0.22), (0.72, 0.30), (0.62, 0.58) | One twinkles every 1.1 s in turn (scale 0 to 1 to 0 over 0.5 s) while the card is open. |
| Accessible label | as today | | `holder:SetAttribute("AccessibleLabel", "+15 ★")`. |

The well's own stage (sky, hill, bubbles, the Aero shafts) is untouched.

## Motion (t = 0 is when the item layer appears, the reveal's burst)

| t (s) | What |
|---|---|
| 0.00 | Hero pops: scale 0 → 1.15 → 1 over 0.28 s (back ease out), from the egg's point (0.5, 0.60) up to (0.5, 0.42). Glow fades in over 0.2 s. |
| 0.15 + 0.07 x i | Small Star `i` launches from (0.5, 0.56): an arc 0.35 s long, peak 0.12 to 0.20 S above its landing spot, tumbling one half turn, landing with a squash (scale y 0.8 → 1 over 0.1 s). Front row lands last so nothing pops through. |
| each landing | Count chip adds that Star's share (`amount / n`, the last one lands exactly on `amount`), chip punches 1.12 → 1 over 0.1 s. Sound and haptic below. |
| last landing + 0.15 | Hero makes one full turn (0.6 s, ease in-out), all three sparkles twinkle at once, total chime. If the shared header wallet is on screen, call `WalletStar.celebrate` on it at the same moment. |
| after | Idle: hero sway and bob, glow breathing, sparkles in turn. Small Stars stay still. |

With 9 small Stars the whole thing is done by 1.5 s. The card's buttons are not held back by it.

**Reduced Motion** (`GuiService.ReducedMotionEnabled` or the stage's `reduceEffects`): the final picture at once (hero, pile, final count, glow steady, no sparkle cycle, no sway), one `stars_total`.

**Mesh not ready or failed** (`loadStarMesh` gives nil): keep one 2D Star from `CelebrationKit.star(parent, 0.42 S, {mesh=false})` with its **rays hidden** (`api.rays.Visible=false`; add an option if cleaner), the glow, and the count chip counting up over 0.6 s. No pile. If the mesh arrives while the card is open, leave the 2D one (no pop-in swap).

## Sound and haptics (existing cues only)

| Moment | Cue | Pitch | Volume |
|---|---|---|---|
| Each small Star lands | `star_land` | 1.0 + 0.04 x i (rising, tops out at 1.32) | 0.30 |
| Total (the hero's turn) | `stars_total` | 1.0 | 0.45 |
| Haptic | one light tick per landing; one medium on the total | | |

Both cues are already in `BoardAudio` and already mean "a Star arrives" and "that is your total" on the results card, so the reveal speaks the same language. Nothing to synthesise. If the hatch's own rarity sting is still ringing at t = 0, start the landings 0.1 s later rather than lowering it.

## Code notes for Opus

- All of it lives in `HatchDisplayItem.nestArt`'s `result.starsAmount` branch (the same builder serves the native stage and the 2D fallback, so both get it). `GiftStage` does not change.
- Pure and spec-able: `Item.starsCount(amount)` → n; `Item.starsLayout(amount)` → list of {x, y, size, roll, yaw, at}; `Item.starsShown(amount, landed)` → the chip's number. Add ZZSpecs rows for: n caps at 9; amount 1 gives one small Star and "+1"; the last landing shows exactly `amount`; layout is the same for the same amount; junk amounts draw nothing (as `starsText` today).
- One RenderStepped connection for the intro and the hero's idle; disconnect on `holder.Destroying`; skip the frame when `CelebrationKit.onScreen(holder)` is false. Small Stars are written only while they fly.
- The audio handle: `nestArt` has no audio today. Pass it through the builder call (GiftStage has `options.audio`) or let the builder return a `play` hook; either is fine, but the cues must not fire from a preview that is not the live reveal.
- **The Nest Charm branch** uses the same `Burst` image in lilac. Same stripes, different colour. Recommend dropping `Burst` there too and keeping its existing soft glow, egg and sparkle; it is a one-line change in the same function. Not in Spencer's note, so say so in the build summary.

## Check before it goes to Spencer

Phone shot of the well on the beta with +15 (nine small Stars) and with a small amount (+3 or +4): no rays anywhere, the hero is never a sliver, the pile sits on the grass and not on the well's rounded corner, the count chip is not clipped at the bottom edge, and the last number equals the card's "+15 STARS".
