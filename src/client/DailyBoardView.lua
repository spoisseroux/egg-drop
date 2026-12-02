-- Deck v2 Daily boards (2026-12-02, Fable DECK-V2-DESIGN C): "Today's board", a centred card over the screen with three
-- columns: Here (this server's players, live), Top today (the game's top 20, refreshed every minute) and Friends (the
-- viewer's Roblox friends, slice 6). Reads the server's ReplicatedStorage attributes DailyHere / DailyTop and the board's
-- DailyFriends (JSON lists {n = name, s = score, u = userId}); the viewer's own row is gold on a pill. Opened from the
-- picker's Daily row and a Daily round's result card; B / the × closes it.
-- Fable PHONE-READABILITY C (FeatureFlags.DeckPhoneText): a phone lays the card out at native points (no UIScale
-- shrink), six rows at 17-18 pt, and every row is three labels (rank, name, score) so the scores line up.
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
View.Gold=Color3.fromHex("#FFD86B")
local BOLD=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.Bold)
local MEDIUM=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.Medium)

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
-- Pure: the card's geometry for a viewport. Phone (Fable C): native points, the card the screen less 32 x 24, three
-- equal columns 16 apart, six rows 42 apart; else the 662 x 360 card under a UIScale, eight rows 30 apart.
function View.geometry(vp,phoneText)
	local phone=phoneText==true and vp.Y<480
	if phone then
		local w,h=math.max(300,vp.X-32),math.max(240,vp.Y-24)
		local col=math.floor((w-40-2*16)/3)
		-- F4: the rows fill the card (no empty foot)
		local pitch=math.clamp(math.floor((h-88)/6),38,46)
		return{phone=true,w=w,h=h,scale=1,col=col,gap=16,rows=6,pitch=pitch,headY=52,rowY=80,title=22,head=14,rank=17,name=17,score=18,
			rankW=26,scoreW=58,rowH=34}
	end
	return{phone=false,w=View.Width,h=360,scale=math.clamp(math.min(vp.X/(View.Width+40),vp.Y/400),.45,1.2),col=200,gap=14,rows=View.Rows,
		pitch=30,headY=72,rowY=94,title=22,head=13,rank=15,name=15,score=15,rankW=26,scoreW=50,rowH=26}
end

local function label(parent,name,font,size,color,align)
	local t=Instance.new("TextLabel");t.Name=name;t.BackgroundTransparency=1;t.BorderSizePixel=0;t.FontFace=font;t.TextSize=size
	t.TextColor3=color;t.TextXAlignment=align or Enum.TextXAlignment.Left;t.TextTruncate=Enum.TextTruncate.AtEnd;t.RichText=false
	t.AutoLocalize=false;t.Text="";t.ZIndex=902;t.Parent=parent
	return t
end

function View.new(gui,board,ask)
	local self=setmetatable({gui=gui,board=board,ask=ask,visible=false,columns={}},View)
	local shade=Instance.new("Frame");shade.Name="DailyBoard";shade.BackgroundColor3=Color3.new(0,0,0);shade.BackgroundTransparency=.45
	shade.Size=UDim2.fromScale(1,1);shade.ZIndex=900;shade.Visible=false;shade.Active=true;shade.Parent=gui
	local card=Kit.frame(shade,"Card","raised",UDim2.fromScale(.5,.5),UDim2.fromOffset(View.Width,360),16)
	card.AnchorPoint=Vector2.new(.5,.5);card.ZIndex=901
	local scale=Instance.new("UIScale");scale.Parent=card;self.scale=scale
	self.title=Kit.text(card,"Title",UICopy.get("deck.daily.boardTitle"),"text",{TextSize=22,ZIndex=902})
	self.sub=Kit.text(card,"Small","","soft",{TextSize=13,ZIndex=902,TextTruncate=Enum.TextTruncate.AtEnd})
	local close=Instance.new("TextButton");close.Name="Close";close.Text="×";close.TextSize=26;close.BackgroundTransparency=1
	close.TextColor3=Color3.new(1,1,1);close.Size=UDim2.fromOffset(44,44);close.AnchorPoint=Vector2.new(1,0);close.Position=UDim2.new(1,-4,0,4);close.ZIndex=903;close.Parent=card
	close.Activated:Connect(function()self:hide()end)
	for _,key in ipairs(View.Columns)do
		local head=Kit.text(card,"Label",UICopy.get("deck.daily."..key),"dim",{TextSize=13,ZIndex=902})
		local rows={}
		for r=1,View.Rows do
			local pill=Instance.new("Frame");pill.Name="Row"..r;pill.BackgroundColor3=View.Gold;pill.BackgroundTransparency=1;pill.BorderSizePixel=0
			pill.ZIndex=901;pill.Parent=card
			local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,8);c.Parent=pill
			rows[r]={pill=pill,rank=label(pill,"Rank",BOLD,15,Color3.new(1,1,1)),name=label(pill,"Name",MEDIUM,15,Color3.new(1,1,1)),
				score=label(pill,"Score",BOLD,15,Color3.new(1,1,1),Enum.TextXAlignment.Right)}
		end
		local empty=Kit.text(card,"Small",UICopy.get("deck.daily.empty"),"soft",{TextSize=13,ZIndex=902,TextWrapped=true})
		self.columns[key]={head=head,rows=rows,empty=empty}
	end
	self.shade,self.card=shade,card
	for _,key in ipairs({"DailyHere","DailyTop"})do
		ReplicatedStorage:GetAttributeChangedSignal(key):Connect(function()if self.visible then self:paint()end end)
	end
	if board then board:GetAttributeChangedSignal("DailyFriends"):Connect(function()if self.visible then self:paint()end end)end
	self:layout(View.geometry(Vector2.new(800,600),false))
	return self
