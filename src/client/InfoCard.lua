-- The info card (INFO-CARD-BRIEF, qa-2026-11-29-beta52; Spencer's notes 1, 4 and 5, shot-96). One reusable glass card for
-- the Bonus Egg, every Hatch eggs tile's "?" and every Things to do row's "?": a hero window on the left (the sleepy nest
-- egg, the egg's own 3D shell, or the activity's tinted icon disc), the words on the right (a live status pill, the
-- title, a tagline, 2 to 4 fact rows with icons), the primary green key bottom right and a close x top right.
-- The words are Shared.InfoCards' (pure); this file draws them. The card lives in HowItWorks' overlay (its ScreenGui,
-- shade stack and keys: B / Backspace or a tap outside closes, A / Enter / Space / E takes the primary, Y / X "More"),
-- so every "is a card open?" check in the client already counts it, and HowItWorks' ModalCursor registration frees the
-- cursor and turns the world's prompts off. While it is open the world takes no clicks either: WorldInput reason
-- "infocard", and the card's root carries BlocksWorld = true (the generic modal rule reads it).
--   InfoCard.open(spec, options)   options: run(action) for "go" / "hatch", more(set), refresh() -> spec (once a second)
--   InfoCard.on()                  Alive `infocard` (Card.override wins, for specs)
--   InfoCard.layout(W, H, o)       pure: every rect for a screen W x H (o = {facts, pill, tagLines, more})
--   InfoCard.ask(parent, o)        the glass "?" disc on a hit pad (tiles, Things rows)
-- Sizes (brief section 2): desktop 640 x 380, phone 632 x 311 (812 x 375) and 587 x 311 (667 x 375). Text never under
-- the game's 14 px floor (the brief's 12 / 13 px phone values are lifted to 14); long translations shrink to 12 at most.
-- Motion: the card pops .92 -> 1 (Back out .22 s), the hero subject .8 -> 1 at +.08 s, the fact rows rise 8 px staggered
-- .04 s, one gloss sweep at the end. Reduced Motion or a stepped-down AliveBudget: none of it (and no bubbles or wobble).
local Shared=game:GetService("ReplicatedStorage").Shared
local Kit=require(script.Parent.DeckKit)
local Card={}
Card.Feature="infocard"
Card.override=nil -- specs: true / false; nil reads the switch

function Card.on()
	if type(Card.override)=="boolean"then return Card.override end
	local ok,on=pcall(function()return require(Shared.Alive).on(Card.Feature)end)
	return ok and on==true
end

-- ── Pure ─────────────────────────────────────────────────────────────────────────────────────────────────────────
Card.Floor=14       -- the game's smallest text (the brief's 12 / 13 px phone sizes are lifted to it)
Card.ShrinkMin=12   -- a long translation shrinks to fit, never below this
Card.Ledge=6        -- the primary key's ledge
Card.Inset=12       -- the close x from the card's top right
Card.PhoneTop=52    -- a phone card's top sits under the HUD chips where the screen allows
Card.Sizes=table.freeze({
	desktop=table.freeze({w=640,h=380,radius=20,pad=24,heroW=240,gap=24,title=30,tagline=17,factH=44,factGap=8,disc=32,fact=16,
		pillH=28,pill=14,keyW=168,keyH=48,keyText=18,close=40,hit=44,icon=96,factsGap=10}),
	phone=table.freeze({w=632,h=311,radius=16,pad=16,heroW=196,gap=16,title=24,tagline=15,factH=34,factGap=6,disc=26,fact=14,
		pillH=24,pill=14,keyW=132,keyH=44,keyText=16,close=32,hit=44,icon=72,factsGap=8}),
	small=table.freeze({w=587,h=311,radius=16,pad=14,heroW=176,gap=14,title=22,tagline=14,factH=34,factGap=5,disc=26,fact=14,
		pillH=24,pill=14,keyW=120,keyH=44,keyText=16,close=32,hit=44,icon=72,factsGap=8}),
})
-- Pure: the size for a screen: the desktop card with room round it, else the 812-wide phone card, else the 667 one.
function Card.sizeClass(W,H)
	if W>=Card.Sizes.desktop.w+48 and H>=Card.Sizes.desktop.h+60 then return "desktop"end
	return if W>=Card.Sizes.phone.w+40 then "phone"else "small"
