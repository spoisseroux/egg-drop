# Clip Studio: creative scope

Fable, 1 December 2026. The creative half of the clip tool scope: what the clips are, so the tool is built around real shots. Opus owns the engineering half. **Nothing here is built, recorded or posted.** Posting, account names and any trending sound are Spencer's calls at post time.

Sources read: `artifacts/store-listing/VIDEO-SHOTLIST.md`, `LISTING.md`, `v4-live-1204/README.md`, `v5-thumbs/README.md`, `CUTE-DESIGN-RULES.md`, `PET-STYLE-GUIDE.md`, `CHAO-GARDEN-DIRECTION.md`, and the v4 ads and v5 thumbnails.

**The one idea:** the handheld leads, the pal is why you care. Every clip shows either the deck doing something satisfying or the pal being cute, and the best ones cut from one to the other (win on the deck, the pal gets the thing).

## 1. Format rules I am designing to

These are working assumptions, not measurements. Check each platform's current preview before the first post. No performance numbers are claimed anywhere in this file.

| Rule | Working value | Why it matters to the tool |
|---|---|---|
| Canvas | 9:16, 1080 x 1920, 60 fps capture (export 30 or 60) | The tool frames in 9:16 natively. Cropping a 16:9 capture throws away two-thirds of the pixels. |
| Length | Most clips 6 to 12 s. Satisfiers and ASMR up to 20 s. One "full round" format up to 30 s. | Short takes; the tool should mark in and out points, not record minutes. |
| Hook | The subject is on screen and already moving at frame 1. No logo, no fade-in, no title card first. | Recording must be able to start mid-action (pre-roll buffer). |
| Caption safe zone | Text and faces stay inside a centre box: clear of the **top 12%**, the **bottom 20%** and the **right 15%** (the platforms' own buttons, captions and profile bars sit there). Left margin 6%. | The tool shows this box as an overlay while framing. |
| Payoff zone | The payoff beat lands in the middle 60% of the height. | Camera presets aim there by default. |
| Loop | The last frame matches or flows into the first (same camera, same pose, or a cut on motion). | The tool can return the camera and pet to the start pose at the end of a take. |
| Sound | Works muted (caption carries the idea) and pays off with sound on (pop, crunch, chime). | Clean game audio recorded separately from any music. |
| One idea per clip | One subject, one beat, one caption line. | Shot presets, not free-form sessions. |

## 2. Series

Six recurring series and one occasional. Each has a fixed look so a viewer recognises it in the feed. Cadence assumes about five posts a week from one or two capture sessions; scale down freely.

| # | Series | Premise | Hook pattern (first second) | Length | Caption template | Sound | Cadence |
|---|---|---|---|---|---|---|---|
| S1 | **Chain of the day** | One merge chain on the Pocket Deck, start to settle. A new plate and ball theme each time. | A ball already falling toward a loaded board. | 6 to 12 s | "chain ×N" (counter ticks with the deck) / "wait for the last one" | Game SFX only: drops, pops, chain rise, star chime. No music. | 2 a week |
| S2 | **Hatch ASMR** | The egg machine: crank, emerge, crack, reveal. Close and tactile. | A paw or cursor already on the crank, mid-turn. | 10 to 20 s | "sound on" / "what's in the Outfit Egg?" | Game SFX only, slightly hot. No music, ever. | 2 a week |
| S3 | **Meet the pals** | One pal, one look, one behaviour. A name and a two-colour recipe. | The pal's face filling the frame, blinking or turning to camera. | 6 to 10 s | "this is Biscuit" / "Lilac + Mint Cream, Glossy" | Soft music bed under the pal's own sounds. | 1 to 2 a week |
| S4 | **Fit check** | Dress-up: before and after, or a quick run of outfits on one pal. | The bare white pal, then a hard cut on the beat. | 6 to 12 s | "before / after" / "one egg later" / "pick one: 1, 2 or 3" | Music bed, with the equip pop on each cut. | 1 a week |
| S5 | **Garden diary** | Ambience. One calm thing happening in the garden: fireflies, the waterfall, a pal asleep. | Movement in the first frame (a leaf gust, a koi, a bird hop). | 10 to 20 s, loops | "7 pm in the garden" / "nothing happens in this video" | Garden ambience only (water, birds, wind, chimes). No music. | 1 a week |
| S6 | **Deck drawer** | The handheld as an object: plates, ball themes, backgrounds. One deck, many skins. | A deck already rotating, or the skin swapping on the first beat. | 6 to 10 s | "which deck are you?" / "plate: Grape Soda · balls: Bubblegum" | Music bed, with a click on each swap. | 1 a week |
| S7 | **Oops** (occasional) | Real small fails and physics comedy: a ball that rolls the wrong way, a pal overshooting the slide, losing by one ball. | The mistake starts immediately. | 5 to 9 s | "so close" / "he meant to do that" | Game SFX only. A beat of silence after the fail. | When one happens |

Series rules:
- Each series keeps one colour ground for its caption chip (S1 lime, S2 butter, S3 pink, S4 tangerine, S5 no chip, S6 grape, S7 sky), taken from the v5 thumbnail grounds.
- S1 and S2 are the sound-on series and never get music. S5 never gets music either.
- A series title never appears as an opening card. If it shows at all, it is a small chip top left inside the safe box.
- Captions describe what is on screen. No claims, no "best", no "free".

## 3. Camera vocabulary

Ten moves. Every shot in the catalogue names one. The tool should offer these as presets with a subject picker, so the operator never keys a camera by hand.

| Code | Move | Description | Default lens and speed |
|---|---|---|---|
| **LOCK** | Locked deck | Deck upright, screen filling the width, camera dead still. The deck's own shake is the only motion. | FOV 30, no move |
| **TILT** | Deck parallax | Deck as an object: a slow 8 to 12 degree yaw or pitch drift so the shell and glass catch light. | FOV 30, 3 degrees a second |
| **PUSH** | Close-up push-in | Starts on head and shoulders, eases in to the face. | FOV 30 to 35, 6 to 8 studs in to 4, over the take |
| **ORBIT** | Low orbit | Camera at the pal's eye height, circling 30 to 60 degrees. | FOV 35, 10 to 15 degrees a second |
| **FOLLOW** | Dolly-follow | Behind or beside a walking pal at its height, matching speed, slight lag. | FOV 45, 6 studs back |
| **TOP** | Top-down | Straight down or 70 degrees down. For crowds, park layouts, toys on the lawn. | FOV 40, static or slow rise |
| **RACK** | Fake rack focus | Depth of field shifts from a near subject to a far one (or back) on the beat. | Focus pull over 0.5 s |
| **WHIP** | Whip | A fast pan that lands on the subject. Used once per clip at most, as a cut between deck and garden. | 0.2 s, motion blur added in the edit if at all |
| **CRANE** | Rise reveal | Starts low behind the pal, rises to show the garden. | FOV 50, 4 to 6 s |
| **STILL** | Tripod wide | Locked wide for ambience and loops. | FOV 45 to 55, no move |

Movement rules: every move eases in and out; nothing linear, nothing hand-shaky. One move per clip (WHIP counts as the cut, not the move). The camera never clips through the avatar, a pet or foliage.

## 4. The look

### Time of day

Uses the existing garden hour (`/hour at`). The tool should offer these as named presets.

| Preset | Garden hour | Use for | Notes |
|---|---|---|---|
| **Day** | about 900 to 1000 | S3, S4, S6 garden cutaways, S7 | The cleanest colour for pastel pals; the ads' pal captures used 900. Default. |
| **Golden** | about 2600 | S3 hero shots, S5, end cards | Warm rim on white pals. Watch white pals blowing out. |
| **Dusk** | about 2900 | S5, S2 at the machine | Lamps on, moon lit on the nest. |
| **Night** | about 3000 to 3200 | S5 only (fireflies, lanterns, shooting star) | Pals must stay readable; if the face goes dark, it is not a pal shot. |
| **Dawn** | about 120 | S5, sparingly | Pink haze. Pretty, low contrast; never for a deck shot. |

### Depth of field, bloom, grade

| Setting | Rule |
|---|---|
| Depth of field | Allowed on pal close-ups and RACK shots: the pal sharp, the garden soft. Never on the deck screen (the board must be pin sharp). In-focus radius wide enough that both ears and the charm stay sharp. |
| Bloom | The game's own level. Up to a small lift for night shots only. Catchlights must stay the brightest thing on the face. |
| Grade | In the edit only: a small contrast and warmth lift, the same on every clip in a series. No hue shifts that change a pal's colour: a Lilac pal must read as Lilac, because viewers will try to get that colour. |
| Slow motion | Allowed (0.25x to 0.5x) on a merge pop, a crack, a landing. It slows what happened; it does not change it. |
| Backdrop studio | S3, S4 and S6 may shoot a pal or deck over a gradient-and-rays ground in the v4 ad style. That reads as a studio shot, not as gameplay, and is captioned as a look, never as a place in the game. |

**Honesty line.** Roblox's store video rules ("visuals players actually see", no outside overlays) apply to store uploads, not to social clips. Social allows more: captions, a backdrop studio, slow motion, speed ramps, music. What it does not change: every pal, item, colour, deck, ball, effect and outcome on screen is the real game, rendered by the game. No fake gameplay, no UI that does not exist, no composited outcome.

### Framing a pal's face in 9:16

- The head is wider than tall and the eyes sit low (38 to 46% up the head). So a pal fills a vertical frame best from the chest up, with the **eye line at about 45% of the frame height** and the crown below the top 12%.
- Close-up: head width 60 to 70% of the frame width. Hero: 45 to 55%. Wide: the whole pal no smaller than 25% of the frame height, or it is a garden shot, not a pal shot.
- Camera at the pal's eye height or up to 5 degrees below. Never looking down on a pal from avatar height: it makes the forehead huge and hides the mouth.
- Turn the pal 15 to 30 degrees off the lens. Dead-on is for the "look at camera" beat only.
- Hats and charms need headroom: check the tallest item (Party Hat, charm) before locking the frame.
- The avatar is out of frame by default. If a hand or the avatar appears, it is on purpose (petting, carrying, racing).

### HUD rules

| Shot kind | HUD |
|---|---|
| Deck shots (S1, S6) | Everything off except the deck itself and its screen. No top bar, no quest pills, no chat, no Roblox buttons. |
| Machine and hatch (S2) | Off for the crank and emerge. The reveal card stays on (it is the payoff and shows the real item name and rarity). |
| Odds or panel shots | The panel as the game draws it, full and unedited, including odds. |
| Pal and garden (S3, S4, S5) | All off, including nameplates, prompts and the play-date chip, unless the name tag is the point. |
| S7 | Whatever was on when it happened. |

Never on screen in any clip: Studio UI, dev console, test toasts, `/command` text in chat, pass rows, another player's name without their say-so.

## 5. Shot catalogue

40 clips. "Fixture" is the game state the tool must be able to set up. Default save for all: a non-pass account state, Bear and Bunny owned, so results show what most players earn. Durations are the finished clip.

Fixture shorthand: **U** = everything unlocked (test unlock, beta or Studio only). **F** = fresh save. **Day / Golden / Dusk / Night / Dawn** = time presets above.

### S1 Chain of the day

| # | Subject | Move | Framing | Len | Payoff beat | Fixture | Audio |
|---|---|---|---|---|---|---|---|
| 1 | A ×3 chain on a Medium round | LOCK | Deck upright, screen full width, board centred | 7 s | The third pop and the deck shake | Medium round in progress, board loaded for a chain; Cloud Glass, Smileys, Canopy | SFX only |
| 2 | A ×5 chain with the meter filling | LOCK | Same; chain counter inside the safe box | 10 s | Meter fills, "×5" lands | Hard round; Lime Gel, Planets, Moonpond | SFX only |
| 3 | The same ×5 in slow motion | LOCK | Punch in 1.5x on the merge point | 12 s | The pop frame at 0.25x, then real time | Replay of clip 2's round | SFX, pitched with the slow-down |
| 4 | Tidy win and the 3D Star | LOCK then TILT | Board, then the Star filling the centre | 9 s | Star spins, payout counts up | Last two balls of a round that ends tidy; Honey, Gumdrops | SFX only: star chime is the ending |
| 5 | One ball clears the board | LOCK | Full board, nearly at the line | 8 s | The single drop that chains everything | A full board near "Stack too high"; Grape Soda, Bubblegum, Lantern | SFX only |
| 6 | The biggest ball being made | LOCK | Punch in on the two largest balls | 7 s | The top-tier merge | Two top-tier-minus-one balls side by side; Aqua Pop, Kittens, Creek | SFX only |
| 7 | A full round at 4x speed | LOCK | Deck upright | 20 to 30 s | Speed drops to 1x for the last chain and the Star | A complete recorded round; Sorbet Sky, Gems | SFX, sped with the picture; last 5 s real time |
| 8 | Round items: Bomb or Magnet | LOCK | Board | 7 s | The item fires and the board rearranges | Round with a Bomb or Magnet in hand; Tidepool, Bubbles | SFX only |
| 9 | Same chain, three ball themes | LOCK | Three stacked cuts | 9 s | Each theme's pop on the beat | One recorded round replayed with Marbles, Kittens, Gems | SFX only |

### S2 Hatch ASMR

| # | Subject | Move | Framing | Len | Payoff beat | Fixture | Audio |
|---|---|---|---|---|---|---|---|
| 10 | The crank, close | PUSH | Crank handle fills the lower-middle | 8 s | The last click and the chute thunk | At the machine with Stars for one egg; Dusk | SFX only, hot |
| 11 | Egg emerges and cracks (Outfit Egg) | PUSH | Egg centred, 50% of width | 12 s | The crunch and the shell splitting | Outfit Egg queued; a common outcome; Day | SFX only |
| 12 | Full hatch: crank, emerge, crack, reveal | STILL then PUSH | Machine wide, then the egg, then the card | 18 s | The reveal card landing | Toy Egg; the outcome a common toy (Wobble Top) | SFX only |
| 13 | The crack at 0.25x | PUSH | Tight on the shell | 10 s | Shell pieces flying, then real-time reveal | Replay of clip 11 | SFX only |
| 14 | Six eggs, six crunches | STILL | Egg centred, same frame each time | 15 s | Six cuts on six cracks | One of each egg type queued (Toy, Outfit, Customization, Names, Deck, Snack) | SFX only |
| 15 | A Rare reveal | PUSH | Egg, then the Rare card | 14 s | The rarity sting and the card | A **real** Rare pull, or a staged one never captioned as luck (see section 9) | SFX only |
| 16 | The Bonus Egg waking in the nest | PUSH | Nest centred, moon in the top third | 12 s | The quilt slips, the moon glows | Daily Bonus Egg ready; Dusk | Ambience and SFX |
| 17 | First hatch: the Bear arrives | STILL then PUSH | Reveal stage | 12 s | The Bear's first blink at camera | F, at the first-session hatch | SFX only |

### S3 Meet the pals

| # | Subject | Move | Framing | Len | Payoff beat | Fixture | Audio |
|---|---|---|---|---|---|---|---|
| 18 | The Bear, undyed, looks at you | PUSH | Close-up, eye line 45% | 7 s | Head tilt and a double blink | Bear, white and grey, no items; Day | Bed and pal sounds |
| 19 | The Bunny's ears catching up | ORBIT | Hero framing, headroom for ears | 8 s | Ears lag and overshoot on a head turn | Bunny, Cotton Candy + Lemon Chiffon, Pearl; Day | Bed |
| 20 | Being petted | PUSH | Close-up; hand enters from lower left | 8 s | Eyes close, hearts rise | Any dressed pal; petting triggered; Golden | Pet SFX over a quiet bed |
| 21 | A pal eats a Dewdrop | RACK | Dewdrop near, pal far, focus pulls | 10 s | Three nibbles, a hop, a heart | A Dewdrop landed near the pal; Day | Ambience and SFX |
| 22 | A pal with its toy | ORBIT | Whole pal and toy | 9 s | Sparkler lights, or the Wobble Top gets shoved | Toy given (Sparkler at Dusk; Wobble Top by Day) | SFX and bed |
| 23 | Falling asleep | STILL | Pal on the mat, lower-middle | 12 s, loops | The yawn, then breathing | Pal sleepy at the nest; Dusk | Ambience only |
| 24 | A trick at a new level | ORBIT | Whole pal | 8 s | "Happy hop" and the level-up toast | Stat one XP short of a level; toast HUD on | SFX and bed |
| 25 | The Metallic pal in daylight | ORBIT | Hero | 8 s | The sky sliding across the chrome | Bear, Metallic finish; Day, open sky | Bed |

### S4 Fit check

| # | Subject | Move | Framing | Len | Payoff beat | Fixture | Audio |
|---|---|---|---|---|---|---|---|
| 26 | Before and after | STILL | Hero, identical frame both sides | 7 s | Hard cut from white Bear to full look | U; one pal, pose frozen, look swapped | Bed; pop on the cut |
| 27 | Five hats, one Bear | STILL | Close-up with hat headroom | 8 s | A hat per beat (Pom Beanie, Party Hat, Sun Hat, Flower Crown, Round Specs) | U; pose frozen, item swap on cue | Bed; pop per swap |
| 28 | Seven finishes | ORBIT | Hero | 10 s | Standard, Glossy, Pearl, Satin, Frosted, Velvet, Glitter in one continuous orbit | U; finish swap on cue without resetting the orbit | Bed |
| 29 | Two-colour recipe | STILL | Hero; recipe chip in the safe box | 8 s | Main colour lands, then the second on tummy, ears and paws | U; colours applied in two steps | Bed; pop per step |
| 30 | From egg to outfit | WHIP | Reveal card, whip, the pal wearing it | 9 s | The pal already wearing the item | Outfit Egg hatch with a known common outcome; pal in the garden | SFX then bed |
| 31 | Six pals line up | TOP then STILL | Row of six, eye height | 9 s | All six look at camera together | U; six dressed pals spawned and posed (the ad D line-up) | Bed |
| 32 | Pick one: 1, 2 or 3 | STILL | Three pals, numbered chips | 7 s | A wave or hop from each in turn | U; three looks side by side | Bed |

### S5 Garden diary

| # | Subject | Move | Framing | Len | Payoff beat | Fixture | Audio |
|---|---|---|---|---|---|---|---|
| 33 | Fireflies by the water | STILL | Water in the lower half, trees above | 15 s, loops | A shooting star, if it comes | Night; garden life on | Ambience only |
| 34 | The big breath | STILL | Lawn and trees; pal small, lower third | 14 s | The gust: leaves pour, chimes swing, the pal looks up | Day; the gust triggered on cue | Ambience only |
| 35 | Koi in the falls pool | TOP | Pool fills the frame | 12 s, loops | Koi scatter from a ripple | Day | Water only |
| 36 | Lamps lighting one by one | CRANE | Path leading up the frame | 12 s | The last lamp and the moon on the nest | Blend from Golden into Dusk during the take | Ambience only |
| 37 | A walk with the pal | FOLLOW | Pal lower-middle, path ahead | 12 s | The pal looks back at camera | Golden; pal following; avatar hidden or at frame edge | Footsteps and ambience |
| 38 | Pet Park play date | STILL | Seesaw or swings, two pals | 10 s | The two pair up | Two or more pals in the park (spawned friend pets, or a second player) | Park SFX and ambience |

### S6 Deck drawer, S7 Oops, and cross-series

| # | Series | Subject | Move | Framing | Len | Payoff beat | Fixture | Audio |
|---|---|---|---|---|---|---|---|---|
| 39 | S6 | One deck, eight plates | TILT | Deck upright, 80% of width | 9 s | A plate per beat; ball theme and background change with it | U; plate, balls and background swap on cue mid-round | Bed; click per swap |
| 40 | S6 | Deck boot | LOCK | Deck upright | 6 s | Wordmark lands, boot chime | Deck closed, then opened | SFX only |
| 41 | S6 | Three decks fanned | ORBIT | Three decks, different rounds on each | 8 s | All three chain at once | U; three deck props, each replaying a recorded round | SFX layered |
| 42 | S6 | Pal holding its Pocket Deck toy | PUSH | Hero; toy at chest | 8 s | The pal looks down at it, then up at you | Pocket Deck toy given; Day | Bed |
| 43 | S7 | Lost by one ball | LOCK | Board | 7 s | "Stack too high", then silence | A real failed round, replayed | SFX only |
| 44 | S7 | A ball rolls the wrong way | LOCK | Punch in on the board | 6 s | The near-miss | A real round, replayed | SFX only |
| 45 | S7 | Slide overshoot | STILL | Slide, low and side-on | 6 s | The wobble on landing | Pal on the park slide | SFX only |
| 46 | S7 | Garden Dash photo finish | FOLLOW then slow | Two pals, side-on | 9 s | The last jump at 0.5x | Dash with spawned racers; dressed pals | Race SFX |
| 47 | Loop | Win on the deck, the pal celebrates | WHIP | Deck, whip, pal | 8 s | The Star chime, then the pal's cheer | Tidy win with the pal near the deck | SFX only |
| 48 | Loop | The whole game in 12 s | LOCK, WHIP, PUSH | Chain, Star, crank, crack, pal in the new hat | 12 s | The pal looks at camera wearing the item | Stitched from clips 2, 4, 10, 11, 30 | SFX; bed from the reveal on |

## 6. Edit and template recipes

### Caption type

- **Face:** Fredoka One (the ads' headline face) for captions; the game's blue Aero lettering only for a series title chip, so social type matches the v4 ads.
- **Style:** white fill, 8 px ink outline (`#2B1A20`, the pal's eye dark), soft drop shadow. One accent word per line in lemon. Lower case, no full stop, as on the ads ("hatch a pal on your handheld").
- **Size:** cap height about 4% of the frame height for a caption (around 76 px), 6% for a hook line. Two lines at most, 22 characters a line at most.
- **Position:** hook lines in the upper third inside the safe box; counters upper left; item-name chips under the subject but above the bottom 20%.
- **Chips:** the ads' pill (cream or series colour, ink outline), used for recipes and item names.
- **Translations:** captions are burned in, in English. Keep them short enough to re-letter later.

### Four reusable templates

| Template | Structure | Used by |
|---|---|---|
| **Hook line** | Footage from frame 1, with one line that pops in at 0.2 s and leaves by 1.5 s. Never a full-screen card. | S2, S3, S5, S7 |
| **Counter** | A number chip that ticks with a game event (chain ×N, hats 1 to 5, eggs 1 to 6). The tick is driven by the event, not typed in by hand. | S1, S2 clip 14, S4 clips 27 and 28 |
| **Before / after** | Same camera, same pose, a hard cut or a vertical wipe on the beat. Chips "before" and "after". | S4, S6 |
| **Loop** | No caption after the first 2 s. Last frame equals first frame, or cuts on matching motion. | S5, S1 clip 7, clip 48 |

### End card

Only on clips of 10 s or more, and never on loops. Last 1.2 s: the live icon and "Hatch a Handheld Pal" as the ads' badge, lower left inside the safe box, over the footage (not a cut to a card). The one allowed extra line: "on Roblox". No "play now", no link text, no claims.

### One 60 s session, four to six clips

The capture session is planned around one continuous run, shot once per camera:

| Time | What happens | Clips it seeds |
|---|---|---|
| 0 to 20 s | A Medium or Hard round ending in a chain and a tidy win (LOCK) | S1 chain (clip 1 or 2), the slow-motion replay (3), the Star (4) |
| 20 to 30 s | Walk to the machine and crank (PUSH) | S2 crank (10) |
| 30 to 45 s | Egg emerges, cracks, reveal card | S2 crack (11), the slow replay (13) |
| 45 to 60 s | The pal wearing the new item, looks at camera (PUSH) | S4 egg to outfit (30), S3 close-up (18 or 20) |
| All of it | Stitched | "The whole game in 12 s" (48) |

For this to work the tool needs a recorded round it can replay under different cameras and speeds. That is the single most valuable capability on the list below.

## 7. Audio direction

### Moments to isolate

Each of these should be recordable clean (no music, no ambience unless noted), so the edit can place them.

| Moment | Notes |
|---|---|
| Ball drop and land | Dry, close. |
| Merge pop, each size | The pitch ladder across sizes is the hook of S1. |
| Chain rise (×2, ×3, ×4, ×5) | Let the last one ring out. |
| Tidy win and the Star chime | The natural ending sound for S1. |
| Payout count-up | Ticks, then the stop. |
| Deck boot chime | Clip 40. |
| Crank turns and the last click | S2's signature. Close and hot. |
| Egg emerge and thunk | |
| Shell crunch, layered | The ASMR payoff. Keep every layer; no noise reduction that smooths it. |
| Rarity stings (common, uncommon, rare) | As the game plays them, never swapped between tiers. |
| Equip pop | S4 cuts land on it. |
| Pal sounds: petting, nibble, hop, yawn | |
| Garden beds: waterfall, brook, birds, wind, chimes, night | S5, as 30 s loops. |

### Music bed rules

- No lyrics, no voices. Use the game's own garden and deck music first, so the clips sound like the game.
- A bed sits well under the SFX; it ducks for every pop, crunch and chime.
- S1, S2 and S5 never carry music in the file we export.
- **Trending platform sounds are a separate choice Spencer makes at post time.** So every clip exports in two versions: SFX only, and SFX with our bed. A platform sound gets laid over the SFX-only version in the app.

### Loudness

Working target for the export: about **-14 LUFS integrated, true peak at or under -1 dBTP**, the same for every clip so a viewer never has to ride the volume. S2 may sit a touch quieter overall with more dynamic range, so the crunch has somewhere to go. Check against each platform's current guidance before the first batch.

## 8. What the tool must let a non-technical operator do

The interface between this file and Opus's engineering scope. "Operator" means Spencer or me, with no Luau. Everything here is Studio or beta only and must be impossible to reach on live.

### Must

| # | Capability | Needed for |
|---|---|---|
| M1 | **9:16 framing at 1080 x 1920** (or larger at the same shape), with the safe-zone box and thirds as an overlay that is never recorded. | Everything |
| M2 | **Camera presets by name** (the ten moves in section 3) with a subject picker (this pal, the deck, the machine, the nest, a park ride), duration, and ease. Play, preview, re-run identically. | Everything |
| M3 | **HUD modes:** all on; all off; "deck only" (hide everything but the deck and its screen); "reveal card only". Roblox top bar, chat, nameplates and prompts hidden too. | Sections 4 and 5 |
| M4 | **Record a round and replay it** exactly, as many times as wanted, under a different camera, speed, plate, ball theme and background. | Clips 3, 7, 9, 13, 41, 43, 44, the 60 s session |
| M5 | **Slow motion and speed** on a replay: 0.25x, 0.5x, 1x, 2x, 4x, with the sound following. | Clips 3, 7, 13, 46 |
| M6 | **Board set-ups:** start a round from a saved board, or "set up a chain of N" (2 to 5), "one drop from a tidy win", "nearly full". The drop that triggers it is still a real drop under real physics. | S1 |
| M7 | **Capture the pop frame.** The v5 thumbnails could not get a merge mid-pop because the freeze hook stops a moment late. Frame-step or pre-roll so the pop itself is recorded. | S1 |
| M8 | **Deck look on cue:** set plate, ball theme and background instantly, including mid-take, without touching the save. | S1, S6, clips 9 and 39 |
| M9 | **Pal look on cue:** species, main and second colour, finish, each wearable slot, charm, toy. Swap mid-take without the pal resetting its pose or the camera resetting its move. | S3, S4 |
| M10 | **Freeze and pose the pal:** stop its AI, face it to a heading, hold a named expression (neutral, cheer, sleepy, curious), then release. | S3, S4, framing |
| M11 | **Trigger a behaviour on cue:** look at camera, blink, head tilt, hop, pet reaction, yawn and sleep, eat a Dewdrop, use its toy, a stat trick, ride the slide, swing or seesaw. | S3, S5, S7 |
| M12 | **Time-of-day presets by name** (Day, Golden, Dusk, Night, Dawn), plus a slow blend between two during a take. Restored afterwards. | Section 4, clip 36 |
| M13 | **Queue a hatch:** pick the egg type and, in Studio only, pick the outcome, so the reveal can be framed and re-shot. Every staged hatch is flagged in the take's notes (see M17 and section 9). | S2, clip 30 |
| M14 | **Clean audio:** record game SFX with music off, ambience on or off, and no UI clicks from the tool itself. | Section 7 |
| M15 | **Nothing saved.** A capture session cannot change a real save, publish, or leave helpers in the place. One "restore everything" control. | Safety |
| M16 | **Never on live.** The tool does not exist in the live place. | Safety |
| M17 | **A take log:** each recording writes a small note next to the file: date, build, shot number, camera preset, fixtures used, and **which parts were staged** (chosen outcome, set-up board, spawned pals). | Section 9 |

### Should

| # | Capability | Needed for |
|---|---|---|
| S1 | **Spawn N friend pals** (2 to 8), each with its own look, placed in a row, a ring, or on park equipment, and able to pair up for a play date. One Studio client could not make a real play date for the thumbnails. | Clips 31, 32, 38, 46 |
| S2 | **Shot presets from this catalogue:** pick "clip 11" and get the camera, HUD mode, time of day and fixture in one go. | Speed |
| S3 | **Pre-roll buffer:** keep the last 5 s, so "record" can start before the moment. | Hooks, S7 |
| S4 | **Depth of field control:** on or off, focus on a subject, a focus pull between two subjects on cue. | RACK shots, pal close-ups |
| S5 | **Garden events on cue:** the big gust, a Dewdrop drop near the pal, fireflies, koi scatter, lamps lighting, a shooting star. | S5 |
| S6 | **Hide or show the avatar,** and a "hand only" option for petting. | S3 |
| S7 | **Loop helper:** return the camera, pal and time of day to the take's first frame at the end. | S5, loops |
| S8 | **Backdrop studio:** put a pal or a deck in front of a plain or gradient ground with even light, at garden-day colour. The thumbnails' black-and-grey backdrop method, made one click. | S3, S4, S6 |
| S9 | **Garden Dash staging:** start a race with spawned racers and choose the camera. | Clip 46 |
| S10 | **Show typical odds rows:** a fixture where the Hatch eggs panel shows real odds, not "Yours" on every row (the state `/unlockall` leaves). | Any panel shot |
| S11 | **Event markers:** the recording notes the time of each merge, chain step, crack and equip, so counters and cuts can be placed without scrubbing. | Counter template |

### Nice

| # | Capability |
|---|---|
| N1 | Multiple decks in one scene, each replaying its own round (clip 41). |
| N2 | Export stems: SFX, ambience and music as separate files. |
| N3 | A second camera recording the same take (deck and pal at once) for the WHIP cuts. |
| N4 | Capture above 1080 x 1920 for punch-ins without softness. |
| N5 | A contact sheet of a session's takes with their notes. |
| N6 | Burned-in caption preview in Studio, to check the safe box before the edit. |
| N7 | A turntable for any wardrobe item or toy on its own. |

Not asked of the tool: editing, captions, grading, music, posting. Those happen outside Studio.

## 9. Honesty rules

These bind every clip. They are stricter than the platforms need, because the audience includes children and the game sells random items.

1. **Only what a player can get.** Every pal, colour, finish, outfit, toy, plate, ball theme and effect on screen exists in the live build at the time of posting. Beta-only features wait until they are live, or the clip says "coming soon" and shows nothing a viewer could mistake for today's game.
2. **Real physics, real outcomes.** A set-up board is allowed; the chain that follows must be what the game does with a real drop. No edited scores, no composited merges, no payout numbers typed in.
3. **Earnings most players see.** Record from a state without the passes. No pass rows, no ×2 results.
4. **No fake luck.** A hatch with a chosen outcome is never captioned or framed as a lucky pull ("no way", "first try", "I can't believe it"). For **Rare and above, a staged pull is not posted as a hatch at all.** It may be used only as a showcase of the item ("this is the Dragonfruit look") without the hatch sequence, or the clip waits for a real pull. A staged common outcome may show the hatch sequence, with a neutral caption about the item or the sound.
5. **No odds talk that is not the game's own.** If odds appear, they are the game's panel, unedited. No "guaranteed", no "easy", no "1 in" numbers of our own.
6. **No claims.** No "best", "#1", "most relaxing", no player counts, no comparisons with other games.
7. **Kid audience care.** No "free Robux", no giveaways, no codes that do not exist, no countdown pressure ("last chance"), no asking viewers to buy anything. Star packs and passes do not appear in clips.
8. **Never reward posting.** No clip, caption or in-game hook asks players to post, share or tag in exchange for anything in the game (standing rule from the clip-moments note).
9. **No IP bait.** No other game's or brand's names, characters, sounds or look-alikes in footage, captions or hashtags. Pals are described as plush baby animals, never by comparison.
10. **No other players without consent.** Friend pals are spawned by the tool or belong to Spencer's own second account. No real usernames or chat on screen.
11. **Stylisation is labelled by being obvious.** The backdrop studio and slow motion read as presentation. Anything that could be taken for a place or a feature in the game must be one.
12. **The take log is the receipt.** Before a clip is posted, its log is checked for staged parts against rules 2 and 4.

## 10. Open questions for Spencer

1. Which platforms first, and under what account name? (Safe zones are set to cover all three.)
2. Is the backdrop studio (pal over gradient and rays) welcome for social, or should every pal clip be in the garden?
3. Staged common hatches for S2: OK with a neutral caption, or real pulls only?
4. A second account for real play dates, or spawned friend pals only?
5. Cadence: five a week is a guess. What can you actually post?
