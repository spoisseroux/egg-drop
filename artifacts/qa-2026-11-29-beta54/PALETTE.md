# Paint palette and finishes (Fable, 2026-11-29, beta 54 note 7)

Creative brief for the Paint Egg colour system. Spencer's rules: many colours in ranges, a random deal each day, a fixed
tier per colour (common, rare, epic, sparkle; rarer ones show less often), a colour is a single pick (no mixing), owned
colours are skipped, and finishes are rarer than colours, except Matte.

![Swatch board](palette-board.png)

`palette-board.png` is drawn by `palette_board.py` (PIL, no generated art). The script holds the colour list and prints
every check quoted below; edit colours there and re-run it. **Not checked in Studio:** these are sRGB swatches, not
renders on a pet. See "To verify on a pet" at the end.

## How a colour reaches a pet today (what this palette assumes)

- A pet's body parts are white MeshParts with an authored SurfaceAppearance (`Body`: white albedo, emissive mask, nonmetal,
  roughness 82). The colour is one Color3 per channel (`body`, `secondary`), written as the tint (`PetPalette.resolve`,
  `PetMaterials`). Runtime code only writes tint and strength; it never builds a SurfaceAppearance.
- Today a pot tints from white by dose (`Hue.DoseWeights`), and two pots blend (`Hue.Mixes`). With single picks, **each hex
  below is the body colour at full strength**: the light / soft / medium shades replace dosing.
- The face is separate parts with per-pet colours (`PetRigDefinitions` palette): face ink Bear `#443641`, Bunny `#404149`;
  blush Bear `#D9A6A2`, Bunny `#D6AFB0`; eye whites ivory. Paint never touches them.

## Today's colours, kept

"9 hue entries" is `Hue.Order` (4) plus `Hue.Items` (5): four distinct pots and the Reset jar.

| Kept id | Name | Hex | Now |
|---|---|---|---|
| `rose` | Rose | `#FF327A` | Pinks, vivid, common |
| `tide` | Tide | `#008DFF` | Blues, vivid, common |
| `citrus` | Citrus | `#FFCC00` | Yellows, vivid, common |
| `iris` | Iris | `#9350FF` | Purples, vivid, common |
| `reset` | Reset Hue | `#D4F8FF` | Not a paint colour. Never rolled (since 2026-11-13). The id stays reserved; never reuse it. |

All four are common: every player who painted already holds them, so they are the starter set.

Four of the six two-pot mix colours come back as single picks with their exact hex and a new id: `tangerine` `#FF733A`
(was `citrus:rose`), `dragonfruit` `#E333BE` (`iris:rose`), `clover` `#00BE77` (`citrus:tide`), `blueberry` `#5859F1`
(`iris:tide`). Two do not, because they sit too close to a kept pot: Rose + Tide `#AC4BFA` is 4.2 from Iris, and
Citrus + Iris `#EE6997` is 8.1 from Rose. A pet's saved mix (`row.mix`) or dosed blend is not any catalogue hex anyway
(it is a tint from white), so Opus decides the migration; my ask is that **a painted pet keeps the look it has until the
player repaints it**.

## Colours: 55 in 11 families

Tier count: **common 31, rare 14, epic 5, sparkle 5.**

Tier logic, so new colours can be placed later without a debate:

- **Common:** light, soft and medium shades, the four kept pots, and all pastels. Everyday colours.
- **Rare:** the deep shade of a family and the strongest vivid (Cherry Pop, Mermaid, Ocean, Chocolate).
- **Epic:** the extremes: neon (Lemon Zap, Lime Fizz) and near-black (Midnight, Galaxy, Liquorice).
- **Sparkle:** five specials, one each in Pinks, Yellows, Greens, Teals and Neutrals. See below.

