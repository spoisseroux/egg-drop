# Fable's calls, 2026-12-15 (beta (89) notes 2, 6, 7)

Fable. Words, cast and rules only; Opus builds. Tree read at `0beb2385` (branch `fix/beta25-feedback`).

---

## Job 1. The first gift's lead line (FEEDBACK row 2)

With `gifthere` off by default, the Bear runs to its spot by the egg machine and the player follows.

| Key (new, in `onbGift`) | Words | Length | Limit |
|---|---|---|---|
| `lead` (headline) | `Come with me!` | 13 | 16 |
| `leadSub` (sub-line) | `A gift at the egg machine!` | 26 | 28 |
| `leadNudge` (if the player does not follow) | `Over here!` | 10 | 16 |

- **Where the bubble sits:** it rides over the running Bear (`BubbleFollow`), never over the machine. The bubble is what tells the eye which thing to chase; parked on the machine it is often off screen and the Bear just looks like it ran away.
- **At the machine** the bubble swaps to the lines that already exist: `onbGift.atMachine` "Open the egg machine!" / `atMachineSub` "Your free egg is inside". No change.
- **The nudge** replaces the headline only (the sub-line stays), with the hop that exists (`bubble.hop`). The Bear stops, turns to face the player, hops, then waits. It does not run back.
- **Nothing in this bubble may read as a button.** No "Tap", no press pulse, no pointer on the Bear. The `LeadTrail` does the pointing. "For you!" (`onbGift.nudge`) and "Tap to open it!" (`hereSub`) stay in the table for `gifthere` on; they are not shown on this path.
- **One thing for Opus to check:** `GiftBearRun` only starts the run once the player is inside the plaza (`EggCorner.Plaza`, 18 studs) unless `deps.anywhere` is set. "Come with me!" over a Bear that is standing still is the same lie in new words. The run should start from wherever the first petting ends (the `anywhere` path that "Egg time!" already uses).
- Voice: the pet invites, it does not order (the `onbLead` rule). "Let's go to the egg machine!" is 27 characters, so it cannot be the headline; the sub-line carries the place.

---

## Job 2. Garden guests v1: the cast (FEEDBACK rows 6 and 7)

Builds on `artifacts/qa-2026-12-09/LIVING-GARDEN-DESIGN.md` section 1. One change since: **no label** (Spencer, 2026-12-09: "they dont need to be labelled, just show them ... have them roam around"). The leaf tag is gone. Nothing floats over a guest: no name, no tag, no marker, no bubble.

### What the catalogue allows today

| Thing | Source | What v1 uses |
|---|---|---|
| Species | `PetCatalog` (`Pets.active`) | `pip` (Bear) and `blip` (Bunny) only. `puddle`, `wick`, `orbit` and the three rares are retired from the active set: not used. |
| Paint | `ColourRows` ids, worn as `main` and `secondary` (`PaintRack` worn row); `"original"` is the undyed channel | Common and a few rare colours. No sparkle tier (`pixie_pink`, `glow_worm`, `aurora`, `moonbeam`), nothing in `ColourCatalog.Hold` (`liquorice`, `treasure_gold`). |
| Finish | `ColourCatalog.Mats` ids; `"standard"` is none | `matte`, `satin`, `gloss`, `velvet`, one `jelly`, one `metallic`. Not used: `pearl` (sparkle tier), `glassy` (held), `glitter` and `frosted` (their cues add specks; the guest budget is no particles). |
| Outfit | Bear rig `wearableItems` (the Bunny inherits them), `WearableVariants.Rows` | Base items, ungated shipped recolours and Outfit Egg rows only. Not used: level-gated rows, "This week" rows, the five legendary finish rows, `angelwings`, the retired `blush`. |
| Name | `NameCatalog` piece ids | Starter and Names Egg pieces, common to rare. No stat, keeper or book pieces (a guest must not wear an earned title), no epic pieces. |
| Charms | `PetCharmCatalog` | None in v1. Three of the six are earned, and a hat hides the charm anyway. |

