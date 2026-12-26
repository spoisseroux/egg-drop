# Six new pals (2026-12-26, Fable)

Six pals that hatch from eggs, in the Bear/Bunny plush family. Sheets: `pals-lineup.png` (all eight, as hatched, plus a neutral row) and `pals-phone-96px.png` (silhouettes at phone size). Built by `assets/art-source/pets/build_pals.py`; exported, **not uploaded, not wired**. Upload steps: `UPLOAD.md`.

## The pals

| Saved id | Species (rig id) | Pal name | Tier | Primary | Secondary | Favourite stat | Description (60 max) | Signature idle quirk |
|---|---|---|---|---|---|---|---|---|
| `puddle` | puppy | Puppy | Common | `#FFE29A` | `#C4906E` | Heart (`heart`) | Wags first. Works out why later. | Tail wags double-time, then the cocked right ear flops down a beat late. |
| `wick` | kitten | Kitten | Common | `#CDC4F2` | `#FFF1DE` | Speed (`speed`) | Naps in sunbeams. Zooms at midnight. No notes. | Slow blink, then the hooked tail tip flicks twice like a question mark. |
| `orbit` | fox | Fox | Uncommon | `#FFB08A` | `#FFF4E4` | Smarts (`smarts`) | Knows a shortcut. It is longer, but much more fun. | Swishes the brush tail round to one side and peeks over it. |
| `bloom_pip` | fawn | Fawn | Uncommon | `#C4E6B4` | `#FFD2AC` | Jump (`jump`) | All legs and wonder. Bows to every flower. | Dips its head in a tiny bow, ears flick out, then pops back up. |
| `foxfire_wick` | axolotl | Axolotl | Rare | `#FFC6D8` | `#F487A8` | Energy (`energy`) | Smiles at everything. Everything smiles back. | All six gill fronds ripple top to bottom, like a little wave hello. |
| `eclipse_orbit` | dragon | Dragon | Legendary | `#7FA9F2` | `#FFD166` | Power (`power`) | Tiny wings, big plans. Breathes warm air, not fire. | Three quick wing flutters and a tiny hop, as if take-off nearly worked. |

Names follow the Bear and Bunny (the species is the label; players build their own names from name pieces). Stats are from `StatCatalog` (heart, power, energy, jump, speed, smarts); the Fawn shares Jump with the Bunny.

## Signature colours

Each pal hatches in its own two colours and can still be repainted. Six different hues; the Legendary is the only one with a saturated body and a gold secondary. The body/hand/foot gradient is unchanged (primary blending to secondary at paw tips, toes and lower belly).

| Pal | Primary (body, head, ears, hands, feet) | Secondary | What the secondary colours |
|---|---|---|---|
| Puppy | `#FFE29A` butter | `#C4906E` cocoa milk | ear patches, snout pad, tail, charm |
| Kitten | `#CDC4F2` lavender | `#FFF1DE` cream | ear insides, snout pad, tail, charm |
| Fox | `#FFB08A` peach | `#FFF4E4` cream | ear insides, snout pad, brush tail, charm |
| Fawn | `#C4E6B4` spring green | `#FFD2AC` apricot | ear insides, antlers, snout pad, tail, charm |
| Axolotl | `#FFC6D8` blossom pink | `#F487A8` rose | gill fringes, snout pad, fin tail, charm |
| Dragon | `#7FA9F2` sky blue | `#FFD166` gold | horns, ear insides, snout pad, wings, spade tail, charm |

The hexes are also in each rig proposal: `palette.body`, `palette.secondary` and `signaturePalette`; `neutralPalette` holds the Bear/Bunny white `#FFFFFF` and grey `#A8A5AE`. **Coder note:** `PetCatalog` overwrites `color`/`accent` with `PetBaseColors` unless a pet has `ownPalette`; these six need `ownPalette = true` with the hexes above. Fixed on every pal: eye `#2B1A20`, nose `#F58CA5`, blush `#FFB0BC`, mouth ink `#5A2F33`.

## Shapes and triangles

