-- The shooting star's clock (batch 2, the wishing star; artifacts/handoff-2026-12/PLAN-2.md "Wishing star", FABLE-BRIEFS-2
-- section 1). Moved out of the client's LifeSceneSim (Scene.Star, Scene.starTimes, Scene.starAt) so the server can read
-- the same night: LifeSceneSim re-exports these, so the drawn star is exactly today's. Shared and pure: no instances, no
-- services. `t` is the garden hour's clock: server time plus GardenHour's offset (GardenHour.time() on the server, the
-- client's hourClock(now) in GardenLife), so `/hour at` moves the star for both sides alike.
--   StarClock.starTimes(hour)  the 3 streak starts of hour number `hour`
--   StarClock.starAt(t)        the streak (1 to 3), its progress 0 to 1 and the hour's number, or nil
--   StarClock.wishAt(hour)     when the wish's find lands: streak 3's start + Land
--   StarClock.wishDue(t, last) the hour whose find is due at t (inside Window after wishAt), or nil; never `last` again
local Wind=require(script.Parent.Wind)
local StarClock={}
StarClock.Period=3600
-- Once a night, in its middle third (hour seconds 3120 to 3360), 3 streaks 6 to 9 s apart, each .7 s.
StarClock.Star=table.freeze({from=3120,to=3360,streaks=3,gap=table.freeze({6,9}),time=.7,length=14,width=.25,
	colour=Color3.fromHex("#FFF4D6"),distance=200,travel=30,bearing=40,low=35,high=50})
-- The wish (brief 1.1): streak 3, the pet's 1 s wish and hop, then the find lands 1.5 s later. Window: how long after that
-- a server step may still place it (a stalled step never loses the night; a later one never doubles it).
StarClock.Land=1.5
StarClock.Window=20
-- `/wish` (the owner's test): the three streaks this many seconds after the command, on that owner's screen only.
StarClock.Forced=table.freeze({.5,7.5,15})
function StarClock.forcedLand()return StarClock.Forced[#StarClock.Forced]+StarClock.Land end
-- The forced streak at `age` s after the command: j, u (as starAt), or nil.
function StarClock.forcedAt(age)
	if type(age)~="number"or age~=age then return nil end
	for j,start in ipairs(StarClock.Forced)do
		if age>=start and age<start+StarClock.Star.time then return j,(age-start)/StarClock.Star.time end
	end
	return nil
end

function StarClock.starTimes(hour)
	local S=StarClock.Star
	local room=(S.to-S.from)-(S.streaks-1)*S.gap[2]-S.time
	local at=hour*StarClock.Period+S.from+Wind.hash(hour,31)*room
	local times={at}
	for j=2,S.streaks do
		at+=S.gap[1]+(S.gap[2]-S.gap[1])*Wind.hash(hour*4+j,32)
		times[j]=at
	end
	return times
end
function StarClock.starAt(t)
	local S=StarClock.Star
	if type(t)~="number"or t~=t then return nil end
	local hour=math.floor(t/StarClock.Period)
	for j,start in ipairs(StarClock.starTimes(hour))do
		if t>=start and t<start+S.time then return j,(t-start)/S.time,hour end
	end
	return nil
end
function StarClock.hourOf(t)
	if type(t)~="number"or t~=t or math.abs(t)>=math.huge then return nil end
	return math.floor(t/StarClock.Period)
end
function StarClock.wishAt(hour)
	local times=StarClock.starTimes(hour)
	return times[StarClock.Star.streaks]+StarClock.Land
end
function StarClock.wishDue(t,last)
	local hour=StarClock.hourOf(t)
	if hour==nil or hour==last then return nil end
	local at=StarClock.wishAt(hour)
	if t>=at and t<at+StarClock.Window then return hour end
	return nil
end

return table.freeze(StarClock)
