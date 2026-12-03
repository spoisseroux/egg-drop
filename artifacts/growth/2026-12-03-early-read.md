# Dec 3 early read: ads and first-session funnel

Read on 2026-12-03, early afternoon ET, from Ads Manager and Creator Hub (universe 10774758591). Read-only; nothing was changed. The campaigns have run about 2.5 days and end Dec 6, 11:59 PM ET. **Plays can lag up to 48 h.**

## Ads (v1204, $2.50/day each)

| | A "hatch a pal on your handheld" | D "dress up your handheld pal" |
|---|---|---|
| Status | Active | Active |
| Spent | $6.50 | $6.51 |
| Impressions | 20,902 | 23,678 |
| CTR | 1.7% | 1.7% |
| Clicks | 348 | 414 |
| Plays | 37 | 42 |
| Play rate (plays ÷ impressions) | 0.177% | 0.177% |
| Plays ÷ clicks | 10.6% | 10.1% |
| Cost per play | $0.176 | $0.155 |
| Playtime, total (per play) | 2.3 h (3.7 min) | 3.5 h (5.0 min) |

**No winner yet.** The play rates are the same. The rule is 1.3× the other's play rate and 15+ plays. The playtime gap is on about 40 plays each: too thin to trust.

## Last 7 days

| Metric | Value | Trust |
|---|---|---|
| D1 retention, Dec 1 cohort | 2.63% (2 of 76) | Too thin. One cohort, two people. |
| D1, Overview 7-day average | 2.53% | Too thin |
| D7 | 0.00% shown (56-day view) | Meaningless for now: no v1204 cohort is 7 days old |
| New users, Dec 1 cohort | 76 | Count |
| DAU / new users, daily average | 23 / 22 | Averages over mostly empty days before Dec 1 |
| Average session | 5.7 min (new users 5.6) | Inflated by Nov 30 (very few users, about 16 min). New users read off the chart: about 4.3 min Dec 1, 6.5 min Dec 2 |
| Still playing at 5 min (new users) | 30.26% | Usable |
| Qualified play-through from impressions | Not shown for ads (conversion "N/A"); Home Recommendations has 0 plays | Not available |

New-user leave curve, read off the chart (approximate): about 75% still in at 1 min, 60% at 2 min, 45% at 3 min 20, 30% at 5 min.

## Onboarding funnel (by user, 7 days, data updated Dec 3 12:00 PM)

| Step | Users | From previous step | Of all |
|---|---|---|---|
| 1 Board ready | 233 | | 100% |
| 2 First merge | 211 | 90.6% | 90.6% |
| 3 Bear met | 202 | 95.7% | 86.7% |
| 4 In the garden | 202 | 100% | 86.7% |
| 5 First pet | 107 | **53.0%** | 45.9% |
| 6 Followed the Bear to the machine | 83 | 77.6% | 35.6% |
| 7 Toy given | 16 | 19.3% | 6.9% |
| 8 Nest tucked | 13 | 81.3% | 5.6% |
| 9 Second round done | 13 | 100% | 5.6% |
| 10 Five minutes | 12 | 92.3% | 5.2% |
| 11 Ten minutes | 8 | 66.7% | 3.4% |

### Steps 7–11 are wrong: do not use them

The dashboard names "7. Toy given" as the biggest drop. It is a measurement fault, not player behaviour.

- Step 7 fires only on equipping a toy after `board.toyBought` (`src/server/init.server.lua:3019`). That flag is set only by a paid toy buy (`:3018`) or a daily Toy Egg (`:2609`). The free gift toy does not set it.
- The current guide never asks for a toy: its order is Pet, Nest, Deck (`src/client/OnboardV2.lua:735`), and the gift chain holds the toy invite until the course ends (`src/client/GiftChain.lua:263`).
- The funnel is strictly linear (`src/server/FirstSession.lua`, `advanceV3`), so everyone without step 7 is also missing from steps 8–11.

Custom events for the same 7 days (daily average × 7; `FirstPet` gives 107, matching funnel step 5):

| Event | Users | Of 233 |
|---|---|---|
| `FiveMinutes` | 70 | 30% (funnel says 5%) |
| `TenMinutes` | 30 | 13% (funnel says 3%) |
| `SecondRound` (a round started after the Bear) | 81 | 35% |
| `Early_SecondRoundDone` | 73 | at least 31% (funnel says 6%) |
| `Early_NestTucked` | 62 | at least 27% (funnel says 6%) |
| `AllSet` | 66 | 28% |
| `GiftShown` | 129 | 55% |
| `Early_FollowedBearToMachine` | 31 | reached the machine before a pet counted |
| `Early_ToyGiven` | 12 | |

## Worst real drop-off: In the garden → First pet

202 → 107. **95 players (47%) never get a counted pet.**

Likely reasons (the first two are inferences, not proven):

1. **Leaving.** Many new users are gone within the first 2–3 minutes (curve above), and this step sits right there. The data cannot split leavers from players who stayed and did not pet.
2. **"Pet me!" closes without a pet.** Checked in code: a greeting alone closes the prompt (`src/client/BearNeeds.lua:358-359`, `Needs.closed("needHi")`). A counted pet needs the server's petting award (`init.server.lua:1443-1452`), and the first visit's heart takes about 3 s of rubbing (`src/shared/PetCuddle.lua:17`). A player who greets, or opens the petting screen and backs out, is not asked again. `GiftShown` (129) above `FirstPet` (107) fits this: some players moved on to the gift without a counted pet.

Not checked: which runtime switches are on in live ConfigService (the code ceilings open on live), and no playthrough was done.

## Recommended fix

**Keep "Pet me!" open until a pet is actually awarded**, not just greeted. A player who greets or backs out gets asked again.

Before building, do one fresh-save phone playthrough of that moment to see whether the rub itself is the obstacle.

Related, for reading Dec 8: steps 7–11 will stay wrong until Toy given is taken out of the linear chain (a funnel change; step numbers should not be silently reused). Until then, use the custom events above.
