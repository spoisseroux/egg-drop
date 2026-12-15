-- The Welcome round on the client sim (beta 54, artifacts/qa-2026-11-29-beta54/DECK-LAG-PLAN.md): its switch.
-- FeatureFlags.WelcomeClientSim is the build ceiling. ConfigService `welcome_client_sim`: true = every player, "testers"
-- = Spencer's test accounts only (SimCheck.isOwner), false or missing or malformed = OFF (today's server-run Welcome).
-- Off until the config has loaded once (or an owner override). A later failed or errored snapshot keeps the last good
-- value. In Studio the ServerStorage attribute WelcomeClientSim (true / false) wins over both. Read once per Welcome
-- round, in reset(), and only for a player whose lockstep rounds are on (ClientSimHost.enabled) with Onboard "opener" on
-- (init.server.lua checks those); a round already dealt keeps its path. AliveConfig's publisher on one key, as
-- ThisWeekConfig. Owner chat on the beta and in Studio: /welcomesim <on|off|testers|clear>, this server only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Flags = require(Shared.FeatureFlags)
local Publisher = require(script.Parent.AliveConfig)

local Config = {}
Config.Features = table.freeze({ "welcomesim" })
Config.Attribute = "WelcomeClientSim_on"
Config.Key = "welcome_client_sim"
Config.StudioAttribute = "WelcomeClientSim"
Config.Testers = "testers"

function Config.ceiling(flags) return (flags or Flags).WelcomeClientSim == true end

-- Pure: the switch's value (true, "testers" or false). Missing or malformed = off, except a MISSING key on the beta place
-- (beta: true), which is on (Spencer tests the fix there; live keeps it off until its key is set).
-- Live release (2026-11-30): "the beta place" is Shared.Places.on(), the beta and live places (was Config.BetaPlace).
local Places = require(Shared.Places)
function Config.resolve(configValue, override, ceiling, beta)
	if not ceiling then return false end
	if configValue == nil and override == nil and beta == true then return true end
	-- Live release (2026-11-30, plan: "testers first"): a MISSING key on the live place means testers only
	if configValue == nil and override == nil and beta == "live" then return Config.Testers end
	local value = if override ~= nil then override else configValue
	if value == true or value == Config.Testers then return value end
	return false
end

-- Pure: {feature, value} of a chat command (value true, false, "testers", or nil for clear); nil when it is not one.
function Config.parse(message)
	if type(message) ~= "string" then return nil end
	local verb = string.match(string.lower(message), "^%s*/welcomesim%s+(%a+)%s*$")
	if verb ~= "on" and verb ~= "off" and verb ~= "clear" and verb ~= Config.Testers then return nil end
	local value = if verb == "clear" then nil elseif verb == Config.Testers then Config.Testers else verb == "on"
	return { feature = "welcomesim", value = value }
end

-- Pure: is it on for this player? value: the resolved switch; studio: the Studio attribute (a boolean wins); owner():
-- SimCheck.isOwner (asked only for "testers").
function Config.decide(value, studio, owner)
	if type(studio) == "boolean" then return studio end
	if value == true then return true end
	if value == Config.Testers then return owner() == true end
	return false
end

-- The server's resolved value (Config.new's hold). Off until it is set.
local switch = false
function Config.setSwitch(value) switch = if value == true or value == Config.Testers then value else false end

-- deps as AliveConfig.new (switch and label are filled in), plus hold(value): the server's own value.
function Config.new(deps)
	deps = table.clone(deps)
	local self
	deps.label = "WelcomeSim"
	deps.switch = { Features = Config.Features, attribute = function() return Config.Attribute end, key = function() return Config.Key end,
		accept = function(_, value) return value == Config.Testers end,
		resolve = function(_, value, override, ceiling)
			if not self.loaded and override == nil then return false end
			local where = if game.PlaceId == Places.Live then "live" else Places.on()
			return Config.resolve(value, override, ceiling, where)
		end }
	local set, hold = deps.set, deps.hold
	-- The server's own value first: an attribute that cannot be written never leaves the server on.
	deps.set = function(name, value)
		hold(value)
		set(name, value)
	end
	self = Publisher.new(deps)
	local start = self.start
	function self.start()
		if deps.ceiling() then start() end
	end
	function self.command(message)
		local command = Config.parse(message)
		if not command or not deps.ceiling() then return false end
		self.overrides[command.feature] = command.value
		self.publish()
		return true
	end
	return self
end

local shared = Config.new({ service = function() return game:GetService("ConfigService") end,
	hold = Config.setSwitch, set = function(name, value) workspace:SetAttribute(name, value) end,
	wait = task.wait, spawn = task.spawn, now = os.clock, ceiling = function() return Config.ceiling() end, warn = warn })
Config.start = shared.start
Config.command = shared.command
Config.readback = shared.readback -- slice N1 (SLICE-N1-PLAN 1): the owner's test reply

-- Is the Welcome round on the client sim for this player (read once, in reset())? Never errors.
function Config.on(player)
	if not Config.ceiling() then return false end
	local studio = if RunService:IsStudio() then ServerStorage:GetAttribute(Config.StudioAttribute) else nil
	local ok, on = pcall(Config.decide, switch, studio, function()
		return player ~= nil and require(Shared.SimCheck).isOwner(player)
	end)
	return ok and on == true
end

return Config
