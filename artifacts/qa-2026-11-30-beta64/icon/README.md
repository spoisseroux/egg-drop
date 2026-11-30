# Icon M drafts: L1, louder

Fable, 30 Nov 2026. Beta 64 row 6: the live L1 "still looks kinda bland on mobile? Too small?".
Drafts only. Nothing is uploaded and the listing is untouched.

Same idea as L1 (the Bear hatching from the yellow egg on the Pocket Deck), built from the same Studio cut-outs
by `build_icon_m.py`, which imports L1's builder. No AI imagery, no outside assets, no type.

Changed in all four: the Bear's head is about 55% of the frame width or more (L1: about 46%; estimated from the build scale, not measured), the deck bleeds off both
sides, five toys become two or none, the hero has an 18 px ink outline, and there is an ink rim with a bright
line inside it.

| | File | What it is |
|---|---|---|
| M1 | `icon-M1.png`, `icon-M1-1024.png` | Blue sunburst: royal and azure rays, carrot and ball, orange rim. Closest to L1. |
| M2 | `icon-M2.png`, `icon-M2-1024.png` | The menus' blue checker, an orange starburst with a lemon disc behind the Bear, top and bone, lemon rim. |
| M3 | `icon-M3.png`, `icon-M3-1024.png` | Candy: pink to grape with big halftone dots, lemon burst, azure disc, carrot and ball, white rim. |
| M4 | `icon-M4.png`, `icon-M4-1024.png` | Face first: the tightest crop (head about 65% of the width), orange burst on deep blue rays, no toys. |

`ICON-COMPARE.png`: the real phone capture (`../shot-05.png`), "Continue" row, with each icon swapped into our
tile at its true 300 px, beside RIVALS and My Little Pony. The same tile at 150 and 100 px is on the right. L1 is
the top row.

## Pick: M2

- The white face sits on a warm lemon and orange plate, so it has the strongest edge of the four. On L1 and M1
  the white face is on light blue and loses its outline at tile size.
- Blue and orange are opposites, and they are the game's own menu colours. Neither neighbour in the row uses
  that pair, so the tile stands apart from RIVALS' grey and the pony purple.
- The face is about 20% bigger than L1's, and the eyes and blush still read at 100 px.
- Two toys survive as shapes at 150 px. L1's five turn to confetti.

Runner-up: M4. It has the biggest face and reads best at 100 px, but it drops the toys, which Spencer asked for
on K ("feels a bit empty").

## Known weak spots

- M2: the checker only shows in the four corners, since the burst covers most of it. At 150 px it reads as blue
  corners more than as a checker. A smaller burst would show more of it and cost face contrast.
- M1: still blue on blue. It is bolder than L1 but the least different from it.
- M3: pink and purple sit next to a pink and purple neighbour in this row, and it is off the game's UI palette.
- All four: the egg's lower half is covered or cropped, so the egg reads as a yellow cup under his paws. The
  zigzag crack still shows at 150 px.
- Checked only in this one row of one capture, on a dark theme. Not checked on a light theme or in search.

---

# M2 dressed (round 2)

Spencer picked M2: "M2 but add a hat to the bear / And some more accessories idk". Three finals, all M2
(checker, orange burst, lemon disc, ink outline, lemon rim, top and bone) with the Bear dressed from the
game's own wardrobe. Drafts only; nothing is uploaded.

| | File | Outfit |
|---|---|---|
| M2a | `icon-M2a.png`, `icon-M2a-1024.png` | Pom Beanie (red, the onboarding gift) + Star Studs |
| M2b | `icon-M2b.png`, `icon-M2b-1024.png` | Pom Beanie + Midnight Round Specs + Star Studs |
| M2c | `icon-M2c.png`, `icon-M2c-1024.png` | Party Hat + Cherry Round Specs |

`ICON-COMPARE-M2-DRESSED.png`: the same phone row as before, with L1 and the bare M2 on top for reference.

## Pick: M2b

- At 100 px it is the only one where "dressed up" reads from two places: a red hat on top and dark rings round
  the eyes. On M2a the outfit is the hat alone at that size (the studs are two yellow specks).
- Midnight rims sit on the white face with full contrast and ring the eyes without covering them. The default
  yellow specs vanish on white, which is why none of the three uses them.
- Red hat, navy specs, yellow studs are three wardrobe colours on a white Bear, so it says "many items" quickly.

If Spencer wants the face left clean, M2a is the safe one. M2c's Party Hat is the smallest hat of the three and
reads as a blue dot at 100 px.

## How they were made, and what is approximate

- The Bear, egg, deck and toys are the same Studio cut-outs as M2. The outfit pieces are the game's wardrobe
  meshes from `assets/art-source/pets/pet-bear-attachments.blend`, rendered in Blender 5.2 in the background by
  `render_outfit_layers.py` (the .blend is opened and never saved) into `outfit-layers/`, then laid on the
  cut-out by `build_icon_m.py dressed`.
- The fit is a two-point match by eye (hats and studs to the ears, specs to the eyes), not a capture of the
  dressed Bear in Studio. Placement is close but not exact; a Studio capture of the same outfit would be the
  true on-model reference before this ships.
- Hats are drawn bigger than in game so they read at 100 px: the beanie 1.2x, the Party Hat 1.35x.
- Specs colours are tinted to the real variants' hexes (Midnight `#2F2C7C`, Cherry `#E9574C`); the specs' arms
  are clipped to the head.
- The Bear is a touch smaller than in bare M2 (scale 1.14 against 1.2) so the hat clears the rim. Ears and
  eyes are uncovered in all three.
- No neck item: the neck sits inside the egg in this pose, so a collar or beads would not show.
- Lighting on the outfit pieces is Blender's, not Studio's, so they are slightly flatter than the Bear.

---

# Final (round 3)

Spencer: "m2a but without the star ear rings". `icon-FINAL.png` (512) and `icon-FINAL-1024.png`: M2a with the
Star Studs removed, nothing else changed (Pom Beanie only). Built by `python build_icon_m.py final`, which
leaves the studs layer out rather than painting over it. `ICON-FINAL-ROW.png` is the phone-row check beside L1.

Checked: the only pixels that differ from M2a are two patches on the ears where the studs were (about 75 x 90 px
each on the 1024), and both ears are clean there, outline included. Not uploaded. The fit caveats from round 2
still apply (the beanie is placed by eye and drawn 1.2x; no Studio capture of the dressed Bear was made).
