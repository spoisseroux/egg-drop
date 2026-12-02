-- Deck v2 Daily (2026-12-02, Spencer: "lets ddo all this": "a daily layout everyone shares"; Fable DECK-V2-DESIGN C):
-- one round a game day (DailyContracts day: rolls at 05:00 UTC, like quests and gifts) that everyone shares: the same
-- goal layout, seed (so the same ball queue), Medium rules and aim goals, 36 drops instead of 24 (the tier V chase and the
-- line bite harder), unlimited tries, the day's best score counts. Each try pays like a Medium round; the first Daily
-- finished each day adds +3 Stars. Unlocks after 5 finished rounds. Behind FeatureFlags.DeckDaily. Pure.
local Shared=script.Parent
local Objectives=require(Shared.FieldObjectives)
local Catalog=require(Shared.EggCatalog)
local Daily={}
Daily.Budget=36
Daily.UnlockRounds=5
Daily.FirstBonus=3
Daily.Heat="medium"
Daily.BoardSize=20 -- Top today
-- Weekly Daily egg (Fable WEEKLY-DAILY-EGG, FeatureFlags.DeckDailyEgg): finish the Daily on EggDays game days of one
-- quest week (QuestRotation.week) and one free Paint Egg is banked, up to EggBank. Lower EggDays to 4 if under 15% of
-- weekly Daily players reach 5 (saved counts stay valid).
Daily.EggDays=5
Daily.EggBank=3

local function dayNumber(day)
	local n=tonumber(day)
	return if n and n==n and n%1==0 and math.abs(n)<1e9 then n else nil
end
-- The game day as a number (DailyContracts.dayOf's string), for `now` in Unix seconds.
function Daily.day(now)return math.floor((now+Catalog.DayOffsetSeconds)/86400)end
-- Seconds until the next Daily (the game day's rollover).
function Daily.secondsLeft(now)
	local next=(Daily.day(now)+1)*86400-Catalog.DayOffsetSeconds
	return math.max(0,math.floor(next-now))
end
function Daily.layout(day)
	local n=dayNumber(day);if not n then return nil end
	return Objectives.Order[n%#Objectives.Order+1]
end
-- A seed from the day alone (same for every server), in FieldObjectives' range 1..2147483646.
function Daily.seed(day)
	local n=dayNumber(day);if not n then return nil end
	return (n*2654435761+97)%2147483645+1
end
-- The day's descriptor (FieldObjectives.create with Medium and the aim goals when they are on).
function Daily.descriptor(day,aim)
	local layout,seed=Daily.layout(day),Daily.seed(day)
	if not layout then return nil end
	return Objectives.create(layout,seed,Daily.Heat,{aim=aim==true})
end
function Daily.unlocked(rounds)return type(rounds)=="number"and rounds>=Daily.UnlockRounds end
-- "5 h", "40 min", "<1 min" for the next-layout label.
function Daily.leftText(seconds)
	seconds=math.max(0,math.floor(tonumber(seconds)or 0))
	if seconds>=3600 then return math.floor(seconds/3600).." h"end
	if seconds>=60 then return math.floor(seconds/60).." min"end
	return "<1 min"
end
-- The OrderedDataStore for a day's best scores (userId -> best).
function Daily.storeName(day)local n=dayNumber(day);return if n then "DeckDaily_"..n else nil end
return table.freeze(Daily)
