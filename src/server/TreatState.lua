-- Treats v1 (retention slice 11 v1; artifacts/handoff-2026-12/PLAN-RETENTION.md row "11 v1 Treats", which wins; Fable's
-- brief FABLE-BRIEFS-RETENTION 8). Pure, no service. The writers: HatchProgress (Hatching.treatSend, treatGet,
-- betaTreats). Switch: Alive `treats` (explicit default off; the beta and Studio on). TreatHost runs the two writes.
-- A player gives a treat to a Roblox friend's pal in this server: two writes, the sender's allowance first, then the
-- receiver's credit. The treat is made on the spot; nothing a player owns or bought moves.
--   Send     3 a game day, 1 per friend a day. The sender's pal gets +1 Bond XP. Never Stars.
--   Receive  +2 Stars and +6 Heart XP (StatCatalog XP.care) on the treated pal, 5 paid a game day; a sixth is received
--            (the thanks still works) and pays nothing. The credit is keyed treat:<sender>:<day>: a retry, or the same
--            sender again today, pays once.
-- Save, one optional top-level field of the hatching save, NEVER part of HatchProgress.valid and never repaired at load:
--   treats = {v = 1, day = "<the game day>", sent = {<friend user ids treated today>}, got = {<sender ids today>},
--             paid = <treats paid today, 0..PaidCap>, full = true (optional: today closed by a repair)}
-- User ids are kept for that day only: a write on a new day replaces both lists (yesterday's ids are dropped).
-- State.read is total and FAILS CLOSED: a field that is not a table, a bad day, bad lists, a bad `paid` or a far-future
-- day reads as "all sent, all paid today"; the next send or credit writes the repaired form {day = today, full = true}
-- (nothing sent, nothing paid), so tomorrow opens again. A day one ahead of this server's (another server across the
-- 05:00 roll) reads closed and is left alone. Unknown keys (a newer build's) are kept on every write.
local State={}
State.Version=1
State.StoredV=255      -- frozen: the most `v` a later build may write
State.SendCap=3        -- treats a sender gives a game day
State.PaidCap=5        -- treats a receiver is paid for a game day
State.Stars=2          -- a paid treat's Stars (flat: never the pass, heat or Supporter)
State.HeartXP=6        -- StatCatalog XP.care, on the treated pal's Heart
State.BondXP=1         -- the sender's pal
State.MaxGot=24        -- distinct senders a receiver keeps for a day (more: refused before the sender spends)
State.MinAccountDays=7 -- the sender's account age
State.Range=40         -- studs between the two pals (v1: the same server)
State.Stickers=table.freeze({"paw","heart","star"})
State.BalanceLimit=1000000000

local function integer(v,low,high)return type(v)=="number"and v==v and v%1==0 and v>=low and v<=high end
local function userId(v)return integer(v,1,9007199254740991)end
function State.dayNumber(day)
	local n=tonumber(day)
	return if n and n==n and n%1==0 and math.abs(n)<1e9 then n else nil
end
function State.sticker(id)
	return type(id)=="string"and table.find(State.Stickers,id)~=nil
end
local function ids(list,cap)
	if list==nil then return {}end
	if type(list)~="table"or #list>cap then return nil end
	local out,seen={},{}
	for k,v in pairs(list)do
		if type(k)~="number"or k<1 or k>#list or k%1~=0 or not userId(v)or seen[v]then return nil end
		seen[v]=true
	end
	for i=1,#list do out[i]=list[i]end
	return out
end

-- Today's view: {sent = {ids}, got = {ids}, paid, full, closed, ahead}. `closed`: malformed (read as all sent and all
-- paid; the next write repairs it). `ahead`: another server is already on tomorrow (closed here, left alone).
function State.read(state,today)
	local raw=type(state)=="table"and state.treats or nil
	local t=State.dayNumber(today)
	local function shut(ahead)return {sent={},got={},paid=State.PaidCap,full=true,closed=not ahead,ahead=ahead==true}end
	if t==nil then return shut(false)end
	if raw==nil then return {sent={},got={},paid=0,full=false,closed=false,ahead=false}end
	if type(raw)~="table"then return shut(false)end
	if raw.day==nil and raw.sent==nil and raw.got==nil and raw.paid==nil and raw.full==nil then
		return {sent={},got={},paid=0,full=false,closed=false,ahead=false} -- never used (or cleared by /treat reset)
	end
	local day=if type(raw.day)=="string"and #raw.day<=16 then State.dayNumber(raw.day)else nil
	local sent,got=ids(raw.sent,State.SendCap),ids(raw.got,State.MaxGot)
	local paid=if raw.paid==nil then 0 else raw.paid
	if day==nil or sent==nil or got==nil or not integer(paid,0,State.PaidCap)or(raw.full~=nil and raw.full~=true)then return shut(false)end
	if day>t+1 then return shut(false)end -- clock damage: closed today, rewritten by the next write
	if day>t then return shut(true)end    -- another server is already on tomorrow: closed here, left alone
	if day<t then return {sent={},got={},paid=0,full=false,closed=false,ahead=false}end -- a new day: the ids are dropped
	return {sent=sent,got=got,paid=paid,full=raw.full==true,closed=false,ahead=false}
