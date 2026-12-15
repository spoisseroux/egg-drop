-- Retention slice 9 across versions (PLAN-RETENTION row 9: Hatching.Build bumped for `away`): the live build (v1211,
-- ed2c349d) loads a save this build wrote with an away find paid and not opened (a real pay at load: `away` = {v, day, b,
-- seen = false}, the new build stamp): Ready; it saves over it (a write and its lease release) and keeps `away` exactly
-- (a newer build's key too) and the Stars; this build loads it back, still shows the find to open, never pays the day
-- twice, and the tap's `seen` rides the renew. A malformed `away` loads Ready on both builds and reads as paid today here.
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
	local function open(tree,db,c)
		local H=tree.require(tree.server.HatchProgress)
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "awx"..c.serial end,random=function()return .37 end,wait=function()end,
			update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		local h=H.load(1,{},adapter);h.restricted=false
		return h,H
	end
	local function later(db,c,seconds)c.now+=seconds or 200;db.player_1.hatching.lease.expiresAt=0 end
	local Onboard=new.require(new.shared.Onboard)
	local Daily=new.require(new.shared.DailyContracts)
	local Teach=new.require(new.shared.TeachMarks)
	-- A save this build wrote: graduated, away 9 h, then the real pay at load (3 Stars, the find not opened).
	local function awaySave()
		local db,c={},{now=1795410000+3600,serial=0}
		local h,H=open(new,db,c)
		assert(h.status=="Ready")
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		H.release(h);later(db,c,9*3600)
		local s=db.player_1.hatching
		s.teachMask=Teach.with(s.teachMask or 0,"done")
		s.nectar=500
		h,H=open(new,db,c)
		assert(h.status=="Ready","this build loads its own save: "..tostring(h.status))
		local ok,why,info=H.awayPay(h)
		assert(ok and info.stars==3,"the pay at load: "..tostring(why))
		db.player_1.hatching.away.later="keep" -- a newer build's key
		H.release(h);later(db,c,60)
		return db,c
	end

	local ok,problem=pcall(function()
		Onboard.inject({flags={OnboardingV3=true},studio=true,awayfinds=true})
		test("the live build loads an away save (Ready), saves over it and keeps away exactly; this build still shows the find",function()
			local db,c=awaySave()
			local before=copy(db.player_1.hatching)
			assert(before.away.b==3 and before.away.seen==false and before.nectar==503)
			assert(before.build>=new.require(new.server.HatchProgress).Build and before.build>live.require(live.server.HatchProgress).Build,"the new stamp")
			local o,OH=open(live,db,c)
			assert(o.status=="Ready","live loads it: "..tostring(o.status))
			assert(OH.grantPurchase(o,"fund-live-away",3,false),"live saves over it")
			OH.release(o);later(db,c)
			local after=db.player_1.hatching
			assert(same(after.away,before.away),"live keeps away (day, b, seen, unknown keys)")
			assert(after.nectar==506,"the Stars stay paid")
			local back,BH=open(new,db,c)
			assert(back.status=="Ready","this build loads it back")
			local p=BH.public(back).away
			assert(p and p.paid==true and p.open and p.open.stars==3,"still there to open")
			back.joinLastAt=c.now-30*3600
			local again,why=BH.awayPay(back)
			assert(not again and why=="AlreadyToday","never twice: "..tostring(why))
			assert(BH.awaySeen(back,p.open.day))
			c.now+=45;assert(BH.renew(back))
			assert(db.player_1.hatching.away.seen==true and db.player_1.hatching.away.later=="keep")
			BH.release(back)
		end)
		test("a malformed away loads Ready on both builds; this build reads it as paid today, nothing to open",function()
			local db,c=awaySave()
			db.player_1.hatching.away="junk"
			local o,OH=open(live,db,c)
			assert(o.status=="Ready","live: "..tostring(o.status))
			OH.release(o);later(db,c)
			local back,BH=open(new,db,c)
			assert(back.status=="Ready","this build: "..tostring(back.status))
			local p=BH.public(back).away
			assert(p.paid==true and p.open==nil)
			assert(Daily.dayOf(c.now)~=nil)
			BH.release(back)
		end)
	end)
	Onboard.inject(nil)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
