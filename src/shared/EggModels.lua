-- Generated from assets/eggs/eggs-manifest.json + Open Cloud uploads (2026-11-13).
-- 3D egg shells/core and the results Star token. Sizes in studs; centres are relative
-- to the egg base centre (egg stands on the origin, +Y up, front +Z).
local M={}
M.Egg={
 TopShell={mesh="rbxassetid://109271813115561",size=Vector3.new(0.9371,0.6238,0.9371),center=Vector3.new(0,0.9881,0)},
 BottomShell={mesh="rbxassetid://136693092325865",size=Vector3.new(0.9949,0.8235,0.9949),center=Vector3.new(0,0.4117,0)},
 Core={mesh="rbxassetid://97136732817875",size=Vector3.new(0.8,0.8,0.8),center=Vector3.new(0,0.7,0)},
 spinPivot=Vector3.new(0,0.546,0),seamHeight=0.7537,
}
M.Star={mesh="rbxassetid://74284933281038",colorMap="rbxassetid://118655103980144",size=Vector3.new(1.0097,0.9714,0.45)}
M.Order={"companion","toy","material","hue","feature","stat"}
M.Types={
 companion={name="Companion Egg",colorMap="rbxassetid://79542364257645",roughness=0.3,core=Color3.fromHex("#FFE58A"),bloom=Color3.fromHex("#FFD86B"),crackLight=Color3.fromHex("#FFFBE6"),particles={Color3.fromHex("#FFFFFF"),Color3.fromHex("#FFE58A"),Color3.fromHex("#7C9BFF")}},
 toy={name="Toy Egg",colorMap="rbxassetid://102395066318876",roughness=0.26,core=Color3.fromHex("#FFB340"),bloom=Color3.fromHex("#FF9F2E"),crackLight=Color3.fromHex("#FFE9A6"),particles={Color3.fromHex("#FFFFFF"),Color3.fromHex("#FFD45C"),Color3.fromHex("#F16F65"),Color3.fromHex("#49C7E0")}},
 material={name="Material Egg",colorMap="rbxassetid://116788417697124",roughness=0.18,core=Color3.fromHex("#8FF0E4"),bloom=Color3.fromHex("#6FDCD2"),crackLight=Color3.fromHex("#F7F2FF"),particles={Color3.fromHex("#FFFFFF"),Color3.fromHex("#BFF7F0"),Color3.fromHex("#C8B8F5")}},
 hue={name="Hue Egg",colorMap="rbxassetid://99992329486875",roughness=0.26,core=Color3.fromHex("#FF7AB8"),bloom=Color3.fromHex("#FF5FA8"),crackLight=Color3.fromHex("#C9F6F8"),particles={Color3.fromHex("#FFFFFF"),Color3.fromHex("#FF7AB8"),Color3.fromHex("#FFDD4A"),Color3.fromHex("#5FD0FF"),Color3.fromHex("#B58BFF")}},
 feature={name="Feature Egg",colorMap="rbxassetid://71347942777030",roughness=0.24,core=Color3.fromHex("#9CFFDD"),bloom=Color3.fromHex("#74E8C4"),crackLight=Color3.fromHex("#C9A8E8"),particles={Color3.fromHex("#FFFFFF"),Color3.fromHex("#9CFFDD"),Color3.fromHex("#E3C8FF")}},
 -- Round 3 (Fable, artifacts/v2-round3-2026-11-20): the Stat Egg's own shell (cream, a Stars-gold belt of six stat stones).
 stat={name="Stat Egg",colorMap="rbxassetid://137038692844773",roughness=0.26,core=Color3.fromHex("#FF8A5C"),bloom=Color3.fromHex("#FF9D4D"),crackLight=Color3.fromHex("#FFF3C4"),particles={Color3.fromHex("#FFFFFF"),Color3.fromHex("#FF86A8"),Color3.fromHex("#FF9D4D"),Color3.fromHex("#6CCBFF"),Color3.fromHex("#B9EE5A"),Color3.fromHex("#8FA8FF"),Color3.fromHex("#E58CFF")}},
 -- 2026-12-02 (Spencer: "Three of the eggs have the same texture, can we fix that"): Fable's own shells for the eggs
 -- that borrowed one (artifacts/egg-shells-2026-12-02; scripts/build_egg_textures.py). HatchWarmup.shellOf picks them.
 -- red/white gingham, stitched caps, sewing buttons
 outfit={name="Outfit Egg",colorMap="rbxassetid://77053904253014",roughness=0.42,core=Color3.fromHex("#FF8A9A"),bloom=Color3.fromHex("#FF6F86"),crackLight=Color3.fromHex("#FFE6E6"),particles={Color3.fromHex("#FFFFFF"),Color3.fromHex("#FF8A9A"),Color3.fromHex("#FFD34D"),Color3.fromHex("#5EC8F2")}},
 -- white shell, pink pour from a yellow crown, splats, teal dipped foot
 paint={name="Paint Egg",colorMap="rbxassetid://88383901660777",roughness=0.16,core=Color3.fromHex("#B58BFF"),bloom=Color3.fromHex("#9A6BFF"),crackLight=Color3.fromHex("#FFFFFF"),particles={Color3.fromHex("#FFFFFF"),Color3.fromHex("#FF4FA0"),Color3.fromHex("#FFD21F"),Color3.fromHex("#19C6C0"),Color3.fromHex("#8A5BFF")}},
 -- graphite plastic, D-pads, four-colour buttons, neon pixel icons
 deck={name="Deck Egg",colorMap="rbxassetid://73171555977623",roughness=0.34,core=Color3.fromHex("#4DE8FF"),bloom=Color3.fromHex("#2CCBFF"),crackLight=Color3.fromHex("#9AA4C0"),particles={Color3.fromHex("#FFFFFF"),Color3.fromHex("#4DE8FF"),Color3.fromHex("#FF5FD2"),Color3.fromHex("#B6FF3C"),Color3.fromHex("#FFD23F")}},
 -- sky blue, multi-colour balls with white wave stripes
 toycolour={name="Toy Colour Egg",colorMap="rbxassetid://100613031501704",roughness=0.24,core=Color3.fromHex("#FF6B5E"),bloom=Color3.fromHex("#FF8A3D"),crackLight=Color3.fromHex("#D4EEFF"),particles={Color3.fromHex("#FFFFFF"),Color3.fromHex("#FF5A5F"),Color3.fromHex("#FFD23F"),Color3.fromHex("#7BE04A"),Color3.fromHex("#A46BFF"),Color3.fromHex("#FF8A2E")}},
 -- leaf green, tilted cream letter tiles
 -- Spencer 2026-12-03 ("Hatching the bonus egg doesn't use the bonus egg texture"): the nest's sleepy Bonus Egg hatches in
 -- its own lilac shell (the texture NestClient wears in the nest, scripts/draw_onboarding_textures.py; no no-seam map yet)
 nest={name="Bonus Egg",colorMap="rbxassetid://116613877519776",roughness=0.3,core=Color3.fromHex("#FFF3C4"),bloom=Color3.fromHex("#FFE08A"),crackLight=Color3.fromHex("#FFF4DC"),particles={Color3.fromHex("#FFFFFF"),Color3.fromHex("#C9B4FF"),Color3.fromHex("#FFE08A")}},
 name={name="Names Egg",colorMap="rbxassetid://100121329688705",roughness=0.28,core=Color3.fromHex("#C8FF6B"),bloom=Color3.fromHex("#9BEA3A"),crackLight=Color3.fromHex("#C6F6E0"),particles={Color3.fromHex("#FFFFFF"),Color3.fromHex("#FFF3D6"),Color3.fromHex("#C8FF6B"),Color3.fromHex("#34C38F")}},
}
-- Beta (63) row 3, Spencer: "When the egg is hatching on the hatch egg screen it shouldn't show the zigzag thing in on
-- the egg texture, just the crack growing from the new hatch anim". Every colorMap above has the dark zig-zag seam
-- painted in (scripts/build_egg_textures.py finish(seam=True)); the hatching shell (HatchDisplayScene: item eggs, the
-- Stat Egg, the companion's arrival) wears the same art without it, egg-<type>-color-noseam.png
-- (`python scripts/build_egg_textures.py noseam`), so only the build-up's own growing crack (HatchDramaFx) shows. The
-- idle egg in the Hatch eggs panel (EggPreview3D) keeps colorMap and its zig-zag.
-- TODO(upload): assets/eggs/UPLOAD-NOSEAM.md. 0 = not uploaded yet: that type's hatch keeps colorMap.
M.NoSeam={
 companion=130682441511149, -- egg-companion-color-noseam.png (uploaded 2026-11-26, OnboardV2.NoSeamId)
 toy=99980398348318,      -- egg-toy-color-noseam.png
 material=127213706515726, -- egg-material-color-noseam.png
 hue=134310759338705,      -- egg-hue-color-noseam.png
 feature=136377967382078,  -- egg-feature-color-noseam.png
 stat=137781365024929,     -- egg-stat-color-noseam.png
 outfit=74077264826936,    -- egg-outfit-color-noseam.png (2026-12-02)
 paint=99609967919616,     -- egg-paint-color-noseam.png
 deck=73962528771882,      -- egg-deck-color-noseam.png
 toycolour=93209848973340, -- egg-toycolour-color-noseam.png
 name=89300548794112,      -- egg-name-color-noseam.png
}
-- Pure: the map the hatching shell of `kind` wears (its no-seam map once uploaded, else its colorMap); nil for no type.
function M.hatchMap(kind)
 local typ=M.Types[kind]
 if not typ then return nil end
 local id=M.NoSeam[kind]
 return if type(id)=="number"and id>0 then "rbxassetid://"..id else typ.colorMap
end
for kind,typ in pairs(M.Types)do typ.hatchMap=M.hatchMap(kind)end
table.freeze(M.NoSeam)
return table.freeze(M)
