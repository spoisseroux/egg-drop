"""Deck v2 sounds: the results-card stamps and the in-round callouts (Fable, 2026-12-02).

Replaces the stand-in cues from deck v2 (DeckResults.cueStamps used goal_tick pitched up and
new_best; the JACKPOT! callout used new_best at 0.9; Phew!, Big one! and the Tidy relight were
silent or borrowed). Built only from sine partials and shaped white noise in numpy, with the
helpers from scripts/synth_hatch_rarity.py. No samples, no recordings, no AI audio. Fixed seeds
make every run byte-identical.

One family, in C major (the hatch stings' key), so the card and the board sound related:

  deck_stamp_1/2/3   rubber stamp landing: a round thunk, a paper crunch, and a small bell that
                     slides up into its note. The notes are C6, E6, G6 (a major triad), so three
                     stamps spell the chord that deck_stamp_perfect then plays whole.
  deck_stamp_perfect three of three: a quick sparkle sweep up the triad into a strummed C chord
                     with a soft pop under it. Starts 0.35 s after the third stamp.
  deck_jackpot       two Vs merge: a deep layered crunch (a cluster of grains over a bass drop),
                     the family pop with weight, a spray of coin pings and a wide C chord.
  deck_phew          the pile is back under the line: a soft exhale that falls in pitch and a
                     two-note "hoo-oo" that settles down a third.
  deck_big_one       the round's first V (nearly every round, so small): a heavier crunch-thump
                     and one low bell.
  deck_tidy_relight  the Tidy line relights: a tiny tick with a glint.

Run from the repository root:  python scripts/synth_deck_v2_stamps.py
Writes: assets/audio/custom/egg_drop_<cue>.wav   (44.1 kHz mono 16-bit, peak -1 dBFS)
        artifacts/deck-difficulty-2026-12-02/audio/report.json  (measurements, suggested volumes)
Prints a sanity table (duration, peak, RMS, onset, tail level) read back from the written files
and exits non-zero if any file misses its target.
"""
import json
import os
import sys
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import synth_hatch_rarity as H  # tone, decay, band_noise, bell, pop, glitter, reverb, finish, write_wav

SR = H.SR
NOTE = H.NOTE
MASTERS = H.MASTERS
REPORT = os.path.join(H.ROOT, "artifacts", "deck-difficulty-2026-12-02", "audio", "report.json")

# cue -> (length s, allowed (min, max) s, suggested Roblox Sound.Volume, where it plays)
CUES = {
    "deck_stamp_1": (0.34, (0.2, 0.5), 0.50, "results card, 1st earned stamp"),
    "deck_stamp_2": (0.38, (0.2, 0.5), 0.50, "results card, 2nd earned stamp"),
    "deck_stamp_3": (0.44, (0.2, 0.5), 0.52, "results card, 3rd earned stamp"),
    "deck_stamp_perfect": (1.05, (0.9, 1.2), 0.45, "0.35 s after the 3rd stamp, three of three"),
    "deck_jackpot": (1.40, (1.0, 1.5), 0.60, "two Vs merge, with the JACKPOT! callout"),
    "deck_phew": (0.52, (0.4, 0.6), 0.32, "pile saved under the red line, with Phew!"),
    "deck_big_one": (0.30, (0.25, 0.35), 0.38, "first V of the round, with Big one!"),
    "deck_tidy_relight": (0.15, (0.12, 0.18), 0.28, "Tidy line relights"),
}


def grains(rng, seconds, count, lo, hi, tau=(0.002, 0.007), lean=1.8):
    """A paper / shell crunch: `count` tiny noise grains, crowded at the start and thinning out."""
    out = H.buf(seconds)
    for _ in range(count):
        at = (seconds - 0.03) * rng.random() ** lean
        f0 = rng.uniform(lo, hi * 0.6)
        g = H.band_noise(rng, 0.024, f0, min(hi, f0 * rng.uniform(1.5, 2.4)))
        g *= H.decay(0.024, rng.uniform(*tau), 0.0003)
        H.add(out, g, at, rng.uniform(0.35, 1.0) * (1 - 0.6 * at / seconds))
    return out


def thunk(seconds, low, high, glide=0.012, tau=0.05):
    """A round rubber hit: a sine dropping from high to low Hz. Sits at 130 Hz and up so a phone
    speaker still plays it."""
    t = np.arange(int(round(seconds * SR))) / SR
    return H.tone(low + (high - low) * np.exp(-t / glide), seconds) * H.decay(seconds, tau, 0.0012)


