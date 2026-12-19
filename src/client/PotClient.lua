-- The sprout pot on the client (batch 2 lane A; artifacts/handoff-2026-12/PLAN-2.md row "Sprout pot", which wins; Fable's
-- brief FABLE-BRIEFS-2 section 5). Snapshot-driven: it reads `public.pot` (only there while Alive `sprout` is on and the
-- save has graduated), never the switch, so with the switch off nothing here draws, sends or listens: live is today.
--   pot      a terracotta pot beside the Sleepy Nest (SproutPot.frame: 3.4 studs along the nest's right, out a little
--            more beside the landmark), drawn on the owner's client only, as the nest is. Parts only (Fable's pot mesh is
--            not in yet: her named fallback, matte parts; the fruit is the only glossy thing). Five leaf marks on the rim
--            fill as night fruits are picked; the fifth is gold.
--   grows    five looks by share of the server's time (SproutPot.look); a look change is a 0.4 s grow-in with a soft
--            creak when the player is within 20 studs
--   prompt   "Plant a seed" (empty), "Look" (growing, or empty with no seeds), "Pick it!" (ripe). Plant opens the small
--            card (three rows: the clock is the choice); Look opens the card with the time and the foot; Pick sends.
--   plant    {kind = "plant", pot, seq} on the SproutPot remote; the server walks the pet to the pot and holds it 4 s and
--            answers; here the dig, the drop and the pats are cues on the beats (Fable's fallbacks: asmr_flake_a for
--            pot_dig, bear_boop for pot_pat)
--   pick     {kind = "pick", seq}; the server holds the pet 8 s and pays; here the tugs, the pop, the rail line
--   ripe     a rail line once a fruit (by its readyAt) when it turns ripe while the player is in
--   teach    a never-planted pot (public.pot.fresh) with a seed: "{name} wants to plant something. Tap the pot!" once a
--            session, the first time the player comes within TeachNear studs of it
--   capped   today's pot Stars all paid (SproutPot.capped): the rows and the picked line say the XP only, never "+0 ★"
-- Cut (PLAN-2 allows it): the watering. Simplified (reported): the pick does not run GardenLife's five-bite snack.
-- Built and owned by RoomView (Room.new, garden1Step), never in init.client (its register limit).
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local GuiService=game:GetService("GuiService")
local UserInputService=game:GetService("UserInputService")
local TweenService=game:GetService("TweenService")
local Shared=ReplicatedStorage.Shared
local UICopy=require(Shared.UICopy)
local Pot=require(Shared.SproutPot)

local Client={}
Client.Remote="SproutPot"
Client.Folder="SproutPot"
Client.Near=20          -- studs: the grow-in creak plays within this
Client.TeachNear=30     -- studs: the first-time teach line waits until the player is this near the pot
Client.CheckEvery=.25
Client.LineSeconds=5
Client.ResendSeconds=12 -- an unanswered request may be sent again after this
Client.Color=table.freeze({clay=Color3.fromHex("#B5643C"),clayDark=Color3.fromHex("#8E4A2A"),rim=Color3.fromHex("#C4744A"),
	water=Color3.fromHex("#7A3F24"),soil=Color3.fromHex("#3B2A1E"),stem=Color3.fromHex("#4E7A2E"),leaf=Color3.fromHex("#5E8C3A"),
	leafDark=Color3.fromHex("#476D2B"),mark=Color3.fromHex("#6E3A20"),markOn=Color3.fromHex("#5E8C3A"),markGold=Color3.fromHex("#E9B43A"),
	berry=Color3.fromHex("#C8324A"),pear=Color3.fromHex("#B7C64A"),sunset=Color3.fromHex("#F08A3C"),golden=Color3.fromHex("#F4C542")})
-- Cues (BoardAudio names; a missing cue plays nothing): {name, pitch, volume}
Client.Cues=table.freeze({look={"pet_coo_1",1,.25},dig={"asmr_flake_a",1,.35},drop={"egg_tok_1",1,.2},pat={"bear_boop",.8,.3},
	pleased={"pet_coo_2",1,.3},grow={"asmr_creak_long_a",1.3,.25},sniff={"snack_sniff",1,.2},tug={"asmr_creak_long_a",1,.3},
	pop={"asmr_pop_a",1,.6},happy={"snack_happy_coo",1,.35},empty={"asmr_flake_a",1,.2},seed={"asmr_pop_c",1,.3}})

