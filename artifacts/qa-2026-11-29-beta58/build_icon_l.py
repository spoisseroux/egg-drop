"""Icon L drafts: K with toys (Fable, 2026-11-29; brief in ICON-DIRECTION.md). Drafts only; nothing is uploaded.

Spencer on K: "feels a bit empty". Same hero as K (build_v3.hero: the Bear hatching on the Pocket Deck), with
the game's own toy cut-outs around him as stickers.

Everything is our own Studio cut-outs from ../store-listing/v2-new-look/captures (set/P-toy-*.png, the Toy
Egg's cap, and what K uses) plus shapes drawn here in PIL: starburst, sky disc, white sticker edges with hard
ink shadows, halftone dots, colour blocks. No AI imagery, no outside assets, no type added.

Run: python build_icon_l.py
 ->  icon-L1.png icon-L2.png icon-L3.png (512), icon-L*-1024.png, icons-KL.png (K and L1-L3 at 512/150/50),
     icons-KL-small.png (the 150 and 50 px tiles enlarged 3x, for judging the face)
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
V3 = os.path.join(HERE, "..", "store-listing", "v3-handheld")
sys.path.insert(0, V3)
import build_v3 as v3  # noqa: E402

bi, bs = v3.bi, v3.bs
M = 1024
SS = 3  # supersample for drawn shapes

SKY, SKY_DEEP, SKY_LIGHT = bi.rgb("#3BA7FF"), bi.rgb("#1F86E8"), bi.rgb("#6FC2FF")
LEMON, LEMON_DEEP = bi.rgb("#FFD84A"), bi.rgb("#F5B81F")
GUM, GUM_DEEP = bi.rgb("#FF7EB6"), bi.rgb("#F0589B")
MINT, CHERRY, WHITE = bi.rgb("#7FE0CF"), bi.rgb("#E9574C"), (255, 255, 255)
INK = bi.rgb("#0E0F12")  # CelebrationKit C.Ink
OUT, SH = 10, 8  # sticker edge and hard shadow, px on the 1024 canvas


# ---------------------------------------------------------------- drawn shapes
def shape(c, draw_fn):
    """Draw with ImageDraw at SS x and lay it on c (anti-aliased)."""
    big = Image.new("RGBA", (c.width * SS, c.height * SS), (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(big), SS)
    c.alpha_composite(big.resize(c.size, Image.LANCZOS))


def burst_pts(cx, cy, r_out, r_in, n, rot=0.0, s=1):
    pts = []
    for i in range(n * 2):
        a = np.radians(rot + i * 180 / n - 90)
        r = r_out if i % 2 == 0 else r_in
        pts.append(((cx + r * np.cos(a)) * s, (cy + r * np.sin(a)) * s))
    return pts


def starburst(c, cx, cy, r_out, r_in, n=16, rot=0.0, fill=LEMON, edge=WHITE, edge_w=10, shadow=INK, sh=10):
    def f(d, s):
        if shadow:
            d.polygon(burst_pts(cx + sh, cy + sh, r_out + edge_w, r_in + edge_w, n, rot, s), fill=shadow + (255,))
        if edge:
            d.polygon(burst_pts(cx, cy, r_out + edge_w, r_in + edge_w, n, rot, s), fill=edge + (255,))
        d.polygon(burst_pts(cx, cy, r_out, r_in, n, rot, s), fill=fill + (255,))
    shape(c, f)


def disc(c, cx, cy, r, fill, ring=None, ring_w=0):
    def f(d, s):
        if ring:
            d.ellipse(((cx - r - ring_w) * s, (cy - r - ring_w) * s, (cx + r + ring_w) * s, (cy + r + ring_w) * s), fill=ring + (255,))
        d.ellipse(((cx - r) * s, (cy - r) * s, (cx + r) * s, (cy + r) * s), fill=fill + (255,))
    shape(c, f)


def halftone(c, origin, reach, color, pitch=34, rmax=13, mask=None):
    """Dots on a 45 degree grid, biggest at `origin` and gone by `reach` px away. `mask` (L) limits them."""
    big = Image.new("RGBA", (c.width * SS, c.height * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    ox, oy = origin
    row = 0
    y = -pitch
    while y < c.height + pitch:
        x = -pitch + (pitch / 2 if row % 2 else 0)
        while x < c.width + pitch:
            t = 1 - np.hypot(x - ox, y - oy) / reach
            if t > 0.06:
                r = rmax * min(1.0, t * 1.25)
                d.ellipse(((x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS), fill=color + (255,))
            x += pitch
        y += pitch / 2
        row += 1
    layer = big.resize(c.size, Image.LANCZOS)
    if mask is not None:
        layer.putalpha(Image.fromarray((np.asarray(layer.getchannel("A")).astype(np.float32) * np.asarray(mask) / 255).astype(np.uint8)))
    c.alpha_composite(layer)


def flat(col):
    return Image.new("RGBA", (M, M), col + (255,))


# ---------------------------------------------------------------- stickers
def grow(mask, r):
    """Round dilation of an L mask by r px, with a clean anti-aliased edge."""
    big = mask.resize((mask.width * 2, mask.height * 2), Image.LANCZOS)
    k = np.asarray(big.filter(ImageFilter.GaussianBlur(r * 2 * 0.62))).astype(np.float32) / 255
    # a blurred disc edge sits at 0.5 on the outline; pushing the threshold down grows it by about r
    out = np.clip((k - 0.035) * 26, 0, 1)
    return Image.fromarray((out * 255).astype(np.uint8)).resize(mask.size, Image.LANCZOS)


def sticker(im, out=OUT, sh=SH, edge=WHITE, shadow=INK):
    """A cut-out as a die-cut sticker: its alpha tightened (so no capture fringe shows past the edge),
    a white border `out` px wide and a hard ink shadow `sh` px down-right. No blur."""
    pad = out + sh + 6
    w, h = im.width + pad * 2, im.height + pad * 2
    art = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    art.paste(im, (pad, pad))
    a = np.asarray(art.getchannel("A").filter(ImageFilter.MinFilter(3))).astype(np.float32) / 255
    a = np.clip((a - 0.45) / 0.35, 0, 1)  # drop the soft glow fringe of the capture
    art.putalpha(Image.fromarray((a * 255).astype(np.uint8)))
    solid = Image.fromarray((np.clip(a * 4, 0, 1) * 255).astype(np.uint8))
    border = grow(solid, out)
    res = Image.new("RGBA", (w + sh, h + sh), (0, 0, 0, 0))
    if shadow:
        s_ = Image.new("RGBA", (w, h), shadow + (255,))
        s_.putalpha(border)
        res.alpha_composite(s_, (sh, sh))
    e_ = Image.new("RGBA", (w, h), edge + (255,))
    e_.putalpha(border)
    res.alpha_composite(e_)
    res.alpha_composite(art)
    return res, pad


def toy_im(name, tall=None, wide=None, rot=0.0):
    """A capture from captures/set, trimmed, sized so it is `tall` or `wide` px as captured, then turned."""
    im = bi.load(os.path.join(v3.SET, name + ".png")) if isinstance(name, str) else name
    k = tall / im.height if tall else wide / im.width
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    if rot:
        im = im.rotate(rot, Image.BICUBIC, expand=True)
        im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox())
    return im


def put_toy(c, name, cx, cy, tall=None, wide=None, rot=0.0, out=OUT, sh=SH):
    st, pad = sticker(toy_im(name, tall, wide, rot), out, sh)
    art_w, art_h = st.width - sh - pad * 2, st.height - sh - pad * 2
    bi.paste(c, st, (int(cx - art_w / 2 - pad), int(cy - art_h / 2 - pad)))


def cap_im():
    cap, _ = v3.egg_parts()
    cap = cap.crop((0, 0, 405, 285))
    return cap.crop(cap.getbbox())


def hero_nocap(c, **kw):
    """K's hero without its flying cap, sparkles or light (the cap comes back as a sticker)."""
    real = v3.egg_parts

    def parts():
        cap, cup = real()
        return Image.new("RGBA", cap.size, (0, 0, 0, 0)), cup

    v3.egg_parts = parts
    try:
        v3.hero(c, extras=False, light=False, **kw)
    finally:
        v3.egg_parts = real


