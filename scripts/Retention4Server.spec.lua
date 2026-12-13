-- Retention slice 4 (artifacts/retention-2026-12-03/SLICE4-PLAN.md and its architect review; Onboard `order4`): the server
-- and shared halves of the R5 split, isolated adapters only.
--   the share parser and the arm pick (salted, stable, the split near the share); armAt (only the hello's write picks;
--   past the hello "order3"; never switched; nothing outside the course); order4For needs order3
--   HatchProgress: the arm in the hello's write (needHi), never switched; acquire's "order3" for a past-hello save; a bad
--   arm dropped; the backfill keeps order3's rules for a save with an arm (no tuck waiver from the gift); the snapshot
--   OnboardGuard Ladder4 (hi, tuck, tour, stamp, allset) and the tuck clock that waits for the Outfit; guardContext
--   OnboardConfig: `/onboard order4 on|off|clear`, the share through accept, 0 until loaded and with Things off; L1
--     (SLICE-H-PLAN): a missing (or dropped) key is 0.5 once loaded, an explicit false 0 as before
--   the funnel: FirstSession.v4Arm per save; the Favourite's beats (Onboard.beatParts, route)
-- Offline: scripts/run_dash_server_specs.py. Studio: require(ServerScriptService.Server.ZZSpecs.Retention4Server)(Server).
return function(server)
	local H=require(server.HatchProgress)
	local Guard=require(server.OnboardGuard)
	local Config=require(server.OnboardConfig)
	local FirstSession=require(server.FirstSession)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Teach=require(Shared.TeachMarks)
	local Coach=require(Shared.CoachMarks)
	local Onboard=require(Shared.Onboard)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local fixtures=0
	local function adapterFor(db,c)
		return {now=function()return c.now end,guid=function()c.serial+=1;return c.prefix..c.serial end,random=function()return .9 end,wait=function()end,
			update=function(key,transform)
				c.writes+=1
				local value=transform(copy(db[key]))
				if value then db[key]=copy(value)end
				return copy(value)
			end}
	end
	local function fresh()
		fixtures+=1
		local db,c={},{now=1700000000,serial=0,writes=0,prefix="r4s"..fixtures.."op"}
		local h=H.load(1,{},adapterFor(db,c));assert(h.status=="Ready")
		assert(H.grantStarter(h,true,true))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		return h,db,c
	end
	local function rejoin(h,db,c,changes)
		H.release(h)
		c.now+=200
		local saved=db.player_1.hatching
		saved.lease.expiresAt=0
		for k,v in pairs(changes or {})do saved[k]=copy(v)end
		local again=H.load(1,{},adapterFor(db,c));assert(again.status=="Ready","rejoin "..tostring(again.status))
		return again
	end
	local function save(over)
		local s={inventoryMask=1,gifts={v=1},welcomeGift=0,totalWins=0,stats={rounds=0},coachMask=0}
		for k,v in pairs(over or {})do s[k]=v end
		return s
	end
	local hi=Coach.with(0,"needHi")
	local untucked={at=1700000000,n=0,tucked=false,pet="pip"}
	local function run(tracker,state,ctx,seconds)
		local out={}
		for _=1,seconds do
			local a=tracker:tick(1,state,ctx,true)
			if a then for k,v in pairs(a)do out[k]=v end end
		end
		return out
	end

	local ok,problem=pcall(function()
		Onboard.inject({flags={OnboardingV3=true},studio=true}) -- the beta: order3 and teach on
		Onboard.setShare(0)

		test("share: numbers 0..1 as is, 1 < n <= 100 a percent, true 1, everything else 0",function()
			for _,c in ipairs({{nil,0},{false,0},{true,1},{0,0},{.25,.25},{1,1},{25,.25},{100,1},{100.5,0},{-1,0},{"50",0},{{},0}})do
				assert(Onboard.share(c[1])==c[2],"share("..tostring(c[1])..")")
			end
			assert(Onboard.share(0/0)==0,"NaN")
			assert(Onboard.Defaults.order4==nil and not table.find(Onboard.Features,"order4"),"order4 stays out of the switch list")
			assert(Onboard.Keys.order4=="onboard_order4")
		end)
		test("pickArm: the same id the same arm, the split near the share over 10 000 ids, nested shares",function()
			for _,share in ipairs({0,.2,.5,1})do
				local n=0
				for id=1,10000 do
					local arm=Onboard.pickArm(id,share)
					assert(arm==Onboard.pickArm(id,share),"stable")
					if arm=="order4"then n+=1 end
					-- a wider share keeps every id a narrower one picked
					if share<1 and arm=="order4"then assert(Onboard.pickArm(id,1)=="order4"and Onboard.pickArm(id,math.min(1,share+.1))=="order4")end
				end
				assert(math.abs(n/10000-share)<=.02,"share "..share..": "..n)
			end
			local u=Onboard.unit(12345);assert(u>=0 and u<1)
			assert(Onboard.pickArm(1,50)==Onboard.pickArm(1,.5),"a percent reads as the share")
		end)
		test("armAt: only the hello's write picks; past the hello order3; an arm never switches; nothing outside the course",function()
			local new=save({nest=untucked})
			assert(Onboard.armAt(new,true,true,"order4")=="order4"and Onboard.armAt(new,true,true,"order3")=="order3","the hello takes the pick")
			assert(Onboard.armAt(new,false,true,"order4")==nil,"not the hello: no pick")
			assert(Onboard.armAt(new,true,false,"order4")==nil,"order3 off: no arm")
			assert(Onboard.armAt(new,true,true,"junk")==nil)
			assert(Onboard.armAt(save({coachMask=hi}),true,true,"order4")=="order3","past the hello already: order3, never a pick")
			assert(Onboard.armAt(save({lastPetAward={id="a"}}),false,true,nil)=="order3")
			assert(Onboard.armAt(save({onboardArm="order3"}),true,true,"order4")==nil,"an arm is never switched")
			assert(Onboard.armAt(save({teachMask=Teach.doneBits()}),true,true,"order4")==nil,"graduated: none")
			assert(Onboard.armAt(save({gifts=false}),true,true,"order4")==nil,"not owed the chain: none")
			assert(Onboard.armValid(save({onboardArm="order4"}))and not Onboard.armValid(save({onboardArm="order5"})))
		end)
		test("order4For / orders need order3; the base order whatever the arm",function()
			assert(Onboard.order4For({onboardArm="order4"})and not Onboard.order4For({onboardArm="order3"})and not Onboard.order4For({}))
			local o3,o4=Onboard.orders({onboardArm="order4"});assert(o3==true and o4==true)
			Onboard.inject({flags={OnboardingV3=true},studio=true,order3=false})
			assert(not Onboard.order4For({onboardArm="order4"}),"order3 off: no order4")
			o3,o4=Onboard.orders({onboardArm="order4"});assert(o3==false and o4==false)
			Onboard.inject({flags={OnboardingV3=true},studio=true})
		end)

		test("HatchProgress: the hello's write picks the arm (share 1), the snapshot carries it, a later share never switches it",function()
			local h=fresh()
			assert(h.state.onboardArm==nil,"no arm before the hello")
			assert(H.public(h).onboardArm==nil)
			Onboard.setShare(1)
			assert(H.coachMark(h,Coach.bit("needHi")))
			assert(h.state.onboardArm=="order4","picked in the hello's write: "..tostring(h.state.onboardArm))
			assert(H.public(h).onboardArm=="order4","the owner snapshot carries it")
			Onboard.setShare(0)
			assert(H.coachMark(h,Coach.bit("menuSeen")))
			assert(h.state.onboardArm=="order4","never switched")
			-- share 0: everyone order3
			local h2=fresh()
			assert(H.coachMark(h2,Coach.bit("needHi")))
			assert(h2.state.onboardArm=="order3","share 0: order3")
			-- a write that is not the hello picks nothing
			local h3=fresh()
			Onboard.setShare(1)
			assert(H.coachMark(h3,Coach.bit("menuSeen")))
			assert(h3.state.onboardArm==nil,"not the hello: no arm")
			Onboard.setShare(0)
		end)
		test("HatchProgress acquire: a past-hello save with none gets order3; a bad arm is dropped; order3 off: untouched",function()
			local h,db,c=fresh()
			local again=rejoin(h,db,c,{coachMask=hi})
			assert(again.state.onboardArm=="order3","past the hello: order3")
			local b,bdb,bc=fresh()
			local bad=rejoin(b,bdb,bc,{onboardArm="order9"})
			assert(bad.state.onboardArm==nil and bad.status=="Ready","a bad arm is dropped, never a failed load")
			Onboard.inject({flags={OnboardingV3=true},studio=true,order3=false})
			local o,odb,oc=fresh()
			local off=rejoin(o,odb,oc,{coachMask=hi})
			assert(off.state.onboardArm==nil,"order3 off: no arm")
			Onboard.inject({flags={OnboardingV3=true},studio=true})
		end)
		test("backfill: a save with an arm keeps order3's load rules through a config reload (no tuck waiver from its gift)",function()
			Onboard.inject({flags={OnboardingV3=true},studio=true,order3=false}) -- the reload: order3 reads off
			local paint={v=1,paint={op="p1",item="rose",day="19675",rev=3,seq=3}}
			local h,db,c=fresh()
			local armed=rejoin(h,db,c,{coachMask=hi,onboardArm="order4",nest=untucked,gifts=paint})
			assert(not Teach.has(armed.state.teachMask,"tuckWaived"),"order4's tuck is never waived by the reload")
			local n,ndb,nc=fresh()
			local plain=rejoin(n,ndb,nc,{coachMask=hi,nest=untucked,gifts=paint})
			assert(Teach.has(plain.state.teachMask,"tuckWaived"),"no arm, order3 off: today's rule (the gift waives the tuck)")
			-- code review: only order4 keeps order3's rules; an order3 save with order3 off reads as the base order
			local o,odb,oc=fresh()
			local order3=rejoin(o,odb,oc,{coachMask=hi,onboardArm="order3",nest=untucked,gifts=paint})
			assert(Teach.has(order3.state.teachMask,"tuckWaived"),"an order3 arm, order3 off: today's rule")
			Onboard.inject({flags={OnboardingV3=true},studio=true})
		end)

		test("Guard Ladder4: hi, tuck, tour, stamp, allset; order3 and the base order unchanged",function()
			assert(table.concat(Guard.Ladder4,",")=="hi,tuck,tour,stamp,allset"and table.concat(Guard.Ladder3,",")=="hi,tour,tuck,stamp,allset")
			local c4,c3,base={nest=true,order3=true,order4=true},{nest=true,order3=true},{nest=true}
			local hello=save({coachMask=hi,nest=untucked})
			assert(Guard.step(save({nest=untucked}),c4)=="hi")
			assert(Guard.step(hello,c4)=="tuck"and Guard.step(hello,c3)=="tour"and Guard.step(hello,base)=="tuck")
			local tucked=save({coachMask=hi,nest={at=1,n=0,tucked=true,pet="pip"}})
			assert(Guard.step(tucked,c4)=="tour"and Guard.step(tucked,c3)=="tour")
			local toured=save({coachMask=hi,nest={at=1,n=0,tucked=true,pet="pip"},teachMask=Teach.with(0,"deckTour")})
			assert(Guard.step(toured,c4)=="stamp")
			local stamped=copy(toured);stamped.stamps=1
			assert(Guard.step(stamped,c4)=="allset")
			assert(Guard.step(hello,{nest=true,order4=true})=="tuck","order4 without order3: the base ladder")
		end)
		test("Guard: order4's tuck clock waits for the Outfit (given, or none can come); order3's counts as before",function()
			local hello=save({coachMask=hi,nest=untucked})
			local g=Guard.new()
			local out=run(g,hello,{nest=true,order3=true,order4=true,outfitWaiting=true},Guard.TuckAfter+60)
			assert(not out.waive and g.tuckFor==0,"the walk, crank and reveal never count")
			out=run(g,hello,{nest=true,order3=true,order4=true,outfitWaiting=false},Guard.TuckAfter-1)
			assert(not out.waive)
			out=run(g,hello,{nest=true,order3=true,order4=true,outfitWaiting=false},1)
			assert(out.waive,"TuckAfter s once the Outfit is behind")
			-- order3 at its tuck step: outfitWaiting is never read
			local toured=save({coachMask=hi,nest=untucked,teachMask=Teach.with(0,"deckTour")})
			local g3=Guard.new()
			out=run(g3,toured,{nest=true,order3=true,outfitWaiting=true},Guard.TuckAfter)
			assert(out.waive,"order3's clock as before")
			-- code review: the pause is capped; a gift that never comes stops holding it after OutfitWaitMax s on the step
			local gc=Guard.new()
			out=run(gc,hello,{nest=true,order3=true,order4=true,outfitWaiting=true},Guard.OutfitWaitMax-1)
			assert(not out.waive and gc.tuckFor==0)
			out=run(gc,hello,{nest=true,order3=true,order4=true,outfitWaiting=true},Guard.TuckAfter+1)
			assert(out.waive and gc.tuckFor>=Guard.TuckAfter,"counts anyway past the cap")
		end)
		test("guardContext: order3 and order4 from the save, outfitWaiting only for order4",function()
			local h=fresh()
			local ctx=H.guardContext(h,{coach=0,teach=0})
			assert(ctx.order3==true and ctx.order4==false and ctx.outfitWaiting==nil and ctx.coach==0)
			h.state.onboardArm="order4"
			ctx=H.guardContext(h,{coach=hi,teach=0,parked=0})
			assert(ctx.order3==true and ctx.order4==true and type(ctx.outfitWaiting)=="boolean"and ctx.parked==0)
			Onboard.inject({flags={OnboardingV3=true},studio=true,order3=false})
			ctx=H.guardContext(h,{})
			assert(ctx.order3==false and ctx.order4==false,"order3 off: the base order")
			Onboard.inject({flags={OnboardingV3=true},studio=true})
		end)

		test("OnboardConfig: /onboard order4 on|off|clear; the share through accept; 0 until loaded and with Things off",function()
			assert(Config.parse("/onboard order4 on").value==true and Config.parse("/onboard order4 off").value==false)
			local clear=Config.parse("/onboard order4 clear");assert(clear.features[1]=="order4"and clear.value==nil)
			assert(not table.find(Config.parse("/onboard all on").features,"order4"),"all never includes the split")
			assert(table.find(Config.Features,"order4")and Config.Features[#Config.Features]=="order4")
			local function snapshot(values)
				local s={values=values,listeners={}}
				function s:GetValue(key)return s.values[key]end
				function s:Refresh()end
				s.UpdateAvailable={Connect=function(_,fn)table.insert(s.listeners,fn)end}
				return s
			end
			local function rig(values,things)
				local r={attr={},held={},shares={},things=things~=false}
				r.config=Config.new({service=function()return{GetConfigAsync=function()return snapshot(values)end}end,now=function()return 0 end,
					ceiling=function()return true end,hold=function(feature,value)r.held[feature]=value end,
					set=function(name,value)r.attr[name]=value end,share=function(value)table.insert(r.shares,value)end,
					things=function()return r.things end,watch=function()end,wait=function()end,
					spawn=function(fn)local good,e=coroutine.resume(coroutine.create(fn));assert(good,e)end,warn=function()end})
				return r
			end
			local r=rig({onboard_order4=.25})
			r.config.start()
			assert(r.attr.Onboard_order4==.25 and r.shares[#r.shares]==.25,"the config's share: "..tostring(r.attr.Onboard_order4))
			assert(r.config.command("/onboard order4 on")and r.attr.Onboard_order4==1 and r.shares[#r.shares]==1)
			assert(r.config.command("/onboard order4 off")and r.attr.Onboard_order4==0)
			assert(r.config.command("/onboard order4 clear")and r.attr.Onboard_order4==.25)
			local pct=rig({onboard_order4=50});pct.config.start();assert(pct.attr.Onboard_order4==.5)
			local junk=rig({onboard_order4="half"});junk.config.start();assert(junk.attr.Onboard_order4==.5,"a string is dropped: the default")
			local none=rig({});none.config.start()
			assert(none.shares[1]==0,"before the config loads: 0 (no pick from the default)")
			assert(Config.DefaultShare==.5 and none.attr.Onboard_order4==.5,"L1: no key, once loaded: 0.5")
			local no=rig({onboard_order4=false});no.config.start();assert(no.attr.Onboard_order4==0,"an explicit false: 0 (everyone order3), as before")
			local fail=rig({});fail.config=Config.new({service=function()error("down")end,now=function()return 0 end,ceiling=function()return true end,
				hold=function()end,set=function(name,value)fail.attr[name]=value end,share=function(value)table.insert(fail.shares,value)end,
				things=function()return true end,watch=function()end,wait=function()error("stop")end,
				spawn=function(fn)pcall(fn)end,warn=function()end})
			fail.config.start();assert(fail.attr.Onboard_order4==0,"never loaded: 0, never the default")
			local off=rig({onboard_order4=1},false);off.config.start();assert(off.attr.Onboard_order4==0,"Things off: 0")
		end)

		test("the funnel: v4Arm per save; the Favourite's beats checked against a fixed list",function()
			assert(FirstSession.v4Arm({onboardArm="order4"})=="order4"and FirstSession.v4Arm({onboardArm="order3"})=="order3")
			-- code review: no arm saved falls back to the old global read (order3 on: "order3"; off: "base")
			assert(FirstSession.v4Arm({})=="order3"and FirstSession.v4Arm(nil)=="order3"and FirstSession.v4Arm({onboardArm="x"})=="order3")
			Onboard.inject({flags={OnboardingV3=true},studio=true,order3=false})
			assert(FirstSession.v4Arm({})=="base"and FirstSession.v4Arm(nil)=="base"and FirstSession.v4Arm({onboardArm="order4"})=="order4")
			Onboard.inject({flags={OnboardingV3=true},studio=true})
			assert(FirstSession.V4Beats.FavShown and FirstSession.V4Beats.FavResult)
			local hook,detail=Onboard.beatParts("FavResult:PermissionDenied");assert(hook=="FavResult"and detail=="PermissionDenied")
			assert(Onboard.beatParts("FavResult:Robux")==nil and Onboard.route("FavResult:Robux")==nil,"an unknown result is refused")
			assert(Onboard.beatParts("FavShown")=="FavShown"and Onboard.route("FavShown")=="beat")
			for name in pairs(Onboard.FavResults)do assert(Onboard.route("FavResult:"..name)=="beat")end
		end)
	end)
	Onboard.inject(nil)
	Onboard.setShare(0)
	assert(ok,problem)
	return {passed=#cases,cases=cases}
end
