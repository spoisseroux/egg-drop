local PetFocusKey=require(script.Parent.PetFocusKey)
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local PetFocusUI = require(script.Parent.PetFocusUI)
local MovementLock = require(script.Parent.MovementLock)
local FocusTransition=require(script.Parent.FocusTransition)
local FocusCharacterVisibility=require(script.Parent.FocusCharacterVisibility)
local PetAffection=require(script.Parent.PetAffection)
local PetCuddleUI=require(script.Parent.PetCuddleUI)
local PetCuddle=require(ReplicatedStorage.Shared.PetCuddle)
local HollowAmbience=require(script.Parent.HollowAmbience)
-- The coo clock's daylight; garden hour E: through PetFace.moodDaylight, so pets keep the day coo wait at the hour's night.
local function CooDaylight()return require(script.Parent.PetFace).moodDaylight(require(script.Parent.HollowClock).daylight())end

local PetFactory=require(script.Parent.PetFactory)
local GardenClient=require(script.Parent.GardenClient)
local ParkClient=require(script.Parent.ParkClient)
local GardenActivity=require(ReplicatedStorage.Shared.GardenActivity)
local RoomCompanions = require(script.Parent.RoomCompanions)
local PetFollow = require(script.Parent.PetFollow)
local PetGreetingShot = require(script.Parent.PetGreetingShot)
local PetPrestige = require(script.Parent.PetPrestige)
local PetReactions = require(script.Parent.PetReactions)
local PetRigBounds=require(script.Parent.PetRigBounds)
local PetClickTarget=require(script.Parent.PetClickTarget)
-- Beta 49 note 4: the world takes no clicks while the Pocket Deck is up or on its way (the "deck" reason is held here).
local WorldInput=require(script.Parent.WorldInput)
local Art = require(script.Parent.DeckArt)
local DeckTransition = require(script.Parent.DeckTransition)
local Config = require(ReplicatedStorage.Shared.BoardConfig)
local Pets = require(ReplicatedStorage.Shared.PetCatalog)
-- Overnight 2026-11-14: slice E (any supported pet has a charm) and slice F (bond pips,
-- the level-up flourish and tricks 1-2).
local HueCatalog=require(ReplicatedStorage.Shared.HueCatalog)
local BondPips=require(script.Parent.BondPips)
local BondCatalog=require(ReplicatedStorage.Shared.BondCatalog)
local Levels=require(ReplicatedStorage.Shared.Levels)
local StatCatalog=require(ReplicatedStorage.Shared.StatCatalog)
local WorldFeel=require(ReplicatedStorage.Shared.WorldFeel) -- beta 14 W4: the arrival camera (off: as before)
local function statKey(stat)return if stat then stat.id..":"..stat.level else nil end -- the focus card's stat chip (beta 12 U2)
local NameText=require(script.Parent.PetNameText)
local PetIdleBeats=require(script.Parent.PetIdleBeats)

local Room = {}
Room.__index = Room

local function createPet(parent,origin,pet,masteryMask,rank,legacy,appearance,options)
	return PetFactory.create(parent,origin,pet,masteryMask,rank,legacy,appearance,options)
end

local function frame(parent, name, size, position, color, z)
	local node = Instance.new("Frame")
	node.Name = name
	node.Size = size
	node.Position = position
	node.BackgroundColor3 = color
	node.BorderSizePixel = 0
	node.ZIndex = z
	node.Parent = parent
	return node
end

local function button(parent, name, title, position, tint)
	local node = Instance.new("TextButton")
	node.Name = name
	node.Size = UDim2.new(0.5, -4, 0, 44)
	node.Position = position
	node.BackgroundColor3 = tint
	node.BorderSizePixel = 0
	node.Text = title
	node.TextColor3 = if tint == Art.Cyan then Art.Ink else Art.Silver
	node.Font = Enum.Font.GothamMedium
	node.TextSize = 14
	node.ZIndex = 9
	node.Parent = parent
	Art.button(node, 6)
	Art.fitText(node, 14, 10, 5)
	return node
end

local function tween(object, seconds, properties)
	local motion = TweenService:Create(object, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), properties)
	motion:Play()
	return motion
end

-- QA v2 R2.6: the Menu + Deck dock never sits top right, where Roblox's player list and
-- top bar cover it on PC. Pure: the dock's Position (AnchorPoint 1,1) inside a gui of
-- `height` px. Touch: just above the jump button (`jumpClear` = px from the gui's bottom
-- to the jump button's top; nil = Roblox's default layout for that screen). Otherwise
-- the lower-right corner. Integer offsets; the dock always stays on screen.
Room.DockHeight = 48
function Room.dockPlacement(width, height, touch, jumpClear)
	local bottom = 16
	if touch then
		local clear = jumpClear
		if type(clear) ~= "number" or clear <= 0 then clear = if math.min(width, height) <= 500 then 90 else 140 end
		bottom = math.floor(clear) + 12
	end
	bottom = math.max(8, math.min(bottom, math.floor(height) - Room.DockHeight - 8))
	return UDim2.new(1, if touch then -12 else -16, 1, -bottom)
end

-- The touch jump button's top, measured from the bottom of `host` (nil when hidden).
local function jumpClearance(host)
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local touchGui = playerGui and playerGui:FindFirstChild("TouchGui")
	local jump = touchGui and touchGui.Enabled and touchGui:FindFirstChild("JumpButton", true)
	if not jump or not jump:IsA("GuiObject") or not jump.Visible or jump.AbsoluteSize.Y <= 0 then return nil end
	return host.AbsolutePosition.Y + host.AbsoluteSize.Y - jump.AbsolutePosition.Y
end

-- Does the dock sit over the jump button (a touch player)? And that button's clearance, when it shows.
function Room.dockOnTouch(host)
	local clear = jumpClearance(host)
	return clear ~= nil or UserInputService:GetLastInputType() == Enum.UserInputType.Touch
		or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled), clear
end

function Room:placeDock()
	local host = self.controls.Parent
	if not host or self.destroyed then return end
	local size = host.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then return end
	local touch, clear = Room.dockOnTouch(host)
	local position = Room.dockPlacement(size.X, size.Y, touch, clear)
	if self.controls.Position ~= position then self.controls.Position = position end
end