| Pal | Species shape | Triangles (of 3,000) | EarL+R | EarInnerL+R | Tail | Wide x tall (studs) | Hat tilt |
|---|---|---|---|---|---|---|---|
| Puppy | Soft flop ears hanging beside the cheeks (left hangs, right half cocked); stubby wag tail. | 2,884 | 672 | 544 | 200 | 1.57 x 1.39 | 0° |
| Kitten | Short soft-triangle ears; thick tail that hooks up at the tip. | 2,668 | 576 | 264 | 360 | 0.97 x 1.58 | 18° |
| Fox | Tall ears with big insides; big brush tail sweeping out on the pal's right. | 2,716 | 624 | 264 | 360 | 1.11 x 1.79 | 24° |
| Fawn | Leaf ears held out sideways; two antler buds with one branch each (inside the EarInner meshes). | 2,920 | 576 | 696 | 180 | 1.55 x 1.60 | 22° |
| Axolotl | Three gill fronds a side (one EarL/EarR mesh each) with fringes (EarInner); tall paddle-fin tail. | 2,812 | 768 | 336 | 240 | 1.75 x 1.48 | 0° |
| Dragon | Round horns (inside EarInner), small fin ears, and two scalloped wings plus a spade tail (all one Tail mesh). | 2,932 | 320 | 432 | 712 | 1.75 x 1.58 | 16° |

Bear v2 is 1,628 and the Bunny 2,508. Every pal: head 54% of height, eye line 41% up the head, eyes 16% of head width, 46 anchors, 78 of 78 wearable meshes within 0.03 studs of their Bear fit (`reports/<species>-report.json`).

## What is the same and what is new

- **Unchanged Bear meshes (already uploaded with the Bear/Bunny):** Body, HandL, HandR, FootL, FootR, CharmDot.
- **Same on all six, built by the Bunny's recipe:** Head (through the Bear v2 head's vertices, so hats fit), EyeL, EyeR, BlushL, BlushR, MouthSmile. Muzzle and Nose are the same on five; the Puppy's are a touch bigger. Eyes and blush sit 0.004 and 0.002 prouder than the first Bunny build (the beta 16 B4 eye-sink fix, baked in).
- **The species:** EarL, EarR (primary), EarInnerL, EarInnerR, Tail (secondary). No new piece roles. Horns, antlers, gill fringes and wings live inside those meshes.
- **Textures:** three, shared by all six, and pixel-identical to the Bunny's (`bunny-eye.png`, `bunny-mouth.png`, `bunny-blush.png`, checked). The Bunny's uploaded image ids can be reused; no new image uploads.

## Files for the coder

Per pal (`<species>` = puppy, kitten, fox, fawn, axolotl, dragon; `<Species>` capitalised):