end
-- Pure: every rect, in the card's own (unscaled) space; `scale` (<= 1) fits a screen smaller than the card and `top` is
-- the card's top on the screen. o = {facts = 2..4, pill = bool, tagLines = 1 | 2, more = bool}.
-- Four facts on a phone take the tagline to one line and the fact gap to 4 before any row gets shorter (brief section 2).
function Card.layout(W,H,o)
	o=o or {}
	local class=Card.sizeClass(W,H)
	local S=Card.Sizes[class]
	local n=math.clamp(o.facts or 3,1,4)
	local cw,ch=S.w,S.h
	local scale=math.min(1,(W-16)/cw,(H-8)/ch)
	local drawnH=ch*scale
	local top=math.floor((H-drawnH)/2)
	if class~="desktop"then top=math.max(top,math.min(Card.PhoneTop,math.floor(H-drawnH-4)))end
	top=math.max(4,top)
	local hero={x=S.pad,y=S.pad,w=S.heroW,h=ch-2*S.pad,radius=S.radius-6}
	local col={x=S.pad+S.heroW+S.gap};col.w=cw-col.x-S.pad
	local close={x=cw-Card.Inset-S.close,y=Card.Inset,size=S.close}
	close.hit={x=close.x-(S.hit-S.close)/2,y=close.y-(S.hit-S.close)/2,w=S.hit,h=S.hit}
	local closeBottom=close.hit.y+close.hit.h
	local y=S.pad
	local pill=nil
	if o.pill then pill={x=col.x,y=y,h=S.pillH,maxW=col.w-(S.hit+8),text=S.pill};y+=S.pillH+6 end
	local titleH=math.ceil(S.title*1.2)
	local title={x=col.x,y=y,w=col.w-(if y<closeBottom then S.hit+4 else 0),h=titleH,size=S.title}
	y+=titleH+2
	local lines=math.clamp(o.tagLines or 1,1,2)
	if n>=4 and class~="desktop"then lines=1 end
	local lineH=math.ceil(S.tagline*1.25)
	local tagline={x=col.x,y=y,w=col.w,h=lines*lineH,lines=lines,size=S.tagline}
	y+=tagline.h
	local key={x=cw-S.pad-S.keyW,y=ch-S.pad-S.keyH-Card.Ledge,w=S.keyW,h=S.keyH,text=S.keyText}
	local more=nil
	if o.more then
		local mw=math.min(120,key.x-col.x-8)
		more={x=key.x-8-mw,y=key.y,w=mw,h=S.keyH,text=S.keyText}
	end
	local factsTop=y+S.factsGap
	local room=key.y-8-factsTop
	local gap=S.factGap
	local rowH=math.min(S.factH,math.floor((room-(n-1)*gap)/n))
	if rowH<S.factH and n>=4 then gap=math.min(gap,4);rowH=math.min(S.factH,math.floor((room-(n-1)*gap)/n))end
	local facts={}
	for i=1,n do facts[i]={x=col.x,y=factsTop+(i-1)*(rowH+gap),w=col.w,h=rowH}end
	local disc=math.min(S.disc,rowH-6)
	return{class=class,sizes=S,w=cw,h=ch,scale=scale,top=top,radius=S.radius,hero=hero,col=col,close=close,pill=pill,title=title,
		tagline=tagline,facts=facts,factGap=gap,disc=disc,factText=S.fact,key=key,more=more,icon=S.icon,subject=math.floor(hero.w*.7)}
end

-- Retention slice 4 (SLICE4-BRIEF 1, Onboard `order4`): the compact card (spec.compact), the Bonus Egg before the tuck.
-- 420 x 168 phone / 500 x 208 desktop, centred, top never under 52: the hero window on the left, the title, one line of up
-- to two lines and the green key on the right; no pill, facts or "More". A 2 px ink rim; the close x cream.
Card.Compact=table.freeze({
	desktop=table.freeze({w=500,h=208,radius=20,pad=20,heroW=168,heroH=168,gap=20,title=30,tagline=17,keyW=180,keyH=48,keyText=18,close=40,hit=44}),
	phone=table.freeze({w=420,h=168,radius=16,pad=16,heroW=132,heroH=136,gap=16,title=24,tagline=15,keyW=148,keyH=44,keyText=16,close=32,hit=44}),
})
Card.CompactInk=Color3.fromHex("#15143A")
Card.CompactLine=Color3.fromHex("#DCE5FF")
Card.CompactClose=Color3.fromHex("#FFF4DC")
-- Pure: the compact card's rects (the same shape Card.layout returns, with no facts).
function Card.compactLayout(W,H)
	local class=if Card.sizeClass(W,H)=="desktop"then "desktop"else "phone"
	local S=Card.Compact[class]
	local cw,ch=S.w,S.h
	local scale=math.min(1,(W-16)/cw,(H-8)/ch)
	local drawnH=ch*scale
	local top=math.max(math.floor((H-drawnH)/2),math.min(Card.PhoneTop,math.floor(H-drawnH-4)))
	top=math.max(4,top)
	local hero={x=S.pad,y=math.floor((ch-S.heroH)/2),w=S.heroW,h=S.heroH,radius=S.radius-6}
	local col={x=S.pad+S.heroW+S.gap};col.w=cw-col.x-S.pad
	local close={x=cw-Card.Inset-S.close,y=Card.Inset,size=S.close}
	close.hit={x=close.x-(S.hit-S.close)/2,y=close.y-(S.hit-S.close)/2,w=S.hit,h=S.hit}
	local titleH=math.ceil(S.title*1.2)
	local title={x=col.x,y=S.pad,w=col.w-(S.hit+4),h=titleH,size=S.title}
	local lineH=math.ceil(S.tagline*1.25)
	local tagline={x=col.x,y=title.y+titleH+4,w=col.w,h=2*lineH,lines=2,size=S.tagline}
	local key={x=cw-S.pad-S.keyW,y=ch-S.pad-S.keyH-Card.Ledge,w=S.keyW,h=S.keyH,text=S.keyText}
	return{class=class,compact=true,sizes=S,w=cw,h=ch,scale=scale,top=top,radius=S.radius,hero=hero,col=col,close=close,pill=nil,
		title=title,tagline=tagline,facts={},factGap=0,disc=0,factText=14,key=key,more=nil,icon=72,subject=math.floor(hero.w*.7)}
end

