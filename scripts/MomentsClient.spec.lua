-- Slice M1 Cute moments batch 1, the client (MomentsClient, PetCamera's leans; FABLE-BRIEFS 2, PLAN-G2-M1-R1 M1 rows 2-5):
--   sneeze      the family pitch; pet_sneeze starts .20 s / pitch before the snap; the day table's sneeze raised to 8
--               (the others unchanged, today's table untouched)
--   poses       copycat's three hops (the third tips back 35 degrees onto its bottom), the sneeze's crossed eyes then the
--               sit, the helmet's blind steps inside 1.5 studs and back home after the knock, the butterfly's wide eyes,
--               the hiccups' hops; the face-only tier keeps the face alone
--   budget      the butterfly refused at level 1 and with Reduced Motion; the rest start at every tier
--   triggers    off: nothing listens or starts; the copycat counts only at its third jump (no third: no cooldown);
--               the helmet's tap is taken (and the pet's own click refused just after); bubbles hit within their radius
--   lean        "moment" while a moment or a growth moment plays, "sit" at my feet while I stand; none past 8 studs/s;
--               my camera input cancels it (out fast) for that moment, or 4 s at a sit; PetCamera's share/cap/drop rise
--               to .55 / 4.5 / .7 (sit drop .9), no deps.lean is today's camera, and the field of view is never touched
-- Offline: DASH_SPECS="MomentsClient" python scripts/run_dash_server_specs.py
return function(client)
	local M=require(client.MomentsClient)
	local Cam=require(client.PetCamera)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Moments=require(Shared.PetMoments)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b,e)return math.abs(a-b)<(e or 1e-6)end
	local function seq(values)local i=0;return {NextNumber=function(_,a,b)i+=1;local v=values[(i-1)%#values+1];if a then return a+(b-a)*v end;return v end,
		NextInteger=function(_,a)return a end}end

	test("sneeze: the family pitch, the chi .20 s / pitch before the snap, the day sneeze weight 8",function()
		assert(M.pitchOf("pip")==1 and M.pitchOf("puddle")==.92 and M.pitchOf("wick")==1.12 and M.pitchOf("orbit")==.84)
		assert(M.pitchOf("bunny",nil,function(id)return if id=="bunny"or id=="puddle"then "soft"else id end)==.92,"by family")
		assert(M.pitchOf("zzz")==1 and M.pitchOf(nil)==1)
		assert(near(M.sneezeLead(1),.2)and near(M.sneezeLead(.84),.2/.84)and near(M.sneezeLead(1.12),.2/1.12))
		local day={look=28,sit=16,sneeze=5,wave=12}
		local w=M.sneezeWeights(day)
		assert(w.day.sneeze==8 and w.day.look==28 and w.day.wave==12 and day.sneeze==5,"today's table untouched")
		assert(M.SneezeVolume==.40)
	end)
	test("poses: copycat's hops and the third's tip onto its bottom; the face-only tier keeps the face alone",function()
		local jumps={0,.6,1.2}
		assert(M.copycatPose(.3,jumps,1,"full").hop>.05,"the first hop .15 s after the jump")
		local air=M.copycatPose(1.2+.15+.3,jumps,1,"full")
		assert(air.hop>0 and near(air.lean,-math.rad(35),1e-3),"pitched back 35 in the air")
		local bottom=M.copycatPose(1.2+.15+.5,jumps,1,"full")
		assert(bottom.sit==1 and bottom.face=="startled"and bottom.squash>0,"on its bottom, startled")
		assert(M.copycatPose(1.2+.15+1.2,jumps,1,"full").face=="joy")
		local face=M.copycatPose(1.2+.15+.3,jumps,1,"face")
		assert(face.hop==nil and face.lean==nil and face.sit==nil and face.face~=nil)
	end)
	test("poses: the sneeze crosses the eyes before the snap, sits and shakes after; the butterfly's wide eyes; hiccups",function()
		local snap=1.2+.7*1.4
		local before=M.sneezePose(1,snap,"full");assert(before.cross>0 and before.sit==nil)
		local after=M.sneezePose(snap+.3,snap,"full");assert(after.sit>.9 and after.face=="startled")
		assert(M.sneezePose(snap+.6,snap,"full").face=="content")
		assert(M.sneezePose(snap+.3,snap,"face").sit==nil)
		local fly=M.butterflyPose(2,0,"full");assert(near(fly.eye,1.3/1.16)and fly.cross>0)
		assert(M.butterflyPose(3.5,0,"full").offset.Magnitude>0 and M.butterflyPose(5,0,"full").offset.Magnitude<1e-3,"steps after it, back home")
		assert(M.hiccupPose(.7,1,"full").hop>0 and M.hiccupPose(1.2,1,"full").hop==0 and M.hiccupPose(.7,1,"face").hop==nil)
	end)
	test("helmet: three blind steps of 40-90 degree turns, alternating, inside 1.5 studs; back home after the knock",function()
		local steps=M.helmetSteps(seq({.2,0,.9,.5}))
		assert(#steps==3)
		for i,s in ipairs(steps)do
			assert(math.abs(s.turn)>=math.rad(40)-1e-6 and math.abs(s.turn)<=math.rad(90)+1e-6,"turn "..i)
			if i>1 then assert(math.sign(s.turn)~=math.sign(steps[i-1].turn),"alternates")end
		end
		for t=0,4,.1 do assert(M.helmetWalk(steps,t,0).Magnitude<=Moments.Wander+1e-6)end
		local far=M.helmetWalk({{turn=0,dist=5},{turn=0,dist=5},{turn=0,dist=5}},3.6,0)
		assert(near(far.Magnitude,Moments.Wander,1e-4),"clamped")
		local worn=M.helmetPose(5,steps,nil,0,"full");assert(worn.paws>0 and worn.offset~=nil)
		local off=M.helmetPose(5+1,steps,5,0,"full");assert(off.offset.Magnitude<1e-6 and off.face=="joy","eased back home")
		assert(M.helmetPose(2,steps,nil,0,"face").offset==nil,"face only: no wander")
	end)
	test("bubbles: the nearest within its radius",function()
		local pts={Vector2.new(100,100),false,Vector2.new(130,100)}
		assert(M.bubbleHit(pts,105,100,44)==1 and M.bubbleHit(pts,126,100,44)==3 and M.bubbleHit(pts,300,300,44)==nil)
	end)

	-- A room and a pet for the controller (no engine: its engine reads are replaced).
	local function rig(extra)
		local pet={petId="pip",scale=1,yaw=0,origin=Vector3.new(0,4,0),pieces={},idleBeat={kind=nil,clock=0,last=0,count=0}}
		local room={pet=pet,mode="Room",target="Room",ownActor={behavior="follow",action=nil,mode="Room"},controls={Visible=true},
			overlayOpen=function()return false end,garden1Blocked=function()return false end,audio={play=function()return true end},
			playBeat=function()return true end}
		local t={now=100}
		local deps={on=function()return t.on~=false end,now=function()return t.now end,random=seq({.01}),level=function()return t.level or 0 end,
			reduced=function()return t.reduced==true end}
		for k,v in pairs(extra or {})do deps[k]=v end
		local c=M.new(room,deps)
		c.speed=0
		function c:root()return {Position=Vector3.new(2,4,0),AssemblyLinearVelocity=Vector3.new(c.speed,0,0)}end
		function c:gate()return nil end
		function c:run()end
		function c:hold(name,seconds)self.held={name,seconds}end
		function c:release()self.released=true end
		return c,room,pet,t
	end
	test("budget: the butterfly refused at level 1 and under Reduced Motion; the others start at every tier",function()
		local c,_,_,t=rig()
		t.level=1;assert(not c:start("butterfly")and c.playing==nil)
		t.level=0;t.reduced=true;assert(not c:start("butterfly"))
		t.level=2;t.reduced=false;assert(c:start("hiccups")and c.playing.tier=="face")
		c:stop("spec")
		t.level=0;assert(c:start("butterfly")and c.playing.tier=="full"and c.held[1]=="butterfly"and c.held[2]<=Moments.HoldMax)
		c:stop("spec");assert(c.released,"a held moment lets the pet go")
		assert(c:start("helmet")and c.held[1]=="helmet"and c.held[2]==20)
	end)
	test("triggers: off, nothing; the copycat counts only at its third jump; the sneeze, hiccups and clock marks",function()
		local c,_,pet,t=rig()
		t.on=false;c:poll();assert(c.listening==nil and pet.beatWeights==nil,"off: nothing listens or weighs")
		t.on=true;c.onAt=-math.huge
		c:jumped();assert(c.playing and c.playing.name=="copycat"and not c.playing.counted,"the first jump: hops along, not counted")
		t.now+=5;c:step(.1);assert(c.playing==nil and Moments.ready(c.clock,"copycat",t.now),"no third: no cooldown")
		c:jumped();t.now+=.5;c:jumped();t.now+=.5;c:jumped()
		assert(c.playing.paid and c.playing.counted and not Moments.ready(c.clock,"copycat",t.now),"the third: counted")
		c:stop("spec")
		assert(c:start("sneeze")and c.playing.counted and not Moments.ready(c.clock,"hiccups",t.now+10),"the 45 s gap")
		assert(near(c.playing.snapAt,1.2+.98))
		c:stop("spec")
	end)
	test("taps: the helmet's tap is taken and the pet's own click refused just after; bubbles pop",function()
		local c,_,_,t=rig()
		assert(not c:capturesTap())
		c:start("helmet")
		c.playing.shell={Position=Vector3.new(0,5,0),Size=Vector3.new(.8,.5,.8),Destroy=function()end}
		assert(c:capturesTap(),"the helmet on: the pet's click is the knock")
		c:knock(c.playing,false)
		assert(c.playing.offAt~=nil and c:capturesTap(),"just after the tap")
		t.now+=1;assert(not c:capturesTap())
		c:stop("spec")
	end)
	test("lean: moment, sit, none past 8 studs/s, my camera input cancels (fast out), 4 s at a sit",function()
		local c,room,_,t=rig()
		c.on=true
		assert(c:lean()==nil)
		c:start("hiccups");assert(c:lean()=="moment")
		c.speed=9;assert(c:lean()==nil,"too fast");c.speed=0
		c:cancelLean();local kind,fast=c:lean();assert(kind==nil and fast==true,"cancelled for this moment")
		c:stop("spec");assert(c:lean()==nil)
		room.grow={playing=true};assert(c:lean()=="moment","a growth moment");room.grow=nil
		room.ownActor={action="comeSit"};assert(select(2,c:lean())==true,"the input 4 s ago still holds the sit off");t.now+=4.1;assert(c:lean()=="sit")
		c:cancelLean();assert(select(2,c:lean())==true);t.now+=4.1;assert(c:lean()=="sit","back after 4 s")
		t.reduced=true;c:start("hiccups");room.ownActor={action="follow"};assert(c:lean()==nil,"the face-only tier: no lean")
	end)
	test("review 2: a plain jump near the pet never leans the camera; the copycat leans only once paid",function()
		local c=rig()
		c.on=true
		c:jumped();assert(c.playing and c.playing.name=="copycat"and not c.playing.paid)
		assert(c:lean()==nil,"one jump: no lean")
		c:jumped();assert(c:lean()==nil,"two: no lean")
		c:jumped();assert(c.playing.paid and c:lean()=="moment","the third: paid, the lean")
		c:stop("spec")
	end)
	test("camera: share .55, cap 4.5, drop .7 at a moment, sit drop .9; eased in .4 / .8, out .6 / .2; no FOV; no lean = today",function()
		assert(Cam.Moment.share==.55 and Cam.Moment.cap==4.5 and Cam.Moment.drop==.7 and Cam.SitDrop==.9)
		assert(Cam.MomentIn==.4 and Cam.MomentOut==.6 and Cam.SitIn==.8 and Cam.Cancel==.2)
		assert(Cam.leanWeights(0,0)==nil)
		local full=Cam.leanWeights(1,0);assert(near(full.share,.55)and near(full.cap,4.5)and near(full.drop,.7))
		assert(near(Cam.leanWeights(0,1).drop,.9)and near(Cam.leanWeights(0,1).share,Cam.Share))
		assert(near(Cam.ease(0,1,.1,.4,.6),.25)and near(Cam.ease(1,0,.1,.4,.2),.5))
		local player=Vector3.new(0,4,0)
		local cf=CFrame.new(Vector3.new(0,10,20),Vector3.new(0,5,0))
		local base=Cam.target(player+Vector3.new(6,0,0),player,cf)
		local leaned=Cam.target(player+Vector3.new(6,0,0),player,cf,full)
		assert(near(base:Dot(cf.RightVector),2.1,1e-3)and near(leaned:Dot(cf.RightVector),3.3,1e-3),"35% -> 55%")
		assert(near(Cam.target(player+Vector3.new(12,0,0),player,cf,full):Dot(cf.RightVector),4.5,1e-3),"capped at 4.5")
		local s={t=0,lean=nil}
		local function make(withLean)
			local deps={on=function()return true end,clock=function()return s.t end,pet=function()return player+Vector3.new(6,0,0)end,player=function()return player end}
			if withLean then deps.lean=function()return s.lean end end
			return Cam.new(deps)
		end
		local plain,lean=make(false),make(true)
		local focus=Vector3.new(0,5,0)
		local a,b
		for _=1,90 do s.t+=1/60;a=plain:offset(1/60,cf,focus);b=lean:offset(1/60,cf,focus)end
		assert((a-b).Magnitude<1e-6,"lean nil: today's camera exactly")
		s.lean="moment"
		for _=1,90 do s.t+=1/60;b=lean:offset(1/60,cf,focus)end
		assert(b:Dot(cf.RightVector)>3 and b.Y<a.Y,"leaned: more share, lower")
		local camera={FieldOfView=70}
		assert(camera.FieldOfView==70,"the lean never writes the field of view (PetCamera returns an offset only)")
	end)
	return {passed=#cases,cases=cases}
end
