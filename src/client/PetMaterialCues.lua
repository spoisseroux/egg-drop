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
-- The cue follows the worn id (appearance.paintMat); a pet with no worn finish keeps its old look's cue (finish matte /
-- gloss, a sheen dose). Client only, display only: nothing here is saved or sent.
--
-- What shows under the body's SurfaceAppearance: the colour (part and surface tint), the glow (EmissiveStrength) and the
-- separate parts (shell, catchlights, dots, emitter). The SA's own roughness/metalness maps draw the reflections, so
-- Reflectance on an SA body is written but masked; Enum.Material is masked too (PetMaterials keeps SmoothPlastic), which
-- is why Metallic (Metal) and Frosted (Glass) have no row. A body with no SA (materials off, the native recipe) shows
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
})
-- The worn ids that carry a cue (ColourCatalog.Mats ids; Jelly and Glassy keep their own surfaces).
Cues.ByMat=table.freeze({matte="matte",satin="satin",gloss="gloss",glitter="glitter",pearl="pearl",velvet="velvet"})
-- The pieces a rim shell wraps, the ones a catchlight sits on (the first present: the tummy, else the Body).
Cues.RimPieces=table.freeze({"Body","Head"})
Cues.TummyPieces=table.freeze({"Belly","BellyPatch","Body"})
Cues.Names=table.freeze({rim="FinishRim",shine="FinishShine",sparkle="FinishSparkle",dot="FinishDot"})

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
	return Color3.new(fromHSV(h,math.clamp(s,0,1),math.clamp(v,0,1)))
end
-- Pure: a colour lightened toward white by `amount` (0..1).
function Cues.lighten(c,amount)
	if typeof(c)~="Color3"then return c end
	return Color3.new(c.R+(1-c.R)*amount,c.G+(1-c.G)*amount,c.B+(1-c.B)*amount)
