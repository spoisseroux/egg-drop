"""Review views of the terrace's rock face from below and around its rim (Spencer beta 47, shot 84), in BACKGROUND
Blender on the scene build_world_finish_art.py terrace saved (--save, with --renders so the kit copies are placed and
the Studio look is on):

  blender -b <all-built.blend> --python scripts/render_world_finish_terrace_views.py -- --out DIR [--tag before]
          [--as-roblox]   (one-sided meshes drawn one-sided, the sky magenta to the camera; and the lawn's UNDERSIDE
                           drawn flat red and the rock face's INNER side flat orange, so a hole in the face shows as red,
                           orange or magenta, never as plausible green or rock)
          [--only LABEL,LABEL]
          [--view NAME ex,ey,ez lx,ly,lz [--lens MM]]   (one more view, by eye and look-at point; with --only NAME,
                                                         that one alone)

Views (Roblox studs; s(d) is the cliff path's centre at plan distance d; T(s, t) the tier frame):
  RIM-A   Spencer's shot 84: from the lawn by the cliff path up at the rim over the path's foot
  RIM-B   from the path's foot straight up at the rim (the hole at x -36..-24, y 18..29, z -94..-81)
  RIM-C   from the lawn, the garden side of the hill whole
  RIM-D   from the first shelf (d 20) up at the rim overhead
  RIM-E   from the upper shelf (d 42) at the rim beside it
  RIM-F   from the return flight (d 84) at the rim by the stairs' notch
  RIM-G   from the lawn at the north-east end over the den's mouth
  RIM-H   the south-west end from the turn pocket's side
  RIM-I   the outer side from the island's west ground
  RIM-J   the outer side from far off (nowhere a player stands; the camera can)
"""
import json
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import cliff_den_sculpt as S  # noqa: E402
import world_finish_scene as W  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = str(Path(ARGS[ARGS.index("--out") + 1]).resolve())
TAG = ARGS[ARGS.index("--tag") + 1] if "--tag" in ARGS else ""
ONLY = ARGS[ARGS.index("--only") + 1].split(",") if "--only" in ARGS else None
AS_ROBLOX = "--as-roblox" in ARGS
MANIFESTS = Path(ARGS[ARGS.index("--manifests") + 1]) if "--manifests" in ARGS else ROOT / "assets/world/world-finish"
LAWN = "W7_F_Terrace__grass"


def s_at(d):
    return min(S.path_samples(), key=lambda s: abs(s["d"] - d))


def at(d, a=0.0, up=0.0, along=0.0):
    s = s_at(d)
    return (s["x"] + s["out"][0] * a + s["dir"][0] * along, s["h"] + up, s["z"] + s["out"][1] * a + s["dir"][1] * along)


def views():
    T = W.T
    return {
        "RIM-A": ((-18.0, 10.0, -70.0), (-40.0, 18.0, -95.0), 20),
        "RIM-B": (at(1, 1.5, 3.0), (-28.0, 26.0, -91.5), 16),
        "RIM-C": ((-4.0, 10.0, -58.0), (-44.0, 20.0, -84.0), 20),
        "RIM-D": (at(20, 1.0, 3.0), at(30, -6.0, 14.0), 16),
        "RIM-E": (at(42, 1.0, 4.0), at(52, -6.0, 6.0), 16),
        "RIM-F": (at(84, 0.0, 5.0, -2.0), (-73.0, 28.0, -61.0), 16),
        "RIM-G": ((2.0, 9.0, -74.0), (-22.0, 24.0, -100.0), 20),
        "RIM-H": (T(62, 30, 20.0), T(36, 4, 24.0), 20),
        "RIM-I": ((-112.0, 8.0, -82.0), (-80.0, 20.0, -110.0), 20),
        "RIM-J": (T(0, -85, 30.0), T(0, -22, 20.0), 20),
    }


def one_sided():
    """Draw the scene as Roblox does: a mesh whose manifest row is not doubleSided shows its front faces only."""
    rows = []
    for sl in ("path", "den", "terrace"):
        rows += json.loads((MANIFESTS / f"world-finish-{sl}.json").read_text())["parts"]
    single = {r["name"] for r in rows if r["look"].get("kind") != "copy" and not r.get("doubleSided")}
    kits = {"WF_Lip": "W7_F_Lip1__boulder_rock", "WF_Boulder": "W7_F_Lip1__boulder_rock",
            "WF_TLip": "W7_F_Lip1__boulder_rock"}
    for o in bpy.data.objects:
        if o.type != "MESH":
            continue
        one = o.name in single or any(o.name.startswith(k) and v in single for k, v in kits.items())
        if not one:
            continue
        for slot in o.material_slots:
            if slot.material and not slot.material.name.endswith("_1S"):
                m = bpy.data.materials.get(slot.material.name + "_1S")
                if m is None:
                    m = slot.material.copy()
                    m.name = slot.material.name + "_1S"
                    m.use_backface_culling = True
                slot.material = m
    return single


