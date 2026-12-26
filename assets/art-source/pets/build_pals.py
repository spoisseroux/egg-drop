"""Six new pals (2026-12-26, Fable as Astra), built to the Bear's piece and anchor structure, on build_bunny.py's pattern.

Run headless from the repo root, one pal per run (they can run side by side). It opens the Bear v2 candidate, edits it
in memory and saves a NEW file; no Bear or Bunny file is ever written:
  blender -b assets/art-source/pets/pet-bear-v2-cute.blend --python assets/art-source/pets/build_pals.py -- kitten
Species: puppy kitten fox fawn axolotl dragon   (dormant saved ids: puddle wick orbit bloom_pip foxfire_wick eclipse_orbit)

Writes, next to this file:
  pet-<species>.blend                       the pal, with every Bear anchor and the Bear's wearables for fit checks
  <species>-rig-proposal.lua                rig data in BunnyRigDefinition's shape (a proposal; not wired into src/)
  pals-export/<species>.fbx                 one mesh per piece, named <Species>__<Role>, same FBX settings as bunny.fbx
  pals-export/<species>-export-manifest.json
  pals-export/pals-textures/pal-eye.png, pal-mouth.png, pal-blush.png   shared by all six (the Bunny's face, pixel for pixel)
and artifacts/pals-2026-12-26/reports/<species>-report.json (triangles, cute-rule measures, wearable fit).

Original geometry only, built by this script. No generated or imported models, no AI images.

Shared with the Bear (unchanged meshes): Body, HandL, HandR, FootL, FootR, CharmDot.
Same on every pal (the Bunny's recipe): Head (through the Bear v2 head's vertices, so hats keep their fit), EyeL, EyeR,
BlushL, BlushR, Nose, Mouth ("w"), Muzzle (the low snout pad).
The species lives in exactly five meshes: EarL, EarR (primary colour), EarInnerL, EarInnerR, Tail (secondary colour).
Horns, antlers, gill fringes and wings are modelled INTO those meshes; there are no new piece roles.
Blender pet-local axes: front -Y, up +Z, L = -X, paws at z = 0, 1 unit = 1 stud at garden size.
"""
import bpy, bmesh, math, os, json, re, sys
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

SPECIES = sys.argv[sys.argv.index("--") + 1].lower() if "--" in sys.argv else ""
INFO = {   # species: (dormant saved id, tier, pal name, favourite stat, description)
    "puppy":   ("puddle",        "Common",    "Puppy",   "Heart",  "Wags first. Works out why later."),
    "kitten":  ("wick",          "Common",    "Kitten",  "Speed",  "Naps in sunbeams. Zooms at midnight. No notes."),
    "fox":     ("orbit",         "Uncommon",  "Fox",     "Smarts", "Knows a shortcut. It is longer, but much more fun."),
    "fawn":    ("bloom_pip",     "Uncommon",  "Fawn",    "Jump",   "All legs and wonder. Bows to every flower."),
    "axolotl": ("foxfire_wick",  "Rare",      "Axolotl", "Energy", "Smiles at everything. Everything smiles back."),
    "dragon":  ("eclipse_orbit", "Legendary", "Dragon",  "Power",  "Tiny wings, big plans. Breathes warm air, not fire."),
}
assert SPECIES in INFO, "usage: ... --python build_pals.py -- <%s>" % "|".join(INFO)
SAVED_ID, TIER, PAL_NAME, STAT, DESCRIPTION = INFO[SPECIES]
assert len(DESCRIPTION) <= 60, len(DESCRIPTION)
CAP = SPECIES.capitalize(); PET = "Pet" + CAP; LOW = "pet" + CAP

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
OUT_BLEND = os.path.join(HERE, "pet-%s.blend" % SPECIES)
EXPORT = os.path.join(HERE, "pals-export"); TEX = os.path.join(EXPORT, "pals-textures")
REPORT_DIR = os.path.join(REPO, "artifacts", "pals-2026-12-26", "reports")
for d in (EXPORT, TEX, REPORT_DIR): os.makedirs(d, exist_ok=True)
assert os.path.basename(bpy.data.filepath) == "pet-bear-v2-cute.blend", "open pet-bear-v2-cute.blend"
D = bpy.data.objects

# ---------- the shared face (CUTE-DESIGN-RULES.md; the Bunny's approved numbers) ----------
HEAD_SEG, HEAD_RINGS = 24, 12
EYE_X, EYE_Z, EYE_W, EYE_H = .232, .945, .158, .200
BLUSH_X, BLUSH_Z, BLUSH_RX, BLUSH_RZ = .335, .845, .087, .051
PAD_Z, PAD_RX, PAD_RZ, PAD_OUT = .842, .105, .068, .028
NOSE_Z, NOSE_R = .872, (.030, .018, .021)
if SPECIES == "puppy": PAD_RX, PAD_RZ, NOSE_R = .118, .074, (.033, .019, .023)      # a touch more snout; still under the F2/F4 caps
MOUTH_TOP, MOUTH_HALF_W, MOUTH_DIP, MOUTH_INK_R = NOSE_Z - .026, .038, .020, .0045
MOUTH_MX, MOUTH_Z0, MOUTH_Z1 = .05, .806, .856
EYE_LIFT, BLUSH_LIFT = .010, .006          # a little prouder than the first Bunny build, so the glance never sinks an eye (beta 16 B4)
# Signature colours (2026-12-26): each pal hatches in its own two-colour palette; players can still repaint. Soft plush
# pastels, six different hues, the Legendary the richest. NEUTRAL is the Bear/Bunny undyed pair (kept for the neutral row).
SIGNATURE = {"puppy": ("#FFE29A", "#C4906E"), "kitten": ("#CDC4F2", "#FFF1DE"), "fox": ("#FFB08A", "#FFF4E4"),
             "fawn": ("#C4E6B4", "#FFD2AC"), "axolotl": ("#FFC6D8", "#F487A8"), "dragon": ("#7FA9F2", "#FFD166")}
NEUTRAL = ("#FFFFFF", "#A8A5AE")
PRIMARY, SECONDARY = SIGNATURE[SPECIES]
EYE_HEX, NOSE_HEX, BLUSH_HEX, INK_HEX = "#2B1A20", "#F58CA5", "#FFB0BC", "#5A2F33"
ROUGH = .5
DT = 1 / 80

def lin(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((v / 12.92) if v <= .04045 else ((v + .055) / 1.055) ** 2.4) for v in c) + (1.0,)
def srgb(h): h = h.lstrip("#"); return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]

# ---------- the file becomes the pal: same structure, new prefix ----------
root = D["PetBear"]; ROOT_HOME = root.location.copy(); root.location = (0, 0, 0)
for o in D:
    if o.name.startswith("PetBear"): o.name = PET + o.name[7:]
for c in bpy.data.collections: c.name = c.name.replace("PetBear", PET)
for m in bpy.data.materials:
    if m.name in ("petBear__body", "petBear__secondary"): m.name = m.name.replace("petBear", LOW)
bpy.context.view_layer.update()
P = PET + "__"
obj = lambda n: D[P + n]
anchor = lambda n: D[P + "Anchor_" + n]
COLL = bpy.data.collections["EggDrop_" + PET]
M_BODY, M_SEC = bpy.data.materials[LOW + "__body"], bpy.data.materials[LOW + "__secondary"]

def world(o):
    m = o.matrix_parent_inverse @ o.matrix_basis
    return (world(o.parent) @ m) if o.parent else o.matrix_basis.copy()
def wverts(o): mw = world(o); return [mw @ v.co for v in o.data.vertices]
def world_bvh(o): return BVHTree.FromPolygons(wverts(o), [tuple(p.vertices) for p in o.data.polygons])
OPEN = []
def signed(bvhs, p):
    best = 1e9
    for b in bvhs:
        loc, nrm, _, dist = b.find_nearest(p)
        best = min(best, dist if (p - loc).dot(nrm) >= 0 or (b in OPEN and dist > .06) else -dist)
    return best
def front_hit(bvhs, x, z):
    best = None
    for b in bvhs:
        loc, nrm, _, _ = b.ray_cast(Vector((x, -5, z)), Vector((0, 1, 0)))
        if loc is not None and (best is None or loc.y < best[0].y): best = (loc, nrm)
    return best
