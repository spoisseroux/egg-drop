-- Invites, the client (retention slice 7, artifacts/retention-2026-12-03/SLICE7-PLAN.md 7.2, Fable's calls 1-2 and the
-- architect table 7.1-7.7, which wins). Onboard `invite` (default OFF on live, the beta turns it on) shows or hides all of
-- it; nothing here is a server fact, and nothing is ever a reward (slice 7 pays nothing; no copy mentions an egg).
--   available   SocialService:CanSendGameInviteAsync, cached CanSendEvery s (an error is no). No: every offer and the
--               button stay hidden, and offer 1 is NOT marked (a later arrival can ask).
--   prompt      SocialService:PromptGameInvite with ExperienceInviteOptions: PromptMessage (UICopy invite.prompt),
--               LaunchData (Invite.launchData: a label, never an id) and InviteMessageId once Spencer's string exists
--               (Invite.MessageIds). Reports `shown`; GameInvitePromptClosed reports `sent` (with the recipients'
--               count, never their ids) or `closed` (an empty list: older Roblox builds may never fill it).
--   Offer 1     after a pal's arrival hatch (CoachCards' afterArrival): PalDelay s after the reveal closes, the garden
--   (`pal`)     free, a small card at the bottom ("Show a friend your new pal?", [Invite] [Not now], the same size),
--               closing itself after PalClose s (Not now). Once per save: TeachMarks `inviteAsked`, sent on show
--               (FavPrompt's way; the server takes it only while `invite` is on, architect 7.1).
--   Offer 2     in a Pet Park site with no other player for ParkAlone s: a tappable rail line ("It's quiet today.
--   (`park`)    Invite a friend to play?") for ParkShow s, gone when the owner leaves. Once a session.
--   Offer 3     the permanent "Invite a friend" button in the CompanionsHub header (architect 7.2; never the Pocket menu,
--   (`menu`)    the in-round pause menu): CompanionsHub asks menuShown() and calls prompt("menu").
--   Landing     the server's one-shot board attributes (architect 7.6): InviteLanding (the invitee: "{name} invited you!
--               They're here in the garden." or "... Welcome!") and InviteJoined (the inviter: "{name} is here! They came
--               from your invite."). Each `s` once, on the rail, when the garden is free (never over a hatch).
--   Find        architect 7.5 (no pivot): with the inviter in this server, a tappable "Find {name}" line once, after
--               graduation for a new save or FindAfter s after the toast for a returning one; gone after FindShow s. A
--               tap starts the Show me trail to the inviter (ending within TrailArrive studs, after the trail's own time
--               or TrailMax s, or when the inviter goes into a round or the Park). No arrow, no repeat.
-- Retention slice 10 (the Friend Egg, Onboard `invitereward`; the server is the truth):
--   Egg line    offer 1's card gains invite.eggLine under its question while the snapshot's `invite.line` is true (the
--               switch on and the inviter under 3 paid: never promise what the build will not pay). Offer 3 (the hub's
--               header button) has no room for a line: not drawn there (Fable to place).
--   Toasts      the server's one-shot FriendEgg board attribute ({s, side, n}): friendEgg.toast.invitee / .inviter, each
--               `s` once, on the rail when the garden is free, gated on `invitereward` (not `invite`). No toast for a
--               waiting or refused egg (there is no such attribute).
-- Pure rules first (spec-checked), then the controller on injected deps; init.client mounts it.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local HttpService=game:GetService("HttpService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Shared=ReplicatedStorage:WaitForChild("Shared")
local Invite=require(Shared:WaitForChild("Invite"))
local Teach=require(Shared:WaitForChild("TeachMarks"))
local Client={};Client.__index=Client
Client.CanSendEvery=60
Client.PalDelay=2     -- s after the arrival hatch closes
Client.PalFree=10     -- s the garden may stay busy after that before this arrival does not ask
Client.PalClose=12    -- s the card stays (then it counts as Not now)
Client.ParkAlone=20   -- s alone in a park site before the line
Client.ParkShow=10    -- s the line stays
Client.FindShow=15    -- s the Find line stays
Client.FindAfter=5    -- s after a returning invitee's toast
Client.TrailArrive=6
Client.TrailMax=30
Client.ToastWait=900  -- s a landing toast may wait for a free garden (a new save's comes after the Welcome round)
Client.Every=.5
Client.MaxErrors=5
Client.Card=table.freeze({phone=table.freeze({w=360,h=104,text=16,bw=150,bh=40}),desktop=table.freeze({w=440,h=112,text=18,bw=170,bh=44}),
	bottom=24,rise=8,fadeIn=.24,fadeOut=.16,subH=34}) -- subH: slice 10's egg line (two short lines at phone size)

-- ── Pure ─────────────────────────────────────────────────────────────────────────────────────────────────────────
-- Has this save been asked (offer 1's latch)? Graduated (the course over)?
function Client.asked(state)return type(state)=="table"and Teach.has(state.teachMask,"inviteAsked")end
function Client.graduated(state)return type(state)=="table"and Teach.has(state.teachMask,"done")end
-- Offer 1: live = {on (Onboard `invite`), available (CanSend), asked (the saved latch), session (shown this session)}.
function Client.palDue(live)
	return type(live)=="table"and live.on==true and live.available==true and live.asked~=true and live.session~=true
end
-- The button (offer 3): on and the player can send.
function Client.menuDue(live)return type(live)=="table"and live.on==true and live.available==true end
-- Offer 2: is the owner (at `me`) inside a park site with no other player (`others`, positions) in the same site?
-- siteAt(position) -> the site or nil (ParkLayout.siteAt).
function Client.parkAlone(me,others,siteAt)
	if typeof(me)~="Vector3"then return false end
	local ok,site=pcall(siteAt,me)
	if not ok or site==nil then return false end
	for _,at in ipairs(others or {})do
		if typeof(at)=="Vector3"then
			local okOther,other=pcall(siteAt,at)
			if okOther and other~=nil and other==site then return false end
		end
	end
	return true
end
-- Offer 2's clock: st = {alone, shown}; live = {on, available, free}. -> "show" once, after ParkAlone s alone.
function Client.parkTick(st,alone,dt,live)
	if st.shown then return nil end
	if not(type(live)=="table"and live.on==true and live.available==true and live.free==true and alone==true)then st.alone=0;return nil end
	st.alone=(st.alone or 0)+dt
	if st.alone>=Client.ParkAlone then st.shown=true;return "show"end
	return nil
end
-- A board attribute's JSON: InviteLanding {s, n, here, id, new} / InviteJoined {s, n, id}. -> the table, or nil.
function Client.parse(raw)
	if type(raw)~="string"or raw==""or #raw>400 then return nil end
	local ok,v=pcall(HttpService.JSONDecode,HttpService,raw)
	if not ok or type(v)~="table"or type(v.s)~="number"then return nil end
	return {s=v.s,n=if type(v.n)=="string"and v.n~=""then v.n else nil,here=v.here==true,id=tonumber(v.id),new=v.new==true,
		side=if v.side=="inviter"then "inviter"elseif v.side=="invitee"then "invitee"else nil}
end
-- Slice 10: the offers' egg line (UICopy invite.eggLine) while the snapshot says so (`invite.line`), else nil.
function Client.eggLine(state)
	local invite=type(state)=="table"and state.invite or nil
	if type(invite)~="table"or invite.line~=true then return nil end
	return require(Shared.UICopy).get("invite.eggLine")
end
-- The toast's UICopy key and vars. kind "landing" (the invitee) or "joined" (the inviter).
function Client.toastKey(kind,data)
	local name=data and data.n
	if kind=="friendEgg"then return(if data and data.side=="inviter"then "friendEgg.toast.inviter"else "friendEgg.toast.invitee"),name end
	if kind=="joined"then return "invite.land.joined",name end
	return(if data and data.here then "invite.land.here"else "invite.land.away"),name
end
-- The Find line: ctx = {graduated, since (s since the landing toast), inviterHere}.
function Client.findDue(landing,ctx)
	if type(landing)~="table"or not landing.here or type(ctx)~="table"or ctx.inviterHere~=true then return false end
	if landing.new then return ctx.graduated==true end
	return(tonumber(ctx.since)or 0)>=Client.FindAfter
end
-- Should a running Find trail stop? t = {age, inviterHere, inviterMode (its board's Mode), inviterInPark}.
function Client.trailStops(t)
	return(t.age or 0)>=Client.TrailMax or t.inviterHere~=true or(t.inviterMode~=nil and t.inviterMode~="Room")or t.inviterInPark==true
end
-- Pure: the card's size for a W x H screen (the phone card under 900 wide or 500 high).
function Client.cardSize(W,H)
	return if(tonumber(W)or 0)<900 or(tonumber(H)or 0)<500 then Client.Card.phone else Client.Card.desktop
end

-- ── The controller ─────────────────────────────────────────────────────────────────────────────────────────────────
-- deps: board (my board folder), gui() (PlayerGui), free() (the garden free: Room, no menu, no hatch), state() (the owner
-- snapshot), report(stage, where, n) (the `invite` action), mark(id) (teachMark), trail(target) -> a started trail or nil
-- (the Show me trail), reduced(). Specs may pass on(feature), clock(), social, player, heartbeat, rail (enqueue), siteAt,
-- positions() -> me, {others}, inviterInfo(id) -> {here, at, mode, inPark}, card (a drawer).
function Client.mount(deps)
	local self=setmetatable({d=deps,canSend=false,canSendAt=-math.huge,park={alone=0},seen={},queue={},errors=0,since=0},Client)
	self.clock=deps.clock or os.clock
	self.social=deps.social or game:GetService("SocialService")
	self.player=deps.player or Players.LocalPlayer
	pcall(function()
		self.closedLink=self.social.GameInvitePromptClosed:Connect(function(who,ids)self:closed(who,ids)end)
	end)
	if deps.board then
		for _,attr in ipairs({"InviteLanding","InviteJoined","FriendEgg"})do
			pcall(function()deps.board:GetAttributeChangedSignal(attr):Connect(function()self:note(attr)end)end)
			self:note(attr)
		end
	end
	local link;link=(deps.heartbeat or RunService.Heartbeat):Connect(function(dt)
		local ok,problem=pcall(self.step,self,dt)
		if ok then return end
		self.errors+=1
		warn("[Invite] client: "..tostring(problem))
		if self.errors>=Client.MaxErrors then link:Disconnect()end
	end)
	self.link=link
	return self
end
function Client:on(feature)
	feature=feature or "invite"
	if self.d.on then return self.d.on(feature)==true end
	local ok,on=pcall(function()return require(Shared.Onboard).on(feature)end)
	return ok and on==true
end
function Client:state()
	if self.d.state then local ok,s=pcall(self.d.state);return if ok then s else nil end
	return require(script.Parent.OwnerSnapshot).read()
end
function Client:free()
	local ok,free=pcall(self.d.free)
	return ok and free==true
end
-- CanSendGameInviteAsync, at most every CanSendEvery s, in its own thread (it yields).
function Client:refresh()
	if self.refreshing or self.clock()-self.canSendAt<Client.CanSendEvery then return end
	self.refreshing=true;self.canSendAt=self.clock()
	task.spawn(function()
		local ok,can=pcall(self.social.CanSendGameInviteAsync,self.social,self.player)
		self.canSend=ok and can==true
		self.refreshing=false
	end)
end
function Client:available()return self.canSend==true end
function Client:menuShown()return Client.menuDue({on=self:on(),available=self:available()})end
function Client:report(stage,where,n)
	if self.d.report then pcall(self.d.report,stage,where,n or 0)end
end
-- Roblox's invite picker for `where` (pal | park | menu). -> true when it opened.
function Client:prompt(where)
	if not Invite.Where[where]or not self:on()or not self:available()then return false end
	local now=self.clock()
	if self.promptAt and now-self.promptAt<1 then return false end
	self.promptAt=now
	local ok=pcall(function()
		local options=Instance.new("ExperienceInviteOptions")
		options.PromptMessage=require(Shared.UICopy).get("invite.prompt")
		options.LaunchData=Invite.launchData(where)
		local id=Invite.messageId(game.PlaceId)
		if id then options.InviteMessageId=id end
		self.social:PromptGameInvite(self.player,options)
	end)
	if ok then self.lastWhere=where;self:report("shown",where,0)end
	return ok
end
function Client:closed(who,ids)
	if who~=self.player or not self.lastWhere then return end
	local n=if type(ids)=="table"then #ids else 0
	self:report(if n>0 then "sent"else "closed",self.lastWhere,math.min(n,Invite.MaxRecipients))
	self.lastWhere=nil
end
-- Offer 1's hook (CoachCards afterArrival): ask after the reveal, if it is due then.
function Client:offerPal(petId)
	if not self:on()then return end
	self.pal={at=self.clock(),petId=petId}
end
function Client:note(attr)
	local raw=self.d.board and self.d.board:GetAttribute(attr)
	local data=Client.parse(raw)
	if not data then return end
	local kind=if attr=="InviteJoined"then "joined"elseif attr=="FriendEgg"then "friendEgg"else "landing"
	local key=kind..":"..data.s
	if self.seen[key]then return end
	self.seen[key]=true
	table.insert(self.queue,{kind=kind,data=data,at=self.clock()})
end
function Client:rail(text,activate,duration,key)
	if self.d.rail then return self.d.rail(text,activate,duration,key)end
	local host=self.d.gui and self.d.gui()
	if not host then return nil end
	return require(script.Parent.NotificationRail).enqueue(host,key or("invite:"..tostring(self.clock())),
		{text=text,activate=activate,duration=duration,fit=true})
end
local function copy(key,name)
	local UICopy=require(Shared.UICopy)
	return UICopy.get(key,{name=name or UICopy.get("invite.someone")})
end
function Client:step(dt)
	self.since+=dt
	if self.since<Client.Every then return end
	dt,self.since=self.since,0
	local now=self.clock()
	local on=self:on()
	-- Code review 1: the card never sits over a round, a menu or a hatch, and goes with the switch (as Not now)
	if self.card and self.cardDone and(not on or not self:free())then self.cardDone(false)end
	if on then self:refresh()end
	self:stepToasts(now)
	if not on then
		self.pal=nil
		if self.parkLine then self.parkLine:cancel();self.parkLine=nil end
		return
	end
	self:stepPal(now)
	self:stepPark(now,dt)
	self:stepFind(now)
	self:stepTrail(now)
end
function Client:stepPal(now)
	local pal=self.pal
	if not pal or self.card then return end
	if now-pal.at<Client.PalDelay then return end
	local live={on=true,available=self:available(),asked=Client.asked(self:state()),session=self.palSession}
	if not Client.palDue(live)then self.pal=nil;return end -- not marked: a later arrival may ask
	if not self:free()then
		if now-pal.at>Client.PalDelay+Client.PalFree then self.pal=nil end
		return
	end
	self.pal=nil
	self.palSession=true
	pcall(self.d.mark,"inviteAsked") -- marked on show (FavPrompt's way): never repeats once saved
	local UICopy=require(Shared.UICopy)
	local card=self.d.card or Client.drawer(self.d.gui and self.d.gui(),self.d.reduced)
	self.card={drawer=card,at=now}
	local function done(invite)
		if not self.card or self.card.drawer~=card then return end
		self.card=nil
		pcall(card.hide)
		if invite then self:prompt("pal")end
	end
	self.cardDone=done
	pcall(card.show,UICopy.get("invite.pal.title"),UICopy.get("invite.go"),UICopy.get("invite.later"),function()done(true)end,function()done(false)end,
		Client.eggLine(self:state())) -- slice 10: the egg line under the question, while the snapshot says so
end
function Client:positions()
	if self.d.positions then return self.d.positions()end
	local function rootOf(player)
		local character=player.Character
		local root=character and character:FindFirstChild("HumanoidRootPart")
		return root and root.Position
	end
	local others={}
	for _,other in ipairs(Players:GetPlayers())do
		if other~=self.player then local at=rootOf(other);if at then table.insert(others,at)end end
	end
	return rootOf(self.player),others
end
function Client:siteAt()
	if self.d.siteAt then return self.d.siteAt end
	local Park=require(Shared.ParkLayout)
	return function(at)return Park.siteAt(at)end
end
function Client:stepPark(now,dt)
	if self.card and self.cardDone and now-self.card.at>=Client.PalClose then self.cardDone(false)end
	local me,others=self:positions()
	local siteAt=self:siteAt()
	local inside=typeof(me)=="Vector3"and select(2,pcall(siteAt,me))~=nil
	if self.parkLine and(not inside or now-self.parkLineAt>=Client.ParkShow)then self.parkLine:cancel();self.parkLine=nil end
	local alone=Client.parkAlone(me,others,siteAt)
	if Client.parkTick(self.park,alone,dt,{on=true,available=self:available(),free=self:free()})=="show"then
		self.parkLineAt=now
		self.parkLine=self:rail(require(Shared.UICopy).get("invite.park"),function()self:prompt("park");return true end,Client.ParkShow,"invite:park")
	end
end
function Client:stepToasts(now)
	local head=self.queue[1]
	if not head then return end
	if now-head.at>Client.ToastWait then table.remove(self.queue,1);return end
	if not self:on(if head.kind=="friendEgg"then "invitereward"else "invite")or not self:free()then return end
	table.remove(self.queue,1)
	local key,name=Client.toastKey(head.kind,head.data)
	self:rail(copy(key,name),nil,nil,"invite:"..head.kind..":"..head.data.s)
	if head.kind=="landing"and head.data.here and head.data.id then
		self.find={landing=head.data,at=now}
	end
end
function Client:inviterInfo(id)
	if self.d.inviterInfo then return self.d.inviterInfo(id)end
	local inviter=Players:GetPlayerByUserId(id)
	local character=inviter and inviter.Character
	local root=character and character:FindFirstChild("HumanoidRootPart")
	local boards=ReplicatedStorage:FindFirstChild("EggDropBoards")
	local folder=boards and boards:FindFirstChild(tostring(id))
	local inPark=false
	if root then local okPark,site=pcall(self:siteAt(),root.Position);inPark=okPark and site~=nil end
	return {here=inviter~=nil,at=root and root.Position,mode=folder and folder:GetAttribute("Mode"),inPark=inPark}
end
function Client:stepFind(now)
	local find=self.find
	if not find or find.done then return end
	local info=self:inviterInfo(find.landing.id)
	if not Client.findDue(find.landing,{graduated=Client.graduated(self:state()),since=now-find.at,inviterHere=info.here})then return end
	if not self:free()then return end
	find.done=true
	local name=find.landing.n
	self:rail(copy("invite.find",name),function()return self:startTrail(find.landing.id,name)end,Client.FindShow,"invite:find")
end
function Client:startTrail(id,name)
	local info=self:inviterInfo(id)
	if not info.here or typeof(info.at)~="Vector3"or not self.d.trail then return false end
	local target={position=info.at,name=name or require(Shared.UICopy).get("invite.someone"),arrive=Client.TrailArrive}
	local ok,trail=pcall(self.d.trail,target)
	if not ok or not trail then return false end
	self.trailing={trail=trail,target=target,id=id,at=self.clock()}
	return true
end
function Client:stepTrail(now)
	local t=self.trailing
	if not t then return end
	local trail=t.trail
	if trail.target~=t.target then self.trailing=nil;return end -- ended (arrived, its own time) or another trail took over
	local info=self:inviterInfo(t.id)
	if Client.trailStops({age=now-t.at,inviterHere=info.here,inviterMode=info.mode,inviterInPark=info.inPark})then
		pcall(trail.stop,trail,"invite")
		self.trailing=nil
	end
end
function Client:destroy()
	if self.link then self.link:Disconnect()end
	if self.closedLink then self.closedLink:Disconnect()end
	if self.card then pcall(self.card.drawer.hide)end
	if self.parkLine then self.parkLine:cancel()end
end

-- The card (Fable's calls 1): bottom centre, 24 over the safe area, panel fill and a 2 px ink stroke, one line and two
-- buttons of one size ([Invite] [Not now]). Rises 8 px and fades in .24 s; fades .16 s. Not a modal: the garden stays
-- playable under it. -> {show(text, go, later, onGo, onLater), hide()}.
function Client.drawer(playerGui,reduced)
	local api={}
	local gui
	function api.show(text,go,later,onGo,onLater,sub)
		if gui then gui:Destroy()end
		if not playerGui then return end
		local Kit=require(script.Parent.DeckKit)
		gui=Instance.new("ScreenGui");gui.Name="EggDropInviteCard";gui.ResetOnSpawn=false;gui.DisplayOrder=35
		gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
		local camera=workspace.CurrentCamera
		local size=Client.cardSize(camera and camera.ViewportSize.X or 0,camera and camera.ViewportSize.Y or 0)
		local root=Instance.new("Frame");root.Name="Card";root.AnchorPoint=Vector2.new(.5,1)
		local goal=UDim2.new(.5,0,1,-Client.Card.bottom)
		local still=reduced and reduced()==true
		-- slice 10: the egg line adds one small row under the question
		local subH=if type(sub)=="string"and sub~=""then Client.Card.subH else 0
		size={w=size.w,h=size.h+subH,text=size.text,bw=size.bw,bh=size.bh}
		root.Position=if still then goal else goal+UDim2.fromOffset(0,Client.Card.rise);root.Size=UDim2.fromOffset(size.w,size.h)
		local okFill,fill=pcall(Kit.color,"panel")
		root.BackgroundColor3=if okFill and typeof(fill)=="Color3"then fill else Color3.fromHex("#2B2A5E");root.BorderSizePixel=0
		local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,14);corner.Parent=root
		local stroke=Instance.new("UIStroke");stroke.Color=Color3.fromHex("#15143A");stroke.Thickness=2;stroke.Parent=root
		local label=Instance.new("TextLabel");label.Name="Text";label.BackgroundTransparency=1;label.Text=text
		label.TextColor3=Color3.new(1,1,1);label.TextSize=size.text;label.FontFace=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.Bold)
		label.TextTruncate=Enum.TextTruncate.AtEnd;label.Position=UDim2.fromOffset(14,8);label.Size=UDim2.new(1,-28,0,size.h-subH-size.bh-24)
		label.Parent=root
		if subH>0 then
			local line=Instance.new("TextLabel");line.Name="EggLine";line.BackgroundTransparency=1;line.Text=sub
			line.TextColor3=Color3.fromHex("#FFE3D6");line.TextSize=size.text-3;line.TextWrapped=true
			line.FontFace=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.Medium)
			line.TextTruncate=Enum.TextTruncate.AtEnd;line.Position=UDim2.fromOffset(14,8+size.h-subH-size.bh-24)
			line.Size=UDim2.new(1,-28,0,subH);line.Parent=root
		end
		root.Parent=gui
		local gap=12
		local left=(size.w-size.bw*2-gap)/2
		local goButton=Kit.button(root,"Invite",{variant="primary",text=go,size=Vector2.new(size.bw,size.bh),textSize=16,selectable=false})
		goButton.Position=UDim2.fromOffset(left,size.h-size.bh-10)
		local laterButton=Kit.button(root,"NotNow",{text=later,size=Vector2.new(size.bw,size.bh),textSize=16,selectable=false})
		laterButton.Position=UDim2.fromOffset(left+size.bw+gap,size.h-size.bh-10)
		goButton.Activated:Connect(onGo)
		laterButton.Activated:Connect(onLater)
		gui.Parent=playerGui
		if not still then
			root.BackgroundTransparency=1
			game:GetService("TweenService"):Create(root,TweenInfo.new(Client.Card.fadeIn,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
				{Position=goal,BackgroundTransparency=0}):Play()
		end
	end
	function api.hide()
		if not gui then return end
		local old=gui;gui=nil
		task.delay(Client.Card.fadeOut,function()old:Destroy()end)
		local root=old:FindFirstChild("Card")
		if root then
			game:GetService("TweenService"):Create(root,TweenInfo.new(Client.Card.fadeOut,Enum.EasingStyle.Quad,Enum.EasingDirection.In),
				{BackgroundTransparency=1}):Play()
		end
	end
	return api
end
return Client
