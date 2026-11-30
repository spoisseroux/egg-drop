# LOOK: Metallic, Frosted and the blush (beta 62 rows 2 and 10) — Fable, 2026-11-30

The rules are checked offline (`PetBlush.spec`, `MaterialCues.spec`). Metallic v3 was built and checked in Studio (below); the blush and Frosted were rendered on beta (63).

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

### Metallic v3 (2026-11-30): a real reflection, nothing painted

**What went wrong before.**

- v1 (beta 63): glossy plastic with a white sticker. The garden's own reflections are set low (`EnvironmentSpecularScale` .2), so a metal surface on a small round pet reflects almost nothing.
- v2: I painted the reflection into the surface. Spencer: "um the gradients are like inverted? sometihng weird". He was right. The Bear's head sits on one row of its UVs, so painted bands can only run round it, never top to bottom: the head came out split into a bright half and a dark half (a panda mask on white), and the tummy dome was darker than the body round it, the opposite of light from above. Any painted map has this problem on these rigs. v2's maps and their script are deleted.

**The look now.** The reflection is the engine's own, so the light is always the right way up.

A bare part (no SurfaceAppearance) with `Reflectance` shows the real sky, at full strength, whatever the garden's reflection setting. So in the garden each body-colour piece of a Metallic pet wears a **mirror shell**: a bare copy of its mesh, SmoothPlastic, `Reflectance` 1, mostly see-through, a hair bigger than the piece. What you see is the body colour with the sky laid over it: sky and clouds on top, a horizon line, the body colour again underneath. It moves as the pet and the camera move. It needs no UVs, so it is the same on all eight rigs (Puddle included, which v2 could not do).

| | Value | Why |
|---|---|---|
| Surface under the shell | `BodyMetallic` / `BodyTwoToneMetallic`: metalness .65, roughness 36/255, plain (white map; the two-tone gradient on the Bear and Bunny) | a polished paint with a small hard highlight; keeps the two-tone tummy and tips |
| Shell size | the piece plus .0045 x the pet's scale a side (about .006 studs on a garden Bear) | the blush, mouth and eyes sit further out than that, so the face stays on top. At 1.02x the blush dimmed and the eyes got a blue rim |
| Mirror share | 14% on a black body up to 20% on a white one, by the colour's brightness | the sky is far brighter than a dark colour: at one share for all, Midnight turned sky blue. At 24% white turned ice blue and read as Frosted |
| Daylight | full by day, fading through dusk, none at night | a night sky is dark, so a night mirror puts the dark on top of the pet: the same "inverted" read |
| Which pieces | body-colour pieces only | the muzzle, ear inners, hands and feet in the second colour stay clean; never the face, a charm or a wearable |
| Glow | the ordinary pet glow x .6 | v2's fixed painted glow is gone |
| Colour | the catalogue colour, untouched | darkening it under the mirror turned Lemon Zap lime |

No streak, no catchlight blobs, no colour shift.

**Night and previews.** At night and in a ViewportFrame (no sky there: the mirror only greys the pet) there are no shells. The pet wears the surface alone: polished paint, brighter on top, darker underneath, a small sharp highlight, the usual night glow. It is clean and it is not chrome. That is the honest limit: the chrome read needs a sky.

**Checked in Studio** (Pocket Pals Beta, Play; the repo's changed `PetMaterialCues`, `PetMaterials` and `GardenPetVisual` running in a cloned client folder, pets built by `GardenPetVisual.new` with `paintMat = "metallic"`, the two templates swapped to the new maps for the session), `renders/`:

| File | Shows |
|---|---|
| `metallic-v3-before-v2-day.jpg`, `metallic-v3-before-v2-night.jpg` | v2 from the same camera: the split heads and dark tummies |
| `metallic-v3-day-bears.jpg` | Dragonfruit, Midnight, Bluebell, Lemon Zap, white. Garden, day, final numbers |
| `metallic-v3-day-close.jpg` | close up: faces clean, no z-fighting |
| `metallic-v3-day-back.jpg` | from behind: the horizon across the heads |
| `metallic-v3-day-bunny-one-colour-pets.jpg` | the Bunny (Midnight; Dragonfruit with Lemon Zap), Orbit, Wick, Puddle |
| `metallic-v3-day-other-rigs-two-tone.jpg` | Bloom Pip, Foxfire Wick, Eclipse Orbit (x2), the Bear in Tide with a Dragonfruit second colour |
| `metallic-v3-golden-bears.jpg` | golden hour (daylight .55, the mirror at two thirds): a warm pink sky on them |
| `metallic-v3-night-bears.jpg` | night: no mirror, the glow |
| `metallic-v3-viewportframes.jpg` | ViewportFrames: five Bears, the Bunny, Orbit, Wick |

The close, back, Bunny and other-rigs renders were taken with the white share at 24%; the final is 20% (the day-bears and golden renders). The difference only shows on white and the palest colours.

**Not checked, and known gaps.**
- **Not run through Rojo.** The changed Lua ran in Play as patched copies of the Studio modules (the same edits as the repo's), not as a synced build. First beta build: look at one Metallic pet in the garden before anything else.
- **Not seen on a phone.** The shell sits about .006 studs off the surface. No z-fighting on desktop at any distance I tried; a phone's depth buffer is coarser. If it shimmers, raise `mirror.pad` (and watch the blush).
- **Previews and night are polished paint, not chrome** (above).
- Under golden hour the pale colours wash toward the pink sky (Bluebell goes lilac). It is what a mirror does; say if it is too much.
- Cost: one extra see-through mesh per body-colour piece while the mirror is up (nine on the Bear, eight on the Bunny, two to four on the one-colour pets). Fine for a few Metallic pets; a garden full of them has not been timed.
- Not run on the reveal stage or with clothes on. A wearable that hugs the body closer than the shell would get the sky over it.
- The catalogue line still says "Shiny chrome, with bright reflections." No string changed.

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

**Told apart from the rest.** Matte is darker and chalky with nothing on it. Velvet has a dark centre and a bright fuzzy edge. Frosted is paler with an icy coat and specks. Glossy has a round catchlight; Metallic mirrors the sky by day.

**Not done, on purpose.**
- No frost normal map. Puddle has no UVs and the rigs disagree on layout, so a patterned map would smear.
- No see-through on Frosted. That is Jelly's look, and a translucent body shows the face parts through it.
- Metalness is .65, not 1. A full metal has no colour of its own and goes dark in ViewportFrame previews and at night.
- No painted reflections on Metallic (v2): the rigs' UVs cannot carry a top-to-bottom gradient.

**Odds.** The Customization Egg's daily deal has two epic finishes more than before beta (62). Each still shows 1 day in 20 (`PaintRack.Every.epic`), and a row's weight is unchanged. `LookEggCatalog.Tables` is untouched, so no new PoolVersion. Metallic coming off the Hold reshuffles which days the epic finishes land on, from the cycle this ships in.

## Still needs a look
1. Metallic v3 on the first beta build: in the garden by day, on a phone (shimmer on the shell?), and one real Metallic hatch on the reveal stage.
2. The Ice grain on Frosted's shell at pet size.
3. Phone side-by-side of all nine finishes on the Bear, day and night.
