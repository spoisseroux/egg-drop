# Test pass: beta (47), 2026-11-28

**Build:** Pocket Pals Beta (place 107705084891479), **v165**. Live untouched.

**Covers:** your beta (46) notes (`artifacts/qa-2026-11-28-beta46/FEEDBACK.md`, 18 of them), plus two of your decisions:
- the napping egg is now the **Bonus Egg**;
- the **grove is on by default** on the beta.

**Start:** `/freshsave`, then rejoin.

**Checked in Studio before publishing** (shots are in this folder):
- **Deck tour:** the deck opens, a tap at 1.2 s doesn't drop a ball, the tour runs all 5 steps, the deck closes itself, and "You're all set!" shows.
- **Grove waterfalls:** they're real blue water with moving streaks; the white plane is gone.
- **Cliff path:** viewed from the foot and the stairs.
- 173 offline specs pass, with no script errors.

## A. Onboarding (notes 1, 13, 14, 15)

| Try | Look for |
|---|---|
| Fresh save, then the Welcome round. Then: pet, tuck the egg, "Let's try playing a game!", open the deck | The tour starts. Your taps don't drop balls until it does. Tap through 5 steps and the deck closes itself. "You're all set!" shows back in the garden. |
| Alt-tab during it, then come back and click once | The deck button's ring comes back. Mouse moves alone count only 2 s after you leave. |
| The "Let's try playing a game!" bubble | Sized to its text, centred, clear of the ×. |
| Things to do → "See your pet's stats" → Show me | The pet screen opens with the Stats button ringed. Open Stats and the row ticks. |

**Watch:** I opened the deck early as a shortcut, before petting and the nest, and the "All set" card still showed Pet ✓ and Nest ✓. Tell me if it ever does that in the normal order.

## B. The Bonus Egg (was "napping egg"), the machine, reveals (notes 6, 8, 9, 10, 18)

| Try | Look for |
|---|---|
| Hatch the Bonus Egg (its clock runs 8 h, so it needs a real wait or an old save) | It rocks and pops in the nest, then the **full reveal** opens every time. Stars get a gold burst, a big "+N" and a "Stars!" sticker. A hat says "So cute!", because it's already on. The next egg lands after you close the reveal. |
| Its "?" card and labels | They say "Bonus Egg" and "not one of the eggs at the machine". |
| Outfit Egg hatch, or the Outfit gift | Your pet in its current look wears **only the new item**. The pet shows first, then the item pops on with sparks. Tap to skip. |
| Today's picks cards | The same rule: the current look, only that item. |
| The Free egg! badge on the machine | In front of the dial, not clipping. |
| The Wobble Egg on its crag, and the nest | Both sit on the ground, no floating. (Your shot was the Wobble Egg.) |

## C. Fruit (notes 11, 12)

| Try | Look for |
|---|---|
| Shake a tree and let your pet eat | Softer noms, a crumb crunch and a lighter gulp, then a happy squeak and coo. |
| What it gives | Over the pet: "+2 ♥" and "+1 Power / Speed / Jump / Energy" for that fruit (sunset → Power, berry → Speed, pear → Jump, golden → Energy). A little wiggle. |
| The daily cap | Only the first 3 fruits per pet per day give the stat. After that, only ♥. |

## D. World (notes 2, 3, 4, 5, 7)

| Try | Look for |
|---|---|
| The grove's gorge waterfalls | See-through blue water with moving streaks following the curve. No white plane. |
| The cliff path: foot, steps, top | No sky through slits, no wedge at the top, no rock blades at the foot. The rocks stay solid when the camera pushes into them. The foot boulder is no longer on the tread. |
| Walk into the tree trunks | Players bump into trunks; pets still walk past. |
| **Note 4, the "big chunk"** | Is it still there? If so, I think it's the square patch of lawn on the terrace rim face above the stairs. Tell me where you see it. |
| Balloons | Not rideable. That came from my test doc's wording; nothing in the game lets you ride them. |

## E. Deck (notes 16, 17)

| Try | Look for |
|---|---|
| The deck HUD side tiles (shot-83's view) | One spacing system: the same gutters, gaps, padding and pill offsets, with both columns aligned to the well. |
| "Waiting to catch up with the network" | **Not fixed yet.** It needs a Studio run with simulated lag. Tell me when it happens: right after a tap, or mid-round? |

## Known gaps

- The cliff path's "big chunk" isn't identified for certain (see D).
- Deck lag isn't addressed yet (see E).
- Stars and passes are deliberately **not** in onboarding or Things to do. An "Earn Stars" row is offered if you want it.
