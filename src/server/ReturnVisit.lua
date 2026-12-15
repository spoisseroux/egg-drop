-- Return visits (retention SCOPE R1 + architect review, 2026-12-03). Pure: the "Return" custom event for a join by a
-- save that has played before, read from the hatching save's `lastAt` (HatchProgress writes it on every lease renew,
-- about every 45 s since slice H3, and in the release write; additive and optional: older saves have none, older builds keep it).
--   value     hours since the last lease write, whole, at most MaxHours
--   field 1   how long away, a bucket ("<1h", "1-4h", "4-24h", "1-2d", "2-7d", "7d+")
--   field 2   what was waiting for them: "pal" (the nest egg ready holds the night-one pal, slice 6), "egg" (a nest egg
--             ready), "stamp" (today's stamp not claimed), "none"
--             (retention slice 9: "find", an away find waiting, deps.awayFind; after "pal" and "egg", before "stamp")
--   field 3   where the join came from: "none" until pings (R7) and invites (S2) add their launch data
-- Nil (no event) for a save with no valid `lastAt`. Never throws on a malformed save.
local Return = {}
Return.MaxHours = 24 * 90
Return.FutureSlack = 300

-- A sane `lastAt` or nil: a finite positive number no more than FutureSlack ahead of now.
function Return.lastAt(state, now)
	local t = type(state) == "table" and state.lastAt or nil
	if type(t) ~= "number" or t ~= t or t <= 0 or t == math.huge or t > now + Return.FutureSlack then return nil end
	return t
end

function Return.bucket(seconds)
	if seconds < 3600 then return "<1h" end
	if seconds < 4 * 3600 then return "1-4h" end
	if seconds < 24 * 3600 then return "4-24h" end
	if seconds < 48 * 3600 then return "1-2d" end
	if seconds < 7 * 86400 then return "2-7d" end
	return "7d+"
end

-- deps: {dayOf = fn(now) -> string, nestReady = fn(entry, now) -> boolean}; source: optional join source string.
function Return.event(state, now, deps, source)
	local t = Return.lastAt(state, now)
	if not t then return nil end
	local away = math.max(0, now - t)
	local waiting = "none"
	local okEgg, egg = pcall(function()
		return type(state.nest) == "table" and deps.nestReady(state.nest, now) == true
	end)
	if okEgg and egg then
		waiting = if type(state.nest.gift) == "string" and string.sub(state.nest.gift, 1, 4) == "pet:" then "pal" else "egg"
	elseif deps.awayFind == true then
		-- retention slice 9: an away find waits (AwayHost.waiting; the switch on), after the nest's, before the stamp
		waiting = "find"
	else
		local okStamp, stamp = pcall(function()
			return type(state.dailyClaimDay) == "string" and state.dailyClaimDay ~= deps.dayOf(now)
		end)
		if okStamp and stamp then waiting = "stamp" end
	end
	return "Return", math.min(Return.MaxHours, math.floor(away / 3600)),
		{ Return.bucket(away), waiting, if type(source) == "string" then source else "none" }
end

return Return
