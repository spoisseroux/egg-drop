# Garden play balls (beta 60 row 4, ART-BALL.md). Run:  blender --background --factory-startup --python build_balls.py
# One 24x12 UV sphere (radius 1.2), five painted 512x256 equirect colour maps, one shared 256x128 normal map,
# previews. Everything is computed here from spherical masks and value noise: no generated or downloaded art.
#
# UV convention (Blender, Z up): u = longitude / 360 measured from +X towards +Y; v = 0 at -Z, 1 at +Z.
#   u=0 (the seam) is the +X meridian, u=.25 is +Y, u=.5 is -X, u=.75 is -Y.
# Pattern axes follow BumbleBallLook (Roblox X = Blender X, Roblox Y (up) = Blender Z, Roblox Z = Blender -Y).
import bpy, bmesh, math, os, sys
import numpy as np
from mathutils import Vector

OUT = os.path.dirname(os.path.abspath(__file__))
W, H = 512, 256
R = 1.2
SEG, RINGS = 24, 12
WARM = np.array([0.945, 0.900, 0.835])  # ~10% darker and warmer for Aero daylight

def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])

CREAM, CORAL, TEAL, MUSTARD = hexc("F4E8CF"), hexc("E8785A"), hexc("7FB8A4"), hexc("F2C14E")
SKY_PALE, DEEP_TEAL, SKY, BLUE = hexc("CFE6F2"), hexc("3E8E86"), hexc("6FB6E8"), hexc("3F86C4")

# ---------- texel directions ----------
def dirs(w, h):
    u = (np.arange(w) + .5) / w
    v = (np.arange(h) + .5) / h
    lon, lat = np.meshgrid(u * 2 * math.pi, (v - .5) * math.pi)
    d = np.stack([np.cos(lat) * np.cos(lon), np.cos(lat) * np.sin(lon), np.sin(lat)], -1)
    return d, lon, lat

D, LON, LAT = dirs(W, H)

# ---------- noise ----------
def vnoise(P, seed):
    L = np.random.default_rng(seed).random((32, 32, 32))
    Pi = np.floor(P).astype(np.int64)
    f = P - Pi
    f = f * f * (3 - 2 * f)
    x0, y0, z0 = Pi[..., 0] & 31, Pi[..., 1] & 31, Pi[..., 2] & 31
    x1, y1, z1 = (x0 + 1) & 31, (y0 + 1) & 31, (z0 + 1) & 31
    fx, fy, fz = f[..., 0], f[..., 1], f[..., 2]
    def lp(a, b, t): return a + (b - a) * t
    return lp(lp(lp(L[x0, y0, z0], L[x1, y0, z0], fx), lp(L[x0, y1, z0], L[x1, y1, z0], fx), fy),
              lp(lp(L[x0, y0, z1], L[x1, y0, z1], fx), lp(L[x0, y1, z1], L[x1, y1, z1], fx), fy), fz)

def fbm(P, freq, octs, seed):
    tot, amp, norm = 0, 1, 0
    for k in range(octs):
        tot = tot + amp * vnoise(P * freq * 2 ** k + 7.3 * k + 11.1, seed + k)
        norm += amp
        amp *= .5
    return tot / norm - .5  # about -.5 .. .5

def sstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def grain(kind, seed, d=None):
    d = D if d is None else d
    if kind == "felt":  # fuzzy: fine fibre speckle over soft blotches
        g = 1 + .10 * fbm(d, 55, 2, seed) + .07 * fbm(d, 14, 2, seed + 5) + .05 * fbm(d, 3, 2, seed + 9)
    else:  # rubber: smooth, faint mottling, a little pitting
        g = 1 + .035 * fbm(d, 40, 2, seed) + .05 * fbm(d, 6, 3, seed + 5) + .04 * fbm(d, 2, 2, seed + 9)
    return g[..., None]

# ---------- signed distances (radians, negative inside) and a phase for stitch dashes ----------
def basis(a):
    a = np.array(a, float); a /= np.linalg.norm(a)
    t = np.array([0, 0, 1.0]) if abs(a[2]) < .9 else np.array([1.0, 0, 0])
    b1 = np.cross(a, t); b1 /= np.linalg.norm(b1)
    return a, b1, np.cross(a, b1)

def disc(axis, r, d=None):
    d = D if d is None else d
    a, b1, b2 = basis(axis)
    ang = np.arccos(np.clip(d @ a, -1, 1))
    n = max(6, round(2 * math.pi * math.sin(r) / .13))
    return ang - r, n * np.arctan2(d @ b2, d @ b1)

