# Test pass: beta (54), 2026-11-29

**Build:** Pocket Pals Beta (place 107705084891479), **v191**. Live untouched.

**Covers:** your beta (54) notes (`FEEDBACK.md` in this folder), all seven.

**Start:**
- `/freshsave`, then rejoin.
- If you're already in a beta server, leave and join a **new** server; an old server keeps the old build.

**Checked in Studio before publishing:**
- **Deck lag:** with phone-like lag (124 ms ping), the first round ran on the client. 9 merges played with 0 frames of delay, taps dropped the same frame, nothing snapped back, and the Bear hatched.
- **Bonus Egg card:** the egg turns, and the Z's float and loop.
- **Hatch eggs:** every "?" is round, cream and centred.
- **Wardrobe:** the tab bar drags with the mouse, and letting go doesn't select a tab.
- **Toy Egg:** today's 6 toys in colours, and tapping a row opens the 3D "Today's toys" sheet.
- **Paint Egg:**
  - Today's colours and charms show, with previews on the Bear.
  - Hatching cracks the egg, reveals the colour on the Bear and offers "Use it!". The garden Bear changes to that colour.
- **Dark colours:** the authored Bear in 15 colours (`ink-check-authored.jpg`, `ink-check-15.jpg`). Faces read on all but Liquorice, which stays out of the egg for now.
- **Fixed after the Studio check:**
  - Every Paint Egg hatch skipped its reveal.
  - A toy in its original colour read "Original …" and got cut off.
- 189 offline specs pass. Code reviews of all four parts were applied:
  - a very long first round could freeze;
  - the idle demo drop retries;
  - the paint lesson now completes with a picked colour.

## A. The first round (note 1)

| Try | Look for |
|---|---|
| Fresh save, the egg-filling round on your phone | Balls merge the moment they touch. Nothing settles and then jumps. The egg fills and the Bear comes as before. |
| Do nothing for 25 s | A demo ball drops by itself. |

Switch: `/welcomesim off` brings back the old server-run round, for comparison.

## B. Small fixes (notes 2, 3, 4, 6)

| Try | Look for |
|---|---|
| The Bonus Egg card (nest "?") | A 3D egg slowly turning, with Z's floating up, looping. |
| Hatch eggs | Each "?" is round and cream, centred on the egg's right edge. |
| Wardrobe on PC | Drag the tab bar, and scroll it with the wheel. A drag never picks a tab. |
| Onboarding Outfit gift, tap the odds | A yellow note: "Your gift is free! The other picks unlock after the tutorial." Your gift shows as "Your gift". |

## C. Toy Egg (note 5)

| Try | Look for |
|---|---|
| Hatch eggs, Toy Egg | Today's 6 toys, each in a colour, with odds (rarer ones less likely). They change every day. |
| Tap an odds row | "Today's toys" with each toy in 3D in its colour. |
| Hatch one | You get the toy in that colour (a colour of a toy you don't have brings the toy too). "Use it!" puts it on and your pet holds it. |
| No Toy Colour Egg tile | It's folded into the Toy Egg. |

Switch: `/rack toydaily off` brings back the old Toy Egg and Toy Colour Egg.

## D. Colours (note 7)

| Try | Look for |
|---|---|
| Hatch eggs, Paint Egg | "Today's colours": common, rare and epic colours, a finish some days, and charms as epic rows. |
| Tap an odds row | Each pick shown on your Bear. |
| Hatch one | The egg cracks open, the colour on your Bear, "Use it!", and your pet in that colour in the garden. |
| Hatch again | A colour you own reads "Yours" and is never dealt to you again. |
| Dress up > Colour | Your owned colours by family, and your old paint under "Your old paint". One colour at a time, no mixing. |
| Dark colours (Midnight, Chocolate, Plum...) | The face stays readable, and the mouth turns ivory. |

Switch: `/rack colours off` brings back the old Paint Egg and pots.

## Known gaps

- **Held out of the egg for now:**
  - Liquorice: weak eyes.
  - Treasure Gold: waits for a Metallic finish.
  - Glassy: needs a phone side-by-side.
- **Not built yet:** the sparkle colours' glow, and Metallic, Pearl and Glitter.
- **Older paint words:** the palette reuses the names Rose, Tide, Citrus, Iris, Satin and Glassy, which an older Dress up wording rule banned. Fable to confirm.
- **The Stars-spent label** for toy eggs changed from `toyBuy` to `ToyEgg`.
- **Taking these live** needs the paint and daily-egg switches opened live: your call before launch.
