"""The seven store thumbnails, rebuilt in the v4 ad style (Fable, 2026-11-30). Drafts only; nothing is uploaded.

Spencer: "I like those old thumbnails, should we give the rest of them new varied color palettes like the ads?"
then "Rebuild all seven". Same layouts and headlines as ../v3-handheld (T1 to T7), current game content, and
the approved v4 look from ../v4-live-1204/ads_v4.py: a soft two-colour ground with rays and sparkles, white-edged
stickers, pastel two-tone pals, a real Pocket Deck with its own plate, ball theme and background per frame.

Sources, all our own:
  raw/                      new Studio captures (Play on the BETA place 107705084891479, nothing published)
  ../v4-live-1204/raw/      the nine v4 pals
  ../v2/layers/             Stars, toys and the open Toy Egg (Studio captures from November)
  the icon's hero and outfit layers (../../qa-2026-11-30-beta64/icon)
  code-drawn type, chips, bursts, hearts, notes and sticker edges.
No AI imagery, no outside assets. No prices anywhere: outfits, plates and colours come from eggs now.

Run: python build_v5.py [T2 T5 ...]
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
V4 = os.path.join(HERE, "..", "v4-live-1204")
sys.path.insert(0, V4)
import ads_v4 as A  # noqa: E402

B, L, M, bi, bs = A.B, A.L, A.M, A.bi, A.bs
v3 = M.v3
W, H = 1920, 1080
RAW = os.path.join(HERE, "raw")
INK, WHITE = B.INK, B.WHITE
stick, layer, outfit, sparkles = A.stick, A.layer, A.outfit, A.sparkles

# frame -> (top colour, bottom colour, chip fill). None repeats an ad (A coral/butter, S grape/pink, D mint/sky).
PAL = {
    "T1": ("#4A46E8", "#4CC9FF", "#D9F1FF"),  # indigo to sky, with the Cloud Glass plate
    "T2": ("#B4EE3A", "#10B3A4", "#E9FFC2"),  # lime to teal, with Lime Gel
    "T3": ("#FFAE84", "#B596FF", "#FFE9D6"),  # peach to lavender
    "T4": ("#FFD84A", "#FF9A62", "#FFF6C7"),  # butter to apricot
    "T5": ("#FF4F9A", "#FFA53D", "#FFE3C4"),  # hot pink to tangerine
    "T6": ("#FFE9B0", "#FF7C93", "#FFF3D6"),  # cream to rose
    "T7": ("#D63C9F", "#3ED6E0", "#D5FBFF"),  # berry to aqua, with Grape Soda, Tidepool and Prism Flare
}

DECKS = {
    "cloud": "deck-cloudglass-smileys-canopy.jpg",      # Cloud Glass, Smileys, Canopy: score 300, chain x4
    "lime": "deck-limegel-planets-moonpond-chain5.jpg", # Lime Gel, Planets, Moonpond: score 560, chain x5 (meter full)
    "grape": "deck-grapesoda-bubblegum-lantern.jpg",    # Grape Soda, Bubblegum, Lantern: score 930, chain x5
    "tide": "deck-tidepool-bubbles-creek.jpg",          # Tidepool, Bubbles, Creek: score 560
    "prism": "deck-prismflare-marbles-moonpond.jpg",    # Prism Flare, Marbles, Moonpond: score 300, chain x4
}

# The nine new pals (raw/pets-row*-black.jpg), name -> (row, column). What each wears is in the README.
PETS = {"bear_peach_mint": (0, 0), "bunny_candy_lemon": (0, 1), "bear_lemon_candy": (0, 2),
        "bunny_mint_peach": (1, 0), "bear_butter_sky": (1, 1), "bear_lavender_lemon": (1, 2),
        "bunny_cantaloupe_blue": (2, 0), "bear_candy_mint_wings": (2, 1), "bunny_lemon_lilac": (2, 2)}
COLS = ((170, 730), (740, 1200), (1270, 1770))
_rows = {}


def flood_alpha(rgb, thr=34):
    """Alpha for a capture over the black backdrop: everything the backdrop colour can reach from the frame's
    edge is out, so dark eyes inside a pal stay in."""
    a = np.asarray(rgb).astype(np.int32)
    bg = a[:40, :40].reshape(-1, 3).mean(0)
    far = (np.abs(a - bg).sum(-1) > thr).astype(np.uint8) * 255
    m = Image.fromarray(far, "L")
    m = ImageOpsExpand(m)
    ImageDraw.floodfill(m, (0, 0), 128, thresh=0)
    out = np.asarray(m)[1:-1, 1:-1]
    return Image.fromarray(np.where(out == 128, 0, 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(0.8))


def ImageOpsExpand(m):
    big = Image.new("L", (m.width + 2, m.height + 2), 0)
    big.paste(m, (1, 1))
    return big


def pet(name, tall):
    """One of the new pals, cut from its black-backdrop frame. v4 names fall through to the v4 cut-outs."""
    if name not in PETS:
        return A.pet(name, tall)
    row, col = PETS[name]
    if row not in _rows:
        src = Image.open(os.path.join(RAW, f"pets-row{row}-black.jpg")).convert("RGB")
        im = ImageEnhance.Brightness(src).enhance(1.04).convert("RGBA")
        im.putalpha(flood_alpha(src))
        _rows[row] = im
    x0, x1 = COLS[col]
    im = A.trim(_rows[row].crop((x0, 30, x1, 750)))
    k = tall / im.height
    return im.resize((round(im.width * k), tall), Image.LANCZOS)


def egg(i, tall):
    """One of the six eggs on sale, from the Hatch eggs panel's own 3D preview (alpha from a black / white pair).
    Order as the panel lists them: 0 Toy, 1 Outfit, 2 Customization, 3 Names, 4 Deck, 5 Snack."""
    # v2 pair (2026-12-02): the Outfit, Customization, Names and Deck Eggs have their own shells now. The capture
    # is 1649 x 734; each egg is about 187 x 248 px around these measured centres. The 30 November pair
    # (eggs-six-black.jpg / -white.jpg, 1920 wide, centres 319 / 957 / 1595 and 203 / 587) stays in raw/.
    b = np.asarray(Image.open(os.path.join(RAW, "eggs-six-v2-black.jpg")).convert("RGB")).astype(np.float32)
    w = np.asarray(Image.open(os.path.join(RAW, "eggs-six-v2-white.jpg")).convert("RGB")).astype(np.float32)
    cx, cy = (275, 824, 1374)[i % 3], (193, 560)[i // 3]
    box = (slice(cy - 140, cy + 140), slice(cx - 115, cx + 115))
    b, w = b[box], w[box]
    a = np.clip(1 - (w - b).mean(-1) / 255, 0, 1)
    a = np.clip((a - 0.08) / 0.84, 0, 1)
    col = b / np.maximum(a[..., None], 0.05)
    im = Image.fromarray(np.dstack([np.clip(col, 0, 255), a * 255]).astype(np.uint8), "RGBA")
    im = A.trim(im)
    k = tall / im.height
    return im.resize((round(im.width * k), tall), Image.LANCZOS)


EGG_NAMES = ("Toy Egg", "Outfit Egg", "Customization Egg", "Names Egg", "Deck Egg", "Snack Egg")


def deck(which, width, tilt=0.0):
    """A frozen frame of the Pocket Deck in a normal round, masked along the shell (radius 116 px in the 1920-wide
    capture, the same measure as ads_v4.real_deck, so no corner clips)."""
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


def ground(key, cx, cy, ray=0.14):
    top, bottom, _ = PAL[key]
    return A.glow_bg(top, bottom, cx, cy, ray=ray)


def headline(c, lines, width, x=30, y=10):
    """The v3 chunky lettering (the Aero wordmark), on a soft ink shadow so it holds on any ground."""
    cap = bs.caption(list(lines), width, [0.0] * len(lines))
    bi.soft_shadow(c, cap, (x, y), dx=0, dy=10, blur=14, alpha=0.42)
    bi.paste(c, cap, (x, y))
    return cap


def chip(c, text, x, y, key, size=44):
    p = B.pill(text, size, fill=bi.rgb(PAL[key][2]))
    B.put(c, p, x, y)
    return p


def chip_br(c, text, key, size=44, margin=72):
    p = B.pill(text, size, fill=bi.rgb(PAL[key][2]))
    B.put(c, p, W - margin - p.width, H - margin - p.height)
    return p


def label(c, text, cx, cy, key, size=36):
    p = B.pill(text, size, fill=WHITE, pad=24)
    B.put(c, p, cx - p.width / 2, cy - p.height / 2)


def mark(c, pos="tr"):
    """The small v3 name mark (not the ads' icon badge: see the README)."""
    m = v3.name_mark(360)
    x = W - m.width - 40
    y = 26 if pos == "tr" else H - m.height - 30
    bi.soft_shadow(c, m, (x, y), dx=0, dy=6, blur=10, alpha=0.4)
    bi.paste(c, m, (x, y))


def card(im, width, tilt=0.0, radius=40, border=16):
    return B.card(im, width, tilt=tilt, radius=radius, border=border)


def stars(c, spots):
    for nm, x, y, t, r in spots:
        stick(c, layer(nm, t, r), x, y, out=8, sh=8)


def step_chip(c, n, text, x, y, key, size=46):
    p = B.pill("     " + text, size, fill=bi.rgb(PAL[key][2]))
    d = ImageDraw.Draw(p)
    r = int(size * 0.62)
    cx, cy = 30 + r - 6, int(size * 1.7) / 2 + 2
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=bi.rgb("#FFC93C") + (255,), outline=INK + (255,), width=5)
    d.text((cx, cy), str(n), font=bs.font(int(size * 0.9), "Black"), fill=INK + (255,), anchor="mm")
    B.put(c, p, x, y)
    return p


