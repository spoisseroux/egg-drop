-- Weekly Daily egg (Fable artifacts/deck-difficulty-2026-12-02/WEEKLY-DAILY-EGG.md, "Revised 12-03" wins; architect
-- review): finish the Daily on DeckDaily.EggDays different game days of one quest week (QuestRotation.week of the
-- round's day), win or miss, and one free Paint Egg is banked (0 to DeckDaily.EggBank, never expires). The +3 "Daily
-- played" bonus stays; the day is counted in the same award write that pays it (HatchProgress.award). The banked egg is
-- spent by the rack's Paint Egg in its free mode (RackState.apply, `c.free`): price 0, the bank down by 1 in that write.
-- Save, both optional top-level fields of the hatching save, NEVER part of HatchProgress.valid (a malformed field must
-- never block a round payout) and never repaired at load (the `gifts` / StatEggState.grantDaily pattern):
--   deckDailyWeek = {week = "<n>", days = 0..EggDays, granted = bool, earned = "<day>"?}   this week's count
--   deckDailyEggs = integer                                                            the bank
-- Every read is tolerant and FAILS CLOSED: malformed = nothing granted, nothing written over. Unknown keys inside
-- deckDailyWeek (a newer build) are kept while the week is the same. Switch: FeatureFlags.DeckDailyEgg (needs DeckDaily);
-- off writes nothing (not even deckDailyWeek) and publishes nothing.
local Shared=game:GetService("ReplicatedStorage").Shared
local FeatureFlags=require(Shared.FeatureFlags)
local DeckDaily=require(Shared.DeckDaily)
local QuestRotation=require(Shared.QuestRotation)
local State={}
State.Days=DeckDaily.EggDays
State.Bank=DeckDaily.EggBank
State.StoredLimit=255 -- frozen: the most a stored bank may hold (a later build may raise Bank)
State.StoredDays=7 -- frozen: a week has 7 days (a later build may lower Days)
-- Specs only: true / false forces the switch (nil = the build's flags).
State.override=nil

function State.on()
	if State.override~=nil then return State.override==true end
	return FeatureFlags.DeckDailyEgg==true and FeatureFlags.DeckDaily==true
end

local function integer(v,low,high)return type(v)=="number"and v==v and v%1==0 and v>=low and v<=high end
local function dayNumber(day)
	local n=tonumber(day)
	return if n and n==n and n%1==0 and math.abs(n)<1e9 then n else nil
end
local function weekText(v)return type(v)=="string"and #v>=1 and #v<=16 and dayNumber(v)~=nil end

-- The bank: 0 when missing, the count when well formed, nil when malformed (fail closed).
function State.bank(state)
	if type(state)~="table"then return nil end
	local v=state.deckDailyEggs
	if v==nil then return 0 end
	return if integer(v,0,State.StoredLimit)then v else nil
end
-- This week's record: {present, broken, week (number), days, granted, earned?}.
function State.week(state)
	local w=type(state)=="table"and state.deckDailyWeek or nil
	if w==nil then return {present=false,broken=false,days=0,granted=false}end
	if type(w)~="table"or not weekText(w.week)or not integer(w.days,0,State.StoredDays)or type(w.granted)~="boolean"
		or(w.earned~=nil and not weekText(w.earned))then
		-- the week alone, when it can still be read (a string or a whole number): a later week may replace the record
		local raw=type(w)=="table"and w.week or nil
		local week=if weekText(raw)then dayNumber(raw)elseif type(raw)=="number"then dayNumber(raw)else nil
		return {present=true,broken=true,days=0,granted=false,week=week}
	end
	return {present=true,broken=false,week=dayNumber(w.week),days=w.days,granted=w.granted,earned=w.earned}
end

-- Inside the award write, only where the Daily's first-finish bonus pays (so once a game day, never on a quit). The week
-- comes from the round's day, never the clock. Never fails the award: -> nil (nothing written: switch off, a bad day, a
-- malformed field, a stored week newer than this one) or {days, earned, banked, week}.
function State.countDay(state,day,on)
	if on==nil then on=State.on()end
	if not on or type(state)~="table"then return nil end
	local n=dayNumber(day);if not n then return nil end
	local week=QuestRotation.week(n)
	local bank=State.bank(state);if bank==nil then return nil end
	local w=State.week(state)
	-- A malformed record is never written over, except by a round in a later week than the one it still names (that
	-- week's count would reset anyway, so nothing is lost); one whose week cannot be read stays untouched (fail closed).
	if w.broken and not(w.week~=nil and week>w.week)then return nil end
	if w.present and not w.broken and w.week>week then return nil end -- never reset the counter backwards
	local same=w.present and not w.broken and w.week==week
	local days=if same then w.days else 0
	local granted=if same then w.granted else false
	days=math.min(days+1,State.Days)
	local earned=false
	if days>=State.Days and not granted and bank<State.Bank then
		bank+=1;granted=true;earned=true
	end
	local record={}
	if same then for k,v in pairs(state.deckDailyWeek)do record[k]=v end end
	record.week=tostring(week);record.days=days;record.granted=granted
	if earned then record.earned=tostring(n)end
	state.deckDailyWeek=record
	if earned then state.deckDailyEggs=bank end
	return {days=days,earned=earned,banked=bank,week=week}
end

-- The free pull (inside RackState.apply): -> true, or false and "NoFreeEgg" (none banked, or the field malformed).
function State.canSpend(state)
	local bank=State.bank(state)
	return bank~=nil and bank>=1
end
function State.spend(state)
	if not State.canSpend(state)then return false,"NoFreeEgg"end
	state.deckDailyEggs=State.bank(state)-1
	return true
end

-- The snapshot (`public.dailyEgg`, switch on only): {days, need, granted, banked} for the week of `today`.
function State.public(state,today)
	local n=dayNumber(today)
	local w=State.week(state)
	local current=n~=nil and w.present and not w.broken and w.week==QuestRotation.week(n)
	return {days=if current then math.min(w.days,State.Days)else 0,need=State.Days,granted=current and w.granted==true,
		banked=math.min(State.bank(state)or 0,State.StoredLimit)}
end

-- Days since the most recent egg was earned (analytics, DailyEggHatched), or 0 when unknown.
function State.daysSinceEarned(state,today)
	local w=State.week(state)
	local n,e=dayNumber(today),w.earned and dayNumber(w.earned)
	return if n and e and n>=e then n-e else 0
end

-- Test commands (beta place or Studio, owner; HatchProgress.betaDailyEgg checks the place): "week" sets this week to
-- EggDays - 1 days with `granted` cleared and clears deckDailyDay; "bank" adds one banked egg (up to Bank).
function State.betaApply(state,action,day)
	local n=dayNumber(day);if not n or type(state)~="table"then return false,"InvalidDay"end
	if action=="week"then
		state.deckDailyWeek={week=tostring(QuestRotation.week(n)),days=State.Days-1,granted=false}
		-- and today's Daily counts again (its +3 pays again too: a test save), so "finish one more" works today
		state.deckDailyDay=nil
		return true
	elseif action=="bank"then
		local bank=State.bank(state)or 0
		if bank>=State.Bank then return false,"BankFull"end
		state.deckDailyEggs=bank+1
		return true
	end
	return false,"InvalidAction"
end

-- Pure: "/dailyegg" -> "week", "/dailyegg bank" -> "bank", else nil.
function State.parse(message)
	if type(message)~="string"then return nil end
	local text=string.lower(message)
	if string.match(text,"^%s*/dailyegg%s*$")then return "week"end
	if string.match(text,"^%s*/dailyegg%s+bank%s*$")then return "bank"end
	return nil
end

return State
