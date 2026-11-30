-- The item reveal's turn by hand (beta (62) row 11; Spencer: "the customization egg and outfit egg hatch preview can we
-- make the pet preview with it wearing the item more like the smash like first hatch, it's like animating and we can
-- rotate it ourselves?"). The first hatch (RevealStage, its Stage.Spin) lets the player drag the pet round with a
-- coast on release; the item reveal (HatchItemStage) now does the same over its well, on top of beta 61's reveal loop
-- (RevealMotion.yaw: the front hold, then one slow turn):
--   * loop    the reveal loop, `clock - from` seconds in;
--   * drag    a press on the well holds the pet where it is shown; moving turns it (0.5 degrees a pixel, 0.6 on a
--             phone, as the first hatch); positive is the near side moving right;
--   * coast   on release the last 80 ms of the drag carry on, damped (time constant 0.55 s, stops under 4 degrees a s,
--             at most 1,080 a s); a press that barely moved (under 6 px) is a boop, no coast;
--   * rest    the pet stays where it was left for Tune.hold s;
--   * return  then it eases (smoothstep, Tune.back s) the short way round to the loop, which starts again from its
--             front hold, and the loop carries on from there.
-- Reduced Motion: the drag still turns it (the player moves it), with no coast and no return; the loop is still (0).
-- Angles in radians. Pure: no instances, spec-checked offline (Beta62Reveal).
local Motion=require(script.Parent.RevealMotion)
local Spin={}
Spin.Tune=table.freeze({degPerPixel=.5,phoneDegPerPixel=.6,cap=1080,tau=.55,stop=4,window=.08,hold=1.5,back=.7,tap=6,
	boop=.32,boopSquash=.35})
local TAU=math.pi*2

-- Pure: `angle` brought into -pi .. pi.
function Spin.wrap(angle)return(angle+math.pi)%TAU-math.pi end
local function smooth(x)x=math.clamp(x,0,1);return x*x*(3-2*x)end

function Spin.new(clock)
	return {mode="loop",from=clock or 0,yaw=0,omega=0,samples={},touched=-math.huge,boopAt=-math.huge,moved=0}
end
-- The reveal loop's yaw at `clock` (RevealMotion.yaw from the loop's start).
function Spin.loopYaw(state,clock,back,reduced)return Motion.yaw(clock-state.from,back,reduced)end
-- A press on the well: hold the pet at `shown` (the yaw on screen now). x: the press's screen x.
function Spin.grab(state,clock,shown,x)
	state.mode="drag";state.yaw=shown or 0;state.omega=0;state.x=x or 0;state.moved=0
	state.samples={{t=clock,yaw=state.yaw}};state.touched=clock
end
-- The press moved to screen x: the pet turns with it. -> true when it was a drag.
function Spin.move(state,clock,x,phone)
	if state.mode~="drag"or type(x)~="number"then return false end
	local dx=x-state.x;state.x=x;state.moved+=math.abs(dx)
	local T=Spin.Tune
	state.yaw+=dx*math.rad(if phone then T.phoneDegPerPixel else T.degPerPixel);state.touched=clock
	table.insert(state.samples,{t=clock,yaw=state.yaw})
	if #state.samples>24 then table.remove(state.samples,1)end
	return true
end
-- Pure: the release speed (radians a second): the yaw change over the last Tune.window s of samples {t, yaw}, capped.
function Spin.releaseSpeed(samples,now)
	local last=samples and samples[#samples];if not last then return 0 end
	now=now or last.t
	local first=last
	for index=#samples,1,-1 do
		local sample=samples[index]
		if now-sample.t>Spin.Tune.window then break end
		first=sample
	end
	local dt=last.t-first.t
	if dt<=1e-4 then return 0 end
	local cap=math.rad(Spin.Tune.cap)
	return math.clamp((last.yaw-first.yaw)/dt,-cap,cap)
end
-- The press let go. -> "tap" (it barely moved: a boop) or "spin"; nil when nothing was held.
function Spin.release(state,clock,reduced)
	if state.mode~="drag"then return nil end
	local tap=state.moved<Spin.Tune.tap
	table.insert(state.samples,{t=clock,yaw=state.yaw})
	state.omega=if tap or reduced then 0 else Spin.releaseSpeed(state.samples,clock)
	state.mode=if state.omega~=0 then "coast"else "rest"
	state.touched=clock
	if tap then state.boopAt=clock end
	return if tap then "tap"else "spin"
end
-- The stage lost the press (it closed or hid mid-drag): it rests where it is, no coast.
function Spin.cancel(state,clock)
	if state.mode~="drag"then return end
	state.mode="rest";state.omega=0;state.touched=clock
end
-- Pure: one damping step of the coast (radians a second) over `dt` s; 0 once under Tune.stop degrees a second.
function Spin.decay(omega,dt)
	local w=omega*math.exp(-math.max(0,dt)/Spin.Tune.tau)
	return if math.abs(w)<math.rad(Spin.Tune.stop)then 0 else w
end
-- Advance to `clock` (`dt` s since the last step). back: the item is worn on the back (the loop's pause, RevealMotion).
-- -> the yaw to show.
function Spin.step(state,clock,dt,back,reduced)
	dt=math.max(0,dt or 0)
	local mode=state.mode
	if mode=="loop"then return Spin.loopYaw(state,clock,back,reduced)end
	if mode=="drag"then return state.yaw end
	if mode=="coast"then
		if reduced then state.omega=0 end
		state.yaw+=state.omega*dt;state.omega=Spin.decay(state.omega,dt)
		if state.omega==0 then state.mode="rest";state.touched=clock end
		return state.yaw
	end
	if mode=="rest"then
		if reduced or clock-state.touched<Spin.Tune.hold then return state.yaw end
		-- the loop starts again from its front hold as the pet turns back to it
		state.mode="return";state.returnAt=clock;state.from=clock;state.returnFrom=state.yaw
		-- the short way round is chosen once (whole turns added to the loop's yaw), so a target moving past the half turn
		-- never flips the way mid-return
		local start=Spin.loopYaw(state,clock,back,reduced)
		state.returnTurns=state.yaw+Spin.wrap(start-state.yaw)-start
		mode="return"
	end
	-- return: to wherever the loop is now
	local x=(clock-state.returnAt)/Spin.Tune.back
	local target=Spin.loopYaw(state,clock,back,reduced)
	if x>=1 then state.mode="loop";state.yaw=target;return target end
	return state.returnFrom+(target+(state.returnTurns or 0)-state.returnFrom)*smooth(x)
end
-- The boop: a quick squash (0 .. Tune.boopSquash) for Tune.boop s after a tap on the pet; 0 under Reduced Motion.
function Spin.boop(state,clock,reduced)
	if reduced then return 0 end
	local x=(clock-state.boopAt)/Spin.Tune.boop
	return if x>0 and x<1 then Spin.Tune.boopSquash*math.sin(math.pi*x)else 0
end
-- Is the player touching it, or did they in the last moments (the hint hides, the stage stays awake)?
function Spin.active(state)return state.mode~="loop"end

return table.freeze(Spin)
