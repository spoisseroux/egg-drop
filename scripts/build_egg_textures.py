"""Paint the egg ColorMaps (one per egg type), the shared RoughnessMap and the Star token maps.

Run with system Python (needs numpy + Pillow):
  python scripts/build_egg_textures.py

Every pattern is evaluated on the egg's 3D surface (texel -> point on the shell), so dots stay round and
nothing pinches at the poles or shows a seam at u = 0/1. The layout matches scripts/build_egg_models.py:
u runs round the egg (u = 0.5 is the front), v in [0.08, 1] runs bottom pole to top pole, and the strip
below v = 0.075 is the inside of the shell and its cut rim.

Outputs: assets/eggs/textures/egg-<type>-color.png (1024; the five in ORDER plus EXTRA: the Stat Egg and the
item eggs' own shells, outfit / paint / deck / toycolour / name),
egg-roughness.png (256),
star-color.png (512), star-roughness.png (64).
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import egg_types as E  # noqa: E402

REPO = Path(__file__).resolve().parents[1]
OUT = REPO / "assets" / "eggs" / "textures"
OUT.mkdir(parents=True, exist_ok=True)

SIZE = 1024
SS = 2                     # supersample factor
W = H = SIZE * SS


def rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


def lin(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ---------- texel -> surface ----------
xs = (np.arange(W) + 0.5) / W
ys = 1.0 - (np.arange(H) + 0.5) / H
U, V = np.meshgrid(xs, ys)
T = np.clip((V - E.UV_OUTER_V0) / (1 - E.UV_OUTER_V0), 0, 1)
PH = np.pi * T
RAD = (E.WIDTH / 2) * np.sin(PH) * (1 + E._K * np.cos(PH)) / E._RMAX
Z = (E.HEIGHT / 2) * (1 - np.cos(PH))
ANG = 2 * np.pi * (U - E.FRONT_U)
X = RAD * np.sin(ANG)
Y = -RAD * np.cos(ANG)
AA = 0.004  # anti-alias width in studs


def surf(u, t):
    r, z = E.profile(t)
    dx, dy = E.direction(u)
    return np.array([r * dx, r * dy, z])


def window(u, t, reach):
    """Row slice and column indices of the texels within `reach` studs of surface point (u, t)."""
    dt = reach / (math.pi * E.HEIGHT / 2 * 0.55) + 0.01
    v_hi = E.UV_OUTER_V0 + min(t + dt, 1) * (1 - E.UV_OUTER_V0)
    v_lo = E.UV_OUTER_V0 + max(t - dt, 0) * (1 - E.UV_OUTER_V0)
    y0, y1 = int((1 - v_hi) * H), int(math.ceil((1 - v_lo) * H))
    rmin = min(E.profile(max(t - dt, 0))[0], E.profile(min(t + dt, 1))[0])
    du = 1.0 if rmin < reach * 1.2 else min(1.0, reach * 1.6 / (2 * math.pi * rmin) + 0.01)
    if du >= 0.5:
        cols = np.arange(W)
    else:
        c = int(u * W)
        n = int(du * W)
        cols = np.arange(c - n, c + n + 1) % W
    return slice(max(y0, 0), min(y1, H)), cols


def blend(img, sl, cols, mask, color):
    sub = img[sl][:, cols]
    sub += (color - sub) * mask[..., None]
    img[sl, cols] = sub


def dot(img, u, t, radius, color, alpha=1.0, soft=AA):
    sl, cols = window(u, t, radius + soft)
    c = surf(u, t)
    d = np.sqrt((X[sl][:, cols] - c[0]) ** 2 + (Y[sl][:, cols] - c[1]) ** 2 + (Z[sl][:, cols] - c[2]) ** 2)
    blend(img, sl, cols, (1 - smooth(radius - soft, radius + soft, d)) * alpha, color)


def sparkle(img, u, t, radius, color, alpha=1.0, power=0.55):
    """Four-point star drawn in the surface's tangent plane."""
    sl, cols = window(u, t, radius * 1.1)
    c = surf(u, t)
    dx, dy = E.direction(u)
    east = np.array([-dy, dx, 0.0])
    nr, nz = E.profile_normal(t)
    north = np.array([-nz * dx, -nz * dy, nr])
    px, py, pz = X[sl][:, cols] - c[0], Y[sl][:, cols] - c[1], Z[sl][:, cols] - c[2]
    a = np.abs(px * east[0] + py * east[1]) / radius
    b = np.abs(px * north[0] + py * north[1] + pz * north[2]) / radius
    f = a ** power + b ** power
    blend(img, sl, cols, (1 - smooth(0.94, 1.06, f)) * alpha, color)


# ---------- 3D value noise ----------
_rng = np.random.default_rng(7)
_LAT = _rng.random((32, 32, 32))


