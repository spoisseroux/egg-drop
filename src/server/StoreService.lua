-- Robux store: game passes, Stars products and ProcessReceipt.
-- Prompts are always server-initiated so the paid-random-items gate and the
-- once-per-player starter pack are enforced here, not trusted to the client.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = require(ReplicatedStorage.Shared.StoreCatalog)
local Economy = require(script.Parent.EconomyAnalytics)
local Policy = require(script.Parent.PaidRandomPolicy)

-- Slice H4 (SLICE-H-PLAN): pass ownership and the paid-random policy are read again every RecheckSeconds while either
-- is unresolved (was: read once, so an outage meant 1x Stars for a 2x owner, or no packs, for the whole session).
local Store = { RecheckSeconds = 60 }
local api -- { board(player), nursery, publish(board), onGrant(board, product, stars, balance) }
local stateRemote, resultRemote, requestRemote

-- Allowed (boolean) and whether PolicyService has answered.
local function policyAllowsPacks(player)
	-- Stars buy eggs, so every Stars product makes eggs paid random items.
	-- Fail closed: if the policy can't be read, packs stay hidden (PaidRandomPolicy,
	-- one cached read shared with the restricted-egg rule).
	return not Policy.resolve(player), Policy.answered(player)
end

-- Owned (boolean) and whether the answer is known (an unconfigured pass is known: never owned).
local function ownsPass(player, pass)
	if not Catalog.configured(pass) then return false, true end
	for attempt = 1, 3 do
		local ok, owned = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.id)
		if ok then return owned == true, true end
		task.wait(attempt)
	end
	return false, false
end

-- Slice H2 (money funnel): "first" on the player's first Robux purchase we can see (no pass owned before it and no
-- Stars pack in the save's ledger before it), else "repeat". A field of RobuxPurchase and PassPurchased.
function Store.firstMarker(passes, packsBefore, except)
	for key, owned in pairs(passes or {}) do
		if owned == true and key ~= except then return "repeat" end
	end
	return if (tonumber(packsBefore) or 0) > 0 then "repeat" else "first"
end
-- Slice H4: a receipt this server has not announced yet ("Stars added" and the economy events). A grant that answers
-- AlreadyGranted (the background retry or another server committed it) is still announced once here.
-- Per server: a receipt another server already announced is announced again here (accepted as analytics noise).
local announced = {}
function Store.announce(purchaseId, reason)
	if reason ~= "AlreadyGranted" or not announced[purchaseId] then
		announced[purchaseId] = true
		return true
	end
	return false
end

function Store.snapshot(board)
	local passes, products = {}, {}
	local public = if board.nursery and board.nursery.state then api.nursery.public(board.nursery) else {}
	for _, pass in ipairs(Catalog.Passes) do
		-- batch 2 lane C: a gated pass (Hatch x3) only while Store.listed (its switch and restricted == false; owned: always)
		if Store.listed(board, pass) then
			table.insert(passes, { key = pass.key, name = pass.name, blurb = pass.blurb, price = pass.price,
				owned = board.passes[pass.key] == true, available = Catalog.configured(pass) })
		end
	end
	for _, product in ipairs(Catalog.Products) do
		local claimed = product.once and public.starterClaimed == true
		table.insert(products, { key = product.key, name = product.name, blurb = product.blurb, price = product.price,
			stars = product.stars, once = product.once == true, claimed = claimed,
			available = Catalog.configured(product) and board.packsAllowed == true and not claimed })
	end
	return { passes = passes, products = products, packsAllowed = board.packsAllowed == true, ready = board.storeReady == true }
end

function Store.publish(board)
	if board.player.Parent ~= Players then return end
	stateRemote:FireClient(board.player, Store.snapshot(board))
	board.folder:SetAttribute("StorePasses", (if board.passes.doubleStars then "2x" else "") .. (if board.passes.supporter then "+S" else ""))
	-- batch 2 lane C: Hatch x3 rides the nursery snapshot (`hatch3`); a change republishes it
	local usable = Store.hatch3(board)
	if board.hatch3Published ~= usable then
		board.hatch3Published = usable
		if api.publish and api.board(board.player) == board then pcall(api.publish, board) end
	end
