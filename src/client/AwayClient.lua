-- Away finds on the client (retention slice 9; artifacts/handoff-2026-12/FABLE-BRIEFS-RETENTION.md 2, PLAN-RETENTION row 9
-- wins). Snapshot-driven: it reads `public.away.open` (a find the server already PAID at load and the player has not
-- opened), never the switch, so with `awayfinds` off (no key) nothing here draws, sends or listens: live is today.
--   carry   my pet carries a leaf bundle in its mouth (its arrival run included); the bundle rides in front of its body
--   drop    once the garden is free and my pet is near me (or it sat at my feet after the run): the bundle drops in front
--           of it (one bounce), a muffled coo, "Look what I found!" over the pet, a light haptic tick
--   open    a tap on the bundle (its ProximityPrompt: E, X on a pad, a touch on its button; or a click/tap on the bundle):
--           the leaves open, the thing sits inside for 1 s, a sparkle pop, the rail line "{pet} found {thing} while you
--           were away! +{count} ★", a medium haptic tick, and "awaySeen" to the server (memory only there; the lease renew
--           saves it). The Stars were paid at load: the open shows them, it never pays.
--   again   not tapped within PickUpSeconds: the pet picks it back up and carries it; it can be opened any time this
--           session. Not opened at all: the snapshot shows it again next join. Never lost.
-- Never a modal, a locked camera or a stopped player. Pure rules (model, line, thing, phase) are covered by
-- scripts/AwayFinds.spec.lua. Built and owned by RoomView (Room.new, garden1Step), never in init.client (its register limit).
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local Shared=ReplicatedStorage.Shared
local UICopy=require(Shared.UICopy)
local Away={}
Away.Remote="HatchRequest"
Away.Action="awaySeen"
Away.Things=table.freeze({pebble=true,acorn=true,feather=true,shell=true,leaf=true})
Away.Near=10            -- studs between my pet and me for the drop
Away.DropAhead=1.6      -- studs in front of the pet's body the bundle lands
Away.PickUpSeconds=20   -- not tapped: the pet picks it back up
Away.RevealSeconds=1    -- the thing sits in the open leaves
Away.BubbleSeconds=3
Away.ArrivalSeconds=2   -- my pet shown at least this long before a drop (the arrival run first)
Away.ResendSeconds=5
Away.CheckEvery=.2
Away.Scale=1            -- the bundle's scale (slice 11's treat uses 0.6)
Away.Color=table.freeze({leaf=Color3.fromHex("#5E8C3A"),leafDark=Color3.fromHex("#476D2B"),core=Color3.fromHex("#7FA653"),
	pebble=Color3.fromHex("#9A9A94"),acorn=Color3.fromHex("#8A5A2E"),cap=Color3.fromHex("#5E3B1C"),feather=Color3.fromHex("#F4F1EA"),
	shell=Color3.fromHex("#F3E3C8"),curl=Color3.fromHex("#E9C23E"),ink=Color3.fromHex("#15143A"),cream=Color3.fromHex("#FFF4DC"),
	star=Color3.fromHex("#FFD24A")})
-- Cues (BoardAudio names; a missing cue plays nothing): the muffled coo is the pet's own cue 3 semitones down (Fable's
-- away_mm.wav replaces it when it lands), the drop is the soft land, the open a rustle, the finds pop, then coin ticks.
Away.Cues=table.freeze({drop={"land",1.05,.22},rustle={"away_rustle",1,.35},pop={"snack_boost_sparkle",1,.45},
	tick={"count_blip",1.2,.18}})
Away.MuffledPitch=2^(-3/12)