-- ── The Hatch eggs tile's "?" (beta 54 note 4) ──────────────────────────────────────────────────────────────────
-- Spencer: the "?" on each egg tile, "vertically centred, in the same style as the other '?' buttons" (the header's
-- round cream key, Kit.roundMarkKey). Drawn 32 (28 on a phone) at the tile's right edge, `inset` in, centred on the
-- tile's height; its 44 px hit pad is centred on the disc (never past the tile's right edge) and sits above the tile's
-- own button, so a tap on it never selects or buys. The price steps left by `shift` so it ends 4 px before the pad.
Card.TileAsk=table.freeze({drawn=32,phone=28,hit=44,inset=10,phoneInset=8,priceRight=16,clear=4})
-- Pure: {pad = {x, y, w, h}, disc = {cx, cy, size}, shift, textSize} in the tile's own w x h.
function Card.tileAsk(w,h,phone)
	local T=Card.TileAsk
	local drawn=if phone then T.phone else T.drawn
	local inset=if phone then T.phoneInset else T.inset
	-- the inset is never under (hit - drawn) / 2, so the pad (centred on the disc, as Kit.roundMarkKey draws it, with
	-- its lip) stays inside the tile
	inset=math.max(inset,(T.hit-drawn)/2)
	local cx=w-inset-drawn/2
	local cy=h/2
	local hitH=math.min(T.hit,h)
	local pad={x=cx-T.hit/2,y=cy-hitH/2,w=T.hit,h=hitH}
	local shift=math.max(0,math.ceil((w-T.priceRight)-(pad.x-T.clear)))
	return{pad=pad,disc={cx=cx,cy=cy,size=drawn},shift=shift,textSize=math.max(Card.Floor,math.floor(drawn*.5))}
end

-- ── The Bonus Egg's idle (beta 54 note 2)───────────────────────────────────────────────────────────────────────
-- Spencer: "a live 3D egg. It rotates endlessly, with Z's floating out of it like an emote bubble, looping." The nest
-- egg turns once every Card.Spin seconds and bobs gently; a "Z" leaves the egg's top every Zzz.every seconds, rises
-- and drifts sideways while it grows a little and fades, so 2 or 3 are in the air at once. The Z's are a fixed pool of
-- Zzz.pool labels (Z number k uses slot k % pool), never created or destroyed per Z. Reduced Motion: the still egg and
-- one still Z (Card.zzzStill). The loop runs only while the card is open and shown (Card.idle).
Card.Spin=8 -- seconds a turn
Card.Bob=table.freeze({amp=.035,period=2.8}) -- studs, seconds
Card.Zzz=table.freeze({every=.9,life=2.4,pool=3,x=.6,y=.3,rise=.36,drift=.14,sway=.025,stagger=.05,grow=.4,base=.7,fadeIn=.15,fadeOut=.4})
Card.ZColor=table.freeze({fill=Color3.fromHex("#FFFFFF"),stroke=Color3.fromHex("#8F6AE8")}) -- the old sticker's white and purple
-- Pure: the egg's turn (radians, 0 .. 2 pi) and bob (studs) at `t` seconds.
function Card.eggPose(t)
	t=math.max(0,tonumber(t)or 0)
	return(t%Card.Spin)/Card.Spin*math.pi*2,Card.Bob.amp*math.sin(t/Card.Bob.period*math.pi*2)
end
-- Pure: one Z at progress p (0 .. 1) of its life, number k. Positions are fractions of the hero's subject square (x
-- right, y down); scale multiplies the Z's base size; alpha is 1 when fully shown.
function Card.zAt(k,p)
	local Z=Card.Zzz
	p=math.clamp(p,0,1)
	local nudge=if k%2==0 then 0 else Z.stagger
	return{k=k,slot=k%Z.pool+1,p=p,x=Z.x+nudge+Z.drift*p+Z.sway*math.sin(p*math.pi*2),y=Z.y-Z.rise*p,
		scale=Z.base+Z.grow*p,alpha=math.clamp(math.min(p/Z.fadeIn,(1-p)/Z.fadeOut),0,1)}
end
-- Pure: every Z in the air at `t` seconds, oldest first.
function Card.zzz(t)
	local Z=Card.Zzz
	t=math.max(0,tonumber(t)or 0)
	local out={}
	local newest=math.floor(t/Z.every)
	for k=math.max(0,newest-Z.pool),newest do
		local age=t-k*Z.every
		if age>=0 and age<Z.life then table.insert(out,Card.zAt(k,age/Z.life))end
	end
	return out
end
-- Pure: the Reduced Motion Z (one, still, fully shown).
function Card.zzzStill()
	local z=Card.zAt(0,.4);z.alpha=1
	return z
end
-- The idle loop (engine-free, so specs drive it): o = {signal (:Connect(fn) -> connection; RunService.Heartbeat),
-- clock() -> seconds, alive() -> false once the card is gone (stops for good), shown() -> false while the card is
-- hidden (no work that frame), pose(angle, bob), place(slot, z | nil), warm (seconds already run: Z's in the air on
-- open)}. Returns {stop(), running(), tick()}.
function Card.idle(o)
	local t0=o.clock()
	local handle={ticks=0}
	local connection=nil
	function handle.stop()
		if connection then connection:Disconnect();connection=nil end
	end
	function handle.running()return connection~=nil end
	function handle.tick()
		if not o.alive()then handle.stop();return false end
		if not o.shown()then return false end
		handle.ticks+=1
		local t=o.clock()-t0+(o.warm or 0)
		local angle,bob=Card.eggPose(t)
		o.pose(angle,bob)
		local used={}
		for _,z in ipairs(Card.zzz(t))do used[z.slot]=true;o.place(z.slot,z)end
		for slot=1,Card.Zzz.pool do if not used[slot]then o.place(slot,nil)end end
		return true
	end
	connection=o.signal:Connect(function()handle.tick()end)
	return handle
