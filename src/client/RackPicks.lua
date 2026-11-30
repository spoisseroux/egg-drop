-- The Today's picks sheet (ROTATION-BRIEF 3, ARCH-REVIEW-ROTATION 12; switch daily_rack): over the Hatch eggs panel, a
-- card per pick with the pet wearing it (the Paint Egg's: the pet painted each pot), its rarity pill, owned marks and
-- the odds. The model is RackShop.sheet / RackShop.paintSheet (pure, spec-checked); this only draws it.
-- Previews reuse CardPreviewCache (lazy, one built per frame; posed once, never animated). A sparkle pick's finish shows
-- as its still colour plus 2D UISparks over its card (particles never draw in a ViewportFrame; Reduced Motion: none).
-- No clock anywhere: "New picks every day", "They come back".
-- open(host, model, options) -> sheet {root, button, close()}. options = {petId, phone, appearance() -> the pet's look,
-- reduced(), onClose()}. B / Esc / Backspace, the close x and (desktop) the button close it.
-- Slice 2 (ROTATION-2-BRIEF 1, 2): the Toy Colour Egg's cards are the toy in that colour (a still viewport through the
-- cache, RackArt.toyEntry; a locked one dimmed with "Get this toy from the Toy Egg"); the Deck Egg's are a plate's
-- texture on the handheld (RackArt.plate) or a ball theme's five balls (RackArt.balls), flat, no viewport, each card
-- trimmed in its accent.
-- Beta (58) look (LOOK-BETA58 section 1): every rect is RackPicksLayout's (pure, spec-checked): the phone's two columns
-- of 76 px horizontal cards, the desktop's 3-4 columns of vertical cards, one header row with InfoCard's close x, the
-- notice, the footer line inside the scroll, the green B key on desktop only. A preview is framed by its slot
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
-- Pure: a card's preview framing (CardPreviewCache.framing): a worn item's slot, the whole pet otherwise.
function Picks.framing(card,petId)
	if type(card)=="table"and type(card.wear)=="string"then
		local item=RackShop.item(petId,card.wear)
		return Cache.framing(item and item.slot)
	end
	return "whole"
end

