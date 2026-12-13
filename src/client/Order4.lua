-- Retention slice 4 (artifacts/retention-2026-12-03/SLICE4-PLAN.md, its architect review, SLICE4-BRIEF.md; Onboard
-- `order4`, built on `order3`): the client half of the order4 arm. The arm is the save's (`onboardArm`, the owner
-- snapshot): picked in the hello's write, never switched; nil before the hello ("wait": order4-only steps wait).
--   Order4.arm / giftBehind / tucked / deckWait / cardDue   pure rules, spec-checked; BearNeeds, GiftChain and
--                                                            TeachLessons read them through Order4.needsNow / deckWaitNow
--   Order4.start(deps)   the controller init.client starts (one call, inside the gift chain's block):
--     * the Bonus Egg card BEFORE the tuck (order4): the compact InfoCard (SLICE4-BRIEF 1), once a save (TeachMarks
--       `bonusEgg`, marked on show), after the first gift is behind and the garden free for Order4.Settle s. Its "Tuck
--       it in" tucks from anywhere (NestClient:tuckFromChip) and cuts the camera to the nest (NestCut); its x leaves the
--       lead ("Tuck the egg in!") to carry on.
--     * order3's after-the-tuck card (`explain`) never shows in order4 (ui.bonusExplained).
--     * the tuck's toast after a card tuck when the lead did not toast (ui.tuckToasted, shared with the lead's toast).
--     * the Favourite step (FavPrompt), which holds the deck step until it is answered.
--     * the quiet spell (Fable render review 3): from the card until the Favourite step ends the machine's prompt plate
--       is held ("Eggs", reason "order4") and new rail lines wait (Rail.quiet) unless they carry `through` (the tuck's
--       toast); the nest's "Tucked in!" waits for Fav.holdingSay (NestClient.holdSay).
--     * the deck invite's open, retried (Order4.openDeck): the server ignores a "mode" request it cannot take yet.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Onboard=require(Shared:WaitForChild("Onboard"))
local Teach=require(Shared:WaitForChild("TeachMarks"))
local Fav=require(script.Parent.FavPrompt)
local Order4={};Order4.__index=Order4
Order4.CardId="bonusEgg4"
Order4.Settle=.6  -- s the garden is free before the card
Order4.Every=.2   -- s between the controller's looks
Order4.ToastWait=3 -- s a card tuck waits for the snapshot before its toast
Order4.QuietMax=60 -- s: the quiet spell never lasts longer (a safety)
Order4.DeckRetryEvery=1 -- s between the deck invite's asks while the garden stays (Mode "Room")
Order4.DeckRetryFor=10  -- s the deck invite keeps asking
Order4.ToastThrough=table.freeze({fit=true,through=true}) -- the tuck's toast: fits (Fable render review 1), enters the quiet
Order4.current=nil

-- ── Pure ─────────────────────────────────────────────────────────────────────────────────────────────────────────
-- The arm the divergence sites read: nil with order3 off (the base order), else Onboard.armOf ("order4", "order3", "wait").
function Order4.arm(state,order3)
	if order3~=true then return nil end
	return Onboard.armOf(state)
end
-- In the course: Onboard `teach` on, owed the gift chain, not graduated. live = {teach, teachMask}.
function Order4.inCourse(state,live)
	live=live or {}
	if type(state)~="table"or live.teach~=true then return false end
	local g=state.gifts
	if type(g)~="table"or g.owed~=true then return false end
	return not Teach.has(Teach.merge(state.teachMask,live.teachMask),"done")
end
-- Tucked for the course: the egg tucked (or hatched once), the server's waiver, or no nest on this save to tuck.
function Order4.tucked(state,teachMask)
	if type(state)~="table"then return false end
	if type(state.nest)~="table"then return true end
	return Teach.tucked(state,teachMask)
end
-- The first gift is behind (or none can come): given (and seen), or no Outfit hat offered and none ready after the hello.
function Order4.giftBehind(state)
	local g=type(state)=="table"and state.gifts or nil
	if type(g)~="table"or g.owed~=true then return true end
	if type(g.unseen)=="table"then return false end
	local granted=type(g.granted)=="table"and g.granted or {}
	if granted.outfit==true or granted.paint==true then return true end
	if g.ready=="outfit"then return false end
	return g.outfit==nil and Onboard.helloDone(state)
