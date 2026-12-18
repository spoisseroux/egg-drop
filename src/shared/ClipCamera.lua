-- Clip director v1: the camera solver (Fable's CLIP-DIRECTOR-BRIEF section 2: "cameras are solved, not keyed"). Pure
-- maths on Vector3 / CFrame, no services: scripts/ClipCamera.spec.lua runs it offline. ClipDirector writes its poses at
-- RenderPriority.Last + 10 (never CameraType).
--   subject  {base (Vector3, the ground point), height, width (studs), look (Vector3, the way it faces), eye (fraction
--            of the height the eyes sit at; default Eye), kind ("pal" keeps the lens at or under the eye line)}
--   pose     {position, aim, fov}: the camera at `position` looking at `aim`, vertical field of view `fov` degrees
--   aspect   the frame's width / height: 9/16 or 16/9 (Roblox's FieldOfView is vertical, so a 9:16 slice of a wide
--            window has the same vertical lens: the solve is the same for the window and the slice)
-- The vertical rule (rule 8): the eye line sits EyeLine up from the bottom of the frame (55-62%), for both shapes, so
-- a 16:9 take keeps its middle 9:16 slice usable (rule 9). The subject stays centred left to right for the same reason.
local Cam={}
Cam.EyeLine=.585   -- of the frame's height, from the bottom (Fable: 55 to 62%)
Cam.Eye=.62        -- of a pal's height: where its eyes sit (the round babies' faces sit high)
Cam.BelowMax=5     -- degrees: the lens at the pal's eye height or up to this far below it (rule 3)
Cam.Iterations=5   -- the size solve's refinements (each one rescales the distance by measured / wanted)
local UP=Vector3.new(0,1,0)

local function tan(deg)return math.tan(math.rad(deg)/2)end
-- Rodrigues: v turned `angle` radians about the unit `axis`.
local function rotate(v,axis,angle)
	local c,s=math.cos(angle),math.sin(angle)
	return v*c+axis:Cross(v)*s+axis*axis:Dot(v)*(1-c)
end
Cam.rotate=rotate
local function flat(v)
	local f=Vector3.new(v.X,0,v.Z)
	if f.Magnitude<1e-6 then return Vector3.new(0,0,-1)end
	return f.Unit
end

-- Eases: u in [0, 1] -> [0, 1], both ends exact. "inout" sine (rule 4), "quad" quad in-out, "land" quint out (a
-- landing: a tilt ending on the egg, a push ending on a face), "whip" a fast quad in-out.
Cam.Eases={
	inout=function(u)return(1-math.cos(math.pi*u))/2 end,
	quad=function(u)return if u<.5 then 2*u*u else 1-(-2*u+2)^2/2 end,
	land=function(u)return 1-(1-u)^5 end,
	whip=function(u)return if u<.5 then 2*u*u else 1-(-2*u+2)^2/2 end,
}
function Cam.ease(kind,u)
	u=math.clamp(tonumber(u)or 0,0,1)
	if u<=0 then return 0 end
	if u>=1 then return 1 end
	return(Cam.Eases[kind]or Cam.Eases.inout)(u)
end
local function lerp(a,b,t)return a+(b-a)*t end

-- The eye point of a subject.
function Cam.eye(subject)
	return subject.base+UP*(subject.height*(subject.eye or Cam.Eye))
end
-- The aim that puts `eye` EyeLine up the frame from a camera at `position` with this lens: the axis pitched below the
-- eye by atan((2 EyeLine - 1) tan(fov / 2)).
function Cam.aimFor(position,eye,fov,line)
	line=line or Cam.EyeLine
	local toEye=eye-position
	local d=toEye.Magnitude
	if d<1e-4 then return eye end
	local dir=toEye/d
	local alpha=math.atan((2*line-1)*tan(fov))
	local side=dir:Cross(UP)
	if side.Magnitude<1e-6 then return eye end
	return position+rotate(dir,side.Unit,-alpha)*d
end
function Cam.cframe(pose)return CFrame.lookAt(pose.position,pose.aim)end

-- Where a point lands in the frame: x, y in [-1, 1] (centre 0), and whether it is in front of the lens.
function Cam.project(cf,fov,aspect,point)
	local p=cf:PointToObjectSpace(point)
	local depth=-p.Z
	if depth<=1e-6 then return 0,0,false end
	local t=tan(fov)
	return p.X/(depth*t*aspect),p.Y/(depth*t),true
