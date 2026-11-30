# Art: the garden play balls, rebuilt (beta 60 row 4, Fable)

**Problem.** `BumbleBallLook` builds each ball from Parts: a sphere plus up to 14 cylinder discs and bands moved every frame. They read as stickers taped on (shot-04).

**Target.** One sphere mesh per ball, the pattern painted into its texture. A soft toy-shop ball: matte, slightly worn, no gloss, no sports-ball panels. Bright is fine (it is a toy).

**Mesh.** One shared UV sphere, 24 x 12 segments (~530 tris), smooth shaded, radius 1.2 studs, equirectangular UVs.

**Textures (512 x 256 colour).** Hand-built in Blender from procedural masks (spherical gradients for dots and hoops, waves for bands) over a low-contrast felt or rubber noise; soft 2 px pattern edges, a faint stitched or moulded line round each shape. Bake colour only to PNG. Optional shared 256 normal map for weave and seams; roughness flat .85.

**Palettes (today's five kinds).**
- Felt: pale sky #CFE6F2, coral, teal and mustard wedges, cream caps.
- Dot: mustard #F2C14E, fourteen cream #F4E8CF dots.
- Hoop: teal #3E8E86, three cream hoops, coral #E8785A caps.
- Patch: cream, six round coral, teal and mustard panels.
- Stripe: sky #6FB6E8, crossed cream bands, blue #3F86C4 caps.

Aero daylight renders textures brighter and bluer: paint about 10% warmer and darker, then check a capture.

**Pipeline.** Blender MCP: build the sphere and materials, bake five PNGs, export one FBX. Studio: import the mesh, upload the images, author five MeshPart templates (`BumbleBall_<id>`) each with its SurfaceAppearance already inside (it cannot be parented at runtime; clone the template). Fallback: `TextureID` alone. `Look.build` clones the template; spin is the part's CFrame, squash is `MeshPart.Size`; bands and discs go, the blob shadow stays. Mind the FBX pi turn.

No AI-generated art, no downloaded assets.
