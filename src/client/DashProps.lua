-- Garden Dash local props (V3-DASH-BUILD-PLAN-2026-11-22, slice S7): the six hoops and the lucky clovers of the layout
-- being raced, the Smash-style tags over the racing pets and the balloon over the start. Placeholder parts until the art lands (Fable). Everything is local,
-- anchored, and never collides, touches or answers a raycast. Made once, the first time a race is shown, and reused;
-- a frame writes a part only while the hoops rise or sink. At most Props.MaxParts parts in all.
local Course=require(game:GetService("ReplicatedStorage").Shared.DashCourse)
local Grid=require(game:GetService("ReplicatedStorage").Shared.DashGrid)
local Props={};Props.__index=Props
Props.MaxParts=60
Props.FolderName="GardenDashLocal"
Props.RiseSeconds=.6
Props.Sunk=1.4
Props.HoopWidth=4.4
Props.Hoop=Color3.fromHex("#FF8FC0")
Props.HoopTop=Color3.fromHex("#FFF4DC")
Props.Clover=Color3.fromHex("#43DB5F")
Props.MaxClovers=4
Props.MaxTags=8
Props.TagSize=Vector2.new(84,22)
Props.TagGap=4
Props.Balloon=Color3.fromHex("#FF6B6B")
Props.Flag=Color3.fromHex("#FFD23F")
Props.BalloonSize=5
Props.BalloonHeight=16 -- its middle, over the start line
Props.BalloonBob=.6
Props.BalloonPeriod=4
local UP=Vector3.yAxis

local function part(parent,name,size,color,shape)
	local item=Instance.new("Part")
	item.Name=name;item.Size=size;item.Color=color
	if shape then item.Shape=shape end
	item.Anchored=true;item.CanCollide=false;item.CanQuery=false;item.CanTouch=false;item.CastShadow=false
	item.Material=Enum.Material.SmoothPlastic
	item.Parent=parent
	return item
end
local function frameAt(cs,lane,count)
	local x,y,z,yaw=Grid.at(cs,false,lane,count)
	return CFrame.new(x,y,z)*CFrame.Angles(0,yaw,0)
end
-- The clover's spot for a lane past a hurdle, in cs (pure).
function Props.cloverAt(plan)
	if type(plan)~="table"or type(plan.cloverHurdle)~="number"or plan.cloverHurdle<1 then return nil end
	local hurdle=Course.hurdles(plan.layout)[plan.cloverHurdle]
	return hurdle and hurdle+Course.CloverPast
end
function Props.new(parent)
	return setmetatable({parent=parent,hoops={},clovers={},tags={},order={},share=0,want=0,count=0},Props)
end
function Props:make(name,size,color,shape)
	if self.count>=Props.MaxParts then return nil end
	if not self.folder then
		local folder=Instance.new("Folder")
		folder.Name=Props.FolderName
		folder.Parent=self.parent
		self.folder=folder
	end
	self.count+=1
	return part(self.folder,name,size,color,shape)
end
-- Shows a layout (plan = Sim.publicPlan). The hoops rise over RiseSeconds, or at once when `still`.
function Props:show(plan,still)
	self.still=still==true
	if self.plan~=plan then
		self.plan=plan
		for index,cs in ipairs(Course.hurdles(plan.layout))do
			local hoop=self.hoops[index]
			if not hoop then
				hoop={left=self:make("HoopLeft",Vector3.new(.22,.8,.22),Props.Hoop),right=self:make("HoopRight",Vector3.new(.22,.8,.22),Props.Hoop),
					top=self:make("HoopTop",Vector3.new(Props.HoopWidth,.2,.2),Props.HoopTop)}
				self.hoops[index]=hoop
			end
			hoop.at=frameAt(cs)
		end
		local at=Props.cloverAt(plan)
		for slot=1,Props.MaxClovers do
			local lane=at and plan.clovers[slot]
			local clover=self.clovers[slot]
			if lane and not clover then
				clover={part=self:make("Clover",Vector3.new(.5,.5,.5),Props.Clover,Enum.PartType.Ball)}
				self.clovers[slot]=clover
			end
			if clover then
				clover.lane=lane
				if lane then clover.at=frameAt(at,lane,plan.count)*CFrame.new(0,.4,0)end
				clover.taken=lane==nil
			end
		end
		self.share=0
		self:place()
	end
	self.want=1