# ---------------------------------------------------------------- T1: hatch a handheld pal
def t1():
    c = ground("T1", 1400, 520, ray=0.16)
    stick(c, deck("cloud", 1000, tilt=-3), 1350, 760, out=10, sh=14)
    for nm, x, y, t, r in (("toy_ball", 890, 270, 150, 0), ("toy_carrot", 1040, 100, 190, 24), ("toy_top", 800, 400, 170, -14),
                           ("toy_bone", 1820, 420, 110, -22), ("toy_sparkler", 1180, 150, 230, -28)):
        stick(c, layer(nm, t, r), x, y, out=9, sh=9)
    cap = L.cap_im()
    cap = cap.resize((220, round(cap.height * 220 / cap.width)), Image.LANCZOS).rotate(-28, Image.BICUBIC, expand=True)
    stick(c, cap, 1790, 130, out=10, sh=10)
    stars(c, (("star_a", 884, 560, 110, -12), ("star_c", 1840, 640, 100, 14), ("star_b", 1090, 420, 90, -8)))
    stick(c, A.hatch_hero(0.86), 1360, 500, out=14, sh=16)
    # what comes after the first hatch: three pals in their colours and outfits, and two more eggs
    stick(c, pet("bear_lavender_lemon", 380), 470, 800, out=10, sh=12)
    stick(c, pet("bear_butter_sky", 380), 730, 815, out=10, sh=12)
    stick(c, pet("bunny_candy_lemon", 470), 200, 800, out=12, sh=14)
    stick(c, egg(5, 190), 380, 960, out=9, sh=10)   # Snack Egg
    stick(c, egg(1, 190), 640, 965, out=9, sh=10)   # Outfit Egg
    sparkles(c, ((1130, 600, 22), (1700, 60, 20), (60, 560, 18), (860, 700, 18), (1880, 300, 20)))
    cap_im = headline(c, ("hatch a", "handheld pal"), 800)
    y = 10 + cap_im.height + 4
    for i, txt in enumerate(("play your handheld", "hatch your pal", "raise it in the garden")):
        p = step_chip(c, i + 1, txt, 72 + i * 30, y, "T1")
        y += p.height - 6
    return c


