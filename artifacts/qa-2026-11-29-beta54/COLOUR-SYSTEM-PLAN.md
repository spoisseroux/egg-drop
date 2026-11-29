# Colour system: build plan (Opus, 2026-11-29)

Source: FEEDBACK.md note 7 and Spencer's answers. Plan only; architect review and a go before code.

## Today, precisely

- **Pots:** 4 (`rose`, `tide`, `citrus`, `iris`; `reset` retired but valid), consumable counts in `hueInventory`. `hueUse` spends one and adds a dose (0..5) to `petHues[pet].main|secondary`.
- **Colours mix today.** `Hue.resolveTarget(counts)` averages, in linear RGB, one anchor per dose level (the set of pots at or above it: 4 pots, 6 pair `Mixes`, 5 three/four-pot hexes), weighted by set size. `PetPalette.resolve` tints the base towards it by `DoseWeights` (1 dose 44%, 5 doses 100%). PaintPanel's 10 swatches are 4 pots plus 6 mixes; a mix swatch alternates its two pots. Shine stacks too: gloss +1, matte -1, jelly +1 on `petFinish` (-3..3, 0..3).
- **Paint Egg** (`lookBuy`) rolls pots, shine jars and missing charms from fixed `Tables`; `lookdaily` (off by default) only moves 23% onto one pot a day.
- **`materialUnlocks`** are strictly validated (an unknown id fails the load), so new materials can't go there.

## Goal

Many colours in families and shades (light, medium, vivid blue...). A random daily selection in the Paint Egg; each tier fixed; super rares turn up less often. Materials the same, rarer except Matte. Single pick, no mixing. Owned items skipped (no duplicates). Unlocked only from eggs: no buying, no levels.

## Data model

`src/shared/ColourCatalog.lua` (pure) is generated from Fable's PALETTE.md.

| Field | Rule |
|---|---|
| `id` | `^[a-z][a-z0-9_]*$`, up to 32 characters, for example `blue_light`. Written once and **never renamed, reused or removed** |
| `family`, `shade` | From fixed ordered lists (`Families`, `Shades`) |
| `tier` | `common`, `rare`, `epic` or `sparkle`. Fixed once shipped |
| `hex` | The rendered colour, used on either channel at full strength |
| `legacy` | Optional `rose`, `tide`, `citrus` or `iris`: the old pot this colour equals |
| `retired` | Optional. Never dealt again; owners keep it and can still wear it |

- **Materials** (architect review 1): `{id, tier, profile}`. Matte is common (Spencer), Satin (`BodySheenP1`) and Glossy are rare, and Jelly is epic. Glassy is epic but held until a phone side-by-side passes. Metallic, Pearl and Glitter have no rows and are never dealt.
- **Hold (tunable):** the 13 face-ink colours wait for the render check, Treasure Gold waits for Metallic, and Glassy waits for the side-by-side. Held ids are never dealt. Owners keep wearing them.
- **Face ink** (review 5): `palette_board.py --lua` writes `ColourRows.lua` with `ink="ivory"` on the 13 face rows. There is no contrast maths at run time. `PetPalette.resolve` turns only the `mouth` ivory, and only while the body wears an ink row. `face` (the eyes) never changes, and dosed blends never flip.
- **Needed from PALETTE.md:**
  - Colour columns: `id | name | family | shade | tier | hex | legacy`.
  - Material columns: `id | name | tier | profile`.
  - The ordered `Families` and `Shades` lists.
  - At least 4 common, 3 rare, 2 epic and 1 sparkle colour.
- **Ids stay stable:** a frozen `ColourIds` list. The spec fails if any id goes missing or moves. Rows are append-only.

## Ownership (recommended: permanent, account-wide)

An owned colour is yours for good, on every pet (like toy colours); wearing is free and unlimited. No jars for new colours.

- **Save:** in the tolerant `rack` field (the `rack.toy` pattern): older builds keep it as unknown data, so no load can fail.
  - `rack.paint = {owned={colourId=true}, mats={materialId=true}, worn={[petId]={main=, secondary=, mat=}}}`
  - `worn` values are an id, `"original"` (white) or missing.
  - Malformed: refuses paint actions only, never written over. Unknown ids: kept, not drawn, not counted.
- **Rendering:** a known worn id wins its channel; otherwise `petHues` and `petFinish` render exactly as today. Nothing is rewritten.
- **Derived ownership** (read-time, never written, never re-granted). A save owns a pot's `legacy` colour if any of these hold:
  - `hueInventory[pot]>0`
  - that pot has any dose
  - its `lookFound` bit is set

  Shine (review 4) is derived per finish:
  - **Glossy only** (never Satin or Glassy): a gloss jar, sheen > 0, the gloss `lookFound` bit, or `materialUnlocks.gloss`.
  - **Matte:** sheen < 0, a matte jar, its bit, or the unlock.
  - **Jelly:** a Jelly stage > 0, a jar, its bit, or the unlock.
  - **Metallic:** a `materialUnlocks.metal` owner keeps it, and it renders Standard until verified.

  The deal skips derived items, and the onboarding pot gift works unchanged.
- **One appearance builder** (review 6): `Hue.appearance(…, worn)` carries `mainColour`, `secondaryColour` and `paintMat` for every `Palette.resolve` caller and for what other players see. The client's `appearanceFor` overlays the snapshot's worn picks.

## Daily deal

