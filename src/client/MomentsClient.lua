-- Cute moments batch 1 on my screen (slice M1; artifacts/handoff-2026-12/FABLE-BRIEFS.md section 2, PLAN-G2-M1-R1 M1's
-- architect table wins; Shared.PetMoments holds the rules). Owned by RoomView (Room.new, garden1Step's poll, destroy),
-- never wired through init.client (its register limit). Switch: Alive `moments`; off, poll returns after one cached read
-- and nothing here draws, sends or listens: live is today exactly.
--   copycat, sneeze, helmet, butterfly, hiccups  poses on my own pet only (visual.momentPose, GardenPetVisual's overlay),
--      their cues and parts, here. Helmet and butterfly ask the server to hold the pet still (GardenIntent "moment").
--   zoomies  the server runs it (every screen draws the pose through PetFollow); here only its puffs, cues and tick.
--   lean     PetCamera's moment and sit leans ask lean(): never past 8 studs a second, never after my own camera input.
-- One Heartbeat while a moment plays (or a bubble floats), disconnected when idle; one fluff part, reused.
-- AliveBudget is read once at a moment's start (Shared.PetMoments.tier: level 1 no particles or butterfly, level 2 and
-- Reduced Motion the face and the sound only).
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local UserInputService=game:GetService("UserInputService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Moments=require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetMoments"))

local M={}
M.CheckEvery=.25
M.IdleSlot=7            -- s of my pet standing idle: one slot (the butterfly's 1 in 5, the hiccups' 1 in 12)
M.HelmetWait=60         -- s after a reveal closes that the helmet may still start
M.ForceWait=10          -- s a /moment waits for a free garden
M.HoldGrace=1.5         -- s for the server's hold to show in the snapshot
M.SitCancel=4           -- s my camera input keeps the sit lean off
M.TapGrace=.8           -- s after a moment took a tap that the pet's own click stays refused
M.Day=.3                -- PetFace.daylight() at or over this: day (the sneeze's rule)
M.Dusk=.45              -- under this the butterfly carries a warm light
M.FluffColor=Color3.fromHex("#F4F1EA")
M.FluffSize=.14
M.HelmetWidth=1.1       -- x the head's width (the shell covers the eyes)
M.BubbleSize=.45
M.BubbleLife=6
M.SneezeChi=.20         -- s into pet_sneeze at speed 1 (AUDIO-NOTES.md): started this long / speed before the snap
M.SneezeVolume=.40
-- BoardAudio cues {name, speed, volume}
M.Cues=table.freeze({
	tok1={"egg_tok_1",1,.25},tok2={"egg_tok_2",1,.25},tok3={"egg_tok_3",1,.25},boop={"bear_boop",1,.35},boopSoft={"bear_boop",1,.3},
	squeak={"snack_happy_squeak",1,.3},sniff1={"snack_sniff",1.2,.25},sniff2={"snack_sniff",1.35,.25},
	bump={"egg_tok_2",1,.3},knock={"asmr_pop_b",1,.5},wobble={"egg_wobble",1,.2},leave={"snack_happy_coo",1,.25},
	hic={"egg_tok_1",1.6,.2},pop={"asmr_pop_c",1,.45},lap={"streak_whoosh",1,.15},skid={"spin_whoosh",1,.3},flop={"bear_boop",1,.3},
	up={"snack_happy_squeak",1,.3},
	-- batch 2 (FABLE-BRIEFS-2 2.1)
	peekCoo={"pet_coo_1",1,.2},clap={"snack_happy_squeak",1,.25},hatLift={"spin_whoosh",1,.2},hatBounce={"egg_tok_1",1,.2},
	hatOn={"bear_boop",1,.25},splashSniff={"snack_sniff",1,.2},splashNose={"asmr_pop_c",1,.3},splashShake={"egg_wobble",1.6,.3},
})
-- Batch 2's look numbers
M.WaterColor=Color3.fromHex("#CFE9F2")
M.DropSize,M.SprayCount,M.SpraySize,M.SprayLife=.12,10,.06,.5
M.LensDrops=table.freeze({{size=28,x=-96,y=86},{size=18,x=-142,y=122}}) -- px from the top right; slide 40 px over .8 s
M.HatSteps=1.0          -- studs my pet steps after its hat (inside Moments.Wander)

-- ── Pure ─────────────────────────────────────────────────────────────────────────────────────────────────────────
local function smooth(t)t=math.clamp(t,0,1);return t*t*(3-2*t)end
local function bump(t,a,b)if t<=a or t>=b then return 0 end;return math.sin((t-a)/(b-a)*math.pi)end
M.smooth,M.bump=smooth,bump
-- The pet family's coo pitch (PetCooScheduler.Pitch: pip 1, puddle .92, wick 1.12, orbit .84; family aliases by
-- PetCooPose.family), else 1.
function M.pitchOf(petId,pitches,family)
	pitches=pitches or {pip=1,puddle=.92,wick=1.12,orbit=.84}
	if type(petId)=="string"and pitches[petId]then return pitches[petId]end
	if type(family)=="function"then
		local alias=family(petId)
		for id,p in pairs(pitches)do if family(id)==alias then return p end end
	end
	return 1
