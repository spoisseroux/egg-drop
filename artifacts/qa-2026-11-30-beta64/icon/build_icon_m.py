"""Icon M drafts: L1, louder (Fable, 2026-11-30; beta 64 row 6). Drafts only; nothing is uploaded.

Spencer on the live L1: "bigger and more readable colors / background texture ... still looks kinda bland on
mobile? Too small?". Same hero as L1 (the Bear hatching out of the yellow egg on the Pocket Deck), cropped in
tighter, with fewer and bigger toys, a two-colour background that survives at 150 px and an ink outline.

Built on ../../qa-2026-11-29-beta58/build_icon_l.py (our own Studio cut-outs plus PIL shapes; no AI imagery,
no outside assets, no type).

Run: python build_icon_m.py
 ->  icon-M1..M4.png (512), icon-M*-1024.png, ICON-COMPARE.png
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
L_DIR = os.path.join(HERE, "..", "..", "qa-2026-11-29-beta58")
sys.path.insert(0, L_DIR)
import build_icon_l as L  # noqa: E402

v3, bi = L.v3, L.bi
M, SS = 1024, 3
rgb = bi.rgb
INK = rgb("#0E0F12")
WHITE = (255, 255, 255)
ROYAL, ROYAL_DEEP, AZURE = rgb("#1E5BFF"), rgb("#1238C8"), rgb("#35B6FF")
ORANGE, ORANGE_DEEP, LEMON = rgb("#FF8A1F"), rgb("#F2620C"), rgb("#FFD84A")
PINK, MAGENTA, GRAPE = rgb("#FF4FA3"), rgb("#E0218A"), rgb("#7A2BE0")


# ---------------------------------------------------------------- backgrounds
def rays(c, cx, cy, n, col_a, col_b, rot=0.0):
    """A sunburst of 2n wedges in two flat colours, running off the frame."""
    c.paste(col_a + (255,), (0, 0, c.width, c.height))

    def f(d, s):
        R = 2200
        for i in range(n):
            a0 = np.radians(rot + i * 360 / n)
            a1 = np.radians(rot + (i + 0.5) * 360 / n)
            d.polygon([(cx * s, cy * s), ((cx + R * np.cos(a0)) * s, (cy + R * np.sin(a0)) * s),
                       ((cx + R * np.cos(a1)) * s, (cy + R * np.sin(a1)) * s)], fill=col_b + (255,))
    L.shape(c, f)


def checker(c, col_a, col_b, cell=128, rot=0.0, off=(0, 0)):
    big = Image.new("RGB", (M * 2, M * 2), col_a)
    d = ImageDraw.Draw(big)
    for j in range(-1, M * 2 // cell + 2):
        for i in range(-1, M * 2 // cell + 2):
            if (i + j) % 2:
                d.rectangle((i * cell + off[0], j * cell + off[1],
                             (i + 1) * cell + off[0] - 1, (j + 1) * cell + off[1] - 1), fill=col_b)
    big = big.rotate(rot, Image.BICUBIC)
    c.paste(big.crop((M // 2, M // 2, M // 2 + M, M // 2 + M)))


def grad(c, top, bottom, angle=0.0):
    yy, xx = np.mgrid[0:M, 0:M].astype(np.float32) / M
    t = np.clip(yy * np.cos(np.radians(angle)) + xx * np.sin(np.radians(angle)), 0, 1)[..., None]
    arr = np.array(top, np.float32) * (1 - t) + np.array(bottom, np.float32) * t
    c.paste(Image.fromarray(arr.astype(np.uint8)).convert("RGBA"))


def vignette(c, strength=0.35, col=(0, 0, 40)):
    yy, xx = np.mgrid[0:M, 0:M].astype(np.float32)
    r = np.hypot(xx - M / 2, yy - M / 2) / (M * 0.72)
    a = np.clip((r - 0.55) / 0.45, 0, 1) ** 1.6 * strength
    lay = Image.new("RGBA", (M, M), col + (0,))
    lay.putalpha(Image.fromarray((a * 255).astype(np.uint8)))
    c.alpha_composite(lay)


def rim(c, w=26, col=INK, inner=None, inner_w=8, radius=120):
    """A frame inside the square. Roblox rounds the corners itself, so the inside corner is rounded more."""
    s = SS
    m = Image.new("L", (M * s, M * s), 255)
    ImageDraw.Draw(m).rounded_rectangle((w * s, w * s, (M - w) * s, (M - w) * s), radius=radius * s, fill=0)
    big = Image.new("RGBA", (M * s, M * s), col + (255,))
    big.putalpha(m)
    if inner:
        ImageDraw.Draw(big).rounded_rectangle((w * s, w * s, (M - w) * s, (M - w) * s), radius=radius * s,
                                              outline=inner + (255,), width=inner_w * s)
    c.alpha_composite(big.resize((M, M), Image.LANCZOS))


# ---------------------------------------------------------------- the hero, with an ink outline
def hero(c, k, cx=512, dy=0, ink=18, ink_col=INK, **kw):
    """L1's hero (Bear, egg, deck) with a thick ink outline round the whole group."""
    lay = Image.new("RGBA", c.size, (0, 0, 0, 0))
    g, r_ = v3.glow, v3.rays
    v3.glow = v3.rays = lambda *a, **k_: None
    try:
        L.hero_at(lay, k, cx, dy, **kw)
    finally:
        v3.glow, v3.rays = g, r_
    solid = lay.getchannel("A").point(lambda v: 255 if v > 150 else 0)
    solid = solid.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))
    if ink:
        edge = solid.filter(ImageFilter.GaussianBlur(ink * 0.55)).point(lambda v: 255 if v > 18 else 0)
        edge = edge.filter(ImageFilter.GaussianBlur(1.2))
        o = Image.new("RGBA", c.size, ink_col + (255,))
        o.putalpha(edge)
        c.alpha_composite(o)
    L.hero_at(c, k, cx, dy, **kw)


