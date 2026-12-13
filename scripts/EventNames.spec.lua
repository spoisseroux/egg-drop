-- Slice H2 (artifacts/audit-2026-12-13/SLICE-H-PLAN.md, architect review): Roblox keeps a capped number of custom event
-- names per experience and drops the rest silently, so the names the server can send are counted from the source and
-- pinned at Cap or fewer. EventNameScan (scripts/run_dash_server_specs.py, event_name_scan) reads src/server; this spec
-- adds what FirstSession sends on its own (driven here with every hook, round and timer) and folds every recorded name
-- through FirstSession.fold, as the module does. A new non-literal name at a send site fails here until it is handled.
-- Offline only (the scan reads the files): scripts/run_dash_server_specs.py.
return function(client, offline)
	local Scan = require(client.EventNameScan)
	local FS = offline.new.require(offline.new.server.FirstSession)
	local Onboard = offline.new.require(offline.new.shared.Onboard)
	local cases = {}
	local function test(name, run) run(); table.insert(cases, name) end
	local Cap = 70

	-- What FirstSession sends by itself: drive one session through every hook, beat, round and timer.
	local function sessionNames()
		local names, kinds, timers = {}, {}, {}
		local s = FS.new({ Name = "spec", UserId = 7, Parent = true }, { rank = 0, newSave = true }, {
			force = true, ready = function() return true end, clock = function() return 0 end, arm = function() return "order4" end,
			delay = function(_, fn) table.insert(timers, fn) end,
			log = function(_, kind, name) kinds[kind] = true; if kind == "event" then names[name] = true end end })
		for hook in pairs(FS.Steps) do s:hit(hook) end
		for hook in pairs(FS.V3Steps) do s:hit(hook) end
		for hook in pairs(FS.V3Events) do s:hit(hook) end
		for hook in pairs(FS.V4Beats) do s:beat(hook) end
		s:hit("FirstMachine", "hatch"); s:hit("FirstMachine", "quest")
		s:roundStarted(); s:roundSettled(); s:roundStarted(); s:roundSettled()
		local i = 1
		while timers[i] do timers[i](); i += 1 end
		local left = s:leftAt()
		if left then names[left] = true end
		return names, kinds
	end

	local function all()
		local set = {}
		for _, name in ipairs(Scan.direct) do set[name] = true end
		local function fold(name) set[(FS.fold(name))] = true end
		for _, name in ipairs(Scan.recorded) do fold(name) end
		for _, prefix in ipairs(Scan.prefixes) do fold(prefix .. "sample") end
		-- record(value): the client's onboarding events (Onboard.route "record" = Onboard.Events)
		for name in pairs(Onboard.Events) do fold(name) end
		-- record(name): the client-run deck's takeovers and resyncs (ClientSimHost.funnelEvents) and WelcomeLockstep's
		for _, name in ipairs({ "WelcomeSimTakeover_NoHello", "WelcomeSimFallback_Stalled", "WelcomeSimResync",
			"DeckSimTakeover_Desync", "DeckSimFallback_Idle", "DeckSimResync" }) do fold(name) end
		local own = sessionNames()
		for name in pairs(own) do set[name] = true end
		local list = {}
		for name in pairs(set) do table.insert(list, name) end
		table.sort(list)
		return list, set
	end

	test("the scan found every send site's name (no unknown non-literal name)", function()
		assert(#Scan.unknown == 0, "unknown event names at: " .. table.concat(Scan.unknown, "; "))
		local allowed = { ["EconomyAnalytics.lua:name"] = true, ["init.server.lua:name"] = true,
			["init.server.lua:record(name)"] = true, ["init.server.lua:record(value)"] = true }
		for _, site in ipairs(Scan.passthrough) do assert(allowed[site], "a new pass-through send site to review: " .. site) end
		assert(#Scan.direct > 20 and #Scan.recorded > 5, "the scan read the tree")
	end)

	test("distinct custom event names stay at " .. Cap .. " or fewer", function()
		local list = all()
		assert(#list <= Cap, #list .. " custom event names (cap " .. Cap .. "): " .. table.concat(list, ","))
		table.insert(cases, "  " .. #list .. " names")
	end)

	test("the folded families are one name each, the old name or suffix in field 1", function()
		local _, set = all()
		for name in pairs(set) do
			assert(not string.match(name, "^TeachGraduated_") and not string.match(name, "^OnbWatchdog_")
				and not string.match(name, "^PassPurchased_") and not string.match(name, "^WelcomeSim")
				and not string.match(name, "^DeckSim") and not string.match(name, "^Early_")
				and not string.match(name, "^FunnelOutOfOrder_") and not Onboard.Events[name], "unfolded: " .. name)
		end
		assert(set.Onboard and set.ClientSim and set.TeachGraduated and set.OnbWatchdog and set.PassPurchased and set.StorePrompt)
		assert(select(2, FS.fold("TeachGraduated_finished")) == "finished" and select(2, FS.fold("OnbWatchdog_course")) == "course")
		assert(select(2, FS.fold("DeckSimResync")) == "DeckSimResync" and select(2, FS.fold("TourDone")) == "TourDone")
		assert(FS.fold("FirstPet") == "FirstPet" and select(2, FS.fold("FirstPet")) == nil, "a plain name is sent as it is")
		-- EggOpened_* is kept (its three custom fields are taken)
		assert(set.EggOpened_paint and set.EggOpened_toy)
	end)

	test("the v3 onboarding funnel is stopped: no step, no Early_ or FunnelOutOfOrder_, the v4 funnel still runs", function()
		assert(FS.LegacyFunnel == false)
		local names, kinds = sessionNames()
		assert(not kinds.step, "LogOnboardingFunnelStepEvent is never called")
		assert(kinds.funnel and names.V4Beat and names.FiveMinutes, "v4 and the five-minute event still log")
		for name in pairs(names) do assert(not string.match(name, "^Early_") and not string.match(name, "^FunnelOutOfOrder_"), name) end
		assert(not names.FirstMachine and not names.SecondRound and not names.TenMinutes and not names.FirstSpend, "the v3 hooks' events stop")
	end)

	test("record() sends a folded name with its field, once per session", function()
		local log = {}
		local s = FS.new({ Name = "spec", UserId = 8 }, { rank = 0, newSave = true }, { force = true, delay = function() end,
			log = function(_, kind, name, value, fields) table.insert(log, { kind, name, value, fields }) end })
		s:record("TourDone"); s:record("TourDone"); s:record("TeachGraduated_skipped"); s:record("FirstHatch")
		local events = {}
		for _, e in ipairs(log) do if e[1] == "event" and e[2] ~= "V4Beat" then table.insert(events, e) end end
		assert(#events == 3, "once each")
		assert(events[1][2] == "Onboard" and events[1][4][1] == "TourDone")
		assert(events[2][2] == "TeachGraduated" and events[2][4][1] == "skipped")
		assert(events[3][2] == "FirstHatch" and events[3][4] == nil)
	end)

	return { passed = #cases, cases = cases }
end
