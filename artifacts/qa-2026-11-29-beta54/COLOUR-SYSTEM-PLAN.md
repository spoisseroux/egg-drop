# Colour system: build plan (Opus, 2026-11-29)

Source: FEEDBACK.md note 7 and Spencer's answers. Plan only: architect review and a go come before any code.

## Today, precisely

- **Pots:** 4 (`rose`, `tide`, `citrus`, `iris`; `reset` is retired but valid). They are consumable counts in `hueInventory`. Each `hueUse` spends one and adds a dose (0..5) to `petHues[pet].main|secondary`.
- **Colours mix today.** `Hue.resolveTarget(counts)` averages anchor colours in linear RGB: for each dose level it takes the set of pots at or above that level, uses that set's anchor (4 pots, 6 pair `Mixes`, 5 three- and four-pot hexes), and weights it by set size. `PetPalette.resolve` then tints the base towards that colour by `DoseWeights` (one dose is 44%, five is 100%). PaintPanel's 10 swatches are 4 pots plus 6 mixes, and a mix swatch alternates its two pots. Shine also stacks: gloss +1, matte -1 and jelly +1 move `petFinish` along -3..3 and 0..3.
- **Paint Egg** (`lookBuy`, LookEggCatalog) rolls pots, shine jars and missing charms from fixed `Tables`. `lookdaily` only moves 23% onto one pot a day, and it is off by default.
- **MaterialCatalog** `materialUnlocks` are strictly validated: an id this build doesn't know fails the load. New materials can't go there.

## Goal

There are many colours, in families and shades (light, medium, vivid blue...). Each day the Paint Egg shows a random selection. A colour's tier never changes, and super rares turn up less often. Materials work the same way: rarer than colours, except Matte. A colour is a single pick with no mixing. Owned items are skipped, so there are no duplicates. Colours unlock only from eggs: no buying, no levels.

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

A colour you own is yours for good and works on every pet, like toy colours. Wearing it is free and unlimited. Jars go away for new colours.

- **Save:** inside the tolerant `rack` field (the `rack.toy` pattern), so older builds keep it as unknown data and no load can fail.
  - `rack.paint = {owned={colourId=true}, mats={materialId=true}, worn={[petId]={main=, secondary=, mat=}}}`
  - `worn` values are an id, `"original"` (white) or missing.
  - A malformed `rack.paint` refuses paint actions only and is never written over. Ids this build doesn't know are kept, not drawn and not counted.
- **Rendering:** if a channel has a worn id this build knows, it wins. Otherwise today's `petHues` doses and `petFinish` render exactly as they do now. Saves are never rewritten.
- **Derived ownership** (read-time, never written, never re-granted). A save owns a pot's `legacy` colour if any of these hold:
  - `hueInventory[pot]>0`
  - that pot has any dose
  - its `lookFound` bit is set

  Gloss, Matte and Jelly count the same way through `finishInventory`, `petFinish`, `lookFound` and `materialUnlocks` (Metal too). The deal skips these, so players get no duplicates. The onboarding pot gift works unchanged.

## Daily deal

`src/shared/PaintRack.lua` builds a `DailyRack.view`-shaped table, so `Rack.roll`, `Rack.poolKey`, `RackState.apply`, `Hatching.rackEgg` and RackShop's buyer, sheet and reveal are reused. The new egg is `RackState.Eggs.paint`.

- **Day:** `DailyRack.today` (`DailyContracts.dayOf`, rolls at 05:00 UTC, server clock only). The client sends the day back, and a stale day gets `DayChanged` with no charge.
- **Each day:** 4 common, 3 rare and 2 epic colours, plus 1 material. On sparkle days (`day % 3 == 0`) there is also 1 sparkle colour. Every missing charm is an epic row.
- **Rotation:** within each tier, ids are sorted by `Rack.hash(cycle, id)`, and day k deals the next slice. Nothing repeats within a day, and every colour comes back within one cycle (the spec proves the bound).
- **Weights [PLACEHOLDER]:** common 18, rare 6, epic 2, a flat 1% sparkle (`SparkleShare`). The weights are exact integers. Sparkle maps to the `legendary` pill and reveal cue.
- **Owned items** stay visible as "Owned" with 0 units.
  - If every pick today is owned, the egg rests ("New colours tomorrow"). It never becomes a 100% sparkle.
  - The daily cap is the number of picks plus 1.
