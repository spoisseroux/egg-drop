-- Difficulty picker inside the deck LCD (UI-SPEC-2026-11-12 section 5.2,
-- mockup 02). Presentation only: the server validates and stores the heat and
-- freezes it at the first drop; every "Win pays" number comes from the server's
-- HeatPays attribute. Focus is owned here: left / right choose (no wrap), A or
-- Start starts, B leaves, Menu opens the quest log. Touch: tap a card to select,
-- tap it again (or Start) to start.
local Shared=game:GetService("ReplicatedStorage").Shared
local Config=require(Shared.BoardConfig)
local Payout=require(Shared.HeatPayout)
local Kit=require(script.Parent.DeckKit)
local DailyEggPips=require(script.Parent.DailyEggPips)
local Learn=require(script.Parent.DeckLearn)
local Beat=require(script.Parent.DailyBeat)
local Picker={}
-- A line's width at `size` (the weekly Daily egg's pips line; DailyEggPips.fit).
function Picker.measure(text,size)
 return game:GetService("TextService"):GetTextSize(text,size,Enum.Font.BuilderSansBold,Vector2.new(1000,40)).X
end
Picker.__index=Picker
local tones={easy="good",medium="stars",hard="danger"}

local function txt(parent,role,content,color,x,y,w,h,props)
 local t=Kit.text(parent,role,content,color,props);t.Position=UDim2.fromOffset(x,y);t.Size=UDim2.fromOffset(w,h);return t