end
-- How many the sender may still give today (0 when closed or full).
function State.left(view)
	if view.closed or view.ahead or view.full then return 0 end
	return math.max(0,State.SendCap-#view.sent)
end

-- The field to store (unknown keys kept, known ones replaced; empty lists and a zero `paid` are left out).
local function write(state,day,view)
	local raw=state.treats
	local out={}
	if type(raw)=="table"then for k,v in pairs(raw)do out[k]=v end end
	out.v=if integer(out.v,1,State.StoredV)then out.v else State.Version
	out.day=tostring(day)
	out.sent=if #view.sent>0 then view.sent else nil
	out.got=if #view.got>0 then view.got else nil
	out.paid=if view.paid>0 then view.paid else nil
	out.full=if view.full then true else nil
	state.treats=out
end
local function repaired(t)return {sent={},got={},paid=State.PaidCap,full=true}end

-- The sender's write. c = {day, to = friend user id, pet = the sender's pal (Bond XP) or nil}.
-- -> true, {sent = true, left} | true, {sent = false, reason = "Limit", repaired = true} (a malformed field closed today)
--  | false, "FriendLimit" | "Limit" | "InvalidTreat"
function State.send(state,c)
	if type(state)~="table"or type(c)~="table"or not userId(c.to)then return false,"InvalidTreat"end
	local t=State.dayNumber(c.day)
	if t==nil then return false,"InvalidTreat"end
	local view=State.read(state,t)
	if view.closed then write(state,t,repaired(t));return true,{sent=false,reason="Limit",repaired=true}end
	if table.find(view.sent,c.to)then return false,"FriendLimit"end
	if State.left(view)<=0 then return false,"Limit"end
	table.insert(view.sent,c.to)
	write(state,t,view)
	if type(c.pet)=="string"then pcall(function()require(script.Parent.BondState).add(state,c.pet,State.BondXP)end)end
	return true,{sent=true,left=State.left(view)}
end
-- Has `from`'s treat today already reached this save (the credit's key treat:<from>:<day>)?
function State.has(state,day,from)
	local view=State.read(state,day)
	return table.find(view.got,from)~=nil
end
-- Can this save take one more treat today (before the sender spends)? -> true | false, reason
function State.canTake(state,day,from)
	local view=State.read(state,day)
	if view.ahead then return false,"Unavailable"end
	if table.find(view.got,from)then return true end -- already here: the credit answers AlreadyTreated
	if not view.closed and #view.got>=State.MaxGot then return false,"Full"end
	return true
