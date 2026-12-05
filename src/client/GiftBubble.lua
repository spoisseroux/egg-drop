-- The gift chain's bubble over the pet (GiftChain; ONBOARDING-FUN-PASS section 2, Onboard "gifts"). Presentation only.
-- The art is Fable's GIFT-ART-BRIEF section 1 (numbers and curves in GiftArt):
--   bubble  over the pet: a white pill, its icon the 44 px wrapped egg on glass with a 2 px pink stroke (a gift never
--           reads as a need), the headline over a sub-line (NeedBubble's two-line look) and an "x" at its top right
--           (parks it). A tap on the pill does the step.
--   ribbon  the machine draws it (GiftRibbon on the dial); ribbon(on) hands it over (options.ribbon).
-- Onboarding part 2 (ONBOARDING-P2-BRIEF 1): the chip over the pet is gone (a parked gift is the ribbon, the machine's
-- "Free egg!" prompt and the Things row). Beta (40) note 6: the bubble no longer rides the animated body part. It sits
-- on its own un-animated anchor (a client-only part), moved every RenderStepped to the pet's ground point: X and Z
-- exactly (no dead zone), Y eased so the walk's hops never shake it.
-- Reduced Motion: no hop.
-- Beta 46 note 14 ("lets try playing a game isnt centered"): the pill is as wide as its words (measured, Bubble.layout),
-- a head-only line (the deck invite) sits on the pill's middle, and the words always stop short of the close x.
-- Beta (64) rows 2 and 3 (Spencer: "Free egg should be like above the egg machine?"; "we shouldn't be able to close the
-- free egg! ... And the game one too"): set's fourth argument {locked, machine}. locked: no "x" (the course's own
-- bubbles: GiftChain.Locked); machine: the bubble hangs over the egg machine (options.machine(), the point over the
-- Eggs pin) instead of the pet, its height exact (no ease).
-- Beta (65) row 2 (Spencer: "A gift for you! Free egg at the machine should be above the bear until the player enters
-- the plaza where it moves to above the egg machine"): away from the plaza the machine bubble hung over a far machine
-- (pinned at the screen's top left, shot-02). It now floats over the Bear until the player is in the plaza
-- (EggCorner.inPlaza, GiftBearRun's test, held to PlazaLeave once in so the edge never flickers), then over the machine,
-- and back over the Bear when the player leaves; each hand-off glides (Glide s, eased out; Reduced Motion: a snap).
-- Retention slice 3 (SLICE3-BRIEF R4 "Egg time!"): set's fourth argument may carry `price` (a number): a small Star chip
-- with the cheapest egg's price at the pill's top left (Bubble.priceText); none without it.
-- options: {parent, adornee() -> the pet's part (fallback), origin() -> the pet's ground point (Vector3) or nil,
--   onTap(), onClose(), reduced() -> bool, text(key) -> words, hidden() -> true under a menu, card or the Deck,
--   ribbon(on), machine() -> the point over the egg machine (Vector3) or nil, root() -> the player's position (Vector3)
--   or nil and hub() -> the plaza's middle (beta (65) row 2; without root() a machine bubble is always over the machine)}
local RunService=game:GetService("RunService")
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GiftArt=require(Shared:WaitForChild("GiftArt"))
local Draw=require(script.Parent:WaitForChild("GiftEggArt"))
local Corner=require(Shared:WaitForChild("EggCorner"))
local Bubble={};Bubble.__index=Bubble
Bubble.Ink=GiftArt.color("ink");Bubble.Fill=Color3.fromHex("#FFFFFF")
Bubble.H=68;Bubble.Lift=2.4
Bubble.Icon=GiftArt.EggSizes.pill
Bubble.Height=2.6   -- studs from the pet's ground point to the body (the old adornee) before the lift
Bubble.EaseY=10     -- 1/s: how fast the height follows the ground point (the hops are filtered, a slope is not)
Bubble.Glide=.45    -- s: the hand-off between the Bear and the machine (beta (65) row 2)
-- The words' box (beta 46 note 14): they start right of the icon at TextX; ClearX keeps them off the x (28 px at the
-- pill's top right, 4 px out) with a margin; the pill is MinW..MaxW wide, longer words shrink to fit (TextScaled).
Bubble.TextX=66;Bubble.ClearX=40;Bubble.MinW=200;Bubble.MaxW=360
Bubble.HeadH=26;Bubble.SubH=18;Bubble.HeadY=10;Bubble.SubY=36
Bubble.HeadFont=Enum.Font.BuilderSansExtraBold;Bubble.HeadSize=20
Bubble.SubFont=Enum.Font.BuilderSansBold;Bubble.SubSize=14

local node=Draw.node
local function on(signal,fn)if typeof(signal)=="RBXScriptSignal"then return signal:Connect(fn)end;return nil end
local function round(parent,r)node("UICorner",parent,{CornerRadius=r or UDim.new(.5,0)})end

-- Pure: the pill's layout for words headW and subW px wide (subW 0 or nil: a head-only line). -> {w (the pill), textW,
-- headY, subY, headScaled, subScaled}. Head only: centred on the pill's height; with a sub: the two-line look.
function Bubble.layout(headW,subW)
	headW=math.max(0,tonumber(headW)or 0);subW=math.max(0,tonumber(subW)or 0)
	local need=math.ceil(math.max(headW,subW))
	local w=math.clamp(Bubble.TextX+need+Bubble.ClearX,Bubble.MinW,Bubble.MaxW)
	local textW=w-Bubble.TextX-Bubble.ClearX
	local headY=if subW>0 then Bubble.HeadY else math.floor((Bubble.H-Bubble.HeadH)/2)
	return{w=w,textW=textW,headY=headY,subY=Bubble.SubY,headScaled=headW>textW,subScaled=subW>textW}
end
-- The words' width in px (TextService), 0 when it cannot be measured.
local function measure(text,size,font)
	if type(text)~="string"or text==""then return 0 end
	local ok,v=pcall(function()return game:GetService("TextService"):GetTextSize(text,size,font,Vector2.new(4000,200))end)
	return if ok and typeof(v)=="Vector2"then v.X else 0
end
Bubble.measure=measure
-- Pure (beta (64) row 2): the anchor's target height over the point `at` of kind `mode` ("machine": the point itself;
-- "ground": the pet's ground point + Height; else a part's centre + 1.5).
function Bubble.targetY(at,mode)
	if mode=="machine"then return at.Y end
	return at.Y+(if mode=="ground"then Bubble.Height else 1.5)
end
-- Pure (beta (65) row 2): does a bubble that wants the machine (`want`) hang over it now? Only with the player in the
-- plaza and the machine's point known; else over the Bear.
function Bubble.overMachine(want,plaza,point)
	return want==true and plaza==true and typeof(point)=="Vector3"
end
-- Pure (beta (65) row 2): how far along the hand-off is `t` s in (0..1, eased out; 1: arrived).
function Bubble.glideK(t)
	local x=math.clamp((tonumber(t)or 0)/Bubble.Glide,0,1)
	return 1-(1-x)^3
end
-- Pure (beta (64) row 3): is the "x" drawn? Not on a locked bubble.
function Bubble.closable(look)return not(type(look)=="table"and look.locked==true)end
-- Pure (retention slice 3): the price chip's words, or nil (no chip).
function Bubble.priceText(look)
	local price=type(look)=="table"and tonumber(look.price)or nil
	if not price or price<=0 then return nil end
	return "\u{2605} "..tostring(math.floor(price))
end
-- Pure: the anchor's next height, easing from `current` toward `target` over dt (exact when there is no current).
function Bubble.easeY(current,target,dt)
	if type(current)~="number"then return target end
	local k=1-math.exp(-Bubble.EaseY*math.max(0,dt or 0))
	return current+(target-current)*k
end

Bubble.TapGap=.3 -- s: Activated and a press's end on one click are one tap
function Bubble.new(options)
	local self=setmetatable({options=options,time=0},Bubble)
	local gui=node("BillboardGui",options.parent,{Name="EggDropGiftBubble",Size=UDim2.fromOffset(268,Bubble.H+8),AlwaysOnTop=true,Active=true,
		LightInfluence=0,ResetOnSpawn=false,Enabled=false,MaxDistance=140,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
	local pill=node("TextButton",gui,{Name="Pill",Text="",AutoButtonColor=false,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
		Size=UDim2.fromOffset(260,Bubble.H),BackgroundColor3=Bubble.Fill,BorderSizePixel=0,Selectable=true})
	round(pill,UDim.new(0,Bubble.H/2));node("UIStroke",pill,{Color=Bubble.Ink,Thickness=2})
	-- the icon: the 44 px wrapped egg on glass with a pink stroke
	local icon=node("Frame",pill,{Name="Icon",AnchorPoint=Vector2.new(0,.5),Position=UDim2.new(0,10,.5,0),Size=UDim2.fromOffset(Bubble.Icon+4,Bubble.Icon+4),
		BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=GiftArt.GlassTransparency,BorderSizePixel=0,ZIndex=2})
	round(icon);node("UIStroke",icon,{Color=GiftArt.color("pink"),Thickness=2})
	Draw.egg(icon,Bubble.Icon-8,nil,3)
	-- Beta (67): a Pocket Deck picture for the deck invite (NeedBubble's flat deck icon), shown in place of the egg
	self.deckIcon=node("ImageLabel",icon,{Name="DeckIcon",BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
		Size=UDim2.fromScale(.78,.78),Image="rbxassetid://83400081676425",ScaleType=Enum.ScaleType.Fit,ZIndex=4,Visible=false})
	self.iconFrame=icon
	self.head=node("TextLabel",pill,{Name="Head",BackgroundTransparency=1,Position=UDim2.fromOffset(Bubble.TextX,Bubble.HeadY),
		Size=UDim2.new(1,-(Bubble.TextX+Bubble.ClearX),0,Bubble.HeadH),Font=Bubble.HeadFont,TextSize=Bubble.HeadSize,TextColor3=Bubble.Ink,
		TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,Text=""})
	node("UITextSizeConstraint",self.head,{MaxTextSize=Bubble.HeadSize,MinTextSize=10})
	self.sub=node("TextLabel",pill,{Name="Sub",BackgroundTransparency=1,Position=UDim2.fromOffset(Bubble.TextX,Bubble.SubY),
		Size=UDim2.new(1,-(Bubble.TextX+Bubble.ClearX),0,Bubble.SubH),Font=Bubble.SubFont,TextSize=Bubble.SubSize,TextColor3=Bubble.Ink,
		TextTransparency=.3,TextXAlignment=Enum.TextXAlignment.Left,Text=""})
	node("UITextSizeConstraint",self.sub,{MaxTextSize=Bubble.SubSize,MinTextSize=9})
	local close=node("TextButton",pill,{Name="Close",Text="×",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,4,0,-4),Size=UDim2.fromOffset(28,28),
		BackgroundColor3=Bubble.Ink,TextColor3=Bubble.Fill,Font=Enum.Font.GothamBold,TextSize=20,AutoButtonColor=true,BorderSizePixel=0,Selectable=true})
	round(close)
	-- retention slice 3: the price chip ("Egg time!"), hidden unless set's look has a price
	self.price=node("TextLabel",pill,{Name="Price",AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,6,0,6),Size=UDim2.fromOffset(52,20),
		BackgroundColor3=Bubble.Ink,TextColor3=Color3.fromRGB(255,229,138),Font=Enum.Font.GothamBold,TextSize=13,Text="",BorderSizePixel=0,
		Visible=false,ZIndex=5})
	round(self.price)
	-- Beta 49 note 4: an Active billboard in PlayerGui; never through the Pocket Deck or a full screen (WorldInput).
	local function free()return not require(script.Parent.WorldInput).blocked() end
	-- Retention slice 3 Studio check (2026-12-05): a billboard button can miss its first Activated (the first click on
	-- "A gift for you!" did nothing; NeedBubble's beta 14 B3b saw it for touches). A press that begins and ends on the pill
	-- counts too; one tap a press (Bubble.TapGap).
	local function tapped()
		if self.shown and options.onTap and free()and os.clock()-(self.tappedAt or -math.huge)>=Bubble.TapGap then
			self.tappedAt=os.clock();options.onTap()
		end
	end
	on(pill.Activated,tapped)
	local function press(input)
		return input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1
	end
	on(pill.InputBegan,function(input)if press(input)then self.pressing={at=os.clock(),from=input.Position}end end)
	on(pill.InputEnded,function(input)
		if not press(input)then return end
		local hold=self.pressing;self.pressing=nil
		if not(hold and os.clock()-hold.at<=.6 and(input.Position-hold.from).Magnitude<=24)then return end
		-- never the "x" (a child button: its press may reach the pill too; billboard AbsolutePosition is not screen space)
		if self.closePressAt and os.clock()-self.closePressAt<=.6 then return end
		tapped()
	end)
	on(close.InputBegan,function(input)if press(input)then self.closePressAt=os.clock()end end)
	on(close.Activated,function()if self.shown and close.Visible and options.onClose and free()then options.onClose()end end)
	self.gui,self.pill,self.close=gui,pill,close
	-- The un-animated anchor: a client-only part (never replicated, never hit by a ray), moved every rendered frame.
	local ok,anchor=pcall(function()
		local part=Instance.new("Part")
		part.Name="EggDropGiftBubbleAnchor";part.Anchored=true;part.CanCollide=false;part.CanQuery=false;part.CanTouch=false
		part.Transparency=1;part.Size=Vector3.new(.2,.2,.2);part.CastShadow=false
		part.Parent=workspace.CurrentCamera or workspace
		return part
	end)
	self.anchor=if ok then anchor else nil
	if RunService:IsClient()then
		self.render=RunService.RenderStepped:Connect(function(dt)pcall(self.place,self,dt)end)
	end
	return self
end
function Bubble:reduced()return self.options.reduced~=nil and self.options.reduced()==true end
function Bubble:set(visible,head,sub,look)
	self.shown=visible==true
	if not self.shown then self.gui.Enabled=false end -- beta 44 note 3: gone the moment it is told (Hatch free! pressed)
	if self.shown then
		-- beta (64) rows 2 and 3: no "x" on a locked bubble; a machine bubble hangs over the machine (snapped on a change)
		self.close.Visible=Bubble.closable(look)
		local priceText=Bubble.priceText(look)
		if self.price then self.price.Visible=priceText~=nil;self.price.Text=priceText or ""end
		-- beta (67): the deck invite's picture is the Pocket Deck; every other bubble keeps the wrapped egg
		local deck=type(look)=="table"and look.icon=="deck"
		if self.deckIcon then
			self.deckIcon.Visible=deck
			for _,child in ipairs(self.iconFrame:GetChildren())do
				if child~=self.deckIcon and child:IsA("GuiObject")then child.Visible=not deck end
			end
		end
		local where=if type(look)=="table"and look.machine==true then "machine"else nil
		if where~=self.where then self.where=where;self.y=nil end
		local text=self.options.text or function(k)return k end
		self.head.Text=text(head or "");self.sub.Text=if sub then text(sub)else ""
		self.headW=measure(self.head.Text,Bubble.HeadSize,Bubble.HeadFont)
		self.subW=measure(self.sub.Text,Bubble.SubSize,Bubble.SubFont)
		self:fit()
	end
end
-- Size the pill (and its BillboardGui) to the words and place them (Bubble.layout).
function Bubble:fit()
	local L=Bubble.layout(self.headW,if self.sub.Text~=""then self.subW else 0)
	self.layoutNow=L
	self.pill.Size=UDim2.fromOffset(L.w,Bubble.H)
	self.gui.Size=UDim2.fromOffset(L.w+8,Bubble.H+8)
	self.head.Position=UDim2.fromOffset(Bubble.TextX,L.headY);self.head.Size=UDim2.fromOffset(L.textW,Bubble.HeadH)
	self.head.TextScaled=L.headScaled
	self.sub.Position=UDim2.fromOffset(Bubble.TextX,L.subY);self.sub.Size=UDim2.fromOffset(L.textW,Bubble.SubH)
	self.sub.TextScaled=L.subScaled
end
-- The words as drawn can be wider than measured (a translation shown in their place): fit to what is drawn.
function Bubble:refit()
	local L=self.layoutNow
	if not L then return end
	local grew=false
	if not L.headScaled and self.head.TextBounds.X>(self.headW or 0)+2 then self.headW=self.head.TextBounds.X;grew=true end
	if self.sub.Text~=""and not L.subScaled and self.sub.TextBounds.X>(self.subW or 0)+2 then self.subW=self.sub.TextBounds.X;grew=true end
	if grew then self:fit()end
end
function Bubble:hop()if not self:reduced()then self.hopAt=self.time end end
-- The machine draws the ribbon now (GiftRibbon); this only hands the state over.
function Bubble:ribbon(value)
	self.ribbonOn=value==true
	if self.options.ribbon then pcall(self.options.ribbon,self.ribbonOn)end
end
-- The chip is gone (part 2); kept as a no-op so an older caller never errors.
function Bubble:chip()end
-- Beta (65) row 2: is the player in the plaza (held, Corner.inPlaza's hysteresis)? No root() dep: yes (as beta 64).
function Bubble:plaza()
	local root=self.options.root
	if not root then return true end
	local ok,at=pcall(root)
	local hubOk,hub=pcall(function()return self.options.hub and self.options.hub()or nil end)
	self.inPlaza=Corner.inPlaza(if ok then at else nil,if hubOk then hub else nil,self.inPlaza)
	return self.inPlaza
end
-- The point the bubble hangs from now, and its kind: over the machine (beta (64) row 2, a machine bubble while the
-- machine is there and, beta (65) row 2, the player is in the plaza), else the pet's origin when the pet gives one
-- ("ground"), else its part ("part").
function Bubble:ground()
	if self.where=="machine"and self.options.machine then
		local m=self.options.machine()
		if Bubble.overMachine(true,self:plaza(),m)then return m,"machine"end
	else
		self.inPlaza=nil -- a fresh plaza test the next time a bubble wants the machine
	end
	local o=self.options.origin and self.options.origin()or nil
	if typeof(o)=="Vector3"then return o,"ground"end
	local part=self.options.adornee and self.options.adornee()or nil
	if part then return part.Position,"part"end
	return nil
end
-- Every rendered frame: the anchor goes to the pet (X, Z exact; Y eased), so the bubble never jitters with the walk;
-- over the machine it stands still (exact). Beta (65) row 2: when it changes between the Bear and the machine while
-- drawn, it glides from where it is to the new point (Glide s); a new bubble, a hidden one or Reduced Motion snaps.
function Bubble:place(dt)
	local anchor=self.anchor
	if not anchor then return end
	dt=math.max(0,dt or 0)
	local at,mode=self:ground()
	if not at then self.y=nil;self.mode=nil;self.glide=nil;return end
	local onMachine=mode=="machine"
	if self.mode~=nil and(self.mode=="machine")~=onMachine then
		-- the hand-off: from the drawn point (mid-glide too, so a quick turn back never jumps)
		self.glide=if self.y~=nil and self.gui.Enabled and not self:reduced()then{from=anchor.CFrame.Position,t=0}else nil
		self.y=nil
	end
	self.mode=mode
	local target=Bubble.targetY(at,mode)
	self.y=if onMachine then target else Bubble.easeY(self.y,target,dt)
	local point=Vector3.new(at.X,self.y,at.Z)
	if self.glide then
		self.glide.t+=dt
		local k=Bubble.glideK(self.glide.t)
		if k>=1 then self.glide=nil else point=self.glide.from:Lerp(point,k)end
	end
	anchor.CFrame=CFrame.new(point)
end
function Bubble:step(dt)
	self.time+=dt or 0
	local at=self:ground()
	local lift=0
	if self.hopAt then
		local t=(self.time-self.hopAt)/.45
		if t>=1 then self.hopAt=nil else lift=math.sin(t*math.pi)*.6 end
	end
	local hidden=self.options.hidden~=nil and self.options.hidden()==true
	local adornee=if self.anchor then self.anchor else(self.options.adornee and self.options.adornee()or nil)
	if self.anchor and self.y==nil and at then self:place(0)end
	self.gui.Adornee=if at then adornee else nil
	self.gui.Enabled=self.shown==true and at~=nil and adornee~=nil and not hidden
	self.gui.StudsOffsetWorldSpace=Vector3.new(0,Bubble.Lift+lift,0)
	if self.gui.Enabled then pcall(self.refit,self)end
end
function Bubble:destroy()
	if self.render then self.render:Disconnect();self.render=nil end
	if self.anchor then self.anchor:Destroy();self.anchor=nil end
	self.gui:Destroy()
end
return Bubble
