-- Onboarding guardrails (artifacts/qa-2026-11-29-beta52/ONBOARDING-GUARDRAILS.md P0 2 and P1 6; Spencer: "we need to
-- make sure there's safe guardrails for onboarding non completion etc, no soft blocking"). Server-only and pure: the
-- host (init.server) feeds it the save, the bits it holds and the play time, and writes what it answers through the
-- coach and teach queue (Hatching.coachMark), the same OR-only write every lesson uses. It owns no remote and no save.
--
--   The course    open on a save that owns a pet, is owed the gift chain or the welcome gift (a new save, beta only) and
--                 is not graduated (`done`). Nothing here runs on any other save.
--   The ladder    hi (Pet the Bear) -> tuck (the nest egg, only with the nest on) -> tour (the deck) -> allset (the need
--                 bubbles over) -> gifts. Read from the save, so a rejoin resumes where the save is.
--   Tuck waiver   the tuck step owed (hi done, the egg not tucked) for TuckAfter s of play, or TuckParks parked leads:
--                 TeachMarks `tuckWaived`, so the gifts, All set and the welcome gift go on. The nest is untouched.
--   Watchdog      StallAfter s of play with no step advanced (the progress score unchanged), or the StallSessions-th
--                 session stuck on one step: the course ends (`done`, `needs` and `tuckWaived` in one write) and the
--                 welcome gift owed is paid (HatchProgress.welcomeGift, exactly once by its own receipt).
--   Stuck marks   a session that spent StallMinimum s of play on a step marks it in teachParked (TeachMarks.Stalls).
--   The new order (beta 60, Onboard `order3`, PLAN-ONBOARD-ORDER): hi -> tour (the egg machine's gift counts inside it,
--                 through the score) -> tuck -> stamp (the stamp book) -> allset -> gifts. Stamp waiver: the stamp step owed
--                 for StampAfter s of play, or StampParks ignored pointers this session: TeachMarks `stampWaived`.
--                 Tour waiver (beta 60 review): the tour step owed for TourAfter s of play, or TourParks ignored deck
--                 invites or pointers this session: TeachMarks `tourWaived` (the tuck and the stamp book wait behind it).
-- Retention slice 4 (SLICE4-PLAN, architect review; ctx.order4, built on order3): hi -> tuck (the first gift comes inside
--                 it, through the score) -> tour -> stamp -> allset -> gifts. The tuck's clock (TuckAfter) counts only once
--                 the Outfit gift is given or none can come (ctx.outfitWaiting false): the walk, crank and reveal never
--                 waive it before the Bonus Egg card shows (capped: after OutfitWaitMax s on the step it counts anyway).
--                 Every other rule is order3's.
-- The onboarding cuts (PLAN-ONBOARD-CUTS, ctx.deck: Onboard `tourplay` on and the board on the deck): the tour now leaves the
--                 player on a live round, so once the tour is behind the save every clock here waits while they play (else
--                 a few rounds would waive the tuck and skip the Bonus Egg). The tour step's own clock still runs there.
-- "Play" is time in the server with the window focused (the client says when it is not: alt-tab never counts).
local Shared=game:GetService("ReplicatedStorage").Shared
local Coach=require(Shared.CoachMarks)
local Teach=require(Shared.TeachMarks)
local Gifts=require(Shared.GiftEggs)
local Gift=require(Shared.WelcomeGift)
local Guard={}
Guard.__index=Guard
Guard.TuckParks=2     -- parked leads to the nest this session
Guard.TuckAfter=300   -- s of play on the tuck step (5 minutes)
Guard.OutfitWaitMax=600 -- s on the tuck step after which order4's outfitWaiting pause ends (the clock counts anyway)
Guard.StallAfter=1200 -- s of play with no step advanced (20 minutes)
Guard.StallSessions=3 -- the third session stuck on one step ends the course
Guard.StallMinimum=60 -- s of play on a step before this session counts as stuck on it
Guard.MaxDt=1         -- one tick counts at most this much (a stalled server never jumps a clock)
Guard.Ladder=table.freeze({"hi","tuck","tour","allset"})
Guard.Ladder3=table.freeze({"hi","tour","tuck","stamp","allset"}) -- Onboard `order3`
Guard.Ladder4=table.freeze({"hi","tuck","tour","stamp","allset"}) -- retention slice 4 (`order4`, with order3)
Guard.StampParks=2    -- ignored stamp pointers this session (the client's "park:stamp")
Guard.StampAfter=180  -- s of play on the stamp step (3 minutes)
Guard.TourParks=math.huge -- beta 64 row 3: ignored deck invites never waive the lesson; was 2     -- ignored deck invites or deck pointers this session (the client's "park:tour"), order3 only
-- Beta (64) row 3 (Spencer: "we shouldn't be able to close the free egg! ... so we can't skip onboarding / And the game
-- one too"): ignoring the deck invite no longer waives the lesson (TourParks off), and the time waiver is a stuck guard
-- only: 10 minutes on the step (the gift now waits at the machine, so 3 minutes could pass before the deck shows).
Guard.TourAfter=600   -- s of play on the tour step (10 minutes), order3 only

-- ctx = {nest (the nest is on in this world), coach (coach bits held, not saved yet), teach (teach bits the same),
--        parked (teachParked bits the same), order3 (Onboard `order3` on: the new order), order4 (slice 4: the save's arm
--        is order4, order3 on), outfitWaiting (slice 4: the Outfit gift can still come), deck (the onboarding cuts: on the deck, `tourplay` on)}. HatchProgress.guardContext
--        builds it for every server site.
local function masks(state,ctx)
	ctx=ctx or {}
	return Coach.merge(state.coachMask,ctx.coach),Teach.merge(state.teachMask,ctx.teach),Teach.merge(state.teachParked,ctx.parked)
end
-- Is the course open on this save?
function Guard.open(state,ctx)
	if type(state)~="table"or(tonumber(state.inventoryMask)or 0)<=0 then return false end
	local _,teach=masks(state,ctx)
	if Teach.has(teach,"done")then return false end
	if Coach.veteran(tonumber(state.totalWins)or 0)then return false end
	return Gifts.owed(state)or Gift.owed(state)
end
-- The facts the ladder reads.
function Guard.facts(state,ctx)
	ctx=ctx or {}
	local coach,teach=masks(state,ctx)
	local stats=type(state.stats)=="table"and state.stats or {}
	local rounds=tonumber(stats.rounds)or 0
	local view=Gifts.read(state)
	local records,seen=0,0
	for _,r in pairs(view.records or {})do
		records+=1
		if type(r)=="table"and r.seen==true then seen+=1 end
	end
	return{
		hi=Coach.has(coach,"needHi")or state.lastPetAward~=nil,
		tucked=ctx.nest==false or Teach.tucked(state,ctx.teach),
		tour=Teach.has(teach,"deckTour")or rounds>=1 or Teach.has(teach,"tourWaived"),
		allset=Teach.has(teach,"needs"),
		stamp=Teach.stamped(state,ctx.teach),
		records=records,seen=seen,rounds=math.min(rounds,Gifts.ToyRounds),
	}
end
-- The step the save is on now ("hi", "tuck", "tour", "stamp" (order3), "allset", "gifts"), or nil with the course closed.
function Guard.step(state,ctx)
	if not Guard.open(state,ctx)then return nil end
	local f=Guard.facts(state,ctx)
	if type(ctx)=="table"and ctx.order3==true then
		for _,step in ipairs(if ctx.order4==true then Guard.Ladder4 else Guard.Ladder3)do
			local fact=if step=="tuck"then f.tucked else f[step]
			if not fact then return step end
		end
		return "gifts"
	end
	if not f.hi then return "hi"end
	if not f.tucked then return "tuck"end
	if not f.tour then return "tour"end
	if not f.allset then return "allset"end
	return "gifts"
end
-- Every fact the course moves forward on, as one number: any change is a step advanced.
function Guard.score(state,ctx)
	local f=Guard.facts(state,ctx)
	local n=0
	for _,key in ipairs({"hi","tucked","tour","allset"})do if f[key]then n+=1 end end
	if type(ctx)=="table"and ctx.order3==true and f.stamp then n+=1 end
	return n+f.records+f.seen+f.rounds
end
-- At join: the save already spent StallSessions-1 sessions stuck on the step it is on (this is the next one).
function Guard.stuckAtJoin(state,ctx)
	local step=Guard.step(state,ctx)
	if not step or Teach.Stalls[step]==nil then return false end
	local _,_,parked=masks(state,ctx)
	return Teach.stallCount(parked,step)>=Guard.StallSessions-1
end
-- The bits that end the course: graduated, the need bubbles over, the tuck waived.
function Guard.endBits()return bit32.bor(Teach.doneBits(),Teach.bit("tuckWaived"),Teach.bit("stampWaived"),Teach.bit("tourWaived"))end

-- ── The session tracker ───────────────────────────────────────────────────────────────────────────────────────────
function Guard.new()
	return setmetatable({idle=0,tuckFor=0,parks=0,stampFor=0,stampParks=0,tourFor=0,tourParks=0,score=nil,step=nil,stepFor=0,marked={},waived=false,
		stampWaived=false,tourWaived=false,ended=false,joined=false},Guard)
end
-- A lead to the nest was parked (the client's LeadParked event); counted only while the tuck is owed.
function Guard:parked(state,ctx)
	if Guard.step(state,ctx)=="tuck"then self.parks+=1 end
end
-- Beta 60 (`order3`): a stamp pointer was ignored (the client's "park:stamp"); counted only while the stamp is owed.
function Guard:stampParked(state,ctx)
	if Guard.step(state,ctx)=="stamp"then self.stampParks+=1 end
end
-- Beta 60 review (`order3`): a deck invite or deck pointer was ignored ("park:tour"); counted only while the tour is owed.
function Guard:tourParked(state,ctx)
	if type(ctx)=="table"and ctx.order3==true and Guard.step(state,ctx)=="tour"then self.tourParks+=1 end
end
-- One tick: dt of server time, playing (focused and in the game). -> actions {join, waive, waiveTour, waiveStamp, stall = step, graduate}, each
-- at most once a session; nil when there is nothing to do.
function Guard:tick(dt,state,ctx,playing)
	if self.ended or type(state)~="table"then return nil end
	local step=Guard.step(state,ctx)
	if not step then self.step,self.stepFor=nil,0;return nil end
	local out=nil
	local function act(key,value)out=out or {};out[key]=if value==nil then true else value end
	if not self.joined then
		self.joined=true
		if Guard.stuckAtJoin(state,ctx)then self.ended=true;act("graduate","sessions");return out end
	end
	dt=if type(dt)=="number"and dt==dt then math.clamp(dt,0,Guard.MaxDt)else 0
	if playing~=true then dt=0 end
	if type(ctx)=="table"and ctx.deck==true and Guard.facts(state,ctx).tour then dt=0 end -- the onboarding cuts
	local score=Guard.score(state,ctx)
	if score~=self.score then self.score=score;self.idle=0 else self.idle+=dt end
	if step~=self.step then self.step,self.stepFor=step,dt else self.stepFor+=dt end
	if Teach.Stalls[step]~=nil and not self.marked[step]and self.stepFor>=Guard.StallMinimum then
		self.marked[step]=true
		act("stall",step)
	end
	if step=="tuck"then
		-- slice 4: order4's tuck clock waits for the Outfit gift (given, or none can come)
		-- code review: the pause is capped (Guard.OutfitWaitMax s on the step), so a gift that never comes cannot hold it
		local paused=type(ctx)=="table"and ctx.order4==true and ctx.outfitWaiting==true and self.stepFor<Guard.OutfitWaitMax
		if not paused then self.tuckFor+=dt end
		if not self.waived and(self.parks>=Guard.TuckParks or self.tuckFor>=Guard.TuckAfter)then
			self.waived=true
			act("waive")
		end
	end
	if step=="tour"and type(ctx)=="table"and ctx.order3==true then
		self.tourFor+=dt
		if not self.tourWaived and(self.tourParks>=Guard.TourParks or self.tourFor>=Guard.TourAfter)then
			self.tourWaived=true
			act("waiveTour")
		end
	end
	if step=="stamp"then
		self.stampFor+=dt
		if not self.stampWaived and(self.stampParks>=Guard.StampParks or self.stampFor>=Guard.StampAfter)then
			self.stampWaived=true
			act("waiveStamp")
		end
	end
	if self.idle>=Guard.StallAfter then
		self.ended=true
		act("graduate","idle")
	end
	return out
end
return Guard
