-- Results content in the existing device's exact three LCD regions. This module
-- owns no wallet write, camera, shell, viewport size or transaction clock.
-- Beta 12 QA U7 (DASH-DECK-UI-LOOK), only while DeckLook.on() (the beta and Studio): the See you tomorrow strip (v2)
-- across the whole LCD under the panes, which give up 54 pt for it; the payout restyled (rows at 22, stat gains as
-- coloured rows with a level pill); in the stack layout the four actions compacted to 128 pt (Replay, Difficulty,
-- Hatch | Leave) with their own gamepad moves (DeckResultsLayout). Off: every path below is the one before.
local Run=game:GetService("RunService")
local Shared=game:GetService("ReplicatedStorage").Shared
local Copy=require(Shared.UICopy)
local Kit=require(script.Parent.DeckKit)
local C=require(script.Parent.CelebrationKit)
local Balls=require(Shared.BallThemes)
local Look=require(Shared.DeckLook)
local Layout=require(script.Parent.DeckResultsLayout)
local StatCatalog=require(Shared.StatCatalog)
local Flags=require(Shared.FeatureFlags)
-- Growth cuts (2026-11-25, live G1): the TOMORROW strip (TomorrowStrip) and the next-egg nudge (StarterBonus). On the
-- beta the v3 Coming up strip wins while the Sleepy Nest is on (TomorrowChips.live): one strip, never both.
local Chips=require(script.Parent.TomorrowChips)
-- Beta 34 QA: the computer text knob (DeckText) on the payout and goals panes, and the goals in words.
local DeckText=require(script.Parent.DeckText)
local GoalWords=require(Shared.GoalWords)
local Pips=require(script.Parent.DailyEggPips)
-- Deck v2 learn moments (DeckLearn, Fable DECK-V2-LEARN 1-3): the results card's one learn note (data.learn, built by
-- init.client; nil while FeatureFlags.DeckLearn is off): the Stars explainer's beats, "the Daily is open", the aim miss.
local Learn=require(script.Parent.DeckLearn)
local View={};View.__index=View
local ORDER={1,3,5,2} -- Replay, difficulty, Hatch eggs, Back to garden.
local function text(parent,name,value,size,color)
 local t=Kit.text(parent,"BodyMedium",value,color or "text",{Name=name,TextSize=size or 14,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top})
 t.Size=UDim2.new(1,-16,0,24);return t
end
local function pane(parent,name,r)
 local clip=Instance.new("CanvasGroup");clip.Name=name;clip.BackgroundTransparency=.05;clip.BorderSizePixel=0
 clip.Position=UDim2.fromOffset(r.x,r.y);clip.Size=UDim2.fromOffset(r.w,r.h);clip.ClipsDescendants=true;clip.ZIndex=parent.ZIndex+1;clip.Parent=parent
 Kit.corner(clip,10);Kit.stroke(clip,nil,1,.75)
 Kit.paint(clip,"BackgroundColor3","raised") -- Toy Shell: a tray on the LCD glass; bound once parented, so it takes the plate's glass (QA v760)
 return clip
end
local function scroll(parent,name)
 local s=Instance.new("ScrollingFrame");s.Name=name;s.BackgroundTransparency=1;s.BorderSizePixel=0;s.Size=UDim2.fromScale(1,1)
 s.ScrollBarThickness=3;s.ScrollingDirection=Enum.ScrollingDirection.Y;s.CanvasSize=UDim2.new();s.AutomaticCanvasSize=Enum.AutomaticSize.Y;s.ZIndex=parent.ZIndex+1;s.Parent=parent
 return s
end
local function labelAt(parent,name,value,size,color,x,y,w,h)
 local t=text(parent,name,value,size,color);t.Position=UDim2.fromOffset(x,y);t.Size=UDim2.fromOffset(w,h);return t
end
-- QA v735 D6 (results polish). Layout:
--   Payout (left): an eyebrow, one row per award with its amount in a right-hand column,
--     a rule, the total, today's line, and the wallet chip pinned at the foot (it counts
--     up with the payout; it used to sit on top of the headline's band).
--   Star (middle): the slanted display headline (CelebrationKit.banner, the old WIN font),
--     the round's name, the 3D Star turning all the way round, the count, the saved line.
--   Goals (right): every goal on its own short row with the round's numbers under them,
--     above a 2 x 2 action grid (a 4-high stack left room for one goal). Narrow columns
--     keep the scrolling stack.
-- The three panes share one top and one height when the device gives them the same
-- column height (the middle one used to be the taller board rect).
View.Entry={dim=.22,middle={.04,.30},left={.12,.30},right={.18,.30},headline={.20,.32},star={.14,.44},rise=12,slide=14}
-- The display headline without CelebrationKit.banner's speed lines: in a phone's narrow
-- Star column the lines took half the width and the words shrank to 11 px. Same display
-- face, same gold drop shadow, same 3 degree slant; `set` sizes the box to the words.
local function headline(parent,size)
 local root=Kit.frame(parent,"Headline",nil,UDim2.new(),UDim2.fromOffset(10,10));root.AnchorPoint=Vector2.new(.5,.5);root.Rotation=-3
 local scale=Kit.node("UIScale",root,{Scale=1})
 local shadow=C.display(root,"",size,C.Gold,{Name="Shadow",TextXAlignment=Enum.TextXAlignment.Center})
 local main=C.display(root,"",size,C.White,{Name="Line",TextXAlignment=Enum.TextXAlignment.Center});main.ZIndex=shadow.ZIndex+1
 local api={root=root,scale=scale,label=main,shadow=shadow}
 function api.set(value,_,shadowColor)
  main.Text,shadow.Text=value,value
  local w=C.measure(value,size).X+8;local h=size+8
  local drop=math.max(2,math.floor(size*.08))
  root.Size=UDim2.fromOffset(w+drop,h+drop)
  main.Position,main.Size=UDim2.new(),UDim2.fromOffset(w,h)
  shadow.Position,shadow.Size=UDim2.fromOffset(drop,drop),UDim2.fromOffset(w,h)
  shadow.TextColor3=shadowColor or C.Gold
 end
 return api
end
-- Which strip the panes make room for: "v3" (the Coming up strip, DeckLook on and a model), "live" (the TOMORROW
-- row, PC only: TomorrowChips.live), or "none". Part of DeckResults' view key, so a switch flip between two results
-- screens rebuilds the view (never mid-screen).
function View.stripChoice(owner,v)
 if Look.on()and owner.tomorrowModel~=nil and owner:tomorrowModel()~=nil then return "v3"end
 if not v.phone and Chips.live()then return "live"end
 return "none"
