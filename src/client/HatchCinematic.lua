-- One committed result, persistent scene/pool, and one visible-owner clock.
local RunService=game:GetService("RunService")
local GuiService=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local TextService=game:GetService("TextService")
local Art=require(script.Parent.DeckArt)
local CompanionArt=require(script.Parent.CompanionHatchArt)
local Portrait=require(script.Parent.PetPortrait)
local Bounds=require(script.Parent.PetRigBounds)
local Shot=require(script.Parent.PetGreetingShot)
local IdleMotion=require(script.Parent.PetIdleMotion)
local Factory=require(script.Parent.PetFactory)
local Pets=require(game:GetService("ReplicatedStorage").Shared.PetCatalog)
local DisplayPose=require(script.Parent.HatchDisplayPose)
local RarityCue=require(script.Parent.HatchRarityCue)
local Asmr=require(script.Parent.HatchAsmr)
local CrackRitual=require(script.Parent.CrackRitual)
local CrackFx=require(script.Parent.CrackFx)
local Cinematic={};Cinematic.__index=Cinematic;Cinematic.BitLimit=24;Cinematic.HeroDelay=.12
local live=setmetatable({},{__mode="k"});local visibleOwner;local seen={};local seenOrder={};local drainInput
Input.InputEnded:Connect(function(input)if drainInput==input then task.delay(.05,function()if drainInput==input then drainInput=nil end end)end end)
local function frame(parent,name,color,z)
 local node=Art.frame(parent,name,color,UDim2.fromOffset(0,0),UDim2.fromOffset(1,1),z);node.Active,node.Selectable=false,false;return node
end
local function circle(parent,name,color,z)local node=frame(parent,name,color,z);node.AnchorPoint=Vector2.new(.5,.5);Art.corner(node,1000);return node end
local function place(node,x,y,w,h)node.Position=UDim2.fromOffset(x,y);node.Size=UDim2.fromOffset(math.max(1,w),math.max(1,h))end
local function label(parent,name,value,role,color)
 local node=Art.text(parent,name,value,UDim2.fromOffset(0,0),UDim2.fromOffset(1,1),color,14);Art.type(node,role,true);node.TextXAlignment=Enum.TextXAlignment.Center;return node
end
local function rest(visual,pet)visual.greeting=if(pet.family or pet.id)=="pip"or pet.id=="puddle"then 2 else 0;visual:update(0)end
local function include(visual,points)
 for _,entry in ipairs(visual.pieces)do local p=entry.part
  if entry.role~="ripple"and entry.faceRole~="spark"and p.Transparency<.99 then
   local cf,size=p.CFrame,p.Size
   if visual.definition then
    local pad=IdleMotion.padding(visual,entry)
    local r,u,l=cf.RightVector,cf.UpVector,cf.LookVector
    size=Vector3.new(math.abs(r.X)*size.X+math.abs(u.X)*size.Y+math.abs(l.X)*size.Z,
     math.abs(r.Y)*size.X+math.abs(u.Y)*size.Y+math.abs(l.Y)*size.Z,
     math.abs(r.Z)*size.X+math.abs(u.Z)*size.Y+math.abs(l.Z)*size.Z)+pad*2
    cf=CFrame.new(cf.Position)
   end
   Bounds.include(visual,cf,size)
   if points then for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do table.insert(points,cf:PointToWorldSpace(size*Vector3.new(x,y,z)*.5))end end end end
  end
 end
