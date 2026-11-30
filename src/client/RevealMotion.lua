-- The reveal's motion once the name is out (beta 61 rows 4 and 7). Pure: functions of a clock, no instances.
--
-- Row 7 (Spencer: "the bear/pet should be animated, not just completely static, and spinning, same with color eggs
-- etc"; Fable LOOK-HATCH-DRAMA.md "Reveal pet"): front first, front mostly. It replaces HatchItemStage's old steady
-- 42 degrees a second turn with a 10 s loop from the name (`u` s since it):
--   * 0 to 4 s the front hold: the yaw sways +-10 degrees (a sine, 3 s);
--   * 4 to 10 s one full turn, cubic in-out (the back is in view well under 2 s);
--   * back-worn items (cape, wings, pack, tail): the first turn pauses 1.2 s at 150 degrees.
-- A shown pet idles all the time: a bounce (careBodyLower 0 to 0.06 x its size, 1.1 s) with a little landing squash;
-- an arrival (0 to 0.8 s: the paw up, one head roll +-8 degrees); a blink every 5 s, and a head roll +-6 degrees
-- in each front hold (2 s in; a 5 s beat could land only every other hold in a 4 s hold of a 10 s loop). The eyes stay open (never the squint, row 20). Reduced Motion: yaw 0, breathing only.
-- Row 4 (Spencer: "the Bear text when it hatches looks weird like its trying to animate but is just glitching a
-- little"): the name plate's letter pop (namePop) is one smooth settle instead of a 25 Hz sawtooth.
local Motion={}

Motion.Loop=10;Motion.Hold=4;Motion.Sway=math.rad(10);Motion.SwayPeriod=3
Motion.BackPause=1.2;Motion.BackAt=math.rad(150)
Motion.Bounce=table.freeze({period=1.1,depth=.06,squash=.35,squashFor=.18})
Motion.Arrival=table.freeze({length=.8,hand=.9,roll=math.rad(8)})
Motion.Beat=table.freeze({every=5,at=2,roll=math.rad(6),length=.6,blink=.15})
Motion.BackSlots=table.freeze({Back=true,Tail=true,Cape=true,Wings=true,Pack=true})
Motion.Pop=table.freeze({scale=.07,per=.04,tail=.14})

local TAU=math.pi*2
local function clamp01(x)return math.clamp(x,0,1)end
local function cubicInOut(x)
 x=clamp01(x)
 return if x<.5 then 4*x*x*x else 1-(-2*x+2)^3/2
end
Motion.cubicInOut=cubicInOut

-- Pure: the turn's progress (radians, 0 .. 2 pi) `x` s into its 6 s.
local function turnAt(x)return TAU*cubicInOut(x/(Motion.Loop-Motion.Hold))end
-- Pure: how far into the turn (s) the turn reaches `angle`.
function Motion.turnTime(angle)
 local lo,hi=0,Motion.Loop-Motion.Hold
 for _=1,40 do local mid=(lo+hi)*.5;if turnAt(mid)<angle then lo=mid else hi=mid end end
 return (lo+hi)*.5
end
-- Pure: the yaw (radians) `u` s after the name. back: the item is worn on the back (the first turn pauses at 150
-- degrees). reduced: 0 always.
function Motion.yaw(u,back,reduced)
 if reduced or type(u)~="number"or u<=0 then return 0 end
 local first=Motion.Loop+(if back then Motion.BackPause else 0)
 local x
 if u<first then
  x=u
  if back and x>Motion.Hold then
   local into=x-Motion.Hold
   local at=Motion.turnTime(Motion.BackAt)
   if into>=at and into<at+Motion.BackPause then return Motion.BackAt end
   if into>=at+Motion.BackPause then x-=Motion.BackPause end
  end
 else
  x=(u-first)%Motion.Loop
 end
 if x<Motion.Hold then return Motion.Sway*math.sin(TAU*x/Motion.SwayPeriod)*Motion.swayEnvelope(x)end
 return turnAt(x-Motion.Hold)%TAU
end
-- Beta (62) row 11 (found by its spec): the 3 s sway was at +8.7 degrees as the 4 s hold ended and the turn began at 0,
-- a snap every loop. The sway now eases out (smoothstep) over the hold's last SwayOut s, so the turn starts from the front.
Motion.SwayOut=.75
function Motion.swayEnvelope(x)
 local u=math.clamp((Motion.Hold-x)/Motion.SwayOut,0,1)
 return u*u*(3-2*u)
end
-- Pure: where `u` falls in its loop -> s into the loop, the loop's number (0 the first), facing us (the front hold).
function Motion.loopAt(u,back)
 u=math.max(0,u or 0)
 local first=Motion.Loop+(if back then Motion.BackPause else 0)
 if u<first then return u,0,u<Motion.Hold end
 local x=(u-first)%Motion.Loop
 return x,1+math.floor((u-first)/Motion.Loop),x<Motion.Hold
end
function Motion.inFront(u,back)return select(3,Motion.loopAt(u,back))end

-- Pure: the shown pet's idle `u` s after the name -> {lower (x the pet's size), squash (0..1), hand (paw raise),
-- roll (head, radians), blink (1 open .. 0.06 shut), eye (always 1)}. Reduced Motion: a slow breath (lower only).
function Motion.pet(u,reduced,back)
 u=math.max(0,u or 0)
 local B=Motion.Bounce
 local out={lower=0,squash=0,hand=0,roll=0,blink=1,eye=1}
 if reduced then
  out.lower=B.depth*.5*(1-math.cos(TAU*u/(B.period*2)))*.5
  return out
 end
 -- the bounce: down and up once a cycle; the squash lands at the bottom
 local phase=(u%B.period)/B.period
 out.lower=B.depth*.5*(1-math.cos(TAU*phase))
 local fromLow=math.abs(phase-.5)*B.period
 if fromLow<B.squashFor*.5 then out.squash=B.squash*(1-fromLow/(B.squashFor*.5))end
 -- the arrival: the paw comes up and the head rolls once
 local A=Motion.Arrival
 if u<A.length then
  local x=u/A.length
  out.hand=A.hand*math.sin(math.pi*x)
  out.roll=A.roll*math.sin(TAU*x)
 end
 -- a head roll in each front hold (after the first: the arrival has its own), sides taking turns
 local E=Motion.Beat
 local x,loop,front=Motion.loopAt(u,back)
 if front and loop>0 and x>=E.at and x<E.at+E.length then
  out.roll+=E.roll*math.sin(math.pi*(x-E.at)/E.length)*(if loop%2==0 then 1 else -1)
 end
 -- a blink every 5 s
 local into=u%E.every
 if u>=E.every and into<E.blink then
  local b=into/E.blink
  out.blink=if b<.35 then 1-.94*(b/.35)elseif b<.6 then .06 else .06+.94*((b-.6)/.4)
 end
 return out
end

-- Pure: a worn item's slot (WearableCatalog's slot names) is on the back.
function Motion.backWorn(slot)return type(slot)=="string"and Motion.BackSlots[slot]==true end

-- Pure (row 4): the name plate's scale `t` s on the hatch clock, its letters starting at `at`, `letters` of them: one
-- smooth settle from 1.07 to 1 over the letters' 40 ms steps and a short tail, never a repeating jump.
function Motion.namePop(t,at,letters)
 if type(t)~="number"or type(at)~="number"or t<at then return 1 end
 local P=Motion.Pop
 local span=math.max(1,letters or 1)*P.per+P.tail
 local x=(t-at)/span
 if x>=1 then return 1 end
 return 1+P.scale*(1-x)*(1-x)
end

return table.freeze(Motion)
