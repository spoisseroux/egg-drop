-- The deck tour (Onboard "teach"). Beta 44 redesign: artifacts/qa-2026-11-28-beta44/ONBOARD-SIMPLIFY-BRIEF.md section 2 and
-- ARCH-REVIEW-SIMPLIFY 2 to 4; Spencer's beta 44 notes 6, 8, 9 and 10 ("dont make the player finish a whole game then,
-- just go thru the onboarding things there and close the pocket deck automatically and continue to the next thing").
--   When      `deckTour` not latched, no field round played, a field round on the deck (not Welcome), nothing dropped,
--             no layer up, and the deck READY: a boot finished (or skipped) since this deck opened and the boot's screen
--             gone, then ReadyAfter s (a deck with no boot at all: NoBoot s after it opened). Nothing is drawn before.
--   Holds     while the tour runs (and until the deck has closed after it) every drop and item is held: deck.tourHold,
--             read where the drop and the item are sent (init.client). So a tap means Next everywhere.
--             Beta 46 note 1 (DIAGNOSIS 1): also from the moment this opener is due the tour, before the gate is ready
--             (`pending`): the board took drops from 1.05 s while the gate waited, and one drop lost the tour for good.
--             Let go when the opener stops qualifying (left, over, a layer up), the layout has no step, or PendingGiveUp.
--   Steps     six, one line each, on the deck's own cards, the rest dimmed (DeckScreen:teachDim); a step whose card this
--             layout does not have is left out when the tour starts (the "1/6" count is the real number):
--               1 Goals "Do these to win!"   2 Balls left "Win before they run out!"
--               3 Win pays, Difficulty lit with it "A win pays Stars ★" (+ "Harder pays more" on Difficulty, unguided)
--               4 Score "Your high score. Goals win Stars!"   5 Chain "Merge fast for a chain!"
--               6 the quest clipboard (or Daily quests) "Tap here for quests ★"
--   Next      a tap anywhere, Enter, Space, gamepad A or R1. Skip: the Skip pill, B or L1. No timer: untouched, it stays.
--   Ends      past step 6: latches deckTour, level, quests; the pointer goes and CloseAfter s later the deck closes by
--             itself (deps.close, the normal Back path, retried until the board is in the garden). Skip: the same latches,
--             the deck stays open with the round live (they chose to play); the hold lets go SkipGrace s later.
--   Left      the deck left before the end: nothing saved, the tour waits for the next ready opener.
-- The dealt round never gets a drop, so leaving it is the "fresh board" case (no award, no round counted:
-- TourRound.spec). Graduated (`done`) or a save never owed the chain: nothing. Pure rules first (DeckTour.spec).
-- Beta (61) row 8 (Spencer: "i accidentally skipped the pocket deck tutorial bc i kept clicking the controls accidentally,
-- maybe make the player click the box to acknowledge ... or only the a will progress if the screen is not pressed / wait
-- a second after the pocket deck opens up and the tutorial is shown"): the tour moves on only by its own box.
--   Next      a tap or click on the box (the pointer's words, "Do these to win!  1/6"), or A / Enter while no finger is
--             on the screen (Tour.keyOk: none down, none lifted in the last TouchGap s). A tap anywhere else, the d-pad,
--             Space, R1, B and L1 do nothing (the keys are still sunk, so they never reach the deck under the tour).
--   Skip      only the Skip button inside the box (the box keeps SkipRoom px for it at its right end).
--   Settle    nothing moves it for Settle s after the deck opened and after each step shows (Tour.settled).
-- Tour:press(action) is the input's way in (the box, the keys); Tour:act stays the step itself.
-- Beta (62) row 16 (Spencer: "i couldn't click the pocket deck screen or a to continue! I just had to click skip (which i
-- don't even want, remove the skip option)"): the box hit test by position never landed on a phone. Now real buttons in the
-- tour's overlay, over the sink: the box, the lit card and the deck's on-screen A (Tour.Targets); their Activated is
-- Next. A / Enter keys as before. No Skip anywhere (the Back arrow still leaves the deck; the tour waits for the next opener).
-- The onboarding cuts (PLAN-ONBOARD-CUTS, FABLE-ONBOARD-CUTS; Onboard `tourplay`, optional dep play()): the last step is
-- "Your turn! Drop one!" on the NEXT card, and its Next hands over the live round: the same latches, no close, and the
-- hold lets go SkipGrace s later. Read once, when the tour starts. Off: step 6 and the close, as above.
local Tour={};Tour.__index=Tour
Tour.Steps=table.freeze({
	table.freeze({id="goals",cards=table.freeze({"Goals"}),words="teach.tour1"}),
	table.freeze({id="balls",cards=table.freeze({"EggsLeft"}),words="teach.tour2"}),
	table.freeze({id="pays",cards=table.freeze({"WinPays"}),also="Difficulty",words="teach.tourPays",sub="Difficulty",subWords="teach.tourHarder"}),
	table.freeze({id="score",cards=table.freeze({"Score"}),words="teach.tourScore"}),
	table.freeze({id="chain",cards=table.freeze({"Chain"}),words="teach.tourChain"}),
	table.freeze({id="quests",cards=table.freeze({"QuestHandle","DailyQuests"}),words="teach.tourQuests"}),
})
-- `tourplay`: the same first five, then the ball they are about to drop (Goals on a layout with no NEXT card).
Tour.PlaySteps=table.freeze({Tour.Steps[1],Tour.Steps[2],Tour.Steps[3],Tour.Steps[4],Tour.Steps[5],
	table.freeze({id="play",cards=table.freeze({"Next","Goals"}),words="teach.tourPlay"})})
function Tour.stepsFor(play)return if play==true then Tour.PlaySteps else Tour.Steps end
-- Keys by name (KeyCode names), bound at High+900 only while a step shows (they sink: no drop, no item, no Back).
-- Beta 61 row 8: only A and Enter go on; Space, R1, B and L1 are sunk and do nothing (no key skips).
Tour.KeyNames=table.freeze({next=table.freeze({"Return","KeypadEnter","ButtonA"}),sink=table.freeze({"Space","ButtonR1","ButtonB","ButtonL1"})})
-- Never the tour's: aiming, the menu, the items' own keyboard key, leaving.
Tour.Forbidden=table.freeze({"Left","Right","Up","Down","A","D","M","B","Backspace","Escape","ButtonX","ButtonY","ButtonSelect","ButtonStart","DPadLeft","DPadRight"})
Tour.Glyphs=table.freeze({key="ENTER",glyph="A"})
Tour.Saves=table.freeze({"deckTour","level","quests"})
Tour.ReadyAfter=.4   -- s after the boot is done before the first ring
Tour.NoBoot=1.5      -- s after the deck opened with no boot seen: ready anyway (beta 46: 4 s held drops that long)
Tour.PendingGiveUp=8 -- s the pending hold waits on a gate that never opens before it lets drops through (never stuck)
Tour.CloseAfter=.5   -- s after the last Next before the deck closes itself
Tour.CloseRetry=.25  -- s between two Back asks while the garden switch is busy
Tour.CloseGiveUp=10  -- s of asking before the tour lets go of the hold (the player can still leave by hand)
Tour.SkipGrace=.35   -- s the hold stays after Skip (the tap's own release never drops)
Tour.MissingGrace=1  -- s a step's card may be missing (the HUD rebuilding) before the tour moves past it
Tour.Settle=1        -- beta 61 row 8: s after the deck opened before anything moves the tour (taps then are ignored)
-- Beta (63) row 2 (Spencer: "on the pocket deck onboarding i had to click twice on some parts to get it to progress?"):
-- each step held taps for the full second, so a quick tap did nothing. A step's own settle is a short beat now, and a
-- tap inside it is remembered and acts when the beat ends (one tap, one step). The 1 s after the deck opens stays.
Tour.StepSettle=.35
-- Code review (beta 64): a double-tap's second tap landed in the next step's beat, was remembered and skipped that step.
-- A tap within Debounce s of the last step change is dropped, never remembered.
Tour.Debounce=.25
Tour.TouchGap=.3     -- beta 61 row 8: s after the last finger left the screen before A / Enter count
Tour.Targets=table.freeze({"box","card","a"}) -- beta 62 row 16: the tap targets that mean Next
Tour.TargetZ=998     -- over the sink (1) and the pointer's own drawing
-- Beta 49 note 4: while a step shows, one clear Active frame over the whole screen (the tour's overlay, DisplayOrder 11)
-- sinks every tap, so a tap on a lit card is Next and nothing under it (the deck's cards are plain Frames that never sink
-- a click: the Goals card's tap reached the Bonus Egg's pill in the garden behind the deck). The tour still reads the tap
-- (UserInputService.InputBegan fires for sunk input too) and finds the Skip pill under it by position. WorldInput holds
-- the world off all the while the deck is up as well.
Tour.Sink=table.freeze({name="EggDropTourSink",active=true,transparency=1,z=1})
-- The Skip pill sinks its tap (a TextButton, Active); the Harder pays more line lets every tap through.
Tour.Pills=table.freeze({skipPill=table.freeze({class="TextButton",active=true}),subPill=table.freeze({class="TextLabel",active=false})})

-- ── Pure ────────────────────────────────────────────────────────────────────────────────────────────────────────────
-- The round can carry the tour now: a field round on the deck, nothing dropped, not over, no deck layer up.
-- ctx: {mode, phase, guided, drops, over, overlay, ready}
function Tour.opener(ctx)
	ctx=ctx or {}
	return ctx.mode=="Board"and ctx.phase~=nil and ctx.phase~="Welcome"and(ctx.drops or 0)==0
		and ctx.over~=true and ctx.overlay~=true
end
-- Should the tour start on this opener? f: TeachLessons facts (on, graduated, latched, rounds); ctx.ready: the deck gate.
function Tour.wants(f,ctx)
	if type(f)~="table"or f.on~=true or f.graduated==true then return false end
	if(f.rounds or 0)>=1 or(f.latched or {}).deckTour then return false end
	return Tour.opener(ctx)and(ctx or {}).ready==true
end
-- The ready gate (ARCH-REVIEW-SIMPLIFY 3). g: {openedAt (the deck became visible), mark (boot finishes then), finishes,
-- playing, showing (the boot's screen still up, its fade)}. `boot.playing == false` alone is also true before a boot starts.
function Tour.bootDone(g,now)
	if type(g)~="table"or g.openedAt==nil then return false end
	if g.playing==true or g.showing==true then return false end
	if(g.finishes or 0)>(g.mark or 0)then return true end
	return now-g.openedAt>=Tour.NoBoot
end
-- The steps this layout has, in order (indices into Tour.Steps, or `steps`). has(name) -> the card is there.
function Tour.plan(has,steps)
	local out={}
	for index,s in ipairs(steps or Tour.Steps)do
		for _,name in ipairs(s.cards)do
			if has(name)then table.insert(out,index);break end
		end
	end
	return out
end
-- The position after `at` (1-based into the plan) for an action: the next position, or nil when the tour is over.
function Tour.after(at,count,action)
	if action~="next"then return nil end
	if at<count then return at+1 end
	return nil
end
-- "Do these to win!  1/6"
function Tour.label(line,count)
	if type(count)=="string"and count~=""then return line.."  "..count end
	return line
end
-- The tour's keys never take the aim, the menu or leaving (ARCH-REVIEW-SIMPLIFY 2: it does take Space, A and B now:
-- drops are held while it runs).
function Tour.keysSafe()
	for _,list in pairs(Tour.KeyNames)do
		for _,name in ipairs(list)do if table.find(Tour.Forbidden,name)then return false end end
	end
	return true
end
-- What a key does in the tour: "next" (A, Enter), or nil (a sunk key, or not the tour's).
function Tour.keyAction(name)
	if table.find(Tour.KeyNames.next,name)then return "next"end
	return nil
end
-- What a tap does: a tap target (the box, the lit card, the on-screen A) goes on; anything else (the board, the d-pad,
-- B, the old Skip): nothing. Beta 62 row 16: there is no Skip.
function Tour.tapAction(hit)
	if hit~=nil and table.find(Tour.Targets,hit)then return "next"end
	return nil
end
-- Beta 61 row 8: may A / Enter act? Not while a finger is on the screen (a touch phone's deck controls), nor TouchGap s
-- after the last one lifted. touching: fingers down now; liftedAt: when the last one lifted (nil: never).
function Tour.keyOk(touching,liftedAt,now)
	if(touching or 0)>0 then return false end
	return liftedAt==nil or(now or 0)-liftedAt>=Tour.TouchGap
end
-- Beta 61 row 8: has the tour settled? Settle s since the deck opened and since this step showed.
function Tour.settled(now,openedAt,shownAt)
	if type(now)~="number"then return false end
	if type(shownAt)~="number"or now-shownAt<Tour.StepSettle then return false end
	return Tour.opened(now,openedAt)
end
-- The deck has been open Settle s (taps before that are ignored, never remembered).
function Tour.opened(now,openedAt)
	return type(openedAt)~="number"or(type(now)=="number"and now-openedAt>=Tour.Settle)
end
-- Is the Harder pays more line on this step? Only on step 3, only on an unguided round (a guided one has no level).
function Tour.subOn(step,guided)return step~=nil and step.sub~=nil and guided~=true end

-- ── The controller ─────────────────────────────────────────────────────────────────────────────────────────────────
-- deps: facts() (TeachLessons facts), ctx() (the round: mode, phase, guided, drops, over, overlay), deck() (DeckScreen:
--   hudRoot, teachDim, visible, boot, bootHost), latch(id), text(key, vars), pointer (a TeachPointer of its own),
--   hold(on) (deck.tourHold), close() (the deck's Back path; false while the garden switch is busy), event(name),
--   playerGui(); listen = false (specs) binds no keys or taps
function Tour.new(deps)
	return setmetatable({d=deps,active=nil,gate=nil,readyAt=nil,closing=nil,releaseAt=nil,pending=nil},Tour)
end
local function cardOf(deck,name)
	local host=deck and deck.hudRoot
	local c=host and host:FindFirstChild(name)
	return if c and c:IsA("GuiObject")and c.Visible then c else nil
end
local function stepCard(deck,s)
	for _,name in ipairs(s.cards)do
		local c=cardOf(deck,name)
		if c then return c,name end
	end
	return nil
end
function Tour:dim(lit)
	local deck=self.d.deck()
	if deck and deck.teachDim then pcall(deck.teachDim,deck,lit)end
end
function Tour:hold(on)
	self.holding=on==true
	if self.d.hold then pcall(self.d.hold,on==true)end
end
function Tour:bind(on)
	self.keysOn=on==true -- what the tour wants (specs read it); the binding below follows it
	if self.d.listen==false then return end -- specs: no engine input
	local okCas,CAS=pcall(function()return game:GetService("ContextActionService")end)
	if not okCas then return end
	if on and not self.bound then
		self.bound=true
		local keys={}
		for _,list in pairs(Tour.KeyNames)do for _,name in ipairs(list)do table.insert(keys,Enum.KeyCode[name])end end
		pcall(CAS.BindActionAtPriority,CAS,"EggDropDeckTour",function(_,state,input)
			if not self.active then return Enum.ContextActionResult.Pass end
			-- beta 61 row 8: A / Enter only with no finger on the screen; the sunk keys do nothing
			if state==Enum.UserInputState.Begin and Tour.keyOk(self.touching,self.liftedAt,self.now)then
				local action=Tour.keyAction(input.KeyCode.Name)
				if action then self:press(action)end
			end
			return Enum.ContextActionResult.Sink
		end,false,Enum.ContextActionPriority.High.Value+900,table.unpack(keys))
	elseif not on and self.bound then
		self.bound=false
		pcall(CAS.UnbindAction,CAS,"EggDropDeckTour")
	end
end
-- Beta 61 row 8: a tap on the box is Next, on the Skip button inside it Skip; anywhere else nothing (it is still sunk:
-- the tour's sink frame). Fingers on the screen are counted for the keys' rule (Tour.keyOk).
function Tour:listen()
	if self.listening or self.d.listen==false then return end
	local UIS=game:GetService("UserInputService")
	self.touching=0
	self.touchEnded=UIS.InputEnded:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.Touch then
			self.touching=math.max(0,(self.touching or 0)-1);self.liftedAt=self.now
		end
	end)
	self.listening=UIS.InputBegan:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.Touch then self.touching=(self.touching or 0)+1 end
	end)
end
-- Beta 62 row 16: one clear button in the overlay over `node` (same rule as placeUnder: node and overlay share the card's
-- insets); its Activated is Next. node nil or not shown: the target goes.
function Tour:target(overlay,key,node)
	self.targets=self.targets or {}
	local b=self.targets[key]
	if node==nil or overlay==nil or not node:IsDescendantOf(game)then
		if b then b:Destroy();self.targets[key]=nil end
		return nil
	end
	if not(b and b.Parent==overlay)then
		if b then b:Destroy()end
		b=Instance.new("TextButton")
		b.Name="EggDropTourHit_"..key;b.Text="";b.AutoButtonColor=false;b.Selectable=false;b.Active=true
		b.BackgroundTransparency=1;b.BorderSizePixel=0;b.ZIndex=Tour.TargetZ
		b.Activated:Connect(function()self:press(Tour.tapAction(key))end)
		b.Parent=overlay
		self.targets[key]=b
	end
	local origin=overlay.AbsolutePosition
	local at,size=node.AbsolutePosition-origin,node.AbsoluteSize
	b.Position=UDim2.fromOffset(math.floor(at.X),math.floor(at.Y))
	b.Size=UDim2.fromOffset(math.ceil(size.X),math.ceil(size.Y))
	return b
end
function Tour:clearTargets()
	for key,b in pairs(self.targets or {})do b:Destroy();self.targets[key]=nil end
end
function Tour:pill(parent,name,text,z)
	local p=self[name]
	if not(p and p.Parent==parent)then
		if p then p:Destroy()end
		local kind=Tour.Pills[name]or Tour.Pills.subPill
		p=Instance.new(kind.class)
		p.Name="EggDropTour"..name;p.Active=kind.active;p.Selectable=false;
		if p:IsA("GuiButton")then p.AutoButtonColor=false;p.Modal=false end
		p.BackgroundColor3=Color3.fromHex("#FFFFFF");p.BorderSizePixel=0
		p.TextColor3=Color3.fromHex("#1B2A4A");p.Font=Enum.Font.BuilderSansBold;p.TextSize=14;p.AutomaticSize=Enum.AutomaticSize.X
		p.Size=UDim2.fromOffset(0,26);p.ZIndex=z or 996
		local c=Instance.new("UICorner");c.CornerRadius=UDim.new(.5,0);c.Parent=p
		local s=Instance.new("UIStroke");s.Color=Color3.fromHex("#1B2A4A");s.Thickness=1.5;s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;s.Parent=p
		local pad=Instance.new("UIPadding");pad.PaddingLeft=UDim.new(0,10);pad.PaddingRight=UDim.new(0,10);pad.Parent=p
		p.Parent=parent
		self[name]=p
	end
	p.Text=text
	return p
end
-- The step's tap sink in `gui` (the tour's overlay), or none (nil).
function Tour:sink(gui)
	local s=self.sinkFrame
	if gui==nil then
		if s then s:Destroy();self.sinkFrame=nil end
		return nil
	end
	if not(s and s.Parent==gui)then
		if s then s:Destroy()end
		local S=Tour.Sink
		s=Instance.new("Frame")
		s.Name=S.name;s.Active=S.active;s.Selectable=false;s.BackgroundTransparency=S.transparency;s.BorderSizePixel=0
		s.Size=UDim2.fromScale(1,1);s.Position=UDim2.fromScale(0,0);s.ZIndex=S.z
		s.Parent=gui
		self.sinkFrame=s
	end
	return s
end
function Tour:clearPills()
	for _,name in ipairs({"skipPill","subPill"})do
		if self[name]then self[name]:Destroy();self[name]=nil end
	end
	self:clearTargets()
end
-- Place a pill under a card in its ScreenGui's coordinates.
local function placeUnder(p,card,gui,above)
	local origin=gui.AbsolutePosition
	local at,size=card.AbsolutePosition-origin,card.AbsoluteSize
	local w=math.max(48,p.AbsoluteSize.X)
	local x=math.clamp(at.X+size.X/2-w/2,4,math.max(4,gui.AbsoluteSize.X-w-4))
	local y=math.clamp(if above then at.Y-30 else at.Y+size.Y+8,4,math.max(4,gui.AbsoluteSize.Y-30))
	p.Position=UDim2.fromOffset(x,y)
end
-- Beta 61 row 8: an input's press (the box, its Skip button, A / Enter): nothing until the tour has settled (Settle s
-- since the deck opened and since this step showed). -> true when it acted.
function Tour:press(action)
	local a=self.active
	if not a or action==nil then return false end
	if action~="next"then return false end -- beta 62 row 16: there is no Skip, so nothing else ever acts
	local openedAt=self.gate and self.gate.openedAt
	if not Tour.opened(self.now,openedAt)then return false end
	if self.lastActAt and type(self.now)=="number"and self.now-self.lastActAt<Tour.Debounce then return false end
	-- beta 63 row 2: inside the step's short beat the tap is remembered (step() acts on it when the beat ends)
	if not Tour.settled(self.now,openedAt,a.shownAt)then a.queued=action;return false end
	self:act(action)
	return true
end
-- Beta 61 row 8: the Skip button at the box's right end, inside its SkipRoom, centred on its height.
function Tour.placeInBox(p,box,gui)
	local origin=gui.AbsolutePosition
	local at,size=box.AbsolutePosition-origin,box.AbsoluteSize
	local w=math.max(48,p.AbsoluteSize.X)
	local h=p.Size.Y.Offset
	p.Position=UDim2.fromOffset(math.floor(at.X+size.X-w-5),math.floor(at.Y+(size.Y-h)/2))
end
function Tour:act(action)
	local a=self.active
	if not a or action==nil then return end
	local nextAt=Tour.after(a.at,#a.plan,action)
	if nextAt then
		a.at=nextAt
		a.missing=nil
		self.lastActAt=self.now
		a.shownAt=nil;a.queued=nil -- beta 61 row 8: the next step's own Settle starts when it shows
		return
	end
	self:finish(if action=="skip"then "skip"else "done")
end
function Tour:finish(how)
	local a=self.active
	if not a then return end
	self.active=nil
	for _,id in ipairs(Tour.Saves)do pcall(self.d.latch,id)end
	if self.d.event then pcall(self.d.event,if how=="skip"then "TourSkipped"else "TourDone")end
	self:hide()
	local now=self.now or 0
	if how=="skip"or a.play==true then
		-- they chose to play: the deck stays open, the round live; the hold lets go once the tap is over
		self.releaseAt=now+Tour.SkipGrace
	else
		-- the deck closes by itself; drops stay held until it has
		self.closing={at=now+Tour.CloseAfter,from=now,lastAsk=nil}
	end
end
function Tour:hide()
	if self.d.pointer then self.d.pointer:hide()end
	self:sink(nil)
	self:clearPills()
	self:dim(nil)
	self:bind(false)
end
function Tour:touring()return self.active~=nil end
-- The tour's own work is still on (a step, or the deck closing after it): the all-set card waits.
function Tour:busy()return self.active~=nil or self.closing~=nil end
-- The overlay the tour's pointer draws in: one ScreenGui beside the card's own, same insets, DisplayOrder 11 (over the
-- play well's gui at 10; the tour hides whenever an overlay or modal is up).
Tour.OverlayOrder=11
function Tour:overlayFor(card)
	local host=card
	while host and not host:IsA("LayerCollector")do host=host.Parent end
	if not host or not host:IsA("ScreenGui")then return nil end
	local gui=self.overlay
	if not gui or gui.Parent~=host.Parent then
		if gui then gui:Destroy()end
		gui=Instance.new("ScreenGui")
		gui.Name="EggDropTourPointer";gui.ResetOnSpawn=false;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
		gui.DisplayOrder=Tour.OverlayOrder;gui.IgnoreGuiInset=host.IgnoreGuiInset;gui.ScreenInsets=host.ScreenInsets
		gui.Parent=host.Parent
		self.overlay=gui
	end
	return gui
end
-- The deck's boot as the ready gate reads it.
function Tour:bootFacts(deck)
	local boot=deck and deck.boot
	local host=deck and deck.bootHost
	return{playing=boot~=nil and boot.playing==true,finishes=boot and boot.finishes or 0,showing=host~=nil and host.Visible==true}
end
-- The ready gate, every frame: the deck's opening, its boot, then ReadyAfter s. -> ready now.
function Tour:stepGate(now,ctx)
	local deck=self.d.deck()
	local open=ctx.mode=="Board"and deck~=nil and deck.visible~=false
	if not open then self.gate=nil;self.readyAt=nil;self.gaveUp=nil;self.noPlan=nil;return false end
	local b=self:bootFacts(deck)
	if not self.gate then self.gate={openedAt=now,mark=b.finishes}end
	local g=self.gate
	g.finishes,g.playing,g.showing=b.finishes,b.playing,b.showing
	if not Tour.bootDone(g,now)then self.readyAt=nil;return false end
	self.readyAt=self.readyAt or now
	return now-self.readyAt>=Tour.ReadyAfter
end
function Tour:step(now,dt)
	local d=self.d
	self.now=now
	local f=d.facts()
	local ctx=d.ctx()
	ctx.ready=self:stepGate(now,ctx)
	-- after the last Next: close the deck (the normal Back path), asking again while the garden switch is busy
	local closing=self.closing
	if closing then
		if ctx.mode~="Board"then
			self.closing=nil;self:hold(false)
			if d.event then pcall(d.event,"TourClosed")end
		elseif now>=closing.at and(closing.lastAsk==nil or now-closing.lastAsk>=Tour.CloseRetry)then
			closing.lastAsk=now
			if d.close then pcall(d.close)end
			if now-closing.from>=Tour.CloseGiveUp then self.closing=nil;self:hold(false)end
		end
	end
	if self.releaseAt and now>=self.releaseAt then self.releaseAt=nil;if not self.active and not self.closing then self:hold(false)end end
	local a=self.active
	if a then
		if f.on~=true or f.graduated==true or ctx.mode~="Board"or(ctx.drops or 0)>0 or ctx.over==true or ctx.phase==nil then
			-- the deck left (or the round changed) before the end: nothing saved, the tour waits for the next opener
			self.active=nil;self:hide();self:hold(false);a=nil
		elseif ctx.overlay==true then
			-- a layer is up (the Pocket menu): the tour waits under it, drawn again when it closes
			if d.pointer then d.pointer:hide()end
			self:sink(nil);self:clearPills();self:dim(nil);self:bind(false)
			return
		end
	end
	if not a and not self.closing then self:stepPending(now,f,ctx)end
	if not a and not self.closing and Tour.wants(f,ctx)then
		local deck=d.deck()
		local play=d.play~=nil and d.play()==true
		local steps=Tour.stepsFor(play)
		local plan=Tour.plan(function(name)return cardOf(deck,name)~=nil end,steps)
		if #plan>0 then
			a={plan=plan,at=1,since=now,guided=ctx.guided==true,play=play,steps=steps}
			self.active=a
			self.releaseAt=nil
			self.pending=nil;self.noPlan=nil
			self:hold(true)
			if d.event then pcall(d.event,"TourShown")end
		elseif self.pending then
			-- ready, but none of the tour's cards on screen (the HUD still building?): MissingGrace s, then no tour this
			-- opener and the drops are theirs
			self.noPlan=self.noPlan or now
			if now-self.noPlan>=Tour.MissingGrace then self.pending=nil;self.noPlan=nil;self.gaveUp=true;self:hold(false)end
		end
	end
	if not a then return end
	local s=(a.steps or Tour.Steps)[a.plan[a.at]]
	local deck=d.deck()
	local card,name=stepCard(deck,s)
	if not card then
		-- the HUD rebuilding: wait a moment, then on (never stuck on an invisible card); no pointer, no keys meanwhile
		if d.pointer then d.pointer:hide()end
		self:sink(nil)
		self:clearPills()
		self:bind(false)
		a.missing=a.missing or now
		if now-a.missing>=Tour.MissingGrace then a.missing=nil;self:act("next")end
		return
	end
	a.missing=nil
	a.shownAt=a.shownAt or now -- beta 61 row 8: this step's Settle runs from here
	if a.queued and Tour.settled(now,self.gate and self.gate.openedAt,a.shownAt)then
		local queued=a.queued;a.queued=nil;self:act(queued);return
	end
	self:listen();self:bind(true)
	local count=d.text("teach.count",{n=a.at,of=#a.plan})
	local line=Tour.label(d.text(s.words),count)
	local overlay=nil
	if d.pointer then
		local opts=table.clone(Tour.Glyphs);opts.gui=self:overlayFor(card);opts.rect=true
		d.pointer:show(card,line,opts);d.pointer:step(dt or 0)
		self:sink(opts.gui)
		overlay=opts.gui
	end
	local lit={[name]=true}
	if s.also then lit[s.also]=true end
	self:dim(lit)
	local gui=card
	while gui and not gui:IsA("LayerCollector")do gui=gui.Parent end
	-- beta 62 row 16: the tap targets (no Skip): the box, the lit card, the deck's on-screen A
	local box=d.pointer and d.pointer.labelNode and d.pointer:labelNode()
	local aHit=deck and deck.buttons and deck.buttons.A and deck.buttons.A.hit
	self:target(overlay,"box",box)
	self:target(overlay,"card",card)
	self:target(overlay,"a",if aHit and aHit.Visible and aHit.AbsoluteSize.X>0 then aHit else nil)
	if gui then
		local subCard=Tour.subOn(s,a.guided)and cardOf(deck,s.sub)or nil
		if subCard then
			local sub=self:pill(gui,"subPill",d.text(s.subWords),996)
			placeUnder(sub,subCard,gui,true) -- over Difficulty (Win pays, the lit card, sits under it)
		elseif self.subPill then self.subPill:Destroy();self.subPill=nil end
	end
end
-- Beta 46 note 1: the pending hold. This opener is due the tour (everything but the ready gate): hold every drop now, so
-- a tap while the deck finishes booting can never be the drop that loses the tour. Let go once it stops being due.
function Tour.due(f,ctx)
	local c=table.clone(ctx or {});c.ready=true
	return Tour.wants(f,c)
end
function Tour:stepPending(now,f,ctx)
	local due=Tour.due(f,ctx)and not self.gaveUp
	if due then
		if not self.pending then self.pending=now;self.releaseAt=nil;self:hold(true)end
		if now-self.pending>=Tour.PendingGiveUp then due=false;self.gaveUp=true end
	end
	if self.pending and not due then
		self.noPlan=nil
		self.pending=nil
		if not self.releaseAt then self:hold(false)end
	end
end
function Tour:destroy()
	self.active=nil;self.closing=nil;self.releaseAt=nil;self.pending=nil;self.noPlan=nil
	self:hide()
	self:sink(nil)
	self:hold(false)
	if self.listening then self.listening:Disconnect();self.listening=nil end
	if self.touchEnded then self.touchEnded:Disconnect();self.touchEnded=nil end
	if self.overlay then self.overlay:Destroy();self.overlay=nil end
end
return Tour
