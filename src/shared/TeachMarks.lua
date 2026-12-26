-- The lessons remembered (artifacts/qa-2026-11-27-beta42/TEACH-MORE-BRIEF.md section 3, ARCH-REVIEW-TEACH; Spencer's beta
-- 42 note 8: "we also need to remember when a player has completed the onboarding so they dont have to repeat it on every
-- update"). Shared and pure: the server validates, latches and stores the bits, the client reads them.
--
-- Save fields (hatching v11, no version bump), both CoachMarks' rules exactly: optional and tolerant (missing reads 0, a
-- malformed value is dropped at load, never a failed load), OR-only, any integer 0..2^31-1 valid (bits a later build adds
-- are kept). Older servers keep both: `transact` and `acquire` clone the whole previous root and `valid()` ignores keys it
-- does not know. A save rebuilt from scratch loses them: at worst a repeat lesson.
--   teachMask    one bit per lesson, tour and tip (a latch: set the first time its fact is true), `done` (graduated) and
--                `needs` (the Bear's need bubbles are over: only BearNeeds honours it)
--   teachParked  two bits per lesson, a thermometer of the sessions it was ignored in (ARCH-REVIEW-TEACH 10); the third
--                ignored session latches the lesson itself in teachMask
-- Written only inside HatchProgress (Hatching.coachMark with the coach bits, the fact-making transactions' latch, the
-- acquire backfill); the latch and the backfill run only while Onboard `teach` is on, so off leaves every save as it was.
local Coach=require(script.Parent.CoachMarks)
local Teach={}

-- Bit order is saved data: never renumber, only append.
Teach.Bits=table.freeze({
	dress=0,deck=1,menu=2,park=3,dash=4,          -- the five lessons built in part 2 (their latches)
	deckTour=5,tipChain=6,tipNext=7,tipGoal=8,    -- the first field round's tour and its three tips
	level=9,quests=10,reset=11,snacks=12,stats=13,wardrobe=14,
	parked1=15, -- reserved, unused
	done=16,    -- graduated: no lesson, tour or lesson tip again, in this build or any later one
	needs=17,   -- the need bubbles are over (ARCH-REVIEW-TEACH 3: "You're all set!" is not graduation)
	bonusEgg=18, -- beta (51) note 6: the Bonus Egg's card after the first tuck was shown (once a save)
	-- Onboarding guardrails (qa-2026-11-29-beta52): the tuck no longer holds anything back (the server's own latch: two
	-- parked leads or TuckAfter s of play, Skip the tips, the watchdog). Read whatever the switches say: the gift chain,
	-- the welcome gift and the guide count it as tucked. The nest itself is untouched (a later tuck still works).
	tuckWaived=19,
	-- Beta 60 rows 12 and 13 (Onboard `order3`, PLAN-ONBOARD-ORDER): the stamp book lesson seen to its end (stamp 1, or the
	-- "A new stamp every day!" ring), and the server's own waiver of it (StampAfter s of play or two ignored pointers).
	stampBook=20,
	stampWaived=21,
	-- Beta 60 review (`order3`): the server's own waiver of the deck tour (TourAfter s of garden play, or two ignored deck
	-- invites), since the tuck and the stamp book now wait behind the tour. Counts as the tour seen; never the client's.
	tourWaived=22,
	-- Retention slice 3 (SLICE3-BRIEF R4, Onboard `gifthere`): "Egg time!", the first walk to the machine at the first
	-- affordable egg, once per save. eggTime: done (the machine opened from it, Stars already spent, or ignored in two
	-- sessions); eggTimeParked: ignored once (it comes back next session, once). Taken after graduation (AfterDone).
	eggTime=23,
	eggTimeParked=24,
	-- Retention slice 4 (SLICE4-PLAN 4, Onboard `order4`): the Favourite prompt was shown (FavPrompt marks it on show,
	-- before Roblox's prompt, so it never repeats once saved). Once per save.
	favAsked=25,
	-- Retention slice 7 (SLICE7-PLAN 7.2 offer 1, Onboard `invite`): the "Show a friend your new pal?" card after an arrival
	-- hatch was shown (InviteClient marks it on show; never when the invite cannot be sent). Once per save, after the course.
	inviteAsked=26,
	-- A simpler start (Shared.Unlocks, Onboard `unlocks`): this save sees every side system from the start: a player from
	-- before it (set once at load, HatchProgress) or a test save (/unlockall). The server's own; never the client's.
	allOpen=27,
})
-- Slice 3 (architect review 5): latches the server takes whatever `teach` says and after `done` (graduation refuses
-- every other latch): "Egg time!" mostly comes after the course. Each id names the Onboard part that gates it (slice 7,
-- architect review 7.1: per id, so `inviteAsked` follows `invite`, never `gifthere`); Teach.afterDoneOpen asks it.
-- Slice N1 (artifacts/qa-2026-12-15-beta89/SLICE-N1-PLAN.md 2): "Egg time!"'s latches ride `eggtime` (Onboard.eggTimeOn:
-- the gift chain and the egg corner), no longer `gifthere`, which now ships off.
Teach.AfterDone=table.freeze({eggTime="eggtime",eggTimeParked="eggtime",inviteAsked="invite"})
-- Is the after-done latch `id` open now (its own gate on)? Unknown ids: no. `eggtime` is Onboard.eggTimeOn (slice N1),
-- `gifthere` Onboard.giftHereOn, any other gate is Onboard.on(gate). Required lazily: this module stays pure.
function Teach.afterDoneOpen(id)
	local gate=Teach.AfterDone[id]
	if type(gate)~="string"then return false end
	local ok,on=pcall(function()
		local Onboard=require(script.Parent.Onboard)
		if gate=="eggtime"then return Onboard.eggTimeOn()end
		if gate=="gifthere"then return Onboard.giftHereOn()end
		return Onboard.on(gate)
	end)
	return ok and on==true
