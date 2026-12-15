-- Server-wide rare hatch (2026-11-30), the runtime switch. Spencer: "something quick to build and push to live is server
-- wide rare hatch notifications etc". AliveConfig's publisher on one key, as CatchupConfig: ConfigService
-- `rare_hatch_say` = false stops every rare hatch line and burst without a publish. Unlike CatchupConfig it is ON before
-- the config loads (a live feature: a ConfigService outage never silences it); missing or malformed = on; a later
-- failed or errored snapshot keeps the last good value. With FeatureFlags.RareHatchAnnounce off nothing starts.
-- Owner chat on the beta and in Studio: /rarehatch <on|off|clear>, this server only.
-- Slice R1 (PLAN-G2-M1-R1 R1): two more features on this publisher, `party` (rare_hatch_party) and `share`
-- (rare_hatch_share), each its own attribute (HatchAnnounce.Extras): on in the beta place and Studio and off on live when
-- the key is missing (HatchAnnounce.resolveExtra). Owner chat: /rarehatch <party|share> <on|off|clear>. The server's
-- own value (hold) is the line's alone: party and share are read from their attributes by the clients.
local Announce=require(game:GetService("ReplicatedStorage").Shared.HatchAnnounce)
local Publisher=require(script.Parent.AliveConfig)
local Config={}
Config.Features=table.freeze({"rarehatch","party","share"})

-- Pure: {feature, value} of a chat command (value true, false, or nil for clear); nil when it is not one.
function Config.parse(message)
	if type(message)~="string"then return nil end
	local lower=string.lower(message)
	local feature="rarehatch"
	local verb=string.match(lower,"^%s*/rarehatch%s+(%a+)%s*$")
	if verb==nil then
		-- slice R1: "/rarehatch party on", "/rarehatch share clear"
		local name,second=string.match(lower,"^%s*/rarehatch%s+(%a+)%s+(%a+)%s*$")
		if name==nil or Announce.Extras[name]==nil then return nil end
		feature,verb=name,second
	end
	if verb~="on"and verb~="off"and verb~="clear"then return nil end
	return{feature=feature,value=if verb=="clear"then nil else verb=="on"}
end
-- deps as AliveConfig.new (switch and label are filled in), plus hold(value): the server's own value.
function Config.new(deps)
	deps=table.clone(deps)
	local self
	deps.label="RareHatch"
	local function extra(feature)return Announce.Extras[feature]end
	deps.switch={Features=Config.Features,
		attribute=function(feature)local e=extra(feature);return if e then e.attribute else Announce.Attribute end,
		key=function(feature)local e=extra(feature);return if e then e.key else Announce.Key end,
		resolve=function(feature,value,override,ceiling)
			if extra(feature)then return Announce.resolveExtra(feature,value,override,ceiling,deps.beta and deps.beta())end
			return Announce.resolve(value,override,ceiling)
		end}
	local set,hold=deps.set,deps.hold
	-- The server's own value first: an attribute that cannot be written never changes what the server does.
	deps.set=function(name,value)
		if name==Announce.Attribute then hold(value)end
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
	wait=task.wait,spawn=task.spawn,now=os.clock,warn=warn,
	-- slice R1: party and share have their own ceiling (the beta and live places, Studio); the line keeps the flag's
	ceiling=function(feature)
		if feature~=nil and Announce.Extras[feature]then return Announce.extraCeiling(feature)end
		return Announce.ceiling()
	end})
Config.start=shared.start
Config.command=shared.command
Config.readback=shared.readback -- slice N1 (SLICE-N1-PLAN 1): the owner's test reply
return Config
