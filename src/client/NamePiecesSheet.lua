-- Beta 61 row 15 (Spencer: "we need more names pieces, and to be able to see all the names somehow"): a sheet listing
-- every piece in the Names Egg, the ones already found highlighted. It opens from the reveal's "+N more" cell (the odds
-- tray's last cell, RowId "more": attachMore) and from the Names Egg's "See every piece" row on Hatch eggs.
-- Beta (62) row 13 (Spencer: "The names preview of what's available in the egg is weird and doesn't match the other ui /
-- goes into the Roblox ui area"; shot-09: the title sat under the Roblox buttons and the close key showed a broken
-- glyph): rebuilt from the parts the Today's picks sheet uses (RackPicks, LOOK-BETA58 3). It draws in its own ScreenGui
-- inside the device's safe area (one DisplayOrder over the screen that opened it) and starts under the Roblox controls
-- (Kit.sheetTop). A phone: Kit.sheet (rim, lip, ink outline, the moving checker) filling the safe area; desktop: the
-- panel with its stroke, halftone and gradient, centred. Kit.header: the orange title plate and the round cream back
-- key (the standard close). Under it "{found} of {total} found", then a scrolling grid of Kit.tile cream tiles in the
-- egg's own order: a piece you have is lemon (Hatch eggs' selected tile) with a check, one still to find is cream with
-- its name in the soft ink. A tap outside the sheet, the back key, B, Escape or Backspace close it before anything under
-- it hears them. Names are proper names: never auto-translated.
-- Beta (63) row 8 (Spencer: "and rarities for names too"): every tile also shows its rarity pill (the Customization
-- picks' colours, RackShop.Pill) and its own chance ("1.2%", NameCatalog.chanceText: the 40 add up to 100%) on a
-- second line, rarest last (common first, then the egg's order, as the picks sheet sorts). A restricted player's
-- egg never rolls, so its tiles show the pill without a chance.
-- Pure (spec'd offline): rows(names), layout(W, H, count, phone, top), cellParts(L), copy(found, total). The view
-- needs the engine.
local ContextActionService=game:GetService("ContextActionService")
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Names=require(Shared:WaitForChild("NameCatalog"))
local UICopy=require(Shared:WaitForChild("UICopy"))

local Sheet={}
Sheet.__index=Sheet
Sheet.Action="EggDropNamePiecesSheet"
Sheet.Priority=Enum.ContextActionPriority.High.Value+900 -- over the reveal's own keys (High + 835)
Sheet.MoreId="more" -- HatchItemStage.trayCells' last cell
-- The picks sheet's own numbers (RackPicksLayout): the phone's Kit.sheet inset 8 and 12 px pad (the grid 20 px in), the
-- compact header 60; desktop's 24 px pad and header 84. Cells are Kit.tile keys, their lip inside the gap.
-- Beta (63) row 8: two lines a tile (the name; the rarity pill and the chance), so the tiles grew 40 -> 54 / 48 -> 62.
Sheet.Phone=table.freeze({inset=8,pad=12,header=60,lineH=20,lineGap=2,listGap=6,gap=8,lip=3,cellH=54,minCell=120,maxCols=4,
	bottom=8,name=14,floor=11,check=16,margin=0,nameY=4,nameH=24,pillY=30,pillH=16,pill=10,value=12})
Sheet.Desktop=table.freeze({inset=0,pad=24,header=84,lineH=22,lineGap=0,listGap=8,gap=12,lip=4,cellH=62,minCell=150,maxCols=4,
	bottom=24,name=16,floor=12,check=18,maxW=760,margin=24,nameY=5,nameH=28,pillY=36,pillH=18,pill=11,value=13})
Sheet.ValueW=48 -- the chance's column ("0.4%", "3.6%")
Sheet.Origin=3  -- the tiles' inset in the scroll (their 2 px outline is never clipped)
Sheet.Gutter=6  -- the scroll bar's lane on the right
Sheet.TopGap=2  -- under the Roblox controls (Kit.sheetTop)

-- ── Pure ─────────────────────────────────────────────────────────────────────────────────────────────────────────
-- Every piece in the Names Egg: {id, text, owned, rarity, pill (the rarity's word), value (its chance, "" when it does
-- not roll: a restricted player's fixed order or a retired piece)}; a retired piece only when owned. Common first,
-- then uncommon, rare and epic, each in the egg's own order. names: the snapshot's `names` (NameState.public: owned,
-- remaining, mode). Returns rows, found, total.
function Sheet.rows(names)
	local owned=Names.ownedSet(type(names)=="table"and names.owned or nil)
	local remaining=type(names)=="table"and type(names.remaining)=="table"and names.remaining or nil
	local rolls=not(type(names)=="table"and names.mode~=nil and names.mode~="random")
	local left={}
	if remaining then for _,id in ipairs(remaining)do left[id]=true end end
	local rows,found={},0
	for _,rarity in ipairs(Names.Rarities)do
		for _,id in ipairs(Names.EggOrder)do
			local piece=Names.ById[id]
			if piece.rarity==rarity then
				-- owned: the owned list, else (an older snapshot without it) not in the pool that is left
				local mine=owned[id]==true or(next(owned)==nil and remaining~=nil and not left[id]and not piece.retired)
				if not piece.retired or mine then
					table.insert(rows,{id=id,text=piece.text,owned=mine,rarity=rarity,pill=UICopy.get("rack.rarity."..rarity),
						value=if rolls then Names.chanceText(id)or ""else ""})
					if mine then found+=1 end
				end
			end
		end
	end
	return rows,found,#rows
end
-- A tile's parts, in the tile (pure): name {x,y,w,h} (its width leaves the check's room on an owned tile), check {x,y}
-- (an owned tile's mark, on the name's line), pill {x,y,h} (its width is the word's), value {x,y,w,h} (the chance,
-- right-aligned on the pill's line).
function Sheet.cellParts(L,owned)
	local S=L.S
	local mark=if owned then S.check+6 else 0
	return {name={x=12,y=S.nameY,w=math.max(0,L.cellW-24-mark),h=S.nameH},
		check={x=L.cellW-10-S.check,y=S.nameY+math.floor((S.nameH-S.check)/2)},
		pill={x=12,y=S.pillY,h=S.pillH},
		value={x=L.cellW-12-Sheet.ValueW,y=S.pillY,w=Sheet.ValueW,h=S.pillH}}
end
-- The sheet for a safe area W x H whose first `top` px sit under the Roblox controls (offsets inside the safe area):
-- {phone, S, panel {x,y,w,h}, header, back {x,y,w,h} (the header back key's 44 px hit, in the panel), line {x,y,w,h},
--  list {x,y,w,h}, cols, cellW, cellH, gap, lip, contentH, canvas, scrolls} (line and list in the panel).
function Sheet.layout(W,H,count,phone,top)
	local S=if phone then Sheet.Phone else Sheet.Desktop
	top=math.max(0,top or 0)
	W,H=math.max(1,W),math.max(1,H)
	local L={phone=phone==true,S=S,count=math.max(0,count or 0),gap=S.gap,lip=S.lip,cellH=S.cellH}
	local availH=math.max(0,H-top)
	local w=if phone then W else math.max(240,math.min(W-S.margin*2,S.maxW))
	w=math.min(w,W)
	local colX=S.inset+S.pad
	local listW=math.max(0,w-colX*2)
	local inner=math.max(0,listW-Sheet.Origin*2-Sheet.Gutter)
	local cols=S.maxCols
	local function width(n)return math.floor((inner-S.gap*(n-1))/n)end
	while cols>2 and width(cols)<S.minCell do cols-=1 end
	if cols>1 and width(cols)<S.minCell*.75 then cols=1 end
	L.cols=cols;L.cellW=math.max(0,width(cols))
	local rows=math.ceil(L.count/cols)
	L.contentH=math.max(0,rows*(S.cellH+S.gap)-S.gap+S.lip)
	L.canvas=L.contentH+Sheet.Origin*2
	local lineY=S.header+S.lineGap
	local listY=lineY+S.lineH+S.listGap
	local chrome=listY+S.bottom+S.inset
	local h=if phone then availH else math.min(math.max(0,availH-S.margin),chrome+L.canvas)
	h=math.max(math.min(availH,chrome+S.cellH+Sheet.Origin*2),h)
	L.panel={x=math.floor((W-w)/2),y=top+(if phone then 0 else math.max(0,math.floor((availH-h)/2))),w=w,h=h}
	L.header=S.header
	-- the back key's 44 px hit (Kit.headerGeometry: right edge 20 / 24 in, centred on y 34 / 44)
	local controlH=if phone then 36 else 44
	local cy=if phone then 34 else 44
	local right=w-(if phone then 20 else 24)
	L.back={x=right-controlH/2-22,y=cy-22,w=44,h=44}
	L.line={x=colX,y=lineY,w=listW,h=S.lineH}
	L.list={x=colX,y=listY,w=listW,h=math.max(0,h-listY-S.bottom-S.inset)}
	L.scrolls=L.canvas>L.list.h
	return L
end
-- Pure: cell i's top left in the scroll (1-based).
function Sheet.cellAt(L,i)
	local c,r=(i-1)%L.cols,math.floor((i-1)/L.cols)
	return Sheet.Origin+c*(L.cellW+L.gap),Sheet.Origin+r*(L.cellH+L.gap)
end
-- The words: {title, count, yours, close}.
function Sheet.copy(found,total)
	return {title=UICopy.get("names.sheet.title"),count=UICopy.get("names.sheet.count",{found=found,total=total}),
		yours=UICopy.get("names.sheet.yours"),close=UICopy.get("names.sheet.close")}
end

-- ── The view ─────────────────────────────────────────────────────────────────────────────────────────────────────
local Kit -- DeckKit, on first open (the pure half needs no engine)
local open=nil -- the one sheet showing
function Sheet.isOpen()return open~=nil end
function Sheet.close()
	local s=open
	if not s then return false end
	open=nil
	pcall(function()ContextActionService:UnbindAction(Sheet.Action)end)
	local GuiService=game:GetService("GuiService")
	if GuiService.SelectedObject and s.gui and GuiService.SelectedObject:IsDescendantOf(s.gui)then GuiService.SelectedObject=nil end
	if s.gui then s.gui:Destroy()end
	if s.onClose then pcall(s.onClose)end
	return true
end
-- parent: the ScreenGui (or anything in it) of the screen that opens it. options: names() -> the snapshot's `names`,
-- onClose(). (zIndex is no longer used: the sheet has its own ScreenGui one DisplayOrder over the parent's.)
function Sheet.open(parent,options)
	options=options or {}
	Kit=Kit or require(script.Parent.DeckKit)
	local RackPill=require(script.Parent.RackShop).Pill -- the rarity pills' colours (beta (63) row 8)
	Sheet.close()
	local owner=if parent:IsA("LayerCollector")then parent else parent:FindFirstAncestorWhichIsA("LayerCollector")
	local holder=owner and owner.Parent or parent
	local rows,found,total=Sheet.rows(options.names and options.names()or nil)
	local words=Sheet.copy(found,total)
	-- its own gui: the device's safe area (never under the notch or the home bar), above the screen that opened it
	local gui=Instance.new("ScreenGui")
	gui.Name="EggDropNamePieces";gui.ResetOnSpawn=false;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.IgnoreGuiInset=true
	gui.ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets;gui.ClipToDeviceSafeArea=false
	gui.DisplayOrder=(if owner and owner:IsA("ScreenGui")then owner.DisplayOrder else 0)+1
	gui.Parent=holder
	-- the shade: the whole screen, past the safe area's edges (a tap on it closes)
	local shade=Instance.new("TextButton")
	shade.Name="Shade";shade.Text="";shade.AutoButtonColor=false;shade.BorderSizePixel=0;shade.Selectable=false;shade.Active=true
	shade.BackgroundColor3=Color3.new(0,0,0);shade.BackgroundTransparency=.45
	shade.Position=UDim2.fromOffset(-400,-400);shade.Size=UDim2.new(1,800,1,800);shade.ZIndex=1;shade.Parent=gui
	local root=Instance.new("Frame")
	root.Name="NamePiecesSheet";root.BackgroundTransparency=1;root.Size=UDim2.fromScale(1,1);root.ZIndex=2;root.Parent=gui
	root:SetAttribute("Found",found);root:SetAttribute("Total",total)
	local size=gui.AbsoluteSize
	if size.X<2 or size.Y<2 then size=if owner and owner:IsA("GuiBase2d")then owner.AbsoluteSize else Vector2.new(800,600)end
	local W,H=math.max(1,math.floor(size.X)),math.max(1,math.floor(size.Y))
	local phone=Kit.compactRule(W,H)or math.min(W,H)<500
	local top=Kit.sheetTop(root)
	local L=Sheet.layout(W,H,#rows,phone,top)
	local S=L.S
	local P=L.panel
	-- the panel: a button, so a tap on it never reaches the shade
	local panel=Instance.new("TextButton")
	panel.Name="Panel";panel.Text="";panel.AutoButtonColor=false;panel.BorderSizePixel=0;panel.Selectable=false;panel.Active=true
	panel.BackgroundTransparency=1;panel.ZIndex=3
	panel.Position,panel.Size=UDim2.fromOffset(P.x,P.y),UDim2.fromOffset(P.w,P.h)
	panel.Parent=root
	local body
	if phone then
		local sheet=Kit.sheet(panel,P.w,P.h)
		Kit.halftone(panel,"hatch",true)
		body=Kit.frame(panel,"Body",nil,UDim2.new(),UDim2.fromScale(1,1));body.ZIndex=sheet.ZIndex+3
	else
		local face=Kit.frame(panel,"Face","panel",UDim2.new(),UDim2.fromScale(1,1),30)
		face.ZIndex=panel.ZIndex+1;face.ClipsDescendants=true
		Kit.stroke(face)
		Kit.halftone(face,"hatch")
		local gradient=Kit.frame(face,"Gradient",nil,UDim2.new(),UDim2.fromScale(1,1),30);gradient.BackgroundTransparency=0;gradient.BackgroundColor3=Color3.new(1,1,1)
		Kit.node("UIGradient",gradient,{Rotation=90,Color=ColorSequence.new(Color3.new(1,1,1),Color3.new(0,0,0)),Transparency=NumberSequence.new(.97,.88)})
		body=face
	end
	-- Hatch eggs' header: the orange title plate with its sparkle and the round cream back key (the standard close)
	local header=Kit.header(body,{title=words.title,tint="hatch",compact=phone,width=P.w,left=24,wallet=false,help=false,
		onBack=function()Sheet.close()end})
	header.root.ZIndex=body.ZIndex+1
	local back=header.back.root;back.Selectable=true
	back:SetAttribute("AccessibleLabel",words.close)
	local count=Kit.text(body,"Body",words.count,"soft",{Name="Count",Position=UDim2.fromOffset(L.line.x+2,L.line.y),
		Size=UDim2.fromOffset(L.line.w-4,L.line.h),TextSize=if phone then 13 else 15,TextTruncate=Enum.TextTruncate.AtEnd})
	count.ZIndex=body.ZIndex+2
	local list=Instance.new("ScrollingFrame")
	list.Name="Pieces";list.BackgroundTransparency=1;list.BorderSizePixel=0;list.ZIndex=body.ZIndex+1;list.Selectable=false
	list.Position=UDim2.fromOffset(L.list.x,L.list.y);list.Size=UDim2.fromOffset(L.list.w,L.list.h)
	list.CanvasSize=UDim2.fromOffset(0,L.canvas);list.ScrollBarThickness=if L.scrolls then 4 else 0
	list.ScrollingDirection=Enum.ScrollingDirection.Y;list.ElasticBehavior=Enum.ElasticBehavior.Never
	Kit.paint(list,"ScrollBarImageColor3","accent")
	list.Parent=body
	for i,row in ipairs(rows)do
		local x,y=Sheet.cellAt(L,i)
		-- a cream key with its ink outline and lip (Hatch eggs' rows), shown only: never pressed or focused
		local cell,state=Kit.tile(list,"Piece_"..row.id,{radius=12,compact=phone,selectable=false,
			position=UDim2.fromOffset(x,y),size=UDim2.fromOffset(L.cellW,L.cellH)})
		Kit.setTileLip(cell,L.lip)
		cell.Interactable=false;cell.Active=false
		cell:SetAttribute("Owned",row.owned)
		cell:SetAttribute("Rarity",row.rarity)
		cell:SetAttribute("OddsText",row.value)
		if row.owned and state then state.setSelected(true,false)end -- lemon and the thicker outline: yours
		local parts=Sheet.cellParts(L,row.owned)
		local name=Kit.text(cell,"Name",row.text,if row.owned then "text"else "soft",{Name="Name",AutoLocalize=false,
			Position=UDim2.fromOffset(parts.name.x,parts.name.y),Size=UDim2.fromOffset(parts.name.w,parts.name.h),TextSize=S.name,
			TextTruncate=Enum.TextTruncate.AtEnd})
		-- a long piece (Snickerdoodle) shrinks to its cell before it would clip, never under the floor
		local width=parts.name.w
		while name.TextSize>S.floor and Kit.measure(row.text,"Name",name.TextSize).X>width do name.TextSize-=1 end
		-- beta (63) row 8: the rarity pill (white word on the Customization picks' colour) and the chance under the name
		if row.pill then
			local pillW=math.ceil(Kit.measure(row.pill,"Small",S.pill).X)+12
			local ok,tint=pcall(Color3.fromHex,RackPill[row.rarity or ""]or RackPill.common)
			local pill=Kit.frame(cell,"Rarity",nil,UDim2.fromOffset(parts.pill.x,parts.pill.y),UDim2.fromOffset(pillW,parts.pill.h),999)
			pill.BackgroundTransparency=0;pill.BackgroundColor3=if ok then tint else Color3.new(.6,.6,.6);pill.ZIndex=cell.ZIndex+2
			local word=Kit.text(pill,"Small",row.pill,"text",{Name="Word",Size=UDim2.fromScale(1,1),TextSize=S.pill,TextXAlignment=Enum.TextXAlignment.Center})
			word.ZIndex=pill.ZIndex+1
			Kit.paint(word,"TextColor3",function()return Color3.new(1,1,1)end)
		end
		if row.value~=""then
			local value=Kit.text(cell,"Counter",row.value,if row.owned then "soft"else "text",{Name="Value",
				Position=UDim2.fromOffset(parts.value.x,parts.value.y),Size=UDim2.fromOffset(parts.value.w,parts.value.h),TextSize=S.value,
				TextXAlignment=Enum.TextXAlignment.Right})
			value.ZIndex=cell.ZIndex+2
		end
		local label=row.text..", "..(row.pill or "")..(if row.value~=""then " "..row.value else "")
		name:SetAttribute("AccessibleLabel",if row.owned then label..", "..words.yours else label)
		if row.owned then
			local check=Kit.check(cell,S.check);check.set(true)
			check.root.Name="Yours"
			check.root.Position=UDim2.fromOffset(parts.check.x,parts.check.y)
			check.root.ZIndex=cell.ZIndex+2
			check.root:SetAttribute("AccessibleLabel",words.yours)
		end
	end
	local s={gui=gui,root=root,onClose=options.onClose,back=back}
	open=s
	shade.Activated:Connect(function()if open==s then Sheet.close()end end)
	ContextActionService:BindActionAtPriority(Sheet.Action,function(_,state)
		if open~=s then return Enum.ContextActionResult.Pass end
		if state==Enum.UserInputState.Begin then Sheet.close()end
		return Enum.ContextActionResult.Sink
	end,false,Sheet.Priority,Enum.KeyCode.ButtonB,Enum.KeyCode.Escape,Enum.KeyCode.Backspace)
	-- the gamepad lands on the back key (the sheet's one key)
	pcall(function()
		if string.match(game:GetService("UserInputService"):GetLastInputType().Name,"^Gamepad")then
			game:GetService("GuiService").SelectedObject=back
		end
	end)
	-- the screen under it going away takes the sheet with it
	if owner then
		owner.Destroying:Connect(function()if open==s then Sheet.close()end end)
		owner:GetPropertyChangedSignal("Enabled"):Connect(function()if open==s and not owner.Enabled then Sheet.close()end end)
	end
	gui.Destroying:Connect(function()if open==s then open=nil;pcall(function()ContextActionService:UnbindAction(Sheet.Action)end)end end)
	return s
end

-- The odds tray's "+N more" cell opens the sheet (the reveal stage's tray: HatchItemStage's OddsTray, its cells
-- Cell1..12 carry RowId). A clear button over each cell shows only while its RowId is "more". open() opens the sheet.
function Sheet.attachMore(tray,openSheet)
	if typeof(tray)~="Instance"then return nil end
	local connections={}
	local function watch(cell)
		if not cell:IsA("GuiObject")or string.sub(cell.Name,1,4)~="Cell"or cell:FindFirstChild("MoreTap")then return end
		local tap=Instance.new("TextButton")
		tap.Name="MoreTap";tap.Text="";tap.BackgroundTransparency=1;tap.BorderSizePixel=0;tap.AutoButtonColor=false
		tap.Size=UDim2.fromScale(1,1);tap.ZIndex=cell.ZIndex+5;tap.Selectable=false
		tap:SetAttribute("AccessibleLabel",UICopy.get("names.sheet.see"))
		local function sync()tap.Visible=cell:GetAttribute("RowId")==Sheet.MoreId end
		sync()
		table.insert(connections,cell:GetAttributeChangedSignal("RowId"):Connect(sync))
		table.insert(connections,tap.Activated:Connect(function()if tap.Visible then pcall(openSheet)end end))
		tap.Parent=cell
	end
	for _,cell in ipairs(tray:GetChildren())do watch(cell)end
	table.insert(connections,tray.ChildAdded:Connect(watch))
	return function()for _,c in ipairs(connections)do c:Disconnect()end end
end

return Sheet
