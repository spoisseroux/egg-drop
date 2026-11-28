# Beta 46 notes 3-5: the cliff path art, rebuilt (Fable, 2026-11-28)

Answers `WORLD-ART-NEEDS.md` sections 1 and 2. Art only: the builders, two FBX files and two manifests. Nothing is
uploaded, and the pack (`WorldFinish.rbxmx`, `WorldFinishData.lua`, `world-finish-uploads.json`) is untouched, so
`python scripts/build_world_finish_pack.py --check` reads STALE until the two models are uploaded and read back.

Renders: `path-art/` (11 views, before and after, plain and "as Roblox": one-sided meshes drawn one-sided, sky magenta).
Start with the four `SHEET-*.jpg`. Numbers: `path-art/probe-before.txt`, `probe-after.txt`, `build-after.txt`.

## What was wrong (measured, not guessed)

| # | Fault | Where | Measure before | After |
|---|---|---|---|---|
| 1 | A slit beside the foot's steps, straight down to the island's underside. The steps stopped 0.1 short of each tread edge and the wall's talus began 0.05 inside it; the lawn under that flight is carved away. This is the blue line beside the steps in shot-80. | hill side of the foot flight, d 4.2 to 7.2 (about x -23 to -26, z -91 to -89) | 0.03 to 0.04 studs wide, 38 to 41 studs deep | closed |
| 2 | The same along the return flight, onto ground 3 studs down. | hill side, d 75.5 to 80.9 | 0.08 to 0.14 wide | closed |
| 3 | A wedge-shaped hole at the head: the last step stopped at the path's last sample and the terrace's lawn starts further on. | past (-71.5, 29, -60.6), lawn side | up to 2.1 studs long, 12.4 to 13.8 deep | closed (landing stone) |
| 4 | One-sided rock seen from behind. Nothing on the path stops the camera (art does not collide, boxes are invisible), so it goes inside the rocks. | the foot boulder, d 4.8 to 12; the return flight's cheek rocks at (-72, 25, -52) | 8,360 of 526,500 eye rays in 102 cells | 0 |
| 5 | The boulder over the marble stub stood 3.8 studs over the tread for 7 studs of the first shelf. Its collision box is trimmed off the tread, so players walked through it. | (-22, 4.97, -78), 8.9 x 9.3 x 10.7 | 3.79 inside the edge | 0.63 (a lip stone's allowance is 0.75); the stub is still buried |
| 6 | The den's backing masses stood through the path's cut wall as blades over the foot's inner edge. The old keep-out stopped dead at the first sample and at 7 studs up, and sheared whatever crossed those lines. | x -41 to -25, y 8 to 25, z -101 to -84 | see `BOTTOM-A-before` | pressed to the wall, 0.6 proud at most |
| 7 | Drawn steps up to 0.54 off the ramp (the collision). | both flights | 0.543 | 0.239 |
| 8 | Two backing masses dropped at the foot. | (-32.79, 2.48, -90.27), (-35.02, 4.57, -93.09) | dropped | kept (7 of 7) |

The two holes the build report lists are swept island shards; both are now backed and say so in the report
(`holesBacked`: each hole's middle is 3.2 studs from its mass's centre; a mass is 5 x 4 x 2.5 in radius).

## Meshes that changed

Both FBX files changed, so both models go up again. One Model per slice, so every mesh in them gets a new id; the list
is what actually differs.

### `world-finish-path.fbx` (path slice, 24 parts, was 23)

| Mesh | Change | Tris |
|---|---|---|
| `W7_F_PathSteps__boulder_rock` | Recut by height: 6 steps at the foot, 16 on the return leg, each rising 0.37 at most. Ends tucked 0.25 past the tread's edges. A landing stone 3.6 studs past the head, 0.03 under the path's end. | 852 → 1,788 |
| `W7_F_PathBed__cliff_rock` | **New.** One rock sheet under the tread (0.35 under), the steps, the wall's foot and the skirt. Never seen whole; it is what a hairline gap now shows instead of sky. Double-sided, no shadow. | 148 |
| `W7_F_PathRocks__cliff_rock` | Pressed out of the corridor with a rule that eases off in every direction (no blades). Still one closed solid. Double-sided. | 2,894 → 2,900 |
| `W7_F_PathBacking__cliff_rock` | Seven masses, not five. Foot pressed flat at y 3.5 instead of cut open. Double-sided. | 1,600 |
| `W7_F_Lip1` to `Lip5__boulder_rock` | Geometry the same. Double-sided. | 80 each |

Unchanged geometry and flags: `W7_F_Path__dirt_path`, `PathGrass`, `PathWall`, `PathFoot`, `Stake`, `PathSkin`, the
re-cut copies (`W7_CD_Ground__grass`, `__ground`, `W7_CD_Region__cliff_rock`, `__grass`) and the five `W7_F_PathOverRocks__*`.

### `world-finish-den.fbx` (den slice, 23 parts)

| Mesh | Change | Tris |
|---|---|---|
| `W7_F_DenMouth__cliff_rock` | Its masses by the path's foot are held behind the path wall's own section. Double-sided. | 5,320 → 5,319 |
| `W7_F_DenLid__cliff_rock` | Geometry the same. Double-sided. | same |

The den's textures are not rebuilt (`--no-bake`), so the six image uploads still bind. The other 21 den parts are
byte-for-byte the same geometry.

### Terrace

Not touched. Its manifest is identical and its FBX is restored from git, so it still binds.

## Template and runtime property changes

- `DoubleSided = true` now on: `W7_F_PathRocks__cliff_rock`, `W7_F_PathBacking__cliff_rock`, `W7_F_Lip1..5__boulder_rock`,
  `W7_F_PathBed__cliff_rock`, `W7_F_DenMouth__cliff_rock`, `W7_F_DenLid__cliff_rock`. It comes from `doubleSided` in the
  manifests, which the pack builder writes into the rbxmx. No Studio import setting and no runtime code.
- Template names stay unique per slice. The only new name is `W7_F_PathBed__cliff_rock`. The terrace still borrows the
  path's lip kit by name.
- The FBX import turn is unchanged: the pack still applies `TURN` (Ry pi) to every mesh. After the readback, check a
  LookVector on `W7_F_PathSteps__boulder_rock` before trusting the pack.
- `WorldFinishData` will change when regenerated: `place.steps` has 23 rows (was 12), and the second foot boulder moved
  to (-21.644, 4.97, -77.725), yaw -2.229, scale (1.5, 3.5, 3.1), so its `footrock` box is rebuilt from that. `python
  scripts/check_world_finish_path.py --boxes` passes on the new manifest. The lip stones, stakes, ropes, tufts and the
  fin boxes are as they were.

## Note 4, "a big chunk above the bottom of the cliff path"

I cannot name it with certainty from geometry alone. Nothing drawn stands over the tread itself at the foot, before or
after: the nearest rock 3 studs or more over the first shelf is 0.9 behind the inner edge. Candidates, likeliest first:

| # | Mesh | Where (studs) | What it looks like | State |
|---|---|---|---|---|
| A | `W7_F_DenMouth__cliff_rock`, its backing masses | x -41 to -25, y 8 to 25, z -101 to -84; 991 faces, 614 square studs | Dark lumps standing out of the path wall right of the foot, with blades reaching over the inner edge. `BOTTOM-A-before`, `BOTTOM-D-before`. | Fixed: 0.6 proud of the wall at most |
| B | The foot boulder (`W7_F_Lip5` instance) | (-22, 4.97, -78), 8.9 x 9.3 x 10.7 | A pale boulder as tall as two players on the lawn side of the first steps, half across the tread. `BOTTOM-A-before`, `BOTTOM-F-before`. | Fixed: 6.7 x 8.2 x 6.6 |
| C | `W7_F_TerraceFace__cliff_rock` and `W7_F_Terrace__grass` | x -36 to -24, y 18 to 29, z -94 to -81 | The terrace's rim, 12 to 24 studs over the first shelf and 0.9 to 1.8 behind its inner edge, with one square patch of lawn showing on the face. `BOTTOM-F-after`. | Not changed (terrace slice). Say if this is the one. |
| D | An invisible `W7C_CD_Box_*` or `W7C_CD_Ground_*` | by (-20, 4.6, -88.4) | Nothing to see; the player bumps into air. | Code lane, one Studio look |

Lane W's first two candidates are unlikely: of `W7_CD_Region__cliff_rock@path` (61 faces) and
`W7_F_PathOverRocks__cliff_rock_1817` (156), one face and two come within 16 studs of the first shelf at 3 studs or more
over it, and no point of either is within 7 studs of it. Neither shows in any of the foot's views.

## How it was built

```
blender -b --factory-startup assets/art-source/environment/world1-mockup-v7-import.blend \
    --python scripts/build_world_v7_chunks.py -- --beta      (WORLD_V7_PREVIEW_BLEND=<tmp>/preview.blend; then restore world-v7-beta.fbx)
blender -b --factory-startup <tmp>/preview.blend --python scripts/build_world_finish_art.py -- den --no-bake --save <tmp>/den.blend
blender -b --factory-startup <tmp>/den.blend     --python scripts/build_world_finish_art.py -- path --renders <dir> --save <tmp>/path.blend
blender -b --factory-startup <tmp>/path.blend    --python scripts/build_world_finish_art.py -- terrace --renders <dir> --save <tmp>/all.blend
        (then `git checkout -- assets/world/world-finish/world-finish-terrace.fbx`: only its bytes change)
```

Both manifests come out identical on a second build.

| Gate | Result |
|---|---|
| `check_world_finish_path.py` on `path.blend` | PASS. Steps within 0.239 of the ramp; the gate is now 0.25 (was 0.8). The foot boulders get the lip stones' 0.75 allowance. |
| `check_world_finish_path.py --boxes` | PASS |
| `check_world_finish_mesh.py -- den path` | PASS: no flipped edge, no open edge on a solid, no sliver |
| `probe_world_finish_path_holes.py` on `all.blend` (new) | PASS: VOID 0, THROUGH 0, SLIT 0, ENDS 0, stub covered. The beta 46 build fails it: THROUGH 8,360, SLIT 329 rays at 16 samples, ENDS 71. |
| `check_world_finish_den.py` on `den.blend` | FAIL, the same 11 lid rays as the committed build. Not from this change. |

New scripts: `scripts/probe_world_finish_path_holes.py` (the see-through gate) and
`scripts/render_world_finish_path_views.py` (these views; `--as-roblox`, `--ids` for one flat colour per mesh).

## What to check in Studio after the upload

1. Foot flight, from behind the player looking up (shot-80's view): no blue beside the steps on the hill side, no
   blades over the inner edge, and the boulder on the left no longer reaches over the tread.
2. Walk the first shelf hugging the lawn side past (-22, 7, -79): you should not pass through the boulder.
3. Push the camera into the wall and into the rocks at the foot and beside the return flight: rock from inside, never
   sky.
4. The head: the last step runs on as a stone under the terrace's lawn. Look for z-fighting where the lawn's rim dips
   to 28.9 over the stone at 28.97.
5. Step feel on both flights: 22 small steps instead of 12. The feet should sit within a quarter stud of each tread.
6. `W7_F_PathBed__cliff_rock` should never be visible as a ledge past the outer edge (it stops 0.12 inside it).
7. The den mouth's rock by the path's foot: a few ragged edges are left where its pressed faces were dropped
   (`BOTTOM-D-after`). It is double-sided, so they read as rock, but judge it in engine.
8. Note 4: stand at (-20, 4.6, -88.4) and look up. If the chunk is still there, it is candidate C or D.

## Not done

- No upload, readback or repack. `WorldFinish.spec.lua` was not run (it needs the pack).
- Note 5 (colliders) is the code lane's; nothing here adds or moves a collider except the foot boulder's box, which the
  pack builder derives.
- The terrace's rim over the foot (candidate C) and the den check's 11 lid rays are left as they are.
