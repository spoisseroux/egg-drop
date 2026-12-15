-- The retention Comeback slice across versions (PLAN-RETENTION cross-cutting: Hatching.Build bumped for days.eggs.outfit):
-- the live build (v1211, ed2c349d) loads a save this build wrote with day 14's Outfit Egg banked (the gate on: a real
-- gated tick to day 14, the outfit14 bit set, eggs.outfit = 1, the new build stamp): Ready; it saves over it and keeps
-- `days` exactly (eggs.outfit and the bit included, a newer build's key too); this build loads it back, still owes
-- nothing twice, and the Outfit Egg's "days" pull spends it. Offline only (scripts/run_dash_server_specs.py).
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
	local function open(tree,db,c)
		local H=tree.require(tree.server.HatchProgress)
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "cbx"..c.serial end,random=function()return .37 end,wait=function()end,
			update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		local h=H.load(1,{},adapter);h.restricted=false
		return h,H
	end
	local function later(db,c,seconds)c.now+=seconds or 200;db.player_1.hatching.lease.expiresAt=0 end
	local Onboard=new.require(new.shared.Onboard)
	local Rack=new.require(new.shared.DailyRack)
	local Daily=new.require(new.shared.DailyContracts)
	-- A save written by this build with the gate on: day 13 yesterday, then the real tick to day 14 (it banks the egg).
	local function comebackSave()
		local db,c={},{now=1795410000+3600,serial=0}
		local h,H=open(new,db,c)
		assert(h.status=="Ready")
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		H.release(h);later(db,c)
		local s=db.player_1.hatching
		s.days={v=1,n=13,day=tostring(tonumber(Daily.dayOf(c.now))-1),paid=3,eggs={toy=0,paint=0,later=2},future="keep"}
		s.nectar=5000
		h,H=open(new,db,c)
		assert(h.status=="Ready","this build loads its own save: "..tostring(h.status))
		local ok,why,info=H.daysTick(h)
		assert(ok and info.n==14 and info.credited[1]=="outfit","the gated tick banks day 14: "..tostring(why))
		H.release(h);later(db,c)
		return db,c
	end

	local ok,problem=pcall(function()
		Onboard.inject({flags={OnboardingV3=true},studio=true,comeback=true})
		Rack.inject({flags={DailyRack=true},studio=true,toydaily=true})
		test("the live build loads a Comeback save (Ready), saves over it and keeps days exactly; this build spends the egg",function()
			local db,c=comebackSave()
			local before=copy(db.player_1.hatching)
			assert(before.days.eggs.outfit==1 and bit32.band(before.days.paid,4)~=0)
			assert(before.build>=new.require(new.server.HatchProgress).Build and before.build>live.require(live.server.HatchProgress).Build,"the new stamp")
			local o,OH=open(live,db,c)
			assert(o.status=="Ready","live loads it: "..tostring(o.status))
			assert(OH.grantPurchase(o,"fund-live",3,false),"live saves over it")
			local after=db.player_1.hatching
			assert(same(after.days,before.days),"live keeps days (eggs.outfit, the bit, unknown keys)")
			OH.release(o);later(db,c)
			local back,BH=open(new,db,c)
			assert(back.status=="Ready","this build loads it back")
			assert(back.state.days.eggs.outfit==1 and back.state.days.eggs.later==2 and back.state.days.future=="keep")
			local rack=BH.public(back).rack
			local view=rack.pets.pip
			local okR,whyR,record=BH.rackEgg(back,"outfit",{requestId="cbx-pull",petId="pip",day=rack.day,price=0,mode=view.mode or rack.mode,
				poolKey=view.poolKey,free=true,bank="days"})
			assert(okR and whyR=="Saved"and record.src=="days",tostring(whyR))
			assert(db.player_1.hatching.days.eggs.outfit==0 and db.player_1.hatching.days.eggs.later==2)
			BH.release(back)
		end)
		test("a malformed outfit count loads Ready on both builds; this build reads it as none and keeps the bit",function()
			local db,c=comebackSave()
			db.player_1.hatching.days.eggs.outfit="junk"
			local o,OH=open(live,db,c)
			assert(o.status=="Ready","live: "..tostring(o.status))
			OH.release(o);later(db,c)
			local back,BH=open(new,db,c)
			assert(back.status=="Ready","this build: "..tostring(back.status))
			local p=BH.public(back).days
			assert(p.eggs.outfit==0 and p.paid.outfit14==true,"read as none, never owed twice")
			BH.release(back)
		end)
	end)
	Onboard.inject(nil)
	pcall(Rack.inject,nil)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
