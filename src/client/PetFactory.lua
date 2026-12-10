-- Common aliases preserve profile identity while selecting the new authored babies.
local Factory={}
function Factory.new(parent,origin,pet,worldScale,appearance,options)
 return require(script.Parent.PetPoseSampler).attach(require(script.Parent.GardenPetVisual).new(parent,origin,pet,worldScale,appearance,options))

end
function Factory.worldScale()
 local ok,scale=pcall(function()return require(game:GetService("ReplicatedStorage").Shared.PetScale).world()end)
 return if ok and type(scale)=="number"and scale>0 then scale else .72
end
function Factory.create(parent,origin,pet,masteryMask,rank,legacy,appearance,options)
 -- Garden slice G1: the pet size knob (Shared.PetScale: .72 times the published multiplier; 1, today's size, by default)
 local visual=Factory.new(parent,origin,pet,Factory.worldScale(),appearance,options)
 require(script.Parent.PetPrestige).attach(visual,pet,rank or 0,legacy)
 return visual
end
return Factory
