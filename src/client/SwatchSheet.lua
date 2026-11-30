-- The colour sheet (beta 61 row 11; Fable, qa-2026-11-30-beta61/LOOK-SWATCHES.md): every colour of one item, opened
-- from the colour row's "+N" chip (SwatchRow). Phone: a bottom sheet, 60% of the screen's height at most. Desktop: a
-- popover above the row. Title: the item's name and "30 colours"; under it the chosen colour's name (a locked one: its
-- gate line). Grid: 44 px swatches, 12 px apart, 5 columns on a phone and 7 on a desktop (so the popover is 420 px wide:
-- seven 44s with six 12s do not fit 360), a vertical scroll with a visible 4 px bar; past 20 colours grouped by family
-- (ColourCatalog.Families) under 12 px labels. A tap previews on the pet (the row's onTap) and updates the name; the
-- sheet stays open. Done (44 px) or a tap outside closes it (gamepad B / Escape too). Opens scrolled to the chosen one.
-- Gamepad: the sheet holds the focus (a SelectionGroup that stops at its edges) and gives it back to the chip.
-- Reduced Motion: a 150 ms fade, no slide.
local Shared=game:GetService("ReplicatedStorage").Shared
local UICopy=require(Shared.UICopy)
local Sheet={}
Sheet.__index=Sheet
Sheet.Swatch=44
Sheet.Gap=12
Sheet.Columns=table.freeze({phone=5,desktop=7})
Sheet.Pad=16
Sheet.Bar=4
Sheet.BarRoom=8 -- the scroll bar and its gap, right of the grid
Sheet.Edge=5 -- the chosen ring's reach past a swatch (kept inside the scroll window)
Sheet.GroupPast=20 -- more colours than this: grouped by family
Sheet.LabelH=16
Sheet.LabelSize=12
Sheet.LabelGap=4
Sheet.GroupGap=10
Sheet.Header=64 -- the title, the count and name line, and Done beside them
Sheet.Done=44
Sheet.MaxShare=.6 -- a phone sheet's height, at most, of the screen's
Sheet.DesktopMax=440
Sheet.PhoneWidth=420 -- a landscape phone's sheet stays this wide at most, centred at the foot
Sheet.Fade=.15
Sheet.Slide=.2

-- Pure ---------------------------------------------------------------------------------------------------------------
function Sheet.columns(compact)return if compact then Sheet.Columns.phone else Sheet.Columns.desktop end
function Sheet.gridWidth(compact)
	local c=Sheet.columns(compact)
	return c*Sheet.Swatch+(c-1)*Sheet.Gap+Sheet.Edge*2
end
-- The panel's width: the grid, the pads and the bar's room (phone 318, desktop 430), never past the screen.
function Sheet.width(compact,screenW)
	local w=Sheet.gridWidth(compact)+Sheet.Pad*2+Sheet.BarRoom
	if compact then w=math.max(w,math.min(Sheet.PhoneWidth,screenW or Sheet.PhoneWidth))end
	return math.min(w,screenW or w)
end
-- Own HSV (pure: the offline Color3 has none).
local function hsv(c)
	local r,g,b=c.R,c.G,c.B
	local max,min=math.max(r,g,b),math.min(r,g,b)
	local d=max-min
	local h=0
	if d>0 then
		if max==r then h=((g-b)/d)%6 elseif max==g then h=(b-r)/d+2 else h=(r-g)/d+4 end
		h/=6
	end
	return h,(if max>0 then d/max else 0),max
end
-- Pure: a colour's family when its entry names none (ColourCatalog.Families' words).
function Sheet.familyOf(c)
	if typeof(c)~="Color3"then return "Neutrals"end
	local h,s,v=hsv(c)
	if s<.12 or v<.12 then return "Neutrals"end
	if s<.32 and v>.84 then return "Pastels"end
	local deg=h*360
	if v<.62 and s>.3 and deg>=10 and deg<48 then return "Browns"end
	if deg<12 or deg>=345 then return "Reds"end
	if deg<40 then return "Oranges"end
	if deg<68 then return "Yellows"end
	if deg<160 then return "Greens"end
	if deg<195 then return "Teals"end
	if deg<255 then return "Blues"end
	if deg<300 then return "Purples"end
	return "Pinks"
