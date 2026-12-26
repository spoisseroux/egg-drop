-- Personal props and rooted features share the pet's existing pose clock.
local Toys=require(script.Parent.PetToyGeometry)
local Features=require(script.Parent.PetFeatureGeometry)
local Attachments=require(script.Parent.PetAttachments)
local Rules=require(game:GetService("ReplicatedStorage").Shared.PetAttachmentRules)
local Wearables=require(game:GetService("ReplicatedStorage").Shared.WearableCatalog)
local ToyCatalog=require(game:GetService("ReplicatedStorage").Shared.ToyCatalog)
local SkinLook=require(script.Parent.ToySkinLook)
local Play={}
local maps={
 pip={left="HandL",right="HandR"},puddle={left="CuffL",right="CuffR"},wick={left="HandL",right="HandR"},orbit={left="HandL",right="HandR"},
 bloom_pip={left="HandL",right="HandR"},foxfire_wick={left="HandL",right="HandR"},eclipse_orbit={left="HandL",right="HandR"}}
local function stage(n)return if type(n)=="number"and n==n and n%1==0 and n>=0 and n<=5 then n else 0 end
function Play.seats(v)
 local found={};local low,high=math.huge,-math.huge
 for _,e in ipairs(v.pieces)do if e.role~="feature"and e.role~="charm"and e.role~="attachment"and not e.suppressed then
  found[e.name]=found[e.name]or e
  low=math.min(low,e.frame.Y-e.size.Y*.5);high=math.max(high,e.frame.Y+e.size.Y*.5)
 end end
 local mapping=if v.definition and v.definition.fitFrom then maps.pip else maps[v.petId]or maps.pip
 return {head=found.Head,body=found.Body,mouth=found.MouthSmile or found.MouthO,
  left=found[mapping.left]or found.HandL,right=found[mapping.right]or found.HandR,
  height=math.max(.1,high-low),found=found}
end
local function hideToy(v)
 if v.personalToy then v.personalToy:destroy();v.personalToy=nil end
 v.personalToyActive=false;v.personalToyPhase=nil
end
-- ── The held toy (QA v685 R8) ────────────────────────────────────────────────
-- Between plays the pet carries its equipped toy in its right hand: idling, walking,
-- sitting, being petted. It is put down only where the pet's hands or body are needed:
-- carried or in the care machine, on park equipment, and the shared garden toy. The
-- play clip keeps its own prop (v.personalToy, unchanged); the held prop (v.heldToy)
-- steps out of the model while a clip shows.
local function dropHeld(v)
 if v.heldToy then v.heldToy:destroy();v.heldToy=nil end
 v.heldSeats=nil;v.heldSeatKey=nil
end
function Play.holds(v)
 local id=v.personalToyId
 return(v.worldContext or v.holdToyAlways==true)and not v.destroyed and id~=nil and id~="none"and Toys.has(id)
  and not v.careState and not v.parkPose and not v.revealPose and v.gardenAction~="toyReturn"and v.gardenAction~="shove"
end
-- The holding arm's extra fold, eased so equipping, a play clip and a put-down never pop.
-- v850: true while the carried toy wants both paws (the Pocket Deck): both arms raise.
function Play.holdsTwo(v)return Play.holds(v)and Toys.hold(v.personalToyId).twoHands==true end
function Play.holdFold(v,dt,playing)
 local target=if not playing and Play.holds(v)then Toys.hold(v.personalToyId).fold else 0
 local current=v.toyHoldFold or 0
 if v.reducedEffects then current=target else current+=(target-current)*math.min(1,math.max(0,dt or 0)*8)end
 if math.abs(target-current)<.001 then current=target end
 v.toyHoldFold=current
 return current