end

-- ── Drawing ──────────────────────────────────────────────────────────────────────────────────────────────────────
local WHITE,BLACK=Color3.new(1,1,1),Color3.new(0,0,0)
Card.KeyBottom=Color3.fromHex("#DDEBFA")
Card.KeyLedge=Color3.fromHex("#A9BED6")
Card.Ink=Color3.fromHex("#0E1924")
Card.Grass=table.freeze({Color3.fromHex("#8FE36B"),Color3.fromHex("#4FC04A")})
local function node(class,parent,props)
	local o=Instance.new(class)
	for k,v in pairs(props or {})do o[k]=v end
	o.Parent=parent
	return o
end
local function corner(o,r)return node("UICorner",o,{CornerRadius=if typeof(r)=="UDim"then r else UDim.new(0,r)})end
local function frame(parent,name,props)
	local f=node("Frame",parent,{Name=name,BorderSizePixel=0,BackgroundTransparency=1,Active=false,ZIndex=parent.ZIndex+1})
	for k,v in pairs(props or {})do f[k]=v end
	return f
end
local function vgrad(parent,a,b,transparency)
	return node("UIGradient",parent,{Rotation=90,Color=ColorSequence.new(a,b),Transparency=transparency or NumberSequence.new(0)})
end
local function sans(weight)return Font.new("rbxasset://fonts/families/BuilderSans.json",weight)end
-- One line that shrinks to fit (never under Card.ShrinkMin).
local function line(parent,name,text,size,color,face,props)
	local t=node("TextLabel",parent,{Name=name,BackgroundTransparency=1,Text=text or "",TextSize=size,TextColor3=color,FontFace=face,
		TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,TextScaled=true,TextWrapped=false,
		TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=parent.ZIndex+1,Active=false})
	for k,v in pairs(props or {})do t[k]=v end
	node("UITextSizeConstraint",t,{MaxTextSize=size,MinTextSize=math.min(size,Card.ShrinkMin)})
	return t
end
local function reducedNow()
	if Kit.reduced and Kit.reduced()then return true end
	local ok,level=pcall(function()return require(script.Parent.AliveBudget).level()end)
	return ok and(tonumber(level)or 0)>=1
end
Card.reduced=reducedNow

