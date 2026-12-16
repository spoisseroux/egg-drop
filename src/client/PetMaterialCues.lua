-- Beta 61 row 10 ("the materials besides jelly dont look different enough / we need some more materials"; Fable,
-- qa-2026-11-30-beta61/LOOK-MATERIALS.md): a second cue with a shape for every finish, from parts only. The roughness
-- maps alone (82, 64, 36 of 255) all read "fairly shiny" at phone size, and no new map can be authored at runtime.
--
--   Matte    Reflectance 0, body glow x .5, colour 6% darker and 8% less saturated: a chalky soft toy
--   Satin    Reflectance .03, a soft rim: a shell 1.03x the Body and Head, their colour lightened 30%, transparency .9
--   Glossy   Reflectance .12, a hard white catchlight on the head and the tummy, 14% of the head's width
--   Glitter  the Matte cues plus sparkles on the body (a ParticleEmitter in the world: rate 6, lifetime .5, LightEmission
--            1, locked to the part; a viewport draws no particles, so a preview twinkles eight dots instead). Reduced
--            Motion: the dots, still.
--   Pearl    the Glossy cues, the tint drifting +-12 degrees of hue over 6 s. Reduced Motion: the middle hue, held.
--   Velvet   no glow, a bright rim (lightened 25%, Fabric on the shell), so the centre reads darker
--
-- Beta (62) row 2 (Spencer: "Can we build metallic and frosted? Is it possible with all the colors etc?"; Fable,
-- qa-2026-11-30-beta62/LOOK-MATERIALS-BLUSH.md). Both read on every colour because each cue is worked out from the body
-- colour, never a fixed tint, and the shells carry the engine materials the body's SurfaceAppearance hides (a shell is
-- a bare copy of the mesh, so Enum.Material shows on it):
--   Metallic the authored BodyMetallic surface (PetMaterials.matProfile; the Glossy surface if a template is missing):
--            a plain polished metal, nothing painted on it. Metallic v3 (Fable, 2026-11-30; Spencer on v2's painted
--            chrome: "um the gradients are like inverted? sometihng weird"): the reflection is the engine's own. In the
--            world every body piece wears a mirror shell: a bare copy of its mesh, Reflectance 1, mostly see-through,
--            a hair bigger than the piece (Specs.metallic.mirror.pad, small enough that the eyes, blush and mouth stay
--            on top). A bare part's Reflectance shows the real sky, so the light is always the right way up: sky and
--            clouds on top, a horizon, the body colour underneath, on every rig, with no UVs. How much mirror follows
--            the colour's brightness (Cues.mirror): a dark body keeps its colour. It fades out with the daylight
--            (Cues.mirrorDay): a night sky is dark, so a mirror would put the dark on top. A ViewportFrame has no sky
--            (the mirror would only grey the pet). At night and in a preview the pet wears the surface alone: polished
--            paint under the ordinary light. No streak, no colour shift.
--   Frosted  the Matte surface, the colour 28% toward ice and 10% less saturated, glow x .35, an Ice shell (the frost
--            colour, transparency .55) and eight still frost specks. The frost colour is ice white, or glacier blue
--            where the body is nearer white than blue (Cues.frost), so white and cream bodies still show their coat.
--
-- The cue follows the worn id (appearance.paintMat); a pet with no worn finish keeps its old look's cue (finish matte /
-- gloss, a sheen dose). Client only, display only: nothing here is saved or sent.
--
-- What shows under the body's SurfaceAppearance: the colour (part and surface tint), the glow (EmissiveStrength) and the
-- separate parts (shell, catchlights, dots, emitter). The SA's own roughness/metalness maps draw the reflections, so
-- Reflectance on an SA body is written but masked; Enum.Material is masked too (PetMaterials keeps SmoothPlastic), which
-- is why Frosted (beta 62 row 2, above) puts Ice on its shell, never on the body, and Metallic's mirror is a shell. A body with no SA (materials off, the native recipe) shows
-- Reflectance in full. Face, eyes, mouth, charms and the eye catchlights never take a cue (PetMaterials.profile "Body"
-- and the Body / Head / tummy pieces only).
local Cues={}

