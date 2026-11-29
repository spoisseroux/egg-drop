-- World input, one switch (beta 49 note 4, artifacts/qa-2026-11-29-beta49/FEEDBACK.md): "when i clicked on the goals
-- onboarding thing in the pocket deck it opened the bonus egg thing? did it click thru the pocket deck".
-- It did. The Bonus Egg's pill is a BillboardGui hosted in PlayerGui (a billboard under a workspace part never gets
-- clicks) with Active = true and two clear TextButtons over it (HelpTap over the words, HelpDisc on the "?"). While the
-- deck is up the avatar stays in the garden, so the pill kept its distance fade and stayed Enabled behind the deck. The
-- deck's cards and the tour's pointer are plain Frames with Active = false: they never sink a click, so the click fell
-- through every ScreenGui to the first Active thing under it, the pill's HelpTap, and opened the Bonus Egg's "?" card.
-- ClickDetectors, a ProximityPrompt's click and the screen-space pet tap (TouchTapInWorld / InputBegan) take a click
-- that no Active GUI sank the same way.
-- So the world asks one question before it acts: World.blocked(). It is true while any reason holds it:
--   "deck"   the Pocket Deck is up or on its way (RoomView: startPresentation("Board") to show("Room"))
--   "modal"  a full-screen screen is open (ModalCursor's screen list, init.client's anyModalOpen)
--   "card"   a card or overlay is open (beta 52 note 2): every card registered with ModalCursor (HowItWorks, so the
--            Bonus Egg's "?" card and its first-tuck card, Confirm, GiftStage, the reveals, PetInspect...) and every
--            GUI marked World.mark (the BlocksWorld attribute) while it shows: every DeckKit modal shade (Hatch eggs,
--            the Pocket menu and Things to do, Companions, Book, Quests, Stats, Wardrobe, Names, Report, Dash cards),
--            the hatch and item stages, the all-set cards, the gift card, the medal moment and the Stars store.
-- Beta 52 note 2 ("make sure we can't click any interactions like opening the hatch machine in 3d world"): before it the
-- registered cards only turned the prompts off and freed the cursor; World.blocked() stayed false under them, so the
-- machine's "Open the egg machine!" bubble (GiftBubble), the nest's pill and the pet taps still acted under the Bonus
-- Egg card. ModalCursor now holds "card" for the registry and the marked overlays (one per-frame read, the same one
-- that frees the cursor), and while any reason holds, ProximityPromptService is off (no prompt shows, takes E or a
-- click: the egg machine's, the stations', the parks' and the server's own prompts alike).
-- Grace: a tap outside a card closes it on the press; its release must not land on the world behind, so blocked()
-- stays true World.Grace seconds after the last reason lets go (held() is the reasons alone). The live cursor sets it.
-- Every world click/tap/prompt handler returns early on it (the nest's pill and prompt, the pet's ClickDetector, its
-- prompt and its screen tap, the stations, the inspect chip and prompt, the need bubble, the gift bubble and ribbon,
-- the Den, the garden toy prompt and the Dash prompt), and world billboards with buttons switch off while it holds.
-- Module state, shared by every require on the client. Pure enough for a spec (WorldInput.spec): no engine calls but
-- the Studio readout, which is pcall'd.
local World={}
World.Attribute="WorldInputBlocked" -- on PlayerGui: the reasons, comma separated ("" when free), for Studio checks
World.Marker="BlocksWorld" -- on a GUI: true while it shows means the world takes no input (World.mark)
World.Grace=0 -- seconds blocked() outlasts the last reason (ModalCursor's live cursor sets it; specs keep 0)
World.clock=os.clock
local reasons={}
local listeners={}
local freedAt=-math.huge
local marked={} -- GUI -> true (World.mark); a destroyed one leaves on Destroying
local function readout()
	local list={}
	for reason in pairs(reasons)do table.insert(list,reason)end
	table.sort(list)
	return list
end
-- The reasons that hold it now, sorted.
function World.why()return readout()end
-- Does any reason hold the world's input (or did one let go less than Grace ago)?
function World.blocked()return next(reasons)~=nil or World.clock()-freedAt<World.Grace end
-- Does any reason hold it now (no grace)? The prompt switch follows this.
function World.held()return next(reasons)~=nil end
function World.holds(reason)return reasons[reason]==true end
-- Holds (on) or lets go (off) for `reason`. True when this call changed whether any reason holds it (held()).
function World.set(reason,on)
	assert(type(reason)=="string"and reason~="","WorldInput reason")
	on=on==true
	if(reasons[reason]==true)==on then return false end
	local before=next(reasons)~=nil
	reasons[reason]=if on then true else nil
	local now=next(reasons)~=nil
	if before and not now then freedAt=World.clock()end
	pcall(function()
		local player=game:GetService("Players").LocalPlayer
		local gui=player and player:FindFirstChildOfClass("PlayerGui")
		if gui then gui:SetAttribute(World.Attribute,table.concat(readout(),","))end
	end)
	if before==now then return false end
	for _,fn in ipairs(table.clone(listeners))do
		local ok,problem=pcall(fn,now)
		if not ok then warn("[WorldInput] "..tostring(problem))end
	end
	return true
end
-- fn(held) on every change of held() (the grace is not an edge). Returns a function that removes it.
function World.changed(fn)
	if type(fn)~="function"then return function()end end
	table.insert(listeners,fn)
	return function()
		local index=table.find(listeners,fn)
		if index then table.remove(listeners,index)end
	end
end
-- fn wrapped so it does nothing (returns nil) while the world is blocked.
function World.guard(fn)
	return function(...)
		if World.blocked()then return nil end
		return fn(...)
	end
end
-- Marks a GUI (a ScreenGui, a card's root, a full-screen shade) as one that blocks the world while it shows (on ~= false),
-- or unmarks it. Returns the GUI. Shows = the BlocksWorld attribute is true, it and every GUI above it are Visible /
-- Enabled, and it is under a PlayerGui (World.showing).
function World.mark(gui,on)
	if gui==nil then return gui end
	on=on~=false
	pcall(function()gui:SetAttribute(World.Marker,if on then true else nil)end)
	if on and not marked[gui]then
		marked[gui]=true
		pcall(function()
			gui.Destroying:Connect(function()marked[gui]=nil end)
		end)
	elseif not on then marked[gui]=nil end
	return gui
end
local function isA(node,class)
	local ok,yes=pcall(function()return node:IsA(class)end)
	return ok and yes==true
end
-- Pure enough for a spec (duck-typed IsA / GetAttribute / Parent): is this marked GUI on the screen now?
function World.showing(gui)
	local ok,on=pcall(function()return gui:GetAttribute(World.Marker)end)
	if not ok or on~=true then return false end
	local node=gui
	while node~=nil do
		if isA(node,"PlayerGui")then return true end
		if isA(node,"LayerCollector")then
			if node.Enabled~=true then return false end
		elseif isA(node,"GuiObject")then
			if node.Visible~=true then return false end
		end
		node=node.Parent
	end
	return false
end
-- True (and the GUI) when any marked GUI shows. ModalCursor reads it each frame with its card registry.
function World.markedOpen()
	for gui in pairs(marked)do
		if World.showing(gui)then return true,gui end
	end
	return false,nil
end
-- Specs: how many GUIs are marked.
function World.markedCount()local n=0;for _ in pairs(marked)do n+=1 end;return n end
-- Specs: forget every reason, listener, mark and the grace.
function World.reset()
	table.clear(reasons)
	table.clear(listeners)
	table.clear(marked)
	freedAt=-math.huge
end
return World
