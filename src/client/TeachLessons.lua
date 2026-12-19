-- Onboarding part 2: five small lessons on the real buttons (artifacts/qa-2026-11-27-beta40/ONBOARDING-P2-BRIEF.md
-- section 2, ARCH-REVIEW-P2 sections 1 and 4; Onboard "teach"; Spencer's beta 40 note 8: "the onboarding didnt teach
-- me how to use the menus, customize the bear, pocket deck, or play the minigame or park?"). The rule: teach the real
-- button. Every lesson is the normal screen with one thing lit (TeachPointer), and ends in something happening to the pet.
--   dress  after the Paint gift's card: "Dress up!" on the pet screen's Dress up, then "Tap Paint!" on the Colour tab's
--          Paint key (the won pot selected)          done: any pet holds paint (a pot was used, hueUse saved)
--   deck   after the wipe, or "Later" on the card: "Play!" on the dock's Deck button   done: stats.rounds >= 1 (the Welcome round is not counted)
--   menu   after "You're all set!" ("What's next?" lights the Menu button), or once the deck is done: "Open the Menu!",
--          then "All the games!" on the hub's Things to do tile               done: coach bit menuSeen (28)
--   park   the Toy gift given (or every toy owned) and no fetch yet, in the Pet Park: "Throw it!"   done: stats.fetches > 0
--   dash   fetch learned, no ribbon yet, at the Dash gate: "Go!" on its first race   done: a ribbon in public.dash
-- Teach more (artifacts/qa-2026-11-27-beta42/TEACH-MORE-BRIEF.md sections 0, 2 and 3; ARCH-REVIEW-TEACH; Spencer's beta 42
-- notes 6 to 8): five more lessons in the same voice, and "done for good".
--   reset     after lesson A's wipe, the pet screen still open: "One more thing!" on Dress up, then the Colour tab scrolled to
--             Back to white: "Change your mind? It's free!" (show-only: saved once the ringed card was on screen; it never
--             asks for the tap)
--   quests    the round-two opener, after the level step: "Quests pay extra ★" on the quest handle   done: the log opened
--   snacks    a snack in the pouch: "Snack time!" on the pet screen's Snacks, then "Feed {pet}!" on the snack   done: fed
--   stats     snacks done (or the Dash done with an empty pouch): "See {pet} grow!" on Stats   done: the panel opened
--   wardrobe  stats done, the next time the pet screen opens: "Dress up!", then "Outfits!" on the Outfit tab   done: opened
-- Every lesson is a latch (TeachMarks `teachMask`): done once its fact was true, even if the fact later turns false (Back
-- to white). This session's latches count at once (live.teachMask), before the save has them. A save owed the gift chain
-- is never a veteran here (section 0.1); a graduated save (`done`) gets nothing. A lesson whose feature is off on this
-- place (no Pet Park, no Garden Dash) counts as done. Ignored in a session (parked) is told to the server ("park:<id>");
-- the third such session latches it. Every lesson of the course done: the client asks "done:finished".
-- Rules: one pointer at a time; never beside a card or reveal; a lesson is done only by its saved fact, whoever caused
-- it, never by a timer. Ignored for Ignore s: the pointer fades and that lesson waits for the next session (parked).
-- Pure rules first (TeachLessons.spec), then the controller.
-- Beta 44, onboarding shorter (artifacts/qa-2026-11-28-beta44/ONBOARD-SIMPLIFY-BRIEF.md section 4, ARCH-REVIEW-SIMPLIFY 5
-- and 10; Spencer's notes 12 to 14): the lessons that stay are dress, reset and deck; the rest are Things to do rows
-- (their bits stay, read where saved, never asked for). The deck lesson is done by the tour (`deckTour`) or a round. The
-- client no longer asks "done:finished" by itself: the all-set card does, at the tour's end (Lessons.allSet). The ignore
-- clock counts only time the window has focus (alt-tabbing never parks a lesson).
-- Beta 60 rows 12 and 13 (artifacts/qa-2026-11-30-beta60/PLAN-ONBOARD-ORDER.md, Onboard `order3`; Spencer: "the stamp
-- book (important bc it teaches the player to use the pocket menu, and the stamps (a reason to come back)"):
--   deck   also ready once the Bear said hi and no gift is coming (a blocked Outfit never stalls it)
--   stamp  the stamp book, once the tour is seen and the egg tucked (or waived), in the garden, nothing up: "Open the
--          Menu!" on the Menu button, "Your daily stamp!" on the hub's Quests tile, "Tap to stamp!" on the Stamp button,
--          then "A new stamp every day!" on the stamp card for StampSeen s (show-only)
--          done: the stamp book latch (`stampBook`), the server's waiver (`stampWaived`) or a stamp on the card
--          ignored: the pointer fades for StampRest s and the server counts it (two: `stampWaived`); never session-parked
--   allSet waits for the tuck and the stamp book too ("Tutorial complete!")
-- Beta (61) row 3 (Spencer: "it didnt even say why i was doing it and what it was ... after the stamp is gotten and the
-- animation finishes it should automatically close and the complete thing should show"): the Quests tile's words say what
-- a stamp is ("Stamps! Get one every day you visit."), the stamp card's ring says why ("Fill the card for a big ★ prize!":
-- every stamp pays Stars, the 7th pays 12), for StampSeen s, long enough for the stamp's boing and "+N ★" pop
-- (StampCardView.PopSeconds) to finish; then the book is saved and deps.stampDone() closes the quest log and the menu
-- (TeachWiring), so "Tutorial complete!" shows in the garden.
-- The onboarding cuts (PLAN-ONBOARD-CUTS, Onboard `stampcard`; facts.stampCard): the stamp book lesson never lights; the end
-- card carries today's stamp instead, so allSet waits for the tour and the tuck only.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Coach=require(Shared:WaitForChild("CoachMarks"))
local Teach=require(Shared:WaitForChild("TeachMarks"))
local Toys=require(Shared:WaitForChild("ToyCatalog"))
local Lessons={};Lessons.__index=Lessons
Lessons.Order=table.freeze({"dress","reset","deck","stamp"}) -- stamp: `order3` only (Lessons.ready)
Lessons.MaxDt=.25 -- s: one frame never adds more than this to the ignore clock (a hitch, a throttled background window)
Lessons.Ignore=12 -- s a pointer shows untouched before it fades (back once next session)
Lessons.ResetSeen=1.5 -- s the Back to white card is on screen, ringed, before the reset lesson is saved
Lessons.StampSeen=2.2 -- s the stamp card's ring shows (the stamp's land animation, 1.2 s pop + fade, then a read) before the book is saved
Lessons.StampRest=30  -- s an ignored stamp pointer stays away before it comes back (the server counts each ignore)
Lessons.Words=table.freeze({dress="teach.dress",paint="teach.paint",deck="teach.deck",menu="teach.menu",things="teach.things",
	throw="teach.throw",go="teach.go",more="teach.more",reset="teach.reset",quests="teach.quests",snack="teach.snack",feed="teach.feed",
	stats="teach.stats",outfits="teach.outfits",
	-- beta 60 (`order3`): the stamp book's four steps
	stampMenu="teach.menu",stampQuests="teach.stampQuests",stampTap="teach.stampTap",stampDaily="teach.stampDaily"})
-- Keyboard keys and gamepad glyphs the labels add (brief section 3; teach more: Stats Y, Snacks X).
Lessons.Keys=table.freeze({menu={key="M",glyph="Y"},things={glyph="A"},dress={glyph="R1"},paint={key="ENTER",glyph="A"},
	deck={glyph="A"},throw={key="F",glyph="R2"},go={key="ENTER",glyph="A"},more={glyph="R1"},snack={glyph="X"},feed={glyph="A"},
	stats={glyph="Y"},outfits={glyph="A"},stampMenu={key="M",glyph="Y"},stampQuests={glyph="A"},stampTap={glyph="A"}})
-- The stamp book's pointer steps (TeachWiring:target answers one of these words for "stamp"); the last is show-only.
Lessons.StampSteps=table.freeze({stampMenu=1,stampQuests=2,stampTap=3,stampDaily=4})

-- ── Pure ────────────────────────────────────────────────────────────────────────────────────────────────────────────
local function painted(state)return Teach.painted(state)end
Lessons.painted=painted
-- The facts from the owner snapshot. live = {teach, mask (this session's coach bits), teachMask (this session's latches),
-- park (false: no Pet Park here), wipe (lesson A's wipe is playing), visit (the pet screen's opening number),
-- order3 (beta 60, Onboard `order3`), nestOn (false: the nest is off in this world)}.
function Lessons.facts(state,live)
	state=if type(state)=="table"then state else {}
	live=live or {}
	local g=if type(state.gifts)=="table"then state.gifts else nil
	local granted=g and type(g.granted)=="table"and g.granted or {}
	local stats=if type(state.stats)=="table"then state.stats else {}
	local mask=Coach.merge(state.coachMask,live.mask)
	local teach=Teach.merge(state.teachMask,live.teachMask)
	local dash=if type(state.dash)=="table"then state.dash else nil
	local raced=false
	for _,n in pairs(dash and type(dash.ribbons)=="table"and dash.ribbons or {})do if type(n)=="number"and n>0 then raced=true end end
	local unseen=g and type(g.unseen)=="table"and g.unseen or nil
	local egg=if type(state.statEgg)=="table"then state.statEgg else {}
	local latched={}
	for id in pairs(Teach.Bits)do latched[id]=Teach.has(teach,id)end
	return{
		on=live.teach==true and g~=nil and g.owed==true,
		graduated=latched.done==true,
		latched=latched,teachMask=teach,
		paintSeen=granted.paint==true and not(unseen and unseen.kind=="paint"),
		-- the daily rack (ROTATION-BRIEF 4): the Outfit gift comes first, so the deck lesson may follow it
		outfitSeen=granted.outfit==true and not(unseen and unseen.kind=="outfit"),
		painted=painted(state),
		rounds=tonumber(stats.rounds)or 0,
		menuSeen=Coach.has(mask,"menuSeen"),
		questsSeen=Coach.has(mask,"quests"),
		toyDone=granted.toy==true or #Toys.remaining(state.toyUnlocks)==0,
		fetched=(tonumber(stats.fetches)or 0)>0,
		dashOn=dash~=nil,raced=raced,
		parkOn=live.park~=false,
		pouch=if type(egg.pouch)=="table"then #egg.pouch else 0,
		wipe=live.wipe==true,visit=live.visit,
		-- beta 60 (`order3`): the new order's facts. hello: the snapshot's own (saved) hello, so its gifts.ready already
		-- reflects it; gift: a gift the hello opens is ready or waiting to be seen (the egg machine first)
		order3=live.order3==true,
		stampCard=live.stampCard==true and live.order3==true, -- the onboarding cuts: the stamp is on the end card
		-- retention slice 4 (`order4`, optional dep deckWait(): Order4.deckWaitNow): the deck lesson waits for the tuck and
		-- the Favourite's answer (order4), or for the arm (none yet in the course)
		deckWait=live.deckWait==true,
		hello=Coach.has(state.coachMask,"needHi")or state.lastPetAward~=nil,
		gift=g~=nil and(g.ready=="outfit"or g.ready=="paint"or unseen~=nil),
		tucked=live.nestOn==false or Teach.tucked(state,live.teachMask),
		stamps=tonumber(state.stamps)or 0,
		-- beta 60 review: today's stamp already claimed, by the snapshot's own days (the server's rule for the latch)
		stampClaimed=tonumber(state.stampDay)~=nil and tonumber(state.dailyDay)~=nil and tonumber(state.stampDay)>=tonumber(state.dailyDay),
		-- beta 61 row 2 (the Paint gift retired): no first gift will ever come (none given, no Outfit hat offered, nothing
		-- ready or unseen), so the old order's deck lesson must not wait for one
		firstNone=g~=nil and g.outfit==nil and granted.outfit~=true and granted.paint~=true and unseen==nil
			and(g.ready==nil or g.ready=="paint"),
	}
end
-- Each lesson's latch or its fact (ARCH-REVIEW-P2 1, ARCH-REVIEW-TEACH 1 and 9). deckTour and level are DeckTour's.
function Lessons.done(id,f)
	local l=f.latched or {}
	if l[id]then return true end
	if id=="dress"then return f.painted==true end
	-- a field round played (the Welcome round is not counted), or (beta 44) the deck tour seen
	-- beta 60 review: the server's tour waiver (`tourWaived`, order3) counts as the tour seen
	if id=="deck"then return l.deckTour==true or l.tourWaived==true or(f.rounds or 0)>=1 end
	if id=="deckTour"then return l.tourWaived==true or(f.rounds or 0)>=1 end
	if id=="level"then return(f.rounds or 0)>=2 end
	if id=="menu"then return f.menuSeen==true end
	if id=="quests"then return f.questsSeen==true end
	if id=="park"then return f.fetched==true or f.parkOn==false end -- no Pet Park on this place: done
	if id=="dash"then return f.raced==true or f.dashOn==false end -- no Garden Dash: done
	if id=="reset"or id=="snacks"or id=="stats"or id=="wardrobe"then return false end -- latched only
	-- beta 60: the stamp book (its latch, the server's waiver, above) or a stamp on the card
	if id=="stamp"then return l.stampBook==true or l.stampWaived==true or(f.stamps or 0)>=1 end
	return true
end
-- Is the lesson's trigger true? session = {skipped = {[id] = true} ("Later"), asked = {[id] = true} (a card asked for it),
-- statsVisit (the pet screen opening in which Stats was learned)}.
function Lessons.ready(id,f,session)
	session=session or {}
	local skipped=session.skipped or {}
	local asked=session.asked or {}
	if id=="dress"then return f.paintSeen==true end
	if id=="reset"then return Lessons.done("dress",f)and f.wipe~=true end
	-- the daily rack: the Outfit gift seen opens the deck lesson too (the Paint gift then waits for two rounds, which need
	-- the deck: without this the course would wait for a later day)
	if id=="deck"then
		-- retention slice 4: first, above every early answer (architect review)
		if f.deckWait==true then return false end
		if Lessons.done("dress",f)or skipped.dress==true or asked.deck==true or f.outfitSeen==true then return true end
		-- beta 60 (`order3`): after the hello with no gift coming (a blocked Outfit never stalls the deck)
		if f.order3==true then return f.hello==true and f.gift~=true end
		-- beta 61 row 2: the old order, the tuck done and no first gift coming (the Paint gift is retired)
		return f.firstNone==true and f.hello==true and f.tucked==true
	end
	-- beta 60 (`order3`): the stamp book after the tour and the tuck (the Bonus Egg's card between them)
	if id=="stamp"then return f.order3==true and f.stampCard~=true and Lessons.done("deckTour",f)and f.tucked==true end
	if id=="menu"then return Lessons.done("deck",f)or asked.menu==true end
	if id=="quests"then return(f.rounds or 0)>=1 and Lessons.done("level",f)end
	if id=="park"then return f.parkOn~=false and f.toyDone==true end
	if id=="dash"then return f.fetched==true and f.dashOn==true end
	if id=="snacks"then return(f.pouch or 0)>0 end
	-- nothing dead-ends: with no snack to feed, Stats and the Wardrobe unlock off the Dash
	if id=="stats"then return Lessons.done("snacks",f)or(Lessons.done("dash",f)and(f.pouch or 0)==0)end
	if id=="wardrobe"then return Lessons.done("stats",f)and(session.statsVisit==nil or session.statsVisit~=f.visit)end
	return false
end
-- The lessons that may light now, in order: ready, not done, not parked this session. The controller lights the first
-- whose button is on screen (one pointer at a time); `next` is the first of them. Graduated: none.
function Lessons.candidates(f,session)
	local out={}
	if not f.on or f.graduated then return out end
	session=session or {}
	local parked=session.parked or {}
	for _,id in ipairs(Lessons.Order)do
		if not Lessons.done(id,f)and Lessons.ready(id,f,session)and not parked[id]then table.insert(out,id)end
	end
	return out
end
function Lessons.next(f,session)return Lessons.candidates(f,session)[1]end
-- Beta 60 review: is the stamp book behind the save by the server's own rule for its latch (stamp 1 on the card, or
-- today's stamp already claimed)? The ring and the latch wait for it (a Stamp button hidden for any other reason, a
-- save not Ready or a stale day, is not a claimed stamp).
function Lessons.stampBehind(f)return(f.stamps or 0)>=1 or f.stampClaimed==true end
-- Every lesson of the course done (graduation rule 1: this build's own list, TeachMarks.Course; beta 60: Course3 under
-- `order3`, whose stampBook is the stamp lesson).
function Lessons.finished(f)
	for _,id in ipairs(Teach.course(f.order3==true))do
		if not Lessons.done(if id=="stampBook"then "stamp"else id,f)then return false end
	end
	return true
end
-- The ignore clock: has this pointer shown `shown` s on the same target untouched? (never for a lesson that is done)
function Lessons.ignored(shown)return(shown or 0)>=Lessons.Ignore end
-- Beta 44 (ARCH-REVIEW-SIMPLIFY 10): one frame's share of a clock that runs only while the window has focus.
function Lessons.tick(dt,focused)
	if focused==false then return 0 end
	return math.clamp(tonumber(dt)or 0,0,Lessons.MaxDt)
end
-- Beta 44 (ARCH-REVIEW-SIMPLIFY 5): what the deck tour's end owes this save, from live latches.
--   "card"    the tour seen (or a field round played), not graduated, the need bubbles not ended another way: "You're all set!" (with the +5
--             welcome gift); its showing asks "done:finished" (the server saves `done` and `needs` together)
--   "silent"  the tour seen and the need bubbles already over (an older build latched `needs`): graduate, no card
--   nil       still in the course, graduated, or not owed the chain
function Lessons.allSet(f)
	if type(f)~="table"or f.on~=true or f.graduated==true then return nil end
	local l=f.latched or {}
	-- beta 46 note 1 (DIAGNOSIS 1, fix 3): a field round played counts as the tour seen (Lessons.done), so a missed tour
	-- still ends the course this session; the server backfills the latch from the round only at the next load
	local seen=l.deckTour==true or Lessons.done("deckTour",f)
	-- the deck lesson ignored in three sessions (its `deck` latch) graduates too, without the card
	if not seen then return if l.deck then "silent"else nil end
	-- beta 60 (`order3`): "Tutorial complete!" waits for the tuck (or its waiver) and the stamp book (or its waiver)
	if f.order3==true and not(f.tucked==true and(f.stampCard==true or Lessons.done("stamp",f)))then return nil end
	-- the onboarding cuts (architect review 7): the stamp still owed is the card's to ask for, so never a silent end
	if f.stampCard==true and not Lessons.done("stamp",f)then return "card"end
	return if l.needs then "silent"else "card"
end

-- ── The controller ─────────────────────────────────────────────────────────────────────────────────────────────────
-- deps: state(), mask(), teach() -> on, park() -> false without a Pet Park, clock(), pointer (TeachPointer),
--   text(key) -> words, target(id, f) -> GuiObject, step (the words key) or nil (where the lesson's button is now and
--   whether it may show: the gate, the screens), event(name), send(request) (the teachMark remote: "<id>", "park:<id>",
--   "done:finished", "done:skipped"), wipe() -> lesson A's wipe is playing, visit() -> the pet screen's opening number
function Lessons.new(deps)
	return setmetatable({d=deps,session={skipped={},asked={},parked={}},shown=nil,doneSent={},seenSent={},live=0,sent={}},Lessons)
end
function Lessons:teaching()return self.d.teach~=nil and self.d.teach()==true end
-- deps (beta 60, optional): order3() (Onboard `order3`), nestOn() (Onboard `nest`); beta 61 row 3 (optional):
--   stampCard() (the onboarding cuts, optional: Onboard.stampCardOn);
--   stampDone() once the stamp card's ring saved the book (the quest log is open: close it and the menu)
function Lessons:read()
	local d=self.d
	return Lessons.facts(d.state(),{teach=self:teaching(),mask=d.mask and d.mask(),park=d.park and d.park(),
		teachMask=self.live,wipe=d.wipe~=nil and d.wipe()==true,visit=d.visit and d.visit(),
		order3=d.order3~=nil and d.order3()==true,nestOn=if d.nestOn then d.nestOn()~=false else nil,
		deckWait=d.deckWait~=nil and d.deckWait()==true,stampCard=d.stampCard~=nil and d.stampCard()==true})
end
function Lessons:current()return Lessons.next(self:read(),self.session)end
-- One request to the server, once a session (it ORs bits in, so a repeat would cost nothing anyway).
function Lessons:send(request)
	if self.sent[request]then return end
	self.sent[request]=true
	if self.d.send then pcall(self.d.send,request)end
end
-- Save a latch now: this session counts it at once, the server ORs it in. Teach off: nothing.
function Lessons:latch(id)
	if not self:teaching()or not Teach.validId(id)then return false end
	if Teach.has(self.live,id)then return false end
	self.live=Teach.with(self.live,id)
	self:send(id)
	return true
end
-- Settings > Skip the tips (graduation rule 2): the server saves `done`; this session stops at once.
-- Onboarding guardrails (P1 9): `anyway` asks with `teach` off too (TeachWiring shows the row while the Bear's guide still
-- runs); the server takes it for a save in the course and waives the tuck with it.
function Lessons:skipAll(anyway)
	if not self:teaching()and anyway~=true then return false end
	self.live=Teach.with(Teach.with(self.live,"done"),"tuckWaived") -- this session, as the server saves it
	self:send("done:skipped")
	self:hide()
	return true
end
function Lessons:graduated()return self:read().graduated==true end
-- The window has focus (deps.focused; none: always).
function Lessons:focused()return self.d.focused==nil or self.d.focused()~=false end
-- Beta 44: the course is over (the all-set card showed, or the tour's end owed no card): the server saves `done` and
-- `needs` in one write; this session stops at once.
function Lessons:finish()
	if not self:teaching()or self:graduated()then return false end
	self.live=Teach.with(Teach.with(self.live,"done"),"needs")
	self:send("done:finished")
	self:hide()
	return true
end
-- "Later" on the Paint card: the pot is kept, the deck lesson comes next.
function Lessons:skip(id)self.session.skipped[id]=true end
-- A card asked for a lesson now ("What's next?" asks for the Menu). True when that lesson is not done (the card then
-- leaves the opening to the pointer).
function Lessons:ask(id)
	local f=self:read()
	if not f.on or f.graduated or Lessons.done(id,f)then return false end
	self.session.asked[id]=true
	self.session.parked[id]=nil
	return true
end
function Lessons:event(name,id)
	if self.d.event then pcall(self.d.event,name,id)end
end
function Lessons:hide()
	self.shown=nil
	if self.d.pointer then self.d.pointer:hide()end
end
function Lessons:step(now,dt)
	local f=self:read()
	-- the facts close lessons, whoever caused them
	for _,id in ipairs(Lessons.Order)do
		if f.on and Lessons.done(id,f)and self.seenSent[id]and not self.doneSent[id]then self.doneSent[id]=true;self:event("TeachDone",id)end
	end
	-- Stats learned in this pet screen visit: the Wardrobe waits for the next one.
	if f.on then
		local statsDone=Lessons.done("stats",f)
		if self.statsBefore==nil then self.statsBefore=statsDone
		elseif statsDone and not self.statsBefore and self.session.statsVisit==nil then self.session.statsVisit=f.visit end
	end
	-- Beta 44 (ARCH-REVIEW-SIMPLIFY 5): no automatic "done:finished" here any more (with the course just the tour it would
	-- graduate before the card); the all-set card at the tour's end asks for it (Lessons:finish).
	-- A save that saw its Paint card before this session: Dress up waits on the pet screen (it shows there whenever the
	-- screen opens) and the deck lesson may come first (brief: "Rejoins mid-lesson").
	if self.returned==nil and f.on then
		self.returned=f.paintSeen
		if self.returned then self.session.skipped.dress=true end
	end
	local id,target,words=nil,nil,nil
	-- Beta 43 Studio check: once saved (ResetSeen), the reset ring stays for the rest of this Back to white visit, so
	-- its words can be read; it lets go when the card leaves the screen.
	if self.session.resetHold then
		local ok,t,w=pcall(self.d.target,"reset",f)
		if ok and t and w=="reset"then id,target,words="reset",t,w else self.session.resetHold=nil end
	end
	-- Beta 60 (`order3`): the stamp just landed (its pointer was up, stamp 1 now on the card): "A new stamp every day!" still
	-- rings the card for StampSeen s before the book is saved. The quest log closed first: saved at once.
	local stampDone=Lessons.done("stamp",f)
	if f.on and f.order3 and self.session.stampOwed and stampDone and not self.session.stampRung then
		local ok,t,w=pcall(self.d.target,"stamp",f)
		if not id and ok and t and w=="stampDaily"and Lessons.stampBehind(f)then id,target,words="stamp",t,w
		else self.session.stampRung=true;if Lessons.stampBehind(f)then self:latch("stampBook")end end
	end
	-- an ignored stamp pointer comes back after its rest
	if self.session.stampBack and now>=self.session.stampBack then self.session.stampBack=nil;self.session.parked.stamp=nil end
	if not id then
		for _,candidate in ipairs(Lessons.candidates(f,self.session))do
			local ok,t,w=pcall(self.d.target,candidate,f)
			-- beta 60 review: the stamp card's ring only once the stamp is behind the save (never a guess from a hidden button)
			if ok and t and w and not(candidate=="stamp"and w=="stampDaily"and not Lessons.stampBehind(f))then id,target,words=candidate,t,w;break end
		end
	end
	if not(id and target and words)then
		if self.shown then self:hide()end
		if self.d.pointer then self.d.pointer:step(dt or 0)end
		return nil
	end
	local s=self.shown
	if not s or s.id~=id or s.target~=target or s.words~=words then
		s={id=id,target=target,words=words,since=now,shownFor=0}
		self.shown=s
		if not self.seenSent[id]then self.seenSent[id]=true;self:event("TeachShown",id)end
	else
		-- beta 44 (ARCH-REVIEW-SIMPLIFY 10): only time with the window focused counts (never `now - since`)
		s.shownFor+=Lessons.tick(dt,self:focused())
	end
	-- the reset lesson is show-only: saved once its ringed card has been on screen a moment (never asks for the tap)
	local showOnly=id=="reset"and words=="reset"
	if showOnly and s.shownFor>=Lessons.ResetSeen and not self.session.resetHold then self:latch("reset");self.session.resetHold=true end
	-- beta 60: the stamp's own last step is show-only too (after stamp 1, or today's stamp already claimed)
	if id=="stamp"then
		if words~="stampDaily"and not stampDone then self.session.stampOwed=true end
		if words=="stampDaily"then
			showOnly=true
			if s.shownFor>=Lessons.StampSeen and Lessons.stampBehind(f)then
				self.session.stampRung=true;self:latch("stampBook")
				self:hide()
				-- beta 61 row 3: the stamp landed and its animation is over: the quest log and the menu close by themselves
				if not self.session.stampClosed then
					self.session.stampClosed=true
					if self.d.stampDone then pcall(self.d.stampDone)end
				end
				return nil
			end
		end
	end
	if id=="stamp"and Lessons.ignored(s.shownFor)and not showOnly then
		-- untouched: it fades for StampRest s (never the whole session) and the server counts it toward its waiver
		self.session.parked.stamp=true
		self.session.stampBack=now+Lessons.StampRest
		if self.d.send then pcall(self.d.send,"park:stamp")end
		self:hide()
		return nil
	end
	if Lessons.ignored(s.shownFor)and not showOnly then
		-- untouched: it fades, and this lesson waits for the next session (the third such session latches it)
		self.session.parked[id]=true
		if Teach.Parkable[id]~=nil then self:send("park:"..id)end
		-- beta 60 review (order3): an ignored deck pointer also counts toward the server's tour waiver
		if id=="deck"and f.order3 and self.d.send then pcall(self.d.send,"park:tour")end
		self:hide()
		return nil
	end
	if self.d.pointer then
		local keys=Lessons.Keys[words]or {}
		self.d.pointer:show(target,self.d.text(Lessons.Words[words]or words),keys)
		self.d.pointer:step(dt or 0)
	end
	return id,words
end
return Lessons