Cues.Specs=table.freeze({
	matte=table.freeze({reflectance=0,glow=.5,tone=table.freeze({value=.94,sat=.92})}),
	satin=table.freeze({reflectance=.03,glow=1,rim=table.freeze({lighten=.30,transparency=.9,scale=1.03,material="SmoothPlastic"})}),
	gloss=table.freeze({reflectance=.12,glow=1,shine=table.freeze({width=.14,depth=.32,height=.7})}),
	glitter=table.freeze({reflectance=0,glow=.5,tone=table.freeze({value=.94,sat=.92}),
		sparkle=table.freeze({rate=6,lifetime=.5,size=.035,dots=8,dotSize=.045})}),
	pearl=table.freeze({reflectance=.12,glow=1,shine=table.freeze({width=.14,depth=.32,height=.7}),
		hue=table.freeze({degrees=12,period=6})}),
	velvet=table.freeze({reflectance=0,glow=0,rim=table.freeze({lighten=.25,transparency=.82,scale=1.03,material="Fabric"})}),
	-- Beta (62) row 2: Metallic and Frosted
	-- mirror: the shell's size is the piece's plus `pad` a side (rig units: x the pet's scale); its share of pure
	-- reflection runs from `low` (a black body) to `high` (a white one), x the daylight between `dusk` and `day`
	-- (Cues.mirrorDay). World only.
	metallic=table.freeze({reflectance=.2,glow=.6,
		mirror=table.freeze({pad=.0045,low=.14,high=.2,dusk=.3,day=.7,reflectance=1,material="SmoothPlastic",lighten=0})}),
	frosted=table.freeze({reflectance=0,glow=.35,tone=table.freeze({value=1,sat=.9,ice=.28}),
		rim=table.freeze({lighten=.35,transparency=.55,scale=1.035,material="Ice",frost=.5}),
		sparkle=table.freeze({still=true,dots=8,dotSize=.05,transparency=.1})}),
	-- Slice R1 (FABLE-BRIEFS 3.3): Glimmer, the Paint Egg's 1-in-500 finish. A rim shell drifting through aqua, lilac and
	-- pale gold over 8 s (Cues.glimmerColour; Reduced Motion: aqua, held), motes rising off the body in the world (rate
	-- 3, 1.5 past 40 studs from the camera; AliveBudget 1: only within 20 studs, 2: none), a trail while it moves faster
	-- than 1.6 studs/s (kept under Reduced Motion), and at night a small aqua light (the 3 nearest Glimmer pets only). A
	-- viewport: the drift and eight twinkling dots.
	glimmer=table.freeze({reflectance=.12,glow=1,
		rim=table.freeze({lighten=.35,transparency=.82,scale=1.03,material="SmoothPlastic",glimmer=true}),
		sparkle=table.freeze({rate=3,lifetime=1.6,size=.035,dots=8,dotSize=.045,motes=true}),
		glimmer=table.freeze({period=8,farRate=1.5,far=40,near=20,trailSpeed=1.6,trailLife=.5,
			light=table.freeze({range=7,brightness=.35,max=3,dusk=.3})})}),
})
-- Glimmer's three colours (HatchAnnounce.GlimmerColours: aqua, lilac, pale gold).
Cues.GlimmerColours=table.freeze({Color3.fromHex("#9FF3E6"),Color3.fromHex("#C9B8FF"),Color3.fromHex("#FFE9A6")})
-- Frosted's colours: what the body pales toward, and the two the coat and specks choose from (Cues.frost).
Cues.Ice=table.freeze({tone=table.freeze({.90,.96,1}),white=table.freeze({.95,.98,1}),blue=table.freeze({.45,.70,.95})})
-- The worn ids that carry a cue (ColourCatalog.Mats ids; Jelly and Glassy keep their own surfaces).
Cues.ByMat=table.freeze({matte="matte",satin="satin",gloss="gloss",glitter="glitter",pearl="pearl",velvet="velvet",
	metallic="metallic",frosted="frosted",glimmer="glimmer"})
-- The pieces a rim shell wraps, the ones a catchlight sits on (the first present: the tummy, else the Body).
Cues.RimPieces=table.freeze({"Body","Head"})
Cues.TummyPieces=table.freeze({"Belly","BellyPatch","Body"})
Cues.Names=table.freeze({rim="FinishRim",shine="FinishShine",sparkle="FinishSparkle",dot="FinishDot",
	trail="FinishTrail",trailTop="FinishTrailTop",trailBottom="FinishTrailBottom",light="FinishLight"})

-- Pure ---------------------------------------------------------------------------------------------------------------
-- The cue an appearance token wears, or nil (standard, jelly, glassy, an id this build does not know).
function Cues.of(a)
	if type(a)~="table"then return nil end
	local worn=a.paintMat
	if type(worn)=="string"then return Cues.ByMat[worn]end
	-- no worn finish: the old look's cue
	if a.finish=="matte"then return "matte"end
	if a.finish=="gloss"then return "gloss"end
	local sheen=tonumber(a.sheen)or 0
	if(tonumber(a.jellyStage)or 0)>0 then return nil end
	if sheen<0 then return "matte"end
	if sheen==1 then return "satin"end
	if sheen>=2 then return "gloss"end
	return nil
end
function Cues.spec(cue)return if type(cue)=="string"then Cues.Specs[cue]else nil end

-- Own HSV maths (pure: the offline Color3 has none).
local function toHSV(r,g,b)
	local max,min=math.max(r,g,b),math.min(r,g,b)
	local d=max-min
	local h=0
	if d>0 then
		if max==r then h=((g-b)/d)%6 elseif max==g then h=(b-r)/d+2 else h=(r-g)/d+4 end
		h/=6
	end
	return h,(if max>0 then d/max else 0),max
end
local function fromHSV(h,s,v)
	h=h%1
	local i=math.floor(h*6)%6
	local f=h*6-math.floor(h*6)
	local p,q,t=v*(1-s),v*(1-f*s),v*(1-(1-f)*s)
	if i==0 then return v,t,p elseif i==1 then return q,v,p elseif i==2 then return p,v,t
	elseif i==3 then return p,q,v elseif i==4 then return t,p,v else return v,p,q end
end
Cues.toHSV,Cues.fromHSV=toHSV,fromHSV
-- Pearl's hue offset (fraction of a turn) at time t: +-degrees on a sine over `period` s; Reduced Motion holds 0.
function Cues.hueShift(cue,t,reduced)
	local spec=Cues.spec(cue);local hue=spec and spec.hue
	if not hue or reduced==true or type(t)~="number"then return 0 end
	return hue.degrees/360*math.sin(2*math.pi*t/hue.period)
end
-- Pure: the colour a cue draws for a body colour c (matte: darker, less saturated; pearl: its hue drifted).
function Cues.tone(c,cue,t,reduced)
	local spec=Cues.spec(cue)
	if not spec or typeof(c)~="Color3"then return c end
	local shift=Cues.hueShift(cue,t,reduced)
	if not spec.tone and shift==0 then return c end
	local h,s,v=toHSV(c.R,c.G,c.B)
	if spec.tone then s*=spec.tone.sat;v*=spec.tone.value end
	h+=shift
	local r,g,b=fromHSV(h,math.clamp(s,0,1),math.clamp(v,0,1))
	local ice=spec.tone and spec.tone.ice
	if ice then local to=Cues.Ice.tone;r+=(to[1]-r)*ice;g+=(to[2]-g)*ice;b+=(to[3]-b)*ice end
	return Color3.new(r,g,b)
end
-- Pure: the frost colour over a body colour (Frosted's coat and specks): ice white, or glacier blue where the body is
-- nearer the white (white, cream, the palest pastels). Whichever stands further off, so it shows on every colour.
function Cues.frost(c)
	local I=Cues.Ice
	if typeof(c)~="Color3"then return Color3.new(I.white[1],I.white[2],I.white[3])end
	local function off(k)return math.abs(c.R-k[1])+math.abs(c.G-k[2])+math.abs(c.B-k[3])end
	local pick=if off(I.blue)>off(I.white)then I.blue else I.white
	return Color3.new(pick[1],pick[2],pick[3])
end
-- Pure: a rim shell's colour over its piece's colour: lightened, and (Frosted) pulled toward the frost colour.
function Cues.rimColor(c,rim)
	if typeof(c)~="Color3"or type(rim)~="table"then return c end
	local out=Cues.lighten(c,rim.lighten or 0)
	if rim.frost then
		local f=Cues.frost(c)
		out=Color3.new(out.R+(f.R-out.R)*rim.frost,out.G+(f.G-out.G)*rim.frost,out.B+(f.B-out.B)*rim.frost)
	end
	return out
end
-- Pure: a colour lightened toward white by `amount` (0..1).
function Cues.lighten(c,amount)
	if typeof(c)~="Color3"then return c end
	return Color3.new(c.R+(1-c.R)*amount,c.G+(1-c.G)*amount,c.B+(1-c.B)*amount)
end
-- Pure: the glow multiplier and the Reflectance for a cue (no cue: glow x1, the part's own Reflectance).
function Cues.glow(cue)local spec=Cues.spec(cue);return if spec then spec.glow else 1 end
function Cues.reflectance(cue,base)local spec=Cues.spec(cue);return if spec then spec.reflectance else(base or 0)end
-- Pure: Metallic's mirror share (0..1) over a body colour: more on a light body, less on a dark one, so Midnight
-- stays Midnight under a bright sky. A mirror shell's transparency is 1 minus this.
function Cues.mirror(c,mirror)
	if type(mirror)~="table"then return 0 end
	if typeof(c)~="Color3"then return mirror.low end
	local luma=math.clamp(.2126*c.R+.7152*c.G+.0722*c.B,0,1)
	return mirror.low+(mirror.high-mirror.low)*luma
end
-- Pure: the mirror's strength (0..1) for a daylight (PetFace.daylight: 1 day, 0 night): none at or under `dusk`, full
-- from `day`, a smooth step between. No daylight given (a caller with no clock): full.
function Cues.mirrorDay(daylight,mirror)
	if type(mirror)~="table"or type(daylight)~="number"or daylight~=daylight then return 1 end
	local t=math.clamp((daylight-mirror.dusk)/(mirror.day-mirror.dusk),0,1)
	return t*t*(3-2*t)
end
-- Pure: does a piece wear a mirror shell? The body-colour pieces only: never the face, a charm, a wearable or the
-- secondary trims (the muzzle and ear inners keep their own colour clean).
function Cues.mirrors(entry)
	return type(entry)=="table"and entry.colorRole=="body"and entry.role==nil and entry.faceRole==nil
end
-- Pure: the point on an ellipsoid of half-extents `half` along the local direction `d` (both Vector3), pulled in by
-- `inset` (1 = on the surface), and the surface normal there (unit).
function Cues.surfacePoint(half,d,inset)
	local m=d.Magnitude
	if m<1e-6 then return Vector3.zero,Vector3.zAxis end
	d=d/m
	local k=(d.X/half.X)^2+(d.Y/half.Y)^2+(d.Z/half.Z)^2
	local t=1/math.sqrt(k)
	local p=d*t*(inset or 1)
	local n=Vector3.new(p.X/(half.X*half.X),p.Y/(half.Y*half.Y),p.Z/(half.Z*half.Z))
	return p,n/n.Magnitude
end
-- Pure: the eight sparkle dots' directions in the piece's own frame (front-biased, fixed: a static set reads as dots).
-- front, up, right: the pet's axes in the piece's frame (unit Vector3s).
Cues.DotPattern=table.freeze({
	{.55,.55,-.6},{.8,.1,.45},{.6,-.45,-.35},{.95,.25,-.05},{.7,-.2,.65},{.4,.75,.3},{.85,-.5,.1},{.5,.3,-.8},
})
function Cues.dotDirection(i,front,up,right)
	local p=Cues.DotPattern[(i-1)%#Cues.DotPattern+1]
	return front*p[1]+up*p[2]+right*p[3]
end
-- Pure: a dot's twinkle (transparency) at time t; Reduced Motion and t=nil: steady. `still` (Frosted's specks, a
-- sparkle spec with still=true): that spec's own steady transparency, always.
function Cues.dotTransparency(i,t,reduced,still)
	if type(still)=="table"and still.still==true then return still.transparency or .1 end
	if reduced==true or type(t)~="number"then return .05 end
	local wave=math.sin(t*2*math.pi/1.6+i*2.399)
	return math.clamp(.05+(.5-.5*wave)*.85,0,1)
end
-- Pure: Glimmer's coat colour at time t: round the three colours over `period` s (Reduced Motion: the aqua, held).
function Cues.glimmerColour(t,reduced)
	local C=Cues.GlimmerColours
	if reduced==true or type(t)~="number"then return C[1]end
	local period=Cues.Specs.glimmer.glimmer.period
	local x=(t%period)/period*#C
	local i=math.floor(x)%#C+1
	local j=i%#C+1
	return C[i]:Lerp(C[j],x-math.floor(x))
end
-- Pure: the motes' rate for a pet `distance` studs from the camera at AliveBudget `budget` (0 when none).
function Cues.moteRate(distance,budget)
	local g=Cues.Specs.glimmer.glimmer
	local d=tonumber(distance)or 0
	budget=tonumber(budget)or 0
	if budget>=2 then return 0 end
	if budget>=1 and d>g.near then return 0 end
	return if d>g.far then g.farRate else Cues.Specs.glimmer.sparkle.rate
end
-- Pure: may this Glimmer pet light up at night (fewer than `max` other Glimmer pets nearer the camera)? others: their
-- distances.
function Cues.glimmerLit(distance,others,daylight)
	local L=Cues.Specs.glimmer.glimmer.light
	if type(distance)~="number"or(tonumber(daylight)or 1)>L.dusk then return false end
	local nearer=0
	for _,d in ipairs(type(others)=="table"and others or {})do if d<distance then nearer+=1 end end
	return nearer<L.max
end
-- Pure: a shell's transparency over its source part's (a hidden source hides its shell).
function Cues.shellTransparency(source,own)
	source=math.clamp(tonumber(source)or 0,0,1)
	return 1-(1-source)*(1-own)
end

-- Pure: does a cue put up parts (a rim, catchlights, sparkles)? Matte and the plain finishes do not: no per-frame sync.
function Cues.hasParts(cue)
	local spec=Cues.spec(cue)
	return spec~=nil and(spec.rim~=nil or spec.shine~=nil or spec.sparkle~=nil or spec.mirror~=nil)
end
-- Pure: Pearl's drift is sampled at Cues.DriftHz (code review: never a colour write every frame).
Cues.DriftHz=10
function Cues.driftTime(t)return math.floor((t or 0)*Cues.DriftHz)/Cues.DriftHz end

-- Drawn ----------------------------------------------------------------------------------------------------------------
-- Reduced Motion, read once and kept by its change signal (code review: no GetService or pcall per frame).
local reducedFlag=false
do
	local ok,gui=pcall(function()return game:GetService("GuiService")end)
	if ok and gui then
		pcall(function()
			reducedFlag=gui.ReducedMotionEnabled==true
			gui:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()reducedFlag=gui.ReducedMotionEnabled==true end)
		end)
	end
end
local function reducedNow(visual)return visual.reducedEffects==true or reducedFlag end
Cues.reduced=reducedNow
-- The attribute every cue part carries: whatever walks a pet's parts (bounds, fades, framing) skips them.
Cues.Attribute="FinishCue"
function Cues.isCue(part)return part~=nil and part:GetAttribute(Cues.Attribute)==true end
local function quiet(part)
	part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.CastShadow=false;part.Massless=true
	part:SetAttribute(Cues.Attribute,true)
end
local function find(entryList,name)
	for _,entry in ipairs(entryList)do if entry.name==name and entry.part and entry.part.Parent then return entry end end
	return nil
end
-- The pet's front, up and right in world space (the eyes from the head's centre; the head's own up).
local function axes(visual,head)
	local cf=head.part.CFrame
	local up=cf.UpVector
	local l,r=find(visual.pieces,"EyeL"),find(visual.pieces,"EyeR")
	local front
	if l and r then
		local mid=(l.part.Position+r.part.Position)/2
		front=mid-cf.Position
		front-=up*front:Dot(up)
	end
	if not front or front.Magnitude<1e-4 then front=-cf.LookVector end
	front=front.Unit
	return front,up,front:Cross(up)
end
local function child(part,name,class)
	local found=part:FindFirstChild(name)
	if found and found:IsA(class)then return found end
	if found then found:Destroy()end
	return nil
end
local function clear(entry)
	local part=entry.part
	for _,name in pairs(Cues.Names)do
		for _,c in ipairs(part:GetChildren())do if c.Name==name then c:Destroy()end end
	end
	entry.cueShineKey,entry.cueDotKey,entry.cueRimColor,entry.cueDotColor,entry.cueRimAlpha=nil,nil,nil,nil,nil
end
-- Code review: in the world (and a WorldModel) a cue part is welded to its piece, so posing the piece moves it and
-- nothing writes its CFrame each frame; a plain ViewportFrame has no joints, so there it is placed by hand.
local function welds(visual)
	if visual.cueWeld then return true end
	local model=visual.model
	local on=model~=nil and(model:IsDescendantOf(workspace)or model:FindFirstAncestorWhichIsA("WorldModel")~=nil)
	if on then visual.cueWeld=true end
	return on
end
local function follow(useWeld,part,src,offset)
	local weld=part:FindFirstChild("FinishWeld")
	if useWeld then
		if not weld then
			part.Anchored=false
			weld=Instance.new("Weld");weld.Name="FinishWeld";weld.Part0=src;weld.Part1=part;weld.C0=offset;weld.Parent=part
		elseif weld.C0~=offset then weld.C0=offset end
	else
		if weld then weld:Destroy();part.Anchored=true end
		local cf=src.CFrame*offset
		if part.CFrame~=cf then part.CFrame=cf end
	end
end
-- A shell: a copy of the source piece with nothing inside but its mesh (no SA, prompts or cue parts).
local function shell(entry)
	local src=entry.part
	local copy=src:Clone()
	if not copy then return nil end -- not Archivable: no rim
	for _,c in ipairs(copy:GetChildren())do if not c:IsA("DataModelMesh")then c:Destroy()end end
	copy.Name=Cues.Names.rim;quiet(copy)
	copy.Parent=src
	return copy
end
local function ellipsoid(name)
	local p=Instance.new("Part");p.Name=name;p.Shape=Enum.PartType.Block;p.Size=Vector3.new(.05,.05,.05);quiet(p)
	p.Material=Enum.Material.SmoothPlastic;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
	local mesh=Instance.new("SpecialMesh");mesh.MeshType=Enum.MeshType.Sphere;mesh.Parent=p
	return p
end
local function setTransparency(part,src,own,hidden)
	local t=if hidden then 1 else Cues.shellTransparency(src.Transparency,own)
	if part.Transparency~=t then part.Transparency=t end
end
-- r: a rim spec (Satin, Velvet, Frosted: `scale`, `transparency`) or Metallic's mirror (`pad` x the pet's scale a
-- side, its transparency from the piece's colour).
local function syncRim(entry,r,hidden,useWeld,petScale,strength)
	local src=entry.part
	local rim=entry.cueRim
	if not rim or rim.Parent~=src then rim=child(src,Cues.Names.rim,"BasePart")or shell(entry);entry.cueRim=rim;entry.cueRimColor=nil end
	if not rim then return end
	local size=src.Size*(r.scale or 1)
	if r.pad then local pad=2*r.pad*(petScale or 1);size+=Vector3.new(pad,pad,pad)end
	if rim.Size~=size then rim.Size=size end
	follow(useWeld,rim,src,CFrame.identity)
	local color=src.Color
	if entry.cueRimColor~=color then
		entry.cueRimColor=color;rim.Color=Cues.rimColor(color,r)
		local material=Enum.Material[r.material]
		if rim.Material~=material then rim.Material=material end
		local reflectance=r.reflectance or 0
		if rim.Reflectance~=reflectance then rim.Reflectance=reflectance end
		entry.cueRimAlpha=if r.low then 1-Cues.mirror(color,r)else r.transparency
	end
	local own=entry.cueRimAlpha or r.transparency or 0
	if strength then own=1-(1-own)*strength end
	setTransparency(rim,src,own,hidden)
end
local function dropRim(entry)
	local rim=entry.cueRim or(entry.part and entry.part:FindFirstChild(Cues.Names.rim))
	if rim then rim:Destroy()end
	entry.cueRim,entry.cueRimColor,entry.cueRimAlpha=nil,nil,nil
end
-- The local frame of a catchlight or dot on `src`: a point on its ellipsoid along a direction given in the pet's
-- axes, its thin side along the surface normal.
local function surfaceFrame(src,dir,inset,up)
	local cf=src.CFrame
	local p,n=Cues.surfacePoint(src.Size/2,cf:VectorToObjectSpace(dir),inset)
	local upLocal=cf:VectorToObjectSpace(up)
	return CFrame.lookAt(p,p+n,upLocal)
end
local function syncShine(entry,spec,headSize,axesOf,hidden,useWeld)
	local src=entry.part
	local shine=entry.cueShine
	if not shine or shine.Parent~=src then
		shine=child(src,Cues.Names.shine,"BasePart")
		if not shine then shine=ellipsoid(Cues.Names.shine);shine.Color=Color3.new(1,1,1);shine.Parent=src end
		entry.cueShine=shine;entry.cueShineKey=nil
	end
	-- placed again only when the piece (or the head) changes size; between, the weld carries it
	local key=src.Size
	if entry.cueShineKey~=key then
		local front,up,right=axesOf()
		-- head: high on the forehead to one side (clear of the eyes); tummy: front, a little above its middle
		local dir=if entry.name=="Head"then front*.45+up*.8-right*.4 else front*.9+up*.35-right*.3
		entry.cueShineOffset=surfaceFrame(src,dir,.97,up)
		local s=spec.shine
		local w=headSize.X*s.width
		local size=Vector3.new(w,w*s.height,w*s.depth)
		if shine.Size~=size then shine.Size=size end
		entry.cueShineKey=key
	end
	follow(useWeld,shine,src,entry.cueShineOffset)
	setTransparency(shine,src,0,hidden)
end
local function syncSparkle(visual,entry,spec,axesOf,hidden,reduced,now,useWeld)
	local src=entry.part
	local sp=spec.sparkle
	local emitter=child(src,Cues.Names.sparkle,"ParticleEmitter")
	-- the world twinkles with particles; a viewport (no particles) and Reduced Motion draw the dots. Frosted's specks
	-- (still) are always dots: no emitter at all.
	local useEmitter=sp.still~=true and visual.worldContext==true and not reduced and not hidden
	if sp.still==true then
		if emitter then emitter:Destroy();emitter=nil end
	elseif not emitter then
		emitter=Instance.new("ParticleEmitter");emitter.Name=Cues.Names.sparkle
		emitter.Shape=Enum.ParticleEmitterShape.Sphere;emitter.ShapeStyle=Enum.ParticleEmitterShapeStyle.Surface
		emitter.ShapeInOut=Enum.ParticleEmitterShapeInOut.Outward;emitter.Speed=NumberRange.new(0)
		emitter.Rate=sp.rate;emitter.Lifetime=NumberRange.new(sp.lifetime);emitter.LightEmission=1;emitter.LockedToPart=true
		emitter.Color=ColorSequence.new(Color3.new(1,1,1));emitter.ZOffset=.15;emitter.Rotation=NumberRange.new(0,360)
		emitter.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.35,0),NumberSequenceKeypoint.new(1,1)})
		if sp.motes then
			-- Glimmer's motes: they rise off the body in the three colours and fade, never locked to it
			local C=Cues.GlimmerColours
			emitter.Shape=Enum.ParticleEmitterShape.Sphere;emitter.ShapeStyle=Enum.ParticleEmitterShapeStyle.Volume
			emitter.EmissionDirection=Enum.NormalId.Top;emitter.Speed=NumberRange.new(1.2);emitter.SpreadAngle=Vector2.new(20,20)
			emitter.LockedToPart=false;emitter.LightEmission=.8;emitter.LightInfluence=0;emitter.Drag=.4
			emitter.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,C[1]),ColorSequenceKeypoint.new(.5,C[2]),ColorSequenceKeypoint.new(1,C[3])})
			emitter.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.2,.1),NumberSequenceKeypoint.new(1,1)})
		end
		emitter.Enabled=false;emitter.Parent=src
	end
	if emitter and emitter.Enabled~=useEmitter then emitter.Enabled=useEmitter end
	local dots=entry.cueDots
	if useEmitter then
		if dots then for _,d in ipairs(dots)do d:Destroy()end;entry.cueDots=nil;entry.cueDotKey=nil end
		return
	end
	if not dots or not dots[1]or dots[1].Parent~=src then
		for _,c in ipairs(src:GetChildren())do if c.Name==Cues.Names.dot then c:Destroy()end end
		dots={}
		for i=1,sp.dots do
			local dot=ellipsoid(Cues.Names.dot)
			if sp.still~=true then dot.Material=Enum.Material.Neon;dot.Color=Color3.fromRGB(255,250,235)end
			dot.Parent=src;dots[i]=dot
		end
		entry.cueDots=dots;entry.cueDotKey=nil;entry.cueDotColor=nil
	end
	-- Frosted: the specks take the frost colour of the piece they sit on (ice blue on a pale body), again when it changes
	if sp.still==true and entry.cueDotColor~=src.Color then
		entry.cueDotColor=src.Color
		local frost=Cues.frost(src.Color)
		for _,dot in ipairs(dots)do dot.Color=frost end
	end
	local key=src.Size
	if entry.cueDotKey~=key then
		local front,up,right=axesOf()
		local w=math.max(key.X,key.Y,key.Z)*sp.dotSize
		local size=Vector3.new(w,w,w*.5)
		entry.cueDotOffsets=entry.cueDotOffsets or {}
		for i,dot in ipairs(dots)do
			entry.cueDotOffsets[i]=surfaceFrame(src,Cues.dotDirection(i,front,up,right),.99,up)
			if dot.Size~=size then dot.Size=size end
		end
		if emitter then
			local s=math.max(key.X,key.Y,key.Z)*sp.size
			-- Glimmer's motes shrink to nothing as they rise (.12 of a stud on a pet of scale 1)
			emitter.Size=if sp.motes then NumberSequence.new({NumberSequenceKeypoint.new(0,math.max(s,.12)),NumberSequenceKeypoint.new(1,0)})
				else NumberSequence.new(s)
		end
		entry.cueDotKey=key
	end
	for i,dot in ipairs(dots)do
		follow(useWeld,dot,src,entry.cueDotOffsets[i])
		setTransparency(dot,src,Cues.dotTransparency(i,now,reduced,sp),hidden)
	end