def noise(px, py, pz):
    def f(p):
        i = np.floor(p).astype(int)
        w = p - i
        return i % 32, (i + 1) % 32, w * w * (3 - 2 * w)
    x0, x1, wx = f(px)
    y0, y1, wy = f(py)
    z0, z1, wz = f(pz)
    c00 = _LAT[x0, y0, z0] * (1 - wx) + _LAT[x1, y0, z0] * wx
    c10 = _LAT[x0, y1, z0] * (1 - wx) + _LAT[x1, y1, z0] * wx
    c01 = _LAT[x0, y0, z1] * (1 - wx) + _LAT[x1, y0, z1] * wx
    c11 = _LAT[x0, y1, z1] * (1 - wx) + _LAT[x1, y1, z1] * wx
    return (c00 * (1 - wy) + c10 * wy) * (1 - wz) + (c01 * (1 - wy) + c11 * wy) * wz


def fbm(scale, octaves=4, off=0.0):
    out, amp, tot = 0.0, 1.0, 0.0
    for o in range(octaves):
        s = scale * 2 ** o
        out = out + amp * noise(X * s + 11.3 + off + o * 5.1, Y * s + 4.7 + off, Z * s + 9.2 + off)
        tot += amp
        amp *= 0.5
    return out / tot


def scatter(n, rng, t_range=(0.06, 0.95), min_gap=0.0, avoid=None, tries=4000):
    """Random surface points, area-uniform, at least min_gap studs apart."""
    pts = []
    for _ in range(tries):
        if len(pts) >= n:
            break
        u, t = rng.random(), rng.uniform(*t_range)
        if rng.random() > E.profile(t)[0] / (E.WIDTH / 2):
            continue
        if avoid and avoid(u, t):
            continue
        p = surf(u, t)
        if all(np.linalg.norm(p - q[2]) >= min_gap for q in pts):
            pts.append((u, t, p))
    return [(u, t) for u, t, _ in pts]


def ring_band(center_t, half_width):
    """Mask of a band whose centre line is the profile parameter array/number center_t (studs wide)."""
    d = np.abs(T - center_t) * (math.pi * E.HEIGHT / 2) * np.maximum(np.sin(PH), 0.3)
    return 1 - smooth(half_width - AA, half_width + AA, d)


def fill(c):
    return np.broadcast_to(c, (H, W, 3)).copy()


def mix(img, color, mask):
    return img + (color - img) * mask[..., None]


# ---------- the five looks ----------
def paint_companion(t):
    blue, lime = rgb(t["accents"][0]), rgb(t["accents"][1])
    img = fill(rgb(t["base"]))
    ribbon_t = 0.285 + 0.022 * np.sin(6 * ANG)
    img = mix(img, rgb("#FFFFFF"), ring_band(ribbon_t, 0.072) * 0.9)
    img = mix(img, lime, ring_band(ribbon_t, 0.052))
    rng = np.random.default_rng(21)
    pts = scatter(15, rng, (0.40, 0.93), 0.27,
                  avoid=lambda u, tt: abs(tt - E.seam_t(u)) < 0.0)
    for i, (u, tt) in enumerate(pts):
        dot(img, u, tt, 0.078 + 0.035 * ((i * 37) % 5) / 4, blue)
    for u, tt in scatter(7, rng, (0.07, 0.19), 0.2):
        dot(img, u, tt, 0.055, blue)
    return img


def paint_toy(t):
    teal, coral, white = (rgb(c) for c in t["accents"])
    img = fill(rgb(t["base"]))
    for centre, phase, hw in ((0.33, 0.0, 0.050), (0.745, math.pi, 0.045)):
        line = centre + 0.055 * np.sin(4 * ANG + phase)
        img = mix(img, teal, ring_band(line, hw))
    for k in range(8):                      # belly row: coral, white, coral ...
        u = (k + 0.5) / 8
        tt = 0.535 - 0.05 * math.sin(4 * 2 * math.pi * (u - E.FRONT_U)) * 0.4
        if k % 2 == 0:
            dot(img, u, tt, 0.088, coral)
            dot(img, u - 0.006, tt + 0.012, 0.03, mix_c(coral, white, 0.55), 0.9)
        else:
            dot(img, u, tt, 0.045, white)
    for k in range(6):
        dot(img, (k + 0.25) / 6, 0.90, 0.036, white)
        dot(img, (k + 0.75) / 6, 0.145, 0.05, coral if k % 2 else white)
    return img


def mix_c(a, b, f):
    return a + (b - a) * f


def paint_material(t):
    base, light, deep = rgb(t["base"]), rgb(t["light"]), rgb(t["deep"])
    teal, blue = rgb(t["accents"][0]), rgb(t["accents"][1])
    warp = fbm(1.6, 4)
    cloud = fbm(2.6, 4, off=13.0)
    img = fill(base)
    img = mix(img, light, smooth(0.45, 0.8, cloud) * 0.55)
    img = mix(img, deep, smooth(0.55, 0.2, cloud) * 0.55)
    # pearly sheen: slow pink/mint drift
    img = mix(img, rgb("#FFD9EC"), smooth(0.4, 0.8, fbm(1.1, 2, off=31.0)) * 0.30)
    img = mix(img, rgb("#CFF6EE"), smooth(0.45, 0.85, fbm(1.3, 2, off=57.0)) * 0.30)

    def veins(freq, off, width):
        f = np.sin(np.pi * (warp * freq + Z * 2.1 + X * 1.3 + off + 0.9 * fbm(3.4, 3, off=off)))
        return 1 - smooth(0.0, width, np.abs(f))

    img = mix(img, teal, veins(5.0, 0.0, 0.26) * 0.95)
    img = mix(img, blue, veins(3.6, 1.7, 0.19) * 0.9)
    img = mix(img, rgb("#FFFFFF"), veins(7.0, 4.1, 0.06) * 0.8)
    img = mix(img, rgb("#FFE9A8"), veins(4.4, 2.9, 0.06) * 0.9)   # thin gold thread
    return img


