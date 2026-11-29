# Beta (54) notes, 2026-11-29 (Spencer, from the phone)

Context: "we're close to launching? we need to just tidy up some loose ends." Work starts 4:02 PM today.

Shots: `shot-bonus-card.webp` (the Bonus Egg info card), `shot-wardrobe.webp` (Wardrobe, Shirt tab), `shot-hatch-eggs.webp` (Hatch eggs, Outfit Egg).

## Notes

1. **Deck lag, worst in the first onboarding round.** "It takes a second for things to combine, things settle, then suddenly teleport somewhere else." This sounds like the client sim and the server disagreeing, then snapping to the server. The Welcome round may still run on the server path, not the client sim. Diagnose with the network simulator first.
2. **Bonus Egg card: a live 3D egg.** It rotates endlessly, with Z's floating out of it like an emote bubble, looping. (Now: a still egg with one Z sticker.)
3. **Wardrobe: the category bar can't be dragged** (maybe only on PC). Tabs run off the right edge ("This wee…").
4. **Hatch eggs: the "?" on each egg tile**, vertically centred, in the same style as the other "?" buttons (the header's round cream "?").
5. **Toy Egg.**
   - Its odds should change every day (now a flat 16.67% for each of 6 toys).
   - Toys should have several colours, like clothes.
   - Tapping a row in the odds list should preview that toy, like the Outfit Egg's picks.
6. **Onboarding odds preview is confusing.** In onboarding, the hat shows 100%; tapping it shows today's real odds. Add a notice at the top of those previews, such as "Unlocked after the tutorial".
7. **The Paint Egg and the colour system.**
   - Is the Paint Egg correct? Don't we have more colours?
   - Aren't colour odds supposed to change every day?
   - Can colours be mixed? Maybe they shouldn't be.
   - Spencer's model:
     - There's no level system for colours or materials; you unlock different ones from eggs.
     - A random selection every day. Rare ones are always rare; super rares show up less often.
     - Colours come in ranges (light blue, medium blue, vivid blue, ...), and there are many colours.
     - Materials work the same way. Are materials always rare?

## Facts found before planning (3:55 AM)

- **Paint Egg daily selection:** exists behind the `lookdaily` switch (DailyRack), which defaults to **off**. So the beta shows the old fixed Paint table.
- **No guaranteed charm:** `looknopity` also defaults to off.
- **Catalogue size:** HueCatalog holds 9 hue entries and MaterialCatalog 2. Spencer's "many colours in ranges" means a bigger catalogue.
- **Toy colours:** a Toy Colour Egg exists (ToySkins, `rack_toys`, rotation slice 2), but it's not on the Hatch eggs screen in the shot. Check why: the rack switch, or the egg resting.

## Open questions for Spencer (before building 7)

- **Mixing:** check how painting combines colours today. Should colours be single picks, with no mixing? (Recommended: no mixing; one colour per part.)
- **Tiers:** For colours, should the tiers be common, rare, epic and sparkle, with materials always epic or above?
- **Owned colours:** When a colour you own comes up, is it skipped like owned outfits (no duplicates)?

## Spencer's answers (2026-11-29, before the 4:02 PM start)

1. **Mixing:** none. A colour is a single pick.
2. **Tiers:** common, rare, epic, sparkle for colours, with materials rarer, except **Matte**, which is less rare ("kinda lame").
3. **Owned colours:** skipped like owned outfits; no duplicates.
