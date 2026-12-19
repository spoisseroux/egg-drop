-- Clip director v2 (artifacts/handoff-2026-12/CLIP-DIRECTOR-PLAN.md, "Version 2, Revision 1"): `/clip replay`, the best
-- chain of the round on the deck now, played again on the deck. A test tool: made by ClipDirector only (the beta place or
-- Studio) and on the launch strip list.
--   honest   the replay is the round itself: its first state, the queue slots the server revealed and this client's own
--            inputs, stepped by the same rules (BoardRoundSim). It plays only when the whole run lands on the live round's
--            exact hash (BoardLockstep.hash) and the server has confirmed the window's last tick.
--   record   a poll of ClientRoundDriver.round() (read only): a copy of a round's first state, and every `reveal` message
--            after it. The inputs are read later from the driver's own log (never trimmed).
--   play     the mirror's driver is swapped for a stand-in whose round is the replay; the deck draws it through its own
--            path (views, juice, HUD). The real round is paused the normal way and waits.
--   quiet    nothing is saved or sent by it but the pause and the resume: no drop or item (deck.tourHold), no coach bit
--            (the coach's send is a no-op, and the first-V lesson counts as learned for the replay).
--   exit     the real driver back, the real round drawn again, every value it moved put back.
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Shared=ReplicatedStorage:WaitForChild("Shared")
local Config=require(Shared.BoardConfig)
local RoundSim=require(Shared.BoardRoundSim)
local L=require(Shared.BoardLockstep)
local Coach=require(Shared.CoachMarks)

local Replay={}
Replay.Seconds=12       -- s of play in the take
Replay.PeakAt=4.5       -- s into the take the best merge lands
Replay.KeepSeconds=5    -- s of play between the copies the fast forward starts from
Replay.Clean=4          -- s at most for the driver to settle and the server to confirm the last ticks
Replay.Budget=.006      -- s of checking a frame
Replay.JackpotWorth=3   -- a jackpot counts as this many more chain steps
local FIXED=Config.FixedStep
local MAX_FRAME_STEPS=20
local R={};R.__index=R
Replay.R=R

-- Pure: the window [first, last] in ticks for a best merge at `peak`, inside [from, limit].
function Replay.window(peak,from,limit)
	local length=math.floor(Replay.Seconds*L.TicksPerSecond)
	local first=math.max(from,peak-math.floor(Replay.PeakAt*L.TicksPerSecond))
	if first+length>limit then first=math.max(from,limit-length)end
	return first,math.min(limit,first+length)
end
-- Pure: what a merge is worth as the clip's peak (nil: not worth a clip: a single merge).
function Replay.worth(merge)
	local chain=tonumber(merge.chain)or 1
	if merge.cleared then return chain+Replay.JackpotWorth end
	return if chain>=2 then chain else nil
end

-- d: driver (ClientRoundDriver), clock (default os.clock).
function Replay.new(d)
	return setmetatable({driver=d.driver,clock=d.clock or os.clock,rec=nil,play=nil},R)
end
-- Every frame: a round seen for the first time is copied. A Welcome round is not recorded.
function R:poll()
	local state=self.driver.round()
	if self.rec and self.rec.state==state then return end
	self.rec=nil
	if not state or state.host.welcome or state.host.over then return end
	self.rec={state=state,snap=RoundSim.snapshot(state.host),reveals={}}
end
-- The server's message as the driver gets it: a reveal after the copy is kept for it.
function R:message(kind,packet)
	local rec=self.rec
	if kind~="reveal"or not rec or type(packet)~="table"or packet.resetId~=rec.state.resetId or packet.run~=rec.state.run then return end
	table.insert(rec.reveals,RoundSim.snapshot(packet))
end

local function merged(host,events,notes)
	local tick=host.board.tick
	for _,m in ipairs(events.merges)do
		if(m.tier or 0)>=5 and not m.cleared and not notes.firstBig then notes.firstBig=tick end
		if(m.tier or 0)>notes.top then notes.top=m.tier;table.insert(notes.tops,{tick=tick,tier=m.tier})end
		local worth=Replay.worth(m)
		if worth then table.insert(notes.peaks,{tick=tick,worth=worth,chain=m.chain,tier=m.tier})end
	end
end
-- Every logged input due at the host's tick. -> the next index. each(input, ok, result) hears them.
local function due(host,log,index,each)
	local input=log[index]
	while input and input.tick<=host.board.tick do
		local ok,result=RoundSim.apply(host,input)
		if each then each(input,ok,result)end
		index+=1
		input=log[index]
	end
	return index
end

-- Pause the live round, check its recording and find the window. d: wait() (yields one frame), gone() -> bool (the take
-- was called off). -> plan, or nil and why (said to Spencer). The round stays paused: exit() or release() lets it go.
function R:prepare(d)
	local driver=self.driver
	self:poll()
	local rec=self.rec
	local state=driver.round()
	if not state or not rec or rec.state~=state then return nil,"start a round on the deck first"end
	if state.host.over then return nil,"that round is over (replay a round while it is still on the deck)"end
	if state.host.paused then return nil,"the round is paused (close the menu over the deck)"end
	self.held=true
	driver.pause(true)
	local function live()return driver.round()==state and not state.host.over end
	local from=self.clock()
	while true do
		if d.gone()or not live()then return nil,"the round ended"end
		driver.pause(true) -- a menu closing over the deck may have let it go
		local settled=state.host.paused and not state.want and not state.replay and #state.future==0
		if settled and(state.verified or -1)>=state.host.board.tick-2*L.HashTicks then break end
		if self.clock()-from>Replay.Clean then
			if not settled then return nil,"the deck is still catching up with the server, try again"end
			break
		end
		d.wait()
	end
	local last=state.host.board.tick
	local limit=math.min(last,state.verified or 0)
	local host=RoundSim.restore(rec.snap)
	for _,reveal in ipairs(rec.reveals)do L.applyReveal(host,0,reveal)end
	local log,index=state.log,1
	while log[index]and log[index].n<=host.lastN do index+=1 end
	local first=host.board.tick
	local keeps={{tick=first,host=RoundSim.snapshot(host),index=index}}
	local notes={top=2,tops={},peaks={},firstBig=nil}
	local every=math.floor(Replay.KeepSeconds*L.TicksPerSecond)
	local slice=self.clock()
	while true do
		index=due(host,log,index)
		if host.board.tick>=last or host.paused or host.over then break end
		local events=RoundSim.step(host)
		if not events then break end
		merged(host,events,notes)
		if host.board.tick-keeps[#keeps].tick>=every then
			table.insert(keeps,{tick=host.board.tick,host=RoundSim.snapshot(host),index=index})
		end
		if self.clock()-slice>Replay.Budget then
			d.wait()
			if d.gone()or not live()then return nil,"the round ended"end
			driver.pause(true) -- a menu closing meanwhile may not let it go
			slice=self.clock()
		end
	end
	if host.board.tick~=last or L.hash(host)~=L.hash(state.host)then
		return nil,"that round was corrected by the server, so it can't be replayed (play another)"
	end
	local best=nil
	for _,peak in ipairs(notes.peaks)do
		if peak.tick<=limit and(best==nil or peak.worth>=best.worth)then best=peak end
	end
	if not best then return nil,"no chain in this round yet (two merges in a row make one)"end
	local start,stop=Replay.window(best.tick,first,limit)
	local keep=keeps[1]
	for _,k in ipairs(keeps)do if k.tick<=start then keep=k end end
	local top=2
	for _,t in ipairs(notes.tops)do if t.tick<=start then top=t.tier end end
	return {state=state,keep=keep,start=start,stop=stop,best=best,top=top,
		bigAhead=notes.firstBig~=nil and notes.firstBig>start}
end

-- The replay takes the deck, still, on the window's first tick. ui: clientUI; jolt: the board's DeckMergeJolt (optional).
function R:enter(plan,ui,jolt)
	local driver,state,mirror=self.driver,plan.state,ui.mirror
	local host=RoundSim.restore(plan.keep.host)
	local index=plan.keep.index
	while true do
		index=due(host,state.log,index)
		if host.board.tick>=plan.start or host.paused or host.over then break end
		if not RoundSim.step(host)then break end
	end
	local play={plan=plan,ui=ui,jolt=jolt,index=index,acc=0,running=false,impacts={},
		state={host=host,resetId=state.resetId,run=state.run,revealed=state.revealed,hello=true,log={},unacked={}}}
	self.play=play
	local coach=ui.coach
	play.saved={driver=mirror.driver,ladder=ui.ladderState,bigOne=ui.bigOneSerial,tourHold=ui.deck and ui.deck.tourHold,
		syncPause=ui.syncPause,coachMask=coach and coach.mask,coachSeen=coach and coach.seen and table.clone(coach.seen),
		coachSend=coach and coach.options and coach.options.send}
	if ui.deck then ui.deck.tourHold=true end
	ui.syncPause=function()end -- a menu's close may not let the live round go
	if coach then
		if coach.options then coach.options.send=function()end end
		if coach.mask~=nil then coach.mask=Coach.with(coach.mask,"jackpotLearn")end
	end
	ui.ladderState={max=plan.top,v=0,jackpot=(host.clears or 0)>0}
	ui.bigOneSerial=if plan.bigAhead then nil else state.resetId
	self:fresh(host)
	-- the stand-in: only what the mirror asks of its driver
	mirror.driver={round=function()return play.state end,attach=driver.attach,
		alpha=function()return if play.running then math.clamp(play.acc/FIXED,0,1)else 1 end}
	mirror:release("Clip")
	mirror:adopt(play.state)
	mirror.lastDrops=host.board.drops -- no drop cue for the balls already down
	return true
end
-- The juice remembers the balls it has played: forget every one but those on this board now.
function R:fresh(host)
	local play=self.play
	local jolt=play.jolt
	if jolt and jolt.seen then table.clear(jolt.seen);table.clear(jolt.ring);jolt.cursor=0 end
	local aero=play.ui.aero
	if aero and aero.seen and aero.mark then
		table.clear(aero.seen)
		aero.seenCount=0
		for _,egg in ipairs(host.board.eggs)do aero:mark(egg.id)end
	end
end
function R:run()if self.play then self.play.running=true;self.play.acc=0 end end
-- Is the live round still the one under the replay?
function R:alive()
	local play=self.play
	return play~=nil and self.driver.round()==play.plan.state and not play.plan.state.host.over
end
-- One frame: the live round kept paused, the replay stepped at the deck's own pace to the window's end.
function R:step(dt)
	local play=self.play
	if not play then return end
	if not play.plan.state.host.paused then self.driver.pause(true)end
	if not play.running then return end
	local state,mirror,impacts=play.state,play.ui.mirror,play.impacts
	local host,log=state.host,play.plan.state.log
	play.acc=math.min(play.acc+dt*Config.Pace,FIXED*MAX_FRAME_STEPS)
	while play.acc>=FIXED do
		play.index=due(host,log,play.index,function(input,ok,result)mirror:input(state,input,ok,result)end)
		if host.board.tick>=play.plan.stop or host.paused or host.over then play.running=false;play.acc=0;return end
		mirror:beforeStep(state)
		local events=RoundSim.step(host,impacts)
		if not events then play.running=false;play.acc=0;return end
		mirror:afterStep(state,events,impacts)
		table.clear(impacts)
		play.acc-=FIXED
	end
end
-- The live round goes on (its pause let go the normal way).
function R:release(ui)
	if not self.held then return end
	self.held=false
	ui=ui or(self.play and self.play.ui)
	if ui and ui.syncPause then pcall(ui.syncPause)else self.driver.pause(false)end
end
-- Everything back: the deck draws the live round again, the saved values, then the pause let go.
function R:exit()
	local play=self.play
	if not play then return end
	play.running=false
	local ui,saved,mirror=play.ui,play.saved,play.ui.mirror
	local function put(fn)local ok,problem=pcall(fn);if not ok then warn("[Clip] replay: "..tostring(problem))end end
	put(function()
		mirror.driver=saved.driver
		mirror:release("Clip")
		local state=self.driver.round()
		if state then
			mirror:adopt(state)
			mirror.lastDrops=state.host.board.drops
			self:fresh(state.host)
		end
	end)
	-- a restart meanwhile has its own ladder already
	if self.driver.round()==play.plan.state then ui.ladderState,ui.bigOneSerial=saved.ladder,saved.bigOne end
	if ui.deck then ui.deck.tourHold=saved.tourHold end
	local coach=ui.coach
	if coach then
		if coach.mask~=nil then coach.mask=saved.coachMask end
		if saved.coachSeen then table.clear(coach.seen);for id,v in pairs(saved.coachSeen)do coach.seen[id]=v end end
		if coach.options then coach.options.send=saved.coachSend end
	end
	ui.syncPause=saved.syncPause
	self:release()
	self.play=nil
end

return Replay
