# Retention research: what makes more people stay and come back

Fable, 2026-12-03. Research and a plan only. Nothing was built, published or changed in Studio, ads or the listing.

Inputs: Creator Hub numbers in the brief (Dec 3), `artifacts/growth/2026-12-03-early-read.md` (Opus, same day), `artifacts/growth-2026-11-26/`, the onboarding briefs, `src/server/FirstSession.lua`, `src/server/init.server.lua`, `src/shared/GiftEggs.lua`, `src/shared/Nest.lua`, `src/client/GiftChain.lua`, `src/client/BearNeeds.lua`, `src/shared/PetCuddle.lua`, and web research (sources at the end).

**[guess]** marks inference. I did not play the build. Nothing here was checked in Studio.

---

## 0. Three corrections before the plan

These change what we should build, so they come first.

**A. "First pet" is not a hatch. It is the first petting.**
The step fires when the server saves the first petting award (`init.server.lua:1452`). The Bear has already hatched by then: the stork lands the egg 6 studs from the player (`OnboardV2.lua:390`) and "Bear met" fires on that hatch. So the 45% cliff is not "players don't reach the egg machine". It is "players don't finish petting the Bear that is standing next to them". The egg machine comes after.

**B. The tail is not 5%. It is about 30%.**
The funnel is strictly linear. Nobody passes step 7 ("Toy given") unless they equip a bought toy, which the course never asks for. So steps 8 to 11 are capped by step 7 and are wrong too, including "Nest tucked 14" and "Second round 14". The custom events for the same week (early read, 233 users) are the honest tail:

| Event | Users | Of starters |
|---|---|---|
| Second round started | 81 | 35% |
| Second round done | 73 | 31% |
| Nest tucked | 62 | 27% |
| Tutorial complete (`AllSet`) | 66 | 28% |
| Five minutes | 70 | 30% |
| Ten minutes | 30 | 13% |

So about a third of starters finish the whole course. That is not a great number, but it is six times better than the dashboard says.

**C. That makes the return problem worse, not better.**
About 62 players a week tuck an egg that promises "hatches tomorrow". D1 is 2 to 3%. On the one cohort we can read (Dec 1: 76 new, 2 back), at most 2 of roughly 20 tuckers returned. Thin data, but the direction is clear: **the come-back hook exists, a quarter of players arm it, and it does not pull them back.** Getting more players to the nest is necessary. It is not enough.

One more fact about who these players are. Every play is from ads, and the ads reach older accounts (the 16+ label; known, expected). Other developers report ad traffic at roughly half the D1 of organic traffic. Roblox also does not count ad-acquired users in Home ranking. So the 10% benchmark is not a fair target for this cohort yet. A fair first target is **5% D1 on ad traffic**, then 8 to 10%.

---

## 1. Why 45% leave between "In garden" and "First pet"

Timeline, from the leave curve (new users, read off the chart): 75% still in at 1:00, 60% at 2:00, 45% at 3:20, 30% at 5:00.

The Welcome deck round is short. "Bear met" is reached by 87%, so most players get there in about a minute. The drop from 87% to 46% therefore happens between about 1:00 and 3:20. That is exactly the stretch where the curve falls from 75% to 45%. The cliff is the **handoff from the deck to the garden**, not the garden walk.

Of the 202 who entered the garden:

| Group | Users | Share | What it means |
|---|---|---|---|
| Petted the Bear (counted) | 107 | 53% | fine |
| Opened the petting screen, no counted pet | at least 22 | 11% | `GiftShown` (129) fires as the pet screen opens; 129 minus 107. They tried and it did not land. |
| Never opened the petting screen | about 73 | 36% | left, or wandered |

Four causes, strongest first.