function Picks.open(host,model,options)
	options=options or {}
	local self=setmetatable({model=model,options=options,cards={},closed=false},Picks)
	local phone=options.phone==true
	local W=math.max(200,host.Size.X.Offset);local H=math.max(200,host.Size.Y.Offset)
	local hasNotice=type(model.notice)=="string"and model.notice~=""
	local L=Layout.sheet(W,H,#model.cards,{phone=phone,notice=hasNotice})
	local S=L.S
	self.L=L
	local root=Kit.frame(host,"TodaysPicks","panel",UDim2.new(),UDim2.fromScale(1,1),if phone then nil else 16)
	root.Active=true;root.ZIndex=host.ZIndex+60
	self.root=root
	-- one header row: the title, the line beside it on the same baseline, the close x at its right
	local hd=L.header
	local titleW=math.min(math.ceil(Kit.measure(model.title,"Title",S.title).X)+4,math.floor(hd.w*.62))
	Kit.text(root,"Title",model.title,"text",{Name="Title",Position=UDim2.fromOffset(hd.x,hd.y),Size=UDim2.fromOffset(titleW,hd.h),
		TextSize=S.title,TextYAlignment=Enum.TextYAlignment.Bottom,TextTruncate=Enum.TextTruncate.AtEnd})
	Kit.text(root,"Body",model.line,"soft",{Name="Line",Position=UDim2.fromOffset(hd.x+titleW+10,hd.y),Size=UDim2.fromOffset(math.max(0,hd.w-titleW-10),hd.h-2),
		TextSize=S.line,TextYAlignment=Enum.TextYAlignment.Bottom,TextTruncate=Enum.TextTruncate.AtEnd})
	local closeKey=require(script.Parent.InfoCard).closeX(root,L.close,root.ZIndex+6)
	closeKey.Activated:Connect(function()self:close()end)
	self.closeKey=closeKey
	-- Beta 54 note 6: in onboarding the picks below are what comes later (RackShop.laterNotice): a lemon banner on top
	-- of the cards, so the gift's 100% and today's odds never read as the same thing.
	if L.notice then
		local n=L.notice
		local notice=Kit.frame(root,"Notice","selected",UDim2.fromOffset(n.x,n.y),UDim2.fromOffset(n.w,n.h),999)
		notice.ZIndex=root.ZIndex+2;Kit.stroke(notice);Kit.setSurface(notice,"light")
		local size=if phone then 13 else 15
		local words=Kit.text(notice,"Strong",model.notice,"text",{Name="Words",Position=UDim2.fromOffset(12,0),Size=UDim2.new(1,-24,1,0),
			TextSize=size,TextXAlignment=Enum.TextXAlignment.Center,TextScaled=true})
		local fit=Instance.new("UITextSizeConstraint");fit.MaxTextSize=size;fit.MinTextSize=11;fit.Parent=words
		words.ZIndex=notice.ZIndex+1
		root:SetAttribute("Notice",model.notice)
	end
	local list=Instance.new("ScrollingFrame")
	list.Name="Cards";list.BackgroundTransparency=1;list.BorderSizePixel=0;list.ZIndex=root.ZIndex+1
	list.Position=UDim2.fromOffset(L.list.x,L.list.y);list.Size=UDim2.fromOffset(L.list.w,L.list.h)
	list.ScrollingDirection=Enum.ScrollingDirection.Y;list.ElasticBehavior=Enum.ElasticBehavior.Never;list.ScrollBarThickness=4
	Kit.paint(list,"ScrollBarImageColor3","accent")
	list.Parent=root
	self.list=list
	local petId=options.petId or model.petId or "pip"
	local cw,ch=L.card.w,L.card.h
	self.cardH=ch
	local wd=L.words
	for i,card in ipairs(model.cards)do
		local x,y=Layout.cardAt(L,i)
		local frame=Kit.frame(list,"Card_"..card.id,"raised",UDim2.fromOffset(x,y),UDim2.fromOffset(cw,ch),12)
		frame:SetAttribute("Owned",card.owned==true);frame:SetAttribute("Rarity",card.rarity);frame:SetAttribute("Gift",card.gift==true)
		frame:SetAttribute("AccessibleLabel",card.name.." "..(card.pill or "").." "..(card.value or ""))
		frame:SetAttribute("Kind",card.kind)
		local well=Kit.frame(frame,"Well","well",UDim2.fromOffset(L.well.x,L.well.y),UDim2.fromOffset(L.well.w,L.well.h),10)
		well.ClipsDescendants=true
		-- the fallback: a colour fills the well itself (a rounded square, never a disc) until its preview is built
		local colour=Picks.colourOf(card)
		local deck=card.kind=="plate"or card.kind=="ball"
		local fillColour=colour or(if deck then card.color or card.accent else nil)
		local fill=nil
		if fillColour then
			fill=Kit.frame(well,"Fill",nil,UDim2.new(),UDim2.fromScale(1,1),10)
			fill.BackgroundTransparency=0;fill.BackgroundColor3=hex(fillColour)
		end
		-- the Deck Egg's cards: flat art over the well, the card trimmed in the plate's (or balls') accent
		if deck then
			local Art=require(script.Parent.RackArt)
			local ok=pcall(function()
				if card.kind=="plate"then Art.plate(well,card.plate,UDim2.fromScale(.1,.06),UDim2.fromScale(.8,.88),well.ZIndex+2)
				else Art.balls(well,card.ball,UDim2.fromScale(.04,.1),UDim2.fromScale(.92,.8),well.ZIndex+2)end
			end)
			if ok and fill then fill.Visible=false end
			local trim=Instance.new("UIStroke");trim.Name="Trim";trim.Thickness=2;trim.Color=hex(card.accent or card.color,Color3.new(1,1,1))
			trim.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;trim.Parent=frame
		end
		-- a colour's true-colour chip: a disc with a 2 px white ring at the well's bottom right, over the preview
		if colour then
			local chip=Kit.frame(well,"ColourChip",nil,UDim2.fromOffset(L.chip.x,L.chip.y),UDim2.fromOffset(L.chip.size,L.chip.size),999)
			chip.BackgroundTransparency=0;chip.BackgroundColor3=hex(colour);chip.ZIndex=well.ZIndex+4
			local ring=Instance.new("UIStroke");ring.Name="Ring";ring.Thickness=Layout.Ring;ring.Color=Color3.new(1,1,1)
			ring.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;ring.Parent=chip
		end
		if card.locked then frame:SetAttribute("Locked",true);well.BackgroundTransparency=math.max(well.BackgroundTransparency,.35)end
		Kit.text(frame,"Body",card.name,"text",{Name="Name",Position=UDim2.fromOffset(wd.name.x,wd.name.y),Size=UDim2.fromOffset(wd.name.w,wd.name.h),
			TextSize=S.name,TextTruncate=Enum.TextTruncate.AtEnd})
		if card.locked then
			-- a toy the player does not own yet: no pill, no odds, one soft line where they sit
			Kit.text(frame,"Small",card.value or "","soft",{Name="Value",Position=UDim2.fromOffset(wd.locked.x,wd.locked.y),
				Size=UDim2.fromOffset(wd.locked.w,wd.locked.h),TextSize=S.pill,TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top})
		else
			if card.pill then
				local pill=Kit.chip(frame,card.pill,"plain",S.pillH)
				pill.label.TextSize=S.pill;pill.set(card.pill,"plain")
				pill.root.Name="Pill";pill.root.Position=UDim2.fromOffset(wd.pill.x,wd.pill.y)
				local tint=hex(card.pillColor,hex(RackShop.Pill.common))
				Kit.paint(pill.root,"BackgroundColor3",function()return tint end)
				Kit.paint(pill.label,"TextColor3",function()return Color3.new(1,1,1)end)
			end
			local value=card.value or ""
			local v=Kit.text(frame,"Counter",value,if card.owned then "soft"else "text",{Name="Value",Position=UDim2.fromOffset(wd.value.x,wd.value.y),
				Size=UDim2.fromOffset(wd.value.w,wd.value.h),TextSize=S.counter,TextXAlignment=Enum.TextXAlignment.Right})
			v.AutoLocalize=card.owned==true
			if card.owned then
				local check=Kit.check(frame,S.check);check.set(true)
				local textW=math.ceil(Kit.measure(value,"Counter",S.counter).X)
				check.root.Position=UDim2.fromOffset(wd.value.x+wd.value.w-textW-4-S.check,wd.value.y+math.floor((wd.value.h-S.check)/2))
				check.root.ZIndex=frame.ZIndex+2
			end
		end
		local sparks=nil
		if card.sparkle then sparks=require(script.Parent.UISparks).new(well,well.ZIndex+8)end
		table.insert(self.cards,{card=card,frame=frame,well=well,fill=fill,sparks=sparks,y=y,framing=Picks.framing(card,petId)})
	end
	list.CanvasSize=UDim2.fromOffset(0,L.canvas)
	-- the footer line is the scroll's last item
	Kit.text(list,"Small",model.footer,"soft",{Name="Footer",Position=UDim2.fromOffset(L.footer.x+2,L.footer.y),Size=UDim2.fromOffset(L.footer.w-4,L.footer.h),
		TextSize=S.footer,TextWrapped=true})
	-- the tapped row's card first in view, its row's top at the window's top
	list.CanvasPosition=Vector2.new(0,Layout.landing(L,model.focus or 1,L.list.h))
	if L.key then
		local button=Kit.button(root,"PicksButton",{variant="primary",text=model.button,glyph="B",size=Vector2.new(L.key.w,L.key.h),selectable=true})
		button.Position=UDim2.fromOffset(L.key.x,L.key.y)
		button.Activated:Connect(function()self:close()end)
		self.button=button
	else
		-- a phone has no bottom bar: the close x is the sheet's one key (the onboarding pointer's and the gamepad's)
		closeKey.Selectable=true
		self.button=closeKey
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
		local window,at=list.AbsoluteWindowSize.Y,list.CanvasPosition.Y
		if window<=0 then window=list.Size.Y.Offset end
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
