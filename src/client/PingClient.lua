-- Pings on the client (retention slice 8; artifacts/handoff-2026-12/FABLE-BRIEFS-RETENTION.md 3, PLAN-RETENTION row 8
-- wins). Snapshot-driven: everything waits for `public.ping`, which the server sends only while Onboard `pings` is on AND
-- this place has its two notification strings (Pings.sendable). No key (live, the beta and Studio today): nothing here
-- draws, sends, or asks Roblox anything; ExperienceNotificationService is never touched.
--   the ask     after a tuck seen THIS session (public.nest.tucked false -> true), once a session, only while the server
--               says this save may be asked (public.ping.ask: twice per save at most, 3 game days apart, never after a
--               second "No thanks") AND Roblox says this player may be prompted
--               (ExperienceNotificationService:CanPromptOptInAsync, client only, pcall'd; false for under-13s, for a player
--               already opted in and for one prompted in the last 30 days). Only then is the card drawn: an under-13 never
--               sees any trace of it. The house glass card, bottom centre above the HUD rail, the egg (or the "?" pal) on
--               its left, one TipChime; it closes by itself after Pings.AskSeconds (not an ask, never a "No").
--   Yes         "yes" to the server (an ask counted) and this device's UTC offset, then Roblox's own prompt
--               (PromptOptIn). Its close says and records nothing (code review 2: accept and decline look the same; the
--               sender asks Roblox before each send). Nothing is ever gated on opting in.
--   No thanks   "no" to the server.
--   zone        once a session, after a yes: the UTC offset in minutes (memory only on the server; no offset, no ping).
--   launch      a join from a tapped ping (the player's PingLaunch attribute = "nest", PingHost:join): once the garden is
--               free, the Show me prints lead to the nest, its pin saying "Hatch me!". The egg cranks as it always does.
--   preview     "/ping ask" (owner, beta/Studio): the card drawn with buttons that only close it.
-- Pure rules (model, tucked, shouldAsk, offset) are covered by scripts/Pings.spec.lua. Built and owned by RoomView
-- (Room.new, garden1Step), never in init.client (its register limit).
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local Shared=ReplicatedStorage.Shared
local UICopy=require(Shared.UICopy)
local Pings=require(Shared.Pings)
local Ping={}
Ping.Remote="HatchRequest"
Ping.Action="ping"
Ping.CheckEvery=.25
Ping.Width=360          -- the card's width at most (a phone: the screen less 24)
Ping.Bottom=128         -- px above the bottom edge (over the HUD rail on a phone)
Ping.Launch="PingLaunch"
Ping.Preview="PingAskPreview"
Ping.Color=table.freeze({cream=Color3.fromHex("#FFF4DC"),ink=Color3.fromHex("#15143A"),soft=Color3.fromHex("#6B6A8A"),
	gold=Color3.fromHex("#FFC14D"),egg=Color3.fromHex("#F3E3C8"),glass=Color3.fromHex("#FFFDF6")})

-- ── Pure ─────────────────────────────────────────────────────────────────────────────────────────────────────────
-- The checked view of public.ping, or nil (no key: the switch is off or there are no strings).
function Ping.model(snapshot)
	local p=type(snapshot)=="table"and snapshot.ping or nil
	if type(p)~="table"then return nil end
	return{ask=p.ask==true,on=p.on==true}
end
-- The nest's tuck as the snapshot shows it: true (tucked, not ready), false (an egg not tucked), nil (no egg / no key).
function Ping.tucked(snapshot)
	local n=type(snapshot)=="table"and snapshot.nest or nil
	if type(n)~="table"then return nil end
	if n.ready==true then return nil end
	return n.tucked==true
end
-- Does the egg in the nest hold the pal (the "?" on the card) rather than a Bonus Egg?
function Ping.pal(snapshot)
	local n=type(snapshot)=="table"and snapshot.nest or nil
	return type(n)=="table"and type(n.gift)=="table"and n.gift.kind=="pet"
end
-- Ask now? s = {model, tuckSeen (a tuck this session), asked (this session), free (the garden)}
function Ping.shouldAsk(s)
	return type(s)=="table"and s.model~=nil and s.model.ask==true and s.tuckSeen==true and s.asked~=true and s.free==true
end
-- This device's UTC offset in minutes, to the nearest 15 (DateTime), or nil. `at` (specs): a DateTime.
function Ping.offsetNow(at)
	local ok,off=pcall(function()
		local t=at or DateTime.now()
		return Pings.offset(t:ToLocalTime(),t:ToUniversalTime())
	end)
	return if ok then off else nil
end

-- ── The controller (RoomView owns it) ────────────────────────────────────────────────────────────────────────────
local Ctrl={};Ctrl.__index=Ctrl
Ping.Ctrl=Ctrl
-- deps (optional, specs): snapshot(), send(value), canPrompt() -> bool, prompt(onClosed), now(), gui().
function Ping.new(room,deps)
	deps=deps or {}
	local self=setmetatable({room=room,d=deps,checkAt=-math.huge},Ctrl)
	self.snapshot=deps.snapshot or function()return require(script.Parent.OwnerSnapshot).read()end
	self.now=deps.now or os.clock
	-- a preview asked before this view was built is not shown again (only a new /ping ask)
	pcall(function()self.previewAt=Players.LocalPlayer:GetAttribute(Ping.Preview)end)
	return self
end
function Ctrl:send(value)
	if self.d.send then pcall(self.d.send,value);return end
	pcall(function()
		local snap=self.snapshot()
		ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(Ping.Remote):FireServer(Ping.Action,value,type(snap)=="table"and snap.revision or 0)
	end)
end
-- Roblox's answer (client only; any error is "no").
function Ctrl:canPrompt()
	if self.d.canPrompt then local ok,v=pcall(self.d.canPrompt);return ok and v==true end
	local ok,v=pcall(function()return game:GetService("ExperienceNotificationService"):CanPromptOptInAsync()end)
	return ok and v==true
end
-- Roblox's prompt; onClosed once it closes (or at once if it could not open).
function Ctrl:prompt(onClosed)
	if self.d.prompt then pcall(self.d.prompt,onClosed);return end
	local service=game:GetService("ExperienceNotificationService")
	local done=false
	local connection
	local function finish()
		if done then return end
		done=true
		if connection then connection:Disconnect()end
		task.spawn(onClosed)
	end
	connection=service.OptInPromptClosed:Connect(finish)
	local ok=pcall(function()service:PromptOptIn()end)
	if not ok then finish()end
end
-- The garden roam is free (AwayClient's rule, the shared subset).
function Ctrl:free()
	local r=self.room
	if type(r)~="table"or r.destroyed or r.mode~="Room"or r.target~="Room"or r.busy or r.focusing or r.focusTransitioning or r.menuOpen then return false end
	if r.overlayOpen and r.overlayOpen()then return false end
	if r.garden1Blocked and r:garden1Blocked()then return false end
	return true
end
function Ctrl:gui()
	if self.d.gui then return self.d.gui()end
	return Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

function Ctrl:step()
	if self.destroyed then return end
	local now=self.now()
	if now-self.checkAt<Ping.CheckEvery then return end
	self.checkAt=now
	self:previewStep()
	self:launchStep()
	local snap=self.snapshot()
	local m=Ping.model(snap)
	if not m then self.lastTucked=nil;return end -- off: nothing at all
	if m.on and not Ping.zoneSent then
		local off=Ping.offsetNow()
		if off then Ping.zoneSent=true;self:send({k="zone",off=off})end
	end
	local tucked=Ping.tucked(snap)
	if self.lastTucked==false and tucked==true then self.tuckSeen=true end
	if tucked~=nil then self.lastTucked=tucked end
	if Ping.shouldAsk({model=m,tuckSeen=self.tuckSeen,asked=Ping.asked,free=self:free()})then
		Ping.asked=true -- once a session (a rebuilt view does not ask again)
		task.spawn(function()
			if not self:canPrompt()or self.destroyed then return end -- an under-13 (or already opted in): no trace
			self:show(false,Ping.pal(self.snapshot()))
		end)
	end
end
-- "/ping ask": the preview card (buttons only close it).
function Ctrl:previewStep()
	local player=Players.LocalPlayer
	local okAt,at=pcall(function()return player and player:GetAttribute(Ping.Preview)end)
	if not okAt then return end
	if at==nil or at==self.previewAt then return end
	self.previewAt=at
	self:show(true,Ping.pal(self.snapshot()))
end
-- A tapped ping's join: the Show me prints to the nest, once a session (Ping.launched survives a rebuilt view), when the
-- garden is free.
function Ctrl:launchStep()
	if Ping.launched then return end
	local player=Players.LocalPlayer
	local okLabel,label=pcall(function()return player and player:GetAttribute(Ping.Launch)end)
	if not okLabel then return end
	if label~="nest"then return end
	if not self:free()then return end
	Ping.launched=true
	pcall(function()
		local Corner=require(Shared.EggCorner)
		local Onboard=require(Shared.Onboard)
		local trail=require(script.Parent.ThingsTrail).new({world=workspace,
			root=function()
				local character=player.Character
				local root=character and character:FindFirstChild("HumanoidRootPart")
				return root and root.Position
			end,
			free=function()return self:free()end,busy=function()return false end,
			reduced=function()return game:GetService("GuiService").ReducedMotionEnabled==true end,
			glow=function()return Onboard.on("trail2")end})
		self.trail=trail
		trail:start({position=Corner.nestSpot(),name=UICopy.get("onb3.nest.ready")})
	end)
end

-- ── The card ─────────────────────────────────────────────────────────────────────────────────────────────────────
local function make(class,parent,props)
	local o=Instance.new(class)
	for k,v in pairs(props or {})do o[k]=v end
	o.Parent=parent
	return o
end
local function label(parent,name,size,color,props)
	local t=make("TextLabel",parent,{Name=name,BackgroundTransparency=1,Font=Enum.Font.FredokaOne,TextSize=size,TextColor3=color,
		TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,AutoLocalize=false})
	for k,v in pairs(props or {})do t[k]=v end
	return t
end
function Ctrl:chime()
	pcall(function()
		local Chime=require(script.Parent.TipChime)
		local id=Chime.SoundIds[1]
		if not id then return end
		local s=Instance.new("Sound");s.SoundId="rbxassetid://"..tostring(id);s.Volume=Chime.Volume
		s.Parent=game:GetService("SoundService");game:GetService("SoundService"):PlayLocalSound(s);game:GetService("Debris"):AddItem(s,3)
	end)
end
function Ctrl:close()
	if self.card then pcall(function()self.card:Destroy()end)end
	self.card=nil
end
-- preview: buttons only close it. pal: the "?" pal on the left, else the egg.
function Ctrl:show(preview,pal)
	if self.destroyed then return false end
	local parent=self:gui()
	if typeof(parent)~="Instance"then return false end
	self:close()
	local screen=make("ScreenGui",nil,{Name="PingAsk",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=40,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
	local viewW=(workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.X)or 800
	local w=math.min(Ping.Width,viewW-24)
	local card=make("Frame",screen,{Name="Card",AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-Ping.Bottom+40),Size=UDim2.fromOffset(w,132),
		BackgroundColor3=Ping.Color.glass,BackgroundTransparency=.08})
	make("UICorner",card,{CornerRadius=UDim.new(0,18)})
	make("UIStroke",card,{Color=Ping.Color.ink,Thickness=2,Transparency=.2})
	-- the egg (an oval) or the "?" pal on a disc, on the left
	local disc=make("Frame",card,{Name="Disc",Position=UDim2.fromOffset(14,18),Size=UDim2.fromOffset(52,52),BackgroundColor3=Ping.Color.cream})
	make("UICorner",disc,{CornerRadius=UDim.new(1,0)})
	if pal then
		label(disc,"Pal",30,Ping.Color.ink,{Size=UDim2.fromScale(1,1),Text="?",TextXAlignment=Enum.TextXAlignment.Center})
	else
		local egg=make("Frame",disc,{Name="Egg",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.52),Size=UDim2.fromOffset(28,36),BackgroundColor3=Ping.Color.egg})
		make("UICorner",egg,{CornerRadius=UDim.new(.5,0)})
		make("UIStroke",egg,{Color=Ping.Color.ink,Thickness=1.5,Transparency=.3})
	end
	label(card,"Title",18,Ping.Color.ink,{Position=UDim2.fromOffset(78,14),Size=UDim2.new(1,-92,0,24),Text=UICopy.get("ping.ask.title"),TextScaled=false})
	label(card,"Sub",14,Ping.Color.soft,{Position=UDim2.fromOffset(78,40),Size=UDim2.new(1,-92,0,36),Text=UICopy.get("ping.ask.sub"),Font=Enum.Font.Gotham})
	local function button(name,text,x,primary,onTap)
		local b=make("TextButton",card,{Name=name,AutoLocalize=false,Position=UDim2.new(x,if x==0 then 14 else 6,1,-48),Size=UDim2.new(.5,-20,0,36),
			BackgroundColor3=if primary then Ping.Color.gold else Ping.Color.cream,Text=text,Font=Enum.Font.FredokaOne,TextSize=16,TextColor3=Ping.Color.ink})
		make("UICorner",b,{CornerRadius=UDim.new(0,12)})
		make("UIStroke",b,{Color=Ping.Color.ink,Thickness=1.5,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
		b.Activated:Connect(function()pcall(onTap)end)
		return b
	end
	local answered=false
	button("No",UICopy.get("ping.ask.no"),0,false,function()
		if answered then return end
		answered=true
		self:close()
		if not preview then self:send({k="no"})end
	end)
	button("Yes",UICopy.get("ping.ask.yes"),.5,true,function()
		if answered then return end
		answered=true
		self:close()
		if preview then return end
		self:answerYes()
	end)
	screen.Parent=parent
	self.card=screen
	self:chime()
	-- slide up (Reduced Motion: in place)
	pcall(function()
		if game:GetService("GuiService").ReducedMotionEnabled then card.Position=UDim2.new(.5,0,1,-Ping.Bottom);return end
		game:GetService("TweenService"):Create(card,TweenInfo.new(.28,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=UDim2.new(.5,0,1,-Ping.Bottom)}):Play()
	end)
	-- closes by itself (not an ask)
	task.delay(Pings.AskSeconds,function()
		if self.card==screen and not answered then self:close()end
	end)
	return true
end
-- "Yes, ping me": the yes and this device's offset to the server, then Roblox's own prompt.
function Ctrl:answerYes()
	self:send({k="yes"})
	-- the offset now (the server keeps it for this session); the step's zone report then has nothing to add
	local off=Ping.offsetNow()
	if off then Ping.zoneSent=true;self:send({k="zone",off=off})end
	-- Code review 2: when the prompt closes nothing is said or recorded (OptInPromptClosed cannot tell accept from
	-- decline, and a second CanPromptOptInAsync is false after either); the sender asks Roblox before each send.
	self:prompt(function()end)
end
function Ctrl:destroy()
	self.destroyed=true
	self:close()
	if self.trail then pcall(function()self.trail:stop("gone")end)end
end
return Ping
