-- The gift chain on the client (GiftChain; ONBOARDING-FUN-PASS section 2, Onboard "gifts"): the step order from the
-- snapshot, one at a time, never beside another prompt, step 1 straight after the tuck, then 3 minutes clear of the
-- last reveal and two a session; ignored: one nudge then parked; "x": parked, not asked again this session; a parked
-- gift as the chip, the ribbon and the Things row (any of them starts it); veterans get no bubbles; off shows nothing;
-- a refused crank parks again; the first fetch shows the Fetch card once. Onboarding part 2 (ONBOARDING-P2-BRIEF 1,
-- ARCH-REVIEW-P2 2): no chip; at the machine a tap opens the shop on the gift, whose "Hatch free!" is Chain:shopCrank
-- (the same crank); AlreadyGranted never shows a second card; with `teach` gift steps are exempt from the session count.
-- Fake deps and a fake clock only.
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.GiftChain)(PlayerScripts.Client).
return function(client)
	local Chain=require(client.GiftChain)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function snapshot(over)
		local s={nectar=0,totalWins=0,coachMask=0,stats={rounds=0},toyUnlocks={},gifts={owed=true,granted={},ready=nil}}
		for k,v in pairs(over or {})do s[k]=v end
		return s
	end
	local function rig(state)
		local r={state=state,now=0,gate=nil,busy=false,near=false,shown=false,head=nil,hops=0,ribbon=false,row=nil,
			leads={},cranks={},replays={},events={},fetches=0,tips=0,refusals={},shops={},teach=false}
		r.chain=Chain.new({state=function()return r.state end,clock=function()return r.now end,gate=function()return r.gate end,
			busy=function()return r.busy end,near=function()return r.near end,
			bubble={set=function(v,h)r.shown=v==true;if v then r.head=h end end,hop=function()r.hops+=1 end},
			openShop=function(kind)table.insert(r.shops,kind)end,teach=function()return r.teach end,
			ribbon=function(v)r.ribbon=v end,row=function(k)r.row=k end,lead=function(t)table.insert(r.leads,t)end,
			crank=function(kind,done)table.insert(r.cranks,{kind=kind,done=done})end,replay=function(rec)table.insert(r.replays,rec)end,
			refused=function(why)table.insert(r.refusals,why)end,inPark=function()return r.inPark==true end,
			fetchCard=function()r.fetches+=1 end,throwTip=function()r.tips+=1 end,event=function(n)table.insert(r.events,n)end,
			mask=function()return 0 end,park=function()return true end})
		function r.run(seconds,step)
			step=step or .25
			local t=0
			while t<seconds-1e-9 do r.now+=step;t+=step;r.chain:step(r.now)end
		end
		return r
	end

	test("pure: the order from the snapshot; Paint first, an unseen gift before everything, the nest first on a return",function()
		local f=Chain.facts(snapshot({gifts={owed=true,granted={},ready="outfit"}}))
		assert(Chain.next(f)=="outfit")
		assert(Chain.next(Chain.facts(snapshot({gifts={owed=false,granted={},ready="outfit"}})))==nil,"not owed: nothing")
		assert(Chain.next(Chain.facts(snapshot({gifts=nil})))==nil,"off: nothing")
		local unseen=snapshot({gifts={owed=true,granted={paint=true},unseen={kind="paint",item="rose",id="a"}}})
		assert(Chain.next(Chain.facts(unseen))=="unseen"and Chain.giftOf("unseen",Chain.facts(unseen))=="paint")
		local paid=snapshot({nectar=50,gifts={owed=true,granted={paint=true}}})
		assert(Chain.next(Chain.facts(paid))==nil,"beta 58: Stars cover an egg, and no You can hatch an egg! invite")
		paid.stats={rounds=0,starsSpent=12};assert(Chain.next(Chain.facts(paid))==nil,"pulled: no invite")
		local toy=snapshot({gifts={owed=true,granted={paint=true},ready="toy"}})
		assert(Chain.next(Chain.facts(toy))=="toy")
		local park=snapshot({gifts={owed=true,granted={paint=true,toy=true}}})
		assert(Chain.next(Chain.facts(park))=="park")
		park.stats={rounds=4,fetches=1};park.dash={ribbons={}}
		assert(Chain.next(Chain.facts(park,{returned=false}))==nil and Chain.next(Chain.facts(park,{returned=true}))=="dash","the race in a later session")
		local snack=snapshot({gifts={owed=true,granted={paint=true,toy=true},ready="snack"},stats={fetches=2}})
		assert(Chain.next(Chain.facts(snack))=="snack")
		local nest=snapshot({nest={ready=true},gifts={owed=true,granted={},ready="outfit"}})
		assert(Chain.next(Chain.facts(nest,{returned=true}))=="nest"and Chain.next(Chain.facts(nest,{returned=false}))=="outfit")
		local all={};for _,id in ipairs(require(game:GetService("ReplicatedStorage").Shared.ToyCatalog).Pools[3])do all[id]=true end
		local skip=snapshot({toyUnlocks=all,gifts={owed=true,granted={paint=true}}})
		assert(Chain.next(Chain.facts(skip))=="park","owning every toy skips step 3")
	end)

	test("pure: may (gap, two a session, closed, veterans) and the parked gift",function()
		local session={closed={},count=0}
		assert(Chain.may(session,"paint",0,{})and Chain.may(session,"unseen",0,{}),"step 1 and an unseen gift: no gap")
		session.lastReveal=100
		assert(not Chain.may(session,"toy",100+Chain.Gap-1,{})and Chain.may(session,"toy",100+Chain.Gap,{}))
		session.count=Chain.PerSession;assert(not Chain.may(session,"toy",1e6,{}),"two a session")
		session.count=0;session.closed.toy=true;assert(not Chain.may(session,"toy",1e6,{}),"x: not asked again this session")
		assert(not Chain.may({closed={},count=0},"paint",0,{veteran=true}),"veterans: no bubbles")
		local f=Chain.facts(snapshot({gifts={owed=true,granted={},ready="outfit"}}))
		assert(Chain.parked(f,nil)=="outfit"and Chain.parked(f,{gift="outfit"})==nil)
		assert(Chain.parked(Chain.facts(snapshot({gifts={owed=true,granted={paint=true},ready=nil}})),nil)==nil)
	end)

	test("step 1: the Paint bubble 1.5 s after it turns ready, never beside another prompt; it holds the garden; a tap leads, at the machine it cranks",function()
		local r=rig(snapshot({gifts={owed=true,granted={},ready="outfit"}}))
		r.busy=true;r.run(5)
		assert(not r.shown and not r.chain:holds(),"the need bubble is up: wait")
		r.busy=false;r.run(1)
		assert(not r.shown,"1.5 s after the tuck")
		r.run(1)
		assert(r.shown and r.head=="onbGift.paint"and r.chain:holds()and r.events[1]=="GiftShown")
		assert(not r.ribbon,"the bubble is the gift: no ribbon beside it")
		r.gate="menu";r.run(.5);assert(not r.shown,"hidden under a menu");r.gate=nil;r.run(.25);assert(r.shown)
		r.chain:tap();assert(r.leads[1]=="Eggs"and r.chain:holds())
		r.near=true;r.run(.25);assert(r.shown and r.head=="onbGift.atMachine","at the machine: Tap the machine!")
		r.chain:tap();assert(#r.cranks==0 and r.shops[1]=="outfit"and not r.shown,"a tap at the machine opens the shop, never cranks")
		assert(r.chain:offer()=="outfit","the shop offers the gift")
		assert(not r.chain:shopCrank("toy"),"only the gift that is ready")
		assert(r.chain:shopCrank("outfit")and #r.cranks==1 and r.cranks[1].kind=="outfit"and not r.shown,"Hatch free! is the same crank")
		assert(r.chain:offer()==nil and not r.chain:shopCrank("outfit")and #r.cranks==1,"latched while it cranks: never a second ask")
		r.cranks[1].done("Saved")
		r.state=snapshot({gifts={owed=true,granted={paint=true},unseen={kind="paint",item="rose",id="g"}}})
		r.run(1);assert(r.chain:holds()and not r.shown,"the card is up")
		r.chain:revealed();assert(not r.chain:holds())
		r.state=snapshot({gifts={owed=true,granted={paint=true}}})
		r.run(5);assert(not r.shown,"nothing more until a step is due")
	end)

	test("ignored: one nudge, then parked as the chip, ribbon and row; a tap on any starts it; x parks at once for the session",function()
		local r=rig(snapshot({gifts={owed=true,granted={},ready="outfit"}}))
		r.run(3);assert(r.shown)
		r.run(Chain.NudgeAfter);assert(r.hops==1 and r.shown,"one nudge")
		r.run(Chain.ParkAfter+.5);assert(not r.shown and r.ribbon and r.row=="outfit"and not r.chain:holds(),"parked")
		r.run(60);assert(not r.shown,"not asked again this session")
		assert(r.chain:resume()and r.leads[#r.leads]=="Eggs"and r.chain:holds(),"the ribbon / row starts it")
		r.near=true;r.run(.25);r.chain:tap();assert(#r.cranks==0 and #r.shops==1);assert(r.chain:shopCrank("outfit")and #r.cranks==1)
		r.cranks[1].done("Rejected","Busy");assert(not r.chain:holds()and r.refusals[1]=="Busy","refused: parked again")
		r.run(.5);assert(r.ribbon and r.row=="outfit","still waiting: it never expires")
		local x=rig(snapshot({gifts={owed=true,granted={},ready="outfit"}}))
		x.run(3);x.chain:close();assert(not x.shown and not x.chain:holds())
		x.run(.5);assert(x.ribbon and x.row=="outfit");x.run(300);assert(not x.shown)
	end)

	test("after step 1: 3 minutes clear of the last reveal and at most two a session; invites lead and close",function()
		-- beta 58: the pull invite is gone; the park invite leads instead
		local r=rig(snapshot({nectar=50,stats={rounds=0,starsSpent=12},gifts={owed=true,granted={paint=true,toy=true}}}))
		r.chain.session.lastReveal=0
		r.run(Chain.Gap-2);assert(not r.shown,"the gap")
		r.run(4);assert(r.shown and r.head=="onbGift.park",tostring(r.head))
		r.chain:tap();assert(r.leads[1]=="Park"and not r.shown and not r.chain:holds(),"an invite: the lead is the step")
		r.state=snapshot({nectar=50,stats={rounds=0,starsSpent=12},gifts={owed=true,granted={paint=true},ready="toy"}})
		r.run(3);assert(r.shown and r.head=="onbGift.toy","the second invite this session")
		r.chain:close()
		r.state=snapshot({stats={rounds=4,starsSpent=12},gifts={owed=true,granted={paint=true,toy=true},ready="snack"}})
		r.run(400);assert(not r.shown,"two a session: the snack waits for the next")
	end)

	test("veterans: no bubbles, only the chip, ribbon and row; off: nothing at all; an unseen gift replays through the machine",function()
		local v=rig(snapshot({totalWins=50,gifts={owed=true,granted={},ready="outfit"}}))
		v.run(10);assert(not v.shown and v.ribbon and v.row=="outfit")
		local o=rig(snapshot({gifts=nil}));o.run(10);assert(not o.shown and not o.ribbon and o.row==nil and not o.chain:holds())
		local u=rig(snapshot({gifts={owed=true,granted={paint=true},unseen={kind="paint",item="tide",id="u"}}}))
		u.run(2);assert(u.shown and u.head=="onbGift.waiting")
		u.near=true;u.chain:tap();assert(#u.cranks==0 and u.replays[1].item=="tide","no new ask: the same gift again")
		-- switch off while a bubble shows: it goes
		local s=rig(snapshot({gifts={owed=true,granted={},ready="outfit"}}))
		s.run(3);assert(s.shown);s.state=snapshot({gifts=nil});s.run(.25);assert(not s.shown and not s.chain:holds()and not s.ribbon)
	end)

	test("the park: Throw it! there once, and the first fetch shows the Fetch card once",function()
		local r=rig(snapshot({gifts={owed=true,granted={paint=true,toy=true}},stats={rounds=4,starsSpent=1}}))
		r.chain.session.lastReveal=0;r.run(Chain.Gap+3);assert(r.shown and r.head=="onbGift.park",tostring(r.shown).." "..tostring(r.head).." "..tostring(r.chain.active and r.chain.active.step))
		r.chain:tap();assert(r.leads[1]=="Park")
		r.inPark=true;r.run(1);assert(r.tips==1);r.run(5);assert(r.tips==1)
		r.state=snapshot({gifts={owed=true,granted={paint=true,toy=true}},stats={rounds=4,starsSpent=1,fetches=1}})
		r.run(1);assert(r.fetches==1);r.run(5);assert(r.fetches==1)
	end)

	test("code review: a tapped gift's lead never holds the Bear's prompts for long (no step closer, walking away, idle at the machine)",function()
		local function leading()
			local r=rig(snapshot({gifts={owed=true,granted={},ready="outfit"}}))
			r.dist=80
			r.chain.d.distance=function()return r.dist end
			r.run(3);r.chain:tap();assert(r.chain:holds()and r.chain.active.phase=="leading")
			return r
		end
		local r=leading()
		r.run(Chain.LeadPark-1);assert(r.chain:holds())
		r.run(1.5);assert(not r.chain:holds()and r.ribbon and r.row=="outfit","no step closer for LeadPark s: parked, the guide resumes")
		local w=leading()
		for _=1,30 do w.dist-=1;w.run(1)end
		assert(w.chain:holds(),"heading there: still leading after 30 s")
		w.dist+=Chain.Away+1;w.run(.25);assert(not w.chain:holds()and w.ribbon,"walking away: parked")
		local m=leading()
		m.near=true;m.run(.25);assert(m.shown and m.head=="onbGift.atMachine")
		m.run(Chain.NudgeAfter+Chain.ParkAfter+.5);assert(not m.chain:holds()and not m.shown and m.ribbon,"idle at the machine: parked")
	end)

	test("code review: the client asks again on a busy save; giftSeen also on Pending and RevealPending, a few times",function()
		assert(Chain.retryAsk("Rejected","Busy",0)and Chain.retryAsk("Rejected","Throttled",0)and Chain.retryAsk("Retrying",nil,0))
		assert(not Chain.retryAsk("Rejected","NotDue",0)and not Chain.retryAsk("Saved",nil,0)and not Chain.retryAsk("Rejected","Busy",Chain.AskTries))
		for _,why in ipairs({"Busy","Throttled","Pending","RevealPending","Retrying"})do assert(Chain.retrySeen("Rejected",why,0),why)end
		assert(not Chain.retrySeen("Rejected","NoGift",0)and not Chain.retrySeen("Saved","Saved",0)and not Chain.retrySeen("Rejected","Pending",Chain.SeenTries))
	end)

	-- Beta (61) row 2: the Paint gift is retired. A snapshot that still said ready = "paint" is no step, no shop offer, no
	-- ribbon or Things row and no bubble; an unseen Paint record (an older save's) still replays once; with no first gift
	-- possible (no Outfit hat offered, nothing ready) the later steps open after the hello.
	test("beta 61 row 2: no Paint gift step, offer, ribbon or bubble; an unseen Paint card still replays; no first gift opens the rest",function()
		local f=Chain.facts(snapshot({gifts={owed=true,granted={},ready="paint"}}))
		assert(f.ready==nil and Chain.next(f)==nil and Chain.shopGift(f,nil)==nil and Chain.parked(f,nil)==nil,"a stale ready Paint: nothing")
		local r=rig(snapshot({coachMask=0,gifts={owed=true,granted={},ready="paint"}}))
		r.near=true;r.run(20)
		assert(not r.shown and #r.cranks==0 and #r.shops==0 and not r.ribbon and r.row==nil and r.chain:offer()==nil,"no bubble, no ribbon, no row")
		local u=snapshot({gifts={owed=true,granted={paint=true},unseen={kind="paint",item="tide",id="old"}}})
		assert(Chain.next(Chain.facts(u))=="unseen"and Chain.parked(Chain.facts(u),nil)=="paint","an older save's unseen Paint card replays")
		local Coach=require(game:GetService("ReplicatedStorage").Shared.CoachMarks)
		local hi=Coach.with(0,"needHi")
		-- rack off (no Outfit hat in the snapshot), the Bear said hi, nothing ready: the deck invite may come
		local open=Chain.facts(snapshot({coachMask=hi,gifts={owed=true,granted={}}}),{teach=true,deckNext=true})
		assert(open.opened and Chain.next(open)=="deck","no first gift can come: the deck lesson follows the hello")
		-- rack on: the Outfit hat is offered (not given yet): wait for it
		local wait=Chain.facts(snapshot({coachMask=hi,gifts={owed=true,granted={},outfit="beanie"}}),{teach=true,deckNext=true})
		assert(not wait.opened and Chain.next(wait)==nil,"the Outfit gift still to come: wait for it")
		assert(not Chain.facts(snapshot({gifts={owed=true,granted={}}}),{teach=true,deckNext=true}).opened,"before the hello: closed")
	end)

	test("part 2: the shop's latch (a Menu shop builds its step; latched while it cranks or shows; refused: offered again)",function()
		local f=Chain.facts(snapshot({gifts={owed=true,granted={},ready="outfit"}}))
		assert(Chain.shopGift(f,nil)=="outfit"and Chain.shopGift(f,{phase="cranking"})==nil and Chain.shopGift(f,{phase="reveal"})==nil)
		assert(Chain.shopGift(Chain.facts(snapshot({gifts={owed=true,granted={outfit=true},ready="outfit"}})),nil)==nil,"given: the paid egg is back")
		assert(Chain.shopGift(Chain.facts(snapshot({gifts={owed=true,granted={paint=true},ready="toy",unseen={kind="paint",item="rose"}}})),nil)==nil,
			"an unseen card first: it replays, no Hatch free!")
		assert(Chain.shopGift(Chain.facts(snapshot({gifts=nil})),nil)==nil,"off: no gift mode")
		-- a shop opened from the Menu: no step is active; the press builds one, then the same crank
		local r=rig(snapshot({gifts={owed=true,granted={},ready="outfit"}}))
		r.chain.session.closed.outfit=true -- "x" earlier this session
		assert(r.chain.active==nil and r.chain:shopCrank("outfit")and #r.cranks==1 and r.chain:holds())
		r.cranks[1].done("Rejected","PetNotOut")
		assert(not r.chain:holds()and r.refusals[1]=="PetNotOut"and r.chain:offer()=="outfit","refused: the tile stays lit")
		-- the Snack gift's reveal (not GiftReveal): once seen open, its close ends the step
		local s=rig(snapshot({stats={rounds=4,starsSpent=1},gifts={owed=true,granted={paint=true,toy=true},ready="snack"}}))
		local open=false
		s.chain.d.revealOpen=function()return open end
		assert(s.chain:shopCrank("snack")and s.cranks[1].kind=="snack");s.cranks[1].done("Saved")
		s.run(.5);assert(s.chain:holds(),"before the reveal opens")
		open=true;s.run(.5);assert(s.chain:holds());open=false;s.run(.5)
		assert(not s.chain:holds()and s.chain.session.lastReveal~=nil,"the reveal closed: done, the gap starts")
		-- an unseen gift from the Menu's shop: replayed, never asked again
		local u=rig(snapshot({gifts={owed=true,granted={paint=true},unseen={kind="paint",item="tide",id="u"}}}))
		assert(u.chain:replayUnseen()and u.replays[1].item=="tide"and #u.cranks==0)
		assert(not rig(snapshot({gifts={owed=true,granted={}}})).chain:replayUnseen(),"nothing unseen: the shop opens")
	end)

	test("part 2: AlreadyGranted never shows a second card",function()
		local rec={kind="paint",item="rose",id="g1"}
		assert(Chain.showCard({status="Saved",reason="Saved",gift=rec},{},false),"a fresh grant shows")
		local presented={[Chain.recordKey(rec)]=true}
		assert(not Chain.showCard({status="Saved",reason="AlreadyGranted",gift=rec},presented,false),"a second ask: no second card")
		assert(not Chain.showCard({status="Saved",reason="AlreadyGranted",gift=rec},{},true),"a card is up: no second card")
		assert(Chain.showCard({status="Saved",reason="AlreadyGranted",gift=rec},{},false),"never shown this session (a rejoin): it shows")
		assert(not Chain.showCard({status="Rejected",reason="Busy"},{},false)and not Chain.showCard({status="Saved"},{},false))
		assert(Chain.recordKey({kind="toy",item="ball"})=="toy:ball")
	end)

	test("part 2 (teach): gift steps never count toward the session; invites three a session, 90 s apart; the Dash invite the same session",function()
		local session={closed={},count=0,lastReveal=100}
		assert(Chain.may(session,"toy",101,{},true)and Chain.may(session,"snack",101,{},true),"gift steps exempt")
		assert(not Chain.may(session,"pull",100+89,{},true)and Chain.may(session,"pull",100+90,{},true),"90 s clear")
		session.count=2;assert(Chain.may(session,"pull",1e6,{},true),"a third");session.count=3;assert(not Chain.may(session,"pull",1e6,{},true))
		assert(not Chain.may({closed={},count=0,lastReveal=100},"toy",101,{}),"teach off: as before")
		local dash=snapshot({stats={rounds=4,starsSpent=1,fetches=1},dash={ribbons={}},gifts={owed=true,granted={paint=true,toy=true}}})
		assert(Chain.next(Chain.facts(dash,{returned=false}))==nil,"off: a later session")
		assert(Chain.next(Chain.facts(dash,{returned=false,teach=true}))=="dash","teach: the same session")
	end)

	-- Beta 42 note 5 (DIAGNOSIS A5): the gift's reveal is the regular full-screen stage (GiftStage). Its callbacks are
	-- the card's: the chain holds through it and its close ends the step; while it is up a second ask shows nothing.
	test("beta 42: the reveal through the stage holds the chain until its close; AlreadyGranted shows no second card",function()
		local Stage=require(client.GiftStage)
		local r=rig(snapshot({gifts={owed=true,granted={},ready="outfit"}}))
		local up=false
		r.chain.d.revealOpen=function()return up end
		assert(r.chain:shopCrank("outfit"));r.cranks[1].done("Saved")
		local rec={kind="paint",item="rose",id="g9"}
		local presented={[Chain.recordKey(rec)]=true}
		-- what init's present() hands the stage: closed() is the chain's revealed() (and the machine's camera)
		local log={}
		local flow=Stage.flow(rec,{act=function()table.insert(log,"act")end,seen=function()table.insert(log,"seen")end,
			closed=function()table.insert(log,"closed");r.chain:revealed()end},function()end)
		up=true;r.run(1)
		assert(r.chain:holds()and r.chain.active.phase=="reveal","the stage is up: the garden's prompts wait")
		assert(not Chain.showCard({status="Saved",reason="AlreadyGranted",gift=rec},presented,up),"a second ask: no second card")
		assert(not Chain.showCard({status="Saved",reason="AlreadyGranted",gift=rec},{},up),"never shown here, but one is up: none")
		assert(flow.choose(true)and log[1]=="act")
		up=false;flow.finish()
		assert(not r.chain:holds()and r.chain.session.lastReveal==r.now and table.concat(log,",")=="act,seen,closed","closed: the step is done")
		r.run(1);assert(not r.chain:holds())
		-- a stage lost before a choice: closed still ends the step (never held to the stuck timeout)
		local l=rig(snapshot({gifts={owed=true,granted={},ready="outfit"}}))
		l.chain:shopCrank("outfit");l.cranks[1].done("Saved")
		Stage.flow(rec,{closed=function()l.chain:revealed()end},function()end).finish("lost")
		assert(not l.chain:holds())
	end)

	-- Beta 41 code review.
	test("beta 41 review: a Saved answer whose card is suppressed ends the step at once, never held to the stuck timeout",function()
		local r=rig(snapshot({gifts={owed=true,granted={},ready="outfit"}}))
		assert(r.chain:shopCrank("outfit")and r.chain:holds())
		r.cranks[1].done("Saved",nil,true)
		assert(not r.chain:holds()and r.chain.active==nil,"no reveal phase: the garden's prompts go on")
		assert(r.chain.session.lastReveal==r.now and table.find(r.events,"GiftDone"),"done: the gap starts now")
		-- a card that does show: held until it closes, as before
		local c=rig(snapshot({gifts={owed=true,granted={},ready="outfit"}}))
		c.chain:shopCrank("outfit");c.cranks[1].done("Saved")
		assert(c.chain:holds()and c.chain.active.phase=="reveal")
		c.chain:revealed();assert(not c.chain:holds())
	end)
	test("beta 41 review: an unseen gift replays once a session; then the shop opens as usual and no bubble asks again",function()
		local u=rig(snapshot({gifts={owed=true,granted={paint=true},unseen={kind="paint",item="tide",id="u"}}}))
		assert(u.chain:replayUnseen()and #u.replays==1)
		u.chain:revealed()
		-- the server never recorded it seen (giftSeen gave up): still unseen in the snapshot
		assert(not u.chain:replayUnseen()and #u.replays==1,"the second shop open opens the shop")
		u.run(10);assert(not u.shown and not u.chain:holds(),"no bubble for it again this session")
		assert(not u.chain:replayUnseen(),"and never again this session")
		-- another unseen gift: its own one replay
		u.state=snapshot({gifts={owed=true,granted={paint=true,toy=true},unseen={kind="toy",item="ball",id="w"}}})
		assert(u.chain:replayUnseen()and #u.replays==2)
		-- the bubble's replay at the machine counts too
		local b=rig(snapshot({gifts={owed=true,granted={paint=true},unseen={kind="paint",item="tide",id="u"}}}))
		b.run(2);b.near=true;b.chain:tap();assert(#b.replays==1)
		b.chain:revealed();assert(not b.chain:replayUnseen(),"then the shop opens")
	end)

	test("teach more (ARCH-REVIEW-TEACH 5, brief 0.1): Chain.may with teach on",function()
		local owedVet={on=true,veteran=true,granted={}}
		assert(Chain.may({closed={},count=0},"dash",1e6,owedVet,true),"a save owed the chain is never a veteran (the Dash invite shows)")
		assert(not Chain.may({closed={},count=0},"dash",1e6,owedVet,false),"teach off: as before")
		assert(not Chain.may({closed={},count=0},"dash",1e6,{veteran=true,granted={}},true),"an unowed veteran: still none")
		local grad={on=true,graduated=true,granted={}}
		-- beta 44 (ARCH-REVIEW-SIMPLIFY 7): graduation at minute 5 ends only the deck invite; the others still come
		assert(not Chain.may({closed={},count=0},"deck",1e6,grad,true),"graduated: no deck invite")
		assert(Chain.may({closed={},count=0},"park",1e6,grad,true)and Chain.may({closed={},count=0},"pull",1e6,grad,true),"graduated: the other invites stay")
		assert(Chain.may({closed={},count=0},"toy",1e6,grad,true)and Chain.may({closed={},count=0},"snack",0,grad,true),"gift bubbles stay")
		assert(Chain.may({closed={},count=0},"unseen",0,{on=true,graduated=true,granted={},unseen={kind="toy"}},true),"an unseen gift stays")
		local full={closed={},count=3,lastReveal=0}
		assert(Chain.may(full,"dash",1e6,{on=true,granted={}},true)and Chain.may(full,"park",1e6,{on=true,granted={}},true),"the next lesson's invite is outside the three")
		assert(not Chain.may(full,"pull",1e6,{on=true,granted={}},true)and not Chain.may(full,"nest",1e6,{on=true,granted={}},true),"the other invites still count")
		local f=Chain.facts({gifts={v=1},teachMask=2^16},{teach=true});assert(f.graduated==true)
		assert(Chain.facts({gifts={v=1},teachMask=2^16},{teach=false}).graduated==false,"read only with teach on")
	end)

	test("beta 44 notes 5 and 11: the deck invite while the deck lesson is next; no You can hatch one! in the course",function()
		local Teach=require(game:GetService("ReplicatedStorage").Shared.TeachMarks)
		local rich=snapshot({nectar=50,gifts={owed=true,granted={paint=true}}})
		local live={teach=true,deckNext=true}
		local f=Chain.facts(rich,live)
		assert(f.course==true and Chain.next(f)=="deck","the deck lesson next: the deck invite, before the pull")
		assert(Chain.next(Chain.facts(rich,{teach=true,deckNext=false}))==nil,"in the course, the deck not next yet: no pull either")
		assert(Chain.next(Chain.facts(rich,{teach=false}))==nil,"teach off: no pull invite (beta 58)")
		-- the order: unseen, a return's nest and the Paint gift first; the toy after
		local paint=snapshot({nectar=50,gifts={owed=true,granted={},ready="outfit"}})
		assert(Chain.next(Chain.facts(paint,live))=="outfit","the Paint gift before the invite")
		local unseen=snapshot({nectar=50,gifts={owed=true,granted={paint=true},unseen={kind="paint",item="rose",id="u"}}})
		assert(Chain.next(Chain.facts(unseen,live))=="unseen")
		local toy=snapshot({nectar=50,gifts={owed=true,granted={paint=true},ready="toy"}})
		assert(Chain.next(Chain.facts(toy,live))=="deck","the invite before the toy")
		-- the course ends with the tour (saved or this session), its ignored latch or a round; then the pull is back
		for _,over in ipairs({{teachMask=Teach.with(0,"deckTour")},{teachMask=Teach.with(0,"deck")},{stats={rounds=1}}})do
			local s=snapshot({nectar=50,gifts={owed=true,granted={paint=true}}});for k,v in pairs(over)do s[k]=v end
			local g=Chain.facts(s,live);assert(g.course==false and Chain.next(g)==nil,"the course over: no You can hatch an egg! (beta 58)")
		end
		local g=Chain.facts(rich,{teach=true,deckNext=true,teachMask=Teach.with(0,"deckTour")})
		assert(not g.course,"this session's latch counts at once")
		-- exempt from the 90 s gap and the session's three
		local full={closed={},count=3,lastReveal=0}
		assert(Chain.may(full,"deck",1,{on=true,granted={}},true),"never counted, never waits for the gap")
		assert(Chain.rules(true).exempt.deck==true)
		assert(Chain.Steps.deck.head=="teach.deckInvite"and Chain.Steps.deck.sub==nil and Chain.Steps.deck.target=="Deck")
	end)

	test("beta 44: the invite's bubble, its tap opens the deck; nudge and park on focused time only (note 13)",function()
		local r=rig(snapshot({nectar=50,gifts={owed=true,granted={paint=true}}}))
		r.teach=true
		local deckNext,focused=true,true
		r.chain.d.deckNext=function()return deckNext end
		r.chain.d.focused=function()return focused end
		r.run(2);assert(r.shown and r.head=="teach.deckInvite","the pet asks")
		focused=false;r.run(30);assert(r.shown and r.hops==0,"alt-tabbed away: the clocks stop")
		focused=true;r.run(Chain.NudgeAfter+.25);assert(r.hops==1,"one nudge")
		r.busy=true;r.run(20);r.busy=false;r.run(.25);assert(r.shown,"hidden under another prompt: its clock stops too")
		r.chain:tap();assert(r.leads[#r.leads]=="Deck"and not r.shown,"a tap opens the deck")
		local p=rig(snapshot({nectar=50,gifts={owed=true,granted={paint=true}}}))
		p.teach=true;p.chain.d.deckNext=function()return true end
		p.run(2);p.run(Chain.NudgeAfter+Chain.ParkAfter+.5);assert(not p.shown and p.chain.session.closed.deck,"ignored: parked for this session")
	end)

	test("beta 44 note 3: Hatch free! hides the bubble at once; the shop closed unpressed: leading again",function()
		local r=rig(snapshot({gifts={owed=true,granted={},ready="outfit"}}))
		local shop=false
		r.chain.d.shopOpen=function()return shop end
		r.run(3);r.near=true;r.run(.25);assert(r.shown)
		r.chain:tap();shop=true;r.run(.5);assert(not r.shown and r.chain.active.phase=="shop","the shop is open: no bubble")
		shop=false;r.run(.5);assert(r.chain.active.phase=="leading","closed unpressed: leading (Tap the machine!)")
		r.chain:tap();shop=true;r.run(.25)
		r.shown=true;assert(r.chain:shopCrank("outfit"));assert(not r.shown and #r.cranks==1,"pressed: the bubble goes at once")
	end)

	test("beta 46 note 14: the bubble fits its words; a head-only line sits on the pill's middle, clear of the x",function()
		local Bubble=require(client.GiftBubble)
		local L=Bubble.layout(232,0) -- "Let's try playing a game!" at 20 px ExtraBold, about
		assert(L.w==Bubble.TextX+232+Bubble.ClearX and L.textW>=232 and not L.headScaled,"as wide as the words")
		assert(L.headY+Bubble.HeadH/2==Bubble.H/2,"head only: centred on the pill")
		assert(Bubble.TextX+L.textW<=L.w-Bubble.ClearX,"the words stop short of the x")
		assert(Bubble.ClearX>=28+4,"the x is 28 px, 4 px out from the pill's edge")
		local two=Bubble.layout(150,120);assert(two.headY==Bubble.HeadY and two.subY==Bubble.SubY,"with a sub: the two-line look")
		assert(Bubble.layout(10,0).w==Bubble.MinW,"short words: the pill's least width")
		local long=Bubble.layout(900,0);assert(long.w==Bubble.MaxW and long.headScaled,"too long: the widest pill and the words shrink")
		assert(Bubble.layout(nil,nil).w==Bubble.MinW)
	end)

	-- Beta (50) notes 1 and 3 (artifacts/qa-2026-11-29-beta50, shots 86 and 89): the words say what and where; while a
	-- gift's step is up the machine glows and the paw prints lead there (GiftGuide).
	test("beta (50): the pull and the machine step name the egg and the machine; short and kid-friendly",function()
		local UICopy=require(game:GetService("ReplicatedStorage").Shared.UICopy)
		local function say(key)local t=UICopy.get(key,{pet="Bear"});assert(t~=key and not string.find(t,"{",1,true),key);return t end
		-- retention slice 3 (SLICE3-BRIEF R4 copy): "Egg time!" / "You have enough Stars"
		assert(say(Chain.Steps.pull.head)=="Egg time!"and say(Chain.Steps.pull.sub)=="You have enough Stars")
		assert(say("onbGift.atMachine")=="Open the egg machine!"and say("onbGift.atMachineSub")=="Your free egg is inside")
		for _,key in ipairs({Chain.Steps.pull.head,"onbGift.atMachine"})do assert(#say(key)<=24,key)end
		for _,key in ipairs({Chain.Steps.pull.sub,"onbGift.atMachineSub"})do assert(#say(key)<=28,key)end
		for _,key in ipairs({Chain.Steps.pull.head,"onbGift.atMachine"})do
			assert(not string.find(string.lower(say(key)),"crank",1,true)and not string.find(say(key),"one!",1,true),"specific: "..say(key))
		end
	end)
	test("beta (50): guideWant: a gift's bubble up or its lead: the glow, and prints until the machine; never shop, crank, card, park",function()
		local function want(a,near,showing)local w=Chain.guideWant(a,near,showing);return w.glow,w.trail end
		local g,t=want({step="outfit",gift="outfit",phase="invited"},false,true);assert(g and t,"the bubble up: glow and prints")
		g,t=want({step="outfit",gift="outfit",phase="invited"},true,true);assert(g and not t,"at the machine: the glow is the way")
		g,t=want({step="outfit",gift="outfit",phase="invited"},false,false);assert(not g and not t,"the bubble held back: nothing")
		g,t=want({step="outfit",gift="outfit",phase="leading"},false,nil);assert(g and t,"its lead")
		for _,phase in ipairs({"shop","cranking","reveal","parked"})do
			g,t=want({step="outfit",gift="outfit",phase=phase},false,true);assert(not g and not t,phase)
		end
		g,t=want({step="pull",phase="invited"},false,true);assert(not g and not t,"an invite is not a gift")
		g,t=want(nil,false,true);assert(not g and not t)
		-- through the chain: the bubble, the lead, the machine, the shop, and nothing once parked
		local r=rig(snapshot({gifts={owed=true,granted={},ready="outfit"}}))
		local wants={}
		r.chain.d.guide=function(w)table.insert(wants,w)end
		r.busy=true;r.run(2);assert(not wants[#wants].glow,"the need bubble up: no glow yet")
		r.busy=false;r.run(2);assert(r.shown and wants[#wants].glow and wants[#wants].trail,"the bubble: glow and prints")
		r.chain:tap();r.run(.25);assert(wants[#wants].glow and wants[#wants].trail,"leading")
		r.near=true;r.run(.25);assert(wants[#wants].glow and not wants[#wants].trail,"at the machine")
		r.chain:tap();r.run(.25);assert(r.chain.active.phase=="shop"and not wants[#wants].glow and not wants[#wants].trail,"the shop open: off")
		local off=rig(snapshot({gifts=false}));local w2={};off.chain.d.guide=function(w)table.insert(w2,w)end
		off.state.gifts=nil;off.run(1);assert(#w2>0 and not w2[#w2].glow and not w2[#w2].trail,"off: nothing")
	end)
	test("beta (50): GiftGuide: the rim breathes (still under Reduced Motion), fades, and the prints start and stop only its own",function()
		local Guide=require(client.GiftGuide)
		local f0,o0=Guide.pulse(0);assert(math.abs(f0-Guide.Fill.low)<1e-6 and math.abs(o0-Guide.Outline.low)<1e-6,"from the faint end")
		local f1,o1=Guide.pulse(Guide.Period/2);assert(math.abs(f1-Guide.Fill.high)<1e-6 and math.abs(o1-Guide.Outline.high)<1e-6)
		local fr,orr=Guide.pulse(.3,true);assert(fr==Guide.Still.fill and orr==Guide.Still.outline)
		assert(Guide.Fill.high>=.45 and Guide.Outline.high>=0,"soft: never a solid fill")
		assert(Guide.fade(0,true,Guide.Fade/2)==.5 and Guide.fade(1,false,Guide.Fade)==0 and Guide.fade(0,true,0,true)==1)
		assert(Guide.blend(.5,1)==.5 and Guide.blend(.5,0)==1)
		-- the controller: a fake trail and a model
		local now=0
		local trail={starts={},stops={}}
		function trail:active()return self.target~=nil end
		function trail:start(target)table.insert(self.starts,target);self.target=target;return true end
		function trail:stop(why)table.insert(self.stops,why);self.target=nil end
		local model=Instance.new("Model")
		local place=Vector3.new(10,4,10)
		local g=Guide.new({trail=trail,machine=function()return model end,place=function()return place end,name=function()return "Egg machine"end,
			reduced=function()return false end,clock=function()return now end})
		g:set({glow=true,trail=true})
		assert(#trail.starts==1 and trail.starts[1].guide==true and trail.starts[1].giftGuide==true and trail.starts[1].position==place,"prints to the machine")
		now+=.1;g:set({glow=true,trail=true});assert(#trail.starts==1,"one trail")
		assert(g.light and g.light.Parent==model and g.light.Adornee==model and g.light.Enabled==true,"the rim on the machine")
		now+=Guide.Fade;g:set({glow=true,trail=true});assert(g.alpha==1)
		-- at the machine: its own prints stop, the glow stays
		now+=.1;g:set({glow=true,trail=false});assert(#trail.stops==1 and g.light.Enabled)
		-- the step over: the glow fades out
		now+=.1;g:set({glow=false,trail=false})
		for _=1,10 do now+=.05;g:set({glow=false,trail=false})end
		assert(g.alpha==0 and g.light.Enabled==false,"faded out")
		-- someone else's trail (a Show me to the park) is never stopped, never replaced
		trail.target={position=Vector3.new(0,4,0)};trail.starts={};trail.stops={}
		now+=3;g:set({glow=true,trail=true});assert(#trail.starts==0,"another trail is showing: no prints over it")
		now+=.1;g:set({glow=false,trail=false});assert(#trail.stops==0,"not ours, not to the machine: kept")
		-- the lead's own trail to the machine ends with the step
		trail.target={position=place,guide=true}
		now+=.1;g:set({glow=true,trail=true});now+=.1;g:set({glow=false,trail=false})
		assert(#trail.stops==1 and trail.target==nil,"a trail to the machine ends with the step")
		-- a start that fails is tried again only after Retry
		local tries=0
		local flaky={target=nil,active=function()return false end,start=function()tries+=1;return false end,stop=function()end}
		local h=Guide.new({trail=flaky,place=function()return place end,clock=function()return now end})
		h:set({trail=true});now+=Guide.Retry/2;h:set({trail=true});assert(tries==1);now+=Guide.Retry;h:set({trail=true});assert(tries==2)
		-- no machine model: no glow, no error
		local none=Guide.new({machine=function()return nil end,clock=function()return now end});none:set({glow=true});assert(none.light==nil)
		g:destroy();assert(g.light==nil)
	end)

	-- Beta (51) note 4 (artifacts/qa-2026-11-29-beta51): "there's still no highlight or footprints to the egg machine on
	-- that step of onboarding?" The Paint gift opens at the nest, 12 to 16 studs from the machine's prompt point (Studio,
	-- beta place: the nest's landmark 15.7 from Corner.trailEnd), so near() (Chain.Near, 12) held from the first frame and
	-- guideWant never asked for prints; the trail that did start would arrive (ThingsTrail.Arrive, 8) at once.
	test("beta (51): the gift opens at the nest 14 studs from the machine: the glow, and prints until PrintsNear",function()
		local r=rig(snapshot({gifts={owed=true,granted={},ready="outfit"}}))
		local distance=14
		r.near=distance<=Chain.Near
		r.chain.d.distance=function()return distance end
		local wants={}
		r.chain.d.guide=function(w)table.insert(wants,w)end
		r.run(Chain.PaintDelay+Chain.Free+1)
		assert(r.shown and r.chain.active and r.chain.active.phase=="invited","the bubble up")
		local last=wants[#wants]
		assert(last.glow and last.trail,"at the nest: the machine glows and the prints lead there")
		-- the failing case before: near() true (within 12) and no distance dep: no prints at all
		distance=11;r.near=true;r.run(.25)
		assert(r.head=="onbGift.atMachine","the bubble says open it")
		assert(wants[#wants].glow and wants[#wants].trail,"still prints at 11 studs (they end at PrintsNear)")
		distance=Chain.PrintsNear-.5;r.run(.25)
		assert(wants[#wants].glow and not wants[#wants].trail,"at the machine: the glow alone")
		-- pure: the prints' end
		assert(Chain.printsEnd(Chain.PrintsNear)and not Chain.printsEnd(Chain.PrintsNear+.1)and Chain.printsEnd(nil,true)and not Chain.printsEnd(nil,false))
		-- GiftGuide's trail arrives inside PrintsNear (never stops on arrival and restarts on the spot)
		local Guide=require(client.GiftGuide)
		assert(Guide.Arrive<Chain.PrintsNear)
		local trail={starts={}};function trail:active()return self.target~=nil end
		function trail:start(t)table.insert(self.starts,t);self.target=t;return true end;function trail:stop()self.target=nil end
		local g=Guide.new({trail=trail,place=function()return Vector3.new(1,2,3)end,clock=function()return 0 end})
		g:set({glow=false,trail=true})
		assert(trail.starts[1].arrive==Guide.Arrive and trail.starts[1].giftGuide==true,"its own arrival distance")
		local Trail=require(client.ThingsTrail)
		assert(Trail.arriveOf({arrive=Guide.Arrive})==Guide.Arrive and Trail.arriveOf({})==Trail.Arrive and Trail.arriveOf(nil)==Trail.Arrive)
		-- the glow reads on a cream shell in daylight: a real wash and a solid rim at the breath's top
		local f,o=Guide.pulse(Guide.Period/2)
		assert(f<=.55 and o<=.05,"visible: fill "..f..", rim "..o)
	end)

	return {passed=#cases,cases=cases}
end
