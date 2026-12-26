-- Batch 2 lane C (artifacts/handoff-2026-12/PLAN-2.md, FABLE-BRIEFS-2.md 3, 4 and 8), the server and shared parts:
--   RareLook      the tier from what a pet wears (finish, colours, outfit pieces; the rarest wins), the signal (Glitter's
--                 Epic dropped, Glimmer its own look, guests never unless forced), the pick (nearest 6 on screen, ranges,
--                 AliveBudget 1 and 2, Reduced Motion), the beats, the star steps, the gem and the Rarest line
--   switches      `rarelook` and `levels_topup` explicit off on live (missing), on in the beta and Studio; `store_hatch3`
--                 off everywhere when missing; the publishers' parse and readback
--   names         12 top-up pieces at 75 / 99 (never earned or listed while off; owned stay), Golden (guest lane: never
--                 earned, rolled or listed until owned; NameState.grantPiece), /unlockall gives them all, StatRewards
--   level 99      the packet, the line in the stat's colour, the queue key, Host.watchWith: the first look records, a
--                 crossing sends once, the next publish never again, off records without sending
--   Hatch x3      the pass row (id 0), listed only with the switch on and restricted == false (fails closed), an owner
--                 always; StoreService.snapshot and the prompt's refusals; hatch3 usable never turned off for an owner
-- Offline: DASH_SPECS="Batch2LaneCServer" python scripts/run_dash_server_specs.py
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local RareLook=require(Shared.RareLook)
	local Alive=require(Shared.Alive)
	local Levels=require(Shared.Levels)
	local Names=require(Shared.NameCatalog)
	local Wear=require(Shared.WearableCatalog)
	local StoreCatalog=require(Shared.StoreCatalog)
	local Announce=require(Shared.HatchAnnounce)
	local Stats=require(Shared.StatCatalog)
	local Places=require(Shared.Places)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	-- An outfit piece of `rarity` the Bear can wear, as a worn map {slotKey = id}.
	local function wearing(petId,rarity)
		for _,item in pairs(Wear.forPet(petId,math.huge).byId)do
			if item.rarity==rarity and item.slot then
				local keys=Wear.slotKeys(petId,item.slot)
				if keys and keys[1]then return {[keys[1]]=item.id},item end
			end
		end
		return nil
	end

	-- ── RareLook ──────────────────────────────────────────────────────────────────────────────────────────────────────
	test("rare look: the tier is the rarest thing worn (finish, colours, outfit); common and rare are nothing",function()
		assert(RareLook.of("pip",{})==nil and RareLook.of("pip",nil)==nil)
		assert(RareLook.tier("pip",{paintMat="satin",mainColour="pixie_pink"})=="sparkle","a Sparkle colour")
		assert(RareLook.tier("pip",{mainColour="lemon_zap"})=="epic","an Epic colour")
		assert(RareLook.tier("pip",{paintMat="matte"})==nil and RareLook.tier("pip",{paintMat="gloss"})==nil,"common and rare: nothing")
		local r=RareLook.of("pip",{paintMat="pearl",mainColour="lemon_zap"})
		assert(r.tier=="sparkle"and r.kind=="finish"and r.name=="Pearl","the rarest wins: Pearl over Lemon Zap")
		assert(RareLook.tier("pip",{paintMat="glimmer",mainColour="pixie_pink"})=="glimmer","Glimmer ranks above Sparkle")
		local epicWorn,epicItem=wearing("pip","epic")
		if epicWorn then
			local w=RareLook.of("pip",{wearables=epicWorn})
			assert(w.tier=="epic"and w.kind=="item"and w.id==epicItem.id,"an Epic outfit piece")
		end
		local legendWorn=wearing("pip","legendary")
		if legendWorn then assert(RareLook.tier("pip",{wearables=legendWorn,mainColour="lemon_zap"})=="sparkle","legendary reads Sparkle")end
		assert(RareLook.tier("pip",{mainColour="nope",paintMat="nope",wearables={Hat="nope"}})==nil,"unknown ids: nothing")
	end)
	test("rare look: the signal drops Glitter's Epic catch-light, leaves Glimmer to R1, never a guest unless forced",function()
		assert(RareLook.signal("epic",nil,false)=="epic"and RareLook.signal("sparkle",nil,false)=="sparkle")
		assert(RareLook.signal("epic","glitter",false)==nil,"Glitter already sparkles: no catch-light")
		assert(RareLook.signal("sparkle","glitter",false)=="sparkle","a Sparkle tier on Glitter still twinkles gold")
		assert(RareLook.signal("glimmer","glimmer",false)==nil and RareLook.signal(nil,nil,false)==nil)
		assert(RareLook.signal("sparkle",nil,true)==nil and RareLook.signal("epic",nil,true)==nil,"guests: never")
		assert(RareLook.signal(nil,nil,true,"sparkle")=="sparkle","the golden guest: forced")
		assert(RareLook.signal(nil,nil,true,"glimmer")==nil,"only epic or sparkle can be forced")
	end)
	test("rare look: the pick is the nearest 6 on screen, inside each range; budget 1 Sparkle inside 20 only; 2 and Reduced none",function()
		local list={}
		for i=1,10 do table.insert(list,{key="p"..i,kind=if i%2==0 then "sparkle"else "epic",d=i*3,screen=true})end
		table.insert(list,{key="off",kind="sparkle",d=1,screen=false})
		table.insert(list,{key="far",kind="epic",d=41,screen=true})
		table.insert(list,{key="glint",kind="glint",d=2,screen=true})
		local picked=RareLook.pick(list,0,false)
		local n=0;for _ in pairs(picked)do n+=1 end
		assert(n==6,"six at most: "..n)
		assert(picked.glint and picked.p1 and picked.p2 and picked.p3 and picked.p4 and picked.p5,"nearest first, the glint counts")
		assert(not picked.off and not picked.far and not picked.p6,"off screen, past 40 studs, the seventh")
		local farSparkle=RareLook.pick({{key="s",kind="sparkle",d=59,screen=true},{key="e",kind="epic",d=39,screen=true}},0,false)
		assert(farSparkle.s and farSparkle.e and not RareLook.pick({{key="s",kind="sparkle",d=61,screen=true}},0,false).s)
		local low=RareLook.pick({{key="s",kind="sparkle",d=19,screen=true},{key="s2",kind="sparkle",d=21,screen=true},
			{key="e",kind="epic",d=5,screen=true},{key="g",kind="glint",d=5,screen=true}},1,false)
		assert(low.s and not low.s2 and not low.e and not low.g,"budget 1: Sparkle inside 20 studs only")
		assert(next(RareLook.pick({{key="s",kind="sparkle",d=2,screen=true}},2,false))==nil,"budget 2: none")
		assert(next(RareLook.pick({{key="s",kind="sparkle",d=2,screen=true}},0,true))==nil,"Reduced Motion: none")
		assert(next(RareLook.pick({{key="s",kind="sparkle",d=0/0,screen=true}},0,false))==nil,"no distance: none")
	end)
	test("rare look: beats, star steps, the gem and the Rarest line",function()
		assert(RareLook.nextAt("epic",10,0)==15 and RareLook.nextAt("epic",10,1)==17)
		assert(RareLook.nextAt("sparkle",0,.5)==3.5 and RareLook.nextAt("glimmer",0,.5)==math.huge)
		assert(RareLook.Beat.epic.count==1 and RareLook.Beat.sparkle.count==2 and RareLook.Steps.count==3)
		assert(RareLook.Beat.epic.colour=="#9B6BE8"and RareLook.Beat.sparkle.colour=="#FFD66B")
		assert(RareLook.stepped({moving=true,air=0},{moving=false,air=0}),"a stop after a walk")
		assert(RareLook.stepped({moving=false,air=.4},{moving=false,air=0}),"a landing")
		assert(not RareLook.stepped({moving=true,air=0},{moving=true,air=0})and not RareLook.stepped(nil,{moving=false}))
		assert(RareLook.gem("epic")=="#9B6BE8"and RareLook.gem("sparkle")=="#FFD66B"and RareLook.gem(nil)==nil and RareLook.gem("rare")==nil)
		assert(RareLook.gem("glimmer",0)=="#9FF3E6"and RareLook.gem("glimmer",3)=="#C9B8FF"and RareLook.gem("glimmer",6)=="#FFE9A6")
		assert(RareLook.gem("glimmer",6,true)=="#9FF3E6","Reduced Motion: held")
		local get=require(Shared.UICopy).get
		assert(RareLook.line(RareLook.of("pip",{paintMat="pearl"}),get)=="Rarest: Pearl finish · Sparkle")
		assert(RareLook.line(RareLook.of("pip",{mainColour="lemon_zap"}),get)=="Rarest: Lemon Zap · Epic")
		assert(RareLook.line(nil,get)==nil)
		assert(#RareLook.line(RareLook.of("pip",{paintMat="pearl"}),get)<=40,"inside the 36-letter cap (UTF-8 dot)")
	end)

	-- ── Switch defaults ───────────────────────────────────────────────────────────────────────────────────────────────
	test("switches: rarelook and levels_topup missing = off on live, on in the beta and Studio; store_hatch3 off everywhere",function()
		assert(table.find(Alive.Features,"rarelook")and Alive.Defaults.rarelook==false and Alive.BetaDefaults.rarelook==true)
		assert(Alive.ceiling("rarelook",{AliveRareLook=true},Places.Live,false))
		assert(Alive.resolve("rarelook",nil,nil,true,false)==false,"live, no key: off")
		assert(Alive.resolve("rarelook",nil,nil,true,true)==true,"beta or Studio, no key: on")
		assert(Alive.resolve("rarelook",true,nil,true,false)==true and Alive.resolve("rarelook",false,nil,true,true)==false,"a key decides")
		assert(Alive.resolve("rarelook","yes",nil,true,false)==false,"malformed: the default")
		assert(Levels.resolveTopup(nil,nil,true,false)==false and Levels.resolveTopup(nil,nil,true,true)==true)
		assert(Levels.resolveTopup(true,nil,true,false)==true and Levels.resolveTopup(nil,false,true,true)==false)
		assert(Levels.resolveTopup(true,true,false,true)==false,"the ceiling closed: off")
		assert(StoreCatalog.resolveHatch3(nil,nil,true,false)==false and StoreCatalog.resolveHatch3("on",nil,true,false)==false,"no pass yet: off")
		assert(StoreCatalog.resolveHatch3(nil,nil,true,true)==true and StoreCatalog.resolveHatch3("on",nil,true,true)==true,"the pass exists: on")
		assert(StoreCatalog.resolveHatch3(false,nil,true,true)==false and StoreCatalog.resolveHatch3(nil,nil,false,true)==false,"switched off / ceiling closed")
		assert(StoreCatalog.resolveHatch3(true,nil,true)==true and StoreCatalog.resolveHatch3(true,false,true)==false)
		assert(StoreCatalog.resolveHatch3(true,true,false)==false,"the ceiling closed: off")
		assert(StoreCatalog.hatch3Ceiling({flags={StoreHatch3=true},place=Places.Live,studio=false})
			and not StoreCatalog.hatch3Ceiling({flags={StoreHatch3=false},place=Places.Live,studio=false})
			and not StoreCatalog.hatch3Ceiling({flags={StoreHatch3=true},place=1,studio=false}))
	end)
	test("switches: /levels topup and /store hatch3 parse, command and read back; /levels on still parses alone",function()
		local LevelsConfig=require(server.LevelsConfig)
		local StoreConfig=require(server.StoreConfig)
		assert(LevelsConfig.Topup.parse("/levels topup on").value==true and LevelsConfig.Topup.parse("/LEVELS topup clear").value==nil)
		assert(LevelsConfig.Topup.parse("/levels on")==nil and LevelsConfig.parse("/levels topup on")==nil,"two commands, no overlap")
		assert(StoreConfig.parse("/store hatch3 off").value==false and StoreConfig.parse("/store hatch3")==nil)
		-- own / unown are TopupTests' (a pass for this session), never the listing switch's
		local Tests=require(server.TopupTests)
		assert(Tests.parse("/store hatch3 own").value==true and Tests.parse("/STORE hatch3 unown ").value==false and Tests.parse("/store hatch3 own").kind=="own")
		assert(StoreConfig.parse("/store hatch3 own")==nil and Tests.parse("/store hatch3 on")==nil and Tests.parse("/store hatch3")==nil,"no overlap")
		-- a publisher on fakes: override on, then the readback
		local set={}
		local cfg=StoreConfig.new({service=function()error("no service")end,hold=function()end,set=function(n,v)set[n]=v end,
			wait=function()end,spawn=function()end,now=function()return 0 end,ceiling=function()return true end,warn=function()end,
			get=function(n)return set[n]end})
		cfg.publish()
		assert(set[StoreCatalog.Hatch3Attribute]==false,"not loaded: off")
		assert(cfg.command("/store hatch3 on")and set[StoreCatalog.Hatch3Attribute]==true)
		assert(cfg.readback({"hatch3"})[1][2]==true)
		local tset={}
		local topup=LevelsConfig.Topup.new({service=function()error("no service")end,hold=function()end,set=function(n,v)tset[n]=v end,
			wait=function()end,spawn=function()end,now=function()return 0 end,ceiling=function()return true end,warn=function()end,
			beta=function()return false end})
		topup.publish()
		assert(tset[Levels.TopupAttribute]==false)
		topup.values={};topup.loaded=true;topup.publish()
		assert(tset[Levels.TopupAttribute]==false,"loaded, missing, live: off")
		assert(topup.command("/levels topup on")and tset[Levels.TopupAttribute]==true)
	end)

	-- ── Names ─────────────────────────────────────────────────────────────────────────────────────────────────────────
	local function lv(t)local r={};for _,s in ipairs(Stats.Order)do r[s]=t[s]or 1 end;return r end
	test("names: 12 top-up pieces at 75 and 99, one capitalised word of 10 letters or fewer, never in the Names Egg",function()
		local by={}
		for _,piece in ipairs(Names.Pieces)do if piece.topup then by[piece.stat]=by[piece.stat]or {};table.insert(by[piece.stat],piece)end end
		local n=0
		for _,stat in ipairs(Stats.Order)do
			local list=by[stat]
			assert(list and #list==2 and list[1].level==75 and list[2].level==99 and list[1].lane=="stat",stat)
			for _,p in ipairs(list)do n+=1;assert(#p.text<=10 and p.text:match("^%u%l+$"),p.text);assert(not table.find(Names.pool(),p.id))end
		end
		assert(n==12)
		assert(Names.text("starheart")=="Starheart"and Names.text("comet")=="Comet"and Names.text("wizard")=="Wizard")
		local g=Names.piece("golden")
		assert(g and g.text=="Golden"and g.lane=="guest"and not table.find(Names.pool(),"golden"))
		assert(Names.LaneCount.stat==30 and Names.LaneCount.guest==1 and #Names.Pieces==85)
	end)
	test("names: off, the top-up pieces are never earned or listed (an owned one is); on, a 99 earns both; Golden never earned",function()
		local progress={levels={lv({speed=99,heart=80})},claimed=0}
		local off=Names.earnedIds(progress,false)
		assert(table.find(off,"rocket")and not table.find(off,"whoosh")and not table.find(off,"comet")and not table.find(off,"darling"))
		local on=Names.earnedIds(progress,true)
		assert(table.find(on,"whoosh")and table.find(on,"comet")and table.find(on,"darling")and not table.find(on,"starheart"))
		assert(not table.find(on,"golden")and not table.find(Names.earnedIds({levels={lv({speed=99})},claimed=99},true),"golden"))
		assert(not Names.listed(Names.piece("comet"),{},false)and Names.listed(Names.piece("comet"),{},true))
		assert(Names.listed(Names.piece("comet"),{comet=true},false),"owned: always listed")
		assert(not Names.listed(Names.piece("golden"),{},true)and Names.listed(Names.piece("golden"),{golden=true},false))
		assert(Names.listed(Names.piece("rocket"),{},false),"every older piece as before")
		-- the switch read: off unless Levels.topup() (injected: topup true and the track on)
		assert(Levels.inject({topup=true}))
		local ok,problem=pcall(function()
			assert(Levels.topup()and Names.topupOn()and table.find(Names.earnedIds(progress),"comet"))
			assert(Levels.inject({topup=false}))
			assert(not Levels.topup()and not table.find(Names.earnedIds(progress),"comet"))
			assert(Levels.inject({topup=true,switch=false}))
			assert(not Levels.topup(),"the levels switch off: no top-up either")
		end)
		Levels.inject(nil)
		assert(ok,problem)
	end)
	test("names: StatRewards lists the top-up names only while on; NameState.grantPiece grants Golden once; /unlockall gives all",function()
		local Rewards=require(Shared.StatRewards)
		local function rows()
			local ids={}
			for _,stat in ipairs(Stats.Order)do for _,row in ipairs(Rewards.forStat and Rewards.forStat(stat)or {})do ids[row.id]=true end end
			return ids
		end
		if Rewards.forStat then
			assert(Levels.inject({topup=false}))
			local okOff,offIds=pcall(rows)
			assert(Levels.inject({topup=true}))
			local okOn,onIds=pcall(rows)
			Levels.inject(nil)
			assert(okOff and okOn,tostring(offIds))
			assert(offIds.name_rocket and not offIds.name_comet,"off: no top-up row")
			assert(onIds.name_comet and onIds.name_starheart,"on: the 75 and 99 rows")
		end
		local NameState=require(server.NameState)
		local state={names={owned={"biscuit"}}}
		assert(NameState.grantPiece(state,"golden")and table.find(state.names.owned,"golden"))
		assert(not NameState.grantPiece(state,"golden"),"owned already")
		assert(not NameState.grantPiece(state,"comet")and not NameState.grantPiece(state,"nope"),"guest lane only")
		assert(not NameState.grantPiece({names="junk"},"golden"))
		local t=require(server.TestUnlock).targets()
		for _,id in ipairs({"golden","darling","starheart","titan","supernova","cloudleap","comet","genius","wizard"})do
			assert(table.find(t.names,id),"/unlockall: "..id)
		end
	end)

	-- ── The level-99 line ─────────────────────────────────────────────────────────────────────────────────────────────
	test("level 99: the packet, the line in the stat's colour; a bad packet says nothing",function()
		local p=Announce.level99Packet(7,"Sky","pip","speed")
		assert(p.kind=="level99"and p.pet=="pip"and p.stat=="speed")
		assert(Announce.level99Packet(7,"Sky","pip","luck")==nil and Announce.level99Packet(nil,"Sky","pip","speed")==nil)
		assert(Announce.level99Packet(7,"","pip","speed")==nil)
		local text,key,word=Announce.text(p)
		local species=require(Shared.PetCatalog).byId.pip.name
		assert(text=="🌸 Sky's "..species.." reached Speed 99!",text)
		assert(key=="levelTopup.say99"and word=="level99:speed")
		assert(Announce.chatColour(word)=="#"..Stats.ById.speed.color:ToHex())
		assert(Announce.chatColour("epic")==Announce.ChatColours.epic and Announce.chatColour(nil)==nil)
		assert(Announce.words(p)==nil,"never read as a hatch")
		assert(Announce.text({kind="level99",name="Sky",pet="nope",stat="speed"})==nil)
		local hit=Announce.level99Hit(p)
		assert(Announce.eligible(hit.rarity,hit.percent),"the queue takes it")
	end)
	test("level 99: the first look records, a crossing sends once, the next publish never again; off records only",function()
		local Host=require(server.HatchAnnounceHost)
		assert(#Host.level99s(nil,{pip=lv({speed=99})})==0,"no before: nothing")
		local c=Host.level99s({pip=lv({speed=98})},{pip=lv({speed=99,heart=75})})
		assert(#c==1 and c[1].petId=="pip"and c[1].stat=="speed","99 only, not 75")
		-- watchWith on a fake save: Host.levelsOf reads the public levels of the state
		local sent={}
		local on=true
		local deps={on=function()return on end,report=function(player,petId,stat)table.insert(sent,{petId,stat});return true end}
		local board={player={UserId=1,DisplayName="Sky"}}
		local level=98
		local savedLevelsOf=Host.levelsOf
		Host.levelsOf=function()return {pip=lv({speed=level})}end
		local ok,problem=pcall(function()
			assert(Host.watchWith(board,{},deps)==0,"the first look records")
			level=99
			assert(Host.watchWith(board,{},deps)==1 and #sent==1 and sent[1][2]=="speed","the crossing: once")
			assert(Host.watchWith(board,{},deps)==0 and #sent==1,"the next publish: never again")
			local fresh={player=board.player}
			assert(Host.watchWith(fresh,{},deps)==0,"a rejoin at 99: the first look only records")
			level=98;Host.watchWith(fresh,{},deps)
			on=false;level=99
			assert(Host.watchWith(fresh,{},deps)==0 and #sent==1,"off: nothing sent")
			on=true
			assert(Host.watchWith(fresh,{},deps)==0,"turned on later: the old 99 never floods")
		end)
		Host.levelsOf=savedLevelsOf
		assert(ok,problem)
		-- the host's queue: a held rare hatch is never replaced by a 99 (its own key), the 99 goes after it
		local fired={}
		local now=0
		local h=Host.new({clock=function()return now end,on=function()return true end,audience=function()return {"a"}end,
			everyone=function()return {"a","r"}end,fire=function(p,packet)table.insert(fired,{p,packet.kind})end,
			spawn=function()end,wait=function()end,warn=function()end})
		local player={UserId=5,DisplayName="Sky"}
		assert(h:report(player,{rarity="epic",percent=1,item="Pebble Charm",kind="charm"}))
		assert(h:reportLevel99(player,"pip","speed"))
		now=10
		assert(h:flush().kind=="hatch")
		now=20
		local second=h:flush()
		assert(second and second.kind=="level99")
		assert(#fired==3 and fired[2][1]=="a"and fired[3][1]=="r","the 99 line reaches everyone, restricted players too")
	end)

	-- ── Hatch x3 ──────────────────────────────────────────────────────────────────────────────────────────────────────
	test("hatch x3: the pass row; listed only with the switch on and restricted == false; an owner always",function()
		local pass=StoreCatalog.PassByKey.hatch3
		assert(pass and pass.id==2133998554 and pass.price==99 and pass.name=="Hatch x3"and pass.gate=="hatch3")
		assert(pass.blurb=="Hatch three eggs in one go. Same eggs, same odds. Yours forever.")
		assert(StoreCatalog.configured(pass),"created 2026-12-26: it can be prompted")
		assert(not StoreCatalog.listed(pass,false,false,true),"switch off: not listed")
		assert(not StoreCatalog.listed(pass,false,true,false),"restricted (or unknown): not listed")
		assert(StoreCatalog.listed(pass,false,true,true))
		assert(StoreCatalog.listed(pass,true,false,false),"an owner: always")
		assert(StoreCatalog.listed(StoreCatalog.PassByKey.doubleStars,false,false,false),"the other passes as before")
		assert(StoreCatalog.hatch3Usable(true,true)and not StoreCatalog.hatch3Usable(true,false)and not StoreCatalog.hatch3Usable(false,true))
	end)
	test("hatch x3: StoreService's snapshot lists it only when it may, never drops an owner's; the switch never takes x3 away",function()
		local Store=require(server.StoreService)
		local function keys(snapshot)local out={};for _,p in ipairs(snapshot.passes)do out[p.key]=p end;return out end
		local attr=StoreCatalog.Hatch3Attribute
		local before=workspace:GetAttribute(attr)
		local ok,problem=pcall(function()
			StoreCatalog.setHatch3(false);workspace:SetAttribute(attr,false)
			local b={passes={},packsAllowed=true,storeReady=true}
			local k=keys(Store.snapshot(b))
			assert(k.doubleStars and k.supporter and not k.hatch3,"switch off: not listed")
			StoreCatalog.setHatch3(true);workspace:SetAttribute(attr,true)
			assert(StoreCatalog.hatch3On())
			assert(keys(Store.snapshot(b)).hatch3,"switch on, not restricted: listed")
			local r={passes={},packsAllowed=false,storeReady=true}
			assert(not keys(Store.snapshot(r)).hatch3 and not Store.hatch3(r),"restricted: nothing")
			local loading={passes={},packsAllowed=true,storeReady=false}
			assert(not keys(Store.snapshot(loading)).hatch3,"before the policy answered: fails closed")
			StoreCatalog.setHatch3(false);workspace:SetAttribute(attr,false)
			local owner={passes={hatch3=true},packsAllowed=true,storeReady=true}
			local o=keys(Store.snapshot(owner))
			assert(o.hatch3 and o.hatch3.owned==true,"an owner keeps it listed with the switch off")
			assert(Store.hatch3(owner),"and x3 keeps working")
			assert(not Store.hatch3({passes={},packsAllowed=true,storeReady=true}),"not owned: no x3")
		end)
		StoreCatalog.setHatch3(false);workspace:SetAttribute(attr,before)
		assert(ok,problem)
	end)

	return {passed=#cases,cases=cases}
end