def hoop(axis, centre, half, d=None):
    d = D if d is None else d
    a, b1, b2 = basis(axis)
    lat = np.arcsin(np.clip(d @ a, -1, 1))
    n = round(2 * math.pi * math.cos(centre) / .13)
    return np.abs(lat - centre) - half, n * np.arctan2(d @ b2, d @ b1)

def lune(lon_c, half):
    dl = np.abs((LON - lon_c + math.pi) % (2 * math.pi) - math.pi)
    return (dl - half) * np.cos(LAT), LAT / .13 * 2 * math.pi

def paint(col, sd, phase, colour, tex, style, thread=None):
    e = .012  # ~2 px soft edge at the equator
    m = (1 - sstep(-e, e, sd))[..., None]
    col = col * (1 - .08 * (np.exp(-np.clip(sd, 0, None) / .045))[..., None] * (1 - m))  # contact shade outside
    col = col * (1 - m) + colour * tex * m
    if style == "stitch":
        col = col * (1 - .13 * np.exp(-(sd / .012) ** 2))[..., None]           # the seam where the pieces meet
        col = col * (1 - .06 * np.exp(-((sd + .045) / .03) ** 2))[..., None]   # pucker under the thread
        line = np.exp(-((sd + .045) / .011) ** 2) * sstep(-.15, .35, np.cos(phase))
        th = (colour * .62 if thread is None else thread)
        col = col * (1 - .8 * line[..., None]) + th * .8 * line[..., None]
    else:  # moulded
        col = col * (1 - .22 * np.exp(-(sd / .013) ** 2))[..., None]           # groove
        col = col + .035 * np.exp(-((sd + .034) / .016) ** 2)[..., None]       # soft raised lip inside
        col = col * (1 - .03 * sstep(-.25, 0, sd) * (sd < 0))[..., None]
    return col

def wear(col, seed):
    w = 1 + .07 * fbm(D, 2.2, 3, seed)                       # uneven handling
    scuff = sstep(.12, .3, fbm(D, 9, 3, seed + 3)) * .045    # pale scuffs
    col = col * w[..., None]
    return col + (1 - col) * scuff[..., None]

AX = dict(px=(1, 0, 0), nx=(-1, 0, 0), py=(0, 1, 0), ny=(0, -1, 0), pz=(0, 0, 1), nz=(0, 0, -1))
rad = math.radians

def felt():
    col = SKY_PALE * grain("felt", 1)
    for i, c in enumerate((CORAL, TEAL, MUSTARD)):
        for side in (0, math.pi):
            sd, ph = lune(rad(60 * i) + side, rad(21))
            col = paint(col, sd, ph, c, grain("felt", 20 + 7 * i + int(side)), "stitch", thread=CREAM * .97)
    for k, a in enumerate((AX["pz"], AX["nz"])):
        sd, ph = disc(a, rad(22))
        col = paint(col, sd, ph, CREAM, grain("felt", 60 + k), "stitch", thread=CORAL * .9)
    return wear(col, 101)

def wicker():  # Dot
    col = MUSTARD * grain("rubber", 2)
    axes = [(a, rad(19.5)) for a in AX.values()]
    axes += [((x, y, z), rad(14.5)) for x in (1, -1) for y in (1, -1) for z in (1, -1)]
    for k, (a, r) in enumerate(axes):
        sd, ph = disc(a, r)
        col = paint(col, sd, ph, CREAM, grain("rubber", 30 + k), "mould")
    return wear(col, 102)

def cork():  # Hoop: rings round X, caps on +-X
    col = DEEP_TEAL * grain("rubber", 3)
    for k, (c, hw) in enumerate(((math.asin(-.517), .075), (0, .125), (math.asin(.517), .075))):
        sd, ph = hoop(AX["px"], c, hw)
        col = paint(col, sd, ph, CREAM, grain("rubber", 40 + k), "mould")
    for k, a in enumerate((AX["px"], AX["nx"])):
        sd, ph = disc(a, rad(17))
        col = paint(col, sd, ph, CORAL, grain("rubber", 50 + k), "mould")
    return wear(col, 103)

def patch():
    col = CREAM * grain("felt", 4) * .985
    for k, (a, c) in enumerate(((AX["px"], CORAL), (AX["nx"], CORAL), (AX["pz"], TEAL), (AX["nz"], TEAL),
                                (AX["py"], MUSTARD), (AX["ny"], MUSTARD))):
        sd, ph = disc(a, rad(28.6))
        col = paint(col, sd, ph, c, grain("felt", 70 + k), "stitch", thread=CREAM)
    return wear(col, 104)

