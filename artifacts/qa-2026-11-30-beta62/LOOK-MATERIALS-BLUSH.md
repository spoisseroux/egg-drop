# LOOK: Metallic, Frosted and the blush (beta 62 rows 2 and 10) — Fable, 2026-11-30

The rules are checked offline (`PetBlush.spec`, `MaterialCues.spec`). Metallic v2 was built and checked in Studio (below); the blush and Frosted were rendered on beta (63).

## Row 10: the blush follows the body

Spencer: "Should / does the cheek blush on the bear change with the color or something! Should it?"

Yes, it should, and now it does.

**Why it vanished.** The Bear's blush is a cut-out texture, a flat pink `#FFB0BC` with a soft edge. It wears its own SurfaceAppearance, so the part colour the code was writing never showed. One pink on every body: fine on white, gone on Cotton Candy, Bubblegum and Watermelon, a pale chalk spot on Dragonfruit.

**The rule** (`PetPalette.blushFor`, numbers in `PetPalette.Blush`):

| Body | Blush |
|---|---|
| Undyed, white, grey, very pale | the pet's own soft pink, untouched |
| Coloured, far from rose (blue, green, yellow, purple) | candy rose: hue 348, saturation .50, value .97 |
| Pink, red, magenta, orange-red | deeper and richer: the body's hue pulled half-way to rose, saturation at least .85, value x .62 |
| Dark (luma under .30) | a light rose: saturation .42, value + .5 |

The zones blend into each other, so a half-dosed colour never jumps.

**Why these.** A blush is "a bit more blood under the skin". On a light body that is a darker, redder patch; on a dark body a darker patch disappears, so it flips to a lighter one. On blue and green bodies it stays pink: a tinted-to-match blush reads as a bruise or a shadow. Candy rose is a touch stronger than the old pink because a saturated body eats a pale one.

**Check.** `blush-board.png` (made by `blush_board.py`): every catalogue colour, new blush on the left cheek, old pink on the right. Weakest contrast is Cinnamon at delta E 26; the spec holds a floor of 24. The old pink was 12 on Cotton Candy and 21 on Watermelon.

**Where it applies.** `PetPalette.resolve` returns `blush` and `cheek` (the resting colour), so every `GardenPetVisual` gets it: garden, previews, reveals, the Dash. `PetFace.paint` puts it on the cut-out through `SurfaceAppearance.Color`. The tint multiplies the pink, so it can only reach colours at or under `#FFB0BC` per channel; every blush the rule makes is in reach (spec). The Bunny shares the texture and the path. The 2D portraits and the three legacy pets keep their own pinks.

## Row 2: Metallic and Frosted

Spencer: "Can we build metallic and frosted? Is it possible with all the colors etc?"

Yes to both, on every colour. Both epic.

### Metallic v2 (2026-11-30): the chrome is painted in

**What went wrong with v1.** The beta (63) render read as glossy plastic with a white sticker on it. Two causes:

- A metal only looks like metal by what it reflects. The garden's reflections are set low (`EnvironmentSpecularScale` .2 to .25), and a small round pet reflects a smooth blue-to-green blur. Full metalness with low roughness, properly applied, still read as plastic on Dragonfruit and Bluebell.
- The streak was a white ellipsoid stuck to the head and tummy. It did not follow the surface or the light, so it read as a sticker. The Metal shell over the body only greyed the colour.

**The look now.** The reflection is drawn into the surface, the way chrome is drawn in a cartoon: flat bright areas, a hard edge, then dark lifting back to light. The maps are greyscale and the body colour tints them, so it works on every colour and nothing is ever brighter than the colour itself. Reads as a foil balloon or a chrome toy.

| | Two-tone pets (Bear, Bunny) | One-colour pets |
|---|---|---|
| Template | `BodyTwoToneMetallic` | `BodyMetallic` (also the Bear's and Bunny's muzzle and ear inners) |
| Why two layouts | The head sits on one row of the gradient UVs, so only bands that run round it can show | UV v runs down the pet and tiles about every two thirds of a head |
| Head | The face is the bright reflection, clean to just outside the eyes. A hard edge there drops to dark, which lifts in one long gradient round the side. A smaller pair at the back | One horizon line a tile: brightening to a lit line, a hard edge to a thin dark band, lifting back |
| Tummy, paws, feet | Polished domes: bright in the middle, darkening out to a hard edge against the body | The same horizon bands |
| Glow | The face and the dome middles | The lit line |

