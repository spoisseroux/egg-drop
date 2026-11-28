-- The fruit's little reward over my pet (beta 46 notes 11-12; Spencer: "should like a little stat boost etc?"). When the
-- server has saved a fruit my pet ate (FruitHost's {kind = "fed", xp, stat?, statXp?}), LifePet draws this over the pet:
-- "+2 ♥" in the Heart colour and, for a boosted fruit, "+1 Power" in that stat's colour, popping in, rising Rise studs
-- and fading over Time; the pet does a happy wiggle (Wiggle: a few quick side-to-side rolls, easing out). Reduced
-- Motion: the words stay put and fade, no wiggle. The owner's own client only; looks only (the save already holds it).
-- Nothing here when the fruit paid nothing (a maxed Heart and no boost).
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Shared=ReplicatedStorage:WaitForChild("Shared")
local UICopy=require(Shared:WaitForChild("UICopy"))
local Catalog=require(Shared:WaitForChild("StatCatalog"))

local Popup={};Popup.__index=Popup
Popup.Time=1.8      -- seconds on screen
Popup.Rise=1.3      -- studs it floats up
Popup.Pop=.18       -- the pop-in (scale 0 -> Overshoot -> 1)
Popup.Overshoot=1.18
Popup.Fade=.5       -- the last seconds fade out
Popup.Height=2.2    -- studs over the pet's origin at worldScale 1
Popup.Line=table.freeze({width=3.4,height=.8,gap=.08})  -- studs a line
Popup.Wiggle=table.freeze({time=.6,swings=3,angle=9})   -- degrees, a roll about the pet's facing

local function smooth(x)x=math.clamp(x,0,1);return x*x*(3-2*x)end
local function whole(n,low)return type(n)=="number"and n==n and n%1==0 and n>=(low or 0)and n<1e6 end

-- Pure: the lines a "fed" packet shows, top first: {text, colour, stat}. The Heart line when xp > 0, the stat line when
-- the server paid a boost (statXp > 0 for a known stat). Empty for anything else.
function Popup.lines(packet)
	local out={}
	if type(packet)~="table"or packet.kind~="fed"then return out end
	if whole(packet.xp,1)then
		table.insert(out,{text=UICopy.get("fruit.popHeart",{xp=packet.xp}),colour=Catalog.ById.heart.color,stat="heart"})
	end
	local stat=type(packet.stat)=="string"and Catalog.ById[packet.stat]or nil
	if stat and stat.id~="heart"and whole(packet.statXp,1)then
		table.insert(out,{text=UICopy.get("fruit.popStat",{xp=packet.statXp,stat=UICopy.get("stats.name."..stat.id)}),
			colour=stat.color,stat=stat.id})
	end
	return out
end

-- Pure: at `t` seconds, the rise (studs), the scale and the transparency. Reduced: no rise and no pop.
function Popup.at(t,reduced)
	if type(t)~="number"or t~=t or t<0 then t=0 end
	local P=Popup
	local scale=1
	if not reduced and t<P.Pop then
		local u=t/P.Pop
		scale=if u<.6 then P.Overshoot*smooth(u/.6)else P.Overshoot+(1-P.Overshoot)*smooth((u-.6)/.4)
	end
	local rise=if reduced then 0 else P.Rise*(1-(1-math.clamp(t/P.Time,0,1))^2)
	local fade=math.clamp((t-(P.Time-P.Fade))/P.Fade,0,1)
	return rise,scale,fade
end

-- Pure: the wiggle's roll (radians) at `t`; 0 once done or Reduced.
function Popup.wiggle(t,reduced)
	local W=Popup.Wiggle
	if reduced or type(t)~="number"or t~=t or t<0 or t>=W.time then return 0 end
	local u=t/W.time
	return math.rad(W.angle)*math.sin(u*W.swings*2*math.pi)*(1-u)
end

-- Draws the lines over `position` (the pet's origin) at `now`; scale: the pet's worldScale. nil with nothing to show.
function Popup.new(world,position,lines,now,reduced,scale)
	if typeof(position)~="Vector3"or type(lines)~="table"or #lines==0 then return nil end
	scale=if type(scale)=="number"and scale>0 and scale<10 then scale else 1
	local L=Popup.Line
	local self=setmetatable({start=now,reduced=reduced==true,labels={}},Popup)
	local p=Instance.new("Part")
	p.Name="FruitPopup"
	p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow,p.Transparency=true,false,false,false,false,1
	p.Size=Vector3.new(.1,.1,.1)
	self.from=position+Vector3.new(0,Popup.Height*scale,0)
	p.CFrame=CFrame.new(self.from)
	local gui=Instance.new("BillboardGui")
	gui.Name="Reward"
	local height=#lines*L.height+(#lines-1)*L.gap
	gui.Size=UDim2.fromScale(L.width,height)
	gui.LightInfluence=0
	gui.AlwaysOnTop=false
	gui.MaxDistance=80
	gui.Parent=p
	self.size=Vector2.new(L.width,height)
	for i,line in ipairs(lines)do
		local label=Instance.new("TextLabel")
		label.Name="Line"..i
		label.BackgroundTransparency=1
		label.AnchorPoint=Vector2.new(.5,.5)
		label.Position=UDim2.fromScale(.5,((i-1)*(L.height+L.gap)+L.height/2)/height)
		label.Size=UDim2.fromScale(1,L.height/height)
		label.Font=Enum.Font.BuilderSansExtraBold
		label.TextScaled=true
		label.Text=line.text
		label.TextColor3=line.colour
		local stroke=Instance.new("UIStroke")
		stroke.Color=Color3.fromHex("#4A2E3A")
		stroke.Thickness=2
		stroke.Transparency=.15
		stroke.Parent=label
		label.Parent=gui
		table.insert(self.labels,{label=label,stroke=stroke})
	end
	self.part,self.gui=p,gui
	p.Parent=world or workspace
	-- Code review (beta 47, 1): a popup whose pet stops being driven never stays frozen in the world
	pcall(function()game:GetService("Debris"):AddItem(p,Popup.Time+1)end)
	return self
end

-- One frame: false once it is done (and gone).
function Popup:step(now)
	if not self.part then return false end
	local t=now-self.start
	if t>=Popup.Time then self:destroy();return false end
	local rise,scale,fade=Popup.at(t,self.reduced)
	self.part.CFrame=CFrame.new(self.from+Vector3.new(0,rise,0))
	self.gui.Size=UDim2.fromScale(self.size.X*scale,self.size.Y*scale)
	for _,entry in ipairs(self.labels)do
		entry.label.TextTransparency=fade
		entry.stroke.Transparency=.15+.85*fade
	end
	return true
end
function Popup:destroy()
	if self.part then pcall(function()self.part:Destroy()end)end
	self.part,self.gui,self.labels=nil,nil,{}
end

return Popup
