-- Retention slice 4 (artifacts/retention-2026-12-03/SLICE4-BRIEF.md section 2, SLICE4-PLAN 3 and its architect review;
-- Onboard `order4`): the camera cut to the nest while the Bonus Egg card's "Tuck it in" plays the blanket.
--   Framing   Cut.Look.distance studs from the nest's centre, on its front (root -Z, the landmark's sign side), Look.up
--             degrees above level, swung Look.swing degrees away from the sign; looking at the centre + Look.lookUp; FOV
--             Look.fov.
--   Motion    in Look.inTime s Quad Out from the current CFrame and FOV, hold Look.hold s, out Look.outTime s Quad InOut
--             to the saved CFrame and FOV, then Custom. Reduced Motion: a plain cut in, the hold, a plain cut back (no
--             tween, no FOV change).
--   Ownership the camera is captured (PetGreetingShot.capture, as RoomView:enterDash) and the avatar's movement locked
--             (MovementLock "nestCut") for the cut. It is handed back only if it is still Scriptable at the CFrame the cut
--             set: anything else that took it since (the egg machine, the deck's camera lock, RoomView) keeps it. A modal
--             or a Mode change ends the cut early (the same hand-back rule, no tween).
-- Pure parts first (spec-checked: Cut.frame, Cut.owned); Cut.play runs on injected deps, so a spec drives it too.
local Cut={}
Cut.Reason="nestCut"
-- Fable render review 2: 32 degrees up, 8 studs, swung 30 (the egg against the paving, clear of the machine's egg)
Cut.Look=table.freeze({distance=8,up=32,swing=30,lookUp=1.2,fov=50,inTime=.45,hold=1.6,outTime=.5})
Cut.Step=.05 -- s between the hold's checks (a modal, the Mode)
Cut.Near=.05 -- studs: the camera still at the cut's CFrame

-- Is a cut running? The egg machine's and the deck's camera takes read this: while true they save Custom, never the
-- cut's Scriptable, so their hand-back never leaves the camera stuck (as RoomView's own save does).
Cut.running=0
function Cut.active()return Cut.running>0 end
-- Pure: the cut's camera CFrame for a nest whose root frame is `root` (front -Z, upright) with its sign at root-local X
-- `signX`. -> CFrame, the point it looks at.
function Cut.frame(root,signX,look)
	look=look or Cut.Look
	-- away from the sign: a sign on the left (-X) swings the camera right (+X), and the other way round
	local side=if(tonumber(signX)or 0)<0 then 1 else -1
	local yaw,pitch=math.rad(look.swing)*side,math.rad(look.up)
	local dir=Vector3.new(math.sin(yaw)*math.cos(pitch),math.sin(pitch),-math.cos(yaw)*math.cos(pitch))
	local centre=root.Position
	local at=centre+Vector3.new(0,look.lookUp,0)
	local eye=centre+root:VectorToWorldSpace(dir)*look.distance
	return CFrame.lookAt(eye,at),at
end
-- Pure: is the camera still the cut's (Scriptable, at `cf`)? scriptable: the Scriptable value (Enum.CameraType's).
function Cut.owned(camera,cf,scriptable)
	if type(camera)~="table"and typeof(camera)~="Instance"then return false end
	if camera.CameraType~=scriptable or typeof(cf)~="CFrame"then return false end
	local now=camera.CFrame
	return(now.Position-cf.Position).Magnitude<=Cut.Near and now.LookVector:Dot(cf.LookVector)>.999
end

