-- Together (retention slice 14; artifacts/handoff-2026-12/PLAN-RETENTION.md row 14, which wins; Fable's brief
-- FABLE-BRIEFS-RETENTION 7). Pure, no service. The writer: HatchProgress (Hatching.award, inside the round's own payout
-- write; /together reset). Switch: Alive `together` (explicit default off; the beta and Studio on). TogetherHost holds the
-- friend cache and builds the frozen candidate.
-- A finished deck round pays +1 Star (flat: never the 2x pass, heat or Supporter) when a Roblox friend was in the server
-- as it ended, it ran 30 s or more (the server's own clock, first drop to settle) and it scored above 0. At most 5 a game
-- day. One friend is enough; more adds nothing.
-- Save, one optional top-level field of the hatching save, NEVER part of HatchProgress.valid and never repaired at load:
--   together = {v = 1, day = "<the game day counted>", n = <Together Stars paid that day, 0..Cap>}
-- State.read is total and FAILS CLOSED to "capped today": a field that is not a table, a bad day, a bad `n` or a
-- far-future day reads as all 5 paid; the next eligible round writes the repaired form {day = today, n = 5} (no Star), so
-- tomorrow opens again. A day one ahead of this server's (another server's clock across the 05:00 roll) reads capped and
-- is left alone. Unknown keys (a newer build's) are kept on every write. Days are compared as numbers.
local State={}
State.Version=1
State.StoredV=255   -- frozen: the most `v` a later build may write
State.Cap=5         -- Together Stars a game day
State.Stars=1       -- a round's Together Star
State.MinSeconds=30 -- the server-measured round length that counts

local function integer(v,low,high)return type(v)=="number"and v==v and v%1==0 and v>=low and v<=high end
function State.dayNumber(day)
	local n=tonumber(day)
	return if n and n==n and n%1==0 and math.abs(n)<1e9 then n else nil
end

-- The award's frozen copy of boost.together ({friend = true, seconds}); nil for anything else (nothing read or written).
function State.freeze(t)
	if type(t)~="table"or t.friend~=true or type(t.seconds)~="number"or t.seconds~=t.seconds then return nil end
	return table.freeze({friend=true,seconds=math.clamp(math.floor(t.seconds),0,86400)})
end
-- Does this round earn the Star (before the day's count)? c = the frozen candidate, run = the round's summary.
function State.eligible(c,run)
	return type(c)=="table"and c.friend==true and type(c.seconds)=="number"and c.seconds==c.seconds and c.seconds>=State.MinSeconds
		and type(run)=="table"and type(run.score)=="number"and run.score==run.score and run.score>0
end

-- Today's count from the save: n (0..Cap), closed (malformed: read as capped, the next write repairs it).
function State.read(state,today)
	local raw=type(state)=="table"and state.together or nil
	local t=State.dayNumber(today)
	if t==nil then return State.Cap,true end
	if raw==nil then return 0,false end
	if type(raw)~="table"then return State.Cap,true end
	if raw.day==nil and raw.n==nil then return 0,false end -- never counted (or cleared by /together reset)
	local day=if type(raw.day)=="string"and #raw.day<=16 then State.dayNumber(raw.day)else nil
	if day==nil or not integer(raw.n,0,State.Cap)then return State.Cap,true end
	if day>t+1 then return State.Cap,true end -- clock damage: capped today, rewritten by the next eligible round
	if day>t then return State.Cap,false end   -- another server is already on tomorrow: capped here, left alone
	if day<t then return 0,false end           -- a new game day
	return raw.n,false
end

-- The field to store (unknown keys kept, known ones replaced).
local function field(state,day,n)
	local raw=state.together
	local out={}
	if type(raw)=="table"then for k,v in pairs(raw)do out[k]=v end end
	out.v=if integer(out.v,1,State.StoredV)then out.v else State.Version
	out.day=tostring(day)
	out.n=n
	return out
end

-- Inside the award's write. -> stars (0 | 1), the new `together` field (nil: write nothing), today's count after, done
-- (this round used the day's last one). Never touches `state`; the caller assigns the field after its balance check.
function State.decide(state,day,c,run)
	if not State.eligible(c,run)then return 0,nil,nil,false end
	local t=State.dayNumber(day)
	if t==nil then return 0,nil,nil,false end
	local n,closed=State.read(state,t)
	if closed then return 0,field(state,t,State.Cap),State.Cap,false end
	if n>=State.Cap then return 0,nil,n,false end
	return State.Stars,field(state,t,n+1),n+1,n+1>=State.Cap
end

-- Test command (`/together reset`, beta place or Studio, owner): today's count is dropped (unknown keys kept).
-- -> true (changed) | false, "NoChange"
function State.betaClear(state)
	if type(state)~="table"or state.together==nil then return false,"NoChange"end
	if type(state.together)~="table"then state.together=nil;return true end
	local out={}
	for k,v in pairs(state.together)do out[k]=v end
	out.day,out.n=nil,nil
	state.together=if next(out)==nil or(next(out)=="v"and next(out,"v")==nil)then nil else out
	return true
end
-- "/together" -> "status", "/together reset" -> "reset" (any case), else nil.
function State.parse(message)
	if type(message)~="string"then return nil end
	local text=string.lower(message)
	if string.match(text,"^%s*/together%s*$")then return "status"end
	if string.match(text,"^%s*/together%s+reset%s*$")then return "reset"end
	return nil
end

return State
