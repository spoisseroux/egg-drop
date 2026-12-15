# Audio notes: the three missing sounds (Fable, 2026-12-15)

For FABLE-BRIEFS.md "Missing assets". All three are our own numpy synthesis (sine partials and shaped noise, fixed seeds, byte-identical on every run). No samples, no AI audio. **Not uploaded, not wired, not committed.** Checked by measurement only (peak, RMS, spectra, timing); nobody has listened yet, so Spencer's ears are the last check.

Build: `python scripts/synth_glimmer_and_sneeze.py` (writes the three files, prints the measurements, exits non-zero on a miss). The Glimmer sting itself is `glimmer()` in `scripts/synth_hatch_rarity.py`, next to `rare()`; that script's own `main` is unchanged, so the three older rarity masters were not rewritten.

All files: `assets/audio/custom/`, 44.1 kHz, mono, 16-bit, like the rest of the folder.

| File | Length | Peak | RMS | Suggested volume | What it is |
|---|---|---|---|---|---|
| `egg_drop_rarity_glimmer.wav` | 3.60 s | -1.0 dBFS | -19.3 dBFS | 1.0 (same as `rarity_rare`) | Two-octave harp rise C5 to C7 (0 to 0.95 s), 0.45 s held breath, the family pop under a three-bell C6/E6/G6 chord at 1.40 s, glass and glitter tail |
| `egg_drop_garden_glimmer_bell.wav` | 2.50 s | -3.0 dBFS | -15.5 dBFS | 0.30 | One soft low bell (C5), a high answer (G6) at 0.62 s, long tail. No pop, no harp |
| `egg_drop_pet_sneeze.wav` | 0.36 s | -4.0 dBFS | -19.4 dBFS | 0.40 | Breath in rising (0 to 0.17 s), 30 ms of nothing, "chi" at 0.20 s |

## rarity_glimmer

- **The pop is 1.40 s into the file** (measured onset 1.401 s). `HatchRarityCue` entry: `sting("rarity_glimmer",1.40,3.60,1)`.
- **Timing to sort out when wiring:** `BurstAt` is 0.98, so this sting has to start 0.42 s before `hatch_finish` does (Rare starts 0.28 s after it). The Glimmer reveal already has a longer build (the 9-note climb, the shake), so start it early there. If that can't be done, play from `TimePosition` 0.42: that drops the first four harp notes (C5, D5, E5, G5), the run still climbs from A5, and the pop still lands on the burst. Starting early is the better one.
- Levelled against `rarity_rare` at 1.0: loudest 50 ms -11.1 dBFS (Rare -10.7), RMS -19.3 (Rare -19.9), total energy 1.5x Rare's because it is longer, share above 4 kHz 4.2% (Rare 3.5%). So the hit is as loud as Rare's, not louder; it reads bigger by length, the gap and the brighter tail. Keep it at 1.0.
- The breath before the hit is 10 dB under the end of the run and 16 dB under the hit (it holds only the harp's room tail). The chord's three strongest peaks measure 1047, 1319, 1568 Hz: C6, E6, G6, the same triad `HatchSting` resolves on (24, 28, 31).
- The stand-in layers (`rarity_rare` + `hatch_jackpot` 0.6 + `reveal_shimmer` 0.75 speed) go away when this is wired; don't stack them on top.

## garden_glimmer_bell

- Played from the hatcher's spot, 3D, to 120 studs, as the brief says. 0.30 is about where Epic's party cue sits (`reveal_shimmer` 0.25, `tip_chime_1` 0.2); it replaces Sparkle's cues plus `hatch_jackpot_calm` for Glimmer, it does not add to them.
- Almost nothing above 4 kHz (0.1%) and 1.7% under 300 Hz, so it sits under the garden music and survives a phone speaker. Still -30 dBFS RMS at 2 s: the tail is real. Crest 12.5 dB, soft strikes (8 ms onsets), so it won't startle.
- C5 and G6 are in the stings' key, so the hatcher's own sting and the garden's bell agree if both are heard.
- Reduced Motion's "one chime" can be this file.

## pet_sneeze: one file, pitched per family

Use the coos' own table (`PetCooScheduler` `Coos.Pitch`) as `PlaybackSpeed`, so a pet's sneeze matches its voice:

| Family | Speed | Length | "ee" pitch |
|---|---|---|---|
| pip (Bear) | 1.00 | 0.36 s | about 1010 Hz |
| puddle (Ovelle) | 0.92 | 0.39 s | about 930 Hz |
| wick (Tikket) | 1.12 | 0.32 s | about 1130 Hz |
| orbit (Nuum) | 0.84 | 0.43 s | about 850 Hz |

- Volume 0.40, the stand-in squeak's level; peak matches `snack_happy_squeak` (-4 dBFS).
- **The "chi" is 0.20 s into the file** (at speed 1; divide by the family's speed). Start the sound that long before the sneeze pose's snap (the 70% mark) so the "chi" lands on the throw-back.
- The breath in is 10 dB under the "chi", on purpose; the two `snack_sniff`s before it do the build-up.
- Nothing under 300 Hz, so it plays on a phone.

## Still to do (not done here)

- Listen. Then upload the three, add the ids to `BoardAudio` / `AmbientAudio`, add the cue rows.
- `assets/audio/CUSTOM-SOUNDS.md` has no rows for these yet.

## Uploaded 2026-12-15 (Open Cloud, creator 10716920546; moderation "Reviewing" at upload)

| File | Asset id |
|---|---|
| egg_drop_rarity_glimmer.wav | 97475046676981 |
| egg_drop_garden_glimmer_bell.wav | 75839178316972 |
| egg_drop_pet_sneeze.wav | 91186131622103 |
