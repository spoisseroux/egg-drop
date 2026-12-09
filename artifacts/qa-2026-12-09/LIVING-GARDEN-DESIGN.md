# Living garden: design for notes 2 to 9 (2026-12-09)

Fable. Design only; Opus builds. Everything goes to the beta first, behind its own switch.

**What I checked.** The tree at `e41bd73a`. Already built: pets follow and hop to catch up (`PetFollow`, `PetCatchup`), say hello to another pet (`PetHello`), parks, Bumble balls, crunch toys, fruit and the five-bite snack, finds, the Sleepy Nest, garden life (birds, butterflies, petals), and two deck feel passes (`AeroJuice`, `DeckFeel`, `DeckMergeJolt`, `Haptics`). Not built: any pet with no owner, any "mine" marker beyond the first-session trail, growth stages, planting.

**What I could not check.** There is no video of a merge in `artifacts/`, only stills (`deck-difficulty-2026-12-02/phone-audit/`). The merge section is from those stills and the numbers in the code. It needs one real phone clip before the build is signed off.

**Server size.** 12, a Creator Hub setting (`store-listing/LISTING.md`). Read `Players.MaxPlayers` at run time.

---

## 1. Garden guests (note 2)

**The player sees.** The garden is never empty. Guests fill the empty player slots: 12 minus the players here. Alone, that is 11. They roam, kick the Bumble balls, use the park, nap in the sun, sniff each other and the player's pet. About every 4 minutes one trots out through the gate and a new one trots in. When a real player joins, the guest nearest the gate waves and leaves. At night most of them sleep in a pile.

**Taste calls.**
- **Guests are pets, never fake players.** No avatars, no usernames. Each has a pet name from `NameCatalog` and a small leaf tag, "Mochi · guest", shown inside 20 studs. This is a rule, not a preference: we do not fake a crowd of people.
- **A cast, not noise.** About 24 authored "regulars": species, paint, shine, outfit, name, and one habit each (the napper, the ball hog, the one who follows butterflies). Players should come to know them.
- **They are the shop window.** Every guest wears things that come from eggs. The inspect card says where: "Bee hat · Outfit Egg". No buy button.
- Tap a guest: its card and "Say hello" (the existing wave). No reward.
- Sound: soft footfalls and one voice cue inside 30 studs, two guest voices at most at once.

**Reconciled with S5 (visiting pals).** One system, one switch. S5 becomes a *source* for it, not a second feature. A slot is filled in this order: a friend's pal (from PalCards, two at most, per viewer, tagged "Sam's Bunny"), then a Top today pal, then a regular. Until PalCards exist (slice 7 on), every slot is a regular.

**One change to S5's plan.** S5 had each client pick its own visitors. I want everyone to see the same guests, so a moment can be shared. The server picks the cast ids and a clock and publishes one attribute; each client moves them from that seed (`GardenActivity` is already deterministic). No server pets, no physics.

**Phone budget.**

| Thing | Budget |
|---|---|
| Pets in the garden | 12 in total, always. This is the load a full server already has. |
| Step-down | `AliveBudget` level 1: 6 guests. Level 2: 3. |
| Moving at once | 4. The rest sit, nap or watch (one pose, no gait). |
| Animation | Full inside 40 studs. 10 Hz and no face past that. Past 90 studs: a still nap pose. |
| Build | Two guests a second at most on join; the nearest first. Reuse the pet asset cache. |
| Cost | No collision, no shadows past 40 studs, no particles on guests. |
| First session | Guests stay 15 studs from a new player's Bear until the first petting is saved. |

**Why.** A new player lands in a busy place with cute things to tap. That is the first-session feel the direction document promises and 13 players a day cannot give. It also shows egg items on real pets. Effect on D1 is a guess.

**Size** M to L. **Needs** the keep-out and path rules that exist. **Risks:** frame rate on old phones (hence the step-down); guests crowding the player's own pet (section 2).

---

## 2. Which one is mine (note 3)

