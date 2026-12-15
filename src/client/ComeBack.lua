-- The retention Comeback slice (artifacts/handoff-2026-12/PLAN-RETENTION.md Comeback row, which wins; Fable's brief
-- FABLE-BRIEFS-RETENTION.md 1.2): ONE picker for the best thing waiting, said once a session at the session's end.
-- Pure and client-only: it reads the owner snapshot and nothing else (no snapshot, no line; it never names a thing that is
-- not truly there). Switch: Onboard `comeback` with `days` (ComeBack.on). Off, CoachCards keeps today's two lines.
-- First match wins:
--   1 pal                the nest egg holds the pal, not ready: TomorrowChips.palRail's lines, unchanged
--   2 egg                a nest egg is napping (running, not ready): comeBack.egg / eggMinutes (its real clock, never
--                        "tomorrow")
--   3 milestoneTomorrow  today counted and days.n + 1 is the next unpaid milestone (public.days.next: the server sends
--                        only what it will really pay, so day 14 only while its Outfit Egg gate is on)
--   4 grow               public.grow (G2's key, only while `grow` is on) and the pet out has a stage day tomorrow;
--                        no key or no pet: skipped
--   5 milestoneSoon      the next unpaid milestone is 2 or 3 days ahead
--   6 away               slice 9 (away finds) publishes `public.away` only while its switch is on and its copy key
--                        `away.promise` exists; either missing: skipped (slice 9 is not built yet)
--   7 stamp              TomorrowChips.rail's stamp line
-- Days lines (3 to 5) need today's tick (public.days.today): before it the next count is today, not tomorrow.
-- Where: CoachCards' once-a-session "tomorrow" rail slot (heart icon; a tap opens the Days card for 3 to 5, the notice
-- "See you tomorrow" with its Quests button for 7); the pet waves goodbye with the same words (DaysClient.goodbye); the
-- Days card's line is the same pick, so the card and the rail never disagree.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local UICopy=require(Shared:WaitForChild("UICopy"))
local Chips=require(script.Parent.TomorrowChips)
local ComeBack={}
ComeBack.Rows=table.freeze({pal=1,egg=2,milestoneTomorrow=3,grow=4,milestoneSoon=5,away=6,stamp=7})
ComeBack.SoonMin,ComeBack.SoonMax=2,3
ComeBack.BubbleSeconds=5
ComeBack.Icon="♥"

local function count(v)return if type(v)=="number"and v==v and v>=0 and v%1==0 then v else 0 end
local function petName(id)
	if type(id)~="string"then return nil end
	local ok,name=pcall(function()return require(Shared.PetCatalog).petName(id)end)
	return if ok and type(name)=="string"and name~=""then name else nil
end

-- Is the slice on? Onboard `comeback` and `days` (the HUD chip, the picker, the wave). An Onboard that cannot be read
-- counts as off. env (specs): {comeback = bool, days = bool}.
function ComeBack.on(env)
	if type(env)=="table"then return env.comeback==true and env.days~=false end
	local ok,on=pcall(function()
		local Onboard=require(Shared.Onboard)
		return Onboard.on("comeback")and Onboard.on("days")
	end)
	return ok and on==true
end

