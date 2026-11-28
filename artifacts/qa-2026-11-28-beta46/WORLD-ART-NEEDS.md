# Beta 46: what the world art lane must rebuild (notes 3, 4, 5)

Lane W (Opus, code) wrote this on 2026-11-28. Code cannot fix these at runtime. `MeshPart.DoubleSided` is an import and
Studio property: game scripts cannot set it. Holes in a mesh need new geometry.

The code side of this round is in the same commit: trunk columns in `AeroKit`, the grove falls beams, and the deck tiles.
It also adds `scripts/probe_walkthrough.luau` for the collision audit in section 3.

## 1. Note 3: the cliff path's see-through seams (shot-80)

Builder: `scripts/build_world_finish_art.py` (manifest `assets/world/world-finish/world-finish-path.json`). Then
`scripts/build_world_finish_pack.py` (pack `assets/world/WorldFinish.rbxmx`, data `src/server/WorldFinishData.lua`).

**a. Not double-sided in the pack** (`DoubleSided` false in `WorldFinish.rbxmx`). From behind or below they vanish:

| Mesh | Where it shows |
|---|---|
| `W7_F_PathBacking__cliff_rock` | the backing behind the steps: the main "see-through from the bottom" suspect |
| `W7_F_PathRocks__cliff_rock` | the rocks along the path (2,900 tris) |
| `W7_F_Lip1..Lip5__boulder_rock` | the lip stones on the shelves |

Mark them `doubleSided: true` in the path manifest. The bytes are hashed against the upload, so do not hand-edit the
JSON or the rbxmx. Then rebuild, upload, read back and repack. Every other path mesh, including
`W7_CD_Region__cliff_rock@path`, is already `true` in the pack.

**b. Holes the builder's own report lists** (`world-finish-path.json` → `report.holes`):

| Centre | Area | Kind | Where |
|---|---|---|---|
| (-71.88, 22.43, -58.00) | 11.3 | path | the top of the stairs (arrival -71.5, 29, -60.6) |
| (-37.47, 9.44, -93.93) | 169.4 | flank | the bottom of the stairs (path start -20, 4.6, -88.4) |

Close both. The flank hole is about 13 x 13 studs, which matches "unconnected meshes at the bottom ... that players can
see thru".

**c. Backing pieces the builder dropped** (`report.backingDropped`): (-32.79, 2.48, -90.27) and (-35.02, 4.57, -93.09).
Both sit at the foot, beside the flank hole. Keep them, or cover them with the flank fix.

**d. Step drift**: `report.stepMaxDeviation` is 0.543. The drawn treads float up to half a stud off the invisible tread
boxes, which are the path's only collision (`CliffDenData` boxes and `WorldFinishData` lipstone boxes). Aim for 0.25 or
less, or report which treads drift so the code lane can re-cut the boxes.

## 2. Note 4: "a big chunk above the bottom of the cliff path"

Code cannot tell which part this is without a look. These are the candidates, likeliest first:

1. `W7_CD_Region__cliff_rock` (the `@path` re-cut): bounds centre (-26.9, 14.0, -91.0), 82 x 25 x 70. It sits straight
   above the path's foot. If a slab of it overhangs the first steps, cut it back in the region re-cut.
2. `W7_F_PathOverRocks__cliff_rock_1817` at about (-52.5, 13.3, -81.1).
3. Something invisible: a `W7C_CD_Box_*` or `W7C_CD_Ground_*` column that stands above the drawn dirt near the foot.
   The player bumps into air.

**Studio check (one look):**
- Stand at the path foot (-20, 4.6, -88.4) and look up the stairs.
- Select what is there. For each part, note its name, whether it is visible, and whether it collides.
- If it is an invisible box, the code lane lowers or removes it in `CliffDenData`.
- If it is a mesh, it comes back here as a re-cut.

## 3. Note 5: missing colliders in general

**Done in code this round:**
- **Tree trunks.** `AeroKit` now adds an invisible upright cylinder for each tree, 21 in all, landmarks included. Each
  one runs from the root to the trunk top, on the pets' own keep-out circle (`GardenKeepOut`: same centre, the trunk
  radius at the tree's grade). The graded trunks are 1.15 to 1.6 times wider than the merged `W7_Trunks__bark`
  collision they hide, so players walked into the drawn bark. The columns are client-side and players only:
  `CanQuery` is off, so pets, cameras and the pets' ground rays are unchanged. Pets already route round the same
  circle plus 0.6 studs.

**Not done (needs a look first).** Run `scripts/probe_walkthrough.luau` through `execute_luau` in Play mode on the
client. It lists every visible, non-colliding part that is 1 stud or more across, stands in the walking band and has no
collider through its middle. Likely entries, from the diagnosis:

- `W7_Landmarks__palette`
- `W7_Stations__palette`, `__glow_aqua` and `__glow_warm`
- `W7_EggsStation__palette` and `__foliage`
- `W7_Lantern__bark`
- `W7_CradleMobile__*`
- `W7_Chime_*`
- the world finish art between its boxes

For each real hit, the code lane adds a box or a ball, using the existing patterns (`AeroKit.rocks`,
`CliffDenSwap.boxes`, `WorldFinishData` boxes) and keeping pets' keep-outs in step. Nothing here needs new art, unless a
mesh should become its own collidable part.

## 4. Note 2: the grove falls (for the record; code only)

No new art is needed. The beams now follow the sheet's curve (`GroveWorld.fallCurve`), 0.45 studs in front of it, in 10
segments. While the beams are up, the sheet is at transparency 0.5. Alone, on phones and at level 1 and up, it keeps
0.32.

If Studio still shows the sheet over the beams, transparent sorting is the cause. `GV_Falls__fall` is one mesh centred
on the island, so it can sort in front of beams 250 studs away. The art fix would be to split `GV_Falls__fall` into one
mesh per gorge (four parts), so each sorts by its own centre.
