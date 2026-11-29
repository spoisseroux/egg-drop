"""Paint palette checks and swatch board (beta 54, note 7). Source of truth for PALETTE.md's table.

Checks (printed):
  * nearest neighbour of every colour, in its family and in the whole palette (CIEDE2000)
  * WCAG contrast of each body colour against the Bear and Bunny face ink
  * CIEDE2000 from each body colour to the Bear and Bunny blush
Writes palette-board.png next to this file (PIL only; no generated art).
Usage: python artifacts/qa-2026-11-29-beta54/palette_board.py [--table]
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

FAMILY_MIN = 10.0   # CIEDE2000 between two colours of one family
GLOBAL_MIN = 5.0    # CIEDE2000 between any two colours
FACE_MIN = 2.0      # WCAG contrast, body against face ink: below this the face needs a tweak
FACE_WATCH = 3.0    # below this, check the render (today's Rose and Iris sit here)
BLUSH_MIN = 8.0     # CIEDE2000, body against blush

FACE = {"Bear": "#443641", "Bunny": "#404149"}
BLUSH = {"Bear": "#D9A6A2", "Bunny": "#D6AFB0"}

# id, name, hex, family, shade, tier, kept (today's HueCatalog key, or "")
COLOURS = [
    ("watermelon", "Watermelon", "#FF8A8F", "Reds", "light", "common", ""),
    ("strawberry", "Strawberry", "#F2545E", "Reds", "medium", "common", ""),
    ("cherry_pop", "Cherry Pop", "#E01224", "Reds", "vivid", "rare", ""),
    ("ruby_jam", "Ruby Jam", "#A3162E", "Reds", "deep", "rare", ""),

    ("cotton_candy", "Cotton Candy", "#FFBDDA", "Pinks", "light", "common", ""),
    ("bubblegum", "Bubblegum", "#FF86BC", "Pinks", "soft", "common", ""),
    ("rose", "Rose", "#FF327A", "Pinks", "vivid", "common", "pot rose"),
    ("dragonfruit", "Dragonfruit", "#E333BE", "Pinks", "vivid", "rare", ""),
    ("raspberry", "Raspberry", "#AD1F60", "Pinks", "deep", "rare", ""),
    ("pixie_pink", "Pixie Pink", "#FF6BF2", "Pinks", "special", "sparkle", ""),

    ("peach_fuzz", "Peach Fuzz", "#FFBE94", "Oranges", "light", "common", ""),
    ("cantaloupe", "Cantaloupe", "#FF9238", "Oranges", "soft", "common", ""),
    ("tangerine", "Tangerine", "#FF733A", "Oranges", "vivid", "common", ""),
    ("pumpkin", "Pumpkin", "#D9520A", "Oranges", "deep", "rare", ""),

    ("buttercup", "Buttercup", "#FFE88A", "Yellows", "light", "common", ""),
    ("citrus", "Citrus", "#FFCC00", "Yellows", "vivid", "common", "pot citrus"),
    ("honey", "Honey", "#F2A40F", "Yellows", "deep", "common", ""),
    ("lemon_zap", "Lemon Zap", "#FFF21F", "Yellows", "vivid", "epic", ""),
    ("treasure_gold", "Treasure Gold", "#BF9A32", "Yellows", "special", "sparkle", ""),

    ("spring_leaf", "Spring Leaf", "#B7E08C", "Greens", "light", "common", ""),
    ("green_apple", "Green Apple", "#55BF38", "Greens", "medium", "common", ""),
    ("clover", "Clover", "#00BE77", "Greens", "vivid", "common", ""),
    ("pine_tree", "Pine Tree", "#1F7A40", "Greens", "deep", "rare", ""),
    ("lime_fizz", "Lime Fizz", "#B9F20D", "Greens", "vivid", "epic", ""),
    ("glow_worm", "Glow Worm", "#3DFF62", "Greens", "special", "sparkle", ""),

    ("sea_glass", "Sea Glass", "#96E6D8", "Teals", "light", "common", ""),
    ("lagoon", "Lagoon", "#22C7B8", "Teals", "medium", "common", ""),
    ("mermaid", "Mermaid", "#009AA6", "Teals", "vivid", "rare", ""),
    ("deep_sea", "Deep Sea", "#0C6470", "Teals", "deep", "rare", ""),
    ("aurora", "Aurora", "#4DFFD9", "Teals", "special", "sparkle", ""),

    ("sky_blue", "Sky Blue", "#93CEFF", "Blues", "light", "common", ""),
    ("bluebell", "Bluebell", "#7DA0F2", "Blues", "soft", "common", ""),
    ("tide", "Tide", "#008DFF", "Blues", "vivid", "common", "pot tide"),
    ("blueberry", "Blueberry", "#5859F1", "Blues", "medium", "rare", ""),
    ("ocean", "Ocean", "#0E4CAD", "Blues", "deep", "rare", ""),
    ("midnight", "Midnight", "#13285C", "Blues", "deep", "epic", ""),

    ("lilac", "Lilac", "#CFB5FF", "Purples", "light", "common", ""),
    ("grape_soda", "Grape Soda", "#B57BEB", "Purples", "soft", "common", ""),
    ("iris", "Iris", "#9350FF", "Purples", "vivid", "common", "pot iris"),
    ("plum", "Plum", "#80309E", "Purples", "deep", "rare", ""),
    ("galaxy", "Galaxy", "#3F1873", "Purples", "deep", "epic", ""),

    ("cookie_dough", "Cookie Dough", "#E6C8A0", "Browns", "light", "common", ""),
    ("caramel", "Caramel", "#C98D4E", "Browns", "medium", "common", ""),
    ("cinnamon", "Cinnamon", "#A35A2B", "Browns", "medium", "rare", ""),
    ("chocolate", "Chocolate", "#6B4029", "Browns", "deep", "rare", ""),

    ("pebble", "Pebble", "#BCC0C9", "Neutrals", "light", "common", ""),
    ("stormcloud", "Stormcloud", "#7E8696", "Neutrals", "medium", "common", ""),
    ("charcoal", "Charcoal", "#474B57", "Neutrals", "deep", "rare", ""),
    ("liquorice", "Liquorice", "#1F1F26", "Neutrals", "deep", "epic", ""),
    ("moonbeam", "Moonbeam", "#DCE8FF", "Neutrals", "special", "sparkle", ""),

    ("mint_cream", "Mint Cream", "#C6F5DD", "Pastels", "light", "common", ""),
    ("baby_blue", "Baby Blue", "#B8DBFF", "Pastels", "light", "common", ""),
    ("lavender_milk", "Lavender Milk", "#E6D9FF", "Pastels", "light", "common", ""),
    ("peaches_cream", "Peaches and Cream", "#FFDCC7", "Pastels", "light", "common", ""),
    ("lemon_chiffon", "Lemon Chiffon", "#FFF5B8", "Pastels", "light", "common", ""),
]
FAMILIES = ["Reds", "Pinks", "Oranges", "Yellows", "Greens", "Teals", "Blues", "Purples", "Browns", "Neutrals", "Pastels"]
TIERS = ["common", "rare", "epic", "sparkle"]
TIER_INK = {"common": "#8A8F98", "rare": "#3D8BFF", "epic": "#A24DFF", "sparkle": "#F2B200"}


def rgb(hex_):
    return tuple(int(hex_[i:i + 2], 16) for i in (1, 3, 5))


def lin(c):
    c /= 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def luminance(hex_):
    r, g, b = (lin(c) for c in rgb(hex_))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    la, lb = luminance(a), luminance(b)
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)


def lab(hex_):
    r, g, b = (lin(c) for c in rgb(hex_))
    x = (0.4124564 * r + 0.3575761 * g + 0.1804375 * b) / 0.95047
    y = 0.2126729 * r + 0.7151522 * g + 0.0721750 * b
    z = (0.0193339 * r + 0.1191920 * g + 0.9503041 * b) / 1.08883

    def f(t):
        return t ** (1 / 3) if t > 0.008856 else 7.787 * t + 16 / 116
    return 116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z))


def de2000(h1, h2):
    L1, a1, b1 = lab(h1)
    L2, a2, b2 = lab(h2)
    C1, C2 = math.hypot(a1, b1), math.hypot(a2, b2)
    Cm = (C1 + C2) / 2
    G = 0.5 * (1 - math.sqrt(Cm ** 7 / (Cm ** 7 + 25 ** 7)))
    a1p, a2p = (1 + G) * a1, (1 + G) * a2
    C1p, C2p = math.hypot(a1p, b1), math.hypot(a2p, b2)
    h1p = math.degrees(math.atan2(b1, a1p)) % 360
    h2p = math.degrees(math.atan2(b2, a2p)) % 360
    dL, dC = L2 - L1, C2p - C1p
    if C1p * C2p == 0:
        dh = 0
    elif abs(h2p - h1p) <= 180:
        dh = h2p - h1p
    elif h2p <= h1p:
        dh = h2p - h1p + 360
    else:
        dh = h2p - h1p - 360
    dH = 2 * math.sqrt(C1p * C2p) * math.sin(math.radians(dh / 2))
    Lm, Cpm = (L1 + L2) / 2, (C1p + C2p) / 2
    if C1p * C2p == 0:
        hm = h1p + h2p
    elif abs(h1p - h2p) <= 180:
        hm = (h1p + h2p) / 2
    elif h1p + h2p < 360:
        hm = (h1p + h2p + 360) / 2
    else:
        hm = (h1p + h2p - 360) / 2
    T = (1 - 0.17 * math.cos(math.radians(hm - 30)) + 0.24 * math.cos(math.radians(2 * hm))
         + 0.32 * math.cos(math.radians(3 * hm + 6)) - 0.20 * math.cos(math.radians(4 * hm - 63)))
    Sl = 1 + 0.015 * (Lm - 50) ** 2 / math.sqrt(20 + (Lm - 50) ** 2)
    Sc, Sh = 1 + 0.045 * Cpm, 1 + 0.015 * Cpm * T
    Rc = 2 * math.sqrt(Cpm ** 7 / (Cpm ** 7 + 25 ** 7))
    Rt = -Rc * math.sin(math.radians(60 * math.exp(-((hm - 275) / 25) ** 2)))
    return math.sqrt((dL / Sl) ** 2 + (dC / Sc) ** 2 + (dH / Sh) ** 2 + Rt * (dC / Sc) * (dH / Sh))


def flags(hex_):
    out = []
    face = min(contrast(hex_, f) for f in FACE.values())
    blush = min(de2000(hex_, b) for b in BLUSH.values())
    if face < FACE_MIN:
        out.append("face")
    elif face < FACE_WATCH:
        out.append("watch")
    if blush < BLUSH_MIN:
        out.append("blush")
    return out, face, blush


def report():
    ids = [c[0] for c in COLOURS]
    assert len(set(ids)) == len(ids), "duplicate id"
    assert len({c[2] for c in COLOURS}) == len(COLOURS), "duplicate hex"
    problems = 0
    for c in COLOURS:
        fam = min(((de2000(c[2], o[2]), o[0]) for o in COLOURS if o is not c and o[3] == c[3]))
        glob = min(((de2000(c[2], o[2]), o[0]) for o in COLOURS if o is not c))
        fl, face, blush = flags(c[2])
        bad = fam[0] < FAMILY_MIN or glob[0] < GLOBAL_MIN
        problems += bad
        print("%-14s %s %-8s fam %5.1f %-13s all %5.1f %-13s face %4.1f blush %5.1f %s%s" % (
            c[0], c[2], c[5], fam[0], fam[1], glob[0], glob[1], face, blush, ",".join(fl), "  <-- TOO CLOSE" if bad else ""))
    for tier in TIERS:
        print(tier, sum(1 for c in COLOURS if c[5] == tier))
    print("total", len(COLOURS), "too close:", problems)


def table():
    for family in FAMILIES:
        print("\n### %s\n" % family)
        print("| id | Name | Hex | Shade | Tier | Kept from today | Face ink | Blush | Flag |")
        print("|---|---|---|---|---|---|---|---|---|")
        for c in COLOURS:
            if c[3] != family:
                continue
            fl, face, blush = flags(c[2])
            print("| `%s` | %s | `%s` | %s | %s | %s | %.1f | %.0f | %s |" % (
                c[0], c[1], c[2], c[4], c[5], c[6] or "", face, blush, ", ".join(fl) or ""))


def font(size, bold=False):
    for name in (("arialbd.ttf", "DejaVuSans-Bold.ttf") if bold else ("arial.ttf", "DejaVuSans.ttf")):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default()


def board(path):
    sw, sh, gap, left, top = 150, 118, 10, 150, 96
    cols = max(sum(1 for c in COLOURS if c[3] == f) for f in FAMILIES)
    width = left + cols * (sw + gap) + 20
    height = top + len(FAMILIES) * (sh + gap) + 20
    img = Image.new("RGB", (width, height), "#F4EFE6")
    d = ImageDraw.Draw(img)
    d.text((20, 18), "Paint Egg palette: %d colours" % len(COLOURS), fill="#2B2530", font=font(28, True))
    x = 20
    for tier in TIERS:
        label = "%s (%d)" % (tier, sum(1 for c in COLOURS if c[5] == tier))
        d.rounded_rectangle((x, 58, x + 18, 76), 5, fill=TIER_INK[tier])
        d.text((x + 26, 57), label, fill="#2B2530", font=font(16))
        x += 60 + int(d.textlength(label, font=font(16)))
    d.text((x + 10, 57), "sorted by tier in each row; face dots: Bear ink, blush", fill="#6B6470", font=font(14))
    for row, family in enumerate(FAMILIES):
        y = top + row * (sh + gap)
        d.text((20, y + sh // 2 - 12), family, fill="#2B2530", font=font(20, True))
        members = sorted((c for c in COLOURS if c[3] == family), key=lambda c: TIERS.index(c[5]))
        for col, c in enumerate(members):
            x0 = left + col * (sw + gap)
            d.rounded_rectangle((x0, y, x0 + sw, y + sh), 16, fill=c[2], outline=TIER_INK[c[5]], width=5)
            # A face sample: two eyes in the Bear face ink and two blush dots.
            cx, cy = x0 + sw // 2, y + 36
            for dx in (-20, 20):
                d.ellipse((cx + dx - 7, cy - 9, cx + dx + 7, cy + 9), fill=FACE["Bear"])
                d.ellipse((cx + dx - 4, cy - 7, cx + dx, cy - 3), fill="#FFF6E9")
            for dx in (-40, 40):
                d.ellipse((cx + dx - 9, cy + 6, cx + dx + 9, cy + 18), fill=BLUSH["Bear"])
            ink = "#2B2530" if luminance(c[2]) > 0.3 else "#FFFFFF"
            fl = flags(c[2])[0]
            name = c[1] if d.textlength(c[1], font=font(15, True)) < sw - 12 else c[1].replace(" and ", " & ")
            d.text((x0 + sw // 2, y + 70), name, fill=ink, font=font(15, True), anchor="mm")
            d.text((x0 + sw // 2, y + 89), c[2], fill=ink, font=font(13), anchor="mm")
            d.text((x0 + sw // 2, y + 105), c[5] + (" *" + "+".join(fl) if fl else ""), fill=ink, font=font(12), anchor="mm")
    img.save(path)
    print("wrote", path, img.size)


def lua(path):
    """src/shared/ColourRows.lua (Opus, colour system build): the rows the game reads, in this list's order. The
    face-ink flag is worked out here, never at run time: `ink="ivory"` on every row flagged **face** (contrast under
    FACE_MIN against either face ink), so PetPalette draws that pet's mouth in its ivory while the row is worn on the
    body. `legacy` is the old paint pot the row equals (the four kept pots)."""
    out = ["-- GENERATED by artifacts/qa-2026-11-29-beta54/palette_board.py --lua (Fable's palette). Do not edit by hand:",
           "-- edit COLOURS there and re-run. Rows are append-only; an id is never renamed, recoloured or reused (saves",
           "-- hold them). ink=\"ivory\": the face-ink flag (contrast under %.1f), worked out by the script." % FACE_MIN,
           "local Rows={"]
    for c in COLOURS:
        fl = flags(c[2])[0]
        legacy = c[6].replace("pot ", "") if c[6] else ""
        extra = (',legacy="%s"' % legacy if legacy else "") + (',ink="ivory"' if "face" in fl else "")
        out.append(' {id="%s",name="%s",hex="%s",family="%s",shade="%s",tier="%s"%s},' % (
            c[0], c[1], c[2], c[3], c[4], c[5], extra))
    out.append("}")
    out.append("local Families={%s}" % ",".join('"%s"' % f for f in FAMILIES))
    out.append("for _,row in ipairs(Rows)do table.freeze(row)end")
    out.append("return table.freeze({Rows=table.freeze(Rows),Families=table.freeze(Families)})")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out) + "\n")
    print("wrote", path, len(COLOURS), "rows,", sum(1 for c in COLOURS if "face" in flags(c[2])[0]), "ink rows")


if __name__ == "__main__":
    if "--lua" in sys.argv:
        lua(sys.argv[sys.argv.index("--lua") + 1])
    elif "--table" in sys.argv:
        table()
    else:
        report()
        board(os.path.join(os.path.dirname(os.path.abspath(__file__)), "palette-board.png"))
