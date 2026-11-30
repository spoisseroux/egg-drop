-- Bumble balls: the look, from Parts for now (GARDEN-PLAY-BRIEF section 1 "Look"; our own 300-tri meshes and 256 px
-- textures replace these later). Matte, believable, never a sports ball (round panels only, never pentagons or
-- hexagons). Beta 38 (GARDEN-B38-BRIEF section 1, Spencer's note 12 "the plain balls are boring"): the three old ones
-- get toy patterns from the same band and disc system, ids, homes, feel and records unchanged. Felt is a patchwork felt
-- ball (pale sky felt, three coral, teal and mustard meridian panels, cream caps where they cross); Wicker is the Dot
-- ball (mustard rubber, fourteen cream dots: six on the axes, eight smaller on the corners); Cork is the Hoop ball (deep
-- teal rubber, three cream rings round one axis, coral pole caps). Patch (brief 2) is cream rubber with six round panels
-- and Stripe is sky rubber with two crossed bands and capped crossings. A blob shadow under each.
-- Anchored, CanCollide/CanQuery/CanTouch off, client only (workspace.BumbleBallsLocal).
--
-- Squash: the body is a SpecialMesh sphere so it can squash along world up while the bands spin with travel.
-- Look.MeshSquash = false keeps a plain Ball part (no squash) if the mesh ever hides the material in Studio.
--
-- Beta 60 row 4 (ART-BALL.md; Spencer: "dots aren't textures but like meshes taped to it stiffly"): Look.Textured
-- draws each ball as ONE textured sphere instead: Fable's 24x12 UV sphere (ball.fbx) in a FileMesh SpecialMesh with
-- the kind's painted 512x256 equirect colour map. No bands or discs are built or moved; the body itself spins with
-- travel; the blob shadow stays. Look.Textured = false is the band and disc look below.
-- Studio check 2026-11-30: the built-in SpecialMesh Sphere shows no TextureId at all (setting TextureId even flips
-- MeshType to FileMesh), so the textured path needs the uploaded mesh. That mesh lands turned pi about Y (the FBX
-- import turn: Fable's +X pattern axis on the mesh's -X, +Z on -Z, poles right), so Look.MeshTurn turns it back and
-- the hoop axis sits on the spin frame's X and the felt and stripe caps on its Y, as the bands and discs did.
local Balls=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("BumbleBalls"))
local Look={};Look.__index=Look
Look.MeshSquash=true
Look.Textured=true
Look.MeshId="rbxassetid://131641663765989" -- Fable's ball.fbx sphere (model asset 111968855683074)
Look.MeshSize=240                          -- the mesh's own size across (FBX centimetres)
Look.MeshTurn=CFrame.Angles(0,math.pi,0)
-- The textured body's material: Fabric is the one with no highlight on a textured mesh in Studio (SmoothPlastic,
-- Plastic and Rubber all show a sheen); its fine grain reads as felt or worn rubber. ART-BALL: matte, no gloss.
Look.TexturedMaterial="Fabric"
local function material(name,fallback)
	local ok,value=pcall(function()return Enum.Material[name]end)
	return if ok and value then value else fallback
