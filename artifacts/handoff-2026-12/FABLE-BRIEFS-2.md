# Fable briefs 2: the rest of the roadmap (2026-12-15)

Fable. Look, sound, copy and numbers; Opus plans and builds, the architect reviews. Beta first, each behind its own switch, default off on live. No AI art: everything below is existing meshes, parts, particles, UI frames, our own Blender work and our own synthesized audio (`scripts/synth_*.py`).

Covers the open rows of `ROADMAP.md`: the sprout pot, cute moments batch 2 with the wishing star and the golden guest, rare pets looking rare, pet slots and delete, level rewards and medals, and the three income pieces.

## The order, by player value for the effort

| Rank | Piece | Section | Size | Who it touches | Verdict |
|---|---|---|---|---|---|
| 1 | Wishing star | 1 | S | Everyone in the garden at night, once an hour | Build first. The star already crosses the sky; nothing looks at it |
| 2 | Cute moments 2a (deck peeker, hat gust, fountain splash) | 2 | S each | Every player, every session | Build |
| 3 | Rare pets look rare | 3 | S | Anyone wearing an Epic or Sparkle look, and everyone who sees them | Build. Glimmer's garden look is already built (R1); this is the ladder under it |
| 4 | Level rewards top-up, medals in the garden | 4 | S | Players past level 25 | **Mostly a duplicate.** Level rewards, gates, deck juice and medals at 25/50/75/99 are built and live. Only small gaps remain |
| 5 | Sprout pot v1 | 5 | L | Every graduated player, daily | The biggest return hook left, and the biggest build. Worth it, after 1 to 4 |
| 6 | Golden guest | 6 | S to M | About one session in seven | Build after the pot. Nice, not needed |
| 7 | Cute moments 2b (nap pile, follow the leader) | 2 | M each | Needs guests near the player | Build only if time is left. First to cut |
| 8 | Pet slots, goodbye, the Bunny | 7 | S (part A), M to L (part B) | Part A: everyone with two pals. Part B: nearly nobody today | **Part A mostly duplicates the Pets page and "your other pal as a guest".** Part B only exists to give the pal slot pass something to sell |
| 9 | Income: Hatch x3, pal slot, private servers | 8 | S, S, none | Payers. At 13 players a day that is nobody | Build dark. Low value until traffic. Default off |

Two items from my own living-garden table are cut as duplicates: **ball trouble** (pets already play the Bumble balls, `BumbleBallPets`) and **the present** (away finds, slice 9, is the pet bringing you something).

## What I checked in the tree (431b58c2)

| Thing | Where | What it means here |
|---|---|---|
| A shooting star runs once a night, the same for every client | `LifeSceneSim` (`Scene.Star`: hour seconds 3120 to 3360, 3 streaks 6 to 9 s apart, 0.7 s each), drawn by `LifeScene`, behind Alive `scene` | The wishing star is the pets' reaction and one find. No new sky work |
| Finds are per player, placed by the server | `Finds`, `FindsHost`, `FindsState`: 12 paid a day, at most 3 waiting, Smarts XP | The wish lands as an ordinary find. No new reward path, no new save field |
| Batch 1 shipped six moments; the deck peeker was swapped for hiccups | `PetMoments.Names`: copycat, sneeze, helmet, butterfly, zoomies, hiccups | The peeker is still owed. It leads batch 2 |
| Guests are a shared, seeded schedule; a slot's look can be overridden per client | `GuestSchedule`, `GuestDirector`, `GuestClient` (slice 13a's look override) | The golden guest is one special cast row the server puts in a slot. Follow the leader and the nap pile need a new movement override |
| The cast keeps rare, gated and weekly items out | `GuestCast` header and its spec | Guests never twinkle, so a player's rare look stands out |
| Glimmer's garden look is built | `PetMaterialCues` (`glimmer`: rim drift, motes, trail, night light, 3 lanterns at most) | Section 3 adds the two tiers under it and nothing to Glimmer |
| Tiers | `ColourCatalog.Tiers` (common, rare, epic, sparkle) and `TierRarity` (sparkle draws as gold "legendary"); finishes Jelly, Glassy, Glitter, Metallic, Frosted are epic, Pearl is sparkle; Angel Wings are legendary | "Rarest thing worn" is a lookup, already in the appearance every client has |
| Level rewards and medals are built and on for the beta and live | `Levels` (track, gates, medals, juice all shipped), `StatRewards`, `LevelGate`, `Medals` (25/50/75/99), `MedalEggs` (one Stat Egg a medal), `MedalView` (art uploaded, the medal moment) | Roadmap row "Level rewards, medals" is done apart from section 4's gaps |
| What a level brings today | Tricks at Heart 1 to 33; name pieces at 10, 25, 50 per stat; park perks to Jump 40; deck juice to Power 45; gated items to 35; showpieces at total 150 and 300 | Between 50 and 99 a stat brings two medals and nothing else |
| Medal badges | `Medals.Badges` all `nil` | Three Roblox badges are Spencer's to create |
| The Pets page | `CompanionsHub` (owned pets as cards, the Bunny as an adopt card: 7 stamps free, 400 Stars, or the night-one nest pal), `ConfirmDialog` for the paid adopt | There is no slot idea and no delete anywhere in `src` |
| Per-pet data is keyed by the catalogue id | `StatState`, `GrowState`, `WearableState`, `RackState`, `PalCard`, `MedalEggs` and four more | A second Bear cannot exist without a new id. See 7.3 |
| Dormant pet ids hold their save bits | `PetCatalog`: `puddle`, `wick`, `orbit` are in the collection and not active; the Bunny already lives in the old `blip` id with rig `bunny` | The same trick can host a twin pal. The architect must confirm no live save owns those bits |
| The store | `StoreCatalog` (2x Stars 299 R$, Supporter 99 R$, five Star packs), `StoreService` (server prompts, an id of 0 is listed but cannot be prompted), `PaidRandomPolicy` (fails closed) | New passes are two catalogue rows with id 0 until Spencer makes them |
| Eggs are bought through several actions | `rackEgg` (Paint, Outfit, Deck), `statEggBuy`, `nameEggBuy`, `toyBuy` and more in `init.server` | Hatch x3 v1 covers the `rackEgg` eggs only |
| `/unlockall` | `TestUnlock.apply`, beta and Studio, owner only | Every new collectible below names its line there |

Rules that hold in every section: every egg cranks at the machine before any reveal; never a countdown, a "last chance" or a sad pet; nothing is ever taken away without the player asking twice; never a reward for sharing or for anything off the platform; under-13s get no notifications; no free text anywhere (names stay `NameCatalog` pieces); guests stay unlabelled; the world stays matte, textured and real so the pets are the cute thing in it; new strings go in `UICopy` and through the localization export; each slice adds its `V3-TEST-PASS.md` row.