- **Restricted players** don't roll. They get the first unowned pick, commons first, then in deal order. The sparkle pick is never on this path.
- **No pity** on the new egg. The old `lookCharmMisses` is left untouched.
- **Price:** 12 Stars [PLACEHOLDER].

## UI

- **Colour tab** (new `ColourPanel` in place of PaintPanel while the switch is on):
  - A Body / Tummy & ears toggle.
  - Cards: White, then "Your old paint" (only if doses exist; it clears the worn pick), then owned colours in family rows, light to deep. Epic and sparkle cards get a pill. Each family shows "N more in the Paint Egg" with a button to the egg.
  - Tapping a card previews it on the pet. **Paint it** saves the choice (`paintWear`, free, idempotent by op id, like `toySkinWear`).
- **Shine tab:** owned materials as single picks: Standard, then "Your old shine" if any.
- **Paint Egg pane and Today's picks sheet:** rows show a swatch, name, tier pill and exact % (owned rows marked). Tapping a row previews that colour or material on the pet that is out (`Rack.Live` cap). The text says "New colours every day" and never shows a countdown.
- **Reveal:** the machine cranks and the egg emerges first. The new colour is shown on the pet, with **Paint it!** and **Keep it**.

## Switches

| Switch | Detail |
|---|---|
| `DailyRack` feature `colours` | Key `rack_colours`, attribute `RackColours_on`, default on |
| Needs | `rack` and Alive `paint` |
| Ceiling | Beta place or Studio only |
| Off | The game as before: the old `lookBuy` egg, PaintPanel and doses. `rack.paint` is kept, but nothing reads or draws it |

Saved `hueReservation` and `materialReservation` still settle at load. `Guard.other` refuses the new egg while one is open (`RevealPending`).

## Edge cases

| Case | Result |
|---|---|
| Old build loads a save with `rack.paint` | Kept, ignored. Pet shows doses |
| Worn id unknown or retired | Unknown: fall back to doses or original. Retired: still drawn |
| Whole catalogue owned | Egg rests, "You have every colour!" |
| Day rolls mid-press | `DayChanged`, no charge, fresh snapshot |
| Retry after a store error | Frozen candidate: same unit, no double charge |
| Material template unverified | Not dealt, no odds row |
| Pending lookBuy reveal | `RevealPending` until acknowledged |
| Switch off after unlocks | Data kept. Old look shows until it's back on |
| Owned limit (512 keys, frozen) | `ShelfFull`, never reached by the catalogue |

## Test plan

- **Specs** (ZZSpecs copies):
  - ColourCatalog: ids frozen, unique, fields valid, tier minimums met.
  - PaintRack: determinism, no duplicates in a day, return bound, sparkle frequency, integer odds, owned items skipped, rest, fixed path, `poolKey`.
  - RackState paint: grant, AlreadyOwned, broken field, idempotency, Guard.
  - PetPalette: exact hex, fallback, doses unchanged.
  - Derived ownership.
  - Cross-version load against the aeae2d9 validators.
- **Studio play on the beta:** hatch, reveal, Paint it, the switch flipped off and on. Phone screenshots go to Fable for render critique (Aero colour shift).

## Risks

- Rendered hexes may drift under Aero, so Fable checks real renders.
- A large catalogue can slow previews. Preview count is capped and cards are virtualised.
- An older beta client publishes `last.egg="paint"`, and `RackShop.kindOf` falls back to outfit. The reveal should be marked `seen` when the egg isn't known; spec this.
- The promise to players partway to a guaranteed charm (review 8) is still open.

## Open for Spencer

Should charms stay on the Paint Egg as epic rows (recommended) or leave it? Is Matte rare, or common?

## Not in this slice

- Mixing, and shimmer effects on sparkle colours.
- Toy colours (note 5).
- Changing the gift pool.
- Converting or retiring held pots.
- Per-part painting beyond the two channels.
- The live release.
