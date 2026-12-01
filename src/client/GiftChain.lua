-- The gift chain on the client (ONBOARDING-FUN-PASS section 2, Onboard "gifts"; GIFT-CHAIN-PLAN). After the Bear, the
-- pet has one idea at a time and every step ends in a hatch:
--   paint   1.5 s after the tuck: "A gift for you!" the free Paint Egg, cranked at the machine, the Bear painted
--   pull    Stars first cover an egg: "You can hatch an egg!" (their own Stars, their own egg; done on a paid pull)
--   toy     the free Toy Egg (two rounds after the Bear, or a later day): the Bear plays with it
--   park    "Let's go play!" to the Pet Park, "Throw it!" there, then "{pet} learned Fetch!" on the first fetch
--   dash    a later session, the park visited: "Race time!"; the first finish makes the Snack gift ready
--   snack   the free Snack Egg ("A snack for the racer!")
--   nest    the nest egg ready: "It's hatching!" (first on a return); it hatches by the built path
--   unseen  a gift given whose card was never closed (a rejoin): it comes out of the machine again, then its card
-- Rules (the brief): one at a time; never beside another prompt (the gate, the need bubble); after step 1, 3 minutes
-- clear of the last reveal and at most two a session; no timers, nothing expires. Ignored: one nudge (a hop, "For
-- you!"), then it parks. "x": parks at once, not asked again this session. A parked gift (and any gift ready that is not
-- the bubble's) shows as the ribbon on the machine, its "Free egg!" prompt and the Things to do row; a tap on the ribbon
-- or the row starts it. Veterans: no bubbles, only the ribbon, prompt and row. Off (no `gifts` in the snapshot): nothing.
-- The server decides what is ready (public.gifts); this only presents and asks. Pure rules first (spec-checked), then
-- the controller; init.client gives it the game as deps.
-- Onboarding part 2 (artifacts/qa-2026-11-27-beta40/ONBOARDING-P2-BRIEF.md section 1, ARCH-REVIEW-P2 2; Spencer's beta 40
-- note 5: "lets just click the machine and it says free egg"): the free eggs come out of the normal Hatch eggs screen.
-- The chip over the pet and "Turn it!" are gone. A tap on the bubble, the ribbon or the Things row only leads; at the
-- machine it opens the shop on the free egg (deps.openShop), whose "Hatch free!" sends the same ask (Chain:shopCrank).
-- An unseen gift skips the shop: the egg comes out again, then its card. With Onboard `teach` on, gift steps no longer
-- count toward the session's invites (three a session, 90 s clear of the last reveal) and the Dash invite drops its
-- "later session" condition.
-- Beta 60 rows 12 and 13 (artifacts/qa-2026-11-30-beta60/PLAN-ONBOARD-ORDER.md, Onboard `order3`): the egg machine's
-- gift comes at the hello (the server's GiftEggs.due), the deck invite follows it ("Let's learn to play!", also with no
-- gift given when none can come), and the toy, snack, park, Dash and nest invites are held, not dropped, until the course
-- ends (graduated).
-- Beta (61) row 2 (Spencer: "The free egg bubble ... can we just get rid of this? that free paint egg"): the Paint gift is
-- retired (GiftEggs.Retired, the server's rule). A `ready = "paint"` never becomes a step, a shop offer, the ribbon or the
-- Things row here either; an unseen Paint record (an older save's) still replays once. With no first gift given (rack
-- off, or an Outfit gift that can never come) the later steps open after the hello (Chain.facts `opened`).
-- Beta (64) row 3 (Spencer: "we shouldn't be able to close the free egg! Thing above the bear, so we can't skip onboarding
-- / And the game one too"): the course's own bubbles (Chain.Locked: the first gift and "Let's learn to play!", while
-- the course holds the later invites, `held`) have no "x" and never park: ignored, they hop again; a lead that strays
-- or stalls keeps its bubble; a tap on the deck invite or a refused crank rests it LockedRest s, never the session.
-- Beta (64) row 2: the first gift's bubble hangs over the egg machine (bubble.set's fourth argument, {locked, machine}).
-- Beta (66) (Spencer: "a free gift for you! took way too long to appear over the bears head after petting"): under
-- `order3` the Outfit gift the hello opens is ready here as soon as this client knows the hello (Chain.helloReady: the
-- live needHi bit, sent as the pet screen opens), not after the bit's save (a 10 s quiet window on the server) or the
-- pet award's DataStore write and a snapshot; it shows Chain.HelloBeat s after the garden is free (not PaintDelay); an
-- early ask the server still answers NotDue is asked again (Chain.retryAsk's `early`), never refused.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Coach=require(Shared:WaitForChild("CoachMarks"))
local GiftEggs=require(Shared:WaitForChild("GiftEggs")) -- beta (66): the server's own Outfit block (Chain.helloReady)
local Toys=require(Shared:WaitForChild("ToyCatalog"))
local LookEgg=require(Shared:WaitForChild("LookEggCatalog"))
local StatEgg=require(Shared:WaitForChild("StatEggCatalog"))
local Chain={};Chain.__index=Chain
Chain.PaintDelay=1.5 -- s after the Paint gift turns ready (the tuck toast)
Chain.NudgeAfter=8   -- s a bubble waits untapped before its one nudge
Chain.ParkAfter=8    -- s after the nudge: parked
Chain.Gap=180        -- s clear of the last reveal before the next invite (after step 1)
Chain.PerSession=2   -- invites a session after step 1
Chain.Near=12        -- studs from the machine: the bubble says "Open the egg machine!" (a tap opens the shop on the gift)
-- Beta (51) note 4 ("still no highlight or footprints to the egg machine on that step"): the Paint gift opens at the
-- nest, 12 to 16 studs from the machine, so "near" (Near, 12) was true from the first frame and no prints were ever
-- wanted. The prints now go on until PrintsNear studs from the machine's prompt point (GiftGuide's trail arrives at
-- GiftGuide.Arrive, inside it, so it never ends and restarts on the spot).
Chain.PrintsNear=6
Chain.Free=1         -- s free of every other prompt before a bubble shows
Chain.Stuck=table.freeze({cranking=45,reveal=180}) -- s: a phase that never ended lets the garden go
Chain.LeadPark=20    -- s of a gift's lead with no step closer to the machine: parked (code review: the guide resumes)
Chain.Progress=2     -- studs closer that count as heading there
Chain.Away=15        -- studs further than the closest point so far: walking away, parked
Chain.Locked=table.freeze({outfit=true,paint=true,deck=true}) -- beta (64) row 3: the course's steps (Chain.locked)
Chain.LockedRest=20  -- s a locked step rests after its tap (the deck invite) or a refused crank, then it asks again
-- Pure (code review): ask again after this reply? A giftEgg ask: a busy save, a throttle or a second ask while one
-- runs, a few times. A giftSeen: also Pending and RevealPending (another write or reveal first), so the card never
-- replays on the next join for want of a retry.
Chain.AskTries=4
Chain.SeenTries=6
-- Beta (66): an ask made on the client's own hello (`early`: Chain.facts predicted the gift ready before the snapshot
-- said so) is asked again on NotDue too, every EarlyGap s, EarlyTries times in all (the server's hello landing: the
-- queued needHi bit, or the pet award's write), so a fast tap at the machine never shows a refusal.
Chain.EarlyTries=8
Chain.EarlyGap=1.5
function Chain.retryAsk(status,reason,tries,early)
	local limit=if early==true then Chain.EarlyTries else Chain.AskTries
	if status=="Saved"or(tries or 0)>=limit then return false end
	return status=="Retrying"or reason=="Busy"or reason=="Throttled"or(early==true and reason=="NotDue")
end
-- Pure (beta (66)): the seconds before asking again after this reply.
function Chain.askGap(reason,early)return if early==true and reason=="NotDue"then Chain.EarlyGap else .8 end
function Chain.retrySeen(status,reason,tries)
	if status=="Saved"or(tries or 0)>=Chain.SeenTries then return false end
	return status=="Retrying"or reason=="Busy"or reason=="Throttled"or reason=="Pending"or reason=="RevealPending"or reason=="Retrying"
end
-- Pure (ARCH-REVIEW-P2 2): one key per gift record (its id, else kind and item).
function Chain.recordKey(record)
	if type(record)~="table"then return ""end
	if record.id~=nil then return tostring(record.id)end
	return tostring(record.kind)..":"..tostring(record.item)
end
-- Pure: does a giftEgg answer show the card? A Saved grant does; a Saved AlreadyGranted (a second ask, a replay) only
-- when its card was never shown this session and no gift card is up now, so a double press never shows a second card.
function Chain.showCard(packet,presented,open)
	if type(packet)~="table"or packet.status~="Saved"or type(packet.gift)~="table"then return false end
	if packet.reason~="AlreadyGranted"then return true end
	if open then return false end
	return not(type(presented)=="table"and presented[Chain.recordKey(packet.gift)]==true)
end
-- The daily rack (ROTATION-BRIEF 4, switch daily_rack): the server's order is then Outfit -> Paint -> Toy -> Snack. The
-- Outfit gift takes the Paint gift's place (the tuck, its words, its 1.5 s); the rest follows from `ready` as before.
Chain.Gifts=table.freeze({paint=true,toy=true,snack=true,outfit=true})
Chain.Retired=table.freeze({paint=true}) -- beta 61 row 2: never offered (an unseen record of it still replays)
Chain.Steps=table.freeze({
	outfit=table.freeze({head="onbGift.paint",sub="onbGift.paintSub",target="Eggs",gift="outfit"}),
	paint=table.freeze({head="onbGift.paint",sub="onbGift.paintSub",target="Eggs",gift="paint"}),
	toy=table.freeze({head="onbGift.toy",sub="onbGift.toySub",target="Eggs",gift="toy"}),
	snack=table.freeze({head="onbGift.snack",sub="onbGift.snackSub",target="Eggs",gift="snack"}),
	unseen=table.freeze({head="onbGift.waiting",sub="onbGift.waitingSub",target="Eggs"}),
	pull=table.freeze({head="onbGift.pull",sub="onbGift.pullSub",target="Eggs"}),
	park=table.freeze({head="onbGift.park",sub="onbGift.parkSub",target="Park"}),
	dash=table.freeze({head="onbGift.dash",sub="onbGift.dashSub",target="Dash"}),
	nest=table.freeze({head="onbGift.nest",sub="onbGift.nestSub",target="Nest"}),
	-- Beta 44 notes 5 and 11 (ONBOARD-SIMPLIFY-BRIEF 1, ARCH-REVIEW-SIMPLIFY 8; Onboard `teach`): while the deck lesson is
	-- next, the pet's own bubble (head only) invites to the deck; a tap opens it (the dock's Deck button wears the
	-- lesson's ring meanwhile).
	deck=table.freeze({head="teach.deckInvite",target="Deck"}),
})
-- Exempt from the gap and the session count: the first gift, and a gift already given.
Chain.Exempt=table.freeze({paint=true,outfit=true,unseen=true})
-- Onboarding part 2 (Onboard `teach`, ONBOARDING-P2-BRIEF 2 rules): every gift step is exempt; the invites (pull, park,
-- dash, nest) count, three a session, 90 s clear of the last reveal. Beta 44: the deck invite is exempt too.
Chain.Teach=table.freeze({exempt=table.freeze({paint=true,toy=true,snack=true,outfit=true,unseen=true,deck=true}),perSession=3,gap=90})
Chain.MaxDt=1 -- s: one step never adds more than this to a bubble's own clock (focus lost, a hitch)
-- Beta (50) note 3 ("Tap the machine isn't specific enough? Maybe we need footsteps to it, and to make the egg machine
-- glow"): while a gift's bubble is up (or its lead runs) the machine glows and the paw prints lead there (GiftGuide,
-- deps.guide). Pure: -> {glow, trail}. active: the chain's step; near: within PrintsNear of the machine (the prints'
-- end, beta (51) note 4; no longer the bubble's Near); showing: its bubble is drawn now.
-- Gifts only (an invite such as the pull leads on a tap, as before); never while the shop is open, it cranks or shows
-- its card, or it is parked; no prints at the machine (the glow is the way there).
Chain.GuidePhases=table.freeze({invited=true,nudged=true,leading=true})
function Chain.guideWant(active,near,showing)
	if type(active)~="table"or active.gift==nil or not Chain.GuidePhases[active.phase]then return{glow=false,trail=false}end
	local up=active.phase=="leading"or showing==true
	return{glow=up,trail=up and near~=true}
end
-- Beta (51) note 4: the prints end PrintsNear studs from the machine (deps.distance), not at the bubble's Near; with no
-- distance dep, near() as before.
function Chain.printsEnd(distance,near)
	if type(distance)=="number"then return distance<=Chain.PrintsNear end
	return near==true
end
function Chain:printsDone()
	local distance=self.d.distance and self.d.distance()or nil
	if type(distance)=="number"then return Chain.printsEnd(distance)end
	return Chain.printsEnd(nil,self.d.near())
end
function Chain:guide(near)
	if self.d.guide then pcall(self.d.guide,Chain.guideWant(self.active,near,self.active~=nil and self.active.showing==true))end
end
function Chain.rules(teach)
	if teach==true then return Chain.Teach end
	return {exempt=Chain.Exempt,perSession=Chain.PerSession,gap=Chain.Gap}
end

-- ── Pure rules ───────────────────────────────────────────────────────────────────────────────────────────────────────
function Chain.cheapest()return math.min(LookEgg.Price,Toys.Cost,StatEgg.Price)end
-- Beta (66) (Spencer: "a free gift for you! took way too long to appear over the bears head after petting"): the Outfit
-- gift the hello opens, from this client's own hello, or nil. Only where the server's GiftEggs.due("outfit") must agree
-- (giftEgg reads the board's queued coach bits, so a needHi the server accepted counts at once):
--   * `order3` on (the server's opening is then the hello);
--   * the snapshot owed the chain, nothing ready in it yet (any server answer wins), the Outfit gift not given and its hat
--     offered (`gifts.outfit`: the rack on and a hat left for the pet that is out);
--   * the hello not in the snapshot yet (saved needHi or a pet award): once it is, the snapshot's own `ready` decides;
--   * the live coach mask has needHi and the server takes that bit (live.hiAllowed: CoachMarks.allows, Onboard `needs`);
--   * a pet owned and GiftEggs.outfitBlock clear for the pet that is out (live.petId): Unowned, AllOwned, ClosetFull.
-- live = {order3, mask, hiAllowed, petId}.
function Chain.helloReady(state,live)
	if type(state)~="table"or type(live)~="table"or live.order3~=true then return nil end
	local g=state.gifts
	if type(g)~="table"or g.owed~=true or g.ready~=nil then return nil end
	if type(g.outfit)~="string"or g.outfit==""then return nil end
	if type(g.granted)=="table"and g.granted.outfit==true then return nil end
	if Coach.has(state.coachMask,"needHi")or state.lastPetAward~=nil then return nil end
	if live.hiAllowed~=true or not Coach.has(live.mask,"needHi")then return nil end
	if type(state.inventoryMask)~="number"or state.inventoryMask==0 then return nil end
	if type(live.petId)~="string"or GiftEggs.outfitBlock(state,live.petId)~=nil then return nil end
	return "outfit"
end
-- Beta (66): the hello's gift shows HelloBeat s after it may (the garden free that long too: step's min with Free), only
-- so it never pops in during the petting screen's exit; the old order's first gift keeps PaintDelay after the tuck toast.
Chain.HelloBeat=.3
function Chain.waitFor(step,f)
	if step=="outfit"and type(f)=="table"and f.order3==true then return Chain.HelloBeat end
	if step=="paint"or step=="outfit"then return Chain.PaintDelay end
	return Chain.Free
end
-- The facts from the owner snapshot. live = {returned (Paint was already given when this session began), mask}.
function Chain.facts(state,live)
	state=if type(state)=="table"then state else {}
	live=live or {}
	local g=if type(state.gifts)=="table"then state.gifts else nil
	local stats=if type(state.stats)=="table"then state.stats else {}
	local mask=Coach.merge(state.coachMask,live.mask)
	local dash=if type(state.dash)=="table"then state.dash else nil
	local raced=false
	for _,n in pairs(dash and type(dash.ribbons)=="table"and dash.ribbons or {})do if type(n)=="number"and n>0 then raced=true end end
	local playDate=if type(state.playDate)=="table"then state.playDate else {}
	local fetched=(tonumber(stats.fetches)or 0)>0
	-- Beta 44 (ARCH-REVIEW-SIMPLIFY 8): the course, from live latches (the save's teachMask with this session's): `teach`
	-- on, owed the chain, not graduated and the deck lesson not done (the tour, its ignored-three-sessions latch, a round)
	local teachMask=bit32.bor(tonumber(state.teachMask)or 0,tonumber(live.teachMask)or 0)
	local function latched(index)return bit32.band(teachMask,2^index)~=0 end
	local graduated=live.teach==true and latched(16)
	local deckDone=latched(1)or latched(5)or latched(22)or(tonumber(stats.rounds)or 0)>=1 -- 22: the server's tour waiver (beta 60 review)
	local order3=live.order3==true
	-- beta 61 row 2: a retired gift (Paint) is never the ready one here, whatever the snapshot says
	local ready=g and g.ready or nil
	if Chain.Retired[ready or ""]then ready=nil end
	-- beta (66): the hello's Outfit gift from this client's own hello (Chain.helloReady), before the snapshot says so
	local early=false
	if ready==nil and Chain.helloReady(state,{order3=order3,mask=live.mask,hiAllowed=live.hiAllowed,petId=live.petId})~=nil then
		ready,early="outfit",true
	end
	local granted=g and type(g.granted)=="table"and g.granted or {}
	return{
		course=live.teach==true and g~=nil and g.owed==true and not graduated and not deckDone,
		-- beta 60 (`order3`): the new order, and the course not over yet (the later invites wait for its end)
		order3=order3,held=order3 and live.teach==true and g~=nil and g.owed==true and not graduated,
		deckNext=live.deckNext==true,
		on=g~=nil and g.owed==true,
		ready=ready,
		early=early, -- beta (66): `ready` is this client's own (the snapshot has not said so yet)
		unseen=g and type(g.unseen)=="table"and g.unseen or nil,
		granted=granted,
		-- beta 61 row 2: the chain's later steps are open: a first gift given (Paint, Outfit), the new order, or none can
		-- come (no Outfit hat offered, none ready) once the Bear said hi
		opened=granted.paint==true or granted.outfit==true or order3
			or(g~=nil and g.outfit==nil and ready==nil and(Coach.has(mask,"needHi")or state.lastPetAward~=nil)),
		stars=tonumber(state.nectar)or 0,
		paid=(tonumber(stats.starsSpent)or 0)>0,
		fetched=fetched,
		parkVisited=fetched or Coach.has(mask,"park")or Coach.has(mask,"needPark")or(tonumber(playDate.count)or 0)>0,
		toysLeft=#Toys.remaining(state.toyUnlocks),
		nestReady=type(state.nest)=="table"and state.nest.ready==true,
		dashOn=dash~=nil,raced=raced,
		veteran=Coach.veteran(tonumber(state.totalWins)or 0),
		returned=live.returned==true,
		parkOn=live.park~=false,
		teach=live.teach==true,
		-- The lessons remembered (ARCH-REVIEW-TEACH 5): graduated (teachMask `done`), read only with `teach` on.
		graduated=graduated,
	}
end
-- The step the chain is on now, or nil. A gift already given and unseen first; the nest first on a return.
function Chain.next(f)
	if not f.on then return nil end
	if f.unseen then return "unseen"end
	if f.nestReady and f.returned and not f.held then return "nest"end -- beta 60: held in the course too
	if f.ready=="outfit"then return "outfit"end
	if f.ready=="paint"then return "paint"end
	-- the daily rack: the Outfit gift is the first step, so the deck lesson may follow it before the Paint gift (which
	-- now waits two rounds or a later day); off (no outfit record) exactly as before
	-- beta 60 (`order3`): the deck lesson may also follow a gift that can never come (TeachLessons.ready says when)
	-- beta 61 row 2: or no first gift can come (`opened`)
	if not(f.granted.paint or f.granted.outfit or f.order3 or f.opened)then return nil end
	-- beta 44: the deck lesson next (after the Paint gift and its lesson): the deck invite; "You can hatch an egg!" waits
	-- for the course to be over (the tour seen)
	if f.course and f.deckNext then return "deck"end
	-- beta 60 (`order3`): the toy, snack, park, Dash and nest invites wait for the course's end ("Tutorial complete!")
	if f.held then return nil end
	-- beta 58 (Spencer: "get rid of the you can hatch an egg! over the pet after onboarding"): no "pull" invite; the
	-- step's words stay in Steps for older callers, but the chain never offers it.
	if f.ready=="toy"then return "toy"end
	if f.ready=="snack"then return "snack"end
	local toyDone=f.granted.toy==true or f.toysLeft==0
	if toyDone and not f.fetched and f.parkOn then return "park"end
	if f.fetched and(f.returned or f.teach)and f.dashOn and not f.raced then return "dash"end
	if f.nestReady then return "nest"end
	return nil
end
-- The gift kind a step cranks (paint, toy, snack), or for `unseen` the unseen record's kind; nil for an invite.
-- Pure (beta 60): the bubble's headline for `step` (the deck invite says "Let's learn to play!" under `order3`).
function Chain.head(step,f)
	if step=="deck"and type(f)=="table"and f.order3==true then return "teach.deckLearn"end
	local s=Chain.Steps[step]
	return s and s.head or nil
end
function Chain.giftOf(step,f)
	if step=="unseen"then return f.unseen and f.unseen.kind or nil end
	local s=Chain.Steps[step]
	return s and s.gift or nil
end
-- May the bubble for `step` show now? session = {closed = {[step] = true}, count, lastReveal}. teach: part 2's rules.
-- Teach more (ARCH-REVIEW-TEACH 5, TEACH-MORE-BRIEF 0.1; `teach` on): a save owed the chain is never a veteran here; a
-- graduated one gets no invites (a gift's bubble stays: gifts are presents, not lessons); the next lesson's invite (the
-- park and the Dash) is not counted toward the session's three.
Chain.LessonInvites=table.freeze({park=true,dash=true})
function Chain.may(session,step,now,f,teach)
	if not step or session.closed[step]then return false end
	-- beta (64) row 3: a locked step resting after its tap or a refusal
	if type(session.rest)=="table"and type(session.rest[step])=="number"and now<session.rest[step]then return false end
	local owedTeach=teach==true and f~=nil and f.on==true
	-- beta 44 (ARCH-REVIEW-SIMPLIFY 7): graduation now comes at about minute 5, so it ends only the deck invite (a
	-- lesson); "You can hatch an egg!", the park, the Dash and the nest still invite after it
	if owedTeach and f.graduated==true and step=="deck"then return false end
	if f and f.veteran and not owedTeach then return false end
	local r=Chain.rules(teach)
	if r.exempt[step]then return true end
	if(session.count or 0)>=r.perSession and not(owedTeach and Chain.LessonInvites[step])then return false end
	return now-(session.lastReveal or -math.huge)>=r.gap
end
-- Pure (beta (64) row 3): is `step` one of the course's own bubbles now (no "x", never parked)? Only while the course
-- holds the later invites (`held`: Onboard `order3` and `teach` on, the chain owed, not graduated).
function Chain.locked(step,f)
	return type(f)=="table"and f.held==true and Chain.Locked[step or ""]==true
end
-- Pure (beta (64) rows 2 and 3): bubble.set's fourth argument for the active step: locked (no "x") and machine (the
-- bubble hangs over the egg machine: a locked gift's).
function Chain.bubbleOptions(active)
	local locked=type(active)=="table"and active.locked==true
	-- Beta (67) (Spencer: "lets learn how to play over the bears head in the onboarding should have a graphic of a pokcet
	-- deck, not a wrapped egg"): the deck invite's icon is the Pocket Deck
	local icon=if type(active)=="table"and active.step=="deck"then "deck"else nil
	return{locked=locked,machine=locked and active.gift~=nil,icon=icon}
end
-- Pure (beta (64) row 2): does the Bear run to the machine for this active step (GiftBearRun)? A locked gift's, from its
-- invite until it cranks (its card's reveal lets the Bear go).
Chain.RunPhases=table.freeze({invited=true,nudged=true,leading=true,shop=true,cranking=true})
function Chain.runWanted(active)
	return type(active)=="table"and active.locked==true and active.gift~=nil and Chain.RunPhases[active.phase]==true
end
-- The gift that parks as the chip, ribbon and row: ready (or unseen) and not the one the bubble is showing.
function Chain.parked(f,active)
	if not f.on then return nil end
	local kind=if f.unseen then f.unseen.kind elseif Chain.Gifts[f.ready or ""]and not Chain.Retired[f.ready]then f.ready else nil
	if not kind then return nil end
	if active and active.gift==kind then return nil end
	return kind
end
-- Pure (ARCH-REVIEW-P2 2): the gift the Hatch eggs screen offers now, or nil. Only the server's ready gift, never given
-- (granted false), no unseen card waiting (that one replays instead) and not while a gift cranks or shows its card.
function Chain.shopGift(f,active)
	if not f.on or f.unseen then return nil end
	local kind=f.ready
	if not Chain.Gifts[kind or ""]or Chain.Retired[kind]or f.granted[kind]then return nil end
	if active and(active.phase=="cranking"or active.phase=="reveal")then return nil end
	return kind
end

-- ── The controller ───────────────────────────────────────────────────────────────────────────────────────────────────
-- deps: state(), clock(), gate() -> nil when free (the garden's prompt gate, the gift excluded), busy() -> true while
--   another prompt is up (the need bubble, a reveal), bubble = {set(visible, head, sub), hop()}, ribbon(on),
--   row(kind or nil), near() -> at the machine, lead(target), openShop(kind) (Hatch eggs on the free egg),
--   crank(kind, done(status, reason)) (paint/toy: the giftEgg ask; snack: the Snack gift buy; both through the machine),
--   replay(record) (an unseen gift out of the machine again), revealOpen() (a gift card or the Snack's reveal is up),
--   inPark(), fetchCard(), throwTip(), event(name), mask(), park() -> false when this world has no Pet Park,
--   teach() -> Onboard `teach` on; beta 44 (all optional): teachMask() (this session's latches), deckNext() (the deck
--   lesson may light), focused() (the window has focus: the bubble clocks), shopOpen() (the Hatch eggs screen is up);
--   beta (50) (optional): guide({glow, trail}) every step (GiftGuide: the machine's glow and the prints to it)
--   beta (66) (optional): pet() (the pet that is out), hiAllowed() (specs; else CoachMarks.allows("needHi")); crank's
--   third argument {early} says the gift was ready on this client's hello only (the ask retries NotDue: retryAsk)
function Chain.new(deps)
	local self=setmetatable({d=deps,session={closed={},count=0,replayed={},rest={}},active=nil,lastFree=nil,returned=nil,fetchedBefore=nil},Chain)
	return self
end
function Chain:read()
	local state=self.d.state()
	if self.returned==nil and type(state)=="table"and type(state.gifts)=="table"then
		local granted=state.gifts.granted
		self.returned=type(granted)=="table"and(granted.paint==true or granted.outfit==true)or false
	end
	local d=self.d
	-- beta (66): the needHi switch is read only while a hello's gift could be early (nothing ready, an Outfit hat offered)
	local g=type(state)=="table"and state.gifts or nil
	local maybe=type(g)=="table"and g.ready==nil and type(g.outfit)=="string"
	return Chain.facts(state,{returned=self.returned,mask=d.mask and d.mask(),park=d.park and d.park(),teach=self:teaching(),
		teachMask=d.teachMask and d.teachMask(),deckNext=d.deckNext~=nil and d.deckNext()==true,
		order3=d.order3~=nil and d.order3()==true, -- beta 60 (optional dep): Onboard `order3`
		-- beta (66) (optional deps): the pet that is out, and whether the server takes the needHi bit (Chain.helloReady)
		petId=if maybe and d.pet then d.pet()else nil,hiAllowed=maybe and self:hiAllowed()})
end
-- Beta (66): does the server take the needHi coach bit (CoachMarks.allows, as its coachMark handler asks)? deps.hiAllowed
-- overrides (specs); an error reads as no.
function Chain:hiAllowed()
	if self.d.hiAllowed then return self.d.hiAllowed()==true end
	local ok,allowed=pcall(Coach.allows,"needHi")
	return ok and allowed==true
end
-- The window has focus (deps.focused; none: always). Beta 44 (ARCH-REVIEW-SIMPLIFY 10): a bubble's nudge and park clocks
-- count only focused time.
function Chain:focused()return self.d.focused==nil or self.d.focused()~=false end
function Chain:teaching()return self.d.teach~=nil and self.d.teach()==true end
-- True while the chain holds the garden's prompts back (BearNeeds and the tips read it through the gate).
function Chain:holds()
	if self.dead then return false end
	local a=self.active
	return a~=nil and a.phase~="parked"
end
-- Onboarding guardrails (ONBOARDING-GUARDRAILS P0 3): the circuit breaker. A frame that throws counts; MaxErrors in a row
-- shut the chain down for the session (no step, no bubble, no hold: the Bear's prompts and the tips go on; the gifts
-- stay in the save and on the Things row). A good frame resets the count. -> true when this error shut it down.
Chain.MaxErrors=3
function Chain:healthy()self.errors=0 end
function Chain:failed()
	if self.dead then return false end
	self.errors=(self.errors or 0)+1
	if self.errors<Chain.MaxErrors then return false end
	self:shutdown()
	return true
end
function Chain:shutdown()
	if self.dead then return end
	self.dead=true
	self.active=nil
	local d=self.d
	pcall(function()d.bubble.set(false)end)
	pcall(function()d.ribbon(false)end)
	pcall(function()d.row(nil)end)
	pcall(self.guide,self,false)
end
function Chain:event(name)if self.d.event then pcall(self.d.event,name)end end
function Chain:hide()self.d.bubble.set(false)end
-- Park the active step: its bubble goes; a gift shows as the chip, ribbon and row (step()).
function Chain:park(why)
	local a=self.active
	if not a then return end
	if a.locked then return nil end -- beta (64) row 3: the course's own bubbles never park (no skip)
	-- beta 60 review (order3): an ignored deck invite counts toward the server's tour waiver (deps.deckIgnored)
	if a.step=="deck"and why=="ignored"and self.d.deckIgnored then pcall(self.d.deckIgnored)end
	self.session.closed[a.step]=true
	self.active=nil
	self:hide()
	self:event("GiftParked")
	return why
end
-- "x" on the bubble. Beta (64) row 3: a locked step has no "x"; a close that still arrives does nothing.
function Chain:close()if self.active and not self.active.locked then self:park("x")end end
-- Beta (64) row 3: a locked step rests (Chain.LockedRest) instead of closing for the session.
function Chain:rest(step)
	self.session.rest=self.session.rest or {}
	self.session.rest[step]=self.d.clock()+Chain.LockedRest
end
-- At the machine: an unseen gift comes out again (no shop); any other opens the Hatch eggs screen on it.
function Chain:atMachine()
	local a=self.active
	if not a or not a.gift then return false end
	if a.step=="unseen"then return self:crank()end
	self:hide()
	-- beta 44 note 3 (DIAGNOSIS 3): the shop is open on the gift; no bubble until it closes unpressed ("leading" again)
	a.phase="shop";a.at=self.d.clock();a.shopSeen=false
	if self.d.openShop then pcall(self.d.openShop,a.gift)end
	return true
end
-- A tap on the bubble: a gift at the machine opens the shop on it; otherwise the lead starts (the bubble stays).
function Chain:tap()
	if self.dead then return false end
	local a=self.active
	if not a or a.phase=="cranking"or a.phase=="reveal"then return false end
	if a.gift and self.d.near()then return self:atMachine()end
	a.phase="leading";a.tapped=true;a.at=self.d.clock()
	self.d.lead(Chain.Steps[a.step].target)
	if not a.gift then
		-- an invite: the lead is the step; it closes for this session (done from the save when it happens). Beta (64) row
		-- 3: a locked one (the deck invite) only rests, so it asks again until the lesson is done
		if a.locked then self:rest(a.step)else self.session.closed[a.step]=true end
		self.active=nil;self:hide()
	end
	return true
end
-- A tap on the ribbon or the Things row: start the parked gift (a closed step may restart from these). It leads; at the
-- machine it opens the shop (an unseen gift comes out again).
function Chain:resume()
	if self.dead then return false end
	local f=self:read()
	local kind=Chain.parked(f,self.active)
	if not kind then return false end
	local step=if f.unseen then "unseen"else kind
	self.session.closed[step]=nil
	self.active={step=step,gift=kind,phase="leading",at=self.d.clock(),tapped=true,locked=Chain.locked(step,f)}
	if self.d.near()then return self:atMachine()end
	self.d.lead("Eggs")
	return true
end
-- The shop's "Hatch free!" (ARCH-REVIEW-P2 2): the parked gift without a lead, then the same crank the chip used. A shop
-- opened from the Menu has no active step: one is built first. False when that gift is not the shop's to give now.
function Chain:shopCrank(kind)
	if self.dead then return false end
	self:hide() -- beta 44 note 3: the bubble goes the moment Hatch free! is pressed, whatever the answer
	local f=self:read()
	if Chain.shopGift(f,self.active)~=kind then return false end
	local a=self.active
	if not(a and a.gift==kind and a.step==kind)then
		self.session.closed[kind]=nil
		self.active={step=kind,gift=kind,phase="leading",at=self.d.clock(),tapped=true,locked=Chain.locked(kind,f)}
	end
	return self:crank()
end
-- The gift the shop offers now (gift mode), or nil.
function Chain:offer()if self.dead then return nil end;return Chain.shopGift(self:read(),self.active)end
-- An unseen gift's card again, from anywhere (the shop opened from the Menu): true when it replays. Beta 41 review: once
-- per gift a session; a server that never records it seen (the client stopped retrying giftSeen) then lets the shop open
-- as usual, never a replay on every open with Hatch eggs out of reach.
function Chain:replayUnseen()
	if self.dead then return false end
	local f=self:read()
	if not(f.on and f.unseen)then return false end
	if self.session.replayed[Chain.recordKey(f.unseen)]then return false end
	if self.active and(self.active.phase=="cranking"or self.active.phase=="reveal")then return false end
	self.session.closed.unseen=nil
	self.active={step="unseen",gift=f.unseen.kind,phase="leading",at=self.d.clock(),tapped=true}
	return self:crank()
end
function Chain:crank()
	local a=self.active
	if not a or not a.gift then return false end
	a.phase="cranking";a.at=self.d.clock()
	self:hide()
	self:event("GiftCranked")
	local f=self:read()
	-- suppressed (beta 41 review): a Saved answer whose card is not shown (Chain.showCard: AlreadyGranted, its card
	-- already seen or one up now) is the step's end at once, never a reveal phase held to the stuck timeout
	local done=function(status,reason,suppressed)
		if self.active~=a then return end
		if status=="Saved"and suppressed then
			a.phase="reveal";self:revealed()
		elseif status=="Saved"then
			a.phase="reveal";a.at=self.d.clock()
		else
			-- refused: back to parked (the chip, ribbon and row stay while the gift is ready; no bubble again this session).
			-- Beta (64) row 3: a locked gift rests and its bubble comes back.
			if a.locked then self:rest(a.step)else self.session.closed[a.step]=true end
			self.active=nil
			if self.d.refused then pcall(self.d.refused,reason)end
		end
	end
	if a.step=="unseen"and f.unseen then
		a.phase="reveal"
		-- once a session (beta 41 review): the bubble does not ask again, and the shop opens as usual after it
		self.session.replayed[Chain.recordKey(f.unseen)]=true
		self.session.closed.unseen=true
		self.d.replay(f.unseen)
	else
		-- beta (66): `early` when the gift is ready on this client's own hello only (the ask retries NotDue a while)
		self.d.crank(a.gift,done,{early=f.early==true and f.ready==a.gift})
	end
	return true
end
-- The gift card closed (GiftReveal): the step is done; the gap starts now.
function Chain:revealed()
	self.session.lastReveal=self.d.clock()
	if self.active and(self.active.phase=="reveal"or self.active.phase=="cranking")then self.active=nil end
	self:event("GiftDone")
end
function Chain:step(now)
	if self.dead then return end
	local f=self:read()
	-- The first fetch this session (the park's "Throw it!"): "{pet} learned Fetch!", once.
	if self.fetchedBefore==nil then self.fetchedBefore=f.fetched
	elseif f.fetched and not self.fetchedBefore then
		self.fetchedBefore=true
		if f.on and self.d.fetchCard then pcall(self.d.fetchCard)end
	end
	if not f.on then
		if self.active then self.active=nil;self:hide()end
		self.d.ribbon(false);self.d.row(nil)
		self:guide(false)
		return
	end
	local a=self.active
	-- A card that is not GiftReveal's (the Snack gift's Stat Egg reveal): once seen open, its close is the step's end.
	if a and a.phase=="reveal"and self.d.revealOpen then
		local ok,open=pcall(self.d.revealOpen)
		if ok and open==true then a.seenOpen=true elseif a.seenOpen then self:revealed();a=nil end
	end
	-- A phase that never ended (no answer, a card that never closed): never hold the garden for good.
	if a and Chain.Stuck[a.phase]and now-a.at>=Chain.Stuck[a.phase]then self.active=nil;self:hide();a=nil end
	-- The step's own facts changed under it (given elsewhere, done unprompted): it closes.
	if a and a.phase~="cranking"and a.phase~="reveal"then
		local still=Chain.next(f)==a.step or(a.tapped and a.gift~=nil and Chain.parked(f,nil)==a.gift)
		if not still then self.active=nil;self:hide();a=nil end
	end
	-- beta (64) row 3: locked while the course holds (graduation, or the course's end, lets it go as before)
	if a then a.locked=Chain.locked(a.step,f)end
	local look=Chain.bubbleOptions(a)
	-- beta 44 (ARCH-REVIEW-SIMPLIFY 10): the bubble's own clock, focused time only, one step at most MaxDt
	local dt=math.clamp(now-(self.lastNow or now),0,Chain.MaxDt)
	self.lastNow=now
	local held=if self:focused()then dt else 0
	if a and a.phase=="shop"then
		-- beta 44 note 3: the shop is open on the gift; no bubble. Closed without Hatch free!: leading again.
		self.d.bubble.set(false)
		local open=self.d.shopOpen~=nil and self.d.shopOpen()==true
		if open then a.shopSeen=true
		elseif a.shopSeen or now-a.at>=3 then a.phase="leading";a.at=now;a.nearAt=nil;a.best=nil;a.bestAt=nil end
	end
	if a and(a.phase=="invited"or a.phase=="nudged")then
		local showing=false
		if self.d.gate()~=nil or self.d.busy()then self.d.bubble.set(false)
		else
			local s=Chain.Steps[a.step]
			local near=a.gift~=nil and self.d.near()
			self.d.bubble.set(true,if near then "onbGift.atMachine"else(Chain.head(a.step,f)or s.head),if near then "onbGift.atMachineSub"else s.sub,look)
			showing=true
		end
		-- only time the bubble is up counts (a menu, the deck or another prompt over it stops its clock)
		a.showing=showing
		if showing then a.held=(a.held or 0)+held end
		if a.phase=="invited"and a.held>=Chain.NudgeAfter then a.phase="nudged";a.held=0;self.d.bubble.hop()
		elseif a.phase=="nudged"and a.held>=Chain.ParkAfter then
			-- beta (64) row 3: a locked bubble is never parked for being ignored: it hops again
			if a.locked then a.held=0;self.d.bubble.hop()else self:park("ignored");a=nil end
		end
	elseif a and a.phase=="leading"and a.gift then
		-- at the machine: the bubble says Open the egg machine! (a tap opens the shop on the gift). Code review: a lead never holds the Bear's prompts for
		-- long. Standing at the machine untapped parks like an ignored bubble; away from it, LeadPark s with no step
		-- closer (Progress studs), or walking Away studs off from the closest point, parks it (the guide resumes).
		if self.d.near()then
			a.nearAt=a.nearAt or now
			if self.d.gate()==nil then self.d.bubble.set(true,"onbGift.atMachine","onbGift.atMachineSub",look)else self.d.bubble.set(false)end
			if now-a.nearAt>=Chain.NudgeAfter+Chain.ParkAfter then
				-- beta (64) row 3: a locked gift stays; a hop asks again
				if a.locked then a.nearAt=now;self.d.bubble.hop()else self:park("ignored");a=nil end
			end
		elseif a.locked then
			-- beta (64) rows 2 and 3: the locked gift's bubble stays up over the machine on the way there (the prints lead);
			-- straying or stopping never parks it
			a.nearAt=nil
			local s=Chain.Steps[a.step]
			if self.d.gate()==nil and not self.d.busy()then self.d.bubble.set(true,Chain.head(a.step,f)or s.head,s.sub,look)else self.d.bubble.set(false)end
		else
			a.nearAt=nil
			self.d.bubble.set(false)
			local distance=self.d.distance and self.d.distance()or nil
			if type(distance)=="number"then
				if a.best==nil or distance<=a.best-Chain.Progress then a.best,a.bestAt=distance,now end
				if distance>=a.best+Chain.Away then self:park("away");a=nil end
			end
			if a and now-(a.bestAt or a.at)>=Chain.LeadPark then self:park("away");a=nil end
		end
	end
	-- The park's one tip there.
	if f.on and not f.fetched and self.d.inPark and self.d.inPark()and not self.throwShown and self.session.parkLed then
		self.throwShown=true
		if self.d.throwTip then pcall(self.d.throwTip)end
	end
	-- A new invite, one at a time.
	if not self.active then
		local step=Chain.next(f)
		local free=self.d.gate()==nil and not self.d.busy()
		if free then self.lastFree=self.lastFree or now else self.lastFree=nil end
		local wait=Chain.waitFor(step,f) -- beta (66): the hello's gift HelloBeat s, not PaintDelay
		if step and step~=self.waitingFor then self.waitingFor,self.waitingSince=step,now end
		if step and free and Chain.may(self.session,step,now,f,f.teach)and now-(self.waitingSince or now)>=wait and now-(self.lastFree or now)>=math.min(wait,Chain.Free)then
			if not Chain.rules(f.teach).exempt[step]then self.session.count+=1 end
			if step=="park"then self.session.parkLed=true end
			self.active={step=step,gift=Chain.giftOf(step,f),phase="invited",at=now,locked=Chain.locked(step,f)}
			self:event("GiftShown")
		end
	end
	local parked=Chain.parked(f,self.active)
	self.d.ribbon(parked~=nil)
	self.d.row(parked)
	-- beta (50) note 3: the machine's glow and the prints to it while the gift's step is up
	local g=self.active
	self:guide(g~=nil and g.gift~=nil and Chain.GuidePhases[g.phase]==true and self:printsDone())
end
return Chain