---

## 1. The wishing star

Switch: Alive `wish` (`alive_wish`, `/alive wish on|off|clear`, flag `AliveWish`). Missing = off on live, on on the beta and in Studio. It also needs `scene` (the star), the garden hour and finds. Off = today exactly: the star crosses and nobody notices.

Owner test command (beta and Studio): `/wish` plays it now. `/hour at 3110` already brings the real one.

### 1.1 What the player sees and hears

The star is the one that exists: three streaks in the middle of the night. Nothing about it changes.

| At | Seen | Heard / felt |
|---|---|---|
| Streak 1 | Every free pet within 60 studs of the viewer (their own, visitors', guests') stops, ears up, and turns its head to the star's bearing, eyes wide (eye 1.2). The viewer's own pet looks first; the rest follow 0.05 s per 10 studs | `tip_chime_1` at +12 semitones, 0.15, from the sky side (no position). Own pet: `pet_coo_1` at 0.25 |
| Between streaks | Heads follow the sky. Own pet sits | silence |
| Streak 2 | A rail line, once: `A wishing star! Make a wish.` | `reveal_shimmer` at 0.15 |
| Streak 3 | Own pet shuts its eyes for 1.0 s (the wish), then one small hop, joy face | `wish_twinkle` (new, see Missing assets; until then `tip_chime_2` at 0.2). One light haptic tick on the hop |
| +1.5 s | **A bit of the star lands.** One find sparkles into the grass 6 to 10 studs from the player, on their side of the pet, with a 0.4 s falling glint (12 studs of the star's own beam, shrunk to 0.1 wide). The pet looks at it | `asmr_pop_c` at 0.25 on landing |

The find is an ordinary find: the pet sniffs it out when the player walks near, the same pop, the same Smarts XP. Its tip line reads `A bit of star` in place of the usual word. It pays exactly what a find pays today, counts toward the day's 12, and waits like any find.

### 1.2 Numbers

- Once a garden night, so about once an hour of server time. The time is the star's own (`Scene.starTimes`).
- One star find per player per night, placed by the server (`FindsHost`) only for players in the garden (Mode "Room") at streak 3. If the player already has 3 finds waiting, the oldest is replaced. If they have had their 12 today, the find still lands and pays nothing but the pop (the finds rule today).
- At most 12 pets react on a client. Pets that are held, cared for, racing, in the park or mid-moment do not.
- A viewer on the deck, in focus, in a reveal, in the dash or in an onboarding beat gets nothing: no line, no find. They did not miss a reward they were told about.

### 1.3 Copy

| Where | Text | Limit |
|---|---|---|
| Rail line | `A wishing star! Make a wish.` | 30 |
| Find tip | `A bit of star` | 16 |
| Things to do row (if `things_to_do` lists night things) | `Watch for the wishing star at night` | 38 |

### 1.4 Never

- Never Stars, an item or anything with odds. It is a find, and finds are XP.
- Never announced ahead, never a timer to the next one, never a "you missed it".
- Never moves the camera. Never plays over a card, a reveal or the deck.
- Never more than one a night, and never a second find for the same night after a rejoin (the server keys it to the hour's number).

**Rides on:** `LifeSceneSim.starAt`, `PetLookAt`, `PetIdleBeats` (sit), `RareHatchParty`'s "pets within 60 studs react" pass, `FindsHost`, `NotificationRail`. **Size** S. **Reduced Motion:** heads turn, no hop, no falling glint. **`AliveBudget` 2:** own pet only.

---

## 2. Cute moments batch 2

Switch: Alive `moments2` (`alive_moments2`, `/alive moments2 on|off|clear`, flag `AliveMoments2`). Missing = off on live, on on the beta. Needs `moments`. `/moment <name>` plays any of them now.

Every rule of batch 1 holds (`FABLE-BRIEFS.md` 2.1 and 2.4): one moment at a time, 45 s between any two, the player's own pet, only in the free garden roam, rates are tuning and never shown, no reward, no capture prompt, clean stop on a call or a menu. The new names join `PetMoments.Names`, `Cooldown`, `Rate` and `Length`.

### 2.1 The three to build (2a)

| # | Moment | Trigger | Rate (internal) | Cooldown | Length |
|---|---|---|---|---|---|
| 7 | Deck peeker | The deck open in the garden | Once a session on open; then on chain 3+ and tier V | 8 s between reactions | while the deck is open |
| 8 | Hat gust | A wind gust of strength 0.6 or more passes an idle pet that wears a Hat | 1 in 4 such gusts | 6 min | 4.5 s |
| 9 | Fountain splash | The pet idle within 6 studs of the fountain's rim, by day | 1 in 5 idle slots there | 8 min | 4.2 s |

**7. Deck peeker.** Exactly as written in `FABLE-BRIEFS.md` 2.2 #6: `PetPeek`'s 3D pet over the top edge of the handheld in a new host slot, only where the slot is 64 px or more, never over the well, the score or a button, taking no input. Paws on the edge, a gasp at chain 3, two claps and a hop at tier V or chain 5, a droop then a perk-up on a lost round. `pet_coo_1` at 0.2 on the first peek, `snack_happy_squeak` at 0.25 on the claps. The pet is beside the handheld, never in it.

**8. Hat gust.** Look: as the gust's front reaches the pet, its hat lifts off (a local copy of the hat's pieces; the worn one hides) and tumbles 1.5 studs downwind over 0.9 s with two small bounces. The pet is startled for 0.3 s, paws up, then takes three quick steps after it (inside the 1.5 stud local wander), bends, and puts it back on **crooked, tilted 14 degrees**. It stays crooked for 20 s, then the pet pats it straight (hand fold 0.8 once). Sound: the wind as it is; `spin_whoosh` at 0.2 on the lift, `egg_tok_1` at 0.2 on each bounce, `bear_boop` at 0.25 as it goes back on, `pet_coo_2` at 0.3. No tick. Hats that hide under something else (the shell helmet) and pets with no Hat: the moment does not run. The hat is never lost, never changes, never lands out of reach.

**9. Fountain splash.** I wrote "belly flop" in the design. The water is keep-out ground, so the pet stays on the rim instead. Look: the pet leans over the rim and looks down at itself (the look beat, pitched 20 degrees), head tilted. One droplet arcs from the jet and lands on its nose (a 0.12 stud ball, the water's colour, 0.6 s). Eyes cross, startled; it shakes its head (yaw 14 degrees, three damped swings, the sneeze moment's shake) throwing ten droplets (0.06 studs, 0.5 s). Two drops land on the lens: two round UI drops, 28 and 18 px, top right, sliding 40 px down as they fade over 0.8 s. Then pleased, one hop. Sound: `snack_sniff` at 0.2 as it leans, `asmr_pop_c` at 0.3 on the nose, `fountain_shake` (new; until then `egg_wobble` at 0.3, speed 1.6), one light tick on the shake. Reduced Motion: no lens drops, no shake; the droplet and the face.

### 2.2 The two to build only if time is left (2b)

Both need one new thing first: a short per-client **movement** override on a guest slot (today `GuestClient` overrides a look, not a place), eased back to the schedule over 1.5 s. Only the viewer sees it; the shared schedule is not touched. If the architect sizes that override above S, cut both.

| # | Moment | Trigger | Rate | Cooldown | Length |
|---|---|---|---|---|---|
| 10 | Follow the leader | By day, the player walks for 6 s with their pet following and 2 or more awake guests within 12 studs | Once a session | the session | 10 s |
| 11 | Nap pile | At night, the player stands still for 6 s within 10 studs of a sleeping guest | Once a night | the night | until the player moves |

**10. Follow the leader.** Up to three guests fall in behind the player's pet, 1.6 studs apart, in step. If the player jumps, the line hops in a ripple, 0.15 s apart, front to back. After 10 s, or when the player stops, they look at each other, wave once and wander off. Sound: footfalls as now, `pet_coo_1` at 0.2 from the last in line as it joins. Never more than three; never a guest that is leaving, napping or kept shy (`shy` rows).

**11. Nap pile.** The player's pet walks to the sleeping guest (a `comeSit` whose target is 1.2 studs beside the guest's rest spot), yawns, and naps leaning on it. Guests asleep within 8 studs breathe in turn (a 3% squash, 2.4 s apart), and each snore is a tiny `pet_snore` (new; until then no sound) at 0.12, heard inside 20 studs, never two at once. It ends when the player walks 12 studs away or calls: the pet stretches and comes, the guest sleeps on. Never wakes or moves a guest.

