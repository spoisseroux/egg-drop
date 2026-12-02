-- Original Astra-authored RGBA shells; all three share a 384px square registration.
return table.freeze({
 Version=2, Pixels=192, SourcePixels=384, Atlas="rbxassetid://118600059166599",
 Columns=table.freeze({companion=0,hue=1,material=2,toy=3,feature=4}),
 Sections=table.freeze({whole=0,upper=1,lower=2}),
 companion="rbxassetid://89169181598002",
 hue="rbxassetid://117135267633368",
 material="rbxassetid://138685700977802",
 -- 2026-12-02 (Spencer: "Three of the eggs have the same texture"): Fable's second sheet for the eggs that borrowed a
 -- shell (assets/eggs/egg-atlas-v3.png, scripts/build_egg_atlas_v3.py): the same 384 px registration and rows, its own
 -- columns. EggArt.create draws a kind in Columns2 from Atlas2.
 Atlas2="rbxassetid://96636395229094",
 Columns2=table.freeze({outfit=0,paint=1,deck=2,toycolour=3,name=4}),
})
