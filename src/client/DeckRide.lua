-- The Pocket Deck's open without the jitter (beta 49 note 6, artifacts/qa-2026-11-29-beta49/DECK-OPEN.md): "theres a
-- weird jitter when opening the pocket deck? some weird frame skip/drop?".
-- The deckfeel open grows the handheld from .92 to 1 with a UIScale on the Backdrop (DeckTransition.revealFeel). A
-- UIScale changes its parent's own AbsoluteSize, and init.client lays the whole deck out on every Backdrop AbsoluteSize
-- change: ~23 full layouts in the .38 s rise (TextService measures, DeckLayout and DeckScreen resolve, every place call,
-- the backdrop case), each from the shrunken size, so the HUD re-flowed under the scale (and on common windows such as
-- 1280 x 720 the shrunken size crosses DeckScreen's Regular / Small line, so the whole HUD was destroyed and built again,
-- twice). The deck screen's host (DeckHost, another ScreenGui) followed the Backdrop through property-changed signals, a
-- frame late, so the screen trailed the shell. Then, the moment the handheld settled, one more full layout and HUD pass
-- ran (onSettled) on the frame the scanline opens.
-- Now the handheld "rides": while DeckTransition moves it, the Backdrop carries the attribute DeckRiding; layout() only
-- notes that one is owed, the mirror waits, and the deck host rides in the same frame (DeckTransition's riders, its own
-- FeelRise scale). The layout runs once under the opaque shade before the rise (onPrepare); at the settle only an owed
-- layout or a new size runs one. An AbsoluteSize change back to the size the deck was laid out for runs none.
-- Pure rules (DeckOpen.spec); init.client asks them in its one-line hooks.
local Ride={}
Ride.Attribute="DeckRiding"   -- on the Backdrop while DeckTransition moves the handheld
Ride.Owed="DeckLayoutOwed"    -- on the Backdrop: a layout was asked for while it rode
Ride.LaidOut="DeckLaidOut"    -- on the Backdrop: the AbsoluteSize the last layout ran for

-- What a layout() call does now: "owe" while the handheld rides (the settle runs it), else "run".
function Ride.layoutCall(riding)return if riding==true then "owe"else "run"end
-- Should a Backdrop AbsoluteSize change lay the deck out? Not while it rides, not back to the size it was laid out for.
function Ride.sizeWants(riding,laidOut,size)
	if riding==true then return false end
	return laidOut==nil or laidOut~=size
end
-- Should the settle lay the deck out? Only an owed layout or a size the deck was not laid out for.
function Ride.settleWants(owed,laidOut,size)
	return owed==true or laidOut==nil or laidOut~=size
end
-- The handheld's rise sampled at `hz` (DeckFeel.riseAt: y offset and scale per frame), for the spec's counts.
function Ride.frames(Feel,distance,hz)
	local out={}
	local step=1/(hz or 60)
	local t=0
	while true do
		local y,s=Feel.riseAt(t,distance)
		table.insert(out,{t=t,y=y,s=s})
		if t>=Feel.Open.rise then break end
		t+=step
	end
	return out
end
-- How many frames of `frames` change the Backdrop's AbsoluteSize (its scale moved since the last frame) for a `size`
-- (Vector2-like {X, Y}) root: the old hook's layout count during the rise.
function Ride.sizeChanges(frames,size)
	local n,last=0,math.floor(size.X+.5)..":"..math.floor(size.Y+.5) -- at rest before the rise (scale 1)
	for _,f in ipairs(frames)do
		local w,h=math.floor(size.X*f.s+.5),math.floor(size.Y*f.s+.5)
		local key=w..":"..h
		if key~=last then n+=1;last=key end
	end
	return n
end
return Ride
