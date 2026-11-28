-- The Hidden Grove round the island (artifacts/qa-2026-11-28-grove: GROVE-MOCKUP, GROVE-BUILD-PLAN, ARCH-REVIEW-GROVE).
-- Client only and looks only, like the rest of the Aero layer. AeroWorld runs it inside its own lifecycle (ARCH-REVIEW-
-- GROVE 1: the same room binding and turn tokens): built in World:bind after the kit and additions while Aero is on and
-- the Alive `grove` switch is on (Shared.Grove.on), dropped in World:disable, a room change or the switch going off.
--   * the ring: Shared.WorldGrove's meshes cloned from ReplicatedStorage.GroveKit's templates (Shared.Grove.Templates;
--     the server copies them there only where the Aero and grove ceilings pass) into the workspace folder EggDropGrove,
--     never inside EggDropLounge (World:paint recolours Beams there, WindClient scans its folders). Anchored, nothing
--     collides, is queried or touched, nothing casts a shadow. A mesh with `center` stands once at its bounds centre; an
--     instanced one (giants, crowns) stands at each `instances` row (pivot, yaw, scale). Unless turnApplied (the turn is
--     baked), every part takes the import's pi turn about Y after its position and yaw (AeroKit.Turn; the manifest's
--     importTurn recipes; the fbx-import-pi-turn rule). A mesh whose maxLevel is under the budget level is not built,
--     and is taken down when the level rises (it never comes back down).
--   * the gorge falls: the GV_Falls mesh is the water; over each data fall one flat moving Beam (the server sheets' look,
--     WorldV7Data.fallTexture), only at level 0 on a device that is not touch-only (12 draws: the phone budget keeps
--     the mesh alone); still under Reduced Motion. Beta 46 note 2: the sheet bows out ahead of its top-to-bottom chord
--     (build_world_grove.py's ease-out profile), so each beam is bent onto it (GroveWorld.fallCurve: the profile's exact
--     quadratic as the Beam's cubic, CurveSize0/1) and held Falls.out in front along the sheet's own normal.
--   * the light: GroveLight (rays, motes, bubbles, lanterns, the sun gate's SunRays multiplier).
--   * the backdrop: what the grove replaces (Shared.Grove.hides: the data's hides plus Sky Falls' server sheet and cloud
--     foam) is hidden in GroveWorld's own records on AeroWorld's writer, never in the kit's (dropKit restores all of its
--     own): parts and their Texture and Decal children by LocalTransparencyModifier 1 (Transparency has three writers),
--     parts also CanCollide and CanQuery false (client side only), WaterFlow beams and emitters by Enabled false, and the
--     part attribute GroveHidden so WorldMotion stops stepping it. Re-applied in AeroWorld's late pass (streaming
--     re-creates parts; records of what left are pruned first) and put back exactly when the grove goes (an emitter in
--     the current Reduced Motion state).
-- The data contract and its rules are Shared.Grove's; this refuses to build (and the backdrop stays) on any problem.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Rules=require(Shared:WaitForChild("Grove"))
local Light=require(script.Parent:WaitForChild("GroveLight"))
local GroveWorld={}
GroveWorld.Folder=Rules.Folder
GroveWorld.Templates=Rules.Templates
GroveWorld.Turn=CFrame.Angles(0,math.pi,0)
GroveWorld.Hidden="GroveHidden" -- the part attribute WorldMotion skips
-- Beta 46 notes (shot-77): the falls mesh was opaque white Plastic, so it read as a white plane over the moving
-- beams. It is now a pale aqua, part see-through water sheet. The straight beams ran ~1 stud in front of the chord while
-- the sheet bulges 3.5 to 4.2 studs past it mid-fall, so the sheet covered them; the beams now follow the sheet's curve
-- (fallCurve) `out` in front of it, in `segments` pieces. While the moving layer is up the sheet is thinner still
-- (`withBeams`), so the beams read through wherever the two sort the other way; alone (phones, level 1+) it keeps
-- `transparency`.
GroveWorld.Falls=table.freeze({speed=1.3,length=8,out=.45,segments=10})
GroveWorld.FallSheet=table.freeze({color=Color3.fromHex("#BFEFFF"),material=Enum.Material.SmoothPlastic,transparency=.32,withBeams=.5})

