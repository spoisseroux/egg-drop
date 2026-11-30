# AUDIO: hatch "treasure" sting (row 18) — Fable, 2026-11-30

Mood reference only: a chest-opening run. Ours is an original pentatonic climb with a silent gap before the open, not a chromatic rush. No new files: existing cues, pitch-stepped through `Audio:play(name, speed, volume)`. Speed = 2^(semitones/12).

It rides `HatchRarityCue` as a second `extra` layer (as HatchAsmr does), timed relative to burst B (see LOOK-HATCH-DRAMA.md). Tier stings, foley and ASMR all stay.

## Voice
- Note: `tip_chime_1` (kalimba; one fixed variant so the pitch is ours). Fallback: `goal_tick`.
- Under-note: `count_blip` an octave down (0.5 x the note's speed), 0.35 x its gain, for body.
- Open sparkle: `reveal_shimmer`; Rare adds `snack_boost_sparkle`.

## Lines (semitones above base; shrinking gaps make the suspense)

| Tier | Notes | Seconds before B | Gain | On B |
|---|---|---|---|---|
| Common | 0, 2, 4, 7 | 0.62, 0.46, 0.33, 0.23 | .16 rising to .24 | +12 at B+0.02, gain .30; shimmer .20 |
| Uncommon | 0, 2, 4, 7, 9 | 0.80, 0.62, 0.46, 0.33, 0.23 | .18 to .28 | +12 and +16 together; shimmer .28 |
| Rare | 0, 2, 4, 7, 9, 12, 14 | 1.20 down to 0.23, same shrinking gaps | .18 to .30 | +19 then +24, 60 ms apart; shimmer .34; boost sparkle .30 at B+0.15 |

- The last climb note is 0.23 s before B: the held breath has only the creak. The resolve lands with the pop.
- Base speed: Rare 1.0, others 1.12 (brighter, shorter).
- Per hatch, jitter the base speed ±2%, never per note (keeps the intervals true).
- The whole layer stays under the tier sting (.55 to 1).
- Lower the `egg_wobble` gains 30% so the climb reads.

Reduced Motion: the last two climb notes plus the resolve.
Streaks (within 20 s): hatches 2 and up play the last three notes plus the resolve.

## Caveats
- I have not heard these cues. Pick the chime variant by ear in Studio; if `tip_chime` rings past 0.3 s, cut each note with the next.
- If no existing cue works, the candidate is a new voice in `synth_hatch_rarity.py` (our own synthesis, as the stings were). No downloads needed.