def apos(n): return world(anchor(n)).translation.copy()

# ---------- record the Bear v2 fit before anything moves ----------
SURFACES = ("Head", "Body", "EarL", "EarR", "HandL", "HandR", "FootL", "FootR", "Muzzle", "Tail")
WEAR = [o for c in (PET + "_Wearables", PET + "_FeatureHorns", PET + "_FeatureWings") for o in bpy.data.collections[c].objects if o.type == "MESH"]
def slot_of(o): return o.get("slot") or {"horns": "Horns", "wings": "Back"}.get(o.get("feature"), "")
def surfaces_for(o):
    s = slot_of(o)
    if s in ("EarPiercing", "Earring"): return ("EarL", "EarR")
    if s in ("Mouth", "Nose"): return ("Head", "Muzzle")
    if s == "Tail": return ("Body",)
    return ("Head", "Body", "HandL", "HandR", "FootL", "FootR", "Muzzle")
def fit_now(open_pad=False):
    bv = {n: world_bvh(obj(n)) for n in SURFACES}
    if open_pad: OPEN.append(bv["Muzzle"])
    return {o.name: [signed([bv[n] for n in surfaces_for(o)], p) for p in wverts(o)] for o in WEAR}
old_fit = fit_now()
old_head, old_muzzle = world_bvh(obj("Head")), world_bvh(obj("Muzzle"))
old_head_verts = wverts(obj("Head"))
old_anchor = {a.name[len(P) + 7:]: world(a).translation.copy() for a in D if a.name.startswith(P + "Anchor_")}
old_rot = {a.name[len(P) + 7:]: a.rotation_euler.copy() for a in D if a.name.startswith(P + "Anchor_")}

# ---------- helpers (build_bunny.py's) ----------
def new_piece(name, bm, mat, parent, props, uv_fn=None, v=.05):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    layer = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        f.smooth = True
        for l in f.loops: l[layer].uv = uv_fn(l.vert.co) if uv_fn else (.5, v)
    bmesh.ops.transform(bm, verts=bm.verts, matrix=world(parent).inverted())
    me = bpy.data.meshes.new(P + name); bm.to_mesh(me); bm.free(); me.materials.append(mat)
    o = D.get(P + name)
    if o: o.data = me
    else:
        o = D.new(P + name, me); COLL.objects.link(o)
    o.parent = parent; o.matrix_parent_inverse = Matrix.Identity(4); o.matrix_basis = Matrix.Identity(4)
    for k, val in props.items(): o[k] = val
    o.hide_render = False
    return o

def oval_patch(bvhs, x0, z0, rx, rz, lift, rings, seg):
    bm = bmesh.new()
    def vert(x, z, k):
        p, n = front_hit(bvhs, x, z); out = Vector((0, -1, 0)).lerp(n, .6).normalized()
        return bm.verts.new(p + out * lift(k))
    centre = vert(x0, z0, 0); loops = []
    for i in range(1, rings + 1):
        k = i / rings
        loops.append([vert(x0 + rx * k * math.cos(2 * math.pi * j / seg), z0 + rz * k * math.sin(2 * math.pi * j / seg), k) for j in range(seg)])
    for j in range(seg): bm.faces.new((centre, loops[0][j], loops[0][(j + 1) % seg]))
    for a, b in zip(loops, loops[1:]):
        for j in range(seg): bm.faces.new((a[j], a[(j + 1) % seg], b[(j + 1) % seg], b[j]))
    return bm

def ball(seg, rings, vert_fn, bm=None):
    bm = bm or bmesh.new()
    top = bm.verts.new(vert_fn(Vector((0, 0, 1)))); bot = bm.verts.new(vert_fn(Vector((0, 0, -1)))); loops = []
    for i in range(1, rings):
        phi = math.pi * i / rings
        loops.append([bm.verts.new(vert_fn(Vector((math.sin(phi) * math.cos(2 * math.pi * j / seg), math.sin(phi) * math.sin(2 * math.pi * j / seg), math.cos(phi))))) for j in range(seg)])
    for j in range(seg):
        bm.faces.new((top, loops[0][j], loops[0][(j + 1) % seg])); bm.faces.new((bot, loops[-1][(j + 1) % seg], loops[-1][j]))
    for a, b in zip(loops, loops[1:]):
        for j in range(seg): bm.faces.new((a[j], b[j], b[(j + 1) % seg], a[(j + 1) % seg]))
    return bm

def image(name, px, filename):
    """Shared texture: written under a per-species temp name, then moved into place (safe when pals build side by side)."""
    h, w, _ = px.shape
    im = bpy.data.images.new(name, w, h, alpha=True)
    tmp = os.path.join(TEX, "_%s-%s" % (SPECIES, filename)); final = os.path.join(TEX, filename)
    im.pixels.foreach_set(px.astype(np.float32).ravel()); im.filepath_raw = tmp; im.file_format = "PNG"; im.save(); im.pack()
    os.replace(tmp, final); im.filepath_raw = final
    return im

def textured(name, img, base_hex=None, rough=.6, emit=0.0, alpha=False, closest=False):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; bsdf = next(nd for nd in nt.nodes if nd.type == "BSDF_PRINCIPLED")
    tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = img; tx.extension = "EXTEND"
    if closest: tx.interpolation = "Closest"
    if base_hex: bsdf.inputs["Base Color"].default_value = lin(base_hex)
    else: nt.links.new(tx.outputs["Color"], bsdf.inputs["Base Color"])
    if emit:
        nt.links.new(tx.outputs["Color"], bsdf.inputs["Emission Color"]); bsdf.inputs["Emission Strength"].default_value = emit
    if alpha:
        nt.links.new(tx.outputs["Alpha"], bsdf.inputs["Alpha"])
        try: m.surface_render_method = "BLENDED"
        except Exception: pass
    bsdf.inputs["Roughness"].default_value = rough
    return m

