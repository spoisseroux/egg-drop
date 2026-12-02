-- Deck v2 tier ladder (Fable DECK-V2-DESIGN D, PHONE-READABILITY E and F; FeatureFlags.DeckStars): six pips in the
-- in-round Difficulty card, I to V lit to the biggest ball made this round (I and II from the first drop), then a
-- "burst" pip on Medium, Hard and the Daily that lights on the jackpot (two V balls merged). With exactly one V on the
-- board the burst pip pulses and the card says "One more!" (phone) / "Make another!" (desktop). Pips are mini balls in
-- the equipped ball theme's colours (BallThemes.ramp), no numerals. Presentation only.
local Shared=game:GetService("ReplicatedStorage").Shared
local Themes=require(Shared.BallThemes)
local UICopy=require(Shared.UICopy)
local Ladder={}
Ladder.__index=Ladder
Ladder.Burst=table.freeze({body=Color3.fromHex("#FFC14D"),deep=Color3.fromHex("#C98A1A")})
Ladder.Gold=Color3.fromHex("#FFD86B")
local BOLD=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.Bold)

-- Pure: a fresh round (I and II lit from the first drop).
function Ladder.fresh()return{max=2,v=0,jackpot=false}end
-- Pure: the state after a merge that made `tier` (cleared: two V balls merged, the jackpot).
function Ladder.step(state,tier,cleared)
	state=state or Ladder.fresh()
	local out={max=state.max,v=state.v,jackpot=state.jackpot}
	if cleared then
		out.jackpot=true;out.v=math.max(0,out.v-2);out.max=5
	elseif type(tier)=="number"then
		out.max=math.max(out.max,math.clamp(math.floor(tier),1,5))
		if tier>=5 then out.v+=1 end
	end
	return out
end
-- Pure: the "make another" call: a burst pip, exactly one V on the board, no jackpot yet.
function Ladder.calling(state,burst)return burst==true and type(state)=="table"and not state.jackpot and state.v==1 end
-- Pure: the pip size for `count` pips across `inner` points (gap 3), clamped 12..16; nil under 12 (cull the row).
function Ladder.pipSize(inner,count)
	local s=math.floor((inner-(count-1)*3)/count)
	if s<12 then return nil end
	return math.min(16,s)
end

local function color(v)return if typeof(v)=="Color3"then v elseif type(v)=="string"then Color3.fromHex(v)else Color3.new(1,1,1)end

-- card: the Difficulty card frame. opts = {phone, hide = {instances hidden while the ladder shows}, keep = {instances
-- that stay (desktop bars)}, x0 (desktop: where the row starts)}.
function Ladder.new(card,opts)
	local self=setmetatable({card=card,phone=opts.phone==true,hide=opts.hide or {},callHide=opts.callHide or {},x0=opts.x0 or 0,pips={},lit={},shown=false},Ladder)
	local row=Instance.new("Frame");row.Name="TierLadder";row.BackgroundTransparency=1;row.BorderSizePixel=0;row.Visible=false
	row.ZIndex=card.ZIndex+3;row.Parent=card
	self.row=row
	for i=1,6 do
		local pip=Instance.new("Frame");pip.Name="Pip"..i;pip.BorderSizePixel=0;pip.ZIndex=row.ZIndex+1;pip.AnchorPoint=Vector2.new(.5,.5)
		pip.Size=UDim2.fromOffset(0,0);pip.Parent=row -- code review: no 100 x 100 blob before the first layout
		local c=Instance.new("UICorner");c.CornerRadius=UDim.new(1,0);c.Parent=pip
		local stroke=Instance.new("UIStroke");stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;stroke.Parent=pip
		local scale=Instance.new("UIScale");scale.Parent=pip
		local glint=Instance.new("Frame");glint.Name="Glint";glint.BorderSizePixel=0;glint.ZIndex=pip.ZIndex+1;glint.Parent=pip
		local gc=Instance.new("UICorner");gc.CornerRadius=UDim.new(1,0);gc.Parent=glint
		local mark=nil
		if i==6 then
			mark=Instance.new("TextLabel");mark.Name="Mark";mark.BackgroundTransparency=1;mark.Text="✦";mark.TextColor3=Color3.new(1,1,1)
			mark.FontFace=BOLD;mark.Size=UDim2.fromScale(1,1);mark.TextScaled=true;mark.ZIndex=pip.ZIndex+2;mark.AutoLocalize=false;mark.Parent=pip
			local pad=Instance.new("UIPadding");pad.PaddingTop=UDim.new(.2,0);pad.PaddingBottom=UDim.new(.2,0);pad.PaddingLeft=UDim.new(.2,0);pad.PaddingRight=UDim.new(.2,0);pad.Parent=mark
		end
		self.pips[i]={frame=pip,stroke=stroke,scale=scale,glint=glint,mark=mark}
	end
	local label=Instance.new("TextLabel");label.Name="Another";label.BackgroundTransparency=1;label.FontFace=BOLD;label.TextSize=14
	label.TextColor3=Ladder.Gold;label.TextXAlignment=Enum.TextXAlignment.Right;label.ZIndex=row.ZIndex+1;label.Visible=false;label.Parent=row
	label.Text=UICopy.get(if self.phone then "deck.tension.anotherShort"else "deck.tension.another")
	self.label=label
	return self