end
-- band: offset along the spin axis (local X), width, colour, material; `turn` turns a band's axis by any CFrame
-- (Stripe's second band runs round the other way; Felt's three meridians are 60 degrees apart) and `across` sets its
-- diameter. disc: a flat patch on an axis of the ball (local), its outer face `proud` over the surface (brief 2: Patch's
-- six round panels, Stripe's two caps where its bands cross); a disc's own `size` overrides the kind's `disc`.
local QUARTER=CFrame.Angles(0,math.pi/2,0)
-- A meridian band: a disc through the centre turned `degrees` about the vertical, so its rim runs pole to pole.
local function meridian(degrees,color)
	return table.freeze({offset=0,width=.9,across=2.42,color=color,material="Fabric",turn=CFrame.Angles(0,math.rad(degrees),0)})
end
-- The Dot ball's fourteen dots: six on the axes (.8 across), eight on the cube's corners (.6 across).
local function dots()
	local out={}
	for _,axis in ipairs({Vector3.xAxis,-Vector3.xAxis,Vector3.yAxis,-Vector3.yAxis,Vector3.zAxis,-Vector3.zAxis})do
		table.insert(out,table.freeze({axis=axis,color="#F4E8CF"}))
	end
	for _,x in ipairs({1,-1})do for _,y in ipairs({1,-1})do for _,z in ipairs({1,-1})do
		table.insert(out,table.freeze({axis=Vector3.new(x,y,z).Unit,color="#F4E8CF",size=Vector2.new(.06,.6)}))
	end end end
	return table.freeze(out)
end
Look.Kinds=table.freeze({
	-- Felt, "Patches of felt": pale sky felt (Fable: kept apart from Patch's cream), coral, teal and mustard meridians.
	felt=table.freeze({texture="rbxassetid://136701505530690",color="#CFE6F2",material="Fabric",bands={meridian(0,"#E8785A"),meridian(60,"#7FB8A4"),meridian(120,"#F2C14E")},
		discs={{axis=Vector3.yAxis,color="#F4E8CF"},{axis=-Vector3.yAxis,color="#F4E8CF"}},
		disc=Vector2.new(.06,.8),discMaterial="Fabric",proud=.04}),
	-- Wicker, "Dot": mustard rubber, fourteen cream dots that tumble clearly as it rolls.
	wicker=table.freeze({texture="rbxassetid://112330917408288",color="#F2C14E",material="Rubber",fallback="SmoothPlastic",bands={},discs=dots(),
		disc=Vector2.new(.06,.8),discMaterial="SmoothPlastic",proud=.02}),
	-- Cork, "Hoop": deep teal rubber, three cream rings round one axis (sized to the section), coral pole caps.
	cork=table.freeze({texture="rbxassetid://116446328799216",color="#3E8E86",material="Rubber",fallback="SmoothPlastic",bands={
		{offset=-.62,width=.14,color="#F4E8CF",material="Rubber"},{offset=0,width=.3,color="#F4E8CF",material="Rubber"},
		{offset=.62,width=.14,color="#F4E8CF",material="Rubber"}},
		discs={{axis=Vector3.xAxis,color="#E8785A"},{axis=-Vector3.xAxis,color="#E8785A"}},
		disc=Vector2.new(.06,.7),discMaterial="Rubber",proud=.04}),
	-- Patch: a cream rubber ball with six round panels, one on each axis, opposite panels alike (any view shows all three).
	patch=table.freeze({texture="rbxassetid://98240177045140",color="#F4E8CF",material="Rubber",fallback="SmoothPlastic",bands={},discs={
		{axis=Vector3.xAxis,color="#E8785A"},{axis=-Vector3.xAxis,color="#E8785A"},
		{axis=Vector3.yAxis,color="#7FB8A4"},{axis=-Vector3.yAxis,color="#7FB8A4"},
		{axis=Vector3.zAxis,color="#F2C14E"},{axis=-Vector3.zAxis,color="#F2C14E"}},
		disc=Vector2.new(.06,1.15),discMaterial="SmoothPlastic",proud=.02}),
	-- Stripe: a sky rubber ball with two crossed cream bands and a deep blue cap on each crossing.
	stripe=table.freeze({texture="rbxassetid://85165996292575",color="#6FB6E8",material="Rubber",fallback="SmoothPlastic",bands={
		{offset=0,width=.5,across=2.44,color="#F4E8CF",material="Rubber"},
		{offset=0,width=.5,across=2.44,color="#F4E8CF",material="Rubber",turn=QUARTER}},
		discs={{axis=Vector3.yAxis,color="#3F86C4"},{axis=-Vector3.yAxis,color="#3F86C4"}},
		disc=Vector2.new(.06,.7),discMaterial="Rubber",proud=.04}), -- the caps sit on the bands' rims (1.22)
})
-- Pure: the parts a ball is drawn with (its body, bands and discs; the shadow is apart). Textured (`textured`, or
-- Look.Textured when nil): the body alone.
function Look.partCount(id,textured)
	local kind=Look.Kinds[id]
	if textured==nil then textured=Look.Textured end
	if textured and kind.texture then return 1 end
	return 1+#kind.bands+#(kind.discs or {})
end
-- Pure: a SpecialMesh scales along the body's own axes, but a textured body spins, so a squash along world up is
-- spread over its axes by how much each one points up: exact when one axis is up; with no axis near up it fades to
-- a round ball rather than tilting. Returns the per-axis scale and the squashed ball's half-height over R (1 - squash
-- when exact), so the centre can drop just enough to keep the ball on the ground.
function Look.squashAxes(rotation,squash)
	local up=rotation:VectorToObjectSpace(Vector3.yAxis)
	local wide,low=1+squash*.5,1-squash
	local u=Vector3.new(up.X*up.X,up.Y*up.Y,up.Z*up.Z)
	local axes=Vector3.one*wide+u*(low-wide)
	local tall=math.sqrt(axes.X*axes.X*u.X+axes.Y*axes.Y*u.Y+axes.Z*axes.Z*u.Z)
	return axes,tall
end
-- Pure: a disc's frame in the ball's spin frame: its cylinder axis (local X) along `axis`, its outer face `proud` over
-- the surface.
function Look.discFrame(axis,thick,proud)
	local d=Balls.Radius+proud-thick/2
	local up=if math.abs(axis.Y)>.9 then Vector3.xAxis else Vector3.yAxis
	return CFrame.fromMatrix(axis*d,axis,up,axis:Cross(up))
end
Look.ShadowColor="#2E2A20"
Look.ShadowAlpha=.55       -- transparency on the ground
Look.ShadowFade=8          -- studs over the ground at which it is faintest

local function part(name,shape,size,color,mat)
	local p=Instance.new("Part")
	p.Name=name;p.Shape=shape;p.Size=size;p.Color=Color3.fromHex(color);p.Material=mat
	p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
	p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
	return p
end

function Look.build(id,parent)
	local kind=Look.Kinds[id]
	local R=Balls.Radius
	local model=Instance.new("Model");model.Name="BumbleBall_"..id
	if Look.Textured and kind.texture then return Look.buildTextured(id,kind,model,parent)end
	local body=part("Body",Enum.PartType.Ball,Vector3.one*R*2,kind.color,material(kind.material,material(kind.fallback or "Fabric",Enum.Material.Fabric)))
	body.Parent=model
	local mesh=nil
	if Look.MeshSquash then mesh=Instance.new("SpecialMesh");mesh.MeshType=Enum.MeshType.Sphere;mesh.Parent=body end
	local bands={}
	for i,band in ipairs(kind.bands)do
		-- A disc through the ball, a hair wider than the ball's section there: only its rim shows, as a band.
		local d=band.across or 2*math.sqrt(math.max(0,R*R-band.offset*band.offset))+.05
		local size=Vector3.new(band.width,d,d)
		local p=part("Band"..i,Enum.PartType.Cylinder,size,band.color,material(band.material,Enum.Material.Wood))
		p.Parent=model
		table.insert(bands,{part=p,offset=(band.turn or CFrame.identity)*CFrame.new(band.offset,0,0),size=size})
	end
	for i,disc in ipairs(kind.discs or {})do
		local flat=disc.size or kind.disc
		local size=Vector3.new(flat.X,flat.Y,flat.Y)
		local p=part("Disc"..i,Enum.PartType.Cylinder,size,disc.color,material(kind.discMaterial,Enum.Material.SmoothPlastic))
		p.Parent=model
		table.insert(bands,{part=p,offset=Look.discFrame(disc.axis,flat.X,kind.proud),size=size})
	end
	local shadow=part("Shadow",Enum.PartType.Cylinder,Vector3.new(.06,R*1.9,R*1.9),Look.ShadowColor,Enum.Material.SmoothPlastic)
	shadow.Transparency=Look.ShadowAlpha
	shadow.Parent=model
	local self=setmetatable({id=id,model=model,body=body,mesh=mesh,bands=bands,shadow=shadow,spin=CFrame.identity,turns=0,scale=1,parent=parent},Look)
	self.parts={body}
	for _,band in ipairs(bands)do table.insert(self.parts,band.part)end
	table.insert(self.parts,shadow)
	model.Parent=parent
	return self
end

-- One textured sphere and the blob shadow. TextureId before MeshType (setting TextureId flips MeshType to
-- FileMesh); a white body and VertexColor 1,1,1 so the colour map shows true.
function Look.buildTextured(id,kind,model,parent)
	local R=Balls.Radius
	local body=part("Body",Enum.PartType.Block,Vector3.one*R*2,"#FFFFFF",material(Look.TexturedMaterial,Enum.Material.SmoothPlastic))
	body.Parent=model
	local mesh=Instance.new("SpecialMesh")
	mesh.MeshId=Look.MeshId;mesh.TextureId=kind.texture;mesh.MeshType=Enum.MeshType.FileMesh
	mesh.VertexColor=Vector3.one;mesh.Scale=Vector3.one*R*2/Look.MeshSize
	mesh.Parent=body
	local shadow=part("Shadow",Enum.PartType.Cylinder,Vector3.new(.06,R*1.9,R*1.9),Look.ShadowColor,Enum.Material.SmoothPlastic)
	shadow.Transparency=Look.ShadowAlpha
	shadow.Parent=model
	local self=setmetatable({id=id,kind=kind,model=model,body=body,mesh=mesh,textured=true,bands={},shadow=shadow,spin=CFrame.identity,
		turns=0,scale=1,parent=parent,unit=Look.MeshSize},Look)
	self.parts={body,shadow}
	model.Parent=parent
	Look.live[self]=true
	Look.retryPlain()
	if Look.failed[Look.MeshId]or Look.failed[kind.texture]then self:plain()end
	Look.watch(self)
	return self
end
-- Code review (beta 61): an uploaded mesh or texture that fails to load (permission, moderation, a slow fetch) must
-- never leave an invisible ball; a failed id turns every textured ball that uses it into a plain sphere in its kind's
-- colour (still squashes and spins).
-- Beta 61 row 9 ("the balls ... are no longer there"): the first probe trusted PreloadAsync's callback on the raw id
-- strings, which answers Failure for the mesh and every map even when they load and draw (Studio Play 2026-11-30:
-- callback Failure, GetAssetFetchStatus Success), so every ball went plain; and plain() set MeshType Sphere before
-- clearing TextureId, which flips it straight back to FileMesh on Fable's 240-wide mesh at Scale 1: a ball 240 studs
-- across round the camera, its faces culled, so nothing showed. Now the verdict is the engine's own fetch status per
-- id (Look.verdict), polled until Success, Failure or TimedOut (or Look.ProbeWait, then plain); plain() swaps in a
-- fresh SpecialMesh Sphere, so no FileMesh is left behind.
Look.live=setmetatable({},{__mode="k"})
Look.failed={}
Look.loaded={}
Look.pending={}
Look.waitingPlain=setmetatable({},{__mode="k"}) -- looks whose plain() found no parent (retried on the next build)
-- The waiting looks again (each build calls it): plain once parented; a destroyed one is dropped.
function Look.retryPlain()
	for look in pairs(Look.waitingPlain)do
		if look.destroyed then Look.waitingPlain[look]=nil else pcall(look.plain,look)end
	end
end
Look.ProbeWait=12  -- seconds a mesh or map may sit unloaded before its balls go plain (code review: was 45)
Look.ProbePoll=.5
-- Pure: what a ContentProvider fetch status means for a textured ball: "ok", "fail" or "wait" (None, Loading).
function Look.verdict(status)
	if status==Enum.AssetFetchStatus.Success then return "ok"end
	if status==Enum.AssetFetchStatus.Failure or status==Enum.AssetFetchStatus.TimedOut then return "fail"end
	return "wait"
end
-- An id that failed: every live textured ball using it goes plain, and later builds start plain.
function Look.fail(contentId)
	Look.failed[contentId]=true
	for look in pairs(Look.live)do
		if contentId==Look.MeshId or look.kind.texture==contentId then pcall(look.plain,look)end
	end
end
-- One poll of the waiting ids (`status(id)` the fetch status, `now` the clock): settles each one ok or failed.
-- Answers whether any id is still waiting.
function Look.settle(status,now)
	for id,deadline in pairs(Look.pending)do
		local ok,value=pcall(status,id)
		local verdict=if ok then Look.verdict(value)else "wait"
		if verdict=="ok"then Look.pending[id]=nil;Look.loaded[id]=true
		elseif verdict=="fail"or now>=deadline then Look.pending[id]=nil;Look.fail(id)end
	end
	return next(Look.pending)~=nil
end
-- Pure: the ids of a look that are not settled (loaded or failed) and not already waiting; they start waiting now.
-- Answers whether any did (code review: a build whose ids are settled or already asked for starts no PreloadAsync).
function Look.claim(ids,now)
	local fresh=false
	for _,id in ipairs(ids)do
		if not Look.loaded[id]and not Look.failed[id]and not Look.pending[id]then Look.pending[id]=now+Look.ProbeWait;fresh=true end
	end
	return fresh
end
function Look.watch(look)
	local ContentProvider=game:GetService("ContentProvider")
	-- Ask for the mesh's content through the instance (the engine fetches its MeshId and TextureId), once per id; the
	-- callback's statuses are not used.
	if Look.claim({Look.MeshId,look.kind.texture},os.clock())then
		task.spawn(function()pcall(function()ContentProvider:PreloadAsync({look.mesh})end)end)
	end
	if Look.probing or not next(Look.pending)then return end
	Look.probing=true
	local function status(id)return ContentProvider:GetAssetFetchStatus(id)end
	local function poll()
		if Look.settle(status,os.clock())then task.delay(Look.ProbePoll,poll)else Look.probing=false end
	end
	task.delay(Look.ProbePoll,poll)
end
-- A plain sphere in the kind's colour: a fresh SpecialMesh Sphere (no MeshId, no TextureId), sized by the part.
function Look:plain()
	if not self.textured or self.isPlain then return end
	if not self.body.Parent then
		-- code review: a body with no parent (between parents) goes plain once it is parented (its AncestryChanged), or
		-- at the latest on the next build (Look.retryPlain); it never stays textured on a failed id
		Look.waitingPlain[self]=true
		if not self.plainWait then
			pcall(function()
				self.plainWait=self.body.AncestryChanged:Connect(function()if self.body.Parent then self:plain()end end)
			end)
		end
		return
	end
	Look.waitingPlain[self]=nil
	if self.plainWait then self.plainWait:Disconnect();self.plainWait=nil end
	self.isPlain=true
	local old=self.mesh
	local mesh=Instance.new("SpecialMesh")
	mesh.MeshType=Enum.MeshType.Sphere
	mesh.Scale=Vector3.one*math.max(.01,self.scale or 1)
	self.mesh=mesh
	if old then old:Destroy()end
	mesh.Parent=self.body
	self.body.Color=Color3.fromHex(self.kind.color)
	self.body.Material=material(self.kind.material,material(self.kind.fallback or "Fabric",Enum.Material.Fabric))
	self.unit=Balls.Radius*2
end

-- Roll the bands (textured: the whole body) with travel: `delta` is the drawn move since the last frame.
function Look:roll(delta)
	local along=Vector3.new(delta.X,0,delta.Z)
	local distance=along.Magnitude
	if distance<1e-4 then return end
	local axis=Vector3.yAxis:Cross(along/distance)
	self.spin=CFrame.fromAxisAngle(axis,distance/Balls.Radius)*self.spin
	self.turns+=1
	if self.turns>=120 then self.turns=0;self.spin=self.spin:Orthonormalize()end
end

-- Draw at `position` (the ball's centre), fade `scale`, vertical `squash` (0..), the ground's height under it.
function Look:draw(position,scale,squash,groundY)
	if self.textured then return self:drawTextured(position,scale,squash,groundY)end
	local R=Balls.Radius
	squash=if self.mesh then squash else 0
	if scale~=self.scale then
		self.scale=scale
		local s=math.max(.01,scale)
		if not self.mesh then self.body.Size=Vector3.one*R*2*s end
		for _,band in ipairs(self.bands)do band.part.Size=band.size*s end
		self.shadow.Size=Vector3.new(.06,R*1.9*s,R*1.9*s)
	end
	if self.mesh then
		local s=math.max(.01,scale)
		self.mesh.Scale=Vector3.new((1+squash*.5)*s,(1-squash)*s,(1+squash*.5)*s)
	end
	local centre=position-Vector3.new(0,R*squash*scale,0)
	local frames={CFrame.new(centre)}
	local turned=CFrame.new(centre)*self.spin
	-- An off-centre piece (a disc, wicker's side bands) rides the squashed, faded surface: its spot from the centre is
	-- scaled like the body (Patch's panels never float over an 18% squash or a shrinking fade).
	local s=math.max(.01,scale)
	local wide,low=(1+squash*.5)*s,(1-squash)*s
	for _,band in ipairs(self.bands)do
		local f=turned*band.offset
		local v=f.Position-centre
		if v.Magnitude<1e-4 then table.insert(frames,f)
		else table.insert(frames,f.Rotation+centre+Vector3.new(v.X*wide,v.Y*low,v.Z*wide))end
	end
	local lift=math.max(0,position.Y-R-groundY)
	table.insert(frames,CFrame.new(position.X,groundY+.04,position.Z)*CFrame.Angles(0,0,math.pi/2))
	self.shadow.Transparency=Look.ShadowAlpha+(1-Look.ShadowAlpha)*math.clamp(lift/Look.ShadowFade,0,.8)
	workspace:BulkMoveTo(self.parts,frames,Enum.BulkMoveMode.FireCFrameChanged)
end
-- The textured body: the whole sphere spins (its spin frame turned by Look.MeshTurn); the squash rides its axes
-- (Look.squashAxes) and the centre drops by what the squash takes off its height, so it stays on the ground.
function Look:drawTextured(position,scale,squash,groundY)
	local R=Balls.Radius
	local s=math.max(.01,scale)
	if scale~=self.scale then
		self.scale=scale
		self.shadow.Size=Vector3.new(.06,R*1.9*s,R*1.9*s)
	end
	local rotation=self.spin*Look.MeshTurn
	local axes,tall=Look.squashAxes(rotation,squash)
	self.mesh.Scale=axes*(s*R*2/(self.unit or Look.MeshSize))
	local centre=position-Vector3.new(0,R*(1-tall)*s,0)
	local lift=math.max(0,position.Y-R-groundY)
	self.shadow.Transparency=Look.ShadowAlpha+(1-Look.ShadowAlpha)*math.clamp(lift/Look.ShadowFade,0,.8)
	workspace:BulkMoveTo(self.parts,{CFrame.new(centre)*rotation,
		CFrame.new(position.X,groundY+.04,position.Z)*CFrame.Angles(0,0,math.pi/2)},Enum.BulkMoveMode.FireCFrameChanged)
end
function Look:show(on)
	local want=if on then self.parent else nil
	if self.model.Parent~=want then self.model.Parent=want end
end
function Look:destroy()
	self.destroyed=true
	Look.live[self]=nil;Look.waitingPlain[self]=nil
	if self.plainWait then self.plainWait:Disconnect();self.plainWait=nil end
	self.model:Destroy()
end
return Look
