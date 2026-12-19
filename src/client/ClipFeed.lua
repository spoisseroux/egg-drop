-- Clip director v1: the clean feed and the safe frame (Fable's CLIP-DIRECTOR-BRIEF section 3; CLIP-DIRECTOR-PLAN
-- Revision 1). A test tool on the owner's client only (ClipDirector, beta place or Studio); on the launch strip list.
--   hides    every PlayerGui ScreenGui but the take's payoff guis (merge keeps EggDrop, EggDropDeck, EggDropBleed and
--            EggDropOverlays: init copies the main gui's Enabled to the other three, and canPresent needs it on), every
--            BillboardGui (Workspace and PlayerGui), Roblox's own guis, the chat window, its bubbles and (during a take)
--            its input bar, proximity prompts (MaxPromptsVisible 0: ModalCursor saves and restores Enabled, never this),
--            other players' avatars and pets, my own avatar, the music bed (the world and deck music groups).
--            It never touches `controls.Visible` (the moments, the whistle and grow read it).
--   keeps    the world, its light, every pal and guest, every in-world effect, and the payoff guis as the game draws them.
--   ledger   each value it changes is saved once; a module that writes a new value mid-take has that value recorded as
--            the one to give back and is hidden again; restore writes back exactly the recorded values and nothing it
--            did not change, the main gui last. (A module writing the hidden value itself cannot be seen: that write is
--            lost on restore. Reported in the plan's risks.)
--   frame    the safe-area guide: its own ScreenGui at the top DisplayOrder, drawn from Fable's numbers (the eye-line band
--            55-62%, top 12%, bottom 20%, right 15%, left 6%) inside the 9:16 or 16:9 frame. Hidden while a take rolls
--            unless held.
--   curtain  the reel's black between takes (a full-screen frame), faded in and out.
-- Pure parts first (scripts/ClipFeed.spec.lua): the ledger and the keep rule.
local Feed={}
Feed.Own=table.freeze({ClipSafeFrame=true,ClipCurtain=true})
Feed.Main="EggDrop" -- restored last: its Enabled drives the deck's three guis
Feed.Attribute="ClipClean" -- on the LocalPlayer while the feed is clean: TestReplyClient prints instead of chatting
Feed.SafeFrame=table.freeze({eyeLow=.55,eyeHigh=.62,top=.12,bottom=.20,right=.15,left=.06})
Feed.Music=table.freeze({"EggDropMusic","EggDropDeckMusic"}) -- SoundService groups (BoardAudio, AmbientAudio)
Feed.Chat=table.freeze({"ChatWindowConfiguration","BubbleChatConfiguration"})
Feed.Guides=table.freeze({"PetTrailPresentation","EggDropShowMe"}) -- the way-to trails' folders in Workspace (help, not world)
Feed.Input="ChatInputBarConfiguration" -- hidden during a take only (outside one, /clip must stay typable)