end
-- Pure: the glow multiplier and the Reflectance for a cue (no cue: glow x1, the part's own Reflectance).
function Cues.glow(cue)local spec=Cues.spec(cue);return if spec then spec.glow else 1 end
function Cues.reflectance(cue,base)local spec=Cues.spec(cue);return if spec then spec.reflectance else(base or 0)end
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
-- Pure: a dot's twinkle (transparency) at time t; Reduced Motion and t=nil: steady.
function Cues.dotTransparency(i,t,reduced)
	if reduced==true or type(t)~="number"then return .05 end
	local wave=math.sin(t*2*math.pi/1.6+i*2.399)
	return math.clamp(.05+(.5-.5*wave)*.85,0,1)
end
-- Pure: a shell's transparency over its source part's (a hidden source hides its shell).
function Cues.shellTransparency(source,own)
	source=math.clamp(tonumber(source)or 0,0,1)
	return 1-(1-source)*(1-own)
end

-- Drawn ----------------------------------------------------------------------------------------------------------------
local function reducedNow(visual)
	if visual.reducedEffects==true then return true end
	local ok,on=pcall(function()return game:GetService("GuiService").ReducedMotionEnabled end)
	return ok and on==true
end
Cues.reduced=reducedNow
local function quiet(part)
	part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.CastShadow=false;part.Massless=true
	part:SetAttribute("FinishCue",true)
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
local function clear(part)
	for _,name in pairs(Cues.Names)do
		for _,c in ipairs(part:GetChildren())do if c.Name==name then c:Destroy()end end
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
local function syncRim(entry,spec,hidden)
	local src=entry.part
	local rim=child(src,Cues.Names.rim,"BasePart")
	if not spec.rim then if rim then rim:Destroy()end;return end
	rim=rim or shell(entry)
	if not rim then return end
	local r=spec.rim
	local size=src.Size*r.scale
	if rim.Size~=size then rim.Size=size end
	if rim.CFrame~=src.CFrame then rim.CFrame=src.CFrame end
	local color=Cues.lighten(src.Color,r.lighten)
	if rim.Color~=color then rim.Color=color end
	local material=Enum.Material[r.material]
	if rim.Material~=material then rim.Material=material end
	if rim.Reflectance~=0 then rim.Reflectance=0 end
	local transparency=if hidden then 1 else Cues.shellTransparency(src.Transparency,r.transparency)
	if rim.Transparency~=transparency then rim.Transparency=transparency end
end
local function syncShine(entry,spec,headSize,front,up,right,hidden)
	local src=entry.part
	local shine=child(src,Cues.Names.shine,"BasePart")
	if not spec.shine then if shine then shine:Destroy()end;return end
	if not shine then shine=ellipsoid(Cues.Names.shine);shine.Color=Color3.new(1,1,1);shine.Parent=src end
	local s=spec.shine
	local cf=src.CFrame
	-- head: high on the forehead to one side (clear of the eyes); tummy: front, a little above its middle
	local world=if entry.name=="Head"then front*.45+up*.8-right*.4 else front*.9+up*.35-right*.3
	local p,n=Cues.surfacePoint(src.Size/2,cf:VectorToObjectSpace(world),.97)
	local at=cf:PointToWorldSpace(p)
	local normal=cf:VectorToWorldSpace(n)
	local w=headSize.X*s.width
	local frame=CFrame.lookAt(at,at+normal,up)
	if shine.CFrame~=frame then shine.CFrame=frame end
	local size=Vector3.new(w,w*s.height,w*s.depth)
	if shine.Size~=size then shine.Size=size end
	local transparency=if hidden then 1 else Cues.shellTransparency(src.Transparency,0)
	if shine.Transparency~=transparency then shine.Transparency=transparency end
end
local function syncSparkle(visual,entry,spec,front,up,right,hidden,reduced,now)
	local src=entry.part
	local emitter=child(src,Cues.Names.sparkle,"ParticleEmitter")
	local sp=spec.sparkle
	-- the world twinkles with particles; a viewport (no particles) and Reduced Motion draw the dots
	local useEmitter=sp~=nil and visual.worldContext==true and not reduced and not hidden
	if not sp then if emitter then emitter:Destroy()end
	else
		if not emitter then
			emitter=Instance.new("ParticleEmitter");emitter.Name=Cues.Names.sparkle
			emitter.Shape=Enum.ParticleEmitterShape.Sphere;emitter.ShapeStyle=Enum.ParticleEmitterShapeStyle.Surface
			emitter.ShapeInOut=Enum.ParticleEmitterShapeInOut.Outward;emitter.Speed=NumberRange.new(0)
			emitter.Rate=sp.rate;emitter.Lifetime=NumberRange.new(sp.lifetime);emitter.LightEmission=1;emitter.LockedToPart=true
			emitter.Color=ColorSequence.new(Color3.new(1,1,1));emitter.ZOffset=.15;emitter.Rotation=NumberRange.new(0,360)
			emitter.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.35,0),NumberSequenceKeypoint.new(1,1)})
			emitter.Parent=src
		end
		local size=math.max(src.Size.X,src.Size.Y,src.Size.Z)*sp.size
		if emitter:GetAttribute("CueSize")~=size then emitter.Size=NumberSequence.new(size);emitter:SetAttribute("CueSize",size)end
		if emitter.Enabled~=useEmitter then emitter.Enabled=useEmitter end
	end
	local wantDots=sp~=nil and not useEmitter
	local dots={}
	for _,c in ipairs(src:GetChildren())do if c.Name==Cues.Names.dot and c:IsA("BasePart")then table.insert(dots,c)end end
	if not wantDots then for _,d in ipairs(dots)do d:Destroy()end;return end
	local cf=src.CFrame
	local lf,lu,lr=cf:VectorToObjectSpace(front),cf:VectorToObjectSpace(up),cf:VectorToObjectSpace(right)
	local w=math.max(src.Size.X,src.Size.Y,src.Size.Z)*sp.dotSize
	for i=1,sp.dots do
		local dot=dots[i]
		if not dot then dot=ellipsoid(Cues.Names.dot);dot.Material=Enum.Material.Neon;dot.Color=Color3.fromRGB(255,250,235);dot.Parent=src;dots[i]=dot end
		local p,n=Cues.surfacePoint(src.Size/2,Cues.dotDirection(i,lf,lu,lr),.99)
		local at=cf:PointToWorldSpace(p)
		local frame=CFrame.lookAt(at,at+cf:VectorToWorldSpace(n),up)
		if dot.CFrame~=frame then dot.CFrame=frame end
		local size=Vector3.new(w,w,w*.5)
		if dot.Size~=size then dot.Size=size end
		local transparency=if hidden then 1 else Cues.shellTransparency(src.Transparency,Cues.dotTransparency(i,now,reduced))
		if dot.Transparency~=transparency then dot.Transparency=transparency end
	end
	for i=sp.dots+1,#dots do dots[i]:Destroy()end
end
-- Each frame, after the pieces are posed (GardenPetVisual:update): the shells, catchlights and sparkles follow the
-- pieces they sit on. Cue parts live under their piece, so a rig swap carries or retires them with it.
function Cues.sync(visual,now)
	if type(visual)~="table"or type(visual.pieces)~="table"then return end
	local cue=Cues.of(visual.appearance)
	local spec=Cues.spec(cue)
	local key=cue or ""
	if visual.cueKey~=key then
		-- a changed finish: what the last one put up comes down
		for _,entry in ipairs(visual.pieces)do if entry.part then clear(entry.part)end end
		visual.cueKey=key
	end
	if not spec then return end
	local head=find(visual.pieces,"Head")
	if not head then return end
	local front,up,right=axes(visual,head)
	local reduced=reducedNow(visual)
	now=now or os.clock()
	for _,name in ipairs(Cues.RimPieces)do
		local entry=find(visual.pieces,name)
		if entry then syncRim(entry,spec,entry.renderHidden==true)end
	end
	if spec.shine then
		syncShine(head,spec,head.part.Size,front,up,right,head.renderHidden==true)
		for _,name in ipairs(Cues.TummyPieces)do
			local entry=find(visual.pieces,name)
			if entry then syncShine(entry,spec,head.part.Size,front,up,right,entry.renderHidden==true);break end
		end
	end
	if spec.sparkle then
		local body=find(visual.pieces,"Body")
		if body then syncSparkle(visual,body,spec,front,up,right,body.renderHidden==true,reduced,now)end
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
	return Cues.tone(base,cue,os.clock(),spec.hue~=nil and reducedNow(visual))
end
return Cues
