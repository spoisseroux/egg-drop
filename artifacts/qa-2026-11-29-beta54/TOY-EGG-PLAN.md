# Toy Egg: daily picks in colours (beta 54, note 5): plan

Opus (Sol lane). Read-only study at `c31f6b55`. Not built.

## Goal

Spencer: the Toy Egg's odds change every day, toys come in several colours like clothes, and tapping an odds row previews the toy in that colour, as the Outfit Egg does.

## Why the Toy Colour Egg isn't showing

The tile is hidden by design, not by a bug. `RackShop.tiles` (src/client/RackShop.lua:114) adds `toycolour` only when `rack.toy` is in the snapshot **and** `Rack.ownsToy(state)` is true, meaning some toy in `toyUnlocks`. The Deck Egg is hidden the same way until the Snack gift is recorded (`snackDone`, line 115).

Evidence from the shot:
- **Both** slice 2 tiles are missing, but the Outfit Egg shows. That means `daily_rack` and the beta ceiling are open.
- `rack_toys` and `rack_deck` both default on (`DailyRack.Defaults`).
- Note 6 says Spencer was in onboarding. The chain runs Outfit, Paint, Toy, Snack, so at this point the save has no toy yet and no Snack record.
- Resting can't hide a tile: `tiles` never reads `rest`.

To confirm, run one Studio/beta check on his save: `toyUnlocks` is empty and `workspace:GetAttribute("RackToys_on") == true`.

The real flaw is that the colour egg is invisible to exactly the players browsing for their first toy. Folding it into the Toy Egg fixes that.

## Recommended design

**One daily Toy Egg.** Tile id `toy` stays, so the gift chain (`GiftShop.Tile.toy`), InfoCards and art are unchanged. The tile becomes a rack egg (egg id `toy`) while the switch is on, and the Toy Colour Egg tile is hidden.

- **Entries.** Each toy has 5: the original colour (id = the toy id, e.g. `ball`, common) plus its 4 `ToySkins` rows (common, uncommon, rare, epic). That makes 6 x 5 = 30.
- **Today's picks.** Every toy once a day, in today's colour, so 6 picks.
  - Each toy's 5 entries are sorted by `hash(0, id)`, and day *d* shows `list[(d mod 5) + 1]`. The deal order is sorted by `hash(d, toyId)`.
  - The rarity mix, and so the percentages, change daily. Every colour returns within 5 days.
- **Odds.** `DailyRack.Weights` over today's unowned picks, as exact integers, rolled with `Rack.roll`. No sparkle.
- **Owned leave the pool, so no duplicates.** The original is owned once the toy is unlocked; a colour is owned once it is in `rack.toy.owned`. When all 6 are owned, the egg rests ("New picks every day").
- **A colour of a toy you don't own** grants the toy and the colour in one write. Nothing is ever locked, so a player with no toys always gets a new toy. That also retires the `Skins.picks(day, unlocks)` swap hack.
- **Restricted players (`PaidRandomPolicy`)** take the fixed path: "Next: X", the first unowned pick, lowest rarity first. On ties the original colour goes first, then deal order. They never roll.
- **Preview.** The rows are `RackShop.rows`, so tapping one opens `RackPicks` on that card. `RackArt.toyEntry(toy, skin)` already draws a toy in a colour; the original passes `skin = nil`.

## Existing saves

No new field, no migration and nothing in `HatchProgress.valid`.
- **Owned toys:** `toyUnlocks` is untouched. Those toys' original picks show as "Yours".
- **Owned skins:** `rack.toy.owned` is untouched. They show "Yours" and are never re-dealt.
- **Worn colours:** `rack.toy.worn` is untouched.
- **New writes:** `toyUnlocks[toy] = true` (the gift path already writes it this way), `rack.toy.owned[skin]`, and `rack.last`/`ops`.
- An old open Toy Egg reveal (`pendingToyResult`) or a `toyReservation` still resumes through `ToyState` (the "Open saved toy" path).

## Changes by component

