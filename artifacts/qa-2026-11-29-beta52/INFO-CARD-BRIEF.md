# Info card brief (Fable, 2026-11-29, beta 52)

Spencer on shot-96 (the Bonus Egg card): "Can we make this screen look better?" Plus a "?" beside each egg in Hatch eggs and each Things to do row. One reusable card serves all three. Looks and copy only; Opus owns the build.

## 1. What is wrong in shot-96

Flat `#2667AD` slab with an ink outline, a 60 px flat icon lost in the corner, the status as loose text, six equal white bullets (a wall), a back arrow where a close belongs, half the card empty. Nothing glassy, nothing to look at.

## 2. The card: `InfoCard.open(spec)`

One overlay in HowItWorks' ScreenGui and shade stack (same keys: B/Backspace or a tap outside closes, A/Enter/Space takes the primary). Landscape, two columns: **hero window left, words right**. Surface is `DeckGlassUI.card` with the worn plate's `DeckGlass.palette` (Cloud Glass values shown), so it reskins with the faceplate.

| | Desktop | Phone 812x375 | Phone 667x375 |
|---|---|---|---|
| Card | 640 x 380, centred | 632 x 311, centred, top ≥ 52 (under the chips) | 587 x 311 |
| Radius / pad | 20 / 24 | 16 / 16 | 16 / 14 |
| Hero window | 240 x 332 | 196 x 279 | 176 x 283 |
| Column gap | 24 | 16 | 14 |
| Title (Fredoka One) | 30 | 24 | 22 |
| Tagline (Builder Sans Medium) | 17 | 15 | 14 |
| Fact row height / gap | 44 / 8 | 34 / 6 | 34 / 5 |
| Fact disc / text (Builder Sans Bold) | 32 / 16 | 26 / 14 | 26 / 13 |
| Status pill | 28 tall, Bold 13 | 24, Bold 12 | 24, Bold 12 |
| Primary key | 168 x 48 | 132 x 44 | 120 x 44 |
| Close × | 40 disc, hit 44 | 32 disc, hit 44 | 32 disc, hit 44 |

**Card surface** (DECK-AERO section 2, unchanged recipe): body gradient 90° `glassTop #2667AD` → `glassBottom #1B4F86`; rim UIStroke 1.5 px `#B5CEE8`, transparency .15 top → .70 bottom, on a Frame; gloss on the top 46%, white .90 → .96; bounce on the bottom 35% in `accent #8FD2FF`, 1 → .84; shadow sibling at (0, 4), black .70. No ink outline, no lip. Shade behind: the Kit shade as HowItWorks uses it.