end
-- The subject as framed: size (of the frame's height, or width with by = "width") and the eye line (from the bottom).
function Cam.measure(pose,aspect,subject,by)
	local cf=Cam.cframe(pose)
	local eye=Cam.eye(subject)
	local _,ey=Cam.project(cf,pose.fov,aspect,eye)
	local size
	if by=="width"then
		local right=cf.RightVector
		local lx=Cam.project(cf,pose.fov,aspect,eye-right*(subject.width/2))
		local rx=Cam.project(cf,pose.fov,aspect,eye+right*(subject.width/2))
		size=(rx-lx)/2
	else
		local _,top=Cam.project(cf,pose.fov,aspect,subject.base+UP*subject.height)
		local _,bottom=Cam.project(cf,pose.fov,aspect,subject.base)
		size=(top-bottom)/2
	end
	return size,(ey+1)/2
end

-- The solve. shot: {size | dist, by, fov, yaw (degrees round from the subject's face), height (studs off the eye line,
-- <= 0), rise (studs, a crane's extra)}. -> pose {position, aim, fov}, distance.
function Cam.solve(subject,shot,aspect)
	local fov=shot.fov or 40
	local eye=Cam.eye(subject)
	local dir=rotate(flat(subject.look or Vector3.new(0,0,-1)),UP,math.rad(shot.yaw or 0))
	local extent=if shot.by=="width"then subject.width else subject.height
	local d
	if type(shot.dist)=="number"then d=shot.dist
	else
		local size=math.max(shot.size or .4,.02)
		d=extent/(2*size*tan(fov)*(if shot.by=="width"then aspect else 1))
	end
	-- rise (a crane) goes on after the size is solved: the distance is the ground shot's, so the crane only climbs
	local function pose(distance,rise)
		local height=shot.height or 0
		if subject.kind=="pal"then height=math.clamp(height,-distance*math.tan(math.rad(Cam.BelowMax)),0)end
		local position=eye+dir*distance+UP*(height+rise)
		return {position=position,aim=Cam.aimFor(position,eye,fov),fov=fov}
	end
	local result=pose(d,0)
	if type(shot.dist)~="number"and type(shot.size)=="number"then
		for _=1,Cam.Iterations do
			local got=Cam.measure(result,aspect,subject,shot.by)
			if got<=1e-6 then break end
			d*=got/shot.size
			result=pose(d,0)
		end
	end
	if shot.rise and shot.rise~=0 then result=pose(d,shot.rise)end
	return result,d
end
-- The shot part-way through its move: the from-values eased toward the to-values (yaw -> yawTo, size -> sizeTo, dist ->
-- distTo, fov -> fovTo, rise from 0). e is the eased progress.
function Cam.shotAt(shot,e)
	local s=table.clone(shot)
	if shot.yawTo then s.yaw=lerp(shot.yaw or 0,shot.yawTo,e)end
	if shot.sizeTo then s.size=lerp(shot.size,shot.sizeTo,e)end
	if shot.distTo then s.dist=lerp(shot.dist,shot.distTo,e)end
	if shot.fovTo then s.fov=lerp(shot.fov,shot.fovTo,e)end
	if shot.rise then s.rise=shot.rise*e end
	return s
end
-- Two poses blended (a WHIP or a TILT's aim). Both ends exact.
function Cam.blend(a,b,e)
	if e<=0 then return {position=a.position,aim=a.aim,fov=a.fov}end
	if e>=1 then return {position=b.position,aim=b.aim,fov=b.fov}end
	return {position=a.position:Lerp(b.position,e),aim=a.aim:Lerp(b.aim,e),fov=lerp(a.fov,b.fov,e)}
end
-- A push along the lens: `studs` forward (negative: a pull back), the aim carried with it, the fov eased to `fovTo`.
function Cam.push(pose,studs,e,fovTo)
	local forward=(pose.aim-pose.position)
	forward=if forward.Magnitude>1e-6 then forward.Unit else Vector3.new(0,0,-1)
	local move=forward*(studs*e)
	return {position=pose.position+move,aim=pose.aim+move,fov=if fovTo then lerp(pose.fov,fovTo,e)else pose.fov}
end
-- A pose with its lens changed (RACK: the camera still, the field of view eased), the eye line kept.
function Cam.rack(pose,eye,fov)
	return {position=pose.position,aim=Cam.aimFor(pose.position,eye,fov),fov=fov}
end

return table.freeze(Cam)
