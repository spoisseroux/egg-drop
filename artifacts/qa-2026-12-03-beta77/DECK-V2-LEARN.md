# Deck v2: four one-time moments

Fable (creative lead), 2026-12-03. Spencer said "Yes" to teaching the deck v2 features once each. Design only; Opus builds. No new art, no new sound uploads.

## House rules for all four

| Rule | Value |
|---|---|
| Never a tutorial | Nothing blocks input, nothing needs a "Got it", nothing pauses the round or the card. Every moment goes away by itself. |
| One at a time | At most one learn moment per screen. On the results card the order is: Stars explainer, then "Daily is open", then the aim miss note. The loser waits for the next card. |
| Existing surfaces only | The Star pane's foot box (PHONE-READABILITY A2/A3), the deck callout word (`AeroJuice:callout`), the goal intro card, the picker's Daily button and goal box. |
| Phone first | Every string has a max length below, set for a 140 pt Star pane and the callout word at its 18 pt floor. Translations that run over shrink one step (to 12 pt in the foot box, 16 pt in the callout), then truncate. |
| Colours | Ink `#15143A`, gold `#FFD86B`, white. Nothing new. |
| Reduced Motion | No pulses or pops; the words still show for the same time. |
| When the bit is set | Only once the player has had the whole moment on screen (see each). Leaving early means it plays again next time. |

## 1. Stars explainer (once ever; save bit)

**What:** the first time the results card shows the three glyph stamps (a rated win), the foot box walks the three stars, one at a time, then says what all three pay. It reads like the card finishing its own sentence, not a tip.

| | |
|---|---|
| Where | The Star pane's **foot box** (x 8, y `H - 46`, w `Mw - 16`, h 38), top priority that one time. No "?" chip, no card over the results: the pane is too narrow for a sentence and a sheet would be a stop sign. |
| Starts | 0.6 s after the count "+N ★" lands (so the stamps, their thunks and the count are done). |
| Beat 1 (1.3 s) | The first glyph slot gets a ring (white, 2 px, 30x30, pulses 1 → 1.15 → 1 once). Foot: `deck.learn.stars.goals`. |
| Beat 2 (1.3 s) | Ring moves to the second slot. Foot: `deck.learn.stars.tidy`. |
| Beat 3 (1.3 s) | Ring moves to the third slot. Foot: `deck.learn.stars.sharp` (on Hard: `sharpHard`). |
| Beat 4 (stays) | Ring gone; all earned glyphs pop once together (1.2 → 1, 0.18 s). Foot: `deck.learn.stars.all` with `{amount}` = this heat's three-star pay (10 on Medium; the number `deck.stars.pickerTop` already uses). Stays until the card closes. |
| Text | One line, 14 Medium, white; the star's name in gold. Each line fades in 0.12 s. |
| Ring on a missed star | Same ring on the hollow ☆; the line is the same. It tells the player what the empty one is for. |
| Sound | `deck_tidy_relight` at 0.25 on each ring move. Nothing on beat 4 (the card has had its chord). |
| Goes away | By itself. Keys (Hatch / Leave / Again) work the whole time. |
| Bit | Set when beat 4 shows. Closed earlier: plays again on the next rated win. |
| After | The foot box returns to its normal notes (the missed-star hint and the rest). |

## 2. Easy gets aim goals (a save's first three aim rounds on Easy; from `stats.rounds`)

**What:** two light touches, so the change is noticed before the round and explained if it goes wrong.

| | Round start | Lost round |
|---|---|---|
| Where | The **goal intro card**: one extra line under the goals. Then the **deck callout** when the first ball is ready. | The results card's **foot box**. |
| Copy | Card line: `deck.learn.aim.card`. Callout: `deck.learn.aim.go`. | `deck.learn.aim.miss` |
| Look | Card line: 14 Medium, gold, one line. Callout: the normal callout (tier 2 light colour, not `big`), no cue of its own. | 13 Medium, white, up to two lines in the 38 pt box. |
| Stays | Card line: with the card. Callout: the normal praise time (`Juice.PraiseFor`). | Until the card closes. |
| Goes away | Timeout. The first drop also clears the callout. | With the card. |
| Which rounds | Aim round 1: card line and callout. Aim rounds 2 and 3: callout only. Round 4 on: nothing. | Only in those three rounds, only when a placed goal was the one missed. |

Also in those three rounds: the spot the goal names (middle, left, far, bank) gets its existing goal-zone highlight pulsed twice at round start, if the board already draws one. If it does not, skip it; do not build one for this.

## 3. The Daily opens (from rounds played and "has a Daily ever been finished")

