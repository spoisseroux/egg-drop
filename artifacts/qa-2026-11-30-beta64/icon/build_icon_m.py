"""Icon M drafts: L1, louder (Fable, 2026-11-30; beta 64 row 6). Drafts only; nothing is uploaded.

Spencer on the live L1: "bigger and more readable colors / background texture ... still looks kinda bland on
mobile? Too small?". Same hero as L1 (the Bear hatching out of the yellow egg on the Pocket Deck), cropped in
tighter, with fewer and bigger toys, a two-colour background that survives at 150 px and an ink outline.

Built on ../../qa-2026-11-29-beta58/build_icon_l.py (our own Studio cut-outs plus PIL shapes; no AI imagery,
no outside assets, no type).

Run: python build_icon_m.py
 ->  icon-M1..M4.png (512), icon-M*-1024.png, ICON-COMPARE.png
     python build_icon_m.py final
 ->  icon-FINAL.png, icon-FINAL-1024.png, ICON-FINAL-ROW.png (M2a without the Star Studs)
     python build_icon_m.py dressed
 ->  icon-M2a..M2c.png, their -1024s, ICON-COMPARE-M2-DRESSED.png (needs outfit-layers/, from render_outfit_layers.py)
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


# ---------------------------------------------------------------- M2 dressed (Spencer: "M2 but add a hat ... and some more accessories")
# The game's own wardrobe meshes, rendered by render_outfit_layers.py from one camera turned like the Studio
# cut-out of the Bear's head (captures/S3.png), then laid on that cut-out with a two-point fit.
LAYERS = os.path.join(HERE, "outfit-layers")
PAD = 200  # room round the S3 frame, in S3 px, for a hat above the ears
# Landmarks: (render px on the 1024 layer) -> (S3 px). Hats and ear studs ride the ears, specs ride the eyes.
EARS = (((250, 330), (780, 320)), ((95, 152), (572, 88)))
EYES = (((392, 633), (740, 620)), ((162, 402), (550, 345)))
FIT = {"beanie": EARS, "partyhat": EARS, "sunhat": EARS, "flowercrown": EARS, "starstud": EARS, "specs": EYES}
MIDNIGHT, CHERRY = rgb("#2F2C7C"), rgb("#E9574C")  # WearableVariants' own hexes


def fit_layer(name, tint=None, grow=1.0, nudge=(0, 0), clip=False):
    """One outfit layer in padded S3 space. `tint` recolours it to a real variant's hex, keeping its shading."""
    im = Image.open(os.path.join(LAYERS, f"layer-{name}.png")).convert("RGBA")
    if tint:
        a = np.asarray(im).astype(np.float32)
        lum = a[..., :3].mean(-1, keepdims=True) / max(1.0, a[..., :3][a[..., 3] > 128].mean())
        a[..., :3] = np.clip(np.array(tint, np.float32) * np.clip(lum, 0.55, 1.5), 0, 255)
        im = Image.fromarray(a.astype(np.uint8))
    (s0, s1), (d0, d1) = FIT[name]
    s0, s1, d0, d1 = (complex(*v) for v in (s0, s1, d0, d1))
    m = (d1 - d0) / (s1 - s0) * grow                      # scale and turn, as one complex number
    mid_s, mid_d = (s0 + s1) / 2, (d0 + d1) / 2 + complex(*nudge) + complex(PAD, PAD)
    inv = 1 / m                                           # PIL wants output -> input
    t = mid_s - inv * mid_d
    size = (729 + PAD * 2, 722 + PAD)
    out = im.transform(size, Image.AFFINE, (inv.real, -inv.imag, t.real, inv.imag, inv.real, t.imag), Image.BICUBIC)
    if clip:  # keep it on the cut-out's head (the render's head is narrower, so the specs' arms overshoot)
        head = Image.new("L", size, 0)
        head.paste(bi.load(os.path.join(v3.CAP, "S3.png")).getchannel("A"), (PAD, PAD))
        head = head.filter(ImageFilter.MaxFilter(9))
        out.putalpha(Image.fromarray((np.asarray(out.getchannel("A")).astype(np.float32) * np.asarray(head) / 255).astype(np.uint8)))
    return out


def outfit(parts):
    acc = Image.new("RGBA", (729 + PAD * 2, 722 + PAD), (0, 0, 0, 0))
    for part in parts:
        acc.alpha_composite(fit_layer(**part) if isinstance(part, dict) else fit_layer(part))
    return acc


