-- Days together on the client (retention slice 6, SLICE6-PLAN 4; Fable's calls 4 and 5). Snapshot-driven: it reads
-- `public.days` only (no key: nothing shows) and never the switch. Three pieces:
--   the chip   a heart and "Day {n}" in the pet focus header (under the pet's name card, right edge; deps.header)
--   the pop    the day's first tick (`ticked`), once a session: "♥ Day {n}!" over the pet for 3 s ("I missed you!" first
--              after a gap of two or more game days), the stamp's tick as the chime until Fable's lands; a tap opens the card
--   the card   the big Day {n} and "Days with {pet}", "This week's stamps" with the seven pips (no count of their own),
--              the next milestone with a thin bar from the last one, and one line
-- Pure rules (DaysClient.model, .chip, .cardModel, .celebrate, .giftLine) are covered by scripts/Retention6.spec.lua.
-- The retention Comeback slice (artifacts/handoff-2026-12/PLAN-RETENTION.md; Fable's brief FABLE-BRIEFS-RETENTION 1.1-1.3),
-- only while Onboard `comeback` is on (ComeBack.on; off, all of it stays away and the rest is today):
--   the HUD chip  "♥ Day 5" (under 600 px of top bar "♥ 5") at the right end of the free top bar (the garden has no Stars
--                 capsule to sit beside), cream, 28 px on a narrow bar and 32 px else, a 44 px touch target; a tap opens
--                 the card. Up only in a free garden (deps.free) after "You're all set!" (TeachMarks `done`). On the day's
--                 first tick it shows yesterday's number until the pet's pop counts up, then pops 1 -> 1.25 -> 1 in .35 s
--                 as the number rolls (no second sound). Reduced Motion: no scale.
--   the card      its one line is ComeBack.pick's (the same words as the rail line)
--   the goodbye   Days.goodbye(text) (CoachCards, as the Tomorrow line shows): the pet waves (PetHelloPose.wave; Reduced
--                 Motion: no wave), a bubble with the same words over it for 5 s, one soft TipChime
-- Day 14's Outfit Egg: public.days.eggs.outfit / paid.outfit14 (the server sends them only while its gate is on).
local Shared=game:GetService("ReplicatedStorage").Shared
local UICopy=require(Shared.UICopy)
local Stamp=require(Shared.StampCard)
local Days={}
Days.PopSeconds=3
Days.Milestones=table.freeze({{day=3,kind="toy"},{day=7,kind="paint"},{day=14,kind="outfit"}}) -- the Comeback slice adds day 14
Days.PaidKey=table.freeze({toy="toy3",paint="paint7",outfit="outfit14"})
Days.Heart="♥"
-- The pop's chime: ONE place to swap it. A sound name played through the client's audio (BoardAudio's ids), or an
-- "rbxassetid://..." id played as a Sound. Fable's two-note chime, uploaded 2026-12-13 (asset 121366958854196, levelled at .28).
Days.Chime={sound="rbxassetid://121366958854196",volume=.28} -- Fable's two-note chime (assets/audio/custom/egg_drop_days_chime.wav)
Days.Color=table.freeze({cream=Color3.fromHex("#FFF4DC"),ink=Color3.fromHex("#15143A"),heart=Color3.fromHex("#FF6F91"),
	soft=Color3.fromHex("#6B6A8A"),bar=Color3.fromHex("#FFC14D"),well=Color3.fromHex("#E9E1CC")})

local function count(v)return if type(v)=="number"and v==v and v>=0 and v%1==0 then v else 0 end

-- ── Pure ─────────────────────────────────────────────────────────────────────────────────────────────────────────
-- The checked view of public.days, or nil (no key, junk).
function Days.model(snapshot)
	local d=type(snapshot)=="table"and snapshot.days or nil
	if type(d)~="table"or count(d.n)<1 then return nil end
	local nextM=nil
	if type(d.next)=="table"and count(d.next.day)>0 and type(d.next.kind)=="string"then nextM={day=d.next.day,kind=d.next.kind}end
	local eggs=type(d.eggs)=="table"and d.eggs or {}
	return{n=d.n,today=d.today==true,ticked=d.ticked==true,missed=d.missed==true,next=nextM,
		eggs={toy=count(eggs.toy),paint=count(eggs.paint),outfit=count(eggs.outfit)},stampEgg=d.stampEgg==true,
		paid=type(d.paid)=="table"and{toy3=d.paid.toy3==true,paint7=d.paid.paint7==true,outfit14=d.paid.outfit14==true}
			or{toy3=false,paint7=false,outfit14=false}}
end
function Days.chip(model)
	if not model then return nil end
	return Days.Heart.." "..UICopy.get("days.chip",{n=model.n})
end
-- Celebrate now? This session's first tick, once (session = {celebrated = bool}).
function Days.celebrate(model,session)
	return model~=nil and model.ticked and not(type(session)=="table"and session.celebrated)
end
-- The milestone this tick reached and paid ("Day 3 gift: a free Toy Egg! It's at the egg machine."), or nil.
function Days.giftLine(model)
	if not model or not model.ticked then return nil end
	for _,m in ipairs(Days.Milestones)do
		local paid=model.paid[Days.PaidKey[m.kind]]==true
		if model.n==m.day and paid and(model.eggs[m.kind]or 0)>=1 then
			return UICopy.get("days.eggReady",{day=m.day,gift=UICopy.get("days.gift."..m.kind)})
		end
	end
	return nil
end
-- The card: {title, sub, stamps = {label, pips = {7 bools}}, next = {text, progress}?, line}. `line` (the Comeback
-- slice: ComeBack.pick's words) replaces the card's own line when given.
function Days.cardModel(model,petName,stamps,line)
	if not model then return nil end
	local onCard=Stamp.onCard(stamps)
	local pips={}
	for i=1,Stamp.Length do pips[i]=i<=onCard end
	local out={title=UICopy.get("days.title",{n=model.n}),
		sub=if type(petName)=="string"and petName~=""then UICopy.get("days.sub",{pet=petName})else UICopy.get("days.subPlain"),
		stamps={label=UICopy.get("days.stamps"),pips=pips}}
	if model.next then
		local last=0
		for _,m in ipairs(Days.Milestones)do if m.day<model.next.day and m.day>last then last=m.day end end
		local span=math.max(1,model.next.day-last)
		out.next={text=UICopy.get("days.next",{day=model.next.day,gift=UICopy.get("days.gift."..model.next.kind)}),
			progress=math.clamp((model.n-last)/span,0,1),kind=model.next.kind}
		out.line=UICopy.get("days.line",{next=model.n+1})
	else
		out.line=UICopy.get("days.lineAll")
	end
	if type(line)=="string"and line~=""then out.line=line;out.picked=true end
	return out
end
-- ── The Comeback slice: the HUD chip's pure rules ────────────────────────────────────────────────────────────────
Days.Hud=table.freeze({narrowBar=600,phone=28,desktop=32,hit=44,gutter=8,pad=12,text=table.freeze({phone=15,desktop=17}),
	pop=1.25,popSeconds=.35,every=.25})
-- The chip's words on a top bar `barW` px wide: "♥ Day 5", or "♥ 5" under 600 px. nil for no count.
function Days.hudText(n,barW)
	if count(n)<1 then return nil end
	if type(barW)=="number"and barW>0 and barW<Days.Hud.narrowBar then return Days.Heart.." "..tostring(n)end
	return Days.Heart.." "..UICopy.get("days.hud",{n=n})
end
-- The number it shows: yesterday's while today's pop is still owed (it rolls up as the pop counts), else n.
function Days.hudNumber(model,session)
	if not model then return nil end
	if Days.celebrate(model,session)or(type(session)=="table"and session.counting)then return math.max(1,model.n-1)end
	return model.n
end
-- Is it up? s = {on (ComeBack.on), model, graduated (TeachMarks done), free (a free garden: no round, hatch, menu,
-- Dress up or focus)}.
function Days.hudShown(s)
	return type(s)=="table"and s.on==true and s.model~=nil and s.graduated==true and s.free==true
end
-- Past "You're all set!" (the save's TeachMarks `done`)? An unreadable mask: no.
function Days.graduated(snapshot)
	if type(snapshot)~="table"then return false end
	local ok,done=pcall(function()return require(Shared.TeachMarks).graduated(snapshot.teachMask)end)
	return ok and done==true
end

-- ── View ─────────────────────────────────────────────────────────────────────────────────────────────────────────
local function make(class,parent,props)
	local o=Instance.new(class)
	for k,v in pairs(props or {})do o[k]=v end
	o.Parent=parent
	return o
end
local function round(o,r)make("UICorner",o,{CornerRadius=r or UDim.new(1,0)})end
local function text(parent,name,size,color,props)
	local l=make("TextLabel",parent,{Name=name,BackgroundTransparency=1,Font=Enum.Font.FredokaOne,TextSize=size,TextColor3=color,
		TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Center})
	for k,v in pairs(props or {})do l[k]=v end
	return l
end

local Client={};Client.__index=Client
-- deps: subscribe(fn) -> stop (the owner snapshot), gui() -> PlayerGui, header() -> the focus panel Frame or nil,
-- petRoot() -> the companion's root BasePart or nil, petName() -> string?, free() (the garden is free for the pop),
-- chime() (optional), event(name) (optional: "DaysCardOpened"), reduced() (optional).
-- The Comeback slice: deps.heartbeat (optional, specs) drives the HUD chip (default RunService.Heartbeat).
function Days.mount(deps)
	local self=setmetatable({d=deps,session={celebrated=false},model=nil,snapshot=nil},Days.Client)
	Days.current=self
	self.stop=deps.subscribe(function(state)
		local ok,problem=pcall(self.sync,self,state)
		if not ok then warn("[Days] sync: "..tostring(problem))end
	end)
	pcall(function()
		self.hudBeat=(deps.heartbeat or game:GetService("RunService").Heartbeat):Connect(function()
			local ok,problem=pcall(self.stepHud,self)
			if not ok and not self.hudWarned then self.hudWarned=true;warn("[Days] hud: "..tostring(problem))end
		end)
	end)
	return self
end
-- The mounted client (one a session), for CoachCards and the rail line's tap.
function Days.openCard()
	local c=Days.current
	if not c or c.destroyed then return false end
	c:openCard()
	return true
end
function Days.goodbye(text)
	local c=Days.current
	if not c or c.destroyed or type(text)~="string"then return false end
	return c:goodbye(text)
end
Days.Client=Client
function Client:sync(state)
	self.snapshot=state
	self.model=Days.model(state)
	self:paintChip()
	if Days.celebrate(self.model,self.session)then self:tryPop()end
end
function Client:paintChip()
	local header=self.d.header and self.d.header()
	local label=Days.chip(self.model)
	if not label or typeof(header)~="Instance"then
		if self.chip then self.chip.Visible=false end
		return
	end
	if not self.chip or self.chip.Parent~=header then
		if self.chip then self.chip:Destroy()end
		local chip=make("TextButton",header,{Name="DaysChip",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,0,74),
			Size=UDim2.fromOffset(84,26),BackgroundColor3=Days.Color.cream,AutoButtonColor=true,Text="",ZIndex=8})
		round(chip)
		make("UIStroke",chip,{Color=Days.Color.ink,Thickness=1.5,Transparency=.4})
		text(chip,"Label",15,Days.Color.ink,{Size=UDim2.fromScale(1,1),ZIndex=9,AutoLocalize=false})
		chip.Activated:Connect(function()self:openCard()end)
		self.chip=chip
	end
	self.chip.Label.Text=label
	self.chip.Visible=true
end
-- The pop waits for a free garden (no menu, card, round), then plays once.
function Client:tryPop()
	if self.popping or self.session.celebrated then return end
	self.popping=true
	task.spawn(function()
		local waited=0
		local function free()
			if self.d.free==nil then return true end
			local okFree,isFree=pcall(self.d.free)
			return okFree and isFree==true
		end
		while waited<120 and not free()do task.wait(.5);waited+=.5 end
		self.popping=false
		-- still not free after 2 min: the next snapshot tries again (never over a menu or a round)
		if not free()then return end
		if self.session.celebrated or not self.model or not self.model.ticked then return end
		self.session.celebrated=true
		-- slice G2 code review 2: a join that plays a growth moment (stages land on the Days milestone days 3 and 7) has
		-- no "Day n!" pop; the gift line still comes, after the growth card closes. Off: owed() is false, today's pop.
		if Days.growthOwed()then
			local model=self.model
			local held=0
			while held<Days.GrowthWait and(Days.growthOwed()or not free())do task.wait(.5);held+=.5 end
			local gift=Days.giftLine(model)
			if gift and self.d.toast then pcall(self.d.toast,gift)end
			return
		end
		self.session.counting=true -- the Comeback slice: the HUD chip holds yesterday's number until the pop counts
		local ok,problem=pcall(self.pop,self)
		self.session.counting=nil
		if not ok then warn("[Days] pop: "..tostring(problem))end
	end)
end
-- Slice G2: GrowClient.owed() (my pet's growth moment is owed, playing or its card up), pcall'd; false when absent.
Days.GrowthWait=600
function Days.growthOwed()
	local ok,owed=pcall(function()return require(script.Parent.GrowClient).owed()end)
	return ok and owed==true
end
function Client:pop()
	local gui=self.d.gui and self.d.gui()
	if typeof(gui)~="Instance"then return end
	local model=self.model
	local root=self.d.petRoot and self.d.petRoot()
	local board
	if typeof(root)=="Instance"then
		board=make("BillboardGui",gui,{Name="DaysPop",Adornee=root,Size=UDim2.fromOffset(150,44),StudsOffset=Vector3.new(0,3.2,0),
			AlwaysOnTop=true,LightInfluence=0,MaxDistance=120,Active=true,ResetOnSpawn=false})
	else
		local screen=make("ScreenGui",gui,{Name="DaysPop",ResetOnSpawn=false,DisplayOrder=15})
		board=make("Frame",screen,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,90),Size=UDim2.fromOffset(150,44),BackgroundTransparency=1})
	end
	local button=make("TextButton",board,{Name="Pop",Size=UDim2.fromScale(1,1),BackgroundColor3=Days.Color.cream,Text="",AutoButtonColor=true})
	round(button)
	make("UIStroke",button,{Color=Days.Color.heart,Thickness=2})
	local label=text(button,"Label",20,Days.Color.ink,{Size=UDim2.fromScale(1,1),AutoLocalize=false})
	local scale=make("UIScale",button,{Scale=if self.d.reduced and self.d.reduced()then 1 else .6})
	button.Activated:Connect(function()self:openCard()end)
	local missed=model.missed
	label.Text=if missed then UICopy.get("days.missed")else Days.Heart.." "..UICopy.get("days.pop",{n=math.max(1,model.n-1)})
	if self.d.chime then pcall(self.d.chime)end
	local started=os.clock()
	local counted=false
	while board.Parent and os.clock()-started<Days.PopSeconds+(if missed then 1.5 else 0)do
		local t=os.clock()-started
		scale.Scale=math.min(1,.6+t*2)
		if missed and t>=1.5 and not counted then
			counted=true;label.Text=Days.Heart.." "..UICopy.get("days.pop",{n=model.n})
			if self.d.chime then pcall(self.d.chime)end
			self:hudPop() -- the Comeback slice: the HUD chip counts up with the pet (no second sound)
		elseif not missed and t>=.6 and not counted then
			counted=true;label.Text=Days.Heart.." "..UICopy.get("days.pop",{n=model.n})
			self:hudPop()
		end
		task.wait()
	end
	local root2=board:FindFirstAncestorOfClass("ScreenGui")or board
	root2:Destroy()
	local gift=Days.giftLine(model)
	if gift and self.d.toast then pcall(self.d.toast,gift)end
end
function Client:openCard()
	if self.card and self.card.Parent then return end
	local gui=self.d.gui and self.d.gui()
	-- the Comeback slice: the card's line is the picker's (the rail's words), while it is on
	local picked=nil
	if self:comeBackOn()then
		local ok,line=pcall(function()return require(script.Parent.ComeBack).cardLine(self.snapshot,workspace:GetServerTimeNow())end)
		picked=if ok then line else nil
	end
	local spec=Days.cardModel(self.model,self.d.petName and self.d.petName(),self.snapshot and self.snapshot.stamps,picked)
	if typeof(gui)~="Instance"or not spec then return end
	local tall=if spec.picked then 16 else 0 -- a picked line may take two lines
	if self.d.event then pcall(self.d.event,"DaysCardOpened")end
	local screen=make("ScreenGui",gui,{Name="DaysCard",ResetOnSpawn=false,DisplayOrder=30,IgnoreGuiInset=true})
	self.card=screen
	local shade=make("TextButton",screen,{Name="Shade",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.55,Text="",AutoButtonColor=false})
	shade.Activated:Connect(function()screen:Destroy()end)
	local panel=make("Frame",screen,{Name="Panel",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(300,262+tall),
		BackgroundColor3=Days.Color.cream,Active=true})
	round(panel,UDim.new(0,18))
	make("UIStroke",panel,{Color=Days.Color.ink,Thickness=2})
	text(panel,"Heart",28,Days.Color.heart,{Position=UDim2.fromOffset(0,10),Size=UDim2.new(1,0,0,30),Text=Days.Heart,AutoLocalize=false})
	text(panel,"Title",34,Days.Color.ink,{Position=UDim2.fromOffset(0,38),Size=UDim2.new(1,0,0,38),Text=spec.title,AutoLocalize=false})
	text(panel,"Sub",15,Days.Color.soft,{Position=UDim2.fromOffset(0,76),Size=UDim2.new(1,0,0,20),Text=spec.sub,AutoLocalize=false})
	text(panel,"StampsLabel",13,Days.Color.soft,{Position=UDim2.fromOffset(18,104),Size=UDim2.new(1,-36,0,18),Text=spec.stamps.label,
		TextXAlignment=Enum.TextXAlignment.Left,AutoLocalize=false})
	for i,on in ipairs(spec.stamps.pips)do
		local pip=make("Frame",panel,{Name="Pip"..i,Position=UDim2.fromOffset(18+(i-1)*38,126),Size=UDim2.fromOffset(28,28),
			BackgroundColor3=if on then Days.Color.bar else Days.Color.well})
		round(pip)
	end
	if spec.next then
		text(panel,"Next",15,Days.Color.ink,{Position=UDim2.fromOffset(18,164),Size=UDim2.new(1,-36,0,20),Text=spec.next.text,
			TextXAlignment=Enum.TextXAlignment.Left,AutoLocalize=false})
		local track=make("Frame",panel,{Name="Track",Position=UDim2.fromOffset(18,188),Size=UDim2.new(1,-36,0,6),BackgroundColor3=Days.Color.well})
		round(track)
		local fill=make("Frame",track,{Name="Fill",Size=UDim2.fromScale(spec.next.progress,1),BackgroundColor3=Days.Color.bar})
		round(fill)
	end
	text(panel,"Line",14,Days.Color.soft,{Position=UDim2.fromOffset(18,200),Size=UDim2.new(1,-36,0,20+tall),Text=spec.line,TextWrapped=true,AutoLocalize=false})
	local close=make("TextButton",panel,{Name="Close",AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-10),Size=UDim2.fromOffset(120,30),
		BackgroundColor3=Days.Color.ink,TextColor3=Days.Color.cream,Font=Enum.Font.FredokaOne,TextSize=16,Text=UICopy.get("days.close"),AutoLocalize=false})
	round(close)
	close.Activated:Connect(function()screen:Destroy()end)
end
-- ── The Comeback slice: the HUD chip and the goodbye ───────────────────────────────────────────────────────────
function Client:comeBackOn()
	if self.d.comeBack~=nil then local ok,on=pcall(self.d.comeBack);return ok and on==true end
	local ok,on=pcall(function()return require(script.Parent.ComeBack).on()end)
	return ok and on==true
end
function Client:freeNow()
	if self.d.free==nil then return true end
	local ok,free=pcall(self.d.free)
	return ok and free==true
end
-- Per frame (throttled to Days.Hud.every): show, hide and lay out the HUD chip; a pop still owed is tried again here.
function Client:stepHud()
	if self.destroyed then return end
	local now=os.clock()
	if self.hudAt and now-self.hudAt<Days.Hud.every then return end
	self.hudAt=now
	local on=self:comeBackOn()
	local shown=on and Days.hudShown({on=on,model=self.model,graduated=Days.graduated(self.snapshot),free=self:freeNow()and not Days.growthOwed()}) -- Code review comeback: the chip never sits over the G2 growth card
	if not shown then
		if self.hud then self.hud.gui.Enabled=false end
		return
	end
	if Days.celebrate(self.model,self.session)and not self.popping then self:tryPop()end
	self:paintHud()
	if self.hud then self.hud.gui.Enabled=true end
end
function Client:paintHud()
	local gui=self.d.gui and self.d.gui()
	if typeof(gui)~="Instance"then return end
	local h=self.hud
	if not h or not h.gui.Parent then
		if h then pcall(function()h.gui:Destroy()end)end
		local screen=make("ScreenGui",gui,{Name="DaysHud",ResetOnSpawn=false,DisplayOrder=99,ScreenInsets=Enum.ScreenInsets.TopbarSafeInsets,
			ClipToDeviceSafeArea=true,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,Enabled=false})
		local hit=make("TextButton",screen,{Name="DaysChip",AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-Days.Hud.gutter,.5,0),
			BackgroundTransparency=1,Text="",AutoButtonColor=false,Selectable=false})
		local pill=make("Frame",hit,{Name="Pill",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),BackgroundColor3=Days.Color.cream,Active=false})
		round(pill)
		make("UIStroke",pill,{Color=Days.Color.ink,Thickness=1.5,Transparency=.4})
		local scale=make("UIScale",pill,{Scale=1})
		local label=text(pill,"Label",17,Days.Color.ink,{Size=UDim2.fromScale(1,1),RichText=true,AutoLocalize=false})
		hit.Activated:Connect(function()self:openCard()end)
		h={gui=screen,hit=hit,pill=pill,scale=scale,label=label}
		self.hud=h
	end
	local inset=game:GetService("GuiService").TopbarInset
	local barW,barH=inset.Width,inset.Height
	local narrow=barW>0 and barW<Days.Hud.narrowBar
	local words=Days.hudText(Days.hudNumber(self.model,self.session),barW)
	if not words then return end
	local height=if narrow then Days.Hud.phone else Days.Hud.desktop
	if barH>0 then height=math.min(height,math.max(20,barH-4))end
	local size=if narrow then Days.Hud.text.phone else Days.Hud.text.desktop
	local key=words.."|"..height.."|"..size
	if h.key==key then return end
	h.key=key
	local w=math.ceil(game:GetService("TextService"):GetTextSize(words,size,Enum.Font.FredokaOne,Vector2.new(1000,100)).X)+Days.Hud.pad*2
	h.pill.Size=UDim2.fromOffset(w,height)
	h.hit.Size=UDim2.fromOffset(w+8,if barH>0 then math.min(Days.Hud.hit,barH)else Days.Hud.hit)
	h.label.TextSize=size
	h.label.Text='<font color="#'..Days.Color.heart:ToHex()..'">'..Days.Heart.."</font>"..string.sub(words,#Days.Heart+1)
end
-- The pet's pop counted up: the HUD chip rolls to today's number with it (1 -> 1.25 -> 1 in .35 s; Reduced Motion: the
-- number only). Called from pop(); no sound of its own.
function Client:hudPop()
	self.session.counting=nil
	local h=self.hud
	if not h then return end
	pcall(self.paintHud,self)
	if not h.gui.Enabled or(self.d.reduced and self.d.reduced())then return end
	task.spawn(function()
		local started=os.clock()
		local half=Days.Hud.popSeconds/2
		while h.gui.Parent and os.clock()-started<Days.Hud.popSeconds do
			local t=os.clock()-started
			local k=if t<half then t/half else 1-(t-half)/half
			h.scale.Scale=1+(Days.Hud.pop-1)*math.sin(math.clamp(k,0,1)*math.pi/2)
			task.wait()
		end
		h.scale.Scale=1
	end)
end
-- The goodbye (CoachCards, as the Tomorrow line shows): the wave, the bubble with the same words for 5 s, one soft chime.
-- false when there is no pet to say it.
function Client:goodbye(words)
	local gui=self.d.gui and self.d.gui()
	local root=self.d.petRoot and self.d.petRoot()
	if typeof(gui)~="Instance"or typeof(root)~="Instance"then return false end
	local old=gui:FindFirstChild("DaysGoodbye")
	if old then old:Destroy()end
	local size=16
	local w=math.min(240,math.ceil(game:GetService("TextService"):GetTextSize(words,size,Enum.Font.FredokaOne,Vector2.new(1000,100)).X)+28)
	local lines=if w>=240 then 2 else 1
	local board=make("BillboardGui",gui,{Name="DaysGoodbye",Adornee=root,Size=UDim2.fromOffset(w,lines*20+18),StudsOffset=Vector3.new(0,3.6,0),
		AlwaysOnTop=true,LightInfluence=0,MaxDistance=120,ResetOnSpawn=false})
	local bubble=make("Frame",board,{Name="Bubble",Size=UDim2.fromScale(1,1),BackgroundColor3=Days.Color.cream})
	round(bubble,UDim.new(0,14))
	make("UIStroke",bubble,{Color=Days.Color.heart,Thickness=2})
	text(bubble,"Label",size,Days.Color.ink,{Position=UDim2.fromOffset(10,4),Size=UDim2.new(1,-20,1,-8),Text=words,TextWrapped=true,AutoLocalize=false})
	game:GetService("Debris"):AddItem(board,require(script.Parent.ComeBack).BubbleSeconds)
	-- one soft TipChime (its first kalimba, at its volume)
	pcall(function()
		local Chime=require(script.Parent.TipChime)
		local id=Chime.SoundIds[1]
		if not id then return end
		local s=Instance.new("Sound");s.SoundId="rbxassetid://"..tostring(id);s.Volume=Chime.Volume
		s.Parent=game:GetService("SoundService");game:GetService("SoundService"):PlayLocalSound(s);game:GetService("Debris"):AddItem(s,3)
	end)
	-- the wave (never with Reduced Motion: the bubble only)
	if not(self.d.reduced and self.d.reduced())then
		pcall(function()
			local Players=game:GetService("Players")
			local boards=game:GetService("ReplicatedStorage"):FindFirstChild("EggDropBoards")
			local mine=boards and Players.LocalPlayer and boards:FindFirstChild(tostring(Players.LocalPlayer.UserId))
			if mine then require(script.Parent.PetHelloPose).wave(mine)end
		end)
	end
	return true
end
function Client:destroy()
	self.destroyed=true
	if Days.current==self then Days.current=nil end
	if self.stop then pcall(self.stop)end
	if self.hudBeat then pcall(function()self.hudBeat:Disconnect()end)end
	if self.hud then pcall(function()self.hud.gui:Destroy()end)end
	if self.chip then self.chip:Destroy()end
	if self.card then self.card:Destroy()end
end
return Days