**Hero window** (the light "little world", same as WelcomeDeck2's egg card): radius card − 6; gradient 90° white mixed 35% to accent (`#D8EFFF`) → accent mixed 35% to glassTop (`#6AACE2`); rim 1.5 px white at .30; a gloss arc on the top 40%, white .72 → 1; a grass arc along the bottom 22% (`#8FE36B` → `#4FC04A`) for garden subjects, or a soft floor ellipse (black .82) for deck subjects; 3 static bubbles (8, 12, 18 px, white .88, rim white .5). The subject sits centred at 70% of the window width over a blob shadow.

| Subject | Hero |
|---|---|
| Bonus Egg | the sleepy nest egg (the 3D nest egg in a ViewportFrame; the flat icon from shot-96 only as fallback), closed eyes, one "z" bubble |
| Egg types | that egg's 3D shell (`View.shellOf(id)`, the same model the hatch pane previews), tilted 8°, slow WobbleEgg idle |
| Activities | a 96 px (72 phone) glass disc in the row's tint with its Kit.icon at 56%, white, plus the gloss arc |

**Right column**, top to bottom, left aligned:
1. **Status pill** (optional, live): glass pill per DECK-AERO: `pill #BFE6FF` gradient, 1 px white .45, ink `#0E1924`. Bonus Egg ready state uses `good #43DB5F`.
2. **Title**, white. 6 px below the pill.
3. **Tagline**, one line, `soft #D8EAFC` (wraps to two at 667).
4. **Fact rows**, 2 to 4, never more. Each is a full-width track: radius 12, `glassBottom` mixed 60% to ink (`#132F4B`) at .35 transparency, 1 px white .82 rim; a disc at left (accent-to-white gradient, ink icon); text white, one line, shrink to fit (min 12). No bullets, no full stops.
5. **Primary key**, bottom right: green key from DECK-AERO (`#7BEE8C` → `#2FC552`, white rim .4, ink label, 6 px ledge, Fredoka One 18/16). When the card has "Go there"/"Open"/"Play", "Got it" is not shown; × closes.
6. **Close ×**: top right, inset 12; white → `#DDEBFA` disc, ink ×, 1 px white rim. Replaces the back arrow.

If four facts do not fit at 667x375, drop the tagline to one line and the fact gap to 4 before shrinking text. Nothing under 12 px.

**Motion**: shade fades in .12 s; the card scales .92 → 1 with Back ease-out in .22 s and fades 0 → 1 in .12 s; hero subject pops .8 → 1 at +.08 s; fact rows rise 8 px and fade in, staggered .04 s; one gloss sweep (`DeckGlassUI.sweep`) at the end. Close: scale to .96 and fade in .10 s. **Reduced Motion (`Kit.reduced()`) or low AliveBudget**: a .10 s fade only; no scale, stagger, sweep, bubbles or wobble.

## 3. Content

Rules: numbers come from the catalogues at runtime (prices below are today's placeholders, never typed into copy); odds chips reuse the existing odds data and wording, and restricted players get "Next: {item}" in place of the odds chip. No countdowns except the Bonus Egg's own nap, no "limited", no "hurry". Icons are Kit.icon names; **new glyphs needed: `clock`, `gift`** (fallback `sparkle`).

### Bonus Egg (replaces `nest.help`; 6 bullets become 4)

| Part | Copy |
|---|---|
| Status | "Hatches in {hours} h · Egg {count} of 7" / "Hatch me!" when ready |
| Tagline | "A free egg, napping in the nest." |
| Facts | clock "Naps {hours} hours, even while you're away" · gift "Inside: {kind} and {stars} Stars" · star "Always free" · egg "Hatch it and a new one naps" |
| Button | "Got it" (ready: "Hatch") |

Dropped: "not one of the eggs at the machine" (the nest hero says it) and "Naps can't be hurried" (the tagline and fact 1 cover it).

### Hatch eggs (list order from `RackShop.order`)

| Egg | Tagline | Facts | Status pill |
|---|---|---|---|
| Toy Egg | "A toy to carry and chase." | egg "1 toy per egg" · star "{price} Stars" (20) · sparkle "{count} toys left to find" | "All collected" when so |
| Toy Colour Egg | "A new colour for a toy you own." | ball "1 colour per egg" · star "{price} Stars" (15) · sparkle "New picks every day" | none |
| Outfit Egg | "Hats, tees and more for your pet." | shirt "1 outfit from today's picks" · star "{price} Stars" (25) · sparkle "New picks every day" · target "Tap a pick to try it on" | none |
| Paint Egg (`look`) | "Paint and shine for your pet." | drop "1 paint pot or 1 shine" · star "{price} Stars" (12) · sparkle "Now and then, a rare charm" · bars "Odds are on the label" | none |
| Deck Egg | "A new look for your Pocket Deck." | faceplate "1 plate or ball theme" · star "{price} Stars" (60) · sparkle "New picks every day" | none |
| Stat Egg | "A snack that speeds up training." | egg "1 Stat Snack per egg" · star "{price} Stars" (15) · bars "Extra XP in one stat" · trophy "A Feast within 8 eggs" | "Next: {stat} {size}" for restricted players |

Button on every egg card: "Got it". In gift mode the price chip reads "Free gift!" on the gift's egg. Hidden eggs (Feature, Material, Hue, Companion) get no card. Naming to settle: the list says "Stat Egg", the gift chain says "Snack Egg"; pick one (I suggest **Snack Egg**, shorter and kinder).

### Things to do

| Row | Tagline | Facts | Button |
|---|---|---|---|
| Gift waiting | "A free egg is waiting for you." | gift "It's at the egg machine" · star "Free" | "Show me" |
| Pocket Deck | "Drop balls, win Stars." | ball "Tap to drop a ball" · star "Stars buy eggs" · trophy "Beat your best score" | "Play" |
| Customize your pet | "Paint it. Make it shine." | drop "Pick a paint pot" · sparkle "Add a shine" · egg "Pots come from the Paint Egg" | "Show me" |
| Dress up your pet | "Try on hats, tees and more." | shirt "Tap an outfit to wear it" · egg "Outfits come from the Outfit Egg" | "Show me" |
| See your pet's stats | "See how your pet is growing." | bars "Heart, speed and more" · egg "Snacks help a stat grow faster" | "Show me" |
| Garden Dash | "Race your pet. It's free!" | trophy "Run, jump and dash" · paw "Race with friends" · star "Stars races today: {done} of {total}" (only with prizes on) | "Show me" |
| Pet Park | "Pets play together here." | paw "Meet other pets" · smiley "Play dates: {count} of {target}" · star "Play dates pay Stars" | "Show me" |
| Garden finds | "Little surprises hide in the garden." | sparkle "{count} finds waiting" (or "Come back later") · target "Follow the trail" | "Show me" (dimmed at 0) |
| Finish quests | "Small jobs, nice rewards." | quests "{done} of {total} done today" · star "Quests pay Stars" · sparkle "Miss a day, lose nothing" | "Open" |
| Fill your collection book | "Every find goes in your book." | book "{percent}% found" · trophy "Full pages give rewards" | "Open" |
| Change your deck style | "Dress up your Pocket Deck." | faceplate "{owned} of {total} styles" · egg "New styles come from the Deck Egg" | "Open" |

The status pill on activity cards is the row's own live line (already translated), shown only when it adds something ("A race is on", "2 finds waiting"). Park and Dash keep their multi-card HowItWorks sets behind a small "More" text key beside the primary (secondary key, same height), so nothing is lost. Facts marked as claims about rewards (book pages, play dates) must match what the build pays; cut the chip if not.

## 4. Where the "?" sits

One control everywhere: a glass disc, white → `#DDEBFA`, ink "?" in Builder Sans ExtraBold, 1 px white rim, 3 px ledge (the compact secondary key). Focusable, and announces `nest.helpAsk` ("What is this?").

- **Egg tile**: top right corner of the tile, inset 6. Drawn 28 px (24 phone); invisible hit pad 44 x 44 anchored to the same corner, above the tile's own button in ZIndex so a tap on it never selects or buys. The "New" dot moves to the top left. In gift mode the "?" stays lit on dimmed tiles.
- **Things row**: every row gets one, in today's `help` slot (left of the go key, 8 px gap, 44 x 44, drawn 32 in two-column/phone). `Page.layout` already reserves it; `wide` text widths are no longer used.
- **Bonus Egg**: the existing "?" disc and Peek open this card.
- Gamepad: on a Things row, left from the go key reaches "?"; on an egg tile, Y opens the card (hint glyph in the pane footer).

## 5. Things to do order

1. Gift waiting (only while one waits)
2. Pocket Deck
3. Customize your pet
4. Dress up your pet
5. See your pet's stats
6. Garden Dash
7. Pet Park
8. Garden finds
9. Finish quests
10. Fill your collection book
11. Change your deck style

Changes this needs: (a) ticked learn rows **stay in place** (tick badge only) rather than sinking below the undone ones, or the top of the list reshuffles and stats falls away; (b) the Dash row moves up from last, so `paint()`'s "seen only when last" rule must key on the row id; (c) while the Dash lesson waits it still jumps to slot 1 (2 after a gift). In two columns this reads Deck | Customize, Dress | Stats, Dash | Park: the things Spencer named fill the first screen.

## 6. Build notes and risks

- New `src/client/InfoCard.lua` (the overlay) and `src/shared/InfoCards.lua` (pure spec table: hero, tagline key, fact keys with icon and vars, button) with a spec asserting 2 to 4 facts and every key present in UICopy. Copy under `UICopy.info.*`; run the localization export and sync.
- ViewportFrame heroes: one at a time, built on open, destroyed on close. Fallback to the 2D egg art if the model is missing.
- Contrast floors from DECK-AERO hold: white on the body 5.7:1; fact text sits below the gloss line; `soft` only for the 14 px+ tagline.
- Behind an Alive switch (`infocard`); off = today's `nest.help` list and no new "?" discs. Add the V3-TEST-PASS row.
- Check at 667x375 with the longest locale (German) for four-fact cards, and with Reduced Motion on.
