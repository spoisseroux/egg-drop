-- The 2D hatch build-up (beta 61 row 6; Fable LOOK-HATCH-DRAMA.md, Spencer: "it could be more exciting and dramatic
-- leading up to it opening and the item being revealed"). Pure: every lane is a function of the hatch clock `t` and the
-- hatch's timing T (HatchRarityCue.timing: burst B, jackpot, reduced). No instances, no state: the stage draws it
-- (HatchDramaFx), the egg's pose takes its rock, squash, drop and scale (HatchDisplayPose), and the foley and haptics
-- ride the same beats (HatchRarityCue.Foley, HatchAsmr).
--
--   Beat              At                  Look
--   settle            0.04 (0.20 long)    the egg drops 6 px, squash 4%
--   wobble crescendo  ends at B-0.45      4 rocks 4, 7, 11, 15 degrees; 0.30, 0.25, 0.20, 0.15 s (scaled to fit)
--   crack 1           0.36                a short crack, 3 flakes
--   crack 2 + leak    B-0.75              the crack forks; tier-colour light in it (2 px core, 8 px glow), 4 thin rays
--   vignette pull     B-0.75 to B-0.15    edges darken to 35%, the egg grows 1.00 to 1.12, the well's rays slow to 10%
--   held breath       B-0.15 to B         all motion stops, the egg at 1.12, the leak at its peak
--   burst             B                   white flash 80 ms, the vignette snaps off, rays 3x for 0.3 s, shards, 8 px shake
-- Reduced Motion: no wobble, scale, shake or flash; the crack is drawn and the leak fades in over 0.3 s, then the
-- cross-fade (HatchRarityCue.Reduced.fadeFrom).
local Drama={}

Drama.Settle=table.freeze({at=.04,length=.20,drop=6,squash=.04})
Drama.Rocks=table.freeze({amps=table.freeze({4,7,11,15}),lengths=table.freeze({.30,.25,.20,.15}),from=.2,endBefore=.45})
Drama.Crack=table.freeze({first=.36,secondBefore=.75,grow=.09,flakes=3})
Drama.Pull=table.freeze({fromBefore=.75,toBefore=.15,vignette=.35,scale=1.12,raySlow=.1})
Drama.Burst=table.freeze({flash=.08,rayBoost=3,rayBoostFor=.3,shake=8,shakeFor=.25,shards=10,shardLife=.6,raysFadeFor=.5})
Drama.Leak=table.freeze({core=2,glow=8,rays=4,reducedFade=.3})

local function clamp01(x)return math.clamp(x,0,1)end
local function smooth(a,b,t)local u=clamp01((t-a)/(b-a));return u*u*(3-2*u)end
local function pulse(t,a,b)return if t>a and t<b then math.sin(math.pi*(t-a)/(b-a))else 0 end

-- Pure: the four rocks for a burst at B -> {{from, to, amp (degrees, signed)}}. They end at B - 0.45; a short build
-- (the streak's 0.8x) squeezes their lengths to fit after 0.2 s, a long one starts them later (never stretched).
function Drama.rocks(B)
 local R=Drama.Rocks
 local total=0;for _,l in ipairs(R.lengths)do total+=l end
 local stop=B-R.endBefore
 local fit=math.clamp((stop-R.from)/total,.25,1)
 local at=stop-total*fit
 local out={}
 for i,l in ipairs(R.lengths)do
  local length=l*fit
  table.insert(out,{from=at,to=at+length,amp=R.amps[i]*(if i%2==1 then -1 else 1)})
  at+=length
 end
 return out
end
-- Pure: the peak of each rock (s): where the egg's wobble foley lands.
function Drama.rockPeaks(B)
 local out={}
 for _,r in ipairs(Drama.rocks(B))do table.insert(out,(r.from+r.to)*.5)end
 return out
end
-- Pure: the beat times for a hatch (T: burst, reduced).
function Drama.beats(T)
 local B=T.burst or 0
 local C,P=Drama.Crack,Drama.Pull
 return {burst=B,crack1=C.first,crack2=math.max(C.first+.05,B-C.secondBefore),pullFrom=B-P.fromBefore,pullTo=B-P.toBefore,
  held=B-P.toBefore}
end

-- Pure: every lane at hatch clock `t`. Returns a table:
--   rock (radians, + is counter-clockwise on screen), drop (px, + down), squash (0..1 height share lost), scale (egg),
--   crack (0, 1 or 2: the stages drawn), crackGrow (0..1 of the newest stage), flakes (age of crack 1's flakes or nil),
--   leak (0..1), leakRays (0..1), vignette (0..0.35), rayScale (the well's ray speed multiplier), held (bool),
--   flash (0..1), shake (px), shardAge (s after the burst, nil before), burstAge, reduced.
function Drama.sample(t,T)
 t=math.max(0,t or 0)
 local B=T.burst or 0
 local s={t=t,rock=0,drop=0,squash=0,scale=1,crack=0,crackGrow=1,leak=0,leakRays=0,vignette=0,rayScale=1,held=false,
  flash=0,shake=0,burstAge=t-B,reduced=T.reduced==true}
 if T.reduced then
  -- The crack is drawn and the leak fades in, then the cross-fade carries the result in.
  local L=Drama.Leak
  if t<B+.15 then
   s.crack=2
   s.leak=smooth(0,L.reducedFade,t)*(1-smooth(B,B+.15,t))
   s.leakRays=s.leak
  end
  return s
 end
 local b=Drama.beats(T)
 local St=Drama.Settle
 -- the settle: a 6 px drop and a 4% squash, eased in and out
 local settle=pulse(t,St.at,St.at+St.length)
 s.drop=St.drop*settle;s.squash=St.squash*settle
 -- the wobble crescendo
 if t<B then
  for _,r in ipairs(Drama.rocks(B))do
   if t>r.from and t<r.to then s.rock=math.rad(r.amp)*math.sin(math.pi*(t-r.from)/(r.to-r.from))end
  end
 end
 -- the cracks
 if t>=b.crack1 then s.crack=1;s.crackGrow=clamp01((t-b.crack1)/Drama.Crack.grow);s.flakes=t-b.crack1 end
 if t>=b.crack2 then s.crack=2;s.crackGrow=clamp01((t-b.crack2)/Drama.Crack.grow)end
 -- the pull and the leak
 local P=Drama.Pull
 if t<B then
  local pull=smooth(b.pullFrom,b.pullTo,t)
  s.vignette=P.vignette*pull
  s.scale=1+(P.scale-1)*pull
  s.rayScale=1-(1-P.raySlow)*pull
  if t>=b.crack2 then
   local into=smooth(b.crack2,b.crack2+.12,t)
   s.leak=into*(.55+.45*smooth(b.pullFrom,B,t))
   s.leakRays=into*(.35+.65*smooth(b.pullFrom,b.pullTo,t))
  end
  if t>=b.held then s.held=true;s.rock=0;s.rayScale=0;s.leak=1;s.leakRays=1 end
  return s
 end
 -- the burst
 local u=t-B
 local Bu=Drama.Burst
 s.crack=0;s.flakes=nil
 s.scale=1+(P.scale-1)*(1-smooth(0,.10,u))
 s.flash=if u<Bu.flash then 1-u/Bu.flash else 0
 s.shake=if u<Bu.shakeFor then Bu.shake*(1-u/Bu.shakeFor)else 0
 s.rayScale=if u<Bu.rayBoostFor then Bu.rayBoost else 1
 s.leakRays=if u<Bu.raysFadeFor then 1-smooth(0,Bu.raysFadeFor,u)else 0
 s.leak=s.leakRays
 s.shardAge=if u<Bu.shardLife then u else nil
 return s
end

-- Pure: shard `i` of `n`, `age` s after the burst: an offset in egg heights from the egg's centre (x right, y down),
-- a turn (degrees) and an alpha; nil once it has gone.
function Drama.shard(i,n,age)
 local life=Drama.Burst.shardLife
 if age<0 or age>life then return nil end
 local a=(i/n)*math.pi*2+math.sin(i*12.9898)*.5
 local speed=1.1+.6*((i*7)%5)/4
 local travel=speed*(1-math.exp(-4*age))/4
 local x=math.cos(a)*travel
 local y=math.sin(a)*travel*.8+1.6*age*age
 return x,y,(if i%2==0 then -1 else 1)*(240+80*(i%3))*age,1-(age/life)^2
end

return table.freeze(Drama)