| File | Change |
|---|---|
| `src/shared/DailyRack.lua` | Add feature `toydaily`: key `toy_daily`, attribute `ToyDaily_on`, default **on**, `Needs.toydaily = "toys"`. Add `"toy"` to `Eggs`, with `EggSwitch.toy = "toydaily"`. |
| `src/shared/ToySkins.lua` | Add a pure `Skins.dailyEntries`, `Skins.dailyPicks(day)`, `Skins.dailyView(day, unlocks, owned, mode)` (poolKey prefix `toyegg:`), and `Skins.dailyRarityOf(day, id)`. The existing functions stay for `toycolour`. |
| `src/server/RackState.lua` | Add `Eggs.toy`: price, view (a broken `rack.toy` means `RackBroken`), and grant. The grant refuses `AlreadyOwned`. For a skin it sets `toyUnlocks[row.toy]` if missing plus `owned[skin]`; for an original pick it sets `toyUnlocks[id]`. `public` adds `rack.toyEgg` while `toydaily` is on. |
| `src/server/HatchProgress.lua`, `init.server.lua` | `rackEgg` already takes any `RackState.Eggs` entry. Add `names.toy = "ToyEgg"`. While `toydaily` is on, refuse a `toycolour` buy (`NotReady`, no charge) and refuse **new** `toyBuy` reservations; an existing one still resumes. Publish the pet's appearance after a toy egg. |
| `src/client/RackShop.lua` | Add `Kinds.toy` (field `toyEgg`, shell `Toy`). `tiles`/`order` replace the old `toy` with the rack tile in place and drop `toycolour`. `isTile(id, state)` becomes state-aware, so `toy` is a rack tile only while `rack.toyEgg` is present. `stageRecord` sets `toy = item` when it is a toy id. |
| `src/client/EggHatchView.lua` | Route the `toy` press to `hatchOutfit("toy")` when it's a rack tile, after the own-pending check ("Open saved toy" first). Rows come from `oddsRows`' rack branch. |
| `src/client/RackPicks.lua`, `GiftStage.lua` | Toy card with `skin = nil` for the original. "Use it!" equips the toy on the pet that is out (the existing `toyEquip`, no `resultId`), then `toySkinWear` for a colour. |
| `src/shared/UICopy.lua`, `InfoCards.lua` | Toy Egg title "Today's toys", line "New picks every day", rest text. Then export and sync the localization strings. |

## Edge cases

| Case | Result |
|---|---|
| All 6 picks owned | The egg rests; Hatch is disabled with "New picks every day". |
| Every toy and colour owned (30/30) | Rests every day. |
| A coloured pick of a toy not owned | Grants the toy and the colour in one write. The reveal names the coloured toy. |
| Owned since the view | `PoolChanged` or `AlreadyOwned`: refresh, no charge. |
| Day rolls mid-screen | `DayChanged`: refresh, no charge, the sheet rebuilds (as the Outfit Egg). |
| Policy resolves late | `PolicyChanged`: refresh. |
| `pendingToyResult` or `toyReservation` open | "Open saved toy" first; `Guard.other` refuses the rack egg. Verify that `Guard.other` covers `toyReservation`. |
| `rack` broken | Mitigation: the tile falls back to the old Toy Egg, which isn't rack-dependent. |
| `rack.toy` broken | The toy egg refuses `RackBroken`; other eggs are unaffected. |
| `toy_daily` off | The game before: the old flat Toy Egg, plus the Toy Colour Egg once a toy is owned. |
| `rack_toys` off | `toydaily` is off too. Toys draw in their original colours; `rack.toy` is kept. |
| Live (ceiling closed) | Nothing changes. |
| Gift mode on the `toy` tile | Unchanged: the free gift draws an original-colour toy. |

## Switch

`toy_daily` sits under the `DailyRack` ceiling, which is open only on the beta place (107705084891479) or in Studio, so live is unchanged. It defaults on on the beta. It needs `rack_toys`, which needs `daily_rack`. Owner chat: `/rack toydaily on|off|clear`.

## Test plan

**Offline specs:**
- New `ToyEggDaily.spec.lua`:
  - the schedule: 6 picks, one per toy, every entry within 5 days
  - integer odds; owned picks leave the pool; rest
  - the fixed next pick and its tie-break
  - `poolKey` distinct from `toycolour`'s
  - `rarityOf`
- `RackEgg.spec.lua`, `RackSlice2.spec.lua`:
  - the grant cases (toy and skin, original, `AlreadyOwned`)
  - `ToyState.valid` and `HatchProgress.valid` after a grant
  - `toycolour` and new `toyBuy` refused while on
- `RackShop2.spec.lua`: tile order and the state-aware `isTile`; rows, sheet and `stageRecord` for an original pick.
- `RackCrossVersion.spec.lua`: an old build reads `last.egg = "toy"` and the new `toyUnlocks` entries.
- `DailyRack.spec.lua`: the switch chain, defaults and ceiling.

**Studio (beta place copy):**
- Fresh save: 6 rows, all grantable. Tapping a row previews the toy in that colour. Hatch gives the toy and colour; "Use it!" puts the colour on the held toy; a second player sees the colour.
- A save owning toys and skins shows "Yours" rows.
- Restricted override shows "Next".
- `/rack toydaily off` brings back the old eggs.
- A pending old Toy Egg reveal across the flip.
- Phone layout, with no script errors.

## Risks

- **Economy.** A player who owns some toys may get a colour instead of a new toy. The price merges 20 and 15.
- **First-spend guide and funnel.** These key on `toyBuy` receipts (`FirstSpendGuide`, `board.toyBought`). A rack toy counts as owned, so the guide ends without its "receipt" handoff, and the funnel needs `EggOpened_toy`.
- **Two Toy Egg paths** live side by side on the beta. The server refusals keep them apart.
- **Placeholders.** The skin hexes and rarities are still placeholders; Astra should play them.

## Decisions for Spencer

1. **Price** of the one egg: 20 Stars (recommended) or 15.
2. Is it OK that, once a player owns a toy, a Toy Egg can give a **colour instead of a new toy**? A player with no toys always gets one.
3. **Picks per day:** every toy once, in today's colour (6, recommended), or fewer toys a day for more change.