end
local function families()
	local ok,Catalog=pcall(require,Shared.ColourCatalog)
	return if ok and Catalog and Catalog.Families then Catalog.Families else {}
end
-- Pure: the sheet's groups: one unlabelled group up to GroupPast colours; past it, by family in ColourCatalog.Families
-- order (an entry's own `family`, else Sheet.familyOf its colour), the entries' order kept inside each.
function Sheet.groups(entries)
	entries=entries or {}
	if #entries<=Sheet.GroupPast then return {{family=nil,entries=entries}}end
	local byFamily,order={},{}
	local known={}
	for i,f in ipairs(families())do known[f]=i end
	for _,entry in ipairs(entries)do
		local f=entry.family
		if type(f)~="string"or not known[f]then f=Sheet.familyOf(entry.color)end
		if not byFamily[f]then byFamily[f]={};table.insert(order,f)end
		table.insert(byFamily[f],entry)
	end
	table.sort(order,function(a,b)return(known[a]or 99)<(known[b]or 99)end)
	local out={}
	for _,f in ipairs(order)do table.insert(out,{family=f,entries=byFamily[f]})end
	return out
end
function Sheet.familyName(f)
	return if type(f)=="string"and UICopy.has("colours.family."..f)then UICopy.get("colours.family."..f)else tostring(f or "")
end
-- Pure: the grid's items for `entries`: {items = {{kind = "label", text, y} | {kind = "swatch", entry, x, y}}, height,
-- at = {id = y of its swatch}}. x, y are the top left inside the scroll window.
function Sheet.grid(entries,compact)
	local cols=Sheet.columns(compact)
	local items,at={},{}
	local y=Sheet.Edge
	for gi,group in ipairs(Sheet.groups(entries))do
		if gi>1 then y+=Sheet.GroupGap end
		if group.family then
			table.insert(items,{kind="label",text=Sheet.familyName(group.family),y=y})
			y+=Sheet.LabelH+Sheet.LabelGap
		end
		for i,entry in ipairs(group.entries)do
			local c=(i-1)%cols
			local r=(i-1)//cols
			local sy=y+r*(Sheet.Swatch+Sheet.Gap)
			table.insert(items,{kind="swatch",entry=entry,x=Sheet.Edge+c*(Sheet.Swatch+Sheet.Gap),y=sy})
			at[entry.id]=sy
		end
		local rows=math.ceil(#group.entries/cols)
		y+=rows*Sheet.Swatch+math.max(0,rows-1)*Sheet.Gap
	end
	return {items=items,height=y+Sheet.Edge,at=at}
end
-- Pure: the panel for a grid `contentH` tall on a screen sw x sh. Phone: at the foot, centred, no taller than MaxShare
-- of the screen. Desktop: above the anchor (ax, ay, aw, ah: the row's box), else below it, kept on screen.
-- -> {x, y, w, h, view (the scroll window's height), below (desktop: under the row)}
function Sheet.frame(compact,sw,sh,contentH,ax,ay,aw,ah)
	local w=Sheet.width(compact,sw)
	local chrome=Sheet.Header+Sheet.Pad
	if compact then
		local h=math.min(chrome+contentH,math.floor(sh*Sheet.MaxShare))
		return {x=math.floor((sw-w)/2),y=sh-h,w=w,h=h,view=h-chrome,below=false}
	end
	ax,ay,aw,ah=ax or 0,ay or sh,aw or 0,ah or 0
	local above=ay-8-8
	local under=sh-(ay+ah)-8-8
	local want=math.min(chrome+contentH,Sheet.DesktopMax)
	local below=above<math.min(want,chrome+Sheet.Swatch*2+Sheet.Gap)and under>above
	local h=math.max(chrome+Sheet.Swatch,math.min(want,if below then under else above))
	local x=math.clamp(math.floor(ax+aw/2-w/2),8,math.max(8,sw-w-8))
	local y=if below then ay+ah+8 else ay-8-h
	return {x=x,y=math.clamp(y,8,math.max(8,sh-h-8)),w=w,h=h,view=h-chrome,below=below}
end
-- Pure: the scroll that shows the chosen swatch (its row in the window's middle where it can be).
function Sheet.scrollTo(grid,chosenId,view)
	local y=grid.at[chosenId]
	if not y then return 0 end
	local top=y+Sheet.Swatch/2-view/2
	return math.clamp(math.floor(top),0,math.max(0,grid.height-view))
end
-- Pure: the line under the title: the chosen name, or a locked one's gate line.
function Sheet.line(entries,chosenId)
	for _,entry in ipairs(entries or {})do
		if entry.id==chosenId then
			if entry.locked==true then return require(script.Parent.SwatchRow).lockedLabel(entry.name,entry.gate or {})end
			return entry.name or ""
		end
	end
	return ""
end
function Sheet.countText(n)
	return if UICopy.has("rack.swatch.sheetCount")then UICopy.get("rack.swatch.sheetCount",{count=n})else tostring(n).." colours"
end

-- Drawn ----------------------------------------------------------------------------------------------------------------
local function gamepadLast()
	local ok,last=pcall(function()return game:GetService("UserInputService"):GetLastInputType()end)
	return ok and last~=nil and string.find(tostring(last),"Gamepad")~=nil
end
-- Back to the chip after the sheet (gamepad only: a mouse or touch keeps no selection).
function Sheet.refocus(chip)
	if not chip or not chip.Parent or not gamepadLast()then return end
	pcall(function()game:GetService("GuiService").SelectedObject=chip end)
end
-- anchor: the row's root (the sheet sits on its LayerCollector). options: {compact, title, onTap(id), onClose(sheet)}.
function Sheet.open(anchor,options)
	local layer=anchor and anchor:FindFirstAncestorWhichIsA("LayerCollector")
	if not layer then return nil end
	local Kit=require(script.Parent.DeckKit)
	local Row=require(script.Parent.SwatchRow)
	local TweenService=game:GetService("TweenService")
	options=options or {}
	local compact=options.compact==true
	local overlay=Instance.new("Frame");overlay.Name="ColourSheet";overlay.BackgroundTransparency=1;overlay.BorderSizePixel=0
	overlay.Size=UDim2.fromScale(1,1);overlay.ZIndex=900;overlay.Active=false
	local back=Instance.new("TextButton");back.Name="Outside";back.Text="";back.AutoButtonColor=false;back.BorderSizePixel=0
	back.BackgroundColor3=Color3.new(0,0,0);back.BackgroundTransparency=if compact then .55 else 1;back.Size=UDim2.fromScale(1,1)
	back.ZIndex=900;back.Selectable=false;back.Parent=overlay
	local panel=Instance.new("CanvasGroup");panel.Name="Sheet";panel.BackgroundTransparency=1;panel.BorderSizePixel=0;panel.ZIndex=901
	panel.GroupTransparency=1;panel.SelectionGroup=true
	panel.SelectionBehaviorUp=Enum.SelectionBehavior.Stop;panel.SelectionBehaviorDown=Enum.SelectionBehavior.Stop
	panel.SelectionBehaviorLeft=Enum.SelectionBehavior.Stop;panel.SelectionBehaviorRight=Enum.SelectionBehavior.Stop
	panel.Parent=overlay
	local card=Kit.card(panel,"Card",nil,{pad=Sheet.Pad});card.Size=UDim2.new(1,0,1,if compact then 24 else 0)
	local pad=Sheet.Pad
	local title=Kit.text(card,"Strong","","text",{Name="Title",Position=UDim2.fromOffset(pad,pad-2),Size=UDim2.new(1,-pad*3-96,0,22),
		TextTruncate=Enum.TextTruncate.AtEnd})
	local line=Kit.text(card,"Small","","soft",{Name="Line",Position=UDim2.fromOffset(pad,pad+22),Size=UDim2.new(1,-pad*3-96,0,18),
		TextTruncate=Enum.TextTruncate.AtEnd})
	local done=Kit.button(card,"Done",{variant="secondary",text=UICopy.get("rack.swatch.done"),size=Vector2.new(96,Sheet.Done),compact=true})
	done.AnchorPoint=Vector2.new(1,0);done.Position=UDim2.new(1,-pad,0,pad-6)
	local grid=Kit.node("ScrollingFrame",card,{Name="Grid",BackgroundTransparency=1,BorderSizePixel=0,
		Position=UDim2.fromOffset(pad,Sheet.Header),Size=UDim2.new(1,-pad*2,0,100),CanvasSize=UDim2.fromOffset(0,0),
		ScrollBarThickness=Sheet.Bar,ScrollBarImageColor3=Color3.new(1,1,1),ScrollBarImageTransparency=.25,ScrollingDirection=Enum.ScrollingDirection.Y,
		ElasticBehavior=Enum.ElasticBehavior.Never,ZIndex=card.ZIndex+1,Selectable=false})
	overlay.Parent=layer
	local self=setmetatable({overlay=overlay,panel=panel,card=card,title=title,line=line,grid=grid,options=options,compact=compact,
		buttons={},key=nil,closed=false,opened=false,entries=nil,chosenId=nil},Sheet)
	back.Activated:Connect(function()self:close()end)
	done.Activated:Connect(function()self:close()end)
	-- gamepad B and Escape close it, over whatever screen is under it
	self.action="ColourSheetBack"..tostring(math.random(1,1e9))
	pcall(function()
		game:GetService("ContextActionService"):BindActionAtPriority(self.action,function(_,state)
			if state==Enum.UserInputState.Begin then self:close();return Enum.ContextActionResult.Sink end
			return Enum.ContextActionResult.Pass
		end,false,3000,Enum.KeyCode.ButtonB,Enum.KeyCode.Escape)
	end)
	self.anchor=anchor;self.Row=Row;self.Kit=Kit;self.Tween=TweenService
	-- Code review: whatever closes the screen under it (a rebuild, the screen's own close, a hidden pane), the sheet
	-- never outlives its row: gone or not shown, it closes (and lets go of B / Escape).
	self.watch=game:GetService("RunService").Heartbeat:Connect(function()
		if not Sheet.anchorShown(anchor)then self:close()end
	end)
	return self
end
-- Is the row still on screen: in the game, every GuiObject up to its LayerCollector visible, that collector enabled.
function Sheet.anchorShown(anchor)
	if not anchor or not anchor.Parent or not anchor:IsDescendantOf(game)then return false end
	local node=anchor
	while node do
		if node:IsA("LayerCollector")then return node.Enabled end
		if node:IsA("GuiObject")and not node.Visible then return false end
		node=node.Parent
	end
	return false
end
function Sheet:place(height)
	local sw,sh=self.overlay.AbsoluteSize.X,self.overlay.AbsoluteSize.Y
	if sw<=0 or sh<=0 then sw,sh=800,600 end
	local origin=self.overlay.AbsolutePosition
	local a,s=self.anchor.AbsolutePosition-origin,self.anchor.AbsoluteSize
	local f=Sheet.frame(self.compact,sw,sh,height,a.X,a.Y,s.X,s.Y)
	self.frame=f
	self.panel.Size=UDim2.fromOffset(f.w,f.h+(if self.compact then 24 else 0))
	self.panel.Position=UDim2.fromOffset(f.x,f.y)
	local gridW=Sheet.gridWidth(self.compact)+Sheet.BarRoom
	self.grid.Size=UDim2.fromOffset(math.min(gridW,f.w-Sheet.Pad*2),f.view)
	self.grid.Position=UDim2.fromOffset(math.floor((f.w-math.min(gridW,f.w-Sheet.Pad*2))/2),Sheet.Header)
	return f
end
function Sheet:show()
	if self.opened then return end
	self.opened=true
	local reduced=self.Kit.reduced()
	local f=self.frame
	if reduced or not f then
		self.Tween:Create(self.panel,TweenInfo.new(Sheet.Fade),{GroupTransparency=0}):Play()
	else
		local from=if self.compact then UDim2.fromOffset(f.x,f.y+24)else UDim2.fromOffset(f.x,f.y+(if f.below then -8 else 8))
		self.panel.Position=from
		self.Tween:Create(self.panel,TweenInfo.new(Sheet.Slide,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
			{GroupTransparency=0,Position=UDim2.fromOffset(f.x,f.y)}):Play()
	end
end
function Sheet:refresh(entries,chosenId,titleText)
	if self.closed or type(entries)~="table"then return end
	local Row=self.Row
	self.entries,self.chosenId=entries,chosenId
	local ids={};for i,entry in ipairs(entries)do ids[i]=entry.id end
	local key=table.concat(ids,",")
	local first=self.key==nil
	if key~=self.key then
		self.key=key;self.buttons={}
		for _,child in ipairs(self.grid:GetChildren())do if child:IsA("GuiObject")then child:Destroy()end end
		local g=Sheet.grid(entries,self.compact)
		self.layout=g
		self.grid.CanvasSize=UDim2.fromOffset(0,g.height)
		for _,item in ipairs(g.items)do
			if item.kind=="label"then
				self.Kit.text(self.grid,"Label",item.text,"dim",{Name="Family",Position=UDim2.fromOffset(Sheet.Edge,item.y),
					Size=UDim2.fromOffset(Sheet.gridWidth(self.compact),Sheet.LabelH),TextSize=Sheet.LabelSize})
			else
				local b=Row.drawSwatch(self.grid,item.entry.id,Sheet.Swatch,Sheet.Swatch,self.grid.ZIndex+1)
				b.hit.Position=UDim2.fromOffset(item.x,item.y);b.hit.Selectable=true
				local id=item.entry.id
				b.hit.Activated:Connect(function()self:tap(id)end)
				self.buttons[id]=b
			end
		end
		self:place(g.height)
	end
	for _,entry in ipairs(entries)do
		local b=self.buttons[entry.id]
		if b then Row.paintSwatch(b,entry,entry.id==chosenId)end
	end
	local name=type(titleText)=="string"and titleText~=""and titleText or nil
	self.title.Text=if name then name else Sheet.countText(#entries)
	local chosenLine=Sheet.line(entries,chosenId)
	local count=if name then Sheet.countText(#entries)else ""
	self.line.Text=if count~=""and chosenLine~=""then count.." · "..chosenLine elseif count~=""then count else chosenLine
	if first then
		self.grid.CanvasPosition=Vector2.new(0,Sheet.scrollTo(self.layout,chosenId,self.frame and self.frame.view or 0))
		self:show()
		if gamepadLast()then
			local b=self.buttons[chosenId]or self.buttons[entries[1].id]
			if b then pcall(function()game:GetService("GuiService").SelectedObject=b.hit end)end
		end
	end
end
function Sheet:tap(id)
	if self.closed then return end
	-- a locked colour still previews; the line shows its gate (refresh, once the caller sets it chosen)
	if self.options.onTap then self.options.onTap(id)end
	for _,entry in ipairs(self.entries or {})do
		if entry.id==id and entry.locked==true then self.line.Text=Sheet.line(self.entries,id)end
	end
end
function Sheet:step(now,colour)
	if self.closed then return end
	for _,b in pairs(self.buttons)do
		local c=b.entry and colour(b.entry,now)
		if c then b.swatch.BackgroundColor3=c end
	end
end
function Sheet:close()
	if self.closed then return end
	self.closed=true
	if self.watch then self.watch:Disconnect();self.watch=nil end
	pcall(function()game:GetService("ContextActionService"):UnbindAction(self.action)end)
	local overlay=self.overlay
	local tween=self.Tween:Create(self.panel,TweenInfo.new(Sheet.Fade),{GroupTransparency=1})
	tween.Completed:Connect(function()overlay:Destroy()end)
	tween:Play()
	task.delay(Sheet.Fade+.1,function()if overlay.Parent then overlay:Destroy()end end)
	if self.options.onClose then self.options.onClose(self)end
end
return Sheet