end
-- Pure: next focus index (no wrap).
function Picker.step(index,direction)return math.clamp(index+direction,1,#Config.HeatOrder)end
-- Pure: "Win pays 9 to 12" from the server's pays table, or nil when unknown.
function Picker.paysText(pays,key)
 local pair=type(pays)=="table"and pays[key]
 if type(pair)~="table"or type(pair[1])~="number"or type(pair[2])~="number"then return nil end
 return "Win pays "..pair[1].." to "..pair[2]
end

function Picker.new(overlay,callbacks)
 local self=setmetatable({overlay=overlay,callbacks=callbacks or {},index=2,visible=false,cards={}},Picker)
 self:build(nil)
 overlay.onLayout=function(view)
  local key=if view then string.format("%dx%d:%d",view.W,view.H,view.hx)else "regular"
  if key==self.key then return end
  self:build(view)
  if self.visible and self.data then self.visible=false;self:show(self.data)end
 end
 return self
end

-- Pure (UI-SPEC-COMPACT 6): what a compact card shows at cw x ch.
function Picker.compactCard(cw,ch)
 return{bullets=ch>=205 and cw>=200,tidy=ch>=244,hairline=if ch>=244 then ch-62 else ch-44}
end

function Picker:clear()
 self.dailySticker=nil;self.beatLabel=nil
 if self.ring then self.ring.hide();self.ring.root:Destroy()end
 for _,child in ipairs(self.overlay.content:GetChildren())do if not(child:IsA("UIScale")or child:IsA("UIPadding"))then child:Destroy()end end
 self.cards={};self.questButton=nil;self.dailyEggRow=nil
end

-- Compact (phone) picker: a menu sheet with three cards and an action row.
function Picker:buildCompact(v)
 local root=self.overlay.content
 local W,H,cw,ch=v.W,v.H,v.cw,v.ch
 local sheet=Kit.sheet(root,W,H)
 local body=Kit.frame(root,"Body",nil,UDim2.new(),UDim2.fromScale(1,1));body.ZIndex=sheet.ZIndex+3
 txt(body,"Title","Pick a difficulty","text",v.hx,18,300,24,{TextSize=20})
 self.wallet=Kit.wallet(body,32);self.wallet.root.AnchorPoint=Vector2.new(1,0);self.wallet.root.Position=UDim2.fromOffset(W-66,14)
 local show=Picker.compactCard(cw,ch)
 for index,key in ipairs(Config.HeatOrder)do
  local heat=Config.Heat[key]
  local card=Kit.node("TextButton",body,{Name="Heat_"..key,Text="",AutoButtonColor=false,BackgroundTransparency=0,Selectable=false,
   Position=UDim2.fromOffset(20+(index-1)*(cw+10),64),Size=UDim2.fromOffset(cw,ch),ZIndex=body.ZIndex+1})
  card:SetAttribute("AccessibleLabel",heat.name.." "..heat.nickname)
  Kit.corner(card,14);local stroke=Kit.stroke(card)
  local tone=tones[key]
  -- The tone eyebrow sits on a well chip so it never lands on `selected`.
  local chip=Kit.frame(card,"Tone","well",UDim2.fromOffset(12,10),UDim2.fromOffset(40,20),999);Kit.stroke(chip)
  local toneLabel=txt(chip,"Label",string.upper(heat.name),tone,0,0,40,20,{TextSize=12,TextXAlignment=Enum.TextXAlignment.Center})
  local tw=game:GetService("TextService"):GetTextSize(toneLabel.Text,12,Enum.Font.BuilderSansBold,Vector2.new(300,40)).X
  chip.Size=UDim2.fromOffset(tw+20,20);toneLabel.Size=UDim2.fromOffset(tw+20,20)
  local bars={}
  for bar,h in ipairs({10,16,22})do
   local b=Kit.frame(card,"Bar"..bar,tone,UDim2.fromOffset(cw-12-24+(bar-1)*9,9+22-h),UDim2.fromOffset(6,h),2)
   b.BackgroundTransparency=if bar<=heat.index then 0 else .75
   bars[bar]=b
  end
  -- Fable PHONE-READABILITY B: the nickname 22, the pays line 16 bold, the Perfect line from 150 tall
  local phoneText=require(Shared.FeatureFlags).DeckPhoneText==true
  local title=txt(card,"Title",heat.nickname,"text",12,35,cw-24,24,{TextSize=if phoneText then 22 else 20})
  local reward=Kit.chip(card,"★ "..Payout.label(key).." STARS","gold",24);reward.label.TextSize=12;reward.set("★ "..Payout.label(key).." STARS","gold")
  reward.root.Position=UDim2.fromOffset(12,64)
  if show.bullets then
   for line,bullet in ipairs(heat.bullets)do
    local y=108+(line-1)*22
    Kit.frame(card,"Dot"..line,tone,UDim2.fromOffset(13,y-3),UDim2.fromOffset(6,6),999)
    txt(card,"Body",bullet,"soft",28,y-10,cw-40,20,{TextSize=14,TextTruncate=Enum.TextTruncate.AtEnd})
   end
  end
  local showTidy=show.tidy or(phoneText and ch>=150)
  local hairY=if phoneText and showTidy then ch-62 else show.hairline
  local hair=Kit.frame(card,"Hairline",nil,UDim2.fromOffset(12,hairY),UDim2.fromOffset(cw-24,1));hair.BackgroundColor3,hair.BackgroundTransparency=Color3.new(1,1,1),.9
  local pays=txt(card,"Strong","","text",12,hairY+10,cw-24,20,{TextSize=if phoneText then 16 else 14})
  -- F1: the Perfect line in BuilderSans Medium 13 (was the mono Counter face)
  local tidy=txt(card,if phoneText then "BodyMedium"else "Counter","",if phoneText then "text"else "soft",12,hairY+32,cw-24,20,{TextSize=if phoneText then 13 else 12,Visible=showTidy,AutoLocalize=true})
  self.cards[index]={key=key,button=card,stroke=stroke,pays=pays,tidy=tidy,title=title,hair=hair,bars=bars,level=heat.index,tone=tone}
  card.Activated:Connect(function()
   if self.index==index then self:confirm()else self:focus(index);self:heatTapped();if self.callbacks.select then self.callbacks.select(key)end end
  end)
 end
 -- Action row: Quests (left thumb, only while the caller routes it; QA Q5 moved the
 -- quest log to the garden hub, so the round picker has none), goal line, Start.
 local ay=v.actionY
 local gx=20
 if self.callbacks.quests then
  local quests=Kit.button(body,"Quests",{text="Quests",size=Vector2.new(148,48),textSize=15,selectable=false})
  quests.Position=UDim2.fromOffset(20,ay)
  local qs=Kit.buttonState(quests)
  local qicon=Kit.icon(qs.content,"quests",18,"text");qicon.LayoutOrder=1
  self.questDot=Kit.frame(quests,"ReadyDot","stars",UDim2.new(1,-12,0,4),UDim2.fromOffset(8,8),999);self.questDot.ZIndex=quests.ZIndex+6;self.questDot.Visible=false
  quests.Activated:Connect(function()if self.callbacks.quests then self.callbacks.quests()end end)
  self.questButton=quests;gx=180
 end
 local startW=if W<600 then 160 else 200
 self.start=Kit.button(body,"Start",{variant="primary",text="Start",glyph="A",size=Vector2.new(startW,48),textSize=16,selectable=false})
 self.start.Position=UDim2.fromOffset(W-20-startW,ay)
 self.start.Activated:Connect(function()self:confirm()end)
 -- Deck v2 Daily: today's shared round and its board (shown only while the server publishes DailyInfo). The weekly
 -- Daily egg's pips run under the action row from the Daily button to Start's left edge (the 18 px foot of the sheet).
 local eggRowW=W-20-startW-12-gx
 -- Fable WEEKLY-DAILY-EGG: a card too short for its second line (show.tidy false) keeps the pips and drops the text
 self.dailyEggText=show.tidy or(require(Shared.FeatureFlags).DeckPhoneText==true and ch>=150)
 gx=self:buildDaily(body,gx,ay,48,if W<600 then 128 else 160,14,true,eggRowW,math.max(1,math.min(H-ay-48-1,DailyEggPips.Height)))
 local gw=W-20-startW-12-gx
  local phoneGoal=require(Shared.FeatureFlags).DeckPhoneText==true
 local target=Kit.icon(body,"target",18,if phoneGoal then "text"else "soft");target.Position=UDim2.fromOffset(gx,ay+15)
 self.goalText=txt(body,if phoneGoal then "BodyMedium"else "Body","",if phoneGoal then "text"else "soft",gx+26,ay,math.max(20,gw-26),48,{TextSize=if phoneGoal then 15 else 14,TextWrapped=true})
 -- F2: 15 white (a direct colour: the role's paint read soft on the sheet)
 if phoneGoal then self.goalText.TextColor3=Color3.new(1,1,1) end -- the icon is built white above
 self.goalShort=phoneGoal
 self.goalLook={size=self.goalText.TextSize,color=if phoneGoal then Color3.new(1,1,1)else "soft",font=self.goalText.FontFace,
  wrapped=self.goalText.TextWrapped,truncate=self.goalText.TextTruncate}
 -- Studio check (beta 75): under the action row the egg pips sat on the sheet's foot and were cut; on the phone sheet
 -- they share the goal's column (the goal one line on top, the pips under it) whenever they show (show() sizes it)
 if self.dailyEggRow then self.dailyEggRow:place(gx+26,ay+30,math.max(20,gw-26));self.goalBox={h=48,short=26}end
 self.questText=nil
 self.ring=Kit.focusRing(self.overlay.layer)
end

function Picker:build(view)
 self:clear()
 self.key=if view then string.format("%dx%d:%d",view.W,view.H,view.hx)else "regular"
 self.phone=view~=nil
 if view then return self:buildCompact(view)end
 local root=self.overlay.content
 Kit.fixedText(txt(root,"Label","POCKET PALS","dim",24,16,200,16)) -- the game's name
 txt(root,"Title","Pick a difficulty","text",24,34,400,34)
 self.wallet=Kit.wallet(root,40);self.wallet.root.AnchorPoint=Vector2.new(1,0);self.wallet.root.Position=UDim2.fromOffset(824,24)
 for index,key in ipairs(Config.HeatOrder)do
  local heat=Config.Heat[key]
  local x=24+(index-1)*272
  local card=Kit.node("TextButton",root,{Name="Heat_"..key,Text="",AutoButtonColor=false,BackgroundTransparency=0,Selectable=false,
   Position=UDim2.fromOffset(x,96),Size=UDim2.fromOffset(256,356),ZIndex=root.ZIndex+1})
  card:SetAttribute("AccessibleLabel",heat.name.." "..heat.nickname)
  Kit.corner(card,14);local stroke=Kit.stroke(card)
  local tone=tones[key]
  local toneLabel=txt(card,"Label",string.upper(heat.name),tone,20,20,150,16)
  local inkExtra={} -- desktop: the tone word and the bullets also go ink on the selected yellow card (Studio check)
  local bars={}
  for bar,h in ipairs({10,16,22})do
   local b=Kit.frame(card,"Bar"..bar,tone,UDim2.fromOffset(256-46+(bar-1)*9,20+22-h),UDim2.fromOffset(6,h),2)
   b.BackgroundTransparency=if bar<=heat.index then 0 else .75
   bars[bar]=b
  end
  local title=txt(card,"Title",heat.nickname,"text",20,40,220,34)
  local chip=Kit.chip(card,"★ "..Payout.label(key).." STARS","gold",32);chip.root.Position=UDim2.fromOffset(20,86)
  for line,bullet in ipairs(heat.bullets)do
   local y=150+(line-1)*32
   Kit.frame(card,"Dot"..line,tone,UDim2.fromOffset(22,y+8),UDim2.fromOffset(7,7),999)
   table.insert(inkExtra,{label=txt(card,"Body",bullet,"soft",38,y,200,24),role="soft"})
  end
  local hair=Kit.frame(card,"Hairline",nil,UDim2.fromOffset(20,268),UDim2.fromOffset(216,1));hair.BackgroundColor3,hair.BackgroundTransparency=Color3.new(1,1,1),.9
  local pays=txt(card,"Strong","","text",20,284,220,24,{TextSize=17})
  local tidy=txt(card,"Counter","","dim",20,312,220,18,{TextSize=13,AutoLocalize=true})
  table.insert(inkExtra,{label=toneLabel,role=tone})
  self.cards[index]={key=key,button=card,stroke=stroke,pays=pays,tidy=tidy,title=title,hair=hair,bars=bars,level=heat.index,tone=tone,inkExtra=inkExtra}
  card.Activated:Connect(function()
   if self.index==index then self:confirm()else self:focus(index);self:heatTapped();if self.callbacks.select then self.callbacks.select(key)end end
  end)
 end
 -- Info strip.
 local strip=Kit.frame(root,"InfoStrip","well",UDim2.fromOffset(24,468),UDim2.fromOffset(800,48),12);Kit.stroke(strip)
 local target=Kit.icon(strip,"target",20,"soft");target.Position=UDim2.fromOffset(14,14)
 self.goalText=txt(strip,"Small","","soft",44,0,380,48,{TextSize=15})
 self.goalLook={size=15,color="soft",font=self.goalText.FontFace,wrapped=self.goalText.TextWrapped,truncate=self.goalText.TextTruncate}
 self.questText=txt(strip,"Small","","soft",420,0,366,48,{TextSize=15,TextXAlignment=Enum.TextXAlignment.Right,TextTruncate=Enum.TextTruncate.AtEnd})
 -- Hints and Start (QA Q5: MENU pauses; the quest log opens from the garden hub).
 local hints=Kit.frame(root,"Hints",nil,UDim2.fromOffset(24,548),UDim2.fromOffset(560,24))
 local x=0
 for _,pair in ipairs({{"◀▶","Choose"},{"MENU","Pause"},{"B","Garden"}})do
  local g=Kit.glyph(hints,pair[1],false,22,true);g.Position=UDim2.fromOffset(x,1)
  local w=g.Size.X.Offset
  txt(hints,"Small",pair[2],"soft",x+w+6,0,80,24)
  x+=w+6+game:GetService("TextService"):GetTextSize(pair[2],14,Enum.Font.BuilderSans,Vector2.new(500,30)).X+18
 end
 self.start=Kit.button(root,"Start",{variant="primary",text="Start",glyph="A",size=Vector2.new(200,56),selectable=false})
 self.start.Position=UDim2.fromOffset(624,532)
 self.start.Activated:Connect(function()self:confirm()end)
 self.dailyEggText=true
 self:buildDaily(root,364,532,56,170,16,nil,170+8+74,DailyEggPips.Height)
 self.ring=Kit.focusRing(self.overlay.layer)
end
-- Deck v2 Daily (DeckDaily; Fable DECK-V2-DESIGN C): a Daily button (play today's shared round) and a Board button
-- (Today's board), at x, y; returns the x after them. Hidden until show() gets data.daily.
-- Weekly Daily egg (FeatureFlags.DeckDailyEgg): a row of five pips and a line under the Daily button, eggW wide.
function Picker:buildDaily(parent,x,y,h,w,textSize,compact,eggW,eggH)
 local daily=Kit.button(parent,"Daily",{text="Daily",size=Vector2.new(w,h),textSize=textSize,selectable=false})
 daily.Position=UDim2.fromOffset(x,y);daily.Visible=false
 daily.Activated:Connect(function()if self.dailyInfo and self.dailyInfo.unlocked and self.callbacks.daily then self.callbacks.daily(self.dailyInfo)end end)
 local board=Kit.button(parent,"DailyBoard",{text="Board",size=Vector2.new(74,h),textSize=textSize-1,selectable=false})
 board.Position=UDim2.fromOffset(x+w+8,y);board.Visible=false
 board.Activated:Connect(function()if self.callbacks.dailyBoard then self.callbacks.dailyBoard(self.dailyInfo)end end)
 self.dailyButton,self.dailyBoardButton=daily,board
 -- Deck v2 learn 3 (DeckLearn, Fable DECK-V2-LEARN 3): a NEW! sticker on the button's top-right corner until the first
 -- Daily is finished: gold, ink words and stroke, tilted; on the button, 6 past its right edge and 10 over its top
 -- (clear of the Board button and the goal column). 13 pt words (the phone floor; the spec's 11 is under it).
 if Learn.on()then
  local L=Learn.Sticker
  local pill=Instance.new("Frame");pill.Name="DailyNew";pill.BackgroundColor3=Color3.fromHex("#FFD86B");pill.BorderSizePixel=0
  pill.Size=UDim2.fromOffset(L.w,L.h);pill.Position=UDim2.fromOffset(x+w+L.overlap-L.w,y-(L.h-8));pill.Rotation=L.rotation
  pill.ZIndex=daily.ZIndex+8;pill.Visible=false;pill.Active=false;pill.Parent=parent
  local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(.5,0);corner.Parent=pill
  local stroke=Instance.new("UIStroke");stroke.Color=Color3.fromHex("#15143A");stroke.Thickness=1.5;stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;stroke.Parent=pill
  local words=Instance.new("TextLabel");words.Name="Words";words.BackgroundTransparency=1;words.Size=UDim2.fromScale(1,1)
  words.FontFace=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.Bold);words.TextSize=L.text
  words.TextColor3=Color3.fromHex("#15143A");words.Text=require(Shared.UICopy).get("deck.learn.daily.sticker");words.ZIndex=pill.ZIndex+1;words.Parent=pill
  local scale=Instance.new("UIScale");scale.Parent=pill
  self.dailySticker={root=pill,scale=scale}
 end
 -- Retention slice 7 ("Beat Sam", DailyBeat; Onboard `dailybeat`): one small centred line the Daily button's width, hidden
 -- (no row height) until a friends answer lands within Beat.Window s of the open, just over the button (the weekly egg's
 -- pips own the foot under it). A stand-in place: Fable's render review places it on phone and desktop.
 local beat=Kit.text(parent,"Small","","soft",{Name="DailyBeat",TextSize=13,TextXAlignment=Enum.TextXAlignment.Center,
  TextTruncate=Enum.TextTruncate.AtEnd,Visible=false})
 beat.Position=UDim2.fromOffset(x,y-17);beat.Size=UDim2.fromOffset(w,16);beat.ZIndex=daily.ZIndex+2
 self.beatLabel=beat
 if eggW and eggW>=DailyEggPips.width(5)then
  self.dailyEggRow=DailyEggPips.new(parent,x,y+h+(if compact then 1 else 2),eggW,{name="DailyEggPips"})
  self.dailyEggRow.root.Size=UDim2.fromOffset(eggW,eggH or DailyEggPips.Height)
 end
 -- phone: no Board button here (the Daily card opens Today's board), so the goal line keeps its room
 if compact then board:Destroy();self.dailyBoardButton=nil;return x+w+10 end
 return x+w+8+74+12
end
-- Pure: the Daily button's text and whether it can be pressed.
function Picker.dailyText(info)
 local UICopy=require(Shared.UICopy)
 if type(info)~="table"then return nil,false end
 if not info.unlocked then return UICopy.get("deck.daily.locked",{count=info.need or 0}),false end
 if info.chosen then return UICopy.get("deck.daily.chosen"),true end
 return UICopy.get("deck.daily.button",{title=info.title or ""}),true
end

function Picker:focus(index)
 self.index=math.clamp(index,1,#self.cards)
 for i,card in ipairs(self.cards)do
  local on=i==self.index
  Kit.paint(card.button,"BackgroundColor3",if on then "selected"else "raised")
  card.stroke.Thickness=if on then 2 else 1;card.stroke.Transparency=if on then 0 else .86
  Kit.paint(card.stroke,"Color",function()return Kit.color("ink")end) -- Toy Shell: the outline is always ink
  -- Fable PHONE-READABILITY B (desktop too): the selected card is yellow, so its words, hairline and bars go ink
  if require(Shared.FeatureFlags).DeckPhoneText==true and card.title then
   local ink=Color3.fromHex("#15143A")
   for _,label in ipairs({card.title,card.pays,card.tidy})do
    -- code review: Kit.paint (a fixed colour) so a theme repaint never puts white back on the yellow card
    Kit.paint(label,"TextColor3",if on then ink elseif label==card.tidy and not self.phone then "dim"else "text")
   end
   card.hair.BackgroundColor3=if on then ink else Color3.new(1,1,1);card.hair.BackgroundTransparency=if on then .8 else .9
   for _,extra in ipairs(card.inkExtra or {})do Kit.paint(extra.label,"TextColor3",if on then ink else extra.role)end
   for bar,b in ipairs(card.bars)do
    if on then Kit.paint(b,"BackgroundColor3",ink);b.BackgroundTransparency=if bar<=card.level then 0 else .8
    else Kit.paint(b,"BackgroundColor3",card.tone);b.BackgroundTransparency=if bar<=card.level then 0 else .75 end
   end
  end
 end
 if self.visible then self.ring.attach(self.cards[self.index].button,14)end
 self.overlay.layer:SetAttribute("SelectedHeat",self.cards[self.index].key)
end

-- data = { selected = key, pays = {easy={5,6},...}, wallet, goal, quest }
function Picker:show(data)
 local opening=not self.visible
 self.data=data;self.visible=true;self.overlay.layer.Visible=true
 self.wallet.set(data.wallet or 0)
 for _,card in ipairs(self.cards)do
  card.pays.Text=Picker.paysText(data.pays,card.key)or "Win pays …"
  local pair=data.pays and data.pays[card.key]
  -- deck v2 stars: the top of the range is a three-stamp round, not the tidy one
  card.tidy.Text=if not pair then ""elseif require(Shared.FeatureFlags).DeckStars==true then require(Shared.UICopy).get("deck.stars.pickerTop",{amount=pair[2]})else "Tidy stack pays "..pair[2]
 end
 if opening then self.heatTouched=false end
 -- Deck v2 Daily
 self.dailyInfo=data.daily
 if self.dailyButton then
  local text,enabled=Picker.dailyText(data.daily)
  self.dailyButton.Visible=text~=nil
  if self.dailyBoardButton then self.dailyBoardButton.Visible=text~=nil and data.daily.unlocked==true end
  -- Fable PHONE-READABILITY B: "★ Daily: {title}" over its button's width reads "★ Daily" (never cut mid-title)
  if text and self.phone and data.daily.unlocked and not data.daily.chosen and require(Shared.FeatureFlags).DeckPhoneText==true
   and Kit.measure(text,"Button",14).X+20>self.dailyButton.AbsoluteSize.X and self.dailyButton.AbsoluteSize.X>0 then
   text=require(Shared.UICopy).get("deck.daily.buttonShort")
  end
  if text then Kit.setText(self.dailyButton,text);Kit.setEnabled(self.dailyButton,enabled)end
 end
 -- Deck v2 learn 3: the NEW! sticker (pulsing three times as the picker opens) and the goal box's line
 local unlocked=type(data.daily)=="table"and data.daily.unlocked==true and self.dailyButton~=nil and self.dailyButton.Visible
 local sticker=Learn.dailySticker(Learn.on(),unlocked,data.dailyPlayed)
 if self.dailySticker then
  local st=self.dailySticker
  st.root.Visible=sticker
  if sticker and opening and not Kit.reduced()then
   st.scale.Scale=1
   game:GetService("TweenService"):Create(st.scale,TweenInfo.new(.22,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,Learn.Sticker.pulses-1,true),{Scale=Learn.Sticker.pulse}):Play()
  end
 end
 self:paintBeat(opening,unlocked)
 local learnLine=self:paintGoal()
 -- Weekly Daily egg: the pips once the Daily is unlocked (the snapshot's dailyEgg; nil = the switch off)
 if self.dailyEggRow then
  local model=if unlocked then DailyEggPips.model(data.dailyEgg)else nil
  -- phone: the learn line wants the goal column's two lines; while it shows and cannot fit one, the pips step aside
  if model and learnLine and self.phone and Kit.measure(learnLine,"BodyMedium",14).X>self.goalText.Size.X.Offset then model=nil end
  self.dailyEggRow.root.Visible=model~=nil
  if self.goalBox then
   local w=self.goalText.Size.X.Offset
   self.goalText.Size=UDim2.fromOffset(w,if model then self.goalBox.short else self.goalBox.h)
   self.goalText.TextWrapped=model==nil;self.goalText.TextTruncate=if model then Enum.TextTruncate.AtEnd else Enum.TextTruncate.None
   self.goalText.Position=UDim2.fromOffset(self.goalText.Position.X.Offset,self.dailyButton.Position.Y.Offset+(if model then 2 else 0))
  end
  if model then
   local text=if self.dailyEggText then DailyEggPips.fit(self.dailyEggRow.width,model.need,{model.text},Picker.measure)else nil
   self.dailyEggRow:set(model.need,model.days,text,model.days>=model.need)
   self.dailyEggRow.root:SetAttribute("AccessibleLabel",model.text)
  end
 end
 if self.questText then self.questText.Text=if data.quest then "Quest: "..data.quest else ""end
 if self.questButton then
  Kit.setText(self.questButton,"Quests "..(data.questCount or ""))
  self.questDot.Visible=data.questReady==true
 end
 if opening then
  self:focus(table.find(Config.HeatOrder,data.selected or Config.DefaultHeat)or 2)
  if not Kit.reduced()and not Kit.arrive(self.overlay.content,UDim2.new())then self.overlay.content.Position=UDim2.fromOffset(0,12);Kit.tween(self.overlay.content,Kit.Motion.screen,{Position=UDim2.new()})end
 end
 Kit.setGlyphVisible(self.start,not(self.phone and Kit.lastInputTouch()))
end
-- Retention slice 7: the "Beat Sam" line. callbacks.beat = {on() (Onboard `dailybeat`), fetch() (the existing
-- `dailyFriends` action, once per open; the server throttles it), read() -> today's friends list or nil, myId, changed (the
-- list's signal)}. Shown only when an answer is there within Beat.Window s of the open; self.beatShown says so (the Daily
-- callback reports it as a label on the round's start).
function Picker:paintBeat(opening,unlocked)
 local beat=self.callbacks.beat
 if opening then
  self.beatShown=false;self.beatOpenAt=os.clock()
  if self.beatLabel then self.beatLabel.Visible=false end
  local okOn,on=pcall(function()return type(beat)=="table"and beat.on()==true end)
  self.beatWanted=unlocked==true and okOn and on==true
  if self.beatWanted then
   if not self.beatLink and typeof(beat.changed)=="RBXScriptSignal"then self.beatLink=beat.changed:Connect(function()self:refreshBeat()end)end
   pcall(beat.fetch)
  end
 end
 self:refreshBeat()
end
function Picker:refreshBeat()
 local label,beat=self.beatLabel,self.callbacks.beat
 if not label or not self.visible or not self.beatWanted or self.beatShown or type(beat)~="table"then return end
 if os.clock()-(self.beatOpenAt or -math.huge)>Beat.Window then return end
 local ok,list=pcall(beat.read)
 local text=Beat.text(if ok then Beat.line(list,beat.myId)else nil)
 if not text then return end
 self.beatShown=true
 label.Text=text;label.Visible=true
 if not Kit.reduced()then
  label.TextTransparency=1
  game:GetService("TweenService"):Create(label,TweenInfo.new(.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{TextTransparency=0}):Play()
 end
end
-- The goal box: today's goal preview, or (Deck v2 learn 3) the Daily's one-line explainer while the NEW! sticker shows
-- and no heat card was tapped this visit (14 Medium white, two lines at most). -> the learn line, or nil.
function Picker:paintGoal()
 local data=self.data or {}
 local unlocked=type(data.daily)=="table"and data.daily.unlocked==true and self.dailyButton~=nil and self.dailyButton.Visible
 local learn=Learn.dailyLine(Learn.on(),unlocked,data.dailyPlayed,self.heatTouched)
 local label,look=self.goalText,self.goalLook
 if learn then
  local line=require(Shared.UICopy).get("deck.learn.daily.line")
  label.Text=line;label.TextSize=14;label.TextWrapped=true;label.TextTruncate=Enum.TextTruncate.AtEnd
  label.FontFace=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.Medium)
  Kit.paint(label,"TextColor3",Color3.new(1,1,1))
  self.learnShown=true
  return line
 end
 if self.learnShown and look then
  self.learnShown=false
  label.TextSize=look.size;label.FontFace=look.font;Kit.paint(label,"TextColor3",look.color)
  label.TextWrapped=look.wrapped;label.TextTruncate=look.truncate
 end
 label.Text=if self.goalShort and self.phone then require(Shared.UICopy).get("deck.pickerGoal",{goal=data.goal or "…"})else "Goal this round: "..(data.goal or "…")
 return nil
end
-- A heat card tapped (or chosen with the keys) this visit: the goal preview comes back.
function Picker:heatTapped()
 if self.heatTouched then return end
 self.heatTouched=true
 if self.visible and self.learnShown then self:show(self.data)end
end
function Picker:hide()
 self.dailyFocus=false
 if not self.visible then return end
 self.visible=false;self.overlay.layer.Visible=false;self.ring.hide()
end
function Picker:move(direction)
 if not self.visible then return false end
 -- deck v2 Daily: right from the last card focuses the Daily button (gamepad / keys); left comes back
 local dailyReady=self.dailyButton and self.dailyButton.Visible and self.dailyInfo and self.dailyInfo.unlocked
 if self.dailyFocus then
  if direction<0 then self.dailyFocus=false;self:focus(#self.cards)end
  return true
 end
 if direction>0 and self.index==#self.cards and dailyReady then
  self.dailyFocus=true;if self.ring then self.ring.attach(self.dailyButton,10)end
  return true
 end
 local nextIndex=Picker.step(self.index,direction)
 if nextIndex~=self.index then
  self:focus(nextIndex);self:heatTapped()
  if self.callbacks.select then self.callbacks.select(self.cards[nextIndex].key)end
 end
 return true
end
function Picker:selected()return self.cards[self.index].key end
function Picker:confirm()
 if not self.visible then return false end
 if self.dailyFocus and self.dailyInfo and self.dailyInfo.unlocked and self.callbacks.daily then
  self.dailyFocus=false;self.callbacks.daily(self.dailyInfo);return true
 end
 Kit.pulse(self.start)
 if self.callbacks.start then self.callbacks.start(self:selected())end
 return true
end
return Picker
