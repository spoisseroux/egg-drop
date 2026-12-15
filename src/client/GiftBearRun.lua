-- Beta (64) row 2 (Spencer: "Free egg should be like above the egg machine? And the bear should run to it when we enter
-- the plaza area?"): while the course's first gift is owed (GiftChain's locked gift step), the player in the plaza
-- (EggCorner.Plaza studs of the hub's middle, flat) sends the Bear running to the egg machine, where it waits beside it
-- (EggCorner.bearSpot) until the gift is hatched. The run is the nest lead's (the server's GardenState:lead, petLead
-- {kind = "start", to = "machine"}): every player sees it, it arrives and bounces facing the machine, and the server
-- ends it by itself when the owner walks off (PetLead.Far) or gets far away.
-- Never stuck: a run the server does not take (no route, the lead switch off, a fence) is asked again Tries times with
-- a backoff, then the Bear just stays with the player for the session; no gift step, no plaza, the nest lead running,
-- or the pet already by the machine: nothing is asked. The gift step over (hatched, graduated, gone): "stop", only for
-- the lead this asked for, and the Bear follows as usual.
-- deps: on() (the lead switch), want() -> the locked gift step is up, root() -> the player's position, pet() -> the
--   pet's position, hub() -> the plaza's middle, spot() -> where the Bear waits (or nil: no machine), actor() (my
--   garden actor snapshot: lead = {seq, phase, lost}), send(body) (the petLead remote), plan(from, to, done(points))
--   (the trail's route; may yield), shape(points) -> points (NestLead's fit, path and keep-out pass), busy() -> another
--   lead runs (the nest's).
-- Retention slice 3 (SLICE3-PLAN.md 3.5): deps.anywhere (true: "Egg time!"'s run, `pullRun`) skips the plaza test, so the
--   Bear leads from wherever the player is.
-- Slice N1 (artifacts/qa-2026-12-15-beta89/SLICE-N1-PLAN.md 2, FABLE-CALLS.md Job 1): deps.anywhere may be a function,
--   asked each try (the first gift's "Come with me!" with `gifthere` off: the run starts where the petting ends, so the
--   line never sits over a Bear standing still); Run:able() tells GiftChain (deps.come) whether a run can still come.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Corner=require(Shared:WaitForChild("EggCorner"))
local Run={};Run.__index=Run
Run.Home=4             -- studs (flat): the pet this close to its spot needs no run
Run.Ack=3              -- s for the server's lead to show in the snapshot, else the start was refused
Run.Backoff=table.freeze({2,5,10}) -- s before each ask again after a refusal; past the last: given up this session
Run.MaxStarts=6        -- runs asked this session at most (a lead the server ended may be asked again)
Run.Again=2            -- s after a lead ended under it before another is asked
Run.PlanFor=6          -- s a route plan may take (pathfinding yields); longer counts as a refusal

local function flat(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end
local function call(fn,...)if fn then local ok,a,b=pcall(fn,...);if ok then return a,b end end;return nil end
-- Pure: is `at` in the plaza (within Corner.Plaza of `hub`, flat)? Beta (65) row 2: the rule lives in EggCorner
-- (Corner.inPlaza), shared with the gift bubble, which also holds it to Corner.PlazaLeave once in (`was`).
function Run.inPlaza(at,hub,was)
	return Corner.inPlaza(at,hub,was)
end
-- Pure: should a run be asked now? c = {want, root, hub, pet, spot, busy, anywhere}
function Run.wanted(c)
	if type(c)~="table"or c.want~=true or c.busy==true then return false end
	if typeof(c.pet)~="Vector3"or typeof(c.spot)~="Vector3"then return false end
	if c.anywhere~=true and not Run.inPlaza(c.root,c.hub)then return false end
	return flat(c.pet,c.spot)>Run.Home
end

-- The route's shaping, as the nest lead's (NestLead:start): the path preferred and its corners rounded, fitted to the
-- server's caps (PetLead.fit), then round the keep-outs. L: NestLead's deps (BearNeeds' leadDeps). -> shape(raw).
function Run.shapeWith(L)
	return function(raw)
		local NestLead=require(script.Parent:WaitForChild("NestLead"))
		local Lead=require(Shared:WaitForChild("PetLead"))
		local legOk=NestLead.legOk(L.segmentOk,L.solidOk)
		local points=Lead.fit(NestLead.shape(raw,call(L.paths),L.ground,legOk))
		if type(points)~="table"or #points<2 then return nil end
		local keepOut=call(L.keepOut)
		if type(keepOut)=="table"and #keepOut>0 then
			local cleared=Lead.around(points,keepOut,legOk,raw)
			if cleared then points=cleared end
		end
		return points
	end
end
-- Slice N1: does a run skip the plaza test now? deps.anywhere true, or a function that answers true.
function Run:anywhere()
	local any=self.d.anywhere
	if type(any)=="function"then return call(any)==true end
	return any==true
end
-- Slice N1: can the Bear still lead (the lead switch on, and this session's tries not given up)? GiftChain's deps.come.
function Run:able()
	if call(self.d.on)~=true then return false end
	if self.state~="idle"then return true end
	-- Code review N1: another lead holding the pet (the nest's) means no run now, so no "Come with me!" over a still Bear
	if call(self.d.busy)==true then return false end
	return self.retryAt~=math.huge and self.starts<Run.MaxStarts
end
function Run.new(deps)
	return setmetatable({d=deps,state="idle",tries=0,starts=0,retryAt=-math.huge,gen=0,seenSeq=0},Run)
end
-- The lead the server holds for my pet now, or nil.
function Run:lead()
	local actor=call(self.d.actor)
	local lead=type(actor)=="table"and actor.lead or nil
	return if type(lead)=="table"and type(lead.seq)=="number"then lead else nil
end
function Run:failed(now)
	self.tries+=1
	self.state="idle"
	self.retryAt=if self.tries>#Run.Backoff then math.huge else now+Run.Backoff[self.tries]
end
-- The gift is over (or the run is no longer wanted): stop only the lead this asked for.
function Run:stop()
	self.gen+=1
	local mine=self.state=="sent"or(self.state=="running"and(function()local l=self:lead();return l~=nil and l.seq==self.seq end)())
	if mine then call(self.d.send,{kind="stop"})end
	self.state="idle";self.seq=nil
end
function Run:ask(now,from,spot)
	self.gen+=1
	local mine=self.gen
	self.state,self.planAt="planning",now
	self.starts+=1
	local function done(points)
		if self.gen~=mine or self.state~="planning"then return end
		if type(points)=="table"and self.d.shape then points=call(self.d.shape,points)end
		if type(points)~="table"or #points<2 then self:failed(self.now or now);return end
		local before=self:lead()
		self.askedAbove=before and before.seq or self.seenSeq
		call(self.d.send,{kind="start",to="machine",route=points})
		self.state,self.sentAt="sent",self.now or now
	end
	if self.d.plan then
		local ok=pcall(self.d.plan,from,spot,done)
		if not ok then done(nil)end
	else done({from,spot})end
end
function Run:step(now)
	self.now=now
	local lead=self:lead()
	if lead and lead.seq>self.seenSeq then self.seenSeq=lead.seq end
	local want=call(self.d.want)==true and call(self.d.on)==true
	if not want then
		if self.state~="idle"then self:stop()end
		return self.state
	end
	if self.state=="planning"then
		if now-(self.planAt or now)>=Run.PlanFor then self.gen+=1;self:failed(now)end
	elseif self.state=="sent"then
		if lead and lead.seq>(self.askedAbove or 0)then self.state,self.seq="running",lead.seq
		elseif now-(self.sentAt or now)>=Run.Ack then self:failed(now)end
	elseif self.state=="running"then
		-- the server ended it (the owner walked off, a cheer, another lead): free to ask again a little later
		if not lead or lead.seq~=self.seq then self.state,self.seq="idle",nil;self.retryAt=math.max(self.retryAt,now+Run.Again)
		elseif lead.lost then
			-- Code review (beta 65): poofed off its route (a nudge far off it), the server's lead waits by the player for
			-- a new route that this run never sends, so it waited there forever. Ended: stop it, then ask again after
			-- Again (the backoff and the MaxStarts cap still apply).
			call(self.d.send,{kind="stop"})
			self.state,self.seq="idle",nil;self.retryAt=math.max(self.retryAt,now+Run.Again)
		end
	elseif self.state=="idle"and now>=self.retryAt and self.starts<Run.MaxStarts then
		local pet=call(self.d.pet)
		local spot=call(self.d.spot)
		if Run.wanted({want=true,root=call(self.d.root),hub=call(self.d.hub),pet=pet,spot=spot,busy=call(self.d.busy)==true,anywhere=self:anywhere()})then
			self:ask(now,pet,spot)
		end
	end
	return self.state
end
return Run
