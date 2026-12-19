-- Clip director v2 (CLIP-DIRECTOR-PLAN "Version 2, Revision 1"): ClipReplay, the deck round played again. One field round
-- through the real client path (ClientRoundDriver + ClientBoardMirror) against the real server lockstep (ClientSimHost),
-- no latency, a simulated clock. The replay lands on the live round's hash, plays the round's own merges with the chains
-- they had, sends nothing but the pause and the resume, holds the deck and the coach, and puts everything back; the live
-- round then plays on to the same end on both sides. A changed input, a round with no chain and an over round refuse.
-- Offline: DASH_SPECS="ClipReplay" python scripts/run_dash_server_specs.py
return function(client, offline)
	local cases = {}
	local function test(name, run) run(); table.insert(cases, name) end
	local DT = 1 / 60
	local function deepCopy(value)
		if type(value) ~= "table" then return value end
		local out = {}
		for k, v in pairs(value) do out[k] = deepCopy(v) end
		return out
	end

	-- A round under way: h.frame() is one frame of both sides.
	local function table_(options)
		options = options or {}
		local tree = offline.fresh("new")
		local Shared = tree.shared
		local L = tree.require(Shared.BoardLockstep)
		local Objectives = tree.require(Shared.FieldObjectives)
		local Coach = tree.require(Shared.CoachMarks)
		local Host = tree.require(tree.server.ClientSimHost)
		local Driver = tree.require(tree.client.ClientRoundDriver)
		local Mirror = tree.require(tree.client.ClientBoardMirror)
		local Replay = tree.require(tree.client.ClipReplay)
		local now = os.clock()
		local function clock() return now end
		local folder, serverFolder = offline.Instance.new("Folder"), offline.Instance.new("Folder")
		for _, name in ipairs({ "ResetId", "RunSequence", "ClientSimRound", "RoundOver", "FieldPhase", "FieldSuccess", "FieldReason", "FieldFinalStage", "RewardStatus", "Mode" }) do
			serverFolder:GetAttributeChangedSignal(name):Connect(function() folder:SetAttribute(name, serverFolder:GetAttribute(name)) end)
		end
		local h = { sent = {}, merges = {}, drops = 0, L = L, Coach = Coach, Driver = Driver, Replay = Replay, marks = {} }
		local clientRemote = { OnClientEvent = offline.signal() }
		local serverRemote = { Name = "", OnServerEvent = offline.signal() }
		local down = {}
		function serverRemote:FireClient(_, kind, packet) table.insert(down, { kind, deepCopy(packet) }) end
		local board = { player = { UserId = 1, Name = "p", Parent = {} }, folder = serverFolder, runSequence = 7, runHeat = "medium", belt = {},
			mode = "Board", menuPaused = false, closing = false }
		Host.mount({ FindFirstChild = function() return serverRemote end }, function() return board end)
		Host.serverNow = clock
		local up = {}
		function clientRemote:FireServer(packet)
			for _, input in ipairs(packet.inputs or {}) do h.sent[input.n] = input.kind end
			table.insert(up, deepCopy(packet))
		end
		local heartbeat = offline.signal()
		folder:SetAttribute("Mode", "Board")
		Driver.start({ remote = clientRemote, folder = folder, clock = clock, serverNow = clock, heartbeat = heartbeat })
		local views, render = {}, nil
		local mirror = Mirror.new({ board = folder, driver = Driver, clock = clock, bindRender = function(fn) render = fn end,
			add = function(part) views[part] = true end, remove = function(part) views[part] = nil end,
			hasView = function(part) return views[part] ~= nil end, hideServer = function() end, released = function() end,
			merge = function(m) table.insert(h.merges, { id = m.id, chain = m.chain, tier = m.tier }) end,
			impacts = function() end, drop = function() h.drops += 1 end, grant = function() end, changed = function() end })
		local hooks = { merge = function() end, over = function(_, _, r)
			h.result = r
			serverFolder:SetAttribute("FieldPhase", "Complete")
			serverFolder:SetAttribute("RoundOver", true)
		end }
		serverFolder:SetAttribute("RunSequence", 7)
		h.replay = Replay.new({ driver = Driver, clock = os.clock })
		clientRemote.OnClientEvent:Connect(function(kind, packet) h.replay:message(kind, packet) end)
		local view = assert(Host.begin(board, "Springy", 0, Objectives.create("bank_pair", options.fieldSeed or 4242, "medium"), true, function() error("no-hello fallback") end), "begin")
		serverFolder:SetAttribute("ResetId", view.serial)
		h.mirror, h.views = mirror, views
		h.serial = view.serial
		h.server = function() return Host.stats(board) end
		local random, frame, nextTap = Random.new(options.seed or 5150), 0, .05
		function h.frame(tap)
			frame += 1
			now += DT
			local incoming = up
			up = {}
			for _, packet in ipairs(incoming) do Host.receive(board, packet, now) end
			Host.advance(board, now, DT, hooks)
			local out = down
			down = {}
			for _, m in ipairs(out) do clientRemote.OnClientEvent:Fire(m[1], m[2]) end
			local state = Driver.round()
			if tap and state and not state.host.over and not state.host.paused and mirror:value("FieldReady") == true and now - h.from >= nextTap then
				Driver.drop(random:NextNumber())
				nextTap = now - h.from + random:NextNumber(.12, .7)
			end
			render()
			heartbeat:Fire(DT)
			h.replay:poll()
			if h.replay.play then h.replay:step(DT) end
		end
		h.from = now
		h.coachSent = {}
		local ui = { mirror = mirror, deck = {}, ladderState = { max = 4, v = 1 }, bigOneSerial = 3 }
		ui.syncPause = function() h.synced = (h.synced or 0) + 1; Driver.pause(false) end
		ui.coach = { mask = 5, seen = { a = true }, options = { send = function(id) table.insert(h.coachSent, id) end } }
		ui.aero = { seen = { [999] = true }, seenCount = 1, mark = function(self, id) self.seen[id] = true end }
		h.ui = ui
		h.jolt = { seen = { [1] = true }, ring = { 1 }, cursor = 1 }
		return h
	end
	local function play(h, seconds) for _ = 1, math.floor(seconds * 60) do h.frame(true) end end
	local function ready(h, gone)
		return h.replay:prepare({ wait = function() h.frame(false) end, gone = gone or function() return false end })
	end

	local h = table_()
	local plan
	test("the round replays to the live round's hash, and the window holds its best merge", function()
		play(h, 12)
		local state = h.Driver.round()
		assert(state and not state.host.over and state.host.board.drops >= 15, "a round under way: " .. (if state then state.host.board.drops .. " drops, over " .. tostring(state.host.over) .. ", tick " .. state.host.board.tick else "none"))
		assert(#h.replay.rec.reveals > 0, "the reveals after the copy were kept")
		local why
		plan, why = ready(h)
		assert(plan, tostring(why))
		assert(state.host.paused, "the live round waits")
		assert(plan.best.worth >= 2 and plan.best.tick >= plan.start and plan.best.tick <= plan.stop, "the peak is in the window")
		assert(plan.stop <= state.verified and plan.start >= 0 and plan.stop - plan.start <= 12 * h.L.TicksPerSecond, "the window")
		local top = 0
		for _, m in ipairs(h.merges) do top = math.max(top, m.chain) end
		assert(plan.best.chain == top or plan.best.worth > top, "the round's best chain: " .. plan.best.chain .. " of " .. top)
	end)
	test("the deck draws the replay: the round's own merges, the HUD's values from it, nothing sent", function()
		local live = h.Driver.round()
		local before = { tick = live.host.board.tick, n = live.nextN, merges = #h.merges, score = live.host.score, drops = h.drops }
		local byId = {}
		for _, m in ipairs(h.merges) do byId[m.id] = m end
		h.replay:enter(plan, h.ui, h.jolt)
		assert(h.mirror.state == h.replay.play.state and h.mirror.state ~= live, "the mirror has the replay")
		assert(h.ui.deck.tourHold == true, "drops and items held")
		assert(next(h.jolt.seen) == nil and h.ui.aero.seen[999] == nil, "the juice forgot the round's ids")
		assert(h.Coach.has(h.ui.coach.mask, "jackpotLearn"), "no lesson in a replay")
		h.ui.coach.options.send("x")
		for _ = 1, 72 do h.frame(false) end
		assert(h.replay.play.state.host.board.tick == plan.start and #h.merges == before.merges, "still until it runs")
		assert(h.drops == before.drops, "no drop cue for the balls already down")
		assert(h.mirror:value("Score") <= before.score, "the HUD reads the replay")
		h.replay:run()
		for _ = 1, 14 * 60 do h.frame(false) end
		assert(h.replay.play.state.host.board.tick == plan.stop, "to the window's end and no further")
		local best = 0
		assert(#h.merges > before.merges, "merges played")
		for index = before.merges + 1, #h.merges do
			local m = h.merges[index]
			best = math.max(best, m.chain)
			assert(byId[m.id] and byId[m.id].chain == m.chain and byId[m.id].tier == m.tier, "merge " .. m.id .. " is the round's own")
		end
		assert(best >= plan.best.chain, "the best chain played")
		assert(live.host.board.tick == before.tick and live.nextN == before.n, "the live round did not move, no input was made")
		assert(h.replay:alive())
	end)
	test("the menu's pause call may not let the live round go; a lost pause is taken again", function()
		h.ui.syncPause()
		assert(h.Driver.round().host.paused and not h.synced, "held")
		h.Driver.pause(false)
		h.frame(false)
		h.frame(false)
		assert(h.Driver.round().host.paused, "paused again")
	end)
	test("exit: every value back, the live round drawn again, and it plays on to the same end on both sides", function()
		h.replay:exit()
		local ui = h.ui
		assert(h.replay.play == nil and h.mirror.driver == h.Driver and h.mirror.state == h.Driver.round(), "the real round")
		assert(ui.deck.tourHold == nil and ui.ladderState.max == 4 and ui.bigOneSerial == 3, "values back")
		assert(ui.coach.mask == 5 and ui.coach.seen.a == true and #h.coachSent == 0, "the coach as it was, nothing sent")
		assert(h.synced == 1, "the pause let go the normal way")
		local drops = h.drops
		h.frame(false)
		assert(h.drops == drops and not h.Driver.round().host.paused, "no drop cue, the round goes on")
		play(h, 240)
		local cs = h.Driver.stats()
		assert(h.result, "the server's round ended")
		assert(cs.final and cs.final == h.server().final, "the same end on both sides")
		assert(cs.mismatches == 0, "never corrected")
	end)
	test("refusals: no round, an over round, a paused one, no chain, a changed input, a stop meanwhile", function()
		local over, why = ready(h)
		assert(not over and why:find("over") or why:find("start a round"), tostring(why))
		local none = table_()
		local p0, w0 = none.replay:prepare({ wait = function() end, gone = function() return false end })
		assert(not p0 and w0:find("start a round"), tostring(w0))
		none.frame(false); none.frame(false)
		local p1, w1 = ready(none)
		assert(not p1 and w1:find("no chain"), tostring(w1))
		none.replay:release(none.ui)
		none.frame(false); none.frame(false)
		assert(not none.Driver.round().host.paused, "a refusal lets the round go")
		none.Driver.pause(true); none.frame(false)
		local p2, w2 = ready(none)
		assert(not p2 and w2:find("paused"), tostring(w2))
		local bad = table_({ seed = 77 })
		play(bad, 8)
		for _, input in ipairs(bad.Driver.round().log) do if input.kind == "drop" then input.aim = if input.aim == 1 then 2 else 1; break end end
		local p3, w3 = ready(bad)
		assert(not p3 and w3:find("corrected"), tostring(w3))
		local stopped = table_({ seed = 78 })
		play(stopped, 5)
		local p4 = ready(stopped, function() return true end)
		assert(not p4, "called off")
	end)
	test("the window: the peak at 4.5 s, moved earlier by the round's end, never before its start", function()
		local R, T = h.Replay, h.L.TicksPerSecond
		local function near(a, b) return math.abs(a - b) <= 1 end
		local a, b = R.window(60 * T, 0, 100 * T)
		assert(near(a, 55.5 * T) and near(b, 67.5 * T), "in the middle")
		a, b = R.window(60 * T, 0, 61 * T)
		assert(near(a, 49 * T) and near(b, 61 * T), "at the end")
		a, b = R.window(2 * T, 0, 8 * T)
		assert(a == 0 and near(b, 8 * T), "a short round, whole")
		assert(R.worth({ chain = 1 }) == nil and R.worth({ chain = 3 }) == 3 and R.worth({ chain = 1, cleared = true }) == 4)
	end)
	return { passed = #cases, cases = cases }
end