| What | Path |
|---|---|
| FBX (19 meshes) | `assets/art-source/pets/pals-export/<species>.fbx` |
| Export manifest (sizes, centres, anchors) | `assets/art-source/pets/pals-export/<species>-export-manifest.json` |
| Rig proposal (BunnyRigDefinition's shape) | `assets/art-source/pets/<species>-rig-proposal.lua` |
| Source blend (with the Bear's wearables for fit checks) | `assets/art-source/pets/pet-<species>.blend` |
| Measures and fit | `artifacts/pals-2026-12-26/reports/<species>-report.json` |
| Textures (shared) | `assets/art-source/pets/pals-export/pals-textures/pal-eye.png`, `pal-mouth.png`, `pal-blush.png` |

Mesh names per role, in every FBX: `<Species>__Body`, `<Species>__Head`, `<Species>__EarL`, `<Species>__EarR`, `<Species>__EarInnerL`, `<Species>__EarInnerR`, `<Species>__Muzzle`, `<Species>__Nose`, `<Species>__MouthSmile`, `<Species>__EyeL`, `<Species>__EyeR`, `<Species>__BlushL`, `<Species>__BlushR`, `<Species>__Tail`, `<Species>__HandL`, `<Species>__HandR`, `<Species>__FootL`, `<Species>__FootR`, `<Species>__CharmDot`. Example: `Fox__EarInnerL`. (The .blend calls the mouth `Mouth`; it exports as `MouthSmile`, like the Bunny.)

The proposal keeps `id`, `status = "PROPOSAL ..."` and `savedId` as `scripts/build_pal_assets.py` expects, and adds `tier`, `name`, `description`, `signaturePalette`, `neutralPalette`. `anchorDeltaFromBear`, `earPose` (rest and hat), `replaces` and `inheritFromBear` are the Bunny's shape.

Rebuild: `blender -b assets/art-source/pets/pet-bear-v2-cute.blend --python assets/art-source/pets/build_pals.py -- <species>` (about 5 s). All six plus renders: `bash artifacts/pals-2026-12-26/run_all.sh`, then `python artifacts/pals-2026-12-26/build_sheets.py`.

## Things the rig will do, worth knowing

- **Ear roll:** the idle ear motion and the hat pose turn every `Ear*` piece about the EarL/EarR hinge. So the Fawn's antlers, the Dragon's horns and the Axolotl's fronds roll with the ears. On the Fawn, Fox, Kitten and Dragon the hat pose tips them out so a full hat sits between them (rendered with the sunhat and the beanie: `raw/<species>-sunhat-*.png`, `raw/<species>-grown-*.png`). Puppy and Axolotl ears are low on the sides: hat tilt 0.
- **Tail wag:** the Tail piece yaws about the Tail hinge. The Dragon's wings are in its Tail mesh, so they sway with the wag (it reads as a wing waggle). A Tail-slot item (Bow Tail, Heart Tail) replaces the Tail piece, which on the Dragon also hides the wings.
- **Growth features on the Dragon:** the horn feature sits just inside its own horns (four horns at stage 5) and the wing feature sits inside its own wings. Suggest excluding the `horns` and `wings` features for `dragon`, or accept the doubling.
- **Piercings:** Helix and Lobe anchors sit on the outer rim of the main ear (the middle frond on the Axolotl). Hoops and studs were rendered only on the sunhat outfit (star studs).

## Review notes (what changed after looking at the renders)

1. Kitten and Fox ear tips were too sharp: tip cap radius raised from 0.05 to 0.07, ears moved in from the head corners.
2. Kitten, Fox, Puppy and Dragon tails drooped to the floor (wrong bend sign): now they lift. Fox and Kitten tails swing further out so they show from the front.
3. Puppy ears stuck out sideways like buns: now rooted higher and hanging beside the cheeks.
4. Dragon wings were four round petals and read as a fairy bug: now one wing a side with a scalloped trailing edge. Horns thicker and shorter.
5. Inner ears were jagged where they cut into the ear: every inner-ear vertex is now dropped onto the real ear surface and lifted 0.0035, with more rows (the Puppy's patch has 19).
6. Axolotl fronds thickened. Fawn secondary changed from pale cream to apricot for contrast on green.

## Still weak

- Kitten and Fox are the closest pair in silhouette (both have soft-triangle ears). The Fox is told apart by taller ears and the brush tail; from straight behind at 96 px they are similar.
- The Dragon's front silhouette at 96 px is busy (horns, fin ears and wings merge into one spiky outline). It reads as special, and as a dragon in colour, less so in pure black.
- The Kitten's tail is hidden behind the body from straight in front.
- The Puppy reads as a puppy mostly from the ears; with no dog muzzle it could be taken for a lop bunny in the neutral colours.
- Faces are identical across pals by design (family look); only the Puppy's pad differs.

## Not checked

- Nothing was uploaded or opened in Roblox Studio: no in-engine render, no check of FBX import, mesh ids, the pi turn, or how the colours look under the game's lighting.
- No animation was tested: ear roll, tail wag, hat pose and blink are described from the rig code, and the hat pose was only posed in Blender.
- Only two outfits were rendered per pal (sunhat + hoodie + bell collar + star studs; beanie + beads + stage 5 horns and wings). Party hat, flower crown, eyewear, mouth and tail items were measured (78 of 78 within tolerance on the head and body) but not looked at.
- Horn and antler contact with hats is judged by eye from those renders; the `into_ears` number in the reports covers EarL/EarR at rest only.
- The squint poses still tuck the lower eye rim under the head, as on the Bear and Bunny.