function Room.new(gui, board, progress, audio, onReturn, onCustomize, onCollection, overlayOpen, reduceEffects, onEggs)
	-- Two separate passive-backed circles keep the same named action targets.
	local controls = frame(gui, "LoungeControls", UDim2.fromOffset(104, 48), Room.dockPlacement(800, 600, false), Art.Surface, 8)
	controls.AnchorPoint = Vector2.new(1, 1)
	controls.Visible = false
	controls.BackgroundTransparency=1
	local menu = button(controls, "Menu", "Menu", UDim2.fromOffset(0, 0), Art.Raised)
	local leave = button(controls, "OpenHandheld", "Deck", UDim2.fromOffset(56, 0), Art.Cyan)
	menu.Size, leave.Size = UDim2.fromOffset(48,48),UDim2.fromOffset(48,48)
	Art.dockCircle(menu,"menu");Art.dockCircle(leave,"deck")
	-- Beta 14 B1: the dock keys press on the round-key spring where springs can run (Kit.FaceOn: the beta place and
	-- Studio). The glyph scales, never the button (its hit rect and focus stay put); live keeps the tree as it was.
	do
		local okKit,Kit=pcall(require,script.Parent.DeckKit)
		if okKit and type(Kit)=="table"and Kit.FaceOn and Kit.pressScale and Kit.PressScale then
			for _,key in ipairs({menu,leave})do
				local glyph=key:FindFirstChild("DockGlyph")
				if glyph then
					local down=false
					local function press(on)
						if on==down then return end
						down=on;Kit.pressScale(glyph,on,Kit.PressScale.round)
					end
					key.MouseButton1Down:Connect(function()press(true)end)
					key.MouseButton1Up:Connect(function()press(false)end)
					key.MouseLeave:Connect(function()press(false)end)
				end
			end
		end
	end
	menu.BackgroundTransparency,leave.BackgroundTransparency=Art.dockTransparency(GuiService.PreferredTransparency),Art.dockTransparency(GuiService.PreferredTransparency)
	-- Retain these handles for the welcome guide and old controller restoration.
	local heading = Art.text(controls, "Heading", "Sprout Hollow", UDim2.fromOffset(0, 0), UDim2.fromOffset(1, 1), Art.Silver, 12)
	local welcome = Art.text(controls, "FirstVisit", "", UDim2.fromOffset(0, 0), UDim2.fromOffset(1, 1), Art.Muted, 11)
	local greet = button(controls, "GreetPet", "Say hi", UDim2.fromOffset(0, 0), Art.Raised)
	heading.Visible, welcome.Visible, greet.Visible = false, false, false
	local self = setmetatable({
		board = board, progress = progress, controls = controls, heading = heading,
		welcome = welcome, greetButton = greet, menuButton = menu,
		transition = DeckTransition.new(gui, board:FindFirstChild("Tray",true), audio, reduceEffects), audio = audio,
		mode = "Board", target = "Board", lastSwitchAt = -math.huge,
		shownPet = Pets[1], menuOpen = false, overlayOpen = overlayOpen,
		companions = RoomCompanions.new(progress.Parent, createPet, reduceEffects),
		reduceEffects = reduceEffects, connections = {},
	}, Room)
	self.garden=GardenClient.new(progress.Parent)
 -- Coos speak through AmbientAudio's mood cues when the client entry created it first.
 self.coos=require(script.Parent.PetCooScheduler).new(audio,{voice=require(script.Parent.AmbientAudio).shared})
	self.focusTransition=FocusTransition.new(gui,reduceEffects)
	-- QA v2 R2.3: the roam camera stays in front of the island's (invisible) collision.
	self.cameraClamp=require(script.Parent.CameraClamp).new({run=RunService,
		active=function()return not self.destroyed and self.mode=="Room"and not self.focusing and not self.dashHeld end,
		world=function()return workspace:FindFirstChild("EggDropLounge")end,
		-- garden slice G1 (Alive `petcam`): the pet-weighted camera's move, inside the clamp's step (nil: none)
		offset=function(dt,cframe,focus)return self.petCamera and self.petCamera:offset(dt,cframe,focus)end})
	self:garden1Start(gui,controls,progress,audio)
	-- Slice G2 (PLAN-G2-M1-R1 G2 rows 5, 6; Alive `grow`, snapshot-driven): my pet held at its celebrated stage until its
	-- moment, the moment, its card (GrowClient). Nothing in the snapshot or the token (off): it draws and sends nothing.
	do
		local okGrow,grow=pcall(function()return require(script.Parent.GrowClient).new(self,{gui=function()return gui.Parent end})end)
		if okGrow then self.grow=grow else warn("[Grow] "..tostring(grow))end
	end
	-- Retention slice 9 (Onboard `awayfinds`, snapshot-driven): the away find's leaf bundle, carried, dropped and opened
	-- (AwayClient). No public.away (off): nothing drawn or sent.
	do
		local okAway,away=pcall(function()return require(script.Parent.AwayClient).new(self)end)
		if okAway then self.away=away else warn("[Away] "..tostring(away))end
	end
	-- Retention slice 8 (PingClient; snapshot-driven): the ping ask after a tuck, the zone report, a tapped ping's way to
	-- the nest. No public.ping (the switch off or no strings): nothing drawn, sent or asked of Roblox.
	do
		local okPing,ping=pcall(function()return require(script.Parent.PingClient).new(self)end)
		if okPing then self.ping=ping else warn("[Ping] "..tostring(ping))end
	end
	-- Batch 2 lane A (PotClient; snapshot-driven): the sprout pot beside the nest. No public.pot (the switch off or not
	-- graduated): nothing drawn, sent or listened to.
	do
		local okPot,pot=pcall(function()return require(script.Parent.PotClient).new(self)end)
		if okPot then self.pot=pot else warn("[Pot] "..tostring(pot))end
	end
	-- Slice M1 (PLAN-G2-M1-R1 M1; Alive `moments`): the cute moments on my pet and the camera's moment and sit leans
	-- (MomentsClient; PetCamera reads lean()). Off: one cached read a frame, nothing drawn, sent or listened to.
	do
		local okMoments,moments=pcall(function()return require(script.Parent.MomentsClient).new(self)end)
		if okMoments then self.moments=moments else warn("[Moments] "..tostring(moments))end
		if self.petCamera then self.petCamera.deps.lean=function()if self.moments then return self.moments:lean()end;return nil end end
	end
 self.companions.garden=self.garden
 -- Pet Park (K3): nil unless FeatureFlags.Park; companions drive their pets through it too.
 self.park=ParkClient.new({garden=self.garden,reduced=reduceEffects})
 self.companions.park=self.park
 -- QA v685 R6: inspect and greet a visitor's pet (read-only card; PetInspect.lua).
 self.inspect=require(script.Parent.PetInspect).new({companions=self.companions,garden=self.garden,reduce=reduceEffects,parent=gui.Parent,
  ownPet=function()return self.pet end,
  ownTap=function(x,y)return self.moments~=nil and self.moments:ownTap(x,y)end, -- slice M1: the helmet, a hiccup bubble
  -- retention slice 13a: "Switch pal" on my other pal's card opens the Pets page (CompanionsHub.openPets: init's openHub)
  openPets=function()
   return require(script.Parent.CompanionsHub).openPets()
  end,
  racing=function(userId)return type(userId)=="number"and self.dash~=nil and self.dash:racing(userId)==true end,
  canOpen=function()
   return not self.destroyed and self.mode=="Room"and self.target=="Room"and not self.focusing and not self.busy and not self.focusTransitioning
    and not self.menuOpen and not self.overlayOpen()and(self.canRoam==nil or self.canRoam()==true)
  end})
 -- Garden guests (slice V1, SLICE-V1-PLAN row 9): RoomView owns GuestClient; the inspect card reads it for a guest's card.
 do
  local okGuests,guests=pcall(function()
   return require(script.Parent.GuestClient).new({createPet=createPet,reduce=reduceEffects,companions=self.companions,ownPet=function()return self.pet end,
    -- retention slice 13a (Alive `guestmine`): the pals with me, and a pal's published look on my board
    withMe=function()
     local out={}
     local companion=self.progress:GetAttribute("CompanionId")
     if type(companion)=="string"then table.insert(out,companion)end
     local shown=self.shownPet and self.shownPet.id
     if type(shown)=="string"and shown~=companion then table.insert(out,shown)end
     return out
    end,
    lookOf=function(petId)return self.garden:appearance(self.progress,petId)end})
  end)
  if okGuests then self.guests=guests;self.inspect.guests=guests else warn("[Guests] "..tostring(guests))end
 end
 -- Batch 2 lane A (pet slots part A): CompanionsHub's "In the garden" chip asks which of my pals a guest wears now.
 pcall(function()require(script.Parent.CompanionsHub).guestShown=function(petId)
  if not self.guests or self.destroyed then return false end
  for _,entry in ipairs(self.guests:entriesList())do if entry.mine and entry.mine.petId==petId then return true end end
  return false
 end end)
 pcall(function()require(script.Parent.CompanionsHub).palAudio=function()return if self.destroyed then nil else self.audio end end)
	self.ambience=HollowAmbience.new()
 self.affection=PetAffection.new(workspace,function(index)
  if self.petContactActive and self:contactEligible(self.contactContext)then self.audio:play(self.shownPet.cue,if index%2==0 then .96 else 1.06,.26)end
 end)
	self.focusUI = PetFocusUI.new(gui, {
		-- pet2 (ONBOARDING-V3-BRIEF 4): the pet waves and the camera eases out over 0.3 s first (Room:cuddleExit).
		-- Returns false when the close was refused (the camera mid-transition): the first visit's auto close tries again.
		back = function()
			if not self.focusing then return nil end
			if self.focusUI and self.focusUI.cuddleOn then
				if self.cuddleLeaving or self.focusExiting then return true end -- already on its way out
				return self:cuddleExit()
			end
			return self:useRoomCamera(false)
		end,
		-- pet2's sounds, Reduced Motion and the Affection hearts it quiets (PetCuddleUI; unused while the switch is off).
		-- first / firstDone: the onboarding fun pass's first petting visit (BearNeeds:firstCuddle, set by init).
		cuddle={audio=audio,reduced=function()return reduceEffects()==true end,affection=function()return self.affection end,
			first=function()return self.cuddleFirstVisit==true end,
			firstDone=function()if self.cuddleFirstDone then pcall(self.cuddleFirstDone)end end,
			-- retention slice 3 (Onboard `petfirst`, set by init): the first touch pays, its gold plate, the save's answer
			instant=function()return self.cuddleInstant==true end,
			hello=function()if self.cuddleHello then pcall(self.cuddleHello)end end,
			paid=function()local ok,paid=pcall(function()return self.cuddlePaid~=nil and self.cuddlePaid()end);return ok and paid==true end,
			-- retention slice 5 (Onboard `handoff`, read once in focusPet): the close after the plate
			handoff=function()return self.cuddleHandoff==true end},
		greet = function()return self:reactPet(false)end,
		pet = function()return self:reactPet(true)end,
		petContact=function(active)return self:setPetContact(active)end,
		charmToggle=function(visible)return self:setCharmVisible(visible)end,
		-- v2 S3: the Stats button (and Y) leaves focus and opens the stats panel.
		stats=function()return self.openStats~=nil and self.openStats({from="focus"})==true end,
		-- Paint, Shine, Dress: the Dress up button (DressUpButton); init sets openDressUp, which checks the switch.
		dressUp=function()return self.openDressUp~=nil and self.openDressUp()==true end,
		-- v2 Stat Snacks (SnackHost sets snackModel / snackFeed / snackCarry on this view).
		snackModel=function()return if self.snackModel then self.snackModel()else {pouch={}}end,
		snackFeed=function(snackId,onBusy)return self.snackFeed~=nil and self.snackFeed(snackId,onBusy)==true end,
		snackCarry=function(kind,group)if self.snackCarry then self.snackCarry(kind,group)end end,
		canOwnInput = function() return not self.busy and not self.overlayOpen() end,
		canReact = function()
			return self.focusing and not self.focusTransitioning and self.mode == "Room" and not self.busy and not self.overlayOpen()
				and not GuiService.MenuIsOpen and not UserInputService:GetFocusedTextBox()
		end,
	})
	self.care=require(script.Parent.GardenCareClient).new(self,gui)
	self.careArms=require(script.Parent.AvatarCarePose).new()
	local function watch(signal, callback)
		local connection = signal:Connect(callback)
		table.insert(self.connections, connection)
		return connection
	end
	watch(RunService.PreAnimation,function()if self.careArms then self.careArms:restore()end end)
	watch(RunService.PreSimulation,function()
		if not self.careArms then return end
		local pose=require(script.Parent.PetCarePose)
		if self.pet and self.pet.careState=="Carried"then self.careArms:hold(Players.LocalPlayer.Character,pose.targets(self.pet))end
		for _,entry in pairs(self.companions.active)do if entry.visual.careState=="Carried"and entry.root then self.careArms:hold(entry.root.Parent,pose.targets(entry.visual))end end
	end)
	watch(progress:GetAttributeChangedSignal("PetAppearance"),function()self:refreshPetAppearance()end)
 watch(progress:GetAttributeChangedSignal("PetAppearanceRevision"),function()self:refreshPetAppearance()end)
	local appearanceRemote=ReplicatedStorage.Remotes:FindFirstChild("PetAppearanceResult")
	if appearanceRemote then watch(appearanceRemote.OnClientEvent,function(packet)
		local pending=self.charmPending
		if type(packet)=="table"and type(packet.lastSeq)=="number"then self.charmSeq=math.max(self.charmSeq or 0,packet.lastSeq)end
		if pending and type(packet)=="table"and packet.petId==pending.petId and packet.seq==pending.seq and packet.status~="Applied"then
			self.charmPending=nil;self:refreshPetAppearance()
		end
	end)end
	watch(GuiService:GetPropertyChangedSignal("PreferredTransparency"),function()
		menu.BackgroundTransparency,leave.BackgroundTransparency=Art.dockTransparency(GuiService.PreferredTransparency),Art.dockTransparency(GuiService.PreferredTransparency)
	end)
	-- QA v2 R2.6: re-place the dock when the screen or the input device changes.
	watch(gui:GetPropertyChangedSignal("AbsoluteSize"), function() self:placeDock() end)
	watch(UserInputService.LastInputTypeChanged, function() self:placeDock() end)
	self:placeDock()
	menu.Activated:Connect(function()
		if self.mode == "Room" and not self.busy and not self.focusing and not overlayOpen() then
			if self.onOpenMenu then self.onOpenMenu() else onCollection() end
		end
	end)
	greet.Activated:Connect(function() self:interactPet(true) end)
	leave.Activated:Connect(function()
		if not self.busy and not overlayOpen() then self:requestSwitch(onReturn) end
	end)
	watch(Players.LocalPlayer.CharacterRemoving,function(character)if self.focusing then self:useRoomCamera(false)end;self.removingCharacter=character;self.returnRoamShot=nil;if self.focusUI then self.focusUI:cancelPointer()end;self:setPetContact(false);if self.stations then self.stations:refresh()end end)
	watch(Players.LocalPlayer.CharacterAdded, function(character)
		-- Cancel against the old character immediately; waiting for Humanoid must not retain a lock.
		self.removingCharacter=nil
		self.returnRoamShot=nil
		self.transition:hide()
		self:releaseFocusMovement()
		if self.focusing then self:useRoomCamera(false) end
		local humanoid = character:WaitForChild("Humanoid", 5)
		if self.mode == "Room" and humanoid and Players.LocalPlayer.Character == character then
			self.followState = nil
			task.defer(function()
				if self.mode == "Room" and Players.LocalPlayer.Character == character then self:useRoomCamera(false) end
			end)
		end
	end)
	watch(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
        if self.focusKey then self.focusKey:disable()end
		self.returnRoamShot=nil
		if self.mode == "Room" then self:useRoomCamera(false) end
	end)
	watch(RunService.RenderStepped, function(dt)
        local serverNow=workspace:GetServerTimeNow()
  if self.ambience then
   self.ambience:step(dt,workspace.CurrentCamera,self.mode=="Room"and self.target=="Room"and not self.busy and not self.menuOpen and not self.overlayOpen()and not self.arrivalPlacementPending and not self.removingCharacter and not GuiService.MenuIsOpen and not UserInputService:GetFocusedTextBox(),self.reduceEffects())
  end
		self:retryArrivalPlacement()
		self:updateControls()
        if self.focusing and not self.focusExiting and(self.focusUI.windowActive==false or GuiService.MenuIsOpen or self.overlayOpen()or self.menuOpen or self.target~="Room")then self:useRoomCamera(false)end
		local gardenFocus=self.focusing and self.mode=="Room"and not self.busy and not self.overlayOpen()and not GuiService.MenuIsOpen and not UserInputService:GetFocusedTextBox()and self.focusUI.windowActive~=false
		if self.pet and gardenFocus then self.garden:focus(true,self.shownPet.id)else self.garden:focus(false)end
		self.garden:step(dt)
		if self.care then self.care:step()end
		if self.dash then self.dash:step(dt,serverNow)end -- Garden Dash (DashClient); nil unless it is on

		if self.pet then
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            self.pet.personalPlayEnabled=self.mode=="Room"and self.target=="Room"and not self.busy and not self.focusing and not self.focusTransitioning and not self.menuOpen and not self.overlayOpen()and not GuiService.MenuIsOpen and not self.arrivalPlacementPending and not self.removingCharacter and self.focusUI.windowActive~=false and root~=nil and humanoid~=nil and humanoid.Health>0
			if self.focusing and not self.focusTransitioning then
				local shot = self.greetingCamera
				if not root or not humanoid or humanoid.Health <= 0 or not shot or shot.root ~= root
					or shot.camera ~= workspace.CurrentCamera then self:useRoomCamera(false)
				else self:reframeFocus()end
			end
			local reduced=self.reduceEffects()
			self.pet.reducedEffects=reduced
			-- Beta 14 D2: the garden actor this frame's activity drew (LifePet's snack layers on it; nil drops it).
			local lifeActor=nil
			if self.dash and self.dash:drive(self.pet,Players.LocalPlayer.UserId,dt,reduced)then self.followState=nil
			elseif root and character~=self.removingCharacter and humanoid and humanoid.Health>0 and not self.focusing and not self.busy and not self.arrivalPlacementPending then
				local actor=self.garden:renderActor(Players.LocalPlayer.UserId,self.shownPet.id,character)
                self.pet.personalPlayEnabled=self.pet.personalPlayEnabled and actor~=nil and actor.mode=="Room"
                self.pet.personalActorIdentity=actor and(tostring(actor.characterId)..":"..tostring(actor.petGeneration))or nil
                require(script.Parent.PersonalToyOpportunity).apply(self.pet,actor,serverNow)
				-- (ParkClient exists whenever the Park flag is on and runs PetFollow.activity first: the actor is drawn here too;
				-- STUDIO-CHECK-R5 R6: without it LifePet never saw an actor. LifePet steps aside while a park pose holds the pet.)
				if actor and self.park then self.followState=self.park:drive(self.pet,actor,serverNow,dt,self.followState,reduced);lifeActor=actor
				elseif actor then self.followState=PetFollow.activity(self.pet,actor,serverNow,dt,self.followState,reduced);lifeActor=actor
				else self.followState = PetFollow.step(self.pet, root, dt, self.followState,reduced)end
			else self.followState=nil;PetFollow.rest(self.pet)end
			self.ownActor=lifeActor -- G1: the come's landing watch and the pet scale's wait read it
			-- Beta 14 D2 (LifePet, Alive `snack`; nil off the beta): my pet's Dewdrop snack on top of the server's path.
			if self.lifePetDrive then self.lifePetDrive(self.pet,lifeActor,serverNow,dt)end
			if self.focusing and self.reduceEffects() and self.cameraTween then
				self:cancelCameraTween()
				if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = PetGreetingShot.Fov end
			end
			self.pet.cosmeticSeed=Players.LocalPlayer.UserId
            -- Idle beats run only on the owner's garden pet; a wave needs the owner
            -- standing still (1 s+) within 6 studs.
            local still=root~=nil and root.AssemblyLinearVelocity.Magnitude<.6
            if still then self.ownerStillSince=self.ownerStillSince or serverNow else self.ownerStillSince=nil end
            self.pet.idleBeatsEnabled=self.mode=="Room"and not self.focusing and not self.dashHeld
            self.pet.ownerNearStill=still and serverNow-self.ownerStillSince>=1 and(root.Position-self.pet.origin).Magnitude<=6
            -- FEEL-ALIVE B2/B3: look-at-owner and the owner-still sit (8 studs, 6 s).
            self.pet.ownerPosition=root and root.Position or nil;self.pet.ownerMoving=not still
            -- G1 `come` (on, and the save's first petting saved): the server walks my pet to my feet and sits it there
            -- (comeSit), so the in-place sit is off for it; a fresh save keeps today's sit
            local comeSits=self.petCome~=nil and self.petCome:active()
            self.pet.ownerStillNearFor=if still and not comeSits and(root.Position-self.pet.origin).Magnitude<=8 then serverNow-self.ownerStillSince else 0
            self:bondTricks(reduced) -- slice F: Hello, the quicker sit and the routines
            if self.pet.idleBeat and self.pet.idleBeat.kind then self.pet.poseDirty=true end
            self.pet.cosmeticTime=serverNow
            -- Close-up petting (boop squash, fast wag, the 1 s pose change) renders every
            -- frame instead of the 15 Hz pose cadence. One focused pet only.
            if self.pet.petting or(self.pet.boopAt and os.clock()-self.pet.boopAt<.25)then self.pet.poseDirty=true end
            -- R6: a visitor said hello to this pet (the board carries the accepted wave).
            self.pet.hello=require(script.Parent.PetHelloPose).read(self.progress)
            if self.pet.hello and serverNow-self.pet.hello.at<1.3 then self.pet.poseDirty=true end
            self.pet:update(dt)
            -- Beta 14 D2: the nibble's head dip on this frame's pose (LifePet; nil off the beta).
            if self.lifePetPose then self.lifePetPose(self.pet,dt)end
			self.pet.focused=self.focusing==true
			PetPrestige.update(self.pet, dt, self.reduceEffects())
			if self.petTarget and self.petTarget.pet == self.pet then PetClickTarget.sync(self.petTarget) end
		end
		if self.mode=="Room"then self.companions:update(dt,serverNow)end
		if self.guests then self.guests:step(dt,serverNow,self.mode=="Room")end -- slice V1: guests (off: nothing drawn)
		if self.mode=="Room"then self:visitorBeats()end
		-- v2 Stat Snacks: eating poses on top of this frame's pet poses.
		if self.snackStep then self.snackStep(dt)end
		if self.inspect then self.inspect:step(dt,serverNow)end
		-- v2 pet names (Spencer 2026-11-20): no floating name tags in the garden. The pet's name
		-- shows on the petting card (here) and on inspect cards; re-read it a few times a second.
		self.nameClock=(self.nameClock or 0)-dt
		if self.nameClock<=0 then
			self.nameClock=.25
			if self:shownName()~=self.bondNameShown or self:heartLevel()~=self.heartShown
				or(self.heartShown and statKey(self:topStat())~=self.statShown)then self:syncBond(false)end
		end
		if self.park then
			local character=Players.LocalPlayer.Character;local root=character and character:FindFirstChild("HumanoidRootPart")
			local camera=workspace.CurrentCamera
			local context=self.parkContext or {};self.parkContext=context -- reused, no table per frame
			context.camera,context.ownerPosition,context.ownPet=camera and camera.CFrame,root and root.Position,self.pet
			context.dockPosition=self.controls.Position
			context.active=self.mode=="Room"and self.target=="Room"and not self.busy and not self.focusing and not self.menuOpen and not self.overlayOpen()and not GuiService.MenuIsOpen
			self.park:step(serverNow,context)
		end
  if self.coos then
   local root=Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
   local humanoid=Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
   self.coos:step(serverNow,{enabled=self.mode=="Room"and self.target=="Room"and not self.busy and not self.focusing and not self.focusTransitioning and not self.menuOpen and not self.overlayOpen()and not self.arrivalPlacementPending and not self.removingCharacter and self.focusUI.windowActive~=false and not GuiService.MenuIsOpen and not UserInputService:GetFocusedTextBox()and humanoid~=nil and humanoid.Health>0,listener=root and root.Position,identity=root,camera=workspace.CurrentCamera,daylight=CooDaylight()},self.pet,self:visitors())
  end
		if not self.focusKey then self.focusKey=PetFocusKey.new()end
        self.focusKey:update(workspace.CurrentCamera,self.pet,gardenFocus)
		if self.focusUI then self.focusUI:update(workspace.CurrentCamera, self.pet, self.petPrompt and self.petPrompt.Enabled) end
  self:updatePetContact(dt)
  self:garden1Step(dt)
	end)
	for _, attribute in ipairs({ "MasteryRanks", "MasteryMask" }) do
		watch(progress:GetAttributeChangedSignal(attribute), function()
			if self.mode == "Room" and self.pet then self:showPet(self.shownPet) end
		end)
	end
	watch(gui.Destroying, function() self:destroy() end)
	return self
