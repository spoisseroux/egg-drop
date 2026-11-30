-- The slice 2 picks' art (ROTATION-2-BRIEF 1 and 2; a toy card is the toy in that colour). Used by the Today's picks
-- sheet (RackPicks) and the Deck Egg's reveal (GiftStage's 2D fallback, RackShop.mount's deckArt).
-- Beta (62) row 14 (Spencer: "Deck egg previews need better/bigger previews for balls, and the icons for the pocket deck
-- skins are old, they're the vertical style gameboy"):
--   plate(parent, id, position, size, z)   the CURRENT landscape Pocket Deck (2:1, as the Deck style screen's mini deck,
--                                          FaceplateShop.miniDeck): its band, the plate's own texture and finish, the
--                                          glass and LCD in the plate's panel colour, the d-pad left with the accent
--                                          arrows, A (accent) and B on the right, the wordmark. Scale-built, so it fits
--                                          any rect; the plate's colour shows under it until the sprites load. -> Frame
--   balls(parent, id, position, size, z)   a pile of three big balls (sizes III, V, IV, the biggest in the middle) as
--                                          they really draw on the board (JellySprite), filling the rect. -> Frame
--   toyEntry(toyId, skinId)                a still ViewportFrame of the toy wearing the colour, CardPreviewCache's
--                                          entry shape ({viewport, camera, extra}), or false
-- No clock, nothing animated (posed once, calm under Reduced Motion).
local Shared=game:GetService("ReplicatedStorage").Shared
local Plates=require(Shared.DeckThemes)
local Balls=require(Shared.BallThemes)
local Art={}
Art.DeckAspect=2      -- the landscape Pocket Deck's width / height (DeckAssets.Layout.size 1600 x 800)
Art.ToyYaw=-.5
Art.PileTiers=table.freeze({3,5,4}) -- left, middle (the biggest, drawn on top), right
Art.PileOverlap=.28   -- of the smaller neighbour's width (the side balls tuck behind the big one)
Art.PileFill=table.freeze({w=.96,h=.88}) -- the pile's share of the rect

local function colour(value,fallback)
	if typeof(value)=="Color3"then return value end
	local ok,c=pcall(Color3.fromHex,value or "")
	return if ok then c else fallback or Color3.new(1,1,1)
end
local function node(class,parent,props)
	local n=Instance.new(class)
	for k,v in pairs(props)do n[k]=v end
	n.Parent=parent
	return n
end

-- Pure: the landscape deck's parts as scale rects {x, y, w, h} of the deck (DeckAssets.Layout's 1600 x 800 units).
-- layout: DeckAssets.Layout (specs pass it; else required).
function Art.deckRects(layout)
	layout=layout or require(script.Parent.DeckAssets).Layout
	local W,H=layout.size.X,layout.size.Y
	local function r(t)return {x=t[1]/W,y=t[2]/H,w=t[3]/W,h=t[4]/H}end
	local function disc(d,tall)
		local size=d.diameter
		return {x=(d.center.X-size/2)/W,y=(d.center.Y-size/2)/H,w=size/W,h=size*(tall or 1)/H}
	end
	return {band=r(layout.band),plate=r(layout.plate),glass=r(layout.glass),lcd=r(layout.lcd),wordmark=r(layout.wordmark),
		dpad=disc(layout.dpad),a=disc(layout.a,1.07),b=disc(layout.b,1.07),lcdRadius=layout.lcdRadius/H}
end

