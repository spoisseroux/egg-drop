-- The wishing star on my screen (batch 2 lane B; artifacts/handoff-2026-12/PLAN-2.md "Wishing star" wins over
-- FABLE-BRIEFS-2 section 1). Mounted from LifeScene (made only while the Alive `life` and `scene` switches are on) and
-- stepped from its star step with the garden hour's clock; never through init.client. Switch: Alive `wish`; off, step
-- returns after one cached read and nothing here poses, plays or posts: the star crosses and nobody notices (today).
-- The night's three streaks are Shared.StarClock's (the server places the find on the same clock):
--   streak 1  free pets within Reach studs (mine first, the rest Follow s later per 10 studs, at most MaxPets) look up at
--             the star's bearing, eyes wide; tip_chime_1 an octave up from the sky, pet_coo_1 for mine
--   between   heads follow the sky; mine sits
--   streak 2  the rail line "A wishing star! Make a wish." and reveal_shimmer
--   streak 3  mine shuts its eyes 1 s (the wish), then one small hop with a joy face; wish_twinkle (until it exists:
--             tip_chime_2 at .2), a light tick on the hop
--   landing   FindsClient draws the find's fall; mine looks at it (FindsClient.lastStar)
-- Viewer gate (checked at streak 1 for the whole night): the garden free (no deck, focus, reveal, menu, dash, petting).
-- Pets held, cared for, racing, in the park, asleep or mid-moment do not react. Reduced Motion: heads turn, no hop (and
-- LifeScene draws no star, so the find lands with no fall). AliveBudget level 2: my pet only.
-- `/wish` (FindsClient.wishAt): the same sequence on StarClock.Forced's offsets, and LifeScene draws its streaks.
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Shared=ReplicatedStorage:WaitForChild("Shared")
local StarClock=require(Shared:WaitForChild("StarClock"))

local Wish={};Wish.__index=Wish
Wish.Feature="wish"
Wish.Reach=60          -- studs from my character
Wish.MaxPets=12
Wish.Follow=.05        -- s per 10 studs from my pet
Wish.Eye=1.2
Wish.LookUp=math.rad(22)
Wish.MaxYaw=math.rad(60)
Wish.WishShut=1        -- s of shut eyes at streak 3
Wish.HopTime=.35
Wish.After=4.5         -- s after streak 3 that the poses let go
Wish.LookFind=2.5      -- s my pet looks at the landed find
Wish.Cues=table.freeze({chime={"tip_chime_1",2,.15},coo={"pet_coo_1",1,.25},shimmer={"reveal_shimmer",1,.15},
	twinkle={"wish_twinkle",1,.2},twinkleFallback={"tip_chime_2",1,.2}})

local function smooth(t)t=math.clamp(t,0,1);return t*t*(3-2*t)end
local function try(fn,...)local ok,v=pcall(fn,...);if ok then return v end;return nil end

