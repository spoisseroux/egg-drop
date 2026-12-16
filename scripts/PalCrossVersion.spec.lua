-- Batch 2 lane A, pet slots part A across versions (PLAN-2 row "Pet slots part A": Hatching.Build bumped for `gone`): the
-- live build (v1211, ed2c349d) loads a save this build wrote with a pal gone (and a newer build's key, the new build
-- stamp): Ready; it saves over it (a purchase and one of its own rounds) and keeps `gone` exactly; this build loads it back
-- and the pal is still gone, and Welcome back brings it. A malformed `gone` loads Ready on both and reads nobody gone here.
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
	local function open(tree,db,c)
		local H=tree.require(tree.server.HatchProgress)
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "gcv"..c.serial end,random=function()return .37 end,wait=function()end,
			update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		local h=H.load(1,{rank=1},adapter);h.restricted=false
		return h,H
	end
	local function later(db,c,seconds)c.now+=seconds or 60;db.player_1.hatching.lease.expiresAt=0 end
	local Daily=new.require(new.shared.DailyContracts)
	local Teach=new.require(new.shared.TeachMarks)
	local Eggs=new.require(new.shared.EggCatalog)
	local function summary()
		return {family="pip",day=tostring(Daily.dayOf(START)),success=true,clean=false,score=900,chain=3,clears=0,drops=24,
			heat="medium",maxTier=4,goalsMet=2,templateId="bank_pair",merges=10,itemsUsed=0}
	end
	local function goneSave()
		local db,c={},{now=START,serial=0}
		local h,H=open(new,db,c)
		assert(h.status=="Ready")
		assert(H.grantPurchase(h,"fund-new",1,false),"a first write")
		H.release(h);later(db,c)
		db.player_1.hatching.teachMask=Teach.with(0,"done")
		db.player_1.hatching.inventoryMask=bit32.bor(db.player_1.hatching.inventoryMask,Eggs.mask({"pip","blip"}))
		h=open(new,db,c);assert(h.status=="Ready")
		-- the switch is read where the write starts: write the field the way palGone does (PalGone.goodbye in a write)
		local G=new.require(new.server.PalGone)
		local s=copy(db.player_1.hatching)
		assert(G.goodbye(s,{pet="blip",equipped="pip",on=true}))
		H.release(h);later(db,c,0)
		db.player_1.hatching.gone=s.gone
		db.player_1.hatching.gone.later="keep"
		db.player_1.hatching.build=H.Build
		return db,c
	end

	local ok,problem=pcall(function()
		test("the live build loads a gone save (Ready), saves over it and keeps gone exactly; this build reads it back",function()
			local db,c=goneSave()
			local before=copy(db.player_1.hatching)
			assert(before.build>live.require(live.server.HatchProgress).Build,"the new stamp")
			local o,OH=open(live,db,c)
			assert(o.status=="Ready","live loads: "..tostring(o.status))
			assert(OH.grantPurchase(o,"fund-live-gone",3,false))
			local okRound,why=OH.award(o,1,6,summary(),{})
			assert(okRound,"live plays a round on it: "..tostring(why))
			OH.release(o);later(db,c,0)
			assert(same(db.player_1.hatching.gone,before.gone),"live keeps gone")
			local h=open(new,db,c)
			assert(h.status=="Ready")
			local G=new.require(new.server.PalGone)
			assert(G.is(h.state,"blip")and h.state.gone.later=="keep")
			assert(G.back(h.state,{pet="blip",on=true})and not G.is(h.state,"blip"))
			new.require(new.server.HatchProgress).release(h)
		end)
		test("a malformed gone loads Ready on both builds and reads nobody gone here",function()
			local db,c=goneSave()
			db.player_1.hatching.gone="junk"
			local o,OH=open(live,db,c)
			assert(o.status=="Ready","live: "..tostring(o.status))
			assert(OH.grantPurchase(o,"fund-live-junk",2,false))
			OH.release(o);later(db,c,0)
			assert(db.player_1.hatching.gone=="junk")
			local h=open(new,db,c)
			assert(h.status=="Ready","this build: "..tostring(h.status))
			local G=new.require(new.server.PalGone)
			assert(next(G.set(h.state))==nil,"nobody gone")
			new.require(new.server.HatchProgress).release(h)
		end)
	end)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