end
-- Glimmer's world extras (slice R1): the motes' rate by distance and budget, the trail while it moves, the night light.
local glimmerSeen=setmetatable({},{__mode="k"}) -- visual -> {d (studs from the camera), at (os.clock)}
local budgetOf=nil
local function aliveBudget()
	if budgetOf==nil then
		local ok,Budget=pcall(function()return require(script.Parent.AliveBudget)end)
		budgetOf=if ok and type(Budget)=="table"and Budget.level then Budget.level else function()return 0 end
	end
	local ok,level=pcall(budgetOf)
	return if ok then tonumber(level)or 0 else 0
end
local function syncGlimmer(visual,body,spec,hidden,reduced,now,daylight)
	local g=spec.glimmer
	local src=body.part
	local camera=workspace.CurrentCamera
	local d=if camera then(src.Position-camera.CFrame.Position).Magnitude else 0
	local world=visual.worldContext==true and not hidden
	local budget=aliveBudget()
	local emitter=src:FindFirstChild(Cues.Names.sparkle)
	if emitter and emitter:IsA("ParticleEmitter")and emitter.Enabled then
		local rate=Cues.moteRate(d,budget)
		if rate<=0 then emitter.Enabled=false elseif emitter.Rate~=rate then emitter.Rate=rate end
	end
	-- the trail: two attachments through the body, on while it moves faster than trailSpeed
	local trail=src:FindFirstChild(Cues.Names.trail)
	if world and not trail then
		local top=Instance.new("Attachment");top.Name=Cues.Names.trailTop;top.Position=Vector3.new(0,src.Size.Y*.3,0);top.Parent=src
		local bottom=Instance.new("Attachment");bottom.Name=Cues.Names.trailBottom;bottom.Position=Vector3.new(0,-src.Size.Y*.3,0);bottom.Parent=src
		trail=Instance.new("Trail");trail.Name=Cues.Names.trail;trail.Attachment0=top;trail.Attachment1=bottom
		local C=Cues.GlimmerColours
		trail.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,C[1]),ColorSequenceKeypoint.new(.5,C[2]),ColorSequenceKeypoint.new(1,C[3])})
		trail.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.55),NumberSequenceKeypoint.new(1,1)})
		trail.Lifetime=g.trailLife;trail.LightEmission=.7;trail.FaceCamera=true;trail.Enabled=false;trail.Parent=src
	end
	if trail then
		local last=body.cueGlimmerAt
		local speed=0
		if last and now>last.t then speed=(src.Position-last.p).Magnitude/(now-last.t)end
		body.cueGlimmerAt={p=src.Position,t=now}
		local on=world and speed>g.trailSpeed and budget<3
		if trail.Enabled~=on then trail.Enabled=on end
	end
	-- the night light: the max nearest Glimmer pets only
	glimmerSeen[visual]={d=d,at=now}
	local others={}
	for v,seen in pairs(glimmerSeen)do if v~=visual and now-seen.at<1 then table.insert(others,seen.d)end end
	local lit=world and Cues.glimmerLit(d,others,daylight)
	local light=src:FindFirstChild(Cues.Names.light)
	if lit and not light then
		light=Instance.new("PointLight");light.Name=Cues.Names.light;light.Color=Cues.GlimmerColours[1]
		light.Range=g.light.range;light.Brightness=g.light.brightness;light.Shadows=false;light.Parent=src
	elseif light and not lit then light:Destroy()end
