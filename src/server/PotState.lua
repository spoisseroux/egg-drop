-- The sprout pot on the save (batch 2 lane A; artifacts/handoff-2026-12/PLAN-2.md row "Sprout pot", which wins; Fable's
-- brief FABLE-BRIEFS-2 section 5). Pure, no service. The writers, all inside HatchProgress.transact: Hatching.potPlant and
-- Hatching.potPick (PotHost, each behind the server's hold), the seed riders in Hatching.award (the day's first finished
-- deck round), Hatching.findClaim (every 4th paid find of a game day) and Hatching.awayPay (an away find of 8 h or more),
-- /unlockall (5 seeds) and /pot (owner, beta and Studio). Switch: Alive `sprout`, frozen in every candidate; off = no
-- seed, no plant, no pick, no snapshot key.
-- Save, one optional top-level field of the hatching save, NEVER part of HatchProgress.valid and never repaired at load:
--   pot = {v = 1, seeds = 0..5, kind = "quick"|"slow"|"night", at = <unix s planted>, nights = <night fruits picked>,
--          day = "<game day>", paid = <pot Stars paid that day, 0..8>, sday = "<game day of the first-round seed>",
--          op = <the last plant or pick written: its proof>, receipt = <what that pick paid>}
-- Reads are total and fail closed:
--   no field          the gift: Pot.Gift seeds, nothing planted, nothing paid today (the first write makes it real)
--   not a table       0 seeds, nothing planted, today's Stars capped (the next write stores the repaired form)
--   seeds             a bad value reads 0
--   kind / at         planted when either is there; a bad or unknown kind, or a bad `at` or one more than
--                     Pot.FutureSlack ahead, reads ripe now and pays XP only (no Stars, no night counted)
--   nights            a bad value reads 0
--   day / paid        Together's pattern: a bad day or paid, or a day more than one ahead, reads as capped today; one day
--                     ahead (another server past 05:00) reads capped and is left alone; an earlier day is a new day
--   sday              a bad value reads as today (no first-round seed today; the next seed write repairs it)
-- Unknown keys (a newer build's) are kept on every write. Days are compared as numbers.
local Shared=game:GetService("ReplicatedStorage").Shared
local Pot=require(Shared.SproutPot)

local State={}
State.Version=1
State.StoredV=255
State.BalanceLimit=1000000000
State.Sources=table.freeze({deck=true,find=true,away=true})

local function finite(v)return type(v)=="number"and v==v and v~=math.huge and v~=-math.huge end
local function integer(v,low,high)return finite(v)and v%1==0 and v>=low and v<=high end
local function op(v)return type(v)=="string"and #v>=1 and #v<=100 end
function State.dayNumber(day)
	local n=tonumber(day)
	return if n and n==n and n%1==0 and math.abs(n)<1e9 then n else nil
end
local function dayOf(v)return if type(v)=="string"and #v<=16 then State.dayNumber(v)else nil end
-- Graduated ("Tutorial complete", TeachMarks `done`): the pot appears for these saves only. Unreadable: not graduated.
function State.graduated(state)
	local ok,done=pcall(function()
		return require(Shared.TeachMarks).graduated(type(state)=="table"and state.teachMask or 0)
	end)
	return ok and done==true
end

-- The tolerant view at `now` (unix s) and `today` (the game day, a string or number):
-- {present, closed, seeds, kind, at, bad (XP only), nights, paid, capped (today's Stars closed), dayClosed (repair on
--  the next pay), sday (number), sdayBad, op, receipt}
function State.read(state,now,today)
	local raw=type(state)=="table"and state.pot or nil
	local t=State.dayNumber(today)
	local view={present=raw~=nil,closed=false,seeds=Pot.Gift,nights=0,paid=0,capped=false,dayClosed=false}
	if raw==nil then
		if t==nil then view.paid,view.capped=Pot.DayCap,true end
		return view
	end
	if type(raw)~="table"then
		view.closed=true;view.seeds=0;view.paid=Pot.DayCap;view.capped=true;view.dayClosed=true;view.sday=t
		return view
	end
	view.seeds=if integer(raw.seeds,0,Pot.MaxSeeds)then raw.seeds else 0
	view.nights=if integer(raw.nights,0,1e9)then raw.nights else 0
	if raw.kind~=nil or raw.at~=nil then
		local kind=Pot.kind(raw.kind)
		view.kind=if kind then kind.id else "quick"
		if kind and finite(raw.at)and raw.at>0 and(not finite(now)or raw.at<=now+Pot.FutureSlack)then view.at=raw.at
		else view.bad=true end
	end
	-- Stars today (Together's pattern)
	if t==nil then view.paid,view.capped=Pot.DayCap,true
	elseif raw.day==nil and raw.paid==nil then view.paid=0
	else
		local d=dayOf(raw.day)
		if d==nil or not integer(raw.paid,0,Pot.DayCap)or d>t+1 then view.paid,view.capped,view.dayClosed=Pot.DayCap,true,true
		elseif d>t then view.paid,view.capped=Pot.DayCap,true
		elseif d<t then view.paid=0
		else view.paid=raw.paid;view.capped=raw.paid>=Pot.DayCap end
	end
	if raw.sday~=nil then
		local s=dayOf(raw.sday)
		if s==nil then view.sday,view.sdayBad=t,true else view.sday=s end
	end
	if op(raw.op)then view.op=raw.op end
	if type(raw.receipt)=="table"and op(raw.receipt.op)then view.receipt=raw.receipt end
	return view
end
function State.planted(view)return view.kind~=nil end
-- Seconds the planted kind needs, and when it is ripe (nil while empty). A bad clock is ripe now.
function State.readyAt(view)
	if not view.kind then return nil end
	if view.bad or not view.at then return -math.huge end
	return view.at+Pot.Kinds[view.kind].seconds
end
function State.ripe(view,now)
	local at=State.readyAt(view)
	return at~=nil and(at==-math.huge or(finite(now)and now>=at))
end

-- Write the known keys from `out` (unknown keys of the stored field kept). out: {seeds, kind?, at?, nights, day?, paid?,
-- sday?, op?, receipt?}
local function write(state,out)
	local raw=state.pot
	local field={}
	if type(raw)=="table"then for k,v in pairs(raw)do field[k]=v end end
	field.v=if integer(field.v,1,State.StoredV)then field.v else State.Version
	field.seeds=out.seeds
	field.kind=out.kind
	field.at=out.at
	field.nights=out.nights
	field.day=if out.day~=nil then tostring(out.day)else nil
	field.paid=out.paid
	field.sday=if out.sday~=nil then tostring(out.sday)else nil
	field.op=out.op
	field.receipt=out.receipt
	state.pot=field
end
-- The view written back. Today's Stars: a closed day stores the repaired {today, DayCap}; another server already on
-- tomorrow keeps its day and paid (not ours to rewrite); otherwise {today, paid}. A bad clock's `at` is dropped only by
-- the pick that clears it.
local function store(state,view,today)
	local raw=state.pot
	local t=State.dayNumber(today)
	local out={seeds=view.seeds,kind=view.kind,at=view.at,nights=view.nights,sday=view.sday,op=view.op,receipt=view.receipt}
	if t==nil then
		if type(raw)=="table"then out.day,out.paid=raw.day,raw.paid end
	elseif view.dayClosed then out.day,out.paid=t,Pot.DayCap
	else
		local d=if type(raw)=="table"then dayOf(raw.day)else nil
		if d~=nil and d>t then out.day,out.paid=d,raw.paid else out.day,out.paid=t,view.paid end
	end
	write(state,out)
end

-- Plant (Hatching.potPlant). c = {id, kind, on}. Inside the write. -> true, info {kind, readyAt} | false, reason
--   Off, NotGraduated, InvalidPot, Planted (something is growing or ripe), NoSeeds
function State.plant(state,c,now,today)
	if type(state)~="table"or type(c)~="table"or not op(c.id)or not finite(now)then return false,"InvalidPot"end
	if c.on~=true then return false,"Off"end
	local kind=Pot.kind(c.kind)
	if not kind then return false,"InvalidPot"end
	if not State.graduated(state)then return false,"NotGraduated"end
	local view=State.read(state,now,today)
	if State.planted(view)then return false,"Planted"end
	if view.seeds<1 then return false,"NoSeeds"end
	view.seeds-=1
	view.kind=kind.id
	view.at=math.floor(now)
	view.bad=nil
	view.op=c.id
	store(state,view,today)
	return true,{kind=kind.id,readyAt=view.at+kind.seconds,seeds=view.seeds}
end

-- Pick (Hatching.potPick). c = {id, pet, on, day (the XP day: the candidate's)}. Inside the write. The fruit's XP goes to
-- `pet` (plain XP: no Bonus XP, no Stat Snack boost); its Stars are flat and capped at Pot.DayCap a game day; a bad clock
-- or kind pays XP only. -> true, info {kind, fruit, golden, stars, xp, waited} | false, reason
--   Off, InvalidPot, Empty, NotRipe, NoPet, BalanceLimit
function State.pick(state,c,now,today)
	if type(state)~="table"or type(c)~="table"or not op(c.id)or not finite(now)then return false,"InvalidPot"end
	if c.on~=true then return false,"Off"end
	local view=State.read(state,now,today)
	if not State.planted(view)then return false,"Empty"end
	if not State.ripe(view,now)then return false,"NotRipe"end
	local Stats=require(script.Parent.StatState)
	local Eggs=require(Shared.EggCatalog)
	local Pets=require(Shared.PetCatalog)
	if type(c.pet)~="string"or Pets.byId[c.pet]==nil or not Eggs.isOwned(state.inventoryMask or 0,c.pet)then return false,"NoPet"end
	local reward=if view.bad then Pot.reward(view.kind,0)else Pot.reward(view.kind,view.nights)
	if view.bad and reward.golden then reward=Pot.reward("quick",0)end
	local stars=0
	if not view.bad and not view.capped then stars=math.max(0,math.min(reward.stars,Pot.DayCap-view.paid))end
	local nectar=if finite(state.nectar)then state.nectar else 0
	if nectar+stars>State.BalanceLimit then return false,"BalanceLimit"end
	local xpDay=if State.dayNumber(c.day)then tostring(c.day)else tostring(today)
	local xp=0
	for _,pair in ipairs(reward.xp)do
		local okGrant,gained=pcall(Stats.grant,state,c.pet,pair[1],pair[2],xpDay,true)
		if okGrant and type(gained)=="number"then xp+=gained end
	end
	state.nectar=nectar+stars
	local readyAt=State.readyAt(view)
	local waited=if readyAt and readyAt~=-math.huge then math.max(0,math.floor(now-readyAt))else 0
	if not view.bad and view.kind=="night"then view.nights+=1 end
	if not view.capped then view.paid+=stars end
	local kind=view.kind
	view.kind,view.at,view.bad=nil,nil,nil
	view.op=c.id
	view.receipt={op=c.id,kind=kind,fruit=reward.fruit,golden=reward.golden==true,stars=stars,xp=xp,pet=c.pet}
	store(state,view,today)
	return true,{kind=kind,fruit=reward.fruit,golden=reward.golden==true,stars=stars,xp=xp,waited=waited}
end

-- A seed for `source` ("deck" | "find" | "away") inside another write (the award, the find, the away find), only while
-- `on`, for a graduated save, under MaxSeeds; "deck" once a game day (sday). Never fails the write it rides: a refusal
-- simply grants nothing. -> true when a seed was added (state.pot changed), else false, why.
function State.seed(state,source,today,on,now)
	if on~=true then return false,"Off"end
	if type(state)~="table"or not State.Sources[source]then return false,"Invalid"end
	local t=State.dayNumber(today)
	if t==nil then return false,"Invalid"end
	if not State.graduated(state)then return false,"NotGraduated"end
	local view=State.read(state,now,today)
	if source=="deck"and view.sday~=nil and view.sday>=t then return false,"AlreadyToday"end
	if view.seeds>=Pot.MaxSeeds then return false,"Full"end
	view.seeds+=1
	if source=="deck"then view.sday=t elseif view.sdayBad then view.sday=t end
	store(state,view,today)
	return true
end
-- Did a find's write cross a multiple of FindEvery? (before and after: today's paid finds count)
function State.findSeedDue(before,after)
	if not integer(before,0,1e6)or not integer(after,0,1e6)then return false end
	return math.floor(after/Pot.FindEvery)>math.floor(before/Pot.FindEvery)
end
-- Does an away find of `stars` (its tier) bring a seed? Tiers of AwayHours or more: 8-24 h (3) and 24 h+ (5).
function State.awaySeedDue(hours)
	return finite(hours)and hours>=Pot.AwayHours
end

function State.committed(state,operationId)
	return type(state)=="table"and type(state.pot)=="table"and state.pot.op~=nil and state.pot.op==operationId
end
function State.receipt(state,operationId)
	if not State.committed(state,operationId)then return nil end
	local r=state.pot.receipt
	return if type(r)=="table"and r.op==operationId then r else nil
end

-- The `public.pot` snapshot (SproutPot.PublicShape), or nil for a save that has not graduated.
function State.public(state,now,today)
	if not State.graduated(state)then return nil end
	local view=State.read(state,now,today)
	local out={seeds=view.seeds,golden=false,ripe=false,marks=Pot.marks(view.nights),paid=math.min(view.paid,Pot.DayCap),cap=Pot.DayCap,
		-- never planted (FABLE-COPY-REVIEW-2 item 3, the teach line): no plant or pick written (`op`), nothing growing, no
		-- night fruit picked, a readable field. Seeds riding other writes never set `op`.
		fresh=view.op==nil and view.kind==nil and view.nights==0 and not view.closed}
	if view.kind then
		local reward=Pot.reward(view.kind,if view.bad then 0 else view.nights)
		out.kind=view.kind
		out.fruit=reward.fruit
		out.golden=reward.golden==true and not view.bad
		if view.at then out.at=view.at;out.readyAt=view.at+Pot.Kinds[view.kind].seconds end
		out.ripe=State.ripe(view,now)
	end
	return out
end

-- /unlockall: seeds raised to MaxSeeds (a malformed field is repaired; never lowers). -> seeds added (0: no change).
function State.unlock(state,now,today)
	if type(state)~="table"then return 0 end
	local view=State.read(state,now,today)
	if view.present and not view.closed and view.seeds>=Pot.MaxSeeds then return 0 end
	local added=Pot.MaxSeeds-view.seeds
	view.seeds=Pot.MaxSeeds
	store(state,view,today)
	return math.max(added,0)
end

-- Owner tests (/pot, beta place or Studio): "seeds" n (0..MaxSeeds), "ripe" (what is planted is ripe now), "golden" (the
-- next night fruit is golden: nights raised to the next 4 mod 5), "clear" (the field removed: the gift again).
-- -> true | false, reason
function State.beta(state,what,n,now,today)
	if type(state)~="table"then return false,"InvalidPot"end
	if what=="clear"then
		if state.pot==nil then return false,"NoChange"end
		state.pot=nil
		return true
	end
	local view=State.read(state,now,today)
	if what=="seeds"then
		if not integer(n,0,Pot.MaxSeeds)then return false,"InvalidPot"end
		view.seeds=n
	elseif what=="ripe"then
		if not view.kind then return false,"Empty"end
		if view.bad then return false,"AlreadyRipe"end
		view.at=math.floor(now)-Pot.Kinds[view.kind].seconds-1
	elseif what=="golden"then
		if Pot.goldenNext(view.nights)then return false,"NoChange"end
		view.nights=view.nights+(Pot.GoldenEvery-1-view.nights%Pot.GoldenEvery)
	else return false,"InvalidPot"end
	store(state,view,today)
	return true
end
-- "/pot" -> {what = "status"}, "/pot seeds <n>" -> {what = "seeds", n}, "/pot ripe|golden|clear" -> {what}, else nil.
function State.parse(message)
	if type(message)~="string"then return nil end
	local text=string.lower(message)
	if string.match(text,"^%s*/pot%s*$")then return {what="status"}end
	local n=string.match(text,"^%s*/pot%s+seeds%s+(%d+)%s*$")
	if n then return {what="seeds",n=tonumber(n)}end
	local word=string.match(text,"^%s*/pot%s+(%a+)%s*$")
	if word=="ripe"or word=="golden"or word=="clear"then return {what=word}end
	return nil
end
-- One line for the owner's test reply.
function State.describe(state,now,today,on)
	local view=State.read(state,now,today)
	local grown=""
	if view.kind then
		local at=State.readyAt(view)
		grown=string.format("; %s planted, %s",view.kind,if State.ripe(view,now)then "ripe"else string.format("ripe in %d s",math.ceil(at-now)))
		if view.bad then grown..=" (bad clock: XP only)"end
	end
	return string.format("[Pot] switch %s; %s; seeds %d of %d%s; night fruits %d (golden next: %s); Stars today %d of %d%s",
		if on then "ON" else "OFF",if State.graduated(state)then "graduated" else "NOT graduated (no pot)",view.seeds,Pot.MaxSeeds,grown,
		view.nights,tostring(Pot.goldenNext(view.nights)),view.paid,Pot.DayCap,if view.closed then " (the field reads closed)"else "")
end

return State
