"""Days together chime (Fable, 2026-12-13; SLICE6-PLAN "Fable calls" item 4).

The day count ticking up once per game day, over the pet's pop chip. Replaces the stand-in
(deck_stamp_1). Built only from sine partials and shaped white noise in numpy, with the helpers
from scripts/synth_hatch_rarity.py. No samples, no recordings, no AI audio. Fixed seeds make every
run byte-identical.

  days_chime            two soft marimba notes rising a fifth, C5 then G5, in the hatch stings' key
                        (C major) and an octave under the stamp bells, so it reads warm, not bright.
                        No thunk, no crunch, no pop: it must not sound like a stamp or a hatch.
  days_chime_milestone  the same two notes, then C6 on top and a small sparkle (days 3, 7, 14, 30).

Run from the repository root:  python scripts/synth_days_chime.py
Writes: assets/audio/custom/egg_drop_<cue>.wav  (44.1 kHz mono 16-bit, peak -1 dBFS)
Prints duration, peak, RMS and tail level read back from the written files; exits non-zero on a miss.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import synth_hatch_rarity as H  # buf, add, tone, decay, band_noise, glitter, reverb, finish, write_wav

SR = H.SR
NOTE = H.NOTE

# cue -> (length s, allowed (min, max) s, suggested Roblox Sound.Volume)
# rarity_common plays at .55; .28 is about 6 dB under it.
CUES = {
    "days_chime": (0.58, (0.4, 0.6), 0.28),
    "days_chime_milestone": (0.95, (0.8, 1.0), 0.30),
}


def marimba(rng, freq, seconds, tau, soft=1.0):
    """A rosewood bar under a yarn mallet: the fundamental, the bar's tuned 4th partial (short),
    a trace of the 10th, and a dull felt tap. 5 ms onset, so no click."""
    out = H.buf(seconds)
    for ratio, amp, scale in ((1.0, 1.0, 1.0), (3.98, 0.22 * soft, 0.30), (9.9, 0.04 * soft, 0.10)):
        out += amp * H.tone(freq * ratio, seconds, rng.uniform(0, 6.28)) * H.decay(seconds, tau * scale, 0.005)
    out += 0.30 * H.tone(freq * 0.5, seconds) * H.decay(seconds, tau * 0.45, 0.008)   # resonator warmth
    tap = H.band_noise(rng, 0.03, 300, 1500) * H.decay(0.03, 0.006, 0.001)
    H.add(out, tap, 0.0, 0.10 * soft)
    return out


def chime(seed, milestone=False):
    rng = np.random.default_rng(seed)
    name = "days_chime_milestone" if milestone else "days_chime"
    x = H.buf(CUES[name][0])
    H.add(x, marimba(rng, NOTE["C5"], 0.50, 0.14), 0.0, 0.80)
    H.add(x, marimba(rng, NOTE["G5"], 0.44, 0.13), 0.13, 1.00)       # the haptic tap lands here
    if milestone:
        H.add(x, marimba(rng, NOTE["C6"], 0.66, 0.19, soft=0.8), 0.26, 0.95)
        H.add(x, H.glitter(rng, 0.38, 6, lo="C7", hi="G7"), 0.30, 0.10)
    return H.finish(H.reverb(x, 0.08, 0.6, 0.60), release=0.10 if milestone else 0.06)


def main():
    ok = True
    for i, name in enumerate(CUES):
        length, (lo, hi), vol = CUES[name]
        path = os.path.join(H.MASTERS, "egg_drop_%s.wav" % name)
        H.write_wav(path, chime(20261213 + i, milestone=name.endswith("milestone")))
        x = H.read_wav(path)
        x = x[0] if isinstance(x, tuple) else x
        dur = len(x) / SR
        peak = 20 * np.log10(np.max(np.abs(x)))
        rms = 10 * np.log10(np.mean(x ** 2))
        tail = 20 * np.log10(np.max(np.abs(x[-int(0.02 * SR):])) + 1e-9)
        good = lo <= dur <= hi and abs(peak + 1.0) < 0.2 and tail < -40
        ok &= good
        print("%-22s %.2f s  peak %.1f dBFS  rms %.1f dBFS  tail %.0f dB  volume %.2f  %s"
              % (name, dur, peak, rms, tail, vol, "ok" if good else "MISS"))
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
