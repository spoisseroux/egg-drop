-- Retention slice 14 across versions (PLAN-RETENTION row 14: Hatching.Build bumped for `together`): the live build
-- (v1211, ed2c349d) loads a save this build wrote after three Together rounds today (`together` = {v, day, n = 3} and a
-- newer build's key, the new build stamp): Ready; it saves over it (a purchase and one of its own rounds, which knows
-- nothing of Together) and keeps `together` exactly and the Stars; this build loads it back and pays two more Together
-- Stars today, never more than five. A malformed `together` loads Ready on both builds and reads as capped here (the
-- next eligible round repairs it, no Star). Offline only (scripts/run_dash_server_specs.py).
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
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "tgx"..c.serial end,random=function()return .37 end,wait=function()end,
			update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		local h=H.load(1,{rank=1},adapter);h.restricted=false
		return h,H
	end
	local function later(db,c,seconds)c.now+=seconds or 60;db.player_1.hatching.lease.expiresAt=0 end
	local Daily=new.require(new.shared.DailyContracts)
	local FRIEND={friend=true,seconds=60}
	local function summary()
		return {family="pip",day=tostring(Daily.dayOf(START)),success=true,clean=false,score=900,chain=3,clears=0,drops=24,
			heat="medium",maxTier=4,goalsMet=2,templateId="bank_pair",merges=10,itemsUsed=0}
	end
	-- A save this build wrote: three Together rounds today.
	local function togetherSave()
		local db,c={},{now=START,serial=0}
		local h,H=open(new,db,c)
		assert(h.status=="Ready","this build: "..tostring(h.status))
		for seq=1,3 do assert(H.award(h,seq,6,summary(),{together=FRIEND}),"round "..seq)end
		assert(db.player_1.hatching.together.n==3)
		db.player_1.hatching.together.later="keep" -- a newer build's key
		H.release(h);later(db,c)
		return db,c
	end

	local ok,problem=pcall(function()
		test("the live build loads a together save (Ready), saves over it and keeps together exactly; this build pays two more today",function()
			local db,c=togetherSave()
			local before=copy(db.player_1.hatching)
			assert(before.build>=new.require(new.server.HatchProgress).Build and before.build>live.require(live.server.HatchProgress).Build,"the new stamp")
			local o,OH=open(live,db,c)
			assert(o.status=="Ready","live loads it: "..tostring(o.status))
			assert(OH.grantPurchase(o,"fund-live-together",3,false),"live saves over it")
			local okRound,why=OH.award(o,4,6,summary(),{})
			assert(okRound,"live plays a round on it: "..tostring(why))
			local wallet=db.player_1.hatching.nectar
			assert(wallet==before.nectar+3+6,"the Stars stay: "..tostring(wallet))
			OH.release(o);later(db,c)
			assert(same(db.player_1.hatching.together,before.together),"live keeps together (day, n, unknown keys)")
			local back,BH=open(new,db,c)
			assert(back.status=="Ready","this build loads it back")
			assert(BH.togetherToday(back)==3)
			local paid=0
			for seq=5,8 do
				assert(BH.award(back,seq,6,summary(),{together=FRIEND}))
				paid+=BH.public(back).lastRunReward.together or 0
			end
			assert(paid==2 and db.player_1.hatching.together.n==5 and db.player_1.hatching.together.later=="keep","five a day across builds")
			BH.release(back)
		end)
		test("a malformed together loads Ready on both builds; this build reads it capped and repairs it with no Star",function()
			local db,c=togetherSave()
			db.player_1.hatching.together="junk"
			local o,OH=open(live,db,c)
			assert(o.status=="Ready","live: "..tostring(o.status))
			assert(OH.grantPurchase(o,"fund-live-junk",2,false))
			OH.release(o);later(db,c)
			assert(db.player_1.hatching.together=="junk","live leaves it as it is")
			local back,BH=open(new,db,c)
			assert(back.status=="Ready","this build: "..tostring(back.status))
			assert(BH.togetherToday(back)==5,"capped")
			assert(BH.award(back,4,6,summary(),{together=FRIEND}))
			assert(BH.public(back).lastRunReward.together==nil,"no Star")
			local f=db.player_1.hatching.together
			assert(type(f)=="table"and f.n==5 and f.day==Daily.dayOf(c.now),"repaired to capped today")
			BH.release(back)
		end)
	end)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