end

-- ── Garden slice G1 (artifacts/qa-2026-12-09/SLICE-G1-PLAN.md): the heart over my pet (`mine`), the whistle and the
-- landing (`come`), the pet-weighted camera (`petcam`), and the pet size knob's rebuild (PetScale). Each switch off: the
-- module draws nothing and the camera is untouched. Built here, never in init.client (its register limit).
function Room:garden1Start(gui,controls,progress,audio)
	local function alive(feature)
		local ok,on=pcall(function()return require(ReplicatedStorage.Shared.Alive).on(feature)end)
		return ok and on==true
	end
	local function ownRoot()
		local character=Players.LocalPlayer.Character
		return character and character:FindFirstChild("HumanoidRootPart")
	end
	self.petCamera=require(script.Parent.PetCamera).new({on=function()return alive("petcam")end,
		pet=function()return self.pet and self.pet.origin end,
		player=function()local root=ownRoot();return root and root.Position end,
		reduced=function()return self.reduceEffects()==true end})
	local okMarker,marker=pcall(function()
		return require(script.Parent.PetMineMarker).new({on=function()return alive("mine")end,pet=function()return self.pet end,
			reduced=function()return self.reduceEffects()==true end,image=PetAffection.BondHeartImage,
			color=function(pet)return PetAffection.bondColor(pet.secondaryColor)end,
			bubble=function()return self:needBubbleShown()end,
			blocked=function()return self:garden1Blocked()end,
			others=function()
				local out={}
				for _,entry in pairs(self:visitors())do if entry.visual and entry.visual.origin then table.insert(out,entry.visual.origin)end end
				return out
			end})
	end)
	if okMarker then self.mineMarker=marker else warn("[Mine] "..tostring(marker))end
	local okCome,come=pcall(function()
		return require(script.Parent.PetCome).new({controls=controls,gui=gui,progress=progress,audio=audio,
			cue=function()return self.shownPet and self.shownPet.cue end,pet=function()return self.pet end,
			actor=function()return self.ownActor end,reduced=function()return self.reduceEffects()==true end,
			image=PetAffection.BondHeartImage,color=function(pet)return PetAffection.bondColor(pet.secondaryColor)end,
			onCall=function()if self.mineMarker then self.mineMarker:pop()end end,
			roam=function()return self.controls.Visible==true and not self.dashHeld and not self.focusing end})
	end)
	if okCome then self.petCome=come else warn("[Come] "..tostring(come))end
	local okScale,PetScale=pcall(function()return require(ReplicatedStorage.Shared.PetScale)end)
	if okScale then table.insert(self.connections,PetScale.changed():Connect(function()self.petScaleDirty=true end))end
end
-- G1: is my pet owned by something the heart steps aside for (held, focus, the dash, the deck)?
function Room:garden1Blocked()
	local pet=self.pet
	return pet==nil or self.mode~="Room"or self.target~="Room"or self.focusing==true or self.focusTransitioning==true
		or self.dashHeld~=nil or pet.careState=="Carried"or pet.careState=="Docked"or pet.petting==true
