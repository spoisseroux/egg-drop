-- Deck v2 Daily boards (2026-12-02, Fable DECK-V2-DESIGN C): "Today's board", a centred card over the screen with two
-- columns: Here (this server's players, live) and Top today (the game's top 20, refreshed every minute). Reads the
-- server's ReplicatedStorage attributes DailyHere / DailyTop (JSON lists {n = name, s = score, u = userId}); the
-- viewer's own row is gold. Opened from the picker's Daily row and a Daily round's result card; B / the × closes it.
local Players=game:GetService("Players")
local HttpService=game:GetService("HttpService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UICopy=require(ReplicatedStorage.Shared.UICopy)
local Kit=require(script.Parent.DeckKit)
local View={}
View.__index=View
View.Rows=8
-- Here (this server), Top today (the game), Friends (the viewer's Roblox friends, slice 6)
View.Columns={"here","top","friends"}
View.Width=20+3*214

-- Pure: a JSON list attribute -> rows {rank, name, score, me}, at most `n`.
function View.rows(raw,me,n)
	local ok,list=pcall(function()return HttpService:JSONDecode(raw or "[]")end)
	local out={}
	if not ok or type(list)~="table"then return out end
	for i,e in ipairs(list)do
		if #out>=(n or View.Rows)then break end
		if type(e)=="table"and type(e.s)=="number"then
			table.insert(out,{rank=i,name=tostring(e.n or "Player"),score=math.floor(e.s),me=e.u==me})
		end
	end
	return out
end
-- Pure: "2nd here" style place for the viewer, or nil.
function View.placeText(raw,me)
	for _,row in ipairs(View.rows(raw,me,50))do
		if row.me then
			local r=row.rank
			local suffix=if r%100>=11 and r%100<=13 then "th"elseif r%10==1 then "st"elseif r%10==2 then "nd"elseif r%10==3 then "rd"else "th"
			return UICopy.get("deck.daily.place",{place=r..suffix})
		end
	end
	return nil
end

function View.new(gui,board,ask)
	local self=setmetatable({gui=gui,board=board,ask=ask,visible=false,columns={}},View)
	local shade=Instance.new("Frame");shade.Name="DailyBoard";shade.BackgroundColor3=Color3.new(0,0,0);shade.BackgroundTransparency=.45
	shade.Size=UDim2.fromScale(1,1);shade.ZIndex=900;shade.Visible=false;shade.Active=true;shade.Parent=gui
	local card=Kit.frame(shade,"Card","raised",UDim2.fromScale(.5,.5),UDim2.fromOffset(View.Width,360),16)
	card.AnchorPoint=Vector2.new(.5,.5);card.ZIndex=901
	local size=Instance.new("UISizeConstraint");size.MaxSize=Vector2.new(View.Width,360);size.Parent=card
	local scale=Instance.new("UIScale");scale.Parent=card;self.scale=scale
	local title=Kit.text(card,"Title",UICopy.get("deck.daily.boardTitle"),"text",{TextSize=22,ZIndex=902})
	title.Position,title.Size=UDim2.fromOffset(20,14),UDim2.fromOffset(340,28)
	self.sub=Kit.text(card,"Small","","soft",{TextSize=13,ZIndex=902})
	self.sub.Position,self.sub.Size=UDim2.fromOffset(20,42),UDim2.fromOffset(View.Width-80,18)
	local close=Instance.new("TextButton");close.Name="Close";close.Text="×";close.TextSize=26;close.BackgroundTransparency=1
	close.TextColor3=Color3.new(1,1,1);close.Size=UDim2.fromOffset(40,40);close.Position=UDim2.new(1,-46,0,6);close.ZIndex=903;close.Parent=card
	close.Activated:Connect(function()self:hide()end)
	for index,key in ipairs(View.Columns)do
		local x=20+(index-1)*214
		local head=Kit.text(card,"Label",UICopy.get("deck.daily."..key),"dim",{TextSize=13,ZIndex=902})
		head.Position,head.Size=UDim2.fromOffset(x,72),UDim2.fromOffset(200,18)
		local rows={}
		for r=1,View.Rows do
			local line=Kit.text(card,"Body","","text",{TextSize=15,ZIndex=902,TextTruncate=Enum.TextTruncate.AtEnd})
			line.Position,line.Size=UDim2.fromOffset(x,94+(r-1)*30),UDim2.fromOffset(200,26)
			line.RichText=false;line.AutoLocalize=false
			rows[r]=line
		end
		local empty=Kit.text(card,"Small",UICopy.get("deck.daily.empty"),"soft",{TextSize=13,ZIndex=902,TextWrapped=true})
		empty.Position,empty.Size=UDim2.fromOffset(x,96),UDim2.fromOffset(196,40)
		self.columns[key]={rows=rows,empty=empty}
	end
	self.shade,self.card=shade,card
	for _,key in ipairs({"DailyHere","DailyTop"})do
		ReplicatedStorage:GetAttributeChangedSignal(key):Connect(function()if self.visible then self:paint()end end)
	end
	if board then board:GetAttributeChangedSignal("DailyFriends"):Connect(function()if self.visible then self:paint()end end)end
	return self
end
-- The friends list, or nil when it is from another game day (code review: none of yesterday's scores after the roll).
function View:friendsRaw()
	if not self.board then return nil end
	local Daily=require(ReplicatedStorage.Shared.DeckDaily)
	if self.board:GetAttribute("DailyFriendsDay")~=Daily.day(workspace:GetServerTimeNow())then return nil end
	return self.board:GetAttribute("DailyFriends")
end
function View:paint()
	local me=Players.LocalPlayer and Players.LocalPlayer.UserId
	for key,attr in pairs({here="DailyHere",top="DailyTop",friends="DailyFriends"})do
		local column=self.columns[key]
		local raw=if key=="friends"then self:friendsRaw()else ReplicatedStorage:GetAttribute(attr)
		local rows=View.rows(raw,me)
		column.empty.Visible=#rows==0
		for r,line in ipairs(column.rows)do
			local row=rows[r]
			line.Text=if row then row.rank..". "..row.name.."  "..row.score else ""
			line.TextColor3=if row and row.me then Color3.fromHex("#FFD86B")else Color3.new(1,1,1)
		end
	end
end
-- info: the picker's DailyInfo (title, left seconds) for the subtitle line.
function View:show(info)
	self.visible=true;self.shade.Visible=true
	-- B, Escape or Backspace closes it (sunk, so the deck never also goes back)
	pcall(function()
		game:GetService("ContextActionService"):BindActionAtPriority("DailyBoardClose",function(_,state)
			if state==Enum.UserInputState.Begin then self:hide()end
			return Enum.ContextActionResult.Sink
		end,false,3000,Enum.KeyCode.ButtonB,Enum.KeyCode.Escape,Enum.KeyCode.Backspace)
	end)
	local cam=workspace.CurrentCamera
	local vp=cam and cam.ViewportSize or Vector2.new(800,600)
	self.scale.Scale=math.clamp(math.min(vp.X/(View.Width+40),vp.Y/400),.45,1.2)
	local Daily=require(ReplicatedStorage.Shared.DeckDaily)
	self.sub.Text=if type(info)=="table"and info.title then UICopy.get("deck.daily.boardSub",{title=info.title,left=Daily.leftText(info.left)})else ""
	self:paint()
	if self.ask then pcall(self.ask)end -- the friends list is fetched on open (the server answers at most once a minute)
end
function View:hide()
	self.visible=false;self.shade.Visible=false
	pcall(function()game:GetService("ContextActionService"):UnbindAction("DailyBoardClose")end)
end
function View:isOpen()return self.visible end
return View
