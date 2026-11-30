# Pet materials: uploads and native checks

Beta (62) row 2 (Spencer: "Can we build metallic and frosted? Is it possible with all the colors etc?"). No upload is waiting: all five Metallic maps are uploaded and both templates are marked verified (Metallic v2, 2026-11-30).

## 1. The Metallic maps

Look and reasons: `artifacts/qa-2026-11-30-beta62/LOOK-MATERIALS-BLUSH.md`.

| File | What it is | Built by | Id | Where it goes |
|---|---|---|---|---|
| `metalness-metallic-166.png` | 32x32 constant, metalness 166/255 (.65) | `scripts/build_metallic_map.py` | `rbxassetid://126679686265779` | `MetalnessMap`, both templates |
| `metallic-chrome.png` | 256x256, the one-colour chrome bands (greyscale, opaque) | `scripts/build_metallic_chrome_maps.py` | `rbxassetid://109040559659771` | `ColorMap` of `BodyMetallic.model.json` |
| `metallic-chrome-glow.png` | 256x256, its glow mask | same | `rbxassetid://104012170732022` | `EmissiveMaskContent` of `BodyMetallic.model.json` |
| `metallic-chrome-two-tone.png` | 256x256, the two-tone chrome (alpha carries the gradient and the darkening) | same | `rbxassetid://133672024216222` | `ColorMap` of `BodyTwoToneMetallic` in `PetMaterialsTwoTone.model.json` |
| `metallic-chrome-two-tone-glow.png` | 256x256, its glow mask | same | `rbxassetid://73781418181473` | `EmissiveMaskContent` of `BodyTwoToneMetallic` |

Roughness is the existing 36/255 map (`rbxassetid://101362074171738`).

Why .65 and not full metal: a full metal has no diffuse colour, so it goes dark wherever there is nothing to reflect (ViewportFrame previews, night).

To change the look: edit the band lists in `build_metallic_chrome_maps.py`, run it, upload the changed PNGs (Studio MCP `upload_image` from a local http server), put the new ids in the two model files and this table, and render again.

Frosted needs no upload: it wears the verified Matte surface (`BodyMatte` / `BodyTwoToneMatte`).

## 2. Testing a map live in Studio

Learned 2026-11-30:

- Writing `ColorMap` (or any map) on a SurfaceAppearance that is already on a part does nothing you can see. Clone the SurfaceAppearance, destroy the old one, set the maps on the clone, then parent it. `execute_luau` can do this (plugin rights); a game script cannot. The beta (63) "full metal" render was probably the old maps for this reason.
- A new upload can take a minute or two before it draws on a SurfaceAppearance, even though a Decal shows it at once. Re-apply after waiting.
- `workspace:SetAttribute("Hour_offset", n)` on the client moves the garden hour (day is 360 to 2400 s of the 3600 s cycle, night 2880 on).

## 3. Native check

Both Metallic templates are `NativeVerified: true`. Renders: `artifacts/qa-2026-11-30-beta62/renders/metallic-v2-*.jpg` (garden day and night, ViewportFrames; the Bear in five colours, the Bunny, Orbit, Wick, Puddle).

What that check was: pets built by the real `GardenPetVisual` in Play, with the final maps, the untoned tint and the .6 glow put on their surfaces by hand. Rojo was not running, so the template files and the code change themselves have not been seen in Studio. On the first build that carries them, look at one Metallic Bear and one one-colour pet before publishing.

Both must stay verified for a two-tone pet (`PetMaterials.matProfile`): one alone drops the pet to the Glossy surface, so the body and its trims never split looks. To pull Metallic again, set `ColourCatalog.Hold.metallic = true`.

Still to look at by eye:

- Metallic on a phone, and a real Metallic hatch on the reveal stage.
- Puddle has no UVs: it gets the glossy metal with no bands.
- Frosted's shell puts `Enum.Material.Ice` on a bare copy of the Body and Head meshes. Check the grain is not too coarse at pet size (`Cues.Specs.frosted.rim` in `src/client/PetMaterialCues.lua`).
