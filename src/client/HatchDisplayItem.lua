-- Typed actual payload renderers. No ownership/receipt mutation or pet stand-in.
local Item={}
-- Pure: a shown pet's yaw for one pose sample: a still pet (worn item, new colour) at the 3/4 yaw or its pose's own
-- (Angel Wings); the finish Bear turns with the item's toyYaw as before.
function Item.petYaw(sample,pose,still)
 local own=if type(pose)=="table"and type(pose.yaw)=="number"then pose.yaw else nil
 if still then return own or Item.StillYaw end
 return((type(sample)=="table"and sample.toyYaw)or 0)+(own or 0)
end
local function sphere(part)
 local mesh=part:FindFirstChildOfClass("SpecialMesh")
 return mesh and mesh.MeshType==Enum.MeshType.Sphere
end
function Item.lowest(part)
 local cf,half=part.CFrame,part.Size*.5
 if sphere(part)then
  local r,u,l=cf.RightVector,cf.UpVector,cf.LookVector
  local radius=math.sqrt((r.Y*half.X)^2+(u.Y*half.Y)^2+(l.Y*half.Z)^2)
  return cf.Position-(r*(half.X*half.X*r.Y)+u*(half.Y*half.Y*u.Y)+l*(half.Z*half.Z*l.Y))/math.max(1e-8,radius)
 end
 local low
 for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do
  local p=cf:PointToWorldSpace(half*Vector3.new(x,y,z));if not low or p.Y<low.Y then low=p end
 end end end
 return low
end
function Item.surfacePoints(part,padding)
 local points={};local half=part.Size*.5+Vector3.one*(padding or 0)
 if sphere(part)then
  for j=0,8 do local a=math.pi*j/8
   for k=0,15 do local b=math.pi*2*k/16
    table.insert(points,part.CFrame:PointToWorldSpace(half*Vector3.new(math.sin(a)*math.cos(b),math.cos(a),math.sin(a)*math.sin(b))))
   end
  end
 else
  for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do table.insert(points,part.CFrame:PointToWorldSpace(half*Vector3.new(x,y,z)))end end end
 end
 return points
end
-- QA R2 (2026-11-15): a finish is shown worn, on a Bear in the garden's own renderer (the
-- starter every player owns), instead of a sample sphere on a slate tile. It is a display
-- model only: `result` is never read for ownership and no pet is awarded.
local posedPet
local function finishBear(world,result,height)
 local Shared=game:GetService("ReplicatedStorage").Shared
 local Pets=require(Shared.PetCatalog)
 if not Pets.byId.pip or not require(Shared.MaterialCatalog).known(result.finishId)then return nil end
 return posedPet(world,Pets.byId.pip,{finish=result.finishId},height)
end
-- The daily rack (ROTATION-BRIEF 3): an Outfit Egg item is shown worn, on the pet it was hatched for, in its look with
-- the item on (result.wearAppearance, RackShop.wearing). A display model only, like the finish's Bear.
-- Angel Wings (ROTATION-2-BRIEF 3, lane E): worn, the pet turns 35 degrees and sits 15% smaller so the wings read from
-- the front (AngelWings.previewPose; the cards get the same pose from CardPreviewCache).
-- Beta 49 note 3 (Spencer: "it needs to show the outfit item won from the egg first, by itself, and then put it on the
-- pet; only that outfit item won on the base mesh of the pet"): the pet is built in its base look wearing only the item
-- (RackShop.wearing), and its own item pieces are the item shown alone. WearReveal holds the clock: first the item by
-- itself (every other piece hidden), centred over the pet's box and scaled to fill it, slowly turning; then it flies and
-- shrinks onto its slot while the pet fades in; it lands with a pop (sparks from it: HatchDisplayScene's UISparks via
-- self:sparkAt(); the soft pop: GiftStage hears self.pops). The stage's words wait for it (GiftStage's textDelay). A skip
-- jumps the clock to the end: the pet wearing it. Reduced Motion: no turn, fly or pop; the item alone, then a short
-- cross-fade to the pet wearing it.
local WearReveal=require(script.Parent.WearReveal)
local function wearPet(world,result,height)
 local Pets=require(game:GetService("ReplicatedStorage").Shared.PetCatalog)
 local pet=Pets.byId[result.wearPet or "pip"]or Pets.byId.pip
 if not pet or type(result.wearAppearance)~="table"then return nil end
 local ok,pose=pcall(function()return require(script.Parent.AngelWings).previewPose(result.wearAppearance)end)
 return posedPet(world,pet,result.wearAppearance,height,if ok then pose else nil,result.wearableId,true)