def plain(name, hexcol, rough):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = next(nd for nd in m.node_tree.nodes if nd.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = lin(hexcol); b.inputs["Roughness"].default_value = rough
    return m

# ---------- 1. head: cast onto the Bear head's surface so every hat still fits (identical to the Bunny's) ----------
def smooth_target(o, levels=2, passes=4):
    tmp = D.new("tmp_target", o.data.copy()); bpy.context.scene.collection.objects.link(tmp)
    tmp.matrix_world = world(o)
    md = tmp.modifiers.new("s", "SUBSURF"); md.levels = md.render_levels = levels
    want = [v.co.copy() for v in tmp.data.vertices]
    def smoothed():
        bpy.context.view_layer.update()
        ev = tmp.evaluated_get(bpy.context.evaluated_depsgraph_get()); me = ev.to_mesh()
        out = [v.co.copy() for v in me.vertices], [tuple(p.vertices) for p in me.polygons]; ev.to_mesh_clear(); return out
    for _ in range(passes):
        pts, _polys = smoothed()
        for v, w, got in zip(tmp.data.vertices, want, pts): v.co += w - got
        tmp.data.update()
    pts, polys = smoothed(); mw = tmp.matrix_world.copy()
    miss = max((w - got).length for w, got in zip(want, pts)); assert miss < .002, miss
    D.remove(tmp)
    return BVHTree.FromPolygons([mw @ q for q in pts], polys)
lo = Vector([min(p[i] for p in old_head_verts) for i in range(3)]); hi = Vector([max(p[i] for p in old_head_verts) for i in range(3)])
HC, HE = (lo + hi) / 2, (hi - lo) / 2
target = smooth_target(obj("Head"))
def head_vert(d):
    d = Vector((HE.x * d.x, HE.y * d.y, HE.z * d.z)).normalized()
    loc, _, _, _ = target.ray_cast(HC, d)
    return HC + (loc - HC)
new_piece("Head", ball(HEAD_SEG, HEAD_RINGS, head_vert), M_BODY, anchor("Head"), {"role": "Head", "channel": "Head"}, v=.9)
head = world_bvh(obj("Head"))

# ---------- 2. eyes ----------
S = 4; n_px = 128 * S
yy, xx = np.mgrid[0:n_px, 0:n_px]; u = (xx + .5) / n_px - .5; v = (yy + .5) / n_px - .5
tex = np.zeros((n_px, n_px, 4)); tex[..., :3] = srgb(EYE_HEX); tex[..., 3] = 1
for cu, cv, r in ((-.14, .19, .19), (.15, -.21, .085)):
    tex[((u - cu) / r) ** 2 + ((v - cv) / (r * 1.08 * EYE_W / EYE_H)) ** 2 <= 1, :3] = 1
M_EYE = textured(LOW + "__eye", image(LOW + "EyeTex", tex.reshape(128, S, 128, S, 4).mean(axis=(1, 3)), "pal-eye.png"), rough=.6, emit=.35)
for sx, tag in ((-1, "L"), (1, "R")):
    x0 = sx * EYE_X
    bm = oval_patch([head], x0, EYE_Z, EYE_W / 2, EYE_H / 2, lambda k: EYE_LIFT + .018 * (1 - k * k), 2, 24)
    new_piece("Eye" + tag, bm, M_EYE, anchor("Head"), {"role": "Eye" + tag, "channel": "Head"}, lambda co, x0=x0: (.5 + (co.x - x0) / EYE_W, .5 + (co.z - EYE_Z) / EYE_H))

# ---------- 3. blush ----------
n_px = 64 * S; yy, xx = np.mgrid[0:n_px, 0:n_px]; r = np.hypot((xx + .5) / n_px - .5, (yy + .5) / n_px - .5) * 2
t = np.clip((1 - r) / .45, 0, 1); a = t * t * (3 - 2 * t)
tex = np.zeros((n_px, n_px, 4)); tex[..., :3] = srgb(BLUSH_HEX); tex[..., 3] = a * .95
M_BLUSH = textured(LOW + "__blush", image(LOW + "BlushTex", tex.reshape(64, S, 64, S, 4).mean(axis=(1, 3)), "pal-blush.png"), BLUSH_HEX, .8, alpha=True)
for sx, tag in ((-1, "L"), (1, "R")):
    x0 = sx * BLUSH_X
    bm = oval_patch([head], x0, BLUSH_Z, BLUSH_RX, BLUSH_RZ, lambda k: BLUSH_LIFT, 2, 12)
    new_piece("Blush" + tag, bm, M_BLUSH, anchor("Head"), {"role": "Blush" + tag, "channel": "Head"},
              lambda co, x0=x0: (.5 + (co.x - x0) / (2 * BLUSH_RX), .5 + (co.z - BLUSH_Z) / (2 * BLUSH_RZ)))

# ---------- 4. snout pad, pink nose, "w" mouth ----------
bm = oval_patch([head], 0, PAD_Z, PAD_RX, PAD_RZ, lambda k: -.004 + (PAD_OUT + .004) * (1 - k * k) ** .6, 4, 16)
new_piece("Muzzle", bm, M_SEC, anchor("Head"), {"role": "Muzzle", "channel": "Head"}, v=.05)
pad = world_bvh(obj("Muzzle")); face = [head, pad]

M_NOSE = plain(LOW + "__nose", NOSE_HEX, .4)
p, n = front_hit([pad], 0, NOSE_Z)
bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=4, radius=1)
bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(90), 3, "X"))
for vv in bm.verts:
    if vv.co.z < 0: vv.co.z *= .8
bmesh.ops.transform(bm, verts=bm.verts, matrix=Matrix.Translation(p + Vector((0, .005, 0))) @ Matrix.Diagonal((NOSE_R[0], NOSE_R[1], NOSE_R[2], 1)))
new_piece("Nose", bm, M_NOSE, anchor("Head"), {"role": "Nose", "channel": "Head"})

MW, MH = 32, 16
curve = [(tt * MOUTH_HALF_W, MOUTH_TOP - MOUTH_DIP * math.sin(math.pi * abs(tt))) for tt in np.linspace(-1, 1, 241)]
tex = np.zeros((MH, MW, 4)); tex[..., :3] = srgb(INK_HEX)
for py in range(MH):
    for px in range(MW):
        x = -MOUTH_MX + (px + .5) / MW * 2 * MOUTH_MX; z = MOUTH_Z0 + (py + .5) / MH * (MOUTH_Z1 - MOUTH_Z0)
        tex[py, px, 3] = 1.0 if min(math.hypot(x - cx, z - cz) for cx, cz in curve) <= MOUTH_INK_R else 0.0
M_MOUTH = textured(LOW + "__mouth", image(LOW + "MouthTex", tex, "pal-mouth.png"), INK_HEX, .5, alpha=True, closest=True)
bm = bmesh.new(); NX, NZ = 4, 2; grid = []
for i in range(NZ + 1):
    row = []
    for j in range(NX + 1):
        x = -MOUTH_MX + 2 * MOUTH_MX * j / NX; z = MOUTH_Z1 - (MOUTH_Z1 - MOUTH_Z0) * i / NZ
        q, nn = front_hit(face, x, z); row.append(bm.verts.new(q + Vector((0, -1, 0)).lerp(nn, .6).normalized() * .006))
    grid.append(row)
for i in range(NZ):
    for j in range(NX): bm.faces.new((grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]))
new_piece("Mouth", bm, M_MOUTH, anchor("Head"), {"role": "Mouth", "channel": "Head", "variant": "W"},
          lambda co: ((co.x + MOUTH_MX) / (2 * MOUTH_MX), (co.z - MOUTH_Z0) / (MOUTH_Z1 - MOUTH_Z0)))

# ---------- 5. the species kit: paddles (soft tubes along a bent spine), sewn-on domes and balls ----------
def spine(base, up, side, L, bends=(), face=None):
    """Samples (pos, along, across, flat-normal) down a paddle. bends: (t0, t1, degrees, axis); axis is a fixed
    vector or "front"/"side" (the paddle's own axes at that point). face: flip the flat normal to point this way."""
    up = Vector(up).normalized(); side = Vector(side); side = (side - up * side.dot(up)).normalized(); front = side.cross(up).normalized()
    if face is not None and front.dot(Vector(face)) < 0: front = -front
    pos, dirv, sidev, frontv, tt = Vector(base), up.copy(), side.copy(), front.copy(), 0.0
    samples = [(pos.copy(), dirv.copy(), sidev.copy(), frontv.copy())]
    while tt < 1 - 1e-9:
        tt += DT
        for t0, t1, deg, axis in bends:
            if t0 < tt <= t1 + 1e-9:
                ax = {"front": frontv, "side": sidev}[axis] if isinstance(axis, str) else Vector(axis)
                rot = Matrix.Rotation(math.radians(deg) * DT / (t1 - t0), 3, ax.normalized())
                dirv, sidev, frontv = (rot @ dirv).normalized(), (rot @ sidev).normalized(), (rot @ frontv).normalized()
        pos = pos + dirv * L * DT; samples.append((pos.copy(), dirv.copy(), sidev.copy(), frontv.copy()))
    return samples
def at(samples, t): return samples[max(0, min(len(samples) - 1, round(t / DT)))]
def ear_axes(sx, tilt_deg, back=.10, fwd=0.0):
    """The Bunny's ear frame: tilt = degrees out from straight up. Returns (along, across)."""
    tilt = math.radians(tilt_deg)
    return Vector((sx * math.sin(tilt), back, math.cos(tilt))).normalized(), Vector((math.cos(tilt), fwd, -sx * math.sin(tilt)))
def leaf(W, b=.56, p=.55):
    """Half-width down a round paddle: b*W at the root, W at t = p, then a half-ellipse tip (no point)."""
    def hw(t):
        if t < p: return W * (b + (1 - b) * math.sin(math.pi / 2 * t / p))
        return W * math.sqrt(max(0.0, 1 - ((t - p) / (1 - p)) ** 2))
    hw.tip = p; hw.W = W; return hw
def taper(W, r, L, bulge=.12):
    """A soft triangle: W at the root narrowing to a round cap of radius r (rule S2: r >= 0.04)."""
    tc = 1 - r / L
    def hw(t):
        if t < tc: s = t / tc; return (W + (r - W) * s) * (1 + bulge * math.sin(math.pi * s))
        x = (t - tc) * L; return math.sqrt(max(0.0, r * r - x * x))
    hw.tip = tc; hw.W = W; return hw
