-- The pet-weighted camera (garden slice G1 part 4, artifacts/qa-2026-12-09/SLICE-G1-PLAN.md, revised after the architect
-- review; Fable's LIVING-GARDEN-DESIGN section 3.2). The Alive `petcam` switch (missing = ON since L1, SLICE-H-PLAN).
-- While my own pet is within Range studs, the roam camera is moved (never turned, never zoomed) by Share of the
-- (pet - player) offset projected onto the camera's right and up axes, capped at Cap studs, plus a Drop studs lower, eased
-- by a critically damped spring of about Smooth s. The default camera recomputes its place from the subject every frame,
-- so the move never builds up. It runs inside CameraClamp:step (options.offset): the shift is applied to the camera's
-- CFrame and Focus first, then the clamp's own cast runs from the moved focus, so a moved camera never sits in a rock.
-- CameraClamp runs only on a Custom camera in the garden roam (not in focus, the dash or the deck); this also stands
-- down in first person, under Reduced Motion and past Range, easing back to zero (a long gap snaps it back).
local Cam={}
Cam.Share=.35  -- of the pet's offset from the player, on the camera's right and up axes
Cam.Cap=3      -- studs: the largest move (right/up part)
Cam.Drop=.4    -- studs: the camera sits this much lower while weighted
Cam.Range=20   -- studs: a pet further from the player weights nothing
Cam.FadeFrom=16 -- studs: the share fades to nothing from here to Range (no pop as the pet crosses it; Fable's G1 brief 6)
Cam.Smooth=.35 -- s: the spring's settle (critically damped)
Cam.FirstPerson=1.5 -- studs camera to focus: closer is first person (off)
Cam.Gap=.3     -- s without a step: the spring starts again from zero
Cam.Epsilon=1e-3
-- Fable's G1 render review 9: with the switch on, on the beta and live places (L1, SLICE-H-PLAN: Shared.Places.on, was
-- the beta alone) and in Studio, each character starts the roam camera at StartZoom studs (from about 14; the player
-- zooms freely after).
Cam.StartZoom=11
-- Slice M1 (FABLE-BRIEFS 2.3; PLAN-G2-M1-R1 M1 row 3: no field-of-view change): while a moment or a growth moment plays,
-- the share, cap and drop rise to Moment's (in MomentIn s, out MomentOut s); while my pet sits at my feet (comeSit) and I
-- stand, the drop rises to SitDrop (in SitIn s). deps.lean() -> "moment" | "sit" | nil (MomentsClient.lean: none past
-- 8 studs a second, none after the player's own camera input), and true second when that input cancelled it: out in
-- Cancel s. No deps.lean (or nil): today's camera exactly.
Cam.Moment=table.freeze({share=.55,cap=4.5,drop=.7})
Cam.SitDrop=.9
Cam.MomentIn,Cam.MomentOut,Cam.SitIn,Cam.SitOut,Cam.Cancel=.4,.6,.8,.6,.2
Cam.BetaPlace=107705084891479 -- Shared.Places.Beta

-- Pure: may the starting zoom run here? env: {place, studio} (nil: the running place).
function Cam.zoomPlace(env)
	env=env or {}
	local place,studio=env.place,env.studio
	if studio==nil then
		local ok,isStudio=pcall(function()return game:GetService("RunService"):IsStudio()end)
		studio=ok and isStudio==true
	end
	local ok,on=pcall(function()return require(game:GetService("ReplicatedStorage").Shared.Places).on(place)end)
	return(ok and on==true)or studio==true
end
-- Pure: the zoom to pin for one frame inside the player's [min, max] (the place's own limits win).
function Cam.zoomWithin(start,min,max)
	start=tonumber(start)or Cam.StartZoom
	min,max=tonumber(min)or 0.5,tonumber(max)or 400
	return math.clamp(start,min,math.max(min,max))
end
-- Set the Custom camera's distance once: min and max pinned to StartZoom for one rendered frame (the camera module
-- clamps its zoom to them), then the player's own limits back.
function Cam.startZoom(player,waitFrame)
	if not player then return false end
	local min,max=player.CameraMinZoomDistance,player.CameraMaxZoomDistance
	local zoom=Cam.zoomWithin(Cam.StartZoom,min,max)
	player.CameraMaxZoomDistance=math.max(zoom,min);player.CameraMinZoomDistance=zoom;player.CameraMaxZoomDistance=zoom
	if waitFrame then waitFrame()else game:GetService("RunService").RenderStepped:Wait()end
	-- give the limits back unless something else changed them meanwhile
	if player.CameraMinZoomDistance==zoom then player.CameraMinZoomDistance=min end
	if player.CameraMaxZoomDistance==zoom then player.CameraMaxZoomDistance=max end
	return true