-- Pure: does the clean feed leave this ScreenGui on? (payoff = the take's list of gui names, or nil)
function Feed.keeps(payoff,name)
	if Feed.Own[name]then return true end
	if type(payoff)~="table"then return false end
	return table.find(payoff,name)~=nil
end

-- Pure: the ledger. io (specs pass plain tables): get(object, key) and set(object, key, value).
--   hold(object, key, want, last?)  save the value now (once), write `want`; last: restored after the others
--   wrote(object, key, value)       a write seen mid-take: a new value is recorded as the one to give back, `want` again
--   restore()                       every saved value written back (last ones at the end); the ledger is empty after
local Ledger={};Ledger.__index=Ledger
Feed.Ledger=Ledger
function Feed.ledger(io)
	return setmetatable({io=io,rows={},index={},writing=false},Ledger)
end
function Ledger:find(object,key)
	local byKey=self.index[object]
	return byKey and byKey[key]
end
function Ledger:hold(object,key,want,last)
	local row=self:find(object,key)
	if not row then
		local ok,value=pcall(self.io.get,object,key)
		if not ok then return false end
		row={object=object,key=key,saved=value,want=want,last=last==true}
		self.index[object]=self.index[object]or {}
		self.index[object][key]=row
		table.insert(self.rows,row)
	else
		row.want=want
	end
	self.writing=true
	local ok=pcall(self.io.set,object,key,want)
	self.writing=false
	return ok
end
function Ledger:wrote(object,key,value)
	if self.writing then return false end
	local row=self:find(object,key)
	if not row or value==row.want then return false end
	row.saved=value
	self.writing=true
	pcall(self.io.set,object,key,row.want)
	self.writing=false
	return true
end
function Ledger:count()return #self.rows end
function Ledger:restore()
	local rows=self.rows
	self.rows,self.index={},{}
	local n=0
	self.writing=true
	for pass=1,2 do
		for _,row in ipairs(rows)do
			if(pass==2)==row.last then
				if pcall(self.io.set,row.object,row.key,row.saved)then n+=1 end
			end
		end
	end
	self.writing=false
	return n
end

-- ── The instance side (the owner's client) ──────────────────────────────────────────────────────────────────────────
local Players=game:GetService("Players")
local function propertyIO()
	return {get=function(o,k)return o[k]end,set=function(o,k,v)o[k]=v end}
end
local View={};View.__index=View
Feed.View=View
function Feed.new()
	local self=setmetatable({ledger=Feed.ledger(propertyIO()),connections={},watched={},core=nil,on=false,payoff=nil,input=false},View)
	return self
end
local function playerGui()
	local p=Players.LocalPlayer
	return p and p:FindFirstChildOfClass("PlayerGui")
end
-- Hold one property and watch it: a module's write mid-take is recorded and hidden again.
function View:hold(object,key,want,last)
	if not self.ledger:hold(object,key,want,last)then return end
	self.watched[object]=self.watched[object]or {}
	if self.watched[object][key]then return end
	local ok,signal=pcall(function()return object:GetPropertyChangedSignal(key)end)
	if ok and signal then
		self.watched[object][key]=signal:Connect(function()
			local okRead,value=pcall(function()return object[key]end)
			if okRead then self.ledger:wrote(object,key,value)end
		end)
	end
end
function View:screen(gui)
	if not gui:IsA("ScreenGui")or Feed.keeps(self.payoff,gui.Name)then return end
	self:hold(gui,"Enabled",false,gui.Name==Feed.Main)
end
function View:billboard(b)
	if b:IsA("BillboardGui")then self:hold(b,"Enabled",false)end
end
-- A guide trail's prints and rings (PetTrail, ThingsTrail).
function View:guide(d)
	-- (a trail that ends mid-take writes Enabled=false itself: holding Enabled would bring its prints back for good)
	if d:IsA("SurfaceGui")then self:hold(d,"MaxDistance",.01)
	elseif d:IsA("BasePart")then self:hold(d,"LocalTransparencyModifier",1)end
end
local function inGuide(d)
	for _,name in ipairs(Feed.Guides)do if d:FindFirstAncestor(name)then return true end end
	return false
end
-- A character's or pet's drawn parts (LocalTransparencyModifier 1).
function View:ghost(model)
	if typeof(model)~="Instance"then return end
	for _,part in ipairs(model:GetDescendants())do
		if part:IsA("BasePart")or part:IsA("Decal")then self:hold(part,"LocalTransparencyModifier",1)end
	end
end
local function otherPet(model)
	local owner=model:GetAttribute("CompanionOwnerId")
	local me=Players.LocalPlayer
	return owner~=nil and me~=nil and owner~=me.UserId
end
local function ownerModel(part)
	local node=part
	while node and node~=workspace do
		if node:IsA("Model")and node:GetAttribute("CompanionOwnerId")~=nil then return node end
		node=node.Parent
	end
	return nil
end
-- Everything that is not the world: on.
function View:apply(payoff,options)
	options=options or {}
	if self.on then self:release()end
	self.on=true
	self.payoff=payoff
	local me=Players.LocalPlayer
	local pg=playerGui()
	if pg then
		for _,child in ipairs(pg:GetChildren())do self:screen(child)end
		table.insert(self.connections,pg.ChildAdded:Connect(function(child)task.defer(function()if self.on and child.Parent then self:screen(child)end end)end))
		for _,d in ipairs(pg:GetDescendants())do self:billboard(d)end
		table.insert(self.connections,pg.DescendantAdded:Connect(function(d)if self.on then self:billboard(d)end end))
	end
	for _,d in ipairs(workspace:GetDescendants())do
		if d:IsA("BillboardGui")then self:billboard(d)end
	end
	for _,name in ipairs(Feed.Guides)do
		local folder=workspace:FindFirstChild(name)
		for _,d in ipairs(folder and folder:GetDescendants()or{})do self:guide(d)end
	end
	-- other players' pets and avatars, and mine (ghosted in every take but `dusk`)
	for _,model in ipairs(workspace:GetDescendants())do
		if model:IsA("Model")and otherPet(model)then self:ghost(model)end
	end
	for _,p in ipairs(Players:GetPlayers())do
		if p.Character and(p~=me or options.avatar~=true)then self:ghost(p.Character)end
	end
	table.insert(self.connections,workspace.DescendantAdded:Connect(function(d)
		if not self.on then return end
		if d:IsA("BillboardGui")then self:billboard(d);return end
		if(d:IsA("SurfaceGui")or d:IsA("BasePart"))and inGuide(d)then self:guide(d);return end
		if d:IsA("BasePart")or d:IsA("Decal")then
			local pet=ownerModel(d)
			local character=d:FindFirstAncestorOfClass("Model")
			local owner=character and Players:GetPlayerFromCharacter(character)
			if(pet and otherPet(pet))or(owner and(owner~=me or options.avatar~=true))then self:hold(d,"LocalTransparencyModifier",1)end
		end
	end))
	-- Roblox's own: the core guis (each type's state saved), the chat window and bubbles, the prompts, the music
	pcall(function()
		local StarterGui=game:GetService("StarterGui")
		self.core={}
		for _,kind in ipairs(Enum.CoreGuiType:GetEnumItems())do
			if kind~=Enum.CoreGuiType.All then self.core[kind]=StarterGui:GetCoreGuiEnabled(kind)end
		end
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All,false)
	end)
	pcall(function()
		local Text=game:GetService("TextChatService")
		for _,name in ipairs(Feed.Chat)do
			local config=Text:FindFirstChildOfClass(name)
			if config then self:hold(config,"Enabled",false)end
		end
	end)
	pcall(function()self:hold(game:GetService("ProximityPromptService"),"MaxPromptsVisible",0)end)
	pcall(function()
		local Sound=game:GetService("SoundService")
		for _,name in ipairs(Feed.Music)do
			local group=Sound:FindFirstChild(name)
			if group and group:IsA("SoundGroup")then self:hold(group,"Volume",0)end
		end
	end)
	if me then pcall(me.SetAttribute,me,Feed.Attribute,true)end
	return true