-- ── Pure ─────────────────────────────────────────────────────────────────────────────────────────────────────────
local function int(v,low,high)return type(v)=="number"and v==v and v%1==0 and v>=low and v<=high end
local function num(v)return type(v)=="number"and v==v and v~=math.huge and v~=-math.huge end
-- The checked view of public.pot, or nil (no key: the switch is off or the save has not graduated).
-- {seeds, kind?, fruit?, golden, at?, readyAt?, ripe, marks, paid, cap, fresh}
function Client.model(snapshot)
	local p=type(snapshot)=="table"and snapshot.pot or nil
	if type(p)~="table"then return nil end
	local out={seeds=if int(p.seeds,0,Pot.MaxSeeds)then p.seeds else 0,golden=p.golden==true,ripe=p.ripe==true,
		marks=if int(p.marks,0,Pot.GoldenEvery-1)then p.marks else 0,paid=if int(p.paid,0,Pot.DayCap)then p.paid else 0,cap=Pot.DayCap,
		fresh=p.fresh==true}
	local kind=Pot.kind(p.kind)
	if kind then
		out.kind=kind.id
		out.fruit=if type(p.fruit)=="string"and Client.Color[p.fruit]then p.fruit else kind.fruit
		if num(p.at)and num(p.readyAt)and p.readyAt>p.at then out.at,out.readyAt=p.at,p.readyAt end
	end
	return out
