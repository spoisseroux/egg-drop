-- Batch 2 lane A, the sprout pot across versions (PLAN-2 row "Sprout pot": Hatching.Build bumped for `pot`): the live build
-- (v1211, ed2c349d) loads a save this build wrote with a pot (seeds, a planted night fruit, nights, today's paid, sday and a
-- newer build's key, the new build stamp): Ready; it saves over it (a purchase and one of its own rounds, which know nothing
-- of the pot) and keeps `pot` exactly and the Stars; this build loads it back and the fruit is ripe on time and pays as it
-- would have. A malformed `pot` loads Ready on both builds, reads closed here and is repaired by the next write.
-- Offline only (scripts/run_dash_server_specs.py).
return function(_,offline)
	local new,live=offline.new,offline.live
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
	local START=1795410000+3600
	local function open(tree,db,c,userId)
		local H=tree.require(tree.server.HatchProgress)
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "pcv"..c.serial end,random=function()return .37 end,wait=function()end,
			update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		local h=H.load(userId or 1,{rank=1},adapter);h.restricted=false
		return h,H
	end
	local function later(db,c,seconds)c.now+=seconds or 60;db.player_1.hatching.lease.expiresAt=0 end
	local Daily=new.require(new.shared.DailyContracts)
	local Teach=new.require(new.shared.TeachMarks)
	local function summary()
		return {family="pip",day=tostring(Daily.dayOf(START)),success=true,clean=false,score=900,chain=3,clears=0,drops=24,
			heat="medium",maxTier=4,goalsMet=2,templateId="bank_pair",merges=10,itemsUsed=0}
	end
	-- A save this build wrote: graduated, the starter pal, a night fruit planted now with 4 night fruits picked before.
	local function potSave()
		local db,c={},{now=START,serial=0}
		local h,H=open(new,db,c)
		assert(h.status=="Ready")
		assert(h.status=="Ready")
		assert(H.grantPurchase(h,"fund-new",1,false),"a first write")
		H.release(h);later(db,c)
		db.player_1.hatching.teachMask=Teach.with(0,"done")
		db.player_1.hatching.nectar=100
		db.player_1.hatching.inventoryMask=bit32.bor(db.player_1.hatching.inventoryMask or 0,new.require(new.shared.EggCatalog).mask({"pip"}))
		h=open(new,db,c);assert(h.status=="Ready")
		assert(H.betaPot(h,"seeds",3))
		assert(H.potPlant(h,"plant-1","night",true))
		assert(H.betaPot(h,"golden"))
		db.player_1.hatching.pot.later="keep" -- a newer build's key
		H.release(h);later(db,c,0)
		return db,c
	end

	local ok,problem=pcall(function()
		test("the live build loads a pot save (Ready), saves over it and keeps pot exactly; this build picks it on time",function()
			local db,c=potSave()
			local before=copy(db.player_1.hatching)
			assert(before.build>=new.require(new.server.HatchProgress).Build and before.build>live.require(live.server.HatchProgress).Build,"the new stamp")
			local o,OH=open(live,db,c)
			assert(o.status=="Ready","live loads: "..tostring(o.status))
			assert(OH.grantPurchase(o,"fund-live-pot",3,false),"live saves over it")
			local okRound,why=OH.award(o,1,6,summary(),{})
			assert(okRound,"live plays a round on it: "..tostring(why))
			OH.release(o);later(db,c,0)
			assert(db.player_1.hatching.nectar==before.nectar+3+6,"the Stars stay")
			assert(same(db.player_1.hatching.pot,before.pot),"live keeps pot (seeds, kind, at, nights, day, paid, op, unknown keys)")
			local h,H=open(new,db,c)
			assert(h.status=="Ready","this build loads it back")
			assert(select(2,H.potPick(h,"pick-early","pip",true))=="NotRipe","still on its clock")
			H.release(h);c.now=before.pot.at+8*3600;db.player_1.hatching.lease.expiresAt=0
			h=open(new,db,c);assert(h.status=="Ready")
			local wallet=db.player_1.hatching.nectar
			local okK,_,info=H.potPick(h,"pick-1","pip",true)
			assert(okK and info.golden and info.stars==5 and db.player_1.hatching.nectar==wallet+5,"the golden fruit pays as it would have")
			assert(db.player_1.hatching.pot.later=="keep"and db.player_1.hatching.pot.seeds==2)
			H.release(h)
		end)
		test("a malformed pot loads Ready on both builds; this build reads it closed and repairs it, nothing paid",function()
			local db,c=potSave()
			db.player_1.hatching.pot="junk"
			local o,OH=open(live,db,c)
			assert(o.status=="Ready","live: "..tostring(o.status))
			assert(OH.grantPurchase(o,"fund-live-junk",2,false))
			OH.release(o);later(db,c,0)
			assert(db.player_1.hatching.pot=="junk","live leaves it as it is")
			local back,BH=open(new,db,c)
			assert(back.status=="Ready","this build: "..tostring(back.status))
			assert(select(2,BH.potPlant(back,"p","quick",true))=="NoSeeds","closed: no seeds")
			assert(BH.betaPot(back,"seeds",1),"the next write repairs it")
			local f=db.player_1.hatching.pot
			assert(type(f)=="table"and f.seeds==1 and f.paid==8,"repaired, today's Stars capped")
			BH.release(back)
		end)
	end)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