-- ── Pure ─────────────────────────────────────────────────────────────────────────────────────────────────────────
local function count(v)return type(v)=="number"and v==v and v%1==0 and v>=1 and v<=255 end
-- The checked view of public.away, or nil (no key: the switch is off or the save has not graduated).
-- {today, paid, open = {day, stars, thing} | nil}
function Away.model(snapshot)
	local a=type(snapshot)=="table"and snapshot.away or nil
	if type(a)~="table"then return nil end
	local out={today=a.today,paid=a.paid==true}
	local o=a.open
	if type(o)=="table"and type(o.day)=="string"and #o.day<=16 and count(o.stars)then
		out.open={day=o.day,stars=o.stars,thing=if type(o.thing)=="string"and Away.Things[o.thing]then o.thing else "pebble"}
	end
	return out
end
-- The find to show (not opened this session), or nil. opened: {[day] = true}.
function Away.find(snapshot,opened)
	local m=Away.model(snapshot)
	local o=m and m.open
	if not o or(type(opened)=="table"and opened[o.day])then return nil end
	return o
end
function Away.thingText(thing)return UICopy.get("away.thing."..(if Away.Things[thing]then thing else "pebble"))end
-- The rail line for a find (pet: the name said).
function Away.line(find,pet)
	if type(find)~="table"then return nil end
	return UICopy.get("away.line",{pet=if type(pet)=="string"and pet~=""then pet else UICopy.get("pet.unnamed"),
		thing=Away.thingText(find.thing),count=find.stars})
end
-- The phase after `phase` (pure, the specs walk it). f: {find, pet, free, near, arrived, shownFor, tapped, droppedFor}.
--   none -> carry (a find and a pet) -> dropped (free and near, or arrived, after ArrivalSeconds) -> carried after
--   PickUpSeconds (the pet follows with it: no second drop, a tap opens it from its mouth); any -> opening on a tap;
--   no find -> none.
function Away.phase(phase,f)
	if type(f)~="table"or not f.find then return "none"end
	if phase=="opening"then return "opening"end
	if f.tapped then return "opening"end
	if not f.pet then return "none"end
	if phase=="none"or phase==nil then return "carry"end
	if phase=="carried"then return "carried"end
	if phase=="carry"then
		if f.free and(f.near or f.arrived)and(f.shownFor or 0)>=Away.ArrivalSeconds then return "dropped"end
		return phase
	end
	if phase=="dropped"then
		if(f.droppedFor or 0)>=Away.PickUpSeconds then return "carried"end
		return "dropped"
	end
	return phase
end

-- ── The bundle (parts only: three Leaf charm meshes folded round a 0.5 stud core; plain parts when the mesh is missing) ──
local function part(model,name,props)
	local p=Instance.new("Part")
	p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
	p.Material=Enum.Material.SmoothPlastic;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
	for k,v in pairs(props or {})do p[k]=v end
	p.Parent=model
	return p
end
local function ball(model,name,size,color)
	local p=part(model,name,{Size=size,Color=color})
	local mesh=Instance.new("SpecialMesh");mesh.MeshType=Enum.MeshType.Sphere;mesh.Parent=p
	return p
end
-- The thing inside, as parts relative to the core (offsets in studs, unscaled).
local function thingParts(model,thing)
	local C=Away.Color
	local out={}
	if thing=="acorn"then
		table.insert(out,{ball(model,"Thing",Vector3.new(.22,.26,.22),C.acorn),CFrame.new(0,.02,0)})
		table.insert(out,{ball(model,"ThingCap",Vector3.new(.24,.12,.24),C.cap),CFrame.new(0,.15,0)})
	elseif thing=="feather"then
		table.insert(out,{part(model,"Thing",{Shape=Enum.PartType.Block,Size=Vector3.new(.05,.12,.42),Color=C.feather}),CFrame.Angles(0,0,math.rad(20))})
	elseif thing=="shell"then
		table.insert(out,{ball(model,"Thing",Vector3.new(.3,.12,.24),C.shell),CFrame.new()})
	elseif thing=="leaf"then
		table.insert(out,{ball(model,"Thing",Vector3.new(.34,.05,.18),C.curl),CFrame.Angles(0,math.rad(30),math.rad(15))})
	else
		table.insert(out,{ball(model,"Thing",Vector3.new(.26,.16,.2),C.pebble),CFrame.new()})
	end
	for _,item in ipairs(out)do item[1].Transparency=1 end
	return out