### 2.3 Never

Batch 1's list, plus: never take a hat off a pet for good or leave it crooked across a rejoin; never put the pet in water; never pull a guest more than 12 studs from its scheduled place; never a parade or a pile during the first session.

**Rides on:** `PetMoments`, `MomentsClient`, `GardenMoments` (holds), `Wind` (gust numbers), `AeroFountain`, `PetPeek`, `GuestClient`, `GardenCome`. **Size** S each for 7 to 9 (M together), M each for 10 and 11. **Proof:** `/moment` clips of each on a phone, day and night, for my render review.

---

## 3. Rare pets look rare across the garden

Switch: Alive `rarelook` (`alive_rarelook`, `/alive rarelook on|off|clear`, flag `AliveRareLook`). Missing = off on live, on on the beta. Off = today: Glimmer's built look still runs under its own switch.

### 3.1 The idea

One ladder, read from the **rarest thing the pet is wearing right now**: its finish, its two colours, its outfit pieces. Not what the player owns. Take a Pearl finish off and the twinkle goes with it. The top rung is already built; this adds the two under it and keeps them plainly weaker, so Glimmer stays the only thing that leaves light behind it or lights the grass.

| Rarest worn | Signal | Seen from | Cost |
|---|---|---|---|
| Common, Rare | Nothing. Colour and outfit are the look | | none |
| Epic (Jelly, Glassy, Glitter, Metallic, Frosted, an epic colour or piece) | **A catch-light.** One sparkle (the built-in `sparkles_main`, 0.10 studs, 0.5 s) on the head or shoulder every 5 to 7 s, in the Epic pill's colour | 40 studs | 1 particle per 6 s |
| Sparkle (Pearl, a sparkle colour, Angel Wings) | **Gold twinkles and star steps.** Two sparkles every 3 to 4 s on the body in gold `#FFD66B`; and each time the pet lands from a hop or stops after a walk, three gold sparkles at its feet (0.08 studs, 0.4 s, spread 0.6 studs) | 60 studs | about 1 particle a second while moving |
| Glimmer | As built: coat drift, rising motes, the trail, the night lantern | 90 studs, the whole lawn at night | as built |

The Epic colour is the tier pill's own (`DailyRack`'s epic pill; Opus reads it, I do not restate the hex). All of it is silent: a sound on every rare pet would be noise in a full garden.

