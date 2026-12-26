-- The Pal Egg's pure half (artifacts/pals-2026-12-26/PLAN.md Part 1 and its architect review; PalEgg, PetCatalog,
-- PetRigDefinitions, PetBaseColors, PetPalette, WearableCatalog, DailyRack, BookCatalog, HatchAnnounce):
--   Off       FeatureFlags.PalEgg false: the pets, rigs, palettes, wearables and Book of live v1211 exactly; no `pals` part
--   Art       the flag may only be true once every uploaded piece of all six pals has a mesh id in PetAssets.rbxmx
--   Contract  Rows equal the generated rigs; the bits are PetCatalog's; price, owned, poolKey, view, the exact odds, the
--             fixed path, rest and all; ready (a whole template only); the inject seam refused outside Studio
--   On        the six join `active` after the Bear and the Bunny in their own colours, dyes and worn colours still drawn;
--             the Bear and the Bunny stay neutral; they wear the Bear's items; the Book counts none of them
-- Offline: DASH_SPECS="PalEgg" python scripts/run_dash_server_specs.py
return function(_,offline)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function plain(v)
		if typeof(v)=="Color3"then return string.format("%.4f %.4f %.4f",v.R,v.G,v.B)end
		if type(v)~="table"then return v end
		local r={};for k,x in pairs(v)do if type(x)~="function"then r[k]=plain(x)end end;return r
	end
	local function same(a,b,path)
		path=path or ""
		if type(a)~=type(b)then return false,path end
		if type(a)~="table"then return a==b,path end
		for k,v in pairs(a)do local ok,at=same(v,b[k],path.."."..tostring(k));if not ok then return false,at end end
		for k in pairs(b)do if a[k]==nil then return false,path.."."..tostring(k)end end
		return true
	end
	local function tree(on,ready)
		local t=offline.fresh("new")
		local P=t.require(t.shared.PalEgg)
		if on~=nil then assert(P.inject({on=on,ready=ready}))end
		return t,P,function(name)return t.require(t.shared[name])end
	end
	local ALL={"puddle","wick","orbit","bloom_pip","foxfire_wick","eclipse_orbit"}
	local LEGACY={"pip","puddle","wick","orbit","bloom_pip","foxfire_wick","eclipse_orbit","blip"}
	local off,OffPal,offShared=tree()
	local on,Pal,shared=tree(true,ALL)
	local live=offline.live

	local ok,problem=pcall(function()
	test("the flag ships false until all six pals' meshes are in PetAssets.rbxmx, every piece with an id",function()
		local flag=offShared("FeatureFlags").PalEgg
		local scan=offline.new.require(offline.new.client.PalAssetsScan)
		assert(type(flag)=="boolean"and OffPal.enabled()==flag)
		for _,row in ipairs(OffPal.Rows)do
			local model=scan[row.template]
			assert(model~=nil or not flag,"FeatureFlags.PalEgg is on without "..row.template)
			if model then
				for _,piece in ipairs(OffPal.Pieces)do
					assert(string.match(model[row.template.."__"..piece]or "","^rbxassetid://[1-9]%d*$"),row.template.." "..piece.." has no mesh id")
				end
			end
		end
	end)
	if OffPal.enabled()then off,OffPal,offShared=tree(false)end
	test("off: the pets, rigs, palettes, wearables and Book are live v1211's exactly, and no pal rig is loaded",function()
		local old=live.require(live.shared.PetCatalog)
		local now=offShared("PetCatalog")
		for _,key in ipairs({"collection","active","activeById","rares","earned"})do
			local equal,at=same(plain(now[key]),plain(old[key]));assert(equal,key..tostring(at))
		end
		assert(#now.active==2 and now.active[1].id=="pip"and now.active[2].id=="blip")
		local defs,oldDefs=offShared("PetRigDefinitions"),live.require(live.shared.PetRigDefinitions)
		local palette,oldPalette=offShared("PetPalette"),live.require(live.shared.PetPalette)
		local wear=offShared("WearableCatalog")
		for _,id in ipairs(LEGACY)do
			assert((defs[id]and defs[id].id)==(oldDefs[id]and oldDefs[id].id),id.." keeps its rig")
			assert(same(plain(palette.original(id)),plain(oldPalette.original(id))),id.." keeps its palette")
			if OffPal.isPal(id)then assert(not wear.hasItems(id)and defs[id].fitFrom==nil)end
		end
		local book,oldBook=offShared("BookCatalog"),live.require(live.shared.BookCatalog)
		assert(same(book.PageOrder,oldBook.PageOrder)and same(plain(book.Milestones),plain(oldBook.Milestones)))
		assert(book.Pages.pets.extras==nil and #book.Pages.pets.items==2 and #book.Pages.wardrobe.items==#oldBook.Pages.wardrobe.items)
		local Rack=offShared("DailyRack")
		assert(Rack.inject({flags={DailyRack=true},studio=true,pals=true}))
		assert(not Rack.on("pals")and Rack.resolve("pals",true,true,true)==false,"no switch opens it without the flag")
	end)
	test("the rows are the generated rigs' names, lines and colours, common to legendary; bits, tiers and template names",function()
		local Pets=shared("PetCatalog")
		assert(#Pal.Rows==6)
		local weights={30,30,14,14,9,3}
		local tiers={"common","common","uncommon","uncommon","rare","legendary"}
		local rigs={"puppy","kitten","fox","fawn","axolotl","dragon"}
		for i,row in ipairs(Pal.Rows)do
			assert(row.id==ALL[i]and row.rig==rigs[i]and row.weight==weights[i]and row.tier==tiers[i]and Pal.byId[row.id]==row)
			assert(Pal.tier(row.id)==row.tier and Pal.isPal(row.id))
			assert(row.bit==Pets.byId[row.id].index-1 and row.template==string.upper(string.sub(row.rig,1,1))..string.sub(row.rig,2))
			local rig=on.require(on.shared["Pal"..row.template.."Rig"])
			assert(rig.id==row.rig and rig.legacyId==row.id and rig.fitFrom=="pip"and string.lower(rig.tier)==row.tier)
			assert(rig.name==row.name and rig.description==row.description,row.rig..": copy the rig's name and line into PalEgg.Rows")
			assert(plain(Color3.fromHex(rig.palette.body))==plain(row.color)and plain(Color3.fromHex(rig.palette.secondary))==plain(row.accent),
				row.rig..": copy the rig's palette into PalEgg.Rows")
			assert(plain(Color3.fromHex(rig.signaturePalette.primary))==plain(row.color)and plain(Color3.fromHex(rig.signaturePalette.secondary))==plain(row.accent),
				row.rig..": the rows are the proposal's signature palette")
			local named={};for _,piece in ipairs(rig.pieces)do named[piece.name]=true end
			for _,piece in ipairs(Pal.Pieces)do assert(named[piece],row.rig.." "..piece);named[piece]=nil end
			assert(next(named)=="MouthO"and next(named,"MouthO")==nil,"only the drawn O mouth is not uploaded")
			assert(#row.description<=60)
		end
		assert(not Pal.isPal("pip")and not Pal.isPal("blip")and not Pal.isPal(nil)and Pal.tier("pip")==nil and Pal.tier({})==nil)
	end)
	test("price by pals owned: 0, 40, 70, 110, 160, 220, clamped; owned counts the six bits only",function()
		for n,price in pairs({[0]=0,[1]=40,[2]=70,[3]=110,[4]=160,[5]=220,[6]=220,[9]=220,[-1]=0})do assert(Pal.price(n)==price,n.." "..Pal.price(n))end
		assert(Pal.price(nil)==0)
		local Eggs=shared("EggCatalog")
		assert(Pal.owned(Eggs.mask({"pip","blip"}))==0 and Pal.owned(Eggs.mask({"pip","orbit","eclipse_orbit"}))==2)
		assert(Pal.owned(255)==6 and Pal.owned(nil)==0)
	end)
	test("the view: the ready pals not owned, weights rescaled, exact chances, a text pool key, rest and all",function()
		local Eggs=shared("EggCatalog")
		local v=Pal.view(Eggs.mask({"pip"}),"random",ALL)
		assert(v.egg=="pal"and v.price==0 and v.mode=="random"and v.total==100 and #v.items==6 and v.owned==0 and not v.all and not v.rest and v.next==nil)
		for i,item in ipairs(v.items)do
			assert(item.id==ALL[i]and item.units==Pal.Rows[i].weight and math.abs(item.percent-item.units)<1e-9)
			assert(item.rarity==Pal.Rows[i].tier and item.tier==item.rarity and item.name==Pal.Rows[i].name and item.owned==false)
		end
		local w=Pal.view(Eggs.mask({"pip","puddle","eclipse_orbit"}),"random",{"puddle","wick","orbit","eclipse_orbit"})
		assert(w.price==70 and w.total==44 and #w.items==2 and w.owned==2 and w.items[1].id=="wick"and math.abs(w.items[1].percent-30/44*100)<1e-9)
		local keys={}
		for _,mask in ipairs({1,3,9,255})do for _,mode in ipairs({"random","fixed"})do for _,ready in ipairs({ALL,{"puddle"},{}})do
			local key=Pal.view(mask,mode,ready).poolKey
			assert(type(key)=="string"and #key<=32 and string.match(key,"^pal%.%x%x%.%x%x%.%a+$")and not keys[key],key);keys[key]=true
		end end end
		assert(Pal.view(129,"random",ALL).poolKey==Pal.view(1,"random",ALL).poolKey,"the Bunny is not in the key")
		local done=Pal.view(255,"random",ALL)
		assert(done.price==220 and done.rest and done.all and done.total==0 and #done.items==0 and done.owned==6)
		local none=Pal.view(1,"random",{})
		assert(none.rest and not none.all and none.total==0)
	end)
	test("the roll: DailyRack.roll over the view gives each pal exactly its units; never one owned",function()
		local Rack,Eggs=shared("DailyRack"),shared("EggCatalog")
		for _,mask in ipairs({Eggs.mask({"pip"}),Eggs.mask({"pip","wick","foxfire_wick"})})do
			local v=Pal.view(mask,"random",ALL)
			local got={}
			for i=0,v.total-1 do local id,rarity=Rack.roll(v,(i+.5)/v.total);got[id]=(got[id]or 0)+1;assert(rarity==Pal.tier(id)and not Eggs.isOwned(mask,id))end
			for _,item in ipairs(v.items)do assert(got[item.id]==item.units,item.id)end
		end
		assert(Rack.roll(Pal.view(255,"random",ALL),.5)==nil)
	end)
	test("restricted: the next pal common to legendary at 100%, no roll",function()
		local Rack,Eggs=shared("DailyRack"),shared("EggCatalog")
		local mask=Eggs.mask({"pip"})
		for i=1,6 do
			local v=Pal.view(mask,"fixed",ALL)
			assert(v.next==ALL[i]and v.total==1 and v.items[1].units==1 and v.items[1].percent==100)
			for at=2,#v.items do assert(v.items[at].units==0 and v.items[at].percent==0)end
			assert(Rack.roll(v,nil)==ALL[i])
			mask=bit32.bor(mask,Eggs.bit(ALL[i]))
		end
		assert(Pal.view(mask,"fixed",ALL).next==nil)
	end)
	test("ready: only the whole template, every piece a MeshPart with a mesh id; anything missing is false, never an error",function()
		local t=offline.fresh("new")
		local P=t.require(t.shared.PalEgg)
		assert(not P.ready("orbit")and #P.readyIds()==0,"no PetAssets")
		local assets=offline.Instance.new("Folder");assets.Name="PetAssets";assets.Parent=t.game.ReplicatedStorage
		assert(not P.ready("orbit"),"no template")
		local model=offline.Instance.new("Model");model.Name="Fox";model.Parent=assets
		assert(not P.ready("orbit"),"an empty template")
		local parts={}
		for _,piece in ipairs(P.Pieces)do
			local part=offline.Instance.new("MeshPart")
			part.Name="Fox__"..piece;part.MeshId="rbxassetid://123";part.Parent=model;parts[piece]=part
		end
		local marker=offline.Instance.new("CFrameValue");marker.Name="PawsOrigin";marker.Parent=model
		parts.Tail.MeshId="";assert(not P.ready("orbit"),"a placeholder mesh")
		parts.Tail.MeshId="rbxassetid://9";parts.CharmDot.Parent=nil;assert(not P.ready("orbit"),"a missing piece")
		parts.CharmDot.Parent=model
		assert(P.ready("orbit")and #P.readyIds()==1 and P.readyIds()[1]=="orbit")
		assert(not P.ready("wick")and not P.ready("pip")and not P.ready(nil))
	end)
	test("the seam is refused outside Studio",function()
		local t=offline.fresh("new")
		local P=t.require(t.shared.PalEgg)
		local services=offline.services.RunService
		local was=services.IsStudio
		services.IsStudio=function()return false end
		local refused=P.inject({on=true,ready=ALL})
		services.IsStudio=was
		assert(refused==false and P.enabled()==t.require(t.shared.FeatureFlags).PalEgg and #P.readyIds()==0)
	end)
	test("on: the six join after the Bear and the Bunny, named, in their own colours; the Bear and the Bunny stay neutral",function()
		local Pets,Defs,Palette=shared("PetCatalog"),shared("PetRigDefinitions"),shared("PetPalette")
		local order={};for i,pet in ipairs(Pets.active)do order[i]=pet.id end
		assert(table.concat(order," ")=="pip blip puddle wick orbit bloom_pip foxfire_wick eclipse_orbit",table.concat(order," "))
		local old=offShared("PetCatalog")
		for i,pet in ipairs(Pets.collection)do assert(pet.id==old.collection[i].id and pet.index==i,"the saved order and bits never move")end
		for _,row in ipairs(Pal.Rows)do
			local pet,def=Pets.byId[row.id],Defs[row.id]
			assert(pet.name==row.name and pet.description==row.description and pet.earned==nil)
			assert(plain(pet.color)==plain(row.color)and plain(pet.accent)==plain(row.accent))
			assert(def.id==row.rig and def.fitFrom=="pip"and def.wearableItems==Defs.pip.wearableItems and def.attachments==Defs.pip.attachments)
			local own=Palette.original(row.id)
			assert(plain(own.body)==plain(row.color)and plain(own.secondary)==plain(row.accent))
			assert(plain(Palette.resolve(row.id,nil).body)==plain(row.color),"undyed: its own colour")
		end
		for _,id in ipairs({"pip","blip"})do
			assert(same(plain(Palette.resolve(id,nil)),plain(offShared("PetPalette").resolve(id,nil))))
			assert(Defs[id].palette.body=="#FFFFFF"and Defs[id].palette.secondary=="#A8A5AE"and same(plain(Pets.byId[id]),plain(old.byId[id])))
		end
		assert(not shared("EarnedPets").enabled("puddle")and #shared("EarnedPets").Order==1,"never an earned pet")
	end)
	test("on: worn colours, the original pick, doses and the Bear's items all work on a pal; hats sit as on the Bunny",function()
		local Palette,Colours,Hue,Wear=shared("PetPalette"),shared("ColourCatalog"),shared("HueCatalog"),shared("WearableCatalog")
		local colour=Colours.Rows[1]
		for _,row in ipairs(Pal.Rows)do
			assert(plain(Palette.resolve(row.id,{mainColour=colour.id}).body)==plain(Color3.fromHex(colour.hex)))
			assert(plain(Palette.resolve(row.id,{mainColour=Colours.Original,secondaryColour=Colours.Original}).secondary)==plain(row.accent))
			local counts=table.create(#Hue.Order,0);counts[1]=5
			if Hue.validCounts(counts)then
				assert(plain(Palette.resolve(row.id,{mainDoses=counts}).body)~=plain(row.color),"a dye changes it")
			end
			assert(#Wear.forPet(row.id,math.huge).order==#Wear.forPet("pip",math.huge).order and #Wear.eggBases(row.id)==#Wear.eggBases("pip"))
			assert(plain(Wear.fitOffset(row.rig,"sunhat"))~=nil and Wear.fitOffset(row.rig,"sunhat")==Wear.fitOffset("bunny","sunhat"))
			assert(shared("DailyRack").period(row.id)==shared("DailyRack").period("pip"),"the Outfit Egg deals for it")
		end
	end)
	test("on: the Dragon never draws grown horns or wings (its meshes have them); they stay authored; every other pal draws them",function()
		local Defs,Rules=shared("PetRigDefinitions"),shared("PetAttachmentRules")
		local grown={horns=5,claws=5,wings=5}
		for _,id in ipairs({"pip","blip","puddle","wick","orbit","bloom_pip","foxfire_wick","eclipse_orbit"})do
			local shown=Rules.resolve(Defs[id],grown,{Hat="none"})
			local dragon=id=="eclipse_orbit"
			local drawn=0;for _,a in ipairs(shown.show)do if a.feature then drawn+=1 end end
			assert(shown.stages.horns==(if dragon then 0 else 5)and shown.stages.wings==(if dragon then 0 else 5)and drawn==(if dragon then 0 else 4),id)
			assert((shown.charmLift>0)==not dragon)
			-- authored, so PetPlayVisual never falls back to the procedural ones
			assert(Rules.hasFeature(Defs[id],"horns")and Rules.hasFeature(Defs[id],"wings"))
		end
		assert(Defs.pip.undrawnFeatures==nil and grown.horns==5,"the earned stages are untouched")
	end)
	test("on: the Book counts none of them: the same pages, totals and milestones; extras on the Pets page",function()
		local book,was=shared("BookCatalog"),offShared("BookCatalog")
		assert(same(book.PageOrder,was.PageOrder)and same(plain(book.Milestones),plain(was.Milestones)))
		for _,id in ipairs(book.PageOrder)do assert(#book.Pages[id].items==#was.Pages[id].items,id)end
		assert(#book.Pages.pets.extras==6 and book.Pages.pets.extras[1].id=="puddle"and book.Pages.pets.extras[1].name=="Puppy")
		local Eggs=shared("EggCatalog")
		local state={inventoryMask=Eggs.mask({"pip","blip"})}
		assert(book.pagePercent(state,"pets")==100);state.inventoryMask=255
		assert(book.pagePercent(state,"pets")==100 and book.pageProgress(state,"pets").owned==2)
	end)
	test("on: the switch rack_pals (missing on, off by config or /rack pals off, needs daily_rack); no chat line for a pal",function()
		local Rack,Config=shared("DailyRack"),on.require(on.server.RackConfig)
		assert(Rack.key("pals")=="rack_pals"and Rack.attribute("pals")=="RackPals_on"and Rack.EggSwitch.pal=="pals"and Rack.Defaults.pals==true)
		assert(Rack.resolve("pals",nil,nil,true)and not Rack.resolve("pals",false,nil,true)and not Rack.resolve("pals",nil,nil,false))
		assert(Rack.inject({flags={DailyRack=true},studio=true})and Rack.on("pals"))
		assert(Rack.inject({flags={DailyRack=true},studio=true,rack=false})and not Rack.on("pals"))
		assert(Rack.inject({flags={DailyRack=true},studio=true,pals=false})and not Rack.on("pals"))
		assert(Config.parse("/rack pals off").features[1]=="pals")
		assert(shared("HatchAnnounce").fromView(Pal.view(1,"random",ALL),"eclipse_orbit","item")==nil)
	end)
	end)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
