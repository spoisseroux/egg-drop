-- End-of-round results inside the deck LCD (UI-SPEC-2026-11-12 section 5.3,
-- redesigned by UI-SPEC-REDESIGN-CELEBRATIONS-2026-11-12 section 2).
-- RunReceipt stays the data owner and RecapFeedback the count-up clock; this
-- module is the view: a slanted headline, a Star centrepiece the payout counts
-- into, larger type, a come-back strip ("Today: ★ N earned" + the quest this round
-- moved; QA 2026-11-13 Q5 replaced the next egg meter) and a Hatch button when an
-- egg is affordable. The quest cells show progress only: the quest log opens from
-- the garden hub's Quests tile.
-- Focus indices: 1 Replay, 2 Leave, 3 Change difficulty (phone), 5 Hatch (4, the
-- old phone quest shortcut, is display only now).
local RunService=game:GetService("RunService")
local Kit=require(script.Parent.DeckKit)
local UICopy=require(game:GetService("ReplicatedStorage").Shared.UICopy)
local C=require(script.Parent.CelebrationKit)
local Feedback=require(script.Parent.RecapFeedback)
local Peek=require(script.Parent.PetPeek)
-- Goals and quest titles name a ball size with a colour circle (batch R1).
local BallThemes=require(game:GetService("ReplicatedStorage").Shared.BallThemes)
local function questRich(text,size)return BallThemes.questText(text,size)end
local Results={}
Results.__index=Results

function Results.new(host,options)
 local self=setmetatable({host=host,options=options or {},focus=1,callbacks={},visible=false},Results)
 self.feedback=Feedback.new(function(sample)self:paintCount(sample)end,options.audio,options.reduce,function()return self.visible end)
 -- QA 2026-11-13: build the StarToken mesh now, so the hero never pops in late.
 if self.options.starMesh~=false then C.preloadStarMesh()end
 return self
end
-- Star spin (QA 2026-11-13): one constant turn about +Y, measured from the moment
-- the results open (`spinOrigin`), so no repaint, touch or data update resets it.
-- QA v751 P4: the turn is eased, not constant. It lingers face-on (front and back) and
-- whips through edge-on: yaw = turn - SpinEase * sin(2 * turn). The speed is
-- (1 - 2 * SpinEase) of the mean face-on and (1 + 2 * SpinEase) edge-on, so the Star
-- spends under a tenth of the turn within 15 degrees of edge-on (a sixth when constant).
Results.SpinRate=45 -- mean degrees a second
Results.SpinEase=.42 -- radians; under .5 keeps the turn always moving forward
function Results.spinYaw(elapsed)
 local turn=math.rad((math.max(0,elapsed or 0)*Results.SpinRate)%360)
 return math.deg(turn-Results.SpinEase*math.sin(2*turn))%360
end
-- Pure: does the Star wear its missed-round (silver) look? Known from the outcome
-- even while the save is pending, so the first frame already has the final colour.
function Results.zeroPayout(data)
 return data.pending~=true and(data.earned or data.total or 0)<=0 and(data.loss==true or data.outcome~="clear")
end
function Results.missLook(data)
 if not data.pending and(data.earned or data.total or 0)>0 then return false end
 if data.loss and not data.pending then return true end
 local _,missed=Results.headline(data)
 return missed==true
end
function Results:on(name,callback)self.callbacks[name]=callback end

-- ── Pure rules (specs cover these) ───────────────────────────────────────────
-- 2.5 Headline: first match wins.
-- Pure (QA v751 P3): the difficulty `delta` steps from `key` in `order`. A tap wraps
-- (Easy, Medium, Hard, Easy); the d-pad (`wrap` false) stops at either end.
function Results.nextDifficulty(order,key,delta,wrap)
 local n=#order;local index=table.find(order,key)or math.min(2,n)
 return order[if wrap then(index-1+delta)%n+1 else math.clamp(index+delta,1,n)]
