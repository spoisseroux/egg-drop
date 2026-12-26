"""Game-pass icon for "Hatch x3" (hatch three eggs in one go).

A sibling of the 2x Stars and Supporter passes: it reuses their field, rays, glow, bubbles,
sparkles, white-rim outline and Aero lettering from
../store-listing/v2-new-look/passes/build_passes.py. The eggs are the game's own egg renders
(Studio cut-outs in ../store-listing/v2-new-look/captures/set/P-egg-*.png). No AI imagery.

Composed on a 1024 canvas, reduced to 512 and 256. Passes are cropped to a circle in the
store, so everything stays inside the safe circle (84% of the inscribed circle).

Run: python build_pass_hatch3.py
 ->  pass-hatch3-512.png, ../../assets/ui/store-icons/store-icon-hatch3-256.png,
     pass-hatch3-check.png (512 / circle / 64 px beside the two siblings)
"""
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
PASSES = os.path.join(HERE, "..", "store-listing", "v2-new-look", "passes")
sys.path.insert(0, PASSES)
import build_passes as bp  # noqa: E402

bi = bp.bi
EGGS = os.path.join(bp.CAP, "set")
ICONS = os.path.join(HERE, "..", "..", "assets", "ui", "store-icons")


def egg(name, height, rot=0.0):
    im = Image.open(os.path.join(EGGS, f"P-egg-{name}.png")).convert("RGBA")
    im = im.crop(im.getbbox())
    im = im.resize((round(im.width * height / im.height), height), Image.LANCZOS)
    return im.rotate(rot, Image.BICUBIC, expand=True) if rot else im


def put_egg(layer, name, cx, cy, height, rot=0.0):
    im = egg(name, height, rot)
    xy = (int(cx - im.width / 2), int(cy - im.height / 2))
    bi.soft_shadow(layer, im, xy, dx=6, dy=10, blur=8, alpha=0.32)
    bi.paste(layer, im, xy)


def hatch3():
    c = bp.base(cy=470, glow_r=700)
    bp.bubbles(c, [(860, 190, 56), (800, 810, 56)])
    L = bp.new()
    put_egg(L, "toy", 292, 372, 372, 17)     # orange, behind left
    put_egg(L, "stat", 732, 372, 372, -17)   # cream with the jewelled belt, behind right
    put_egg(L, "hue", 512, 330, 450)         # striped, biggest, in front
    bp.stick(c, L)
    bp.sparkle(c, 830, 640, 44)
    bp.sparkle(c, 190, 610, 36)
    bp.sparkle(c, 222, 172, 30)
    bp.number(c, "3×", 540, 512, 880, size=260)
    return c


def check(icon):
    """512, circle crop, and 64 px circle for this icon and its two siblings."""
    sibs = [Image.open(os.path.join(PASSES, f"{k}.png")).convert("RGBA") for k in ("doubleStars", "supporter")]
    cols = [icon.convert("RGBA")] + sibs
    out = Image.new("RGBA", (40 + 3 * 552, 40 + 512 + 30 + 512 + 30 + 150 + 40), (22, 25, 32, 255))
    d = ImageDraw.Draw(out)
    for i, im in enumerate(cols):
        x = 40 + i * 552
        out.alpha_composite(im, (x, 40))
        r = 256 * bp.SAFE
        d.ellipse((x + 256 - r, 40 + 256 - r, x + 256 + r, 40 + 256 + r), outline=(255, 80, 140), width=2)
        out.alpha_composite(bp.circle(im), (x, 40 + 542))
        xx = x
        for s in (150, 100, 64):
            out.alpha_composite(bp.circle(im.resize((s, s), Image.LANCZOS)), (xx, 40 + 1084))
            xx += s + 28
    return out.convert("RGB")


if __name__ == "__main__":
    big = hatch3().convert("RGB")
    icon = big.resize((512, 512), Image.LANCZOS)
    icon.save(os.path.join(HERE, "pass-hatch3-512.png"))
    big.resize((256, 256), Image.LANCZOS).save(os.path.join(ICONS, "store-icon-hatch3-256.png"))
    im = check(icon)
    im.save(os.path.join(HERE, "pass-hatch3-check.png"))
    print("wrote pass-hatch3-512.png, store-icon-hatch3-256.png, pass-hatch3-check.png")
