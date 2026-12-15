-- Per-owned-pet charm preference. No wallet, inventory or hatch mutation.
-- Ids: every collection pet in saved order; "blip" appended for slice E (overnight 2026-11-14).
local Appearance={Ids={"pip","puddle","wick","orbit","bloom_pip","foxfire_wick","eclipse_orbit","blip"}}
local Hue=require(game:GetService("ReplicatedStorage").Shared.HueCatalog)
local Charms=require(game:GetService("ReplicatedStorage").Shared.PetCharmCatalog)
-- Toy colours (rotation slice 2, ARCH-REVIEW-ROTATION-2 8): the companion's toy may carry `toySkin`.
local Rack=require(game:GetService("ReplicatedStorage").Shared.DailyRack)
local ToySkins=require(game:GetService("ReplicatedStorage").Shared.ToySkins)
local supported=Hue.Supported
-- Slice G2 (PLAN-G2-M1-R1 G2 row 8): the shown stage rides the token.
local GrowState=require(script.Parent.GrowState)
local function stamp(n)return if type(n)=="number"and n==n and n%1==0 and n>=0 and n<=9007199254740000 then n else 0 end
local function valid(entry)
 return type(entry)=="table"and type(entry.charmVisible)=="boolean"and(entry.charmShape==nil or Charms.validStored(entry.charmShape))and stamp(entry.at)==entry.at and type(entry.writer)=="string"and #entry.writer<=128
end
local function shape(entry)return if entry and entry.charmShape then entry.charmShape else Charms.Default end
function Appearance.decode(value)
 local result={}
 for _,id in ipairs(Appearance.Ids)do
  local entry=type(value)=="table"and value[id]
  if valid(entry)then result[id]=table.clone(entry);result[id].charmShape=shape(entry)end
 end
 return result
end
function Appearance.visible(profile,id)
 local entry=profile.petAppearance and profile.petAppearance[id]
 -- Pets start with no charm (PET-STYLE-GUIDE.md); only a saved choice shows one.
 return if entry then entry.charmVisible else false
end
function Appearance.shape(profile,id)return shape(profile.petAppearance and profile.petAppearance[id])end
-- `hatching` (the hatching save; plan 2026-11-16 §3.4, R2): a saved visible charm whose shape
-- the save does not own is masked (charmVisible=false). This covers stale profile rows and rows
-- an older server wrote during a rollout. The server always passes it; profile-only callers
-- (specs) that omit it get the stored rows unmasked.
function Appearance.public(profile,hues,petHues,petMaterials,petToys,petFeatures,confirmedPetId,petWearables,hatching)
 -- Public attributes and garden snapshots use only storage-confirmed choices.
 -- The desired map remains private while a write is pending or retrying.
 local result={}
 local growOn=type(hatching)=="table"and GrowState.on() -- slice G2: read once per publish
 for _,id in ipairs(Appearance.Ids)do
  local entry=profile.petAppearanceSaved and profile.petAppearanceSaved[id]
  -- The colour system (DailyRack "colours"): the pet's single picks (PaintRack.worn) ride the token as ids, for every
  -- client that draws it (the owner's and everyone else's). Off: no key, the old look exactly.
  local worn=if Rack.on("colours")and type(hatching)=="table"then require(game:GetService("ReplicatedStorage").Shared.PaintRack).worn(hatching,id)else nil
  result[id]=Hue.appearance(hues,id,petHues,worn)
  result[id].charmVisible=if valid(entry)then entry.charmVisible else false
  result[id].charmShape=if valid(entry)then shape(entry)else Charms.Default
  if hatching~=nil and result[id].charmVisible and not Appearance.earned(result[id].charmShape,hatching)then result[id].charmVisible=false end
  result[id].finish=if type(petMaterials)=="table"then petMaterials[id]or "standard"else "standard"
  -- Free White second colour (profile, Spencer 2026-11-19). Published as soon as it is chosen,
  -- not only once saved like the charm: it is cosmetic, and a lost write just shows grey again.
  result[id].secondaryWhite=type(profile.whiteSecond)=="table"and profile.whiteSecond[id]==true
  -- Customization Egg finish doses (slice 3): sheen -3..3 and Jelly stage 0..3 from the save.
  local dose=type(hatching)=="table"and type(hatching.petFinish)=="table"and hatching.petFinish[id]
  result[id].sheen=if type(dose)=="table"and type(dose.sheen)=="number"then dose.sheen else 0
  result[id].jellyStage=if type(dose)=="table"and type(dose.jelly)=="number"then dose.jelly else 0
  -- A worn finish (the colour system) is one pick: it replaces the permanent finish and the shine doses on the token.
  if result[id].paintMat then
   local look=require(game:GetService("ReplicatedStorage").Shared.ColourCatalog).matLook(result[id].paintMat)
   result[id].finish,result[id].sheen,result[id].jellyStage=look.finish,look.sheen,look.jellyStage
  end
  -- Slice G2 (G2 rows 4, 8; GrowState.token): the pet's shown stage (1..5) for every client that draws it, while `grow`
  -- (with Onboard `days`) is on and the save has a days record. Off: no key, the token exactly as before.
  if growOn then result[id].grow=GrowState.token(hatching,id)end
  if id==(confirmedPetId or profile.companionId)then
  result[id].toyId=if type(petToys)=="table"then petToys[id]or "none"else "none"
  -- The toy's colour (ToySkins.shown): only a skin the save owns, of that toy, while rack_toys is on; else no key and
  -- every client draws the original colour. The host republishes after toySkinWear and the Toy Colour Egg.
  if Rack.on("toys")and type(hatching)=="table"and type(hatching.rack)=="table"then
   result[id].toySkin=ToySkins.shown(hatching.rack.toy,result[id].toyId)
  end
  local features=type(petFeatures)=="table"and petFeatures[id]
  result[id].featureStages={horns=features and features.horns.visible or 0,claws=features and features.claws.visible or 0,wings=features and features.wings.visible or 0}
  -- Saved wearables (hatching v10) replicate with the rest of the public appearance.
  local worn=type(petWearables)=='table'and petWearables[id]
  result[id].wearables=if type(worn)=='table'and type(worn.equipped)=='table'then table.clone(worn.equipped)else {}
  end
 end
 return result