1. **The game changes into a different game.** The ad says "hatch a pal on your handheld". The player gets a merge board they can play in ten seconds. Then a stork flies in, an egg needs three taps, a reveal card shows, and they are an avatar in a 3D garden with a new verb. The first thing that was fun (dropping balls) stops, and the next thing has not started. Every beat here is a pause. Roblox's guidance is to reach the fun fast and avoid long tutorials. We reach the fun in 10 seconds and then interrupt it at 60. **[guess]** This is the main cause. Likely made worse on phones by the garden loading in.
2. **The petting is a 3 second rub, and backing out ends the ask.** The first-visit heart needs about 3 s of rubbing (`PetCuddle.First`). A greeting alone closes "Pet me!" (`BearNeeds.lua:358`). A player who taps the Bear, or opens the screen and backs out, is never asked again and never counted. This is the 11% above. It is a small, certain fix.
3. **Nothing in the first garden minute is a reward.** The petting pays +3 Stars. The player has no idea yet what Stars buy. The first real prize (the Sun Hat) is one walk away.
4. **Ad traffic bounces.** Some of this 36% would leave any game at minute two. We cannot fix that share.

Roblox's own worked example is the same shape: their Plant game lost 70% between "in farm" and "plant seed", and the fix was an icon over the pots. The lesson is to make the first garden action impossible to miss and impossible to fail.

---

## 2. Should the deck-to-plaza walk be cut?

**Spencer's hypothesis is half right.** "Players should be in the action already" is right, and it is the biggest finding here. The walk is real but it is the second leak, not the first.

What the data says about the walk: of 123 who petted, 94 opened the egg machine (76%). So the walk plus the machine costs about a quarter of the players who were still engaged. That is a real loss. It comes after the 45% cliff, so cutting the walk alone will not fix the cliff.

**Recommendation: do not cut the garden. Remove walking from the first three minutes.**

- The first gift comes to the player. After the petting, the gift bubble appears over the Bear. One tap opens the hatch screen right there, with the full crank and emerge (the "all eggs crank" rule holds: the crank plays, the player just does not walk to it). The Sun Hat lands on the Bear. Today a tap away from the machine only starts a lead (`GiftChain`, `Chain.Near = 12`); the change is to let that tap open the free egg anywhere, once.
- The first trip to the egg machine moves to the first time the player has Stars to spend. Then the walk has a reason: "You have 12 Stars. Follow {pet} to the egg machine." A walk toward something you can afford is a goal. A walk as step two of a tutorial is a chore.
- "Let's learn to play!" is already the handheld. No walk.
- The tuck is the one walk worth keeping, because the nest is the tomorrow hook. But it should be one tap from the Bonus Egg card ("Tuck it in" cuts to the nest), with walking there as the optional, nicer way.

I could not measure the walk. The world arrival point in code is about 150 studs from the egg corner. If a first session starts there it is 9 to 10 seconds of holding forward, longer on a phone thumbstick. **[guess]** One stopwatch playthrough settles it (plan item 2).

**More pet interactivity?** Not as the first fix. The petting step is where players are lost, so more to do with the pet does not help until the first touch works. After that, yes: the pal is what the ad sold. The cheapest wins are the pet reacting on the handheld during deck rounds (the peek and cheer already exist) and the hat going on in the first two minutes. Ad D ("dress up your handheld pal") had longer play per visitor than ad A (5.0 against 3.7 min, about 40 plays each, too thin to trust). Worth watching on Dec 8.

---

## 3. The "come back tomorrow" reason

### What the game gives today

There are already seven daily or weekly systems: the Bonus Egg nap (8 h, first egg starts on Tuck in), the stamp card (seven stamps, lose nothing on a miss), the daily egg racks, the Daily deck board, the weekly Daily egg (5 of 7 days), daily quests, and This Week. A "Tomorrow" strip shows on results screens.

**The problem is not a missing system.** It is four things:

1. **Reach.** Under the current order (pet, machine, deck tour, tuck, stamp book) the tuck is step four. Only 27% get there. The other 73% leave with nothing waiting for them.
2. **Prize.** The first Bonus Egg holds a common hat. The player just got a Rare hat for free. "Come back in 8 hours for a lesser hat" is not a reason. Players came for pals.
3. **No reminder.** Nothing reaches the player outside the game. A kid who meant to come back has forgotten by dinner.
4. **No way back.** The game is not in their Favorites, and it never appears on their Home page (0 Home impressions). To return they must remember the name and search for it.