end
function Play.renderHeld(v,root)
 if not Play.holds(v)then dropHeld(v);return end
 local id=v.personalToyId
 local held=v.heldToy
 if held and(held.destroyed or held.id~=id or held.skinId~=v.personalToySkin)then dropHeld(v);held=nil end
 if v.personalToyActive then
  -- The clip's own prop is showing: the carried one waits outside the model.
  if held and held.model.Parent then held.model.Parent=nil end
  return
 end
 local key=(v.rigRevision or 0)*100000+(v.featureRevision or 0)*1000+#v.pieces
 if v.heldSeatKey~=key then v.heldSeats=Play.seats(v);v.heldSeatKey=key end
 local seats=v.heldSeats;local hand=seats.right or seats.left
 if not hand or not hand.part or not hand.part.Parent then dropHeld(v);return end
 if not held then
  held=Toys.create(v.model,id,seats.height*(Toys.hold(id).scale or 1),v.personalToySkin);if not held then return end
  held.model.Name="HeldToy_"..id;held.height=seats.height
  v.heldToy=held
 elseif not held.model.Parent then held.model.Parent=v.model end
 -- v842 phone notes: a carried sparkler sparks in the pet's paw too (off under Reduced Effects).
 Toys.setSparks(held,not v.reducedEffects)
 local hold=Toys.hold(id);local size=held.height
 -- v850: a two-paw toy (the Pocket Deck) is held between both hands, out in front.
 local anchor=hand.part.Position
 local other=seats.left
 if hold.twoHands and other and other.part and other.part.Parent and seats.right and seats.right.part then anchor=(seats.right.part.Position+other.part.Position)*.5 end
 held:pivot(CFrame.new(anchor+root:VectorToWorldSpace(hold.offset*size))*root.Rotation*hold.turn)
end
function Play.cancel(v)
 hideToy(v);v.personalQuietSince=nil;v.personalPlayStarted=nil;v.personalPlayToken=nil;v.personalClipDuration=nil
end
function Play.reset(v)
 dropHeld(v)
 Play.cancel(v);v.personalPlayIdentity=nil;v.personalNextOpportunity=nil
end
function Play.clearFeatures(v)
 if v.featureHandles then for _,h in ipairs(v.featureHandles)do h:destroy()end end
 v.featureHandles={}
 for i=#v.pieces,1,-1 do local e=v.pieces[i];e.suppressed=nil;e.neutralSuppressed=nil;if e.role=="feature"or e.role=="attachment"then table.remove(v.pieces,i)end end
 v.attachmentState=nil;v.hatEarPose=nil
