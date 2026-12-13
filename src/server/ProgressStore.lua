-- Both profile and hatch writers share the same root in Studio as in live play.
local RunService = game:GetService("RunService")
local DataStoreService = if RunService:IsStudio() then nil else game:GetService("DataStoreService")

-- v1 launch store. Private-test saves in "EggDropProgressV1" are intentionally
-- left behind: the public launch starts every player fresh (decided 2026-11-11).
-- v2 (Spencer 2026-11-17, before release): a fresh start for the private testers so the
-- onboarding (Welcome round, first hatch, garden intro) can be checked on real accounts.
-- "EggDropLaunchV1" saves are kept, not read; switching the name back restores them.
-- v3 (Spencer 2026-11-17, the public launch build): launch starts clean; testers replay the onboarding.
local Store = { Name = "EggDropLaunchV3" }
-- TEST ONLY (Spencer 2026-11-13): FeatureFlags.TestFreshSaves gives every published version its own
-- store ("EggDropTest_v<PlaceVersion>"), so each private publish starts every player fresh. Old
-- saves are not deleted, just not read. MUST be false before the public launch (TODO launch list).
if not RunService:IsStudio() and require(game:GetService("ReplicatedStorage").Shared.FeatureFlags).TestFreshSaves == true then
	Store.Name = "EggDropTest_v" .. tostring(game.PlaceVersion)
	warn("[Egg Drop] TestFreshSaves is ON: progress store " .. Store.Name .. " (fresh saves this publish). Turn it off before launch.")
end
local backing = if DataStoreService then DataStoreService:GetDataStore(Store.Name) else nil
local memory = {}
Store.persistent = backing ~= nil

local function clone(value)
	if type(value) ~= "table" then return value end
	local result = {}
	for key, child in pairs(value) do result[key] = clone(child) end
	return result
end

-- Wait briefly for request budget instead of letting a burst (server shutdown,
-- many joins) fail and fall into slower retry paths. Never waits forever: the
-- callers already retry and fence failed writes.
-- Slice H3 (SLICE-H-PLAN): the lowest UpdateAsync budget seen since the last minute's log (nil: none seen).
local lowWater = nil
local function noteBudget(requestType, budget)
	if requestType == Enum.DataStoreRequestType.UpdateAsync and type(budget) == "number" then
		lowWater = if lowWater == nil then budget else math.min(lowWater, budget)
	end
end
local function awaitBudget(requestType, maxWait)
	if not DataStoreService then return end
	local deadline = os.clock() + maxWait
	while os.clock() < deadline do
		local ok, budget = pcall(DataStoreService.GetRequestBudgetForRequestType, DataStoreService, requestType)
		if ok then noteBudget(requestType, budget) end
		if not ok or budget > 0 then return end
		task.wait(0.25)
	end
end
Store.awaitBudget = awaitBudget
-- Slice H3: once a minute per server (live only: Studio has no DataStore here), the UpdateAsync budget's low-water mark
-- over that minute. Pure: the line and whether it is a warning (under WarnBelow) for a low-water mark (nil: none seen).
Store.BudgetLogSeconds = 60
Store.WarnBelow = 20
function Store.budgetLine(low)
	if type(low) ~= "number" then return nil, false end
	return "[Egg Drop] DataStore UpdateAsync budget low-water " .. tostring(low) .. " in the last minute", low < Store.WarnBelow
end
if DataStoreService then
	task.spawn(function()
		while true do
			task.wait(Store.BudgetLogSeconds)
			local ok, budget = pcall(DataStoreService.GetRequestBudgetForRequestType, DataStoreService, Enum.DataStoreRequestType.UpdateAsync)
			if ok then noteBudget(Enum.DataStoreRequestType.UpdateAsync, budget) end
			local line, low = Store.budgetLine(lowWater)
			lowWater = nil
			if line then if low then warn(line) else print(line) end end
		end
	end)
end

function Store:GetAsync(key)
	if not backing then return clone(memory[key]) end
	awaitBudget(Enum.DataStoreRequestType.GetAsync, 3)
	return backing:GetAsync(key)
end

function Store:UpdateAsync(key, transform)
	if not backing then
		local result = transform(clone(memory[key]))
		if result ~= nil then memory[key] = clone(result) end
		return clone(result)
	end
	awaitBudget(Enum.DataStoreRequestType.UpdateAsync, 3)
	return backing:UpdateAsync(key, transform)
end

return Store