def paint_hue(t):
    cols = [rgb(c) for c in t["accents"]]
    n = len(cols)
    s = (U * 2 + T * 1.55 + 0.045 * np.sin(2 * np.pi * 3 * T + 4 * ANG)) % 1.0 * n
    k = np.floor(s).astype(int) % n
    f = s - np.floor(s)
    pal = np.stack(cols)
    a, b = pal[k], pal[(k + 1) % n]
    edge = smooth(0.90, 1.0, f)
    img = a + (b - a) * edge[..., None]
    # glossy candy highlight down the middle of each ribbon and a white pinstripe on each join
    img = mix(img, rgb("#FFFFFF"), (1 - smooth(0.0, 0.22, np.abs(f - 0.42))) * 0.22)
    pin = 1 - smooth(0.018, 0.05, np.minimum(np.abs(f - 0.95), np.abs(f + 0.05)))
    img = mix(img, rgb("#FFFFFF"), pin * 0.95)
    return img


def paint_feature(t):
    base, deep, light = rgb(t["base"]), rgb(t["deep"]), rgb(t["light"])
    mint, white, lav = (rgb(c) for c in t["accents"])
    img = fill(base)
    img = mix(img, deep, smooth(0.50, 0.05, T) * 0.9)
    img = mix(img, light, smooth(0.62, 1.0, T) * 0.85)
    neb = fbm(2.2, 4, off=3.0)
    img = mix(img, rgb("#B06AD9"), smooth(0.5, 0.8, neb) * 0.55)
    img = mix(img, rgb("#4A86C9"), smooth(0.55, 0.85, fbm(1.8, 3, off=40.0)) * 0.30)
    rng = np.random.default_rng(5)
    for u, tt in scatter(520, rng, (0.03, 0.97)):                     # glitter
        c = (white, mint, lav)[rng.integers(3)]
        dot(img, u, tt, rng.uniform(0.006, 0.014), c, rng.uniform(0.6, 1.0), soft=0.003)
    stars = scatter(26, rng, (0.10, 0.90), 0.20)
    for i, (u, tt) in enumerate(stars):
        big = i % 3 == 0
        r = 0.135 if big else rng.uniform(0.06, 0.09)
        c = mint if i % 2 == 0 else white
        dot(img, u, tt, r * 0.55, c, 0.28, soft=r * 0.5)                 # soft halo
        sparkle(img, u, tt, r, c)
        sparkle(img, u, tt, r * 0.45, white, 0.9)
    return img


def paint_stat(t):
    """Cream shell, a gold belt under the seam set with six stat stones (Heart faces the front)."""
    stones = [rgb(c) for c in t["accents"]]
    gold, lip, glint, ink = rgb(t["gold"]), rgb(t["goldLip"]), rgb(t["goldLight"]), rgb(t["ink"])
    white = rgb("#FFFFFF")
    img = fill(rgb(t["base"]))
    img = mix(img, rgb("#FFE2B8"), smooth(0.30, 0.02, T) * 0.55)          # warm peach foot
    belt = 0.365
    per_t = math.pi * E.HEIGHT / 2 * math.sin(math.pi * belt)            # studs per unit t at the belt
    per_u = 2 * math.pi * E.profile(belt)[0]                             # studs per unit u at the belt
    img = mix(img, ink, ring_band(belt, 0.058))                           # ink keyline
    img = mix(img, lip, ring_band(belt, 0.046))
    img = mix(img, gold, ring_band(belt + 0.004, 0.036))
    img = mix(img, glint, ring_band(belt + 0.013, 0.007) * 0.85)
    n = len(stones)
    for k, c in enumerate(stones):
        u = (E.FRONT_U + k / n) % 1.0
        dot(img, u, belt, 0.142, ink)                                     # keyline
        dot(img, u, belt, 0.128, lip)                                     # gold setting
        dot(img, u, belt + 0.006 / per_t, 0.118, gold)
        dot(img, u, belt, 0.096, ink)
        dot(img, u, belt, 0.084, c * 0.72)                                # stone shade (lower right)
        dot(img, u - 0.010 / per_u, belt + 0.012 / per_t, 0.074, c)       # stone face
        dot(img, u - 0.030 / per_u, belt + 0.034 / per_t, 0.026, white, 0.92)   # glint
        dot(img, u + 0.030 / per_u, belt - 0.034 / per_t, 0.012, mix_c(c, white, 0.6), 0.8)
        # gold rivet between stones
        dot(img, (u + 0.5 / n) % 1.0, belt, 0.030, lip)
        dot(img, (u + 0.5 / n) % 1.0, belt + 0.004 / per_t, 0.020, glint)
    # crown: six small stone dots, each opposite its belt stone, and tiny gold sparkles between
    for k, c in enumerate(stones):
        u = (E.FRONT_U + (k + 3.5) / n) % 1.0
        dot(img, u, 0.775, 0.050, ink)
        dot(img, u, 0.775, 0.040, c)
        dot(img, u - 0.004, 0.783, 0.012, white, 0.9)
        sparkle(img, (E.FRONT_U + (k + 3.0) / n) % 1.0, 0.685, 0.050, gold)
    # foot: a ring of small gold dots
    for k in range(n):
        dot(img, (E.FRONT_U + (k + 0.5) / n) % 1.0, 0.185, 0.034, lip)
        dot(img, (E.FRONT_U + (k + 0.5) / n) % 1.0, 0.189, 0.024, gold)
    return img