def paddle(bm, samples, hw, tr, seg=8, n_base=6, n_tip=5, t0=0.0, off=None):
    """A closed soft tube: ellipse rings (half-width hw(t), half-thickness tr*hw(t)) with a round tip. Root is open-capped (buried).
    off(t) slides each ring across the paddle (a wing's scalloped trailing edge)."""
    ts = [t0 + (hw.tip - t0) * i / n_base for i in range(n_base + 1)] + [hw.tip + (1 - hw.tip) * math.sin(math.pi / 2 * k / n_tip) for k in range(1, n_tip)]
    rings = []
    for t in ts:
        c, dv, sv, fv = at(samples, t)
        if off: c = c + sv * off(t)
        rings.append([bm.verts.new(c + sv * hw(t) * math.cos(2 * math.pi * k / seg) + fv * tr * hw(t) * math.sin(2 * math.pi * k / seg)) for k in range(seg)])
    c0, d0, s0, _ = at(samples, t0); base = bm.verts.new(c0 - d0 * .03 + (s0 * off(t0) if off else Vector())); tip = bm.verts.new(samples[-1][0] + (samples[-1][2] * off(1.0) if off else Vector()))
    for k in range(seg):
        bm.faces.new((base, rings[0][(k + 1) % seg], rings[0][k])); bm.faces.new((tip, rings[-1][k], rings[-1][(k + 1) % seg]))
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(seg): bm.faces.new((r0[k], r0[(k + 1) % seg], r1[(k + 1) % seg], r1[k]))
    return bm
def dome(bm, samples, hw, tr, t0, t1, onto, rows=13, across=7, k_w=.58, lift=.013):
    """The secondary inside: a low dome sewn onto the flat-normal face of a paddle, round at both ends. Every vertex is
    dropped onto the real ear mesh (onto) and lifted a hair, so the rim is a clean round line, never a jagged cut."""
    surf = BVHTree.FromBMesh(onto); lines = []; cols = [-1 + 2 * j / (across - 1) for j in range(across)]
    for i in range(rows):
        s = -1 + 2 * i / (rows - 1); t = t0 + (t1 - t0) * i / (rows - 1); c, dv, sv, fv = at(samples, t)
        w, th = max(hw(t), 1e-4), tr * max(hw(t), 1e-4); wi = k_w * w * math.sqrt(max(0.0, 1 - abs(s) ** 2.6)); end = math.sqrt(max(0.0, 1 - s * s))
        def vert(a):
            x = a * wi; q = c + sv * x + fv * th * math.sqrt(max(0.0, 1 - (x / w) ** 2))
            hit = surf.ray_cast(q + fv * .08, -fv, .2)[0]
            return bm.verts.new((hit if hit is not None else q) + fv * (.0035 + lift * math.sqrt(max(0.0, 1 - a * a)) * end))
        lines.append([vert(0)] if i in (0, rows - 1) else [vert(a) for a in cols])
    n = across - 1
    for a, b in zip(lines, lines[1:]):
        if len(a) == 1:
            for j in range(n): bm.faces.new((a[0], b[j], b[j + 1]))
        elif len(b) == 1:
            for j in range(n): bm.faces.new((b[0], a[j + 1], a[j]))
        else:
            for j in range(n): bm.faces.new((a[j], b[j], b[j + 1], a[j + 1]))
    return bm
FRONT = (0, -1, 0)

# Each species returns: hinge (EarL/EarR anchor, x for the right side), rest/hat tilt, the pieces as bmeshes, and the
# "main" paddle per side (samples, hw) that carries the piercing anchors.
def kit_puppy():
    """Soft flop ears that hang down beside the cheeks (the left hangs, the right is half cocked); a stubby wag tail."""
    out = {"hinge": (.36, .03, 1.23), "rest": 58, "hat": 0, "helix": .55, "lobe": .80, "main": {}, "ear": {}, "inner": {}}
    for sx, tag in ((-1, "L"), (1, "R")):
        up, side = ear_axes(sx, 58, back=.04)
        drop = 120 if tag == "L" else 96
        sp = spine((sx * .36, .03, 1.23), up, side, .64, [(.05, .46, sx * drop, (0, 1, 0))], FRONT); hw = leaf(.150, .62, .62)
        ear = paddle(bmesh.new(), sp, hw, .42, seg=12, n_base=8, n_tip=6)
        out["inner"][tag] = dome(bmesh.new(), sp, hw, .42, .40, .93, ear, rows=19, across=9, k_w=.56)
        out["ear"][tag] = ear; out["main"][tag] = (sp, hw)
    sp = spine((0, .17, .37), (.12, .74, .62), (1, 0, 0), .31, [(.2, .9, 30, (1, 0, 0))])
    out["tail"] = paddle(bmesh.new(), sp, leaf(.086, .9, .66), 1.0, seg=10, n_base=5, n_tip=5)
    return out

def kit_kitten():
    """Short soft-triangle ears (the right one tips out a touch more); a thick tail that hooks up at its end."""
    out = {"hinge": (.28, .03, 1.23), "rest": 20, "hat": 18, "helix": .50, "lobe": .22, "main": {}, "ear": {}, "inner": {}}
    for sx, tag in ((-1, "L"), (1, "R")):
        tilt = 20 if tag == "L" else 27
        up, side = ear_axes(sx, tilt)
        sp = spine((sx * .28, .03, 1.23), up, side, .37, [], FRONT); hw = taper(.185, .072, .37, .10)
        ear = paddle(bmesh.new(), sp, hw, .40, seg=12, n_base=6, n_tip=6)
        out["inner"][tag] = dome(bmesh.new(), sp, hw, .40, .14, .82, ear, rows=13, across=7, k_w=.56)
        out["ear"][tag] = ear; out["main"][tag] = (sp, hw)
    sp = spine((0, .17, .30), (-.90, .42, .12), (0, 0, 1), .80, [(.12, .60, 62, (0, 1, 0)), (.60, 1.0, 150, (0, 1, 0))])
    out["tail"] = paddle(bmesh.new(), sp, leaf(.084, .9, .90), 1.0, seg=10, n_base=14, n_tip=4)
    return out

def kit_fox():
    """Tall soft-triangle ears with big insides; a big brush tail that sweeps out and up on the pal's right."""
    out = {"hinge": (.27, .03, 1.24), "rest": 15, "hat": 24, "helix": .45, "lobe": .20, "main": {}, "ear": {}, "inner": {}}
    for sx, tag in ((-1, "L"), (1, "R")):
        tilt = 15 if tag == "L" else 19
        up, side = ear_axes(sx, tilt)
        sp = spine((sx * .27, .03, 1.24), up, side, .57, [], FRONT); hw = taper(.205, .068, .57, .13)
        ear = paddle(bmesh.new(), sp, hw, .36, seg=12, n_base=7, n_tip=6)
        out["inner"][tag] = dome(bmesh.new(), sp, hw, .36, .13, .85, ear, rows=13, across=7, k_w=.62)
        out["ear"][tag] = ear; out["main"][tag] = (sp, hw)
    sp = spine((0, .15, .34), (.86, .50, .12), (0, 0, 1), .94, [(.14, .85, -80, (0, 1, 0))])
    out["tail"] = paddle(bmesh.new(), sp, leaf(.185, .42, .64), 1.0, seg=12, n_base=9, n_tip=6)
    return out

