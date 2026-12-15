-- Slice G2 across versions (PLAN-G2-M1-R1 G2 row 9): the live build (v1211, ed2c349d) loads a save this build wrote with
-- `grow` (the switch on, the adopt hook and a celebrated stage): Ready; it saves over it and keeps `grow` exactly (its
-- unknown keys too); this build loads it back and reads the same stages. A malformed `grow` never fails either load.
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
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "g2x"..c.serial end,random=function()return .37 end,wait=function()end,
			update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		local h=H.load(1,{},adapter);h.restricted=false
		return h,H
	end
	local function later(db,c,seconds)c.now+=seconds or 200;db.player_1.hatching.lease.expiresAt=0 end
	local Onboard=new.require(new.shared.Onboard)
	local Alive=new.require(new.shared.Alive)
	local attr=Alive.attribute("grow")
	local attrWas=workspace:GetAttribute(attr)
	-- A save written by this build with the switch on: the starter's first day tick (the hook records it), a few days on,
	-- the moment shown, and a newer build's key inside the field.
	local function growSave()
		local db,c={},{now=1795410000+3600,serial=0}
		local h,H=open(new,db,c)
		assert(h.status=="Ready")
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		assert(H.daysTick(h),"the first tick")
		H.release(h);later(db,c)
		local s=db.player_1.hatching
		s.days.n=9
		s.grow.later="keep";s.grow.pets.pip.extra=1
		h,H=open(new,db,c)
		assert(h.status=="Ready","this build loads its own save: "..tostring(h.status))
		assert(H.growSeen(h,"pip",3),"the moment shown")
		H.release(h);later(db,c)
		return db,c
	end

	local ok,problem=pcall(function()
		Onboard.inject({flags={OnboardingV3=true},studio=true})
		workspace:SetAttribute(attr,true)
		test("the live build loads a G2 save (Ready), saves over it and keeps grow exactly; this build reads it back",function()
			local db,c=growSave()
			local before=copy(db.player_1.hatching)
			assert(before.grow.pets.pip.from==1 and before.grow.pets.pip.seen==3 and before.build>=new.require(new.server.HatchProgress).Build)
			local o,OH=open(live,db,c)
			assert(o.status=="Ready","live loads it: "..tostring(o.status))
			assert(OH.grantPurchase(o,"fund-live",3,false),"live saves over it")
			local after=db.player_1.hatching
			assert(same(after.grow,before.grow),"live keeps grow")
			OH.release(o);later(db,c)
			local back,BH=open(new,db,c)
			assert(back.status=="Ready","this build loads it back")
			local p=BH.public(back).grow.pets.pip
			assert(p.day==9 and p.stage==3 and p.seen==3)
			assert(back.state.grow.later=="keep"and back.state.grow.pets.pip.extra==1)
			BH.release(back)
		end)
		test("a malformed grow loads Ready on both builds and this build repairs it with no moment",function()
			local db,c=growSave()
			db.player_1.hatching.grow={v=1,pets={pip="junk"}}
			local o,OH=open(live,db,c)
			assert(o.status=="Ready","live: "..tostring(o.status))
			OH.release(o);later(db,c)
			local back,BH=open(new,db,c)
			assert(back.status=="Ready","this build: "..tostring(back.status))
			assert(BH.grantPurchase(back,"fund-new",2,false))
			local g=db.player_1.hatching.grow
			assert(type(g.pets.pip)=="table"and g.pets.pip.from==1 and g.pets.pip.seen==3,"from 1, seen its stage")
			BH.release(back)
		end)
	end)
	Onboard.inject(nil)
	workspace:SetAttribute(attr,attrWas)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
