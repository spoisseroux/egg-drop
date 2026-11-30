"""Beta (62) row 10: the blush board (Fable). The rule in src/shared/PetPalette.lua (Palette.blushFor), mirrored here to
draw every catalogue colour with the new blush (left cheek) beside the old fixed pink (right cheek), and to print the
weakest contrasts (CIE76 delta E, body against blush).

    python artifacts/qa-2026-11-30-beta62/blush_board.py artifacts/qa-2026-11-30-beta62/blush-board.png
"""
import colorsys
import math
import re
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
rows = re.findall(r'id="(\w+)",name="([^"]+)",hex="(#\w+)"', (ROOT / "src/shared/ColourRows.lua").read_text())


def hx(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))


def lin(c):
    return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4


def lab(c):
    r, g, b = [lin(x) for x in c]
    X = .4124 * r + .3576 * g + .1805 * b
    Y = .2126 * r + .7152 * g + .0722 * b
    Z = .0193 * r + .1192 * g + .9505 * b
    f = lambda t: t ** (1 / 3) if t > .008856 else 7.787 * t + 16 / 116
    fx, fy, fz = f(X / .9505), f(Y), f(Z / 1.089)
    return (116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz))


def dE(a, b):
    return math.dist(lab(a), lab(b))


def ss(a, b, x):
    t = max(0, min(1, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


# The rule's numbers (PetPalette.Blush).
B = dict(rose=348 / 360, pale=(.10, .32), near=(28, 62), dark=(.30, .42),
         candy=(.50, .97), deepSat=(.22, .85), deepValue=.62, deepPull=.5,
         lift=(.42, .50, 1.0))


def blush(body, base):
    h, s, v = colorsys.rgb_to_hsv(*body)
    colour = ss(B["pale"][0], B["pale"][1], s)
    d = abs(((h - B["rose"] + .5) % 1) - .5) * 360
    near = colour * (1 - ss(B["near"][0], B["near"][1], d))
    dark = 1 - ss(B["dark"][0], B["dark"][1], .299 * body[0] + .587 * body[1] + .114 * body[2])
    out = mix(base, colorsys.hsv_to_rgb(B["rose"], *B["candy"]), colour)
    hd = ((B["rose"] - h + .5) % 1 - .5)
    deep = colorsys.hsv_to_rgb((h + hd * B["deepPull"]) % 1, min(1, max(s + B["deepSat"][0], B["deepSat"][1])), v * B["deepValue"])
    out = mix(out, deep, near)
    lift = colorsys.hsv_to_rgb(B["rose"], B["lift"][0], min(B["lift"][2], v + B["lift"][1]))
    out = mix(out, lift, dark)
    return out


def main():
    base = hx("#FFB0BC")
    extra = [("white", "White", "#FFFFFF"), ("mix_rt", "Rose+Tide", "#AC4BFA"), ("mix_cr", "Rose+Citrus", "#FF733A"),
             ("mix_ci", "Citrus+Iris", "#EE6997"), ("tide_jar", "Tide", "#008DFF")]
    everything = extra + rows
    W, cell = 10, 150
    im = Image.new("RGB", (W * cell, ((len(everything) + W - 1) // W) * cell), "#202020")
    dr = ImageDraw.Draw(im)
    worst = []
    for i, (id_, _name, h) in enumerate(everything):
        body = hx(h)
        bl = blush(body, base)
        e = dE(body, bl)
        worst.append((e, id_, h, '#%02X%02X%02X' % tuple(round(x * 255) for x in bl), dE(body, base)))
        x, y = (i % W) * cell, (i // W) * cell
        dr.rectangle([x + 4, y + 4, x + cell - 4, y + cell - 4], fill=tuple(round(c * 255) for c in body))
        for cx, col in ((x + 45, bl), (x + 105, base)):
            for k in range(12, 0, -1):
                a = min(1, ((1 - k / 12) * .95 + .05) * 1.3) * .95
                c = mix(body, col, a)
                dr.ellipse([cx - 18 * k / 12 - 8, y + 60 - 11 * k / 12 - 5, cx + 18 * k / 12 + 8, y + 60 + 11 * k / 12 + 5],
                           fill=tuple(round(q * 255) for q in c))
        ink = (0, 0, 0) if sum(body) > 1.5 else (255, 255, 255)
        dr.text((x + 8, y + cell - 36), id_[:18], fill=ink)
        dr.text((x + 8, y + cell - 22), "new  old  dE %.0f / %.0f" % (e, dE(body, base)), fill=ink)
    if len(sys.argv) > 1:
        im.save(sys.argv[1])
    for w in sorted(worst)[:14]:
        print("%.1f %s %s -> %s (old %.1f)" % w)


if __name__ == "__main__":
    main()
