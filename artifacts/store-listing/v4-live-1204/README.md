# Store listing for live v1204 (drafts)

Fable, 30 November 2026. **Nothing here is uploaded, posted or spent.** Spencer approves each piece first.
Rebuild with `python build_v4.py` (thumbnails) and `python ads_v4.py` (the three ads). Every image is our own
Studio captures and cut-outs plus code-drawn type, chips and frames. No AI imagery, no outside assets, no
repainted game footage.

**The rule for this set: the handheld leads.** The Pocket Deck is what no other pet or hatching game has, so it
is in front in every ad and in thumbnail 1, and the description's first line and every ad headline name it.

Round 2 (Spencer, same day): "I like those ads but we need ... an ad showing customization, look at the
thumbnails and reuse assets from those, I love those thumbnails". Then the set became three ads: A with the merge
game on the left, a Stars ad in place of the race, and D for dress-up. Each must work alone.

## Top recommendation

1. Post `DESCRIPTION.txt` now.
2. Make `ad-A-hatch-handheld.png` carousel slot 1 and the Home tile. It now shows the real deck mid-merge beside
   the hatching Bear, so it beats the first T1 (whose deck screen was drawn). `T1-...png` stays as the alternate.
3. Take down old T2, T3, T5 and T7 (they show things live no longer has, see below). Run a short carousel
   until the Studio captures in the shot list are done.
4. Ad test: **A against D**, $5 a day split evenly, 7 days. Decide on plays ÷ impressions. S runs in week two.

## Files

| File | What it is |
|---|---|
| `DESCRIPTION.txt` | The description. 889 characters, first line 148. |
| `AD-LINES.txt` | The three ad headlines. |
| `ad-A-hatch-handheld.png` | Ad A: hatch a pal on your handheld. |
| `ad-S-stars-new-items.png` | Ad S: use Stars to get new items! |
| `ad-D-dress-up.png` | Ad D: dress up your handheld pal. |
| `ads-at-size.png` | The three ads at 728, 480, 256 and 150 px wide. |
| `T1-hatch-a-pal-on-your-handheld.png` | Round 1's thumbnail 1 (the icon at 16:9, drawn deck screen). Alternate now. |
| `T3-daily-eggs-DRAFT.png` | "new eggs every day". Real Hatch eggs panel (phone capture). |
| `T4-rare-hatch-DRAFT.png` | "hatch a rare". Real Rare reveal card (Dragonfruit, 6%). |
| `T6-garden-dash-DRAFT.png` | "race in Garden Dash". Real line-up at the countdown. A thumbnail only; there is no race ad. |
| `thumbs-at-size.png` | The four thumbnails at 728, 480 and 256 px wide. |
| `*-480.png` | Each frame at 480 x 270 for the small-size check. |
| `raw/` | The new Studio captures (see "New captures"). |
| `build_v4.py`, `ads_v4.py` | The builders. |

## 1. Description