Shared numbers: metalness .65 (166/255), roughness 36/255, the glow a fixed .6 day and night through the surface's own mask (lit areas full, 30% under the rest so the pet is not dark at night). No shell, no streak, no colour shift: the cue (`PetMaterialCues.Specs.metallic`) puts up no parts.

**Rules I kept.**
- Darks never cross the face. An early pass had the dark band through the eyes: it read as a mask.
- No lit outline lines. A glowing thin line along an edge reads as a drawing on the pet, not a reflection.
- Dark bands stay thin on the one-colour pets for the same mask reason.

**Checked in Studio** (Pocket Pals Beta, Play, pets built by the real `GardenPetVisual`, the final maps put on their surfaces by hand), `renders/`:

| File | Shows |
|---|---|
| `metallic-v2-before-plain-surface.jpg` | The same five Bears with no painted map: the plastic read |
| `metallic-v2-day-bears.jpg` | Dragonfruit, Midnight, Bluebell, Lemon Zap, white. Garden, day |
| `metallic-v2-day-side.jpg` | The same row from the side; white close up |
| `metallic-v2-night-bears.jpg` | Garden, night |
| `metallic-v2-viewportframes.jpg` | ViewportFrames (no environment at all): five Bears, Wick, Orbit, the Bunny |
| `metallic-v2-day-one-colour-pets.jpg` | Orbit in Midnight, Wick in Lemon Zap |
| `metallic-v2-day-bunny-puddle.jpg` | The Bunny in Midnight; Puddle in Tide |

**Not checked, and known gaps.**
- **The repo's code path has not run in Studio.** Rojo was not running, so the renders are the maps, tint and glow set by hand on live pets to the values the code now writes. The template files, `Cues.emissive` and the cue with no parts are covered by the offline specs only. First beta build: look at one Metallic pet before anything else.
- **Puddle has no UVs**, so it samples one tone of the map: glossy metal, no bands. It does not read as chrome. Fixing it needs UVs on the Puddle mesh (an art pass), not a new map.
- Only five of the eight rigs were rendered: the Bear, the Bunny, Orbit, Wick, Puddle. Bloom Pip, Foxfire Wick and Eclipse Orbit share the one-colour layout (seen in a UV test) but were not rendered with the final map.
- White reads as silver with grey reflections. On the Bear that is a little panda-like from the front. I think it is right for chrome; say if not.
- Wick's horizon line sits at forehead height (where its UV tile falls) and can look like a cap.
- Not run on the reveal stage. It is the same surface in world light, so the garden renders should cover it, but nobody has watched a Metallic hatch.
- Not seen on a phone.
- The catalogue line now says "Shiny chrome, with bright reflections." (it described the streak). The strings CSV is regenerated; the cloud table still needs the usual sync before a publish.

**How to re-make the maps.** `python scripts/build_metallic_chrome_maps.py` writes the four PNGs to `assets/pet-materials/`. The band positions are the lists at the top of the script. Upload and ids: `assets/pet-materials/UPLOAD.md`.

### Frosted (unchanged)

| | Frosted |
|---|---|
| Surface | Matte (already verified) |
| Colour | 28% toward ice `(.90, .96, 1)`, 10% less saturated |
| Glow | x .35 |
| Shell | Ice, the frost colour, transparency .55, 1.035x |
| Mark | eight still frost specks on the body |
| Reads as | sea glass left in the freezer |

The coat and specks are ice white, or glacier blue where the body is nearer white (White, Moonbeam, the creams). Whichever stands further off. Checked for all 55 colours (spec).

**Told apart from the rest.** Matte is darker and chalky with nothing on it. Velvet has a dark centre and a bright fuzzy edge. Frosted is paler with an icy coat and specks. Glossy has a round catchlight; Metallic has hard-edged reflections and dark bands.

**Not done, on purpose.**
- No frost normal map. Puddle has no UVs and the rigs disagree on layout, so a patterned map would smear.
- No see-through on Frosted. That is Jelly's look, and a translucent body shows the face parts through it.
- Metalness is .65, not 1. A full metal has no colour of its own and goes dark in ViewportFrame previews and at night.

**Odds.** The Customization Egg's daily deal has two epic finishes more than before beta (62). Each still shows 1 day in 20 (`PaintRack.Every.epic`), and a row's weight is unchanged. `LookEggCatalog.Tables` is untouched, so no new PoolVersion. Metallic coming off the Hold reshuffles which days the epic finishes land on, from the cycle this ships in.

## Still needs a look
1. Metallic through the real code path on the first beta build, on a phone, and one real Metallic hatch on the reveal stage.
2. The Ice grain on Frosted's shell at pet size.
3. Phone side-by-side of all nine finishes on the Bear, day and night.
