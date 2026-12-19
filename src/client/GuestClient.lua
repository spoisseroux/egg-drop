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
--   place       the schedule sends each guest to a spot on its own, so two or more often share one (2026-12-19: 87 % of
--               the time by day, every sleeper at the one rest spot at night) and stood inside each other. Each guest has
--               its own place in the spot's clear circle by its slot's `n`; at a tight spot (clear under Tight) the ones
--               there split the circle. It walks there over the last steps and back over the first
--   entries     {visual, guest=id, row} for RoomView's visitorBeats, coos and the heart's `others` (no board)
-- Off (the switch, the deck, no bake, live's default): nothing is drawn.
-- Retention slice 13a (PLAN-RETENTION 13a, Alive `guestmine`; FABLE-BRIEFS-RETENTION 5): on THIS screen only, one slot
-- wears my other pal's look. The schedule, the slot and its motion stay the server's (every viewer sees the same guest
-- walk there; theirs wear the cast look). Only `build` changes:
--   pin         the first in-garden slot inside the budget cap, held until that guest leaves the drawn list
--   pick        my newest owned pal that is not with me (smallest public.grow day; else the last in collection order)
--   look        its published paint (GardenClient:appearance) + the snapshot's outfit and features, no toy, G2's stage
--   swap        a slot whose look should change fades out and is rebuilt in its new look; never re-skinned mid-walk
--   off         (the switch, one pal, no snapshot) no override: every slot wears the cast exactly as before
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UserInputService=game:GetService("UserInputService")
local Shared=ReplicatedStorage.Shared
local Cast=require(Shared.GuestCast)
local Schedule=require(Shared.GuestSchedule)
local Activity=require(Shared.GardenActivity)
local PetFollow=require(script.Parent.PetFollow)

local Guests={};Guests.__index=Guests
-- Batch 2 lane B, the golden guest (FABLE-BRIEFS-2 6.1; GuestCast.Special): drawn on every screen past the budget cap
-- (everyone in the server sees it), never wearing my pal (13a's pin skips it), Section 3's Sparkle twinkle
-- (visual.rareLookTier, lane C's PetMaterialCues), its bell once from the gate on arrival (garden_golden_bell; until it
-- exists tip_chime_1 then tip_chime_2 at .2, heard within BellNear studs), and the hello's spin and bow.
Guests.BellNear=120
Guests.BowSpin,Guests.BowHold=.6,.6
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
Guests.PlaceMax=3         -- studs, the widest circle the places use
Guests.Tight=2            -- a spot with less clear room than this: the guests there split a circle of TightRoom at least
Guests.TightRoom=1
Guests.Settle=2.5         -- s of a walk's end (and start) over which a guest goes to (and from) its place
Guests.StillNear=6        -- the local player this close and still: a guest may wave (Waffle's beats)

-- options: createPet (RoomView's), reduce(), companions (RoomCompanions: player pets to ease from), ownPet(), folder
-- (GardenState; default ReplicatedStorage.GardenState), level() (default AliveBudget.level), on() (default Alive.on),
-- bunnyOn() (default EarnedPets.enabled("blip")), hour() (default GardenHour), bake (default GuestSpots).
-- Slice 13a: mineOn() (default Alive.on("guestmine")), snapshot() (default OwnerSnapshot.read), withMe() -> the pet ids
-- that are with me (RoomView: the board's CompanionId and the shown pet), lookOf(petId) -> the published appearance
-- (RoomView: GardenClient:appearance on my board).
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
function Guests:mineOn()
	if self.options.mineOn then return self.options.mineOn()==true end
	return require(Shared.Alive).on("guestmine")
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

function Guests:build(id,actor,now,mine)
	local row=Cast.ById[id]
	local Pets=require(Shared.PetCatalog)
	local pet,appearance
	if mine then
		-- slice 13a: my other pal's look on this slot (a fresh copy: the factory may keep the table)
		pet=Pets.byId[mine.petId]
		appearance=table.clone(mine.appearance)
	end
	if not pet then
		mine=nil
		local species=Cast.species(row,self:bunnyOn())
		pet=Pets.byId[species]or Pets.byId.pip
		local wear=require(Shared.WearableCatalog).forPet(pet.id,math.huge).byId
		appearance=Cast.appearance(row,pet.id,wear)
		pcall(function()require(Shared.ColourCatalog).dress(appearance)end)
	end
	local sample=Activity.sample(actor,now)
	local start=sample and sample.position or Activity.vector(actor.to)or Vector3.zero
	local ok,visual=pcall(self.options.createPet,workspace,start,pet,0,0,nil,appearance,{priority=1})
	if not ok or not visual then warn("[Guests] build "..id..": "..tostring(visual));return nil end
	visual.cosmeticSeed=Cast.Index[id]*7919
	-- the slot's habit; none keeps what the factory set (slice 13a: a Newborn pal's beats)
	visual.beatWeights=beatWeights(row)or visual.beatWeights
	visual.origin=start
	if visual.model then visual.model:SetAttribute("GardenGuest",id)end
	if row.special then -- batch 2: the golden guest's Sparkle twinkle and its bell from the gate
		visual.rareLookTier="sparkle"
		-- moonlight turned its gold lemon green: a small warm light of its own (Fable, 2026-12-19)
		pcall(function()
			local body=visual.model and(visual.model.PrimaryPart or visual.model:FindFirstChildWhichIsA("BasePart",true))
			if not body then return end
			local glow=Instance.new("PointLight");glow.Name="GoldenGlow";glow.Color=Color3.fromHex("#FFB640")
			glow.Brightness=.8;glow.Range=7;glow.Shadows=false;glow.Parent=body
		end)
		if now-(self.bellAt or -math.huge)>30 then self.bellAt=now;self:bell(start)end
	end
	local entry={visual=visual,guest=id,row=row,pet=pet,appearance=appearance,offset=Vector3.zero,fade=0,fadeTo=1,born=now,
		look=if mine then mine.key else Guests.CastLook,mine=if mine then {petId=mine.petId}else nil}
	self.entries[id]=entry
	setFade(entry,1)
	return entry
end
-- Batch 2: the golden guest's bell, once, from where it came in (within BellNear studs of me).
function Guests:bell(from)
	local root=localRoot()
	if not root or typeof(from)~="Vector3"or(root.Position-from).Magnitude>Guests.BellNear then return false end
	local played=false
	pcall(function()
		local current=require(script.Parent.MomentsClient).current
		local audio=current and current.room and current.room.audio
		if not(audio and audio.play)then return end
		local ok,bell=pcall(audio.play,audio,"garden_golden_bell",1,.2)
		if ok and bell then played=true;return end
		audio:play("tip_chime_1",1,.2)
		task.delay(.18,function()pcall(audio.play,audio,"tip_chime_2",1,.2)end)
		played=true
	end)
	return played
end
-- Pure: the golden guest's answer to a hello `age` s after it (a spin, then the sit pose with the head down 20 degrees),
-- or nil when it is over.
function Guests.bowPose(age)
	if type(age)~="number"or age<0 or age>=Guests.BowSpin+Guests.BowHold then return nil end
	if age<Guests.BowSpin then
		local k=age/Guests.BowSpin
		return {face="joy",spin=math.pi*2*(k*k*(3-2*k))}
	end
	return {face="pleased",sit=1,headPitch=math.rad(20)}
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
	self.pinned=nil
end

-- ── Slice 13a: my other pal as a guest (PLAN-RETENTION 13a) ──────────────────────────────────────────────────────
Guests.CastLook="cast"
-- Pure: the slot my pal wears: the pinned one while it is still drawn, else the first in-garden slot inside the cap.
function Guests.pin(ids,pinned)
	if pinned~=nil and table.find(ids,pinned)then return pinned end
	return ids[1]
end
-- Pure: my newest owned pal that is not with me, or nil. `withMe` = a list of pet ids (the companion, the shown pet).
-- Newest = the smallest public.grow day (the pal I have had the shortest time); without `grow` (or on a tie) the last
-- in collection order (the slot order hatches fill: the Bunny after the Bear). Only pets with a rig in this build.
function Guests.pick(state,withMe)
	if type(state)~="table"or type(state.inventoryMask)~="number"then return nil end
	local Pets=require(Shared.PetCatalog)
	local Eggs=require(Shared.EggCatalog)
	local grow=type(state.grow)=="table"and type(state.grow.pets)=="table"and state.grow.pets or nil
	local best,bestDay=nil,math.huge
	for _,pet in ipairs(Pets.collection)do
		if Pets.isActive(pet)and Eggs.isOwned(state.inventoryMask,pet.id)and not table.find(withMe or {},pet.id)then
			local e=grow and grow[pet.id]
			local day=if type(e)=="table"and type(e.day)=="number"and e.day==e.day then e.day else math.huge
			if best==nil or day<=bestDay then best,bestDay=pet.id,day end
		end
	end
	return best
end
local function stageOf(state,petId)
	local Stages=require(Shared.GrowStages)
	local e=type(state.grow)=="table"and type(state.grow.pets)=="table"and state.grow.pets[petId]or nil
	return if type(e)=="table"and Stages.valid(e.stage)then e.stage else nil
end
-- Pure: the look my pal wears as a guest: `base` (its published token: paint, finish, charm) with the snapshot's outfit,
-- features and worn colours (as the Pets page draws it), no toy, and G2's stage (public.grow; else the token's).
function Guests.look(base,state,petId)
	local a=if type(base)=="table"then table.clone(base)else {}
	a.toyId,a.toySkin,a.toySkins="none",nil,nil
	a.appearanceGeneration=0
	local row=type(state.petFeatures)=="table"and state.petFeatures[petId]or {}
	local function stage(f)return if type(f)=="table"and type(f.visible)=="number"then f.visible else 0 end
	a.featureStages={horns=stage(row.horns),claws=stage(row.claws),wings=stage(row.wings)}
	local worn=type(state.petWearables)=="table"and state.petWearables[petId]or nil
	a.wearables={}
	if type(worn)=="table"and type(worn.equipped)=="table"then
		for key,id in pairs(worn.equipped)do if type(key)=="string"and type(id)=="string"then a.wearables[key]=id end end
	end
	local paint=type(state.rack)=="table"and state.rack.paint or nil
	local w=type(paint)=="table"and type(paint.worn)=="table"and paint.worn[petId]or nil
	if type(paint)=="table"then a.mainColour,a.secondaryColour,a.paintMat=nil,nil,nil end
	if type(w)=="table"then a.mainColour,a.secondaryColour,a.paintMat=w.main,w.secondary,w.mat end
	a.grow=stageOf(state,petId)or(if require(Shared.GrowStages).valid(a.grow)then a.grow else nil)
	pcall(function()require(Shared.ColourCatalog).dress(a)end)
	return a
end
-- A stable text of a look (sorted keys), so an unrelated save change never rebuilds my pal.
local function canon(v)
	if type(v)~="table"then return tostring(v)end
	local keys={}
	for k in pairs(v)do table.insert(keys,tostring(k))end
	table.sort(keys)
	local out={}
	for _,k in ipairs(keys)do
		local value=v[k];if value==nil then value=v[tonumber(k)]end
		table.insert(out,k.."="..canon(value))
	end
	return "{"..table.concat(out,",").."}"
end
Guests.canon=canon
-- The override this screen wears now: {petId, other, appearance, key}, or nil (the switch off, `guests` off, no
-- snapshot, no spare pal). Rebuilt only when its inputs change.
function Guests:mine()
	if not self:mineOn()then self.mineMemo=nil;return nil end
	local state=if self.options.snapshot then self.options.snapshot()else require(script.Parent.OwnerSnapshot).read()
	if type(state)~="table"then return nil end
	local petId=Guests.pick(state,self:withMe())
	if not petId then self.mineMemo=nil;return nil end
	local base=if self.options.lookOf then self.options.lookOf(petId)else nil
	local memo=self.mineMemo
	local baseKey=canon(base)
	if memo and memo.state==state and memo.petId==petId and memo.baseKey==baseKey then return memo.value end
	local appearance=Guests.look(base,state,petId)
	-- the key is the pal and its look only: switching between two pals that are not the guest never rebuilds it (review 2)
	local value={petId=petId,appearance=appearance,key="mine:"..petId..":"..canon(appearance)}
	self.mineMemo={state=state,petId=petId,baseKey=baseKey,value=value}
	return value
end
-- The pet ids with me now (RoomView: the companion, then the shown pet); {} without the option.
function Guests:withMe()
	local list=if self.options.withMe then self.options.withMe()else nil
	return if type(list)=="table"then list else {}
end
-- Review 1: a guest wearing a pal that is with me now (I just followed it) goes at once, no fade: never two of one pal.
function Guests:dropWithMe()
	local withMe=nil
	for id,entry in pairs(self.entries)do
		if entry.mine then
			withMe=withMe or self:withMe()
			if table.find(withMe,entry.mine.petId)then self:drop(id)end
		end
	end
end
-- Pure: my pal's card words (PetInspect): {title, line, button}. `entry.mine` = {petId}; `otherId` = the pal with me
-- when the card opens (review 2: read then, never baked into the guest).
function Guests.card(entry,otherId)
	local Pets=require(Shared.PetCatalog)
	local UICopy=require(Shared.UICopy)
	local mine=entry and entry.mine
	if not mine then return nil end
	local pet=Pets.byId[mine.petId]
	local other=Pets.byId[otherId or ""]
	return {title=UICopy.get("guest.mine.title",{pet=pet and pet.name or ""}),
		line=if other then UICopy.get("guest.mine.line",{other=other.name})else nil,
		button=UICopy.get("guest.mine.switch")}
end

-- Pure: place `n` (0 the golden guest, 1 to 11 the others) in a circle of `radius`: three inside, nine on the rim, any two
-- at least .65 of the radius apart.
function Guests.place(n,radius)
	n=math.floor(tonumber(n)or 0)%12
	local inner=n%4==0
	local angle=if inner then math.rad(20+30*n)else math.rad(40*(n-1-math.floor(n/4)))
	return Vector3.new(math.cos(angle),0,math.sin(angle))*(if inner then .381 else 1)*radius
end
-- Pure: the spot an actor stands at now, or arrives at within the last steps of its walk (nil: out walking); and how long
-- those first and last steps take.
function Guests.standsAt(actor,now)
	if not actor then return nil end
	if actor.action~="wander"and actor.action~="nookApproach"then return actor.spot end
	if not(now and actor.route and actor.endTime and actor.startTime)then return nil end
	local settle=math.max(.1,math.min(Guests.Settle,(actor.endTime-actor.startTime)/2))
	return if now>actor.endTime-settle then actor.route[#actor.route]else nil,settle
end
-- Where a guest stands at a spot, from the spot's centre. From the server's list alone, never from who THIS screen draws
-- (a phone draws fewer), so every screen agrees.
function Guests:placeAt(entry,index,now)
	local spot=self.world and self.world.spots[index]
	if not spot or index==self.world.arrival then return Vector3.zero end
	local clear=spot[5]or 0
	local slot=self.slotById and self.slotById[entry.guest]
	local n=slot and slot.n or 0
	if clear>=Guests.Tight then return Guests.place(n,math.min(clear,Guests.PlaceMax))end
	local count,rank=1,0
	for _,other in ipairs(self.data and self.data.slots or {})do
		if other.id~=entry.guest and Guests.standsAt(self:actor(other.id,now),now)==index then
			count+=1
			local theirs=other.n or 0
			if theirs<n or(theirs==n and other.id<entry.guest)then rank+=1 end
		end
	end
	if count==1 then return Vector3.zero end
	local angle=math.pi*2*rank/count
	return Vector3.new(math.cos(angle),0,math.sin(angle))*math.max(clear,Guests.TightRoom)
end
local function smooth(x)x=math.clamp(x,0,1);return x*x*(3-2*x)end
-- Holding still: lean away from player pets (and players, for the shy one), within the spot's clear radius.
function Guests:ease(entry,actor,dt,now)
	local target=Vector3.zero
	local walking=actor.action=="wander"or actor.action=="nookApproach"
	local spot=not walking and actor.spot and self.world and self.world.spots[actor.spot]
	local route=walking and now and actor.route
	if route then
		-- the first and last steps of a walk: from the place it had, to the place it will have
		local last,settle=Guests.standsAt(actor,now)
		if last then
			target=self:placeAt(entry,last,now)*smooth(1-(actor.endTime-now)/settle)
		elseif entry.placed then target=entry.placed*(1-smooth((now-actor.startTime)/settle))end
	elseif spot then
		local place=self:placeAt(entry,actor.spot,now)
		entry.placed=place
		local here=(Activity.vector(actor.to)or entry.visual.origin)+place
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
		local clear=math.max(spot[5]or 0,place.Magnitude)
		target=place+push
		if target.Magnitude>clear then target=target.Unit*clear end
	end
	entry.offset=entry.offset:Lerp(target,1-math.exp(-3*dt))
	entry.applied=if entry.offset.Magnitude>1e-3 then entry.offset else nil
	if entry.applied then entry.visual.origin+=entry.applied end
end

function Guests:step(dt,serverNow,inRoom)
	serverNow=serverNow or workspace:GetServerTimeNow()
	if inRoom~=true then if next(self.entries)then self:clear()end;return end
	self.refreshIn-=dt
	self.tokens=math.min(Guests.BuildsPerSecond,self.tokens+dt*Guests.BuildsPerSecond)
	local on=self:on()
	self:dropWithMe() -- slice 13a review 1: every frame (only reads anything while a guest wears my pal)
	if self.refreshIn<=0 then
		self.refreshIn=Guests.Refresh
		self:read()
		local root=localRoot()
		local wanted={}
		if on and root and self.data and self.world and self.world.usable then
			-- Fable's rule (code review 4): a budget-limited screen draws the FIRST `cap` guests of the server's list that
			-- are in the garden, the same set on every such screen; nearest first only orders the builds.
			local cap=self:budget()
			local queue,ids={},{}
			for _,slot in ipairs(self.data.slots)do
				if #queue>=cap then break end
				if Cast.isSpecial(slot.id)then continue end -- batch 2: the golden guest never takes a regular's place
				local actor=self:actor(slot.id,serverNow)
				local sample=actor and Activity.sample(actor,serverNow)
				if sample then table.insert(queue,{id=slot.id,d=(sample.position-root.Position).Magnitude,actor=actor});table.insert(ids,slot.id)end
			end
			-- batch 2: the golden guest past the cap (every screen draws it; never wearing my pal: it is not in `ids`)
			for _,slot in ipairs(self.data.slots)do
				if Cast.isSpecial(slot.id)then
					local actor=self:actor(slot.id,serverNow)
					local sample=actor and Activity.sample(actor,serverNow)
					if sample then table.insert(queue,{id=slot.id,d=(sample.position-root.Position).Magnitude,actor=actor})end
				end
			end
			-- slice 13a: my other pal's slot (nil: the switch off or no spare pal; every slot wears the cast)
			local mine=self:mine()
			self.pinned=if mine then Guests.pin(ids,self.pinned)else nil
			table.sort(queue,function(a,b)return a.d<b.d end)
			for _,item in ipairs(queue)do
				wanted[item.id]=true
				local look=if item.id==self.pinned then mine else nil
				local entry=self.entries[item.id]
				if entry and entry.look~=(if look then look.key else Guests.CastLook)then
					-- the look changed: fade out, drop, then rebuild in the new look (never a re-skin mid-walk)
					entry.fadeTo=0;entry.swap=true
				elseif not entry and self.tokens>=1 then
					self.tokens-=1
					entry=self:build(item.id,item.actor,serverNow,look)
				end
				if entry and not entry.swap then entry.fadeTo=1;entry.distance=item.d end
			end
		else self.pinned=nil end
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
		-- PetFollow reads the old origin as where it walked from: without our own offset, or a guest standing at its place
		-- counts those studs as a step every frame and walks on the spot (review, 2026-12-19)
		if entry.applied then v.origin-=entry.applied;entry.applied=nil end
		entry.follow=PetFollow.activity(v,actor,serverNow,step,entry.follow,reduced)
		if v.goldenBow then -- batch 2: the golden guest's spin and bow (PetInspect's hello)
			local bow=Guests.bowPose(serverNow-v.goldenBow)
			if bow and reduced then bow.spin=nil end
			v.momentPose=bow;v.poseDirty=true
			if not bow then v.goldenBow=nil end
		end
		self:ease(entry,actor,step,serverNow)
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