def kit_fawn():
    """Leaf ears held out sideways (the left dips); two round antler buds, each with one little branch, in the secondary."""
    out = {"hinge": (.25, .03, 1.25), "rest": 64, "hat": 22, "helix": .55, "lobe": .25, "main": {}, "ear": {}, "inner": {}}
    for sx, tag in ((-1, "L"), (1, "R")):
        tilt = 74 if tag == "L" else 62
        up, side = ear_axes(sx, tilt, back=.06)
        sp = spine((sx * .41, .04, 1.15), up, side, .40, [(.3, .9, -sx * 14, (0, 1, 0))], FRONT); hw = leaf(.118, .50, .50)
        ear = paddle(bmesh.new(), sp, hw, .42, seg=12, n_base=6, n_tip=6)
        bm = dome(bmesh.new(), sp, hw, .42, .16, .88, ear, rows=11, across=7, k_w=.56)
        up2, side2 = ear_axes(sx, 13, back=.0)
        stem = spine((sx * .225, .02, 1.28), up2, side2, .33, [(.3, 1.0, sx * 14, (0, 1, 0))], FRONT)
        paddle(bm, stem, leaf(.052, 1.0, .82), 1.0, seg=8, n_base=5, n_tip=4)
        c, dv, sv, fv = at(stem, .46); twig = (dv * .45 + sv * sx * .9 + Vector((0, -.25, 0))).normalized()
        paddle(bm, spine(c, twig, dv, .16), leaf(.045, 1.0, .68), 1.0, seg=8, n_base=2, n_tip=4)
        out["ear"][tag] = ear; out["inner"][tag] = bm; out["main"][tag] = (sp, hw)
    sp = spine((0, .17, .36), (0, .62, .78), (1, 0, 0), .25, [(.2, .9, 25, (1, 0, 0))])
    out["tail"] = paddle(bmesh.new(), sp, leaf(.092, .78, .50), .85, seg=10, n_base=4, n_tip=5)
    return out

def kit_axolotl():
    """Three soft gill fronds a side with secondary fringes; a tall paddle-fin tail."""
    out = {"hinge": (.44, .03, 1.02), "rest": 78, "hat": 0, "helix": .62, "lobe": .30, "main": {}, "ear": {}, "inner": {}}
    fronds = ((1.15, 40, .37, 16), (1.005, 78, .43, 8), (.865, 114, .33, -6))       # root height, degrees out from straight up, length, curl
    for sx, tag in ((-1, "L"), (1, "R")):
        ear, inner = bmesh.new(), bmesh.new(); todo = []
        for i, (z, tilt, L, curl) in enumerate(fronds):
            if tag == "R" and i == 0: tilt -= 7                                         # the one imperfection: a perkier top frond
            up, side = ear_axes(sx, tilt, back=.05)
            x = .46 - .10 * abs(z - 1.005) / .15
            sp = spine((sx * x, .04, z), up, side, L, [(.2, 1.0, -sx * curl, (0, 1, 0))], FRONT); hw = leaf(.088, .80, .72)
            paddle(ear, sp, hw, .74, seg=8, n_base=4, n_tip=4); todo.append((sp, hw))
            if i == 1: out["main"][tag] = (sp, hw)
        for sp, hw in todo: dome(inner, sp, hw, .74, .30, .95, ear, rows=9, across=5, k_w=.60, lift=.016)
        out["ear"][tag], out["inner"][tag] = ear, inner
    sp = spine((0, .16, .37), (-.30, .93, .16), (0, 0, 1), .66, [(.15, .95, 62, (0, 0, 1)), (.2, .9, -14, "side")])
    out["tail"] = paddle(bmesh.new(), sp, leaf(.185, .40, .60), .30, seg=10, n_base=7, n_tip=5)
    return out

def kit_dragon():
    """Small fin ears; round horns in the secondary; and the Legendary's own shape: two scalloped wings and a spade tail (one Tail mesh)."""
    out = {"hinge": (.36, .03, 1.12), "rest": 20, "hat": 16, "helix": .55, "lobe": .25, "main": {}, "ear": {}, "inner": {}}
    for sx, tag in ((-1, "L"), (1, "R")):
        up, side = ear_axes(sx, 76 if tag == "L" else 68, back=.10)
        sp = spine((sx * .42, .05, 1.09), up, side, .29, [], FRONT); hw = taper(.130, .058, .29, .14)
        ear = paddle(bmesh.new(), sp, hw, .40, seg=8, n_base=5, n_tip=5)
        bm = dome(bmesh.new(), sp, hw, .40, .18, .84, ear, rows=9, across=5, k_w=.58)
        up2, side2 = ear_axes(sx, 20, back=.0)
        horn = spine((sx * .25, .0, 1.27), up2, side2, .36, [(.2, 1.0, 55, (1, 0, 0)), (.2, 1.0, sx * 12, (0, 1, 0))], FRONT)
        paddle(bm, horn, taper(.096, .050, .36, .0), 1.0, seg=8, n_base=6, n_tip=4)
        out["ear"][tag] = ear; out["inner"][tag] = bm; out["main"][tag] = (sp, hw)
    bm = bmesh.new()
    sp = spine((0, .15, .33), (-.66, .74, .05), (0, 0, 1), .70, [(.15, .95, 76, (0, 1, 0))])
    paddle(bm, sp, taper(.112, .070, .70, .0), 1.0, seg=8, n_base=8, n_tip=3)
    c, dv, sv, fv = sp[-1]; side_flat = dv.cross(Vector((0, 1, 0))).normalized()
    ball(8, 6, lambda d: c + dv * (.045 + .125 * d.z * (1.0 if d.z > 0 else .72)) + side_flat * .118 * d.x * (1 - .35 * max(0.0, d.z)) + dv.cross(side_flat) * .062 * d.y, bm)
    for sx in (-1, 1):
        e = math.radians(34); along = Vector((sx * math.cos(e) * .95, .30, math.sin(e))).normalized()
        wing = spine((sx * .06, .10, .60), along, (0, 0, 1), .98, [(.3, 1.0, sx * 16, (0, 1, 0))], (0, 1, 0))
        span = leaf(.20, .30, .50)
        top = lambda t: .50 * span(t)
        bot = lambda t: -span(t) * (1.30 - .52 * (1 - math.cos(2 * math.pi * 3 * min(t, .9999))) / 2)     # three finger tips, two deep scallops
        half = lambda t: max(1e-4, (top(t) - bot(t)) / 2); half.tip = .93; half.W = .2
        paddle(bm, wing, half, .16, seg=6, n_base=16, n_tip=3, off=lambda t: (top(t) + bot(t)) / 2)
    out["tail"] = bm
    return out

KIT = {"puppy": kit_puppy, "kitten": kit_kitten, "fox": kit_fox, "fawn": kit_fawn, "axolotl": kit_axolotl, "dragon": kit_dragon}[SPECIES]()
HX, HY, HZ = KIT["hinge"]; EAR_TILT, EAR_HAT_TILT = KIT["rest"], KIT["hat"]
for sx, tag in ((-1, "L"), (1, "R")):
    a = anchor("Ear" + tag); a.location = Vector((sx * HX, HY, HZ))
    a["restTiltDeg"] = EAR_TILT; a["hatTiltDeg"] = EAR_HAT_TILT; a["note"] = "Ear joint. With a hat on, turn the ear %d more degrees outward about the front-back axis." % EAR_HAT_TILT
bpy.context.view_layer.update()
for tag in "LR":
    new_piece("Ear" + tag, KIT["ear"][tag], M_BODY, anchor("Ear" + tag), {"role": "Ear" + tag, "channel": "Head"}, v=.9)
    new_piece("EarInner" + tag, KIT["inner"][tag], M_SEC, anchor("Ear" + tag), {"role": "EarInner" + tag, "channel": "Head"}, v=.05)
new_piece("Tail", KIT["tail"], M_SEC, anchor("Tail"), {"role": "Tail", "channel": "Body"}, v=.05)

# ---------- 7. anchors: all 46 kept; the species ones move with the pal's features ----------
def keep_depth(name, x, z, old=None, new=None):
    was = old_anchor[name]; off = was.y - front_hit(old or [old_head], was.x, was.z)[0].y
    anchor(name).location = Vector((x, front_hit(new or [head], x, z)[0].y + off, z))
keep_depth("EyeL", -EYE_X, EYE_Z); keep_depth("EyeR", EYE_X, EYE_Z); keep_depth("EyeLine", 0, EYE_Z)
keep_depth("FaceBridge", 0, old_anchor["FaceBridge"].z + EYE_Z - old_anchor["EyeLine"].z)
for tag in "LR": keep_depth("Cheek" + tag, old_anchor["Cheek" + tag].x, old_anchor["Cheek" + tag].z + EYE_Z - old_anchor["EyeLine"].z)
keep_depth("Mouth", 0, (MOUTH_TOP + MOUTH_TOP - MOUTH_DIP) / 2, [old_muzzle], face)
keep_depth("Nose", 0, NOSE_Z, [old_muzzle], [pad])
for sx, tag in ((-1, "L"), (1, "R")):
    sp, hw = KIT["main"][tag]
    for name, t in (("Helix", KIT["helix"]), ("Lobe", KIT["lobe"])):
        c, dv, sv, fv = at(sp, t); out = sv * sx
        if out.x * sx < 0 and abs(out.x) > abs(out.z): out = -out             # a hanging ear: keep to the outer rim
        a = anchor(name + tag); a.location = c + out * hw(t); a.rotation_euler = (0, math.atan2(out.x, out.z), 0)