# ---------- helpers for the item-egg looks (2026-12-02) ----------
def local(u, t, reach):
    """Texels near surface point (u, t) with their tangent-plane coordinates (a = east, b = north, studs)."""
    sl, cols = window(u, t, reach)
    c = surf(u, t)
    dx, dy = E.direction(u)
    nr, nz = E.profile_normal(t)
    px, py, pz = X[sl][:, cols] - c[0], Y[sl][:, cols] - c[1], Z[sl][:, cols] - c[2]
    a = px * -dy + py * dx
    b = px * -nz * dx + py * -nz * dy + pz * nr
    return sl, cols, a, b


def _rot(a, b, rot):
    cs, sn = math.cos(rot), math.sin(rot)
    return a * cs + b * sn, -a * sn + b * cs


def ldot(img, u, t, da, db, radius, color, alpha=1.0, soft=AA):
    """Dot at tangent-plane offset (da, db) from (u, t)."""
    sl, cols, a, b = local(u, t, math.hypot(da, db) + radius + soft)
    d = np.hypot(a - da, b - db)
    blend(img, sl, cols, (1 - smooth(radius - soft, radius + soft, d)) * alpha, color)


def rrect(img, u, t, hw, hh, r, color, rot=0.0, alpha=1.0, da=0.0, db=0.0):
    """Rounded rectangle (half sizes hw x hh, corner r) in the tangent plane, rotated by rot."""
    sl, cols, a, b = local(u, t, math.hypot(hw, hh) + math.hypot(da, db) + AA)
    a, b = _rot(a - da, b - db, rot)
    qx, qy = np.abs(a) - hw + r, np.abs(b) - hh + r
    d = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r
    blend(img, sl, cols, (1 - smooth(-AA, AA, d)) * alpha, color)


def stamp(img, u, t, size, bitmap, color, rot=0.0, alpha=1.0):
    """Stamp a square coverage bitmap (rows top to bottom, 0..1), `size` studs across."""
    sl, cols, a, b = local(u, t, size * 0.75)
    a, b = _rot(a, b, rot)
    n = bitmap.shape[0]
    ix = np.floor((a / size + 0.5) * n).astype(int)
    iy = np.floor((0.5 - b / size) * n).astype(int)
    ok = (ix >= 0) & (ix < n) & (iy >= 0) & (iy < n)
    m = np.where(ok, bitmap[np.clip(iy, 0, n - 1), np.clip(ix, 0, n - 1)], 0.0)
    blend(img, sl, cols, m * alpha, color)


def pixels(rows, scale=24):
    """Crisp pixel-art coverage bitmap from strings ('#' = on), centred in a square."""
    n = max(len(rows), max(len(r) for r in rows))
    g = np.zeros((n, n))
    oy, ox = (n - len(rows)) // 2, (n - max(len(r) for r in rows)) // 2
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            g[oy + y, ox + x] = ch == "#"
    return np.kron(g, np.ones((scale, scale)))


def glyph(ch, n=256):
    """Coverage bitmap of one bold capital, centred. Only mirror-symmetric letters are used on the shells."""
    from PIL import ImageDraw, ImageFont
    font = None
    for name in ("ariblk.ttf", "arialbd.ttf", "Arial Bold.ttf", "DejaVuSans-Bold.ttf", "Helvetica.ttc"):
        try:
            font = ImageFont.truetype(name, int(n * 0.78))
            break
        except OSError:
            continue
    if font is None:
        font = ImageFont.load_default(int(n * 0.78))
    im = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = d.textbbox((0, 0), ch, font=font)
    d.text(((n - (x1 - x0)) / 2 - x0, (n - (y1 - y0)) / 2 - y0), ch, fill=255, font=font)
    return np.asarray(im, dtype=float) / 255.0


