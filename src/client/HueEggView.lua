-- Customize (UI-SPEC-REDESIGN-MENUS-2026-11-12 section 2) and saved item receipts.
-- The palette page is the Kit screen family: shared header, icon tabs Hue / Charm /
-- Material (Features behind Shared.FeatureFlags), a card grid and a pinned preview pane
-- with one primary action. UI-SPEC-v816 3: the Toys tab is its own Companions screen
-- (header "Toys", no tab bar, a bigger preview well): the same view with tab "toys",
-- opened with page "toys". Pet and Wardrobe are rows on the Companions
-- hub now; receipts' "Use now" lands on the hub's Pets selector (options.petsSelector),
-- with the in-editor recipient page kept underneath as the fallback. Confirmations,
-- receipts, migration and buy pages keep the transaction card.
local GuiService=game:GetService("GuiService")
local UserInputService=game:GetService("UserInputService")
local Shared=game:GetService("ReplicatedStorage").Shared
local Hues=require(Shared.HueCatalog)
local Eggs=require(Shared.EggCatalog)
local Pets=require(Shared.PetCatalog)
local Swatches=require(script.Parent.HueSwatches)
local CharmCatalog=require(Shared.PetCharmCatalog)
local Palette=require(Shared.PetPalette)
local Art=require(script.Parent.DeckArt)
local EggArt=require(script.Parent.EggArt)
local JarArt=require(script.Parent.HueJarArt)
local ItemReveal=require(script.Parent.HueItemReveal)
local Factory=require(script.Parent.PetFactory)
local Bounds=require(script.Parent.PetRigBounds)
local MaterialCatalog=require(Shared.MaterialCatalog)
local MaterialPanel=require(script.Parent.MaterialPanel)
-- Customization Egg slice 3: the Finish tab (sheen and Jelly doses) replaces Materials.
local FinishPanel=require(script.Parent.FinishPanel)
local ToyCatalog=require(Shared.ToyCatalog);local FeatureCatalog=require(Shared.FeatureCatalog)
local ToyPanel=require(script.Parent.ToyPanel);local FeaturePanel=require(script.Parent.FeaturePanel)
-- Beta 56 (PLAN-ONE-ENTRY A4 and C, LOOK-ONE-ENTRY): NEW until tapped from the save's rack.fresh (options.fresh, the
-- client's FreshSeen; FreshBadges holds every card and roll-up rule), the toy colour row under the pet preview
-- (SwatchRow) and the Toys screen's locked cards. The session-only `newItems` stays for Hue jars and materials.
local Badges=require(script.Parent.FreshBadges);local FreshKeys=require(Shared.FreshItems)
local SwatchRow=require(script.Parent.SwatchRow);local ToySkinLook=require(script.Parent.ToySkinLook)
local Kit=require(script.Parent.DeckKit);local Cards=require(script.Parent.CustomizeCards)
local FeatureFlags=require(Shared.FeatureFlags)
local WearableCatalog=require(Shared.WearableCatalog)
local ReceiptLayout=require(script.Parent.ItemReceiptLayout)
local EatingProof=require(script.Parent.HueEatingProof);local FruitEating=require(script.Parent.PetFruitEating)
-- QA v2 R4 (Customize): card previews, tab ink, the footer legend and the Toys icon.
local CardPreviews=require(script.Parent.CardPreviewCache);local TabInk=require(script.Parent.TabInk)
local HintLegend=require(script.Parent.HintLegend);require(script.Parent.ToyTabIcon)
local UICopy=require(Shared.UICopy)
-- Paint, Shine, Dress (PAINT-SHINE-DRESS-PLAN): with the Alive `paint` switch on, Customize is "Dress up" (Colour,
-- Shine, Outfit, Charm), the Colour tab paints with pots (PaintPanel) and Outfit opens the Wardrobe. Off is today.
local DressUp=require(script.Parent.DressUp)
local PaintPanel=require(script.Parent.PaintPanel)
-- The colour system (switch rack_colours): the Colour and Shine tabs' single picks while public.rack.paint is there.
local ColourPanel=require(script.Parent.ColourPanel)
local View={};View.__index=View
View.ClearConfirmSeconds=3
View.ToyFadeTime=.15 -- UI-SPEC-v816 3: switching toys on the Toys screen
local ids={"rose","tide","citrus","iris","reset"}
local names={};for _,id in ipairs(Hues.ItemOrder)do names[id]=Hues.Items[id].name end
-- Customization Egg results (slice 4): finish jars and egg charms share the Hue receipt.
local LookEgg=require(Shared.LookEggCatalog)
for _,id in ipairs(LookEgg.FinishItems)do names[id]=UICopy.get("hatch.look.jar."..id)end
for _,shape in ipairs(LookEgg.EggShapes)do names["charm_"..shape]=CharmCatalog.ById[shape].name.." charm"end
-- Paint, Shine, Dress: item names are read when shown, so receipts and reveals say "Pink pot" and "Shiny" while the
-- switch is on and today's names while it is off.
do
 local base=names
 names=setmetatable({},{__index=function(_,id)
  if DressUp.on()then
   if Hues.ById[id]then return PaintPanel.potName(id)end
   if LookEgg.kind(id)=="finish"then return UICopy.get("hatch.look.jar."..id)end
  end
  return base[id]
 end})
end
local function place(n,x,y,w,h)n.Position,n.Size=UDim2.fromOffset(x,y),UDim2.fromOffset(w,h)end
local function text(parent,name,copy,role)
 local n=Art.text(parent,name,copy,UDim2.fromOffset(0,0),UDim2.fromOffset(100,24),"text",16)
 Art.type(n,role or "Body");n.TextXAlignment=Enum.TextXAlignment.Left;return n
end
local function button(parent,name,copy,callback)
 local n=Instance.new("TextButton");n.Name,n.Text,n.Parent=name,copy,parent;n.BorderSizePixel=0;n.ZIndex=parent.ZIndex+1
 Art.bind(n,{BackgroundColor3="raised",TextColor3="text"});Art.button(n,10);Art.type(n,"Action");n.Activated:Connect(callback);return n
end
local function channelName(channel)return if channel=="main"then "Main"else "Secondary"end
local function nonzero(counts)for _,id in ipairs(ids)do if(counts[id]or 0)>0 then return true end end;return false end
local function countsCopy(counts)local r=Hues.emptyCounts();for _,id in ipairs(ids)do if id~="reset"then r[id]=counts and counts[id]or 0 end end;return r end
local function luminance(color)
 local function linear(value)return if value<=.04045 then value/12.92 else((value+.055)/1.055)^2.4 end
 return linear(color.R)*.2126+linear(color.G)*.7152+linear(color.B)*.0722
end
local function swatchInk(color)
 local dark=Color3.new(0,0,0);local light=Color3.new(1,1,1);local value=luminance(color)
 return if(value+.05)/(luminance(dark)+.05)>1.05/(value+.05)then dark else light
end
function View.new(parent,intent,options)
 local shade=Art.frame(parent,"HueEggView","ink",UDim2.fromScale(0,0),UDim2.fromScale(1,1),20);shade.Visible=false;shade.Active=true;shade.BackgroundTransparency=1
 local card=Art.frame(shade,"Card","panel",UDim2.fromScale(.5,.5),UDim2.fromOffset(640,640),21);card.AnchorPoint=Vector2.new(.5,.5);Art.panel(card,18)
 local body=Instance.new("ScrollingFrame");body.Name,body.Parent="Body",card;body.BackgroundTransparency=1;body.BorderSizePixel=0;body.ZIndex=22
 body.Active=true -- Native scrolling owns wheel input instead of also zooming the garden camera.
 body.ScrollingDirection,body.ElasticBehavior=Enum.ScrollingDirection.Y,Enum.ElasticBehavior.Never;body.ScrollBarThickness=4;Art.bind(body,{ScrollBarImageColor3="accent"})
 local self=setmetatable({shade=shade,card=card,body=body,intent=intent,options=options or {},state={},petId=(Pets.active[1]or Pets[1]).id,page="palette",tab="hue",channel="main",targets={},jars={},bars={},charmRequests={},epoch=0,
  cardPreviews=CardPreviews.new({live=8,size=16})},View)
 -- A card that gives its preview up shows its icon again.
 self.cardPreviews.onDetach=function(holder)for _,child in ipairs(holder:GetChildren())do if string.match(child.Name,"^Icon_")then child.Visible=true end end end
 self.title=text(card,"Title","Customize","Heading");self.wallet=text(card,"Wallet","0 Stars","Counter")
 self.closeButton=Art.bareClose(button(card,"Close","×",function()self:close("back")end))
 self.action=button(card,"Action","Confirm",function()self:activate()end)
 self.cancel=button(card,"Cancel","Cancel",function()self:cancelConfirmation()end)
 -- Customize tabs are Kit.tabs segments built with the chrome; this maps tab id -> segment button.
 self.editorTabs={}
 self.eatingProof=EatingProof.new();self.fruitEating=FruitEating.new()
 self.toyIntent=self.options.toyIntent;self.featureIntent=self.options.featureIntent
 self.materialIntent=self.options.materialIntent
 -- QA v760: items the player has not tapped yet ("hue:rose", "toys:bone"); this session only.
 self.newItems={};self.quietStored={}
 local identityChanged=function()if not self.destroyed and self.shade.Visible then self:refresh()end end
 self.materialPanel=MaterialPanel.new(body,self.materialIntent,{isNew=function(id)return self:isNewItem("materials",id)end,audio=self.options.audio,reduceEffects=self.options.reduceEffects,identityChanged=identityChanged,canEquip=function()return self.shade.Visible and self.page=="palette"and self.tab=="materials"and not self.confirmation and self.materialPanel.petId==self.petId and self:canCustomize()end,receiptOpen=function(result)return self.shade.Visible and self.page=="materialReceipt"and self.state.pendingMaterialResult and self.state.pendingMaterialResult.id==result.id end,shop=function()self:close("shop");if self.options.materialShop then self.options.materialShop()end end,
  useNow=function(result)self.materialAssignment={resultId=result.id,finishId=result.finishId};self:landOnPets(result)end})
 self.finishPanel=FinishPanel.new(body,self.intent,{isNew=function(id)return self:isNewItem("finish",id)end,
  canUse=function()return self.shade.Visible and self.page=="palette"and self.tab=="finish"and not self.confirmation and self:canCustomize()end,
  tap=function(id)if self:chromeActive()and self.tab=="finish"then return self:chromeTap("finish",id)end;return false end,
  openEgg=function()self:close("shop");if self.options.shop then self.options.shop()end end})
 self.toyPanel=ToyPanel.new(body,self.toyIntent,{isNew=function(id)return self:isNewItem("toys",id)end,
  fresh=function(id)return Badges.toyCard(self.options.fresh,id,self.state)end,audio=self.options.audio,reduceEffects=self.options.reduceEffects,identityChanged=identityChanged,canEquip=function()return self.shade.Visible and self.page=="palette"and self.tab=="toys"and not self.confirmation and self.toyPanel.petId==self.petId and self:canCustomize()end,
  receiptOpen=function(result)return self.shade.Visible and self.page=="toyReceipt"and self.state.pendingToyResult and self.state.pendingToyResult.id==result.id end,
  shop=function()self:close("shop");if self.options.toyShop then self.options.toyShop()end end,
  tap=function(id)if self.chromeActive and self:chromeActive()and self.tab=="toys"then return self:chromeTap("toys",id)end;return nil end,
  -- v850: a toy receipt's second button is Store (the first gives it to the active pet).
  useNow=function(result)
   if not self.toyIntent then return end
   if self.toyIntent.status=="Retrying"then self.toyIntent:retry()else self.toyIntent:ack(result.id)end
  end})
 self.featurePanel=FeaturePanel.new(body,self.featureIntent,{audio=self.options.audio,reduceEffects=self.options.reduceEffects,identityChanged=identityChanged,canUse=function()return self.shade.Visible and self.page=="palette"and self.tab=="features"and not self.confirmation and self.featurePanel.petId==self.petId and self:canCustomize()end,
  receiptOpen=function(result)return self.shade.Visible and self.page=="featureReceipt"and self.state.pendingFeatureResult and self.state.pendingFeatureResult.id==result.id end,
  canAssignReceipt=function(resultId,featureId)return self.shade.Visible and self.page=="palette"and self.tab=="features"and not self.confirmation and self.featurePanel.petId==self.petId and self:hasFeatureAssignment()and self.featureAssignment.resultId==resultId and self.featureAssignment.featureId==featureId end,
  binding=function()return tostring(self.lifecycleEpoch)..":"..self.petId..":"..self.page..":"..self.tab end,
  shop=function()self:close("shop");if self.options.featureShop then self.options.featureShop()end end,
  changed=function()if self.shade.Visible then self:refresh()end end,
  preview=function(id,stage)self.featurePreview={petId=self.petId,id=id,stage=stage}end,
  cancelUse=function()if self.featureAssignment then self.tab="pet"end end,
  useNow=function(result)self.featureAssignment={resultId=result.id,featureId=result.featureId};self:landOnPets(result)end})
 self.targetTitle=text(body,"TargetTitle","Choose a pet","Action")
 for _,pet in ipairs(Pets.collection)do local id=pet.id;self.targets[id]=button(body,"Target_"..id,pet.name,function()self:choosePet(id)end)end
 self.targetChange=button(body,"ChangePet","Change pet",function()if not self.intent.pending then self.selectTarget=not self.selectTarget;self:refresh()end end)
 self.machinePickup=button(card,"MachinePickUp","Pick up",function()if self.options.careAction then self.options.careAction("carePickup")end end)
 self.machineSetDown=button(card,"MachineSetDown","Set down",function()if self.options.careAction then self.options.careAction("careSetDown")end end)
 self.mainTab=button(card,"MainTab","Main",function()self:chooseChannel("main")end)
 self.secondaryTab=button(card,"SecondaryTab","Secondary",function()self:chooseChannel("secondary")end)
 self.portrait=Art.frame(card,"PetPortrait","inset",UDim2.fromOffset(0,0),UDim2.fromOffset(240,170),23);Art.corner(self.portrait,16)
 self.viewport=Instance.new("ViewportFrame");self.viewport.Name="SavedPet";self.viewport.BackgroundTransparency=1;self.viewport.Size=UDim2.fromScale(1,1);self.viewport.ZIndex=24;self.viewport.Parent=self.portrait
 Kit.petLight(self.viewport)
 self.world=Instance.new("WorldModel");self.world.Parent=self.viewport;self.camera=Instance.new("Camera");self.camera.FieldOfView=30;self.camera.Parent=self.viewport;self.viewport.CurrentCamera=self.camera
 self.petName=text(card,"PetName","Bear","Action");self.petName.TextXAlignment=Enum.TextXAlignment.Center;self.petName.AutoLocalize=false
 self.channelTitle=text(body,"ChannelTitle","Main","Action")
 self.inspection=text(body,"HueInspection","Choose a colour to use one jar.","Body")
 for _,id in ipairs(ids)do if id~="reset"then
  local row=Art.frame(body,"Dose_"..id,"inset",UDim2.fromOffset(0,0),UDim2.fromOffset(200,44),23);Art.corner(row,8)
  local label=text(row,"Label",names[id],"Body");local value=text(row,"Count","0/5","Counter");value.TextXAlignment=Enum.TextXAlignment.Right
  local ticks,stages={},{};for notch=0,5 do
   local stage=notch
   local tick=button(row,"Notch"..notch,tostring(notch),function()self:chooseNotch(id,stage)end);tick:SetAttribute("DoseStage",stage)
   tick:SetAttribute("SwatchColor",if stage==0 then Color3.new(1,1,1)else Hues.ById[id].color)
   Art.bind(tick,{BackgroundColor3=function()return tick:GetAttribute("SwatchColor")end,TextColor3=function()return tick:GetAttribute("SwatchInk")or Art.Ink end})
   for _,child in ipairs(tick:GetChildren())do if child:IsA("UIGradient")then child:Destroy()end end
   local check=Art.frame(tick,"SavedCheck",Art.Ink,UDim2.fromOffset(3,7),UDim2.fromOffset(12,9),tick.ZIndex+1);check.BackgroundTransparency=1;check.Active=false;check.Selectable=false
   local a=Art.frame(check,"A",Art.Ink,UDim2.fromOffset(0,3),UDim2.fromOffset(5,2),check.ZIndex);a.Rotation=45
   local b=Art.frame(check,"B",Art.Ink,UDim2.fromOffset(3,2),UDim2.fromOffset(9,2),check.ZIndex);b.Rotation=-45
   a.Visible=false;b.Visible=false
   table.insert(ticks,tick);stages[stage]=tick
  end
  self.bars[id]={row=row,label=label,value=value,ticks=ticks,stages=stages}
 end end
 self.inventoryTitle=text(body,"InventoryTitle","Your jars","Action")
 for _,id in ipairs(ids)do
  local n=button(body,"Item_"..id,"",function()self:chooseItem(id)end)
  local art=JarArt.create(n,id,UDim2.fromOffset(6,4),UDim2.fromOffset(44,52),n.ZIndex+1)
  local label=text(n,"ItemName",names[id],"Body");local quantity=text(n,"Quantity","×0","Counter");local reason=text(n,"Reason","","Supporting")
  self.jars[id]={button=n,art=art,label=label,quantity=quantity,reason=reason}
 end
 self.empty=text(body,"EmptyInventory","No jars yet. Find colour jars in Customization Eggs.","Body")
 self.charmTitle=text(body,"CharmTitle","A floating Snowflake, colored by Secondary.","Body")
 self.eggsButton=button(body,"FindEggs","Eggs",function()self:close("shop");local open=self.options.eggs or self.options.shop;if open then open()end end)
 self.shapes={};self.shapeIcons={};self.gridPreviews={};self.scrollPositions={}
 for _,id in ipairs(CharmCatalog.Order)do self.shapes[id]=button(body,"Shape_"..id,CharmCatalog.ById[id].name,function()self:selectCharm(id)end)end
 for id,node in pairs(self.shapes)do
  node.Text=""
  local icon=Art.frame(node,"ShapeIcon","inset",UDim2.fromOffset(12,10),UDim2.fromOffset(44,44),node.ZIndex+1);Art.corner(icon,10)
  local form=Art.frame(icon,"Shape",Art.Silver,UDim2.fromOffset(10,10),UDim2.fromOffset(24,24),icon.ZIndex+1)
  Art.corner(form,if id=="pebble"then 8 else 100)
  if id=="ring"then form.BackgroundTransparency=1;local edge=Art.stroke(form,Art.Silver,0,5);edge.Name="RingEdge"end
  if id=="pebble"then form.Rotation=-18;form.Size=UDim2.fromOffset(27,21)end
  -- The "dot" charm is the snowflake mesh: three crossed bars, tinted like the other forms.
  if id=="dot"then form.BackgroundTransparency=1
   for k=0,2 do local bar=Art.frame(form,"FlakeBar",Art.Silver,UDim2.fromOffset(10,0),UDim2.fromOffset(4,24),form.ZIndex+1);Art.corner(bar,2);bar.Rotation=k*60
    Art.bind(bar,{BackgroundColor3=function()return form.BackgroundColor3 end});form:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()bar.BackgroundColor3=form.BackgroundColor3 end)end
  end
  local label=text(node,"ShapeName",CharmCatalog.ById[id].name,"Action")
  local check=text(node,"SelectedCheck","✓","Action");check.TextXAlignment=Enum.TextXAlignment.Center;check.Visible=false
  Art.bind(label,{TextColor3=function()return node.TextColor3 end});Art.bind(check,{TextColor3=function()return node.TextColor3 end})
  local function ink()label.TextColor3=node.TextColor3;check.TextColor3=node.TextColor3 end
  node:GetPropertyChangedSignal("TextColor3"):Connect(ink);ink()
  self.shapeIcons[id]={tile=icon,form=form,label=label,check=check}
 end
 for _,pet in ipairs(Pets.collection)do
  local node=self.targets[pet.id];node.Text=""
  local viewport=Instance.new("ViewportFrame");viewport.Name="SavedPet";viewport.BackgroundTransparency=1;viewport.ZIndex=node.ZIndex+1;viewport.Parent=node
  viewport.Ambient=self.viewport.Ambient;viewport.LightColor=self.viewport.LightColor;viewport.LightDirection=self.viewport.LightDirection
  local world=Instance.new("WorldModel");world.Parent=viewport;local camera=Instance.new("Camera");camera.FieldOfView=30;camera.Parent=viewport;viewport.CurrentCamera=camera
  local caption=text(node,"PetName",pet.name,"Action");caption.TextXAlignment=Enum.TextXAlignment.Center
  local active=text(node,"Active","","Supporting");active.TextXAlignment=Enum.TextXAlignment.Center
  -- The labels sit on the tab fill, so they follow the tab's own ink: dark on a
  -- selected pastel deck fill, light on an unselected dark tile.
  Art.bind(caption,{TextColor3=function()return node.TextColor3 end});Art.bind(active,{TextColor3=function()return node.TextColor3 end})
  node:GetPropertyChangedSignal("TextColor3"):Connect(function()caption.TextColor3=node.TextColor3;active.TextColor3=node.TextColor3 end)
  local entry={button=node,viewport=viewport,world=world,camera=camera,caption=caption,active=active};self.gridPreviews[pet.id]=entry
  viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()if entry.visual and entry.fit then entry.fit()end end)
 end
 self.dot=self.shapes.dot
 self.receiptArt=Art.frame(body,"ResultJar","inset",UDim2.fromOffset(0,0),UDim2.fromOffset(150,160),23);self.receiptArt.BackgroundTransparency=1
 self.itemReveal=ItemReveal.new(self.receiptArt,{audio=self.options.audio,reduceEffects=self.options.reduceEffects,onIdentityReady=identityChanged})
 self.receipt=text(body,"SavedReceipt","","Reward");self.receipt.TextXAlignment=Enum.TextXAlignment.Center
 self.receiptDetail=text(body,"ReceiptDetail","Added to your items.","Body")
 self.useNow=button(body,"UseNow","Use now",function()self:useResult()end)
 self:bindRevealStages()
 self.quote=text(body,"Confirmation","","Body")
 self.confirmTarget=text(body,"ConfirmTarget","","Action")
 self.confirmDelta=text(body,"ConfirmDelta","","Action")
 self.confirmStock=text(body,"ConfirmStock","","Body")
 self.confirmWarning=text(body,"ConfirmWarning","","Body")
 self.resultSwatch=Art.frame(body,"ResultSwatch",Art.Silver,UDim2.fromOffset(0,0),UDim2.fromOffset(32,32),24);Art.corner(self.resultSwatch,8);Art.stroke(self.resultSwatch,"line",0,1)
 self.status=text(body,"Status","","Body")
 self.migrationText=text(body,"MigrationReceipt","","Body")
 self.legacyTitle=text(body,"LegacyTitle","Your carried Hue Egg: choose its colour jar once.","Body")
 self.legacyButtons={};for _,id in ipairs(ids)do if id~="reset"then self.legacyButtons[id]=button(body,"Redeem_"..id,names[id],function()self:requestLegacy(id)end)end end
 self.presetTitle=text(body,"LegacyPresetsTitle","Previous colors · available until the first new dose","Supporting");self.presetButtons={}
 shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()if shade.Visible then self:layout()end end)
 Art.watchTextPreference(shade,function()return shade.Visible end,function()self:layout()end)
 body:GetPropertyChangedSignal("CanvasPosition"):Connect(function()if self.shade.Visible then self:updateGrid(0)end end)
 shade.Destroying:Connect(function()self:destroy(true)end);return self
