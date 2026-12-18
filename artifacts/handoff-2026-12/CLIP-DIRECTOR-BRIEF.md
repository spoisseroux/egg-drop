# Clip director: creative brief for `/clip`

**Fable, 2026-12-18. Status: brief for the implementer. Nothing here is built.**

Spencer: *"can we do a debug tool that makes a bunch of tiktok worthy sequences happen so we can record and clip to be tiktoks, trailers, etc"*.

This is the small, buildable cut of `CLIP-STUDIO-SCOPE-2026-12-01.md`. Its creative half (`artifacts/clip-studio-scope-2026-12-01/CREATIVE.md`) still governs: the ten camera moves (LOCK, TILT, PUSH, ORBIT, FOLLOW, TOP, RACK, WHIP, CRANE, STILL), the time-of-day presets, and the twelve honesty rules. Where this file gives a number, this file wins for `/clip`.

**What it is.** Owner-only chat commands in the beta place and Studio, built like `/unlockall` (never in the live place, on the launch strip list, never writes a save):

| Command | Does |
|---|---|
| `/clip list` | Names the sequences and their length |
| `/clip <id>` | Sets the stage (hour, pal, look, position), rolls the sequence, restores everything after |
| `/clip <id> 9x16` or `16x9` | Solves the cameras for that shape (default: the shape of the window) |
| `/clip reel` | Every sequence back to back in the section 4 order |
| `/clip clean on\|off` | The clean feed of section 3, outside a sequence too |
| `/clip frame 9x16\|16x9\|off` | The safe-area guide. It hides itself when a take rolls; `/clip frame hold` keeps it up for rehearsal |
| `/clip stop` | Ends the take and restores the camera, HUD, hour, pal and pot |

Capture is OBS at 60 fps (Studio MCP capture is about 10 fps: previews only). Vertical takes want the monitor turned to portrait. Each take should log its beat times so the edit side gets its `markers.json`.

Hours below are garden hour values for `/hour at`: **Day 950, Golden 2600, Dusk 2900, Night 3100.**

---

## 1. The sequences, ranked by pull

Every sequence starts with a 1.2 s still (the handle) and ends with a 1.0 s hold. Timings below exclude the handles. "Hook" is what is on screen at 0.0 s.

### 1. `hatch` : the ASMR hatch (14 s, 9:16 and 16:9, Day; a Dusk variant `hatch dusk`)

The crank is the best thing we have. Sound carries it: no music in the take.

| t | Beat | Camera |
|---|---|---|
| 0.0 | **Hook: the crank handle already mid-turn, filling the frame.** | LOCK macro on the handle, FOV 30 |
| 0-3.0 | Three cranks, each click on its own | Same lock. No move: the machine's own shake is the motion |
| 3.0-5.5 | The egg rolls out of the mouth and lands in the cup | One slow tilt down with the egg, landing as the egg lands. Hold 0.5 s on the settle |
| 5.5-9.5 | The 3D crack: taps, the crunch, shell pieces | PUSH on the egg, 5 studs to 3, FOV 30. The egg stays dead centre |
| 9.5-11.0 | The burst | Lock. Do not move through the burst |
| 11.0-14.0 | The reveal card and the item | The game's own reveal framing. Card stays on (it is the payoff) |

Source: an ordinary Paint Egg buy with a staged **Common or Uncommon** result (new N2). Never a Rare or above (honesty rule 4).

### 2. `glimmer` : the rare one (18 s, 9:16 and 16:9, Dusk)

Two modes, because a staged rare pull is never posted as a hatch.

- **`/clip glimmer armed`** (the real thing): the director waits. Spencer hatches Paint Eggs with `/rack glimmer on`; when a real Epic, Sparkle or Glimmer lands, the cameras below run on it. This is the only version that may be posted as a hatch.
- **`/clip glimmer`** (the showcase): no crank, no crack, no stamp. Opens on the pal already wearing Glimmer and plays the garden party (new N4).

