# Deck v2 test pass (built overnight 2026-12-02 → 12-03)

Spencer: "lets ddo all this" (the four merge-game gaps), then "continue agnetically and improving overnight". Everything is on **Pocket Pals Beta** only (v255). Live is untouched (still v1207). Each piece has a code switch in `FeatureFlags` (set false to turn it off).

Design: Fable's `DECK-V2-DESIGN.md` (revised against the bot bench). Bench numbers: `bench-2026-12-02.txt`. Real-player gap: `../deck-live-data-2026-12-02/FINDINGS.md`.

Play about 15 minutes. You need a save with at least 5 finished rounds (for the Daily).

## 1. Stars: three stamps a round (`DeckStars`)

A won round earns **Goals** (you won), **Tidy** (pile under the gold line at the end) and **Sharp** (the skill stamp).
- **Sharp rule.** Easy needs 1200 points. Medium needs 1100 points or two V balls merging (a "clear"). Hard needs a clear and 1300 points.
- **Pay.** 6 for the win, +2 Tidy, +2 Sharp. Your heat multiplier and passes apply on top, so Medium pays 6, 8 or 10.

| Try | Expect |
|---|---|
| Win a Medium round spamming | Mostly 1 stamp. The card says "ROUND WON!", with "★ Goals ☆ Tidy ☆ Sharp" under it. |
| Win aiming, keeping the pile low | 2 stamps: "GREAT ROUND!", Tidy in gold. |
| Score 1100+ or merge two V balls on Medium | Sharp lights up. 3 stamps reads "PERFECT ROUND!" |
| Watch the payout rows | "Round win 6", "Tidy stack +2" and "Sharp +2" each on their own row. The total matches. |
| Miss a stamp | The payout card's last line says how to get it, e.g. "Sharp: 1100 pts or two V's". |
| Listen | One rising stamp thunk per stamp; three stamps add Fable's chord (beta v255: Fable's own sounds, were stand-ins). |
| Open the difficulty picker | Medium reads "Win pays 6 to 10" and "Perfect round pays 10". Hard (beta v259) reads "×2 STARS", "Win pays 12 to 20". |

Bench, Sharp as a share of all rounds:

| Player | Easy | Medium | Hard |
|---|---|---|---|
| Random spam | 4% | 8% | 11% |
| Careful | 28% | 31% | 22% |
| Expert | 53% | 33% | 64% |

A careful player earns about +7% more on Medium. Spammers' pay barely moves.

## 2. Personal bests (`DeckBests`)

Your best score and most stamps, kept per layout, difficulty and goal set.

| Try | Expect |
|---|---|
| Start a round | The deck's BEST chip shows this layout's best ("BEST 960"), or "No best yet". |
| Pass it while playing | The chip flips to "NEW BEST". |
| Finish above it | The card headline is "NEW BEST!" with "Best 960 → 1180". The first time on a layout it says "Best saved: 960" quietly. |
| Get more stamps than before | "New best: ★★★" |

## 3. Tension (`DeckStars`, presentation only)

| Try | Expect |
|---|---|
| Play a client-run round | A dotted gold line with "★ TIDY" sits at the tidy height. When the resting pile goes over it, it dims to "☆ TIDY". Back under, it relights with a tick. |
| Let the pile go over the red fill line, then merge it back down | "Phew!" |
| Make the first V of the round | "Big one!" |
| Merge two V balls | "JACKPOT!", big and gold, with a deck jolt and a long buzz. The +100 is the game's existing clear bonus. |

| Watch the Difficulty card (beta v255) | Six little balls: I to V light as you make each size, then a gold ✦ on Medium, Hard and the Daily. With one V on the board the ✦ pulses and the card says "One more!" (phone) or "Make another!". Two V's merged: the ✦ lights for the rest of the round. Easy: five balls, no ✦. |

Note: a V happens in nearly every round, so the first V is only a small beat. The clear is the real jackpot (rare on Medium: careful 11%, spam 2%).

