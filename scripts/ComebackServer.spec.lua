-- The retention Comeback slice (artifacts/handoff-2026-12/PLAN-RETENTION.md Comeback row; Fable's brief
-- FABLE-BRIEFS-RETENTION 1), the server half:
--   Switch     Onboard `comeback`: appended last, its attribute and key; an explicit `=false` default (live with no key is
--              off), on in the beta place and Studio through Onboard.BetaDefaults; explicit values and overrides win;
--              no other feature reads BetaDefaults
--   DaysState  day 14's Outfit Egg: credited only with the gate (tick's c.outfit); off, the bit stays clear and no outfit
--              key is written; a save past day 14 with the bit clear gets ONE egg at the next gated tick (owed, by
--              design); a veteran's first record closes it unpaid; a full bank leaves it owed; the promise (public
--              next / eggs.outfit / paid.outfit14) only with the gate, a banked egg always shown
--   Hatching   the gate is Onboard `comeback` AND DailyRack `rack`, frozen in the tick's candidate; public.days
--              promises day 14 only while both are on; the Outfit Egg's "days" free pull spends the bank, no Stars
-- Offline: DASH_SPECS="ComebackServer" python scripts/run_dash_server_specs.py
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Onboard=require(Shared.Onboard)
	local Places=require(Shared.Places)
	local Daily=require(Shared.DailyContracts)
	local Rack=require(Shared.DailyRack)
	local H=require(server.HatchProgress)
	local Days=require(server.DaysState)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local ON={flags={OnboardingV3=true},studio=true}
	local function env(extra)local e=copy(ON);for k,v in pairs(extra or {})do e[k]=v end;return e end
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
		local db,c={},{now=START,serial=0,writes=0,prefix="cb_"..fixtures.."_"}
		local h=H.load(1,{},adapterFor(db,c));assert(h.status=="Ready","fixture "..tostring(h.status))
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		local base={nectar=5000}
		for k,v in pairs(changes or {})do base[k]=v end
		return later(h,db,c,0,base),db,c
	end
	local function today(c)return Daily.dayOf(c.now)end
	local function yesterday(c)return tostring(tonumber(today(c))-1)end
	local function saved(db)return db.player_1.hatching end
	local OUTFIT=Days.Bits.outfit14
	local function rackOn(extra)local e={flags={DailyRack=true},studio=true,toydaily=true};for k,v in pairs(extra or {})do e[k]=v end;Rack.inject(e)end

	local ok,problem=pcall(function()
		-- ── The switch ────────────────────────────────────────────────────────────────────────────────────────────────
		test("switch: comeback appended last, Onboard_comeBack / onboard_comeback, an explicit false default",function()
			assert(table.find(Onboard.Features,"comeback")==table.find(Onboard.Features,"dailybeat")+1,"appended after dailybeat, nothing renumbered (slice 9 appends awayfinds)")
			assert(Onboard.Attributes.comeback=="Onboard_comeBack"and Onboard.Keys.comeback=="onboard_comeback")
			assert(Onboard.Defaults.comeback==false,"explicit =false (a missing key resolves ON otherwise)")
			assert(Onboard.BetaDefaults.comeback==true)
			assert(Onboard.Events.ComeBackShown==true,"no new event name")
		end)
		test("switch: no key is OFF on live, ON on the beta place and in Studio; explicit values and overrides win",function()
			assert(Onboard.beta(Places.Live,false)==false and Onboard.beta(Places.Beta,false)==true and Onboard.beta(Places.Live,true)==true)
			assert(Onboard.resolve(nil,nil,true,"comeback",false)==false,"live, no key: off")
			assert(Onboard.resolve("junk",nil,true,"comeback",false)==false,"live, malformed: off")
			assert(Onboard.resolve(nil,nil,true,"comeback",true)==true,"beta or Studio, no key: on")
			assert(Onboard.resolve(nil,nil,true,"comeback",Onboard.beta(Places.Beta,false))==true)
			assert(Onboard.resolve(nil,nil,true,"comeback",Onboard.beta(Places.Live,false))==false)
			assert(Onboard.resolve(false,nil,true,"comeback",true)==false,"a config false wins on the beta")
			assert(Onboard.resolve(true,nil,true,"comeback",false)==true,"a config true wins on live")
			assert(Onboard.resolve(true,false,true,"comeback",true)==false and Onboard.resolve(false,true,true,"comeback",false)==true,"the override wins")
			assert(Onboard.resolve(nil,true,false,"comeback",true)==false,"the ceiling")
			-- nobody else reads BetaDefaults: today's defaults on the beta and live alike
			for _,feature in ipairs({"invite","dailybeat","gifthere"})do
				assert(Onboard.resolve(nil,nil,true,feature,true)==false and Onboard.resolve(nil,nil,true,feature,false)==false,feature)
			end
			for _,feature in ipairs({"days","nestpal","handoff","follow"})do
				assert(Onboard.resolve(nil,nil,true,feature,true)==true and Onboard.resolve(nil,nil,true,feature,false)==true,feature)
			end
		end)
		test("switch: in a spec env comeback is off unless it says true (a default-off part)",function()
			Onboard.inject(env())
			assert(not Onboard.on("comeback")and Onboard.on("days"))
			Onboard.inject(env({comeback=true}))
			assert(Onboard.on("comeback"))
			Onboard.inject(env({comeback=true,things=false}))
			assert(not Onboard.on("comeback"),"needs Things, as every Onboard part")
		end)

		-- ── DaysState: the gate ───────────────────────────────────────────────────────────────────────────────────────
		test("gate off: day 14 stays owed, no outfit key is ever written; gate on: day 14 banks one Outfit Egg",function()
			local off={days={v=1,n=13,day="100",paid=3,eggs={toy=0,paint=0}}}
			local _,info=Days.tick(off,{day="101"})
			assert(info.n==14 and #info.credited==0 and bit32.band(off.days.paid,OUTFIT)==0 and off.days.eggs.outfit==nil)
			local on={days={v=1,n=13,day="100",paid=3,eggs={toy=0,paint=0}}}
			local _,info2=Days.tick(on,{day="101",outfit=true})
			assert(info2.n==14 and info2.credited[1]=="outfit"and on.days.eggs.outfit==1 and bit32.band(on.days.paid,OUTFIT)~=0)
			local _,info3=Days.tick(on,{day="102",outfit=true})
			assert(#info3.credited==0 and on.days.eggs.outfit==1,"once")
		end)
		test("owed: a save past day 14 with the bit clear gets ONE egg at the next gated tick, and never a second",function()
			local s={days={v=1,n=20,day="100",paid=3,eggs={toy=0,paint=0}}}
			Days.tick(s,{day="101"})
			assert(s.days.n==21 and s.days.eggs.outfit==nil,"off: still owed")
			local _,info=Days.tick(s,{day="102",outfit=true})
			assert(info.credited[1]=="outfit"and s.days.eggs.outfit==1 and s.days.n==22)
			Days.tick(s,{day="103",outfit=true})
			assert(s.days.eggs.outfit==1)
		end)
		test("a veteran's first record closes day 14 unpaid; a full bank leaves it owed until there is room",function()
			local v={}
			local _,info=Days.tick(v,{day="100",stamps=20,outfit=true})
			assert(info.created and bit32.band(v.days.paid,OUTFIT)~=0)
			Days.tick(v,{day="101",outfit=true})
			assert((v.days.eggs.outfit or 0)==0,"never owed a passed milestone")
			local full={days={v=1,n=13,day="100",paid=3,eggs={toy=0,paint=0,outfit=Days.Cap}}}
			Days.tick(full,{day="101",outfit=true})
			assert(full.days.eggs.outfit==Days.Cap and bit32.band(full.days.paid,OUTFIT)==0,"owed")
			assert(Days.spend(full,"outfit"))
			Days.tick(full,{day="102",outfit=true})
			assert(full.days.eggs.outfit==Days.Cap and bit32.band(full.days.paid,OUTFIT)~=0,"paid once there was room")
		end)
		test("the promise: next = day 14 and the outfit keys only with the gate; a banked egg always shows",function()
			local s={days={v=1,n=10,day="100",paid=3,eggs={toy=0,paint=0}}}
			local off=Days.public(s,"100",false,0)
			assert(off.next==nil and off.eggs.outfit==nil and off.paid.outfit14==nil,"off: today's snapshot")
			local on=Days.public(s,"100",false,0,{outfit=true})
			assert(on.next.day==14 and on.next.kind=="outfit"and on.eggs.outfit==0 and on.paid.outfit14==false)
			local banked={days={v=1,n=15,day="100",paid=7,eggs={toy=0,paint=0,outfit=1}}}
			assert(Days.public(banked,"100",false,0).eggs.outfit==1,"a banked egg stays visible (and spendable) with the gate off")
			assert(Days.public(banked,"100",false,0,{outfit=true}).paid.outfit14==true)
		end)
		test("/days 13 replays day 14: the bit is reopened, the gated tick pays it",function()
			local s={days={v=1,n=30,day="100",paid=7,eggs={toy=0,paint=0}}}
			assert(Days.betaSet(s,13,"200"))
			assert(bit32.band(s.days.paid,OUTFIT)==0 and bit32.band(s.days.paid,3)==3)
			local _,info=Days.tick(s,{day="200",outfit=true})
			assert(info.n==14 and info.credited[1]=="outfit")
		end)

		-- ── Hatching: comeback AND rack, frozen in the candidate ──────────────────────────────────────────────────────
		test("Hatching: daysOutfitOn is comeback and rack; the tick banks day 14 only then",function()
			local cases2={
				{env={comeback=true},rack={},want=true},
				{env={},rack={},want=false},
				{env={comeback=true},rack={rack=false},want=false},
			}
			for i,k in ipairs(cases2)do
				Onboard.inject(env(k.env));rackOn(k.rack)
				assert(H.daysOutfitOn()==k.want,"case "..i)
				local h,db,c=fresh()
				h=later(h,db,c,0,{days={v=1,n=13,day=yesterday(c),paid=3,eggs={toy=0,paint=0}}})
				local okT,whyT,info=H.daysTick(h)
				assert(okT,tostring(whyT))
				assert(info.n==14)
				if k.want then
					assert(saved(db).days.eggs.outfit==1 and info.credited[1]=="outfit","case "..i..": banked")
				else
					assert(saved(db).days.eggs.outfit==nil and bit32.band(saved(db).days.paid,OUTFIT)==0,"case "..i..": owed, no key")
				end
			end
		end)
		test("Hatching: public.days promises day 14 only with the gate; off it is today's snapshot",function()
			Onboard.inject(env({comeback=true}));rackOn()
			local h,db,c=fresh()
			h=later(h,db,c,0,{days={v=1,n=12,day=today(c),paid=3,eggs={toy=0,paint=0}}})
			local p=H.public(h).days
			assert(p.next and p.next.day==14 and p.next.kind=="outfit"and p.eggs.outfit==0 and p.paid.outfit14==false)
			Onboard.inject(env())
			local q=H.public(h).days
			assert(q.next==nil and q.eggs.outfit==nil and q.paid.outfit14==nil,"off: no promise, no keys")
			Onboard.inject(env({comeback=true}));rackOn({rack=false})
			assert(H.public(h).days.next==nil,"rack off: no promise (the egg could not be pulled)")
		end)
		test("Hatching: the Outfit Egg's days pull spends the bank, no Stars, src days; empty is NoFreeEgg",function()
			Onboard.inject(env({comeback=true}));rackOn()
			local h,db,c=fresh()
			h=later(h,db,c,0,{days={v=1,n=14,day=today(c),paid=7,eggs={toy=0,paint=0,outfit=1}}})
			local rack=H.public(h).rack
			local view=rack.pets.pip
			assert(view and type(view.poolKey)=="string")
			local r={requestId="cb-outfit-1",petId="pip",day=rack.day,price=0,mode=view.mode or rack.mode,poolKey=view.poolKey,free=true,bank="days"}
			local okB,why,record=H.rackEgg(h,"outfit",r)
			assert(okB and why=="Saved",tostring(why))
			assert(h.state.nectar==5000 and saved(db).days.eggs.outfit==0 and record.src=="days"and record.free==true)
			local again=H.public(h).rack -- the pull owned a pick: today's pool key moved
			local r2=copy(r);r2.requestId="cb-outfit-2";r2.poolKey=again.pets.pip.poolKey
			local okE,whyE=H.rackEgg(h,"outfit",r2)
			assert(not okE and whyE=="NoFreeEgg"and h.state.nectar==5000,tostring(whyE))
		end)
	end)
	Onboard.inject(nil)
	pcall(Rack.inject,nil)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