end
-- Lays the row out in the card (its size now): phone pips per Ladder.pipSize across the card, centred; desktop 13 pt
-- pips from x0, vertically centred. Returns false when the pips do not fit (the row then shows only the call).
function Ladder:layout()
	-- code review: the card's own Offset size (the desktop HUD sits under a content UIScale; AbsoluteSize is scaled)
	local w,h=self.card.Size.X.Offset,self.card.Size.Y.Offset
	if w<=0 or h<=0 then w,h=self.card.AbsoluteSize.X,self.card.AbsoluteSize.Y end
	if w<=0 or h<=0 then self.size=nil;return false end
	local count=if self.burst then 6 else 5
	local size,gap,x
	if self.phone then
		size=Ladder.pipSize(w-20,count);gap=3
		if not size then self.fits=false;size=16;gap=3 else self.fits=true end
		x=math.floor((w-(count*size+(count-1)*gap))/2)
	else
		size,gap=13,3;self.fits=true;x=self.x0
	end
	self.size=size
	self.row.Position=UDim2.fromOffset(0,0);self.row.Size=UDim2.fromOffset(w,h)
	for i,p in ipairs(self.pips)do
		local on=i<=count
		p.frame.Visible=on and(self.fits or i>=5)
		p.frame.Size=UDim2.fromOffset(size,size)
		local slot=if i==6 then count else i
		p.frame.Position=UDim2.fromOffset(x+(slot-1)*(size+gap)+size/2,math.floor(h/2))
		local g=math.max(3,math.floor(size*.25))
		p.glint.Size=UDim2.fromOffset(g,g);p.glint.Position=UDim2.fromOffset(math.floor(size*.18),math.floor(size*.16))
	end
	self.label.Size=UDim2.fromOffset(math.max(40,w-20),h);self.label.Position=UDim2.fromOffset(0,0)
	return self.fits
end
local function paintPip(p,tier,lit,burst)
	local body,deep,light
	if burst then body,deep,light=Ladder.Burst.body,Ladder.Burst.deep,Color3.new(1,1,1)
	else
		local r=Themes.ramp(tier)
		body,deep,light=color(r and r.body),color(r and r.deep),color(r and r.light)
	end
	p.frame.BackgroundColor3=body
	p.frame.BackgroundTransparency=if lit then 0 else .8
	p.stroke.Color=deep;p.stroke.Thickness=if lit then 2 else 1.5;p.stroke.Transparency=if lit then 0 else .5
	p.glint.BackgroundColor3=light;p.glint.Visible=lit and not burst
	if p.mark then p.mark.TextTransparency=if lit then 0 else .5 end
