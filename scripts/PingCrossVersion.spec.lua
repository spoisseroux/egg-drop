-- Retention slice 8 across versions (PLAN-RETENTION row 8; the build stamp is slice 14's): the live build (v1211,
-- ed2c349d) loads a save this build wrote with a `ping` field (asked, a yes, a queued week, a newer build's key): Ready;
-- it saves over it (a write and its lease release) and keeps `ping` exactly; this build loads it back, still a yes, the
-- caps still counted. A malformed `ping` loads Ready on both builds and reads closed here (never asked, never
-- queued). Offline only (scripts/run_dash_server_specs.py).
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
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "pgx"..c.serial end,random=function()return .37 end,wait=function()end,
			update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		local h=H.load(1,{},adapter);h.restricted=false
		return h,H
	end
	local function later(db,c,seconds)c.now+=seconds or 200;db.player_1.hatching.lease.expiresAt=0 end
	local Onboard=new.require(new.shared.Onboard)
	local Pings=new.require(new.shared.Pings)
	local State=new.require(new.server.PingState)
	local NOON=1797422400
	-- A save this build wrote: asked, a yes, a ping queued at leave (a +5:30 zone).
	local function pingSave()
		local db,c={},{now=NOON,serial=0}
		local h,H=open(new,db,c)
		assert(h.status=="Ready")
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		assert(H.pingMark(h,"yes",true))
		local plan=State.plan(h.state,{now=c.now,offset=330,sendable=true,policy=true,nest={readyAt=c.now+3*3600}})
		assert(plan,"a plan")
		assert(H.pingQueue(h,plan,nil))
		H.release(h);later(db,c,60)
		db.player_1.hatching.ping.later="keep" -- a newer build's key
		return db,c,plan
	end

	local ok,problem=pcall(function()
		Onboard.inject({flags={OnboardingV3=true},studio=true,pings=true})
		Pings.inject({ids={pal="pal-id",egg="egg-id"}})
		test("the live build loads a ping save (Ready), saves over it and keeps ping exactly; this build is still opted in",function()
			local db,c,plan=pingSave()
			local before=copy(db.player_1.hatching)
			assert(before.ping.yes==true and before.ping.week.q==plan.due and before.ping.asks.n==1)
			assert(before.build>=new.require(new.server.HatchProgress).Build)
			local o,OH=open(live,db,c)
			assert(o.status=="Ready","live loads it: "..tostring(o.status))
			assert(OH.grantPurchase(o,"fund-live-ping",3,false),"live saves over it")
			OH.release(o);later(db,c)
			local after=db.player_1.hatching
			assert(same(after.ping,before.ping),"live keeps ping (asks, yes, week, unknown keys)")
			local back,BH=open(new,db,c)
			assert(back.status=="Ready","this build loads it back")
			local p=BH.public(back).ping
			assert(p and p.on==true and p.ask==false,"still a yes")
			local again,why=State.plan(back.state,{now=c.now,offset=330,sendable=true,policy=true,nest={readyAt=c.now+3600}})
			assert(not again and why=="Today","the day's cap survives the live write: "..tostring(why))
			BH.release(back)
		end)
		test("a malformed ping loads Ready on both builds; this build reads it closed (never asked, never queued)",function()
			local db,c=pingSave()
			db.player_1.hatching.ping="junk"
			local o,OH=open(live,db,c)
			assert(o.status=="Ready","live: "..tostring(o.status))
			OH.release(o);later(db,c)
			local back,BH=open(new,db,c)
			assert(back.status=="Ready","this build: "..tostring(back.status))
			local p=BH.public(back).ping
			assert(p and p.ask==false and p.on==false,"closed")
			assert(select(2,State.plan(back.state,{now=c.now,offset=0,sendable=true,policy=true,nest={readyAt=c.now}}))=="Closed")
			local marked=BH.pingMark(back,"yes",true)
			assert(not marked,"no ask written over a malformed field")
			assert(db.player_1.hatching.ping=="junk","left as it was")
			BH.release(back)
		end)
	end)
	Onboard.inject(nil);Pings.inject(nil)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
