-- Garden guests, the client (slice V1, artifacts/qa-2026-12-15-beta89/SLICE-V1-PLAN.md rows 4-9; FABLE-CALLS.md Job 2).
-- RoomView owns it (init.client gets nothing). It reads the server's published slots (GardenState "Guests"), draws the
-- guests GuestSchedule puts in the garden with the same PetFactory pets and PetFollow.activity every visitor uses, and
-- never raycasts or asks the server anything.
--   budget      11 / 6 / 3 by AliveBudget.level(); a touch device starts at 6 until the budget has measured it
--   tiers       full within 40 studs; a 10 Hz lite update to 90 (no face, no shadows past 40); past 90 a still 2 Hz
--   builds      the first `budget` guests of the server's list (the same set on every such screen); at most 2 builds a
--               second, nearest first; in and out by a fade
--   ease        holding still, a guest leans up to its spot's baked clear radius away from player pets (6 studs) and,
--               for the shy one, from players (10); never on a walk, never off its spot's clear circle
--   entries     {visual, guest=id, row} for RoomView's visitorBeats, coos and the heart's `others` (no board)
-- Off (the switch, the deck, no bake, live's default): nothing is drawn.
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UserInputService=game:GetService("UserInputService")
local Shared=ReplicatedStorage.Shared
local Cast=require(Shared.GuestCast)
local Schedule=require(Shared.GuestSchedule)
local Activity=require(Shared.GardenActivity)
local PetFollow=require(script.Parent.PetFollow)

local Guests={};Guests.__index=Guests
Guests.Budget=table.freeze({[0]=11,[1]=6,[2]=3})
Guests.TouchStart=6       -- a phone until AliveBudget has measured its first window
Guests.Full=40
Guests.Lite=90
Guests.LiteHz=10
Guests.StillHz=2
Guests.Refresh=.25
Guests.BuildsPerSecond=2
Guests.Fade=.6
Guests.Shy=10
Guests.LiteCadence=.001   -- the lite tier freezes the expressive pose (RoomCompanions.LiteCadence)
Guests.StillNear=6        -- the local player this close and still: a guest may wave (Waffle's beats)

-- options: createPet (RoomView's), reduce(), companions (RoomCompanions: player pets to ease from), ownPet(), folder
-- (GardenState; default ReplicatedStorage.GardenState), level() (default AliveBudget.level), on() (default Alive.on),
-- bunnyOn() (default EarnedPets.enabled("blip")), hour() (default GardenHour), bake (default GuestSpots).
function Guests.new(options)
	options=options or {}
	return setmetatable({options=options,entries={},list={},actors={},refreshIn=0,tokens=Guests.BuildsPerSecond,raw=nil,
		bake=options.bake or require(Shared.GuestSpots)},Guests)
end
function Guests:on()
	if self.options.on then return self.options.on()==true end
	return require(Shared.Alive).on("guests")
end
function Guests:hour()
	if self.options.hour then return self.options.hour()end
	local Hour=require(Shared.GardenHour)
	return {on=Hour.on(),offset=Hour.offset()}
end
function Guests:bunnyOn()
	if self.options.bunnyOn then return self.options.bunnyOn()==true end
	return require(Shared.EarnedPets).enabled("blip")
end
-- How many guests this screen draws.
function Guests:budget()
	local Budget=require(script.Parent.AliveBudget)
	local level=if self.options.level then self.options.level()else Budget.level()
	local cap=Guests.Budget[level or 0]or Guests.Budget[2]
	-- a phone stays at 6 until AliveBudget has measured its first window (code review 7)
	local measured=if self.options.measured then self.options.measured()else Budget.measured()
	if UserInputService.TouchEnabled==true and UserInputService.KeyboardEnabled~=true and not measured then cap=math.min(cap,Guests.TouchStart)end
	return cap
end
-- The published slots, decoded once per change.
function Guests:read()
	local folder=self.options.folder or ReplicatedStorage:FindFirstChild("GardenState")
	local raw=folder and folder:GetAttribute("Guests")
	if raw==self.raw then return end
	self.raw=raw
	local data=Schedule.decode(raw)
	self.data=data
	if data then
		self.world=Schedule.world(self.bake,data.off,data.cut)
		self.stage=Schedule.stage(data.slots)
		self.slotById={}
		for _,slot in ipairs(data.slots)do self.slotById[slot.id]=slot end
	else self.world,self.stage,self.slotById=nil,nil,nil end
	table.clear(self.actors) -- a changed list re-plans every actor
end
-- The guest's actor now (kept until it ends or the list changes).
-- Kept per guest until it ends, the list changes or the garden hour changes (code review 2: `/hour` or the Hour switch
-- re-plans this screen exactly as a late joiner would plan it).
function Guests:actor(id,now)
	local hour=self:hour()
	local hourKey=tostring(hour.on)..":"..tostring(hour.offset)
	local cached=self.actors[id]
	if cached and cached.hourKey==hourKey and now<cached.untilTime and now>=cached.fromTime then return cached.actor end
	local slot=self.slotById and self.slotById[id]
	local row=Cast.ById[id]
	if not slot or not row or not self.world then return nil end
	local actor=Schedule.actor(self.world,row,slot,self.data.seed,now,hour,self.stage)
	-- nil (not in the garden yet, or gone): ask again in a second
	self.actors[id]={actor=actor,hourKey=hourKey,fromTime=if actor then actor.startTime else now,untilTime=if actor then actor.endTime else now+1}
	return actor
end

local function localRoot()
	local character=Players.LocalPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end
local function parts(model)
	local out={}
	if not model then return out end
	for _,node in ipairs(model:GetDescendants())do if node:IsA("BasePart")or node:IsA("Decal")then table.insert(out,node)end end
	return out
end
local function setFade(entry,value)
	if entry.faded==value then return end
	entry.faded=value
	for _,node in ipairs(parts(entry.visual.model))do pcall(function()node.LocalTransparencyModifier=value end)end
end
local function setShadows(entry,on)
	if entry.shadows==on then return end
	entry.shadows=on
	for _,node in ipairs(parts(entry.visual.model))do if node:IsA("BasePart")then node.CastShadow=on end end
end
-- The idle-beat weights a habit asks for (PetIdleBeats: nil keeps the shared tables).
local function beatWeights(row)
	if not row.beats then return nil end
	local Beats=require(script.Parent.PetIdleBeats)
	if row.beats.night then return {day=Beats.NightWeights,night=Beats.NightWeights}end
	local day=table.clone(Beats.DayWeights)
	for kind,weight in pairs(row.beats)do if type(weight)=="number"then day[kind]=weight end end
	return {day=day,night=Beats.NightWeights}
end

function Guests:build(id,actor,now)
	local row=Cast.ById[id]
	local Pets=require(Shared.PetCatalog)
	local species=Cast.species(row,self:bunnyOn())
	local pet=Pets.byId[species]or Pets.byId.pip
	local wear=require(Shared.WearableCatalog).forPet(pet.id,math.huge).byId
	local appearance=Cast.appearance(row,pet.id,wear)
	pcall(function()require(Shared.ColourCatalog).dress(appearance)end)
	local sample=Activity.sample(actor,now)
	local start=sample and sample.position or Activity.vector(actor.to)or Vector3.zero
	local ok,visual=pcall(self.options.createPet,workspace,start,pet,0,0,nil,appearance,{priority=1})
	if not ok or not visual then warn("[Guests] build "..id..": "..tostring(visual));return nil end
	visual.cosmeticSeed=Cast.Index[id]*7919
	visual.beatWeights=beatWeights(row)
	visual.origin=start
	if visual.model then visual.model:SetAttribute("GardenGuest",id)end
	local entry={visual=visual,guest=id,row=row,pet=pet,appearance=appearance,offset=Vector3.zero,fade=0,fadeTo=1,born=now}
	self.entries[id]=entry
	setFade(entry,1)
	return entry
end
function Guests:drop(id)
	local entry=self.entries[id]
	if not entry then return end
	self.entries[id]=nil
	pcall(function()entry.visual:destroy()end)
end
function Guests:clear()
	for id in pairs(self.entries)do self:drop(id)end
	table.clear(self.list);table.clear(self.actors)
end

-- Holding still: lean away from player pets (and players, for the shy one), within the spot's clear radius.
function Guests:ease(entry,actor,dt)
	local target=Vector3.zero
	local walking=actor.action=="wander"or actor.action=="nookApproach"
	local spot=not walking and actor.spot and self.world and self.world.spots[actor.spot]
	if spot then
		local here=Activity.vector(actor.to)or entry.visual.origin
		local push=Vector3.zero
		local function away(point,keep)
			if typeof(point)~="Vector3"then return end
			local d=Vector3.new(here.X-point.X,0,here.Z-point.Z)
			local m=d.Magnitude
			if m<keep then push+=(if m>1e-3 then d.Unit else Vector3.new(1,0,0))*(keep-m)end
		end
		local companions=self.options.companions
		for _,other in pairs(companions and companions.active or {})do if other.visual and other.visual.origin then away(other.visual.origin,Cast.Keep)end end
		local own=self.options.ownPet and self.options.ownPet()
		if own and own.origin and not own.destroyed then away(own.origin,Cast.Keep)end
		if entry.row.shy then
			for _,player in ipairs(Players:GetPlayers())do
				local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if root then away(root.Position,entry.row.shy)end
			end
		end
		local clear=spot[5]or 0
		if push.Magnitude>clear then push=push.Unit*clear end
		target=push
	end
	entry.offset=entry.offset:Lerp(target,1-math.exp(-3*dt))
	if entry.offset.Magnitude>1e-3 then entry.visual.origin+=entry.offset end
end

function Guests:step(dt,serverNow,inRoom)
	serverNow=serverNow or workspace:GetServerTimeNow()
	if inRoom~=true then if next(self.entries)then self:clear()end;return end
	self.refreshIn-=dt
	self.tokens=math.min(Guests.BuildsPerSecond,self.tokens+dt*Guests.BuildsPerSecond)
	local on=self:on()
	if self.refreshIn<=0 then
		self.refreshIn=Guests.Refresh
		self:read()
		local root=localRoot()
		local wanted={}
		if on and root and self.data and self.world and self.world.usable then
			-- Fable's rule (code review 4): a budget-limited screen draws the FIRST `cap` guests of the server's list that
			-- are in the garden, the same set on every such screen; nearest first only orders the builds.
			local cap=self:budget()
			local queue={}
			for _,slot in ipairs(self.data.slots)do
				if #queue>=cap then break end
				local actor=self:actor(slot.id,serverNow)
				local sample=actor and Activity.sample(actor,serverNow)
				if sample then table.insert(queue,{id=slot.id,d=(sample.position-root.Position).Magnitude,actor=actor})end
			end
			table.sort(queue,function(a,b)return a.d<b.d end)
			for _,item in ipairs(queue)do
				wanted[item.id]=true
				local entry=self.entries[item.id]
				if not entry and self.tokens>=1 then
					self.tokens-=1
					entry=self:build(item.id,item.actor,serverNow)
				end
				if entry then entry.fadeTo=1;entry.distance=item.d end
			end
		end
		for id,entry in pairs(self.entries)do if not wanted[id]then entry.fadeTo=0 end end
	end
	local reduced=self.options.reduce and self.options.reduce()==true
	local root=localRoot()
	for id,entry in pairs(self.entries)do
		local v=entry.visual
		if v.destroyed then self.entries[id]=nil;continue end
		-- the fade in or out (Reduced Motion: at once)
		local fadeStep=if reduced then 1 else dt/Guests.Fade
		entry.fade=if entry.fadeTo==1 then math.min(1,entry.fade+fadeStep)else math.max(0,entry.fade-fadeStep)
		if entry.fadeTo==0 and entry.fade<=0 then self:drop(id);continue end
		if entry.fade<1 then setFade(entry,1-entry.fade)elseif entry.faded~=0 then setFade(entry,0)end
		local actor=self:actor(id,serverNow)
		if not actor then entry.fadeTo=0;continue end
		local d=if root then(v.origin-root.Position).Magnitude else 0
		local tier=if d<=Guests.Full then "full"elseif d<=Guests.Lite then "lite"else "still"
		setShadows(entry,tier=="full")
		local step=dt
		if tier~="full"then
			entry.liteDt=(entry.liteDt or 0)+dt
			if entry.liteDt<1/(if tier=="lite"then Guests.LiteHz else Guests.StillHz)then continue end
			step=math.min(entry.liteDt,.5);entry.liteDt=0
			if not entry.liteCadence then entry.liteCadence=v.poseCadence or false;v.poseCadence=Guests.LiteCadence end
			if v.poseSlots then v.poseDirty=false end
		elseif entry.liteCadence~=nil then
			v.poseCadence=entry.liteCadence or nil;entry.liteCadence=nil;entry.liteDt=nil;v.poseDirty=true
		end
		entry.follow=PetFollow.activity(v,actor,serverNow,step,entry.follow,reduced)
		self:ease(entry,actor,step)
		-- a wave needs someone standing still near it (PetIdleBeats: Waffle's habit)
		local still=false
		if root and d<=Guests.StillNear then still=root.AssemblyLinearVelocity.Magnitude<1 end
		v.ownerNearStill=still
		-- the card's local Say hello (PetInspect): the wave runs on this screen only
		if v.hello and serverNow-v.hello.at<1.3 then v.poseDirty=true end
		v.cosmeticTime=serverNow
		v:update(step)
	end
end
-- RoomView's merged visitor list ({visual, guest, row}; no board, no root).
function Guests:entriesList()
	table.clear(self.list)
	for _,entry in pairs(self.entries)do if not entry.visual.destroyed then table.insert(self.list,entry)end end
	return self.list
end
-- A drawn guest by id (PetInspect's card).
function Guests:entry(id)
	local entry=self.entries[id]
	if entry and entry.fadeTo==1 and not entry.visual.destroyed then return entry end
	return nil
end
-- Dozing or asleep (a sit past the dozy face): the card's Say hello waits (FABLE-CALLS card rules).
function Guests:asleep(id)
	local entry=self.entries[id]
	local v=entry and entry.visual
	if not v then return false end
	local sitting=v.gardenAction=="nookRest"or v.gardenAction=="settle"
	return sitting and(v.gardenActionAge or 0)>=20
end
function Guests:destroy()
	self:clear()
	self.destroyed=true
end
return Guests
