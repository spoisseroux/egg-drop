# Fable: the two onboarding cuts (copy, look, sound)

For `PLAN-ONBOARD-CUTS.md` (2026-12-19). Read with `AllSetCard.lua`, `DeckTour.lua`, `TeachPointer.lua`.
Existing cues (`charge`, `rarity_common`, `stars_total`), existing buzzes (`settle`, `land`, `pop`), existing palette
(ink `#0E0F12`, gold `#FFC14D`, the four confetti colours). No new art, no new sounds.

The idea in one line: **the stamp press is the party popper.** The card opens quiet and one stamp short; their tap
finishes the row, and only then does "Tutorial complete!" go off.

## The copy

| Key | String | Where | Notes |
|---|---|---|---|
| `onbAllSet.stampTitle` (new) | `One last stamp!` | End card title while the stamp is due | 15 chars |
| `onbAllSet.stampSub` (new) | `One stamp a day. Each one pays Stars!` | Sub-line while the stamp is due | 36 chars. What it is, then why |
| `stamp.button` (existing) | `Stamp today +{reward}` | The button while due | Unchanged on purpose: the same words as the Quests button they meet tomorrow |
| `stamp.landed` (existing) | `+{reward} Stars` | Pop over the fourth stamp | Unchanged |
| `onbAllSet.done` (existing) | `Tutorial complete!` | Title, once the stamp lands (or the wait gives up) | Unchanged |
| `onbAllSet.stampNext` (new) | `A new stamp waits tomorrow!` | Sub-line after the stamp lands | 27 chars. The reason to come back. Replaces `giftSub` on this path (the pill already says "Welcome gift") |
| `onbAllSet.stampLater` (new) | `Your stamp is waiting in Quests.` | Sub-line when the stamp could not be saved in 6 s | 32 chars. True, and no error word |
| `onbAllSet.gift` (existing) | `+{count} ★ Welcome gift!` | The gold pill | Unchanged |
| `onbAllSet.next` / `onbAllSet.hatch` (existing) | `What's next?` / `Hatch one!` | The button after the stamp | Unchanged rule |
| `teach.tourPlay` (new) | `Your turn! Drop one!` | Tour step 6, replaces `teach.tourQuests` under `tourplay` | 20 chars, 25 with "  6/6" |
| `teach.leaveEgg` (new) | `A second egg is waiting!` | Ring on results Leave, next step is the Bonus Egg tuck | 24 chars. Matches the card's "A second egg!" |
| `teach.leaveStamp` (new) | `One last stamp is waiting!` | Ring on results Leave, next step is the end card with the stamp due | 26 chars. Matches the card's title |
| `teach.leaveGarden` (new) | `{pet} is waiting for you!` | Ring on results Leave, anything else (end card, stamp not due) | Fits both; the fallback |

`teach.tourQuests` stays in the table for `tourplay` off. Sub-lines: `TextScaled` with max 16, min 13, so longer
languages shrink instead of running past the glass.

## 1. The end card while the stamp is due

Same 320x210 card, same places. Nothing new needs room, so 600x360 is safe: 210 + 34 for the pill + 36 of headshot
is 280 px, under the 360.

**Opening (card clock, as today except where marked):**

| t (s) | Beat | Cue | Buzz |
|---|---|---|---|
| 0.00 | Pet cheers, 24 bubbles rise. **The 16 confetti dots are held back** | `charge` 1.0 | `settle` |
| 0.15 | Card pops | | |
| 0.30, 0.38, 0.46 | Hatch, Play, Nest land with their gold ticks | `charge` 1.12, 1.26, 1.40 | `land` each |
| 0.54 | The fourth slot fades in **empty** (0.15 s). No cue, no buzz: the missing beat is the invitation | | |
| 0.60 | Title `One last stamp!` pops in small (1.15 to 1 in 0.12 s). No `rarity_common`, no sweep, no `pop` buzz yet | | |
| 1.20 | Sub-line `stampSub` and the button `Stamp today +4`. Pressable at once (no settle wait: there is no gift to watch) | | |

**The title waits.** "Tutorial complete!" over an empty slot would be a fib, and it would spend the punch before the
tap. The title is the reward for the press.

**The empty slot** (44 px holder, same centre as the landed one):
- No disc fill, no ink ring. A dashed ring instead: 12 dashes, each a 6x3 px rounded Frame, ink at 0.45 transparency,
  on a 19 px radius, turned to follow the circle.
