-- The onboarding v3 runtime switches (ONBOARDING-V3-PLAN-2026-11-23): AliveConfig's publisher on three keys.
-- ConfigService `onboard_follow` / `onboard_needs` / `onboard_nest` = false puts that part back as it was without a
-- publish. All are off until the config has loaded once (or an owner override), then follow it: missing or malformed =
-- on; a later failed or errored snapshot keeps the last good values. Saved coach bits and nest fields are untouched.
-- Each published value is the part's own value AND Things.on(), and Things flips republish (deps.watch), so with Things
-- to do off every part is off. With the build ceiling off nothing starts: no attribute is written and ConfigService
-- is never asked. Owner chat on the beta and in Studio: /onboard <follow|needs|nest|all> <on|off|clear>, this server only.
local Shared=game:GetService("ReplicatedStorage").Shared
local Onboard=require(Shared.Onboard)
local Things=require(Shared.Things)
local Publisher=require(script.Parent.AliveConfig)
local Config={}
-- Retention slice 4 (SLICE4-PLAN 1): the R5 split's share rides the same publisher on key `onboard_order4`, a number
-- (Onboard.share: 0..1, or a percent), taken through AliveConfig's accept hook (as WelcomeSimConfig). It is not one of
-- Onboard.Features (no switch, no `all`): the server holds it (Onboard.setShare) and publishes `Onboard_order4` = the
-- share for a look in Studio. 0 until the config has loaded; `/onboard order4 on|off|clear` forces 1 / 0 / the config.
-- L1 (SLICE-H-PLAN, the live ship): once loaded, a missing key is DefaultShare (half of new saves in order4); a number
-- or a boolean in the config still wins (false = 0, everyone order3, as before).
Config.Order4="order4"
Config.DefaultShare=.5
Config.Order4Attribute="Onboard_order4"
Config.Features=table.freeze((function()local list=table.clone(Onboard.Features);table.insert(list,Config.Order4);return list end)())

-- Pure: {features, value} of a chat command (value true, false, or nil for clear); nil when it is not one.
function Config.parse(message)
	if type(message)~="string"then return nil end
	-- slice 4: a name may carry a digit (order3, order4); `%a+` alone never matched them
	local name,verb=string.match(string.lower(message),"^%s*/onboard%s+([%a%d]+)%s+(%a+)%s*$")
	if verb~="on"and verb~="off"and verb~="clear"then return nil end
	local features=if name=="all"then Onboard.Features elseif table.find(Onboard.Features,name)or name==Config.Order4 then{name}else nil
	if not features then return nil end
	return{features=features,value=if verb=="clear"then nil else verb=="on"}
end
-- deps as AliveConfig.new (switch and label are filled in), plus hold(feature, value): the server's own value,
-- share(value) (slice 4, optional): the server's own order4 share (default Onboard.setShare),
-- things(): Things to do is on, and watch(fn): call fn when Things changes (both default to the real Things).
function Config.new(deps)
	deps=table.clone(deps)
	local self
	deps.label="Onboard"
	local things=deps.things or function()return Things.on()end
	deps.switch={Features=Config.Features,key=Onboard.key,
		attribute=function(feature)return if feature==Config.Order4 then Config.Order4Attribute else Onboard.attribute(feature)end,
		-- slice 4: the share is a number (anything else non-boolean is dropped, as before)
		accept=function(feature,value)return feature==Config.Order4 and type(value)=="number"end,
		resolve=function(feature,value,override,ceiling)
			if feature==Config.Order4 then
				if not(ceiling and things())then return 0 end
				if type(override)=="boolean"then return if override then 1 else 0 end
				if not self.loaded then return 0 end
				if value==nil then return Config.DefaultShare end
				return Onboard.share(value)
			end
			if not self.loaded and type(override)~="boolean"then return false end
			-- slice 3: the feature, so a default-off part (Onboard.Defaults) stays off with no key
			return Onboard.resolve(value,override,ceiling and things(),feature)
		end}
	local set,hold=deps.set,deps.hold
	local features={}
	for _,feature in ipairs(Onboard.Features)do features[Onboard.attribute(feature)]=feature end
	local share=deps.share or Onboard.setShare
	-- The server's own value first: an attribute that cannot be written never leaves the server on.
	deps.set=function(name,value)
		if name==Config.Order4Attribute then share(value)else hold(features[name],value)end
		set(name,value)
	end
	self=Publisher.new(deps)
	local start=self.start
	function self.start()
		if not deps.ceiling()then return end
		start()
		local watch=deps.watch or function(fn)Things.changed("page"):Connect(fn)end
		pcall(watch,function()self.publish()end)
	end
	function self.command(message)
		local command=Config.parse(message)
		if not command or not deps.ceiling()then return false end
		for _,feature in ipairs(command.features)do self.overrides[feature]=command.value end
		self.publish()
		return true
	end
	return self
end

local shared=Config.new({service=function()return game:GetService("ConfigService")end,
	hold=Onboard.setSwitch,set=function(name,value)workspace:SetAttribute(name,value)end,
	wait=task.wait,spawn=task.spawn,now=os.clock,ceiling=function()return Onboard.ceiling()end,warn=warn})
Config.start=shared.start
Config.command=shared.command
Config.readback=shared.readback -- slice N1 (SLICE-N1-PLAN 1): the owner's test reply
-- Has the config loaded once (or an owner set a switch)? FirstSession waits for this before choosing its funnel table.
function Config.loaded()return shared.loaded==true or next(shared.overrides)~=nil end
return Config
