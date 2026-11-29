-- Onboarding guardrails (artifacts/qa-2026-11-29-beta52/ONBOARDING-GUARDRAILS.md; Spencer: "we need to make sure there's
-- safe guardrails for onboarding non completion etc, no soft blocking"), the server half: the Welcome round's failsafe
-- clock (Skip at 120 s, the Bear at 240 s, focus or not), the tuck waiver (two parked leads or 5 minutes of play), the
-- watchdog (20 minutes with no step advanced, the third session stuck on one step), reconciliation from save shapes at
-- load, Skip the tips' bits, the welcome gift owed paid once when the course is ended, and the quick leave's one write.
-- Isolated adapters only.
-- Offline: scripts/run_dash_server_specs.py. Studio: require(ServerScriptService.Server.ZZSpecs.OnboardGuard)(Server).
return function(server)
	local H=require(server.HatchProgress)
	local Welcome=require(server.WelcomeState)
	local Guard=require(server.OnboardGuard)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Teach=require(Shared.TeachMarks)
	local Coach=require(Shared.CoachMarks)
	local Gifts=require(Shared.GiftEggs)
	local Gift=require(Shared.WelcomeGift)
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
	-- A brand-new save with the Bear, owed the gift chain and the welcome gift, acked.
	local function fresh()
		fixtures+=1
		local db,c={},{now=1700000000,serial=0,writes=0,prefix="og"..fixtures.."op"}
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
	-- A course save as the guard reads it (pure). `false` stands for a field the save does not have.
	local function save(over)
		local s={inventoryMask=1,gifts={v=1},welcomeGift=0,totalWins=0,stats={rounds=0},coachMask=0}
		for k,v in pairs(over or {})do s[k]=v end
		return s
	end
	local hi=Coach.with(0,"needHi")
	local untucked={at=1700000000,n=0,tucked=false,pet="pip"}
	local function run(tracker,state,ctx,seconds,playing)
		local out={}
		for _=1,seconds do
			local a=tracker:tick(1,state,ctx,if playing==nil then true else playing)
			if a then for k,v in pairs(a)do out[k]=v end end
		end
		return out
	end
	local ok,problem=pcall(function()
		Onboard.inject({flags={OnboardingV3=true},studio=true})

		test("the Welcome failsafe: the round's own clock runs unfocused; Skip at 120 s, the Bear due at 240 s, once in flight",function()
			assert(Welcome.SkipFailsafe==120 and Welcome.GrantFailsafe==240)
			local s=Welcome.new(4)
			for _=1,2*119 do s:step(.5,false,true)end
			assert(not s:canSkip(4)and s.activeSeconds==0,"a window never active: no normal skip clock")
			s:step(.5,false,true);s:step(.5,false,true)
			assert(s:canSkip(4)and not s:canSkip(5),"120 s of round time: Skip is ready, focus or not")
			assert(s:snapshot().skipReady and s:snapshot().roundSeconds>=120)
			assert(not s:failsafeDue())
			for _=1,2*120 do s:step(.5,false,true)end
			assert(s:failsafeDue(),"240 s: the host grants the Bear")
			assert(s:requestGrant("charge",4)and not s:failsafeDue(),"a grant in flight is never asked twice")
			s:grantRejected();assert(s:failsafeDue(),"a refused grant may be asked again (the host spaces its tries)")
			-- the round paused (closing, a menu: not live) does not count; an old caller (no `live`) reads `active`
			local p=Welcome.new(1)
			for _=1,600 do p:step(.5,false,false)end
			assert(p.roundSeconds==0 and not p:canSkip(1)and not p:failsafeDue())
			local q=Welcome.new(1);for _=1,6 do q:step(.5,true)end
			assert(q.roundSeconds==3 and q:canSkip(1),"active time counts on both clocks")
			s:destroy();assert(not s:failsafeDue()and not s:canSkip(4))
		end)

		test("the tuck waiver: TuckParks parked leads or TuckAfter s of focused play on the tuck step; the gifts and All set go on",function()
			assert(Guard.TuckParks==2 and Guard.TuckAfter==300)
			local state=save({coachMask=hi,nest=untucked})
			local ctx={nest=true}
			assert(Guard.step(state,ctx)=="tuck")
			assert(not Gifts.due(state,"paint","19675",{nest=true}),"the Paint gift waits on the tuck")
			assert(select(2,Gift.due(save({coachMask=hi,nest=untucked,teachMask=Teach.with(0,"deckTour")}),true))=="NotDone")
			local g=Guard.new()
			local early=run(g,state,ctx,299)
			assert(not early.waive,"not before 5 minutes")
			assert(not run(g,state,ctx,600,false).waive,"alt-tabbed away: the clock stops")
			assert(run(g,state,ctx,1).waive,"5 minutes of play")
			assert(not run(g,state,ctx,5).waive,"once a session")
			-- parked leads: counted only on the tuck step
			local p=Guard.new()
			p:parked(save({nest=untucked}),ctx);p:parked(save({nest=untucked}),ctx)
			assert(p.parks==0,"before Pet the Bear a park is not the tuck's")
			p:parked(state,ctx);assert(not run(p,state,ctx,1).waive,"one park: not yet")
			p:parked(state,ctx);assert(run(p,state,ctx,1).waive,"two parked leads")
			-- the waiver saved: tucked for the gift chain, the welcome gift and the guard; the nest itself untouched
			local waived=save({coachMask=hi,nest=untucked,teachMask=Teach.with(0,"tuckWaived")})
			assert(Teach.tucked(waived)and Gifts.due(waived,"paint","19675",{nest=true}),"the Paint gift is due")
			assert(Gifts.due(state,"paint","19675",{nest=true,teach=Teach.with(0,"tuckWaived")}),"queued on the board counts too")
			assert(Gift.due(save({coachMask=hi,nest=untucked,teachMask=Teach.with(Teach.with(0,"tuckWaived"),"deckTour")}),true),"the welcome gift")
			assert(Guard.step(waived,ctx)=="tour"and waived.nest.tucked==false)
			assert(not Teach.validId("tuckWaived")and Teach.parse("tuckWaived")==nil,"the client can never ask for it")
			-- the nest off in this world: no tuck step at all
			assert(Guard.step(save({coachMask=hi}),{nest=false})=="tour")
			-- the egg never landed (no nest record): still the tuck step, so the 5 minutes still free it
			assert(Guard.step(save({coachMask=hi}),ctx)=="tuck")
		end)

		test("the watchdog: StallAfter s of play with no step advanced ends the course; any step advanced starts it again",function()
			assert(Guard.StallAfter==1200)
			local ctx={nest=true}
			local stuck=save({coachMask=0})
			local g=Guard.new()
			assert(not run(g,stuck,ctx,1199).graduate)
			assert(not run(g,stuck,ctx,3000,false).graduate,"focus away: never")
			-- a step advanced (Pet the Bear) resets the idle clock
			local moved=save({coachMask=hi,nest={at=1,n=0,tucked=true,pet="pip"}})
			assert(not run(g,moved,ctx,1).graduate and g.idle==0)
			assert(not run(g,moved,ctx,1198).graduate)
			local out=run(g,moved,ctx,2)
			assert(out.graduate=="idle","20 minutes on one step")
			assert(g:tick(1,moved,ctx,true)==nil,"ended: nothing more this session")
			local bits=Guard.endBits()
			assert(Teach.has(bits,"done")and Teach.has(bits,"needs")and Teach.has(bits,"tuckWaived"))
			-- graduated, a veteran, an older save (not owed), no pet: the course is closed, nothing runs
			for _,closed in ipairs({save({teachMask=Teach.with(0,"done")}),save({totalWins=Coach.VeteranWins}),
				save({gifts=false,welcomeGift=false}),save({inventoryMask=0})})do
				assert(not Guard.open(closed,ctx)and Guard.new():tick(1,closed,ctx,true)==nil)
			end
			-- owed only the welcome gift (the chain switch was off at the Bear): still in the course
			assert(Guard.open(save({gifts=false}),ctx))
		end)

		test("stuck sessions: StallMinimum s on a step marks the session (teachParked); the StallSessions-th one ends it at join",function()
			local ctx={nest=true}
			local state=save({coachMask=0})
			local g=Guard.new()
			assert(not run(g,state,ctx,59).stall)
			assert(run(g,state,ctx,1).stall=="hi","a minute on Pet the Bear")
			assert(not run(g,state,ctx,120).stall,"once a session")
			local one=Teach.stallBit(0,"hi")
			local two=Teach.stallBit(one,"hi")
			assert(one>0 and two>0 and one~=two and Teach.stallBit(one+two,"hi")==0)
			assert(Teach.stallCount(one+two,"hi")==2 and Teach.stallCount(one+two,"tuck")==0)
			for step,slot in pairs(Teach.Stalls)do
				assert(2*slot+1<=30,step)
				for _,lesson in pairs(Teach.Parkable)do assert(lesson~=slot,"its own slots")end
			end
			assert(not(Guard.new():tick(1,save({teachParked=one}),ctx,true)or {}).graduate,"the second session: not yet")
			local third=Guard.new():tick(1,save({teachParked=one+two}),ctx,true)
			assert(third and third.graduate=="sessions","the third session on one step ends the course at join")
			-- bits queued on the board count; another step's marks do not
			assert((Guard.new():tick(1,save(),{nest=true,parked=one+two},true)or {}).graduate=="sessions")
			local tuckMarks=Teach.stallBit(0,"tuck")+Teach.stallBit(Teach.stallBit(0,"tuck"),"tuck")
			assert(not(Guard.new():tick(1,save({teachParked=tuckMarks}),ctx,true)or {}).graduate)
		end)

		test("reconciliation from save shapes at load: rounds or wins -> the tour; a Paint or Outfit gift -> the tuck; the gift paid -> All set",function()
			local function backfilled(over)local s=save(over);Teach.backfill(s);return Teach.mask(s.teachMask)end
			local none=backfilled({coachMask=hi,nest=untucked})
			assert(not Teach.has(none,"tuckWaived")and not Teach.has(none,"deckTour")and not Teach.has(none,"needs"),"nothing done: nothing skipped")
			assert(Teach.has(backfilled({stats={rounds=1}}),"deckTour"),"a round played: the tour is seen")
			assert(Teach.has(backfilled({totalWins=1}),"deckTour"),"a round won: the tour is seen")
			local past=backfilled({nest=untucked,gifts={v=1,paint={op="p1",item="rose",day="19675",rev=3,seq=3}}})
			assert(Teach.has(past,"tuckWaived"),"the Paint gift came: the tuck is behind the save, whatever the nest says")
			assert(Teach.has(backfilled({gifts={v=1,outfit={op="o1",item="beanie",day="19675",rev=3,seq=3,pet="pip"}}}),"tuckWaived"))
			assert(Teach.has(backfilled({welcomeGift=5}),"needs"),"the welcome gift paid: All set was reached")
			assert(not Teach.has(backfilled({welcomeGift=0}),"needs"),"owed is not paid")
			-- through a real load: a save whose gift came but whose nest was reset rejoins with the tuck behind it
			local h,db,c=fresh()
			local again=rejoin(h,db,c,{nest=untucked,gifts={v=1,paint={op="p1",item="rose",day="19675",rev=3,seq=3}}})
			assert(Teach.has(again.state.teachMask,"tuckWaived")and again.state.nest.tucked==false,"the bit, never the nest")
			assert(Guard.step(again.state,{nest=true})~="tuck","no finished step repeats")
		end)

		test("Skip the tips and the watchdog's write: done, needs and the tuck in one coach write, kept across a quick leave and a load",function()
			local h,db,c=fresh()
			local writes=c.writes
			-- the leave path's flush: everything queued in one write (Hatching.coachMark), before the final drain
			assert(H.coachMark(h,hi,Guard.endBits(),Teach.stallBit(0,"tuck")))
			assert(c.writes==writes+1,"one write")
			local again=rejoin(h,db,c)
			assert(Teach.has(again.state.teachMask,"done")and Teach.has(again.state.teachMask,"tuckWaived")and Coach.has(again.state.coachMask,"needHi"))
			assert(Teach.stallCount(again.state.teachParked,"tuck")==1,"the stuck mark too")
			assert(not Guard.open(again.state,{nest=true}),"the course is over: nothing repeats")
		end)

		test("the welcome gift when the course is ended: paid once without the three facts, only on a graduated save; its bits saved with it",function()
			local s=save({coachMask=0})
			assert(select(2,Gift.due(s,true,nil,nil,true))=="NotDone","not graduated: `ended` alone never pays")
			assert(Gift.due(s,true,nil,Teach.doneBits(),true),"graduated (queued): paid")
			assert(Gift.due(save({teachMask=Teach.doneBits()}),true,nil,nil,true),"graduated (saved): paid")
			assert(select(2,Gift.due(save({teachMask=Teach.doneBits(),welcomeGift=5}),true,nil,nil,true))=="AlreadyGranted")
			assert(select(2,Gift.due(save({teachMask=Teach.doneBits(),welcomeGift=false}),true,nil,nil,true))=="NotOwed")
			assert(select(2,Gift.due(save({teachMask=Teach.doneBits(),totalWins=Coach.VeteranWins}),true,nil,nil,true))=="Veteran")
			-- the save path: the watchdog's ask carries the queued end bits; they are saved in the gift's own write
			local h,db,c=fresh()
			local wallet=h.state.nectar
			local refused,why=H.welcomeGift(h,{nest=true,mask=0,teach=0,ended=true})
			assert(not refused and why=="NotDone","no `done` yet: nothing")
			local paid=H.welcomeGift(h,{nest=true,mask=hi,teach=Guard.endBits(),ended=true})
			assert(paid and h.state.welcomeGift==Gift.Bonus and h.state.nectar==wallet+Gift.Bonus)
			assert(Teach.has(h.state.teachMask,"done")and Teach.has(h.state.teachMask,"tuckWaived")and Coach.has(h.state.coachMask,"needHi"),
				"the bits it was paid on are in the same write (a quick leave loses nothing)")
			local twice,reason=H.welcomeGift(h,{nest=true,ended=true})
			assert(twice and reason=="AlreadyGranted"and h.state.nectar==wallet+Gift.Bonus,"once")
			local again=rejoin(h,db,c)
			assert(Teach.has(again.state.teachMask,"done")and again.state.welcomeGift==Gift.Bonus)
			-- the normal card's ask saves its queued tour latch too
			local n,ndb,nc=fresh()
			local ready=rejoin(n,ndb,nc,{coachMask=hi,nest={at=nc.now,n=0,tucked=true,pet="pip"}})
			assert(H.welcomeGift(ready,{nest=true,mask=0,teach=Teach.with(0,"deckTour")}))
			assert(Teach.has(ready.state.teachMask,"deckTour")and Teach.has(ndb.player_1.hatching.teachMask,"deckTour"),"the tour it read is saved")
		end)
	end)
	Onboard.inject(nil)
	assert(ok,problem)
	return {passed=#cases,cases=cases}
end
