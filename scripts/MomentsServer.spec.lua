-- Slice M1 Cute moments batch 1 (artifacts/handoff-2026-12/PLAN-G2-M1-R1.md M1, its architect table; FABLE-BRIEFS 2),
-- the server and shared halves:
--   rules     Shared.PetMoments: the names, the 45 s gap and each cooldown, the rates, the copycat's 3 jumps in 4 s, the
--             helmet's third reveal, the budget tiers (level 1 no particles or butterfly, level 2 / Reduced the face),
--             the gate's order, the zoomies pose (lean into the turn, flop, pop; Reduced: the face)
--   zoomies   GardenMoments.zoomiesDue: only a snack or a won round causes it, its wait, life, cooldown and the 45 s
--             gap, one roll a cause; plan: every lap point and stretch through the check, else the small circle, else
--             none; GardenState:zoomies runs it (a "play" with the laps, the skid and the flop), refuses a busy pet,
--             follows after, and an owner who walks off ends it; the host decides it from the cause, records the
--             cooldown and sends pet_moment "zoomies"
--   hold      GardenState:momentHold: at most 20 s, a moving owner does not pull it away, a call or the leash does;
--             momentEnd; the real GardenIntent listener (holdGate: off, before the first petting, the deck, the gap)
--   /moment   parse, TestReply's word, the real chat handler (zoomies on the server, the rest to the client)
--   events    pet_moment (one name, a `name` field) from "shown", capped; the scan's count still at 70 or under
-- Offline: DASH_SPECS="MomentsServer" python scripts/run_dash_server_specs.py
return function(server,offline)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Alive=require(Shared.Alive)
	local Flags=require(Shared.FeatureFlags)
	local Moments=require(Shared.PetMoments)
	local Activity=require(Shared.GardenActivity)
	local KeepOut=require(Shared.GardenKeepOut)
	local Garden=require(server.GardenState)
	local GM=require(server.GardenMoments)
	local Reply=require(server.TestReply)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b,e)return math.abs(a-b)<(e or 1e-6)end
	local function flat(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end
	local attr=Alive.attribute("moments")
	local was=workspace:GetAttribute(attr)
	local function on(v)workspace:SetAttribute(attr,v==true)end

	local OWNER=Vector3.new(0,7,0)
	local function fixture(extra)
		local c={now=0,inputs={}}
		c.inputs[1]={petId="pip",owned=true,alive=true,characterId=1,mode="Room",position=OWNER,anchor=Vector3.new(2.6,4.025,3),yaw=0,charmVisible=true}
		for k,v in pairs(extra or {})do c.inputs[1][k]=v end
		c.garden=Garden.new({now=function()return c.now end,publish=function(snapshot)c.snapshot=snapshot end,validFocus=function()return true end,
			sharedToyEnabled=false,validWander=function(_,candidate)return candidate end})
		function c:step(dt)self.now+=dt;self.garden:step(dt,self.inputs)end
		function c:run(seconds)for _=1,math.floor(seconds/.5+.5)do self:step(.5)end end
		function c:actor()return self.garden.actors[1]end
		c:step(.5);c:run(2)
		return c
	end
	local function ring(centre,radius,steps,y)
		local out={}
		for i=1,steps do local a=i*2*math.pi/steps;table.insert(out,Vector3.new(centre.X+math.sin(a)*radius,y,centre.Z+math.cos(a)*radius))end
		return out
	end

	local ok,problem=pcall(function()
		-- ── Rules ───────────────────────────────────────────────────────────────────────────────────────────────────
		test("rules: six names, the 45 s gap, each cooldown and rate; Alive `moments` declared, off live, on beta/Studio",function()
			assert(#Moments.Names==9 and Moments.known("hiccups")and Moments.known("peeker")and not Moments.known("bellyflop")and not Moments.known(nil)) -- batch 2 added three
			assert(Moments.Gap==45 and Moments.Cooldown.copycat==20 and Moments.Cooldown.sneeze==90 and Moments.Cooldown.helmet==600
				and Moments.Cooldown.butterfly==240 and Moments.Cooldown.zoomies==180 and Moments.Cooldown.hiccups==300)
			assert(Moments.Rate.copycat==1 and near(Moments.Rate.sneeze,.5)and near(Moments.Rate.helmet,.1)and near(Moments.Rate.butterfly,.2)
				and near(Moments.Rate.zoomies,1/6))
			assert(Moments.HoldMax==20 and Moments.Near==20 and Moments.CopycatNear==12 and Moments.ButterflyNear==14 and Moments.SneezeWeight==8)
			assert(table.find(Alive.Features,"moments")and Alive.Defaults.moments==false and Alive.BetaDefaults.moments==true and Flags.AliveMoments==true)
			assert(Moments.Server.zoomies and not Moments.Server.helmet and Moments.Hold.helmet and Moments.Hold.butterfly and not Moments.Hold.sneeze)
		end)
		test("clock: one at a time, 45 s between any two, each its own cooldown",function()
			local clock=Moments.clock()
			assert(Moments.ready(clock,"sneeze",0))
			Moments.mark(clock,"sneeze",0)
			local okGap,why=Moments.ready(clock,"hiccups",44.9);assert(not okGap and why=="Gap")
			assert(Moments.ready(clock,"hiccups",45))
			local okCool,whyCool=Moments.ready(clock,"sneeze",60);assert(not okCool and whyCool=="Cooldown")
			assert(Moments.ready(clock,"sneeze",90))
			assert(select(2,Moments.ready(clock,"nope",1000))=="Unknown")
		end)
		test("rates: r under the rate plays; the helmet always on the session's third reveal",function()
			assert(Moments.roll("sneeze",.49)and not Moments.roll("sneeze",.5))
			assert(Moments.roll("zoomies",.16)and not Moments.roll("zoomies",.17))
			assert(Moments.roll("copycat",.999))
			assert(not Moments.roll("bellyflop",0)and not Moments.roll("sneeze",nil)) -- batch 2: the peeker has a rate now
			assert(Moments.helmetRoll(3,.99)and not Moments.helmetRoll(2,.5)and Moments.helmetRoll(1,.05)and not Moments.helmetRoll(4,.2))
		end)
		test("copycat: 3 jumps inside 4 s, the list cleared after",function()
			local list={}
			assert(not Moments.jumped(list,0)and not Moments.jumped(list,1.5)and Moments.jumped(list,3.9)and #list==0)
			assert(not Moments.jumped(list,10)and not Moments.jumped(list,12)and not Moments.jumped(list,14.5),"the first fell out of the window")
			assert(Moments.jumped(list,15))
		end)
		test("budget tiers: 0 full, 1 lean (no particles, no butterfly), 2 or Reduced Motion the face only",function()
			assert(Moments.tier(0,false)=="full"and Moments.tier(1,false)=="lean"and Moments.tier(2,false)=="face"and Moments.tier(0,true)=="face")
			assert(Moments.allowed("butterfly","full")and not Moments.allowed("butterfly","lean")and not Moments.allowed("butterfly","face"))
			for _,name in ipairs({"copycat","sneeze","helmet","zoomies","hiccups"})do assert(Moments.allowed(name,"face"),name)end
			assert(Moments.particles("full")and not Moments.particles("lean")and not Moments.particles("face"))
			assert(Moments.motion("lean")and not Moments.motion("face"))
		end)
		test("gate: off, the mode, a screen, before the first petting, a growth moment, busy, playing, far, off screen",function()
			local f={on=true,mode="Room",petted=true,distance=5,onScreen=true}
			assert(Moments.blocked(f)==nil)
			local function with(k,v)local g=table.clone(f);g[k]=v;return Moments.blocked(g)end
			assert(with("on",false)=="Off"and with("mode","Board")=="Mode"and with("screen",true)=="Screen"and with("petted",false)=="FirstPet")
			assert(with("growing",true)=="Grow"and with("busy",true)=="Busy"and with("playing",true)=="Playing")
			assert(with("distance",20.5)=="Far"and with("distance",nil)=="Far"and with("onScreen",false)=="OffScreen")
			local g=table.clone(f);g.distance=13;g.near=12;assert(Moments.blocked(g)=="Far","the copycat's 12")
		end)
		test("zoomies pose: leans into the turn (14 degrees at speed), flops on its tummy, pops up; Reduced: the face",function()
			local Z=Moments.Zoom
			local run=Moments.zoomPose(1,8,3,false,1)
			assert(run.face=="joy"and near(run.roll,-Z.lean),"positive yaw rate: top leans to -X, into the turn")
			assert(near(Moments.zoomPose(1,8,-3,false,1).roll,Z.lean)and Moments.zoomPose(1,8,0,false,1).roll==0)
			local flop=Moments.zoomPose(8-.5-.4,8,0,false,1)
			assert(flop.face=="affectionate"and flop.lean>math.rad(45)and flop.hop<0 and flop.paws<0,"flat, limbs out, eyes shut")
			local pop=Moments.zoomPose(8-.2,8,0,false,1)
			assert(pop.face=="joy"and pop.hop>0)
			local reduced=Moments.zoomPose(1,8,3,true,1)
			assert(reduced.face=="joy"and reduced.roll==nil and reduced.lean==nil and reduced.hop==nil)
			assert(Moments.zoomPose(-1,8,0,false,1)==nil and Moments.zoomPose(9,8,0,false,1)==nil)
		end)

		-- ── Zoomies on the server ─────────────────────────────────────────────────────────────────────────────────
		test("zoomiesDue: only a snack or a won round; wait 4 s, good 90 s, 3 min cooldown, 45 s after a moment, one roll",function()
			local base={on=true,cause={kind="snack",at=0},now=5,petted=true,mode="Room",free=true,still=true,roll=0}
			local function due(changes)local f=table.clone(base);for k,v in pairs(changes or {})do f[k]=v end;return GM.zoomiesDue(f)end
			assert(due())
			assert(due({cause={kind="deck",at=0}}))
			local okNone,whyNone,dropNone=due({cause=false});assert(not okNone and whyNone=="NoCause"and dropNone)
			assert(select(2,due({cause={kind="pet",at=0}}))=="NoCause","nothing else causes it")
			local okWait,whyWait,dropWait=due({now=3});assert(not okWait and whyWait=="Wait"and not dropWait)
			local okStale,whyStale,dropStale=due({now=91});assert(not okStale and whyStale=="Stale"and dropStale)
			local okCool,whyCool,dropCool=due({last=-100});assert(not okCool and whyCool=="Cooldown"and dropCool)
			assert(due({last=-176}),"180 s after the last run")
			local okGap,whyGap,dropGap=due({shown=-30});assert(not okGap and whyGap=="Gap"and not dropGap)
			assert(select(2,due({free=false}))=="Busy"and not select(3,due({free=false})))
			assert(select(2,due({still=false}))=="Moving"and select(2,due({mode="Board"}))=="Mode")
			assert(select(2,due({petted=false}))=="FirstPet"and select(3,due({petted=false})))
			local okRoll,whyRoll,dropRoll=due({roll=.5});assert(not okRoll and whyRoll=="Roll"and dropRoll,"one roll a cause")
			assert(select(2,due({on=false}))=="Off")
		end)
		test("plan: every lap point and stretch through the check; else 2 laps of 2.5; else none",function()
			local centre=Vector3.new(0,4,0);local from=Vector3.new(2,4,0)
			local seen=0
			local points,laps,radius=GM.plan(centre,from,function(p)seen+=1;return p end)
			local Z=Moments.Zoom
			assert(points and laps==3 and radius==4 and #points==3*Z.steps+1,"3 laps and the skid")
			assert(seen==Z.steps+2,"each lap point once, the closing stretch, the skid")
			for i=1,3*Z.steps do assert(near(flat(points[i],centre),4,1e-4))end
			assert(near(flat(points[1],points[Z.steps+1]),0,1e-6),"the laps repeat the same checked points")
			-- a keep-out on the big circle's path (a stretch check): the small circle
			local keep={{x=0,z=4,r=.6}}
			local function check(p,prev)
				if flat(p,centre)>4.5 then return nil end
				if prev and KeepOut.hit(prev,p,keep,.3)then return nil end
				return p
			end
			local small,smallLaps,smallRadius=GM.plan(centre,from,check)
			assert(small and smallLaps==2 and smallRadius==2.5 and #small==2*Z.steps+1)
			for i=1,#small do if i>1 then assert(not KeepOut.hit(small[i-1],small[i],keep,.3),"no stretch through the keep-out")end end
			assert(GM.plan(centre,from,function()return nil end)==nil,"no ground: none")
			assert(GM.plan(centre,from,function(p)if flat(p,centre)>3 then return nil end;return p end)~=nil)
			assert(GM.plan(nil,from,check)==nil and GM.plan(centre,from,nil)==nil)
		end)
		test("GardenState:zoomies: a play of laps, skid and flop; busy refused; follows after; an owner walking off ends it",function()
			local c=fixture()
			local actor=c:actor()
			local points=GM.plan(OWNER,Activity.sample(actor,c.now).position,function(p)return Vector3.new(p.X,4.025,p.Z)end)
			actor.park={parkId="p"};assert(not c.garden:zoomies(1,points,11,1.4));actor.park=nil
			actor.call={untilTime=c.now+4};assert(not c.garden:zoomies(1,points,11,1.4));actor.call=nil
			actor.standUntil=c.now+5;assert(not c.garden:zoomies(1,points,11,1.4));actor.standUntil=nil
			assert(not c.garden:zoomies(1,{Vector3.zero},11,1.4),"two points at least")
			assert(c.garden:zoomies(1,points,11,1.4))
			assert(actor.action=="zoomies"and actor.behavior=="play")
			local length=actor.endTime-actor.startTime
			local last=actor.path[#actor.path]
			assert(near(last.duration,1.4,1e-3)and last.from[1]==last.to[1],"the flop's hold at the end")
			assert(length>3 and length<14,"about 6 to 10 s: "..length)
			c:run(2);assert(actor.action=="zoomies","decide leaves the run alone")
			local snap=c.snapshot.actors["1"];assert(snap.action=="zoomies"and type(snap.path)=="table","every screen gets it")
			c:run(length);assert(actor.action~="zoomies"and actor.behavior=="follow","follows after")
			-- an owner who walks off ends it (sync's owner-moved release; no hold)
			local d=fixture()
			local a=d:actor()
			assert(d.garden:zoomies(1,GM.plan(OWNER,Activity.sample(a,d.now).position,function(p)return p end),11,1.4))
			d.inputs[1].position=OWNER+Vector3.new(3,0,0);d.inputs[1].anchor=d.inputs[1].anchor+Vector3.new(3,0,0)
			d:step(.5);assert(a.action~="zoomies","walked off: released")
		end)
		test("host: decided from the cause alone, the ground and keep-out checked, cooldown kept, pet_moment zoomies",function()
			on(true)
			local c=fixture()
			local sent,grounds={},0
			local player={UserId=1}
			local board={mode="Room",nursery={state={lastPetAward={}}}}
			local clock=10
			local host=GM.new({garden=c.garden,boards={[player]=board},clock=function()return clock end,random={NextNumber=function()return 0 end},
				ground=function(p,anchor)grounds+=1;return Vector3.new(p.X,anchor.Y,p.Z)end,keepOut=function()return {}end,
				petted=function(b)return b.nursery.state.lastPetAward~=nil end,event=function(_,name)table.insert(sent,name)end})
			c.garden.actors[1].ownerVelocity=Vector3.zero
			host:step();assert(c:actor().action~="zoomies"and #sent==0,"no cause: nothing")
			board.momentCause={kind="snack",at=clock};clock+=1;host:step()
			assert(c:actor().action~="zoomies"and board.momentCause~=nil,"waits for the snack's beat")
			clock+=4;host:step()
			assert(c:actor().action=="zoomies"and board.momentCause==nil and board.zoomiesAt==clock and sent[1]=="zoomies")
			assert(grounds>=Moments.Zoom.steps+2,"every point asked of the ground")
			c:run(15)
			board.momentCause={kind="deck",at=clock};clock+=5;host:step()
			assert(c:actor().action~="zoomies"and board.momentCause==nil and #sent==1,"inside the 3 min cooldown: dropped")
			-- the switch off: a cause is dropped unread
			on(false);board.momentCause={kind="snack",at=clock};clock+=200;host:step();assert(board.momentCause==nil and #sent==1)
			on(true)
			-- a keep-out over the whole lawn: no ground, no run (the cause is still used: one roll)
			local blocked=GM.new({garden=c.garden,boards={[player]=board},clock=function()return clock end,random={NextNumber=function()return 0 end},
				ground=function(p,anchor)return Vector3.new(p.X,anchor.Y,p.Z)end,keepOut=function()return {{x=0,z=0,r=40}}end,
				petted=function()return true end,event=function(_,name)table.insert(sent,name)end})
			board.momentCause={kind="snack",at=clock};clock+=5;blocked:step()
			assert(c:actor().action~="zoomies"and #sent==1)
		end)

		-- ── The hold ──────────────────────────────────────────────────────────────────────────────────────────────
		test("momentHold: at most 20 s; a moving owner does not pull it away; a call ends it; follows after; momentEnd",function()
			local c=fixture()
			local actor=c:actor()
			assert(c.garden:momentHold(1,60))
			assert(actor.action=="moment"and near(actor.endTime-actor.startTime,20)and near(actor.momentUntil-c.now,20),"capped at 20")
			local at=Activity.sample(actor,c.now).position
			c.inputs[1].position=OWNER+Vector3.new(4,0,0);c:run(5)
			assert(actor.action=="moment"and flat(Activity.sample(actor,c.now).position,at)<1e-3,"the owner walked; the pet holds")
			c:run(16);assert(actor.action~="moment"and actor.momentUntil==nil,"after 20 s it follows")
			assert(c.garden:momentHold(1,5));assert(c.garden:momentEnd(1)and actor.action~="moment"and actor.momentUntil==nil)
			assert(not c.garden:momentEnd(1),"nothing to end")
			assert(c.garden:momentHold(1,8));actor.call={untilTime=c.now+4};assert(not c.garden:momentHold(1,8),"a call: refused")
			actor.call=nil
			-- another action takes over: the hold's clock goes with it
			c.garden:transition(actor,"follow",c.inputs[1].anchor,.5);assert(actor.momentUntil==nil)
			for _,k in ipairs({"park","care","dash","lead"})do
				actor[k]={};assert(not c.garden:momentHold(1,5),k);actor[k]=nil
			end
			assert(not c.garden:momentHold(1,0/0)and not c.garden:momentHold(2,5))
			assert(GM.holdSeconds(999)==20 and GM.holdSeconds(nil)==20 and GM.holdSeconds(4)==4 and GM.holdSeconds(-1)==.05)
		end)
		test("the real GardenIntent listener: moment holds (20 s cap); off, before the first petting, the deck, the gap refused",function()
			local install=offline.new.require(offline.new.client.MomentIntentListener)
			local c=fixture()
			local player={UserId=1}
			local board={mode="Room",profile={companionId="pip"},nursery={state={lastPetAward={}}}}
			local clock=0;local callback
			install({boards={[player]=board},os={clock=function()return clock end},remote={OnServerEvent={Connect=function(_,f)callback=f end}},
				garden=c.garden,input=function()return c.inputs[1]end,script={GardenMoments=server.GardenMoments,GardenCome=server.GardenCome},workspace=workspace})
			assert(type(callback)=="function")
			on(true)
			callback(player,{kind="moment",name="helmet",seconds=999})
			local actor=c:actor()
			assert(actor.action=="moment"and near(actor.endTime-actor.startTime,20),"held, at most 20 s")
			clock+=.5;callback(player,{kind="momentEnd"});assert(actor.action~="moment")
			clock+=.2;callback(player,{kind="moment",name="butterfly",seconds=6});assert(actor.action~="moment","1 s between holds")
			clock+=1;callback(player,{kind="moment",name="sneeze",seconds=6});assert(actor.action~="moment","only the helmet and the butterfly hold")
			board.nursery.state.lastPetAward=nil;clock+=2;callback(player,{kind="moment",name="butterfly",seconds=6})
			assert(actor.action~="moment","before the first petting");board.nursery.state.lastPetAward={}
			board.mode="Board";clock+=2;callback(player,{kind="moment",name="butterfly",seconds=6});assert(actor.action~="moment","the deck")
			board.mode="Room";on(false);clock+=2;callback(player,{kind="moment",name="butterfly",seconds=6});assert(actor.action~="moment","off")
			on(true);clock+=2;callback(player,{kind="moment",name="butterfly",seconds=6})
			assert(actor.action=="moment"and near(actor.endTime-actor.startTime,6))
		end)

		test("review 1: a hold refused while one (or the zoomies) runs; at most 20 s of hold a minute; momentEnd refunds",function()
			local actor={action="moment"}
			local f={on=true,name="helmet",mode="Room",petted=true,actor=actor,now=10}
			assert(select(2,GM.holdGate(f))=="Holding");actor.action="zoomies";assert(select(2,GM.holdGate(f))=="Holding")
			actor.action="follow";assert(GM.holdGate(f))
			local list={}
			assert(GM.holdGrant(list,0,999)==20);GM.holdSpend(list,0,20)
			assert(near(GM.holdUsed(list,5),20),"the running hold counts in full")
			assert(GM.holdGrant(list,21,6)==nil and select(2,GM.holdGate({on=true,name="butterfly",mode="Room",petted=true,actor=actor,now=21,holds=list}))=="Budget")
			assert(near(GM.holdGrant(list,61,6),1),"20 s of hold inside [1, 61]: 19 used, 1 left")
			assert(GM.holdGrant(list,80,6)==6 and #list==1)
			assert(GM.holdUsed(list,81)==0 and #list==0,"pruned once out of the window")
			GM.holdSpend(list,100,20);GM.holdStop(list,103)
			assert(near(GM.holdUsed(list,110),3)and near(GM.holdGrant(list,110,20),17),"momentEnd: only the held seconds count")
		end)
		test("review 1: the real listener: a client resending moment every second cannot keep the pet frozen",function()
			local install=offline.new.require(offline.new.client.MomentIntentListener)
			local c=fixture()
			local player={UserId=1}
			local board={mode="Room",profile={companionId="pip"},nursery={state={lastPetAward={}}}}
			local callback
			install({boards={[player]=board},os={clock=function()return c.now end},remote={OnServerEvent={Connect=function(_,f)callback=f end}},
				garden=c.garden,input=function()return c.inputs[1]end,script={GardenMoments=server.GardenMoments,GardenCome=server.GardenCome},workspace=workspace})
			on(true)
			local actor=c:actor()
			local held,start=0,c.now
			for _=1,120 do
				callback(player,{kind="moment",name="helmet",seconds=20})
				c:step(.5)
				if actor.action=="moment"then held+=.5 end
			end
			assert(held<=20*math.ceil((c.now-start)/60)+1,"at most 20 s a minute: "..held.." s in "..(c.now-start))
			assert(held>=19,"the first hold plays: "..held)
			local first=actor.endTime-actor.startTime
			assert(first<=20+1e-6)
		end)
		test("review 4: the switch off mid-run ends a running zoomies, not just its cause",function()
			on(true)
			local c=fixture()
			local player={UserId=1}
			local board={mode="Room",nursery={state={lastPetAward={}}}}
			local clock=0
			local host=GM.new({garden=c.garden,boards={[player]=board},clock=function()return clock end,random={NextNumber=function()return 0 end},
				ground=function(p,anchor)return Vector3.new(p.X,anchor.Y,p.Z)end,keepOut=function()return {}end,petted=function()return true end,event=function()end})
			c.garden.actors[1].ownerVelocity=Vector3.zero
			assert(host:run(player,board)and c:actor().action=="zoomies")
			clock+=1;host:step();assert(c:actor().action=="zoomies","on: the run goes on")
			on(false);clock+=1;host:step()
			assert(c:actor().action~="zoomies"and c:actor().behavior=="follow","off: the run ends at once")
			assert(not c.garden:zoomiesEnd(1),"nothing to end")
			on(true)
		end)

		-- ── /moment and the event ─────────────────────────────────────────────────────────────────────────────────
		test("/moment: parse, TestReply's word, the real chat handler (zoomies on the server, the rest to my client)",function()
			assert(GM.parse("/moment zoomies")=="zoomies"and GM.parse("  /Moment Helmet ")=="helmet"and GM.parse("/moment")=="")
			assert(GM.parse("/moments")==nil and GM.parse("moment zoomies")==nil and GM.parse(nil)==nil and GM.parse("/momentx")==nil)
			assert(Reply.Words.moment==true and Reply.classify("/moment sneeze")=="known")
			local handler=offline.new.require(offline.new.client.MomentChatHandler)
			local c=fixture()
			local player={UserId=1}
			local board={mode="Room",nursery={state={lastPetAward={}}}}
			local said,fired,chatted={},{},nil
			local reply={run=function(message,parsed,fn)
				if not parsed then return false end
				local token={done=function(text)table.insert(said,text)end,refuse=function(why)if why then table.insert(said,"refused "..tostring(why))end end}
				fn(token,parsed);return true end}
			local host=GM.new({garden=c.garden,boards={[player]=board},clock=function()return 500 end,random={NextNumber=function()return .99 end},
				ground=function(p,anchor)return Vector3.new(p.X,anchor.Y,p.Z)end,keepOut=function()return {}end,petted=function()return true end,event=function()end})
			host.remote={FireClient=function(_,to,packet)table.insert(fired,{to,packet})end}
			c.garden.moments=host
			player.Chatted={Connect=function(_,f)chatted=f end}
			handler({player=player,boards={[player]=board},board=board,garden=c.garden,reply=reply,
				script={GardenMoments=server.GardenMoments}})
			chatted("hello");assert(#said==0,"plain chat: nothing")
			on(true)
			chatted("/moment sneeze");assert(said[1]~=nil,"no reply");assert(fired[1]~=nil,"not fired: "..tostring(said[1]));assert(fired[1]and fired[1][2].kind=="play"and fired[1][2].name=="sneeze"and string.find(said[1],"playing"))
			chatted("/moment zoomies");assert(c:actor().action=="zoomies"and string.find(said[2],"playing"),"zoomies run on the server, rates ignored")
			chatted("/moment bellyflop");assert(string.find(said[3],"not played")and string.find(said[3],"hiccups")and string.find(said[3],"splash"),"names listed (batch 2 too)")
			on(false);chatted("/moment helmet");assert(string.find(said[4],"switch is off"))
			on(true)
			c.garden.moments=nil;chatted("/moment helmet");assert(string.find(said[5],"off here"))
		end)
		test("pet_moment: one event name with the moment's name; \"shown\" capped at 8 a minute; zoomies only from the server",function()
			on(true)
			local sent={}
			local player={UserId=1}
			local board={mode="Room"}
			local clock=0
			local host=GM.new({garden={},boards={[player]=board},clock=function()return clock end,event=function(_,name)table.insert(sent,name)end})
			host:receive(player,{kind="shown",name="sneeze"});assert(sent[1]=="sneeze"and board.momentShownAt==0)
			host:receive(player,{kind="shown",name="zoomies"});host:receive(player,{kind="shown",name="peeker"});host:receive(player,{kind="nope",name="sneeze"})
			assert(#sent==1)
			for _=1,20 do host:receive(player,{kind="shown",name="hiccups"})end
			assert(#sent==8,"capped")
			clock=61;host:receive(player,{kind="shown",name="copycat"});assert(#sent==9)
			on(false);host:receive(player,{kind="shown",name="copycat"});assert(#sent==9,"off: nothing")
			on(true)
			-- the source: one literal pet_moment send, with the name as its field
			local Scan=offline.new.require(offline.new.client.EventNameScan)
			local found=false
			for _,name in ipairs(Scan.direct)do if name=="pet_moment"then found=true end end
			assert(found,"pet_moment is scanned")
			assert(#Scan.direct<=70,"the scan's direct names at 70 or under: "..#Scan.direct)
		end)
	end)
	workspace:SetAttribute(attr,was)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