def slide_bell(freq, seconds, tau, cents=-140, settle=0.035, bright=0.6):
    """A small bell that starts flat and slides up into its note: the stamp's rising tail."""
    n = int(round(seconds * SR))
    t = np.arange(n) / SR
    bend = 2 ** (cents * np.exp(-t / settle) / 1200)
    out = np.zeros(n)
    for ratio, amp, scale in ((1.0, 1.0, 1.0), (2.0, 0.20, 0.5), (2.756, 0.20 * bright, 0.28)):
        out += amp * H.tone(freq * ratio * bend, seconds) * H.decay(seconds, tau * scale, 0.004)
    return out


def stamp(seed, index):
    """Stamp 1, 2 or 3. The thunk and crunch stay the same weight; the bell climbs C6, E6, G6
    and rings a little longer each time, so the row builds."""
    rng = np.random.default_rng(seed)
    length = CUES["deck_stamp_%d" % index][0]
    name = ("C6", "E6", "G6")[index - 1]
    lift = 1 + 0.05 * (index - 1)                        # the thunk itself only a touch higher
    x = H.buf(length)
    H.add(x, thunk(0.16, 135 * lift, 330 * lift, 0.011, 0.042), 0.0, 1.0)      # rubber
    H.add(x, thunk(0.07, 420 * lift, 900 * lift, 0.006, 0.014), 0.0, 0.34)     # the pad's slap
    press = H.band_noise(rng, 0.05, 700, 3200) * H.decay(0.05, 0.010, 0.0005)  # ink and paper
    H.add(x, press, 0.0, 0.40)
    H.add(x, grains(rng, 0.10, 9, 2200, 9000), 0.004, 0.26)                    # paper crunch
    tail = length - 0.03
    H.add(x, slide_bell(NOTE[name], tail, 0.075 + 0.02 * index), 0.026, 0.42 + 0.04 * index)
    H.add(x, slide_bell(NOTE[name] * 2, tail, 0.04, bright=0.3), 0.030, 0.10)  # glint, an octave up
    return H.finish(H.reverb(x, 0.06, 0.5, 0.55), release=0.02)


def perfect(seed):
    """Three of three: sparkle sweeps up the triad the stamps spelled, into the whole chord."""
    rng = np.random.default_rng(seed)
    x = H.buf(CUES["deck_stamp_perfect"][0])
    sweep = ["C6", "E6", "G6", "C7", "E7", "G7"]
    for i, name in enumerate(sweep):                     # 0.00 to 0.17 s, speeding up
        at = 0.20 * (1 - (1 - i / len(sweep)) ** 1.5)
        H.add(x, H.bell(NOTE[name], 0.30, 0.06, bright=0.9), at, 0.18 + 0.03 * i)
    hit = 0.21
    H.add(x, H.pop(rng, 1.06, weight=0.30), hit, 0.55)
    for i, (name, gain, tau) in enumerate((("C6", 0.40, 0.30), ("E6", 0.32, 0.28), ("G6", 0.32, 0.27), ("C7", 0.36, 0.30))):
        H.add(x, H.bell(NOTE[name], 0.80, tau, bright=1.0, detune=5 if i % 2 else -5), hit + 0.004 + i * 0.012, gain)
    H.add(x, H.glitter(rng, 0.50, 12, lo="C7", hi="E8"), hit + 0.06, 0.17)
    return H.finish(H.reverb(x, 0.12, 0.8, 0.70), release=0.20)


