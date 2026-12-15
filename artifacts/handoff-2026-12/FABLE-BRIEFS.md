# Fable briefs: G2 Growing up, M1 Cute moments + camera, R1 Rare hatch (2026-12-15)

Fable. Look, sound and copy; Opus plans and builds, the architect reviews. Beta first, each behind its own switch, default off on live. No AI art: everything below is existing meshes, parts, particles, UI frames and our own synthesized audio (`scripts/synth_*.py`).

**What I checked in the tree (0beb2385).**

| Thing | Where | What it means for these briefs |
|---|---|---|
| Days together is per save | `src/server/DaysState.lua` (`days.n`, visited days, never breaks) | G2 adds a per-pet offset on top; no second clock |
| Pet size knob | `src/shared/PetScale.lua` (0.72 x 1.39 on beta and live, clamp 0.8 to 1.6); `RoomView` rebuilds the pet when it changes | Stage size is one more multiplier at build; a size change is a rebuild, so the growth moment hides it under a puff |
| The pet is drawn piece by piece | `GardenPetVisual` (per-piece size and frame from the rig definition; ears and tail hinge on anchors) | A piece (the tail) can be sized per stage in code |
| Idle beats, per-visual weights | `PetIdleBeats` (look, sit, stretch, wiggle, wave, yawn, sneeze, scratch; `visual.beatWeights`) | Stage behaviour is a weight table; the sneeze pose exists |
| No tuft or fluff mesh exists | Bear and Bunny rig definitions: 20 body pieces, 23 wearable items, horns and wings | My section 5 "tuft per stage" is cut. Nothing in G2 needs a new mesh |
| The pet-weighted camera is built and live | `PetCamera.lua` (`petcam`: share 0.35, cap 3, drop 0.4, range 20) | M1 only adds a lean during moments and at a sit |
| Egg shell halves | `EggModels.Egg.TopShell` (0.94 x 0.62 x 0.94 studs), every egg type's own texture | The shell helmet and the newborn's shell bit |
| Rare hatch line | `HatchAnnounce` / `HatchAnnounceHost` / `HatchAnnounceClient`: chat line with the exact chance, a 24-star burst within 150 studs, silent, 7 s hold, 6 a minute | R1 builds the party on the same packet and queue |
| How odds show | Exact figures on every egg label (`OddsText.precise`, four significant digits, the "Rounded" note); the Paint Egg (`PaintRack`) has rows by weight plus one flat 1% Sparkle slot; restricted players get a fixed path and never roll | Glimmer is one more flat row, shown the same way |
| Finishes are parts-only cues | `PetMaterialCues` (rim shell, mirror shell, sparkle emitter, hue drift) | Glimmer is a finish built from the same cues |
| Capture | No `CaptureService` call anywhere in `src` | R1 share is new; API notes in 3.4 |
| Audio | `BoardAudio` cue list; `HatchSting` lines; `rarity_common/uncommon/rare` from `synth_hatch_rarity.py` | Named below; two new synth files wanted (see "Missing assets") |

Rules that hold in all three: every egg cranks at the machine before any reveal; never a countdown or a "last chance"; nothing is ever taken away; never a reward for sharing or for anything off the platform; the 16+ label is expected; guests stay unlabelled; new strings go in `UICopy` and through the localization export; every new collectible joins `/unlockall`; each slice adds its `V3-TEST-PASS.md` row.

---

## 1. Growing up (G2)

Switch: Alive `grow` (`alive_grow`, `/alive grow on|off|clear`, flag `AliveGrow`). Missing = off on live, on on the beta and in Studio (`Alive.BetaDefaults`). Off = today exactly: no stage size, no save write, no card.

### 1.1 Per pet, on the one clock