_ts = np.linspace(0, 1, 2001)
_pr = np.array([E.profile(x) for x in _ts])
ARC = np.interp(T, _ts, np.concatenate([[0], np.cumsum(np.hypot(np.diff(_pr[:, 0]), np.diff(_pr[:, 1])))]))  # studs from the foot


def udist(u):
    """Sideways distance in studs from the meridian u (along the ring at each texel's height)."""
    return np.abs((U - u + 0.5) % 1.0 - 0.5) * 2 * np.pi * RAD


# ---------- the item-egg looks ----------
def paint_outfit(t):
    """Picnic gingham body, solid stitched caps, sewing buttons."""
    red, mid, white, yellow, sky = (rgb(c) for c in t["accents"])
    deep = rgb(t["deep"])
    ncol = 16
    cell = math.pi * E.WIDTH / ncol
    vs = smooth(-0.14, 0.14, np.sin(2 * np.pi * U * ncol / 2))
    hs = smooth(-0.14, 0.14, np.sin(np.pi * ARC / cell + 0.6))
    val = vs + hs
    img = fill(white)
    img = mix(img, mid, np.minimum(val, 1.0))
    img = mix(img, red, np.clip(val - 1.0, 0, 1))
    img = img * (0.965 + 0.07 * fbm(9.0, 2, off=71.0))[..., None]         # soft cloth mottling
    # caps: solid red, a cream piping edge and a dashed stitch line
    for edge, sgn in ((0.815, 1), (0.185, -1)):
        cap = smooth(-0.004, 0.004, (T - edge) * sgn)
        img = mix(img, red, cap)
        img = mix(img, white, ring_band(edge, 0.020))
        img = mix(img, deep, ring_band(edge - sgn * 0.0135, 0.004) * 0.55)
        dash = smooth(-0.2, 0.2, np.sin(2 * np.pi * U * 22))
        img = mix(img, white, ring_band(edge + sgn * 0.045, 0.011) * dash)
    # buttons: four big ones under the seam, four small ones above
    for k in range(4):
        for u, tt, r, face in (((E.FRONT_U + k / 4) % 1.0, 0.375, 0.118, yellow),
                               ((E.FRONT_U + (k + 0.5) / 4) % 1.0, 0.705, 0.078, sky)):
            dot(img, u, tt, r, deep)
            dot(img, u, tt, r * 0.88, face * 0.80)
            ldot(img, u, tt, -r * 0.05, r * 0.06, r * 0.84, face)
            ldot(img, u, tt, 0, 0, r * 0.60, face * 0.86)
            ldot(img, u, tt, -r * 0.03, r * 0.04, r * 0.56, mix_c(face, rgb("#FFFFFF"), 0.22))
            for ha, hb in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
                ldot(img, u, tt, ha * r * 0.21, hb * r * 0.21, r * 0.115, deep)
            ldot(img, u, tt, -r * 0.50, r * 0.52, r * 0.13, rgb("#FFFFFF"), 0.85)
    return img


def paint_paint(t):
    """White shell, a pink pour dripping from the crown under a small yellow cap, splats below."""
    pink, yellow, teal, violet, orange = (rgb(c) for c in t["accents"])
    white = rgb("#FFFFFF")
    img = fill(rgb(t["base"]))
    rng = np.random.default_rng(12)

    def splat(u, tt, r, c):
        for k in range(8):
            ang = k / 8 * 2 * math.pi + rng.uniform(-0.3, 0.3)
            d = r * rng.uniform(0.55, 0.95)
            ldot(img, u, tt, d * math.cos(ang), d * math.sin(ang), r * rng.uniform(0.34, 0.52), c)
        ldot(img, u, tt, 0, 0, r, c)
        for k in range(7):
            ang = rng.uniform(0, 2 * math.pi)
            d = r * rng.uniform(1.55, 2.3)
            ldot(img, u, tt, d * math.cos(ang), d * math.sin(ang), r * rng.uniform(0.10, 0.24), c)
        ldot(img, u, tt, -r * 0.35, r * 0.38, r * 0.16, white, 0.8)

    for k, (c, r) in enumerate(((teal, 0.105), (violet, 0.085), (orange, 0.10), (teal, 0.08),
                                (yellow, 0.095), (violet, 0.10))):
        splat((E.FRONT_U + 0.04 + k / 6) % 1.0, 0.30 + 0.09 * ((k * 3) % 4) / 3 - 0.02, r, c)

    def pour(base_img, c, edge0, drips, lo, hi, wlo, whi, seed):
        r2 = np.random.default_rng(seed)
        edge = edge0 + 0.022 * np.sin(3 * ANG + seed) + 0.012 * np.sin(7 * ANG + 2.0 * seed)
        m = smooth(-0.004, 0.004, T - edge)
        ends = []
        for k in range(drips):
            u = (E.FRONT_U + (k + r2.uniform(-0.22, 0.22)) / drips) % 1.0
            te = r2.uniform(lo, hi) if k else lo           # the longest drip faces the front
            w = r2.uniform(wlo, whi)
            flare = 1 + 1.3 * smooth(edge0 - 0.10, edge0 + 0.02, T)
            col = (1 - smooth(w * flare - AA, w * flare + AA, udist(u))) * smooth(te - 0.002, te + 0.002, T)
            m = np.maximum(m, col * (T < edge0 + 0.06))
            ends.append((u, te, w))
        out = mix(base_img, c, m)
        for u, te, w in ends:
            dot(out, u, te, w * 1.45, c)
            ldot(out, u, te, -w * 0.45, w * 0.5, w * 0.36, white, 0.85)
        return out

    img = pour(img, pink, 0.71, 9, 0.385, 0.60, 0.040, 0.062, 3)
    img = mix(img, white, ring_band(0.775 + 0.012 * np.sin(3 * ANG + 3), 0.010) * 0.35)   # wet glint
    img = pour(img, yellow, 0.885, 6, 0.80, 0.85, 0.030, 0.042, 8)
    # dipped foot
    foot = 0.135 + 0.018 * np.sin(5 * ANG + 1.0)
    img = mix(img, teal, smooth(0.004, -0.004, T - foot))
    return img


