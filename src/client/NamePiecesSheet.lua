-- Beta 61 row 15 (Spencer: "we need more names pieces, and to be able to see all the names somehow"): a sheet listing
-- every piece in the Names Egg, the ones already found marked "Yours". It opens from the reveal's "+N more" cell (the
-- odds tray's last cell, RowId "more": attachMore) and from the Names Egg's "See every piece" row on Hatch eggs.
-- A dim shade over the screen (a tap outside closes it), a card with the title, "{found} of {total} found", a close key
-- (44 px) and a scrolling grid of the pieces in the egg's own order. B / Escape / Backspace close it before anything
-- under it hears them. Names are proper names: never auto-translated.
-- Pure (spec'd offline): rows(names) and layout(W, H, count, phone). The view needs the engine.
local ContextActionService=game:GetService("ContextActionService")
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Names=require(Shared:WaitForChild("NameCatalog"))
local UICopy=require(Shared:WaitForChild("UICopy"))

local Sheet={}
Sheet.__index=Sheet
Sheet.Action="EggDropNamePiecesSheet"
Sheet.Priority=Enum.ContextActionPriority.High.Value+900 -- over the reveal's own keys (High + 835)
Sheet.MoreId="more" -- HatchItemStage.trayCells' last cell
Sheet.Sizes=table.freeze({cell=150,phoneCell=118,cellH=40,phoneCellH=34,gap=8,phoneGap=6,pad=16,phonePad=10,
	header=64,phoneHeader=52,maxW=640,phoneMaxW=520,margin=16,phoneMargin=10})

-- ── Pure ─────────────────────────────────────────────────────────────────────────────────────────────────────────
-- Every piece in the Names Egg, in its own order: {id, text, owned}; a retired piece only when owned. names: the
-- snapshot's `names` (NameState.public: owned, remaining). Returns rows, found, total.
function Sheet.rows(names)
	local owned=Names.ownedSet(type(names)=="table"and names.owned or nil)
	local remaining=type(names)=="table"and type(names.remaining)=="table"and names.remaining or nil
	local left={}
	if remaining then for _,id in ipairs(remaining)do left[id]=true end end
	local rows,found={},0
	for _,id in ipairs(Names.EggOrder)do
		local piece=Names.ById[id]
		-- owned: the owned list, else (an older snapshot without it) not in the pool that is left
		local mine=owned[id]==true or(next(owned)==nil and remaining~=nil and not left[id]and not piece.retired)
		if not piece.retired or mine then
			table.insert(rows,{id=id,text=piece.text,owned=mine})
			if mine then found+=1 end
		end
	end
	return rows,found,#rows
end
-- The card and grid for a W x H screen (offsets): {card = {x, y, w, h}, pad, header, cols, cellW, cellH, gap,
-- contentH, scrolls}.
function Sheet.layout(W,H,count,phone)
	local S=Sheet.Sizes
	local margin=if phone then S.phoneMargin else S.margin
	local pad=if phone then S.phonePad else S.pad
	local gap=if phone then S.phoneGap else S.gap
	local header=if phone then S.phoneHeader else S.header
	local cellH=if phone then S.phoneCellH else S.cellH
	local w=math.max(200,math.min(W-margin*2,if phone then S.phoneMaxW else S.maxW))
	local inner=w-pad*2
	local cols=math.max(2,math.floor((inner+gap)/((if phone then S.phoneCell else S.cell)+gap)))
	local cellW=math.floor((inner-gap*(cols-1))/cols)
	local rows=math.ceil(math.max(0,count)/cols)
	local contentH=math.max(0,rows*(cellH+gap)-gap)
	local h=math.max(header+cellH+pad*2,math.min(H-margin*2,header+contentH+pad*2))
	local view=h-header-pad*2
	return {card={x=math.floor((W-w)/2),y=math.floor((H-h)/2),w=w,h=h},pad=pad,header=header,cols=cols,cellW=cellW,
		cellH=cellH,gap=gap,contentH=contentH,viewH=view,scrolls=contentH>view}
end
-- The words: {title, count, yours, close}.
function Sheet.copy(found,total)
	return {title=UICopy.get("names.sheet.title"),count=UICopy.get("names.sheet.count",{found=found,total=total}),
		yours=UICopy.get("names.sheet.yours"),close=UICopy.get("names.sheet.close")}
end

-- ── The view ─────────────────────────────────────────────────────────────────────────────────────────────────────
local Kit -- DeckKit, on first open (the pure half needs no engine)
local open=nil -- the one sheet showing
local function label(parent,text,size,color,props)
	local t=Instance.new("TextLabel")
	t.BackgroundTransparency=1;t.BorderSizePixel=0;t.Text=text;t.TextSize=size;t.TextColor3=color
	t.FontFace=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.Bold)
	t.TextXAlignment=Enum.TextXAlignment.Left;t.TextYAlignment=Enum.TextYAlignment.Center;t.ZIndex=parent.ZIndex+1
	for k,v in pairs(props or {})do t[k]=v end
	t.Parent=parent
	return t
