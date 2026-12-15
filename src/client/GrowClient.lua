-- Growing up on the client (slice G2, artifacts/handoff-2026-12/FABLE-BRIEFS.md 1.2-1.4; PLAN-G2-M1-R1 G2's architect
-- table wins). Snapshot-driven: it reads `public.grow` (the owner's) and the appearance token's `grow` (everyone's), never
-- the switch, so with `grow` off (no key anywhere) nothing here draws, holds or sends: live is today exactly.
--   hold      my own pet stays at its celebrated stage (`seen`) until its moment plays (one a join, row 6)
--   moment    on a free garden roam: the look and coo, the stretch, a puff that hides the rebuild at the new size, the
--             chime, a hop, then the card. Reduced Motion: no stretch or hop, the rebuild, the chime, the card.
--   card      before and after on one ground line (two clones in one viewport), "{name} grew!", "Day {n} with you",
--             "Now a {stage}", "Aww!"; closes itself after 8 s, a tap outside closes it
--   Pets page five leaf pips on each owned pet's card, "{stage} · Day {n}" and the next stage's day in the pane
-- Pure rules (model, entry, hold, paneText, cardModel, pips, weights) are covered by scripts/GrowClient.spec.lua.
-- Built and owned by RoomView (Room.new, garden1Step, showPet), never in init.client (its register limit).
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local Shared=ReplicatedStorage.Shared
local UICopy=require(Shared.UICopy)
local Stages=require(Shared.GrowStages)
local Grow={}
Grow.Remote="HatchRequest"
Grow.Action="growSeen"
Grow.CardSeconds=8      -- brief 1.3: the card closes itself
Grow.ArrivalSeconds=3   -- the pet shown at least this long before a moment (after the arrival run)
Grow.Near=14            -- studs between the player and the pet for a moment
Grow.CardWait=20        -- code review 3: the card waits this long for a free screen after the moment, else it is skipped
Grow.ResendSeconds=5    -- `seen` still lower in the snapshot this long after a send: send again
Grow.CheckEvery=.25
-- Brief 1.3's clock (s) and cues (BoardAudio names; a missing cue plays nothing)
Grow.Clock=table.freeze({stretch=.4,hold=1.6,puff=1.75,hop=1.9,card=2.6})
Grow.Cues=table.freeze({creak={"asmr_creak_long_a",1.15,.45},pop={"asmr_pop_a",1,.6},chime={"tip_chime_1",1,.3},
	chimeHigh={"tip_chime_1",2^(7/12),.3},rise={"screen_rise",1,.2}})
Grow.Color=table.freeze({cream=Color3.fromHex("#FFF4DC"),ink=Color3.fromHex("#15143A"),soft=Color3.fromHex("#6B6A8A"),
	leaf=Color3.fromHex("#FFC14D"),well=Color3.fromHex("#E9E1CC"),heart=Color3.fromHex("#FF6F91")})
-- Brief 1.2, Newborn's day table (wave 0: no wave yet); every other stage is today's table (the stage moves are a later pass)
Grow.NewbornDay=table.freeze({yawn=26,sit=24,look=20,wiggle=10,stretch=8,sneeze=8,scratch=4,wave=0})

local function stageOk(v)return Stages.valid(v)end
local function dayOk(v)return type(v)=="number"and v==v and v>=1 and v%1==0 and v<1e7 end

-- ── Pure ─────────────────────────────────────────────────────────────────────────────────────────────────────────
-- The checked view of public.grow, or nil (no key: off). {pets = {[id] = {day, stage, seen, next}}}
function Grow.model(snapshot)
	local g=type(snapshot)=="table"and snapshot.grow or nil
	if type(g)~="table"or type(g.pets)~="table"then return nil end
	local pets={}
	for id,e in pairs(g.pets)do
		if type(id)=="string"and type(e)=="table"and dayOk(e.day)and stageOk(e.stage)then
			local seen=if stageOk(e.seen)then e.seen else e.stage
			pets[id]={day=e.day,stage=e.stage,seen=seen,next=if dayOk(e.next)then e.next else nil}
		end
	end
	return {pets=pets}
end
function Grow.entry(snapshot,id)
	local m=Grow.model(snapshot)
	return m and m.pets[id]or nil
end
-- The stage to hold my pet at (its celebrated one) while its moment is owed and not played; nil: draw the token's.
-- `done` = {[id] = stage played this join}.
function Grow.hold(entry,done,id)
	if not entry or entry.stage<=entry.seen then return nil end
	if type(done)=="table"and type(done[id])=="number"and done[id]>=entry.stage then return nil end
	return entry.seen
end
function Grow.stageName(stage)return UICopy.get("grow.stage."..tostring(if stageOk(stage)then stage else 1))end
-- The Pets page pane line: "{stage} · Day {n}", then "Next: {stage} on Day {day}" (Old pal: its own line). nil: off.
function Grow.paneText(entry)
	if not entry then return nil end
	if entry.stage>=Stages.Max then return UICopy.get("grow.last")end
	local text=UICopy.get("grow.pane",{stage=Grow.stageName(entry.stage),n=entry.day})
	if entry.next then text..="   "..UICopy.get("grow.next",{stage=Grow.stageName(entry.stage+1),day=entry.next})end
	return text
end
-- Five pips, filled up to the stage.
function Grow.pips(stage)
	local out={}
	for i=1,Stages.Max do out[i]=stageOk(stage)and i<=stage end
	return out
end
-- The card: {title, day, now, from = {stage, name}, to = {stage, name}}.
function Grow.cardModel(entry,petName,from)
	if not entry then return nil end
	local name=if type(petName)=="string"and petName~=""then petName else UICopy.get("pet.unnamed")
	from=if stageOk(from)then from else entry.seen
	return {title=UICopy.get("grow.title",{name=name}),day=UICopy.get("grow.day",{n=entry.day}),
		now=if entry.stage>=Stages.Max then UICopy.get("grow.nowLast")else UICopy.get("grow.now",{stage=Grow.stageName(entry.stage)}),
		from={stage=from,name=Grow.stageName(from)},to={stage=entry.stage,name=Grow.stageName(entry.stage)}}
end
-- The idle beat weights a stage's pet uses (visual.beatWeights; nil: today's tables).
function Grow.weights(stage)
	if stage==1 then return {day=Grow.NewbornDay}end
	return nil
end
-- The stage a created pet draws at: an explicit option (RoomView's hold) first, else the token's `grow`; nil: today.
function Grow.stageFor(appearance,options)
	local held=type(options)=="table"and options.growStage or nil
	if stageOk(held)then return held end
	local token=type(appearance)=="table"and appearance.grow or nil
	return if stageOk(token)then token else nil
end

-- ── Pets page: the leaf pips on a pet card (CompanionsHub.buildSelector) ─────────────────────────────────────────────
function Grow.cardPips(parent,x,y,state,petId)
	local entry=Grow.entry(state,petId)
	if not entry or typeof(parent)~="Instance"then return nil end
	local row=Instance.new("Frame")
	row.Name="GrowPips";row.BackgroundTransparency=1;row.Position=UDim2.fromOffset(x,y);row.Size=UDim2.fromOffset(5*8+4*4,8)
	row.ZIndex=(parent:IsA("GuiObject")and parent.ZIndex or 1)+1
	for i,on in ipairs(Grow.pips(entry.stage))do
		local pip=Instance.new("Frame")
		pip.Name="Pip"..i;pip.BorderSizePixel=0;pip.Size=UDim2.fromOffset(8,8);pip.Position=UDim2.fromOffset((i-1)*12,0)
		pip.Rotation=45;pip.ZIndex=row.ZIndex
		pip.BackgroundColor3=if on then Grow.Color.leaf else Grow.Color.well
		local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(.5,0);corner.Parent=pip
		pip.Parent=row
	end
	row:SetAttribute("Stage",entry.stage)
	row.Parent=parent
	return row
end

-- ── The controller (RoomView owns it) ──────────────────────────────────────────────────────────────────────────────
local Ctrl={};Ctrl.__index=Ctrl
Grow.Ctrl=Ctrl
-- room: the RoomView (pet, shownPet, garden, progress, audio, showPet, playBeat, cheerPet, mineMarker, garden1Blocked).
-- deps (optional): snapshot() (the owner snapshot), send(pet, stage), reduced(), gui() -> PlayerGui, now().
function Grow.new(room,deps)
	deps=deps or {}
	local self=setmetatable({room=room,d=deps,done={},sent={},played=false,checkAt=-math.huge},Ctrl)
	self.snapshot=deps.snapshot or function()return require(script.Parent.OwnerSnapshot).read()end
	self.now=deps.now or os.clock
	Grow.current=self
	return self
end
-- Code review 2 (DaysClient skips its "Day n!" pop on a join that plays a growth moment): true while my shown pet has a
-- moment owed this join, plays it, or its card is up. False with the switch off (no public.grow: no hold).
function Grow.owed()
	local c=Grow.current
	if not c or c.destroyed then return false end
	if c.playing or(c.cardGui~=nil and c.cardGui.Parent~=nil)then return true end
	local shown=c.room and c.room.shownPet
	return type(shown)=="table"and type(shown.id)=="string"and c:hold(shown.id)~=nil
end
-- Code review 3: a screen over the garden that the moment and its card never play under: Roblox's menu, the Days card
-- and pop, a gift or nest reveal (GiftStage), a hatch reveal stage, a coach / how-it-works card. Each read is pcall'd.
local function tryTrue(fn)local ok,v=pcall(fn);return ok and v==true end
function Grow.screenUp(gui)
	if tryTrue(function()return game:GetService("GuiService").MenuIsOpen end)then return true end
	if typeof(gui)=="Instance"and(gui:FindFirstChild("DaysCard")or gui:FindFirstChild("DaysPop"))then return true end
	if tryTrue(function()return require(script.Parent.GiftStage).isOpen()end)then return true end
	if tryTrue(function()return require(script.Parent.HowItWorks).isOpen()end)then return true end
	return tryTrue(function()
		return require(script.Parent.HudChips).revealUp({require(script.Parent.HatchItemStage).live,require(script.Parent.RevealStage).live},
			require(script.Parent.CelebrationKit).onScreen)
	end)
end
function Ctrl:gui()
	if self.d.gui then return self.d.gui()end
	local ok,gui=pcall(function()return Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")end)
	return if ok then gui else nil
end
function Ctrl:entry(id)return Grow.entry(self.snapshot(),id)end
-- RoomView.showPet: the stage to hold `id` at, or nil.
function Ctrl:hold(id)return Grow.hold(self:entry(id),self.done,id)end
function Ctrl:reduced()
	if self.d.reduced then local ok,r=pcall(self.d.reduced);return ok and r==true end
	local room=self.room
	return(room.reduceEffects and room.reduceEffects()==true)or game:GetService("GuiService").ReducedMotionEnabled==true
end
function Ctrl:send(id,stage)
	self.sent[id]={stage=stage,at=self.now()}
	if self.d.send then pcall(self.d.send,id,stage);return end
	pcall(function()
		ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(Grow.Remote):FireServer(Grow.Action,{pet=id,stage=stage})
	end)
end
-- Free for the moment: the garden roam, nothing holding the pet, the pet shown a while and near me (brief 1.3: never
-- during onboarding, a hatch, focus, care, the deck, the dash, the park or a lead). forCard (code review 3, re-checked
-- right before the card opens): the same screens, without the arrival time and the distance.
function Ctrl:free(forCard)
	local r=self.room
	if r.destroyed or r.mode~="Room"or r.target~="Room"or r.busy or r.focusing or r.focusTransitioning or r.menuOpen then return false end
	if r.overlayOpen and r.overlayOpen()then return false end
	if(self.d.screenUp or Grow.screenUp)(self:gui())then return false end
	if r.arrivalPlacementPending or r.dashHeld~=nil then return false end
	if r.garden1Blocked and r:garden1Blocked()then return false end
	if r.controls and r.controls.Visible~=true then return false end
	local actor=r.ownActor
	if actor~=nil and(actor.parkId~=nil or actor.care~=nil or actor.lead~=nil)then return false end
	if forCard then return true end
	if self.now()-(self.shownAt or math.huge)<Grow.ArrivalSeconds then return false end
	local pet=r.pet
	local character=Players.LocalPlayer and Players.LocalPlayer.Character
	local root=character and character:FindFirstChild("HumanoidRootPart")
	if not pet or not pet.origin or not root then return false end
	return(root.Position-pet.origin).Magnitude<=Grow.Near
end
-- Held for a plain rebuild (the PetScale rule: focus, care, the dash, the deck, a park).
function Ctrl:held()
	local r=self.room
	local actor=r.ownActor
	return(r.garden1Blocked and r:garden1Blocked())or r.busy or(actor~=nil and(actor.parkId~=nil or actor.care~=nil))
end
-- The stage my pet should be drawn at now (held, else the token's).
function Ctrl:want(id)
	local hold=self:hold(id)
	if hold then return hold end
	local a=self.room.garden and self.room.garden:appearance(self.room.progress,id)
	return Grow.stageFor(a,nil)
end
function Ctrl:step()
	local r=self.room
	local pet,shown=r.pet,r.shownPet
	if self.playing or not pet or not shown then return end
	if pet~=self.lastPet then self.lastPet=pet;self.shownAt=self.now()end
	local now=self.now()
	if now-self.checkAt<Grow.CheckEvery then return end
	self.checkAt=now
	local id=shown.id
	local entry=self:entry(id)
	-- a send the snapshot has not shown yet: again after ResendSeconds (Busy at the server, a dropped event)
	local sent=self.sent[id]
	if sent and entry and entry.seen<sent.stage and now-sent.at>=Grow.ResendSeconds then self:send(id,sent.stage)end
	if entry and Grow.hold(entry,self.done,id)and not self.played and self:free()then self:play(id,entry);return end
	local want=self:want(id)
	-- never a shrink: a pet already drawn above its held stage (built before the snapshot came) stays as it is
	local hold=Grow.hold(entry,self.done,id)
	if hold and pet.growStage and pet.growStage>hold then want=pet.growStage end
	if want~=pet.growStage and not self:held()then r:showPet(shown)end
end
function Ctrl:cue(name)
	local c=Grow.Cues[name]
	local audio=self.room.audio
	if c and audio and audio.play then pcall(audio.play,audio,c[1],c[2],c[3])end
end
function Ctrl:play(id,entry)
	self.played=true;self.playing=true
	task.spawn(function()
		local ok,problem=pcall(self.run,self,id,entry)
		self.playing=false
		if not ok then
			warn("[Grow] moment: "..tostring(problem))
			self.done[id]=entry.stage
			if self.sent[id]==nil then self:send(id,entry.stage)end
		end
	end)
end
-- One clone of the drawn pet, facing +Z, its ground at y = 0 (for the card's viewport). `stage`: drawn as that stage's
-- size (Model:ScaleTo about its pivot) when the pet is drawn at another.
local function cloneFacing(pet,stage)
	local model=pet and pet.model
	local body=model and model.PrimaryPart
	if not body or not pet.origin then return nil end
	local look=Vector3.new(body.CFrame.LookVector.X,0,body.CFrame.LookVector.Z)
	if look.Magnitude<1e-3 then look=Vector3.zAxis end
	local frame=CFrame.lookAt(pet.origin,pet.origin+look.Unit)
	local rel=frame:ToObjectSpace(model:GetPivot())
	local copy=model:Clone()
	if not copy then return nil end
	for _,d in ipairs(copy:GetDescendants())do
		if d:IsA("ProximityPrompt")or d:IsA("ClickDetector")or d:IsA("BillboardGui")or d:IsA("Script")or d:IsA("LocalScript")then d:Destroy()end
	end
	if Stages.valid(stage)and stage~=pet.growStage and type(pet.worldScale)=="number"and pet.worldScale>0 then
		local k=Stages.world(pet.poseScale or pet.worldScale,stage)/pet.worldScale
		if math.abs(k-1)>1e-3 and pcall(copy.ScaleTo,copy,copy:GetScale()*k)then rel=CFrame.new(rel.Position*k)*rel.Rotation end
	end
	return copy,rel
end
function Ctrl:run(id,entry)
	local r=self.room
	local reduced=self:reduced()
	local pet=r.pet
	local from=entry.seen
	local before,beforeRel=nil,nil
	pcall(function()before,beforeRel=cloneFacing(pet,from)end)
	local start=self.now()
	local function waitUntil(t)
		while self.now()-start<t do task.wait()if r.destroyed then error("room gone",0)end end
	end
	if not reduced then
		if r.mineMarker then pcall(r.mineMarker.pop,r.mineMarker)end
		if r.shownPet and r.shownPet.cue and r.audio then pcall(r.audio.play,r.audio,r.shownPet.cue,1.1,.3)end
		waitUntil(Grow.Clock.stretch)
		pcall(r.playBeat,r,"stretch")
		self:cue("creak")
		waitUntil(Grow.Clock.puff)
		if r.pet and r.pet.origin then pcall(function()require(script.Parent.PetPoof).play(r.pet.origin,nil,false)end)end
	end
	-- under the puff: the rebuild at the new size (the hold lets go), the pop, the two-note chime, one tick
	self.done[id]=entry.stage
	if not self:held()then r:showPet(r.shownPet)end
	self:cue("pop");self:cue("chime")
	task.delay(.09,function()self:cue("chimeHigh")end)
	pcall(function()
		local Haptics=require(script.Parent.Haptics)
		Haptics.play("grow",Haptics.pattern("Small",4,{{.6,.6,40}}))
	end)
	self:sparkles(r.pet)
	if not reduced then
		waitUntil(Grow.Clock.hop)
		pcall(r.cheerPet,r,"win")
	end
	waitUntil(if reduced then .4 else Grow.Clock.card)
	self:send(id,entry.stage)
	local after,afterRel=nil,nil
	pcall(function()after,afterRel=cloneFacing(r.pet,entry.stage)end)
	local name=nil
	pcall(function()name=r:shownName()end)
	-- code review 3: never over a screen that opened during the moment; the card waits for a free garden, else is skipped
	local waitedFrom=self.now()
	while not self:free(true)do
		if r.destroyed or self.now()-waitedFrom>=Grow.CardWait then return end
		task.wait(.25)
	end
	self:card(Grow.cardModel(entry,name,from),before,beforeRel,after,afterRel)
end
-- 12 sparkles in the pet's secondary colour (brief 1.3), a local emitter gone in 1.5 s. Reduced Effects: none.
function Ctrl:sparkles(pet)
	if self:reduced()or not pet or not pet.origin then return end
	pcall(function()
		local part=Instance.new("Part")
		part.Name="GrowSparkles";part.Anchored=true;part.CanCollide=false;part.CanQuery=false;part.CanTouch=false
		part.Transparency=1;part.Size=Vector3.new(1.4,1.4,1.4);part.CFrame=CFrame.new(pet.origin+Vector3.new(0,1.2,0))
		local e=Instance.new("ParticleEmitter")
		e.Texture="rbxasset://textures/particles/sparkles_main.dds";e.Rate=0;e.LightInfluence=0
		e.Color=ColorSequence.new(pet.secondaryColor or Grow.Color.leaf)
		e.Lifetime=NumberRange.new(.5,.8);e.Speed=NumberRange.new(2,4);e.SpreadAngle=Vector2.new(180,180)
		e.Size=NumberSequence.new(.25,0);e.Parent=part
		part.Parent=workspace
		e:Emit(12)
		game:GetService("Debris"):AddItem(part,1.5)
	end)
end

-- ── The card ───────────────────────────────────────────────────────────────────────────────────────────────────────
local function make(class,parent,props)
	local o=Instance.new(class)
	for k,v in pairs(props or {})do o[k]=v end
	o.Parent=parent
	return o
end
local function label(parent,name,size,color,props)
	local l=make("TextLabel",parent,{Name=name,BackgroundTransparency=1,Font=Enum.Font.FredokaOne,TextSize=size,TextColor3=color,
		TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Center,AutoLocalize=false})
	for k,v in pairs(props or {})do l[k]=v end
	return l
end
function Ctrl:card(spec,before,beforeRel,after,afterRel)
	if not spec then return end
	local gui=self:gui()
	if typeof(gui)~="Instance"then return end
	if self.cardGui then self.cardGui:Destroy()end
	local screen=make("ScreenGui",gui,{Name="GrowCard",ResetOnSpawn=false,DisplayOrder=30,IgnoreGuiInset=true})
	self.cardGui=screen
	local away
	local function close()
		if away then away:Disconnect();away=nil end
		if screen.Parent then screen:Destroy()end
	end
	local panel=make("Frame",screen,{Name="Panel",AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-96),Size=UDim2.fromOffset(320,264),
		BackgroundColor3=Grow.Color.cream,BackgroundTransparency=.04,Active=true})
	-- code review 3: a click-away that never sinks the tap (no full-screen button): the first tap or camera drag outside
	-- the panel still reaches the garden, and closes the card
	pcall(function()
		local inset=game:GetService("GuiService"):GetGuiInset()
		away=game:GetService("UserInputService").InputBegan:Connect(function(input)
			local kind=input.UserInputType
			if kind~=Enum.UserInputType.MouseButton1 and kind~=Enum.UserInputType.Touch then return end
			local p=Vector2.new(input.Position.X,input.Position.Y)+inset
			local a,s=panel.AbsolutePosition,panel.AbsoluteSize
			if p.X<a.X or p.Y<a.Y or p.X>a.X+s.X or p.Y>a.Y+s.Y then close()end
		end)
	end)
	screen.Destroying:Connect(function()if away then away:Disconnect();away=nil end end)
	make("UICorner",panel,{CornerRadius=UDim.new(0,18)})
	make("UIStroke",panel,{Color=Grow.Color.ink,Thickness=2,Transparency=.2})
	-- before and after on one ground line: both clones in one viewport, one camera
	local view=make("ViewportFrame",panel,{Name="Portraits",Position=UDim2.fromOffset(12,10),Size=UDim2.fromOffset(296,124),
		BackgroundTransparency=1,LightDirection=Vector3.new(-.4,-1,-.6),Ambient=Color3.fromRGB(200,196,190)})
	pcall(function()
		local camera=make("Camera",view,{FieldOfView=30})
		view.CurrentCamera=camera
		local width,height=0,0
		local placed={}
		for i,item in ipairs({{before,beforeRel},{after,afterRel}})do
			local model,rel=item[1],item[2]
			if model and rel then
				local _,size=model:GetBoundingBox()
				width=math.max(width,size.X);height=math.max(height,size.Y)
				placed[i]=model
				model.Parent=view
			end
		end
		local gap=math.max(width,.5)*.85
		for i,item in ipairs({{before,beforeRel},{after,afterRel}})do
			local model,rel=item[1],item[2]
			if model and rel then model:PivotTo(CFrame.lookAt(Vector3.new(if i==1 then -gap else gap,0,0),Vector3.new(if i==1 then -gap else gap,0,1))*rel)end
		end
		local span=math.max(gap*2+width,height*2.4)
		local distance=span*.5/math.tan(math.rad(15))*1.05
		camera.CFrame=CFrame.lookAt(Vector3.new(0,height*.5,distance),Vector3.new(0,height*.5,0))
	end)
	label(panel,"Arrow",22,Grow.Color.soft,{Position=UDim2.fromOffset(140,58),Size=UDim2.fromOffset(40,28),Text="→"})
	label(panel,"From",13,Grow.Color.soft,{Position=UDim2.fromOffset(12,134),Size=UDim2.fromOffset(148,16),Text=spec.from.name})
	label(panel,"To",13,Grow.Color.ink,{Position=UDim2.fromOffset(160,134),Size=UDim2.fromOffset(148,16),Text=spec.to.name})
	label(panel,"Title",24,Grow.Color.ink,{Position=UDim2.fromOffset(12,154),Size=UDim2.fromOffset(296,28),Text=spec.title,TextScaled=true})
	local fit=make("UITextSizeConstraint",panel.Title,{MaxTextSize=24,MinTextSize=14});local _=fit
	label(panel,"Day",15,Grow.Color.soft,{Position=UDim2.fromOffset(12,182),Size=UDim2.fromOffset(296,18),Text=spec.day})
	label(panel,"Now",16,Grow.Color.ink,{Position=UDim2.fromOffset(12,200),Size=UDim2.fromOffset(296,20),Text=spec.now})
	local ok=make("TextButton",panel,{Name="Aww",AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-10),Size=UDim2.fromOffset(120,30),
		BackgroundColor3=Grow.Color.ink,TextColor3=Grow.Color.cream,Font=Enum.Font.FredokaOne,TextSize=16,Text=UICopy.get("grow.ok"),AutoLocalize=false})
	make("UICorner",ok,{CornerRadius=UDim.new(1,0)})
	ok.Activated:Connect(close)
	-- the rise from the bottom (Reduced Motion: in place)
	if not self:reduced()then
		panel.Position=UDim2.new(.5,0,1,40)
		pcall(function()
			game:GetService("TweenService"):Create(panel,TweenInfo.new(.35,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=UDim2.new(.5,0,1,-96)}):Play()
		end)
	end
	self:cue("rise")
	task.delay(Grow.CardSeconds,close)
end
function Ctrl:destroy()
	if self.cardGui then self.cardGui:Destroy();self.cardGui=nil end
	self.playing=false;self.destroyed=true
	if Grow.current==self then Grow.current=nil end
end
return Grow