end
-- Beta (58) (reveal-beanie: the onboarding Pom Beanie's pet stood with its back to us): a pet shown wearing a new item or
-- colour (`still`) faces the camera at the cards' 3/4 yaw (CardPreviewCache.Yaw; Angel Wings: their own pose) and never
-- turns. The stage's slow spin (HatchItemStage:paintSpin orbits the hero camera at 42 degrees a second once the name is
-- out) had walked round to its back within five seconds; the item flight's toyYaw added 18 degrees more.
-- Beta 61 row 7: it still starts (and mostly stays) at that yaw; the stage's reveal loop (RevealMotion.yaw: a 4 s front
-- hold with a +-10 degree sway, then one eased turn) orbits the camera round it.
Item.StillYaw=-.35
Item.IdleScale=.72 -- the size RevealMotion's bounce depth is written for (DashPose.StudScale's)
function posedPet(world,pet,appearance,height,pose,popItem,still)
 local ok,visual=pcall(require(script.Parent.PetFactory).new,world,Vector3.zero,pet,nil,appearance,{emissionEnabled=false})
 if not ok or not visual then return nil end
 visual.idleMotionFrozen=true;visual.expression="neutral";visual.greeting=2;visual.poseCadence=0
 local self={visual=visual,model=visual.model,mode="PetFinish",entries={},fit=1,extent=.74,turns=still~=true}
 local function body()
  local low,high=math.huge,-math.huge;table.clear(self.entries)
  for _,piece in ipairs(visual.pieces)do
   local part=piece.part
   if piece.role~="charm"and part.Parent and part.Transparency<.99 then
    table.insert(self.entries,{part=part})
    local cf,half=part.CFrame,part.Size*.5
    for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do
     local py=cf:PointToWorldSpace(half*Vector3.new(x,y,z)).Y;low=math.min(low,py);high=math.max(high,py)
    end end end
   end
  end
  return low,high
 end
 local function measure()
  visual.careBodyLower=0;visual.careSquash=0 -- the reveal idle (beta 61) never sizes the pet
  visual:setRevealPose({heroScale=1});visual.origin=Vector3.zero;visual.yaw=0;visual.poseDirty=true;visual:update(0)
  local low,high=body()
  if low<math.huge then self.fit=height*1.25/math.max(.01,high-low)/(if pose and type(pose.pull)=="number"and pose.pull>0 then pose.pull else 1)end
 end
 measure()
 visual.onRigChanged=function()
  if self.destroyed then return end
  measure();if self.onChanged then self.onChanged()end
 end
 -- Beta 61 row 7: the shown pet idles once its name is out (HatchItemStage's loop, RevealMotion.pet through
 -- HatchDisplayScene:setIdle): the bounce and its landing squash, the arrival's paw and head roll, the blinks. The eyes
 -- stay open (never the squint). nil: the old still pose.
 self.idles=true
 function self:pose(sample,idle)
  local reveal={heroScale=self.fit*sample.heroScale,stretch=0,eye=1,blink=1,headYaw=0,headRoll=0,handL=.16,handR=.24,ear=0,tail=0}
  local k=(visual.scale or Item.IdleScale)/Item.IdleScale
  if type(idle)=="table"then
   reveal.blink=idle.blink or 1;reveal.headRoll=idle.roll or 0;reveal.handR=.24+(idle.hand or 0)
   visual.careBodyLower=(idle.lower or 0)*k;visual.careSquash=idle.squash or 0
  else visual.careBodyLower=0;visual.careSquash=0 end
  visual:setRevealPose(reveal);visual.yaw=Item.petYaw(sample,pose,still);visual.origin=Vector3.zero;visual.greeting=2;visual.poseDirty=true;visual:update(0)
  local low=body()
  local lift=.0021+(sample.hop or 0)*height;local forward=(sample.forward or 0)*height
  if low<math.huge then visual.origin=Vector3.new(0,lift-low,forward);visual.poseDirty=true;visual:update(0);body()end
  self.minimum=lift;self.contact=Vector3.new(0,lift,forward)
  if popItem then self:popOn(sample)end
 end
 -- The item's solo pose, flight and pop (beta 49 note 3). Runs after the pet's own update: the item's pieces are moved
 -- about their middle (solo, flight) or their lowest middle point (the pop), the others faded; every touched piece's
 -- cache is cleared so the next update draws it whole again.
 function self:popOn(sample)
  local reduced=sample.reduced==true or game:GetService("GuiService").ReducedMotionEnabled
  local shift=0
  if not reduced then pcall(function()
   local Rarity=require(script.Parent.HatchRarityCue)
   shift=Rarity.timing(sample.tier or "Neutral","hue",false,sample.streak).burst-Rarity.Base.burst
  end)end
  local p=WearReveal.phase(sample.age,shift,reduced)
  -- the landing counts once on the live clock (HatchDisplayScene:measureEnvelope's test poses set self.measuring)
  if not self.measuring then
   if p.phase=="pop"and self.wearPhase~="pop"and not reduced then self.pops=(self.pops or 0)+1 end
   self.wearPhase=p.phase
  end
  self.popScale=p.scale;self.sparkPoint=nil
  if p.alone<=0 and p.scale==1 and p.pet>=1 and p.item>=1 then return end
  local items,others={},{}
  for _,piece in ipairs(visual.pieces)do
   local part=piece.part
   if part and part.Parent then
    if piece.item==popItem and piece.role~="feature"then table.insert(items,piece)else table.insert(others,piece)end
   end
  end
  if #items==0 then return end
  local function bounds(list)
   local lo,hi=Vector3.one*math.huge,-Vector3.one*math.huge
   for _,piece in ipairs(list)do
    local part=piece.part
    if piece.role~="charm"and part.Transparency<.99 then
     local cf,half=part.CFrame,part.Size*.5
     for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do local q=cf:PointToWorldSpace(half*Vector3.new(x,y,z));lo=lo:Min(q);hi=hi:Max(q)end end end
    end
   end
   return lo,hi
  end
  local ilo,ihi=bounds(items)
  if ilo.X==math.huge then return end
  local center=(ilo+ihi)*.5
  local anchor=Vector3.new(center.X,ilo.Y,center.Z)
  if p.alone>0 then
   local plo,phi=bounds(others)
   local target,grow=center,1
   if plo.X<math.huge then target=(plo+phi)*.5;grow=WearReveal.soloScale(ihi-ilo,phi-plo)end
   local k=1+(grow-1)*p.alone
   local at=center:Lerp(target,p.alone)
   local turn=CFrame.Angles(0,p.turn,0)
   for _,piece in ipairs(items)do
    local part=piece.part;local cf=part.CFrame
    part.Size=part.Size*k
    part.CFrame=CFrame.new(at+turn:VectorToWorldSpace((cf.Position-center)*k))*turn.Rotation*cf.Rotation
   end
   if p.phase=="alone"and not reduced then self.sparkPoint=at end
  elseif p.scale~=1 then
   for _,piece in ipairs(items)do
    local part=piece.part;local cf=part.CFrame
    part.Size=part.Size*p.scale
    part.CFrame=CFrame.new(anchor+(cf.Position-anchor)*p.scale)*cf.Rotation
   end
   self.sparkPoint=anchor
  end
  local function fade(list,alpha)
   if alpha>=1 then return end
   for _,piece in ipairs(list)do
    local part=piece.part
    part.Transparency=if alpha<=.001 then 1 else 1-(1-part.Transparency)*alpha
   end
  end
  fade(items,p.item);fade(others,p.pet)
  for _,piece in ipairs(items)do piece.lastSize,piece.lastFrame,piece.lastTransparency=nil,nil,nil end
  if p.pet<1 then for _,piece in ipairs(others)do piece.lastTransparency=nil end end
 end
 if popItem then function self:sparkAt()return self.sparkPoint end end
 function self:destroy()
  if self.destroyed then return end;self.destroyed=true
  pcall(function()visual:setRevealPose(nil);visual:destroy()end)
 end
 return self
end
-- Beta 46 note 9 (Spencer: "show what we got, even if its just stars, every time"): the napping egg's Stars and its
-- Nest Charm have no 3D model, so they are flat art on the stage's item layer (GiftStage passes Item.nestArt as the
-- builder). Stars: a gold sunburst that turns slowly, a big gold star and the count over it ("+15"). The charm: a soft
-- glow, the lilac napping egg and a gold sparkle. result.starsAmount / result.nestCharm (GiftStage.result's nest records).
Item.StarsGold=Color3.fromHex("#FFC14D");Item.StarsDeep=Color3.fromHex("#8A4B12");Item.Lilac=Color3.fromHex("#C9B4FF")
Item.Burst=table.freeze({image="rbxassetid://80540254791233",offset=Vector2.new(0,0),size=Vector2.new(512,512),spin=18})
function Item.nestFlat(result)return type(result)=="table"and(result.starsAmount~=nil or result.nestCharm~=nil)end
-- Pure: the count's words on the Stars art ("+15"); nil for junk.
function Item.starsText(amount)
 if type(amount)~="number"or amount~=amount or amount<1 or amount%1~=0 or amount==math.huge then return nil end
 return "+"..tostring(amount)
end
-- Spencer 2026-12-03 ("the stars is just this really shitty texture and rotating stripes texture in the preview"):
-- Fable's STARS-REVEAL.md (artifacts/qa-2026-12-03-beta77): the egg was full of Stars. Real 3D StarTokens in one
-- viewport: a hero Star pops up, min(amount, 9) small ones arc out and land in a pile on the grass, the "+N" chip counts
-- up as each lands, then the hero turns once with sparkles and the total chime. No sunburst, no rays.
-- Pure: how many small Stars (0 for junk).
function Item.starsCount(amount)
 if not Item.starsText(amount)then return 0 end
 return math.min(amount,9)
end
-- Pure: the chip's number once `landed` small Stars of `amount` have landed (the last one lands on exactly `amount`).
function Item.starsShown(amount,landed)
 local n=Item.starsCount(amount)
 if n==0 then return 0 end
 landed=math.clamp(math.floor(landed),0,n)
 if landed>=n then return amount end
 return math.floor(amount*landed/n)
end
-- Pure: the pile, the same for the same amount: {x, y, size, roll, yaw, at} in holder fractions, front row last.
function Item.starsLayout(amount)
 local n=Item.starsCount(amount)
 local out={}
 if n==0 then return out end
 local rng=Random.new(amount*7919+17)
 local back=math.ceil(n/2)
 for i=1,n do
  local front=i>back
  local k=if front then i-back else i
  local count=if front then n-back else back
  local x=.26+(.48*(k-.5)/math.max(1,count))+rng:NextNumber(-.03,.03)
  table.insert(out,{x=math.clamp(x,.26,.74),y=if front then .79+rng:NextNumber(-.01,.01)else .73+rng:NextNumber(-.01,.01),
   size=(if front then .135 else .115)+rng:NextNumber(-.005,.005),roll=rng:NextNumber(-20,20),yaw=rng:NextNumber(-25,25),
   at=.15+.07*(i-1)})
 end
 return out
end
local function starsReveal(holder,node,amount,z,live)
 local C=require(script.Parent.CelebrationKit)
 local words=Item.starsText(amount)or ""
 local n=Item.starsCount(amount)
 local layout=Item.starsLayout(amount)
 local reduced=(live and live.reduced and live.reduced()==true)or game:GetService("GuiService").ReducedMotionEnabled
 local audio=live and live.audio
 local function play(cue,pitch,volume)
  if audio and audio.play and live and not live.muted then pcall(function()audio:play(cue,pitch,volume)end)end
 end
 local function tick(kind)if live and not live.muted then pcall(function()require(script.Parent.Haptics).play(kind)end)end end
 -- the glow: a soft round gold disc (no rays), breathing
 local glow=node("Frame",{Name="Glow",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.42),Size=UDim2.fromScale(.62,.62),
  BackgroundColor3=C.Gold,BackgroundTransparency=.68,BorderSizePixel=0,ZIndex=z},holder)
 node("UICorner",{CornerRadius=UDim.new(.5,0)},glow)
 -- Studio check: a UIGradient only runs one way (the disc read lopsided), so an even soft disc in the light gold
 glow.BackgroundColor3=C.GoldLight
 -- the count chip under the pile
 local chip=C.display(holder,words,24,Color3.new(1,1,1),{Name="Count"})
 chip.AnchorPoint=Vector2.new(.5,.5);chip.Position=UDim2.fromScale(.5,.92);chip.Size=UDim2.fromScale(.6,.15);chip.TextScaled=true
 chip.ZIndex=z+3;chip.AutoLocalize=false;chip.TextXAlignment=Enum.TextXAlignment.Center
 node("UIStroke",{Color=Item.StarsDeep,Thickness=3,ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual},chip)
 local chipScale=node("UIScale",{Scale=1},chip)
 holder:SetAttribute("AccessibleLabel",words.." ★")
 local sparkles={}
 for _,p in ipairs({{.30,.22,.09},{.72,.30,.10},{.62,.58,.07}})do
  local sp=C.sparkle(holder,24,C.GoldLight)
  sp.Position=UDim2.fromScale(p[1],p[2]);sp.Size=UDim2.fromScale(p[3],p[3]);sp.ZIndex=z+3
  for _,d in ipairs(sp:GetDescendants())do if d:IsA("GuiObject")then d.ZIndex=z+3 end end
  local sc=node("UIScale",{Scale=0},sp);table.insert(sparkles,sc)
 end
 local function fallback()
  local star=C.star(holder,96,{mesh=false})
  star.root.AnchorPoint=Vector2.new(.5,.5);star.root.Position=UDim2.fromScale(.5,.42);star.root.Size=UDim2.fromScale(.42,.42)
  if star.rays then star.rays.Visible=false end
  holder:SetAttribute("StarsMode","flat")
  return star
 end
 local viewport=node("ViewportFrame",{Name="StarsViewport",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=z+1,
  Ambient=C.StarLight.ambient,LightColor=C.StarLight.color,LightDirection=C.StarLight.direction},holder)
 local camera=Instance.new("Camera");camera.FieldOfView=30;camera.Parent=viewport;viewport.CurrentCamera=camera
 local D=10;local H=2*D*math.tan(math.rad(15))
 camera.CFrame=CFrame.lookAt(Vector3.new(0,0,D),Vector3.zero)
 local function world(x,y)return Vector3.new((x-.5)*H,(.5-y)*H,0)end
 local hero,smalls,base=nil,{},nil
 local t0=os.clock()
 local landed=0
 local turnAt=.15+.07*math.max(0,n-1)+.35+.15
 local totalPlayed,heroTurned=false,false
 local function place(part,frac,x,y,yaw,roll,sy)
  local s=frac*H/base.Y
  part.Size=Vector3.new(base.X*s,base.Y*s*(sy or 1),base.Z*s)
  part.CFrame=CFrame.new(world(x,y))*CFrame.Angles(0,math.rad(yaw or 0),math.rad(roll or 0))
 end
 local function finalPicture()
  if hero then place(hero,.42,.5,.42,0,0)end
  for i,p in ipairs(layout)do if smalls[i]then place(smalls[i],p.size,p.x,p.y,p.yaw,p.roll)end end
  chip.Text=words
 end
 local conn
 local function build(template)
  if not holder.Parent then return end
  if not template then fallback();return end
  base=template.Size
  hero=template:Clone();hero.Parent=viewport
  for i=1,n do local s=template:Clone();s.Parent=viewport;smalls[i]=s end
  holder:SetAttribute("StarsMode","3d");holder:SetAttribute("StarsSmall",n)
  if reduced then
   finalPicture();landed=n;play("stars_total",1,.45)
   for _,sc in ipairs(sparkles)do sc.Scale=1 end
   return
  end
  chip.Text="+0"
  for _,s in ipairs(smalls)do s.Size=Vector3.zero end
  conn=game:GetService("RunService").RenderStepped:Connect(function()
   if not holder.Parent then conn:Disconnect();return end
   if not C.onScreen(holder)then return end
   local t=os.clock()-t0
   -- the hero: pops from the egg's point up to its place, then sways and bobs
   local pop=math.clamp(t/.28,0,1)
   local back=1+2.70158*(pop-1)^3+1.70158*(pop-1)^2
   local scale=if pop<1 then math.max(.01,back*1.0)else 1
   local y=.60+(.42-.60)*math.min(1,pop*1.4)
   local yaw=14*math.sin(t*2*math.pi/4)
   if t>=turnAt and t<turnAt+.6 then local u=(t-turnAt)/.6;yaw=yaw+360*(u*u*(3-2*u))end
   if t>=turnAt and not heroTurned then
    heroTurned=true
    if not totalPlayed then totalPlayed=true;play("stars_total",1,.45);tick("machine_medium")end
    for _,sc in ipairs(sparkles)do sc.Scale=1 end
   end
   local bob=.02*math.sin(t*2*math.pi/2.6)
   place(hero,.42*scale,.5,y+(if pop>=1 then bob else 0),yaw,0)
   -- the small Stars: each arcs out and lands with a squash
   for i,p in ipairs(layout)do
    local s=smalls[i]
    local u=(t-p.at)/.35
    if u<0 then s.Size=Vector3.zero
    elseif u<1 then
     local x=.5+(p.x-.5)*u
     local peak=.12+.08*((i*37)%10)/10
     local yy=.56+(p.y-.56)*u-peak*4*u*(1-u)
     place(s,p.size,x,yy,p.yaw,p.roll+180*u)
    elseif u<1+.1/.35 then
     local q=(u-1)/(.1/.35)
     place(s,p.size,p.x,p.y,p.yaw,p.roll,.8+.2*q)
    else
     if s:GetAttribute("Rest")~=true then s:SetAttribute("Rest",true);place(s,p.size,p.x,p.y,p.yaw,p.roll)end
    end
    if u>=1 and s:GetAttribute("Landed")~=true then
     s:SetAttribute("Landed",true);landed+=1
     chip.Text=Item.starsText(math.max(1,Item.starsShown(amount,landed)))or words
     chipScale.Scale=1.12;task.delay(.1,function()chipScale.Scale=1 end)
     play("star_land",1+.04*(i-1),.30);tick("machine_light")
    end
   end
   -- glow breathing; sparkles twinkle in turn after the total
   glow.BackgroundTransparency=.68+.05*math.sin(t*2*math.pi/3)
   if heroTurned and t>turnAt+.6 then
    for k,sc in ipairs(sparkles)do
     local phase=((t-turnAt)-(k-1)*1.1)%3.3
     sc.Scale=if phase<.5 then math.sin(phase/.5*math.pi)else 0
    end
   end
  end)
 end
 holder.Destroying:Connect(function()if conn then conn:Disconnect()end end)
 C.loadStarMesh(function(template)build(template)end)
