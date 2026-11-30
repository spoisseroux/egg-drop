-- The Today's picks sheet (ROTATION-BRIEF 3, ARCH-REVIEW-ROTATION 12; switch daily_rack): over the Hatch eggs panel, a
-- card per pick with the pet wearing it (the Paint Egg's: the pet painted each pot), its rarity pill, owned marks and
-- the odds. The model is RackShop.sheet / RackShop.paintSheet (pure, spec-checked); this only draws it.
-- Previews reuse CardPreviewCache (lazy, one built per frame; posed once, never animated). A sparkle pick's finish shows
-- as its still colour plus 2D UISparks over its card (particles never draw in a ViewportFrame; Reduced Motion: none).
-- No clock anywhere: "New picks every day", "They come back".
-- open(host, model, options) -> sheet {root, button, close()}. options = {petId, phone, appearance() -> the pet's look,
-- reduced(), onClose()}. B / Esc / Backspace, the close x and (desktop) the button close it.
-- Slice 2 (ROTATION-2-BRIEF 1, 2): the Toy Colour Egg's cards are the toy in that colour (a still viewport through the
-- cache, RackArt.toyEntry; a locked one dimmed with "Get this toy from the Toy Egg"); the Deck Egg's are the plate on
-- the landscape Pocket Deck (RackArt.plate) or a pile of the theme's big balls (RackArt.balls; beta (62) row 14), flat,
-- no viewport, in a landscape well, each card trimmed in its accent.
-- Beta (58) look (LOOK-BETA58 sections 1 and 3): every rect is RackPicksLayout's (pure, spec-checked): the phone's two
-- columns of 76 px horizontal tiles, the desktop's 3-4 columns of vertical tiles, Hatch eggs' own shell and header (the
-- title plate, the back key), the notice, the footer line inside the scroll, the green B key on desktop only. Cards are
-- Kit.tile cream tiles (shown only: never pressed or focused) with Kit.well wells. A preview is framed by its slot
-- (CardPreviewCache.framing / shot: head and shoulders for a hat, head to belly for a neck piece, the whole pet
-- otherwise, the wings pose for the back), stays while any part of its card is in the window plus a row either side
-- (RackPicksLayout.live: 10 on a phone, 12 on desktop), and is never swapped for the fallback while it shows. A colour's
-- card: the pet in that colour with a true-colour chip (white ring) at the well's bottom right; until the preview is
-- built the well itself is filled with the colour (never a floating disc).
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local GuiService=game:GetService("GuiService")
local UserInputService=game:GetService("UserInputService")
local ContextActionService=game:GetService("ContextActionService")
local Shared=game:GetService("ReplicatedStorage").Shared
local Kit=require(script.Parent.DeckKit)
local Cache=require(script.Parent.CardPreviewCache)
local RackShop=require(script.Parent.RackShop)
local Layout=require(script.Parent.RackPicksLayout)
local Pets=require(Shared.PetCatalog)
local Picks={};Picks.__index=Picks
Picks.Action="EggDropTodaysPicks"

local function hex(value,fallback)
	local ok,color=pcall(Color3.fromHex,value or "")
	return if ok then color else fallback or Color3.new(1,1,1)
end
-- The look a card previews (nil: no preview, its fallback stays). A wearable: the base look wearing only it (beta 49 note 3).
local function lookFor(card,petId,base)
	if card.wear then return RackShop.wearing(base,petId,card.wear)end
	-- the colour system's Paint Egg: the pet's base look in that colour, finish or charm (tap a row: see it on the pet)
	if card.kind=="paint"and card.paintId then return RackShop.painted(petId,card.paintId)end
	local Hue=nil
	if card.paint or card.finishJar then Hue=require(script.Parent.HueEggView)end
	if card.paint then return Hue.previewAppearance(base,"hue",card.paint,"main")end
	if card.finishJar then return Hue.previewAppearance(base,"finish",card.finishJar,"main")end
	return nil
end
-- Pure: is a card a colour (the pet painted, a true-colour chip)? Its colour (hex), or nil.
function Picks.colourOf(card)
	if type(card)~="table"then return nil end
	local colour=(card.kind=="paint"and card.paintKind=="colour")or card.paint~=nil
	return if colour and type(card.color)=="string"then card.color else nil
