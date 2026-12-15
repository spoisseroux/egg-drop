-- Come to you, the client half (garden slice G1 part 3, artifacts/qa-2026-12-09/SLICE-G1-PLAN.md revised after the
-- architect review; Fable's LIVING-GARDEN-DESIGN section 4; the look and sound: Fable's G1 brief
-- artifacts/qa-2026-12-09/G1-FABLE-BRIEF.md sections 1, 2 and 4). The Alive `come` switch (missing = OFF). RoomView
-- creates it; nothing is built or read while the switch is off.
--   whistle  a 48 px round key left of Menu (8 px gap, the dock's row and look), its 24 px DockGlyph drawn in frames (a
--            whistle: body ring, mouthpiece, pea, two ticks), the dock's round press spring. Shown in the garden roam
--            while the board says ComeReady (the switch on and the save's first petting saved). On a sent call the ticks
--            flash pink 0.3 s; through the 1.5 s gap the glyph sits at 0.55 and the key does not light, and over the
--            last 0.2 s it comes back with a 1.08 to 1 scale.
--   edge     a 44 px disc in the dock's panel colour with a 2 px bond-colour ring, the bond heart in the middle and a
--            bond-colour pointer (PetTrail's Trail.edge placement), while my pet is off screen and the first-session
--            trail chip is not showing; it scales in 1.12 to 1 once. A tap calls too.
--   call     a local gate first (the switch, ready, the roam free, the pet not held, the 1.5 s gap: extra taps are a
--            no-op, no sound), then the player's two notes (count_blip at 1.0 and, 0.13 s later, 1.335; the pet's
--            chirp at 1.19 and 1.59 where count_blip does not play), ears up (the pet's greet), the heart's pop
--            (onCall) and GardenIntent {kind = "call"}. The server decides (GardenCome).
--   answer   the pet's own `pet` cue when its replicated action becomes comeRun (a refused call: no answer).
--   arrival  comeRun -> comeSit (a call or the join's arrival run reaching my feet): `land` at 1.3 with the landing
--            puff (PetPoof), a one-second bond-colour ground ring and the light haptic tick. Reduced Motion: no puff,
--            the ring without its grow, no scale-ins.
-- deps: controls (the dock frame), gui (the HUD ScreenGui), progress (my board folder: ComeReady), audio, cue() -> the
--   pet's voice cue, pet() -> my garden visual, actor() -> my garden actor (the snapshot's), roam() -> true while the
--   garden roam is free (no focus, menu, deck, dash, busy), reduced(), color(pet) -> the bond colour, image (the bond
--   heart), onCall() (the heart's pop), trailChip() -> true while the trail chip shows, on() (default
--   Alive.on("come")), remote (default Remotes.GardenIntent), clock() (specs), build (false: no instances).
local Trail=require(script.Parent.PetTrail)
local Come={};Come.__index=Come
Come.Gap=1.5        -- s between calls (the server's gap too)
Come.Key=48         -- px, the dock circles' size
Come.Glyph=24       -- px, the dock glyphs' size
Come.KeyGap=8       -- px between the whistle and Menu
Come.Edge=44        -- px, the edge key
Come.EdgeInset=10
Come.EdgeStroke=2
Come.EdgeHeart=22
Come.Pointer=10
Come.Appear=table.freeze({from=1.12,time=.25})
Come.Dim=.55        -- the glyph's transparency through the gap
Come.Return=.2      -- s: the last part of the gap, the glyph comes back
Come.ReturnScale=1.08
Come.Flash=table.freeze({color=Color3.fromHex("#FF8FC0"),time=.3})
Come.Notes=table.freeze({{at=0,cue="count_blip",pitch=1,fallback=1.19},{at=.13,cue="count_blip",pitch=1.335,fallback=1.59}})
Come.NoteVolume=.3
Come.Answer=table.freeze({cue="pet",pitch=1.12,volume=.26})
Come.Land=table.freeze({cue="land",pitch=1.3,volume=.22})
Come.Ring=table.freeze({size=5,life=1,from=.7,to=1.15,thick=6,see=.1,color=Color3.fromHex("#FF8FC0")})
-- Slice N1 (artifacts/qa-2026-12-15-beta89/SLICE-N1-PLAN.md 3; Spencer's beta (89) note 5: the whistle duplicates follow):
-- the dock key is never shown (built as before, Visible false); Come.showKey, the edge key (its tap calls), the stand-still
-- walk-over and the arrival run stay.
Come.DockKey=false

local function call(fn,...)
	if type(fn)~="function"then return nil end
	local ok,value=pcall(fn,...)
	return if ok then value else nil
end
-- Pure: may this call go? f: {on, ready, roam, held, last, now}. ok, reason.
function Come.gate(f)
	if type(f)~="table"then return false,"Invalid"end
	if f.on~=true then return false,"Off"end
	if f.ready~=true then return false,"NotReady"end
	if f.roam~=true then return false,"Busy"end
	if f.held then return false,"Held"end
	if type(f.last)=="number"and type(f.now)=="number"and f.now-f.last<Come.Gap then return false,"Throttled"end
	return true
end
-- Pure: did my pet just arrive at my feet (the replicated action going from a come run to the sit)?
function Come.arrived(previous,action)
	return(previous=="comeRun")and action=="comeSit"
end
-- Pure: did my pet just answer (its action becoming comeRun)?
function Come.answered(previous,action)
	return action=="comeRun"and previous~="comeRun"
end
-- Pure: should the whistle key show? f: {on, ready, roam, pet}.
function Come.showKey(f)
	return type(f)=="table"and f.on==true and f.ready==true and f.roam==true and f.pet==true
end
-- Pure: the edge key's place (Trail.edge) or nil while the pet is on screen.
function Come.edge(viewport,point)
	if typeof(viewport)~="Vector2"or typeof(point)~="Vector3"then return nil end
	return Trail.edge(viewport,point,Come.Edge/2+Come.EdgeInset)
end
-- Pure: the glyph through the gap. `left`: seconds of the gap left (<= 0: none). -> transparency, scale, cooling.
function Come.cooldown(left)
	left=tonumber(left)or 0
	if left<=0 then return 0,1,false end
	if left>Come.Return then return Come.Dim,1,true end
	local k=left/Come.Return -- 1 at the start of the return, 0 at its end
	return Come.Dim*k,1+(Come.ReturnScale-1)*k,true
end
-- Pure: a scale-in from `from` to 1 over `time`, t seconds in.
function Come.appear(t)
	t=tonumber(t)or math.huge
	if t>=Come.Appear.time then return 1 end
	local k=1-(1-math.max(0,t)/Come.Appear.time)^2
	return Come.Appear.from+(1-Come.Appear.from)*k
end

function Come.new(deps)
	return setmetatable({deps=deps or {},last=nil,previous=nil},Come)
end
function Come:on()
	if self.deps.on then return call(self.deps.on)==true end
	local ok,on=pcall(function()return require(game:GetService("ReplicatedStorage").Shared.Alive).on("come")end)
	return ok and on==true
end
function Come:ready()
	local progress=self.deps.progress
	return progress~=nil and progress:GetAttribute("ComeReady")==true
end
-- The switch on and this save ready (its first petting saved): the come owns my pet's at-the-feet sit.
function Come:active()return self:on()and self:ready()end
function Come:now()return call(self.deps.clock)or os.clock()end
-- The keys, built on the first ready frame (never with the switch off: live draws nothing).
function Come:build()
	if self.built or self.deps.build==false then return end
	self.built=true
	local controls,gui=self.deps.controls,self.deps.gui
	local okArt,Art=pcall(require,script.Parent.DeckArt)
	if not okArt or type(Art)~="table"then Art=nil end
	local preferred=1
	pcall(function()preferred=game:GetService("GuiService").PreferredTransparency end)
	if controls then
		-- The whistle: the dock circles' look (DeckArt.dockCircle: the panel colour, round), left of Menu.
		local key=Instance.new("TextButton")
		key.Name="CallPet";key.AutoButtonColor=true;key.Text="";key.BorderSizePixel=0;key.Visible=false
		key.Size=UDim2.fromOffset(Come.Key,Come.Key);key.AnchorPoint=Vector2.new(1,0)
		key.Position=UDim2.new(0,-Come.KeyGap,0,0);key.ZIndex=9
		if Art then
			pcall(function()Art.bind(key,{BackgroundColor3="panel"});key.BackgroundTransparency=Art.dockTransparency(preferred)end)
		else key.BackgroundColor3=Color3.fromHex("#2B3557")end
		local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(.5,0);corner.Parent=key
		-- Holder (the gap's return scale) > DockGlyph (the press spring's PressScale; a CanvasGroup for the 0.55 dim)
		local holder=Instance.new("Frame")
		holder.Name="GlyphHolder";holder.BackgroundTransparency=1;holder.BorderSizePixel=0;holder.AnchorPoint=Vector2.new(.5,.5)
		holder.Position=UDim2.fromScale(.5,.5);holder.Size=UDim2.fromOffset(Come.Glyph,Come.Glyph);holder.ZIndex=10;holder.Parent=key
		local coolScale=Instance.new("UIScale");coolScale.Name="CoolScale";coolScale.Parent=holder
		local glyph=Instance.new("CanvasGroup")
		glyph.Name="DockGlyph";glyph.BackgroundTransparency=1;glyph.BorderSizePixel=0;glyph.Size=UDim2.fromScale(1,1);glyph.ZIndex=10
		glyph.Parent=holder
		local ticks={}
		if Art then
			pcall(function()
				local function bit(name,x,y,w,h,radius,rotation)
					local f=Art.frame(glyph,name,"text",UDim2.fromOffset(x,y),UDim2.fromOffset(w,h),11)
					if radius then Art.corner(f,radius)end
					f.Rotation=rotation or 0
					return f
				end
				local body=bit("Body",1,9,14,14,7);body.BackgroundTransparency=1;Art.stroke(body,"text",0,2)
				bit("Mouthpiece",12,9,11,6,2)
				bit("Pea",6,14,4,4,2)
				ticks={bit("TickLeft",4,1,2,5,1,-25),bit("TickRight",10,0,2,5,1,15)}
				self.ink=function()return Art.paletteColor("text")end
			end)
		end
		key.Parent=controls
		key.Activated:Connect(function()self:call("key")end)
		-- the dock keys' round press spring (where springs can run; live keeps the tree as it was)
		pcall(function()
			local Kit=require(script.Parent.DeckKit)
			if Kit.FaceOn and Kit.pressScale and Kit.PressScale then
				local down=false
				local function press(on)if on==down then return end;down=on;Kit.pressScale(glyph,on,Kit.PressScale.round)end
				key.MouseButton1Down:Connect(function()press(true)end)
				key.MouseButton1Up:Connect(function()press(false)end)
				key.MouseLeave:Connect(function()press(false)end)
			end
		end)
		self.key,self.glyph,self.coolScale,self.ticks=key,glyph,coolScale,ticks
	end
	if gui then
		-- The edge key: the dock's panel disc, a bond-colour ring and heart, a bond-colour pointer under it.
		local edge=Instance.new("TextButton")
		edge.Name="CallPetEdge";edge.Text="";edge.AutoButtonColor=true;edge.BorderSizePixel=0;edge.Visible=false
		edge.AnchorPoint=Vector2.new(.5,.5);edge.Size=UDim2.fromOffset(Come.Edge,Come.Edge);edge.ZIndex=30
		if Art then
			pcall(function()Art.bind(edge,{BackgroundColor3="panel"});edge.BackgroundTransparency=Art.dockTransparency(preferred)end)
		else edge.BackgroundColor3=Color3.fromHex("#2B3557")end
		local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(.5,0);corner.Parent=edge
		local ring=Instance.new("UIStroke");ring.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;ring.Thickness=Come.EdgeStroke;ring.Parent=edge
		local heart=Instance.new("ImageLabel")
		heart.Name="Heart";heart.BackgroundTransparency=1;heart.AnchorPoint=Vector2.new(.5,.5);heart.Position=UDim2.fromScale(.5,.5)
		heart.Size=UDim2.fromOffset(Come.EdgeHeart,Come.EdgeHeart);heart.ScaleType=Enum.ScaleType.Fit;heart.Image=self.deps.image or""
		heart.ZIndex=31;heart.Parent=edge
		local scale=Instance.new("UIScale");scale.Parent=edge
		local pointer=Instance.new("Frame")
		pointer.Name="CallPetPointer";pointer.AnchorPoint=Vector2.new(.5,.5);pointer.Size=UDim2.fromOffset(Come.Pointer,Come.Pointer)
		pointer.Rotation=45;pointer.BorderSizePixel=0;pointer.ZIndex=29;pointer.Visible=false;pointer.Active=false
		pointer.Parent=gui
		edge.Parent=gui
		edge.Activated:Connect(function()self:call("edge")end)
		self.edgeKey,self.edgeRing,self.edgeHeart,self.edgeScale,self.pointer=edge,ring,heart,scale,pointer
	end
end
-- Play a cue; false when it did not play (no audio, not loaded).
function Come:sound(cue,pitch,volume)
	local audio=self.deps.audio
	if not audio or type(cue)~="string"then return false end
	local ok,played=pcall(audio.play,audio,cue,pitch,volume)
	return ok and played==true
end
-- One of the call's notes: count_blip, else the pet's chirp at its fallback pitch.
function Come:note(note)
	if self.destroyed then return end
	if not self:sound(note.cue,note.pitch,Come.NoteVolume)then
		local chirp=call(self.deps.cue)
		if chirp then self:sound(chirp,note.fallback,Come.NoteVolume)end
	end
end
-- A call: the local gate, the notes, the ears and the heart's pop, then the server's ask. True when it was sent.
function Come:call(source)
	local d=self.deps
	local now=self:now()
	local pet=call(d.pet)
	local held=pet~=nil and(pet.careState=="Carried"or pet.careState=="Docked")
	local ok=Come.gate({on=self:on(),ready=self:ready(),roam=call(d.roam)==true and pet~=nil,held=held,last=self.last,now=now})
	if not ok then return false end
	self.last=now
	self.source=source
	for _,note in ipairs(Come.Notes)do
		if note.at<=0 then self:note(note)else task.delay(note.at,function()self:note(note)end)end
	end
	local reduced=call(d.reduced)==true
	if pet and pet.greet and not reduced then pcall(pet.greet,pet)end -- ears up
	call(d.onCall)
	self.flashUntil=now+Come.Flash.time
	local remote=d.remote or(function()
		local remotes=game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
		return remotes and remotes:FindFirstChild("GardenIntent")
	end)()
	if remote then pcall(remote.FireServer,remote,{kind="call"})end
	return true
end
-- The landing: the land cue, the puff, the ring flash, the tick.
function Come:land(at,color)
	if typeof(at)~="Vector3"then return end
	self:sound(Come.Land.cue,Come.Land.pitch,Come.Land.volume)
	local reduced=call(self.deps.reduced)==true
	if self.deps.build==false then self.landed=(self.landed or 0)+1;return end
	pcall(function()require(script.Parent.PetPoof).play(nil,at,reduced)end)
	pcall(function()self:ring(at,reduced,color)end)
	pcall(function()
		local Haptics=require(script.Parent.Haptics)
		Haptics.play("comeTick",Haptics.Patterns.land)
	end)
end
function Come:ring(at,reduced,color)
	local R=Come.Ring
	local part=Instance.new("Part")
	part.Name="EggDropComeRing";part.Size=Vector3.new(R.size,.05,R.size);part.Transparency=1
	part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch,part.CastShadow=true,false,false,false,false
	part.CFrame=CFrame.new(at+Vector3.new(0,.06,0))
	local surface=Instance.new("SurfaceGui")
	surface.Face,surface.LightInfluence,surface.AlwaysOnTop=Enum.NormalId.Top,0,false
	surface.SizingMode,surface.PixelsPerStud=Enum.SurfaceGuiSizingMode.PixelsPerStud,40
	surface.Parent=part
	local ring=Instance.new("Frame")
	ring.Name="Ring";ring.AnchorPoint=Vector2.new(.5,.5);ring.Position=UDim2.fromScale(.5,.5);ring.BackgroundTransparency=1
	local from=if reduced then 1 else R.from
	ring.Size=UDim2.fromScale(from,from)
	local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(.5,0);corner.Parent=ring
	local stroke=Instance.new("UIStroke")
	stroke.Color,stroke.Thickness,stroke.Transparency=if typeof(color)=="Color3"then color else R.color,R.thick,R.see
	stroke.Parent=ring
	ring.Parent=surface
	part.Parent=workspace
	local Tween=game:GetService("TweenService")
	local info=TweenInfo.new(R.life,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
	Tween:Create(stroke,info,{Transparency=1}):Play()
	if not reduced then Tween:Create(ring,info,{Size=UDim2.fromScale(R.to,R.to)}):Play()end
	game:GetService("Debris"):AddItem(part,R.life+.1)
end
-- Is the first-session trail chip (PetTrail's PetTrailChip) showing? The edge key steps aside for it.
function Come:trailChip()
	if self.deps.trailChip then return call(self.deps.trailChip)==true end
	local chip=self.chip
	if not(chip and chip.Parent)then
		local now=self:now()
		if self.chipLookAt and now-self.chipLookAt<1 then return false end
		self.chipLookAt=now
		local playerGui=game:GetService("Players").LocalPlayer and game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
		chip=playerGui and playerGui:FindFirstChild("PetTrailChip",true)
		self.chip=chip
	end
	return chip~=nil and chip.Visible==true
end
-- The whistle's glyph this frame: the gap's dim and return, the ticks' flash.
function Come:paintKey(now)
	if not self.key then return end
	local transparency,scale,cooling=Come.cooldown(if self.last then self.last+Come.Gap-now else 0)
	if self.glyph.GroupTransparency~=transparency then self.glyph.GroupTransparency=transparency end
	if self.coolScale.Scale~=scale then self.coolScale.Scale=scale end
	if self.key.AutoButtonColor==cooling then self.key.AutoButtonColor=not cooling end
	local flashing=self.flashUntil~=nil and now<self.flashUntil
	if flashing~=self.flashing then
		self.flashing=flashing
		local ink=if flashing then Come.Flash.color else(call(self.ink)or Color3.new(1,1,1))
		for _,tick in ipairs(self.ticks)do tick.BackgroundColor3=ink end
	end
end
-- Every rendered frame (RoomView): the keys' visibility and place, the answer and the landing watch.
function Come:step(dt,camera)
	local d=self.deps
	local on=self:on()
	-- switch off: nothing read, nothing drawn (keys built earlier are hidden)
	if not on then
		if self.key and self.key.Visible then self.key.Visible=false end
		if self.edgeKey and self.edgeKey.Visible then self.edgeKey.Visible=false;self.pointer.Visible=false end
		self.previous=nil
		return false
	end
	local ready=self:ready()
	if ready then self:build()end
	local now=self:now()
	local pet=call(d.pet)
	local roam=call(d.roam)==true
	local show=Come.showKey({on=on,ready=ready,roam=roam,pet=pet~=nil})
	local reduced=call(d.reduced)==true
	local color=pet and call(d.color,pet)or nil
	if self.key then
		local dock=show and Come.DockKey==true -- slice N1 3: the dock key hidden; the edge key below still reads `show`
		if self.key.Visible~=dock then self.key.Visible=dock end
		if dock then self:paintKey(now)end
	end
	-- the edge key: my pet off screen, the trail chip not showing
	local edgeAt=nil
	if show and pet and pet.origin and camera and self.edgeKey and not self:trailChip()then
		local point=camera:WorldToViewportPoint(pet.origin+Vector3.new(0,1,0))
		edgeAt=Come.edge(camera.ViewportSize,point)
	end
	if self.edgeKey then
		if edgeAt and not self.edgeKey.Visible then self.edgeShownAt=now end
		self.edgeKey.Visible=edgeAt~=nil
		self.pointer.Visible=edgeAt~=nil
		if edgeAt then
			local tint=require(script.Parent.PetMineMarker).tint(color) -- the grey floor (render review 5)
			self.edgeRing.Color=tint;self.edgeHeart.ImageColor3=tint;self.pointer.BackgroundColor3=tint
			self.edgeScale.Scale=if reduced then 1 else Come.appear(now-(self.edgeShownAt or now))
			self.edgeKey.Position=UDim2.fromOffset(edgeAt.x,edgeAt.y)
			local a=math.rad(edgeAt.angle);local r=Come.Edge/2
			self.pointer.Position=UDim2.fromOffset(edgeAt.x+math.cos(a)*r,edgeAt.y+math.sin(a)*r)
		end
	end
	-- the answer (comeRun) and the landing (comeRun -> comeSit) on my own actor
	local actor=call(d.actor)
	local action=actor and actor.action or nil
	if Come.answered(self.previous,action)then self:sound(Come.Answer.cue,Come.Answer.pitch,Come.Answer.volume)end
	if Come.arrived(self.previous,action)and pet then self:land(pet.origin,color)end
	self.previous=action
	return show
end
function Come:destroy()
	self.destroyed=true
	if self.key then self.key:Destroy();self.key=nil end
	if self.edgeKey then self.edgeKey:Destroy();self.edgeKey=nil end
	if self.pointer then self.pointer:Destroy();self.pointer=nil end
end
return Come
