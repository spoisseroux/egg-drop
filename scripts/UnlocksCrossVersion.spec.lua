-- A simpler start across versions (artifacts/pals-2026-12-26/PLAN.md Part 2, architect review; Shared.Unlocks): saves
-- written by the real HatchProgress of live v1211 (ed2c349d), of the base build and of hotfix/v1203.
--   * an existing player (owns a pet) opens everything on the first load here, in the load's own write; the bit survives
--     the old builds writing over it
--   * a save with no pet yet, and one made here, stay paced on every later load
--   * a newer build's record is left as written
-- Offline only (scripts/run_dash_server_specs.py).
return function(_,offline)
	local new=offline.new
	local Unlocks=new.require(new.shared.Unlocks)
	local Teach=new.require(new.shared.TeachMarks)
	local H=new.require(new.server.HatchProgress)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local on={on=true,order3=true,stampCard=true}
	local function open(tree,db,c)
		local TH=tree.require(tree.server.HatchProgress)
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "uv"..c.serial end,random=function()return .37 end,wait=function()end,
			update=function(key,transform)
				if c.fail and c.fail>0 then c.fail-=1;transform(copy(db[key]));error("the write was lost")end
				local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)
			end}
		return TH.load(1,{},adapter),TH
	end
	local function close(h,TH,db,c)TH.release(h);c.now+=200;db.player_1.hatching.lease.expiresAt=0 end
	-- A save this build made: played with `tree`, then left. pet: with its Bear.
	local function made(tree,pet)
		local db,c={},{now=1795410000+3600,serial=0}
		local h,TH=open(tree,db,c);assert(h.status=="Ready")
		if pet then assert(TH.grantStarter(h,false,false)and TH.command(h,"ack",h.state.lastHatch.id,h.state.revision))end
		close(h,TH,db,c)
		return db,c
	end
	local function openCount(state)
		local n=0
		for _,id in ipairs(Unlocks.Order)do if Unlocks.open(id,state,on)then n+=1 end end
		return n
	end
	local function bit(state)return Teach.has(state.teachMask,"allOpen")end
	assert(H.Build>=Unlocks.SinceBuild,"else every new player reads as an existing one on the second join")

	for label,tree in pairs({live=offline.live,base=offline.base,v1203=assert(offline.v1203,"hotfix/v1203 is bundled")})do
		test(label..": an existing player keeps everything, there and back",function()
			local db,c=made(tree,true)
			assert(not bit(db.player_1.hatching))
			local h=open(new,db,c);assert(h.status=="Ready")
			local s=H.public(h)
			assert(s.unlocksAll==true and bit(h.state)and openCount(s)==#Unlocks.Order)
			assert(bit(db.player_1.hatching),"in the load's own write: a crash from here on loses nothing")
			c.now+=1000;db.player_1.hatching.lease.expiresAt=0 -- the crash: no release
			local o,OH=open(tree,db,c);assert(o.status=="Ready",label.." loads it: "..tostring(o.status))
			close(o,OH,db,c);assert(bit(db.player_1.hatching),label.." keeps the bit")
			h=open(new,db,c);s=H.public(h);assert(h.status=="Ready"and s.unlocksAll==true and openCount(s)==#Unlocks.Order)
		end)
		test(label..": a save that never got a pet is a new player's",function()
			local db,c=made(tree,false)
			local h=open(new,db,c);assert(h.status=="Ready"and not bit(h.state))
			assert(H.grantStarter(h,false,true)and H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
			close(h,H,db,c)
			h=open(new,db,c);local s=H.public(h)
			assert(s.unlocksAll==false and openCount(s)==0,"paced")
		end)
	end
	test("the load's write lost, then retried: the bit is there",function()
		local db,c=made(offline.live,true);c.fail=2
		local h=open(new,db,c);assert(h.status=="Ready"and c.fail==0 and bit(h.state)and bit(db.player_1.hatching))
	end)
	test("a new player here stays paced on every later load, also after live v1211 wrote over the save",function()
		local db,c=made(new,true)
		for _=1,3 do
			local h=open(new,db,c);local s=H.public(h)
			assert(h.status=="Ready"and s.unlocksAll==false and not bit(h.state)and openCount(s)==0)
			close(h,H,db,c)
		end
		local o,OH=open(offline.live,db,c);assert(o.status=="Ready");close(o,OH,db,c)
		assert(db.player_1.hatching.build>=Unlocks.SinceBuild,"an older build never lowers the stamp")
		assert(H.public(open(new,db,c)).unlocksAll==false)
	end)
	test("a newer build's record is left as written; no save in hand is all open",function()
		local db,c=made(new,true);db.player_1.hatching.build=99999999
		local h=open(new,db,c);assert(h.status=="Ready"and not bit(h.state)and h.state.build==99999999)
		assert(H.public({status="Loading"}).unlocksAll==true)
		h.status="SessionLost";assert(H.public(h).unlocksAll==true)
	end)
	return {passed=#cases,cases=cases}
end
