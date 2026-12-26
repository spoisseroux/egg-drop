"""Sheets for the six new pals (2026-12-26). PIL only: lays out the Blender renders in raw/ (render_pal.py) beside the
Bear v2 and Bunny frames from their own folders. No generated art.
Run from the repo root:  python artifacts/pals-2026-12-26/build_sheets.py
"""
import os, json
from PIL import Image, ImageDraw, ImageFont, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__)); RAW = os.path.join(HERE, "raw")
BEAR = os.path.join(HERE, "..", "v2-bear-restyle-2026-11-19", "raw"); BUNNY = os.path.join(HERE, "..", "v2-bunny-production", "raw")
F = "C:/Windows/Fonts/"
def black(s): return ImageFont.truetype(F + "Nunito-Black.ttf", s)
def bold(s): return ImageFont.truetype(F + "Nunito-Bold.ttf", s)
PAPER, CARD, INK, SOFT, LINE = (241, 236, 230), (250, 247, 243), (38, 32, 36), (120, 110, 112), (214, 205, 196)
TIERC = {"Starter": (120, 110, 112), "Common": (96, 150, 110), "Uncommon": (70, 130, 200), "Rare": (170, 90, 200), "Legendary": (215, 150, 20)}
PPU = 350
REP = {s: json.load(open(os.path.join(HERE, "reports", s + "-report.json"))) for s in ("puppy", "kitten", "fox", "fawn", "axolotl", "dragon")}
# (label, tier, {view: (folder, file)})
def pal(s): return (REP[s]["name"], REP[s]["tier"], {v: (RAW, "%s-%s" % (s, f)) for v, f in (("front", "turn-front"), ("threeq", "turn-threeq"), ("back", "turn-back"), ("alt-front", "neutral-front"), ("alt-threeq", "neutral-threeq"))}, REP[s])
PALS = [("Bear", "Starter", {"front": (BEAR, "v2-turn-front"), "threeq": (BEAR, "v2-turn-threeq"), "back": (BEAR, "v2-turn-back"), "alt-front": (BEAR, "v2-dyed-front"), "alt-threeq": (BEAR, "v2-dyed-threeq")}, None),
        ("Bunny", "Starter", {"front": (BUNNY, "bunny-turn-front"), "threeq": (BUNNY, "bunny-turn-threeq"), "back": (BUNNY, "bunny-turn-back"), "alt-front": (BUNNY, "bunny-dyed-front"), "alt-threeq": (BUNNY, "bunny-dyed-threeq")}, None)] \
       + [pal(s) for s in ("puppy", "kitten", "fox", "fawn", "axolotl", "dragon")]
def raw(spec): return Image.open(os.path.join(spec[0], spec[1] + ".png")).convert("RGBA")
def cut(im): return im.crop(im.getbbox())
def grounded(im, k=1.0, blur=9):
    im = cut(im)
    if k != 1.0: im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    w, h = im.size; pad = 40
    out = Image.new("RGBA", (w + pad * 2, h + pad), (0, 0, 0, 0)); d = ImageDraw.Draw(out)
    d.ellipse((pad + w * .2, h - 8, pad + w * .8, h + 22), fill=(60, 40, 40, 60))
    out = out.filter(ImageFilter.GaussianBlur(blur)); out.alpha_composite(im, (pad, 0)); return out
def place(s, im, cx, base_y): s.alpha_composite(im, (int(cx - im.width / 2), int(base_y - im.height)))
def centred(d, cx, y, t, font, fill): d.text((cx - d.textlength(t, font=font) / 2, y), t, font=font, fill=fill)
def card(d, box): d.rounded_rectangle(box, 28, fill=CARD, outline=LINE, width=2)

def lineup():
    CW = 470; W = 80 + CW * 8; H = 2170; s = Image.new("RGBA", (W, H), PAPER + (255,)); d = ImageDraw.Draw(s)
    d.text((60, 36), "Hatch a Handheld Pal: the eight pals", font=black(46), fill=INK)
    d.text((60, 96), "Same body, hands, feet, head and face on all eight. The six new pals hatch in their own signature colours (Bear and Bunny hatch white). Same camera, same scale.", font=bold(24), fill=SOFT)
    K = .70
    for row, (view, label, y, hgt) in enumerate((("front", "FRONT, AS HATCHED", 150, 700), ("threeq", "THREE-QUARTER, AS HATCHED", 870, 700))):
        card(d, (40, y, W - 40, y + hgt)); d.text((64, y + 16), label, font=black(24), fill=SOFT)
        for i, (name, tier, views, rep) in enumerate(PALS):
            cx = 40 + CW * i + CW // 2; place(s, grounded(raw(views[view]), K), cx, y + hgt - 96)
            centred(d, cx, y + hgt - 88, name.upper(), black(24), INK); centred(d, cx, y + hgt - 56, tier.upper(), black(18), TIERC[tier])
            if rep and row == 0:
                p = rep["palette"]
                for j, hx in enumerate((p["primary"], p["secondary"])):
                    d.rounded_rectangle((cx - 44 + j * 46, y + hgt - 30, cx - 4 + j * 46, y + hgt - 10), 6, fill=hx, outline=LINE)
    y = 1590; card(d, (40, y, W - 40, y + 540)); d.text((64, y + 16), "NEUTRAL (UNDYED WHITE AND GREY) FOR THE SIX NEW PALS: THE SPECIES STILL READS BY SHAPE.   BEAR AND BUNNY: A DYED EXAMPLE (PEACH MILK).", font=black(22), fill=SOFT)
    for i, (name, tier, views, rep) in enumerate(PALS):
        cx = 40 + CW * i + CW // 2
        place(s, grounded(raw(views["alt-front"]), .34, 6), cx - 112, y + 470); place(s, grounded(raw(views["alt-threeq"]), .34, 6), cx + 112, y + 470)
        centred(d, cx, y + 486, name.upper() + (" (DYED)" if rep is None else " (NEUTRAL)"), black(17), SOFT)
    s.convert("RGB").save(os.path.join(HERE, "pals-lineup.png"))

def phone():
    CW = 215; W = 100 + CW * 8; H = 1500; s = Image.new("RGBA", (W, H), PAPER + (255,)); d = ImageDraw.Draw(s)
    d.text((50, 30), "Phone-size check (Bear = 96 px tall)", font=black(40), fill=INK)
    d.text((50, 84), "Rule S4: each pal must be named from its black silhouette at 96 px, front and back.", font=bold(22), fill=SOFT)
    k = 96 / (1.479 * PPU)
    rows = (("front", "sil", "Front silhouette, actual size", 150, 250), ("back", "sil", "Back silhouette, actual size", 420, 250),
            ("front", "col", "As hatched, actual size", 690, 250), ("threeq", "col", "Three-quarter, actual size", 960, 250), ("alt-front", "col", "Neutral (new six) or dyed (Bear, Bunny), actual size", 1230, 250))
    for view, mode, label, y, hgt in rows:
        card(d, (30, y, W - 30, y + hgt)); d.text((54, y + 12), label, font=black(20), fill=SOFT)
        for i, (name, tier, views, rep) in enumerate(PALS):
            im = cut(raw(views[view])); im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
            if mode == "sil":
                sil = Image.new("RGBA", im.size, INK + (255,)); sil.putalpha(im.getchannel("A")); im = sil
            cx = 50 + CW * i + CW // 2; place(s, im, cx, y + hgt - 40); centred(d, cx, y + hgt - 32, name.upper(), bold(15), SOFT)
    s.convert("RGB").save(os.path.join(HERE, "pals-phone-96px.png"))

lineup(); phone(); print("sheets written")
