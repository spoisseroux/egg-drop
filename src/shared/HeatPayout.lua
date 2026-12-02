-- Round payout per difficulty (QUESTS-DIFFICULTY-PLAN section 1, "Payout").
-- The multiplier applies to the whole round amount (base 6 and the tidy +2),
-- before the 2x pass; Supporter stays a flat +1 after it. Integer, half-up:
--   roundStars = (amount * tenths + 5) // 10
--   total      = roundStars * passMultiplier + supporterBonus
-- Easy 5/6, Medium 6/8, Hard 9/12 (12/16 at x2 with FeatureFlags.DeckHardAim); with both passes Hard tidy pays 25 (33).
local Config = require(script.Parent.BoardConfig)
local Payout = {}

Payout.Win = 6
Payout.TidyWin = 8
-- Finish pay for a missed round (ONBOARDING-V1-SCOPE section 8 q2, Spencer 2026-11-13):
-- a flat +2 round Stars when at least one goal was met, on every difficulty (no heat
-- multiplier, so the Easy x0.8 is unchanged). The 2x pass and Supporter apply as to any
-- finished round. Paid inside the award transaction (HatchProgress.award).
Payout.MissPay = 2

Payout.Effort=table.freeze({score=100,merges=3,drops=6,stars=1})
function Payout.missStars(success, goalsMet, summary)
	if success == true then return 0 end
	if type(goalsMet)=="number"and goalsMet>=1 then return Payout.MissPay end
	if type(summary)~="table"then return 0 end
	for _,key in ipairs({"score","merges","drops"})do
		local value=summary[key]
		if type(value)~="number"or value~=value or value%1~=0 or value<Payout.Effort[key]then return 0 end
	end
	return Payout.Effort.stars
end

-- 2026-12-03 Hard tuning (Spencer: yes to fixing Hard's spam earnings; Fable's pick on the bench): with
-- FeatureFlags.DeckHardAim, Hard deals the aim goals and pays ×2 (was ×1.5), so a careful player earns about what Medium pays
-- while wall-tapping earns less than Medium spam. Bench (180 rounds a bot): sides 12% wins, random 18%, careful 40%, expert 61%.
Payout.HardAimTenths = 20
function Payout.tenths(heat)
	local spec = Config.Heat[heat]
	assert(spec, "Unknown heat")
	if heat == "hard" then
		-- code review: a plain require (a broken FeatureFlags fails loudly, never a silent x1.5)
		if require(script.Parent.FeatureFlags).DeckHardAim == true then return Payout.HardAimTenths end
	end
	return spec.tenths
end
function Payout.roundStars(amount, heat)
	local tenths = Payout.tenths(heat)
	assert(type(amount) == "number" and amount >= 0 and amount % 1 == 0, "Invalid round amount")
	return (amount * tenths + 5) // 10
end

-- boost = { multiplier = 1|2, bonus = 0|1 } (StoreCatalog.boost).
function Payout.total(amount, heat, boost)
	boost = type(boost) == "table" and boost or {}
	local multiplier = if boost.multiplier == 2 then 2 else 1
	local bonus = if boost.bonus == 1 then 1 else 0
	return Payout.roundStars(amount, heat) * multiplier + bonus
end

-- What a win pays at this heat for this player: plain and tidy totals. `stars` (deck v2, FeatureFlags.DeckStars): the top
-- is a three-stamp round (6 +2 +2 = DeckStars.MaxReward).
Payout.StarsTop = 10
function Payout.range(heat, boost, stars)
	return Payout.total(Payout.Win, heat, boost), Payout.total(if stars then Payout.StarsTop else Payout.TidyWin, heat, boost)
end

-- "×0.8", "×1", "×1.5" (Hard "×2" with DeckHardAim)
function Payout.label(heat)
	local tenths = Payout.tenths(Config.heat(heat).key)
	if tenths % 10 == 0 then return "×" .. (tenths // 10) end
	return string.format("×%d.%d", tenths // 10, tenths % 10)
end

-- "9–12"
function Payout.rangeText(heat, boost, stars)
	local low, high = Payout.range(heat, boost, stars)
	return low .. "–" .. high
end

return table.freeze(Payout)
