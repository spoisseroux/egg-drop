# Game page draft (audit item 8)

Fable, 13 December 2026. **Draft for Spencer's OK. Nothing is posted, uploaded or captured.** Ads are skipped. No new pets are promised.

## 1. What an ad clicker sees today (live v1210)

| Part | Live now | Problem |
|---|---|---|
| Icon | M2a: Bear in a beanie hatching on the deck | Fine. Keep. |
| Carousel slot 1 | Ad A, "hatch a pal on your handheld" (`store-listing/v4-live-1204/ad-A-hatch-handheld.png`) | The same image as the ad they just clicked. The page adds nothing new. |
| Slots 2 to 10 | Ad D, ad S, then v5 T1 to T7 (`store-listing/v5-thumbs/`) | Ten poster frames in one style. Every hatching Bear is a sticker on a drawn egg. No frame is a real hatch, and no frame shows the garden as you walk it. |
| Video | None | The crank and the crack are our best 5 seconds and they are sound. The page is silent. |
| Home tile | Ad A alone | Roblox wants 2 to 5 to personalise. |
| Description | v6 (`store-listing/v6-live-1210/DESCRIPTION.txt`, 895 chars) | Opens on merging, not hatching. Ends on "No trading". Reads like a feature list. |

My read: the click promised a hatch and the page shows posters. Nothing proves the hatch is real. [guess, no page-level data]

## 2. Description v7

914 characters (limit 1,000, target under 950). First line 125 (target under 160).

```
Crank the egg machine, crack it open and meet your pal! Then play the merge game on your handheld to win Stars for more eggs.

HATCH
• Crank the machine. Crack! Your first egg hatches your own plush Bear.
• New eggs to pick every day: outfits, colours, toys, deck skins and names.
• Find a rare one and the whole server hears about it.

PLAY YOUR HANDHELD
• Drop balls on your Pocket Deck and merge two of a kind.
• Win up to 3 stars a round and beat your best.
• The Daily: one board for everyone, every day. Can you top your friends?

LOOK AFTER YOUR PAL
• Pet it, name it, feed it snacks and dress it up.
• It walks beside you in a garden you share with other players.
• Set up play dates in the park and race in Garden Dash.
• A free Bonus Egg naps in the nest. Play 5 Dailies a week for another.

FAIR PLAY
• Every egg shows its odds before you hatch it.
• Optional Robux Star packs and passes only add Stars.
```

Hatching leads, then the handheld, then the pal. "No trading" is gone as a line (the rule stays). It says the first egg is a Bear, so nobody expects a roster. No posting asks.

**Opus confirms on live before posting:** snacks on the pet screen; Deck and Names Eggs in the daily picks; the server line on a rare; 5 Dailies = a free egg.

## 3. Thumbnails

**No existing file is a real hatch moment.** Closest: `store-listing/v5-thumbs/raw/reveal-bear-first.jpg` (the real "A new little wonder! BEAR" card, but it is after the crack and weak at 480 px) and `store-listing/v4-live-1204/raw/round1/deck-welcome-cracking.jpg` (the real egg on the deck, small in frame). Slot 1 needs a new capture. Ad A stays in slot 1 until then.

**New T1, "crack! meet your pal"** (ad direction v4: two-colour ground, rays, sparkles, name badge, chip 72 px in; start from `ads_v4.py`):
- Hero, about 60% of the frame: the **real burst frame**, cut out as a white-edged sticker: shell pieces flying, the Bear coming out. Not the icon's drawn egg.
- Left, smaller: a real deck capture of a normal Medium round (reuse `v5-thumbs/raw/deck-cloudglass-smileys-canopy.jpg`).
- Ground: mint to butter (no ad or v5 frame uses it). Chip: "crank · crack · meet your pal".

**Carousel order after:** new T1, video (Roblox puts it first once approved), ad A, v5 T2 merge, T3 eggs, T6 friends, T5 dress up, T4 level up, T7 decks, ad D. Drop ad S and v5 T1 (both repeat the drawn hatch).

**Home tiles (3):** new T1, v5 T2 "merge big chains", v5 T6 "play with friends". Ad A comes off so the tile differs from any later ad.

### Captures needed (primary agent, Studio, live flag set, nothing saved)

1920 x 1080 touch device, fresh save, no-pass account, pet size as live (1.00, not the beta 1.39), no `/unlockall`: show what a new player sees.

| # | What | Camera | Notes |
|---|---|---|---|
| C1 | **The first hatch burst.** From the last merge of the Welcome round to "Meet Bear". | The game's own. | Frame-step it (every 0.05 s from the first crack to the settled Bear). I pick the frame. Also once with GUIs hidden if the scene allows. |
| C2 | **The crank.** A later egg at the egg machine: hand on the crank, egg dropping, Bear beside the player. | Game camera, then a scripted low three-quarter shot, FOV 40, 10 studs, machine left, Bear right. | Day. Top bar and stat chips hidden for the scripted shot. |
| C3 | **Garden walk.** The Bear trotting beside the avatar, waterfall behind. | Behind and to the side, FOV 45, 12 studs, pet height. | For the trailer. Reshoot when pet presence (audit item 6) goes live. |

## 4. Trailer, 24 seconds, sound on

Rules (`store-listing/VIDEO-SHOTLIST.md`): real gameplay, the game's own sounds, no voice, no lyrics, sparse text. 3 uploads a month and a rejection counts. Record with OBS at 60 fps (Studio MCP capture is about 10 fps). Check the length limit in Creator Hub first.

| Time | Shot | Sound | Text |
|---|---|---|---|
| 0:00 to 0:02 | Close on the egg machine. A hand grabs the crank. No logo first. | Garden ambience, low | none |
| 0:02 to 0:05 | **The crank.** Three turns, the egg drops. | Ratchet clicks, the drop thunk. Music out. | none |
| 0:05 to 0:08 | **The crack.** Settle, two dry cracks, the creak, the crunchy pop. Hold on the shell, no cut. | The ASMR hatch at full level, nothing under it | none |
| 0:08 to 0:11 | **The pal.** Bear out, the reveal card, one drag-spin. | Reveal sting, music in | "meet your pal" |
| 0:11 to 0:16 | The Pocket Deck rises. Drop, drop, a chain ×4, Stars pay out. | Deck music, merge pops | "merge on your handheld" |
| 0:16 to 0:20 | Garden: petting close-up (hearts), then the Bear trotting beside the player past the waterfall. | Garden track | "raise it in the garden" |
| 0:20 to 0:22 | Park: two players' pals on the see-saw. | Same | none |
| 0:22 to 0:24 | Back to the machine, hand on the crank again. Cut on the first click to the icon and name. | One ratchet click, then silence | "Hatch a Handheld Pal" |

A 15 s cut is 0:00 to 0:11 plus the end card. Shots 1 to 4 are one unbroken take so the sound stays in sync. The park shot needs a second account.

## Needs your OK

1. Description v7.
2. New T1 and the carousel order, once C1 is captured and built.
3. Three Home tiles.
4. The trailer plan.

Measure: plays ÷ clicks, 10% today, 20% the target. Post the description and T1 a week apart to see which one moves it.
