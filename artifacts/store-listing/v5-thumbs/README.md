# The seven thumbnails, rebuilt in the ad style (drafts)

Fable, 30 November 2026. **Nothing here is uploaded, posted or committed.** Opus reviews, then Spencer.

Spencer: "I like those old thumbnails, should we give the rest of them new varied color palettes like the ads?"
then "Rebuild all seven". These are v3's T1 to T7 (`../v3-handheld`): same headlines, same layouts, same chunky
lettering, rebuilt with the approved ad look (`../v4-live-1204/ads_v4.py`) and with what the game ships today.

Rebuild with `python build_v5.py` (or `python build_v5.py T2 T5` for some). Every image is our own Studio
captures and cut-outs plus code-drawn type, chips and sticker edges. No AI imagery, no outside assets.

## Files

| File | What it is |
|---|---|
| `T1-hatch-a-handheld-pal.png` ... `T7-decks.png` | The seven frames, 1920 x 1080, 1.3 to 1.8 MB each. |
| `*-480.png` | Each frame at 480 x 270. |
| `contact.png` | The three ads and the seven, in carousel order, at 480 x 270. |
| `build_v5.py` | The builder. |
| `raw/` | The new Studio captures (listed below). |

## The frames

| | Headline | Ground (top to bottom) | Deck plate | Ball theme | Deck background | Chip |
|---|---|---|---|---|---|---|
| T1 | hatch a handheld pal | indigo to sky | Cloud Glass (the default) | Smileys (the default) | Canopy | 1 play your handheld, 2 hatch your pal, 3 raise it in the garden |
| T2 | merge big chains | lime to teal | Lime Gel | Planets | Moonpond | merge balls · win Stars |
| T3 | hatch surprise eggs | peach to lavender | none | none | none | six eggs · new picks every day |
| T4 | level up your pal | butter to apricot | none | none | none | six stats · tricks · medals |
| T5 | dress up your pal | hot pink to tangerine | none | none | none | hats · tees · specs · wings · from the Outfit Egg |
| T6 | play with friends | cream to rose | none | none | none | park · toys · friends · name your pal |
| T7 | customize your deck | berry to aqua | Tidepool, Grape Soda, Prism Flare | Bubbles, Bubblegum, Marbles | Creek, Lantern, Moonpond | 25 plates · 14 ball themes · from the Deck Egg |

The ads keep their own: A coral to butter (Honey, Gumdrops), S grape to pink (Sorbet Sky, Gems), D mint to sky
(Aqua Pop, Kittens). No frame repeats an ad's ground, plate or ball theme.

### What is real and what is drawn

| | Real (Studio captures, beta place) | Drawn or borrowed |
|---|---|---|
| T1 | The deck: a Medium round, score 300, chain ×4, 10 balls left. The three pals. The Snack Egg and the Outfit Egg (the Hatch eggs panel's own 3D previews). | The Bear bursting from the Toy Egg is the icon's hero (Studio cut-outs, as in ad A). Toys and Stars are the v2 layers. Headline, chips, sparkles. |
| T2 | The deck: a Hard round, score 560, **chain ×5 with the meter full**, 6 balls on the field plus one falling and one in hand, 4 of 24 left. The two pals. | The "×5!" burst repeats the deck's own chain number. Stars (v2 layers). |
| T3 | All six eggs with their real names, from the panel's 3D previews. The Bunny. | The open Toy Egg and the six toys are v2 layers (the six toys are today's ToyCatalog). The Pom Beanie, Party Hat and Round Specs are the icon's Blender renders of the wardrobe meshes. |
| T4 | The stats panel: the live "Bunny's stats" screen, cropped below its title bar (total level 73, six stat tiles, the Heart row). The pastel Bunny. | The Feast snack is the November capture (Feast is still in the Snack Egg). The six stat icons are the game's own PNGs. "LEVEL UP!" and "+1" are drawn. |
| T5 | Five pals, each wearing the item under it. | The floating hats and specs are the icon's Blender renders. Name pills. |
| T6 | The Pet Park by day, shot at pet height (slide, see-saw, swings, sandbox, the waterfall). Four pals. | The pals are stickers laid over the park plate, not standing in it. Name tags (Sprinkle and Biscuit are real starter names), hearts, notes, toys. |
| T7 | Three decks, three rounds' frames: Tidepool (score 560), Grape Soda (score 930, chain ×5), Prism Flare (score 300, chain ×4). The Bear. | Name pills, Stars. |

No prices are printed anywhere. "25 plates" and "14 ball themes" are the counts `/unlockall` reported on this
build (plates 25/25, balls 14/14). "six stats", "six eggs" and "new picks every day" are read off the live panels.

### The pals (new, `raw/pets-row*-black.jpg`)

Built with the game's own `GardenPetVisual` and `ColourCatalog.dress`, as v4 did. All pastel, each with a second colour.