end
-- ── Batch 2 lane C: the rare look (RareLook; FABLE-BRIEFS-2 3, PLAN-2 "Rare look"; Alive `rarelook`) ─────────────────
-- Epic: a catch-light every 5 to 7 s; Sparkle: two gold sparkles every 3 to 4 s and three at its feet on each landing or
-- stop. Tier once per appearance token (visual.rareFor); one emitter per pet, made once, Rate 0 and Emit(n); the nearest
-- RareLook.Cap on screen are picked at RareLook.Hz across every pet (and the external claims: the Old pal glint, G2);
-- the rest stay idle. World only (a viewport draws nothing new); silent. A guest never (visual.rareLookTier forces it:
-- the golden guest).
local RareLook=require(game:GetService("ReplicatedStorage").Shared.RareLook)
Cues.RareNames=table.freeze({body="RareSparkle",feet="RareSteps",foot="RareFoot"})
local rareSeen=setmetatable({},{__mode="k"}) -- visual (or a claim key) -> {kind, p (Vector3), at, guest, forced, reduced}
local rareChosen=setmetatable({},{__mode="k"})
local rarePickAt=-math.huge
local rareSwitch=nil
local function rareOn()
	if rareSwitch==nil then
		local ok,Alive=pcall(function()return require(game:GetService("ReplicatedStorage").Shared.Alive)end)
		if not ok then rareSwitch=false;return false end
		local function read()local fine,on=pcall(Alive.on,"rarelook");rareSwitch=fine and on==true end
		read()
		pcall(function()Alive.changed("rarelook"):Connect(read)end)
	end
	return rareSwitch==true
