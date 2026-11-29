-- Beta 54 deck lag fix (artifacts/qa-2026-11-29-beta54/DECK-LAG-PLAN.md): the Welcome round on the client sim, offline
-- (scripts/run_dash_server_specs.py). First the plan's main risk: WelcomeSeed.Opener (found on BoardSimulation) must
-- chain on every aim of the shared sim's 400-step grid (BoardSim / BoardRoundSim's Welcome mode), on Springy and
-- Gentle, dropped at once and after 10 s at rest. Then the Welcome host's rules (cyclic queue, no budget, no end, the
-- refresh in ticks, the combos), its determinism (replay, snapshot, the lockstep state and hash), field rounds byte for
-- byte as the live build's, the switch (missing = off), the server's Welcome clocks (WelcomeLockstep: the 240 s
-- failsafe on server time, the demo), and whole Welcome rounds through the real client path (ClientRoundDriver +
-- ClientBoardMirror) against the real lockstep (ClientSimHost) over DeckNetSim links at 0 / 80 / 150 / 300 ms with
-- jitter and 2% loss: combos equal on both sides, the grant at 3, the demo, the no-hello fallback board, a forced
-- desync that still grants, the refresh.
return function(server, offline)
	local cases = {}
	local function test(name, run) local extra = run(); table.insert(cases, name .. (if extra then " (" .. extra .. ")" else "")) end
	local Shared = game:GetService("ReplicatedStorage").Shared
	local Config = require(Shared.BoardConfig)
	local Sim = require(Shared.BoardSim)
	local RoundSim = require(Shared.BoardRoundSim)
	local L = require(Shared.BoardLockstep)
	local Objectives = require(Shared.FieldObjectives)
	local Seed = require(server.WelcomeSeed)
	local DT = 1 / 60

	local function newHost(preset, serial)
		local host = assert(RoundSim.new(RoundSim.welcomeSpec(preset, serial or 0, Seed.Opener)))
		return host
	end
	local n = 0
	local function input(host, kind, extra)
		n += 1
		local item = { n = n, tick = host.board.tick, kind = kind }
		for k, v in pairs(extra or {}) do item[k] = v end
		return RoundSim.apply(host, item)
	end
	local function stepFor(host, ticks, onMerge)
		for _ = 1, ticks do
			local events = RoundSim.step(host)
			if events and onMerge then for _, m in ipairs(events.merges) do onMerge(m) end end
		end
	end

	-- ── 1. The opener on the shared sim (the plan's main risk) ──
	local openerReport = {}
	test("the opener chains on every aim of the 400-step grid (Springy and Gentle, dropped at once and after 10 s)", function()
		for _, preset in ipairs({ "Springy", "Gentle" }) do
			for _, rest in ipairs({ 120, 1200 }) do
				local chains, misses, top, drift, hist, doubles = 0, 0, 0, 0, {}, 0
				for index = 0, Sim.AimSteps do
					n = 0
					local host = newHost(preset)
					local selfMerges = 0
					stepFor(host, rest, function() selfMerges += 1 end)
					assert(selfMerges == 0, preset .. ": the opener merges by itself")
					for k, egg in ipairs(host.board.eggs) do
						local s = Seed.Opener[k]
						local d = math.sqrt((egg.x - s.x) ^ 2 + (egg.y - s.y) ^ 2)
						if d > drift then drift = d end
					end
					assert(input(host, "drop", { aim = index }), preset .. ": the opening drop refused at aim " .. index)
					local count = 0
					stepFor(host, 600, function(m) count += 1; if m.tier > top then top = m.tier end end)
					hist[count] = (hist[count] or 0) + 1
					if count >= 3 then chains += 1 elseif count == 0 then misses += 1 end
					-- One combo per chain, as today's loop: a merge after the 1.25 s chain window starts another chain.
					assert(host.welcomeCombos >= 1 and host.welcomeCombos <= 2, preset .. ": the opening's combos at aim " .. index)
					if host.welcomeCombos == 2 then doubles += 1 end
				end
				local aims = Sim.AimSteps + 1
				assert(misses == 0, preset .. " rest " .. rest .. ": " .. misses .. " aims merge nothing")
				assert(chains / aims >= 0.95, preset .. " rest " .. rest .. ": a chain of 3 on " .. chains .. "/" .. aims)
				assert(top < 5, preset .. ": the opener reaches tier " .. top .. " (Trials)")
				assert(drift < 0.05, preset .. ": the opener moves " .. drift .. " studs at rest")
				local shape = {}
				for count, times in pairs(hist) do table.insert(shape, count .. " merges x" .. times) end
				table.sort(shape)
				table.insert(openerReport, string.format("%s rest %d ticks: 3+ chain %d/%d, misses 0, top tier %d, drift %.4f, 2 combos at %d aims [%s]",
					preset, rest, chains, aims, top, drift, doubles, table.concat(shape, ", ")))
			end
		end
		return table.concat(openerReport, "; ")
	end)

	-- ── 2. The spec ──
	test("welcomeSpec: valid; mode, goals and starter y checked; a field spec as before", function()
		local spec = RoundSim.welcomeSpec("Springy", 40, Seed.Opener)
		assert(RoundSim.validSpec(spec) == true)
		assert(spec.mode == "welcome" and #spec.descriptor.goals == 0 and spec.itemsOn == false and spec.contactGate == true)
		assert(spec.queue[1] == 1 and #spec.queue == #Config.Queue and spec.starter[1].y == Seed.Opener[1].y)
		local bad = table.clone(spec); bad.mode = "other"
		assert(RoundSim.validSpec(bad) == nil)
		local field = RoundSim.fieldSpec("Springy", 0, Objectives.create("bank_pair", 4242, "medium"), "medium", true)
		assert(RoundSim.validSpec(field) == true and field.mode == nil)
		local noGoals = RoundSim.fieldSpec("Springy", 0, Objectives.create("bank_pair", 4242, "medium"), "medium", true)
		noGoals.descriptor.goals = {}
		assert(RoundSim.validSpec(noGoals) == nil, "a field still needs a goal")
		local high = RoundSim.welcomeSpec("Springy", 0, Seed.Opener)
		high.starter[1] = { x = 0, y = 99, tier = 1 }
		assert(RoundSim.validSpec(high) == nil, "a starter y off the board")
		local host = newHost("Springy", 40)
		assert(#host.board.eggs == #Seed.Opener and host.board.serial == 40 + #Seed.Opener)
		for k, egg in ipairs(host.board.eggs) do assert(egg.x == Seed.Opener[k].x and egg.y == Seed.Opener[k].y and egg.tier == Seed.Opener[k].tier) end
		local fieldHost = assert(RoundSim.new(field))
		assert(fieldHost.welcome == nil and fieldHost.welcomeCombos == nil, "a field host has no Welcome keys")
	end)

	-- ── 3. The Welcome rules ──
	test("three combos (one per chain), capped; the opening ends at the first merge; no budget; never ends", function()
		n = 0
		local host = newHost("Springy")
		assert(input(host, "drop", { aim = 200 }))
		stepFor(host, 600)
		assert(host.welcomeCombos == 1 and host.merges >= 3, "the opener's chain")
		assert(host.welcomeOpening == false and host.board.contactGate == false)
		for index, tier in ipairs(Config.Queue) do assert(host.board.queue[index] == tier, "today's queue after the opening") end
		local random, drops, topCombos = Random.new(31), 1, 1
		for _ = 1, 400 do
			local ok = input(host, "drop", { aim = random:NextInteger(0, Sim.AimSteps) })
			if ok then drops += 1 end
			stepFor(host, 60)
			topCombos = math.max(topCombos, host.welcomeCombos)
			if drops > 30 and host.welcomeCombos >= RoundSim.WelcomeCombos then break end
		end
		assert(host.welcomeCombos == RoundSim.WelcomeCombos, "three combos: " .. host.welcomeCombos)
		assert(drops > #host.board.queue * 2, "drops pass the queue length (cyclic, no budget): " .. drops)
		stepFor(host, 240)
		assert(host.welcomeCombos == RoundSim.WelcomeCombos, "capped")
		assert(not host.over and host.phase == "Playing" and RoundSim.finish(host) == false and not host.over, "no end")
		return string.format("%d drops, %d merges, peak chain %d, %d refreshes", host.board.drops, host.merges, host.peakChain, host.welcomeRefreshes)
	end)

	test("the refresh: a full tray, or a ball in the spawn space once the drop has settled; tick, drops, score, combos stay", function()
		n = 0
		local host = newHost("Springy")
		assert(input(host, "drop", { aim = 200 }))
		stepFor(host, 600)
		local board = host.board
		local tick, drops, score, combos, serial = board.tick, board.drops, host.score, host.welcomeCombos, board.serial
		-- 32 balls (a full tray): the next step puts the opener back.
		for _ = #board.eggs + 1, Config.MaxEggs do
			table.insert(board.eggs, { id = 0, tier = 5, radius = Config.Tiers[5].radius, x = 0, y = 2, vx = 0, vy = 0, hasContact = true, magnetTicks = 0, bornTick = 0, enteredTray = true })
		end
		stepFor(host, 1)
		assert(#board.eggs == #Seed.Opener and host.welcomeRefreshes == 1, "refreshed: " .. #board.eggs)
		assert(board.tick == tick + 1 and board.drops == drops and host.score == score and host.welcomeCombos == combos)
		assert(board.serial == serial + #Seed.Opener and board.eggs[1].id == serial + 1, "ids go on from the serial")
		assert(host.welcomeOpening == true and board.contactGate == true and Sim.nextTier(board) == 1, "the opening again, next ball tier 1")
		-- A ball resting in the spawn space (no drop falling): refreshed; while a drop is still falling: not yet.
		table.insert(board.eggs, { id = 999, tier = 1, radius = Config.Tiers[1].radius, x = 0, y = Config.SpawnY, vx = 0, vy = 0, hasContact = true, magnetTicks = 0, bornTick = board.tick, enteredTray = true })
		board.fallingId, board.dropTicks = 999, 0
		stepFor(host, 1)
		assert(host.welcomeRefreshes == 1, "a falling drop is given 1.8 s")
		board.dropTicks = RoundSim.WelcomeSettleTicks
		for _, egg in ipairs(board.eggs) do if egg.id == 999 then egg.y, egg.vy = Config.SpawnY, 0 end end
		stepFor(host, 1)
		assert(host.welcomeRefreshes == 2, "the spawn space blocked: refreshed")
		assert(input(host, "drop", { aim = 200 }), "refreshed board is playable")
	end)

	-- ── 4. Determinism ──
	local function welcomeLog(seed, count)
		local random, out, tick = Random.new(seed), {}, 0
		for k = 1, count do
			tick += random:NextInteger(20, 140)
			table.insert(out, { n = k, tick = tick, kind = "drop", aim = random:NextInteger(0, Sim.AimSteps) })
			if k == 12 then table.insert(out, { n = k + 1000, tick = tick + 5, kind = "pause" }); table.insert(out, { n = k + 1001, tick = tick + 5, kind = "resume" }) end
		end
		table.sort(out, function(a, b) return a.n < b.n end)
		return out
	end
	test("replays: the same log twice gives the same hashes; snapshot / restore and the lockstep state round trip", function()
		local spec = RoundSim.welcomeSpec("Springy", 0, Seed.Opener)
		local log = welcomeLog(77, 60)
		local a = assert(RoundSim.replay(spec, log, { endTick = 9000 }))
		local b = assert(RoundSim.replay(RoundSim.welcomeSpec("Springy", 0, Seed.Opener), log, { endTick = 9000 }))
		assert(a.final == b.final and #a.hashes == #b.hashes)
		for k, h in ipairs(a.hashes) do assert(b.hashes[k] == h, "hash " .. k) end
		-- Stop half way, snapshot (and through the wire state), continue: the same end.
		local mid = assert(RoundSim.replay(spec, log, { endTick = 4000 }))
		local copyHost = RoundSim.restore(RoundSim.snapshot(mid.host))
		local data = assert(L.encodeState(mid.host, #mid.host.board.queue))
		local wired = assert(L.decodeState(data))
		assert(L.hash(wired) == L.hash(mid.host) and RoundSim.hash(copyHost) == RoundSim.hash(mid.host))
		local function finish(host)
			for _, item in ipairs(log) do
				while host.board.tick < item.tick do RoundSim.step(host) end
				if item.tick >= 4000 then RoundSim.apply(host, item) end
			end
			while host.board.tick < 9000 do RoundSim.step(host) end
			return RoundSim.hash(host)
		end
		local rest = {}
		for _, item in ipairs(log) do if item.tick >= 4000 then table.insert(rest, item) end end
		assert(finish(copyHost) == a.final and finish(wired) == a.final, "a restored host plays on to the same end")
		-- The hash sees the Welcome state.
		local h1 = RoundSim.hash(mid.host)
		mid.host.welcomeCombos += 1
		assert(RoundSim.hash(mid.host) ~= h1)
		return string.format("%d accepted, %d refused, %d merges", a.accepted, a.refused, #a.merges)
	end)

	test("field rounds are byte for byte the live build's (hashes, merges, results) on three heats", function()
		local liveTree = offline.live
		local LiveRound = liveTree.require(liveTree.shared.BoardRoundSim)
		local LiveObjectives = liveTree.require(liveTree.shared.FieldObjectives)
		local setups = {
			{ seed = 1101, template = "bank_pair", field = 4242, heat = "medium", preset = "Springy" },
			{ seed = 2202, template = "lantern_chain", field = 777, heat = "hard", preset = "Gentle" },
			{ seed = 3303, template = "creek_crossing", field = 90001, heat = "easy", preset = "Springy" },
		}
		local compared = 0
		for _, setup in ipairs(setups) do
			local random, log, tick = Random.new(setup.seed), {}, 0
			for k = 1, 24 do
				tick += random:NextInteger(31, 160)
				table.insert(log, { n = k, tick = tick, kind = "drop", aim = random:NextInteger(0, Sim.AimSteps) })
			end
			local newSpec = RoundSim.fieldSpec(setup.preset, 0, Objectives.create(setup.template, setup.field, setup.heat), setup.heat, true)
			local liveSpec = LiveRound.fieldSpec(setup.preset, 0, LiveObjectives.create(setup.template, setup.field, setup.heat), setup.heat, true)
			local a = assert(RoundSim.replay(newSpec, log))
			local b = assert(LiveRound.replay(liveSpec, log))
			assert(a.final == b.final and #a.hashes == #b.hashes, setup.template .. ": the end hash differs from the live build's")
			for k, h in ipairs(a.hashes) do assert(b.hashes[k] == h, setup.template .. ": hash " .. k) end
			for _, key in ipairs({ "success", "reward", "score", "peakChain", "drops", "merges", "goalsMet", "overTick" }) do
				assert(a.result[key] == b.result[key], setup.template .. ": result " .. key)
			end
			compared += #a.hashes
		end
		return compared .. " checkpoint hashes equal"
	end)

	-- ── 5. The switch ──
	test("the switch: ceiling on in this build; config missing, malformed or false = off; true and testers; Studio attribute wins", function()
		local Switch = require(server.WelcomeSimConfig)
		assert(Switch.ceiling() == true and Switch.ceiling({ WelcomeClientSim = false }) == false)
		assert(Switch.resolve(nil, nil, true) == false and Switch.resolve("yes", nil, true) == false and Switch.resolve(false, nil, true) == false)
		assert(Switch.resolve(true, nil, true) == true and Switch.resolve("testers", nil, true) == "testers")
		assert(Switch.resolve(true, nil, false) == false, "the ceiling")
		-- beta 54: a missing key is on on the beta place only; a set key (false too) still wins there
		assert(Switch.resolve(nil, nil, true, true) == true and Switch.resolve(false, nil, true, true) == false, "the beta default")
		assert(Switch.resolve(nil, nil, false, true) == false and Switch.resolve(nil, false, true, true) == false, "ceiling and override still win")
		assert(Switch.resolve(true, false, true) == false and Switch.resolve(nil, true, true) == true, "an owner override wins")
		assert(Switch.parse("/welcomesim on").value == true and Switch.parse("/WelcomeSim  off ").value == false)
		assert(Switch.parse("/welcomesim testers").value == "testers" and Switch.parse("/welcomesim clear").value == nil)
		assert(Switch.parse("/welcomesim maybe") == nil and Switch.parse("/rack on") == nil)
		local asked = 0
		local function owner() asked += 1; return true end
		assert(Switch.decide(false, nil, owner) == false and Switch.decide(true, nil, owner) == true and asked == 0)
		assert(Switch.decide("testers", nil, owner) == true and asked == 1)
		assert(Switch.decide("testers", nil, function() return false end) == false)
		assert(Switch.decide(true, false, owner) == false and Switch.decide(false, true, owner) == true, "Studio attribute")
		-- Before the config has loaded the server's own value is off.
		assert(Switch.on({ UserId = 1 }) == false, "off until loaded")
		Switch.setSwitch(true)
		assert(Switch.on({ UserId = 1 }) == true)
		Switch.setSwitch("nonsense")
		assert(Switch.on({ UserId = 1 }) == false)
	end)

	-- ── 6. The server's Welcome clocks (WelcomeLockstep) ──
	test("server clocks: Skip at 120 s and the failsafe Bear at 240 s on server time with a stalled client; the demo", function()
		local Lock = require(server.WelcomeLockstep)
		local WelcomeState = require(server.WelcomeState)
		local folder = offline.Instance.new("Folder")
		local board = { welcome = WelcomeState.new(3), folder = folder, lockstep = { serverRun = false } }
		board.welcome.combo, board.welcome.combos = 3, 0
		local t, grants, records, inputs = 0, {}, {}, {}
		local deps = { live = function() return true end, active = function() return false end, hasPet = function() return false end,
			owed = function() return false end, grant = function() table.insert(grants, t) end,
			record = function(name) table.insert(records, name) end, serverInput = function(kind, value) table.insert(inputs, { kind, value }) end,
			now = function() return t end, demoAim = Seed.DemoAim }
		local skipAt
		while t < 255 do
			t += DT
			Lock.step(board, DT, deps)
			if not skipAt and board.welcome:canSkip(3) then skipAt = t end
		end
		assert(skipAt and math.abs(skipAt - 120) < 0.05, "Skip at " .. tostring(skipAt))
		assert(#grants >= 1 and math.abs(grants[1] - 240) < 0.05 and table.find(records, "OnbFailsafeBear"), "the Bear at " .. tostring(grants[1]))
		assert(#grants == 2 and grants[2] - grants[1] >= Lock.FailsafeRetrySeconds - 0.05, "a refused grant is retried every 10 s")
		assert(folder:GetAttribute(Lock.DemoAttribute) == nil, "no demo while the window is not active")
		-- The demo: active and idle 25 s with no drop: due (the aim); a player's drop is not the demo.
		local active = WelcomeState.new(4)
		local b2 = { welcome = active, folder = offline.Instance.new("Folder"), lockstep = { serverRun = false } }
		deps.active = function() return true end
		t = 0
		while t < 24.9 do t += DT; Lock.step(b2, DT, deps) end
		assert(b2.folder:GetAttribute(Lock.DemoAttribute) == nil, "not due before 25 s")
		while t < 25.2 do t += DT; Lock.step(b2, DT, deps) end
		assert(b2.folder:GetAttribute(Lock.DemoAttribute) == Seed.DemoAim, "due at 25 s")
		assert(Lock.dropped(b2, function(name) table.insert(records, name) end) == true and active.demoUsed and active.drops == 1)
		assert(b2.folder:GetAttribute(Lock.DemoAttribute) == nil and table.find(records, "OnbIdleDemo"))
		assert(Lock.dropped(b2, function() end) == false and active.drops == 2, "the next drop is the player's")
		-- After a desync fallback the server queues the demo itself, once.
		local b3 = { welcome = WelcomeState.new(5), folder = offline.Instance.new("Folder"), lockstep = { serverRun = true, host = { board = { drops = 0 } } } }
		t = 0
		while t < 26 do t += DT; Lock.step(b3, DT, deps) end
		b3.lockstep.host.board.drops = 1 -- it landed
		while t < 32 do t += DT; Lock.step(b3, DT, deps) end
		assert(#inputs == 1 and inputs[1][1] == "drop" and inputs[1][2] == Seed.DemoAim and b3.folder:GetAttribute(Lock.DemoAttribute) == nil)
		-- Beta 54 review: a demo the host refused (no new drop after DemoRetry s) is cleared and tried again.
		local b4 = { welcome = WelcomeState.new(6), folder = offline.Instance.new("Folder"), lockstep = { serverRun = true, host = { board = { drops = 0 } } } }
		t = 0
		while t < 25.5 + Lock.DemoRetry do t += DT; Lock.step(b4, DT, deps) end
		assert(#inputs == 3, "queued at 25 s, refused, queued again after " .. Lock.DemoRetry .. " s: " .. #inputs)
		table.remove(inputs);table.remove(inputs)
		-- Combos from the server's lockstep copy.
		local granted = 0
		assert(Lock.merged(board, { welcomeCombos = 2 }, false, function() granted += 1 end) and board.welcome.combos == 2 and folder:GetAttribute("WelcomeCombos") == 2)
		assert(granted == 0)
		Lock.merged(board, { welcomeCombos = 3 }, false, function() granted += 1 end)
		assert(granted == 1 and folder:GetAttribute("WelcomeCombos") == 3)
		assert(Lock.merged(board, { welcomeCombos = 3 }, true, function() granted += 1 end) == false, "nothing once the Bear is owned")
	end)

	-- ── 7. Whole Welcome rounds through the client path over simulated links ──
	local function deepCopy(value)
		if type(value) ~= "table" then return value end
		local out = {}
		for k, v in pairs(value) do out[k] = deepCopy(v) end
		return out
	end
	local function count(map)
		local total = 0
		for _, v in pairs(map or {}) do total += v end
		return total
	end
	local function fmt(map)
		local parts = {}
		for k, v in pairs(map or {}) do table.insert(parts, k .. "=" .. tostring(v)) end
		table.sort(parts)
		return "{" .. table.concat(parts, ",") .. "}"
	end

	-- options: seconds, taps (bool), seed, linkSeed, perturb {at, dx}, perturbEvery {from, dx}, loadSeconds, roomUntil,
	-- active (the window, default true).
	local function play(net, options)
		options = options or {}
		local tree = offline.fresh("new")
		local S = tree.shared
		local TL = tree.require(S.BoardLockstep)
		local NetSim = tree.require(S.DeckNetSim)
		local Host = tree.require(tree.server.ClientSimHost)
		local TSeed = tree.require(tree.server.WelcomeSeed)
		local WelcomeState = tree.require(tree.server.WelcomeState)
		local Lock = tree.require(tree.server.WelcomeLockstep)
		local Simulation = tree.require(tree.server.BoardSimulation)
		local Driver = tree.require(tree.client.ClientRoundDriver)
		local Mirror = tree.require(tree.client.ClientBoardMirror)
		local base = os.clock()
		local now = base
		local function clock() return now end
		local linkSeed = options.linkSeed or 0
		local up = NetSim.link(net, 0.5, 11 + linkSeed)
		local down = NetSim.link(net, 0.5, 23 + linkSeed)
		local player = { UserId = 1, Name = "p", Parent = {} }
		local serverFolder = offline.Instance.new("Folder")
		local clientFolder = offline.Instance.new("Folder")
		for _, name in ipairs({ "ResetId", "RunSequence", "ClientSimRound", "Mode", "WelcomeDemoDue", "WelcomeCombos", "FieldPhase", "RoundOver" }) do
			serverFolder:GetAttributeChangedSignal(name):Connect(function()
				down:push(now, { attr = name, value = serverFolder:GetAttribute(name) })
			end)
		end
		local serverRemote = { Name = "", OnServerEvent = offline.signal() }
		function serverRemote:FireClient(_, kind, packet) down:push(now, { kind = kind, packet = deepCopy(packet) }) end
		local remotes = { FindFirstChild = function() return serverRemote end }
		local board = { player = player, folder = serverFolder, runSequence = 7, runHeat = "medium", belt = {}, mode = "Board",
			menuPaused = false, closing = false, round = { score = 0, maxClears = 0, over = false } }
		board.welcome = WelcomeState.new(7)
		board.welcome.combo, board.welcome.combos = 3, 0
		Host.mount(remotes, function() return board end)
		Host.serverNow = clock
		local grants, demos, records, serverMerges, firstGrantAt = 0, 0, {}, 0, nil
		local function record(name) records[name] = (records[name] or 0) + 1 end
		local hooks = {
			drop = function(_, b) if Lock.dropped(b, record) then demos += 1 end end,
			merge = function(_, b, merge)
				serverMerges += 1
				Lock.merged(b, merge, false, function()
					grants += 1
					firstGrantAt = firstGrantAt or now
				end)
			end,
		}
		local deps = { live = function() return board.mode == "Board" end, active = function() return options.active ~= false end,
			hasPet = function() return false end, owed = function() return false end, grant = function() end, record = record,
			serverInput = function(kind, value) Host.serverInput(board, kind, value) end, now = clock, demoAim = TSeed.DemoAim }

		local clientRemote = { OnClientEvent = offline.signal() }
		function clientRemote:FireServer(packet) up:push(now, deepCopy(packet)) end
		local heartbeat = offline.signal()
		local roomUntil = options.roomUntil
		clientFolder:SetAttribute("Mode", if roomUntil then "Room" else "Board")
		if roomUntil then board.mode = "Room"; serverFolder:SetAttribute("Mode", "Room") end
		Driver.start({ remote = clientRemote, folder = clientFolder, clock = clock, serverNow = clock, heartbeat = heartbeat })
		local views, render = {}, nil
		local played = { merges = 0, late = 0, drops = 0 }
		local mirror = Mirror.new({
			board = clientFolder, driver = Driver, clock = clock, bindRender = function(fn) render = fn end,
			add = function(part) views[part] = true end, remove = function(part) views[part] = nil end,
			hasView = function(part) return views[part] ~= nil end,
			hideServer = function() end, released = function() end,
			merge = function(_, _, late) played.merges += 1; if late then played.late += 1 end end,
			impacts = function() end, drop = function() played.drops += 1 end, grant = function() end, changed = function() end,
		})
		serverFolder:SetAttribute("RunSequence", 7)
		serverFolder:SetAttribute("FieldPhase", "Welcome")
		local fellBack = nil
		local view = assert(Host.beginWelcome(board, "Springy", 0, TSeed.Opener, function(serial)
			fellBack = { serial = serial, board = TSeed.create(Simulation, "Springy", serial, 0, true) }
		end), "beginWelcome")
		local session = board.lockstep
		assert(view.welcomeOpener == true and session.welcome == true)
		serverFolder:SetAttribute("ResetId", view.serial)
		local random = Random.new(options.seed or 5150)
		local nextTap = 0.05
		local loadAt = base + (options.loadSeconds or 0)
		local frames, startFrame, frame, perturbed = {}, nil, 0, false
		local comboSeen, tapsSent, serverTaps = 0, 0, 0
		local function deliver(item)
			if item.attr then clientFolder:SetAttribute(item.attr, item.value); return end
			if item.kind == "start" and not startFrame then startFrame = frame end
			clientRemote.OnClientEvent:Fire(item.kind, item.packet)
		end
		local seconds = options.seconds or 40
		while frame < 60 * seconds do
			frame += 1
			now = base + frame * DT
			for _, packet in ipairs(up:due(now) or {}) do Host.receive(board, packet, now) end
			if board.lockstep and board.welcome then Lock.step(board, DT, deps) end
			Host.advance(board, now, DT, hooks)
			if fellBack then break end
			if roomUntil and now - base >= roomUntil and board.mode ~= "Board" then
				board.mode = "Board"
				serverFolder:SetAttribute("Mode", "Board")
			end
			local loaded = now >= loadAt
			if loaded then for _, item in ipairs(down:due(now) or {}) do deliver(item) end end
			local state = Driver.round()
			local rel = if startFrame then (frame - startFrame) * DT else -1
			if state then
				local eggs = state.host.board.eggs
				if options.perturb and not perturbed and rel >= options.perturb.at and #eggs > 0 then
					perturbed = true
					eggs[#eggs].x += options.perturb.dx
				end
				if options.perturbEvery and rel >= options.perturbEvery.from and #eggs > 0 then eggs[#eggs].x += options.perturbEvery.dx end
			end
			if options.taps and rel >= nextTap then
				if state and mirror:value("FieldReady") == true and not state.host.paused then
					tapsSent += 1
					Driver.drop(random:NextNumber())
					nextTap = rel + random:NextNumber(0.15, 0.9)
				elseif not state and session.serverRun then
					-- Released after the desync fallback: today's drop request, a host input on the server-run round.
					serverTaps += 1
					Host.serverInput(board, "drop", random:NextNumber())
					nextTap = rel + random:NextNumber(0.3, 0.9)
				end
			end
			if loaded then render() end
			local drawn = {}
			for part in pairs(views) do drawn[part:GetAttribute("EggId")] = { part.Position.X, part.Position.Y } end
			if startFrame then frames[frame - startFrame] = drawn end
			local served = mirror:value("WelcomeCombos")
			if type(served) == "number" and served > comboSeen then comboSeen = served end
			if loaded then heartbeat:Fire(DT) end
		end
		local cs = Driver.stats()
		return {
			session = session, server = session.host, client = Driver.round() and Driver.round().host, cs = cs, ss = Host.stats(board) or {},
			grants = grants, firstGrantAt = firstGrantAt and firstGrantAt - base, demos = demos, records = records, played = played,
			serverMerges = serverMerges, fellBack = fellBack, frames = frames, comboSeen = comboSeen, tapsSent = tapsSent,
			serverTaps = serverTaps, mirror = mirror:publicStats(), funnel = Host.funnelEvents(session), lost = up.lost + down.lost,
			welcome = board.welcome, folder = serverFolder, view = view, TL = TL,
		}
	end

	local function sameFrames(a, b, upTo)
		for f = 0, upTo do
			local fa, fb = a.frames[f], b.frames[f]
			if fa == nil or fb == nil then return false, "frame " .. f .. " missing" end
			for id, p in pairs(fa) do
				local q = fb[id]
				if not q or math.abs(p[1] - q[1]) > 1e-9 or math.abs(p[2] - q[2]) > 1e-9 then return false, "frame " .. f .. " ball " .. tostring(id) end
			end
			for id in pairs(fb) do if not fa[id] then return false, "frame " .. f .. " ball " .. tostring(id) end end
		end
		return true
	end

	local function healthy(run, label)
		assert(run.client, label .. ": the client's round runs")
		assert(run.grants >= 1, label .. ": the server granted the Bear (combos " .. tostring(run.server.welcomeCombos) .. ")")
		assert(run.server.welcomeCombos == 3 and run.client.welcomeCombos == 3, label .. ": combos server " .. run.server.welcomeCombos .. " / client " .. run.client.welcomeCombos)
		assert(run.folder:GetAttribute("WelcomeCombos") == 3 and run.comboSeen == 3, label .. ": the egg's charge (local) reached 3")
		assert(run.cs.mismatches == 0 and run.cs.matched >= 20, label .. ": checkpoint hashes matched " .. run.cs.matched .. ", mismatched " .. run.cs.mismatches)
		assert((run.ss.resyncs or 0) == 0 and run.ss.takeover == nil and not run.ss.serverRun, label .. ": no resync or takeover (" .. tostring(run.ss.takeover) .. ")")
		assert(count(run.ss.refused) == 0, label .. ": server refusals " .. fmt(run.ss.refused))
		for reason in pairs(run.ss.rule or {}) do assert(reason == "Spawn" or reason == "Full", label .. ": a rule refusal " .. reason) end
		assert(run.played.late == 0, label .. ": merge juice skipped as late")
		assert(run.played.merges == run.client.merges, label .. ": merges played " .. run.played.merges .. " / " .. run.client.merges)
		assert(count(run.mirror.released) == 0, label .. ": the mirror let the round go " .. fmt(run.mirror.released))
		assert(run.mirror.mergeDelayFrames == nil or run.mirror.mergeDelayFrames.max <= 1, label .. ": a merge played late")
		local refused = run.cs.localRefused
		for _, reason in ipairs({ "Hello", "Unrevealed", "Backlog", "Joining", "HeldUnrevealed", "HeldHello" }) do
			assert((refused[reason] or 0) == 0, label .. ": a tap lost for " .. reason)
		end
		assert(#run.funnel == 0, label .. ": funnel events " .. table.concat(run.funnel, ","))
	end

	local lag0 = play(nil, { taps = true })
	test("lag 0: a whole Welcome round on the client sim, three combos, the grant, every merge's juice on its frame", function()
		healthy(lag0, "lag 0")
		return string.format("%d taps, %d merges, grant at %.1f s, %d refreshes", lag0.tapsSent, lag0.client.merges, lag0.firstGrantAt, lag0.client.welcomeRefreshes)
	end)
	local SCENARIOS = {
		{ "80 ms +/-20 jitter, 2% loss", { rtt = 80, jitter = 20, loss = 2 } },
		{ "150 ms +/-40 jitter, 2% loss", { rtt = 150, jitter = 40, loss = 2 } },
		{ "300 ms +/-80 jitter, 2% loss", { rtt = 300, jitter = 80, loss = 2 } },
	}
	for _, scenario in ipairs(SCENARIOS) do
		test(scenario[1] .. ": the same drawn frames as lag 0, combos equal, the grant one trip later", function()
			local run = play(scenario[2], { taps = true, linkSeed = 3 })
			healthy(run, scenario[1])
			local ok, why = sameFrames(run, lag0, 60 * 30)
			assert(ok, scenario[1] .. ": drawn frames differ: " .. tostring(why))
			return string.format("grant at %.2f s (lag 0 %.2f s), %d packets resent, tap to ball %s frames",
				run.firstGrantAt, lag0.firstGrantAt, run.lost, tostring(run.mirror.tapToBallFrames and run.mirror.tapToBallFrames.max))
		end)
	end

	test("the idle demo at 150 ms: due on the server at 25 s, the client's own drop, counted once as the demo", function()
		local run = play({ rtt = 150, jitter = 40, loss = 2 }, { seconds = 34 })
		assert(run.demos == 1 and run.welcome.demoUsed == true and run.records.OnbIdleDemo == 1, "demo " .. run.demos)
		assert(run.client.board.drops == 1 and run.server.board.drops == 1, "one drop")
		assert(run.folder:GetAttribute("WelcomeDemoDue") == nil, "the due flag cleared")
		assert(run.server.welcomeCombos == 1 and run.client.welcomeCombos == 1 and run.cs.mismatches == 0, "the opener's combo")
		return string.format("%d merges from the demo", run.server.merges)
	end)

	test("slow load: no hello for 5 s in Board mode gives today's Welcome board (the opener at tick 0)", function()
		local run = play({ rtt = 150, jitter = 0, loss = 0 }, { loadSeconds = 60, seconds = 12 })
		assert(run.fellBack and run.fellBack.serial == 0, "the fallback board continues the round's serial")
		local fb = run.fellBack.board
		assert(fb.welcomeOpener == true and fb.drops == 0 and #fb.eggs == #Seed.Opener, "today's opener board")
		for k, egg in ipairs(fb.eggs) do assert((egg.position - Vector2.new(Seed.Opener[k].x, Seed.Opener[k].y)).Magnitude < 1e-3, "the opener where it rests") end
		assert(run.server.board.tick == 0, "the lockstep round never moved")
		assert(table.find(run.funnel, "WelcomeSimTakeover_NoHello"), "funnel: " .. table.concat(run.funnel, ","))
	end)

	test("a round dealt in the garden waits for a slow phone (Room 8 s, loading 6 s): no fallback, the round plays", function()
		local run = play({ rtt = 300, jitter = 80, loss = 2 }, { taps = true, loadSeconds = 6, roomUntil = 8, seconds = 60, linkSeed = 5 })
		assert(not run.fellBack, "fell back")
		healthy(run, "room + load")
	end)

	test("a forced desync at 150 ms rolls back and still grants (combos equal)", function()
		local run = play({ rtt = 150, jitter = 40, loss = 2 }, { taps = true, perturb = { at = 4, dx = 0.6 }, linkSeed = 9, seconds = 50 })
		assert(run.cs.mismatches >= 1 and run.cs.rollbacks >= 1, "a rollback (" .. run.cs.mismatches .. " mismatches)")
		assert(run.grants >= 1 and run.server.welcomeCombos == 3 and run.client.welcomeCombos == 3, "combos after the rollback")
		assert(not run.ss.serverRun and run.ss.takeover == nil)
		assert(table.find(run.funnel, "WelcomeSimResync"), "funnel: " .. table.concat(run.funnel, ","))
		return string.format("%d rollbacks, %d resyncs", run.cs.rollbacks, run.ss.resyncs or 0)
	end)

	test("repeated desync: after 3 resyncs the server runs the Welcome round, its rules hold and the Bear is granted", function()
		local run = play({ rtt = 150, jitter = 40, loss = 2 }, { taps = true, perturbEvery = { from = 3, dx = 0.02 }, linkSeed = 11, seconds = 80 })
		assert(run.session.serverRun == true, "server-run")
		assert(run.grants >= 1 and run.server.welcomeCombos == 3, "granted on the server-run round: combos " .. run.server.welcomeCombos)
		assert(not run.server.over, "never ends")
		assert(table.find(run.funnel, "WelcomeSimFallback_Desync") and table.find(run.funnel, "WelcomeSimResync"), "funnel: " .. table.concat(run.funnel, ","))
		return string.format("%d server-run taps", run.serverTaps)
	end)

	return { passed = #cases, cases = cases, opener = openerReport }
end
