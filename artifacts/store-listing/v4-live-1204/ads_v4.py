"""The three ads for live v1204, round 2 (Fable, 2026-11-30). Drafts only; nothing is uploaded.

Spencer's rules for this round:
  - three ads: A hatch a pal on your handheld (with the merge game on the left), S use Stars to get new items,
    D dress up your handheld pal;
  - reuse the thumbnail assets (the v2 layers: stars, eggs, jars, toys; the icon's hero);
  - each ad works alone: the handheld and its merge game visible at a glance, one hook, the game's name readable
    at 480 x 270, the pal front and centre.

New captures (Studio Play on the BETA place 107705084891479, client only, nothing saved; in raw/):
  pets-row0/1-black|grey.jpg  six pets built with the real GardenPetVisual, each frame frozen and shot over a black
                              and a grey Neon backdrop (alpha from the pair, as ad-v1 and v2 did)
  deck-welcome-cracking.jpg   the live Pocket Deck in the Welcome round, frozen after the third drop:
                              balls merged, "It's cracking!", the egg two thirds cracked

Run: python ads_v4.py
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance

import build_v4 as B

HERE, ART, W, H = B.HERE, B.ART, B.W, B.H
L, M, bi, bs = B.L, B.M, B.bi, B.bs
INK, WHITE, LEMON = B.INK, B.WHITE, B.LEMON
RAW = os.path.join(HERE, "raw")
V2L = os.path.join(HERE, "..", "v2", "layers")
ICON = os.path.join(ART, "qa-2026-11-30-beta64", "icon", "icon-FINAL-1024.png")

# name -> (capture row, column range in the 1920 x 777 frame)
PETS = {"bunny_sky_pearl": (0, (200, 660)), "bear_dragonfruit_gloss": (0, (770, 1160)),
        "bear_white_beanie": (0, (1330, 1730)), "bear_grape_glitter": (1, (200, 600)),
        "bear_lime_frosted": (1, (770, 1160)), "bear_gold_metallic": (1, (1330, 1730))}
_cache = {}


def matte(row):
    """Alpha from the black / grey backdrop pair of one frozen frame."""
    if row in _cache:
        return _cache[row]
    b = np.asarray(Image.open(os.path.join(RAW, f"pets-row{row}-black.jpg")).convert("RGB")).astype(np.float32)
    g = np.asarray(Image.open(os.path.join(RAW, f"pets-row{row}-grey.jpg")).convert("RGB")).astype(np.float32)
    bg_b, bg_g = b[:60, :60].reshape(-1, 3).mean(0), g[:60, :60].reshape(-1, 3).mean(0)
    a = 1 - ((g - b) / (bg_g - bg_b)).mean(-1)
    a = np.clip((a - 0.06) / 0.88, 0, 1)
    col = (b - (1 - a[..., None]) * bg_b) / np.maximum(a[..., None], 0.05)
    col = col * np.array([1.07, 1.03, 0.95]) * 1.06  # the high sky's fill is cold; warm it a little
    out = np.dstack([np.clip(col, 0, 255), a * 255]).astype(np.uint8)
    _cache[row] = Image.fromarray(out, "RGBA")
    return _cache[row]


def pet(name, tall):
    row, (x0, x1) = PETS[name]
    im = matte(row).crop((x0, 60, x1, 760))
    im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
    if name == "bear_white_beanie":  # the white plush reads icy under the high sky; bring it back to warm white
        r, g, b, a = im.split()
        im = Image.merge("RGBA", (r.point(lambda v: min(255, int(v * 1.10))), g.point(lambda v: min(255, int(v * 1.04))),
                                  b.point(lambda v: int(v * 0.93)), a))
    k = tall / im.height
    return im.resize((round(im.width * k), tall), Image.LANCZOS)


def real_deck(width, tilt=0.0):
    im = Image.open(os.path.join(RAW, "deck-welcome-cracking.jpg")).convert("RGB").crop((288, 78, 1630, 762))
    im = ImageEnhance.Color(im).enhance(1.12).convert("RGBA")
    m = Image.new("L", (im.width * 2, im.height * 2), 0)
    ImageDraw.Draw(m).rounded_rectangle((8, 30, im.width * 2 - 9, im.height * 2 - 9), 330, fill=255)
    im.putalpha(m.resize(im.size, Image.LANCZOS))
    im = im.resize((width, round(im.height * width / im.width)), Image.LANCZOS)
    return im.rotate(tilt, Image.BICUBIC, expand=True) if tilt else im


def stick(c, im, cx, cy, out=12, sh=12):
    st, pad = L.sticker(im, out, sh)
    B.put(c, st, cx - im.width / 2 - pad, cy - im.height / 2 - pad)


def layer(name, tall, rot=0.0):
    im = Image.open(os.path.join(V2L, name + ".png")).convert("RGBA")
    k = tall / im.height
    im = im.resize((max(1, round(im.width * k)), tall), Image.LANCZOS)
    return im.rotate(rot, Image.BICUBIC, expand=True) if rot else im


def glow_bg(top, bottom, cx, cy, ray=0.13):
    """The v2 thumbnails' backdrop: a saturated two-colour fall with soft light and rays behind the subject."""
    yy = np.linspace(0, 1, H, dtype=np.float32)[:, None, None]
    a, b = np.array(bi.rgb(top), np.float32), np.array(bi.rgb(bottom), np.float32)
    c = Image.fromarray(np.ascontiguousarray(np.broadcast_to(a * (1 - yy) + b * yy, (H, W, 3))).astype(np.uint8))
    c = c.convert("RGBA")
    bs.glow(c, cx, cy, 900, 0.5)
    bs.rays(c, cx, cy, n=20, alpha=ray, length=2400)
    return c


