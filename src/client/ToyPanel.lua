local ReceiptLayout=require(script.Parent.ItemReceiptLayout)
local Shared=game:GetService("ReplicatedStorage").Shared
local OddsText=require(Shared.OddsText);local NextItem=require(script.Parent.NextItemText);local Catalog=require(Shared.ToyCatalog);local Art=require(script.Parent.DeckArt);local EggArt=require(script.Parent.EggArt)
local Reveal=require(script.Parent.HueItemReveal);local ItemArt=require(script.Parent.RewardItemArt)
local Copy=require(Shared.UICopy)
local SkinLook=require(script.Parent.ToySkinLook)
require(script.Parent.ToyTabIcon) -- registers the "toy" card icon (QA v2 R4.5)
local Panel={};Panel.__index=Panel
-- Lane B owns the words (UICopy); until its keys land the brief's English shows.
local function words(key,fallback)local text=Copy.get(key);return if text==key then fallback else text end
local function place(n,x,y,w,h)n.Position,n.Size=UDim2.fromOffset(x,y),UDim2.fromOffset(w,h)end
local function label(parent,name,copy,role)
 local n=Art.text(parent,name,copy,UDim2.fromOffset(0,0),UDim2.fromOffset(100,24),"text",16);Art.type(n,role or "Body");n.TextXAlignment=Enum.TextXAlignment.Left;return n
end
local function button(parent,name,copy,callback)
 local n=Instance.new("TextButton");n.Name,n.Text,n.Parent=name,copy,parent;n.BorderSizePixel=0;n.ZIndex=parent.ZIndex+1
 Art.button(n,10);Art.type(n,"Action");Art.bind(n,{BackgroundColor3="raised",TextColor3="text"});n.Activated:Connect(callback);return n
end
function Panel.new(parent,intent,options)
 local root=Art.frame(parent,"Toys","panel",UDim2.fromOffset(0,0),UDim2.fromOffset(100,100),parent.ZIndex+1);root.BackgroundTransparency=1;root.Visible=false
 local self=setmetatable({root=root,intent=intent,options=options or {},rows={}},Panel)
 self.title=label(root,"Heading","Toys","Heading");self.note=label(root,"Description","Choose one toy for this pet.","Body")
 self.art=Art.frame(root,"ToyResultArt","inset",UDim2.fromOffset(0,0),UDim2.fromOffset(140,140),root.ZIndex+1);self.art.BackgroundTransparency=1
 self.reveal=Reveal.new(self.art,{audio=self.options.audio,reduceEffects=self.options.reduceEffects,recipeId="toy",resultBuilder=ItemArt.create,
  onIdentityReady=function()self:paintReceiptIdentity();if self.options.identityChanged then self.options.identityChanged()end end})
 self.pool=label(root,"AvailableOdds","","Body");self.status=label(root,"Status","","Body")
 self.useNow=button(root,"UseNow","Use now",function()self:useResult()end)
 self.shop=button(root,"ToyEggShop","Toy Egg · "..Catalog.Cost.." Stars",function()if self.options.shop then self.options.shop()end end)
 -- QA v775 note 8: in Customize a tap on a toy card first selects it (the pane's pet plays
 -- with it), and a second tap or the pane's Wear button equips it, as Hue and Charm cards
 -- do. `options.tap(id)` owns that; without it (or when it answers nil) a tap equips.
 for _,id in ipairs(Catalog.Order)do
  self.rows[id]=button(root,"Toy_"..id,Catalog.ById[id].name,function()
   if self.options.tap and self.options.tap(id)~=nil then return end
   self:choose(id)
  end)
 end
 -- Toy colours (ROTATION-2-BRIEF 1; beta 56 LOOK-ONE-ENTRY 1): the focused toy's colours (the original first, then the
 -- owned colours). HueEggView draws them in the SwatchRow under the pet preview (Panel.swatchEntries); a tap wears that
 -- colour through `options.wearSkin(order)` ({id, action = "toySkinWear", toyId, skinId | "none"}); one wear in flight,
 -- the last tap wins (WardrobeSwatches via ToySkinLook.queue); answers come back through Panel:result.
 self.skinQueue=SkinLook.queue({id=function()return game:GetService("HttpService"):GenerateGUID(false)end,
  send=function(order)if self.options.wearSkin then self.options.wearSkin(order)end end})
 self.swatchList=nil
 self.moreColours=label(root,"MoreToyColours",words("rack.toy.more","More colours in the Toy Egg"),"Supporting");self.moreColours.Visible=false
 return self
