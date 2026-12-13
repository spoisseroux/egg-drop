# Fable audit: Hatch a Handheld Pal (2026-12-13)

Read-only. From the repo, the docs and the captures on file. I did not play the build, open Studio or read Creator Hub today. **[guess]** marks inference.

## The 10-line summary

1. The game is not failing at one step. It has never met its audience: about 250 players ever, all from paid ads, all adult accounts (the known 16+ label). Home and Search have given 0 plays.
2. Of what we can measure, **return is the worst number**: D1 about 2.6% (2 of 76), D7 0. About a quarter of new players arm the "egg hatches tomorrow" hook and almost none come back for it.
3. The second-worst is the minute after the first hatch: 47% of players in the garden never complete the first petting (202 to 107).
4. **The fixes for that step are built and switched off.** Retention slices 3, 4 and 5 have sat on the beta since Dec 5 to 9. Live is still v1210 from Dec 3.
5. The title promises hatching pals. The live game has **two** pals: the Bear (always, no surprise) and a Bunny at 7 stamps or 400 Stars. Every egg after the first gives a hat, a colour or a toy. That is the biggest design gap for both retention and virality.
6. The art is good. The icon and ads read in a second: bear, egg, handheld. The 3D garden does not match them: the pet is a small white dot beside the avatar.
7. The merge deck is a solid 2 to 3 round toy. It is not yet an engine by itself, and on a phone the handheld frame leaves the board about a sixth of the screen.
8. Sharing: one rare-hatch chat line and a friends Daily board. No invite, no notification, no share moment, no reason to bring a friend.
9. Income: 2 passes and 5 Star packs, set up correctly (PolicyService, receipts). Earnings $0. At realistic spend, $100 a month needs roughly 500 to 1,000 daily players.
10. Effort is going to polish players never see: 86 beta builds, 233,000 lines of Luau, about 50 runtime switches, for 250 players. Ship what is built, measure, and stop adding systems.

## 1. Why it hasn't taken off

| Bottleneck | Evidence | Verdict |
|---|---|---|
| Not seen | 100% of plays from ads. Home Recommendations 0, Search 0 (`growth-2026-11-26/CREATOR-HUB-2026-11-25.md`). Roughly $35 to 40 of ads, lifetime [estimate]. | Real, and it will stay real until retention gives Roblox a reason to recommend it. |
| Not clicked | CTR 1.7% on both ads. | Fine. The creative is not the problem. |
| Clicked, not played | 762 clicks, 79 plays: about 10% (`growth/2026-12-03-early-read.md`). | **Large and unexplained.** Nine in ten leave at the game page. [guess] adults landing on a kids' game page; plays also lag 48 h. Needs the Dec 8 read. |
| First minutes | 75% in at 1 min, 45% at 3:20, 30% at 5 min. 87% reach the Bear, 46% pet it. | Leaks hard at the deck-to-garden handoff. |
| No reason to return | D1 2.6%, D7 0. About 62 players a week tuck an egg; about 2 return. | **The dominant one we can measure.** |
| No sharing | Friends: 2 plays in 56 days. No invite or share code in `src/` (grep: no `SocialService`, no `CaptureService`). | Absent, but it cannot matter at 13 players a day. |

**The honest limit:** every number is from adults clicking an ad for a kids' pet game. We do not know if 9 to 13 year olds like it. No amount of polish answers that; a few real kids on phones would.

**Is the concept clear in 5 seconds?** The icon: yes (`qa-2026-11-30-beta64/icon/icon-FINAL.png`). The title: "Hatch" and "Pal" land; "Handheld" is an adult's word [guess]. The mismatch is after the click: ad A sells a big glossy Bear bursting from an egg, ad D shows eight differently coloured pals. The player gets one white Bear and a merge board.

## 2. The first 10 minutes on a phone

Timings from `retention-2026-12-03/R2-STOPWATCH.md` (the live course) and `onboarding-2026-11-26/FIRST-3-MINUTES.md`.

| Time | What happens | Verdict |
|---|---|---|
| 0:00 | Loading screen, up to 25 s, Skip at 10 s (`src/first/LoadingScreen.client.lua:21`). | The longest wait comes before any play. A quarter are gone by 1:00. |
| ~0:15 | Welcome round: 3 drops, a chain, the egg cracks. 6 s. | **Good.** 90% merge. Over almost too fast. |
| ~0:25 | Stork, 5 s. "Click the egg!", 3 taps. Untapped it waits 22 s. | Charming once. The egg always holds the same Bear. |
| ~0:40 | Reveal card, then 2.9 s of nothing, then "Pet me!" with a "+14" toast on top of it. | A pause right where the game changes genre. |
| ~0:50 | Petting: a tap alone greets and closes the ask (`BearNeeds.lua:359`); the reward needs a 3 s rub (`PetCuddle.lua:17`). Then the screen holds 5.3 s. | **The measured cliff.** Tappers fail and are never asked again. |
| ~1:10 | "Free egg at the machine!" A 149-stud walk, 11 to 13 s. | A chore in minute two. |
| ~1:30 | Crank, 6.6 s. A Rare Sun Hat. | Good moment. It is a hat, not a pal. |
| ~1:45 | "Let's learn to play!" Deck tour and the first real round. | Fine. This is where the toy comes back. |
| ~3:30 | Tuck the Bonus Egg ("hatches while you're away", 8 h), the stamp book, "Tutorial complete! +5". | The only tomorrow hook arrives after 55% have left. |
| 4 to 10 | Free play: rounds (5 to 12 Stars), eggs (8 to 25 Stars), dress up, Dash, park. | No goal is stated. 13% reach ten minutes. |