end
function Cinematic.new(parent,audio,reduceEffects,owns)
 local root=Art.frame(parent,"HatchCinematic","inset",UDim2.fromScale(0,0),UDim2.fromScale(1,1),42)
 root.Visible=false;root.ClipsDescendants=true;root.Active=false;Art.corner(root,14)
 local skip=Instance.new("TextButton");skip.Name="SkipReveal";skip.Text="";skip.BackgroundTransparency=1;skip.BorderSizePixel=0;skip.Size=UDim2.fromScale(1,1);skip.ZIndex=60;skip:SetAttribute("AccessibleLabel","Skip hatch reveal");skip.Parent=root
 local pool=frame(root,"HatchParticlePool","inset",47);pool.BackgroundTransparency=1;pool.Size=UDim2.fromScale(1,1)
 local self=setmetatable({frame=root,poolRoot=pool,bits={},audio=audio,reduceEffects=reduceEffects,owns=owns,epoch=0,age=0,active=false,connections={},ancestorConnections={},windowActive=true,writes=0},Cinematic)
 self.skipButton=skip
 -- The First Hatch (Onboard "crack"): the "Tap the egg!" pill, the ghost hand and the drawn cracks (CrackFx), at the
 -- foot of whatever shows the egg: this frame, or the full-screen RevealStage when EggHatchView hands the reveal over
 -- (promptLayer, promptSpot)
 local tapPrompt=label(root,"CrackTapPrompt","","Heading","text");tapPrompt.Visible=false;tapPrompt.ZIndex=61
 self.tapPrompt=tapPrompt
 self.crackFx=CrackFx.new(tapPrompt,function(key)return require(game:GetService("ReplicatedStorage").Shared.UICopy).get(key)end)
 live[self]=true;skip.Activated:Connect(function()self:skip()end)
 for i=1,24 do local bit=circle(pool,"HatchBit"..i,"accent",47);bit.Visible=false;self.bits[i]=bit end
 local function watch(signal,callback)table.insert(self.connections,signal:Connect(callback))end
 watch(root:GetPropertyChangedSignal("AbsoluteSize"),function()if self.result and not self.building then self:layout();self:refreshOwner()end end)
 watch(root.AncestryChanged,function()self:watchAncestors();self:refreshOwner()end)
 watch(GuiService:GetPropertyChangedSignal("MenuIsOpen"),function()self:refreshOwner()end)
 watch(GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"),function()self:refreshOwner()end)
 watch(Input.WindowFocusReleased,function()self.windowActive=false;self:refreshOwner()end)
 watch(Input.WindowFocused,function()self.windowActive=true;task.defer(function()if not self.destroyed then self:refreshOwner()end end)end) -- after BoardAudio's own handler sets deviceActive (Studio R13: later connections run first)
 watch(Input.InputBegan,function(input)
  if self.active and self:owned()and(input.KeyCode==Enum.KeyCode.Space or input.KeyCode==Enum.KeyCode.Return or input.KeyCode==Enum.KeyCode.ButtonA)then
   self:skipInputBegan(input)
  end
 end)
 watch(Input.InputEnded,function(input)if self.skipInput==input then task.defer(function()if self.skipInput==input then self.skipInput=nil end end)end end)
 watch(Input.TextBoxFocused,function()self:refreshOwner()end);watch(Input.TextBoxFocusReleased,function()self:refreshOwner()end)
 watch(root.Destroying,function()self:destroy(true)end);self:watchAncestors();return self
end
-- QA v2 R1.3: a host that draws its own full-screen backdrop (the reveal's black) asks
-- for no panel here, so the egg beats never show a card-sized rect before the stage.
function Cinematic:setBleed(on)
 self.bleed=on==true
 self.frame.BackgroundTransparency=if self.bleed then 1 else 0
 local corner=self.frame:FindFirstChildOfClass("UICorner")
 if corner then corner.CornerRadius=UDim.new(0,if self.bleed then 0 else 14)end
 self.frame:SetAttribute("Bleed",self.bleed)
end
function Cinematic:reduced()return if type(self.reduceEffects)=="function"then self.reduceEffects()==true else self.reduceEffects==true end
function Cinematic:visible()
 local node=self.frame
 -- v859: a full-screen stage that borrowed the scene is what is on screen; the host card
 -- (this frame's ancestor) is hidden under it, so the stage's own chain decides.
 local stage=self.borrowedStage
 if stage and typeof(stage.root)=="Instance"and stage.root.Parent then node=stage.root end
 while node do
  if node:IsA("GuiObject")and not node.Visible then return false end
  if node:IsA("ScreenGui")and not node.Enabled then return false end
  node=node.Parent
 end
 return self.frame.Parent~=nil
end
function Cinematic:owned()
 return not self.destroyed and self:visible()and self.windowActive and not GuiService.MenuIsOpen and Input:GetFocusedTextBox()==nil and(not self.owns or self.owns())and(not self.audio or self.audio.deviceActive~=false)
end
function Cinematic:watchAncestors()
 for _,c in ipairs(self.ancestorConnections)do c:Disconnect()end;table.clear(self.ancestorConnections)
 local node=self.frame
 while node do
  if node:IsA("GuiObject")or node:IsA("ScreenGui")then
   table.insert(self.ancestorConnections,node:GetPropertyChangedSignal(if node:IsA("ScreenGui")then "Enabled"else "Visible"):Connect(function()self:refreshOwner()end))
  end
  node=node.Parent
 end
end
function Cinematic:disconnectClock()if self.connection then self.connection:Disconnect();self.connection=nil end end
function Cinematic:cue(name,pitch,volume)if self.audio and self:owned()and not self:reduced()then self.audio:play(name,pitch,volume,self.audioOwner)end end
function Cinematic:stopAudio()
 if self.rarityState then self.rarityState:cancel()end
 if self.audio and self.audio.stopOwner then
  if self.audioOwner then self.audio:stopOwner(self.audioOwner)end
  if self.accentOwner then self.audio:stopOwner(self.accentOwner)end
 end
end
function Cinematic:clearHero()
 if self.heroVisual then self.heroVisual:destroy();self.heroVisual=nil end
 if self.heroViewport then self.heroViewport:Destroy();self.heroViewport=nil end
 self.heroCamera,self.heroPoints,self.envelopeFrame,self.envelopeSize,self.sweptPoints,self.outlineCenter=nil,nil,nil,nil,nil,nil
end
-- Reveal stage hand-off (UI-SPEC-REDESIGN-CELEBRATIONS 1.8). The egg beats stay
-- here; once the shell splits (or the intro is skipped or already seen) a host
-- that set `stageHandoff` shows the full-screen RevealStage over this scene.
-- The card scene keeps its clock, receipt and completion rules unchanged; only
-- its hero stops drawing under the stage. `stageClear` runs on every cancel.
function Cinematic:handoff(instant)
 if self.nativeScene then
  if self.handedOff or not self.stageHandoff or self.kind~="companion"then return false end
  local ok,stage=pcall(self.stageHandoff,{scene=self.nativeScene,externalClock=true,result=self.result,pet=self.pet,
   displayName=self.displayName,appearance=self.appearance,kind=self.kind,instant=instant==true,fresh=self.freshReveal==true,
   consumeSkipInput=function()return self:consumeSkipInput()end})
  if ok and type(stage)=="table"and type(stage.updateExternal)=="function"then
   self.handedOff=true;self.borrowedStage=stage;return true
  end
  if not ok then warn("Native reveal stage failed: "..tostring(stage))end
  return false
 end
 if self.handedOff or not self.stageHandoff or not self.result or self.kind~="companion"or self.hideLabels or self.itemBuilder then return false end
 self.handedOff=true
 local ok,shown=pcall(self.stageHandoff,{result=self.result,pet=self.pet,displayName=self.displayName,appearance=self.appearance,
  instant=instant==true,fresh=self.freshReveal==true,rare=self.result.rare==true,kind=self.kind})
 if not ok then warn("Reveal stage failed: "..tostring(shown))end
 if ok and shown==true and self.heroHost then self.heroHost.Visible=false end
 return ok and shown==true
end
function Cinematic:cancel()
 local wasHanded=self.handedOff;self.handedOff=false
 if wasHanded and self.stageClear then pcall(self.stageClear)end
 if self.nativeScene then self.nativeScene:destroy();self.nativeScene=nil end
 self.borrowedStage=nil;self.presentationSample=nil;self.nativePrepared=nil;self.nativeFailed=nil
 self.epoch+=1;self:disconnectClock();self:stopAudio();self.active=false;self.onComplete=nil;self.onPresented=nil;self.presented=false
 self:clearHero();if self.stage then self.stage:Destroy();self.stage=nil end;if self.resultRoot then self.resultRoot:Destroy();self.resultRoot=nil end
 self.result=nil;self.liveBits=0;self.frame.Visible=false;self.heroGraphic=nil
 if visibleOwner==self then visibleOwner=nil end;for _,bit in ipairs(self.bits)do bit.Visible=false end
 self.quietPainted=nil
 self.crackRitual=nil;if self.crackFx then self.crackFx:reset()end
end
function Cinematic:destroy(fromSignal)
 if self.destroyed then return end;self:cancel();self.destroyed=true;live[self]=nil
 for _,c in ipairs(self.connections)do c:Disconnect()end;for _,c in ipairs(self.ancestorConnections)do c:Disconnect()end
 table.clear(self.connections);table.clear(self.ancestorConnections);if not fromSignal then self.frame:Destroy()end
 -- the pill, hand and cracks may sit on the stage layer, outside this frame
 if self.crackFx then self.crackFx:destroy();self.crackFx=nil;self.tapPrompt=nil end
end
function Cinematic:complete()local callback=self.onComplete;self.onComplete=nil;if callback then callback()end end
function Cinematic:createHero()
 local preparationStarted=os.clock()
 if self.itemBuilder then
  self.heroGraphic=self.itemBuilder(self.heroHost,self.result,UDim2.fromScale(.05,.05),UDim2.fromScale(.9,.9),50)
  self.renderMode="Item";self.heroPreparationMs=(os.clock()-preparationStarted)*1000;return
 end
 local viewport=Instance.new("ViewportFrame");viewport.Name="PetHero3D";viewport.Size=UDim2.fromScale(1,1);viewport.BackgroundTransparency=1;viewport.BorderSizePixel=0;viewport.ZIndex=50
 viewport.Ambient=Color3.fromRGB(190,204,178);viewport.LightColor=Color3.fromRGB(255,240,212);viewport.LightDirection=Vector3.new(-1,-1.4,-3);viewport.Parent=self.heroHost;self.heroViewport=viewport
 -- Hidden until the hero's own meshes and textures have loaded (at most 2.5 s), then
 -- faded in: unloaded MeshParts draw as stretched boxes (QA 2026-11-12).
 viewport.ImageTransparency=1
 do
  local epoch,shown=self.epoch,false
  local function reveal()
   if shown or self.destroyed or self.epoch~=epoch or self.heroViewport~=viewport then return end;shown=true
   if self:reduced()then viewport.ImageTransparency=0
   else game:GetService("TweenService"):Create(viewport,TweenInfo.new(.22,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{ImageTransparency=0}):Play()end
  end
  task.delay(2.5,reveal)
  task.defer(function()
   if self.heroViewport~=viewport then return end
   pcall(function()game:GetService("ContentProvider"):PreloadAsync(viewport:GetDescendants())end)
   reveal()
  end)
 end
 local ok=pcall(function()
  if self.forceFallback then error("isolated pixel fallback fixture")end
  local world=Instance.new("WorldModel");world.Name="PetStage";world.Parent=viewport
  local visual=Factory.new(world,Vector3.zero,self.pet,nil,self.appearance);self.heroVisual=visual
  local epoch=self.epoch
  visual.onRigChanged=function()
   if self.destroyed or self.heroVisual~=visual or self.epoch~=epoch then return end
   local body,size,points,envelope=Shot.captureFocusedSubject(visual)
   self.neutralFrame,self.neutralSize,self.heroPoints=body,size,points
   self.sweptPoints={};for _,point in ipairs(envelope.points)do table.insert(self.sweptPoints,point+body.Position)end
   self.envelopeFrame,self.envelopeSize=CFrame.new(body.Position+envelope.center),envelope.size+Vector3.one*.10
   self:layout()
  end
  local idleFrozen=visual.idleMotionFrozen;visual.idleMotionFrozen=true;rest(visual,self.pet)
  Bounds.begin(visual);include(visual);Bounds.finish(visual);self.neutralFrame,self.neutralSize=Bounds.get(visual)
  self.heroPoints=Shot.captureSilhouette(visual,self.neutralFrame)
  -- Bounded authored animation sample, once per result. Relayout reuses it.
  local time,greeting=visual.time,visual.greeting;self.sweptPoints={};Bounds.begin(visual);include(visual,self.sweptPoints);visual:greet()
  for _=1,48 do visual:update(1/30);include(visual,self.sweptPoints)end
  Bounds.finish(visual);self.envelopeFrame,self.envelopeSize=Bounds.get(visual);self.envelopeSize+=Vector3.one*.10
  visual.time,visual.greeting,visual.idleMotionFrozen=time,greeting,idleFrozen;visual:update(0);visual.rigBoundsFrame,visual.rigBoundsSize=self.neutralFrame,self.neutralSize
  local camera=Instance.new("Camera");camera.Name="HeroCamera";camera.FieldOfView=30;camera.Parent=viewport;viewport.CurrentCamera=camera;self.heroCamera=camera;self.renderMode="3D"
 end)
 if not ok then self:clearHero();self.renderMode="PixelFallback";self.portrait=Portrait.create(self.heroHost,self.pet,1,UDim2.fromScale(.5,.5),50,false,self.appearance)end
 self.heroHost:SetAttribute("RenderMode",self.renderMode)
 self.heroPreparationMs=(os.clock()-preparationStarted)*1000
end
function Cinematic:fitHero(width,height,stageHeight)
 if not self.heroCamera then
  if self.portrait then local unit=math.max(.1,math.min(width/13,stageHeight*.59/11,height/13));local scale=self.portrait:FindFirstChild("HatchPortraitScale")or Instance.new("UIScale");scale.Name="HatchPortraitScale";scale.Scale=unit;scale.Parent=self.portrait end
  return
 end
 local aspect=width/math.max(1,height);local tangent=math.tan(math.rad(30)*.5)
 local hx,vy=tangent*aspect*.94,tangent*.94
 local right,left,top,bottom,near=-math.huge,-math.huge,-math.huge,-math.huge,-math.huge
 -- Fixed front camera: exact support distance in one pass over the cached sweep.
 for _,p in ipairs(self.sweptPoints)do
  right,left=math.max(right,p.Z+p.X/hx),math.max(left,p.Z-p.X/hx)
  top,bottom=math.max(top,p.Z+p.Y/vy),math.max(bottom,p.Z-p.Y/vy)
  near=math.max(near,p.Z+.55)
 end
 local target=Vector3.new((right-left)*hx*.5,(top-bottom)*vy*.5,0)
 local horizontal,vertical=(right+left)*.5,(top+bottom)*.5
 local safe=math.max(horizontal,vertical,near)+.04
 local wanted=math.min(.90,.59*stageHeight/math.max(1,height))
 local function candidate(distance)return CFrame.lookAt(target+Vector3.new(0,0,distance),target)end
 local function occupancy(distance)return Shot.projectedPointsHeight(candidate(distance),self.heroPoints,self.neutralFrame,30)end
 local low,high=safe,math.max(safe,3)
 for _=1,12 do if occupancy(high)<=wanted then break end;high*=1.3 end
 for _=1,22 do local mid=(low+high)*.5;if occupancy(mid)<=wanted then high=mid else low=mid end end
 self.heroCamera.CFrame=candidate(high)
 local transform=self.heroCamera.CFrame:ToObjectSpace(self.neutralFrame)
 local minX,maxX,minY,maxY=math.huge,-math.huge,math.huge,-math.huge
 local pixelScale=height/(2*tangent)
 for _,point in ipairs(self.heroPoints)do
  local p=transform:PointToWorldSpace(point);local x,y=p.X/-p.Z*pixelScale,-p.Y/-p.Z*pixelScale
  minX,maxX,minY,maxY=math.min(minX,x),math.max(maxX,x),math.min(minY,y),math.max(maxY,y)
 end
 self.outlineCenter=self.center+Vector2.new((minX+maxX)*.5,(minY+maxY)*.5)
 self.outlineHalfWidth,self.outlineHalfHeight=(maxX-minX)*.5,(maxY-minY)*.5
 self.heroFraction=occupancy(high)*height/math.max(1,stageHeight)
 self.fitLimited=self.heroFraction<wanted*height/math.max(1,stageHeight)-.015
 self.fitReason=if not self.fitLimited then "target"elseif horizontal>vertical and horizontal>near then "swept width"elseif height<stageHeight*.65 then "text reserve"else "full greeting"

end
function Cinematic:minimumHeightForWidth(width,height)
 if self.nativeDisplay then return 1 end
 if self.hideLabels then return 1 end
 if not self.caption then return 160 end
 -- Candidate geometry owns its font contract. Never read the last painted sizes:
 -- a narrow stacked stage may otherwise change the next full-width decision.
 height=height or 180
 local landscape=self.compactLandscape or(width>=360 and width/math.max(1,height)>=2)or(width>=540 and width/math.max(1,height)>=1.5)
 local roomy=not self.compactLandscape and((height>=300 and width>=360)or landscape)
 local share=if self.compactLandscape then .40 else .56
 local wrap=math.max(1,if landscape then width-math.floor(width*share)-24 else width-24)
 local function measured(value,size,font,minimum)
  return math.max(minimum or 0,math.ceil(Art.measureText(value,size,font,wrap).Y)+4)
 end
 local name=measured(self.displayName or self.pet.name,if roomy then 28 else 20,Art.Font.Heading,24)
 local tag=measured(self.tag.Text,if roomy then 18 else 14,Art.Font.Supporting,18)
 local caption=measured(self.caption.Text,if roomy then 18 else 14,Art.Font.Supporting,18)
 return math.max(if self.compactLandscape then 120 else 160,math.ceil(name+tag+caption+(if self.compactLandscape then 28 elseif landscape then 64 else 40)))
end

function Cinematic:layout()
 if self.nativeScene then self.nativeScene:layout();if self.borrowedStage then self.borrowedStage:layout()end;return end
 if not self.resultRoot then return end
 local w,h=math.max(1,self.frame.AbsoluteSize.X),math.max(1,self.frame.AbsoluteSize.Y);self.layoutWidth,self.layoutHeight=w,h
 self.landscapeLayout=self.compactLandscape or(w>=360 and w/h>=2)or(w>=540 and w/h>=1.5)
 local roomy=not self.compactLandscape and((h>=300 and w>=360)or self.landscapeLayout)
 Art.roomyType(self.caption,"Supporting",not roomy,roomy);Art.roomyType(self.heading,"Heading",not roomy,roomy);Art.roomyType(self.tag,"Supporting",not roomy,roomy)
 local short=h<140
 self.heading.Text=if short then (if self.result.rare then "Rare · "else "")..(if self.result.duplicate then "Duplicate · "else "")..(self.displayName or self.pet.name)else(self.displayName or self.pet.name)
 local heroX,heroY,heroW,heroH,textX,textW=12,0,w-24,1,12,w-24
 if self.landscapeLayout then heroW=math.max(1,math.floor(w*(if self.compactLandscape then .40 else .56))-18);textX=heroW+30;textW=math.max(1,w-textX-12)end
 if self.hideLabels then
  self.heading.Visible=false;self.caption.Visible=false;self.tag.Visible=false
  self.center,self.bandTop,self.bandHeight=Vector2.new(w*.5,h*.5),0,h
  place(self.heroHost,0,0,w,h);self:fitHero(w,h,h);self.heroPixels=math.min(w,h)*.88;self.minimumHeight=1
  self.discoveryArt:layout(0,0,w,h,self.center,self.heroPixels);self:paint();return
 end
 local captionH=Art.textHeight(self.caption,textW,18);local nameH=Art.textHeight(self.heading,textW,24);local tagH=if not short then Art.textHeight(self.tag,textW,18)else 0
 self.tag.Visible=tagH>0
 local totalText=tagH+nameH+captionH+12
 local tagY=if self.compactLandscape then math.max(8,(h-totalText)/2)elseif self.landscapeLayout then 44 else 4
 place(self.tag,textX,tagY,textW,math.max(1,tagH))
 local nameY=if self.landscapeLayout then tagY+tagH+6 else math.max(tagH+8,h-captionH-nameH-12)
 place(self.heading,textX,nameY,textW,nameH);place(self.caption,textX,nameY+nameH+4,textW,captionH)
 if self.landscapeLayout then heroY,heroH=8,math.max(1,h-16)else heroY=tagH+10;heroH=math.max(1,nameY-heroY-8)end
 self.minimumHeight=self:minimumHeightForWidth(w,h)
 self.center,self.bandTop,self.bandHeight=Vector2.new(heroX+heroW*.5,heroY+heroH*.5),heroY,heroH
 place(self.heroHost,heroX,heroY,heroW,heroH);self:fitHero(heroW,heroH,h);self.heroPixels=math.min(h*.55,heroH*.85)
 local r,c=self.heroPixels,self.center
 self.discoveryArt:layout(heroX,heroY,heroW,heroH,c,r)
 if self.anticipation then place(self.anticipation,textX,math.max(0,h-40),textW,30)end
 self:paint()
end

function Cinematic:buildScene()
 if self.nativeDisplay then
  local epoch=self.epoch
  -- v2: the clock is per tier (HatchRarityCue.timing); a Rare item runs the jackpot.
  self.duration=self.timing.duration
  self.nativeEndAt=if self.reducedIntro then RarityCue.timing(self.tier,self.kind,true).duration else self.duration
  local create=self.displaySceneFactory or require(script.Parent.HatchDisplayScene).new
  self.nativeScene=create(self.frame,{pet=self.pet,result=self.result,kind=self.kind,shell=self.shellType,
   appearance=self.appearance,resultBuilder=self.itemBuilder,reduced=self:reduced(),onReady=function(ok)
    task.defer(function()
     if self.destroyed or self.epoch~=epoch or not self.nativeScene then return end
     self.nativePrepared=true;self.nativeFailed=not ok;self:refreshOwner()
    end)
   end})
  self.renderMode="NativeSharedScene";self.minimumHeight=1;self:handoff(not self.active);return
 end
 self.pet=Pets.byId[self.result.petId]or Pets.byId.pip
 self.stage=Art.frame(self.frame,"HatchStage","inset",UDim2.fromScale(0,0),UDim2.fromScale(1,1),43);self.stage.BackgroundTransparency=1
 self.discoveryArt=CompanionArt.new(self.stage,self.result.rare==true,self.recipeId)
 self.halo,self.haloStroke,self.cradle=self.discoveryArt.disc,self.discoveryArt.discStroke,self.discoveryArt.cradle
 self.shell,self.shellScale,self.crack=self.discoveryArt.shell,self.discoveryArt.shellScale,self.discoveryArt.crack
 self.resultRoot=Art.frame(self.frame,"Result","inset",UDim2.fromScale(0,0),UDim2.fromScale(1,1),49);self.resultRoot.BackgroundTransparency=1
 self.heroHost=frame(self.resultRoot,"Hero","inset",49);self.heroHost.BackgroundTransparency=1;self.heroScale=Instance.new("UIScale");self.heroScale.Parent=self.heroHost
 local rare=self.result.rare==true
 local tag=if self.kind~="companion"then "SAVED FOR YOUR GARDEN"elseif self.result.duplicate then(if rare then "ALREADY OWNED"else "ALREADY OWNED")elseif rare then "RARE DISCOVERY"else "A NEW LITTLE WONDER"
 self.tag=label(self.resultRoot,"Rarity",tag,"Supporting",if rare then "reward"else "text");self.heading=label(self.resultRoot,"PetName",self.displayName or self.pet.name,"Heading","text");self.heading.AutoLocalize=false -- the pet's name stays as named
 local detail=if self.kind~="companion"then "Choose Store or Use now"elseif self.result.duplicate then (if (self.result.refund or 0)>0 then "Already owned · "..self.result.refund.." Stars back" else "Already owned")elseif self.result.starter and self.result.starterGoal then self.result.starterGoal else "A new friend for Sprout Hollow"
 self.caption=label(self.resultRoot,"CollectionStatus",detail,"Supporting","muted");self:createHero();self:layout()
 self.anticipation=label(self.stage,"Anticipation","Something is stirring…","Body","muted")
 place(self.anticipation,12,math.max(0,self.layoutHeight-40),self.layoutWidth-24,30)
 self.beats={{.46,"merge_bubble",1,.22},{self.splitAt,"hatch",1.02,.52},{self.splitAt+.25,if self.kind=="companion"then self.pet.cue else "hatch_rise",1,.30}}
 for i,node in ipairs(self.bits)do
  local index=i
  Art.bind(node,{BackgroundColor3=function()
   if index<=12 then return ({Color3.fromHex("#6CFFF1"),Color3.fromHex("#FFE860"),Color3.fromHex("#386BE2")})[(index-1)%3+1]end
   if index>=13 and index<=16 then return Color3.fromHex("#FFF0CD")end
   if index>=17 and index<=20 then
    if index%2==1 then return Art.Amber end
    return if(self.pet.family or self.pet.id)=="orbit"then self.pet.color else self.pet.accent or self.pet.color
   end
   return if self.result and self.result.rare and(index%3==0 or(index>=17 and index<=20))then Art.Amber elseif index%2==0 then self.pet.color else Art.paletteColor("accent")
  end})
 end
end
function Cinematic:publishDiagnostics(phase)
 if not self.frame or not self.frame.Parent then return end
 local stats=self:getStats()
 local data={QAStage=phase,QAAge=self.age or 0,QABuilding=self.building==true,QAPresented=self.presented==true,QAActive=self.active==true,
  QAClock=self.connection~=nil,QAOwned=stats.owned,QACallbackOwned=stats.ownsCallback,QAWindowActive=self.windowActive==true,QACoreMenu=stats.coreMenu,
  QATextCapture=stats.textCapture,QAAudioActive=stats.audioDeviceActive,QAResultId=stats.resultId or "",QARenderMode=self.renderMode or "",
  QAResultVisible=self.resultRoot and self.resultRoot.Visible or false,QAShellVisible=self.shell and self.shell.Visible or false,QAHiddenAncestor=stats.hiddenAncestor or ""}
 for name,value in pairs(data)do if self.frame:GetAttribute(name)~=value then self.frame:SetAttribute(name,value)end end
 for name,value in pairs(stats.ownerState or {})do if type(value)=="boolean"or type(value)=="number"or type(value)=="string"then
  if self.frame:GetAttribute("QAOwner_"..name)~=value then self.frame:SetAttribute("QAOwner_"..name,value)end
 end end
end
function Cinematic:paint()
 if self.nativeScene then
  local sample=DisplayPose.sample(self.age,self.kind,self:reduced(),self.tier,self.timing and self.timing.streak);self.presentationSample=sample
  self.nativeScene:render(sample)
  if self.borrowedStage then self.borrowedStage:updateExternal(self.age,sample)end
  if self.skipButton then self.skipButton.Visible=sample.inputLocked and not self.borrowedStage;self.skipButton.Active=sample.inputLocked end
  if self.audio and self.audio.setDisplayDuck then self.audio:setDisplayDuck(self.audioOwner,sample.duck and self.active==true)end
  return
 end
 if not self.stage then return end
 local rare=self.result.rare==true;local split=self.splitAt or(if rare then .95 else .75)
 local heroAt=split+Cinematic.HeroDelay;local revealed=not self.active or self.age>=heroAt;local opened=not self.active or self.age>=split
 self.resultRoot.Visible=revealed;self.shell.Visible=not opened;self.crack.Visible=self.age>=.20 and not opened
 if self.anticipation then
  self.anticipation.Visible=not opened
  local value=if rare and self.age>1.15 then "A rare glow…"elseif self.age>.6 then "A little more…"else "Something is stirring…"
  if self.anticipation.Text~=value then self.anticipation.Text=value end
 end
 local t=self.age
 self.shell.Rotation=if not self.active or t<.20 or t>=.60 then 0 elseif t<.38 then -6*(t-.20)/.18 elseif t<.49 then -6+10*(t-.38)/.11 else 4*(1-(t-.49)/.11)
 self.shellScale.Scale=if not self.active or t>=.20 then 1 elseif t<.12 then .90+.14*(1-(1-t/.12)^3)else 1.04-.04*(1-(1-(t-.12)/.08)^3)
 self.heroScale.Scale=if self.active and revealed then (if t<heroAt+.35 then .82+.215*(1-(1-math.clamp((t-heroAt)/.35,0,1))^3)else 1.035-.035*math.clamp((t-heroAt-.35)/.40,0,1))else 1
 local quiet=self:reduced()or not self:owned();self.halo.Rotation=0
 self.haloStroke.Transparency=if not revealed then .62-math.max(0,math.sin(self.age*12))*.15 elseif rare then .42 else .65
 self.discoveryArt:split(self.age-split,self.active and opened and self.age-split<.31 and not quiet)
 self:paintBits(revealed,quiet);self:publishDiagnostics("paint")
end
-- Every role has an authored trajectory; all reuse the same24 passive slots.
function Cinematic:burstBit(index,age,rare)
 local r=self.heroPixels;local theta,x,y,w,h,rotation
 local plate=index>=13 and index<=16
 local ray=rare and index>=17 and index<=20
 local delay=if ray or index>=21 then .13 else 0
 if age<delay then return 0,0,1,1,0,1,false end
 local t=math.clamp((age-delay)/(.75-delay),0,1);local eased=1-(1-t)^3
 local alpha=if t<.67 then .10 else .10+.90*(t-.67)/.33
 local center=self.outlineCenter or self.center
 if plate then
  local slot=index-13;local side=if slot%2==0 then -1 else 1;local vertical=if slot<2 then -1 else 1
  x=self.center.X+side*r*(.29+.56*eased)
  y=self.center.Y+vertical*r*(.12+.40*eased)-math.sin(t*math.pi)*r*.18
  w,h=if slot<2 then r*.18 else r*.23,if slot<2 then r*.25 else r*.12
  rotation=side*(12+eased*112)+vertical*8
 elseif ray then
  theta=math.rad(35+(index-17)*90)
  local rx=(self.outlineHalfWidth or r*.4)*1.20;local ry=(self.outlineHalfHeight or r*.5)*1.12
  local radial=.88+.34*eased
  x,y=center.X+math.cos(theta)*rx*radial,center.Y+math.sin(theta)*ry*radial
  w,h=4,r*(.15+.17*eased);rotation=math.deg(theta)-90
 else
  theta=if index<=12 then index/12*math.pi*2 else math.rad(45+(index-21)*90)
  local rx=math.min(self.heroHost.Size.X.Offset*.44,r*.86);local ry=math.min(self.bandHeight*.43,r*.62)
  x,y=center.X+math.cos(theta)*rx*eased,center.Y+math.sin(theta)*ry*eased
  w,h=if index%3==0 then 5 else 3,if index%3==0 then 9 else 5;rotation=math.deg(theta)+eased*60
 end
 return x,y,w,h,rotation,alpha,true
end
function Cinematic:paintBits(revealed,quiet)
 local rare=self.result.rare==true;local split=self.splitAt or(if rare then .95 else .75)
 local count=if rare then 8 else 6;local burstAge=self.age-split;local burst=burstAge>=0 and burstAge<.75 and self.active
 self.liveBits=0
 if self.active and self.age>=split and self.age<split+Cinematic.HeroDelay then for _,node in ipairs(self.bits)do node.Visible=false end;return end
 for i,node in ipairs(self.bits)do
  local show=self.active and not quiet and self.bandHeight>=20 and((burst and(i<=12 or(rare and i>=17)))or(revealed and i<=count)or(not revealed and i<=4))
  local x,y,w,h,rotation,alpha
  if show and burst then x,y,w,h,rotation,alpha,show=self:burstBit(i,burstAge,rare)
  elseif show then
   local theta=i*math.pi*2/count+self.age*.62+(i%3)*.18
   local rx=math.min(self.heroHost.Size.X.Offset*.42,self.heroPixels*.75);local ry=math.min(self.bandHeight*.40,self.heroPixels*.52)
   if not revealed then local pull=1-math.clamp(self.age/.45,0,1)*.35;rx*=pull;ry*=pull end
   x,y=self.center.X+math.cos(theta)*rx,self.center.Y+math.sin(theta)*ry
   w,h=if i%3==0 then 5 else 3,if i%3==0 then 9 else 5
   rotation,alpha=math.deg(theta)+self.age*12,.26+(math.sin(self.age*1.8+i)+1)*.16
  end
  node.Visible=show
  if show then
   self.liveBits+=1
   local angle=math.rad(rotation);local ex=(math.abs(math.cos(angle))*w+math.abs(math.sin(angle))*h)*.5
   local ey=(math.abs(math.sin(angle))*w+math.abs(math.cos(angle))*h)*.5
   local left,right=self.heroHost.Position.X.Offset+ex+2,self.heroHost.Position.X.Offset+self.heroHost.Size.X.Offset-ex-2
   local top,bottom=self.bandTop+ey+2,self.bandTop+self.bandHeight-ey-2
   x,y=math.clamp(x,left,math.max(left,right)),math.clamp(y,top,math.max(top,bottom))
   node.Position=UDim2.fromOffset(x,y);node.Size=UDim2.fromOffset(w,h);node.Rotation=rotation;node.BackgroundTransparency=alpha;self.writes+=4
  end
 end
end

function Cinematic:finishStatic()
 if self.crackFx then self.crackFx:reset()end
 if self.nativeScene then
  self.active=false;self:disconnectClock();self.age=if self:reduced()then RarityCue.timing(self.tier,self.kind,true).duration else self.duration
  self:stopAudio();self:paint();self:complete();return
 end
 if not self.resultRoot then return end
 self.active=false;self:disconnectClock();self.age=math.max(self.age,self.duration or 0);self:stopAudio()
 if self.heroVisual then self.heroVisual.reducedEffects=self:reduced();rest(self.heroVisual,self.pet)end
 local epoch=self.epoch;self:handoff(true);if self.epoch~=epoch then return end
 self:paint();self.quietPainted=not self:owned()or self:reduced();self:complete()
end
function Cinematic:refreshOwner()
 if self.nativeScene then
  if self.destroyed or not self.result or self.building then return end
  if not self:owned()then self:disconnectClock();self:stopAudio();if self.presented then self:finishStatic()end;return end
  if not self.nativeScene.ready then return end
  if not self.presented then
   self.presented=true;local callback=self.onPresented;self.onPresented=nil;if callback then callback()end
   if not self.result or not self.nativeScene then return end
   if self.receiptKey and not seen[self.receiptKey]then
    seen[self.receiptKey]=true;table.insert(seenOrder,self.receiptKey);if #seenOrder>64 then seen[table.remove(seenOrder,1)]=nil end
   end
   -- v2: the hatch body starts at timing.bodyAt (a Rare item's 0.74 s later, so its own pop
   -- lands on the jackpot burst) and never while a stage holds the clock for its lid.
   if self.active and not self:reduced()and not self.nativeFailed then
    self.bodyPending=true;self:playBody()
   end
  end
  if self.nativeFailed or(self:reduced()and not self.reducedIntro)or(self.reducedIntro and not self:reduced())or not self.active then
   if self:waitGate()then return end
   self:finishStatic();return
  end
  if not self.connection then
   local epoch=self.epoch;self.deviceEpoch=if self.audio then self.audio.deviceEpoch or 0 else 0
   self.connection=RunService.RenderStepped:Connect(function(dt)if self.epoch==epoch then self:step(dt)end end)
  end
  return
 end
 self:publishDiagnostics("refreshOwner")
 if self.destroyed or not self.result or self.building then return end
 if not self:owned()then
  self:disconnectClock();self:stopAudio();if self.presented and self.active then self:finishStatic()elseif self.resultRoot and not self.quietPainted then self:paint();self.quietPainted=true end;return
 end
 local epoch=self.epoch
 if not self.presented then
  self.presented=true;local callback=self.onPresented;self.onPresented=nil;if callback then callback()end
  if self.epoch~=epoch or not self.result then return end
  if self.receiptKey and not seen[self.receiptKey]then
   seen[self.receiptKey]=true;table.insert(seenOrder,self.receiptKey);if #seenOrder>64 then seen[table.remove(seenOrder,1)]=nil end
  end
  if self.active and not self:reduced()then self:cue("charge",.92,.18)end
 end
 if self:reduced()then
  self:disconnectClock()
  if self:waitGate()then return end
  if self.active or not self.quietPainted then self:finishStatic()end;return
 end
 self.quietPainted=nil
 if not self.active then self:disconnectClock();self:complete();return end
 if not self.connection then self.deviceEpoch=if self.audio then self.audio.deviceEpoch or 0 else 0;self.connection=RunService.RenderStepped:Connect(function(dt)if self.epoch==epoch then self:step(dt)end end)end
 self:publishDiagnostics("clockReady")
end
-- A host stage holding the clock (its toy lid is still closing, or it waits for the scene).
-- The egg corner's buy crank (EggMachineClient): Cinematic.gate(cinematic) holds the clock of the one reveal the buy
-- started until the egg lands in the machine's cup (at most 1 s after the press). Cinematic.onPlay(cinematic) tells it
-- which reveal that is. Both nil (live, the corner off): exactly as before.
Cinematic.gate=nil
Cinematic.onPlay=nil
Cinematic.onGateSkip=nil
-- Reduced Motion (the capsule shot, LOOK 1): the static card waits for the hold too, so it shows on the thud.
function Cinematic:waitGate()
 if not self:gated()then return false end
 local epoch=self.epoch
 task.delay(.05,function()if not self.destroyed and self.epoch==epoch then self:refreshOwner()end end)
 return true
end
function Cinematic:gated()
 local gate=Cinematic.gate
 if gate==nil then return false end
 local ok,held=pcall(gate,self)
 return ok and held==true
end
function Cinematic:held()return(self.clockHold~=nil and self.clockHold()==true)or self:gated()end
function Cinematic:playBody()
 if not self.bodyPending or self:held()or self.age<(self.timing and self.timing.bodyAt or 0)then return end
 self.bodyPending=false
 -- Round 3: the body bed is off (RarityCue.BodyGain 0) so the tier sting reads, as on the Stat Egg.
 if RarityCue.BodyGain>0 then self:cue("hatch_display_"..(if self.kind=="companion"then "bear"else self.kind),1,RarityCue.BodyGain)end
end
function Cinematic:step(dt)
 if self.nativeScene then
  if not self.active then self:disconnectClock();return end
  if not self:owned()or(self:reduced()and not self.reducedIntro)or(self.reducedIntro and not self:reduced())then self:refreshOwner();return end
  -- Round 3 (Spencer: "once a Customization Egg hatch played no sound"): one long frame (a
  -- phone loading the reveal's meshes) used to end the hatch at once and stop its sounds; now a
  -- hitch under 2 s counts as 0.1 s and the hatch plays on. A device change or a longer gap
  -- (the app was away) still settles it.
  if dt>2 or(self.audio and self.deviceEpoch~=(self.audio.deviceEpoch or 0))then self:finishStatic();return end
  if dt>.25 then dt=.1 end
  if self.crackFx and self.crackRitual then
   local ritual=self.crackRitual
   local waiting=self.active and ritual:waiting()
   self.crackWaited=if waiting then(self.crackWaited or 0)+dt else 0
   local spot=self.promptSpot and self.promptSpot()
   self.crackFx:place(self:crackLayer(),spot,spot and spot.phone)
   -- a beat that released itself (untouched) still draws its crack
   for index=1,ritual.index-1 do if ritual.released[index]then self.crackFx:beat(index,nil)end end
   self.crackFx:setText(self.inputKind and self.inputKind()or"Mouse")
   -- the ghost hand only at the first stop, before any tap
   self.crackFx:step(dt,waiting,self.crackWaited,if ritual.index>1 then math.max(1,ritual.taps)else ritual.taps,self:reduced())
   -- the drawn cracks go with the pop
   local stops=ritual.stops
   if ritual:done()and self.age>=stops[#stops]+.18 then self.crackFx:clearCracks()end
  end
  if self:held()then self:paint();return end
  -- The First Hatch: the clock stops exactly at the next crack, never one frame past it (its sound waits for the tap).
  if self.crackHold and self.crackRitual then dt=self.crackRitual:cap(self.age,math.max(0,dt))end
  self.age+=math.max(0,dt);self.sampleAge=(self.sampleAge or 0)+dt
  -- v2 (R1.3 "one clock"): every frame is sampled, so the jackpot's fast beats never stair-step.
  self.sampleAge=0;self:paint()
  self:playBody()
  local sample=self.presentationSample
  if self.rarityState then
   local liveCue=self.active and self.freshReveal and self.presented and(not self:reduced()or self.reducedIntro==true)and not self.nativeFailed
   -- Every note due this frame (the Rare burst is a shimmer and a fanfare together).
   for _,event in ipairs(self.rarityState:due(self.age,sample and sample.receiptReady==true,liveCue))do
    if self.audio and self:owned()then
     self.audio:play(event.cue or RarityCue.Cue,event.speed,event.gain,self.accentOwner)
     Asmr.fire(event) -- the ASMR hatch's buzz, in the same frame as its sound (beta only: the event has none otherwise)
     if event.cue==(RarityCue.Sting[self.tier]or RarityCue.Sting.Common).cue then self.stingPlayed=true end
    end
   end
   if self.age>=self.timing.quiet and not self.accentStopped then
    self.accentStopped=true;if self.audio and self.audio.stopOwner then self.audio:stopOwner(self.accentOwner)end
   end
  end
  local epoch=self.epoch
  if sample and sample.receiptReady then self:complete();if self.epoch~=epoch then return end end
  if self.age>=(self.nativeEndAt or self.duration)then self:finishStatic()end
  return
 end
 if not self.active then self:disconnectClock();return end
 if not self.result or not self:owned()or self:reduced()then self:refreshOwner();return end
 if dt>.25 or(self.audio and self.deviceEpoch~=(self.audio.deviceEpoch or 0))then self.deviceEpoch=if self.audio then self.audio.deviceEpoch or 0 else 0;self:finishStatic();return end
 local before=self.age;self.age+=math.max(0,dt);local epoch=self.epoch
 if self.active then
  local rare=self.result.rare==true;local split=self.splitAt or(if rare then .95 else .75)
  for _,beat in ipairs(self.beats)do
   if before<beat[1]and self.age>=beat[1]then self:cue(beat[2],beat[3],beat[4]);if self.epoch~=epoch then return end;if beat[1]==split and self.heroVisual then self.heroVisual:greet()end
    if beat[1]==split then self:handoff(false);if self.epoch~=epoch then return end end
   end
  end
  if self.age>=self.duration then self:finishStatic();if self.epoch~=epoch then return end end
 end
 self.sampleAge=(self.sampleAge or 0)+dt
 if self.sampleAge>=1/30 then local elapsed=self.sampleAge;self.sampleAge=0
  if self.heroVisual and(not self.active or self.resultRoot.Visible)then self.heroVisual.reducedEffects=false;self.heroVisual:update(elapsed)end
  self:paint()
 end
end
function Cinematic:play(result,onComplete,options)
 if self.destroyed then return end
 self:cancel();options=options or {}
 if visibleOwner and visibleOwner~=self then visibleOwner:finishStatic()end;visibleOwner=self
 self.kind=options.kind or "companion";self.shellType=options.shell;self.recipeId=options.recipeId or "meadow";self.displayName=options.displayName;self.itemBuilder=options.resultBuilder;self.hideLabels=options.hideLabels==true
 self.nativeDisplay=options.nativeDisplay==true
 self.displaySceneFactory=options.sceneFactory
 self.receiptKey=self.kind..":"..tostring(result.id);self.appearance=options.appearance;self.building=true;self.result=result;self.pet=Pets.byId[result.petId]or Pets.byId.pip
 self.splitAt=if result.rare then .95 else .75;self.duration=if result.rare then 1.70 else 1.50;self.age=0;self.sampleAge=0;self.onComplete=onComplete;self.onPresented=options.onPresented;self.audioOwner={}
 self.freshReveal=not options.skipIntro and not seen[self.receiptKey]
 self.accentOwner={};self.accentStopped=nil;self.stingPlayed=nil
 self.nativeDisplay=options.nativeDisplay==true
 self.reducedIntro=self.nativeDisplay and self.freshReveal and self:reduced()
 self.tier=RarityCue.tier(self.kind,result);self.bodyPending=false
 if Cinematic.onPlay then pcall(Cinematic.onPlay,self)end
 -- Beta 61 row 6: a fresh hatch within 20 s of the last is a streak (its build-up plays at 0.8x; every timing read
 -- for it, the stage's and the sounds', agrees).
 if self.nativeDisplay and self.freshReveal then RarityCue.beginHatch(os.clock())end
 self.timing=RarityCue.timing(self.tier,self.kind,false)
 local T=RarityCue.timing(self.tier,self.kind,self.reducedIntro)
 -- The ASMR hatch (HatchAsmr, beta only): its cracks, creak, pop and flakes ride the tier line's clock.
 local asmr=if self.nativeDisplay and self.freshReveal then Asmr.layer(self.kind,result,self.reducedIntro)else nil
 self.asmrOn=asmr~=nil
 self.rarityState=if self.nativeDisplay then RarityCue.new(self.kind,result,T.ready,self.reducedIntro,asmr)else nil
 -- The First Hatch (Onboard "crack", options.crack from EggHatchView for the Bear's starter receipt): the clock holds
 -- before each crack beat until a tap (or CrackRitual.Auto); the beat's sound and buzz then play off this clock as before.
 if self.crackHold then self.clockHold=nil;self.crackHold=nil end
 self.crackRitual=nil;self.crackWaited=0
 if self.crackFx then self.crackFx:reset()end
 if options.crack==true and asmr and not self.reducedIntro then
  local ritual=CrackRitual.new(CrackRitual.stopsFrom(asmr))
  if ritual then
   self.crackRitual,self.crackHold=ritual,true
   self.clockHold=function()return self.active and self.crackRitual==ritual and ritual:hold(self.age)end
  end
 end
 if self.reducedIntro then self.timing=T end
 self.frame:SetAttribute("HatchPresentationTier",if self.rarityState then self.rarityState.tier else "Neutral")
 self.active=self.freshReveal and(not self:reduced()or self.reducedIntro);self.startedAt=os.clock();self.frame.Visible=true;self:buildScene();self.building=false
 -- Code review of 071d8a6 (Reduced Motion, a seen reveal): with the capsule shot's hold on, the static card waits for
 -- the hold (the thud) before it paints, then goes on exactly as below.
 if not self.active and self:gated()then
  local epoch=self.epoch
  local function later()
   if self.destroyed or self.epoch~=epoch then return end
   if self:gated()then task.delay(.05,later);return end
   self.age=self.duration;self:paint();self:handoff(true);if self.epoch~=epoch then return end
   self:refreshOwner();if self.epoch==epoch and not self.active then self:complete()end
  end
  task.delay(.05,later)
  return
 end
 if not self.active then self.age=self.duration;self:paint();local epoch=self.epoch;self:handoff(true);if self.epoch~=epoch then return end end
 local epoch=self.epoch;self:refreshOwner();if self.epoch==epoch and not self.active then self:complete()end
end
-- The First Hatch: a tap during the ritual cracks the egg (releases the next beat); it never skips the reveal.
-- RevealStage asks this first (options.tapFirst) so a press on the full-screen stage cracks instead of settling.
function Cinematic:crackTap(position)
 local ritual=self.crackRitual
 if not(ritual and self.active and not ritual:done()and self:owned())then return false end
 local index,before=ritual.index,ritual.taps
 local taken=ritual:tap()
 -- a tap that released a beat: the ring and flakes where it landed, the crack across the egg
 if ritual.taps>before and self.crackFx then
  local spot=self.promptSpot and self.promptSpot()
  self.crackFx:place(self:crackLayer(),spot,spot and spot.phone)
  self.crackFx:beat(index,position or(spot and spot.egg),self:reduced())
 end
 return taken
end
-- Where the crack ritual draws: the full-screen stage when it is up (it covers this frame), else this frame.
function Cinematic:crackLayer()
 local layer=self.promptLayer and self.promptLayer()
 return if layer and layer.Visible then layer else self.frame
end
function Cinematic:skip()
 if self:crackTap()then return true end
 -- The crank beat cannot be skipped (it is under a second); finishStatic would ignore the hold. The capsule shot
 -- (EggMachineClient) jumps to its landing instead, when its own rule allows (Cinematic.onGateSkip).
 if self:gated()then
  if Cinematic.onGateSkip then pcall(Cinematic.onGateSkip,self)end
  return false
 end
 if self.nativeScene and self.presentationSample and self.presentationSample.receiptReady then
  -- beta 49 note 3: a wearable still landing on the pet (HueItemReveal's skipUntil) may be skipped past the receipt beat
  local ok,untilAge=pcall(function()return self.skipUntil and self.skipUntil()end)
  if not(ok and type(untilAge)=="number"and(self.age or 0)<untilAge)then return false end
 end
 -- v2 (2.2): the first hatch of each egg type plays in full; the host says (canSkip).
 if self.canSkip and not self.canSkip()then return false end
 if not self.active or not self:owned()then return false end
 -- Round 3: a skip before the burst still rings the tier's sting once (with the body bed off a
 -- skipped hatch was silent).
 local ring=self.nativeScene~=nil and self.rarityState~=nil and not self.stingPlayed and self.freshReveal and not self:reduced()
 self:finishStatic()
 if ring and self.audio then
  local sting=RarityCue.Sting[self.tier]or RarityCue.Sting.Common
  self.stingPlayed=true;self.audio:play(sting.cue,1,sting.gain,self.accentOwner)
  if self.asmrOn then Asmr.fire({haptic="skip"})end
 end
 return true
end
function Cinematic:skipInputBegan(input)
 -- A decorative tail must never arm the global drain after the receipt opens.
 if not self.active or not self:owned()or not self:getPresentationState().inputLocked then return false end
 self.skipInput=input;drainInput=input
 if self:skip()then return true end
 if drainInput==input then drainInput=nil end;if self.skipInput==input then self.skipInput=nil end
 return false
end
function Cinematic:releaseSkipInput(input)
 if self.skipInput==input then self.skipInput=nil end
 if drainInput==input then task.delay(.05,function()if drainInput==input then drainInput=nil end end)end
end
function Cinematic:getPresentationState()
 if self.nativeScene then
  local sample=self.presentationSample or DisplayPose.sample(self.age,self.kind,self:reduced(),self.tier,self.timing and self.timing.streak)
  return {inputLocked=sample.inputLocked,receiptReady=sample.receiptReady,decorativeActive=sample.decorativeActive and self.active==true,age=self.age,resultId=self.result and self.result.id}
 end
 return {inputLocked=self.active==true,receiptReady=self.result~=nil and not self.active,decorativeActive=self.active==true,age=self.age,resultId=self.result and self.result.id}
end
function Cinematic:getItemGraphic()return if self.nativeScene then self.nativeScene:getItemGraphic()else self.heroGraphic end
function Cinematic:consumeSkipInput()return drainInput~=nil end
function Cinematic:setAppearance(appearance)
 self.appearance=appearance
 if self.nativeScene and self.nativeScene.setAppearance then self.nativeScene:setAppearance(appearance)end
 if self.heroVisual and self.heroVisual.applyAppearance then self.heroVisual:applyAppearance(appearance)end
 if self.portrait then Portrait.apply(self.portrait,appearance)end
end
function Cinematic:getStats()
 local hidden;local node=self.frame
 while node do
  if node:IsA("GuiObject")and not node.Visible or node:IsA("ScreenGui")and not node.Enabled then hidden=node:GetFullName();break end
  node=node.Parent
 end
 local ownsCallback=not self.owns or self.owns()
 local ownerState=if self.ownerState then self.ownerState()else nil
 return{allocatedBits=#self.bits,liveBits=self.liveBits or 0,clock=self.connection~=nil,active=self.active,age=self.age,epoch=self.epoch,renderMode=self.renderMode,heroFraction=self.heroFraction,fitLimited=self.fitLimited,fitReason=self.fitReason,sweptPoints=if self.sweptPoints then #self.sweptPoints else 0,writes=self.writes,heroPreparationMs=self.heroPreparationMs,
  resultId=self.result and self.result.id,building=self.building==true,presented=self.presented==true,owned=self:owned(),hiddenAncestor=hidden,windowActive=self.windowActive,coreMenu=GuiService.MenuIsOpen,textCapture=Input:GetFocusedTextBox()~=nil,ownsCallback=ownsCallback,audioDeviceActive=not self.audio or self.audio.deviceActive~=false,deviceEpoch=self.audio and self.audio.deviceEpoch,completionPending=self.onComplete~=nil,ownerState=ownerState}
end
-- Read-only QA getter: does not change visibility, ownership, time or receipts.
function Cinematic.inspect()
 local values={};for cinematic in pairs(live)do table.insert(values,cinematic:getStats())end;return values
end
return Cinematic