end
-- Spec seam: force the switch (nil: read it again).
function Cues.setRareSwitch(value)rareSwitch=value end
-- The visual's rare signal ("epic" | "sparkle" | nil), worked out once per appearance token (and forced tier).
function Cues.rareSignal(visual)
	if visual.rareFor~=visual.appearance or visual.rareForced~=visual.rareLookTier then
		visual.rareFor,visual.rareForced=visual.appearance,visual.rareLookTier
		local tier=RareLook.tier(visual.petId or(type(visual.appearance)=="table"and visual.appearance.petId),visual.appearance)
		visual.rareTier=tier
		visual.rareSignalOf=RareLook.signal(tier,Cues.of(visual.appearance),false,visual.rareLookTier)
	end
	return visual.rareSignalOf
end
local function isGuest(visual)
	local model=visual.model
	return model~=nil and model:GetAttribute("GardenGuest")~=nil
end
-- Pure over the registry: the pick (RareLook.pick) from every candidate seen in the last second. camera: workspace's.
function Cues.pickRare(now,camera,budget)
	local list={}
	local cameraAt=camera and camera.CFrame.Position
	for key,seen in pairs(rareSeen)do
		if now-seen.at<1 and not(seen.guest and not seen.forced)then
			local d,screen=math.huge,false
			if cameraAt then
				d=(seen.p-cameraAt).Magnitude
				local ok,_,on=pcall(camera.WorldToViewportPoint,camera,seen.p)
				screen=ok and on==true
			end
			table.insert(list,{key=key,kind=seen.kind,d=d,screen=screen and not seen.reduced})
		else
			rareSeen[key]=nil
		end
	end
	-- RareLook.pick sorts by distance; keys are tables, so ties break on their address (stable within a session)
	local picked=RareLook.pick(list,budget,false)
	table.clear(rareChosen)
	for key in pairs(picked)do rareChosen[key]=true end
	return picked