bpy.context.view_layer.update()
ears = [world_bvh(obj(n)) for n in ("EarL", "EarR", "EarInnerL", "EarInnerR")]
OPEN.extend(ears[2:])                                # the inner meshes hold open domes: only points just behind them count as inside
charm = obj("CharmDot"); charm_home = apos("CharmAnchor"); charm_pts = wverts(charm)
def charm_gap(p): return min(b.find_nearest(q + p - charm_home)[3] for q in charm_pts for b in ears)
CLEAR = .05; charm_report = {}
for name, step in (("CharmFloat", Vector((0, 0, .02))), ("CharmLeft", Vector((-.02, 0, 0))), ("CharmRight", Vector((.02, 0, 0))), ("CharmCenter", Vector((0, -.01, 0)))):
    p = apos(name); before = charm_gap(p); n_steps = 0
    while charm_gap(p) < CLEAR and n_steps < 40: p += step; n_steps += 1
    anchor(name).location = p; charm_report[name] = {"gap_before": round(before, 3), "gap": round(charm_gap(p), 3), "moved": [round(c, 3) for c in (p - old_anchor[name])]}
anchor("CharmAnchor").location = apos("CharmFloat")
bpy.context.view_layer.update()

# ---------- 8. finish and identity ----------
for m in (M_BODY, M_SEC): next(nd for nd in m.node_tree.nodes if nd.type == "BSDF_PRINCIPLED").inputs["Roughness"].default_value = ROUGH
for nd in bpy.data.node_groups["PetPalette"].nodes:
    if nd.type == "RGB": nd.outputs[0].default_value = lin(PRIMARY if nd.name == "Primary" else SECONDARY)
for k in list(root.keys()): del root[k]
root["animal"] = CAP; root["favouriteStat"] = STAT; root["savedId"] = SAVED_ID; root["tier"] = TIER
root["primary"] = PRIMARY; root["secondary"] = SECONDARY
root["status"] = "production model 2026-12-26; exported, not uploaded, not wired"

# ---------- numbers ----------
def bounds(o):
    pts = wverts(o); return Vector([min(q[i] for q in pts) for i in range(3)]), Vector([max(q[i] for q in pts) for i in range(3)])
def tri(o): o.data.calc_loop_triangles(); return len(o.data.loop_triangles)
VISIBLE = ("Body", "Head", "EarL", "EarR", "EarInnerL", "EarInnerR", "Muzzle", "Nose", "Mouth", "EyeL", "EyeR", "BlushL", "BlushR", "Tail", "HandL", "HandR", "FootL", "FootR")
tris = {n: tri(obj(n)) for n in VISIBLE}; TOTAL = sum(tris.values())
assert TOTAL <= 3000, TOTAL
(hlo, hhi), (blo, bhi), (plo, phi_), (nlo, nhi) = bounds(obj("Head")), bounds(obj("Body")), bounds(obj("Muzzle")), bounds(obj("Nose"))
HW, HH = hhi.x - hlo.x, hhi.z - hlo.z
SPECIES_PIECES = ("EarL", "EarR", "EarInnerL", "EarInnerR", "Tail")
sp_lo = Vector([min(bounds(obj(n))[0][i] for n in SPECIES_PIECES + ("Head", "Body")) for i in range(3)])
sp_hi = Vector([max(bounds(obj(n))[1][i] for n in SPECIES_PIECES + ("Head", "Body")) for i in range(3)])
new_head_verts = wverts(obj("Head"))
new_fit = fit_now(True)
skin = [head, world_bvh(obj("Body"))]
def poke(names):
    """How far the species pieces come out through the FACE side of the head (should be 0: nothing pokes through the face)."""
    worst = 0.0
    for n in names:
        for q in wverts(obj(n)):
            if q.y < -.30 and .70 < q.z < 1.15 and abs(q.x) < .40: worst = max(worst, -signed([head], q) if signed([head], q) < 0 else 0.0)
    return round(worst, 4)
fit = []
for o in WEAR:
    a, b = old_fit[o.name], new_fit[o.name]
    row = {"mesh": o.name[len(P):], "item": o.get("item") or o.get("feature") or "", "slot": slot_of(o), "anchor": o.parent.name[len(P) + 7:],
           "bear_deepest": round(min(a), 4), "pal_deepest": round(min(b), 4), "bear_mean": round(sum(a) / len(a), 4), "pal_mean": round(sum(b) / len(b), 4)}
    row["mean_shift"] = round(row["pal_mean"] - row["bear_mean"], 4); row["deepest_shift"] = round(row["pal_deepest"] - row["bear_deepest"], 4)
    row["ok"] = abs(row["mean_shift"]) <= .03 and row["deepest_shift"] >= -.03
    if slot_of(o) not in ("EarPiercing", "Earring"):
        row["into_ears"] = round(min([0.0] + [d_ for d_ in (signed(ears[:2], q) for q in wverts(o)) if -.12 < d_ < 0]), 4)  # into a RESTING EarL/EarR only (horns and antlers sit in the open inner meshes: judged by eye, with the hat pose)
    fit.append(row)
moved = {}
for a in D:
    if a.name.startswith(P + "Anchor_"):
        k = a.name[len(P) + 7:]; d = world(a).translation - old_anchor[k]
        if d.length > 1e-6 or (Vector(a.rotation_euler) - Vector(old_rot[k])).length > 1e-6:
            moved[k] = {"from": [round(c, 4) for c in old_anchor[k]], "to": [round(c, 4) for c in world(a).translation]}
pad_front = front_hit([pad], 0, PAD_Z)[0].y; head_there = front_hit([head], 0, PAD_Z)[0].y
ink_cols = [px for px in range(MW) if tex[:, px, 3].any()]
report = {
    "species": SPECIES, "savedId": SAVED_ID, "tier": TIER, "name": PAL_NAME, "description": DESCRIPTION,
    "file": "assets/art-source/pets/pet-%s.blend" % SPECIES, "favouriteStat": STAT,
    "tris": {"total": TOTAL, "budget": 3000, "by_piece": tris, "shared_with_bear": ["Body", "HandL", "HandR", "FootL", "FootR"]},
    "measures": {
        "head_width": round(HW, 3), "head_height": round(HH, 3), "body_width": round(bhi.x - blo.x, 3),
        "silhouette_width": round(sp_hi.x - sp_lo.x, 3), "silhouette_top": round(sp_hi.z, 3), "silhouette_back": round(sp_hi.y, 3),
        "P1_head_over_height_to_crown": round(HH / hhi.z, 3), "P2_head_width_over_body_width": round(HW / (bhi.x - blo.x), 2), "P3_head_width_over_height": round(HW / HH, 2),
        "E1_eye_width_over_head_width": round(EYE_W / HW, 3), "E1_eye_height_over_width": round(EYE_H / EYE_W, 2),
        "E2_eye_line_up_the_head": round((EYE_Z - hlo.z) / HH, 3), "E3_eye_centres_over_head_width": round(2 * EYE_X / HW, 3),
        "F2_nose_width_over_head_width": round((nhi.x - nlo.x) / HW, 3),
        "F3_mouth_glyph_width_over_head_width": round((ink_cols[-1] - ink_cols[0] + 1) / MW * 2 * MOUTH_MX / HW, 3),
        "F4_pad_width_over_head_width": round((phi_.x - plo.x) / HW, 3), "F4_pad_sticks_out": round(head_there - pad_front, 3),
        "pokes_through_face": poke(SPECIES_PIECES),
    },
    "head_vs_bear_v2_head": {"pal_outside_bear_max": round(max(signed([old_head], q) for q in new_head_verts), 4),
                             "bear_corner_above_pal_max": round(max(signed([head], q) for q in old_head_verts), 4)},
    "anchors": {"total": len(old_anchor), "moved_from_bear_v2": moved, "charm_clearance_to_ears": charm_report},
    "wearable_fit": {"meshes": len(fit), "ok": sum(r["ok"] for r in fit), "not_ok": [r for r in fit if not r["ok"]],
                     "cuts_into_resting_ears": [{"mesh": r["mesh"], "depth": r["into_ears"]} for r in fit if r.get("into_ears", 0) < -.01], "rows": fit},
    "palette": {"primary": PRIMARY, "secondary": SECONDARY, "neutral": list(NEUTRAL), "eye": EYE_HEX, "nose": NOSE_HEX, "blush": BLUSH_HEX, "mouth": INK_HEX},
}
with open(os.path.join(REPORT_DIR, "%s-report.json" % SPECIES), "w") as f: json.dump(report, f, indent=1)
short = dict(report); short["wearable_fit"] = {k: val for k, val in report["wearable_fit"].items() if k not in ("rows", "not_ok")}; short["anchors"] = {"total": len(old_anchor), "moved": sorted(moved)}
print("REPORT", json.dumps(short))
for r_ in report["wearable_fit"]["not_ok"]: print("NOT_OK", r_)

