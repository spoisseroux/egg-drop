-- Retention slice 3 (artifacts/retention-2026-12-03/SLICE3-BRIEF.md, SLICE3-PLAN.md and its architect review): the
-- client halves, fake deps only.
--   R3 (Onboard `petfirst`): "Pet me!" closes only when the petting is paid (the mask first; the escape after three
--      back-outs); the re-ask rhythm and chirp gains; PetVisit's beats and back-outs
--   R4 (Onboard `gifthere`): the first gift's hop (GiftHop's timeline and controller, GiftChain's hopping step: only its
--      own answer, Near a success, a stale or busy hop never opens the shop, a refusal leads); "Egg time!" (`pull`: after
--      the hold and the free gifts, the course finished, once per save, its run, the machine, the latches)
--   the switches: default ON since L1 (SLICE-H-PLAN; Onboard.Defaults), and with both off every rule reads as before
--   TeachMarks bits 23 and 24 (eggTime, eggTimeParked)
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.Retention3)(PlayerScripts.Client).
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Needs=require(client.BearNeeds)
	local Visit=require(client.PetVisit)
	local Chain=require(client.GiftChain)
	local Hop=require(client.GiftHop)
	local Run=require(client.GiftBearRun)
	local Bubble=require(client.GiftBubble)
	local Onboard=require(Shared.Onboard)
	local Teach=require(Shared.TeachMarks)
	local Coach=require(Shared.CoachMarks)
	local Summon=require(Shared.MachineSummon)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b)return math.abs(a-b)<1e-6 end

	-- ── R3 ──────────────────────────────────────────────────────────────────────────────────────────────────────────
	test("R3: needHi closes only when paid with petFirst; the mask first; the escape's old rule; off: as before",function()
		local function closed(state,live)return Needs.closed("needHi",Needs.facts(state,live))end
		assert(not closed({},{petFirst=true,saidHi=true}),"a greeting alone no longer closes it")
		assert(closed({lastPetAward={id="a"}},{petFirst=true}),"the saved award closes it")
		assert(closed({},{petFirst=true,petPaid=true}),"a Saved receipt closes it")
		assert(closed({coachMask=Coach.with(0,"needHi")},{petFirst=true}),"a returning save's saved bit (the mask first)")
		assert(closed({},{petFirst=true,hiEscape=true,saidHi=true})and not closed({},{petFirst=true,hiEscape=true}),"the escape: saidHi again")
		assert(closed({},{saidHi=true})and not closed({},{}),"petfirst off: saidHi closes it, as before")
	end)
	test("R3: the re-ask: 2 s, then 6 s from the third back-out; chirps 1, .7, .5, .5",function()
		assert(Needs.hiReaskAfter(0)==2 and Needs.hiReaskAfter(1)==2 and Needs.hiReaskAfter(2)==2)
		assert(Needs.hiReaskAfter(3)==6 and Needs.hiReaskAfter(4)==6)
		assert(near(Needs.hiChirpGain(1),1)and near(Needs.hiChirpGain(2),.7)and near(Needs.hiChirpGain(3),.5)and near(Needs.hiChirpGain(9),.5))
		assert(Needs.HiReask.escape==3)
	end)
	test("R3: PetVisit: PetOpened once; an untouched close is a back-out; a touched one waits 6 s for the save",function()
		assert(Visit.outcome({paid=true})=="paid"and Visit.outcome({touched=true,closedAt=0,now=5.9})=="wait")
		assert(Visit.outcome({touched=true,closedAt=0,now=Visit.Wait})=="backout"and Visit.outcome({closedAt=0,now=0})=="backout")
		local v=Visit.new()
		local beats=v:step(0,true,false,false);assert(#beats==1 and beats[1]=="PetOpened")
		beats=v:step(1,false,false,false);assert(#beats==1 and beats[1]=="PetBackedOut"and v.backouts==1 and v.lastBackoutAt==1)
		assert(#v:step(2,true,false,false)==0,"PetOpened once a session")
		assert(#v:step(3,false,false,false)==0 and v.backouts==2,"a second back-out counts, no second beat")
		-- touched, then the receipt lands inside the wait: no back-out
		v:step(4,true,false,true);v:step(5,false,false,true)
		assert(v:waiting()and v.backouts==2)
		v:step(7,false,true,true);assert(not v:waiting()and v.backouts==2,"paid in time")
		-- touched, never paid: a back-out after Wait
		local w=Visit.new();w:step(0,true,false,true);w:step(1,false,false,true)
		w:step(1+Visit.Wait-.1,false,false,true);assert(w.backouts==0)
		local late=w:step(1+Visit.Wait,false,false,true);assert(w.backouts==1 and late[1]=="PetBackedOut")
		-- closed paid: nothing pending
		local p=Visit.new();p:step(0,true,false,true);p:step(1,false,true,true);assert(not p:waiting()and p.backouts==0)
	end)

	-- ── The switches and the teach bits ──────────────────────────────────────────────────────────────────────────────
	-- Slice N1 (artifacts/qa-2026-12-15-beta89/SLICE-N1-PLAN.md 2): gifthere ships OFF now (the Bear leads the first gift);
	-- an explicit true (config or override) still turns the hop on
	test("switches: petfirst defaults on since L1, gifthere off since slice N1; explicit values win, the ceiling",function()
		for _,feature in ipairs({"petfirst","gifthere"})do
			assert(table.find(Onboard.Features,feature)and Onboard.Attributes[feature]and Onboard.Keys[feature],feature)
			local default=feature=="petfirst"
			assert(Onboard.Defaults[feature]==default)
			assert(Onboard.resolve(nil,nil,true,feature)==default and Onboard.resolve("yes",nil,true,feature)==default,"missing or malformed: the default")
			assert(Onboard.resolve(false,nil,true,feature)==false and Onboard.resolve(nil,false,true,feature)==false,"explicit off: off, as before")
			assert(Onboard.resolve(true,nil,true,feature)==true and Onboard.resolve(true,false,true,feature)==false)
			assert(Onboard.resolve(nil,true,true,feature)==true and Onboard.resolve(true,true,false,feature)==false)
		end
		assert(Onboard.resolve(nil,nil,true,"gifts")==true and Onboard.resolve(nil,nil,true)==true,"the other parts still default on")
		assert(Onboard.Attributes.gifthere=="Onboard_giftHere"and Onboard.Attributes.petfirst=="Onboard_petfirst")
	end)
	test("TeachMarks: eggTime 23 and eggTimeParked 24, valid marks, latched after graduation (AfterDone), not in the course",function()
		assert(Teach.Bits.eggTime==23 and Teach.Bits.eggTimeParked==24)
		assert(Teach.validId("eggTime")and Teach.validId("eggTimeParked"))
		local r=Teach.parse("eggTime");assert(r and r.kind=="mark"and r.id=="eggTime")
		assert(Teach.AfterDone.eggTime and Teach.AfterDone.eggTimeParked and not Teach.AfterDone.dress)
		for _,list in ipairs({Teach.Course or {},Teach.Course3 or {}})do
			assert(not table.find(list,"eggTime")and not table.find(list,"eggTimeParked"),"graduation untouched")
		end
	end)

	-- ── R4: the pure rules ──────────────────────────────────────────────────────────────────────────────────────────
	local DONE=2^16
	local function pullState(o)
		o=o or {}
		local st={gifts={owed=true,granted={outfit=true}},teachMask=o.teachMask or DONE,nectar=o.stars or 500,stats={starsSpent=o.spent or 0,rounds=3},
			totalWins=0,toyUnlocks={},inventoryMask=1}
		if o.ready then st.gifts.ready=o.ready end
		return st
	end
	local function facts(state,live)
		live=live or {}
		local l={teach=live.teach~=false,giftHere=live.giftHere~=false,pullOn=live.pullOn~=false,order3=live.order3==true,teachMask=live.teachMask,startTeachMask=live.startTeachMask,park=true}
		return Chain.facts(state,l)
	end
	test("R4 pure: nearFor 24 only for the first gift with giftHere; hops; the sub; the bubble over the Bear until refused",function()
		local on,off={giftHere=true},{giftHere=false}
		assert(Chain.nearFor("outfit",on)==Summon.Range and Chain.nearFor("outfit",off)==Chain.Near and Chain.nearFor("toy",on)==Chain.Near)
		local a={step="outfit",gift="outfit",here=true,locked=true}
		assert(Chain.hops(a,on)and not Chain.hops(a,off)and not Chain.hops({step="toy",gift="toy"},on))
		assert(Chain.sub("outfit",on,a)=="onbGift.hereSub"and Chain.sub("outfit",off,a)=="onbGift.paintSub")
		assert(Chain.bubbleOptions(a).machine==false,"over the Bear (it may be off screen)")
		a.hopRefused=true
		assert(not Chain.hops(a,on)and Chain.sub("outfit",on,a)=="onbGift.paintSub"and Chain.bubbleOptions(a).machine==true,"refused: today's lead")
		assert(Chain.bubbleOptions({step="outfit",gift="outfit",locked=true}).machine==true,"giftHere off: over the machine, as before")
		assert(Chain.Stuck.hopping and not Chain.RunPhases.hopping,"the Bear's run stops while it hops; never stuck")
	end)
	test("R4 pure: pullDue: its gate (N1: pullOn), graduated, not done, Stars for the cheapest egg, none spent",function()
		local cheapest=Chain.cheapest()
		assert(Chain.pullDue(facts(pullState({stars=cheapest}))),"due")
		assert(not Chain.pullDue(facts(pullState({stars=cheapest-1}))),"too few Stars")
		assert(not Chain.pullDue(facts(pullState({spent=5}))),"Stars already spent")
		assert(not Chain.pullDue(facts(pullState({teachMask=0}))),"the course not finished")
		assert(not Chain.pullDue(facts(pullState({teachMask=DONE+2^23}))),"done (eggTime)")
		assert(Chain.pullDue(facts(pullState({teachMask=DONE+2^24}))),"parked once: offered again")
		assert(not Chain.pullDue(facts(pullState(),{pullOn=false})),"its gate off (gifts or corner)")
		assert(Chain.pullDue(facts(pullState(),{giftHere=false})),"slice N1: gifthere off, still due")
		assert(not Chain.pullDue(facts(pullState(),{teach=false})),"no course: never graduated here")
		assert(not Chain.pullDue(nil))
	end)
	test("R4 pure: next gives pull after the hold and after toy/snack; may exempts it; waitFor 3",function()
		assert(Chain.next(facts(pullState()))=="pull")
		assert(Chain.next(facts(pullState({ready="toy"})))=="toy"and Chain.next(facts(pullState({ready="snack"})))=="snack","the free gifts first")
		-- held (order3, the course not over): no pull, even with the Stars (never ahead of the hold)
		assert(Chain.next(facts(pullState({teachMask=0}),{order3=true}))~="pull")
		assert(Chain.next(facts(pullState(),{pullOn=false}))~="pull","off: never pull")
		local f=facts(pullState())
		assert(Chain.may({closed={},count=99,rest={}},"pull",0,f,true),"exempt from the count and the gap")
		assert(not Chain.may({closed={pull=true},count=0,rest={}},"pull",0,f,true),"closed this session")
		assert(Chain.waitFor("pull",f)==Chain.PullAfter and Chain.PullAfter==3)
		assert(facts(pullState(),{startTeachMask=2^24}).parkedBefore==true and facts(pullState({teachMask=DONE+2^24})).parkedBefore==false,
			"parked before: the session-start mask only, never the live one")
	end)
	test("R4 pure: the pull's bubble look and guide; the price chip's words",function()
		local o=Chain.bubbleOptions({step="pull",phase="invited",price=60})
		assert(o.machine==false and o.locked==false and o.price==60)
		o=Chain.bubbleOptions({step="pull",phase="here",price=60})
		assert(o.machine==true and o.price==nil)
		local g=Chain.guideWant({step="pull",phase="invited",lead=true},false)
		assert(g.glow and g.trail)
		g=Chain.guideWant({step="pull",phase="invited"},false);assert(not g.glow and not g.trail,"no glow before the run")
		g=Chain.guideWant({step="pull",phase="here",lead=true},true);assert(g.glow and not g.trail)
		assert(Bubble.priceText({price=60})~=nil and string.find(Bubble.priceText({price=60}),"60")and Bubble.priceText({})==nil and Bubble.priceText(nil)==nil)
	end)
	test("R4 pure: the pull's run leads from anywhere; the first gift's run keeps the plaza test",function()
		local c={want=true,root=Vector3.new(500,0,500),hub=Vector3.new(0,0,0),pet=Vector3.new(400,0,400),spot=Vector3.new(0,0,10)}
		assert(not Run.wanted(c),"out of the plaza: no run")
		c.anywhere=true;assert(Run.wanted(c),"anywhere: a run")
		c.busy=true;assert(not Run.wanted(c))
	end)

	-- ── R4: GiftHop ─────────────────────────────────────────────────────────────────────────────────────────────────
	test("GiftHop pure: the white, the ring, Reduced Motion",function()
		local T=Hop.T
		assert(Hop.white(0)==0 and Hop.white(T.squash)==0 and near(Hop.white(T.peak),T.white)and near(Hop.white(T.ask),T.white),"fixes review 1: 85% by .5, held through the ask")
		assert(near(Hop.white(1.5,nil),T.white),"held under the white until the land")
		assert(near(Hop.white(T.dip,T.dip),T.white)and near(Hop.white(T.clear,T.dip),0),"clears over .3 s from the land")
		assert(near(Hop.white(T.squash+T.fade,nil,true),T.white)and near(Hop.white(1+T.fade,1,true),0),"Reduced: a .2 s fade in and out")
		local r=Hop.ring(T.squash);assert(r.phase=="close"and near(r.radius,Hop.RingStuds.wide)and r.fade==0,"fix 5: 6 studs")
		r=Hop.ring(T.peak);assert(r.phase=="close"and near(r.radius,Hop.RingStuds.tight),"closed to 1 stud at the peak")
		r=Hop.ring(T.dip);assert(r.phase=="close"and near(r.radius,Hop.RingStuds.tight),"held tight until the land")
		assert(near(Hop.ringScale(40,1000,500,58),40),"room: the projection's scale")
		assert(near(Hop.ringScale(100,400,300,58)*Hop.RingStuds.wide,140),"fixes review 2: a phone: 6 studs at most 35% of the height")
		assert(near(Hop.ringScale(100,400,150,58)*Hop.RingStuds.wide,150-58-Hop.SparkleReach),"never above the top bar (the diamond's tip)")
		assert(near(Hop.ringScale(100,400,120,58)*Hop.RingStuds.wide,Hop.TightPx),"near the top: the tight ring's 48 px floor")
		assert(math.abs(Hop.SparkleReach-17.31)<.01,"the tip of a 28 px diamond with 6 px corners")
		assert(near(Hop.ringScale(100,400,10,58)*Hop.RingStuds.wide,Hop.TightPx),"a floor when the player is at the top")
		r=Hop.ring(T.dip+.1,T.dip);assert(r.phase=="open"and r.radius>Hop.RingStuds.tight and r.fade==0,"opens at the landing, solid first")
		r=Hop.ring(T.dip+T.open*.75,T.dip);assert(r.phase=="open"and near(r.fade,.5),"fading over the second half")
		assert(Hop.ring(T.dip+T.open,T.dip)==nil and Hop.ring(.1)==nil and Hop.ring(.5,nil,true)==nil,"none after, before, or reduced")
		assert(T.ring==12 and Hop.Sparkle==28 and T.open==.45 and T.shop==1.5 and T.nudge==.8 and T.hold==1.2)
		-- Fable follow-ups (c): no gold blob when tight
		assert(near(Hop.ring(T.squash).size,28)and near(Hop.ring(T.peak).size,16)and near(Hop.ring(T.dip).size,16),"28 px wide, 16 px tight")
		assert(near(Hop.ring(T.dip,T.dip).size,16)and near(Hop.ring(T.dip+.075,T.dip).size,22)and near(Hop.ring(T.dip+.2,T.dip).size,28),"grows back over .15 s")
		assert(near(Hop.ringPx(Hop.RingStuds.tight,8),48)and near(Hop.ringPx(Hop.RingStuds.tight,40),48),"tight: 48 px at any scale")
		assert(near(Hop.ringPx(Hop.RingStuds.wide,15),90)and near(Hop.ringPx(3.5,15),69),"wide: the scaled 6 studs; straight between")
		assert(near(Hop.ringPx(Hop.RingStuds.wide,4.7),48),"a tiny scale: never under 48")
		local at,per=Hop.readAnchor(function()return Vector2.new(300,200),22 end)
		assert(at==Vector2.new(300,200)and per==22,"both returns reach draw (the ring follows the character)")
		assert(Hop.readAnchor(nil)==nil and Hop.readAnchor(function()return nil end)==nil and Hop.readAnchor(function()error("x")end)==nil
			and Hop.readAnchor(function()return Vector2.new(1,1),0 end)==nil,"none, off screen, an error, a zero scale")
	end)
	test("GiftHop pure: next: the poof at .35, the ask at .52, land on moved and arrived (or the hold's end), shop .5 s after, fallback",function()
		local T=Hop.T
		assert(Hop.next({t=.3,asked=false})=="wait"and Hop.next({t=T.squash,asked=false})=="sound")
		assert(Hop.next({t=.45,sounded=true,asked=false})=="wait"and Hop.next({t=T.ask,sounded=true,asked=false})=="ask","the ask under the peak white")
		assert(Hop.next({t=.5,sounded=true,asked=true,answer="moved",arrived=true})=="wait","never before the dip")
		assert(Hop.next({t=T.dip,sounded=true,asked=true,answer="moved",arrived=true})=="land")
		assert(Hop.next({t=1,sounded=true,asked=true,answer="moved",arrived=false})=="wait","the move replicating: held")
		assert(Hop.next({t=T.dip+T.hold,sounded=true,asked=true,answer="moved",arrived=false})=="land","the server said moved: land at the hold's end")
		assert(Hop.next({t=T.dip+T.hold,sounded=true,asked=true})=="fallback"and Hop.next({t=.4,sounded=true,asked=true,answer="refused"})=="fallback")
		assert(Hop.next({t=T.nudge-.01,sounded=true,asked=true,answer="moved",landAt=T.dip})=="wait"and Hop.next({t=T.nudge,sounded=true,asked=true,answer="moved",landAt=T.dip})=="nudge","fix 4: the dial at .8")
		assert(Hop.next({t=T.shop-.01,sounded=true,asked=true,answer="moved",landAt=T.dip,nudged=true})=="wait"and Hop.next({t=T.shop,sounded=true,asked=true,answer="moved",landAt=T.dip,nudged=true})=="shop","the shop at 1.5")
	end)
	local function hopRig()
		local r={now=0,sent={},lands=0,nudges=0,starts=0,arrived=true,results={},hidden=false,hides=0,covered=false}
		r.hop=Hop.new({clock=function()return r.now end,send=function(id)table.insert(r.sent,id)end,arrived=function()return r.arrived end,
			start=function()r.starts+=1 end,land=function()r.lands+=1 end,nudge=function()r.nudges+=1 end,
			hidePrompt=function(on)r.hidden=on;if on then r.hides+=1 end end,covered=function()return r.covered end,
			id=function()return "hop-"..tostring(#r.sent+1)end})
		function r.run(seconds)local t=0;while t<seconds-1e-9 do r.now+=.05;t+=.05;r.hop:step(r.now)end end
		return r
	end
	test("GiftHop controller: only its own answer; Near is a success; done(true) at 1.5 s; a refusal falls back",function()
		local r=hopRig()
		assert(r.hop:start(function(ok)table.insert(r.results,ok)end)and r.starts==1)
		assert(r.hidden and r.hides==1,"fix 4: the prompt plate off from the tap")
		assert(not r.hop:start(function()end),"one at a time")
		r.run(.4);assert(#r.sent==0,"not at .35 (the poof only)")
		r.run(.15);assert(#r.sent==1,"the ask at .52")
		local id=r.sent[1]
		assert(not r.hop:answer({moved=true}),"a buy's reply never counts")
		assert(not r.hop:answer({moved=true,hop="other"}),"another id")
		assert(r.hop:answer({moved=false,reason="Near",hop=id}),"Near: a success")
		r.run(.1);assert(r.lands==1 and r.nudges==0,"the land at .62")
		r.run(.2);assert(r.nudges==1,"fix 4: the dial at .8")
		r.run(.6);assert(#r.results==0 and r.nudges==1,"not before 1.5 s, one nudge")
		r.run(.1);assert(r.results[1]==true and not r.hop:running(),"done(true) at 1.5 s")
		assert(r.hidden,"landed: the plate stays off until the shop covers it")
		r.run(.5);assert(r.hidden);r.covered=true;r.run(.05);assert(not r.hidden,"covered: let go")
		local c=hopRig();c.hop:start(function()end);c.run(.55);c.hop:answer({moved=true,hop=c.sent[1]});c.run(1.0)
		assert(not c.hop:running()and c.hidden);c.run(Hop.PromptCap-.1);assert(c.hidden);c.run(.15);assert(not c.hidden,"never covered: the cap")
		local q=hopRig();q.hop:start(function(ok)table.insert(q.results,ok)end);q.run(.55)
		q.hop:answer({moved=false,reason="Seated",hop=q.sent[1]});q.run(.1)
		assert(q.results[1]==false and q.lands==0 and q.nudges==0 and not q.hidden,"refused: done(false), no land, the plate back")
		local z=hopRig();z.hop:start(function(ok)table.insert(z.results,ok)end);z.run(Hop.T.dip+Hop.T.hold+.1)
		assert(z.results[1]==false and not z.hidden,"no answer: the fallback")
		local d=hopRig();d.hop:start(function()end);d.hop:destroy();assert(not d.hidden,"destroy lets it go")
	end)

	-- ── R4: the chain's hop ─────────────────────────────────────────────────────────────────────────────────────────
	local function rig(state,o)
		o=o or {}
		local r={state=state,now=0,gate=nil,busy=false,dist=o.dist or 60,shown=false,head=nil,sub=nil,look=nil,free=true,giftHere=o.giftHere~=false,
			shops={},leads={},latches={},hops={},intros=0,hellos=0,cheers=0,shopOpen=false,teachMask=0}
		r.chain=Chain.new({state=function()return r.state end,clock=function()return r.now end,gate=function()return r.gate end,
			busy=function()return r.busy end,near=function(range)return r.dist<=(range or Chain.Near)end,distance=function()return r.dist end,
			bubble={set=function(v,h,s,look)r.shown=v==true;if v then r.head,r.sub,r.look=h,s,look end end,hop=function()r.hopped=(r.hopped or 0)+1 end},
			openShop=function(kind,opts)table.insert(r.shops,{kind=kind,direct=type(opts)=="table"and opts.direct==true})end,
			teach=function()return true end,order3=function()return o.order3~=false end,deckNext=function()return false end,
			ribbon=function()end,row=function()end,lead=function(t)table.insert(r.leads,t)end,
			crank=function()end,replay=function()end,refused=function()end,mask=function()return Coach.with(0,"needHi")end,park=function()return true end,
			pet=function()return "pip"end,hiAllowed=function()return true end,teachMask=function()return r.teachMask end,
			shopOpen=function()return r.shopOpen end,giftHere=function()return r.giftHere end,
			pullOn=function()return o.pullOn~=false end,come=function()return o.come~=false end, -- slice N1
			hop=function(done)table.insert(r.hops,done);return true end,free=function()return r.free end,
			latch=function(id)table.insert(r.latches,id);r.teachMask=bit32.bor(r.teachMask,2^Teach.Bits[id])end,
			pullIntro=function()r.intros+=1 end,hello=function()r.hellos+=1 end,cheer=function()r.cheers+=1 end})
		function r.run(seconds)local t=0;while t<seconds-1e-9 do r.now+=.1;t+=.1;r.chain:step(r.now)end end
		return r
	end
	local function giftState()
		return {gifts={owed=true,granted={},ready="outfit",outfit="sunhat"},inventoryMask=1,coachMask=Coach.with(0,"needHi"),
			stats={rounds=0},toyUnlocks={},nectar=0,totalWins=0,teachMask=0,lastPetAward={id="a"}}
	end
	test("R4 chain: the first gift over the Bear, a tap hops; moved and free: the shop at once (direct)",function()
		local r=rig(giftState())
		r.run(1)
		assert(r.shown and r.head=="onbGift.paint"and r.sub=="onbGift.hereSub"and r.look.machine==false and r.look.locked==true)
		assert(r.chain:tap()and r.chain.active.phase=="hopping"and #r.hops==1 and not r.shown,"hopping: the bubble hides")
		assert(not r.chain:tap(),"a second tap while it hops does nothing")
		r.run(.5);assert(r.chain.active.phase=="hopping"and #r.leads==0)
		r.hops[1](true)
		assert(#r.shops==1 and r.shops[1].direct==true and r.chain.active.phase=="shop","the shop on the free egg, no second crank")
	end)
	test("R4 chain: a hop that lands in a busy garden or for a stale step never opens the shop",function()
		local r=rig(giftState())
		r.run(1);r.chain:tap()
		r.free=false;r.hops[1](true)
		assert(#r.shops==0 and r.chain.active.phase=="leading"and r.chain.active.hopRefused,"busy: no shop")
		r.free=true;r.dist=4;r.run(.2)
		assert(r.shown and r.head=="onbGift.atMachine"and r.look.machine==true,"its bubble back over the machine")
		local s=rig(giftState())
		s.run(1);s.chain:tap()
		local done=s.hops[1]
		s.chain.active=nil;s.run(.5) -- the step went away (and came back as a new step)
		done(true)
		assert(#s.shops==0,"a stale hop's answer is ignored")
	end)
	test("R4 chain: a refused hop leads with today's words over the machine; within 24 studs no hop",function()
		local r=rig(giftState())
		r.run(1);r.chain:tap();r.hops[1](false)
		assert(r.leads[1]=="Eggs"and r.chain.active.phase=="leading"and r.chain.active.hopRefused)
		r.run(.2);assert(r.shown and r.sub=="onbGift.paintSub"and r.look.machine==true)
		r.chain:tap();assert(#r.hops==1,"refused once: never hops again")
		local n=rig(giftState(),{dist=20})
		n.run(1);assert(n.head=="onbGift.atMachine","within 24: the machine's words")
		n.chain:tap();assert(#n.hops==0 and #n.shops==1 and n.shops[1].direct==false,"within 24: the shop opens (today's near path)")
	end)
	test("R4 chain: an early hello waits for the snapshot (then hops) or leads after HopWait",function()
		local st=giftState();st.gifts.ready=nil;st.lastPetAward=nil;st.coachMask=0
		local r=rig(st)
		r.run(1);assert(r.chain.active and r.chain.active.step=="outfit","ready on the live hello (early)")
		r.chain:tap();assert(#r.hops==0 and r.chain.active.hopPending)
		r.state.gifts.ready="outfit";r.run(.2)
		assert(#r.hops==1,"the snapshot says ready: it hops")
		local st2=giftState();st2.gifts.ready=nil;st2.lastPetAward=nil;st2.coachMask=0
		local w=rig(st2)
		w.run(1);w.chain:tap();w.run(Chain.HopWait+.2)
		assert(#w.hops==0 and w.leads[1]=="Eggs"and w.chain.active.hopRefused,"no snapshot in time: the lead")
	end)
	test("R4 chain: ignored, the first gift says For you! with a hop at 8 s, then a hop every 15 s; never parked",function()
		local r=rig(giftState())
		r.run(1+Chain.NudgeAfter);assert(r.head=="onbGift.nudge"and r.hopped==1)
		r.run(Chain.LockedNudge-1);assert(r.hopped==1)
		r.run(1.2);assert(r.hopped==2 and r.chain.active~=nil)
	end)

	-- ── R4: "Egg time!" ─────────────────────────────────────────────────────────────────────────────────────────────
	local function pullRig(o)
		local r=rig(pullState(o),{order3=false})
		return r
	end
	test("Egg time!: 3 s free, the Bear's intro, the price; the run at 4 s; at the machine its hello; the shop: done",function()
		local r=pullRig()
		r.run(2.5);assert(not r.chain.active,"a full 3 s free first")
		r.run(1);assert(r.chain.active and r.chain.active.step=="pull"and r.intros==1)
		r.run(.2);assert(r.shown and r.head=="onbGift.pull"and r.sub=="onbGift.pullSub"and r.look.price==Chain.cheapest()and r.look.machine==false)
		r.run(Chain.PullLead);assert(r.chain.active.lead==true and r.chain.active.phase~="here","the run starts by itself")
		r.dist=8;r.run(.2)
		assert(r.chain.active.phase=="here"and r.hellos==1 and r.head=="onbGift.pullHere"and r.sub=="onbGift.pullHereSub"and r.look.machine==true)
		r.chain:tap();assert(#r.shops==1 and r.shops[1].kind==nil,"a tap at the machine opens the shop")
		r.shopOpen=true;r.run(.2)
		assert(r.chain.active==nil and r.cheers==1 and r.latches[1]=="eggTime","the shop open: the cheer and done for good")
		r.shopOpen=false;r.run(10);assert(r.chain.active==nil,"never again")
	end)
	test("Egg time!: a tap within 24 studs goes straight to the machine; the shop opened elsewhere ends it too",function()
		local r=pullRig();r.dist=20
		r.run(3.6);r.chain:tap()
		assert(r.chain.active.phase=="here"and r.hellos==1)
		local s=pullRig();s.run(3.6);s.shopOpen=true;s.run(.2)
		assert(s.chain.active==nil and s.latches[1]=="eggTime","whatever is bought")
	end)
	test("Egg time!: ignored: Come on! at 8 s, parked at 16 s (eggTimeParked); parked before: done (eggTime)",function()
		local r=pullRig()
		r.run(3.6);r.run(Chain.NudgeAfter);assert(r.head=="onb3.thisWay"and r.hopped==1)
		r.run(Chain.ParkAfter);assert(r.chain.active==nil and r.latches[1]=="eggTimeParked")
		r.run(10);assert(r.chain.active==nil,"not again this session")
		-- the next session: offered once more (parked before, from the session-start mask), then done
		local s=pullRig({teachMask=DONE+2^24})
		s.run(3.6);assert(s.chain.active and s.chain.active.step=="pull")
		s.run(Chain.NudgeAfter+Chain.ParkAfter+.2)
		assert(s.chain.active==nil and s.latches[1]=="eggTime")
		-- a park this session never reads as "before" (the live mask holds eggTimeParked now)
		assert(r.chain.startTeachMask==DONE)
	end)
	test("Egg time!: following the run stops the ignore clock",function()
		local r=pullRig()
		r.run(3.6);r.chain:tap()
		for _=1,120 do r.dist-=.5;r.run(.1)end -- 12 s heading there, 2 studs closer every .4 s
		assert(r.chain.active and r.chain.active.step=="pull"and not r.chain.active.nudged,"never nudged while following")
	end)

	-- ── Code review fixes ────────────────────────────────────────────────────────────────────────────────────────────
	test("review 1: Egg time! parked or done this session is never due again, so park, Dash and nest come next",function()
		local st=pullState();st.gifts.granted.toy=true
		assert(Chain.next(facts(st))=="pull")
		local f=Chain.facts(st,{teach=true,giftHere=true,pullOn=true,park=true,pullClosed=true})
		assert(not Chain.pullDue(f)and Chain.next(f)=="park","closed: the park invite next")
		local r=rig(st,{order3=false})
		r.teachMask=0 -- the latch never lands (refused): the session's closed flag still ends it
		r.chain.d.latch=function()end
		r.run(3.6);assert(r.chain.active and r.chain.active.step=="pull")
		r.run(Chain.NudgeAfter+Chain.ParkAfter+.2);assert(r.chain.active==nil or r.chain.active.step~="pull")
		r.run(3);assert(r.chain.active and r.chain.active.step=="park","the park invite shows after the parked pull")
	end)
	test("review 3: a receipt for the first hold's earlier generation (lease cancelled mid-award) still shows",function()
		local Intent=require(client.PetContactIntent)
		local t,sent,saved=0,{},{}
		local function intent()
			return Intent.new({now=function()return t end,send=function(kind,v)table.insert(sent,{kind,v})end,eligible=function()return true end,
				saved=function(r)table.insert(saved,r.id)end,retryFirst=function()return true end})
		end
		local i=intent()
		local receipt={id="r1",petId="pip",sequence=1,day="20"}
		i:begin("pip",{})
		i:receive({granted=true,requestGeneration=1,leaseId="L1",petId="pip"})
		i:receive({granted=false,requestGeneration=1,leaseId="L1",petId="pip",reason="Unavailable"})
		t=.5;i:step();assert(i.active.generation==2 and sent[#sent][1]=="begin","the retry: a new generation")
		assert(not i:receive({status="Saved",requestGeneration=1,leaseId="L9",petId="pip",receipt=receipt}),"another lease: dropped")
		assert(i:receive({status="Saved",requestGeneration=1,leaseId="L1",petId="pip",receipt=receipt})and saved[1]=="r1","the old generation's receipt")
		assert(not i:receive({status="Saved",requestGeneration=1,leaseId="L1",petId="pip",receipt=receipt})and #saved==1,"once")
		-- the hold ends after the retry (no lease now): the receipt lands late and still shows
		local j=intent();t=0
		j:begin("pip",{});j:receive({granted=true,requestGeneration=1,leaseId="L2",petId="pip"})
		j:receive({granted=false,requestGeneration=1,leaseId="L2",petId="pip",reason="Unavailable"})
		t=.5;j:step();j:cancel();t=1
		assert(j:receive({status="Saved",requestGeneration=1,leaseId="L2",petId="pip",receipt={id="r2",petId="pip",sequence=1,day="20"}})and saved[2]=="r2")
	end)

	-- ── Both switches off: as before ────────────────────────────────────────────────────────────────────────────────
	-- slice N1: with no giftHere the first gift is the come lead (Retention3 N1 cases below); `come` false (the Bear cannot
	-- lead) is the old path
	test("off: no giftHere and no lead: Near 12, today's words, over the machine, the tap leads; no pull with its gate off",function()
		local r=rig(giftState(),{giftHere=false,come=false})
		r.run(1)
		assert(r.sub=="onbGift.paintSub"and r.look.machine==true)
		r.dist=20;r.run(.2);assert(r.head=="onbGift.paint","20 studs is not near without giftHere")
		r.chain:tap();assert(#r.hops==0 and r.leads[1]=="Eggs")
		local p=rig(pullState(),{giftHere=false,pullOn=false,order3=false})
		p.run(10);assert(p.chain.active==nil,"no pull")
	end)
	return {passed=#cases,cases=cases}
end