end
function Props:hide()self.want=0 end
-- The clover in this lane was picked up.
function Props:pick(lane)
	for _,clover in ipairs(self.clovers)do
		if clover.lane==lane and not clover.taken then
			clover.taken=true
			if clover.part then clover.part.Transparency=1 end
			return true
		end
	end
	return false
end
function Props:place()
	local shown=self.share>0
	local transparency=if shown then 0 else 1
	local drop=UP*(-Props.Sunk*(1-self.share))
	for _,hoop in ipairs(self.hoops)do
		if hoop.left then hoop.left.CFrame=hoop.at*CFrame.new(-Props.HoopWidth/2,.4,0)+drop;hoop.left.Transparency=transparency end
		if hoop.right then hoop.right.CFrame=hoop.at*CFrame.new(Props.HoopWidth/2,.4,0)+drop;hoop.right.Transparency=transparency end
		if hoop.top then hoop.top.CFrame=hoop.at*CFrame.new(0,.8,0)+drop;hoop.top.Transparency=transparency end
	end
	for _,clover in ipairs(self.clovers)do
		if clover.part then
			if clover.at then clover.part.CFrame=clover.at+drop end
			clover.part.Transparency=if clover.taken then 1 else transparency
		end
	end
end
function Props:step(dt)
	if self.share==self.want then return end
	local move=if self.still then 1 else dt/Props.RiseSeconds
	self.share=if self.want>self.share then math.min(self.want,self.share+move)else math.max(self.want,self.share-move)
	self:place()
	if self.share==0 and self.want==0 then self.plan=nil end
