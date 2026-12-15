-- Beta (64) rows 2 and 3 (artifacts/qa-2026-11-30-beta64/FEEDBACK.md; Spencer: "Free egg should be like above the egg
-- machine? And the bear should run to it when we enter the plaza area?" and "we shouldn't be able to close the free
-- egg! Thing above the bear, so we can't skip onboarding / And the game one too"). The client half, fake deps only:
--   * GiftChain: the course's own bubbles (the first gift, "Let's learn to play!") are locked: no "x", a close does
--     nothing, ignored they hop again and never park, a stray lead keeps its bubble, a deck tap or a refused crank
--     rests them LockedRest s; the gift's bubble hangs over the machine; out of the course everything is as before
--   * GiftBubble: the anchor's height over the machine is exact; the "x" is not drawn on a locked bubble
--   * GiftBearRun: the plaza, the ask, the server's answer, the stop (only its own lead), the backoff and give-up
--   * EggCorner: the Bear's spot by the machine and the plaza around it
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.Beta64Onboard)(PlayerScripts.Client).
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Chain=require(client.GiftChain)
	local Bubble=require(client.GiftBubble)
	local Run=require(client.GiftBearRun)
	local Corner=require(Shared.EggCorner)
	local Layout=require(Shared.HollowWorldLayout)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function flat(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end

	-- A save in the course (Onboard `teach` and `order3` on, owed the chain, not graduated) with the Outfit gift ready.
	local function course(over)
		local s={nectar=0,totalWins=0,coachMask=0,teachMask=0,stats={rounds=0},toyUnlocks={},
			gifts={owed=true,granted={},ready="outfit"}}
		for k,v in pairs(over or {})do s[k]=v end
		return s
	end
	local function rig(state,opts)
		opts=opts or {}
		local r={state=state,now=0,gate=nil,busy=false,near=false,shown=false,head=nil,look=nil,hops=0,ribbon=false,
			leads={},cranks={},shops={},refusals={},parked=0,order3=opts.order3~=false,teach=opts.teach~=false,deck=opts.deck==true,
			distance=40}
		r.chain=Chain.new({state=function()return r.state end,clock=function()return r.now end,gate=function()return r.gate end,
			busy=function()return r.busy end,near=function()return r.near end,distance=function()return r.distance end,
			bubble={set=function(v,h,_,look)r.shown=v==true;if v then r.head=h;r.look=look end end,hop=function()r.hops+=1 end},
			openShop=function(kind)table.insert(r.shops,kind)end,teach=function()return r.teach end,order3=function()return r.order3 end,
			deckNext=function()return r.deck end,
			ribbon=function(v)r.ribbon=v end,row=function()end,lead=function(t)table.insert(r.leads,t)end,
			crank=function(kind,done)table.insert(r.cranks,{kind=kind,done=done})end,replay=function()end,
			refused=function(why)table.insert(r.refusals,why)end,event=function(n)if n=="GiftParked"then r.parked+=1 end end,
			mask=function()return 0 end,park=function()return true end,
			-- slice N1 (SLICE-N1-PLAN 2): with gifthere off the first gift is "Come with me!" over the Bear (SliceN1 spec);
			-- these pins keep the beta 64 path it falls back to when the Bear cannot lead (deps.come false)
			come=function()return opts.come==true end})
		function r.run(seconds)
			local t=0
			while t<seconds-1e-9 do r.now+=.25;t+=.25;r.chain:step(r.now)end
		end
		return r
	end

	test("pure: locked only in the course (held) and only the first gift and the deck invite",function()
		local f=Chain.facts(course(),{teach=true,order3=true})
		assert(f.held==true)
		assert(Chain.locked("outfit",f)and Chain.locked("paint",f)and Chain.locked("deck",f))
		assert(not Chain.locked("toy",f)and not Chain.locked("snack",f)and not Chain.locked("park",f)and not Chain.locked("unseen",f))
		assert(not Chain.locked("outfit",Chain.facts(course(),{teach=true,order3=false})),"order3 off: as before")
		assert(not Chain.locked("outfit",Chain.facts(course(),{teach=false,order3=true})),"teach off: as before")
		assert(not Chain.locked(nil,f)and not Chain.locked("outfit",nil))
		local o=Chain.bubbleOptions({locked=true,gift="outfit"});assert(o.locked and o.machine,"the gift: no x, over the machine")
		local d=Chain.bubbleOptions({locked=true,step="deck"});assert(d.locked and not d.machine and d.icon=="deck","the deck invite: no x, over the Bear, a Pocket Deck icon (beta 67)")
		local n=Chain.bubbleOptions({gift="toy"});assert(not n.locked and not n.machine,"a later gift: as before")
		assert(not Chain.bubbleOptions(nil).locked)
	end)

	test("row 3: the first gift's bubble has no x, a close does nothing, ignored it hops again and never parks",function()
		local r=rig(course())
		r.run(3)
		assert(r.shown and r.head=="onbGift.paint"and r.chain.active.step=="outfit"and r.chain.active.locked)
		assert(r.look and r.look.locked==true and r.look.machine==true,"row 2: over the machine; row 3: no x")
		r.chain:close();r.run(.25)
		assert(r.chain.active and r.shown and r.parked==0,"a close that still arrives does nothing")
		r.run(Chain.NudgeAfter+Chain.ParkAfter*4)
		assert(r.chain.active and r.chain.active.step=="outfit"and r.shown and r.parked==0,"never parked for being ignored")
		assert(r.hops>=4,"it hops again instead ("..r.hops..")")
		assert(not r.ribbon,"no ribbon on the dial while its bubble is up")
		assert(r.chain:park("x")==nil and r.chain.active,"park itself refuses a locked step")
	end)

	test("row 3: a lead that strays or stalls keeps its bubble over the machine; at the machine the tap opens the shop",function()
		local r=rig(course())
		r.run(3);assert(r.chain:tap()and r.leads[1]=="Eggs"and r.chain.active.phase=="leading")
		r.distance=40;r.run(1);r.distance=60;r.run(Chain.LeadPark+5)
		assert(r.chain.active and r.chain.active.phase=="leading"and r.shown and r.head=="onbGift.paint"and r.parked==0,
			"walking away or standing still never parks it")
		assert(r.look.machine,"still over the machine")
		r.near=true;r.run(Chain.NudgeAfter+Chain.ParkAfter+1)
		assert(r.chain.active and r.shown and r.head=="onbGift.atMachine"and r.parked==0,"untapped at the machine: it stays")
		assert(r.chain:tap()and r.shops[1]=="outfit","the bubble still opens the gift")
	end)

	test("row 3: a refused crank rests the gift's bubble, then it asks again",function()
		local r=rig(course())
		r.run(3);r.near=true;r.chain:tap()
		assert(r.chain:shopCrank("outfit")and #r.cranks==1)
		r.cranks[1].done("Rejected","Busy")
		assert(r.chain.active==nil and r.refusals[1]=="Busy")
		r.run(Chain.LockedRest-2);assert(r.chain.active==nil,"resting")
		r.run(4);assert(r.chain.active and r.chain.active.step=="outfit"and r.shown,"back after its rest, never the session")
	end)

	test("row 3: \"Let's learn to play!\" has no x, never parks, and a tap rests it until the lesson is done",function()
		local r=rig(course({gifts={owed=true,granted={outfit=true}}}),{deck=true})
		r.run(3)
		assert(r.chain.active and r.chain.active.step=="deck"and r.head=="teach.deckLearn"and r.look.locked and not r.look.machine)
		r.chain:close();r.run(Chain.NudgeAfter+Chain.ParkAfter*3)
		assert(r.chain.active and r.chain.active.step=="deck"and r.parked==0,"no close, no ignore")
		assert(r.chain:tap()and r.leads[#r.leads]=="Deck"and r.chain.active==nil,"a tap opens the deck")
		r.run(Chain.LockedRest-2);assert(r.chain.active==nil,"resting while the lesson runs")
		r.run(4);assert(r.chain.active and r.chain.active.step=="deck","not done: it asks again")
		r.deck=false;r.run(.5);assert(r.chain.active==nil,"the lesson done: gone")
	end)

	test("out of the course everything is as before: an x parks, an ignored bubble parks",function()
		local r=rig(course(),{order3=false})
		r.run(3);assert(r.shown and not r.look.locked and not r.look.machine)
		r.chain:close();assert(r.chain.active==nil and r.parked==1,"x: parked")
		local g=rig(course(),{order3=false})
		g.run(3+Chain.NudgeAfter+Chain.ParkAfter+.5);assert(g.chain.active==nil and g.parked==1,"ignored: parked")
		-- graduated mid-step: the lock lets go on the next step
		local s=rig(course());s.run(3);assert(s.chain.active.locked)
		s.order3=false;s.run(.25);assert(not s.chain.active.locked)
	end)

	test("row 2: the Bear runs for a locked gift from its invite until it cranks",function()
		assert(Chain.runWanted({locked=true,gift="outfit",phase="invited"}))
		for _,phase in ipairs({"nudged","leading","shop","cranking"})do assert(Chain.runWanted({locked=true,gift="outfit",phase=phase}),phase)end
		assert(not Chain.runWanted({locked=true,gift="outfit",phase="reveal"}),"its card: the Bear goes back to following")
		assert(not Chain.runWanted({locked=true,step="deck",phase="invited"}),"the deck invite: no run")
		assert(not Chain.runWanted({gift="toy",phase="invited"}),"a later gift: no run")
		assert(not Chain.runWanted(nil))
	end)

	test("row 2: the bubble over the machine stands still (exact height); no x on a locked bubble",function()
		local at=Vector3.new(1,20,3)
		assert(Bubble.targetY(at,"machine")==20)
		assert(Bubble.targetY(at,"ground")==20+Bubble.Height and Bubble.targetY(at,"part")==21.5)
		assert(not Bubble.closable({locked=true})and Bubble.closable({locked=false})and Bubble.closable(nil))
	end)

	test("row 2: the Bear's spot is in front of the machine, beside the prompt, inside the plaza",function()
		local spot=Corner.bearSpot()
		local frame=Corner.frame()
		local here=frame:PointToObjectSpace(spot)
		assert(here.Z>2 and math.abs(here.X)>1.5 and math.abs(here.X)<4,"in front (+Z), beside the prompt")
		assert(flat(spot,Corner.trailEnd())>=2,"clear of where the player stands")
		assert(Run.inPlaza(Corner.Spot,Layout.Hub)and Run.inPlaza(spot,Layout.Hub),"the machine and the spot are in the plaza")
		assert(not Run.inPlaza(Layout.Hub+Vector3.new(Corner.Plaza+1,0,0),Layout.Hub))
		assert(not Run.inPlaza(nil,Layout.Hub))
		assert(math.abs(Corner.giftHeight(5)-Corner.pinHeight(5))<1,"Studio check (beta 65): the gift bubble sits on the Eggs pin (not above the top edge)")
	end)

	-- GiftBearRun with fake deps: the actor's lead is what the server says.
	local function bear(over)
		local b={now=0,want=true,on=true,root=Layout.Hub,pet=Layout.Hub+Vector3.new(0,0,6),spot=Corner.bearSpot(),lead=nil,sent={},plans=0,busy=false}
		for k,v in pairs(over or {})do b[k]=v end
		b.run=Run.new({on=function()return b.on end,want=function()return b.want end,root=function()return b.root end,
			pet=function()return b.pet end,hub=function()return Layout.Hub end,spot=function()return b.spot end,
			actor=function()return{lead=b.lead}end,send=function(body)table.insert(b.sent,body)end,busy=function()return b.busy end,
			plan=function(from,to,done)b.plans+=1;if b.noRoute then done(nil)else done({from,to})end end})
		function b.step(seconds)
			local t=0
			repeat b.now+=.25;t+=.25;b.run:step(b.now)until t>=(seconds or .25)-1e-9
		end
		return b
	end

	test("row 2: in the plaza the Bear is asked to run to the machine; the server's lead is ours; done: stop, once",function()
		local b=bear()
		b.step()
		assert(#b.sent==1 and b.sent[1].kind=="start"and b.sent[1].to=="machine"and #b.sent[1].route>=2)
		b.lead={seq=1,phase="run"};b.step()
		assert(b.run.state=="running")
		b.step(10);assert(#b.sent==1,"running: nothing more is asked")
		b.want=false;b.step()
		assert(#b.sent==2 and b.sent[2].kind=="stop"and b.run.state=="idle","the gift hatched: stop")
		b.step(5);assert(#b.sent==2,"once")
	end)

	test("row 2: no run out of the plaza, near its spot, with the nest lead running, or with the lead switch off",function()
		local far=bear({root=Layout.Hub+Vector3.new(Corner.Plaza+4,0,0)});far.step(3);assert(#far.sent==0 and far.plans==0)
		far.root=Layout.Hub;far.step();assert(#far.sent==1,"entering the plaza: it runs")
		local home=bear();home.pet=home.spot+Vector3.new(1,0,1);home.step(3);assert(#home.sent==0,"already by the machine")
		local busy=bear({busy=true});busy.step(3);assert(#busy.sent==0,"the nest's lead runs")
		local off=bear({on=false});off.step(3);assert(#off.sent==0)
		local none=bear();none.spot=nil;none.step(3);assert(#none.sent==0,"no machine")
	end)

	test("row 2: never stuck: a refused start is asked again with a backoff, then the Bear just stays with the player",function()
		local b=bear()
		b.step();assert(#b.sent==1)
		b.step(Run.Ack+.25);assert(b.run.state=="idle"and b.run.tries==1,"no lead: refused")
		local asked=#b.sent
		b.step(Run.Backoff[1]+.5);assert(#b.sent==asked+1,"asked again after the backoff")
		b.step(60);assert(b.run.retryAt==math.huge and b.run.tries==#Run.Backoff+1,"given up for the session")
		local sent=#b.sent;b.step(30);assert(#b.sent==sent)
		b.want=false;b.step();assert(#b.sent==sent,"never a stop for a lead it does not hold")
		local n=bear({noRoute=true});n.step(Run.Backoff[1]+Run.Backoff[2]+Run.Backoff[3]+3)
		assert(#n.sent==0 and n.run.retryAt==math.huge,"no route: given up, nothing sent")
	end)

	test("row 2: a lead the server ended (the owner walked off) may be asked again a little later; another's is never stopped",function()
		local b=bear()
		b.step();b.lead={seq=4};b.step();assert(b.run.state=="running")
		b.lead=nil;b.step();assert(b.run.state=="idle")
		b.step(Run.Again+.5);assert(#b.sent==2 and b.sent[2].kind=="start","asked again")
		b.lead={seq=5};b.step();assert(b.run.state=="running")
		b.lead={seq=9};b.step();assert(b.run.state=="idle","another lead took the pet")
		b.want=false;local sent=#b.sent;b.step();assert(#b.sent==sent,"not ours: no stop")
		local capped=bear();capped.run.starts=Run.MaxStarts;capped.step(5);assert(#capped.sent==0,"a bounded number of runs")
	end)

	test("code review (beta 65): a run the server lost (poofed off its route) ends: stop, then asked again after Again",function()
		local b=bear()
		b.step();b.lead={seq=3,phase="run"};b.step();assert(b.run.state=="running")
		b.lead={seq=3,phase="wait",lost=true};b.step()
		assert(#b.sent==2 and b.sent[2].kind=="stop"and b.run.state=="idle","lost: the run stops it (it waited by the player forever)")
		b.step(Run.Again*.5);assert(#b.sent==2,"not again before Again")
		b.lead=nil -- the server took the stop
		b.step(Run.Again);assert(#b.sent==3 and b.sent[3].kind=="start","asked again after Again")
		b.lead={seq=4,phase="run"};b.step();assert(b.run.state=="running"and b.run.seq==4)
		-- lost every time: the MaxStarts cap still ends it
		local l=bear()
		for seq=1,Run.MaxStarts+3 do
			l.step(Run.Again+.5)
			if l.run.state=="sent"then l.lead={seq=seq,phase="run"};l.step();l.lead={seq=seq,phase="wait",lost=true};l.step();l.lead=nil end
		end
		local starts=0;for _,body in ipairs(l.sent)do if body.kind=="start"then starts+=1 end end
		assert(starts==Run.MaxStarts,"bounded: "..starts)
		l.step(30);local sent=#l.sent;l.step(30);assert(#l.sent==sent,"then it stays with the player")
	end)

	return {passed=#cases,cases=cases}
end
