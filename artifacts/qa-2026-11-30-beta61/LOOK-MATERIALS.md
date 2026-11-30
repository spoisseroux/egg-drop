# LOOK: materials (row 10) — Fable, 2026-11-30

Why they look alike: every finish is SmoothPlastic plus a SurfaceAppearance, and `PetMaterialConfig` lists only three roughness maps: 82, 64 and 36 of 255. All "fairly shiny". Roughness alone will not read at phone size; each finish needs a second cue with a shape.

## The three, pulled apart

| Finish | Roughness map | Part | Second cue |
|---|---|---|---|
| Matte | 235 (new) | Reflectance 0; body glow (`Profiles.Body`) x 0.5 | colour 6% darker, 8% less saturated: chalky soft toy |
| Satin | 130 (new) | Reflectance 0.03 | soft rim: a shell 1.03x the body, body colour lightened 30%, transparency 0.9 |
| Glossy | 20 (new) | Reflectance 0.12 | hard white catchlight on head and tummy (like the eye `Catchlight`), 14% of head width |

Standard stays at 82. Glassy stays held.

## New materials (parts only)

| Name | Tier | Build | At phone size |
|---|---|---|---|
| Glitter | epic | Matte base + ParticleEmitter on the body: 2 px sparkles, rate 6, lifetime 0.5, LightEmission 1, LockedToPart | twinkling dots |
| Pearl | sparkle | Glossy + tint cycling hue ±12° over 6 s | slow colour shimmer |
| Metallic | epic | `Enum.Material.Metal`, Reflectance 0.35, roughness 40, colour value x 0.85 | mirror streaks, darker |
| Velvet | rare | `Enum.Material.Fabric`, glow 0, rim shell lightened 25% | bright fuzzy outline, dark centre |
| Frosted | epic | `Enum.Material.Glass`, transparency 0.25, pale-blue tint 15%, opaque face | see-through, icy |

Order of work: the three first, then Glitter and Pearl (cheapest, most different), then Metallic, Velvet, Frosted.

## Rules
- Face, eyes and mouth never change finish.
- Reduced Motion: Glitter is still dots; Pearl holds its mid hue.
- Each ships only after a phone side-by-side on the Bear, day and night. Catalogue ids are append-only.

## Caveats
- I read the config, not the pack: confirm which map each `BodyMatte` / `BodySheenP1` / `BodyGloss` template uses.
- A SurfaceAppearance overrides the Material enum's look. If Metal, Fabric or Glass do not show under it, those finishes drop the SA.
- New maps must be authored into the pack (no runtime SurfaceAppearance parenting).
