-- Treats v1 on the client (retention slice 11 v1; artifacts/handoff-2026-12/PLAN-RETENTION.md row "11 v1 Treats";
-- Fable's brief FABLE-BRIEFS-RETENTION 8). Owned by PetInspect (nothing in init.client): the inspect card's "Give a
-- treat" on a Roblox friend's pal, the rail lines, the receiver's three-sticker thanks and the sticker pop.
--   give      one request on the Treat remote (PetHello's shape plus kind = "give"); the server decides everything
--   reply     a rail line: sent / limit / friendLimit / far, anything else "missed"
--   got       "A treat from {name}!" on the rail; a tap opens the Thanks! choice (paw, heart, star; one tap, fixed ids)
--   sticker   the chosen sticker pops over both pals for 2 s on both screens; the sender's rail says "{name} says thanks!"
-- Switch: Alive `treats` (off: no button, nothing listened to does anything visible). Names come from the Players
-- service by user id (display names), never from text another player typed.
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UserInputService=game:GetService("UserInputService")
local GuiService=game:GetService("GuiService")
local TweenService=game:GetService("TweenService")
local Shared=ReplicatedStorage.Shared
local UICopy=require(Shared.UICopy)

local Treat={};Treat.__index=Treat
Treat.Remote="Treat"
Treat.Stickers=table.freeze({"paw","heart","star"}) -- TreatState.Stickers
Treat.StickerSeconds=2
Treat.StickerSize=48
Treat.ChoiceSeconds=20 -- the Thanks! choice closes by itself after this
Treat.MinAccountDays=7 -- TreatState.MinAccountDays (the button hides below it; the server checks again)
Treat.HeartColor=Color3.fromHex("#FF6F91") -- the Days heart

function Treat.on()
	local ok,on=pcall(function()return require(Shared.Alive).on("treats")end)
	return ok and on==true
end
-- Pure: the rail line's copy key for a server reply (nil: no line).
function Treat.replyKey(result)
	if type(result)~="table"then return nil end
	if result.status=="Accepted"then return "treat.sent"end
	local map={FriendLimit="treat.friendLimit",Limit="treat.limit",Far="treat.far"}
	return map[result.reason]or "treat.missed"
end
-- Pure: may this card show Give a treat? facts = {on, friend, own, accountAge}.
function Treat.offered(facts)
	return facts.on==true and facts.friend==true and facts.own~=true and type(facts.accountAge)=="number"and facts.accountAge>=Treat.MinAccountDays
end
local function nameOf(userId)
	local player=Players:GetPlayerByUserId(userId)
	return if player then player.DisplayName else "?"
end

-- deps: remote (the Treat RemoteEvent, or nil: nothing runs), owner (the rail's owner Instance), parent (where the
-- choice and stickers go), petPart(userId) -> the pal's BasePart to pop a sticker over (or nil), reduce() -> bool,
-- rail (NotificationRail; specs replace it), friend(userId) -> bool (specs; default LocalPlayer:IsFriendsWith, cached).
function Treat.new(deps)
	local self=setmetatable({d=deps,seq=0,friends={},asking={},connections={},onReply=nil},Treat)
	if deps.remote then self:attach(deps.remote)end
	return self
end
-- Listen on the Treat remote (PetInspect attaches it once the server has made it).
function Treat:attach(remote)
	if self.attached or remote==nil then return end
	self.attached=true
	self.d.remote=remote
	table.insert(self.connections,remote.OnClientEvent:Connect(function(packet)
		local ok,problem=pcall(self.receive,self,packet)
		if not ok then warn("[Treat] "..tostring(problem))end
	end))
end
function Treat:rail()return self.d.rail or require(script.Parent.NotificationRail)end
-- Cached friend answer for a user id: true | false | nil (still asking; asked once in its own thread).
function Treat:friend(userId)
	if type(userId)~="number"then return false end
	local known=self.friends[userId]
	if known~=nil then return known end
	if self.d.friend then self.friends[userId]=self.d.friend(userId)==true;return self.friends[userId]end
	if not self.asking[userId]then
		self.asking[userId]=true
		task.spawn(function()
			local ok,yes=pcall(function()return Players.LocalPlayer:IsFriendsWith(userId)end)
			self.asking[userId]=nil
			if ok then self.friends[userId]=yes==true end
		end)
	end
	return nil
end
function Treat:canOffer(userId)
	-- code review: off (live), never ask Roblox about friends at all
	if not Treat.on()then return false end
	local age=0
	pcall(function()age=Players.LocalPlayer.AccountAge end)
	return Treat.offered({on=Treat.on(),friend=self:friend(userId),own=userId==Players.LocalPlayer.UserId,accountAge=age})
end
-- Give a treat to the pal behind a card identity ({ownerId, petId, characterId, petGeneration}). -> the request's seq or nil.
function Treat:give(identity)
	if not self.d.remote or type(identity)~="table"or not Treat.on()then return nil end
	self.seq+=1
	self.sentTo=self.sentTo or {}
	self.sentTo[self.seq]=identity.ownerId
	self.d.remote:FireServer({kind="give",seq=self.seq,ownerId=identity.ownerId,petId=identity.petId,characterId=identity.characterId,
		petGeneration=identity.petGeneration})
	return self.seq
end
Treat.LineSeconds=5
Treat.GotSeconds=12 -- the treat's line stays longer: its tap is the Thanks! (v1: any time it shows)
function Treat:line(key,text,icon,activate,seconds)
	local data={text=text,icon=icon or "♥",priority=-1,duration=seconds or Treat.LineSeconds,activate=activate}
	pcall(function()self:rail().enqueue(self.d.owner,key,data)end)
end
function Treat:receive(packet)
	if type(packet)~="table"then return end
	if packet.kind=="reply"then
		if packet.to==nil and self.sentTo then packet.to=self.sentTo[packet.seq]end
		if self.sentTo then self.sentTo[packet.seq]=nil end
		local key=Treat.replyKey(packet)
		if key then self:line("treat:reply:"..tostring(packet.seq),UICopy.get(key,{name=nameOf(packet.to or 0)}),if packet.status=="Accepted"then "♥"else "•")end
		if packet.status=="Accepted"then
			pcall(function()
				local Haptics=require(script.Parent.Haptics)
				Haptics.play("treat_drop",Haptics.pattern("Small",3,{{.3,.3,25}}))
			end)
		end
		if self.onReply then self.onReply(packet)end
	elseif packet.kind=="got"then
		if type(packet.id)~="number"or type(packet.from)~="number"then return end
		local id,from=packet.id,packet.from
		self:line("treat:got:"..id,UICopy.get("treat.got",{name=nameOf(from)}),"♥",function()self:choose(id,from);return true end,Treat.GotSeconds)
	elseif packet.kind=="sticker"then
		if not table.find(Treat.Stickers,packet.sticker)then return end
		self:pop(packet.sticker,packet.from)
		self:pop(packet.sticker,packet.to)
		if packet.to==Players.LocalPlayer.UserId then
			self:line("treat:thanked:"..tostring(packet.id),UICopy.get("treat.thanked",{name=nameOf(packet.from)}),"♥")
		end
	end
end
-- The sticker art: the paw (DeckKit's vector paw), the Days heart, the wallet star (Kit's gold star).
function Treat.art(parent,sticker,size)
	local Kit=require(script.Parent.DeckKit)
	if sticker=="heart"then
		local label=Instance.new("TextLabel")
		label.Name="Icon_heart";label.BackgroundTransparency=1;label.Size=UDim2.fromOffset(size,size);label.Text="♥"
		label.TextColor3=Treat.HeartColor;label.TextScaled=true;label.FontFace=Kit.Type.Strong[3];label.AutoLocalize=false
		label.ZIndex=parent.ZIndex+1;label.Parent=parent
		return label
	end
	return Kit.icon(parent,sticker,size,if sticker=="paw"then "text"else nil)
end
-- The Thanks! choice: three stickers, one tap (or the close, or time out).
function Treat:choose(id,from)
	if self.choice then self.choice.close()end
	if self.d.remote then self.d.remote:FireServer({kind="opened",id=id})end
	local Kit=require(script.Parent.DeckKit)
	local gui=Instance.new("ScreenGui")
	gui.Name="TreatThanks";gui.ResetOnSpawn=false;gui.DisplayOrder=12;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
	gui.Parent=self.d.parent or Players.LocalPlayer:WaitForChild("PlayerGui")
	local W,H=236,128
	local card=Kit.frame(gui,"ThanksCard","panel",nil,UDim2.fromOffset(W,H),14)
	card.AnchorPoint=Vector2.new(.5,1);card.Position=UDim2.new(.5,0,1,-24);card.Active=true;Kit.stroke(card)
	Kit.text(card,"Strong",UICopy.get("treat.thanks"),"text",{Name="Title",Position=UDim2.fromOffset(12,8),Size=UDim2.fromOffset(W-56,26),TextSize=20})
	local closed=false
	local choice={}
	function choice.close()
		if closed then return end
		closed=true
		if self.choice==choice then self.choice=nil end
		gui:Destroy()
	end
	local close=Instance.new("TextButton")
	close.Name="Close";close.Text="×";close.AutoButtonColor=false;close.AnchorPoint=Vector2.new(1,0);close.Position=UDim2.new(1,-4,0,2)
	close.Size=UDim2.fromOffset(36,36);close.BackgroundTransparency=1;close.TextColor3=Kit.Color.soft;close.TextSize=24
	close.FontFace=Kit.Type.Strong[3];close.AutoLocalize=false;close.ZIndex=card.ZIndex+3;close.Parent=card
	close.Activated:Connect(choice.close)
	local first
	for index,sticker in ipairs(Treat.Stickers)do
		local button=Kit.button(card,"Sticker_"..sticker,{variant="secondary",text="",size=Vector2.new(64,64)})
		button.Position=UDim2.fromOffset(12+(index-1)*(64+8),48)
		button:SetAttribute("AccessibleLabel",UICopy.get("treat.sticker."..sticker))
		local art=Treat.art(button,sticker,Treat.StickerSize-12)
		art.AnchorPoint=Vector2.new(.5,.5);art.Position=UDim2.fromScale(.5,.5);art.ZIndex=button.ZIndex+8
		button.Activated:Connect(function()
			if closed then return end
			if self.d.remote then self.d.remote:FireServer({kind="thanks",id=id,sticker=sticker})end
			choice.close()
		end)
		first=first or button
	end
	if UserInputService:GetLastInputType().Name:sub(1,7)=="Gamepad"then GuiService.SelectedObject=first end
	self.choice=choice
	task.delay(Treat.ChoiceSeconds,choice.close)
	return choice
end
-- Pop a sticker over one pal for StickerSeconds (a scale pop unless Reduced Motion).
function Treat:pop(sticker,userId)
	local part=self.d.petPart and self.d.petPart(userId)
	if not part then return nil end
	local board=Instance.new("BillboardGui")
	board.Name="TreatSticker";board.Size=UDim2.fromOffset(Treat.StickerSize,Treat.StickerSize);board.StudsOffsetWorldSpace=Vector3.new(0,3.2,0)
	board.AlwaysOnTop=true;board.LightInfluence=0;board.ResetOnSpawn=false;board.Active=false;board.Adornee=part
	board.Parent=self.d.parent or Players.LocalPlayer:WaitForChild("PlayerGui")
	local holder=Instance.new("Frame")
	holder.Name="Holder";holder.BackgroundTransparency=1;holder.Size=UDim2.fromScale(1,1);holder.Parent=board
	local art=Treat.art(holder,sticker,Treat.StickerSize)
	art.AnchorPoint=Vector2.new(.5,.5);art.Position=UDim2.fromScale(.5,.5)
	local reduced=self.d.reduce and self.d.reduce()==true
	if not reduced then
		local scale=Instance.new("UIScale");scale.Scale=.2;scale.Parent=holder
		TweenService:Create(scale,TweenInfo.new(.25,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
	end
	task.delay(Treat.StickerSeconds,function()board:Destroy()end)
	return board
end
function Treat:destroy()
	for _,c in ipairs(self.connections)do c:Disconnect()end
	table.clear(self.connections)
	if self.choice then self.choice.close()end
end

return Treat
