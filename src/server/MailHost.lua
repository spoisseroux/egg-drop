-- The Mailbox's claim and nudge (retention slice 10, artifacts/retention-2026-12-03/SLICE7-PLAN.md 10.5; the architect
-- table 10.1-10.7 wins), Onboard `invitereward` (default OFF on live; on in the beta and Studio). Off: nothing is read,
-- subscribed or written (architect 10.6: the Mailbox is read per join only while the switch is on).
--   When     once a session, JoinDelay s after the save is Ready and quiet; on a nudge for a player in this server
--            (NudgeDelay s later: several fold into one); never more than once every MinGap s. A read refused by the
--            GetAsync reserve waits BudgetRetry s.
--   Claim    Mailbox:get, then for each `inv:` item one IsFriendsWithAsync(from) (pcall'd, cached per pair for the
--            session; an error is "not friends": the op waits, never refused before InviteState.FriendWait), then ONE
--            save write (Hatching.mailClaim; InviteState.claim decides each op: claimed / dup / capped / waitDaily /
--            wait / notFriends / full). No write when nothing changes. After it, Mailbox:remove of every op the
--            decision removes (claimed, dup, capped, notFriends); a failed removal is decided `dup` by the next claim
--            (the inviter's `got` is the receipt, architect 10.1). Items of another kind stay in the box (Mailbox.lua is
--            kind-agnostic: slice 11 v2 adds its own handler here, in Host.Kinds).
--   Nudge    MessagingService topic `mb`, the payload the inviter's user id as a string: published by the invitee's
--            server after a successful append (InviteHost's d.nudge), pcall'd, best effort; every server subscribes once
--            (lazily, the first time the switch is on). The join claim is the guarantee. Limits (the engine docs as last
--            read; the page did not render at build, re-check): messages 1 kB; sends about 600 + 240 x players a minute
--            a server; subscriptions about 20 + 8 x players a server; receives about 40 + 80 x players a minute. We
--            send at most one per invite and hold one subscription.
--   Toast    the inviter's FriendEgg one-shot through d.toast (InviteHost:toast), once per claimed op.
--   FriendEgg value 1; f1 "inviter"; f2 claimed | waitDaily | capped | notFriends | full (the waits once a session);
--            f3 for claimed "same" | "other" (is the friend in this server).
-- Everything runs on its own protected connection: an error here never reaches a round or a save.
local RunService=game:GetService("RunService")
local Players=game:GetService("Players")
local Shared=game:GetService("ReplicatedStorage").Shared
local Onboard=require(Shared.Onboard)
local InviteState=require(script.Parent.InviteState)
local TestUnlock=require(script.Parent.TestUnlock)

local Host={};Host.__index=Host
Host.Topic="mb"
Host.CheckEvery=1
Host.QuietSeconds=3
Host.JoinDelay=10
Host.NudgeDelay=5
Host.MinGap=60
Host.BudgetRetry=30
Host.RetrySeconds=2
Host.GiveUpSeconds=60
Host.Retry=table.freeze({Busy=true,Pending=true,Retrying=true,RevisionChanged=true,Unavailable=true})
Host.MaxErrors=3
-- The kinds this build claims (an item of any other kind stays in the box for a later build).
Host.Kinds=table.freeze({[InviteState.Kind]=true})
-- The outcomes logged (once a session each, except claimed).
Host.Logged=table.freeze({claimed=true,waitDaily=true,capped=true,notFriends=true,full=true})

-- d: boards, nursery (HatchProgress), canProgress(board), publishNursery(board), publishState(board), economy,
-- toast(board, side, userId) (InviteHost:toast). Specs may replace mailbox, messaging (MessagingService), on(), clock(),
-- spawn, heartbeat, friends(player, userId) -> bool|nil, inServer(userId) -> Player|nil, player(userId), env.
function Host.mount(d)
	local self=setmetatable({d=d,records={},errors=0,checkAt=-math.huge},Host)
	self.clock=d.clock or os.clock
	self.spawn=d.spawn or task.spawn
	local beat;beat=(d.heartbeat or RunService.Heartbeat):Connect(function()
		local ok,problem=pcall(self.step,self)
		if ok then self.errors=0;return end
		self.errors+=1
		warn("[Mail] host: "..tostring(problem))
		if self.errors>=Host.MaxErrors then self.dead=true;beat:Disconnect()end
	end)
	self.beat=beat
	return self
end
function Host:on()
	if self.d.on then return self.d.on()==true end
	return Onboard.on("invitereward")
end
-- Review 3: Studio opened on the live place never claims (Onboard's BetaDefaults turn `invitereward` on in any Studio).
function Host.fenced(env)
	local studio=if type(env)=="table"and env.studio~=nil then env.studio==true else RunService:IsStudio()
	return studio and not TestUnlock.placeAllowed(env)
end
function Host:mailbox()
	if self.d.mailbox then return self.d.mailbox end
	return require(script.Parent.Mailbox).shared()
end
function Host:messaging()
	if self.d.messaging then return self.d.messaging end
	return game:GetService("MessagingService")
end
function Host:inServer(userId)
	if self.d.inServer then return self.d.inServer(userId)end
	return Players:GetPlayerByUserId(userId)
end
function Host:friends(player,userId)
	if self.d.friends then return self.d.friends(player,userId)end
	if RunService:IsStudio()then return true end -- InviteHost.StudioFriends: test ids have no friends graph
	local ok,yes=pcall(player.IsFriendsWithAsync,player,userId)
	return if ok then yes==true else nil
end
local function loaded(board)
	local handle=board.nursery
	return board.profileReady==true and handle~=nil and handle.state~=nil and handle.status=="Ready"
end
function Host:record(board,now)
	local rec=self.records[board]
	if not rec then
		rec={joinAt=now,lastAt=-math.huge,after=-math.huge,deferUntil=-math.huge,friends={},logged={}}
		self.records[board]=rec
	end
	return rec
end

-- ── The nudge ───────────────────────────────────────────────────────────────────────────────────────────────────────
-- Subscribe once (lazily, while on). Its own thread: SubscribeAsync yields.
function Host:subscribe()
	if self.subscribed then return end
	self.subscribed=true
	self.spawn(function()
		local ok,problem=pcall(function()
			self.link=self:messaging():SubscribeAsync(Host.Topic,function(message)
				pcall(self.heard,self,type(message)=="table"and message.Data or message)
			end)
		end)
		if not ok then warn("[Mail] subscribe: "..tostring(problem))end
	end)
end
-- A nudge for `data` (the inviter's user id as a string): a claim NudgeDelay s from now, if they are in this server.
function Host:heard(data)
	local id=tonumber(data)
	if not InviteState.validId(id)then return false end
	local player=self:inServer(id)
	local board=player and self.d.boards[player]
	if not board or board.closing then return false end
	local now=self.clock()
	local rec=self:record(board,now)
	local at=now+Host.NudgeDelay
	if rec.nudgeAt==nil or rec.nudgeAt>at then rec.nudgeAt=at end
	return true
end
-- Tell the inviter's server (best effort; the join claim is the guarantee). Its own thread: PublishAsync yields.
function Host:nudge(userId)
	if not InviteState.validId(userId)then return end
	-- the inviter in this server: no message needed
	local here=self:inServer(userId)
	if here and self.d.boards[here]then self:heard(tostring(userId));return end
	self.spawn(function()
		local ok,problem=pcall(function()self:messaging():PublishAsync(Host.Topic,string.format("%d",userId))end)
		if not ok then warn("[Mail] nudge: "..tostring(problem))end
	end)
end

-- ── The claim ───────────────────────────────────────────────────────────────────────────────────────────────────────
function Host:step()
	if self.dead then return end
	local now=self.clock()
	if now-self.checkAt<Host.CheckEvery then return end
	self.checkAt=now
	for board in pairs(self.records)do
		if self.d.boards[board.player]~=board then self.records[board]=nil end
	end
	if not self:on()or Host.fenced(self.d.env)then return end
	self:subscribe()
	for _,board in pairs(self.d.boards)do
		if not board.closing and loaded(board)then self:check(board,now)end
	end
end
-- Pure (spec): is a claim due? rec as Host:record; now the clock.
function Host.due(rec,now)
	if rec.fetching or rec.items or rec.running or now<rec.deferUntil or now<rec.after then return false end
	local joinDue=not rec.joinDone and now-rec.joinAt>=Host.JoinDelay
	local nudgeDue=rec.nudgeAt~=nil and now>=rec.nudgeAt
	if not(joinDue or nudgeDue or rec.force)then return false end
	return rec.force==true or now-rec.lastAt>=Host.MinGap
end
function Host:check(board,now)
	local rec=self:record(board,now)
	if rec.items then return self:write(board,rec,now)end
	if not Host.due(rec,now)then return end
	rec.fetching=true
	rec.force=nil
	local player=board.player
	self.spawn(function()
		local ok,problem=pcall(self.fetch,self,board,rec,player)
		rec.fetching=false
		if not ok then
			warn("[Mail] fetch: "..tostring(problem))
			rec.lastAt=self.clock();rec.joinDone=true;rec.nudgeAt=nil
		end
	end)
end
-- Read the box and ask the friends (both yield); the write runs on the step (the save's quiet rules).
function Host:fetch(board,rec,player)
	local items,why=self:mailbox():get(player.UserId)
	local now=self.clock()
	if items==nil then
		if why=="Budget"then rec.deferUntil=now+Host.BudgetRetry;Host.report(rec,"the read waits ("..tostring(why)..")");return end
		rec.lastAt=now;rec.joinDone=true;rec.nudgeAt=nil
		Host.report(rec,"not read ("..tostring(why)..")")
		return
	end
	local mine={}
	for _,item in ipairs(items)do
		if Host.Kinds[item.k]and item.k==InviteState.Kind then table.insert(mine,item)end
	end
	if #mine==0 then rec.lastAt=now;rec.joinDone=true;rec.nudgeAt=nil;Host.report(rec,"nothing to claim");return end
	local friends={}
	for _,item in ipairs(mine)do
		local key=string.format("%d",item.from)
		if rec.friends[key]==nil then
			local yes=self:friends(player,item.from)
			-- an answer is kept for the session; an error (nil) is asked again at the next claim
			if yes~=nil then rec.friends[key]=yes==true end
		end
		-- review 1: tri-state. true, false (an explicit no), or missing (unknown: decided `wait`, never notFriends)
		friends[key]=rec.friends[key]
	end
	if self.d.boards[player]~=board or board.closing then return end
	rec.items,rec.friendsMap=mine,friends
end
function Host:writable(board,now)
	local d=self.d
	local quiet=now-(board.lastNurseryCommand or-math.huge)>=Host.QuietSeconds
	local settled=board.mode=="Room"or(board.round~=nil and board.round.over==true)
	return quiet and settled and d.canProgress(board)and not board.nurseryBusy and not board.nursery.busy and not board.nursery.pending
		and not board.payoutPending
end
function Host:write(board,rec,now)
	if rec.running or now<rec.after or not self:writable(board,now)then return end
	local d=self.d
	rec.running=true
	board.nurseryBusy=true
	local called,ok,reason,decisions=pcall(d.nursery.mailClaim,board.nursery,rec.items,rec.friendsMap)
	board.nurseryBusy=false
	rec.running=false
	if d.boards[board.player]~=board then return end
	if not called then
		warn("[Mail] claim: "..tostring(ok))
		rec.items=nil;rec.after=now+Host.GiveUpSeconds;rec.lastAt=now;rec.joinDone=true
		return
	end
	if not ok then
		if Host.Retry[reason]then rec.after=now+Host.RetrySeconds;return end
		rec.items=nil;rec.after=now+Host.GiveUpSeconds;rec.lastAt=now;rec.joinDone=true
		Host.report(rec,"refused ("..tostring(reason)..")")
		return
	end
	rec.items,rec.friendsMap=nil,nil
	rec.lastAt=now;rec.joinDone=true;rec.nudgeAt=nil
	rec.last=decisions
	self:settle(board,rec,decisions or {},reason=="Saved")
end
-- After the write: log, toast, publish, and remove the ops the decision removed (its own thread).
function Host:settle(board,rec,decisions,saved)
	local player=board.player
	local remove={}
	local said={}
	for _,decision in ipairs(decisions)do table.insert(said,decision.op.." "..decision.outcome)end
	Host.report(rec,(if saved then "saved: "else "no write: ")..(if #said>0 then table.concat(said,", ")else "nothing"))
	for _,decision in ipairs(decisions)do
		local outcome=decision.outcome
		if InviteState.Removes[outcome]then table.insert(remove,decision.op)end
		if outcome=="claimed"then
			self:log(player,rec,outcome,if self:inServer(decision.from)then "same"else "other",false)
			if self.d.toast then pcall(self.d.toast,board,"inviter",decision.from)end
		elseif Host.Logged[outcome]then
			self:log(player,rec,outcome,"owed",true)
		end
	end
	if saved then
		if self.d.publishNursery then pcall(self.d.publishNursery,board)end
		if self.d.publishState then pcall(self.d.publishState,board)end
	end
	if #remove>0 then
		self.spawn(function()
			local ok,why=pcall(function()return self:mailbox():remove(player.UserId,remove)end)
			if not ok then warn("[Mail] remove: "..tostring(why))end
		end)
	end
end
-- The owner's /mail claim answer (once, then forgotten).
function Host.report(rec,text)
	local say=rec.say
	if not say then return end
	rec.say=nil
	pcall(say,"[Mail] /mail claim: "..text)
end
function Host:log(player,rec,outcome,f3,once)
	if once then
		if rec.logged[outcome]then return end
		rec.logged[outcome]=true
	end
	local Economy=self.d.economy
	if not Economy then return end
	local ok,problem=pcall(function()Economy.event(player,"FriendEgg",1,{"inviter",outcome,f3})end)
	if not ok then warn("[Mail] FriendEgg event: "..tostring(problem))end
end

-- ── The owner's beta and Studio tests (init's owner chat block; never the live place) ──────────────────────────────
--   "/mail"              print this player's Mailbox items
--   "/mail claim"        run a claim now (past MinGap and the join delay; the switch must be on)
--   "/mail add <userId>" put a test `inv:` item from <userId> into this player's own Mailbox (Studio's way to try a
--                        claim without a second account: the send goes to the inviter's box, not your own)
-- -> {kind = "show" | "claim" | "add", from?} or nil.
function Host.parse(message)
	if type(message)~="string"or #message>60 then return nil end
	local text=string.lower(message)
	if string.match(text,"^%s*/mail%s*$")then return {kind="show"}end
	if string.match(text,"^%s*/mail%s+claim%s*$")then return {kind="claim"}end
	local id=string.match(text,"^%s*/mail%s+add%s+(%d+)%s*$")
	if id and InviteState.validId(tonumber(id))then return {kind="add",from=tonumber(id)}end
	return nil
end
-- say(text) answers in the owner's chat (once); later(text) (optional) sends the claim's result when it lands. -> ok.
function Host:command(board,message,say,later)
	local function tell(text)warn(text);if say then pcall(say,text)end end
	if not TestUnlock.placeAllowed(self.d.env)then return false end
	local command=Host.parse(message)
	if not command or type(board)~="table"or board.closing then return false end
	local userId=board.player.UserId
	if command.kind=="show"then
		local items,why=self:mailbox():get(userId)
		if items==nil then tell("[Mail] /mail: not read ("..tostring(why)..")");return false end
		if #items==0 then tell("[Mail] /mail: empty");return true end
		local parts={}
		for _,item in ipairs(items)do table.insert(parts,item.op.." from "..string.format("%d",item.from))end
		tell("[Mail] /mail: "..#items.." item(s): "..table.concat(parts,", "))
		return true
	end
	if command.kind=="add"then
		if command.from==userId then tell("[Mail] /mail add: not your own id");return false end
		local now=if self.d.now then self.d.now()else os.time()
		local ok,why=self:mailbox():append(userId,InviteState.item(command.from,now))
		tell("[Mail] /mail add "..string.format("%d",command.from)..": "..tostring(why))
		return ok==true
	end
	if not self:on()or Host.fenced(self.d.env)then tell("[Mail] /mail claim: invitereward is off (/onboard invitereward on)");return false end
	local rec=self:record(board,self.clock())
	rec.force=true;rec.deferUntil=-math.huge;rec.after=-math.huge
	rec.say=function(text)warn(text);if later then pcall(later,text)end end
	tell("[Mail] /mail claim: claiming now")
	return true
end
function Host:destroy()
	self.dead=true
	if self.beat then self.beat:Disconnect()end
	if self.link then pcall(function()self.link:Disconnect()end)end
end
return Host
