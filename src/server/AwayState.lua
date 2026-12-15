-- Away finds (retention slice 9; artifacts/handoff-2026-12/PLAN-RETENTION.md row 9, which wins; Fable's brief
-- FABLE-BRIEFS-RETENTION 2). Pure, no service. The writers: HatchProgress (Hatching.awayPay from AwayHost at load, the
-- lease renew's `seen` merge, /away). Switch: Onboard `awayfinds` (explicit default off; the beta and Studio on).
-- A return 4 hours or more after the save was last in play pays Stars once a game day, graduated saves only:
--   4 h to 8 h  2 Stars     8 h to 24 h  3 Stars     24 h or more  5 Stars (never more: a week pays as a day)
-- plus the find's Smarts XP (StatCatalog.XP.find) to the pet out. The hours come from `handle.joinLastAt`: the save's
-- `lastAt` as the acquire read it, before the first lease renew stamps a new one (so a rejoin after a renew is ~0 h).
-- Save, one optional top-level field of the hatching save, NEVER part of HatchProgress.valid and never repaired at load:
--   away = {v = 1, day = "<the game day paid>", b = <Stars paid that day, 0..StoredB>, seen = <the bundle opened>}
-- State.read is total and FAILS CLOSED to "paid today": a field that is not a table or a bad/far-future day reads as paid
-- today with nothing to open (the next pay attempt writes that repaired form, paying nothing, so tomorrow opens again); a
-- bad `b` reads 0 (nothing to open); a `seen` that is not a boolean reads as seen. Unknown keys (a newer build's) are kept
-- on every write. Days are compared as numbers.
-- The Stars are paid in the server write that sets `day` (at load); the bundle's tap only marks `seen` (in memory, then the
-- lease renew's merge), so a find not opened is shown again next join and never lost. The thing inside is flavour only (a
-- hash of the day and the user id), never an item, no odds.
local State={}
State.Version=1
State.StoredV=255      -- frozen: the most `v` a later build may write
State.StoredB=255      -- frozen: the most Stars a later build may record
State.MinHours=4
-- Longest first: the first tier the absence reaches pays.
State.Tiers=table.freeze({
	table.freeze({hours=24,stars=5,bucket="24h+"}),
	table.freeze({hours=8,stars=3,bucket="8-24h"}),
	table.freeze({hours=4,stars=2,bucket="4-8h"}),
})
State.FutureSlack=300  -- a lastAt this far ahead of now is still sane (ReturnVisit's rule)
State.BalanceLimit=1000000000
State.Things=table.freeze({"pebble","acorn","feather","shell","leaf"})

local function integer(v,low,high)return type(v)=="number"and v==v and v%1==0 and v>=low and v<=high end
function State.dayNumber(day)
	local n=tonumber(day)
	return if n and n==n and n%1==0 and math.abs(n)<1e9 then n else nil
end
local function xpFind()
	local ok,xp=pcall(function()return require(game:GetService("ReplicatedStorage").Shared.StatCatalog).XP.find end)
	return if ok and type(xp)=="number"then xp else 8
end

-- Pure: the tier for an absence of `seconds` ({hours, stars, bucket}) or nil under MinHours.
function State.tier(seconds)
	if type(seconds)~="number"or seconds~=seconds then return nil end
	for _,t in ipairs(State.Tiers)do if seconds>=t.hours*3600 then return t end end
	return nil
end
function State.stars(seconds)local t=State.tier(seconds);return if t then t.stars else 0 end
-- A sane join `lastAt` (ReturnVisit.lastAt's rule) or nil.
function State.lastAt(t,now)
	if type(t)~="number"or t~=t or t<=0 or t==math.huge or type(now)~="number"or t>now+State.FutureSlack then return nil end
	return t
end
-- Graduated ("Tutorial complete"): TeachMarks `done`. An unreadable mask is not graduated.
function State.graduated(state)
	local ok,done=pcall(function()
		local Teach=require(game:GetService("ReplicatedStorage").Shared.TeachMarks)
		return Teach.graduated(type(state)=="table"and state.teachMask or 0)
	end)
	return ok and done==true
end

-- The tolerant view as of `today`: {present, day (number or nil), b, seen, repaired, closed (malformed: read as paid
-- today with nothing to open)}.
function State.read(state,today)
	local raw=type(state)=="table"and state.away or nil
	local t=State.dayNumber(today)
	if raw==nil then return {present=false,b=0,seen=true,repaired=false}end
	local closed={present=true,day=t,b=0,seen=true,repaired=true,closed=true}
	if type(raw)~="table"then return closed end
	if raw.day==nil then return {present=true,b=0,seen=true,repaired=false}end -- never paid (or cleared by /away)
	local day=if type(raw.day)=="string"and #raw.day<=16 then State.dayNumber(raw.day)else nil
	if day==nil then return closed end
	if t and day>t+1 then return closed end -- a far-future day (clock damage): paid today, rewritten at the next pay
	local out={present=true,day=day,b=0,seen=true,repaired=false}
	if integer(raw.b,0,State.StoredB)then out.b=raw.b elseif raw.b~=nil then out.repaired=true end
	if type(raw.seen)=="boolean"then out.seen=raw.seen elseif raw.seen~=nil then out.repaired=true end
	return out
end
-- Paid on `today` (or later): the view's day reaches it.
function State.paidOn(view,today)
	local t=State.dayNumber(today)
	return view.present and view.day~=nil and t~=nil and view.day>=t
end

-- Write the view back (unknown keys kept, known ones replaced).
local function write(state,view)
	local raw=state.away
	local field={}
	if type(raw)=="table"then for k,v in pairs(raw)do field[k]=v end end
	field.v=if integer(field.v,1,State.StoredV)then field.v else State.Version
	field.day=if view.day then tostring(view.day)else nil
	field.b=view.b
	field.seen=view.seen==true
	state.away=field
end

-- Is a find owed? c = {today, lastAt (the join's), now}. -> stars (0 = a repair write only), nil | nil, reason
--   NoLastAt      no sane join lastAt (a new save, an old save, a bad clock)
--   Short         away under MinHours (a rejoin after a renew or release is ~0)
--   NotGraduated  the course is not over
--   AlreadyToday  paid today (or the field reads closed and is already in its repaired form)
-- A malformed field (read closed) with an otherwise owed find answers 0: the write stores the repaired form, no Stars.
function State.owed(state,c)
	if type(state)~="table"or type(c)~="table"or State.dayNumber(c.today)==nil then return nil,"InvalidDay"end
	local t=State.lastAt(c.lastAt,c.now)
	if not t then return nil,"NoLastAt"end
	local tier=State.tier(math.max(0,c.now-t))
	if not tier then return nil,"Short"end
	if not State.graduated(state)then return nil,"NotGraduated"end
	local view=State.read(state,c.today)
	if view.closed then return 0,tier end
	if State.paidOn(view,c.today)then return nil,"AlreadyToday"end
	return tier.stars,tier
end

-- The pay, inside the one write (Hatching.awayPay). c = {day, stars (0..5, frozen), pet (optional), xpDay (the candidate's
-- day)}. Everything is checked again here against the write's snapshot. -> true, info | false, reason
-- info = {stars, xp, repaired}
function State.pay(state,c)
	if type(state)~="table"or type(c)~="table"then return false,"InvalidAway"end
	local t=State.dayNumber(c.day)
	if not t or not integer(c.stars,0,State.StoredB)then return false,"InvalidAway"end
	if not State.graduated(state)then return false,"NotGraduated"end
	local view=State.read(state,t)
	if view.closed then
		-- fail closed: today is paid with nothing to open; the field is now well formed, so tomorrow opens again
		write(state,{day=t,b=0,seen=true})
		return true,{stars=0,xp=0,repaired=true}
	end
	if State.paidOn(view,t)then return false,"AlreadyToday"end
	if c.stars<=0 then return false,"Short"end
	local nectar=type(state.nectar)=="number"and state.nectar or 0
	if nectar+c.stars>State.BalanceLimit then return false,"BalanceLimit"end
	state.nectar=nectar+c.stars
	local xp=0
	if type(c.pet)=="string"then
		local ok,gained=pcall(function()
			return require(script.Parent.StatState).grant(state,c.pet,"smarts",xpFind(),if State.dayNumber(c.xpDay)then c.xpDay else tostring(t))
		end)
		if ok and type(gained)=="number"then xp=gained end
	end
	write(state,{day=t,b=c.stars,seen=false})
	return true,{stars=c.stars,xp=xp,repaired=false}
end

-- The tap, merged by the lease renew (and release): the find paid on `day` opened. -> true when it changed the field.
function State.markSeen(state,day)
	if type(state)~="table"or type(state.away)~="table"then return false end
	local view=State.read(state)
	local d=State.dayNumber(day)
	if view.repaired or d==nil or view.day~=d or view.b<=0 or view.seen then return false end
	view.seen=true
	write(state,view)
	return true
end

-- The flavour thing for a find: one of five by a hash of the day and the user id (never an item, no odds).
function State.thing(day,userId)
	local d=State.dayNumber(day)or 0
	local u=tonumber(userId)or 0
	local h=(d*2654435761+math.floor(u%2147483647)*40503)%2147483647
	return State.Things[(h%#State.Things)+1]
end

-- The snapshot (`public.away`, only while Onboard `awayfinds` is on; nil until the save has graduated, so the promise is
-- only made to a save that will really be paid). seenDay: a tap held in memory this session (hidden at once).
-- {today, paid (today's find is paid), open = {day, stars, thing} | nil (a paid find not opened: any day, never lost)}
function State.public(state,today,userId,seenDay)
	if not State.graduated(state)then return nil end
	local t=State.dayNumber(today)
	local view=State.read(state,t)
	local out={today=today,paid=State.paidOn(view,t)}
	local tapped=seenDay~=nil and State.dayNumber(seenDay)==view.day
	if view.present and not view.repaired and view.day and view.b>0 and not view.seen and not tapped then
		out.open={day=tostring(view.day),stars=view.b,thing=State.thing(view.day,userId)}
	end
	return out
end

-- Test command (`/away <hours>`, beta place or Studio, owner): the stored find day is cleared (unknown keys kept) so the
-- next pay counts; the caller moves the join's lastAt back. -> true (changed) | false, "NoChange"
function State.betaClear(state)
	if type(state)~="table"or state.away==nil then return false,"NoChange"end
	if type(state.away)~="table"then state.away=nil;return true end
	local field={}
	for k,v in pairs(state.away)do field[k]=v end
	field.day,field.b,field.seen=nil,nil,nil
	state.away=if next(field)==nil or(next(field)=="v"and next(field,"v")==nil)then nil else field
	return true
end
-- "/away <hours>" -> hours (0..2160, whole or decimal), else nil.
function State.parse(message)
	if type(message)~="string"then return nil end
	local word=string.match(message,"^/away%s+(%S+)%s*$")
	local n=tonumber(word)
	return if n and n==n and n>=0 and n<=2160 then n else nil
end

return State