end
local function round(frame,radius)
	local c=Instance.new("UICorner");c.CornerRadius=if radius>=999 then UDim.new(.5,0)else UDim.new(0,radius);c.Parent=frame
end
local function outline(frame,thickness)
	local s=Instance.new("UIStroke");s.Color=Kit.Color.ink;s.Thickness=thickness;s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;s.Parent=frame
end
function Sheet.isOpen()return open~=nil end
function Sheet.close()
	local s=open
	if not s then return false end
	open=nil
	pcall(function()ContextActionService:UnbindAction(Sheet.Action)end)
	if s.root then s.root:Destroy()end
	if s.onClose then pcall(s.onClose)end
	return true
end
-- options: names() -> the snapshot's `names`, zIndex (default 200), onClose().
function Sheet.open(parent,options)
	options=options or {}
	Kit=Kit or require(script.Parent.DeckKit)
	Sheet.close()
	local rows,found,total=Sheet.rows(options.names and options.names()or nil)
	local words=Sheet.copy(found,total)
	local size=parent.AbsoluteSize
	local W,H=math.max(1,size.X),math.max(1,size.Y)
	local phone=math.min(W,H)<500
	local L=Sheet.layout(W,H,#rows,phone)
	local z=options.zIndex or 200
	local root=Instance.new("TextButton")
	root.Name="NamePiecesSheet";root.Text="";root.AutoButtonColor=false;root.BorderSizePixel=0
	root.BackgroundColor3=Color3.new(0,0,0);root.BackgroundTransparency=.45;root.Size=UDim2.fromScale(1,1);root.ZIndex=z
	root.Selectable=false;root.Active=true
	root:SetAttribute("Found",found);root:SetAttribute("Total",total)
	local card=Instance.new("TextButton") -- a button, so a tap on the card never reaches the shade
	card.Name="Card";card.Text="";card.AutoButtonColor=false;card.BorderSizePixel=0;card.Selectable=false
	card.BackgroundColor3=Color3.fromHex("#2F4FB8");card.ZIndex=z+1
	card.Position,card.Size=UDim2.fromOffset(L.card.x,L.card.y),UDim2.fromOffset(L.card.w,L.card.h)
	round(card,16);outline(card,3);card.Parent=root
	local titleSize=if phone then 18 else 22
	label(card,words.title,titleSize,Kit.Color.white,{Name="Title",Position=UDim2.fromOffset(L.pad,L.pad-2),
		Size=UDim2.fromOffset(L.card.w-L.pad*2-52,titleSize+4),TextTruncate=Enum.TextTruncate.AtEnd})
	label(card,words.count,if phone then 13 else 15,Kit.Color.soft,{Name="Count",Position=UDim2.fromOffset(L.pad,L.pad+titleSize+2),
		Size=UDim2.fromOffset(L.card.w-L.pad*2-52,18)})
	local closeKey=Instance.new("TextButton")
	closeKey.Name="Close";closeKey.Text="✕";closeKey.TextSize=20;closeKey.TextColor3=Kit.Color.ink;closeKey.AutoButtonColor=true
	closeKey.FontFace=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.Heavy)
	closeKey.BackgroundColor3=Kit.Color.cream;closeKey.BorderSizePixel=0;closeKey.ZIndex=z+3;closeKey.Selectable=true
	closeKey.AnchorPoint=Vector2.new(1,0);closeKey.Position=UDim2.new(1,-(L.pad-4),0,L.pad-6);closeKey.Size=UDim2.fromOffset(44,44)
	closeKey:SetAttribute("AccessibleLabel",words.close)
	round(closeKey,999);outline(closeKey,2);closeKey.Parent=card
	local list=Instance.new("ScrollingFrame")
	list.Name="Pieces";list.BackgroundTransparency=1;list.BorderSizePixel=0;list.ZIndex=z+2;list.Selectable=false
	list.Position=UDim2.fromOffset(L.pad,L.header+L.pad);list.Size=UDim2.fromOffset(L.card.w-L.pad*2,L.viewH)
	list.CanvasSize=UDim2.fromOffset(0,L.contentH+2);list.ScrollBarThickness=if L.scrolls then 4 else 0
	list.ScrollingDirection=Enum.ScrollingDirection.Y;list.ElasticBehavior=Enum.ElasticBehavior.WhenScrollable;list.Parent=card
	for i,row in ipairs(rows)do
		local col,r=(i-1)%L.cols,math.floor((i-1)/L.cols)
		local cell=Instance.new("Frame")
		cell.Name="Piece_"..row.id;cell.BorderSizePixel=0;cell.ZIndex=z+3
		cell.BackgroundColor3=if row.owned then Kit.Color.lemon else Kit.Color.cream
		cell.BackgroundTransparency=if row.owned then 0 else .25
		cell.Position=UDim2.fromOffset(col*(L.cellW+L.gap),r*(L.cellH+L.gap));cell.Size=UDim2.fromOffset(L.cellW-1,L.cellH)
		cell:SetAttribute("Owned",row.owned)
		round(cell,8);outline(cell,2);cell.Parent=list
		local textSize=if phone then 14 else 16
		local mark=if row.owned then 22 else 0
		local name=label(cell,row.text,textSize,Kit.Color.ink,{Name="Name",AutoLocalize=false,Position=UDim2.fromOffset(8,0),
			Size=UDim2.fromOffset(L.cellW-16-mark,L.cellH),TextTransparency=if row.owned then 0 else .35,TextTruncate=Enum.TextTruncate.AtEnd})
		-- a long piece (Snickerdoodle) shrinks to its cell before it would clip
		local width=L.cellW-18-mark
		while name.TextSize>11 and Kit.measure(row.text,"Strong",name.TextSize).X>width do name.TextSize-=1 end
		if row.owned then
			local tick=label(cell,"✓",textSize,Kit.Color.ink,{Name="Yours",AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-6,.5,0),
				Size=UDim2.fromOffset(18,L.cellH),TextXAlignment=Enum.TextXAlignment.Center})
			tick:SetAttribute("AccessibleLabel",words.yours)
			name:SetAttribute("AccessibleLabel",row.text..", "..words.yours)
		end
	end
	root.Parent=parent
	local s={root=root,onClose=options.onClose}
	open=s
	root.Activated:Connect(function()if open==s then Sheet.close()end end)
	closeKey.Activated:Connect(function()if open==s then Sheet.close()end end)
	ContextActionService:BindActionAtPriority(Sheet.Action,function(_,state)
		if open~=s then return Enum.ContextActionResult.Pass end
		if state==Enum.UserInputState.Begin then Sheet.close()end
		return Enum.ContextActionResult.Sink
	end,false,Sheet.Priority,Enum.KeyCode.ButtonB,Enum.KeyCode.Escape,Enum.KeyCode.Backspace)
	root.Destroying:Connect(function()if open==s then open=nil;pcall(function()ContextActionService:UnbindAction(Sheet.Action)end)end end)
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
