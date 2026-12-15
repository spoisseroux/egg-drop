-- Server-wide rare hatch (2026-11-30), the runtime switch. Spencer: "something quick to build and push to live is server
-- wide rare hatch notifications etc". AliveConfig's publisher on one key, as CatchupConfig: ConfigService
-- `rare_hatch_say` = false stops every rare hatch line and burst without a publish. Unlike CatchupConfig it is ON before
-- the config loads (a live feature: a ConfigService outage never silences it); missing or malformed = on; a later
-- failed or errored snapshot keeps the last good value. With FeatureFlags.RareHatchAnnounce off nothing starts.
-- Owner chat on the beta and in Studio: /rarehatch <on|off|clear>, this server only.
local Announce=require(game:GetService("ReplicatedStorage").Shared.HatchAnnounce)
local Publisher=require(script.Parent.AliveConfig)
local Config={}
Config.Features=table.freeze({"rarehatch"})

-- Pure: {feature, value} of a chat command (value true, false, or nil for clear); nil when it is not one.
function Config.parse(message)
	if type(message)~="string"then return nil end
	local verb=string.match(string.lower(message),"^%s*/rarehatch%s+(%a+)%s*$")
	if verb~="on"and verb~="off"and verb~="clear"then return nil end
	return{feature="rarehatch",value=if verb=="clear"then nil else verb=="on"}
end
-- deps as AliveConfig.new (switch and label are filled in), plus hold(value): the server's own value.
function Config.new(deps)
	deps=table.clone(deps)
	local self
	deps.label="RareHatch"
	deps.switch={Features=Config.Features,attribute=function()return Announce.Attribute end,key=function()return Announce.Key end,
		resolve=function(_,value,override,ceiling)return Announce.resolve(value,override,ceiling)end}
	local set,hold=deps.set,deps.hold
	-- The server's own value first: an attribute that cannot be written never changes what the server does.
	deps.set=function(name,value)
		hold(value)
		set(name,value)
	end
	self=Publisher.new(deps)
	local start=self.start
	function self.start()
		if deps.ceiling()then start()end
	end
	function self.command(message)
		local command=Config.parse(message)
		if not command or not deps.ceiling()then return false end
		self.overrides[command.feature]=command.value
		self.publish()
		return true
	end
	return self
end

local shared=Config.new({service=function()return game:GetService("ConfigService")end,
	hold=Announce.setSwitch,set=function(name,value)workspace:SetAttribute(name,value)end,
	wait=task.wait,spawn=task.spawn,now=os.clock,ceiling=function()return Announce.ceiling()end,warn=warn})
Config.start=shared.start
Config.command=shared.command
Config.readback=shared.readback -- slice N1 (SLICE-N1-PLAN 1): the owner's test reply
return Config