- Inside, the same `★` glyph as the landed stamp, gold at 0.65 transparency, no ink stroke: a ghost of the stamp.
- No tick badge. The "Stamp" label under it at 0.5 transparency.
- Pulse: the slot scales 1.0 to 1.08 and back every 1.2 s (the pointer's own beat). The gold button breathes with
  it, 1.0 to 1.04, in step, so the eye goes slot, button, slot.
- **The slot is a button too.** Tapping it is the same press as the gold button. You stamp where the stamp goes.
- No hand, no pink ring: one card, one gold button, one gap in the row is enough.

## 2. From the press to "What's next?"

Two clocks: **P** is the press, **C** is when the snapshot shows the stamp saved (usually 0.1 to 0.4 s after P).

| When (s) | Beat | Cue | Buzz |
|---|---|---|---|
| P | Button dips to 0.94 and back (0.08 s), then dims to 0.35 and stops taking presses. Its words do not change. The slot's pulse doubles speed (0.6 s): it is inking | none (the button's own click) | `settle` |
| C + 0.00 | **Stamp lands**: dashes gone, disc and ink ring in, star full gold, 1.4 to 1.0 in 0.12 s, the gold tick pops, label to full ink | `charge` 1.55 | `land` |
| C + 0.12 | `+4 Stars` pops in the stamp's label place (changed 2026-12-19: over the slot it lay on the title), rises 4 px, holds 0.7 s, fades 0.2 s, then the label is back | | |
| C + 0.30 | **Title swaps to `Tutorial complete!`** and punches (1.45 to 1 in 0.12 s). The light sweep crosses the card (0.5 s). The 16 confetti dots rise now. Sub-line becomes `stampNext`. Button back to full gold reading `What's next?` (or `Hatch one!`), with a small pop 1.1 to 1 | `rarity_common` | `pop` |
| C + 0.70 (or when the gift's Saved lands, if later) | Card grows 34 px (0.2 s), the gold pill pops, five Stars fly from the headshot 0.08 s apart, 0.35 s each | `charge` 1.08, 1.16, 1.24, 1.32, 1.40 as each lands | |
| C + 1.37 | Last Star lands, pill reads `+5 ★ Welcome gift!` and punches 1.3 (0.25 s) | `stars_total` | `land` |
| C + 1.62 | Last beat over | | |
| C + 2.62 | The button takes presses (the existing 1 s settle rule, from the last beat) | | |

So the party is 1.6 s and the button is live about 2.8 s after the press. One rising ladder of `charge` runs through
the whole card: 1.0 at the open up to 1.55 on their stamp, then `rarity_common`, then the gift's own little ladder and
`stars_total`. Ask for the gift at C, not at C + 0.70, so the answer is usually back in time.

- **Gift refused, slow or never:** no pill, nothing held. The last beat is the title punch (C + 0.42), so the button
  is live at C + 1.42. A gift that lands later, with the card still up, plays as today and pushes the settle back.
- **`Hatch one!`:** the existing rule. 4 + 5 Stars may tip it over; it turns when the Stars cover the egg, never back.

**Reduced Motion:** the empty slot and the button sit still (no pulse, no faster pulse while inking; the button still
dims). The stamp appears at full size at C. `+4 Stars` shows in place for 0.9 s and hides, no rise. The title swaps
with no punch, no sweep, no confetti. The pill shows `+5` at once with one `stars_total` and one `land`. Every cue and
buzz above stays, at the same times. Settle is the existing Reduced Motion rule (from the gift's start).

## 3. The stamp could not be saved in 6 s

No error, no red, no "try again". At P + 6:

- The fourth slot **stays empty** and stops pulsing (dashes and ghost star stay, label stays dim). We do not draw a
  stamp the save does not have.
- The title still becomes `Tutorial complete!` with its punch, sweep, confetti, `rarity_common` and `pop`. They did
  finish the course, and three out of four reads fine once the title says so.
- Sub-line: `Your stamp is waiting in Quests.`
- No pill (the gift follows the stamp; it is paid when they stamp).
- Button: full gold, `What's next?`, live 1 s after the title punch. It opens Things to do, where Quests is.
- If the snapshot shows the stamp after all while the card is still up, play section 2 from C + 0.00 (the title is
  already swapped, so skip that row's title beat; the sub-line becomes `stampNext`).

Between P and P + 6 nothing changes but the fast pulse and the dim button. No "Saving" words: most waits are under
half a second, and a word would flash.

## 4. The tour's last step

Quests is the wrong thing to end on now. The step used to be followed by the deck closing; under `tourplay` it is
followed by a live round, and "Tap here for quests" sends them into a menu the moment they could play. Quests is
still taught by the round-two pointer (`teach.quests`, "Quests pay extra ★").

Under `tourplay`, step 6 becomes:

- id `play`, cards `{"Next","Goals"}` (the NEXT card on both layouts; Goals if a layout has no NEXT card),
  words `teach.tourPlay`: **`Your turn! Drop one!`**
- It lights the ball they are about to get, the Next press hands over the round, and the first thing they do is the
  thing the label said. The count still reads 6/6.

## 5. The ring on results' Leave

The default pointer on the Leave button (hand, pink ring, white label; near the bottom of a phone the hand comes from
above by itself). Label by what waits:

- Bonus Egg tuck next: **`A second egg is waiting!`**
- End card next, stamp due: **`One last stamp is waiting!`**
- Otherwise: **`{pet} is waiting for you!`**

Each one names the exact thing the next card's title says, so the promise is kept word for word. No cue, no buzz
(the results screen has just played its own). Reduced Motion: ring and label, no hand, as the pointer already does.
Replay stays untouched and unlit.

## For the build

1. `Card.layout` needs a "stamp due" variant: three landing cues at open (drop the 0.54 `charge` and the 0.60
   `rarity_common` / `pop`), and the landing beats on clock C.
2. The confetti dots need their own start time (C + 0.30, or P + 6 on give-up; 0 on the not-due card, as today).
3. `Card.settled` gains the stamp path: last beat is the title punch at C + 0.42 with no gift.
4. Not due at open: today's card exactly, today's words.