end
-- Deck v2 stars (DeckStars; Fable DECK-V2-DESIGN A): a rated win's headline says how many stamps it earned.
Results.StarHeadlines={"deck.stars.headline.one","deck.stars.headline.two","deck.stars.headline.three"}
-- "★ Goals  ★ Tidy  ☆ Sharp" for a rated round (nil without stamps or on a loss).
function Results.stampsLine(data,rich)
 local st=data and data.stamps
 if type(st)~="table"or not st.goals then return nil end
 local function stamp(on,key)
  local text=(if on then "★ "else "☆ ")..UICopy.get("deck.stars."..key)
  if not rich then return text end
  -- earned: Star gold and bold; missed: grey (rich text, for the card's stamp line)
  return if on then '<font color="#FFD86B"><b>'..text..'</b></font>'else '<font color="#8C949D">'..text..'</font>'
 end
 return stamp(true,"goals").."   "..stamp(st.tidy,"tidy").."   "..stamp(st.sharp,"sharp")
end
-- The nearest missed stamp, said as what earns it ("Sharp: 1100 points, or merge two V balls"); nil when none.
function Results.stampHint(data)
 local st=data and data.stamps
 if type(st)~="table"or not st.goals then return nil end
 local Stars=require(game:GetService("ReplicatedStorage").Shared.DeckStars)
 local missing=Stars.nextMissing(st,data.heatKey)
 if missing=="tidy"then return UICopy.get("deck.stars.hint.tidy")end
 if missing=="sharp"then
  local heat=data.heatKey or "medium"
  local score=Stars.sharpScore(heat)
  local rule=Stars.Sharp[heat]or Stars.Sharp.medium
  local key=if rule.both then "deck.stars.hint.sharpBoth"elseif rule.clear then "deck.stars.hint.sharpEither"else "deck.stars.hint.sharpScore"
  return UICopy.get(key,{score=score or 0,got=data.score or 0})
 end
 return nil
end
function Results.headline(data)
 local st=data.stamps
 if data.outcome=="clear"and data.newBest and type(st)=="table"then return UICopy.get("deck.best.headline"),false end
 if data.outcome=="clear"and type(st)=="table"and st.goals and(st.stars or 0)>=1 then
  return UICopy.get(Results.StarHeadlines[math.clamp(st.stars,1,3)]),false
 end
 if data.outcome=="clear"then
  if data.tidy then return "TIDY WIN!",false end
  if data.newBest then return "NEW BEST!",false end
  if data.level==3 or data.difficulty=="Hard"then return "SPICY WIN!",false end
  return "ROUND CLEAR!",false
 end
 if data.outcome=="overflow"then return "TOO TALL!",true end
 return "SO CLOSE!",true
end
-- QA Q5: Stars earned from rounds today (no daily cap). `today` is the snapshot's
-- todayEarned; while the payout counts up it counts with the Star (`shown` of
-- `earned`), and a pending or missed round shows the saved value as it is.
function Results.today(today,earned,shown,counting)
 today=math.max(0,math.floor(tonumber(today)or 0))
 if counting then today=math.max(0,today-math.floor(earned or 0)+math.floor(shown or 0))end
 return{count=today,label=UICopy.get("results.today.label"),line=UICopy.get("results.today.line",{count=today}),
  short=UICopy.get("results.today.short",{count=today})}
end
-- 2.8 Focus order, left to right.
function Results.order(phone,hatch,quest)
 if phone then
  local order={2}
  if hatch then table.insert(order,5)elseif quest then table.insert(order,4)end
  table.insert(order,3);table.insert(order,1)
  return order
 end
 return if hatch then {1,5,2}else {1,2}
end
-- Kept for callers of the earlier compact order (Leave, Quest, Difficulty, Replay).
function Results.phoneOrder(questTarget)return Results.order(true,false,questTarget)end
-- 2.5 Warm line under the hollow Star; the pet's own name fills in.
Results.WarmLines={"%s still thinks you're great.","%s saw that last merge. %s was impressed.","One more round? %s is watching."}
function Results.warmLine(name,seed)
 local line=Results.WarmLines[((seed or 0)%#Results.WarmLines)+1]
 return(line:gsub("%%s",name or "Bear"))
end

local function commas(n)
 local s=tostring(math.floor(n or 0));local out=s:reverse():gsub("(%d%d%d)","%1,"):reverse()
 return(out:gsub("^,",""))
end
local function txt(parent,role,content,color,x,y,w,h,props)
 local t=Kit.text(parent,role,content,color,props);t.Position=UDim2.fromOffset(x,y);t.Size=UDim2.fromOffset(w,h);return t
end
local CENTER={TextXAlignment=Enum.TextXAlignment.Center}
local function centered(props)
 local out={TextXAlignment=Enum.TextXAlignment.Center}
 for k,v in pairs(props or {})do out[k]=v end
 return out
end
local function backOut(x)local c1=1.70158;local c3=c1+1;return 1+c3*(x-1)^3+c1*(x-1)^2 end
local function quintOut(x)return 1-(1-x)^5 end
local function bounceOut(x)
 local n,d=7.5625,2.75
 if x<1/d then return n*x*x elseif x<2/d then x-=1.5/d;return n*x*x+.75 elseif x<2.5/d then x-=2.25/d;return n*x*x+.9375 end
 x-=2.625/d;return n*x*x+.984375
end
local function hash(i,salt)local x=math.sin(i*12.9898+salt*78.233)*43758.5453;return x-math.floor(x)end

-- Layout key: false (regular 848), true (small 417 LCD, portrait) or the compact
-- phone view table from DeckScreen:view().
function Results.viewKey(view)
 if type(view)=="table"and view.inPlace then
  return string.format("inPlace:%.3f:%.3f:%.3f:%.3f:%.3f",view.W,view.H,view.left.w,view.center.w,view.right.w)
 end
 if type(view)=="table"then return string.format("phone:%dx%d:%d",view.W,view.H,view.hx)end
 return tostring(view==true)
end

-- Shared centrepiece pieces: Star, count, mini Stars, confetti, sparkles.
function Results:buildCentre(parent,cx,starY,starSize,countY,countSize,unitY,unitSize)
 self.centre={cx=cx,starY=starY,starSize=starSize,countY=countY};self.countSize=countSize
 -- The 3D StarToken loads into the Star's viewport; options.starMesh=false keeps the 2D star.
 self.star=C.star(parent,starSize,{mesh=self.options.starMesh~=false});self.star.root.Position=UDim2.fromOffset(cx,starY)
 -- Lowest sibling, so the rays and glow sit under the payout and goals cards.
 self.star.root.ZIndex=1
 -- T9: eyes, smile and cheeks over the hero (20 px and up), following the spin.
 self.starFace=Results.buildStarFace(self.star,starSize)
 local count=Kit.frame(parent,"Count",nil,UDim2.fromOffset(cx,countY),UDim2.fromOffset(countSize*5,countSize*1.2));count.AnchorPoint=Vector2.new(.5,.5)
 count.ZIndex=self.star.root.ZIndex+20
 self.countScale=Kit.node("UIScale",count,{Scale=1});self.countHolder=count
 local drop=math.max(2,math.floor(countSize*.07))
 self.countShadow=C.display(count,"+0",countSize,C.GoldDeep,{Name="CountShadow",TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(drop,drop),Size=UDim2.fromScale(1,1)})
 self.totalText=C.display(count,"+0",countSize,Kit.Color.stars,{Name="Count",TextXAlignment=Enum.TextXAlignment.Center,Size=UDim2.fromScale(1,1)})
 self.totalText.ZIndex=self.countShadow.ZIndex+1
 self.unit=C.display(parent,"S T A R S",unitSize,Kit.Color.stars,{Name="Unit",TextXAlignment=Enum.TextXAlignment.Center,AnchorPoint=Vector2.new(.5,.5),
  Position=UDim2.fromOffset(cx,unitY),Size=UDim2.fromOffset(unitSize*14,unitSize+8)})
 self.minis={}
 for index=1,6 do
  local mini=Kit.node("TextLabel",parent,{Name="MiniStar",BackgroundTransparency=1,Text="★",TextColor3=C.Gold,TextSize=math.max(14,math.floor(starSize*.16)),
   AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(30,30),ZIndex=count.ZIndex+2,Visible=false})
  self.minis[index]=mini
 end
 self.confetti={}
 for index=1,34 do
  local piece=Kit.frame(parent,"Confetti",nil,UDim2.new(),UDim2.fromOffset(math.max(3,math.floor(starSize*.025)),math.max(8,math.floor(starSize*.08))),2)
  piece.AnchorPoint=Vector2.new(.5,.5);piece.BackgroundTransparency=0;piece.BackgroundColor3=C.Confetti[(index-1)%#C.Confetti+1];piece.Visible=false
  piece.ZIndex=count.ZIndex+1;self.confetti[index]=piece
 end
 self.twinkles={}
 for index=1,3 do
  local spark=C.sparkle(parent,math.max(10,math.floor(starSize*.14)),C.White);spark.ZIndex=count.ZIndex+1;spark.Visible=false;self.twinkles[index]=spark
 end
end

-- "Today: ★ N earned" (desktop strip and phone payout card).
function Results:paintToday(shown,counting)
 local data=self.data;if not data or not self.todayText then return end
 local t=Results.today(data.todayEarned or data.earned or 0,data.earned,shown,counting)
 self.todayText.Text=t.line
 self.todayText:SetAttribute("TodayEarned",t.count)
 return t
end

-- ── Phone (2.3): sheet 732x288 under the Roblox controls ────────────────────
function Results:buildPhone(v)
 local W,H,cw,ch=v.W,v.H,v.cw,v.ch
 -- Onboarding v3 slice E: the See you tomorrow strip takes 42 px off the cards, between them and the buttons.
 if self.tomorrowOn then ch-=Results.TomorrowPhone end
 self.cardBottom,self.phoneW=64+ch,W
 local root=Kit.frame(self.host,"Screen",nil,UDim2.new(),UDim2.fromScale(1,1));self.root=root
 local sheet=Kit.sheet(root,W,H)
 local body=Kit.frame(root,"Body",nil,UDim2.new(),UDim2.fromScale(1,1));body.ZIndex=sheet.ZIndex+3
 self.body=body
 local right={TextXAlignment=Enum.TextXAlignment.Right}
 self.wallet=Kit.wallet(body,32);self.wallet.root.AnchorPoint=Vector2.new(1,0);self.wallet.root.Position=UDim2.fromOffset(W-66,8)
 -- Headline row.
 self.headline=C.banner(body,{size=22,rotation=-3});self.headline.root.Position=UDim2.fromOffset(math.floor(W/2),27)
 self.eyebrow=self.headline.label
 -- Spencer QA v2 (phone): the headline and the Star sat too high; both move down, and the
 -- Star column centres on the cards (star, count, STARS) instead of hugging their top.
 self.subline=txt(body,"BodyMedium","","soft",math.floor(W/2)-170,42,340,16,{TextSize=12,TextXAlignment=Enum.TextXAlignment.Center,TextTruncate=Enum.TextTruncate.AtEnd})
 -- Centre column (behind the cards' edges).
 local mx=20+cw+10
 self:buildCentre(body,math.floor(W/2),64+math.floor(ch*.34),66,64+math.floor(ch*.7),40,64+math.floor(ch*.9),12)
 self.missText=txt(body,"Strong","No Stars this time","text",mx,64+92,cw,22,centered({TextSize=16,Visible=false}))
 self.warmText=txt(body,"Small","","soft",mx-6,64+116,cw+12,34,centered({TextSize=12,TextWrapped=true,Visible=false}))
 -- Payout card: rows, total, then Stars earned today.
 local payout=Kit.card(body,"Payout","PAYOUT",{pad=12,labelY=10});self.payout=payout
 payout.Position,payout.Size=UDim2.fromOffset(20,64),UDim2.fromOffset(cw,ch)
 payout.Eyebrow.TextSize=12
 self.rowPitch,self.rowTop=24,32
 self.rows={}
 for index=1,2 do
  local y=self.rowTop+(index-1)*self.rowPitch
  local name=txt(payout,"BodyMedium","","text",12,y,cw-80,20,{TextSize=14,TextTruncate=Enum.TextTruncate.AtEnd})
  local amount=txt(payout,"Counter","","stars",cw-82,y,70,20,{TextSize=16,TextXAlignment=Enum.TextXAlignment.Right})
  local hair=Kit.frame(payout,"Hairline",nil,UDim2.fromOffset(12,y+22),UDim2.fromOffset(cw-24,1))
  hair.BackgroundColor3,hair.BackgroundTransparency=Color3.new(1,1,1),.92
  self.rows[index]={name=name,amount=amount,hair=hair}
 end
 self.totalLabel=txt(payout,"Strong","Total","text",12,0,100,20,{TextSize=14})
 self.totalAmount=txt(payout,"Counter","","stars",cw-112,0,100,20,{TextSize=16,TextXAlignment=Enum.TextXAlignment.Right})
 self.saved=txt(payout,"Small",UICopy.get("results.saved.done"),"soft",12,ch-28,cw-24,20,{TextSize=12,Visible=false})
 self.todayIcon=Kit.icon(payout,"star",18,"stars");self.todayIcon.Position=UDim2.fromOffset(12,ch-31)
 self.todayLabel=txt(payout,"Label",UICopy.get("results.today.label"),"dim",36,ch-32,70,20,{TextSize=12})
 self.todayText=txt(payout,"Strong","","stars",cw-12-150,ch-32,150,20,{Name="TodayEarned",TextSize=14,TextXAlignment=Enum.TextXAlignment.Right})
 -- Goals card: goals, NEW BEST, then Score / Best / Chain.
 local goals,eyebrow=Kit.card(body,"Goals","GOALS",{pad=12,labelY=10})
 goals.Position,goals.Size=UDim2.fromOffset(W-20-cw,64),UDim2.fromOffset(cw,ch);self.goalsEyebrow=eyebrow;eyebrow.TextSize=12
 self.goalsCard=goals
 self.goalsCount=txt(goals,"Counter","","dim",cw-72,8,60,20,{TextSize=13,TextXAlignment=Enum.TextXAlignment.Right})
 self.goals={}
 self.goalPitch=if ch<150 then 24 else 26
 for index=1,3 do
  local y=34+(index-1)*self.goalPitch
  local check=Kit.check(goals,20);check.root.Position=UDim2.fromOffset(12,y)
  local text=txt(goals,"BodyMedium","","text",40,y,cw-52,20,{TextSize=14,TextTruncate=Enum.TextTruncate.AtEnd})
  self.goals[index]={check=check,text=text,scale=Kit.node("UIScale",check.root,{Scale=1})}
 end
 self.goalHint=txt(goals,"Small","","dim",40,0,cw-52,16,{TextSize=12,Visible=false})
 self.newBest=Kit.chip(goals,"NEW BEST","gold",22);self.newBest.label.TextSize=12;self.newBest.set("NEW BEST","gold")
 self.newBestScale=Kit.node("UIScale",self.newBest.root,{Scale=1})
 self.newBest.set("NEW BEST","sticker") -- T6 sticker; its pop is the card's own newBestScale beat
 local hair=Kit.frame(goals,"MetricsHairline",nil,UDim2.fromOffset(12,ch-50),UDim2.fromOffset(cw-24,1));hair.BackgroundColor3,hair.BackgroundTransparency=Color3.new(1,1,1),.92
 self.metrics={};self.metricNames=if cw>=200 then {"SCORE","BEST","CHAIN"}else {"SCORE","CHAIN"}
 local n=#self.metricNames
 for index,name in ipairs(self.metricNames)do
  local x=12+(index-1)*math.floor((cw-24)/n)
  txt(goals,"Label",name,"dim",x,ch-44,80,14,{TextSize=12})
  self.metrics[index]=txt(goals,"Counter","0","text",x,ch-28,90,20,{TextSize=16})
 end
 -- Action row.
 local ay=v.actionY
 local narrow=W<600
 self.leave=Kit.button(body,"Leave",{text=UICopy.get("results.leave.narrow"),glyph="B",size=Vector2.new(if narrow then 100 else 160,48),textSize=15,selectable=false})
 self:fitLeave(if narrow then 100 else 160)
 self.leave.Position=UDim2.fromOffset(20,ay)
 self.replay=Kit.button(body,"Replay",{variant="primary",text="Replay",glyph="A",size=Vector2.new(cw,48),textSize=16,selectable=false})
 self.replay.Position=UDim2.fromOffset(W-20-cw,ay)
 local replayIcon=Kit.icon(Kit.buttonState(self.replay).content,"replay",18,"ink");replayIcon.LayoutOrder=1
 self.replayPulse=Kit.node("UIScale",Kit.buttonState(self.replay).content,{Scale=1})
 self.difficulty=Kit.button(body,"Difficulty",{text="",size=Vector2.new(48,48),selectable=false})
 self.difficulty.Position=UDim2.fromOffset(W-20-cw-58,ay)
 self.difficulty:SetAttribute("AccessibleLabel","Change difficulty")
 Kit.buttonState(self.difficulty).label.Visible=false
 local bars=Kit.frame(self.difficulty,"Bars",nil,UDim2.fromOffset(10,13),UDim2.fromOffset(24,22));bars.ZIndex=self.difficulty.ZIndex+5
 self.diffBars={}
 for index,bh in ipairs({10,16,22})do
  local bar=Kit.frame(bars,"Bar"..index,"stars",UDim2.fromOffset((index-1)*8,22-bh),UDim2.fromOffset(6,bh),2);bar.ZIndex=bars.ZIndex+1;self.diffBars[index]=bar
 end
 local chev=Kit.chevron(self.difficulty,10,"down","soft");chev.Position=UDim2.fromOffset(34,22);chev.ZIndex=bars.ZIndex
 for _,node in ipairs(chev:GetChildren())do node.ZIndex=bars.ZIndex+1 end
 -- Shortcut cell between Leave and Difficulty: the quest this round moved, a
 -- claim, or (when an egg is affordable) the gold Hatch button in its place.
 local qx=20+(if narrow then 100 else 160)+10;local qw=(W-20-cw-58-10)-qx
 local quest=Kit.node("TextButton",body,{Name="QuestShortcut",Text="",AutoButtonColor=false,BackgroundTransparency=0,Position=UDim2.fromOffset(qx,ay),Size=UDim2.fromOffset(qw,48),ZIndex=body.ZIndex+1,Selectable=false})
 Kit.corner(quest,12);self.questStroke=Kit.stroke(quest)
 self.questButton=quest
 self.questIcon=Kit.icon(quest,"quests",18,"text");self.questIcon.Position=UDim2.fromOffset(14,15)
 self.questText=txt(quest,"Strong","","text",40,0,qw-50,48,{TextSize=14,TextTruncate=Enum.TextTruncate.AtEnd})
 self.questChip=Kit.chip(quest,"DONE","gold",24);self.questChip.label.TextSize=12;self.questChip.set("DONE","gold")
 self.questChip.root.AnchorPoint=Vector2.new(1,.5);self.questChip.root.Position=UDim2.new(1,-10,.5,0)
 self.hatch=C.rewardButton(body,"Hatch","Hatch egg",Vector2.new(qw,48),16)
 self.hatch.Position=UDim2.fromOffset(qx,ay);self.hatch.Visible=false
 self.hatch.Activated:Connect(function()self.focus=5;self:paintFocus();self:activate(5)end)
 self.replay.Activated:Connect(function()self.focus=1;self:paintFocus();self:activate(1)end)
 self.leave.Activated:Connect(function()self.focus=2;self:paintFocus();self:activate(2)end)
 self.difficulty.Activated:Connect(function()self.focus=3;self:paintFocus();self:activate(3)end)
 self.ring=Kit.focusRing(self.host)
 local _=right;local _h=H
end

-- ── Desktop (2.2): the 848x608 LCD ──────────────────────────────────────────
function Results:buildDesktop()
 local W=848
 local root=Kit.frame(self.host,"Screen",nil,UDim2.new(),UDim2.fromScale(1,1));self.root=root
 self.body=root
 -- T5 results tint (Star gold): the halftone fade only; the headline is the
 -- CelebrationKit banner, which keeps its own look (no dot, no squiggle).
 Kit.halftone(root,"results",false)
 -- Centrepiece first so the cards draw over the rays.
 local centre=Kit.frame(root,"Centre",nil,UDim2.new(),UDim2.fromScale(1,1))
 self:buildCentre(centre,424,212,164,332,84,386,17)
 centre.ZIndex=1
 self.missText=txt(root,"Title","No Stars this time","text",280,296,288,44,centered({TextSize=34,Visible=false,FontFace=Kit.Type.Heading[3]}))
 self.warmText=txt(root,"BodyMedium","","soft",268,364,312,24,centered({TextSize=17,Visible=false}))
 self.headline=C.banner(root,{size=44,rotation=-3});self.headline.root.Position=UDim2.fromOffset(424,48)
 self.eyebrow=self.headline.label
 self.subline=txt(root,"BodyMedium","","soft",224,84,400,20,centered({TextSize=16,TextTruncate=Enum.TextTruncate.AtEnd}))
 self.wallet=Kit.wallet(root,40);self.wallet.root.AnchorPoint=Vector2.new(1,0);self.wallet.root.Position=UDim2.fromOffset(824,16)
 -- Payout card.
 local cw,chh=248,276
 local payout=Kit.card(root,"Payout","PAYOUT",{pad=18,labelY=16});self.payout=payout
 payout.Position,payout.Size=UDim2.fromOffset(24,124),UDim2.fromOffset(cw,chh)
 self.rowPitch,self.rowTop=40,46
 self.rows={}
 for index=1,3 do
  local y=self.rowTop+(index-1)*self.rowPitch
  local name=txt(payout,"BodyMedium","","text",18,y,cw-110,26,{TextSize=18,TextTruncate=Enum.TextTruncate.AtEnd})
  local amount=txt(payout,"Counter","","stars",cw-18-90,y,90,26,{TextSize=20,TextXAlignment=Enum.TextXAlignment.Right})
  local hair=Kit.frame(payout,"Hairline",nil,UDim2.fromOffset(18,y+32),UDim2.fromOffset(cw-36,1))
  hair.BackgroundColor3,hair.BackgroundTransparency=Color3.new(1,1,1),.92
  self.rows[index]={name=name,amount=amount,hair=hair}
 end
 self.totalLabel=txt(payout,"Strong","Total","text",18,0,120,28,{TextSize=18})
 self.totalAmount=txt(payout,"Counter","","stars",cw-18-110,0,110,28,{TextSize=22,TextXAlignment=Enum.TextXAlignment.Right})
 self.nudge=txt(payout,"BodyMedium","","soft",18,chh-62,cw-36,22,{TextSize=16})
 self.saved=txt(payout,"Small",UICopy.get("results.saved.done"),"dim",18,chh-36,cw-36,20)
 -- Goals card.
 local goals,eyebrow=Kit.card(root,"Goals","GOALS",{pad=18,labelY=16})
 goals.Position,goals.Size=UDim2.fromOffset(576,124),UDim2.fromOffset(cw,chh);self.goalsEyebrow=eyebrow
 self.goalsCard=goals
 self.goalsCount=txt(goals,"Counter","","dim",cw-18-80,14,80,20,{TextSize=15,TextXAlignment=Enum.TextXAlignment.Right})
 self.goals={}
 self.goalPitch=36
 for index=1,3 do
  local y=48+(index-1)*self.goalPitch
  local check=Kit.check(goals,22);check.root.Position=UDim2.fromOffset(18,y+1)
  local text=txt(goals,"BodyMedium","","text",48,y,cw-62,24,{TextSize=17,TextTruncate=Enum.TextTruncate.AtEnd})
  self.goals[index]={check=check,text=text,scale=Kit.node("UIScale",check.root,{Scale=1})}
 end
 self.goalHint=txt(goals,"Small","","dim",48,0,cw-62,20,{Visible=false})
 self.newBest=Kit.chip(goals,"NEW BEST","gold",26);self.newBest.root.Position=UDim2.fromOffset(18,166)
 self.newBestScale=Kit.node("UIScale",self.newBest.root,{Scale=1})
 self.newBest.set("NEW BEST","sticker") -- T6 sticker; its pop is the card's own newBestScale beat
 local hair=Kit.frame(goals,"Hairline",nil,UDim2.fromOffset(18,204),UDim2.fromOffset(cw-36,1));hair.BackgroundColor3,hair.BackgroundTransparency=Color3.new(1,1,1),.92
 self.metrics={}
 for index,name in ipairs({"SCORE","BEST","CHAIN"})do
  txt(goals,"Label",name,"dim",18+(index-1)*72,214,70,16,{TextSize=12})
  self.metrics[index]=txt(goals,"Counter","0","text",18+(index-1)*72,234,72,26,{TextSize=19})
 end
 -- Come-back strip: Stars earned today (left), the quest this round moved (right).
 local strip=Kit.frame(root,"ComeBackStrip","well",UDim2.fromOffset(24,412),UDim2.fromOffset(800,56),14);self.stripStroke=Kit.stroke(strip)
 self.strip=strip
 self.todayIcon=Kit.icon(strip,"star",30,"stars");self.todayIcon.Position=UDim2.fromOffset(14,13)
 self.todayLabel=txt(strip,"Label",UICopy.get("results.today.label"),"soft",56,8,140,16,{TextSize=13})
 self.todayText=txt(strip,"Strong","","stars",56,24,320,26,{Name="TodayEarned",TextSize=18})
 local divider=Kit.frame(strip,"Divider",nil,UDim2.fromOffset(396,10),UDim2.fromOffset(1,36));divider.BackgroundColor3,divider.BackgroundTransparency=Color3.new(1,1,1),.88
 self.stripQuestIcon=Kit.icon(strip,"quests",22,"text");self.stripQuestIcon.Position=UDim2.fromOffset(414,17)
 self.questScope=txt(strip,"Label","DAILY QUEST","soft",448,6,180,16,{TextSize=13})
 self.questTitle=txt(strip,"Strong","","text",448,24,210,26,{TextSize=16,TextTruncate=Enum.TextTruncate.AtEnd})
 self.questMoved=txt(strip,"Strong","","accent",620,6,164,16,{TextSize=13,TextXAlignment=Enum.TextXAlignment.Right})
 self.questBar=Kit.progress(strip,10);self.questBar.root.Position=UDim2.fromOffset(664,32);self.questBar.root.Size=UDim2.fromOffset(76,10)
 self.questCountText=txt(strip,"Counter","","text",740,24,44,26,{TextSize=17,TextXAlignment=Enum.TextXAlignment.Right})
 -- Buttons: Replay (A), Hatch egg (gold, when affordable), Leave (B).
 self.replay=Kit.button(root,"Replay",{variant="primary",text="Replay",glyph="A",size=Vector2.new(392,64),textSize=22,selectable=false})
 local replayIcon=Kit.icon(Kit.buttonState(self.replay).content,"replay",24,"ink");replayIcon.LayoutOrder=1
 Kit.buttonState(self.replay).label.LayoutOrder=2
 self.replayPulse=Kit.node("UIScale",Kit.buttonState(self.replay).content,{Scale=1})
 self.hatch=C.rewardButton(root,"Hatch","Hatch egg",Vector2.new(216,64),22)
 self.leave=Kit.button(root,"Leave",{text=UICopy.get("results.leave.wide"),glyph="B",size=Vector2.new(392,64),textSize=22,selectable=false})
 self.replay.Position=UDim2.fromOffset(24,484)
 self.replay.Activated:Connect(function()self.focus=1;self:paintFocus();self:activate(1)end)
 self.leave.Activated:Connect(function()self.focus=2;self:paintFocus();self:activate(2)end)
 self.hatch.Activated:Connect(function()self.focus=5;self:paintFocus();self:activate(5)end)
 -- Hints: Choose / Confirm / Leave, or "A Skip the count" while counting.
 local hints=Kit.frame(root,"Hints",nil,UDim2.fromOffset(24,568),UDim2.fromOffset(800,24));self.hints=hints
 local x=0
 for _,pair in ipairs({{"◀▶","Choose"},{"A","Confirm"},{"B","Leave"}})do
  local g=Kit.glyph(hints,pair[1],false,22,true);g.Position=UDim2.fromOffset(x,1)
  local w=g.Size.X.Offset
  local t=txt(hints,"Small",pair[2],"soft",x+w+6,0,70,24)
  x+=w+6+game:GetService("TextService"):GetTextSize(t.Text,14,Enum.Font.BuilderSans,Vector2.new(500,30)).X+18
 end
 self.hintRight=txt(hints,"Small","","soft",x,0,800-x,24,{TextXAlignment=Enum.TextXAlignment.Right})
 local skip=Kit.frame(root,"SkipHint",nil,UDim2.fromOffset(24,568),UDim2.fromOffset(300,24));self.skipHint=skip;skip.Visible=false
 local g=Kit.glyph(skip,"A",false,22,true);g.Position=UDim2.fromOffset(0,1)
 txt(skip,"Small","Skip the count","soft",g.Size.X.Offset+6,0,200,24)
 self.ring=Kit.focusRing(self.host)
end

-- ── Small LCD (417x299 portrait): the compact layout, unchanged in shape ────
function Results:buildCompact()
 local W=417
 local root=Kit.frame(self.host,"Screen",nil,UDim2.new(),UDim2.fromScale(1,1));self.root=root
 self.body=root
 local pad=12
 self.headline=C.banner(root,{size=18,rotation=-3});self.headline.root.Position=UDim2.fromOffset(W/2,18)
 self.eyebrow=self.headline.label
 self.subline=txt(root,"Small","",
  "soft",0,32,W,16,{TextXAlignment=Enum.TextXAlignment.Center,TextSize=12})
 local total=Kit.frame(root,"StarsTotal",nil,UDim2.fromOffset(0,52),UDim2.fromOffset(W,34))
 Kit.node("UIListLayout",total,{FillDirection=Enum.FillDirection.Horizontal,HorizontalAlignment=Enum.HorizontalAlignment.Center,VerticalAlignment=Enum.VerticalAlignment.Center,Padding=UDim.new(0,12),SortOrder=Enum.SortOrder.LayoutOrder})
 self.starIcon=Kit.icon(total,"star",30);self.starIcon.LayoutOrder=1
 self.starScale=Kit.node("UIScale",self.starIcon,{Scale=1})
 self.totalText=Kit.text(total,"Display","+0 Stars","stars",{AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.fromOffset(0,34),LayoutOrder=2,TextSize=30})
 local cardW,cardH,cardY=190,120,112
 local payout=Kit.card(root,"Payout","PAYOUT",{pad=10,labelY=8})
 payout.Position,payout.Size=UDim2.fromOffset(pad,cardY),UDim2.fromOffset(cardW,cardH);self.payout=payout
 self.rows={}
 do
  local y=40
  local name=txt(payout,"Body","","text",10,y-12,cardW-120,24)
  local amount=txt(payout,"Counter","","stars",cardW-110,y-12,100,24,{TextXAlignment=Enum.TextXAlignment.Right})
  local hair=Kit.frame(payout,"Hairline",nil,UDim2.fromOffset(10,y+16),UDim2.fromOffset(cardW-20,1))
  hair.BackgroundColor3,hair.BackgroundTransparency=Color3.new(1,1,1),.92
  self.rows[1]={name=name,amount=amount,hair=hair}
 end
 self.totalLabel=txt(payout,"Strong","Total","text",10,62,120,24)
 self.totalAmount=txt(payout,"Counter","","stars",cardW-130,62,120,24,{TextXAlignment=Enum.TextXAlignment.Right})
 self.saved=txt(payout,"Small",UICopy.get("results.saved.done"),"dim",10,90,cardW-150,20);self.saved.Visible=false
 -- v2 S3: the round's stat gains ride the subline (the portrait cards have no free row).
 self.statsLine=self.subline;self.subline.RichText=true;self.subline.TextTruncate=Enum.TextTruncate.AtEnd
 self.wallet=Kit.wallet(payout,32);self.wallet.root.AnchorPoint=Vector2.new(1,.5);self.wallet.root.Position=UDim2.new(1,-10,0,100)
 local goals,eyebrow=Kit.card(root,"Goals","GOALS",{pad=10,labelY=8})
 goals.Position,goals.Size=UDim2.fromOffset(W-pad-cardW,cardY),UDim2.fromOffset(cardW,cardH);self.goalsEyebrow=eyebrow
 self.goalsCount=txt(goals,"Counter","","dim",cardW-90,6,80,20,{TextSize=13,TextXAlignment=Enum.TextXAlignment.Right})
 self.goals={}
 for index=1,3 do
  local y=42+(index-1)*26
  local check=Kit.check(goals,20);check.root.Position=UDim2.fromOffset(10,y-11)
  local text=txt(goals,"Body","","text",36,y-12,cardW-44,24,{TextTruncate=Enum.TextTruncate.AtEnd,TextSize=14})
  self.goals[index]={check=check,text=text,scale=Kit.node("UIScale",check.root,{Scale=1})}
 end
 self.metrics={}
 self.replay=Kit.button(root,"Replay",{variant="primary",text="Replay",glyph="A",size=Vector2.new(cardW,48),textSize=16,selectable=false})
 self.leave=Kit.button(root,"Leave",{text=UICopy.get("results.leave.narrow"),glyph="B",size=Vector2.new(cardW,48),textSize=16,selectable=false})
 self:fitLeave(cardW)
 self.replay.Position=UDim2.fromOffset(pad,239);self.leave.Position=UDim2.fromOffset(W-pad-cardW,239)
 self.replay.Activated:Connect(function()self.focus=1;self:paintFocus();self:activate(1)end)
 self.leave.Activated:Connect(function()self.focus=2;self:paintFocus();self:activate(2)end)
 self.ring=Kit.focusRing(self.host)
end

function Results:build(compact)
 self:stopIdle()
 self:stopFace();if self.root then Peek.hide(self.root)end
 if self.root then self.root:Destroy()end
 if self.ring then self.ring.hide();self.ring.root:Destroy();self.ring=nil end
 self.key=Results.viewKey(compact)
 self.phone=type(compact)=="table"
 self.difficulty,self.questButton,self.questTarget,self.hatch,self.star,self.todayText=nil,nil,nil,nil,nil,nil
 self.nudge,self.strip,self.stripStroke,self.todayLabel,self.hints,self.skipHint,self.hintRight=nil,nil,nil,nil,nil,nil,nil
 self.missText,self.warmText,self.unit,self.minis,self.confetti,self.twinkles,self.newBest=nil,nil,nil,nil,nil,nil,nil
 self.goalHint,self.replayPulse,self.starIcon,self.countHolder,self.statsLine=nil,nil,nil,nil,nil
 if self.phone then self.compact=false;return self:buildPhone(compact)end
 self.compact=compact==true
 if self.compact then return self:buildCompact()end
 return self:buildDesktop()
end

-- Beta 14 F1: the "Coming up" chips the focus may land on (ids 6, 7, 8), none while a save is pending.
function Results:stripChips()
 if self.data and self.data.pending then return {}end
 local strip=if self.inPlace then self.inPlace.tomorrow else self.tomorrowStrip
 return if strip then strip:targets()else {}
end
-- A chip tapped or chosen (onChip): the "chip" callback with its id ("nest", "stamp", "quests"); never while pending.
function Results:chip(id)
 if not self.visible or(self.data and self.data.pending)then return false end
 local cb=self.callbacks.chip
 return cb~=nil and cb(id)~=false
end
-- The strip's onChip, only where tappable chips are switched on (Strip.tappable: the beta place and Studio).
function Results:chipHandler()
 local Strip=require(script.Parent.TomorrowStrip)
 if not Strip.tappable()then return nil end
 return function(id)return self:chip(id)end
end
function Results:target(index)
 if index>=6 then local chip=self:stripChips()[index-5];return chip and chip.frame end
 if self.inPlace then return self.inPlace.buttons[index]end
 return({self.replay,self.leave,self.difficulty,self.questButton,self.hatch})[index]
end
function Results:hatchShown()return self.hatch~=nil and self.hatch.Visible end
function Results:paintFocus()
 if self.inPlace then return self.inPlace:paintFocus()end
 if not self.visible then self.ring.hide();return end
 if self.focus>=6 and not self:target(self.focus)then self.focus=1 end
 local target=self:target(self.focus)or self.replay
 self.ring.attach(target,12)
 local glyphs=not(self.phone and Kit.lastInputTouch())
 Kit.setGlyphVisible(self.replay,glyphs);Kit.setGlyphVisible(self.leave,glyphs)
end

-- Pure: the Leave label for a button `width` wide (glyph 26 + gap 10 + label, 2 px
-- each side): "Back to the garden", else "Leave to garden", else "Leave". The same
-- keys in every layout branch; `measure(text)` returns the label width in px.
function Results.leaveText(width,measure)
 for _,key in ipairs({"results.leave.wide","results.leave.mid"})do
  local text=UICopy.get(key)
  if 26+10+measure(text)+4<=width then return text end
 end
 return UICopy.get("results.leave.narrow")
end
function Results:fitLeave(width)
 local state=Kit.buttonState(self.leave);if not state then return end
 local size=state.label.TextSize
 Kit.setText(self.leave,Results.leaveText(width,function(text)return Kit.measure(text,"Button",size).X end))
end
-- Desktop buttons: Replay 392 + Leave 392, or Replay 392 + Hatch 216 + Leave 160.
function Results:placeButtons(hatch)
 if self.phone or self.compact then return end
 self.hatch.Visible=hatch
 -- With the See you tomorrow strip the buttons move down under it and the key hints give way.
 local y=if self.tomorrowOn then Results.TomorrowButtonsY else 484
 self.replay.Position=UDim2.fromOffset(24,y)
 if hatch then
  self.hatch.Position=UDim2.fromOffset(432,y)
  self.leave.Position,self.leave.Size=UDim2.fromOffset(664,y),UDim2.fromOffset(160,64)
  self:fitLeave(160)
 else
  self.leave.Position,self.leave.Size=UDim2.fromOffset(432,y),UDim2.fromOffset(392,64)
  self:fitLeave(392)
 end
 Kit.buttonState(self.leave).label.Size=UDim2.fromOffset(0,64)
end

-- Payout rows and the Total row under them.
function Results:paintRows(data)
 local loss=Results.zeroPayout(data)
 local shown=0
 for index,row in ipairs(self.rows)do
  local item=data.rows and data.rows[index]
  if loss then item=nil end
  row.name.Text=item and item.name or "";row.name.TextColor3=Kit.Color.text
  row.amount.Text=if item then(if index==1 and not item.signed then tostring(item.amount)elseif item.amount<0 then "−"..tostring(-item.amount)else "+"..tostring(item.amount))else ""
  row.hair.Visible=item~=nil
  if item then shown=index end
 end
 if loss then
  local first=self.rows[1];first.name.Text="No Stars this round";first.name.TextColor3=Kit.Color.soft;first.hair.Visible=true
 end
 if self.compact then
  if not loss then
   local first=self.rows[1];first.name.Text="Total";first.amount.Text="★ "..tostring(data.total or 0)
   self.totalLabel.Text=data.multiplierLine or "Medium ×1";self.totalAmount.Text=""
  else self.totalLabel.Text="Total";self.totalAmount.Text="★ 0"end
  return
 end
 local y=self.rowTop+math.max(1,shown)*self.rowPitch+(if self.phone then 0 else 2)
 self.totalLabel.Position=UDim2.new(0,self.totalLabel.Position.X.Offset,0,y)
 self.totalAmount.Position=UDim2.new(0,self.totalAmount.Position.X.Offset,0,y)
 self.totalLabel.Visible,self.totalAmount.Visible=not loss,not loss
 self.totalLabel.Text="Total";self.totalAmount.Text=if data.pending then "…"else "★ "..tostring(data.total or 0)
end

-- Goals with their check stamps; an unmet goal can carry a "one more" hint.
function Results:paintGoals(data)
 local done,hintAt=0,nil
 local count=data.goals and #data.goals or 0
 for index,slot in ipairs(self.goals)do
  local goal=data.goals and data.goals[index]
  slot.check.root.Visible,slot.text.Visible=goal~=nil,goal~=nil
  if goal then
   if goal.done then done+=1 end
   local short=self.compact or(self.phone and self.payout.Size.X.Offset<200)
   slot.check.set(goal.done);slot.text.RichText=true
   -- Colour circles never grow past the line's text size (vertical centring, QA 2026-11-13).
   slot.text.Text=string.gsub(if short then goal.short or goal.text else goal.text,'size="(%d+)"',function(n)return 'size="'..math.min(tonumber(n)or 0,slot.text.TextSize)..'"' end);Kit.localizeRich(slot.text)
   slot.text.TextColor3=if goal.done then Kit.Color.text else Kit.Color.soft
   if not goal.done and goal.hint and not hintAt then hintAt=index end
  end
 end
 self.goalsCount.Text=if count>0 then string.format("%d/%d",done,count)else ""
 if self.goalHint then
  local show=hintAt~=nil and not(self.phone and count>=3)
  self.goalHint.Visible=show
  if show then
   self.goalHint.Text=data.goals[hintAt].hint
   local y=self.goals[hintAt].text.Position.Y.Offset+(if self.phone then 20 else 26)
   self.goalHint.Position=UDim2.fromOffset(self.goalHint.Position.X.Offset,y)
   -- Later goals step down to make room.
   for index=hintAt+1,3 do
    local slot=self.goals[index];local base=(if self.phone then 34 else 48)+(index-1)*self.goalPitch+(if self.phone then 16 else 22)
    slot.text.Position=UDim2.fromOffset(slot.text.Position.X.Offset,base);slot.check.root.Position=UDim2.fromOffset(slot.check.root.Position.X.Offset,base+(if self.phone then 0 else 1))
   end
  else
   for index=1,3 do
    local slot=self.goals[index];local base=(if self.phone then 34 else 48)+(index-1)*self.goalPitch
    slot.text.Position=UDim2.fromOffset(slot.text.Position.X.Offset,base);slot.check.root.Position=UDim2.fromOffset(slot.check.root.Position.X.Offset,base+(if self.phone then 0 else 1))
   end
  end
 end
 if self.newBest and self.phone then
  -- Phone: under the goals; with three goals, beside the GOALS label.
  if count>=3 then self.newBest.root.Position=UDim2.fromOffset(76,8)
  else self.newBest.root.Position=UDim2.fromOffset(12,34+math.max(1,count)*self.goalPitch+(if self.goalHint and self.goalHint.Visible then 16 else 0))end
 end
end

-- Come-back strip (desktop) or the quest text (phone shortcut).
function Results:paintQuest(data)
 local quest=data.quest
 if self.phone or self.compact or not self.questTitle then return end
 if quest then
  self.questScope.Text=if quest.scope=="weekly"then "WEEKLY QUEST"else "DAILY QUEST"
  self.questTitle.RichText=true;self.questTitle.Text=questRich(quest.title or "Quest",self.questTitle.TextSize);Kit.localizeRich(self.questTitle)
  self.questMoved.Text=if quest.done then "Claim in the log"elseif(quest.moved or 0)>0 then "+"..quest.moved.." this round"else ""
  self.questBar.root.Visible=true;self.questBar.set(quest.count or 0,math.max(1,quest.target or 1),quest.done)
  self.questCountText.Text=string.format("%d/%d",quest.count or 0,quest.target or 0)
 else
  self.questScope.Text="QUESTS";self.questTitle.RichText=true;self.questTitle.Text=questRich(data.strip or "Win a round to earn Stars",self.questTitle.TextSize);Kit.localizeRich(self.questTitle)
  self.questMoved.Text="";self.questBar.root.Visible=false;self.questCountText.Text=data.questCount or ""
 end
end

-- Count-up paint. A nil sample means final values.
function Results:paintCount(sample)
 if self.inPlace then self.inPlace:paintCount(sample);return end
 local data=self.data;if not data or not self.totalText then return end
 if self.compact then return self:paintCountCompact(sample)end
 local earned=data.earned or 0
 local shown=if sample and sample.counted then sample.counted else earned
 self.counting=sample~=nil
 local age=sample and sample.age
 local loss=Results.zeroPayout(data)
 -- Headline slam: scale 1.6 -> 1, tilt 8° -> -3° (up to the right).
 local e=if sample then backOut(sample.entrance)else 1
 self.headline.scale.Scale=1.6-.6*e;self.headline.root.Rotation=8+(-3-8)*e
 -- Goal stamps (90 ms apart) and payout rows (120 ms apart).
 for index,slot in ipairs(self.goals)do
  local p=if sample then Feedback.stagger(age,index,Feedback.GoalAt,Feedback.GoalGap,.12)else 1
  slot.scale.Scale=1.4-.4*p
 end
 for index,row in ipairs(self.rows)do
  local p=if sample then Feedback.stagger(age,index,Feedback.RowAt,Feedback.RowGap,.14)else 1
  row.name.TextTransparency=1-p;row.amount.TextTransparency=1-p
 end
 -- Count, unit, wallet and Stars earned today.
 self.totalText.Visible,self.countShadow.Visible,self.unit.Visible=not loss,not loss,not loss
 self.missText.Visible,self.warmText.Visible=loss,loss
 self.star.setMode(if Results.missLook(data)then "glass"else "gold")
 if not loss then
  local value=if data.pending then "Saving…"else "+"..tostring(shown)
  local size=math.floor(if data.pending then self.countSize*.5 else self.countSize)
  self.totalText.Text,self.countShadow.Text=value,value
  self.totalText.TextSize,self.countShadow.TextSize=size,size
 end
 local balance=data.balance or 0
 local shownBalance=if loss or data.pending then balance else balance-earned+shown
 self.wallet.set(shownBalance)
 self:paintToday(shown,not(loss or data.pending))
 if sample then
  local drop=sample.drop
  local starY=self.centre.starY-(1-bounceOut(drop))*self.centre.starSize*1.1
  self.star.root.Visible=age>=Feedback.DropAt
  self.star.root.Position=UDim2.fromOffset(self.centre.cx,starY)
  local f=sample.finale
  self.star.scale.Scale=1+.12*(sample.starPop or 0)+.08*math.sin(math.pi*f)
  -- 3D: spins at 360°/s from the landing, then the finale turns it two more
  -- times and stops facing front. 2D fallback: wobble, then a 720° planar spin.
  -- 3D: the one constant turn (Results.spinYaw). 2D fallback: wobble, then a 720°
  -- planar spin in the finale.
  local yaw=Results.spinYaw(os.clock()-(self.spinOrigin or os.clock()))
  if f>0 then self.star.setSpin(yaw,-720*(1-quintOut(f)))
  else self.star.setSpin(yaw,6*math.sin(age*14)*(1-drop*.5))end
  self.star.setRays((age*40)%360,math.sin(math.pi*f))
  self.countScale.Scale=1+.25*(sample.starPop or 0)
  self.totalText.TextColor3=if f>0 and f<1 then Color3.new(1,1,1):Lerp(Kit.Color.stars,f)else Kit.Color.stars
  self:paintMinis(sample)
  if f>0 and not self.finaleClock then self.finaleClock=os.clock()end
  if self.newBest then
   local b=sample.best
   self.newBest.root.Visible=data.newBest==true and not loss and b>0
   self.newBestScale.Scale=1.4-.4*backOut(b)
  end
  if self.hints then self.hints.Visible=false;self.skipHint.Visible=not self.tomorrowOn end
 else
  self.star.root.Visible=true
  self.star.root.Position=UDim2.fromOffset(self.centre.cx,self.centre.starY)
  self.star.scale.Scale=1;self.countScale.Scale=1
  if not self.idle then self.star.setSpin(if loss or Kit.reduced()then 0 else Results.spinYaw(os.clock()-(self.spinOrigin or os.clock())),0)end
  self.totalText.TextColor3=Kit.Color.stars
  for _,mini in ipairs(self.minis)do mini.Visible=false end
  if self.newBest then self.newBest.root.Visible=data.newBest==true and not loss;self.newBestScale.Scale=1 end
  if self.hints then self.hints.Visible=not self.tomorrowOn;self.skipHint.Visible=false end
  if self.wasCounting and not loss and not Kit.reduced()and not self.finaleClock then self.finaleClock=os.clock()end
  if self.wasCounting and not loss then Peek.hop()end -- T4: the pet hops when the count lands
 end
 self.wasCounting=self.counting
end
-- Mini Stars arc from the paying row into the big Star (180 ms each).
function Results:paintMinis(sample)
 -- From the first payout amount (authored coordinates of the card) to the Star.
 local card=self.payout
 local from=Vector2.new(card.Position.X.Offset+card.Size.X.Offset-24,card.Position.Y.Offset+self.rowTop+12)
 local to=Vector2.new(self.centre.cx,self.centre.starY)
 for _,mini in ipairs(self.minis)do mini.Visible=false end
 local spacing=sample.spacing or Feedback.CountStep
 for k=math.max(1,(sample.counted or 0)-5),(sample.total or 0)do
  local launch=Feedback.CountStart+(k-1)*spacing-Feedback.FlightSpan
  local q=(sample.age-launch)/Feedback.FlightSpan
  if q>=0 and q<1 then
   local mini=self.minis[(k-1)%#self.minis+1]
   local p=from:Lerp(to,quintOut(q))
   mini.Visible=true;mini.Position=UDim2.fromOffset(p.X,p.Y-math.sin(q*math.pi)*self.centre.starSize*.35)
   mini.Rotation=q*180
  end
 end
end
function Results:paintCountCompact(sample)
 local data=self.data
 local earned=data.earned or 0
 local shown=if sample and sample.counted then sample.counted else earned
 self.counting=sample~=nil
 if Results.zeroPayout(data)then self.totalText.Text="0 Stars";self.totalText.TextColor3=Kit.Color.soft;return end
 self.totalText.TextColor3=Kit.Color.stars
 self.totalText.Text=if data.pending then "Saving…"else string.format("+%d %s",shown,if shown==1 then "Star"else "Stars")
 self.wallet.set(data.balance or 0)
 if not sample and self.wasCounting and not Kit.reduced()then
  self.starScale.Scale=1.12;Kit.tween(self.starScale,.18,{Scale=1})
 end
 self.wasCounting=self.counting
end

-- Idle (2.7): Star turns and bobs, rays turn, a few sparkles, confetti falls
-- within 1.2 s, Replay pulses every 3 s. Off under Reduced Motion.
function Results:stopIdle()
 if self.idle then self.idle:Disconnect();self.idle=nil end
end
function Results:startIdle()
 self:stopIdle()
 if self.compact or not self.star then return end
 self.idleStart=os.clock()
 self.idle=RunService.RenderStepped:Connect(function()self:stepIdle()end)
end
function Results:stepIdle()
 if not self.visible or not self.star then self:stopIdle();return end
 local reduced=Kit.reduced()or(type(self.options.reduce)=="function"and self.options.reduce()==true)
 local now=os.clock();local t=now-(self.idleStart or now)
 local loss=self.data and Results.zeroPayout(self.data)
 local counting=self.feedback.active
 -- Confetti from the finale.
 local c=if self.finaleClock and not reduced then now-self.finaleClock else math.huge
 for index,piece in ipairs(self.confetti)do
  local on=c<1.2
  piece.Visible=on
  if on then
   local a=math.pi*(1.05+.9*hash(index,1))
   local speed=self.centre.starSize*(1.6+1.8*hash(index,2))
   local vx,vy=math.cos(a)*speed,math.sin(a)*speed-self.centre.starSize*.6
   local g=self.centre.starSize*3.2
   piece.Position=UDim2.fromOffset(self.centre.cx+vx*c,self.centre.starY+vy*c+.5*g*c*c)
   piece.Rotation=hash(index,3)*360+c*(if index%2==0 then 540 else -420)
   piece.BackgroundTransparency=math.clamp((c-.7)/.5,0,1)
  end
 end
 if c>=1.2 and self.finaleClock then self.finaleClock=nil end
 if counting then return end
 if reduced then
  -- Reduced Motion: the Star is still and faces front.
  self.star.setSpin(0,0);self.star.setRays(0,0)
  for _,spark in ipairs(self.twinkles)do spark.Visible=false end
  self.replayPulse.Scale=1
  return
 end
 -- Star: gold turns (gently, 2D) and bobs 4 px over 2 s; glass floats.
 local bob=math.sin(t*math.pi)*4*(self.centre.starSize/164)
 local float=if loss then -24*(self.centre.starSize/164)*(1-quintOut(math.clamp(t/.4,0,1)))else 0
 self.star.root.Position=UDim2.fromOffset(self.centre.cx,self.centre.starY+bob+float)
 -- Gentle idle turn: 40°/s about +Y (3D token) or a small planar sway (2D).
 if loss then self.star.setSpin(0,0)
 else self.star.setSpin(Results.spinYaw(now-(self.spinOrigin or now)),5*math.sin(t*math.rad(40)*2))end
 if not loss then self.star.setRays((t*6)%360,0)end
 for index,spark in ipairs(self.twinkles)do
  local on=not loss or index<=3
  spark.Visible=on
  if on then
   local a=hash(index,4)*math.pi*2;local r=self.centre.starSize*(.62+.2*hash(index,5))
   spark.Position=UDim2.fromOffset(self.centre.cx+math.cos(a)*r,self.centre.starY+math.sin(a)*r*.8)
   C.fadeSparkle(spark,1-(.5+.5*math.sin(t*(2+index*.7)+index)))
  end
 end
 -- Replay idle pulse every 3 s once the count is done.
 local p=t%3
 self.replayPulse.Scale=if p>=2.7 then 1+.04*math.sin((p-2.7)/.3*math.pi)else 1
end

-- data: outcome("clear"|"overflow"|"missed"), title, difficulty, pending, earned,
-- rows{{name,amount,signed}}, total, balance, goals{{text,short,done,hint}}, score,
-- best, chain, newBest, tidy, level, headline, nudge, strip, stripRight,
-- eggName, eggCost, canHatch, quest{scope,title,count,target,moved,done},
-- petName, result (RecapFeedback observe record), loss, questDone, questCount
function Results:showInPlace(data,view)
 local opening=not self.visible
 -- Beta port: the strip the panes make room for is chosen when a results screen opens (kept while it stays up).
 local InPlace=require(script.Parent.DeckResultsInPlace)
 local strip=if opening or not self.inPlace then InPlace.stripChoice(self,view)else self.inPlaceStrip
 local key=Results.viewKey(view)..":"..tostring(strip)
 if not self.inPlace or self.key~=key then
  local prior=self.inPlace and self.inPlace.opened
  if self.inPlace then self.inPlace:destroy()elseif self.root then self.root:Destroy()end
  self:stopIdle();self:stopFace()
  self.inPlace=InPlace.new(self,view)
  if prior and not opening then self.inPlace.opened=prior end
  self.root=self.inPlace.root;self.key=key;self.inPlaceStrip=strip
 end
 self.data=data;self.visible=true;self.host.Parent.Visible=true
 if opening then self.inPlace.opened=os.clock();self.inPlace:reset();self.focus=if data.pending then 2 else 1 end
 self.inPlace:paint(data)
 -- DECK-FEEL-BRIEF 8 (Alive deckfeel): the results sequence, its beats and its opening cues (DeckFeelResults).
 local Feel=require(script.Parent.DeckFeel)
 if Feel.switch()then
  local spec=Feel.recapSpec()
  self.feedback:setCountWindow(spec.countStart,spec.countSpan);self.feedback:setFeel(spec)
  self.feedback:setBeats(Feel.resultBeats(data.goals and #data.goals or 0,math.min(5,data.rows and #data.rows or 0),data.newBest==true))
  local done=0
  for _,goal in ipairs(data.goals or {})do if goal.done then done+=1 end end
  local kind=Feel.resultKind(data.outcome,done)
  if opening then
   self.inPlace.feelFx=require(script.Parent.DeckFeelResults).new(self.inPlace,kind)
   local audio=self.options.audio
   if audio and audio.play then for _,cue in ipairs(Feel.openingCues(kind))do audio:play(cue[1],cue[2],cue[3])end end
  end
  -- So close names what was reached ("1 goal to go"), never what was lost.
  local left=(data.goals and #data.goals or 0)-done
  if kind=="close"and left>0 then
   self.inPlace.subtitle.Text=if left==1 then UICopy.get("deck.feel.toGo.one")else UICopy.get("deck.feel.toGo.many",{count=left})
  end
 else
  self.feedback:setCountWindow(.30,.35);self.feedback:setBeats({});self.feedback:setFeel(nil)
 end
 if data.result then self.feedback:observe(data.result,true)end
 if not self.feedback.active then self.inPlace:paintCount(nil)end
 if opening then self.stampsCued=nil end
 if not data.pending then self:cueStamps(data)end
 self:paintDailyBoard(data)
 self.inPlace:start()
end
-- Deck v2 Daily: a Daily round's card carries a small "Today's board" button in its top-left corner (pointer and touch;
-- created once per results root, hidden on other rounds).
function Results:paintDailyBoard(data)
 local root=self.root
 if not root then return end
 local button=root:FindFirstChild("DailyBoardButton")
 -- Fable PHONE-READABILITY A3: on a phone the Star pane's foot chip is the board's button (this one covered the payout)
 local phoneChip=self.inPlace and self.inPlace.phoneText==true
 if not data.dailyRound or not self.options.onDailyBoard or phoneChip then if button then button.Visible=false end;return end
 if not button then
  button=Instance.new("TextButton");button.Name="DailyBoardButton";button.AutoButtonColor=true
  button.Text=UICopy.get("deck.daily.boardButton");button.TextSize=14;button.TextColor3=Color3.new(1,1,1)
  button.FontFace=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.Bold)
  button.BackgroundColor3=Color3.fromHex("#2B2F45");button.BackgroundTransparency=.1
  button.Size=UDim2.fromOffset(132,30);button.Position=UDim2.fromOffset(10,10);button.ZIndex=200;button.Parent=root
  local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,10);c.Parent=button
  local st=Instance.new("UIStroke");st.Color=Color3.fromHex("#FFD86B");st.Thickness=1.5;st.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;st.Parent=button
  button.Activated:Connect(function()if self.options.onDailyBoard then self.options.onDailyBoard()end end)
 end
 button.Visible=true
end
-- Deck v2 stars: one rising stamp thunk per earned stamp, .35 s apart, after the headline lands; three of three adds the
-- chord. Once per results screen (stampsCued), when the stamps are known. Fable's stamp cues (deck_stamp_1..3, the
-- pitch step baked in; deck_stamp_perfect after the third).
Results.StampAt,Results.StampGap=.55,.35
function Results:cueStamps(data)
 local st=data and data.stamps
 local audio=self.options.audio
 if self.stampsCued==(data and data.result and data.result.sequence)or type(st)~="table"or not st.goals or not(audio and audio.play)then return end
 self.stampsCued=data.result and data.result.sequence or true
 local earned={st.goals,st.tidy,st.sharp}
 local n=0
 for index,on in ipairs(earned)do
  if on then
   n+=1
   local at=Results.StampAt+(index-1)*Results.StampGap
   local cue="deck_stamp_"..n -- code review: each stamp its own cue (the shared n had moved on when the delays fired)
   local gain=if n==3 then .52 else .5
   task.delay(at,function()if self.visible then pcall(function()audio:play(cue,1,gain)end)end end)
  end
 end
 if n==3 then task.delay(Results.StampAt+3*Results.StampGap,function()if self.visible then pcall(function()audio:play("deck_stamp_perfect",1,.45)end)end end)end
end
function Results:show(data,compact)
 if type(compact)=="table"and compact.inPlace then return self:showInPlace(data,compact)end
 if self.inPlace then self.feedback:cancel();self.inPlace:destroy();self.inPlace=nil;self.root=nil;self.visible=false end
 self.feedback:setCountWindow(nil,nil);self.feedback:setFeel(nil)
 local opening=not self.visible
 if opening then self.spinOrigin=os.clock();self.lossCued=false end
 -- Onboarding v3 slice E: the See you tomorrow strip (a model from Results.tomorrow, set by the client; nil = none).
 local tomorrow=self:tomorrowModel()
 local tomorrowKey=if tomorrow and type(compact)=="table"then "|tomorrow"else ""
 if not self.root or self.key~=Results.viewKey(compact)..tomorrowKey then
  self.tomorrowOn=tomorrow~=nil
  self:build(compact)
  self.key=Results.viewKey(compact)..tomorrowKey
 end
 self.tomorrowOn=tomorrow~=nil and not self.compact
 self.data=data;self.visible=true;self.host.Parent.Visible=true
 local loss=Results.zeroPayout(data)
 -- Headline and subline.
 local headline,missed=Results.headline(data)
 headline=data.headline or headline
 local accent=Kit.colorFor(self.host,"accent");local grey=Color3.fromHex("#8C949D")
 self.headline.set(headline,if missed then grey else accent,if missed then grey else accent)
 self.subline.Text=(data.title or "Round").."  ·  "..(data.difficulty or "Medium")
 -- Deck v2 stars: the stamps line takes the subline on a rated win (the round's name is on the goals card)
 local stamps=Results.stampsLine(data,true)
 self.subline.RichText=stamps~=nil
 if stamps then self.subline.Text=stamps end
 self:paintRows(data)
 if self.saved then self.saved.Text=UICopy.get(if data.pending then "results.saved.pending"else "results.saved.done");self.saved.Visible=not self.phone and not self.compact and not loss end
 if self.nudge then self.nudge.Text=(if data.newBest then data.bestNote else nil)or Results.stampHint(data)or data.bestNote or data.nudge or "";self.nudge.Position=UDim2.fromOffset(18,if loss then 92 else 214)end
 if self.saved and not self.phone and not self.compact then self.saved.Position=UDim2.fromOffset(18,240)end
 self:paintGoals(data)
 if self.statsLine then
  local parts=data.stats or {}
  if #parts>0 then self.statsLine.Text=self.statsLine.Text.."   "..require(script.Parent.StatToasts).resultsRich(parts)end
  Kit.localizeRich(self.statsLine)
 end
 if self.warmText then
  self.warmText.Text=Results.warmLine(data.petName or "Bear",data.result and data.result.sequence or 0)
 end
 if self.phone then self:paintPhone(data)
 elseif not self.compact then
  self.metrics[1].Text=commas(data.score);self.metrics[2].Text=commas(data.best);self.metrics[3].Text="×"..tostring(data.chain or 0)
  self:paintQuest(data)
  self.hintRight.Text="Replay keeps "..(data.difficulty or "Medium")..". Up on Replay changes difficulty."
  self:placeButtons(data.canHatch==true)
 end
 self:paintTomorrow(tomorrow,opening)
 -- Pending save: Replay and Hatch disabled, Replay reads Saving…, focus to Leave.
 Kit.setEnabled(self.replay,not data.pending);Kit.setText(self.replay,if data.pending then "Saving…"elseif loss then "Try again"else "Replay")
 Kit.setEnabled(self.leave,data.canLeave~=false)
 if self.difficulty then Kit.setEnabled(self.difficulty,not data.pending)end
 if self.hatch then Kit.setEnabled(self.hatch,not data.pending)end
 if data.pending then self.focus=2 elseif opening then self.focus=1 end
 if self.focus==5 and not self:hatchShown()then self.focus=1 end
 if opening and not Kit.reduced()then
  self.root.Position=UDim2.fromOffset(0,12);Kit.tween(self.root,Kit.Motion.screen,{Position=UDim2.new()})
 end
 self:paintFocus()
 -- Cues: entrance beats for this result, then the clock.
 if not self.compact then
  local beats={}
  for index=1,(data.goals and #data.goals or 0)do table.insert(beats,{at=Feedback.GoalAt+(index-1)*Feedback.GoalGap,cue="goal_tick",pitch=1+(index-1)*.06,volume=.3})end
  for index=1,math.min(#self.rows,data.rows and #data.rows or 0)do table.insert(beats,{at=Feedback.RowAt+(index-1)*Feedback.RowGap,cue="row_flip",volume=.25})end
  if data.newBest then table.insert(beats,{at=.2,cue="new_best",finale=true,volume=.4})end
  if data.canHatch then table.insert(beats,{at=.3,cue="egg_ready",finale=true,volume=.4})end
  self.feedback:setBeats(beats)
 else self.feedback:setBeats({})end
 if data.result then self.feedback:observe(data.result,true)end
 if opening then self.stampsCued=nil end
 if not data.pending then self:cueStamps(data)end
 self:paintDailyBoard(data)
 local audio=self.options.audio
 -- Losing always has a sound (QA 2026-11-13): the `lose` cue once per results
 -- screen, as soon as the miss is known (on opening, or when a pending save lands).
 if audio and audio.play and Results.missLook(data)and not self.lossCued then
  self.lossCued=true
  if require(script.Parent.DeckFeel).switch()then
   for _,cue in ipairs(require(script.Parent.DeckFeel).openingCues("loss"))do audio:play(cue[1],cue[2],cue[3])end
  else
   audio:play("lose",1,.45)
   if loss then audio:play("meter_fill",1,.25)end
  end
 elseif opening and audio and audio.play then
  if self.feedback.active then audio:play("win",1,.5)
  elseif not data.pending and Kit.reduced()then audio:play("stars_total",1,.4)end
 end
 if not self.feedback.active then self:paintCount(nil)end
 -- Missed round entrance (2.7): the glass Star floats in (idle clock); no count.
 if opening and loss and self.star and not Kit.reduced()then
  self.star.scale.Scale=.85;Kit.tween(self.star.scale,.4,{Scale=1},Enum.EasingStyle.Back)
 end
 if opening then self:startIdle()end
 -- T4 pet peek over the come-back strip (desktop) and the T9 Star face clock.
 self:syncPeek(data)
 if opening and loss then Peek.droop()end
 self:startFace()
end

-- Phone extras: metrics, NEW BEST, difficulty bars and the shortcut cell (Hatch when
-- affordable, else a finished quest, else the quest this round moved). QA Q5: the quest
-- cell shows progress only (claims happen in the quest log, from the garden hub).
function Results:paintPhone(data)
 local values={SCORE=commas(data.score),BEST=commas(data.best),CHAIN="×"..tostring(data.chain or 0)}
 for index,name in ipairs(self.metricNames)do self.metrics[index].Text=values[name]end
 local level=data.level or 2
 local tone=if level==1 then Kit.Color.good elseif level==3 then Kit.Color.danger else Kit.Color.stars
 for index,bar in ipairs(self.diffBars)do bar.BackgroundColor3=tone;bar.BackgroundTransparency=if index<=level then 0 else .75 end
 local q=self.questButton;local w=q.Size.X.Offset
 local hatch=data.canHatch==true
 self.hatch.Visible=hatch;q.Visible=not hatch
 if hatch then
  Kit.setText(self.hatch,if w>=200 then "Hatch "..(data.eggName or "egg")else "Hatch")
 end
 self.questChip.root.Visible=false;self.questIcon.Visible=true
 self.questTarget=nil
 if hatch then
  -- The gold Hatch button takes the cell.
 elseif data.questDone then
  Kit.paint(q,"BackgroundColor3",function()return Kit.color("well"):Lerp(Kit.Color.stars,.06)end);q.BackgroundTransparency=0
  self.questStroke.Thickness,self.questStroke.Transparency=1.5,0;Kit.paint(self.questStroke,"Color","stars")
  self.questIcon.ImageRectOffset=require(script.Parent.DeckAssets).Icon.check;Kit.paint(self.questIcon,"ImageColor3","stars")
  if w<200 then self.questText.Text="Quest done";self.questText.Size=UDim2.fromOffset(w-50,48)
  else self.questText.RichText=true;self.questText.Text=questRich(data.questDone,self.questText.TextSize);self.questChip.set("DONE","gold");self.questChip.root.Visible=true;self.questText.Size=UDim2.fromOffset(w-50-80,48)end;Kit.localizeRich(self.questText)
  Kit.paint(self.questText,"TextColor3","text");Kit.setFontRole(self.questText,"Strong")
 else
  Kit.paint(q,"BackgroundColor3","raised");q.BackgroundTransparency=1
  self.questStroke.Thickness,self.questStroke.Transparency=1,.86;self.questStroke.Color=Color3.new(1,1,1)
  self.questIcon.ImageRectOffset=require(script.Parent.DeckAssets).Icon.quests;Kit.paint(self.questIcon,"ImageColor3","text")
  local quest=data.quest
  self.questText.RichText=true;self.questText.Text=if quest then string.format("%s %d/%d",BallThemes.questText(quest.title or "Quest",self.questText.TextSize),quest.count or 0,quest.target or 0)else "Quests "..(data.questCount or "");Kit.localizeRich(self.questText)
  self.questText.Size=UDim2.fromOffset(w-50,48)
  Kit.paint(self.questText,"TextColor3","text");Kit.setFontRole(self.questText,"Strong")
 end
 if not hatch then self.questText.Position=UDim2.fromOffset(40,0)end
 q.Active=false;q:SetAttribute("AccessibleLabel",if hatch then nil else BallThemes.strip(self.questText.Text))
 if self.focus==4 then self.focus=if hatch then 5 else 1 end
end

-- Onboarding v3 slice E ------------------------------------------------------------------------------------------
Results.TomorrowPhone=42      -- the phone cards give up this much (36 strip + 6)
Results.TomorrowY=472         -- desktop: under the come-back strip
Results.TomorrowButtonsY=536  -- desktop: the buttons under it (the key hints give way)
Results.TomorrowDelay=1       -- in after the count-up
-- QA R2 (architect): the strip never collapses mid-screen. While the results stay up, a nil answer (the nest summary
-- between packets) keeps the last model; a fresh opening starts over (Results:hide clears it).
function Results:tomorrowModel()
 local provider=self.tomorrow
 if type(provider)~="function"then return nil end
 local ok,model=pcall(provider)
 if ok and type(model)=="table"then
  self.lastTomorrow=model
  return model
 end
 return if self.visible then self.lastTomorrow else nil
end
function Results:paintTomorrow(model,opening)
 if not model or self.compact or not self.root then
  if self.tomorrowStrip then self.tomorrowStrip:destroy();self.tomorrowStrip=nil end
  if self.hints and not self.skipHint.Visible then self.hints.Visible=true end
  return
 end
 local Strip=require(script.Parent.TomorrowStrip)
 local strip=self.tomorrowStrip
 if strip and(strip.root.Parent==nil or strip.phone~=self.phone)then strip:destroy();strip=nil end
 if not strip then
  strip=Strip.new(self.body or self.root,{phone=self.phone,wait=not self.phone,source=function()return self:tomorrowModel()end,reduced=Kit.reduced,
   onChip=self:chipHandler()})
  strip.phone=self.phone
  self.tomorrowStrip=strip
 end
 if self.hints then self.hints.Visible=false;self.skipHint.Visible=false end
 if self.phone then
  local width=math.max(240,(self.phoneW or 440)-40)
  strip.root.Position=UDim2.fromOffset(20,(self.cardBottom or 0)+4)
  strip:set(model,width)
 else
  strip.root.Position=UDim2.fromOffset(24,Results.TomorrowY)
  strip:set(model,800)
 end
 if opening then strip:enter(Results.TomorrowDelay,Kit.reduced())end
end

function Results:hide()
 self.lastTomorrow=nil
 if self.inPlace then
  self.visible=false;self.feedback:cancel();self.inPlace:hide();self.host.Parent.Visible=false;return
 end
 if not self.visible then return end
 self.visible=false;self.feedback:cancel();if self.ring then self.ring.hide()end
 self:stopIdle();self.finaleClock=nil
 self:stopFace();if self.root then Peek.hide(self.root)end
 if self.confetti then for _,piece in ipairs(self.confetti)do piece.Visible=false end end
 self.host.Parent.Visible=false
end

-- Left/right through the order; disabled targets are skipped while saving.
function Results:move2D(dx,dy)
 if self.inPlace then return self.inPlace:move(dx,dy)end
 return self:move(if dy~=0 then dy else dx)
end
function Results:move(direction)
 if self.inPlace then return self.inPlace:move(0,direction)end
 if not self.visible then return false end
 local target
 local pending=self.data and self.data.pending
 local order
 if self.phone then order=Results.order(true,self:hatchShown(),self.questTarget~=nil)
 elseif self.compact then order={1,2}
 else order=Results.order(false,self:hatchShown(),false)end
 order=table.clone(order)
 for i=1,#self:stripChips()do table.insert(order,5+i)end
 local at=table.find(order,self.focus)or 1
 local function blocked(index)return pending and(index==1 or index==3 or index==5 or index>=6)end
 local step=at
 repeat
  local nextAt=math.clamp(step+direction,1,#order)
  if nextAt==step then break end
  step=nextAt
 until not blocked(order[step])
 target=if blocked(order[step])then self.focus else order[step]
 if target~=self.focus then self.focus=target;self:paintFocus()
  if self.options.audio then self.options.audio:play("aim",1.1,.35)end
 end
 return true
end
-- First press finishes the count-up; the second acts.
function Results:confirm()
 if not self.visible then return false end
 if self.feedback.active then self.feedback:cancel();self:paintCount(nil);return true end
 self:activate(self.focus);return true
end
function Results:activate(index)
 if self.inPlace then return self.inPlace:activate(index)end
 if index==4 then return end -- display only (QA Q5)
 if index>=6 then
  local strip=self.tomorrowStrip
  if strip and not(self.data and self.data.pending)then strip:activate(index-5)end
  return
 end
 local button=self:target(index);if not button then return end
 if index==5 and not button.Visible then return end
 local state=Kit.buttonState(button);if not state or not state.enabled then return end
 Kit.pulse(button)
 local cb=self.callbacks[({"replay","leave","picker",nil,"hatch"})[index]]
 if cb then cb()end
end
function Results:back()
 if not self.visible then return false end
 self.focus=2;self:paintFocus();self:activate(2);return true
end
-- ── T4 pet peek and T9 Star face ─────────────────────────────────────────────
-- Pure: the peek slot, right of the centre stack, its bottom on the come-back
-- strip's top edge (y 412) and 4 px left of the Goals card (x 576).
Results.PeekSlot=table.freeze({x=496,y=326,w=76,h=86})
-- A miss keeps the centre for "No Stars this time" and the warm line (they reach the
-- Goals card), so the pet droops over the Goals card's top edge (y 124) instead,
-- right of the headline and left of the wallet.
Results.PeekSlotMiss=table.freeze({x=628,y=56,w=80,h=68})
-- Pure: centred text rects the peek keeps clear of ({x,y,w,h} in the 848 frame).
-- items: {{text, size, font, centreY, height}}; `width(text, size, font)` measures.
function Results.peekAvoid(items,width,cx)
 local out={}
 for _,item in ipairs(items)do
  if item[1]and item[1]~=""then
   local w=width(item[1],item[2],item[3])
   table.insert(out,{x=cx-w/2,y=item[4]-item[5]/2,w=w,h=item[5]})
  end
 end
 return out
end
function Results:syncPeek(data)
 if self.phone or self.compact or not self.strip or not self.centre then
  if self.root then Peek.hide(self.root)end
  return false
 end
 local TextService=game:GetService("TextService")
 local function width(text,size,font)return TextService:GetTextSize(text,size,font,Vector2.new(2000,400)).X*1.1 end
 local loss=Results.zeroPayout(data)
 local c=self.centre
 local count=if loss then "" elseif data.pending then "Saving…" else "+"..tostring(data.earned or 0)
 local countSize=math.floor(if data.pending then self.countSize*.5 else self.countSize)
 local unitText=if loss then "" else self.unit.Text
 local items={
  {count,countSize,Enum.Font.BuilderSansExtraBold,c.countY,countSize*1.2},
  {unitText,self.unit.TextSize,Enum.Font.BuilderSansExtraBold,self.unit.Position.Y.Offset,self.unit.TextSize+8},
 }
 if loss and self.missText then table.insert(items,{self.missText.Text,self.missText.TextSize,Enum.Font.BuilderSansBold,self.missText.Position.Y.Offset+22,44})end
 if loss and self.warmText then table.insert(items,{self.warmText.Text,self.warmText.TextSize,Enum.Font.BuilderSansMedium,self.warmText.Position.Y.Offset+12,24})end
 local avoid=Results.peekAvoid(items,width,c.cx)
 local w=self.wallet.root
 table.insert(avoid,{x=w.Position.X.Offset-w.Size.X.Offset,y=w.Position.Y.Offset,w=w.Size.X.Offset,h=w.Size.Y.Offset})
 -- The headline banner (rotated 3 degrees: 8 px of slack above and below).
 local banner=self.headline.root
 table.insert(avoid,{x=c.cx-banner.Size.X.Offset/2,y=banner.Position.Y.Offset-banner.Size.Y.Offset/2-8,w=banner.Size.X.Offset,h=banner.Size.Y.Offset+16})
 local slot=if loss then Results.PeekSlotMiss else Results.PeekSlot
 local z=if loss then self.goalsCard.ZIndex else self.strip.ZIndex
 return Peek.show(self.root,{rect=slot,avoid=avoid,align="center",key="results",z=z})
end

local FaceInk=Color3.fromHex("#3B2608")
local FaceCheek=Color3.fromHex("#FF7A8C")
Results.FaceYaw=40 -- the face hides past 40 degrees of yaw (or planar turn)
-- Pure: the face turn (-180..180) for a Star spin in degrees; nil hides the face.
function Results.faceTurn(degrees)
 local w=((degrees or 0)+180)%360-180
 if math.abs(w)>Results.FaceYaw then return nil end
 return w
end
-- Vector face over the C.star hero (no image needed): eyes with glints, a smile of
-- three rounded bars, pink cheeks. Under 20 px: nil (plain Star).
function Results.buildStarFace(star,size)
 if size<20 then return nil end
 local face=Kit.frame(star.root,"StarFace",nil,UDim2.fromScale(.5,.5),UDim2.fromScale(1,1))
 face.AnchorPoint=Vector2.new(.5,.5);face.ZIndex=star.viewport.ZIndex+2
 local api={face=face,eyes={},size=size,closed=false,look=false,turn=0,nextBlink=os.clock()+3+2*math.random()}
 local function blob(parent,name,x,y,w,h,color,transparency,z)
  local f=Kit.frame(parent,name,nil,UDim2.fromScale(x,y),UDim2.fromScale(w,h),999)
  f.AnchorPoint=Vector2.new(.5,.5);f.BackgroundTransparency=transparency or 0;f.BackgroundColor3=color;f.ZIndex=face.ZIndex+(z or 1)
  return f
 end
 local t=math.max(2,math.floor(size*.03+.5))
 for side=-1,1,2 do
  blob(face,"Cheek",.5+side*.21,.62,.11,.07,FaceCheek,.42,1)
  local eye=blob(face,"Eye",.5+side*.11,.52,.11,.17,FaceInk,0,2)
  blob(eye,"Glint",.36,.3,.34,.26,Color3.new(1,1,1),0,3)
  table.insert(api.eyes,eye)
  local arm=Kit.frame(face,"SmileSide",nil,UDim2.fromScale(.5+side*.05,.645),UDim2.new(.065,0,0,t),999)
  arm.AnchorPoint=Vector2.new(.5,.5);arm.BackgroundTransparency=0;arm.BackgroundColor3=FaceInk;arm.Rotation=side*-35;arm.ZIndex=face.ZIndex+2
 end
 local base=Kit.frame(face,"Smile",nil,UDim2.fromScale(.5,.665),UDim2.new(.06,0,0,t),999)
 base.AnchorPoint=Vector2.new(.5,.5);base.BackgroundTransparency=0;base.BackgroundColor3=FaceInk;base.ZIndex=face.ZIndex+2
 -- Eye states, built once: open / closed, ahead / watching the count (down).
 api.open,api.shut=UDim2.fromScale(.11,.17),UDim2.fromScale(.11,.025)
 api.ahead={UDim2.fromScale(.39,.52),UDim2.fromScale(.61,.52)}
 api.down={UDim2.fromScale(.4,.555),UDim2.fromScale(.6,.555)}
 return api
end
function Results:stepFace(now)
 local f,star=self.starFace,self.star
 if not f or not star or not self.visible then return end
 local turn=Results.faceTurn(if star.has3D then star.yaw else star.planar)
 local show=turn~=nil and star.mode~="glass"
 if f.face.Visible~=show then f.face.Visible=show end
 if not show then return end
 -- 3D token: the face slides and narrows with the yaw (2D: the root rotation carries it).
 local q=if star.has3D then math.floor(turn+.5)else 0
 if q~=f.turn then
  f.turn=q;local r=math.rad(q)
  f.face.Position=UDim2.new(.5,math.sin(r)*f.size*.3,.5,0);f.face.Size=UDim2.fromScale(math.cos(r),1)
 end
 local reduced=Kit.reduced()or(type(self.options.reduce)=="function"and self.options.reduce()==true)
 if not reduced and now>=f.nextBlink then f.blinkUntil=now+.13;f.nextBlink=now+3+2*math.random()end
 local closed=not reduced and now<(f.blinkUntil or 0)
 local look=self.feedback.active==true
 if closed~=f.closed or look~=f.look then
  f.closed,f.look=closed,look
  for index,eye in ipairs(f.eyes)do
   eye.Size=if closed then f.shut else f.open
   eye.Position=if look then f.down[index]else f.ahead[index]
  end
 end
end
function Results:startFace()
 if not self.starFace or self.compact then return end
 self.faceStep=self.faceStep or function(now)self:stepFace(now)end
 Peek.subscribe("StarFace",self.faceStep)
end
function Results:stopFace()Peek.unsubscribe("StarFace")end

return Results
