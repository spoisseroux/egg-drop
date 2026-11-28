# Beta 47, shot 84: the terrace's rock face, closed (Fable, 2026-11-28)

Spencer: "You can still see a face missing here, you see the underside of the grass" (`shot-84-terrace-hole.png`;
Studio: `terrace-hole-grass-hidden.jpg`, `terrace-hole-only-terrace-grass.jpg`). It was candidate C of
`../qa-2026-11-28-beta46/PATH-ART.md`.

Art only: the terrace's builder, its FBX and its manifest. Nothing is uploaded, and the pack (`WorldFinish.rbxmx`,
`WorldFinishData.lua`, `world-finish-uploads.json`) is untouched, so `python scripts/build_world_finish_pack.py --check`
reads STALE until the terrace model is uploaded and read back. The path and den slices are not changed (their FBX and
manifests are byte-for-byte the committed ones).

Renders: `terrace-art/` (10 views, before and after, plain and "as Roblox"). Start with the four `SHEET-*.jpg`.
In the as-Roblox set the sky is magenta, the lawn's UNDERSIDE is flat red and the rock face's INNER side is flat orange,
so a hole cannot pass for grass or rock. `RIM-A` is shot 84's camera. Numbers: `terrace-art/probe-before.txt`,
`probe-after.txt`, `build-after.txt`, `gates-after.txt`.

## What was wrong (measured)

The tier is hollow under the lawn (the greybox floor, faces and skirts are hidden), so wherever the rock face stops
short of other rock, the eye goes in under the lawn. The face stopped short in four ways:

| # | Fault | Where (studs) | Before | After |
|---|---|---|---|---|
| 1 | **Shot 84's hole.** A face column that leaned out over the cliff path's tread simply ended there (round 9's rule), 6 to 11 studs over the top of the path's cut wall. Rim points 57 to 63. | x -36..-24, y 18..29, z -94..-81 | open; the lawn's underside in 10,014 eye rays in all | closed: the point moves back off the corridor and the column runs on down into the cut wall |
| 2 | The same hole's east end, by the den's mouth. Columns over the mouth end short on purpose, and nothing joined them to the long column beside them. | (-21, 28, -100), `RIM-B` | open | joined, and each short column drops onto the brow rock under it |
| 3 | **The whole outer side.** Columns ended when the live walk grid had no ground, which is everywhere along the outer rim (the lawn's edge stands at the island's rim, 33 studs over it). One or two rows of rock, then nothing. | rim points 84 to 150; `RIM-I`, `RIM-J` | open to the sky and to the lawn's underside (14,347 rays clean through) | a rock cliff down the island's own edge to its rim |
| 4 | Loose feet all round: columns ended 0.6 under the walk grid's ground, but the grid does not know the path's cut, so feet hung in the air over it; uneven neighbours were closed by a fan whose last edge ran up to 12 studs through the air in front of the wall, a slit behind it. | garden side and both ends | 72 open edges in plain view (175 studs of edge) | 0 |

Also found and closed from the terrace's side: an opening in the **path's** cut wall under the path's head
(about (-66, 22, -64)), through which the lawn's underside showed from the lawn far below at (-64, 7.6, -45): a sliver,
11 rays, plain only at a long lens.
The path slice is not changed; the terrace's columns that end in that wall now run on down behind it, so the opening
shows rock.

## What changed in the builder (`scripts/world_finish_terrace.py`, round 10)

- A column point that would stand over the path's corridor moves back toward the hill (0.2 steps) and the column goes on
  down; it no longer ends there. Nothing of the face is left out as "over the tread" any more (0 faces; it was the
  source of the hole).
- A column ends when its run has gone INTO the hill's own rock (the island's ground and cliffs, the path's wall, bed,
  rocks and backing, the den's mouth, lid and skin; not loose boulders, lip stones or the path's step stones), or under
  the walk grid's ground with rock really over it. Then it runs a root 3 studs further, straight down.
