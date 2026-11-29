-- The Pocket Deck's one-tap buffer (Spencer, 2026-11-28: "Yes, add it"). After a drop the board refuses taps for its
-- contact gate (FieldReady false, about 0.6 s) while the ball is still near the top, so a fast tapper lost about one
-- tap per drop (qa-2026-11-28-beta47/DECK-NET.md: 138 of 282). A tap inside that gate is remembered (only the latest,
-- never a queue) and plays the frame the gate opens, at the aim the player has then; one older than Window is dropped.
-- Only the gate is buffered: a menu, the tour's hold, the round's end, Settling or a drag never are (the caller checks).
-- Pure: no services; init.client.lua holds one in clientUI.dropBuffer and steps it every frame.
local Buffer={}
Buffer.__index=Buffer
Buffer.Window=.7 -- s a buffered tap waits for the gate (the gate is about 0.6 s)

function Buffer.new()return setmetatable({at=nil},Buffer)end
-- A tap the gate refused: remember it (a second tap replaces the first; one drop, never two).
function Buffer:hold(now)
	if type(now)~="number"then return false end
	self.at=now
	return true
end
function Buffer:clear()self.at=nil end
function Buffer:waiting()return self.at~=nil end
-- Every frame: true when the buffered tap should play now (the gate is open and it is still fresh). It is
-- consumed either way once it plays or goes stale.
function Buffer:due(now,ready)
	local at=self.at
	if at==nil or type(now)~="number"then return false end
	if now-at>Buffer.Window then self.at=nil;return false end
	if ready==true then self.at=nil;return true end
	return false
end
return Buffer
