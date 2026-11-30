# Egg shells without the zig-zag: uploads waiting

Beta (63) row 3, Spencer: "When the egg is hatching on the hatch egg screen it shouldn't show the zigzag thing in on the egg texture, just the crack growing from the new hatch anim".

The dark zig-zag is painted into every egg ColorMap (`scripts/build_egg_textures.py`, `finish(seam=True)`). The hatching egg (`HatchDisplayScene`: every item egg, the Stat Egg, the companion's arrival) now wears its type's `hatchMap` from `src/shared/EggModels.lua`: the same art with no zig-zag, so the only crack on it is the build-up's (`HatchDramaFx`). The idle egg in the Hatch eggs panel (`EggPreview3D`) keeps the zig-zag map.

## 1. Upload (five images, 1024 x 1024)

Built by `python scripts/build_egg_textures.py noseam`. Each is the shipped ColorMap with only the seam line (and the tiny dark dot it left at each pole) removed; every other pixel is identical.

| File | Replaces on the hatching egg | Where its id goes (`src/shared/EggModels.lua`, `M.NoSeam`) | sha256 |
|---|---|---|---|
| `assets/eggs/textures/egg-toy-color-noseam.png` | Toy Egg, Toy colour egg (`102395066318876`) | `toy=` | `5861aa9ca5ef489aa240aeffef61087cf0b32b563c6e82d1d5cf0613c0ad5e5c` |
| `assets/eggs/textures/egg-material-color-noseam.png` | eggs on the Material shell (`116788417697124`; the Names Egg's hatch is 2D art and has no zig-zag) | `material=` | `bc188c23b400a7fb5cf8cb88ce1afa32ad2aabba9dade2d7a41f0d6dd0f6009d` |
| `assets/eggs/textures/egg-hue-color-noseam.png` | Outfit, Customization, Deck, Paint and Hue eggs, the nest (`99992329486875`) | `hue=` | `d6435333f08b621f693bd6f5b3cacb5f23afdce07d86856913bab1afc2fc90d4` |
| `assets/eggs/textures/egg-feature-color-noseam.png` | Feature Egg (`71347942777030`) | `feature=` | `71fa0cf1cc91a745e84e24358d7760c16d5bce72cc9539f521bcfcf82acbdff3` |
| `assets/eggs/textures/egg-stat-color-noseam.png` | Stat Egg (`137038692844773`) | `stat=` | `c1c52599eb791bb06e74bef3eaffcf3b618387f16fb36f0cfd5c653e537991eb` |

The companion already has one: `egg-companion-color-noseam.png`, `rbxassetid://130682441511149` (uploaded 2026-11-26 for onboarding v2), set in `M.NoSeam.companion`.

Upload them the usual way (Studio MCP `upload_image` from a local http server), then put each number in `M.NoSeam` (a bare number; `0` means not uploaded, and that type's hatch keeps its zig-zag map). `EggModels.hatchMap` builds the `rbxassetid://` URI, `HatchDisplayScene.shellMap` puts it on the whole shell, the lid and both split halves, and `HatchWarmup` warms it before the hatch screen. `scripts/HatchWarmup.spec.lua` checks the wiring.

## 2. Native check

On the beta, hatch one egg of each 3D shell (Toy, Outfit or Customization, Feature, Stat, and a Material-shell egg if one is on sale) from the Hatch eggs screen:

1. The Hatch eggs panel's turning egg still shows its zig-zag.
2. From the press to the burst, the hatching egg has no painted zig-zag; the build-up's crack grows on a clean shell.
3. When the lid lifts and the lower half splits, the cut edges show the shell's inside rim (no dark line along them).
4. The pattern lines up with the panel egg (same art, only the seam gone).
