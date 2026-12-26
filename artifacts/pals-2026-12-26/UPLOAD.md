# Upload list for the six new pals (2026-12-26)

Nothing here is uploaded yet. All paths are from the repo root.

## 1. Models: six FBX files, one Model asset each

Same route as the Bunny (Open Cloud upload as a Model, then `InsertService:LoadAsset` in Studio Edit to read mesh ids, raw MeshSize and positions).

| # | File | Saved id | Meshes inside (19 each) |
|---|---|---|---|
| 1 | `assets/art-source/pets/pals-export/puppy.fbx` | `puddle` | `Puppy__<Role>` |
| 2 | `assets/art-source/pets/pals-export/kitten.fbx` | `wick` | `Kitten__<Role>` |
| 3 | `assets/art-source/pets/pals-export/fox.fbx` | `orbit` | `Fox__<Role>` |
| 4 | `assets/art-source/pets/pals-export/fawn.fbx` | `bloom_pip` | `Fawn__<Role>` |
| 5 | `assets/art-source/pets/pals-export/axolotl.fbx` | `foxfire_wick` | `Axolotl__<Role>` |
| 6 | `assets/art-source/pets/pals-export/dragon.fbx` | `eclipse_orbit` | `Dragon__<Role>` |

Roles: Body, Head, EarL, EarR, EarInnerL, EarInnerR, Muzzle, Nose, MouthSmile, EyeL, EyeR, BlushL, BlushR, Tail, HandL, HandR, FootL, FootR, CharmDot.

FBX settings are the Bunny's: forward -Z, up Y, scale 1, no modifiers, meshes only, smoothing FACE. After import, check LookVector before applying the pi turn (see the FBX import note).

Meshes that are the same geometry in all six files (and the first five are the Bear's own): Body, HandL, HandR, FootL, FootR, CharmDot, Head, EyeL, EyeR, BlushL, BlushR, MouthSmile. Muzzle and Nose are the same in five; the Puppy has its own. Each FBX still carries all 19, so a pal's template comes from one asset. If you would rather reuse ids, only EarL, EarR, EarInnerL, EarInnerR and Tail are truly per-pal (plus the Puppy's Muzzle and Nose).

## 2. Textures: none new

| Texture | File | Used by | Upload? |
|---|---|---|---|
| Eye (128 px) | `assets/art-source/pets/pals-export/pals-textures/pal-eye.png` | EyeL, EyeR on all six | No: pixel-identical to `bunny-eye.png`; reuse `textures.eye` in `assets/garden-babies/bunny-studio-import.json` |
| Mouth (32 x 16 px cut-out, Closest) | `.../pals-textures/pal-mouth.png` | MouthSmile on all six | No: identical to `bunny-mouth.png`; reuse `textures.mouth` |
| Blush (64 px, soft alpha) | `.../pals-textures/pal-blush.png` | BlushL, BlushR on all six | No: identical to `bunny-blush.png`; reuse `textures.blush` |

If you do want separate images, upload those three once; all six pals share them.

## 3. After upload

1. Record each asset id with its parts (`ms`, `pos`) in a `<species>-studio-import.json` shaped like `assets/garden-babies/bunny-studio-import.json`.
2. Run `scripts/build_pal_assets.py` (it reads `assets/art-source/pets/<species>-rig-proposal.lua`).
3. Colours: Body, Head, EarL, EarR, hands and feet take the primary; EarInnerL, EarInnerR, Muzzle, Tail and CharmDot the secondary. Hexes are in `PALS.md` and in each proposal's `signaturePalette`.

## Not for upload

`pet-<species>.blend`, `<species>-export-manifest.json`, `<species>-rig-proposal.lua`, everything under `artifacts/pals-2026-12-26/`.
