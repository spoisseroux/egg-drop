-- Days together (retention slice 6, SLICE6-PLAN section 3 and its architect review 1-3, 7): one count that goes up once a
-- game day the player visits and never breaks. Pure, no service: the writers are HatchProgress (Hatching.daysTick from
-- DaysHost, and the stamp's `daily` action) and the rack's free pull (RackState.apply, bank "days").
-- Save, one optional top-level field of the hatching save, NEVER part of HatchProgress.valid (architect review 1: like
-- deckDailyEggs, rack and nest) and never repaired at load:
--   days = {v = 1, n = <days visited, 1..>, day = "<game day, DailyContracts.dayOf>", paid = <bitmask>,
--           eggs = {toy = 0..Cap, paint = 0..Cap}}
--   paid bits: toy3 = 1, paint7 = 2, outfit14 = 4 (day 30 is a charm RULE: no bit). Day 2 is the pal: a label, no grant.
-- State.read is total and FAILS CLOSED, field by field: a bad `n` is rebuilt from the stamps, a bad `paid` closes every
-- milestone (never pays twice), a bad egg count reads 0, a bad day reads as none, a day more than one ahead reads as
-- today. The next write saves the repaired form. Unknown keys (inside the field and inside `eggs`) are a newer build's
-- data and are kept on every write.
-- Architect review 7: this build credits days 3 (Toy Egg) and 7 (Paint Egg) only; day 14's Outfit Egg and day 30's
-- charm are cut. Their bits stay clear (owed to a later build); the first tick of an existing save still closes every
-- milestone at or below its count, so a veteran is never owed a passed one.
-- Days are compared as numbers (architect review 3): "20435" < "20436", never as strings.
-- The retention Comeback slice (artifacts/handoff-2026-12/PLAN-RETENTION.md Comeback row): day 14's Outfit Egg is banked
-- (`eggs.outfit`, spent by a "days" free pull of the Outfit Egg) but GATED: tick and public credit and promise it only
-- while the caller passes `outfit = true` (HatchProgress: Onboard `comeback` and DailyRack `rack`, frozen in the tick's
-- candidate). Off, the bit stays clear (owed), so a save past day 14 gets one egg at the first tick with it on (by
-- design). `eggs.outfit` is written only once it is non-zero or already stored, so a save written with the gate off is
-- byte-for-byte today's. Day 30's charm is still cut.
local State={}
State.Version=1
State.StoredV=255      -- frozen: the most `v` a later build may write
State.NLimit=1000000   -- frozen
State.PaidLimit=2^31-1 -- frozen
State.Cap=9            -- a bank holds at most this many of one egg (a full bank leaves the milestone owed)
State.StoredCap=255    -- frozen: the most a later build may bank
State.Bits=table.freeze({toy3=1,paint7=2,outfit14=4})
State.AllBits=7
-- Every milestone (`banked`: this build credits it; the others stay owed).
State.Milestones=table.freeze({
	table.freeze({day=3,kind="toy",bit=1,banked=true}),
	table.freeze({day=7,kind="paint",bit=2,banked=true}),
	table.freeze({day=14,kind="outfit",bit=4,banked=true,gate="outfit"}), -- Comeback: only while opts.outfit
})
-- The rack eggs a "days" free pull may spend (architect review 7: toy and paint; the Comeback slice adds outfit).
State.Banks=table.freeze({toy=true,paint=true,outfit=true})
-- Banks written only once non-zero or already stored (the Comeback slice: a gate-off save stays today's exactly).
State.Optional=table.freeze({outfit=true})
-- Pure: does this build credit (and promise) milestone `m` under `opts` ({outfit = bool})?
function State.credits(m,opts)
	if not m.banked then return false end
	return m.gate==nil or(type(opts)=="table"and opts[m.gate]==true)
end
-- Stamp seven pays the same Paint Egg as day 7: one bit, whichever comes first.
State.StampEgg=7

local function integer(v,low,high)return type(v)=="number"and v==v and v%1==0 and v>=low and v<=high end
function State.dayNumber(day)
	local n=tonumber(day)
	return if n and n==n and n%1==0 and math.abs(n)<1e9 then n else nil
end
local function closedUpTo(n)
	local bits=0
	for _,m in ipairs(State.Milestones)do if n>=m.day then bits=bit32.bor(bits,m.bit)end end
	return bits
end
local function stampsOf(stamps)return if integer(stamps,0,State.NLimit)then stamps else 0 end

-- The tolerant view: {present, n, day (number or nil), paid, eggs = {toy, paint, ...known kinds}, repaired}.
-- `today` (a day string or number, optional) pulls a far-future day back; `stamps` rebuilds a bad count.
function State.read(state,today,stamps)
	local raw=type(state)=="table"and state.days or nil
	if raw==nil then return {present=false,n=0,paid=0,eggs={toy=0,paint=0},repaired=false}end
	local t=State.dayNumber(today)
	local out={present=true,repaired=false,eggs={toy=0,paint=0}}
	if type(raw)~="table"then
		out.repaired=true
		out.n=math.max(1,stampsOf(stamps))
		out.paid=State.AllBits
		return out
	end
	if integer(raw.n,1,State.NLimit)then out.n=raw.n else out.n=math.max(1,stampsOf(stamps));out.repaired=true end
	if integer(raw.paid,0,State.PaidLimit)then out.paid=raw.paid else out.paid=State.AllBits;out.repaired=true end
	local day=if type(raw.day)=="string"and #raw.day<=16 then State.dayNumber(raw.day)else nil
	if raw.day~=nil and day==nil then out.repaired=true end
	if day and t and day>t+1 then day=t;out.repaired=true end
	out.day=day
	local eggs=raw.eggs
	if eggs~=nil and type(eggs)~="table"then out.repaired=true;eggs=nil end
	for kind in pairs(State.Banks)do
		local v=eggs and eggs[kind]
		if v==nil then out.eggs[kind]=0
		elseif integer(v,0,State.StoredCap)then out.eggs[kind]=v
		else out.eggs[kind]=0;out.repaired=true end
	end
	return out
end

-- Write the view back (unknown keys kept, known ones replaced).
local function write(state,view)
	local raw=state.days
	local field={}
	if type(raw)=="table"then for k,v in pairs(raw)do field[k]=v end end
	field.v=if integer(field.v,1,State.StoredV)then field.v else State.Version
	field.n=view.n
	field.day=if view.day then tostring(view.day)else nil
	field.paid=view.paid
	local eggs={}
	if type(raw)=="table"and type(raw.eggs)=="table"then for k,v in pairs(raw.eggs)do eggs[k]=v end end
	for kind in pairs(State.Banks)do
		local n=view.eggs[kind]or 0
		if not State.Optional[kind]or n~=0 or eggs[kind]~=nil then eggs[kind]=n end
	end
	field.eggs=eggs
	state.days=field
end

-- Credit every banked milestone at or below `n` whose bit is clear (a full bank leaves it owed). -> list of kinds.
local function credit(view,opts)
	local paid={}
	for _,m in ipairs(State.Milestones)do
		if State.credits(m,opts)and view.n>=m.day and bit32.band(view.paid,m.bit)==0 and(view.eggs[m.kind]or 0)<State.Cap then
			view.paid=bit32.bor(view.paid,m.bit)
			view.eggs[m.kind]=(view.eggs[m.kind]or 0)+1
			table.insert(paid,m.kind)
		end
	end
	return paid
end

-- Architect review 2: the one "make sure the record exists" for both writers (inside their writes). A save with no
-- `days` gets its first record as of `today`: n = max(1, stampsBefore), every milestone at or below n closed unpaid.
-- A present record is written back repaired (nothing else moves). -> the view, created (bool). nil on a bad day.
function State.ensure(state,today,stampsBefore)
	local t=State.dayNumber(today)
	if type(state)~="table"or not t then return nil,false end
	local view=State.read(state,t,stampsBefore)
	if view.present then
		if view.repaired then write(state,view)end
		return view,false
	end
	local n=math.max(1,stampsOf(stampsBefore))
	view={present=true,n=n,day=t,paid=closedUpTo(n),eggs={toy=0,paint=0},repaired=false}
	write(state,view)
	return view,true
end

-- The day tick (inside Hatching.daysTick). c = {day, stamps, outfit? (the Comeback gate, frozen by the caller)}.
-- -> true, info | false, reason
--   AlreadyToday  the stored day is today or later (no write: the count never moves back)
--   InvalidDay    `day` is not a day number
-- info = {n, created (the first record: backfilled), credited = {kinds}, gap = game days since the last tick (nil when
-- created)}.
function State.tick(state,c)
	if type(state)~="table"or type(c)~="table"then return false,"InvalidDay"end
	local t=State.dayNumber(c.day)
	if not t then return false,"InvalidDay"end
	local before=State.read(state,t,c.stamps)
	if not before.present then
		local view=State.ensure(state,t,c.stamps)
		return true,{n=view.n,created=true,credited={},veteran=stampsOf(c.stamps)>0}
	end
	if before.day and t<=before.day then return false,"AlreadyToday"end
	local view=before
	local gap=if view.day then t-view.day else nil
	view.n=math.min(State.NLimit,view.n+1)
	view.day=t
	local credited=credit(view,{outfit=c.outfit==true})
	write(state,view)
	return true,{n=view.n,created=false,credited=credited,gap=gap}
end

-- Stamp seven (inside the `daily` action, after ensure): the Paint Egg once, the same bit as day 7. -> "paint" or nil.
function State.creditStamp(state,stampsAfter,today)
	if stampsAfter~=State.StampEgg then return nil end
	local view=State.read(state,today)
	if not view.present then return nil end
	local bit=State.Bits.paint7
	if bit32.band(view.paid,bit)~=0 or view.eggs.paint>=State.Cap then return nil end
	view.paid=bit32.bor(view.paid,bit)
	view.eggs.paint+=1
	write(state,view)
	return "paint"
end

-- The free pull (inside RackState.apply, bank "days"): one banked egg of `kind`. Architect review 7: always a banked
-- egg inside the write. -> true | false, "NoFreeEgg"
function State.canSpend(state,kind)
	if not State.Banks[kind]then return false end
	-- code review 3: the stamps, so a damaged count is rebuilt from them (never written back as 1)
	local view=State.read(state,nil,type(state)=="table"and state.stamps or nil)
	return view.present and(view.eggs[kind]or 0)>=1
end
function State.spend(state,kind)
	if not State.canSpend(state,kind)then return false,"NoFreeEgg"end
	local view=State.read(state,nil,state.stamps)
	view.eggs[kind]-=1
	write(state,view)
	return true
end

-- The next milestone ahead of `n` this build credits (under `opts`, as credit) and has not paid: {day, kind} or nil.
function State.nextMilestone(view,opts)
	for _,m in ipairs(State.Milestones)do
		if State.credits(m,opts)and view.n<m.day and bit32.band(view.paid,m.bit)==0 then return {day=m.day,kind=m.kind}end
	end
	return nil
end

-- The snapshot (`public.days`, only while Onboard "days" is on; nil with no record yet).
-- {n, today, ticked, next = {day, kind}?, eggs = {toy, paint, outfit?}, stampEgg, paid = {toy3, paint7, outfit14?}}
-- opts.outfit (the Comeback gate): day 14 may be `next`, and eggs.outfit / paid.outfit14 are sent. Off: no outfit key
-- unless an Outfit Egg is already banked (it stays spendable), so the snapshot is today's.
function State.public(state,today,ticked,stamps,opts)
	local t=State.dayNumber(today)
	local view=State.read(state,t,stamps)
	if not view.present then return nil end
	local outfitOn=type(opts)=="table"and opts.outfit==true
	local out={n=view.n,today=view.day~=nil and view.day==t,ticked=ticked==true,next=State.nextMilestone(view,opts),
		eggs={toy=math.min(view.eggs.toy or 0,State.StoredCap),paint=math.min(view.eggs.paint or 0,State.StoredCap)},
		stampEgg=bit32.band(view.paid,State.Bits.paint7)==0 and stampsOf(stamps)<State.StampEgg,
		paid={toy3=bit32.band(view.paid,State.Bits.toy3)~=0,paint7=bit32.band(view.paid,State.Bits.paint7)~=0}}
	local outfit=view.eggs.outfit or 0
	if outfitOn or outfit>0 then out.eggs.outfit=math.min(outfit,State.StoredCap)end
	if outfitOn then out.paid.outfit14=bit32.band(view.paid,State.Bits.outfit14)~=0 end
	return out
end

-- Test command (`/days <n>`, beta place or Studio, owner): the count set to n with yesterday as its day, so the next
-- tick counts today (n + 1) and pays what n + 1 reaches. The milestones are reset to match n (at or below n closed,
-- ahead open), so `/days 2` replays day 3's Toy Egg and `/days 6` day 7's Paint Egg every time. Banked eggs are kept.
function State.betaSet(state,n,today)
	local t=State.dayNumber(today)
	if type(state)~="table"or not t or not integer(n,0,State.NLimit-1)then return false,"InvalidDays"end
	local view=State.read(state,t,state.stamps)
	if not view.present then view={present=true,n=0,paid=0,eggs={toy=0,paint=0}}end
	view.n=math.max(1,n);view.day=t-1
	view.paid=bit32.bor(bit32.band(view.paid,bit32.bnot(State.AllBits)),closedUpTo(view.n))
	write(state,view)
	if n==0 then state.days=nil end
	return true
end
-- "/days <n>" -> n, "/days clear" -> 0, else nil.
function State.parse(message)
	if type(message)~="string"then return nil end
	local word=string.match(message,"^/days%s+(%S+)%s*$")
	if word=="clear"then return 0 end
	local n=tonumber(word)
	return if n and n>=1 and n%1==0 and n<1000 then n else nil
end

return State
