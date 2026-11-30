-- The Bear leads you to the nest, the client's half (ONBOARDING-V3-BRIEF.md sections 1 and 3, Onboard "lead" and
-- "allset2"): BearNeeds with the lead on (the two-line prompts, 2 s between, "Play for Stars!" done by a round played),
-- NestLead (2a -> 2b, the nudges, the park and its chip, the pause, no pet out, a refused or lost lead, the tuck's
-- celebration), a session picking an unfinished guide back up, the end card only when all three are truly done, the
-- all-set card's timings, the trail adapter and the bubble's second line. Nothing soft-blocks; nothing times out.
-- Usage (Client): require(PlayerScripts.Client.ZZSpecs.NestLead)(PlayerScripts.Client)
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Coach=require(Shared.CoachMarks)
	local UICopy=require(Shared.UICopy)
	local Lead=require(Shared.PetLead)
	local Needs=require(client.BearNeeds)
	local NestLead=require(client.NestLead)
	local LeadTrail=require(client.LeadTrail)
	local Card=require(client.AllSetCard)
	local Bubble=require(client.NeedBubble)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b,eps)return math.abs(a-b)<=(eps or 1e-6)end
	local function with(base,t)local c=table.clone(base);for k,x in pairs(t or {})do c[k]=x end;return c end
	local function v(x,z)return Vector3.new(x,4,z)end
	local FRESH={status="Ready",coachMask=0,totalWins=1,nectar=20,stats={rounds=0},petToys={},toyUnlocks={},nest={n=0,at=1}}

	-- The controller with the game as fakes, the lead on, and a small fake server for the pet.
	local function rig(over)
		over=over or {}
		local r={state=with(FRESH,over.state or {}),owned=1,mask=over.mask or 0,marked={},trails={},acts={},chirps=0,reacts={},trailUp=false,
			gate={on=true,mode="Room",canRoam=true,idleFor=5,awayFor=0,roomFor=5,windowActive=true,railEmpty=true,parkPending=0,action="idle"},
			root=v(0,0),petAt=v(over.petX or 4,0),model={},nestAt=v(0,60),sent={},events={},toasts={},celebrations=0,beckons=0,hops=0,shows={},leads={},
			server={seq=0,actor=nil},holds={},returning=over.returning==true,leadOn=over.leadOn~=false,allSet2=over.allSet2~=false}
		r.bubble={sets={},hops=0}
		function r.bubble:set(icon,visible,words,sub)
			table.insert(self.sets,{icon=icon,visible=visible,words=words,sub=sub})
			self.icon=if visible then icon else nil;self.words=if visible then words else nil;self.sub=if visible then sub else nil
		end
		function r.bubble:hop()self.hops+=1 end
		function r.bubble:press()end
		function r.bubble:step()end
		function r.bubble:chip(on)self.chipOn=on end
		local trail={}
		function trail:lead(model,target)table.insert(r.leads,target);r.trailUp=true;return true end
		function trail:show(target)table.insert(r.shows,target);r.trailUp=true;return true end
		function trail:active()return r.trailUp end
		function trail:stop()r.trailUp=false;r.trailStops=(r.trailStops or 0)+1 end
		function trail:hold(on)table.insert(r.holds,on)end
		local leadDeps={
			send=function(kind,body)
				table.insert(r.sent,kind)
				if kind=="start"then
					if r.refuse then return end
					r.server.seq+=1
					r.lastRoute=body.route
					r.server.actor={action="leadStart",actionId=r.server.seq,startTime=r.t,lead={seq=r.server.seq,phase="start"}}
				elseif kind=="stop"or kind=="cheer"then r.server.actor=nil end
			end,
			plan=function(from,to,done)done(if r.noRoute then nil else{from,(from+to)/2,to})end,
			actor=function()return r.server.actor end,serverNow=function()return r.t end,
			pet=function()if r.petAt then return r.petAt,r.model end;return nil end,
			root=function()return r.root end,nest=function()return r.nestAt end,trail=trail,targetName=function()return "Nest"end,
			beckon=function()r.beckons+=1 end,hop=function()r.hops+=1 end,chirp=function()r.chirps+=1 end,
			event=function(name)table.insert(r.events,name)end,celebrate=function()r.celebrations+=1 end,explain=function()r.explains=(r.explains or 0)+1 end,
			toast=function(key,vars)table.insert(r.toasts,key);r.toastVars=vars end,hatchLeft=function()return r.hatchLeft end,
			keepOut=function()return r.keepOut end,segmentOk=function(a,b)if r.dry then return r.dry(a,b)end;return true end,
			solidOk=function(a,b)r.solidAsks=(r.solidAsks or 0)+1;if r.solid then return r.solid(a,b)end;return true end}
		r.needs=Needs.new({bubble=r.bubble,state=function()return r.state end,owned=function()return r.owned end,mask=function()return r.mask end,
			mark=function(id)table.insert(r.marked,id);r.mask=Coach.with(r.mask,id)end,finishIntro=function()r.mask=Coach.with(r.mask,"gardenIntro")end,
			follow=function()return true end,needs=function()return true end,returning=function()return r.returning end,
			gate=function()return r.gate end,greeting=function()return false end,inPark=function()return false end,nest=function()return r.nest~=false end,
			place=function(where)return Vector3.new(#where,0,0),where end,
			trail=function(target,how)table.insert(r.trails,{name=target.name,how=how});return true end,trailActive=function()return false end,
			trailTarget=function()return nil end,prompt=function()return r.prompt==true end,
			sayHi=function()table.insert(r.acts,"hi");return true end,playDeck=function()table.insert(r.acts,"deck");return true end,
			quiet=function()end,chirp=function()r.chirps+=1 end,react=function(id)table.insert(r.reacts,id)end,
			guide=function()return true end,words=function(id)return "W:"..id end,far=function()return true end,
			pulseDeck=function(on)r.pulse=on end,allSet=function()r.allSets=(r.allSets or 0)+1 end,firstPet=function()end,
			petShown=function()return r.petAt~=nil end,
			lead=function()return r.leadOn end,allSet2=function()return r.allSet2 end,nestOn=function()return true end,
			copy=function(key,vars)r.copyVars=r.copyVars or {};r.copyVars[key]=vars;return "C:"..key end,leadDeps=leadDeps})
		r.hatchLeft=7*3600-30
		r.t=0
		function r.run(seconds,dt)
			dt=dt or .25
			for _=1,math.max(1,math.floor(seconds/dt+.5))do r.t+=dt;r.needs:step(r.t,dt)end
		end
		-- the fake server moves the pet: run / wait as asked
		function r.phase(phase,action)
			if r.server.actor then r.server.actor.lead.phase=phase;r.server.actor.action=action;r.server.actor.startTime=r.t;r.server.actor.actionId=(r.server.actor.actionId or 0)+1 end
		end
		function r.toNest()
			-- the fun pass: the follow prompt (and the lead's start) comes at once after the pet (Lead.AfterPet)
			r.run(Needs.Return+.5);r.needs:saidHi();r.run(.5)
		end
		return r
	end
	local function has(list,x)return table.find(list,x)~=nil end
	local function count(list,x)local n=0;for _,y in ipairs(list)do if y==x then n+=1 end end;return n end

	test("lead: the three prompts in two lines; Pet, then at once Follow (paws, the pet leads), then 2 s on Play for Stars",function()
		local r=rig()
		r.run(Needs.Return+.5)
		assert(r.needs.lead==true and r.bubble.icon=="hand"and r.bubble.words=="C:onbLead.pet"and r.bubble.sub==nil,"Pet me!, one line")
		-- the onboarding fun pass: no rest after the pet (Lead.AfterPet)
		r.needs:saidHi();r.run(.25)
		assert(r.bubble.icon=="paws"and r.bubble.words=="C:onbLead.follow"and r.bubble.sub=="C:onbLead.followSub","Follow {pet}! / A new egg is waiting")
		assert(r.needs.bubbleOn=="pet")
		assert(has(r.sent,"start")and #r.lastRoute>=3,"the lead starts with the trail's route (fitted: Lead.fit)")
		for i=2,#r.lastRoute do assert(Lead.flat(r.lastRoute[i-1],r.lastRoute[i])<=Lead.Route.step,"no leg over the server's step")end
		assert(r.lastRoute[1]==r.petAt and r.lastRoute[#r.lastRoute]==r.nestAt,"from the pet to the nest")
		r.state.nest={n=0,at=1,tucked=true};r.run(Lead.Rest-.5)
		assert(r.bubble.icon==nil,"2 s of nothing after the tuck")
		r.run(1)
		assert(r.bubble.icon=="deck"and r.bubble.words=="C:onbLead.deck"and r.bubble.sub=="C:onbLead.deckSub","Let's win Stars! / Stars turn the crank!")
		r.gate.mode="Board";r.run(5)
		r.gate.mode="Room";r.run(Needs.Return+.5)
		assert(r.bubble.icon=="deck"and r.allSets==nil,"opening the deck is not enough")
		r.state.stats={rounds=1};r.run(.5)
		assert(r.allSets==1,"a field round played (the Welcome round is not counted): all set, once")
		r.run(20);assert(r.allSets==1)
	end)
	test("the fun pass: the petting screen closes and the lead asks at once (not Needs.Return); beta (50): a later hide only Lead.Quick",function()
		local r=rig()
		r.run(Needs.Return+.5)
		assert(r.bubble.icon=="hand")
		-- the petting screen opens (the greeting closes Pet me!) and stays a while
		r.gate.petting=true;r.needs:saidHi();r.run(4)
		assert(r.bubble.icon==nil and not has(r.sent,"start"),"nothing while the screen is up")
		r.gate.petting=nil;r.run(.5) -- two 0.25 s frames: the first free frame starts the 0.1 s count
		assert(r.bubble.icon=="paws"and has(r.sent,"start"),"the Bear runs out of the screen: "..tostring(r.bubble.icon))
		-- a menu later: the usual Return before the prompt comes back
		r.gate.modal=true;r.run(1);assert(r.bubble.icon==nil)
		-- beta (50) note 2 ("appear quicker"): the lead's prompt is back Lead.Quick after a hide, not Needs.Return
		assert(Lead.Quick<=.25 and Lead.Quick<Needs.Return)
		r.gate.modal=nil;r.run(.25);assert(r.bubble.icon==nil,"the first free frame starts the count")
		r.run(.25);assert(r.bubble.icon=="paws","back in Lead.Quick")
	end)
	-- Beta (50) note 2 ("this way! should be above the pet, and appear quicker"): right after the petting the pet stands
	-- in front of the player, hidden by them; the bubble waits until it is Clear studs out (or ClearWait s).
	test("beta (50): This way! waits for the pet to step out from beside the player, then hangs over it",function()
		assert(Lead.Clear>=3 and Lead.Clear<=4 and Lead.ClearWait>=.8 and Lead.ClearWait<=1.5)
		assert(NestLead.clear(v(0,0),v(2,0),0)==false and NestLead.clear(v(0,0),v(0,Lead.Clear),0)==true)
		assert(NestLead.clear(v(0,0),v(1,0),Lead.ClearWait)==true,"never longer than ClearWait")
		assert(NestLead.clear(nil,v(1,0),0)==true and NestLead.clear(v(0,0),nil,0)==true,"nothing to measure: shown")
		local r=rig({petX=1.5})
		r.run(Needs.Return+.5);r.needs:saidHi();r.run(.25)
		assert(has(r.sent,"start"),"the lead starts at once")
		assert(r.bubble.icon==nil,"the pet still beside the player: no bubble yet")
		r.petAt=v(1.5,Lead.Clear+.5);r.run(.25)
		assert(r.bubble.icon=="paws"and r.bubble.words=="C:onbLead.follow"and r.needs.bubbleOn=="pet","out in front: over the pet")
		local slow=rig({petX=1})
		slow.run(Needs.Return+.5);slow.needs:saidHi();slow.run(Lead.ClearWait+.5)
		assert(slow.bubble.icon=="paws","a pet that stays beside the player: shown after ClearWait")
	end)
	test("beta 39: the first petting visit is a latch from Pet me! to its burst, not the open prompt the greeting closes",function()
		local r=rig()
		assert(not r.needs:firstCuddle(),"not before the guide starts")
		r.run(Needs.Return+.5)
		assert(r.bubble.words=="C:onbLead.pet"and r.needs:firstCuddle(),"Pet me! open: the screen opening now is the first visit")
		-- a focus frame (a refused first try included) closes Pet me! before the screen reads it: still the first visit
		r.gate.petting=true;r.needs:saidHi();r.run(1)
		assert(r.needs.open~="needHi"and r.needs:firstCuddle(),"the greeting closed Pet me!; the first visit is still owed")
		r.gate.petting=nil;r.run(.5)
		assert(r.needs:firstCuddle(),"Back before any burst: the next visit is still the first")
		r.needs:firstCuddleDone()
		assert(not r.needs:firstCuddle(),"its burst spends it");r.run(5);assert(not r.needs:firstCuddle(),"never again")
		-- a pet already said hi to (saved) before this session's guide started: no first visit
		local said=rig({mask=Coach.with(0,"needHi")});said.run(Needs.Return+.5)
		assert(said.needs.guide==true and not said.needs:firstCuddle(),"Pet me! already done")
		-- a returning save gets no guide, so none
		local back=rig({returning=true});back.run(Needs.Return+.5);assert(not back.needs:firstCuddle())
		-- all set (or the controller gave up): none
		local done=rig();done.run(Needs.Return+.5);done.needs.allSet=true;assert(not done.needs:firstCuddle())
		local dead=rig();dead.run(Needs.Return+.5);dead.needs:abandon();assert(not dead.needs:firstCuddle())
	end)
	test("2a: taken by the server with a chirp; the prints follow the pet; the look back beckons every 2.5 s with the bubble's hop",function()
		local r=rig()
		r.run(Needs.Return+.5);r.needs:saidHi()
		local chirps=r.chirps
		r.run(Lead.Rest+.5)
		assert(r.chirps==chirps+1,"the chirp as it hops once: "..(r.chirps-chirps))
		assert(#r.leads>=1 and r.leads[1].position==r.nestAt,"the prints lead by the pet")
		r.phase("wait","leadWait");r.run(.25)
		assert(r.beckons==1 and r.hops>=1,"the first beckon")
		r.run(2);assert(r.beckons==1)
		r.run(.5);assert(r.beckons==2,"again 2.5 s later")
	end)
	test("2a closes the moment the player is within 8 of the nest (got there first too); 2b sits on the nest; the tuck celebrates once",function()
		local r=rig()
		r.toNest()
		r.root=r.nestAt+Vector3.new(0,0,-Lead.Reach+.5);r.run(.5)
		assert(r.bubble.icon=="moon"and r.bubble.words=="C:onbLead.tuck"and r.bubble.sub=="C:onbLead.tuckSub","Tuck the egg in! / It hatches in 7 h")
		assert(r.copyVars["onbLead.tuckSub"]and r.copyVars["onbLead.tuckSub"].hours==7,"beta 40: the nest's own countdown, never tomorrow")
		r.hatchLeft=20*60;r.run(.25)
		assert(r.bubble.sub=="C:onbLead.tuckSubMin"and r.copyVars["onbLead.tuckSubMin"].minutes==20,"under an hour: minutes")
		r.hatchLeft=7*3600-30;r.run(.25)
		assert(r.needs.bubbleOn=="nest","on the nest")
		-- beta (51) note 3 ("Tuck it in should also move above the bonus egg when the character approaches the egg"):
		-- over the egg while near, over the pet once they walk off, between the two where it was (no flicker)
		assert(Lead.tuckOn(nil,Lead.EggNear,true)=="nest"and Lead.tuckOn("nest",Lead.EggAway,true)=="pet")
		assert(Lead.tuckOn("nest",(Lead.EggNear+Lead.EggAway)/2,true)=="nest"and Lead.tuckOn("pet",(Lead.EggNear+Lead.EggAway)/2,true)=="pet")
		assert(Lead.tuckOn("pet",40,false)=="nest"and Lead.tuckOn("pet",nil,true)=="nest","no pet, no place: the nest")
		r.root=r.nestAt+Vector3.new(0,0,-(Lead.EggAway+1));r.run(.25)
		assert(r.needs.bubbleOn=="pet"and r.bubble.words=="C:onbLead.tuck","walked off: Tuck it in! over the pet")
		r.root=r.nestAt+Vector3.new(0,0,-(Lead.EggNear+1));r.run(.25)
		assert(r.needs.bubbleOn=="pet","between: stays")
		r.root=r.nestAt+Vector3.new(0,0,-(Lead.EggNear-1));r.run(.25)
		assert(r.needs.bubbleOn=="nest","back near: over the egg")
		assert(has(r.events,"NestReached"))
		assert(not table.find(r.marked,"needNest"),"never done by being there: the tuck closes it")
		r.run(60);assert(r.bubble.icon=="moon","still asking")
		r.state.nest={n=0,at=1,tucked=true};r.run(.5)
		assert(has(r.sent,"cheer")and r.celebrations==1 and r.toasts[1]==Lead.ToastCopy and r.toastVars.hours==7,"the jump-spin, the hearts and buzz, the toast (Sweet dreams! It hatches in 7 h.)")
		-- beta (51) note 6: the Bonus Egg's card is asked for once, with the tuck (init opens it Lead.Explain s later)
		assert(r.explains==1 and Lead.Explain>=Lead.Cheer.time+Lead.Cheer.hold,"what the Bonus Egg is, after the jump-spin")
		r.run(10);assert(r.celebrations==1 and count(r.sent,"cheer")==1,"once")
	end)
	test("a nudge holds the pet's prints (leadHold) through the server's run back, or Restart.wait if it never came; reaching the nest ends the trail",function()
		local r=rig()
		r.toNest()
		r.phase("wait","leadWait")
		r.run(Lead.Still+.25)
		assert(count(r.sent,"back")==1 and r.holds[1]==true and #r.holds==1,"held at the nudge")
		r.phase("back","leadBack");r.run(3)
		assert(#r.holds==1,"held while it runs back")
		r.phase("wait","leadWait");r.run(.25)
		assert(r.holds[2]==false,"let go once back is over")
		r.run(Lead.Still+.25)
		assert(count(r.sent,"back")==2 and r.holds[3]==true)
		r.run(Lead.Restart.wait+.25)
		assert(r.holds[4]==false,"never went back: let go after Restart.wait")
		local stops=r.trailStops or 0
		r.root=r.nestAt+Vector3.new(0,0,-Lead.Reach+1);r.run(.25)
		assert(has(r.events,"NestReached")and(r.trailStops or 0)==stops+1 and not r.trailUp,"arrived: the trail (and the pet's prints) end")
		r.run(5);assert(not r.trailUp,"not laid again")
	end)
	test("review C2: reaching the nest ends a lead the server never took (a stop); one it holds runs on to its arrival",function()
		local r=rig()
		r.refuse=true
		r.toNest()
		assert(has(r.sent,"start")and not r.needs.nestLead.acked,"sent, never taken")
		local stops=count(r.sent,"stop")
		r.root=r.nestAt+Vector3.new(0,0,-Lead.Reach+1);r.run(.25)
		assert(count(r.sent,"stop")==stops+1 and not r.needs.nestLead.leading,"not taken: stopped at the nest")
		r.run(Lead.Restart.max+1)
		assert(count(r.sent,"start")==1,"never asked again once reached")
		-- taken and running: no stop at the nest (it arrives by itself)
		local t=rig()
		t.toNest()
		t.phase("run","leadRun");t.run(.25)
		assert(t.needs.nestLead.acked)
		local before=count(t.sent,"stop")
		t.root=t.nestAt+Vector3.new(0,0,-Lead.Reach+1);t.run(.25)
		assert(count(t.sent,"stop")==before,"taken: it arrives on its own")
		-- lost when reached: stopped
		local l=rig()
		l.toNest()
		l.phase("wait","leadWait");l.run(.25)
		l.server.actor.lead.lost=true
		local s0=count(l.sent,"stop")
		l.root=l.nestAt+Vector3.new(0,0,-Lead.Reach+1);l.run(.25)
		assert(count(l.sent,"stop")==s0+1,"lost: stopped")
	end)
	test("review C6: a tap (or G) while Follow {pet}! shows lays no Show me trail; it hops the bubble and chirps",function()
		local r=rig()
		r.toNest()
		assert(r.bubble.words=="C:onbLead.follow")
		local trails,hops,chirps=#r.trails,r.bubble.hops,r.chirps
		r.run(1)
		assert(r.needs:tap()==true)
		assert(#r.trails==trails,"no Show me trail over the lead's")
		assert(r.bubble.hops>hops and r.chirps>chirps,"a hop and a chirp")
	end)
	test("review C4: an all-set card that fails to build leaves nothing on screen",function()
		local folder=Instance.new("Folder")
		local card=Card.show(folder,{reduced=function()error("boom")end,copy=function(k)return k end})
		assert(card==nil,"no card")
		assert(#folder:GetChildren()==0,"the gui (and its tap catcher) gone")
	end)
	test("nudges: still 8 s, the pet comes back with This way! for 2 s; three ignored, the fourth parks it: the chip, the next prompt, the trail lit",function()
		local r=rig()
		r.toNest()
		r.phase("wait","leadWait")
		r.run(Lead.Still+.25)
		assert(count(r.sent,"back")==1 and r.bubble.words=="C:"..Lead.ThisWayCopy,"a nudge: back, and This way!")
		r.run(Lead.ThisWay+.25);assert(r.bubble.words=="C:onbLead.follow","the headline again")
		r.run(Lead.Still*2+1)
		assert(count(r.sent,"back")==3,"three nudges: "..count(r.sent,"back"))
		r.run(Lead.Still+.5)
		assert(r.needs.nestLead.parked and has(r.events,"LeadParked")and has(r.sent,"stop"),"parked: the lead over")
		assert(r.bubble.chipOn==true,"the moon chip over the pet")
		r.run(Lead.Rest+.5)
		assert(r.bubble.icon=="deck","prompt 3 may show")
		assert(#r.shows>=1 and r.shows[#r.shows].position==r.nestAt,"the trail stays lit")
		assert(not table.find(r.marked,"needNest")and r.allSets==nil,"never done by a park")
		-- the chip: the lead again
		assert(r.needs:chipTap())
		r.run(.5)
		assert(r.bubble.icon=="paws"and r.bubble.chipOn==false,"leading again")
		assert(count(r.sent,"start")>=2)
	end)
	test("a park comes back after the deck next closes",function()
		local r=rig()
		r.toNest()
		r.phase("wait","leadWait")
		r.run(Lead.Still*4+4)
		assert(r.needs.nestLead.parked)
		r.gate.mode="Board";r.run(3)
		r.gate.mode="Room";r.run(Needs.Return+.5)
		assert(not r.needs.nestLead.parked and r.bubble.icon=="paws","the nest prompt again")
	end)
	test("paused: a menu or the deck stops the lead (the pet follows); beta (50): Lead.Quick after it closes the lead starts again",function()
		local r=rig()
		r.toNest()
		local starts=count(r.sent,"start")
		r.gate.modal=true;r.run(1)
		assert(has(r.sent,"stop")and r.bubble.icon==nil,"paused")
		r.gate.modal=nil;r.run(.25)
		assert(count(r.sent,"start")==starts,"not yet: the first free frame starts the count")
		r.run(.25)
		assert(count(r.sent,"start")==starts+1 and r.bubble.icon=="paws","on again")
		-- a station's prompt in reach only hides the bubble; the lead goes on
		local stops=count(r.sent,"stop")
		r.prompt=true;r.run(1)
		assert(r.bubble.icon==nil and count(r.sent,"stop")==stops,"hidden, still leading")
	end)
	test("no pet out: no leader; 2b's bubble on the nest with today's trail from the player",function()
		local r=rig()
		r.toNest()
		r.petAt=nil;r.run(.5)
		assert(r.bubble.icon=="moon"and r.needs.bubbleOn=="nest","on the nest")
		assert(has(r.sent,"stop"),"the lead is over")
		assert(#r.shows>=1,"today's trail from the player")
		r.petAt=v(3,3);r.run(.5)
		assert(r.bubble.icon=="paws","a pet out again leads")
	end)
	test("refused: asked again with a backoff; after three tries it goes on without a leader (2b on the nest); never done",function()
		local r=rig()
		r.refuse=true
		r.toNest()
		r.run(30)
		assert(count(r.sent,"start")==Lead.Restart.tries,"three tries: "..count(r.sent,"start"))
		-- beta (51) note 3: leaderless and far from the nest, 2b hangs over the pet; near it, over the egg
		assert(r.bubble.icon=="moon"and r.needs.bubbleOn=="pet","leaderless, far: over the pet")
		r.root=r.nestAt+Vector3.new(0,0,-Lead.EggNear+.5);r.run(.25)
		assert(r.needs.bubbleOn=="nest","leaderless, near: over the egg")
		assert(not table.find(r.marked,"needNest"))
		local s=rig();s.noRoute=true;s.toNest();s.run(30)
		assert(count(s.sent,"start")==0 and s.bubble.icon=="moon","no dry way: no start at all, the nest prompt on the nest")
	end)
	test("lost (poofed to the player off the route): a new route from where the pet stands",function()
		local r=rig()
		r.toNest()
		r.run(.25)
		local starts=count(r.sent,"start")
		r.server.actor.lead.lost=true
		r.run(.25)
		assert(count(r.sent,"start")==starts+1,"a new start")
		r.run(3);assert(count(r.sent,"start")==starts+1,"once")
	end)
	test("a session that ends mid-guide resumes from its saved facts; a veteran or a finished guide gets none",function()
		local hi=Coach.with(0,"needHi")
		local r=rig({returning=true,mask=hi,state={coachMask=hi}})
		r.run(Needs.Return+.5)
		assert(r.needs.resumed==true and r.bubble.icon=="paws","picked up at the nest")
		local vet=rig({returning=true,mask=hi,state={coachMask=hi,totalWins=Coach.VeteranWins}})
		vet.run(5);assert(vet.bubble.icon==nil,"a veteran: none")
		local done=Coach.with(Coach.with(hi,"needNest"),"needDeck")
		local fin=rig({returning=true,mask=done,state={coachMask=done,stats={rounds=2},nest={n=1,at=1,tucked=true}}})
		fin.run(5);assert(fin.bubble.icon==nil and fin.allSets==nil,"finished: none")
		local early=rig({returning=true,mask=0,state={coachMask=0}})
		early.run(5);assert(early.bubble.icon==nil,"never started (returning by the old rule): none")
		assert(Needs.resumable({coachMask=hi,totalWins=0,stats={rounds=0}})and not Needs.resumable(nil),"right after the Welcome round (not counted): resumable")
	end)
	test("the end card waits for all three truly done, in the garden with nothing open; never while parked",function()
		local r=rig()
		r.toNest()
		r.phase("wait","leadWait")
		r.run(Lead.Still*4+4)
		assert(r.needs.nestLead.parked)
		r.state.stats={rounds=1};r.run(5)
		assert(r.allSets==nil,"the nest parked: not all set")
		r.state.nest={n=0,at=1,tucked=true};r.gate.modal=true;r.run(1)
		assert(r.allSets==nil,"a menu open: it waits")
		r.gate.modal=nil;r.run(Needs.Return+Lead.Rest+.5)
		assert(r.allSets==1,"then all set")
		assert(Needs.trulyDone(Needs.facts(with(FRESH,{stats={rounds=1},nest={tucked=true,n=0,at=1}}),{saidHi=true}),true))
		assert(not Needs.trulyDone(Needs.facts(with(FRESH,{stats={rounds=1}}),{saidHi=true}),true))
		assert(Needs.trulyDone(Needs.facts(with(FRESH,{stats={rounds=1},nest=nil}),{saidHi=true}),false),"the nest off in this world")
	end)
	test("lead off: today's guide (one line, the deck opening closes Play for Stars)",function()
		local r=rig({leadOn=false,allSet2=false})
		r.run(Needs.Return+.5)
		assert(r.needs.lead==false and r.bubble.words=="W:needHi"and r.bubble.sub==nil)
		assert(r.needs.nestLead==nil)
	end)

	-- NestLead alone: the trail adapter, a refused start's backoff, the finish without a tuck.
	test("the trail adapter: the trail starts as a guide, then leadBy the pet (trail2); refused (off): today's trail; hold; stop ends the lead",function()
		local calls={}
		local function fake(glow)
			local t={}
			function t:start(target)table.insert(calls,"start");self.target=target;return true end
			function t:active()return self.target~=nil end
			function t:stop()table.insert(calls,"stop");self.target=nil;self.leader=nil end
			function t:leadBy(model)
				table.insert(calls,"leadBy:"..(if model==nil then "nil"else "pet"))
				if not glow or not self.target then return false end
				self.leader=model;return true
			end
			function t:leadHold(on)table.insert(calls,"hold:"..tostring(on))end
			return t
		end
		-- trail2 on
		local on=fake(true)
		local a=LeadTrail.new({things=on})
		local target={position=v(0,0),name="Nest"}
		assert(a:lead({},target)and a.mode=="lead"and a:active())
		assert(table.find(calls,"start")<table.find(calls,"leadBy:pet"),"started before leadBy")
		assert(on.target.guide==true and on.target.position==target.position and target.guide==nil,"a guide trail; the caller's target untouched")
		a:hold(true);a:hold(false)
		assert(table.find(calls,"hold:true")and table.find(calls,"hold:false"))
		table.clear(calls);a:stop()
		assert(calls[1]=="leadBy:nil"and calls[2]=="stop"and not a:active(),"leadBy(nil), then stop")
		-- trail2 off: leadBy refuses, the started trail is today's; hold does nothing
		table.clear(calls)
		local off=fake(false)
		local b=LeadTrail.new({things=off})
		assert(b:lead({},target)and b.mode=="show"and b:active())
		b:hold(true);assert(not table.find(calls,"hold:true"),"no hold off")
		table.clear(calls);b:stop();assert(calls[1]=="stop"and #calls==1)
		-- no pet: today's trail from the player; another caller's trail is never stopped
		local c=LeadTrail.new({things=on})
		table.clear(calls)
		assert(c:show(target)and calls[#calls]=="start"and on.target==target)
		on:start({position=v(9,9)})
		assert(not c:active(),"Show me elsewhere took it over");table.clear(calls);c:stop();assert(#calls==0)
		on:stop()
		assert(LeadTrail.leader({{},{leadBy=1},on})==on,"only a method counts")
		assert(LeadTrail.new({things=on}):lead(nil,target)and on.target==target,"no model: today's")
	end)
	test("the all-set card's clock: the pop, three small stamps 0.08 s apart, the punched title, the sub-line and button, 5 s; closes after 0.4 s",function()
		assert(Card.cardScale(.1)==nil and near(Card.cardScale(Card.T.card),.85)and Card.cardScale(1)==1)
		local peak=0
		for i=0,30 do peak=math.max(peak,Card.cardScale(Card.T.card+i*.01)or 0)end
		assert(near(peak,1.05,.01),"0.85 -> 1.05 -> 1.0")
		-- the onboarding fun pass: 44 px stamps, 0.08 s apart (were 64 px, 0.2 s), the title right after them
		assert(Card.Size.stamp==44)
		for i,at in ipairs({.3,.38,.46})do
			assert(Card.stampScale(i,at-.01)==nil and near(Card.stampScale(i,at),1.4)and Card.stampScale(i,at+.12)==1,"stamp "..i)
		end
		assert(Card.titleScale(.59)==nil and near(Card.titleScale(.6),1.45)and Card.titleScale(1.2)==1)
		assert(Card.T.title>=Card.T.stamps[3]+Card.T.stamp and Card.T.gift>Card.T.title and Card.T.sub>Card.T.gift,"stamps, title, gift, words")
		assert(Card.sweep(.8,false)and Card.sweep(.8,true)==nil and Card.sweep(2,false)==nil,"one sweep; none under Reduced Motion")
		-- beta 60 row 14: no gift, closable a second after the button (T.sub), was 0.4 s
		assert(not Card.closable(.4)and not Card.closable(Card.T.sub+.99)and Card.closable(Card.T.sub+1)and not Card.over(4.9)and Card.over(5))
		local due=Card.due(Card.Cues,-1,.31)
		assert(#due==2 and due[1].cue=="charge"and due[2].speed==1.12,"charge at 1.0, then 1.12")
		local later=Card.due(Card.Cues,.5,.65)
		assert(#later==1 and later[1].cue=="rarity_common")
		assert(#Card.due(Card.Buzz,-1,1)==5 and Card.Buzz[5].haptic=="pop")
		assert(Card.Bubbles==24 and Card.Dots==16 and #Card.Confetti==4)
		for _,stamp in ipairs(Card.Stamps)do assert(UICopy.get(stamp.key)~=stamp.key,stamp.key)end
		assert(UICopy.get("onbAllSet.title")=="You're all set!"and UICopy.get("onbAllSet.sub",{pet="Bear"})=="Bear loves it here."
			and UICopy.get("onbAllSet.next")=="What's next?")
		-- the button: "Hatch one!" (to the egg machine) when the Stars cover the cheapest egg, else "What's next?"
		assert(Card.buttonKey(true)=="onbAllSet.hatch"and Card.buttonKey(false)=="onbAllSet.next"and Card.buttonKey(nil)=="onbAllSet.next")
		assert(UICopy.get("onbAllSet.hatch")=="Hatch one!")
		for i=1,Card.Bubbles do local x,delay,speed=Card.particle(i,Card.Bubbles,"bubble");assert(x>=0 and x<1 and delay>=0 and speed>0)end
	end)
	test("the bubble's second line: a width for the longer line, and the sub-line shown only with two lines",function()
		assert(Bubble.wordWidth("Follow Bear!",nil,"A new egg is waiting")>Bubble.wordWidth("Follow Bear!",nil))
		local ok,b=pcall(function()return Bubble.new({parent=Instance.new("Folder"),world=Instance.new("Folder"),adornee=function()return nil end})end)
		assert(ok and b,tostring(b))
		b:set("paws",true,"Follow Bear!","A new egg is waiting")
		assert(b.subline.Visible==true and b.subline.Text=="A new egg is waiting")
		b:set("hand",true,"Pet Bear!")
		assert(b.subline.Visible==false,"one line")
		b:chip(true);assert(b.chipOn==true)
		b:destroy()
	end)
	-- Beta (40), Spencer: "the pet runs thru meshes when showing you to something".
	test("beta 40: the route it sends goes round the bushes the navmesh cannot see (every leg checked); none to go round, as before",function()
		local r=rig()
		-- a bush on the straight way from the pet (2, 0) to the nest (0, 60), a reed clump further on
		local bush={id="bush 1",x=1,z=24,r=1.6,kind="plant"};local reeds={id="reeds 1",x=.5,z=44,r=.8,kind="plant"}
		r.keepOut={bush,reeds}
		r.toNest()
		assert(has(r.sent,"start")and r.lastRoute,"sent")
		for i=2,#r.lastRoute do
			assert(Lead.blocker(r.lastRoute[i-1],r.lastRoute[i],r.keepOut,Lead.Body,i==2)==nil,"leg "..i.." clear of every keep-out")
			assert(Lead.flat(r.lastRoute[i-1],r.lastRoute[i])<=Lead.Route.step)
		end
		assert(r.lastRoute[1]==r.petAt and r.lastRoute[#r.lastRoute]==r.nestAt,"from the pet to the nest")
		assert(Lead.clean(r.lastRoute,{pet=r.petAt,nest=r.nestAt,ground=function()return 4 end,clear=function()return true end,keepOut=r.keepOut}),
			"the server takes it")
		-- no keep-outs: today's fitted route
		local plain=rig();plain.toNest()
		assert(#plain.lastRoute<#r.lastRoute,"the detour added points")
		-- a detour that cannot stay dry: sent as it was (the server decides)
		local wet=rig();wet.keepOut={bush};wet.dry=function()return false end
		wet.toNest()
		assert(wet.lastRoute and #wet.lastRoute==#plain.lastRoute,"no dry detour: today's route")
	end)
	test("beta 41 review: a detour keeps clear of solids too (the client's sweep): a wall on the near side, it goes the other",function()
		local r=rig({petX=2})
		local bush={id="bush 1",x=1,z=24,r=1.6,kind="plant"}
		r.keepOut={bush}
		-- the straight way passes the bush on its +x side; a wall there
		r.solid=function(a,b)return a.X<3 and b.X<3 end
		r.toNest()
		assert(r.lastRoute and(r.solidAsks or 0)>0,"the solid check is asked")
		for i,p in ipairs(r.lastRoute)do
			assert(p.X<3,"never in the wall")
			if i>1 then assert(Lead.blocker(r.lastRoute[i-1],p,r.keepOut,Lead.Body,i==2)==nil)end
		end
		-- the pure join: no checks, nil; either refusing refuses
		assert(NestLead.legOk(nil,nil)==nil)
		local yes,no=function()return true end,function()return false end
		assert(NestLead.legOk(yes,yes)(v(0,0),v(0,1))and not NestLead.legOk(yes,no)(v(0,0),v(0,1))and not NestLead.legOk(no,nil)(v(0,0),v(0,1)))
		assert(NestLead.legOk(nil,yes)(v(0,0),v(0,1)))
	end)
	return{passed=#cases,cases=cases}
end