**The player sees.** A small heart floats over their own pet, in the pet's secondary colour, with its name on a bolder plate. No other pet has a heart. It is small when the pet is alone and close, and grows when another pet is within 15 studs. Off screen, the edge chip from the first-session trail points to it. Tapping the chip calls the pet (section 4).

Behaviour does half the job: **only your pet looks at you.** Its head tracks the player; guests look at each other.

I am not using a cursor or a ground ring as the standing marker. A ring reads as a target and a cursor reads as UI. The ring flashes once, for a second, when the pet is called.

**Size** S. **Risk:** clutter over the pet's head with the Day chip; the heart sits left of the name, the chip right.

---

## 3. More pet on screen (note 4)

Bigger is part of it. The larger part is where the camera looks.

1. **Size.** One live knob, `pet_scale`, like the player's. Pets are about 0.72 of authored size in the garden; the player is 0.8. Try **0.85**, then 1.0, on the beta. The knob applies while roaming. On park gear, in the dash and in care poses the pet eases to the authored scale over 0.3 s, so no pose data is re-cut.
2. **Camera.** When the pet is within 20 studs the camera aims at a point 35% of the way from the player to the pet, and sits a little lower. The pet stays in frame without anyone steering.
3. **Arrival.** Every join opens on the pet for 1.5 s as it runs to the player (section 4).
4. **The deck.** When the deck opens in the garden, the pet peeks over the top edge of the handheld and reacts to the round (section 8). It is not inside the handheld.

**Size** S (knob), M (camera). **Risk:** scale has broken poses before (`COMPANION-SCALE-REVIEW.md`); the ease-back avoids most of it. Camera changes need a motion-sickness check on a phone.

---

## 4. Come over to you (note 5)

- **On arrival:** the pet wakes, spots the player, gallops over, skids, hops. Days together already wants this for the first join of a day; build it once.
- **On call:** a whistle button (and the edge chip). Two rising notes. Ears up, a short gallop, a skid with a dust puff, the ring flash, one light haptic tick as it lands.
- **When you stand still:** after 6 s the pet walks over and sits against the player's feet, looking up. After 20 s it naps there.
- **When the deck closes:** it is waiting right there.

**Why.** It is the cheapest way to make the pet feel like it loves the player. **Size** S to M; rides on `PetFollow` and `PetCatchup`.

---

## 5. Growing up (note 6)

**The rule first:** they stay babies. The approved direction is baby pets. Head-to-body shape never changes. Nothing ever shrinks back, and nothing happens to a pet that is left alone.

| Stage | Days with you | What changes |
|---|---|---|
| Newborn | 1 to 2 | 10% smaller, a wobbly walk, sleepy blinks, a bit of shell on its head in the first session |
| Little one | 3 | Full size, a steady walk, one new idle |
| Sprout | 7 | 8% bigger, a tuft or cheek fluff, a trick (spin) |
| Big little | 14 | 15% bigger, a second mark, its own move |
| Shining | 30 | A slow glint on the tuft |

Each step plays a short growth moment on the first join of that day: the pet stretches, a soft creak and pop (the hatch sound family), a "Day 7: {name} grew!" card with a before and after. The day thresholds are the Days together milestones, so one clock drives the egg, the chip and the pet.

**Build cost.** Scale, gait and idles are data. Tufts are attachments (`PetAttachmentRules`), one small mesh per stage per rig. No new body meshes.

**Why.** The tomorrow hook becomes visible on the pet. Before and after is a natural clip. D7 effect is a guess.

**Size** M. **Needs** slice 6 (Days together).

---

## 6. The sprout pot (note 7)

Planting in real time, done our way: **the pet is the gardener.**

**The player does.** Beside the nest sits one clay pot. Pick a seed; the pet digs, drops it in and pats the soil. The plant grows on the server clock, online or off, like the nest. The pet waters it when it passes. When it is ripe the pet waits beside it. Tap: the pet tugs, the fruit comes off with a pop, and the pet eats it (the five-bite snack that exists) for stat XP, plus a few Stars.