| Pal | Colours (main + second) | Finish | Wearing | Used in |
|---|---|---|---|---|
| Bear | Peach Fuzz + Mint Cream | Glossy | Mint Pom Beanie, Sky Pearl Beads | T2, T5, T6 |
| Bunny | Cotton Candy + Lemon Chiffon | Pearl | Golden Flower Crown, Rose Bell Collar | T1, T3, T4, T6 |
| Bear | Lemon Chiffon + Cotton Candy | Satin | Berry Party Hat, Bubblegum Stripy Tee | T6 |
| Bunny | Mint Cream + Peaches and Cream | Glossy | Tangerine Pom Beanie, Cherry Round Specs | T2, T5, T6 |
| Bear | Buttercup + Sky Blue | Standard | Peach Sun Hat, Tide Star Hoodie | T1, T5 |
| Bear | Lavender Milk + Lemon Chiffon | Frosted | Bubblegum Flower Crown, Tangerine Bow Tail | T1, T7 |
| Bear | Cotton Candy + Mint Cream | Pearl | Rainbow Pom Beanie, Angel Wings | T5 |
| Bunny | Lemon Chiffon + Lilac | Velvet | Grape Sun Hat, Periwinkle Stripy Tee | T5 |
| Bunny (not used) | Cantaloupe + Baby Blue | Satin | Lime Party Hat, Bubblegum Pearl Beads | too orange for the pastel rule |

## What changed from the v3 layouts

- **T1.** The deck's screen is a real round on the default plate (it was drawn). The Stat Egg and the dye jars are
  gone: the two eggs at the pals' feet are the Snack Egg and the Outfit Egg. The Bear wears the Pom Beanie, as on the icon.
- **T2.** The blue Aero deck in a real Hard round at chain ×5 replaces the old dark HUD. v3's drawn "×4" burst is
  now "×5!", matching the screen; the "5 sizes" chip is gone.
- **T3.** The price chips are gone. The right-hand column is all six eggs by name. Snack cups and jars left the
  spray; outfit pieces joined it.
- **T4.** The drawn stat list is replaced by the live panel as a sticker card.
- **T5.** Prices became item names. A chip says where outfits come from.
- **T6.** The flat park drawing is replaced by a real capture of the park as a postcard, with the pals in front.
- **T7.** Real decks, no prices; plate names under each deck; the chip says plates come from the Deck Egg.
- **All.** The sky-blue floor and bubbles gave way to each frame's own ground with rays and sparkles. Pals,
  props and decks are white-edged stickers. Chips sit 72 px in from the left edge or the corner.

## Round 2 (Opus review, same day)

1. T2's deck is a new Lime Gel capture at chain ×5, so the headline is true and the deck still matches its
   lime ground. The Grape Soda ×5 frame stays on T7's middle deck (moving a purple deck onto the lime ground would
   have broken the one-plate-per-palette rule, and T7 then needed no replacement). The burst reads "×5!".
2. T4 is butter to apricot and T6 is cream to rose.
3. The v3 blue Aero lettering stays.

## Name badge

None of the seven carries the ads' badge (the icon plus "Hatch a Handheld Pal"). On the game's own page the icon and
the name sit right beside the carousel, so the badge would repeat them and take a sixth of the frame from the
picture. T2 to T7 keep v3's small name mark, top right, in the same lettering, so a frame is still signed if it is
reused as a Home tile or screenshotted. T1 needs neither: its headline is the name.

## Proposed carousel order

| # | Frame | Why here |
|---|---|---|
| 1 | `ad-A-hatch-handheld` | The handheld and the hatch: the name's promise. |
| 2 | `ad-D-dress-up` | The second reason to play. |
| 3 | `ad-S-stars-new-items` | How Stars turn into items. |
| 4 | `T2-merge` | The game on the deck, close up. |
| 5 | `T3-hatch-eggs` | What the Stars buy: six eggs. |
| 6 | `T5-dress-up` | What comes out of the Outfit Egg. |
| 7 | `T7-decks` | What comes out of the Deck Egg. |
| 8 | `T4-level-up` | The long game. |
| 9 | `T6-play` | The garden and friends. |
| 10 | `T1-hatch-a-handheld-pal` | Says what ad A says, so it goes last, or sits out as the spare Home tile. |

If ten is too many, drop T1 first (it overlaps ad A), then T5 (it overlaps ad D).

## Weak spots

1. **T2 now shows chain ×5 but only 8 balls in view**, not the 10+ the shot list asked for. Rounds have 24 balls
   and a long chain clears the board, so a full board and a long chain did not happen together. The fuller
   ×1 frame (11 balls) is still in `raw/`.
2. **T2 and T7 show Hard rounds**, and T2's "BALLS LEFT 3" pill is red. Honest, but not the calm first round.
3. **T4's panel is enlarged about 1.2 times from a 1920-wide capture**, so its small text is soft at full size.
   Its portrait is the plain white Bunny while the sticker beside it is a dressed pastel Bunny.