def dressed_hero(c, parts, k, cx=512, dy=0, ink=18, pal=1.0, lift=0, **kw):
    """hero() with the outfit laid over the Bear's head, inside the same ink outline."""
    acc = outfit(parts)
    bsz = 0.76 * k * pal                                   # build_v3.hero's head scale
    ox, oy = cx - 512 * k, 1024 * (1 - k) + dy
    hx, hy = ox + (512 + 14 * pal) * k, oy + (642 - lift + 8 * pal) * k
    bx, by = int(hx - round(729 * bsz) / 2), int(hy - 640 * bsz)
    small = acc.resize((round(acc.width * bsz), round(acc.height * bsz)), Image.LANCZOS)
    pos = (bx - round(PAD * bsz), by - round(PAD * bsz))
    # a thin ink line round each piece, so yellow studs and a red hat keep their edge on the lemon disc
    edge = small.getchannel("A").point(lambda v: 255 if v > 90 else 0).filter(ImageFilter.MaxFilter(9))
    edge = edge.filter(ImageFilter.GaussianBlur(1.0))
    line = Image.new("RGBA", small.size, INK + (255,))
    line.putalpha(edge)

    def lay_on(target):
        target.alpha_composite(line, pos) if pos[0] >= 0 and pos[1] >= 0 else bi.paste(target, line, pos)
        bi.paste(target, small, pos)

    lay = Image.new("RGBA", c.size, (0, 0, 0, 0))
    g, r_ = v3.glow, v3.rays
    v3.glow = v3.rays = lambda *a, **k_: None
    try:
        L.hero_at(lay, k, cx, dy, pal=pal, lift=lift, **kw)
    finally:
        v3.glow, v3.rays = g, r_
    lay_on(lay)
    solid = lay.getchannel("A").point(lambda v: 255 if v > 150 else 0)
    solid = solid.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))
    edge2 = solid.filter(ImageFilter.GaussianBlur(ink * 0.55)).point(lambda v: 255 if v > 18 else 0)
    o = Image.new("RGBA", c.size, INK + (255,))
    o.putalpha(edge2.filter(ImageFilter.GaussianBlur(1.2)))
    c.alpha_composite(o)
    L.hero_at(c, k, cx, dy, pal=pal, lift=lift, **kw)
    lay_on(c)


def m2_dressed(parts, toys=True, k=0.92, dy=-6, pal=1.14):
    c = Image.new("RGBA", (M, M))
    checker(c, ROYAL, rgb("#3C86FF"), cell=128, rot=12)
    vignette(c, 0.4, (4, 10, 90))
    L.starburst(c, 512, 400, 520, 430, 14, rot=6, fill=ORANGE, edge=WHITE, edge_w=14, shadow=INK, sh=14)
    L.disc(c, 512, 400, 372, LEMON)
    if toys:
        toy(c, "P-toy-top", 140, 176, tall=280, rot=12)
        toy(c, "P-toy-bone", 872, 176, wide=290, rot=-24)
    dressed_hero(c, parts, k, dy=dy, pal=pal, deck_w=1060, deck_y=540)
    rim(c, 22, INK, LEMON, 12)
    return c


# Hats are drawn a little over their in-game size so they still read at 100 px (the Book thumbnails do the same).
BEANIE = dict(name="beanie", grow=1.2, nudge=(0, -6))


def icon_m2a():
    """Pom Beanie + Star Studs."""
    return m2_dressed(["starstud", BEANIE])


def icon_m2b():
    """Pom Beanie + Midnight Round Specs + Star Studs."""
    return m2_dressed([dict(name="specs", tint=MIDNIGHT, clip=True), "starstud", BEANIE])


def icon_m2c():
    """Party Hat + Cherry Round Specs."""
    return m2_dressed([dict(name="specs", tint=CHERRY, clip=True), dict(name="partyhat", grow=1.35, nudge=(0, -8))])


def icon_final():
    """Spencer's final pick: M2a without the Star Studs. Pom Beanie only."""
    return m2_dressed([BEANIE])


DRESSED = (("M2a", "M2a  Pom Beanie + Star Studs", icon_m2a),
           ("M2b", "M2b  Pom Beanie + Midnight Round Specs + Star Studs", icon_m2b),
           ("M2c", "M2c  Party Hat + Cherry Round Specs", icon_m2c))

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


def save(key, big):
    big.save(os.path.join(HERE, f"icon-{key}-1024.png"))
    big.resize((512, 512), Image.LANCZOS).save(os.path.join(HERE, f"icon-{key}.png"))
    print("wrote", key)


if __name__ == "__main__":
    live = Image.open(os.path.join(L_DIR, "icon-L1-1024.png")).convert("RGB")
    if "dressed" in sys.argv[1:]:
        icons = {"L1  live now": live,
                 "M2  Spencer's pick, bare": Image.open(os.path.join(HERE, "icon-M2-1024.png")).convert("RGB")}
        for key, label, fn in DRESSED:
            icons[label] = fn().convert("RGB")
            save(key, icons[label])
        compare(icons).save(os.path.join(HERE, "ICON-COMPARE-M2-DRESSED.png"))
        print("wrote ICON-COMPARE-M2-DRESSED.png")
        sys.exit()
    if "final" in sys.argv[1:]:
        big = icon_final().convert("RGB")
        big.save(os.path.join(HERE, "icon-FINAL-1024.png"))
        big.resize((512, 512), Image.LANCZOS).save(os.path.join(HERE, "icon-FINAL.png"))
        compare({"L1  live now": live, "FINAL  M2a, Pom Beanie, no studs": big}).save(os.path.join(HERE, "ICON-FINAL-ROW.png"))
        print("wrote icon-FINAL.png, icon-FINAL-1024.png, ICON-FINAL-ROW.png")
        sys.exit()
    icons = {"L1  live now": live}
    for key, label, fn in VARIANTS:
        if sys.argv[1:] and key not in sys.argv[1:]:
            continue
        icons[label] = fn().convert("RGB")
        save(key, icons[label])
    if len(icons) == len(VARIANTS) + 1:
        compare(icons).save(os.path.join(HERE, "ICON-COMPARE.png"))
        print("wrote ICON-COMPARE.png")
