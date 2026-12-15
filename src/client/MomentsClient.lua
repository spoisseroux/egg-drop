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
})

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

-- ── The controller (RoomView owns it) ────────────────────────────────────────────────────────────────────────────────
local Ctrl={};Ctrl.__index=Ctrl
M.Ctrl=Ctrl
-- room: the RoomView. deps (optional, specs): on(), now(), random, gui(), level(), reduced().
function M.new(room,deps)
	deps=deps or {}
	local self=setmetatable({room=room,d=deps,clock=Moments.clock(),random=deps.random or Random.new(),jumps={},reveals=0,
		checkAt=-math.huge,onAt=-math.huge,on=false,idle=0,idleSlots=0,bubbles={},tapAt=-math.huge,cancelAt=-math.huge},Ctrl)
	self.now=deps.now or os.clock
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
					self.forced={name=packet.name,at=self.now()}
				end
			end)
		end
	end)
	watch(UserInputService.InputChanged,function(input,processed)self:cameraInput(input,processed)end)
	watch(UserInputService.TouchPinch,function()self:cancelLean()end)
end
function Ctrl:unlisten()
	if not self.listening then return end
	for _,c in ipairs(self.listening)do c:Disconnect()end
	self.listening=nil
	if self.jumpConn then self.jumpConn:Disconnect();self.jumpConn=nil end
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
	local now=self.now()
	local p={name=name,start=now,tier=tier,pet=pet,forced=forced==true,fired={},jumps={},yaw0=pet.yaw or 0,
		length=Moments.Length[name]or 4,scale=pet.scale or 1}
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
		if not self.playing and next(self.bubbles)==nil and self.beat then self.beat:Disconnect();self.beat=nil end
	end)
end
-- Once each cue key a moment (key: an id; when: s).
local function cueAt(self,p,t,key,when,cue,speed)
	if t>=when and not p.fired[key]then p.fired[key]=true;self:audio(cue,speed);return true end
	return false
end
function Ctrl:step(dt)
	self:bubbleStep(dt)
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

-- ── Zoomies on my screen: the server's run, my puffs, cues and tick ────────────────────────────────────────────────
-- The run's legs (actor.path): a puff pair every half lap (4 legs), a whoosh a lap, the skid's whoosh and cloud on its
-- last moving leg, the flop's boop and tick, the pop-up's squeak.
function Ctrl:zoomiesWatch()
	local actor=self.room.ownActor
	if not actor or actor.action~="zoomies"or type(actor.path)~="table"or type(actor.startTime)~="number"then return end
	if actor.actionId==self.zoomId then return end
	self.zoomId=actor.actionId
	if self.playing then self:stop("zoomies")end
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
	self.destroyed=true
	self:unweight()
	self:unlisten()
	if self.beat then self.beat:Disconnect();self.beat=nil end
	for part in pairs(self.bubbles)do pcall(part.Destroy,part)end
	self.bubbles={}
	if self.fluff then pcall(self.fluff.Destroy,self.fluff);self.fluff=nil end
end
return M