| t | Beat | Camera |
|---|---|---|
| 0.0 | **Hook (armed): the burst frame, the sting's first note. Hook (showcase): the coat's colour drift in close-up.** | LOCK on the egg / PUSH on the pal's face, FOV 32 |
| 0-3.5 | The sting and the GLIMMER! stamp, whole, untouched | Lock. **No cut and no move until the sting's tail is out** |
| 3.5-4.0 | Out to the garden | WHIP to the pal, 0.2 s |
| 4.0-9.0 | Star fountain over the hatcher, petals | CRANE: start low behind the pal, rise 6 studs, FOV 50 |
| 9.0-13.0 | Nearby pals hop, then wave | STILL wide, FOV 50, the pal on the lower third line, the row of pals behind |
| 13.0-18.0 | The shooting star, then the coat: motes rising, a short run for the trail | Low ORBIT 40 degrees round the pal at eye height, FOV 35 |

Source: `/rack glimmer on`, R1 party (`/rarehatch party on`), `/unlockall` to wear Glimmer. Needs Spencer's OK on the 1 in 500 before any of it is posted (rule 1: only what a player can get).

### 3. `helmet` : the egg-shell hat (10 s, 9:16, Day)

| t | Beat | Camera |
|---|---|---|
| 0.0 | **Hook: a pal with half an egg shell over its eyes.** | PUSH from chest-up, FOV 32, slightly below eye height |
| 0-4.0 | Three blind steps, a small bump | FOLLOW beside it at its height, 5 studs, FOV 40 |
| 4.0-7.0 | It shakes the shell off; the shell tumbles | Lock where it stops. Let it shake inside a still frame |
| 7.0-10.0 | Eyes open, the look at the camera, joy | Slow PUSH to the face, 4 studs to 3. Hold the look 1.5 s |

Source: `/moment helmet` (let it shake off by itself; no tap).

### 4. `merge` : the Pocket Deck chain (12 s, 9:16 first; 16:9 for trailers, Day)

| t | Beat | Camera |
|---|---|---|
| 0.0 | **Hook: one ball in the air over a loaded board.** | LOCK on the deck upright, screen filling the width, FOV 30 |
| 0-5.0 | The drop, then a 4 or 5 chain, the chain counter climbing | Dead still. The deck's shake and juice are the motion. Board pin sharp, no depth of field |
| 5.0-6.0 | The last pop and the light sweep | Still |
| 6.0-9.0 | The pal peeks up beside the deck and claps | TILT: a slow 8 degree yaw toward the pal, so the deck reads as an object in its paws' world |
| 9.0-12.0 | Result: score lands | Back to square, still |

Source: a real recorded round replayed through `RoundRecorder` + `BoardRoundSim` (new N6), `/moment peeker`. Real physics only; a set-up board is fine, a faked chain is not. One faceplate and ball theme per take, in the ad pairings (Honey with coral/butter, Sorbet with grape/pink, Aqua Pop with mint/sky). No pass rows, no x2 results.

### 5. `golden` : the golden guest arrives (16 s, 16:9 and 9:16, Golden)

| t | Beat | Camera |
|---|---|---|
| 0.0 | **Hook: a gold twinkle at the garden gate, the bell.** | STILL wide on the gate through foliage, FOV 50 |
| 0-4.0 | Golden Waffle walks in; your pal's head turns | RACK: the near pal sharp, then the guest, over 0.5 s on the bell's second ring |
| 4.0-10.0 | It strolls into the garden; pals look | FOLLOW beside it at its eye height, 6 studs, FOV 45, the low sun behind for a rim |
| 10.0-14.0 | Say hello: the spin and the bow | ORBIT 30 degrees, FOV 35, ending square on the bow |
| 14.0-16.0 | The two pals side by side | Still. Hold |

Source: `/golden`; the hello needs a trigger without a tap (new N5). The "Golden" name card is left off screen. Check the Metallic finish does not blow out at 2600; drop to 2500 if it does.

### 6. `wish` : the wishing star (17 s, 9:16 and 16:9, Night)

| t | Beat | Camera |
|---|---|---|
| 0.0 | **Hook: the pal's face lit by a lantern, looking up.** | PUSH close-up, FOV 32, the pal low in frame with sky above it |
| 0-5.0 | Fireflies; two ordinary shooting stars cross | Slow tilt up from the face to the sky, the ears kept in the bottom of frame |
| 5.0-9.0 | The star falls into the garden; pals' heads follow it | STILL wide, FOV 55. The fall crosses the frame top right to lower left |
| 9.0-13.0 | The chime, the coo; the pal trots to the landing | FOLLOW behind at its height, FOV 45 |
| 13.0-17.0 | The bit of star glowing on the grass, the pal's face over it | PUSH on the pair, the glow as the key light. Hold 1.5 s |

