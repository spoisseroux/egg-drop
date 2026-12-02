# Weekly Daily egg

Fable (creative lead), 2026-12-02. The call on `DECK-V2-DESIGN.md` section C, "Later option: 5 Dailies in a week adds one free egg" (build order slice 6). Spencer handed the decision to Fable. Design only, nothing built. Opus implements; beta first.

**In one line:** finish the Daily on 5 different days in a week and a free Paint Egg waits at the egg machine.

> **Revised 12-03:** the reward is the rack's **Paint Egg**, not the Customization Egg. Read "Revised 12-03" at the end first; where it disagrees with the text below, it wins.

## Why these choices

- **Customization Egg, no choice screen.** It is the colour egg, so the reward is "a colour from an egg" (gacha rule), every pull is useful (jars stack), and it is the cheapest egg (12 Stars), so it cannot bend the economy. A picker would add a screen to a reward that should take one tap.
- **5 of 7 days, not 7.** Two days off. A kid who misses the weekend still gets it. No streak, nothing breaks.
- **Finished, not won.** The Daily is the hardest round (36 drops). Showing up is the habit we want; score is already paid by stamps and the board.
- **Banked, never lost.** The egg waits at the machine until hatched. No expiry text, no countdown, no "2 days left" nag.
- **Value check:** 12 Stars a week on top of the Daily's own 7 x 3 = 21. Under 1 Star a day more than today.

## Rules