def hero_at(c, k, cx=512, dy=0, **kw):
    """K's hero scaled by k about the frame's centre column, its 1024-frame rows shifted so the deck's foot
    stays where K has it, then moved down dy."""
    hero_nocap(c, ox=cx - 512 * k, oy=1024 * (1 - k) + dy, k=k, **kw)


# ---------------------------------------------------------------- L1 "Toy crown"
def icon_l1():
    c = flat(SKY)
    halftone(c, (M + 20, M + 20), 520, SKY_DEEP, pitch=36, rmax=14)
    halftone(c, (-20, -20), 330, SKY_LIGHT, pitch=36, rmax=12)
    starburst(c, 512, 470, 452, 362, 16, rot=0, fill=LEMON, edge=WHITE, edge_w=10, shadow=SKY_DEEP, sh=12)
    disc(c, 512, 470, 282, SKY, ring=WHITE, ring_w=8)
    v3.glow(c, 512, 440, 500, 0.30)
    # the crown, left to right. The yellow ball and the yellow cap sit out on the sky, not on the lemon.
    put_toy(c, "P-toy-ball", 122, 372, tall=178)
    put_toy(c, "P-toy-carrot", 276, 172, tall=212, rot=10)
    put_toy(c, "P-toy-top", 512, 112, tall=204, rot=-8)
    put_toy(c, "P-toy-bone", 748, 172, wide=214, rot=-20)
    put_toy(c, cap_im(), 900, 372, wide=186, rot=-34)
    hero_at(c, 0.92, dy=-8)
    return c


