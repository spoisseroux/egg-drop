-- Retention slice 3 (artifacts/retention-2026-12-03/SLICE3-BRIEF.md R4, SLICE3-PLAN.md 3.2; Onboard `gifthere`;
-- architect review 4): the first gift's sparkle hop. A tap on the first gift's bubble away from the machine brings the
-- player (and the Bear, the server's carry) to the machine under a white dip, then the Hatch eggs screen opens on the
-- free egg. Fable's timeline (s from the tap):
--   0.00-0.35  the bubble squashes, the Bear chirps and hops once
--   0.35       the ask goes ("machineSummon" {hop = id}); the ring of Ring gold sparkles closes, the screen dips to
--              white (Peak) by 0.60; the poof at .3 gain
--   0.60       the move happens under the white (held until the answer, at most Hold s more)
--   0.60-0.90  the white clears, the ring opens outward, the machine's hello (openCrank)
--   1.10       done(true): the chain opens the shop on the free egg
-- Only the answer carrying this hop's id counts (MachineSummon.hopAnswer: a buy's {moved = true} never does); "Near" is a
-- success. A refusal, or no answer in time, clears the white and done(false): the chain falls back to the lead.
-- Reduced Motion: no ring, no squash; a plain Fade s fade to white and back.
-- Pure rules first (spec-checked), then the controller. deps: clock(), send(id) (the ask), gui() -> PlayerGui or nil,
--   reduced(), arrived() -> the character is within MachineSummon.Range of the machine (the move replicated), start()
--   (the bubble's squash, the Bear's chirp and hop), sound() (the poof), land() (the machine's hello), id() (optional:
--   a fresh id; specs).
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Summon=require(Shared:WaitForChild("MachineSummon"))
local Hop={};Hop.__index=Hop
Hop.T=table.freeze({squash=.35,dip=.6,clear=.9,shop=1.1,hold=1.2,white=.85,ring=10,fade=.2})
Hop.RingColor=Color3.fromRGB(255,229,138) -- #FFE58A
Hop.RingRadius=table.freeze({wide=260,tight=40}) -- px: where the ring closes from and to (it opens the other way)

local T=Hop.T
local function clamp01(x)return math.clamp(x,0,1)end
local function ease(x)x=clamp01(x);return 1-(1-x)^2 end
-- Pure: the white's opacity (0..Peak) at `t`. landAt: when the land began (nil: not yet; the white holds). Reduced: the
-- plain fade (Fade s in from `squash`, held, Fade s out from the land).
function Hop.white(t,landAt,reduced)
	if type(t)~="number"or t<T.squash then return 0 end
	if type(landAt)=="number"and t>=landAt then
		local span=if reduced==true then T.fade else T.clear-T.dip
		return T.white*(1-clamp01((t-landAt)/span))
	end
	local span=if reduced==true then T.fade else T.dip-T.squash
	return T.white*clamp01((t-T.squash)/span)
end
-- Pure: the ring at `t` -> nil (none) or {phase = "close" | "open", k (0..1, eased), radius (px)}. Never with Reduced Motion.
function Hop.ring(t,landAt,reduced)
	if reduced==true or type(t)~="number"then return nil end
	local R=Hop.RingRadius
	if type(landAt)=="number"and t>=landAt then
		local k=(t-landAt)/(T.clear-T.dip)
		if k>=1 then return nil end
		k=ease(k)
		return{phase="open",k=k,radius=R.tight+(R.wide-R.tight)*k}
	end
	if t<T.squash then return nil end
	local k=ease((t-T.squash)/(T.dip-T.squash))
	return{phase="close",k=k,radius=R.wide-(R.wide-R.tight)*k}
end
-- Pure: what happens now. c = {t, asked, answer ("moved" | "refused" | nil), arrived, landAt}.
--   "ask"      the ask goes (once, at `squash`)
--   "fallback" refused, or no move by dip + hold
--   "land"     moved and the character there (or the hold's end with the server's moved): the white clears
--   "shop"     ShopAfter s after the land (1.1 s on time): done(true)
--   "wait"     anything else
function Hop.next(c)
	if type(c)~="table"or type(c.t)~="number"then return "wait"end
	local t=c.t
	if not c.asked then return if t>=T.squash then "ask"else "wait"end
	if type(c.landAt)=="number"then return if t>=c.landAt+(T.shop-T.dip)then "shop"else "wait"end
	if c.answer=="refused"then return "fallback"end
	local late=t>=T.dip+T.hold
	if c.answer=="moved"and t>=T.dip and(c.arrived==true or late)then return "land"end
	if late then return "fallback"end
	return "wait"