def mark_back(name, rgb, tag, front=False):
    """One side of a double-sided mesh in a flat warning colour: its back, or its front when `front`."""
    o = bpy.data.objects.get(name)
    if o is None or not o.material_slots or o.material_slots[0].material is None:
        return
    m = o.material_slots[0].material.copy()
    m.name = tag
    nt = m.node_tree
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    top = out.inputs["Surface"].links[0].from_socket
    warn = nt.nodes.new("ShaderNodeEmission")
    warn.inputs[0].default_value = rgb + (1,)
    warn.inputs[1].default_value = 1.0
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    mix = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(geo.outputs["Backfacing"], mix.inputs[0])
    nt.links.new(top, mix.inputs[2 if front else 1])
    nt.links.new(warn.outputs[0], mix.inputs[1 if front else 2])
    nt.links.new(mix.outputs[0], out.inputs["Surface"])
    o.data = o.data.copy()
    o.data.materials.clear()
    o.data.materials.append(m)


def faces_inward(name):
    """Do the mesh's normals point at the tier's middle, by area? (The rock face is an open sheet wound that way: its
    inner side is its FRONT.)"""
    o = bpy.data.objects.get(name)
    if o is None:
        return False
    tally = 0.0
    c0 = W.bl((S.TIER_C[0], 0.0, S.TIER_C[1]))
    for p in o.data.polygons:
        c = o.matrix_world @ p.center
        nrm = o.matrix_world.to_3x3() @ p.normal
        tally += p.area * (1 if nrm.x * (c.x - c0.x) + nrm.y * (c.y - c0.y) > 0 else -1)
    return tally < 0


def mark_underside():
    """The lawn's underside in flat red; the rock face's inner side in flat orange (seen only through a hole in it,
    or where the sheet folds back on itself)."""
    mark_back(LAWN, (1.0, 0.0, 0.0), "WF_LawnUnderMarked")
    face = "W7_F_TerraceFace__cliff_rock"
    mark_back(face, (1.0, .45, 0.0), "WF_FaceInnerMarked", front=faces_inward(face))


def main():
    Path(OUT).mkdir(parents=True, exist_ok=True)
    single = one_sided() if AS_ROBLOX else set()
    if AS_ROBLOX:
        mark_underside()
    todo = views()
    if "--view" in ARGS:
        i = ARGS.index("--view")
        todo[ARGS[i + 1]] = (tuple(float(v) for v in ARGS[i + 2].split(",")),
                             tuple(float(v) for v in ARGS[i + 3].split(",")),
                             float(ARGS[ARGS.index("--lens") + 1]) if "--lens" in ARGS else 16)
    for label, (eye, look, lens) in todo.items():
        if ONLY and label not in ONLY:
            continue
        name = label + ("-" + TAG if TAG else "") + ("-as-roblox" if AS_ROBLOX else "")
        cam = W.setup(resolution=(1280, 720))
        if AS_ROBLOX:
            # magenta to the camera only: the scene is still lit by the noon sky
            nt = bpy.context.scene.world.node_tree
            bg = nt.nodes["Background"]
            out = next(n for n in nt.nodes if n.type == "OUTPUT_WORLD")
            seen = nt.nodes.new("ShaderNodeBackground")
            seen.inputs[0].default_value = (1.0, 0.0, 1.0, 1)
            seen.inputs[1].default_value = 1.0
            path = nt.nodes.new("ShaderNodeLightPath")
            mix = nt.nodes.new("ShaderNodeMixShader")
            nt.links.new(path.outputs["Is Camera Ray"], mix.inputs[0])
            nt.links.new(bg.outputs[0], mix.inputs[1])
            nt.links.new(seen.outputs[0], mix.inputs[2])
            nt.links.new(mix.outputs[0], out.inputs["Surface"])
        cam.data.lens = lens
        cam.location = W.bl(eye)
        cam.rotation_euler = (W.bl(look) - W.bl(eye)).to_track_quat("-Z", "Y").to_euler()
        bpy.context.scene.render.filepath = f"{OUT}/{name}.png"
        bpy.ops.render.render(write_still=True)
        print("TERRACEVIEW", name, [round(v, 2) for v in eye], "->", [round(v, 2) for v in look])
    if AS_ROBLOX:
        print("TERRACEVIEW one-sided:", sorted(single))


main()