Source: `/hour on`, `/hour at 3100`, `/wish` (the fall comes 16.5 s after the command: the director sends it early so the fall lands on 5.0). The rail line is hidden. If the face goes dark, add nothing: move the pal nearer a lantern.

### 7. `grow` : growing up (15 s, 9:16, Day)

| t | Beat | Camera |
|---|---|---|
| 0.0 | **Hook: a Newborn yawning, tiny in the frame.** | STILL, FOV 35, at its eye height, the pal on a fixed ground mark |
| 0-3.0 | The Newborn sits, wobbles | Still |
| 3.0-12.0 | Three growth moments back to back: look up, stretch, the puff, the chime and hop (Scamp, Big little, Old pal) | **The same locked frame for all three.** The match is the trick: one camera, the pal bigger after each puff. Cut on each puff's peak |
| 12.0-15.0 | The Old pal next to where the Newborn sat; the look at the camera | A 1 stud PUSH, the only move in the clip |

Source: `/grow 1`, then `/grow 7`, `/grow 14`, `/grow 30`, spaced so each moment finishes. The "grew!" card is hidden. Restore with `/grow clear` (needs the original day back: new N7).

### 8. `cute` : three little moments (15 s, 9:16, Day)

Three 5 s shots, hard cuts on a sound. `/clip cute <name>` plays one alone as a loop-length clip.

| t | Beat | Camera |
|---|---|---|
| 0.0 | **Hook: a butterfly landing on a nose, eyes crossing.** | PUSH close-up, FOV 30, face filling 65% of the width |
| 0-5.0 | Butterfly: eyes cross, go wide, it follows it off | Hold the close-up until it turns, then let it walk out of frame |
| 5.0-10.0 | Fountain splash: the sniff, the splash, **drops on the lens**, the shake-off | STILL from across the basin, FOV 35. The lens drops are the gag: nothing else moves |
| 10.0-15.0 | Hiccups: three, a soap bubble each; the last bubble drifts to the lens and pops | PUSH slow, ending as the last bubble pops |

Source: `/moment butterfly`, `/moment splash`, `/moment hiccups`. Spares for other cuts: `sneeze`, `zoomies`, `copycat`, `hatgust` (hatted pal).

### 9. `dusk` : the walk home (12 s, 16:9 first, also 9:16, Dusk)

The trailer's breath. The only sequence where the avatar is in frame.

| t | Beat | Camera |
|---|---|---|
| 0.0 | **Hook: the pal's back, ears bouncing, lanterns coming on ahead.** | FOLLOW low behind the pal, 6 studs, FOV 45, the avatar ahead and soft |
| 0-6.0 | Along the plaza path, past the fountain | Same follow, a slight lag on turns |
| 6.0-9.0 | The pal stops, looks back at the camera | The camera keeps drifting 1 stud, then settles. Hold the look |
| 9.0-12.0 | It trots on; the garden opens up | CRANE: rise 8 studs to show the lit garden, FOV 50 |

Source: pet walking, `/hour at 2900`, a fixed walk path for the avatar so the take repeats (new N8).

### 10. `pot` : the golden fruit (12 s, 9:16, Golden)

| t | Beat | Camera |
|---|---|---|
| 0.0 | **Hook: a paw patting soil.** | LOCK macro on the pot rim, FOV 30 |
| 0-6.0 | The five looks in turn: soil, two leaves, four leaves, flower, the glossy golden fruit | The same locked frame. One look every 1.2 s, each on a soft pop |
| 6.0-10.0 | The pal tugs: the tug sounds, the pop | Slow pull back 3 studs to take in the pal, FOV 35 |
| 10.0-12.0 | The pal with the golden fruit, the coo | Hold |

Source: `/alive sprout on`, `/pot golden`; the looks stepped on a timer (new N9). The "+5 ★" and rail line are hidden. Caption side: never framed as "how to get Stars fast".

### 11. `triple` : three eggs at once (16 s, 9:16 and 16:9, Day)