-- Pure: the falls' moving layer shows only at level 0 off touch-only devices.
function GroveWorld.fallsOn(level,phone)return(level or 0)<1 and not phone end
-- Pure: a fall's normal (flattened, unit) and its across (horizontal, at right angles: the beam's width direction).
function GroveWorld.fallAxes(fall)
	local n=Vector3.new(fall.normal[1],0,fall.normal[3]).Unit
	return n,Vector3.new(n.Z,0,-n.X)
end

local function vector(list)return Vector3.new(list[1],list[2],list[3])end
-- Pure: a fall's sheet as the Beam's cubic. scripts/build_world_grove.py (build_falls) draws each sheet from its top to
-- its bottom with the horizontal run eased out (1-(1-s)^2) and the drop linear: exactly the quadratic Bezier P0 = top,
-- P1 = (the bottom's X and Z, the middle's Y), P2 = bottom. As a cubic its handles are C1 = P0 + 2/3 (P1 - P0) and
-- C2 = P2 + 2/3 (P1 - P2). Every point is pushed `out` along the sheet's own front normal there (the tangent turned up
-- toward the garden in the plane of the fall's normal and up: the normal itself at the foot, up and out at the lip), an
-- offset curve that is exact at the ends and within a hair between for out << the run. Returns {p0, c1, c2, p3, t0, t1,
-- size0, size1}: the beam's end points, its handles, the unit tangents at its ends (Attachment0's Axis, Attachment1's
-- Axis) and the CurveSize0/1 that put the handles where they belong (Roblox: P1 = A0 + Axis0 x CurveSize0, P2 = A1 -
-- Axis1 x CurveSize1). `at(s)` evaluates the sheet itself (no offset), for specs.
function GroveWorld.fallCurve(fall,out)
	out=out or GroveWorld.Falls.out
	local top,bottom=vector(fall.top),vector(fall.bottom)
	local mid=Vector3.new(bottom.X,(top.Y+bottom.Y)/2,bottom.Z)
	local c1=top+(mid-top)*(2/3)
	local c2=bottom+(mid-bottom)*(2/3)
	local normal=GroveWorld.fallAxes(fall)
	local up=Vector3.yAxis
	-- The front of the sheet at a tangent t (in the normal / up plane): t turned a quarter toward +normal and +up.
	local function front(t)
		local a,b=t:Dot(normal),t:Dot(up)
		local f=normal*(-b)+up*a
		if f.Magnitude<1e-6 then return normal end
		f=f.Unit
		return if f:Dot(normal)<0 then -f else f
	end
	local t0=(c1-top).Unit
	local t1=(bottom-c2).Unit
	local f0,f1=front(t0),front(t1)
	local p0,p3=top+f0*out,bottom+f1*out
	local h1,h2=c1+f0*out,c2+f1*out
	local function at(s)
		local u=1-s
		return top*(u*u*u)+c1*(3*u*u*s)+c2*(3*u*s*s)+bottom*(s*s*s)
	end
	return {p0=p0,c1=h1,c2=h2,p3=p3,t0=t0,t1=t1,size0=(h1-p0):Dot(t0),size1=(p3-h2):Dot(t1),front0=f0,front1=f1,at=at}
end
-- turnApplied false: the import's turn is not in the geometry, so the part carries it.
local function turnOf(data)return if data.turnApplied then CFrame.identity else GroveWorld.Turn end

-- Pure: a placed mesh's CFrame and Size.
function GroveWorld.placedFrame(mesh,turn)
	return CFrame.new(vector(mesh.center))*(turn or CFrame.identity),vector(mesh.size)