function Art.plate(parent,id,position,size,z)
	local Assets=require(script.Parent.DeckAssets)
	local theme=Plates.ById[id]or Plates.ById[Plates.Default]or {}
	z=z or 1
	local holder=node("Frame",parent,{Name="PlateArt",BackgroundTransparency=1,Position=position or UDim2.new(),Size=size or UDim2.fromScale(1,1),ZIndex=z})
	-- the deck, as wide as the rect allows at 2:1, centred (a CanvasGroup like the mini deck's, so its corners clip)
	local deck=node("CanvasGroup",holder,{Name="PocketDeck",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(1,1),
		BackgroundTransparency=1,BorderSizePixel=0,ZIndex=z+1})
	node("UIAspectRatioConstraint",deck,{AspectRatio=Art.DeckAspect,AspectType=Enum.AspectType.FitWithinMaxSize,DominantAxis=Enum.DominantAxis.Width})
	node("UICorner",deck,{CornerRadius=UDim.new(.08,0)})
	local R=Art.deckRects(Assets.Layout)
	local I=Assets.Image
	local function at(r)return UDim2.fromScale(r.x,r.y),UDim2.fromScale(r.w,r.h)end
	local function img(name,image,r,dz,props)
		local p,s=at(r)
		local i=node("ImageLabel",deck,{Name=name,BackgroundTransparency=1,Image=image or "",Position=p,Size=s,ZIndex=z+1+dz,Active=false})
		for k,v in pairs(props or {})do i[k]=v end
		return i
	end
	-- the plate's own colour first: what shows while the sprites load (or if one cannot)
	local p,s=at(R.plate)
	local body=node("Frame",deck,{Name="PlateColour",BackgroundColor3=colour(theme.face or theme.deep,Color3.fromHex("#5A6B7A")),BorderSizePixel=0,
		Position=p,Size=s,ZIndex=z+1})
	node("UICorner",body,{CornerRadius=UDim.new(Assets.PlateCorner or .155,0)})
	img("Band",I.band,R.band,1,{ImageColor3=colour(theme.bandTint,Color3.new(1,1,1))})
	img("Plate",theme.texture or Assets.Faceplate[id]or Assets.Faceplate.sherbet,R.plate,2)
	if type(theme.overlay)=="table"and theme.overlay.image then
		img("Finish",theme.overlay.image,R.plate,3,{ImageTransparency=1-(theme.overlay.max or .3)*.6})
	end
	img("PlateOverlay",I.plateOverlay,R.plate,4)
	img("Glass",I.glass,R.glass,5)
	local ui=type(theme.ui)=="table"and theme.ui or {}
	local lp,ls=at(R.lcd)
	local lcd=node("Frame",deck,{Name="LCD",BackgroundColor3=colour(ui.panel,Color3.fromHex("#152525")),BorderSizePixel=0,Position=lp,Size=ls,ZIndex=z+7})
	node("UICorner",lcd,{CornerRadius=UDim.new(R.lcdRadius/R.lcd.h,0)})
	local accent=colour(theme.accent,Color3.fromHex("#76F6B0"))
	local dpad=img("DPad",I.dpadDisc,R.dpad,7)
	node("ImageLabel",dpad,{Name="Arrows",BackgroundTransparency=1,Image=I.dpadArrows,ImageColor3=accent,Size=UDim2.fromScale(1,1),ZIndex=dpad.ZIndex+1})
	img("A",I.buttonBase,R.a,7,{ImageColor3=accent})
	img("B",I.buttonBase,R.b,7,{ImageColor3=Color3.fromHex("#3A3E47")})
	img("Wordmark",I.wordmark,R.wordmark,6,{ImageColor3=colour(theme.engrave,Color3.new(0,0,0)),ImageTransparency=1-(theme.engraveOpacity or .42),
		ResampleMode=Enum.ResamplerMode.Pixelated})
	holder:SetAttribute("PlateId",id);holder:SetAttribute("Landscape",true)
	return holder
end

-- The five ball sizes as one line of rich-text circles (the odds rows' colour circles).
function Art.ballText(id,textSize)
	local parts={}
	for tier=1,5 do table.insert(parts,Balls.circle(tier,textSize,id))end
	return table.concat(parts," ")
end
-- Pure: the pile's rects in a w x h rect for balls `sizes` (left, middle, right: their sprite sizes in LCD px). The
-- balls sit on one floor, side by side, neighbours overlapping by PileOverlap of the smaller one, scaled together
-- (never each its own) to fill PileFill of the rect, centred. -> {{x, y, size, z}...} in the same order (offsets);
-- z 2 for the biggest (drawn on top), 1 for the rest.
function Art.ballPile(w,h,sizes)
	w,h=math.max(0,w or 0),math.max(0,h or 0)
	if #sizes==0 or w<=0 or h<=0 then return {}end
	local o=Art.PileOverlap
	local units,tall=0,0
	for i,size in ipairs(sizes)do
		units+=size;tall=math.max(tall,size)
		if i>1 then units-=o*math.min(size,sizes[i-1])end
	end
	local k=math.min(w*Art.PileFill.w/math.max(1,units),h*Art.PileFill.h/math.max(1,tall))
	local floor=(h+tall*k)/2
	local x=(w-units*k)/2
	local biggest=1
	for i,size in ipairs(sizes)do if size>sizes[biggest]then biggest=i end end
	local out={}
	for i,size in ipairs(sizes)do
		if i>1 then x-=o*math.min(size,sizes[i-1])*k end
		local d=size*k
		table.insert(out,{x=math.floor(x+.5),y=math.floor(floor-d+.5),size=math.max(1,math.floor(d+.5)),z=if i==biggest then 2 else 1})
		x+=d
	end
	return out
end
function Art.balls(parent,id,position,size,z)
	z=z or 1
	local holder=node("Frame",parent,{Name="BallArt",BackgroundTransparency=1,Position=position or UDim2.new(),Size=size or UDim2.fromScale(1,1),ZIndex=z})
	holder:SetAttribute("BallTheme",id)
	local ok,LCD=pcall(require,script.Parent.JellyLCD)
	local Sprite=require(script.Parent.JellySprite)
	local sizes,balls={},{}
	for i,tier in ipairs(Art.PileTiers)do
		local look=if ok then LCD.ballRuns(id,tier,"idle",0,false)else nil
		sizes[i]=if look then look.size else Balls.circleSize(tier,20)
		local ball=node("Frame",holder,{Name="Ball"..tier,BackgroundTransparency=1,ZIndex=z+1})
		Sprite.preview(ball,z+1).set(id,tier,"idle",0,false)
		balls[i]=ball
	end
	local function fit()
		local s=holder.AbsoluteSize
		if s.X<2 or s.Y<2 then return end
		for i,r in ipairs(Art.ballPile(s.X,s.Y,sizes))do
			local ball=balls[i]
			ball.Position,ball.Size=UDim2.fromOffset(r.x,r.y),UDim2.fromOffset(r.size,r.size)
			ball.ZIndex=z+r.z
			for _,run in ipairs(ball:GetDescendants())do if run:IsA("GuiObject")then run.ZIndex=z+r.z end end
		end
	end
	holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return holder
end

-- A still toy in its colour (PetToyGeometry tints the one named part: ToySkinLook). CardPreviewCache's entry shape.
function Art.toyEntry(toyId,skinId)
	local Toys=require(script.Parent.PetToyGeometry)
	local viewport=Instance.new("ViewportFrame");viewport.Name="CardPreview";viewport.BackgroundTransparency=1;viewport.Size=UDim2.fromScale(1,1)
	pcall(function()require(script.Parent.DeckKit).petLight(viewport)end)
	local world=Instance.new("WorldModel");world.Parent=viewport
	local camera=Instance.new("Camera");camera.FieldOfView=30;camera.Parent=viewport;viewport.CurrentCamera=camera
	local ok,handle=pcall(Toys.create,world,toyId,1,skinId)
	if not ok or not handle then viewport:Destroy();return false end
	pcall(function()if Toys.setSparks then Toys.setSparks(handle,false)end end)
	local framed=pcall(function()
		local box,extent=handle.model:GetBoundingBox()
		local half=math.tan(math.rad(camera.FieldOfView/2))
		local distance=math.max(extent.X,extent.Y,extent.Z)*.5/half*1.35+extent.Z*.5
		local direction=(CFrame.Angles(0,Art.ToyYaw,0)*CFrame.Angles(-.28,0,0)).LookVector
		camera.CFrame=CFrame.lookAt(box.Position-direction*distance,box.Position)
	end)
	if not framed then pcall(handle.destroy,handle);viewport:Destroy();return false end
	local entry={viewport=viewport,camera=camera,extra=handle}
	viewport.Destroying:Connect(function()entry.dead=true end)
	return entry
end

return Art
