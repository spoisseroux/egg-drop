# Deck v2: score matters, tension, things to chase

Fable (creative lead), 2026-12-02. Design only, nothing built. Follows `APPROACH.md` ("Aim pays" is on the beta). Every number marked *(bench)* is a starting value to be set from the bot bench and then from live data.

**One rule for Opus:** all rule changes land in **one** `BoardRoundSim` bump (`Version = 2`, chosen by the server in the spec, e.g. `spec.rules = 2`, behind `FeatureFlags.DeckStars`). A v1 spec must replay byte for byte as today. The Welcome round stays v1 for good.

## A. Star rating (three stamps)

A round earns 0-3 stamps. Stamps only count on a win.

| Stamp | Earned by | Notes |
|---|---|---|
| **Goals** | all goals met, no overflow (today's win) | Easy spam still gets this 75-85% of the time. Unchanged rules. |
| **Tidy** | pile at or under the tidy line at the end (today's `bonusHeight`) | Unchanged rule, now visible during play (section D). |
| **Sharp** | per heat, below | The skill star. Score finally matters. |

**Sharp rule per heat** (revised after `bench-2026-12-02.txt`; a "clear" is two Vs merging, already `cleared` and +100 in the sim):

| Heat | Sharp is earned by | Bench says (of winning rounds) |
|---|---|---|
| Easy | score >= **1200** | random about 8%, careful about 33%. No clears happen on Easy. |
| Medium | score >= **1150**, or a clear | score alone: random about 10%, careful about 25-30%, expert about 35%; clears add 2 / 11 / 14%. |
| Hard | a **clear** | random 54%, careful 49%, expert 86% of rounds, but spam rarely wins Hard, and stamps need a win. Scores do not separate on Hard at all. |
| Daily | score >= **2100** *(bench: needs Daily percentiles; careful p50 is 1950)* | clears are too common in 36 drops (74-100%) to be the rule. |

What the bench overturned:
- A tier V is made in 91-100% of rounds on every heat, so it cannot earn anything.
- Score separates skill only at the top end (Medium random p90 1160 against careful p65 1060), so the first draft's setting rule cannot be met. Sharp will be a modest separator on bots; the win itself (aim goals on Medium, the line on Hard) still does most of the work.
- Direct hits (p50 0 for every bot) and peak chain do not separate. No stamp depends on them. Still count direct hits and log them: real players aim better than these bots, and live data may make them a rule later.

**Pay** (inside the sim: `reward = 6 + 2 tidy + 2 sharp`; heat multiplier, pass and Supporter as today):

| Stamps | Easy | Medium | Hard |
|---|---|---|---|
| 1 | 5 | 6 | 9 |
| 2 | 6 | 8 | 12 |
| 3 | 8 | 10 | 15 |

- Ceiling rises from 8 to 10: **+25% for a perfect round**, the safe cap. Expected average on Medium: careful kid about +8-12%, spammer about +3% (one win in ten).
- Miss pay stays +2 (flat, as now). No pay cut anywhere.
- New in the v2 result: `stars`, `sharp`, `jackpot` (a clear happened), `directHits`, `peakDanger`, `saves`, `sharpTarget`. Direct hits must be counted in the sim if they are client-only today (they do not pay; they are for the card and analytics).

**Result card** (DeckResults, above the Star centrepiece): three stamp slots in a row, labelled Goals / Tidy / Sharp.

1. Headline lands (as now).
2. Stamps thunk in one at a time, 0.35 s apart: rubber-stamp thunk with a paper crunch, each a step higher in pitch, one haptic tick each. A missed stamp shows hollow and silent.
3. Payout counts into the Star as "6 +2 +2", one tick per part.
4. Three of three: sparkle sweep across the stamps, a chord, the pet peek cheers.
5. One line under the stamps names the nearest missed stamp: "Sharp: 1150 points. You got 1080." / "Sharp: merge two of the biggest ball." (Hard) / "Tidy: keep the pile under the dotted line."

Headlines: 3 "Perfect round!", 2 "Great round!", 1 "Round won!", 0 as today. Hard's picker bullet "3 goals" stays; picker pay text becomes "6-10".

## B. Personal best per layout and heat

- **Saved (server):** `profile.deckBests["<layout>|<heat>|<goal variant>|v2"] = { score, stars }`. About 24 small keys. Written only after the lockstep replay verifies. `bestScore` (overall) stays.
- **Before the round** (goal intro card): "Best ★★☆ 480". First time: "No best yet".
- **During:** a small "BEST 480" chip under the score. When the score passes it, the chip flips to "NEW BEST" once, with a soft rising tick. No pause.
- **After:** a "New best!" ribbon across the result headline, old score sliding out, new one in (480 → 560), short fanfare. Only when a previous best is beaten. A first score shows "Best saved: 480" quietly. A stars best without a score best shows "New best: ★★★".

## C. Daily layout

**What it is:** one round a day that everyone shares. Fourth tile on the heat picker: **"Daily"**, with "New layout in 5 h" (a label, not a gameplay timer). Unlocks after 5 finished rounds.

**Rules (server builds the spec from the UTC day number, nothing from the client):**
- Layout = `Order[day % 6 + 1]`; seed derived from the day; same ball queue and item slots for everyone.
- Medium line, bag and aim goals; **36 drops** (6 bags) instead of 24. This is where the tier V chase and the line really bite.
- Unlimited tries. The queue repeats, so learning it is the mastery. Best score of the day counts.
- A round started before midnight UTC counts for its own day.

**Reward:** each try pays like a Medium round (36 drops for 24-drop pay, so no farming edge). First Daily finished each day: **+3 Stars** ("Daily played"). No cosmetic rewards (gacha rule). Later option: 5 Dailies in a week adds one free egg.

**Saved:** `profile.daily = { day, best, stars, tries, paid }`, plus an OrderedDataStore `DeckDaily_<day>` (userId → best), written only on improvement, at most once per 30 s per player.

**Board** ("Today's board", opened from the Daily intro card and the result card):
1. **Here:** players in this server, live. Built first.
2. **Top today:** global top 20 from the ordered store, refreshed every 60 s per server.
3. **Friends** (later slice): up to 25 friends, in-server and online first, read from the ordered store, cached per session.

Result card strip: "Today: 720 · 2nd here". Taking first place in the server posts one server line per player per day: "Mika leads today's Daily: 920".

## D. Tension without timers

All presentation reads `host.danger` and the board; pace, drop speed and physics do not change.

**The pile**
- **Tidy line** drawn as a dotted line with a small stamp icon. While the pile is over it the Tidy stamp in the header dims; back under, it relights with a tick. This is tension from a prize at risk, not from losing.
- **Danger build-up** (only once the meter is armed): warm (danger 0.35+): the red line pulses, a low heartbeat sits under the music. Hot (0.7+): edge glow in the faceplate colour, balls over the line shiver, label "Too tall!" at the line. The heartbeat speeds up with the grace meter.
- **"Phew!"** callout and an exhale sound when danger falls from hot to under 0.35 after a merge. Counted as a save.
- Loss card says why: "The pile stayed over the line."

**The big one**
Revised after the bench: a V is made in almost every round, so the first V is a small beat and the **jackpot is the clear** (two Vs merging).

- **Tier ladder:** five pips (I-V) beside the board, lit to the biggest ball made this round, with a sixth "burst" pip on Medium, Hard and Daily. With one V on the board that pip pulses and reads "Make another!".
- **"Big one!"** on the first V of a round: a short callout, a heavier crunch, one haptic thump. No bonus. It fires nearly every round, so it stays small.
- **Jackpot** on a clear: white flash, zoom punch (no sim pause), a deep layered crunch with a bass drop and coin shimmer, long haptic, "JACKPOT!" callout, the two Vs burst into a shower. Score: today's +100, **no new bonus** (one less rule change). The Sharp stamp locks in on the spot on Medium and Hard.
- How often (bench, all rounds): Easy never; Medium careful 11%, expert 14%; Hard about half, expert 86%; Daily 74-100%. So it is a rare treat on Medium, the thing to chase on Hard, and expected on the Daily, where a second clear in one round gets "DOUBLE JACKPOT!".

**Per heat**

| | Rules change | Presentation |
|---|---|---|
| Welcome round | none (v1) | none of this |
| Easy | none; Sharp score only | tidy line, ladder to V, "Big one!"; no jackpot, danger FX rarely fire |
| Medium | Sharp (score or clear) | all |
| Hard | Sharp (clear). **Line unchanged:** it already bites (overflow random 37%, careful 41%, expert 8%), so the earlier `armAfter` idea is dropped | all |
| Daily | 36 drops; Sharp score | all. Overflow is only 4-9% on Medium's line: bench the Daily on Hard's line and keep it if spam overflows 15-30% and careful stays at or under 10% |

The seeded tier III fallback from the first draft is dropped: nobody needs help reaching a V. Do not touch the Medium bag.

**Must not change for new players:** the Welcome round; Easy's rules and win rate (same seeds must give the same wins as today); a new save's first three rounds show stamps and pay, but no best chip, no Daily tile, no board, no danger FX.

## E. Instrumentation (`EconomyAnalytics.event`, server, at round end)

Three custom fields only, so the main event packs them. Keep `RoundWon` / `RoundLost`.

| Event | Value | Fields |
|---|---|---|
| `DeckRound_<easy/medium/hard/daily>` | score | 1 `layout:variant` · 2 `s2|g2/2|win` (stars, goals, end: win / miss / overflow / timeout / quit) · 3 `t4|d3|c2|h7|p62|gap3|r2` (max tier, direct hits, peak chain, end height, peak danger %, mean drop gap bucket, lifetime rounds bucket: 1-3, 4-12, 13-50, 51+) |
| `DeckStars` | stars | heat, layout, rounds bucket |
| `DeckJackpot` | drop number | heat, layout |
| `DeckNewBest` | new score | heat, layout, `score` or `stars` |
| `DeckAbandon` | drops used | heat, layout, stage reached |
| `DailyPlayed` | try number today | stars, rounds bucket |
| `DailyBoardOpened` | 1 | tab |

Funnel (`LogFunnelStepEvent`, "Daily"): tile seen → started → finished → board opened → played the next day.

The drop-gap bucket and the aim spread tell us who spams on real players. **Needed from the data agent now:** score distribution per heat, win and tidy rate, heat pick share, rounds per session, share of players reaching round 4 and round 12.

## F. Build order

| # | Slice | Spencer play-tests | Bench targets (`DeckAimBench`) |
|---|---|---|---|
| 1 | **Bench + events.** Bench reports score percentiles, max tier, peak height and overflow per bot and heat. `DeckRound` events (safe for live, nothing visible). | Nothing. Read the table with me. | Sets every *(bench)* number above. |
| 2 | **Stars** (sim v2: stamps, pay, jackpot score, new result fields; result card). | 5 spam and 5 aimed Medium rounds: spam mostly 1 stamp, aimed 2-3. He can say why he missed a stamp. 3 Easy spam rounds still win. | Bench must report stamps per round (not only per win). Sharp rate of all rounds: Easy random ≤10%, careful 25-40%; Medium random ≤12%, careful 25-40%, expert ≥40%; Hard random ≤20%, expert ≥70%. If Medium careful lands under 25%, lower the score to 1100, never below random's p75. Careful ≥1.5x the spammer's Stars per round on Medium. Average pay: careful ≤+15%, expert ≤+25% over today. Easy wins identical to v1. |
| 3 | **Personal bests.** | Replays a layout to beat his score; "New best!" feels earned, not constant. | None (no rule change). |
| 4 | **Tension juice** (tidy line, danger, ladder, "Big one!", jackpot on a clear). Presentation only. Sound by Fable. | Chases the second V on Hard and feels the pile; a Medium jackpot feels like a clip moment, not routine; pace as crunchy as before; red line explains itself. | No rule change, so only a check: jackpot (clear) rate stays Medium 2-15%, Hard 40-86%, Easy 0. |
| 5 | **Daily + Here board + Top today.** | Plays the Daily three times, improves, sees himself on the board from a second account. | Daily (36 drops): report score percentiles and set the Sharp score at careful p60-65 (starting 2100); overflow spam 15-30%, careful ≤10% (try Hard's line); double clear rate reported. |
| 6 | **Friends board**, weekly Daily egg, Hard line tuning from live data. | A friend's score is there to beat. | From live `DeckRound` data, not bots. |

Beta only until Spencer has judged each slice. Each beta publish adds its row to `V3-TEST-PASS.md`.
