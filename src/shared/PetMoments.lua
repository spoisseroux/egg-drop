-- Cute moments batch 1 (slice M1; artifacts/handoff-2026-12/FABLE-BRIEFS.md section 2, PLAN-G2-M1-R1 M1's architect
-- table wins). Pure rules shared by the server (GardenMoments: the zoomies run and the moment hold) and the owner's
-- client (MomentsClient: the poses, cues and the camera lean). Switch: Alive `moments` (missing = off on live, on in
-- the beta and Studio); off, nothing here is asked and nothing runs.
--   copycat    the player jumps 3 times inside 4 s near the pet: it hops along and the third tips it onto its bottom
--   sneeze     a day sneeze beat: a fluff lands on its nose, eyes cross, the sneeze throws it onto its bottom
--   helmet     back in the garden after an egg's reveal: the shell's top on its head, a blind little wander, tap it off
--   butterfly  idle near a flower patch: a butterfly lands on its nose (needs the full budget)
--   zoomies    after a snack or a won round (the server decides and runs it; every screen sees it)
--   hiccups    an idle slot: three hiccups, a soap bubble each, tap to pop (the deck peeker's swap, plan row 4)
-- Rates are tuning: never shown, never promised, no reward.
-- Batch 2 (2a; FABLE-BRIEFS-2 section 2, PLAN-2 row "Moments 2a"; its own switch, Alive `moments2`, on top of `moments`):
--   peeker     the deck open: my pet peeks over the handheld's top edge (PetPeek), reacting to chains, tier V, a loss
--   hatgust    a gust of .6 or more passes my idle pet in a Hat: it lifts off, tumbles, goes back on crooked for 20 s
--   splash     idle within 6 studs of the fountain's rim by day: a droplet on the nose, a head shake, drops on the lens
local Moments={}
Moments.Feature="moments"
Moments.Names=table.freeze({"copycat","sneeze","helmet","butterfly","zoomies","hiccups","peeker","hatgust","splash"})
local known={}
for _,name in ipairs(Moments.Names)do known[name]=true end
Moments.Known=table.freeze(known)
Moments.Feature2="moments2"
Moments.Batch2=table.freeze({peeker=true,hatgust=true,splash=true}) -- need the `moments2` switch too
Moments.Gap=45 -- s between any two moments
Moments.Cooldown=table.freeze({copycat=20,sneeze=90,helmet=600,butterfly=240,zoomies=180,hiccups=300,
	peeker=8,hatgust=360,splash=480}) -- batch 2: the peeker's 8 s is between its reactions
Moments.Rate=table.freeze({copycat=1,sneeze=1/2,helmet=1/10,butterfly=1/5,zoomies=1/6,hiccups=1/12,
	peeker=1,hatgust=1/4,splash=1/5}) -- batch 2: hatgust a gust, splash an idle slot by the fountain
Moments.Server=table.freeze({zoomies=true})              -- decided and run by the server (GardenState "zoomies")
Moments.Hold=table.freeze({helmet=true,butterfly=true,hatgust=true,splash=true}) -- held still on the server (GardenIntent "moment")
Moments.HoldMax=20       -- s: the longest hold the server grants
Moments.Near=20          -- studs: the pet within this of the player
Moments.CopycatNear=12
Moments.Jumps,Moments.JumpWindow=3,4
Moments.ButterflyNear=14 -- studs from a flower patch
Moments.HelmetAlways=3   -- the session's third egg reveal always plays the helmet (the save keeps no hatch count)
Moments.SneezeWeight=8   -- the day sneeze weight while the switch is on (was 5)
Moments.LeanSpeed=8      -- studs/s: the player faster than this, no lean
Moments.Wander=1.5       -- studs: local movement during a held moment, eased back
Moments.Length=table.freeze({copycat=3.2,sneeze=3.6,helmet=20,butterfly=5,hiccups=4.4,hatgust=4.5,splash=4.2})
-- Batch 2's numbers (FABLE-BRIEFS-2 2.1)
Moments.GustMin=.6          -- the gust strength that lifts a hat
Moments.Tumble=1.5          -- studs downwind the hat tumbles (inside Wander)
Moments.Crooked=math.rad(14)
Moments.CrookedFor=20       -- s the hat stays crooked after the moment
Moments.FountainNear=6      -- studs from the fountain's rim
Moments.PeekLength=math.huge -- the peeker lasts while the deck is open
-- The zoomies run (brief 2.2 #5): 3 laps of a 4-stud circle at 11 studs a second, else 2 of a 2.5-stud circle, else none;
-- a 1.2-stud skid, a 1 s flop, a .4 s pop back up. steps: points a lap.
Moments.Zoom=table.freeze({speed=11,laps=3,radius=4,smallLaps=2,smallRadius=2.5,steps=8,skid=1.2,flop=1,pop=.4,lean=math.rad(14)})

function Moments.on()
	local ok,on=pcall(function()return require(game:GetService("ReplicatedStorage").Shared.Alive).on(Moments.Feature)end)
	return ok and on==true
end
function Moments.known(name)return type(name)=="string"and known[name]==true end
-- Batch 2: the `moments2` switch (and `moments` under it).
function Moments.on2()
	if not Moments.on()then return false end
	local ok,on=pcall(function()return require(game:GetService("ReplicatedStorage").Shared.Alive).on(Moments.Feature2)end)
	return ok and on==true
end
-- A name that may play: batch 1 always (under `moments`), batch 2 only with on2 true.
function Moments.enabled(name,on2)
	if not Moments.known(name)then return false end
	return not Moments.Batch2[name]or on2==true
end
-- The fountain splash's place rule: flat distance from the basin's centre (x, z) with rim radius r; true within
-- FountainNear of the rim on the lawn side (never inside the stone).
function Moments.nearRim(position,centre,r)
	if typeof(position)~="Vector3"or typeof(centre)~="Vector3"or type(r)~="number"then return false end
	local d=Vector2.new(position.X-centre.X,position.Z-centre.Z).Magnitude
	return d>=r-.5 and d<=r+Moments.FountainNear
end

-- ── The clock: one moment at a time, Gap between any two, each its own cooldown ────────────────────────────────────
function Moments.clock()return {last=-math.huge,at={}}end
function Moments.ready(clock,name,now)
	if not Moments.known(name)then return false,"Unknown"end
	if type(clock)~="table"or type(now)~="number"then return false,"Clock"end
	if now-(clock.last or -math.huge)<Moments.Gap then return false,"Gap"end
	if now-(clock.at[name]or -math.huge)<Moments.Cooldown[name]then return false,"Cooldown"end
	return true
end
function Moments.mark(clock,name,now)
	if type(clock)~="table"or not Moments.known(name)then return end
	clock.last=now;clock.at[name]=now
end
-- r: 0..1 from a Random. The rate decides; a missing rate never plays.
function Moments.roll(name,r)
	local rate=Moments.Rate[name]
	return rate~=nil and type(r)=="number"and r<rate
end
function Moments.helmetRoll(reveals,r)
	if reveals==Moments.HelmetAlways then return true end
	return Moments.roll("helmet",r)
end
-- Copycat's trigger: `list` keeps the jump times; true (and cleared) on the Jumps-th inside JumpWindow s.
function Moments.jumped(list,now)
	table.insert(list,now)
	for i=#list,1,-1 do if now-list[i]>Moments.JumpWindow then table.remove(list,i)end end
	if #list>=Moments.Jumps then table.clear(list);return true end
	return false
end

-- ── The budget (AliveBudget.level, read once at a moment's start) ──────────────────────────────────────────────────
--   full  everything
--   lean  level 1: no particles (puffs, sparkles), no butterfly
--   face  level 2 or Reduced Motion: the face and the sound only (no hop, tumble, wander, lean or particles)
function Moments.tier(level,reduced)
	if reduced==true or(tonumber(level)or 0)>=2 then return "face"end
	if(tonumber(level)or 0)>=1 then return "lean"end
	return "full"
end
function Moments.allowed(name,tier)
	if not Moments.known(name)then return false end
	if name=="butterfly"then return tier=="full"end
	return true
end
function Moments.particles(tier)return tier=="full"end
function Moments.motion(tier)return tier~="face"end

-- ── The gate: the first reason a moment may not start now (nil: free) ──────────────────────────────────────────────
-- f: {on, mode ("Room"), screen (a menu, card, reveal, the deck or focus up), petted (the first petting saved), growing
-- (a growth moment), busy (park, care, lead, the dash, a call, held, a hop), playing, distance (studs, player to pet),
-- near (the moment's own limit; default Near), onScreen}
function Moments.blocked(f)
	if type(f)~="table"or f.on~=true then return "Off"end
	if f.mode~="Room"then return "Mode"end
	if f.screen then return "Screen"end
	if f.petted~=true then return "FirstPet"end
	if f.growing then return "Grow"end
	if f.busy then return "Busy"end
	if f.playing then return "Playing"end
	if type(f.distance)~="number"or f.distance>(f.near or Moments.Near)then return "Far"end
	if f.onScreen==false then return "OffScreen"end
	return nil
end

-- ── The zoomies pose, every screen (PetFollow sets visual.zoomPose; GardenPetVisual reads it as an overlay) ────────
-- age, length: s into the server's run and its length; yawRate (rad/s, + turns toward the pet's +X); scale: the pet's.
-- The run leans 14 degrees into the turn (ears back come with the scamper), the flop lies on its tummy with its limbs
-- out and eyes shut, the pop hops it back up. Reduced Motion: the face alone.
local function smooth(t)t=math.clamp(t,0,1);return t*t*(3-2*t)end
function Moments.zoomPose(age,length,yawRate,reduced,scale)
	if type(age)~="number"or type(length)~="number"or age<0 or age>length+.5 then return nil end
	local Z=Moments.Zoom
	scale=tonumber(scale)or 1
	local left=length-age
	if left<=Z.pop then
		local t=1-math.max(left,0)/Z.pop
		if reduced then return {face="joy"}end
		return {face="joy",hop=math.sin(t*math.pi)*.12*scale,lean=math.rad(50)*(1-smooth(t*2)),paws=.3*math.sin(t*math.pi)}
	end
	if left<=Z.pop+Z.flop then
		if reduced then return {face="affectionate"}end
		local w=smooth((Z.pop+Z.flop-left)/.15)
		return {face="affectionate",lean=math.rad(50)*w,hop=-.16*scale*w,paws=-.55*w,squash=.35*w}
	end
	if reduced then return {face="joy"}end
	local rate=tonumber(yawRate)or 0
	local into=math.clamp(math.abs(rate)/2.5,0,1)
	local sign=if rate>0 then 1 elseif rate<0 then -1 else 0
	return {face="joy",roll=-sign*Z.lean*into,lean=math.rad(6)}
end

return table.freeze(Moments)