Why it reads this way: the old text opened on the first minute of the old onboarding and listed stats, snacks
and dyes. This build's draw is the handheld plus daily eggs, so the first line says "handheld" in five words and
names the Pocket Deck, Stars and eggs before the fold. The four blocks follow where a player goes: the deck, the
egg machine, the garden, then the fair-play lines (kept from v3 because they are still true and they answer a
parent's first question). Rare shout-outs are described as something the server sees in game; nothing asks
players to post or share anywhere else. It is 61 characters under the limit so the translated versions fit.

To confirm before posting (Opus): the Bunny is still earnable on live (free at the stamp count, or for Stars);
passes still only add Stars; no trading.

## 2. Ads

Format follows `../ad-v1`: 1920 x 1080 PNG, 16:9, each checked at 480 x 270. I did not find Ads Manager's
current tile sizes in the repo; look at the preview on a phone before any spend.

| | File | Headline | Picture | The one hook |
|---|---|---|---|---|
| A | `ad-A-hatch-handheld.png` | hatch a pal on your handheld | Left: the real Pocket Deck in the Welcome round, balls merged, "It's cracking!", the egg two thirds cracked. Right: the Bear in his Pom Beanie bursting out of the egg (the icon's hero) on the orange burst. Chip: "merge balls · crack the egg". | Play the merge game on your handheld, hatch a pal. |
| S | `ad-S-stars-new-items.png` | use Stars to get new items! | The same real deck, Stars flying from it to an open Customization Egg that spills toys and colour jars; a Dragonfruit Glossy Bear in a Gold Pom Beanie and Midnight Round Specs in the middle. Chip: "win Stars on your handheld". | Stars become new items. |
| D | `ad-D-dress-up.png` | dress up your handheld pal | The real deck, and six pals in front of it: the white Bear in the Pom Beanie, Dragonfruit Glossy, a Sky Blue Pearl Bunny in a Party Hat, Lime Fizz Frosted in a Star Hoodie, Grape Soda Glitter with a Star charm, Treasure Gold Metallic in a Flower Crown. Four colour jars. Chip: "colours · finishes · hats · charms". | Dress up your pal. |

All three carry the same badge bottom left: the live icon and "Hatch a Handheld Pal".

### Each ad on its own (checked at 480 x 270)

Roblox shows one image per impression, so nothing may lean on another ad.

| Check at 480 x 270 | A | S | D |
|---|---|---|---|
| Handheld and its merge game visible at a glance | Yes. The deck fills the left half; three balls and the egg panel read. | Yes. Deck on the left, balls visible; smaller than in A. | Yes. Deck on the left, balls visible left of the first pal. |
| One clear hook | Yes: hatch a pal. | Yes: Stars → new items. | Yes: dress up. |
| Game name readable | Yes: badge, and the headline nearly spells it. | Yes: badge. | Yes: badge, and "handheld pal" in the headline. |
| The pal front and centre | Yes: the Bear is the biggest thing, right of centre. | Yes: the pink Bear stands in the middle, in front. | Yes: the white Bear and the pink Bear in front, four more behind. |
| Weak spot | The deck's own text ("It's cracking!") is too small to read; the chip says it instead. | Busiest of the three. At 256 px the items turn to confetti; Stars, egg, Bear and deck still read. | The deck's right third is behind the pals; "POCKET DECK", the D-pad and the balls stay clear. |

At 150 px wide only shapes survive in all three (deck, pal, headline block); the name is not readable there.

### Which two to test first: A against D

- **Why.** $5 a day feeds two creatives at most. A is the name's promise and the first minute of play. D is the
  other reason people pick a pet game: making the pal theirs. They pull on different motives, so the result says
  something about who the game is for. S explains the economy, which matters more to someone already curious than
  to a cold viewer, so it runs in week two against the winner.
- **Setup.** One campaign, two creatives, $2.50 a day each, 7 days, same audience and placements. Start no
  sooner than a day after the publish has been stable, on Spencer's explicit go.
- **Deciding metric: play rate = plays ÷ impressions.** It counts both the click and the person carrying on into
  the game. Click-through (clicks ÷ impressions) is the tie-breaker and the diagnosis: high click-through with a
  low play rate means the ad promised something the page did not.
- **Baseline** (v3 review): play rate about 0.2%, click-through 0.8 to 1.3%.
- **Rule.** A creative wins if its play rate is at least 1.3 times the other's and it has at least 15 plays. If
  neither clears that, call it a tie and keep A, because A matches the icon. $35 buys a small sample, so treat a
  win as a lean, not a proof.
- **Watch D for one thing.** Dress-up comes after the first hatch. If D wins on play rate, check its cohort's
  first-session funnel and D1 before giving it the budget.
- **After.** The winner's picture becomes thumbnail 1 and the Home tile.

### New captures (Studio Play on the BETA place, client only, nothing saved or published)

- `raw/pets-row0-*.jpg`, `raw/pets-row1-*.jpg`: six pets built with the game's own `GardenPetVisual`
  (`PetCatalog.byId.pip` and `.blip`), dressed through `ColourCatalog.dress{mainColour, secondaryColour, paintMat}`
  and `appearance.wearables` (slot → item id, e.g. `Hat="beanie_gold"`, `Eyewear="specs_midnight"`), "cheer"
  face, frozen, then shot over a black and a grey Neon backdrop. Alpha comes from the pair, as in ad-v1 and v2.
- `raw/deck-welcome-cracking.jpg`: the live Pocket Deck in the Welcome round on a fresh save, three drops through
  the Studio test hook, frozen after the third.
- `raw/pets-at-dash-start-unused.jpg`: four of the pets on the Garden Dash start, from before the race ad was
  dropped. Kept for a later Dash thumbnail.
- Studio was left in Edit with no test folders; the live place window was not touched.

### What is stylised or borrowed (so you can judge the honesty)

- **The deck in all three ads is a real frame of the live deck.** It is the Welcome round, so it shows the egg
  panel and "It's cracking!" rather than the goals and chain panels of a normal round. Capture N1 below adds
  a normal-round frame with a ×3 chain and the goals.
- The pals are real renders of real items. Their colour is warmed a little in the build because the capture
  spot's sky fill is cold; the white Bear most. Metallic is drawn by the game from sky reflections, so on a plain
  backdrop it reads as dark gold rather than chrome.
- The Bear hatching in ad A is the icon's hero: Studio cut-outs of the Bear, the Pom Beanie and the Toy Egg.
- Stars, the open egg, toys and colour jars are the v2 thumbnail layers (Studio captures from November). The
  jar shapes are the older dye jars; check they still match the Customization Egg's jars.
- Stars flying from the deck to the egg, sparkles, bursts, headlines, chips and sticker edges are drawn.

## 3. Thumbnails

### What happens to v3's T1 to T7

| v3 frame | Verdict | Why |
|---|---|---|
| T1 hatch-a-handheld-pal | Replace | Bare Bear and the old icon; shows a Stat Egg and dye jars. |
| T2 merge big chains | **Take down** | The deck's screen is the old HUD (dark panels, "EGGS LEFT"). Live has the blue Aero deck. |
| T3 hatch surprise eggs | **Take down** | Prints "Stat Egg ★15"; that egg is the Snack Egg now, and there are five daily eggs. |
| T4 level up your pal | Keep for now | Stats still exist. Check the panel still looks like this; recapture when convenient. |
| T5 dress up your pal | **Take down** | Prints Star prices on hats ("Flower Crown ★250"). Outfits hatch from the Outfit Egg now. `ad-D-dress-up.png` replaces it. |
| T6 play with friends | Keep for now | Park, names and play are live. The backdrop is the old park drawing, so replace after N5. |
| T7 customize your deck | **Take down** | Old HUD again, and plate prices ("Cloud Glass ★40"). Plates come from the Deck Egg now. |

### Experience Detail carousel (order)

| # | Frame | Headline | Status |
|---|---|---|---|
| 1 | `ad-A-hatch-handheld` | hatch a pal on your handheld | **Built, ready** |
| 2 | `ad-D-dress-up` | dress up your handheld pal | **Built, ready** |
| 3 | `ad-S-stars-new-items` | use Stars to get new items! | **Built, ready** |
| 4 | `T3-daily-eggs-DRAFT` | new eggs every day | Built from a phone capture; N2 replaces it |
| 5 | `T4-rare-hatch-DRAFT` | hatch a rare | Built from a phone capture; N3 adds the shout-out line |
| 6 | `T6-garden-dash-DRAFT` | race in Garden Dash | Built from a phone capture; N6 replaces it |
| 7 | T-merge (new) | merge on your Pocket Deck | **Needs capture N1** |
| 8 | T-garden (new) | pet, play, explore | **Needs capture N5** (old T6 holds the slot until then) |
| 9 | T-decks (new) | restyle your handheld | **Needs capture N7** |
| 10 | T-daily (new) | a free egg every day | **Needs capture N8** |

The three ads double as the first three thumbnails: they were built to stand alone, which is what a carousel
tile has to do too. If the name badge looks redundant on the game's own page, `ads_v4.py` can drop it for the
carousel copies.

### Home Page set

- **Now:** one active tile, `ad-A-hatch-handheld.png`, personalization off. The v3 review found Home impressions
  at 0, so there is nothing to personalize against yet.
- **Once Home impressions pass about 1,000 a week:** add `ad-D-dress-up.png` and `ad-S-stars-new-items.png` and
  turn personalization on. All three have the deck and the badge, so the tile stays recognisable.

### Captures still needed (Studio, beta place, nothing saved or published)

GUIs hidden unless the shot is of a GUI. No Roblox top-bar, no avatar in frame unless listed. 1920 x 1080 or larger.

| Shot | For | What |
|---|---|---|
| N1 | T-merge, and a second deck frame for the ads | The Pocket Deck in a normal round, a merge popping with the chain counter at ×3 or more, goals showing, 10+ balls on the board. |
| N2 | T3 | Hatch eggs with the Outfit Egg selected and today's picks and odds showing. A second frame of the egg machine mid-crank with the egg emerging. |
| N3 | T4 | The 2D hatch at its brightest beat, then the turning 3D reveal of a Rare or Epic. Separately, the chat line "✨ ... hatched an EPIC ...!" on a test account. |
| N5 | T-garden | The garden by day, Bear at eye height being petted (hearts up), another pet and the egg machine behind. One wide plate of the park with two pets on a play date. |
| N6 | T6 | Garden Dash mid-race from the front, dressed pets in the air over a jump. `raw/pets-at-dash-start-unused.jpg` shows the set-up works. |
| N7 | T-decks | Three decks fanned: the default plate and two Deck Egg plates, each with a different ball theme on screen. |
| N8 | T-daily | The Bonus Egg asleep in the nest, plus the stamp card with a few stamps filled. |
| N9 | Ad D, later | The Metallic Bear in the garden by day, where its mirror finish shows. |

(N4, the dress-up line-up, is done: it is the six pals in `raw/`.)

## What Spencer needs to approve

1. `DESCRIPTION.txt` as written (889 characters), to post in Basic Settings.
2. The three ads, A, S and D, and their headlines in `AD-LINES.txt`.
3. `ad-A-hatch-handheld.png` as carousel slot 1 and the Home Page tile (or the first `T1-...png` if he prefers it).
4. Taking down old T2, T3, T5 and T7, and whether old T4 and T6 stay for now.
5. Whether D and S also go in the carousel as slots 2 and 3, and whether the three DRAFT frames go up now.
6. The test pairing A against D and the $5 a day, 7 day spend. Spend needs its own explicit go.
7. The remaining capture list (N1 to N9): who shoots, and when.

Record in PLAY-BUILD after posting: "listing audited: description, thumbnails and Home tile replaced; icon
already M2a; ads drafted, not running".