4. **T6's pals are stickers on a park photo**, not a real play date. See "Could not capture".
5. **The set leans warm after round 2.** T4 (butter to apricot) and T6 (cream to rose) no longer clash with T1
   and T2, but with ad A, T3 and T5 there are now five warm grounds. Each pair differs in its top colour; T4 and
   ad A are the closest (same two hues, upside down). In the proposed order they are seven slots apart.
6. ~~Three of the six eggs share one shell.~~ Fixed 2 December: the Outfit, Customization, Names and Deck Eggs
   have their own shells in the game, and T3 and T1 were rebuilt from `raw/eggs-six-v2-*.jpg`. The frames from
   before are kept as `*-old-2026-12-01.png`.
7. **T5 repeats ad D's idea.** Different pals and ground, same pitch.
8. **Sticker shadows fill the gaps between a Bunny's ears** with ink in a few places. Visible only at full size.
9. **Lettering.** The seven use v3's blue Aero lettering; the ads use white and lemon with an ink outline. Side by
   side in the carousel they read as two families that share stickers and grounds.
10. The Angel Wings read faintly: they are translucent and were cut from a black backdrop.

## Could not capture

- **A real play date** (two players' pets together in the park). One Studio client, one player. The park plate is
  real; the pals are composited.
- **A merge mid-pop.** The Studio freeze hook stops the round a moment after the merge, so no frame shows the pop.
- **The egg machine mid-crank** (N2's second frame) and **the current Customization pots.** Not shot, so T1 and
  T3 show no jars or pots at all.
- **Typical odds rows.** After `/unlockall` the Hatch eggs panel marks every pick "Yours", so the panel itself is
  not used; only its egg previews are.

## Captures (Studio Play on the BETA place 107705084891479; nothing saved or published)

| File in `raw/` | What |
|---|---|
| `deck-cloudglass-smileys-canopy.jpg` | Medium round, score 300, chain ×4. |
| `deck-limegel-planets-moonpond-chain5.jpg` (+ `-chain4`) | Round 2, used in T2: Hard round, score 560, chain ×5. The ×4 frame is the spare. |
| `deck-limegel-planets-moonpond.jpg` (+ `-alt`) | Round 1 (unused now): score 560, 11 balls, chain ×1. The alt has the "Stack too high" warning. |
| `deck-grapesoda-bubblegum-lantern.jpg` (+ `-alt`) | Hard round, score 930, chain ×5. |
| `deck-tidepool-bubbles-creek.jpg` (+ `-alt`), `deck-prismflare-marbles-moonpond.jpg` | The other two plates. |
| `eggs-six-black.jpg`, `eggs-six-white.jpg` | The six egg previews, cloned from the Hatch eggs panel's viewport, 30 November (old shells; no longer used). |
| `eggs-six-v2-black.jpg`, `eggs-six-v2-white.jpg` | The same six previews on 2 December with the new shells, 1649 x 734. Used by `egg()`. |
| `hatch-eggs-panel-toy.jpg`, `hatch-eggs-panel-snack.jpg` | The panel itself (reference). |
| `stats-panel-bunny.jpg` | The stats panel. |
| `pets-row0..2-black.jpg` (+ `-light`) | The nine pals. Alpha is a flood fill from the black frame; the light frames bloomed and are unused. |
| `park-eye-level.jpg`, `park-wide-a.jpg`, `park-wide-b.jpg`, `garden-machine-wide.jpg` | The park and garden by day, no GUI, no avatar. |
| `reveal-bear-first.jpg`, `reveal-bunny-rare.jpg` | The two hatch reveal cards (unused; good for a later "hatch a rare"). |

Method, where it differs from v4's README:
- Drops go through `PlayerGui.EggDropClientSim` with an aim of 0 to 1. Easy rounds deal mostly the smallest ball, so
  a full board needs Hard (`BoardRequest "heat"` before the first drop).
- Plate and background were set on the client only (`DeckThemeId`, `DeckBackgroundId`, then bump
  `AppearanceRevision` so the deck repaints). Ball themes went through the game's own `ballThemeEquip` request.
- Pals were shot with the camera FOV at 20 from 10 studs, so the side ones do not turn.

### What the session left on the Studio test save

The save started fresh (Welcome round, no pets). It now has: the Bear and the Bunny hatched; `/unlockall` and
`/stars 5000` run; test stat XP granted to both pets (Bear at Heart 29 and Power 25, with a Sprout medal shown;
Bunny at total level 73); about ten deck rounds played (best score 1310, Daily quests done); difficulty left on
Medium; Smileys, Cloud Glass and Canopy equipped again. (Studio Play did not keep that save: the round 2
session started fresh again, so it hatched the Bear and Bunny, ran `/unlockall`, played two Hard rounds and one
throwaway, and put Smileys and Medium back.) `/hour` was switched off. Studio is back in Edit with no
helpers in the tree; the place was not saved or published, and the live place was not opened.
