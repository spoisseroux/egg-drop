-- The confirm dialog's arm (ROADMAP "Polish and open bugs": "the A that opened it never presses Yes"). An ask made on a
-- gamepad puts the selection on Yes, so the A that opened it (still down, or its release firing Yes's Activated through
-- the selection) could press Yes too. A gamepad ask now ignores its yes until that A has come up, plus a short grace for
-- the Activated of that same release, and until ArmSeconds have passed. Asks from keyboard, mouse or touch are never held.
-- Pure: times are os.clock() seconds; the dialog passes whether a gamepad A is down.
local Arm={}
Arm.Seconds=.25 -- a gamepad ask's yes is ignored this long
Arm.ReleaseGrace=.12 -- and this long after the opening A comes up

-- The arm for an ask at `now` (nil: nothing held). gamepad: the last input was a gamepad; held: an A is down now.
function Arm.new(now,gamepad,held)
	if gamepad~=true then return nil end
	return{at=now+Arm.Seconds,held=held==true,releasedAt=nil}
end

-- The opening A came up at `now` (an InputEnded, or the dialog's own End for ButtonA).
function Arm.release(arm,now)
	if type(arm)=="table"and arm.held and arm.releasedAt==nil then arm.releasedAt=now end
end

-- May a yes count at `now`? aDown: an A is down now. A held arm whose release was never seen, with A up, records the
-- release now (that release's Activated can come before its InputEnded) and stays shut for the grace. Once the opening
-- A is up, a new press counts (aDown is then that new press).
function Arm.ready(arm,now,aDown)
	if type(arm)~="table"then return true end
	if arm.held then
		if arm.releasedAt==nil then
			if aDown~=true then arm.releasedAt=now end
			return false
		end
		if now<arm.releasedAt+Arm.ReleaseGrace then return false end
	end
	return now>=arm.at
end

return Arm
