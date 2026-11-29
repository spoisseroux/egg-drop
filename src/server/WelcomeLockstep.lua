-- The Welcome round on the client sim, server side (beta 54, artifacts/qa-2026-11-29-beta54/DECK-LAG-PLAN.md). The
-- round's balls run in lockstep (ClientSimHost / BoardRoundSim's Welcome mode); what stays on the server is here, as
-- init.server.lua's fixed-step Welcome block did it for today's path:
--   * step: once per server Heartbeat, on real time (whatever the client does): WelcomeState's clocks, the replay
--     nudge, the 240 s failsafe Bear, a grant still owed, and the idle demo (published as the folder attribute
--     WelcomeDemoDue = the demo's aim, which the client drops itself; after a desync fallback the server queues it);
--   * dropped: a drop the host applied (the demo, or the player's own);
--   * merged: the combo count from the server's own lockstep copy (merge.welcomeCombos), the grant at the target.
-- Nothing here touches the save; the grant is init.server.lua's grantWelcome. Today's path never calls this module.
local Lock = {}
Lock.DemoAttribute = "WelcomeDemoDue"
Lock.DemoRetry = 3 -- s a queued server-run demo drop may take to land before it may be tried again
Lock.FailsafeRetrySeconds = 10

local function setAttribute(folder, name, value)
	if folder and folder:GetAttribute(name) ~= value then folder:SetAttribute(name, value) end
end

-- deps: live() (the round itself is live: Board mode, not closing, the save usable), active() (live, no menu, the
-- window active), hasPet(), owed() (a grant still owed: rank >= 1 or a pending grant), grant(), record(name) (the
-- first-session funnel), serverInput(kind, value) (ClientSimHost.serverInput), now(), demoAim.
function Lock.step(board, dt, deps)
	local welcome = board.welcome
	if not welcome or deps.hasPet() then
		setAttribute(board.folder, Lock.DemoAttribute, nil)
		return
	end
	local live = deps.live()
	local active = live and deps.active()
	welcome:step(dt, active, live)
	if welcome:replayDue() then board.welcomeReplay = (board.welcomeReplay or 0) + 1 end
	-- The failsafe Bear (WelcomeState.GrantFailsafe s of round time), at most one try every 10 s.
	if live and welcome:failsafeDue() and not board.starterRunning
		and deps.now() - (board.welcomeFailsafeAt or -math.huge) >= Lock.FailsafeRetrySeconds then
		board.welcomeFailsafeAt = deps.now()
		deps.record("OnbFailsafeBear")
		deps.grant()
	end
	if deps.owed() then deps.grant() end
	-- The idle demo: due as today's ticket (active, idle DemoAfter s, no drop yet, never used).
	local due = active and welcome:demoTicket() ~= nil
	local lockstep = board.lockstep
	if lockstep and lockstep.serverRun then
		-- After a desync fallback the server runs the round: the demo is its own input, once.
		-- Beta 54 code review: the host may refuse the queued drop (contact gate, spawn space); one that has not landed
		-- after DemoRetry s is cleared (both flags) so the demo can try again and a real first drop is not logged as it.
		local drops = lockstep.host and lockstep.host.board and lockstep.host.board.drops or 0
		if board.welcomeDemoQueued and drops <= (board.welcomeDemoDrops or 0) and deps.now() - (board.welcomeDemoAt or 0) >= Lock.DemoRetry then
			board.welcomeDemoQueued, board.welcomeDemo = nil, nil
		end
		if due and not board.welcomeDemoQueued then
			board.welcomeDemoQueued, board.welcomeDemo = true, true
			board.welcomeDemoAt, board.welcomeDemoDrops = deps.now(), drops
			deps.serverInput("drop", deps.demoAim)
		end
		due = false
	else
		board.welcomeDemo = if due then true else nil
	end
	setAttribute(board.folder, Lock.DemoAttribute, if due then deps.demoAim else nil)
end

-- A drop the host applied. Returns true when it was the idle demo (the first drop while it was due).
function Lock.dropped(board, record)
	local welcome = board.welcome
	if not welcome then return false end
	if board.welcomeDemo and welcome.drops == 0 and not welcome.demoUsed then
		board.welcomeDemo = nil
		welcome.demoUsed = true
		welcome:acceptedDrop()
		setAttribute(board.folder, Lock.DemoAttribute, nil)
		record("OnbIdleDemo")
		return true
	end
	welcome:input()
	welcome:acceptedDrop()
	return false
end

-- A merge of the server's own lockstep copy: the combo count it carries (BoardRoundSim's welcomeCombos), the folder's
-- WelcomeCombos, and the grant once it reaches the round's target. Returns true for a Welcome merge.
function Lock.merged(board, merge, hasPet, grant)
	local welcome = board.welcome
	local target = welcome and welcome.combo
	if not target or hasPet then return false end
	local combos = math.min(if type(merge.welcomeCombos) == "number" then merge.welcomeCombos else welcome.combos or 0, target)
	if combos ~= welcome.combos then
		welcome.combos = combos
		setAttribute(board.folder, "WelcomeCombos", combos)
	end
	if combos >= target then grant() end
	return true
end

return Lock
