# Test pass: beta (53), 2026-11-29

**Build:** Pocket Pals Beta (place 107705084891479), **v181**. Live untouched.

**Covers:** your beta (52) notes (`FEEDBACK.md` in this folder): the Bonus Egg card's look, no world clicks under cards, the Things to do order, the "?" cards, and onboarding guardrails.

**Start:** `/freshsave`, then rejoin (for section C). Sections A and B work on any save.

**Checked in Studio before publishing:**
- Pocket menu, Things to do, Hatch eggs and the "?" cards all block the world: no prompts, no taps on the machine. Closing everything frees it again.
- The Things to do order and a "?" on every row and every egg tile.
- An egg tile's "?" opens its card without picking that egg.
- The Welcome round's Skip tutorial, and the stork and Bear after it.
- Found and fixed: the Skip tutorial pill was hidden behind the "Drop a ball!" panel.
- 180 offline specs pass, with no script errors.
- **Not checked in Studio:** the Bonus Egg card itself (it needs the nest step), and the guardrail timers.

## A. Cards and the world (notes 1, 2)

| Try | Look for |
|---|---|
| Open any card or screen: Pocket menu, Hatch eggs, Things to do, Book, Stats, Wardrobe, a reveal, the Pocket Deck | Clicking the egg machine, the nest or your pet behind it does nothing. No E prompts show. |
| Close it and click the machine straight away | The closing tap never opens the machine. A moment later it works again. |
| The Bonus Egg card (at the first tuck, or the nest's "?") | The new glass card: the egg, three short facts, one button. |

## B. Things to do and the "?" cards (notes 3, 4, 5)

| Try | Look for |
|---|---|
| Things to do | The order: (Gift), Pocket Deck, Customize, Dress up, Stats, Garden Dash, Pet Park, Garden finds, Quests, Book, Deck style. |
| The "?" on any row | A card: what it is, three facts, and a button that goes there. |
| Hatch eggs: the "?" on each egg | A card for that egg. It doesn't pick or buy the egg. |
| Phone size | Text is readable; the card fits. |

## C. Onboarding guardrails (note 6)

| Try | Look for |
|---|---|
| Welcome round | **Beta 54 (v182):** no Skip tutorial any more. If the round stalls, the Bear comes at 4 minutes anyway (alt-tabbed time counts). |
| Ignore the pet's lead twice | Onboarding moves on: the tuck is waived and the next steps come. |
| Tap the moon chip far from the nest | The egg tucks in, with the celebration. |
| Leave within 10 s of the deck tour, rejoin | The tour doesn't replay. |
| Wait on "You're all set" | It finishes on its own after 90 s. |
| Settings | "Skip the tips" is always there during onboarding. **Beta 54:** picking it pays the +5 welcome gift, with a "+5 Stars" toast. |
| Stuck anywhere for 20 minutes, or 3 sessions on one step | The course ends and the welcome gift (+5) is paid. |

## Known gaps

- Fable's call: the moon chip has no "Tuck it in" words yet.
- The info card closes without an animation.