end
-- Every lesson the course holds, in order. Graduation "finished" is every one of these latched (or its feature off on that
-- place): a lesson a later build adds reaches players still in the course only.
-- Beta 44 (ONBOARD-SIMPLIFY-BRIEF 4): the course is the deck tour; everything after it is a Things to do row. The other
-- lessons' bits stay (never renumbered) and are still read where they were saved.
Teach.Course=table.freeze({"deckTour"})
-- Beta 60 (Onboard `order3`): the course is the deck tour, then the stamp book (the tuck and its Bonus Egg card between).
-- Course stays the off path's list exactly.
Teach.Course3=table.freeze({"deckTour","stampBook"})
function Teach.course(order3)return if order3==true then Teach.Course3 else Teach.Course end
-- The lessons that can be ignored (parked), each with its slot in teachParked (bits 2*slot and 2*slot+1). The tour and the
-- level step never park (they wait for the player); tips never ask.
Teach.Parkable=table.freeze({dress=0,reset=1,deck=2,menu=3,quests=4,park=5,dash=6,snacks=7,stats=8,wardrobe=9})
-- Beta 60 (`order3`): an ignored stamp pointer is told to the server ("park:stamp") but has no thermometer slot (the
-- last free pair is the stamp's stall): OnboardGuard counts them this session toward `stampWaived`.
Teach.GuardParks=table.freeze({stamp=true,tour=true}) -- tour: an ignored deck invite or deck pointer (beta 60 review)
Teach.ParkSessions=3 -- ignored in this many sessions: latched (a garden-only player would get it forever)
Teach.MovedOn=12     -- saved stats.rounds at or above this: graduated ("moved on"; a play count, not a clock)
Teach.Reasons=table.freeze({finished=true,skipped=true,veteran=true,movedOn=true})
Teach.ClientReasons=table.freeze({finished=true,skipped=true}) -- the server decides veteran and moved on itself
Teach.Max=Coach.Max

local integer=Coach.integer
Teach.integer=integer
function Teach.valid(state)
	return(state.teachMask==nil or integer(state.teachMask))and(state.teachParked==nil or integer(state.teachParked))
end
function Teach.sanitize(value)return if integer(value)then value else nil end
function Teach.mask(value)return if integer(value)then value else 0 end
function Teach.bit(id)
	local index=Teach.Bits[id]
	return if index then 2^index else nil
end
function Teach.has(mask,id)
	local b=Teach.bit(id)
	return b~=nil and bit32.band(Teach.mask(mask),b)~=0
end
function Teach.with(mask,id)
	local b=Teach.bit(id)
	if not b then return Teach.mask(mask)end
	return bit32.bor(Teach.mask(mask),b)
end
function Teach.merge(a,b)return bit32.bor(Teach.mask(a),Teach.mask(b))end
function Teach.covers(mask,bits)
	bits=Teach.mask(bits)
	return bit32.band(Teach.mask(mask),bits)==bits
end
-- Beta 44 (ARCH-REVIEW-SIMPLIFY 5): graduating with a reason ends the need bubbles in the same write (the server refuses
-- every teachMark after `done`, so `needs` could never follow it).
function Teach.doneBits()return bit32.bor(Teach.bit("done"),Teach.bit("needs"))end
-- Latches the server takes only while the board is on the deck (ARCH-REVIEW-SIMPLIFY 6: the tour stands in for a round
-- in the welcome gift).
Teach.OnDeck=table.freeze({deckTour=true})
-- A latch the client may ask for by name: a known id, never `done` (asked with a reason), the reserved bit, the
-- server's own waivers or `allOpen`.
function Teach.validId(id)
	return type(id)=="string"and #id<=20 and Teach.Bits[id]~=nil and id~="done"and id~="parked1"and id~="tuckWaived"and id~="stampWaived"and id~="tourWaived"and id~="allOpen"
end
-- The teachMark request (a string): "<id>", "done:<finished|skipped>" or "park:<lesson>".
-- -> {kind = "mark" | "done" | "park", id, reason}, or nil.
function Teach.parse(value)
	if type(value)~="string"or #value>32 then return nil end
	local reason=string.match(value,"^done:(%a+)$")
	if reason then return if Teach.ClientReasons[reason]then {kind="done",id="done",reason=reason}else nil end
	local parked=string.match(value,"^park:(%a+)$")
	if parked then return if Teach.Parkable[parked]~=nil or Teach.GuardParks[parked]then {kind="park",id=parked}else nil end
	if Teach.validId(value)then return {kind="mark",id=value}end
	return nil
end
-- The switch: requests are refused while Onboard `teach` is off (required lazily: this module stays pure in specs).
function Teach.allows()
	local ok,on=pcall(function()return require(script.Parent.Onboard).on("teach")end)
	return ok and on==true
end

-- ── The ignore thermometer ─────────────────────────────────────────────────────────────────────────────────────────
function Teach.parkCount(parked,id)
	local slot=Teach.Parkable[id]
	if slot==nil then return 0 end
	local m=Teach.mask(parked)
	return(if bit32.band(m,2^(2*slot))~=0 then 1 else 0)+(if bit32.band(m,2^(2*slot+1))~=0 then 1 else 0)
end
-- One more ignored session for `id`: -> parkBits, teachBits (one of them 0). The third latches the lesson.
function Teach.parkStep(parked,id)
	local slot=Teach.Parkable[id]
	if slot==nil then return 0,0 end
	local n=Teach.parkCount(parked,id)
	if n+1>=Teach.ParkSessions then return 0,Teach.bit(id)end
	local m=Teach.mask(parked)
	local low=2^(2*slot)
	return(if bit32.band(m,low)==0 then low else 2^(2*slot+1)),0
end

-- ── The stuck-step thermometer (onboarding guardrails: the watchdog) ────────────────────────────────────────────────
-- Two bits per onboarding step in teachParked, after the lessons' slots (bits 20 to 27): the sessions that spent
-- Stall.minimum s on that step without passing it. The third such session ends the course (OnboardGuard). OR-only like the
-- lessons' own, so an older build keeps them.
Teach.Stalls=table.freeze({hi=10,tuck=11,tour=12,allset=13,stamp=14}) -- stamp (beta 60, `order3`): bits 28 and 29, the last pair
function Teach.stallCount(parked,step)
	local slot=Teach.Stalls[step]
	if slot==nil then return 0 end
	local m=Teach.mask(parked)
	return(if bit32.band(m,2^(2*slot))~=0 then 1 else 0)+(if bit32.band(m,2^(2*slot+1))~=0 then 1 else 0)
end
-- The bit one more stuck session on `step` sets (0 when both are set or the step is unknown).
function Teach.stallBit(parked,step)
	local slot=Teach.Stalls[step]
	if slot==nil then return 0 end
	local m=Teach.mask(parked)
	local low,high=2^(2*slot),2^(2*slot+1)
	if bit32.band(m,low)==0 then return low end
	if bit32.band(m,high)==0 then return high end
	return 0
end

-- ── Facts read from the save ───────────────────────────────────────────────────────────────────────────────────────
function Teach.painted(state)
	for _,row in pairs(type(state.petHues)=="table"and state.petHues or {})do
		if type(row)=="table"then
			for _,channel in pairs(row)do
				if type(channel)=="table"then for _,n in pairs(channel)do if type(n)=="number"and n>0 then return true end end end
			end
		end
	end
	-- Beta 54 code review: with the colour system (rack_colours) the Paint key and lesson A save a worn pick (paintWear,
	-- rack.paint.worn[pet].main), never a dose; a worn body colour other than "original" counts as painted too.
	local rack=type(state.rack)=="table"and state.rack or nil
	local paint=rack and type(rack.paint)=="table"and rack.paint or nil
	for _,row in pairs(paint and type(paint.worn)=="table"and paint.worn or {})do
		if type(row)=="table"and type(row.main)=="string"and row.main~=""and row.main~="original"then return true end
	end
	return false
end
-- A pot used on a pet at some point (a saved hueUse receipt that was not the Reset Hue; the ring keeps the latest).
function Teach.potUsed(state)
	for _,r in pairs(type(state.hueItemReceipts)=="table"and state.hueItemReceipts or {})do
		if type(r)=="table"and type(r.quote)=="table"and r.quote.action=="hueUse"and r.itemId~=nil and r.itemId~="reset"then return true end
	end
	return false
end
function Teach.snacked(state)
	for _,row in pairs(type(state.petBoosts)=="table"and state.petBoosts or {})do
		if type(row)=="table"then for _,queue in pairs(row)do if type(queue)=="table"and #queue>0 then return true end end end
	end
	return false
end
function Teach.raced(state)
	local dash=type(state.dash)=="table"and state.dash or nil
	for _,n in pairs(dash and type(dash.ribbons)=="table"and dash.ribbons or {})do if type(n)=="number"and n>0 then return true end end
	return false
end
function Teach.rounds(state)
	local stats=type(state.stats)=="table"and state.stats or {}
	return tonumber(stats.rounds)or 0
end
-- Owned a pet before the gift chain existed (or with its switch off): never owed it, so never in the course.
function Teach.veteran(state)
	if(tonumber(state.inventoryMask)or 0)<=0 then return false end -- a brand-new save is marked owed at its Bear
	local ok,view=pcall(function()return require(script.Parent.GiftEggs).read(state)end)
	if not ok or type(view)~="table"then return false end
	return view.owed~=true and view.broken~=true
end
-- The gift chain already gave a gift the tuck opens (the Outfit or the Paint record): onboarding guardrails' reconciliation.
function Teach.chainPastTuck(state)
	local g=type(state)=="table"and state.gifts or nil
	return type(g)=="table"and(type(g.outfit)=="table"or type(g.paint)=="table")
end
-- The tuck is done or waived: the nest says tucked (or an egg hatched), or the server's waiver is saved. `teach`: teach
-- bits held but not saved yet (optional).
function Teach.tucked(state,teach)
	if type(state)~="table"then return false end
	local nest=type(state.nest)=="table"and state.nest or nil
	if nest and(nest.tucked==true or((tonumber(nest.n)or 0)>=1))then return true end
	return Teach.has(Teach.merge(state.teachMask,teach),"tuckWaived")
end
-- Beta 60 (`order3`): the stamp book is behind the save: a stamp on the card (stamps >= 1), its lesson's latch, or the
-- server's waiver. `teach`: teach bits held but not saved yet (optional).
function Teach.stamped(state,teach)
	if type(state)~="table"then return false end
	if(tonumber(state.stamps)or 0)>=1 then return true end
	local m=Teach.merge(state.teachMask,teach)
	return Teach.has(m,"stampBook")or Teach.has(m,"stampWaived")
end
-- The need bubbles are over: a veteran's wins, or the guide's three truly done (Pet, Play, and the nest when there is one).
function Teach.needsOver(state)
	if Coach.veteran(tonumber(state.totalWins)or 0)then return true end
	local mask=state.coachMask
	if not(Coach.has(mask,"needHi")and Coach.has(mask,"needDeck"))then return false end
	return state.nest==nil or Coach.has(mask,"needNest")
end

-- The latches a write must carry (ARCH-REVIEW-TEACH 1): facts that can later turn false (Back to white, a boost used up,
-- a ribbon rolled off) and moved on. Called inside every HatchProgress transaction after its apply. -> bits added.
function Teach.latch(state)
	if type(state)~="table"then return 0 end
	local before=Teach.mask(state.teachMask)
	local m=before
	if Teach.painted(state)then m=Teach.with(m,"dress")end
	if Teach.snacked(state)then m=Teach.with(m,"snacks")end
	if Teach.raced(state)then m=Teach.with(m,"dash")end
	if Teach.rounds(state)>=Teach.MovedOn then m=Teach.with(m,"done")end
	if m==before then return 0 end
	state.teachMask=m
	return m-before
end
-- The load-time rules (ARCH-REVIEW-TEACH 2), inside the acquire callback: OR-only, idempotent, no write of their own.
-- opts (optional) = {order3 (Onboard `order3` on)}. -> bits added.
function Teach.backfill(state,opts)
	if type(state)~="table"then return 0 end
	state.teachMask=Teach.sanitize(state.teachMask)
	state.teachParked=Teach.sanitize(state.teachParked)
	local before=Teach.mask(state.teachMask)
	local m=before
	local rounds=Teach.rounds(state)
	local stats=type(state.stats)=="table"and state.stats or {}
	local function set(id,when)if when then m=Teach.with(m,id)end end
	set("done",Teach.veteran(state)or rounds>=Teach.MovedOn)
	set("dress",Teach.painted(state)or Teach.potUsed(state))
	set("menu",Coach.has(state.coachMask,"menuSeen"))
	set("park",(tonumber(stats.fetches)or 0)>0)
	set("dash",Teach.raced(state))
	set("snacks",Teach.snacked(state))
	-- onboarding guardrails (join-time reconciliation): a round won counts as the tour seen too
	local played=rounds>=1 or(tonumber(state.totalWins)or 0)>0
	set("deck",played)
	set("deckTour",played);set("tipNext",played);set("tipGoal",played)
	set("level",rounds>=2)
	set("quests",Coach.has(state.coachMask,"quests")or Coach.has(state.coachMask,"questDone"))
	-- the welcome gift paid: "You're all set!" was reached, so the need bubbles are over
	set("needs",Teach.needsOver(state)or(type(state.welcomeGift)=="number"and state.welcomeGift>0))
	-- a gift the tuck opens already given (Outfit or Paint): the tuck is behind the save, whatever its nest says now.
	-- Beta 60 (`order3`): not under the new order, where the gift comes at the hello, before the tuck (every new-order save
	-- would get its tuck waived on rejoin and lose the Bonus Egg's card); there a stamp on the card is the stamp book seen.
	if type(opts)=="table"and opts.order3==true then set("stampBook",(tonumber(state.stamps)or 0)>=1)
	else set("tuckWaived",Teach.chainPastTuck(state))end
	if m==before then return 0 end
	state.teachMask=m
	return m-before
end
-- Live release (2026-11-30, LIVE-RELEASE-PLAN step 4): a save that owned a pet before the gift chain and the welcome gift
-- were written (every v1203 live save: the Bear, no `gifts`, no `welcomeGift`) has graduated, on every switch. -> the
-- teachMask bits it must hold: `done` and `needs`, plus `deckTour` once a field round is saved; 0 for any other save (a
-- brand-new save, or one owed the chain or the +5 card, keeps its course). Pure; reads the save only, writes nothing.
-- HatchProgress's acquire ORs the result in at every load, NOT behind Onboard `teach` (backfill waits for OnboardConfig's
-- first ConfigService load, and a mass rejoin after a restart lands in that window).
function Teach.existingSave(state)
	if type(state)~="table"then return 0 end
	local owned=state.inventoryMask
	if type(owned)~="number"or owned~=owned or owned<=0 then return 0 end
	if state.gifts~=nil or state.welcomeGift~=nil then return 0 end
	local bits=Teach.doneBits()
	if Teach.rounds(state)>=1 then bits=Teach.with(bits,"deckTour")end
	return bits
end
-- Why a save is graduated now (for the TeachGraduated event), or nil.
function Teach.graduated(mask)return Teach.has(mask,"done")end

return table.freeze(Teach)