- A column that tucks into the path's cut wall runs a root down behind the wall to 0.6 over the lowest tread near it.
- Past the island's rim a point moves back until the island is under it, so the outer face comes down the island's edge
  (8 degrees of lean at most below 9 studs, rows of 2.5).
- Uneven neighbours close in a strip along the hill's surface, not a fan to one point. By the den's mouth too.
- A rock soffit under the lawn's rim: from the lip ring in to 1.6 studs inside the lawn's edge, 0.3 under the lawn
  (narrower or absent in the stairs' notch). Looking straight up from under the rim you meet rock, never the lawn.
- The grass tongues are laid on the face's columns as before (not on the new roots).

The lawn itself is not changed: its edge is now tucked behind rock everywhere instead.

## Meshes that changed

One Model per slice, so every mesh in `world-finish-terrace.fbx` gets a new id on upload; the list is what actually
differs. 8 parts, the same names.

| Mesh | Change | Tris | Size (x, y, z) | Centre |
|---|---|---|---|---|
| `W7_F_TerraceFace__cliff_rock` | Closed all the way round (above); soffit added. Much taller: it now reaches the island's rim on the outer side. | 1,156 → 3,977 | 92.45 × 18.53 × 82.67 → **95.25 × 40.63 × 86.02** | (-60.76, 19.79, -96.98) → **(-61.26, 8.73, -98.65)** |
| `W7_F_TerraceTongues__grass` | The third tongue lies on face that now exists under it; a hair wider. | 20 → 22 | 15.27 × 5.15 × 11.52 → 15.31 × 5.15 × 11.52 | x -37.60 → -37.58 |

Unchanged (same triangles, size and centre in the manifest): `W7_F_Terrace__grass` (the lawn), `W7_F_TerraceEarth__dirt_path`,
`W7_F_TerraceRocks__cliff_rock`, `W7_F_TerraceSlab__boulder_rock`, `W7_F_TerraceLog__bark`, `W7_F_TerraceTrunk__bark`.
`place` (lips, tufts, boxes, log, trunk, crown, dressTier) is unchanged.

`world-finish-terrace.json` differs only in those two rows and the `report` totals (`fixedTotal` 4,851 → 7,666 before
sliver cleaning).

## Template and runtime properties

- No property changes. Every terrace part is still `doubleSided`, the face still casts a shadow, nothing collides.
- Names are unchanged, so the templates stay unique per slice. The terrace still borrows the path's lip kit by name.
- The FBX import turn is unchanged: the pack still applies `TURN` (Ry pi) to every mesh. After the readback, check a
  LookVector on `W7_F_TerraceFace__cliff_rock` before trusting the pack. Its readback `meshSize` will change shape: the
  y share is now far larger (40.6 of 95.2 studs, where it was 18.5 of 92.5), so the old row in
  `world-finish-readback-terrace.json` cannot be reused for it.
- The face is an open sheet wound with its normals toward the hill, as it always was (round 10 keeps the winding).

## How it was built

```
blender -b --factory-startup assets/art-source/environment/world1-mockup-v7-import.blend \
    --python scripts/build_world_v7_chunks.py -- --beta      (WORLD_V7_PREVIEW_BLEND=<tmp>/preview.blend; then restore world-v7-beta.fbx)
blender -b --factory-startup <tmp>/preview.blend --python scripts/build_world_finish_art.py -- den --no-bake --save <tmp>/den.blend
blender -b --factory-startup <tmp>/den.blend     --python scripts/build_world_finish_art.py -- path --renders <dir> --save <tmp>/path.blend
        (then `git checkout -- assets/world/world-finish/world-finish-den.fbx world-finish-path.fbx`: only their bytes change)
blender -b --factory-startup <tmp>/path.blend    --python scripts/build_world_finish_art.py -- terrace --renders <dir> --save <tmp>/all.blend
```

The terrace must be built on the scene with the den and the path in it: its columns now end by meeting their rock.
The manifest comes out identical on a second and a third build.

| Gate | Result |
|---|---|
| `probe_world_finish_terrace_holes.py` on `all.blend` (new) | **PASS**: UNDER 0, FAR 0, EDGE 0, SOFFIT 0, CORRIDOR 0 (2,283,637 view rays and 596,445 edge rays from 956 eyes). The beta 47 build FAILS it: UNDER 10,014, FAR 14,347, EDGE 5,135 (72 edges), SOFFIT 341 at 120 of 160 rim points. |
| `check_world_finish_mesh.py -- terrace` | PASS: no flipped edge, no open edge on a solid, no sliver |
| `probe_world_finish_path_holes.py` on `all.blend` | PASS (VOID 0, THROUGH 0, SLIT 0, ENDS 0, stub covered): the path reads as before with the new terrace over it |
| Corridor | 0 polygons of the face or the tongues over a tread within 6.5 of head room |

New scripts:

- `scripts/probe_world_finish_terrace_holes.py`: the see-through gate. 956 eyes (the path every 1.2 studs, three across,
  3 and 9 over the tread; a 5-stud grid of the ground within 45 studs of the lawn's edge, the outer side included) look
  at a ring of points under the lawn's edge. UNDER: the lawn's underside. FAR: clean through the hill. EDGE: a loose
  open edge of the face in plain view of four eyes or more. SOFFIT: straight up from under the rim. CORRIDOR: rock in
  the walking corridor.
- `scripts/render_world_finish_terrace_views.py`: these views (`--as-roblox`, `--view NAME eye look [--lens MM]`).

The probe lists 34 "glints" in the after build (an open edge seen by one to three eyes; 49 sightings in 596,445 edge
rays). They are the new roots seen through hairlines in the path's and the den's own rock, in line with one or two
grid eyes; I rendered the worst of them zoomed in and what shows is rock. They are listed in `probe-after.txt`, not
failed.

## What to check in Studio after the upload

1. **Shot 84's view**: camera (-18, 10, -70) toward (-40, 18, -95). The rock runs unbroken from the lawn's lip down to the
   path's wall. No flat green patch. Hide `W7_F_Terrace__grass` and look again: rock, not the trees behind.
2. From the path's foot looking straight up at the rim, (-20, 8, -86) toward (-28, 26, -91.5) (`RIM-B`): the two holes
   by the den's west flank are gone.
3. Walk the first shelf and the upper shelf looking up at the rim overhead (`RIM-D`, `RIM-E`): the face now comes down
   to the cut wall as a sheer rock curtain where the rim stands close over the path. Check it does not read as a slab
   hanging over the walk (it stops 0.6 clear of the tread's inner edge), and that the rock's texture runs clean where it
   meets `W7_F_PathWall__cliff_rock` (two rock meshes cross there; look for z-fighting).
4. The stairs' head (`RIM-F`) and under the landing from the upper shelf at about (-58, 22, -55) looking at
   (-68, 26, -62): no green slit beside the landing stone.
5. Over the den's mouth from the lawn (`RIM-G`): nothing new hangs into the arch (the columns still end over the brow;
   they only drop onto the brow's rock now).
6. **The outer side** (`RIM-I`, `RIM-J`): fly the camera round the back of the hill. It is now one rock cliff from the
   lawn's lip down the island's edge to its rim, where it was two rows of rock over an open hollow. This is the big
   visible change: judge the look (a plain, tall face; the map is the same continuous one as the garden side).
7. The lawn's rim from below anywhere: lip, then rock. If any green shows under the lip, tell me where.
8. Night: the face still casts a shadow and is three times the area; look at the hill at night once for a new dark band.

## Not done

- No upload, readback or repack. `WorldFinish.spec.lua` was not run (it needs the pack).
- The "before" renders are the current builder on the round 9 path (they reproduce shot 84 exactly); I did not re-import
  the uploaded FBX.
- The lawn's mesh is simplified at the corner of the stairs' notch (two of its edge points are merged, up to 0.6 off the
  rock lip's corner there). Old, tiny, and now over the soffit's rock; left alone.
- `TODO.md` and `V3-TEST-PASS.md` are the primary agent's to update when this lands on the beta.