end
-- Pure: an instanced mesh on its row: pivotToCentre is the bounds centre from the pivot at scale 1, before the yaw.
function GroveWorld.instanceFrame(row,mesh,turn)
	local yaw=CFrame.Angles(0,row.yaw,0)
	local centre=vector(row.pivot)+yaw:VectorToWorldSpace(vector(mesh.pivotToCentre)*row.scale)
	return CFrame.new(centre)*yaw*(turn or CFrame.identity),vector(mesh.size)*row.scale
end
-- Pure: every part the ring stands at a level: {{name, cframe, size, mesh, instance}} in a fixed order (placed meshes
-- by name, then the instances in data order).
function GroveWorld.layout(data,level)
	local turn=turnOf(data)
	local out={}
	local names={}
	for name,mesh in pairs(data.meshes)do if mesh.center then table.insert(names,name)end end
	table.sort(names)
	for _,name in ipairs(names)do
		local mesh=data.meshes[name]
		if mesh.maxLevel>=level then
			local cframe,size=GroveWorld.placedFrame(mesh,turn)
			table.insert(out,{name=name,cframe=cframe,size=size,mesh=mesh})
		end
	end
	for index,row in ipairs(data.instances)do
		local mesh=data.meshes[row.mesh]
		if mesh.maxLevel>=level then
			local cframe,size=GroveWorld.instanceFrame(row,mesh,turn)
			table.insert(out,{name=row.mesh,cframe=cframe,size=size,mesh=mesh,instance=index})
		end
	end
	return out