end
local function pickDue(now)
	if now-rarePickAt<1/RareLook.Hz then return end
	rarePickAt=now
	Cues.pickRare(now,workspace.CurrentCamera,aliveBudget())
end
-- The Old pal glint (G2) and anything else that twinkles: a claim each frame it would show, -> true while it is one of
-- the Cap. key: any table (weak), kind "glint" | "epic" | "sparkle", position: Vector3.
function Cues.claimRare(key,kind,position,now)
	if type(key)~="table"or typeof(position)~="Vector3"or not rareOn()then return false end
	now=now or os.clock()
	rareSeen[key]={kind=kind,p=position,at=now,reduced=reducedFlag}
	pickDue(now)
	return rareChosen[key]==true
end
function Cues.rareChosen(key)return rareChosen[key]==true end
local function rareEmitter(parent,name,beat,s)
	local e=Instance.new("ParticleEmitter");e.Name=name
	e.Texture=RareLook.Texture;e.Rate=0;e.Enabled=true;e.LightEmission=1;e.LightInfluence=0;e.LockedToPart=true
	e.Speed=NumberRange.new(0);e.Rotation=NumberRange.new(0,360);e.ZOffset=.2
	e.Lifetime=NumberRange.new(beat.life);e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,beat.size*s),NumberSequenceKeypoint.new(.4,beat.size*s*1.3),NumberSequenceKeypoint.new(1,0)})
	e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.25,0),NumberSequenceKeypoint.new(1,1)})
	e.Color=ColorSequence.new(Color3.fromHex(beat.colour))
	e.Parent=parent
	return e
