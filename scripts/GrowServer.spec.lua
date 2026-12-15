-- Slice G2 Growing up (artifacts/handoff-2026-12/PLAN-G2-M1-R1.md G2, its architect table; FABLE-BRIEFS 1.1-1.3), the server:
--   GrowStages    the stage table, stage of a day, the next stage's day, the drawn scale clamped at PetScale's top
--   GrowState     stage math (row 2: max with `seen`, pet day at least 1); a missing entry reads from = 1 (row 3); no
--                 field reads every pet from 1 / seen 1; junk fields and entries fail closed (a bad from 1, a bad seen the
--                 current stage); unknown keys kept; adopt (no days record: nothing, row 4), see, betaSet, parse, public
--   Hatching      the adopt hook inside the writes while on (the starter's tick, a Bunny adopted mid-session on its own
--                 Day 1), off writes nothing and publishes no key, growSeen (idempotent, Off), betaGrow (live refused)
--   Token         PetAppearance.public carries `grow` only while on
--   Alive         `grow` and `moments` missing resolve on in the beta place and Studio, off on live; a key still decides
--   DaysHost      a tick republishes the appearance token
-- Offline: DASH_SPECS="GrowServer" python scripts/run_dash_server_specs.py
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Onboard=require(Shared.Onboard)
	local Alive=require(Shared.Alive)
	local Places=require(Shared.Places)
	local Eggs=require(Shared.EggCatalog)
	local Earned=require(Shared.EarnedPets)
	local Stages=require(Shared.GrowStages)
	local H=require(server.HatchProgress)
	local Grow=require(server.GrowState)
	local Appearance=require(server.PetAppearance)
	local Host=require(server.DaysHost)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local ON={flags={OnboardingV3=true},studio=true}
	local function env(extra)local e=copy(ON);for k,v in pairs(extra or {})do e[k]=v end;return e end
	local function growOn(on)workspace:SetAttribute(Alive.attribute("grow"),on==true)end
	local START=1795410000+3600
	local fixtures=0
	local function adapterFor(db,c)
		return {now=function()return c.now end,guid=function()c.serial+=1;return c.prefix..c.serial end,
			random=function()return .5 end,wait=function()end,
			update=function(key,transform)
				c.writes+=1
				local value=transform(copy(db[key]))
				if value then db[key]=copy(value)end
				return copy(value)
			end}
	end
	local function later(h,db,c,days,changes)
		H.release(h);c.now+=200+(days or 0)*86400
		local saved=db.player_1.hatching
		saved.lease.expiresAt=0
		for k,v in pairs(changes or {})do saved[k]=copy(v)end
		local again=H.load(1,{},adapterFor(db,c));assert(again.status=="Ready","rejoin "..tostring(again.status))
		again.restricted=false
		return again
	end
	local function fresh(changes)
		fixtures+=1
		local db,c={},{now=START,serial=0,writes=0,prefix="g2_"..fixtures.."_"}
		local h=H.load(1,{},adapterFor(db,c));assert(h.status=="Ready","fixture "..tostring(h.status))
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		local base={nectar=5000}
		for k,v in pairs(changes or {})do base[k]=v end
		return later(h,db,c,0,base),db,c
	end
	local function saved(db)return db.player_1.hatching end
	local PIP=Eggs.mask({"pip"})
	local BOTH=bit32.bor(PIP,Eggs.bit("blip"))
	local earnedWas=Earned.enabled
	local attrWas=workspace:GetAttribute(Alive.attribute("grow"))

	local ok,problem=pcall(function()
		-- ── GrowStages ────────────────────────────────────────────────────────────────────────────────────────────────
		test("stages: Fable's table (1 to 2, 3 to 6, 7 to 13, 14 to 29, 30 up) and the next stage's first day",function()
			local want={[1]=1,[2]=1,[3]=2,[6]=2,[7]=3,[13]=3,[14]=4,[29]=4,[30]=5,[400]=5}
			for day,stage in pairs(want)do assert(Stages.of(day)==stage,"day "..day)end
			assert(Stages.of(0)==1 and Stages.of(-5)==1 and Stages.of("x")==1 and Stages.of(0/0)==1,"junk and below 1 read as Day 1")
			assert(Stages.nextDay(1)==3 and Stages.nextDay(4)==30 and Stages.nextDay(5)==nil)
			assert(Stages.size(1)==.90 and Stages.size(3)==1.08 and Stages.size(5)==1.15 and Stages.size(nil)==1)
		end)
		test("stages: the drawn scale is the knob times the size, clamped at .72 x 1.6; no stage is the knob exactly",function()
			assert(Stages.world(.72*1.39,nil)==.72*1.39,"off: today's scale")
			assert(math.abs(Stages.world(.72*1.39,1)-.72*1.39*.9)<1e-9)
			assert(math.abs(Stages.world(.72*1.39,5)-.72*1.39*1.15)<1e-9,"1.598 is inside the clamp")
			assert(math.abs(Stages.world(.72*1.6,4)-.72*1.6)<1e-9,"the clamp")
			assert(Stages.world(.72*1.39,9)==.72*1.39 and Stages.world(.72,2.5)==.72,"a junk stage is no stage")
		end)

		-- ── GrowState: pure ───────────────────────────────────────────────────────────────────────────────────────────
		local function save(n,mask,grow)
			return {inventoryMask=mask or PIP,stamps=0,days=if n then {v=1,n=n,day="100",paid=0,eggs={toy=0,paint=0}}else nil,grow=grow}
		end
		test("stage math (row 2): shown = max(day stage, seen); pet day at least 1; pending only when the day stage is above seen",function()
			local s=save(10,PIP,{v=1,pets={pip={from=1,seen=1}}})
			local p=Grow.pet(s,"pip")
			assert(p.day==10 and p.dayStage==3 and p.stage==3 and p.seen==1 and p.pending)
			s=save(10,PIP,{v=1,pets={pip={from=1,seen=4}}})
			p=Grow.pet(s,"pip")
			assert(p.stage==4 and p.dayStage==3 and not p.pending,"seen above the day (n rebuilt lower): never shrinks")
			s=save(2,PIP,{v=1,pets={pip={from=9,seen=1}}})
			p=Grow.pet(s,"pip")
			assert(p.day==1 and p.stage==1,"from after n: Day 1, never below")
			assert(Grow.dayOf(5,3)==3 and Grow.dayOf(5,-20)==26 and Grow.dayOf(0,1)==1 and Grow.dayOf(5,"x")==5)
		end)
		test("a missing entry reads from = 1 (row 3); no field reads every owned pet from 1, seen 1; no days record: nothing (row 4)",function()
			local p=Grow.pet(save(8,PIP,nil),"pip")
			assert(p.day==8 and p.stage==3 and p.seen==1 and p.pending,"no field: the save's day, one moment owed")
			p=Grow.pet(save(8,PIP,{v=1,pets={}}),"pip")
			assert(p.day==8 and p.stage==3 and p.seen==1,"review 1: present field, owned with no entry: from 1 too")
			assert(Grow.pet(save(nil,PIP,nil),"pip")==nil and Grow.public(save(nil,PIP,nil))==nil,"no days record")
			assert(Grow.pet(save(8,PIP,nil),"blip")==nil,"not owned")
			assert(Grow.token(save(8,PIP,nil),"pip")==3)
		end)
		test("tolerance: junk fails closed (a bad from reads 1, a bad seen the current stage), unknown keys kept on write",function()
			local p=Grow.pet(save(20,PIP,{v=1,pets={pip={from="x",seen=2}}}),"pip")
			assert(p.day==20 and p.stage==4 and p.seen==2,"bad from: 1 (older, never younger)")
			p=Grow.pet(save(20,PIP,{v=1,pets={pip={from=11,seen=9}}}),"pip")
			assert(p.day==10 and p.seen==3 and not p.pending,"bad seen: the current stage, no moment")
			p=Grow.pet(save(20,PIP,{v=1,pets={pip="junk"}}),"pip")
			assert(p.day==20 and p.seen==4 and not p.pending,"a junk entry: from 1, no moment")
			for _,junk in ipairs({"junk",5,{v=1,pets="x"}})do
				p=Grow.pet(save(20,PIP,junk),"pip")
				assert(p.day==20 and p.stage==4 and not p.pending,"a junk field: from 1, no moment")
			end
			local s=save(20,PIP,{v=7,later="keep",pets={pip={from=11,seen=9,extra=true},bloom_pip={from=1,seen=2,x=1}}})
			assert(Grow.adopt(s),"the bad seen is written repaired")
			assert(s.grow.v==7 and s.grow.later=="keep"and s.grow.pets.pip.extra==true and s.grow.pets.pip.seen==3)
			assert(s.grow.pets.bloom_pip.x==1,"a pet this build does not draw keeps its entry")
			s=save(20,PIP,{v=1,pets="x",keep="me"})
			assert(Grow.adopt(s)and s.grow.keep=="me"and s.grow.pets.pip.from==1 and s.grow.pets.pip.seen==4,"rebuilt, no moment")
			assert(Grow.read({grow={v=1,pets={[5]={from=1},nope={from=1}}}}).present,"odd keys ignored, not fatal")
		end)
		test("adopt: no days record writes nothing; the first write records every owned pet from 1, seen 1; then new pets from n",function()
			local s=save(nil,PIP,nil)
			assert(Grow.adopt(s)==false and s.grow==nil)
			s=save(12,BOTH,nil)
			assert(Grow.adopt(s))
			assert(s.grow.v==1 and s.grow.pets.pip.from==1 and s.grow.pets.pip.seen==1 and s.grow.pets.blip.from==1)
			assert(Grow.adopt(s)==false,"nothing new: no change")
			s=save(12,PIP,{v=1,pets={pip={from=1,seen=3}}})
			s.inventoryMask=BOTH
			assert(Grow.pet(s,"blip").day==12,"review 1: before the write, a missing entry reads from 1")
			assert(Grow.adopt(s,PIP)and s.grow.pets.blip.from==12 and s.grow.pets.blip.seen==1,"granted by this write: from n")
			assert(Grow.pet(s,"blip").day==1 and Grow.pet(s,"pip").day==12)
		end)
		test("review 1: only a pet this write granted starts from n; any other missing entry is written from 1, both sides",function()
			local s=save(12,BOTH,{v=1,pets={pip={from=1,seen=3}}})
			assert(Grow.adopt(s,BOTH)and s.grow.pets.blip.from==1 and s.grow.pets.blip.seen==1,"owned before this write")
			assert(Grow.pet(s,"blip").day==12)
			s=save(12,BOTH,{v=1,pets={pip={from=1,seen=3}}})
			assert(Grow.adopt(s)and s.grow.pets.blip.from==1,"no beforeMask (see, betaSet): from 1")
			s=save(6,BOTH,nil)
			assert(Grow.adopt(s,PIP)and s.grow.pets.pip.from==1 and s.grow.pets.blip.from==6,"no field: the granted pet from n")
			s=save(6,BOTH,"junk")
			assert(Grow.adopt(s,PIP)and s.grow.pets.pip.seen==2 and s.grow.pets.blip.from==6 and s.grow.pets.blip.seen==1)
		end)
		test("see: only up, clamped to the day's stage, AlreadySeen writes nothing; NotOwned, NoDays, InvalidStage",function()
			local s=save(15,PIP,{v=1,pets={pip={from=1,seen=1}}})
			assert(Grow.see(s,{pet="pip",stage=5}))
			assert(s.grow.pets.pip.seen==4,"clamped to stage 4 (Day 15)")
			assert(select(2,Grow.see(s,{pet="pip",stage=4}))=="AlreadySeen")
			assert(select(2,Grow.see(s,{pet="blip",stage=3}))=="NotOwned")
			assert(select(2,Grow.see(save(nil),{pet="pip",stage=3}))=="NoDays")
			assert(select(2,Grow.see(s,{pet="pip",stage=1}))=="InvalidStage"and select(2,Grow.see(s,{pet="pip",stage=2.5}))=="InvalidStage")
			s=save(8,PIP,nil)
			assert(Grow.see(s,{pet="pip",stage=3})and s.grow.pets.pip.seen==3 and s.grow.pets.pip.from==1,"no field: recorded, then seen")
		end)
		test("betaSet and parse: /grow n sets the pet's day with the stage before as seen; /grow clear drops the field",function()
			local s=save(5,PIP,nil)
			assert(Grow.betaSet(s,"pip",7))
			local p=Grow.pet(s,"pip")
			assert(p.day==7 and p.stage==3 and p.seen==2 and p.pending,"Day 7 replays Scamp's moment")
			assert(Grow.betaSet(s,"pip",40)and Grow.pet(s,"pip").day==40 and s.grow.pets.pip.from==-34)
			assert(Grow.betaSet(s,"pip",1)and not Grow.pet(s,"pip").pending)
			assert(Grow.betaSet(s,"pip",0)and s.grow==nil)
			assert(select(2,Grow.betaSet(s,"blip",3))=="NotOwned"and select(2,Grow.betaSet(save(nil),"pip",3))=="NoDays")
			assert(Grow.parse("/grow 7")==7 and Grow.parse("/GROW clear")==0 and Grow.parse("  /grow 30 ")==30)
			assert(Grow.parse("/grow 0")==nil and Grow.parse("/grow 1000")==nil and Grow.parse("/grow x")==nil and Grow.parse("/growday 3")==nil)
		end)
		test("public: every owned pet's day, stage, seen and the next stage's day (never a timer); nil with no days",function()
			local pub=Grow.public(save(9,BOTH,{v=1,pets={pip={from=1,seen=3},blip={from=9,seen=1}}}))
			assert(pub.pets.pip.day==9 and pub.pets.pip.stage==3 and pub.pets.pip.next==14)
			assert(pub.pets.blip.day==1 and pub.pets.blip.stage==1 and pub.pets.blip.next==3)
			pub=Grow.public(save(31,PIP,{v=1,pets={pip={from=1,seen=5}}}))
			assert(pub.pets.pip.stage==5 and pub.pets.pip.next==nil)
		end)

		-- ── Alive: the default ───────────────────────────────────────────────────────────────────────────────────────
		test("alive: grow and moments are off when missing on live, on in the beta place and Studio; a key or override decides",function()
			local Flags=require(Shared.FeatureFlags)
			assert(Flags.AliveGrow==true and Flags.AliveMoments==true)
			for _,f in ipairs({"grow","moments"})do
				assert(table.find(Alive.Features,f),f)
				assert(Alive.Defaults[f]==false and Alive.BetaDefaults[f]==true,f)
				local flags={AliveGrow=true,AliveMoments=true}
				local function at(place,studio,config,override)
					return Alive.resolve(f,config,override,Alive.ceiling(f,flags,place,studio),Alive.beta(place,studio))
				end
				assert(at(Places.Live,false)==false,f.." off on live")
				assert(at(Places.Beta,false)==true,f.." on in the beta place")
				assert(at(0,true)==true,f.." on in Studio")
				assert(at(Places.Live,false,true)==true and at(Places.Beta,false,false)==false,f.." a config key decides")
				assert(at(Places.Live,false,nil,true)==true and at(0,true,nil,false)==false,f.." an override decides")
				assert(Alive.resolve(f,nil,nil,false,true)==false,f.." no ceiling")
			end
		end)

		-- ── Hatching ──────────────────────────────────────────────────────────────────────────────────────────────────
		test("switch off: the day tick, the snapshot and the token are today's exactly (no grow field, no key)",function()
			growOn(false);Onboard.inject(env())
			local h,db=fresh()
			assert(H.daysTick(h))
			assert(saved(db).grow==nil and H.public(h).grow==nil)
			local token=Appearance.public({},nil,nil,nil,nil,nil,"pip",nil,h.state)
			assert(token.pip.grow==nil)
			growOn(true);Onboard.inject(env({days=false}))
			h=later(h,db,{now=START+86400*2,serial=100,writes=0,prefix="g2off"},0)
			assert(H.grantPurchase(h,"g2-off-days",1,false))
			assert(saved(db).grow==nil and H.public(h).grow==nil,"row 4: days off, grow acts on nothing")
		end)
		test("on: the starter's first day tick records it from Day 1 (a Newborn); a Bunny adopted later starts on its own Day 1",function()
			growOn(true);Onboard.inject(env())
			Earned.enabled=function(petId)return petId=="blip"end
			local h,db,c=fresh()
			assert(H.daysTick(h))
			assert(saved(db).grow.pets.pip.from==1 and saved(db).grow.pets.pip.seen==1)
			assert(H.public(h).grow.pets.pip.stage==1)
			for _=1,4 do h=later(h,db,c,1);assert(H.daysTick(h))end
			assert(H.public(h).grow.pets.pip.day==5 and H.public(h).grow.pets.pip.stage==2)
			local price=Earned.Rules.blip.stars
			local okA,whyA=H.adoptPet(h,"g2-adopt","blip",price)
			assert(okA,tostring(whyA))
			assert(saved(db).grow.pets.blip.from==5 and saved(db).grow.pets.blip.seen==1,"adopted in the same write")
			assert(H.public(h).grow.pets.blip.day==1 and H.public(h).grow.pets.pip.day==5)
			local token=Appearance.public({},nil,nil,nil,nil,nil,"pip",nil,h.state)
			assert(token.pip.grow==2 and token.blip.grow==1)
		end)
		test("a veteran save: the first write records every pet from Day 1 and owes one moment straight to its stage",function()
			growOn(true);Onboard.inject(env())
			local h,db=fresh({stamps=16})
			assert(H.daysTick(h))
			local p=H.public(h).grow.pets.pip
			assert(p.day==16 and p.stage==4 and p.seen==1,"Big little, one moment owed")
			assert(H.growSeen(h,"pip",4))
			assert(saved(db).grow.pets.pip.seen==4)
			local revision=h.state.revision
			local okA,whyA=H.growSeen(h,"pip",4)
			assert(not okA and whyA=="AlreadySeen"and h.state.revision==revision,"idempotent: no second write")
			assert(select(2,H.growSeen(h,"pip",1))=="InvalidGrow"and select(2,H.growSeen(h,{},3))=="InvalidGrow")
		end)
		test("growSeen is refused Off inside the write when the switch is off; betaGrow is refused on live and while off",function()
			growOn(true);Onboard.inject(env())
			local h=fresh({stamps=8})
			assert(H.daysTick(h))
			growOn(false)
			assert(select(2,H.growSeen(h,"pip",3))=="Off")
			assert(select(2,H.betaGrow(h,"pip",7,{place=Places.Beta,studio=false}))=="Off")
			growOn(true)
			assert(select(2,H.betaGrow(h,"pip",7,{place=Places.Live,studio=true}))=="BetaOnly")
			assert(H.betaGrow(h,"pip",14,{place=Places.Beta,studio=false}))
			local p=H.public(h).grow.pets.pip
			assert(p.day==14 and p.stage==4 and p.seen==3)
			assert(H.betaGrow(h,"pip",0,{place=0,studio=true}))
			assert(h.state.grow.pets.pip.from==1 and h.state.grow.pets.pip.seen==1,"clear: recorded again from the save's Day 1")
		end)
		test("the grow field is never part of valid: a junk grow loads Ready and is repaired by the next write, unknown keys kept",function()
			growOn(true);Onboard.inject(env())
			local h,db,c=fresh({stamps=3})
			assert(H.daysTick(h))
			h=later(h,db,c,0,{grow={v=1,later=1,pets={pip={from="?",seen=0,mine=true}}}})
			assert(h.status=="Ready")
			assert(H.grantPurchase(h,"g2-junk",1,false))
			local g=saved(db).grow
			assert(g.later==1 and g.pets.pip.mine==true and g.pets.pip.from==1 and g.pets.pip.seen==2,"repaired, no moment")
			h=later(h,db,c,0,{grow="junk"})
			assert(h.status=="Ready")
		end)

		-- ── DaysHost ──────────────────────────────────────────────────────────────────────────────────────────────────
		test("daysHost: a tick republishes the appearance token (row 8)",function()
			growOn(true);Onboard.inject(env())
			local h=fresh()
			local board={player={},nursery=h,profileReady=true,mode="Room"}
			local boards={[board.player]=board}
			local beat={Connect=function(_,fn)return {Disconnect=function()end,fn=fn}end}
			local published=0
			local host=Host.mount({boards=boards,nursery=H,canProgress=function()return true end,publishNursery=function()end,
				publishState=function()end,publishAppearance=function()published+=1 end,heartbeat=beat,on=function()return true end,
				clock=function()return 100 end})
			host:check(board,100)
			assert(published==1,"published "..published)
			host:destroy()
		end)
		test("daysHost (review 4): with grow off a tick never republishes the appearance (live byte-identical)",function()
			growOn(true);Onboard.inject(env())
			local h=fresh()
			growOn(false)
			local board={player={},nursery=h,profileReady=true,mode="Room"}
			local beat={Connect=function(_,fn)return {Disconnect=function()end,fn=fn}end}
			local published=0
			local host=Host.mount({boards={[board.player]=board},nursery=H,canProgress=function()return true end,publishNursery=function()end,
				publishState=function()end,publishAppearance=function()published+=1 end,heartbeat=beat,on=function()return true end,
				clock=function()return 100 end})
			host:check(board,100)
			assert(published==0 and h.state.days~=nil,"ticked, no republish")
			host:destroy()
		end)
	end)
	Earned.enabled=earnedWas
	Onboard.inject(nil)
	workspace:SetAttribute(Alive.attribute("grow"),attrWas)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