end
-- G1: is a need bubble (NeedBubble's billboard) showing? Read a few times a second.
function Room:needBubbleShown()
	local now=os.clock()
	if self.bubbleReadAt and now-self.bubbleReadAt<.2 then return self.bubbleShown==true end
	self.bubbleReadAt=now
	local shown=false
	local playerGui=Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui then
		for _,child in ipairs(playerGui:GetChildren())do
			if child.Name=="EggDropNeedBubble"and child:IsA("BillboardGui")and child.Enabled then shown=true;break end
		end
	end
	self.bubbleShown=shown
	return shown
end
-- G1 `petcam` (beta and Studio only): each character starts the roam camera at PetCamera.StartZoom, once, in the
-- garden roam on the Custom camera (render review 9). Live never runs it.
function Room:garden1Zoom()
	local character=Players.LocalPlayer.Character
	if not character or self.zoomedCharacter==character or not self.petCamera then return end
	local on=self.petCamera.deps.on
	if not(on and on()==true)then return end -- the switch first: off (live) reads nothing more
	local Cam=require(script.Parent.PetCamera)
	local camera=workspace.CurrentCamera
	if self:garden1Blocked()or self.busy or not camera or camera.CameraType~=Enum.CameraType.Custom then return end
	if not character:FindFirstChild("HumanoidRootPart")or not Cam.zoomPlace()then return end
	self.zoomedCharacter=character
	task.spawn(function()pcall(Cam.startZoom,Players.LocalPlayer)end)
end
-- G1: every rendered frame, after the pets.
function Room:garden1Step(dt)
	self:garden1Zoom()
	if self.mineMarker then self.mineMarker:step(dt)end
	if self.petCome then self.petCome:step(dt,workspace.CurrentCamera)end
	-- PetScale changed: my pet is rebuilt at the new size once nothing holds it (focus, care, the dash, the deck, a park)
	if self.petScaleDirty and self.pet then
		local actor=self.ownActor
		local held=self:garden1Blocked()or self.busy or(actor~=nil and(actor.parkId~=nil or actor.care~=nil))
		if not held then
			self.petScaleDirty=nil
			-- Slice G2 (G2 row 5): against the knob times the stage drawn (Shared.GrowStages.world; no stage: the knob alone)
			local okScale,scale=pcall(function()return require(ReplicatedStorage.Shared.GrowStages).world(PetFactory.worldScale(),self.pet.growStage)end)
			if okScale and type(scale)=="number"and math.abs((self.pet.worldScale or .72)-scale)>1e-3 then self:showPet(self.shownPet)end
		end
	elseif self.petScaleDirty and not self.pet then self.petScaleDirty=nil end
	-- Slice G2: the growth moment when it is owed and the garden is free; a changed stage (a day tick, /grow) rebuilds
	if self.grow then
		local okGrow,problem=pcall(self.grow.step,self.grow)
		if not okGrow and not self.growWarned then self.growWarned=true;warn("[Grow] step: "..tostring(problem))end
	end
	-- Retention slice 9: the away find's bundle (no public.away: nothing)
	if self.away then
		local okAway,problem=pcall(self.away.step,self.away)
		if not okAway and not self.awayWarned then self.awayWarned=true;warn("[Away] step: "..tostring(problem))end
	end
	-- Retention slice 8: the ping ask (no public.ping: one cached read)
	if self.ping then
		local okPing,problem=pcall(self.ping.step,self.ping)
		if not okPing and not self.pingWarned then self.pingWarned=true;warn("[Ping] step: "..tostring(problem))end
	end
	-- Batch 2 lane A: the sprout pot (no public.pot: nothing)
	if self.pot then
		local okPot,problem=pcall(self.pot.step,self.pot)
		if not okPot and not self.potWarned then self.potWarned=true;warn("[Pot] step: "..tostring(problem))end
	end
	-- Slice M1: the cute moments (off: one cached read)
	if self.moments then
		local okMoments,problem=pcall(self.moments.poll,self.moments)
		if not okMoments and not self.momentsWarned then self.momentsWarned=true;warn("[Moments] poll: "..tostring(problem))end
	end
end

-- Slice V1 (SLICE-V1-PLAN row 6): the visitor pets and the drawn garden guests in one list ({visual, board?, root?};
-- a guest has no board). Reused each call; guests are never in companions.active.
function Room:visitors()
 local list=self.visitorList or {};self.visitorList=list
 table.clear(list)
 for _,entry in pairs(self.companions.active)do table.insert(list,entry)end
 if self.guests then for _,entry in ipairs(self.guests:entriesList())do table.insert(list,entry)end end
 return list
end
-- Idle beats on the 4 nearest visitor pets within 40 studs (seeded, local; B2).
Room.VisitorBeats,Room.VisitorBeatRange=4,40
function Room:visitorBeats()
 local character=Players.LocalPlayer.Character;local root=character and character:FindFirstChild("HumanoidRootPart")
 local near={}
 for _,entry in pairs(self:visitors())do
  local v=entry.visual
  if v then
   v.idleBeatsEnabled=false
   if root and(not entry.board or entry.board:GetAttribute("Mode")=="Room")then
    local d=(v.origin-root.Position).Magnitude
    if d<=Room.VisitorBeatRange then table.insert(near,{visual=v,d=d})end
   end
  end
 end
 table.sort(near,function(a,b)return a.d<b.d end)
 for i=1,math.min(Room.VisitorBeats,#near)do
  local v=near[i].visual;v.idleBeatsEnabled=true
  if v.idleBeat and v.idleBeat.kind then v.poseDirty=true end
 end
end
function Room:stationInReach()
	if self.stations~=nil and self.stations:inReach()then return true end
	-- Code review (cliff den): the Garden Dash gate and the Play Den's prompts count too (DashClient / DenClient
	-- :inReach), so the pet's E never wins over them.
	-- Studio pass 2026-12-18: and the Sleepy Nest's tuck (NestClient:inReach), the last onboarding step
	for _,other in ipairs({self.dash,self.den,self.nest})do
		if other~=nil and type(other.inReach)=="function"then
			local ok,near=pcall(other.inReach,other)
			if ok and near==true then return true end
		end
	end
	return false
end

function Room:updateControls()
	if self.stations then self.stations:refresh() end
	local unobscured = self.mode == "Room" and not self.focusing and not self.busy and not self.focusTransitioning
		and not self.menuOpen and not self.overlayOpen() and not GuiService.MenuIsOpen and not UserInputService:GetFocusedTextBox()
	if self.canRoam then unobscured=self.canRoam() end
	-- The touch jump button appears with the character: settle the dock as it shows.
	if unobscured and not self.controls.Visible then self:placeDock() end
	self.controls.Visible = unobscured
	if self.focusUI then self.focusUI:setActive(self.focusing and self.mode == "Room") end
	local held=self.pet and(self.pet.careState=="Carried"or self.pet.careState=="Docked")
	if self.petPrompt then self.petPrompt.Enabled = unobscured and not held and not self:stationInReach() end
	-- The click/tap box around the whole pet reaches further than the prompt. Beta (44) note 18: a click on the pet
	-- is unmistakable, so a station in reach no longer turns it off (only the E prompt competes with the stations).
	if self.petClick then self.petClick.MaxActivationDistance = if unobscured and not held then PetClickTarget.Reach else 0 end
end

-- Beta (44) note 18: the first gate that refuses the pet now, by name (nil: none). `direct`: the pointer is on the pet
-- (a click, a tap, the Pet button), which a station in reach never blocks.
function Room:petClickGate(direct)
	if GuiService.MenuIsOpen then return "CoreMenu" end
	if UserInputService:GetFocusedTextBox() then return "TextBox" end
	if not self.focusing and self.canRoam and not self.canRoam() then
		local ok,why=pcall(function()return self.roamBlock and self.roamBlock()end)
		return "CantRoam"..(if ok and type(why)=="string"then ":"..why else "")
	end
	if self.mode ~= "Room" then return "Mode" end
	if self.busy then return "Busy" end
	if self.overlayOpen() then return "Overlay" end
	if self.menuOpen then return "Menu" end
	if not self.pet then return "NoPet" end
	if not self.focusing and not direct and self:stationInReach() then return "Station" end
	if self.moments and self.moments:capturesTap() then return "Moment" end -- slice M1: the helmet's tap knocks it off
	return nil
end
-- Studio only: the player's PetClickRefused attribute names the last gate that refused the pet (nil once it opened).
function Room:notePetRefused(gate)
	if not RunService:IsStudio() then return end
	local player=Players.LocalPlayer
	if player then pcall(player.SetAttribute,player,"PetClickRefused",gate) end
end

function Room:setMenuOpen(open)
	self.menuOpen = open == true
	self:updateControls()
end

function Room:collapseControls()
	self:setMenuOpen(false)
end

function Room:interactPet(direct)
	-- Beta (44) note 18: this is input, so the window has focus (a WindowFocused that never came refused every click).
	if self.focusUI and self.focusUI.windowActive==false then self.focusUI:gainWindowFocus() end
	local gate=self:petClickGate(direct==true)
	if gate then self:notePetRefused(gate);return false end
	if self.focusing then return self:reactPet(false) end
	local now = os.clock()
	if now - (self.lastPetAt or -math.huge) < 0.45 then return false end
	if not self:focusPet(direct==true) then return false end
	self.lastPetAt = now
	self:notePetRefused(nil)
	return true
end

function Room:requestSwitch(callback,careReleased)
	if not careReleased and self.care then
		local actor=self.care:actor()
		if actor and actor.care then self.care:release(function()self:requestSwitch(callback,true)end);return end
	end
	if self.busy or self.switchQueued then
		return
	end
	local remaining = Config.ModeSwitchInterval - (os.clock() - self.lastSwitchAt)
	if remaining <= 0 then
		callback()
		return
	end
	local origin = self.mode
	self.switchQueued = true
	task.delay(remaining, function()
		self.switchQueued = false
		if not self.busy and self.mode == origin and self.target == origin then
			callback()
		end
	end)
end

function Room:choosePet(pet)
	self.requestedPet = pet
end

function Room:showPet(pet)
    if self.focusing then self:useRoomCamera(false)end
	if self.focusUI then self.focusUI:cancelPointer()end
	self:setPetContact(false)
	local owned = self.progress:GetAttribute("OwnedPets") or 0
	local trials = self.progress:GetAttribute("TrialMask") or 0
	if not pet or not Pets.isUnlocked(pet, owned, trials, self.progress:GetAttribute("InventoryMask")) then pet = Pets[1] end
	self.shownPet = pet
	local oldOrigin = self.pet and self.pet.origin
	local oldYaw = self.pet and self.pet.yaw
	if self.pet then self.pet.focusPose=false;self.pet:destroy() end
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local rendered=self.garden:renderActor(Players.LocalPlayer.UserId,pet.id,character)
	local dock=rendered and rendered.care and rendered.care.state=="Docked"
	local position = if dock then GardenActivity.vector(rendered.to)else oldOrigin or (if root then root.Position - root.CFrame.LookVector * 3 + root.CFrame.RightVector * 2.6 else Vector3.new(0, 4.025, -5))
	local rank, legacy = PetPrestige.read(self.progress, pet)
	-- Slice G2 (G2 row 6): a pet whose growth moment is owed is drawn at its celebrated stage until the moment plays
	local growHold=self.grow and self.grow:hold(pet.id)
	self.pet = (self.createPet or createPet)(workspace, position, pet, self.progress:GetAttribute("MasteryMask"), rank, legacy,self.garden:appearance(self.progress,pet.id),if growHold then {growStage=growHold}else nil)
    self.pet.cosmeticSeed=Players.LocalPlayer.UserId
    local shown=self.pet
    shown.onRigChanged=function()
     if not self.destroyed and self.pet==shown and self.affection then self.affection:rebind(shown)end
    end
    self.pet.cosmeticTime=workspace:GetServerTimeNow()
	self.pet.focusPose=self.focusing==true;self.focusGeometry=nil
	self.pet.origin = if dock then position else Vector3.new(position.X, PetFollow.ground(position, self.pet, oldOrigin and oldOrigin.Y), position.Z)
	self.pet.model:SetAttribute("CompanionOwnerId", Players.LocalPlayer.UserId)
	self.pet.model:SetAttribute("LocalCompanion", true)
 if self.affection then self.affection:setPet(self.pet)end
	self.pet.yaw = if self.focusing and oldYaw then oldYaw elseif root then math.atan2(root.CFrame.LookVector.X, root.CFrame.LookVector.Z) else 0
	if dock then require(script.Parent.PetCarePose).set(self.pet,"Docked");self.pet.yaw=rendered.yaw or 0;self.pet:update(0)end
	self.followState = nil
	self:refreshPetAppearance()
	-- The local pet is not rendered while the deck is up, so a round's ending
	-- reaction waits for the pet's next appearance (within 30 s) and plays then.
	local pending=self.pendingPlayReaction;self.pendingPlayReaction=nil
	if pending and os.clock()-pending.at<=30 then self:cheerPet(pending.kind,.9)end
	local body = self.pet.model.PrimaryPart
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name, prompt.ActionText, prompt.ObjectText = "PetInteraction", "Say hi", pet.name
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.KeyboardKeyCode, prompt.GamepadKeyCode = Enum.KeyCode.E, Enum.KeyCode.ButtonX
	prompt.ClickablePrompt, prompt.RequiresLineOfSight, prompt.HoldDuration = true, false, 0
	prompt.MaxActivationDistance, prompt.UIOffset = 9, Vector2.new(0, 22)
	prompt.Enabled, prompt.Parent = false, body
	prompt.Triggered:Connect(function(who)
		if (who==nil or who==Players.LocalPlayer) and self.petPrompt==prompt and prompt.Enabled and not WorldInput.blocked() and not self:stationInReach() then self:interactPet() end
	end)
	-- Clicks and taps land on an invisible box around the whole pet (PetClickTarget),
	-- not only the small body part; the box goes with the pet's model.
	local target = PetClickTarget.attach(self.pet)
	local click = target.click
	-- QA v685 W1: the detector and the screen-space tap radius share one guarded entry,
	-- so a tap that lands on both counts once.
	local lastTap=0
	local function tapPet()
		if self.petClick ~= click or os.clock()-lastTap<.35 or WorldInput.blocked() then return end
		lastTap=os.clock();self:interactPet(true)
	end
	click.MouseClick:Connect(function(who) if who == Players.LocalPlayer then tapPet() end end)
	PetClickTarget.watch(target,tapPet,function(gate)
		-- the detector off: name the gate that turned it off (a held pet, else the first refusing gate)
		if gate=="ClickOff" then
			local held=self.pet and(self.pet.careState=="Carried"or self.pet.careState=="Docked")
			gate=if held then "Held" else(self:petClickGate(true) or "ClickOff")
		end
		self:notePetRefused(gate)
	end)
	self.petPrompt, self.petClick, self.petTarget = prompt, click, target
	if not self.reduceEffects()and not dock then self.pet:greet() end
	self.heading.Text = "Sprout Hollow · "..pet.name.." · "..Pets.collectionSummary(owned,trials,self.progress:GetAttribute("InventoryMask"))
	self:updateControls()
end

function Room:refreshPetAppearance()
	if not self.garden or not self.shownPet then return end
	local appearance=self.garden:appearance(self.progress,self.shownPet.id)
	if self.appearancePet~=self.shownPet.id or self.appearanceCharm~=appearance.charmVisible then
		self.appearancePet,self.appearanceCharm=self.shownPet.id,appearance.charmVisible
		self.focusGeometry=nil
	end
	if self.pet and self.pet.applyAppearance then
  local before=self.pet.featureRevision;self.pet:applyAppearance(appearance)
  if before~=self.pet.featureRevision then self.focusGeometry=nil end
 end
	if self.focusUI and self.focusUI.setCharmVisible then
		local supported=HueCatalog.Supported[self.shownPet.id]==true
		self.focusUI:setCharmVisible(if supported then appearance.charmVisible else nil,self.charmPending~=nil,self.pet and self.pet.secondaryColor)
	end
	self:syncBond()
end
-- Slice F. The snapshot's bond map ({petId = xp}); nil while the server does not send one.
function Room:setBond(bond)
	self.bond=if type(bond)=="table"then bond else nil
	self:syncBond()
end
function Room:bondInfo()
	if not self.shownPet then return nil end
	return BondPips.info(self.bond,self.shownPet.id)
end
-- Levels matter (S1): the shown pet's Heart level (the owner snapshot's), nil without stats or while
-- the track is off.
function Room:heartLevel()
	if not self.shownPet or not Levels.on("track")then return nil end
	local state=if self.nameState then self.nameState()else nil
	local stats=type(state)=="table"and state.petStats
	local entry=type(stats)=="table"and type(stats.pets)=="table"and stats.pets[self.shownPet.id]or nil
	local level=type(entry)=="table"and type(entry.level)=="table"and entry.level.heart or nil
	return if type(level)=="number"then level else nil
end
-- Tricks unlocked (the better of Bond and Heart while the track is on, else the Bond level shown).
function Room:trickLevel(info,heart)
	if heart==nil then return info.shown end
	return math.max(info.shown,BondCatalog.trickLevel(info.xp,heart))
end
-- The shown pet's top stat for the focus card's chip, nil without stats or while the track is off.
function Room:topStat()
	if not self.shownPet or not Levels.on("track")then return nil end
	local state=if self.nameState then self.nameState()else nil
	local stats=type(state)=="table"and state.petStats
	local entry=type(stats)=="table"and type(stats.pets)=="table"and stats.pets[self.shownPet.id]or nil
	return StatCatalog.top(type(entry)=="table"and entry.level or nil)
end
-- The focus card: the shown pet's name and pips (hidden without bond data), or its top stat chip.
function Room:syncBond(animate)
	if not self.focusUI or not self.focusUI.setBond then return end
	local info=self:bondInfo()
	local name,named=self:shownName();self.bondNameShown=name
	local heart=self:heartLevel();self.heartShown=heart
	local stat=if heart then self:topStat()else nil;self.statShown=statKey(stat)
	self.focusUI:setBond(if self.shownPet and(info or heart)then {name=name,named=named,species=NameText.species(self.shownPet.id),bond=info,heart=heart,stat=stat}else nil,animate)
end
-- The shown pet's given name (v2 pet names) and true; without one, "Pet" (UICopy pet.unnamed) and false (beta 42 D13:
-- it was the species). The petting hints still call an unnamed pet by its species (PetCuddleUI.callName).
function Room:shownName()
	if not self.shownPet then return nil,false end
	local text,named=NameText.own(if self.nameState then self.nameState()else nil,self.shownPet.id)
	if named then return text,true end
	return require(game:GetService("ReplicatedStorage").Shared.UICopy).get("pet.unnamed"),false
end
-- Start an idle beat now (tricks and the level-up stretch). The pet's own scheduler
-- carries it on; it ends at once when the pet is not free to play a beat.
function Room:playBeat(kind)
	local pet=self.pet
	-- A trick's sit is a short one: in, the shortest hold, out.
	local duration=if kind=="sit"then PetIdleBeats.SitIn+PetIdleBeats.TrickSitHold+PetIdleBeats.SitOut else PetIdleBeats.Durations[kind]
	if not pet or pet.destroyed or not duration then return false end
	local s=pet.idleBeat
	if not s then s={idle=0,clock=0,last=-math.huge};pet.idleBeat=s end
	if s.kind then return false end
	s.kind,s.age,s.previous,s.landed=kind,0,kind,false
	s.duration=duration;s.side=s.side or 1;s.count=(s.count or 0)+1
	if pet.model then pet.model:SetAttribute("IdleBeat",kind)end
	pet.poseDirty=true
	return true
