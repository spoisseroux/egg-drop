-- The colour row under a preview well (LOOK-ONE-ENTRY.md 1; PLAN-ONE-ENTRY.md A): the Wardrobe's and the Toys screen's
-- one look. Stack: the well, 8 px, round swatches (36 px, 10 apart, a 44 px invisible hit pad, a 1.5 px cream edge),
-- 4 px, the chosen colour's name (one line, centred, Strong 14 / 12 compact, colour part only: "Mint Pom").
-- Chosen: a 3 px ink ring 2 px out, plus a 16 px check in the centre (ink on a light swatch, white on a dark one).
-- One colour: a row of one, chosen. Centred while they fit; past that left-aligned, scrolling sideways with no bar.
-- Opens scrolled to the chosen one. A fresh colour carries the NEW dot (FreshBadges.dot) at its top right, 2 px over.
-- The pure parts (layout, scroll, colour name, labels) run offline; the drawing needs the engine.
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
Row.Edge=Row.Ring+Row.RingGap -- the chosen ring's reach past a swatch (kept inside the scroll window)
Row.Above=8 -- under the well
Row.NameGap=4
Row.DotOver=2

-- Pure ---------------------------------------------------------------------------------------------------------------
function Row.nameHeight(compact)return if compact then 16 else 18 end
function Row.nameSize(compact)return if compact then 12 else 14 end
-- The strip's height (the swatches with their rings) and the whole block's (the swatches, the gap, the name; the chosen
-- ring reaches Edge px past it above).
function Row.stripHeight()return Row.Size+Row.Edge*2 end
function Row.height(compact)return Row.Size+Row.NameGap+Row.nameHeight(compact)end
-- Swatch left edges for `count` swatches in a window `width` px wide, the canvas width, and whether it scrolls.
-- Centred while they fit; otherwise left-aligned from the edge pad.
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
-- Read aloud: "Mint Pom, wearing" / "Mint Pom, new" / "Mint Pom".
function Row.label(name,chosen,fresh)
	name=name or ""
	if chosen then return if UICopy.has("rack.swatch.wearing")then UICopy.get("rack.swatch.wearing",{name=name})else name..", wearing"end
	if fresh then return if UICopy.has("rack.swatch.new")then UICopy.get("rack.swatch.new",{name=name})else name..", new"end
	return name
end
-- Pure: the chosen entry's index (1 when nothing matches, so a row of one is always chosen).
function Row.chosenIndex(entries,chosenId)
	for i,entry in ipairs(entries or {})do if entry.id==chosenId then return i end end
	return 1
end

-- Drawn ----------------------------------------------------------------------------------------------------------------
-- options: {name, compact, onTap(id)}. The caller places it (place(x, y, width)) and fills it (set(entries, chosenId)).
-- entries: {id, color = Color3, name = the colour name, fresh = bool, row = anything the caller keeps}.
function Row.new(parent,options)
	local Kit=require(script.Parent.DeckKit)
	options=options or {}
	local root=Kit.frame(parent,options.name or "SwatchRow",nil,UDim2.new(),UDim2.fromOffset(100,Row.height(options.compact)))
	root.ZIndex=(options.zIndex or parent.ZIndex)+1;root.Visible=false
	local strip=Kit.node("ScrollingFrame",root,{Name="Strip",BackgroundTransparency=1,BorderSizePixel=0,Position=UDim2.fromOffset(0,-Row.Edge),
		Size=UDim2.new(1,0,0,Row.stripHeight()),CanvasSize=UDim2.fromOffset(0,0),ScrollBarThickness=0,ZIndex=root.ZIndex+1,Selectable=false,
		ScrollingDirection=Enum.ScrollingDirection.X,ElasticBehavior=Enum.ElasticBehavior.Never})
	local label=Kit.text(root,"Strong","","text",{Name="ColourName",Position=UDim2.fromOffset(0,Row.Size+Row.NameGap),
		Size=UDim2.new(1,0,0,Row.nameHeight(options.compact)),TextSize=Row.nameSize(options.compact),TextXAlignment=Enum.TextXAlignment.Center,
		TextTruncate=Enum.TextTruncate.AtEnd})
	local self=setmetatable({root=root,strip=strip,label=label,options=options,buttons={},key=nil,width=100,compact=options.compact==true},Row)
	return self
end
function Row:place(x,y,width)
	self.root.Position=UDim2.fromOffset(x,y)
	self.root.Size=UDim2.fromOffset(width,Row.height(self.compact))
	self.width=width
