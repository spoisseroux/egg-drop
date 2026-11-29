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

- **Materials:** `{id, tier, profile}` reuses today's profiles (`BodyMatte`, `BodyGloss`, `BodyMetal`, `BodyJelly`). Proposed tiers: Matte rare, the others epic. A material is dealt only while its template is NativeVerified (`capable`).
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

  Gloss, Matte, Jelly (and Metal) likewise via `finishInventory`, `petFinish`, `lookFound`, `materialUnlocks`. The deal skips these; the onboarding pot gift works unchanged.

## Daily deal

`src/shared/PaintRack.lua` builds a `DailyRack.view`-shaped table, reusing `Rack.roll`, `Rack.poolKey`, `RackState.apply` (new entry `Eggs.paint`), `Hatching.rackEgg` and RackShop's buyer, sheet and reveal.

- **Day:** `DailyRack.today` (`DailyContracts.dayOf`, 05:00 UTC, server clock). The client sends it back; stale = `DayChanged`, no charge.
- **Each day:** 4 common, 3 rare and 2 epic colours, plus 1 material. On sparkle days (`day % 3 == 0`) there is also 1 sparkle colour. Every missing charm is an epic row.
- **Rotation:** per tier, ids sorted by `Rack.hash(cycle, id)`; day k deals the next slice. No repeats in a day; each colour returns within one cycle (spec proves the bound).
- **Weights [PLACEHOLDER]:** common 18, rare 6, epic 2 (exact integers), sparkle a flat 1% (`SparkleShare`), drawn with the `legendary` pill and cue.
- **Owned** rows show "Owned", 0 units. All owned: the egg rests ("New colours tomorrow"), never a 100% sparkle. Daily cap: picks + 1.
- **Restricted players** never roll: first unowned pick, commons first, then deal order; never the sparkle.
- **No pity**; `lookCharmMisses` left untouched. **Price** 12 Stars [PLACEHOLDER].

## UI

- **Colour tab** (new `ColourPanel` in place of PaintPanel while the switch is on):
  - A Body / Tummy & ears toggle.
  - Cards: White, "Your old paint" (only with doses; clears the worn pick), then owned colours in family rows, light to deep, epic/sparkle pilled. Each family: "N more in the Paint Egg", a button to the egg.
  - Tap previews on the pet; **Paint it** saves (`paintWear`: free, idempotent by op id, like `toySkinWear`).
- **Shine tab:** owned materials, single pick: Standard, "Your old shine" if any.
- **Paint Egg pane and Today's picks sheet:** swatch, name, tier pill, exact %, owned marked. Tap a row: preview on the pet that is out (`Rack.Live` cap). "New colours every day", never a countdown.
- **Reveal:** crank and emerge first, then the colour on the pet: **Paint it!** / **Keep it**.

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
- A big catalogue slows previews: capped previews, virtualised cards.
- An older beta build publishing `last.egg="paint"`: its `RackShop.kindOf` falls back to outfit. Skip unknown eggs' reveals; spec it.
- The pity promise to players partway to a charm (review 8) stays open.

## Open for Spencer

Should charms stay on the Paint Egg as epic rows (recommended) or leave it? Is Matte rare, or common?

## Not in this slice

- Mixing; sparkle shimmer effects.
- Toy colours (note 5).
- Changing the gift pool.
- Converting or retiring held pots.
- Per-part painting beyond the two channels.
- The live release.