end
-- A bond level-up on the shown pet (VISUAL-BRIEF 5): the stretch rise with the pleased
-- face, the heart burst in the secondary colour, a chirp, and the new pip pops on the
-- focus card. Reduced Effects: no stretch, no hearts; the pip fades in (the caller toasts).
-- A level earned while the deck is up (a round's XP lands on the results screen) waits
-- for the garden: the flourish plays the next time the pet is on screen (within 2 min).
Room.BondFlourishWait=120
function Room:bondLevelUp(petId,level)
	if not self.shownPet or self.shownPet.id~=petId then return false end
	self:syncBond(true)
	self.pendingBond={petId=petId,level=level,at=os.clock()}
	return true
end
function Room:bondFlourish()
	local pending=self.pendingBond
	if not pending then return false end
	if os.clock()-pending.at>Room.BondFlourishWait or not self.shownPet or self.shownPet.id~=pending.petId then self.pendingBond=nil;return false end
	if self.mode~="Room"or self.target~="Room"or self.busy or self.focusTransitioning or not self.pet or self.pet.destroyed then return false end
	self.pendingBond=nil
	if not self.reduceEffects()then
		self:playBeat("stretch")
		if self.affection then self.lastBondBurst=self.affection:bondBurst(self.pet.secondaryColor,false)end
	end
	if self.shownPet.cue and self.audio then self.audio:play(self.shownPet.cue,1.12,.32)end
	if self.pet.model then self.pet.model:SetAttribute("BondLevelUp",pending.level)end
	return true
end
-- Tricks (local presentation only; gated on the snapshot's bond, so nothing changes
-- while the server sends none).
--   Level 1 "Hello": a wave the first time the owner stands near this session.
--   The owner-still sit (FEEL-ALIVE B3, 6 s) is every pet's again, at any level
--   (follow-up 2026-11-14: gating it took a behaviour away from level-1 pets).
--   Level 2 "Sit": the pet settles sooner, Room.BondSitHead seconds early.
--   Level 3 and up: routines (BondCatalog.Unlocks[n].beats, existing beats only). While
--   the owner stands near and still, the pet shows one unlocked routine every
--   Room.BondTrickGap seconds, newest first, then round the others.
Room.BondSitHead=3      -- [PLACEHOLDER] level 2+: sits after 3 s instead of 6 s
Room.BondTrickGap=24    -- [PLACEHOLDER] seconds between routines
Room.BondTrickFirst=6   -- [PLACEHOLDER] seconds near the owner before the first one
Room.BondTrickFrom=3    -- the first level whose unlock is a routine
-- Pure: the routine unlocks reached at `level`, newest first.
function Room.bondRoutines(level,catalog)
	local list={}
	catalog=catalog or BondPips.catalog()
	if not catalog or type(catalog.Unlocks)~="table"or type(level)~="number"then return list end
	for index=math.min(level,#catalog.Unlocks),Room.BondTrickFrom,-1 do
		local unlock=catalog.Unlocks[index]
		if type(unlock)=="table"and type(unlock.beats)=="table"and #unlock.beats>0 then table.insert(list,unlock)end
	end
	return list
end
function Room:bondTricks(reduced)
	local pet=self.pet
	local info=self:bondInfo()
	local tricks=if info then self:trickLevel(info,self:heartLevel())else nil
	pet.bondLevel=tricks
	if self.pendingBond then self:bondFlourish()end
	if not info then self.bondRoutine=nil;return end
	if tricks>=2 and(pet.ownerStillNearFor or 0)>0 then pet.ownerStillNearFor+=Room.BondSitHead end
	local id=self.shownPet.id
	local free=not reduced and pet.idleBeatsEnabled and pet.ownerNearStill and(pet.gaitWeight or 0)<.03
	local running=pet.idleBeat and pet.idleBeat.kind
	self.bondHello=self.bondHello or {}
	if not self.bondHello[id]and free and not running then
		if self:playBeat("wave")then self.bondHello[id]=true;self.bondTrickAt=os.clock()+Room.BondTrickGap end
		return
	end
	-- A routine in progress: the next beat starts when the last one ends. It stops when
	-- the owner walks off, the pet moves or another pet is shown.
	local routine=self.bondRoutine
	if routine then
		if routine.petId~=id or not free then self.bondRoutine=nil;return end
		if running then return end
		-- A beat that ended early was cut off (the pet got busy): drop the routine quietly.
		if routine.endsAt and os.clock()<routine.endsAt then self.bondRoutine=nil;return end
		routine.step+=1
		local kind=routine.unlock.beats[routine.step]
		if kind and self:playBeat(kind)then
			routine.endsAt=os.clock()+pet.idleBeat.duration*.8
		else
			self.bondRoutine=nil
			if not kind and routine.unlock.hearts and self.affection then self.lastBondBurst=self.affection:bondBurst(pet.secondaryColor,false)end
			if not kind and pet.model then pet.model:SetAttribute("BondTrickDone",routine.unlock.id)end
		end
		return
	end
	if tricks<Room.BondTrickFrom then return end
	if not free then self.bondTrickAt=nil;return end
	local now=os.clock()
	self.bondTrickAt=self.bondTrickAt or now+Room.BondTrickFirst
	if running or now<self.bondTrickAt then return end
	local routines=Room.bondRoutines(tricks)
	if #routines==0 then return end
	self.bondTrickTurn=(self.bondTrickTurn or 0)+1
	local unlock=routines[(self.bondTrickTurn-1)%#routines+1]
	self.bondRoutine={petId=id,unlock=unlock,step=0}
	self.bondTrickAt=now+Room.BondTrickGap
	if pet.model then pet.model:SetAttribute("BondTrick",unlock.id)end
end
function Room:setCharmVisible(visible)
	if type(visible)~="boolean"or self.charmPending or not self.focusing or self.mode~="Room"or self.busy or self.overlayOpen()then return false end
	if HueCatalog.Supported[self.shownPet.id]~=true then return false end
	self:setPetContact(false)
	self.charmSeq=(self.charmSeq or 0)+1
	self.charmPending={petId=self.shownPet.id,seq=self.charmSeq}
	self:refreshPetAppearance()
	ReplicatedStorage.Remotes.BoardRequest:FireServer("petAppearance",{petId=self.shownPet.id,visible=visible,seq=self.charmSeq})
	return true
end

function Room:cancelCameraTween()
	if self.cameraTween then
		self.cameraTween:Cancel()
		self.cameraTween = nil
	end
end

function Room:cameraIdentity()
	local character=Players.LocalPlayer.Character
	return workspace.CurrentCamera,character and character:FindFirstChild("HumanoidRootPart"),
		character and character:FindFirstChildOfClass("Humanoid")
end

-- Capture only the outgoing free-roam view, before savedCamera restores its separate
-- pre-Room owner. Greeting Back must finish first so Scriptable framing never leaks.
function Room:captureReturnRoam()
	self.returnRoamShot=nil
	if self.arrivalPlacementPending or self.arrivalUnplaced then self.arrivalPlacementPending=nil;return false end
	if self.destroyed or self.mode~="Room" then return false end
	if self.focusing or self.greetingCamera then self:useRoomCamera(false) end
	local camera,root,humanoid=self:cameraIdentity()
	if not camera or not camera.Parent or camera.CameraType~=Enum.CameraType.Custom
		or not root or not root.Parent or not humanoid or humanoid.Health<=0 then return false end
	self.returnRoamShot=PetGreetingShot.capture(camera,root)
	return true
end

function Room:hideFocusCharacter(character)
    if self.focusVisibility and self.focusVisibility.character==character and not self.focusVisibility.released then return end
    self:restoreFocusCharacter()
    self.focusVisibility=FocusCharacterVisibility.acquire(character)
end
function Room:restoreFocusCharacter()
    local scope=self.focusVisibility;self.focusVisibility=nil
    if scope then scope:release()end
end

function Room:restoreCamera(keepFocusCover)
    if self.dashHeld then self:leaveDash()end
    self:restoreFocusCharacter()
    if not keepFocusCover then
        if self.focusTransition and not self.focusTransition.destroyed then self.focusTransition:cancel()end
        self.focusTransitioning,self.focusExiting=false,false
    end
	if self.pet then self.pet.focusPose=false;self.pet.focused=false end
	if self.focusUI then self.focusUI:cancelPointer()end
	self:setPetContact(false)
	self:releaseFocusMovement()
	self:cancelCameraTween()
	self.greetingCamera = nil
	self.focusAspect = nil
	self.focusing = false
	self.focusMotion, self.followState = nil, nil
	self.focusEpoch = (self.focusEpoch or 0) + 1
	self.greetButton.Text = "Say hi"
	self:updateControls()
	if self.viewportChanged then
		self.viewportChanged:Disconnect()
		self.viewportChanged = nil
	end
	local saved = self.savedCamera
	self.savedCamera = nil
	local camera=self:cameraIdentity()
	if saved and saved.camera == camera and saved.camera.Parent then
		saved.camera.CFrame = saved.transform
		saved.camera.Focus = saved.focus
		saved.camera.FieldOfView = saved.fov
		saved.camera.CameraType = saved.type
	end
end

-- Garden Dash (DashClient): the race owns the camera and the movement lock from enterDash to leaveDash. Every way
-- out of the garden (setMode, show, restoreCamera, destroy) leaves first, so a race can never hold a round up.
-- preview: only the camera and the controls (the gate card's view of the course); a race also hides the owner's avatar
-- on this screen, until leaveDash.
function Room:enterDash(preview)
	if self.dashHeld then
		if not preview then self:hideDashCharacter()end
		return true
	end
	local camera,root=self:cameraIdentity()
	if self.destroyed or self.mode~="Room"or self.target~="Room"or self.busy or self.arrivalPlacementPending or not camera or not camera.Parent then return false end
	if self.focusing or self.greetingCamera or self.focusTransitioning then
		if self.focusTransition and not self.focusTransition.destroyed then self.focusTransition:cancel()end
		self.focusTransitioning,self.focusExiting=false,false
		self:_useRoomCamera(false)
	end
	self:cancelCameraTween()
	self.dashHeld={camera=camera,shot=PetGreetingShot.capture(camera,root),selected=GuiService.SelectedObject}
	MovementLock.shared():acquire("dash")
	if GuiService.SelectedObject then GuiService.SelectedObject=nil end
	camera.CameraType=Enum.CameraType.Scriptable
	if not preview then self:hideDashCharacter()end
	self:updateControls()
	return true
end
-- The avatar waits by the gate, out of the picture. A respawn mid-race hides the new one and gives the old one back.
function Room:hideDashCharacter()
	local held=self.dashHeld
	if not held then return end
	held.hide=true
	local _,root=self:cameraIdentity()
	local character=root and root.Parent
	local scope=held.visibility
	if scope then
		if scope.character==character and not scope.released then return end
		held.visibility=nil
		scope:release()
	end
	if character then held.visibility=FocusCharacterVisibility.acquire(character)end
end
function Room:dashCamera(frame,fov)
	local held=self.dashHeld
	local camera=workspace.CurrentCamera
	if not held or not camera then return end
	if held.camera~=camera then held.camera,held.shot=camera,nil end
	if held.hide then self:hideDashCharacter()end
	if camera.CameraType~=Enum.CameraType.Scriptable then camera.CameraType=Enum.CameraType.Scriptable end
	camera.CFrame,camera.Focus,camera.FieldOfView=frame,frame,fov
end
function Room:leaveDash()
	local held=self.dashHeld
	if not held then return false end
	self.dashHeld=nil
	MovementLock.shared():release("dash")
	if held.visibility then pcall(held.visibility.release,held.visibility)end
	local camera,root,humanoid=self:cameraIdentity()
	if camera then
		if humanoid then camera.CameraSubject=humanoid end
		if not PetGreetingShot.restore(held.shot,camera,root)then
			-- Another character or camera since: behind the avatar, as an arrival.
			camera.FieldOfView=65
			if root then
				local target=root.Position+Vector3.new(0,1,0)
				camera.CFrame=CFrame.lookAt(target+WorldFeel.arrival(),target)
				camera.Focus=CFrame.new(target)
			end
		end
		camera.CameraType=Enum.CameraType.Custom
	end
	self.followState=nil
	if not self.destroyed then self:updateControls()end
	-- The gamepad goes back to what it had selected, if that can still be selected here.
	local selected=held.selected
	if selected and not self.destroyed and self.mode=="Room"and self.target=="Room"and GuiService.SelectedObject==nil
		and require(script.Parent.DeckKit).focusable(selected)then GuiService.SelectedObject=selected end
	return true
end

function Room:retryArrivalPlacement()
	if self.arrivalPlacementPending and not self.destroyed and self.mode=="Room" and self.target=="Room" then
		self:useRoomCamera(false)
	end
end

function Room:useRoomCamera(animate,arriving)
    if self.focusTransition and (self.focusing or self.greetingCamera or self.focusTransitioning)and not self.destroyed then
        if self.focusExiting then return false end
        self.focusExiting=true;self.focusTransitioning=true
        self.focusEpoch=(self.focusEpoch or 0)+1
        if self.focusUI then self.focusUI:cancelPointer()end
        self:setPetContact(false)
        local token=self.focusTransition:begin()
        task.spawn(function()
            if not self.focusTransition:cover(token)then return end
            self:_useRoomCamera(false,arriving)
            self.focusExiting=false
            self.focusTransition:reveal(token)
            if self.focusTransition:owns(token)then self.focusTransitioning=false;self:updateControls()end
        end)
        return true
    end
    return self:_useRoomCamera(animate,arriving)
end
function Room:_useRoomCamera(animate, arriving)
	-- Garden Dash holds the camera: a respawn or a new camera waits for leaveDash.
	if self.dashHeld then MovementLock.shared():enforce();return false end
    self:restoreFocusCharacter()
	self.focusStageOrigin,self.focusStageBearing=nil,nil
	if self.garden then self.garden:focus(false)end
	if self.focusUI then self.focusUI:cancelPointer()end
	self:setPetContact(false)
	self:releaseFocusMovement()
	if arriving then self.arrivalPlacementPending=true;self.arrivalUnplaced=true end
	local placing=self.arrivalPlacementPending==true
	local camera,root,humanoid=self:cameraIdentity()
	-- Arrival owns a one-shot placement until every live camera subject exists.
	-- A streamed/respawning root must not turn this into an ordinary roam callback.
	if placing and (not camera or not camera.Parent or not root or not root.Parent
		or not humanoid or humanoid.Health<=0) then return false end
	local returning=if placing then self.returnRoamShot else nil
	if placing then self.arrivalPlacementPending=nil;self.arrivalUnplaced=false;self.returnRoamShot=nil end
	if not camera then
		self:restoreCamera(true)
		return
	end
	local greeting = self.greetingCamera
	if self.viewportChanged then self.viewportChanged:Disconnect(); self.viewportChanged = nil end
	self.focusAspect = nil
	if not self.savedCamera or self.savedCamera.camera ~= camera then
		self:restoreCamera(true)
		-- Beta (40) note 4 (ARCH-REVIEW-P2 3): a Scriptable camera here is someone else's shot (the egg machine's), never
		-- the player's: it is stored as Custom, so leaving this view never leaves the camera stuck (FirstHatchStory's rule).
		self.savedCamera = {
			camera = camera, type = if camera.CameraType == Enum.CameraType.Scriptable then Enum.CameraType.Custom else camera.CameraType, transform = camera.CFrame,
			focus = camera.Focus, fov = camera.FieldOfView,
		}
	else
		self:cancelCameraTween()
	end
	self.greetingCamera = nil
	self.focusing = false
	if self.pet then self.pet.focusPose=false;self.pet.focused=false end
	self.focusMotion, self.followState = nil, nil
	self.focusEpoch = (self.focusEpoch or 0) + 1
	self.greetButton.Text = "Say hi"
	self:updateControls()
	if humanoid then
		camera.CameraSubject = humanoid
	end
	local restored = PetGreetingShot.restore(greeting, camera, root)
	if not restored and placing then restored=PetGreetingShot.restore(returning,camera,root) end
	if greeting and self.pet and root then
        -- The public actor kept moving independently of the private shot. Sample
        -- its newest authoritative pose before revealing the roaming camera.
        local actor=self.garden:get(Players.LocalPlayer.UserId,self.shownPet.id,root.Parent)
        local sample=actor and GardenActivity.sample(actor,workspace:GetServerTimeNow())
        local origin=sample and sample.position or self.focusPublicOrigin or self.pet.origin
        self.pet.origin=origin
        self.pet.yaw=sample and sample.yaw or self.focusPublicYaw or self.pet.yaw
        self.pet.gardenFocus=false
        if self.pet.applyGardenPose then self.pet:applyGardenPose(sample or {expression="neutral"})end
		self.pet.lastFrame = -1
		self.pet:update(0)
	end
	if not restored then camera.FieldOfView = 65 end
	if root and (placing or not self.roamed) and not restored then
		local target = root.Position + Vector3.new(0, 1, 0)
		camera.CFrame = CFrame.lookAt(target + WorldFeel.arrival(), target)
		camera.Focus = CFrame.new(target)
	end
	self.roamed = true
	camera.CameraType = Enum.CameraType.Custom
end

function Room.captureFocusSubject(pet,family)
	local rig=pet.model:GetAttribute("RigId")
	-- Slice E: Blip is built on the Bear base, so it takes the Bear's capture path.
	if rig=="zivvi"or rig=="ovelle"or rig=="bear"or rig=="bunny"or(pet.definition and pet.definition.fitFrom)then return PetGreetingShot.captureFocusedSubject(pet)end
	local fields={"greeting","focusPose","gaitWeight","movementBob","affectionTilt","lastFrame"}
	local saved={};for i,key in ipairs(fields)do saved[i]=pet[key]end
	pet.greeting=if family=="pip"or family=="puddle"then 2 else 0
	pet.focusPose,pet.gaitWeight,pet.movementBob,pet.affectionTilt=true,0,0,0
	pet:update(0)
	local bounds,size=PetRigBounds.get(pet)
	local silhouette=PetGreetingShot.captureSilhouette(pet,bounds)
	for i,key in ipairs(fields)do pet[key]=saved[i]end
	pet:update(0)
	return bounds,size,silhouette
end

function Room.greetingVisualBlocks(lounge,floor,rootPosition,reach)
 local blocks={}
 -- A tiny nonqueryable leaf can cover the lens completely at close range.
 -- Collect rendered descendants once per plan, never by visual size or physics.
 for _,part in ipairs(lounge:GetDescendants())do
  -- Merged island meshes (WorldMesh) have world-sized bounds, never a usable blocker box.
  if part:IsA("BasePart")and part~=floor and not part:IsA("Terrain")and part:GetAttribute("WorldMesh")~=true
   and 1-(1-part.Transparency)*(1-part.LocalTransparencyModifier)<.99 then
   -- A bush in the wind (WindClient) blocks from where it rests, so a plan never depends on the gust.
   local rest=if part:GetAttribute("WorldDressing")~=nil then part:GetAttribute("WorldRestCFrame")else nil
   local cf,size=(if typeof(rest)=="CFrame"then rest else part.CFrame),part.Size
   local mesh=part:FindFirstChildOfClass("SpecialMesh")
   if mesh then
    cf*=CFrame.new(mesh.Offset)
    -- Managed lounge meshes are primitives; their rendered bounds follow Scale.
    -- FileMesh resources retain their authored Part bounds (no vertex-data API).
    if mesh.MeshType~=Enum.MeshType.FileMesh then
     local scale=mesh.Scale;size*=Vector3.new(math.abs(scale.X),math.abs(scale.Y),math.abs(scale.Z))
    end
   end
   if(cf.Position-rootPosition).Magnitude<=reach+size.Magnitude*.5 then
    table.insert(blocks,{source=part,Parent=part.Parent,CFrame=cf,Size=size})
   end
  end
 end
 return blocks
end

function Room:planGreeting(camera, root, floor)
	local started=os.clock()
	local lounge = floor.Parent
	local bounds,size,silhouette,focusEnvelope,sweepCached=Room.captureFocusSubject(self.pet,self.shownPet.family or self.shownPet.id)
	local exclude = {self.pet.model}
	for _, player in ipairs(Players:GetPlayers()) do if player.Character then table.insert(exclude,player.Character) end end
	-- Island edge walls (beta): invisible, so never a reason to move the greeting camera.
	local walls = workspace:FindFirstChild("IslandBounds")
	if walls then table.insert(exclude,walls) end
	-- Nor the river stones' invisible colliders (beta 17, inside the Garden Dash model).
	local dash = workspace:FindFirstChild("GardenDash")
	if dash then table.insert(exclude,dash) end
	local params=RaycastParams.new()
	params.FilterDescendantsInstances,params.RespectCanCollide=exclude,true
	local aspect=camera.ViewportSize.X/math.max(1,camera.ViewportSize.Y)
	local crestReserve=PetPrestige.crestReserve(self.pet)
	local topInset,bottomInset=GuiService:GetGuiInset()
	-- Beta (64) row 1 (Spencer: "The petting screen moved the camera up? So the bear is lower? I kinda wanted the
	-- opposite"): the pet is framed in the free rect between the screen's controls (top pill, bottom Rub pill, the left
	-- column, the heart), centred on its body, as big as its motion envelope allows (PetGreetingShot.freeInsets).
	-- GUI positions are core-safe coordinates: add the GUI inset for viewport pixels.
	local free
	local reserve,at,rootSize,frameKey=Room.focusFrameRead(self.focusUI)
	if reserve and rootSize.X>0 and rootSize.Y>0 then
		free=PetGreetingShot.freeInsets(camera.ViewportSize,{x=at.X+topInset.X,y=at.Y+topInset.Y,w=rootSize.X,h=rootSize.Y},reserve)
	end
	-- Code review (beta 65): the old path's top inset, for the plan without `frame` when no framed lens fits.
	local plainTop=topInset.Y+(self.focusUI.controlHeight or 44)+24
	local safeTop=if free then free.top else plainTop
	local animationRise=.55*(self.pet.worldScale or 1)
	-- Code review (beta 65): the foliage in front of a framed lens too (maximumReach counts only the top inset; a
	-- framed lens may stand farther back), and the fallback's (old path) reach.
	local reach=math.max(PetGreetingShot.maximumReach(size,aspect,crestReserve,camera.ViewportSize.Y,safeTop,animationRise),
		PetGreetingShot.maximumReach(size,aspect,crestReserve,camera.ViewportSize.Y,plainTop,animationRise),
		PetGreetingShot.framedReach(size,aspect,camera.ViewportSize.Y,free,crestReserve,animationRise))
	local visualBlocks=Room.greetingVisualBlocks(lounge,floor,root.Position,reach)
	local ownerParts={}
	local owner=root.Parent
	if owner then for _,part in ipairs(owner:GetDescendants())do
		if part:IsA("BasePart")and part.Transparency<.99 then table.insert(ownerParts,part)end
	end end
	local groundQueries,candidates=0,0
	-- Code review (beta 65): the framed plan, else the old one (PetGreetingShot.planFramed).
	local plan=PetGreetingShot.planFramed({
		rootPosition=root.Position,forward=root.CFrame.LookVector,size=size,silhouette=silhouette,focusEnvelope=focusEnvelope,crestPixelReserve=crestReserve,viewportHeight=camera.ViewportSize.Y,safeTopInset=safeTop,safeBottomInset=bottomInset.Y,safeLeftInset=topInset.X,safeRightInset=bottomInset.X,animationTopReserve=animationRise,frame=free,
		centerOffset=CFrame.Angles(0,self.pet.yaw or 0,0):VectorToObjectSpace(bounds.Position-self.pet.origin),
		actualOrigin=self.focusPublicOrigin or self.pet.origin,aspect=aspect,floor={cf=floor.CFrame,size=floor.Size},preferredBearing=self.focusStageBearing,preferredOrigin=self.focusStageOrigin,
		ground=function(position)
			groundQueries += 1
			local hit=workspace:Raycast(Vector3.new(position.X,PetFollow.rayTop(position,8),position.Z),Vector3.new(0,-80,0),params)
			return hit and hit.Position.Y+.025 or nil
		end,
		clear=function(position,target,origin)
			candidates += 1
			-- Code review (beta 65): a lens past the blockers' reach (a framed fit stood it back) collects them again
			-- out to it, so the foliage in front of it is never missed.
			local need=PetGreetingShot.blockReach(root.Position,position,target,size)
			if need>reach then reach=need*1.15;visualBlocks=Room.greetingVisualBlocks(lounge,floor,root.Position,reach)end
			if workspace:Raycast(position,target-position,params)
				or workspace:Raycast(root.Position,origin+Vector3.new(0,1,0)-root.Position,params) then return false end
			local right=CFrame.lookAt(position,target).RightVector*math.max(size.X,size.Z)*.5
			for _,point in ipairs({target,origin+Vector3.new(0,.25,0),target+Vector3.new(0,size.Y*.5,0),target-right,target+right,origin+Vector3.new(0,.12,0)-right,origin+Vector3.new(0,.12,0)+right})do
				if workspace:Raycast(position,point-position,params)
					or PetGreetingShot.segmentBlocked(position,point,visualBlocks)
					or PetGreetingShot.segmentBlocked(position,point,ownerParts)then return false end
			end
			return true
		end,
	},{safeTopInset=plainTop})
	-- Code review (beta 65): the layout this plan read (the viewport, the root's rect and the controls' reserve), so a
	-- layout that lands after it (a rotation, a late left column) reframes (Room:reframeFocus).
	if plan then plan.geometryKey=Room.focusGeometryKey(camera,self.pet.rigRevision,frameKey)end
	-- Local visual diagnostics are read-only presentation evidence, never rewards.
	self.pet.model:SetAttribute("GreetingPlanMs", (os.clock() - started) * 1000)
	self.pet.model:SetAttribute("GreetingCandidates", candidates)
	self.pet.model:SetAttribute("GreetingGroundQueries", groundQueries)
	self.pet.model:SetAttribute("GreetingVisualBlockers", #visualBlocks)
	self.pet.model:SetAttribute("GreetingAccepted", plan ~= nil)
	self.pet.model:SetAttribute("GreetingFramed", if plan then plan.framed==true else nil)
	self.pet.model:SetAttribute("GreetingSweepPoints",if focusEnvelope then #focusEnvelope.points else 0)
	self.pet.model:SetAttribute("GreetingSweepSamples",if focusEnvelope then focusEnvelope.sweepSamples else 0)
	self.pet.model:SetAttribute("GreetingSweepCached",sweepCached==true)
	self.pet.model:SetAttribute("GreetingOwnerDistance",if plan then(plan.origin-root.Position).Magnitude else nil)
	self.pet.model:SetAttribute("GreetingStageBearing",if plan then plan.bearing else nil)
	self.pet.model:SetAttribute("GreetingBodyFraction",if plan then plan.bodyFraction else nil)
	self.pet.model:SetAttribute("GreetingFitLimited",if plan then plan.fitLimited else nil)
	self.pet.model:SetAttribute("GreetingLimitingPart",if plan then plan.limitingPart else nil)
	self.pet.model:SetAttribute("GreetingLimitingEdge",if plan then plan.limitingEdge else nil)
	-- Missing/blocked/streamed scenery leaves roaming and interaction usable.
	return plan
end

function Room:applyFocusPlan(plan, camera)
    -- Called only after an opaque rendered frame. The close-up owns this local
    -- character mask; public avatars and the authoritative pet remain intact.
    local shot=self.greetingCamera
    self:hideFocusCharacter(shot and shot.root and shot.root.Parent)
	self:cancelCameraTween()
	self.pet.origin, self.pet.yaw = plan.origin, plan.yaw
	self.focusStageOrigin,self.focusStageBearing=plan.origin,plan.bearing
	if self.garden and self.focusing and self.focusUI.windowActive~=false and not self.overlayOpen()and not GuiService.MenuIsOpen then
		self.garden:focus(true,self.shownPet.id)
	end
	self.pet.focusPose=true
	self.pet.lastFrame = -1
	self.pet:update(0)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame, camera.Focus, camera.FieldOfView = Room.cuddleShot(plan), CFrame.new(plan.target), plan.fov
	self.focusAspect = camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)
	self.focusGeometry=plan.geometryKey or Room.focusGeometryKey(camera,self.pet.rigRevision,select(4,Room.focusFrameRead(self.focusUI)))
	if self.focusUI then self.focusUI:cancelPointer() end
end

-- pet2 (ONBOARDING-V3-BRIEF 4): the close-up sits 15% closer to its target along the same line (so the planned
-- clearances still hold); off, the plan's shot exactly.
function Room.cuddleShot(plan,on)
	if on==nil then on=PetCuddleUI.on()end
	-- Beta (64) row 1: a framed plan is already sized for the free rect; moving 15% closer scaled it about the screen
	-- centre and pushed the low Bear's feet off the bottom.
	if not on then return plan.camera end
	-- Studio check (beta 64): the framed Bear sat centred but small (the motion envelope binds the lens). Move in along
	-- the ray to the body's own centre: that point keeps its place on screen (centred in the free rect) and the body
	-- grows about it, so nothing is pushed off the bottom.
	if plan.framed then
		local body=plan.bodyWorld
		if typeof(body)~="Vector3"then return plan.camera end
		return CFrame.new(body+(plan.camera.Position-body)*(1-PetCuddle.FramedCloser))*plan.camera.Rotation
	end
	local target=plan.target
	return CFrame.new(target+(plan.camera.Position-target)*(1-PetCuddle.CameraCloser))*plan.camera.Rotation
end
-- pet2's exit: the pet waves and the camera eases 0.3 s toward the roaming shot, then the usual covered return.
-- Reduced Motion (or no saved shot): the usual return at once.
function Room:cuddleExit()
	if not self.focusing or self.focusExiting or self.focusTransitioning or self.cuddleLeaving then return false end
	local camera,shot=workspace.CurrentCamera,self.greetingCamera
	if self.reduceEffects()or GuiService.ReducedMotionEnabled or not camera or not shot or shot.camera~=camera or typeof(shot.transform)~="CFrame"then
		return self:useRoomCamera(false)
	end
	self.cuddleLeaving=true
	local epoch=self.focusEpoch
	if self.focusUI then self.focusUI:cancelPointer()end
	self:setPetContact(false)
	if self.pet and self.pet.greet then self.pet:greet()end
	local tween=TweenService:Create(camera,TweenInfo.new(PetCuddle.Exit.ease,Enum.EasingStyle.Quad,Enum.EasingDirection.InOut),
		{CFrame=shot.transform,FieldOfView=shot.fov or camera.FieldOfView})
	tween:Play()
	task.delay(PetCuddle.Exit.ease,function()
		self.cuddleLeaving=false
		tween:Cancel()
		if self.destroyed or self.focusEpoch~=epoch or not self.focusing then return end
		self:useRoomCamera(false)
	end)
	return true
end

-- frameKey (code review, beta 65): Room.focusFrameRead's key, the focus root's rect and the controls' reserve.
function Room.focusGeometryKey(camera,rigRevision,frameKey)
	local top,bottom=GuiService:GetGuiInset()
	return tostring(camera.ViewportSize)..":"..tostring(top)..":"..tostring(bottom)..":"..tostring(rigRevision or 0)..":"..tostring(frameKey or "")
end
-- Code review (beta 65): what the petting screen's controls take (PetFocusUI:framingReserve) and the focus root's GUI
-- position and size, plus a key of them. nil when the screen has no framing (an old focus UI or a fake).
function Room.focusFrameRead(focusUI)
	if type(focusUI)~="table"or type(focusUI.framingReserve)~="function"then return nil end
	local reserve,at,size=focusUI:framingReserve(PetCuddleUI.on())
	if type(reserve)~="table"or typeof(at)~="Vector2"or typeof(size)~="Vector2"then return nil end
	return reserve,at,size,string.format("%g,%g,%g,%g|%g,%g|%g,%g",reserve.top or 0,reserve.bottom or 0,reserve.left or 0,reserve.right or 0,at.X,at.Y,size.X,size.Y)
end

function Room:reframeFocus()
	local shot, camera = self.greetingCamera, workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not self.focusing or not shot or not self.pet or not camera or shot.camera ~= camera
		or shot.root ~= root or not root or self.mode ~= "Room" then return false end
	local viewport = camera.ViewportSize
	if viewport.X <= 0 or viewport.Y <= 0 then return false end
	-- Code review (beta 65): the layout's own key too, so a rect that lands after the viewport (the UI lays out after
	-- the ViewportSize signal; a late left column) plans again from the new rect.
	local geometry=Room.focusGeometryKey(camera,self.pet.rigRevision,select(4,Room.focusFrameRead(self.focusUI)))
	if self.focusGeometry==geometry or self.focusTransitioning then return true end
	local lounge = workspace:FindFirstChild("EggDropLounge")
	local floor = lounge and lounge:FindFirstChild("Floor")
	if not floor then self:useRoomCamera(false);return false end
	local plan = self:planGreeting(camera, root, floor)
	if not plan then self:useRoomCamera(false);return false end
	-- Resize changes only the geometry. The original pre-focus restore snapshot,
	-- pet origin, root and generation remain untouched for Back/respawn handling.
	self.focusTransitioning=true
    local epoch=self.focusEpoch;local token=self.focusTransition:begin()
    task.spawn(function()
        if not self.focusTransition:cover(token)then return end
        if self.focusing and self.focusEpoch==epoch and workspace.CurrentCamera==camera then self:applyFocusPlan(plan,camera)end
        self.focusTransition:reveal(token)
        if self.focusTransition:owns(token)then self.focusTransitioning=false end
    end)
    return true
end

-- `teach` (onboarding part 2, lesson A): the Dress up lesson opens the pet screen at the egg machine, where the
-- station's own prompt is in reach; only then is the "a prompt wins the E key" rule skipped.
function Room:focusPet(teach)
	local camera = workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local lounge = workspace:FindFirstChild("EggDropLounge")
	local floor = lounge and lounge:FindFirstChild("Floor")
	if self.focusing then return self:reactPet(false) end
 if teach~=true and self:stationInReach()then self:notePetRefused("Station");return false end
	if not camera or not self.pet or self.mode ~= "Room" or not root or not floor or self.focusTransitioning then
		self:notePetRefused(if self.focusTransitioning then "Transitioning" elseif not floor then "NoFloor" elseif not root then "NoCharacter" else "NoPetView")
		return false
	end
    local actor=self.garden:get(Players.LocalPlayer.UserId,self.shownPet.id,character)
    local public=actor and GardenActivity.sample(actor,workspace:GetServerTimeNow())
    if public and(public.position-root.Position).Magnitude>7 then
        self.focusUI:showFeedback("Let your pet come closer, then try again")
        self:notePetRefused("PetFar")
        return false
    end
	local plan = self:planGreeting(camera, root, floor)
	if not plan then self:notePetRefused("NoGreetingPlan");return false end
	self:cancelCameraTween()
	self.greetingCamera=PetGreetingShot.capture(camera,root)
	self.greetingCamera.pet,self.greetingCamera.petOrigin,self.greetingCamera.petYaw=self.pet,self.pet.origin,self.pet.yaw
	-- pet2's first visit (BearNeeds:firstCuddle, a session latch until the first visit's burst): read once, here
	local okFirst,first=pcall(function()return self.cuddleFirst~=nil and self.cuddleFirst()end)
	self.cuddleFirstVisit=okFirst and first==true
	-- retention slice 3: an instant first visit (Onboard `petfirst`, init's cuddlePetFirst), and this visit's touch
	local okInstant,instant=pcall(function()return self.cuddlePetFirst~=nil and self.cuddlePetFirst()end)
	self.cuddleInstant=self.cuddleFirstVisit and okInstant and instant==true
	-- retention slice 5: the handoff cut (init's cuddleHandoffOn: OnboardHandoff.session), only for an instant visit
	self.cuddleHandoff=false
	if self.cuddleInstant and self.cuddleHandoffOn~=nil then
		local okHandoff,handoff=pcall(self.cuddleHandoffOn)
		self.cuddleHandoff=okHandoff and handoff==true
	end
	self.visitTouched=false
	self.focusing,self.menuOpen=true,false
	self.focusMotion,self.followState=nil,nil
	self.greetButton.Text="Roam"
	self.focusEpoch=(self.focusEpoch or 0)+1
	self:lockFocusMovement(character)
	if self.mode ~= "Room" or not self.focusing or workspace.CurrentCamera ~= camera
		or Players.LocalPlayer.Character ~= character or root.Parent ~= character then
		self:useRoomCamera(false)
		return false
	end
    self.focusPublicOrigin,self.focusPublicYaw=self.pet.origin,self.pet.yaw
    self.focusTransitioning=true
    if self.garden then self.garden:focus(true,self.shownPet.id)end
    local epoch=self.focusEpoch;local token=self.focusTransition:begin()
    task.spawn(function()
        if not self.focusTransition:cover(token)then return end
        if not self.focusing or self.focusEpoch~=epoch or self.destroyed or workspace.CurrentCamera~=camera
            or Players.LocalPlayer.Character~=character or not self.greetingCamera or self.pet~=self.greetingCamera.pet then
            if self.focusTransition:owns(token)then self:useRoomCamera(false)end
            return
        end
        -- Keep the covered shot pending until the public pause is confirmed.
        local deadline=os.clock()+.85;local accepted
        repeat
            local current=self.garden.snapshot and self.garden.snapshot.actors[tostring(Players.LocalPlayer.UserId)]
            accepted=current and current.mode=="Focus"and current.requestGeneration==self.garden.focusSeq
            if accepted or not self.focusTransition:owns(token)then break end
            RunService.Heartbeat:Wait()
        until os.clock()>=deadline
        if not self.focusTransition:owns(token)or self.focusEpoch~=epoch then return end
        if not accepted then
            self:_useRoomCamera(false)
            self.focusUI:showFeedback("Let your pet come closer, then try again")
            self.focusTransition:reveal(token)
            if self.focusTransition:owns(token)then self.focusTransitioning=false;self:updateControls()end
            return
        end
        local current=self.garden.snapshot.actors[tostring(Players.LocalPlayer.UserId)]
        local public=GardenActivity.sample(current,workspace:GetServerTimeNow())
        if public then self.focusPublicOrigin,self.focusPublicYaw=public.position,public.yaw end
        local confirmedPlan=self:planGreeting(camera,root,floor)
        if not confirmedPlan then self:useRoomCamera(false);return end
        self:applyFocusPlan(confirmedPlan,camera)
        if self.pet.applyGardenPose then self.pet:applyGardenPose({action="focus",actionPhase=0,expression="curious",actionId="focus-"..epoch,generation=epoch})end
        self.audio:play(self.shownPet.cue)
        if self.focusUI then self.focusUI:retireRoamHint()end
        self.focusTransition:reveal(token)
        if self.focusTransition:owns(token)then self.focusTransitioning=false;self:updateControls()end
    end)
    if self.viewportChanged then self.viewportChanged:Disconnect()end
    -- Code review (beta 65): deferred, so the focus root has laid out for the new viewport before freeInsets reads
    -- its AbsoluteSize and AbsolutePosition (a rect still stale then is caught by the geometry key's frame part).
    self.viewportChanged=camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        task.defer(function()
            if not self.destroyed and self.focusing and self.focusEpoch==epoch and workspace.CurrentCamera==camera then self:reframeFocus()end
        end)
    end)
	return true
end

function Room:lockFocusMovement(character)
	if self.focusLock then return end
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local lock = { character = character, release = PetFocusUI.lockHumanoid(humanoid) }
	self.focusLock = lock
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then root.AssemblyLinearVelocity = Vector3.new(0, root.AssemblyLinearVelocity.Y, 0) end
	-- QA v2 R2: controls go through the one ref-counted MovementLock, so a menu opened
	-- or closed during focus can never re-enable walking under the other.
	MovementLock.shared():acquire("focus")
end

function Room:releaseFocusMovement()
	local lock = self.focusLock
	if not lock then return end
	self.focusLock = nil
	-- Code review: drop the shared movement lock first so an error in the humanoid
	-- restore can never leave the player unable to walk.
	MovementLock.shared():release("focus")
	pcall(lock.release)
end

function Room:setPetContact(active)
 if active and (self.focusTransitioning or(self.focusUI and self.focusUI.windowActive==false))then return false end
	if not active then
		if not self.petContactActive then return false end
		self.petContactActive=false
		if self.contactPet then
			self.contactPet.petting=false
			if self.contactPet.applyGardenPose then self.contactPet.affection=0 end
		end
		self.contactPet=nil;self.contactContext=nil
  if self.petContactIntent then self.petContactIntent:cancel()end
  if self.affection then self.affection:clear()end
		if self.audio and self.audio.setPurr then self.audio:setPurr(false)end
		return true
	end
	if self.petContactActive then return true end
	local root=Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if self.removingCharacter==Players.LocalPlayer.Character or not self.focusing or self.mode~="Room"or self.busy or self.focusTransitioning or self.menuOpen or self.overlayOpen()or GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox()
		or not self.pet or not self.greetingCamera or self.greetingCamera.root~=root or self.greetingCamera.camera~=workspace.CurrentCamera then return false end
 self.petContactActive,self.contactPet=true,self.pet;self.pet.petting=true
 self.visitTouched=true -- retention slice 3: this visit was touched (BearNeeds waits for its answer after a close)
 if self.affection then self.affection:begin(self.reduceEffects())end
 local now=os.clock()
 -- Every touch starts with a boop: a 0.15 s squash (not under Reduced Effects) and
 -- the pet's cue at a random pitch from 0.96 to 1.08. Holding then builds the pose.
 if not self.reduceEffects()then self.pet.boopAt=now end
 if now-(self.lastContactChirpAt or -math.huge)>=.25 then
  self.boopRandom=self.boopRandom or Random.new()
  self.lastContactChirpAt=now;self.lastReactionAudioAt=now;self.audio:play(self.shownPet.cue,self.boopRandom:NextNumber(.96,1.08),.3)
 end
 self.contactContext={pet=self.pet,root=root,camera=workspace.CurrentCamera,shot=self.greetingCamera}
 if self.petContactIntent then self.petContactIntent:begin(self.shownPet.id,self.contactContext)end
 if self.audio and self.audio.setPurr then self.audio:setPurr(true)end
 return true
end

-- Retention slice 3: was the last petting visit touched (kept after the close, reset when the next one opens)?
function Room:cuddleTouched()return self.visitTouched==true end
function Room:contactEligible(context)
 if not context or self.destroyed or not self.petContactActive or not self.focusing or self.mode~="Room"or self.busy or self.focusTransitioning or self.menuOpen or self.overlayOpen()or GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox()then return false end
 local root,humanoid
 local character=Players.LocalPlayer.Character
 if character then root=character:FindFirstChild("HumanoidRootPart");humanoid=character:FindFirstChildOfClass("Humanoid")end
 return character~=self.removingCharacter and self.pet==context.pet and self.greetingCamera==context.shot and root==context.root and root~=nil and humanoid and humanoid.Health>0 and workspace.CurrentCamera==context.camera
  and self.focusUI and self.focusUI.windowActive~=false and self.focusUI:contactValid()
end
function Room:updatePetContact(dt)
 local active=self.petContactActive and self:contactEligible(self.contactContext)
 if self.petContactActive and not active then self:setPetContact(false)end
 if self.petContactIntent then self.petContactIntent:step()end
 if self.affection then self.affection:step(dt,active==true,self.reduceEffects())end
end
-- Deck play reaches the local pet: "cheer" (tier III+ merge or chain 3+, at most
-- every 1.5 s), "win" (double hop) or "loss" (startled, then sleepy). Visual and a
-- chirp only; the pet's server state and other players' views never change.
function Room:cheerPet(kind,delay)
 if self.moments and(delay or 0)==0 then pcall(self.moments.deckBeat,self.moments,kind)end -- batch 2: the deck peeker
 local pet=self.pet;local now=os.clock()+(delay or 0)
 if(not pet or pet.destroyed)and kind~="cheer"then self.pendingPlayReaction={kind=kind,at=now};return false end
 if not pet or pet.destroyed or self.focusing then return false end
 if not PetReactions.trigger(pet,kind,now)then return false end
 pet.poseDirty=true;pet.model:SetAttribute("PlayReaction",kind)
 if kind~="loss"and self.shownPet and self.shownPet.cue and now-(self.lastCheerAudioAt or -math.huge)>=.6 then
  self.lastCheerAudioAt=now
  local cue,speed=self.shownPet.cue,if kind=="win"then 1.18 else 1.12
  if(delay or 0)>0 then task.delay(delay,function()if self.pet==pet and not self.destroyed then self.audio:play(cue,speed,.32)end end)
  else self.audio:play(cue,speed,.32)end
 end
 return true
end

function Room:reactPet(petting)
 if self.focusUI and self.focusUI.windowActive==false then return false end
	if self.focusTransitioning then return false end
	if not self.focusing or self.mode ~= "Room" or self.busy or self.overlayOpen() or GuiService.MenuIsOpen
		or self.menuOpen or UserInputService:GetFocusedTextBox()or not self.pet or not self.greetingCamera then return false end
	local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if self.greetingCamera.root ~= root or self.greetingCamera.camera ~= workspace.CurrentCamera then
		self:useRoomCamera(false)
		return false
	end
	local now = os.clock()
	if now - (self.lastReactionAt or -math.huge) < (if petting then 0.45 else 0.6) then return false end
	self.lastReactionAt = now
	-- Reactions stay in the already accepted camera shot. No replanning, movement,
	-- persistence mutation or reward event is involved in greeting/petting.
	if not self.pet.applyGardenPose then self.pet.affection=.9 end
	if not petting and not self.reduceEffects() then self.pet:greet() end
	if self.focusUI and self.focusUI.retireFocusHint then self.focusUI:retireFocusHint()end
	if not petting and now - (self.lastReactionAudioAt or -math.huge) >= 0.7 then
		self.lastReactionAudioAt = now
		self.audio:play(self.shownPet.cue, if petting then 1.04 else 1, if petting then 0.42 else 0.7)
	end
	return true
end

function Room:show(mode, animate)
	self.welcome.Visible = false
	-- v834: the deck's safe-area insets follow the shown mode (set under the shade, at the swap).
	if self.onShowMode then self.onShowMode(mode) end
	-- QA 2026-11-13 Q1: the world camera is frozen while the deck is up (DeckCameraLock);
	-- the Room path lets go first so the roam camera below starts from a Custom camera.
	if mode == "Room" and self.boardCamera then self.boardCamera:release() end
	-- QA v2 R2.1: the avatar never walks behind the Pocket Deck (W/S and Up/Down were free).
	MovementLock.shared():set("deck", mode ~= "Room")
	WorldInput.set("deck", mode ~= "Room")
	if mode == "Room" then
        self.endedRoomSerial=if self.progress:GetAttribute("RoundOver")==true then self.progress:GetAttribute("ResetId")else nil
		local meet = self.requestedPet ~= nil
		self.welcomeNext = nil
		local equipped = Pets.byId[self.progress:GetAttribute("CompanionId")]
		self:showPet(self.requestedPet or equipped)
		self.requestedPet = nil
		-- Back from a Pocket Deck round: a moment of joy and a happy coo (B2).
		if self.wasOnDeck and self.pet then
			self.pet.joyUntil=(self.pet.time or 0)+2.5;self.pet.pendingCoo="pet_coo_2"
		end
		self.wasOnDeck = nil
		self:useRoomCamera(animate,true)
		if meet then
			local epoch, visual = self.focusEpoch, self.pet
			task.delay(0.35, function()
				if not self.destroyed and self.mode == "Room" and self.target == "Room" and self.pet == visual
					and self.focusEpoch == epoch then self:focusPet() end
			end)
		end
	else
		if self.arrivalPlacementPending then self.returnRoamShot=nil end
		self.arrivalPlacementPending=nil
		if self.mode=="Room"or self.pet then self.wasOnDeck=true end
		self.companions:clear()
		if self.pet then
			self.pet.focusPose=false
			self.pet:destroy()
			self.pet = nil
		end
  if self.affection then self.affection:setPet(nil)end
		self.petPrompt, self.petClick, self.petTarget, self.focusMotion = nil, nil, nil, nil
		-- v834 phone notes: while roaming, savedCamera still held the view from when the
		-- player last came back to the garden, and restoreCamera snapped the camera back to
		-- it as the deck opened (8+ studs). Only a pet focus or greeting shot, which we
		-- drive, goes back to its saved view; a roaming camera stays exactly where it is.
		if not(self.focusing or self.greetingCamera or self.focusTransitioning)then self.savedCamera=nil end
		self:restoreCamera()
		self.boardCamera = self.boardCamera or require(script.Parent.DeckCameraLock).new()
		self.boardCamera:freeze(workspace.CurrentCamera)
		-- v834 phone notes: the world behind the see-through deck stays exactly where the
		-- player opened it. The frozen camera keeps its view; it is no longer parked over the
		-- avatar (the 2026-11-14 follow-up), which read as the camera jumping on open.
		-- QA v685 D1: only the first open, before the avatar exists, has no view worth
		-- keeping; then the camera is parked on the avatar once it spawns and held there.
		local _,parkRoot=self:cameraIdentity()
		if not parkRoot then
			self.boardCamera:hold(function()local _,root=self:cameraIdentity();return root and root.Position end,require(ReplicatedStorage.Shared.HollowWorldLayout).Hub)
		end
	end
	self.menuOpen = false
	self:updateControls()
	self.board.Visible = mode == "Board"
	if mode == "Room" and string.match(UserInputService:GetLastInputType().Name, "^Gamepad") then
		GuiService.SelectedObject = self.controls.OpenHandheld
	elseif mode == "Board" and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(self.controls) then
		GuiService.SelectedObject = nil
	end
end

function Room:setBusy(value)
	if self.busy==value then return end
	self.busy=value
	if self.onPresentationOwnerChanged then self.onPresentationOwnerChanged()end
end
-- Initial entry and replicated mode changes share one runner/input lock.
function Room:driveModes(initial)
	if self.busy or self.destroyed then return end
	self.switchEpoch=(self.switchEpoch or 0)+1
	local epoch=self.switchEpoch
	self:setBusy(true)
	task.spawn(function()
		local token
		local ok,problem=pcall(function()
			local first=initial == true
			while not self.destroyed and self.switchEpoch==epoch and (first or self.mode~=self.target) do
				local destination=self.target
				token=self.transition:begin(destination=="Board",if first then "initial" else "arrival")
				if token then
					if self.mode=="Room" then self:cancelCameraTween() end
					self.transition:cover(not first and self.mode=="Board",token)
				end
				if self.destroyed or self.switchEpoch~=epoch then return end
                if destination=="Board"and self.boardContentReady then
                    self.transition:setContentCover(true)
                    while not self.destroyed and self.switchEpoch==epoch and self.target==destination
                        and not self.boardContentReady(self.endedRoomSerial)do task.wait()end
                    if self.destroyed or self.switchEpoch~=epoch then return end
                end
				-- DECK-FEEL-BRIEF 1 (init.client sets it under Alive deckfeel): the first open after loading hands the
				-- loading screen's sky straight to the shade before the handheld rises (bounded wait).
				if first and destination=="Board" and self.beforeFirstReveal then
					pcall(self.beforeFirstReveal)
					if self.destroyed or self.switchEpoch~=epoch then return end
				end
				-- A replicated destination can change while the curtain is moving.
				if self.target==destination then
					local changed=self.mode~=destination
					if changed and self.mode=="Room" and destination=="Board" then self:captureReturnRoam() end
					self.mode=destination
					self:show(destination,token~=nil and self.transition:owns(token))
                    self.transition:setContentCover(false)
                    if destination=="Board"then self.endedRoomSerial=nil end
					if changed and destination=="Room" and not self.overlayOpen() and not GuiService.MenuIsOpen then
						self.audio:play(self.shownPet.cue)
					end
					if token then self.transition:reveal(destination=="Board",token)
					elseif destination=="Board" and self.mode=="Board" then self.transition:stillBoot(if first then "initial" else "arrival") end
					-- Keep Meet/focus from snapshotting an unfinished lounge camera move.
					if self.cameraTween and self.cameraTween.PlaybackState==Enum.PlaybackState.Playing then
						self.cameraTween.Completed:Wait()
					end
				else
					self.transition:setContentCover(false)
					self.transition:hide(token)
				end
				first=false
			end
		end)
		if self.switchEpoch~=epoch or self.destroyed then return end
		self.transition:setContentCover(false)
		if token then self.transition:hide(token) end
		self:setBusy(false)
		self:updateControls()
		if not ok then
			warn("Pocket Deck presentation:",problem)
			-- Code review (beta 50): a failed open never leaves the garden's clicks blocked: hold only while the deck shows
			WorldInput.set("deck",self.mode~=nil and self.mode~="Room")
		end
	end)
end

function Room:setMode(mode)
	if mode~="Room" then
		if self.arrivalPlacementPending then self.returnRoamShot=nil end
		self.arrivalPlacementPending=nil
	end
	if self.target~=mode then self.lastSwitchAt=os.clock() end
	self.target=mode
	self:holdWorldInput()
	if mode~="Room"and self.dashHeld then self:leaveDash()end
	self.transition:refresh()
	if mode~="Room" and self.focusing then self:useRoomCamera(false) end
	if not self.busy and self.mode~=mode then self:driveModes(false) end
end

-- Beta 49 note 4 (WorldInput "deck"): held from the first frame of an open (the shade over the garden) until the garden
-- is shown again (show("Room") at the close's swap); a switch back to the garden before any swap lets go at once.
function Room:holdWorldInput()
	WorldInput.set("deck", self.target ~= "Room" or (self.mode ~= nil and self.mode ~= "Room"))
end

function Room:startPresentation(mode)
	self.target=mode
	self:holdWorldInput()
	self:driveModes(true)
end

function Room:destroy()
	if self.destroyed then return end
	if self.boardCamera then self.boardCamera:release() end
	MovementLock.shared():release("deck")
	WorldInput.set("deck", false)
	if self.cameraClamp then self.cameraClamp:destroy();self.cameraClamp=nil end
	if self.mineMarker then self.mineMarker:destroy();self.mineMarker=nil end
	if self.petCome then self.petCome:destroy();self.petCome=nil end
	if self.grow then self.grow:destroy();self.grow=nil end -- slice G2
	if self.away then self.away:destroy();self.away=nil end -- retention slice 9
	if self.ping then self.ping:destroy();self.ping=nil end -- retention slice 8
	if self.pot then self.pot:destroy();self.pot=nil end -- batch 2 lane A
	if self.moments then self.moments:destroy();self.moments=nil end -- slice M1
	self.petCamera=nil
 if self.care then self.care:destroy();self.care=nil end
 if self.careArms then self.careArms:destroy();self.careArms=nil end
 if self.coos then self.coos:destroy();self.coos=nil end
	self.destroyed = true
 if self.focusKey then self.focusKey:destroy();self.focusKey=nil end
 if self.petContactIntent then self.petContactIntent:destroy()end
	if self.focusTransition then self.focusTransition:destroy()end
	if self.toyPrompt then self.toyPrompt:destroy();self.toyPrompt=nil end
	if self.garden then self.garden:destroy()end
 if self.park then self.park:destroy();self.park=nil end
 if self.inspect then self.inspect:destroy();self.inspect=nil end
 if self.guests then self.guests:destroy();self.guests=nil end
	if self.gardenToy then self.gardenToy:destroy();self.gardenToy=nil end
 if self.affection then self.affection:destroy()end
	if self.ambience then self.ambience:destroy();self.ambience=nil end
	self.arrivalUnplaced=nil
	self.arrivalPlacementPending=nil
	self.returnRoamShot=nil
	self.switchEpoch=(self.switchEpoch or 0)+1
	self.focusEpoch = (self.focusEpoch or 0) + 1
	self:restoreCamera()
	for _, connection in ipairs(self.connections) do connection:Disconnect() end
	table.clear(self.connections)
	if self.stations then self.stations:destroy() end
	self.companions:clear()
	if self.pet then self.pet:destroy(); self.pet = nil end
	self.petPrompt, self.petClick, self.petTarget = nil, nil, nil
	self.focusUI:destroy()
	self.controls:Destroy()
	self.transition:hide()
	if self.transition.contentCover then self.transition.contentCover:Destroy()end
	self.transition.shade:Destroy()
end

return Room