def name_badge(c, x, y, icon=190):
    """The game's name, readable at 480 x 270: the live icon and the name beside it."""
    ic = Image.open(ICON).convert("RGBA").resize((icon, icon), Image.LANCZOS)
    m = Image.new("L", (icon, icon), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, icon - 1, icon - 1), icon // 5, fill=255)
    ic.putalpha(m)
    fr = Image.new("RGBA", (icon + 22, icon + 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(fr)
    d.rounded_rectangle((10, 12, icon + 21, icon + 23), icon // 5 + 6, fill=INK + (255,))
    d.rounded_rectangle((0, 0, icon + 11, icon + 11), icon // 5 + 6, fill=WHITE + (255,))
    fr.alpha_composite(ic, (6, 6))
    B.put(c, fr, x, y)
    B.put(c, B.headline(["Hatch a", "Handheld Pal"], 70, fill=[WHITE, LEMON], tilt=0, stroke=9, lead=0.98),
          x + icon + 22, y + 14)


def sparkles(c, spots):
    for x, y, r in spots:
        bs.sparkle(c, x, y, r)


def ad_a():
    """A: left, the real deck mid-merge with the egg cracking; right, the Bear hatching."""
    c = B.backdrop(burst=(1470, 560, 600))
    stick(c, real_deck(1130, tilt=3), 600, 690, out=10, sh=14)
    B.toy(c, "P-toy-bone", 1790, 150, wide=230, rot=-24)
    B.toy(c, "P-toy-top", 1130, 300, tall=190, rot=12)
    M.dressed_hero(c, [M.BEANIE], 1.06, cx=1480, dy=84, pal=1.0, deck=None)
    B.put(c, B.headline(["hatch a pal", "on your handheld"], 132, fill=[WHITE, LEMON]), 30, 14)
    B.put(c, B.pill("merge balls · crack the egg", 44), 60, 312)
    name_badge(c, 30, H - 236)
    return c


def ad_s():
    """S: the deck pays Stars, Stars hatch eggs, eggs spill outfits, colours and toys."""
    c = glow_bg("#6A3BE0", "#FF6FB1", 1420, 560)
    stick(c, real_deck(900, tilt=4), 480, 640, out=10, sh=14)
    for nm, x, y, t, r in (("star_a", 880, 330, 150, -12), ("star_c", 1040, 250, 120, 14), ("star_b", 1190, 300, 100, -8),
                           ("star_d", 700, 420, 110, 20), ("star_e", 380, 300, 170, 8)):
        stick(c, layer(nm, t, r), x, y, out=8, sh=8)
    for nm, x, y, t, r in (("toy_top", 1300, 420, 190, -18), ("jar_tide", 1820, 520, 170, 12), ("toy_ball", 1790, 290, 150, 0),
                           ("jar_citrus", 1340, 640, 150, -10), ("toy_carrot", 1640, 250, 190, 24),
                           ("jar_iris", 1850, 760, 150, 8), ("toy_bone", 1480, 330, 110, -20),
                           ("jar_charm", 1280, 850, 150, -8)):
        stick(c, layer(nm, t, r), x, y, out=9, sh=9)
    stick(c, layer("egg_look_open", 520), 1580, 640, out=12, sh=12)
    stick(c, pet("bear_dragonfruit_gloss", 560), 1050, 770, out=12, sh=14)
    sparkles(c, ((1250, 520, 26), (1750, 420, 22), (1480, 180, 20), (240, 420, 18)))
    B.put(c, B.headline(["use Stars to", "get new items!"], 138, fill=[LEMON, WHITE]), 30, 10)
    B.put(c, B.pill("win Stars on your handheld", 44), 1290, 984)
    name_badge(c, 30, H - 236)
    return c


def ad_d():
    """D: six pals in their colours, finishes and outfits in front of the deck."""
    c = glow_bg("#19C6E8", "#2E62F0", 1160, 640)
    stick(c, real_deck(900, tilt=3), 480, 560, out=10, sh=14)
    for nm, x, y, t, r in (("jar_tide", 1300, 150, 130, -10), ("jar_citrus", 1470, 110, 130, 8),
                           ("jar_iris", 1640, 150, 130, -6), ("jar_jelly", 1810, 110, 140, 10)):
        stick(c, layer(nm, t, r), x, y, out=8, sh=8)
    for nm, x, y, t in (("bear_lime_frosted", 700, 690, 400), ("bunny_sky_pearl", 1120, 560, 520),
                        ("bear_grape_glitter", 1570, 590, 440), ("bear_gold_metallic", 1790, 760, 420)):
        stick(c, pet(nm, t), x, y, out=10, sh=12)
    stick(c, pet("bear_dragonfruit_gloss", 480), 900, 830, out=12, sh=14)
    stick(c, pet("bear_white_beanie", 540), 1360, 810, out=12, sh=14)
    sparkles(c, ((1060, 330, 22), (1680, 420, 20), (1880, 520, 18), (640, 300, 18)))
    B.put(c, B.headline(["dress up your", "handheld pal"], 138, fill=[WHITE, LEMON]), 30, 10)
    B.put(c, B.pill("colours · finishes · hats · charms", 42), 1210, 990)
    name_badge(c, 30, H - 236)
    return c


ADS = (("ad-A-hatch-handheld", ad_a), ("ad-S-stars-new-items", ad_s), ("ad-D-dress-up", ad_d))

if __name__ == "__main__":
    for name, fn in ADS:
        im = fn().convert("RGB")
        im.save(os.path.join(HERE, name + ".png"))
        im.resize((480, 270), Image.LANCZOS).save(os.path.join(HERE, name + "-480.png"))
        print("wrote", name)
    B.sheet([n for n, _ in ADS], "ads-at-size.png")
