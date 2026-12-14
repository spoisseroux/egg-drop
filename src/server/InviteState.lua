-- The invite record (retention slice 7, artifacts/retention-2026-12-03/SLICE7-PLAN.md 7.3 and the architect table 7.3,
-- 7.4, which wins). Pure, no service: the one writer is HatchProgress (Hatching.inviteRecord, from InviteHost).
-- Save, one optional top-level field of the hatching save, NEVER part of HatchProgress.valid (slice 6's architect rule 1:
-- no validator, no acquire sanitize, no SliceH list edit) and never repaired at load:
--   invite = {v = 1, by = <inviter userId>, at = <unix s>, day = "<game day>", f = <0|1: friends at the join>}
--   (slice 10 adds paid/eggs/got/gotDay; this build keeps them, and every unknown key, untouched)
-- Slice 7 pays nothing: the record is data a later build reads. `by` never changes once written: a record (or anything
-- at all in the field, even a malformed one a newer build may have written) refuses a second record.
-- State.read is total and FAILS CLOSED: a bad `by` or `at` is "no invite" (nothing is ever paid on either side), a bad
-- `f` reads 0 (not friends), a bad `day` reads nil.
local State={}
State.Version=1
State.IdLimit=2^53
State.AtLimit=2^40 -- unix seconds, far past any real clock (frozen)

local function integer(v,low,high)return type(v)=="number"and v==v and v%1==0 and v>=low and v<high end
function State.validId(id)return integer(id,1,State.IdLimit)end
function State.validAt(at)return integer(at,0,State.AtLimit)end
local function validDay(day)return type(day)=="string"and #day>=1 and #day<=16 and tonumber(day)~=nil end

-- The tolerant view: {present (anything is stored), by, at, day, f (0|1), broken (a stored field that is not a record)}.
function State.read(state)
	local raw=type(state)=="table"and state.invite or nil
	if raw==nil then return {present=false,f=0,broken=false}end
	if type(raw)~="table"then return {present=true,f=0,broken=true}end
	local out={present=true,f=0,broken=false}
	if State.validId(raw.by)and State.validAt(raw.at)then out.by,out.at=raw.by,raw.at else out.broken=true end
	if validDay(raw.day)then out.day=raw.day end
	if raw.f==1 then out.f=1 end
	return out
end
-- Pure: was this join a brand-new save (architect review 7.4)? profile.newSave (no record for the key before this join,
-- PlayerProgress.load; promoted on a reload, init.server) and not a failed load.
function State.newSave(profile)
	return type(profile)=="table"and profile.newSave==true and not profile.loadFailed
end
-- The record, inside the write: c = {by, at, day, f}. Refused AlreadyRecorded when the field holds anything (re-checked
-- inside the write: never two, `by` immutable), InvalidInvite for a bad candidate. -> ok, reason.
function State.record(state,c)
	if type(state)~="table"then return false,"InvalidInvite"end
	if state.invite~=nil then return false,"AlreadyRecorded"end
	if type(c)~="table"or not State.validId(c.by)or not State.validAt(c.at)or not validDay(c.day)then return false,"InvalidInvite"end
	state.invite={v=State.Version,by=c.by,at=c.at,day=c.day,f=if c.f==1 then 1 else 0}
	return true
end
-- Beta place or Studio only (Hatching.betaInviteClear): drop the field (a test save can record again).
function State.clear(state)
	if type(state)~="table"or state.invite==nil then return false,"NoInvite"end
	state.invite=nil
	return true
end
-- The owner's beta commands: "/invite from <userId or player name> [returning]" and "/invite clear".
-- -> {kind = "from", who = number|string, returning = bool} | {kind = "clear"} | nil.
function State.parse(message)
	if type(message)~="string"or #message>80 then return nil end
	local text=string.lower(message)
	if string.match(text,"^%s*/invite%s+clear%s*$")then return {kind="clear"}end
	local who,rest=string.match(message,"^%s*/[Ii][Nn][Vv][Ii][Tt][Ee]%s+[Ff][Rr][Oo][Mm]%s+(%S+)%s*(%a*)%s*$")
	if not who then return nil end
	rest=string.lower(rest or "")
	if rest~=""and rest~="returning"then return nil end
	local id=tonumber(who)
	return {kind="from",who=if id and id==id and id%1==0 then id else who,returning=rest=="returning"}
end
return State
