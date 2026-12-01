"""The three ads for live v1204, round 4 (Fable, 2026-11-30). Drafts only; nothing is uploaded.

Spencer's rules:
  - three ads: A hatch a pal on your handheld, S use Stars to get new items, D dress up your handheld pal;
  - each ad works alone: the handheld and its merge game visible at a glance, one hook, the game's name readable
    at 480 x 270, the pal front and centre;
  - the deck shows a normal merge round (score, chain, goals, balls left), never the Welcome round;
  - each ad has its own Pocket Deck skin, deck background and colour theme;
  - pastel pals with a second, complementary colour so the two-tone shows; outfit pieces float as stickers;
  - all three share one look (soft two-colour ground, rays, sparkles, floating stickers), each in its own colours;
    the chip floats bottom right with a clear margin;
  - reuse the thumbnail assets (the v2 layers: stars, eggs, jars, toys; the icon's hero and outfit layers).

Captures (Studio Play on the BETA place 107705084891479, nothing published; in raw/):
  deck-honey-smileys-canopy.jpg    Honey plate, Smileys balls, Canopy background: score 400, goals 1/2, 8 balls left
  deck-sorbet-marbles-lantern.jpg  Sorbet Sky plate, Marbles balls, Lantern background: score 120, 13 balls left
  deck-aqua-smileys-creek.jpg      Aqua Pop plate, Smileys balls, Creek background: score 260, chain x3, 10 left
  pets-row0/1/2-black|grey.jpg     nine pets built with the real GardenPetVisual, each frame frozen and shot over a
                                   black and a grey Neon backdrop (alpha from the pair, as ad-v1 and v2 did)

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
OUTFIT = os.path.join(ART, "qa-2026-11-30-beta64", "icon", "outfit-layers")
ICON = os.path.join(ART, "qa-2026-11-30-beta64", "icon", "icon-FINAL-1024.png")

COLS = ((200, 660), (770, 1160), (1330, 1730))  # the three pets of a frame, left to right
# name -> (capture row, column). What each wears is in the README.
PETS = {"bunny_sky_lemon_pearl": (0, 0), "bear_lilac_mint_gloss": (0, 1), "bear_white_beanie": (0, 2),
        "bear_peach_blue_metallic": (1, 0), "bear_mint_peach_glitter": (1, 1), "bear_candy_moon_frosted": (1, 2),
        "bunny_cream_pink_velvet": (2, 0), "bear_butter_candy_frosted": (2, 1), "bear_bubblegum_lemon_satin": (2, 2)}
DECKS = {"honey": "deck-honey-smileys-canopy.jpg", "sorbet": "deck-sorbet-marbles-lantern.jpg",
         "aqua": "deck-aqua-smileys-creek.jpg"}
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
    col = col * np.array([1.06, 1.02, 0.96]) * 1.05  # the high sky's fill is cold; warm it a little
    out = np.dstack([np.clip(col, 0, 255), a * 255]).astype(np.uint8)
    _cache[row] = Image.fromarray(out, "RGBA")
    return _cache[row]


def trim(im):
    return im.crop(im.getchannel("A").point(lambda v: 255 if v > 110 else 0).getbbox())


def pet(name, tall):
    row, col = PETS[name]
    x0, x1 = COLS[col]
    im = trim(matte(row).crop((x0, 60, x1, 760)))
    if name == "bear_white_beanie":  # the white plush reads icy under the high sky; bring it back to warm white
        r, g, b, a = im.split()
        im = Image.merge("RGBA", (r.point(lambda v: min(255, int(v * 1.09))), g.point(lambda v: min(255, int(v * 1.04))),
                                  b.point(lambda v: int(v * 0.94)), a))
    k = tall / im.height
    return im.resize((round(im.width * k), tall), Image.LANCZOS)


def star_charm(tall):
    """The Star charm, cut from the glitter Bear's own frame (it floats over his head)."""
    im = trim(matte(1).crop((920, 96, 1020, 190)))
    k = tall / im.height
    return im.resize((round(im.width * k), tall), Image.LANCZOS)


