-- Batch 2 lane C: the Hatch x3 pass's switch (PLAN-2 "Hatch x3"), AliveConfig's publisher on one key, the LevelsConfig
-- pattern. ConfigService `store_hatch3`: true lists the pass (for players whose paid random items are not restricted);
-- anything else, missing included, is OFF everywhere (StoreCatalog.resolveHatch3: no beta default). Off until the config
-- has loaded once (or an owner override). An owner keeps the pass listed and working whatever this says.
-- Owner chat on the beta and in Studio: /store hatch3 <on|off|clear>, for this server only.
local Catalog=require(game:GetService("ReplicatedStorage").Shared.StoreCatalog)
local Publisher=require(script.Parent.AliveConfig)
local Config={Feature="hatch3"}

-- Pure: {value, feature} of a chat command (true, false, or nil for clear); nil when it is not one.
function Config.parse(message)
 if type(message)~="string"then return nil end
 local verb=string.match(string.lower(message),"^%s*/store%s+hatch3%s+(%a+)%s*$")
 if verb~="on"and verb~="off"and verb~="clear"then return nil end
 return{value=if verb=="clear"then nil else verb=="on",feature=Config.Feature}
end
-- deps as AliveConfig.new, plus hold(value): the server's own value.
function Config.new(deps)
 deps=table.clone(deps)
 local self
 deps.label="Store"
 deps.switch={Features={Config.Feature},attribute=function()return Catalog.Hatch3Attribute end,key=function()return Catalog.Hatch3Key end,
  resolve=function(_,value,override,ceiling)
   if not self.loaded and type(override)~="boolean"then return false end
   return Catalog.resolveHatch3(value,override,ceiling)
  end}
 local set,hold=deps.set,deps.hold
 deps.set=function(name,value)
  hold(value)
  set(name,value)
 end
 self=Publisher.new(deps)
 function self.command(message)
  local command=Config.parse(message)
  if not command then return false end
  self.overrides[Config.Feature]=command.value
  self.publish()
  return true
 end
 return self
end

local shared=Config.new({service=function()return game:GetService("ConfigService")end,
 hold=Catalog.setHatch3,set=function(name,value)workspace:SetAttribute(name,value)end,
 wait=task.wait,spawn=task.spawn,now=os.clock,ceiling=function()return Catalog.hatch3Ceiling()end,warn=warn})
Config.start=shared.start
Config.command=shared.command
Config.readback=shared.readback
return Config
