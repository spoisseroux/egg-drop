# Pet materials: uploads and native checks

Beta (62) row 2 (Spencer: "Can we build metallic and frosted? Is it possible with all the colors etc?"). No upload is waiting. Metallic v3 (2026-11-30) uses only maps that were already uploaded, and both templates are marked verified.

## 1. The Metallic maps

Look and reasons: `artifacts/qa-2026-11-30-beta62/LOOK-MATERIALS-BLUSH.md`.

| Map | What it is | Id | Where it goes |
|---|---|---|---|
| `metalness-metallic-166.png` | 32x32 constant, metalness 166/255 (.65); `scripts/build_metallic_map.py` | `rbxassetid://126679686265779` | `MetalnessMap`, both templates |
| `white-opaque.png` | plain white, also the full glow mask | `rbxassetid://132217078330162` | `ColorMap` and `EmissiveMaskContent` of `BodyMetallic.model.json` |
| `two-tone-gradient.png` | the shared two-tone gradient | `rbxassetid://112903053450684` | `ColorMap` of `BodyTwoToneMetallic` in `PetMaterialsTwoTone.model.json` (no glow mask, like the other two-tone finishes) |
| roughness 36/255 | the Glossy roughness | `rbxassetid://101362074171738` | `RoughnessMap`, both templates |

Nothing is painted on the surface. The reflection is the cue's mirror shells (`PetMaterialCues.Specs.metallic.mirror`): parts, no assets.

Metallic v2's four painted chrome maps (`rbxassetid://109040559659771`, `104012170732022`, `133672024216222`, `73781418181473`) are no longer used by anything; their PNGs and `build_metallic_chrome_maps.py` are deleted.

Why .65 and not full metal: a full metal has no diffuse colour, so it goes dark wherever there is nothing to reflect (ViewportFrame previews, night).

Frosted needs no upload: it wears the verified Matte surface (`BodyMatte` / `BodyTwoToneMatte`).

## 2. Testing a map live in Studio

Learned 2026-11-30:

- Writing `ColorMap` (or any map) on a SurfaceAppearance that is already on a part does nothing you can see. Clone the SurfaceAppearance, destroy the old one, set the maps on the clone, then parent it. `execute_luau` can do this (plugin rights); a game script cannot. The beta (63) "full metal" render was probably the old maps for this reason.
- A new upload can take a minute or two before it draws on a SurfaceAppearance, even though a Decal shows it at once. Re-apply after waiting.
- `workspace:SetAttribute("Hour_offset", n)` on the client moves the garden hour (day is 360 to 2400 s of the 3600 s cycle, night 2880 on).

## 3. Native check

Both Metallic templates are `NativeVerified: true`. Renders: `artifacts/qa-2026-11-30-beta62/renders/metallic-v3-*.jpg` (garden day, golden and night, ViewportFrames; all eight rigs).

What that check was: pets built by the real `GardenPetVisual` in Play from patched copies of the changed client modules, with the two templates swapped to the maps above for the session. Rojo was not running, so the synced build itself has not been seen in Studio. On the first build that carries it, look at one Metallic Bear and one one-colour pet in the garden by day before publishing.

Also learned: a bare part's `Reflectance` shows the real sky at full strength (it ignores `EnvironmentSpecularScale`), but only on SmoothPlastic-like materials: Foil and Metal showed nothing. In a ViewportFrame it only greys the part. `require` from `execute_luau` gets its own copy of a module, so the game's `HollowClock.lastDaylight` is not visible from there.

Both must stay verified for a two-tone pet (`PetMaterials.matProfile`): one alone drops the pet to the Glossy surface, so the body and its trims never split looks. To pull Metallic again, set `ColourCatalog.Hold.metallic = true`.

Still to look at by eye:

- Metallic on a phone (any shimmer on the mirror shell?), and a real Metallic hatch on the reveal stage.
- Frosted's shell puts `Enum.Material.Ice` on a bare copy of the Body and Head meshes. Check the grain is not too coarse at pet size (`Cues.Specs.frosted.rim` in `src/client/PetMaterialCues.lua`).