end
-- Ripe now? (the snapshot's word, or the clock past readyAt; a planted pot with no clock is ripe)
function Client.ripe(view,now)
	if not view or not view.kind then return false end
	if view.ripe then return true end
	if not view.readyAt then return true end
	return num(now)and now>=view.readyAt
end
-- The growth look now: "empty" | SproutPot.Looks.
function Client.look(view,now)
	if not view or not view.kind then return "empty"end
	if Client.ripe(view,now)then return "ripe"end
	if not view.at or not num(now)then return "soil"end
	return Pot.look((now-view.at)/(view.readyAt-view.at))
end
-- The prompt's action: "plant" | "look" | "pick" (nil: no pot).
function Client.action(view,now)
	if not view then return nil end
	if not view.kind then return if view.seeds>0 then "plant"else "look"end
	return if Client.ripe(view,now)then "pick"else "look"
end
function Client.promptText(action)
	return UICopy.get("pot.prompt."..(if action=="plant"then "plant"elseif action=="pick"then "pick"else "look"))
end
-- A planting row: {name, value} (value "+{xp} {stat} · {stars} ★": the kind's biggest stat, Heart said in the name's row).
-- capped (today's pot Stars all paid): "+{xp} {stat}", the XP only (FABLE-COPY-REVIEW-2 item 2).
function Client.row(kindId,golden,capped)
	local kind=Pot.kind(kindId)or Pot.Kinds.quick
	local reward=if golden then Pot.Golden else kind
	local pair=reward.xp[#reward.xp]
	local vars={xp=pair[2],stat=UICopy.get("pot.stat."..pair[1]),stars=reward.stars}
	return UICopy.get("pot.row."..(if golden then "golden"else kind.id)),
		UICopy.get(if capped==true or(reward.stars or 0)<=0 then "pot.valueXp"else "pot.value",vars)
end
-- The picked line: "{fruit}! +{stars} ★", or "{fruit}!" when the pick paid no Stars (never "+0 ★").
function Client.pickedText(packet)
	local p=type(packet)=="table"and packet or {}
	local stars=if type(p.stars)=="number"and p.stars==p.stars then math.floor(p.stars)else 0
	local fruit=Client.fruitName(p.fruit)
	return if stars>0 then UICopy.get("pot.picked",{fruit=fruit,stars=stars})else UICopy.get("pot.pickedXp",{fruit=fruit})
end
-- Pure: the first-time teach line is due (a never-planted pot holding a seed, nothing growing).
function Client.teachDue(view)
	return type(view)=="table"and view.fresh==true and view.kind==nil and(view.seeds or 0)>0
end
-- "ripe in {time}" words for seconds left (information only).
function Client.timeText(seconds)
	local kind,value=Pot.countdown(seconds)
	if kind=="now"then return UICopy.get("pot.time.now")end
	return UICopy.get("pot.time."..kind,{n=value})
end
Client.Fruits=table.freeze({berry=true,pear=true,sunset=true,golden=true})
function Client.fruitName(fruit,lower)
	return UICopy.get((if lower then "pot.fruitLow."else "pot.fruit.")..(if Client.Fruits[fruit]then fruit else "berry"))
end
-- The card's lines for a view: {line, rows (plant: three kinds; nil otherwise), foot}.
function Client.card(view,now)
	if not view then return nil end
	if not view.kind then
		if view.seeds<1 then return {line=UICopy.get("pot.none"),foot=UICopy.get("pot.info")}end
		local rows={}
		local capped=Pot.capped(view)
		for _,id in ipairs(Pot.Order)do
			local name,value=Client.row(id,id=="night"and Pot.goldenNext(view.marks),capped)
			table.insert(rows,{id=id,name=name,value=value})
		end
		return {line=UICopy.get("pot.seeds",{n=view.seeds}),rows=rows,rim=UICopy.get("pot.rim"),foot=UICopy.get("pot.foot")}
	end
	local left=if view.readyAt and num(now)then view.readyAt-now else 0
	return {line=UICopy.get("pot.growing",{fruit=Client.fruitName(view.fruit),time=Client.timeText(left)}),rim=UICopy.get("pot.rim"),
		foot=UICopy.get("pot.foot")}
end
-- The rail line for a refused reply (nil: none).
function Client.replyKey(packet)
	if type(packet)~="table"or packet.status=="Accepted"then return nil end
	if packet.reason=="Far"then return "pot.far"end
	if packet.reason=="NoSeeds"then return "pot.none"end
	if packet.reason=="Off"or packet.reason=="NotGraduated"then return nil end
	return "pot.busy"
end

-- ── The pot (parts; root-local: Y up from the ground, -Z the plaza) ────────────────────────────────────────────────
local function part(parent,name,props,shape)
	local p=Instance.new("Part")
	p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=true
	p.Material=Enum.Material.Slate;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
	if shape then p.Shape=shape end
	for k,v in pairs(props)do p[k]=v end
	p.Parent=parent
	return p
end
-- Fable 2026-12-19: a ripe pot was easy to miss. Everything is laid out at 1 and drawn Client.Scale times as big, from `root`.
Client.Scale=1.5
local function enlarge(parent,root)
	for _,p in ipairs(parent:GetChildren())do
		if p:IsA("BasePart")then
			local at=root:ToObjectSpace(p.CFrame)
			p.Size*=Client.Scale
			p.CFrame=root*CFrame.new(at.Position*Client.Scale)*at.Rotation
		end
	end
end
local UP=CFrame.Angles(0,0,math.pi/2) -- a Cylinder's axis turned to Y
-- -> {model, base (CFrame), plant (Model), marks = {parts}, fruit = part?}
function Client.build(parent,frame)
	local C=Client.Color
	local model=Instance.new("Model");model.Name=Client.Folder
	local body=part(model,"Body",{Size=Vector3.new(.9,1.25,1.25),Color=C.clay,Material=Enum.Material.Slate,CanQuery=true},Enum.PartType.Cylinder)
	body.CFrame=frame*CFrame.new(0,.45,0)*UP
	part(model,"Foot",{Size=Vector3.new(.12,1.05,1.05),Color=C.clayDark},Enum.PartType.Cylinder).CFrame=frame*CFrame.new(0,.06,0)*UP
	part(model,"WaterLine",{Size=Vector3.new(.1,1.27,1.27),Color=C.water},Enum.PartType.Cylinder).CFrame=frame*CFrame.new(0,.22,0)*UP
	part(model,"Rim",{Size=Vector3.new(.22,1.4,1.4),Color=C.rim},Enum.PartType.Cylinder).CFrame=frame*CFrame.new(0,.99,0)*UP
	part(model,"Soil",{Size=Vector3.new(.06,1.2,1.2),Color=C.soil,Material=Enum.Material.Ground},Enum.PartType.Cylinder).CFrame=frame*CFrame.new(0,1.07,0)*UP
	-- a chip out of the rim: a darker notch on the plaza side's left
	part(model,"Chip",{Size=Vector3.new(.16,.1,.2),Color=C.clayDark}).CFrame=frame*CFrame.new(-.42,1.07,-.5)*CFrame.Angles(0,math.rad(40),0)
	local marks={}
	for i=1,Pot.GoldenEvery do
		local a=math.rad(-50+(i-1)*25)
		local m=part(model,"Mark"..i,{Size=Vector3.new(.14,.04,.07),Color=C.mark,CastShadow=false})
		m.CFrame=frame*CFrame.Angles(0,a,0)*CFrame.new(0,1.0,-.71)*CFrame.Angles(math.rad(-80),0,0)
		marks[i]=m
	end
	enlarge(model,frame)
	local plant=Instance.new("Model");plant.Name="Plant";plant.Parent=model
	model.PrimaryPart=body
	model.Parent=parent
	return {model=model,body=body,frame=frame,plant=plant,marks=marks,soilTop=frame*CFrame.new(0,1.1*Client.Scale,0)}
end
-- The marks: `filled` of the first four green; the fifth gold.
function Client.paintMarks(pot,filled)
	local C=Client.Color
	for i,m in ipairs(pot.marks)do
		m.Color=if i==Pot.GoldenEvery then C.markGold elseif i<=filled then C.markOn else C.mark
	end
end
local function draw(pot,look,fruit,golden)
	local C=Client.Color
	pot.plant:ClearAllChildren()
	pot.fruit=nil
	local top=pot.soilTop
	if look=="empty"then return end
	local function leaf(name,at,yaw,size)
		local l=part(pot.plant,name,{Size=size or Vector3.new(.06,.26,.14),Color=if name:find("2")then C.leafDark else C.leaf,Material=Enum.Material.Fabric},Enum.PartType.Ball)
		l.CFrame=top*CFrame.new(at)*CFrame.Angles(0,yaw,math.rad(55))
		return l
	end
	part(pot.plant,"Mound",{Size=Vector3.new(.12,.55,.55),Color=C.soil,Material=Enum.Material.Ground},Enum.PartType.Cylinder).CFrame=top*CFrame.new(0,.02,0)*UP
	if look=="soil"then
		part(pot.plant,"Tip",{Size=Vector3.new(.04,.06,.04),Color=C.leaf}).CFrame=top*CFrame.new(0,.1,0)
		return
	end
	local height=if look=="sprout"then .3 else .8
	part(pot.plant,"Stem",{Size=Vector3.new(height,.05,.05),Color=C.stem,Material=Enum.Material.Fabric},Enum.PartType.Cylinder).CFrame=top*CFrame.new(0,height/2,0)*UP
	leaf("Leaf1",Vector3.new(.1,height,0),0)
	leaf("Leaf2",Vector3.new(-.1,height,0),math.pi)
	if look=="sprout"then return end
	leaf("Leaf3",Vector3.new(0,height*.6,.1),math.pi/2,Vector3.new(.06,.3,.16))
	leaf("Leaf4",Vector3.new(0,height*.6,-.1),-math.pi/2,Vector3.new(.06,.3,.16))
	local colour=C[fruit or "berry"]or C.berry
	if look=="flower"then
		part(pot.plant,"Flower",{Size=Vector3.new(.2,.2,.2),Color=colour,Material=Enum.Material.Fabric},Enum.PartType.Ball).CFrame=top*CFrame.new(0,height+.08,0)
	elseif look=="ripe"then
		local f=part(pot.plant,"Fruit",{Size=Vector3.new(.6,.6,.6),Color=colour,Material=Enum.Material.SmoothPlastic,Reflectance=if golden then 0 else .08},Enum.PartType.Ball)
		f.CFrame=top*CFrame.new(.2,height-.2,-.15)
		local glow=Instance.new("PointLight");glow.Name="RipeGlow";glow.Color=Color3.fromHex("#FFD24A")
		glow.Brightness=1;glow.Range=6;glow.Shadows=false;glow.Parent=f
		pot.fruit=f
	end
end
-- The plant for a look (empty | soil | sprout | leaves | flower | ripe), fruit colour from `fruit`.
function Client.drawPlant(pot,look,fruit,golden)
	draw(pot,look,fruit,golden)
	enlarge(pot.plant,pot.soilTop)
end

-- ── The controller (RoomView owns it) ──────────────────────────────────────────────────────────────────────────────
local Ctrl={};Ctrl.__index=Ctrl
Client.Ctrl=Ctrl
-- room: the RoomView (audio, mode, shownPet, shownName). deps (optional, specs): snapshot(), now() (server unix s),
-- remote, holder(), frame() (the pot's CFrame), rail(text), reduced().
function Client.new(room,deps)
	deps=deps or {}
	local self=setmetatable({room=room,d=deps,seq=0,ripeSaid={},checkAt=-math.huge,connections={}},Ctrl)
	self.snapshot=deps.snapshot or function()return require(script.Parent.OwnerSnapshot).read()end
	self.now=deps.now or function()return workspace:GetServerTimeNow()end
	Client.current=self
	return self
end
function Ctrl:cue(name,pitch)
	local c=Client.Cues[name]
	local audio=self.room.audio
	if c and audio and audio.play then pcall(audio.play,audio,c[1],pitch or c[2],c[3])end
end
function Ctrl:haptic(strength,ms)
	pcall(function()
		local Haptics=require(script.Parent.Haptics)
		Haptics.play("pot",Haptics.pattern("Small",3,{{strength,strength,ms or 25}}))
	end)
end
function Ctrl:reduced()
	if self.d.reduced then local ok,r=pcall(self.d.reduced);return ok and r==true end
	local r=self.room
	return(r.reduceEffects and r.reduceEffects()==true)or GuiService.ReducedMotionEnabled==true
end
function Ctrl:rail(key,text,icon)
	if self.d.rail then pcall(self.d.rail,text);return end
	pcall(function()
		local gui=Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		require(script.Parent.NotificationRail).enqueue(gui,key,{text=text,icon=icon or "•",priority=-1,duration=Client.LineSeconds,fit=true})
	end)
end
function Ctrl:petName()
	local r=self.room
	local ok,text,named=pcall(function()return r:shownName()end)
	if ok and named and type(text)=="string"then return text end
	local id=r.shownPet and r.shownPet.id
	local okS,species=pcall(function()return require(Shared.PetCatalog).petName(id)end)
	return if okS and type(species)=="string"then species else(if ok and type(text)=="string"then text else UICopy.get("pet.unnamed"))
end
function Ctrl:remote()
	if self.d.remote then return self.d.remote end
	local remotes=ReplicatedStorage:FindFirstChild("Remotes")
	local remote=remotes and remotes:FindFirstChild(Client.Remote)
	if remote and not self.listening then
		self.listening=true
		table.insert(self.connections,remote.OnClientEvent:Connect(function(packet)
			local ok,problem=pcall(self.receive,self,packet)
			if not ok then warn("[Pot] "..tostring(problem))end
		end))
	end
	return remote
end
-- The pot's frame here: the nest's place now (EggCorner, the landmark), on the probed ground.
function Ctrl:frame()
	if self.d.frame then return self.d.frame()end
	local Corner=require(Shared.EggCorner)
	local Land=require(Shared.NestLandmark)
	local on=Corner.on()
	local spot=Corner.nestSpot(on,nil)
	local facing=if on then Corner.nestFacing()else require(Shared.Nest).Facing
	local landmark=Land.applies(Land.on(),on and spot==Corner.NestSpot)
	local flat=Pot.frame(Pot.nestRoot(spot,facing,spot.Y),landmark)
	local y=flat.Position.Y
	pcall(function()
		local params=RaycastParams.new()
		params.FilterType=Enum.RaycastFilterType.Exclude
		local skip={}
		for _,p in ipairs(Players:GetPlayers())do if p.Character then table.insert(skip,p.Character)end end
		if self.pot then table.insert(skip,self.pot.model)end
		params.FilterDescendantsInstances=skip
		local hit=workspace:Raycast(flat.Position+Vector3.new(0,6,0),Vector3.new(0,-14,0),params)
		if hit then y=hit.Position.Y end
	end)
	return flat-flat.Position+Vector3.new(flat.Position.X,y,flat.Position.Z)
end
function Ctrl:holder()
	if self.d.holder then return self.d.holder()end
	return workspace
end
function Ctrl:ensurePot()
	if self.pot then return self.pot end
	local pot=Client.build(self:holder(),self:frame())
	pcall(function()
		local prompt=Instance.new("ProximityPrompt")
		prompt.Name="PotPrompt";prompt.ObjectText="";prompt.HoldDuration=0;prompt.MaxActivationDistance=Pot.Reach-2
		prompt.KeyboardKeyCode=Enum.KeyCode.F;prompt.GamepadKeyCode=Enum.KeyCode.ButtonY
		prompt.RequiresLineOfSight=false;prompt.AutoLocalize=false;prompt.UIOffset=Vector2.new(0,-20)
		prompt.Triggered:Connect(function()self:tap()end)
		prompt.Parent=pot.body
		pot.prompt=prompt
	end)
	self.pot=pot
	return pot
end
function Ctrl:clear()
	if self.pot then pcall(function()self.pot.model:Destroy()end);self.pot=nil end
	self.shownLook,self.shownMarks=nil,nil
	self:closeCard()
end
function Ctrl:near(distance)
	local character=Players.LocalPlayer and Players.LocalPlayer.Character
	local root=character and character:FindFirstChild("HumanoidRootPart")
	return root~=nil and self.pot~=nil and(root.Position-self.pot.frame.Position).Magnitude<=distance
end
function Ctrl:step()
	if self.destroyed then return end
	local now=self.now()
	local view=Client.model(self.snapshot())
	self.view=view
	if not view or self.room.mode~="Room"then
		if self.pot and not view then self:clear()end
		if self.cardOpen then self:closeCard()end -- code review 4: the planting card never outlives the garden
		return
	end
	if os.clock()-self.checkAt<Client.CheckEvery then return end
	self.checkAt=os.clock()
	local pot=self:ensurePot()
	if self.busyUntil and os.clock()<self.busyUntil then return end
	local look=Client.look(view,now)
	if look~=self.shownLook then
		local grewIn=self.shownLook~=nil and look~="empty"and look~="soil"
		self.shownLook=look
		Client.drawPlant(pot,look,view.fruit,view.golden)
		if grewIn and not self:reduced()then self:growIn()end
		if grewIn and self:near(Client.Near)then self:cue("grow")end
		if look=="ripe"and view.readyAt and not self.ripeSaid[view.readyAt]then
			self.ripeSaid[view.readyAt]=true
			if self.seenGrowing then
				self:rail("pot:ripe:"..tostring(view.readyAt),UICopy.get("pot.ripe",{name=self:petName(),fruit=Client.fruitName(view.fruit,true)}),"★")
			end
		end
	end
	if look~="ripe"and look~="empty"then self.seenGrowing=true end
	-- the first-time teach line (once a session, near the pot)
	if not self.taught and Client.teachDue(view)and self:near(Client.TeachNear)then
		self.taught=true
		self:rail("pot:teach",UICopy.get("pot.teach",{name=self:petName()}),"•")
	end
	-- a new seed (a round, a find, an away find): "+1 seed" and the small pop (never on the first read; a plant lowers it)
	if self.shownSeeds~=nil and view.seeds>self.shownSeeds then
		self:cue("seed")
		self:rail("pot:seed:"..tostring(os.clock()),UICopy.get("pot.seed"),"•")
	end
	self.shownSeeds=view.seeds
	if view.marks~=self.shownMarks then self.shownMarks=view.marks;Client.paintMarks(pot,view.marks)end
	if pot.prompt then
		local text=Client.promptText(Client.action(view,now))
		if pot.prompt.ActionText~=text then pot.prompt.ActionText=text end
	end
	if self.cardOpen and self.cardFor~=Client.action(view,now)then self:closeCard()end
end
function Ctrl:growIn()
	local plant=self.pot and self.pot.plant
	if not plant then return end
	for _,p in ipairs(plant:GetChildren())do
		if p:IsA("BasePart")then
			local size=p.Size
			p.Size=size*.2
			TweenService:Create(p,TweenInfo.new(.4,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Size=size}):Play()
		end
	end
end
-- The prompt (or a tap on the pot): the card, or the pick.
function Ctrl:tap()
	local view=self.view
	local action=Client.action(view,self.now())
	if not action then return end
	if action=="pick"then self:send({kind="pick"});return end
	self:cue("look")
	self:openCard(view,action)
end
function Ctrl:send(packet)
	local remote=self:remote()
	if not remote then return nil end
	if self.waiting and os.clock()-self.waiting<Client.ResendSeconds then return nil end
	self.seq+=1
	packet.seq=self.seq
	self.waiting=os.clock()
	self.sentKind=packet.kind
	remote:FireServer(packet)
	return self.seq
end
function Ctrl:receive(packet)
	if type(packet)~="table"or packet.kind~="reply"then return end
	if packet.seq~=self.seq then return end
	self.waiting=nil
	if packet.status~="Accepted"then
		local key=Client.replyKey(packet)
		if key then self:rail("pot:reply:"..tostring(packet.seq),UICopy.get(key),"•")end
		return
	end
	if packet.of=="plant"then task.spawn(self.plantBeats,self)
	elseif packet.of=="pick"then task.spawn(self.pickBeats,self,packet)end
end
-- The planting's beats (the server holds the pet 4 s): look, three digs, the drop, two pats, pleased.
function Ctrl:plantBeats()
	self.busyUntil=os.clock()+Pot.PlantHold
	self:cue("look")
	for i=1,3 do task.wait(if i==1 then .5 else .4);self:cue("dig",1+i*.03);self:haptic(.25)end
	task.wait(.4);self:cue("drop")
	for _=1,2 do task.wait(.45);self:cue("pat");self:haptic(.25)end
	task.wait(.5);self:cue("pleased")
	self.busyUntil=nil
end
-- The pick's beats (the server holds the pet 8 s and has paid): the sniff, three tugs, the pop, the happy coo, the line.
function Ctrl:pickBeats(packet)
	self.busyUntil=os.clock()+Pot.PickHold
	local pot=self.pot
	self:cue("sniff")
	for i=1,3 do task.wait(.4);self:cue("tug",2^((i-1)/12));self:haptic(.25)end
	task.wait(.3)
	self:cue("pop");self:haptic(.6,40)
	if pot and pot.fruit then pcall(function()pot.fruit:Destroy()end);pot.fruit=nil end
	if packet.golden then self:sparkles()end
	task.wait(1.2);self:cue("happy")
	self:rail("pot:picked:"..tostring(packet.seq),Client.pickedText(packet),"★")
	task.wait(2);self:cue("empty")
	self.busyUntil=nil
	self.shownLook=nil -- redraw from the snapshot (empty)
end
function Ctrl:sparkles()
	if self:reduced()or not self.pot then return end
	pcall(function()
		local e=Instance.new("ParticleEmitter")
		e.Texture="rbxasset://textures/particles/sparkles_main.dds";e.Rate=0;e.LightInfluence=0
		e.Color=ColorSequence.new(Client.Color.golden);e.Lifetime=NumberRange.new(.4,.8);e.Speed=NumberRange.new(2,5)
		e.SpreadAngle=Vector2.new(180,180);e.Size=NumberSequence.new(.22,0);e.Parent=self.pot.body
		e:Emit(16)
		game:GetService("Debris"):AddItem(e,1.5)
	end)
end
-- The small card: the title, the line, the three rows (planting), the rim line, the foot, a close.
function Ctrl:openCard(view,action)
	self:closeCard()
	local card=Client.card(view,self.now())
	if not card then return end
	local Kit=require(script.Parent.DeckKit)
	local gui=Instance.new("ScreenGui")
	gui.Name="SproutPotCard";gui.ResetOnSpawn=false;gui.DisplayOrder=12;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
	gui.Parent=self.d.parent or Players.LocalPlayer:WaitForChild("PlayerGui")
	local W=300
	local rows=card.rows or {}
	local H=48+44+#rows*58+(if card.rim then 22 else 0)+40
	local frame=Kit.frame(gui,"PotCard","panel",nil,UDim2.fromOffset(W,H),14)
	frame.AnchorPoint=Vector2.new(.5,1);frame.Position=UDim2.new(.5,0,1,-24);frame.Active=true;Kit.stroke(frame)
	Kit.text(frame,"Strong",UICopy.get("pot.title"),"text",{Name="Title",Position=UDim2.fromOffset(14,8),Size=UDim2.fromOffset(W-60,28),TextSize=20})
	Kit.text(frame,"Body",card.line,"text",{Name="Line",Position=UDim2.fromOffset(14,40),Size=UDim2.fromOffset(W-28,40),TextSize=15,TextWrapped=true})
	local y=88
	local first
	for _,row in ipairs(rows)do
		local button=Kit.button(frame,"Row_"..row.id,{variant="secondary",text="",size=Vector2.new(W-28,50)})
		button.Position=UDim2.fromOffset(14,y)
		button:SetAttribute("AccessibleLabel",row.name.." "..row.value)
		local name=Kit.text(button,"Strong",row.name,"text",{Name="Name",Position=UDim2.fromOffset(12,4),Size=UDim2.new(1,-24,0,22),TextSize=15})
		local value=Kit.text(button,"Body",row.value,"soft",{Name="Value",Position=UDim2.fromOffset(12,26),Size=UDim2.new(1,-24,0,18),TextSize=13})
		name.ZIndex=button.ZIndex+8;value.ZIndex=button.ZIndex+8
		button.Activated:Connect(function()
			self:closeCard()
			self:send({kind="plant",pot=row.id})
		end)
		first=first or button
		y+=58
	end
	if card.rim then
		Kit.text(frame,"Body",card.rim,"soft",{Name="Rim",Position=UDim2.fromOffset(14,y),Size=UDim2.fromOffset(W-28,18),TextSize=13})
		y+=22
	end
	Kit.text(frame,"Body",card.foot,"soft",{Name="Foot",Position=UDim2.fromOffset(14,y),Size=UDim2.fromOffset(W-28,32),TextSize=13,TextWrapped=true})
	local close=Instance.new("TextButton")
	close.Name="Close";close.Text="×";close.AutoButtonColor=false;close.AnchorPoint=Vector2.new(1,0);close.Position=UDim2.new(1,-4,0,2)
	close.Size=UDim2.fromOffset(40,40);close.BackgroundTransparency=1;close.TextColor3=Kit.Color.soft;close.TextSize=24
	close.FontFace=Kit.Type.Strong[3];close.AutoLocalize=false;close.ZIndex=frame.ZIndex+3;close.Parent=frame
	close:SetAttribute("AccessibleLabel",UICopy.get("pot.close"))
	close.Activated:Connect(function()self:closeCard()end)
	if UserInputService:GetLastInputType().Name:sub(1,7)=="Gamepad"then GuiService.SelectedObject=first or close end
	self.card=gui;self.cardOpen=true;self.cardFor=action
	return gui
end
function Ctrl:closeCard()
	if self.card then
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(self.card)then GuiService.SelectedObject=nil end
		pcall(function()self.card:Destroy()end)
	end
	self.card=nil;self.cardOpen=false;self.cardFor=nil
end
function Ctrl:destroy()
	self.destroyed=true
	for _,c in ipairs(self.connections)do c:Disconnect()end
	table.clear(self.connections)
	self:clear()
	if Client.current==self then Client.current=nil end
end

return Client