end
-- -> {model, core, leaves = {{part, closed (CFrame rel. core), open}}, thing = {{part, rel}}}
function Away.buildBundle(thing,scale)
	scale=scale or Away.Scale
	local C=Away.Color
	local model=Instance.new("Model");model.Name="AwayBundle"
	local core=ball(model,"Core",Vector3.new(.5,.5,.5)*scale,C.core)
	model.PrimaryPart=core
	local leaves={}
	for i=1,3 do
		local yaw=math.rad((i-1)*120)
		local leaf=nil
		pcall(function()
			local shape=require(script.Parent.CharmShapeModel).build("leaf",if i==2 then C.leafDark else C.leaf)
			if shape then
				require(script.Parent.CharmShapeModel).fit(shape,CFrame.identity,.62*scale)
				leaf=shape:FindFirstChildWhichIsA("BasePart")
				if leaf then leaf.Name="Leaf"..i;leaf.Parent=model;leaf.Material=Enum.Material.SmoothPlastic end
				shape:Destroy()
			end
		end)
		if not leaf then
			leaf=ball(model,"Leaf"..i,Vector3.new(.5,.08,.3)*scale,if i==2 then C.leafDark else C.leaf)
		end
		-- folded: each leaf stands up round the core and leans in over it; open: it lies back outwards
		local closed=CFrame.Angles(0,yaw,0)*CFrame.new(0,.06*scale,.2*scale)*CFrame.Angles(math.rad(-70),0,0)
		local open=CFrame.Angles(0,yaw,0)*CFrame.new(0,-.12*scale,.34*scale)*CFrame.Angles(math.rad(-8),0,0)
		table.insert(leaves,{part=leaf,closed=closed,open=open})
	end
	local inside=thingParts(model,thing)
	for _,item in ipairs(inside)do item[1].Size*=scale;item[2]=CFrame.new(0,.12*scale,0)*item[2]end
	return {model=model,core=core,leaves=leaves,thing=inside,scale=scale}
end
function Away.place(bundle,at,openK)
	openK=openK or 0
	bundle.core.CFrame=at
	for _,leaf in ipairs(bundle.leaves)do leaf.part.CFrame=at*leaf.closed:Lerp(leaf.open,openK)end
	for _,item in ipairs(bundle.thing)do item[1].CFrame=at*item[2]end
end

-- ── The controller (RoomView owns it) ──────────────────────────────────────────────────────────────────────────────
local Ctrl={};Ctrl.__index=Ctrl
Away.Ctrl=Ctrl
-- room: the RoomView (pet, shownPet, ownActor, audio, mode, target, focusing, controls, garden1Blocked, shownName).
-- deps (optional): snapshot(), send(day), reduced(), now(), holder() -> the parent for the bundle, rail(text).
function Away.new(room,deps)
	deps=deps or {}
	local self=setmetatable({room=room,d=deps,phase="none",opened={},sent={},checkAt=-math.huge},Ctrl)
	self.snapshot=deps.snapshot or function()return require(script.Parent.OwnerSnapshot).read()end
	self.now=deps.now or os.clock
	Away.current=self
	return self
end
function Ctrl:reduced()
	if self.d.reduced then local ok,r=pcall(self.d.reduced);return ok and r==true end
	local room=self.room
	return(room.reduceEffects and room.reduceEffects()==true)or game:GetService("GuiService").ReducedMotionEnabled==true
end
function Ctrl:cue(name,pitch)
	local c=Away.Cues[name]
	local audio=self.room.audio
	if c and audio and audio.play then pcall(audio.play,audio,c[1],pitch or c[2],c[3])end
end
function Ctrl:haptic(strength)
	pcall(function()
		local Haptics=require(script.Parent.Haptics)
		Haptics.play("away",Haptics.pattern("Small",3,{{strength,strength,if strength>.5 then 50 else 25}}))
	end)