`src/shared/PaintRack.lua` builds a `DailyRack.view`-shaped table, reusing `Rack.roll`, `Rack.poolKey`, `RackState.apply` (new entry `Eggs.paint`), `Hatching.rackEgg` and RackShop's buyer, sheet and reveal.

- **Day:** `DailyRack.today` (`DailyContracts.dayOf`, 05:00 UTC, server clock). The client sends it back; stale = `DayChanged`, no charge.
- **Appearance rate** (review 2): each colour or finish is dealt on exactly one day in `Every[tier]` days: common 6, rare 10, epic 20, sparkle 30 [PLACEHOLDER].
  - In cycle `floor(day / Every)`, the tier's ids are sorted by `Rack.hash`, and position i is dealt on day `i mod Every`.
  - So the chance falls as the tier rises, whatever the pool size. The Hold changes no rate.
  - No id repeats in a day, and there is at most one sparkle and one epic finish a day.
  - The spec proves the rate for every tier.
- **Charms:** every missing egg charm is an epic row, every day.
- **Weights [PLACEHOLDER]:** common 18, rare 6, epic 2 (exact integers), sparkle a flat 1% (`SparkleShare`), drawn with the `legendary` pill and cue.
- **Owned** rows show "Owned", 0 units. All owned: the egg rests ("New colours tomorrow"), never a 100% sparkle. Daily cap: picks + 1.
- **Restricted players** never roll: first unowned pick, commons first, then deal order; never the sparkle.
- **No pity** (Spencer cut it, with no grandfathering). **Price** 12 Stars [PLACEHOLDER].
- **`rack.last.kind`** (review 3): `"colour"`, `"mat"` or `"charm"`, as the Deck Egg does.
- **While on** (review 7):
  - A new `lookBuy` is `NotReady`. Saved receipts replay, and a reservation in flight settles.
  - `hueUse` is not offered.
  - The old Paint Egg's tile stays while its result waits, so the reveal still reaches its acknowledge.
  - `paintWear` refuses under `Guard.other`.

## UI

- **Colour tab** (new `ColourPanel` in place of PaintPanel while the switch is on):
  - A Body / Tummy & ears toggle.
  - Cards:
    - Original.
    - "Your old paint" (only with doses; it clears the worn pick).
    - Owned colours in family order, light to deep, with a pill on epic and sparkle.
    - One "More colours" card: N still dealable, opening the Paint Egg.
  - Tap previews on the pet; **Paint it** saves (`paintWear`: free, idempotent by op id, like `toySkinWear`).
- **Shine tab:** owned materials, single pick: Standard, "Your old shine" if any.
- **Paint Egg pane and Today's picks sheet:** swatch, name, tier pill, exact %, owned marked. Tap a row: preview on the pet that is out (`Rack.Live` cap). "New colours every day", never a countdown.
- **Reveal:** the crank and emerge play first, then the colour on the pet: **Use it!** (paintWear) / **Later**. A charm goes to the Charm tab.

## Switches

| Switch | Detail |
|---|---|
| `DailyRack` feature `colours` | Key `rack_colours`, attribute `RackColours_on`, default on |
| Needs | `rack` and Alive `paint` |
| Ceiling | Beta place or Studio only |
| Off | The game as before: the old `lookBuy` egg, PaintPanel and doses. `rack.paint` is kept, but nothing reads or draws it |

Saved `hueReservation`/`materialReservation` still settle at load; `Guard.other` refuses the new egg meanwhile (`RevealPending`).

## Edge cases

| Case | Result |
|---|---|
| Old build loads `rack.paint` | Kept, ignored; doses show |
| Worn id unknown or retired | Unknown: fall back to doses or original. Retired: still drawn |
| Whole catalogue owned | Egg rests, "You have every colour!" |
| Day rolls mid-press | `DayChanged`, no charge, fresh snapshot |
| Retry after a store error | Frozen candidate: same unit, no double charge |
| Material template unverified | Not dealt, no odds row |
| Pending lookBuy reveal | `RevealPending` until acknowledged |
| Switch off after unlocks | Data kept; old look shows |
| 512 owned keys (frozen bound) | `ShelfFull` |

## Test plan

- **Specs** (ZZSpecs copies):
  - ColourCatalog: ids frozen and unique, fields valid, tier minimums.
  - PaintRack: determinism, no daily duplicates, return bound, sparkle rate, integer odds, owned skip, rest, fixed path, `poolKey`.
  - RackState paint: grant, AlreadyOwned, broken field, idempotency, Guard.
  - PetPalette: exact hex, fallback, doses unchanged.
  - Derived ownership.
  - Cross-version load against the aeae2d9 validators.
- **Beta play:** hatch, reveal, Paint it, switch off/on. Phone shots to Fable for render critique (Aero colour shift).

## Risks

- Hexes drift under Aero: Fable checks real renders.
- A big catalogue slows previews: previews are capped (virtualised cards are deferred).
- An older beta build would show `last.egg="paint"` as an Outfit Egg (its `RackShop.kindOf`). This build skips unknown eggs' reveals (`Rack.unknownEgg`). Publish with a server restart (review 8).

## Not in this slice

- Mixing.
- Sparkle glow boosts.
- Deal-by-family.
- Virtualised cards.
- Metallic, Pearl and Glitter.
- Treasure Gold, held until Metallic exists.
- Toy colours (note 5).
- Changing the gift pool.
- Converting or retiring held pots.
- Per-part painting beyond the two channels.
- The live release.
