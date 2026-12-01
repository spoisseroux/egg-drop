-- Live release (2026-11-30, LIVE-RELEASE-PLAN step 1): the places the new features open on. Every feature gate that
-- used to compare game.PlaceId with the beta place asks Places.on() instead, so the beta and the live place run the same
-- build with the same features; any other place (a copy, a test place) keeps them closed unless it is Studio, which each
-- gate still checks on its own, with its own FeatureFlags ceiling and runtime switch.
--
-- Pure and frozen: no ConfigService, no instances, no state. Dev-only gates (the fresh-save key, the 1,000 Star grant,
-- /stars, the owner chat commands, /netsim) do NOT use this: they stay on the beta place (or Studio) by its id.
local Places={}
Places.Beta=107705084891479 -- "Pocket Pals Beta", universe 10777916361
Places.Live=96451847774961  -- "Hatch a Handheld Pal", universe 10774758591

-- Spec seam: placeId (a gate's env.place) stands in for game.PlaceId; nil asks the running place.
function Places.on(placeId)
	local id=placeId
	if id==nil then id=game.PlaceId end
	return id==Places.Beta or id==Places.Live
end

return table.freeze(Places)
