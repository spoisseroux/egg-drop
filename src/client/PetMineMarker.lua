-- Which one is mine (garden slice G1 part 2, artifacts/qa-2026-12-09/SLICE-G1-PLAN.md; Fable's LIVING-GARDEN-DESIGN
-- section 2). The Alive `mine` switch (missing = OFF). A small heart over my own pet only, in its bond colour
-- (PetAffection.bondColor of the pet's secondary colour), the bond heart sprite. No name, no plate (Spencer: garden pets
-- carry no name labels; the marker is a heart only). Other players' pets never get one.
--   size   Small px alone; it grows to Big px over Grow s while another pet (a visitor's, or a guest later) is within
--          Near studs of mine, and back.
--   place  anchored like NeedBubble: its own anchor part, placed every rendered frame (BubbleFollow) over the pet's
--          un-animated origin plus its body's top (the rig's body bounds, no hat) and a lift, the height lightly smoothed.
--   look   (Fable's G1 brief, artifacts/qa-2026-12-09/G1-FABLE-BRIEF.md section 3, and G1-RENDER-REVIEW.md) a #24304F
--          rim copy of the heart 4 px larger behind it at 0.15 (daylight and the pale sky), sharing the fade; a 0.08-stud bob over 2.4 s; on show a
--          0.2 s fade with a 0.6 to 1 scale (Back, Out), on hide the fade only; one pop to 1.25x (0.12 s) and back
--          (0.2 s) on a call (pop). Reduced Motion: no bob, no scale-in, no pop.
--   hidden while the need bubble shows over the pet (the bubble wins, the two never overlap), while the pet is held,
--          in a focus view, in the dash or on the deck, and with the switch off.
-- deps: pet() -> my garden visual or nil, others() -> {Vector3} (the other pets' origins), blocked() -> true while held,
--   focus, dash or deck own the pet, bubble() -> true while a need bubble shows, on() -> the switch, reduced() ->
--   Reduced Motion, world (the anchor's parent; default workspace), image, color(visual) -> Color3, clock() (specs),
--   build (false: no instances).
local Follow=require(script.Parent.BubbleFollow)
local Marker={};Marker.__index=Marker
-- Fable's G1 render review 7: the billboard is offset-sized (no distance scaling), so the 22 px box drew a ~16 px heart
-- (the sprite's own margin): 26 alone, 34 crowded.
Marker.Small=26   -- px alone
Marker.Big=34     -- px with another pet near
Marker.Grow=.25   -- s from one size to the other
Marker.Near=15    -- studs: another pet this close grows it
-- Render review 4: on the body's top (the rig's body bounds: no hat, no charm), 0.45 studs + 10% of the body's height.
Marker.Lift=.45   -- studs over the body's top (plus LiftScale of the body's height)
Marker.LiftScale=.1
Marker.Measure=.5 -- s between body measures (the height is smoothed by BubbleFollow)
-- Render review 5: a grey or dark bond colour (the white Bear's) does not say "mine" on grass: the floor colour instead.
Marker.Floor=table.freeze({color=Color3.fromHex("#FF8FC0"),saturation=.35,value=.6})
Marker.Fade=.2    -- s in and out
Marker.Rim=table.freeze({color=Color3.fromHex("#24304F"),grow=4,see=.15}) -- render review 6: 0.35 was too weak in daylight
Marker.Bob=table.freeze({height=.08,period=2.4})
Marker.Show=table.freeze({from=.6,time=.2})
Marker.Pop=table.freeze({to=1.25,up=.12,down=.2})
Marker.Box=52     -- px, the billboard (room for the pop)
Marker.Foot=6     -- px under the heart inside it

-- Pure: is another pet within Near studs (flat) of `pet`?
function Marker.crowded(pet,others)
	if typeof(pet)~="Vector3"or type(others)~="table"then return false end
	for _,at in ipairs(others)do
		if typeof(at)=="Vector3"and Vector2.new(at.X-pet.X,at.Z-pet.Z).Magnitude<=Marker.Near then return true end
	end
	return false
end
-- Pure: the size (px) this frame, moving from `current` toward Big or Small at (Big - Small) / Grow px a second.
function Marker.size(current,crowded,dt,reduced)
	local target=if crowded then Marker.Big else Marker.Small
	current=tonumber(current)or Marker.Small
	if reduced then return target end
	local step=(Marker.Big-Marker.Small)/Marker.Grow*math.clamp(tonumber(dt)or 0,0,.25)
	if current<target then return math.min(target,current+step)end
	return math.max(target,current-step)
end
-- Pure: should the heart show? f: {on, pet (bool), bubble, blocked}.
function Marker.visible(f)
	return type(f)=="table"and f.on==true and f.pet==true and f.bubble~=true and f.blocked~=true
end
-- Pure: Back, Out easing (t in 0..1).
function Marker.backOut(t)
	t=math.clamp(t,0,1)
	local c1=1.70158;local c3=c1+1
	return 1+c3*(t-1)^3+c1*(t-1)^2
end
-- Pure: the heart's scale `shown` s after it began to show and `popped` s after a pop (nil: none). Reduced: 1.
function Marker.scale(shown,popped,reduced)
	if reduced then return 1 end
	local s=1
	if type(shown)=="number"and shown<Marker.Show.time then
		s=Marker.Show.from+(1-Marker.Show.from)*Marker.backOut(math.max(0,shown)/Marker.Show.time)
	end
	if type(popped)=="number"and popped>=0 then
		local P=Marker.Pop
		if popped<P.up then s*=1+(P.to-1)*popped/P.up
		elseif popped<P.up+P.down then s*=P.to-(P.to-1)*(popped-P.up)/P.down end
	end
	return s
end
-- Pure: the bob (studs) at time t. Reduced: 0.
function Marker.bob(t,reduced)
	if reduced then return 0 end
	return Marker.Bob.height*math.sin(2*math.pi*(tonumber(t)or 0)/Marker.Bob.period)
end
-- Pure: studs over the pet's origin for its body's `top` (over the origin) and the body's `height`.
function Marker.height(top,height)
	top=tonumber(top)or 1.5
	return top+Marker.Lift+Marker.LiftScale*(tonumber(height)or top)
end
-- Pure: the body's top over `origin` and its height, from the rig's body bounds (GardenPetVisual's bodyBoundsFrame and
-- bodyBoundsSize: every posed piece but the charms; wearables are not pieces), else nil.
function Marker.body(visual,origin)
	if type(visual)~="table"or typeof(origin)~="Vector3"then return nil end
	local frame,size=visual.bodyBoundsFrame,visual.bodyBoundsSize
	if typeof(frame)~="CFrame"or typeof(size)~="Vector3"or size.Y~=size.Y or size.Y<=0 or size.Y==math.huge then return nil end
	return math.max(0,frame.Position.Y+size.Y*.5-origin.Y),size.Y
end
-- Pure: hue-free saturation and value of a Color3 (HSV).
function Marker.hsv(color)
	local r,g,b=color.R,color.G,color.B
	local max,min=math.max(r,g,b),math.min(r,g,b)
	return if max<=0 then 0 else(max-min)/max,max
end
-- Pure: the heart's colour: the bond colour, or the floor pink when it is greyish (saturation under 0.35) or dark
-- (value under 0.6). Also the edge key's ring and heart (PetCome).
function Marker.tint(color)
	if typeof(color)~="Color3"then return Marker.Floor.color end
	local s,v=Marker.hsv(color)
	if s<Marker.Floor.saturation or v<Marker.Floor.value then return Marker.Floor.color end
	return color
end

local function call(fn,...)
	if type(fn)~="function"then return nil end
	local ok,value=pcall(fn,...)
	return if ok then value else nil
end
function Marker.new(deps)
	deps=deps or {}
	return setmetatable({deps=deps,px=Marker.Small,alpha=1,spot=Follow.new(),measure={}},Marker)
end
-- The anchor part and its billboard, built on the first show (never with the switch off: live draws nothing).
function Marker:build()
	if self.anchor or self.deps.build==false then return end
	local deps=self.deps
	local anchor=Instance.new("Part")
	anchor.Name="EggDropMineAnchor";anchor.Size=Vector3.new(.2,.2,.2);anchor.Transparency=1
	anchor.Anchored,anchor.CanCollide,anchor.CanQuery,anchor.CanTouch,anchor.CastShadow,anchor.Massless=true,false,false,false,false,true
	local gui=Instance.new("BillboardGui")
	gui.Name="EggDropMineHeart";gui.Adornee=anchor;gui.Size=UDim2.fromOffset(Marker.Box,Marker.Box)
	gui.AlwaysOnTop=true;gui.LightInfluence=0;gui.ResetOnSpawn=false;gui.Enabled=false;gui.MaxDistance=160
	gui.SizeOffset=Vector2.new(0,.5) -- its foot on the anchor: just over the head at any distance
	-- Holder (the size, and a UIScale for the scale-in and the pop) > Rim (behind, 4 px larger) and Heart
	local holder=Instance.new("Frame")
	holder.Name="Holder";holder.AnchorPoint=Vector2.new(.5,1);holder.Position=UDim2.new(.5,0,1,-Marker.Foot)
	holder.Size=UDim2.fromOffset(Marker.Small,Marker.Small);holder.BackgroundTransparency=1;holder.BorderSizePixel=0;holder.Parent=gui
	local scale=Instance.new("UIScale");scale.Parent=holder
	local function image(name,size,z)
		local label=Instance.new("ImageLabel")
		label.Name=name;label.AnchorPoint=Vector2.new(.5,.5);label.Position=UDim2.fromScale(.5,.5);label.Size=size
		label.BackgroundTransparency=1;label.ScaleType=Enum.ScaleType.Fit;label.Image=deps.image or"";label.ImageTransparency=1
		label.ZIndex=z;label.Parent=holder
		return label
	end
	local rim=image("Rim",UDim2.new(1,Marker.Rim.grow,1,Marker.Rim.grow),1);rim.ImageColor3=Marker.Rim.color
	local heart=image("Heart",UDim2.fromScale(1,1),2)
	gui.Parent=anchor
	anchor.Parent=deps.world or workspace
	self.anchor,self.gui,self.holder,self.scaler,self.rim,self.heart=anchor,gui,holder,scale,rim,heart
	-- every rendered frame after the camera (offline: Marker:step places it)
	self.unbind=Follow.bind("EggDropMineHeart",function(dt)self:place(dt)end)
end
-- The anchor over the pet (BubbleFollow, as NeedBubble's).
function Marker:place(dt)
	if not self.anchor then return end
	local pet=call(self.deps.pet)
	local part=pet and pet.model and pet.model.PrimaryPart
	local origin=pet and pet.origin
	if not part or typeof(origin)~="Vector3"then self.measure.part=nil;self.spot.at=nil;return end
	local now=self:now()
	if self.measure.part~=part or not self.measure.at or now-self.measure.at>=Marker.Measure then
		local top,height=Marker.body(pet,origin)
		if not top then top=Follow.top(part,origin,1.5)end -- before the first pose: the model's box
		self.measure.part,self.measure.at,self.measure.top,self.measure.height=part,now,top,height
	end
	local reduced=call(self.deps.reduced)==true
	local at=Follow.step(self.spot,origin,Marker.height(self.measure.top,self.measure.height),dt,reduced)
	if at then self.anchor.CFrame=CFrame.new(at+Vector3.new(0,Marker.bob(self:now(),reduced),0))end
end
function Marker:now()return call(self.deps.clock)or os.clock()end
-- A call went out: one pop.
function Marker:pop()self.poppedAt=self:now()end
function Marker:step(dt)
	dt=tonumber(dt)or 0
	local d=self.deps
	-- switch off: nothing scanned, nothing drawn (an earlier heart is simply hidden)
	if call(d.on)~=true then
		self.alpha,self.shown=1,false
		if self.gui and self.gui.Enabled then self.gui.Enabled=false;self.spot.at=nil end
		return false
	end
	local pet=call(d.pet)
	local reduced=call(d.reduced)==true
	local show=Marker.visible({on=true,pet=pet~=nil and pet.model~=nil,bubble=call(d.bubble)==true,blocked=call(d.blocked)==true})
	self.px=Marker.size(self.px,pet~=nil and Marker.crowded(pet.origin,call(d.others)or {}),dt,reduced)
	local fade=if reduced then 1 else dt/Marker.Fade
	if show and self.alpha>=1 then self.shownAt=self:now()end -- from hidden: the scale-in
	self.alpha=if show then math.max(0,self.alpha-fade)else math.min(1,self.alpha+fade)
	self.shown=show
	if show then self:build()end
	if not self.gui then return show end
	if not self.unbind then self:place(dt)end
	local px=math.floor(self.px+.5)
	if self.holder.Size.X.Offset~=px then self.holder.Size=UDim2.fromOffset(px,px)end
	local now=self:now()
	self.scaler.Scale=Marker.scale(if show and self.shownAt then now-self.shownAt else nil,if self.poppedAt then now-self.poppedAt else nil,reduced)
	if pet and show then
		local color=Marker.tint(call(d.color,pet))
		if self.heart.ImageColor3~=color then self.heart.ImageColor3=color end
	end
	self.heart.ImageTransparency=self.alpha
	self.rim.ImageTransparency=Marker.Rim.see+(1-Marker.Rim.see)*self.alpha
	self.gui.Enabled=self.alpha<1 and pet~=nil
	if not self.gui.Enabled then self.spot.at=nil end
	return show
end
function Marker:destroy()
	if self.unbind then self.unbind();self.unbind=nil end
	if self.anchor then self.anchor:Destroy();self.anchor=nil end
	self.gui,self.holder,self.scaler,self.rim,self.heart=nil,nil,nil,nil,nil
end
return Marker