## 4. Daily (`DeckDaily`)

One shared round each game day (it changes at 05:00 UTC, like quests).
- **Same for everyone.** Same layout and same balls.
- **Rules.** Medium rules, 36 drops instead of 24, unlimited tries.
- **Pay.** Pays like Medium. The first Daily you finish each day adds +3.

| Try | Expect |
|---|---|
| Open the difficulty picker | Beside Start: "★ Daily: <layout>" and "Board" (on a phone, Daily only). With fewer than 5 finished rounds it reads "Daily in N rounds" and is disabled. On a gamepad, move right past Hard to reach Daily, then press A. |
| Press Daily | The round starts with today's layout and 36 drops. The card says "Daily" as the difficulty. |
| Finish it | +3 on the first finish today (once). The card shows "Today: <best> · 1st here" and a "Today's board" button. Sharp on the Daily needs 2200 points, because its 36 drops make Medium's 1100 too easy. Daily rounds count for quests. |
| Open Today's board | **Here** lists this server's players (you in gold); **Top today** shows the top 20 across the game, refreshed every minute. **Friends** (beta v249) lists you and your Roblox friends who played today's Daily, best first; it fills a second or two after opening, and a friend on another server can take up to 5 minutes to appear. B, Escape or the × closes it. |
| Play again | Unlimited tries. Only your best counts. |
| Pick a difficulty card | You leave the Daily. |

To check the boards with a second account: both play the Daily in the same server and each sees the other on Here. Top today needs a live DataStore; it works on the published beta, not in Studio.

Differs from Fable's design: the Daily is a button beside Start, not a fourth difficulty card (the picker's layout is fixed at three cards). The friends board (Fable's slice 6) is a third column on Today's board, added in beta v249.

## 5. Analytics (invisible)

Every round now logs DeckRoundStart, DeckRoundEnd, DeckRoundStats, DeckRoundQuit, DeckStars and DeckSessionEnd. Once this reaches live, Creator Hub > Analytics > Custom events shows win rate per difficulty and layout, why rounds end, scores, tier V, and where players quit. We can then tune on real players instead of bots.

## 6. On a phone (`DeckPhoneText`, beta v255)

Spencer: "make sure everything is readable on mobile, especially the results screen, something may have to be tightened or culled." Fable's spec: `PHONE-READABILITY.md`; before / after shots in `phone-audit/`.

| Try | Expect |
|---|---|
| Win a round on your phone | Under the headline, three big stars (gold = earned) instead of "★ Goals ☆ Tidy ☆ Sharp" in tiny type. Payout rows on one line ("Win 6", "Tidy +2"). Goals one line each ("✓ Green left"). |
| Miss a stamp | The Star's foot says what it needs ("Sharp: 1100 pts or two V's"). |
| Beat your best | The foot says "Best 960 → 1180" in gold. |
| Finish a Daily | A gold chip at the Star's foot: "1180 · 2nd here / Today's board ›". Tap it. The payout has its own "Daily 1st +3" row (it used to show as "2× Stars"). |
| Open the picker | The yellow card's words are dark; "Perfect round pays N" shows. |
| Open Today's board | Fills the phone; big rows, scores lined up, you on a gold pill. |
| Play a round | Goal counts and quests count bigger; the ★ TIDY line thicker; "Phew!" and "JACKPOT!" never small. |

## Not done / next

- **Weekly Daily egg** (the rest of Fable's slice 6). The friends board is done (v249).
- **Hard (fixed, beta v259):** Hard deals the aim goals and pays ×2; wall-tapping earns 1.9 Stars a round (was 4.6), careful 6.7. Row 124.
- **Weekly Daily egg:** on the beta v258 (V3-TEST-PASS row 123): 5 Dailies in a week bank a free Paint Egg. Use `/dailyegg` to jump to 4 days.
- **Not tested here:** a real phone, two accounts on the Daily boards, and Top today on a published server.
