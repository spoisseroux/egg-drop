"""Glimmer hatch sting, garden Glimmer bell and the pet sneeze (Fable, 2026-12-15;
artifacts/handoff-2026-12/FABLE-BRIEFS.md "Missing assets").

Built only from sine partials and shaped white noise in numpy, with the helpers from
scripts/synth_hatch_rarity.py and the little voice from scripts/synth_feeding_sfx.py. No samples,
no recordings, no AI audio. Fixed seeds make every run byte-identical.

  rarity_glimmer       the tier above rarity_rare: H.glimmer (a two-octave harp rise, a 0.45 s held
                       breath, the family pop under a three-bell C major chord, a glass tail).
                       The pop is 1.40 s into the file (H.HIT["glimmer"]).
  garden_glimmer_bell  what the rest of the garden hears: one soft low bell (C5) and a high answer
                       (G6, a twelfth up) 0.62 s later, with a long tail. No pop, no harp, soft
                       strikes: it sits under the garden music and never reads as the viewer's own hatch.
  pet_sneeze           a breath in that rises, a beat of nothing, a tiny "chi". One file; the game
                       pitches it per family with the coos' own table (PetCooScheduler.Coos.Pitch).

Run from the repository root:  python scripts/synth_glimmer_and_sneeze.py
Writes: assets/audio/custom/egg_drop_<cue>.wav  (44.1 kHz mono 16-bit)
Prints measurements read back from the written files; exits non-zero on a miss.
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import synth_hatch_rarity as H
import synth_feeding_sfx as F   # voice, swell, ramp

SR = H.SR
NOTE = H.NOTE
C5 = NOTE["C5"]

# cue -> (length s, allowed (min, max) s, peak dBFS, suggested Roblox Sound.Volume)
CUES = {
    "rarity_glimmer": (3.60, (3.5, 3.7), -1.0, 1.0),          # rarity_rare plays at 1.0
    "garden_glimmer_bell": (2.50, (2.4, 2.6), -3.0, 0.30),    # 3D from the hatcher, to 120 studs
    "pet_sneeze": (0.36, (0.3, 0.4), -4.0, 0.40),             # the stand-in squeak plays at 0.4
}
# PlaybackSpeed per family for pet_sneeze: the coos' table, unchanged.
SNEEZE_PITCH = {"pip": 1.0, "puddle": 0.92, "wick": 1.12, "orbit": 0.84}
SNEEZE_CHI_AT = 0.200


def soft_bell(freq, seconds, tau, attack, hum=0.0, beat=(5.0, 0.55)):
    """A bell struck with a felt mallet: the rarity bell's partials with the glint turned down and
    a slower onset, a slow beat on the fundamental (`beat`: cents apart, level), and (for the low one) a quiet hum an octave under."""
    out = H.buf(seconds)
    for ratio, amp, scale in ((1.0, 1.0, 1.0), (2.0, 0.20, 0.60), (2.756, 0.10, 0.28), (5.404, 0.03, 0.10)):
        if freq * ratio < SR * 0.45:
            out += amp * H.tone(freq * ratio, seconds) * H.decay(seconds, tau * scale, attack)
    out += beat[1] * H.tone(freq * 2 ** (beat[0] / 1200), seconds, 1.3) * H.decay(seconds, tau, attack * 2)
    if hum:
        out += hum * H.tone(freq * 0.5, seconds) * H.decay(seconds, tau * 1.2, 0.03)
    return out


def garden_glimmer_bell(rng):
    x = H.buf(CUES["garden_glimmer_bell"][0])
    H.add(x, soft_bell(C5, 2.40, 0.80, 0.008, hum=0.12, beat=(3.0, 0.30)), 0.0, 1.00)   # 0.9 Hz, shallow: a bell, not a wobble
    H.add(x, soft_bell(NOTE["G6"], 1.80, 0.62, 0.006), 0.62, 0.80)
    H.add(x, H.glass(NOTE["C7"], 1.40, 0.35, 0.55), 0.80, 0.045)       # one thread of the sting's glass
    H.add(x, H.glitter(rng, 1.10, 7, lo="C7", hi="G7"), 0.75, 0.05)
    return H.finish(H.reverb(x, 0.26, 1.15, 0.83), peak_db=CUES["garden_glimmer_bell"][2], release=0.60)


def pet_sneeze(rng):
    x = H.buf(CUES["pet_sneeze"][0])
    # "Ah...": the breath in, rising, with a faint voiced catch that climbs with it.
    length = 0.17
    u = F.ramp(length)
    low = H.band_noise(rng, length, 800, 2400)
    high = H.band_noise(rng, length, 2400, 6000)
    breath = (low * (1 - u) + high * u) * np.sin(np.pi * u ** 0.75) ** 1.3 * (0.35 + 0.65 * u)
    H.add(x, breath, 0.0, 0.95)
    catch = F.voice(620 + 300 * u ** 1.4, [(np.full(len(u), 700.0), 200, 1.0), (np.full(len(u), 1500.0), 300, 0.3)], harmonics=6)
    catch *= F.swell(length, 0.05, 0.03) * u
    H.add(x, catch / (np.max(np.abs(catch)) + 1e-12), 0.0, 0.05)
    # 30 ms of nothing, then "chi": a "ch" of bright noise and a tiny falling "ee".
    at = SNEEZE_CHI_AT
    ch = H.band_noise(rng, 0.055, 2600, 9500) * H.decay(0.055, 0.014, 0.0015)
    H.add(x, ch, at, 1.0)
    length = 0.125
    u = F.ramp(length)
    f0 = 1180 - 300 * u ** 0.7 + 90 * np.exp(-u / 0.05)
    ee = F.voice(f0, [(np.full(len(u), 380.0), 160, 0.35), (f0, 150, 1.0), (np.full(len(u), 2750.0), 420, 0.40)], harmonics=6)
    ee *= F.swell(length, 0.006, 0.085) * np.exp(-u / 0.55)
    H.add(x, ee / (np.max(np.abs(ee)) + 1e-12), at + 0.012, 0.62)
    return H.finish(H.reverb(x, 0.05, 0.5, 0.55), peak_db=CUES["pet_sneeze"][2], release=0.03)


def db(v):
    return 20 * math.log10(max(float(v), 1e-9))


def rms(x):
    return math.sqrt(float(np.mean(x ** 2))) if len(x) else 0.0


def seg(x, a, b):
    return x[int(a * SR):int(b * SR)]


def centroid(x):
    spec = np.abs(np.fft.rfft(x * np.hanning(len(x)))) ** 2
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return float(np.sum(f * spec) / np.sum(spec))


def strongest(x, count=3, lo=200):
    """The strongest spectral peaks at least a semitone apart: (Hz, dB under the top one)."""
    spec = np.abs(np.fft.rfft(x * np.hanning(len(x))))
    f = np.fft.rfftfreq(len(x), 1 / SR)
    spec[f < lo] = 0
    out = []
    for i in np.argsort(spec)[::-1]:
        if all(abs(math.log2(f[i] / g)) > 1 / 12 for g, _ in out):
            out.append((float(f[i]), db(spec[i] / spec.max())))
            if len(out) == count:
                break
    return out


def band(x, lo, hi):
    """Level of one band, dB (relative)."""
    spec = np.abs(np.fft.rfft(x * np.hanning(len(x)))) ** 2
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return 10 * math.log10(float(np.sum(spec[(f >= lo) & (f < hi)])) / len(x) + 1e-18)


def near(freq, target, cents=25):
    return abs(1200 * math.log2(freq / target)) < cents


def main():
    made = {
        "rarity_glimmer": H.finish(H.glimmer(np.random.default_rng(44)), peak_db=CUES["rarity_glimmer"][2], release=0.001),
        "garden_glimmer_bell": garden_glimmer_bell(np.random.default_rng(20261215)),
        "pet_sneeze": pet_sneeze(np.random.default_rng(20261216)),
    }
    ok = True
    for name, x in made.items():
        length, (lo, hi), peak_db, vol = CUES[name]
        path = os.path.join(H.MASTERS, "egg_drop_%s.wav" % name)
        H.write_wav(path, x)
        x = H.read_wav(path)
        d = H.describe(x)
        tail = db(np.max(np.abs(x[-int(0.02 * SR):])))
        spec = np.abs(np.fft.rfft(x)) ** 2
        f = np.fft.rfftfreq(len(x), 1 / SR)
        under300 = float(np.sum(spec[f < 300]) / np.sum(spec))
        good = lo <= d["seconds"] <= hi and abs(d["peak_dbfs"] - peak_db) < 0.2 and tail < -40 and abs(float(np.mean(x))) < 1e-3
        notes = []
        if name == "rarity_glimmer":
            hit = H.HIT["glimmer"]
            rare = H.read_wav(os.path.join(H.MASTERS, "egg_drop_rarity_rare.wav"))
            r = H.describe(rare)
            # The pop's onset: the first sample past half the hit's own peak (the peak itself sits
            # later, in the thump and the strummed bells).
            head = np.abs(seg(x, hit - 0.02, hit + 0.05))
            hit_at = hit - 0.02 + int(np.argmax(head > 0.5 * head.max())) / SR
            gap = db(rms(seg(x, hit - 0.30, hit - 0.02)))
            rise = db(rms(seg(x, hit - 0.75, hit - 0.45)))
            struck = db(rms(seg(x, hit, hit + 0.10)))
            chord = [p for p, _ in strongest(seg(x, hit + 0.15, hit + 1.15), 3)]
            triad = all(any(near(p, NOTE[n]) for p in chord) for n in ("C6", "E6", "G6"))
            late = db(rms(seg(x, 3.0, 3.3)))
            good &= abs(hit_at - hit) < 0.01 and gap < rise - 8 and gap < struck - 14 and triad and late > -60
            good &= abs(d["loudest_50ms_dbfs"] - r["loudest_50ms_dbfs"]) < 2.5 and d["energy"] > r["energy"] and d["above_4khz_share"] >= r["above_4khz_share"]
            notes += ["pop onset at %.3f s" % hit_at,
                      "rise %.1f / gap %.1f / hit %.1f dBFS rms (last 0.3 s of the run, the breath, first 0.1 s of the hit)" % (rise, gap, struck),
                      "chord peaks %s Hz (C6 %.0f, E6 %.0f, G6 %.0f)" % (", ".join("%.0f" % p for p in sorted(chord)), NOTE["C6"], NOTE["E6"], NOTE["G6"]),
                      "tail at 3.0-3.3 s %.1f dBFS rms" % late,
                      "vs rarity_rare: loudest 50 ms %.1f / %.1f dBFS, rms %.1f / %.1f, energy %.3f / %.3f, centroid %d / %d Hz, above 4 kHz %.1f%% / %.1f%%"
                      % (d["loudest_50ms_dbfs"], r["loudest_50ms_dbfs"], d["rms_dbfs"], r["rms_dbfs"], d["energy"], r["energy"],
                         d["centroid_hz"], r["centroid_hz"], 100 * d["above_4khz_share"], 100 * r["above_4khz_share"])]
        elif name == "garden_glimmer_bell":
            first = strongest(seg(x, 0.05, 0.55), 1)[0][0]
            answer = strongest(seg(x, 0.66, 0.96), 2)
            onset = band(seg(x, 0.64, 0.84), 1450, 1700) - band(seg(x, 0.40, 0.60), 1450, 1700)
            at_1s, at_2s = db(rms(seg(x, 0.95, 1.05))), db(rms(seg(x, 1.95, 2.05)))
            crest = d["peak_dbfs"] - d["rms_dbfs"]
            good &= near(first, C5) and any(near(p, NOTE["G6"]) for p, _ in answer) and onset > 20 and at_2s > -50
            good &= d["above_4khz_share"] < 0.02 and under300 < 0.06
            notes += ["low bell %.0f Hz (C5 %.0f), answer peaks %s Hz (G6 %.0f)" % (first, C5, ", ".join("%.0f" % p for p, _ in answer), NOTE["G6"]),
                      "answer lifts the 1450-1700 Hz band %.1f dB at 0.62 s; %.1f dBFS rms at 1 s, %.1f at 2 s; crest %.1f dB" % (onset, at_1s, at_2s, crest)]
        else:
            chi = SNEEZE_CHI_AT
            c1, c2 = centroid(seg(x, 0.0, 0.085)), centroid(seg(x, 0.085, 0.17))
            breath, hold, burst = db(rms(seg(x, 0.02, 0.16))), db(rms(seg(x, chi - 0.022, chi - 0.004))), db(rms(seg(x, chi, chi + 0.08)))
            peak_at = int(np.argmax(np.abs(x))) / SR
            ee = strongest(seg(x, chi + 0.03, chi + 0.11), 1, lo=500)[0][0]
            good &= c2 > c1 * 1.2 and burst > breath + 6 and hold < burst - 12 and chi <= peak_at <= chi + 0.06 and under300 < 0.02
            notes += ["breath in: centroid %.0f then %.0f Hz (rises), %.1f dBFS rms; hold %.1f; chi %.1f, peak at %.3f s, 'ee' near %.0f Hz"
                      % (c1, c2, breath, hold, burst, peak_at, ee),
                      "per family: " + ", ".join("%s x%.2f = %.2f s, 'ee' %.0f Hz" % (k, v, d["seconds"] / v, ee * v) for k, v in SNEEZE_PITCH.items())]
        ok &= bool(good)
        print("%-20s %.2f s  peak %.2f dBFS  rms %.1f dBFS  loudest 50 ms %.1f  tail %.0f dB  centroid %d Hz  >4 kHz %.1f%%  <300 Hz %.1f%%  volume %.2f  %s"
              % (name, d["seconds"], d["peak_dbfs"], d["rms_dbfs"], d["loudest_50ms_dbfs"], tail, d["centroid_hz"],
                 100 * d["above_4khz_share"], 100 * under300, vol, "ok" if good else "MISS"))
        for line in notes:
            print("    " + line)
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