end
function Play.apply(v,appearance)
 local a=type(appearance)=="table"and appearance or {};local toy=a.toyId
 if not Toys.has(toy)then toy=ToyCatalog.Default end
 -- Toy colours (ROTATION-2-BRIEF 1): the toy's skin (`toySkins[toy]` for the owner, `toySkin` from the public field);
 -- a new colour rebuilds the held and played props. Unknown or another toy's: the original.
 local skin=SkinLook.forAppearance(a,toy)
 if v.personalToyId~=toy or v.personalAppearanceGeneration~=a.appearanceGeneration or v.personalToySkin~=skin then Play.reset(v)end
 v.personalToyId,v.personalAppearanceGeneration,v.personalToySkin=toy,a.appearanceGeneration,skin
 local stages=type(a.featureStages)=="table"and a.featureStages or {}
 local h,c,w=stage(stages.horns),stage(stages.claws),stage(stages.wings)
 -- Authored rigs (the Bear) place horns, wings and wearables from their attachment template;
 -- any feature without authored meshes, and every rig without a template, stays procedural.
 local source=Attachments.template(v)
 -- A recolour variant (beanie_mint) renders as its base item's meshes plus a tint, so the
 -- rig rules see base ids and the cache key also carries the tints.
 local render=if source then Wearables.renderMap(v.petId,Attachments.wearables(a))else nil
 local wear=if render then Rules.normalize(v.definition,render.mapped)else {}
 local tints={};if render then for slotKey,tint in pairs(render.tints)do if wear[slotKey]==tint.item then tints[slotKey]=tint end end end
 local tintKey=Wearables.tintSignature(tints)
 local key=h..":"..c..":"..w..":"..v.secondaryColor:ToHex()..":"..(if source then "A"..Rules.signature(wear).."~"..tintKey else "P")
 v.wearDebugRevision=Attachments.debug.revision
 if v.featureSignature==key then return end
 Play.clearFeatures(v);v.featureSignature=key;v.featureStages={horns=h,claws=c,wings=w}
 local seats=Play.seats(v);local head=seats.head
 if not head then return end
 local authored={}
 if source then
  local resolved=Rules.resolve(v.definition,{horns=h,claws=c,wings=w},wear)
  for id in pairs(v.definition.features or {})do authored[id]=Rules.hasFeature(v.definition,id)end
  for name in pairs(resolved.suppress)do for _,e in ipairs(v.pieces)do if e.name==name then e.suppressed=true end end end
  for name in pairs(resolved.neutral or {})do for _,e in ipairs(v.pieces)do if e.name==name then e.neutralSuppressed=true end end end
  for _,part in ipairs(Attachments.build(v,resolved,source,tints))do table.insert(v.featureHandles,part)end
  v.attachmentState=resolved
  -- v2 Bunny: a full hat tips the long ears out (definition.earPose.hat; GardenPetVisual).
  v.hatEarPose=Attachments.hatEarPose(v.definition,resolved)
 end
 local width=head.size.X;local headCenter=head.frame.Position
 local function attach(id,n,side,frame,channel)
  local prop=Features.create(v.model,id,n,width,v.secondaryColor,side);if not prop then return end
  table.insert(v.featureHandles,prop)
  for i,e in ipairs(prop.specs)do
   local name="Feature_"..id..i..(if side<0 then "L"else "R")
   e.part.Name=name
   table.insert(v.pieces,{part=e.part,name=name,role="feature",featureId=id,channel=channel,frame=frame*e.frame,size=e.size,color=e.part.Color,faceBaseColor=e.part.Color,faceBaseMaterial=e.part.Material})
  end
 end
 for _,side in ipairs({-1,1})do
  if not authored.horns then attach("horns",h,side,CFrame.new(headCenter+Vector3.new(side*width*.30,head.size.Y*.43,-head.size.Z*.18)),"Head")end
  local hand=if side<0 then seats.left else seats.right
  if hand then attach("claws",c,side,CFrame.new(hand.frame.Position+Vector3.new(0,-hand.size.Y*.25,hand.size.Z*.38)),hand.channel)end
  local body=seats.body
  if body and not authored.wings then attach("wings",w,side,CFrame.new(body.frame.Position+Vector3.new(side*body.size.X*.29,body.size.Y*.20,-body.size.Z*.47)),"Back")end
 end
 v.featureHaloLift=0
 if authored.horns then
  -- PET-STYLE-GUIDE: horn stage 4 or 5 lifts the floating charm 0.10 so it clears the tips.
  v.featureHaloLift=v.attachmentState.charmLift*v.scale
 end
 local dot=seats.found.CharmDot
 -- CharmDot was excluded from core measurements; resolve it explicitly.
 for _,e in ipairs(v.pieces)do if e.role=="charm"and(e.charmShape or "dot")=="dot"then dot=e;break end end
 if h>0 and dot and not authored.horns then
  local hornTop=headCenter.Y+head.size.Y*.43+.22*width*h/5
  v.featureHaloLift=math.max(0,hornTop+width*.07-(dot.frame.Y-.05*v.scale))
 end
 v.featureRevision=(v.featureRevision or 0)+1;v.careBoundsKey=nil;v.focusEnvelopeCache=nil;v.poseSlots=nil;v.poseDirty=true
 local shown=v.attachmentState and v.attachmentState.stages or {}
 v.model:SetAttribute("VisibleHorns",shown.horns or h);v.model:SetAttribute("VisibleClaws",c);v.model:SetAttribute("VisibleWings",shown.wings or w)
 v.model:SetAttribute("FeatureBackend",if source then "AuthoredAttachments"else "Procedural")
 v.model:SetAttribute("Wearables",if source then Rules.signature(wear)else "")
 v.model:SetAttribute("WearableTints",if source then tintKey else "")
end
local function eligible(v)
 return v.personalPlayEnabled==true and v.worldContext and v.personalToyId~="none"and not v.destroyed
  and not v.focusPose and not v.gardenFocus and not v.careState and not v.gardenPivot
  and not v.ownerMoving and(v.gaitWeight or 0)<.025 and(v.greeting or 2)>=1.2
  and(not v.personalOpportunityManaged or v.personalOpportunityReady==true)
  and((v.gardenBehavior==nil or v.gardenBehavior=="follow")and(v.gardenAction==nil or v.gardenAction=="follow")
   or(v.personalRestAllowed==true and v.gardenBehavior=="rest"and(v.gardenAction=="wanderPause"or v.gardenAction=="nookRest")))