| | |
|---|---|
| The moment it unlocks | On the results card of the round that takes `stats.rounds` to 5: foot box `deck.learn.daily.open`, 14 Medium, gold. Once (it can only be true on that card). |
| Picker: sticker | A **"NEW!"** pill on the Daily button's top-right corner, overlapping by 6: 36x16, gold fill, ink text 11 Bold, ink stroke 1.5, tilted -8 degrees. Pulses 1 → 1.1 → 1 three times when the picker opens, then sits still. `deck.learn.daily.sticker`. |
| Picker: line | In the picker's goal box (the text right of the Daily and Board buttons), while the sticker shows and no heat card has been tapped this visit: `deck.learn.daily.line`. 14 Medium, white, two lines at most. Tapping the Daily button keeps the line; tapping another heat puts the normal goal preview back. |
| First Daily's intro card | `deck.daily.egg.help` shows here, as WEEKLY-DAILY-EGG already says (first three Dailies). It does **not** go on the picker: the pips line there ("Free egg: 0/5") already does the job, and the picker line stays one thought. |
| Goes away | Sticker and line: gone for good once a Daily has been played to its end. No timeout before that, no tap-to-dismiss. |
| Sound | None. |

## 4. JACKPOT (once ever; save bit)

**What:** on the player's first V in a round where a jackpot can happen (Medium, Hard, the Daily; never spend it on Easy or the Welcome round), "Big one!" grows into a three-beat callout.

| Beat | Text | Look | Time |
|---|---|---|---|
| 1 | `deck.tension.bigOne` ("Big one!") | as today | 0.9 s |
| 2 | `deck.tension.another` ("Make another!", exists) | same colour; the ladder's burst pip pulses with it | 1.1 s |
| 3 | `deck.learn.jackpot.two` | `big` (gold `#FFE27A`, the bigger punch) | 1.4 s |

| | |
|---|---|
| Where | The deck callout word, as "Big one!" today. Three short beats, not one long line: the word is 10% of the board's width per character row and "Make another! Two V's = JACKPOT!" cannot fit a phone. |
| "V" | Not used in the copy. Kids do not read the roman numeral as a name; the callout is on top of the ball it means. |
| Sound | Beat 1: `deck_big_one` (its normal cue). Beats 2 and 3: `deck_tidy_relight` at 0.30, pitch 1.0 then 1.12. Never `deck_jackpot` (that is the prize). |
| Goes away | Timeout. A merge callout that arrives meanwhile waits; a real jackpot cancels the rest at once and plays as normal. |
| Bit | Set when beat 3 shows, or when a jackpot happens first (they have learned it the best way). |
| After | "Big one!" alone, as today. |

## Copy (UICopy, `deck.learn.*`)

| Key | Text | Max chars |
|---|---|---|
| `deck.learn.stars.goals` | `Goals: all done` | 18 |
| `deck.learn.stars.tidy` | `Tidy: a low pile` | 18 |
| `deck.learn.stars.sharp` | `Sharp: a big score` | 18 |
| `deck.learn.stars.sharpHard` | `Sharp: a JACKPOT` | 18 |
| `deck.learn.stars.all` | `All 3 pay {amount} ★` | 18 |
| `deck.learn.aim.card` | `New: goals have a spot!` | 26 |
| `deck.learn.aim.go` | `Aim your drops!` | 16 |
| `deck.learn.aim.miss` | `Goals have a spot now. Aim for it!` | 38 |
| `deck.learn.daily.open` | `New: the Daily is open!` | 24 |
| `deck.learn.daily.sticker` | `NEW!` | 5 |
| `deck.learn.daily.line` | `One board for everyone today. Your best try counts!` | 56 |
| `deck.learn.jackpot.two` | `Two = JACKPOT!` | 14 |

The star names in `stars.*` are the existing `deck.stars.goals / tidy / sharp` words; keep them the same in every language. "the Daily" stays "Daily". Run the translation export and sync before the publish.

## Test pass rows (for V3-TEST-PASS when it lands on the beta)

- Fresh save, first rated win: the foot box names the three stars one by one with a ring, ends on "All 3 pay N ★". Next win: gone.
- Round 6 on Easy: the goal card says "New: goals have a spot!", "Aim your drops!" at the first ball. Lose it: the card says to aim. Fourth aim round: nothing.
- Round 5's results: "New: the Daily is open!". Picker: NEW! on the Daily button and the one-line explainer. Finish a Daily: both gone.
- First V on Medium or Hard: "Big one!", "Make another!", "Two = JACKPOT!". Next round: only "Big one!".
- Beta and Studio: a test command to clear the two bits (join `/unlockall`'s family). Never live.