-- Plays the cut (yields; call it in a task). d = {camera, root (HumanoidRootPart), humanoid, target (CFrame), reduced
-- (bool), lock ({acquire(reason), release(reason)}), shot (PetGreetingShot: capture, restore), tween(object, seconds,
-- style ("in" | "out"), goal) -> handle with :Cancel() (optional), wait(s), clock(), interrupted() -> true to end now,
-- scriptable, custom (the CameraType values; default Enum's), look (Cut.Look)}. -> "done", "taken" (someone else has the
-- camera: left to them), "interrupted" or "none".
function Cut.play(d)
	local camera,root=d.camera,d.root
	if not camera or not root or typeof(d.target)~="CFrame"then return "none"end
	local saved=d.shot.capture(camera,root)
	d.lock:acquire(Cut.Reason)
	Cut.running+=1
	-- everything after the acquire runs protected: the lock and the running count always come back
	local ok,outcome=pcall(Cut.run,d,camera,root,saved)
	Cut.running=math.max(0,Cut.running-1)
	pcall(d.lock.release,d.lock,Cut.Reason)
	if not ok then error(outcome,0)end
	return outcome
end
function Cut.run(d,camera,root,saved)
	local look=d.look or Cut.Look
	local scriptable=d.scriptable or Enum.CameraType.Scriptable
	local custom=d.custom or Enum.CameraType.Custom
	local target=d.target
	local from,goal=camera.CFrame,target -- the leg running now (a tween's start and end)
	local running=nil
	local function cancel()if running and running.Cancel then pcall(running.Cancel,running)end;running=nil end
	-- still ours: Scriptable, at the leg's end, or on its way there (never further from it than the leg's start)
	local function ours(settled)
		if camera.CameraType~=scriptable then return false end
		if settled then return Cut.owned(camera,goal,scriptable)end
		return(camera.CFrame.Position-goal.Position).Magnitude<=(from.Position-goal.Position).Magnitude+Cut.Near*2
	end
	-- waits `seconds`, false as soon as interrupted (a modal, a Mode change) or the camera is no longer ours
	local function hold(seconds,settled)
		local t0=d.clock()
		while d.clock()-t0<seconds do
			if d.interrupted and d.interrupted()==true then return false end
			if not ours(settled)then return false end
			d.wait(Cut.Step)
		end
		return not(d.interrupted and d.interrupted()==true)and ours(settled)
	end
	local function giveBack()
		if d.humanoid then camera.CameraSubject=d.humanoid end
		if not d.shot.restore(saved,camera,root)then camera.CFrame,camera.FieldOfView=saved.transform,saved.fov end
		camera.CameraType=custom
	end
	local function leg(cf,seconds,style,goalFov)
		from,goal=camera.CFrame,cf
		if d.reduced then camera.CFrame=cf;return true end
		running=d.tween(camera,seconds,style,{CFrame=cf,FieldOfView=goalFov})
		local ok=hold(seconds,false)
		cancel()
		-- landed: pin the end exactly (a frame's slack), so the ownership test reads the cut's own CFrame
		if ok then camera.CFrame,camera.FieldOfView=cf,goalFov end
		return ok
	end
	camera.CameraType=scriptable
	local outcome="done"
	local ok=leg(target,look.inTime,"in",look.fov)and hold(look.hold,true)
	if ok and not d.reduced then
		local delta=root.Position-(saved.position or root.Position)
		ok=leg(saved.transform+delta,look.outTime,"out",saved.fov)
	end
	cancel()
	if camera.CameraType~=scriptable or not ours(false)then outcome="taken"
	else
		giveBack()
		if not ok then outcome="interrupted"end
	end
	return outcome
end

-- The game's deps for Cut.play: the current camera, the avatar, TweenService and MovementLock's shared lock.
function Cut.live(target,reduced,interrupted)
	local Players=game:GetService("Players")
	local TweenService=game:GetService("TweenService")
	local character=Players.LocalPlayer and Players.LocalPlayer.Character
	return{camera=workspace.CurrentCamera,root=character and character:FindFirstChild("HumanoidRootPart"),
		humanoid=character and character:FindFirstChildOfClass("Humanoid"),target=target,reduced=reduced==true,
		lock=require(script.Parent.MovementLock).shared(),shot=require(script.Parent.PetGreetingShot),
		tween=function(object,seconds,style,goal)
			local info=if style=="in"then TweenInfo.new(seconds,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
				else TweenInfo.new(seconds,Enum.EasingStyle.Quad,Enum.EasingDirection.InOut)
			local tween=TweenService:Create(object,info,goal)
			tween:Play()
			return tween
		end,
		wait=task.wait,clock=os.clock,interrupted=interrupted}
end
return Cut
