# Deck difficulty: "I can just spam and win"

Fable (creative lead), 2026-12-02. A recommendation, nothing built. Targets are proposals until an aiming baseline exists.

## 1. Is it bad?

**Spam winning is not the problem. Aiming not mattering is.**

- **Brand-new players: it is good.** A kid's first rounds should be near-certain wins that end in an egg. Do not make the first session harder.
- **Returning players: it is bad.** Today a win is yes/no, pays a flat 6 (or 8 tidy), and mindless wall-to-wall tapping (87% on Medium) is probably as good as thinking. So there is nothing to get better at, and the deck turns into a chore between eggs. That hurts week one, not minute one.
- **Honest caveat:** D1 is 1.2% on ~13 new users a day. Most leave before round three, so this will not move D1. Keep the slice small and do not let it jump ahead of the Dec 3 funnel read.

**Felt curve**

| When | Should feel like |
|---|---|
| Welcome round | Cannot fail (as now) |
| Rounds 1-3, first session | Tap and win; the game notices good shots |
| Rest of first session | Still winning; aimed shots clearly pay more |
| Days 2-7, Medium | Lose sometimes when careless; know why |
| Hard | Opt-in; spam loses; a win is worth telling someone |

## 2. Targets

| Heat | Spam (best mindless policy) | Careful kid | Expert |
|---|---|---|---|
| Easy | 75-85% (today 72-84) | 95%+ | 100% |
| Medium | 35-50% (today 68-87) | 85-90% | 95%+ |
| Hard | 10% or less (today 32-40) | 55-65% | 80%+ |

Two more rules:
- On Medium, a careful player earns at least **1.5x** the Stars per round of a spammer.
- No single trick (wall-to-wall) beats random taps by more than 10 points. Today it beats random on every heat.

**Measuring aim fairly.** Add two bots to `scripts/ZZSpamMeasure.spec.lua`:
- **Careful kid:** no look-ahead. For the current goal, target the nearest same-tier ball in the goal zone (else same tier anywhere, else the lowest gap). Aim with `Config.aimAt`, then add wobble (about ±2 aim steps). This is the bar the targets are judged against.
- **Expert:** tries about 9 aims per drop on a snapshot and keeps the best. This is the ceiling.

Report Stars per round, tidy rate and goals met, not only win %. We do not know the spammer's tidy rate yet. Then calibrate against Spencer: 10 real rounds, half spam, half aimed.

## 3. Levers, in order

1. **Make skill visible (no nerf).** A **direct hit**: the dropped ball merges with its match on first contact. Give it its own pop, crunch and callout, plus a streak count. Light the goal zone on the board and ring it when a merge lands inside. This is the unit of skill the player can feel. (Sound is Fable's lane.)
2. **Goals that need a place, on Medium and Hard only.** Two layouts are free today: `lantern_chain` and `ripple_relay` won 30/30 on random taps ("2 merges anywhere", "chain of 2 anywhere"). Give Medium its own goal table: every goal names a zone or an exact tier, and one goal per layout sits in the centre so wall-to-wall alone cannot finish it. Easy keeps today's goals. (Note for Opus: `validatePublic` assumes Easy and Medium share goals.)
3. **Reward shape.** Keep the base 6. Add a visible skill bonus instead of cutting pay: for example +2 for finishing all goals with 8 or more drops left, shown as three stamps on the result card (goals, tidy, sharp). It raises a skilled player's income by up to 25%, so it is Spencer's call.
4. **Session ramp.** A new save's first three rounds use Easy rules whatever the picker says, and the layout order starts with the forgiving ones.
5. **Bag and ball budget, Hard only.** Tune last, after 1-4 are read.

**Do not touch**
- The Welcome round, and Easy's win rate.
- The overflow line and grace on Easy and Medium. Spam overflowed 0 times in 180 Medium rounds, so the line is not the lever, and an earlier note says the red line reads as losing with no explanation.
- Drop speed and pace. The fast, crunchy tapping is the ASMR feel; do not slow it or add a timer.
- Miss pay (+2), egg prices, physics presets (replay hashes depend on them).
- Live. Beta only until judged.

## 4. First slice: "Aim pays" (beta, behind a switch)

1. **Bots and a baseline table** (careful kid, expert; Stars per round, tidy rate). No game change. If the careful kid already sits near spam, that proves the problem in numbers.
2. **Direct hit feedback and the lit goal zone.** Presentation only.
3. **Medium only: replace the two free layouts' goals** with placed ones (lever 2), then re-run the table against the targets.

Not in this slice: reward changes, Hard, the ramp.

**Spencer's play test (about 10 Medium rounds)**
- Five rounds spamming: wins about half or less, and each loss says which goal was missed.
- Five rounds aiming: wins four or five.
- After a win he can say what he did right.
- A direct hit feels like a moment, without looking at the score.
- No round is lost while playing well.
- Three Easy rounds, spammed: still wins. This is the new-player guard.

If spam still wins most Medium rounds, tighten goals again before touching the line or the bag.