-- The pick: {row, key, text, open = "nest" | "days" | "quests" | nil} or nil. now: server time (the nest's clock).
-- opts = {petId (the pet out: row 4), petName (optional: its name, else PetCatalog's)}.
function ComeBack.pick(snapshot,now,opts)
	if type(snapshot)~="table"then return nil end
	opts=if type(opts)=="table"then opts else {}
	local R=ComeBack.Rows
	-- 1: the night-one pal (its existing lines, untucked included)
	local pal=Chips.palRail(snapshot,now)
	if pal then return {row=R.pal,key="pal",text=pal,open="nest"}end
	-- 2: any other nest egg napping
	local nest=snapshot.nest
	if type(nest)=="table"and nest.ready~=true and nest.paused~=true and type(nest.readyAt)=="number"and type(now)=="number"
		and not(type(nest.gift)=="table"and nest.gift.kind=="pet")then
		local kind,value=require(Shared.Nest).countdown(nest.readyAt-now)
		if kind=="hours"then return {row=R.egg,key="egg",text=UICopy.get("comeBack.egg",{hours=value}),open="nest"}end
		if kind=="minutes"then return {row=R.egg,key="egg",text=UICopy.get("comeBack.eggMinutes",{minutes=value}),open="nest"}end
	end
	-- the days rows read public.days (no key: skipped)
	local days=if type(snapshot.days)=="table"then snapshot.days else nil
	local n=days and count(days.n)or 0
	local counted=days~=nil and n>=1 and days.today==true
	local nextM=days and type(days.next)=="table"and count(days.next.day)>n and type(days.next.kind)=="string"
		and UICopy.has("days.gift."..days.next.kind)and days.next or nil
	-- 3: tomorrow is a milestone
	if counted and nextM and nextM.day==n+1 then
		return {row=R.milestoneTomorrow,key="milestoneTomorrow",open="days",
			text=UICopy.get("comeBack.milestoneTomorrow",{day=nextM.day,gift=UICopy.get("days.gift."..nextM.kind)})}
	end
	-- 4: the pet out grows tomorrow (G2's public.grow; skipped when missing)
	local grow=if type(snapshot.grow)=="table"and type(snapshot.grow.pets)=="table"then snapshot.grow.pets else nil
	local mine=grow and type(opts.petId)=="string"and grow[opts.petId]or nil
	if counted and type(mine)=="table"and count(mine.day)>=1 and count(mine.next)==count(mine.day)+1 then
		local name=if type(opts.petName)=="string"and opts.petName~=""then opts.petName else petName(opts.petId)
		if name then return {row=R.grow,key="grow",open="days",text=UICopy.get("comeBack.grow",{pet=name})}end
	end
	-- 5: a milestone two or three days ahead
	if counted and nextM and nextM.day-n>=ComeBack.SoonMin and nextM.day-n<=ComeBack.SoonMax then
		return {row=R.milestoneSoon,key="milestoneSoon",open="days",
			text=UICopy.get("comeBack.milestoneSoon",{day=nextM.day,count=nextM.day-n,gift=UICopy.get("days.gift."..nextM.kind)})}
	end
	-- 6: away finds (slice 9; skipped until its key and its copy exist)
	if type(snapshot.away)=="table"and UICopy.has("away.promise")then
		local name=if type(opts.petName)=="string"and opts.petName~=""then opts.petName else petName(opts.petId)
		if name then return {row=R.away,key="away",text=UICopy.get("away.promise",{pet=name})}end
	end
	-- 7: the stamp line
	local stamp=Chips.rail(snapshot)
	if stamp then return {row=R.stamp,key="stamp",text=stamp,open="quests"}end
	return nil
end

-- The rail line's data for a pick (NotificationRail.enqueue): the heart, Chips.RailSeconds; a tap opens the Days card
-- (rows 3 to 5, through `openDays`), the "See you tomorrow" notice (row 7, its button opens Quests); rows 1, 2 and 6
-- take no tap (the nest card has no opener outside init).
function ComeBack.railData(pick,openDays,notices)
	if type(pick)~="table"or type(pick.text)~="string"then return nil end
	local data={text=pick.text,icon=ComeBack.Icon,priority=-2,duration=Chips.RailSeconds}
	if pick.open=="days"and type(openDays)=="function"then data.activate=openDays
	elseif pick.open=="quests"and type(notices)=="table"and type(notices.detail)=="function"then data.detail=notices.detail("tomorrow")end
	return data
end

-- Session memory: the pet out when the line was picked (the Days card picks with it too). CoachCards sets it.
ComeBack.session={petId=nil,shown=nil}
function ComeBack.remember(petId,pick)
	if type(petId)=="string"then ComeBack.session.petId=petId end
	if pick~=nil then ComeBack.session.shown=pick end
end
-- The Days card's line: the same pick, now (nil: the card keeps its own line).
function ComeBack.cardLine(snapshot,now)
	local pick=ComeBack.pick(snapshot,now,{petId=ComeBack.session.petId})
	return pick and pick.text or nil
end

return ComeBack
