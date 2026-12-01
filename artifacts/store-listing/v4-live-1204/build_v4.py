"""Store art drafts for live v1204 (Fable, 2026-11-30). Drafts only; nothing is uploaded.

Rule for this set (coordinator, 2026-11-30): the handheld leads. The Pocket Deck is big and in front in every ad
and in thumbnail 1, and every ad headline names it.

Sources, all our own:
  the live icon's hero (Bear in the Pom Beanie hatching on the Pocket Deck), from
    ../../qa-2026-11-30-beta64/icon/build_icon_m.py  (Studio cut-outs; the deck's screen is drawn, as on the icon)
  Spencer's phone captures of the build that is now live (2622 x 1206), cropped, never repainted:
    beta60/shot-02  Garden Dash line-up, countdown at 1
    beta62/shot-03  the Pom Beanie reveal card
    beta62/shot-06  Hatch eggs: the Outfit Egg with today's picks and odds
    beta62/shot-12  a Rare reveal card (Dragonfruit colour, 6%)
  code-drawn type, chips, checker, burst and card frames.
No AI imagery, no outside assets.

Run: python build_v4.py
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ART, "qa-2026-11-30-beta64", "icon"))
import build_icon_m as M  # noqa: E402

L, bi, bs = M.L, M.bi, M.v3.bs
W, H = 1920, 1080
INK = M.INK
WHITE = (255, 255, 255)
ROYAL, AZURE = M.ROYAL, bi.rgb("#3C86FF")
ORANGE, LEMON = M.ORANGE, M.LEMON
CREAM = bi.rgb("#FFF3D6")
GREEN = bi.rgb("#3DDC5B")

SHOT = {
    "dash": ("qa-2026-11-30-beta60/shot-02.png", (970, 310, 2619, 1190)),
    "beanie": ("qa-2026-11-30-beta62/shot-03.png", (262, 240, 2360, 1080)),
    "eggs": ("qa-2026-11-30-beta62/shot-06.png", (210, 202, 2412, 1206)),
    "rare": ("qa-2026-11-30-beta62/shot-12.png", (262, 240, 2360, 1080)),
}


def font(size, weight="Black"):
    return bs.font(size, weight)


# ---------------------------------------------------------------- kit
def backdrop(burst=None, cell=150, rot=12):
    """The menus' blue checker, edge to edge, with a vignette; optional orange burst and lemon disc."""
    big = Image.new("RGB", (W * 2, H * 3), ROYAL)
    d = ImageDraw.Draw(big)
    for j in range(H * 3 // cell + 1):
        for i in range(W * 2 // cell + 1):
            if (i + j) % 2:
                d.rectangle((i * cell, j * cell, (i + 1) * cell - 1, (j + 1) * cell - 1), fill=AZURE)
    big = big.rotate(rot, Image.BICUBIC)
    c = big.crop((W // 2, H, W // 2 + W, H * 2)).convert("RGBA")
    v = Image.new("L", (W, H), 0)
    ImageDraw.Draw(v).ellipse((-W * 0.2, -H * 0.3, W * 1.2, H * 1.3), fill=255)
    v = v.filter(ImageFilter.GaussianBlur(160))
    dark = Image.new("RGBA", (W, H), (4, 10, 90, 255))
    dark.putalpha(v.point(lambda p: int((255 - p) * 0.45)))
    c.alpha_composite(dark)
    if burst:
        cx, cy, r = burst
        L.starburst(c, cx, cy, r, int(r * 0.83), 16, rot=6, fill=ORANGE, edge=WHITE, edge_w=14, shadow=INK, sh=14)
        L.disc(c, cx, cy, int(r * 0.70), LEMON)
    return c


def hero(c, cx, parts=None, k=1.0, dy=40, deck_w=1180, deck_y=430, pal=1.0):
    """The icon's hero with the whole Pocket Deck in frame: the deck is the widest thing in the picture."""
    M.dressed_hero(c, parts or [M.BEANIE], k, cx=cx, dy=dy, pal=pal, deck_w=deck_w, deck_y=deck_y)


def headline(lines, size, fill=WHITE, tilt=-3, lead=0.92, stroke=None, align="left"):
    """Chunky sticker type: fill, a fat ink outline and a hard ink drop."""
    f = font(size)
    stroke = stroke or max(8, size // 9)
    widths = [f.getbbox(t)[2] for t in lines]
    lh = int(size * lead)
    w, h = max(widths) + stroke * 4 + 30, lh * len(lines) + stroke * 4 + int(size * 0.4)
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for dx, dy, col in ((10, 12, INK), (0, 0, None)):
        for i, t in enumerate(lines):
            x = stroke * 2 + (0 if align == "left" else (max(widths) - widths[i]) // 2)
            col_i = col or (fill[i] if isinstance(fill, list) else fill)
            d.text((x + dx, stroke * 2 + i * lh + dy), t, font=f, fill=col_i + (255,), stroke_width=stroke,
                   stroke_fill=INK + (255,))
    im = im.rotate(-tilt, Image.BICUBIC, expand=True)
    return im.crop(im.getbbox())


def pill(text, size=44, fill=CREAM, ink=INK, pad=30):
    f = font(size, "ExtraBold")
    tw = f.getbbox(text)[2]
    h = int(size * 1.7)
    w = tw + pad * 2
    s = 3
    big = Image.new("RGBA", ((w + 12) * s, (h + 14) * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    d.rounded_rectangle((6 * s, 8 * s, (w + 10) * s, (h + 12) * s), h * s // 2, fill=INK + (255,))
    d.rounded_rectangle((0, 0, (w + 4) * s, (h + 4) * s), h * s // 2, fill=INK + (255,))
    d.rounded_rectangle((5 * s, 5 * s, (w - 1) * s, (h - 1) * s), h * s // 2, fill=fill + (255,))
    im = big.resize((w + 12, h + 14), Image.LANCZOS)
    ImageDraw.Draw(im).text((pad + 2, h / 2 + 2), text, font=f, fill=ink + (255,), anchor="lm")
    return im


def shot(key):
    path, box = SHOT[key]
    return Image.open(os.path.join(ART, path)).convert("RGB").crop(box)


def card(im, width, tilt=0.0, radius=34, border=14, edge=WHITE):
    """A real capture as a sticker card: rounded, white border, ink line, hard ink shadow."""
    im = im.resize((width, round(im.height * width / im.width)), Image.LANCZOS).convert("RGBA")
    m = Image.new("L", im.size, 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, im.width - 1, im.height - 1), radius, fill=255)
    im.putalpha(m)
    b, k = border, 6
    w, h = im.width + (b + k) * 2 + 16, im.height + (b + k) * 2 + 18
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(out)
    d.rounded_rectangle((14, 16, w - 1, h - 1), radius + b + k, fill=INK + (255,))
    d.rounded_rectangle((0, 0, w - 17, h - 19), radius + b + k, fill=INK + (255,))
    d.rounded_rectangle((k, k, w - 17 - k, h - 19 - k), radius + b, fill=edge + (255,))
    out.alpha_composite(im, (b + k, b + k))
    if tilt:
        out = out.rotate(tilt, Image.BICUBIC, expand=True)
    return out


def put(c, im, x, y):
    bi.paste(c, im, (int(x), int(y)))


def toy(c, name, cx, cy, **kw):
    M.toy(c, name, cx, cy, **kw)


def burst_tag(text, size=64, r=120, fill=LEMON, ink=bi.rgb("#C4126F")):
    im = Image.new("RGBA", (r * 2 + 60, r * 2 + 60), (0, 0, 0, 0))
    L.starburst(im, r + 24, r + 24, r, int(r * 0.78), 12, rot=10, fill=fill, edge=WHITE, edge_w=8, shadow=INK, sh=10)
    ImageDraw.Draw(im).text((r + 24, r + 22), text, font=font(size), fill=ink + (255,), anchor="mm",
                            stroke_width=3, stroke_fill=WHITE + (255,))
    return im.rotate(10, Image.BICUBIC)


def corner_mark(c, pos="br"):
    """The game's name, small, for frames whose headline is not the name."""
    im = headline(["hatch a handheld pal"], 40, fill=LEMON, tilt=0, stroke=6)
    x = W - im.width - 28 if "r" in pos else 28
    y = H - im.height - 22 if "b" in pos else 22
    put(c, im, x, y)


# ---------------------------------------------------------------- frames
def frame_a(chips=True):
    """A / T1: hatch a pal on your handheld. The live icon, opened out to 16:9."""
    c = backdrop(burst=(1350, 470, 640))
    toy(c, "P-toy-top", 1010, 250, tall=210, rot=12)
    toy(c, "P-toy-bone", 1790, 180, wide=250, rot=-24)
    toy(c, "P-toy-ball", 1800, 520, tall=170)
    hero(c, 1350, deck_w=1100, deck_y=452)
    put(c, headline(["hatch a pal", "on your", "handheld"], 168, fill=[WHITE, WHITE, LEMON]), 36, 26)
    if chips:
        y = 596
        for t in ("merge balls on your Pocket Deck", "win Stars · hatch eggs", "dress up your pal"):
            p = pill(t, 46)
            put(c, p, 50, y)
            y += p.height + 12
    return c


def frame_b():
    """B: your handheld, your pal, your style. Deck in front, two real reveal cards behind it."""
    c = backdrop(burst=(960, 560, 600))
    put(c, card(shot("beanie"), 760, tilt=5), 14, 350)
    put(c, card(shot("rare"), 760, tilt=-5), 1130, 350)
    hero(c, 960, parts=[dict(name="specs", tint=M.CHERRY, clip=True), dict(name="partyhat", grow=1.35, nudge=(0, -8))],
         k=0.80, dy=70, deck_w=1300, deck_y=492)
    put(c, burst_tag("RARE!", 58, 112), 1650, 300)
    hl = headline(["your handheld.", "your pal. your style."], 124, fill=[LEMON, WHITE], tilt=-1.5, align="center")
    put(c, hl, (W - hl.width) // 2, 8)
    p = pill("hats · colours · shine · charms · deck plates, all from eggs", 36)
    put(c, p, 30, H - p.height - 16)
    return c


def frame_c():
    """C: race your handheld pal. Deck in front, the real Garden Dash line-up beside it."""
    c = backdrop(burst=(1330, 520, 600))
    put(c, card(shot("dash"), 1010, tilt=3), 18, 396)
    hero(c, 1370, k=0.92, dy=52, deck_w=1160, deck_y=452)
    put(c, headline(["race your", "handheld pal"], 160, fill=[WHITE, LEMON]), 36, 20)
    put(c, pill("Garden Dash · win Stars", 48, fill=GREEN), 60, 330)
    return c


def thumb(key, lines, chip, width=1500, tilt=-1.5, tag=None, chip_fill=CREAM, size=120):
    """Carousel frame from one real capture: the capture as a card, a headline and one chip."""
    c = backdrop()
    cd = card(shot(key), width, tilt=tilt)
    put(c, cd, (W - cd.width) // 2 + 150, H - cd.height - 30)
    put(c, headline(lines, size, fill=[WHITE, LEMON][:len(lines)] if len(lines) > 1 else WHITE), 36, 22)
    put(c, pill(chip, 44, fill=chip_fill), 56, 30 + int(size * 0.98) * len(lines) + 30)
    if tag:
        put(c, burst_tag(*tag), W - 300, 30)
    corner_mark(c, "bl")
    return c


FRAMES = (
    ("T1-hatch-a-pal-on-your-handheld", frame_a),
    ("T3-daily-eggs-DRAFT", lambda: thumb("eggs", ["new eggs", "every day"], "every egg shows its odds", 1380)),
    ("T4-rare-hatch-DRAFT", lambda: thumb("rare", ["hatch a rare"], "rare hatches light up the server", 1560,
                                          tag=("RARE!", 58, 112), size=140)),
    ("T6-garden-dash-DRAFT", lambda: thumb("dash", ["race in", "Garden Dash"], "win Stars", 1330, tilt=2,
                                           chip_fill=GREEN)),
    ("ad-A-hatch-handheld", lambda: frame_a(chips=False)),
    ("ad-B-your-style", frame_b),
    ("ad-C-race", frame_c),
)


def sheet(names, out, widths=(728, 480, 256, 150)):
    pad = 24
    rows = len(names)
    w = sum(widths) + pad * (len(widths) + 1)
    rh = round(widths[0] * 9 / 16) + pad
    im = Image.new("RGB", (w, rh * rows + pad), (24, 26, 32))
    for r, n in enumerate(names):
        src = Image.open(os.path.join(HERE, n + ".png")).convert("RGB")
        x = pad
        for wd in widths:
            im.paste(src.resize((wd, round(wd * 9 / 16)), Image.LANCZOS), (x, pad + r * rh))
            x += wd + pad
    im.save(os.path.join(HERE, out))


if __name__ == "__main__":
    only = sys.argv[1:]
    for name, fn in FRAMES:
        if only and not any(o in name for o in only):
            continue
        im = fn().convert("RGB")
        im.save(os.path.join(HERE, name + ".png"))
        im.resize((480, 270), Image.LANCZOS).save(os.path.join(HERE, name + "-480.png"))
        print("wrote", name)
    sheet([n for n, _ in FRAMES if n.startswith("ad-")], "ads-at-size.png")
    sheet([n for n, _ in FRAMES if n.startswith("T")], "thumbs-at-size.png", widths=(728, 480, 256))