end
-- {toyId = skinId} as drawn now: the server's worn colours with the answered saves and every open wear on top (the
-- owner's appearance `toySkins`, so the pet and the pane show a tap at once).
function Panel:shownSkins(state)
 local s=state or self.state
 return self.skinQueue:shown(SkinLook.wornMap(s))
end
function Panel:wornSkin(toyId)return self:shownSkins()[toyId]or SkinLook.None end
function Panel:changed()if self.options.identityChanged then self.options.identityChanged()end end
-- A swatch tap: wear `skinId` ("none" = the original) on `toyId`, an owned colour of an owned toy.
function Panel:wearSkin(toyId,skinId)
 if not self.root.Visible or self.mode~="choices"or not SkinLook.on(self.state)then return false end
 if self.options.canEquip and not self.options.canEquip()then return false end
 if not Catalog.owns(self.state.toyUnlocks,toyId)or toyId==Catalog.Default then return false end
 if skinId~=SkinLook.None and not SkinLook.owned(self.state)[skinId]then return false end
 if not self.skinQueue:tap(toyId,skinId,SkinLook.wornMap(self.state))then return false end
 pcall(function()require(script.Parent.UIClick).play("equip")end)
 self:changed();return true
end
-- Gamepad / keyboard: the next owned colour of the focused toy (wraps).
function Panel:cycleSkin(delta)
 local toyId=self.focusedToy;local list=toyId and SkinLook.swatches(self.state,toyId)
 if not list or #list<2 then return false end
 local worn,at=self:wornSkin(toyId),1
 for i,row in ipairs(list)do if row.id==worn then at=i end end
 return self:wearSkin(toyId,list[(at-1+(delta or 1))%#list+1].id)
end
-- A WearableResult message: true when it answered this panel's toy colour wear.
function Panel:result(message)
 if not self.skinQueue:result(message,SkinLook.wornMap(self.state))then return false end
 self:changed();return true
end
-- Pure (beta 56): the SwatchRow entries and the card list live in ToySkinLook (offline specs read them there).
Panel.swatchEntries=SkinLook.swatchEntries
function Panel.cardList(state)return SkinLook.toyCards(state)end
function Panel:choose(id)
 if not self.root.Visible or self.mode~="choices"then return false end
 -- Beta 56: a locked card (a toy not owned yet) is never given or worn; its pane points at the Toy Egg.
 if not Catalog.owns(self.state and self.state.toyUnlocks,id)then return false end
 if self.options.canEquip and not self.options.canEquip()then return false end
 return self.intent~=nil and self.intent:equip(self.petId,id)or false
end
function Panel:useResult()
 local result=self.state and self.state.pendingToyResult
 if not result or not self.root.Visible or self.mode~="receipt"or(self.options.receiptOpen and not self.options.receiptOpen(result))then return false end
 if self.reveal:consumeSkipInput()or self.reveal:skip()then return false end
 if self.options.storeFirst and self.options.storeFirst(result)then return true end
 if self.options.useNow then self.options.useNow(result);return true end;return false
end
function Panel:paintReceiptIdentity()
 local result=self.state and self.state.pendingToyResult;if self.mode~="receipt"or not result then return end
 local ready=self.reveal:identityReady(result)
 self.title.Text=if ready then Catalog.ById[result.toyId].name.." unlocked!"else Copy.get("hatch.display.wait")
 self.note.Text=if ready then "Choose a pet for this toy."else Copy.get("hatch.display.line")
 self.title:SetAttribute("AccessibleLabel",self.title.Text);self.title:SetAttribute("ResultIdentityReady",ready)
 self.root:SetAttribute("ResultIdentityReady",ready)
end
function Panel:refresh(state,petId,mode,animate)
 self.state,self.petId,self.mode=state or {},petId,mode;self.root.Visible=mode~=nil
 -- Toy colours: answered saves the snapshot now shows stop being overlaid; off (no `rack.toy`) drops every open wear.
 if SkinLook.on(self.state)then self.skinQueue:sync(SkinLook.wornMap(self.state))else self.skinQueue:clear()end
 if mode~="choices"then self.swatchList=nil;self.moreColours.Visible=false end
 self.useNow.Visible=mode=="receipt"and self.state.pendingToyResult~=nil
 if mode~="receipt"and self.reveal.resultId then self.reveal:clear()end
 if not mode then return end
 local receipt,buy=mode=="receipt",mode=="buy";local result=self.state.pendingToyResult
 self.title.Text=if receipt then Copy.get("hatch.display.wait")elseif buy then "Toy Egg"else "Toys"
 self.note.Text=if receipt then Copy.get("hatch.display.line")elseif buy then Catalog.Cost.." Stars · one new toy. No duplicates."else "Choose one toy for this pet. Quiet garden play gives no rewards."
 self.art.Visible=receipt or buy
 if receipt and result then self.reveal:show(result,animate==true)
 elseif buy and not self.art:FindFirstChild("ToyEgg")then for _,n in ipairs(self.art:GetChildren())do n:Destroy()end;EggArt.create(self.art,"toy",UDim2.fromScale(0,0),UDim2.fromScale(1,1),self.art.ZIndex+1,"ToyEgg")end
 self:paintReceiptIdentity()
 local selected=(self.state.petToys or {})[petId]or Catalog.Default
 for id,n in pairs(self.rows)do
  local owned=Catalog.owns(self.state.toyUnlocks,id);n.Visible=not receipt and not buy and owned
  n.Text=(if selected==id then "✓ "else "")..Catalog.ById[id].name;n.Interactable=self.intent~=nil and not self.intent.pending and selected~=id
  Art.tab(n,selected==id,n.Interactable)
 end
 local odds,rounded={},false
 for _,entry in ipairs(Catalog.odds(self.state.toyUnlocks))do local text,r=OddsText.format(entry.probability);rounded=rounded or r==true;table.insert(odds,Catalog.ById[entry.id].name.." · "..text)end
 -- Paid random items: rounded odds say so (LISTING.md section 7).
 if rounded then table.insert(odds,require(game:GetService("ReplicatedStorage").Shared.UICopy).get("hatch.odds.rounded"))end
 -- Restricted players get the fixed next toy, never a roll (F1 policy): no odds list.
 self.pool.Visible=buy;self.pool.Text=if NextItem.restricted(self.state)then NextItem.line("toy",self.state)elseif #odds==0 then "All toys owned"else table.concat(odds,"\n")
 self.shop.Visible=not receipt and not buy;self.shop.Text=if #odds==0 then "All toys owned"else "Toy Egg · "..Catalog.Cost.." Stars"
 self.shop.Interactable=#odds>0 and self.intent~=nil and not self.intent.pending;self.useNow.Interactable=self.intent~=nil and not self.intent.pending
 self.status.Text=self.intent and self.intent.message or "";self.status.Visible=self.status.Text~=""
end
function Panel:layout(width,compact,availableHeight)
 self.swatchList=nil;self.moreColours.Visible=false -- the colour row lives under the Customize preview only
 if self.mode=="receipt"then
  self.title.Visible=false
  local height=ReceiptLayout.layout(self.art,self.note,width,availableHeight,compact)
  if self.status.Visible then Art.type(self.status,"Body",compact);local h=Art.textHeight(self.status,width-8,24);place(self.status,4,height,width-8,h);height+=h+8 end
  self.root.Size=UDim2.fromOffset(width,height);return height
 end
 local y=0
 local function copy(n,role)if not n.Visible then return end;Art.type(n,role);local h=Art.textHeight(n,math.max(1,width-8),24);place(n,4,y,width-8,h);y+=h+8 end
 local function action(n)if not n.Visible or n.Parent~=self.root then return end;Art.type(n,"Action");local h=Art.actionHeight(n,width-8);place(n,4,y,width-8,h);y+=h+8 end
 self.title.Visible=not(compact and self.mode=="choices");self.note.Visible=self.title.Visible;copy(self.title,"Heading")
 if self.art.Visible then local side=math.min(if self.mode=="receipt"then 112 else 140,math.max(44,width-16));place(self.art,(width-side)/2,y,side,side);y+=side+8 end
 copy(self.note,"Body");copy(self.pool,"Body");for _,id in ipairs(Catalog.Order)do action(self.rows[id])end;action(self.useNow);action(self.shop);copy(self.status,"Body")
 self.root.Size=UDim2.fromOffset(width,y);return y
end
-- Card grid for the Customize Toys tab (redesign 2.3): the owned toys
-- as cards (None first), WEARING on this pet's saved toy; beta 56: with toy colours on, every toy not owned yet follows
-- as a locked card ("Toy Egg"). Returns the used height and the focus list ({button, id, act, locked}).
-- The focused owned toy's colours are `self.swatchList` (SwatchRow entries, from one: Original counts) for the view to
-- draw under the preview.
function Panel:layoutCards(width,cols,cardH,gap,focusIndex,compact)
 local Cards=require(script.Parent.CustomizeCards)
 self.title.Visible=false;self.note.Visible=false;self.pool.Visible=false;self.art.Visible=false;self.useNow.Visible=false
 local selected=(self.state and self.state.petToys or {})[self.petId]or Catalog.Default
 local colours=SkinLook.on(self.state)
 local live=Panel.cardList(self.state)
 for id,n in pairs(self.rows)do
  local shown=false;for _,c in ipairs(live)do if c.id==id then shown=true end end
  n.Visible=shown
 end
 local rects,h=Cards.rects(#live,width,cols,cardH,gap,3)
 local focus={}
 local tile=words("rack.toy.tile","Toy Egg")
 for i,card in ipairs(live)do
  local id=card.id
  local node=self.rows[id];Cards.place(node,rects[i])
  local wearing=selected==id
  local old=self.options.isNew~=nil and self.options.isNew(id)==true and not wearing
  local fresh=self.options.fresh~=nil and self.options.fresh(id)==true

  Cards.dress(node,{name=Catalog.ById[id].name,status=if card.locked then tile elseif wearing then "WEARING"else "Owned",tone=if wearing and not card.locked then "accent"else "soft",
   icon=if id=="none"then "none"else "toy",focused=i==focusIndex,compact=compact,isNew=not card.locked and(old or fresh),locked=card.locked})
  table.insert(focus,{button=node,id=id,wearing=wearing and not card.locked,locked=card.locked,name=Catalog.ById[id].name,act=function()return self:choose(id)end})
 end
 local y=h+12
 -- Toy colours: the focused owned toy's swatches (from one entry: the original counts) and the egg line.
 local focusedCard=live[math.clamp(focusIndex or 1,1,math.max(1,#live))]
 local focusedToy=focusedCard and focusedCard.id
 local skinnable=focusedCard~=nil and not focusedCard.locked and focusedToy~=Catalog.Default and colours and SkinLook.Original[focusedToy]~=nil
 self.focusedToy=if skinnable then focusedToy else nil
 local list=if skinnable then SkinLook.swatches(self.state,focusedToy,words("rack.toy.original","Original"))else nil
 self.swatchList=if list then Panel.swatchEntries(list,Catalog.ById[focusedToy].name)else nil
 self.moreColours.Visible=skinnable
 if skinnable then Art.type(self.moreColours,"Supporting",compact);local mh=Art.textHeight(self.moreColours,width-6,20);place(self.moreColours,3,y,width-6,mh);y+=mh+8 end
 -- QA v2 R4.5: no egg row under the cards in Customize (the screen shows one
 -- "More from eggs" line instead); the egg row stays on the receipt / buy pages.
 self.shop.Visible=false
 if self.status.Visible then Art.type(self.status,"Body",compact);local sh=Art.textHeight(self.status,width-6,24);place(self.status,3,y,width-6,sh);y+=sh+8 end
 self.root.Size=UDim2.fromOffset(width,y);return y,focus
end
function Panel:destroy()self.reveal:destroy();self.root:Destroy()end
return Panel