- **Seeds are items, not a second wallet.** One from the first win of a day, some from finds and away finds.
- **Three kinds to start:** 20 minutes, 4 hours, overnight. Better fruit for longer waits.
- **A golden fruit,** about 1 in 20 overnight plants, with stated odds: a server line and a happy dance.
- **No skip of any kind,** the nest's rule.
- **Look:** real terracotta, dark soil, matte leaves. The fruit is the only glossy thing. **Sound:** a soil pat, a trickle, a stem creak, a pluck pop with a haptic tick.

**Why.** A second reason to return, on a shorter clock than the nest. A genre players already understand. Effect is a guess, and it is the largest piece here.

**Size** L (save, clock, art, UI). v1 is one pot. **Risk:** it competes with the retention slices for Opus's time. I would not start it before slice 9.

---

## 7. Cute moments (note 8)

Rules: one moment in view at a time; 45 s apart at least; never during an onboarding beat. Each has a 2 s set-up, a payoff and a 1 s hold, so a clip catches all of it. All use rigs and props that exist.

| # | Moment | Trigger | What happens | How often | Clip |
|---|---|---|---|---|---|
| 1 | Sneeze tumble | Idle near seed fluff | Fluff lands on its nose; the sneeze sits it down | Common | Med |
| 2 | Butterfly nose | A butterfly near | Goes cross-eyed and still, then chases three steps | Common | Med |
| 3 | Copycat | The player jumps three times | The pet jumps too and tumbles on the third | Every time | High |
| 4 | Zoomies | After a snack or a won round | Tears round in circles, skids, flops | 1 in 6 | High |
| 5 | Shell helmet | After any hatch | Wears half the shell, bumps about until tapped | 1 in 10 | High |
| 6 | Hat gust | Wind, pet has a hat | The hat blows off; it chases it and puts it back crooked | Uncommon | Med |
| 7 | Ball trouble | Near a Bumble ball | Tries to sit on it and rolls off | Uncommon | Med |
| 8 | Fountain flop | Near the fountain | Belly flop, shake dry, two drops hit the lens | Uncommon | High |
| 9 | Hiccup bubbles | Idle | Each hiccup floats a bubble; tap to pop (pop and tick) | Uncommon | Med |
| 10 | Deck peeker | Deck open in the garden | Peeks over the handheld; claps on a big merge | Each session | High |
| 11 | Present | Idle, or away finds | Brings a leaf or pebble, sometimes a Star, and waits for praise | 1 a session | Med |
| 12 | Nap pile | Night | Guests and pets sleep in a heap, snoring in turn | Nightly | High |
| 13 | Follow the leader | 3 pets close | They line up behind the player for 10 s | 1 a session | High |
| 14 | Wishing star | Night, server-wide | Every pet stops and looks up; a star crosses; everyone gets +1 Star | About 1 a night | High |
| 15 | The golden guest | A guest swap | A gold guest visits for 2 minutes; a server line; saying hello stamps the Book | 1 in 200 swaps, stated | Highest |

Batch 1 is 1 to 5 and 10: one rig pose each, no new art. No reward for sharing, ever. A capture prompt on 15 only, with no reward.

**Size** S each, M per batch.

---

## 8. The merge has to feel insanely good (note 9)

**What exists:** an impact hold on tiers IV and V (40 ms), squash and overshoot, glass beads, a 1 px neighbour nudge, three sound layers on a rising scale, praise words from chain 5, a screen kick by tier, haptics for drop, land, merge and clear.

**What I see in the stills.** On a phone the well is about a fifth of the LCD's width. The panels own the screen, so all that juice plays in a strip. And `Haptics.lua` says the phone path is "not proven on a phone yet". Fix those two before adding anything.

The eight changes, in order of worth:

1. **Prove the buzz on a phone.** Test `HapticEffect` on a real iPhone and Android. If it is silent, nothing else in the haptic map matters.
2. **Give the well the screen.** From chain 2, the LCD scales 1.06 toward the merge point over 120 ms; the side panels dim to 70%. Ease back 300 ms after the chain ends. One presentation transform, beside the jolt.
3. **Hit stop on a ladder.** Hold by tier: II 0, III 25 ms, IV 45, V 70, clear 110. In the hold both balls flash white for one frame and squash toward each other. The sim never stops; the picture catches up.
4. **Anticipation.** Matching balls within 1.2 radii lean toward each other and widen their eyes. After a merge the new ball smiles for 0.4 s and its neighbours glance at it.
5. **The chain is a song.** From chain 3 a soft riser opens with each step. It cuts to silence 80 ms before the last hit, then the chain "banks": points tick into the score with coin ticks and a chime on the home note. The chain pips burn down like a fuse.
6. **A dry crunch layer.** A 10 to 30 ms click under every merge at −8 dB, six variants, never the same twice. Tier V adds a glass thunk and a low bloom. Four layers on IV and V only.
7. **The haptic map.** Drop: 10 ms, light. Land: 15 ms. Merge II to V: 20 to 90 ms, strength 0.25 to 1.0. From chain 3, a second tick 60 ms later, like a heartbeat. Clear: a 250 ms swell. Danger line: a slow pulse. All inside the existing cap.
8. **The world answers.** Neighbour push grows by tier (1, 2, 3, 5 px, spring back). Score numbers pop at the merge and fly to the counter. On tier V the handheld recoils 6 px and its LEDs flash. On a clear, 300 ms of slow motion and confetti from both shoulders. The pet, peeking over the top, gasps at chain 3 and cheers at V.

Reduced Motion keeps sound, buzz and colour only. **Size** M. **Proof:** rounds per session, before and after.

---

## Build order, merged with slices 6 to 14

Retention slices keep their order. Small pet pieces go first because they are cheap and touch other files. Guests move ahead of the social slices: they do not need friends.

| Order | Piece | Size | Switch |
|---|---|---|---|
| 1 | Slice 5 (in build) | S-M | `onboard_handoff` |
| 2 | Mine marker, come to you, pet size knob | S-M | `pet_mine`, `pet_come`, `pet_scale` |
| 3 | Deck feel 2 (parallel lane, deck files only) | M | `alive_deckfeel2` |
| 4 | Slice 6: night-one pal + Days together, with **growing up** | M | `NestPal`, `DaysTogether`, `pet_grow` |
| 5 | **Garden guests** v1 (regulars only) | M-L | `Visitors` |
| 6 | Cute moments batch 1; pet-weighted camera | M | `pet_moments`, `pet_camera` |
| 7 | Slice 7: invite, "Beat Sam", PalCards start | S-M | `Invite`, `DailyBeat` |
| 8 | Slice 8: pings | M-L | `Pings` |
| 9 | Slice 9: away finds (moment 11 shares its animation) | S-M | `AwayFinds` |
| 10 | **Sprout pot** v1 | L | `garden_sprout` |
| 11 | Slices 10 to 12: invite reward, treats, Pals app | M each | `InviteReward`, `Treats`, `PalsApp` |
| 12 | Slice 13, now small: friends and Top today as guest sources | S-M | `Visitors` (source list) |
| 13 | Cute moments batch 2, wishing star, golden guest | M | `pet_moments2` |
| 14 | Slice 14: Together | S | `Together` |

---

## Questions for Spencer

1. **Guests are labelled as guest pets, not shown as players.** OK? (I recommend yes. It is honest, and it still fills the garden.)
2. **11 guests on a good device, 6 or 3 on a slow phone.** OK, or must it always be 11?
3. **Pet size:** try 0.85 first, then 1.0, with a chat knob. Which feels right on your phone?
4. **Growing up is per pet,** so a new Bunny starts as a newborn, and they always stay babies. OK?
5. **The sprout pot waits until after slice 9.** Or do you want it sooner, and which slice gives way?
6. **Guests move ahead of the social slices.** OK?
7. **Stated odds:** golden fruit 1 in 20 overnight plants, golden guest 1 in 200 swaps, wishing star +1 Star to everyone. OK?
8. **One real phone clip of a deck round,** with sound, so I can judge the merge in motion. Can you record it, and tell me whether the phone buzzes at all?
