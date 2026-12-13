-- Pet scale (garden slice G1, artifacts/qa-2026-12-09/SLICE-G1-PLAN.md part 1; Spencer's note 4: "more pet on screen"):
-- one live knob for how big the garden pets are drawn, a multiplier on PetFactory's 0.72. The PlayerScale pattern end to
-- end: FeatureFlags.PetScale is the build ceiling (the beta and live places, or Studio); outside it the scale is 1.
-- Inside it the value comes from, in order: the owner's chat override (`/petscale 1.18`, `/petscale clear`; beta and
-- Studio only), ConfigService `pet_scale`, else BetaDefault (1.39) on the beta and live places (L1, SLICE-H-PLAN: live
-- too, was the beta alone) and in Studio, else Default (1, any other place inside the ceiling).
-- The server publishes the resolved number as the workspace attribute PetScale.
-- Fable's 0.85 of authored size is 0.85 / 0.72 = 1.18 here; authored 1.0 is 1.39.
local RunService=game:GetService("RunService")
local Flags=require(script.Parent.FeatureFlags)
local Places=require(script.Parent.Places)
local Scale={}
Scale.Default=1      -- a place that is neither the beta nor live (inside the ceiling only in Studio-like tests)
Scale.BetaDefault=1.39 -- the beta and live places and Studio with no config value (Fable's G1 render review 8: 1.18 did not read)
Scale.Min,Scale.Max=.8,1.6
Scale.Base=.72 -- PetFactory's garden scale (authored size times this)
Scale.Attribute="PetScale"
Scale.Key="pet_scale"
Scale.Epsilon=.002

local injected=nil
-- Specs pass env = {flags, place, studio} (or inject it); the game passes nothing.
function Scale.ceiling(env)
	env=env or injected or {}
	if(env.flags or Flags).PetScale~=true then return false end
	local studio=env.studio
	if studio==nil then studio=RunService:IsStudio()end
	return Places.on(env.place)or studio==true
end
-- Pure: a number in [Min, Max], or nil when `value` is not a usable number.
function Scale.clamp(value)
	if type(value)=="string"then value=tonumber(value)end
	if type(value)~="number"or value~=value or value==math.huge or value==-math.huge then return nil end
	return math.clamp(value,Scale.Min,Scale.Max)
end
-- Is this the beta or live place, or Studio (where a missing config value means BetaDefault)? env as ceiling's.
-- L1 (SLICE-H-PLAN): Places.on, the beta AND live places (was the beta id alone, so live drew 1).
function Scale.beta(env)
	env=env or injected or {}
	local studio=env.studio
	if studio==nil then studio=RunService:IsStudio()end
	return Places.on(env.place)or studio==true
end
-- Pure: the multiplier. Outside the ceiling always 1; inside: the override, else the config value, else BetaDefault
-- on the beta and live places or in Studio (`beta`), else Default.
function Scale.resolve(configValue,override,ceiling,beta)
	if ceiling==nil then ceiling=Scale.ceiling()end
	if not ceiling then return 1 end
	return Scale.clamp(override)or Scale.clamp(configValue)or(if beta==true then Scale.BetaDefault else Scale.Default)
end
-- Pure: a chat command. {value=number} for "/petscale 1.18", {clear=true} for "/petscale clear"; nil otherwise.
function Scale.parse(message)
	if type(message)~="string"then return nil end
	local word=string.match(string.lower(message),"^%s*/petscale%s+(%S+)%s*$")
	if not word then return nil end
	if word=="clear"or word=="reset"then return{clear=true}end
	local value=Scale.clamp(word)
	if not value then return nil end
	return{value=value}
end
-- The published multiplier (1 before the server has published, and always 1 outside the ceiling).
function Scale.value()
	if injected then return Scale.resolve(injected.config,injected.override,Scale.ceiling(injected),Scale.beta(injected))end
	if not Scale.ceiling()then return 1 end
	local value=workspace:GetAttribute(Scale.Attribute)
	return Scale.clamp(value)or 1
end
-- The garden pet's world scale (PetFactory.create): Base times the multiplier.
function Scale.world(multiplier)
	return Scale.Base*(Scale.clamp(multiplier)or Scale.value())
end
function Scale.changed()return workspace:GetAttributeChangedSignal(Scale.Attribute)end
-- Spec seam, refused outside Studio.
function Scale.inject(env)
	if not RunService:IsStudio()then return false end
	injected=if type(env)=="table"then table.clone(env)else nil
	return true
end
return table.freeze(Scale)
