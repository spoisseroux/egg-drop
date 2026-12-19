-- The lessons' wiring (artifacts/qa-2026-11-27-beta42/TEACH-MORE-BRIEF.md, ARCH-REVIEW-TEACH 11): init.client sits at
-- Luau's 200 top-level-local limit, so the reset lesson's target, the deck tour (DeckTour), the all-set card's moment,
-- the Things rows' Show me pointer and Settings > Skip the tips live here. init.client's teach block makes one of these
-- and calls target(id) for the ids it does not draw itself, and step() every frame. Onboard `teach` off: nothing drawn.
-- Beta 44, onboarding shorter (artifacts/qa-2026-11-28-beta44/ONBOARD-SIMPLIFY-BRIEF.md sections 2 and 4,
-- ARCH-REVIEW-SIMPLIFY 2 to 5, 9 and 11):
--   reset     the pet screen's Dress up ("One more thing!"), then Back to white on the Colour tab (HueEggView:teachWhite)
--   tour      DeckTour with the deck's ready gate (its boot), the drop hold (deck.tourHold) and the close after it
--   all set   once the tour is latched and the board is back in the garden, free, AllSetAfter s later: "You're all set!"
--             (deps.allSet, the card with the +5 welcome gift; its showing graduates: Lessons:finish). A save whose need
--             bubbles were already over graduates silently. Once a session.
--   show me   the Things row Customize: the pet screen, Customize ringed, then the Colour tab (one TeachPointer of its
--             own, gone on the tap or after ShowFor s; asked for, so graduates get it too). Beta 60 row 8: the Dress up
--             row opens the Wardrobe itself (init.client's things.act), so it has no ring
--   stats     beta 46 note 13: the Things row See your pet's stats: the pet screen, its Stats button ringed ("See {pet}
--             grow!") until the Stats panel opens; the panel open (from anywhere) latches `stats`, which ticks the row
--   book, style  opened from Things to do: their coach bits, once the first-visit card had its moment (Things ticks)
-- The old lessons' targets (quests, snacks, stats, wardrobe) and the round tips are gone; their bits stay.
-- Beta 60 (Onboard `order3`, PLAN-ONBOARD-ORDER): the stamp book lesson's targets (Wiring:target "stamp"), only in the
-- garden (a round's Menu is the Pocket menu): the Menu button, the hub's Quests tile, the quest log's Stamp button, then
-- the stamp card ("A new stamp every day!"); and the all-set card at the course's end is "Tutorial complete!".
-- deps: lessons (TeachLessons), teach() -> on, clientUI, roomView, board, attr(name), playerGui(), text(key, vars),
--   live(node) (TeachPointer.live), pointer (a TeachPointer for the tour), showPointer (a TeachPointer for Show me),
--   picker (the Settings screen, DeckPicker), toast(key), event(name), close() (leave the deck: clientUI.leaveDeck),
--   gardenFree() (nothing up in the garden), allSet() (show the card), focused() (the window has focus),
--   menu() (beta 60: the machine hub, MachineHub)
-- The onboarding cuts (PLAN-ONBOARD-CUTS, its architect review; optional deps, off when missing):
--   tourPlay() (Onboard.tourPlayOn): the tour hands over its round; time on the deck never runs AllSetWait down; after the
--             first results have settled, one ring on their Leave says what waits in the garden (Wiring:stepLeave)
--   recap() -> {visible, pending, canLeave, leave (GuiObject), key} the deck's results screen
--   hold() -> the end card waits (the Bonus Egg's card about to open, the Favourite step), inside AllSetWait
--   stampCard: the facts' own (TeachLessons); the end card asks for today's stamp, so the book is latched first when the
--             day's stamp is already behind the save (the server refuses every latch after `done`)
local Tour=require(script.Parent.DeckTour)
local Wiring={};Wiring.__index=Wiring
Wiring.AllSetAfter=.6 -- s in the free garden after the tour before the card
Wiring.ShowFor=12     -- s a Show me ring waits on one target (focused time) before it goes
Wiring.ColourSeen=1.5 -- s the Colour tab is ringed while already open before Show me counts it seen
Wiring.MarkAfter=1.5  -- s after Things opened the book or Deck style before its coach bit is sent (its own card first)
-- Onboarding guardrails (ONBOARDING-GUARDRAILS P0 4): the card owed waits at most this long (focused time) for a free
-- garden (an open card, a docked pet, a reveal that never cleared); then the course finishes silently.
Wiring.AllSetWait=90
Wiring.LeaveAfter=2.5 -- s the first results are up and saved (the Stars counted) before the ring on Leave

-- Pure: the Show me ring's target now. kind "customize" | "stats"; view: {hueOpen, tab, statsOpen}.
-- -> "dressUp" | "tab" | "stats" | "done". The Colour tab is the Customize screen's first, so it is ringed a moment,
-- then done. Stats: the pet screen's Stats button until the Stats panel is open. Beta 60 row 8: no "dress" kind (its
-- Things row opens the Wardrobe directly); any other kind is done.
Wiring.ShowKinds=table.freeze({customize=true,stats=true})
function Wiring.showTarget(kind,view)
	view=view or {}
	if kind=="stats"then return if view.statsOpen==true then "done"else "stats"end
	if kind~="customize"then return "done"end
	if not view.hueOpen then return "dressUp"end
	return "tab"
end

function Wiring.new(deps)
	local self=setmetatable({d=deps,visit=0,focused=false,allSetDone=false,freeSince=nil,show=nil},Wiring)
	local d=deps
	local ui=d.clientUI
	self.tour=Tour.new({
		facts=function()return d.lessons:read()end,
		ctx=function()return self:round()end,
		deck=function()return ui.deck end,
		latch=function(id)d.lessons:latch(id)end,
		text=function(key,vars)return d.text(key,vars)end,
		pointer=d.pointer,
		hold=function(on)if ui.deck then ui.deck.tourHold=on==true end end,
		close=function()return d.close and d.close()end,
		event=d.event,
		playerGui=d.playerGui,
		play=d.tourPlay,
	})
	self:settings()
	return self
end
function Wiring:on()return self.d.teach()==true end
-- The round as the tour reads it.
function Wiring:round()
	local d=self.d
	local ui=d.clientUI
	local board=d.board
	local overlay=false
	pcall(function()overlay=ui.deckOverlayOpen()==true or(ui.anyModalOpen~=nil and ui.anyModalOpen()==true)end)
	local over=false
	pcall(function()over=ui.roundOver()==true end)
	return{mode=board:GetAttribute("Mode"),phase=if board:GetAttribute("HatchActive")==true then d.attr("FieldPhase")else nil,
		guided=board:GetAttribute("HeatGuided")==true,drops=d.attr("Drops")or 0,over=over,overlay=overlay}
end
-- The Garden Dash lesson is a Things row now (beta 44): the row never leads the list for it.
function Wiring:dashOpen()return false end
-- Settings > Skip the tips (graduation rule 2): one confirm; the row shows only while there is something to skip.
-- Onboarding guardrails (P1 9): "something to skip" is the course open whatever the `teach` switch says: the lessons'
-- course, or the Bear's guide still running this session (Wiring.courseOpen). The server ends it and waives the tuck.
-- Pure: is there a course to skip? f: the lessons' facts; guide: {running, done} of the Bear's guide (BearNeeds).
function Wiring.courseOpen(f,teachOn,guide)
	if type(f)=="table"and f.graduated==true then return false end
	if teachOn==true and type(f)=="table"and f.on==true then return true end
	return type(guide)=="table"and guide.running==true and guide.done~=true
end
function Wiring:guideState()
	local needs=self.d.clientUI and self.d.clientUI.needs
	if type(needs)~="table"then return nil end
	return {running=needs.guide==true and not needs.dead,done=needs.allSet==true}
end
function Wiring:settings()
	local picker=self.d.picker
	if not picker then return end
	picker.skipTipsShown=function()
		return Wiring.courseOpen(self.d.lessons:read(),self:on(),self:guideState())
	end
	picker.onSkipTips=function()
		local Confirm=require(script.Parent.ConfirmDialog)
		local handle=Confirm.ask({title=self.d.text("teach.skipTitle"),line=self.d.text("teach.skipLine"),confirm=self.d.text("teach.skipYes"),
			onConfirm=function()
				if self.d.lessons:skipAll(true)then
					-- the Bear's guide goes for this session too (with `teach` off its bubbles do not read the latch)
					local needs=self.d.clientUI and self.d.clientUI.needs
					if needs and not self:on()and needs.abandon then pcall(needs.abandon,needs)end
					self.tour:destroy()
					if self.d.toast then pcall(self.d.toast,"teach.skipDone")end
					if picker.skipTipsButton then picker.skipTipsButton.Visible=false;pcall(picker.layout,picker)end
				end
			end})
		return handle~=nil
	end
end

-- Beta 60 (`order3`): the stamp book's step now, from what is open. view = {mode (the board's), log = {visible, tab,
-- stamp (the Stamp button is up), card (the stamp card is drawn)}, menu = {open, page (Things to do's page in it)},
-- free (the garden is free)}. -> "stampTap" | "stampDaily" | "stampQuests" | "stampMenu", or nil (wait).
function Wiring.stampStep(view)
	view=view or {}
	if view.mode~="Room"then return nil end -- never mid-round: there the Menu is the Pocket menu
	local log=view.log or {}
	if log.visible then
		if log.tab~="daily"then return nil end
		if log.stamp then return "stampTap"end
		return if log.card then "stampDaily"else nil
	end
	local menu=view.menu or {}
	if menu.open then return if menu.page then nil else "stampQuests"end
	return if view.free then "stampMenu"else nil
end
-- Pure (beta 61 row 3): is `rect` ({x, y, w, h}, screen px) shown inside `clip` (the same)? Its centre inside, and at
-- least ShownPart of its area (a tile's lip or shadow past a list's edge still counts; a button below the fold does not).
Wiring.ShownPart=.75
function Wiring.inside(rect,clip)
	if type(rect)~="table"or type(clip)~="table"then return false end
	if(rect.w or 0)<=0 or(rect.h or 0)<=0 then return false end
	local cx,cy=rect.x+rect.w/2,rect.y+rect.h/2
	if cx<clip.x or cy<clip.y or cx>clip.x+clip.w or cy>clip.y+clip.h then return false end
	local w=math.min(rect.x+rect.w,clip.x+clip.w)-math.max(rect.x,clip.x)
	local h=math.min(rect.y+rect.h,clip.y+clip.h)-math.max(rect.y,clip.y)
	return w>0 and h>0 and w*h>=rect.w*rect.h*Wiring.ShownPart
end
-- Beta 61 row 3 (the ring "pointing past the bottom of the screen"): is `target` really on screen, not only Visible? It
-- must show (Wiring.inside) inside every scrolling frame (and clipping frame) above it and inside its ScreenGui.
-- TeachPointer.live only reads Visible, so a button scrolled below a list's fold passed and the hand pointed off screen.
function Wiring.inView(target)
	if typeof(target)~="Instance"or not target:IsA("GuiObject")then return false end
	local function box(node,scroller)
		local at=node.AbsolutePosition
		local size=if scroller then node.AbsoluteWindowSize else node.AbsoluteSize
		return{x=at.X,y=at.Y,w=size.X,h=size.Y}
	end
	local rect=box(target)
	local node=target.Parent
	while node do
		if node:IsA("ScrollingFrame")then
			if not Wiring.inside(rect,box(node,true))then return false end
		elseif node:IsA("GuiObject")and node.ClipsDescendants then
			if not Wiring.inside(rect,box(node))then return false end
		elseif node:IsA("LayerCollector")then
			local size=node.AbsoluteSize
			return Wiring.inside(rect,{x=0,y=0,w=size.X,h=size.Y})
		end
		node=node.Parent
	end
	return false
end
function Wiring:stampTarget()
	local d=self.d
	local ui=d.clientUI
	local live=d.live
	local log=ui.questLog
	local menu=d.menu and d.menu()
	local open=false
	pcall(function()open=menu~=nil and menu:isOpen()==true end)
	local stamp=log and log.stampButton
	-- beta 61 row 3: the ring after the stamp is on the stamp card itself (the 7 slots), not the whole wide block
	local card=log and log.stampView and log.stampView.root or(log and log.panel)
	local view={mode=d.board:GetAttribute("Mode"),
		log={visible=log~=nil and log.visible==true,tab=log and log.tab,stamp=stamp~=nil and stamp.Visible and live(stamp),card=card~=nil and live(card)},
		menu={open=open,page=open and menu.pageOn==true},
		free=d.gardenFree==nil or d.gardenFree()==true}
	local step=Wiring.stampStep(view)
	-- beta 61 row 3: on a phone the stamp block is below the list's fold: scroll it up, and point only once it is in view
	if step=="stampTap"or step=="stampDaily"then
		if log.revealStamp then pcall(log.revealStamp,log)end
		local node=if step=="stampTap"then stamp else card
		return if Wiring.inView(node)then node else nil,step
	end
	if step=="stampQuests"then
		local tile=menu.body and menu.body:FindFirstChild("Tile_quests",true)
		return if live(tile)and Wiring.inView(tile)then tile else nil,step
	end
	if step=="stampMenu"then
		local room=d.roomView
		local button=room.controls and room.controls:FindFirstChild("Menu")
		return if live(button)then button else nil,step
	end
	return nil
end
-- Beta 61 row 3: the stamp landed and the book is saved (TeachLessons deps.stampDone): the quest log and the menu close by
-- themselves (never back to the hub), so the course's end card ("Tutorial complete!") can show in the free garden.
function Wiring:stampDone()
	local ui=self.d.clientUI
	if not ui then return false end
	ui.questFromHub=nil
	if ui.closeAllMenus then
		local ok,closed=pcall(ui.closeAllMenus,"tutorial")
		return ok and closed==true
	end
	return false
end
-- The reset lesson's target (and beta 60's stamp book): -> GuiObject, words key; or nil.
function Wiring:target(id,f)
	local d=self.d
	local ui=d.clientUI
	local room=d.roomView
	local live=d.live
	if id=="stamp"then return self:stampTarget()end
	if id~="reset"then return nil end
	local focus=room.focusing==true and room.focusUI or nil
	local hue=ui.hueView
	if hue~=nil and hue.shade.Visible and ui.hueReturn=="focus"then
		local card=hue.teachWhite and hue:teachWhite()
		return if live(card)then card else nil,"reset"
	end
	local button=focus and focus.dressUpButton
	-- the reset waits for lesson A's wipe (Lessons.ready) and any card on the pet screen
	return if live(button)then button else nil,"more"
end

-- ── Show me (ARCH-REVIEW-SIMPLIFY 11: its own pointer; the lessons' hides itself every frame) ───────────────────────
-- Customize or Dress up from Things to do: the pet screen is opened by the caller; this rings the way through it.
function Wiring:showMe(kind)
	if not Wiring.ShowKinds[kind]then return false end
	self.show={kind=kind,stage=nil,shownFor=0,colourFor=0}
	return true
end
function Wiring:stepShow(dt)
	local s=self.show
	local pointer=self.d.showPointer
	if not s then return end
	local d=self.d
	local ui=d.clientUI
	local room=d.roomView
	local hue=ui.hueView
	local hueOpen=hue~=nil and hue.shade.Visible and ui.hueReturn=="focus"
	local stage=Wiring.showTarget(s.kind,{hueOpen=hueOpen,tab=hueOpen and hue.tab or nil,statsOpen=self:statsOpen()})
	local node,words=nil,nil
	if stage=="stats"then
		local focus=room.focusing==true and room.focusUI or nil
		node,words=focus and focus.statsButton,"teach.stats"
		-- the pet screen closed without the panel: Show me is over
		if not focus and room.focusTransitioning~=true and s.stage=="stats"and s.shownFor>1 then self:endShow();return end
	elseif stage=="dressUp"then
		local focus=room.focusing==true and room.focusUI or nil
		node,words=focus and focus.dressUpButton,"teach.dress"
		-- the pet screen closed (or never opened) and no paint screen: Show me is over
		if not focus and room.focusTransitioning~=true and s.stage=="dressUp"and s.shownFor>1 then self:endShow();return end
	elseif stage=="tab"then
		local tab=hue.editorTabs and hue.editorTabs.hue
		node,words=tab,"teach.colour"
		if hue.tab=="hue"then
			s.colourFor+=require(script.Parent.TeachLessons).tick(dt,self:focusedNow())
			if s.colourFor>=Wiring.ColourSeen then self:endShow();return end
		end
	else self:endShow();return end
	if stage~=s.stage then s.stage=stage;s.shownFor=0 end
	s.shownFor+=require(script.Parent.TeachLessons).tick(dt,self:focusedNow())
	if s.shownFor>=Wiring.ShowFor then self:endShow();return end
	if pointer then
		-- the Stats button's own gamepad key (Y) on its label, as the old stats lesson had
		if node and d.live(node)then pointer:show(node,d.text(words),if stage=="stats"then {glyph="Y"}else {})else pointer:hide()end
		pointer:step(dt or 0)
	end
end
function Wiring:endShow()
	self.show=nil
	if self.d.showPointer then self.d.showPointer:hide()end
end
function Wiring:focusedNow()return self.d.focused==nil or self.d.focused()~=false end
-- The Stats panel (StatsHost) is open now.
function Wiring:statsOpen()
	local stats=self.d.clientUI.stats
	local ok,open=pcall(function()return stats~=nil and stats.isOpen~=nil and stats.isOpen()==true end)
	return ok and open==true
end
-- Book and Deck style opened from Things to do (ARCH-REVIEW-SIMPLIFY 9): the coach bit that ticks their row, sent once
-- the screen's own first-visit card had its moment (it sets the same bit when it shows).
function Wiring:opened(id)
	if id~="book"and id~="style"then return end
	local coach=self.d.clientUI.coach
	task.delay(Wiring.MarkAfter,function()
		local Coach=require(game:GetService("ReplicatedStorage").Shared.CoachMarks)
		if coach and not Coach.has(coach.mask,id)then pcall(coach.mark,coach,id)end
	end)
end

-- ── The all-set card (ONBOARD-SIMPLIFY-BRIEF 4, ARCH-REVIEW-SIMPLIFY 5) ─────────────────────────────────────────────
function Wiring:stepAllSet(now,dt)
	if self.allSetDone then return end
	local d=self.d
	local Lessons=require(script.Parent.TeachLessons)
	local owed=Lessons.allSet(d.lessons:read())
	if not owed then self.freeSince=nil;self.allSetWaited=0;return end
	if owed=="silent"then self.allSetDone=true;d.lessons:finish();return end
	local free=not self.tour:busy()and d.board:GetAttribute("Mode")=="Room"and(d.gardenFree==nil or d.gardenFree()==true)
		and not(d.hold~=nil and d.hold()==true)
	if not free then
		self.freeSince=nil
		-- the onboarding cuts: they are playing the round the tour left them; the card waits for the garden however long
		if d.board:GetAttribute("Mode")~="Room"and self:tourPlays()then return end
		-- guardrails: owed, but the garden never frees up: finish the course quietly after AllSetWait s of focus
		self.allSetWaited=(self.allSetWaited or 0)+Lessons.tick(dt,self:focusedNow())
		if self.allSetWaited>=Wiring.AllSetWait then self.allSetDone=true;d.lessons:finish()end
		return
	end
	self.freeSince=self.freeSince or now
	if now-self.freeSince<Wiring.AllSetAfter then return end
	self.allSetDone=true
	local f=d.lessons:read()
	if f.stampCard==true and Lessons.stampBehind(f)then d.lessons:latch("stampBook")end
	-- the card graduates as it shows; no card (it could not open): graduate anyway, the gift's own retry pays later (with
	-- `stampcard`, once today's stamp is on the card from Quests)
	local ok,shown=pcall(function()return d.allSet and d.allSet()end)
	if not(ok and shown==true)then d.lessons:finish()end
end

-- ── The way back after the first round (the onboarding cuts, FABLE-ONBOARD-CUTS 5) ──────────────────────────────────
function Wiring:tourPlays()return self.d.tourPlay~=nil and self.d.tourPlay()==true end
-- Pure: what waits in the garden, as a words key. f: the lessons' facts.
function Wiring.leaveWords(f)
	if type(f)=="table"and f.tucked~=true then return "teach.leaveEgg"end
	if type(f)=="table"and f.stampCard==true and not require(script.Parent.TeachLessons).stampBehind(f)then return "teach.leaveStamp"end
	return "teach.leaveGarden"
end
-- Pure: is the ring due? f: the facts; r: deps.recap's; since: s the results have been up and saved.
function Wiring.leaveDue(f,r,since)
	if type(f)~="table"or f.on~=true or f.graduated==true or not require(script.Parent.TeachLessons).done("deckTour",f)then return false end
	return type(r)=="table"and r.visible==true and r.pending~=true and r.canLeave~=false and r.leave~=nil and(since or 0)>=Wiring.LeaveAfter
end
-- One results screen a session; Replay stays theirs, no key is bound.
function Wiring:stepLeave(now,dt)
	local d=self.d
	local function away()if self.leaveOn then self.leaveOn=false;if d.pointer then d.pointer:hide()end end end
	if self.leaveDone or d.recap==nil or self.tour:busy()or not self:tourPlays()then away();return end
	local r=d.recap()
	if type(r)~="table"or r.visible~=true then
		self.leaveSince=nil
		-- they chose (Leave or Replay): never again this session; a menu over the results (Quests) only puts it away
		if self.leaveOn then away();if not self:round().overlay then self.leaveDone=true end end
		return
	end
	if r.pending==true then self.leaveSince=nil;away();return end
	self.leaveSince=self.leaveSince or now
	if self:round().overlay then away();return end
	local f=d.lessons:read()
	if not Wiring.leaveDue(f,r,now-self.leaveSince)or not d.live(r.leave)then away();return end
	self.leaveOn=true
	if d.pointer then
		d.pointer:show(r.leave,d.text(Wiring.leaveWords(f)),{gui=self.tour:overlayFor(r.leave),rect=true,labelOver=r.block})
		d.pointer:step(dt or 0)
	end
end

-- Every frame: the pet screen's visits, the tour, the all-set card, Show me.
function Wiring:step(now,dt)
	local d=self.d
	local okShow,why=pcall(self.stepShow,self,dt)
	if not okShow then self.show=nil;warn("[Teach] show me: "..tostring(why))end
	if not self:on()then
		-- off (or switched off mid-tour): put everything away once, then a look each frame
		if not self.off then self.off=true;self.tour:destroy()end
		return
	end
	self.off=false
	-- beta 46 note 13: the Stats panel seen (from Show me or anywhere): the `stats` latch ticks the Things row
	if not self.statsSeen and self:statsOpen()then self.statsSeen=true;pcall(d.lessons.latch,d.lessons,"stats")end
	local room=d.roomView
	local focusing=room.focusing==true
	if focusing and not self.focused then self.visit+=1 end
	self.focused=focusing
	local ok,tourWhy=pcall(self.tour.step,self.tour,now,dt)
	-- Code review (beta 45): a tour that throws lets go of the drop hold at once (destroy releases hold, keys, veils)
	if not ok then warn("[DeckTour] "..tostring(tourWhy));pcall(self.tour.destroy,self.tour)end
	local okLeave,leaveWhy=pcall(self.stepLeave,self,now,dt)
	if not okLeave then self.leaveDone=true;if d.pointer then pcall(d.pointer.hide,d.pointer)end;warn("[Teach] leave: "..tostring(leaveWhy))end
	local okSet,setWhy=pcall(self.stepAllSet,self,now,dt)
	-- guardrails (P0 4): an error still ends the course (it never stays open with the card gone for the session)
	if not okSet then self.allSetDone=true;pcall(d.lessons.finish,d.lessons);warn("[Teach] all set: "..tostring(setWhy))end
end
function Wiring:destroy()
	self.tour:destroy()
	self:endShow()
end
return Wiring
