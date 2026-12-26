-- The Pal Egg across versions (artifacts/pals-2026-12-26/PLAN.md, architect review): live v1211 (ed2c349d) with its real
-- Hatching.load and valid. A save with all six pals from the egg, one the companion, dressed, painted and named, and
-- rack.last.egg "pal": v1211 loads it Ready, plays a round, buys an egg, saves; it refuses a "pal" request with no charge;
-- this build loads it back with nothing lost and the Stars right, and replays the last pal request without a charge.
-- The same through this build with the flag off (the build that ships first). Offline only.
return function(_,offline)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local function same(a,b)
		if type(a)~=type(b)then return false end
		if type(a)~="table"then return a==b end
		for k,v in pairs(a)do if not same(v,b[k])then return false end end
		for k in pairs(b)do if a[k]==nil then return false end end
		return true
	end
	local ALL={"puddle","wick","orbit","bloom_pip","foxfire_wick","eclipse_orbit"}
	local START=1795410000+3600
	local function build(name,on)
		local t=offline.fresh(name)
		if on~=nil then assert(t.require(t.shared.PalEgg).inject({on=on,ready=ALL}))end
		assert(t.require(t.shared.DailyRack).inject({flags={DailyRack=true},studio=true}))
		return t
	end
	local new=build("new",true)
	local function open(t,db,c)
		local H=t.require(t.server.HatchProgress)
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "px"..c.serial end,random=function()return .37 end,wait=function()end,
			update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		local h=H.load(1,{},adapter);h.restricted=false
		return h,H
	end
	-- SessionProfile requires PlayerProgress, whose save loop never yields offline (ProgressKey.spec): loaded with spawn off.
	local function sessionOf(t)
		local spawn=task.spawn
		task.spawn=function()end
		local ok,session=pcall(t.require,t.server.SessionProfile)
		task.spawn=spawn
		assert(ok,tostring(session));return session
	end
	local function later(db,c)c.now+=60;db.player_1.hatching.lease.expiresAt=0 end
	local function summary()
		return {family="pip",day=tostring(new.require(new.shared.DailyContracts).dayOf(START)),success=true,clean=false,score=900,chain=3,clears=0,drops=24,
			heat="medium",maxTier=4,goalsMet=2,templateId="bank_pair",merges=10,itemsUsed=0}
	end
	local function outfit(h,H,id)
		local rack=H.public(h).rack
		return H.rackEgg(h,"outfit",{requestId=id,petId="pip",day=rack.day,price=rack.price,mode=rack.mode,poolKey=rack.pets.pip.poolKey})
	end
	-- All six from the egg, the Dragon the companion, dressed, painted and named.
	local function palSave()
		local db,c={},{now=START,serial=0}
		local h,H=open(new,db,c)
		assert(H.grantStarter(h,false,false)and H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		H.release(h);later(db,c)
		local s=db.player_1.hatching
		s.nectar=1000;s.inventoryMask=bit32.bor(s.inventoryMask,128);s.teachMask=new.require(new.shared.TeachMarks).with(0,"done")
		local colour=new.require(new.shared.ColourCatalog).Rows[1].id
		s.rack={v=1,paint={owned={[colour]=true}}}
		h,H=open(new,db,c);assert(h.status=="Ready")
		local last
		for i=1,6 do
			local rack=H.public(h).rack
			last={requestId="pal-"..i,petId="pip",day=rack.day,price=rack.pal.price,mode=rack.mode,poolKey=rack.pal.poolKey}
			local ok,why=H.rackEgg(h,"pal",last);assert(ok and why=="Saved",tostring(why))
		end
		assert(h.state.nectar==400 and h.state.inventoryMask==255 and h.state.rack.last.egg=="pal")
		H.release(h);later(db,c)
		db.player_1.hatching.petWearables={eclipse_orbit={owned={"beanie","tee"},equipped={}}}
		h,H=open(new,db,c);assert(h.status=="Ready")
		assert(H.equipWearable(h,"cv-hat","eclipse_orbit","Hat","beanie"))
		assert(H.setPetName(h,"eclipse_orbit",{h.state.names.owned[1]}))
		assert(H.paintWear(h,"cv-paint","eclipse_orbit","main",colour))
		last.item=h.state.rack.last.item
		H.release(h);later(db,c)
		db.player_1.companionId="eclipse_orbit"
		return db,c,last
	end
	local function kept(state,before,label)
		assert(state.inventoryMask==255,label.." keeps every pal")
		for _,key in ipairs({"names","petStats"})do assert(same(state[key],before[key]),label.." keeps "..key)end
		assert(same(state.petWearables.eclipse_orbit,before.petWearables.eclipse_orbit),label.." keeps the outfit")
		assert(same(state.rack.paint,before.rack.paint),label.." keeps the paint")
	end

	local ok,problem=pcall(function()
	for _,old in ipairs({{"live v1211",build("live")},{"this build with the flag off",build("new",false)}})do
		local label,t=old[1],old[2]
		test(label.." loads a save with all six pals, plays a round, buys an egg and saves; this build loads it back whole",function()
			local db,c,last=palSave()
			local before=copy(db.player_1.hatching)
			local o,OH=open(t,db,c)
			assert(o.status=="Ready",label.." loads it: "..tostring(o.status))
			assert(o.state.nectar==400 and o.companionId=="eclipse_orbit")
			assert(sessionOf(t).usable(o.state.inventoryMask,o.companionId),label.." keeps the companion")
			kept(o.state,before,label)
			assert(same(o.state.rack.last,before.rack.last)and same(o.state.rack.ops,before.rack.ops))
			local public=OH.public(o);assert(public.rack and public.rack.pal==nil)
			local okP,whyP=OH.rackEgg(o,"pal",{requestId="old-pal",petId="pip",day=public.rack.day,price=220,mode="random",poolKey=last.poolKey})
			assert(not okP and(whyP=="InvalidRack"or whyP=="NotReady")and o.state.nectar==400,"no pal egg here: "..tostring(whyP))
			local okR,whyR=OH.award(o,1,6,summary(),{});assert(okR,label.." plays a round: "..tostring(whyR))
			local won=o.state.nectar;assert(won>400)
			local okE,whyE=outfit(o,OH,"old-outfit");assert(okE and whyE=="Saved",label.." buys an egg: "..tostring(whyE))
			assert(o.state.nectar==won-25)
			OH.release(o);later(db,c)
			assert(db.player_1.companionId=="eclipse_orbit")
			local back,BH=open(new,db,c)
			assert(back.status=="Ready"and back.companionId=="eclipse_orbit"and back.state.nectar==won-25)
			kept(back.state,{names=back.state.names,petStats=back.state.petStats,petWearables=before.petWearables,rack=before.rack},"the round trip")
			assert(same(back.state.names.pets,before.names.pets)and #back.state.petWearables.pip.owned==1)
			assert(table.find(back.state.rack.ops,"pal-6")and back.state.rack.last.egg=="outfit")
			local pal=BH.public(back).rack.pal;assert(pal.all and pal.rest)
			local okA,whyA=BH.rackEgg(back,"pal",last)
			assert(okA and whyA=="AlreadySaved"and back.state.nectar==won-25,"a replay after the round trip charges nothing")
		end)
		test(label.." replays rack.last \"pal\" as saved and pets a pal; a save with only the free pal keeps its next price",function()
			local db,c={},{now=START,serial=0}
			local h,H=open(new,db,c)
			assert(H.grantStarter(h,false,false)and H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
			local rack=H.public(h).rack
			assert(H.rackEgg(h,"pal",{requestId="one",petId="pip",day=rack.day,price=0,mode=rack.mode,poolKey=rack.pal.poolKey}))
			local item,stars=h.state.rack.last.item,h.state.nectar
			H.release(h);later(db,c)
			local o,OH=open(t,db,c);assert(o.status=="Ready")
			local last=OH.public(o).rack.last
			assert(last.egg=="pal"and last.item==item and last.rarity==new.require(new.shared.PalEgg).tier(item))
			local okP,whyP=OH.awardPet(o,OH.petCandidate(o,"lease-1",item));assert(okP,label.." pets it: "..tostring(whyP))
			stars=o.state.nectar
			OH.release(o);later(db,c)
			local back,BH=open(new,db,c)
			local pal=BH.public(back).rack.pal
			assert(back.state.nectar==stars and pal.price==40 and pal.owned==1 and #pal.items==5)
		end)
	end
	end)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