end
-- The garden roam is free: nothing holding the pet, no screen over the garden (GrowClient's rules, re-used).
function Ctrl:free()
	local r=self.room
	if r.destroyed or r.mode~="Room"or r.target~="Room"or r.busy or r.focusing or r.focusTransitioning or r.menuOpen then return false end
	if r.overlayOpen and r.overlayOpen()then return false end
	if r.arrivalPlacementPending or r.dashHeld~=nil then return false end
	if r.garden1Blocked and r:garden1Blocked()then return false end
	if r.controls and r.controls.Visible~=true then return false end
	local actor=r.ownActor
	if actor~=nil and(actor.parkId~=nil or actor.care~=nil or actor.lead~=nil)then return false end
	local ok,up=pcall(function()
		local gui=Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		return require(script.Parent.GrowClient).screenUp(gui)
	end)
	return not(ok and up==true)
end
function Ctrl:petName()
	local r=self.room
	local ok,text,named=pcall(function()return r:shownName()end)
	if ok and named and type(text)=="string"then return text end
	local id=r.shownPet and r.shownPet.id
	local okS,species=pcall(function()return require(Shared.PetCatalog).petName(id)end)
	return if okS and type(species)=="string"then species else(if ok then text else nil)
end
function Ctrl:send(day)
	self.sent[day]=self.now()
	if self.d.send then pcall(self.d.send,day);return end
	pcall(function()
		local snap=self.snapshot()
		ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(Away.Remote):FireServer(Away.Action,{day=day},type(snap)=="table"and snap.revision or 0)
	end)
end
function Ctrl:holder()
	if self.d.holder then return self.d.holder()end
	return workspace
end
local function body(pet)
	local model=pet and pet.model
	return model and model.PrimaryPart
end
-- In front of the pet's body, at its mouth (carry) or on the ground ahead of it (drop).
function Ctrl:mouth(pet)
	local b=body(pet)
	if not b then return nil end
	local size=b.Size
	return b.CFrame*CFrame.new(0,-size.Y*.12,-(size.Z*.5+.18*self.bundle.scale))
end
function Ctrl:ground(pet)
	local b=body(pet)
	if not b or not pet.origin then return nil end
	local look=Vector3.new(b.CFrame.LookVector.X,0,b.CFrame.LookVector.Z)
	if look.Magnitude<1e-3 then look=Vector3.zAxis end
	local at=pet.origin+look.Unit*Away.DropAhead
	return CFrame.lookAt(at,at+look.Unit)+Vector3.new(0,.25*self.bundle.scale,0)
end
function Ctrl:ensureBundle(find)
	if self.bundle and self.bundle.day==find.day then return self.bundle end
	self:clearBundle()
	local b=Away.buildBundle(find.thing)
	b.day=find.day;b.find=find
	b.model.Parent=self:holder()
	-- the tap: the prompt (E, X on a pad, its button on touch) and a click or tap on the bundle itself
	pcall(function()
		local prompt=Instance.new("ProximityPrompt")
		prompt.Name="AwayOpen";prompt.ActionText=UICopy.get("away.open");prompt.ObjectText=""
		prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.GamepadKeyCode=Enum.KeyCode.ButtonX
		prompt.HoldDuration=0;prompt.MaxActivationDistance=14;prompt.RequiresLineOfSight=false;prompt.AutoLocalize=false
		prompt.Triggered:Connect(function()self.tapped=true end)
		-- code review 3: E only while the bundle lies dropped in a free garden (never while carried: the pet's "Say hi" keeps E)
		prompt.Enabled=false
		prompt.Parent=b.core
		b.prompt=prompt
		local click=Instance.new("ClickDetector");click.MaxActivationDistance=40;click.Parent=b.core
		click.MouseClick:Connect(function()self.tapped=true end)
		b.core.CanQuery=true -- the click needs a queryable part
	end)
	self.bundle=b
	return b
end
function Ctrl:clearBundle()
	if self.bundle then pcall(function()self.bundle.model:Destroy()end);self.bundle=nil end
	if self.bubble then pcall(function()self.bubble:Destroy()end);self.bubble=nil end
end
function Ctrl:say(pet)
	if self.bubble then pcall(function()self.bubble:Destroy()end)end
	local b=body(pet)
	if not b then return end
	pcall(function()
		local board=Instance.new("BillboardGui")
		board.Name="AwayBubble";board.Size=UDim2.fromOffset(190,40);board.StudsOffsetWorldSpace=Vector3.new(0,b.Size.Y*.5+1.4,0)
		board.LightInfluence=0;board.AlwaysOnTop=true;board.MaxDistance=60;board.Adornee=b
		local panel=Instance.new("TextLabel")
		panel.Name="Text";panel.Size=UDim2.fromScale(1,1);panel.BackgroundColor3=Away.Color.cream;panel.TextColor3=Away.Color.ink
		panel.Font=Enum.Font.FredokaOne;panel.TextSize=16;panel.TextWrapped=true;panel.AutoLocalize=false
		panel.Text=UICopy.get("away.bubble");panel.Parent=board
		local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,14);corner.Parent=panel
		board.Parent=self:holder()
		self.bubble=board
		game:GetService("Debris"):AddItem(board,Away.BubbleSeconds)
	end)
end
function Ctrl:step()
	if self.destroyed then return end
	local r=self.room
	local now=self.now()
	local snapshot=self.snapshot()
	local find=Away.find(snapshot,self.opened)
	-- a sent tap the snapshot still shows: again after ResendSeconds (a dropped event, a busy server)
	local model=Away.model(snapshot)
	local shown=model and model.open
	for day,at in pairs(self.sent)do
		if shown and shown.day==day and now-at>=Away.ResendSeconds then self:send(day)end
		if not shown or shown.day~=day then self.sent[day]=nil end
	end
	if self.phase=="opening"then return end
	if not find then
		if self.bundle then self:clearBundle()end
		self.phase="none"
		return
	end
	local pet=r.pet
	if pet~=self.lastPet then self.lastPet=pet;self.shownAt=now end
	local bundle=pet and body(pet)and self:ensureBundle(find)or nil
	if now-self.checkAt>=Away.CheckEvery then
		self.checkAt=now
		local actor=r.ownActor
		local action=actor and actor.action or nil
		local arrived=self.lastAction=="comeRun"and action=="comeSit"
		if arrived then self.arrived=true end
		self.lastAction=action
		local near=false
		local character=Players.LocalPlayer and Players.LocalPlayer.Character
		local root=character and character:FindFirstChild("HumanoidRootPart")
		if root and pet and pet.origin then near=(root.Position-pet.origin).Magnitude<=Away.Near end
		local before=self.phase
		local nextPhase=Away.phase(before,{find=find,pet=bundle~=nil,free=self:free(),near=near and action~="comeRun",
			arrived=self.arrived,shownFor=now-(self.shownAt or now),tapped=self.tapped,droppedFor=now-(self.droppedAt or now)})
		self.tapped=false
		if nextPhase~=before then self:enter(nextPhase,before,pet,find)end
		local b=self.bundle
		if b and b.prompt then
			local want=self.phase=="dropped"and self:free()
			if b.prompt.Enabled~=want then b.prompt.Enabled=want end
		end
	end
	-- the carried bundle rides at the mouth every frame
	if bundle and(self.phase=="carry"or self.phase=="carried")then
		local at=self:mouth(pet)
		if at then Away.place(bundle,at,0)end
	end
end
function Ctrl:enter(phase,before,pet,find)
	self.phase=phase
	if phase=="none"then self:clearBundle();return end
	if phase=="carry"then
		-- the muffled "mm-mm!": the pet's own coo 3 semitones down (its mouth is full)
		local cue=self.room.shownPet and self.room.shownPet.cue
		if cue and self.room.audio then pcall(self.room.audio.play,self.room.audio,cue,Away.MuffledPitch,.22)end
		return
	end
	if phase=="dropped"then
		self.droppedAt=self.now()
		local at=self:ground(pet)
		if at and self.bundle then self:drop(at,before=="carry")end
		return
	end
	if phase=="carried"then return end
	if phase=="opening"then
		task.spawn(function()
			local ok,problem=pcall(self.open,self,find,pet,before=="carry"or before=="carried")
			if not ok then warn("[Away] open: "..tostring(problem))end
			self.opened[find.day]=true
			self:clearBundle()
			self.phase="none"
		end)
	end
end
-- One bounce onto the ground, the thud, the light tick; the first drop also says "Look what I found!".
function Ctrl:drop(at,first)
	local bundle=self.bundle
	local reduced=self:reduced()
	self:cue("drop");self:haptic(.3)
	if first then self:say(self.room.pet)end
	if reduced then Away.place(bundle,at,0);return end
	task.spawn(function()
		local t0=self.now()
		local from=bundle.core.CFrame
		while self.bundle==bundle and self.phase=="dropped"do
			local t=self.now()-t0
			if t>=.45 then Away.place(bundle,at,0);break end
			local k=math.min(1,t/.25)
			local hop=if t<.25 then 0 else math.sin(math.pi*(t-.25)/.2)*.25
			Away.place(bundle,from:Lerp(at,k)+Vector3.new(0,hop,0),0)
			task.wait()
		end
	end)
end
-- The leaves open, the thing for RevealSeconds, the pop and ticks, the rail line, the tap sent.
function Ctrl:open(find,pet,carried)
	local bundle=self.bundle
	local reduced=self:reduced()
	self:send(find.day)
	self:cue("rustle");self:haptic(.6)
	if bundle then
		local at=bundle.core.CFrame
		if carried then at=self:ground(pet)or at end -- tapped in its mouth: set down first
		for _,item in ipairs(bundle.thing)do item[1].Transparency=0 end
		local t0=self.now()
		local span=if reduced then 0 else .3
		while self.now()-t0<span do Away.place(bundle,at,(self.now()-t0)/span);task.wait()end
		Away.place(bundle,at,1)
		self:cue("pop")
		self:sparkles(at.Position)
		task.wait(Away.RevealSeconds)
	end
	for i=1,math.min(find.stars,5)do task.delay((i-1)*.08,function()self:cue("tick",1.2+i*.04)end)end
	local text=Away.line(find,self:petName())
	if text then
		if self.d.rail then pcall(self.d.rail,text);return end
		pcall(function()
			local gui=Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			require(script.Parent.NotificationRail).enqueue(gui,"away:"..find.day,{text=text,icon="★",priority=-1,duration=6})
		end)
	end
end
function Ctrl:sparkles(at)
	if self:reduced()then return end
	pcall(function()
		local p=Instance.new("Part")
		p.Name="AwaySparkles";p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.Transparency=1
		p.Size=Vector3.new(.6,.6,.6);p.CFrame=CFrame.new(at+Vector3.new(0,.4,0))
		local e=Instance.new("ParticleEmitter")
		e.Texture="rbxasset://textures/particles/sparkles_main.dds";e.Rate=0;e.LightInfluence=0
		e.Color=ColorSequence.new(Away.Color.star);e.Lifetime=NumberRange.new(.4,.7);e.Speed=NumberRange.new(2,4)
		e.SpreadAngle=Vector2.new(180,180);e.Size=NumberSequence.new(.22,0);e.Parent=p
		p.Parent=self:holder()
		e:Emit(14)
		game:GetService("Debris"):AddItem(p,1.5)
	end)
end
function Ctrl:destroy()
	self.destroyed=true
	self:clearBundle()
	if Away.current==self then Away.current=nil end
end
return Away