end
-- live (optional): {audio, reduced, muted} from the live reveal (GiftStage); a preview without it stays silent.
function Item.nestArt(parent,result,position,size,z,live)
 z=z or 1
 local function node(class,props,into)
  local n=Instance.new(class);for k,v in pairs(props)do n[k]=v end;n.Parent=into;return n
 end
 local holder=node("Frame",{Name="NestGiftArt",BackgroundTransparency=1,Position=position or UDim2.new(),Size=size or UDim2.fromScale(1,1),ZIndex=z},parent)
 node("UIAspectRatioConstraint",{AspectRatio=1,DominantAxis=Enum.DominantAxis.Height},holder)
 if result.starsAmount then
  starsReveal(holder,node,result.starsAmount,z,live)
  return holder
 end
 -- the Nest Charm: a soft glow, the lilac napping egg and a gold sparkle (the sunburst's stripes are gone here too:
 -- Fable STARS-REVEAL.md, the same stripes in lilac)
 do
  local glow=node("Frame",{Name="Glow",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.78,.78),
   BackgroundColor3=Color3.fromHex("#FFF3C4"),BackgroundTransparency=.45,BorderSizePixel=0,ZIndex=z+1},holder)
  node("UICorner",{CornerRadius=UDim.new(.5,0)},glow)
  local egg=node("Frame",{Name="Egg",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.52),Size=UDim2.fromScale(.42,.54),
   BackgroundColor3=Item.Lilac,BorderSizePixel=0,ZIndex=z+2},holder)
  node("UICorner",{CornerRadius=UDim.new(.5,0)},egg)
  node("UIStroke",{Color=Color3.fromHex("#15143A"),Thickness=3},egg)
  local spark=node("TextLabel",{Name="Sparkle",BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.7,.28),
   Size=UDim2.fromScale(.26,.26),Font=Enum.Font.FredokaOne,Text="✦",TextScaled=true,TextColor3=Item.StarsGold,
   TextStrokeColor3=Item.StarsDeep,TextStrokeTransparency=0,ZIndex=z+3},holder)
  spark.AutoLocalize=false
 end
 return holder
