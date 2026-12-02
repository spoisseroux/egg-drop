-- require(ZZSpecs.HeatPayout)() in any datamodel (shared modules only).
return function()
	local Shared = game:GetService("ReplicatedStorage").Shared
	local Config = require(Shared.BoardConfig)
	local Payout = require(Shared.HeatPayout)
	local passed = {}
	local function test(name, fn) fn(); table.insert(passed, name) end

	test("medium is today's round", function()
		local m = Config.Heat.medium
		assert(m.tenths == 10 and m.overflowY == 8.6 and m.grace == 2.4 and m.armAfter == 12 and m.bonusHeight == 7.5)
		assert(table.concat(m.bag, ",") == "1,1,1,1,2,2" and m.goals == 2)
		assert(Config.DefaultHeat == "medium" and Config.validHeat("hard") and not Config.validHeat("insane") and not Config.validHeat(nil))
	end)
	test("the tidy line moves with the overflow line", function()
		for _, key in ipairs(Config.HeatOrder) do
			local h = Config.Heat[key]
			assert(math.abs((h.overflowY - h.bonusHeight) - 1.1) < 1e-9, key)
		end
		assert(Config.Heat.hard.goals == 3 and Config.Heat.easy.goals == 2)
	end)
	test("win and tidy win per heat", function()
		-- Hard x2 with DeckHardAim (2026-12-03), else x1.5
		local expect = { easy = { 5, 6 }, medium = { 6, 8 }, hard = (if require(game:GetService("ReplicatedStorage").Shared.FeatureFlags).DeckHardAim == true then { 12, 16 } else { 9, 12 }) }
		for key, pair in pairs(expect) do
			assert(Payout.roundStars(6, key) == pair[1] and Payout.roundStars(8, key) == pair[2], key)
			assert(Payout.roundStars(0, key) == 0)
			local low, high = Payout.range(key)
			assert(low == pair[1] and high == pair[2])
		end
	end)
	test("every heat x tidy x pass x supporter", function()
		local order = { easy = 1, medium = 2, hard = 3 }
		local seen = {}
		for _, key in ipairs(Config.HeatOrder) do
			for _, amount in ipairs({ 0, 6, 8 }) do
				for _, mult in ipairs({ 1, 2 }) do
					for _, bonus in ipairs({ 0, 1 }) do
						local total = Payout.total(amount, key, { multiplier = mult, bonus = bonus })
						assert(total == Payout.roundStars(amount, key) * mult + bonus)
						seen[key .. amount .. mult .. bonus] = total
					end
				end
			end
		end
		-- Harder always pays more for the same win.
		for _, amount in ipairs({ 6, 8 }) do
			for _, mult in ipairs({ 1, 2 }) do
				for _, bonus in ipairs({ 0, 1 }) do
					local e, m, h = seen["easy" .. amount .. mult .. bonus], seen["medium" .. amount .. mult .. bonus], seen["hard" .. amount .. mult .. bonus]
					assert(h > m and m > e)
				end
			end
		end
		local hardTidy = Payout.roundStars(8, "hard")
		assert(Payout.total(8, "hard", { multiplier = 2, bonus = 1 }) == hardTidy * 2 + 1)
		assert(Payout.total(6, "easy", { multiplier = 2, bonus = 1 }) == 11)
		-- Malformed boosts never inflate.
		assert(Payout.total(8, "hard", { multiplier = 9, bonus = 7 }) == hardTidy)
		local _ = order
	end)
	test("labels", function()
		local hardAim = require(game:GetService("ReplicatedStorage").Shared.FeatureFlags).DeckHardAim == true
		assert(Payout.label("easy") == "×0.8" and Payout.label("medium") == "×1" and Payout.label("hard") == (if hardAim then "×2" else "×1.5"))
		assert(Payout.rangeText("hard") == (if hardAim then "12–16" else "9–12") and Payout.rangeText("easy", { multiplier = 2 }) == "10–12")
		assert(not pcall(Payout.roundStars, 6, "nope"))
	end)
	test("qualified loss effort is one, a goal stays two, wins receive no consolation",function()
		local run={score=100,merges=3,drops=6}
		assert(Payout.missStars(false,0,run)==1)
		assert(Payout.missStars(false,1,run)==2 and Payout.missStars(true,0,run)==0)
		assert(Payout.missStars(false,0)==0,"historical calls without summary preserve zero")
		for key,minimum in pairs({score=100,merges=3,drops=6})do
			local bad=table.clone(run);bad[key]=minimum-1;assert(Payout.missStars(false,0,bad)==0,key)
			bad[key]=0/0;assert(Payout.missStars(false,0,bad)==0,key.." NaN")
		end
	end)

	return { passed = #passed, cases = passed }
end
