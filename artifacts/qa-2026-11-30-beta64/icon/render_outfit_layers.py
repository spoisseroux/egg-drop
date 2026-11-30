"""Outfit layers for the dressed icon (Blender, background; Fable 2026-11-30). Nothing is saved to the .blend.

Renders the game's own wardrobe meshes from pet-bear-attachments.blend, from one camera turned to match the
Studio cut-out of the Bear's head that the icon uses (captures/S3.png). Each item is rendered alone with the
Bear held out, so the Bear hides the parts of it that sit behind him. build_icon_m.py lays them on the cut-out.

Usage (repo root):
  blender -b --factory-startup assets/art-source/pets/pet-bear-attachments.blend \
      --python artifacts/qa-2026-11-30-beta64/icon/render_outfit_layers.py -- OUTDIR YAW PITCH ROLL [SIZE]
Outputs in OUTDIR: ref.png (the bare Bear, for lining up) and layer-<item>.png for each item in ITEMS.
"""
import json
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "scripts", "deck_art"))
import render_book_icons as rb  # noqa: E402

ITEMS = ("beanie", "partyhat", "sunhat", "flowercrown", "specs", "starstud", "bellcollar", "beads")
# Colours per mesh-name fragment, from the game's own rows: the Pom Beanie's red with its pink trim, and so on.
TARGET = (1.04, -0.05, 1.10)
SCALE = 1.3

args = sys.argv[sys.argv.index("--") + 1:]
out = os.path.abspath(args[0])  # Blender reads a relative path against the drive root
yaw, pitch, roll = (float(v) for v in args[1:4])
size = int(args[4]) if len(args) > 4 else 1024
os.makedirs(out, exist_ok=True)

rb.SIZE = size
scene, cam = rb.setup_scene()
scene.render.resolution_x = scene.render.resolution_y = size
defaults = [o for o in bpy.data.objects if o.type == "MESH" and not o.hide_render and o.name.startswith("PetBear__")
            and "Charm" not in o.name]
for o in bpy.data.objects:
    if o.type == "MESH":
        o.hide_render = True
body = rb.flat("book_body", "#F6F2EC", rough=0.62, spec=0.35)
second = rb.flat("book_secondary", rb.SECONDARY, rough=0.55)
for o in bpy.data.objects:
    if o.type != "MESH":
        continue
    for slot in o.material_slots:
        if slot.material and slot.material.name == "petBear__body":
            slot.material = body
        elif slot.material and slot.material.name in ("petBear__secondary", "petBear__wing"):
            slot.material = second

rb.frame(cam, TARGET, SCALE, yaw, pitch, roll)
for o in defaults:
    o.hide_render = False
rb.render(scene, os.path.join(out, "ref.png"))

manifest = json.load(open(rb.MANIFEST, encoding="utf-8"))
for item in manifest["items"]:
    if item["id"] not in ITEMS:
        continue
    pieces = [bpy.data.objects["Pet" + p["mesh"]] for p in item["pieces"]]
    for o in pieces:
        o.hide_render = False
    for o in defaults:
        o.is_holdout = True
    rb.render(scene, os.path.join(out, "layer-" + item["id"] + ".png"))
    for o in defaults:
        o.is_holdout = False
    for o in pieces:
        o.hide_render = True
print("done", out, yaw, pitch, roll)