end
function Item.create(world,gui,result,builder,height,reduced)
 if result.wearableId then
  local pet=wearPet(world,result,height)
  if pet then return pet end
 end
 -- The colour system's Paint Egg (GiftStage.result rackPaint): the pet in its base look wearing the new colour or finish.
 if result.paintLook then
  local Pets=require(game:GetService("ReplicatedStorage").Shared.PetCatalog)
  local pet=Pets.byId[result.wearPet or "pip"]or Pets.byId.pip
  local shown=pet and type(result.paintLook)=="table"and posedPet(world,pet,result.paintLook,height,nil,nil,true)
  if shown then return shown end
 end
 if result.finishId and not result.toyId and not result.featureId then
  local bear=finishBear(world,result,height)
  if bear then return bear end
 end
 local api,id
 if result.toyId then api=require(script.Parent.PetToyGeometry);id=result.toyId
 elseif result.featureId then api=require(script.Parent.PetFeatureGeometry);id=result.featureId end
 local handle
 -- Toy colours (ROTATION-2-BRIEF 1, lane C): a Toy Colour Egg pick shows its toy in that colour (an unknown skin: the original).
 if api then handle=if result.toyId then api.create(world,id,1,result.toySkin)else api.create(world,id,1,1,Color3.fromHex("#95CDB9"))
  -- v842: the Sparkler's sparks in the reveal follow Reduced Effects.
  if handle and result.toyId and api.setSparks then api.setSparks(handle,not reduced and not game:GetService("GuiService").ReducedMotionEnabled)end
 elseif result.stat and result.size then
  -- Round 3: the Stat Egg's hero is the 3D Stat Snack. Until its meshes load the snack is the
  -- placeholder stack; it swaps for the production model when they arrive (onChanged).
  local SnackModel=require(script.Parent.SnackModel)
  local model=SnackModel.build(result.size,result.stat,1)
  model.Parent=world
  handle={model=model,destroy=function()model:Destroy()end,snack=true,placeholder=model:GetAttribute("SnackBackend")=="Placeholder"}
 elseif result.itemId and not result.deckItem and not Item.nestFlat(result)then
  -- Slice 3 (2026-11-16): hue jars, finish jars and the charm capsule turn in 3D like toys. A Deck Egg pick (deckItem)
  -- is flat art: the builder's (RackArt).
  local model=require(script.Parent.JarModel).build(result.itemId,1,{turn=false})
  if model then model.Parent=world;handle={model=model,destroy=function()model:Destroy()end}end
 end
 do
  if handle then
   local _,size=handle.model:GetBoundingBox();local scale=height*1.45/math.max(.01,size.X,size.Y)
   local entries={}
   for _,part in ipairs(handle.model:GetDescendants())do if part:IsA("BasePart")then
    table.insert(entries,{part=part,frame=part.CFrame,size=part.Size})
   end end
   local self={model=handle.model,handle=handle,entries=entries,scale=scale,mode="Object3D"}
   -- A snack tips its top 16 degrees toward the camera so the topper reads (Spencer 2026-11-20).
   local lean=if handle.snack then math.rad(16)else 0
   function self:pose(sample)
    self.lastSample=sample
    local rotation=CFrame.Angles(sample.toyTilt+lean, sample.toyYaw, sample.toyTilt*.45)
    local factor=self.scale*sample.heroScale;local lowest
    for _,entry in ipairs(self.entries)do
     local p=entry.part;p.Size=entry.size*factor;p.CFrame=rotation*CFrame.new(entry.frame.Position*factor)*entry.frame.Rotation
     local point=Item.lowest(p);if not lowest or point.Y<lowest.Y then lowest=point end
    end
    local offset=Vector3.new(0,.0021-lowest.Y+(sample.hop or 0)*height,(sample.forward or 0)*height)
    for _,entry in ipairs(self.entries)do entry.part.CFrame+=offset end
    self.minimum=.0021+(sample.hop or 0)*height;self.contact=lowest+offset
    -- Beta (17) U6: the contact shadow's spot, under the middle of the item (HatchAim.footprint).
    if not self.partList then self.partList={};for _,entry in ipairs(self.entries)do table.insert(self.partList,entry.part)end end
    local fx,fz=require(script.Parent.HatchAim).footprint(self.partList)
    self.footprint=if fx then Vector3.new(fx,self.contact.Y,fz)else self.contact
   end
   function self:destroy()self.destroyed=true;self.handle:destroy()end
   if handle.placeholder then
    -- Poll for the production meshes (SnackModel.warm runs in the background), up to 6 s.
    task.spawn(function()
     local SnackModel=require(script.Parent.SnackModel)
     for _=1,30 do
      task.wait(.2)
      if self.destroyed then return end
      if SnackModel.template(result.size)then
       local made=SnackModel.build(result.size,result.stat,1)
       if made:GetAttribute("SnackBackend")=="Placeholder"then made:Destroy();return end
       self.handle.destroy();made.Parent=world
       local _,size2=made:GetBoundingBox()
       self.scale=height*1.45/math.max(.01,size2.X,size2.Y)
       table.clear(self.entries);self.partList=nil
       for _,part in ipairs(made:GetDescendants())do if part:IsA("BasePart")then table.insert(self.entries,{part=part,frame=part.CFrame,size=part.Size})end end
       self.model=made;self.handle={model=made,destroy=function()made:Destroy()end,snack=true}
       if self.lastSample then self:pose(self.lastSample)end
       if self.onChanged then self.onChanged()end
       return
      end
     end
    end)
   end
   return self
  end
 end
 -- Hue keeps its actual flat native fruit art. Finish/unknown payloads use
 -- their existing host's actual renderer, never a fabricated awarded pet.
 local graphic=if builder then builder(gui,result,UDim2.fromScale(.15,.12),UDim2.fromScale(.7,.76),gui.ZIndex+1)else nil
 local scale=Instance.new("UIScale");scale.Parent=gui
 local self={graphic=graphic,scale=scale,mode="NativeItemArt"}
 function self:pose(sample)
  self.scale.Scale=sample.heroScale
  -- Code review (rotation 2, B3): the Deck Egg's flat plate or ball art stays still (only toys swing)
  -- Beta 46 note 9: the nest's Stars and charm art stay upright too (their burst turns on its own)
  gui.Rotation=if result.itemId and not result.deckItem and not Item.nestFlat(result)then math.deg(sample.toyYaw)*15/18 else 0
 end
 function self:destroy()if self.graphic then self.graphic:Destroy();self.graphic=nil end end
 return self
end
return Item
