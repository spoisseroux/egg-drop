-- Slice H (artifacts/audit-2026-12-13/SLICE-H-PLAN.md, the architect review table wins): save, analytics and write-load
-- hardening, isolated adapters only.
--   H1  `valid` as a named list (the same checks in the same order, so the same truth value), failingValidators (each
--       check pcall'd), the one repair before reject (deckDailyDay, never on a record a newer build stamped), the build
--       stamp, the SaveLoad event (committed repairs; InvalidData with its failing names), per-run repair state, and an
--       InvalidData load never writing (its throwaway state is never saved; renew refuses it)
--   H3  the lease timings and the budget line
--   H4  PaidRandomPolicy's re-check on a 60 s backoff; the store's pass/policy re-check; AlreadyGranted announced once
--   H5  the switch snapshot; grove pinned on
-- Offline: scripts/run_dash_server_specs.py (Studio has no fixture for these).
return function(server, offline)
	local H = require(server.HatchProgress)
	local Shared = game:GetService("ReplicatedStorage").Shared
	local cases = {}
	local function test(name, run) run(); table.insert(cases, name) end
	local function copy(v) if type(v) ~= "table" then return v end; local r = {}; for k, x in pairs(v) do r[k] = copy(x) end; return r end
	local fixtures = 0
	-- passes = 2 runs each UpdateAsync callback twice (a conflict retry): `first` changes the first run's input
	local function fixture(seed, options)
		options = options or {}
		fixtures += 1
		local db, c = {}, { now = 1700000000, serial = 0, writes = 0, prefix = "sh" .. fixtures .. "op" }
		local adapter = {
			now = function() return c.now end,
			guid = function() c.serial += 1; return c.prefix .. c.serial end,
			random = function() return .1 end, wait = function() end,
			update = function(key, transform)
				c.writes += 1
				if options.first and c.writes == 1 then transform(options.first(copy(db[key]))) end
				local value = transform(copy(db[key]))
				if value then db[key] = copy(value) end
				return copy(value)
			end,
		}
		if seed then db.player_1 = copy(seed) end
		local h = H.load(1, { rank = 1 }, adapter)
		return h, db, c, adapter
	end
	-- A real saved record (a fresh save through the real load), released so a second load can take it.
	local function saved(changes)
		local h, db = fixture()
		assert(h.status == "Ready", "fresh fixture loads")
		local seed = copy(db.player_1)
		seed.hatching.lease = { token = "", expiresAt = 0 }
		for k, v in pairs(changes or {}) do seed.hatching[k] = v end
		return seed
	end

	test("H1: valid is the old AND: the same 25 checks in the same order (module functions by identity)", function()
		local names = {}
		for i, check in ipairs(H.Validators) do names[i] = check.name end
		assert(table.concat(names, ",") == "deckDaily,version,onboardArm,paintPots,ballThemes,lifetime,playDate,coach,teachMarks,"
			.. "starterBonus,firstHello,welcomeGift,bond,stats,boosts,statEggs,names,wearables,quests,material,toy,feature,guard,"
			.. "purchases,faceplates", table.concat(names, ","))
		local byName = {}
		for _, check in ipairs(H.Validators) do byName[check.name] = check.fn end
		local function mod(name) return require(server:FindFirstChild(name) or Shared:FindFirstChild(name)) end
		assert(byName.paintPots == mod("PaintPotState").valid and byName.purchases == mod("PurchaseState").valid
			and byName.guard == mod("HatchGuard").valid and byName.faceplates == mod("FaceplateState").valid
			and byName.material == mod("MaterialState").valid and byName.toy == mod("ToyState").valid
			and byName.feature == mod("FeatureState").valid and byName.onboardArm == require(Shared.Onboard).armValid)
	end)

	test("H1: on fixtures, valid agrees with failingValidators (and a broken record names every problem)", function()
		local base = saved().hatching
		local variants = {
			{ "clean", {} }, { "deckDaily", { deckDailyDay = 5 } }, { "purchases", { purchases = "x" } },
			{ "version", { nectar = -1 } }, { "onboardArm", { onboardArm = "order9" } }, { "coach", { coachMask = "x" } },
			{ "bond", { bond = 7 } }, { "names", { names = 3 } },
		}
		for _, v in ipairs(variants) do
			local s = copy(base)
			for k, x in pairs(v[2]) do s[k] = x end
			local failing = H.failingValidators(s)
			assert(H.valid(s) == (#failing == 0), v[1] .. ": valid and failingValidators agree")
			if v[1] == "clean" then assert(#failing == 0) else assert(table.find(failing, v[1]), v[1] .. " named: " .. table.concat(failing, ",")) end
		end
		local s = copy(base); s.deckDailyDay = 5; s.purchases = "x"
		local two = H.failingValidators(s)
		assert(table.find(two, "deckDaily") and table.find(two, "purchases"), "both named")
		local none = H.failingValidators(nil)
		assert(table.find(none, "version") and table.find(none, "deckDaily") and #none > 20, "a nil record: the checks that throw count as failing")
	end)

	test("H1: a malformed deckDailyDay is repaired at load; Stars, purchases and the rest are kept; one SaveLoad", function()
		local seed = saved({ deckDailyDay = { "bad" }, nectar = 77, purchases = { ids = { "r1" }, total = 1 } })
		local h, db = fixture(seed)
		assert(h.status == "Ready", "repaired, not InvalidData: " .. tostring(h.status))
		assert(h.state.deckDailyDay == nil and h.state.nectar == 77 and h.state.purchases.total == 1 and h.state.purchases.ids[1] == "r1")
		assert(db.player_1.hatching.deckDailyDay == nil and db.player_1.hatching.nectar == 77, "the repair is in the write")
		local name, value, fields = H.saveLoadEvent(h)
		assert(name == "SaveLoad" and value == 1 and fields[1] == "repaired" and fields[2] == "deckDaily" and fields[3] == tostring(H.Build))
		local clean = fixture(saved())
		assert(clean.status == "Ready" and H.saveLoadEvent(clean) == nil, "a clean load logs nothing")
	end)

	test("H1: a core failure stays InvalidData: nothing written, the throwaway state never saved, renew refuses", function()
		local seed = saved({ nectar = 55, purchases = "broken" })
		local h, db, c = fixture(seed)
		assert(h.status == "InvalidData")
		local writes = c.writes
		assert(db.player_1.hatching.purchases == "broken" and db.player_1.hatching.nectar == 55, "the record is untouched")
		assert(h.state.nectar == 0, "the throwaway state")
		local ok, why = H.renew(h)
		assert(not ok and why == "InvalidData" and c.writes == writes, "no lease write over the real record")
		local name, _, fields = H.saveLoadEvent(h)
		assert(name == "SaveLoad" and fields[1] == "invalid" and string.find(fields[2], "purchases", 1, true))
		assert(H.InvalidRetrySeconds >= 120 and H.RetrySeconds <= 20, "retried slowly, apart from the quick retries")
	end)

	test("H1: a record stamped by a newer build is never repaired (InvalidData, untouched)", function()
		local seed = saved({ deckDailyDay = 12, build = H.Build + 1 })
		local h, db = fixture(seed)
		assert(h.status == "InvalidData" and db.player_1.hatching.deckDailyDay == 12 and db.player_1.hatching.build == H.Build + 1)
		local _, _, fields = H.saveLoadEvent(h)
		assert(fields[1] == "invalid" and fields[2] == "deckDaily")
		local bad = saved({ deckDailyDay = 12, build = "x" })
		assert(H.stampOf(bad.hatching) == math.huge, "a malformed stamp reads as newer")
		assert(fixture(bad).status == "InvalidData")
	end)

	local function same(a, b)
		if type(a) ~= "table" or type(b) ~= "table" then return a == b end
		for k, v in pairs(a) do if not same(v, b[k]) then return false end end
		for k in pairs(b) do if a[k] == nil then return false end end
		return true
	end
	test("H1 (code review): a newer build's record gets no load repair at all: valid loads as written, else InvalidData", function()
		-- an older (or unstamped) record: the coach mask is repaired as before
		local old, oldDb = fixture(saved({ coachMask = "x" }))
		assert(old.status == "Ready" and oldDb.player_1.hatching.coachMask ~= "x", "an older record is still repaired")
		-- a newer one: the same repair is undone, the record fails as written, nothing is written
		local seed = saved({ coachMask = "x", nectar = 31, build = H.Build + 1 })
		local h, db, c = fixture(seed)
		assert(h.status == "InvalidData" and same(db.player_1, seed) and c.writes == 1, "untouched")
		local _, _, fields = H.saveLoadEvent(h)
		assert(fields[1] == "invalid" and string.find(fields[2], "coach", 1, true))
		-- a valid newer record loads with every field as written (only the lease, epoch and revision move)
		local good = saved({ nectar = 44, build = H.Build + 2 })
		local g, gDb = fixture(good)
		assert(g.status == "Ready" and H.saveLoadEvent(g) == nil, tostring(g.status))
		local after = copy(gDb.player_1.hatching)
		for _, k in ipairs({ "lease", "epoch", "revision" }) do after[k] = nil; good.hatching[k] = nil end
		assert(same(after, good.hatching), "no field repaired, added or dropped")
		assert(gDb.player_1.hatching.build == H.Build + 2, "the newer stamp is kept")
	end)

	test("H1: the repair list resets on every run of the acquire callback", function()
		-- the first run sees a malformed day (and repairs it), the committed run a clean record: no SaveLoad
		local h = fixture(saved(), { first = function(record) record.hatching.deckDailyDay = 9; return record end })
		assert(h.status == "Ready" and H.saveLoadEvent(h) == nil, "only the committed run's repairs count")
	end)

	test("H1: every hatching write carries the build stamp; a newer stamp is kept", function()
		local h, db = fixture()
		assert(db.player_1.hatching.build == H.Build, "acquire stamps")
		db.player_1.hatching.build = H.Build + 3
		assert(H.renew(h) and db.player_1.hatching.build == H.Build + 3, "never lowered")
		db.player_1.hatching.build = nil
		assert(H.renew(h) and db.player_1.hatching.build == H.Build, "the lease write stamps")
		local h2, db2 = fixture(saved({ build = 1 }))
		assert(h2.status == "Ready" and db2.player_1.hatching.build == H.Build, "an older stamp is raised")
	end)

	test("H3: lease 150 s renewed every 45 s; quick load retries stay 20 s; the budget line", function()
		assert(H.LeaseSeconds == 150 and H.RenewSeconds == 45 and H.RetrySeconds == 20)
		assert(H.LeaseSeconds >= 3 * H.RenewSeconds, "two missed renews still hold the lease")
		local Store = require(server.ProgressStore)
		assert(Store.budgetLine(nil) == nil, "nothing seen: no line")
		local line, low = Store.budgetLine(55)
		assert(string.find(line, "55", 1, true) and low == false)
		line, low = Store.budgetLine(19)
		assert(low == true and Store.WarnBelow == 20 and Store.BudgetLogSeconds == 60)
	end)

	test("H4: the policy is read again every 60 s until PolicyService answers, then stops", function()
		local Policy = require(server.PaidRandomPolicy)
		local player = { UserId = 9001, Parent = true }
		local calls, waits, results = 0, {}, {}
		Policy.forget(player)
		Policy.resolveAsync(player, function(restricted) table.insert(results, restricted) end, {
			spawn = function(fn) fn() end, wait = function(s) table.insert(waits, s) end,
			get = function() calls += 1; if calls <= 6 then error("PolicyService down") end; return { ArePaidRandomItemsRestricted = false } end })
		assert(#results == 3 and results[1] == true and results[2] == true and results[3] == false, "fail closed, then the answer")
		local backoffs = 0
		for _, s in ipairs(waits) do if s == Policy.RecheckSeconds then backoffs += 1 end end
		assert(Policy.RecheckSeconds == 60 and backoffs == 2, "two 60 s backoffs")
		assert(Policy.answered(player) and Policy.cached(player) == false)
		-- the caller's board is gone: one read, no re-check
		local other = { UserId = 9002, Parent = true }
		local n = 0
		Policy.resolveAsync(other, function() n += 1; return false end, { spawn = function(fn) fn() end, wait = function() end,
			get = function() error("down") end })
		assert(n == 1 and not Policy.answered(other))
		Policy.forget(player); Policy.forget(other)
	end)

	-- The store, started on a stand-in Remotes folder (Players.PlayerRemoving is the mocks' signal).
	local Players = game:GetService("Players")
	Players.PlayerRemoving = Players.PlayerRemoving or offline.signal()
	local replicated = game:GetService("ReplicatedStorage")
	if not replicated:FindFirstChild("Remotes") then local f = offline.Instance.new("Folder"); f.Name = "Remotes"; f.Parent = replicated end
	local Store = require(server.StoreService)
	local Catalog = require(Shared.StoreCatalog)
	local Economy = require(server.EconomyAnalytics)
	local boards, granted = {}, {}
	Store.start({ board = function(player) return boards[player] end, publish = function() end,
		nursery = { public = function(handle) return { nectar = handle.state.nectar, starterClaimed = false } end,
			grantPurchase = function(handle, purchaseId, stars) return true, granted[purchaseId] or "Saved" end } })
	local function board(id)
		local player = { UserId = id, Parent = Players, Name = "p" .. id }
		local folder = offline.Instance.new("Folder")
		local b = { player = player, folder = folder, passes = {}, nursery = { status = "Ready", state = { nectar = 10, purchases = { ids = {}, total = 0 } } } }
		boards[player] = b
		return b
	end

	test("H4: pass ownership and the policy are re-checked on the backoff while unresolved", function()
		local b = board(501)
		local pass = Catalog.Passes[1]
		local rounds, waits = 0, {}
		Store.join(b, { spawn = function(fn) fn() end, wait = function(s) table.insert(waits, s) end,
			owns = function(_, p) if p.key ~= pass.key then return false, true end; rounds += 1; if rounds < 3 then return false, false end; return true, true end,
			allows = function() return rounds >= 2, rounds >= 2 end })
		assert(b.passes[pass.key] == true and b.packsAllowed == true and b.storeReady == true)
		assert(#waits == 2 and waits[1] == Store.RecheckSeconds and Store.RecheckSeconds == 60)
		-- a purchase that finished meanwhile is never undone by a late "not owned"
		local b2 = board(502)
		b2.passes[pass.key] = true
		Store.join(b2, { spawn = function(fn) fn() end, wait = function() end, owns = function() return false, true end, allows = function() return false, true end })
		assert(b2.passes[pass.key] == true)
	end)

	test("H4: AlreadyGranted for a receipt this server never announced still sends Stars added and the events, once", function()
		local events = {}
		local event, source = Economy.event, Economy.source
		Economy.event = function(_, name, _, fields) table.insert(events, { name, fields }) end
		Economy.source = function() table.insert(events, { "source" }) end
		local b = board(503)
		local product = Catalog.Products[1]
		local result = replicated.Remotes.StoreResult
		local function stars() local n = 0; for _, s in ipairs(result.sent) do if s.packet.kind == "product" then n += 1 end end; return n end
		local ok, problem = pcall(function()
			assert(Store.grant(b.player, product, "h4-a") == true and stars() == 1, "Stars added")
			local first = #events
			assert(first == 2 and events[2][1] == "RobuxPurchase" and events[2][2][1] == product.key, "a fresh grant announces")
			granted["h4-a"] = "AlreadyGranted"
			assert(Store.grant(b.player, product, "h4-a") == true and #events == first and stars() == 1, "a replay this server announced: nothing again")
			granted["h4-b"] = "AlreadyGranted"
			b.nursery.state.purchases.total = 1
			assert(Store.grant(b.player, product, "h4-b") == true and #events == first + 2 and stars() == 2, "committed elsewhere: announced here once")
			assert(events[#events][2][2] == "first", "the ledger's only pack is this one: the first purchase")
			assert(Store.grant(b.player, product, "h4-b") == true and #events == first + 2)
		end)
		Economy.event, Economy.source = event, source
		assert(ok, problem)
	end)

	test("H2: the first-purchase marker and safe keys", function()
		assert(Store.firstMarker({}, 0) == "first" and Store.firstMarker({ doubleStars = true }, 0) == "repeat")
		assert(Store.firstMarker({ doubleStars = true }, 0, "doubleStars") == "first", "the pass being bought does not count")
		assert(Store.firstMarker({ doubleStars = false }, 2) == "repeat")
		assert(Store.safeKey(Catalog.Passes[1].key) == Catalog.Passes[1].key and Store.safeKey("<script>") == "unknown" and Store.safeKey(5) == "unknown")
	end)

	test("H5: the switch snapshot counts every group without an error; grove pinned on", function()
		local Snapshot = require(server.SwitchSnapshot)
		local row = Snapshot.count("T", { "a", "b", "c" }, function(f) if f == "c" then error("x") end; return f == "a" end)
		assert(row.on == 1 and row.off == 1 and row.err == 1)
		assert(Snapshot.line({ row }) == "[Egg Drop] switches: T 1 on/1 off/1 err")
		local rows = Snapshot.rows()
		local seen = {}
		for _, r in ipairs(rows) do seen[r.name] = r; assert(r.err == 0, r.name .. " has a throwing check") end
		for _, name in ipairs({ "Flags", "Alive", "Onboard", "Rack", "Feel", "Dash", "Things", "Levels" }) do assert(seen[name], name) end
		local Flags = require(Shared.FeatureFlags)
		local n = 0
		for _, v in pairs(Flags) do if type(v) == "boolean" then n += 1 end end
		assert(seen.Flags.on + seen.Flags.off == n)
		local Alive = require(Shared.Alive)
		assert(Alive.Defaults.grove == true and Alive.resolve("grove", nil, nil, true) == true and Alive.resolve("grove", false, nil, true) == false)
	end)

	return { passed = #cases, cases = cases }
end
