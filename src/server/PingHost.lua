-- Pings' host (retention slice 8; artifacts/handoff-2026-12/PLAN-RETENTION.md row 8, which wins over Fable's brief
-- FABLE-BRIEFS-RETENTION 3). The game's half of the ping: it never sends anything. The sender is the Worker outside
-- Roblox (workers/pings), the one sender, which reads the queue this host writes.
--   The ask      the client's answers ({k = "yes" | "no" | "zone", off}) through the HatchRequest remote: "yes" / "no"
--                count an ask (Hatching.pingMark; "no" clears a yes). Roblox's opt-in is never recorded (code review 2:
--                OptInPromptClosed cannot tell accept from decline); the sender asks Roblox before each send. "zone"
--                carries the client's UTC offset in minutes (multiples of 15), taken after a yes (this session's or
--                saved) and kept for this session only (board.pingOffset). No offset: no ping. Each kind at most
--                EventCap times a session; one write at a time, retried while busy.
--   Age gate     code review 5: PolicyService:GetPolicyInfoForPlayerAsync once a session while sendable (spawned at join,
--                or at the first answer), through Pings.policyAllows; board.pingPolicy. Anything but a clear allow
--                (an error, not checked yet, a missing key): nothing is queued.
--   The queue    OrderedDataStore Pings.Store (scope Pings.Scope), key u_<userId>, value = due minute * 10 + kind.
--                At leave (init's close task): BEFORE the release, leavePlan works the plan out (PingState.plan: a yes, the age gate,
--                an offset, a nest egg growing, the caps) and counts it in the save (Hatching.pingQueue); AFTER the release
--                (spawned, pcall), leave() writes the entry, only when the release happened, never while the server shuts
--                down, and only with the SetIncrementSortedAsync budget at least Reserve (+1 per release still pending).
--                One plan a session. At join: the entry is deleted (RemoveAsync, spawned) when the save says one may be
--                waiting; an entry still there never went out, so the next queue write hands its caps back.
--   Launch       the join's LaunchData through Pings.parseLaunch (a label, never an identity): board.pingLaunch, the
--                player's PingLaunch attribute (PingClient lights the way to the nest) and the Return event's field 3.
-- Switch: Pings.sendable (Onboard `pings`, off everywhere, AND this place's two strings). Off: nothing is asked, planned or
-- written, and no OrderedDataStore is opened (the join's delete runs only for a save that queued one, which needs it on).
local RunService=game:GetService("RunService")
local Shared=game:GetService("ReplicatedStorage").Shared
local Pings=require(Shared.Pings)
local PingState=require(script.Parent.PingState)

local Host={}
Host.Reserve=10        -- SetIncrementSortedAsync budget kept (the Daily board's OrderedDataStore writes share it)
Host.EventCap=3        -- each client answer kind at most this many times a session
Host.MarkTries=20      -- a busy save: the answer's write is tried again ...
Host.MarkWait=1        -- ... this often (s)
Host.FlushWait=3       -- the leave's queue write waits at most this long for a busy save
Host.Retry=table.freeze({Busy=true,Pending=true,Retrying=true,RevisionChanged=true,Unavailable=true})
Host.Attribute="PingLaunch"
Host.Preview="PingAskPreview"

local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end

-- An in-memory OrderedDataStore stand-in (Studio: never a real store).
function Host.memoryStore()
	local data={}
	return{data=data,
		SetAsync=function(_,key,value)data[key]=value;return value end,
		RemoveAsync=function(_,key)local old=data[key];data[key]=nil;return old end,
		GetAsync=function(_,key)return data[key]end}
end
function Host.realDeps()
	local store=nil
	return{
		sendable=function()return Pings.sendable()end,
		store=function()
			if store==nil then
				store=if RunService:IsStudio()then Host.memoryStore()else game:GetService("DataStoreService"):GetOrderedDataStore(Pings.Store,Pings.Scope)
			end
			return store
		end,
		budget=function()
			if RunService:IsStudio()then return math.huge end
			return game:GetService("DataStoreService"):GetRequestBudgetForRequestType(Enum.DataStoreRequestType.SetIncrementSortedAsync)
		end,
		joinData=function(player)
			local ok,data=pcall(player.GetJoinData,player)
			return if ok and type(data)=="table"then data else nil
		end,
		setAttribute=function(player,name,value)player:SetAttribute(name,value)end,
		nursery=function()return require(script.Parent.HatchProgress)end,
		policy=function(player)return game:GetService("PolicyService"):GetPolicyInfoForPlayerAsync(player)end,
		now=os.time,clock=os.clock,warn=warn,spawn=task.spawn,wait=task.wait,
	}
end

-- The Set budget a queue write must leave: Reserve, plus one for each release still pending on this server.
function Host.reserve(pending)
	return Host.Reserve+(if type(pending)=="number"and pending==pending and pending>0 then math.floor(pending)else 0)
end

-- deps: see realDeps (specs replace any of them). bind() adds init's publish(board) and canProgress(board).
function Host.new(deps)
	local self={d=deps,records=setmetatable({},{__mode="k"}),planned=setmetatable({},{__mode="k"}),shuttingDown=false,writes=0,
		removes=0,opened=0}
	local function say(text)pcall(deps.warn,"[Ping] "..text)end
	local function sendable()local ok,v=pcall(deps.sendable);return ok and v==true end
	local function budget()local ok,left=pcall(deps.budget);return if ok and type(left)=="number"then left else -1 end
	local function store()self.opened+=1;return deps.store()end
	local function nursery()return deps.nursery()end
	self.sendable=sendable

	function self:bind(hooks)self.hooks=hooks or {};return self end
	local function hook(name,...)
		local h=self.hooks and self.hooks[name]
		if h then local ok,v=pcall(h,...);return ok and v end
		return nil
	end
	local function record(board)
		local rec=self.records[board]
		-- rec.yes: nil (no answer this session), true or false
		if not rec then rec={counts={},queue={}};self.records[board]=rec end
		return rec
	end
	local function free(board)
		local handle=board.nursery
		if board.closing or not handle or handle.status~="Ready"or handle.busy or handle.pending or board.nurseryBusy or board.payoutPending then return false end
		local ok=hook("canProgress",board)
		return ok~=false
	end

	-- The age gate, once a session (fail closed: an error is a "no").
	local function checkPolicy(board)
		if board.pingPolicy~=nil or board.pingPolicyAsked then return end
		board.pingPolicyAsked=true
		pcall(deps.spawn,function()
			local ok,info=pcall(deps.policy,board.player)
			board.pingPolicy=ok and Pings.policyAllows(info)
			if not ok then say("policy: "..tostring(info))end
		end)
	end
	self.checkPolicy=checkPolicy

	-- ── The join ─────────────────────────────────────────────────────────────────────────────────────────────────
	-- The launch label (always read: a label only) and the queue's delete (only when this save queued one lately).
	-- -> the label or nil
	function self:join(board)
		local player=board.player
		local okD,data=pcall(deps.joinData,player)
		local label=Pings.parseLaunch(okD and type(data)=="table"and data.LaunchData or nil)
		board.pingLaunch=label
		if label then pcall(deps.setAttribute,player,Host.Attribute,label)end
		if sendable()then checkPolicy(board)end
		local handle=board.nursery
		local okQ,q=pcall(PingState.queuedAt,handle and handle.state,deps.now())
		if not(okQ and q)or self.shuttingDown then return label end
		local key=Pings.key(player.UserId)
		if not key then return label end
		if budget()<Host.Reserve then say("join delete skipped (budget) "..key);return label end
		pcall(deps.spawn,function()
			local ok,old=pcall(function()return store():RemoveAsync(key)end)
			if not ok then say("delete "..key..": "..tostring(old));return end
			self.removes+=1
			-- still there: it never went out, so its caps come back at the next queue write
			if old~=nil and handle then handle.pingRefund=PingState.refundOf(old)end
		end)
		return label
	end

	-- ── The ask's answers ────────────────────────────────────────────────────────────────────────────────────────────
	-- One write at a time per board, in order (a "no" after a "yes" lands last).
	local function drain(board,rec)
		if rec.running then return end
		rec.running=true
		pcall(deps.spawn,function()
			while #rec.queue>0 do
				local what=table.remove(rec.queue,1)
				local tries=0
				while tries<Host.MarkTries do
					tries+=1
					if board.closing or rec.gone then break end
					if free(board)then
						board.nurseryBusy=true
						local called,ok,why=pcall(nursery().pingMark,board.nursery,what,sendable())
						board.nurseryBusy=false
						if called and ok then hook("publish",board);break end
						if not called then say("mark "..what..": "..tostring(ok));break end
						if not Host.Retry[why]then break end
					end
					pcall(deps.wait,Host.MarkWait)
				end
			end
			rec.running=false
		end)
	end
	-- The client's report. -> what was taken ("off", "bad", "capped", "zone", "yes", "no", "refused")
	function self:clientEvent(board,value)
		if type(board)~="table"or board.closing then return "bad"end
		if not sendable()then return "off"end
		if type(value)~="table"or type(value.k)~="string"then return "bad"end
		local k=value.k
		if k~="yes"and k~="no"and k~="zone"then return "bad"end
		local rec=record(board)
		rec.counts[k]=(rec.counts[k]or 0)+1
		if rec.counts[k]>Host.EventCap then return "capped"end
		local off=value.off
		checkPolicy(board)
		if k=="zone"then
			if not Pings.validOffset(off)then return "bad"end
			-- after a yes: this session's (its write may still be on its way) or the saved one
			local view=PingState.read(board.nursery and board.nursery.state)
			if rec.yes==false or not(rec.yes or view.yes)then return "refused"end
			board.pingOffset=off
			return "zone"
		end
		rec.yes=k=="yes"
		table.insert(rec.queue,k)
		drain(board,rec)
		return k
	end

	-- ── The leave ────────────────────────────────────────────────────────────────────────────────────────────────────
	-- init's close task, BEFORE CloseProgress.drain: the plan counted in the save. -> the plan, or false and why.
	function self:leavePlan(board)
		local rec=self.records[board]
		if rec then rec.gone=true end
		if self.shuttingDown then return false,"shutdown"end
		if self.planned[board]then return false,"planned"end
		self.planned[board]=true
		if not sendable()then return false,"off"end
		local handle=board.nursery
		if not handle or not handle.state then return false,"noSave"end
		local refund=handle.pingRefund
		local plan,why=PingState.plan(handle.state,{now=deps.now(),offset=board.pingOffset,sendable=true,policy=board.pingPolicy==true,refund=refund})
		if not plan then return false,why end
		local waited=0
		while(handle.busy or board.nurseryBusy)and waited<Host.FlushWait do pcall(deps.wait,.1);waited+=.1 end
		if handle.status~="Ready"or handle.busy or handle.pending then return false,"busy"end
		local called,ok,reason=pcall(nursery().pingQueue,handle,plan,refund)
		if not called then say("queue: "..tostring(ok));return false,"error"end
		if not ok then return false,reason end
		handle.pingRefund=nil
		return plan
	end
	-- init's close task, AFTER the release (spawned): the entry written. -> "none", "shutdown", "notReleased", "budget",
	-- "written", "failed"
	function self:leave(userId,released,pending,plan)
		if type(plan)~="table"or not plan.value then return "none"end
		if self.shuttingDown then return "shutdown"end
		if released~=true then return "notReleased"end
		local key=Pings.key(userId)
		if not key then return "none"end
		if budget()<Host.reserve(pending)then say("leave write skipped (budget) "..key);return "budget"end
		local ok,problem=pcall(function()store():SetAsync(key,plan.value)end)
		if not ok then say("write "..key..": "..tostring(problem));return "failed"end
		self.writes+=1
		return "written"
	end
	-- BindToClose calls this first: no plan, queue write or delete from then on (the saves have the budget).
	function self:shutdown()self.shuttingDown=true end

	-- ── The owner's lines (beta and Studio) ──────────────────────────────────────────────────────────────────────────
	-- "/ping due": the entry a leave now would write, and what blocks it today.
	function self:due(board)
		local handle=board and board.nursery
		local state=handle and handle.state
		if type(state)~="table"then return "[Ping] no save loaded"end
		local blocked={}
		local okOn,on=pcall(function()return require(Shared.Onboard).on("pings")end)
		if not(okOn and on==true)then table.insert(blocked,"pings off (/onboard pings on)")end
		if not Pings.idsReady()then table.insert(blocked,"no notification strings for this place (Pings.MessageIds)")end
		local view=PingState.read(state)
		if view.closed then table.insert(blocked,"the ping field is malformed (fails closed)")
		elseif not view.yes then table.insert(blocked,"no yes on the card")end
		if board.pingPolicy==false then table.insert(blocked,"PolicyService says no (under 13 or restricted)")
		elseif board.pingPolicy~=true then table.insert(blocked,"PolicyService not checked yet")end
		local offset,assumed=board.pingOffset,false
		if not Pings.validOffset(offset)then offset,assumed=0,true;table.insert(blocked,"no offset reported this session")end
		local trial=copy(state)
		local field=if type(trial.ping)=="table"then trial.ping else {}
		field.yes=true
		trial.ping=field
		local plan,why=PingState.plan(trial,{now=deps.now(),offset=offset,sendable=true,policy=true,refund=handle.pingRefund})
		local tail=if #blocked>0 then "; blocked now: "..table.concat(blocked,", ")else "; nothing blocks it"
		if not plan then return "[Ping] nothing at leave: "..tostring(why)..tail end
		return string.format("[Ping] at leave: %s = %d, due %s UTC (%s local%s), %s ping, launch %s%s",Pings.key(board.player.UserId)or "?",
			plan.value,os.date("!%Y-%m-%d %H:%M",plan.due*60),Pings.localClock(plan.due,offset),if assumed then ", UTC assumed"else string.format(" at UTC%s%d:%02d",if offset<0 then "-"else "+",math.abs(offset)//60,math.abs(offset)%60),
			Pings.KindNames[plan.kind],Pings.launchData(Pings.KindNames[plan.kind])or "-",tail)
	end
	-- "/ping ask": the card shows on this owner's client as a preview (its buttons only close it; nothing is sent).
	function self:preview(board)
		local ok=pcall(deps.setAttribute,board.player,Host.Preview,deps.clock())
		return if ok then "[Ping] /ping ask: the card shows now (a preview: its buttons only close it, nothing is saved or asked of Roblox)"
			else "[Ping] /ping ask: not shown"
	end
	return self
end

-- The server's one host (init's join, client event, leave and owner hooks).
local shared=nil
function Host.shared()
	if shared==nil then shared=Host.new(Host.realDeps())end
	return shared
end
return Host