**The plate gem.** On every pet's name plate, inside 20 studs: a 6 px round gem left of the name in the tier's colour, for Epic and up (Glimmer's cycles its three colours over 8 s). No word, no number. This is the signal that survives every budget level and Reduced Motion.

**The inspect card.** One line under the look rows: `Rarest: {item} · {tier}` (36), for example `Rarest: Pearl finish · Sparkle`. No odds on another player's card: odds live on the egg.

### 3.2 Phones and `AliveBudget`

- No emitter runs at a rate. Each pet has one emitter with `Rate` 0 and the client calls `Emit(n)` on a timer, so a still pet out of range costs nothing.
- At most **6** twinkling pets in view (Epic and Sparkle together), the nearest first. Glimmer's cap of 3 lanterns stands and is separate.
- Nothing past the "seen from" range. Nothing for a pet off screen.
- `AliveBudget` 1: Sparkle only, inside 20 studs; no Epic catch-light. Level 2: none (Glimmer keeps its trail, as built). The plate gem stays at every level.
- Reduced Motion: the gem only.
- No lights, no beams, no trails, no shells below Glimmer. No extra parts: the emitter sits on the body piece the finish cues already use.
- Viewports (Dress up, cards, the hub) get nothing new.

### 3.3 Never

- Never a signal for something owned but not worn, and never one for a level, a pass or a purchase: the look comes from eggs.
- Never brighter, longer or further than the rung above it. Sparkle never gets a trail or a light.
- Never on a guest. The cast wears common things on purpose.
- Never a sound, a server line or a HUD badge for walking past a rare pet.
- Never an odds figure outside the egg's own label.
- The Old pal glint (G2) is age, not rarity. It keeps its own timer and counts toward the cap of 6.

**Rides on:** `PetMaterialCues` (the `syncGlimmer` world pass and its distance sort), the appearance token every client already has, `ColourCatalog.TierRarity`, `WearableCatalog` rarity, the name plate (`PetNameText`, `PetMineMarker`), `PetInspect`. **Size** S. **Proof:** three pets on one lawn (Epic, Sparkle, Glimmer) at 10, 40 and 80 studs, day and night, on a phone.

---

## 4. Level rewards and medals

**Said plainly: this roadmap row is mostly built and live.** `Levels` ships track, gates, medals and juice; the stats panel shows "next at"; medals at 25, 50, 75 and 99 exist with uploaded art, a medal moment and a free Stat Egg each; the inspect card has a Marks row. `TODO.md`'s v3 list still shows them unticked and should be corrected. Do not rebuild any of it.

What is left is four small gaps. One switch for 4.1 to 4.3: `levels_topup` (ConfigService, the `levels_matter` pattern; `/levels topup on|off|clear`). Missing = off on live, on on the beta. Off = today.

### 4.1 Something between 50 and 99

Today a stat brings nothing but two medals after level 50. Add two free name pieces per stat, at the medal levels, so the medal moment has a second line. Name pieces are text from our own list (no free text), need no art, and already join `/unlockall`.

| Stat | Level 75 | Level 99 |
|---|---|---|
| Heart | Darling | Starheart |
| Power | Boulder | Titan |
| Energy | Dynamo | Supernova |
| Jump | Skyhop | Cloudleap |
| Speed | Whoosh | Comet |
| Smarts | Genius | Wizard |

Each is a `NameCatalog` piece, `lane="stat"`, 10 characters or fewer. Opus checks the 40 existing ids for a clash and tells me; I will swap the word. They show in the reward guide and the medal moment through `StatRewards` with no new copy (`stats.reward.name`).

### 4.2 The medal on the pet

A pet's best medal shows on its name plate, right of the name, inside 20 studs: `MedalView` at 14 px, the stat's colour. Own pet and others'. One medal only, the highest tier (ties: panel order). No medal below level 25. It sits opposite section 3's gem (gem left, medal right, the Day chip stays where it is). On a phone, if the plate would be wider than 180 px the medal drops first, then the gem.

### 4.3 Level 99 is said out loud

When any stat of a pet first reaches 99, after the owner's own medal moment closes:

- Chat line to the server, the `HatchAnnounce` queue and limits: `🌸 {player}'s {species} reached {stat} 99!` in the stat's colour. Species, not the pet's name. Example: `🌸 Sam's Bunny reached Jump 99!` (48 with a 20-character player name).
- Every free pet within 60 studs turns and hops once (R1's Epic reaction, no fountain).
- Sound: `tip_chime_1` and `tip_chime_2` a fifth apart at 0.2, from the pet.
- Viewers on the deck, in a reveal or in onboarding get the line only.

Six a pet at most, ever. No reward for bystanders.

### 4.4 Roblox badges (Spencer creates; code is ready)

`Medals.Badges` has three empty ids and awards the first medal of a tier on the account. Full bloom (75) has none by design. See "Decisions for Spencer" for the three badges to create.

### 4.5 Not in this round

- **Champion Capes at 99.** They need new Back meshes for both rigs and a twirl. That is an art lane of its own (Blender, ours), not a top-up. Hold.
- **A deck sticker at 25.** The old plan listed one. Nothing is missing without it; skip.
- The three stats-panel and dialog bugs on the roadmap's polish list are Opus's and need no brief.

### 4.6 Never

- Never gate anything that was on sale before a gate existed, and never raise a shipped level (the standing `LevelGate` rule).
- Never a stat edge over another player from a medal, a name or a plate mark.
- Never sell levels, XP or a medal. Never a paid skip.
- Never say a level out loud below 99: the chat stays quiet.

**Rides on:** `NameCatalog`, `StatRewards`, `Medals`, `MedalView`, `HatchAnnounceHost`, the name plate. **Size** S.

---

## 5. Sprout pot v1

Switch: Alive `sprout` (`alive_sprout`, `/alive sprout on|off|clear`, flag `AliveSprout`). Missing = off on live, on on the beta and in Studio. Off = no pot in the world, no save write, no seed anywhere. (The living-garden table called it `garden_sprout`; the Alive pattern is the one every recent slice uses.)

Owner test commands (beta and Studio): `/pot seeds <n>`, `/pot ripe`, `/pot golden`, `/pot clear`.

The rule first: **the pet is the gardener, and the nest's rules hold.** It grows on the server's clock, online or off. No skip of any kind, for Stars or Robux. A ripe fruit waits for ever; nothing wilts, nothing is lost, the pet is never sad about it.

### 5.1 The pot

- One clay pot per player, 1.4 studs across and 1.1 high, beside the Sleepy Nest: 3.4 studs along the nest's right, turned to the plaza. Opus probes the spot the way the nest's was probed; pets keep 1.3 studs off its middle.
- Like the nest, it is drawn on the owner's client only. Other players do not see it in v1.
- Look: real terracotta (matte, a slightly rough normal, a chipped rim, a darker water line), dark crumbly soil, matte leaves with a visible vein. **The fruit is the only glossy thing.** No glow, no outline, no bounce when idle. It should look like something from a real garden shed that a cartoon baby is looking after.
- It appears for graduated saves only (after "You're all set!"), never in the first session.

### 5.2 Seeds

Seeds are one plain item, a count on the save, 5 held at most. Not a wallet: they are never shown in the HUD, never sold, never bought, never traded.

| Where a seed comes from | How many | Why it needs no odds |
|---|---|---|
| The first time the pot appears | 2 | A gift |
| The first finished Pocket Deck round of a game day (30 s or more, score above 0; win or lose) | 1 | Fixed |
| An away find after 8 hours or more | 1, in the bundle | Fixed |
| Every 4th paid find of a game day | 1 (so 3 a day at most) | Fixed count |

At 5 held, a new seed is not granted and nothing is said. The most a day can bring is 5.

A seed reveal is small: the seed (a 0.2 stud teardrop, matte brown, one pale stripe) pops out of the results list or the find with `asmr_pop_c` at 0.3 and the line `+1 seed`.

### 5.3 Planting: the player picks the clock

Tap the empty pot: a small card with three rows. The seed is the same; the choice is how long to wait.

| Row | Name | Time | Fruit (existing `GardenFruit` variety) | Stat XP | Stars |
|---|---|---|---|---|---|
| 1 | Quick berry | 20 minutes | berry | Heart 2 + Speed 4 | 1 |
| 2 | Slow pear | 4 hours | pear | Heart 2 + Jump 10 | 2 |
| 3 | Night fruit | 8 hours (the nest's clock) | sunset | Heart 2 + Power 20 | 3 |
| | Golden fruit: **every 5th night fruit**, counted on the save | 8 hours | golden | Heart 2 + Energy 30 | 5 |

- XP is plain XP under `GardenFruit`'s rules: no Bonus XP, no Stat Snack boost.
- Stars from the pot: 8 a game day at most, and the 2x Stars pass never applies (the nest's rule). Past the cap the fruit still pays its XP.
- The golden fruit is a fixed count, not a chance, so it has no odds to state. Five small leaf marks pressed into the pot's rim fill as night fruits are picked; the fifth is gold. Nothing else on screen counts it.

**The planting, about 4 s** (owner's screen, the pet held by the server as in `Moments.Hold`):

| At (s) | Seen | Heard / felt |
|---|---|---|
| 0.0 | The pet trots to the pot and looks in | `pet_coo_1` at 0.25 |
| 0.5 to 1.7 | It digs: three scratch beats at the soil, a small brown puff each (`PetPoof`, 2 puffs, tinted soil brown) | `pot_dig` x3 (new; until then `asmr_flake_a` at 0.35), a light tick each |
| 1.7 | The seed drops in from its paws | `egg_tok_1` at 0.2 |
| 2.0 to 3.0 | Two pats on the soil (both hands down, a 4% squash) | `pot_pat` x2 (new; until then `bear_boop` at 0.3, speed 0.8), a light tick each |
| 3.2 | It looks up at the player, pleased; a 2 px green tip shows in the soil | `pet_coo_2` at 0.3 |

### 5.4 Growing

Five looks, by share of the time. Swapping is a 0.4 s grow-in with one soft `asmr_creak_long_a` at 0.25, pitched 1.3, only if the player is within 20 studs.

| Share | Look |
|---|---|
| 0 to 10% | A mound of dark soil, the green tip |
| 10 to 40% | Two seed leaves on a 0.3 stud stem |
| 40 to 75% | A 0.8 stud stem, four leaves, leaning a little with the wind (`Wind`, the same gusts as the trees) |
| 75 to 100% | A bud, then a small flower in the fruit's colour |
| Ripe | The fruit hangs from the stem, glossy, 0.45 studs, swaying slightly |

**Watering.** While the plant is growing and the player's pet roams within 6 studs of the pot, at most once every 10 minutes: it trots over, tips a curled leaf (one green part, 0.3 studs) over the soil, five droplets fall, the soil darkens for 30 s, and it trots off. `pot_trickle` (new; until then no sound), 0.25. This is only charm: it changes no time and no reward, and a plant that is never watered grows the same.

**Ripe.** If the player is in the garden, the pet goes and waits beside the pot, looking from the fruit to the player. A rail line, once: `{name}'s berry is ripe!`. The comeback chip and the "Coming up" strip may show the pot as one more candidate (`Pear ripe in 3 h`), under the nest in priority. No ping in v1: see 5.7.

### 5.5 Picking

Tap the ripe pot. About 8 s with the eating:

| At (s) | Seen | Heard / felt |
|---|---|---|
| 0.0 | The pet grips the fruit with both paws | `snack_sniff` at 0.2 |
| 0.3 to 1.5 | Three tugs, leaning back 10, 15 then 22 degrees; the stem bends with each | `asmr_creak_long_a` at 0.3, rising a semitone a tug; a light tick each |
| 1.5 | The fruit comes off; the pet sits down with a bump, fruit in its lap; the stem springs back and shivers | `asmr_pop_a` at 0.6 and a medium tick (40 ms at 0.6) |
| 1.8 to 6.8 | The five-bite snack that exists, unchanged | as now |
| 7.0 | The XP ticket and the Stars pop, as a fruit pays today | as now |
| 7.5 | The plant shrinks into the soil; the pot is empty | `asmr_flake_a` at 0.2 |

**The golden fruit** adds: the fruit is gold with one slow glint; on the pop, a 16-star burst in gold and the pet's Big little move if it has one, else two hops; and after the eating, the rare-hatch party's **Epic** garden reaction (pets within 60 studs turn and hop once) with the chat line `🍊 {player}'s pal grew a golden fruit!` through the `HatchAnnounce` queue. No odds in the line: there are none.

The pet that plants and picks is the pet out with the player. Its day, its stats.

### 5.6 Copy

| Where | Text | Limit |
|---|---|---|
| Pot prompt, empty | `Plant a seed` | 14 |
| Pot prompt, growing | `Look` | 6 |
| Pot prompt, ripe | `Pick it!` | 10 |
| Card title | `Sprout pot` | 12 |
| Card line, has seeds | `Seeds: {n}. How long shall it grow?` | 38 |
| Row 1 / 2 / 3 | `Quick berry · 20 min` / `Slow pear · 4 hours` / `Night fruit · 8 hours` | 24 |
| Row value | `+{xp} {stat} · {stars} ★` | 20 |
| Card line, no seeds | `No seeds yet. Play a round on your Pocket Deck to find one.` | 60 |
| Card line, growing | `{fruit} · ripe in {time}` | 30 |
| Card foot | `It grows while you are away. It waits for you.` | 48 |
| Rim marks, under the card | `Every 5th night fruit is golden.` | 34 |
| Rail, ripe | `{name}'s {fruit} is ripe!` | 36 |
| Seed pop | `+1 seed` | 8 |
| First-time teach line | `{name} wants to plant something. Tap the pot!` | 48 |
| Info card ("?") | `Seeds come from your first round each day, from finds, and from long naps away.` | 80 |

### 5.7 Never

- Never a skip, a speed-up, a fertiliser or a second pot for Stars or Robux. Never sell a seed.
- Never wilt, rot, shrink, time out or get stolen. Never a sad or hungry pet beside it.
- Never a notification in v1. If pings later carry "your fruit is ripe", it goes through slice 8's age rule (never under-13s) and Spencer's Creator Hub template.
- Never a random reward. The golden fruit is a count.
- Never a countdown that tells the player to hurry. A time until ripe is information, as on the nest.
- Never glossy, glowing or cartoon-outlined pot, soil or leaves.
- Never blocks the nest's prompt or its trail. Never in the first session.
- Never pays through the 2x pass, never pays more than 8 Stars a day.

### 5.8 Save and build notes for the architect

- One optional, tolerant field on the hatching save, the nest's pattern (never in `valid()`, fails closed, unknown keys kept): `pot = {v=1, seeds=<0..5>, kind=<"quick"|"slow"|"night">, at=<unix s planted>, nights=<night fruits picked>, day=<game day>, paid=<Stars paid that day>, op, receipt}`.
- A bad `at`, or one more than a day ahead, reads as ripe now (kind to the player, and it pays once). A bad `seeds` reads 0. A bad `nights` reads 0.
- Plant and pick are two server writes with an op id each; the pick pays inside the write.
- `/unlockall` sets `seeds` to 5.
- Analytics: planted (kind), picked (kind, hours waited past ripe), seed source. Check the custom event name cap first (growth plan row 2).

**Rides on:** `Nest` / `NestState` / `NestClient` (clock, save pattern, per-owner drawing), `GardenFruit` and `SnackEating` (fruit models, the five bites, XP rules), `FruitHost` (paying XP), `FindsState`, `AwayState`, the deck's round-end hook, `PetMoments` holds, `PetPoof`, `Wind`, `ComeBack`, `TomorrowStrip`, `HatchAnnounceHost`. **Size** L. **Risks:** the pot's spot against the nest's keep-out and the egg station; the pet hold during planting against a call or a lead; one more save field written at round end (the growth plan wants fewer writes: fold the seed into the round's own write).

---

## 6. The golden guest

Switch: `guests_golden` (ConfigService, read by `GuestDirector`; `/guests golden on|off|clear|now`). Missing = off on live, on on the beta. Needs `guests`.

### 6.1 What the player sees and hears

Now and then, one extra-special regular trots in through the gate: a Bunny in warm gold. It is still made only of things from our eggs, and it behaves like a guest: it strolls, sits, sniffs the player's pet. It stays 2 minutes, then waves and trots out.

- **Look.** Main colour the catalogue's nearest to honey gold `#F0B429`, secondary cream, the **Metallic** finish so the real sky slides over it by day (our mirror shell, no painted gold), the Golden Flower Crown. Section 3's Sparkle twinkles (gold, two every 3 to 4 s) and star steps. No trail, no light: Glimmer keeps those. It never wears Glimmer.
- **Name.** Two `NameCatalog` pieces; I want "Honey" + "Bun" or the nearest that exist. Opus lists the candidates, I pick.
- **Arrival.** A chat line through the `HatchAnnounce` queue: `✨ A golden guest is visiting the garden!` in `#FFD66B`. `garden_golden_bell` (new; until then `tip_chime_1` and `tip_chime_2` at 0.2) once, from the gate, heard to 120 studs. Free pets within 40 studs of the gate look that way.
- **Saying hello.** Tap it: its card (name, what it wears and which egg each thing comes from, as every guest card) with `Say hello`. The player's pet waves; the golden guest spins once and bows (the sit pose for 0.6 s, head down 20 degrees). The first hello ever gives the name piece **Golden**, with a small reveal card: `You met the golden guest!` and `New name piece: Golden`. Later hellos are just hellos.
- **Photo.** Its card also has R1's small `Photo` pill, with R1's rules: the player's tap only, no reward, nothing counted.
- **Leaving.** At 2 minutes it waves at the nearest player and trots out. No line.

### 6.2 Numbers, and why there are no odds

Spencer's answer to Q7 was no stated odds. A 1 in 200 roll would also mean almost nobody ever sees it at 13 players a day. So it is a schedule, not a roll:

- Each save has **one golden day in every 7 Days-together days**, fixed by a hash of the user id and the week number (`floor((days.n - 1) / 7)`). Days 1 and 2 are never golden.
- On a golden day, the first time that player has been in the garden for 3 minutes, the server brings the golden guest in at the next guest swap. Everyone in the server sees it and can say hello, whoever's day it is.
- At most one visit per server per hour, and one per save per game day. A player on the deck or in a menu when it comes simply meets it another week: nothing is said.
- Nothing is promised anywhere, so nothing is missed.

### 6.3 Copy

| Where | Text | Limit |
|---|---|---|
| Chat line | `✨ A golden guest is visiting the garden!` | 44 |
| Reveal title | `You met the golden guest!` | 28 |
| Reveal line | `New name piece: Golden` | 26 |
| Button | `Aww!` | 6 |

### 6.4 Never

- Never odds, a "rare visitor" counter, a Book stamp that moves a Book page's total, Stars, or an item with a use.
- Never a notification that it is here, never a timer on its stay, never a "you missed it".
- Never sold, summoned or lured with anything. Never a pass that makes it come more.
- Never Glimmer, never a look that cannot be hatched, never a fake player.
- Never a capture prompt that opens by itself.

**Rides on:** `GuestCast` (one special row outside the regulars and their spec's lists), `GuestDirector`, `GuestSchedule`, `PetInspect`'s guest card, `HatchAnnounceHost`, `RarePhoto`, `NameState`, `DaysState`. `/unlockall` already grants every name piece, so Golden joins it with no change. **Size** S to M.

---

## 7. Pet slots, goodbye, and the Bunny

**Said plainly: with two pals and "pass on new pets", most of this row is already there.** The Pets page lists the Bear and the Bunny and lets the player switch; slice 13a puts the other pal in the garden as a guest. There is nothing to put in a third slot, so a "slots" screen would be the same page with empty boxes. I split the row in two and recommend building only part A now.

### 7.1 Part A (S): say where each pal is, and a safe goodbye

Switch: `pal_page` (ConfigService; `/pals page on|off|clear`). Missing = off on live, on on the beta.

**The Pets page.** Each owned pal's card gets one chip under the name:

| Chip | When | Limit |
|---|---|---|
| `With you` | The pal that follows | 10 |
| `In the garden` | The other pal, while 13a shows it as a guest | 14 |
| `Resting` | The other pal when 13a is off or it has no guest slot | 10 |

The pane button for a pal that is not out reads `Bring along` (12) in place of today's follow word. Header line: `Your pals` (10). Nothing else moves.

**The Bunny in slots.** No change to how she is earned: 7 stamps free, 400 Stars, or the night-one nest egg. Her adopt card is the second card, as today. That is "the Bunny in slots". Nothing to build.

**Goodbye (safe delete).** There is no hard delete in v1. `TestUnlock`'s own header says why: undoing a pal means its wardrobe, worn picks, name pieces, stats and bond across every write since, and that is not cheap to do safely. So goodbye hides the pal and keeps every byte.

- Where: the pane of a pal that is **not** with you, a small text button under the stats: `Say goodbye` (12). Never on the pal that is out, never when it is the only pal, never while its egg is in the nest, never in the first session, never during onboarding.
- Step 1, `ConfirmDialog`, tone "care": title `Say goodbye to {name}?` (34), line `{name} will go and live in the garden. You can bring them back any time.` (76), buttons `Not now` (8, the default focus) and `Say goodbye` (12).
- Step 2: the yes is a **hold** for 1.5 s (a ring fills round the button; releasing early cancels). No typing. With a gamepad, the press that opened the dialog never counts toward the hold (the open bug on the roadmap).
- What happens: in the garden the pal looks at the player, waves, and trots out through the gate at the guests' trot. `pet_coo_2` at 0.3, then `tip_chime_1` one octave down at 0.2. No sad face, no tears, no rain. The card on the Pets page becomes a quiet outline: `{name} is in the garden` (30) with one button, `Welcome back` (12).
- `Welcome back` is free, instant, and for ever. The pal trots back in with the arrival run; everything it had is exactly as it was: name, colours, outfit, closet, stats, medals, day, stage.
- While it is away it still counts its days (G2's rule: no pal is ever behind) and still shows as a guest if 13a is on.
- Save: one optional tolerant field, `gone = {v=1, pets = {[petId] = true}}`. A bad field reads as nobody gone. The server refuses a goodbye that would leave no pal, and refuses it for the equipped pal. Idempotent.

**Never:** never delete data; never the last pal; never a timer on the way back; never a cost to return; never a guilt line ("{name} will miss you"); never offer goodbye as a way to get anything; never free text to confirm.

**Rides on:** `CompanionsHub`, `ConfirmDialog`, `GuestClient` (13a), `GardenCome` (the arrival run), the guests' departure trot. **Size** S.

### 7.2 Part B (M to L, default off): a third and fourth pal

Switch: `pal_slots` (ConfigService; `/pals slots on|off|clear`). Missing = **off everywhere**, the beta included, until Spencer answers decision 6. It exists so the pal slot pass (8.2) has something real to sell.

**What it is.** Two more pals, each a Bear or a Bunny of the player's choice: a twin to raise from a Newborn, with its own name, colours, outfit, stats and days. No new species, so it does not break "pass on new pets". No roll, so no odds: the player picks.

| Slot | Pal | How it opens |
|---|---|---|
| 1 | The Bear | The first hatch, as today |
| 2 | The Bunny | As today |
| 3 | A Bear or a Bunny | 400 Stars, the Bunny's fixed adopt price, from Days together 7 |
| 4 | A Bear or a Bunny | The pal slot pass; its first hatch is free |

**How a new pal arrives.** From the empty card: `Hatch a new pal` (16). A picker shows the two species as turning 3D portraits, `Bear` / `Bunny`, with `Choose` (8). Then the paid confirm for slot 3 (`ConfirmDialog`, tone "spend", as the Bunny's). Then the player is walked to the machine: **the Pal Egg cranks and emerges like every egg**, and the existing arrival hatch plays (`PetArrivalHatch`). The new pal is a Newborn on its own Day 1 and goes straight to the name screen. An empty slot is shown only when the player can fill it; a locked slot 4 is not shown to players without the pass (see 8).

**Replacing a pal.** With part B on, a pal that has said goodbye can be replaced: the outline card gains `Hatch a new pal here` (22). This is the one place data is overwritten, so it asks once more: title `Replace {name} for good?` (34), line `{name}'s name, levels and days will be gone. Their clothes stay in the closet.` (80), the 1.5 s hold. Replacing is free. Slots 1 and 2 keep their species (a Bear, a Bunny); slots 3 and 4 let the player choose again.

**For the architect (7.3).** Per-pet data is keyed by the catalogue id in about ten modules, so a twin needs an id of its own. The cheap route is the Bunny's: she lives in the dormant `blip` id with rig `bunny`. `puddle` and `wick` are dormant ids with save bits; a slot can use one, with the chosen rig in an optional field `slots = {v=1, rig = {puddle = "bunny"}}`. To confirm before any plan: that no live save owns those bits after the v1 wipe; that `EarnedPets`, the Book's pets page, `PalCard`, 13a's pick and `/unlockall` treat an active alias correctly; that first-hatch, nest and stamp rewards can never pay a second time for a replaced pal; that medal eggs stay derived (they are: `MedalEggs` cannot pay twice). If the alias route fails, part B is L and should wait for the Pal Egg decision.

**Never:** never a random pal; never a pal for Robux directly (the pass opens a slot, the egg is the game's); never a stat head start for a new pal; never an empty slot the player cannot fill; never more than 4 in v1.

**Size** M if the alias holds, L if not. **Value today:** low. Almost nobody has played long enough to want a third pal.

---

## 8. Income (default off; the products are Spencer's to create)

Nothing here is listed, prompted or mentioned until its switch is on **and** its product id is set. At 13 players a day none of it earns; it is built so it is ready at 200+.

Rules for all three: no direct cosmetic packs (looks come from eggs with the odds on the label); nothing that beats another player; nothing aimed at a child's fear of missing out. So: no timers, no "limited", no pulsing buttons, no locked buttons in the middle of play, no prompt that opens by itself, no pass mentioned in onboarding or the first session, no pet that asks.

### 8.1 Hatch x3 pass

Switch: `store_hatch3` (ConfigService; `/store hatch3 on|off|clear`). Missing = off everywhere.

**What it does.** A convenience: hatch three of the same egg in one go. It changes no odds, no price and no pool. Three eggs cost three eggs.

**What the owner sees.** On the Paint, Outfit and Deck Egg tiles (the `rackEgg` eggs), beside the price button, a second, smaller button: `x3 · {price} ★` (12), for example `x3 · 36 ★`. Players without the pass see no such button anywhere at the machine.

1. Tap: `ConfirmDialog`, tone "spend": title `Hatch 3 {egg}s?` (24), line `{price} ★ for three. Same odds as one at a time.` (52), buttons `Hatch 3` / `Not now`.
2. The machine: **three cranks, one per egg.** Each crank is the full crank, quicker between eggs (0.25 s gap); the three eggs roll out and line up in three cups, left to right. `crank_click` as now for each; on the third, `egg_tok_1`, `_2`, `_3` as the eggs settle.
3. The reveals, one at a time, left to right. Each is the egg's normal crack and reveal, with the wait between cracks cut to 0.4 s after the first. A tap moves on. The rarest of the three is shown last. A Glimmer always plays in full.
4. A summary card: `You hatched` (14), the three items in a row with their tier pills, `Wear it!` under any wearable (opens the usual assign), `Done` (6).

**Numbers and edges.**
- Three ordinary buys in a row, each with its own op id and receipt, each rolled after the one before is saved, so the no-duplicates rule holds exactly as today. If the second or third fails or the wallet falls short, it stops and reveals what was bought.
- If fewer than three unowned rows are left, the button and the confirm say the true number (`x2`); at one, there is no button.
- Not enough Stars: the button is dim and reads `Need {price} ★` (14). It does not open the store.
- Players who do not roll (paid random items restricted) do not see the pass listed and get no x3: their path is fixed one at a time.
- Never for free, gift, onboarding, nest, medal or Days eggs. Never in the first session. Never for the Snack, Name or Toy eggs in v1 (different buy actions; add later if it sells).
- Server: only pass ownership in the store snapshot. The x3 flow is a client sequence of buys anyone could make by hand, so there is nothing to exploit.

**Never:** never better odds, a bonus item, a discount, a "lucky" x3, or a pity counter; never skip a crank; never hide a reveal; never show the x3 button, locked, to a player without the pass.

**Rides on:** `StoreCatalog` / `StoreService`, the `rackEgg` action, `EggMachineClient`, `HatchFlow`, `ConfirmDialog`, R1's Glimmer sequence. **Size** S to M.

### 8.2 Pal slot pass

Switch: `store_palslot`. Missing = off everywhere. It also needs `pal_slots` (7.2); without it the pass is never listed.

Opens slot 4 and includes that slot's first Pal Egg. One per account; it is a game pass, so it cannot be bought twice. The owner's empty slot 4 card reads `Hatch a new pal` like slot 3's, with no price.

Is it pay-to-win? A new pal starts at level 1 and races with its own stats, so no edge in the Dash or anywhere against another player. The one soft edge is to the owner's own save: a fourth pal can earn its own 24 medals, each a free Stat Egg. I accept that; flag it if Spencer does not.

**Never:** never a slot rented by the month; never a pal that leaves if the pass is refunded or the switch goes off (the slot's pal stays; only hatching a new one there needs the pass); never a species only the pass can hatch.

**Size** S on top of 7.2.

### 8.3 Private servers

No code. A Creator Hub setting, and one check: `GuestDirector` already reads `Players.MaxPlayers`, the hatch line, the party and Together all work in a private server. Opus runs the guests and Together specs once in a private server on the beta and writes the result in `PLAY-BUILD.md`.

**Never:** never a perk for being in one. No bonus Stars, no better odds, no exclusive guest, no faster pot. It is a quiet garden with friends and nothing else.

### 8.4 Where the passes are offered

Only on the Get Stars page, as two more tiles in the passes row, in `StoreCatalog`'s shape. Nowhere else in the game points at them.

| Key | Name (16) | Blurb (60) |
|---|---|---|
| `hatch3` | `Hatch x3` | `Hatch three eggs in one go. Same eggs, same odds. Forever.` |
| `palSlot` | `Pal slot` | `Room for one more pal, and its egg. Forever.` |

---

## Missing assets

All ours to make. None blocks a first build; fallbacks are named in each section.

| Asset | For | How |
|---|---|---|
| Clay pot, 3 plant stages, the seed (one small pack) | 5 | Our own Blender work, textured terracotta and matte leaves; first check the world kit (`WorldDressing`, `AeroKit`) for a pot we already have. Remember the FBX pi turn and unique template names |
| `pot_dig`, `pot_pat`, `pot_trickle` (0.2 to 0.6 s each: dry soil scratch, a soft thump, a thin water trickle) | 5 | `scripts/synth_feeding_sfx.py` pattern; I level them against `asmr_flake_a` |
| `wish_twinkle` (1.2 s: three falling glass notes, long tail) | 1 | `scripts/synth_days_chime.py` pattern |
| `garden_golden_bell` (2 s: one warm bell, a high answer) | 6 | Same pattern; a sister of R1's `garden_glimmer_bell` |
| `fountain_shake` (0.4 s: a wet flutter), `pet_snore` (0.9 s: a tiny breath in and a whistle out) | 2 | `synth_feeding_sfx.py` pattern, pitched per family like the coos |
| Two pass icons, 512 px | 8 | Rendered from the game: three of our eggs in three cups; our Bear and Bunny with an empty basket between them. Fable composes, no generated art |
| Three badge icons, 512 px | 4.4 | The uploaded medal art (`assets/ui/levels/medal-25/50/99`) on the Heart colour |

## Decisions only Spencer can make

Built the way the bold default says, switched off where it needs him.

1. **Golden fruit and golden guest are on a fixed count and a fixed schedule, not a chance**, so they state no odds: every 5th night fruit; one golden day in every 7 played days. OK?
2. **The wishing star gives one ordinary find (XP), not a Star.** The earlier design said +1 Star to everyone. OK, or do you want the Star?
3. **Sprout pot payouts:** 1, 2, 3 and 5 Stars, 8 a day at most, never doubled by 2x Stars; seeds 5 a day at most. OK?
4. **Goodbye never deletes.** A pal that says goodbye lives in the garden and can come back free, for ever. A real wipe happens only if you turn on part B and the player replaces it. OK?
5. **Level 99 is announced in chat** with the player's name and the species. OK?
6. **A third and fourth pal as a twin Bear or Bunny** (slot 3 for 400 Stars from Day 7, slot 4 by the pass). This is the only thing a pal slot pass can sell without new pets. Yes, no, or wait for the Pal Egg?
7. **Products to create in Creator Hub** (universe of the live place; Managed Pricing off like the others; send me the ids for `StoreCatalog`):

   | Product | Type | Name | Description | Suggested price |
   |---|---|---|---|---|
   | Hatch x3 | Game pass | `Hatch x3` | `Hatch three eggs in one go at the egg machine. Same eggs and the same odds as hatching one at a time: it only saves you time. Yours forever.` | **99 R$** |
   | Pal slot | Game pass | `Pal Slot` | `Room for one more pal in your garden, and an egg to hatch it: a Bear or a Bunny, your pick. It starts as a newborn like every pal. Yours forever.` | **199 R$** |
   | Private servers | Access setting | Experience > Access > Private servers: Allow | | **Free**, until there are 200 daily players. Free private servers help friends play together, which is what we need now. 50 R$ a month is the other choice |

   Also create each pass on the beta universe (10777916361) with any price, so the flow can be tested there; the beta sells no Robux products today, so say if you would rather test in Studio only.
8. **Three badges to create** (Creator Hub > Badges; send the ids for `Medals.Badges`). Icons from the medal art.

   | Key | Name | Description |
   |---|---|---|
   | `sprout` | `First Medal` | `One of your pals reached level 25 in a stat.` |
   | `bloom` | `Bloom Medal` | `One of your pals reached level 50 in a stat.` |
   | `starbloom` | `Starbloom` | `One of your pals reached level 99 in a stat. The very top.` |
9. **Hatch x3 hidden from players who cannot roll random eggs** (the same rule as Star packs). OK?
10. **The name.** "Sprout" is also the level 25 medal's id. I kept "Sprout pot". Say if you want another word.
11. Live ships, the store listing lines for any of this, and every switch above going on for live are yours, as always.