end
-- Batch 2 lane C: is this pass listed for this board's player (StoreCatalog.listed: the switch, the policy, ownership)?
function Store.listed(board, pass)
	local switchOn = false
	if pass.gate == "hatch3" then switchOn = Catalog.hatch3On() end
	return Catalog.listed(pass, board.passes and board.passes[pass.key] == true, switchOn, board.packsAllowed == true and board.storeReady == true)
end
-- Batch 2 lane C: may this player use Hatch x3 (owned, not restricted; the switch never takes it from an owner)?
function Store.hatch3(board)
	return Catalog.hatch3Usable(board.passes and board.passes.hatch3 == true, board.packsAllowed == true and board.storeReady == true)
end

function Store.boost(board)
	return Catalog.boost(board.passes)
end

-- deps (specs): {owns = fn(player, pass) -> owned, known; allows = fn(player) -> allowed, known; wait = fn(s);
-- spawn = fn(fn)}.
function Store.join(board, deps)
	deps = deps or {}
	local owns, allows, wait = deps.owns or ownsPass, deps.allows or policyAllowsPacks, deps.wait or task.wait
	board.passes = board.passes or {}
	board.packsAllowed = false
	if board.hatch3Published == nil then board.hatch3Published = false end -- Code review lane C: x3 off on live must not republish once at every join
	local known = {}
	;(deps.spawn or task.spawn)(function()
		local player = board.player
		while true do
			local open = false
			for _, pass in ipairs(Catalog.Passes) do
				if not known[pass.key] then
					local owned, answered = owns(player, pass)
					-- never undo a purchase that finished meanwhile (PromptGamePassPurchaseFinished)
					if owned == true or board.passes[pass.key] == true then board.passes[pass.key] = true; known[pass.key] = true
					else board.passes[pass.key] = false; known[pass.key] = answered == true end
					if not known[pass.key] then open = true end
				end
			end
			local allowed, answered = allows(player)
			board.packsAllowed = allowed == true
			if answered ~= true then open = true end
			board.storeReady = true
			if api.board(player) ~= board or board.closing then return end
			Store.publish(board)
			if not open then return end
			wait(Store.RecheckSeconds)
			if api.board(player) ~= board or board.closing then return end
		end
	end)
end

-- Grants one product purchase. Waits briefly for the economy record to be free;
-- returns false so Roblox retries the receipt later when it can't finish.
function Store.grant(player, product, purchaseId)
	local deadline = os.clock() + 15
	while os.clock() < deadline do
		local board = api.board(player)
		if not board or board.closing then return false end
		local status = board.nursery.status
		if (status == "Ready" or status == "Retrying") and not board.nurseryBusy and not board.nursery.busy then
			board.nurseryBusy = true
			local packsBefore = Store.packCount(board)
			local ok, reason = api.nursery.grantPurchase(board.nursery, purchaseId, product.stars, product.once)
			board.nurseryBusy = false
			if api.board(player) == board then api.publish(board) end
			if ok then
				if Store.announce(purchaseId, reason) then
					local balance = api.nursery.public(board.nursery).nectar
					-- an AlreadyGranted pack was already in the ledger: count it out for the marker
					if reason == "AlreadyGranted" then packsBefore = math.max(0, Store.packCount(board) - 1) end
					Economy.source(player, product.stars, balance, "IAP", "StarsPack_" .. product.key)
					Economy.event(player, "RobuxPurchase", 1, { product.key, Store.firstMarker(board.passes, packsBefore) })
					if api.onGrant then api.onGrant(board, product, product.stars, balance) end
					resultRemote:FireClient(player, { kind = "product", key = product.key, stars = product.stars, balance = balance })
				end
				Store.publish(board)
				return true
			end
			if reason ~= "Busy" and reason ~= "Pending" and reason ~= "RevisionChanged" and reason ~= "Retrying" then
				warn("Egg Drop purchase not granted yet:", reason)
			end
		end
		task.wait(0.5)
	end
	return false
end

-- Stars packs in the save's ledger (purchases.total), 0 when unreadable.
function Store.packCount(board)
	local ok, total = pcall(function() return board.nursery.state.purchases.total end)
	return if ok and type(total) == "number" then total else 0
end

