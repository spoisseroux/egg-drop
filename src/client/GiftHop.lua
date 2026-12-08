-- Retention slice 3 (artifacts/retention-2026-12-03/SLICE3-BRIEF.md R4, SLICE3-PLAN.md 3.2; Onboard `gifthere`;
-- architect review 4): the first gift's sparkle hop. A tap on the first gift's bubble away from the machine brings the
-- player (and the Bear, the server's carry) to the machine under a white dip, then the Hatch eggs screen opens on the
-- free egg. Fable's timeline (s from the tap):
--   0.00-0.35  the bubble squashes, the Bear chirps and hops once
--   0.35       the poof at .3 gain; the ring of Ring gold sparkles closes, the screen dips to white (Peak) by 0.50
--   0.52       the ask goes ("machineSummon" {hop = id}): the server's move lands under the held white (Fable fixes
--              review 1: the move showed through a half white when it went at 0.35)
--   0.62       the land (held until the answer, at most Hold s more)
--   0.62-0.92  the white clears, the ring opens outward (to 1.07), the landing boop
--   0.80       the machine's dial (nudge: openCrank; Fable render review fix 4: the machine seen before the screen)
--   1.50       done(true): the chain opens the shop on the free egg (fix 4: was 1.1, the scrim hid the machine)
-- Fable render review fix 5: the ring is Ring gold sparkles (Sparkle px) around the player's character, 6 studs closing
-- to 1 (projected each frame, d.anchor), and it opens again from 1 to 6 at the landing over `open` s. Fixes review 2:
-- its 6 studs never span more than StartCap of the screen's height nor reach above the top bar (Hop.ringScale).
-- Fix 4: the machine's "Free egg!" prompt plate is held off (d.hidePrompt) from the tap until the shop covers the
-- prompts (d.covered) or PromptCap s after a landing; a fallback lets it go at once.
-- Only the answer carrying this hop's id counts (MachineSummon.hopAnswer: a buy's {moved = true} never does); "Near" is a
-- success. A refusal, or no answer in time, clears the white and done(false): the chain falls back to the lead.
-- Reduced Motion: no ring, no squash; a plain Fade s fade to white and back.
-- Pure rules first (spec-checked), then the controller. deps: clock(), send(id) (the ask), gui() -> PlayerGui or nil,
--   reduced(), arrived() -> the character is within MachineSummon.Range of the machine (the move replicated), start()
--   (the bubble's squash, the Bear's chirp and hop), sound() (the poof), land() (the landing's boop), nudge() (the
--   machine's dial), anchor() -> (Vector2 the character's screen point, px per stud) or nil, hidePrompt(on), covered()
--   -> the shop holds the prompts off, id() (optional: a fresh id; specs).
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Summon=require(Shared:WaitForChild("MachineSummon"))
local Hop={};Hop.__index=Hop
Hop.T=table.freeze({squash=.35,peak=.5,ask=.52,dip=.62,clear=.92,open=.45,nudge=.8,shop=1.5,hold=1.2,white=.85,ring=12,
	fade=.2})
Hop.RingColor=Color3.fromRGB(255,229,138) -- #FFE58A
Hop.RingStuds=table.freeze({wide=6,tight=1}) -- studs around the character: where the ring closes from and to
Hop.Sparkle=28 -- px, each sparkle (fix 5: was 14)
-- code review nit 1: a sparkle is a 45-degree rounded square, so its tip sits (half-6)*sqrt2+6 px from its centre
Hop.SparkleReach=(Hop.Sparkle/2-6)*math.sqrt(2)+6
Hop.PxPerStud=40 -- no character on screen: the screen centre at this scale
Hop.PromptCap=2 -- s after a landing the prompt plate comes back even if no shop covered it
Hop.StartCap=.35 -- the ring's 6-stud start radius: at most this share of the screen's height
-- Fable follow-ups review (c): twelve 28 px sparkles round a ~25 px ring read as a gold blob. The closed ring keeps a
-- 48 px radius on screen, and the sparkles shrink to 16 px as it closes, growing back over the first Grow s of the opening.
Hop.TightPx=48
Hop.SparkleTight=16
Hop.Grow=.15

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
	local span=if reduced==true then T.fade else T.peak-T.squash
	return T.white*clamp01((t-T.squash)/span)
