-- Weekly Daily egg pips (Fable WEEKLY-DAILY-EGG "Where it shows", "Revised 12-03"; FeatureFlags.DeckDailyEgg): five dots
-- and a line, on the picker's Daily button and on the Daily results card of the round that counted today. Phone rule:
-- 10 px dots, 6 px gaps, 13 pt text, one line; no room for the text = the pips alone (never under 13 pt).
-- Pure first (scripts/DailyEggPips.spec.lua): the picker's model, the results card's model, the text that fits. Then the
-- drawer: plain instances (no DeckKit), so the picker and the results card share it.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Copy=require(Shared:WaitForChild("UICopy"))
local Pips={}
Pips.Dot=10
Pips.Gap=6
Pips.TextGap=8
Pips.TextSize=13
Pips.Height=16
Pips.Fill=Color3.fromHex("#FFD86B")  -- a filled day (the deck's gold)
Pips.Gold=Color3.fromHex("#F0B429")  -- the 5th day's sweep
Pips.Empty=Color3.new(1,1,1)
Pips.EmptyAlpha=.72                  -- an empty pip's transparency
-- The sounds (Fable owns audio; existing cues only) and the delay after the last stamp (or the headline on a miss).
Pips.Cue=table.freeze({day={"deck_tidy_relight",.30},fifth={"deck_stamp_3",.50},chord={"deck_stamp_perfect",.45},
	chordAfter=.30,after=.30,perfectHold=.9})

local function bankLimit()
	local ok,Daily=pcall(require,Shared:WaitForChild("DeckDaily"))
	return if ok and type(Daily)=="table"and Daily.EggBank then Daily.EggBank else 3
end
local function count(v,low,high)
	local n=math.floor(tonumber(v)or 0)
	return math.clamp(n,low,high)
end

-- The pips' width for `need` dots.
function Pips.width(need)need=need or 5;return need*Pips.Dot+math.max(0,need-1)*Pips.Gap end

-- The picker (snapshot `dailyEgg` = {days, need, granted, banked}): {days, need, banked, key, text} or nil (switch off).
-- key: tileFull with a full bank, tileDone once this week's egg is earned, else tile with the count.
function Pips.model(dailyEgg)
	if type(dailyEgg)~="table"then return nil end
	local need=count(dailyEgg.need or 5,1,7)
	local days=count(dailyEgg.days,0,need)
	local banked=count(dailyEgg.banked,0,255)
	local key=if banked>=bankLimit()then "deck.daily.egg.tileFull"elseif dailyEgg.granted==true then "deck.daily.egg.tileDone"else "deck.daily.egg.tile"
	return {days=days,need=need,banked=banked,key=key,text=Copy.get(key,{count=days})}
end

-- The results card (the round's saved receipt `reward.dailyEgg` = {days, need, earned, banked}; only on the round that
-- counted today). block: RackShop.dailyBlock(state) when an egg is banked ("rest" | "full" | "notReady" | nil).
-- -> {days, need, earned, text, short, go (the "Hatch it" button), wait (its plain line instead)} or nil.
function Pips.result(reward,block)
	local e=type(reward)=="table"and reward.dailyEgg or nil
	if type(e)~="table"then return nil end
	local need=count(e.need or 5,1,7)
	local days=count(e.days,1,need)
	local out={days=days,need=need,earned=e.earned==true}
	if out.earned then
		out.text=Copy.get("deck.daily.egg.earned")
		out.short=Copy.get("deck.daily.egg.go")
		-- the button only when the egg can be hatched now; else the plain line (no button that leads to a refusal)
		if block==nil then out.go=Copy.get("deck.daily.egg.go")
		elseif block=="full"then out.wait=Copy.get("deck.daily.egg.saved")
		else out.wait=Copy.get("deck.daily.egg.wait")end
	else
		out.text=Copy.get("deck.daily.egg.progress",{count=days})
		out.short=Copy.get("deck.daily.egg.tile",{count=days})
	end
	return out
end

-- The first of `candidates` that fits beside the pips in `width` (measure(text, size) -> its width), or nil: pips only.
function Pips.fit(width,need,candidates,measure)
	local room=width-Pips.width(need)-Pips.TextGap
	for _,text in ipairs(candidates or {})do
		if type(text)=="string"and text~=""and measure(text,Pips.TextSize)<=room then return text end
	end
	return nil
end

-- When the new pip stamps in on the results card: `after` s after the last stamp's thunk (stampAt + (n - 1) * gap), or
-- after the headline on a miss (n = 0: stampAt alone). A three-stamp round that is also the 5th day holds 0.9 s more
-- (its perfect chord has just played) and plays only the stamp cue.
function Pips.stampDelay(stamps,stampAt,stampGap,fifth)
	local n=0
	if type(stamps)=="table"and stamps.goals then for _,k in ipairs({"goals","tidy","sharp"})do if stamps[k]then n+=1 end end end
	local at=(stampAt or .55)+math.max(0,n-1)*(stampGap or .35)+Pips.Cue.after
	local perfect=n==3
	if perfect and fifth then at+=Pips.Cue.perfectHold+(stampGap or .35)end
	return at,perfect
end

-- ── The drawer ───────────────────────────────────────────────────────────────────────────────────────────────────────
local BOLD=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.Bold)
local Row={};Row.__index=Row
-- A row of `need` dots and a label in `parent` at (x, y), `width` wide. props: {zIndex, name, align = "left"|"center"}.
function Pips.new(parent,x,y,width,props)
	props=props or {}
	local root=Instance.new("Frame");root.Name=props.name or "DailyEggPips";root.BackgroundTransparency=1;root.BorderSizePixel=0
	root.Position=UDim2.fromOffset(x,y);root.Size=UDim2.fromOffset(width,Pips.Height);root.ZIndex=props.zIndex or(parent.ZIndex+3)
	root.Visible=false;root.Parent=parent
	local label=Instance.new("TextLabel");label.Name="Line";label.BackgroundTransparency=1;label.BorderSizePixel=0;label.FontFace=BOLD
	label.TextSize=Pips.TextSize;label.TextColor3=Color3.new(1,1,1);label.TextXAlignment=Enum.TextXAlignment.Left;label.TextWrapped=false
	label.TextTruncate=Enum.TextTruncate.AtEnd;label.ZIndex=root.ZIndex+1;label.Text="";label.Parent=root
	return setmetatable({root=root,label=label,dots={},width=width,align=props.align or "left"},Row)
