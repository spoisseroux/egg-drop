-- Retention slice 5 (artifacts/retention-2026-12-03/SLICE5-PLAN.md R6 and its architect review; Onboard `handoff`):
-- the first session's hand-off cuts, client only. The switch is read once a session (session()) so the cuts never
-- disagree mid-session; off, every site takes today's constant path. The pure rules live here (Retention5 spec):
--   1. petCloseDue   the instant first petting screen closes 1.6 s after "First hello!" (the plate's own hold), once paid
--                    and with no hand on the pet (PetCuddleUI, with Onboard `petfirst`)
--   2. hiWait        "Pet me!" 0.3 s after the reveal card's hand-off instead of 2.5 s (BearNeeds: its first ready and
--                    first show only); starsHeld: the "First round cleared" toast waits while the petting screen is
--                    owed or open, at most StarsHold s (CoachCards)
--   3. the untapped first egg opens itself after one auto stop (CrackRitual's `through`, FirstHatchStory:toCrack), and
--      reports the beat EggOpenedAlone
--   4. the stork's pace knob (OnboardV2.Stork.pace, 1: nothing changes) is Fable's to set
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Onboard=require(Shared:WaitForChild("Onboard"))
local Handoff={}
-- s: the plate's on-screen hold (PetCuddle.Instant.helloHold: 1.5 would clip it by 0.1 s)
Handoff.PetClose=1.6
-- s: the save's answer is seen this long before the screen goes
Handoff.PaidGrace=.3
-- s: no hand on the pet (contact, a finger or the mouse down, E or X held) this long before the screen goes
Handoff.RubGrace=.5
-- s: the first "Pet me!" this long after the reveal card's hand-off (was Tips.Settle and Needs.Return, 2.5 each)
Handoff.HiSettle=.3
-- s: the "First round cleared" toast is held at most this long
Handoff.StarsHold=6

-- The switch for this session: Onboard.on("handoff") read at the first call, then the same answer until the session
-- ends. Call it last in every condition (architect review): only at the crack (FirstHatchStory:toCrack) or once the
-- reveal was seen this session, never every frame from boot, when the config may not have loaded (a first read then
-- would lock the session off).
local captured=nil
function Handoff.session()
	if captured==nil then
		local ok,on=pcall(Onboard.on,"handoff")
		captured=ok and on==true
	end
	return captured
end
-- Specs: forget the capture (the next session() reads the switch again).
function Handoff.reset()captured=nil end

-- Pure (cut 1): does the instant first petting screen close now? s = {on (handoff, with petfirst's instant visit),
-- instant, plateAt (the on-screen "First hello!" plate shown; nil: none, no cut), paidAt (the save's answer first seen),
-- lastContactAt (the last frame a hand was on the pet), now}. Today's two rules still apply beside it.
function Handoff.petCloseDue(s)
	if type(s)~="table"or s.on~=true or s.instant~=true then return false end
	local now,plateAt,paidAt=s.now,s.plateAt,s.paidAt
	if type(now)~="number"or type(plateAt)~="number"or type(paidAt)~="number"then return false end
	if now-plateAt<Handoff.PetClose or now-paidAt<Handoff.PaidGrace then return false end
	if type(s.lastContactAt)=="number"and now-s.lastContactAt<Handoff.RubGrace then return false end
	return true
end
-- Pure (cut 2): the wait before "Pet me!" (base: today's, Tips.Settle for the first ready, Needs.Return for a show).
-- on: handoff, the guide, needHi open; revealSeen: the reveal card was up this session (a rejoin's fresh load keeps
-- base); hiShown: "Pet me!" has shown once already (every later show waits base).
function Handoff.hiWait(on,revealSeen,hiShown,base)
	if on==true and revealSeen==true and hiShown~=true then return Handoff.HiSettle end
	return base
end
-- Pure (cut 2, architect review: gate on the hand-off, not a timer): the free time a wait counts, capped by the time
-- since the story's hand-off last ran (handedAgo nil: not seen; 0: handing now), so the bubble never hangs over the
-- story Bear's invisible stand-in.
function Handoff.calmFor(free,handedAgo)
	free=tonumber(free)or 0
	if type(handedAgo)~="number"then return free end
	return math.min(free,handedAgo)
end
-- Pure (cut 2): is the toast still held? pending (BearNeeds:hiPending) and under StarsHold s since it was wanted.
function Handoff.starsHeld(wantedAt,now,pending)
	if pending~=true then return false end
	if type(wantedAt)~="number"or type(now)~="number"then return false end
	return now-wantedAt<Handoff.StarsHold
end
return Handoff