end
-- Full-screen item reveal (QA v685 H2 / H5). Each item reveal plays on HatchItemStage over
-- this screen and ends on these same receipt buttons: the stage mirrors `source` and calls
-- `act`, so the save, focus and first-toy rules below stay the only owners.
function View:bindRevealStages()
 local eggOf={hue="look",toy="toy",material="material",feature="feature"}
 local function hooks(kind,reveal,peer,usePeer,name,detail)
  local function actions(result)
   -- v850: a toy offers "Give to <pet>" (the main button) and "Store"; with no pet to give
   -- it to, Store alone (review of 7466c0b). Other items keep Use now in front.
   if kind=="toy"and not self:toyGiveTarget(result)then return {{source=peer(),primary=true,act=usePeer}}end
   local give=kind=="toy"
   return {{source=peer(),primary=not give,act=usePeer},{source=self.action,primary=give,act=function()self:activate()end}}
  end
  -- v929 QA: the corner × stores the result like Store. Closing left it pending, and the next
  -- egg opened on that stored result instead of a new hatch. No Store on offer (a retry, a
  -- first toy given at once): × closes as before.
  local pendingKey={hue="pendingHueResult",toy="pendingToyResult",material="pendingMaterialResult",feature="pendingFeatureResult"}
  local function close()
   local result=self.state and self.state[pendingKey[kind]]
   if result then
    for _,entry in ipairs(actions(result))do
     local button=entry.source
     -- Same rule as the stage's own buttons (HatchItemStage: shown and interactable).
     -- Round 3 (Spencer): × goes back to Hatch eggs once the store lands (backAfterStore).
     if button and button.Text=="Store"and button.Visible and button.Interactable then self.backAfterStore=pendingKey[kind];entry.act();return end
    end
   end
   self:close("back")
  end
  -- v2 result card (V2-HATCH-REDESIGN 2.5): the egg card's own odds and pity, on the state
  -- after this hatch, and Hatch another (stores this result, then hatches the same egg).
  local egg=eggOf[kind]
  local function eggs()return require(script.Parent.EggHatchView)end
  local function after(result)
   local st=table.clone(self.state or {});st[pendingKey[kind]]=nil;return st
  end
  local function storeEntry(result)
   for _,entry in ipairs(actions(result))do
    local button=entry.source
    if button and button.Text=="Store"and button.Visible and button.Interactable then return entry end
   end
   return nil
  end
  local function odds(result)
   local ok,rows=pcall(function()return eggs().oddsRows(egg,after(result),self.petId)end)
   return if ok then rows else nil
  end
  local function pity(result)
   local st=after(result)
   if egg=="look"then
    local ok,rows=pcall(function()return eggs().lookOdds(st)end)
    if not ok or not rows then return nil end
    for _,row in ipairs(rows.rows or {})do if row.id=="pity"then return {line=row.name,sub=""}end end
    return nil
   end
   if egg=="toy"then
    local left=#ToyCatalog.remaining(st.toyUnlocks)
    return {line=if left>0 then UICopy.get("hatch.result.stockToys",{count=left})else UICopy.get("hatch.result.allToys"),sub=""}
   end
   return nil
  end
  local function again(result)
   if not self.options.hatchAgain or not storeEntry(result)then return nil end
   local ok,action=pcall(function()return eggs().hatchAction(egg,after(result),self.petId)end)
   if not ok or type(action)~="table"then return nil end
   local cost=tonumber(string.match(tostring(action.text or ""),"(%d+)"))
   local text=if cost then UICopy.get("hatch.result.againPrice",{count=cost})else UICopy.get("hatch.result.again")
   local reason=nil
   if not action.enabled then
    reason=if type(action.need)=="string"and action.need~=""then action.need elseif egg=="toy"then UICopy.get("hatch.result.allToys")else action.text
   end
   local pending=self.options.againPending and self.options.againPending()==true
   return {text=text,enabled=action.enabled==true,reason=reason,pending=pending,act=function()
    local entry=storeEntry(result);if not entry then return false end
    if not self.options.hatchAgain(egg)then return false end
    -- The card keeps its shell up while the store and the next hatch are in flight.
    reveal.handoverNext={at=os.clock(),pending=self.options.againPending}
    entry.act()
    return true
   end}
  end
  local won={hue="itemId",toy="toyId",material="finishId",feature="featureId"}
  local function wonId(result)
   if kind=="hue"and LookEgg.kind(result.itemId)=="charm"then return "charm"end
   return result[won[kind]]
  end
  reveal.options.stage={parent=self.shade,owns=function()return not self.destroyed and self.shade.Visible end,
   name=name,detail=detail,close=close,gone=function()self:releaseStageCard()end,actions=actions,
   odds=odds,pity=pity,again=again,wonId=wonId}
 end
 hooks("hue",self.itemReveal,function()return self.useNow end,function()self:useResult()end,
  function(result)return names[result.itemId]end,function()return self.receipt.Text end)
 hooks("toy",self.toyPanel.reveal,function()return self.toyPanel.useNow end,function()self.toyPanel:useResult()end,
  function(result)local row=ToyCatalog.ById[result.toyId];return row and row.name end,function()return self.toyPanel.note.Text end)
 hooks("material",self.materialPanel.reveal,function()return self.materialPanel.useNow end,function()self.materialPanel:useResult()end,
  function(result)local row=MaterialCatalog.ById[result.finishId];return row and row.name end,function()return self.materialPanel.note.Text end)
 hooks("feature",self.featurePanel.reveal,function()return self.featurePanel.useNow end,function()self.featurePanel:useResult()end,
  function(result)local row=FeatureCatalog.ById[result.featureId];return row and row.name end,function()return self.featurePanel.note.Text end)
end
function View:isOpen()return self.shade.Visible end
-- v859 review: the card hidden under a reveal stage comes back whenever that stage goes.
function View:releaseStageCard()
 if not self.stageHidCard then return end
 self.stageHidCard=nil
 if not(self.chromeRoot and self.chromeRoot.Visible)and not self.selectorOwnsPick then self.card.Visible=true end
end
function View:openWardrobe()
 if not self.shade.Visible or self.page~="palette"or self.confirmation or self.intent.pending or not self:canCustomize()then return false end
 if not WearableCatalog.hasItems(self.petId)or not self.options.wardrobe then return false end
 return self.options.wardrobe(self.petId)==true
end
-- QA v760 (Customize, new item): opening Customize never replays a hatch receipt (the
-- full-screen result with Store / Give). A result still waiting when Customize opens is
-- stored quietly, one request at a time, and its card carries a small NEW badge until it
-- is tapped (or worn). The receipt still shows where it belongs: straight after a hatch
-- from Hatch eggs. The badge set is kept on this client only; nothing new is saved.
View.NewKinds={{"hue","pendingHueResult","itemId"},{"finish","pendingHueResult","itemId"},{"materials","pendingMaterialResult","finishId"},{"toys","pendingToyResult","toyId"}}
function View:noteNewItems()
 local state=self.state or {}
 for _,kind in ipairs(View.NewKinds)do
  local result=state[kind[2]]
  if type(result)=="table"and result[kind[3]]~=nil then self.newItems[kind[1]..":"..tostring(result[kind[3]])]=true end
 end
end
function View:isNewItem(tab,id)
 local key=tab..":"..tostring(id)
 if not self.newItems[key]then return false end
 local state=self.state or {}
 local worn=if tab=="toys"then state.petToys elseif tab=="materials"then state.petMaterials else nil
 for _,value in pairs(worn or {})do if value==id then self.newItems[key]=nil;return false end end
 if tab=="hue"then
  local waiting=state.pendingHueResult
  if((state.hueInventory or {})[id]or 0)<1 and not(waiting and waiting.itemId==id)then return false end
 end
 return true
end
function View:seenItem(tab,id)
 local key=tab..":"..tostring(id)
 local fresh=self:seenFresh(tab,id)
 if not self.newItems[key]then return fresh end
 self.newItems[key]=nil;return true
end
-- Beta 56: a tap on a card sees the fresh key of the face it shows (a Colour or Shine card its colour, a Charm card its
-- shape, a toy card the toy and the colour it wears now). A new colour that is not the face stays NEW until its swatch.
function View:seenFresh(tab,id)
 local fresh=self.options.fresh
 if type(fresh)~="table"or type(fresh.seen)~="function"or type(id)~="string"then return false end
 local seen=false
 if(tab=="hue"or tab=="finish")and ColourPanel.isCard(id)then
  local key=Badges.colourKey(id);if key then seen=fresh:seen(key)or seen end
 elseif tab=="charm"then
  seen=fresh:seen(FreshKeys.charm(id))or seen
 elseif tab=="toys"and ToyCatalog.known(id)and id~=ToyCatalog.Default then
  seen=fresh:seen(FreshKeys.toy(id))or seen
  local worn=self.toyPanel and self.toyPanel:wornSkin(id)
  if worn and worn~=ToySkinLook.None then seen=fresh:seen(FreshKeys.toySkin(worn))or seen end
 end
 return seen==true
end
-- Beta 56: the toy colour row's tap: that colour is seen, then worn (one wear in flight, ToyPanel's queue).
function View:tapToySwatch(skinId)
 local panel=self.toyPanel;local toyId=panel and panel.focusedToy
 if not toyId or not self:chromeActive()or self.tab~="toys"then return false end
 local fresh=self.options.fresh
 local seen=type(fresh)=="table"and type(fresh.seen)=="function"and fresh:seen(Badges.toySwatchKey(toyId,skinId))==true
 local worn=panel:wearSkin(toyId,skinId)
 if seen and not worn and self.shade.Visible then self:layout()end
 return worn or seen
end
-- Beta 56: the Toys screen keeps the colour row's room under the preview while toy colours are on.
function View:toySwatchesOn()return self.tab=="toys"and ToySkinLook.on(self.state)end
-- Beta 56: a locked toy's pane button: Hatch eggs on the Toy Egg (as the colour cards' "More colours" opens the Paint Egg).
function View:openToyEgg()
 if not self.options.toyShop then return false end
 self:close("shop");self.options.toyShop()
 return false -- nothing worn: no equip sound
end
-- Beta 56: the roll-up dot on each tab (Colour, Materials, Charm): the same check as the cards under it. Beta 60: no
-- Outfit tab (the Wardrobe is its own Companions tile with its own dot).
function View:tabFresh(id)
 local fresh=self.options.fresh
 if not Badges.on()or type(fresh)~="table"then return false end
 if id=="hue"then return Badges.colourTab(fresh,self.state)end
 if id=="finish"then return Badges.shineTab(fresh,self.state)end
 if id=="charm"then
  local ids={}
  for _,c in ipairs(View.charmCards(self:appearance(),self:shapeSelectionsEnabled(),self:charmFacts()))do if c.id~="none"then table.insert(ids,c.id)end end
  return Badges.charmTab(fresh,ids)
 end
 return false
end
function View:storePending()
 if not self.quietStore or not self.shade.Visible or self.page~="palette"or self.confirmation or self:hasReceiptAssignment()then return end
 local state=self.state or {}
 local jobs={{self.intent,state.pendingHueResult,"store"},{self.materialIntent,state.pendingMaterialResult,"ack"},
  {self.toyIntent,state.pendingToyResult,"ack"},{self.featureIntent,state.pendingFeatureResult,"ack"}}
 for _,job in ipairs(jobs)do if job[1]and job[1].pending then return end end
 for _,job in ipairs(jobs)do
  local intent,result=job[1],job[2]
  if intent and result and not self.quietStored[result.id]and intent.status~="Retrying"then
   if intent[job[3]](intent,result.id)then self.quietStored[result.id]=true end
   return
  end
 end
end
function View:canCustomize()
 return not self.options.canCustomize or self.options.canCustomize(if self.machine then self.machine.petId else self.petId)==true
end
function View:paintReceiptHeader()
 local result,reveal,label
 if self.page=="receipt"then result=self.state.pendingHueResult;reveal=self.itemReveal;label=result and names[result.itemId]
 elseif self.page=="materialReceipt"then result=self.state.pendingMaterialResult;reveal=self.materialPanel.reveal;label=result and MaterialCatalog.ById[result.finishId].name.." unlocked!"
 elseif self.page=="toyReceipt"then result=self.state.pendingToyResult;reveal=self.toyPanel.reveal;label=result and ToyCatalog.ById[result.toyId].name.." unlocked!"
 elseif self.page=="featureReceipt"then result=self.state.pendingFeatureResult;reveal=self.featurePanel.reveal;label=result and FeatureCatalog.ById[result.featureId].name.." found!"end
 if not result then return end
 local ready=reveal:identityReady(result)
 self.title.Text=if ready then label else UICopy.get("hatch.display.wait")
 self.title:SetAttribute("AccessibleLabel",self.title.Text);self.title:SetAttribute("ResultIdentityReady",ready)
 self.shade:SetAttribute("ResultIdentityReady",ready)
end
function View:hasHueAssignment()
 local result=self.state.pendingHueResult;local draft=self.assignment or self.confirmation
 if not draft or not draft.pendingResultId then return false end
 if result and result.id==draft.pendingResultId and result.itemId==draft.itemId then return true end
 local pending=self.intent.pending
 return pending~=nil and pending.action=="hueUse"and pending.value.pendingResultId==draft.pendingResultId and pending.value.itemId==draft.itemId
end
function View:hasToyAssignment()
 local r=self.state.pendingToyResult;local q=self.toyAssignment
 return r~=nil and q~=nil and r.id==q.resultId and r.toyId==q.toyId
end
function View:hasFeatureAssignment()
 local r=self.state.pendingFeatureResult;local q=self.featureAssignment
 return r~=nil and q~=nil and r.id==q.resultId and r.featureId==q.featureId
end
function View:hasReceiptAssignment()return self:hasHueAssignment()or self:hasMaterialAssignment()or self:hasToyAssignment()or self:hasFeatureAssignment()end
function View:eatingBinding()return tostring(self.lifecycleEpoch)..":"..self.petId..":"..self.channel..":"..tostring(self.shade.AbsoluteSize)end
function View:hasMaterialAssignment()
 local result=self.state.pendingMaterialResult;local draft=self.materialAssignment
 return result~=nil and draft~=nil and result.id==draft.resultId and result.finishId==draft.finishId
end
-- Overnight 2026-11-14 slice E: Pets.collection also holds pets whose rig is not in this
-- build (the second pet behind its flag). Only a pet with a rig can be drawn or customized.
function View.drawable(id)return type(id)=="string"and require(Shared.PetRigDefinitions)[id]~=nil end
function View:owned(id)return View.drawable(id)and Eggs.isOwned(self.state.inventoryMask or 0,id)end
function View:counts()local p=self.state.petHues and self.state.petHues[self.petId];return countsCopy(p and p[self.channel])end
-- Free White second colour (Spencer 2026-11-19): the choice the player just made shows at once,
-- until the public appearance (server, profile save) catches up or 5 s pass.
function View:whiteChoice(petId)
 local pending=self.whitePending and self.whitePending[petId]
 if pending and os.clock()-pending.at<5 then return pending.on end
 local a=self.options.appearance and self.options.appearance(petId)
 return type(a)=="table"and a.secondaryWhite==true