**Tedious or fun?** The beats are charming and well made. The problem is count and order: the fun toy (dropping balls) stops at 0:25 and does not return for over a minute, and the player is watching or walking for about 36 s of that. It is a guided tour of systems. A kid wants a second surprise, not a second lesson.

The beta already cuts most of this: `petfirst`, `gifthere`, `handoff` and the `order4` split (`src/shared/Onboard.lua:123`, all default off). None of it is live.

## 3. Core loop

**The loop:** play a round, win Stars, crank an egg, get an item, dress the pal. An egg every 2 to 3 rounds is a good pace.

**The deck.** Good bones: chains, three stamps, personal bests, a shared Daily. A fair "one more round" for a few rounds. One problem:
- On a phone the handheld shell takes most of the screen (`qa-2026-12-09/deckfeel2-renders/contact.jpg`). The well zoom was deferred from deck feel 2. It should not have been.

**The pet loop.** Wide, not deep. Six stats, bond levels, tricks, play dates, Dash, finds, fruit, snacks, the nest. Each is small and none of them changes what the player wants next. There are about 23 outfit bases, 55 colours, 25 deck plates, 14 ball themes and 6 toys, but **2 pals**. Items never duplicate (owned picks leave the pool), which is fair and also removes the chase.

**The "one more" pull today:** the next egg. It is weak because the result is always an accessory for the same Bear.

**What is missing:** a collection of pals. Three designed babies (Ovelle, Tikket, Nuum) and three rare variants sit retired in `PetCatalog.lua` with rig definitions in `NewBabyRigDefinitions.lua`. "Hatch a pal" should mean an egg where you do not know who comes out.

## 4. Virality on Roblox

**What exists:** pets share one garden; a server-wide rare-hatch line (live since v1204); the Daily friends board; play dates. A Favourite prompt is on the beta, off.

**What pet and hatch games spread on, as mechanics:**
1. A hatch other players **see happen**, with a rarity they understand at a glance.
2. A pet that is a status object: big, visible, obviously rare from across the map.
3. A reason to be in the same server as a friend.
4. A handover between players (trading or gifting).
5. Something new each week to talk about.

We have a thin version of 1 and nothing for 2 to 5. Our rarest thing is a 1% finish on a hat. The pet is too small to show off (`g1-renders/r3-02...jpg`; the 1.39 scale is beta only). The listing sells "No trading" as a feature.

**The clip-worthy moment we should own:** a kid cranks the machine, the egg shakes on the handheld screen, cracks in three crunchy taps, and a pal nobody in the server has seen pops out. Every pet in the garden turns and cheers. Three seconds, readable in a vertical frame, sound on. The crank, the ASMR crack and the announce line are all built. The missing part is that the thing inside is worth screaming about.

**Built-in sharing to add (never rewarding off-platform posts):** `PromptGameInvite` after a pal hatch; the Friend Egg paid when the friend returns on day 2 (already designed in `SOCIAL-DESIGN.md`); a group; creators with codes later.

## 5. Income

**Today** (`src/shared/StoreCatalog.lua`): 2× Stars pass 299 R$, Supporter 99 R$, Star packs 39 to 499 R$, a one-time Starter 49 R$. Receipts are exactly-once (`StoreService.lua:166`, `PurchaseState.lua`). Paid random items fail closed for restricted players (`PaidRandomPolicy.lua:1-4`). This is clean. Earnings: $0.

**Why $0:** 13 players a day, most gone in 5 minutes, and nothing to want. Stars buy hats.

**Rough maths (my assumptions, not measured):** 1 to 2% of daily players pay, about 100 R$ each, 70% reaches us, DevEx near $0.0038 per Robux (check the current rate).

| Daily players | Weak monetization | Good (3× that) |
|---|---|---|
| 100 | $8 to 16 a month | $25 to 50 |
| 1,000 | $80 to 160 | $250 to 500 |
| 10,000 | $800 to 1,600 | $2,500 to 5,000 |

Premium Payouts add a little on top and need nothing built. Paid traffic cannot close this: at $0.16 a play and 2.6% D1, a player who returns once costs about $6.

