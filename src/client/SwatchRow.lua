-- The colour row under a preview well (LOOK-ONE-ENTRY.md 1; PLAN-ONE-ENTRY.md A): the Wardrobe's and the Toys screen's
-- one look. Stack: the well, 8 px, round swatches (36 px, 10 apart, a 44 px invisible hit pad, a 1.5 px cream edge),
-- 4 px, the chosen colour's name (one line, centred, Strong 14 / 12 compact, colour part only: "Mint Pom").
-- Chosen: a 3 px ink ring 2 px out, plus a 16 px check in the centre (ink on a light swatch, white on a dark one).
-- One colour: a row of one, chosen. A fresh colour carries the NEW dot (FreshBadges.dot) at its top right, 2 px over.
-- Beta 57: a locked colour (a level-gated one not owned yet, after the owned ones) keeps its fill and carries the small
-- lock (LockedItem.mark, 14 px, no veil); it never shows the check (it can be chosen to preview: the ring alone).
-- Beta 61 row 11 (Fable, qa-2026-11-30-beta61/LOOK-SWATCHES.md; "how will the swatch selector work when players have
-- many colors"): no sideways scroll any more. The swatches wrap to at most `rows` rows (the caller's room: 2 where its
-- pane takes the 46 px, else 1), 10 px apart; one row is centred, two rows are a grid of perRow columns. Past what the
-- rows hold, the last slot is a "+N" chip (36 px, cream, a 1.5 px ink edge, Strong 12) that opens the colour sheet
-- (SwatchSheet) with every colour. Order: the chosen first, then fresh, owned, locked; the chosen always shows, and the
-- order is kept while the chosen is in the rows (a tap never shuffles them).
-- The pure parts (layout, order, colour name, labels) run offline; the drawing needs the engine.
local Swatches=require(script.Parent.WardrobeSwatches)
local UICopy=require(game:GetService("ReplicatedStorage").Shared.UICopy)
local Row={}
Row.__index=Row
Row.Size=Swatches.Size -- 36
Row.Gap=Swatches.Gap -- 10
Row.Hit=44
Row.Ring=3
Row.RingGap=2
Row.Check=16
Row.Edge=Row.Ring+Row.RingGap -- the chosen ring's reach past a swatch (kept inside the strip)
Row.Above=8 -- under the well
Row.NameGap=4
Row.DotOver=2
Row.Lock=14 -- beta 57: the lock on a locked colour
Row.RowGap=10 -- beta 61 row 11: between the two rows
Row.RowStep=Row.Size+Row.RowGap -- 46: what row 2 costs the well
Row.MaxRows=2
Row.ChipText=12

-- Pure ---------------------------------------------------------------------------------------------------------------
function Row.nameHeight(compact)return if compact then 16 else 18 end
function Row.nameSize(compact)return if compact then 12 else 14 end
-- The rows' height (`rows` 1 or 2), the strip's (the rows with their rings) and the whole block's (the rows, the gap,
-- the name; the chosen ring reaches Edge px past it above).
function Row.rowsHeight(rows)rows=math.clamp(rows or 1,1,Row.MaxRows);return rows*Row.Size+(rows-1)*Row.RowGap end
function Row.stripHeight(rows)return Row.rowsHeight(rows)+Row.Edge*2 end
function Row.height(compact,rows)return Row.rowsHeight(rows)+Row.NameGap+Row.nameHeight(compact)end
-- One sideways line (the pre-beta-61 layout, kept for its callers and specs): swatch left edges for `count` swatches in
-- a window `width` px wide, the canvas width, and whether it would scroll. Centred while they fit; otherwise left-aligned.
function Row.layout(count,width)
	count=math.max(0,count or 0)
	local step=Row.Size+Row.Gap
	local need=if count>0 then count*Row.Size+(count-1)*Row.Gap+Row.Edge*2 else 0
	local scroll=need>width
	local left=if scroll then Row.Edge else math.floor((width-need)/2)+Row.Edge
	local xs={}
	for i=1,count do xs[i]=left+(i-1)*step end
	return xs,math.max(width,need),scroll
end
-- The canvas x that shows swatch `index` (centred where it can be), clamped to the canvas.
function Row.scrollFor(index,count,width)
	local xs,canvas,scroll=Row.layout(count,width)
	if not scroll or not xs[index]then return 0 end
	local x=xs[index]+Row.Size/2-width/2
	return math.clamp(math.floor(x),0,math.max(0,canvas-width))