end
function View:appearance()
 local appearance=table.clone(self.options.appearance and self.options.appearance(self.petId)or {})
 appearance.secondaryWhite=self:whiteChoice(self.petId)
 local p=self.state.petHues and self.state.petHues[self.petId]
 if p then appearance.mainDoses=countsCopy(p.main);appearance.secondaryDoses=countsCopy(p.secondary)end
 appearance.finish=(self.state.petMaterials or {})[self.petId]or appearance.finish or MaterialCatalog.Default
 local dose=(self.state.petFinish or {})[self.petId];appearance.sheen=dose and dose.sheen or 0;appearance.jellyStage=dose and dose.jelly or 0
 appearance.toyId=(self.state.petToys or {})[self.petId]or ToyCatalog.Default
 appearance.featureStages={};local features=(self.state.petFeatures or {})[self.petId]or FeatureCatalog.emptyRow()
 for _,id in ipairs(FeatureCatalog.Order)do appearance.featureStages[id]=(features[id]or {}).visible or 0 end
 if self.featurePreview and self.featurePreview.petId==self.petId then appearance.featureStages[self.featurePreview.id]=self.featurePreview.stage end
 -- the colour system: a worn finish (paintMat, from appearanceFor) keeps its look over the old finish fields above
 -- (the old ones stay on the token as oldLook, for the Shine tab's "Your old shine" preview)
 appearance.oldLook={finish=appearance.finish,sheen=appearance.sheen,jellyStage=appearance.jellyStage}
 require(Shared.ColourCatalog).dress(appearance)
 return appearance
end
function View:activePet()return if self.machine then self.machine.petId elseif self.options.activePet then self.options.activePet()else self.state.companionId or self.petId end
function View:choosePet(id)
 if self.options.routeChanged then self.options.routeChanged("pet")end
 if id~=self.petId then self.fruitEating:cancel();self.eatingProof:cancel();self.eatingReady=nil;self.featurePreview=nil end
 if self.intent.pending or self.machineSwitching or not self:owned(id)or not Hues.Supported[id]then return false end
 if not self:canCustomize()and not self:hasReceiptAssignment()then return false end
 if self.toyAssignment then
  local q=self.toyAssignment
  if not self:hasToyAssignment()or not self.toyIntent or not self.toyIntent:equip(id,q.toyId,q.resultId)then return false end
  self.petId=id;self.toyAssignment=nil;self.page="toyReceipt";self.tab="toys";self:refresh();return true
 end
 if self.featureAssignment then
  if not self:hasFeatureAssignment()then return false end
  self.petId=id;self.tab="features";self.featurePanel:refresh(self.state,id,"choices")
  if not self.featurePanel:requestUse(self.featureAssignment.featureId,self.featureAssignment.resultId)then self.tab="pet";self:refresh();return false end
  self:refresh();return true
 end
 if self.materialAssignment then
  local result=self.materialAssignment;local pending=self.state.pendingMaterialResult
  if not pending or pending.id~=result.resultId or pending.finishId~=result.finishId then self.materialAssignment=nil
  else
   if not self.materialIntent or not self.materialIntent:equip(id,result.finishId,result.resultId)then return false end
   self.petId=id;self.tab="materials";self.materialAssignment=nil
   if not self:canCustomize()then self.page="materialReceipt"end
   self:refresh();return true
  end
 end
 if self.assignment then
  self.petId=id;self.inspected=nil;self.useMessage=nil;self.selectTarget=false;self.tab="hue";self:refresh();return true
 end
 if id==self:activePet()then self.petId=id;self.tab="hue";self:refresh();return true end
 self.confirmation={equipPetId=id};self.selectTarget=false;self:refresh();return true
end
function View:syncActive()
 local q=self.confirmation
 if not self.machine and self.equipTargetId and self.equipTargetId==self:activePet()then
  if not q or q.equipPetId==self.equipTargetId then self.petId=self.equipTargetId;self.confirmation=nil end
  self.machineSwitching=nil;self.equipTargetId=nil;self.exitMessage=nil;self:refresh()
 end
end
function View:setMachineSession(session)
 local changed=not self.machine or not session or self.machine.claimId~=session.claimId
 local identityChanged=session and self.machine and self.machine.petId~=session.petId
 self.machine=session
 if changed then self.machineEpoch=(self.machineEpoch or 0)+1 end
 if session and changed then
  self.petId=session.petId;self.machineSwitching=nil;self.equipTargetId=nil;self.equipSaved=nil;self.confirmation=nil;self.selectTarget=false;self.exitPending=nil
  if self.shade.Visible then self:refresh()end
 elseif session and identityChanged then
  self.petId=session.petId;self:finishMachineEquip()
  if self.shade.Visible then self:refresh()end
 end
end
function View:machineBinding()
 local binding=table.clone(self.machine or {});binding.epoch=self.machineEpoch;return binding
end
function View:finishMachineEquip()
 if not self.machine or not self.equipSaved or self.machine.petId~=self.equipTargetId then return false end
 self.machineSwitching=nil;self.equipTargetId=nil;self.equipSaved=nil;self.confirmation=nil
 if self.closeAfterEquip then
  self.closeAfterEquip=nil;local epoch,claim,lifecycle=self.machineEpoch,self.machine.claimId,self.lifecycleEpoch
  task.defer(function()if self.shade.Visible and self.lifecycleEpoch==lifecycle and self.machineEpoch==epoch and self.machine and self.machine.claimId==claim then self:close("back")end end)
 end
 return true
end
function View:machineEquipFinished(status,binding)
 if binding and(not self.machine or binding.epoch~=self.machineEpoch or binding.claimId~=self.machine.claimId)then return false end
 if status=="Saved"then self.equipSaved=true;self:finishMachineEquip()
 else self.machineSwitching=nil;self.equipTargetId=nil;self.equipSaved=nil;self.closeAfterEquip=nil;self.exitMessage="Pet was not changed. Try Make active again."end
 if self.shade.Visible then self:refresh()end
 return true
end
function View:chooseChannel(channel)
 if self.options.routeChanged then self.options.routeChanged("channel")end
 if not self:canCustomize()and not self:hasHueAssignment()then return false end
 if self.intent.pending or(channel~="main"and channel~="secondary")then return false end;self.scrollPositions[self.tab..":"..self.channel]=self.body.CanvasPosition;self.channel=channel;self.inspected=nil
 if self.assignment then
  local assignment=self.assignment;local reason=self:reason(assignment.itemId)
  if reason then self.useMessage=reason;self:refresh();return false end
  self.confirmation={itemId=assignment.itemId,petId=self.petId,channel=channel,pendingResultId=assignment.pendingResultId}
  self.assignment=nil;self.useMessage=nil;self.body.CanvasPosition=Vector2.zero;self.epoch+=1
 elseif self.confirmation then self.confirmation.channel=channel end
 self:refresh();if not self.confirmation then self.body.CanvasPosition=self.scrollPositions[self.tab..":"..self.channel]or Vector2.zero end;return true
end
function View:setTab(tab)
 if self.options.routeChanged then self.options.routeChanged("tab")end
 if not self:canCustomize()and not(self:hasHueAssignment()and(tab=="pet"or tab=="hue"))and not((self:hasMaterialAssignment()or self:hasToyAssignment()or self:hasFeatureAssignment())and tab=="pet")then return false end
 if tab=="features"and not FeatureFlags.Features then return false end
 if self.intent.pending or self.confirmation or(self.assignment and tab~="pet"and tab~="hue")or(tab~="pet"and tab~="hue"and tab~="charm"and tab~="materials"and tab~="finish"and tab~="toys"and tab~="features")then return false end
 self.scrollPositions[self.tab..":"..self.channel]=self.body.CanvasPosition
 if tab~="pet"then self.materialAssignment=nil;self.toyAssignment=nil;self.featureAssignment=nil end
 self.featurePreview=nil;self.fruitEating:cancel();self.eatingProof:cancel()
 if self.chromeFocus and tab~=self.tab then self.chromeFocus[tab]=nil end;self.charmMessage=if tab=="charm"then self.charmMessage else nil
 self.tab=tab;self.inspected=nil;self.useMessage=nil;self.selectTarget=self.assignment~=nil and tab=="pet";self:refresh()
 self.body.CanvasPosition=if tab=="pet"then Vector2.zero else self.scrollPositions[self.tab..":"..self.channel]or Vector2.zero;return true
end
function View:inspectHue(id,stage)
 if not self.shade.Visible or self.page~="palette"or self.tab~="hue"or self.confirmation or self.intent.pending then return false end
 local color=Swatches.at(self.petId,self:appearance(),self.channel,id,stage);if not color then return false end
 self.inspected={id=id,stage=stage,petId=self.petId,channel=self.channel}
 self:paintSwatches(true);self:layout();return true
end
function View:chooseNotch(id,stage)
 if not self.shade.Visible or self.page~="palette"or self.tab~="hue"or self.confirmation
  or not self.bars[id]or type(stage)~="number"or stage%1~=0 or stage<0 or stage>5 then return false end
 -- A displayed notch is a color reference. Every notch uses one fruit on top
 -- of the current committed count; zero is never a reset command.
 return self:chooseItem(id)
end
function View:compactSwatches()
 local size=self.shade.AbsoluteSize;local pad=if size.Y<280 then 8 else 16
 return self.page=="palette"and self.tab=="hue"and not self.confirmation and not self.assignment and size.Y<420 and math.min(640,size.X-16)-pad*2>=560
end
function View:paintSwatches(visible)
 local counts=self:counts();local appearance=self:appearance()
 local compact=self:compactSwatches();local detail="Choose a colour to use one jar."
 self.inspection.Visible=visible
 self.inspection.Text=detail
 for id,bar in pairs(self.bars)do
  local reason=self:reason(id)
  bar.row.Visible=visible;bar.savedCopy=reason or tostring(counts[id]).."/5";bar.value.Text=bar.savedCopy
  local stock=(self.state.hueInventory or {})[id]or 0;local stockCopy=tostring(stock)..(if stock==1 then " jar"else " jars");bar.stockCopy=reason or stockCopy
  bar.row:SetAttribute("AccessibleLabel",names[id].." · "..stockCopy.." · Current "..counts[id].."/5"..(if reason then " · "..reason else ""))
  for _,tick in ipairs(bar.ticks)do local stage=tick:GetAttribute("DoseStage")
   local color=if stage==0 then Color3.new(1,1,1)else Swatches.at(self.petId,appearance,self.channel,id,stage)
   local inspected=self.inspected and self.inspected.petId==self.petId and self.inspected.channel==self.channel and self.inspected.id==id and self.inspected.stage==stage
   tick:SetAttribute("SwatchColor",color);tick.BackgroundColor3=color;tick.BackgroundTransparency=0;tick:SetAttribute("Filled",stage<=counts[id]);tick:SetAttribute("SavedStage",stage==counts[id]);tick:SetAttribute("Inspected",inspected==true)
   tick:SetAttribute("AccessibleLabel",names[id].." "..stage..(if stage==counts[id]then " · Current"else "")..(if reason then " · "..reason else " · Use one: "..counts[id].." to "..math.min(5,counts[id]+1)))
   tick.Interactable=not self.intent.pending and reason==nil
   -- Clear keyline on Citrus and Ink; saved stage and inspection are independent.
   local stroke=tick:FindFirstChildWhichIsA("UIStroke")
   if stroke then stroke.Color=if stage==counts[id]then Art.Ink else Color3.fromHex("#647F87");stroke.Thickness=if stage==counts[id]then 3 else 1;stroke.Transparency=0 end
   tick.TextColor3=swatchInk(color)
   tick:SetAttribute("SwatchInk",tick.TextColor3)
   tick.Text=tostring(stage)
   for _,part in ipairs(tick.SavedCheck:GetChildren())do part.Visible=stage==counts[id];part.BackgroundColor3=tick.TextColor3 end
   if inspected then
    detail=(if stage==counts[id]then "Saved"else "Preview · Unapplied").." · "..names[id].." stage "..stage
     ..(if((self.state.hueInventory or {})[id]or 0)==0 then " · 0 in inventory"else " · Inspect only")
    self.inspection.Text=if compact then (if stage==counts[id]then "Saved "elseif self.machine then ""else "Preview ")..Hues.ById[id].name.." "..stage else detail
   end
  end
 end
 self.inspection:SetAttribute("AccessibleLabel",detail)
end
local function layoutBar(bar,x,y,width,compactSpacing)
 bar.value.Text=if compactSpacing then bar.stockCopy else bar.savedCopy
 Art.type(bar.label,"Action");Art.type(bar.value,"Counter")
 local valueW=math.max(54,Art.textWidth(bar.value)+4)
 local stacked=valueW>width*.52
 local labelW=if stacked then math.max(1,width-16)else math.max(1,width-valueW-24)
 local labelH=Art.textHeight(bar.label,labelW,22)
 if stacked then valueW=math.max(1,width-16)end
 local valueH=Art.textHeight(bar.value,valueW,22)
 local header=if stacked then labelH+valueH+4 else math.max(labelH,valueH)
 local columns=math.clamp(math.floor((width-12)/48),1,6)
 local cell=(width-16-(columns-1)*4)/columns;local rows=math.ceil(#bar.ticks/columns)
 local gap=if compactSpacing then 4 else 8
 local height=header+rows*44+(rows-1)*4+(if compactSpacing then 12 else 16)
 place(bar.row,x,y,width,height);place(bar.label,8,3,labelW,labelH);place(bar.value,width-valueW-8,if stacked then labelH+7 else 3,valueW,valueH)
 for i,tick in ipairs(bar.ticks)do Art.type(tick,"Counter");place(tick,8+((i-1)%columns)*(cell+4),header+gap+math.floor((i-1)/columns)*48,cell,44)end
 return height
end
function View:reason(id)
 local count=(self.state.hueInventory or {})[id]or 0
 if not self:owned(self.petId)then return "Choose an owned pet"end
 local c=self:counts()
 if id~="reset"and c[id]>=5 then return Hues.ById[id].name.." is maxed"end
 if count<1 then return if id=="reset"then "No Reset Hue"else "No "..names[id]end
 if id=="reset"then return if nonzero(c)then nil else "Original"end
 return if c[id]>=5 then "Max"else nil
end
function View:chooseItem(id)
 if not self:canCustomize()then return false end
 if self.intent.pending or self:reason(id)then return false end
 local r=self.state.pendingHueResult
 if r then self.page="receipt";self.confirmation=nil;self:refresh();return false end
 self.confirmReturn={scroll=self.body.CanvasPosition,target=self.jars[id].button};self.confirmation={itemId=id,petId=self.petId,channel=self.channel};self.body.CanvasPosition=Vector2.zero;self.epoch+=1;self:refresh();return true
end
function View:useResult()
 if self.itemReveal:consumeSkipInput()or self.itemReveal:skip()then return false end
 self.itemReveal:clear()
 local r=self.state.pendingHueResult;if not r or self.intent.pending then return false end
 local kind=LookEgg.kind(r.itemId)
 if kind=="finish"then
  -- Use now: one jar on the pet being customized, straight from the result; land on Finish.
  self.page="palette";self.tab="finish";self.epoch+=1
  local ok=self.intent:finishUse(self.petId,r.itemId,r.id);self:refresh();return ok
 elseif kind=="charm"then
  -- Wear on {pet}: the charm is already owned (saved with the egg). Two writes: the wear is a
  -- plain preference that can be retried, and the store acknowledges the result (plan R9).
  local shape=LookEgg.shape(r.itemId)
  if not self:canCustomize()or not self:shapeSelectionsEnabled()then return false end
  self.page="palette";self.tab="charm";self.epoch+=1
  self:requestCharm(true,shape)
  local ok=self.intent:store(r.id);if ok then self.storeOperation=self.intent.pending.value.id end
  self:refresh();return ok
 end
 self.page="palette";self.tab="pet";self.selectTarget=true;self.body.CanvasPosition=Vector2.zero;self.epoch+=1
 self.assignment={itemId=r.itemId,pendingResultId=r.id};self.confirmation=nil;self:refresh()
 self:openPetsSelector(names[r.itemId]);return true
end
function View:requestLegacy(id)
 if not self:canCustomize()then return false end
 if self.intent.pending then return false end
 self.confirmation={legacyItem=id};self:refresh();return true
end
function View:cancelConfirmation()
 if self.intent.pending then return false end
 local decision=self.confirmation;local pendingResult=decision and decision.pendingResultId
 self.confirmation=nil;self.selectTarget=false
 if pendingResult then self.page="palette";self.tab="hue";self.assignment={itemId=decision.itemId,pendingResultId=pendingResult};self.resultDraft=nil end
 self:refresh();if self.confirmReturn then self.body.CanvasPosition=self.confirmReturn.scroll;GuiService.SelectedObject=self.confirmReturn.target;self.confirmReturn=nil end;self.epoch+=1;return true
end
function View:shapeSelectionsEnabled()
 local remotes=game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
 return if self.options.shapeSelectionsEnabled then self.options.shapeSelectionsEnabled()==true else CharmCatalog.SelectionsEnabled==true and remotes~=nil and(remotes:GetAttribute("PetCharmVersion")or 0)>=CharmCatalog.Version
end
function View:requestCharm(visible,shape)
 if not self:canCustomize()then return false end
 local id=self.petId;local pending=self.charmRequests[id]
 if pending then
  if not pending.retry or not self.options.charm then return false end
  pending.retry=false;self.options.charm(id,pending.visible,pending.shape,pending.seq,pending.shapeVersion)
 else
  if not self.options.charm then return false end
  local shapeVersion=if shape~=nil then CharmCatalog.Version else nil
  local operation=self.options.charm(id,visible,shape,nil,shapeVersion)
  if type(operation)~="table"or type(operation.seq)~="number"then return false end
  pending={petId=id,visible=visible,shape=shape,shapeVersion=shapeVersion,expectedShape=shape or self:appearance().charmShape or "dot",seq=operation.seq};self.charmRequests[id]=pending
 end
 self:queueCharmTimeout(pending)
 self:refresh();return true
end
function View:queueCharmTimeout(pending)
 pending.waitEpoch=(pending.waitEpoch or 0)+1;local epoch=pending.waitEpoch
 local delay=self.options.delay or task.delay;delay(8,function()
  if self.destroyed or self.charmRequests[pending.petId]~=pending or pending.waitEpoch~=epoch then return end
  pending.retry=true;self:refresh()
 end)
end
function View:toggleCharm()
 if self.intent.pending then return false end
 return self:requestCharm(self:appearance().charmVisible==false)
end
function View:selectCharm(shape)
 if self.intent.pending or not self:shapeSelectionsEnabled()or not CharmCatalog.known(shape)then return false end
 return self:requestCharm(self:appearance().charmVisible~=false,shape)
end
function View:selectDot()return self:selectCharm("dot")end
function View:charmResult(packet)
 if type(packet)~="table"then return false end
 local pending=self.charmRequests[packet.petId]
 if not pending or packet.seq~=pending.seq then return false end
 if packet.status=="Saved"then
  if packet.visible~=pending.visible or(packet.shape~=nil and packet.shape~=pending.expectedShape)then return false end
  self.charmRequests[packet.petId]=nil;self.charmMessage=nil
 elseif packet.status=="Rejected"then
  self.charmRequests[packet.petId]=nil;self.charmMessage="Charm was not saved. Try again."
 elseif packet.status=="Applied"then self:queueCharmTimeout(pending)
 else return false end
 if self.petId==packet.petId then self:refresh()end;return true
end
function View:activate()
 if not self.shade.Visible or not self.action.Visible or not self.action.Interactable or GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox()then return false end
 for _,reveal in ipairs({self.itemReveal,self.materialPanel.reveal,self.toyPanel.reveal,self.featurePanel.reveal})do if reveal:consumeSkipInput()or reveal:skip()then return false end end
 if self.page=="toyReceipt"then
  local r=self.state.pendingToyResult
  if self.options.firstToyGive and r and self.options.firstToyReady and self.options.firstToyReady(r)then
   return if self.toyIntent and self.toyIntent.status=="Retrying"then self.toyIntent:retry()else self.options.firstToyGive(r)
  end
  if self.toyIntent and self.toyIntent.status=="Retrying"then return self.toyIntent:retry()end
  local pet=self:toyGiveTarget(r)
  return self.toyIntent~=nil and r~=nil and pet~=nil and self.toyIntent:equip(pet,r.toyId,r.id)or false
 end
 if self.page=="toyBuy"then return self.toyIntent and(if self.toyIntent.status=="Retrying"then self.toyIntent:retry()else self.toyIntent:buy())or false end
 if self.page=="featureReceipt"then local r=self.state.pendingFeatureResult;return self.featureIntent and r and(if self.featureIntent.status=="Retrying"then self.featureIntent:retry()else self.featureIntent:ack(r.id))or false end
 if self.page=="featureBuy"then return self.featureIntent and(if self.featureIntent.status=="Retrying"then self.featureIntent:retry()else self.featureIntent:buy())or false end
 if not self.shade.Visible or not self.action.Visible or not self.action.Interactable then return false end
 self.itemReveal:cancel()
 if self.materialIntent and self.materialIntent.pending and self.materialIntent.status=="Retrying"and(self.page=="materialReceipt"or self.page=="materialBuy"or self.tab=="materials")then return self.materialIntent:retry()end
 if self.page=="materialReceipt"then
  local result=self.state.pendingMaterialResult
  return self.materialIntent and result and self.materialIntent:ack(result.id)or false
 elseif self.page=="materialBuy"then return self.materialIntent and(if self.materialIntent.status=="Retrying"then self.materialIntent:retry()else self.materialIntent:buy())or false
 elseif self.tab=="materials"and self.materialIntent and self.materialIntent.status=="Retrying"then return self.materialIntent:retry()end
 if self.intent.status=="Retrying"then return self.intent:retry()end
 local q=self.confirmation
 if q and not self:canCustomize()and not self:hasHueAssignment()then return false end
 if self.page=="migration"then
  local ok=self.intent:ackMigration();if ok then self.migrationOperation=self.intent.pending.value.id end;return ok
 elseif self.assignment and not q then
  local ok=self.intent:store(self.assignment.pendingResultId);if ok then self.storeOperation=self.intent.pending.value.id end;return ok
 elseif q then
  if q.equipPetId then
   if self.machineSwitching or not self.options.equipPet then return false end
   self.equipTargetId=q.equipPetId;self.equipSaved=nil
   self.machineSwitching=true
   local started=self.options.equipPet(q.equipPetId)==true
   if not started then self.machineSwitching=nil;self.equipTargetId=nil end
   self:refresh();return started
  end
  local ok
  if q.legacyItem then ok=self.intent:legacyRedeem(q.legacyItem)
  elseif q.presetId then ok=self.intent:legacyPreset(self.petId,self.channel,q.presetId)
  else self.eatArmed=q.itemId~="reset";ok=self.intent:use(self.petId,self.channel,q.itemId,q.pendingResultId);self.eatArmed=nil end
  if ok then self.submitted=if self.intent.pending then self.intent.pending.value.id else self.submitted end;return ok
 elseif self.page=="receipt"then
  local r=self.state.pendingHueResult;if not r then return false end
  local ok=self.intent:store(r.id);if ok then self.storeOperation=self.intent.pending.value.id end;return ok
 elseif self.page=="buy"then
  self:close("shop");if self.options.shop then self.options.shop()end;return true
 end
 return false
end
function View:fitPortrait()
 if not self.visual then return end
 local key=tostring(self.viewport.AbsoluteSize)..":"..tostring(self.visual.rigRevision or 0)..":"..tostring(self.visual.featureRevision or 0)..":"..tostring(self.visual.charmVisible)..":"..tostring(self.visual.renderCharmShape)..":"..tostring(self.visual)
 if self.portraitCameraKey==key then return end;self.portraitCameraKey=key
 local box,size=Bounds.get(self.visual);local a=math.max(.1,self.viewport.AbsoluteSize.X/math.max(1,self.viewport.AbsoluteSize.Y));local half=math.tan(math.rad(self.camera.FieldOfView/2))
 local distance=math.max(size.Y*.5/half,size.X*.5/(half*a))+size.Z*.5+.3
 local center=box.Position;self.camera.CFrame=CFrame.lookAt(center+Vector3.new(0,.12,distance*1.10),center)
end
-- Pure (QA v2 R4.3): the look a focused Customize card previews on the pet. Hue: one
-- more fruit on the channel (the original colour / Reset Hue: none); Materials: that
-- finish; Toys: that toy. Nothing is saved.
function View.previewAppearance(base,tab,id,channel)
 -- the colour system's single picks (ColourPanel cards "c:..." and "m:...")
 if ColourPanel.isCard(id)then return ColourPanel.preview(base,id,channel)end
 local a=table.clone(base or {})
 if tab=="hue"then
  local key=if channel=="secondary"then "secondaryDoses"else "mainDoses"
  local counts=if Hues.validCounts(a[key])then table.clone(a[key])else Hues.emptyCounts()
  if id=="original"or id=="reset"or id=="white"then counts=Hues.emptyCounts()
  elseif Hues.ById[id]then counts[id]=math.min(5,counts[id]+1)
  elseif Hues.Mixes[id]then local nextPot=PaintPanel.next(id,counts);if nextPot then counts[nextPot]=math.min(5,counts[nextPot]+1)end end
  a[key]=counts
  if channel=="secondary"and id=="original"then a.secondaryWhite=false
  elseif channel=="secondary"and id=="white"then a.secondaryWhite=true end
 elseif tab=="materials"and MaterialCatalog.known(id)then a.finish=id
 elseif tab=="finish"then
  -- Preview one more jar (or Back to original: both axes) on the pet; nothing is saved.
  local row={sheen=a.sheen or 0,jelly=a.jellyStage or 0}
  if id=="original"then row.sheen,row.jelly=0,0
  elseif id=="originalSheen"then row.sheen=0 elseif id=="originalJelly"then row.jelly=0
  else local after=require(Shared.LookEggCatalog).step(row,id);if after then row=after end end
  a.sheen,a.jellyStage=row.sheen,row.jelly
 elseif tab=="toys"and ToyCatalog.known(id)then a.toyId=id end
 return a
end
-- The id of the focused chrome card, or nil.
function View:focusedCardId()
 local item=(self.focusables or {})[self:focusIndex()]
 return item and item.id or nil
end
-- A toy beside the pet (card previews and the pane): the toy at the pet's right foot,
-- a little in front, sized to the pet like the garden's personal toy.
function View.placeToy(world,visual,toyId)
 if not ToyCatalog.known(toyId)or toyId==ToyCatalog.Default then return nil end
 local Toys=require(script.Parent.PetToyGeometry)
 local box,size=Bounds.get(visual)
 local handle=Toys.create(world,toyId,math.max(.1,size.Y))
 if not handle then return nil end
 handle:pivot(CFrame.new())
 local _,extent=handle.model:GetBoundingBox()
 local at=box.Position+Vector3.new(size.X*.38,-size.Y*.5+extent.Y*.5,size.Z*.35)
 handle:pivot(CFrame.new(at)*CFrame.Angles(0,math.rad(-20),0))
 return handle
end
function View:placePortraitToy()
 -- QA v775 note 8: the pane's pet plays with the focused toy (PetPlayVisual's preview
 -- loop), so the toy is in its hands and no still copy stands at its feet.
 local wanted=if self.visual and self.portrait.Visible and self:chromeActive()and self.tab=="toys"and self.visual.personalPreview~=true and self.visual.holdToyAlways~=true then self:focusedCardId()else nil
 local current=self.portraitToy
 local key=tostring(wanted)..":"..tostring(self.visual)..":"..tostring(self.visual and self.visual.rigRevision)
 if current and current.key==key then return end
 if current and current.handle then current.handle:destroy()end
 self.portraitToy=nil
 if wanted then
  local ok,handle=pcall(View.placeToy,self.world,self.visual,wanted)
  self.portraitToy={key=key,handle=if ok then handle else nil}
 end
end
function View:paintPortrait()
 if not self.portrait.Visible then self:placePortraitToy();return end
 local a=self:appearance();local key=self.petId
 -- Focusing a Charm card previews it at once (None hides the charm); nothing is saved.
 if self:chromeActive()and self.tab=="charm"and self.charmFocusId then
  if self.charmFocusId=="none"then a.charmVisible=false else a.charmVisible=true;a.charmShape=self.charmFocusId end
 end
 -- QA v2 R4.3: so does a colour, finish or toy card (not while a fruit is being eaten).
 if self:chromeActive()and(self.tab=="hue"or self.tab=="materials"or self.tab=="finish"or self.tab=="toys")and not self.fruitEating.active and not self.eatingReady and not self.intent.pending then
  local id=self:focusedCardId()
  if id then a=View.previewAppearance(a,self.tab,id,self.channel)end
 end
 if not self.visual or self.visualId~=key then
  if self.visual then self.visual:destroy()end
  self.visual=Factory.new(self.world,Vector3.zero,Pets.byId[self.petId],nil,a);self.visualId=key
  local visual=self.visual
  visual.onRigChanged=function()if not self.destroyed and self.visual==visual then self:fitPortrait()end end
 end
 self.visual.reducedEffects=GuiService.ReducedMotionEnabled or(self.options.reduceEffects and self.options.reduceEffects()==true)or false
 -- QA v775 note 8: tapping a toy card previews the pet playing with it (a loop of the garden clip).
 -- v850 phone notes: the play clip put the toy inside the pet's body. The Toys screen now
 -- shows the pet holding the focused toy with the garden's own grip (Play.renderHeld).
 local holding=self:chromeActive()and self.tab=="toys"and not self.fruitEating.active and not self.boundedEating
 self.visual.personalPreview=false;self.visual.holdToyAlways=holding
 -- v816 Toys screen: switching toys fades the playing pet back in over 0.15 s (a cut under
 -- Reduced Motion, where the clip already holds its play pose as a still).
 local toyKey=if holding then tostring(self:focusedCardId())else nil
 if toyKey~=self.previewToyKey then
  local switched=self.previewToyKey~=nil and toyKey~=nil;self.previewToyKey=toyKey
  local fade=switched and not(GuiService.ReducedMotionEnabled or self.visual.reducedEffects==true)
  if fade then
   self.viewport.ImageTransparency=.7
   game:GetService("TweenService"):Create(self.viewport,TweenInfo.new(View.ToyFadeTime,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{ImageTransparency=0}):Play()
  else self.viewport.ImageTransparency=0 end
  self.viewport:SetAttribute("ToyFade",fade)
 end
 if self.visual.applyAppearance then self.visual:applyAppearance(a)end;self.visual:update(0);self:fitPortrait();self:placePortraitToy();self:syncPortraitClock()
end
-- QA v2 R4.3: each visible Hue / Materials / Toys card shows the pet with that colour,
-- finish or toy (CardPreviewCache: lazy, cached, bounded). Runs on the portrait clock.
function View:pumpCardPreviews()
 -- "finish" is the Materials tab since the colour system: left out, all its tiles were blank white (2026-12-19)
 if not self:chromeActive()or not self.chromeGrid or(self.tab~="hue"and self.tab~="materials"and self.tab~="finish"and self.tab~="toys")or self.boundedEating then
  self.cardPreviews:detachAll();return
 end
 local grid=self.chromeGrid
 local windowY=grid.AbsolutePosition.Y;local windowH=grid.AbsoluteWindowSize.Y
 if windowH<=0 then windowH=grid.AbsoluteSize.Y end
 local base=self:appearance();local pet=Pets.byId[self.petId];local tab=self.tab
 local cards={}
 for _,item in ipairs(self.focusables or {})do
  local b=item.button;local parts=b:FindFirstChild("CardParts");local swatch=parts and parts:FindFirstChild("Swatch")
  if swatch then
   local look=View.previewAppearance(base,tab,item.id,self.channel)
   local toy=if tab=="toys"then item.id else nil
   table.insert(cards,{holder=swatch,key=tab..":"..CardPreviews.key(self.petId,item.id,look)..":"..tostring(toy),
    visible=b.Visible and CardPreviews.visible(b.AbsolutePosition.Y,b.AbsoluteSize.Y,windowY,windowH),
    build=function()
     return CardPreviews.buildPet(pet,look,if toy then 1.05 else .95,if toy then function(world,visual)return View.placeToy(world,visual,toy)end else nil)
    end})
  end
 end
 self.cardPreviews:pump(cards,function(holder)
  for _,child in ipairs(holder:GetChildren())do if string.match(child.Name,"^Icon_")then child.Visible=false end end
 end)
end
-- QA v2 R4.4: the free "Original colour" card. The first press arms it (3 s), the
-- second sends the server-validated hueClear for this pet and channel.
function View:sendWhite(petId,on)
 local token={on=on,at=os.clock()}
 self.whitePending=self.whitePending or {};self.whitePending[petId]=token;self.whiteSentAt=token.at
 self.options.whiteSecond(petId,on)
 -- Redraw when the optimistic choice expires, so the chip shows the saved state.
 local delay=self.options.delay or task.delay
 delay(5.05,function()if self.whitePending and self.whitePending[petId]==token and not self.destroyed and self.shade.Visible then self:layout()end end)
end
function View:chooseWhite(on)
 if not self:canCustomize()or self.intent.pending or not self.options.whiteSecond then return false end
 local petId=self.petId
 if self:whiteChoice(petId)==on and not(on and nonzero(self:counts()))then return false end
 -- Code review: the server drops a request inside 0.25 s without a reply, so throttle here too.
 if self.whiteSentAt and os.clock()-self.whiteSentAt<.3 then return false end
 -- White on a dyed second colour clears the jars first (the free Original colour action).
 if on and nonzero(self:counts())then
  self.clearConfirm=nil
  if not self.intent:clear(petId,"secondary")then return false end
 end
 self:sendWhite(petId,on)
 self:layout();return true
end
function View:clearColour()
 if not self:canCustomize()or self.intent.pending then return false end
 if self.channel=="secondary"and not nonzero(self:counts())and self:whiteChoice(self.petId)then return self:chooseWhite(false)end
 if not nonzero(self:counts())then return false end
 local armed=self.clearConfirm
 if armed and armed.petId==self.petId and armed.channel==self.channel and os.clock()<armed.untilTime then
  self.clearConfirm=nil
  local ok=self.intent:clear(self.petId,self.channel)
  if ok and self.channel=="secondary"and self:whiteChoice(self.petId)and self.options.whiteSecond then
   self:sendWhite(self.petId,false)
  end
  self:layout();return ok
 end
 -- Round 3 (Spencer: a confirmation dialog for anything we need to confirm): the reset asks in
 -- ConfirmDialog; its yes opens the old confirm window for this pet and channel and runs again,
 -- so every check above runs on the state at that moment.
 local petId,channel=self.petId,self.channel
 local Confirm=require(script.Parent.ConfirmDialog)
 self.confirmHandle=Confirm.ask({tone="danger",title=UICopy.get("confirm.resetTitle"),line=UICopy.get("confirm.resetLine"),
  confirm=UICopy.get("confirm.resetYes"),
  onConfirm=function()
   self.confirmHandle=nil
   if self.destroyed or not self.shade.Visible or self.petId~=petId or self.channel~=channel then return end
   self.clearConfirm={petId=petId,channel=channel,untilTime=os.clock()+View.ClearConfirmSeconds}
   self:clearColour()
   self.clearConfirm=nil -- code review: never leave the reset armed if it stopped early
  end,onCancel=function()self.confirmHandle=nil end})
 return self.confirmHandle~=nil
end
function View:stopPortraitClock()
 if self.previewFeedback then self.previewFeedback:cancel()end
 if self.portraitClock then self.portraitClock:Disconnect();self.portraitClock=nil end
end
function View:syncPortraitClock()
 local wanted=not self.destroyed and self.shade.Visible and not self.confirmation and((self.portrait.Visible and self.visual~=nil)or self.tab=="pet")
 if not wanted then self:stopPortraitClock();return end
 if self.portraitClock then return end
 self.portraitClock=game:GetService("RunService").RenderStepped:Connect(function(dt)
  if self.destroyed or not self.shade.Visible or self.confirmation or(not self.portrait.Visible and self.tab~="pet")then self:stopPortraitClock();return end
  if GuiService.MenuIsOpen or(self.options.audio and self.options.audio.deviceActive==false)then return end
  self:updateGrid(math.min(dt,.1))
  self:pumpCardPreviews()
  local visual=self.visual;if not self.portrait.Visible or not visual or visual.destroyed then return end
  self.previewFeedback=self.previewFeedback or require(script.Parent.PreviewFeedback).new()
  local reduced=GuiService.ReducedMotionEnabled or(self.options.reduceEffects and self.options.reduceEffects()==true)or false
  local idle=require(script.Parent.PreviewFeedback).pointerIdle()
  self.previewFeedback:step(os.clock(),idle and not reduced and not self.fruitEating.active,visual)
  if visual.reducedEffects~=reduced then visual.reducedEffects=reduced;visual.poseDirty=true;visual:update(0)end
  if not reduced then visual.cosmeticTime=os.clock();visual:update(math.min(dt,.1))end
  if self.fruitEating.active then
   if self.fruitEating.token.binding~=self:eatingBinding()then self.fruitEating:cancel();if self.boundedEating then self:close("receipt-finished",true);return end end
   if self.fruitEating.active and not self.fruitEating:step(math.min(dt,.1))and self.boundedEating then self:close("receipt-finished",true);return end
  end
 end)
end
function View:refresh()
 self.state=self.intent.state or self.state
 if self.shade.Visible and self.eatArmed and self.intent.pending then self.submitted=self.intent.pending.value.id;self.eatingProof:capture(self.intent.pending,self.state,self:eatingBinding())end
 if self.shade.Visible then
  local receipt=self.intent.receipt or self.state.lastHueResult
  local token=self.eatingProof:take(receipt,self.state,self:eatingBinding())
  if token then self.eatingReady=token;self.boundedEating=not self:canCustomize()end
 end
 if self.intent.status=="Rejected"then self.eatingProof:cancel()end
 for _,entry in ipairs({{self.toyIntent,"toy"},{self.featureIntent,"feature"}})do local intent,kind=entry[1],entry[2]
  if self.shade.Visible and intent and intent.pending and intent.pending.action==kind.."Buy"then self[kind.."PurchaseInFlight"]=intent.pending.value.id end
 end
 if self.shade.Visible and self.materialIntent and self.materialIntent.pending and self.materialIntent.pending.action=="materialBuy"then self.materialPurchaseInFlight=self.materialIntent.pending.value.id end
 if self.shade.Visible and self.intent.pending and self.intent.pending.action=="hueBuy"then self.purchaseInFlight=self.intent.pending.value.id end
 for id,request in pairs(self.charmRequests)do
  if request.retry and self.options.appearance then
   local saved=self.options.appearance(id)
   if saved and saved.charmVisible==request.visible and(saved.charmShape==nil or saved.charmShape==request.expectedShape)then self.charmRequests[id]=nil end
  end
 end
 local receipt=self.intent.receipt
 if not self.intent.pending and receipt then
  if self.submitted==receipt.id then
   self.confirmation=nil;self.selectTarget=false;self.submitted=nil;self.resultDraft=nil
   if receipt.action=="hueLegacyRedeem"then self.page="receipt"end
  end
  if self.migrationOperation==receipt.id then self.migrationOperation=nil;self.page=if self.state.pendingHueResult then "receipt"else self.afterMigrationPage or "palette"end
  if self.storeOperation==receipt.id then self.storeOperation=nil;self:close(if self.backAfterStore then "back"else "stored");return end
 end
 self:noteNewItems()
 if not self.shade.Visible then return end
 self:storePending()
 local r=self.state.pendingHueResult
 local materialResult=self.state.pendingMaterialResult;local toyResult=self.state.pendingToyResult;local featureResult=self.state.pendingFeatureResult
 -- Round 3: the result card's × stored its result; once it has landed, back to where the hatch
 -- came from (Hatch eggs), not the Customize page the receipt would settle on.
 if self.backAfterStore and not self.state[self.backAfterStore]then self.backAfterStore=nil;self:close("back");return end
 if self.toyAssignment and not self:hasToyAssignment()then self.toyAssignment=nil end
 if self.featureAssignment and not self:hasFeatureAssignment()then self.featureAssignment=nil end
 for _,entry in ipairs({{"toy",toyResult,"toys"},{"feature",featureResult,"features"}})do
  if entry[2]and self.page==entry[1].."Buy"then self.page=entry[1].."Receipt"end
  if self.page==entry[1].."Receipt"and not entry[2]then self.page="palette";self.tab=entry[3]end
 end
 if self.materialAssignment and(not materialResult or materialResult.id~=self.materialAssignment.resultId or materialResult.finishId~=self.materialAssignment.finishId)then self.materialAssignment=nil end
 if materialResult and self.page=="materialBuy"then self.page="materialReceipt"end
 if self.page=="materialReceipt"and not materialResult then self.page="palette";self.tab="materials"end
 if r and self.page=="buy"then self.page="receipt"end
 if self.page=="receipt"and not r then self.page="palette"end
 if self.page=="palette"and not self:canCustomize()and not self:hasReceiptAssignment()and not self.boundedEating then
  self:close("receipt-finished",true);return
 end
 local owned=self:owned(self.petId);if not owned then for _,p in ipairs(Pets.collection)do if self:owned(p.id)then self.petId=p.id;owned=true;break end end end
 local migration=self.page=="migration";local customization=self.page=="palette";local hue=customization and self.tab=="hue";local charm=customization and self.tab=="charm";local confirming=self.confirmation~=nil
 self.migrationText.Visible=migration
 if migration then
  local lines={"Your previous colors are safe. Your saved Stars, pets and purchases are unchanged."}
  for _,pet in ipairs(Pets.collection)do local row=self.state.petHues and self.state.petHues[pet.id];local presets=self.state.legacyHuePresets and self.state.legacyHuePresets[pet.id]
   if row and presets and(#(presets.main or {})>0 or #(presets.secondary or {})>0)then
    table.insert(lines,pet.name..": Main Rose "..row.main.rose.."/5 · Tide "..row.main.tide.."/5 · Citrus "..row.main.citrus.."/5 · Iris "..row.main.iris.."/5")
    table.insert(lines,"Previously earned choices: "..#(presets.main or {}).." Main · "..#(presets.secondary or {}).." Secondary. The first new jar locks exchanges on that channel until a Reset Hue.")
   end
  end
  if self.state.legacyHueEgg then table.insert(lines,"Your carried Hue Egg still lets you choose one colour jar, with no charge.")end
  self.migrationText.Text=table.concat(lines,"\n\n")
 end
 self.title.Text=if migration then "Your converted colors"elseif self.assignment then "Choose where to use"elseif confirming then if self.confirmation.itemId=="reset"then "Reset "..channelName(self.channel).." color?"elseif self.confirmation.itemId then "Use one "..names[self.confirmation.itemId].."?"else "Confirm choice"elseif self.page=="receipt"then "A jar for your garden"elseif self.page=="buy"then "Hue Egg"else "Companions"
 if self.page=="receipt"and r then self.title.Text=UICopy.get("hatch.display.wait")
 elseif self.page=="materialReceipt"and materialResult then self.title.Text=UICopy.get("hatch.display.wait")
 elseif self.page=="toyBuy"then self.title.Text="Toy Egg"elseif self.page=="featureBuy"then self.title.Text="Feature Egg"
 elseif self.page=="toyReceipt"and toyResult then self.title.Text=UICopy.get("hatch.display.wait")
 elseif self.page=="featureReceipt"and featureResult then self.title.Text=UICopy.get("hatch.display.wait")end
 self.title:SetAttribute("AccessibleLabel",if customization then "Customize "..Pets.byId[self.petId].name else self.title.Text)
 if self.confirmation and self.confirmation.equipPetId then self.title.Text="Make "..Pets.byId[self.confirmation.equipPetId].name.." active?"end
 self.wallet.Text=tostring(self.state.nectar or 0).." Stars"
 local function visible(n,value)n.Visible=value end
 for _,n in ipairs({self.portrait,self.petName})do visible(n,customization and self.tab~="pet"and not confirming)end
 for _,n in ipairs({self.mainTab,self.secondaryTab,self.channelTitle,self.inventoryTitle})do visible(n,hue and not confirming)end
 if self.assignment then self.inventoryTitle.Visible=false end
 self.mainTab.Visible=hue and not confirming;self.secondaryTab.Visible=hue and not confirming;self.targetChange.Visible=false;self.targetTitle.Visible=customization and not confirming and(self.tab=="pet"or self.selectTarget==true)
 self.machinePickup.Visible=false;self.machineSetDown.Visible=false;self.wallet.Visible=false
 for id,n in pairs(self.targets)do n.Visible=customization and not confirming and (self.tab=="pet"or self.selectTarget==true)and self:owned(id);n.Interactable=not self.intent.pending;Art.tab(n,id==self:activePet(),n.Interactable)
  local preview=self.gridPreviews[id];preview.active.Text=if id==self:activePet()then "✓ Active"elseif self.assignment and id==self.petId then "✓ Recipient"else "";n:SetAttribute("AccessibleLabel",Pets.byId[id].name.." · "..(if id==self:activePet()then "Active"elseif self.assignment then "Choose jar recipient"else "Make active"))end
 Art.tab(self.mainTab,self.channel=="main",not self.intent.pending);Art.tab(self.secondaryTab,self.channel=="secondary",not self.intent.pending)
 self.targetChange.Text=Pets.byId[self.petId].name.." · Change pet";self.petName.Text=Pets.byId[self.petId].name;self.channelTitle.Text=channelName(self.channel)
 local counts=self:counts();local stock=0
 self:paintSwatches(hue and not confirming and not self.assignment)
 for _,id in ipairs(ids)do local j=self.jars[id];local quantity=(self.state.hueInventory or {})[id]or 0;stock+=quantity
  j.button.Visible=hue and not confirming and not self.assignment and quantity>0;j.quantity.Text="×"..quantity;j.reason.Text=self:reason(id)or "Use";j.button.Interactable=not self.intent.pending and self:reason(id)==nil and not confirming
  j.button:SetAttribute("DisabledReason",self:reason(id));Art.control(j.button,false,j.button.Interactable)
 end
 self.empty.Visible=hue and not confirming and not self.assignment and stock==0
 self.charmTitle.Visible=charm and not confirming
 local a=self:appearance();local charmPending=self.charmRequests[self.petId]
 local known=CharmCatalog.known(a.charmShape or "dot");local enabled=self:shapeSelectionsEnabled()
 self.charmTitle.Text=if known then "A floating "..CharmCatalog.ById[a.charmShape or "dot"].name..", colored by Secondary."else "Your saved charm shows as a Snowflake here. Its original shape is preserved."
 for id,node in pairs(self.shapes)do
  node.Visible=charm and not confirming and(enabled or id==CharmCatalog.renderShape(a.charmShape));node.Interactable=enabled and not charmPending
  local icon=self.shapeIcons[id];local tint=Palette.resolve(self.petId,a).secondary;icon.form.BackgroundColor3=tint;local edge=icon.form:FindFirstChild("RingEdge");if edge then edge.Color=tint end
  local tileColor=if tint.R*.2126+tint.G*.7152+tint.B*.0722>.5 then Color3.fromHex("#173D36")else Color3.fromHex("#F8F2DF")
  Art.bind(icon.tile,{BackgroundColor3=function()return tileColor end})
  local selected=known and id==(a.charmShape or "dot");node.Text="";icon.label.Text=CharmCatalog.ById[id].name;icon.check.Visible=selected;Art.control(node,selected,node.Interactable)
  node:SetAttribute("AccessibleLabel",CharmCatalog.ById[id].name.." charm · Secondary tint"..(if selected then " · Selected"else ""))
 end
 self.receipt.Visible=self.page=="receipt";self.receiptArt.Visible=self.receipt.Visible;self.receiptDetail.Visible=self.receipt.Visible;self.useNow.Visible=self.receipt.Visible
 if r and self.receipt.Visible then
  local lookKind=LookEgg.kind(r.itemId);local petName=Pets.byId[self.petId]and Pets.byId[self.petId].name or "your pet"
  self.receipt.Text=if lookKind=="charm"then UICopy.get("hatch.look.charmOwned")
   elseif lookKind=="finish"then tostring(r.inventoryAfter or 1).." in inventory · "..UICopy.get("hatch.display.finish")
   else tostring((self.state.hueInventory or {})[r.itemId]or r.inventoryAfter or 1).." in inventory · choose a pet and channel"..(if r.itemId=="reset"then " to reset."else ".")
  self.useNow.Text=if lookKind=="charm"then UICopy.get("hatch.look.wearOn",{pet=petName})else UICopy.get("hatch.look.useNow")
  self.itemReveal:show(r,self.purchaseInFlight==r.id);self.purchaseInFlight=nil
 end
 self.legacyTitle.Visible=self:canCustomize()and self.state.legacyHueEgg~=nil and not confirming and self.tab=="hue"
 for _,n in pairs(self.legacyButtons)do n.Visible=self.legacyTitle.Visible;n.Interactable=not self.intent.pending end
 self.quote.Visible=confirming or self.assignment~=nil or self.page=="buy";self.resultSwatch.Visible=confirming and not(self.confirmation.legacyItem or self.confirmation.presetId or self.confirmation.equipPetId)
 local q=self.confirmation
 if q then
  if q.equipPetId then self.quote.Text="Make "..Pets.byId[q.equipPetId].name.." your active pet?\n"..Pets.byId[self.petId].name.." returns to your collection after the save.\nNo Stars or jars are used."
  elseif q.legacyItem then self.quote.Text="Exchange your carried Hue Egg for one "..names[q.legacyItem].."? This choice is saved once."
  elseif q.presetId then self.quote.Text="Restore "..q.name.." on "..Pets.byId[self.petId].name.."'s "..channelName(self.channel).."? This uses your previous-color exchange, with no jar cost."
  else
   local nextCounts=countsCopy(counts);local item=q.itemId;local quantity=(self.state.hueInventory or {})[item]or 0
   if item=="reset"then
    nextCounts=Hues.emptyCounts();local erased={};for _,hue in ipairs(Hues.Order)do if counts[hue.id]>0 then table.insert(erased,hue.name.." "..counts[hue.id].."/5")end end
    self.quote.Text=Pets.byId[self.petId].name.." · "..channelName(self.channel).."\nReset "..channelName(self.channel).." color?\nErase "..table.concat(erased," and ").."\n1 of "..quantity.." jars · stock "..quantity.." → "..math.max(0,quantity-1)
   else
    nextCounts[item]=math.min(5,nextCounts[item]+1);self.quote.Text=Pets.byId[self.petId].name.." · "..channelName(self.channel).."\nUse "..names[item].."?\n"..Hues.ById[item].direction.." "..counts[item].."/5 → "..nextCounts[item].."/5\n1 of "..quantity.." jars · stock "..quantity.." → "..math.max(0,quantity-1)
   end
   local proposed=table.clone(a);proposed[if self.channel=="main"then "mainDoses"else "secondaryDoses"]=nextCounts
   local resolved=Palette.resolve(self.petId,proposed);self.resultSwatch.BackgroundColor3=resolved[if self.channel=="main"then "body"else "secondary"]
   local prior=self.state.legacyHuePresets and self.state.legacyHuePresets[self.petId]
   local row=self.state.petHues and self.state.petHues[self.petId]
   if item~="reset"and prior and #(prior[self.channel]or {})>0 and not(row and row.legacyLocked and row.legacyLocked[self.channel])then
    self.quote.Text..="\nThis first new jar locks previously earned exchanges on this channel until Reset Hue."
   end
  end
 elseif self.assignment then self.quote.Text=if self.tab=="pet"then "Choose a pet."else "Choose Main or Secondary."
 elseif self.page=="buy"then
  local Next=require(script.Parent.NextItemText);local odds={}
  for _,id in ipairs(Hues.RollOrder)do table.insert(odds,names[id].." "..require(Shared.OddsText).format(1/#Hues.RollOrder))end
  self.quote.Text=tostring(Hues.Cost).." Stars · one saved jar\n"..(if Next.restricted(self.state)then Next.line("hue",self.state)else table.concat(odds," · ")).."\nStore any result. Duplicate jars stack."
 end
 local decision=confirming and q.itemId~=nil
 for _,node in ipairs({self.confirmTarget,self.confirmDelta,self.confirmStock,self.confirmWarning})do node.Visible=decision end
 if decision then
  local lines=string.split(self.quote.Text,"\n")
  self.confirmTarget.Text=lines[1];self.confirmTarget:SetAttribute("AccessibleLabel",self.quote.Text)
 self.confirmDelta.Text=if q.itemId=="reset"then "Restore "..(if self.channel=="main"then "white Main"else "grey Secondary")else Hues.ById[q.itemId].name.." "..counts[q.itemId].." → "..math.min(5,counts[q.itemId]+1)
 local stock=(self.state.hueInventory or {})[q.itemId]or 0
 self.confirmStock.Text=tostring(stock)..(if stock==1 then " jar"else " jars").." → "..math.max(0,stock-1)
  self.confirmWarning.Text=if q.itemId=="reset"then lines[3]or ""else lines[5]or ""
  self.confirmWarning.Visible=self.confirmWarning.Text~="";self.quote.Visible=false
 end
 self.presetTitle.Visible=false
 for _,n in pairs(self.presetButtons)do n.Visible=false end
 local presets=self.state.legacyHuePresets and self.state.legacyHuePresets[self.petId];local p=self.state.petHues and self.state.petHues[self.petId]
 if self:canCustomize()and hue and not confirming and presets and not(p and p.legacyLocked and p.legacyLocked[self.channel])then
  for _,preset in ipairs(presets[self.channel]or {})do
   self.presetTitle.Visible=true;local id=preset.id;local n=self.presetButtons[id]
   if not n then n=button(self.body,"Preset_"..id,preset.name,function()self.confirmation={presetId=id,name=preset.name};self:refresh()end);self.presetButtons[id]=n end
   n.Visible=true;n.Interactable=not self.intent.pending
  end
 end
 self.status.Text=if self.exitMessage then self.exitMessage elseif self.useMessage then self.useMessage elseif self.saveNotice then self.saveNotice.detail elseif self.charmMessage and charm then self.charmMessage elseif self.intent.pending and self.intent.status~="Retrying"then ""elseif self.intent.status=="Saved"then ""else self.intent.message or "";self.status.Visible=self.status.Text~=""
 self.action.Visible=migration or self.assignment~=nil or confirming or self.page=="receipt"or self.page=="buy"or self.intent.status=="Retrying"
 self.cancel.Visible=confirming
 self.action.Text=if migration then "Continue"elseif self.intent.status=="Retrying"then "Try again"elseif confirming then if q.itemId=="reset"then "Reset "..channelName(self.channel)elseif q.itemId then "Use one"else "Confirm"elseif self.assignment then "Store"elseif self.page=="receipt"then "Store"elseif self.page=="buy"then "Back to Hue Egg"else ""
 local reason=q and q.itemId and self:reason(q.itemId)
 self.action.Interactable=self.action.Visible and(if self.intent.status=="Retrying"then true else not self.intent.pending and not reason and self.intent:ready(if confirming and not q.legacyItem then self.petId else nil))
 self.cancel.Interactable=not self.intent.pending;self.useNow.Interactable=not self.intent.pending
 if self.confirmation and self.confirmation.equipPetId then self.action.Text=if self.machineSwitching then "Saving…"else "Make active";self.action.Interactable=not self.machineSwitching end
 Art.control(self.action,true,self.action.Interactable);Art.control(self.cancel,false,self.cancel.Interactable)
 self.targetTitle.Text=if self.assignment then "Choose the recipient for "..names[self.assignment.itemId]else "Your companions"
 local hasOwned=false;for id in pairs(self.targets)do if self:owned(id)then hasOwned=true;break end end
 self.targetTitle.Visible=customization and not confirming and self.tab=="pet"and(self.assignment~=nil or not hasOwned)
 if self.toyAssignment then self.targetTitle.Visible=customization and self.tab=="pet";self.targetTitle.Text="Choose a pet for "..ToyCatalog.ById[self.toyAssignment.toyId].name end
 if self.featureAssignment then self.targetTitle.Visible=customization and self.tab=="pet";self.targetTitle.Text="Choose a pet for "..FeatureCatalog.ById[self.featureAssignment.featureId].name end
 if self.materialAssignment then self.targetTitle.Visible=customization and self.tab=="pet";self.targetTitle.Text="Choose a pet for "..MaterialCatalog.ById[self.materialAssignment.finishId].name end
 self.eggsButton.Visible=customization and self.tab=="pet"and not confirming and self:canCustomize()
 if not hasOwned and self.targetTitle.Visible then self.targetTitle.Text="No companion yet. Play your first rounds to meet your Bear."end
 local materialMode=if self.page=="materialReceipt"then "receipt"elseif self.page=="materialBuy"then "buy"elseif customization and self.tab=="materials"and not confirming then "choices"else nil
 self.materialPanel:refresh(self.state,self.petId,materialMode,materialResult and self.materialPurchaseInFlight==materialResult.id)
 -- the colour system draws its own Shine cards (ColourPanel) in place of the finish jars
 self.finishPanel:refresh(self.state,self.petId,customization and self.tab=="finish"and not confirming and self.page=="palette"and not ColourPanel.on(self.state))
 if materialMode=="receipt"then self.materialPurchaseInFlight=nil end
 if materialMode then
  self.status.Visible=self.saveNotice~=nil
  self.action.Visible=materialMode=="receipt"or materialMode=="buy"or(self.materialIntent and self.materialIntent.status=="Retrying")or false
  self.action.Text=if self.materialIntent and self.materialIntent.status=="Retrying"then "Try again"elseif materialMode=="receipt"then "Keep"else "Hatch · 16 Stars"
  if materialMode=="buy"and not(self.materialIntent and self.materialIntent.status=="Retrying")then
   if #MaterialCatalog.remaining(self.state.materialUnlocks,self.state.materialPoolVersion)==0 then self.action.Text="All materials owned"elseif not self.state.materialAvailable then self.action.Text="Materials not ready"end
  end
  self.action.Interactable=self.materialIntent~=nil and self.materialIntent:ready()and(materialMode~="buy"or(self.state.materialAvailable==true and require(script.Parent.MaterialDisclosure).ready(self.state)and #MaterialCatalog.remaining(self.state.materialUnlocks,self.state.materialPoolVersion)>0 and(self.state.nectar or 0)>=MaterialCatalog.Cost))
  if self.materialIntent and self.materialIntent.status=="Retrying"then self.action.Interactable=true end
  if materialMode=="buy"and #MaterialCatalog.remaining(self.state.materialUnlocks,self.state.materialPoolVersion)>0 then
   local need=require(script.Parent.ShopPriceState).need(MaterialCatalog.Cost,self.state.nectar)
   if need~=""then self.status.Text=need;self.status.Visible=true end
  end
  Art.control(self.action,true,self.action.Interactable)
 end
 for _,entry in ipairs({{self.toyPanel,self.toyIntent,"toy",toyResult,ToyCatalog},{self.featurePanel,self.featureIntent,"feature",featureResult,FeatureCatalog}})do
  local panel,intent,kind,result,catalog=entry[1],entry[2],entry[3],entry[4],entry[5]
  local mode=if self.page==kind.."Receipt"then "receipt"elseif self.page==kind.."Buy"then "buy"elseif customization and self.tab==kind.."s"and not confirming then "choices"else nil
  -- Feature's plural is Features, Toy's is Toys.
  panel:refresh(self.state,self.petId,mode,result and self[kind.."PurchaseInFlight"]==result.id)
  if mode=="receipt"then self[kind.."PurchaseInFlight"]=nil end
  if mode then
   self.action.Visible=mode=="receipt"or mode=="buy"or(intent and intent.status=="Retrying")or false
   self.action.Text=if intent and intent.status=="Retrying"then "Try again"elseif mode=="receipt"then "Store"else "Hatch · "..catalog.Cost.." Stars"
   -- v850 phone bug: both toy buttons read "Store". The first-toy flow relabelled Use now as
   -- "Store" and nothing set it back, so the next toy showed Store twice. Every toy receipt
   -- now sets both: "Give to <pet>" gives it to the active pet at once, "Store" keeps it.
   if kind=="toy"and mode=="receipt"then
    local target=self:toyGiveTarget(result)
    local pet=target and Pets.byId[target]
    self.action.Text=if intent and intent.status=="Retrying"then "Try again"elseif pet then UICopy.get("onboarding.spend.give",{pet=pet.name})else ""
    panel.useNow.Text=UICopy.get("onboarding.spend.store")
    -- No pet to give it to: no Give button (it would name a pet and do nothing); Store stays.
    if not pet and not(intent and intent.status=="Retrying")then self.action.Visible=false end
   elseif kind~="toy"or mode~="receipt"then panel.useNow.Text="Use now"end
   self.action.Interactable=intent~=nil and intent:ready()and(mode~="buy"or(self.state.nectar or 0)>=catalog.Cost)
   if mode=="buy"and kind=="toy"and #catalog.remaining(self.state.toyUnlocks)==0 then self.action.Text="All toys owned";self.action.Interactable=false end
   if mode=="buy"and kind=="feature"and catalog.full(self.state.featureStock or {})then self.action.Text="All stacks full";self.action.Interactable=false end
   if intent and intent.status=="Retrying"then self.action.Interactable=true end
   if mode=="buy"and self.action.Text~="All toys owned"and self.action.Text~="All stacks full"then
    local need=require(script.Parent.ShopPriceState).need(catalog.Cost,self.state.nectar)
    if need~=""then self.status.Text=need;self.status.Visible=true end
   end
   Art.control(self.action,true,self.action.Interactable)
  end
 end
 if self.boundedEating then
  for _,node in ipairs({self.inventoryTitle,self.empty,self.channelTitle,self.inspection,self.legacyTitle,self.presetTitle,self.status,self.quote})do node.Visible=false end
  for _,j in pairs(self.jars)do j.button.Visible=false end
  for _,b in pairs(self.bars)do b.row.Visible=false end
  self.mainTab.Visible=false;self.secondaryTab.Visible=false
 end
 self:paintReceiptHeader();self:layout();self:updateGrid(0);self:paintPortrait()
 if self.eatingReady and self.visual and self.portrait.Visible then
  self.fruitEating:start(self.visual,self.eatingReady,GuiService.ReducedMotionEnabled or(self.options.reduceEffects and self.options.reduceEffects()))
  self.eatingReady=nil
 end
 self:syncPortraitClock()
 if self.confirmation~=self.focusedConfirmation then
  self.focusedConfirmation=self.confirmation;self.epoch+=1
  if self.confirmation then
   local generation=self.epoch;local decision=self.confirmation
   if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(self.shade)then GuiService.SelectedObject=nil end
   if string.match(UserInputService:GetLastInputType().Name,"^Gamepad")then
    task.defer(function()game:GetService("RunService").Heartbeat:Wait()
     if not self.destroyed and self.shade.Visible and self.epoch==generation and self.confirmation==decision and not GuiService.MenuIsOpen then GuiService.SelectedObject=self.cancel end
    end)
   end
  end
 end
 self.shade:SetAttribute("ControllerEpoch",self.epoch)
end
-- One scheduler and at most seven live identities. Visibility gates both loading
-- and idle work; a new saved appearance destroys the old generation before bind.
function View:updateGrid(dt)
 local live=self.shade.Visible and self.page=="palette"and self.tab=="pet"and not self.confirmation
 if live and self.visual then self.visual:destroy();self.visual=nil;self.visualId=nil;self.portraitCameraKey=nil end
 local top,bottom=self.body.AbsolutePosition.Y,self.body.AbsolutePosition.Y+self.body.AbsoluteSize.Y
 for id,entry in pairs(self.gridPreviews)do
  local visible=live and entry.button.Visible and entry.button.AbsolutePosition.Y<bottom and entry.button.AbsolutePosition.Y+entry.button.AbsoluteSize.Y>top
  if not visible then
   if entry.visual then entry.visual:destroy();entry.visual=nil;entry.key=nil end
  else
   if dt==0 or not entry.visual then
    local appearance=table.clone(self.options.appearance and self.options.appearance(id)or {})
    local doses=self.state.petHues and self.state.petHues[id]
    if doses then appearance.mainDoses=countsCopy(doses.main);appearance.secondaryDoses=countsCopy(doses.secondary)end
    appearance.finish=(self.state.petMaterials or {})[id]or appearance.finish or MaterialCatalog.Default
    local dose=(self.state.petFinish or {})[id];appearance.sheen=dose and dose.sheen or 0;appearance.jellyStage=dose and dose.jelly or 0
    require(Shared.ColourCatalog).dress(appearance)
    local key=id..":"..game:GetService("HttpService"):JSONEncode(appearance)
    if key~=entry.key then
    if entry.visual then entry.visual:destroy()end
    entry.key=key;entry.geometry=nil;entry.visual=Factory.new(entry.world,Vector3.zero,Pets.byId[id],nil,appearance)
    local visual=entry.visual
    local function fit()
     if entry.visual~=visual or visual.destroyed then return end
     local geometry=tostring(entry.viewport.AbsoluteSize)..":"..tostring(visual.rigRevision)..":"..tostring(visual.featureRevision or 0)
     if entry.geometry==geometry then return end;entry.geometry=geometry
     local box,size=Bounds.get(visual);local aspect=math.max(.1,entry.viewport.AbsoluteSize.X/math.max(1,entry.viewport.AbsoluteSize.Y))
     local half=math.tan(math.rad(entry.camera.FieldOfView/2));local distance=math.max(size.Y*.5/half,size.X*.5/(half*aspect))+size.Z*.5+.3
     entry.camera.CFrame=CFrame.lookAt(box.Position+Vector3.new(0,.12,distance*1.10),box.Position)
    end
    visual.reducedEffects=GuiService.ReducedMotionEnabled or(self.options.reduceEffects and self.options.reduceEffects()==true)or false
     entry.fit=fit;visual.onRigChanged=fit;visual:update(0);fit();entry.nextSample=os.clock()+Pets.byId[id].index*.009
    end
   end
   if dt==0 and entry.fit then entry.fit()end
   local now=os.clock()
   if dt>0 and now>=(entry.nextSample or 0)then
    entry.nextSample=now+1/15
    local visual=entry.visual;local reduced=GuiService.ReducedMotionEnabled or(self.options.reduceEffects and self.options.reduceEffects()==true)or false
    visual.reducedEffects=reduced
    if not reduced then visual.cosmeticTime=now;visual:update(1/15)end
   end
  end
 end
end
function View:retireTransientArt(closing)
 if self.confirmJar and(closing or not self.confirmation or not self.confirmation.itemId or self.page~="palette")then
  self.confirmJar:Destroy();self.confirmJar=nil;self.confirmJarItem=nil
 end
 if closing or self.page~="receipt"then
  if self.itemReveal.resultId or #self.receiptArt:GetChildren()>0 then self.itemReveal:clear()end
 end
end
function View:layout()
 self:retireTransientArt(false)
 self.materialPanel.useNow.Parent=if self.page=="materialReceipt"then self.card else self.materialPanel.root
 self.toyPanel.useNow.Parent=if self.page=="toyReceipt"then self.card else self.toyPanel.root
 self.featurePanel.useNow.Parent=if self.page=="featureReceipt"then self.card else self.featurePanel.root
 self.useNow.Parent=if self.page=="receipt"then self.card else self.body
 if self:chromeActive()then return self:layoutChrome()end
 self:showChrome(false)
 if self.page~="palette"or self.confirmation then
  for _,node in ipairs({self.portrait,self.petName,self.mainTab,self.secondaryTab})do node.Parent=self.body end
  self:layoutTransaction();return
 end
 return self:layoutPetPage()
end
-- The in-editor recipient page (tab "pet"): kept under the hub's Pets selector so
-- receipts and jars can still choose a pet when the selector is backed out of.
function View:layoutPetPage()
 -- v850: while the styled Pets selector owns the pick, the legacy recipient card stays hidden.
 if self.selectorOwnsPick then self.card.Visible=false;return end
 if self.layingOut then return end;self.layingOut=true
 local size=self.shade.AbsoluteSize;local short=size.Y<220;local pad=if short then 4 else 12
 local width=math.max(1,math.min(900,size.X-16));local height=math.max(1,math.min(760,size.Y-(if short then 8 else 16)));self.card.Size=UDim2.fromOffset(width,height)
 local w=width-pad*2
 self.wallet.Visible=false;self.targetChange.Visible=false;self.machinePickup.Visible=false;self.machineSetDown.Visible=false
 self.portrait.Visible=false;self.petName.Visible=false;self.mainTab.Visible=false;self.secondaryTab.Visible=false
 local roomy=height>=420 and width>=600
 local function style(node,role)Art.roomyType(node,role,false,roomy)end
 self.title.Text=if self.assignment then "Jar recipient"else "Companions";style(self.title,if short then "Action"else "Heading")
 local titleH=math.max(44,Art.textHeight(self.title,w-52,24)+4)
 place(self.title,pad,0,w-52,titleH);place(self.closeButton,width-pad-44,0,44,44)
 local contentTop=titleH+(if short then 0 else 4);local footer=0
 if self.action.Visible then Art.type(self.action,"Action",true);footer=math.max(44,Art.actionHeight(self.action,w))+4;place(self.action,pad,height-footer,w,footer-4)end
 local listH=math.max(1,height-contentTop-footer-pad)
 place(self.body,pad,contentTop,w,listH)
 local rect=Art.scrollContentRect(self.body,w);local origin=rect.x-4
 local listW=rect.width+8
 local y=8
 local function copy(node)
  if not node.Visible then return end
  style(node,node:GetAttribute("TypeRole")or "Body");local h=Art.textHeight(node,listW-8,22);place(node,4,y,listW-8,h);y+=h+8
 end
 copy(self.targetTitle);copy(self.quote)
 local count=math.min(4,math.max(1,math.floor((rect.width+8)/52)))
 local index=0;local rowHeights={};local entries={}
 for _,pet in ipairs(Pets.collection)do local entry=self.gridPreviews[pet.id]
  if entry.button.Visible then
   local x,cell=Art.gridCell(rect.width,index%count,count,8)
   style(entry.caption,"Action");style(entry.active,"Supporting")
   local nh=Art.textHeight(entry.caption,cell-8,22);local ah=Art.textHeight(entry.active,cell-8,20)
   table.insert(entries,{entry=entry,x=x,width=cell,row=math.floor(index/count)+1,nameH=nh,activeH=ah})
   index+=1
  end
 end
 local firstRowCopy=0
 for _,item in ipairs(entries)do if item.row==1 then firstRowCopy=math.max(firstRowCopy,item.nameH+item.activeH)end end
 local previewCap=if height<420 then math.max(44,listH-y-firstRowCopy-16)else math.huge
 for _,item in ipairs(entries)do
  item.previewSide=math.min(item.width-8,previewCap)
  rowHeights[item.row]=math.max(rowHeights[item.row]or 0,item.previewSide+item.nameH+item.activeH+10)
 end
 local rowTops={};for row,h in ipairs(rowHeights)do rowTops[row]=y;y+=h+8 end
 for _,item in ipairs(entries)do
  local entry=item.entry;local cell=item.width;local h=rowHeights[item.row];local nh,ah=item.nameH,item.activeH
  place(entry.button,4+item.x,rowTops[item.row],cell,h)
  place(entry.viewport,(cell-item.previewSide)/2,4,item.previewSide,item.previewSide)
  place(entry.caption,4,h-nh-ah-4,cell-8,nh);place(entry.active,4,h-ah-2,cell-8,ah)
 end
 if self.eggsButton.Visible then Art.type(self.eggsButton,"Action",true);local h=math.max(44,Art.actionHeight(self.eggsButton,listW-8));place(self.eggsButton,4,y,listW-8,h);y+=h+8 end
 copy(self.status)
 for _,node in ipairs(self.body:GetChildren())do if node:IsA("GuiObject")and node.Visible then node.Position+=UDim2.fromOffset(origin,0)end end
 self.body.CanvasSize=UDim2.fromOffset(0,y+6);self.body.ScrollingEnabled=y+6>listH
 self.body.CanvasPosition=Vector2.new(0,math.clamp(self.body.CanvasPosition.Y,0,math.max(0,y+6-listH)))
 self.layingOut=false
end

-- ── Customize chrome (redesign menus 2) ─────────────────────────────────────
-- Pure: the tab row. Features joins only when Shared.FeatureFlags.Features is on.
function View.tabList(flags,paint)
 if paint==nil then paint=flags==nil and DressUp.on()end
 if paint then return DressUp.tabs()end
 flags=flags or FeatureFlags
 -- QA v2 R4.5: Toys draw a chew bone (ToyTabIcon), no longer the Ring charm's ball.
 -- Customization Egg slice 3: the jar doses (id "finish") replace Materials; a saved legacy
 -- material still renders. UI-SPEC-v816: the tab reads Material and Toys left for their own
 -- screen (tab "toys", no tab bar), so Customize keeps three equal segments.
 local tabs={{id="hue",label="Hue",icon="drop"},{id="charm",label="Charm",icon="sparkle"},{id="finish",label=UICopy.get("r4.customize.finish.title"),icon="sphere"}}
 if flags.Features then table.insert(tabs,{id="features",label="Features",icon="pattern"})end
 return tabs
end
-- Pure: the Charm cards. None is the first card, a normal option like the others.
-- Slice D (overnight 2026-11-14): earned shapes (CharmCatalog rules). `facts` is
-- CharmCatalog.facts(snapshot); without it every shape reads as free (older callers).
-- A locked card can still be focused (it previews on the pet) but not worn.
function View.charmRule(id,facts)
 local key="pool3.charm."..tostring(id)..".rule"
 local line=UICopy.get(if UICopy.has(key)then key else "pool3.charm.fallback.rule")
 local progress=type(CharmCatalog.progress)=="function"and facts~=nil and CharmCatalog.progress(id,facts)
 if progress and progress.need>1 then line=line.." · "..progress.have.."/"..progress.need end
 return line
end
function View.charmCards(appearance,enabled,facts)
 appearance=appearance or {}
 local hidden=appearance.charmVisible==false
 local shape=appearance.charmShape or CharmCatalog.Default
 local known=CharmCatalog.known(shape)
 local shown=CharmCatalog.renderShape(shape)
 local cards={{id="none",name="None",status=if hidden then "WEARING"else "No charm",tone=if hidden then "accent"else "soft",wearing=hidden}}
 for _,id in ipairs(CharmCatalog.Order)do
  if enabled or id==shown then
   local wearing=not hidden and known and id==shape
   local ruled=facts~=nil and type(CharmCatalog.rule)=="function"and CharmCatalog.rule(id)~=nil
   local locked=ruled and not wearing and not CharmCatalog.earned(id,facts)
   table.insert(cards,{id=id,name=CharmCatalog.ById[id].name,wearing=wearing,locked=locked,rule=if ruled then View.charmRule(id,facts)else nil,
    status=if wearing then "WEARING"elseif locked then UICopy.get("pool3.charm.locked")elseif ruled then UICopy.get("pool3.charm.earned")else "Free",
    tone=if wearing then "accent"elseif locked then "dim"else "soft"})
  end
 end
 return cards
end
-- Pure: the request a Charm card sends: None -> (false), a shape -> (true, shape).
function View.charmRequestFor(id)
 if id=="none"then return false,nil end
 return true,id
end
-- Pure: the pane for a focused Charm card. pending = the in-flight request or nil.
function View.charmPane(card,petName,pending,message)
 local line=if card.id=="none"then "No charm floats beside "..petName else "Floats beside "..petName.." in its Secondary colour"
 -- Slice D: a locked shape says how it is earned; its button stays, disabled.
 if card.locked then return{button=UICopy.get("pool3.charm.locked"),enabled=false,line=card.rule or line,status=message or ""}end
 if pending and pending.retry then return{button="Try again",enabled=true,line=line,status=message or "Not saved yet."}end
 if pending then return{button="Saving…",enabled=false,line=line,status="Saving…"}end
 -- QA v2 R3.5: the worn card keeps its button, disabled, reading "Equipped".
 if card.wearing then return{button=UICopy.get("r4.equipped"),enabled=false,line=line,status=message or ""}end
 return{button="Wear",enabled=true,line=line,status=message or "Trying it on. Not saved yet."}
end
-- Pure: chrome geometry for a W x H screen (panel units on desktop, pixels on phones).
-- `toys` (v816): the Toys screen. No tab bar; the grid and pane start where the tabs were and
-- the pane is wider with a much bigger well (phone 299 x ~278 x 166, about 2.5x the old area).
-- `swatches` (beta 56): the Toys screen keeps the colour row's room under the well (well, 8 px, the row), taken from
-- the well, so the name, line and button stay where they were.
-- Beta 60 row 5 (Spencer, Toys: "the content under the preview is aligned weirdly, it crowded the button when there's
-- more vertical space"): the pane reads top-down under the well (the colour row when the toy has one, the name, the
-- line) and the button sits at the pane's foot with at least PaneGap between them.
View.PaneGap={phone=12,regular=16}
-- Pure: the pane's text rows under the well. rowShown: the toy colour row is up (else its room closes, the name moves
-- up under the well). -> {name, line, status, nameH, lineH, bottom, actionTop}.
function View.paneText(g,rowShown)
 local p=g.pad;local phone=g.phone==true
 local nameH=if phone then 22 else 30
 local y=p+g.well+(if rowShown then(g.swatchRow or 0)else 0)+(if phone then 6 else 12)
 local out={name=y,nameH=nameH}
 y+=nameH+(if phone then 0 else 4)
 out.line=y;out.lineH=20
 y+=if phone then 18 else 24
 out.status=y
 -- a compact pane shows the status in the line's place (refresh), so its text ends with the line
 out.bottom=if phone then out.line+out.lineH else out.status+20
 out.actionTop=g.pane.h-p-g.actionH
 return out
end
function View.chromeGeometry(W,H,phone,toys,swatches)
 if toys then
  -- beta 61 row 11: the desktop pane keeps two colour rows (46 px from the well); a phone keeps one, its "+N" chip opens the sheet
  local row=if swatches then SwatchRow.Above+SwatchRow.height(phone,if phone then 1 else 2)else 0
  if phone then
   local pw=math.clamp(W-20-12-20-200,232,299);local gw=W-20-pw-12-20;local ph=H-64-16
   -- beta 60 row 5 (Toys): View.PaneGap more under the line, so the button never sits on it
   -- (with the colour row up a short phone's well may shrink to 60, so the row, name and line never reach the button)
   local well=math.clamp(ph-12*2-44-22-18-12-View.PaneGap.phone-row,if row>0 then 60 else 86,166)
   return{phone=true,toys=true,W=W,H=H,tabs={x=20,y=64,w=gw,h=36},pane={x=W-20-pw,y=64,w=pw,h=ph},grid={x=20,y=64,w=gw,h=H-64-16},
    cols=if gw>=380 then 2 else 1,cardH=64,gap=8,pad=12,well=well,actionH=44,swatchRow=row}
  end
  return{phone=false,toys=true,W=848,H=608,tabs={x=24,y=84,w=800,h=44},pane={x=24,y=84,w=328,h=452},grid={x=368,y=84,w=456,h=452},
   cols=2,cardH=96,gap=12,pad=16,well=270-12-row,actionH=56,swatchRow=row} -- beta 60: 12 more under the status
 end
 if phone then
  local pw=232;local gw=W-20-pw-12-20
  return{phone=true,W=W,H=H,tabs={x=20,y=64,w=gw,h=36},pane={x=W-20-pw,y=64,w=pw,h=H-84},grid={x=20,y=108,w=gw,h=H-108-16},
   cols=if gw>=420 then 2 else 1,cardH=64,gap=8,pad=12,well=86,actionH=44}
 end
 return{phone=false,W=848,H=608,tabs={x=24,y=84,w=800,h=44},pane={x=24,y=144,w=328,h=392},grid={x=368,y=144,w=456,h=392},
  cols=2,cardH=96,gap=12,pad=16,well=196,actionH=56}
end
-- Beta 60 row 5: moves the pane's name, chip, aside, line and status to View.paneText's rows.
function View:placePaneText(rowShown)
 local g=self.chromeGeom
 if not g or not self.paneName then return end
 local rows=View.paneText(g,rowShown==true)
 local p=g.pad;local iw=g.pane.w-p*2
 self.paneName.Position=UDim2.fromOffset(p,rows.name)
 self.paneChip.root.Position=UDim2.fromOffset(p+iw,rows.name+rows.nameH/2)
 self.paneAside.Position=UDim2.fromOffset(p+math.floor(iw*.45),rows.name)
 self.paneLine.Position=UDim2.fromOffset(p,rows.line)
 self.paneStatus.Position=UDim2.fromOffset(p,rows.status)
 self.chromePane:SetAttribute("PaneTextTop",rows.name)
end
function View:chromeActive()
 return self.shade.Visible and self.page=="palette"and not self.confirmation and self.tab~="pet"
end
-- Receipts' "Use now" (material, toy, feature): pick the pet on the hub's Pets selector.
-- v850: the old in-editor recipient page never shows. The styled Pets selector picks the pet;
-- without it, a player with one pet gives it straight to that pet, otherwise this view closes;
-- backing out of the selector closes it too (the result stays saved, "Open saved ..." on
-- Hatch eggs).
-- The pet a toy receipt's Give button gives to: the active pet when it is owned and drawable;
-- the first-toy flow keeps its own target (the companion or the first pet). nil: Store only.
function View:toyGiveTarget(result)
 if result and self.options.firstToyReady and self.options.firstToyReady(result)then return self:activePet()or(Pets.active[1]and Pets.active[1].id)end
 local pet=self:activePet()
 if pet and Pets.byId[pet]and self:owned(pet)then return pet end
 return nil
end
function View:landOnPets(result)
 self.page="palette";self.tab="pet";self.body.CanvasPosition=Vector2.zero;self.selectorOwnsPick=true;self:refresh()
 local name=if result.finishId then MaterialCatalog.ById[result.finishId].name elseif result.toyId then ToyCatalog.ById[result.toyId].name
  elseif result.featureId then FeatureCatalog.ById[result.featureId].name else "it"
 if not self:openPetsSelector(name)then
  local only,count=nil,0
  for _,pet in ipairs(Pets.active)do if self:owned(pet.id)then count+=1;only=pet.id end end
  if not(count==1 and self:choosePet(only))then self.selectorOwnsPick=nil;self:close("back")end
 end
end
function View:openPetsSelector(itemName)
 if not self.options.petsSelector then return false end
 local lifecycle=self.lifecycleEpoch
 return self.options.petsSelector({line="Use "..itemName.." on this pet",button="Use here",
  choose=function(id)return not self.destroyed and self.shade.Visible and self.lifecycleEpoch==lifecycle and self:choosePet(id)==true end,
  cancel=function()if not self.destroyed and self.shade.Visible and self.lifecycleEpoch==lifecycle then self.selectorOwnsPick=nil;self:close("back")end end})==true
end
-- Docks the nodes the chrome borrows from the transaction card (panels, legacy rows,
-- the portrait) into the chrome, or back to the card's body.
function View:showChrome(on)
 if not self.chromeRoot then return end
 self.chromeRoot.Visible=on;self.card.Visible=not on
 local target=if on then self.gridContent else self.body
 for _,node in ipairs({self.materialPanel.root,self.finishPanel.root,self.toyPanel.root,self.featurePanel.root,self.empty,self.legacyTitle,self.presetTitle})do node.Parent=target end
 for _,node in pairs(self.legacyButtons)do node.Parent=target end
 for _,node in pairs(self.presetButtons)do node.Parent=target end
 -- QA v2 R4.3: the overlay gui sorts ZIndex globally, so the docked portrait (made at
 -- 23/24 for the card) drew under the chrome's well: the pane preview was blank.
 if on then self.portrait.Parent=self.chromeWell;self.portrait.Position=UDim2.new();self.portrait.Size=UDim2.fromScale(1,1)
  self.portrait.ZIndex=self.chromeWell.ZIndex+1;self.viewport.ZIndex=self.portrait.ZIndex+1
  -- v850: the pane's warm well shows through (the portrait's own inset fill was the dark teal).
  self.portrait.BackgroundTransparency=1
 elseif self.portrait.Parent==self.chromeWell then self.portrait.Parent=self.card;self.portrait.ZIndex=23;self.viewport.ZIndex=24;self.portrait.BackgroundTransparency=0 end
 if not on and self.chromeRing then self.chromeRing.hide()end
 -- QA Q2.1: the chrome's dim joins the shared shade stack (one dim at a time); a
 -- screen opened over Customize (Wardrobe, Pets selector) hides this panel.
 if on and self.chromeDim and self.shade.Visible then
  Kit.shadeOpen(self,self.chromeDim,function(covered)
   if not self.chromePanel then return end
   self.chromePanel.Visible=not covered
   if not covered and self.chromeBody then Kit.slideIn(self.chromeBody,-Kit.SlideOffset,Kit.headerSkip(self.header))end
  end)
 elseif not on and not self.rebuildingChrome then Kit.shadeClose(self)end
end
function View:buildChrome(view)
 if self.chromeRoot then
  -- Return borrowed nodes before the old chrome is destroyed.
  self.rebuildingChrome=true;self:showChrome(false);self.rebuildingChrome=nil;self.chromeRoot:Destroy()
 end
 local phone=view~=nil
 local toys=self.tab=="toys"
 local swatches=self:toySwatchesOn()
 local g=View.chromeGeometry(if phone then view.W else 848,if phone then view.H else 608,phone,toys,swatches)
 self.chromeGeom=g;self.chromeKey=(if phone then string.format("%dx%d",view.W,view.H)else "regular")..(if toys then ":toys"else "")..(if DressUp.on()then ":paint"else "")..(if swatches then ":sw"else "")
 local root=Kit.frame(self.shade,"Customize",nil,UDim2.new(),UDim2.fromScale(1,1));root.ZIndex=self.shade.ZIndex+1;root.Visible=false
 self.chromeRoot=root
 local dim=Kit.frame(root,"Shade",nil,UDim2.new(),UDim2.fromScale(1,1));dim.BackgroundTransparency=if phone then 1 else .35;dim.BackgroundColor3=Color3.new(0,0,0);dim.Active=true
 dim:SetAttribute("ShadeAlpha",dim.BackgroundTransparency);Kit.coverScreen(dim);self.chromeDim=dim
 local panel=Kit.frame(root,"Panel","panel",UDim2.fromScale(.5,.5),UDim2.fromOffset(g.W,g.H),30);panel.Active=true;panel.ZIndex=dim.ZIndex+1
 self.chromePanel=panel;self.chromeScale=Kit.node("UIScale",panel,{Scale=1})
 local body=panel
 if phone then
  panel.BackgroundTransparency=1
  local sheet=Kit.sheet(panel,g.W,g.H)
  body=Kit.frame(panel,"Body",nil,UDim2.new(),UDim2.fromScale(1,1));body.ZIndex=sheet.ZIndex+3
 else
  panel.AnchorPoint=Vector2.new(.5,.5);panel.ClipsDescendants=true;Kit.stroke(panel)
  local gradient=Kit.frame(panel,"Gradient",nil,UDim2.new(),UDim2.fromScale(1,1));gradient.BackgroundTransparency=0;gradient.BackgroundColor3=Color3.new(1,1,1)
  Kit.node("UIGradient",gradient,{Rotation=90,Color=ColorSequence.new(Color3.new(1,1,1),Color3.new(0,0,0)),Transparency=NumberSequence.new(.97,.88)})
  Kit.shellPattern(panel) -- Toy Shell 3.3: the shell's moving checker (phones get it from Kit.sheet)
 end
 self.chromeBody=body
 self.header=Kit.header(body,{title=if toys then UICopy.get("r4.customize.toys.title")elseif DressUp.on()then UICopy.get("paint.title")else "Customize",eyebrow="Companions",tint="companions",compact=phone,width=g.W,left=if phone then 24 else 24,onBack=function()self:close("back")end})
 local tabs=View.tabList();local labels,icons={},{}
 for _,t in ipairs(tabs)do table.insert(labels,t.label);table.insert(icons,t.icon)end
 self.chromeTabs=Kit.tabs(body,labels,g.tabs.w,g.tabs.h,if phone then 14 else 16,icons);self.chromeTabs.root.Position=UDim2.fromOffset(g.tabs.x,g.tabs.y)
 TabInk.guard(self.chromeTabs) -- QA v2 R3.6: labels keep their ink across theme repaints
 self.chromeTabs.changed=function(index)
  if self.legend then self.legend.dismiss()end
  local wanted=tabs[index].id
  if not self:setTab(wanted)then self:layout()end
 end
 self.editorTabs={}
 for i,t in ipairs(tabs)do self.editorTabs[t.id]=self.chromeTabs.buttons[i];self.chromeTabs.buttons[i].Name="Tab_"..t.id end
 -- Pane: preview well, name, chip, one line, status, primary action.
 local pane=Kit.card(body,"Preview",nil,{pad=g.pad});pane.Position=UDim2.fromOffset(g.pane.x,g.pane.y);pane.Size=UDim2.fromOffset(g.pane.w,g.pane.h)
 self.chromePane=pane
 local p=g.pad;local iw=g.pane.w-p*2
 local wellOuter,well=Kit.previewWell(pane,"PreviewWell",UDim2.fromOffset(p,p),UDim2.fromOffset(iw,g.well),12);self.chromeWell=well
 Kit.warmWell(wellOuter) -- v850: warm house backdrop, never the dark teal
 -- Beta 56 (LOOK-ONE-ENTRY 1): the toy colour row under the preview (the Toys screen, toy colours on).
 if self.toySwatchRow then self.toySwatchRow:destroy()end -- code review: its colour sheet (on the ScreenGui) closes too
 self.toySwatchRow=nil
 if (g.swatchRow or 0)>0 then
  self.toySwatchRow=SwatchRow.new(pane,{name="ToySwatches",compact=phone,rows=if phone then 1 else 2,onTap=function(id)self:tapToySwatch(id)end})
  self.toySwatchRow:place(p,p+g.well+SwatchRow.Above,iw)
 end
 local rows=View.paneText(g,(g.swatchRow or 0)>0)
 local y=rows.name
 local nameH=rows.nameH
 self.paneName=Kit.text(pane,"Title","","text",{Name="PaneName",Position=UDim2.fromOffset(p,y),Size=UDim2.fromOffset(iw-80,nameH),TextSize=if phone then 18 else 24,TextTruncate=Enum.TextTruncate.AtEnd})
 self.paneChip=Kit.chip(pane,"Free",nil,if phone then 22 else 26);self.paneChip.root.AnchorPoint=Vector2.new(1,.5);self.paneChip.root.Position=UDim2.fromOffset(p+iw,y+nameH/2)
 -- Toys (v816): the toy's name left, "Playing with Bear" right on the same row.
 self.paneAside=Kit.text(pane,"Small","","soft",{Name="PaneAside",Position=UDim2.fromOffset(p+math.floor(iw*.45),y),Size=UDim2.fromOffset(iw-math.floor(iw*.45),nameH),
  TextSize=if phone then 12 else 15,TextXAlignment=Enum.TextXAlignment.Right,TextTruncate=Enum.TextTruncate.AtEnd,Visible=toys})
 if toys then self.paneName.Size=UDim2.fromOffset(math.floor(iw*.45)-4,nameH)end
 y+=nameH+(if phone then 0 else 4)
 self.paneLine=Kit.text(pane,"Small","","soft",{Name="PaneLine",Position=UDim2.fromOffset(p,y),Size=UDim2.fromOffset(iw,20),TextSize=if phone then 12 else 15,TextTruncate=Enum.TextTruncate.AtEnd})
 y+=if phone then 18 else 24
 self.paneStatus=Kit.text(pane,"Small","","soft",{Name="PaneStatus",Position=UDim2.fromOffset(p,y),Size=UDim2.fromOffset(iw,20),TextSize=if phone then 12 else 15,TextTruncate=Enum.TextTruncate.AtEnd})
 local action,state=Kit.button(pane,"Action",{variant="primary",text="Wear",glyph="A",size=Vector2.new(iw,g.actionH),textSize=if phone then 16 else nil,selectable=false})
 action.Position=UDim2.fromOffset(p,g.pane.h-p-g.actionH);self.chromeAction,self.chromeActionState=action,state
 action.Activated:Connect(function()self:chromeAct()end)
 -- Grid.
 local grid=Kit.node("ScrollingFrame",body,{Name="Grid",BackgroundTransparency=1,BorderSizePixel=0,Position=UDim2.fromOffset(g.grid.x,g.grid.y),
  Size=UDim2.fromOffset(g.grid.w,g.grid.h),ScrollBarThickness=4,ZIndex=body.ZIndex+1,Selectable=false,ScrollingDirection=Enum.ScrollingDirection.Y,
  ScrollBarImageColor3=Color3.new(1,1,1),ScrollBarImageTransparency=.6,Active=true})
 self.chromeGrid=grid;self.gridContent=grid
 self.channelTabs=Kit.tabs(grid,if DressUp.on()then {UICopy.get("paint.target.main"),UICopy.get("paint.target.secondary")}else {"Main","Secondary"},g.grid.w-6,if phone then 36 else 40,if phone then 14 else 15,nil,{level=2})
 self.channelTabs.root.Name="ChannelTabs";TabInk.guard(self.channelTabs)
 self.channelTabs.changed=function(index)if not self:chooseChannel(if index==1 then "main"else "secondary")then self:layout()end end
 self.hueCards={}
 for _,id in ipairs({"original","white",table.unpack(ids)})do local itemId=id
  local b=Cards.new(grid,"HueCard_"..id);self.hueCards[id]=b
  b.Activated:Connect(function()self:chromeTap("hue",itemId)end)
 end
 -- QA v2 R4.5: one small line under the Materials / Toys cards (the egg rows are gone).
 self.moreLine=Kit.text(grid,"Small","","dim",{Name="MoreFromEggs",TextSize=if phone then 12 else 14,TextTruncate=Enum.TextTruncate.AtEnd,Visible=false})
 self.charmCards={}
 for _,id in ipairs({"none",table.unpack(CharmCatalog.Order)})do local cardId=id
  local b=Cards.new(grid,"CharmCard_"..id);self.charmCards[id]=b
  b.Activated:Connect(function()self:chromeTap("charm",cardId)end)
 end
 local tip=Kit.card(grid,"CharmTip",nil,{pad=16,role="well"});tip.Visible=false;self.charmTip=tip
 self.charmTipIcon=Kit.icon(tip,"drop",20,"soft");self.charmTipIcon.Position=UDim2.fromOffset(24,26)
 self.charmTipText=Kit.text(tip,"Body","","text",{Name="TipText",Position=UDim2.fromOffset(60,12),Size=UDim2.new(1,-72,1,-24),TextSize=15,TextWrapped=true})
 if not phone then
  -- QA v2 R2.5: footer chips per device (R2's HintGlyphs), explained once (HintLegend).
  local footer=Kit.frame(body,"Footer",nil,UDim2.fromOffset(24,566),UDim2.fromOffset(800,24))
  local promise=Kit.text(footer,"Small","","dim",{Name="Promise",Position=UDim2.fromOffset(400,0),Size=UDim2.fromOffset(400,24),TextXAlignment=Enum.TextXAlignment.Right})
  self.hintPromise=promise
  local legend=HintLegend.attach(footer,800,"customize",{{"browse",UICopy.get("input.action.browse")},{"tab",UICopy.get("input.action.tab")},
   {"confirm","Wear"},{"back",UICopy.get("input.action.back")}})
  self.legend=legend;self.hintVerb=nil
  local function sync()promise.Visible=footer:GetAttribute("HintLegend")~=true end
  footer:GetAttributeChangedSignal("HintLegend"):Connect(sync);sync()
 else self.hintVerb=nil;self.hintPromise=nil;self.legend=nil end
 self.chromeRing=Kit.focusRing(panel)
 self.chromeFocus=self.chromeFocus or {}
end
function View:fitChrome(size)
 local phone=Kit.compactRule(size.X,size.Y)
 local view=nil
 -- QA v2 R3.2 (follow-up 2026-11-14): the phone sheet starts at Kit.sheetTop, so an inset host is not pushed down twice.
 if phone then local top=Kit.sheetTop(self.shade);view={W=math.floor(size.X),H=math.max(1,math.floor(size.Y)-top),top=top}end
 local key=(if view then string.format("%dx%d",view.W,view.H)else "regular")..(if self.tab=="toys"then ":toys"else "")..(if DressUp.on()then ":paint"else "")..(if self:toySwatchesOn()then ":sw"else "")
 if self.chromeKey~=key or not self.chromeRoot then self:buildChrome(view);self.chromeRoot.Visible=true;self.card.Visible=false;self:showChrome(true)end
 local panel=self.chromePanel
 if view then panel.AnchorPoint=Vector2.zero;panel.Position=UDim2.fromOffset(0,view.top);panel.Size=UDim2.fromOffset(view.W,view.H);self.chromeScale.Scale=1
 else panel.AnchorPoint=Vector2.new(.5,.5);panel.Position=UDim2.fromScale(.5,.5);panel.Size=UDim2.fromOffset(848,608)
  self.chromeScale.Scale=math.max(.1,math.min(1.2,(size.X-24)/848,(size.Y-24)/608))end
end
function View:focusIndex()return(self.chromeFocus and self.chromeFocus[self.tab])or 1 end
local Promise={hue="One jar, one step of colour.",charm="Charms are free.",materials="Materials are free to switch.",finish="One jar, one step of material. Original is free.",toys="Toys are free to switch.",features="Grow and show features freely."}
function View:layoutChrome()
 if self.layingOut then return end;self.layingOut=true
 self:fitChrome(self.shade.AbsoluteSize);self:showChrome(true)
 local g=self.chromeGeom;local compact=g.phone
 local pet=Pets.byId[self.petId];local petName=pet and pet.name or ""
 local tabs=View.tabList()
 for i,t in ipairs(tabs)do if t.id==self.tab and self.chromeTabs.selected~=i then self.chromeTabs.select(i)end end
 -- Beta 56: the roll-up dots (no count, no pulse), the same check as the cards under each tab.
 for i,t in ipairs(tabs)do local b=self.chromeTabs.buttons[i];if b then Badges.cornerDot(b,self:tabFresh(t.id),Badges.Dot,Badges.Inset)end end
 self.header.root.Visible=true
 if self.header.wallet then self.header.wallet.set(self.state.nectar or 0)end
 local toysScreen=g.toys==true
 self.header.setTitle(if toysScreen then UICopy.get("r4.customize.toys.title")elseif DressUp.on()then UICopy.get("paint.title")else "Customize",if self.machine then "Care Cradle"else "Companions")
 local allowed=self:canCustomize()
 self.chromeTabs.root.Visible=not toysScreen and not self.boundedEating and(allowed or self:hasHueAssignment())
 self.paneAside.Visible=toysScreen
 for _,b in pairs(self.chromeTabs.buttons)do b.Interactable=not self.intent.pending end
 local grid=self.chromeGrid;local gw=g.grid.w-4 -- the 4 px scrollbar never covers the right column
 for _,b in pairs(self.hueCards)do b.Visible=false end
 for _,b in pairs(self.paintCards or {})do b.Visible=false end
 for _,b in pairs(self.colourCards or {})do b.Visible=false end
 for _,b in pairs(self.charmCards)do b.Visible=false end
 self.charmTip.Visible=false;self.channelTabs.root.Visible=false
 local focus={}
 local index=self:focusIndex()
 local y=3
 local pane={name=petName,chip=nil,line="",status="",button=nil,enabled=false}
 local a=self:appearance()
 if self.boundedEating then
  pane.line="Eating…"
 elseif self.tab=="hue"and ColourPanel.on(self.state)and not self.assignment then
  -- the colour system: single picks (no pots, no doses: hueUse is not offered)
  -- "No jars yet" is the pots' line: it peeked out behind the Body tab as a stray "N" (2026-12-19)
  self.empty.Visible=false
  self.channelTabs.root.Visible=true;self.channelTabs.root.Position=UDim2.fromOffset(3,y)
  self.channelTabs.select(if self.channel=="main"then 1 else 2);y+=self.channelTabs.root.Size.Y.Offset+12
  y,focus,index=self:layoutColours(grid,gw,g,compact,y,index,pane,allowed,a,"hue")
 elseif self.tab=="finish"and ColourPanel.on(self.state)and not self.assignment then
  y,focus,index=self:layoutColours(grid,gw,g,compact,y,index,pane,allowed,a,"finish")
 elseif self.tab=="hue"and DressUp.on()and not self.assignment then
  self.channelTabs.root.Visible=true;self.channelTabs.root.Position=UDim2.fromOffset(3,y)
  self.channelTabs.select(if self.channel=="main"then 1 else 2);y+=self.channelTabs.root.Size.Y.Offset+12
  y,focus,index=self:layoutPaint(grid,gw,g,compact,y,index,pane,allowed,a,petName)
 elseif self.tab=="hue"then
  self.channelTabs.root.Visible=true;self.channelTabs.root.Position=UDim2.fromOffset(3,y)
  self.channelTabs.select(if self.channel=="main"then 1 else 2);y+=self.channelTabs.root.Size.Y.Offset+12
  local counts=self:counts();local live={}
  if not self.assignment then
   for _,id in ipairs(ids)do local stock=(self.state.hueInventory or {})[id]or 0;if id~="reset"or stock>0 then table.insert(live,id)end end
   -- QA v2 R4.4: "Original colour" last (free; the fruit keep the first rows).
   -- Spencer 2026-11-19: the second colour also offers a free White, just before it.
   if self.channel=="secondary"then table.insert(live,"white")end
   table.insert(live,"original")
  end
  local white=self.channel=="secondary"and self:whiteChoice(self.petId)
  local original=not nonzero(counts)and not white
  local whiteCurrent=not nonzero(counts)and white
  local armed=self.clearConfirm~=nil and self.clearConfirm.petId==self.petId and self.clearConfirm.channel==self.channel and os.clock()<self.clearConfirm.untilTime
  local rects,h=Cards.rects(#live,gw,g.cols,g.cardH,g.gap,y)
  index=math.clamp(index,1,math.max(1,#live))
  for i,id in ipairs(live)do
   local b=self.hueCards[id];b.Visible=true;Cards.place(b,rects[i])
   if id=="original"then
    -- The pet's own first colour on this channel; free; CURRENT when nothing is used.
    local resolved=Palette.resolve(self.petId,View.previewAppearance(a,"hue","original",self.channel))
    Cards.dress(b,{name=UICopy.get("r4.hue.original"),status=if original then UICopy.get("r4.hue.currentChip")else UICopy.get("r4.hue.free"),
     tone=if original then "accent"else "soft",swatch=require(script.Parent.PetHeadshot).behind(resolved[if self.channel=="main"then "body"else "secondary"]),focused=i==index,compact=compact})
    table.insert(focus,{button=b,id=id,act=function()return self:clearColour()end})
   elseif id=="white"then
    local resolved=Palette.resolve(self.petId,View.previewAppearance(a,"hue","white","secondary"))
    Cards.dress(b,{name=UICopy.get("r4.hue.white"),status=if whiteCurrent then UICopy.get("r4.hue.currentChip")else UICopy.get("r4.hue.free"),
     tone=if whiteCurrent then "accent"else "soft",swatch=require(script.Parent.PetHeadshot).behind(resolved.secondary),focused=i==index,compact=compact})
    table.insert(focus,{button=b,id=id,act=function()return self:chooseWhite(true)end})
   else
    local stock=(self.state.hueInventory or {})[id]or 0;local reason=self:reason(id)
    -- QA v2 R4.4: the tile shows the fruit's own (saturated) colour; the pet preview on
    -- it shows the real result of one more fruit.
    local swatch=if id=="reset"then Hues.Items.reset.color else Hues.ById[id].color
    local status=(if id=="reset"then "Clears "..channelName(self.channel)else counts[id].." of 5").." · ×"..stock
    Cards.dress(b,{name=names[id],status=status,tone=if reason then "dim"else "soft",swatch=swatch,focused=i==index,compact=compact,isNew=self:isNewItem("hue",id)})
    JarArt.badge(b,id) -- slice 3: the new jar beside the pet preview
    table.insert(focus,{button=b,id=id,act=function()return self:chooseItem(id)end})
   end
  end
  y+=h+(if #live>0 then 12 else 0)
  for _,node in ipairs({self.empty,self.legacyTitle})do
   if node.Visible then Art.type(node,"Body",compact);local th=Art.textHeight(node,gw-6,24);place(node,3,y,gw-6,th);y+=th+8 end
  end
  for _,id in ipairs(ids)do local n=self.legacyButtons[id];if n and n.Visible then Art.type(n,"Action",compact);local bh=math.max(44,Art.actionHeight(n,gw-6));place(n,3,y,gw-6,bh);y+=bh+8 end end
  if self.presetTitle.Visible then Art.type(self.presetTitle,"Body",compact);local th=Art.textHeight(self.presetTitle,gw-6,24);place(self.presetTitle,3,y,gw-6,th);y+=th+8 end
  for _,n in pairs(self.presetButtons)do if n.Visible then Art.type(n,"Action",compact);local bh=math.max(44,Art.actionHeight(n,gw-6));place(n,3,y,gw-6,bh);y+=bh+8 end end
  local item=focus[index]
  if self.assignment then
   pane.name=names[self.assignment.itemId];pane.line="Choose Main or Secondary for "..petName
  elseif item and item.id=="original"then
   pane.name=UICopy.get("r4.hue.original");pane.chip={UICopy.get("r4.hue.free"),"accent"}
   pane.line=UICopy.get(if self.channel=="main"then "r4.hue.originalMain"else "r4.hue.originalSecondary",{pet=petName})
   pane.button=if original then UICopy.get("r4.hue.current")elseif armed then UICopy.get("r4.hue.confirmReset")else UICopy.get("r4.hue.reset")
   pane.enabled=allowed and not self.intent.pending and not original
   pane.status=if armed then UICopy.get("r4.hue.confirmLine")else ""
  elseif item then
   local id=item.id;local counts2=counts;local reason=self:reason(id);local stock=(self.state.hueInventory or {})[id]or 0
   pane.name=names[id];pane.chip={"×"..stock,"plain"}
   pane.line=reason or(if id=="reset"then "Clears "..petName.."'s "..channelName(self.channel).." colour"else channelName(self.channel).." "..counts2[id].." of 5 → "..math.min(5,counts2[id]+1).." of 5")
   pane.button=if id=="reset"then "Use Reset Hue"else "Use 1 jar"
   pane.enabled=allowed and not self.intent.pending and reason==nil
  else
   pane.line="No jars yet. Hatch a Customization Egg."
  end
  if self.intent.status=="Retrying"then pane.button="Try again";pane.enabled=true end
 elseif self.tab=="charm"then
  local enabled=self:shapeSelectionsEnabled()
  local cards=View.charmCards(a,enabled,self:charmFacts())
  -- First visit lands on the card being worn.
  if not self.chromeFocus.charm then for i,c in ipairs(cards)do if c.wearing then index=i end end end
  index=math.clamp(index,1,#cards);self.chromeFocus.charm=index
  local rects,h=Cards.rects(#cards,gw,g.cols,g.cardH,g.gap,y)
  local tint=Palette.resolve(self.petId,a).secondary
  for i,c in ipairs(cards)do
   local b=self.charmCards[c.id];b.Visible=true;Cards.place(b,rects[i])
   Cards.dress(b,{name=c.name,status=c.status,tone=c.tone,icon=if c.locked then "lock"else View.charmIcon(c.id),
    iconColor=if c.id=="none"or c.locked then Kit.Color.soft else tint,focused=i==index,compact=compact,
    isNew=not c.locked and Badges.charmCard(self.options.fresh,c.id)})
   b:SetAttribute("Wearing",c.wearing);b:SetAttribute("Locked",c.locked==true)
   if c.id~="none"then JarArt.charmCard(b,c.id,c.locked==true)end -- the shape itself on its card
   local cardId=c.id
   table.insert(focus,{button=b,id=c.id,act=function()return self:wearCharm(cardId)end})
  end
  y+=h+12
  if not compact then
   self.charmTip.Visible=true;place(self.charmTip,3,y,gw-6,72)
   self.charmTipText.Text=if DressUp.on()then UICopy.get("paint.charmTip",{pet=petName})else "Charms take "..petName.."'s Secondary colour.\nChange it on the Hue tab."
   Kit.tintIcon(self.charmTipIcon,function()return tint end)
   y+=80
  end
  local c=cards[index];self.charmFocusId=c.id
  local s=View.charmPane(c,petName,self.charmRequests[self.petId],self.charmMessage)
  pane.name=c.name;pane.line=s.line;pane.status=s.status;pane.button=s.button;pane.enabled=s.enabled and allowed
  pane.chip=if c.locked then {UICopy.get("pool3.charm.locked"),"plain"}elseif c.rule then {UICopy.get("pool3.charm.earned"),"accent"}else {"Free","accent"}
 elseif self.tab=="finish"then
  local panel=self.finishPanel
  if panel.root.Visible then
   local h,list=panel:layoutCards(gw,g.cols,g.cardH,g.gap,index,compact)
   panel.root.Position=UDim2.fromOffset(0,y-3);y+=h-3
   focus=list;index=math.clamp(index,1,math.max(1,#list))
   local item=list[index]
   if item then
    pane.name=item.name;pane.line=item.card.line;pane.button=item.card.button;pane.enabled=item.card.enabled and allowed
    pane.chip=if item.card.free then {UICopy.get("r4.hue.free"),"accent"}else {item.card.status,"plain"}
    pane.status=self.intent.message or ""
   end
   self.moreHidden=true -- v816: the footer's egg link (no jars) replaces the "more from eggs" line
  end
 else
  local panel=if self.tab=="materials"then self.materialPanel elseif self.tab=="toys"then self.toyPanel else self.featurePanel
  if panel.root.Visible then
   local h,list=panel:layoutCards(gw,g.cols,g.cardH,g.gap,index,compact)
   panel.root.Position=UDim2.fromOffset(0,y-3);y+=h-3
   focus=list
   index=math.clamp(index,1,math.max(1,#list))
   local item=list[index]
   if item then
    pane.name=item.name;pane.line=if item.wearing then "Wearing on "..petName else "Free to switch, saved at once"
    -- QA v2 R3.5: worn = the Wear button, disabled, reading "Equipped".
    pane.button=if item.wearing then UICopy.get("r4.equipped")else "Wear";pane.enabled=not item.wearing and allowed
    pane.status=panel.status.Visible and panel.status.Text or ""
    if toysScreen then
     -- v816: the pane gives the toy ("Give to Bear"); the row says who is playing.
     pane.line="";pane.aside=UICopy.get("r4.customize.toys.playing",{pet=petName})
     if not item.wearing then pane.button=UICopy.get("r4.customize.toys.give",{pet=petName})end
    end
    if item.locked then
     -- Beta 56 (LOOK-ONE-ENTRY 3, 4): a toy not owned yet. The pet still tries it in the preview; the pane points at
     -- the Toy Egg, never "Give to".
     pane.line=UICopy.get("rack.toy.fromEgg");pane.aside="";pane.button=UICopy.get("rack.toy.go");pane.enabled=allowed
     pane.status=""
     item.act=function()return self:openToyEgg()end
    end
   else pane.line="Hatch eggs to find more."end
  end
 end
 -- Beta 56: the toy colour row under the preview, from one entry (the original counts), the colour worn chosen.
 if self.toySwatchRow then
  local panel=self.toyPanel
  local entries=if self.tab=="toys"and not self.boundedEating and panel.root.Visible then panel.swatchList else nil
  local toyId=panel.focusedToy
  if entries and toyId then
   for _,entry in ipairs(entries)do entry.fresh=Badges.has(self.options.fresh,Badges.toySwatchKey(toyId,entry.id))end
   self.toySwatchRow:set(entries,panel:wornSkin(toyId))
  else self.toySwatchRow:hide()end
 end
 -- Beta 60 row 5: the name and line sit right under what is shown (the colour row, else the well)
 self:placePaneText(self.toySwatchRow~=nil and self.toySwatchRow.root.Visible)
 -- QA v2 R4.5: "More from eggs" under the Materials / Toys cards.
 local more=if self.boundedEating then nil elseif self.tab=="finish"then(if self.moreHidden then nil else "r4.customize.moreFinishes")elseif self.tab=="materials"then(if MaterialCatalog.EnablePurchases then "r4.customize.moreMaterials"else nil)elseif self.tab=="toys"then "r4.customize.moreToys"else nil
 self.moreLine.Visible=more~=nil
 if more then self.moreLine.Text=UICopy.get(more);self.moreLine.Position=UDim2.fromOffset(3,y);self.moreLine.Size=UDim2.fromOffset(gw-6,20);y+=28 end
 self.chromeFocus[self.tab]=index;self.focusables=focus
 grid.CanvasSize=UDim2.fromOffset(0,y+6)
 -- Pane.
 self.moreHidden=nil
 self.paneName.Text=pane.name or ""
 self.paneAside.Text=pane.aside or ""
 self.paneChip.root.Visible=pane.chip~=nil
 -- the chip sets its own text colour: painted "accent" here, NOW and FREE were green on green (2026-12-19)
 if pane.chip then self.paneChip.set(pane.chip[1],pane.chip[2])end
 local status=pane.status or ""
 if self.exitMessage then status=self.exitMessage elseif self.useMessage then status=self.useMessage elseif self.saveNotice then status=self.saveNotice.detail end
 if compact and status~=""then self.paneLine.Text=status;self.paneStatus.Text=""else self.paneLine.Text=pane.line or "";self.paneStatus.Text=status end
 self.chromeAction.Visible=pane.button~=nil
 if pane.button then Kit.setText(self.chromeAction,pane.button);Kit.setEnabled(self.chromeAction,pane.enabled==true)end
 Kit.setGlyphVisible(self.chromeAction,not compact or not Kit.lastInputTouch())
 -- Beta 57: on a locked toy card the key hint names the pane's action (the Toy Egg), never "Give".
 local lockedToy=toysScreen and focus[index]~=nil and focus[index].locked==true
 if self.legend then self.legend.setLabel("confirm",if self.tab=="hue"or self.tab=="finish"then "Use"elseif lockedToy then UICopy.get("rack.toy.go")elseif toysScreen then "Give"else "Wear")end
 -- the colour system has no pots or steps: its two tabs say what is true there (2026-12-19)
 local own=(self.tab=="hue"or self.tab=="finish")and ColourPanel.on(self.state)and not self.assignment
 if self.hintPromise then self.hintPromise.Text=if own then UICopy.get("paint.promise.own")elseif DressUp.on()and UICopy.has("paint.promise."..self.tab)then UICopy.get("paint.promise."..self.tab)else Promise[self.tab]or ""end
 self.chromePanel:SetAttribute("Tab",self.tab);self.chromePanel:SetAttribute("FocusedCard",focus[index]and focus[index].id or nil)
 -- Focus ring on the focused card.
 local target=focus[index]
 if target and self.chromeRing then
  self.chromeRing.attach(target.button,12)
  local top=target.button.Position.Y.Offset;local bottom=top+target.button.Size.Y.Offset;local view=grid.Size.Y.Offset
  local cy=grid.CanvasPosition.Y
  if top-8<cy then cy=top-8 elseif bottom+8>cy+view then cy=bottom+8-view end
  grid.CanvasPosition=Vector2.new(0,math.clamp(cy,0,math.max(0,y+6-view)))
 elseif self.chromeRing then self.chromeRing.hide()end
 self.layingOut=false;self:fitPortrait()
end
-- Paint, Shine, Dress: the Colour tab while the switch is on. Ten swatches (PaintPanel), then Back to white (today's
-- free clear with its confirm). One tap selects and previews; the pane's button (or a second tap) paints, or on a
-- locked swatch (no pot of it) opens Hatch eggs on the Paint Egg. Pots come only from the egg: no price, no buy.
-- The colour system (switch rack_colours; ColourPanel): the Colour tab (`tab` "hue", this channel) or the Shine tab
-- ("finish") as single picks. One tap selects and previews on the pet; the pane's button (or a second tap) wears it
-- (paintWear, free). "More colours" opens Hatch eggs on the Paint Egg. Nothing here uses a pot or a dose.
function View:colourReady()
 local wear=self.options.paintWear
 -- (wear.queue: the rest of a reveal's "Use it!" chain, PaintWearIntent:wearAll)
 return self:canCustomize()and not self.intent.pending and not(wear and(wear.pending or wear.queue))
end
-- Fable 2026-12-19: a material shows on plum; on the pet's own colour its edge and highlights vanished.
View.MaterialBack=Color3.fromHex("#6B2D4F")
function View:layoutColours(grid,gw,g,compact,y,index,pane,allowed,a,tab)
 self.colourCards=self.colourCards or {}
 local ready=self:colourReady()
 local list=if tab=="finish"then ColourPanel.matCards(self.state,self.petId,ready)else ColourPanel.cards(self.state,self.petId,self.channel,ready)
 local rects,h=Cards.rects(#list,gw,g.cols,g.cardH,g.gap,y)
 index=math.clamp(index,1,math.max(1,#list))
 local role=if tab=="finish"or self.channel~="secondary"then "body"else "secondary"
 local focus={}
 for i,c in ipairs(list)do
  local b=self.colourCards[c.id]
  if not b or b.Parent~=grid then
   b=Cards.new(grid,"ColourCard_"..string.gsub(c.id,":","_"));self.colourCards[c.id]=b
   local id=c.id
   b.Activated:Connect(function()self:chromeTap(self.tab,id)end)
  end
  b.Visible=true;Cards.place(b,rects[i])
  local resolved=Palette.resolve(self.petId,View.previewAppearance(a,tab,c.id,self.channel))
  Cards.dress(b,{name=c.name,status=if c.status~=""then c.status else(c.pill or ""),tone=if c.current then "accent"elseif c.locked then "dim"else "soft",
   swatch=if tab=="finish"then View.MaterialBack else resolved and resolved[role]or nil,focused=i==index,compact=compact,isNew=not c.locked and Badges.colourCard(self.options.fresh,c.id),
   locked=c.lock==true}) -- beta 60 row 7: a material not found yet wears the lock
  b:SetAttribute("ColourCard",c.id);b:SetAttribute("Current",c.current==true)
  local card=c
  table.insert(focus,{button=b,id=c.id,act=function()return self:colourAct(card)end})
 end
 y+=h+12
 local item=list[index]
 local wear=self.options.paintWear
 if item then
  pane.name=item.name;pane.line=item.line or "";pane.button=item.button;pane.enabled=item.enabled and allowed
  pane.chip=if item.pill then {item.pill,"plain"}elseif item.current then {UICopy.get("colours.panel.now"),"accent"}else nil
  pane.status=""
 end
 if wear and(wear.pending or wear.queue)and wear.status~="Retrying"then pane.status=UICopy.get("colours.panel.saving");pane.enabled=false
 elseif wear and wear.message then pane.status=wear.message end
 if wear and wear.pending and wear.status=="Retrying"then pane.button=UICopy.get("paint.retry");pane.enabled=true end
 return y,focus,index
end
function View:colourAct(card)
 if not self:canCustomize()then return false end
 local wear=self.options.paintWear
 if wear and wear.pending and wear.status=="Retrying"then return wear:retry()end
 local function hatch()
  if not self.options.shop then return false end
  self:close("shop");self.options.shop();return true
 end
 local ok=ColourPanel.act(card,{wear=wear,hatch=hatch},self.petId,self.channel)
 if self.shade.Visible and not self.destroyed then self:layout()end
 return ok
end
function View:paintReady()
 local pot=self.options.potIntent
 return self:canCustomize()and not self.intent.pending and not(pot and pot.pending)
end
function View:layoutPaint(grid,gw,g,compact,y,index,pane,allowed,a,petName)
 if self.paintGrid~=grid then
  self.paintGrid=grid;self.paintCards={}
  for _,s in ipairs(PaintPanel.Swatches)do local id=s.id
   local b=Cards.new(grid,"PaintCard_"..string.gsub(id,":","_"));b.Visible=false;self.paintCards[id]=b
   b.Activated:Connect(function()self:chromeTap("hue",id)end)
  end
 end
 local ready=self:paintReady()
 local cards=PaintPanel.cards(self.state,self.petId,self.channel,ready)
 local list={};for _,c in ipairs(cards)do table.insert(list,c)end
 table.insert(list,{id=PaintPanel.White})
 local rects,h=Cards.rects(#list,gw,g.cols,g.cardH,g.gap,y)
 index=math.clamp(index,1,#list)
 local counts=self:counts();local original=not nonzero(counts)
 local armed=self.clearConfirm~=nil and self.clearConfirm.petId==self.petId and self.clearConfirm.channel==self.channel and os.clock()<self.clearConfirm.untilTime
 local focus={}
 for i,c in ipairs(list)do
  if c.id==PaintPanel.White then
   local b=self.hueCards.original;b.Visible=true;Cards.place(b,rects[i])
   local resolved=Palette.resolve(self.petId,View.previewAppearance(a,"hue","original",self.channel))
   Cards.dress(b,{name=UICopy.get("paint.white"),status=if original then UICopy.get("paint.current")else UICopy.get("paint.free"),
    tone=if original then "accent"else "soft",swatch=require(script.Parent.PetHeadshot).behind(resolved[if self.channel=="main"then "body"else "secondary"]),focused=i==index,compact=compact})
   table.insert(focus,{button=b,id=c.id,act=function()return self:clearColour()end})
  else
   local b=self.paintCards[c.id];b.Visible=true;Cards.place(b,rects[i])
   Cards.dress(b,{name=c.name,status=c.status,tone=if c.action=="full"then "accent"elseif c.stock>0 then "soft"else "dim",swatch=c.color,focused=i==index,compact=compact})
   b:SetAttribute("PaintAction",c.action);b:SetAttribute("Pips",c.pips);b:SetAttribute("Pot",c.pot);b:SetAttribute("Locked",c.locked==true)
   local id=c.id
   table.insert(focus,{button=b,id=id,act=function()return self:paintAct(id)end})
  end
 end
 y+=h+12
 -- Legacy: a carried egg from before v6 still picks its free pot once (rare; the old page's buttons, new words).
 if self.legacyTitle.Visible then
  self.legacyTitle.Text=UICopy.get("paint.legacy");Art.type(self.legacyTitle,"Body",compact)
  local th=Art.textHeight(self.legacyTitle,gw-6,24);place(self.legacyTitle,3,y,gw-6,th);y+=th+8
 end
 for _,id in ipairs(ids)do local n=self.legacyButtons[id];if n and n.Visible then n.Text=PaintPanel.potName(id);Art.type(n,"Action",compact);local bh=math.max(44,Art.actionHeight(n,gw-6));place(n,3,y,gw-6,bh);y+=bh+8 end end
 local item=list[index]
 local pot=self.options.potIntent
 if item and item.id==PaintPanel.White then
  pane.name=UICopy.get("paint.white");pane.chip={UICopy.get("paint.free"),"accent"}
  pane.line=UICopy.get("paint.whiteLine",{pet=petName})
  pane.button=if original then UICopy.get("paint.whiteCurrent")elseif armed then UICopy.get("paint.whiteConfirm")else UICopy.get("paint.white")
  pane.enabled=allowed and not self.intent.pending and not original
  pane.status=if armed then UICopy.get("paint.whiteConfirmLine")else ""
 elseif item then
  pane.name=item.name;pane.line=item.line;pane.button=item.button;pane.enabled=item.enabled and allowed
  pane.chip=if item.locked then {UICopy.get("paint.lockedChip"),"plain"}else {"×"..item.stock,"plain"}
  pane.status=""
 end
 if pot and pot.pending then pane.status=UICopy.get(if pot.pending.thenDo then "paint.painting"else "paint.saving");pane.enabled=false
 elseif self.intent.pending and self.intent.pending.action=="hueUse"then pane.status=UICopy.get("paint.painting")
 elseif pot and pot.message and pot.status~="Saved"then pane.status=pot.message
 elseif self.intent.message then pane.status=self.intent.message end
 if pot and pot.status=="Retrying"then pane.button=UICopy.get("paint.retry");pane.enabled=true
 elseif self.intent.status=="Retrying"then pane.button=UICopy.get("paint.retry");pane.enabled=true end
 return y,focus,index
end
function View:paintAct(id)
 if not self:canCustomize()then return false end
 local card=PaintPanel.card(id,self.state,self.petId,self.channel,self:paintReady())
 -- Locked: the same route as the egg links (close "shop", then Hatch eggs with the Paint Egg selected).
 local function hatch()
  if not self.options.shop then return false end
  self:close("shop");self.options.shop();return true
 end
 local ok=PaintPanel.act(card,{hue=self.intent,hatch=hatch},self.petId,self.channel,self.state)
 if self.shade.Visible and not self.destroyed then self:layout()end
 return ok
end
-- Onboarding part 2 (ONBOARDING-P2-BRIEF 2, lesson A; Onboard "teach"): the Colour tab on the main colour with the won
-- pot's swatch selected once per opening. Returns the pane's Paint key (the pointer's target), or nil when this is not
-- that screen now (closed, another tab, an assignment, the switch off).
function View:teachPot(pot)
 if not self.shade.Visible then self.teachPotFor=nil;return nil end
 if not DressUp.on()or not self:chromeActive()or self.tab~="hue"or self.assignment or self.boundedEating then return nil end
 if self.teachPotFor~=pot then
  self.teachPotFor=pot
  local index=nil
  if ColourPanel.on(self.state)then
   -- the colour system: the won pot is its colour (PaintRack.derived), a single pick on the body
   local ok,cards=pcall(ColourPanel.cards,self.state,self.petId,"main",self:colourReady())
   if ok then for i,c in ipairs(cards)do if c.id=="c:"..tostring(pot)then index=i end end end
  else
   for i,sw in ipairs(PaintPanel.Swatches)do if sw.id==pot then index=i end end
  end
  if index then
   self.channel="main";self.chromeFocus=self.chromeFocus or {};self.chromeFocus.hue=index
   pcall(self.layout,self)
  end
 end
 return self.chromeAction
end
-- Teach more (artifacts/qa-2026-11-27-beta42/TEACH-MORE-BRIEF.md section 2, the `reset` lesson; Onboard "teach"): the
-- Colour tab with Back to white focused once per opening, so the grid scrolls to it (a focus only previews: nothing is
-- cleared without its own tap and confirm). Returns the card (the pointer's target), or nil when this is not that screen.
function View:teachWhite()
 if not self.shade.Visible then self.teachWhiteFor=nil;return nil end
 if not DressUp.on()or not self:chromeActive()or self.tab~="hue"or self.assignment or self.boundedEating then return nil end
 if ColourPanel.on(self.state)then
  -- the colour system: Original is the first card
  if self.teachWhiteFor~=self.petId then
   self.teachWhiteFor=self.petId;self.chromeFocus=self.chromeFocus or {};self.chromeFocus.hue=1
   pcall(self.layout,self)
  end
  local card=self.colourCards and self.colourCards["c:original"]
  return if card and card.Visible then card else nil
 end
 if self.teachWhiteFor~=self.petId then
  self.teachWhiteFor=self.petId
  local ok,cards=pcall(PaintPanel.cards,self.state,self.petId,self.channel,self:paintReady())
  if ok and type(cards)=="table"then
   self.chromeFocus=self.chromeFocus or {};self.chromeFocus.hue=#cards+1
   pcall(self.layout,self)
  end
 end
 local card=self.hueCards and self.hueCards.original
 return if card and card.Visible then card else nil
end
-- Tap / click on a chrome card: the first tap selects (and previews), the second acts.
function View:chromeTap(tab,id)
 if not self:chromeActive()or self.tab~=tab then return false end
 for i,item in ipairs(self.focusables or {})do
  if item.id==id then
   -- QA v760: the first tap on a card clears its NEW badge.
   local seen=self:seenItem(tab,id)
   -- v816: on the Toys screen a tap only selects and previews; the pane button gives it.
   if i==self:focusIndex()and tab=="toys"then
    if seen and self.shade.Visible then self:layout()end
    return true
   end
   if i==self:focusIndex()then
    local acted=self:chromeAct()
    if seen and self.shade.Visible then self:layout()end
    return acted or seen
   end
   self:chromeFocusAt(i);return true
  end
 end
 return false
end
function View:chromeFocusAt(index)
 if index~=self:focusIndex()then self.clearConfirm=nil end
 self.chromeFocus[self.tab]=index;self.epoch+=1
 do local item=(self.focusables or {})[index];if item then self:seenItem(self.tab,item.id)end end
 if self.tab=="charm"then self.charmMessage=nil end
 self:layout();self:paintPortrait()
end
function View:chromeMove(dx,dy)
 local list=self.focusables or {};if #list==0 then return false end
 local nextIndex=Cards.step(self:focusIndex(),dx,dy,#list,self.chromeGeom.cols)
 if nextIndex==self:focusIndex()then return false end
 self:chromeFocusAt(nextIndex);return true
end
function View:shiftTab(delta)
 if self.tab=="toys"then return false end -- the Toys screen has no tab bar
 local tabs=View.tabList();local at=1
 for i,t in ipairs(tabs)do if t.id==self.tab then at=i end end
 local nextIndex=math.clamp(at+delta,1,#tabs)
 if nextIndex==at then return false end
 return self:setTab(tabs[nextIndex].id)
end
-- A / Enter / the pane button.
function View:chromeAct()
 if not self:chromeActive()then return false end
 if self.tab=="hue"and self.options.potIntent and self.options.potIntent.status=="Retrying"then return self.options.potIntent:retry()end
 if self.tab=="hue"and self.intent.status=="Retrying"then return self.intent:retry()end
 if self.tab=="materials"and self.materialIntent and self.materialIntent.status=="Retrying"then return self.materialIntent:retry()end
 local item=(self.focusables or {})[self:focusIndex()]
 if not item or not self.chromeAction.Visible or not Kit.buttonState(self.chromeAction).enabled then return false end
 if item.act()~=true then return false end
 -- QA v775 note 10: Use / Wear plays the equip sound; taking something off (None, the
 -- original colour, Reset Hue) plays the unequip one.
 require(script.Parent.UIClick).play(if item.id=="none"or item.id=="original"or item.id=="reset"then "unequip"else "equip")
 return true
end
-- Charm: None sends charm(petId, false); a shape sends charm(petId, true, shape).
-- Slice D: the card icon of a charm shape (Kit icon names; a star for the Star, the
-- sparkle for shapes without their own glyph).
function View.charmIcon(id)
 if id=="none"then return "none"end
 if id=="dot"then return "sparkle"end
 if id=="ring"then return "ball"end
 if id=="pebble"then return "sphere"end
 if id=="star"then return "star"end
 return "sparkle"
end
function View:charmFacts()
 return if type(CharmCatalog.facts)=="function"then CharmCatalog.facts(self.state)else nil
end
function View:wearCharm(id)
 if self.intent.pending then return false end
 if id~="none"and not CharmCatalog.known(id)then return false end
 -- Slice D: a locked shape is never requested (the server refuses it as well).
 if id~="none"and type(CharmCatalog.earned)=="function"and type(CharmCatalog.facts)=="function"and not CharmCatalog.earned(id,self:charmFacts())then return false end
 local visible,shape=View.charmRequestFor(id)
 if shape and not self:shapeSelectionsEnabled()then shape=nil end
 return self:requestCharm(visible,shape)
end
-- Keyboard / gamepad for the chrome (bound by the caller, as the Wardrobe's is).
function View:chromeInput(key)
 if not self:chromeActive()then return false end
 if self.legend then self.legend.dismiss()end
 local K=Enum.KeyCode
 if key==K.Left or key==K.A or key==K.DPadLeft then self:chromeMove(-1,0)
 elseif key==K.Right or key==K.D or key==K.DPadRight then self:chromeMove(1,0)
 elseif key==K.Up or key==K.W or key==K.DPadUp then self:chromeMove(0,-1)
 elseif key==K.Down or key==K.S or key==K.DPadDown then self:chromeMove(0,1)
 elseif key==K.Q or key==K.ButtonL1 then self:shiftTab(-1)
 elseif key==K.E or key==K.ButtonR1 then self:shiftTab(1)
 elseif key==K.X or key==K.ButtonX then if self.tab=="hue"then self:chooseChannel(if self.channel=="main"then "secondary"else "main")end
 elseif key==K.ButtonB or key==K.Backspace then self:close("back")
 elseif key==K.Return or key==K.KeypadEnter or key==K.Space or key==K.ButtonA then self:chromeAct()
 else return false end
 return true
end
function View:layoutTransaction()
 if self.layingOut then return end;self.layingOut=true
 self.targetChange.Text=Pets.byId[self.petId].name.." · Change pet"
 self.targetChange:SetAttribute("AccessibleLabel","Change active pet · "..Pets.byId[self.petId].name)
 self.channelTitle.Visible=self.page=="palette"and self.tab=="hue"and not self.confirmation and not self:compactSwatches()
 self:paintSwatches(self.inspection.Visible)
 if self.portrait.Visible then self.petName.Visible=true end
 local materialReceipt=self.page=="materialReceipt";local toyReceipt=self.page=="toyReceipt";local featureReceipt=self.page=="featureReceipt";local hueReceipt=self.page=="receipt";local paired=self.cancel.Visible or materialReceipt or toyReceipt or featureReceipt or hueReceipt
 local size=self.shade.AbsoluteSize;local width=math.max(1,math.min(if materialReceipt or(self.confirmation and not(size.Y<280))then 470 else 640,size.X-16));local short=size.Y<280;local pad=if short then 8 else 16;local w=width-pad*2
 local inlineHue=hueReceipt and size.Y<420
 self:paintReceiptHeader()
 self.receiptDetail.Visible=false;self.receipt.TextXAlignment=if inlineHue then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
 Art.type(self.title,if short or inlineHue then "Body"else "Heading",short);Art.type(self.wallet,"Counter",short)
 local titleH=Art.textHeight(self.title,w-52,24);place(self.title,pad,5,w-52,titleH);place(self.closeButton,width-pad-44,4,44,44)
 local header=math.max(48,titleH+8);self.wallet.Visible=false
 if self.wallet.Visible then
  local walletH=Art.textHeight(self.wallet,w,22)
  if self.page=="palette"and width>=580 and size.Y<420 then
   local walletW=Art.textWidth(self.wallet)+4;local titleW=w-walletW-64
   self.title.Text=Pets.byId[self.petId].name.." · "..(if self.tab=="hue"then channelName(self.channel)else "Charm");Art.type(self.title,"Body",false)
   local compactH=Art.textHeight(self.title,titleW,24);header=math.max(44,compactH+8,walletH+8)
   place(self.title,pad,4,titleW,header-8);place(self.wallet,width-pad-44-walletW-8,4,walletW,header-8)
  else place(self.wallet,pad,header,w,walletH);header+=walletH+4 end
 end
 local footer=0
 local peer=if materialReceipt then self.materialPanel.useNow elseif toyReceipt then self.toyPanel.useNow elseif featureReceipt then self.featurePanel.useNow elseif hueReceipt then self.useNow else self.cancel
 if self.action.Visible then Art.type(self.action,"Action",short);Art.type(peer,"Action",short);footer=math.max(44,Art.actionHeight(self.action,if paired then (w-8)/2 else w),if paired then Art.actionHeight(peer,(w-8)/2)else 44)+8 end
 if self.machinePickup.Visible then
  Art.type(self.machinePickup,"Action",short);Art.type(self.machineSetDown,"Action",short)
  footer=math.max(44,Art.actionHeight(self.machinePickup,(w-8)/2),Art.actionHeight(self.machineSetDown,(w-8)/2))+8
 end
 local height=math.max(1,math.min(if self.confirmation then 420 else 760,size.Y-16));self.card.Size=UDim2.fromOffset(width,height)
 local bodyH=math.max(1,height-header-footer-8);place(self.body,pad,header,w,bodyH)
 if paired then place(peer,pad,height-footer,(w-8)/2,footer-8);place(self.action,pad+(w+8)/2,height-footer,(w-8)/2,footer-8)else place(self.action,pad,height-footer,w,footer-8)end
 if self.machinePickup.Visible then place(self.machinePickup,pad,height-footer,(w-8)/2,footer-8);place(self.machineSetDown,pad+(w+8)/2,height-footer,(w-8)/2,footer-8)end
 if short and self.confirmation then
  local side=math.max(112,math.min(w*.45,math.max(Art.textWidth(self.action),Art.textWidth(self.cancel))+20));local gap=8;local fullW=w
  w=math.max(1,w-side-gap);bodyH=math.max(1,height-header-8)
  place(self.body,pad,header,w,bodyH)
  local ah=math.max(44,Art.actionHeight(self.action,side));local cancelH=math.max(44,Art.actionHeight(self.cancel,side))
  place(self.cancel,pad+fullW-side,header,side,cancelH);place(self.action,pad+fullW-side,header+cancelH+8,side,ah)
 end
 local bodyW=w;local shellW=width-pad*2;local rect=Art.scrollContentRect(self.body,bodyW);local origin=rect.x-4
 w=rect.width+8
 local y=6
 local function copy(n,min)if not n.Visible then return end;Art.type(n,n:GetAttribute("TypeRole")or "Body",short);local h=Art.textHeight(n,w-8,min or 24);place(n,4,y,w-8,h);y+=h+8 end
 local function row(nodes,cols)
  local live={};for _,n in ipairs(nodes)do if n.Visible then table.insert(live,n)end end;if #live==0 then return end
  local _,rw=Art.gridCell(w-8,0,cols,8);local h=44
  for _,n in ipairs(live)do Art.type(n,"Action",short);h=math.max(h,Art.actionHeight(n,rw))end
  for i,n in ipairs(live)do local x,cellW=Art.gridCell(w-8,(i-1)%cols,cols,8);place(n,4+x,y+math.floor((i-1)/cols)*(h+8),cellW,h)end;y+=math.ceil(#live/cols)*(h+8)
 end
 copy(self.migrationText)
 for _,panel in ipairs({self.materialPanel,self.toyPanel,self.featurePanel})do if panel.root.Visible then place(panel.root,4,y,w-8,panel:layout(w-8,size.Y<420,bodyH));y+=panel.root.Size.Y.Offset+8 end end
 if self.confirmation then
  local item=self.confirmation.itemId
  if item then
   local inset=if w>=260 then 90 else 4
   if self.confirmJar and self.confirmJarItem~=item then self.confirmJar:Destroy();self.confirmJar=nil end
   if not self.confirmJar then self.confirmJar=JarArt.create(self.body,item,UDim2.fromOffset(4,0),UDim2.fromOffset(76,88),25);self.confirmJarItem=item end
   place(self.confirmJar,4,0,if inset>4 then 76 else 44,if inset>4 then 88 else 52)
   for _,entry in ipairs({{self.confirmTarget,"Action",20},{self.confirmDelta,"Action",18},{self.confirmStock,"Body",16}})do
    local node=entry[1];Art.type(node,entry[2],short)
    local chip=if node==self.confirmDelta then 32 else 0;local tw=w-inset-4-chip;local h=Art.textHeight(node,tw,24)
    place(node,inset,y,tw,h)
    if node==self.confirmDelta then place(self.resultSwatch,w-30,y+(h-24)/2,24,24)end
    y+=h+6
   end
   y=math.max(if inset>4 then 92 else 56,y)
   copy(self.confirmWarning,24)
  else copy(self.quote,28)end
 elseif self.confirmJar then self.confirmJar:Destroy();self.confirmJar=nil;self.confirmJarItem=nil end
 copy(self.targetTitle);local targets={};for _,pet in ipairs(Pets.collection)do table.insert(targets,self.targets[pet.id])end;row(targets,if w>=430 then 3 else 2)
 if self.targetChange.Visible then Art.type(self.targetChange,"Body",short);local tw=math.min(w-8,math.max(160,Art.textWidth(self.targetChange)+20));local th=math.max(44,Art.actionHeight(self.targetChange,tw));place(self.targetChange,4,y,tw,th);y+=th+8 end
 if hueReceipt then
  local receiptH=ReceiptLayout.layout(self.receiptArt,self.receipt,w-8,bodyH,size.Y<420)
  self.receiptArt.Position+=UDim2.fromOffset(4,y);self.receipt.Position+=UDim2.fromOffset(4,y);y+=receiptH
 end
 if self.portrait.Visible then local h=if short then 140 else 180;place(self.portrait,4,y,w-8,h);y+=h+4;copy(self.petName)end
 row({self.mainTab,self.secondaryTab},2);copy(self.channelTitle);copy(self.inspection)
 for _,id in ipairs(ids)do local b=self.bars[id];if b and b.row.Visible then
  y+=layoutBar(b,4,y,w-8)+6
 end end
 copy(self.charmTitle);local shapeButtons={};for _,id in ipairs(CharmCatalog.Order)do table.insert(shapeButtons,self.shapes[id])end;row(shapeButtons,3)
 copy(self.legacyTitle);local redemption={};for _,id in ipairs(ids)do if self.legacyButtons[id]then table.insert(redemption,self.legacyButtons[id])end end;row(redemption,2)
 copy(self.presetTitle);local presets={};for _,n in pairs(self.presetButtons)do table.insert(presets,n)end;table.sort(presets,function(a,b)return a.Name<b.Name end);row(presets,2)
 if not self.confirmation then copy(self.quote,28)end
 copy(self.status)
 -- Stock remains the last section; confirmation/footer stays reachable while it scrolls.
 copy(self.inventoryTitle);copy(self.empty)
 for _,id in ipairs(ids)do local j=self.jars[id];if j.button.Visible then
  Art.type(j.label,"Body",short);Art.type(j.quantity,"Counter",short);Art.type(j.reason,"Supporting",short)
  local textW=math.max(1,w-76);local lh=Art.textHeight(j.label,math.max(1,textW-40),22);local rh=Art.textHeight(j.reason,textW,18);local h=math.max(68,lh+rh+12)
  place(j.button,4,y,w-8,h);place(j.art,6,(h-52)/2,44,52);place(j.label,60,5,textW-40,lh);place(j.quantity,w-56,5,38,lh);place(j.reason,60,lh+7,textW,rh);y+=h+8
 end end
 if(self.confirmation or materialReceipt or toyReceipt or featureReceipt or hueReceipt)and not short then
  -- Canvas includes six pixels after content; reserve all six before the footer.
  height=math.min(size.Y-16,header+y+footer+14);self.card.Size=UDim2.fromOffset(width,height)
  bodyH=math.max(1,height-header-footer-8);place(self.body,pad,header,bodyW,bodyH)
  place(peer,pad,height-footer,(shellW-8)/2,footer-8);place(self.action,pad+(shellW+8)/2,height-footer,(shellW-8)/2,footer-8)
 end
 for _,node in ipairs(self.body:GetChildren())do if node:IsA("GuiObject")and node.Visible then node.Position+=UDim2.fromOffset(origin,0)end end
 self.body.CanvasSize=UDim2.fromOffset(0,y+6);self.body.ScrollingEnabled=y+6>bodyH
 self.body.CanvasPosition=Vector2.new(0,math.clamp(self.body.CanvasPosition.Y,0,math.max(0,y+6-bodyH)));self.layingOut=false;self:fitPortrait()
 -- v859 phone notes: the stage's dark fades in over its first moments, so this receipt card
 -- (the old window) ghosted through before the hatch. While a reveal stage is up the card is
 -- hidden; its buttons stay the stage's sources (the stage reads their own Visible).
 local stageReveal=if hueReceipt then self.itemReveal elseif toyReceipt then self.toyPanel.reveal elseif materialReceipt then self.materialPanel.reveal elseif featureReceipt then self.featurePanel.reveal else nil
 -- The cinematic follows the stage's visibility while the stage borrows its scene.
 if stageReveal and stageReveal.stage then self.card.Visible=false;self.stageHidCard=true
 else self:releaseStageCard()end
end
function View:setSaveNotice(notice)self.saveNotice=notice;if self.shade.Visible then self:refresh()end end
function View:open(state,page,petId)
 if self.options.routeChanged then self.options.routeChanged("open")end
 self:releaseStageCard()
 self.materialAssignment=nil;self.toyAssignment=nil;self.featureAssignment=nil;self.featurePreview=nil
 self.intent:update(state);self.state=state or {}
 if self.materialIntent then self.materialIntent:update(self.state)end
 if self.toyIntent then self.toyIntent:update(self.state)end;if self.featureIntent then self.featureIntent:update(self.state)end
 if self.state.lastHatch then self.quietOpen=nil;if self.options.pendingHatch then self.options.pendingHatch()end;return false end
 -- QA v760: only a hatch flow (Hatch eggs, a direct hatch) lands on a receipt. Opened as
 -- Customize (the game sets `quietOpen` for the hub, Companions, the journal and the Care
 -- Cradle), it opens on the cards, on the tab of the item that is waiting (see storePending).
 local fromEggs=self.directHatch~=nil or page=="buy"or page=="materialBuy"or page=="toyBuy"or page=="featureBuy"
 local quiet=self.quietOpen==true;self.quietOpen=nil
 self.petId=petId or self.petId
 self.quietStore=quiet and not fromEggs and self:canCustomize();self.quietStored={};self:noteNewItems()
 -- v842 phone bug: the egg being hatched owns the receipt. A Customization Egg jar still
 -- waiting to be stored (pendingHueResult) used to win over the Toy Egg's own fresh result,
 -- so tapping Hatch on the Toy Egg reopened the old jar. The other result waits its turn.
 local dk=self.directHatch
 local own=if self.quietStore then nil
  elseif(dk=="toy"or page=="toyBuy")and self.state.pendingToyResult then "toyReceipt"
  elseif(dk=="material"or page=="materialBuy")and self.state.pendingMaterialResult then "materialReceipt"
  elseif(dk=="feature"or page=="featureBuy")and self.state.pendingFeatureResult then "featureReceipt"
  elseif(dk=="hue"or dk=="look")and self.state.pendingHueResult then "receipt"
  else nil
 self.page=if self.quietStore then "palette"elseif own then own elseif self.state.pendingHueResult then "receipt"elseif self.state.pendingMaterialResult then "materialReceipt"elseif self.state.pendingToyResult then "toyReceipt"elseif self.state.pendingFeatureResult then "featureReceipt"elseif page=="toyBuy"then "toyBuy"elseif page=="featureBuy"then "featureBuy"elseif page=="materialBuy"then "materialBuy"elseif page=="buy"then "buy"else "palette"
 do -- QA v685 H4: opened by a direct Hatch from Hatch eggs, so the reveal plays as a fresh hatch.
  local kind=self.directHatch;self.directHatch=nil
  -- v842: the Customization Egg buys through the Hue intent, so its result is the Hue one
  -- (it was neither, so its reveal never played as a fresh hatch: no egg, no sound).
  local field=if kind=="hue"or kind=="look"then "purchaseInFlight"elseif kind then kind.."PurchaseInFlight"else nil
  local result=if kind=="hue"or kind=="look"then self.state.pendingHueResult elseif kind=="material"then self.state.pendingMaterialResult elseif kind=="toy"then self.state.pendingToyResult elseif kind=="feature"then self.state.pendingFeatureResult else nil
  if field and result then self[field]=result.id end
 end
 if self.state.hueMigrationId and self.state.hueMigrationAcknowledged==false then self.afterMigrationPage=self.page;self.page="migration"end
 self.petId=petId or self.petId;self.tab=if page=="charm"then "charm"elseif page=="materials"then "materials"elseif page=="finish"then "finish"elseif page=="toys"then "toys"elseif page=="features"then "features"elseif page=="pet"then "pet"else "hue"
 if self.quietStore and(page==nil or page=="palette")and not self.state.pendingHueResult then
  -- Code review a9960c4: a waiting toy no longer turns Customize into the Toys screen (no tab
  -- bar, no way back to Hue / Charm / Material). It is still stored quietly here and waits,
  -- marked NEW, on the Companions Toys row and screen.
  if self.state.pendingMaterialResult then self.tab="materials"end
 end
 self.channel="main";self.inspected=nil;self.useMessage=nil;self.confirmation=nil;self.assignment=nil;self.selectTarget=false;self.body.CanvasPosition=Vector2.zero
 local p=self.intent.pending
 if p and p.action=="hueUse"then self.page="palette";self.petId=p.value.petId;self.channel=p.value.channel;self.confirmation={itemId=p.value.itemId,petId=p.value.petId,channel=p.value.channel,pendingResultId=p.value.pendingResultId};self.submitted=p.value.id end
 local draft=self.resultDraft
 if not p and self.page~="migration"and self.state.pendingHueResult and draft and draft.id==self.state.pendingHueResult.id then
  self.page="palette";self.petId=draft.petId;self.channel=draft.channel;self.tab=draft.tab
  self.confirmation=if draft.confirmation then table.clone(draft.confirmation)else nil
  self.assignment=if draft.assignment then table.clone(draft.assignment)else nil;self.selectTarget=self.tab=="pet"
 end
 if not self.machine and self.equipTargetId and not self.confirmation and self.page=="palette"then
  if self.equipTargetId==self:activePet()then self.petId=self.equipTargetId;self.equipTargetId=nil;self.machineSwitching=nil
  else self.confirmation={equipPetId=self.equipTargetId};self.machineSwitching=nil end
 end
 if self.page=="palette"and not self:canCustomize()and not self:hasReceiptAssignment()then return false end
 self.selectorOwnsPick=nil
 self.lifecycleEpoch=(self.lifecycleEpoch or 0)+1;self.previousSelection=GuiService.SelectedObject;self.epoch+=1;self.shade:SetAttribute("ControllerEpoch",self.epoch);self.shade.Visible=true;self:refresh()
 -- QA Q2.2: opened from the Companions hub, the page slides in from the right (Pets move).
 local from=self.slideFrom;self.slideFrom=nil
 if from and self:chromeActive()and self.chromeBody then Kit.slideIn(self.chromeBody,from,Kit.headerSkip(self.header))end
 if self.legend and self:chromeActive()then self.legend.open()end
 return true
end
function View:close(reason,reconciled)
 self.selectorOwnsPick=nil
 require(script.Parent.ConfirmDialog).cancelFor(self)
 self.backAfterStore=nil
 self.fruitEating:cancel();self.eatingProof:cancel();self.eatingReady=nil;self.boundedEating=nil
 self:stopPortraitClock()
 if self.toySwatchRow then self.toySwatchRow:closeSheet()end -- code review: never left up over a closed screen
 if not self.shade.Visible then return end
 if self.options.routeChanged then self.options.routeChanged(if reconciled==true and reason=="receipt-finished"then "receipt-reconciled"else "close",reason)end
 if reason=="back"then
  if self.confirmation and not self.machineSwitching then self:cancelConfirmation();return false end
  if self.machine and self.machineSwitching then self.closeAfterEquip=true;return false end
  if self.machine then
   if self.exitPending then return false end
   if self.options.dismissMachine then
    self.exitPending=true;self.exitMessage="Taking your companion…";self:refresh()
    local binding=self:machineBinding()
    local started=self.options.dismissMachine(binding,function(packet)
     if self.destroyed or not self.machine or binding.epoch~=self.machineEpoch or binding.claimId~=self.machine.claimId then return end
     self.exitPending=nil
     if packet.status=="Accepted"or packet.status=="Saved"then self:close("picked-up")
     else self.exitMessage="Could not take your companion. Press × to retry.";self:refresh()end
    end)
    if not started then self.exitPending=nil;self.exitMessage="Wait for your companion, then press × to retry.";self:refresh()end
    return false
   end
  end
 end
 self.exitPending=nil;self.exitMessage=nil;self.closeAfterEquip=nil
 self.materialAssignment=nil;self.clearConfirm=nil
 self.cardPreviews:clear()
 if self.portraitToy and self.portraitToy.handle then self.portraitToy.handle:destroy()end;self.portraitToy=nil
 if not self.machine then self.machineSwitching=nil end
 local pendingId=if self.assignment then self.assignment.pendingResultId elseif self.confirmation then self.confirmation.pendingResultId else nil
 if pendingId then self.resultDraft={id=pendingId,petId=self.petId,channel=self.channel,tab=self.tab,assignment=if self.assignment then table.clone(self.assignment)else nil,confirmation=if self.confirmation then table.clone(self.confirmation)else nil}end
 self.lifecycleEpoch=(self.lifecycleEpoch or 0)+1
 self:retireTransientArt(true);self.purchaseInFlight=nil;self.shade.Visible=false;Kit.shadeClose(self);self.epoch+=1;self.shade:SetAttribute("ControllerEpoch",self.epoch)
 if self.chromePanel then self.chromePanel.Visible=true end
 self.materialPanel.reveal:clear();self.materialPurchaseInFlight=nil
 self.toyPanel.reveal:clear();self.toyPurchaseInFlight=nil;self.featurePanel.reveal:clear();self.featurePurchaseInFlight=nil
 self:updateGrid(0)
 if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(self.shade)then GuiService.SelectedObject=nil end
 if self.options.closed then self.options.closed(reason)end
end
function View:ensure(target)
 if not target:IsDescendantOf(self.body)then return end
 local y=target.AbsolutePosition.Y-self.body.AbsolutePosition.Y+self.body.CanvasPosition.Y;local scroll=self.body.CanvasPosition.Y;local h=self.body.Size.Y.Offset
 if y<scroll then scroll=y elseif y+target.AbsoluteSize.Y>scroll+h then scroll=y+target.AbsoluteSize.Y-h end
 self.body.CanvasPosition=Vector2.new(0,math.clamp(scroll,0,math.max(0,self.body.CanvasSize.Y.Offset-h)))
end
function View:getControllerFocus()
 if not self.shade.Visible then return nil end
 -- The Customize chrome owns its own focus (ContextAction, like the Wardrobe).
 if self:chromeActive()then return nil end
 return {root=self.shade,epoch=self.epoch,target=function()return if self.confirmation then self.cancel elseif self.action.Visible and self.action.Interactable then self.action else self.targets[self:activePet()or ""]or self.closeButton end,fallback=self.closeButton,ensure=function(n)self:ensure(n)end}
end
function View:destroy(fromSignal)
 if self.destroyed then return end
 if self.materialPanel then self.materialPanel:destroy()end
 if self.destroyed then return end;self.destroyed=true;self:stopPortraitClock();self.cardPreviews:clear();self.itemReveal:destroy();self.materialPanel:destroy();self.finishPanel:destroy();self.toyPanel:destroy();self.featurePanel:destroy();if self.chromeRoot then self.chromeRoot:Destroy()end;self.fruitEating:destroy();for _,entry in pairs(self.gridPreviews)do if entry.visual then entry.visual:destroy();entry.visual=nil end end;if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(self.shade)then GuiService.SelectedObject=nil end;if self.visual then self.visual:destroy();self.visual=nil end;if not fromSignal then self.shade:Destroy()end
end
return View
