-- Pings on the save (retention slice 8; artifacts/handoff-2026-12/PLAN-RETENTION.md row 8, which wins over Fable's
-- brief FABLE-BRIEFS-RETENTION 3). Pure, no service. The writers: HatchProgress (Hatching.pingMark from PingHost's
-- client events, Hatching.pingQueue in the close task before the release). Rules and numbers: Shared.Pings.
-- Save, one optional top-level field of the hatching save, NEVER part of HatchProgress.valid and never repaired at load:
--   ping = {v = 1,
--           asks  = {n = <asks answered, 0..AskMax>, d = "<the game day of the last>"},
--           no    = <"No thanks" taps, 0..NoMax>,
--           yes   = true (the last answer was "Yes, ping me"; a later "No thanks" clears it). Code review 2: the game
--                   never records Roblox's opt-in (OptInPromptClosed says nothing about accept or decline); the sender
--                   checks the opt-in with Roblox before each send, so a "yes" is all the queue needs,
--           week  = {w = <the UTC week of the last queued due>, n = <queued in week w>, d = <its UTC day>,
--                    q = <the last queued due minute>}}
-- State.read is total and FAILS CLOSED to "don't ask" (and "don't queue"): a field that is not a table, or any known key
-- that is malformed, reads closed (no ask, no yes); a malformed `week` blocks the queue (caps unknown). Unknown
-- keys (a newer build's) are kept on every write. An ask counts only on a button ("Yes, ping me" or "No thanks"); the
-- card closing by itself is not an ask.
-- Caps count what was QUEUED at leave (fail closed: a ping that never went out still counts) except one that the next
-- join found still waiting in the queue (PingHost: it never went out): that one is handed back at the next queue write.
local Pings=require(game:GetService("ReplicatedStorage").Shared.Pings)
local State={}
State.Version=1
State.Stored=255 -- frozen: the most a later build may record in a count

local integer=Pings.integer
local function dayNumber(day)
	local n=tonumber(day)
	return if n and n==n and n%1==0 and math.abs(n)<1e9 then n else nil
end
State.dayNumber=dayNumber

-- The tolerant view: {present, closed, asks = {n, d}, no, yes, week = {w, n, d, q}, weekBad}
function State.read(state)
	local raw=type(state)=="table"and state.ping or nil
	local view={present=raw~=nil,closed=false,asks={n=0},no=0,yes=false,week={n=0},weekBad=false}
	if raw==nil then return view end
	if type(raw)~="table"then view.closed=true;view.weekBad=true;return view end
	local asks=raw.asks
	if asks~=nil then
		if type(asks)=="table"and integer(asks.n,0,State.Stored)and(asks.d==nil or(type(asks.d)=="string"and #asks.d<=16 and dayNumber(asks.d)~=nil))then
			view.asks={n=asks.n,d=asks.d}
		else view.closed=true end
	end
	if raw.no~=nil then
		if integer(raw.no,0,State.Stored)then view.no=raw.no else view.closed=true end
	end
	if raw.yes~=nil then
		if type(raw.yes)=="boolean"then view.yes=raw.yes else view.closed=true end
	end
	if view.closed then view.yes=false end
	local week=raw.week
	if week~=nil then
		if type(week)=="table"and integer(week.n,0,State.Stored)and(week.w==nil or integer(week.w,0,2^31))
			and(week.d==nil or integer(week.d,0,2^31))and(week.q==nil or integer(week.q,1,2^40))then
			view.week={w=week.w,n=week.n,d=week.d,q=week.q}
		else view.weekBad=true end
	end
	return view
end

-- May this save be asked on `today` (a game day)? -> true | false, reason
function State.askAllowed(view,today)
	local t=dayNumber(today)
	if not t then return false,"InvalidDay"end
	if view.closed then return false,"Closed"end
	if view.asks.n>=Pings.AskMax then return false,"Asked"end
	if view.no>=Pings.NoMax then return false,"No"end
	local last=view.asks.d and dayNumber(view.asks.d)
	if last and t-last<Pings.AskGapDays then return false,"TooSoon"end
	return true
end

-- The snapshot (`public.ping`, only while Pings.sendable): {ask = may be asked today, on = said yes (the client
-- reports its offset each session while on)}. The card itself also needs Roblox's CanPromptOptInAsync on the client.
function State.public(state,today)
	local view=State.read(state)
	return{ask=State.askAllowed(view,today)==true,on=view.yes==true}
end

-- Write the view's known keys back (unknown keys kept).
local function write(state,view)
	local raw=state.ping
	local field={}
	if type(raw)=="table"then for k,v in pairs(raw)do field[k]=v end end
	field.v=if integer(field.v,1,State.Stored)then field.v else State.Version
	field.asks={n=view.asks.n,d=view.asks.d}
	field.no=view.no
	field.yes=if view.yes then true else nil
	if not view.weekBad then field.week={w=view.week.w,n=view.week.n,d=view.week.d,q=view.week.q}end
	state.ping=field
end

-- The client's answer, inside its write (Hatching.pingMark). what: "yes" | "no" (an ask, on `day`; "no" clears an
-- earlier yes). -> true | false, reason
function State.mark(state,what,day)
	if type(state)~="table"then return false,"InvalidPing"end
	local view=State.read(state)
	if what=="yes"or what=="no"then
		local ok,why=State.askAllowed(view,day)
		if not ok then return false,why end
		view.asks={n=view.asks.n+1,d=tostring(dayNumber(day))}
		if what=="no"then view.no+=1 end
		view.yes=what=="yes"
		write(state,view)
		return true
	end
	return false,"InvalidPing"
end

-- A refund (an entry the join found still queued, so it never went out): {day, week} of its due, or nil.
function State.refundOf(value)
	local due=Pings.decode(value)
	if not due then return nil end
	local day=Pings.dayOfMinute(due)
	return{day=day,week=Pings.weekOfDay(day),due=due}
end
-- The caps after a refund (a copy; the view is untouched).
local function refunded(week,refund)
	local w={w=week.w,n=week.n,d=week.d,q=week.q}
	if type(refund)=="table"then
		if w.d~=nil and w.d==refund.day then w.d=nil end
		if w.w~=nil and w.w==refund.week and w.n>0 then w.n-=1 end
	end
	return w
end

-- Would a leave now queue a ping? c = {now (s), offset (minutes, the client's this session), sendable (the switch and
-- the strings), policy (PingHost's PolicyService gate: true only when it said this account may get one), refund
-- (State.refundOf, optional), nest (the NestState.public view at now; nil: read it here)}.
-- -> plan {due, kind, value, day, week} | nil, reason
--   Off  Policy  NotOptedIn (no yes)  Closed  NoOffset  NoEgg  Paused  Today (the daily cap)  Week (the weekly cap)  Invalid
function State.plan(state,c)
	if type(state)~="table"or type(c)~="table"or type(c.now)~="number"then return nil,"Invalid"end
	if c.sendable~=true then return nil,"Off"end
	local view=State.read(state)
	if view.closed or view.weekBad then return nil,"Closed"end
	if not view.yes then return nil,"NotOptedIn"end
	if c.policy~=true then return nil,"Policy"end
	if not Pings.validOffset(c.offset)then return nil,"NoOffset"end
	local nest=c.nest
	if nest==nil then
		local ok,value=pcall(function()return require(script.Parent.NestState).public(state,c.now)end)
		nest=if ok then value else nil
	end
	if type(nest)~="table"or type(nest.readyAt)~="number"then return nil,"NoEgg"end
	if nest.paused==true then return nil,"Paused"end
	local kind=if type(nest.gift)=="table"and nest.gift.kind=="pet"then Pings.Kinds.pal else Pings.Kinds.egg
	local due=Pings.due(nest.readyAt,c.now,c.offset)
	if not due then return nil,"Invalid"end
	local day=Pings.dayOfMinute(due)
	local week=Pings.weekOfDay(day)
	local w=refunded(view.week,c.refund)
	if w.d==day then return nil,"Today"end
	if w.w==week and w.n>=Pings.WeeklyCap then return nil,"Week"end
	return{due=due,kind=kind,value=Pings.encode(due,kind),day=day,week=week}
end

-- The queue write (Hatching.pingQueue, before the release): the refund handed back, then this plan counted.
-- -> true | false, reason
function State.queue(state,plan,refund)
	if type(state)~="table"or type(plan)~="table"or not integer(plan.due,1,2^40)then return false,"InvalidPing"end
	local view=State.read(state)
	if view.closed or view.weekBad then return false,"Closed"end
	if not view.yes then return false,"NotOptedIn"end
	local w=refunded(view.week,refund)
	local day,week=Pings.dayOfMinute(plan.due),Pings.weekOfDay(Pings.dayOfMinute(plan.due))
	if w.d==day then return false,"Today"end
	if w.w==week and w.n>=Pings.WeeklyCap then return false,"Week"end
	if w.w==week then w.n+=1 else w.w,w.n=week,1 end
	w.d,w.q=day,plan.due
	view.week=w
	write(state,view)
	return true
end

-- The join's delete: is an entry maybe still waiting in the queue (a queued due not yet past the sender's window)?
function State.queuedAt(state,now)
	local view=State.read(state)
	local q=view.week.q
	if not q or type(now)~="number"then return nil end
	if now/60>q+Pings.LateMinutes+60 then return nil end -- long gone: sent or deleted by the sender
	return q
end

-- "/ping due" (beta and Studio, owner) and "/ping ask" -> "due" | "ask" | nil.
function State.parse(message)
	if type(message)~="string"then return nil end
	local word=string.match(string.lower(message),"^%s*/ping%s+(%a+)%s*$")
	return if word=="due"or word=="ask"then word else nil
end
return State