_HEART = ["##.##", "#####", "#####", ".###.", "..#.."]
_PAL = ["#.....#", ".#####.", "##.#.##", "#######", "#.###.#", "#.#.#.#"]
_STAR = ["..#..", "..#..", "#####", ".###.", ".#.#."]


def paint_deck(t):
    """Graphite handheld: D-pads and four-colour face buttons round the belly, neon pixel icons above."""
    grey, bred, byel, bgrn, bblu, cyan, magenta, lime = (rgb(c) for c in t["accents"])
    deep, white = rgb(t["deep"]), rgb("#FFFFFF")
    img = fill(rgb(t["base"]))
    img = mix(img, rgb("#566080"), smooth(0.45, 1.0, T) * 0.6)
    img = img * (0.97 + 0.06 * fbm(14.0, 2, off=5.0))[..., None]          # faint moulded grain
    belly = 0.335
    for k in range(3):
        u = (E.FRONT_U + k / 3) % 1.0                                     # D-pad
        for hw, hh in ((0.150, 0.062), (0.062, 0.150)):
            rrect(img, u, belly, hw, hh, 0.020, deep)
        for hw, hh in ((0.136, 0.048), (0.048, 0.136)):
            rrect(img, u, belly, hw, hh, 0.014, grey * 0.72)
        for hw, hh in ((0.130, 0.042), (0.042, 0.130)):
            rrect(img, u, belly, hw, hh, 0.012, grey, db=0.008)
        ldot(img, u, belly, 0, 0.008, 0.026, grey * 0.78)
        u = (E.FRONT_U + (k + 0.5) / 3) % 1.0                             # face buttons
        for (da, db), c in zip(((0, 0.092), (0.092, 0), (0, -0.092), (-0.092, 0)), (byel, bred, bgrn, bblu)):
            ldot(img, u, belly, da, db, 0.060, deep)
            ldot(img, u, belly, da, db, 0.049, c * 0.72)
            ldot(img, u, belly, da - 0.004, db + 0.008, 0.043, c)
            ldot(img, u, belly, da - 0.016, db + 0.022, 0.012, white, 0.85)
    # pixel rails either side of the seam
    for tt, c, n in ((0.455, cyan, 30), (0.635, magenta, 28)):
        dash = smooth(-0.15, 0.15, np.sin(2 * np.pi * U * n))
        img = mix(img, c, ring_band(tt, 0.014) * dash)
    icons = ((pixels(_HEART), magenta), (pixels(_PAL), cyan), (pixels(_STAR), byel),
             (pixels(_PAL), lime), (pixels(_HEART), bred))
    for k, (bm, c) in enumerate(icons):
        u = (E.FRONT_U + k / len(icons)) % 1.0
        stamp(img, u, 0.755, 0.235, bm, c)
    for k in range(6):                                                    # start / select pills at the foot
        rrect(img, (E.FRONT_U + (k + 0.5) / 6) % 1.0, 0.185, 0.060, 0.020, 0.020, deep, rot=0.45)
        rrect(img, (E.FRONT_U + (k + 0.5) / 6) % 1.0, 0.188, 0.054, 0.015, 0.015, grey * 0.62, rot=0.45)
    for k in range(8):                                                    # speaker grille on the crown
        dot(img, k / 8, 0.905, 0.020, deep)
    return img


