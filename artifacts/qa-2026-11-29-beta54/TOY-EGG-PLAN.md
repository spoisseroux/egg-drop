# Toy Egg: daily picks in colours (beta 54, note 5): plan

Opus (Sol lane), read-only study at `c31f6b55`. Not built.

## Goal

The Toy Egg's odds change daily, toys come in colours like clothes, and tapping an odds row previews that toy in that colour, as the Outfit Egg does.

## Why the Toy Colour Egg isn't showing

This is by design, not a bug. `RackShop.tiles` (src/client/RackShop.lua:114) adds `toycolour` only when `rack.toy` is in the snapshot **and** `ownsToy(state)` is true (some toy in `toyUnlocks`). The Deck Egg similarly waits for the Snack gift (line 115).

Evidence:
- The shot lacks **both** slice 2 tiles, yet the Outfit Egg shows, so the ceiling and `daily_rack` are open.
- `rack_toys` and `rack_deck` default on.
- Spencer was mid-onboarding (note 6). The chain goes Outfit, Paint, Toy, Snack, so he had no toy yet and no Snack record.
- Resting can't hide a tile: `tiles` never reads `rest`.

To confirm on his beta save: `toyUnlocks` is empty and `RackToys_on` is true.

The real flaw is that the colour egg is invisible to players shopping for their first toy. Folding it in fixes that.

## Recommended design

**One daily Toy Egg.** Tile id `toy` is kept, so the gift chain, InfoCards and art are untouched. Under the switch it becomes rack egg `toy`, and the `toycolour` tile is hidden.

- **Entries:** each toy's original colour (id = toy id, common) plus its 4 `ToySkins` rows (common to epic): 30 in all.
- **Today:** every toy once, in today's colour (6 picks). Each toy's 5 entries are sorted by `hash(0, id)`; day *d* shows entry `(d mod 5) + 1`, and the deal order is `hash(d, toy)`. The rarity mix, and so the odds, change daily, and every colour returns within 5 days.
- **Odds:** `DailyRack.Weights` over today's unowned picks, exact integers, `Rack.roll`. No sparkle.
- **No duplicates:** owned picks show "Yours". With all 6 owned, the egg rests.
- **A colour of an unowned toy** grants the toy and the colour in one write. Nothing is locked, so a player with no toys always gets a new toy. This retires the `Skins.picks(day, unlocks)` swap hack.
- **Restricted (`PaidRandomPolicy`):** fixed "Next: X", the lowest rarity first, the original colour on ties, then deal order. Never a roll.
- **Preview:** rows are `RackShop.rows`; a tap opens `RackPicks` on that card. `RackArt.toyEntry(toy, skin)` already draws it; pass `skin = nil` for the original.

## Existing saves

No new field, no migration and nothing in `HatchProgress.valid`. Nothing is lost and nothing is re-granted:
- `toyUnlocks`, `rack.toy.owned` and `rack.toy.worn` are untouched. Owned entries read "Yours".
- The only new writes are `toyUnlocks[toy] = true` (the gift path writes it the same way) and `rack.toy.owned[skin]`.
- An open old reveal (`pendingToyResult`) or a `toyReservation` still resumes through `ToyState`.

## Changes