def jackpot(seed):
    """Two Vs merge. The crunch is the point: three overlapping grain clusters (low shell, mid
    crackle, high crumbs) over a bass drop, then coins and the chord. Nothing above 10 kHz and
    no bare noise burst, so it is big without being sharp."""
    rng = np.random.default_rng(seed)
    x = H.buf(CUES["deck_jackpot"][0])
    # The bass drop: a floor a subwoofer feels and a body a phone hears.
    t = np.arange(int(0.50 * SR)) / SR
    H.add(x, H.tone(52 + 120 * np.exp(-t / 0.050), 0.50) * H.decay(0.50, 0.15, 0.003), 0.0, 0.62)
    H.add(x, H.tone(140 + 210 * np.exp(-t / 0.032), 0.50) * H.decay(0.50, 0.085, 0.002), 0.0, 0.52)
    # The crunch, layered and spread over 0.22 s so it reads as breaking, not a bang.
    H.add(x, grains(rng, 0.20, 16, 350, 1600, tau=(0.006, 0.016), lean=1.5), 0.0, 0.50)
    H.add(x, grains(rng, 0.24, 26, 1400, 5200, tau=(0.003, 0.009), lean=1.6), 0.004, 0.42)
    H.add(x, grains(rng, 0.30, 30, 4200, 9800, tau=(0.0015, 0.005), lean=1.3), 0.010, 0.22)
    H.add(x, H.pop(rng, 0.84, weight=0.6), 0.0, 0.62)
    # A second, smaller crack on the off-beat: the two Vs, one after the other.
    H.add(x, grains(rng, 0.10, 10, 1200, 6000, tau=(0.003, 0.008)), 0.105, 0.28)
    H.add(x, thunk(0.12, 170, 420, 0.010, 0.035), 0.105, 0.30)
    # The chord, wide and warm, strummed upward.
    for i, (name, octave, gain, tau) in enumerate((("C5", 1.0, 0.30, 0.42), ("G5", 1.0, 0.24, 0.40), ("C6", 1.0, 0.30, 0.42),
                                                   ("E6", 1.0, 0.26, 0.38), ("G6", 1.0, 0.24, 0.36), ("C7", 1.0, 0.20, 0.34))):
        H.add(x, H.bell(NOTE[name] * octave, 1.25, tau, bright=1.1, detune=6 if i % 2 else -6), 0.018 + i * 0.013, gain)
    # Coin shimmer: quick metallic pings, falling like a shower and thinning.
    coins = ["E7", "G7", "C7", "A7", "G7", "E7", "D7", "C8", "G7", "E7", "C7", "A6", "G6"]
    at = 0.16
    for i, name in enumerate(coins):
        f = NOTE[name]
        ping = H.bell(f, 0.16, 0.045, bright=1.6)
        ping += 0.25 * H.tone(f * 3.01, 0.16) * H.decay(0.16, 0.012, 0.0005) if f * 3.01 < SR * 0.45 else 0
        H.add(x, ping, at, 0.26 * (1 - 0.55 * i / len(coins)))
        at += 0.045 + 0.006 * i + rng.uniform(-0.006, 0.006)
    H.add(x, H.glitter(rng, 0.85, 22, lo="G6", hi="E8", lean=1.2), 0.20, 0.16)
    return H.finish(H.reverb(x, 0.15, 1.0, 0.76), release=0.30)


def phew(seed):
    """Relief: a breath out that falls in pitch, and a soft 'hoo-oo' settling from E6 to C6."""
    rng = np.random.default_rng(seed)
    length = CUES["deck_phew"][0]
    x = H.buf(length)
    seconds = length - 0.02
    n = int(round(seconds * SR))
    u = np.arange(n) / n
    high, mid, low = (H.band_noise(rng, seconds, a, b) for a, b in ((2600, 6000), (1300, 3200), (600, 1500)))
    breath = high * np.clip(1 - 2.2 * u, 0, 1) + mid * (1 - np.abs(2 * u - 0.9)).clip(0, 1) + low * np.clip(2 * u - 0.8, 0, 1)
    shape = np.minimum(1, u / 0.07) * (1 - u) ** 1.6            # in fast, out long
    H.add(x, breath * shape, 0.0, 0.50)
    # The voice: one soft note that slides down a major third and relaxes (a sigh, not a slide whistle).
    t = np.arange(n) / SR
    glide = NOTE["E6"] * (NOTE["C6"] / NOTE["E6"]) ** np.clip((t - 0.07) / 0.16, 0, 1)
    voice = H.tone(glide, seconds) + 0.22 * H.tone(glide * 2, seconds) + 0.06 * H.tone(glide * 3, seconds)
    voice *= np.minimum(1, t / 0.020) * np.exp(-np.maximum(0, t - 0.10) / 0.13)
    H.add(x, voice, 0.0, 0.46)
    H.add(x, H.bell(NOTE["C6"] / 2, 0.30, 0.11, bright=0.3), 0.21, 0.20)   # it lands: a soft low C
    return H.finish(H.reverb(x, 0.10, 0.7, 0.62), release=0.06)


def big_one(seed):
    """The first V: weight, then one note. Deliberately a third the size of the jackpot."""
    rng = np.random.default_rng(seed)
    x = H.buf(CUES["deck_big_one"][0])
    H.add(x, thunk(0.20, 120, 300, 0.016, 0.060), 0.0, 1.0)
    H.add(x, thunk(0.08, 300, 620, 0.008, 0.018), 0.0, 0.30)
    H.add(x, grains(rng, 0.11, 12, 900, 5200, tau=(0.003, 0.010)), 0.0, 0.36)
    H.add(x, H.bell(NOTE["G5"], 0.26, 0.070, bright=0.7), 0.018, 0.40)
    H.add(x, H.bell(NOTE["C6"], 0.24, 0.050, bright=0.5), 0.030, 0.16)
    return H.finish(H.reverb(x, 0.06, 0.5, 0.55), release=0.02)


