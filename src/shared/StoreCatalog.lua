-- Robux store for v1 (prices chosen 2026-11-11; see TODO.md "Launch prices").
-- Ids are the Creator Dashboard ids for universe 10774758591 (created 2026-11-11,
-- Managed Pricing off). An entry with id 0 is listed but cannot be prompted.
-- `price` must match the dashboard price.
local Store = {}

Store.Passes = table.freeze({
	table.freeze({ key = "doubleStars", id = 2078960411, price = 299, name = "2× Stars",
		blurb = "Double Stars from every round and quest. Forever." }),
	table.freeze({ key = "supporter", id = 2078804439, price = 99, name = "Supporter",
		blurb = "+1 Star for every finished round. Thank you!" }),
	-- Batch 2 lane C (PLAN-2 "Hatch x3", FABLE-BRIEFS-2 8): three ordinary egg buys in a row at the egg machine. Created
	-- 2026-12-26 in the live universe, off sale until this build is live (on the beta and in Studio /unlockall gives it for the session). `gate`:
	-- listed only while Store.hatch3On() (`store_hatch3`; missing = on once the id is set) and the player's paid random items are
	-- not restricted (it buys eggs); an owner keeps it listed and working whatever the switch says.
	table.freeze({ key = "hatch3", id = 2133998554, price = 99, name = "Hatch x3", gate = "hatch3",
		blurb = "Hatch three eggs in one go. Same eggs, same odds. Yours forever." }),
})

-- `once` products can be prompted a single time per player (server enforced).
Store.Products = table.freeze({
	table.freeze({ key = "starter", id = 3730431023, price = 49, stars = 40, once = true, name = "Starter pack",
		blurb = "40 Stars to get your garden going. One per player." }),
	table.freeze({ key = "handful", id = 3730431114, price = 39, stars = 20, name = "Handful of Stars" }),
	table.freeze({ key = "pouch", id = 3730431153, price = 99, stars = 60, name = "Pouch of Stars" }),
	table.freeze({ key = "jar", id = 3730431202, price = 199, stars = 140, name = "Jar of Stars" }),
	table.freeze({ key = "chest", id = 3730431229, price = 499, stars = 400, name = "Chest of Stars" }),
})

-- Offer icons on the Get Stars page (Fable's pass / pack art, 2026-11-21; 256 px Images,
-- assets/ui/store-icons/asset-ids.json). Presentation only; the server never reads these.
Store.Icons = table.freeze({
	doubleStars = "rbxassetid://118011813767622", supporter = "rbxassetid://74750791155139",
	starter = "rbxassetid://108466283055872", handful = "rbxassetid://74483269282745",
	pouch = "rbxassetid://108817187115805", jar = "rbxassetid://130169643842493",
	chest = "rbxassetid://116263073319468",
})

-- Pass effects on a saved round reward. Applied inside the fenced transaction.
Store.DoubleStarsMultiplier = 2
Store.SupporterRoundBonus = 1

Store.PassByKey, Store.PassById, Store.ProductByKey, Store.ProductById = {}, {}, {}, {}
for _, pass in ipairs(Store.Passes) do
	Store.PassByKey[pass.key] = pass
	if pass.id > 0 then Store.PassById[pass.id] = pass end
end
for _, product in ipairs(Store.Products) do
	Store.ProductByKey[product.key] = product
	if product.id > 0 then Store.ProductById[product.id] = product end
end

function Store.configured(entry)
	return type(entry) == "table" and type(entry.id) == "number" and entry.id > 0
end

-- The round boost a player's passes give. Pure; used by server and recap text.
function Store.boost(passes)
	passes = type(passes) == "table" and passes or {}
	return {
		multiplier = if passes.doubleStars == true then Store.DoubleStarsMultiplier else 1,
		bonus = if passes.supporter == true then Store.SupporterRoundBonus else 0,
	}
end

-- ── Batch 2 lane C: the Hatch x3 pass's switch and listing ─────────────────────────────────────────────────────────────
-- ConfigService `store_hatch3` (StoreConfig; owner chat on the beta and in Studio `/store hatch3 on|off|clear`), workspace
-- attribute Store_hatch3. Missing = on once the pass has its id (Spencer OK'd selling it, 2026-12-26), off while id is 0. The
-- build ceiling: FeatureFlags.StoreHatch3 on the beta or live place, or Studio.
Store.Hatch3Key = "store_hatch3"
Store.Hatch3Attribute = "Store_hatch3"
function Store.hatch3Ceiling(env)
	env = env or {}
	local Flags = env.flags or require(script.Parent.FeatureFlags)
	if Flags.StoreHatch3 ~= true then return false end
	local studio = env.studio
	if studio == nil then studio = game:GetService("RunService"):IsStudio() end
	return require(script.Parent.Places).on(env.place) or studio == true
end
-- Pure: the switch value. Anything but a boolean is the default: on once the pass can be bought (created defaults to the
-- catalogue row's id > 0).
function Store.resolveHatch3(configValue, override, ceiling, created)
	if ceiling == nil then ceiling = Store.hatch3Ceiling() end
	if not ceiling then return false end
	if type(override) == "boolean" then return override end
	if type(configValue) == "boolean" then return configValue end
	if created == nil then created = Store.configured(Store.PassByKey.hatch3) end
	return created == true
end
local hatch3Held = false
function Store.setHatch3(value)
	if not game:GetService("RunService"):IsServer() then return false end
	hatch3Held = value == true
	return true
end
-- On: the server's own value and the attribute (server); the attribute (client).
function Store.hatch3On()
	if game:GetService("RunService"):IsServer() and not hatch3Held then return false end
	return Store.hatch3Ceiling() and workspace:GetAttribute(Store.Hatch3Attribute) == true
end
-- Pure: is a pass listed for this player? owned: always (a purchase is never hidden). A gated pass ("hatch3"): only
-- while its switch is on AND paid random items are allowed (restricted == false; unknown = restricted: fails closed).
function Store.listed(pass, owned, switchOn, packsAllowed)
	if type(pass) ~= "table" then return false end
	if owned == true then return true end
	if pass.gate == "hatch3" then return switchOn == true and packsAllowed == true end
	return true
end
-- Pure: may this player use Hatch x3 at the egg machine? Owned and not restricted (fails closed). The switch never turns
-- it off for an owner.
function Store.hatch3Usable(owned, packsAllowed)
	return owned == true and packsAllowed == true
end

return table.freeze(Store)