end
-- Pure: the ring at `t` -> nil (none) or {phase = "close" | "open", k (0..1, eased), radius (studs), fade (0 solid ..
-- 1 gone), size (px, each sparkle)}. Opening: solid for the first half of T.open, fading over the second. Never with Reduced Motion.
function Hop.ring(t,landAt,reduced)
	if reduced==true or type(t)~="number"then return nil end
	local R=Hop.RingStuds
	if type(landAt)=="number"and t>=landAt then
		local raw=(t-landAt)/T.open
		if raw>=1 then return nil end
		local k=ease(raw)
		local grow=clamp01((t-landAt)/Hop.Grow)
		return{phase="open",k=k,radius=R.tight+(R.wide-R.tight)*k,fade=math.max(0,(raw-.5)*2),
			size=Hop.SparkleTight+(Hop.Sparkle-Hop.SparkleTight)*grow}
	end
	if t<T.squash then return nil end
	local k=ease((t-T.squash)/(T.peak-T.squash)) -- closed at the peak, held tight until the land
	return{phase="close",k=k,radius=R.wide-(R.wide-R.tight)*k,fade=0,size=Hop.Sparkle-(Hop.Sparkle-Hop.SparkleTight)*k}
end
-- Pure (fixes review 2): px per stud for the ring. per: the projection's; viewH: the screen's height; centreY: the ring's
-- centre; inset: the top bar's height. The 6-stud start fits within StartCap of the height and below the top bar.
function Hop.ringScale(per,viewH,centreY,inset)
	per=tonumber(per)or Hop.PxPerStud
	local cap=math.huge
	if type(viewH)=="number"and viewH>0 then cap=viewH*Hop.StartCap end
	if type(centreY)=="number"then cap=math.min(cap,centreY-(tonumber(inset)or 0)-Hop.SparkleReach)end
	cap=math.max(cap,Hop.TightPx) -- code review: the same floor as ringPx's wide end
	return math.min(per,cap/Hop.RingStuds.wide)
end
-- Pure: the ring's radius on screen (px) for `radius` studs at `scale` px per stud. The tight end never goes under
-- TightPx; the wide end is the scaled 6 studs (at least TightPx), and between them it runs straight.
function Hop.ringPx(radius,scale)
	local R=Hop.RingStuds
	local wide=math.max(R.wide*(tonumber(scale)or Hop.PxPerStud),Hop.TightPx)
	local f=clamp01(((tonumber(radius)or R.tight)-R.tight)/(R.wide-R.tight))
	return Hop.TightPx+(wide-Hop.TightPx)*f
end
-- The anchor dep's answer -> (Vector2 on screen, px per stud) or nil. Studio check: `anchor and anchor()` keeps only the
-- first return, which lost `per`, so the ring never followed the character (it sat at the screen centre).
function Hop.readAnchor(anchor)
	if type(anchor)~="function"then return nil end
	local ok,at,per=pcall(anchor)
	if ok and typeof(at)=="Vector2"and type(per)=="number"and per>0 then return at,per end
	return nil
end
-- Pure: what happens now. c = {t, sounded, asked, answer ("moved" | "refused" | nil), arrived, landAt, nudged}.
--   "sound"    the poof (once, at `squash`)
--   "ask"      the ask goes (once, at `ask`, the white at its peak)
--   "fallback" refused, or no move by dip + hold
--   "land"     moved and the character there (or the hold's end with the server's moved): the white clears
--   "nudge"    the machine's dial, once, T.nudge - T.dip s after the land (.8 s on time)
--   "shop"     T.shop - T.dip s after the land (1.5 s on time): done(true)
--   "wait"     anything else
function Hop.next(c)
	if type(c)~="table"or type(c.t)~="number"then return "wait"end
	local t=c.t
	if c.sounded~=true and t>=T.squash then return "sound"end
	if not c.asked then return if t>=T.ask then "ask"else "wait"end
	if type(c.landAt)=="number"then
		if c.nudged~=true and t>=c.landAt+(T.nudge-T.dip)then return "nudge"end
		return if t>=c.landAt+(T.shop-T.dip)then "shop"else "wait"
	end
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
	self:holdPrompt(true)
	call(self.d.start)
	return true