| t | Beat | Camera |
|---|---|---|
| 0.0 | **Hook: three eggs in a row in the cup.** | LOCK on the cup, FOV 30 |
| 0-6.0 | Crank, emerge; crank, emerge; crank, emerge (each crank kept whole) | Lock on the handle for the first, then on the cup. Cut on the click, never inside it |
| 6.0-13.0 | Three cracks, one after another | PUSH on each egg, a shorter push each time (1.5, 1.0, 0.5 studs) |
| 13.0-16.0 | The three reveals, the rarest last | The game's own reveal framing |

Source: `/unlockall` (gives Hatch x3 for the session), `/store hatch3 on`, staged Common/Uncommon results (N2). **Shoot it, do not post it yet:** the pass does not exist, and honesty rule 7 keeps passes out of clips. Spencer's call (section 5).

---

## 2. Camera language

1. **Cameras are solved, not keyed.** Each beat names a subject, a move, and how big the subject is in frame. The director solves the position for 9:16 or 16:9 from that. No hard-coded CFrames except world anchors (gate, fountain, machine, pot).
2. **Lens.** Close-ups and the deck: FOV 30 to 35. Follows: 40 to 45. Wides and rises: 50 to 55. Never below 25 or above 60. Change size by moving the camera, not by zooming, except RACK.
3. **Height.** At the pal's eye height or up to 5 degrees below. Never down on a pal from avatar height.
4. **Easing.** Every move eases in and out (sine or quad in-out). Landings (a tilt that ends on the egg, a push that ends on a face) ease out long (quint out). Nothing linear, nothing hand-shaky, no added camera shake.
5. **One move per beat, one WHIP per sequence at most.** A beat marked "still" or "lock" means zero drift.
6. **Holds.** 1.2 s still before the first beat. At least 0.5 s after any landing. At least 1.2 s on a payoff face, 1.5 s on a look at the camera. 1.0 s still at the end.
7. **Never cut or start a move mid-sting.** A cut lands on a sound's first frame or at least 0.3 s after its tail. The crank click, the crack, the Glimmer sting, the wishing chime and the bell are each one unbroken shot.
8. **Vertical framing.** The pal's eye line sits **55 to 62% up from the bottom** (the upper-middle third). The crown, hat and charm stay below the top 12%. Nothing that matters in the bottom 20% or the right 15% (the platforms' buttons and captions), left margin 6%. Close-up: head 60 to 70% of the frame width. Hero: 45 to 55%. A whole pal is never under 25% of the frame height.
9. **Wide framing.** Subject on a thirds line, looking into the open two thirds. Keep the middle 9:16 slice usable where the sequence is marked for both.
10. **Pal angle.** 15 to 30 degrees off the lens; dead-on only for the look at the camera.
11. **Depth of field** on pal close-ups and RACK only, wide enough that both ears and the charm are sharp. Never on the deck or the reveal card.
12. **Nothing clips.** The camera never passes through a pal, the avatar, foliage or the machine. If a solve would, the take refuses and says why.
13. **Speed.** Takes run at real speed. Slow motion is the edit's job.
14. **Sound.** Music bed off for the take; the game's own effects and ambience on. A bed is added in the edit.

---

## 3. Clean feed

`/clip clean on` hides, and every sequence turns it on by itself:

- The top bar, wallet, quest pills and log, "Coming up" chips, Days chip, Deck and Menu keys, the dock, toasts, the rail lines ("A wishing star!", "berry is ripe!"), "+N ★" pops.
- Roblox's own: chat window and bubbles, the top-left buttons, the player list, the backpack, the touch controls, the gamepad hints.
- Every nameplate and pet tag, the level disc, "Racing" pills, play-date chips, proximity prompts and key caps, need bubbles, paw-print trails and guide arrows.
- **Test reply lines and the typed `/clip` command.** Replies go to the output log while clean is on.
- The safe-area guide, the moment a take rolls.
- The avatar: hidden (with its shadow and footsteps) in every sequence except `dusk`. Other players' avatars, pets and names: always hidden.

What stays:

