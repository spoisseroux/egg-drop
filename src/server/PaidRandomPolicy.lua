-- Paid random items policy (PLAY-FOREVER BUILD-PLAN F1, architect change 6). One cached
-- read of PolicyService per player. Fails CLOSED: until the policy says
-- ArePaidRandomItemsRestricted == false, the player is treated as restricted (no Star
-- packs, and every Star-priced egg gives the fixed next item instead of a roll).
local Policy={Attempts=3,RecheckSeconds=60}
local cache={} -- [userId] = true (restricted) | false (allowed)
local inflight={}

local function defaultGet(player)
	local PolicyService=game:GetService("PolicyService")
	return PolicyService:GetPolicyInfoForPlayerAsync(player)
end

-- Pure-ish read with injectable getter and wait (specs). Returns restricted (boolean)
-- and whether PolicyService actually answered.
function Policy.read(player,getInfo,wait)
	getInfo=getInfo or defaultGet
	wait=wait or task.wait
	for attempt=1,Policy.Attempts do
		local ok,info=pcall(getInfo,player)
		if ok and type(info)=="table"then return info.ArePaidRandomItemsRestricted~=false,true end
		if attempt<Policy.Attempts then wait(attempt)end
	end
	return true,false
end

-- Cached value, never yields. Unknown (not read yet, or the read failed) = restricted.
function Policy.cached(player)
	local key=player and player.UserId
	if key==nil or cache[key]==nil then return true end
	return cache[key]
end

-- Reads once per player (yields); concurrent callers wait for the same read.
function Policy.resolve(player,getInfo,wait)
	local key=player.UserId
	if cache[key]~=nil then return cache[key]end
	if inflight[key]then
		local waiting=inflight[key]
		while inflight[key]==waiting and cache[key]==nil do task.wait(.1)end
		return Policy.cached(player)
	end
	local token={}
	inflight[key]=token
	local ok,restricted,answered=pcall(Policy.read,player,getInfo,wait)
	local result=if ok then restricted==true else true
	-- Code review 2026-11-13: cache only a real answer (an outage stays restricted for
	-- now but is asked again next time), and never after the player left (forget ran).
	if inflight[key]==token then
		if ok and answered then cache[key]=result end
		inflight[key]=nil
	end
	return result
end

-- Has PolicyService answered for this player (a cached real answer)?
function Policy.answered(player)
	return player~=nil and cache[player.UserId]~=nil
end
-- Resolve on its own thread and call back (keeps the host's worker set unchanged). Slice H4 (SLICE-H-PLAN): while
-- PolicyService has not answered, read again every RecheckSeconds and call back each time; stops once it has answered,
-- when the callback returns false (the caller's board is gone), or when the player has left (forget ran).
-- deps (specs): {get = getInfo, wait = fn(seconds), spawn = fn(fn)}.
function Policy.resolveAsync(player,callback,deps)
	deps=deps or {}
	local wait=deps.wait or task.wait;
	(deps.spawn or task.spawn)(function()
		while true do
			local restricted=Policy.resolve(player,deps.get,deps.wait)
			if callback(restricted)==false or Policy.answered(player)then return end
			wait(Policy.RecheckSeconds)
			if player.Parent==nil then return end
		end
	end)
end
function Policy.forget(player)
	if player then cache[player.UserId]=nil;inflight[player.UserId]=nil end
end

return Policy