-- ── Pure ─────────────────────────────────────────────────────────────────────────────────────────────────────────
-- The night's plan at `t` (the hour clock): {key, times (3 streak starts), hour} for the night whose streak 1 is under
-- `t` and whose sequence (streak 3 + After) is not over; nil otherwise. Forced: `age` s after `/wish`.
function Wish.plan(t)
	local hour=StarClock.hourOf(t)
	if hour==nil then return nil end
	local times=StarClock.starTimes(hour)
	if t<times[1]or t>=times[#times]+Wish.After then return nil end
	return {key=hour,times=times,hour=hour,t=t}
end
function Wish.forcedPlan(age)
	if type(age)~="number"or age<0 then return nil end
	local F=StarClock.Forced
	if age>=F[#F]+Wish.After then return nil end
	return {key="forced",times=F,hour=-7,t=age}
end
-- The follow delay of a pet `distance` studs from mine.
function Wish.delay(distance)return Wish.Follow*math.max(0,tonumber(distance)or 0)/10 end
-- A pet's look pose at `t` (the plan's clock) for a pet that starts `delay` s after streak 1: head yaw (relative,
-- clamped) and pitch toward the sky, wide eyes. `mine`: the sit between streaks, the wish's shut eyes and the hop
-- (no hop when reduced). Returns nil before its start.
function Wish.pose(plan,t,delay,yaw,mine,reduced)
	local s1,s3=plan.times[1],plan.times[#plan.times]
	local u=t-s1-(delay or 0)
	if u<0 then return nil end
	local k=smooth(u/.35)*(1-smooth((t-(s3+Wish.After-.6))/.6))
	local p={face="curious",eye=1+(Wish.Eye-1)*k,headYaw=math.clamp(yaw or 0,-Wish.MaxYaw,Wish.MaxYaw)*k,headPitch=-Wish.LookUp*k}
	if mine then
		local into3=t-s3
		if t>=s1+1.2 and into3<Wish.WishShut then p.sit=smooth((t-s1-1.2)/.5)*(1-smooth((t-s3-Wish.WishShut)/.3))end
		if into3>=0 and into3<Wish.WishShut then
			p.face="content";p.eye=.05;p.headPitch=-Wish.LookUp*.5
		elseif into3>=Wish.WishShut then
			p.face="joy"
			local h=into3-Wish.WishShut
			if not reduced and h<Wish.HopTime then p.hop=math.sin(h/Wish.HopTime*math.pi)*.12 end
		end
	end
	return p
end

-- ── The controller ─────────────────────────────────────────────────────────────────────────────────────────────────
-- deps (all optional; specs pass their own): on(), room() -> RoomView-like {pet, companions, guests, moments, audio, ...},
-- rail(text), audio(name, speed, volume) -> played?, tick(), level(), reduced(), camera() -> CFrame, root() -> Vector3,
-- clock() (os.clock), forcedAt() (os.clock of the last /wish), lastStar() -> {position, at}.
function Wish.new(deps)
	deps=deps or {}
	return setmetatable({d=deps,onAt=-math.huge,on=false,posed={},fired={},night=nil},Wish)
end
function Wish:isOn()
	local now=self:clock()
	if now-self.onAt>=1 then
		self.onAt=now
		if self.d.on then self.on=self.d.on()==true
		else self.on=try(function()return require(Shared.Alive).on(Wish.Feature)end)==true end
	end
	return self.on
end
function Wish:clock()return if self.d.clock then self.d.clock()else os.clock()end
function Wish:room()
	if self.d.room then return self.d.room()end
	local current=try(function()return require(script.Parent.MomentsClient).current end)
	return current and current.room
end
function Wish:forcedAge()
	local at=if self.d.forcedAt then self.d.forcedAt()else try(function()return require(script.Parent.FindsClient).wishAt end)
	if type(at)~="number"then return nil end
	return self:clock()-at
end
-- A forced streak for LifeScene to draw (j, u, the hour key), or nil.
function Wish:forced()
	if not self:isOn()then return nil end
	local age=self:forcedAge()
	if not age then return nil end
	local j,u=StarClock.forcedAt(age)
	if j then return j,u,-7 end
	return nil
end
function Wish:cue(key)
	local c=Wish.Cues[key]
	if not c then return false end
	if self.d.audio then return self.d.audio(c[1],c[2],c[3])==true end
	local room=self:room()
	local audio=room and room.audio
	if not(audio and audio.play)then return false end
	local ok,played=pcall(audio.play,audio,c[1],c[2],c[3])
	return ok and played and true or false
end
function Wish:rail(text)
	if self.d.rail then self.d.rail(text);return end
	pcall(function()
		local Rail=require(script.Parent.NotificationRail)
		Rail.enqueue(script,"wish:rail",{text=text,icon="✨",duration=5,fit=true})
	end)
end
function Wish:tick()
	if self.d.tick then self.d.tick();return end
	pcall(function()
		local Haptics=require(script.Parent.Haptics)
		Haptics.play("wish_hop",Haptics.pattern("Small",4,{{.3,.3,25}}))
	end)
end
function Wish:reduced()
	if self.d.reduced then return self.d.reduced()==true end
	local room=self:room()
	return(room and room.reduceEffects and room.reduceEffects()==true)or game:GetService("GuiService").ReducedMotionEnabled==true
end
function Wish:level()
	if self.d.level then return self.d.level()end
	return try(function()return require(script.Parent.AliveBudget).level()end)or 0
end
-- The garden is free on my screen (the moments gate's screen half, without its own switch).
function Wish:viewerFree(room)
	if not room or room.destroyed then return false end
	if room.mode~="Room"or(room.target~=nil and room.target~="Room")then return false end
	if room.busy or room.focusing or room.focusTransitioning or room.menuOpen or room.dashHeld or room.petContactActive then return false end
	if room.overlayOpen and try(room.overlayOpen)==true then return false end
	if try(function()return require(script.Parent.WorldInput).blocked()end)==true then return false end
	if try(function()return require(script.Parent.GrowClient).screenUp(Players.LocalPlayer:FindFirstChildOfClass("PlayerGui"))end)==true then return false end
	return true
end
-- The pets that react: {visual, mine, distance}, mine first, nearest next, at most MaxPets (level 2: mine only).
function Wish:pets(room,eye)
	local out={}
	local own=room.pet
	local actor=room.ownActor
	local ownBusy=actor==nil or actor.parkId~=nil or actor.care~=nil or actor.lead~=nil or actor.dash~=nil
		or(room.moments~=nil and room.moments.playing~=nil)or(room.grow~=nil and room.grow.playing==true)
	if own and not own.destroyed and typeof(own.origin)=="Vector3"and not ownBusy then
		table.insert(out,{visual=own,mine=true,distance=0})
	end
	if self:level()>=2 then return out end
	local from=if own and typeof(own.origin)=="Vector3"then own.origin else eye
	local others={}
	local function add(visual)
		if not visual or visual.destroyed or visual==own or typeof(visual.origin)~="Vector3"then return end
		if typeof(eye)=="Vector3"and(visual.origin-eye).Magnitude>Wish.Reach then return end
		if visual.careState or visual.petting or visual.focused or(visual.gaitWeight or 0)>.3 then return end
		if visual.momentPose~=nil and not self.posed[visual]then return end
		table.insert(others,{visual=visual,mine=false,distance=if typeof(from)=="Vector3"then(visual.origin-from).Magnitude else 0})
	end
	for _,entry in pairs(room.companions and room.companions.active or {})do add(entry.visual)end
	local guests=room.guests
	if guests and guests.entriesList then
		for _,entry in ipairs(guests:entriesList())do
			if not(guests.asleep and try(guests.asleep,guests,entry.guest))then add(entry.visual)end
		end
	end
	table.sort(others,function(a,b)return a.distance<b.distance end)
	for i=1,math.min(#others,Wish.MaxPets-#out)do table.insert(out,others[i])end
	return out
end
-- The star's flat bearing from my camera for streak j (LifeSceneSim.starStreak's placement).
function Wish:bearing(plan,j)
	local camera=if self.d.camera then self.d.camera()else(workspace.CurrentCamera and workspace.CurrentCamera.CFrame)
	if typeof(camera)~="CFrame"then return nil end
	local Sim=try(function()return require(script.Parent.LifeSceneSim)end)
	if not Sim then return nil end
	local head=Sim.starStreak(plan.hour,j,.5,camera)
	return head
end
function Wish:release()
	for visual,pose in pairs(self.posed)do
		if not visual.destroyed and visual.momentPose==pose then visual.momentPose=nil;visual.poseDirty=true end
	end
	table.clear(self.posed)
end
-- GardenLife parked the scene (a hatch, the deck, my own race): the poses let go; the night is over for this screen.
function Wish:park()
	self:release()
	if self.night then self.night.skip=true end
end
-- One step (LifeScene:stepStar): t the hour clock (nil with the hour off).
function Wish:step(t)
	if not self:isOn()then
		if next(self.posed)then self:release()end
		self.night=nil
		return
	end
	local age=self:forcedAge()
	local plan=if age then Wish.forcedPlan(age)else nil
	if not plan and type(t)=="number"then plan=Wish.plan(t)end
	if not plan then
		if next(self.posed)then self:release()end
		self.night=nil
		return
	end
	local night=self.night
	if not night or night.key~=plan.key then
		local room=self:room()
		night={key=plan.key,fired={},skip=not self:viewerFree(room)}
		self.night=night
	end
	if night.skip then if next(self.posed)then self:release()end;return end
	local room=self:room()
	if not room then return end
	local now=plan.t
	local times=plan.times
	local reduced=self:reduced()
	-- which streak's sky the heads follow
	local j=1
	for i=#times,1,-1 do if now>=times[i]then j=i;break end end
	if night.bearingFor~=j then night.bearingFor=j;night.head=self:bearing(plan,j)or night.head end
	local root=if self.d.root then self.d.root()else try(function()
		local c=Players.LocalPlayer.Character;local r=c and c:FindFirstChild("HumanoidRootPart");return r and r.Position end)
	local list=self:pets(room,root)
	local seen={}
	local lastStar=if self.d.lastStar then self.d.lastStar()else try(function()return require(script.Parent.FindsClient).lastStar end)
	for _,row in ipairs(list)do
		local v=row.visual
		local target=night.head
		if row.mine and type(lastStar)=="table"and typeof(lastStar.position)=="Vector3"and self:clock()-(lastStar.at or -math.huge)<Wish.LookFind then
			target=lastStar.position
		end
		local yaw=0
		if typeof(target)=="Vector3"then yaw=require(script.Parent.PetLookAt).relative(v.origin,v.yaw,target)end
		local pose=Wish.pose(plan,now,if row.mine then 0 else Wish.delay(row.distance),yaw,row.mine,reduced)
		if pose then
			if reduced then pose.hop=nil;pose.sit=nil end
			v.momentPose=pose;v.poseDirty=true
			self.posed[v]=pose
			seen[v]=true
		end
	end
	for visual,pose in pairs(self.posed)do
		if not seen[visual]then
			if not visual.destroyed and visual.momentPose==pose then visual.momentPose=nil;visual.poseDirty=true end
			self.posed[visual]=nil
		end
	end
	-- the cues, once each a night
	local fired=night.fired
	if now>=times[1]and not fired.s1 then
		fired.s1=true
		self:cue("chime")
		if list[1]and list[1].mine then self:cue("coo")end
	end
	if times[2]and now>=times[2]and not fired.s2 then
		fired.s2=true
		self:rail(require(Shared.UICopy).get("wish.rail"))
		self:cue("shimmer")
	end
	local s3=times[#times]
	if now>=s3 and not fired.s3 then
		fired.s3=true
		if not self:cue("twinkle")then self:cue("twinkleFallback")end
	end
	if now>=s3+Wish.WishShut and not fired.hop then
		fired.hop=true
		if not reduced and list[1]and list[1].mine then self:tick()end
	end
end
function Wish:destroy()
	self:release()
	self.night=nil
	self.destroyed=true
end
return Wish