end
-- When pet_sneeze starts, s before the snap (its "chi" lands on the snap at the family's speed).
function M.sneezeLead(pitch)return M.SneezeChi/math.max(tonumber(pitch)or 1,.1)end
-- The day table with the sneeze raised (the switch on, a pet with no table of its own).
function M.sneezeWeights(day)
	local out={}
	for k,w in pairs(day or {})do out[k]=w end
	out.sneeze=Moments.SneezeWeight
	return {day=out}
end
-- The helmet's three blind steps: {turn (rad), dist (studs)}; turns 40 to 90 degrees, alternating, inside Wander.
function M.helmetSteps(random)
	local steps={}
	local side=if random:NextNumber()<.5 then -1 else 1
	for i=1,3 do
		steps[i]={turn=side*math.rad(random:NextNumber(40,90)),dist=.45}
		side=-side
	end
	return steps
end
-- The offset and yaw after `t` s of the steps (each 1.2 s: a .3 s turn, a .6 s shuffle, a .3 s bump stop), never past
-- Wander studs from home.
function M.helmetWalk(steps,t,yaw0)
	local offset,yaw=Vector3.zero,0
	for i,step in ipairs(steps)do
		local a=t-(i-1)*1.2
		if a<=0 then break end
		yaw+=step.turn*smooth(a/.3)
		local walk=smooth((a-.3)/.6)
		local heading=(yaw0 or 0)+yaw
		offset+=Vector3.new(math.sin(heading),0,math.cos(heading))*step.dist*walk
	end
	if offset.Magnitude>Moments.Wander then offset=offset.Unit*Moments.Wander end
	return offset,yaw
end
-- The first bubble within `radius` px of (x, y): points = {Vector2 | false}. Its index or nil.
function M.bubbleHit(points,x,y,radius)
	local best,gap=nil,radius
	for i,p in ipairs(points)do
		if p then
			local d=(p-Vector2.new(x,y)).Magnitude
			if d<=gap then best,gap=i,d end
		end
	end
	return best
end

-- Poses (visual.momentPose; GardenPetVisual's overlay fields: face, sit, hop (studs), lean, roll, squash, paws, headYaw,
-- headPitch, eye, cross, crossUp, spin, offset). `tier`: "face" keeps the face (and the eyes) alone.
local function faceOnly(p)return {face=p.face,eye=p.eye,cross=p.cross}end
-- copycat: hops at `jumps` (s, the player's jumps) .15 s later, the third over-rotates onto its bottom.
function M.copycatPose(t,jumps,scale,tier)
	scale=scale or 1
	local p={face="pleased",hop=0}
	local heights={.11,.14,.18}
	for i,at in ipairs(jumps)do
		local u=t-at-.15
		if i<3 and u>0 and u<.35 then p.hop+=math.sin(u/.35*math.pi)*heights[i]*scale end
		if i==3 and u>0 then
			if u<.4 then p.hop+=math.sin(u/.4*math.pi*.75)*heights[3]*scale;p.lean=-math.rad(35)*smooth(u/.3)
			elseif u<.8 then p.face="startled";p.sit=1;p.squash=.12*bump(u,.4,.6);p.lean=-math.rad(35)*(1-smooth((u-.4)/.25))
			else p.face="joy";p.sit=1-smooth((u-1.6)/.4);p.paws=.5*bump(u,.9,1.5)end
		end
	end
	if tier=="face"then return faceOnly(p)end
	return p
end
-- sneeze: snapAt (s) is the sneeze beat's snap; the fluff on the nose before it, the sit and the head shake after.
function M.sneezePose(t,snapAt,tier)
	local p={}
	if t<snapAt then
		p.cross=.02*smooth((t-.4)/.5);p.crossUp=-.004*smooth((t-.4)/.5)
	else
		local u=t-snapAt
		p.sit=smooth(u/.15)*(1-smooth((u-1.1)/.3))
		p.squash=.1*bump(u,0,.25)
		if u<.4 then p.face="startled"
		else p.face="content";p.headYaw=math.rad(14)*math.sin((u-.4)/.2*math.pi)*math.exp(-(u-.4)*2.5)*(if u<1 then 1 else 0)end
	end
	if tier=="face"then return faceOnly(p)end
	return p
end
-- helmet: worn from .6 s; blind steps from 1 s; then a tilt and paws out until a tap or its own shake-off.
function M.helmetPose(t,steps,offAt,yaw0,tier)
	local p={face="curious",paws=0}
	if offAt==nil or t<offAt then
		if t>=1 and t<4.6 then
			local off,yaw=M.helmetWalk(steps,t-1,yaw0)
			p.offset,p.spin=off,yaw
			p.squash=0
			for i=1,3 do p.squash=math.max(p.squash,.06*bump(t-1,(i-1)*1.2+.9,(i-1)*1.2+1.2))end
		elseif t>=4.6 then
			local off,yaw=M.helmetWalk(steps,3.6,yaw0)
			p.offset,p.spin=off,yaw
			p.headPitch=math.rad(4);p.headYaw=math.rad(9)*math.sin(t*1.3)*.5;p.paws=.5*smooth((t-4.6)/.4)
		end
	else
		local u=t-offAt
		local off,yaw=M.helmetWalk(steps,3.6,yaw0)
		local back=1-smooth(u/.8)
		p.offset,p.spin=off*back,yaw*back
		p.face=if u<.25 then "startled"else "joy"
		p.hop=math.sin(math.clamp((u-.35)/.35,0,1)*math.pi)*.1
	end
	if tier=="face"then return faceOnly(p)end
	return p
end
-- butterfly: lands at 1.5 s, sits on the nose 1.6 s (eyes crossed and wide), leaves at 3.1, three quick steps after it.
function M.butterflyPose(t,yaw0,tier)
	local p={face="curious"}
	if t>=1.3 and t<3.3 then p.eye=1.3/1.16;p.cross=.02*smooth((t-1.3)/.3);p.crossUp=-.004 end
	if t>=3.1 then
		local u=t-3.1
		local k=smooth(u/.9)
		local heading=yaw0 or 0
		p.offset=Vector3.new(math.sin(heading),0,math.cos(heading))*.75*k
		p.paws=.6*bump(u,0,1.4)
		p.hop=.04*math.abs(math.sin(u/.3*math.pi))*(if u<.9 then 1 else 0)
		p.headPitch=-math.rad(12)*smooth((u-.9)/.4)
		if u>1.3 then p.face="pleased"end
		-- eased back home over the last second
		if t>4 then p.offset*=1-smooth((t-4)/1)end
	end
	if tier=="face"then return faceOnly(p)end
	return p
end
-- hiccups: a 6% hop each at `at` (s).
M.HiccupAt=table.freeze({.6,1.8,3.0})
function M.hiccupPose(t,scale,tier)
	local p={face="content",hop=0}
	for _,at in ipairs(M.HiccupAt)do
		local u=t-at
		if u>=0 and u<.3 then p.hop+=math.sin(u/.3*math.pi)*.06*(scale or 1)*1.4;p.face="startled";p.squash=.08*bump(u,.2,.3)end
	end
	if tier=="face"then return faceOnly(p)end
	return p
end

-- Batch 2. hatgust: startled with paws up (.3 s), three quick steps after the hat downwind (`turn`: the relative yaw to
-- face it), a bend to pick it up, it goes back on at 3.2 s, the steps back home by 4.5 s.
function M.hatGustPose(t,turn,scale,tier)
	scale=scale or 1
	local p={face="curious"}
	if t<.3 then p.face="startled";p.paws=.6*smooth(t/.12)
	elseif t<.6 then p.paws=.6*(1-smooth((t-.3)/.3))
	end
	local go=smooth((t-.6)/1.2)*(1-smooth((t-3.4)/1.0))
	p.spin=(turn or 0)*go
	p.step=go -- the controller turns it into the downwind offset (M.HatSteps studs at most)
	p.hop=0
	for i=1,3 do p.hop+=.04*scale*bump(t,.6+(i-1)*.4,.6+i*.4)end
	if t>=1.8 and t<2.8 then p.headPitch=math.rad(25)*bump(t,1.8,2.8)*1.4;p.paws=.5*bump(t,2.2,3.2)end
	if t>=2.8 and t<3.4 then p.face="pleased";p.paws=.6*bump(t,2.6,3.3)end
	if t>=3.4 then p.face="joy"end
	if tier=="face"then return faceOnly(p)end
	return p
end
-- Batch 2. splash: `turn` (relative yaw to the fountain): a lean over the rim looking down, the droplet on the nose at
-- 1.2 s (eyes cross), the shake from 1.6 (three damped swings of 14 degrees), pleased and one hop at 2.9, home by 4.2.
M.SplashNose,M.SplashShake,M.SplashHop=1.2,1.6,2.9
function M.splashPose(t,turn,scale,tier)
	scale=scale or 1
	local face=smooth(t/.4)*(1-smooth((t-3.4)/.7))
	local p={face="curious",spin=(turn or 0)*face,headPitch=math.rad(20)*smooth(t/.5)*(1-smooth((t-M.SplashNose)/.3)),
		headYaw=math.rad(8)*smooth(t/.5)*(1-smooth((t-M.SplashNose)/.3))}
	if t>=M.SplashNose and t<M.SplashShake then p.face="startled";p.cross=.02;p.crossUp=-.004 end
	if t>=M.SplashShake and t<M.SplashHop then
		local u=t-M.SplashShake
		p.face="startled";p.headYaw=math.rad(14)*math.sin(u/.33*math.pi)*math.exp(-u*1.6)*(if u<1 then 1 else 0)
	end
	if t>=M.SplashHop then p.face="pleased";p.hop=.1*scale*bump(t,M.SplashHop,M.SplashHop+.35)end
	if tier=="face"then return faceOnly(p)end
	return p
end
-- Batch 2, the hat's flight (pure): the hat's centre `k` (0..1 over .9 s) from `from` to `land`: one fall and two
-- small bounces (.25, .1 studs); the bounce times (k) are M.HatBounces.
M.HatBounces={.5,.75}
function M.hatArc(k,from,land)
	k=math.clamp(k,0,1)
	local flat=from:Lerp(land,k)
	local y
	if k<.5 then local u=k/.5;y=from.Y+(land.Y-from.Y)*u*u+.35*math.sin(u*math.pi)
	elseif k<.75 then y=land.Y+.25*math.sin((k-.5)/.25*math.pi)
	else y=land.Y+.1*math.sin((k-.75)/.25*math.pi)end
	return Vector3.new(flat.X,y,flat.Z)
end

-- ── The controller (RoomView owns it) ────────────────────────────────────────────────────────────────────────────────
local Ctrl={};Ctrl.__index=Ctrl
M.Ctrl=Ctrl
-- room: the RoomView. deps (optional, specs): on(), now(), random, gui(), level(), reduced().
function M.new(room,deps)
	deps=deps or {}
	local self=setmetatable({room=room,d=deps,clock=Moments.clock(),random=deps.random or Random.new(),jumps={},reveals=0,
		checkAt=-math.huge,onAt=-math.huge,on=false,idle=0,idleSlots=0,bubbles={},tapAt=-math.huge,cancelAt=-math.huge},Ctrl)
	self.now=deps.now or os.clock
	-- Batch 2 (the wishing star, PLAN-2): WishClient is mounted from LifeScene, which has no RoomView; it reaches my pet,
	-- the visitors and the guests through the newest controller (never through init.client, at its register limit).
	if not deps.spec then M.current=self end
	return self
end
local function try(fn,...)local ok,v=pcall(fn,...);if ok then return v end;return nil end
function Ctrl:isOn()
	local now=self.now()
	if now-self.onAt>=1 then
		self.onAt=now
		self.on=if self.d.on then self.d.on()==true else Moments.on()
	end
	return self.on
end
-- Batch 2's switch (Alive `moments2`, under `moments`), read at most once a second.
function Ctrl:isOn2()
	if not self:isOn()then return false end
	local now=self.now()
	if now-(self.on2At or -math.huge)>=1 then
		self.on2At=now
		self.on2=if self.d.on2 then self.d.on2()==true else Moments.on2()
	end
	return self.on2==true
end
function Ctrl:audio(key,speed)
	local c=M.Cues[key]
	local audio=self.room and self.room.audio
	if c and audio and audio.play then pcall(audio.play,audio,c[1],speed or c[2],c[3])end
end
function Ctrl:tick(strong)
	pcall(function()
		local Haptics=require(script.Parent.Haptics)
		Haptics.play(if strong then "moment_knock"else "moment_tick",Haptics.pattern("Small",4,if strong then {{.6,.6,45}}else {{.35,.35,25}}))
	end)
end
function Ctrl:root()
	local character=Players.LocalPlayer and Players.LocalPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end
function Ctrl:reduced()
	if self.d.reduced then return self.d.reduced()==true end
	local r=self.room
	return(r.reduceEffects and r.reduceEffects()==true)or game:GetService("GuiService").ReducedMotionEnabled==true
end
function Ctrl:tierNow()
	local level=0
	if self.d.level then level=self.d.level()
	else level=try(function()return require(script.Parent.AliveBudget).level()end)or 0 end
	return Moments.tier(level,self:reduced())
end
-- The gate's facts this frame (Shared.PetMoments.blocked); near: the moment's own limit; during: asked by the moment
-- that is playing (its own play is not a reason).
function Ctrl:gate(near,during)
	local r=self.room
	local pet=r.pet
	local root=self:root()
	local screen=r.destroyed or r.busy or r.focusing or r.focusTransitioning or r.menuOpen or(r.overlayOpen and r.overlayOpen())
		or r.arrivalPlacementPending or(r.controls and r.controls.Visible~=true)or(r.garden1Blocked and r:garden1Blocked())
	if not screen then
		screen=try(function()return require(script.Parent.GrowClient).screenUp(Players.LocalPlayer:FindFirstChildOfClass("PlayerGui"))end)==true
			or try(function()return require(script.Parent.WorldInput).blocked()end)==true
	end
	local actor=r.ownActor
	local busy=actor==nil or actor.parkId~=nil or actor.care~=nil or actor.lead~=nil or actor.dash~=nil or r.dashHeld~=nil
		or actor.action=="comeRun"or actor.action=="comeWalk"or actor.action=="catchup"or actor.action=="greet"
	local snapshot=try(function()return require(script.Parent.OwnerSnapshot).read()end)
	local distance,onScreen=nil,nil
	if pet and pet.origin and root then
		distance=(root.Position-pet.origin).Magnitude
		local camera=workspace.CurrentCamera
		if camera then local _,visible=camera:WorldToViewportPoint(pet.origin);onScreen=visible end
	end
	return Moments.blocked({on=self:isOn(),mode=if r.mode=="Room"and r.target=="Room"then "Room"else r.mode,screen=screen,
		petted=type(snapshot)=="table"and snapshot.lastPetAward~=nil,growing=r.grow~=nil and r.grow.playing==true,busy=busy,
		playing=self.playing~=nil and not during,distance=distance,near=near,onScreen=onScreen})
end

-- Every rendered frame (RoomView.garden1Step). Off: one cached read.
function Ctrl:poll()
	if self.destroyed then return end
	if not self:isOn()then
		if self.playing then self:stop("off")end
		self:unweight()
		self:unlisten()
		return
	end
	self:listen()
	local now=self.now()
	if now-self.checkAt<M.CheckEvery then return end
	local dt=now-self.checkAt
	self.checkAt=now
	local r=self.room
	-- batch 2: the deck peeker (the deck is open, so never the garden's gate)
	local okPeek,peekProblem=pcall(self.peekStep,self)
	if not okPeek and not self.peekWarned then self.peekWarned=true;warn("[Moment] peeker: "..tostring(peekProblem))end
	local pet=r.pet
	if not pet then return end
	-- the sneeze's weight while the switch is on (a pet with its own table keeps it: G2's Newborn already has 8)
	if pet.beatWeights==nil then
		local Beats=try(function()return require(script.Parent.PetIdleBeats)end)
		if Beats then self.weights=M.sneezeWeights(Beats.DayWeights);pet.beatWeights=self.weights;self.weighted=pet end
	end
	self:zoomiesWatch()
	if self.playing then return end
	-- the idle slots (the pet standing, nothing playing)
	local actor=r.ownActor
	local idle=(pet.gaitWeight or 0)<.03 and actor~=nil and(actor.behavior=="follow"or actor.behavior=="rest")
	if idle then self.idle+=math.min(dt,1)else self.idle=0 end
	local forced=self.forced
	if forced and now-forced.at>M.ForceWait then self.forced=nil;warn("[Moment] /moment "..forced.name..": the garden was not free");forced=nil end
	if forced then
		if self:gate(Moments.Near)==nil then self.forced=nil;self:start(forced.name,true)end
		return
	end
	-- batch 2, hatgust: a gust of GustMin or more reaching my idle pet in a Hat, one chance a gust
	if idle and self:isOn2()and self:gustCheck(pet,now)then return end
	-- sneeze: a day sneeze beat just started
	local beat=pet.idleBeat
	if beat and beat.kind=="sneeze"and beat.count~=self.sneezeCount and(beat.age or 0)<.3 then
		self.sneezeCount=beat.count
		local daylight=try(function()return require(script.Parent.PetFace).daylight()end)or 1
		if daylight>=M.Day and Moments.ready(self.clock,"sneeze",now)and self:gate()==nil and Moments.roll("sneeze",self.random:NextNumber())then
			self:start("sneeze")
			return
		end
	end
	-- helmet: back in the garden after a reveal closed
	local helmet=self.helmetAt
	if helmet and now-helmet>M.HelmetWait then self.helmetAt=nil;helmet=nil end
	if helmet and self:gate()==nil then
		self.helmetAt=nil
		if Moments.ready(self.clock,"helmet",now)and Moments.helmetRoll(self.reveals,self.random:NextNumber())then self:start("helmet");return end
	end
	-- an idle slot: the butterfly by a flower patch, else the hiccups
	if idle and self.idle>=M.IdleSlot then
		self.idle=0
		if self:gate()~=nil then return end
		-- batch 2, splash: by the fountain's rim by day, 1 in 5 of these slots
		if self:isOn2()and Moments.ready(self.clock,"splash",now)and self:nearFountain()
			and(try(function()return require(script.Parent.PetFace).daylight()end)or 1)>=M.Day
			and Moments.roll("splash",self.random:NextNumber())then self:start("splash");return end
		if self:nearFlowers()and Moments.ready(self.clock,"butterfly",now)and Moments.allowed("butterfly",self:tierNow())
			and Moments.roll("butterfly",self.random:NextNumber())then self:start("butterfly");return end
		if Moments.ready(self.clock,"hiccups",now)and Moments.roll("hiccups",self.random:NextNumber())then self:start("hiccups");return end
	end
end
function Ctrl:nearFlowers()
	local pet=self.room.pet
	if not pet or not pet.origin then return nil end
	local Dressing=try(function()return require(ReplicatedStorage.Shared.WorldDressing)end)
	if not Dressing then return nil end
	local best,gap=nil,Moments.ButterflyNear
	for _,f in ipairs(Dressing.Flowers)do
		local d=Vector2.new(f[1]-pet.origin.X,f[3]-pet.origin.Z).Magnitude
		if d<=gap then best,gap=Vector3.new(f[1],f[2],f[3]),d end
	end
	return best
end
-- Listeners, only while the switch is on: my jumps (copycat), the reveals (helmet), /moment, the camera input (lean).
function Ctrl:listen()
	if self.listening then return end
	self.listening={}
	local function watch(signal,fn)table.insert(self.listening,signal:Connect(fn))end
	local function hook(character)
		if self.jumpConn then self.jumpConn:Disconnect();self.jumpConn=nil end
		local humanoid=character and character:WaitForChild("Humanoid",5)
		if humanoid and self.listening then
			self.jumpConn=humanoid.StateChanged:Connect(function(_,new)if new==Enum.HumanoidStateType.Jumping then self:jumped()end end)
		end
	end
	local player=Players.LocalPlayer
	if player then
		watch(player.CharacterAdded,function(c)task.spawn(hook,c)end)
		if player.Character then task.spawn(hook,player.Character)end
	end
	pcall(function()
		local Machine=require(script.Parent.EggMachineClient)
		self.revealListener=function(eggType,shell)self:revealed(eggType,shell)end
		table.insert(Machine.closedListeners,self.revealListener)
	end)
	pcall(function()
		local remote=ReplicatedStorage:WaitForChild("Remotes"):FindFirstChild("PetMoment")
		if remote then
			self.remote=remote
			watch(remote.OnClientEvent,function(packet)
				if type(packet)=="table"and packet.kind=="play"and Moments.known(packet.name)and packet.name~="zoomies"then
					if not Moments.enabled(packet.name,self:isOn2())then return end -- batch 2 with `moments2` off: nothing
					if packet.name=="peeker"then self.peekForced=true;return end -- the next deck open (or this one) peeks
					self.forced={name=packet.name,at=self.now()}
				end
			end)
		end
	end)
	watch(UserInputService.InputChanged,function(input,processed)self:cameraInput(input,processed)end)
	watch(UserInputService.TouchPinch,function()self:cancelLean()end)
	-- batch 2: my merges reach the deck peeker (AeroJuice.playCombo calls it for every merge of mine)
	pcall(function()
		local Juice=require(script.Parent.AeroJuice)
		self.mergeListener=function(tier,chain,cleared)self:deckMerge(tier,chain,cleared)end
		Juice.mergeListener=self.mergeListener
	end)
end
function Ctrl:unlisten()
	if not self.listening then return end
	for _,c in ipairs(self.listening)do c:Disconnect()end
	self.listening=nil
	if self.jumpConn then self.jumpConn:Disconnect();self.jumpConn=nil end
	if self.mergeListener then
		pcall(function()
			local Juice=require(script.Parent.AeroJuice)
			if Juice.mergeListener==self.mergeListener then Juice.mergeListener=nil end
		end)
		self.mergeListener=nil
	end
	if self.revealListener then
		pcall(function()
			local list=require(script.Parent.EggMachineClient).closedListeners
			local i=table.find(list,self.revealListener)
			if i then table.remove(list,i)end
		end)
		self.revealListener=nil
	end
end
function Ctrl:unweight()
	local pet=self.weighted
	if pet and pet.beatWeights==self.weights then pet.beatWeights=nil end
	self.weighted=nil
end
function Ctrl:revealed(eggType,shell)
	self.reveals+=1
	self.helmetAt=self.now()
	self.helmetEgg=shell or eggType
end
-- A jump of mine: the copycat's hops (and its trigger on the third inside 4 s).
function Ctrl:jumped()
	if self.destroyed or not self:isOn()then return end
	local now=self.now()
	local p=self.playing
	if p and p.name=="copycat"then
		if #p.jumps<3 and not p.forced then
			table.insert(p.jumps,now-p.start)
			if #p.jumps==3 then p.paid=true;self:marked(p)end
		end
		return
	end
	if p then return end
	if not Moments.ready(self.clock,"copycat",now)or self:gate(Moments.CopycatNear)~=nil then return end
	self:start("copycat")
end

-- ── Playing ────────────────────────────────────────────────────────────────────────────────────────────────────────
function Ctrl:start(name,forced)
	local r=self.room
	local pet=r.pet
	if not pet or self.playing then return false end
	local tier=self:tierNow()
	if not Moments.allowed(name,tier)then
		if forced then warn("[Moment] /moment "..name..": not at this budget ("..tier..")")end
		return false
	end
	if not Moments.enabled(name,self:isOn2())then return false end -- batch 2 needs `moments2`
	self:straighten() -- a crooked hat (batch 2) goes straight back on before anything else plays
	local now=self.now()
	local p={name=name,start=now,tier=tier,pet=pet,forced=forced==true,fired={},jumps={},yaw0=pet.yaw or 0,
		length=Moments.Length[name]or 4,scale=pet.scale or 1}
	if name=="hatgust"then
		p.hats=M.hats(pet)
		if #p.hats==0 then if forced then warn("[Moment] /moment hatgust: my pet wears no Hat")end;return false end
		local Look=require(script.Parent.PetLookAt)
		p.dir=require(ReplicatedStorage.Shared.Wind).Direction
		p.turn=Look.relative(pet.origin,pet.yaw,pet.origin+p.dir)
	elseif name=="splash"then
		p.place=try(function()return require(script.Parent.AeroFountain).live()end)
		if not p.place then if forced then warn("[Moment] /moment splash: no fountain (the Aero world kit is off)")end;return false end
		p.turn=require(script.Parent.PetLookAt).relative(pet.origin,pet.yaw,p.place.centre)
	end
	self.playing=p
	-- a running idle beat ends; none starts while a moment plays (its gap is held)
	local beat=pet.idleBeat
	if beat then beat.kind=nil;beat.idle=0;beat.last=beat.clock end
	if name=="copycat"then
		if forced then p.jumps={0,.55,1.1};p.paid=true else p.jumps={0}end
		p.length=if forced then 3.2 else 4+.2
	elseif name=="sneeze"then
		p.pitch=M.pitchOf(pet.petId,try(function()return require(script.Parent.PetCooScheduler).Pitch end),
			try(function()local Pose=require(script.Parent.PetCooPose);return Pose.family end))
		p.snapAt=1.2+.7*1.4
	elseif name=="helmet"then
		p.steps=M.helmetSteps(self.random)
		p.length=Moments.HoldMax
		self:hold(name,Moments.HoldMax)
	elseif name=="butterfly"then
		p.patch=self:nearFlowers()
		self:hold(name,p.length+1)
	elseif name=="hatgust"or name=="splash"then
		self:hold(name,p.length+1)
	end
	if name~="copycat"then self:marked(p)end
	self:run()
	return true
end
-- A moment counts once it really plays (the copycat at its third jump): the clock, then one pet_moment report.
function Ctrl:marked(p)
	if p.counted then return end
	p.counted=true
	Moments.mark(self.clock,p.name,self.now())
	if self.remote then pcall(self.remote.FireServer,self.remote,{kind="shown",name=p.name})end
end
function Ctrl:hold(name,seconds)
	local r=self.room
	pcall(function()
		local pet=r.shownPet
		local remote=ReplicatedStorage:WaitForChild("Remotes"):FindFirstChild("GardenIntent")
		if remote then remote:FireServer({kind="moment",name=name,seconds=seconds,petId=pet and pet.id})end
	end)
end
function Ctrl:release()
	pcall(function()
		local remote=ReplicatedStorage:WaitForChild("Remotes"):FindFirstChild("GardenIntent")
		if remote then remote:FireServer({kind="momentEnd"})end
	end)
end
function Ctrl:run()
	if self.beat then return end
	self.beat=RunService.Heartbeat:Connect(function(dt)
		local ok,problem=pcall(self.step,self,dt)
		if not ok then
			if not self.warned then self.warned=true;warn("[Moment] "..tostring(problem))end
			self:stop("error")
		end
		if not self.playing and next(self.bubbles)==nil and not self.crooked and self.beat then self.beat:Disconnect();self.beat=nil end
	end)
end
-- Once each cue key a moment (key: an id; when: s).
local function cueAt(self,p,t,key,when,cue,speed)
	if t>=when and not p.fired[key]then p.fired[key]=true;self:audio(cue,speed);return true end
	return false
end
function Ctrl:step(dt)
	self:bubbleStep(dt)
	self:crookedStep() -- batch 2: the crooked hat's 20 s and its pat
	local p=self.playing
	if not p then return end
	local r=self.room
	local pet=r.pet
	local now=self.now()
	local t=now-p.start
	if pet~=p.pet or pet==nil or pet.destroyed then self:stop("pet");return end
	-- stops cleanly: a call, a menu or the deck, focus, more than 20 studs away
	local why=self:gate(Moments.Near,true)
	if why and why~="OffScreen"then self:stop(why);return end
	local actor=r.ownActor
	if Moments.Hold[p.name]and t>M.HoldGrace and(actor==nil or actor.action~="moment")and not p.offAt then self:stop("released");return end
	local tier=p.tier
	local pose
	if p.name=="copycat"then
		if not p.paid and t>Moments.JumpWindow then self:stop("noThird");return end
		pose=M.copycatPose(t,p.jumps,p.scale,tier)
		for i,at in ipairs(p.jumps)do
			local land=at+.15+(if i==3 then .4 else .35)
			if i<3 then cueAt(self,p,t,"tok"..i,land,"tok"..i)
			elseif cueAt(self,p,t,"tok3",land,"tok3")then self:audio("boop");self:tick(false)end
		end
		if p.paid then
			local third=p.jumps[3]
			cueAt(self,p,t,"squeak",third+1.25,"squeak")
			if t>=third+2.1 then self:stop("done");return end
		end
	elseif p.name=="sneeze"then
		pose=M.sneezePose(t,p.snapAt,tier)
		cueAt(self,p,t,"sniff1",.5,"sniff1");cueAt(self,p,t,"sniff2",.9,"sniff2")
		if tier~="face"and t>=1.2 and not p.fired.beat then p.fired.beat=true;pcall(r.playBeat,r,"sneeze")end
		local lead=M.sneezeLead(p.pitch)
		if t>=p.snapAt-lead and not p.fired.chi then
			p.fired.chi=true
			-- pet_sneeze at the family pitch; not loaded: the brief's stand-in (snack_happy_squeak at 1.5)
			local audio=r.audio
			local ok,played=false,false
			if audio and audio.play then ok,played=pcall(audio.play,audio,"pet_sneeze",p.pitch,M.SneezeVolume)end
			if not(ok and played)then self:audio("squeak",1.5)end
		end
		if cueAt(self,p,t,"sit",p.snapAt+.1,"boopSoft")then self:tick(false)end
		if tier~="face"then self:fluffStep(p,t,pet)end
	elseif p.name=="helmet"then
		pose=self:helmetStep(p,t,pet)
	elseif p.name=="butterfly"then
		pose=M.butterflyPose(t,p.yaw0,tier)
		self:butterflyStep(p,t,pet)
		if t>=1.5 and not p.fired.coo then p.fired.coo=true;pet.pendingCoo="pet_coo_1"end
		cueAt(self,p,t,"leave",3.1,"leave")
	elseif p.name=="hatgust"then
		pose=self:hatStep(p,t,pet)
	elseif p.name=="splash"then
		pose=self:splashStep(p,t,pet)
	elseif p.name=="hiccups"then
		pose=M.hiccupPose(t,p.scale,tier)
		for i,at in ipairs(M.HiccupAt)do
			if cueAt(self,p,t,"hic"..i,at,"hic")and tier~="face"then self:bubble(pet)end
		end
	end
	pet.momentPose=pose;pet.poseDirty=true
	-- no idle beat starts while a moment plays (the sneeze's own beat runs on)
	local beat=pet.idleBeat
	if beat and beat.clock then beat.last=beat.clock end
	if p.length and t>=p.length and p.name~="copycat"then self:stop("done")end
end
function Ctrl:stop(why)
	local p=self.playing
	if not p then return end
	self.playing=nil
	local pet=p.pet
	if pet and not pet.destroyed then pet.momentPose=nil;pet.poseDirty=true end
	if p.suppressed then for entry,was in pairs(p.suppressed)do entry.suppressed=was end end
	if p.shell then pcall(p.shell.Destroy,p.shell);p.shell=nil end
	if p.fly then for _,part in ipairs(p.fly)do pcall(part.Destroy,part)end end
	if self.fluff then self.fluff.Parent=nil end
	-- batch 2: a hat still flying goes straight back on; the droplet, the spray and the lens drops go
	if p.copies and not p.handed then M.restoreHats(p)end
	if p.drop then pcall(p.drop.Destroy,p.drop);p.drop=nil end
	if p.spray then for _,d in ipairs(p.spray)do pcall(d.part.Destroy,d.part)end;p.spray=nil end
	if p.lens then pcall(p.lens.Destroy,p.lens);p.lens=nil end
	if Moments.Hold[p.name]then self:release()end
	self.cancelled=false
end

-- The fluff (one part, reused): drifts down onto the nose over 1.2 s, shoots up 1.5 at the snap and fades away.
function Ctrl:nose(pet)
	for _,entry in ipairs(pet.pieces or {})do
		if entry.name=="Head"and entry.part then
			local cf,size=entry.part.CFrame,entry.part.Size
			return cf:PointToWorldSpace(Vector3.new(0,-size.Y*.08,size.Z*.52)),cf,size
		end
	end
	return pet.origin and pet.origin+Vector3.new(0,(pet.scale or 1)*.9,0)or nil,nil,nil
end
function Ctrl:fluffStep(p,t,pet)
	local fluff=self.fluff
	if not fluff then
		fluff=Instance.new("Part")
		fluff.Name="MomentFluff";fluff.Shape=Enum.PartType.Ball;fluff.Size=Vector3.one*M.FluffSize
		fluff.Anchored,fluff.CanCollide,fluff.CanQuery,fluff.CanTouch,fluff.CastShadow=true,false,false,false,false
		fluff.Material=Enum.Material.Fabric;fluff.Color=M.FluffColor
		self.fluff=fluff
	end
	local nose=self:nose(pet)
	if not nose then return end
	if fluff.Parent==nil then fluff.Parent=workspace end
	local at
	if t<1.2 then
		local k=smooth(t/1.2)
		at=nose+Vector3.new(math.sin(t*4)*.25*(1-k),1.6*(1-k)+M.FluffSize*.5,0)
		fluff.Transparency=1-smooth(t/.3)
	else
		local u=t-p.snapAt
		if u<0 then at=nose+Vector3.new(0,M.FluffSize*.5,0)
		else
			at=nose+Vector3.new(math.sin(u*3)*.3,1.5*smooth(u/.4)+u*.3,0)
			fluff.Transparency=smooth((u-.4)/.8)
		end
	end
	fluff.CFrame=CFrame.new(at)
end

-- The helmet: the hatched egg's top shell on the head (hats and charms hide under it), the blind steps, a tap knocks it
-- off (or it shakes it off at 17 s), the shell rocks twice and shrinks away.
M.HelmetShakeAt=17
function Ctrl:helmetStep(p,t,pet)
	if not p.shell and not p.shellTried then
		p.shellTried=true
		p.shell=self:makeShell(pet)
		if p.shell then
			p.suppressed={}
			for _,entry in ipairs(pet.pieces or {})do
				if entry.role=="charm"or entry.slot=="Hat"then p.suppressed[entry]=entry.suppressed;entry.suppressed=true end
			end
		end
	end
	if not p.offAt and t>=M.HelmetShakeAt then self:knock(p,true)end
	local pose=M.helmetPose(t,p.steps,p.offAt,p.yaw0,p.tier)
	if p.tier~="face"and not p.offAt then
		for i=1,3 do cueAt(self,p,t,"bump"..i,1+(i-1)*1.2+1.05,"bump")end
	end
	local _,head,size=self:nose(pet)
	local shell=p.shell
	if shell and head and size then
		if not p.offAt then
			local drop=if p.tier=="face"then 0 else 1.5*(1-smooth(t/.6))
			shell.CFrame=head*CFrame.new(0,size.Y*.28+drop,-size.Z*.02)
			if t>=.6 and not p.fired.on then p.fired.on=true;self:audio("tok2")end
		else
			local u=t-p.offAt
			local from=p.offFrom or head.Position
			p.offFrom=from
			local land=p.landAt or(pet.origin+Vector3.new(math.sin(p.yaw0+1.6),0,math.cos(p.yaw0+1.6))*1.1+Vector3.new(0,shell.Size.Y*.5,0))
			p.landAt=land
			local k=math.clamp(u/.7,0,1)
			local pos=from:Lerp(land,k)+Vector3.new(0,1.2*math.sin(k*math.pi),0)
			local spin=if p.tier=="face"then 0 else k*math.pi*2
			local rock=if u>.7 then math.rad(14)*math.sin((u-.7)/.35*math.pi*2)*math.exp(-(u-.7)*2)else 0
			local shrink=1-smooth((u-2.2)/.5)
			shell.Size=p.shellSize*math.max(shrink,.01)
			shell.CFrame=CFrame.new(pos)*CFrame.Angles(math.pi,spin,rock)
			if u>=.7 and not p.fired.wobble then p.fired.wobble=true;self:audio("wobble")end
			if u>=1 and not p.fired.coo then p.fired.coo=true;pet.pendingCoo="pet_coo_2"end
			if u>=2.75 then pcall(shell.Destroy,shell);p.shell=nil;self:stop("knock")end
		end
	elseif p.offAt and t-p.offAt>=1.2 then self:stop("knock")end
	return pose
end
function Ctrl:makeShell(pet)
	local copies=try(function()return require(script.Parent.EggPreview3D).cloneTemplates()end)
	local shell=copies and copies.TopShell
	if copies then for key,part in pairs(copies)do if key~="TopShell"then pcall(part.Destroy,part)end end end
	if not shell then return nil end
	local _,_,size=self:nose(pet)
	local width=(if size then size.X else .8*(pet.scale or 1))*M.HelmetWidth
	local Models=try(function()return require(ReplicatedStorage.Shared.EggModels)end)
	local base=Models and Models.Egg.TopShell.size or Vector3.new(.94,.62,.94)
	local k=width/base.X
	shell.Name="MomentHelmet"
	shell.Anchored,shell.CanCollide,shell.CanQuery,shell.CanTouch=true,false,false,false
	shell.Size=base*k
	local egg=self.helmetEgg
	local typ=Models and(Models.Types[egg or ""]or Models.Types.companion)
	if typ and shell:IsA("MeshPart")then pcall(function()shell.TextureID=typ.colorMap end)end
	shell.Parent=workspace
	local p=self.playing
	if p then p.shellSize=shell.Size end
	return shell
end
function Ctrl:knock(p,self_)
	if p.offAt then return end
	p.offAt=self.now()-p.start
	self:audio("knock");self:tick(true)
	if not self_ then self.tapAt=self.now()end
end

-- The butterfly (GardenLife's three-part look: a spindle body and two decal wings, LifeSim.butterflyParts): from the
-- patch to the nose in 1.5 s, two slow wing beats on the nose, away at 3.1 s. Dusk: a warm light on the face.
function Ctrl:butterflyStep(p,t,pet)
	if not p.fly then
		p.fly={}
		local ok=pcall(function()
			local Life=require(script.Parent.GardenLife)
			local LifeArt=require(ReplicatedStorage.Shared.LifeArt)
			local art=Life.ButterflyArt[self.random:NextInteger(1,#Life.ButterflyArt)]
			local function part(name,size,colour)
				local q=Instance.new("Part")
				q.Name=name;q.Size=size;q.Anchored,q.CanCollide,q.CanQuery,q.CanTouch,q.CastShadow=true,false,false,false,false
				q.Material=Enum.Material.SmoothPlastic;q.Color=colour or Life.ButterflyBody;q.Transparency=if colour==false then 1 else 0
				q.Parent=workspace
				table.insert(p.fly,q)
				return q
			end
			local body=part("MomentButterflyBody",Life.ButterflySize,Life.ButterflyBody)
			local mesh=Instance.new("SpecialMesh");mesh.MeshType=Enum.MeshType.Sphere;mesh.Parent=body
			local left=part("MomentButterflyWingL",Life.ButterflyWing,false)
			local right=part("MomentButterflyWingR",Life.ButterflyWing,false)
			for _,d in ipairs({{left,Enum.NormalId.Back,art[2]},{left,Enum.NormalId.Front,art[1]},{right,Enum.NormalId.Back,art[1]},{right,Enum.NormalId.Front,art[2]}})do
				local decal=Instance.new("Decal");decal.Face=d[2];decal.Texture=LifeArt.id(d[3]);decal.Parent=d[1]
			end
			local daylight=try(function()return require(script.Parent.PetFace).daylight()end)or 1
			if daylight<M.Dusk then
				local light=Instance.new("PointLight");light.Range=3;light.Brightness=.4;light.Color=Color3.fromHex("#FFD9A0");light.Parent=body
			end
		end)
		if not ok then for _,q in ipairs(p.fly)do pcall(q.Destroy,q)end;p.fly={}end
	end
	if #p.fly<3 then return end
	local nose=self:nose(pet)
	if not nose then return end
	local from=(p.patch or pet.origin+Vector3.new(4,0,4))+Vector3.new(0,1.5,0)
	local away=nose+Vector3.new(math.sin(p.yaw0)*6,4,math.cos(p.yaw0)*6)
	local at,phi
	local perch=nose+Vector3.new(0,.05,0)
	if t<1.5 then
		local k=smooth(t/1.5)
		at=from:Lerp(perch,k)+Vector3.new(0,math.sin(k*math.pi)*.8,0)
		phi=math.rad(70)*math.abs(math.sin(t*28))
	elseif t<3.1 then
		at=perch;phi=math.rad(80)*bump(((t-1.5)%.8),0,.8)
	else
		local k=smooth((t-3.1)/1.9)
		at=perch:Lerp(away,k)
		phi=math.rad(70)*math.abs(math.sin(t*28))
	end
	local heading=if t<1.5 then(perch-from)elseif t<3.1 then Vector3.new(math.sin(p.yaw0),0,math.cos(p.yaw0))else(away-perch)
	local flat=Vector3.new(heading.X,0,heading.Z)
	local root=if flat.Magnitude>.01 then CFrame.lookAt(at,at+flat)else CFrame.new(at)
	local okSim,Sim=pcall(require,script.Parent.LifeSim)
	if okSim and Sim.butterflyParts then
		local frames=Sim.butterflyParts(root,phi)
		for i=1,3 do p.fly[i].CFrame=frames[i]end
	else for i=1,3 do p.fly[i].CFrame=root end end
end

-- Hiccup bubbles: one soap bubble from the mouth each hiccup; it drifts up and pops when tapped (asmr_pop_c, a tick) or
-- after BubbleLife s. Never a particle: a tap target. Not at the face-only tier.
function Ctrl:bubble(pet)
	local nose=self:nose(pet)
	if not nose then return end
	local part=Instance.new("Part")
	part.Name="MomentBubble";part.Shape=Enum.PartType.Ball;part.Size=Vector3.one*M.BubbleSize
	part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch,part.CastShadow=true,false,false,false,false
	part.Material=Enum.Material.Glass;part.Transparency=.75;part.Color=Color3.fromHex("#E8F4FF");part.Reflectance=.15
	local gui=Instance.new("BillboardGui");gui.Size=UDim2.fromScale(M.BubbleSize*1.1,M.BubbleSize*1.1);gui.LightInfluence=0;gui.Parent=part
	local image=Instance.new("ImageLabel");image.Size=UDim2.fromScale(1,1);image.BackgroundTransparency=1;image.Image="rbxassetid://77828632873187";image.Parent=gui
	part.CFrame=CFrame.new(nose+Vector3.new(0,.1,0))
	part.Parent=workspace
	self.bubbles[part]={at=self.now(),from=nose,seed=self.random:NextNumber(0,6)}
end
function Ctrl:bubbleStep()
	local now=self.now()
	for part,b in pairs(self.bubbles)do
		local u=now-b.at
		if b.popAt then
			local k=(now-b.popAt)/.15
			if k>=1 then pcall(part.Destroy,part);self.bubbles[part]=nil
			else part.Size=Vector3.one*M.BubbleSize*(1+k*.6);part.Transparency=.75+.25*k end
		elseif u>=M.BubbleLife or part.Parent==nil then pcall(part.Destroy,part);self.bubbles[part]=nil
		else part.CFrame=CFrame.new(b.from+Vector3.new(math.sin(u*1.7+b.seed)*.35,.25+u*.4,math.cos(u*1.3+b.seed)*.2))end
	end
end
function Ctrl:pop(part)
	local b=self.bubbles[part]
	if not b or b.popAt then return end
	b.popAt=self.now()
	self:audio("pop");self:tick(false)
end

-- ── Taps (PetInspect's options.ownTap, via RoomView) and the pet's own click (RoomView.petClickGate) ──────────────
function Ctrl:ownTap(x,y)
	if self.destroyed then return false end
	local camera=workspace.CurrentCamera
	if not camera then return false end
	local p=self.playing
	if p and p.name=="helmet"and p.shell and not p.offAt then
		local at,visible=camera:WorldToViewportPoint(p.shell.Position)
		if visible and at.Z>0 then
			local px=p.shell.Size.X/at.Z*(camera.ViewportSize.Y/2)/math.tan(math.rad(camera.FieldOfView/2))
			if(Vector2.new(at.X,at.Y)-Vector2.new(x,y)).Magnitude<=math.max(56,px*1.6)then self:knock(p,false);return true end
		end
	end
	if next(self.bubbles)~=nil then
		local list,points={},{}
		for part,b in pairs(self.bubbles)do
			if not b.popAt then
				local at,visible=camera:WorldToViewportPoint(part.Position)
				table.insert(list,part);table.insert(points,if visible and at.Z>0 then Vector2.new(at.X,at.Y)else false)
			end
		end
		local hit=M.bubbleHit(points,x,y,44)
		if hit then self:pop(list[hit]);self.tapAt=self.now();return true end
	end
	return false
end
-- The pet's own click/tap is refused while the helmet is on (the tap knocks it off instead) and just after a moment
-- took a tap.
function Ctrl:capturesTap()
	local p=self.playing
	if p and p.name=="helmet"and p.shell and not p.offAt then return true end
	return self.now()-self.tapAt<M.TapGrace
end

-- ── The camera lean (PetCamera's deps.lean) ────────────────────────────────────────────────────────────────────────
-- "moment" while a moment or a growth moment plays, "sit" while my pet sits at my feet and I stand; nil past 8 studs a
-- second or after my own camera input (then true second: out fast). The copycat counts only once paid (its third jump):
-- a plain jump near the pet never leans the camera.
function Ctrl:lean()
	if self.destroyed or not self.on then return nil end
	local root=self:root()
	if root and root.AssemblyLinearVelocity.Magnitude>Moments.LeanSpeed then return nil end
	local r=self.room
	local p=self.playing
	local moment=(p~=nil and p.tier~="face"and(p.name~="copycat"or p.paid==true))or(r.grow~=nil and r.grow.playing==true)
	if not moment and self.cancelled then self.cancelled=false end
	if moment then
		if self.cancelled then return nil,true end
		return "moment"
	end
	local actor=r.ownActor
	if actor and actor.action=="comeSit"and root and root.AssemblyLinearVelocity.Magnitude<.6 then
		if self.now()-self.cancelAt<M.SitCancel then return nil,true end
		return "sit"
	end
	return nil
end
function Ctrl:cancelLean()
	self.cancelAt=self.now()
	if self.playing or(self.room.grow and self.room.grow.playing)then self.cancelled=true end
end
-- Drag, scroll, right stick, shift-lock turn: the player's own camera.
function Ctrl:cameraInput(input,processed)
	local kind=input.UserInputType
	if kind==Enum.UserInputType.MouseWheel then self:cancelLean();return end
	if kind==Enum.UserInputType.MouseMovement then
		if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)or UserInputService.MouseBehavior==Enum.MouseBehavior.LockCenter then
			if input.Delta.Magnitude>1 then self:cancelLean()end
		end
		return
	end
	if kind==Enum.UserInputType.Touch and not processed then self:cancelLean();return end
	if input.KeyCode==Enum.KeyCode.Thumbstick2 and input.Position.Magnitude>.3 then self:cancelLean()end
end

-- ── Batch 2 (FABLE-BRIEFS-2 2.1; switch Alive `moments2`) ───────────────────────────────────────────────────────────
-- My pet's Hat pieces that show now (a hat hidden under something, e.g. the shell helmet, does not count).
function M.hats(pet)
	local out={}
	for _,entry in ipairs(pet and pet.pieces or {})do
		if entry.slot=="Hat"and entry.part and entry.part.Parent and entry.suppressed~=true and entry.part.Transparency<.99 then
			table.insert(out,entry)
		end
	end
	return out
end
-- The worn hat back (its copies gone, its pieces shown as before).
function M.restoreHats(p)
	for _,c in ipairs(p.copies or {})do pcall(c.part.Destroy,c.part)end
	for _,c in ipairs(p.copies or {})do if c.entry.suppressed==true then c.entry.suppressed=c.was end end
	p.copies=nil
	if p.pet and not p.pet.destroyed then p.pet.poseDirty=true end
end
local function headFrame(self,pet)
	local _,head=self:nose(pet)
	return head
end
-- One chance a gust: true when the hat gust started.
function Ctrl:gustCheck(pet,now)
	if not pet.origin then return false end
	local Wind=require(ReplicatedStorage.Shared.Wind)
	local strength,n=Wind.gustNumber(pet.origin,workspace:GetServerTimeNow())
	if n==nil or strength<Moments.GustMin or n==self.gustN then return false end
	self.gustN=n
	if #M.hats(pet)==0 or not Moments.ready(self.clock,"hatgust",now)or self:gate()~=nil then return false end
	if not Moments.roll("hatgust",self.random:NextNumber())then return false end
	return self:start("hatgust")
end
function Ctrl:nearFountain()
	local pet=self.room.pet
	local place=try(function()return require(script.Parent.AeroFountain).live()end)
	return place~=nil and pet~=nil and Moments.nearRim(pet.origin,place.centre,place.rim)
end
-- The hat's flight: lift at 0, tumble Tumble studs downwind over .9 s (two bounces), wait, picked up at 2.6, back on
-- crooked at 3.2; at the end it is handed to the crooked hat's 20 s (crookedStep).
function Ctrl:hatStep(p,t,pet)
	local pose=M.hatGustPose(t,p.turn,p.scale,p.tier)
	if pose.step then pose.offset=p.dir*M.HatSteps*pose.step;pose.step=nil end
	cueAt(self,p,t,"lift",0,"hatLift")
	if p.tier=="face"then -- Reduced Motion or level 2: the face and the sound; the hat stays on
		if t>=3.2 and not p.fired.coo then p.fired.coo=true;pet.pendingCoo="pet_coo_2"end
		return pose
	end
	local head=headFrame(self,pet)
	if not head then return pose end
	if not p.copies then
		p.copies={}
		local sum=Vector3.zero
		for _,entry in ipairs(p.hats)do
			local ok,copy=pcall(function()return entry.part:Clone()end)
			if ok and copy then
				copy.Name="MomentHat";copy.Anchored,copy.CanCollide,copy.CanQuery,copy.CanTouch,copy.CastShadow=true,false,false,false,false
				copy.Parent=workspace
				local rel=head:ToObjectSpace(entry.part.CFrame)
				sum+=rel.Position
				table.insert(p.copies,{entry=entry,part=copy,rel=rel,was=entry.suppressed})
				entry.suppressed=true
			end
		end
		if #p.copies==0 then p.copies=nil;return pose end
		p.off=sum/#p.copies
		p.head0=head
		local from=head:PointToWorldSpace(p.off)
		p.from=from
		p.land=Vector3.new(from.X,pet.origin.Y+.12*p.scale,from.Z)+p.dir*Moments.Tumble
		pet.poseDirty=true
	end
	local function place(group)for _,c in ipairs(p.copies)do c.part.CFrame=group*c.rel end end
	local rot0=p.head0-p.head0.Position
	local axis=p.dir:Cross(Vector3.yAxis)
	if t<.9 then
		local k=t/.9
		local centre=M.hatArc(k,p.from,p.land)
		place(CFrame.new(centre)*CFrame.fromAxisAngle(axis,-math.pi*2*smooth(k))*rot0*CFrame.new(-p.off))
		for i,at in ipairs(M.HatBounces)do cueAt(self,p,t,"bounce"..i,at*.9,"hatBounce")end
	elseif t<2.6 then
		place(CFrame.new(p.land)*rot0*CFrame.new(-p.off))
	else
		local crooked=head*CFrame.Angles(0,0,Moments.Crooked)
		local u=smooth((t-2.6)/.6)
		local ground=CFrame.new(p.land)*rot0*CFrame.new(-p.off)
		local lift=Vector3.new(0,.35*math.sin(u*math.pi),0)
		place(if u>=1 then crooked else CFrame.new(lift)*ground:Lerp(crooked,u))
		if t>=3.2 and not p.fired.on then p.fired.on=true;self:audio("hatOn");pet.pendingCoo="pet_coo_2"end
		if t>=p.length-.05 and not p.handed then
			-- handed on: crooked for CrookedFor s, then a pat straightens it (the moment itself is over)
			p.handed=true
			self.crooked={pet=pet,copies=p.copies,until_=self.now()+Moments.CrookedFor}
			p.copies=nil
		end
	end
	return pose
end
-- The crooked hat after its moment: follows the head, tilted, until CrookedFor is up; then one pat (a .8 paw fold) and
-- it eases straight over .4 s and the worn hat shows again.
function Ctrl:crookedStep()
	local c=self.crooked
	if not c then return end
	local pet=c.pet
	if pet~=self.room.pet or pet==nil or pet.destroyed then self:straighten();return end
	local head=headFrame(self,pet)
	if not head then return end
	local now=self.now()
	local u=now-c.until_
	local tilt=Moments.Crooked
	if u>=0 then
		if not self.playing then pet.momentPose={paws=.8*bump(u,0,.8)};pet.poseDirty=true;c.posed=true end
		tilt*=1-smooth((u-.3)/.4)
		if u>=.8 then self:straighten();return end
	end
	for _,copy in ipairs(c.copies)do copy.part.CFrame=head*CFrame.Angles(0,0,tilt)*copy.rel end
end
function Ctrl:straighten()
	local c=self.crooked
	if not c then return end
	self.crooked=nil
	M.restoreHats(c)
	local pet=c.pet
	if c.posed and pet and not pet.destroyed and not self.playing then pet.momentPose=nil;pet.poseDirty=true end
end
-- The fountain splash's parts: the droplet from the jet to the nose (.6 s), the ten-drop spray on the shake, the lens.
function Ctrl:splashStep(p,t,pet)
	local pose=M.splashPose(t,p.turn,p.scale,p.tier)
	cueAt(self,p,t,"sniff",.1,"splashSniff")
	local nose=self:nose(pet)
	-- the droplet (the face tier too: "the droplet and the face")
	if t>=.6 and t<M.SplashNose and nose then
		if not p.drop then
			local d=Instance.new("Part")
			d.Name="MomentDroplet";d.Shape=Enum.PartType.Ball;d.Size=Vector3.one*M.DropSize
			d.Anchored,d.CanCollide,d.CanQuery,d.CanTouch,d.CastShadow=true,false,false,false,false
			d.Material=Enum.Material.Glass;d.Transparency=.3;d.Color=M.WaterColor
			d.Parent=workspace
			p.drop=d
		end
		local k=(t-.6)/.6
		p.drop.CFrame=CFrame.new(p.place.jet:Lerp(nose,k)+Vector3.new(0,1.2*math.sin(k*math.pi),0))
	elseif t>=M.SplashNose and p.drop then
		pcall(p.drop.Destroy,p.drop);p.drop=nil
	end
	cueAt(self,p,t,"nose",M.SplashNose,"splashNose")
	if t>=M.SplashShake and not p.fired.shake then
		p.fired.shake=true
		if p.tier~="face"then
			-- fountain_shake (new); until it loads, egg_wobble at .3, speed 1.6
			local audio=self.room.audio
			local ok,played=false,false
			if audio and audio.play then ok,played=pcall(audio.play,audio,"fountain_shake",1,.3)end
			if not(ok and played)then self:audio("splashShake")end
			self:tick(false)
			if Moments.particles(p.tier)and nose then self:spray(p,nose)end
			self:lensDrops(p)
		end
	end
	if p.spray then
		local age=t-M.SplashShake
		for _,d in ipairs(p.spray)do
			d.part.CFrame=CFrame.new(d.from+d.v*age+Vector3.new(0,-9*age*age,0))
			d.part.Transparency=.3+.7*math.clamp(age/M.SprayLife,0,1)
		end
		if age>=M.SprayLife then for _,d in ipairs(p.spray)do pcall(d.part.Destroy,d.part)end;p.spray=nil end
	end
	if p.lens then
		local age=t-M.SplashShake-.1
		for i,drop in ipairs(p.lens:GetChildren())do
			local spec=M.LensDrops[tonumber(drop.Name)or i]
			if spec and drop:IsA("Frame")then
				local k=math.clamp(age/.8,0,1)
				drop.Position=UDim2.new(1,spec.x,0,spec.y+40*k)
				drop.BackgroundTransparency=.55+.45*k
			end
		end
		if age>=.8 then pcall(p.lens.Destroy,p.lens);p.lens=nil end
	end
	return pose
end
function Ctrl:spray(p,nose)
	p.spray={}
	for i=1,M.SprayCount do
		local a=i/M.SprayCount*math.pi*2+self.random:NextNumber(-.3,.3)
		local part=Instance.new("Part")
		part.Name="MomentSpray";part.Shape=Enum.PartType.Ball;part.Size=Vector3.one*M.SpraySize
		part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch,part.CastShadow=true,false,false,false,false
		part.Material=Enum.Material.Glass;part.Transparency=.3;part.Color=M.WaterColor
		part.CFrame=CFrame.new(nose);part.Parent=workspace
		table.insert(p.spray,{part=part,from=nose,v=Vector3.new(math.cos(a)*2.2,2+self.random:NextNumber(0,1),math.sin(a)*2.2)})
	end
end
-- Two round drops on the lens, top right (28 and 18 px), sliding 40 px down as they fade over .8 s. Never under
-- Reduced Motion (the face tier never calls this).
function Ctrl:lensDrops(p)
	if self.d.gui==false then return end
	pcall(function()
		local playerGui=if self.d.gui then self.d.gui()else Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not playerGui then return end
		local screen=Instance.new("ScreenGui")
		screen.Name="MomentLens";screen.IgnoreGuiInset=true;screen.ResetOnSpawn=false;screen.DisplayOrder=4
		for i,spec in ipairs(M.LensDrops)do
			local f=Instance.new("Frame")
			f.Name=tostring(i);f.AnchorPoint=Vector2.new(.5,.5);f.Size=UDim2.fromOffset(spec.size,spec.size)
			f.Position=UDim2.new(1,spec.x,0,spec.y);f.BackgroundColor3=Color3.fromHex("#EAF6FB");f.BackgroundTransparency=.55
			f.Active=false;f.Selectable=false;f.Interactable=false
			local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(1,0);corner.Parent=f
			local stroke=Instance.new("UIStroke");stroke.Color=Color3.new(1,1,1);stroke.Transparency=.35;stroke.Thickness=1.5;stroke.Parent=f
			f.Parent=screen
		end
		screen.Parent=playerGui
		p.lens=screen
	end)
end
-- The deck peeker: the deck open in the garden. The first open of a session peeks at once; later opens peek on the
-- first chain 3+ or tier V. It stays until the deck closes; another screen's peek (the results) wins while it is up.
function Ctrl:deckOpen()
	local r=self.room
	return r.mode=="Board"and r.target=="Board"and not r.busy and not r.destroyed
end
function Ctrl:peekStep()
	local pk=self.peek
	local open=self:deckOpen()and self:isOn2()
	if not open then
		if pk and pk.open then
			pk.open,pk.want=false,false
			if pk.host then pcall(function()require(script.Parent.PetPeek).hide(pk.host)end);pk.host=nil end
		end
		return
	end
	if not pk then pk={session=false,open=false,want=false,at=-math.huge};self.peek=pk end
	if not pk.open then pk.open=true;pk.want=not pk.session;pk.reported=false end
	if self.peekForced then self.peekForced=nil;pk.want=true;pk.gasp=true end
	if not pk.want then return end
	local Deck=try(function()return require(script.Parent.DeckScreen)end)
	local deck=Deck and Deck.current
	if not deck then return end
	local host,rect,compact=deck:peekSlot()
	if not host then return end
	local Peek=require(script.Parent.PetPeek)
	if Peek.isShown()and not Peek.isShown(host)then return end -- the results (or another host) hold the one peek
	local key=if rect then string.format("%d,%d,%d,%d",rect.x,rect.y,rect.w,rect.h)else "none"
	if Peek.isShown(host)and pk.key==key then return end
	pk.key=key
	if Peek.show(host,{rect=rect,align="center",key="deckPeek",compact=compact})then
		pk.host=host
		if not pk.reported then
			pk.reported=true
			if not pk.session then pk.session=true;self:audio("peekCoo")end
			if self.remote then pcall(self.remote.FireServer,self.remote,{kind="shown",name="peeker"})end
		end
		if pk.gasp then pk.gasp=nil;Peek.gasp()end
	end
end
-- A merge of mine (AeroJuice): a gasp at chain 3, two claps and a hop at tier V or chain 5; 8 s between reactions.
function Ctrl:deckMerge(tier,chain,cleared)
	if self.destroyed or not self:deckOpen()or not self:isOn2()then return end
	tier,chain=tonumber(tier)or 0,tonumber(chain)or 1
	local kind=if tier>=5 or chain>=5 or cleared==true then "clap"elseif chain>=3 then "gasp"else nil
	if not kind then return end
	local pk=self.peek
	local now=self.now()
	if not pk or now-pk.at<Moments.Cooldown.peeker then return end
	pk.at=now
	if not pk.want then pk.want=true;self:peekStep()end
	local Peek=require(script.Parent.PetPeek)
	if not(pk.host and Peek.isShown(pk.host))then return end
	if kind=="clap"then if Peek.clap()then self:audio("clap")end else Peek.gasp()end
end
-- RoomView.cheerPet: a lost round droops the peek, then it perks back up.
function Ctrl:deckBeat(kind)
	if kind~="loss"or self.destroyed or not self:isOn2()then return end
	local pk=self.peek
	local Peek=require(script.Parent.PetPeek)
	if pk and pk.host and Peek.isShown(pk.host)then Peek.droop()end
end

-- ── Zoomies on my screen: the server's run, my puffs, cues and tick ────────────────────────────────────────────────
-- The run's legs (actor.path): a puff pair every half lap (4 legs), a whoosh a lap, the skid's whoosh and cloud on its
-- last moving leg, the flop's boop and tick, the pop-up's squeak.
function Ctrl:zoomiesWatch()
	local actor=self.room.ownActor
	if not actor or actor.action~="zoomies"or type(actor.path)~="table"or type(actor.startTime)~="number"then return end
	if actor.actionId==self.zoomId then return end
	self.zoomId=actor.actionId
	if self.playing then self:stop("zoomies")end
	self:straighten() -- batch 2
	local tier=self:tierNow()
	local marks,clock={},actor.startTime
	local moving=0
	for i,leg in ipairs(actor.path)do
		clock+=tonumber(leg.duration)or 0
		local still=type(leg.from)=="table"and type(leg.to)=="table"and leg.from[1]==leg.to[1]and leg.from[3]==leg.to[3]
		if not still then
			moving+=1
			if moving%4==0 then table.insert(marks,{at=clock,kind="puff",n=2})end
			if moving%8==0 then table.insert(marks,{at=clock,kind="lap"})end
			local nextLeg=actor.path[i+1]
			if nextLeg and type(nextLeg.from)=="table"and nextLeg.from[1]==nextLeg.to[1]and nextLeg.from[3]==nextLeg.to[3]then
				table.insert(marks,{at=clock-(tonumber(leg.duration)or 0),kind="skid"})
				table.insert(marks,{at=clock,kind="cloud"})
				table.insert(marks,{at=clock,kind="flop"})
			end
		end
	end
	table.insert(marks,{at=(actor.endTime or clock)-Moments.Zoom.pop,kind="up"})
	Moments.mark(self.clock,"zoomies",self.now())
	self.zoom={actor=actor.actionId,marks=marks,tier=tier}
	self.playing={name="zoomies",start=self.now(),tier=tier,pet=self.room.pet,fired={},length=(actor.endTime or clock)-workspace:GetServerTimeNow()+.2,zoom=true}
	self:run()
end
-- (called from step for the zoomies' own entry: the marks against the shared clock)
local baseStep=Ctrl.step
function Ctrl:step(dt)
	local p=self.playing
	if p and p.zoom then
		self:bubbleStep(dt)
		local z=self.zoom
		local actor=self.room.ownActor
		if not actor or actor.actionId~=z.actor or p.pet~=self.room.pet then self:stop("zoomies over");return end
		local serverNow=workspace:GetServerTimeNow()
		local pet=self.room.pet
		for _,m in ipairs(z.marks)do
			if not m.done and serverNow>=m.at then
				m.done=true
				if m.kind=="lap"then self:audio("lap")
				elseif m.kind=="skid"then self:audio("skid")
				elseif m.kind=="flop"then self:audio("flop");self:tick(false)
				elseif m.kind=="up"then self:audio("up")
				elseif(m.kind=="puff"or m.kind=="cloud")and Moments.particles(z.tier)and pet and pet.origin then
					local at=pet.origin
					pcall(function()require(script.Parent.PetPoof).burst(at,if m.kind=="cloud"then 4 else 2,false)end)
				end
			end
		end
		if self.now()-p.start>=p.length then self:stop("done")end
		return
	end
	return baseStep(self,dt)
end

function Ctrl:destroy()
	if self.destroyed then return end
	self:stop("destroy")
	self:straighten() -- batch 2
	pcall(function()if self.peek and self.peek.host then require(script.Parent.PetPeek).hide(self.peek.host)end end)
	if M.current==self then M.current=nil end
	self.destroyed=true
	self:unweight()
	self:unlisten()
	if self.beat then self.beat:Disconnect();self.beat=nil end
	for part in pairs(self.bubbles)do pcall(part.Destroy,part)end
	self.bubbles={}
	if self.fluff then pcall(self.fluff.Destroy,self.fluff);self.fluff=nil end
end
return M