end
-- Pure: the lantern kind of a lantern mesh: "vertex" for one that carries both in its vertex colours (kind "glow": the
-- grove's GV_Glow__glow), its own warm or aqua, a name that says which, else the nearest data lantern's.
function GroveWorld.lanternKind(data,name,cframe)
	local mesh=data.meshes[name]
	if mesh.kind=="glow"then return "vertex"end
	if mesh.kind=="warm"or mesh.kind=="aqua"then return mesh.kind end
	if string.find(string.lower(name),"aqua",1,true)then return "aqua"end
	if string.find(string.lower(name),"warm",1,true)then return "warm"end
	local best,kind=math.huge,"warm"
	for _,lantern in ipairs(data.lanterns)do
		local d=(vector(lantern.pos)-cframe.Position).Magnitude
		if d<best then best,kind=d,lantern.kind end
	end
	return kind
end

local function inert(p)
	p.Anchored=true
	p.CanCollide=false
	p.CanQuery=false
	p.CanTouch=false
	p.CastShadow=false
end

-- options: data (WorldGrove), templates (GroveKit), parent (workspace), level, reduced, phone, fallTexture, and
-- GroveLight's: hour, daylight, camera, setSunRays, connect, now, warn. Returns {folder, data, parts, light, moatY,
-- setLevel(level), still(reduced), destroy()} or throws (bad data, a missing template): AeroWorld catches it and keeps
-- the floating island.
function GroveWorld.build(options)
	local data,templates=options.data,options.templates
	local ok,problem=Rules.validate(data)
	assert(ok,"grove data: "..tostring(problem))
	assert(templates~=nil,"no grove templates")
	local level=options.level or 0
	local folder=Instance.new("Folder")
	folder.Name=GroveWorld.Folder
	local parts,lanterns={},{}
	local built,result=pcall(function()
		for _,row in ipairs(GroveWorld.layout(data,level))do
			local template=templates:FindFirstChild(row.name)
			assert(template and template:IsA("MeshPart"),"grove template missing: "..tostring(row.name))
			local p=template:Clone()
			inert(p)
			p.Size,p.CFrame=row.size,row.cframe
			p:SetAttribute("WorldMesh",true)
			p:SetAttribute("GroveMaxLevel",row.mesh.maxLevel)
			if row.instance then p:SetAttribute("GroveInstance",row.instance)end
			if string.match(row.name,"__fall$")then
				local S=GroveWorld.FallSheet
				p.Color,p.Material=S.color,S.material
				p.Transparency=if #data.falls>0 and GroveWorld.fallsOn(level,options.phone)then S.withBeams else S.transparency
				p:SetAttribute("GroveFallSheet",true)
			end
			p.Parent=folder
			table.insert(parts,p)
			if Rules.LanternRoles[row.mesh.role]then
				table.insert(lanterns,{part=p,kind=GroveWorld.lanternKind(data,row.name,row.cframe),material=p.Material,color=p.Color})
			end
		end
		-- The gorge falls' moving layer: one holder at the origin, a flat beam a fall. A Beam lays its width along its
		-- attachments' SecondaryAxis, so that is the sheet's across (world up would stand it edge-on: the
		-- roblox-beam-orientation rule). Axis is the curve's tangent at each end (CurveSize bends along it), so the beam
		-- bows with the sheet, `out` in front of it (fallCurve).
		local falls={}
		if #data.falls>0 and GroveWorld.fallsOn(level,options.phone)then
			local anchor=Instance.new("Part")
			anchor.Name="GroveFalls"
			inert(anchor)
			anchor.Transparency=1
			anchor.Size=Vector3.new(.2,.2,.2)
			anchor.CFrame=CFrame.new()
			anchor.Parent=folder
			for _,fall in ipairs(data.falls)do
				local _,across=GroveWorld.fallAxes(fall)
				local curve=GroveWorld.fallCurve(fall)
				local function attach(at,tangent)
					local a=Instance.new("Attachment")
					a.CFrame=CFrame.fromMatrix(at,tangent,across)
					a.Parent=anchor
					return a
				end
				local beam=Instance.new("Beam")
				beam.Name=fall.name
				beam.Attachment0,beam.Attachment1=attach(curve.p0,curve.t0),attach(curve.p3,curve.t1)
				beam.CurveSize0,beam.CurveSize1=curve.size0,curve.size1
				beam.Width0,beam.Width1=fall.width0,fall.width1
				beam.FaceCamera=false
				if options.fallTexture then beam.Texture=options.fallTexture end
				beam.TextureMode=Enum.TextureMode.Wrap
				beam.TextureLength=GroveWorld.Falls.length
				beam.TextureSpeed=if options.reduced then 0 else GroveWorld.Falls.speed
				beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.4),NumberSequenceKeypoint.new(.9,.4),NumberSequenceKeypoint.new(1,.85)})
				beam.LightInfluence=1
				beam.Segments=GroveWorld.Falls.segments
				beam.Parent=anchor
				table.insert(falls,beam)
			end
		end
		local groundY=options.groundY
		if groundY==nil then groundY=require(Shared:WaitForChild("HollowWorldLayout")).groundY end
		local light=Light.build({parent=folder,data=data,lanterns=lanterns,level=level,reduced=options.reduced,phone=options.phone,
			groundY=groundY or nil,
			hour=options.hour,daylight=options.daylight,camera=options.camera,setSunRays=options.setSunRays,connect=options.connect,
			now=options.now,warn=options.warn})
		return{falls=falls,light=light}
	end)
	if not built then
		pcall(function()folder:Destroy()end)
		error(result,0)
	end
	folder.Parent=options.parent
	local handle={folder=folder,data=data,parts=parts,light=result.light,falls=result.falls,lanterns=lanterns,
		moatY=data.moat.surfaceY,level=level,reduced=options.reduced==true}
	-- The level only rises: what it now drops is taken down (and its lantern record with it).
	function handle.setLevel(next)
		if type(next)~="number"or next<=handle.level then return end
		handle.level=next
		if not GroveWorld.fallsOn(next)and #handle.falls>0 then
			local anchor=handle.falls[1].Parent
			table.clear(handle.falls)
			pcall(function()anchor:Destroy()end)
			-- The sheet alone again: its own see-through.
			for _,p in ipairs(parts)do
				if p:GetAttribute("GroveFallSheet")then p.Transparency=GroveWorld.FallSheet.transparency end
			end
		end
		for i=#parts,1,-1 do
			local p=parts[i]
			if(p:GetAttribute("GroveMaxLevel")or 2)<next then
				table.remove(parts,i)
				for k=#lanterns,1,-1 do if lanterns[k].part==p then table.remove(lanterns,k)end end
				pcall(function()p:Destroy()end)
			end
		end
		handle.light.update({level=next})
	end
	function handle.still(reduced)
		reduced=reduced==true
		if reduced==handle.reduced then return end
		handle.reduced=reduced
		for _,beam in ipairs(handle.falls)do beam.TextureSpeed=if reduced then 0 else GroveWorld.Falls.speed end
		handle.light.update({reduced=reduced})
	end
	function handle.destroy()
		pcall(handle.light.destroy)
		pcall(function()folder:Destroy()end)
	end
	return handle