end
-- Pure: a card's preview framing (CardPreviewCache.framing): a worn item's slot, a charm's own (beta (62) row 6: the
-- charm floats above the head and was cut off), the whole pet otherwise.
function Picks.isCharm(card)
	return type(card)=="table"and(card.kind=="charm"or(card.kind=="paint"and card.paintKind=="charm"))
end
function Picks.framing(card,petId)
	if type(card)=="table"and type(card.wear)=="string"then
		local item=RackShop.item(petId,card.wear)
		return Cache.framing(item and item.slot)
	end
	if Picks.isCharm(card)then return "charm"end
	return "whole"
end

function Picks.open(host,model,options)
	options=options or {}
	local self=setmetatable({model=model,options=options,cards={},closed=false},Picks)
	local phone=options.phone==true
	local W=math.max(200,host.Size.X.Offset);local H=math.max(200,host.Size.Y.Offset)
	local hasNotice=type(model.notice)=="string"and model.notice~=""
	-- beta (62) row 14: the Deck Egg's cards get a landscape well (the landscape Pocket Deck, the big balls)
	local L=Layout.sheet(W,H,#model.cards,{phone=phone,notice=hasNotice,wide=model.kind=="deck"})
	local S=L.S
	self.L=L
	-- the shell (LOOK-BETA58 3): Hatch eggs' own. A phone: Kit.sheet (rim, lip, ink outline, the moving checker) under a
	-- clear root; desktop: the panel with its stroke, halftone and gradient.
	local root,body
	if phone then
		root=Kit.frame(host,"TodaysPicks",nil,UDim2.new(),UDim2.fromScale(1,1))
		root.Active=true;root.ZIndex=host.ZIndex+60
		local sheet=Kit.sheet(root,W,H)
		Kit.halftone(root,"hatch",true)
		body=Kit.frame(root,"Body",nil,UDim2.new(),UDim2.fromScale(1,1));body.ZIndex=sheet.ZIndex+3
	else
		root=Kit.frame(host,"TodaysPicks","panel",UDim2.new(),UDim2.fromScale(1,1),30)
		root.Active=true;root.ZIndex=host.ZIndex+60;root.ClipsDescendants=true
		Kit.stroke(root)
		Kit.halftone(root,"hatch")
		local gradient=Kit.frame(root,"Gradient",nil,UDim2.new(),UDim2.fromScale(1,1),30);gradient.BackgroundTransparency=0;gradient.BackgroundColor3=Color3.new(1,1,1)
		Kit.node("UIGradient",gradient,{Rotation=90,Color=ColorSequence.new(Color3.new(1,1,1),Color3.new(0,0,0)),Transparency=NumberSequence.new(.97,.88)})
		body=root
	end
	self.root=root
	-- Hatch eggs' header: the orange title plate with its sparkle and the round cream back key (no Stars: nothing is
	-- bought here; no "?")
	local header=Kit.header(body,{title=model.title,eyebrow=model.line,tint="hatch",compact=phone,width=W,left=24,wallet=false,help=false,
		onBack=function()self:close()end})
	header.root.ZIndex=body.ZIndex+1
	local back=header.back.root;back.Selectable=true
	self.header=header;self.back=back
	-- Beta 54 note 6: in onboarding the picks below are what comes later (RackShop.laterNotice): a lemon banner on top
	-- of the cards, so the gift's 100% and today's odds never read as the same thing.
	if L.notice then
		local n=L.notice
		local notice=Kit.frame(body,"Notice","selected",UDim2.fromOffset(n.x,n.y),UDim2.fromOffset(n.w,n.h),999)
		notice.ZIndex=body.ZIndex+2;Kit.stroke(notice);Kit.setSurface(notice,"light")
		local size=if phone then 13 else 15
		local words=Kit.text(notice,"Strong",model.notice,"text",{Name="Words",Position=UDim2.fromOffset(12,0),Size=UDim2.new(1,-24,1,0),
			TextSize=size,TextXAlignment=Enum.TextXAlignment.Center,TextScaled=true})
		local fit=Instance.new("UITextSizeConstraint");fit.MaxTextSize=size;fit.MinTextSize=11;fit.Parent=words
		words.ZIndex=notice.ZIndex+1
		root:SetAttribute("Notice",model.notice)
	end
	local list=Instance.new("ScrollingFrame")
	list.Name="Cards";list.BackgroundTransparency=1;list.BorderSizePixel=0;list.ZIndex=body.ZIndex+1
	list.Position=UDim2.fromOffset(L.list.x,L.list.y);list.Size=UDim2.fromOffset(L.list.w,L.list.h)
	list.ScrollingDirection=Enum.ScrollingDirection.Y;list.ElasticBehavior=Enum.ElasticBehavior.Never;list.ScrollBarThickness=4
	Kit.paint(list,"ScrollBarImageColor3","accent")
	list.Parent=body
	self.list=list
	local petId=options.petId or model.petId or "pip"
	local cw,ch=L.card.w,L.card.h
	self.cardH=ch
	local wd=L.words
	for i,card in ipairs(model.cards)do
		local x,y=Layout.cardAt(L,i)
		-- a cream tile with its ink outline and lip (Hatch eggs' rows), shown only: it never presses, hovers or takes focus
		local frame,tileState=Kit.tile(list,"Card_"..card.id,{radius=12,compact=phone,selectable=false,
			position=UDim2.fromOffset(x,y),size=UDim2.fromOffset(cw,ch)})
		Kit.setTileLip(frame,Kit.tileLip(phone))
		frame.Interactable=false;frame.Active=false
		frame:SetAttribute("Owned",card.owned==true);frame:SetAttribute("Rarity",card.rarity);frame:SetAttribute("Gift",card.gift==true)
		frame:SetAttribute("AccessibleLabel",card.name.." "..(card.pill or "").." "..(card.value or ""))
		frame:SetAttribute("Kind",card.kind)
		local well=Kit.well(frame,"Well",UDim2.fromOffset(L.well.x,L.well.y),UDim2.fromOffset(L.well.w,L.well.h),10)
		well.ClipsDescendants=true
		-- the fallback: a colour fills the well itself (a rounded square, never a disc) until its preview is built
		local colour=Picks.colourOf(card)
		local deck=card.kind=="plate"or card.kind=="ball"
		local fillColour=colour or(if deck then card.color or card.accent else nil)
		local fill=nil
		if fillColour then
			fill=Kit.frame(well,"Fill",nil,UDim2.new(),UDim2.fromScale(1,1),10)
			fill.BackgroundTransparency=0;fill.BackgroundColor3=hex(fillColour);fill.ZIndex=well.ZIndex+1
		end
		-- the Deck Egg's cards: flat art over the well, the tile's outline in the plate's (or balls') accent
		if deck then
			local Art=require(script.Parent.RackArt)
			local ok=pcall(function()
				-- beta (62) row 14: the landscape deck fills the well (a 4 px margin); the balls are a big pile filling it
				if card.kind=="plate"then Art.plate(well,card.plate,UDim2.new(0,4,0,4),UDim2.new(1,-8,1,-8),well.ZIndex+2)
				else Art.balls(well,card.ball,UDim2.new(),UDim2.fromScale(1,1),well.ZIndex+2)end
			end)
			if ok and fill then fill.Visible=false end
			local accent=hex(card.accent or card.color,Color3.new(1,1,1))
			if tileState and tileState.stroke then Kit.paint(tileState.stroke,"Color",function()return accent end)end
		end
		-- a colour's true-colour chip: a disc with a 2 px white ring at the well's bottom right, over the preview
		if colour then
			local chip=Kit.frame(well,"ColourChip",nil,UDim2.fromOffset(L.chip.x,L.chip.y),UDim2.fromOffset(L.chip.size,L.chip.size),999)
			chip.BackgroundTransparency=0;chip.BackgroundColor3=hex(colour);chip.ZIndex=well.ZIndex+4
			local ring=Instance.new("UIStroke");ring.Name="Ring";ring.Thickness=Layout.Ring;ring.Color=Color3.new(1,1,1)
			ring.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;ring.Parent=chip
		end
		if card.locked then frame:SetAttribute("Locked",true);well.BackgroundTransparency=math.max(well.BackgroundTransparency,.35)end
		Kit.text(frame,"Name",card.name,"text",{Name="Name",Position=UDim2.fromOffset(wd.name.x,wd.name.y),Size=UDim2.fromOffset(wd.name.w,wd.name.h),
			TextSize=S.name,TextTruncate=Enum.TextTruncate.AtEnd})
		if card.locked then
			-- a toy the player does not own yet: no pill, no odds, one soft line where they sit
			Kit.text(frame,"Small",card.value or "","soft",{Name="Value",Position=UDim2.fromOffset(wd.locked.x,wd.locked.y),
				Size=UDim2.fromOffset(wd.locked.w,wd.locked.h),TextSize=S.pill,TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top})
		else
			-- the words row: the rarity capsule (as the odds rows'), the % in ink; a narrow row drops the word, then the %
			local value=card.value or ""
			local valueW=math.ceil(Kit.measure(value,"Counter",S.counter).X)
			local pillW=if card.pill then math.ceil(Kit.measure(card.pill,"Small",S.pill).X)+14 else nil
			local fit=Layout.fitRow(wd.value.w,pillW,valueW+(if card.owned then S.check+4 else 0))
			local tint=hex(card.pillColor,hex(RackShop.Pill.common))
			if fit.pill=="word"then
				local pill=Kit.frame(frame,"Pill",nil,UDim2.fromOffset(wd.pill.x,wd.pill.y),UDim2.fromOffset(pillW,wd.pill.h),999)
				pill.BackgroundTransparency=0;pill.BackgroundColor3=tint
				local word=Kit.text(pill,"Small",card.pill,"text",{Name="Word",Size=UDim2.fromScale(1,1),TextSize=S.pill,TextXAlignment=Enum.TextXAlignment.Center})
				Kit.paint(word,"TextColor3",function()return Color3.new(1,1,1)end)
			elseif fit.pill=="dot"then
				local d=Layout.Dot
				local dot=Kit.frame(frame,"Pill",nil,UDim2.fromOffset(wd.pill.x,wd.pill.y+math.floor((wd.pill.h-d)/2)),UDim2.fromOffset(d,d),999)
				dot.BackgroundTransparency=0;dot.BackgroundColor3=tint
			end
			if fit.value then
				local v=Kit.text(frame,"Counter",value,if card.owned then "soft"else "text",{Name="Value",Position=UDim2.fromOffset(wd.value.x,wd.value.y),
					Size=UDim2.fromOffset(wd.value.w,wd.value.h),TextSize=S.counter,TextXAlignment=Enum.TextXAlignment.Right})
				v.AutoLocalize=card.owned==true
				if card.owned then
					local check=Kit.check(frame,S.check);check.set(true)
					check.root.Position=UDim2.fromOffset(wd.value.x+wd.value.w-valueW-4-S.check,wd.value.y+math.floor((wd.value.h-S.check)/2))
					check.root.ZIndex=frame.ZIndex+2
				end
			end
		end
		local sparks=nil
		if card.sparkle then sparks=require(script.Parent.UISparks).new(well,well.ZIndex+8)end
		table.insert(self.cards,{card=card,frame=frame,well=well,fill=fill,sparks=sparks,y=y,framing=Picks.framing(card,petId)})
	end
	list.CanvasSize=UDim2.fromOffset(0,L.canvas)
	-- the footer line is the scroll's last item, on the sheet
	Kit.text(list,"Small",model.footer,"soft",{Name="Footer",Position=UDim2.fromOffset(L.footer.x+2,L.footer.y),Size=UDim2.fromOffset(math.max(0,L.footer.w-4),L.footer.h),
		TextSize=S.footer,TextWrapped=true})
	-- the tapped row's card first in view, its row's top at the window's top
	list.CanvasPosition=Vector2.new(0,Layout.landing(L,model.focus or 1,L.list.h))
	if L.key then
		local button=Kit.button(body,"PicksButton",{variant="primary",text=model.button,glyph="B",size=Vector2.new(L.key.w,L.key.h),selectable=true})
		button.Position=UDim2.fromOffset(L.key.x,L.key.y)
		button.Activated:Connect(function()self:close()end)
		self.button=button
	else
		-- a phone has no bottom bar: the header's back key is the sheet's one key (the onboarding pointer's and the gamepad's)
		self.button=back
	end
	-- previews: lazy, one built a frame, at most L.live on cards
	self.cache=Cache.new({live=L.live,size=L.live+8})
	local pet=Pets.byId[petId]or Pets.byId.pip
	local base=nil
	local function baseLook()
		if base==nil then base=(options.appearance and options.appearance())or {}end
		return base
	end
	local function reduced()return GuiService.ReducedMotionEnabled or(options.reduced~=nil and options.reduced()==true)end
	self.beat=RunService.Heartbeat:Connect(function(dt)
		if self.closed or not root.Parent then return end
		-- the scroll's own px (CanvasPosition's space), never AbsoluteWindowSize: the Hatch eggs panel's UIScale scales that
		local window,at=L.list.h,list.CanvasPosition.Y
		-- beta 58: a card keeps its preview while any part of it shows, plus a row either side (RackPicksLayout.live)
		local _,live=Layout.live(L,at,window)
		local wanted={}
		for i,entry in ipairs(self.cards)do
			local look=entry.look
			if look==nil then look=lookFor(entry.card,petId,baseLook())or false;entry.look=look end
			if entry.card.kind=="toy"and entry.card.toy then
				-- the toy in that colour, still (no pet): RackArt.toyEntry, cached like a pet preview
				local card=entry.card
				table.insert(wanted,{holder=entry.well,key="toy:"..tostring(card.toy)..":"..tostring(card.skin),visible=live[i]==true,
					build=function()return require(script.Parent.RackArt).toyEntry(card.toy,card.skin)end})
			elseif look then
				table.insert(wanted,{holder=entry.well,key=Cache.key(petId,entry.card.id,nil),visible=live[i]==true,
					build=function()return Cache.buildPet(pet,look,.95,nil,entry.framing)end})
			end
			if entry.sparks then
				local size=entry.well.AbsoluteSize
				entry.sparks:step(dt,Vector2.new(size.X*.5,size.Y*.3),math.max(1,size.X/120),not reduced()and Layout.showing(entry.y,self.cardH,at,window))
			end
		end
		self.cache:pump(wanted,function(holder)
			local fill=holder:FindFirstChild("Fill");if fill then fill.Visible=false end
		end)
	end)
	self.cache.onDetach=function(holder)
		local fill=holder.Parent and holder:FindFirstChild("Fill");if fill then fill.Visible=true end
	end
	ContextActionService:BindActionAtPriority(Picks.Action,function(_,state)
		if self.closed or GuiService.MenuIsOpen then return Enum.ContextActionResult.Pass end
		if state==Enum.UserInputState.Begin then self:close()end
		return Enum.ContextActionResult.Sink
	end,false,Enum.ContextActionPriority.High.Value+840,Enum.KeyCode.ButtonB,Enum.KeyCode.Escape,Enum.KeyCode.Backspace)
	if string.match(UserInputService:GetLastInputType().Name,"^Gamepad")and Players.LocalPlayer then GuiService.SelectedObject=self.button end
	root.Destroying:Connect(function()if not self.closed then self:close()end end)
	return self
end

function Picks:close()
	if self.closed then return end
	self.closed=true
	pcall(function()ContextActionService:UnbindAction(Picks.Action)end)
	if self.beat then self.beat:Disconnect();self.beat=nil end
	if self.cache then pcall(self.cache.clear,self.cache)end
	for _,entry in ipairs(self.cards)do if entry.sparks then pcall(entry.sparks.destroy,entry.sparks)end end
	if GuiService.SelectedObject and self.root and GuiService.SelectedObject:IsDescendantOf(self.root)then GuiService.SelectedObject=nil end
	if self.root and self.root.Parent then self.root:Destroy()end
	if self.options.onClose then pcall(self.options.onClose)end
end

return Picks
