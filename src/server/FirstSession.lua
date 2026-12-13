-- First-session onboarding funnel (slice A, 2026-11-14; plan artifacts/slice-a-2026-11-14/PLAN.md).
-- Funnel fix (FIRST-SESSION-FUNNEL-PLAN-2026-11-23, revision): step N logs only once step N-1 has
-- logged for this player (Roblox counts a later step as completing the earlier ones, which hid
-- real drop-off); a step that comes early is sent once as the custom event
-- "FunnelOutOfOrder_<StepKey>" instead and can still log later, when it happens again in order.
-- Live servers only, brand-new saves only (profile.newSave: Progress.load found no record, and
-- rank 0), behind FeatureFlags.FirstSessionFunnel. The object lives for the whole session, so a
-- save reload keeps it (init.server keeps the existing one). Every Roblox call is deferred and
-- pcall'd; nothing here yields or throws into join, round, hatch, care or save code.
--
-- Onboarding v3 (ONBOARDING-V3-PLAN-2026-11-23 section 5, slice F): while all three v3 parts are on (Onboard.on follow,
-- needs and nest) the session uses the 11-step table V3Steps instead, strictly linear with hold-and-flush: a step that
-- comes early is held (and sent once at once as the custom event "Early_<StepKey>") and logged, in order, as soon as the
-- gap before it closes. The table is chosen once per session, after Board ready (step 1 is the same in both) and once
-- the onboarding config has loaded, so a mid-session flip never mixes them. Call sites name hooks (hit), not numbers; each table maps them.
local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local FeatureFlags = require(Shared.FeatureFlags)
local Onboard = require(Shared.Onboard)
local Economy = require(script.Parent.EconomyAnalytics)

