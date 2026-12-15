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
 local base=Factory.worldScale()
 -- Slice G2 (PLAN-G2-M1-R1 G2 rows 5, 7; GrowClient.stageFor): the stage's size on top of the knob, from RoomView's held
 -- stage (options.growStage) or the token's `grow`. No stage (the switch off: no key) is today's scale exactly.
 local okStage,stage=pcall(function()return require(script.Parent.GrowClient).stageFor(appearance,options)end)
 if not okStage then stage=nil end
 local scale=if stage then require(game:GetService("ReplicatedStorage").Shared.GrowStages).world(base,stage)else base
 local visual=Factory.new(parent,origin,pet,scale,appearance,options)
 if stage then
  -- the stage drawn (rebuild checks), the stage-free scale the park, dash and care poses read (row 7), Newborn's beats
  visual.growStage,visual.poseScale=stage,base
  local okW,weights=pcall(function()return require(script.Parent.GrowClient).weights(stage)end)
  if okW and weights then visual.beatWeights=weights end
 end
 require(script.Parent.PetPrestige).attach(visual,pet,rank or 0,legacy)
 return visual
end
return Factory
