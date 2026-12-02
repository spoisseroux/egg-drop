-- Beta (62) row 19 (Spencer: "the textures for egg when they hatch should be already loaded in before getting to the
-- hatch screen!!"): HatchWarmup's pure parts and the machine's hooks. The egg id -> 2D art and 3D shell tables (as
-- EggHatchView had them), the asset list per egg (its shell colorMap, the stage atlases with the egg sprites, the Hatch
-- eggs shell art, the checker; the Stat Egg's snack art; the nest's Stars token; never a mesh id), the background list
-- (deduplicated, capped), the request dedupe and the selection trigger's rate, readiness, and EggMachineClient's
-- warm-at-press and bounded reveal hold (at most Machine.AssetHold = .6 s, none without the dep).
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.HatchWarmup)(PlayerScripts.Client).
return function(client)
	local Warm=require(client.HatchWarmup)
	local Machine=require(client.EggMachineClient)
	local Models=require(game:GetService("ReplicatedStorage").Shared.EggModels)
	local EggArt=require(client.EggArtAssets)
	local Display=require(client.HatchDisplayAssets)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function has(list,value)return table.find(list,value)~=nil end
	local function id(n)return "rbxassetid://"..n end

	-- A stand-in for the live tables: each id says what it is.
	local src={
		models={Egg={TopShell={mesh=id(9001)},BottomShell={mesh=id(9002)},Core={mesh=id(9003)}},Star={mesh=id(9004),colorMap=id(41)},
			Types={toy={colorMap=id(11)},hue={colorMap=id(12)},material={colorMap=id(13)},feature={colorMap=id(14)},stat={colorMap=id(15)},
				companion={colorMap=id(16)}}},
		eggArt={Atlas=id(21),companion=id(22),hue=id(23),material=id(24)},
		stageArt={burst=id(31),bits=id(32),egg={"bits",768,256,256,320},statEgg={"bits",512,256,256,320}},
		burst=id(31), -- HatchDisplayItem.Burst: the same atlas as the stage's
		checker=id(33),
		snack={BiscuitTexture=id(51),Atlas=id(52),IconDecal={heart=id(53),power=id(54)},MeshIds={snack={Biscuit=id(9101)}}},
	}

	test("the art tables: every Hatch eggs tile's 2D shell and 3D shell as EggHatchView had them; the nest wears the Customization shell",function()
		local art={toy="toy",look="hue",outfit="hue",deck="hue",paint="hue",toycolour="toy",stat="feature",name="material",hue="hue",
			material="material",feature="feature",companion="companion"}
		-- 2026-12-02 (Spencer: "Three of the eggs have the same texture"): the Outfit, Paint, Deck, Toy Colour and Names
		-- Eggs wear their own 3D shells (live EggModels has them); a models table without them keeps the borrowed one.
		local own={stat=true,outfit=true,paint=true,deck=true,toycolour=true,name=true}
		for egg,want in pairs(art)do
			assert(Warm.artOf(egg)==want,egg)
			assert(Warm.shellOf(egg)==(if own[egg]then egg else want),egg)
			assert(Warm.shellOf(egg,src.models)==(if egg=="stat"then "stat"else want),egg.." without its own type")
			if own[egg]then assert(Models.Types[egg]and Models.Types[egg].colorMap,egg.." has its own shell") end
		end
		assert(Warm.hatchShell("outfit")=="outfit"and Warm.hatchShell("outfit",src.models)=="hue")
		assert(Warm.artOf("nest")=="nest"and Warm.shellOf("nest")=="nest","EggHatchView's own tables never change")
		-- 2026-12-03: the Bonus Egg hatches in its own 3D shell (EggModels.Types.nest); its 2D art is still the hue's
		assert(Warm.hatchArt("nest")=="hue"and Warm.hatchShell("nest")=="nest"and Warm.hatchShell("stat")=="stat")
		assert(Warm.hatchShell("nest",{Types={}})=="hue","models without the nest shell keep the hue")
	end)

	test("the list per egg: its shell colorMap first, the stage atlases (the egg sprites), the shell art, the checker; deduplicated, no mesh",function()
		local toy=Warm.eggImages("toy",src)
		assert(toy[1]==id(11),"the egg's own texture first")
		for _,want in ipairs({id(31),id(32),id(21),id(33)})do assert(has(toy,want),want)end
		assert(#toy==5,"burst once (stage and HatchDisplayItem share it); the toy has no per-type 2D fallback: "..#toy)
		local look=Warm.eggImages("look",src)
		assert(look[1]==id(12)and has(look,id(23)),"the Customization Egg: the Hue shell, 3D and 2D")
		local stat=Warm.eggImages("stat",src)
		assert(stat[1]==id(15)and not has(stat,id(14)),"the Stat Egg's own shell texture, not the Feature one")
		local name=Warm.eggImages("name",src)
		assert(name[1]==id(13)and has(name,id(24)),"the Names Egg: the Material shell")
		for _,egg in ipairs(Warm.Kinds)do
			for _,uri in ipairs(Warm.imagesFor(egg,src))do
				assert(not uri:match("^rbxassetid://9%d%d%d$"),egg.." never asks for a mesh id as an image: "..uri)
			end
		end
	end)

	test("the extras: the Stat Egg's snack (biscuit texture, stat icons, atlas); the nest's Stars token; other eggs none",function()
		local stat=Warm.imagesFor("stat",src)
		for _,want in ipairs({id(15),id(51),id(52),id(53),id(54)})do assert(has(stat,want),want)end
		assert(not has(Warm.imagesFor("toy",src),id(51)))
		local nest=Warm.imagesFor("nest",src)
		assert(nest[1]==id(12)and has(nest,id(41))and has(nest,id(23)),"the nest: Customization shell and the Stars token")
		assert(#Warm.imagesFor("toy",src)==#Warm.eggImages("toy",src))
	end)

	test("missing tables (a module being rewritten) only drop their art; junk ids never get in",function()
		local only=Warm.eggImages("toy",{models=src.models})
		assert(#only==1 and only[1]==id(11))
		assert(#Warm.eggImages("toy",nil)==0)
		local junk=Warm.eggImages("toy",{checker="",burst="http://x",stageArt={a=5,b="rbxassetid://abc",c="123"}})
		assert(#junk==1 and junk[1]==id(123),"a bare number is canonical; the rest dropped")
	end)

	test("the background list: every kind's images once, eggs on sale first, capped",function()
		local all=Warm.allImages(src)
		local seen={}
		for _,uri in ipairs(all)do assert(not seen[uri],"once: "..uri);seen[uri]=true end
		assert(all[1]==id(11),"the Toy Egg (first on sale) leads")
		for _,want in ipairs({id(11),id(12),id(13),id(14),id(15),id(16),id(41),id(51)})do assert(seen[want],want)end
		assert(#Warm.allImages(src,3)==3 and Warm.allImages(src,3)[1]==id(11))
		assert(#all<=Warm.Cap)
	end)

	test("the live tables: every egg kind has an EggModels shell with a colorMap; the list stays under the cap; no EggModels or split-half mesh",function()
		local live={models=Models,eggArt=EggArt}
		local ok,Snack=pcall(require,client.SnackModel)
		if ok then live.snack=Snack end
		for _,egg in ipairs(Warm.Kinds)do
			local typ=Models.Types[Warm.hatchShell(egg)]
			assert(typ and typ.colorMap,egg.." has a shell texture")
			local images=Warm.eggImages(egg,live)
			assert(images[1]==typ.hatchMap and has(images,typ.colorMap),egg.." the hatching shell's map first, then the panel's")
		end
		local meshes={}
		for _,key in ipairs({"TopShell","BottomShell","Core"})do meshes[Models.Egg[key].mesh]=true end
		meshes[Models.Star.mesh]=true
		for _,half in pairs(Display.Halves)do meshes[half.mesh]=true end
		if ok then for _,pieces in pairs(Snack.MeshIds)do for _,mesh in pairs(pieces)do meshes[mesh]=true end end end
		local all=Warm.allImages(live)
		assert(#all>=7 and #all<=Warm.Cap,#all)
		for _,uri in ipairs(all)do assert(not meshes[uri],"a mesh id asked for as an image: "..uri)end
		assert(#Warm.shellTypes(Models)==12,"one textured shell per type: toy, hue, stat, material, feature, companion, (2026-12-02) outfit, paint, deck, toycolour, name, and (2026-12-03) the Bonus Egg's nest")
	end)

	test("the dedupe: asked once per priority; a higher priority asks again (the boost); a failed one again; a loaded one never",function()
		local asked,failed={},{}
		local loaded={[id(3)]=true}
		local function isLoaded(uri)return loaded[uri]==true end
		local first=Warm.plan({id(1),id(2),id(3)},asked,failed,.5,isLoaded)
		assert(#first==2 and first[1]==id(1)and first[2]==id(2),"the loaded one is skipped")
		assert(#Warm.plan({id(1),id(2)},asked,failed,.5,isLoaded)==0,"a panel reopen asks for nothing")
		local boost=Warm.plan({id(1),id(2)},asked,failed,2,isLoaded)
		assert(#boost==2 and asked[id(1)]==2,"the chosen egg jumps the queue")
		assert(#Warm.plan({id(1)},asked,failed,.5,isLoaded)==0,"a lower priority after never asks again")
		failed[id(2)]=true
		local again=Warm.plan({id(1),id(2)},asked,failed,2,isLoaded)
		assert(#again==1 and again[1]==id(2),"a failed one is asked again")
		loaded[id(1)]=true
		assert(#Warm.plan({id(1)},{},{},2,isLoaded)==0)
	end)

	test("the selection trigger: known eggs only (a machine drop in any case); once a second per egg",function()
		assert(Warm.kindOf("Toy")=="toy"and Warm.kindOf("Stat")=="stat"and Warm.kindOf("look")=="look"and Warm.kindOf("nest")=="nest")
		assert(Warm.kindOf("bogus")==nil and Warm.kindOf(nil)==nil and Warm.kindOf(4)==nil)
		local last={}
		assert(Warm.trigger(last,"toy",10))
		assert(not Warm.trigger(last,"toy",10.5),"a hold asking every frame warms once")
		assert(Warm.trigger(last,"look",10.5),"another egg at once")
		assert(Warm.trigger(last,"toy",10+Warm.Again))
		assert(not Warm.trigger(last,nil,20))
	end)

	test("ready: every egg image Success, by the engine's fetch status",function()
		local status={[id(1)]="Success",[id(2)]="Loading"}
		local function read(uri)return status[uri]or "None"end
		assert(Warm.readyWith({id(1)},read)and not Warm.readyWith({id(1),id(2)},read)and Warm.readyWith({},read))
		assert(not Warm.readyWith({id(3)},read),"never asked is not ready")
	end)

	-- The machine (EggMachineClient): a stand-in rig as its own spec's, with the two deps.
	local function rig(withDeps)
		local r={now=100,warmed={},ready=false,opened={}}
		r.cinematic={}
		local deps={step=false,clock=function()return r.now end,cinematic=r.cinematic,corner=function()return true end,
			room=function()return nil end,random=Random.new(7),warn=function()end,audio={play=function()return true end}}
		if withDeps then
			deps.warmEgg=function(kind)table.insert(r.warmed,kind)end
			deps.assetsReady=function(kind)r.asked=kind;return r.ready end
		end
		r.machine=Machine.new(deps)
		function r.advance(seconds)
			local left=seconds
			while left>1e-9 do local dt=math.min(1/60,left);r.now+=dt;left-=dt;r.machine:step(dt)end
		end
		return r
	end

	test("the machine: the press warms its egg (lower-case type) while the crank plays",function()
		local r=rig(true)
		assert(r.machine:bought("toyBuy","t-1")and r.warmed[1]=="toy")
		r.machine:bought("statEggBuy",nil)
		assert(r.warmed[2]=="stat")
		assert(Machine.assetHold(0,.59,false)and not Machine.assetHold(0,.6,false)and not Machine.assetHold(0,.1,true))
		assert(Machine.AssetHold<=.6)
	end)

	test("the machine: a reveal whose egg art is not in waits at most .6 s past its landing; in, it goes at the landing",function()
		local r=rig(true)
		r.machine:bought("hueBuy","h-1")
		r.advance(.1)
		local mine={}
		r.cinematic.onPlay(mine)
		r.advance(.9)
		assert(r.cinematic.gate(mine)and r.asked=="hue","landed, art not in: still held")
		r.advance(.5)
		assert(r.cinematic.gate(mine),"held .5 s past")
		r.advance(.12)
		assert(not r.cinematic.gate(mine),"never past AssetHold")
		local ok=rig(true);ok.ready=true
		ok.machine:bought("hueBuy","h-2");ok.advance(.1)
		local fast={};ok.cinematic.onPlay(fast)
		ok.advance(.8);assert(ok.cinematic.gate(fast))
		ok.advance(.1);assert(not ok.cinematic.gate(fast),"art in: released at the landing, as before")
		local plain=rig(false)
		plain.machine:bought("hueBuy","h-3");plain.advance(.1)
		local before={};plain.cinematic.onPlay(before)
		plain.advance(.9);assert(not plain.cinematic.gate(before),"no dep: no hold")
	end)

	test("the machine: the Stat Egg's own reveal (deferred) opens at most .6 s late for its art, at once when the art is in",function()
		local function open(ready)
			local r=rig(true);r.ready=ready
			assert(r.machine:bought("statEggBuy",nil))
			local start=r.now
			local reveal={}
			assert(r.machine:deliver("Stat",function()table.insert(r.opened,r.now-start)end,reveal))
			r.advance(3)
			assert(#r.opened==1,"opened once")
			return r.opened[1],r
		end
		local quick=open(true)
		local slow,r=open(false)
		assert(r.asked=="stat")
		assert(slow>quick+.55 and slow<=quick+Machine.AssetHold+.02,("held %.2f s"):format(slow-quick))
	end)

	-- Beta (63) row 3, Spencer: "When the egg is hatching on the hatch egg screen it shouldn't show the zigzag thing in
	-- on the egg texture, just the crack growing from the new hatch anim".
	test("beta (63) row 3: the hatching shell wears the no-seam map (first in its list, on the rack), the panel egg its colorMap",function()
		local types={}
		for kind,typ in pairs(src.models.Types)do types[kind]=table.clone(typ)end
		types.toy.hatchMap=id(61)
		local models=table.clone(src.models);models.Types=types
		local toy=Warm.eggImages("toy",{models=models})
		assert(#toy==2 and toy[1]==id(61)and toy[2]==id(11),"the no-seam map first, the panel's colorMap after")
		local hue=Warm.eggImages("look",{models=models})
		assert(#hue==1 and hue[1]==id(12),"a type with no no-seam map yet: its colorMap, once")
		-- the live table: every type has a NoSeam entry, its hatchMap is that id once uploaded, else its colorMap
		for _,kind in ipairs(Models.Order)do
			local typ=Models.Types[kind]
			local n=Models.NoSeam[kind]
			assert(type(n)=="number",kind.." has a NoSeam entry")
			local want=if n>0 then "rbxassetid://"..n else typ.colorMap
			assert(typ.hatchMap==want and Models.hatchMap(kind)==want,kind)
			if n>0 then assert(want~=typ.colorMap,kind.." the no-seam map is not the zig-zag one")end
		end
		assert(Models.NoSeam.companion==130682441511149,"the companion's no-seam map (beta 36, OnboardV2.NoSeamId)")
		assert(Models.hatchMap("bogus")==nil,"no type, no map")
	end)

	return{passed=#cases,cases=cases}
end