end
-- Does the deck step (the chain's "Let's learn to play!" and the deck lesson) wait? live = {order3, arm (optional:
-- Onboard.armOf), teach, teachMask, favHold}. order4: until tucked and the Favourite answered; "wait" (no arm yet, in the
-- course): until the arm comes; order3 and the base order: never.
function Order4.deckWait(state,live)
	live=live or {}
	if live.order3~=true or type(state)~="table"then return false end
	local arm=live.arm or Onboard.armOf(state)
	if arm~="order4"and arm~="wait"then return false end
	if not Order4.inCourse(state,live)then return false end
	if arm=="wait"then return true end
	return not Order4.tucked(state,live.teachMask)or live.favHold==true
end
-- Is the Bonus Egg card due (before the tuck)? live = {arm, teach, teachMask, nestShown (the nest is drawn here)}.
function Order4.cardDue(state,live)
	live=live or {}
	if live.arm~="order4"or not Order4.inCourse(state,live)then return false end
	if Teach.has(Teach.merge(state.teachMask,live.teachMask),"bonusEgg")then return false end
	if Order4.tucked(state,live.teachMask)or not Order4.giftBehind(state)then return false end
	return state.nest.ready~=true and live.nestShown==true
end
-- Is the quiet spell on? f = {arm, cardOpen (this card is up), toastPending (a card tuck waits for its toast), favDue
-- (the Favourite step is due or running), favPhase (FavPrompt's phase)}. order4 only; it ends with the Favourite step.
function Order4.quietDue(f)
	f=f or {}
	if f.arm~="order4"then return false end
	if f.favPhase=="done"or f.favPhase=="skipped"then return false end
	return f.cardOpen==true or f.toastPending==true or f.favDue==true
end
-- The deck invite's ask, retried. d = {first() (the tap's own path, once), ask() (the "mode Board" request alone: no
-- menu close, no click, no Dash question), mode() (the board's Mode), modeChanged(fn) -> a connection (optional: the
-- Mode attribute's signal), busy() (a menu, card, reveal or question is up), wait(s), clock()}. first() now, then every
-- DeckRetryEvery s for DeckRetryFor s: ends for good once Mode has left "Room" (latched on the signal, so a deck opened
-- and closed between two looks is never asked for again), stops when busy, else ask(). Yields.
-- -> "opened", "busy" or "gave up".
function Order4.retryDeckLoop(d)
	local left=false
	local link
	if d.modeChanged then
		local ok,connection=pcall(d.modeChanged,function()if d.mode()~="Room"then left=true end end)
		link=if ok then connection else nil
	end
	local function finish(result)
		if link then pcall(function()link:Disconnect()end)end
		return result
	end
	local ok,problem=pcall(function()
		d.first()
		local t0=d.clock()
		while d.clock()-t0<Order4.DeckRetryFor do
			d.wait(Order4.DeckRetryEvery)
			if left or d.mode()~="Room"then left=true;return end
			if d.busy and d.busy()==true then return "busy"end
			d.ask()
		end
		return "gave up"
	end)
	if not ok then finish(nil);error(problem,0)end
	return finish(if left then "opened"else problem)
end
-- The compact card's spec (InfoCard, HowItWorks.openInfo). Retention slice 6: `pal` (the egg holds the night-one pal)
-- says a new pal hatches while you're away.
function Order4.cardSpec(get,pal)
	return{id=Order4.CardId,kind="nest",compact=true,noOutside=true,halfShade=true,title=get("onb4.card.title"),
		tagline=get(if pal then "onb4.card.linePal"else "onb4.card.line"),facts={},hero={kind="nest",ground="grass"},primary={text=get("onb4.card.button"),action="tuck"}}
end

-- ── The controller ─────────────────────────────────────────────────────────────────────────────────────────────────
-- deps: state(), ui (clientUI: nest, teach, bonusExplained, tuckToasted), teach() (Onboard `teach` on), free() (the
-- garden is free: no menu, card, reveal, round), mode() (the board's Mode), send(action, value) (nurseryRequest),
-- event(name) (onboardEvent), reduced(), order3() (optional; Onboard.order3On), clock (optional), open(spec, options)
-- (optional; HowItWorks.openInfo), cut(target, reduced, interrupted) (optional; NestCut), fav (optional: a FavPrompt).
function Order4.new(deps)
	local self=setmetatable({d=deps,freeSince=nil,cardShown=false,cutting=false,toastAt=nil},Order4)
	return self
end
function Order4:clock()return if self.d.clock then self.d.clock()else os.clock()end
function Order4:order3()
	local ok,on=pcall(self.d.order3 or Onboard.order3On)
	return ok and on==true
end
function Order4:teachMask()
	local ui=self.d.ui
	local teach=ui and ui.teach
	local ok,mask=pcall(function()return teach and teach.live and teach.live()end)
	return if ok then mask else nil
end
-- The live facts without the Favourite hold: the Favourite step reads these, so they must never ask it back.
function Order4:baseLive(state)
	local ui=self.d.ui or {}
	local nest=ui.nest
	local order3=self:order3()
	return{order3=order3,arm=Order4.arm(state,order3),teach=self.d.teach~=nil and self.d.teach()==true,teachMask=self:teachMask(),
		nestShown=nest~=nil and nest.isOpen==true}
end
-- The live facts every rule here reads.
function Order4:live(state)
	local live=self:baseLive(state)
	live.favHold=Fav.holding()
	return live
end
-- The Favourite step's own read (arm, teach, teachMask): never the hold, so no loop back into Fav.
function Order4.favLive(d)
	return function()
		local c=Order4.current
		local state=d.state()
		local live=c and c:baseLive(state)or {}
		return{arm=live.arm,teach=live.teach,teachMask=live.teachMask}
	end
end
function Order4:needs()
	local state=self.d.state()
	local live=self:live(state)
	return{arm=live.arm,giftBehind=Order4.giftBehind(state)}
end
function Order4:deckWaits()
	local state=self.d.state()
	return Order4.deckWait(state,self:live(state))
end
-- The modules' reads (no controller: the base order).
function Order4.needsNow()
	local c=Order4.current
	if not c then return nil end
	local ok,needs=pcall(c.needs,c)
	return if ok then needs else nil
end
function Order4.deckWaitNow()
	local c=Order4.current
	if not c then return false end
	local ok,wait=pcall(c.deckWaits,c)
	return ok and wait==true
end

-- The running controller's arm (nil: none, or order3 off).
function Order4.armNow()
	local c=Order4.current
	if not c then return nil end
	local ok,arm=pcall(function()return c:baseLive(c.d.state()).arm end)
	return if ok then arm else nil
end
-- The lead's toast (init's BearNeeds toast dep) asks this first with its key. nil: not the tuck toast, or not order4
-- (shown as before); false: the tuck already toasted (skip); else the toaster's options (fit, through).
function Order4.leadToast(ui,key)
	if not string.find(tostring(key),"onbLead.toast",1,true)then return nil end
	if Order4.armNow()~="order4"then return nil end
	if ui and ui.tuckToasted then return false end
	if ui then ui.tuckToasted=true end
	return Order4.ToastThrough
end
-- The deck invite's lead (init's GiftChain lead("Deck")): order4 asks again (the tuck and the Favourite's saves just
-- landed, and the server ignores "mode" while a save is in flight); every other arm asks once as before.
-- open() is the tap's own path (once); busy() -> an overlay is up. The re-asks are the controller's d.ask (the request
-- alone), latched on d.modeChanged; one loop at a time (a second tap while one runs does nothing). -> true when it asks
-- again.
function Order4.openDeck(open,busy)
	local c=Order4.current
	if not c or not c.d.ask or not c.d.mode or Order4.armNow()~="order4"then open();return false end
	if c.deckAsking then return true end
	c.deckAsking=true
	-- busy: an overlay, the garden not free (an info card, a reveal, a menu: d.free) or a question up (Garden Dash's
	-- "leave the race?" is a ConfirmDialog): the player is answering something else
	local function busyNow()
		if busy and busy()==true then return true end
		if c.d.free then
			local okFree,free=pcall(c.d.free)
			if not(okFree and free==true)then return true end
		end
		local ok,asking=pcall(function()return require(script.Parent.ConfirmDialog).isOpen()end)
		return ok and asking==true
	end
	task.spawn(function()
		local ok,problem=pcall(Order4.retryDeckLoop,{first=open,ask=c.d.ask,busy=busyNow,mode=c.d.mode,
			modeChanged=c.d.modeChanged,wait=c.d.wait or task.wait,clock=c.d.clock or os.clock})
		c.deckAsking=false
		if not ok then warn("[Order4] deck: "..tostring(problem))end
	end)
	return true
end
-- Is this card up now?
function Order4:cardOpen()
	if self.d.cardOpen then return self.d.cardOpen()==true end
	if not self.cardShown then return false end
	local ok,open=pcall(function()return require(script.Parent.HowItWorks).infoId()==Order4.CardId end)
	return ok and open==true
end
-- The quiet spell, switched on and off with its holds (d.quiet(on), default Order4.applyQuiet).
-- Each hold on its own pcall: a fault in one never leaves the other stuck.
function Order4.applyQuiet(on)
	local okEggs,eggs=pcall(function()require(script.Parent.LoungeStations).hold("Eggs","order4",on)end)
	local okRail,rail=pcall(function()require(script.Parent.NotificationRail).quiet("order4",on)end)
	if not okEggs then warn("[Order4] quiet (Eggs): "..tostring(eggs))end
	if not okRail then warn("[Order4] quiet (rail): "..tostring(rail))end
end
-- The quiet spell's look: step runs it first, on its own. Any fault reading the facts reads as off, and the QuietMax
-- cap runs whatever happened, so the holds always come back.
function Order4:quiet()
	local okOn,on=pcall(function()
		local state=self.d.state()
		if type(state)~="table"then return false end
		local live=self:baseLive(state)
		local fav=self.d.fav
		local favDue=false
		if fav then
			local ok,due=pcall(fav.dueNow,fav)
			favDue=ok and due==true
		end
		return Order4.quietDue({arm=live.arm,cardOpen=self:cardOpen(),toastPending=self.toastAt~=nil,favDue=favDue,
			favPhase=fav and fav.phase})
	end)
	on=okOn and on==true
	local okNow,now=pcall(self.clock,self)
	if not okNow then now=os.clock()end
	if on then
		self.quietAt=self.quietAt or now
		if now-self.quietAt>Order4.QuietMax then on=false end
	else self.quietAt=nil end
	if on==(self.quieting==true)then return end
	self.quieting=on
	local ok,problem=pcall(self.d.quiet or Order4.applyQuiet,on)
	if not ok then warn("[Order4] quiet: "..tostring(problem))end
end

-- The card's "Tuck it in": the tuck from anywhere, then the camera cut while the blanket plays.
function Order4:tuck()
	local ui=self.d.ui or {}
	local nest=ui.nest
	if not(nest and nest.tuckFromChip and nest:tuckFromChip()==true)then return false end
	self.toastAt=self:clock()
	local root,signX
	if nest.cutAnchor then root,signX=nest:cutAnchor()end
	if typeof(root)~="CFrame"or self.cutting then return true end
	local Cut=require(script.Parent.NestCut)
	local target=Cut.frame(root,signX)
	local reduced=self.d.reduced~=nil and self.d.reduced()==true
	local d=self.d
	local function interrupted()
		if d.mode and d.mode()~="Room"then return true end
		local ok,open=pcall(function()return require(script.Parent.HowItWorks).isOpen()end)
		return ok and open==true
	end
	self.cutting=true
	task.spawn(function()
		local ok,problem=pcall(function()
			if d.cut then d.cut(target,reduced,interrupted)else Cut.play(Cut.live(target,reduced,interrupted))end
		end)
		self.cutting=false
		if not ok then warn("[Order4] cut: "..tostring(problem))end
	end)
	return true
end
function Order4:openCard()
	local get=function(key)return require(Shared.UICopy).get(key)end
	local okState,state=pcall(function()return self.d.state and self.d.state()end)
	local nest=okState and type(state)=="table"and state.nest or nil
	local spec=Order4.cardSpec(get,type(nest)=="table"and type(nest.gift)=="table"and nest.gift.kind=="pet")
	local open=self.d.open or function(s,o)return require(script.Parent.HowItWorks).openInfo(s,o)end
	local shown=open(spec,{run=function(action)if action=="tuck"then self:tuck()end end})
	if shown~=true then return false end
	self.cardShown=true
	pcall(self.d.send,"teachMark","bonusEgg")
	return true
end
-- The tuck's toast after a card tuck, unless the lead's own already showed (ui.tuckToasted).
function Order4:toast(state)
	local ui=self.d.ui or {}
	if not self.toastAt then return end
	if ui.tuckToasted then self.toastAt=nil;return end
	local tucked=type(state)=="table"and type(state.nest)=="table"and Teach.tucked(state,nil)
	if not tucked then
		if self:clock()-self.toastAt>Order4.ToastWait then self.toastAt=nil end
		return
	end
	if self:clock()-self.toastAt<.4 then return end -- the lead's finish toasts in this window when it ran
	self.toastAt=nil
	ui.tuckToasted=true
	if self.d.toast then pcall(self.d.toast)end
end
-- One look.
function Order4:step()
	-- the Favourite step first, on its own: a fault below never stops it, and its fault never stops the rest
	if self.d.fav then
		local ok,problem=pcall(self.d.fav.step,self.d.fav)
		if not ok then warn("[Order4] fav: "..tostring(problem))end
	end
	-- then the quiet spell (its release and cap), on its own: an early return or a throw below never skips it
	local okQuiet,quietProblem=pcall(self.quiet,self)
	if not okQuiet then warn("[Order4] quiet: "..tostring(quietProblem))end
	local state=self.d.state()
	if type(state)~="table"then return end
	local live=self:live(state)
	local ui=self.d.ui
	-- order3's after-the-tuck card never shows in order4 (this card came before it, or the lead's tuck stands alone)
	if live.arm=="order4"and ui and Order4.inCourse(state,live)then ui.bonusExplained=true end
	self:toast(state)
	-- the deck opening (a Mode change) closes the card; the lead carries on
	if self.cardShown and not self.d.open and self.d.mode and self.d.mode()~="Room"then
		pcall(function()
			local How=require(script.Parent.HowItWorks)
			if How.infoId()==Order4.CardId then How.close("deck")end
		end)
	end
	if not self.cardShown and Order4.cardDue(state,live)then
		local free=self.d.free~=nil and self.d.free()==true and(self.d.mode==nil or self.d.mode()=="Room")
		local now=self:clock()
		if free then
			self.freeSince=self.freeSince or now
			if now-self.freeSince>=Order4.Settle then self:openCard()end
		else self.freeSince=nil end
	else self.freeSince=nil end
