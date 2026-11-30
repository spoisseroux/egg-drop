-- The colour system's catalogue (qa-2026-11-29-beta54/COLOUR-SYSTEM-PLAN.md, PALETTE.md; architect review 1, 3, 5): Fable's
-- 55 colour ids frozen in order (saves hold them: never renamed, reused or removed), no id colliding with a material id,
-- an egg charm id, the retired `reset` jar or a two-pot mix key; the tiers (31 common, 14 rare, 5 epic, 5 sparkle) and
-- the finishes' (Matte common, Satin and Glossy rare, Jelly epic, Glassy epic and held; beta 61: Glitter epic, Pearl
-- sparkle, Velvet rare; beta 62 row 2: Metallic and Frosted epic); the face-ink flag on exactly the 13 face colours, Liquorice on the tunable Hold with Treasure Gold and Glassy (render check).
-- Offline: scripts/run_dash_server_specs.py.
return function()
	local Shared=game:GetService("ReplicatedStorage").Shared
	local C=require(Shared.ColourCatalog)
	local Materials=require(Shared.MaterialCatalog)
	local Look=require(Shared.LookEggCatalog)
	local Hue=require(Shared.HueCatalog)
	local Charms=require(Shared.PetCharmCatalog)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	-- FROZEN: appended to only. A shipped id never leaves this list or moves.
	local FROZEN={"watermelon","strawberry","cherry_pop","ruby_jam","cotton_candy","bubblegum","rose","dragonfruit","raspberry",
		"pixie_pink","peach_fuzz","cantaloupe","tangerine","pumpkin","buttercup","citrus","honey","lemon_zap","treasure_gold",
		"spring_leaf","green_apple","clover","pine_tree","lime_fizz","glow_worm","sea_glass","lagoon","mermaid","deep_sea","aurora",
		"sky_blue","bluebell","tide","blueberry","ocean","midnight","lilac","grape_soda","iris","plum","galaxy","cookie_dough",
		"caramel","cinnamon","chocolate","pebble","stormcloud","charcoal","liquorice","moonbeam","mint_cream","baby_blue",
		"lavender_milk","peaches_cream","lemon_chiffon"}
	-- beta 61 row 10 appended Glitter, Pearl, Velvet (LOOK-MATERIALS)
	-- beta (62) row 2 appended Metallic, Frosted (LOOK-MATERIALS-BLUSH)
	local FROZEN_MATS={"matte","satin","gloss","jelly","glassy","glitter","pearl","velvet","metallic","frosted"}
	local FACE={"ruby_jam","raspberry","pine_tree","deep_sea","blueberry","ocean","midnight","plum","galaxy","cinnamon","chocolate",
		"charcoal","liquorice"}

	test("Fable's 55 colour ids are frozen in order; rows only append",function()
		assert(#C.Rows>=#FROZEN,"a row was removed")
		for i,id in ipairs(FROZEN)do assert(C.Rows[i].id==id,"row "..i.." is "..tostring(C.Rows[i].id).." not "..id)end
		for i,id in ipairs(FROZEN_MATS)do assert(C.Mats[i].id==id,"finish "..i)end
		local seen={}
		for _,row in ipairs(C.Rows)do assert(not seen[row.id],"duplicate "..row.id);seen[row.id]=true;assert(C.idText(row.id))end
		for _,row in ipairs(C.Mats)do assert(not seen[row.id],"a finish takes a colour id: "..row.id);seen[row.id]=true;assert(C.idText(row.id))end
	end)
	test("no colour id collides with a material id, an egg charm id, reset or a two-pot mix key",function()
		local taken={reset=true}
		for _,id in ipairs(Materials.Order)do taken[id]=true end
		for id in pairs(Materials.ById)do taken[id]=true end
		for _,pool in pairs(Materials.Pools)do for _,id in ipairs(pool)do taken[id]=true end end
		for _,id in ipairs(Look.ItemOrder)do if Look.kind(id)=="charm"then taken[id]=true end end
		for shape in pairs(Charms.ById)do taken["charm_"..shape]=true end
		for key in pairs(Hue.Mixes)do taken[key]=true end
		for _,key in ipairs(Hue.MixOrder)do taken[key]=true end
		for _,row in ipairs(C.Rows)do assert(not taken[row.id],"colour id "..row.id.." collides")end
		-- the four kept pots keep their own ids (the colour a save already holds)
		for _,pot in ipairs(Hue.RollOrder)do assert(C.colour(pot)and C.colour(pot).legacy==pot and C.colour(pot).tier=="common")end
		assert(C.kind("rose")=="colour"and C.kind("gloss")=="mat"and C.kind("charm_dot")=="charm"and C.kind("reset")==nil)
	end)
	test("tiers: 31 common, 14 rare, 5 epic, 5 sparkle; every row's family and shade from the fixed lists",function()
		local n={common=0,rare=0,epic=0,sparkle=0}
		for _,row in ipairs(C.Rows)do
			n[row.tier]+=1
			assert(table.find(C.Families,row.family)and table.find(C.Shades,row.shade),row.id)
			assert(string.match(row.hex,"^#%x%x%x%x%x%x$"),row.id)
			assert(type(row.name)=="string"and #row.name>0)
		end
		assert(n.common==31 and n.rare==14 and n.epic==5 and n.sparkle==5,("%d/%d/%d/%d"):format(n.common,n.rare,n.epic,n.sparkle))
		assert(#C.Families==11)
	end)
	test("finishes: Matte common, Satin and Glossy rare, Jelly epic, Glassy epic and held; Glitter epic, Pearl sparkle, Velvet rare; Metallic and Frosted epic",function()
		assert(C.mat("matte").tier=="common"and C.mat("satin").tier=="rare"and C.mat("gloss").tier=="rare"and C.mat("jelly").tier=="epic")
		assert(C.mat("glassy").tier=="epic"and C.Hold.glassy==true and not C.dealable("glassy"))
		-- beta 61 row 10: the new finishes, dealt (not held), on the bases their cues build on
		assert(C.mat("glitter").tier=="epic"and C.mat("pearl").tier=="sparkle"and C.mat("velvet").tier=="rare")
		for _,id in ipairs({"glitter","pearl","velvet"})do assert(C.dealable(id)and C.kind(id)=="mat",id)end
		assert(C.matLook("glitter").finish=="matte"and C.matLook("velvet").finish=="matte"and C.matLook("pearl").finish=="gloss")
		assert(C.mat("glitter").name=="Glitter"and C.mat("pearl").name=="Pearl"and C.mat("velvet").name=="Velvet")
		-- beta (62) row 2 ("Can we build metallic and frosted?"): both epic and dealt; Metallic on the Glossy base until its
		-- own surface (BodyMetallic) is verified, Frosted on the Matte base. The old Material Egg's `metal` id stays free.
		assert(C.mat("metallic").tier=="epic"and C.mat("frosted").tier=="epic")
		-- beta (63) render: Metallic read as plastic and was held; v2 (chrome painted into the surface) split the Bear's
		-- head and was held again; Metallic v3 (the mirror shells, a real sky reflection) passed its render: both dealt
		for _,id in ipairs({"metallic","frosted"})do assert(C.dealable(id)and C.kind(id)=="mat"and C.Hold[id]==nil,id)end
		assert(C.mat("metallic").name=="Metallic"and C.mat("frosted").name=="Frosted")
		assert(C.matLook("metallic").finish=="gloss"and C.matLook("frosted").finish=="matte")
		assert(C.mat("metallic").profile=="BodyMetallic"and C.mat("frosted").profile=="BodyMatte")
		local worn=C.dress({paintMat="metallic",sheen=2,jellyStage=1})
		assert(worn.finish=="gloss"and worn.sheen==0 and worn.jellyStage==0,"a worn Metallic replaces the old shine")
		for _,id in ipairs({"metal","pearl_edge","speckle_satin","standard"})do assert(C.mat(id)==nil,id.." has a row")end
		assert(C.mat("satin").profile=="BodySheenP1"and C.mat("glassy").profile=="BodySheenP3"and C.mat("matte").profile=="BodyMatte")
		local look=C.matLook("satin");assert(look.finish=="standard"and look.sheen==1 and look.jellyStage==0)
		look=C.matLook("jelly");assert(look.sheen==0 and look.jellyStage==3)
		look=C.matLook("gloss");assert(look.finish=="gloss"and look.sheen==0)
		look=C.matLook("standard");assert(look.finish=="standard"and look.sheen==0 and look.jellyStage==0)
	end)
	test("face ink: ink=\"ivory\" on exactly the 13 face colours, all held with Treasure Gold and Glassy until the render check",function()
		local inked={}
		for _,row in ipairs(C.Rows)do if row.ink~=nil then assert(row.ink=="ivory");inked[row.id]=true end end
		local count=0;for _ in pairs(inked)do count+=1 end
		assert(count==13,"inked "..count)
		-- render check 2026-11-29: the 13 keep the ivory-mouth flag; only Liquorice (weak eyes) stays held
		for _,id in ipairs(FACE)do assert(inked[id],id.." lacks the flag");assert((C.Hold[id]==true)==(id=="liquorice"),id.." hold")end
		local held=0;for _ in pairs(C.Hold)do held+=1 end
		assert(held==3 and C.Hold.treasure_gold==true and not C.dealable("treasure_gold"),"held "..held)
		for _,row in ipairs(C.Rows)do if not inked[row.id]and row.id~="treasure_gold"then assert(C.dealable(row.id),row.id)end end
	end)
	test("dress: a worn finish's look on a token; an unknown finish id leaves it as it is",function()
		local a=C.dress({finish="gloss",sheen=-2,jellyStage=1,paintMat="matte"})
		assert(a.finish=="matte"and a.sheen==0 and a.jellyStage==0)
		a=C.dress({finish="gloss",sheen=-2,jellyStage=1,paintMat="later_finish"})
		assert(a.finish=="gloss"and a.sheen==-2 and a.jellyStage==1)
		a=C.dress({finish="gloss",sheen=2,paintMat="standard"});assert(a.finish=="standard"and a.sheen==0)
	end)
	return {passed=#cases,cases=cases}
end