end

-- Pure: the move for this frame's camera (a world-space Vector3), zero past Range or with anything missing.
function Cam.target(pet,player,cframe,lean)
	if typeof(pet)~="Vector3"or typeof(player)~="Vector3"or typeof(cframe)~="CFrame"then return Vector3.zero end
	local d=pet-player
	if d.Magnitude>Cam.Range then return Vector3.zero end
	local fade=math.clamp((Cam.Range-d.Magnitude)/(Cam.Range-Cam.FadeFrom),0,1) -- the share and the drop both
	local share=(if lean then lean.share else Cam.Share)*fade
	local right,up=cframe.RightVector,cframe.UpVector
	local lateral=right*(d:Dot(right)*share)+up*(d:Dot(up)*share)
	local cap=if lean then lean.cap else Cam.Cap
	if lateral.Magnitude>cap then lateral=lateral.Unit*cap end
	return lateral-Vector3.new(0,(if lean then lean.drop else Cam.Drop)*fade,0)
end
-- Pure (slice M1): the share, cap and drop at moment weight m and sit weight s (0..1 each); nil when both are 0.
function Cam.leanWeights(m,s)
	m,s=math.clamp(tonumber(m)or 0,0,1),math.clamp(tonumber(s)or 0,0,1)
	if m<=0 and s<=0 then return nil end
	local M=Cam.Moment
	return {share=Cam.Share+(M.share-Cam.Share)*m,cap=Cam.Cap+(M.cap-Cam.Cap)*m,
		drop=math.max(Cam.Drop+(M.drop-Cam.Drop)*m,Cam.Drop+(Cam.SitDrop-Cam.Drop)*s)}
end
-- Pure: a weight moved toward `want` (0 or 1) over `rise` s up, `fall` s down.
function Cam.ease(w,want,dt,rise,fall)
	dt=math.clamp(tonumber(dt)or 0,0,.1)
	if want>w then return math.min(want,w+dt/math.max(rise,1e-3))end
	return math.max(want,w-dt/math.max(fall,1e-3))
end
-- Pure: one critically damped spring step toward `target` (x, v: Vector3). omega from Smooth (about 91% there at Smooth).
function Cam.spring(x,v,target,dt)
	dt=math.clamp(tonumber(dt)or 0,0,.1)
	local omega=4/Cam.Smooth
	local n=omega*dt
	local e=math.exp(-n)
	local d=x-target
	local t=(v+d*omega)*dt
	return target+(d+t)*e,(v-t*omega)*e
end

-- deps: on() -> the switch, pet() -> my pet's position or nil, player() -> my root's position or nil, reduced() ->
-- Reduced Motion, clock() (specs).
function Cam.new(deps)
	return setmetatable({deps=deps or {},x=Vector3.zero,v=Vector3.zero,at=nil},{__index=Cam})
end
local function call(fn,...)
	if type(fn)~="function"then return nil end
	local ok,value=pcall(fn,...)
	return if ok then value else nil
end
-- The move for this frame (CameraClamp calls it with the camera's CFrame and Focus), or nil when there is none.
function Cam:offset(dt,cframe,focus)
	local d=self.deps
	local now=call(d.clock)or os.clock()
	if self.at and now-self.at>Cam.Gap then self.x,self.v=Vector3.zero,Vector3.zero end
	self.at=now
	local target=Vector3.zero
	local live=call(d.on)==true and call(d.reduced)~=true
	-- slice M1: the moment and sit leans (no deps.lean: none)
	local lean=nil
	if type(d.lean)=="function"then
		local okLean,kind,fast=pcall(d.lean)
		if not okLean or not live then kind=nil;fast=true end
		self.mw=Cam.ease(self.mw or 0,if kind=="moment"then 1 else 0,dt,Cam.MomentIn,if fast then Cam.Cancel else Cam.MomentOut)
		self.sw=Cam.ease(self.sw or 0,if kind=="sit"then 1 else 0,dt,Cam.SitIn,if fast then Cam.Cancel else Cam.SitOut)
		lean=Cam.leanWeights(self.mw,self.sw)
	end
	if live and typeof(cframe)=="CFrame"and typeof(focus)=="Vector3"and(cframe.Position-focus).Magnitude>=Cam.FirstPerson then
		target=Cam.target(call(d.pet),call(d.player),cframe,lean)
	end
	if not live then self.x,self.v=Vector3.zero,Vector3.zero;return nil end
	self.x,self.v=Cam.spring(self.x,self.v,target,dt)
	if self.x.Magnitude<Cam.Epsilon and target.Magnitude<Cam.Epsilon then self.x,self.v=Vector3.zero,Vector3.zero;return nil end
	return self.x
end
return Cam