local FirstSession = {}
FirstSession.__index = FirstSession
-- Slice H2 (SLICE-H-PLAN, architect review): the onboarding funnel (LogOnboardingFunnelStepEvent: the 9-step table and
-- v3's 11 steps) is stopped; the v4 named funnel and V4Beat replace it. With this false no step, no Early_* and no
-- FunnelOutOfOrder_* is sent, and the v3 hooks' own custom events (FirstMachine, FirstSpend, ...) stop with them; the
-- tables stay for the dashboard's history. Specs may set it true to check the old paths.
FirstSession.LegacyFunnel = false
-- Slice H2: the custom event names folded into one name each (Roblox drops names past its cap silently), the old name
-- in CustomField01: the client's onboarding events (Onboard.Events), the client-run deck's takeovers and resyncs
-- (ClientSimHost.funnelEvents), TeachGraduated_<reason> and OnbWatchdog_<action> (the suffix alone in the field).
FirstSession.Folds = table.freeze({ { prefix = "TeachGraduated_", name = "TeachGraduated", strip = true },
	{ prefix = "OnbWatchdog_", name = "OnbWatchdog", strip = true },
	{ prefix = "WelcomeSim", name = "ClientSim" }, { prefix = "DeckSim", name = "ClientSim" } })
-- Pure: the event name a record() name is sent as, and its field (nil: the name as it is, no field).
function FirstSession.fold(name)
	if type(name) ~= "string" then return name, nil end
	if Onboard.Events[name] then return "Onboard", name end
	for _, rule in ipairs(FirstSession.Folds) do
		if string.sub(name, 1, #rule.prefix) == rule.prefix then
			return rule.name, if rule.strip then string.sub(name, #rule.prefix + 1) else name
		end
	end
	return name, nil
end

-- Step numbers are the funnel's identity on the dashboard: never renumber, only append.
FirstSession.Steps = table.freeze({
	BoardReady = 1,
	FirstDrop = 2,
	FirstMerge = 3,
	BearMet = 4,
	GardenWalkthrough = 5,
	FirstMachine = 6,
	FirstQuest = 7,
	FirstSpend = 8,
	SecondRound = 9,
})
FirstSession.StepNames = table.freeze({
	"Board ready", "First drop", "First merge", "Bear met", "Garden walkthrough done",
	"First machine opened", "First quest claimed", "First Stars spend", "Second round started",
})
local stepKeys = {}
for key, step in pairs(FirstSession.Steps) do stepKeys[step] = key end
FirstSession.StepKeys = table.freeze(stepKeys)
-- Custom events (once per session object): first accepted petting or care, first accepted
-- hatch, five minutes of session time.
FirstSession.FiveMinutes = 300
FirstSession.TenMinutes = 600

-- Onboarding v3: the 11 steps (a new funnel, from the date v3 goes live; never renumber, only append).
FirstSession.V3Steps = table.freeze({
	BoardReady = 1,
	FirstMerge = 2,
	BearMet = 3,
	InGarden = 4,
	FirstPet = 5,
	FollowedBearToMachine = 6,
	ToyGiven = 7,
	NestTucked = 8,
	SecondRoundDone = 9,
	FiveMinutes = 10,
	TenMinutes = 11,
})
FirstSession.V3StepNames = table.freeze({
	"Board ready", "First merge", "Bear met", "In the garden", "First pet", "Followed the Bear to the machine",
	"Toy given", "Nest tucked", "Second round done", "Five minutes", "Ten minutes",
})
local v3Keys = {}
for key, step in pairs(FirstSession.V3Steps) do v3Keys[step] = key end
FirstSession.V3StepKeys = table.freeze(v3Keys)
-- Hooks (hit) that are not a v3 step become a custom event of the same name, once (the plan: First drop is one).
FirstSession.V3Events = table.freeze({ FirstDrop = true, GardenWalkthrough = true, FirstMachine = true, FirstQuest = true,
	FirstSpend = true, SecondRound = true })
-- First session v4 (retention SCOPE R1 + architect review, 2026-12-03): a named funnel "FirstSessionV4" beside the v3
-- onboarding funnel (kept two weeks for comparison). The chain holds only beats every course order forces (Board ready,
-- Bear hatched, In the garden, Tutorial complete): a beat a player can skip would hold every later step forever. Every
-- beat, forced or not, is also once per session the ONE custom event "V4Beat" (Roblox allows 100 event names per
-- experience, so the beat is a field, never a name): value = the session second it came at, CustomField01 = the course
-- arm, CustomField02 = the beat ("V4_NN_Name", NN sorts them in the course's usual order). "V4LeftAt" (init.server's
-- PlayerRemoving, logged there directly: emit drops calls once the player has left) reports the last beat reached.
-- The named funnel's session id is the player's UserId (one first session per player; code review: unique per session).
FirstSession.V4Funnel = "FirstSessionV4"
FirstSession.V4Event = "V4Beat"
FirstSession.V4LeftAt = "V4LeftAt"
FirstSession.V4Chain = table.freeze({ BoardReady = 1, BearMet = 2, InGarden = 3, AllSet = 4 })
FirstSession.V4ChainNames = table.freeze({ "Board ready", "Bear hatched", "In the garden", "Tutorial complete" })
FirstSession.V4Beats = table.freeze({
	BoardReady = "V4_01_BoardReady", FirstMerge = "V4_02_FirstMerge", BearMet = "V4_03_BearHatched",
	InGarden = "V4_04_InGarden", PetOpened = "V4_05_PetOpened", FirstPet = "V4_06_FirstPet",
	GiftHatched = "V4_07_GiftHatched", MachineOpen = "V4_08_MachineOpen", NestTucked = "V4_09_Tucked",
	DeckLesson = "V4_10_DeckLesson", AllSet = "V4_11_AllSet", PetBackedOut = "V4_PetBackedOut",
	-- retention slice 4 (order4): the Favourite line shown, and Roblox's prompt's result (its third field, checked
	-- against Onboard.FavResults by the server); never a reward
	FavShown = "V4_FavShown", FavResult = "V4_FavResult",
	-- retention slice 5 (Onboard `handoff`, architect review): the untapped first egg opened itself (no tap: the
	-- EggTapped rate reads against it)
	EggOpenedAlone = "V4_EggOpenedAlone",
	Min01 = "V4_Min01", Min03 = "V4_Min03", Min05 = "V4_Min05", Min10 = "V4_Min10",
})
FirstSession.V4Minutes = table.freeze({ { 60, "Min01" }, { 180, "Min03" }, { 300, "Min05" }, { 600, "Min10" } })
-- Timers (and the back-out, and slice 5's auto-open: the egg did it, not the player) are not "where they were" for LeftAt.
local v4Timer = { Min01 = true, Min03 = true, Min05 = true, Min10 = true, PetBackedOut = true, EggOpenedAlone = true }
-- The course arm for CustomField01 (retention slice 4: per player): the save's R5 arm ("order4" | "order3", saved in
-- its hello); with none saved, the old global read (code review): "order3" with Onboard order3 on, else "base".
function FirstSession.v4Arm(state)
	local arm = if type(state) == "table" then state.onboardArm else nil
	if arm == "order4" or arm == "order3" then return arm end
	local ok, on = pcall(Onboard.order3On)
	return if ok and on == true then "order3" else "base"
end

-- Is Onboarding v3 on for this player's session? All three parts (the 11 steps need the Bear, the needs and the nest).
-- The follow part is the per-session capture the tour uses (Onboard.sessionFollow), so the funnel and the tour agree.
function FirstSession.v3On(player)
	return Onboard.sessionFollow(player) and Onboard.on("needs") and Onboard.on("nest")
end
-- The choice waits for the onboarding config to have loaded once (or an owner override), checking every ConfigRetry
-- seconds; after ConfigWait it is made from what the switches say then. Hooks that come meanwhile are held and
-- replayed in order once it is made. With the v3 build ceiling off there is nothing to wait for (the old table).
FirstSession.ConfigRetry = 2
FirstSession.ConfigWait = 60
local function configReady()
	if not Onboard.ceiling() then return true end
	return require(script.Parent.OnboardConfig).loaded()
end

-- options (specs): {force = true} skips the live-server gate; {log = fn(player, kind, ...)}
-- replaces AnalyticsService (kind is "step" or "event"); {analytics = service} is a stand-in
-- AnalyticsService; {defer = fn, delay = fn} replace task.defer / task.delay; {flags = table}
-- replaces FeatureFlags; {players = service} is the Players the player must still be in;
-- {v3 = true|false} picks the table; {ready = fn} replaces the config-loaded check; {state = fn} the save (slice 4:
-- the beats' arm, FirstSession.v4Arm).
function FirstSession.new(player, profile, options)
	options = options or {}
	local flags = options.flags or FeatureFlags
	if flags.FirstSessionFunnel ~= true then
		return nil
	end
	if not options.force and (RunService:IsStudio() or game.GameId == 0) then
		return nil
	end
	if type(profile) ~= "table" or profile.loadFailed or profile.newSave ~= true or (profile.rank or 0) > 0 then
		return nil
	end
	local self = setmetatable({
		player = player, logged = {}, milestones = {}, rounds = 0, sink = options.log,
		analytics = options.analytics or AnalyticsService, players = options.players or Players,
		defer = options.defer or task.defer, held = {}, forced = options.v3, waiting = {},
		ready = options.ready or configReady, delay = options.delay or task.delay,
		v4 = flags.FirstSessionV4 == true, beats = {}, chain4 = {}, held4 = {}, clock = options.clock or os.clock,
		-- slice 4: options.state() is the save (init.server passes the board's); options.arm still wins (specs)
		arm = options.arm or function()
			local ok, state = pcall(options.state or function() return nil end)
			return FirstSession.v4Arm(if ok then state else nil)
		end,
	}, FirstSession)
	self.startedAt = self.clock()
	if self.v4 then
		for _, mark in ipairs(FirstSession.V4Minutes) do
			pcall(self.delay, mark[1], function() self:beat(mark[2]) end)
		end
	end
	local ok, problem = pcall(self.delay, FirstSession.FiveMinutes, function()
		self:record("FiveMinutes")
		if FirstSession.LegacyFunnel and not self:queue("afterFive") then self:afterFive() end
	end)
	if not ok then
		warn("Egg Drop could not schedule the first-session timer:", problem)
	end
	return self
end
-- v3 only: the ten-minute step, five minutes after the five (one timer at a time; none for the old table).
function FirstSession:afterFive()
	if not self.v3 then return end
	local ok, problem = pcall(self.delay, FirstSession.TenMinutes - FirstSession.FiveMinutes, function()
		self:record("TenMinutes")
	end)
	if not ok then warn("Egg Drop could not schedule the first-session timer:", problem) end
end

-- Fire and forget: the sink (specs) or a deferred, pcall'd AnalyticsService call. Never throws.
function FirstSession:emit(kind, ...)
	local ok, problem = pcall(function(...)
		if self.sink then
			self.sink(self.player, kind, ...)
			return
		end
		local method = if kind == "step" then "LogOnboardingFunnelStepEvent"
			elseif kind == "funnel" then "LogFunnelStepEvent" else "LogCustomEvent"
		self.defer(function(...)
			if self.player.Parent ~= self.players then
				return
			end
			local logged, failure = pcall(function(...)
				self.analytics[method](self.analytics, self.player, ...)
			end, ...)
			if not logged then
				warn("Egg Drop could not log a first-session milestone:", failure)
			end
		end, ...)
	end, ...)
	if not ok then
		warn("Egg Drop could not log a first-session milestone:", problem)
	end
end

-- Choose the table once (see the header). True when it is chosen.
function FirstSession:decide()
	if self.v3 ~= nil then return true end
	if self.forced ~= nil then
		self.v3 = self.forced == true
		return true
	end
	local okReady, ready = pcall(self.ready)
	if not (okReady and ready == true) and not self.waitedOut then return false end
	local ok, on = pcall(FirstSession.v3On, self.player)
	self.v3 = ok and on == true
	return true
end
function FirstSession:isV3()
	self:decide()
	return self.v3 == true
end
-- Before the choice: hold the call (method name and arguments) and answer true; after it: replay what was held, in
-- order, and answer false (the caller goes on).
function FirstSession:queue(method, ...)
	if self:decide() then
		self:replay()
		return false
	end
	table.insert(self.waiting, table.pack(method, ...))
	if not self.rechecking then
		self.rechecking = true
		self:recheck(0)
	end
	return true
end
function FirstSession:recheck(waited)
	local ok, problem = pcall(self.delay, FirstSession.ConfigRetry, function()
		waited += FirstSession.ConfigRetry
		if waited >= FirstSession.ConfigWait then self.waitedOut = true end
		if self:decide() then
			self.rechecking = false
			self:replay()
		else
			self:recheck(waited)
		end
	end)
	if not ok then
		warn("Egg Drop could not schedule the first-session timer:", problem)
		self.waitedOut, self.rechecking = true, false
		if self:decide() then self:replay() end
	end
end
function FirstSession:replay()
	if self.replaying then return end
	self.replaying = true
	while #self.waiting > 0 do
		local call = table.remove(self.waiting, 1)
		local ok, problem = pcall(self[call[1]], self, table.unpack(call, 2, call.n))
		if not ok then warn("Egg Drop first-session replay:", problem) end
	end
	self.replaying = false
end

-- v3: step N logs only after N-1; an early step is held (and sent once as Early_<StepKey>) and flushed in order
-- when the gap closes.
function FirstSession:advanceV3(step)
	local name = FirstSession.V3StepNames[step]
	if not name or self.logged[step] then
		return false
	end
	if step > 1 and not self.logged[step - 1] then
		if not self.held[step] then
			self.held[step] = true
			self:record("Early_" .. FirstSession.V3StepKeys[step])
		end
		return false
	end
	repeat
		self.held[step] = nil
		self.logged[step] = true
		self:emit("step", step, FirstSession.V3StepNames[step])
		step += 1
	until not self.held[step]
	return true
end

-- A named hook from the game (the call sites). `detail` (FirstMachine): the coach id, since v3 step 6 is the Hatch
-- eggs station only. Old table: the hook's step, exactly as before. v3: its step, or a custom event for the hooks that
-- are not one. Board ready is step 1 in both, so it logs without choosing the table.
function FirstSession:hit(hook, detail)
	if hook == "FirstMachine" then
		if detail == "hatch" then self:beat("MachineOpen") end
	else
		self:beat(hook)
	end
	if not FirstSession.LegacyFunnel then return false end
	if hook == "BoardReady" then return self:advance(1) end
	if self:queue("hit", hook, detail) then return false end
	if not self.v3 then
		local step = FirstSession.Steps[hook]
		return if step then self:advanceOld(step) else false
	end
	if hook == "FirstMachine" then
		if detail == "hatch" then return self:advanceV3(FirstSession.V3Steps.FollowedBearToMachine) end
		self:record("FirstMachine")
		return false
	end
	local step = FirstSession.V3Steps[hook]
	if step then return self:advanceV3(step) end
	if FirstSession.V3Events[hook] then self:record(hook) end
	return false
end

-- By number, in the session's table (older call sites and the specs).
function FirstSession:advance(step)
	if not FirstSession.LegacyFunnel then return false end
	if step == 1 and self.v3 == nil then return self:advanceOld(1) end
	if self:queue("advance", step) then return false end
	if self.v3 then return self:advanceV3(step) end
	return self:advanceOld(step)
end

function FirstSession:advanceOld(step)
	local name = FirstSession.StepNames[step]
	if not name or self.logged[step] then
		return false
	end
	if step > 1 and not self.logged[step - 1] then
		self:record("FunnelOutOfOrder_" .. FirstSession.StepKeys[step])
		return false
	end
	self.logged[step] = true
	self:emit("step", step, name)
	return true
end

-- A round began on the board. The Welcome round ends with the Bear, so the first round
-- started after step 4 is the player's second round (step 9; it logs once step 8 has).
function FirstSession:roundStarted()
	if self.beats[FirstSession.V4Beats.BearMet] then self.v4RoundAfterBear = true end
	if not FirstSession.LegacyFunnel then return end
	if self:queue("roundStarted") then return end
	if self.v3 then
		-- v3: a round started after the Bear was met (the custom event SecondRound); its settle is step 9.
		if self.logged[FirstSession.V3Steps.BearMet] then
			self.roundAfterBear = true
			self:record("SecondRound")
		end
		return
	end
	if not self.logged[FirstSession.Steps.BearMet] then
		return
	end
	self.rounds += 1
	if self.rounds >= 1 then
		self:advance(FirstSession.Steps.SecondRound)
	end
end

-- A round's reward began to settle. v3 only: the first one started after the Bear is SecondRoundDone.
function FirstSession:roundSettled()
	if self.v4RoundAfterBear then self:beat("DeckLesson") end
	if not FirstSession.LegacyFunnel then return end
	if self:queue("roundSettled") then return end
	if self.v3 and self.roundAfterBear then
		self:advanceV3(FirstSession.V3Steps.SecondRoundDone)
	end
end

-- A one-time custom event (slice H2: sent under its folded name, FirstSession.fold). In v3, FirstPet, FiveMinutes and
-- TenMinutes are steps too (held until their turn; the legacy funnel only).
function FirstSession:record(name)
	self:beat(name)
	if not self.milestones[name] then
		self.milestones[name] = true
		local event, field = FirstSession.fold(name)
		if field ~= nil then self:emit("event", event, 1, self:pack({ field })) else self:emit("event", event, 1) end
	end
	if not FirstSession.LegacyFunnel then return end
	if name == "FirstPet" or name == "FiveMinutes" or name == "TenMinutes" then
		if self:queue("recordStep", name) then return end
		self:recordStep(name)
	end
end
function FirstSession:recordStep(name)
	if self.v3 then self:advanceV3(FirstSession.V3Steps[name]) end
end

-- v4: seconds since the session object was made.
function FirstSession:age()
	return math.max(0, math.floor(self.clock() - (self.startedAt or self.clock())))
end
-- Roblox's custom-field shape for the real call; the specs' sink sees the plain array.
function FirstSession:pack(fields)
	if self.sink then return fields end
	return Economy.customFields(fields)
end
function FirstSession:v4Fields(extra)
	local ok, arm = pcall(self.arm)
	return { if ok and type(arm) == "string" then arm else "base", extra }
end
-- v4: a beat (the hook names in V4Beats; anything else is ignored). Once per session: the custom event, then, for the
-- forced beats, the chain step (held and flushed in order, like v3).
-- detail (slice 4, optional): a third field (the FavResult beat's result).
function FirstSession:beat(hook, detail)
	if not self.v4 then return false end
	local name = FirstSession.V4Beats[hook]
	if not name or self.beats[name] then return false end
	self.beats[name] = true
	if not v4Timer[hook] then self.lastBeat = name end
	local fields = self:v4Fields()
	local event = self:v4Fields(name)
	if type(detail) == "string" then table.insert(event, detail) end
	self:emit("event", FirstSession.V4Event, self:age(), self:pack(event))
	local step = FirstSession.V4Chain[hook]
	if step then self:advanceV4(step, fields) end
	return true
end
function FirstSession:advanceV4(step, fields)
	if self.chain4[step] then return false end
	if step > 1 and not self.chain4[step - 1] then self.held4[step] = fields;return false end
	repeat
		local f = self.held4[step] or fields
		self.held4[step] = nil
		self.chain4[step] = true
		self:emit("funnel", FirstSession.V4Funnel, tostring(self.player.UserId or "first"), step, FirstSession.V4ChainNames[step], self:pack(f))
		step += 1
	until not self.held4[step]
	return true
end
-- v4: the LeftAt event for the PlayerRemoving handler to log at once (Economy.eventNow): name, value (session seconds),
-- fields {arm, last beat}. Nil when v4 is off.
function FirstSession:leftAt()
	if not self.v4 then return nil end
	return FirstSession.V4LeftAt, self:age(), self:v4Fields(self.lastBeat or "none")
end

return FirstSession