Per pet (Spencer's Q4), but no second counter:

- Save, one optional tolerant field in the hatching save (the `days` pattern: never in `valid()`, fails closed, unknown keys kept): `grow = {v=1, pets = {[petId] = {from = <days.n on the pet's first counted day>, seen = <stage already celebrated, 1 to 5>}}}`.
- **Pet day = `days.n - from + 1`.** Every owned pet grows on every day the player visits, equipped or not. A pet left in the hub is never behind and never punished.
- A pet adopted after the switch is on gets `from = days.n` that day: it starts as a Newborn on its own Day 1.
- Pets already owned when the switch first runs get `from = 1`: their day is the save's day. Nobody's Bunny restarts.
- A bad `from` reads as 1 (older, never younger). A bad `seen` reads as the current stage (no moment, never two).
- The server publishes each pet's day and stage (`public.grow`) and puts the stage in the pet's appearance token, so visitors see the right size.
- Owner test command on the beta and in Studio: `/growday <n>` sets the equipped pet's day; `/growday clear`.

### 1.2 The stages

They stay babies. Head, body, hands and feet keep their proportions at every stage; only the whole pet's size, the tail, the cheeks and how it moves change. Nothing ever shrinks back.

| Stage | Name (12 chars max) | Pet day | Size (x the PetScale size) | Tail piece | Resting cheeks | Idle weights (day) |
|---|---|---|---|---|---|---|
| 1 | Newborn | 1 to 2 | 0.90 | 0.85 | as now | yawn 26, sit 24, look 20, wiggle 10, stretch 8, sneeze 8, scratch 4, wave 0 |
| 2 | Little one | 3 to 6 | 1.00 | 1.00 | as now | today's table |
| 3 | Scamp | 7 to 13 | 1.08 | 1.20 | +0.12 toward blush | today's, plus `spin` 10 |
| 4 | Big little | 14 to 29 | 1.15 | 1.35 | +0.12 | today's, plus `spin` 8 and its own move 8 |
| 5 | Old pal | 30 and up | 1.15 | 1.35 | +0.18 | as stage 4 |

- Size is a multiplier on `PetScale.world()`, the product clamped to PetScale's 1.6 (1.39 x 1.15 = 1.598, inside). It applies only where PetScale applies today; wherever the pet already eases to authored size (park gear, dash, care poses, focus, viewports, headshots) the stage stands down too. No pose data is re-cut.
- The tail piece scales about the `Tail` anchor, including a swapped tail (heart, bow). Ears are not scaled on either rig: piercings sit on them.
- "Sprout" is now "Scamp" and "Shining" is "Old pal": Sprout is the pot's word and Shine is the finish tab's.

**Newborn, both rigs.** Waddle roll x1.6, stride x0.85 (shorter, quicker steps). After every stroll it plops into a sit (the settle becomes a sit for 2 s). Blink twice as often, eyes at 0.85 between blinks (the sleepy read without swapping the player's chosen eyes). No wave yet. In the very first session only, and only with no hat worn: a chip of shell on the crown, the Companion `TopShell` at 0.45 scale on `HatCrown`, tilted 12 degrees; it falls off with one `asmr_flake_a` the first time the pet is petted or at the session's end.

**Bear.** Newborn: paws tucked (hand fold 0.2 at rest). Scamp: `spin`, one turn on the spot in 0.9 s with a 0.08 hop and `spin_whoosh` at 0.2. Big little's own move, **the belly pat**: sits, both paws to the tummy three times (hand fold 0.9 with a 0.12 bounce), pleased face, `bear_boop` at 0.25 on each pat, 1.8 s.

**Bunny.** Newborn: both ears flop out (ear pose -0.35 at rest); they stand at Little one. Scamp: `spin`, then one ear flops for 1 s after it. Big little's own move, **the binky**: two hops (0.14 then 0.20) with a quarter turn in the air on the second, ears thrown back 10 degrees, joy face, `snack_happy_squeak` at 0.25 on landing, 1.4 s.

**Old pal.** A slow glint, the only shiny thing: every 6 to 9 s three sparkles (the built-in `sparkles_main` the finds use, 0.10 studs, 0.6 s life) rise off the tail tip in the pet's secondary colour. Inside 40 studs only; none at `AliveBudget` 1 or more. The mine heart twinkles once with it (scale 1.15 and back, 0.3 s).

Guests (optional, free): give six of the cast a fixed stage 1 or 3 in `GuestCast` so the garden has small ones and bigger ones. No moment, no card.

### 1.3 The moment a pet grows

When: the equipped pet's stage is above its `seen`, on the first free garden roam after the arrival run. Not during onboarding, a hatch, focus, care, the deck, the dash, the park or a lead. One growth moment a join at most; another pet's waits until it is equipped. A veteran pet several stages ahead plays one moment, straight to its current stage. The server writes `seen` when the client reports the moment shown (idempotent).

The save-level "♥ Day {n}!" pop is skipped on a join that plays a growth moment; a milestone gift line still shows after the card closes.

| At (s) | Seen | Heard / felt |
|---|---|---|
| 0.0 | The pet stops and looks at the player, curious face; the mine heart pops | `pet_coo_1` at 0.3 |
| 0.4 to 1.6 | The existing stretch pose, slower: arms up and out, onto its toes, eyes shut for the middle third | `asmr_creak_long_a` at 0.45, pitched 1.15 |
| 1.6 to 1.75 | Held, perfectly still | silence |
| 1.75 | A cream puff (`PetPoof`, 8 puffs) covers the pet; under it the pet is rebuilt at the new size; 12 sparkles in its secondary colour | `asmr_pop_a` at 0.6; `tip_chime_1` at 0 and +7 semitones, 0.09 s apart, 0.3; one haptic tick, 40 ms at 0.6 |
| 1.9 to 2.6 | One reaction hop, joy face, then it looks itself over (a look beat at half length) | `pet_coo_2` at 0.3 |
| 2.6 | The card rises from the bottom | `screen_rise` at 0.2 |

The camera uses the moment lean (2.3). It never takes the camera away.

Reduced Motion: no stretch, no hop; a 0.4 s cross-fade to the new size, the chime, the card.

**The card** (the Days card's glass and colours; 320 px wide on a phone, bottom centre, above the dock):

- Before and after: two full-body 3D portraits on one ground line, the same pet and outfit, left at the old stage's size and right at the new, a small arrow between. Under each, its stage name.
- Title: `{name} grew!` (auto-shrinks; 24 characters with the longest name).
- Line: `Day {n} with you` (20).
- Stage line: `Now a {stage}` (22). Stage 5: `An old pal now. Still your baby.` (34)
- New trick line, stages 3 and 4 only: `New trick: {trick}` (26) with `the spin`, `the belly pat`, `the binky`.
- Button: `Aww!` (6). Closes itself after 8 s. Tap outside closes.

### 1.4 The Pets page

- **Pet card** (the Pets selector grid): under the name, five 8 px leaf pips, filled to the stage in the Days gold `#FFC14D`, empty in `#E9E1CC`.
- **Pinned pane:** `{stage} · Day {n}` (24), then `Next: {stage} on Day {day}` (30). At stage 5: `Old pal. Still your baby.` (26). No bar, no countdown.
- **Pet focus header:** with `grow` on, the Day chip shows the pet's own day. The Days card's stamps and milestones stay the save's and are titled "Days together".
- The hub's viewport pet stays at authored size (the pips carry the stage there).

### 1.5 Never

- Never shrink, regress, wilt or look sad for a missed day. There is no way to lose a stage.
- Never change the head-to-body shape, the face, the player's chosen eyes, colours, finish or outfit.
- Never sell or skip growth: no Stars, no Robux, no egg, no "grow now".
- Never a stat, Dash or deck advantage from a stage.
- Never more than one growth moment a join, never during onboarding or over a reveal.
- Never a timer to the next stage: the day number only.

**Size** M. **Risks:** scale near the 1.6 clamp against the park and care poses (check `COMPANION-SCALE-REVIEW.md`'s cases at 1.15); the tail scale under the two swap tails; a 2-day-old save's Bear draws 10% smaller once when the switch goes on (accepted: it is a newborn).

---

## 2. Cute moments batch 1 + the camera lean (M1)

Switch: Alive `moments` (`alive_moments`, `/alive moments on|off|clear`, flag `AliveMoments`). Missing = off on live, on on the beta. The camera lean rides the existing `petcam` switch and also needs `moments`.

Owner test command (beta and Studio): `/moment <name>` plays one now, ignoring the rates.

### 2.1 Rules for every moment

- One moment on a client at a time; 45 s between any two; each has its own cooldown too.
- Shape: about 2 s of set-up, the payoff, a 1 s hold, so a clip catches all of it.
- Only in the free garden roam, the pet within 20 studs and on screen. Never during an onboarding beat, the first session before the first petting, a hatch, a growth moment, focus, care, the dash, the park, a lead, a pending call or a held pet. The deck peeker is the one that runs on the deck.
- The player's own equipped pet only. Poses are client-side on the owner's screen (as `PetReactions`); zoomies alone is a server action everyone sees.
- Rates are tuning, in one table, never shown, never promised, no reward attached to any of them.
- Reduced Motion: the face and the sound only; no tumble, spin, lens drops or lean. `AliveBudget` 2: no particles.
- A moment stops cleanly the instant the player calls the pet, opens a menu or the deck, or walks more than 20 studs away.

### 2.2 The six

Picked because each is one pose sequence on levers `GardenPetVisual` already has, with parts and cues that exist.

| # | Moment | Trigger | Rate (internal) | Cooldown |
|---|---|---|---|---|
| 1 | Copycat | The player jumps 3 times inside 4 s, pet within 12 studs | Every time | 20 s |
| 2 | Sneeze tumble | An idle sneeze beat, by day | 1 in 2 sneezes; sneeze weight 5 to 8 while `moments` is on | 90 s |
| 3 | Shell helmet | Back in the garden after any egg's reveal closes | 1 in 10; the save's third hatch always | 10 min |
| 4 | Butterfly nose | The pet idle and standing within 14 studs of a flower patch | 1 in 5 idle slots there | 4 min |
| 5 | Zoomies | A snack finished, or back from a won deck round | 1 in 6 | 3 min |
| 6 | Deck peeker | The deck open in the garden | Once a session on open; then on chain 3+ and tier V | 8 s between reactions |

**1. Copycat.** Look: on each of the player's jumps the pet hops 0.15 s later (the reaction hop; heights 0.11, 0.14, 0.18 of scale), eyes on the player, pleased. On the third it over-rotates: pitch back 35 degrees in the air, lands on its bottom (the sit pose with a 12% squash), startled 0.4 s, then joy and one wave. Sound: `egg_tok_1`, `_2`, `_3` at 0.25 on its landings, `bear_boop` at 0.35 and a light haptic tick on the bottom-landing, `snack_happy_squeak` at 0.3 after. 3.2 s from the first jump.

**2. Sneeze tumble.** Look: a single cream fluff (one 0.14 stud ball, `#F4F1EA`, the seed fluff's look) drifts down over 1.2 s and lands on the nose; eyes cross toward it (each eye glances inward, `PetEyeGlance` with opposite signs per eye, 0.02); the existing sneeze pose, the snap at 70% throwing it back onto its bottom (the sit, 10% squash) while the fluff shoots 1.5 studs up and drifts off; startled, a head shake (yaw +-14 degrees, three damped swings), then content. 3.6 s. Sound: `snack_sniff` at 0.25 twice during the build-up (pitched 1.2, 1.35), the sneeze itself `pet_sneeze` (new, see Missing assets; until then `snack_happy_squeak` at 1.5 speed, 0.4), `bear_boop` at 0.3 on the sit, one light tick.

**3. Shell helmet.** Look: the top shell of the egg just hatched (`EggModels.Egg.TopShell`, that egg type's own texture, 0.62 of the pet's head width so it sits over the eyes) on the head. Hats and charms hide under it. The pet cannot see: it walks in short wrong turns (three 1.5 stud steps, a 40 to 90 degree turn each), bumps to a stop with a 6% squash, head tilts, paws out in front (hand fold 0.5). A tap on the pet knocks it off (the tap does not open pet focus that once): the shell pops 1.2 studs up, spins, lands, rocks twice and shrinks away after 1.5 s; the pet blinks, joy, one hop. Left alone for 20 s it shakes it off itself. Sound: `egg_tok_2` at 0.3 on each bump, `asmr_pop_b` at 0.5 and a medium tick on the knock-off, `egg_wobble` at 0.2 as the shell rocks, `pet_coo_2` after.

**4. Butterfly nose.** Look: one butterfly (GardenLife's own three-part butterfly and wing beat; at dusk its firefly glow) leaves the patch and lands on the pet's nose over 1.5 s. The pet freezes, eyes cross inward and go wide (eye 1.3), ears perked, for 1.6 s; the wings open and close twice. It lifts off; the pet follows three quick steps with paws raised, stops, watches it go, pleased. At dusk the firefly lights the pet's face (a PointLight, range 3, brightness 0.4, warm). 5 s. Sound: nearly silent on purpose: `pet_coo_1` at 0.2 on the landing (a tiny "oh"), `snack_happy_coo` at 0.25 as it leaves. No butterfly at `AliveBudget` 1 or more: the moment does not run.

**5. Zoomies.** Look: ears back, joy face; three laps of a 4 stud circle round the player at 11 studs a second, leaning 14 degrees into the turn, a dust puff (2 `PetPoof` puffs) every half lap; then a 1.2 stud skid with a 4-puff cloud, a flop flat on its tummy (body lowered, limbs out, eyes shut) for 1 s, and it pops back up. 5.5 s. Sound: footfalls as now at the scamper rate, `streak_whoosh` at 0.15 a lap, `spin_whoosh` at 0.3 on the skid, `bear_boop` at 0.3 on the flop, `snack_happy_squeak` on the pop-up; a light tick on the flop. This one is a server action (`zoomies`, the `comeRun` pattern) so every screen sees the same laps and the keep-out rules hold; if the circle has no safe ground it runs 2 laps of a 2.5 stud circle or not at all.

**6. Deck peeker.** Look: `PetPeek`'s 3D pet over the top edge of the handheld (a new host slot), only where the slot is 64 px or more (its own rule; landscape phones may not have it, then nothing shows). On open: paws on the edge, rises 0.25 s, looks down at the well. Chain 3: eyes wide, a gasp (mouth open). Tier V or chain 5: two claps (hands together twice, 0.12 s) and a hop. A lost round: droops, then perks up (the results peek's own motion). It never covers the well, the score or a button and takes no input. Sound: `pet_coo_1` at 0.2 on the first peek only; `snack_happy_squeak` at 0.25 on the claps, under the merge's own layers. Nothing else: the deck's audio owns the round.

If the architect sizes zoomies or the peeker above S, swap in **hiccup bubbles** (three hiccups, a 6% hop each, one soap bubble from GardenLife's emitter per hiccup, tap to pop with `asmr_pop_c` and a tick).

### 2.3 The camera

What exists stays as tuned (`PetCamera`: the camera moves, never turns, never zooms; share 0.35, cap 3 studs, drop 0.4, range 20, fade from 16). Two additions, both through the same spring and `CameraClamp` path:

**The moment lean.** While a moment or a growth moment plays: share 0.35 to 0.55, cap 3 to 4.5 studs, drop 0.4 to 0.7, and the field of view 70 to 66. In over 0.4 s, out over 0.6 s.

**The sit lean.** While the pet sits at the player's feet (`comeSit`) and the player is still: drop 0.4 to 0.9, so the pet at the feet is in the frame. In over 0.8 s.

**Not fighting the player.**

- Any camera input (drag, pinch, right stick, scroll, shift-lock turn) cancels both additions inside 0.2 s and keeps them off for the rest of that moment, or for 4 s at a sit.
- No lean addition while the player moves faster than 8 studs a second; it eases out as they speed up.
- The lean never changes the zoom distance, the camera's direction or the subject. First person: off. Past 20 studs: off. Reduced Motion: off.
- At most one field-of-view change at a time; the hatch, the paint wipe and the dash own it when they run.
- Motion check on a real phone before it ships: 60 s of walking with zoomies forced twice. Any swim, cut the share addition first and keep the drop.

### 2.4 Never

- Never a stated rate, a "rare moment" badge, a counter, a collection entry or a reward for seeing one.
- Never two at once, never over a card, a teach beat or a reveal, never while the player is steering the pet somewhere.
- Never block input (the helmet's one tap aside) or move the player.
- Never a moment on a guest or another player's pet in this batch.
- Never a share or capture prompt on these. Players clip them on their own.

**Size** M. **Proof:** `/moment` clips of all six on a phone, day and dusk, for my render review.

---

## 3. Rare-hatch party, Glimmer, share (R1)

Three switches, so each can ship alone:

| Piece | Switch | Missing means |
|---|---|---|
| The garden celebrates | `rare_hatch_party` (ConfigService, the `rare_hatch_say` pattern; `/rarehatch party on|off|clear`) | off on live, on on the beta |
| Glimmer | `DailyRack.on("glimmer")`, key `rack_glimmer` | off everywhere until Spencer's OK on the odds |
| Photo after a rare hatch | `rare_hatch_share` | off on live, on on the beta |

### 3.1 The garden celebrates

It rides the existing packet, queue, limits and audience (`HatchAnnounce`): same eligibility, the same 7 s hold so the hatcher's own reveal comes first, at most 6 a minute, players who never see odds never get it. The party adds a tier to the packet's word and nothing else to the wire. Everything below is local parts on each client.

| Word | Seen | Heard | Length |
|---|---|---|---|
| Rare | Today's burst, unchanged (24 stars over the hatcher) | silent, as now | 1 s |
| Epic | The burst, plus a **star fountain** over the hatcher: 40 stars rising 10 studs over 1.6 s in the tier's colour, visible across the garden; every pet within 60 studs of the viewer (their own, visitors', guests') turns to the hatcher and hops once, joy face, the hops rippling outward 0.05 s per 10 studs | From the hatcher's spot, 3D, to 120 studs: `reveal_shimmer` at 0.25 and `tip_chime_1` at +7 semitones, 0.2 | 2.5 s |
| Sparkle | Epic's, the fountain 60 stars and 14 studs in gold `#FFD66B`; the pets hop twice; 20 pale petals fall round each viewer (GardenLife's petal emitter) | Epic's plus `tip_chime_2` a fifth above, `cup_shine` at 0.2 | 3.5 s |
| Glimmer | Sparkle's, the fountain in three colours (3.3); one shooting star crosses the sky over the hatcher (the `scene` star, by day too, brighter); 40 petals; the pets hop, then wave | `garden_glimmer_bell` (new, see Missing assets; until then Sparkle's cues with `hatch_jackpot_calm` at 0.3) | 6 s |

- The hatcher's own pet does a spin and a wave on every viewer's screen.
- The viewer's camera is never touched. If the hatcher is off screen, nothing points to them: the chat line already says who.
- A viewer on the deck, in focus, in a reveal, in the dash, or in an onboarding beat gets the chat line only.
- Pets hop only if free (not held, cared for, racing, in a park or mid-moment). At most 12 pets react.
- No reward for bystanders. No sound stacks: one party voice at a time per client; a second inside 4 s drops its sound.
- Reduced Motion: the line and one chime; no fountain, petals or hops. `AliveBudget` 2: the line and the burst only.

### 3.2 Glimmer, with stated odds

**What it is.** A new tier above Sparkle and one item in it: the **Glimmer finish**, a Shine finish. Hatch it once, it is owned for good (`rack.paint.mats.glimmer`), and any of the player's pets can wear it from Dress up > Shine. A pet wearing it is a Glimmer pet. No new species (Spencer's "pass on new pets").

**Where and the odds.** In every Paint Egg, every day, until owned: **a flat 0.2% (1 in 500)**. Built like the Sparkle slot: Glimmer takes its flat share first, the Sparkle slot and the rows share the rest in their present proportions (each shown figure is the real figure, x 0.998, through `OddsText.precise`; the existing "Rounded" note covers it). Owned: the row leaves and the odds are today's again. No pity, no boost, no pass that changes it, the same for everyone. This is a new Paint pool version for the architect to cut. Other eggs do not have it.

**On the egg, before spending** (the Paint Egg's label and its tap-to-preview list):

- A last row with its own pill: pill `Glimmer` (7), name `Glimmer finish` (14), value `0.2%`. Tapping it previews the finish on the player's pet, as every row does.
- Under the list: `Glimmer: 0.2% in every Paint Egg, until you own it.` (51)
- The Paint Egg's "?" card gains: `Glimmer is the rarest finish: 1 in 500.` (39)
- Restricted players see their fixed next item, as now, and no Glimmer row.

**The hatch.** The crank, the roll-out and the cup are exactly every other egg's, with no tell: the machine does not know. The difference starts at the second crack.

| Beat | Rare today | Glimmer |
|---|---|---|
| Crack 2 leak light | the tier colour | cycles aqua, lilac, pale gold, 0.5 s a turn |
| Held breath | 0.15 s | 0.45 s, the egg at 1.15, the leak pulsing with a heartbeat tick (two light haptic ticks 0.2 s apart) |
| Burst | 80 ms flash, rays x3 for 0.3 s, 8 px shake | 120 ms flash, rays x3 for 0.6 s in the three colours, 24 shards, 12 px shake, a 400 ms haptic swell |
| Tag | `Rare!` | `GLIMMER!` (8) slammed with `tag_slam`, then the chip `Glimmer · 0.2%` |
| Sting (`HatchSting`) | 7-note climb | 9 notes (0, 2, 4, 7, 9, 12, 14, 16, 19), the last 0.23 s before the burst as now, resolve on three notes (24, 28, 31) 0.02, 0.08, 0.16 s after |
| Tier sound | `rarity_rare` | `rarity_glimmer` (new); until it exists: `rarity_rare` with `hatch_jackpot` at 0.6 and `reveal_shimmer` at 0.75 speed |

Reveal card: sticker `Glimmer!`, the pet turning slowly wearing it, description `One in five hundred. It glows a little in the dark.` (51), buttons `Wear it!` / `Later` as now. Reduced Motion: no shake, the flash at 40%, the light held on aqua.

**The line.** `🌟 {player} hatched a GLIMMER finish! (0.2%)` in `#9FF3E6`. New word `glimmer` in `HatchAnnounce.Words`, always eligible.

### 3.3 Looking rare from across the garden

The three Glimmer colours: aqua `#9FF3E6`, lilac `#C9B8FF`, pale gold `#FFE9A6`. Built from `PetMaterialCues` pieces only; the player's paint colours stay readable underneath.

| Layer | What | Seen from |
|---|---|---|
| Coat | The Satin rim shell (1.03x Body and Head, transparency 0.82), its colour drifting through the three colours over 8 s; the body keeps its own colour; by day the Metallic mirror shell at its high share so the real sky slides over it | 40 studs |
| Motes | One emitter at the body: rate 3, life 1.6 s, rising 1.2 studs a second, 0.12 studs fading to 0, the three colours, LightEmission 0.8 | 90 studs |
| Trail | While it moves over 1.6 studs a second: a ribbon at foot height, 0.5 studs wide to 0, 0.8 s long (1.2 s at a scamper), the three colours, 40% see-through at the pet to nothing | 90 studs |
| Night lantern | From dusk: a PointLight on the body, range 7, brightness 0.35, aqua. The pet lights the grass it stands on | the whole lawn |
| Mine heart | The owner's heart gets a rim in the drifting colour | owner only |

- Viewport previews (Dress up, the egg label, the reveal) get the coat's drift and eight still twinkle dots, as Glitter does; no mirror, no light.
- Past 40 studs: motes at rate 1.5, no mirror. `AliveBudget` 1: motes inside 20 studs only. Level 2: the trail only. At most three lanterns lit in view, the nearest.
- Reduced Motion: the coat held on aqua, no motes, the trail kept.
- Other "rare pets look rare" for this slice is this finish alone. A Sparkle finish (Pearl) keeps its own look; it gets no trail, so the top tier stays the only thing that leaves light behind it.

### 3.4 The photo after a rare hatch

For the hatcher only, after an Epic, Sparkle or Glimmer hatch (not Rare: too often), and never in the first session.

1. The reveal card gains a third, smaller pill: a camera glyph and `Photo` (5). No pulse, no badge, not the default focus.
2. Tap: the card and the HUD hide; in the garden the pet faces the camera, joy face, one wave, with a 16-star burst in the tier's colour; 0.5 s later a white flash (80 ms, 60%) and a shutter (`crank_click_2` at 0.5, pitched 1.6; a light tick). `CaptureService` takes the screenshot.
3. A small card shows the picture (the returned content id in an `ImageLabel`, 240 px wide) with three buttons: `Share` (5), `Save` (4), `Done` (4). Title: `Got it!` (7). Share opens Roblox's own share prompt (`PromptShareCapture`); Save opens Roblox's own save prompt (`PromptSaveCapturesToGallery`). Either way the card then reads `Done` only.
4. If the capture fails or the service refuses, the pill and card close quietly. No error words.

Rules: Roblox's prompts open only from the player's tap, once per hatch. Nothing is granted for taking, saving or sharing, and nothing counts shares toward anything. No words about other apps, no "post it", no hashtags, no creator codes. Analytics may count taps (photo, share, save), nothing else. Empty launch data.

API, from the engine reference today: `CaptureScreenshot(onCaptureReady)`, `TakeScreenshotCaptureAsync(onCaptureReady, captureParams)` (a `UICaptureMode` is in its sample), `PromptShareCapture(captureContent, launchData, onAccepted, onDenied)`, `PromptSaveCapturesToGallery(captures, resultCallback)`. Not confirmed there, for Opus to check with the docs skill before planning: whether a capture includes our own UI (so whether step 2 must hide it itself), and any age or policy limit on the share prompt. Roblox's own prompt decides who may share; we add no gate of our own beyond the audience rule.

### 3.5 Never

- Never a Glimmer chance that is not on the label, and never a different chance for anyone (no luck boost, pass, streak, event or "pity").
- Never a tell before the cup, and never a reveal over the crank.
- Never a guest, a mascot or an ad pet in Glimmer in the garden: only a player who hatched it. (Store art may show it once it exists; that is Spencer's listing call.)
- Never sell Glimmer directly, for Stars or Robux.
- Never move a bystander's camera or interrupt their deck round, reveal or onboarding for someone else's hatch.
- Never reward, count or nag about sharing; never mention anything off the platform; never auto-open a Roblox prompt.
- Never show the line or the party to players who do not see egg odds.

**Size** M (party), M (Glimmer: pool version, finish cues, hatch tier, copy), S (photo).

---

## Missing assets

All ours to make; none blocks a first build (fallbacks named above).

| Asset | For | How |
|---|---|---|
| `rarity_glimmer` (about 3.6 s: a two-octave harp rise, a 0.45 s gap, a three-bell chord, a glass shimmer tail) | 3.2 | A new variant in `scripts/synth_hatch_rarity.py`; Fable levels it against `rarity_rare` (1.0) |
| `garden_glimmer_bell` (about 2.5 s: one soft low bell and a high answer, long tail, sits under the garden music) | 3.1 | `scripts/synth_days_chime.py` pattern |
| `pet_sneeze` (about 0.35 s: a breath in, a tiny "chi") | 2.2 moment 2 | `scripts/synth_feeding_sfx.py` pattern, pitched per family like the coos |
| A before/after full-body pet portrait at two sizes on one ground line | 1.3 | Code only: two viewport pets; no art |

Nothing else is missing: no new mesh, texture or image in any of the three.

## Decisions for Spencer (default in bold, built that way)

1. Glimmer at **0.2% (1 in 500) in every Paint Egg**, no pity. The switch stays off until he says yes to the number.
2. Players who cannot roll random eggs: **no Glimmer on their fixed path** (the Sparkle slot's rule today). The other choice is to put it last on that path, so it is reachable without a roll.
3. The stage names: **Newborn, Little one, Scamp, Big little, Old pal**.
4. Pets owned before the switch count from the save's Day 1 (**nobody restarts**); only pets adopted after start as Newborns.
5. The photo pill shows after **Epic, Sparkle and Glimmer** hatches, not Rare.
