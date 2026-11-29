-- Drag and wheel scrolling for a sideways ScrollingFrame (beta 54 note 3: the Wardrobe's tab bar "can't be dragged",
-- on PC). Roblox scrolls a ScrollingFrame by touch drag only, and its mouse wheel goes up and down, so a sideways strip
-- of buttons could not move with a mouse at all. This adds:
--   * mouse drag: a press on the strip (or one of its buttons) that moves Drag.Threshold px sideways becomes a drag; the
--     canvas follows the pointer, and the tap it started as is swallowed (no tab is selected by a drag);
--   * the mouse wheel over the strip scrolls it sideways, Drag.WheelStep px a notch (unless the engine already moved it);
--   * touch keeps the engine's own drag; a touch that moved past the threshold swallows its tap the same way.
-- A tap (press and release within the threshold) is untouched: the button's Activated runs as before.
-- Pure: Drag.isDrag, Drag.canvasFor, Drag.wheel, Drag.tracker (the press state, engine-free). Engine: Drag.attach.
local Drag={}
Drag.Threshold=6   -- px of sideways travel before a press is a drag
Drag.WheelStep=72  -- canvas px a wheel notch
Drag.Swallow=.15   -- s after a drag ends in which a button's Activated is still the drag's (either event order)

-- Pure: has a press that travelled (dx, dy) become a drag? Sideways travel only (a strip scrolls sideways).
function Drag.isDrag(dx,_dy,threshold)
	return math.abs(tonumber(dx)or 0)>=(threshold or Drag.Threshold)
end
-- Pure: the canvas x for a drag that started at canvas `startX` and moved `dx` canvas px, inside [0, content - view].
function Drag.canvasFor(startX,dx,content,view)
	return math.clamp(startX-dx,0,math.max(0,content-view))
end
-- Pure: the canvas x after `notches` of wheel (positive = up / away: scroll left), clamped the same way.
function Drag.wheel(x,notches,content,view,step)
	return math.clamp(x-(tonumber(notches)or 0)*(step or Drag.WheelStep),0,math.max(0,content-view))
end
-- Pure: one press at a time. tracker(threshold, clock) -> {press(x, canvas, kind), move(x) -> canvas x | nil,
-- release() -> was a drag, swallowing() -> a tap now belongs to a drag, dragging()}. `kind` "mouse" moves the canvas;
-- "touch" only decides the swallow (the engine scrolls the canvas for touch). Positions are canvas px.
function Drag.tracker(threshold,clock)
	threshold=threshold or Drag.Threshold
	clock=clock or os.clock
	local t={}
	local press=nil
	local endedAt=-math.huge
	function t.press(x,canvas,kind)press={x=x,canvas=canvas,kind=kind or "mouse",drag=false}end
	function t.move(x)
		if not press then return nil end
		local dx=x-press.x
		if not press.drag and Drag.isDrag(dx,0,threshold)then press.drag=true end
		if press.drag and press.kind=="mouse"then return dx end
		return nil
	end
	function t.release()
		local was=press~=nil and press.drag
		if was then endedAt=clock()end
		press=nil
		return was
	end
	function t.dragging()return press~=nil and press.drag end
	function t.pressed()return press end
	function t.swallowing()return t.dragging()or clock()-endedAt<=Drag.Swallow end
	return t
end

-- Engine: wires `strip` (a ScrollingFrame scrolling X). options.targets = the GuiObjects a press can start on (the
-- strip's buttons; the strip itself is added), options.content() / options.view() = canvas width and window width
-- in canvas px (default: CanvasSize and Size offsets: the strip lives under a UIScale, so absolute pixels are
-- converted with the strip's scale). Returns {swallowing(), destroy(), tracker}.
function Drag.attach(strip,options)
	options=options or {}
	local UserInputService=game:GetService("UserInputService")
	local tracker=Drag.tracker(options.threshold)
	local connections={}
	local function content()return if options.content then options.content()else strip.CanvasSize.X.Offset end
	local function view()return if options.view then options.view()else strip.Size.X.Offset end
	-- canvas px per screen px (the strip's UIScale and the screen fit)
	local function scale()
		local abs=strip.AbsoluteSize.X
		local size=strip.Size.X.Offset
		return if abs>0 and size>0 then abs/size else 1
	end
	local function begin(input)
		local kind=if input.UserInputType==Enum.UserInputType.MouseButton1 then "mouse"
			elseif input.UserInputType==Enum.UserInputType.Touch then "touch"else nil
		if not kind or tracker.pressed()then return end
		tracker.press(input.Position.X/scale(),strip.CanvasPosition.X,kind)
	end
	local function wheel(input)
		if input.UserInputType~=Enum.UserInputType.MouseWheel then return end
		local before=strip.CanvasPosition.X
		local notches=input.Position.Z
		-- the engine may scroll an X-only frame by the wheel itself: only when it did not
		task.defer(function()
			if not strip.Parent or strip.CanvasPosition.X~=before then return end
			strip.CanvasPosition=Vector2.new(Drag.wheel(before,notches,content(),view(),options.step),strip.CanvasPosition.Y)
		end)
	end
	local targets=table.clone(options.targets or {})
	table.insert(targets,strip)
	for _,target in ipairs(targets)do
		table.insert(connections,target.InputBegan:Connect(begin))
		table.insert(connections,target.InputChanged:Connect(wheel))
	end
	table.insert(connections,UserInputService.InputChanged:Connect(function(input)
		local p=tracker.pressed();if not p then return end
		local moving=(p.kind=="mouse"and input.UserInputType==Enum.UserInputType.MouseMovement)
			or(p.kind=="touch"and input.UserInputType==Enum.UserInputType.Touch)
		if not moving then return end
		local dx=tracker.move(input.Position.X/scale())
		if dx and strip.Parent then
			strip.CanvasPosition=Vector2.new(Drag.canvasFor(p.canvas,dx,content(),view()),strip.CanvasPosition.Y)
		end
	end))
	table.insert(connections,UserInputService.InputEnded:Connect(function(input)
		local p=tracker.pressed();if not p then return end
		if(p.kind=="mouse"and input.UserInputType==Enum.UserInputType.MouseButton1)or(p.kind=="touch"and input.UserInputType==Enum.UserInputType.Touch)then
			tracker.release()
		end
	end))
	local handle={tracker=tracker}
	function handle.swallowing()return tracker.swallowing()end
	function handle.destroy()
		for _,c in ipairs(connections)do c:Disconnect()end
		table.clear(connections)
		tracker.release()
	end
	table.insert(connections,strip.Destroying:Connect(handle.destroy))
	return handle
end

return Drag
