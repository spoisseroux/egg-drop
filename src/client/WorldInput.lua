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
-- Every world click/tap/prompt handler returns early on it (the nest's pill and prompt, the pet's ClickDetector, its
-- prompt and its screen tap, the stations, the inspect chip and prompt, the need bubble, the gift bubble and ribbon,
-- the Den, the garden toy prompt and the Dash prompt), and world billboards with buttons switch off while it holds.
-- Module state, shared by every require on the client. Pure enough for a spec (WorldInput.spec): no engine calls but
-- the Studio readout, which is pcall'd.
local World={}
World.Attribute="WorldInputBlocked" -- on PlayerGui: the reasons, comma separated ("" when free), for Studio checks
local reasons={}
local listeners={}
local function readout()
	local list={}
	for reason in pairs(reasons)do table.insert(list,reason)end
	table.sort(list)
	return list
end
-- The reasons that hold it now, sorted.
function World.why()return readout()end
-- Does any reason hold the world's input?
function World.blocked()return next(reasons)~=nil end
function World.holds(reason)return reasons[reason]==true end
-- Holds (on) or lets go (off) for `reason`. True when this call changed whether the world is blocked.
function World.set(reason,on)
	assert(type(reason)=="string"and reason~="","WorldInput reason")
	on=on==true
	if(reasons[reason]==true)==on then return false end
	local before=World.blocked()
	reasons[reason]=if on then true else nil
	local now=World.blocked()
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
-- fn(blocked) on every change of blocked(). Returns a function that removes it.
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
-- Specs: forget every reason and listener.
function World.reset()
	table.clear(reasons)
	table.clear(listeners)
end
return World