end
-- view = nil (hidden) or {state = Ladder state, burst = bool, reduced = bool}.
function Ladder:set(view)
	local show=view~=nil
	if show~=self.shown then
		self.shown=show;self.row.Visible=show
		for _,item in ipairs(self.hide)do if item then item.Visible=not show end end
		if not show then self.lit={};self:stopPulse()end
	end
	if not show then for _,item in ipairs(self.callHide)do if item then item.Visible=true end end;return end
	local burst=view.burst==true
	if self.burst~=burst or not self.size then self.burst=burst;self:layout()end
	-- code review: no size yet (the card is not laid out): stay hidden until a later set() can place the pips
	if not self.size then self.row.Visible=false;return end
	self.row.Visible=true
	local st=view.state or Ladder.fresh()
	self.reduced=view.reduced==true
	local calling=Ladder.calling(st,burst)
	for i=1,5 do
		local lit=i<=st.max
		paintPip(self.pips[i],i,lit,false)
		if lit and not self.lit[i]and not self.reduced and self.size then self:pop(i,1.35)end
		self.lit[i]=lit
	end
	if burst then
		local lit=st.jackpot==true
		paintPip(self.pips[6],6,lit,true)
		if lit and not self.lit[6]and not self.reduced then self:pop(6,1.6)end
		self.lit[6]=lit
	end
	-- the call: on a phone (or a card too small for the row) only V and the burst pip stay, the words to their left
	-- Studio check: beside the pips "Make another!" ran out of the desktop card, so every call is V + burst at the right with
	-- the words to their left (the desktop bars step aside while it calls; "One more!" when the long one does not fit)
	local compactCall=calling
	for _,item in ipairs(self.callHide)do if item then item.Visible=not calling end end
	for i=1,4 do self.pips[i].frame.Visible=not compactCall and self.fits and true or false end
	self.pips[5].frame.Visible=true
	self.label.Visible=calling
	if calling then
		local count=if burst then 6 else 5
		local s=self.size or 14
		local right=self.pips[count].frame.Position.X.Offset+s/2
		if compactCall then
			-- V then the burst pip at the right, "One more!" to their left
			self.pips[6].frame.Position=UDim2.fromOffset(right-s/2,self.pips[6].frame.Position.Y.Offset)
			self.pips[5].frame.Position=UDim2.fromOffset(right-s-3-s/2,self.pips[5].frame.Position.Y.Offset)
			self.label.TextXAlignment=Enum.TextXAlignment.Right
			local room=math.max(20,right-2*s-3-8-10)
			if not self.phone then
				local long=UICopy.get("deck.tension.another")
				local w=game:GetService("TextService"):GetTextSize(long,14,Enum.Font.BuilderSansBold,Vector2.new(400,40)).X
				self.label.Text=if w<=room then long else UICopy.get("deck.tension.anotherShort")
			end
			self.label.Size=UDim2.fromOffset(room,self.row.Size.Y.Offset);self.label.Position=UDim2.fromOffset(10,0)
		else
			self.label.TextXAlignment=Enum.TextXAlignment.Left
			self.label.Position=UDim2.fromOffset(right+8,0);self.label.Size=UDim2.fromOffset(math.max(20,self.row.Size.X.Offset-right-12),self.row.Size.Y.Offset)
		end
		self.pips[5].stroke.Color=Color3.new(1,1,1);self.pips[5].stroke.Thickness=2
		self:startPulse()
	else
		if self.wasCalling then self:layout()end
		self:stopPulse()
	end
	self.wasCalling=calling
end
function Ladder:pop(i,peak)
	local scale=self.pips[i].scale
	scale.Scale=peak
	game:GetService("TweenService"):Create(scale,TweenInfo.new(.18,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Scale=1}):Play()
end
-- The burst pip's pulse (1.2 Hz: scale 1 to 1.18, a gold ring 2 to 4); Reduced Motion: a steady gold ring 3.
function Ladder:startPulse()
	local p=self.pips[6]
	if not p.frame.Visible then return end
	p.stroke.Color=Ladder.Gold
	if self.reduced then self:stopPulse();p.stroke.Thickness=3;p.stroke.Transparency=0;return end
	if self.pulse then return end
	local t0=os.clock()
	self.pulse=game:GetService("RunService").RenderStepped:Connect(function()
		if not self.row.Parent then self:stopPulse();return end
		local k=(math.sin((os.clock()-t0)*math.pi*2*1.2)+1)/2
		p.scale.Scale=1+.18*k;p.stroke.Thickness=2+2*k;p.stroke.Transparency=.2+.4*k
	end)
end
function Ladder:stopPulse()
	if self.pulse then self.pulse:Disconnect();self.pulse=nil end
	local p=self.pips[6];if p then p.scale.Scale=1 end
end
return Ladder