end
function View.new(owner,v)
 local self=setmetatable({owner=owner,view=v,buttons={},opened=os.clock()},View)
 local root=Instance.new("Frame");root.Name="InPlaceResults";root.Size=UDim2.fromScale(1,1);root.BackgroundTransparency=1;root.BorderSizePixel=0;root.ClipsDescendants=true;root.ZIndex=50;root.Parent=owner.host;self.root=root;Kit.paint(root,"BackgroundColor3","well")
 local l,r=v.left,v.right
 local m=if l.h==r.h and l.y==r.y then{x=v.center.x,y=l.y,w=v.center.w,h=l.h}else v.center
 -- U7 (v3): with the strip on, the panes give up its row and the strip runs under all three.
 self.v3=Look.on()
 local choice=View.stripChoice(owner,v)
 self.stripOn=choice=="v3"
 if self.v3 then
  local panes=Layout.panes(l,m,r,self.stripOn)
  l,m,r=panes.left,panes.middle,panes.right
  self.stripBox=panes.strip
 end
 -- Growth cuts (TomorrowStrip, PC/tablet/console): a 36 px row at the LCD's foot across the three panes, which
 -- each give up 42 px (the strip's height and its 6 px gap). Reserved whenever the live strip applies (never with the
 -- v3 strip, nor while the Sleepy Nest owns the moment); it stays empty while the round saves. Phones keep their panes
 -- and get a block in the Payout pane instead (paint).
 if choice=="live"then
  local bottom=math.max(l.y+l.h,r.y+r.h,m.y+m.h)
  local top=bottom-Chips.Height
  local function cut(rect)return{x=rect.x,y=rect.y,w=rect.w,h=math.max(48,math.min(rect.h,top-Chips.Gap-rect.y))}end
  l,r,m=cut(l),cut(r),cut(m)
  self.stripRect={x=l.x,y=top,w=(r.x+r.w)-l.x,h=Chips.Height}
 end
 self.regions={left=l,right=r,middle=m}
 self.left=pane(root,"PayoutRegion",l);self.right=pane(root,"OutcomeRegion",r);self.middle=pane(root,"StarRegion",m)
 self.payout=scroll(self.left,"PayoutRows");self.goals=scroll(self.right,"Goals")
 -- Actions: a 2 x 2 grid when two 44 px buttons fit side by side, else the stack.
 self.grid=r.w>=176 and r.h>=2*44+4+12+70
 -- beta 44 note 21: the grid's keys 8 apart past their lips (DeckResultsLayout.grid)
 local gridL=Layout.grid(r.w-12)
 local actionHeight=if self.grid then gridL.total else 4*44+3*4
 self.scrollActions=not self.grid and r.h<actionHeight+68
 -- U7 (v3): the stack compacted to 128 pt (164 when Hatch and Leave cannot share a row).
 -- Fable PHONE-READABILITY (Spencer 2026-12-03 "make sure everything is readable on mobile"): the phone card's own rules.
 self.phoneText=self.v3 and v.phone==true and Flags.DeckPhoneText==true
 if self.v3 and not self.grid then
  self.compact=Layout.actions(r.w,{Copy.get("results.inPlace.hatchShort"),Copy.get("results.leave.narrow")},function(value,size)return Kit.measure(value,"Button",size).X end,
   if self.phoneText then {pad=6,gap=6,sizes={13,12}}else nil)
  actionHeight=self.compact.total
  self.scrollActions=false
 end
 self.actions=self.scrollActions and scroll(self.right,"ResultActions")or Instance.new("Frame")
 if not self.scrollActions then
  self.actions.Name="ResultActions";self.actions.BackgroundTransparency=1;self.actions.BorderSizePixel=0;self.actions.ZIndex=self.right.ZIndex+2;self.actions.Parent=self.right
  -- beta 44 note 21: the compact stack sits Layout.Pad (8) in from the sides and the foot
  local inset=if self.compact then Layout.Pad else 6
  self.actions.Position=UDim2.fromOffset(inset,r.h-actionHeight-inset);self.actions.Size=UDim2.fromOffset(r.w-2*inset,actionHeight)
  self.goals.Size=UDim2.new(1,0,0,r.h-actionHeight-12);self.goalsH=r.h-actionHeight-12
  -- QA v751 P1 follow-up: the fitted phone shell left this pane 14 px shorter (263 px on a
  -- 750x402 phone), which cut the second goal off above the four-button stack. A pane with
  -- room for under two full rows closes the title and row spacing so both goals show.
  self.tightGoals=r.h-actionHeight-12<78
 else
  self.goals.Size=UDim2.new(1,0,0,math.min(64,r.h*.35))
  self.actions.Position=UDim2.new(0,0,0,math.min(64,r.h*.35)+4);self.actions.Size=UDim2.new(1,0,1,-math.min(64,r.h*.35)-4)
 end
 -- Payout: rows scroll above the pinned wallet chip.
 local pad=10
 self.amountWidth=if self.phoneText then 30 else 44
 -- v3 (FABLE-REVIEW-R1 8): the rows stop 42 above the pane's bottom and the chip sits 8 above it, so nothing
 -- draws under the chip (Studio check beta 12: the chip covered the Energy row).
 self.payout.Size=UDim2.new(1,0,1,if self.v3 then -Layout.payoutFoot()else -34)
 self.payoutTitle=labelAt(self.payout,"Payout","Payout",12,"soft",pad,8,l.w-2*pad,16)
 self.rows={};self.amounts={}
 for i=1,5 do -- growth cuts: a fifth row for the Welcome bonus (the list scrolls)
  self.rows[i]=labelAt(self.payout,"Row"..i,"",13,"text",pad,30+(i-1)*26,l.w-2*pad-self.amountWidth-4,22)
  local amount=labelAt(self.payout,"Amount"..i,"",13,"text",l.w-pad-self.amountWidth,30+(i-1)*26,self.amountWidth,22)
  amount.TextXAlignment=Enum.TextXAlignment.Right;amount.TextWrapped=false;self.amounts[i]=amount
 end
 self.rule=Kit.frame(self.payout,"Rule","text",UDim2.fromOffset(pad,134),UDim2.fromOffset(l.w-2*pad,1));self.rule.BackgroundTransparency=.8
 self.total=labelAt(self.payout,"Total","",16,"stars",pad,140,l.w-2*pad,24)
 self.today=labelAt(self.payout,"Today","",12,"soft",pad,166,l.w-2*pad,18)
 -- v2 S3: the round's stat gains under today's line, one stat a line in its colour.
 self.statsTitle=labelAt(self.payout,"StatsTitle",Copy.get("stats.results.label"),12,"soft",pad,190,l.w-2*pad,16)
 self.statsGains=labelAt(self.payout,"StatsGains","",12,"text",pad,208,l.w-2*pad,18);self.statsGains.RichText=true
 -- QA v751 P5: the 28 px chip (Kit.WalletSpec[28]) carries the 3D WalletStar; the 20 px one
 -- had an 11 px Star, under WalletStar.MinSize, so it stayed a flat glyph.
 self.wallet=Kit.wallet(self.left,28);self.wallet.root.AnchorPoint=Vector2.new(0,1)
 self.wallet.root.Position=UDim2.fromOffset(pad,l.h-(if self.v3 then Layout.WalletBottom else 4))
 -- Goals.
 self.goalLabels={}
 self.goalTitle=labelAt(self.goals,"GoalTitle","Goals",12,"soft",pad,if self.tightGoals then 4 else 8,r.w-2*pad,16)
 for i=1,3 do self.goalLabels[i]=labelAt(self.goals,"Goal"..i,"",13,"text",pad,28+(i-1)*24,r.w-2*pad,22)end
 self.metrics=labelAt(self.goals,"Metrics","",12,"soft",pad,104,r.w-2*pad,32)
 local names={[1]="Replay",[3]="Difficulty",[5]="Hatch eggs",[2]="Back to garden"}
 local cell=gridL.cell
 for i,id in ipairs(ORDER)do
  local size=if self.grid then Vector2.new(cell,44)else Vector2.new(math.max(44,r.w-12),44)
  local button
  local row=self.compact and self.compact.rows[id]
  if row then
   -- U7 (v3): Replay primary at 15; the cream keys with a 3 pt lip, radius 10, at 13 (or 11 to fit a half).
   button=Kit.button(self.actions,"Action"..id,{text=names[id],size=Vector2.new(row.w,row.h),textSize=if id==1 then 15 else self.compact.textSize,selectable=false,
    variant=if id==1 then "primary"else nil,lip=if id==1 then nil else 3,radius=if id==1 then nil else 10,compact=true})
   button.Position=UDim2.fromOffset(row.x,row.y)
   if id==3 then
    -- Difficulty steps: a soft chevron 12 pt in from each side.
    for side,glyph in pairs({[-1]="‹",[1]="›"})do
     local mark=Kit.text(button,"Strong",glyph,"soft",{Name="Step",AnchorPoint=Vector2.new(if side<0 then 0 else 1,.5),
      Position=UDim2.new(if side<0 then 0 else 1,side*-12,.5,0),Size=UDim2.fromOffset(12,row.h),TextSize=18,TextXAlignment=Enum.TextXAlignment.Center})
     mark.TextColor3=Color3.fromHex("#4A4972");mark.ZIndex=button.ZIndex+6;Kit.fixedText(mark)
    end
   end
  else
   button=Kit.button(self.actions,"Action"..id,{text=names[id],size=size,textSize=if self.grid or r.w<150 then 13 else 15,selectable=false,variant=if id==1 then "primary"else nil})
   button.Position=if self.grid then UDim2.fromOffset(gridL.at(i))else UDim2.fromOffset(self.scrollActions and 6 or 0,(i-1)*48)
  end
  button:SetAttribute("ResultAction",id)
  self.buttons[id]=button
  button.Activated:Connect(function()owner.focus=id;self:paintFocus();self:activate(id)end)
 end
 -- Star column: headline, round name, Star, count, saved line.
 local narrow=m.w<180
 self.headlineSize=if narrow then 24 else 30
 self.headline=if narrow then headline(self.middle,self.headlineSize)else C.banner(self.middle,{size=self.headlineSize,rotation=-3})
 -- U7 (v3) with the strip on: the headline, name and Star's band move up so the Star stays about 80 pt.
 local tight=self.stripOn and narrow
 self.headline.root.Position=UDim2.fromOffset(math.floor(m.w/2),if tight then 26 elseif narrow then 28 else 36)
 self.title=self.headline.label -- the headline's own label (specs and callers read .Text)
 self.subtitle=labelAt(self.middle,"RoundTitle","",12,"soft",8,if tight then 46 elseif narrow then 50 else 64,m.w-16,18);self.subtitle.TextXAlignment=Enum.TextXAlignment.Center;self.subtitle.TextWrapped=false;self.subtitle.TextTruncate=Enum.TextTruncate.AtEnd
 local top=if tight then 58 elseif narrow then 70 else 86
 local foot=if tight then 52 elseif narrow then 64 else 76
 local starSize=math.max(36,math.min(m.w*.62,(m.h-top-foot)*.78,128))
 local PH=View.Phone
 if self.phoneText then
  -- A2: headline at 26, the stamp row at 44, the Star in the band from 76 to the count's top less 4, the count over the foot
  self.headline.root.Position=UDim2.fromOffset(math.floor(m.w/2),PH.headlineY)
  top=PH.bandTop;foot=PH.countUp+4
  starSize=math.clamp(math.min(m.w*.5,(m.h-PH.countUp-4-PH.bandTop)*.9),40,96)
 end
 self.star=C.star(self.middle,starSize,{mesh=owner.options.starMesh~=false,cleanMaterial=true})
 self.star.root.Position=UDim2.fromOffset(math.floor(m.w/2),math.floor(top+(m.h-top-foot)/2))
 self.face=owner.buildStarFace(self.star,starSize)
 self.count=labelAt(self.middle,"RewardCount","",if narrow then 24 else 32,"stars",6,m.h-foot+4,m.w-12,34);self.count.TextXAlignment=Enum.TextXAlignment.Center;self.count.TextWrapped=false
 if self.phoneText then
  self.subtitle.Visible=false
  -- A5: a band under 40 (the Coming up strip on a small phone) hides the 3D Star; the stamps carry the card
  self.starHidden=m.h-PH.countUp-4-PH.bandTop<40
  if self.starHidden then self.star.root.Visible=false end
  self:buildPhoneStar(m)
 end
 self.saved=labelAt(self.middle,"Saved","",12,"soft",8,m.h-26,m.w-16,18);self.saved.TextXAlignment=Enum.TextXAlignment.Center
 self.countBaseY=self.count.Position.Y.Offset
 self:buildDailyEgg(m)
 -- Growth cuts (TomorrowStrip): the strip's tray (a CanvasGroup so it fades as one) and its today-chip hits, which
 -- sit on the root (outside the group's clip) and take input only once the strip has faded in.
 if self.stripRect then
  local s=self.stripRect
  local strip=Instance.new("CanvasGroup");strip.Name="TomorrowStrip";strip.BackgroundTransparency=.05;strip.BorderSizePixel=0
  strip.Position=UDim2.fromOffset(s.x,s.y);strip.Size=UDim2.fromOffset(s.w,s.h);strip.GroupTransparency=1;strip.ZIndex=root.ZIndex+1;strip.Parent=root
  Kit.corner(strip,10);Kit.stroke(strip,nil,1,.75);Kit.paint(strip,"BackgroundColor3","raised")
  self.strip=strip
 end
 self.stripHits={};self.phoneLines={}
 -- Beta 34 QA ("the font on the pocket deck could be bigger on computer too"): the payout and goals panes' text,
 -- once (DeckText; phones keep 1). The wallet chip sizes itself; the Star column and the strip keep their sizes.
 self.textBoost=DeckText.results(v.phone)
 self.wallet.root:SetAttribute("DeckTextKeep",true)
 DeckText.apply(self.left,self.textBoost);DeckText.apply(self.goals,self.textBoost)
 root.Destroying:Connect(function()self:hide()end)
 self.ring=Kit.focusRing(owner.host)
 return self
end
-- A size the paint writes later, under the same knob.
function View:sz(n)return DeckText.size(n,self.textBoost or 1,nil,true)end
-- Fable PHONE-READABILITY A2/A3 (phones): the Star pane's rows. countUp: the count's top above the pane's foot (82 over the
-- Daily chip); the foot note box 46 up and 38 tall; the Daily chip 50 up and 42 tall.
-- F5: the chip 38 tall with 6 clear under it (it sat 3 pt off the foot with the strip on)
View.Phone=table.freeze({headlineY=26,stampY=44,bandTop=76,countUp=76,countUpChip=78,footUp=46,footH=38,chipUp=44,chipH=38,
	glyph=26,slot=28,gold=Color3.fromHex("#FFD86B"),ink=Color3.fromHex("#15143A")})
