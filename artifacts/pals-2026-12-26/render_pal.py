"""Renders for the six new pals (2026-12-26). Nothing is saved back.
  blender -b assets/art-source/pets/pet-<species>.blend --python artifacts/pals-2026-12-26/render_pal.py
Same camera, lights and scale as artifacts/v2-bunny-production/render_bunny.py (350 px per stud, orthographic),
so these frames sit beside the Bear's and the Bunny's. Set PAL_ONLY=<text> to render only frames whose name contains it.
"""
import bpy, math, os
from mathutils import Matrix
ONLY = os.environ.get("PAL_ONLY", "")
HERE = os.path.dirname(os.path.abspath(__file__)); RAW = os.path.join(HERE, "raw"); os.makedirs(RAW, exist_ok=True)
scene = bpy.context.scene
root = next(o for o in bpy.data.objects if o.name.startswith("Pet") and "__" not in o.name and o.type == "EMPTY")
P = root.name + "__"; NAME = root.name[3:].lower(); root.location = (0, 0, 0)

def lin(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((v / 12.92) if v <= .04045 else ((v + .055) / 1.055) ** 2.4) for v in c) + (1.0,)
def palette(primary, secondary):
    for n in bpy.data.node_groups["PetPalette"].nodes:
        if n.type == "RGB": n.outputs[0].default_value = lin(primary if n.name == "Primary" else secondary)
WHITE, HONEY = ("#FFFFFF", "#A8A5AE"), ("#FFD98A", "#FFB9B0")
SIG = (root.get("primary", "#FFC6B8"), root.get("secondary", "#FFF6EC"))          # the pal's signature colours (build_pals.py)

for o in list(scene.objects):
    if o.type in ("LIGHT", "CAMERA"): bpy.data.objects.remove(o)
world = bpy.data.worlds.new("StudyWorld"); scene.world = world; world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND"); bg.inputs[0].default_value = lin("#F1ECE6"); bg.inputs[1].default_value = .8
def light(name, energy, rot):
    d = bpy.data.lights.new(name, "SUN"); d.energy = energy; d.angle = math.radians(25)
    o = bpy.data.objects.new(name, d); scene.collection.objects.link(o); o.rotation_euler = [math.radians(v) for v in rot]; o.location = (0, 0, 4)
light("Key", 2.4, (52, 0, -32)); light("Fill", .8, (60, 0, 140))
cam_d = bpy.data.cameras.new("StudyCam"); cam_d.type = "ORTHO"; cam = bpy.data.objects.new("StudyCam", cam_d); scene.collection.objects.link(cam); scene.camera = cam
r = scene.render; r.film_transparent = True; r.image_settings.file_format = "PNG"; r.image_settings.color_mode = "RGBA"
try: scene.view_settings.view_transform = "Standard"
except TypeError: pass
try: scene.eevee.taa_render_samples = 48
except Exception: pass
for c in bpy.data.collections: c.hide_render = False

DEFAULT = ("Body", "Head", "EarL", "EarR", "EarInnerL", "EarInnerR", "Muzzle", "Nose", "Mouth", "EyeL", "EyeR", "BlushL", "BlushR", "Tail", "HandL", "HandR", "FootL", "FootR")
SWAPS = {"Eyes": ("EyeL", "EyeR"), "Mouth": ("Mouth",), "Tail": ("Tail",)}
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
A = lambda n: bpy.data.objects[P + "Anchor_" + n]
REST = {n: A(n).matrix_basis.copy() for n in ("EarL", "EarR", "HelixL", "HelixR", "LobeL", "LobeR")}
HAT_TILT = A("EarL").get("hatTiltDeg", 0)
def ears(tip_deg):
    for tag, sign in (("L", -1), ("R", 1)):
        pivot = REST["Ear" + tag].translation
        turn = Matrix.Translation(pivot) @ Matrix.Rotation(math.radians(sign * tip_deg), 4, "Y") @ Matrix.Translation(-pivot)
        for n in ("Ear", "Helix", "Lobe"): A(n + tag).matrix_basis = turn @ REST[n + tag]
def wear(items=(), extra=()):
    hidden = set(); hat = False
    for o in meshes:
        if o.get("item") in items and o.get("slot") in SWAPS: hidden.update(SWAPS[o["slot"]])
        if o.get("item") in items and o.get("slot") == "Hat" and not o.get("openCrown"): hat = True
    for o in meshes:
        name = o.name[len(P):] if o.name.startswith(P) else None
        on = name is not None and ((name in DEFAULT and name not in hidden) or o.get("item") in items or name in extra)
        o.hide_render = not on; o.hide_viewport = False
    ears(HAT_TILT if hat else 0)
PPU = 350
def shot(name, deg, size=980, z=1.0):
    if ONLY and ONLY not in name: return
    root.rotation_euler.z = math.radians(deg)
    r.resolution_x = r.resolution_y = size; r.resolution_percentage = 100
    cam_d.ortho_scale = size / PPU; cam.location = (0, -10, z); cam.rotation_euler = (math.radians(90), 0, 0)
    r.filepath = os.path.join(RAW, "%s-%s.png" % (NAME, name)); bpy.ops.render.render(write_still=True)

palette(*SIG); wear()
for name, deg in (("front", 0), ("threeq", -35), ("side", -90), ("back", 180), ("threeq-back", 145), ("threeq-left", 35)): shot("turn-" + name, deg)
palette(*WHITE); wear()
for name, deg in (("front", 0), ("threeq", -35)): shot("neutral-" + name, deg)
palette(*SIG); wear(("sunhat", "hoodie", "bellcollar", "starstud"))
for name, deg in (("front", 0), ("threeq", -35), ("back", 145)): shot("sunhat-" + name, deg)
palette(*SIG); wear(("beanie", "beads"), ("WingL_S5", "WingR_S5", "HornL_S5", "HornR_S5"))
for name, deg in (("front", 0), ("back", 145)): shot("grown-" + name, deg)
print("RENDERED", NAME)