end
function Appearance.merge(previous,changes)
 local result=if type(previous)=="table"then table.clone(previous)else {}
 for id,candidate in pairs(changes)do
  local old=result[id]
  if supported[id]and(not valid(old)or candidate.at>old.at or(candidate.at==old.at and candidate.writer>=old.writer))then
   local entry=if type(old)=="table"then table.clone(old)else {}
   entry.charmVisible,entry.charmShape,entry.at,entry.writer=candidate.visible,candidate.shape or Charms.Default,candidate.at,candidate.writer
   result[id]=entry
  end
 end
 return result
end
function Appearance.matches(entry,candidate)
 return valid(entry)and shape(entry)==(candidate.shape or Charms.Default)and entry.charmVisible==candidate.visible and entry.at==candidate.at and entry.writer==candidate.writer
end
function Appearance.newer(entry,candidate)
 if valid(entry)and(entry.at>candidate.at or(entry.at==candidate.at and entry.writer>candidate.writer))then
  local copy=table.clone(entry);copy.charmShape=shape(entry);return copy
 end
 return nil
end
function Appearance.new(options)
 return{revision=0,requests={},lastAt=-math.huge,lastMalformed=-math.huge,selectionsEnabled=if options and options.selectionsEnabled~=nil then options.selectionsEnabled==true else Charms.SelectionsEnabled==true}
end
-- `state.usable` (the last ownership callback `request` was given) masks the reply too: a packet
-- never says visible=true for a charm the save does not own (code review 2026-11-16).
local function packet(state,profile,id,seq,status,reason)
 local visible=supported[id]==true and Appearance.visible(profile,id)
 if visible and state.usable~=nil and state.usable(Appearance.shape(profile,id))~=true then visible=false end
 return{petId=id,visible=visible,shape=if supported[id]then Appearance.shape(profile,id)else Charms.Default,seq=seq,status=status,reason=reason,revision=state.revision,lastSeq=state.requests[id]and state.requests[id].seq or 0}
end
-- Charm shape ownership. `facts` is what PetCharmCatalog.usable reads: lifetime stamps,
-- claimed book milestones, lifetime stats, bond XP (earned shapes, slice D, monotonic) and
-- the save's charmUnlocks (egg shapes, Customization Egg).
function Appearance.facts(state)
 state=if type(state)=="table"then state else {}
 local book=state.book
 return{stamps=if type(state.stamps)=="number"then state.stamps else 0,
  claimed=if type(book)=="table"and type(book.claimed)=="table"then book.claimed else {},
  stats=if type(state.stats)=="table"then state.stats else {},
  bond=if type(state.bond)=="table"then state.bond else {},
  charmUnlocks=if type(state.charmUnlocks)=="table"then state.charmUnlocks else {}}