| Rule | Value |
|---|---|
| Switch | `FeatureFlags.DeckDailyEgg` (new, build ceiling) and it needs `DeckDaily`. Beta and Studio first. Off = exactly today: no pips, no counting, nothing saved. |
| Who | Anyone with the Daily unlocked (`DeckDaily.unlocked`, 5 finished rounds). Nothing extra to learn. |
| Week | The quest week, reused: `QuestRotation.week(day)` = `(day + 3) // 7`, Monday 05:00 UTC, on the same game day as the Daily (`DeckDaily.day`). No new clock. |
| A day counts when | The day's first Daily is **played to its end**, win or miss: the same moment the +3 "Daily played" bonus pays (`HatchProgress`, where `state.deckDailyDay` moves to today). A quit or an abandoned round does not count. Extra tries the same day add nothing. |
| How many | **5 days** in the week (`DeckDaily.EggDays = 5`). |
| Reward | **One free Customization Egg** (`LookEggCatalog`): same pool, same displayed odds, same roll as a bought one, at price 0. One egg a week at most (`granted` latch). |
| The +3 Stars | Unchanged. The egg is on top. |
| When the 5th day lands | Server adds 1 to the banked count in the **same write** as the round's payout. Not auto-opened. |
| Bank | `deckDailyEggs`, 0 to **3**. At 3 a new week still counts days but adds no egg (the picker says the bank is full). Banked eggs never expire. |
| Week rolls over | Day count resets to 0, quietly. Banked eggs stay. No message about the old week. |
| Hatching it | At the egg machine, through Hatch eggs: the Customization Egg tile carries the **FREE** sticker (the gift chain's shop mode: `gift.shop`), the button reads "Hatch free!". It plays the **machine crank + emerge, then the reveal**, like every egg. Nothing is revealed on the results card. |
| If the Customization Egg is not on sale | (`Catalog.available` false) The egg stays banked and the tile shows as it does today. Never swap in another egg. |
| Onboarding | The gift chain's free eggs go first. While a gift-chain egg is waiting, the Daily egg tile waits behind it (one FREE sticker at a time). |
| Quests and Book | Counts as a hatched egg for hatch quests and `lookFound`. Does not count as Stars spent. |
| Robux | None. No skip, no buy-a-day, no second egg. |
| Restricted accounts | Same as a bought Customization Egg (their fixed charm rule applies). |

## Save

| Field | Shape | Notes |
|---|---|---|
| `deckDailyWeek` | `{ week = "<n>", days = 0..5, granted = bool }` | On the hatching save, next to `deckDailyDay`. A different `week` on read means 0 days, not granted. |
| `deckDailyEggs` | integer 0..3 | The bank. |

Both optional and tolerant (the `gifts` pattern): missing = zero; malformed = fail closed (no egg granted, nothing overwritten); never part of `HatchProgress.valid`; older builds keep the unknown fields. A banked egg is spent inside the `lookBuy` transaction (free when `deckDailyEggs > 0` and the client asked for the free pull), so it can never pay twice.

Snapshot (`public.dailyEgg`): `{ days, need = 5, granted, banked }`.

## Where it shows

Three places, all small. Nothing during a round.

| Where | When | What |
|---|---|---|
| **Heat picker, Daily tile** | Always, once the Daily is unlocked | One line under the tile's "New layout in 5 h": five pips and the count, `deck.daily.egg.tile`. After the week's egg is earned: `deck.daily.egg.tileDone`. Bank full: `deck.daily.egg.tileFull`. |
| **Daily results card** | Only on the round that counted today | Under the "Today: 720 · 2nd here" strip: five pips, the new one stamps in 0.3 s after the last stamp (or after the headline on a miss), line `deck.daily.egg.progress`. On the 5th: the pips sweep gold, line `deck.daily.egg.earned`, and a button `deck.daily.egg.go` that closes the card and opens Hatch eggs on the Customization Egg. Later tries the same day: no pips row. |
| **Hatch eggs** | While `banked > 0` | FREE sticker on the Customization Egg tile; pane price `gift.shop.price` ("Free"), button `gift.shop.hatch` ("Hatch free!"), promise line `deck.daily.egg.from`. With 2 or 3 banked: `deck.daily.egg.more` under the button. The menu's existing "Gift waiting" row shows too, with `deck.daily.egg.row`. |

Phone: the pips row is 5 dots at 10 px with 6 px gaps plus the text, one line, 13 px, and must fit a 280 px card. If the picker tile is too short to show its second line (`DifficultyPicker` `show.tidy` false), drop the text and keep the pips.

No "Today's board" changes. No toast, no server announcement (it is a habit reward, not a clip moment).

## Copy (UICopy, under `deck.daily.egg`)

| Key | Text | Max |
|---|---|---|
| `deck.daily.egg.tile` | `Free egg: {count}/5` | 18 |
| `deck.daily.egg.tileDone` | `Free egg earned ✓` | 18 |
| `deck.daily.egg.tileFull` | `Hatch your free eggs!` | 22 |
| `deck.daily.egg.progress` | `Free egg: {count} of 5 days` | 26 |
| `deck.daily.egg.earned` | `5 Dailies! Free egg ready!` | 26 |
| `deck.daily.egg.go` | `Hatch it` | 10 |
| `deck.daily.egg.from` | `For 5 Dailies this week!` | 26 |
| `deck.daily.egg.more` | `{count} free eggs waiting` | 22 |
| `deck.daily.egg.row` | `A free egg for your Dailies` | 28 |
| `deck.daily.egg.help` | `Finish the Daily on 5 days in a week for a free Customization Egg. Win or miss, it counts.` | Daily intro card, one line under the layout name, first three Dailies only |

Words to keep: "Daily" (never "challenge"), "Free egg" (never "reward" or "prize"), "days" (never "streak"). Run the translation export and sync before the publish.

## Sound and feel (Fable owns audio; no new uploads)

| Moment | Cue | Volume |
|---|---|---|
| A pip fills (days 1-4) | `deck_tidy_relight` | 0.30 |
| The 5th pip | `deck_stamp_3`, then `deck_stamp_perfect` 0.30 s later | 0.50, 0.45 |
| Haptic | one light tick per pip; the 5th uses the stamp's tick twice | |
| Reduced motion | pips appear filled, no sweep; sounds stay | |

On a three-stamp Daily that is also the 5th day, `deck_stamp_perfect` has just played for the stamps: hold the pips 0.9 s so the two do not stack, and play only `deck_stamp_3` for the pip (skip the second chord).

## Analytics

| Event | Value | Fields |
|---|---|---|
| `DailyEggDay` | days this week (1-5) | rounds bucket |
| `DailyEggEarned` | banked count after | week |
| `DailyEggHatched` | days since earned | item rolled |

Funnel "Daily" gains two steps: 5th day reached → free egg hatched. What to watch: share of Daily players reaching 3, 4 and 5 days. If under 15% of weekly Daily players reach 5 after two weeks, drop `EggDays` to 4 (a constant; saved counts stay valid).

## Testing

- Beta and Studio only: `/dailyegg` sets this week to 4 days and clears `granted`; `/dailyegg bank` adds a banked egg. Add both to `/unlockall`'s family. Never live.
- Spec rows: a day counts once; a quit does not count; a miss counts; week rollover resets days and keeps the bank; the 5th day and its payout are one write; the bank stops at 3; the free pull cannot run with `banked = 0`; a malformed field grants nothing; switch off is byte-identical to today.
- `V3-TEST-PASS.md` row when it lands on the beta: "Play the Daily to the end: the picker shows Free egg 1/5. Use `/dailyegg`, finish one more: the card says Free egg ready, Hatch it opens the machine, the crank plays, a jar or charm comes out. Switch: DeckDailyEgg."

## Not doing

A choice of egg; a 7-day tier; a streak counter; a countdown or "last day" nag; a Robux catch-up; an Outfit or Toy Egg variant (revisit once the Daily's own data is in).

## Revised 12-03 (after the architect review)

The colours system (DailyRack "colours") is on in the beta and live, so `lookBuy` is always NotReady. The colour egg players actually hatch is the rack's Paint Egg. Confirmed: the reward moves to it. Everything not listed here stays as written above (5 of 7 days, the quest week, finished not won, bank up to 3, pips on the picker Daily tile and the Daily results card, one FREE sticker at a time behind the gift chain, sounds, analytics, test commands).

| Rule | Was | Now |
|---|---|---|
| Reward | Customization Egg (`LookEggCatalog`, `lookBuy`) | **Paint Egg** (`RackState.Eggs.paint`, 12 Stars, today's picks), through the rack egg command in a free mode: price 0 when `deckDailyEggs > 0`, the bank goes down by 1 in the same write. Crank + emerge + GiftStage reveal as a bought one. Same value, so the economy check stands. |
| Where the FREE sticker sits | Customization Egg tile | Paint Egg tile in Hatch eggs. "Hatch it" on the results card opens Hatch eggs on that tile. |
| "Not on sale" row | `Catalog.available` false | Replaced by the two cases below. Still never swap in another egg. |
| Quests and Book | counts in `lookFound` | Counts wherever a bought Paint Egg counts. Not Stars spent. |
| Restricted accounts row | fixed charm rule | Dropped (it was a Customization Egg rule). Same as a bought Paint Egg. |

**A banked egg that cannot be hatched today** (the Paint Egg has no duplicates):

| Case | Tile | Pane |
|---|---|---|
| `RackDone` (all of today's picks owned) | **No FREE sticker.** A sticker that cannot be tapped is a tease. The tile looks as it does today when the picks are owned. | The existing rest state: `colours.egg.rest` and the `colours.egg.restButton` button ("New colours tomorrow"), plus one line under it: `deck.daily.egg.wait`. |
| `ShelfFull` (colour shelf full) | No FREE sticker. | The existing `colours.egg.full` / `colours.egg.fullButton`, plus `deck.daily.egg.saved`. |

In both cases:
- The egg stays banked. Nothing is lost, nothing counts down. The sticker returns by itself when today's picks change (next game day) or the shelf has room.
- The menu's "Gift waiting" row is hidden while the egg cannot be hatched (it would send the player to a button that says no).
- The picker's Daily tile is unchanged (`tileDone` / `tileFull`): it reports what was earned, not what can be hatched right now.
- Results card on the 5th day: the pips still sweep gold and the line still reads `deck.daily.egg.earned`. The `go` button is replaced by plain text `deck.daily.egg.wait` (or `saved`). No button that leads to a refusal.
- The server refuses a free pull in these states with the rack's own reason (RackDone / ShelfFull) and leaves the bank untouched.
- `/dailyegg bank` on the beta should be testable against a save that owns all of today's picks.

**Copy.** Keys are unchanged. Two texts change and two keys are new; nothing names the "Customization Egg" any more.

| Key | Text | Note |
|---|---|---|
| `deck.daily.egg.from` | `For 5 Dailies this week!` | Unchanged. Reads right on the Paint Egg pane. |
| `deck.daily.egg.row` | `A free egg for your Dailies` | Unchanged. |
| `deck.daily.egg.help` | `Finish the Daily on 5 days in a week for a free colour egg. Win or miss, it counts.` | Was "free Customization Egg". "colour egg" so it survives a rename of the tile. |
| `deck.daily.egg.wait` | `Your free egg waits for new colours.` | New. Max 38. No "tomorrow" here: the rest button beside it already says it. |
| `deck.daily.egg.saved` | `Your free egg is saved for later.` | New. Shelf full. |

Test pass row, revised: "...Hatch it opens Hatch eggs on the Paint Egg with FREE, the crank plays, one of today's colours comes out and the bank drops. With all of today's colours owned: no FREE sticker, 'New colours tomorrow', 'Your free egg waits for new colours.', and the sticker is back the next day."