# ---------- export: one FBX, a mesh per piece, the same settings as bear.fbx and bunny.fbx ----------
def r5(vec, n=5): return [round(float(x), n) + 0.0 for x in vec]
EXPORT_NAME = {"Mouth": "MouthSmile"}
PIECES = VISIBLE + ("CharmDot",)
export_scene = bpy.data.scenes.new(CAP + "Export"); made = []; objects = []
for name in PIECES:
    src = obj(name); me = src.data.copy(); me.transform(world(src)); me.update()
    ob = D.new(CAP + "__" + EXPORT_NAME.get(name, name), me); export_scene.collection.objects.link(ob); made.append(ob)
    me.calc_loop_triangles(); lo_, hi_ = bounds(ob)
    objects.append({"name": ob.name, "source": src.name, "centerBlender": r5((lo_ + hi_) / 2), "sizeBlender": r5(hi_ - lo_), "triangles": len(me.loop_triangles),
                    "channel": "Charm" if name == "CharmDot" else src.get("channel"), "material": src.data.materials[0].name, "parentAnchor": src.parent.name[len(P) + 7:]})
bpy.context.window.scene = export_scene
for o in made: o.select_set(True)
bpy.context.view_layer.objects.active = made[0]
bpy.ops.export_scene.fbx(filepath=os.path.join(EXPORT, "%s.fbx" % SPECIES), use_selection=True, axis_forward="-Z", axis_up="Y", global_scale=1.0, apply_unit_scale=True,
                         use_mesh_modifiers=False, object_types={"MESH"}, add_leaf_bones=False, bake_anim=False, path_mode="AUTO", mesh_smooth_type="FACE")
bpy.context.window.scene = bpy.data.scenes[0]
for o in made:
    me = o.data; D.remove(o, do_unlink=True); bpy.data.meshes.remove(me)
bpy.data.scenes.remove(export_scene)

KIND = {n: "surface" for n in "HatCrown HornL HornR HelixL HelixR LobeL LobeR WristL WristR ClawL ClawR ToeL ToeR".split()}
KIND.update({n: "face" for n in "EyeL EyeR FaceBridge EyeLine Forehead CheekL CheekR Nose Mouth Chest Back".split()})
CHANNEL_OLD = {"Body": "Body", "Head": "Head", "EyeLine": "Head", "HandCatch": "Root", "HandL": "HandL", "HandR": "HandR", "FootL": "FootL", "FootR": "FootR", "Tail": "Body",
               "EarL": "Head", "EarR": "Head", "WingL": "Body", "WingR": "Body", "CharmFloat": "Root", "CharmLeft": "Root", "CharmRight": "Root", "CharmCenter": "Root", "CharmAnchor": "Root"}
SLOT_OLD = {"Tail": "Tail", "WingL": "Back", "WingR": "Back", "CharmFloat": "Charm", "CharmLeft": "Charm", "CharmRight": "Charm", "CharmCenter": "Charm", "CharmAnchor": "Charm", "HandL": "Sleeve", "HandR": "Sleeve"}
anchors = []
for o in sorted(D, key=lambda o: o.name):
    if o.type != "EMPTY" or not o.name.startswith(P + "Anchor_"): continue
    name = o.name[len(P) + 7:]; m = world(o); rot = m.to_3x3().normalized(); pos = m.to_translation()
    anchors.append({"name": name, "channel": o.get("channel") or CHANNEL_OLD.get(name, "Root"), "slot": o.get("slot") or SLOT_OLD.get(name), "kind": KIND.get(name, "swap"),
                    "positionBlender": r5(pos), "axesBlender": {"x": r5(rot.col[0]), "y": r5(rot.col[1]), "z": r5(rot.col[2])}})
assert len(anchors) == 46, len(anchors)
TEXREL = "pals-textures/pal-%s.png"
manifest = {"asset": SPECIES, "savedId": SAVED_ID, "tier": TIER, "signaturePalette": {"primary": PRIMARY, "secondary": SECONDARY}, "export": "%s.fbx" % SPECIES, "sourceBlend": "assets/art-source/pets/pet-%s.blend" % SPECIES,
            "builtBy": "assets/art-source/pets/build_pals.py -- %s" % SPECIES,
            "axes": "axis_forward=-Z axis_up=Y (same as bear.fbx and bunny.fbx). Blender pet-local: front -Y, up +Z, L = -X, paws at z = 0, 1 unit = 1 stud.",
            "conversions": {"blenderToRuntime": "(x, y, z) -> (x, z, -y)", "blenderToStudioTemplate": "(x, y, z) -> (-x, z, y)"},
            "textures": {"EyeL": TEXREL % "eye", "EyeR": TEXREL % "eye", "MouthSmile": (TEXREL % "mouth") + " (cut-out; Closest filtering)",
                         "BlushL": TEXREL % "blush", "BlushR": TEXREL % "blush"},
            "texturesSharedWith": "all six pals, and pixel-identical to bunny-export/bunny-textures (the Bunny's uploaded images can be reused: no new image uploads)",
            "identicalAcrossPals": ["Body", "HandL", "HandR", "FootL", "FootR", "CharmDot", "Head", "EyeL", "EyeR", "BlushL", "BlushR", "MouthSmile"]
                                   + ([] if SPECIES == "puppy" else ["Muzzle", "Nose"]),
            "note": "Body, HandL, HandR, FootL, FootR and CharmDot are the Bear v2 candidate's meshes, unchanged. Wings, horns, wearables and the other charm shapes are the Bear's assets.",
            "triangles": TOTAL, "objects": objects, "anchorsBlender": {a["name"]: a["positionBlender"] for a in anchors}, "anchors": anchors}
with open(os.path.join(EXPORT, "%s-export-manifest.json" % SPECIES), "w") as f: json.dump(manifest, f, indent=1)

# ---------- rig-definition proposal, in BunnyRigDefinition's shape (runtime axes: front +Z, up +Y) ----------
def to_def(c): return [round(c[0], 5) + 0.0, round(c[2], 5) + 0.0, round(-c[1], 5) + 0.0]
def size_of(s): return [round(s[0], 5), round(s[2], 5), round(s[1], 5)]
def runtime_rotation(axes):
    m = lambda vec: [vec[0], vec[2], -vec[1]]
    x, y, z = m(axes["x"]), m(axes["z"]), m([-c for c in axes["y"]])
    return [round(c, 6) + 0.0 for c in (x[0], y[0], z[0], x[1], y[1], z[1], x[2], y[2], z[2])]
ROLE = {"Body": ("Body", "body", "ellipsoid"), "Head": ("Head", "body", "ellipsoid"), "EarL": ("Head", "body", "ellipsoid"), "EarR": ("Head", "body", "ellipsoid"),
        "EarInnerL": ("Head", "secondary", "ellipsoid"), "EarInnerR": ("Head", "secondary", "ellipsoid"), "Muzzle": ("Head", "secondary", "ellipsoid"),
        "Nose": ("Head", "nose", "ellipsoid"), "MouthSmile": ("Head", "mouth", "smile"), "EyeL": ("Head", "face", "ellipsoid"), "EyeR": ("Head", "face", "ellipsoid"),
        "BlushL": ("Head", "blush", "ellipsoid"), "BlushR": ("Head", "blush", "ellipsoid"), "Tail": ("Body", "secondary", "ellipsoid"),
        "HandL": ("HandL", "body", "ellipsoid"), "HandR": ("HandR", "body", "ellipsoid"), "FootL": ("FootL", "body", "ellipsoid"), "FootR": ("FootR", "body", "ellipsoid"),
        "CharmDot": ("Charm", "secondary", "ellipsoid")}