### What it should give

**One promise, said once, before the first likely exit: "Your second pal hatches tomorrow."**

- **A. The egg is seen early.** The stork brings two eggs. One hatches into the Bear. The other is carried to the nest and sits there glowing from minute one. The player knows a second egg exists before they are asked to do anything about it.
- **B. Tuck earlier, in one tap.** Move the tuck to right after the first gift, before the deck tour. The deck is where a new player disappears for five minutes, and many sessions end inside it. (This reverses Spencer's beta 60 order, so it is his call. The funnel can test it: see section 5.)
- **C. A prize worth a return.** Make the first night's egg a pal egg, shown as a silhouette with a "?". The Bunny exists and already has an arrival hatch. This moves the second pet from stamp seven to day two. It is the strongest return reason a pet game has: Adopt Me gives a pet inside the tutorial and ages it over days; Grow a Garden's whole hook is that something grew while you were away. Nights two to seven keep the current gift table. Needs Spencer's OK because it changes the "second pet on the first full stamp card" decision.
- **D. A ping when it is ready.** Roblox experience notifications. After the tuck, one honest line ("Want a ping when it hatches?") then Roblox's standard opt-in prompt. When the egg is ready: "{pet}'s Bonus Egg is ready to hatch!" Rules from the docs: 13+ only, opt-in, one a day per user per game, the game needs 100 visits (we have them), no false urgency, and never gate play on it. Our message is personal and actionable, which is what the guidelines ask for.
- **E. A way back.** At the tuck toast, a Favourite prompt: "Favourite the game to find your egg tomorrow." Useful, honest, one tap. Favorites put the game on the player's own Home row.
- **F. Something happened while you were away.** On a return after 4 hours or more, the pet runs to the player with something it found in the garden (a few Stars, a snack). Tell the player before they leave: "{pet} will look for treasure while you're gone." Cheap, fits the lively garden, and it makes every return pay, not only egg days.

What not to build: another login reward or a streak. The only A/B I found on Roblox daily rewards (one developer, "Bad Cat") showed no lift. We already have a stamp card. The house rule also stands: "days", never "streak", and nothing breaks on a miss.

A simple model for sizing, not a measurement: D1 = (share who arm a hook) x (share of those who return). Today that is about 27% x 10% = 2.7%. Earlier tuck could take the first number to 50%. A pal egg, a ping and a Favourite could take the second to 15 to 20%. That gives 7 to 10%. **[guess]**

---

## 4. Funnel: what to fix and add so we see the truth

Problems today:

- Step 7 ("Toy given") needs a bought toy the course never asks for. It hides everything after it.
- "First pet" reads as a hatch. It is a petting.
- Time steps (five and ten minutes) sit at the end of a linear chain, so they report the chain, not the time.
- Nothing says where a leaver was when they left.
- Nothing ties a day-two visit to the reason for it.

**Add a new funnel. Do not renumber the old one.** Roblox identifies a funnel by name, and the house rule is "never renumber, only append". Call it "First session v4". Keep the old one logging for two weeks so the two can be compared.

| # | Step | Fires when |
|---|---|---|
| 1 | Board ready | as today |
| 2 | First merge | as today |
| 3 | Bear hatched | today's "Bear met" |
| 4 | Petting opened | the petting screen opens (today's `needHi` live bit) |
| 5 | First petting saved | today's "First pet" |
| 6 | First gift hatched | the Outfit gift record is written (`gifts.outfit`) |
| 7 | First gift worn | the hat is on (same write today; split it if the gift ever stops auto-wearing) |
| 8 | Deck lesson round done | the first field round after the Bear is saved |
| 9 | Bonus Egg tucked | the tuck is saved |
| 10 | Tutorial complete | today's `AllSet` |

Every step is something the course asks for, in the order it asks. If the order changes (plan item 5), the funnel order changes with it under a new name.

Custom events, outside the chain:

- `Minute1`, `Minute3`, `Minute5`, `Minute10`. One and three match Roblox's own bounce buckets (under 60 s, 61 to 180 s), which Home ranking treats as negative signals.
- `LeftAt`, on leave, with the last funnel step reached in the custom field and session seconds as the value. This one event answers "where were they when they quit" for every leaver.
- `PetBackedOut`: the petting screen closed with no award.
- `EggMachineFirstOpen`: today's step 6, kept as an event.
- `Return`, on a join that is not the first day, with a field for what was waiting: egg ready, stamp due, nothing. Add `FromPing` when the join carries notification launch data.
- `FavPromptShown` / `FavPromptAccepted`, `PingPromptShown` / `PingOptIn`.

In Creator Hub, read the funnel split by platform. If phones are much worse at steps 3 to 5, the cause is load or touch, not design. Also read D1 by acquisition source (Roblox added this), so ad D1 and the few organic players are not blended.

**Sample size, honestly.** At $5 a day we get about 30 new players a day. One returning player moves a day's D1 by three points. D1 needs about 300 new players per arm to tell 3% from 8%, which is ten days per arm. Funnel steps move by tens of points and can be read in three or four days. So: judge each change by its funnel step first, and read D1 in two-week blocks.

---

## 5. The plan, in priority order

Ranked by (expected D1 lift x confidence) / build cost. Lifts are estimates. All of it goes to the beta first, behind switches, as usual.

### 1. Truthful funnel and `LeftAt` (S)
- **Player sees:** nothing.
- **Why:** every later item is judged by it. Today the dashboard points at the wrong step and hides 25 points of real progress.
- **Build:** a new funnel table in `FirstSession.lua`, about eight `hit` calls, five events. Server only.
- **Measure:** the new funnel's step 10 should match `AllSet` (about 28%). If it does, trust it.

### 2. One stopwatch playthrough, fresh save, real phone (no build)
- **Why:** nobody has timed 0:00 to 3:30 on a phone. Write down the second each beat starts: board ready, first merge, stork in, egg open, reveal card closed, can move, "Pet me!" visible, petting done, gift bubble, machine reached, hat on. Every stretch over 5 s with nothing to do is a cut candidate. This decides how big item 6 is.
- **Measure:** the timings themselves. Target: hat on the Bear by 2:00.

### 3. The first petting cannot fail (S)
- **Player sees:** "Pet me!" stays until the Bear has actually been petted. The first touch on the Bear counts at once: hearts, the purr, +3 Stars, done in under a second. The 3 s rub stays as the delight for anyone who keeps rubbing. Backing out re-asks after 2 s.
- **Why:** 22 or more players a week open the petting screen and are not counted (11% of garden arrivals). Roblox's Plant example: the biggest early drop was fixed by making the first action obvious.
- **Build:** `BearNeeds` close rule, `PetCuddle.First`, the award on first contact. Follows the brief's rule 1: a prompt closes only on a saved fact.
- **Measure:** new step 4 to step 5 should be over 95%. Step 3 to step 5 should rise from 53% toward 65%.
- **Lift:** small on D1 by itself, certain, cheap. It unblocks everyone downstream.

### 4. The first gift comes to the player (S)
- **Player sees:** right after the petting, a gift bubble over the Bear. One tap, the crank turns, the egg emerges, the Sun Hat is on the Bear. No walk. The egg machine is introduced later, the first time the player can afford an egg, with the Bear leading.
- **Why:** 24% of engaged players are lost between petting and the machine. This puts a hatch, the thing the ad promised, inside the first two minutes. Roblox: get to the fun fast, give starter items early.
- **Build:** let the first gift's tap open the free egg anywhere (`GiftChain` near rule), move the machine lead to the first affordable egg. No new art.
- **Measure:** step 5 to step 6 should rise from about 76% to over 90%. `Minute3` share should rise.
- **Lift:** medium. High confidence that the step improves.

### 5. Arm the tomorrow hook before the first exit (S to M)
- **Player sees:** the second egg is in the nest from the start. After the hat, the Bonus Egg card: "A second egg! It hatches while you're away." One button, "Tuck it in", cuts to the nest and plays the tuck. Toast: "Sweet dreams! Come back tomorrow to hatch it." Then a Favourite prompt: "Favourite the game to find your egg tomorrow." Then "Let's learn to play!".
- **Why:** only 27% arm the hook today. The deck tour is where sessions end, and the tuck sits behind it. Roblox: end onboarding on a moment of joy and leave visible goals.
- **Build:** course order (a `ConfigService` switch already exists for the order), the card's button, `AvatarEditorService:PromptSetFavorite` from the client, once per save.
- **Measure:** step "Bonus Egg tucked" from 27% to over 45%. `FavPromptAccepted` rate. Then D1 over two weeks.
- **Needs Spencer:** it reverses his beta 60 order (machine, deck, egg, stamp book). Run the two orders as a split on the beta's config key and let the tuck rate decide.
- **Lift:** high on reach, which is half of D1.

### 6. Shorten the deck-to-garden handoff (S to M, sized by item 2)
- **Player sees:** the Bear hatches and the player can act within about 3 seconds. Candidates: the reveal card closes by itself, the stork flight is shorter on a first session, the garden is loaded behind the deck during the Welcome round so there is no hitch, the Bear's "Pet me!" shows the moment the egg opens.
- **Why:** this is the 45% cliff. The curve loses 30 points between 1:00 and 3:20, all inside this handoff.
- **Measure:** step 3 to step 4, and `Minute3`.
- **Lift:** potentially the largest, but low confidence until item 2 shows where the seconds go.

### 7. A ping when the egg is ready (M)
- **Player sees:** after the tuck, "Want a ping when it hatches?", then Roblox's own opt-in prompt. The next day, a Roblox notification: "{pet}'s Bonus Egg is ready to hatch!" Tapping it opens the game at the nest.
- **Why:** it is the only channel that reaches a player who is not in the game. Roblox built it for exactly this, and reports opt-in, CTR and turn-off rates per message.
- **Build:** `ExperienceNotificationService:CanPromptOptInAsync` and `PromptOptIn`; a notification string in Creator Hub; a sender. The API sends at call time, and with about 13 players a day there is often no server running when an egg ripens. So the sender has to live outside the game: a small scheduled job with an Open Cloud key that reads a queue of (user, ready time). That is most of the cost. Check the docs for any scheduling option before building it.
- **Measure:** `PingOptIn` rate, the Notifications tab (needs 100 impressions to show), `Return` with `FromPing`.
- **Limits:** 13+ only, one a day, delivery not guaranteed. No fake urgency, ever.
- **Lift:** medium to high for those who opt in. Opt-in rate unknown.

### 8. Night one hatches a pal (M)
- **Player sees:** the Bonus Egg's card shows a pal silhouette and "?". Tomorrow it hatches into the Bunny with the full arrival hatch. Nights two to seven: the current gifts.
- **Why:** the prize has to beat what the player already has. A second pal does. A common hat does not. Collection is the hook in every pet game that retains.
- **Build:** the nest gift table's first entry, the existing Bunny arrival, and whatever "two pets" needs today (pet slots are next on the roadmap; this may wait for them).
- **Needs Spencer:** it moves the second pet from stamp seven to day two. The stamp card then needs a new stamp-seven prize (a Paint Egg fits the gacha rule).
- **Measure:** `Return` with "egg ready" over tuckers. This is the "return given hook" half of D1.
- **Lift:** high if it lands. Medium confidence.

### 9. The pet finds something while you are away (S to M)
- **Player sees:** on leaving the deck or at the tutorial's end: "{pet} will look for treasure while you're gone." On a return after 4 h or more, the pet runs over and drops what it found.
- **Why:** offline progress is the most cited reason Grow a Garden players return. It makes every return pay.
- **Build:** a timestamp on the save, a small capped roll on join, one animation. Stars only at first.
- **Measure:** `Return` counts by day; sessions per user per week.
- **Lift:** medium on D7 more than D1.

### Later, after D1 holds above 5%
- **Visiting pals.** With 13 players a day the shared garden is empty for a new player. Saved pets of recent players (or friends) wandering the garden would make it feel lived in without needing concurrency. M to L.
- **Invite at a happy moment** (`SocialService:PromptGameInvite` after the second pal hatches). Co-play days are a Home ranking signal. S.
- **Make the daily loop visible** (roadmap item 4): one end-of-session card that names tomorrow's single best thing. Do it after items 5 and 8 so the card has something worth naming.

### Do not do
- Countdown pressure, loss streaks, or a ping that is really an ad. Against our rules and Roblox's.
- More daily-reward systems. We have seven.
- More ad spend to "get data faster". Ad users do not count toward Home ranking, the cost per play is about 15 times Roblox's stated average, and nine in ten clickers leave at the game page. That is a listing question for the Dec 8 read, not a retention one.

---

## 6. Suggested order of work

1. Items 1 and 2 this week. One is server-only, the other needs no build.
2. Items 3 and 4 together as one beta slice. Read steps 4 to 6 after four days of traffic.
3. Item 5 as a config split. Read the tuck rate after four days.
4. Item 6, sized by the playthrough.
5. Items 7 and 8 together: the ping needs a prize worth pinging about.
6. Read D1 in two-week blocks from the day item 5 goes live. Target 5%.

---

## Sources

Roblox, first party:
- Retention (D1 core loop and onboarding, D7 progression, D30 content and social; fun "in 5 minutes or less"): https://create.roblox.com/docs/production/analytics/retention
- Onboarding (teach essentials, get to the fun quickly, leave players wanting more, moments of joy): https://create.roblox.com/docs/production/game-design/onboarding
- Improving onboarding through funnel events (Plant: 100% to 29.5%, fixed with an icon over the pots): https://devforum.roblox.com/t/improving-onboarding-through-funnel-events/3064458
- Discovery signals (play-through, first-play bounce under 60 s and 61 to 180 s, play days per user, co-play days; ad-acquired users not counted in ranking): https://create.roblox.com/docs/discovery
- Experience notifications (13+, opt-in prompt, one a day, 100 visits, guidelines, launch data, analytics): https://create.roblox.com/docs/production/promotion/experience-notifications
- Creator Rewards (5 Robux a day per Active Spender with 10+ minutes; replaced engagement-based payouts in July 2025): https://create.roblox.com/docs/creator-rewards and https://devforum.roblox.com/t/introducing-creator-rewards-earn-more-by-growing-the-community/3777628
- `AvatarEditorService` (PromptSetFavorite): https://create.roblox.com/docs/reference/engine/classes/AvatarEditorService
- Engagement rewards feature package: https://create.roblox.com/docs/resources/feature-packages/engagement-rewards
- Retention by acquisition source: https://devforum.roblox.com/t/analytics-view-retention-by-acquisition-source-and-select-your-benchmark-set/4010157
- Ads Manager (average cost per play under $0.01 for Maximize Plays): https://devforum.roblox.com/t/ads-manager-updates-acquire-new-users-continuous-campaigns-and-more/3862159

Developers and analysts (anecdotal; treat as direction, not proof):
- Ad traffic lowers engagement metrics: https://devforum.roblox.com/t/sponsored-ads-traffic-degrades-the-engagement-metrics-used-for-discovery-causing-paid-acquisition-to-harm-organic-ranking/4838351
- Daily rewards A/B with no lift: https://devforum.roblox.com/t/do-daily-rewards-actually-keep-players-retention/3556728
- GameAnalytics 2025 Roblox report (short-session games under 10% D1; median D1 about 10% for large games): https://www.gameanalytics.com/reports/2025-roblox-report
- Grow a Garden, offline growth as the return driver: https://jens.substack.com/p/gamification-of-user-engagement and https://www.pcgamer.com/games/survival-crafting/i-played-the-roblox-hit-thats-pulled-in-10-billion-visits-and-while-im-not-sold-on-it-i-can-see-how-its-cultivated-a-mass-following
- Small-game ad economics: https://rowatcher.com/news/is-roblox-advertising-worth-it-for-games-under-1k-daily-players

Per-game teardowns (Adopt Me, Pet Simulator 99, Grow a Garden first sessions) are in `research/ONBOARDING-RESEARCH-2026-11-23.md` and are not repeated here.
