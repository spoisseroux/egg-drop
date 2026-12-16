-- Batch 2 lane B, the golden guest (FABLE-BRIEFS-2 section 6; PLAN-2 "Golden guest"):
--   GuestCast      the special row outside Cast.Rows (the regulars' lists never see it), in ById and Index, hatchable look
--   GuestDirector  the week hash (one golden day a week, days 1 and 2 never), the 180 s in-garden wait, the next swap,
--                  its own 120 s leave, never counted in the stage, one a server an hour, one a save a game day, /golden
--   Hatching       the first hello grants the "golden" piece once; owned: no write; off: refused
--   Alive          `guests_golden` off on live, on in the beta place and Studio
-- Offline: DASH_SPECS="GoldenServer" python scripts/run_dash_server_specs.py
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Cast=require(Shared.GuestCast)
	local Schedule=require(Shared.GuestSchedule)
	local Bake=require(Shared.GuestBake)
	local Alive=require(Shared.Alive)
	local Director=require(server.GuestDirector)
	local NameState=require(server.NameState)
	local Names=require(Shared.NameCatalog)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	local function fakeBake()
		local spots={
			{60,4,40,"arrival",2},{40,4,30,"path",2},{20,4,20,"lawn",3},{0,4,30,"rest",2},{-20,4,20,"lawn",3},
			{-30,4,0,"ball",2},{-20,4,-20,"park",3},{0,4,-30,"park",3},{20,4,-20,"lawn",3},{30,4,0,"rest",2},
			{10,4,0,"lawn",4},{-10,4,0,"ball",2},
		}
		local edges={{1,2},{2,3},{3,4},{4,5},{5,6},{6,7},{7,8},{8,9},{9,10},{10,3},{3,11},{11,12},{12,6},{11,9}}
		local next,_,longest=Bake.routes(spots,edges)
		local rows={}
		for a=1,#spots do rows[a]=next[a]end
		return {Version=1,WorldHash="test",Longest=longest,Spots=spots,Edges=edges,Next=rows}
	end
	-- a user whose golden day falls on `n`
	local function userFor(n)
		for id=1,5000 do if Director.goldenDay(id,n)then return id end end
		error("no user for day "..n)
	end
	local function rig(options)
		options=options or {}
		local r={now=1000,players=1,on=true,golden=true,list={},arrived=0,texts={}}
		r.deps={now=function()return r.now end,players=function()return r.players end,on=function()return r.on end,
			quiet=function()return false end,hour=function()return {on=false,offset=0}end,ready=function()return true end,
			valid=function()return true end,scene=function()return {}end,
			publish=function(text)table.insert(r.texts,text)end,log=function()end,
			seed=7,bake=fakeBake(),hash=function()return "test"end,
			golden={on=function()return r.golden end,players=function()return r.list end,arrived=function()r.arrived+=1 end}}
		if options.noGolden then r.deps.golden=nil end
		r.d=Director.new(r.deps)
		function r.run(seconds)for _=1,seconds do r.now+=1;r.d:step(r.now)end end
		function r.slot()for _,slot in ipairs(r.d.slots)do if slot.id=="golden"then return slot end end return nil end
		return r
	end

	test("cast: the golden row is special, outside Rows, in ById and Index past the regulars, its look hatchable",function()
		local g=Cast.ById.golden
		assert(g and g.special and Cast.isSpecial("golden")and not Cast.isSpecial("teacup"))
		for _,r in ipairs(Cast.Rows)do assert(r.id~="golden","never a regular")end
		assert(Cast.Index.golden==#Cast.Rows+1)
		assert(g.night=="awake"and g.finish=="metallic"and g.main=="honey")
		local wear=require(Shared.WearableCatalog).forPet("blip",math.huge).byId
		assert(wear[g.outfit[1]],"the crown is a real wearable")
		local look=Cast.appearance(g,"blip",wear)
		assert(look.mainColour=="honey"and look.paintMat=="metallic"and next(look.wearables)~=nil)
		assert(Names.display(g.name,nil)~=nil,"its name pieces exist")
		for _,text in ipairs(Cast.lookRows(g))do assert(not string.find(text,"Golden ·",1,true),"no egg row for the guest piece")end
	end)
	test("week hash: one golden day in each week, days 1 and 2 never, deterministic",function()
		for id=1,400 do
			assert(not Director.goldenDay(id,1)and not Director.goldenDay(id,2))
			for week=0,5 do
				local hits=0
				for d=1,7 do if Director.goldenDay(id,week*7+d)then hits+=1 end end
				assert(hits==1,"one a week: "..id.." w"..week.." "..hits)
			end
			assert(Director.goldenDay(id,12)==Director.goldenDay(id,12))
		end
		assert(not Director.goldenDay(nil,5)and not Director.goldenDay(1,nil)and not Director.goldenDay(1,3.5)and not Director.goldenDay(1,0))
		-- different users spread across the week
		local seen={}
		for id=1,200 do for d=3,7 do if Director.goldenDay(id,d)then seen[d]=true end end end
		for d=3,7 do assert(seen[d],"day "..d.." used")end
	end)
	test("director: 180 s in the garden on the golden day, then the next swap brings it, its own 120 s leave",function()
		local r=rig()
		local id=userFor(4)
		r.list={{userId=id,n=4,day="100",garden=true}}
		r.run(Director.Golden.inGarden-10)
		assert(r.slot()==nil,"not before 180 s")
		local waited=0
		while not r.slot()and waited<2000 do r.run(1);waited+=1 end
		assert(waited<=Director.Rotation+60,"within a rotation of the due: "..waited)
		local g=r.slot()
		assert(g,"in by the next swap or one rotation")
		assert(g.leave==math.floor((g.at+Director.Golden.stay)*100+.5)/100,"its own 120 s leave")
		assert(r.arrived==1)
		for _,slot in ipairs(Director.active(r.d))do assert(slot.id~="golden","never in the stage count")end
		local stage=Schedule.stage(Schedule.decode(r.texts[#r.texts]).slots)
		assert(stage.slot.golden,"published")
		assert(r.d:goldenHere(g.at+1)and not r.d:goldenHere(g.at-1))
		-- the same save, the same game day: never again
		r.run(4000)
		assert(r.arrived==1,"one a save a game day")
	end)
	test("director: not on another day, not out of the garden, not with the switch off",function()
		local r=rig()
		local id=userFor(4)
		r.list={{userId=id,n=5,day="100",garden=true}}
		r.run(600);assert(r.arrived==0,"not its day")
		r.list={{userId=id,n=4,day="102",garden=false}} -- a new game day: the minutes start again
		r.run(600);assert(r.arrived==0,"not in the garden")
		r.golden=false
		r.list={{userId=id,n=4,day="101",garden=true}}
		r.run(600);assert(r.arrived==0,"the switch off")
		local q=rig({noGolden=true});q.run(600);assert(q.slot()==nil,"no deps: nothing")
		assert(q.d:goldenNow()==false)
	end)
	test("director: one golden visit a server an hour",function()
		local r=rig()
		local a,b=userFor(4),nil
		for id=a+1,6000 do if Director.goldenDay(id,6)then b=id;break end end
		r.list={{userId=a,n=4,day="100",garden=true},{userId=b,n=6,day="100",garden=true}}
		r.run(Director.Golden.inGarden+Director.Rotation+30)
		assert(r.arrived==1)
		r.run(Director.Golden.gap-Director.Rotation-300)
		assert(r.arrived==1,"the second waits for the hour")
		r.run(Director.Rotation+400)
		assert(r.arrived==2,"then it comes")
	end)
	test("/golden: parse, in now past the day, never twice at once, off refused",function()
		assert(Director.parseGolden("/golden")and Director.parseGolden("  /GOLDEN ")and not Director.parseGolden("/golden now")and not Director.parseGolden(nil))
		local r=rig()
		r.run(3)
		local ok=r.d:goldenNow()
		assert(ok==true and r.slot()and r.arrived==1)
		local again,why=r.d:goldenNow()
		assert(again==false and string.find(why,"already",1,true))
		local q=rig();q.golden=false;q.run(3)
		local off,reason=q.d:goldenNow()
		assert(off==false and string.find(reason,"guests_golden",1,true))
		local s=rig();s.on=false;s.run(3)
		assert(s.d:goldenNow()==false)
	end)
	test("hello check: within 20 studs of where the schedule puts the guest now, only while it is here",function()
		local r=rig()
		assert(r.d:goldenNear(Vector3.zero)==false,"no golden guest")
		r.run(3)
		assert(r.d:goldenNow())
		local slot=r.slot()
		assert(r.d:goldenNear(Vector3.zero,slot.at-1)==false,"before it arrives")
		local t=slot.at+30
		local at=r.d:goldenPosition(t)
		assert(typeof(at)=="Vector3","sampled from the schedule")
		local actor=Schedule.actor(r.d.world,Cast.ById.golden,slot,r.d.seed,t,r.deps.hour(),Schedule.stage(r.d.slots))
		assert((require(Shared.GardenActivity).sample(actor,t).position-at).Magnitude<1e-6,"the same sample a screen draws")
		assert(r.d:goldenNear(at+Vector3.new(19,0,0),t),"19 studs: yes")
		assert(not r.d:goldenNear(at+Vector3.new(21,0,0),t),"21 studs: no")
		assert(not r.d:goldenNear(nil,t)and not r.d:goldenNear("x",t))
		r.golden=false
		local q=rig({noGolden=true});q.run(3)
		assert(not q.d:goldenNear(Vector3.zero))
	end)
	test("grant: the first hello grants the golden piece once; owned: nothing",function()
		local state={}
		assert(not Names.ownedSet(NameState.owned(state)).golden)
		assert(NameState.grantPiece(state,"golden"))
		assert(Names.ownedSet(NameState.owned(state)).golden)
		assert(not NameState.grantPiece(state,"golden"),"a second grant does nothing")
		local count=0
		for _,id in ipairs(NameState.owned(state))do if id=="golden"then count+=1 end end
		assert(count==1)
		-- Hatching.goldenHello: owned answers "Owned" with no write
		local Hatching=require(server.HatchProgress)
		local handle={status="Ready",state={revision=3,names={owned={"golden"}}}}
		local ok,why=Hatching.goldenHello(handle,true)
		assert(ok==true and why=="Owned",tostring(why))
		local closed={status="Released",state={revision=1}}
		assert(Hatching.goldenHello(closed,true)==false)
	end)
	test("switch: guests_golden is off on live, on in the beta place and Studio",function()
		assert(table.find(Alive.Features,"guests_golden"))
		assert(not Alive.ceiling("guests_golden",{},nil,true),"no flag: off")
		assert(Alive.ceiling("guests_golden",{AliveGuestsGolden=true},nil,true))
		assert(Alive.Defaults.guests_golden==false and Alive.BetaDefaults.guests_golden==true)
		assert(require(Shared.FeatureFlags).AliveGuestsGolden==true)
	end)
	return {passed=#cases,cases=cases}
end
