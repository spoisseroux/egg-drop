"""Review views of the cliff path's foot and head (Spencer beta 46 notes 3 and 4), in BACKGROUND Blender on the scene
build_world_finish_art.py path saved (--save, with --renders so the kit copies are placed and the Studio look is on):

  blender -b <path-built.blend> --python scripts/render_world_finish_path_views.py -- --out DIR [--tag before]
          [--as-roblox]  (a mesh whose manifest row is not doubleSided is drawn one-sided, and the sky is magenta, so
                          anything the player would see through shows as magenta)
          [--only LABEL,LABEL]

Views (Roblox studs; s(d) is the path's centre at plan distance d):
  BOTTOM-A   behind a player at the foot, up the first flight (shot-80's view)
  BOTTOM-B   from the lawn in front of the foot, at the foot and the west flank
  BOTTOM-C   from shelf 1 back down at the foot
  BOTTOM-D   from the first shelf at the west flank's hole (-37.5, 9.4, -93.9)
  BOTTOM-E   a camera 4 studs inside the cut wall by the foot (nothing on the path stops the camera)
  BOTTOM-F   from the lawn up at the cliff over the foot (note 4's "chunk")
  TOP-A      from the turn pocket up the return flight
  TOP-B      from the terrace back down the return flight
  TOP-C      from the turn at the hole under the flight (-71.9, 22.4, -58)
  TOP-D      a camera 4 studs inside the hill beside the return flight
  TOP-E      from the upper shelf at the turn and the return flight's outer cheek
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


def s_at(d):
    return min(S.path_samples(), key=lambda s: abs(s["d"] - d))


def at(d, a=0.0, up=0.0, along=0.0):
    s = s_at(d)
    return (s["x"] + s["out"][0] * a + s["dir"][0] * along, s["h"] + up, s["z"] + s["out"][1] * a + s["dir"][1] * along)


def views():
    return {
        "BOTTOM-A": (at(0, -1.5, 5.5, -5.0), at(16, 0, 2.0), 20),
        "BOTTOM-B": ((-10.0, 9.0, -84.0), (-30.0, 9.0, -90.0), 20),
        "BOTTOM-C": (at(17, 0, 5.0), at(2, 0, 1.0), 20),
        "BOTTOM-D": (at(12, 2.0, 5.0), (-37.5, 9.4, -93.9), 20),
        "BOTTOM-E": (at(3, -8.5, 5.0), at(9, 0, 2.0), 16),
        "BOTTOM-F": ((-12.0, 6.5, -76.0), (-32.0, 18.0, -92.0), 18),
        "TOP-A": (at(69, 0, 5.0), at(85, 0, 2.5), 20),
        "TOP-B": (at(88, 0, 5.5, 5.0), at(78, 0, 1.0), 20),
        "TOP-C": (at(66, 2.0, 4.0), (-71.9, 22.4, -58.0), 20),
        "TOP-D": (at(82, -7.0, 5.0), at(86, 0, 2.0), 16),
        "TOP-E": (at(58, 0, 5.0), at(80, 0, 2.0), 20),
    }


def one_sided():
    """Draw the scene as Roblox does: a mesh whose manifest row is not doubleSided shows its front faces only."""
    rows = []
    for sl in ("path", "den", "terrace"):
        rows += json.loads((ROOT / f"assets/world/world-finish/world-finish-{sl}.json").read_text())["parts"]
    single = {r["name"] for r in rows if r["look"].get("kind") != "copy" and not r.get("doubleSided")}
    kits = {"WF_Lip": "W7_F_Lip1__boulder_rock", "WF_Boulder": "W7_F_Lip1__boulder_rock"}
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


IDS = [("W7_F_PathRocks", "#E53935"), ("W7_F_PathBacking", "#FB8C00"), ("W7_F_PathWall", "#FDD835"),
       ("W7_F_PathFoot", "#8D6E63"), ("W7_F_PathSteps", "#FFFFFF"), ("W7_F_PathBed", "#00ACC1"),
       ("W7_F_PathGrass", "#7CB342"), ("W7_F_PathSkin", "#26C6DA"), ("W7_F_PathOver", "#1E88E5"),
       ("W7_F_Path__", "#D7B899"), ("W7_CD_Region", "#8E24AA"), ("W7_CD_Ground", "#2E7D32"),
       ("WF_Lip", "#F06292"), ("WF_Boulder", "#F8BBD0"), ("WF_Stake", "#5D4037"), ("W7_F_Den", "#3949AB"),
       ("W7_F_Over", "#90CAF9"), ("W7_F_TerraceFace", "#00897B"), ("W7_F_TerraceRocks", "#EF6C00"),
       ("W7_F_Terrace", "#C0CA33"), ("WF_TLip", "#F06292"), ("W7_CD_Rocks", "#78909C"), ("W7_CD_Landmarks", "#B0BEC5")]


def id_colours():
    """--ids: every path part in its own flat colour (the legend is IDS), so a render says which mesh a shape is."""
    import world_finish_lib as L
    mats = {}
    for o in bpy.data.objects:
        if o.type != "MESH":
            continue
        hexc = next((c for p, c in IDS if o.name.startswith(p)), None)
        if hexc is None:
            continue
        if hexc not in mats:
            mats[hexc] = L.material("ID_" + hexc, L.hexrgb(hexc), rough=1.0)
        o.data = o.data.copy()
        o.data.materials.clear()
        o.data.materials.append(mats[hexc])


def main():
    Path(OUT).mkdir(parents=True, exist_ok=True)
    if "--ids" in ARGS:
        id_colours()
    single = one_sided() if AS_ROBLOX else set()
    for label, (eye, look, lens) in views().items():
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
        print("PATHVIEW", name, [round(v, 2) for v in eye], "->", [round(v, 2) for v in look])
    if AS_ROBLOX:
        print("PATHVIEW one-sided:", sorted(single))


main()