end
function Row:place(x,y,width)
	self.width=width or self.width
	self.root.Position=UDim2.fromOffset(x,y);self.root.Size=UDim2.fromOffset(self.width,Pips.Height)
end
-- Draw `filled` of `need` dots (gold: the 5th day's colour) and `text` (nil: the pips alone).
function Row:set(need,filled,text,gold)
	need=need or 5
	for i=#self.dots+1,need do
		local d=Instance.new("Frame");d.Name="Pip"..i;d.BorderSizePixel=0;d.Size=UDim2.fromOffset(Pips.Dot,Pips.Dot);d.ZIndex=self.root.ZIndex+1
		local c=Instance.new("UICorner");c.CornerRadius=UDim.new(1,0);c.Parent=d
		local s=Instance.new("UIScale");s.Parent=d
		d.Parent=self.root;self.dots[i]={frame=d,scale=s}
	end
	for i=need+1,#self.dots do self.dots[i].frame.Visible=false end
	local pipsW=Pips.width(need)
	local textW=if text then math.min(self.width-pipsW-Pips.TextGap,math.ceil(game:GetService("TextService"):GetTextSize(text,Pips.TextSize,Enum.Font.BuilderSansBold,Vector2.new(1000,40)).X)+2)else 0
	local total=pipsW+(if text then Pips.TextGap+textW else 0)
	local x0=if self.align=="center"then math.max(0,math.floor((self.width-total)/2))else 0
	for i=1,need do
		local d=self.dots[i].frame
		d.Visible=true;d.Position=UDim2.fromOffset(x0+(i-1)*(Pips.Dot+Pips.Gap),math.floor((Pips.Height-Pips.Dot)/2))
		self:paint(i,i<=filled,gold)
	end
	self.label.Visible=text~=nil;self.label.Text=text or ""
	self.label.Position=UDim2.fromOffset(x0+pipsW+Pips.TextGap,0);self.label.Size=UDim2.fromOffset(math.max(0,if self.align=="center"then textW else self.width-pipsW-Pips.TextGap),Pips.Height) -- Studio check: a left row gets all its room (the desktop picker's boosted text was cut at the measured width)
	self.label.TextColor3=if gold then Pips.Fill else Color3.new(1,1,1)
	self.root:SetAttribute("Days",filled);self.root:SetAttribute("Need",need);self.root:SetAttribute("Line",text)
end
function Row:paint(i,on,gold)
	local d=self.dots[i];if not d then return end
	d.frame.BackgroundColor3=if on then(if gold then Pips.Gold else Pips.Fill)else Pips.Empty
	d.frame.BackgroundTransparency=if on then 0 else Pips.EmptyAlpha
end
-- The new pip stamps in (a pop from 1.6), or every pip sweeps gold on the 5th day (one after another, 0.06 s apart).
function Row:stamp(index,gold,reduced)
	local Tween=game:GetService("TweenService")
	local function pop(i)
		local d=self.dots[i];if not d then return end
		self:paint(i,true,gold)
		if reduced then return end
		d.scale.Scale=1.6
		Tween:Create(d.scale,TweenInfo.new(.18,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
	end
	if gold then
		for i=1,#self.dots do
			if reduced then pop(i)else task.delay((i-1)*.06,function()if self.root.Parent then pop(i)end end)end
		end
	else pop(index)end
end
function Row:destroy()self.root:Destroy()end
Pips.Row=Row
return Pips