Every item below comes from an egg, so the card can always say which one: colours and finishes from the **Paint Egg**, outfit items from the **Outfit Egg**, name pieces from the **Names Egg**.

### The cast (24 regulars)

`name` is a list of `NameCatalog` piece ids; the client builds the text, so it localizes like any pet name. `outfit` is a list of wearable item ids; the slot key for each is `WearableCatalog.forPet(species, math.huge).byId[id].keys`. `main` / `secondary` / `finish` are the `PaintRack` worn row. `home` is where the habit pulls the guest back to.

Habit status: **today** = the action or pose exists and plays as is. **today\*** = the pose exists; only the guest's schedule choosing it is new (no new animation). **later** = needs new animation; v1 plays the fallback in brackets.

| id | name | shows as | species | main | secondary | finish | outfit | role | habit | home | status |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `teacup` | `{"teacup"}` | Teacup | `pip` | `peach_fuzz` | `peaches_cream` | `matte` | `{"sunhat_peach","beads"}` | rest | The napper. Walks to the nook, sits, goes dozy then sleepy (`nookApproach`, `nookRest`, `PetSitPose` 20 s / 23 s). Wakes for a stretch, naps again. | rest anchor `spring_meadow_west` | today |
| `noodle` | `{"noodle"}` | Noodle | `blip` | `sea_glass` | `mint_cream` | `standard` | `{"tee_tangerine"}` | ball | The ball hog. Hangs around one Bumble ball and noses it on (`BumbleBallPets` bunt). Trotting after the ball once it rolls is later. | ball `stripe` | today\* (chase: later) |
| `waffle` | `{"waffle","parade"}` | Waffle Parade | `pip` | `honey` | `buttercup` | `gloss` | `{"partyhat","bands"}` | social | The waver. Idle beats weighted to `wave` and `wiggle`; waves at any player standing still within 6 studs. | arrival path, hub end | today\* |
| `crumpet` | `{"crumpet"}` | Crumpet | `blip` | `cookie_dough` | `caramel` | `velvet` | `{"specs","tee"}` | wander | The thinker. Every stroll ends in the slow look round (`PetWalkBeats` kind 0), then a long sit. | fountain lawn | today\* |
| `dumpling` | `{"dumpling"}` | Dumpling | `pip` | `cotton_candy` | `bubblegum` | `satin` | `{"flowercrown_bubblegum","heart"}` | social | Apricot's shadow. Strolls 3 studs behind Apricot and stops when Apricot stops. | follows `apricot` | today\* |
| `apricot` | `{"apricot"}` | Apricot | `blip` | `cantaloupe` | `peach_fuzz` | `standard` | `{"bowtail_tangerine","ring"}` | social | The greeter. Stops for the pet-to-pet hello (`greet`) with every guest it passes, Dumpling last. | whole garden loop | today\* |
| `marmalade` | `{"marmalade"}` | Marmalade | `pip` | `tangerine` | `honey` | `gloss` | `{"beanie_tangerine","tee_forest"}` | park | The swing regular (`parkSwing`). | Pet Park, swing | today\* |
| `pickle` | `{"pickle"}` | Pickle | `blip` | `green_apple` | `spring_leaf` | `matte` | `{"partyhat_tangerine","blep"}` | park | The digger. Builds the sandcastle (`parkDig`), then sits by it. | Pet Park, sandbox | today\* |
| `pudding` | `{"pudding"}` | Pudding | `pip` | `lemon_chiffon` | `buttercup` | `satin` | `{"beanie_mint","sleepy"}` | rest | The yawner. Uses the night idle weights all day (`PetIdleBeats.NightWeights`: yawn, sit). | rest anchor `spring_meadow_east` | today |
| `bramble` | `{"bramble"}` | Bramble | `pip` | `pine_tree` | `clover` | `matte` | `{"sunhat_cocoa","acorn"}` | wander | The sniffer. Keeps to the garden's edge; every pause is the grass sniff (`PetWalkBeats` kind 1). | outer loop | today\* |
| `maple` | `{"maple"}` | Maple | `blip` | `cinnamon` | `caramel` | `velvet` | `{"tee_berry","acorn_cherry"}` | park | The slider. Climbs, slides, tumbles, goes again (`parkSlide`). | Pet Park, slide | today\* |
| `clover` | `{"clover"}` | Clover | `blip` | `clover` | `mint_cream` | `standard` | `{"flowercrown","starstud_mint"}` | rest | The petal watcher. Sits under a blossom tree and lifts its head (the breath look-up, `careHeadPitch`). | nearest blossom crown (`LifeSpots.Crowns`) | today\* |
| `pebble` | `{"pebble","tuesday"}` | Pebble Tuesday | `pip` | `pebble` | `stormcloud` | `matte` | `{"beanie","happy"}` | ball | The second ball fan. Same as Noodle at a different ball, so two balls move when the garden is full. | ball `cork` | today\* |
| `tumble` | `{"tumble"}` | Tumble | `blip` | `tide` | `sky_blue` | `gloss` | `{"hoodie_cherry","bands_cherry"}` | park | See-saw with Peapod (`parkSeesaw`, duo). Alone: hops off and waits by it (`parkHopOff`). | Pet Park, see-saw | today\* |
| `peapod` | `{"peapod"}` | Peapod | `pip` | `spring_leaf` | `green_apple` | `standard` | `{"tee_butter","w"}` | park | See-saw with Tumble. Alone: the swing. | Pet Park, see-saw | today\* |
| `splash` | `{"splash"}` | Splash | `blip` | `lagoon` | `sea_glass` | `jelly` | `{"beads_sky"}` | rest | The creek sitter. Walks to the creek nook and rests facing the water. | rest anchor `creek_nook` | today |
| `pretzel` | `{"pretzel"}` | Pretzel | `pip` | `caramel` | `cookie_dough` | `matte` | `{"bellcollar","round"}` | wander | The sneezer. Idle beats weighted to `sneeze` and `scratch`. The comedian of the cast. | hub lawn | today\* |
| `sunday` | `{"sunday"}` | Sunday | `pip` | `sky_blue` | `baby_blue` | `satin` | `{"sunhat","lash"}` | wander | The slow stroller. Short walks, the longest sits (24 s), always in the open sun. | fountain lawn | today\* |
| `mittens` | `{"mittens"}` | Mittens | `blip` | `lavender_milk` | `lilac` | `velvet` | `{"hoodie","bands_grape"}` | wander | The stretcher. Idle beats weighted to `stretch` and `wiggle`. | Toy Lawn | today\* |
| `marshmallow` | `{"marshmallow"}` | Marshmallow | `pip` | `original` | `original` | `standard` | `{"bellcollar_rose","sparkle"}` | social | The shy one. Keeps 10 studs from every player, turns its head to watch them (`PetLookAt`), and only waves when one stands still. The undyed Bear, so a new player sees their own pet's cousin. | behind the nearest tree to the hub | today\* |
| `lantern` | `{"lantern"}` | Lantern | `blip` | `iris` | `lilac` | `gloss` | `{"specs_bubblegum","starstud_grape"}` | wander | The night owl. Naps by day (the napper's routine); at night it is the one guest always awake and walking. | lamps by the arrival path | today\* |
| `hiccup` | `{"hiccup"}` | Hiccup | `pip` | `strawberry` | `watermelon` | `matte` | `{"partyhat_cherry","blep"}` | wander | The hopper. Ends each stroll with the catch-up hop (`PetHop`). | hub lawn | today\* |
| `rumpus` | `{"rumpus"}` | Rumpus | `pip` | `blueberry` | `bluebell` | `metallic` | `{"tee_snow","ring_sky"}` | park | The ball tosser (`parkBall`); with another free guest, the two-pet toss (`parkBallToss`). | Pet Park, ball spot | today\* |
| `detour` | `{"detour"}` | Detour | `blip` | `grape_soda` | `lilac` | `satin` | `{"bowtail","acorn_grape"}` | wander | The butterfly follower. (v1: never walks a straight line, three look rounds a stroll.) | flower patches | later |

Counts: 13 Bears, 11 Bunnies. Roles: 4 rest, 2 ball, 6 park, 4 social, 8 wander. Three rare colours (`pine_tree`, `cinnamon`, `blueberry`), two epic finishes (Splash's `jelly`, Rumpus's `metallic`): the two a player stops to look at. Everything else is common or rare, so most of what a new player sees is within a few eggs' reach.

Pairs: `dumpling` + `apricot`, `tumble` + `peapod`. A pair arrives one rotation apart and leaves one rotation apart.

### Look rules for the cast

- Each guest has one look, for good. Players should come to know them; a guest never changes clothes in v1.
- No two guests share a `main` colour, and no two share a hat in the same colour.
- If the Bunny is not active (`EarnedPets.enabled("blip")` false), the eleven Bunny rows draw as Bears with the same paint and outfit. The cast does not shrink.
- A render check is owed before the build is signed off: all 24 in one line-up shot, day and night. I have not seen `flowercrown`, `partyhat` or `specs` on the Bunny in a render.

### Tapping a guest

- A tap opens the inspect card that exists (`PetInspect`), in a guest shape: the pet's name as the title, the species under it ("Bear" / "Bunny"), the 3D pet, and one row per thing it wears.
- Each row names its egg. Format `{item} · {egg}`:
  - "Peach Sun Hat · Outfit Egg"
  - "Peach Fuzz · Paint Egg" (main), "Peaches and Cream · Paint Egg" (tummy and ears), "Matte · Paint Egg" (finish; no row when `standard`; an `original` channel has no row)
  - "Teacup · Names Egg" (a starter piece has no row)
- One button: **Say hello** (`inspect.hello`; then `inspect.sent` "Hello!"). The guest glances and waves (`PetHelloPose`), on `PetHelloRules`' range and cooldowns.
- No reward of any kind: no Stars, no bond, no quest, stamp or Play Date credit. Nothing is saved.
- No buy button, no "Go to egg" button, no price, no odds on the card. It is a shop window, not a shop.
- Not on the card: an owner line, bond level, the Stats tab, Compare, and the word "guest".
- New copy, all short: `inspect.fromEgg="{item} · {egg}"`, and the three egg names that exist (`Outfit Egg`, `Paint Egg`, `Names Egg`). Nothing else.
- v1: the wave is drawn for the player who tapped. Making it shared needs a server message; the architect decides whether that is worth it.

### Rotation

- The stage is 12 minus the players here: 11 alone. `AliveBudget` level 1 shows 6, level 2 shows 3.
- The server publishes an ordered list of cast ids and a clock seed. A slow phone draws the first 6 or 3 of that same list, so everyone sees a subset of the same guests, never different ones. The order keeps pairs next to each other and puts one rest, one ball, one park and one social guest in the first six; the first three are one rest, one ball, one social.
- **About every 4 minutes** (240 s on the shared clock) the guest that has been here longest finishes what it is doing, trots out along the arrival path, and a new one trots in the same way. Alone, a guest stays about 44 minutes.
- The newcomer is picked from the seed, never one of the last three to leave, and keeps the stage at no fewer than 2 rest, 1 ball, 2 park and 2 social guests when it is full.
- A real player joins: the guest nearest the arrival path waves once and leaves. A player leaves: the empty slot fills at the next arrival, within 20 s, never by a pop.
- Nobody appears or vanishes in view. In and out is always a trot along the arrival path, from past 90 studs or behind cover.
- At most 4 guests walk at once (the phone budget). An arrival or a departure counts as one of the four.

### Night

Night is the garden hour's (`PetIdleBeats.Night`, daylight under .3).

- Most sleep: of 11, seven sit in the sleepy pose, two sit dozy, two are awake (Lantern whenever it is on stage, and one more).
- Sleepers gather in loose clusters of two or three at the rest anchors and under the lamps, about 1.5 studs apart. A real pile, pets leaning on each other, needs new animation: **later**.
- The awake ones use the night idle weights and stroll at walking pace only. No park, no ball bunts.
- Rotation slows to one change every 8 minutes, so the garden does not look like a night bus stop.
- Sleepers make no voice cue. A tap still opens the card; **Say hello** gives one ear twitch and a slow blink, not the wave (a small new head pose; until it exists the sleeper does not answer and the button reads `inspect.busy`).
- With 6: four sleep, one dozy, one awake. With 3: two sleep, one awake.
- Dawn: they wake one at a time over about a minute, each with the stretch.

### What guests must never do

1. **Crowd the player's own pet.** A guest keeps 6 studs from any player's pet unless the two are in a hello. A guest greets a given player's pet at most once a minute, and gives way on every path, nook and park slot: the player's pet always wins.
2. **Come near a new player's Bear.** Guests stay 15 studs from a new player's Bear until the first petting is saved. While that player's first gift is owed they also stay out of the egg machine plaza (`EggCorner.Plaza`, 18 studs) and off the line between the Bear and the machine. The first minute is the player's and the Bear's.
3. **Follow, lead or wait on a player.** No guest walks after a player, to a player, or stands at a player's feet. Only your own pet does that.
4. **Carry text or marks.** Nothing over the head: no name, tag, bubble, need icon, "mine" marker or trail. Never a username, an avatar, or chat.
5. **Give or sell anything.** No Stars, no XP, no bond, no quest or Play Date credit, no button that spends.
6. **Take a player's spot.** Never on the Dash course during a race, never in an exclusive nook or park slot a player's pet is walking to, never in front of the egg machine, the Sleepy Nest or a Pocket Deck seat.
7. **Eat the fruit or take a find.** Dewdrops and finds are for players and their pets.
8. **Look like a player's pet.** No guest uses a look a new save starts with except Marshmallow, who is kept away from players on purpose.
9. **Be rare.** No golden guest, no sparkle colours, no legendary outfits, no Angel Wings, no odds. Those are a later, separate moment.
10. **Cost frames.** No collision, no particles, no shadow past 40 studs, one still pose past 90, at most two guest voices at once inside 30 studs.

### Later (not v1)

- Chasing a rolled Bumble ball (needs the trot-to-ball walk `BumbleBallPets` is waiting for).
- Following butterflies (Detour).
- The sleeping pile.
- A friend's pal or a Top today pal in a slot (S5); those two kinds do get a small tag, because they belong to someone.
- A shared hello wave.
- The golden guest.

### Ids I could not find

- **A gate.** The design says guests leave "through the gate". I found no gate id in `GardenLayout`, `ParkRoute` or `IslandBounds`; the nearest thing is the arrival path (`Routes.ArrivalToHub`, named in `BumbleBalls`). The doc above says "arrival path" everywhere. Opus to confirm the entry point.
- **Park slots for a pet with no owner.** The park poses exist (`ParkActivities`: `swing`, `slide`, `seesaw`, `sandbox`, `ball`, `ballToss`), but `ParkDirector` books slots for server actors. Guests are client-moved, so all six park habits are today\*. If that is too much for v1, a park guest strolls to its equipment and sits beside it.
- **Named places for `home`.** Only the three rest anchors (`creek_nook`, `spring_meadow_west`, `spring_meadow_east`) and the five ball ids (`felt`, `wicker`, `cork`, `patch`, `stripe`) are real ids. "Fountain lawn", "hub lawn", "Toy Lawn", "outer loop" and "flower patches" are descriptions; Opus picks the points.
- **A sleeping pose distinct from the sit.** There is the sit that goes dozy then sleepy (`PetSitPose`); I found no lying-down nap. The napper and the night use the sleepy sit.
