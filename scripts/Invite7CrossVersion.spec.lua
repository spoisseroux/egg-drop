-- Retention slice 7 across versions (SLICE7-PLAN, house rules): the live build (v1211, ed2c349d) loads a save this build
-- wrote with an `invite` record and the inviteAsked teach bit (26): Ready; it saves over it and keeps both as they were;
-- this build loads the save back with the record intact (and still refuses a second record). Offline only
-- (scripts/run_dash_server_specs.py).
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
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "i7x"..c.serial end,random=function()return .37 end,wait=function()end,
			update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		local h=H.load(1,{},adapter);h.restricted=false
		return h,H
	end
	local function later(db,c,seconds)c.now+=seconds or 200;db.player_1.hatching.lease.expiresAt=0 end
	-- A save written by this build: the starter, then the invite record through Hatching.inviteRecord, and inviteAsked set.
	local function slice7Save()
		local db,c={},{now=1795410000+3600,serial=0}
		local h,H=open(new,db,c)
		assert(h.status=="Ready")
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		local ok,why=H.inviteRecord(h,77,1)
		assert(ok,"this build records: "..tostring(why))
		H.release(h);later(db,c)
		local Teach=new.require(new.shared.TeachMarks)
		db.player_1.hatching.teachMask=Teach.with(db.player_1.hatching.teachMask,"inviteAsked")
		h,H=open(new,db,c)
		assert(h.status=="Ready","this build loads its own save: "..tostring(h.status))
		assert(H.grantPurchase(h,"fund-new",5,false))
		H.release(h);later(db,c)
		return db,c
	end

	test("the live build loads a slice 7 save (Ready), saves over it and keeps `invite` and the inviteAsked bit",function()
		local db,c=slice7Save()
		local before=copy(db.player_1.hatching)
		assert(type(before.invite)=="table"and before.invite.by==77)
		local o,OH=open(live,db,c)
		assert(o.status=="Ready","live loads it: "..tostring(o.status))
		assert(OH.grantPurchase(o,"fund-live",3,false),"live saves over it")
		local after=db.player_1.hatching
		assert(same(after.invite,before.invite),"live keeps invite")
		assert(bit32.band(after.teachMask,2^26)~=0,"live keeps the inviteAsked bit")
		OH.release(o);later(db,c)
		local back,BH=open(new,db,c)
		assert(back.status=="Ready","this build loads it back")
		assert(same(back.state.invite,before.invite))
		assert(select(2,BH.inviteRecord(back,88,0))=="AlreadyRecorded","by never changes")
		BH.release(back)
	end)

	return {passed=#cases,cases=cases}
end
