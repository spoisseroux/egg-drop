# Look brief: one entry per item (beta 56)

Fable, 2026-11-29. Goes with `PLAN-ONE-ENTRY.md`. Same look in the Wardrobe and Toys.

## 1. Colour row under the preview

- **Place:** directly under the preview well, not inside it. Stack: well, 8 px, swatch row, 4 px, colour name.
- **Swatch:** 36 px round, gap 10, 1.5 px `Kit.Sticker.cream` edge (as now). Hit area 44 px (invisible pad).
- **Chosen:** 3 px `ink` ring with a 2 px gap, plus a 16 px `Kit.check` in the centre (ink on light swatches, white on dark, by `Kit.surfaceForColor`). The ring and the check carry it, not the hue.
- **Name:** one line, centred, `Strong` at 14 (12 compact), `text` role, truncates at the end. Colour only: "Mint Pom", not "Mint Pom Beanie".
- **One colour:** still a row of one, chosen, with its name. Same height, so the pane never jumps.
- **Many:** centred while they fit. Past that, left-aligned and scrolling sideways, no scrollbar, the last visible swatch cut in half as the hint. Opens scrolled to the chosen one.
- **Toy:** first swatch is the toy's own colour, named "Original".

## 2. NEW marks

- **Card:** keep the CustomizeCards sticker (36x16, `stars` fill, `ink` text, top right). Add a 1 px `ink` stroke so it holds on light themes.
- **Swatch:** 10 px `stars` dot, 1.5 px `ink` stroke, top right, overhanging the swatch by 2 px. Sits above the chosen ring.
- **Roll-up:** the same dot. 10 px on tabs and the Toys row, 12 px on Dress up; top right, 4 px inset. No number, no pulse.
- Gold with an ink outline reads on both themes; the shape and corner do the work, so hue is never the only cue.

## 3. Locked cards

- `Locked.mark` at 18 px, bottom left of the picture, veil at .72. Full colour underneath: no grey, no silhouette.
- Name in `soft`. Status in `Small`, `soft`: "Outfit Egg" / "Toy Egg". No NEW, no colour row.
- Tappable. Focus uses the normal selected look.

## 4. Copy

| Where | Words |
|---|---|
| Card badge | NEW |
| Toy's own colour | Original |
| Locked pane, outfit | From the Outfit Egg |
| Locked pane, toy | From the Toy Egg |
| Buttons | Outfit Egg / Toy Egg |
| More toy colours | More colours in the Toy Egg |
| Swatch, read aloud | "Mint Pom, wearing" / "Mint Pom, new" |

No "hurry", "only", "don't miss", timers or counts.