# ---------------------------------------------------------------- L2 "Toy burst"
def icon_l2():
    c = flat(SKY)

    def block(d, s):
        d.polygon([(M * s, 240 * s), (M * s, M * s), (0, M * s), (0, 800 * s)], fill=GUM + (255,))
    shape(c, block)
    m = Image.new("L", (M * SS, M * SS), 0)
    ImageDraw.Draw(m).polygon([(M * SS, 240 * SS), (M * SS, M * SS), (0, M * SS), (0, 800 * SS)], fill=255)
    m = m.resize((M, M), Image.LANCZOS)
    halftone(c, (M + 10, M + 10), 620, GUM_DEEP, pitch=36, rmax=14, mask=m)
    halftone(c, (-10, -10), 420, SKY_LIGHT, pitch=36, rmax=13, mask=Image.eval(m, lambda v: 255 - v))
    starburst(c, 512, 470, 500, 400, 16, rot=6, fill=LEMON, edge=WHITE, edge_w=10, shadow=None)
    disc(c, 512, 470, 318, SKY, ring=WHITE, ring_w=8)
    v3.glow(c, 512, 430, 540, 0.30)
    # behind the hero: four bleeding off the edges, two inside; the toy deck in front
    put_toy(c, "P-toy-ball", 72, 96, tall=250)                    # off the top-left corner
    put_toy(c, "P-toy-bone", 968, 96, wide=270, rot=-28)          # off the top-right corner
    put_toy(c, "P-toy-sparkler", 64, 440, tall=330, rot=-16)      # off the left edge
    put_toy(c, "P-toy-top", 300, 108, tall=190, rot=12)
    put_toy(c, cap_im(), 716, 112, wide=200, rot=-24)
    put_toy(c, "P-toy-carrot", 950, 400, tall=236, rot=-50)       # off the right edge
    hero_at(c, 1.04, dy=84)
    put_toy(c, "P-toy-deck", 896, 668, wide=216, rot=-14)         # on the deck's top corner, clear of the A button
    return c


