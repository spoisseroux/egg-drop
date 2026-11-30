# Pet materials: uploads and native checks waiting

Beta (62) row 2 (Spencer: "Can we build metallic and frosted? Is it possible with all the colors etc?").

## 1. Upload (one image)

| File | What it is | Where its id goes |
|---|---|---|
| `assets/pet-materials/metalness-metallic-166.png` | 32x32 constant map, metalness 166/255 (.65). Built by `python scripts/build_metallic_map.py`. | `MetalnessMap` in `assets/pet-materials/BodyMetallic.model.json`, and `MetalnessMap` of the `BodyTwoToneMetallic` child in `assets/pet-materials/PetMaterialsTwoTone.model.json` |

Upload it the usual way (Studio MCP `upload_image` from a local http server). Both templates hold an INTERIM value until then: `rbxassetid://132217078330162`, the white map, which is metalness 255. They also carry an `UploadPending` attribute saying so: delete that attribute when the id is in.

Why .65 and not the white map: a full metal has no diffuse colour, so it goes dark wherever there is nothing to reflect (ViewportFrame previews, the reveal stage, night). The Bear's two-tone body has no day glow to lift it either. At .65 the colour still reads.

Frosted needs no upload: it wears the verified Matte surface (`BodyMatte` / `BodyTwoToneMatte`).

## 2. Native check, then flip `NativeVerified`

Both Metallic templates ship `NativeVerified: false`, so no player sees them yet: a pet wearing Metallic draws the verified Glossy surface under Metallic's part cues (Metal shell, streak, deeper tone). That is a complete look on its own; the surface is the upgrade.

In Studio, on the Bear (two-tone) and one one-colour pet, in the garden by day and night, in a ViewportFrame preview (Customize) and on the reveal stage:

1. White, Lemon Chiffon, Dragonfruit, Tide, Midnight, Liquorice on the body; the same colour on the tummy and ears (tone-on-tone).
2. The colour still reads in the ViewportFrame (not grey or black). If it does not, lower the map (try 128) and re-upload.
3. The face, eyes and blush are unchanged.

When it passes, set `NativeVerified` to `true` and replace `Candidate` with the evidence file, in both places:

- `assets/pet-materials/BodyMetallic.model.json`
- `BodyTwoToneMetallic` in `assets/pet-materials/PetMaterialsTwoTone.model.json`

Both must be verified for a two-tone pet (`PetMaterials.matProfile`): one alone keeps the Glossy surface, so the body and its trims never split looks.

## 3. Also check by eye (no asset work)

- The shells put `Enum.Material.Metal` (Metallic) and `Enum.Material.Ice` (Frosted) on a bare copy of the Body and Head meshes. Check their grain is not too coarse at pet size; the numbers are `Cues.Specs.metallic.rim` and `Cues.Specs.frosted.rim` in `src/client/PetMaterialCues.lua`.
- The blush cut-outs (Bear and Bunny `BlushL` / `BlushR`) are tinted through `SurfaceAppearance.Color`. Check Dragonfruit, Cotton Candy, Midnight and Tide against `artifacts/qa-2026-11-30-beta62/blush-board.png`.
