# LOOK: Metallic, Frosted and the blush (beta 62 rows 2 and 10) — Fable, 2026-11-30

Not rendered in Studio. The rules are checked offline (`PetBlush.spec`, `MaterialCues.spec`); the looks need a native pass (`assets/pet-materials/UPLOAD.md`).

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

**The block was** the body's SurfaceAppearance: it hides `Enum.Material`, so Metal and Glass on the body do nothing. Two ways round it, both used:

1. **Authored surface.** A SurfaceAppearance can't be made at runtime, but the project already clones authored ones from `ReplicatedStorage.PetMaterials`. Metallic gets its own (`BodyMetallic`, `BodyTwoToneMetallic`): metalness .65, roughness 58/255.
2. **Shells.** The rim shell is a bare copy of the mesh with no surface, so the engine materials show on it. Metallic's shell is Metal, Frosted's is Ice.

| | Metallic | Frosted |
|---|---|---|
| Surface | `BodyMetallic` once verified; Glossy until then | Matte (already verified) |
| Colour | 12% darker, 8% richer | 28% toward ice `(.90, .96, 1)`, 10% less saturated |
| Glow | x .6 | x .35 |
| Shell | Metal, colour lightened 45%, transparency .62, Reflectance .35 | Ice, the frost colour, transparency .55, 1.035x |
| Mark | a long hard streak on head and tummy (30% of head width, a quarter as tall) | eight still frost specks on the body |
| Reads as | polished coloured metal | sea glass left in the freezer |

**Every colour.** Nothing is a fixed tint; each cue is worked out from the body colour.
- Metallic on white would be white-on-white, so the tone drops value 12%: white becomes light silver and the white streak shows. Checked for all 55 colours (spec).
- Frosted's coat and specks are ice white, or glacier blue where the body is nearer white (White, Moonbeam, the creams). Whichever stands further off. Checked for all 55 (spec).
- The tummy and ears (tone-on-tone) take the same tone as the body, through the surface tint.

**Told apart from the rest.** Matte is darker and chalky with nothing on it. Velvet has a dark centre and a bright fuzzy edge. Frosted is paler with an icy coat and specks. Glossy has a round catchlight; Metallic has a band, a darker body and a metal skin.

**Not done, on purpose.**
- No frost normal map. Two of the rigs have no recorded UVs, so a patterned map would smear or tilt the shading on them. The Ice shell carries the grain instead.
- No see-through on Frosted. That is Jelly's look, and a translucent body shows the face parts through it.
- Metalness is .65, not 1. A full metal has no colour of its own and goes dark in ViewportFrame previews and at night; the Bear's two-tone body has no day glow to lift it.

**Odds.** The Customization Egg's daily deal gains two epic finishes. Each still shows 1 day in 20 (`PaintRack.Every.epic`), and a row's weight is unchanged. `LookEggCatalog.Tables` is untouched, so no new PoolVersion. As with any new id, the days existing epic finishes land on reshuffle from the cycle this ships in.

## Needs a look in Studio
1. The Metallic surface in a ViewportFrame: does the colour hold? (`UPLOAD.md`)
2. Metal and Ice grain on the shells at pet size.
3. The blush tint on the Bear's cut-out: Dragonfruit, Cotton Candy, Midnight, Tide.
4. Phone side-by-side of all nine finishes on the Bear, day and night.