end
local function dropRare(visual,body)
	visual.rareState=nil
	rareSeen[visual]=nil;rareChosen[visual]=nil
	if body and body.part then
		for _,name in pairs(Cues.RareNames)do
			local c=body.part:FindFirstChild(name)
			if c then c:Destroy()end
		end
	end
end
local function syncRare(visual,now)
	local body=find(visual.pieces,"Body")
	local signal=if rareOn()and visual.worldContext==true then Cues.rareSignal(visual)else nil
	if not signal or not body then
		if visual.rareState then dropRare(visual,body)end
		return
	end
	local src=body.part
	local st=visual.rareState
	if not st or st.part~=src then
		if st then dropRare(visual,nil)end
		st={part=src,kind=nil,next=0,prev=nil}
		visual.rareState=st
	end
	local reduced=reducedNow(visual)
	rareSeen[visual]={kind=signal,p=src.Position,at=now,guest=isGuest(visual),forced=visual.rareLookTier~=nil,reduced=reduced}
	pickDue(now)
	local hidden=body.renderHidden==true
	if not rareChosen[visual]or hidden or reduced then st.prev=nil;return end
	local scale=math.max(src.Size.X,src.Size.Y,src.Size.Z)
	if st.kind~=signal then
		-- made once per pet (a tier change re-colours it)
		local beat=RareLook.Beat[signal]
		local e=src:FindFirstChild(Cues.RareNames.body)
		if e then e:Destroy()end
		st.emitter=rareEmitter(src,Cues.RareNames.body,beat,math.max(1,scale/2))
		st.emitter.Shape=Enum.ParticleEmitterShape.Sphere;st.emitter.ShapeStyle=Enum.ParticleEmitterShapeStyle.Surface
		st.kind=signal;st.next=RareLook.nextAt(signal,now,math.random())
	end
	if now>=st.next then
		st.next=RareLook.nextAt(signal,now,math.random())
		pcall(st.emitter.Emit,st.emitter,RareLook.Beat[signal].count)
	end
	-- Sparkle's star steps
	if signal=="sparkle"then
		local motion={moving=(tonumber(visual.travelSpeed)or 0)>RareLook.Steps.moving,air=tonumber(visual.airLift)or 0}
		if RareLook.stepped(st.prev,motion)then
			if not st.feet or st.feet.Parent==nil then
				local foot=src:FindFirstChild(Cues.RareNames.foot)or Instance.new("Attachment")
				foot.Name=Cues.RareNames.foot;foot.Position=Vector3.new(0,-src.Size.Y*.5,0);foot.Parent=src
				local S=RareLook.Steps
				st.feet=rareEmitter(foot,Cues.RareNames.feet,{size=S.size,life=S.life,colour=S.colour},math.max(1,scale/2))
				st.feet.Shape=Enum.ParticleEmitterShape.Disc;st.feet.ShapeStyle=Enum.ParticleEmitterShapeStyle.Volume
				st.feet.ShapeInOut=Enum.ParticleEmitterShapeInOut.Outward
				st.feet.ShapePartial=1;st.feet.LockedToPart=false
				-- the disc's spread: the attachment's parent sizes it; the brief's .6 studs across
				st.feet.Speed=NumberRange.new(S.spread,S.spread*1.5);st.feet.Drag=6
				st.feet.EmissionDirection=Enum.NormalId.Top;st.feet.SpreadAngle=Vector2.new(80,80)
			end
			pcall(st.feet.Emit,st.feet,RareLook.Steps.count)
		end
		st.prev=motion
	end