end

-- ── The controller ───────────────────────────────────────────────────────────────────────────────────────────────────
function Hop.new(deps)
	return setmetatable({d=deps,run=nil,count=0},Hop)
end
local function call(fn,...)if fn then local ok,a=pcall(fn,...);if ok then return a end end;return nil end
function Hop:clock()return if self.d.clock then self.d.clock()else os.clock()end
function Hop:reduced()return call(self.d.reduced)==true end
function Hop:running()return self.run~=nil end
-- Start a hop: done(ok) once (true: at the machine, open the shop; false: fall back to the lead). False while one runs.
function Hop:start(done)
	if self.run then return false end
	self.count+=1
	local id=call(self.d.id)
	if type(id)~="string"or id==""then id="hop"..tostring(self.count).."-"..tostring(math.floor(self:clock()*1000))end
	self.run={id=id,at=self:clock(),done=done,asked=false,reduced=self:reduced()}
	call(self.d.start)
	return true
end
-- The server's machineSummon answer (any: only this hop's id counts). -> true when it was this hop's.
function Hop:answer(packet)
	local r=self.run
	if not r or r.answer then return false end
	local a=Summon.hopAnswer(packet,r.id)
	if not a then return false end
	r.answer=a
	return true
end
function Hop:finish(ok)
	local r=self.run
	if not r then return end
	self.run=nil
	self:draw(nil)
	if r.done then pcall(r.done,ok==true)end
end
-- Every frame while it runs. -> the state ("idle" when none).
function Hop:step(now)
	local r=self.run
	if not r then return "idle"end
	now=now or self:clock()
	local t=now-r.at
	local what=Hop.next({t=t,asked=r.asked,answer=r.answer,arrived=r.answer=="moved"and call(self.d.arrived)==true,landAt=r.landAt})
	if what=="ask"then
		r.asked=true
		call(self.d.sound)
		call(self.d.send,r.id)
	elseif what=="land"then
		r.landAt=math.max(t,T.dip)
		call(self.d.land)
	elseif what=="fallback"then
		self:finish(false);return "fallback"
	elseif what=="shop"then
		self:finish(true);return "shop"
	end
	self:draw(t)
	return what
end
-- The white and the ring (one ScreenGui over the HUD, under modals). t nil: hidden.
function Hop:draw(t)
	local r=self.run
	if t==nil or not r then
		if self.gui then self.gui.Enabled=false end
		return
	end
	local gui=self:mount()
	if not gui then return end
	gui.Enabled=true
	self.white.BackgroundTransparency=1-Hop.white(t,r.landAt,r.reduced)
	local ring=Hop.ring(t,r.landAt,r.reduced)
	for i,dot in ipairs(self.dots)do
		if ring then
			local angle=(i-1)/T.ring*math.pi*2+(if ring.phase=="open"then ring.k*.6 else -ring.k*.6)
			dot.Position=UDim2.new(.5,math.cos(angle)*ring.radius,.5,math.sin(angle)*ring.radius)
			dot.BackgroundTransparency=if ring.phase=="open"then ring.k else 0
			dot.Visible=true
		else dot.Visible=false end
	end
end
function Hop:mount()
	if self.gui and self.gui.Parent then return self.gui end
	local parent=call(self.d.gui)
	if not parent then return nil end
	local gui=Instance.new("ScreenGui")
	gui.Name="EggDropGiftHop";gui.IgnoreGuiInset=true;gui.ResetOnSpawn=false;gui.DisplayOrder=40;gui.Enabled=false
	local white=Instance.new("Frame")
	white.Name="White";white.Size=UDim2.fromScale(1,1);white.BorderSizePixel=0;white.BackgroundColor3=Color3.new(1,1,1)
	white.BackgroundTransparency=1;white.Active=false;white.Parent=gui
	self.dots={}
	for i=1,T.ring do
		local dot=Instance.new("Frame")
		dot.Name="Sparkle"..i;dot.AnchorPoint=Vector2.new(.5,.5);dot.Size=UDim2.fromOffset(14,14);dot.BorderSizePixel=0
		dot.BackgroundColor3=Hop.RingColor;dot.Rotation=45;dot.Visible=false;dot.ZIndex=2
		local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,3);corner.Parent=dot
		dot.Parent=gui
		self.dots[i]=dot
	end
	gui.Parent=parent
	self.gui,self.white=gui,white
	return gui
end
function Hop:destroy()
	self.run=nil
	if self.gui then self.gui:Destroy();self.gui=nil end
end
return Hop