def paint_toycolour(t):
    """Sky-blue shell of big bouncy balls, each its own colour with a white wave stripe."""
    cols = [rgb(c) for c in t["accents"]]
    white, deep = rgb("#FFFFFF"), rgb(t["deep"])
    img = fill(rgb(t["base"]))
    img = mix(img, rgb("#7FCBFF"), smooth(0.35, 0.9, fbm(1.5, 2, off=23.0)) * 0.5)
    rng = np.random.default_rng(44)
    balls = scatter(13, rng, (0.10, 0.92), 0.37)
    for u, tt in scatter(60, rng, (0.05, 0.96), 0.13):                    # little white bounce dots
        p = surf(u, tt)
        if all(np.linalg.norm(p - surf(bu, bt)) > 0.215 for bu, bt in balls):
            dot(img, u, tt, 0.020, white, 0.9)
    for i, (u, tt) in enumerate(balls):
        c = cols[i % len(cols)]
        r = 0.150 if i % 3 else 0.165
        rot = rng.uniform(-0.6, 0.6)
        dot(img, u, tt, r + 0.014, mix_c(deep, c * 0.5, 0.35))
        dot(img, u, tt, r, c * 0.74)
        ldot(img, u, tt, -r * 0.07, r * 0.08, r * 0.90, c)
        sl, cl, a, b = local(u, tt, r * 1.1)
        a, b = _rot(a, b, rot)
        band = 1 - smooth(r * 0.17, r * 0.17 + 2 * AA, np.abs(b - r * 0.24 * np.sin(a / r * 2.6)))
        inside = 1 - smooth(r * 0.90 - AA, r * 0.90 + AA, np.hypot(a, b))
        blend(img, sl, cl, band * inside, white)
        ldot(img, u, tt, -r * 0.42, r * 0.50, r * 0.17, white, 0.9)
    return img


def paint_name(t):
    """Leaf-green shell, two rings of tilted cream letter tiles (mirror-symmetric capitals only)."""
    tile, edge, ink, white = (rgb(c) for c in t["accents"])
    deep = rgb(t["deep"])
    img = fill(rgb(t["base"]))
    img = mix(img, rgb("#5ED9A6"), smooth(0.4, 0.85, fbm(1.7, 2, off=88.0)) * 0.45)
    rng = np.random.default_rng(9)
    for tt, n in ((0.215, 26), (0.895, 14)):                              # dotted name lines
        img = mix(img, white, ring_band(tt, 0.012) * smooth(-0.1, 0.1, np.sin(2 * np.pi * U * n)) * 0.9)
    rows = ((0.375, "AOMUXYH", 0.135, 0.0), (0.745, "VWTIY", 0.112, 0.1))
    for tt, letters, h, shift in rows:
        for k, ch in enumerate(letters):
            u = (E.FRONT_U + (k + shift) / len(letters)) % 1.0
            rot = (0.16 if k % 2 else -0.13) + rng.uniform(-0.05, 0.05)
            t2 = tt + (0.012 if k % 2 else -0.010)
            rrect(img, u, t2, h + 0.016, h + 0.016, 0.040, deep, rot)                       # keyline
            rrect(img, u, t2, h, h, 0.030, edge, rot)                                       # tile side
            rrect(img, u, t2, h * 0.93, h * 0.93, 0.026, tile, rot, da=-0.006, db=0.010)    # tile face
            stamp(img, u, t2, h * 1.9, glyph(ch), ink, rot)
    return img


PAINT = {"companion": paint_companion, "toy": paint_toy, "material": paint_material,
         "hue": paint_hue, "feature": paint_feature, "stat": paint_stat,
         "outfit": paint_outfit, "paint": paint_paint, "deck": paint_deck, "toycolour": paint_toycolour,
         "name": paint_name}


def finish(img, t, seam=True):
    """Shared finish: baked top light / bottom shade (spin-invariant), crack line, inner strip.
    seam=False (onboarding v2, beta 36: "the zigzag crack ... should only appear once it's opening"): the same map with
    no zig-zag, for the first Bear's egg until the pop (the shells split along the meshes' own seam)."""
    deep, light = rgb(t["deep"]), rgb(t["light"])
    img = mix(img, rgb("#FFFFFF"), smooth(0.55, 1.0, T) * 0.16)
    shade = smooth(0.42, 0.0, T)
    img = img * (1 - 0.16 * shade[..., None])
    img = mix(img, deep, shade * 0.18)
    # crack: a fine dark zig-zag with a bright lip above it, so it reads at 120 px
    if seam:
        ph = (U * E.TEETH) % 1.0
        line = E.SEAM_T - E.SEAM_AMP_T * (1 - 2 * np.abs(ph * 2 - 1))
        d = (T - line) * (math.pi * E.HEIGHT / 2) * np.sin(PH)
        dark = img * 0.42 + deep * 0.12
        img = mix(img, light, (1 - smooth(0.004, 0.012, np.abs(d - 0.022))) * 0.6)
        img = mix(img, dark, (1 - smooth(0.008, 0.014, np.abs(d))) * 0.9)
    # inside of the shell and the cut rim
    inner = rgb(t["inner"])
    strip = fill(inner)
    f = np.clip((V - E.UV_INNER_V[0]) / (E.UV_INNER_V[1] - E.UV_INNER_V[0]), 0, 1)
    strip = mix(strip, mix_c(inner, deep, 0.45), (1 - f) * 0.8)
    strip = mix(strip, mix_c(inner, rgb("#FFFFFF"), 0.6), smooth(0.054, 0.058, V))
    return np.where((V < 0.075)[..., None], strip, img)


def save(img, path, size=SIZE):
    arr = (np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)
    im = Image.fromarray(arr, "RGB")
    if im.size != (size, size):
        im = im.resize((size, size), Image.LANCZOS)
    im.save(path, optimize=True)
    print("wrote", path.relative_to(REPO), im.size)


