-- Retention slice 11 v1 across versions (PLAN-RETENTION row "11 v1 Treats": Hatching.Build bumped for `treats`): the live
-- build (v1211, ed2c349d) loads saves this build wrote after treats today (the sender's `treats` = {v, day, sent = 2 ids},
-- the receiver's {v, day, got, paid} and a newer build's key, the new build stamp): Ready; it saves over them (a purchase
-- and one of its own rounds, which know nothing of treats) and keeps `treats` exactly and the Stars; this build loads
-- them back and counts on from where they were (one more send today, then Limit; the same sender pays once). A malformed
-- `treats` loads Ready on both builds and reads closed here (repaired by the next write, nothing paid).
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
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "trx"..c.serial end,random=function()return .37 end,wait=function()end,
			update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		local h=H.load(userId or 1,{rank=1},adapter);h.restricted=false
		return h,H
	end
	local function later(db,c,userId,seconds)c.now+=seconds or 60;db["player_"..(userId or 1)].hatching.lease.expiresAt=0 end
	local Daily=new.require(new.shared.DailyContracts)
	local Pets=new.require(new.shared.PetCatalog)
	local PET=Pets[1].id
	local function summary()
		return {family="pip",day=tostring(Daily.dayOf(START)),success=true,clean=false,score=900,chain=3,clears=0,drops=24,
			heat="medium",maxTier=4,goalsMet=2,templateId="bank_pair",merges=10,itemsUsed=0}
	end
	-- Saves this build wrote: player 1 sent treats to 2 and 3 today; player 2 got them from 1 and 3 (2 paid).
	local function treatSaves()
		local db,c={},{now=START,serial=0}
		local day=Daily.dayOf(START)
		local a,H=open(new,db,c,1)
		local b=open(new,db,c,2)
		assert(a.status=="Ready"and b.status=="Ready")
		assert(H.treatSend(a,2,day,true)and H.treatSend(a,3,day,true),"two sends")
		assert(H.treatGet(b,1,day,PET,true)and H.treatGet(b,3,day,PET,true),"two credits")
		db.player_1.hatching.treats.later="keep" -- a newer build's key
		db.player_2.hatching.treats.later="keep"
		H.release(a);H.release(b);later(db,c,1);later(db,c,2,0)
		return db,c,day
	end

	local ok,problem=pcall(function()
		test("the live build loads treats saves (Ready), saves over them and keeps treats exactly; this build counts on",function()
			local db,c,day=treatSaves()
			local before1,before2=copy(db.player_1.hatching),copy(db.player_2.hatching)
			assert(before1.build>=new.require(new.server.HatchProgress).Build and before1.build>live.require(live.server.HatchProgress).Build,"the new stamp")
			for _,id in ipairs({1,2})do
				local o,OH=open(live,db,c,id)
				assert(o.status=="Ready","live loads player "..id..": "..tostring(o.status))
				assert(OH.grantPurchase(o,"fund-live-treat-"..id,3,false),"live saves over it")
				local okRound,why=OH.award(o,1,6,summary(),{})
				assert(okRound,"live plays a round on it: "..tostring(why))
				OH.release(o);later(db,c,id,0)
			end
			assert(db.player_2.hatching.nectar==before2.nectar+3+6,"the Stars stay")
			assert(same(db.player_1.hatching.treats,before1.treats)and same(db.player_2.hatching.treats,before2.treats),"live keeps treats (day, ids, paid, unknown keys)")
			local a,H=open(new,db,c,1)
			local b=open(new,db,c,2)
			assert(a.status=="Ready"and b.status=="Ready","this build loads them back")
			local T=new.require(new.server.TreatState)
			assert(T.left(H.treatsToday(a))==1 and H.treatsToday(b).paid==2)
			assert(select(2,H.treatSend(a,2,day,true))=="FriendLimit")
			assert(H.treatSend(a,4,day,true))
			assert(select(2,H.treatSend(a,5,day,true))=="Limit","three a day across builds")
			assert(select(2,H.treatGet(b,1,day,PET,true))=="AlreadyTreated","the same sender pays once across builds")
			assert(db.player_1.hatching.treats.later=="keep"and db.player_2.hatching.treats.later=="keep")
			H.release(a);H.release(b)
		end)
		test("a malformed treats loads Ready on both builds; this build reads it closed and repairs it, nothing paid",function()
			local db,c,day=treatSaves()
			db.player_2.hatching.treats="junk"
			local o,OH=open(live,db,c,2)
			assert(o.status=="Ready","live: "..tostring(o.status))
			assert(OH.grantPurchase(o,"fund-live-junk",2,false))
			OH.release(o);later(db,c,2,0)
			assert(db.player_2.hatching.treats=="junk","live leaves it as it is")
			local back,BH=open(new,db,c,2)
			assert(back.status=="Ready","this build: "..tostring(back.status))
			assert(BH.treatsToday(back).closed,"closed")
			local wallet=db.player_2.hatching.nectar
			local okG,_,info=BH.treatGet(back,7,day,PET,true)
			assert(okG and info.paid==false and db.player_2.hatching.nectar==wallet,"no pay")
			local f=db.player_2.hatching.treats
			assert(type(f)=="table"and f.full==true and f.day==day and f.got[1]==7,"repaired to closed today")
			BH.release(back)
		end)
	end)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