# ---------------------------------------------------------------- L3 "Sticker shelf"
def icon_l3():
    c = flat(SKY)
    halftone(c, (M + 20, M + 20), 560, SKY_DEEP, pitch=36, rmax=14)
    starburst(c, 512, 700, 400, 336, 16, rot=0, fill=SKY_LIGHT, edge=None, shadow=None)
    v3.glow(c, 512, 660, 520, 0.34)
    band = 300
    n = 8
    r = M / n / 2

    def shelf(d, s, dx=0, dy=0, col=LEMON):
        d.rectangle((0, 0, M * s, (band + dy) * s), fill=col + (255,))
        for i in range(n + 1):
            x = i * 2 * r + r + dx - r
            d.ellipse(((x - r) * s, (band + dy - r * 0.9) * s, (x + r) * s, (band + dy + r * 0.9) * s), fill=col + (255,))

    shape(c, lambda d, s: shelf(d, s, 0, 12, INK))
    shape(c, lambda d, s: shelf(d, s, 0, 0, WHITE))
    lay = Image.new("RGBA", (M, M), (0, 0, 0, 0))
    shape(lay, lambda d, s: shelf(d, s, 0, -10, LEMON))
    m = lay.getchannel("A")
    c.alpha_composite(lay)
    halftone(c, (-10, -10), 760, LEMON_DEEP, pitch=36, rmax=13, mask=m)
    for name, x, y, kw in (("P-toy-carrot", 104, 146, dict(tall=196, rot=12)),
                           ("P-toy-ball", 308, 150, dict(tall=170)),
                           ("P-toy-top", 512, 140, dict(tall=220, rot=-10)),
                           ("P-toy-bone", 716, 150, dict(wide=196, rot=12)),
                           ("P-toy-deck", 922, 146, dict(wide=186, rot=-12))):
        put_toy(c, name, x, y, **kw)
    hero_at(c, 0.84, dy=4)
    return c


# ---------------------------------------------------------------- sheets
def small_sheet(icons):
    """The 150 and 50 px tiles, enlarged 3x with hard pixels, so the face can be judged."""
    keys = list(icons)
    pad = 30
    out = Image.new("RGB", (pad + len(keys) * (450 + pad), pad * 3 + 450 + 150), (22, 25, 32))
    for i, key in enumerate(keys):
        x = pad + i * (450 + pad)
        for size, y in ((150, pad), (50, pad * 2 + 450)):
            im = bi.rounded(icons[key].resize((size, size), Image.LANCZOS).convert("RGBA"), max(3, round(size * 0.11)))
            im = im.resize((size * 3, size * 3), Image.NEAREST)
            out.paste(im, (x, y), im)
    return out


if __name__ == "__main__":
    icons = {"K  live draft": Image.open(os.path.join(V3, "icon-K.png")).convert("RGB")}
    for key, label, fn in (("L1", "L1  toy crown (pick)", icon_l1), ("L2", "L2  toy burst", icon_l2),
                           ("L3", "L3  sticker shelf", icon_l3)):
        if sys.argv[1:] and key not in sys.argv[1:]:
            continue
        big = fn().convert("RGB")
        big.save(os.path.join(HERE, f"icon-{key}-1024.png"))
        icons[label] = big.resize((512, 512), Image.LANCZOS)
        icons[label].save(os.path.join(HERE, f"icon-{key}.png"))
        print("wrote", key)
    if len(icons) == 4:
        v3.icon_sheet(icons).save(os.path.join(HERE, "icons-KL.png"))
        small_sheet(icons).save(os.path.join(HERE, "icons-KL-small.png"))
        print("wrote icons-KL.png, icons-KL-small.png")