end
-- Does this visual need Cues.sync this frame: its cue puts up parts, or the last one's must come down. Batch 2 lane C:
-- or the rare look runs on it (or must come down).
function Cues.wants(visual)
	local cue=Cues.of(visual.appearance)
	if Cues.hasParts(cue)then return true end
	if visual.rareState~=nil or(visual.worldContext==true and rareOn()and Cues.rareSignal(visual)~=nil)then return true end
	return visual.cueKey~=nil and visual.cueKey~=(cue or "")
end
-- Each frame, after the pieces are posed (GardenPetVisual:update, only while Cues.wants): the shells, catchlights and
-- sparkles follow the pieces they sit on. Cue parts live under their piece, so a rig swap carries or retires them.
function Cues.sync(visual,now,daylight)
	if type(visual)~="table"or type(visual.pieces)~="table"then return end
	local cue=Cues.of(visual.appearance)
	local key=cue or ""
	if visual.cueKey~=key then
		-- a changed finish: what the last one put up comes down
		for _,entry in ipairs(visual.pieces)do if entry.part then clear(entry)end end
		visual.cueKey=key
	end
	-- Batch 2 lane C: the rare look, before the finish's own parts (a pet with no finish cue can still be rare)
	if visual.rareState~=nil or visual.worldContext==true then
		local ok,problem=pcall(syncRare,visual,now or os.clock())
		if not ok and not visual.rareWarned then visual.rareWarned=true;warn("[RareLook] "..tostring(problem))end
	end
	if not Cues.hasParts(cue)then return end
	local spec=Cues.Specs[cue]
	local useWeld=welds(visual)
	-- Metallic's mirror shells: every body-colour piece, in the world only (a viewport has no sky to mirror). Before the
	-- head check: a rig with no Head piece still wears them.
	if spec.mirror then
		local strength=Cues.mirrorDay(daylight,spec.mirror)
		local on=visual.worldContext==true and strength>0
		for _,entry in ipairs(visual.pieces)do
			if entry.part and entry.part.Parent and Cues.mirrors(entry)then
				if on then syncRim(entry,spec.mirror,entry.renderHidden==true,useWeld,visual.scale,strength)else dropRim(entry)end
			end
		end
	end
	local head=find(visual.pieces,"Head")
	if not head then return end
	-- the pet's axes, worked out only when a part is placed again
	local front,up,right
	local function axesOf()
		if not front then front,up,right=axes(visual,head)end
		return front,up,right
	end
	local reduced=reducedNow(visual)
	if spec.rim then
		-- Glimmer's coat drifts (sampled at DriftHz, like Pearl's)
		local coat=if spec.rim.glimmer then Cues.glimmerColour(Cues.driftTime(now or os.clock()),reduced)else nil
		for _,name in ipairs(Cues.RimPieces)do
			local entry=find(visual.pieces,name)
			if entry then
				syncRim(entry,spec.rim,entry.renderHidden==true,useWeld)
				if coat and entry.cueRim and entry.cueRim.Color~=coat then entry.cueRim.Color=coat end
			end
		end
	end
	if spec.shine then
		syncShine(head,spec,head.part.Size,axesOf,head.renderHidden==true,useWeld)
		for _,name in ipairs(Cues.TummyPieces)do
			local entry=find(visual.pieces,name)
			if entry then syncShine(entry,spec,head.part.Size,axesOf,entry.renderHidden==true,useWeld);break end
		end
	end
	if spec.sparkle then
		local body=find(visual.pieces,"Body")
		if body then syncSparkle(visual,body,spec,axesOf,body.renderHidden==true,reduced,now or os.clock(),useWeld)end
	end
	if spec.glimmer then
		local body=find(visual.pieces,"Body")
		if body then
			local ok,problem=pcall(syncGlimmer,visual,body,spec,body.renderHidden==true,reduced,now or os.clock(),daylight)
			if not ok and not visual.cueGlimmerWarned then visual.cueGlimmerWarned=true;warn("[Glimmer] "..tostring(problem))end
		end
	end
end
-- PetMaterials / PetNightSurfaces: a body piece's colour, glow and Reflectance under the cue. -> the toned colour.
function Cues.paintPart(entry,visual,base)
	local cue=Cues.of(visual and visual.appearance)
	local part=entry.part
	if entry.cueBaseReflectance==nil then entry.cueBaseReflectance=part.Reflectance end
	local reflectance=Cues.reflectance(cue,entry.cueBaseReflectance)
	if part.Reflectance~=reflectance then part.Reflectance=reflectance end
	if not cue then return base end
	local spec=Cues.Specs[cue]
	if spec.hue then return Cues.tone(base,cue,Cues.driftTime(os.clock()),reducedNow(visual))end
	return Cues.tone(base,cue,0,false)
end
return Cues