end
-- Beta 61 row 11: how many swatches fit one row `width` px wide (the chosen ring's reach kept inside), at least 1.
function Row.perRow(width)
	return math.max(1,math.floor(((width or 0)-Row.Edge*2+Row.Gap)/(Row.Size+Row.Gap)))
end
-- Pure: the wrapped rows for `count` colours in `width` px, at most `rows` rows. -> {perRow, rows (used), shown (the
-- swatches drawn), chip (the colours behind the "+N" chip, 0 for none), slots, xs, ys (each slot's top left in the
-- strip; the chip's is the last when there is one)}.
function Row.plan(count,width,rows)
	count=math.max(0,count or 0)
	rows=math.clamp(rows or 1,1,Row.MaxRows)
	local per=Row.perRow(width)
	local room=per*rows
	local shown,chip=count,0
	if count>room then shown=room-1;chip=count-shown end
	local slots=shown+(if chip>0 then 1 else 0)
	local used=if slots==0 then 0 else math.ceil(slots/per)
	local cols=if used<=1 then slots else per
	local need=if cols>0 then cols*Row.Size+(cols-1)*Row.Gap+Row.Edge*2 else 0
	local left=math.max(0,math.floor(((width or 0)-need)/2))+Row.Edge
	local xs,ys={},{}
	for i=1,slots do
		local r=(i-1)//per
		local c=(i-1)%per
		xs[i]=left+c*(Row.Size+Row.Gap)
		ys[i]=Row.Edge+r*Row.RowStep
	end
	return {perRow=per,rows=used,shown=shown,chip=chip,slots=slots,xs=xs,ys=ys}
end
-- Pure: the entries in the row's order: the chosen, then fresh, then owned, then locked (stable within each).
local function rank(entry,chosenId)
	if entry.id==chosenId then return 0 end
	if entry.locked then return 3 end
	if entry.fresh then return 1 end
	return 2
end
function Row.order(entries,chosenId)
	local list={}
	for i,entry in ipairs(entries or {})do list[i]={entry=entry,i=i,r=rank(entry,chosenId)}end
	table.sort(list,function(a,b)if a.r~=b.r then return a.r<b.r end;return a.i<b.i end)
	local out={}
	for i,row in ipairs(list)do out[i]=row.entry end
	return out
end
-- Pure: the order to draw. `previous` (the ids drawn last, in order) is kept while it holds the same ids and the chosen
-- is among its first `shown` (a tap in the rows never moves them); otherwise Row.order (the chosen to the front).
function Row.keepOrder(entries,chosenId,previous,shown)
	entries=entries or {}
	if type(previous)~="table"or #previous~=#entries then return Row.order(entries,chosenId)end
	local byId={}
	for _,entry in ipairs(entries)do byId[entry.id]=entry end
	local out,chosenAt={},nil
	for i,id in ipairs(previous)do
		local entry=byId[id]
		if not entry then return Row.order(entries,chosenId)end
		out[i]=entry
		if id==chosenId then chosenAt=i end
	end
	if byId[chosenId]~=nil and(chosenAt==nil or chosenAt>shown)then return Row.order(entries,chosenId)end
	return out
end
-- The chip's words: "+19" and, read aloud, "19 more colours".
function Row.chipText(count)
	return if UICopy.has("rack.swatch.chip")then UICopy.get("rack.swatch.chip",{count=count})else "+"..tostring(count)
end
function Row.chipLabel(count)
	return if UICopy.has("rack.swatch.more")then UICopy.get("rack.swatch.more",{count=count})else tostring(count).." more colours"
end
-- The colour part of an item's name: "Mint Pom Beanie" less its base "Beanie" is "Mint Pom". Falls back to the whole
-- name (the base itself, or a name that does not carry the base's).
function Row.colourName(name,baseName)
	if type(name)~="string"then return ""end
	if type(baseName)~="string"or baseName==""or name==baseName then return name end
	if #name>#baseName+1 and string.sub(name,-#baseName-1)==" "..baseName then
		local part=string.gsub(string.sub(name,1,#name-#baseName-1),"%s+$","")
		if part~=""then return part end
	end
	if #name>#baseName+1 and string.sub(name,1,#baseName+1)==baseName.." "then
		local part=string.gsub(string.sub(name,#baseName+2),"^%s+","")
		if part~=""then return part end
	end
	return name
end
-- Read aloud: "Mint Pom, wearing" / "Mint Pom, new" / "Mint Pom"; a locked colour (`gate`, its LevelGate gate):
-- "Rose Pom, needs Heart 15" / "Golden, needs total level 300".
function Row.lockedLabel(name,gate)
	name=name or ""
	if type(gate)~="table"then return name end
	if type(gate.stat)=="string"then
		local stat=if UICopy.has("stats.name."..gate.stat)then UICopy.get("stats.name."..gate.stat)else gate.stat
		return if UICopy.has("rack.swatch.locked")then UICopy.get("rack.swatch.locked",{name=name,stat=stat,level=gate.level})
			else name..", needs "..stat.." "..tostring(gate.level)
	end
	if gate.total~=nil then
		return if UICopy.has("rack.swatch.lockedTotal")then UICopy.get("rack.swatch.lockedTotal",{name=name,count=gate.total})
			else name..", needs total level "..tostring(gate.total)
	end
	return name
end
function Row.label(name,chosen,fresh,gate)
	name=name or ""
	if gate~=nil then return Row.lockedLabel(name,gate)end
	if chosen then return if UICopy.has("rack.swatch.wearing")then UICopy.get("rack.swatch.wearing",{name=name})else name..", wearing"end
	if fresh then return if UICopy.has("rack.swatch.new")then UICopy.get("rack.swatch.new",{name=name})else name..", new"end
	return name
end
-- Pure: the chosen entry's index. When nothing matches, the first unlocked one (so a row of one owned colour is always
-- chosen); nil when every entry is locked (nothing worn: no ring until one is tapped).
function Row.chosenIndex(entries,chosenId)
	for i,entry in ipairs(entries or {})do if entry.id==chosenId then return i end end
	for i,entry in ipairs(entries or {})do if not entry.locked then return i end end
	return nil
end

-- Drawn ----------------------------------------------------------------------------------------------------------------
-- One round swatch inside a `hitSize` invisible button: the fill, the cream edge, the chosen ring, the check, the NEW
-- dot; the lock is made the first time the swatch is locked. Shared with the colour sheet (SwatchSheet). -> record.
function Row.drawSwatch(parent,entryId,size,hitSize,zIndex)
	local Kit=require(script.Parent.DeckKit)
	local Badges=require(script.Parent.FreshBadges)
	local pad=(hitSize-size)/2
	local hit=Instance.new("TextButton");hit.Name="Swatch_"..entryId;hit.Text="";hit.AutoButtonColor=false;hit.BorderSizePixel=0
	hit.BackgroundTransparency=1;hit.Selectable=false;hit.ZIndex=zIndex
	hit.Size=UDim2.fromOffset(hitSize,hitSize)
	hit:SetAttribute("ItemId",entryId)
	local swatch=Kit.node("Frame",hit,{Name="Face",BorderSizePixel=0,BackgroundTransparency=0,Position=UDim2.fromOffset(pad,pad),
		Size=UDim2.fromOffset(size,size),ZIndex=hit.ZIndex+1,Active=false})
	Kit.node("UICorner",swatch,{CornerRadius=UDim.new(.5,0)})
	Kit.node("UIStroke",swatch,{Name="Edge",Thickness=1.5,Color=Kit.Sticker.cream,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
	local ring=Kit.node("Frame",swatch,{Name="Chosen",BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
		Size=UDim2.new(1,Row.RingGap*2,1,Row.RingGap*2),ZIndex=swatch.ZIndex+1,Visible=false,Active=false})
	Kit.node("UICorner",ring,{CornerRadius=UDim.new(.5,0)})
	Kit.node("UIStroke",ring,{Thickness=Row.Ring,Color=Kit.Color.ink,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
	local check=Kit.icon(swatch,"check",Row.Check,"ink");check.AnchorPoint=Vector2.new(.5,.5);check.Position=UDim2.fromScale(.5,.5)
	check.ZIndex=swatch.ZIndex+2;check.Visible=false
	local dot=Badges.dot(hit,Badges.Dot)
	dot.AnchorPoint=Vector2.new(1,0);dot.Position=UDim2.fromOffset(pad+size+Row.DotOver,pad-Row.DotOver);dot.ZIndex=swatch.ZIndex+4
	hit.Parent=parent
	return {id=entryId,hit=hit,swatch=swatch,ring=ring,check=check,dot=dot}
end
-- Paint a swatch record for its entry (on: the chosen one).
function Row.paintSwatch(b,entry,on)
	local Kit=require(script.Parent.DeckKit)
	local locked=entry.locked==true
	b.entry=entry
	b.swatch.BackgroundColor3=entry.color or Kit.Color.soft
	b.ring.Visible=on;b.check.Visible=on and not locked
	local light=Kit.surfaceForColor(entry.color or Kit.Color.soft)=="light"
	Kit.tintIcon(b.check,if light then Kit.Color.ink else Kit.Color.white)
	-- Beta 57: the small lock on a locked colour (made the first time one is drawn), its fill left whole (no veil).
	if locked and not b.lock then
		b.lock=require(script.Parent.LockedItem).mark(b.swatch,Row.Lock,1)
	end
	if b.lock then b.lock.set(locked)end
	b.dot.Visible=entry.fresh==true and not locked
	b.hit:SetAttribute("Chosen",on);b.hit:SetAttribute("Fresh",entry.fresh==true and not locked);b.hit:SetAttribute("Locked",locked)
	b.hit:SetAttribute("AccessibleLabel",Row.label(entry.name,on,entry.fresh==true,if locked then entry.gate or {}else nil))
end
-- options: {name, compact, rows (1 | 2, default 1: the room the caller keeps), title (the item's name, for the sheet),
-- onTap(id)}. The caller places it (place(x, y, width)) and fills it (set(entries, chosenId)).
-- entries: {id, color = Color3, name = the colour name, fresh = bool, locked = bool, gate = the locked row's gate,
-- family = a ColourCatalog family (optional: the sheet groups by it past 20), row = anything the caller keeps}.
function Row.new(parent,options)
	local Kit=require(script.Parent.DeckKit)
	options=options or {}
	local rows=math.clamp(options.rows or 1,1,Row.MaxRows)
	local root=Kit.frame(parent,options.name or "SwatchRow",nil,UDim2.new(),UDim2.fromOffset(100,Row.height(options.compact,rows)))
	root.ZIndex=(options.zIndex or parent.ZIndex)+1;root.Visible=false
	local strip=Kit.frame(root,"Strip",nil,UDim2.fromOffset(0,-Row.Edge),UDim2.new(1,0,0,Row.stripHeight(rows)))
	strip.ZIndex=root.ZIndex+1
	local label=Kit.text(root,"Strong","","text",{Name="ColourName",Position=UDim2.fromOffset(0,Row.Size+Row.NameGap),
		Size=UDim2.new(1,0,0,Row.nameHeight(options.compact)),TextSize=Row.nameSize(options.compact),TextXAlignment=Enum.TextXAlignment.Center,
		TextTruncate=Enum.TextTruncate.AtEnd})
	return setmetatable({root=root,strip=strip,label=label,options=options,buttons={},key=nil,width=100,compact=options.compact==true,
		rows=rows,order=nil,entries=nil,chosenId=nil,sheet=nil,title=options.title},Row)
end
function Row:place(x,y,width)
	self.root.Position=UDim2.fromOffset(x,y)
	self.root.Size=UDim2.fromOffset(width,Row.height(self.compact,self.rows))
	self.width=width
end
function Row:closeSheet()
	if self.sheet then local sheet=self.sheet;self.sheet=nil;sheet:close()end
end
function Row:hide()self:closeSheet();self.root.Visible=false;self.root:SetAttribute("Swatches",0)end
-- The sheet's title (the item's name): optional, shown over "30 colours".
function Row:setTitle(text)
	self.title=text
	if self.sheet then self.sheet:refresh(self.entries,self.chosenId,self.title)end
end
function Row:openSheet()
	if self.sheet or not self.entries then return end
	local Sheet=require(script.Parent.SwatchSheet)
	self.sheet=Sheet.open(self.root,{compact=self.compact,title=self.title,
		onTap=function(id)if self.options.onTap then self.options.onTap(id)end end,
		-- the chip as it is at close time (set() may have rebuilt it while the sheet was up)
		onClose=function(sheet)if self.sheet==sheet then self.sheet=nil end;Sheet.refocus(self.chip)end})
	if self.sheet then self.sheet:refresh(self.entries,self.chosenId,self.title)end
end
function Row:set(entries,chosenId)
	local Kit=require(script.Parent.DeckKit)
	if type(entries)~="table"or #entries==0 then self:hide();return end
	self.root.Visible=true
	local width=math.max(1,self.width)
	local room=Row.plan(#entries,width,self.rows)
	-- another set of colours (another item): the sheet closes and the order starts again
	local set={};for i,entry in ipairs(entries)do set[i]=entry.id end
	table.sort(set)
	local setKey=table.concat(set,",")..":"..width..":"..self.rows
	if setKey~=self.setKey then self.setKey=setKey;self.order=nil;self:closeSheet()end
	local ordered=Row.keepOrder(entries,chosenId,self.order,room.shown)
	local orderIds={};for i,entry in ipairs(ordered)do orderIds[i]=entry.id end
	self.order=orderIds
	self.entries,self.chosenId=entries,chosenId
	local chosen=Row.chosenIndex(ordered,chosenId)
	local key=table.concat(orderIds,",",1,math.min(#orderIds,room.shown))..":"..room.chip..":"..width..":"..self.rows
	if key~=self.key then
		self.key=key;self.buttons={}
		for _,child in ipairs(self.strip:GetChildren())do if child:IsA("GuiObject")then child:Destroy()end end
		self.chip=nil
		local pad=(Row.Hit-Row.Size)/2
		for index=1,room.shown do
			local entry=ordered[index]
			local b=Row.drawSwatch(self.strip,entry.id,Row.Size,Row.Hit,self.strip.ZIndex+1)
			b.hit.Position=UDim2.fromOffset(room.xs[index]-pad,room.ys[index]-pad)
			local id=entry.id
			b.hit.Activated:Connect(function()if self.options.onTap then self.options.onTap(id)end end)
			self.buttons[index]=b
		end
		if room.chip>0 then
			-- the "+N" chip, the last slot of the last row: opens the colour sheet (gamepad: selectable)
			local at=room.slots
			local chip=Instance.new("TextButton");chip.Name="MoreColours";chip.Text="";chip.AutoButtonColor=false;chip.BorderSizePixel=0
			chip.BackgroundTransparency=1;chip.Selectable=true;chip.ZIndex=self.strip.ZIndex+1
			chip.Size=UDim2.fromOffset(Row.Hit,Row.Hit);chip.Position=UDim2.fromOffset(room.xs[at]-pad,room.ys[at]-pad)
			local face=Kit.node("Frame",chip,{Name="Face",BorderSizePixel=0,BackgroundTransparency=0,BackgroundColor3=Kit.Sticker.cream,
				Position=UDim2.fromOffset(pad,pad),Size=UDim2.fromOffset(Row.Size,Row.Size),ZIndex=chip.ZIndex+1,Active=false})
			Kit.node("UICorner",face,{CornerRadius=UDim.new(.5,0)})
			Kit.node("UIStroke",face,{Name="Edge",Thickness=1.5,Color=Kit.Color.ink,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
			local words=Kit.text(face,"Strong",Row.chipText(room.chip),"ink",{Name="Count",Size=UDim2.fromScale(1,1),TextSize=Row.ChipText,
				TextXAlignment=Enum.TextXAlignment.Center})
			words.TextColor3=Kit.Color.ink;words.AutoLocalize=false
			chip:SetAttribute("AccessibleLabel",Row.chipLabel(room.chip));chip:SetAttribute("More",room.chip)
			chip.Parent=self.strip
			chip.Activated:Connect(function()self:openSheet()end)
			self.chip=chip
		end
		-- the name sits under the rows in use
		self.label.Position=UDim2.fromOffset(0,Row.rowsHeight(room.rows)+Row.NameGap)
	end
	local lockedCount=0
	for index,b in ipairs(self.buttons)do Row.paintSwatch(b,ordered[index],index==chosen)end
	for _,entry in ipairs(ordered)do if entry.locked==true then lockedCount+=1 end end
	local pick=chosen and ordered[chosen]
	self.label.Text=pick and pick.name or ""
	self.root:SetAttribute("Swatches",#entries);self.root:SetAttribute("Chosen",pick and pick.id or nil)
	self.root:SetAttribute("LockedSwatches",lockedCount);self.root:SetAttribute("Rows",room.rows);self.root:SetAttribute("MoreColours",room.chip)
	if self.sheet then self.sheet:refresh(entries,chosenId,self.title)end
end
-- Moving finishes (the Wardrobe's sparkle colours): `colour(entry, now)` returns the colour to show, or nil.
function Row:step(now,colour)
	if not self.root.Visible then return end
	for _,b in ipairs(self.buttons)do
		local c=b.entry and colour(b.entry,now)
		if c then b.swatch.BackgroundColor3=c end
	end
	if self.sheet then self.sheet:step(now,colour)end
end
function Row:destroy()self:closeSheet();self.root:Destroy()end
return Row
