-- Pet scale, server (garden slice G1 part 1; the PlayerScaleConfig pattern): reads ConfigService `pet_scale` (a number;
-- refreshed when the config updates), keeps the owner's `/petscale` override (this server only), and publishes the
-- resolved multiplier as the workspace attribute PetScale. Every client draws its garden pets from it (PetFactory) and
-- rebuilds them when it changes (RoomView waits until the pet is out of focus, care, the dash, the deck and the park).
-- Nothing here touches an instance but the workspace attribute. With the build ceiling off nothing starts: no
-- attribute, no ConfigService call.
local Scale=require(game:GetService("ReplicatedStorage").Shared.PetScale)
local Config={}

local configValue,override,started=nil,nil,false
local lastPublished=nil

local function current()return Scale.resolve(configValue,override,Scale.ceiling(),Scale.beta())end
-- Publish the resolved multiplier (said once in the output when it changes).
function Config.publish()
	if not Scale.ceiling()then return end
	local value=current()
	workspace:SetAttribute(Scale.Attribute,value)
	if lastPublished~=value then
		print(string.format("[PetScale] %.3f (override %s, config %s)",value,tostring(override),tostring(configValue)))
		lastPublished=value
	end
end
local function read(snapshot)
	local ok,value=pcall(function()return snapshot:GetValue(Scale.Key)end)
	if ok then configValue=value end
	Config.publish()
end
function Config.start()
	if started or not Scale.ceiling()then return end
	started=true
	Config.publish()
	task.spawn(function()
		local tries=0
		while true do
			local ok,snapshot=pcall(function()return game:GetService("ConfigService"):GetConfigAsync()end)
			if ok and snapshot then
				read(snapshot)
				pcall(function()
					snapshot.UpdateAvailable:Connect(function()
						task.spawn(function()
							local refreshed=pcall(function()snapshot:Refresh()end)
							if refreshed then read(snapshot)end
						end)
					end)
				end)
				return
			end
			tries+=1
			if tries>6 then return end -- no config service: the default (or an override) stays
			task.wait(math.min(60,5*tries))
		end
	end)
end
-- Owner chat (beta and Studio; init connects it only for the owner there): "/petscale 1.18" (0.8 to 1.6) or
-- "/petscale clear". This server only.
function Config.command(message)
	local command=Scale.parse(message)
	if not command or not Scale.ceiling()then return false end
	override=command.value
	Config.publish()
	return true
end
-- Slice N1 (artifacts/qa-2026-12-15-beta89/SLICE-N1-PLAN.md 1): the owner's test reply: the chat parse, and the value
-- as published (the workspace attribute; nil with the build ceiling off).
Config.parse=Scale.parse
function Config.readback()return{{"petscale",workspace:GetAttribute(Scale.Attribute)}}end
-- Specs: the current resolved value, and a reset.
function Config.current()return current()end
function Config.reset()configValue,override,started,lastPublished=nil,nil,false,nil end
return Config