def build_eggs(only=None):
    for tid in only or (E.ORDER + E.EXTRA):
        t = E.TYPES[tid]
        save(finish(PAINT[tid](t), t), OUT / f"egg-{tid}-color.png")
    if only:
        return
    # Shared RoughnessMap: glossy toy plastic outside, chalky inside.
    v = 1.0 - (np.arange(256) + 0.5) / 256
    col = np.where(v < 0.075, 0.78, 0.27)
    rough = np.repeat(col[:, None], 256, axis=1)
    Image.fromarray((rough * 255 + 0.5).astype(np.uint8), "L").convert("RGB").save(OUT / "egg-roughness.png")
    print("wrote", (OUT / "egg-roughness.png").relative_to(REPO))


def build_star():
    S = E.STAR
    n = 512 * SS
    c = (np.arange(n) + 0.5) / n
    uu, vv = np.meshgrid(c, 1 - c)
    px, pz = (uu - 0.5) * S["uvSpan"], (vv - 0.5) * S["uvSpan"]
    rho = np.hypot(px, pz)
    ang = np.arctan2(px, pz)                        # 0 = up, clockwise positive
    step = 2 * np.pi / 5
    tip = np.round(ang / step)
    rel = ang - tip * step                          # -36deg .. +36deg about the nearest tip
    side = np.where(rel >= 0, 1.0, -1.0)
    a = np.abs(rel)
    R, r = S["outerRadius"] * S["paintScale"], S["innerRadius"] * S["paintScale"]
    qx, qy = rho * np.cos(a), rho * np.sin(a)
    vx, vy = r * math.cos(step / 2) - R, r * math.sin(step / 2)
    dist = (vx * qy - vy * (qx - R)) / math.hypot(vx, vy)    # > 0 inside
    # facet brightness: each facet leans away from its tip ridge
    facing = tip * step + side * math.radians(78)
    light_dir = math.radians(-40)
    lam = 0.5 + 0.5 * np.cos(facing - light_dir)
    lam = lam * 0.82 + 0.18 * (0.5 - 0.5 * (px * 0.7 - pz * 0.7) / S["outerRadius"])
    ramp = [(0.0, rgb(S["deep"])), (0.38, rgb(S["mid"])), (0.72, rgb(S["gold"])), (1.0, rgb(S["light"]))]
    img = np.zeros((n, n, 3))
    for (x0, c0), (x1, c1) in zip(ramp, ramp[1:]):
        f = np.clip((lam - x0) / (x1 - x0), 0, 1)[..., None]
        img = np.where((lam >= x0)[..., None], c0 + (c1 - c0) * f, img)
    # soft ridges: a light line on every tip ridge, a slightly darker one in every valley
    ridge = 1 - smooth(0.0, 0.03, rho * np.sin(a))
    img = mix(img, rgb("#FFF6D0"), ridge * 0.55 * smooth(0.02, 0.12, rho))
    valley = 1 - smooth(0.0, 0.02, rho * np.sin(step / 2 - a))
    img = mix(img, rgb(S["deep"]), valley * 0.35)
    # bevel band just inside the edge: lit on the upper left, shaded on the lower right
    band = 1 - smooth(0.035, 0.06, dist)
    lit = 0.5 - 0.5 * (px * 0.7 - pz * 0.7) / S["outerRadius"]
    img = mix(img, rgb("#FFF3C4"), band * np.clip(lit, 0, 1) * 0.75)
    img = mix(img, rgb(S["deep"]), band * np.clip(1 - lit, 0, 1) * 0.55)
    img = mix(img, rgb(S["edge"]), 1 - smooth(-0.004, 0.004, dist))
    save(img, OUT / "star-color.png", 512)
    Image.new("RGB", (64, 64), (int(S["roughness"] * 255),) * 3).save(OUT / "star-roughness.png")
    print("wrote", (OUT / "star-roughness.png").relative_to(REPO))


if __name__ == "__main__":
    # `python scripts/build_egg_textures.py stat` paints only the named egg maps.
    # `python scripts/build_egg_textures.py noseam [type ...]` paints egg-<type>-color-noseam.png: the same art without
    # the zig-zag. Beta 36: the first Bear's egg before it opens (companion). Beta (63) row 3, Spencer: "When the egg is
    # hatching on the hatch egg screen it shouldn't show the zigzag thing in on the egg texture, just the crack growing
    # from the new hatch anim": every type's hatching shell (HatchDisplayScene, EggModels.Types[*].hatchMap).
    wanted = [a for a in sys.argv[1:] if a in PAINT]
    if "noseam" in sys.argv[1:]:
        for tid in wanted or (E.ORDER + E.EXTRA):
            t = E.TYPES[tid]
            save(finish(PAINT[tid](t), t, seam=False), OUT / f"egg-{tid}-color-noseam.png")
    elif wanted:
        build_eggs(wanted)
    else:
        build_eggs()
        build_star()