def tidy_relight(seed):
    """A light coming back on: a tiny tick and a glint on E7."""
    rng = np.random.default_rng(seed)
    x = H.buf(CUES["deck_tidy_relight"][0])
    click = H.band_noise(rng, 0.008, 2500, 8000) * H.decay(0.008, 0.0018, 0.0002)
    H.add(x, click, 0.0, 0.30)
    H.add(x, thunk(0.03, 900, 1500, 0.004, 0.008), 0.0, 0.35)
    H.add(x, slide_bell(NOTE["E7"], 0.14, 0.030, cents=-90, settle=0.012, bright=0.5), 0.002, 0.80)
    H.add(x, H.bell(NOTE["G7"], 0.12, 0.018, bright=0.3), 0.022, 0.20)
    return H.finish(x, release=0.015)


BUILD = {
    "deck_stamp_1": lambda: stamp(5201, 1),
    "deck_stamp_2": lambda: stamp(5202, 2),
    "deck_stamp_3": lambda: stamp(5203, 3),
    "deck_stamp_perfect": lambda: perfect(5204),
    "deck_jackpot": lambda: jackpot(5205),
    "deck_phew": lambda: phew(5206),
    "deck_big_one": lambda: big_one(5207),
    "deck_tidy_relight": lambda: tidy_relight(5208),
}


def db(v):
    return 20 * np.log10(max(float(v), 1e-9))


def measure(path):
    """Read the written file back (what gets uploaded) and measure it."""
    with wave.open(path, "rb") as w:
        assert w.getsampwidth() == 2 and w.getnchannels() == 1, "want 16-bit mono"
        rate = w.getframerate()
        x = np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(float) / 32768
    peak = np.max(np.abs(x))
    loud = np.nonzero(np.abs(x) > peak * 10 ** (-30 / 20))[0]
    edge = int(0.005 * rate)
    spec = np.abs(np.fft.rfft(x)) ** 2
    freqs = np.fft.rfftfreq(len(x), 1 / rate)
    return {
        "seconds": round(len(x) / rate, 3),
        "rate": int(rate),
        "peak_db": round(db(peak), 2),
        "rms_db": round(db(np.sqrt(np.mean(x ** 2))), 1),
        "onset_ms": round(1000 * loud[0] / rate, 1),          # first sample within 30 dB of the peak
        "last_5ms_db": round(db(np.max(np.abs(x[-edge:]))), 1),  # the fade: must be far down
        "centroid_hz": int(round(float(np.sum(freqs * spec) / np.sum(spec)))),
        "above_10k_pct": round(100 * float(np.sum(spec[freqs > 10000]) / np.sum(spec)), 2),
    }


def main():
    report, bad = {}, []
    for cue, build in BUILD.items():
        length, (lo, hi), volume, where = CUES[cue]
        path = os.path.join(MASTERS, "egg_drop_%s.wav" % cue)
        H.write_wav(path, build())
        m = measure(path)
        m.update(file=os.path.relpath(path, H.ROOT).replace("\\", "/"), volume=volume, plays=where)
        report[cue] = m
        if not (lo <= m["seconds"] <= hi):
            bad.append("%s: %.3f s outside %.2f-%.2f" % (cue, m["seconds"], lo, hi))
        if not (-1.3 <= m["peak_db"] <= -0.9):
            bad.append("%s: peak %.2f dBFS, want about -1" % (cue, m["peak_db"]))
        if m["onset_ms"] > 5:
            bad.append("%s: starts late (%.1f ms)" % (cue, m["onset_ms"]))
        if m["last_5ms_db"] > -40:
            bad.append("%s: tail not faded (%.1f dB in the last 5 ms)" % (cue, m["last_5ms_db"]))
        if m["above_10k_pct"] > 2:
            bad.append("%s: %.2f%% of its energy above 10 kHz (harsh)" % (cue, m["above_10k_pct"]))
    os.makedirs(os.path.dirname(REPORT), exist_ok=True)
    with open(REPORT, "w", encoding="utf-8") as f:
        json.dump(report, f, indent=1)
    print("%-20s %7s %8s %8s %8s %9s %9s %7s %6s" % ("cue", "sec", "peak dB", "rms dB", "onset ms", "tail dB", "centroid", ">10k %", "vol"))
    for cue, m in report.items():
        print("%-20s %7.3f %8.2f %8.1f %8.1f %9.1f %9d %7.2f %6.2f" % (cue, m["seconds"], m["peak_db"], m["rms_db"], m["onset_ms"],
                                                                      m["last_5ms_db"], m["centroid_hz"], m["above_10k_pct"], m["volume"]))
    print("report: " + os.path.relpath(REPORT, H.ROOT))
    if bad:
        print("SANITY FAILED:\n  " + "\n  ".join(bad))
        sys.exit(1)
    print("sanity OK: %d files, all in range" % len(report))


if __name__ == "__main__":
    main()