def stripe():
    col = SKY * grain("rubber", 5)
    for k, a in enumerate((AX["px"], AX["py"])):
        sd, ph = hoop(a, 0, .21)
        col = paint(col, sd, ph, CREAM, grain("rubber", 80 + k), "mould")
    for k, a in enumerate((AX["pz"], AX["nz"])):
        sd, ph = disc(a, rad(21.5))
        col = paint(col, sd, ph, BLUE, grain("rubber", 90 + k), "mould")
    return wear(col, 105)

KINDS = dict(felt=felt, wicker=wicker, cork=cork, patch=patch, stripe=stripe)

def uvcheck():  # orientation aid for the Studio template: +X red, +Y green, +Z blue; minus axes are rings
    col = np.full((H, W, 3), .55)
    col[..., :] *= (1 - .25 * (np.abs(np.sin(LON * 12)) < .06))[..., None]
    for a, c, ring in (("px", (1, .1, .1), 0), ("nx", (1, .1, .1), 1), ("py", (.1, .8, .1), 0), ("ny", (.1, .8, .1), 1),
                       ("pz", (.1, .2, 1), 0), ("nz", (.1, .2, 1), 1)):
        sd, _ = disc(AX[a], rad(18))
        m = 1 - sstep(-.01, .01, sd)
        if ring: m = m * sstep(-.14, -.12, sd)
        col = col * (1 - m[..., None]) + np.array(c) * m[..., None]
    return col

def save(name, rgb, colorspace="sRGB"):
    h, w, _ = rgb.shape
    img = bpy.data.images.new(name, w, h, alpha=False)
    img.colorspace_settings.name = colorspace
    px = np.ones((h, w, 4), np.float32); px[..., :3] = np.clip(rgb, 0, 1)
    img.pixels.foreach_set(px.ravel())
    img.filepath_raw = os.path.join(OUT, name + ".png"); img.file_format = "PNG"
    img.save()
    return img