local BOLD=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.Bold)
local function plainLabel(parent,name,size,color,x,y,w,h)
 local t=Instance.new("TextLabel");t.Name=name;t.BackgroundTransparency=1;t.BorderSizePixel=0;t.FontFace=BOLD;t.TextSize=size;t.TextColor3=color
 t.Position=UDim2.fromOffset(x,y);t.Size=UDim2.fromOffset(w,h);t.ZIndex=parent.ZIndex+3;t.Text="";t.TextXAlignment=Enum.TextXAlignment.Center
 t.Parent=parent;return t
end
function View:buildPhoneStar(m)
 local PH=View.Phone
 local gap=if m.w<150 then 8 else 10
 local rowW=3*PH.slot+2*gap
 local row=Instance.new("Frame");row.Name="StampRow";row.BackgroundTransparency=1;row.BorderSizePixel=0;row.ZIndex=self.middle.ZIndex+3
 row.Position=UDim2.fromOffset(math.floor((m.w-rowW)/2),PH.stampY);row.Size=UDim2.fromOffset(rowW,PH.slot);row.Visible=false;row.Parent=self.middle
 self.stampRow,self.stampGlyphs=row,{}
 for i=1,3 do
  local g=plainLabel(row,"Stamp"..i,PH.glyph,Color3.new(1,1,1),(i-1)*(PH.slot+gap),0,PH.slot,PH.slot);g.AutoLocalize=false
  local stroke=Instance.new("UIStroke");stroke.Color=PH.ink;stroke.Thickness=2;stroke.Parent=g
  local scale=Instance.new("UIScale");scale.Parent=g
  self.stampGlyphs[i]={label=g,stroke=stroke,scale=scale}
 end
 -- Deck v2 learn 1: the ring the Stars explainer walks over the three slots (white, 2 px, 30 x 30)
 local ring=Instance.new("Frame");ring.Name="LearnRing";ring.BackgroundTransparency=1;ring.BorderSizePixel=0;ring.Size=UDim2.fromOffset(30,30)
 ring.AnchorPoint=Vector2.new(.5,.5);ring.ZIndex=row.ZIndex+4;ring.Visible=false;ring.Parent=row
 local rc=Instance.new("UICorner");rc.CornerRadius=UDim.new(.5,0);rc.Parent=ring
 local rs=Instance.new("UIStroke");rs.Color=Color3.new(1,1,1);rs.Thickness=2;rs.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;rs.Parent=ring
 local rsc=Instance.new("UIScale");rsc.Parent=ring
 self.learnRing,self.learnRingScale,self.stampGap=ring,rsc,gap
 self.footNote=plainLabel(self.middle,"FootNote",13,Color3.new(1,1,1),8,m.h-PH.footUp,m.w-16,PH.footH);self.footNote.TextWrapped=true
 self.footNote.TextTruncate=Enum.TextTruncate.AtEnd
 local chip=Instance.new("Frame");chip.Name="DailyBoardChip";chip.BackgroundColor3=Color3.fromHex("#2B2F45");chip.BorderSizePixel=0
 chip.Position=UDim2.fromOffset(8,m.h-PH.chipUp);chip.Size=UDim2.fromOffset(m.w-16,PH.chipH);chip.ZIndex=self.middle.ZIndex+3;chip.Visible=false;chip.Parent=self.middle
 Kit.corner(chip,10)
 local cs=Instance.new("UIStroke");cs.Color=PH.gold;cs.Thickness=1.5;cs.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;cs.Parent=chip
 self.chipBest=plainLabel(chip,"Best",13,PH.gold,4,2,m.w-24,17);self.chipBest.TextTruncate=Enum.TextTruncate.AtEnd
 self.chipOpen=plainLabel(chip,"Open",13,Color3.new(1,1,1),4,19,m.w-24,17);self.chipOpen.Text=Copy.get("deck.daily.chip")
 local hit=Instance.new("TextButton");hit.Name="DailyBoardHit";hit.Text="";hit.BackgroundTransparency=1;hit.BorderSizePixel=0;hit.Selectable=false
 hit.Position=UDim2.fromOffset(0,m.h-PH.chipUp-2);hit.Size=UDim2.fromOffset(m.w,48);hit.ZIndex=self.middle.ZIndex+6;hit.Visible=false;hit.Parent=self.middle
 hit.Activated:Connect(function()local open=self.owner.options.onDailyBoard;if open and self.owner.visible then open()end end)
 self.chip,self.chipHit=chip,hit
