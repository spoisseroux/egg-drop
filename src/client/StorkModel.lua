-- Onboarding v2 step 2 (ONBOARDING-V2.md; Spencer: "the animation of the bear being dropped by a stork, in front of
-- us"): our own stork, its knotted blanket bundle and the Companion Egg in the world. Built from parts in code (no
-- assets), client-only, every part anchored and out of the physics (no collide, query or touch). Matte: SmoothPlastic
-- with no shine, the blanket Fabric.
--   stork: white ball body and head, dark wing tips, a long orange wedge beak in two halves (it clacks), thin orange
--   legs, two black eyes with a white glint, a small blue delivery cap with a gold band. About 4 studs tall, 7 across
--   the wings. The bundle: a pale blue cloth with pale dots, its folds gathered into a knot the beak holds (no strap),
--   the egg's top showing at the front; on the ground it opens flat under the egg, then disintegrates (beta 61 row 22)
--   so only the egg is left on the ground.
-- Poses are pure CFrame maths on a root (the stork's feet point, facing its LookVector); the story drives them.
local V2=require(script.Parent.OnboardV2)
local S=V2.Stork
local Stork={};Stork.__index=Stork

local function part(parent,name,props,mesh)
	local p=Instance.new("Part")
	p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=true
	p.Material=Enum.Material.SmoothPlastic;p.Reflectance=0;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
	for k,v in pairs(props or {})do p[k]=v end
	if mesh then
		local m=Instance.new("SpecialMesh");m.MeshType=Enum.MeshType.Sphere;m.Scale=mesh;m.Parent=p
		p.Size=Vector3.new(1,1,1)
	end
	p.Parent=parent
	return p
end
local function wedge(parent,name,size,color)
	local w=Instance.new("WedgePart")
	w.Name=name;w.Anchored=true;w.CanCollide=false;w.CanQuery=false;w.CanTouch=false;w.CastShadow=true
	w.Material=Enum.Material.SmoothPlastic;w.Reflectance=0;w.Size=size;w.Color=color;w.Parent=parent
	return w
end
local function cylinder(parent,name,length,diameter,color)
	-- A cylinder's axis is its X: the pose turns it to stand up.
	return part(parent,name,{Shape=Enum.PartType.Cylinder,Size=Vector3.new(length,diameter,diameter),Color=color})
end

-- ── The stork ────────────────────────────────────────────────────────────────────────────────────────────────────────
-- Fixed pieces: {part, offset from the root}. The wings, the lower beak, the legs and the head (the nod) are posed apart.
function Stork.new(parent)
	local model=Instance.new("Model");model.Name="OnboardStork"
	local self=setmetatable({model=model,fixed={},alpha=0},Stork)
	local white,dark,orange=S.body,S.tips,S.beak
	local function fixed(p,offset)table.insert(self.fixed,{part=p,offset=offset});return p end
	fixed(part(model,"Body",{Color=white},Vector3.new(1.6,1.5,2.5)),CFrame.new(0,2.2,0))
	fixed(part(model,"Tail",{Color=dark},Vector3.new(1.0,.35,.9)),CFrame.new(0,2.35,1.3)*CFrame.Angles(math.rad(-12),0,0))
	fixed(part(model,"Neck1",{Color=white},Vector3.new(.62,.62,.62)),CFrame.new(0,2.85,-.95))
	fixed(part(model,"Neck2",{Color=white},Vector3.new(.55,.55,.55)),CFrame.new(0,3.2,-1.1))
	-- The head group turns about the neck top for the nod.
	self.head={}
	local function head(p,offset)table.insert(self.head,{part=p,offset=offset});return p end
	head(part(model,"Head",{Color=white},Vector3.new(.95,.9,1.0)),CFrame.new(0,.25,-.1))
	for side=-1,1,2 do
		head(part(model,"Eye",{Color=Color3.fromRGB(20,20,24)},Vector3.new(.17,.19,.12)),CFrame.new(side*.36,.36,-.42))
		head(part(model,"Glint",{Color=Color3.new(1,1,1)},Vector3.new(.06,.06,.04)),CFrame.new(side*.34,.41,-.48))
	end
	head(cylinder(model,"Cap",.28,.78,S.cap),CFrame.new(0,.74,-.05)*CFrame.Angles(0,0,math.rad(90)))
	head(cylinder(model,"CapBand",.09,.81,S.band),CFrame.new(0,.63,-.05)*CFrame.Angles(0,0,math.rad(90)))
	head(part(model,"CapBrim",{Color=S.cap,Size=Vector3.new(.5,.06,.32)}),CFrame.new(0,.6,-.48))
	-- The beak: an upper half and a lower half that opens for the clack. A wedge's thin end is its front (-Z).
	head(wedge(model,"BeakUpper",Vector3.new(.3,.18,1.45),orange),CFrame.new(0,.2,-1.12))
	self.lowerBeak=wedge(model,"BeakLower",Vector3.new(.26,.13,1.3),orange)
	-- The wings: hinged at the shoulders; each an inner white feather plane and a dark tip.
	self.wings={}
	for side=-1,1,2 do
		local inner=part(model,"Wing",{Color=white},Vector3.new(2.0,.18,1.3))
		local tip=part(model,"WingTip",{Color=dark},Vector3.new(1.4,.14,1.0))
		table.insert(self.wings,{side=side,inner=inner,tip=tip})
	end
	-- The legs and feet.
	self.legs={}
	for side=-1,1,2 do
		local leg=cylinder(model,"Leg",1.6,.12,orange)
		local foot=wedge(model,"Foot",Vector3.new(.3,.08,.42),orange)
		table.insert(self.legs,{side=side,leg=leg,foot=foot})
	end
	model.Parent=parent
	self:setAlpha(0)
	return self
end
-- Where the beak tip is from the root (the bundle's knot hangs here), for a level head; V2.beakTip(nod) for a bowed one.
Stork.BeakTip=V2.Route.beak -- (OnboardV2: the route and the landing plan the hover from it)
-- o: {flap (deg), nod (deg), clack (0 shut .. 1 open), legs (0 trailing .. 1 standing), fold (0 spread .. 1 folded)}
function Stork:pose(root,o)
	o=o or {}
	for _,entry in ipairs(self.fixed)do entry.part.CFrame=root*entry.offset end
	local neck=root*CFrame.new(0,3.3,-1.2)*CFrame.Angles(math.rad(-(o.nod or 0)),0,0)
	for _,entry in ipairs(self.head)do entry.part.CFrame=neck*entry.offset end
	self.lowerBeak.CFrame=neck*CFrame.new(0,.08,-.25)*CFrame.Angles(math.rad(-14*(o.clack or 0)),0,0)*CFrame.new(0,0,-.75)*CFrame.Angles(0,0,math.pi)
	local flap=math.rad(o.flap or 0)
	local fold=math.clamp(o.fold or 0,0,1)
	for _,w in ipairs(self.wings)do
		local shoulder=root*CFrame.new(w.side*.7,2.6,-.15)
		-- spread: out to the side, flapping about the body's long axis; folded: tucked along the body
		local spread=CFrame.Angles(0,0,w.side*flap)*CFrame.Angles(0,w.side*math.rad(-70*fold),0)
		w.inner.CFrame=shoulder*spread*CFrame.new(w.side*(1.0-.3*fold),0,0)
		w.tip.CFrame=shoulder*spread*CFrame.new(w.side*(2.4-.9*fold),-.02,.12)
		if fold>.5 then w.inner.CFrame*=CFrame.new(0,-.1,.2)end
	end
	local stand=math.clamp(o.legs or 0,0,1)
	for _,l in ipairs(self.legs)do
		local hip=root*CFrame.new(l.side*.35,1.6,.1)*CFrame.Angles(math.rad(-75*(1-stand)),0,0)
		l.leg.CFrame=hip*CFrame.new(0,-.8,0)*CFrame.Angles(0,0,math.rad(90))
		l.foot.CFrame=hip*CFrame.new(0,-1.58,-.12)
	end
end
-- 0 shown .. 1 gone (every part, the glint too).
function Stork:setAlpha(a)
	self.alpha=a
	for _,p in ipairs(self.model:GetDescendants())do if p:IsA("BasePart")then p.Transparency=a end end
end
function Stork:destroy()self.model:Destroy()end

-- ── The egg (the real Companion Egg shells when they are loaded, else a parts stand-in) ──────────────────────────────
local Egg={};Egg.__index=Egg
Stork.Egg=Egg
Egg.Scale=1.25 -- the 1.3-stud model egg, about 1.6 studs tall in the garden
function Egg.new(parent)
	local model=Instance.new("Model");model.Name="OnboardEgg"
	local self=setmetatable({model=model,parts={},scale=Egg.Scale,S=Vector3.new(1,1,1)},Egg)
	local ok=pcall(function()
		local Preview=require(script.Parent.EggPreview3D)
		local copies=Preview.cloneTemplates()
		if not copies then error("not loaded")end
		local Models=require(game:GetService("ReplicatedStorage").Shared.EggModels)
		local t=Models.Types.companion
		-- Beta (36): until it opens, the egg wears the map with no zig-zag (V2.closedMap; the old one until uploaded)
		self.openMap=t.colorMap
		local closed=V2.closedMap()or t.colorMap
		for key,p in pairs(copies)do
			p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=true
			-- Fable (AERO-JUICE 4): the Neon core never shows through before the pop
			if key=="Core"then p.Material=Enum.Material.Neon;p.Color=t.core;p.Transparency=1
			-- Fable B37 1b: a cream base, so a frame before the texture is in is never grey
			else p.Material=Enum.Material.SmoothPlastic;p.TextureID=closed;p.Reflectance=0;p.Color=V2.Deck.base end
			p.Size=Models.Egg[key].size*self.scale
			p.Parent=model
			self.parts[key]={part=p,center=Models.Egg[key].center*self.scale,size=Models.Egg[key].size*self.scale}
		end
		self.pivot=Models.Egg.spinPivot*self.scale
		self.meshes=true
	end)
	if not ok then
		-- The stand-in: a cream ovoid with blue spots and a lime band (the reveal egg's look), its top a cap that flies.
		for _,child in ipairs(model:GetChildren())do child:Destroy()end
		table.clear(self.parts)
		local cream,spot,band=Color3.fromHex("#FFF0D2"),Color3.fromHex("#3E5BE0"),Color3.fromHex("#A6D53A")
		local f=self.scale
		local bottom=part(model,"BottomShell",{Color=cream},Vector3.new(1.0,1.0,1.0)*f)
		local top=part(model,"TopShell",{Color=cream},Vector3.new(.9,.75,.9)*f)
		local stripe=part(model,"Band",{Color=band},Vector3.new(1.02,.14,1.02)*f)
		self.parts.BottomShell={part=bottom,center=Vector3.new(0,.5,0)*f}
		self.parts.TopShell={part=top,center=Vector3.new(0,.98,0)*f}
		self.parts.Band={part=stripe,center=Vector3.new(0,.32,0)*f}
		for i,p in ipairs({{.35,.55,.3},{-.3,.75,.32},{.05,.45,-.42}})do
			local dot=part(model,"Spot",{Color=spot},Vector3.new(.16,.16,.08)*f)
			self.parts["Spot"..i]={part=dot,center=Vector3.new(p[1],p[2],p[3])*f,face=true}
		end
		self.pivot=Vector3.new(0,.55,0)*f
	end
	model.Parent=parent
	return self
end
-- The pop (beta 36: "the zigzag ... should only appear once it's opening"): the shells take the map with the zig-zag
-- as they split along the meshes' own seam. Once.
function Egg:open()
	if self.opened then return end
	self.opened=true
	if self.openMap then
		for key,entry in pairs(self.parts)do if key~="Core"then entry.part.TextureID=self.openMap end end
	end
end
-- base: the egg's ground point and facing. rock (deg, about its own forward axis), swell (1 = rest; a number, or a
-- Vector3 of x, y, z scales for the anticipation dip and the flex), top: {up (studs), tip (deg), fade (0..1)}, fade:
-- the whole egg (0..1). The pose's frame and scale are kept for the 3D cracks (Egg:surface).
function Egg:pose(base,rock,swell,top,fade)
	local S=if typeof(swell)=="Vector3"then swell else Vector3.new(1,1,1)*(swell or 1)
	local turn=CFrame.new(self.pivot)*CFrame.Angles(0,0,math.rad(rock or 0))*CFrame.new(-self.pivot)
	self.frame,self.S=base*turn,S
	local sizeKey=S.X*1000+S.Y
	local resize=self.sizeKey~=sizeKey
	self.sizeKey=sizeKey
	for key,entry in pairs(self.parts)do
		local c=entry.center*S
		local cf=base*turn*CFrame.new(c)
		if key=="TopShell"and top then
			cf=base*CFrame.new(0,top.up or 0,0)*turn*CFrame.new(c)*CFrame.Angles(math.rad(-(top.tip or 0)),0,0)
		end
		if entry.face then cf=CFrame.lookAt(cf.Position,cf.Position+(cf.Position-(base*turn).Position)*Vector3.new(1,0,1))end
		entry.part.CFrame=cf
		if resize and entry.size then entry.part.Size=entry.size*S end
		local a=fade or 0
		if key=="TopShell"and top then a=math.max(a,top.fade or 0)end
		if key~="Core"then entry.part.Transparency=a end
	end
end
-- A point on the shell (EggCrackPaths egg units) and its normal, in the world, for the last pose.
function Egg:surface(point,normal,lift)
	local frame=self.frame or CFrame.new()
	local S=self.S or Vector3.new(1,1,1)
	local at=point*self.scale*S+normal*(lift or 0)
	return frame*at,frame:VectorToWorldSpace(normal)
end
-- The top of the egg (world), the egg's height (studs).
function Egg:height()return 1.3*self.scale end
function Egg:destroy()self.model:Destroy()end

-- ── The blanket: a tied cloth bundle held in the beak, or open flat on the ground ────────────────────────────────────
-- Spencer (beta 48): the knot's two ears read as "bunny ears"; (beta 49) with them hidden, the strap from the beak read
-- as "a rope coming out the top of the egg" (the egg stood taller than the box bundle, so the strap met bare shell).
-- The bundle now (Fable, beta 50), 18 parts with the open blanket and its dots, all Fabric but the dots:
--   a round pouch (the egg's top third stands out of its mouth, facing the player), three soft folds of cloth rising
--   from the pouch's back and sides over the egg to one gathered neck, a knot round the beak tip, and three short
--   tufts: two tie ends drooping out and down, one nub. No strap: the stork itself brings the bundle to the ground
--   (V2.setDown), and the whole bundle swings from the beak as one (sway).
-- The hang frame: the origin is the grip (the beak tip), +Y up, -Z the open front (toward the player).
local Blanket={};Blanket.__index=Blanket
Stork.Blanket=Blanket
Blanket.Dots=table.freeze({{0,1},{.7,.55},{-.7,.55},{.45,-.2},{-.45,-.2},{0,-.6},{.85,0},{-.85,0}})
local H=V2.Bundle
Blanket.Hang=table.freeze({
	pouch=table.freeze({size=Vector3.new(1.8,1.3,1.8),at=Vector3.new(0,-(H.hang-.65),0)}),
	gather=table.freeze({size=Vector3.new(.46,.42,.46),at=Vector3.new(0,-.33,0)}),
	knot=table.freeze({size=Vector3.new(.52,.44,.5),at=Vector3.new(0,-.02,0)}),
	-- the folds: azimuth from the front (deg, 90 = the bundle's right), width; each leans from the pouch to the neck
	folds=table.freeze({{az=180,width=1.05},{az=115,width=.85},{az=-115,width=.85}}),
	foldFoot=table.freeze({r=.78,y=-1.2}),foldTop=table.freeze({r=.16,y=-.3}),foldThick=.22,foldOver=1.28,foldAt=.45,
	-- the tufts: roll (deg, about the front axis), pitch (deg, + toward the front), out (studs from the knot), size
	tufts=table.freeze({
		{roll=115,pitch=0,out=.3,size=Vector3.new(.2,.44,.18)},
		{roll=-115,pitch=0,out=.3,size=Vector3.new(.2,.44,.18)},
		{roll=0,pitch=35,out=.26,size=Vector3.new(.22,.3,.2)},
	}),
	-- the dots round the pouch: {azimuth, elevation} (deg)
	dots=table.freeze({{0,12},{45,-25},{-45,-25},{90,12},{-90,12},{135,-25},{-135,-25},{180,12}}),
	dotSize=.24,flatDot=.19,center=-1.3,
})
-- options: {reduced = function () -> boolean} (Reduced Motion, read when the cloth starts to dissolve).
function Blanket.new(parent,options)
	local model=Instance.new("Model");model.Name="OnboardBlanket"
	local self=setmetatable({model=model,dots={},folds={},tufts={},tie={},reduced=options and options.reduced},Blanket)
	local L=Blanket.Hang
	local function cloth(name,size,color)
		-- Studio check (beta 50): Fabric on the SpecialMesh spheres renders dark navy and knitted; SmoothPlastic keeps
		-- the pale blue soft cloth look (the flat blanket on the ground stays Fabric).
		return part(model,name,{Color=color or S.blanket,Material=Enum.Material.SmoothPlastic},size)
	end
	self.bag=cloth("Bundle",L.pouch.size)
	self.bagMesh=self.bag:FindFirstChildOfClass("SpecialMesh")
	self.gather=cloth("Gather",L.gather.size)
	self.knot=cloth("Knot",L.knot.size)
	table.insert(self.tie,self.gather);table.insert(self.tie,self.knot)
	for i=1,#L.folds do
		local fold=cloth("Fold",Vector3.new(1,1,1))
		self.folds[i]={part=fold,mesh=fold:FindFirstChildOfClass("SpecialMesh")}
		table.insert(self.tie,fold)
	end
	-- the tie ends a shade paler (the cloth's other side), so the tie reads against the folds
	local pale=S.blanket:Lerp(Color3.new(1,1,1),.22)
	for i,t in ipairs(L.tufts)do self.tufts[i]=cloth("Tuft",t.size,pale);table.insert(self.tie,self.tufts[i])end
	-- Fable B37 section 3: the open blanket 78% as wide and half as thick; the dots pale blue and smooth (in Fabric
	-- white they read as grey pebbles)
	local B=V2.Blanket
	self.flat=cylinder(model,"OpenBlanket",B.thick,B.radius*2,S.blanket)
	self.flat.Material=Enum.Material.Fabric
	for i=1,#Blanket.Dots do
		local dot=cylinder(model,"Dot",.02,L.flatDot,B.dots)
		dot.Material=Enum.Material.SmoothPlastic
		self.dots[i]=dot
	end
	model.Parent=parent
	return self
end
-- Pure: where every hanging piece is. grip: the beak tip (world); facing: the bundle's yaw (its front, -Z, toward the
-- player); sway: degrees the bundle swings about the grip, side to side. Returns {frame, pouch, gather, knot (CFrames),
-- folds = {{cf, size}}, tufts = {cf}, dots = {cf}, center (world, the camera's look), seat (the egg's base CFrame)}.
function Blanket.layout(grip,facing,sway)
	local L=Blanket.Hang
	local frame=CFrame.new(grip)*(facing or CFrame.new()).Rotation*CFrame.Angles(0,0,math.rad(sway or 0))
	local out={frame=frame,folds={},tufts={},dots={}}
	out.pouch=frame*CFrame.new(L.pouch.at)
	out.gather=frame*CFrame.new(L.gather.at)
	out.knot=frame*CFrame.new(L.knot.at)
	for i,f in ipairs(L.folds)do
		local a=math.rad(f.az)
		local dir,across=Vector3.new(math.sin(a),0,-math.cos(a)),Vector3.new(math.cos(a),0,math.sin(a))
		local foot=dir*L.foldFoot.r+Vector3.new(0,L.foldFoot.y,0)
		local top=dir*L.foldTop.r+Vector3.new(0,L.foldTop.y,0)
		local up=(top-foot).Unit
		out.folds[i]={cf=frame*CFrame.fromMatrix(foot+(top-foot)*L.foldAt,across,up,across:Cross(up)),
			size=Vector3.new(f.width,(top-foot).Magnitude*L.foldOver,L.foldThick)}
	end
	for i,t in ipairs(L.tufts)do
		out.tufts[i]=frame*CFrame.new(L.knot.at)*CFrame.Angles(math.rad(-t.pitch),0,math.rad(t.roll))*CFrame.new(0,t.out,0)
	end
	local r=L.pouch.size/2
	for i,d in ipairs(L.dots)do
		local az,el=math.rad(d[1]),math.rad(d[2])
		local on=Vector3.new(r.X*math.cos(el)*math.sin(az),r.Y*math.sin(el),-r.Z*math.cos(el)*math.cos(az))
		local normal=Vector3.new(on.X/(r.X*r.X),on.Y/(r.Y*r.Y),on.Z/(r.Z*r.Z)).Unit
		local at=L.pouch.at+on+normal*.012
		out.dots[i]=frame*(CFrame.lookAt(at,at+normal)*CFrame.Angles(0,math.rad(90),0))
	end
	out.center=frame*Vector3.new(0,L.center,0)
	out.seat=frame*CFrame.new(0,-(H.hang-H.seat),0)
	return out
end
-- Hanging from the beak: grip = the beak tip (world), sway in degrees. Returns the bundle's centre and the egg's base
-- CFrame (the egg sits in the pouch with its top third showing, and swings with it).
function Blanket:hang(grip,facing,sway)
	local L=Blanket.Hang
	local at=Blanket.layout(grip,facing,sway)
	self.hung=true
	self.flat.Transparency=1
	self.bag.Transparency=0;self.bag.CFrame=at.pouch
	if self.bagMesh then self.bagMesh.Scale=L.pouch.size end
	self.gather.CFrame=at.gather;self.knot.CFrame=at.knot
	for i,fold in ipairs(self.folds)do
		local f=at.folds[i]
		if fold.mesh then fold.mesh.Scale=f.size end
		fold.part.CFrame=f.cf
	end
	for i,tuft in ipairs(self.tufts)do tuft.CFrame=at.tufts[i]end
	for _,p in ipairs(self.tie)do p.Transparency=0 end
	for i,dot in ipairs(self.dots)do
		dot.Size=Vector3.new(.02,L.dotSize,L.dotSize)
		dot.CFrame=at.dots[i]
		dot.Transparency=0
	end
	return at.center,at.seat
end
-- Open flat on the ground at `ground` (world point); u: 0 (still the bundle shape) .. 1 (flat). The tie lets go first
-- (gone by a third of the way), the pouch sinks and spreads as it fades, the flat blanket grows under the egg.
-- At u = 1 the open cloth starts to disintegrate (Blanket:dissolve); from then on open does nothing.
function Blanket:open(ground,u,facing)
	if self.dissolving then return end
	u=math.clamp(u or 1,0,1)
	local L=Blanket.Hang
	local yaw=(facing or CFrame.new()).Rotation
	local tie=if self.hung then math.clamp(u*3,0,1)else 1
	for _,p in ipairs(self.tie)do p.Transparency=tie end
	local squash=1-.8*u
	self.bag.Transparency=if u>=1 then 1 else u
	if self.bagMesh then self.bagMesh.Scale=L.pouch.size*Vector3.new(1+.15*u,squash,1+.15*u)end
	self.bag.CFrame=CFrame.new(ground+Vector3.new(0,L.pouch.size.Y/2*squash,0))*yaw
	-- Beta (63) row 7 (Spencer: "remove the fabric falling onto the ground in a circle when the pelican drops the egg, just
	-- dissolve the cloth around the egg without the circle appearing below the egg"): the flat cloth and its dots never
	-- show; the pouch round the egg sinks, fades and breaks into flecks.
	self.flat.Transparency=1
	local B=V2.Blanket
	local r=B.radius*(.4+.6*u)
	self.flat.Size=Vector3.new(B.thick,r*2,r*2)
	self.flat.CFrame=CFrame.new(ground+Vector3.new(0,B.thick/2,0))*yaw*CFrame.Angles(0,0,math.rad(90))
	for i,dot in ipairs(self.dots)do
		local d=Blanket.Dots[i]
		local at=ground+yaw*Vector3.new(d[1]*r*.7,B.thick+.011,d[2]*r*.6)
		dot.Size=Vector3.new(.02,L.flatDot,L.flatDot)
		dot.CFrame=CFrame.new(at)*yaw*CFrame.Angles(0,0,math.rad(90))
		dot.Transparency=1
	end
	if u>=1 then self:dissolve(ground,facing)end
end
-- Pure: fleck i of n at progress p (0..1) of the dissolve. Returns its offset from the landing in the cloth's yaw frame
-- (it starts on the open cloth and scatters out and up, then falls back a little), its size, Transparency and spin
-- (radians). Spread evenly round the cloth, each a little different in reach and lift.
function Blanket.fleck(i,n,p)
	local D,B=V2.BlanketDissolve,V2.Blanket
	p=math.clamp(p or 0,0,1)
	local a=(i-1)/n*2*math.pi+(i%2)*.35
	local reach=B.radius*(.3+.5*((i*7)%5)/4)
	local lift=.6+.4*((i*3)%4)/3
	local out=1-(1-p)*(1-p)
	local dir=Vector3.new(math.cos(a),0,math.sin(a))
	local y=B.thick+.04+D.rise*lift*out-D.drop*p*p
	return dir*(reach+D.spread*out)+Vector3.new(0,y,0),D.fleck*(1-.6*p),math.min(1,.15+.85*p),p*(2+i%3)*math.pi
end
-- Beta 61 row 22: the open cloth disintegrates and is gone, leaving the egg on the ground (its pose is the story's,
-- untouched). Runs itself (Heartbeat) so a skip or the crack starting does not stop it; destroys the blanket when done,
-- or as soon as its folder is gone.
function Blanket:dissolve(ground,facing)
	if self.dissolving then return end
	self.dissolving=true
	local reduced=self.reduced~=nil and self.reduced()==true
	local L,B,D=Blanket.Hang,V2.Blanket,V2.BlanketDissolve
	local yaw=(facing or CFrame.new()).Rotation
	self.bag.Transparency=1
	for _,p in ipairs(self.tie)do p.Transparency=1 end
	local flecks={}
	if not reduced then
		for i=1,D.flecks do
			flecks[i]=part(self.model,"Fleck",{Color=if i%3==0 then B.dots else S.blanket,CastShadow=false,
				Size=Vector3.new(D.fleck,D.fleck*.4,D.fleck)})
		end
	end
	local start=os.clock()
	local function step()
		local alpha,scale,p,done=V2.blanketDissolve(os.clock()-start,reduced)
		local r=B.radius*scale
		self.flat.Size=Vector3.new(B.thick,r*2,r*2)
		self.flat.CFrame=CFrame.new(ground+Vector3.new(0,B.thick/2,0))*yaw*CFrame.Angles(0,0,math.rad(90))
		self.flat.Transparency=1 -- beta 63 row 7: no circle on the ground
		for i,dot in ipairs(self.dots)do
			local d=Blanket.Dots[i]
			local at=ground+yaw*Vector3.new(d[1]*r*.7,B.thick+.011,d[2]*r*.6)
			dot.Size=Vector3.new(.02,L.flatDot*scale,L.flatDot*scale)
			dot.CFrame=CFrame.new(at)*yaw*CFrame.Angles(0,0,math.rad(90))
			dot.Transparency=1
		end
		for i,f in ipairs(flecks)do
			local off,size,fade,spin=Blanket.fleck(i,#flecks,p)
			f.Size=Vector3.new(size,size*.4,size)
			f.CFrame=CFrame.new(ground+yaw*off)*yaw*CFrame.Angles(spin,spin*.6,spin*.3)
			f.Transparency=fade
		end
		return done
	end
	step()
	self.link=game:GetService("RunService").Heartbeat:Connect(function()
		if self.model.Parent==nil or step()then self:destroy()end
	end)
end
function Blanket:setAlpha(a)
	for _,p in ipairs(self.model:GetDescendants())do if p:IsA("BasePart")then p.Transparency=math.max(p.Transparency,a)end end
end
function Blanket:destroy()
	if self.link then self.link:Disconnect();self.link=nil end
	self.model:Destroy()
end
return Stork