end

-- The game's controller: the Favourite step, the card and the cut, looked at Order4.Every s (Heartbeat), each look
-- pcall'd. deps as Order4.new, plus playerGui.
function Order4.start(deps)
	local d=deps
	local get=function(key)return require(Shared.UICopy).get(key)end
	if not d.toast then
		d.toast=function()
			local nest=d.ui and d.ui.nest
			local summary=nest and nest.summary and nest:summary()
			local key,vars=require(Shared.PetLead).hatchWords("toast",summary and summary.left)
			local gui=d.playerGui and d.playerGui:FindFirstChild("EggDropOverlays")
			if gui then require(script.Parent.DeckKit).toaster(gui).show(require(Shared.UICopy).get(key,vars),nil,nil,nil,nil,Order4.ToastThrough)end
		end
	end
	local fav=Fav.new({state=d.state,clock=os.clock,free=function()return d.free~=nil and d.free()==true end,
		live=Order4.favLive(d),
		mark=function(id)d.send("teachMark",id)end,
		event=function(name)if d.event then d.event(name)end end,
		plate=if d.playerGui then Fav.drawer(d.playerGui,get("onb4.fav"),d.reduced)else nil,
		prompt=Fav.live})
	Fav.current=fav
	d.fav=fav
	-- the nest's "Tucked in!" waits for the Favourite step (0.5 s after Roblox's prompt closes; order4 only: Fav is never
	-- due in another arm)
	local okNest,nestModule=pcall(require,script.Parent.NestClient)
	if okNest and type(nestModule)=="table"then nestModule.holdSay=Fav.holdingSay end
	local self=Order4.new(d)
	Order4.current=self
	local last=0
	game:GetService("RunService").Heartbeat:Connect(function()
		local now=os.clock()
		if now-last<Order4.Every then return end
		last=now
		local ok,problem=pcall(self.step,self)
		if not ok then warn("[Order4] "..tostring(problem))end
	end)
	return self
end
return Order4