end
-- True when `shape` may be worn on this save (an owned egg shape or a met earned rule).
function Appearance.earned(shape,state)
 if type(Charms.earned)~="function"then return true end
 return Charms.earned(shape,Appearance.facts(state))==true
end
-- `earned(shape)` (optional, after `apply`) is the ownership gate (plan 2026-11-16 §3.4, R2):
-- a marked shape selection, and ANY request that would show a charm (visible=true, including the
-- unmarked visibility-only path, which resolves to the stored shape or the Default), must name a
-- shape the save may wear, or it is rejected as "Locked". Hiding (visible=false) never asks it.
function Appearance.request(state,profile,value,now,usable,owns,apply,earned)
 if type(value)~="table"or not supported[value.petId]or type(value.visible)~="boolean"or(value.shape~=nil and not Charms.known(value.shape))or(value.shapeVersion~=nil and(value.shapeVersion~=Charms.Version or value.shape==nil))or type(value.seq)~="number"or value.seq~=value.seq or value.seq%1~=0 or value.seq<1 or value.seq>2147483647 then
  if now-state.lastMalformed<.25 then return nil,false end;state.lastMalformed=now
  return packet(state,profile,"",0,"Rejected","Malformed"),false
 end
 if earned~=nil then state.usable=earned end
 local id,seq=value.petId,value.seq;local previous=state.requests[id]
 if previous and seq<=previous.seq then
  if seq==previous.seq and value.visible==previous.visible and value.shape==previous.wireShape and value.shapeVersion==previous.wireShapeVersion then return previous.result,false end
  return packet(state,profile,id,seq,"Rejected",if seq==previous.seq then "SeqConflict"else "Stale"),false
 end
 local reason=if usable~=true then(if type(usable)=="string"then usable else "Unavailable")elseif not owns(id)then "Unowned"else nil
 local selection=value.shapeVersion==Charms.Version
 if not reason and value.shape~=nil and value.shape~=Charms.Default and not selection then reason="ShapeVersionRequired"end
 if not reason and selection and not state.selectionsEnabled then reason="SelectionsDisabled"end
 -- v274 Hide/Show sent Dot unconditionally. Unmarked Dot/nil are visibility-only;
 -- only a marked selection may change the durable shape, including an explicit Dot.
 local selectedShape=if selection then value.shape else nil
 local requestedShape=selectedShape or Appearance.shape(profile,id)
 if not reason and earned~=nil and(selection or value.visible==true)and earned(requestedShape)~=true then reason="Locked"end
 if not reason and now-state.lastAt<.25 then local result=packet(state,profile,id,seq,"Rejected","Throttled");result.retryAfter=.25-(now-state.lastAt);return result,false end
 local changed=false
 if not reason then
  if Appearance.visible(profile,id)~=value.visible or Appearance.shape(profile,id)~=requestedShape then apply(profile,id,value.visible,selectedShape);state.revision+=1;changed=true end
  state.lastAt=now
 end
 local pending=profile.petAppearanceChanges and profile.petAppearanceChanges[id]
 local status=if reason then "Rejected"elseif pending then "Applied"else "Saved"
 local entry={seq=seq,visible=value.visible,shape=requestedShape,wireShape=value.shape,wireShapeVersion=value.shapeVersion,generation=if pending then pending.generation else(profile.petAppearanceGeneration or 0)}
 state.requests[id]=entry;entry.result=packet(state,profile,id,seq,status,reason)
 return entry.result,changed
end
function Appearance.saved(state,profile,candidate)
 local entry=state.requests[candidate.petId]
 if entry and entry.result.status=="Applied"and entry.generation<=candidate.generation and entry.visible==candidate.visible and entry.shape==(candidate.shape or Charms.Default)and Appearance.visible(profile,candidate.petId)==entry.visible and Appearance.shape(profile,candidate.petId)==entry.shape then
  entry.result=packet(state,profile,candidate.petId,entry.seq,"Saved");return{entry.result}
 end
 return{}
end
function Appearance.superseded(state,profile,candidate)
 local entry=state.requests[candidate.petId];state.revision+=1
 if entry and entry.result.status=="Applied"and entry.generation<=candidate.generation then
  entry.result=packet(state,profile,candidate.petId,entry.seq,"Rejected","Superseded");return{entry.result}
 end
 return{}
end
Appearance.supported=supported
return Appearance
