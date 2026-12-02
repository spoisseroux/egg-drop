# Deck v2: score matters, tension, things to chase

Fable (creative lead), 2026-12-02. Design only, nothing built. Follows `APPROACH.md` ("Aim pays" is on the beta). Every number marked *(bench)* is a starting value to be set from the bot bench and then from live data.

**One rule for Opus:** all rule changes land in **one** `BoardRoundSim` bump (`Version = 2`, chosen by the server in the spec, e.g. `spec.rules = 2`, behind `FeatureFlags.DeckStars`). A v1 spec must replay byte for byte as today. The Welcome round stays v1 for good.

## A. Star rating (three stamps)

A round earns 0-3 stamps. Stamps only count on a win.

| Stamp | Earned by | Notes |
|---|---|---|
| **Goals** | all goals met, no overflow (today's win) | Easy spam still gets this 75-85% of the time. Unchanged rules. |
| **Tidy** | pile at or under the tidy line at the end (today's `bonusHeight`) | Unchanged rule, now visible during play (section D). |
| **Sharp** | final score >= the heat's target, **or** a tier V was made | The skill star. Score finally matters. |

Sharp targets *(bench)*: Easy 250, Medium 400, Hard 600, Daily 800. Setting rule: round to 50, at the careful kid's 55-65th percentile of winning rounds and above spam's 90th percentile.

**Pay** (inside the sim: `reward = 6 + 2 tidy + 2 sharp`; heat multiplier, pass and Supporter as today):

| Stamps | Easy | Medium | Hard |
|---|---|---|---|
| 1 | 5 | 6 | 9 |
| 2 | 6 | 8 | 12 |
| 3 | 8 | 10 | 15 |

- Ceiling rises from 8 to 10: **+25% for a perfect round**, the safe cap. Expected average: careful kid about +10-15%, spammer about 0.
- Miss pay stays +2 (flat, as now). No pay cut anywhere.
- New in the v2 result: `stars`, `sharp`, `jackpot` (tier V made), `directHits`, `peakDanger`, `saves`, `sharpTarget`. Direct hits must be counted in the sim if they are client-only today (they do not pay; they are for the card and analytics).

**Result card** (DeckResults, above the Star centrepiece): three stamp slots in a row, labelled Goals / Tidy / Sharp.

1. Headline lands (as now).
2. Stamps thunk in one at a time, 0.35 s apart: rubber-stamp thunk with a paper crunch, each a step higher in pitch, one haptic tick each. A missed stamp shows hollow and silent.
3. Payout counts into the Star as "6 +2 +2", one tick per part.
4. Three of three: sparkle sweep across the stamps, a chord, the pet peek cheers.
5. One line under the stamps names the nearest missed stamp: "Sharp: 400 points. You got 360." / "Tidy: keep the pile under the dotted line."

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
- **Tier ladder:** five pips (I-V) beside the board, lit to the biggest ball made this round. With a IV on the board, the V pip pulses and reads "One more!".
- **Jackpot** on the first tier V: white flash, zoom punch (no sim pause), a deep layered crunch with a bass drop and coin shimmer, long haptic, "JACKPOT!" callout, **+150 score** (in the sim), and the Sharp stamp locks in on the spot.

**Per heat**

| | Rules change | Presentation |
|---|---|---|
| Welcome round | none (v1) | none of this |
| Easy | none; Sharp target only | tidy line, ladder, jackpot; danger FX rarely fire |
| Medium | Sharp target, jackpot bonus | all |
| Hard | same, plus the line arms earlier (`armAfter` 10 → 6) *(bench)* | all |
| Daily | 36 drops | all |

Fallback if the bench shows a careful kid makes a V on Medium under 8% of rounds: v2 Medium and Hard start with one tier III at rest (the spec's `starter`). Do not touch the Medium bag.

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
| 2 | **Stars** (sim v2: stamps, pay, jackpot score, new result fields; result card). | 5 spam and 5 aimed Medium rounds: spam mostly 1 stamp, aimed 2-3. He can say why he missed a stamp. 3 Easy spam rounds still win. | Medium, aim goals on: Sharp rate spam ≤10%, careful 35-50%, expert ≥80%. Three stamps: careful 15-25%. Careful ≥1.5x the spammer's Stars per round. Average pay: careful ≤+15%, expert ≤+25% over today. Easy wins identical to v1. |
| 3 | **Personal bests.** | Replays a layout to beat his score; "New best!" feels earned, not constant. | None (no rule change). |
| 4 | **Tension juice** (tidy line, danger, ladder, jackpot moment; Hard `armAfter`). Sound by Fable. | Chases a V on Hard and feels the pile; the jackpot is a clip moment; pace feels as crunchy as before; red line now explains itself. | Tier V rate: Medium careful 8-20%, Hard careful 30-50%. Hard overflow: spam 15-25%, careful ≤8%. |
| 5 | **Daily + Here board + Top today.** | Plays the Daily three times, improves, sees himself on the board from a second account. | Daily (36 drops): V rate careful 50-70%; overflow spam 25-40%, careful ≤10%. |
| 6 | **Friends board**, weekly Daily egg, Hard line tuning from live data. | A friend's score is there to beat. | From live `DeckRound` data, not bots. |

Beta only until Spencer has judged each slice. Each beta publish adds its row to `V3-TEST-PASS.md`.
