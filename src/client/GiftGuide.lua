-- The way to a gift (beta (50) note 3, Spencer: "Tap the machine isn't specific enough? Maybe we need footsteps to it,
-- and to make the egg machine glow? so we know it's telling us to open the egg machine"). While the gift chain's step
-- is up (GiftChain.guideWant: its bubble drawn, or its lead running) the egg machine wears a soft warm rim that breathes,
-- and the Things trail's paw prints (ThingsTrail, a guide trail: hidden under a menu, never timed out) lead from the
-- player to it. Both end the moment the step does: the shop opens, the gift cranks or shows its card, it parks.
--   glow    one client-only Highlight on the machine's model: a warm gold wash (.78 to .5 see-through, beta 51)
--           and a gold rim (.3 to 0) breathing every 1.4 s, fading in and out over .25 s; occluded by the world (never
--           through a wall); no Neon, no light. Reduced Motion: still, at the middle of the breath.
--   prints  a guide trail to the machine when no other trail is showing (never over the lead's or a Show me), at most
--           one start every 2 s; none within GiftChain.PrintsNear of the machine (the glow is the way there). Prints this
--           laid stop when they are no longer wanted; any trail to the machine stops when the step ends.
-- deps: trail (ThingsTrail), machine() -> EggMachineClient (or its model), place() -> the machine's prompt point,
--   name() -> the pin's words, reduced() -> bool, clock() (default os.clock). Pure parts first (spec-checked: GiftChain).
-- Beta (51) note 4 ("there's still no highlight or footprints to the egg machine on that step"): the rim did render
-- (Studio, beta place: EggDropGiftGlow on the machine, Enabled) but a cream fill at .86 to .68 over the cream shell and
-- a half-clear 1 px rim read as nothing on a phone in daylight. Now a warm gold wash (.78 to .5) and a solid gold rim
-- (.3 to 0), still breathing, still occluded by the world. The prints: see GiftChain.PrintsNear; they arrive at Arrive.
local Guide={};Guide.__index=Guide
Guide.Period=1.4
Guide.Fill=table.freeze({low=.78,high=.5})      -- FillTransparency through the breath (see-through to fuller)
Guide.Outline=table.freeze({low=.3,high=0})     -- OutlineTransparency through the breath
Guide.Still=table.freeze({fill=.64,outline=.15}) -- Reduced Motion: the middle of the breath
Guide.Fade=.25
Guide.Retry=2
Guide.Arrive=4 -- studs: the prints to the machine end this close (inside GiftChain.PrintsNear)
Guide.Cream=Color3.fromHex("#FFE08A") -- the wash: warm gold (beta 51: cream on the cream shell did not show)
Guide.Gold=Color3.fromHex("#FFC83D")
Guide.Name="EggDropGiftGlow"

-- ── Pure ────────────────────────────────────────────────────────────────────────────────────────────────────────────
-- The breath at `t` s: -> fill, outline transparency (smooth, from the faint end at t = 0).
function Guide.pulse(t,reduced)
	if reduced then return Guide.Still.fill,Guide.Still.outline end
	local u=(1-math.cos(2*math.pi*(tonumber(t)or 0)/Guide.Period))/2
	return Guide.Fill.low+(Guide.Fill.high-Guide.Fill.low)*u,Guide.Outline.low+(Guide.Outline.high-Guide.Outline.low)*u
end
-- A transparency faded by `alpha` (1 its own look, 0 gone).
function Guide.blend(transparency,alpha)return 1-(1-transparency)*math.clamp(alpha,0,1)end
-- The fade's next alpha toward on (1) or off (0) over dt; Reduced Motion: at once.
function Guide.fade(alpha,on,dt,reduced)
	local goal=if on then 1 else 0
	if reduced then return goal end
	local step=math.max(0,tonumber(dt)or 0)/Guide.Fade
	return if on then math.min(1,alpha+step)else math.max(0,alpha-step)
end

-- ── The controller ──────────────────────────────────────────────────────────────────────────────────────────────────
function Guide.new(deps)
	return setmetatable({d=deps or {},alpha=0,since=nil,last=nil,startedAt=-math.huge,wasTrail=false,wasOn=false},Guide)
end
function Guide:now()return if self.d.clock then self.d.clock()else os.clock()end
function Guide:reduced()return self.d.reduced~=nil and self.d.reduced()==true end
function Guide:model()
	local m=self.d.machine and self.d.machine()
	if typeof(m)=="Instance"then return m end
	if type(m)=="table"and type(m.findModel)=="function"then
		local ok,model=pcall(m.findModel,m)
		if ok and typeof(model)=="Instance"then return model end
	end
	return nil
end
function Guide:place()
	local at=self.d.place and self.d.place()
	return if typeof(at)=="Vector3"then at else nil
end
function Guide:glow(on,now,dt)
	local reduced=self:reduced()
	self.alpha=Guide.fade(self.alpha,on,dt,reduced)
	if on and self.since==nil then self.since=now end
	local light=self.light
	if self.alpha<=0 then
		self.since=nil
		if light then light.Enabled=false end
		return
	end
	local model=self:model()
	if not model then if light then light.Enabled=false end;return end
	if not(light and light.Parent==model)then
		if light then light:Destroy()end
		light=Instance.new("Highlight")
		light.Name=Guide.Name;light.DepthMode=Enum.HighlightDepthMode.Occluded
		light.FillColor=Guide.Cream;light.OutlineColor=Guide.Gold
		light.FillTransparency=1;light.OutlineTransparency=1
		light.Adornee=model;light.Parent=model
		self.light=light
	end
	local fill,outline=Guide.pulse(now-(self.since or now),reduced)
	light.FillTransparency=Guide.blend(fill,self.alpha)
	light.OutlineTransparency=Guide.blend(outline,self.alpha)
	light.Enabled=true
end
function Guide:prints(want,on,now)
	local trail=self.d.trail
	if not trail then return end
	local target=trail.target
	if want then
		if not trail:active()and now-self.startedAt>=Guide.Retry then
			local at=self:place()
			if at then
				self.startedAt=now
				local name=self.d.name and self.d.name()or nil
				pcall(trail.start,trail,{position=at,name=name,guide=true,giftGuide=true,arrive=Guide.Arrive})
			end
		end
	elseif type(target)=="table"then
		local at=self:place()
		local mine=target.giftGuide==true
		local toMachine=at~=nil and typeof(target.position)=="Vector3"and(target.position-at).Magnitude<1
		-- ours, no longer wanted (at the machine); any trail to the machine once the step is over (the lead's too)
		if(self.wasTrail and mine)or(self.wasOn and not on and(mine or toMachine))then pcall(trail.stop,trail,"gift")end
	end
end
-- Every gift chain step: want = {glow, trail} (GiftChain.guideWant).
function Guide:set(want)
	want=type(want)=="table"and want or {}
	local now=self:now()
	local dt=if self.last then math.clamp(now-self.last,0,.5)else 0
	self.last=now
	local on=want.glow==true or want.trail==true
	pcall(self.glow,self,want.glow==true,now,dt)
	self:prints(want.trail==true,on,now)
	self.wasTrail,self.wasOn=want.trail==true,on
end
function Guide:destroy()
	if self.light then self.light:Destroy();self.light=nil end
end
-- init.client's one-line hook: GiftChain's deps.guide.
function Guide.hook(deps)
	local guide=Guide.new(deps)
	return function(want)guide:set(want)end,guide
end
return Guide
