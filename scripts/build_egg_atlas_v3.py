"""Second registered 2D egg sheet: the five item eggs' own shells (outfit, paint, deck, toycolour, name).

Run with system Python (numpy + Pillow), after scripts/build_egg_textures.py has painted the no-seam maps:
  python scripts/build_egg_atlas_v3.py

Same layout and registration as art/device-hatch-play-2026-11-09/registered-eggs-atlas.png (rbxassetid
118600059166599): a 2048 px sheet of 384 px cells (served 1024 / 192), rows whole / upper / lower. The alpha of every
cell is copied from that atlas, so the silhouette and the complementary jagged split are pixel-identical; the colour
is each egg's 3D ColorMap (the no-seam variant) projected onto the silhouette as a front view, with the 2D set's
top-left light and glint.

Why a second sheet and not columns 5..9 on the first: Roblox serves images at 1024 px at most, the first sheet's five
192 px columns already fill 960 of that, so further columns would fall off the served image. Columns here are 0..4.

Output: assets/eggs/egg-atlas-v3.png
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
import egg_types as E  # noqa: E402

REPO = Path(__file__).resolve().parents[1]
SRC = REPO / "art" / "device-hatch-play-2026-11-09" / "registered-eggs-atlas.png"
TEX = REPO / "assets" / "eggs" / "textures"
OUT = REPO / "assets" / "eggs" / "egg-atlas-v3.png"
COLUMNS = ["outfit", "paint", "deck", "toycolour", "name"]
PIXELS = 384


def shell_rgb(tid, alpha):
    """Front view of the egg's ColorMap fitted to the 2D silhouette `alpha` (PIXELS x PIXELS)."""
    ss = 3
    tex = np.asarray(Image.open(TEX / f"egg-{tid}-color-noseam.png").convert("RGB"), dtype=float) / 255
    solid = alpha > 0
    rows = np.nonzero(solid.any(axis=1))[0]
    y0, y1 = rows.min(), rows.max() + 1
    left = np.array([np.nonzero(solid[y])[0].min() if solid[y].any() else 0 for y in range(PIXELS)], dtype=float)
    right = np.array([np.nonzero(solid[y])[0].max() + 1 if solid[y].any() else 1 for y in range(PIXELS)], dtype=float)
    n = PIXELS * ss
    yy = (np.arange(n) + 0.5) / ss
    xx = (np.arange(n) + 0.5) / ss
    yi = np.clip(yy.astype(int), y0, y1 - 1)
    cx = ((left + right) / 2)[yi][:, None]
    hw = np.maximum((right - left) / 2, 0.5)[yi][:, None]
    frac = np.clip((y1 - yy) / (y1 - y0), 0, 1)[:, None]           # 0 foot .. 1 crown
    t = np.arccos(1 - 2 * frac) / math.pi
    s = np.clip((xx[None, :] - cx) / hw, -1, 1)
    u = (E.FRONT_U + np.arcsin(s) / (2 * math.pi)) % 1.0
    v = E.UV_OUTER_V0 + t * (1 - E.UV_OUTER_V0)
    th, tw = tex.shape[:2]
    col = tex[np.clip(((1 - v) * th).astype(int), 0, th - 1), np.clip((u * tw).astype(int), 0, tw - 1)]
    # the 2D set's light: brighter upper left, darker foot and right rim
    lam = -0.42 * s + 0.55 * np.sqrt(np.clip(1 - s * s, 0, 1)) + 0.50 * (frac * 2 - 1)
    col = col * (0.80 + 0.26 * np.clip(lam, -0.6, 1))[..., None]
    col = col * (1 - 0.20 * np.clip(0.30 - frac, 0, 1) / 0.30)[..., None]
    im = Image.fromarray((np.clip(col, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB").resize((PIXELS, PIXELS), Image.LANCZOS)
    # glint: the short tilted white stroke at the upper left of every 2D shell
    g = Image.new("L", (PIXELS * 4, PIXELS * 4), 0)
    ImageDraw.Draw(g).line([(153 * 4, 93 * 4), (141 * 4, 124 * 4)], fill=215, width=7 * 4)
    for px, py in ((153, 93), (141, 124)):
        ImageDraw.Draw(g).ellipse([(px * 4 - 14, py * 4 - 14), (px * 4 + 14, py * 4 + 14)], fill=215)
    g = g.resize((PIXELS, PIXELS), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.6))
    im.paste(Image.new("RGB", im.size, (255, 255, 255)), (0, 0), g)
    return np.asarray(im)


def main():
    src = np.asarray(Image.open(SRC).convert("RGBA"))
    assert src.shape[:2] == (2048, 2048)
    alphas = [src[r * PIXELS:(r + 1) * PIXELS, 0:PIXELS, 3] for r in range(3)]
    atlas = np.zeros((2048, 2048, 4), dtype=np.uint8)
    for c, tid in enumerate(COLUMNS):
        rgb = shell_rgb(tid, alphas[0])
        for r, a in enumerate(alphas):
            cell = np.dstack([rgb, a])
            cell[a == 0] = 0
            atlas[r * PIXELS:(r + 1) * PIXELS, c * PIXELS:(c + 1) * PIXELS] = cell
    # registration check: same alpha as the first sheet in every used cell, nothing outside
    assert (atlas[:3 * PIXELS, :5 * PIXELS, 3] == src[:3 * PIXELS, :5 * PIXELS, 3]).all()
    assert atlas[3 * PIXELS:].max() == 0 and atlas[:, 5 * PIXELS:].max() == 0
    Image.fromarray(atlas, "RGBA").save(OUT, optimize=True)
    print("wrote", OUT.relative_to(REPO), "columns", {tid: i for i, tid in enumerate(COLUMNS)})


if __name__ == "__main__":
    main()
