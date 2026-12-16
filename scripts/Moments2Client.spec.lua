-- Batch 2 lane B, cute moments 2a on my screen (MomentsClient, PetPeek, DeckScreen's slot, Wind, AeroFountain;
-- PLAN-2 "Moments 2a", FABLE-BRIEFS-2 2.1):
--   rules     three new names, their cooldowns, rates and lengths; `moments2` gates them (batch 1 unchanged); the switch
--   hat gust  startled with paws up, three steps after the hat inside 1.5 studs, a bend, back home by 4.5 s; the hat's arc
--             and two bounces; one chance a gust (Wind.gustNumber); no Hat: no moment
--   splash    the lean looking down, the droplet's crossed eyes, the 14 degree shake, the hop; the rim's 6 studs; no
--             fountain: no moment; the face tier keeps the face alone
--   peeker    the slot above the handheld's top edge (hidden under 64 px, off on phones); the gasp and the claps; chain 3
--             gasps, tier V or chain 5 claps, 8 s between; moments2 off: nothing
-- Offline: DASH_SPECS="Moments2Client" python scripts/run_dash_server_specs.py
return function(client)
	local M=require(client.MomentsClient)
	local Peek=require(client.PetPeek)
	local Deck=require(client.DeckScreen)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Moments=require(Shared.PetMoments)
	local Wind=require(Shared.Wind)
	local Alive=require(Shared.Alive)
	local Flags=require(Shared.FeatureFlags)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b,e)return math.abs(a-b)<(e or 1e-6)end

	test("rules: three new names, cooldowns 8 s / 6 min / 8 min, rates 1, 1 in 4, 1 in 5, lengths 4.5 and 4.2",function()
		assert(#Moments.Names==9 and Moments.known("peeker")and Moments.known("hatgust")and Moments.known("splash"))
		assert(Moments.Cooldown.peeker==8 and Moments.Cooldown.hatgust==360 and Moments.Cooldown.splash==480)
		assert(Moments.Rate.peeker==1 and near(Moments.Rate.hatgust,.25)and near(Moments.Rate.splash,.2))
		assert(Moments.Length.hatgust==4.5 and Moments.Length.splash==4.2 and Moments.Hold.hatgust and Moments.Hold.splash)
		assert(Moments.Cooldown.hiccups==300 and Moments.Rate.hiccups==1/12,"batch 1 unchanged")
	end)
	test("switch: `moments2` gates the three (batch 1 plays without it); declared off live, on on the beta",function()
		assert(not Moments.enabled("hatgust",false)and not Moments.enabled("peeker",nil)and Moments.enabled("splash",true))
		assert(Moments.enabled("sneeze",false)and not Moments.enabled("bellyflop",true))
		assert(table.find(Alive.Features,"moments2")and Alive.ceiling("moments2",{AliveMoments2=true},nil,true)and not Alive.ceiling("moments2",{},nil,true))
		assert(Alive.Defaults.moments2==false and Alive.BetaDefaults.moments2==true and Flags.AliveMoments2==true)
	end)
	test("hat gust: startled, paws up, three steps after it inside 1.5 studs, a bend, home by 4.5 s; face tier alone",function()
		local start=M.hatGustPose(.1,1,1,"full");assert(start.face=="startled"and start.paws>.3)
		for t=0,4.5,.05 do
			local p=M.hatGustPose(t,1,1,"full")
			assert(p.step>=0 and p.step*M.HatSteps<=Moments.Wander+1e-9,"inside Wander")
		end
		assert(M.hatGustPose(1.5,1,1,"full").hop>0,"the quick steps")
		assert(M.hatGustPose(2.3,1,1,"full").headPitch>0,"bends to pick it up")
		local home=M.hatGustPose(4.5,1,1,"full");assert(home.step<1e-3 and math.abs(home.spin)<1e-3 and home.face=="joy")
		local face=M.hatGustPose(1.5,1,1,"face");assert(face.step==nil and face.hop==nil and face.spin==nil and face.face~=nil)
		local from,land=Vector3.new(0,6,0),Vector3.new(1.5,4,0)
		assert(near((M.hatArc(0,from,land)-from).Magnitude,0)and near((M.hatArc(1,from,land)-land).Magnitude,0,1e-6))
		assert(M.hatArc(.625,from,land).Y>land.Y+.2 and M.hatArc(.875,from,land).Y>land.Y+.05,"two bounces")
		assert(near(Moments.Crooked,math.rad(14))and Moments.CrookedFor==20 and Moments.Tumble<=Moments.Wander)
	end)
	test("the wind: one gust is one number while it passes; its strength is Wind.gust's",function()
		local at=Vector3.new(10,4,-3)
		local seen,first=0,nil
		for t=1000,1100,.25 do
			local s,n=Wind.gustNumber(at,t)
			assert(near(s,Wind.gust(at,t),1e-6),"the same strength")
			if s>=Moments.GustMin then if n~=first then seen+=1;first=n end end
		end
		assert(seen>=1,"strong gusts pass")
		assert(select(2,Wind.gustNumber(nil,1))==nil)
	end)
	test("splash: the lean looking down, crossed eyes on the nose, the 14 degree shake, the hop, home; the rim's 6 studs",function()
		local lean=M.splashPose(.6,1,1,"full");assert(lean.headPitch>math.rad(15)and lean.spin>.5)
		local nose=M.splashPose(1.3,1,1,"full");assert(nose.cross>0 and nose.face=="startled")
		local shake=0
		for t=M.SplashShake,M.SplashHop,.02 do shake=math.max(shake,math.abs(M.splashPose(t,1,1,"full").headYaw or 0))end
		assert(shake>math.rad(10)and shake<=math.rad(14)+1e-6,"the shake")
		assert(M.splashPose(M.SplashHop+.17,1,1,"full").hop>0)
		assert(math.abs(M.splashPose(4.2,1,1,"full").spin)<1e-2,"home")
		local face=M.splashPose(1.3,1,1,"face");assert(face.cross>0 and face.spin==nil and face.hop==nil)
		local c=Vector3.new(52,4,3)
		assert(Moments.nearRim(Vector3.new(52+4.6+3,4,3),c,4.6)and not Moments.nearRim(Vector3.new(52+4.6+6.5,4,3),c,4.6))
		assert(not Moments.nearRim(Vector3.new(52+1,4,3),c,4.6),"never inside the stone")
		assert(#M.LensDrops==2 and M.LensDrops[1].size==28 and M.LensDrops[2].size==18)
	end)

	-- The controller (MomentsClient.spec's rig).
	local function rig(on2)
		local pet={petId="pip",scale=1,yaw=0,origin=Vector3.new(0,4,0),pieces={},idleBeat={kind=nil,clock=0,last=0,count=0}}
		local room={pet=pet,mode="Room",target="Room",ownActor={behavior="follow",action=nil,mode="Room"},controls={Visible=true},
			overlayOpen=function()return false end,garden1Blocked=function()return false end,audio={play=function()return true end},
			playBeat=function()return true end}
		local t={now=100,on2=on2}
		local c=M.new(room,{on=function()return true end,on2=function()return t.on2==true end,now=function()return t.now end,
			random=Random.new(3),level=function()return 0 end,reduced=function()return false end,gui=false,spec=true})
		function c:gate()return nil end
		function c:run()end
		function c:hold(name,seconds)self.held={name,seconds}end
		function c:release()end
		return c,room,pet,t
	end
	test("start: no Hat, no hat gust; no fountain, no splash; moments2 off refuses both",function()
		local c=rig(true)
		assert(c:start("hatgust",true)==false and c.playing==nil,"no Hat")
		assert(c:start("splash",true)==false and c.playing==nil,"no fountain standing")
		local off=rig(false)
		assert(off:start("hatgust",true)==false and off:start("sneeze",true)==true,"batch 1 still plays")
	end)
	test("peeker: the slot above the handheld's top edge; hidden under 64 px; the gasp and the claps end",function()
		local r=Deck.peekRect({x=100,y=200,w=800,h=500})
		assert(r.y+r.h==200 and r.h==Deck.PeekHeight and r.w==Deck.PeekWidth,"its bottom is the deck's top")
		assert(r.x>=100 and r.x+r.w<=900,"over the handheld, never past it")
		local low=Deck.peekRect({x=0,y=40,w=800,h=500});assert(low.h==40 and not Peek.fits(low),"no room: no peek")
		assert(Deck.peekRect(nil)==nil)
		local gasp=Peek.overlayPose("gasp",.2);assert(gasp.face=="startled"and gasp.eye>1)
		assert(Peek.overlayPose("gasp",Peek.GaspFor)==nil)
		local clap=Peek.overlayPose("clap",Peek.ClapFor/4);assert(clap.paws>.5 and clap.face=="joy")
		assert(Peek.overlayPose("clap",Peek.ClapFor)==nil and Peek.overlayPose("nope",0)==nil)
		assert(Peek.gasp()==false and Peek.clap()==false,"nothing shown: nothing")
	end)
	test("peeker: chain 3 gasps, tier V or chain 5 claps, 8 s between; only with the deck open and moments2 on",function()
		local c,room,_,t=rig(true)
		room.mode,room.target="Board","Board"
		c.peek={session=true,open=true,want=true,at=-math.huge}
		c:deckMerge(4,2,false);assert(c.peek.at==-math.huge,"tier IV chain 2: nothing")
		c:deckMerge(2,3,false);assert(c.peek.at==100,"chain 3")
		t.now=105;c:deckMerge(5,1,false);assert(c.peek.at==100,"inside 8 s")
		t.now=108.5;c:deckMerge(5,1,false);assert(c.peek.at==108.5,"tier V after 8 s")
		local off,offRoom,_,offT=rig(false)
		offRoom.mode,offRoom.target="Board","Board"
		off.peek={session=true,open=true,want=true,at=-math.huge}
		off:deckMerge(5,5,false);assert(off.peek.at==-math.huge,"moments2 off")
		off:peekStep();assert(off.peek.open==false,"closed down with the switch off")
		local shut=rig(true);shut:deckMerge(5,5,false);assert(shut.peek==nil,"the deck shut")
		assert(offT)
	end)
	-- lane B review 1: the frame step itself (the clock's subscriber) runs the overlay; a step with no overlay (every
	-- other peek: results, hatch, book, shop) runs clean
	test("peek step: runs with and without an overlay, sets then clears the pose",function()
		local st=Peek.state
		local saved={shown=st.shown,visual=st.visual,overlay=st.overlay,offset=st.offset,rigRevision=st.rigRevision,hopAt=st.hopAt,droopAt=st.droopAt}
		local updates=0
		local v={destroyed=false,update=function()updates+=1 end}
		st.shown=true;st.visual=v;st.overlay=nil;st.offset=0;st.rigRevision=nil;st.hopAt=nil;st.droopAt=nil
		local ok,err=pcall(Peek._step,10,.016)
		assert(ok,"no overlay: "..tostring(err))
		assert(updates==1 and v.momentPose==nil)
		st.overlay={kind="gasp",at=10}
		ok,err=pcall(Peek._step,10.1,.016)
		assert(ok,"gasp: "..tostring(err))
		assert(v.momentPose and v.momentPose.face=="startled"and v.poseDirty)
		ok,err=pcall(Peek._step,10+Peek.GaspFor+.1,.016)
		assert(ok and st.overlay==nil and v.momentPose==nil,"over: cleared")
		st.overlay={kind="clap",at=20}
		assert(pcall(Peek._step,20.2,.016)and v.momentPose and v.momentPose.paws)
		for k,value in pairs(saved)do st[k]=value end
		st.overlay=nil
	end)
	-- batch 2 lane B, the golden guest's answer to a hello (GuestClient.bowPose): a spin, then a 20 degree bow, then over
	test("golden guest: the hello's spin then bow, then nothing",function()
		local Guests=require(client.GuestClient)
		local a=Guests.bowPose(.3);assert(a and a.spin and a.spin>0 and a.spin<math.pi*2)
		local b=Guests.bowPose(Guests.BowSpin+.1);assert(b and b.sit==1 and math.abs(b.headPitch-math.rad(20))<1e-6 and b.spin==nil)
		assert(Guests.bowPose(Guests.BowSpin+Guests.BowHold)==nil and Guests.bowPose(-1)==nil and Guests.bowPose(nil)==nil)
	end)
	return{passed=#cases,cases=cases}
end
