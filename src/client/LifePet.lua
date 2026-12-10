-- My own pet and the garden's life (beta 14 QA D2 / B5 and W3 row 1; WORLD-AND-NEST-LOOK section 7;
-- GARDEN-LIFE-BUILD-PLAN section 2c, architect r1): the Dewdrop snack and the big-breath look-up. The owner's own pet on
-- the owner's client only, looks only: no remote, no reward, nothing saved. Other players see the pet where the server
-- has it (as with the bat).
--
-- The garden pet's place is the server's (GardenState plans every path; PetFollow.activity draws its sample every
-- frame), so the snack is a presentation layer on top of that sample, the DashClient:drive / ParkClient:drive way:
--   notice  a Dewdrop comes to rest within 8 studs of my drawn pet (GardenLife's Loose asks on landing and every 2 s),
--           the pet is free and the last snack was 90 s or more ago: take it.
--   drive   (RoomView, right after PetFollow.activity) turn .3 s, a .4 s ears-up pause, trot to .9 studs of the fruit,
--           three .35 s nibbles, a .35 hop with the content face for 1.5 s and one heart rising 1 stud over .8 s, then
--           trot back to the live server sample and hand the pet back. Any rule broken (not free, a menu, a hatch, the
--           drawn pet more than 8 studs from its server position, ...) aborts: a .35 s ease back to the sample.
--   pose    (RoomView, right after the pet's update) the nibble's head dip, the SnackEating way (re-pose at zero dt, then
--           turn the head pieces).
-- The breath look-up: as the big breath (Alive `scene`) reaches a free pet, its head lifts for 1.2 s (careHeadPitch,
-- which PetCarePose resets every frame in the garden).
-- Switch: the Alive `snack` feature (its own: Spencer can turn the snack off alone; the beta place and Studio only). With
-- it off, or its ceiling false (live), drive and pose write nothing at all. Reduced Motion: no snack (fruit never falls).
-- deps: alive {ceiling, on}, now(), reduced(), busy() -> true while a menu, focus, a Stat snack, a hatch or a race owns
--   the pet, owner() -> my root position?, ownerStill() -> boolean, scene() -> boolean, breath(position, now) ->
--   strength, number, world (the heart's parent), audio(cue)?, life() -> GardenLife still on (nil: assumed on),
--   userId() -> my UserId, rivals() -> {{ownerId, position}} (the other garden pets at their server positions).
-- GARDEN-PLAY-BRIEF-2 section 5 (the Alive `fruit` switch, deps.fruit() -> boolean): the eat is five bites over 3.2 s
--   (GardenFruit.Bites: the fruit shrinks and turns each bite, crumbs, the stem drops), a nom a bite, a gulp at the last
--   and a happy squeak, the cheeks puff on each bite; when it is eaten the server is told (deps.claim(loose)), which may
--   pay Heart XP. No counter: the pet eats happily either way. Section 4 (deps.blocked(from, to) -> true): a trot that
--   would pass through a solid prop is refused.
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Fruit=require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GardenFruit"))

local Pet={};Pet.__index=Pet
-- Beta 42 E18: `shakeCooldown`, the wait after any snack before a fruit my shake dropped (a gust's waits `cooldown`).
Pet.Snack=table.freeze({notice=8,cooldown=90,shakeCooldown=5,turn=.3,pause=.4,trot=3.5,arrive=.9,nibble=.35,nibbles=3,hop=.35,hopTime=.3,
	content=1.5,heart=.8,heartRise=1,heartSize=.6,back=.35,drift=8,leash=16,release=.3,pausePitch=-.15,nod=9,
	heartColour=Color3.fromHex("#F4A9C4"),heartImage="rbxassetid://129048015089227",lift=.5,sole=.025,reach=2})
Pet.Look=table.freeze({pitch=-.25,rise=.2,hold=.7,fall=.3,over=.5})
local S=Pet.Snack

local function smooth(x)x=math.clamp(x,0,1);return x*x*(3-2*x)end
local function flat(a,b)return math.sqrt((a.X-b.X)^2+(a.Z-b.Z)^2)end
local function finite(n)return type(n)=="number"and n==n and math.abs(n)<math.huge end

-- Is the server's pet free for a snack? Its own business only: in the garden, no care, greeting, race or park, and
-- resting or pausing (a follow only while the owner stands still).
-- Second answer: why not (the SnackWhy diagnostic). STUDIO-CHECK-R5 R6: the snapshot's actor carries `parkId` and
-- `peerId` (GardenState:snapshot), never `park` or `pairId`; both spellings are read.
-- Beta 42 E18 (Spencer's note 18: "why won't my pet eat the fruit shaken off the tree?"): `shaken` true for a fruit my
-- own shake dropped: a pet following me may take it while I move (I shook it down for the pet).
function Pet.free(actor,ownerStill,shaken)
	if type(actor)~="table"then return false,"no garden actor (park, race, focus or a hop drew the pet)"end
	if actor.mode~="Room"then return false,"mode "..tostring(actor.mode)end
	if actor.care then return false,"care"end
	if actor.dash then return false,"race"end
	if actor.parkId or actor.park then return false,"park"end
	if actor.peerId or actor.pairId or actor.action=="greet"then return false,"greeting"end
	if actor.action=="focus"then return false,"focus"end
	-- Garden slice G1 (`come`): coming to the owner or sitting at their feet; a snack trot would drag it away
	if actor.action=="comeRun"or actor.action=="comeWalk"or actor.action=="comeSit"then return false,"come"end
	if actor.behavior=="rest"or actor.action=="wanderPause"or actor.action=="settle"then return true end
	if actor.behavior=="follow"then
		if ownerStill==true or shaken==true then return true end
		return false,"following a moving owner"
	end
	return false,"busy with "..tostring(actor.behavior).."/"..tostring(actor.action)
end

function Pet.new(deps)
	deps=deps or {}
	local alive=deps.alive or require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Alive"))
	local self=setmetatable({d=deps,alive=alive,active=nil,look=nil,cooldownUntil=-math.huge,lastActor=nil,lastBreath=nil},Pet)
	self.now=deps.now or function()return workspace:GetServerTimeNow()end
	-- Beta 46 note 11: the bites' random pitches (deps.random: a spec's seeded Random).
	self.random=deps.random or Random.new()
	self.crunchAt=self.random:NextInteger(0,4)
	-- Beta 46 note 12: the server's "fed" answer shows over my pet (FruitPopup). deps.listen == false: a spec calls
	-- Pet:fed itself.
	if deps.listen~=false then task.defer(function()pcall(self.listen,self)end)end
	return self
end
function Pet:roll()return self.random:NextNumber()end
-- A dep call that never throws (the same as `call` below, which these come before).
local function invoke(fn,...)
	if type(fn)~="function"then return nil end
	local ok,value=pcall(fn,...)
	return if ok then value else nil
end

-- Beta 46 note 12 (Spencer: "should like a little stat boost etc?"): FruitHost tells my client {kind = "fed", xp, stat?,
-- statXp?} once a fruit my pet ate is saved. The next frame that draws my pet shows FruitPopup's lines over it, a soft
-- sparkle for a stat boost, and a happy wiggle (pose). Nothing when it paid nothing; the `fruit` switch off sends none.
function Pet:listen()
	local remotes=ReplicatedStorage:WaitForChild("Remotes",30)
	local remote=remotes and remotes:WaitForChild("GardenFruit",30)
	if self.destroyed or not remote or not remote:IsA("RemoteEvent")then return end
	self.fedConnection=remote.OnClientEvent:Connect(function(packet)
		local ok,problem=pcall(self.fed,self,packet)
		if not ok then warn("[LifePet] fed: "..tostring(problem))end
	end)
end
function Pet:fed(packet)
	local Popup=require(script.Parent.FruitPopup)
	local lines=Popup.lines(packet)
	if #lines==0 then return false end
	self.reward={lines=lines,boost=#lines>1 or(lines[1]and lines[1].stat~="heart")}
	return true
end
-- Draws a waiting reward over the pet (from drive, every frame), and steps the one showing.
Pet.RewardWait=5 -- s a fruit reward may wait for its popup
function Pet:stepReward(visual,now)
	local reward=self.reward
	-- Code review (beta 47, 1): a reward still waiting after a few seconds (the pet stopped being driven) is dropped,
	-- never shown much later.
	if reward and not reward.popup then
		reward.since=reward.since or now
		if type(now)=="number"and now-reward.since>Pet.RewardWait then self.reward=nil;return end
	end
	if reward and not reward.popup and visual and not visual.destroyed and typeof(visual.origin)=="Vector3"then
		local a=self.active
		if a and a.phase=="eat"then return end -- after the last bite
		local reduced=invoke(self.d.reduced)==true
		local Popup=require(script.Parent.FruitPopup)
		reward.popup=Popup.new(self.d.world or workspace,visual.origin,reward.lines,now,reduced,visual.worldScale)
		reward.start,reward.reduced=now,reduced
		if reward.boost then
			local Sounds=Fruit.Sounds
			invoke(self.d.audio,Sounds.sparkle,visual.origin,Sounds.sparkleVolume,1)
		end
		if not reward.popup then self.reward=nil;return end
	end
	if reward and reward.popup and not reward.popup:step(now)then self.reward=nil end
end

-- The `snack` switch: false with its ceiling off (live) or the switch off.
function Pet:on()
	local ok,on=pcall(function()return self.alive.ceiling("snack")and self.alive.on("snack")end)
	return ok and on==true
end
local function call(fn,...)
	if type(fn)~="function"then return nil end
	local ok,value=pcall(fn,...)
	return if ok then value else nil
end
-- Busy: the busy dep's reason (a string, or true) or Reduced Motion; false when free.
function Pet:isBusy()
	local busy=call(self.d.busy)
	if busy==true or(type(busy)=="string"and busy~="")then return if type(busy)=="string"then busy else "busy"end
	if call(self.d.reduced)==true then return "reduced motion"end
	return false
end
-- The SnackWhy diagnostic (STUDIO-CHECK-R5 R6): the last refusal or step, as an attribute on my pet's model, written
-- only on change. LifePet exists only where the `snack` ceiling passes (the beta place and Studio).
function Pet:why(reason)
	if reason==self.lastWhy then return end
	self.lastWhy=reason
	local model=self.visual and self.visual.model
	if model then pcall(function()model:SetAttribute("SnackWhy",reason)end)end
end

-- GardenLife's Loose asks about a resting drawn fruit: true takes it (my pet goes for it).
function Pet:notice(loose,now)
	if self.active then return false end
	if not self:on()then return false end
	local busy=self:isBusy()
	if busy then self:why("refused: "..busy);return false end
	local shaken=type(loose)=="table"and loose.shake==true
	local ready=if shaken then(self.lastSnackAt or -math.huge)+S.shakeCooldown else self.cooldownUntil
	if now<ready then self:why(string.format("refused: cooldown %.0f s",ready-now));return false end
	local visual,actor=self.visual,self.lastActor
	if not visual or visual.destroyed or typeof(visual.origin)~="Vector3"or typeof(loose.rest)~="Vector3"then
		self:why("refused: no pet drawn");return false
	end
	local free,whyNot=Pet.free(actor,call(self.d.ownerStill)==true,shaken)
	if not free then self:why("refused: "..whyNot);return false end
	local d=flat(visual.origin,loose.rest)
	if d>S.notice then self:why(string.format("refused: fruit %.1f studs off (notice %d)",d,S.notice));return false end
	-- Pets go up (WORLD-FINISH-LOOK slice A, architect B5): never a fruit on another floor (a pet at the path's turn or on
	-- the terrace over a fruit on the lawn below). A trot is a straight line. Only while the server says pets go up
	-- (the TierPets_on attribute: never written on live, so live is today's rule).
	if workspace:GetAttribute("TierPets_on")==true then
		local rise=math.abs((loose.rest.Y-S.lift+S.sole)-visual.origin.Y)
		if rise>S.reach then self:why(string.format("refused: fruit %.1f studs up or down",rise));return false end
	end
	local owner=call(self.d.owner)
	if typeof(owner)=="Vector3"and flat(owner,loose.rest)>S.leash then self:why("refused: past the owner's leash");return false end
	-- Spencer (beta 15): never two pets on one fruit. On this client: one claim a fruit at a time.
	local claim=Pet.Claims[loose.id]
	if claim~=nil and claim~=self then self:why("refused: fruit claimed by another snack");return false end
	-- Across clients (each owner draws their own pet's snack): only the pet nearest the fruit among every pet this client
	-- knows (their server positions, the same on every client), the lowest owner UserId on a tie, may go for it.
	if not self:nearest(loose.rest,self.sample or visual.origin)then self:why("refused: fruit claimed by a nearer pet");return false end
	self:why(string.format("snack: going (%.1f studs)",d))
	Pet.Claims[loose.id]=self
	local fruit=loose.rest
	local to=Vector3.new(fruit.X-visual.origin.X,0,fruit.Z-visual.origin.Z)
	local stop=if to.Magnitude>S.arrive then fruit-to.Unit*S.arrive else visual.origin
	-- GARDEN-PLAY-BRIEF-2 section 4: a straight trot never goes through a solid prop.
	if call(self.d.blocked,visual.origin,stop)==true then
		self:why("refused: a prop in the way")
		Pet.Claims[loose.id]=nil
		return false
	end
	self.active={loose=loose,fruit=fruit,stop=Vector3.new(stop.X,fruit.Y-S.lift+S.sole,stop.Z),phase="turn",at=now,
		pos=visual.origin,yaw=visual.yaw or 0,fromYaw=visual.yaw or 0,wantYaw=math.atan2(to.X,to.Z)}
	self.cooldownUntil=now+S.cooldown
	self.lastSnackAt=now
	return true
end

-- Fruit claims on this client (plan id -> the LifePet going for it), released on done, abort and teardown.
Pet.Claims=setmetatable({},{__mode="v"})
Pet.Tie=1e-3
-- Is my pet the nearest to `fruit` among all the pets this client knows? rivals() -> {{ownerId, position}} (other
-- owners' pets at their server positions; mine may be listed too, it is replaced by `mine`). Ties: the lowest UserId.
function Pet:nearest(fruit,mine)
	local me=call(self.d.userId)
	if type(me)~="number"or typeof(mine)~="Vector3"then return true end
	local best,bestId=flat(mine,fruit),me
	local rivals=call(self.d.rivals)
	for _,pet in ipairs(type(rivals)=="table"and rivals or {})do
		local id,at=pet.ownerId,pet.position
		if type(id)=="number"and id~=me and typeof(at)=="Vector3"then
			local d=flat(at,fruit)
			if d<best-Pet.Tie or(math.abs(d-best)<=Pet.Tie and id<bestId)then best,bestId=d,id end
		end
	end
	return bestId==me
end
local function unclaim(self,a)
	if a and a.loose and Pet.Claims[a.loose.id]==self then Pet.Claims[a.loose.id]=nil end
end

-- Hands the pet back: an ease from where it is drawn to the live sample over `back` seconds.
function Pet:abort(now)
	local a=self.active
	if not a then return end
	if a.loose and not a.loose.eaten then a.loose.taken=nil end
	unclaim(self,a)
	if a.phase~="back"or not a.quick then a.phase,a.at,a.quick,a.from=("back"),now or self.now(),true,a.pos end
end
function Pet:release(visual)
	local a=self.active
	self.active=nil
	if a and a.loose and not a.loose.eaten then a.loose.taken=nil end
	unclaim(self,a)
	if visual and not visual.destroyed then visual.poseDirty=true end
	self:dropHeart()
end

-- One frame after PetFollow.activity. actor nil: the activity did not draw the pet this frame (a race, the park,
-- focus): anything running is dropped at once.
function Pet:drive(visual,actor,now,dt)
	self.visual,self.lastActor=visual,actor
	if self.reward then self:stepReward(visual,now)end
	local a=self.active
	if not self:on()then
		if a then self:release(visual)end
		self.look=nil
		return false
	end
	dt=if finite(dt)then math.clamp(dt,0,.1)else 0
	if not visual or visual.destroyed or typeof(visual.origin)~="Vector3"then if a then self:release(nil)end return false end
	if not actor then if a then self:release(visual)end self.look=nil return false end
	-- Code review r1: GardenLife gone (budget level 2, `life` off): its fruit is gone, so is the snack.
	if a and self.d.life and call(self.d.life)~=true then self:release(visual);return false end
	local sample=visual.origin
	self.sample=sample
	if not a then return self:lookUp(visual,actor,now)end
	local free,whyNot=Pet.free(actor,call(self.d.ownerStill)==true,a.loose~=nil and a.loose.shake==true)
	local busy=self:isBusy()
	if not a.quick then
		-- A park pose owns the pet this frame (ParkClient:drive) as much as a race does.
		local reason=if not free then whyNot elseif busy then busy elseif visual.parkPosedOrigin~=nil then "park pose"
			elseif flat(a.pos,sample)>S.drift then "8+ studs from the server's pet" elseif a.loose.quick and not a.loose.eaten then "the fruit faded"
			else nil
		if reason then self:why("aborted: "..reason);self:abort(now)end
	end
	local t=now-a.at
	local pos,moving=a.pos,0
	if a.phase=="turn"then
		a.yaw=a.fromYaw+math.atan2(math.sin(a.wantYaw-a.fromYaw),math.cos(a.wantYaw-a.fromYaw))*smooth(t/S.turn)
		if t>=S.turn then a.phase,a.at="pause",now end
	elseif a.phase=="pause"then
		visual.careHeadPitch=S.pausePitch
		visual.expression="curious"
		if t>=S.pause then a.phase,a.at="trot",now end
	elseif a.phase=="trot"then
		local to=Vector3.new(a.stop.X-pos.X,0,a.stop.Z-pos.Z)
		local step=S.trot*dt
		if to.Magnitude<=step then
			pos=Vector3.new(a.stop.X,a.stop.Y,a.stop.Z)
			a.phase,a.at="eat",now
			a.loose.eaten=now
			-- The `fruit` switch: five bites (LifeSim reads loose.five), their sounds below.
			a.five=call(self.d.fruit)==true
			if a.five then a.loose.five=true else call(self.d.audio,"dewdrop_nibble")end
		else
			local u=step/to.Magnitude
			pos=Vector3.new(pos.X+to.X*u,pos.Y+(a.stop.Y-pos.Y)*u,pos.Z+to.Z*u)
			a.yaw=math.atan2(to.X,to.Z)
			moving=S.trot
		end
	elseif a.phase=="eat"and a.five then
		local B,Sounds=Fruit.Bites,Fruit.Sounds
		local _,bite=Fruit.bite(t)
		if bite~=a.bite then
			a.bite=bite
			if bite>=1 then
				-- Beta 46 note 11: a smaller, softer nom over a crisp crumb tick, each at its own random pitch.
				call(self.d.audio,Sounds.bites[(bite-1)%#Sounds.bites+1],pos,Sounds.biteVolume,Fruit.pitchIn(Sounds.bitePitch,self:roll()))
				local crunch=Sounds.crunch
				if crunch and #crunch>0 then
					call(self.d.audio,crunch[(bite+self.crunchAt)%#crunch+1],pos,Sounds.crunchVolume,Fruit.pitchIn(Sounds.crunchPitch,self:roll()))
				end
				a.puffAt=now
			end
			if bite>=B.count then call(self.d.audio,Sounds.gulp,pos,Sounds.gulpVolume,Sounds.gulpPitch or 1)end
		end
		if t>=B.time then
			a.phase,a.at="glad",now
			self:why("snack: ate it")
			visual.contentUntil=(visual.time or 0)+S.content
			self:heart(visual,now)
			call(self.d.audio,Sounds.happy,pos,Sounds.happyVolume,Fruit.pitchIn(Sounds.happyPitch,self:roll()))
			a.cooAt=if Sounds.coo then now+(Sounds.cooAfter or 0)else nil
			-- The server decides whether it pays (one a minute, twelve a day): nothing waits for its answer.
			call(self.d.claim,a.loose)
		end
	elseif a.phase=="eat"then
		local bite=math.floor(t/S.nibble)
		if bite~=a.bite then
			a.bite=bite
			if bite>=1 and bite<S.nibbles then call(self.d.audio,"dewdrop_nibble")end
		end
		if t>=S.nibble*S.nibbles then
			a.phase,a.at="glad",now
			self:why("snack: ate it")
			visual.contentUntil=(visual.time or 0)+S.content
			self:heart(visual,now)
		end
	elseif a.phase=="glad"then
		local u=math.clamp(t/S.hopTime,0,1)
		pos=Vector3.new(a.stop.X,a.stop.Y,a.stop.Z)
		if a.cooAt and now>=a.cooAt then
			a.cooAt=nil
			local Sounds=Fruit.Sounds
			call(self.d.audio,Sounds.coo,pos,Sounds.cooVolume,Fruit.pitchIn(Sounds.cooPitch,self:roll()))
		end
		if u<1 then
			local lift=S.hop*4*u*(1-u)
			visual.origin=pos+Vector3.new(0,lift,0)
			a.pos=pos
			self:stepHeart(now)
			visual.yaw,visual.poseDirty=a.yaw,true
			return true
		end
		if t>=S.content then a.phase,a.at="back",now end
	end
	if a.phase=="back"and a.quick then
		-- An abort: eased from where it was to the live sample over `back` seconds.
		local u=(now-a.at)/S.back
		if u>=1 then
			self:release(visual)
			return false
		end
		local from=a.from or pos
		pos=from:Lerp(sample,smooth(u))
		local to=Vector3.new(sample.X-from.X,0,sample.Z-from.Z)
		if to.Magnitude>1e-3 then a.yaw=math.atan2(to.X,to.Z)end
		moving=math.min(to.Magnitude/S.back,S.trot*2)
	elseif a.phase=="back"then
		local to=Vector3.new(sample.X-pos.X,0,sample.Z-pos.Z)
		local step=S.trot*dt
		if to.Magnitude<=math.max(step,S.release)then
			self:stepHeart(now)
			self:release(visual)
			return false
		end
		local u=step/to.Magnitude
		pos=Vector3.new(pos.X+to.X*u,pos.Y+(sample.Y-pos.Y)*u,pos.Z+to.Z*u)
		a.yaw=math.atan2(to.X,to.Z)
		moving=S.trot
	end
	a.pos=pos
	visual.origin=pos
	visual.yaw=a.yaw
	if moving>0 then
		local Follow=require(script.Parent.PetFollow)
		visual.gaitWeight=Follow.weight(moving)
		visual.travelSpeed=moving
		local stride=Follow.stride(moving,visual.worldScale)
		visual.gaitPhase=((visual.gaitPhase or 0)+math.min(moving*dt/stride,dt*Follow.CadenceCap)*math.pi*2)%(math.pi*2)
	elseif a.phase~="back"then
		visual.gaitWeight,visual.travelSpeed=0,0
	end
	visual.poseDirty=true
	self:stepHeart(now)
	return true
end

-- The breath look-up (scene on): once a breath, a free pet's head lifts for 1.2 s.
function Pet:lookUp(visual,actor,now)
	local L=Pet.Look
	local look=self.look
	if not look and call(self.d.scene)==true and Pet.free(actor,call(self.d.ownerStill)==true)and not self:isBusy()then
		local okBreath,v,b=pcall(self.d.breath or function()return 0 end,visual.origin,now)
		if okBreath and b~=nil and type(v)=="number"and v>L.over and b~=self.lastBreath then
			self.lastBreath=b
			look={start=now}
			self.look=look
		end
	end
	if not look then return false end
	local t=now-look.start
	local total=L.rise+L.hold+L.fall
	if t>=total or self:isBusy()then self.look=nil;visual.poseDirty=true;return false end
	local k=if t<L.rise then smooth(t/L.rise)elseif t<L.rise+L.hold then 1 else 1-smooth((t-L.rise-L.hold)/L.fall)
	visual.careHeadPitch=L.pitch*k
	visual.poseDirty=true
	return true
end

-- After the pet's update: the nibble's head dip, on top of this frame's pose (SnackEating's way).
local function headish(entry)
	local name,channel=entry.name or "",entry.channel
	return channel=="Head"or channel=="Face"or channel=="Charm"or name:find("Eye")or name:find("Glint")or name:find("Mouth")
		or name:find("Teeth")or name:find("Cheek")or name:find("Ear")
end
-- Beta 46 note 12: the reward's happy wiggle, a few quick rolls of the whole pet about its facing (FruitPopup.wiggle),
-- on top of this frame's pose the same way as the nod (the visual's memory cleared so its next update writes it back).
function Pet:wiggle(visual)
	local reward=self.reward
	if not reward or not reward.popup or reward.reduced or not visual or visual.destroyed or typeof(visual.origin)~="Vector3"then return false end
	local Popup=require(script.Parent.FruitPopup)
	local angle=Popup.wiggle(self.now()-reward.start,false)
	if angle==0 or type(visual.pieces)~="table"or #visual.pieces==0 then
		-- Done: the next update writes every piece back upright.
		if reward.wiggling then reward.wiggling=nil;visual.poseDirty=true end
		return false
	end
	reward.wiggling=true
	for _,entry in ipairs(visual.pieces)do entry.lastFrame=nil;entry.lastSize=nil;entry.lastTransparency=nil end
	visual.poseDirty=true
	visual:update(0)
	local yaw=visual.yaw or 0
	local base=visual.origin
	local roll=CFrame.new(base)*CFrame.fromAxisAngle(Vector3.new(math.sin(yaw),0,math.cos(yaw)),angle)*CFrame.new(-base)
	for _,entry in ipairs(visual.pieces)do
		if entry.part then entry.part.CFrame=roll*entry.part.CFrame end
		entry.lastFrame,entry.lastSize=nil,nil
	end
	return true
end
function Pet:pose(visual,_dt)
	local a=self.active
	if(not a or a.phase~="eat")and self.reward then return self:wiggle(visual)end
	if not a or a.phase~="eat"or not visual or visual.destroyed or not self:on()then return false end
	local now=self.now()
	local t=now-a.at
	local each=if a.five then Fruit.Bites.time/Fruit.Bites.count else S.nibble
	local b=t%each
	local nod=math.rad(S.nod)*math.sin(math.clamp(b/each,0,1)*math.pi)
	local puff=if a.five and a.puffAt and now-a.puffAt<Fruit.Bites.cheekTime
		then 1+(Fruit.Bites.cheeks-1)*math.sin(math.clamp((now-a.puffAt)/Fruit.Bites.cheekTime,0,1)*math.pi)else 1
	if nod<=0 and puff<=1 then return false end
	local head
	for _,entry in ipairs(visual.pieces or {})do if entry.name=="Head"then head=entry.part end end
	if not head then return false end
	for _,entry in ipairs(visual.pieces)do entry.lastFrame=nil;entry.lastSize=nil;entry.lastTransparency=nil end
	visual.poseDirty=true
	visual:update(0)
	local pivot=head.Position
	local turn=CFrame.new(pivot)*CFrame.fromAxisAngle(head.CFrame.RightVector,nod)*CFrame.new(-pivot)
	for _,entry in ipairs(visual.pieces)do
		if headish(entry)then
			entry.part.CFrame=turn*entry.part.CFrame
			if puff>1 and string.find(entry.name or "","Cheek")then entry.part.Size*=puff end
			-- Review B36: what was written here is not what the visual remembers, so its next update writes the part
			-- again (a snack cut off mid-puff or mid-nod never leaves the cheeks puffed or the head dipped).
			entry.lastFrame,entry.lastSize=nil,nil
		end
	end
	return true
end

-- One heart mote: the only bright thing in the beat (it belongs to the pet). No UI, no number.
function Pet:heart(visual,now)
	self:dropHeart()
	local world=self.d.world or workspace
	local p=Instance.new("Part")
	p.Name="LifePetHeart"
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow,p.Transparency=true,false,false,false,false,1
	p.Size=Vector3.new(.1,.1,.1)
	local at=(visual.origin or Vector3.zero)+Vector3.new(0,(visual.worldScale or 1)*1.6,0)
	p.CFrame=CFrame.new(at)
	local gui=Instance.new("BillboardGui")
	gui.Name="Heart"
	gui.Size=UDim2.fromScale(S.heartSize,S.heartSize)
	gui.LightInfluence=0
	gui.AlwaysOnTop=false
	gui.Parent=p
	local image=Instance.new("ImageLabel")
	image.Name="Image"
	image.Size=UDim2.fromScale(1,1)
	image.BackgroundTransparency=1
	image.Image=S.heartImage
	image.ImageColor3=S.heartColour
	image.Parent=gui
	p.Parent=world
	self.mote={part=p,image=image,from=at,start=now}
end
function Pet:stepHeart(now)
	local mote=self.mote
	if not mote then return end
	local t=now-mote.start
	if t>=S.heart then self:dropHeart();return end
	mote.part.CFrame=CFrame.new(mote.from+Vector3.new(0,S.heartRise*smooth(t/S.heart),0))
	mote.image.ImageTransparency=math.clamp((t-(S.heart-.3))/.3,0,1)
end
function Pet:dropHeart()
	if self.mote then pcall(function()self.mote.part:Destroy()end);self.mote=nil end
end

function Pet:destroy()
	if self.active then self:release(self.visual)end
	self:dropHeart()
	self.destroyed=true
	if self.fedConnection then pcall(function()self.fedConnection:Disconnect()end);self.fedConnection=nil end
	if self.reward and self.reward.popup then self.reward.popup:destroy()end
	self.reward=nil
	self.look=nil
end

return Pet