Ids are permanent: once shipped, an id is never renamed, recoloured or reused. A retired colour keeps its id.
"Face ink" is the lowest WCAG contrast of the body colour against the two face inks; "Blush" is the lowest CIEDE2000
distance to the two blush colours. Flags: **face** = contrast under 2.0, the face needs a tweak; **watch** = 2.0 to 3.0,
check the render (today's Rose and Iris are in this band and ship).

### Reds

| id | Name | Hex | Shade | Tier | Kept from today | Face ink | Blush | Flag |
|---|---|---|---|---|---|---|---|---|
| `watermelon` | Watermelon | `#FF8A8F` | light | common |  | 4.5 | 11 |  |
| `strawberry` | Strawberry | `#F2545E` | medium | common |  | 3.0 | 20 | watch |
| `cherry_pop` | Cherry Pop | `#E01224` | vivid | rare |  | 2.1 | 29 | watch |
| `ruby_jam` | Ruby Jam | `#A3162E` | deep | rare |  | 1.3 | 39 | face |

### Pinks

| id | Name | Hex | Shade | Tier | Kept from today | Face ink | Blush | Flag |
|---|---|---|---|---|---|---|---|---|
| `cotton_candy` | Cotton Candy | `#FFBDDA` | light | common |  | 6.5 | 12 |  |
| `bubblegum` | Bubblegum | `#FF86BC` | soft | common |  | 4.5 | 17 |  |
| `rose` | Rose | `#FF327A` | vivid | common | pot rose | 2.9 | 23 | watch |
| `dragonfruit` | Dragonfruit | `#E333BE` | vivid | rare |  | 2.6 | 30 | watch |
| `raspberry` | Raspberry | `#AD1F60` | deep | rare |  | 1.5 | 36 | face |
| `pixie_pink` | Pixie Pink | `#FF6BF2` | special | sparkle |  | 4.2 | 26 |  |

### Oranges

| id | Name | Hex | Shade | Tier | Kept from today | Face ink | Blush | Flag |
|---|---|---|---|---|---|---|---|---|
| `peach_fuzz` | Peach Fuzz | `#FFBE94` | light | common |  | 6.3 | 15 |  |
| `cantaloupe` | Cantaloupe | `#FF9238` | soft | common |  | 4.6 | 22 |  |
| `tangerine` | Tangerine | `#FF733A` | vivid | common |  | 3.8 | 21 |  |
| `pumpkin` | Pumpkin | `#D9520A` | deep | rare |  | 2.5 | 27 | watch |

### Yellows

| id | Name | Hex | Shade | Tier | Kept from today | Face ink | Blush | Flag |
|---|---|---|---|---|---|---|---|---|
| `buttercup` | Buttercup | `#FFE88A` | light | common |  | 8.3 | 32 |  |
| `citrus` | Citrus | `#FFCC00` | vivid | common | pot citrus | 6.7 | 35 |  |
| `honey` | Honey | `#F2A40F` | deep | common |  | 4.9 | 28 |  |
| `lemon_zap` | Lemon Zap | `#FFF21F` | vivid | epic |  | 8.7 | 41 |  |
| `treasure_gold` | Treasure Gold | `#BF9A32` | special | sparkle |  | 3.8 | 29 |  |

### Greens

| id | Name | Hex | Shade | Tier | Kept from today | Face ink | Blush | Flag |
|---|---|---|---|---|---|---|---|---|
| `spring_leaf` | Spring Leaf | `#B7E08C` | light | common |  | 6.8 | 38 |  |
| `green_apple` | Green Apple | `#55BF38` | medium | common |  | 4.3 | 46 |  |
| `clover` | Clover | `#00BE77` | vivid | common |  | 4.2 | 46 |  |
| `pine_tree` | Pine Tree | `#1F7A40` | deep | rare |  | 1.9 | 49 | face |
| `lime_fizz` | Lime Fizz | `#B9F20D` | vivid | epic |  | 7.6 | 46 |  |
| `glow_worm` | Glow Worm | `#3DFF62` | special | sparkle |  | 7.6 | 52 |  |

### Teals

| id | Name | Hex | Shade | Tier | Kept from today | Face ink | Blush | Flag |
|---|---|---|---|---|---|---|---|---|
| `sea_glass` | Sea Glass | `#96E6D8` | light | common |  | 7.1 | 41 |  |
| `lagoon` | Lagoon | `#22C7B8` | medium | common |  | 4.8 | 42 |  |
| `mermaid` | Mermaid | `#009AA6` | vivid | rare |  | 3.0 | 52 | watch |
| `deep_sea` | Deep Sea | `#0C6470` | deep | rare |  | 1.5 | 55 | face |
| `aurora` | Aurora | `#4DFFD9` | special | sparkle |  | 8.0 | 46 |  |

### Blues

| id | Name | Hex | Shade | Tier | Kept from today | Face ink | Blush | Flag |
|---|---|---|---|---|---|---|---|---|
| `sky_blue` | Sky Blue | `#93CEFF` | light | common |  | 6.0 | 32 |  |
| `bluebell` | Bluebell | `#7DA0F2` | soft | common |  | 4.0 | 29 |  |
| `tide` | Tide | `#008DFF` | vivid | common | pot tide | 3.0 | 36 |  |
| `blueberry` | Blueberry | `#5859F1` | medium | rare |  | 2.0 | 40 | face |
| `ocean` | Ocean | `#0E4CAD` | deep | rare |  | 1.3 | 48 | face |
| `midnight` | Midnight | `#13285C` | deep | epic |  | 1.2 | 58 | face |

### Purples

| id | Name | Hex | Shade | Tier | Kept from today | Face ink | Blush | Flag |
|---|---|---|---|---|---|---|---|---|
| `lilac` | Lilac | `#CFB5FF` | light | common |  | 5.7 | 22 |  |
| `grape_soda` | Grape Soda | `#B57BEB` | soft | common |  | 3.4 | 28 |  |
| `iris` | Iris | `#9350FF` | vivid | common | pot iris | 2.3 | 37 | watch |
| `plum` | Plum | `#80309E` | deep | rare |  | 1.4 | 44 | face |
| `galaxy` | Galaxy | `#3F1873` | deep | epic |  | 1.2 | 58 | face |

### Browns

| id | Name | Hex | Shade | Tier | Kept from today | Face ink | Blush | Flag |
|---|---|---|---|---|---|---|---|---|
| `cookie_dough` | Cookie Dough | `#E6C8A0` | light | common |  | 6.3 | 19 |  |
| `caramel` | Caramel | `#C98D4E` | medium | common |  | 3.6 | 21 |  |
| `cinnamon` | Cinnamon | `#A35A2B` | medium | rare |  | 2.0 | 28 | face |
| `chocolate` | Chocolate | `#6B4029` | deep | rare |  | 1.2 | 41 | face |

### Neutrals

| id | Name | Hex | Shade | Tier | Kept from today | Face ink | Blush | Flag |
|---|---|---|---|---|---|---|---|---|
| `pebble` | Pebble | `#BCC0C9` | light | common |  | 5.6 | 17 |  |
| `stormcloud` | Stormcloud | `#7E8696` | medium | common |  | 2.8 | 24 | watch |
| `charcoal` | Charcoal | `#474B57` | deep | rare |  | 1.2 | 45 | face |
| `liquorice` | Liquorice | `#1F1F26` | deep | epic |  | 1.4 | 58 | face |
| `moonbeam` | Moonbeam | `#DCE8FF` | special | sparkle |  | 8.2 | 23 |  |

### Pastels

| id | Name | Hex | Shade | Tier | Kept from today | Face ink | Blush | Flag |
|---|---|---|---|---|---|---|---|---|
| `mint_cream` | Mint Cream | `#C6F5DD` | light | common |  | 8.5 | 39 |  |
| `baby_blue` | Baby Blue | `#B8DBFF` | light | common |  | 7.1 | 29 |  |
| `lavender_milk` | Lavender Milk | `#E6D9FF` | light | common |  | 7.6 | 18 |  |
| `peaches_cream` | Peaches and Cream | `#FFDCC7` | light | common |  | 7.9 | 14 |  |
| `lemon_chiffon` | Lemon Chiffon | `#FFF5B8` | light | common |  | 9.2 | 31 |  |

## Sparkle colours: what each needs

Each is one Color3, so all five work with today's renderer. What makes them special is brightness plus the reveal, not a
second colour. `PetMaterialConfig.Profiles.Body` already has a day and night glow strength and the runtime may write
strength, so "glow boost" below is a per-colour strength value, not a new asset. I have not checked in Studio how far
strength can go before a neon body loses its shading. [PLACEHOLDER] values: tune on a phone.

| id | Name | Hex | Feel | Needs |
|---|---|---|---|---|
| `moonbeam` | Moonbeam | `#DCE8FF` | Icy white-blue that glows after dark | Night glow boost (about 0.46 to 0.7). Nothing else |
| `treasure_gold` | Treasure Gold | `#BF9A32` | Old gold coin | Nothing as a colour. Looks like real gold only with the Metallic finish, which is not shippable yet (below) |
| `glow_worm` | Glow Worm | `#3DFF62` | Neon green nightlight | Day and night glow boost |
| `aurora` | Aurora | `#4DFFD9` | Neon aqua | Day and night glow boost |
| `pixie_pink` | Pixie Pink | `#FF6BF2` | Neon fairy pink | Day and night glow boost |

A true two-tone or pearlescent sparkle is **not** a single Color3. Two-tone exists (`BodyTwoTone` packs: part colour is
the primary, surface tint the secondary) but it is driven by the player's own second-colour channel. A sparkle that sets
both would need a new rule in `PetPalette.resolve` and the save; I do not ask for it in this slice. Pearlescent is a
finish, not a colour (Pearl, below).

Every sparkle should use the Outfit Egg's sparkle reveal treatment and the same word, "Sparkle".

## Finishes (materials)

Only finishes the pet's parts can render: an authored, NativeVerified SurfaceAppearance template in the `PetMaterials`
pack (and its two-tone twin). `Enum.Material` is not an option on these parts: the SurfaceAppearance replaces it, and
dropping the SurfaceAppearance loses the emissive mask. Finishes are single picks like colours: a named finish selects one
template, and the 7-tick dose slider goes away. Ids come from `MaterialCatalog` / `LookEggCatalog` where they exist.

| id | Name | Tier | Template | State | On a pet |
|---|---|---|---|---|---|
| `standard` | Original | free | `Body` (roughness 82) | Shipping | The default soft vinyl-toy sheen. Always owned |
| `matte` | Matte | **common** | `BodyMatte` (roughness 255) | Shipping | Chalky and flat, no highlight. A felt toy. The lowest finish, as Spencer asked |
| `satin` | Satin | rare | `BodySheenP1` (roughness 58) | Template exists (sheen stop +1); new id | A soft, wide highlight. Like a balloon |
| `gloss` | Glossy | rare | `BodyGloss` (roughness 36) | Shipping | A sharp highlight, wet candy shell |
| `glassy` | Glassy | epic | `BodySheenP3` (roughness 14) | Template exists (sheen stop +3); new id | Mirror-bright highlight, polished marble |
| `jelly` | Jelly | epic | `BodyJelly` + two-tone twin | Shipping (the full see-through stage) | See-through gummy body; face and charms stay solid |
| `metal` | Metallic | epic | `BodyMetal` (metalness 255, roughness 82) | **Not shippable yet:** a candidate template, not NativeVerified (`assets/pet-materials/README.md`) | Coloured chrome that reflects the garden. Pairs with Treasure Gold |
| `pearl_edge` | Pearl | sparkle | `BodyPearl` | **Needs a new asset:** the id is data-only (pool 3), no template | Satin body with a pale rim sheen, like a pearl bead |
| `speckle_satin` | Glitter | sparkle | `BodySpeckle` | **Needs a new asset:** the id is data-only, no template. Needs a speckle roughness map (maybe a normal map too) | Fine sparkles that catch the light as the pet moves |

Finish tiers: **common 1 (Matte), rare 2 (Satin, Glossy), epic 3 (Glassy, Jelly, Metallic), sparkle 2 (Pearl, Glitter).**
Shippable with no new art: Matte, Satin, Glossy, Glassy, Jelly. Finishes are rarer than colours overall: 31 of 55 colours
are common, 1 of 8 finishes is. The old dose stops between Original and Matte (sheen -1, -2) are not offered: Matte is the
one flat finish.

## Readability

Method: sRGB hex, CIEDE2000 for distance, WCAG contrast for the face ink. The script reports any breach.

- **Minimum distance used:** 10.0 between two colours of one family, 5.0 between any two colours. Achieved: 10.2 in a
  family (Sea Glass / Aurora), 6.0 overall (Sky Blue / Baby Blue, different families).
- **Blush:** limit 8.0; none flagged. The four closest are Watermelon 11.3, Cotton Candy 11.8, Peaches and Cream 14.4 and
  Peach Fuzz 14.8: blush is faint on them (as it is on the board). Acceptable, but look at these four first in Studio.
- **Face ink, needs a tweak (13):** Ruby Jam, Raspberry, Pine Tree, Deep Sea, Blueberry, Ocean, Midnight, Plum, Galaxy,
  Cinnamon, Chocolate, Charcoal, Liquorice (contrast 1.2 to 2.0). The dark face ink and mouth sink into the body.
  Charcoal `#474B57` is nearly the ink colour itself. Blueberry (1.99) and Cinnamon (1.96) are on the line.
- **Face ink, watch (8):** Strawberry, Cherry Pop, Rose, Dragonfruit, Pumpkin, Mermaid, Iris, Stormcloud (2.0 to 3.0).
  Rose and Iris ship today at full dose, so this band is likely fine; confirm on the render.

The face-contrast tweak I propose (one rule, no per-colour art): when the body colour's contrast against the pet's face ink
is under 2.0, draw the face ink and mouth in the pet's ivory (`palette.ivory`, `#FFF6E9` / `#FFFAF0`) instead. Ivory
against the 13 flagged colours is 4.8:1 or better (Cinnamon and Blueberry 4.8, Midnight 13.2). The eye whites are ivory
already, so on these colours the eye would be all ivory: it may need the ink kept as a thin pupil. That is the part to
judge on a render. The rule is a small addition where `PetPalette.resolve` returns `face` and `mouth`; how is Opus's call.

Until the tweak exists, hold the 13 flagged colours out of the deal instead of shipping unreadable faces. That leaves 42:
common 31, rare 4, epic 2, sparkle 5, which is too thin on rare and epic, so the tweak should land with the palette.

Jelly on the 13 flagged colours also needs a look: a see-through dark body may read muddy.

## Daily deal, as I would like it to look (for Opus to shape)

- Deal by family so a day reads as a set, not noise: for example 8 colours a day from 3 or 4 families, light to deep.
- Tier decides how often a colour is dealt and its odds on the day, as the Outfit Egg does (`DailyRack` weights: common 18,
  uncommon 12, rare 6, epic 2, sparkle a flat 1%). Colours have no "uncommon"; the same weights without it fit.
- At most one sparkle colour, and at most one finish of epic or above, on a day.
- Owned colours leave the pool (Spencer's answer 3).

## To verify on a pet (not done here)

1. Bear and Bunny in each of the 55 colours in the garden, by day and night. The emissive glow lifts dark colours, so the
   near-blacks and deep shades may render lighter than their hex.
2. The 13 **face** colours with and without the ivory rule.
3. The four low-blush colours.
4. The five sparkles with their glow boost beside their plain neighbours (Glow Worm beside Lime Fizz and Spring Leaf).
5. Satin, Glossy and Glassy side by side on a phone: if two are not told apart at a glance, drop Glassy.