**The plan, in order, inside the rules:**
1. Now, free: confirm private servers are on (free or cheap) and Premium Payouts show in Creator Hub.
2. With pals in eggs: Stars become worth buying. No new product needed.
3. At 200+ daily players: two convenience passes. "Hatch ×3" (three cranks in one go) and an extra pal slot. Neither sells power or a cosmetic directly.
4. At hundreds of daily players: the season pass, generous free track, premium track of event eggs with odds shown.
5. Rewarded video: skip. Roblox does not show ads to under-13s [check], and it cheapens a cozy game.

## 6. Scope and focus

- Since live v1210 (Dec 3) there have been 7 beta builds. Live players have seen none.
- The build that fixes the measured cliff waits on a manual test pass. The ads ended Dec 6, so live traffic is near zero, and the new V4 funnel and `Return` events are collecting nothing.
- Too many systems for the audience: 6 egg types, 6 stats, bonds, medals, levels, Dash, finds, fruit, den, grove, two parks, stamps, quests, This Week, the Daily, the weekly Daily egg, the nest. A new player needs three: the deck, the egg, the pal.

**Stop for now:** garden guests (my own design; its D1 effect is a guess, and it is M to L), growth stages, the sprout pot, v4 MGO, Clip Studio, world reskins, UGC, cartridges, Tug of War, more deck feel.

**Ship live now:** retention slices 1, 3, 4, 5. Then G1 (pet scale, mine, come) and deck feel 2 after one phone check each.

**Rules I would revisit (not planning around breaking them):**
- "Retention before traffic": right, but a fix cannot be read without about 300 new players per test. A small, steady ad spend is the measuring tool, not growth.
- "No trading" as a listing line: keep the rule, drop the boast, and build gifting.
- "The handheld is the hook": true in ads. In play it should not cost the board its size.

## 7. Top 10, ranked

**This week**

| # | What | Why | Metric | Size | Type |
|---|---|---|---|---|---|
| 1 | Ship retention slices 1, 3, 4, 5 live: `petfirst`, `gifthere`, `handoff` on, `order4` at 50%, V4 funnel and `Return` events. | The measured cliff has a built fix. | Garden to first pet 53% to 70%+; in at 5 min 30% to 40%. | S | Live |
| 2 | Get the numbers: the Dec 8 read, then one weekly read. Watch 3 to 5 kids aged 9 to 13 play a fresh save on a phone, screen recorded. | We are tuning for adults. | Where real kids stall. | S | None |
| 3 | A measuring ad run: $5 a day for 6 days on the fixed build, ad A. | No traffic, no reading. | 300 new players; V4 funnel by arm; D1. | S | Ad (needs your OK) |

**Next**

| # | What | Why | Metric | Size | Type |
|---|---|---|---|---|---|
| 4 | **Pals come from eggs.** A Pal Egg with 6 to 8 pals, rarity tiers, odds shown, starting from the retired babies. The first egg is a real surprise. | It is the title, the chase and the clip. | D1, D7, eggs per session. | L | Beta, then live |
| 5 | Night one hatches a second pal (R8), plus an end-of-session card: "Come back tomorrow: a new pal hatches." Days together chip. | The hook exists and does not pull. | D1 to 5%, then 8%. | M | Beta, then live |
| 6 | Pet presence live: scale 1.39, the "mine" heart, come-to-me. | The pal is the product and it is a dot. | Session length; petting rate. | S (built) | Live |
| 7 | Deck fills the phone during a round (well zoom), then deck feel 2 live. | The engine is too small to enjoy. | Rounds per session. | M | Beta, then live |
| 8 | Game-page conversion: thumbnail 1 from a real hatch capture, a short video, check what the page shows an ad clicker. | 90% of clicks do not play. | Plays ÷ clicks 10% to 20%. | S | Listing (needs your OK) |
| 9 | Social starter: invite prompt after a pal hatch, the Friend Egg, and the whole garden celebrating a rare hatch. | The only free traffic we can make. | Friend-sourced plays; co-play days. | M | Beta, then live |
| 10 | Income foundations at 200+ daily players: private servers, Hatch ×3 pass, pal slot pass. Season pass later. | Nothing to sell to nobody today. | Payer %, Robux per daily player. | S to M | Live |

## 8. Questions only you can answer

1. What did Dec 8 show? I need: impressions by source, plays ÷ clicks, D1 and D7 by cohort since Dec 3, session length, phone vs PC share, deck rounds per session (DeckEvents), payers and Robux earned.
2. How far is the game from 100 HEP, and is there a plan to get there other than ads?
3. Can you get 3 to 5 kids to play while you watch or record?
4. Pals from eggs: yes? Which roster: the retired babies, or new Bear-family species?
5. What does "income generating" mean to you: $100 a month or $5,000? It changes how much traffic we chase.
6. A monthly ad budget for measuring (about $30 to 60)?
7. Will you agree to a two-week feature freeze, and to S-size switch flips going live without the full review chain?
8. Did you record the deck feel 2 phone clip? It blocks that build.
9. "No trading": does gifting between friends fit your rule?