def normal_map():
    w, h = 256, 128
    eps = 1e-3
    d, lon, lat = dirs(w, h)
    def height(lo, la):
        p = np.stack([np.cos(la) * np.cos(lo), np.cos(la) * np.sin(lo), np.sin(la)], -1)
        return fbm(p, 34, 2, 300) + .25 * fbm(p, 10, 2, 310)
    hu = (height(lon + eps, lat) - height(lon - eps, lat)) / (2 * eps) / np.maximum(np.cos(lat), .2)
    hv = (height(lon, lat + eps) - height(lon, lat - eps)) / (2 * eps)
    fade = sstep(0, .35, np.cos(lat))  # flat at the poles
    s = .013
    n = np.stack([-s * hu * fade, -s * hv * fade, np.ones_like(hu)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * .5 + .5  # OpenGL (Y+) tangent normal

# ---------- scene ----------
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

def build_mesh():
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    ring = {}
    for j in range(1, RINGS):
        la = math.pi * (j / RINGS - .5)
        for i in range(SEG):
            lo = 2 * math.pi * i / SEG
            ring[i, j] = bm.verts.new((R * math.cos(la) * math.cos(lo), R * math.cos(la) * math.sin(lo), R * math.sin(la)))
    south, north = bm.verts.new((0, 0, -R)), bm.verts.new((0, 0, R))
    def face(vs, uvs):
        f = bm.faces.new(vs); f.smooth = True
        for l, uv in zip(f.loops, uvs): l[uvl].uv = uv
    for i in range(SEG):
        i1 = (i + 1) % SEG
        u0, u1 = i / SEG, (i + 1) / SEG
        for j in range(1, RINGS - 1):
            v0, v1 = j / RINGS, (j + 1) / RINGS
            face([ring[i, j], ring[i1, j], ring[i1, j + 1], ring[i, j + 1]], [(u0, v0), (u1, v0), (u1, v1), (u0, v1)])
        face([south, ring[i1, 1], ring[i, 1]], [((u0 + u1) / 2, 0), (u1, 1 / RINGS), (u0, 1 / RINGS)])
        face([north, ring[i, RINGS - 1], ring[i1, RINGS - 1]], [((u0 + u1) / 2, 1), (u0, 1 - 1 / RINGS), (u1, 1 - 1 / RINGS)])
    bm.normal_update()
    me = bpy.data.meshes.new("BumbleBall")
    bm.to_mesh(me); bm.free()
    return me

mesh = build_mesh()
mesh.calc_loop_triangles()
print("TRIS", len(mesh.loop_triangles), "VERTS", len(mesh.vertices),
      "outward", all(p.normal.dot(p.center) > 0 for p in mesh.polygons))

images = {k: save("ball-" + k, fn() * WARM) for k, fn in KINDS.items()}
nimg = save("ball-normal", normal_map(), "Non-Color")
save("ball-uvcheck", uvcheck())

def material(name, img):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.new("ShaderNodeTexImage"); tex.image = img
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = .85
    for nm in ("Specular IOR Level",):
        if nm in bsdf.inputs: bsdf.inputs[nm].default_value = .25
    nt_n = nt.nodes.new("ShaderNodeTexImage"); nt_n.image = nimg
    nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = .6
    nt.links.new(nt_n.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return m

ORDER = ["felt", "wicker", "cork", "patch", "stripe"]
TILT = dict(felt=(28, 0, 20), wicker=(20, 12, 15), cork=(0, -28, -62), patch=(22, 10, 30), stripe=(35, 0, 25))
balls = {}
for n, k in enumerate(ORDER):
    ob = bpy.data.objects.new("BumbleBall_" + k, mesh)
    scene.collection.objects.link(ob)
    ob.location = ((n - 2) * 3.1, 0, R)
    ob.rotation_euler = [rad(a) for a in TILT[k]]
    ob.data.materials.append(None) if not mesh.materials else None
    ob.material_slots[0].link = "OBJECT"
    ob.material_slots[0].material = material("Ball_" + k, images[k])
    balls[k] = ob

# export the bare sphere (upright, at the origin)
exp = bpy.data.objects.new("BumbleBall", mesh)
scene.collection.objects.link(exp)
for o in scene.objects: o.select_set(o is exp)
bpy.context.view_layer.objects.active = exp
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "ball.fbx"), use_selection=True, axis_forward="-Z", axis_up="Y",
                         global_scale=1.0, apply_unit_scale=True, use_mesh_modifiers=False, object_types={"MESH"},
                         add_leaf_bones=False, bake_anim=False, path_mode="STRIP", mesh_smooth_type="FACE")
exp.hide_render = True; exp.hide_viewport = True

# garden-ish light: matte grass, warm sun, blue sky fill
gm = bpy.data.meshes.new("Ground")
gm.from_pydata([(-60, -60, 0), (60, -60, 0), (60, 60, 0), (-60, 60, 0)], [], [(0, 1, 2, 3)])
ground = bpy.data.objects.new("Ground", gm); scene.collection.objects.link(ground)
gmat = bpy.data.materials.new("Grass"); gmat.use_nodes = True
gb = next(n for n in gmat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
gb.inputs["Base Color"].default_value = (.16, .30, .08, 1); gb.inputs["Roughness"].default_value = 1
gm.materials.append(gmat)
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN")); scene.collection.objects.link(sun)
sun.data.energy = 3.6; sun.data.angle = rad(3); sun.data.color = (1, .96, .88)
sun.rotation_euler = (rad(50), 0, rad(35))
world = bpy.data.worlds.new("Sky"); world.use_nodes = True; scene.world = world
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs["Color"].default_value = (.55, .72, 1, 1); bg.inputs["Strength"].default_value = .9
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); scene.collection.objects.link(cam); scene.camera = cam

def aim(pos, target):
    cam.location = pos
    cam.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()

scene.render.engine = "CYCLES"
scene.cycles.samples = 48; scene.cycles.use_denoising = True
try: scene.view_settings.view_transform = "Standard"
except TypeError as err: print(err)
scene.render.image_settings.file_format = "PNG"

def render(path, w, h):
    scene.render.resolution_x, scene.render.resolution_y, scene.render.resolution_percentage = w, h, 100
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)

if "--no-render" not in sys.argv:
    for k in ORDER:
        for kk, ob in balls.items(): ob.hide_render = kk != k
        c = balls[k].location
        cam.data.lens = 50
        aim((c.x + 3.3, c.y - 5.3, c.z + 2.6), (c.x, c.y, c.z - .1))
        render(os.path.join(OUT, "ball-%s-preview.png" % k), 512, 512)
    for ob in balls.values(): ob.hide_render = False
    cam.data.lens = 42
    aim((0, -17, 5.2), (0, 0, 1.0))
    render(os.path.join(OUT, "balls-row.png"), 1600, 420)
    # garden distance: the same row, small
    render(os.path.join(OUT, "balls-row-distance.png"), 560, 147)

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "balls.blend"))
print("DONE")