end
-- Fable PHONE-READABILITY A4 (phones): one line a goal (tick + the tiny words: "✓ ● left"), 14 bold white, pitch 24
-- (20 at 13 for three in a short pane); the title only with room; no metrics line. A5: with the Coming up strip's short
-- pane, one summary row ("✓✓○ 2/3"), or the stack alone.
function View:paintPhoneGoals(data)
 local pad=8
 local rw=self.view.right.w
 local G=self.goalsH or 100
 local goals=data.goals or {}
 local n=math.min(#goals,#self.goalLabels)
 local done=0
 for i=1,n do if goals[i].done then done+=1 end end
 self.metrics.Visible=false
 local green='<font color="#43DB5F">✓</font>'
 local summary=n>0 and G<n*20+8
 local size,pitch=14,24
 if n>=3 and G<80 then size,pitch=13,20 end
 local title=not summary and n>0 and G>=24+n*24
 self.goalTitle.Visible=title
 if title then
  self.goalTitle.Position=UDim2.fromOffset(pad,6);self.goalTitle.TextSize=13;self.goalTitle.TextTransparency=0
  self.goalTitle.FontFace=Font.new(self.goalTitle.FontFace.Family,Enum.FontWeight.Bold);Kit.paint(self.goalTitle,"TextColor3","text")
 end
 local gy=if title then 30 else 6
 for i,label in ipairs(self.goalLabels)do
  local goal=goals[i]
  label.Visible=false
  if summary then
   if i==1 and G>=24 then
    local ticks={}
    for j=1,n do table.insert(ticks,if goals[j].done then green else "○")end
    label.Visible=true;label.Text=table.concat(ticks).."  "..done.."/"..n
   end
  elseif goal and i<=n then
   local words=if type(goal.words)=="table"then goal.words else {tostring(goal.tiny or goal.short or goal.text or "")}
   local line=words[#words]or ""
   local tick=if goal.done then green.." "else "○ "
   label.Visible=true;label.Text=tick..string.gsub(line,'size="(%d+)"','size="'..size..'"')
  end
  if label.Visible then
   label.RichText=true;label.TextWrapped=false;label.TextTruncate=Enum.TextTruncate.AtEnd;label.TextTransparency=0;label.TextSize=size
   label.FontFace=Font.new(label.FontFace.Family,Enum.FontWeight.Bold)
   label.Position=UDim2.fromOffset(pad,gy);label.Size=UDim2.fromOffset(rw-2*pad,pitch-2);Kit.localizeRich(label)
   gy+=pitch
  end
 end
end
-- One stamp glyph: earned and shown (gold, ink stroke) or not yet / missed (a faded white hollow star).
local function paintGlyph(g,lit)
 g.label.Text=if lit then "★"else "☆"
 g.label.TextColor3=if lit then View.Phone.gold else Color3.new(1,1,1)
 g.label.TextTransparency=if lit then 0 else .35
 g.stroke.Enabled=lit
end
function View:paintPhoneStar(data)
 local PH=View.Phone
 local m=self.regions.middle
 local st=data.stamps
 local rated=data.outcome=="clear"and type(st)=="table"and st.goals==true
 -- A2: the short headline when the long one would shrink under 0.8 ("PERFECT ROUND!" in a 140 pt pane)
 if rated and(self.headlineFit or 1)<.8 then
  for _,k in ipairs({"one","two","three"})do
   if self.headline.label.Text==Copy.get("deck.stars.headline."..k)then
    self.headline.set(Copy.get("deck.stars.headlineShort."..k),C.Gold,C.Gold)
    self.headlineFit=math.min(1,(m.w-8)/math.max(1,self.headline.root.Size.X.Offset))
    break
   end
  end
 end
 -- A2: three glyphs, Goals / Tidy / Sharp; each earned one pops in on its stamp's thunk (DeckResults.cueStamps' clock)
 self.stampRow.Visible=rated and not data.pending
 if self.stampRow.Visible then
  local on={st.goals,st.tidy,st.sharp}
  local seq=data.result and data.result.sequence or 0
  if self.stampSeq~=seq then
   self.stampSeq=seq;self.stampShown={}
   local reduced=self:reduced()
   for i=1,3 do
    if on[i]then
     if reduced then self.stampShown[i]=true
     else
      -- code review: timed from now, the frame DeckResults.cueStamps starts its thunks (a late receipt kept them apart)
      task.delay((self.owner.StampAt or .55)+(i-1)*(self.owner.StampGap or .35),function()
       if self.stampSeq~=seq or not self.root.Parent then return end
       self.stampShown[i]=true;local g=self.stampGlyphs[i];paintGlyph(g,true)
       g.scale.Scale=1.6
       game:GetService("TweenService"):Create(g.scale,TweenInfo.new(.18,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
      end)
     end
    end
   end
  end
  for i,g in ipairs(self.stampGlyphs)do paintGlyph(g,on[i]==true and self.stampShown[i]==true)end
 end
 self:paintPhoneFoot(data,rated)
end
-- A3: the foot, first match wins: saving, a learn note (Deck v2 learn: top priority on its card), the Daily chip, the best
-- note, the missed stamp, the saved / next-egg line.
local MEDIUM=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.Medium)
function View:paintPhoneFoot(data,rated)
 local PH=View.Phone
 local m=self.regions.middle
 local chip=nil
 local note,gold=nil,false
 local learnText,learnGold,learnSize=self:learnFoot(data)
 if data.pending then note=Copy.get("results.saved.pending")
 elseif learnText then note,gold=learnText,learnGold
 elseif data.dailyRound and type(data.dailyChip)=="table"and self.owner.options.onDailyBoard then chip=data.dailyChip
 elseif data.newBest and data.bestNote then note,gold=data.bestNote,true
 else
  local hint=if rated and self.owner.stampHint then self.owner.stampHint(data)else nil
  if hint then note=hint else note=self.saved.Text;gold=self.savedReady==true end
 end
 self.saved.Visible=false
 self.chip.Visible=chip~=nil;self.chipHit.Visible=chip~=nil
 if chip then
  local line=if chip.best then(if chip.place then Copy.get("deck.daily.chipLine",{best=chip.best,place=chip.place})else tostring(chip.best))else nil
  self.chipBest.Visible=line~=nil;self.chipBest.Text=line or ""
  self.chipOpen.Position=UDim2.fromOffset(4,if line then 19 else 10)
 end
 self.footNote.Visible=chip==nil and note~=nil and note~=""
 self.footNote.Text=note or "";self.footNote.TextColor3=if gold then PH.gold else Color3.new(1,1,1)
 -- Deck v2 learn: Medium at its size (13 when a translation runs past one line at 14; the box wraps two at 13)
 if learnText and not data.pending then
  self.footNote.FontFace=MEDIUM
  self.footNote.TextSize=if learnSize>13 and Kit.measure(learnText,"BodyMedium",learnSize).X>m.w-16 then 13 else learnSize
 else self.footNote.FontFace=BOLD;self.footNote.TextSize=13 end
 self.count.TextSize=24
 self.count.Position=UDim2.fromOffset(6,m.h-(if chip then PH.countUpChip else PH.countUp));self.count.Size=UDim2.fromOffset(m.w-12,28)
end
-- ── Deck v2 learn (DeckLearn, Fable DECK-V2-LEARN 1-3) ────────────────────────────────────────────────────────────
-- The Stars explainer latches for its card (its result sequence) once saved: beat 4's bit changes data.learn, and the
-- line stays until the card closes. Closed before beat 4: no bit, so it plays on the next rated win.
function View:learnLatch(data)
 local seq=data.result and data.result.sequence or 0
 if self.learnStars and self.learnStars.seq~=seq then self.learnStars=nil;if self.learnRing then self.learnRing.Visible=false end end
 local l=data.learn
 if self.learnStars==nil and type(l)=="table"and l.kind=="stars"and not data.pending then
  self.learnStars={seq=seq,heat=l.heat,amount=l.amount,done=l.done,beat=0,savedAt=os.clock()}
 end
end
-- The learn note on the foot now: text, gold, size; nil when none (or the explainer has not started).
function View:learnFoot(data)
 if data.pending then return nil end
 local st=self.learnStars
 if st then
  if st.beat<=0 then return nil end
  return Copy.get(Learn.starsKey(st.beat,st.heat),{amount=st.amount or "…"}),st.beat==4,14
 end
 local l=data.learn
 if type(l)=="table"and l.kind=="daily"and l.text then return l.text,true,14 end
 if type(l)=="table"and l.kind=="aim"and l.text then return l.text,false,13 end
 return nil
end
-- Desktop: the Star pane's saved line carries the note instead (13, up to two lines), no ring.
function View:paintLearnDesktop(data)
 local text,gold=self:learnFoot(data)
 if not text then
  if self.learnDesk then self.learnDesk=false;self.saved.TextSize=12;self.saved.TextWrapped=true end
  return
 end
 local m=self.regions.middle
 self.learnDesk=true
 self.saved.Visible=true;self.saved.Text=text;self.saved.TextSize=13;self.saved.TextWrapped=true
 Kit.paint(self.saved,"TextColor3",if gold then "stars"else "text")
 local two=Kit.measure(text,"BodyMedium",13).X>m.w-16
 self.saved.Position=UDim2.fromOffset(8,if two then m.h-34 else m.h-26);self.saved.Size=UDim2.fromOffset(m.w-16,if two then 32 else 18)
end
-- One beat of the Stars explainer: the ring to slot 1-3 (a single pulse, deck_tidy_relight), or beat 4 (the ring goes,
-- the earned glyphs pop once together, the bit). The line fades in 0.12 s. Reduced Motion: no pulse or pop.
function View:learnBeat(st)
 local reduced=self:reduced()
 local Tween=game:GetService("TweenService")
 local ring=self.learnRing
 if st.beat<=3 then
  if ring and self.stampRow and self.stampRow.Visible then
   local PH=View.Phone
   ring.Position=UDim2.fromOffset((st.beat-1)*(PH.slot+(self.stampGap or 10))+PH.slot/2,PH.slot/2);ring.Visible=true
   self.learnRingScale.Scale=1
   if not reduced then Tween:Create(self.learnRingScale,TweenInfo.new(.15,Enum.EasingStyle.Sine,Enum.EasingDirection.Out,0,true),{Scale=1.15}):Play()end
  end
  local audio=self.owner.options.audio
  if audio and audio.play then pcall(function()audio:play(Learn.StarsRingCue,1,Learn.StarsRingVolume)end)end
 else
  if ring then ring.Visible=false end
  if not reduced and self.stampGlyphs and self.stampShown then
   for i,g in ipairs(self.stampGlyphs)do
    if self.stampShown[i]then g.scale.Scale=1.2;Tween:Create(g.scale,TweenInfo.new(.18,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Scale=1}):Play()end
   end
  end
  if st.done and not st.marked then st.marked=true;pcall(st.done)end
 end
 local data=self.data
 if not data then return end
 local label
 if self.phoneText then
  local st2=data.stamps
  self:paintPhoneFoot(data,data.outcome=="clear"and type(st2)=="table"and st2.goals==true)
  label=self.footNote
 else self:paintLearnDesktop(data);label=self.saved end
 if label and not reduced then
  label.TextTransparency=1
  Tween:Create(label,TweenInfo.new(.12),{TextTransparency=0}):Play()
 end
end
-- Each frame: the explainer starts 0.6 s after the count "+N ★" lands (saved, the stamps' thunks done, the count-up over).
function View:learnStep(t)
 local st=self.learnStars
 local data=self.data
 if not st or not data or data.pending then return end
 if not st.landed then
  local fb=self.owner.feedback
  st.sawCount=st.sawCount or(fb and fb.active==true)
  local stampsDone=t>=(self.owner.StampAt or .55)+2*(self.owner.StampGap or .35)+.2
  if stampsDone and not(fb and fb.active)and(st.sawCount or os.clock()-st.savedAt>=3)then st.landed=os.clock()end
  if not st.landed then return end
 end
 local beat=Learn.starsBeat(os.clock()-st.landed)
 if beat~=st.beat then st.beat=beat;self:learnBeat(st)end
end
-- A new results screen in a reused view: the strip waits for this round's count-up, the focus rule runs again.
function View:reset()
 self.countEnded=nil;self.hatchFocused=nil;self.stampSeq=nil -- code review: a reused view never keeps the last round's stamps
 self.eggSeq=nil
 self.learnStars=nil;if self.learnRing then self.learnRing.Visible=false end -- deck v2 learn: never the last card's beats
end
-- ── The weekly Daily egg (Fable WEEKLY-DAILY-EGG "Where it shows", "Revised 12-03") ──────────────────────────────────
-- Only on the Daily round that counted today (data.dailyEgg = DailyEggPips.result: the saved receipt's dailyEgg), once
-- saved: five pips, the new one stamping in 0.3 s after the last stamp (after the headline on a miss) with
-- deck_tidy_relight; the 5th sweeps gold with deck_stamp_3 then deck_stamp_perfect (only the stamp cue after a
-- three-stamp round, held 0.9 s). Phones: the row sits over the Daily chip (or the foot note) and the count moves up one
-- row; the text drops to the short line, then to the pips alone, never under 13 pt; on the 5th day the row itself is
-- the "Hatch it ›" tap. Desktop: the row at the pane's foot under the saved line (which moves up a row); on the 5th day
-- the saved line's slot holds the "Hatch it" button, or the plain wait / saved line when the egg cannot be hatched today.
function View:buildDailyEgg(m)
 self.eggRow=Pips.new(self.middle,8,0,m.w-16,{align="center",name="DailyEggPips"})
 local go=Instance.new("TextButton");go.Name="DailyEggGo";go.AutoButtonColor=true;go.Text=Copy.get("deck.daily.egg.go");go.TextSize=14
 go.FontFace=BOLD;go.TextColor3=View.Phone.ink;go.BackgroundColor3=View.Phone.gold;go.BorderSizePixel=0;go.Visible=false
 go.Size=UDim2.fromOffset(math.min(140,m.w-16),26);go.ZIndex=self.middle.ZIndex+6;go.Selectable=false;go.Parent=self.middle
 Kit.corner(go,13)
 go:SetAttribute("AccessibleLabel",Copy.get("deck.daily.egg.go"))
 go.Activated:Connect(function()
  local open=self.owner.callbacks.dailyEgg
  if open and self.owner.visible and not(self.data and self.data.pending)then open()end
 end)
 self.eggGo=go
end
function View:paintDailyEgg(data)
 local row,go=self.eggRow,self.eggGo
 if not row then return end
 local m=self.regions.middle
 local e=if data.pending then nil else data.dailyEgg
 row.root.Visible=e~=nil;go.Visible=false
 if not self.phoneText then self.count.Position=UDim2.fromOffset(self.count.Position.X.Offset,self.countBaseY);self.saved.Visible=true end
 -- Studio check (beta 75): on a phone the row and the raised count ran into the 3D Star; with the row on, the Star steps
 -- aside (the stamps and the count carry the card), and comes back on any other round
 if self.phoneText then self.star.root.Visible=e==nil and not self.starHidden end
 if not e then self.eggSeq=nil;return end
 local lift=Pips.Height+4
 local width=m.w-16
 local function measure(t,size)return Kit.measure(t,"BodyMedium",size).X end
 local text
 if self.phoneText then
  local PH=View.Phone
  local chipOn=self.chip~=nil and self.chip.Visible
  row:place(8,m.h-(if chipOn then PH.chipUp else PH.footUp)-Pips.Height-2,width)
  self.count.Position=UDim2.fromOffset(self.count.Position.X.Offset,self.count.Position.Y.Offset-lift)
  if e.go then
   text=Pips.fit(width,e.need,{e.text.." · "..e.go.." ›",e.go.." ›"},measure)
   -- the row is the tap (a 32 pt hit over it)
   go.Text="";go.BackgroundTransparency=1;go.AutoButtonColor=false
   go.Position=UDim2.fromOffset(0,row.root.Position.Y.Offset-8);go.Size=UDim2.fromOffset(m.w,Pips.Height+16);go.Visible=true
  elseif e.wait then text=Pips.fit(width,e.need,{e.wait,Copy.get("deck.daily.egg.tileDone")},measure)
  else text=Pips.fit(width,e.need,{e.text,e.short},measure)end
 else
  row:place(8,m.h-Pips.Height-6,width)
  self.count.Position=UDim2.fromOffset(self.count.Position.X.Offset,self.countBaseY-lift)
  local two=self.saved.Size.Y.Offset>18
  local savedY=m.h-(if two then 31 else 26)-lift
  self.saved.Position=UDim2.fromOffset(8,savedY)
  text=Pips.fit(width,e.need,{e.text,e.short},measure)
  if e.go then
   self.saved.Visible=false
   go.Text=e.go;go.BackgroundTransparency=0;go.AutoButtonColor=true
   go.Size=UDim2.fromOffset(math.min(140,width),26)
   go.Position=UDim2.fromOffset(math.floor((m.w-go.Size.X.Offset)/2),savedY+(if two then 28 else 18)-26)
   go.Visible=true
  elseif e.wait then
   self.saved.Visible=true;self.saved.Text=e.wait;Kit.paint(self.saved,"TextColor3","soft")
  end
 end
 -- The stamp-in, once a round (the sequence of the saved receipt); Reduced Motion: filled at once, the sounds stay.
 local seq=data.result and data.result.sequence or 0
 local fifth=e.earned==true
 local reduced=self:reduced()
 if self.eggSeq~=seq then
  self.eggSeq=seq;self.eggStamped=reduced
  local at,perfect=Pips.stampDelay(data.stamps,self.owner.StampAt,self.owner.StampGap,fifth)
  local audio=self.owner.options.audio
  local function play(cue)if audio and audio.play then pcall(function()audio:play(cue[1],1,cue[2])end)end end
  local function tick(name)pcall(function()require(script.Parent.Haptics).play(name)end)end
  task.delay(if reduced then 0 else at,function()
   if self.eggSeq~=seq or not self.root.Parent then return end
   self.eggStamped=true
   row:stamp(e.days,fifth,reduced)
   if fifth then
    play(Pips.Cue.fifth);tick("merge3")
    if not perfect then task.delay(Pips.Cue.chordAfter,function()if self.eggSeq==seq then play(Pips.Cue.chord);tick("merge3")end end)end
   else play(Pips.Cue.day);tick("skip")end
  end)
 end
 -- before the stamp: the days before this one (the new pip still empty); after it (or reduced): all of them
 local shown=if self.eggStamped then e.days else e.days-1
 row:set(e.need,shown,text,fifth and self.eggStamped)
 row.root:SetAttribute("AccessibleLabel",e.text)
end
local function chipHit(self,parent,name,x,y,w,h)
 local hit=Instance.new("TextButton");hit.Name=name;hit.Text="";hit.AutoButtonColor=false;hit.BackgroundTransparency=1;hit.BorderSizePixel=0
 hit.Selectable=false;hit.Position=UDim2.fromOffset(x,y);hit.Size=UDim2.fromOffset(w,h);hit.ZIndex=parent.ZIndex+5;hit.Parent=parent
 hit:SetAttribute("TomorrowChip",true)
 hit.Activated:Connect(function()
  if not hit.Active or not self.owner.visible or(self.data and self.data.pending)then return end
  local callback=self.owner.callbacks.quests
  if callback then callback()end
 end)
 table.insert(self.stripHits,hit)
 return hit
end
local function clearStrip(self)
 for _,hit in ipairs(self.stripHits)do hit:Destroy()end
 self.stripHits={}
 for _,item in ipairs(self.phoneLines)do item:Destroy()end
 self.phoneLines={}
 if self.strip then for _,child in ipairs(self.strip:GetChildren())do if child:GetAttribute("StripItem")then child:Destroy()end end end
end
local function signature(model,pending)
 if pending or not model then return "none"end
 local parts={}
 for _,group in ipairs({model.before,model.after})do for _,chip in ipairs(group)do table.insert(parts,chip.id..":"..chip.text..":"..chip.color)end;table.insert(parts,"|")end
 return table.concat(parts,";")
end
-- PC row: the laid-out chips, the eyebrow between today's and tomorrow's. Rebuilt only when its words change.
function View:paintStrip(data)
 if not self.strip then return end
 local model=if data.tomorrow then data.tomorrow.wide else nil
 local key=signature(model,data.pending)
 if key==self.stripKey then return end
 self.stripKey=key;clearStrip(self)
 self.stripModel=if key=="none"then nil else model
 if not self.stripModel then self.countEnded=nil;return end
 local s=self.stripRect
 local layout=Chips.layout(model,s.w,function(text,size)return Kit.measure(text,"BodyMedium",size).X end)
 for index,item in ipairs(layout.items)do
  if item.kind=="eyebrow"then
   local t=Kit.text(self.strip,"BodyMedium",Copy.get("tomorrow.label"),"soft",{Name="Eyebrow",TextSize=Chips.EyebrowSize,Position=UDim2.fromOffset(item.x,0),Size=UDim2.fromOffset(item.w+4,s.h)})
   t:SetAttribute("StripItem",true)
  else
   local chip=item.chip
   local icon=Kit.icon(self.strip,chip.icon,Chips.Icon,chip.color);icon.Position=UDim2.fromOffset(item.x,math.floor((s.h-Chips.Icon)/2));icon:SetAttribute("StripItem",true)
   local label=Kit.text(self.strip,"BodyMedium",chip.text,chip.color,{Name="Chip_"..chip.id,TextSize=Chips.TextSize,TextWrapped=false,
    Position=UDim2.fromOffset(item.x+Chips.Icon+Chips.IconGap,0),Size=UDim2.fromOffset(item.w-Chips.Icon-Chips.IconGap+4,s.h)})
   label:SetAttribute("StripItem",true)
   if chip.today then
    local hit=chipHit(self,self.root,"TomorrowHit"..index,s.x+item.x-4,s.y+math.floor(s.h/2-Chips.Hit/2),item.w+8,Chips.Hit)
    hit.Active=false;hit.Interactable=false
   end
  end
 end
end
-- Phone block (in the Payout pane, where the TODAY line sits): today lines first (full-width 44 px hits), then
-- the eyebrow and one line a chip. Returns its height (0 when there is no block).
function View:paintPhoneBlock(data,y)
 local model=if data.tomorrow then data.tomorrow.phone else nil
 local key=signature(model,data.pending)..":"..y
 if key==self.stripKey then return self.phoneHeight or 0 end
 self.stripKey=key;clearStrip(self)
 if data.pending or not model then self.phoneHeight=0;return 0 end
 local P=Chips.Phone;local pad=10;local lw=self.view.left.w
 local at=y
 local function line(chip,today)
  local h=if today then P.todayLine else P.line
  local icon=Kit.icon(self.payout,chip.icon,P.icon,chip.color);icon.Position=UDim2.fromOffset(pad,at+math.floor((h-P.icon)/2))
  local label=labelAt(self.payout,"Chip_"..chip.id,chip.text,P.text,chip.color,pad+P.icon+5,at,lw-2*pad-P.icon-5,h)
  label.TextYAlignment=Enum.TextYAlignment.Center;label.TextWrapped=false;label.TextTruncate=Enum.TextTruncate.AtEnd
  table.insert(self.phoneLines,icon);table.insert(self.phoneLines,label)
  if today then chipHit(self,self.payout,"TomorrowHit_"..chip.id,0,at+math.floor(h/2-P.hit/2),lw,P.hit)end
  at+=h
 end
 for _,chip in ipairs(model.before)do line(chip,true)end
 if #model.after>0 then
  local eyebrow=labelAt(self.payout,"TomorrowEyebrow",Copy.get("tomorrow.label"),P.eyebrow,"soft",pad,at+2,lw-2*pad,16)
  table.insert(self.phoneLines,eyebrow);at+=18
  for _,chip in ipairs(model.after)do line(chip,false)end
 end
 self.phoneHeight=at-y
 return self.phoneHeight
end
function View:reduced()
 local value=self.owner.options.reduce
 return(type(value)=="function"and value()==true)or value==true or Kit.reduced()
end
-- U7 (v3): the payout pane restyled. Rows at 22, the total in Stars, today's line only without the strip, the stat
-- gains as rows (a dot and the name in the stat's colour, the gain, a "Lv n" pill on a level-up); the strip under all
-- three panes.
function View:paintPayoutV3(data,pad,lw)
 self.payoutTitle.Text=string.upper(self.payoutTitle.Text);self.payoutTitle.TextSize=self:sz(11);self.payoutTitle.Position=UDim2.fromOffset(pad,8)
 -- Fable PHONE-READABILITY A1 (phones): no eyebrow, pad 8, one-line 14 pt rows with the short labels, a 16 pt total,
 -- no today line (the wallet chip is the running total), the stats always two to a line
 local phone=self.phoneText==true
 if phone then pad=8;self.payoutTitle.Visible=false end
 local nameWidth=lw-2*pad-self.amountWidth-4
 -- Beta 14 B6: the blocks fitted to the scroll window (Layout.payoutPlan): tighter rows and gaps, then stats two to a
 -- line, so nothing is cut at the window's foot (shot 5: the second stat sat under the edge).
 local shown,heights=0,{}
 for i,row in ipairs(self.rows)do
  local item=data.rows and data.rows[i]
  if item then shown+=1;heights[shown]=if phone then 22 else math.ceil(Kit.measure(item.name,"BodyMedium",row.TextSize,nameWidth).Y*row.LineHeight)+2 end
 end
 local noStars=not data.pending and(data.earned or 0)==0
 local plan=Layout.payoutPlan(lw,self.regions.left.h,shown,#(data.stats or {}),{noStars=noStars,today=not self.stripOn and not phone,heights=heights,
  title=if phone then 8 else nil,paired=phone})
 self.payoutPlan=plan
 local y=if phone then 8 else 28
 for i,row in ipairs(self.rows)do
  local item=data.rows and data.rows[i]
  local amount=self.amounts[i]
  row.Visible=item~=nil;amount.Visible=item~=nil
  if item then
   row.Text=if phone then(item.short or item.name)else item.name
   -- Growth cuts: the Welcome bonus row reads in gold.
   Kit.paint(row,"TextColor3",if item.gold then "stars"else "text");Kit.paint(amount,"TextColor3",if item.gold then "stars"else "text")
   amount.Text=(if item.signed then "+"else "")..tostring(item.amount)
   if phone then
    -- one line: 14, a step to 13 when the short label is still over, then an ellipsis
    row.TextWrapped=false;row.TextTruncate=Enum.TextTruncate.AtEnd;row.FontFace=Font.new(row.FontFace.Family,Enum.FontWeight.Medium)
    row.TextSize=if Kit.measure(row.Text,"BodyMedium",14).X<=nameWidth then 14 else 13
    amount.TextSize=14;amount.FontFace=Font.new(amount.FontFace.Family,Enum.FontWeight.Bold)
   end
   local height=if phone then plan.row else math.max(plan.row,math.ceil(Kit.measure(row.Text,"BodyMedium",row.TextSize,nameWidth).Y*row.LineHeight)+2)
   row.Position=UDim2.fromOffset(pad,y);row.Size=UDim2.fromOffset(nameWidth,height)
   amount.Position=UDim2.fromOffset(lw-pad-self.amountWidth,y);amount.Size=UDim2.fromOffset(self.amountWidth,plan.row)
   y+=height
  end
 end
 if not data.pending and(data.earned or 0)==0 then
  self.rows[1].Visible=true;self.rows[1].Text=Copy.get("results.inPlace.noStars");self.rows[1].Size=UDim2.fromOffset(lw-2*pad,40);Kit.paint(self.rows[1],"TextColor3","text")
  if phone then self.rows[1].TextWrapped=true;self.rows[1].TextSize=14;self.rows[1].Position=UDim2.fromOffset(pad,8)end
  self.amounts[1].Visible=false;y=(if phone then 8 else 28)+44
 end
 self.rule.Position=UDim2.fromOffset(pad,y+2);self.rule.Size=UDim2.fromOffset(lw-2*pad,1)
 self.total.Position=UDim2.fromOffset(pad,y+8);self.total.TextSize=if phone then 16 else self:sz(15)
 if phone then self.total.FontFace=Font.new(self.total.FontFace.Family,Enum.FontWeight.Bold);self.total.Size=UDim2.fromOffset(lw-2*pad,22)end
 self.total.Text=Copy.get("results.inPlace.total",{count=if data.pending then "…"else data.total or data.earned or 0})
 y+=plan.total
 -- Growth cuts (TomorrowStrip): without the v3 strip, a phone's TOMORROW block takes the TODAY line's place (the stat
 -- rows move under it; the window scrolls, with the fade cue, when it runs over), and PC paints its row under the panes.
 local livePhone=self.view.phone and not self.stripOn and Flags.TomorrowStrip==true and data.tomorrow~=nil
 self.today.Visible=not self.stripOn and not livePhone and not phone
 if self.today.Visible then
  self.today.Position=UDim2.fromOffset(pad,y);self.today.Text=Copy.get("results.today.line",{count=data.todayEarned or 0});y+=18
 end
 if livePhone then
  y+=self:paintPhoneBlock(data,y)
 else
  if self.view.phone and self.stripKey then clearStrip(self);self.stripKey=nil;self.phoneHeight=0 end
  self:paintStrip(data)
 end
 self.statsTitle.Visible=false;self.statsGains.Visible=false
 local parts=data.stats or {}
 self.statRows=self.statRows or {}
 y+=plan.gap
 local paired=plan.perLine==2
 local half=plan.half
 local top=y
 for i=1,math.max(#parts,#self.statRows)do
  local part=parts[i]
  local row=self.statRows[i]
  if part and not row then
   local frame=Kit.frame(self.payout,"StatGain"..i,nil,UDim2.new(),UDim2.fromOffset(lw-2*pad,18))
   local dot=Kit.frame(frame,"Dot",nil,UDim2.fromOffset(0,4),UDim2.fromOffset(10,10),999);dot.BackgroundTransparency=0
   local name=Kit.text(frame,"BodyMedium","","text",{Name="Name",Position=UDim2.fromOffset(16,0),Size=UDim2.fromOffset(lw-2*pad-16,18),TextSize=self:sz(12),
    TextWrapped=false,TextTruncate=Enum.TextTruncate.AtEnd})
   local gain=Kit.text(frame,"Strong","","text",{Name="Gain",Position=UDim2.fromOffset(16,0),Size=UDim2.fromOffset(40,18),TextSize=self:sz(12),TextWrapped=false});Kit.fixedText(gain)
   local pill=Kit.frame(frame,"LevelUp",nil,UDim2.new(0,0,.5,0),UDim2.fromOffset(34,14),999);pill.AnchorPoint=Vector2.new(0,.5);pill.BackgroundTransparency=0
   local lv=Kit.text(pill,"Title","","text",{Size=UDim2.fromScale(1,1),TextSize=10,TextXAlignment=Enum.TextXAlignment.Center});Kit.fixedText(lv)
   lv.TextColor3=Color3.fromHex("#15143A")
   row={frame=frame,dot=dot,name=name,gain=gain,pill=pill,lv=lv}
   self.statRows[i]=row
  end
  if row then
   row.frame.Visible=part~=nil
   if part then
    local stat=StatCatalog.ById[part.id]
    local color=stat and stat.color or Color3.new(1,1,1)
    row.frame.Position=UDim2.fromOffset(pad,y)
    row.frame.Size=UDim2.fromOffset(lw-2*pad,18)
    row.dot.BackgroundColor3=color
    row.name.Text=Copy.get("stats.name."..part.id);row.name.TextColor3=color
    row.gain.Text="+"..tostring(part.gain or 0);row.gain.TextColor3=Color3.new(1,1,1)
    if phone then row.gain.TextSize=13 end
    local up=part.up==true and type(part.level)=="number"
    -- measured at the size they are drawn at: at 12 for a 14 px name, "Heart" was cut to "He..." (2026-12-19)
    local nameW=math.ceil(Kit.measure(row.name.Text,"BodyMedium",row.name.TextSize).X)+1
    local gainW=math.ceil(Kit.measure(row.gain.Text,"Strong",row.gain.TextSize).X)+1
    if paired then
     -- Beta 14 B6: two to a line; the name gives way (its colour is the dot's), a level-up's disc takes the dot's place.
     local col=(i-1)%2
     row.frame.Position=UDim2.fromOffset(pad+col*(half+Layout.Payout.pairGap),top+((i-1)//2)*Layout.Payout.stat)
     row.frame.Size=UDim2.fromOffset(half,18)
     local g=Layout.pairedStat(half,gainW,up)
     row.dot.Visible=not up;row.dot.Position=UDim2.fromOffset(g.mark.x,4)
     row.name.Visible=false
     row.gain.Position=UDim2.fromOffset(g.gain.x,0);row.gain.Size=UDim2.fromOffset(g.gain.w,18)
     row.pill.Visible=up
     if up then
      row.pill.BackgroundColor3=color
      row.pill.Position=UDim2.new(0,g.mark.x,.5,0);row.pill.Size=UDim2.fromOffset(g.mark.w,14)
      row.lv.Text=tostring(part.level)
     end
     if col==1 or i==#parts then y=top+(((i-1)//2)+1)*Layout.Payout.stat end
    else
    -- Studio check beta 12: placed by Layout.statRow, so the level never covers the gain (a disc on a narrow pane).
    local g=Layout.statRow(lw,pad,nameW,gainW,up)
    row.dot.Visible=true;row.dot.Position=UDim2.fromOffset(g.dot.x,4)
    row.name.Position=UDim2.fromOffset(g.name.x,0);row.name.Size=UDim2.fromOffset(g.name.w,18);row.name.Visible=g.name.w>0
    row.gain.Position=UDim2.fromOffset(g.gain.x,0);row.gain.Size=UDim2.fromOffset(g.gain.w,18)
    row.pill.Visible=up
    if up then
     row.pill.BackgroundColor3=color
     row.pill.Position=UDim2.new(0,g.pill.x,.5,0);row.pill.Size=UDim2.fromOffset(g.pill.w,14)
     row.lv.Text=if g.disc then tostring(part.level)else Copy.get("bond.short",{count=part.level})
    end
    y+=18
    end
   end
  end
 end
 -- Beta 14 B6: still over the window (a very short pane): it scrolls, with a 12 pt fade at the window's foot as the cue.
 if not self.payoutFade then
  local fade=Instance.new("Frame");fade.Name="PayoutFade";fade.BorderSizePixel=0;fade.Active=false;fade.ZIndex=self.payout.ZIndex+2
  local gradient=Instance.new("UIGradient");gradient.Rotation=90;gradient.Transparency=NumberSequence.new(1,0);gradient.Parent=fade
  fade.Parent=self.left;self.payoutFade=fade
 end
 -- What was painted decides (a name the plan could not foresee still shows the cue).
 self.payoutFade.Visible=plan.overflow==true or y>plan.window
 self.payoutFade.BackgroundColor3=self.left.BackgroundColor3
 self.payoutFade.Position=UDim2.fromOffset(0,math.max(0,self.regions.left.h-Layout.payoutFoot()-12));self.payoutFade.Size=UDim2.new(1,0,0,12)
 -- The strip under the three panes (the panes made room for it when the results opened).
 local tomorrow=self.owner:tomorrowModel()
 if tomorrow and self.stripBox then
  local fresh=self.tomorrow==nil
  if fresh then self.tomorrow=require(script.Parent.TomorrowStrip).new(self.root,{phone=true,z=self.root.ZIndex+3,source=function()return self.owner:tomorrowModel()end,reduced=function()return self:reduced()end,
   onChip=self.owner:chipHandler()})end
  local box=self.stripBox
  self.tomorrow.root.Position=UDim2.fromOffset(box.x,box.y)
  self.tomorrow:set(tomorrow,box.w)
  if fresh then self.tomorrow:enter(self.owner.TomorrowDelay or 1,self:reduced())end
 elseif self.tomorrow then self.tomorrow:destroy();self.tomorrow=nil end
end
function View:paint(data)
 self.data=data
 local headline,missed=self.owner.headline(data)
 -- The display headline: gold for a win, grey for a missed round; scaled to its column.
 local accent=if missed then Kit.color("soft")else C.Gold
 self.headline.set(data.headline or headline,accent,accent)
 self.headlineFit=math.min(1,(self.regions.middle.w-8)/math.max(1,self.headline.root.Size.X.Offset))
 self.subtitle.Text=data.title or "Round"
 -- Deck v2 stars: a rated win shows its stamps in the round-name line
 local stamps=self.owner.stampsLine and self.owner.stampsLine(data,true)
 self.subtitle.RichText=stamps~=nil
 if stamps then self.subtitle.Text=stamps end
 -- Deck v2 personal bests: a new best says so after the stamps
 if stamps and data.bestNote and data.newBest then self.subtitle.Text=stamps.."  ·  "..data.bestNote end
 self.wallet.set(data.balance or 0)
 local pad=10;local lw=self.view.left.w
 if self.v3 then self:paintPayoutV3(data,pad,lw)else
 local nameWidth=lw-2*pad-self.amountWidth-4
 local y=30
 for i,row in ipairs(self.rows)do
  local item=data.rows and data.rows[i]
  local amount=self.amounts[i]
  row.Visible=item~=nil;amount.Visible=item~=nil
  if item then
   row.Text=item.name
   -- Growth cuts: the Welcome bonus row reads in gold.
   Kit.paint(row,"TextColor3",if item.gold then "stars"else "text");Kit.paint(amount,"TextColor3",if item.gold then "stars"else "text")
   amount.Text=(if item.signed then "+"else "")..tostring(item.amount)
   local height=math.max(22,math.ceil(Kit.measure(row.Text,"BodyMedium",row.TextSize,nameWidth).Y*row.LineHeight)+4)
   row.Position=UDim2.fromOffset(pad,y);row.Size=UDim2.fromOffset(nameWidth,height)
   amount.Position=UDim2.fromOffset(lw-pad-self.amountWidth,y);amount.Size=UDim2.fromOffset(self.amountWidth,22)
   y+=height+6
  end
 end
 if not data.pending and(data.earned or 0)==0 then
  self.rows[1].Visible=true;self.rows[1].Text=Copy.get("results.inPlace.noStars");self.rows[1].Size=UDim2.fromOffset(lw-2*pad,40);Kit.paint(self.rows[1],"TextColor3","text")
  self.amounts[1].Visible=false;y=30+46
 end
 self.rule.Position=UDim2.fromOffset(pad,y);self.rule.Size=UDim2.fromOffset(lw-2*pad,1)
 self.total.Position=UDim2.fromOffset(pad,y+8);self.total.Text=Copy.get("results.inPlace.total",{count=if data.pending then "…"else data.total or data.earned or 0})
 self.today.Position=UDim2.fromOffset(pad,y+36);self.today.Text=Copy.get("results.today.line",{count=data.todayEarned or 0})
 -- Growth cuts (TomorrowStrip): on a phone the TOMORROW block takes the TODAY line's place (it looks forward;
 -- that line looked back) and the stat gains move under it. No snapshot: today's line, as before.
 local below=0
 if self.view.phone and Flags.TomorrowStrip==true and data.tomorrow then
  self.today.Visible=false
  local h=self:paintPhoneBlock(data,y+34)
  below=math.max(0,h-18)
 else
  self.today.Visible=true
  -- A phone block drawn earlier (the snapshot went away) leaves with it.
  if self.view.phone and self.stripKey then clearStrip(self);self.stripKey=nil;self.phoneHeight=0 end
  self:paintStrip(data)
 end
 local parts=data.stats or {}
 self.statsTitle.Visible=#parts>0;self.statsGains.Visible=#parts>0
 if #parts>0 then
  local Toasts=require(script.Parent.StatToasts)
  local lines={}
  for _,part in ipairs(parts)do table.insert(lines,Toasts.resultsRich({part}))end
  self.statsTitle.Position=UDim2.fromOffset(pad,y+60+below)
  self.statsGains.Text=table.concat(lines,"\n");Kit.localizeRich(self.statsGains)
  self.statsGains.Position=UDim2.fromOffset(pad,y+78+below);self.statsGains.Size=UDim2.fromOffset(lw-2*pad,#parts*17+4)
 end

 -- Onboarding v3 slice E: the See you tomorrow strip at the foot of the payout rows (they scroll, so it never sits
 -- over the near-miss item or the buttons); a narrow pane, so the short values.
 local tomorrow=self.owner:tomorrowModel()
 if tomorrow then
  local fresh=self.tomorrow==nil
  if fresh then self.tomorrow=require(script.Parent.TomorrowStrip).new(self.payout,{phone=true,short=true,source=function()return self.owner:tomorrowModel()end,reduced=function()return self:reduced()end})end
  -- Placed and drawn first: enter() tweens back to where the strip is now, and fades the chips it has.
  local sy=if #parts>0 then y+78+#parts*17+12 else y+64
  self.tomorrow.root.Position=UDim2.fromOffset(pad,sy+8)
  self.tomorrow:set(tomorrow,lw-2*pad)
  if fresh then self.tomorrow:enter(self.owner.TomorrowDelay or 1,self:reduced())end
 elseif self.tomorrow then self.tomorrow:destroy();self.tomorrow=nil end
 end -- the payout before v3
 local rw=self.view.right.w
 local tight=self.tightGoals==true
 local gy=if tight then 21 else 28;local done,count=0,0
 for i,label in ipairs(self.goalLabels)do
  local goal=data.goals and data.goals[i]
  label.Visible=goal~=nil
  if goal then
   count+=1;if goal.done then done+=1 end
   label.Position=UDim2.fromOffset(pad,gy);label.RichText=true
   -- Beta 34 QA: the same words as the deck's Goals card (GoalWords), the longest that fits two lines here (one in a
   -- tight pane); a goal that is done gets a green tick.
   local size=label.TextSize
   local words=if type(goal.words)=="table"then goal.words else {tostring(goal.text or goal.short or goal.title or goal.name or "")}
   local line=GoalWords.pick(words,function(candidate)
    return Kit.measure("○ "..Balls.strip(candidate),"BodyMedium",size,rw-2*pad).Y<=size*((if tight then 1 else 2)+.6)
   end)
   local tick=if goal.done then '<font color="#'..Kit.Color.good:ToHex()..'">✓</font> 'else "○ "
   label.Text=tick..string.gsub(line,'size="(%d+)"','size="'..math.floor(size)..'"')
   -- A goal still open reads softer than one that is done.
   label.TextTransparency=if goal.done then 0 else .25
   local height=math.max(if tight then 20 else 22,math.ceil(Kit.measure(Balls.strip(label.Text),"BodyMedium",label.TextSize,rw-2*pad).Y*label.LineHeight)+(if tight then 2 else 4))
   label.Size=UDim2.fromOffset(rw-2*pad,height);Kit.localizeRich(label);gy+=height+(if tight then 2 else 6)
  end
 end
 self.goalTitle.Text=if count>0 then string.format("Goals  %d/%d",done,count)else "Goals"
 self.metrics.Position=UDim2.fromOffset(pad,gy+2);self.metrics.Text=Copy.get("results.inPlace.metrics",{score=data.score or 0,best=data.best or 0,chain=data.chain or 0})
 Kit.setText(self.buttons[1],Copy.get(if data.pending then "results.saved.pending"else "results.inPlace.replay"))
 Kit.setText(self.buttons[3],data.nextDifficulty or data.difficulty or "Medium")
 Kit.setText(self.buttons[5],Copy.get(if self.compact and self.compact.paired then "results.inPlace.hatchShort"else "results.inPlace.hatch"))
 Kit.setText(self.buttons[2],Copy.get(if self.grid or self.view.right.w<145 or(self.compact and self.compact.paired)then "results.leave.narrow"else "results.leave.wide"))
 for id,button in pairs(self.buttons)do Kit.setEnabled(button,if id==2 then data.canLeave~=false else not data.pending)end
 if Flags.StarterBonus==true then
  -- Growth cuts: once saved, the next egg's line ("Customization Egg: you have enough!") in place of "Tucked into
  -- your wallet"; gold when it is enough; up to two lines in a narrow Star column. No egg on sale: no line.
  local line=data.nextLine
  local value=if data.pending then Copy.get("results.saved.pending")elseif line then line.text else ""
  self.saved.Text=value;self.savedReady=not data.pending and line~=nil and line.ready==true
  Kit.paint(self.saved,"TextColor3",if not data.pending and line and line.ready then "stars"else "soft")
  local m=self.regions.middle
  local two=Kit.measure(value,"BodyMedium",12).X>m.w-16
  self.saved.Position=UDim2.fromOffset(8,if two then m.h-31 else m.h-26);self.saved.Size=UDim2.fromOffset(m.w-16,if two then 28 else 18)
  -- Ready in a Welcome bonus round: Hatch eggs is the gold button and takes the default focus once.
  local primary=data.hatchPrimary==true
  if self.hatchPrimary~=primary then
   self.hatchPrimary=primary
   Kit.setVariant(self.buttons[5],if primary then "primary"else "secondary");Kit.setVariant(self.buttons[1],if primary then "secondary"else "primary")
  end
  if primary and not data.pending and not self.hatchFocused then
   self.hatchFocused=true
   if self.owner.focus==1 or self.owner.focus==2 then self.owner.focus=5 end
  end
 else
  self.saved.Text=Copy.get(if data.pending then "results.saved.pending"else "results.saved.done")
 end
 self:learnLatch(data) -- deck v2 learn
 if self.phoneText then self:paintPhoneStar(data);self:paintPhoneGoals(data)else self:paintLearnDesktop(data)end
 self:paintDailyEgg(data)
 self.star.setMode(if self.owner.zeroPayout(data)then "glass"else "gold")
 self:paintFocus();self:paintCount(if self.owner.feedback.active then {counted=self.owner.feedback.counted} else nil)
end
function View:paintCount(sample)
 if not self.data then return end
 local data=self.data
 local n=if sample and sample.counted then sample.counted else data.earned or 0
 self.count.Text=if data.pending then "…"elseif n>0 then "+"..tostring(n).." ★"else "0 ★"
 self.wallet.set(if sample and not data.pending then(data.balance or 0)-(data.earned or 0)+n else data.balance or 0)
end
function View:paintFocus()
 -- Beta 14 F1: ids 6-8 are the strip's chips (Results:target); gone, the focus goes back to Replay.
 if self.owner.focus>=6 then
  local chip=self.owner:target(self.owner.focus)
  if chip then self.ring.attach(chip,10);return end
  self.owner.focus=1
 end
 local button=self.buttons[self.owner.focus]or self.buttons[1]
 self.ring.attach(button,10)
 if self.scrollActions then
  local y=button.Position.Y.Offset
  local h=self.actions.AbsoluteSize.Y
  if h>0 then self.actions.CanvasPosition=Vector2.new(0,math.clamp(y-4,0,math.max(0,4*48-h)))end
 end
end
function View:move(dx,dy)
 if not self.owner.visible then return false end
 if dx~=0 and self.owner.focus==3 then
  local callback=self.owner.callbacks.heatShift
  if callback and not self.data.pending then callback(dx);return true end
 end
 -- U7 (v3): the compact stack's own moves (Difficulty down to Hatch, Hatch and Leave side by side, up to Difficulty).
 local chips=#self.owner:stripChips()
 if self.compact then
  local target=Layout.move(self.owner.focus,dx,dy,self.compact.paired,chips)
  if target then
   local state=if target>=6 then{enabled=target-5<=chips}else Kit.buttonState(self.buttons[target])
   if target~=self.owner.focus and state and state.enabled then
    self.owner.focus=target;self:paintFocus()
    if self.owner.options.audio then self.owner.options.audio:play("aim",1,.3)end
   end
   return true
  end
 end
 local order=table.clone(ORDER)
 for i=1,chips do table.insert(order,5+i)end
 local at=table.find(order,self.owner.focus)or 1
 local delta=if dy~=0 then math.sign(dy)else math.sign(dx)
 if delta==0 then return false end
 if math.clamp(at+delta,1,#order)==at then return true end
 for nextAt=math.clamp(at+delta,1,#order),if delta>0 then #order else 1,delta do
  local id=order[nextAt];local state=if id>=6 then{enabled=true}else Kit.buttonState(self.buttons[id])
  if state and state.enabled then self.owner.focus=id;self:paintFocus();if self.owner.options.audio then self.owner.options.audio:play("aim",1,.3)end;return true end
 end
 return true
end
function View:activate(id)
 if id>=6 then
  if not self.owner.visible or(self.data and self.data.pending)or not self.tomorrow then return false end
  return self.tomorrow:activate(id-5)
 end
 local button=self.buttons[id];local state=button and Kit.buttonState(button)
 if not state or not state.enabled or not self.owner.visible then return false end
 if os.clock()-self.opened<.3 and not self:reduced()then return false end
 -- DECK-FEEL-BRIEF 8: A during the sequence lands it on its final state (the next press acts; by 1.9 s it has landed).
 if self.feelFx and self.feelFx:skip(os.clock()-self.opened)then
  if self.owner.feedback.active then self.owner.feedback:cancel(true)end
  self:paintCount(nil)
  return true
 end
 local callback=self.owner.callbacks[({[1]="replay",[3]="picker",[5]="hatch",[2]="leave"})[id]]
 if callback then Kit.pulse(button);callback();return true end
 return false
end
-- Eased 0..1 progress of an entry beat ({start, length}) at `t` seconds.
local function beat(t,spec)
 local x=math.clamp((t-spec[1])/spec[2],0,1)
 return 1-(1-x)^4
end
local function backOut(x)
 local c=1.70158
 return 1+(c+1)*(x-1)^3+c*(x-1)^2
end
function View:step()
 if not self.owner.visible then return end
 local t=os.clock()-self.opened
 local reduced=self:reduced()
 local E=View.Entry
 -- Entry (QA v735 D6): the screen dims in, the Star column rises, the two side panes
 -- slide in from their edges, the headline lands and the Star pops, each eased, a few
 -- frames apart. (It was a 0.12 s dim that jumped to opaque, then one 0.18 s fade.)
 if not self.settled or t<1 then
  local dim=if reduced then 1 else math.clamp(t/E.dim,0,1)
  self.root.BackgroundTransparency=1-dim*dim*(3-2*dim)
  local R=self.regions
  for _,item in ipairs({{self.middle,R.middle,E.middle,0,E.rise},{self.left,R.left,E.left,-E.slide,0},{self.right,R.right,E.right,E.slide,0}})do
   local e=if reduced then 1 else beat(t,item[3])
   item[1].GroupTransparency=1-e
   item[1].Position=UDim2.fromOffset(item[2].x+item[4]*(1-e),item[2].y+item[5]*(1-e))
  end
  if not self.feelFx then
   local h=if reduced then 1 else math.clamp((t-E.headline[1])/E.headline[2],0,1)
   self.headline.scale.Scale=(self.headlineFit or 1)*(if h>=1 then 1 else 1.5-.5*backOut(h))
   self.headline.root.Rotation=6+(-3-6)*(1-(1-h)^3)
   local p=if reduced then 1 else math.clamp((t-E.star[1])/E.star[2],0,1)
   self.star.scale.Scale=if p>=1 then 1 else .55+.45*backOut(p)
  end
  self.settled=reduced or t>=1
 end
 -- DECK-FEEL-BRIEF 8 (Alive deckfeel): the results sequence (DeckFeelResults) owns the headline, goals, rows, Star,
 -- count, burst, confetti, new best and buttons until it lands.
 if self.feelFx and not self.feelFx.done then self.feelFx:step(t,self.data)end
 self:learnStep(t) -- deck v2 learn 1: the Stars explainer's beats
 -- Growth cuts (TomorrowStrip): the strip arrives last, 1 s after the count-up ends (fade, and an 8 px rise
 -- unless Reduced Motion); its today-chip hits take input only once it is in.
 if self.strip then
  if self.stripModel and not self.owner.feedback.active then self.countEnded=self.countEnded or os.clock()
  elseif not self.stripModel then self.countEnded=nil end
  local e=if self.countEnded then Chips.entry(os.clock()-self.countEnded)else 0
  local s=self.stripRect
  local alpha=1-e
  if self.strip.GroupTransparency~=alpha then self.strip.GroupTransparency=alpha end
  local y=s.y+(if reduced then 0 else math.floor(Chips.Rise*(1-e)+.5))
  if self.strip.Position.Y.Offset~=y then self.strip.Position=UDim2.fromOffset(s.x,y)end
  local live=e>=1
  for _,hit in ipairs(self.stripHits)do if hit.Active~=live then hit.Active=live;hit.Interactable=live end end
 end
 -- The Star turns all the way round (45 degrees a second, from the moment the results
 -- open); its face rides the front and hides while the back is showing.
 local yaw=if reduced or self.star.mode=="glass"then 0 else self.owner.spinYaw(t)
 self.star.setSpin(yaw,0)
 if self.face then
  local turn=self.owner.faceTurn(yaw)
  local show=turn~=nil and self.star.mode~="glass"
  if self.face.face.Visible~=show then self.face.face.Visible=show end
  if show then
   local r=math.rad(turn)
   self.face.face.Position=UDim2.new(.5,math.sin(r)*self.face.size*.3,.5,0)
   self.face.face.Size=UDim2.fromScale(math.cos(r),1)
  end
 end
end
function View:start()
 if not self.connection then self.connection=Run.RenderStepped:Connect(function()self:step()end)end
 self:step()
end
function View:hide()
 if self.connection then self.connection:Disconnect();self.connection=nil end
 self.ring.hide()
end
function View:destroy()
 self:hide();self.root:Destroy();self.ring.root:Destroy()
end
return View
