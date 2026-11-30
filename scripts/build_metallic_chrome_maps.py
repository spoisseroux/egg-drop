"""Beta (62) row 2, Metallic v2 (Fable, 2026-11-30): the chrome painted into the Metallic surfaces.

Roblox's environment reflection is too faint on a small round pet for a metal to read (the garden's
EnvironmentSpecularScale is .2-.25), so the reflection is drawn: greyscale bands the SurfaceAppearance tint colours.
Nothing in a band is brighter than the body colour; the hot bands are also the emissive mask, so they stay lit at
night and in a ViewportFrame.

Two layouts, because the rigs' UVs differ:

  one colour (BodyMetallic; the six one-colour pets, and the Bear's and Bunny's muzzle and ear inners)
      v runs down the pet and tiles, so the map is a stack of horizontal bands, one horizon a tile: sky brightening
      to a hot line, a hard edge to the dark ground, the ground lifting again. Tile-safe top to bottom.
  two tone (BodyTwoToneMetallic; the Bear's and Bunny's body pieces)
      v is the two-tone gradient (0 primary .. 1 the tummy and the tips), u the angle round the piece. The head sits
      on one v, so its bands are strip lights down the sides (u); the tummy and limbs take rings (v).
      Overlay shows part colour P under tint S: out = P(1-a) + S*rgb*a. For out = g * mix(P, S, m):
      a = 1 - g(1-m), rgb = g*m/a (m: the gradient mask, as two-tone-gradient.png).

    python scripts/build_metallic_chrome_maps.py

Writes metallic-chrome.png, metallic-chrome-glow.png, metallic-chrome-two-tone.png and
metallic-chrome-two-tone-glow.png to assets/pet-materials. It uploads nothing: see assets/pet-materials/UPLOAD.md.
"""
from __future__ import annotations

import hashlib
from pathlib import Path

from PIL import Image

OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "pet-materials"
SIZE = 256


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def ramp(x: float, stops: list[tuple[float, float]]) -> float:
    """Piecewise linear through (position, value) stops; two stops on one position make a hard edge."""
    if x <= stops[0][0]:
        return stops[0][1]
    for (x0, y0), (x1, y1) in zip(stops, stops[1:]):
        if x <= x1:
            return y0 if x1 == x0 else lerp(y0, y1, (x - x0) / (x1 - x0))
    return stops[-1][1]


# One colour: down one tile. Sky brightening to the hot horizon line, a hard edge to the dark ground, the ground
# lifting back. A tile is about two thirds of a head, so the dark is kept to an eighth of a tile: broader and it sits
# across a face like a mask.
BANDS = [
    (0.00, 0.76), (0.18, 0.84), (0.27, 1.00), (0.33, 1.00),
    (0.33, 0.30), (0.39, 0.40), (0.47, 0.62), (0.70, 0.76), (1.00, 0.76),
]
BANDS_GLOW = [(0.24, 0.0), (0.28, 1.0), (0.33, 1.0), (0.33, 0.0)]

# Two tone, round the piece (x = how far round from the back: 0 the back seam, .5 the front; mirrored). The face is
# the bright reflection, clean to just outside the eyes; there a hard edge drops to the dark, which lifts in one long
# gradient round the side of the head. A second, smaller pair at the back for the back view.
STRIPS = [
    (0.00, 0.80), (0.07, 0.90), (0.10, 1.00), (0.12, 1.00),
    (0.12, 0.36), (0.18, 0.50), (0.26, 0.74), (0.30, 0.66),
    (0.375, 0.28),
    (0.375, 1.00), (0.50, 1.00),
]
# No hot line on the edges (a lit line there reads as an outline drawn on the pet): the face itself glows a little.
STRIPS_GLOW = [(0.375, 0.0), (0.375, 0.45), (0.50, 0.35)]
# Two tone, along the gradient (v): the tummy and the limb tips are polished domes: bright in the middle, darkening
# out to a hard edge against the body.
RINGS = [
    (0.00, 1.00), (0.20, 1.00), (0.36, 0.88), (0.54, 1.00), (0.56, 1.00),
    (0.56, 0.30), (0.62, 0.48), (0.74, 0.86), (1.00, 1.00),
]
RINGS_GLOW = [(0.72, 0.0), (1.00, 0.45)]
# The whole body keeps a little glow under the hot bands (the mask's floor), so a Metallic pet is not left dark at
# night: PetMaterialCues.Specs.metallic.emissive is the strength.
GLOW_FLOOR = 0.30


def strips(u: float, stops: list[tuple[float, float]]) -> float:
    u = u % 1.0
    # mirrored about the front (.5): the seam at the back (0 / 1) meets itself
    return ramp(.5 - abs(u - .5), stops)


def mask(v: float) -> float:
    """The two-tone gradient (two-tone-gradient.png): 0 primary to v .36, then linear to 1 at the bottom."""
    return min(max((v - 0.36) / 0.64, 0.0), 1.0)


def two_tone(u: float, v: float) -> tuple[float, float]:
    """-> (the chrome grey, the glow) at a two-tone texel."""
    ring = ramp(v, RINGS)
    # the strip lights own the head's row and fade out where the rings start
    fade = min(max((0.34 - v) / 0.14, 0.0), 1.0)
    strip = strips(u, STRIPS)
    grey = ring * lerp(1.0, strip, fade)
    glow = max(ramp(v, RINGS_GLOW), strips(u, STRIPS_GLOW) * fade)
    return grey, glow


def byte(x: float) -> int:
    return max(0, min(255, round(x * 255)))


def save(name: str, image: Image.Image) -> None:
    path = OUTPUT / name
    image.save(path, optimize=True)
    print(name, image.size, image.mode, "sha256", hashlib.sha256(path.read_bytes()).hexdigest()[:16])


def main() -> None:
    one = Image.new("RGBA", (SIZE, SIZE))
    one_glow = Image.new("RGB", (SIZE, SIZE))
    two = Image.new("RGBA", (SIZE, SIZE))
    two_glow = Image.new("RGB", (SIZE, SIZE))
    for y in range(SIZE):
        v = (y + .5) / SIZE
        g = byte(ramp(v, BANDS))
        e = byte(max(GLOW_FLOOR, ramp(v, BANDS_GLOW)))
        m = mask(v)
        for x in range(SIZE):
            u = (x + .5) / SIZE
            one.putpixel((x, y), (g, g, g, 255))
            one_glow.putpixel((x, y), (e, e, e))
            grey, glow = two_tone(u, v)
            a = 1.0 - grey * (1.0 - m)
            c = byte(grey * m / a) if a > 1e-4 else 0
            two.putpixel((x, y), (c, c, c, byte(a)))
            k = byte(max(GLOW_FLOOR, glow))
            two_glow.putpixel((x, y), (k, k, k))
    save("metallic-chrome.png", one)
    save("metallic-chrome-glow.png", one_glow)
    save("metallic-chrome-two-tone.png", two)
    save("metallic-chrome-two-tone-glow.png", two_glow)


if __name__ == "__main__":
    main()