function Store.processReceipt(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local product = Catalog.ProductById[info.ProductId]
	if not player or not product then
		if not product then warn("Egg Drop receipt for unknown product", info.ProductId) end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok = Store.grant(player, product, tostring(info.PurchaseId))
	return if ok then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end

-- A client-sent key for a field: a catalogue key as it is, anything else "unknown" (no free text in analytics).
function Store.safeKey(key)
	return if type(key) == "string" and (Catalog.PassByKey[key] or Catalog.ProductByKey[key]) then key else "unknown"
end

local lastPrompt = {}
local function prompt(player, key)
	local board = api.board(player)
	if not board or board.closing or type(key) ~= "string" then return "Unavailable" end
	if os.clock() - (lastPrompt[player] or -math.huge) < 1 then return "Throttled" end
	lastPrompt[player] = os.clock()
	local pass = Catalog.PassByKey[key]
	if pass then
		if not Catalog.configured(pass) then return "NotConfigured" end
		if board.passes[pass.key] then return "Owned" end
		if pass.gate and not Store.listed(board, pass) then return if board.packsAllowed then "NotReady" else "Restricted" end -- batch 2 lane C
		MarketplaceService:PromptGamePassPurchase(player, pass.id)
		return "Prompted"
	end
	local product = Catalog.ProductByKey[key]
	if not product then return "Unknown" end
	if not Catalog.configured(product) then return "NotConfigured" end
	if not board.storeReady then return "Loading" end
	if not board.packsAllowed then return "Restricted" end
	if product.once and api.nursery.public(board.nursery).starterClaimed then return "AlreadyClaimed" end
	MarketplaceService:PromptProductPurchase(player, product.id)
	return "Prompted"
end

function Store.start(options)
	api = options
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local function remote(name)
		local existing = remotes:FindFirstChild(name)
		if existing then return existing end
		local made = Instance.new("RemoteEvent"); made.Name = name; made.Parent = remotes; return made
	end
	stateRemote, resultRemote, requestRemote = remote("StoreState"), remote("StoreResult"), remote("StoreRequest")
	requestRemote.OnServerEvent:Connect(function(player, action, key)
		if action == "open" then
			local board = api.board(player)
			if board then Store.publish(board); Economy.event(player, "StoreOpened") end
		elseif action == "prompt" then
			local status = prompt(player, key)
			-- Slice H2 (money funnel): every prompt ask and its answer: Prompted, or why not (Owned, Restricted, ...); a
			-- throttled repeat is not logged (one a second at most per player)
			if status ~= "Throttled" then Economy.event(player, "StorePrompt", 1, { Store.safeKey(key), status }) end
			if status ~= "Prompted" then resultRemote:FireClient(player, { kind = "rejected", key = key, reason = status }) end
		end
	end)
	-- Slice H2: the prompt's end (Bought or Closed). Never a grant: ProcessReceipt and the pass event below grant.
	pcall(function()
		MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, purchased)
			local player = Players:GetPlayerByUserId(userId)
			local product = Catalog.ProductById[productId]
			if player and product then Economy.event(player, "StorePrompt", 1, { product.key, if purchased then "Bought" else "Closed" }) end
		end)
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		local pass = Catalog.PassById[passId]
		local board = api.board(player)
		if pass then Economy.event(player, "StorePrompt", 1, { pass.key, if purchased then "Bought" else "Closed" }) end
		if not pass or not board or not purchased then return end
		-- Slice H2: one event name (was PassPurchased_<key>), the pass and the first-purchase marker in fields
		local marker = Store.firstMarker(board.passes, Store.packCount(board), pass.key)
		board.passes[pass.key] = true
		Economy.event(player, "PassPurchased", 1, { pass.key, marker })
		if api.onPass then api.onPass(board, pass) end
		resultRemote:FireClient(player, { kind = "pass", key = pass.key })
		Store.publish(board)
	end)
	Players.PlayerRemoving:Connect(function(player) lastPrompt[player] = nil; Policy.forget(player) end)
	MarketplaceService.ProcessReceipt = Store.processReceipt
	-- Studio-only test hook: simulate a granted receipt without real product ids.
	if game:GetService("RunService"):IsStudio() then
		local hook = Instance.new("BindableFunction")
		hook.Name = "EggDropStoreTestGrant"
		hook.OnInvoke = function(player, key, purchaseId)
			local product = Catalog.ProductByKey[key]
			if not product then return false end
			local ok = Store.grant(player, product, purchaseId)
			local board = api.board(player)
			return ok, board and api.nursery.public(board.nursery).nectar, board and board.packsAllowed
		end
		hook.Parent = game:GetService("ServerStorage")
	end
end

return Store