| File | Change |
|---|---|
| `shared/DailyRack.lua` | Add feature `toydaily` (`toy_daily`, `ToyDaily_on`, default on, `Needs = "toys"`) and egg `"toy"`. |
| `shared/ToySkins.lua` | Add pure `dailyPicks(day)`, `dailyView(day, unlocks, owned, mode)` (poolKey prefix `toyegg:`) and `dailyRarityOf`. The `toycolour` functions are kept. |
| `server/RackState.lua` | Add `Eggs.toy`. View: a broken `rack.toy` means `RackBroken`. Grant: `AlreadyOwned`, or `toyUnlocks` plus `owned[skin]` as needed. `public` adds `rack.toyEgg`. |
| `server/init.server.lua` | Add `names.toy = "ToyEgg"`. While on, refuse `toycolour` buys and **new** `toyBuy` reservations (`NotReady`, no charge). Publish the appearance after a toy egg. |
| `client/RackShop.lua` | Add `Kinds.toy`. `tiles`/`order` swap the old `toy` tile for the rack tile in place and drop `toycolour`. `isTile(id, state)` becomes state-aware. `stageRecord` sets `toy = item` for an original. |
| `client/EggHatchView.lua` | The `toy` press goes to `hatchOutfit("toy")`, after "Open saved toy". |
| `client/RackPicks.lua`, `GiftStage.lua` | Original-colour card. "Use it!" runs `toyEquip` (no `resultId`) for the pet that is out, then `toySkinWear` for a colour. |
| `shared/UICopy.lua`, `InfoCards.lua` | Toy Egg title, line and rest copy, then export and sync translations. |

## Edge cases

| Case | Result |
|---|---|
| All picks owned | Rests: "New picks every day". All 30 owned: rests daily. |
| Colour of an unowned toy | Toy and colour granted in one write. |
| Owned since the view | `PoolChanged` or `AlreadyOwned`: refresh, no charge. |
| Day rolls mid-screen | `DayChanged`: refresh, no charge, the sheet rebuilds. |
| Late policy | `PolicyChanged`: refresh. |
| Old reveal or reservation open | "Open saved toy" first. `Guard.other` refuses; verify it covers `toyReservation`. |
| `rack` broken | The tile falls back to the old Toy Egg. |
| `rack.toy` broken | The toy egg refuses `RackBroken`; other eggs are fine. |
| `toy_daily` off | The game before: the flat Toy Egg, plus the Toy Colour Egg once a toy is owned. |
| `rack_toys` off | The toy egg is off too; original colours show; `rack.toy` is kept. |
| Gift mode | Unchanged: the free gift is an original-colour toy. |

## Switch

`toy_daily` sits under the `DailyRack` ceiling (beta place 107705084891479 or Studio), so live is unchanged. It defaults on there and needs `rack_toys` → `daily_rack`. Owner chat: `/rack toydaily on|off|clear`.

## Tests

**Offline specs:**
- New `ToyEggDaily.spec.lua`: the schedule (6 picks, every entry within 5 days), integer odds, owned picks leave, rest, the fixed next pick and its tie-break, distinct poolKeys, `rarityOf`.
- `RackEgg`/`RackSlice2`: the grant cases, `ToyState.valid` and `HatchProgress.valid` after a grant, and the refusals while on.
- `RackShop2`: tile order, `isTile`, an original pick's row, card and `stageRecord`.
- `RackCrossVersion`: an old build reads `last.egg = "toy"`.
- `DailyRack`: the switch chain and the ceiling.

**Studio (beta copy):**
- Fresh save: 6 grantable rows, tap to preview, hatch gives the toy and colour, "Use it!" holds the coloured toy, and a second player sees it.
- An owned save shows "Yours".
- Restricted shows "Next".
- `/rack toydaily off` brings back the old eggs.
- An old reveal across the flip.
- Phone layout, with no errors.

## Risks

- **Economy:** owners of some toys may get a colour, not a new toy, and the prices 20 and 15 merge.
- **First spend:** the `FirstSpendGuide` receipt handoff and `board.toyBought` key on `toyBuy`. A rack toy ends the guide without that handoff, and the funnel needs `EggOpened_toy`.
- **Two paths:** two Toy Egg paths live together on the beta; the server refusals keep them apart.
- **Placeholders:** the skin hexes and rarities are still placeholders for Astra.

## Decisions for Spencer

1. **Price:** 20 Stars (recommended) or 15.
2. **Colours instead of toys:** once a toy is owned, can an egg give a colour instead of a new toy?
3. **Picks per day:** every toy daily (6, recommended), or fewer?
