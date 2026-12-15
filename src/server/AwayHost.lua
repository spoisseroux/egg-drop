-- Away finds' host (retention slice 9; artifacts/handoff-2026-12/PLAN-RETENTION.md row 9; Onboard `awayfinds`): the
-- find's pay, one write per board at load, never on the client's tap. DaysHost's loop rules: a 3 s quiet window after the
-- player's own command, never while the save is busy, pending or paying a round, retried every RetrySeconds; once a
-- session (Hatching.awayPay keeps it too). A board whose join cannot pay (no lastAt, under 4 h, paid today, another
-- session) is closed for the session; NotGraduated and Off keep checking (the course can end, the switch can turn on).
-- Success publishes and logs the Stars as an economy source ("TimedReward", "AwayFind"); no new custom event name (the
-- join's Return event says "find" in its field 2: AwayHost.waiting). Everything runs on its own protected connection.
local RunService=game:GetService("RunService")
local Shared=game:GetService("ReplicatedStorage").Shared
local Onboard=require(Shared.Onboard)
local Daily=require(Shared.DailyContracts)
local AwayState=require(script.Parent.AwayState)

local Host={};Host.__index=Host
Host.CheckEvery=1
Host.QuietSeconds=3
Host.RetrySeconds=2
Host.GiveUpSeconds=60
Host.Retry=table.freeze({Busy=true,Pending=true,Retrying=true,RevisionChanged=true,Unavailable=true,DayChanged=true})
-- Answers that can never pay in this session.
Host.Final=table.freeze({NoLastAt=true,Short=true,AlreadyToday=true,AlreadySession=true,InvalidDay=true,InvalidAway=true,
	BalanceLimit=true,SessionLost=true})
Host.MaxErrors=3
Host.Sku="AwayFind"

-- Pure (init's logReturn, the Return event's field 2): is a find waiting for this join? The switch on and either a pay
-- owed (graduated, 4 h or more, not paid today) or a paid find not opened yet.
function Host.waiting(state,lastAt,now,on)
	if on~=true then return false end
	local today=Daily.dayOf(now)
	local ok,stars=pcall(AwayState.owed,state,{today=today,lastAt=lastAt,now=now})
	if ok and type(stars)=="number"and stars>0 then return true end
	local okP,view=pcall(AwayState.public,state,today,0,nil)
	return okP and type(view)=="table"and view.open~=nil
end

-- d: boards, nursery (HatchProgress), canProgress(board), publishNursery(board), publishState(board), economy
-- (EconomyAnalytics). Specs may replace clock(), heartbeat, on().
function Host.mount(d)
	local self=setmetatable({d=d,records={},errors=0,checkAt=-math.huge},Host)
	self.clock=d.clock or os.clock
	local beat;beat=(d.heartbeat or RunService.Heartbeat):Connect(function()
		local ok,problem=pcall(self.step,self)
		if ok then self.errors=0;return end
		self.errors+=1
		warn("[Away] host: "..tostring(problem))
		if self.errors>=Host.MaxErrors then self.dead=true;beat:Disconnect()end
	end)
	self.beat=beat
	return self
end
function Host:on()
	if self.d.on then return self.d.on()==true end
	return Onboard.on("awayfinds")
end
local function loaded(board)
	local handle=board.nursery
	return board.profileReady==true and handle~=nil and handle.state~=nil and handle.status=="Ready"
end
function Host:step()
	if self.dead then return end
	local now=self.clock()
	if now-self.checkAt<Host.CheckEvery then return end
	self.checkAt=now
	for board in pairs(self.records)do
		if self.d.boards[board.player]~=board then self.records[board]=nil end
	end
	if not self:on()then return end
	for _,board in pairs(self.d.boards)do
		if not board.closing and loaded(board)then self:check(board,now)end
	end
end
-- `/away`: this board may pay again (Hatching.betaAway moved the join's lastAt and cleared the day).
function Host:reset(board)self.records[board]=nil end
function Host:check(board,now)
	local rec=self.records[board]
	if not rec then rec={after=-math.huge};self.records[board]=rec end
	if rec.done or rec.running or now<rec.after then return end
	local d=self.d
	local quiet=now-(board.lastNurseryCommand or-math.huge)>=Host.QuietSeconds
	local settled=board.mode=="Room"or(board.round~=nil and board.round.over==true) -- as DaysHost: never mid-round
	if not quiet or not settled or not d.canProgress(board)or board.nurseryBusy or board.nursery.busy or board.nursery.pending
		or board.payoutPending then return end
	rec.running=true
	local okDay,today=pcall(function()return Daily.dayOf(board.nursery.adapter.now())end)
	board.nurseryBusy=true
	local before=type(board.nursery.state.nectar)=="number"and board.nursery.state.nectar or 0
	local called,ok,reason,info=pcall(d.nursery.awayPay,board.nursery)
	board.nurseryBusy=false
	rec.running=false
	if d.boards[board.player]~=board then return end
	if not called then
		warn("[Away] pay: "..tostring(ok))
		rec.after=now+Host.GiveUpSeconds
		return
	end
	if ok then
		rec.done=true
		self:logged(board,info,before)
		pcall(d.publishNursery,board)
		if d.publishState then pcall(d.publishState,board)end
		return
	end
	-- code review 2: an ambiguous pay (the write may have committed) is resumed by Hatching.retry; once it shows as today's
	-- paid find, its Stars are logged here, exactly once
	if reason=="Retrying"and okDay then rec.ambiguous=today end
	if reason=="AlreadyToday"and rec.ambiguous and not rec.logged then
		local away=board.nursery.state.away
		if type(away)=="table"and away.day==rec.ambiguous and type(away.b)=="number"and away.b>0 then
			self:logged(board,{stars=away.b},before-away.b)
		end
		rec.ambiguous=nil
	end
	if Host.Final[reason]then rec.done=true;return end
	if reason=="NotGraduated"or reason=="Off"then rec.after=now+Host.RetrySeconds*5;return end
	rec.after=now+(if Host.Retry[reason]then Host.RetrySeconds else Host.GiveUpSeconds)
end
function Host:logged(board,info,before)
	local Economy=self.d.economy
	if not Economy or type(info)~="table"or(info.stars or 0)<=0 then return end
	local rec=self.records[board]
	if rec then
		if rec.logged then return end -- never twice
		rec.logged=true
	end
	local balance=type(board.nursery.state.nectar)=="number"and board.nursery.state.nectar or before+info.stars
	local ok,problem=pcall(function()Economy.source(board.player,info.stars,balance,"TimedReward",Host.Sku)end)
	if not ok then warn("[Away] source: "..tostring(problem))end
end
function Host:destroy()
	self.dead=true
	if self.beat then self.beat:Disconnect()end
end
return Host
