-- Days together on the client (retention slice 6, SLICE6-PLAN 4; Fable's calls 4 and 5). Snapshot-driven: it reads
-- `public.days` only (no key: nothing shows) and never the switch. Three pieces:
--   the chip   a heart and "Day {n}" in the pet focus header (under the pet's name card, right edge; deps.header)
--   the pop    the day's first tick (`ticked`), once a session: "♥ Day {n}!" over the pet for 3 s ("I missed you!" first
--              after a gap of two or more game days), the stamp's tick as the chime until Fable's lands; a tap opens the card
--   the card   the big Day {n} and "Days with {pet}", "This week's stamps" with the seven pips (no count of their own),
--              the next milestone with a thin bar from the last one, and one line
-- Pure rules (DaysClient.model, .chip, .cardModel, .celebrate, .giftLine) are covered by scripts/Retention6.spec.lua.
local Shared=game:GetService("ReplicatedStorage").Shared
local UICopy=require(Shared.UICopy)
local Stamp=require(Shared.StampCard)
local Days={}
Days.PopSeconds=3
Days.Milestones=table.freeze({{day=3,kind="toy"},{day=7,kind="paint"}}) -- this build's (architect review 7)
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
		eggs={toy=count(eggs.toy),paint=count(eggs.paint)},stampEgg=d.stampEgg==true,
		paid=type(d.paid)=="table"and{toy3=d.paid.toy3==true,paint7=d.paid.paint7==true}or{toy3=false,paint7=false}}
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
		local paid=if m.kind=="toy"then model.paid.toy3 else model.paid.paint7
		if model.n==m.day and paid and(model.eggs[m.kind]or 0)>=1 then
			return UICopy.get("days.eggReady",{day=m.day,gift=UICopy.get("days.gift."..m.kind)})
		end
	end
	return nil
end
-- The card: {title, sub, stamps = {label, pips = {7 bools}}, next = {text, progress}?, line}.
function Days.cardModel(model,petName,stamps)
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
	return out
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
function Days.mount(deps)
	local self=setmetatable({d=deps,session={celebrated=false},model=nil,snapshot=nil},Days.Client)
	self.stop=deps.subscribe(function(state)
		local ok,problem=pcall(self.sync,self,state)
		if not ok then warn("[Days] sync: "..tostring(problem))end
	end)
	return self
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
		local ok,problem=pcall(self.pop,self)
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
		elseif not missed and t>=.6 and not counted then
			counted=true;label.Text=Days.Heart.." "..UICopy.get("days.pop",{n=model.n})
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
	local spec=Days.cardModel(self.model,self.d.petName and self.d.petName(),self.snapshot and self.snapshot.stamps)
	if typeof(gui)~="Instance"or not spec then return end
	if self.d.event then pcall(self.d.event,"DaysCardOpened")end
	local screen=make("ScreenGui",gui,{Name="DaysCard",ResetOnSpawn=false,DisplayOrder=30,IgnoreGuiInset=true})
	self.card=screen
	local shade=make("TextButton",screen,{Name="Shade",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.55,Text="",AutoButtonColor=false})
	shade.Activated:Connect(function()screen:Destroy()end)
	local panel=make("Frame",screen,{Name="Panel",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(300,262),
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
	text(panel,"Line",14,Days.Color.soft,{Position=UDim2.fromOffset(18,200),Size=UDim2.new(1,-36,0,20),Text=spec.line,TextWrapped=true,AutoLocalize=false})
	local close=make("TextButton",panel,{Name="Close",AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-10),Size=UDim2.fromOffset(120,30),
		BackgroundColor3=Days.Color.ink,TextColor3=Days.Color.cream,Font=Enum.Font.FredokaOne,TextSize=16,Text=UICopy.get("days.close"),AutoLocalize=false})
	round(close)
	close.Activated:Connect(function()screen:Destroy()end)
end
function Client:destroy()
	if self.stop then pcall(self.stop)end
	if self.chip then self.chip:Destroy()end
	if self.card then self.card:Destroy()end
end
return Days