end
-- The receiver's write. c = {day, from = sender user id, pet = the treated pal, xpDay}.
-- -> true, {paid = bool, stars, xp, repaired} | false, "AlreadyTreated" | "Full" | "Unavailable" | "InvalidTreat"
function State.receive(state,c)
	if type(state)~="table"or type(c)~="table"or not userId(c.from)then return false,"InvalidTreat"end
	local t=State.dayNumber(c.day)
	if t==nil then return false,"InvalidTreat"end
	local view=State.read(state,t)
	if view.ahead then return false,"Unavailable"end
	if table.find(view.got,c.from)then return false,"AlreadyTreated"end
	if view.closed then
		local fixed=repaired(t);fixed.got={c.from}
		write(state,t,fixed)
		return true,{paid=false,stars=0,xp=0,repaired=true}
	end
	if #view.got>=State.MaxGot then return false,"Full"end
	table.insert(view.got,c.from)
	local stars,xp=0,0
	local nectar=type(state.nectar)=="number"and state.nectar or 0
	if view.paid<State.PaidCap and nectar+State.Stars<=State.BalanceLimit then
		state.nectar=nectar+State.Stars
		stars=State.Stars
		view.paid+=1
		if type(c.pet)=="string"then
			local ok,gained=pcall(function()
				return require(script.Parent.StatState).grant(state,c.pet,"heart",State.HeartXP,if State.dayNumber(c.xpDay)then c.xpDay else tostring(t))
			end)
			if ok and type(gained)=="number"then xp=gained end
		end
	end
	write(state,t,view)
	return true,{paid=stars>0,stars=stars,xp=xp,repaired=false}
end

-- Code review (privacy): the friend and sender ids are kept for their own game day only, even when the player stops
-- treating. Run inside the lease renew and the release (HatchProgress maintain; no write of its own). -> true (changed)
--   an earlier day        ids, paid and full dropped (`v` and unknown keys kept; nothing left: the field goes)
--   a bad or far day      rewritten to the closed repair for today ({day = today, full = true}, no ids): still closed today
--   today or one ahead    left alone (a malformed field of today stays closed until the next treat repairs it)
function State.prune(state,today)
	local raw=type(state)=="table"and state.treats or nil
	local t=State.dayNumber(today)
	if type(raw)~="table"or t==nil then return false end
	if raw.day==nil and raw.sent==nil and raw.got==nil and raw.paid==nil and raw.full==nil then return false end
	local day=if type(raw.day)=="string"and #raw.day<=16 then State.dayNumber(raw.day)else nil
	if day~=nil and day>=t and day<=t+1 then return false end
	local out={}
	for k,v in pairs(raw)do out[k]=v end
	out.sent,out.got,out.paid,out.full,out.day=nil,nil,nil,nil,nil
	if day==nil or day>t+1 then out.day,out.full=tostring(t),true end
	state.treats=if next(out)==nil or(next(out)=="v"and next(out,"v")==nil)then nil else out
	return true
end
-- Test command (`/treat reset`, beta place or Studio, owner): today's lists and pay dropped (unknown keys kept).
-- -> true (changed) | false, "NoChange"
function State.betaClear(state)
	if type(state)~="table"or state.treats==nil then return false,"NoChange"end
	if type(state.treats)~="table"then state.treats=nil;return true end
	local out={}
	for k,v in pairs(state.treats)do out[k]=v end
	out.day,out.sent,out.got,out.paid,out.full=nil,nil,nil,nil,nil
	state.treats=if next(out)==nil or(next(out)=="v"and next(out,"v")==nil)then nil else out
	return true
end
-- "/treat" -> "status", "/treat reset" -> "reset" (any case), else nil.
function State.parse(message)
	if type(message)~="string"then return nil end
	local text=string.lower(message)
	if string.match(text,"^%s*/treat%s*$")then return "status"end
	if string.match(text,"^%s*/treat%s+reset%s*$")then return "reset"end
	return nil
end

return State