end
-- Places the card for a geometry (View.geometry).
function View:layout(g)
	self.g=g
	self.card.Size=UDim2.fromOffset(g.w,g.h);self.scale.Scale=g.scale
	self.title.TextSize=g.title;self.title.Position,self.title.Size=UDim2.fromOffset(20,if g.phone then 10 else 14),UDim2.fromOffset(if g.phone then 160 else 340,28)
	if g.phone then
		-- the sub on the title's row, to its right, white 14
		-- F3: 14 white, Medium (a direct colour and face: the Small role read small and soft)
		self.sub.TextSize=14;self.sub.FontFace=MEDIUM;self.sub.TextColor3=Color3.new(1,1,1)
		self.sub.Position,self.sub.Size=UDim2.fromOffset(184,14),UDim2.fromOffset(g.w-184-52,22)
	else
		self.sub.TextSize=13;Kit.paint(self.sub,"TextColor3","soft")
		self.sub.Position,self.sub.Size=UDim2.fromOffset(20,42),UDim2.fromOffset(g.w-80,18)
	end
	for index,key in ipairs(View.Columns)do
		local column=self.columns[key]
		local x=20+(index-1)*(g.col+g.gap)
		column.head.TextSize=g.head;column.head.Position,column.head.Size=UDim2.fromOffset(x,g.headY),UDim2.fromOffset(g.col,18)
		if g.phone then column.head.TextColor3=View.Gold;column.head.FontFace=BOLD else Kit.paint(column.head,"TextColor3","dim")end
		for r,row in ipairs(column.rows)do
			row.pill.Visible=r<=g.rows
			row.pill.Position=UDim2.fromOffset(x-6,g.rowY+(r-1)*g.pitch-math.floor((g.rowH-22)/2))
			row.pill.Size=UDim2.fromOffset(g.col+6,g.rowH)
			row.rank.TextSize=g.rank;row.rank.Position,row.rank.Size=UDim2.fromOffset(6,0),UDim2.new(0,g.rankW,1,0)
			row.name.TextSize=g.name;row.name.Position,row.name.Size=UDim2.fromOffset(6+g.rankW,0),UDim2.new(1,-(6+g.rankW+g.scoreW+6),1,0)
			row.score.TextSize=g.score;row.score.Position,row.score.Size=UDim2.new(1,-(g.scoreW+6),0,0),UDim2.new(0,g.scoreW,1,0)
		end
		column.empty.TextSize=if g.phone then 14 else 13
		if g.phone then Kit.paint(column.empty,"TextColor3","text")else Kit.paint(column.empty,"TextColor3","soft")end
		column.empty.Position,column.empty.Size=UDim2.fromOffset(x,g.rowY),UDim2.fromOffset(g.col-4,if g.phone then 64 else 40)
	end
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
	local g=self.g
	for key,attr in pairs({here="DailyHere",top="DailyTop",friends="DailyFriends"})do
		local column=self.columns[key]
		local raw=if key=="friends"then self:friendsRaw()else ReplicatedStorage:GetAttribute(attr)
		local rows=View.rows(raw,me,g.rows)
		column.empty.Visible=#rows==0
		for r,line in ipairs(column.rows)do
			local row=rows[r]
			local color=if row and row.me then View.Gold else Color3.new(1,1,1)
			line.rank.Text=if row then row.rank.."."else ""
			line.name.Text=if row then row.name else ""
			line.score.Text=if row then tostring(row.score)else ""
			line.rank.TextColor3,line.name.TextColor3,line.score.TextColor3=color,color,color
			-- your row: gold on a pill
			line.pill.BackgroundTransparency=if row and row.me then .85 else 1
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
	-- code review: the shade's own size (the gui is inset for the top bar and the notch), not the camera's viewport
	local vp=self.shade.AbsoluteSize
	if vp.X<=0 or vp.Y<=0 then local cam=workspace.CurrentCamera;vp=cam and cam.ViewportSize or Vector2.new(800,600)end
	self:layout(View.geometry(vp,require(ReplicatedStorage.Shared.FeatureFlags).DeckPhoneText==true))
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