end
-- The chat input bar: hidden while a take rolls only (outside one, `/clip clean off` must stay typable).
function View:hideInput()
	pcall(function()
		local config=game:GetService("TextChatService"):FindFirstChildOfClass(Feed.Input)
		if config then self:hold(config,"Enabled",false)end
	end)
end
-- Everything back exactly as recorded. -> the number of values written back.
function View:release()
	if not self.on then return 0 end
	self.on=false
	for _,c in ipairs(self.connections)do c:Disconnect()end
	self.connections={}
	for _,byKey in pairs(self.watched)do for _,c in pairs(byKey)do c:Disconnect()end end
	self.watched={}
	local n=self.ledger:restore()
	if self.core then
		local core=self.core
		self.core=nil
		pcall(function()
			local StarterGui=game:GetService("StarterGui")
			for kind,on in pairs(core)do StarterGui:SetCoreGuiEnabled(kind,on)end
		end)
	end
	local me=Players.LocalPlayer
	if me then pcall(me.SetAttribute,me,Feed.Attribute,nil)end
	self.payoff=nil
	return n
end

-- ── The safe frame and the curtain ──────────────────────────────────────────────────────────────────────────────────
local function make(class,parent,props)
	local o=Instance.new(class)
	for k,v in pairs(props or {})do o[k]=v end
	o.Parent=parent
	return o
