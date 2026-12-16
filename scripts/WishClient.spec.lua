-- Batch 2 lane B, the wishing star on my screen (WishClient, LifeScene; PLAN-2 "Wishing star", FABLE-BRIEFS-2 1):
--   clock     LifeSceneSim's star is Shared.StarClock's (one night for the server's find and the sky)
--   plan      the night from streak 1 to streak 3 + After; /wish's forced timeline
--   poses     heads up at the star, the follow delay by distance, my pet's sit, the wish's shut eyes, one hop (none under
--             Reduced Motion)
--   cues      streak 1: the chime an octave up and my pet's coo; streak 2: the rail line once; streak 3: the twinkle, else
--             its stand-in tip_chime_2; the tick on the hop; level 2: my pet only; a busy screen skips the night
--   off       Alive `wish` off: no pose, no cue, no rail
-- Offline: DASH_SPECS="WishClient" python scripts/run_dash_server_specs.py
return function(client)
	local Wish=require(client.WishClient)
	local Sim=require(client.LifeSceneSim)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local StarClock=require(Shared.StarClock)
	local UICopy=require(Shared.UICopy)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b,e)return math.abs(a-b)<(e or 1e-6)end

	test("clock: LifeSceneSim's star is StarClock's (the same functions and table)",function()
		assert(Sim.starTimes==StarClock.starTimes and Sim.starAt==StarClock.starAt and Sim.Star==StarClock.Star)
	end)
	test("plan: streak 1 to streak 3 + After; /wish's forced plan; nothing outside",function()
		local hour=11
		local times=StarClock.starTimes(hour)
		assert(Wish.plan(times[1]-.1)==nil and Wish.plan(times[3]+Wish.After)==nil)
		local plan=Wish.plan(times[2]);assert(plan.key==hour and plan.times[3]==times[3])
		assert(Wish.forcedPlan(nil)==nil and Wish.forcedPlan(-1)==nil and Wish.forcedPlan(15+Wish.After)==nil)
		assert(Wish.forcedPlan(3).key=="forced"and Wish.forcedPlan(3).times==StarClock.Forced)
	end)
	test("poses: heads up, the delay by distance, my pet sits, shuts its eyes for the wish, then one hop (not reduced)",function()
		local plan={times={0,7,15},hour=1}
		assert(Wish.pose(plan,0,.2,0,false,false)==nil,"not before its delay")
		assert(near(Wish.delay(30),.15)and Wish.delay(nil)==0)
		local up=Wish.pose(plan,1,0,math.rad(200),false,false)
		assert(up.headPitch<0 and up.eye>1 and near(math.abs(up.headYaw),Wish.MaxYaw),"up, wide, clamped yaw")
		assert(Wish.pose(plan,5,0,0,true,false).sit>.9,"mine sits between streaks")
		local wish=Wish.pose(plan,15.5,0,0,true,false);assert(wish.eye<.1 and wish.face=="content","eyes shut")
		local hop=Wish.pose(plan,15+Wish.WishShut+Wish.HopTime/2,0,0,true,false);assert(hop.hop>0 and hop.face=="joy","one hop")
		assert(Wish.pose(plan,15+Wish.WishShut+Wish.HopTime/2,0,0,true,true).hop==nil,"Reduced Motion: no hop")
		assert(Wish.pose(plan,15+Wish.After-.01,0,0,false,false).eye<1.01,"let go at the end")
	end)

	-- A controller with every engine read replaced.
	local function rig(extra)
		local t={clock=0,on=true,level=0,reduced=false,cues={},rails={},ticks=0,played={}}
		local mine={origin=Vector3.new(0,4,0),yaw=0}
		local near_={origin=Vector3.new(5,4,0),yaw=0}
		local far={origin=Vector3.new(500,4,0),yaw=0}
		local room={pet=mine,mode="Room",target="Room",ownActor={mode="Room"},companions={active={a={visual=near_},b={visual=far}}},
			overlayOpen=function()return false end}
		local deps={on=function()return t.on end,clock=function()return t.clock end,room=function()return room end,
			rail=function(text)table.insert(t.rails,text)end,tick=function()t.ticks+=1 end,level=function()return t.level end,
			reduced=function()return t.reduced end,camera=function()return CFrame.new(0,10,20)end,root=function()return Vector3.new(0,4,2)end,
			forcedAt=function()return t.forcedAt end,lastStar=function()return nil end,
			audio=function(name)table.insert(t.cues,name);return t.played[name]~=false end}
		for k,v in pairs(extra or {})do deps[k]=v end
		local w=Wish.new(deps)
		-- the garden free (WorldInput and GrowClient are engine reads)
		function w:viewerFree(r)return r~=nil and t.busy~=true end
		return w,t,room,mine,near_,far
	end
	local function count(list,name)local n=0;for _,v in ipairs(list)do if v==name then n+=1 end end;return n end
	test("cues: the chime and my coo at streak 1, the rail once at streak 2, the twinkle's stand-in at 3, the tick on the hop",function()
		local w,t,_,mine,near_,far=rig()
		t.played.wish_twinkle=false
		local times=StarClock.starTimes(20)
		for x=times[1]-.5,times[3]+Wish.After+.5,.1 do t.clock=x;w:step(x)end
		assert(count(t.cues,"tip_chime_1")==1 and count(t.cues,"pet_coo_1")==1,"streak 1")
		assert(#t.rails==1 and t.rails[1]==UICopy.get("wish.rail"),"the rail once")
		assert(count(t.cues,"reveal_shimmer")==1,"streak 2's shimmer")
		assert(count(t.cues,"wish_twinkle")==1 and count(t.cues,"tip_chime_2")==1,"the twinkle missing: its stand-in")
		assert(t.ticks==1,"one tick")
		assert(mine.momentPose==nil and near_.momentPose==nil and far.momentPose==nil,"all let go after")
	end)
	test("poses on the pets in reach, mine first; level 2: mine only; Reduced Motion: no hop and no tick",function()
		local w,t,_,mine,near_,far=rig()
		local times=StarClock.starTimes(21)
		t.clock=times[1]+1;w:step(times[1]+1)
		assert(mine.momentPose and near_.momentPose and far.momentPose==nil,"within 60 studs")
		local w2,t2,_,mine2,near2=rig()
		t2.level=2;w2:step(times[1]+1)
		assert(mine2.momentPose and near2.momentPose==nil,"level 2: mine only")
		local w3,t3,_,mine3=rig()
		t3.reduced=true
		for x=times[1],times[3]+Wish.After,.05 do t3.clock=x;w3:step(x)
			if mine3.momentPose then assert(mine3.momentPose.hop==nil and mine3.momentPose.sit==nil,"no hop")end end
		assert(t3.ticks==0,"no tick")
	end)
	test("a busy screen at streak 1 skips the night; off: no pose, no cue, no rail",function()
		local w,t,_,mine=rig()
		local times=StarClock.starTimes(22)
		t.busy=true
		for x=times[1],times[3]+2,.1 do t.clock=x;w:step(x)end
		assert(#t.cues==0 and #t.rails==0 and mine.momentPose==nil,"skipped")
		local w2,t2,_,mine2=rig()
		t2.on=false
		for x=times[1],times[3]+2,.1 do t2.clock=x;w2:step(x)end
		assert(#t2.cues==0 and #t2.rails==0 and mine2.momentPose==nil,"off")
		assert(w2:forced()==nil,"off: no forced streak")
	end)
	test("/wish: the forced streaks for LifeScene to draw, the same sequence on the forced clock",function()
		local w,t,_,mine=rig()
		t.forcedAt=100;t.clock=100.6
		local j,u,hour=w:forced();assert(j==1 and near(u,.1/.7)and hour==-7)
		t.clock=100+7.6;assert(w:forced()==2)
		t.clock=100+3;assert(w:forced()==nil,"between streaks")
		for x=0,20,.1 do t.clock=100+x;w:step(nil)end
		assert(#t.rails==1 and mine.momentPose==nil,"played and let go, with the hour off")
	end)
	return{passed=#cases,cases=cases}
end