end
-- Customize preview (QA v775 note 8): a pet in a preview viewport (`v.personalPreview`)
-- plays with its toy on a loop: the garden's own clip (same phases, reach and expression),
-- then a short rest with the toy still in hand. It needs no world, opportunity or
-- schedule and awards nothing. Reduced Motion holds the clip's mid pose.
Play.PreviewClip,Play.PreviewRest=1.8,.7
function Play.previewPhase(elapsed,reduced)
 if reduced then return .43 end
 if type(elapsed)~="number"or elapsed~=elapsed or elapsed<0 then return 0 end
 return math.min(elapsed%(Play.PreviewClip+Play.PreviewRest),Play.PreviewClip)
end
local function previewSample(v,now)
 local id=v.personalToyId
 if v.destroyed or id==nil or id=="none"or not Toys.has(id)then Play.cancel(v);v.personalPreviewStart=nil;return nil end
 if v.personalPreviewToy~=id or not v.personalPreviewStart then v.personalPreviewToy=id;v.personalPreviewStart=now end
 local t=Play.previewPhase(now-v.personalPreviewStart,v.reducedEffects)
 if not v.personalToy then local seats=Play.seats(v);v.personalToy=Toys.create(v.model,id,seats.height,v.personalToySkin);v.personalToyHeight=seats.height end
 if not v.personalToy then return nil end
 v.personalToyActive=true;v.personalToyPhase=t
 local reach=if v.reducedEffects then .22 else math.sin(math.min(1,t/1.8)*math.pi)*.38
 return {phase=t,reach=reach,expression=if Toys.Play[id]=="chew"then "pleased"else "curious"}
end
function Play.sample(v,now)
 local seed=math.abs(v.cosmeticSeed or 0)%997
 local identity=tostring(v.personalToyId)..":"..tostring(v.personalAppearanceGeneration)..":"..tostring(v.personalActorIdentity)
 if v.personalPlayIdentity~=identity then
  Play.reset(v);v.personalPlayIdentity=identity;v.personalNextOpportunity=now
 end
 if v.personalPreview==true then return previewSample(v,now)end
 v.personalPreviewStart=nil
 if not eligible(v)then Play.cancel(v);return nil end
 if v.personalOpportunityManaged and v.personalQuietToken~=v.personalOpportunityToken then
  Play.cancel(v);v.personalQuietToken=v.personalOpportunityToken
 end
 if not v.personalQuietSince then v.personalQuietSince=now end
 -- The authoritative garden starts wandering at3.5s. Settle briefly first,
 -- then preserve the9–16s opportunity deadline across ordinary interruptions.
 if now-v.personalQuietSince<(v.personalOpportunityQuiet or .75)then hideToy(v);return nil end
 if v.personalPlayStarted and now-v.personalPlayStarted>=(v.personalClipDuration or 1.8)then hideToy(v);v.personalPlayStarted=nil end
 if not v.personalPlayStarted then
  if now<(v.personalNextOpportunity or now)then hideToy(v);return nil end
  -- Only begin with room for a complete action before the already-published
  -- follow path can yield to autonomous wandering. An overdue chance waits.
  local duration=v.personalOpportunityDuration or 1.8
  if v.personalIdleUntil and v.personalIdleUntil-now<duration+(v.personalOpportunityGuard or .15)then hideToy(v);return nil end
  v.personalPlayStarted=now;v.personalClipDuration=duration;v.personalPlayToken=v.personalOpportunityToken
  v.personalNextOpportunity=now+9+(seed%701)/100
 end
 local t=if v.reducedEffects then .43 else(now-v.personalPlayStarted)*1.8/(v.personalClipDuration or 1.8)
 if not v.personalToy then local seats=Play.seats(v);v.personalToy=Toys.create(v.model,v.personalToyId,seats.height,v.personalToySkin);v.personalToyHeight=seats.height end
 if not v.personalToy then return nil end
 v.personalToyActive=true;v.personalToyPhase=t
 local reach=if v.reducedEffects then .22 else math.sin(math.min(1,t/1.8)*math.pi)*.38
 return {phase=t,reach=reach,expression=if Toys.Play[v.personalToyId]=="chew"then "pleased"else "curious"}
end