pieces = []
for o in objects:
    name = o["name"].split("__", 1)[1]; channel, role, shape = ROLE[name]
    pieces.append({"name": name, "channel": channel, "shape": shape, "center": to_def(o["centerBlender"]), "size": size_of(o["sizeBlender"]), "xyzEulerDeg": [0, 0, 0], "colorRole": role})
mouth = next(p_ for p_ in pieces if p_["name"] == "MouthSmile")
pieces.append({"name": "MouthO", "channel": "Head", "shape": "ellipsoid", "center": [0.0, mouth["center"][1], round(mouth["center"][2] + mouth["size"][2] / 2 - .004, 5)],
               "size": [.05, .058, .022], "xyzEulerDeg": [0, 0, 0], "colorRole": "mouth"})
BEAR = json.loads(re.search(r"\[=\[(.*)\]=\]", open(os.path.join(REPO, "src", "shared", "BearRigDefinition.lua"), encoding="utf-8").read(), re.S).group(1))   # read only
def_anchors = {"Root": [0, 0, 0]}; frames = {}; delta = {}
for a in anchors:
    def_anchors[a["name"]] = to_def(a["positionBlender"])
    frames[a["name"]] = {"position": to_def(a["positionBlender"]), "channel": a["channel"], "kind": a["kind"], "slot": a["slot"], "rotation": runtime_rotation(a["axesBlender"])}
    live = BEAR["anchors"].get(a["name"]); live_rot = BEAR["anchorFrames"].get(a["name"], {}).get("rotation")
    if live:
        d = [round(def_anchors[a["name"]][i] - live[i], 5) + 0.0 for i in range(3)]
        turned = live_rot is not None and max(abs(x - y) for x, y in zip(live_rot, frames[a["name"]]["rotation"])) > 1e-4
        if max(abs(c) for c in d) > 1e-4 or turned: delta[a["name"]] = {"offset": d, "rotationChanged": turned}
SEC_NOTE = {"puppy": "ear patches, snout pad, tail, charm", "kitten": "ear insides, snout pad, tail, charm", "fox": "ear insides, snout pad, brush tail, charm",
            "fawn": "ear insides and antler buds (one mesh a side), snout pad, tail, charm", "axolotl": "gill fringes, snout pad, fin tail, charm",
            "dragon": "ear insides and horns (one mesh a side), snout pad, wings and spade tail (one mesh), charm"}[SPECIES]
TEXP = "pals-export/pals-textures/pal-%s.png"
proposal = {
    "schema": 1, "id": SPECIES, "status": "PROPOSAL 2026-12-26: data only, not wired into src/", "savedId": SAVED_ID, "tier": TIER, "name": PAL_NAME, "description": DESCRIPTION,
    "twoTone": True, "favouriteStat": STAT,
    "axes": {"up": "+Y", "front": "+Z", "right": "+X"}, "units": "studs at garden size", "nativeScaleFactor": BEAR["nativeScaleFactor"],
    "palette": {"body": PRIMARY, "secondary": SECONDARY, "face": EYE_HEX, "mouth": INK_HEX, "ivory": "#FFF6E9", "blush": BLUSH_HEX, "nose": NOSE_HEX},
    "signaturePalette": {"primary": PRIMARY, "secondary": SECONDARY, "note": "the colours this pal hatches in (palette.body / palette.secondary); repaintable like any pal"},
    "neutralPalette": {"primary": NEUTRAL[0], "secondary": NEUTRAL[1]},
    "fixedColorRoles": ["face", "mouth", "blush", "nose"],
    "colorRoles": {"body": "primary dye; the UV gradient blends to secondary at paw tips, toes and lower belly", "secondary": "secondary dye: " + SEC_NOTE,
                   "nose": "fixed pink", "blush": "fixed pink decal (64 px, soft edge)", "face": "fixed eye texture (128 px)", "mouth": "fixed ink cut-out (32 x 16 px, Closest)"},
    "sharedWithBear": ["Body", "HandL", "HandR", "FootL", "FootR"],
    "triangles": {"total": TOTAL, "byPiece": {EXPORT_NAME.get(k, k): val for k, val in tris.items()}},
    "textures": {"eye": TEXP % "eye", "mouth": TEXP % "mouth", "blush": TEXP % "blush"},
    "anchors": def_anchors, "pieces": pieces, "anchorFrames": frames,
    "attachmentTemplate": "BearAttachments",
    "inheritFromBear": ["attachments", "attachmentTextures", "slots", "features", "exclusions", "wearableItems", "charmLift"],
    "anchorDeltaFromBear": delta,
    "earPose": {"rest": {"tiltDeg": EAR_TILT, "note": "baked into the meshes"},
                "hat": {"whenSlot": "Hat", "unlessFlag": "openCrown", "EarL": {"hinge": "EarL", "zDeg": EAR_HAT_TILT}, "EarR": {"hinge": "EarR", "zDeg": -EAR_HAT_TILT},
                        "note": ("Turn each ear (and its inner ear and piercings) about its hinge anchor, round the runtime front axis (+Z), by %d degrees so it clears the hat." % EAR_HAT_TILT)
                                if EAR_HAT_TILT else "Low side ears: no hat tilt needed (0 degrees)."}},
    "replaces": {"Eyes": {"L": ["EyeL"], "R": ["EyeR"]}, "Mouth": {"": ["MouthSmile"]}, "Tail": {"": ["Tail"]}},
}
def lua(val, ind=0):
    pad_ = "  " * ind
    if val is None: return "nil"
    if isinstance(val, bool): return "true" if val else "false"
    if isinstance(val, (int, float)): return repr(round(val, 6)) if isinstance(val, float) else str(val)
    if isinstance(val, str): return json.dumps(val)
    if isinstance(val, (list, tuple)):
        if all(not isinstance(x, (dict, list, tuple)) for x in val): return "{" + ", ".join(lua(x) for x in val) + "}"
        return "{\n" + "".join(pad_ + "  " + lua(x, ind + 1) + ",\n" for x in val) + pad_ + "}"
    flat = all(not isinstance(x, dict) for x in val.values()) and "name" in val and "pieces" not in val
    key = lambda k: k if re.match(r"^[A-Za-z_]\w*$", k) else "[" + json.dumps(k) + "]"
    items = [(key(k), lua(x, ind + 1)) for k, x in val.items() if x is not None]
    if flat: return "{" + ", ".join("%s = %s" % kv for kv in items) + "}"
    return "{\n" + "".join(pad_ + "  %s = %s,\n" % kv for kv in items) + pad_ + "}"
with open(os.path.join(HERE, "%s-rig-proposal.lua" % SPECIES), "w", newline="\n") as f:
    f.write("-- %s rig definition: a PROPOSAL as data. Generated by assets/art-source/pets/build_pals.py; do not edit by hand.\n" % CAP +
            "-- It mirrors src/shared/BunnyRigDefinition.lua (runtime axes: front +Z, up +Y, paws at the origin) and is NOT required by anything in src/.\n"
            "-- savedId is the dormant account id this pal reuses. inheritFromBear lists the keys to copy from the Bear's definition unchanged.\n"
            "-- anchorDeltaFromBear is each moved anchor's offset from the LIVE Bear anchor: attachments on those anchors need that offset on this pal.\n"
            "return " + lua(proposal) + "\n")

# ---------- save as a NEW file ----------
root.location = ROOT_HOME
bpy.data.orphans_purge(do_recursive=True)
assert os.path.normcase(OUT_BLEND) != os.path.normcase(bpy.data.filepath) and "bear" not in os.path.basename(OUT_BLEND) and "bunny" not in os.path.basename(OUT_BLEND)
bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND, compress=True, copy=True)
print("SAVED", OUT_BLEND, "TRIS", TOTAL)