end
-- Pure: the frame's rectangle in the screen (scale units) for a shape on a screen of this aspect: {x, y, w, h}.
function Feed.frameRect(shape,screenAspect)
	local want=if shape=="9x16"then 9/16 else 16/9
	if screenAspect>want then
		local w=want/screenAspect
		return {x=(1-w)/2,y=0,w=w,h=1}
	end
	local h=screenAspect/want
	return {x=0,y=(1-h)/2,w=1,h=h}
end
function View:frame(mode)
	if self.frameGui then self.frameGui:Destroy();self.frameGui=nil end
	self.frameMode=if mode=="off"then nil else mode
	if self.frameMode==nil then return end
	local pg=playerGui()
	if not pg then return end
	local camera=workspace.CurrentCamera
	local size=camera and camera.ViewportSize or Vector2.new(16,9)
	local shape=if mode=="hold"then self.frameShape or(if size.X<size.Y then "9x16"else "16x9")else mode
	self.frameShape=shape
	local gui=make("ScreenGui",nil,{Name="ClipSafeFrame",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=2147483647,
		ScreenInsets=Enum.ScreenInsets.None,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
	local r=Feed.frameRect(shape,size.X/math.max(size.Y,1))
	local box=make("Frame",gui,{Name="Frame",BackgroundTransparency=1,Position=UDim2.fromScale(r.x,r.y),Size=UDim2.fromScale(r.w,r.h)})
	make("UIStroke",box,{Color=Color3.new(1,1,1),Thickness=2,Transparency=.2})
	local S=Feed.SafeFrame
	local function band(name,x,y,w,h,colour,alpha)
		make("Frame",box,{Name=name,BorderSizePixel=0,BackgroundColor3=colour,BackgroundTransparency=alpha,
			Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h)})
	end
	local red,gold=Color3.fromRGB(255,80,80),Color3.fromRGB(255,214,107)
	band("Top",0,0,1,S.top,red,.75)
	band("Bottom",0,1-S.bottom,1,S.bottom,red,.75)
	band("Right",1-S.right,S.top,S.right,1-S.top-S.bottom,red,.8)
	band("Left",0,S.top,S.left,1-S.top-S.bottom,red,.8)
	band("EyeLine",0,1-S.eyeHigh,1,S.eyeHigh-S.eyeLow,gold,.7)
	gui.Parent=pg
	self.frameGui=gui
	self.frameGui.Enabled=not self.rolling or mode=="hold"
end
-- A take rolling: the guide hides unless held.
function View:setRolling(on)
	self.rolling=on
	if self.frameGui then self.frameGui.Enabled=not on or self.frameMode=="hold"end
end
function View:curtain(on,seconds)
	local pg=playerGui()
	if on and not self.curtainGui and pg then
		local gui=make("ScreenGui",nil,{Name="ClipCurtain",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=2147483646,
			ScreenInsets=Enum.ScreenInsets.None})
		self.curtainFrame=make("Frame",gui,{Name="Black",BorderSizePixel=0,BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=1,
			Size=UDim2.fromScale(1,1)})
		gui.Parent=pg
		self.curtainGui=gui
	end
	local frame=self.curtainFrame
	if not frame then return end
	local tween=game:GetService("TweenService"):Create(frame,TweenInfo.new(seconds or 0,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),
		{BackgroundTransparency=if on then 0 else 1})
	tween:Play()
	if not on then
		local gui=self.curtainGui
		self.curtainGui,self.curtainFrame=nil,nil
		task.delay((seconds or 0)+.05,function()if gui then gui:Destroy()end end)
	end
end
function View:destroy()
	self:release()
	if self.frameGui then self.frameGui:Destroy();self.frameGui=nil end
	if self.curtainGui then self.curtainGui:Destroy();self.curtainGui=nil end
end

return Feed