function Play.render(v,root)
 local toy=v.personalToy;if not toy or not v.personalToyActive then return end
 local seats=Play.seats(v);local hand=seats.right or seats.left;if not hand then Play.cancel(v);return end
 local size=v.personalToyHeight;local t=v.personalToyPhase or 0;local handFrame=hand.part.CFrame
 local cf=handFrame*CFrame.new(size*.035,0,size*.045)
 -- Each toy names how it is played (PetToyGeometry.Play); a toy without one is simply held.
 local play=Toys.Play[v.personalToyId]
 if play=="wave"then
  local lift=if t<.38 then t/.38 elseif t<.95 then 1 else math.max(0,1-(t-.95)/.8)
  local arc=math.rad(32)*math.sin(math.clamp((t-.38)/.57,0,1)*math.pi)
  cf=CFrame.new(handFrame.Position+root:VectorToWorldSpace(Vector3.new(size*.08,size*.12*lift,0)))*root.Rotation*CFrame.Angles(0,0,-arc)
 elseif play=="spin"then
  -- Held out on the palm: it spins and its wobble settles. Reduced Motion holds it still.
  local settle=math.max(0,1-t/1.8)
  local spin=if v.reducedEffects then 0 else t*9
  local wobble=if v.reducedEffects then 0 else math.sin(t*7)*.16*settle
  cf=CFrame.new(handFrame.Position+root:VectorToWorldSpace(Vector3.new(size*.06,size*.10,size*.05)))*root.Rotation*CFrame.Angles(wobble,spin,0)
 elseif play=="roll"then
  local roll=if t<.3 then 0 else math.sin(math.clamp((t-.3)/1.5,0,1)*math.pi)
  local localHand=root:PointToObjectSpace(handFrame.Position)
  cf=root*CFrame.new(localHand.X+roll*size*.32,size*.124,localHand.Z+size*.05)*CFrame.Angles(0,0,-roll*2)
 elseif play=="tap"then
  -- The Pocket Deck: lifted in front of the chest, screen tipped up to the face, with
  -- small jolts as the buttons are pressed. Reduced Motion holds it still.
  local lift=if t<.3 then t/.3 elseif t<1.4 then 1 else math.max(0,1-(t-1.4)/.4)
  local press=if v.reducedEffects or t<.4 or t>1.4 then 0 else math.abs(math.sin((t-.4)*math.pi*5))
  local chest=root:PointToObjectSpace(handFrame.Position)
  cf=root*CFrame.new(chest.X*(1-lift*.85),chest.Y+size*(.07*lift-.008*press),chest.Z+size*.07*lift)*CFrame.Angles(-.55*lift,0,(if v.reducedEffects then 0 else math.sin(t*9)*.05*lift))
 elseif play=="chew"and seats.mouth then
  local sniff=if t<.20 then t/.20 elseif t<1.02 then 1 else math.max(0,1-(t-1.02)/.63)
  local bite=if t>=.58 and t<=1.02 then math.sin((t-.58)/.44*math.pi*4)*size*.014 else 0
  local mouth=seats.mouth.part.Position+root:VectorToWorldSpace(Vector3.new(size*.035,-size*.035,size*.045+bite))
  cf=CFrame.new(handFrame.Position:Lerp(mouth,sniff*.75))*root.Rotation*CFrame.Angles(0,.12,0)
 end
 toy:pivot(cf)
 for i,spec in ipairs(toy.specs)do
  local p=spec.part
  if v.personalToyId=="ball"then
   local roll=if t<.3 then 0 else math.sin(math.clamp((t-.3)/1.5,0,1)*math.pi)
   local squash=Vector3.new(1+roll*.05,1-roll*.12,1+roll*.05)
   p.Size=spec.size*squash;p.CFrame=cf*CFrame.new(spec.frame.Position*squash)*spec.frame.Rotation
  end
  -- The Pocket Deck screen blinks as the round goes on (steady under Reduced Motion).
  if p.Name=="DeckScreen"then p.Transparency=if v.reducedEffects then 0 elseif math.sin(t*14)>.82 then .45 else 0 end
  if p.Name=="GlowTip"then
   -- A gentle flicker; Reduced Motion keeps a steady glow and stops the sparks.
   p.Transparency=if v.reducedEffects then 0 else .12+math.sin(t*31+i)*.12
  end
 end
 if toy.emitter then toy.emitter.Enabled=not v.reducedEffects end
end
function Play.destroy(v)dropHeld(v);Play.cancel(v);Play.clearFeatures(v)end
return Play