- The world, the hour's light, every pal and garden guest, wind, leaves, fireflies, water.
- All in-world effects: the burst, the star fountain, petals, motes, the trail, lens drops, soap bubbles, twinkles.
- **Declared payoff UI only:** the reveal card in `hatch`, `glimmer armed` and `triple`; the deck and its own screen in `merge`. As the game draws them, unedited.

Never on screen in any take: Studio UI, the dev console, a price in Robux, a purchase prompt, a pass row, a username.

---

## 4. Reel order for `/clip reel`

A trailer order: the strongest hook first, the light moving from day to night, the rare one last.

| # | id | Hour | Why here |
|---|---|---|---|
| 1 | `hatch` | Day | The hook: sound first |
| 2 | `helmet` | Day | The laugh straight after the hatch |
| 3 | `merge` | Day | The handheld: what you do |
| 4 | `cute` | Day | The pal has a life |
| 5 | `grow` | Day | It grows with you |
| 6 | `triple` | Day | Pace lift before the light turns (drop from public cuts until Spencer's call) |
| 7 | `pot` | Golden | The light warms |
| 8 | `golden` | Golden | The first "event" |
| 9 | `dusk` | Dusk | The breath |
| 10 | `wish` | Night | Quiet wonder |
| 11 | `glimmer` | Dusk | The climax (showcase mode in the reel; armed takes are shot alone) |

**Gap: 2.0 s.** A 0.4 s fade to black, the hour, pal and positions set in the black, a 0.4 s fade up, then the next sequence's own 1.2 s still. The black frames are the editor's cut marks. `/clip reel from <id>` restarts from one sequence. A sequence that refuses (a missing switch, a blocked camera) says so in the log and the reel moves on.

Whole reel: about 2 min 40 s of takes plus gaps.

---

## 5. New, kept small

| # | New | For | Size |
|---|---|---|---|
| N1 | The director: the camera solver (section 2), clean feed, the guide overlay, the reel, restore on `/clip stop` | All | The build |
| N2 | A staged egg result for a take: pick the egg type and a Common or Uncommon outcome. Refuses Rare and above. `scripts/RevealCaptureFixture.lua` already steps reveals | `hatch`, `triple` | Small |
| N3 | Armed mode: run a sequence's cameras on the next real Epic+ hatch | `glimmer armed` | Small |
| N4 | The rare-hatch party on its own, without a hatch | `glimmer` | Small |
| N5 | The golden guest's hello (spin and bow) without a tap | `golden` | Tiny |
| N6 | Replay a recorded deck round under the director's camera (`RoundRecorder` + `BoardRoundSim` exist) | `merge` | Medium |
| N7 | Hold a pal: stop its roaming, stand it on a mark at a heading, release; and put back its real day after `/grow` | `grow`, `cute`, `helmet`, `pot` | Small |
| N8 | A fixed avatar walk path for a repeatable take | `dusk` | Small |
| N9 | Step the pot's five looks on a timer | `pot` | Tiny |
| N10 | Music bed off, effects on, for the take (if no such channel switch exists) | All | Tiny |
| N11 | A beat log per take (times of each beat and sound) for `markers.json` | Edit side | Small |

Pal looks for takes: pastel, two-tone, complementary (lilac with mint, pink with lemon); no dark or eggplant colours (ad direction v4). `/unlockall` first.

## 6. Rules that bind every take

- Original game only: our pals, our world, our sounds. No other game's names, characters or look-alikes. No AI-made art in the take or the edit.
- This tool is for Spencer's own recording. It adds no prompt, button or reward in the game for posting anywhere. Players are never asked to share off-platform.
- Under-13 safe: no chat, no usernames, no other players, no Robux prices, no purchase prompts, no "free", no countdown pressure.
- Honesty rules 1 to 12 in `CREATIVE.md` section 9 apply. The two that bite here: beta-only features are not posted until they are live (rule 1), and a staged Rare-or-above pull is never posted as a hatch (rule 4).
- Nothing is saved. A take cannot change a real save or leave helpers in the place.

## 7. For Spencer (asked once, with the hand-off)

1. `triple`: may a Hatch x3 clip be posted at all, given "passes do not appear in clips"? Default: shot for the trailer shelf, not posted.
2. `glimmer`: the 1 in 500 OK, and Glimmer live, before any Glimmer clip goes out.
3. `dusk`: your own avatar in frame, or the pal alone?
