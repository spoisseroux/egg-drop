-- The invite host (retention slice 7, artifacts/retention-2026-12-03/SLICE7-PLAN.md 7.3, 7.5, Fable's calls 2 and the
-- architect table 7.1-7.7, which wins). Slice 7 pays nothing: it reads the join, logs it, records the inviter on a new
-- save and tells both players with a toast. No Friend Egg, no Mailbox, no pivot beside the inviter (7.5: gardens are
-- per-player slots; a toast plus a one-time "Find {name}" trail for everyone), no public.invite (7.6: one-shot board
-- attributes instead).
--   Join read   player:GetJoinData() once per board, then again every ReadEvery s (up to ReadTries reads) while there is
--               no referral yet (Roblox may fill it a few seconds late). The inviter is ReferredByPlayerId only
--               (Invite.refOf: a positive id, never the player's own); LaunchData is a whitelisted label (Invite.parseLaunch).
--   `joined`    logged once the save is loaded: field 2 "new" | "returning" | "self", field 3 "here" | "away" (the
--               inviter in this server) with "_<label>" when the join carried our LaunchData.
--   Record      Onboard `invitedby` (default ON, 7.3), a new save (7.4: InviteState.newSave, the reload promotion
--               included), no `invite` stored (re-checked inside the write). One IsFriendsWithAsync answer is frozen as
--               `f` (an error is 0). DaysHost's loop rules: a 3 s quiet window, never busy, pending or mid-round, retried
--               on Busy/Pending/Retrying/RevisionChanged/Unavailable. The reference stays in this host until the write
--               lands; a player who leaves first loses it (Roblox sends the referral with that join only): `joined`
--               without `recorded`. Logs `recorded` (field 2 the label or "none", field 3 "friends" | "notFriends").
--   Landing     Onboard `invite` (default OFF, 7.3) and not a self-invite: the invitee's board gets InviteLanding (JSON
--               {s, n = the inviter's display name, here, id, new}) and, with the inviter in this server, the inviter's
--               board gets InviteJoined (JSON {s, n = the invitee's display name}). One-shot: the client shows each `s`
--               once. Nothing on either is ever a reward.
--   Client      the `invite` action ({stage, where, n}: shown | sent | closed, pal | park | menu): whitelisted
--               (Invite.clientEvent), each stage at most Invite.StageCap times a session, logged; nothing granted or saved.
-- Everything runs on its own protected connection: an error here never reaches a round or a save.
--   Invite  value 1 (the recipients for `sent`); f1 stage, f2/f3 as above.
-- Retention slice 10, the Friend Egg (SLICE7-PLAN 10.2, 10.3; the architect table 10.1-10.7 wins), Onboard
-- `invitereward` (default OFF on live, on in the beta and Studio). On a save that holds its own invite record:
--   Credit      the invitee's own egg once the save has graduated and the pair are friends (at the join, `f`, or now):
--               Hatching.inviteCredit (a full bank of Cap leaves it owed). No account-age gate (plan 10.2).
--   Send        the inviter's egg on a later game day AND 16 h after the record (architect 10.3), the invitee's account
--               7+ days old (younger: owed, checked again every session) and the pair friends now (false or an error:
--               owed, never refused). Architect 10.2: the Mailbox append first (Mailbox:append(by, inv:<me>), dedupes
--               on the op), then one write sets paid.sent (Hatching.inviteSent); a failed append or mark retries later.
--               After the append, the MessagingService nudge (d.nudge, MailHost) tells the inviter's server, if any.
--   Toast       the board attribute FriendEgg (JSON {s, side = "invitee" | "inviter", n = the friend's display name}),
--               one-shot; MailHost uses Host:toast for the inviter's side. handle.inviteFromName carries the latest
--               source's name for the snapshot (`public.invite.from`, the rack tile's line).
--   FriendEgg   value 1; f1 whose egg ("invitee" | "inviter"), f2 credited | sent | young | notFriends | full, f3 for
--               credited "join" | "now" (when the pair were friends), for sent the game days since the record.
-- Studio has no friends graph for test ids: there every friends check answers yes (Host.StudioFriends).
local RunService=game:GetService("RunService")
local Players=game:GetService("Players")
local HttpService=game:GetService("HttpService")
local Shared=game:GetService("ReplicatedStorage").Shared
local Onboard=require(Shared.Onboard)
local Invite=require(Shared.Invite)
local Daily=require(Shared.DailyContracts)
local Teach=require(Shared.TeachMarks)
local InviteState=require(script.Parent.InviteState)
local TestUnlock=require(script.Parent.TestUnlock)

local Host={};Host.__index=Host
Host.CheckEvery=1
Host.QuietSeconds=3
Host.RetrySeconds=2
Host.GiveUpSeconds=60
-- Slice 10
Host.SendRetrySeconds=300   -- a failed append (Full, Broken, the store) tries again after this, this session too
Host.FriendRetrySeconds=600 -- a "not friends" (or failed) answer is asked again after this
Host.StudioFriends=true     -- Studio: every friends check is yes (test ids have no friends graph)
Host.ReadTries=10
Host.ReadEvery=1
Host.Retry=table.freeze({Busy=true,Pending=true,Retrying=true,RevisionChanged=true,Unavailable=true})
Host.MaxErrors=3

-- Pure: the `joined` event's fields. kind "new" | "returning" | "self"; here true/false; label a whitelisted w or nil.
function Host.joinedFields(kind,here,label)
	local where=if here then "here"else "away"
	return {"joined",kind,if label then where.."_"..label else where}
end
-- Pure: the `recorded` event's fields.
function Host.recordedFields(label,f)
	return {"recorded",label or "none",if f==1 then "friends"else "notFriends"}
end
-- Pure: should this board's save record the invite now? info = {on (invitedby), newSave, stored (anything in `invite`),
-- ref (a valid inviter id)}.
function Host.recordDue(info)
	return info.on==true and info.newSave==true and info.stored~=true and Invite.validId(info.ref)
end

-- d: boards, nursery (HatchProgress), canProgress(board), economy (EconomyAnalytics). Specs may replace clock(), now(),
-- heartbeat, spawn, on(feature), joinData(player), friends(player, id) -> bool|nil, name(userId) -> string|nil,
-- inServer(userId) -> Player|nil, boardOf(player).
function Host.mount(d)
	local self=setmetatable({d=d,records={},errors=0,checkAt=-math.huge,seq=0},Host)
	self.clock=d.clock or os.clock
	self.spawn=d.spawn or task.spawn
	local beat;beat=(d.heartbeat or RunService.Heartbeat):Connect(function()
		local ok,problem=pcall(self.step,self)
		if ok then self.errors=0;return end
		self.errors+=1
		warn("[Invite] host: "..tostring(problem))
		if self.errors>=Host.MaxErrors then self.dead=true;beat:Disconnect()end
	end)
	self.beat=beat
	return self
end
function Host:on(feature)
	if self.d.on then return self.d.on(feature)==true end
	return Onboard.on(feature)
end
function Host:joinData(player)
	if self.d.joinData then return self.d.joinData(player)end
	local ok,data=pcall(player.GetJoinData,player)
	return if ok and type(data)=="table"then data else nil
end
function Host:inServer(userId)
	if self.d.inServer then return self.d.inServer(userId)end
	return Players:GetPlayerByUserId(userId)
end
function Host:friends(player,userId)
	if self.d.friends then return self.d.friends(player,userId)end
	if Host.StudioFriends and RunService:IsStudio()then return true end
	local ok,yes=pcall(player.IsFriendsWithAsync,player,userId)
	return if ok then yes==true else nil
end
-- The inviter's display name: in this server, else UserService (pcall'd), else nil (the client says "A friend").
function Host:name(userId)
	if self.d.name then return self.d.name(userId)end
	local here=self:inServer(userId)
	if here then return here.DisplayName end
	local ok,infos=pcall(function()return game:GetService("UserService"):GetUserInfosByUserIdsAsync({userId})end)
	local info=ok and type(infos)=="table"and infos[1]or nil
	return if type(info)=="table"and type(info.DisplayName)=="string"then info.DisplayName else nil
end
local function loaded(board)
	local handle=board.nursery
	return board.profileReady==true and handle~=nil and handle.state~=nil and handle.status=="Ready"
end
function Host:record(board)
	local rec=self.records[board]
	if not rec then
		rec={reads=0,nextRead=-math.huge,after=-math.huge}
		self.records[board]=rec
	end
	return rec
end
function Host:step()
	if self.dead then return end
	local now=self.clock()
	if now-self.checkAt<Host.CheckEvery then return end
	self.checkAt=now
	for board in pairs(self.records)do
		if self.d.boards[board.player]~=board then self.records[board]=nil end
	end
	for _,board in pairs(self.d.boards)do
		if not board.closing then
			self:check(board,now)
			-- slice 10: its own pcall per board (a fault here never stops slice 7's join path)
			local rec=self.records[board]
			if rec and(rec.rewardErrors or 0)<Host.MaxErrors then
				local ok,problem=pcall(self.reward,self,board,now)
				if not ok then rec.rewardErrors=(rec.rewardErrors or 0)+1;warn("[Invite] reward: "..tostring(problem))end
			end
		end
	end
end
function Host:read(board,rec,now)
	if rec.readDone or now<rec.nextRead then return end
	rec.reads+=1
	local data=self:joinData(board.player)
	local ref,why=Invite.refOf(data,board.player.UserId)
	rec.label=rec.label or Invite.parseLaunch(type(data)=="table"and data.LaunchData or nil)
	if ref or why=="self"or why=="bad"or rec.reads>=Host.ReadTries then
		rec.readDone=true
		rec.ref,rec.why=ref,why
	else rec.nextRead=now+Host.ReadEvery end
end
function Host:check(board,now)
	local rec=self:record(board)
	self:read(board,rec,now)
	if not rec.readDone or not loaded(board)then return end
	if rec.ref==nil and rec.why~="self"then return end
	local player=board.player
	if rec.newSave==nil then
		rec.newSave=InviteState.newSave(board.profile)and not rec.returning
		rec.here=rec.ref~=nil and self:inServer(rec.ref)~=nil
	end
	if not rec.logged then
		rec.logged=true
		self:log(player,1,Host.joinedFields(if rec.why=="self"then "self"elseif rec.newSave then "new"else "returning",rec.here,rec.label))
	end
	if rec.ref==nil then return end -- a self-invite: logged, nothing else
	if not rec.landed and self:on("invite")then
		rec.landed=true
		self:land(board,rec)
	end
	if rec.recordDone or rec.running or now<rec.after then return end
	if not Host.recordDue({on=self:on("invitedby"),newSave=rec.newSave,stored=InviteState.recorded(board.nursery.state),ref=rec.ref})then
		if InviteState.recorded(board.nursery.state)or not rec.newSave then rec.recordDone=true end
		return
	end
	if rec.f==nil then
		if rec.asking then return end
		rec.asking=true
		self.spawn(function()
			local yes=self:friends(player,rec.ref)
			rec.f=if yes==true then 1 else 0
			rec.asking=false
		end)
		return
	end
	local d=self.d
	local quiet=now-(board.lastNurseryCommand or-math.huge)>=Host.QuietSeconds
	local settled=board.mode=="Room"or(board.round~=nil and board.round.over==true) -- as DaysHost: never mid-round
	if not quiet or not settled or not d.canProgress(board)or board.nurseryBusy or board.nursery.busy or board.nursery.pending
		or board.payoutPending then return end
	rec.running=true
	board.nurseryBusy=true
	local called,ok,reason=pcall(d.nursery.inviteRecord,board.nursery,rec.ref,rec.f)
	board.nurseryBusy=false
	rec.running=false
	if d.boards[player]~=board then return end
	if not called then
		warn("[Invite] record: "..tostring(ok))
		rec.after=now+Host.GiveUpSeconds
		return
	end
	if ok then
		rec.recordDone=true
		self:log(player,1,Host.recordedFields(rec.label,rec.f))
		return
	end
	if reason=="AlreadyRecorded"or reason=="InvalidInvite"then rec.recordDone=true;return end
	rec.after=now+(if Host.Retry[reason]then Host.RetrySeconds else Host.GiveUpSeconds)
end
-- ── Slice 10: the Friend Egg ───────────────────────────────────────────────────────────────────────────────────────
function Host:now(board)
	if self.d.now then return self.d.now()end
	return board.nursery.adapter.now()
end
function Host:accountAge(player)
	if self.d.accountAge then return self.d.accountAge(player)end
	local age=0
	pcall(function()age=player.AccountAge end)
	return if type(age)=="number"then age else 0
end
function Host:mailbox()
	if self.d.mailbox then return self.d.mailbox end
	return require(script.Parent.Mailbox).shared()
end
-- The same rules as the record's write: a quiet window, never mid-round, never busy or pending.
function Host:writable(board,now)
	local d=self.d
	local quiet=now-(board.lastNurseryCommand or-math.huge)>=Host.QuietSeconds
	local settled=board.mode=="Room"or(board.round~=nil and board.round.over==true)
	return quiet and settled and d.canProgress(board)and not board.nurseryBusy and not board.nursery.busy and not board.nursery.pending
		and not board.payoutPending
end
-- One save write on the board's handle. -> ok, reason (a failure sets rw.after for the retry).
function Host:write(board,rw,now,name)
	rw.running=true
	board.nurseryBusy=true
	local fn=self.d.nursery[name]
	local called,ok,reason=pcall(fn,board.nursery,rw.friends==true)
	board.nurseryBusy=false
	rw.running=false
	if not called then
		warn("[Invite] "..name..": "..tostring(ok))
		rw.after=now+Host.GiveUpSeconds
		return false,"Error"
	end
	if not ok then rw.after=now+(if Host.Retry[reason]then Host.RetrySeconds else Host.GiveUpSeconds)end
	return ok,reason
end
function Host:publish(board)
	if self.d.publishNursery then pcall(self.d.publishNursery,board)end
	if self.d.publishState then pcall(self.d.publishState,board)end
end
-- `FriendEgg` once a session per (side, outcome) for the waits; always for credited / sent.
function Host:logEgg(player,rw,side,outcome,f3,once)
	if once then
		local key=side..":"..outcome
		if rw.logged[key]then return end
		rw.logged[key]=true
	end
	local Economy=self.d.economy
	if not Economy then return end
	local ok,problem=pcall(function()Economy.event(player,"FriendEgg",1,{side,outcome,f3})end)
	if not ok then warn("[Invite] FriendEgg event: "..tostring(problem))end
end
-- Ask IsFriendsWithAsync(by) in its own thread (it yields); rw.friends true | false, asked again after FriendRetrySeconds.
function Host:askFriends(board,rw,by,now)
	if rw.asking or rw.friends==true or(rw.friendsAt and now-rw.friendsAt<Host.FriendRetrySeconds)then return end
	rw.asking=true
	self.spawn(function()
		local yes=self:friends(board.player,by)
		rw.friends=yes==true
		rw.friendsAt=self.clock()
		rw.asking=false
	end)
end
-- The one-shot toast (both sides) and the snapshot's name: FriendEgg {s, side, n}; handle.inviteFromName.
function Host:toast(board,side,userId)
	self.spawn(function()
		local name=self:name(userId)
		if self.d.boards[board.player]~=board or board.closing then return end
		if name then board.nursery.inviteFromName=name end
		self.seq+=1
		pcall(function()
			board.folder:SetAttribute("FriendEgg",HttpService:JSONEncode({s=self.seq,side=side,n=name}))
		end)
		self:publish(board)
	end)
end
-- The snapshot's name for a banked egg's latest source (once per source a session).
function Host:resolveName(board,rw,view)
	if view.eggs<1 then return end
	local source=InviteState.source(view)
	if not source or rw.nameId==source then return end
	rw.nameId=source
	self.spawn(function()
		local name=self:name(source)
		if not name or self.d.boards[board.player]~=board or board.closing then return end
		board.nursery.inviteFromName=name
		self:publish(board)
	end)
end
function Host:reward(board,now)
	-- review 3: Studio on the live place never credits or sends (MailHost.fenced: BetaDefaults turn the switch on there)
	if not self:on("invitereward")or not loaded(board)or require(script.Parent.MailHost).fenced(self.d.env)then return end
	local rec=self:record(board)
	local rw=rec.reward
	if not rw then rw={after=-math.huge,sendAfter=-math.huge,logged={}};rec.reward=rw end
	local state=board.nursery.state
	local view=InviteState.read(state)
	self:resolveName(board,rw,view)
	if rw.running or now<rw.after or not view.by then return end
	local player=board.player
	-- The invitee's own egg (plan 10.2; architect 10.4)
	local due,why=InviteState.creditDue(view,{graduated=Teach.graduated(state.teachMask),friends=rw.friends})
	if why=="friends"then self:askFriends(board,rw,view.by,now)
	elseif why=="full"then self:logEgg(player,rw,"invitee","full","bank",true)end
	if due=="credit"then
		if not self:writable(board,now)then return end
		local ok=self:write(board,rw,now,"inviteCredit")
		if self.d.boards[player]~=board then return end
		if ok then
			self:logEgg(player,rw,"invitee","credited",if view.f==1 then "join"else "now")
			self:toast(board,"invitee",view.by)
			self:publish(board)
		end
		return
	end
	-- The inviter's egg (plan 10.3; architect 10.2, 10.3)
	local at=self:now(board)
	local today=Daily.dayOf(at)
	if not InviteState.sendDue(view,today,at)then return end
	if rw.appended then
		if not self:writable(board,now)then return end
		local ok,reason=self:write(board,rw,now,"inviteSent")
		if self.d.boards[player]~=board then return end
		if ok or reason=="AlreadySent"then
			rw.appended=false
			if ok then
				local days=(InviteState.dayNumber(today)or 0)-(InviteState.dayNumber(view.day)or 0)
				self:logEgg(player,rw,"inviter","sent",tostring(days))
				self:publish(board)
			end
		end
		return
	end
	if rw.appending or now<rw.sendAfter then return end
	if self:accountAge(player)<InviteState.AgeDays then
		self:logEgg(player,rw,"inviter","young","owed",true)
		rw.sendAfter=now+Host.SendRetrySeconds
		return
	end
	if rw.friends~=true then
		if rw.friends==false then self:logEgg(player,rw,"inviter","notFriends","owed",true)end
		self:askFriends(board,rw,view.by,now)
		return
	end
	rw.appending=true
	local by=view.by
	local item=InviteState.item(player.UserId,at)
	self.spawn(function()
		local called,ok,reason=pcall(function()return self:mailbox():append(by,item)end)
		rw.appending=false
		if called and ok then
			rw.appended=true
			if self.d.nudge then pcall(self.d.nudge,by)end
		else
			rw.sendAfter=self.clock()+Host.SendRetrySeconds
			if not called or reason=="Broken"then warn("[Invite] mailbox append: "..tostring(if called then reason else ok))end
		end
	end)
end

-- The one-shot toasts (Fable's calls 2): the invitee's InviteLanding, and the inviter's InviteJoined while in this server.
function Host:land(board,rec)
	self.spawn(function()
		local name=self:name(rec.ref)
		if self.d.boards[board.player]~=board or board.closing then return end
		self.seq+=1
		local inviter=self:inServer(rec.ref)
		local here=inviter~=nil
		pcall(function()
			board.folder:SetAttribute("InviteLanding",HttpService:JSONEncode({s=self.seq,n=name,here=here,id=rec.ref,new=rec.newSave==true}))
		end)
		local other=inviter and self.d.boards[inviter]
		if other and not other.closing and other.folder then
			pcall(function()
				other.folder:SetAttribute("InviteJoined",HttpService:JSONEncode({s=self.seq,n=board.player.DisplayName,id=board.player.UserId}))
			end)
		end
	end)
end
-- The `invite` client action (analytics only; 7.5).
function Host:clientEvent(board,value)
	if type(board)~="table"or not board.player then return false end
	local e=Invite.clientEvent(value)
	if not e then return false end
	board.inviteStages=board.inviteStages or {}
	local count=(board.inviteStages[e.stage]or 0)+1
	if count>Invite.StageCap then return false end
	board.inviteStages[e.stage]=count
	local value1,fields=Invite.clientFields(e)
	self:log(board.player,value1,fields)
	return true
end
function Host:log(player,value,fields)
	local Economy=self.d.economy
	if not Economy then return end
	local ok,problem=pcall(function()Economy.event(player,"Invite",value,fields)end)
	if not ok then warn("[Invite] event: "..tostring(problem))end
end
-- The owner's beta and Studio tests (init's owner chat block; Hatching.betaInviteClear refuses the live place again):
--   "/invite from <userId or player name> [returning]"  this join as if it carried that referral (the read, the log,
--       the landing and, on a new save, the record run again; "returning" treats the save as not new: no record, the
--       Find chip 5 s after the toast). A name finds a player in this server (Studio's test players have ids below 0).
--   "/invite clear"  drop `invite` from this save.
-- Slice N1 (artifacts/qa-2026-12-15-beta89/SLICE-N1-PLAN.md 1): say(text) (optional) gets each warn line too (the owner's
-- test reply in chat).
function Host:command(board,message,say)
	local warn=function(text)
		warn(text)
		if say then pcall(say,text)end
	end
	-- Code review 2: the beta place or Studio, never the live place (not even Studio on it: a live save would record)
	if not TestUnlock.placeAllowed(self.d.env)then return false end
	local command=InviteState.parse(message)
	if not command or type(board)~="table"or board.closing then return false end
	if command.kind=="clear"then
		if not self.d.canProgress(board)or board.nurseryBusy or board.nursery.busy or board.nursery.pending then warn("[Invite] busy, try again");return false end
		board.nurseryBusy=true
		local done,ok,why=pcall(self.d.nursery.betaInviteClear,board.nursery)
		board.nurseryBusy=false
		warn("[Invite] /invite clear: "..(if done and ok then "cleared"else tostring(if done then why else ok)))
		return done and ok==true
	end
	-- slice 10: "/invite age": the record 16 h and a game day older (the inviter's send is due at the next check)
	if command.kind=="age"then
		if not self.d.canProgress(board)or board.nurseryBusy or board.nursery.busy or board.nursery.pending then warn("[Invite] busy, try again");return false end
		board.nurseryBusy=true
		local done,ok,why=pcall(self.d.nursery.betaInviteAge,board.nursery,self.d.env)
		board.nurseryBusy=false
		local rec=self.records[board]
		if rec and rec.reward then rec.reward.after=-math.huge;rec.reward.sendAfter=-math.huge end
		if done and ok then self:publish(board)end
		warn("[Invite] /invite age: "..(if done and ok then "the record is 16 h and a day older; the send is checked now"
			..(if self:on("invitereward")then ""else " (invitereward is off: /onboard invitereward on)")else tostring(if done then why else ok)))
		return done and ok==true
	end
	local id=command.who
	if type(id)=="string"then
		local found=Players:FindFirstChild(id)
		id=if found and found:IsA("Player")then found.UserId else nil
	end
	if type(id)~="number"or id==0 or id%1~=0 then warn("[Invite] /invite from: no such player");return false end
	if id==board.player.UserId then
		self.records[board]={reads=Host.ReadTries,readDone=true,why="self",after=-math.huge}
		warn("[Invite] /invite from: your own id (refused as a self-invite)")
		return true
	end
	-- Studio's test players have negative ids: the toasts and the trail work; the record refuses (not a user id)
	self.records[board]={reads=Host.ReadTries,readDone=true,ref=id,after=-math.huge,returning=command.returning==true,
		label=nil,recordDone=not Invite.validId(id)}
	warn("[Invite] /invite from "..tostring(id)..(if command.returning then " (returning)"else "")..": the join path runs")
	return true
end
-- Code review 3 (architect 7.3: no referral lost to an early quit). closeBoard asks this at once (synchronously, before
-- the board is gone): a referral this host still holds for a new save, with `invitedby` on, is handed over and never
-- written by the loop again. -> {ref, f, label} or nil. `f` is the friends answer if it came (else 0: not asked now).
function Host:leave(board)
	local rec=self.records[board]
	self.records[board]=nil
	if not rec or not rec.readDone or rec.ref==nil or rec.recordDone or rec.running then return nil end
	local handle=board.nursery
	if not(board.profileReady==true and handle and handle.state and(handle.status=="Ready"or handle.status=="Retrying"))then return nil end
	local newSave=if rec.newSave~=nil then rec.newSave else InviteState.newSave(board.profile)and not rec.returning
	if not Host.recordDue({on=self:on("invitedby"),newSave=newSave,stored=InviteState.recorded(handle.state),ref=rec.ref})then return nil end
	rec.recordDone=true
	return {ref=rec.ref,f=if rec.f==1 then 1 else 0,label=rec.label}
end
-- closeBoard's close task, after the other leave flushes and BEFORE CloseProgress.drain, on the same leased handle (one
-- write at a time: it waits up to 3 s for the handle to be free and skips when another write is pending). A write
-- that fails stays pending and CloseProgress.drain retries it before the release. -> ok, reason.
function Host:leaveWrite(board,pending)
	local handle=board.nursery
	if type(pending)~="table"or not handle then return false,"Nothing"end
	local wait=self.d.wait or task.wait
	local waited=0
	while(handle.busy or board.nurseryBusy)and waited<3 do wait(.1);waited+=.1 end
	if handle.busy or board.nurseryBusy or handle.pending then return false,"Busy"end
	local ok,reason=self.d.nursery.inviteRecord(handle,pending.ref,pending.f)
	if ok then self:log(board.player,1,Host.recordedFields(pending.label,pending.f))end
	return ok,reason
end
function Host:destroy()
	self.dead=true
	if self.beat then self.beat:Disconnect()end
end
return Host