end
function Row:hide()self.root.Visible=false;self.root:SetAttribute("Swatches",0)end
function Row:set(entries,chosenId)
	local Kit=require(script.Parent.DeckKit)
	local Badges=require(script.Parent.FreshBadges)
	if type(entries)~="table"or #entries==0 then self:hide();return end
	self.root.Visible=true
	local ids={};for _,entry in ipairs(entries)do table.insert(ids,entry.id)end
	local width=math.max(1,self.width)
	local key=table.concat(ids,",")..":"..width
	local chosen=Row.chosenIndex(entries,chosenId)
	if key~=self.key then
		self.key=key;self.buttons={}
		for _,child in ipairs(self.strip:GetChildren())do if child:IsA("GuiObject")then child:Destroy()end end
		local xs,canvas=Row.layout(#entries,width)
		self.strip.CanvasSize=UDim2.fromOffset(canvas,0)
		for index,entry in ipairs(entries)do
			local pad=(Row.Hit-Row.Size)/2
			local hit=Instance.new("TextButton");hit.Name="Swatch_"..entry.id;hit.Text="";hit.AutoButtonColor=false;hit.BorderSizePixel=0
			hit.BackgroundTransparency=1;hit.Selectable=false;hit.ZIndex=self.strip.ZIndex+1
			hit.Size=UDim2.fromOffset(Row.Hit,Row.Hit);hit.Position=UDim2.fromOffset(xs[index]-pad,Row.Edge-pad)
			hit:SetAttribute("ItemId",entry.id)
			local swatch=Kit.node("Frame",hit,{Name="Face",BorderSizePixel=0,BackgroundTransparency=0,Position=UDim2.fromOffset(pad,pad),
				Size=UDim2.fromOffset(Row.Size,Row.Size),ZIndex=hit.ZIndex+1,Active=false})
			Kit.node("UICorner",swatch,{CornerRadius=UDim.new(.5,0)})
			Kit.node("UIStroke",swatch,{Name="Edge",Thickness=1.5,Color=Kit.Sticker.cream,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
			local ring=Kit.node("Frame",swatch,{Name="Chosen",BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
				Size=UDim2.new(1,Row.RingGap*2,1,Row.RingGap*2),ZIndex=swatch.ZIndex+1,Visible=false,Active=false})
			Kit.node("UICorner",ring,{CornerRadius=UDim.new(.5,0)})
			Kit.node("UIStroke",ring,{Thickness=Row.Ring,Color=Kit.Color.ink,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
			local check=Kit.icon(swatch,"check",Row.Check,"ink");check.AnchorPoint=Vector2.new(.5,.5);check.Position=UDim2.fromScale(.5,.5)
			check.ZIndex=swatch.ZIndex+2;check.Visible=false
			local dot=Badges.dot(hit,Badges.Dot)
			dot.AnchorPoint=Vector2.new(1,0);dot.Position=UDim2.fromOffset(pad+Row.Size+Row.DotOver,pad-Row.DotOver);dot.ZIndex=swatch.ZIndex+4
			hit.Parent=self.strip
			local id=entry.id
			hit.Activated:Connect(function()if self.options.onTap then self.options.onTap(id)end end)
			self.buttons[index]={id=id,hit=hit,swatch=swatch,ring=ring,check=check,dot=dot}
		end
		self.strip.CanvasPosition=Vector2.new(Row.scrollFor(chosen,#entries,width),0)
	end
	for index,b in ipairs(self.buttons)do
		local entry=entries[index]
		local on=index==chosen
		b.entry=entry
		b.swatch.BackgroundColor3=entry.color or Kit.Color.soft
		b.ring.Visible=on;b.check.Visible=on
		local light=Kit.surfaceForColor(entry.color or Kit.Color.soft)=="light"
		Kit.tintIcon(b.check,if light then Kit.Color.ink else Kit.Color.white)
		b.dot.Visible=entry.fresh==true
		b.hit:SetAttribute("Chosen",on);b.hit:SetAttribute("Fresh",entry.fresh==true)
		b.hit:SetAttribute("AccessibleLabel",Row.label(entry.name,on,entry.fresh==true))
	end
	local pick=entries[chosen]
	self.label.Text=pick and pick.name or ""
	self.root:SetAttribute("Swatches",#entries);self.root:SetAttribute("Chosen",pick and pick.id or nil)
end
-- Moving finishes (the Wardrobe's sparkle colours): `colour(entry, now)` returns the colour to show, or nil.
function Row:step(now,colour)
	if not self.root.Visible then return end
	for _,b in ipairs(self.buttons)do
		local c=b.entry and colour(b.entry,now)
		if c then b.swatch.BackgroundColor3=c end
	end
end
function Row:destroy()self.root:Destroy()end
return Row