end

-- The backdrop the grove replaces, hidden through AeroWorld's writer: set(records, item, key, value) (World:set, which
-- keeps the first value for restore). folders: AeroWorld's watched {World, WaterFlow}. Safe to repeat (unchanged writes
-- are skipped); returns how many items it holds hidden.
function GroveWorld.hideBackdrop(set,records,folders,names)
	local count=0
	local meshes=folders.World
	local flow=folders.WaterFlow
	local wanted={}
	for _,name in ipairs(names)do wanted[name]=true end
	for _,name in ipairs(names)do
		local part=meshes and meshes:FindFirstChild(name)
		if part and part:IsA("BasePart")then
			set(records,part,"LocalTransparencyModifier",1)
			-- Invisible is not gone: the camera's occlusion (Poppercam reads Transparency, not the modifier), route raycasts
			-- and Dash would still hit a hidden islet or drift rock. Client side only (the server's copy still collides),
			-- recorded and put back exactly like the modifier. CanCollide first: CanQuery only takes while it is off.
			set(records,part,"CanCollide",false)
			set(records,part,"CanQuery",false)
			set(records,part,"@"..GroveWorld.Hidden,true)
			count+=1
			for _,child in ipairs(part:GetChildren())do
				if child:IsA("Decal")or child:IsA("Texture")then set(records,child,"LocalTransparencyModifier",1);count+=1 end
			end
		end
	end
	for _,item in ipairs(flow and flow:GetDescendants()or {})do
		if wanted[item.Name]and(item:IsA("Beam")or item:IsA("ParticleEmitter"))then
			set(records,item,"Enabled",false)
			-- WorldMotion switches the WaterFlow emitters back on when Reduced Motion goes off: it skips these.
			set(records,item,"@"..GroveWorld.Hidden,true)
			count+=1
		end
	end
	return count
end
-- Streaming re-creates parts: a record whose item has left the room (inside(item) false: its part's Parent is nil, or
-- the item went with it) is given back (restore, best effort) and dropped, so the records never grow. Returns how many.
function GroveWorld.prune(records,inside,restore)
	local gone={}
	for item in pairs(records)do
		local ok,kept=pcall(inside,item)
		if not(ok and kept)then table.insert(gone,item)end
	end
	for _,item in ipairs(gone)do
		if restore then pcall(restore,records,item)end
		records[item]=nil
	end
	return #gone
end
-- Before the backdrop is given back: a hidden emitter returns in the CURRENT Reduced Motion state (WorldMotion owns
-- them: on unless reduced), not the Enabled it had when hidden (Reduced Motion may have changed since; WorldMotion
-- skips a hidden one at its switch). Beams keep their own (WorldMotion never switches them).
function GroveWorld.settleBackdrop(records,reduced)
	for item,record in pairs(records)do
		if record.was and record.was.Enabled~=nil then
			local ok,emitter=pcall(function()return item:IsA("ParticleEmitter")end)
			if ok and emitter then record.was.Enabled=not reduced end
		end
	end
end
return GroveWorld