def toy(c, name, cx, cy, **kw):
    """A sticker with a fat white edge and a hard ink shadow."""
    kw.setdefault("out", 14)
    kw.setdefault("sh", 12)
    L.put_toy(c, L.cap_im() if name == "cap" else name, cx, cy, **kw)


# ---------------------------------------------------------------- variants
def icon_m1():
    """Blue sunburst: royal and azure rays, orange rim."""
    c = Image.new("RGBA", (M, M))
    rays(c, 512, 500, 12, ROYAL, AZURE, rot=-7.5)
    vignette(c, 0.45, (4, 10, 90))
    v3.glow(c, 512, 420, 560, 0.55)
    toy(c, "P-toy-carrot", 150, 170, tall=300, rot=14)
    toy(c, "P-toy-ball", 868, 180, tall=250)
    hero(c, 0.92, dy=-20, pal=1.2, deck_w=1060, deck_y=540)
    rim(c, 22, INK, ORANGE, 12)
    return c


def icon_m2():
    """UI checker: the menus' blue checker, an orange starburst plate behind the Bear."""
    c = Image.new("RGBA", (M, M))
    checker(c, ROYAL, rgb("#3C86FF"), cell=128, rot=12)
    vignette(c, 0.4, (4, 10, 90))
    L.starburst(c, 512, 400, 520, 430, 14, rot=6, fill=ORANGE, edge=WHITE, edge_w=14, shadow=INK, sh=14)
    L.disc(c, 512, 400, 372, LEMON)
    toy(c, "P-toy-top", 150, 170, tall=290, rot=12)
    toy(c, "P-toy-bone", 862, 170, wide=300, rot=-24)
    hero(c, 0.92, dy=-20, pal=1.2, deck_w=1060, deck_y=540)
    rim(c, 22, INK, LEMON, 12)
    return c


def icon_m3():
    """Candy: pink to grape, big halftone, lemon burst."""
    c = Image.new("RGBA", (M, M))
    grad(c, PINK, GRAPE, angle=20)
    L.halftone(c, (M + 30, M + 30), 900, rgb("#5A17C4"), pitch=64, rmax=26)
    L.halftone(c, (-30, -30), 700, rgb("#FF8CC4"), pitch=64, rmax=24)
    L.starburst(c, 512, 410, 500, 400, 14, rot=0, fill=LEMON, edge=WHITE, edge_w=14, shadow=INK, sh=14)
    L.disc(c, 512, 410, 350, AZURE, ring=WHITE, ring_w=10)
    toy(c, "P-toy-carrot", 150, 170, tall=300, rot=14)
    toy(c, "P-toy-ball", 868, 180, tall=250)
    hero(c, 0.92, dy=-20, pal=1.2, deck_w=1060, deck_y=540)
    rim(c, 22, INK, WHITE, 12)
    return c