# ---------------------------------------------------------------- T2: merge big chains
def t2():
    c = ground("T2", 1100, 620)
    stick(c, pet("bear_peach_mint", 520), 1130, 250, out=12, sh=14)     # peeking over the deck, as v3's Bear did
    stick(c, deck("lime", 1300, tilt=-2), 1110, 680, out=12, sh=16)
    stick(c, pet("bunny_mint_peach", 560), 230, 770, out=12, sh=14)
    stars(c, (("star_a", 1450, 290, 120, -12), ("star_c", 1850, 470, 110, 14), ("star_b", 760, 300, 100, -8),
              ("star_d", 1850, 760, 100, 20)))
    b = B.burst_tag("×5!", 76, 118, fill=bi.rgb("#FFE14A"), ink=bi.rgb("#C4126F"))
    B.put(c, b, 1560, 130)
    sparkles(c, ((640, 420, 22), (1700, 150, 20), (1880, 600, 18), (420, 330, 18)))
    headline(c, ("merge", "big chains"), 700)
    chip_br(c, "merge balls · win Stars", "T2")
    mark(c)
    return c


# ---------------------------------------------------------------- T3: hatch surprise eggs
def t3():
    c = ground("T3", 900, 640, ray=0.16)
    for nm, x, y, t, r in (("toy_top", 600, 450, 180, -16), ("toy_carrot", 1010, 200, 200, 24), ("toy_ball", 560, 640, 150, 0),
                           ("toy_bone", 760, 330, 110, 14), ("toy_sparkler", 1250, 400, 240, -26), ("toy_deck", 1250, 600, 110, 10)):
        stick(c, layer(nm, t, r), x, y, out=9, sh=9)
    stick(c, outfit("beanie", 200, rot=-14), 1250, 140, out=9, sh=9)
    stick(c, outfit("partyhat", 140, rot=16), 1210, 800, out=9, sh=9)
    stick(c, outfit("specs", 220, rot=-8, tint="#E9574C"), 640, 860, out=7, sh=8)
    stars(c, (("star_a", 1090, 420, 110, -12), ("star_c", 760, 560, 100, 14)))
    stick(c, layer("egg_toy_open", 600), 920, 680, out=14, sh=14)
    stick(c, pet("bunny_candy_lemon", 600), 240, 760, out=12, sh=14)
    # the six eggs on sale today, two columns, each with its real name and no price
    for i in range(6):
        x = 1470 + (i % 2) * 262
        y = 250 + (i // 2) * 290
        stick(c, egg(i, 190), x, y, out=9, sh=10)
        label(c, EGG_NAMES[i], x, y + 128, "T3", size=24 if i == 2 else 30)
    sparkles(c, ((1080, 640, 24), (470, 420, 20), (1380, 120, 18), (1370, 940, 18)))
    cap = headline(c, ("hatch", "surprise eggs"), 800)
    chip(c, "six eggs · new picks every day", 72, 10 + cap.height + 6, "T3", size=40)
    mark(c)
    return c


# ---------------------------------------------------------------- T4: level up your pal
def t4():
    c = ground("T4", 1250, 600)
    src = Image.open(os.path.join(RAW, "stats-panel-bunny.jpg")).convert("RGB").crop((523, 174, 1398, 670))
    src = ImageEnhance.Sharpness(src.resize((src.width * 2, src.height * 2), Image.LANCZOS)).enhance(1.4)
    cd = card(src, 1030, tilt=-1.5)
    B.put(c, cd, 770, 310)
    stick(c, pet("bunny_candy_lemon", 620), 330, 730, out=12, sh=14)
    fe = Image.open(os.path.join(v3.SET, "P-feast.png")).convert("RGBA")
    fe = fe.resize((230, round(fe.height * 230 / fe.width)), Image.LANCZOS)
    stick(c, fe, 640, 890, out=10, sh=10)
    ids = [s[0] for s in bs.STATS]
    for i, sid in enumerate(ids):
        v3.stat_icon(c, sid, 800 + i * 124, 200 - (i % 2) * 50, 84)
    lv = B.burst_tag("+1", 66, 104, fill=bi.rgb("#B9EE5A"), ink=bi.rgb("#1E7828"))
    B.put(c, lv, 1560, 770)
    p = B.pill("LEVEL UP!", 44, fill=WHITE)
    B.put(c, p, 1560 - p.width + 40, 815)
    sparkles(c, ((700, 330, 22), (1860, 300, 20), (120, 420, 18), (560, 620, 18)))
    cap = headline(c, ("level up", "your pal"), 640)
    chip(c, "six stats · tricks · medals", 72, 10 + cap.height + 6, "T4", size=40)
    mark(c)
    return c


# ---------------------------------------------------------------- T5: dress up your pal
T5_ROW = (("bear_peach_mint", "Mint Pom Beanie", 500), ("bunny_mint_peach", "Cherry Round Specs", 540),
          ("bear_candy_mint_wings", "Angel Wings", 520), ("bear_butter_sky", "Tide Star Hoodie", 500),
          ("bunny_lemon_lilac", "Periwinkle Stripy Tee", 540))


def t5():
    c = ground("T5", 960, 640, ray=0.15)
    stick(c, outfit("beanie", 200, rot=-12), 960, 120, out=9, sh=9)
    stick(c, outfit("specs", 240, rot=8, tint="#FF86C8"), 1260, 110, out=7, sh=8)
    stick(c, outfit("partyhat", 150, rot=14), 1400, 290, out=9, sh=9)
    stick(c, outfit("sunhat", 190, rot=-8), 1110, 300, out=9, sh=9)
    stick(c, outfit("flowercrown", 230, rot=6), 1660, 310, out=8, sh=8)
    xs = (200, 580, 960, 1340, 1720)
    for (nm, _, tall), x in zip(T5_ROW, xs):
        stick(c, pet(nm, tall - 40), x, 990 - 60 - (tall - 40) / 2, out=11, sh=13)
    for (_, text, _), x in zip(T5_ROW, xs):
        label(c, text, x, 972, "T5", size=30)
    sparkles(c, ((880, 330, 22), (1700, 330, 20), (60, 400, 18), (1880, 560, 18)))
    cap = headline(c, ("dress up", "your pal"), 660)
    chip(c, "hats · tees · specs · wings · from the Outfit Egg", 72, 10 + cap.height + 2, "T5", size=34)
    mark(c)
    return c


# ---------------------------------------------------------------- T6: play with friends
def t6():
    c = ground("T6", 1000, 560, ray=0.16)
    plate = Image.open(os.path.join(RAW, "park-eye-level.jpg")).convert("RGB")
    plate = ImageEnhance.Color(plate).enhance(1.08)
    cd = card(plate, 1500, tilt=1.2, radius=44, border=18)
    B.put(c, cd, 270, 300)
    for nm, x, y, t, r in (("toy_ball", 1010, 560, 130, 0), ("toy_bone", 1340, 950, 100, -12), ("toy_deck", 500, 950, 100, 8)):
        stick(c, layer(nm, t, r), x, y, out=9, sh=9)
    stick(c, pet("bear_lemon_candy", 380), 1090, 800, out=10, sh=12)
    stick(c, pet("bunny_mint_peach", 400), 730, 760, out=10, sh=12)
    stick(c, pet("bunny_candy_lemon", 560), 250, 780, out=12, sh=14)
    stick(c, pet("bear_peach_mint", 520), 1620, 775, out=12, sh=14)
    v3.name_tag(c, "Sprinkle", 250, 468, 42)
    v3.name_tag(c, "Biscuit", 1620, 484, 42)
    for hx, hy, r, rot in ((500, 520, 30, -12), (1400, 470, 28, 12), (910, 640, 24, 8)):
        bs.heart(c, hx, hy, r, rot=rot)
    for nx, ny, r, rot in ((880, 470, 26, -10), (1190, 520, 24, 12)):
        bs.note(c, nx, ny, r, rot=rot)
    sparkles(c, ((120, 330, 20), (1860, 380, 20), (1500, 960, 18)))
    cap = headline(c, ("play with", "friends"), 700)
    chip(c, "park · toys · friends · name your pal", 760, 150, "T6", size=40)
    mark(c)
    return c


# ---------------------------------------------------------------- T7: customize your deck
def t7():
    c = ground("T7", 960, 620, ray=0.15)
    stick(c, deck("tide", 880, tilt=10), 500, 610, out=10, sh=14)
    stick(c, deck("prism", 880, tilt=-10), 1420, 610, out=10, sh=14)
    stick(c, pet("bear_lavender_lemon", 400), 1000, 300, out=12, sh=14)     # peeking over the middle deck
    stick(c, deck("grape", 1000), 960, 740, out=12, sh=16)
    label(c, "Tidepool", 250, 850, "T7", size=36)
    label(c, "Grape Soda", 960, 985, "T7", size=36)
    label(c, "Prism Flare", 1660, 850, "T7", size=36)
    stars(c, (("star_a", 1290, 130, 110, -12), ("star_c", 1840, 330, 100, 14)))
    sparkles(c, ((1150, 60, 22), (1180, 380, 20), (60, 480, 18), (1870, 470, 18)))
    cap = headline(c, ("customize", "your deck"), 760)
    chip(c, "25 plates · 14 ball themes · from the Deck Egg", 72, 10 + cap.height + 6, "T7", size=36)
    mark(c)
    return c


FRAMES = (("T1-hatch-a-handheld-pal", t1), ("T2-merge", t2), ("T3-hatch-eggs", t3), ("T4-level-up", t4),
          ("T5-dress-up", t5), ("T6-play", t6), ("T7-decks", t7))
ADS = ("ad-A-hatch-handheld", "ad-D-dress-up", "ad-S-stars-new-items")


def contact():
    """The three ads, then the seven, in carousel order at 480 x 270."""
    pad, cols = 16, 4
    names = [(n, V4) for n in ADS] + [(n, HERE) for n, _ in FRAMES]
    rows = (len(names) + cols - 1) // cols
    out = Image.new("RGB", (cols * (480 + pad) + pad, rows * (270 + 44) + pad), (24, 26, 32))
    d = ImageDraw.Draw(out)
    for i, (n, folder) in enumerate(names):
        x, y = pad + (i % cols) * (480 + pad), pad + (i // cols) * (270 + 44)
        d.text((x, y), f"{i + 1}  {n}", font=bs.font(22), fill=(255, 255, 255))
        out.paste(Image.open(os.path.join(folder, n + "-480.png")).convert("RGB"), (x, y + 30))
    out.save(os.path.join(HERE, "contact.png"))


if __name__ == "__main__":
    only = sys.argv[1:]
    for name, fn in FRAMES:
        if only and not any(name.startswith(o) for o in only):
            continue
        im = fn().convert("RGB")
        im.save(os.path.join(HERE, name + ".png"), optimize=True)
        im.resize((480, 270), Image.LANCZOS).save(os.path.join(HERE, name + "-480.png"))
        print("wrote", name, os.path.getsize(os.path.join(HERE, name + ".png")) // 1024, "KB")
    if all(os.path.exists(os.path.join(HERE, n + "-480.png")) for n, _ in FRAMES):
        contact()