end
-- Fix 4: the machine's prompt plate, held off from the tap. on false lets it go (only when this held it).
function Hop:holdPrompt(on)
	if on then
		self.promptUntil=nil
		if not self.promptHeld then self.promptHeld=true;call(self.d.hidePrompt,true)end
	elseif self.promptHeld then
		self.promptHeld=false;self.promptUntil=nil
		call(self.d.hidePrompt,false)
	end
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
	-- a landing keeps the plate off until the shop covers the prompts (or PromptCap s); a fallback lets it go now
	if ok==true then self.promptUntil=self:clock()+Hop.PromptCap else self:holdPrompt(false)end
	if r.done then pcall(r.done,ok==true)end
end
-- Every frame while it runs. -> the state ("idle" when none).
function Hop:step(now)
	now=now or self:clock()
	local r=self.run
	if not r then
		if self.promptHeld and self.promptUntil and(call(self.d.covered)==true or now>=self.promptUntil)then self:holdPrompt(false)end
		return "idle"
	end
	local t=now-r.at
	local arrived=r.answer=="moved"and call(self.d.arrived)==true
	-- code review: step runs on Heartbeat, before the camera follows the moved root, so the first frame it has arrived
	-- projects through the garden's camera; draw keeps the last point that one frame
	if arrived and not r.wasArrived then r.wasArrived=true;r.staleAnchor=true end
	local what=Hop.next({t=t,sounded=r.sounded,asked=r.asked,answer=r.answer,arrived=arrived,
		landAt=r.landAt,nudged=r.nudged})
	if what=="sound"then
		r.sounded=true
		call(self.d.sound)
	elseif what=="ask"then
		r.asked=true
		call(self.d.send,r.id)
	elseif what=="land"then
		r.landAt=math.max(t,T.dip)
		call(self.d.land)
	elseif what=="nudge"then
		r.nudged=true
		call(self.d.nudge)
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
	local centre,scale=nil,nil
	if ring then
		-- around the character (architect review: on the screen in offsets; a lost projection keeps the last point, and
		-- a new phase snaps to its own point, so the ring never jumps to the centre and back)
		local at,per=nil,nil
		if r.staleAnchor then r.staleAnchor=nil else at,per=Hop.readAnchor(self.d.anchor)end
		if at then
			-- code review: snap on the first point of a phase (ringAtPhase), even when that phase's first frames had none
			if r.ringAtPhase~=ring.phase or not r.ringAt then r.ringAt=at;r.ringAtPhase=ring.phase
			else r.ringAt=r.ringAt:Lerp(at,math.min(1,(t-(r.ringT or t))*20))end
			r.ringScale=per
		end
		r.ringT=t
		centre=r.ringAt or self.gui.AbsoluteSize*.5
		local okI,inset=pcall(function()return game:GetService("GuiService"):GetGuiInset().Y end)
		scale=Hop.ringScale(r.ringScale or Hop.PxPerStud,self.gui.AbsoluteSize.Y,centre.Y,if okI then inset else 0)
	end
	for i,dot in ipairs(self.dots)do
		if ring then
			local angle=(i-1)/T.ring*math.pi*2+(if ring.phase=="open"then ring.k*.6 else -ring.k*.6)
			local px=Hop.ringPx(ring.radius,scale)
			local size=ring.size or Hop.Sparkle
			dot.Size=UDim2.fromOffset(size,size)
			dot.Position=UDim2.fromOffset(centre.X+math.cos(angle)*px,centre.Y+math.sin(angle)*px)
			dot.BackgroundTransparency=ring.fade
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
		dot.Name="Sparkle"..i;dot.AnchorPoint=Vector2.new(.5,.5);dot.Size=UDim2.fromOffset(Hop.Sparkle,Hop.Sparkle);dot.BorderSizePixel=0
		dot.BackgroundColor3=Hop.RingColor;dot.Rotation=45;dot.Visible=false;dot.ZIndex=2
		local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,6);corner.Parent=dot
		dot.Parent=gui
		self.dots[i]=dot
	end
	gui.Parent=parent
	self.gui,self.white=gui,white
	return gui
end
function Hop:destroy()
	self.run=nil
	self:holdPrompt(false)
	if self.gui then self.gui:Destroy();self.gui=nil end
end
return Hop
