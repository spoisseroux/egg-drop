-- Growing up (slice G2, artifacts/handoff-2026-12/PLAN-G2-M1-R1.md G2 and its architect table; FABLE-BRIEFS 1.1-1.2):
-- each pet's own day on the one Days together clock, and the stage it has already celebrated. Pure, no service: the
-- writers are HatchProgress (the adopt hook inside every write while on, Hatching.growSeen, Hatching.betaGrow).
-- Save, one optional top-level field of the hatching save, NEVER part of HatchProgress.valid (row 9: the `days` pattern):
--   grow = {v = 1, pets = {[petId] = {from = <days.n on the pet's first counted day>, seen = <stage celebrated, 1..5>}}}
-- Pet day = days.n - from + 1, never below 1 (row 2: DaysState can rebuild `n` lower). Shown stage = max(stage of the
-- pet's day, seen) (row 2). Read is total and fails closed, entry by entry: no field reads every pet {from = 1, seen = 1}
-- (row 3: owned before the switch, nobody restarts; one moment straight to its stage); a junk field or a junk entry
-- reads from = 1 / a bad from 1 (older, never younger) and a bad seen as the current stage (no moment, never two); an
-- owned pet with NO entry reads from = 1, seen = 1 (code review 1); only the write that grants a pet while on writes it
-- from = days.n, seen = 1 (a Newborn on its own Day 1; State.adopt's beforeMask).
-- Unknown keys (in the field, in `pets`, in an entry) are a newer build's data and are kept on every write.
-- Row 4: `grow` acts only while Onboard `days` is on (and Alive `grow`): no days record, no stage, no write.
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Eggs=require(ReplicatedStorage.Shared.EggCatalog)
local Pets=require(ReplicatedStorage.Shared.PetCatalog)
local DaysState=require(script.Parent.DaysState)
local State={}
State.Version=1
State.StoredV=255        -- frozen: the most `v` a later build may write
State.FromLimit=1000000  -- frozen: |from| at most this (a /grow test may set from below 1)
-- Brief 1.2's table lives in Shared.GrowStages (the client draws the size from it).
local Stages=require(ReplicatedStorage.Shared.GrowStages)
State.Max=Stages.Max     -- frozen: stages 1..5
State.Stages=Stages.Rows

local function integer(v,low,high)return type(v)=="number"and v==v and v%1==0 and v>=low and v<=high end

-- Row 4 and the switch: Alive `grow` and Onboard `days`, both. Specs set the workspace attribute and inject Onboard.
function State.on()
	local okA,a=pcall(function()return require(ReplicatedStorage.Shared.Alive).on("grow")end)
	if not(okA and a==true)then return false end
	local okD,d=pcall(function()return require(ReplicatedStorage.Shared.Onboard).on("days")end)
	return okD and d==true
end

-- Pure: the stage of a pet day (anything below 1 or junk reads as Day 1), and the first day of the next stage.
State.stageOf=Stages.of
State.nextDay=Stages.nextDay
-- Pure: the pet's day from the save's count and its start (row 2: at least 1).
function State.dayOf(n,from)
	if not integer(n,1,DaysState.NLimit)then return 1 end
	if not integer(from,-State.FromLimit,State.FromLimit)then from=1 end
	return math.max(1,n-from+1)
end

-- The save's days count (nil with no record: grow waits for it).
local function daysN(state)
	local view=DaysState.read(state,nil,type(state)=="table"and state.stamps or 0)
	return if view.present then view.n else nil
end
-- The ids this save owns, in catalogue order.
function State.owned(state)
	local out={}
	local mask=type(state)=="table"and state.inventoryMask or 0
	for _,pet in ipairs(Pets.collection)do if Eggs.isOwned(mask,pet.id)then table.insert(out,pet.id)end end
	return out
end

-- The tolerant view: {present, junk, n, pets = {[id] = {from, seen (nil: reads as current), entry = bool}}}.
-- present: a usable field; junk: a field that is not one (read as absent for the stages, repaired with seen = current).
function State.read(state)
	local raw=type(state)=="table"and state.grow or nil
	local out={present=false,junk=false,n=daysN(state),pets={}}
	if raw==nil then return out end
	if type(raw)~="table"or(raw.pets~=nil and type(raw.pets)~="table")then out.junk=true;return out end
	out.present=true
	for id,e in pairs(raw.pets or {})do
		if type(id)=="string"and Pets.byId[id]then
			if type(e)=="table"then
				out.pets[id]={from=if integer(e.from,-State.FromLimit,State.FromLimit)then e.from else 1,
					seen=if integer(e.seen,1,State.Max)then e.seen else nil,entry=true,bad=not integer(e.from,-State.FromLimit,State.FromLimit)or not integer(e.seen,1,State.Max)}
			else
				out.pets[id]={from=1,seen=nil,entry=true,bad=true}
			end
		end
	end
	return out
end

-- One pet as shown: {day, stage (shown), dayStage, seen, pending}. nil with no days record (row 4) or a pet not owned.
-- No field: from 1, seen 1 (the first write records exactly that). Junk: from 1, seen = current. Present, no entry:
-- from 1, seen 1 (architect row 3: only a pet granted by a write while on is written from = n, by that write's hook).
function State.pet(state,id,view)
	view=view or State.read(state)
	if view.n==nil or type(id)~="string"or not Pets.byId[id]then return nil end
	if not Eggs.isOwned(type(state)=="table"and state.inventoryMask or 0,id)then return nil end
	local from,seen
	local e=view.pets[id]
	if not view.present and not view.junk then from,seen=1,1
	elseif view.junk then from,seen=1,nil
	elseif e then from,seen=e.from,e.seen
	else from,seen=1,1 end
	local day=State.dayOf(view.n,from)
	local dayStage=State.stageOf(day)
	if seen==nil then seen=dayStage end
	local stage=math.max(dayStage,seen)
	return {day=day,stage=stage,dayStage=dayStage,seen=seen,pending=dayStage>seen,from=from}
end

-- Write the field: entries from `rows` ({[id] = {from, seen}}), unknown keys kept. Assigned at the end.
local function write(state,rows)
	local raw=state.grow
	local field={}
	if type(raw)=="table"then for k,v in pairs(raw)do field[k]=v end end
	field.v=if integer(field.v,1,State.StoredV)then field.v else State.Version
	local pets={}
	if type(raw)=="table"and type(raw.pets)=="table"then for k,v in pairs(raw.pets)do pets[k]=v end end
	for id,row in pairs(rows)do
		local entry={}
		if type(pets[id])=="table"then for k,v in pairs(pets[id])do entry[k]=v end end
		entry.from,entry.seen=row.from,row.seen
		pets[id]=entry
	end
	field.pets=pets
	state.grow=field
end

-- The hook (inside every HatchProgress write while State.on(), after the write's own apply; beforeMask = the write's
-- inventoryMask before apply, HatchProgress `before`). No days record: nothing. A pet this write granted (owned now, not
-- in beforeMask) starts on its own Day 1 {from = n, seen = 1}; every other pet with no entry reads and is written
-- {from = 1, seen = 1} (architect row 3; junk: seen = its stage). A bad entry is written repaired. -> changed (bool).
function State.adopt(state,beforeMask)
	if type(state)~="table"then return false end
	local view=State.read(state)
	if view.n==nil then return false end
	local function granted(id)return type(beforeMask)=="number"and not Eggs.isOwned(beforeMask,id)end
	local rows,changed={},false
	if not view.present then
		if view.junk and type(state.grow)~="table"then state.grow=nil end -- a table keeps its other keys (pets rebuilt)
		for _,id in ipairs(State.owned(state))do
			local p=State.pet(state,id,view)
			rows[id]=if granted(id)then {from=view.n,seen=1}else {from=1,seen=if view.junk then p.dayStage else 1}
		end
		write(state,rows)
		return true
	end
	for _,id in ipairs(State.owned(state))do
		local e=view.pets[id]
		if not e then rows[id]={from=if granted(id)then view.n else 1,seen=1};changed=true
		elseif e.bad then
			local p=State.pet(state,id,view)
			rows[id]={from=e.from,seen=p.seen};changed=true
		end
	end
	if changed then write(state,rows)end
	return changed
end

-- The moment was shown (Hatching.growSeen, c = {pet, stage}): seen = min(stage, the pet's shown stage), only upward.
-- -> true | false, reason (NoDays, NotOwned, InvalidStage, AlreadySeen).
function State.see(state,c)
	if type(state)~="table"or type(c)~="table"or not integer(c.stage,2,State.Max)then return false,"InvalidStage"end
	local view=State.read(state)
	if view.n==nil then return false,"NoDays"end
	local p=State.pet(state,c.pet,view)
	if not p then return false,"NotOwned"end
	local stage=math.min(c.stage,p.dayStage)
	if p.seen>=stage then return false,"AlreadySeen"end
	if not view.present then State.adopt(state);view=State.read(state)end
	local e=view.pets[c.pet]
	write(state,{[c.pet]={from=if e then e.from else p.from,seen=stage}})
	return true
end

-- Test command (`/grow <n>`, beta place or Studio, owner): the pet's day set to n (from = days.n - n + 1) and its seen to
-- the stage before n's, so a stage's first day replays its moment. n = 0 drops the whole field (the next write records
-- every owned pet again from the save's Day 1). -> true | false, reason.
function State.betaSet(state,id,n)
	if type(state)~="table"or not integer(n,0,999)then return false,"InvalidGrow"end
	if n==0 then state.grow=nil;return true end
	local view=State.read(state)
	if view.n==nil then return false,"NoDays"end
	if not State.pet(state,id,view)then return false,"NotOwned"end
	if not view.present then State.adopt(state)end
	write(state,{[id]={from=view.n-n+1,seen=math.max(1,State.stageOf(n)-1)}})
	return true
end
-- "/grow <n>" -> n, "/grow clear" -> 0, else nil.
function State.parse(message)
	if type(message)~="string"then return nil end
	local word=string.match(string.lower(message),"^%s*/grow%s+(%S+)%s*$")
	if word=="clear"then return 0 end
	local n=tonumber(word)
	return if n and n>=1 and n%1==0 and n<1000 then n else nil
end

-- The snapshot (`public.grow`, only while State.on(); nil with no days record): {pets = {[id] = {day, stage, seen,
-- next}}} for every owned pet. `next` is the pet day the next stage starts (nil at Old pal). Never a timer.
function State.public(state)
	local view=State.read(state)
	if view.n==nil then return nil end
	local pets={}
	for _,id in ipairs(State.owned(state))do
		local p=State.pet(state,id,view)
		if p then pets[id]={day=p.day,stage=p.stage,seen=p.seen,next=State.nextDay(p.stage)}end
	end
	return {pets=pets}
end
-- The appearance token's stage for one pet (PetAppearance.public, row 8): the shown stage, or nil (no key).
function State.token(state,id)
	local p=State.pet(state,id)
	return p and p.stage or nil
end

return State