def icon_m4():
    """Face first: the tightest crop, an orange burst on blue rays, no toys."""
    c = Image.new("RGBA", (M, M))
    rays(c, 512, 470, 10, ROYAL_DEEP, ROYAL, rot=-9)
    vignette(c, 0.4, (4, 10, 90))
    L.starburst(c, 512, 420, 500, 390, 12, rot=15, fill=ORANGE, edge=LEMON, edge_w=22, shadow=INK, sh=16)
    v3.glow(c, 512, 400, 460, 0.35, (255, 240, 170))
    hero(c, 0.92, dy=40, pal=1.42, deck_w=1160, deck_y=580, ink=22)
    rim(c, 22, INK, LEMON, 12)
    return c


VARIANTS = (("M1", "M1  blue sunburst", icon_m1), ("M2", "M2  UI checker + orange", icon_m2),
            ("M3", "M3  candy", icon_m3), ("M4", "M4  face first", icon_m4))


# ---------------------------------------------------------------- the phone row
SHOT = os.path.join(HERE, "..", "shot-05.png")
ROW = (0, 880, 1206, 1580)  # the "Continue" row of the 1206 px wide phone capture


TILE = (526, 152, 826, 452)  # the live icon's tile in ROW, measured from the capture: 300 px square


def font(size, bold=True):
    for f in (("arialbd.ttf", "segoeuib.ttf") if bold else ("arial.ttf", "segoeui.ttf")):
        try:
            return ImageFont.truetype(f, size)
        except OSError:
            pass
    return ImageFont.load_default()


def compare(icons):
    shot = Image.open(SHOT).convert("RGB")
    row = shot.crop(ROW)
    x0, y0, x1, y1 = TILE
    side = x1 - x0
    print("tile", x0, y0, x1, y1, "side", side)
    bg = row.getpixel((5, 5))
    pad, label_h = 40, 64
    small = (150, 100)
    extra = pad + sum(small) + pad * 2
    rh = row.height + label_h
    out = Image.new("RGB", (row.width + extra, pad + len(icons) * (rh + pad) + 60), (30, 32, 38))
    d = ImageDraw.Draw(out)
    y = pad
    for label, im in icons.items():
        d.text((pad, y + 12), label, font=font(36), fill=(255, 255, 255))
        r = row.copy()
        t = bi.rounded(im.resize((side, side), Image.LANCZOS).convert("RGBA"), round(side * 0.085))
        ImageDraw.Draw(r).rectangle((x0 - 2, y0 - 2, x1 + 2, y1 + 2), fill=bg)
        r.paste(t, (x0, y0), t)
        out.paste(r, (0, y + label_h))
        sx = row.width + pad
        out.paste(bg, (row.width, y + label_h, out.width, y + label_h + row.height))
        for s in small:
            t = bi.rounded(im.resize((s, s), Image.LANCZOS).convert("RGBA"), round(s * 0.085))
            out.paste(t, (sx, y + label_h + 150), t)
            d.text((sx, y + label_h + 150 + s + 14), f"{s} px", font=font(22, False), fill=(190, 194, 204))
            sx += s + pad
        y += rh + pad
    d.text((pad, y), f"Left: the real phone capture (shot-05, 1206 px wide), our tile swapped in at its true {side} px. "
                     "Right: the same tile at 150 and 100 px.", font=font(22, False), fill=(190, 194, 204))
    return out


if __name__ == "__main__":
    icons = {"L1  live now": Image.open(os.path.join(L_DIR, "icon-L1-1024.png")).convert("RGB")}
    for key, label, fn in VARIANTS:
        if sys.argv[1:] and key not in sys.argv[1:]:
            continue
        big = fn().convert("RGB")
        big.save(os.path.join(HERE, f"icon-{key}-1024.png"))
        big.resize((512, 512), Image.LANCZOS).save(os.path.join(HERE, f"icon-{key}.png"))
        icons[label] = big
        print("wrote", key)
    if len(icons) == len(VARIANTS) + 1:
        compare(icons).save(os.path.join(HERE, "ICON-COMPARE.png"))
        print("wrote ICON-COMPARE.png")