end
-- Tags over the racing pets, Smash style (Spencer 2026-12-01 (smash tags): "label them cpu over their heads? or name
-- tags above their heads if their real peoples pet? with their names? kinda like smash tags in game"). One
-- BillboardGui per seat on that seat's anchor part (no other parts: the eight anchors are in the part budget).
-- The rule, for a racer and an onlooker alike: every racing pet wears its seat's tag from the lock until it is home.
--   * a player's pet: its owner's DisplayName (DashClient; the pet's name if the owner is gone), never translated;
--   * a CPU pal: "CPU" (UICopy dash.cpu, so it translates), on a grey pill;
--   * the pill is its seat's colour (Props.SeatColours, P1 to P8 like Smash slots), white text with a dark edge;
--   * your own pet's tag keeps its seat colour and a lemon chevron under it, bobbing, so you can find yourself.
-- On top of the world (AlwaysOnTop), seen to Props.Reach (an onlooker: Props.OnlookerReach). None hidden: odd lanes
-- just over the head, even lanes a tier higher, and any two that still overlap push the farther one up (Props.tiers).
-- They pop in left to right at the lock and fade out over FadeSeconds when the pet is home.
-- Feed it with tag() (the text), tagAt() (where, every frame) and placeTags() once a frame: a tag nothing moved this
-- frame hides.
Props.NameH=22
Props.NamePad=9
Props.NameMax=104
Props.TierPx=30
Props.Stem=6
Props.Reach=90
Props.OnlookerReach=60
Props.FadeSeconds=.3
Props.PopSeconds=.15
Props.PopGap=.04
Props.Chevron=14
Props.MaxTiers=8
Props.Ink=Color3.fromHex("#15143A")
Props.Lemon=Color3.fromHex("#FFE14D")
Props.Text=Color3.fromHex("#FFFFFF")
Props.Cpu=Color3.fromHex("#8C92A8")
Props.SeatColours=table.freeze({Color3.fromHex("#FF5A5A"),Color3.fromHex("#4D8DFF"),Color3.fromHex("#FFC83D"),Color3.fromHex("#3DCC6A"),
	Color3.fromHex("#FF7AD9"),Color3.fromHex("#FF9A3D"),Color3.fromHex("#9B7BFF"),Color3.fromHex("#3DD6D0")})
-- A tag's pill colour: grey for a CPU, else its seat's.
function Props.pillColour(slot,cpu)
	if cpu then return Props.Cpu end
	local n=#Props.SeatColours
	return Props.SeatColours[((tonumber(slot)or 1)-1)%n+1]
end

-- Text width in px (FredokaOne), remembered; specs swap it.
local measured={}
function Props.measure(text,size)
	local key=text.."|"..size
	if measured[key]then return measured[key]end
	local ok,bounds=pcall(function()
		return game:GetService("TextService"):GetTextSize(text,size,Enum.Font.FredokaOne,Vector2.new(1000,100))
	end)
	local width=if ok and typeof(bounds)=="Vector2"then math.ceil(bounds.X)else math.ceil(#text*size*.55)
	measured[key]=width
	return width
end
-- Pure: a tier for each tag. list = {{lane, x, y (the head on screen, px), w, away}}; odd lanes start at tier 0,
-- even lanes at tier 1; while two overlap, the farther one goes up a tier. Never hides one.
function Props.tiers(list)
	local tier={}
	for index,item in ipairs(list)do tier[index]=if(item.lane or index)%2==0 then 1 else 0 end
	local function overlap(i,j)
		local a,b=list[i],list[j]
		return math.abs(a.x-b.x)<(a.w+b.w)/2+Props.TagGap
			and math.abs((a.y-tier[i]*Props.TierPx)-(b.y-tier[j]*Props.TierPx))<Props.NameH+Props.TagGap
	end
	for _=1,#list*Props.MaxTiers do
		local moved=false
		for i=1,#list do
			for j=i+1,#list do
				if overlap(i,j)then
					local far=if(list[i].away or 0)>=(list[j].away or 0)then i else j
					if tier[far]<Props.MaxTiers then tier[far]+=1;moved=true end
				end
			end
		end
		if not moved then break end
	end
	return tier
end

local function node(class,parent,props)
	local item=Instance.new(class)
	for key,value in pairs(props)do item[key]=value end
	item.Parent=parent
	return item
end
function Props:ensureTag(slot)
	local tag=self.tags[slot]
	if tag or slot>Props.MaxTags then return tag end
	local anchor=self:make("PalTag",Vector3.new(.1,.1,.1),Props.Cpu)
	if not anchor then return nil end
	anchor.Transparency=1
	local board=node("BillboardGui",anchor,{Name="Tag",Size=UDim2.fromOffset(Props.TagSize.X,Props.TagSize.Y),LightInfluence=0,MaxDistance=Props.Reach,
		Adornee=anchor,Enabled=false,AlwaysOnTop=true,SizeOffset=Vector2.new(0,.5),ResetOnSpawn=false})
	local holder=node("Frame",board,{Name="Holder",BackgroundTransparency=1,Size=UDim2.fromScale(1,1)})
	local scale=node("UIScale",holder,{Scale=1})
	local pill=node("Frame",holder,{Name="Pill",BackgroundColor3=Props.Cpu,BackgroundTransparency=.1,BorderSizePixel=0,Size=UDim2.fromOffset(Props.TagSize.X,Props.TagSize.Y)})
	node("UICorner",pill,{CornerRadius=UDim.new(.5,0)})
	local stroke=node("UIStroke",pill,{Color=Props.Ink,Thickness=2})
	local label=node("TextLabel",pill,{Name="Name",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),TextColor3=Props.Text,TextStrokeColor3=Props.Ink,
		TextStrokeTransparency=0,Font=Enum.Font.FredokaOne,TextSize=13,TextTruncate=Enum.TextTruncate.AtEnd,AutoLocalize=false,Text=""})
	local stem=node("Frame",holder,{Name="Stem",BackgroundColor3=Props.Ink,BorderSizePixel=0,Size=UDim2.fromOffset(2,0),Visible=false})
	local chevron=node("Frame",holder,{Name="Chevron",BackgroundTransparency=1,Size=UDim2.fromOffset(Props.Chevron,Props.Chevron),Visible=false})
	for side=-1,1,2 do
		local bar=node("Frame",chevron,{Name="Bar",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5-side*.2,.42),Size=UDim2.fromOffset(4,11),Rotation=side*40,
			BackgroundColor3=Props.Lemon,BorderSizePixel=0})
		node("UICorner",bar,{CornerRadius=UDim.new(.5,0)})
		node("UIStroke",bar,{Color=Props.Ink,Thickness=1.5})
	end
	tag={part=anchor,board=board,holder=holder,scale=scale,pill=pill,stroke=stroke,label=label,stem=stem,chevron=chevron,alpha=0,text="",cpu=false}
	self.tags[slot]=tag
	return tag
end
-- The text over a seat's pet: an owner's DisplayName, or with `cpu` the CPU label (UICopy dash.cpu, translated;
-- `text` is ignored). Returns the tag, or nil past the budget.
function Props:tag(slot,text,cpu)
	local tag=self:ensureTag(slot)
	if not tag then return nil end
	tag.cpu=cpu==true
	tag.text=if tag.cpu then require(game:GetService("ReplicatedStorage").Shared.UICopy).get("dash.cpu")else text or""
	tag.used=true
	return tag
end
-- Where the seat's pet's head is this frame, and what it is doing: info = {lane, pal, mine, finished}.
function Props:tagAt(slot,position,info)
	local tag=self:ensureTag(slot)
	if not tag then return end
	tag.part.Position=position
	tag.used=true;tag.touched=true
	tag.info=info or tag.info
end
function Props:untag(slot)
	local tag=self.tags[slot]
	if tag then tag.used=false;tag.touched=false;tag.mode=nil;tag.alpha=0;tag.board.Enabled=false end
end
-- One tag's look; written only when it changes.
local function dress(tag,slot,tier,width,mine,reach)
	local key=table.concat({slot,tier,width,tag.text,tostring(tag.cpu),tostring(mine),reach},"|")
	if tag.dressed==key then return end
	tag.dressed=key
	local board,pill,label=tag.board,tag.pill,tag.label
	local h=Props.NameH
	local chev=if mine then Props.Chevron+2 else 0
	local stem=tier*Props.TierPx+Props.Stem
	board.AlwaysOnTop=true
	board.MaxDistance=reach
	board.Size=UDim2.fromOffset(width,h+chev+stem)
	pill.Visible=true
	pill.Size=UDim2.fromOffset(width,h)
	pill.BackgroundColor3=Props.pillColour(slot,tag.cpu)
	tag.stroke.Enabled=true
	label.AutoLocalize=tag.cpu==true;label.Text=tag.text -- names are proper names; only the CPU label is UICopy
	label.TextColor3=Props.Text;label.TextStrokeColor3=Props.Ink
	label.Position=UDim2.fromOffset(Props.NamePad,0);label.Size=UDim2.new(1,-Props.NamePad*2,1,0)
	label.TextXAlignment=Enum.TextXAlignment.Center
	tag.chevron.Visible=mine
	tag.chevronX,tag.chevronY,tag.bob=math.floor((width-Props.Chevron)/2),h+1,nil
	tag.chevron.Position=UDim2.fromOffset(tag.chevronX,tag.chevronY)
	tag.stem.Visible=true
	tag.stem.Position=UDim2.fromOffset(math.floor(width/2)-1,h+chev);tag.stem.Size=UDim2.fromOffset(2,stem)
end
-- Once a frame. anchor: the player's own pet (nil = none; how far a tag is when the projection gives no depth).
-- project(position) -> screen x, y in px and depth, or nil off screen. ctx: {viewer = "racer" | "onlooker", now, dt,
-- reduced, off (no race on this screen: every tag goes)}.
function Props:placeTags(anchor,project,ctx)
	ctx=ctx or {}
	local now,dt,reduced=ctx.now or 0,ctx.dt or 0,ctx.reduced==true
	local reach=if ctx.viewer=="onlooker"then Props.OnlookerReach else Props.Reach
	self.popAt=self.popAt or {}
	local shown=self.order
	table.clear(shown)
	for slot,tag in pairs(self.tags)do
		local info=tag.info or {}
		tag.slot=slot
		tag.want=ctx.off~=true and tag.used==true and tag.touched==true and not info.finished and tag.text~=""
		if tag.want then
			local x,y,depth=project(tag.part.Position)
			if x then
				tag.x,tag.y=x,y
				tag.away=if type(depth)=="number"then depth elseif anchor then(tag.part.Position-anchor).Magnitude else 0
				tag.width=math.clamp(Props.NamePad*2+Props.measure(tag.text,13),40,Props.NameMax)
				table.insert(shown,tag)
			end
		else self.popAt[tag]=nil end
	end
	-- Tiers: measured, odd lanes low, even a tier up, overlaps pushed up. Off screen keeps its last tier.
	table.sort(shown,function(a,b)return a.slot<b.slot end)
	local list={}
	for index,tag in ipairs(shown)do list[index]={lane=tag.info and tag.info.lane or tag.slot,x=tag.x,y=tag.y,w=tag.width,away=tag.away}end
	local tiers=Props.tiers(list)
	for index,tag in ipairs(shown)do tag.tier=tiers[index]end
	-- Each tag pops the first frame it is seen, left to right, PopGap after the one before.
	local fresh={}
	for _,tag in ipairs(shown)do if not self.popAt[tag]then table.insert(fresh,tag)end end
	table.sort(fresh,function(a,b)return a.x<b.x end)
	for _,tag in ipairs(fresh)do
		local at=math.max(now,self.popNext or now)
		self.popAt[tag]=at
		self.popNext=at+Props.PopGap
	end
	for slot,tag in pairs(self.tags)do
		local want=tag.want
		local mine=want and tag.info~=nil and tag.info.mine==true
		if want then
			tag.mode="tag"
			dress(tag,slot,tag.tier or 0,tag.width or Props.TagSize.X,mine,reach)
		end
		-- Pop in, fade out over FadeSeconds (at once with Reduced Motion).
		if want or reduced then tag.alpha=if want then 1 else 0
		else tag.alpha=math.max(0,tag.alpha-dt/Props.FadeSeconds)end
		local on=tag.alpha>0
		if tag.board.Enabled~=on then tag.board.Enabled=on end
		if on then
			local fade=1-tag.alpha
			if tag.shownFade~=fade then
				tag.shownFade=fade
				tag.pill.BackgroundTransparency=.1+.9*fade;tag.label.TextTransparency=fade;tag.label.TextStrokeTransparency=fade
				tag.stroke.Transparency=fade;tag.stem.BackgroundTransparency=fade
			end
			local pop=1
			if want and self.popAt[tag]and not reduced then
				pop=.8+.2*math.clamp((now-self.popAt[tag])/Props.PopSeconds,0,1)
			end
			if tag.scale.Scale~=pop then tag.scale.Scale=pop end
			if mine then
				local bob=if reduced then 0 else math.floor(2*math.sin(now*math.pi*2)+.5)
				if tag.bob~=bob then tag.bob=bob;tag.chevron.Position=UDim2.fromOffset(tag.chevronX or 0,(tag.chevronY or 0)+bob)end
			end
		else tag.mode=nil end
		tag.touched=false
	end
end
-- The balloon over the start arch, tall enough to see from the arrival dais (96, 66). Placeholder: a ball and a flag.
-- Beta 17 (WORLD-ALIVE-LOOK section 3) and GARDEN-PLAY-BRIEF-2 section 7: while the server's gate is the fete set
-- (GardenDash's Fete attribute, the Alive `scene` switch), the hot-air balloon (DashBalloon: its own parts, folder and
-- budget, the bunting, the starter mascot and the countdown cues) in place of the ball.
function Props.fete(world)
	local gate=(world or workspace):FindFirstChild("GardenDash")
	return gate~=nil and gate:GetAttribute("Fete")==true
end
-- Once a frame. cue (nil: no race): {raceId, goAt (GO on the clock `now` is on), phase}, for the fete balloon's beats.
function Props:balloon(now,still,cue,dt)
	local fete=Props.fete(self.parent)
	if fete then
		if self.sky then
			self.sky.ball:Destroy();self.sky.flag:Destroy()
			self.count-=2
			self.sky=nil
		end
		if not self.fair then
			local ok,made=pcall(function()return require(script.Parent.DashBalloon).new(self.parent)end)
			if not ok then warn("[Dash] balloon: "..tostring(made));self.fairFailed=true end
			self.fair=if ok then made else nil
		end
		if self.fair then self.fair:frame(now,still,cue,dt)end
		return
	end
	if self.fair then self.fair:destroy();self.fair=nil end
	local made=self.sky
	if not made then
		local ball=self:make("Balloon",Vector3.one*Props.BalloonSize,Props.Balloon,Enum.PartType.Ball)
		local flag=self:make("BalloonFlag",Vector3.new(.2,1.6,3),Props.Flag)
		if not ball or not flag then return end
		local x,y,z=Course.at(0)
		made={ball=ball,flag=flag,at=CFrame.new(x,y+Props.BalloonHeight,z)}
		self.sky=made
	end
	local up=if still then 0 else Props.BalloonBob*math.sin(now/Props.BalloonPeriod*math.pi*2)
	if made.up==up then return end
	made.up=up
	made.ball.CFrame=made.at*CFrame.new(0,up,0)
	made.flag.CFrame=made.at*CFrame.new(0,up-Props.BalloonSize/2-1,0)
end
function Props:destroy()
	if self.fair then self.fair:destroy();self.fair=nil end
	if self.folder then self.folder:Destroy();self.folder=nil end
	table.clear(self.hoops);table.clear(self.clovers);table.clear(self.tags);table.clear(self.order)
	self.sky=nil
	self.plan,self.share,self.want,self.count=nil,0,0,0
end
return Props