-- The glass "?" disc on a hit pad (brief section 4): white -> #DDEBFA, an ink "?" in Builder Sans ExtraBold, a 1 px
-- white rim and a 3 px ledge. o = {drawn, hit (44), label, anchor (Vector2: where the disc sits in the pad, its
-- centre by default; the caller may move the returned pad's Disc), z, name}.
-- The pad is a transparent TextButton, never Selectable (the screen's own focus walk reaches it, or it stays a tap).
-- The close x (the card's, and the Today's picks sheet's, beta 58): a light glass disc (white -> #DDEBFA, ink x, 1 px
-- white rim) of `c.size` on its hit pad c.hit {x, y, w, h} (44 px). -> the pad's TextButton ("Close").
function Card.closeX(parent,c,z,cream)
	local hit=node("TextButton",parent,{Name="Close",Text="",AutoButtonColor=false,BackgroundTransparency=1,Selectable=false,
		Position=UDim2.fromOffset(c.hit.x,c.hit.y),Size=UDim2.fromOffset(c.hit.w,c.hit.h),ZIndex=z})
	hit:SetAttribute("AccessibleLabel",require(Shared.UICopy).get("info.close"))
	local face=frame(hit,"Face",{BackgroundTransparency=0,BackgroundColor3=WHITE,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
		Size=UDim2.fromOffset(c.size,c.size)})
	corner(face,UDim.new(.5,0));vgrad(face,cream or WHITE,cream or Card.KeyBottom)
	node("UIStroke",face,{Color=WHITE,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
	for i,angle in ipairs({45,-45})do
		local bar=frame(face,"Bar"..i,{BackgroundTransparency=0,BackgroundColor3=Card.Ink,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
			Size=UDim2.fromOffset(math.floor(c.size*.46),math.max(2,math.floor(c.size*.09))),Rotation=angle})
		corner(bar,UDim.new(.5,0))
	end
	return hit
end

function Card.ask(parent,o)
	o=o or {}
	local drawn,hit=o.drawn or 28,o.hit or 44
	local z=o.z or parent.ZIndex+10
	local pad=node("TextButton",parent,{Name=o.name or "InfoAsk",Text="",AutoButtonColor=false,BackgroundTransparency=1,
		Size=UDim2.fromOffset(hit,hit),ZIndex=z,Selectable=false,Active=true})
	pad:SetAttribute("AccessibleLabel",o.label or "?")
	local at=o.anchor or Vector2.new(.5,.5)
	local holder=frame(pad,"Disc",{AnchorPoint=at,Position=UDim2.fromScale(at.X,at.Y),Size=UDim2.fromOffset(drawn,drawn+3),ZIndex=z+1})
	local ledge=frame(holder,"Ledge",{BackgroundTransparency=0,BackgroundColor3=Card.KeyLedge,Position=UDim2.fromOffset(0,3),Size=UDim2.fromOffset(drawn,drawn),ZIndex=z+1})
	corner(ledge,UDim.new(.5,0))
	local face=frame(holder,"Face",{BackgroundTransparency=0,BackgroundColor3=WHITE,Size=UDim2.fromOffset(drawn,drawn),ZIndex=z+2})
	corner(face,UDim.new(.5,0));vgrad(face,WHITE,Card.KeyBottom)
	node("UIStroke",face,{Color=WHITE,Thickness=1,Transparency=0,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
	local mark=node("TextLabel",face,{Name="Mark",BackgroundTransparency=1,Text="?",AutoLocalize=false,TextColor3=Card.Ink,
		FontFace=sans(Enum.FontWeight.ExtraBold),TextSize=math.max(Card.Floor,math.floor(drawn*.62)),Size=UDim2.fromScale(1,1),ZIndex=z+3,Active=false})
	pad:SetAttribute("Mark",mark.Text)
	return pad
end

-- An egg's shells in a ViewportFrame (the hatch pane's meshes, EggPreview3D's templates): `texture` on both shells, the
-- core left out, the camera tilted `tilt` degrees. Nil while the templates are not in.
local Models=nil
local function eggViewport(parent,texture,tilt,z)
	local Preview=require(script.Parent.EggPreview3D)
	local parts=Preview.cloneTemplates()
	if not parts then return nil end
	Models=Models or require(Shared.EggModels)
	local vp=node("ViewportFrame",parent,{Name="Egg3D",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=z,
		Ambient=Color3.fromRGB(150,160,165),LightColor=WHITE,LightDirection=Vector3.new(.5,-.8,-.6)})
	local world=node("WorldModel",vp,{})
	local shells={}
	for key,part in pairs(parts)do
		if key=="Core"then part:Destroy()
		else
			local spec=Models.Egg[key]
			part.Anchored=true;part.CanCollide=false;part.CanQuery=false;part.CastShadow=false
			part.Size=spec.size;part.CFrame=CFrame.new(spec.center)
			part.Material=Enum.Material.SmoothPlastic;part.Reflectance=.08;part.TextureID=texture or ""
			part.Parent=world
			table.insert(shells,{part=part,base=part.CFrame})
		end
	end
	local camera=node("Camera",vp,{FieldOfView=20})
	camera.CFrame=CFrame.lookAt(Vector3.new(0,1.5,5.2),Vector3.new(0,.62,0))*CFrame.Angles(0,0,math.rad(tilt or 0))
	vp.CurrentCamera=camera
	return vp,camera,shells
end
-- Is `object` on screen: in an enabled ScreenGui with every GuiObject up the chain visible.
local function shownOnScreen(object)
	local at=object
	while at do
		if at:IsA("ScreenGui")or at:IsA("LayerCollector")then return at.Enabled end
		if at:IsA("GuiObject")and not at.Visible then return false end
		at=at.Parent
	end
	return false
end
-- The Bonus Egg's Z's: Card.Zzz.pool white "Z" labels with the old sticker's purple outline (TextLabel + UIStroke, no
-- image), size `size` px at scale 1. Returns the labels, hidden.
local function zLabels(subject,size,count)
	local labels={}
	local text=require(Shared.UICopy).get("info.nest.z")
	for i=1,count do
		local z=node("TextLabel",subject,{Name="Z"..i,BackgroundTransparency=1,Text=text,AutoLocalize=false,TextColor3=Card.ZColor.fill,
			FontFace=Kit.DisplayFace or sans(Enum.FontWeight.ExtraBold),TextSize=size,AnchorPoint=Vector2.new(.5,.5),
			Size=UDim2.fromOffset(size*2,size*2),ZIndex=subject.ZIndex+4,Active=false,Visible=false,Rotation=-8})
		node("UIScale",z,{Scale=1})
		node("UIStroke",z,{Name="Outline",Color=Card.ZColor.stroke,Thickness=math.max(2,math.floor(size*.1+.5)),
			ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual,LineJoinMode=Enum.LineJoinMode.Round})
		labels[i]=z
	end
	return labels
end
-- One Z placed from Card.zAt (nil hides the slot).
local function placeZ(label,z)
	if not z or z.alpha<=0 then if label.Visible then label.Visible=false end;return end
	label.Visible=true
	label.Position=UDim2.fromScale(z.x,z.y)
	label.UIScale.Scale=z.scale
	label.TextTransparency=1-z.alpha
	label.Outline.Transparency=1-z.alpha
end
-- The egg's slow wobble: the camera rocks ±4 degrees round its tilt (one looping tween; never per frame).
local function wobble(camera,tilt)
	local TweenService=game:GetService("TweenService")
	local base=camera.CFrame*CFrame.Angles(0,0,math.rad(-(tilt or 0)))
	camera.CFrame=base*CFrame.Angles(0,0,math.rad((tilt or 0)-4))
	TweenService:Create(camera,TweenInfo.new(1.6,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),
		{CFrame=base*CFrame.Angles(0,0,math.rad((tilt or 0)+4))}):Play()
end

-- The hero window (brief section 2): the light little world, its ground, gloss, bubbles and the subject.
local function buildHero(card,L,spec,p,reduced)
	local r=L.hero
	local hero=frame(card,"Hero",{BackgroundTransparency=0,BackgroundColor3=WHITE,Position=UDim2.fromOffset(r.x,r.y),Size=UDim2.fromOffset(r.w,r.h),
		ClipsDescendants=true})
	corner(hero,r.radius);vgrad(hero,p.eggTop,p.eggBottom)
	node("UIStroke",hero,{Color=WHITE,Thickness=1.5,Transparency=.30,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
	local h=spec.hero or {}
	if h.ground=="grass"then
		local strip=frame(hero,"Grass",{BackgroundTransparency=0,BackgroundColor3=WHITE,AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),Size=UDim2.fromScale(1,.22)})
		corner(strip,r.radius);vgrad(strip,Card.Grass[1],Card.Grass[2])
		local hill=frame(hero,"Hill",{BackgroundTransparency=0,BackgroundColor3=WHITE,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.79),
			Size=UDim2.fromScale(.86,.12)})
		corner(hill,UDim.new(.5,0));vgrad(hill,Card.Grass[1],Card.Grass[1]:Lerp(Card.Grass[2],.3))
	else
		local floor=frame(hero,"Floor",{BackgroundTransparency=.82,BackgroundColor3=BLACK,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.8),
			Size=UDim2.fromScale(.66,.1)})
		corner(floor,UDim.new(.5,0))
	end
	local gloss=frame(hero,"Gloss",{BackgroundTransparency=0,BackgroundColor3=WHITE,Position=UDim2.fromOffset(2,2),Size=UDim2.new(1,-4,.4,0)})
	corner(gloss,math.max(0,r.radius-2));vgrad(gloss,WHITE,WHITE,NumberSequence.new(.72,1))
	if not reduced then
		for i,b in ipairs({{8,.18,.2},{12,.82,.3},{18,.74,.12}})do
			local bubble=frame(hero,"Bubble"..i,{BackgroundTransparency=.88,BackgroundColor3=WHITE,AnchorPoint=Vector2.new(.5,.5),
				Position=UDim2.fromScale(b[2],b[3]),Size=UDim2.fromOffset(b[1],b[1])})
			corner(bubble,UDim.new(.5,0));node("UIStroke",bubble,{Color=WHITE,Thickness=1,Transparency=.5})
		end
	end
	-- the subject: 70% of the window's width, centred over a blob shadow
	local size=L.subject
	local shadow=frame(hero,"Shadow",{BackgroundTransparency=.8,BackgroundColor3=BLACK,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.76),
		Size=UDim2.fromOffset(math.floor(size*.5),math.floor(size*.1))})
	corner(shadow,UDim.new(.5,0))
	local subject=frame(hero,"Subject",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(size,size),ZIndex=hero.ZIndex+3})
	local scale=node("UIScale",subject,{Scale=1})
	local function disc(tint,icon)
		local d=L.icon
		local face=frame(subject,"IconDisc",{BackgroundTransparency=0,BackgroundColor3=tint,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.55),
			Size=UDim2.fromOffset(d,d)})
		corner(face,UDim.new(.5,0))
		node("UIStroke",face,{Color=WHITE,Thickness=1.5,Transparency=.3,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
		local arc=frame(face,"Gloss",{BackgroundTransparency=0,BackgroundColor3=WHITE,Position=UDim2.fromScale(.12,.06),Size=UDim2.fromScale(.76,.42)})
		corner(arc,UDim.new(.5,0));vgrad(arc,WHITE,WHITE,NumberSequence.new(.55,1))
		local glyph=Kit.icon(face,icon or "sparkle",math.floor(d*.56),"text")
		glyph.AnchorPoint=Vector2.new(.5,.5);glyph.Position=UDim2.fromScale(.5,.5);glyph.ZIndex=face.ZIndex+2
		if icon~="star"then Kit.tintIcon(glyph,function()return WHITE end)end
		return face
	end
	if h.kind=="icon"then
		disc(Kit.tintColor and Kit.tintColor(h.tint)or p.accent,h.icon)
	elseif h.kind=="egg"or h.kind=="nest"then
		Models=Models or require(Shared.EggModels)
		local texture=if h.kind=="nest"then h.texture else(Models.Types[h.shell or "toy"]or Models.Types.toy).colorMap
		local tilt=if h.kind=="egg"then 8 else 0
		-- the 2D stand-in until (or unless) the meshes are in: the nest's flat icon, or an egg disc in the egg's colour
		local fallback
		if h.kind=="nest"and h.chip then
			fallback=node("ImageLabel",subject,{Name="Flat",BackgroundTransparency=1,Image=h.chip,AnchorPoint=Vector2.new(.5,.5),
				Position=UDim2.fromScale(.5,.55),Size=UDim2.fromScale(.7,.7),ScaleType=Enum.ScaleType.Fit,ZIndex=subject.ZIndex+1})
		else
			local tint=if h.kind=="egg"then(Models.Types[h.shell or "toy"]or Models.Types.toy).bloom else p.accent
			fallback=disc(tint,"egg")
		end
		-- beta 54 note 2: the nest egg turns and bobs once its shells are in (Card.idle below)
		local shells=nil
		local function mount()
			if not subject.Parent then return end
			local vp,camera,parts=eggViewport(subject,texture,tilt,subject.ZIndex+2)
			if not vp then return end
			fallback.Visible=false
			if h.kind=="egg"and not reduced then wobble(camera,tilt)end
			if h.kind=="nest"then shells=parts end
		end
		local Preview=require(script.Parent.EggPreview3D)
		if Preview.loadState()=="ready"then mount()else Preview.loadTemplates(function(ok)if ok then mount()end end)end
		if h.kind=="nest"then
			local zs=zLabels(subject,math.max(Card.Floor,math.floor(size*.2)),if reduced then 1 else Card.Zzz.pool)
			subject:SetAttribute("Zzz",#zs)
			if reduced then
				placeZ(zs[1],Card.zzzStill())
			else
				local RunService=game:GetService("RunService")
				local idle
				idle=Card.idle({signal=RunService.Heartbeat,clock=os.clock,warm=Card.Zzz.every*1.5,
					alive=function()return subject.Parent~=nil and subject:IsDescendantOf(game)end,
					shown=function()return shownOnScreen(subject)end,
					pose=function(angle,bob)
						if not shells then return end
						local turn=CFrame.new(0,bob,0)*CFrame.Angles(0,angle,0)
						for _,s in ipairs(shells)do s.part.CFrame=turn*s.base end
					end,
					place=function(slot,z)if zs[slot]then placeZ(zs[slot],z)end end})
				subject:SetAttribute("Idle",true)
				subject.Destroying:Connect(function()idle.stop();subject:SetAttribute("Idle",false)end)
				return hero,subject,scale,idle
			end
		end
	end
	return hero,subject,scale,nil
end

-- The status pill (DECK-AERO pill: pillTop -> pill, or goodTop -> good when ready; 1 px white at .45, ink text).
local function buildPill(card,L,status,p)
	local r=L.pill
	local good=status.state=="good"
	local tab=frame(card,"Status",{BackgroundTransparency=0,BackgroundColor3=WHITE,Position=UDim2.fromOffset(r.x,r.y),Size=UDim2.fromOffset(r.maxW,r.h)})
	corner(tab,UDim.new(.5,0))
	vgrad(tab,if good then p.goodTop else p.pillTop,if good then p.good else p.pill)
	node("UIStroke",tab,{Color=WHITE,Thickness=1,Transparency=.45,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
	local label=line(tab,"Label",status.text,r.text,p.ink,sans(Enum.FontWeight.Bold),
		{Position=UDim2.fromOffset(10,0),Size=UDim2.new(1,-20,1,0),TextXAlignment=Enum.TextXAlignment.Center})
	local function fit()
		local w=Kit.measure and Kit.measure(label.Text,"Strong",r.text).X or r.maxW
		tab.Size=UDim2.fromOffset(math.clamp(w+22,r.h*2,r.maxW),r.h)
	end
	fit()
	tab:SetAttribute("Good",good)
	return tab,label,fit
end

-- Builds the card for `spec` in `root` (HowItWorks' overlay). cb = {close(reason), accept(), more()}.
-- Returns {card, primary, more, pill, label, fit}.
function Card.build(root,spec,cb)
	local UI=require(script.Parent.DeckGlassUI)
	local p=UI.palette()
	local size=root.AbsoluteSize
	local W,H=math.max(320,size.X),math.max(240,size.Y)
	local facts=spec.facts or {}
	local Lfirst=Card.layout(W,H,{facts=#facts,pill=spec.status~=nil and(spec.status.text or "")~="",tagLines=1,more=spec.more~=nil})
	-- the tagline takes two lines where it needs them (and the layout allows them)
	local tagW=Kit.measure and Kit.measure(spec.tagline or "","BodyMedium",Lfirst.tagline.size).X or 0
	local L=if spec.compact then Card.compactLayout(W,H)
		elseif tagW>Lfirst.tagline.w then Card.layout(W,H,{facts=#facts,pill=Lfirst.pill~=nil,tagLines=2,more=spec.more~=nil})else Lfirst
	if spec.compact then facts={}end
	local reduced=reducedNow()
	-- the holder carries the fit and pop scale, so the glass card's shadow sibling (DeckGlassUI) scales with the card
	local holder=node("Frame",root,{Name="InfoCard",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromOffset(math.floor(W/2),math.floor(L.top+L.h*L.scale/2)),
		Size=UDim2.fromOffset(L.w,L.h),BackgroundTransparency=1,BorderSizePixel=0,Active=false,ZIndex=20})
	holder:SetAttribute("BlocksWorld",true)
	holder:SetAttribute("InfoId",spec.id);holder:SetAttribute("Layout",L.class);holder:SetAttribute("Facts",#facts)
	local fit=node("UIScale",holder,{Name="Fit",Scale=L.scale})
	local card=node("Frame",holder,{Name="Card",Size=UDim2.fromScale(1,1),BackgroundColor3=WHITE,BorderSizePixel=0,Active=true,ZIndex=21})
	UI.card(card,{radius=L.radius})
	if L.compact then
		local rim=frame(card,"InkRim",{Size=UDim2.fromScale(1,1),ZIndex=card.ZIndex+8})
		corner(rim,L.radius)
		node("UIStroke",rim,{Color=Card.CompactInk,Thickness=2,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
	end
	local _,subject,subjectScale,idle=buildHero(card,L,spec,p,reduced)
	-- the words
	local pill,pillLabel,pillFit=nil,nil,nil
	if L.pill then pill,pillLabel,pillFit=buildPill(card,L,spec.status,p)end
	line(card,"Title",spec.title,L.title.size,WHITE,Kit.DisplayFace or sans(Enum.FontWeight.Bold),
		{Position=UDim2.fromOffset(L.title.x,L.title.y),Size=UDim2.fromOffset(L.title.w,L.title.h)})
	line(card,"Tagline",spec.tagline,L.tagline.size,if L.compact then Card.CompactLine else p.soft,sans(Enum.FontWeight.Medium),
		{Position=UDim2.fromOffset(L.tagline.x,L.tagline.y),Size=UDim2.fromOffset(L.tagline.w,L.tagline.h),TextWrapped=L.tagline.lines>1,
			TextYAlignment=Enum.TextYAlignment.Top})
	local rows={}
	for i,f in ipairs(facts)do
		local r=L.facts[i];if not r then break end
		local row=frame(card,"Fact"..i,{BackgroundTransparency=.35,BackgroundColor3=p.track,Position=UDim2.fromOffset(r.x,r.y),Size=UDim2.fromOffset(r.w,r.h)})
		corner(row,12)
		node("UIStroke",row,{Color=WHITE,Thickness=1,Transparency=.82,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
		local d=L.disc
		local disc=frame(row,"Disc",{BackgroundTransparency=0,BackgroundColor3=WHITE,Position=UDim2.fromOffset(math.floor((r.h-d)/2),math.floor((r.h-d)/2)),
			Size=UDim2.fromOffset(d,d)})
		corner(disc,UDim.new(.5,0));vgrad(disc,p.accent,WHITE)
		local icon=Kit.icon(disc,f.icon or "sparkle",math.floor(d*.66),"ink")
		icon.AnchorPoint=Vector2.new(.5,.5);icon.Position=UDim2.fromScale(.5,.5);icon.ZIndex=disc.ZIndex+1
		if f.icon~="star"then Kit.tintIcon(icon,function()return Card.Ink end)end
		local tx=math.floor((r.h-d)/2)*2+d
		line(row,"Text",f.text,L.factText,WHITE,sans(Enum.FontWeight.Bold),{Position=UDim2.fromOffset(tx,0),Size=UDim2.new(1,-tx-10,1,0)})
		row:SetAttribute("Icon",f.icon)
		rows[i]=row
	end
	-- the keys
	local gamepad=string.match(game:GetService("UserInputService"):GetLastInputType().Name,"^Gamepad")~=nil
	local primary=spec.primary or {}
	local key=Kit.button(card,"Primary",{variant="primary",text=primary.text or "",glyph=if gamepad then "A"else nil,
		size=Vector2.new(L.key.w,L.key.h),textSize=L.key.text})
	key.Position=UDim2.fromOffset(L.key.x,L.key.y);key.ZIndex=card.ZIndex+4
	key:SetAttribute("Action",primary.action)
	if primary.off then Kit.setEnabled(key,false)end
	key.Activated:Connect(function()cb.accept()end)
	local moreKey=nil
	if L.more and spec.more then
		moreKey=Kit.button(card,"More",{variant="secondary",text=spec.more.text,glyph=if gamepad then "Y"else nil,size=Vector2.new(L.more.w,L.more.h),
			textSize=math.max(Card.Floor,L.more.text-2),compact=true,selectable=true})
		moreKey.Position=UDim2.fromOffset(L.more.x,L.more.y);moreKey.ZIndex=card.ZIndex+4
		moreKey.Activated:Connect(function()cb.more()end)
	end
	-- the close x: a light glass disc (white -> #DDEBFA, ink x, 1 px white rim) on a 44 px pad
	local hit=Card.closeX(card,L.close,card.ZIndex+6,if L.compact then Card.CompactClose else nil)
	hit.Activated:Connect(function()cb.close("close")end)
	-- motion (brief section 2): none at all under Reduced Motion or a stepped-down budget
	if not reduced then
		local TweenService=game:GetService("TweenService")
		-- the card's pop rides the fit scale: .92 of it, back to it
		fit.Scale=L.scale*.92
		TweenService:Create(fit,TweenInfo.new(.22,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=L.scale}):Play()
		subjectScale.Scale=.8
		task.delay(.08,function()
			if subjectScale.Parent then TweenService:Create(subjectScale,TweenInfo.new(.2,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()end
		end)
		for i,row in ipairs(rows)do
			local goal=row.Position
			row.Position=goal+UDim2.fromOffset(0,8)
			task.delay(.04*i,function()
				if row.Parent then TweenService:Create(row,TweenInfo.new(.18,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Position=goal}):Play()end
			end)
		end
		task.delay(.3,function()if card.Parent then pcall(UI.sweep,card)end end)
	end
	holder:SetAttribute("Subject",subject.Name)
	return{panel=holder,card=card,primary=key,more=moreKey,pill=pill,label=pillLabel,fit=pillFit,layout=L,idle=idle}
end

-- Opens `spec` (InfoCards) in HowItWorks' overlay. options: run(action) for the primary's "go" / "hatch" (after the
-- card closes), more(set) (default: HowItWorks.open(set)), refresh() -> spec or nil (asked once a second; nil closes),
-- onClosed(id, reason). True when it shows.
function Card.open(spec,options)
	if type(spec)~="table"then return false end
	return require(script.Parent.HowItWorks).openInfo(spec,options or {})
end
function Card.isOpen()
	local ok,open=pcall(function()return require(script.Parent.HowItWorks).infoId()~=nil end)
	return ok and open==true
end
return Card
