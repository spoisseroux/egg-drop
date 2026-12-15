-- Days together's host (retention slice 6, SLICE6-PLAN 3; Onboard `days`): the day's tick write, once per board per game
-- day, while the save is loaded and the switch is on. Its loop follows init's grantEarned: a 3 s quiet window after the
-- player's own command, never while the save is busy, pending or paying a round, retried every RetrySeconds. The day is
-- read again every check, so a session that crosses the game day (05:00 UTC) ticks once more. Success logs `DayCount`
-- and publishes. Everything runs on its own protected connection: an error here never reaches a round or a save.
-- Counting at join (in acquire) was rejected: slice H hardened that path, the config may not have loaded by then, and a
-- session across the day boundary would never count.
--   DayCount  value n; field 1 "first" (a brand-new save's first record), "veteran" (an existing save's first record,
--             backfilled from its stamps, passed milestones closed unpaid) or "day" (a day ticked on); field 2 the
--             milestone egg credited ("toy", "paint") or "none"; field 3 the gap since the last counted day ("1d",
--             "2d", "3-6d", "7d+", or "none" on a first record).
local RunService=game:GetService("RunService")
local Shared=game:GetService("ReplicatedStorage").Shared
local Onboard=require(Shared.Onboard)
local Daily=require(Shared.DailyContracts)
local DaysState=require(script.Parent.DaysState)

local Host={};Host.__index=Host
Host.CheckEvery=1
Host.QuietSeconds=3
Host.RetrySeconds=2
Host.GiveUpSeconds=60 -- an unexpected refusal waits this long before the next try
Host.Retry=table.freeze({Busy=true,Pending=true,Retrying=true,RevisionChanged=true,Unavailable=true})
Host.MaxErrors=3

-- Pure: the gap bucket (game days) for DayCount's field 3.
function Host.gapBucket(gap)
	if type(gap)~="number"then return "none"end
	if gap<=1 then return "1d"end
	if gap==2 then return "2d"end
	if gap<7 then return "3-6d"end
	return "7d+"
end
-- Pure: the DayCount event's value and fields from a tick's info.
function Host.event(info)
	local kind=if info.created then(if info.veteran then "veteran"else "first")else "day"
	return info.n,{kind,info.credited and info.credited[1]or "none",Host.gapBucket(info.gap)}
end

-- d: boards, nursery (HatchProgress), canProgress(board), publishNursery(board), publishState(board), economy
-- (EconomyAnalytics), publishAppearance(board) (optional, slice G2: the pet appearance token, only while GrowState.on(); specs may set growOn()). Specs may replace clock(), now(), heartbeat, spawn, on().
function Host.mount(d)
	local self=setmetatable({d=d,records={},errors=0,checkAt=-math.huge},Host)
	self.clock=d.clock or os.clock
	self.spawn=d.spawn or task.spawn
	local beat;beat=(d.heartbeat or RunService.Heartbeat):Connect(function()
		local ok,problem=pcall(self.step,self)
		if ok then self.errors=0;return end
		self.errors+=1
		warn("[Days] host: "..tostring(problem))
		if self.errors>=Host.MaxErrors then self.dead=true;beat:Disconnect()end
	end)
	self.beat=beat
	return self
end
function Host:on()
	if self.d.on then return self.d.on()==true end
	return Onboard.on("days")
end
function Host:today(board)
	local now=if self.d.now then self.d.now()else board.nursery.adapter.now()
	return Daily.dayOf(now)
end
local function loaded(board)
	local handle=board.nursery
	return board.profileReady==true and handle~=nil and handle.state~=nil and handle.status=="Ready"
end
-- Pure (spec): is a tick owed for this state on `today`? No record yet, or a stored day before today.
function Host.owed(state,today)
	local view=DaysState.read(state,today,type(state)=="table"and state.stamps or 0)
	local t=DaysState.dayNumber(today)
	return t~=nil and(not view.present or view.day==nil or view.day<t)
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
function Host:check(board,now)
	local rec=self.records[board]
	if not rec then rec={after=-math.huge};self.records[board]=rec end
	if rec.running or now<rec.after then return end
	local today=self:today(board)
	if not Host.owed(board.nursery.state,today)then return end
	local quiet=now-(board.lastNurseryCommand or-math.huge)>=Host.QuietSeconds
	local d=self.d
	local settled=board.mode=="Room"or(board.round~=nil and board.round.over==true) -- as NestHost: never mid-round
	if not quiet or not settled or not d.canProgress(board)or board.nurseryBusy or board.nursery.busy or board.nursery.pending
		or board.payoutPending then return end
	rec.running=true
	board.nurseryBusy=true
	local called,ok,reason,info=pcall(d.nursery.daysTick,board.nursery)
	board.nurseryBusy=false
	rec.running=false
	if d.boards[board.player]~=board then return end
	if not called then
		warn("[Days] tick: "..tostring(ok))
		rec.after=now+Host.GiveUpSeconds
		return
	end
	if ok then
		self:logged(board,info)
		pcall(d.publishNursery,board)
		if d.publishState then pcall(d.publishState,board)end
		-- Slice G2 (G2 row 8): the day moved every pet's day; the stage on the appearance token is recomputed (off: the
		-- token is as before, a republish changes nothing visible)
		-- slice G2 code review 4: only while `grow` is on (the token carries a stage), so live's tick is byte-identical
		if d.publishAppearance and(d.growOn or function()return require(script.Parent.GrowState).on()end)()then pcall(d.publishAppearance,board)end
		return
	end
	if reason=="AlreadyToday"or reason=="Off"then return end
	rec.after=now+(if Host.Retry[reason]then Host.RetrySeconds else Host.GiveUpSeconds)
end
function Host:logged(board,info)
	local Economy=self.d.economy
	if not Economy or type(info)~="table"then return end
	local player=board.player
	local value,fields=Host.event(info)
	local ok,problem=pcall(function()Economy.event(player,"DayCount",value,fields)end)
	if not ok then warn("[Days] DayCount: "..tostring(problem))end
end
function Host:destroy()
	self.dead=true
	if self.beat then self.beat:Disconnect()end
end
return Host
