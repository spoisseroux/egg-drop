-- Garden Dash poses (V3-DASH-BUILD-PLAN-2026-11-22, slice S7). Puts a garden pet on the course for this frame: the run,
-- the hop, the tumble (Reduced Motion: a sit), the puff, the finish. Visual only, through the GardenPetVisual levers
-- ParkPetPose uses; nothing here reads a clock or makes an instance, a table or a closure a frame (each runner's state
-- keeps its own age clock and one reused sample table).
-- Beta 60 row 3 (LOOK-DASH-ANIM, Fable): never a frame at rest, never sad. A base layer on the results, the picker and
-- the line-up (breath, head sway, every hop's crouch and landing squash), over it the per-place results loops, the
-- picker's look and hop, the line-up's offset hops, the join hop-spin and the crouch on "1". The pure samplers
-- (Pose.podiumSample, Pose.treadmillSample, Pose.lineupSample) fill a table in pet-size units (x k) and radians.
local Grid=require(game:GetService("ReplicatedStorage").Shared.DashGrid)
local Follow=require(script.Parent.PetFollow)
local Pose={}
local TAU=math.pi*2
local rad=math.rad
Pose.JumpSeconds=.42
Pose.JumpHeight=1.2
Pose.TumbleSeconds=.5
Pose.StudScale=.72
-- The base layer.
Pose.Breath=1.1           -- s: careBodyLower 0 to BreathDepth and back
Pose.BreathDepth=.05      -- x k
Pose.Sway=2.2             -- s: careHeadRoll +-SwayRoll
Pose.SwayRoll=rad(4)
Pose.SwayRollReduced=rad(3)
Pose.Crouch=.08           -- x k, for CrouchSeconds before every hop (released over the first 30% of the arc)
Pose.CrouchSeconds=.1
Pose.SquashSeconds=.18    -- careSquash 1 to 0 (ease-out) after every landing
-- The results loops (per place), the picker and the line-up.
Pose.PodiumTop=1.4        -- x k: the 1st place jump-spin, the highest lift on the stage (DashStage's camera fits it)
Pose.PodiumLoop=table.freeze({first=2.4,podium=2.2,rest=2.4})
Pose.TreadLoop=4
Pose.LineHop=.5           -- s between the line-up hops
Pose.LineOffset=.12       -- s per lane, so the hops never sync
Pose.JoinSeconds=.83      -- the join hop-spin: crouch, .55 s arc, squash
Pose.ReadyCrouch=.1       -- x k, on the countdown's "1"
-- The countdown (DashClient.heatStep, once a frame): seconds to GO for the heat on screen. Stale after a quarter second
-- of a runner's own clock with no new value.
Pose.untilGo=nil
Pose.goSeq=0
function Pose.countdown(seconds)
	Pose.untilGo=seconds
	Pose.goSeq+=1
end

-- One per drawn runner, kept for the race.
function Pose.state()
	return{airAge=-1,airHeld=false,tumbleAge=-1,finishAge=-1,x=0,z=0,speed=0,placed=false,age=0,goSeq=-1,goSeen=0,out={}}
end
function Pose.begin(visual,state)
	state.airAge,state.airHeld,state.tumbleAge,state.finishAge,state.speed,state.placed=-1,false,-1,-1,0,false
	state.age=0
	visual.parkPosedOrigin,visual.parkBase=nil,nil
	if visual.applyGardenPose then visual:applyGardenPose({action="follow",actionPhase=0,expression="curious",behavior="follow"})end
end
function Pose.clear(visual)
	visual.parkPose=false
	visual.carePitch,visual.careBodyLower,visual.careHand,visual.careHeadPitch,visual.careHeadRoll=0,0,0,0,0
	visual.careFootForward,visual.careFootLift,visual.careSquash=0,0,0
	visual.activitySit=false
	Follow.rest(visual)
end

-- Pure helpers ------------------------------------------------------------------------------------------------------
local function smooth(u)return u*u*(3-2*u)end
-- 0 outside [a, b), 1 inside, eased over `edge` s at both ends.
local function window(p,a,b,edge)
	if p<a or p>=b then return 0 end
	local e=math.min(1,(p-a)/edge,(b-p)/edge)
	return math.sin(.5*math.pi*e)
end
-- Always on: breath and the head's sway. Clears the rest of the sample.
local function base(out,t,reduced)
	out.lift,out.yaw,out.hand,out.pitch,out.squash,out.event=0,0,0,0,0,nil
	out.lower=Pose.BreathDepth*.5*(1-math.cos(TAU*t/Pose.Breath))
	out.roll=(if reduced then Pose.SwayRollReduced else Pose.SwayRoll)*math.sin(TAU*t/Pose.Sway)
end
-- A hop taking off at `start` (phase s) for `seconds`, `height` x k: the crouch before, the arc, the squash after.
-- Answers the arc's progress (0..1) while airborne, else -1.
local function hop(out,p,start,seconds,height)
	local c=p-start+Pose.CrouchSeconds
	if c>=0 and c<Pose.CrouchSeconds then
		out.lower+=Pose.Crouch*math.sin(.5*math.pi*c/Pose.CrouchSeconds)
		return -1
	end
	local a=p-start
	if a>=0 and a<seconds then
		local u=a/seconds
		out.lift=math.max(out.lift,height*math.sin(math.pi*u))
		if u<.3 then out.lower+=Pose.Crouch*(1-u/.3)end
		return u
	end
	local s=a-seconds
	if s>=0 and s<Pose.SquashSeconds then
		local v=1-s/Pose.SquashSeconds
		out.squash=math.max(out.squash,v*v)
	end
	return -1
end
-- Whether a loop moment at `at` s into a `loop` s cycle fell in (prev, age].
local function crossed(prev,age,loop,at)
	local n=math.floor(age/loop)
	for m=n-1,n do
		local t=m*loop+at
		if t>prev and t<=age then return true end
	end
	return false
end

-- Pure: the results stage at `age` s for a finish `place` (prev: last frame's age, for the confetti moments). Fills
-- out {lift, lower, hand, roll, pitch, yaw, squash (0..1), event ("burst" | "puff" | nil)}.
--   1st:      a jump-spin 1.4 high, yaw a full turn in .55 s, hands up, then two quick hops .6 (.3 s each); every 2.4 s,
--             a confetti burst on each spin landing.
--   2nd, 3rd: a hop .9 (.42 s), then a wave (hand .1, head roll +-8 degrees, three beats in .9 s); every 2.2 s.
--   4th on:   two bounces .5 (.36 s each), then the "good try" wiggle (yaw +-12 against head roll +-8, 1 s, hands up
--             on the last beat); every 2.4 s, a confetti puff on the first landing. Never a slump: head level or up.
-- Reduced Motion: standing, breath and a 3 degree sway only; hands held up for 1st to 3rd.
function Pose.podiumSample(out,age,prev,place,reduced)
	base(out,age,reduced)
	if age<0 then return out end
	if reduced then
		if place<=3 then out.hand=if place==1 then .12 else .1 end
		return out
	end
	if place==1 then
		local loop=Pose.PodiumLoop.first
		local p=age%loop
		local u=hop(out,p,.1,.55,Pose.PodiumTop)
		if u>=0 then out.yaw=TAU*smooth(u)end
		hop(out,p,.93,.3,.6)
		hop(out,p,1.51,.3,.6)
		out.hand=.12*window(p,0,1.99,.12)
		if crossed(prev,age,loop,.65)then out.event="burst"end
	elseif place<=3 then
		local loop=Pose.PodiumLoop.podium
		local p=age%loop
		hop(out,p,.1,.42,.9)
		local e=window(p,.7,1.6,.12)
		out.hand=.1*e
		out.roll+=rad(8)*math.sin(TAU*3*(p-.7)/.9)*e
	else
		local loop=Pose.PodiumLoop.rest
		local p=age%loop
		hop(out,p,.1,.36,.5)
		hop(out,p,.74,.36,.5)
		local w=p-1.28
		local e=window(p,1.28,2.28,.1)
		local beat=math.sin(TAU*2*w)*e
		out.yaw=rad(12)*beat
		out.roll-=rad(8)*beat
		out.hand=.12*window(p,2.03,2.4,.08)
		if crossed(prev,age,loop,.46)then out.event="puff"end
	end
	return out
end
-- Pure: the podium's lift in studs at `age` s for a finish `place` (k = the pet's size). Reduced Motion: none.
local scratch={}
function Pose.podiumLift(age,place,k,reduced)
	return Pose.podiumSample(scratch,age,age,place,reduced).lift*k
end
-- Pure: the mode picker at `age` s, `pick` s after a tile was picked (or < 0). Every TreadLoop s a look to the camera
-- (head pitch -6 degrees) and a hop .4; a pick: one hop .7, hands up. Reduced Motion: breath and sway only.
function Pose.treadmillSample(out,age,pick,reduced)
	base(out,age,reduced)
	if reduced then return out end
	local p=age%Pose.TreadLoop
	out.pitch=-rad(6)*window(p,2.6,4,.25)
	hop(out,p,3.2,.36,.4)
	if pick and pick>=0 then
		hop(out,pick,.1,.42,.7)
		out.hand=.12*window(pick,0,.8,.1)
	end
	return out
end
-- Pure: the line-up at `age` s since the pet joined, in `lane`, `untilGo` s to GO (nil: no countdown). The join:
-- one hop .8 with a full spin; then hops .18 every LineHop s, each lane LineOffset s later; on "1" a crouch, ready.
-- Reduced Motion: breath and sway only.
function Pose.lineupSample(out,age,lane,untilGo,reduced)
	base(out,age,reduced)
	if reduced then return out end
	if untilGo and untilGo>0 and untilGo<=1 then
		out.lower+=Pose.ReadyCrouch*smooth(math.min(1,(1-untilGo)/.15))
		return out
	end
	if age<Pose.JoinSeconds then
		local u=hop(out,age,.1,.55,.8)
		if u>=0 then out.yaw=TAU*smooth(u)end
		return out
	end
	local p=(age-Pose.JoinSeconds+(tonumber(lane)or 0)*Pose.LineOffset)%Pose.LineHop
	hop(out,p,.1,.22,.18)
	return out
end
-- The sample onto the visual's levers (k: the pet's size).
local function apply(visual,out,k)
	visual.careBodyLower=out.lower*k
	visual.careHand=out.hand*k
	visual.careHeadRoll=out.roll
	visual.careHeadPitch=out.pitch
	visual.careSquash=out.squash
end

-- cs, onStones, lane as Sim.spot. flags: air, tumble, stumble, puff, zoom, dash, finished. running: the race is on.
-- count: the racers in the heat (DashGrid centres the lanes on them).
function Pose.step(visual,state,cs,onStones,lane,flags,running,dt,reduced,count)
	local x,y,z,yaw=Grid.at(cs,onStones,lane,count)
	local k=(visual.poseScale or visual.worldScale or Pose.StudScale)/Pose.StudScale
	local dx,dz=x-state.x,z-state.z
	local moved=if state.placed then math.sqrt(dx*dx+dz*dz)else 0
	if moved>4 then moved=0 end -- a snap, not a run
	state.x,state.z,state.placed=x,z,true
	state.age=(state.age or 0)+dt
	-- Ages: an arc runs its own length, whatever the flag does.
	if flags.air and not state.airHeld and state.airAge<0 then state.airAge=0 end
	state.airHeld=flags.air==true
	if state.airAge>=0 then
		state.airAge+=dt
		if state.airAge>=Pose.JumpSeconds then state.airAge=-1 end
	end
	if flags.tumble then state.tumbleAge=if state.tumbleAge<0 then 0 else state.tumbleAge+dt
	elseif state.tumbleAge>=0 then state.tumbleAge=-1 end
	state.finishAge=if flags.finished then(if state.finishAge<0 then 0 else state.finishAge+dt)else -1
	visual.reducedEffects=reduced==true
	visual.gardenPivot,visual.gardenFocus=false,false
	visual.yaw=yaw
	visual.carePitch,visual.careBodyLower,visual.careHand,visual.careHeadPitch,visual.careFootForward=0,0,0,0,0
	visual.careHeadRoll,visual.careSquash=0,0
	local lift,pitch,steady=0,0,false
	if state.tumbleAge>=0 then
		visual.parkPose=true
		visual.gaitWeight,visual.movementBob,visual.travelSpeed=0,0,0
		visual.expression="startled"
		local u=state.tumbleAge/Pose.TumbleSeconds
		if u<1 and not reduced then
			pitch=u*TAU;lift=.35*k*math.sin(math.pi*u)
			visual.activitySit=false
		else
			visual.activitySit=true
			-- The shake dry: a small wobble of the head, never of the camera.
			if not reduced then visual.careHeadPitch=.12*math.sin(state.tumbleAge*18)end
		end
	elseif state.airAge>=0 then
		visual.parkPose=true
		local u=state.airAge/Pose.JumpSeconds
		lift=(if reduced then .6 else Pose.JumpHeight)*k*math.sin(math.pi*u)
		if not reduced then pitch=.24*(u-.5)end
		visual.careFootForward=.09*k*math.sin(math.pi*u)
		visual.gaitWeight,visual.movementBob=0,0
		visual.activitySit=false;visual.expression="joy"
	elseif running and not flags.finished then
		steady=true -- code review (beta 61): the running gait goes through the sampler's 15 Hz throttle, never dirty
		visual.parkPose=false;visual.activitySit=false
		local speed=if dt>0 then moved/dt else 0
		state.speed+=(speed-state.speed)*(1-math.exp(-12*dt))
		visual.travelSpeed=state.speed
		visual.gaitWeight=math.clamp((state.speed-.025)/3.5,0,1)
		visual.gaitPhase=if visual.gaitWeight<.002 then 0 else((visual.gaitPhase or 0)+math.min(moved/Follow.stride(state.speed,visual.worldScale),dt*Follow.CadenceCap)*TAU)%TAU
		visual.movementBob=Follow.bob(visual,reduced)
		visual.expression=if flags.puff or flags.stumble then "startled"elseif flags.zoom or flags.dash then "joy"else "curious"
		if flags.dash and not reduced then pitch=.1 end
	else
		-- Beta 60 row 3: the line-up and the arch are never still. Standing, cheer, the base layer always; the line-up
		-- adds the join hop-spin, the offset hops and the crouch on "1"; the arch keeps its two happy hops first.
		-- Beta (61) note 20: cheer (open eyes, a smile) on every Dash stage, never joy's squint.
		visual.parkPose=true;visual.activitySit=false
		visual.gaitWeight,visual.movementBob,visual.travelSpeed=0,0,0
		visual.expression="cheer"
		local out=state.out or {};state.out=out
		if flags.finished then
			base(out,state.age,reduced)
			if state.finishAge>=0 and state.finishAge<1.4 and not reduced then
				out.lift=.45*math.abs(math.sin(state.finishAge/1.4*TAU))
			end
		else
			if state.goSeq~=Pose.goSeq then state.goSeq=Pose.goSeq;state.goSeen=state.age end
			local untilGo=if state.age-(state.goSeen or 0)<.25 then Pose.untilGo else nil
			Pose.lineupSample(out,state.age,lane,untilGo,reduced)
		end
		apply(visual,out,k)
		lift=out.lift*k
		visual.yaw=yaw+out.yaw
	end
	if pitch~=0 then
		-- Turn about the middle of the body, not the feet (ParkPetPose's flip).
		local h=.6*k
		visual.carePitch=pitch
		local s=math.sin(pitch)
		x-=h*s*math.sin(yaw);z-=h*s*math.cos(yaw)
		lift+=h*(1-math.cos(pitch))
	end
	if not steady then visual.poseDirty=true end
	visual.origin=Vector3.new(x,y+lift,z)
end

-- Beta 12 U3 and U6: the pet on the sheets' stage (DashStage), at the origin facing the camera's side (yaw 0).
Pose.TreadSpeed=6.75 -- studs a second: a 100% pace at the Fun level
-- The run cycle on the spot (the mode picker), the look to the camera and its hops (state.pickAge: DashStage:pick()).
-- Reduced Motion: standing, breath and sway, cheer.
function Pose.treadmill(visual,state,dt,reduced)
	state.age=(state.age or 0)+dt
	if state.pickAge then
		state.pickAge+=dt
		if state.pickAge>1 then state.pickAge=nil end
	end
	local k=(visual.poseScale or visual.worldScale or Pose.StudScale)/Pose.StudScale
	visual.reducedEffects=reduced==true
	visual.gardenPivot,visual.gardenFocus=false,false
	visual.yaw=0;visual.activitySit=false
	visual.carePitch,visual.careFootForward=0,0
	visual.expression="cheer"
	if reduced then
		visual.parkPose=true
		visual.gaitWeight,visual.movementBob,visual.travelSpeed=0,0,0
	else
		visual.parkPose=false
		local speed=Pose.TreadSpeed*k
		visual.travelSpeed=speed
		visual.gaitWeight=1
		visual.gaitPhase=((visual.gaitPhase or 0)+math.min(speed*dt/Follow.stride(speed,visual.worldScale),dt*Follow.CadenceCap)*TAU)%TAU
		visual.movementBob=Follow.bob(visual,reduced)
	end
	local out=state.out or {};state.out=out
	Pose.treadmillSample(out,state.age,state.pickAge or -1,reduced)
	apply(visual,out,k)
	visual.poseDirty=true
	visual.origin=Vector3.new(0,out.lift*k,0)
end
-- The finish pose on the results stage: the per-place loop until the sheet closes (Pose.podiumSample). Never sad.
-- Reduced Motion: standing (not sitting), breath and a 3 degree sway, cheer, hands up for 1st to 3rd; no lift or yaw.
-- Answers the sample's confetti moment ("burst" | "puff" | nil) for DashResultsSheet.
function Pose.podium(visual,state,dt,place,reduced)
	local prev=state.podiumAge or 0
	state.podiumAge=prev+dt
	local age=state.podiumAge
	local k=(visual.poseScale or visual.worldScale or Pose.StudScale)/Pose.StudScale
	local out=state.out or {};state.out=out
	Pose.podiumSample(out,age,prev,place,reduced)
	visual.reducedEffects=reduced==true
	visual.gardenPivot,visual.gardenFocus=false,false
	visual.yaw=out.yaw;visual.parkPose=true
	visual.gaitWeight,visual.movementBob,visual.travelSpeed=0,0,0
	visual.carePitch,visual.careFootForward=0,0
	visual.expression="cheer"
	visual.activitySit=false
	apply(visual,out,k)
	visual.poseDirty=true
	visual.origin=Vector3.new(0,out.lift*k,0)
	return out.event
end
return Pose
