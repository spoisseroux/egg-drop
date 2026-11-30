# LOOK: hatch drama (rows 6, 7) — Fable, 2026-11-30

Problem: Common and Uncommon burst at 0.98 s (`HatchRarityCue.Base`), which leaves no time for suspense. Stretch the clock; everything keys off `timing.burst`.

## Build-up (burst B: Common 1.50, Uncommon 1.70, Rare 2.20 with today's jackpot beats shifted +0.48)

| Beat | At | Look | Haptic |
|---|---|---|---|
| Settle | 0.04 | egg drops 6 px, squash 4% | `settle` |
| Wobble crescendo | 0.2 to B-0.45 | 4 rocks: 4°, 7°, 11°, 15°; gaps 0.30, 0.25, 0.20, 0.15 s | |
| Crack 1 | 0.36 | short crack (EggCrackPaths stage 1), 3 flakes | `crack1` |
| Crack 2 + leak | B-0.75 | cracks fork; tier-colour light in the crack (2 px core, 8 px glow), 4 thin rays | `crack2` |
| Vignette pull | B-0.75 to B-0.15 | edges darken to 35%, egg scales 1.00 to 1.12, rays slow to 10% | `creak` |
| Held breath | B-0.15 to B | all motion stops, egg at 1.12, leak peaks, near silence | none |
| Burst | B | white flash 80 ms, vignette snaps off, rays 3x for 0.3 s, shards, 8 px shake | `pop` / `jackpot` |

Streak: a hatch within 20 s of the last (`Asmr.StreakGap`) plays at 0.8x length. Skip unchanged.

Reduced Motion: no wobble, scale, shake or flash. The leak fades in over 0.3 s, then the cross-fade; sounds and buzz stay.

## Reveal pet (replaces `Stage.SpinSpeed` 42°/s; outfits, colours, materials, toys)

Front first, front mostly. A 10 s loop from `named`:
- 0 to 4 s **front hold**; yaw sways ±10° (sine, 3 s).
- 4 to 10 s one full turn, cubic in-out (back in view under 2 s).
- Back-worn items (cape, wings, pack, tail): the first turn pauses 1.2 s at 150°.

Idle, always on:
- Bounce: `careBodyLower` 0 to 0.06 x scale, 1.1 s cycle; `boopSquash` 0.05 on each landing.
- Arrival (0 to 0.8 s): `careHand` raise, expression `happy`, one `careHeadRoll` ±8°.
- Every 5 s in the front hold: head roll ±6° and a blink. Toys: the pet looks down at the toy, `content`.
- Never the squint (row 20).

Reduced Motion: yaw 0, breathing only.