def real_deck(which, width, tilt=0.0):
    """A frozen frame of the live Pocket Deck in a normal round. The mask follows the shell: corner radius 116 px
    in the 1920-wide capture (measured against the Honey plate's rim), plus the two shoulder buttons on top."""
    src = Image.open(os.path.join(RAW, DECKS[which])).convert("RGB")
    x0, y0, x1, y1 = 286, 74, 1634, 764
    im = ImageEnhance.Color(src.crop((x0, y0, x1, y1))).enhance(1.08).convert("RGBA")
    s = 3
    m = Image.new("L", (im.width * s, im.height * s), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle(((290 - x0) * s, (90 - y0) * s, (1629 - x0) * s, (759 - y0) * s), 116 * s, fill=255)
    for tx0, tx1 in ((432, 616), (1302, 1486)):
        d.rounded_rectangle(((tx0 - x0) * s, (79 - y0) * s, (tx1 - x0) * s, (100 - y0) * s), 8 * s, fill=255)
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


def outfit(name, wide, rot=0.0, tint=None):
    """A wardrobe piece on its own: the icon's Blender render of the game's mesh (render_outfit_layers.py)."""
    im = Image.open(os.path.join(OUTFIT, f"layer-{name}.png")).convert("RGBA")
    im = im.crop(im.getbbox())
    if tint:
        a = np.asarray(im).astype(np.float32)
        lum = a[..., :3].mean(-1, keepdims=True) / max(1.0, a[..., :3][a[..., 3] > 128].mean())
        a[..., :3] = np.clip(np.array(bi.rgb(tint), np.float32) * np.clip(lum, 0.55, 1.5), 0, 255)
        im = Image.fromarray(a.astype(np.uint8))
    k = wide / im.width
    im = im.resize((wide, max(1, round(im.height * k))), Image.LANCZOS)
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


def chip_br(c, text, fill, size=44, margin=72):
    """The capsule chip, floating clear of the bottom-right corner."""
    p = B.pill(text, size, fill=fill)
    B.put(c, p, W - margin - p.width, H - margin - p.height)


def hatch_hero(k, parts=None):
    """The icon's Bear bursting out of his egg, on his own (no deck), as one cut-out."""
    lay = Image.new("RGBA", (1400, 1300), (0, 0, 0, 0))
    M.dressed_hero(lay, parts or [M.BEANIE], k, cx=700, dy=120, pal=1.0, deck=None)
    return lay.crop(lay.getbbox())


# ---------------------------------------------------------------- A: sunny. Honey plate, coral to butter
def ad_a():
    c = glow_bg("#FF7F6E", "#FFD35E", 1470, 560, ray=0.16)
    stick(c, real_deck("honey", 1080, tilt=3), 580, 640, out=10, sh=14)
    for nm, x, y, t, r in (("star_a", 1090, 250, 150, -12), ("star_c", 1840, 560, 120, 14), ("star_b", 1180, 900, 100, -8),
                           ("toy_ball", 1810, 800, 150, 0), ("toy_top", 1120, 480, 170, 14), ("toy_bone", 1800, 330, 110, -22)):
        stick(c, layer(nm, t, r), x, y, out=9, sh=9)
    cap = L.cap_im()
    cap = cap.resize((230, round(cap.height * 230 / cap.width)), Image.LANCZOS).rotate(-28, Image.BICUBIC, expand=True)
    stick(c, cap, 1800, 130, out=10, sh=10)
    hero = hatch_hero(0.98)
    stick(c, hero, 1470, 520, out=14, sh=16)
    sparkles(c, ((1240, 150, 26), (1900, 450, 22), (1250, 720, 20), (300, 330, 18), (1660, 60, 18)))
    B.put(c, B.headline(["hatch a pal", "on your handheld"], 132, fill=[WHITE, LEMON]), 30, 14)
    chip_br(c, "merge balls · earn Stars · dress your pal", bi.rgb("#FFF0C2"))
    name_badge(c, 30, H - 236)
    return c


# ---------------------------------------------------------------- S: candy. Sorbet Sky plate, grape to pink
def ad_s():
    c = glow_bg("#6A3BE0", "#FF6FB1", 1420, 560)
    stick(c, real_deck("sorbet", 920, tilt=4), 490, 640, out=10, sh=14)
    for nm, x, y, t, r in (("star_a", 900, 330, 150, -12), ("star_c", 1060, 250, 120, 14), ("star_b", 1200, 300, 100, -8),
                           ("star_d", 720, 400, 110, 20), ("star_e", 380, 290, 170, 8)):
        stick(c, layer(nm, t, r), x, y, out=8, sh=8)
    for nm, x, y, t, r in (("toy_top", 1310, 430, 180, -18), ("jar_tide", 1830, 560, 160, 12), ("toy_ball", 1800, 300, 140, 0),
                           ("jar_citrus", 1350, 650, 140, -10), ("toy_carrot", 1650, 250, 180, 24)):
        stick(c, layer(nm, t, r), x, y, out=9, sh=9)
    stick(c, outfit("beanie", 220, rot=-14), 1490, 300, out=9, sh=9)
    stick(c, outfit("partyhat", 150, rot=16), 1300, 860, out=9, sh=9)
    stick(c, outfit("specs", 230, rot=-8, tint="#E9574C"), 1800, 810, out=7, sh=8)
    stick(c, star_charm(110), 1890, 420, out=8, sh=8)
    stick(c, layer("egg_look_open", 520), 1590, 640, out=12, sh=12)
    stick(c, pet("bear_lilac_mint_gloss", 570), 1060, 770, out=12, sh=14)
    sparkles(c, ((1250, 540, 26), (1740, 440, 22), (1420, 170, 20), (240, 420, 18)))
    B.put(c, B.headline(["use Stars to", "get new items!"], 138, fill=[LEMON, WHITE]), 30, 10)
    chip_br(c, "win Stars on your handheld", bi.rgb("#FFD3EA"))
    name_badge(c, 30, H - 236)
    return c


# ---------------------------------------------------------------- D: fresh. Aqua Pop plate, mint to sky
def ad_d():
    c = glow_bg("#3DE3C2", "#2590EE", 1180, 640)
    stick(c, real_deck("aqua", 900, tilt=3), 480, 560, out=10, sh=14)
    for nm, x, y, t, r in (("jar_tide", 1250, 300, 110, -10), ("jar_citrus", 1470, 310, 110, 8), ("jar_iris", 1880, 330, 110, -6)):
        stick(c, layer(nm, t, r), x, y, out=8, sh=8)
    stick(c, outfit("beanie", 210, rot=-12), 1330, 130, out=9, sh=9)
    stick(c, outfit("specs", 250, rot=8, tint="#FF86C8"), 1590, 170, out=7, sh=8)
    stick(c, outfit("partyhat", 150, rot=14), 1810, 130, out=9, sh=9)
    stick(c, outfit("sunhat", 190, rot=-8), 1680, 330, out=9, sh=9)
    stick(c, star_charm(110), 1120, 190, out=8, sh=8)
    for nm, x, y, t in (("bear_butter_candy_frosted", 700, 700, 400), ("bunny_sky_lemon_pearl", 1090, 580, 500),
                        ("bear_mint_peach_glitter", 1540, 620, 450), ("bear_bubblegum_lemon_satin", 1790, 770, 420)):
        stick(c, pet(nm, t), x, y, out=10, sh=12)
    stick(c, pet("bear_lilac_mint_gloss", 480), 900, 830, out=12, sh=14)
    stick(c, pet("bear_white_beanie", 540), 1340, 810, out=12, sh=14)
    sparkles(c, ((1040, 380, 22), (1700, 480, 20), (1890, 560, 18), (640, 300, 18)))
    B.put(c, B.headline(["dress up your", "handheld pal"], 138, fill=[WHITE, LEMON]), 30, 10)
    chip_br(c, "colours · finishes · hats · charms", bi.rgb("#CFFFE9"))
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
