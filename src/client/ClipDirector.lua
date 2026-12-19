-- Clip director v1, the owner's client (artifacts/handoff-2026-12/CLIP-DIRECTOR-PLAN.md, Revision 1 wins; Fable's
-- CLIP-DIRECTOR-BRIEF.md gives the shots). The server's ClipHost sends a take on the ClipCue remote (made only in the
-- owner block: the beta place or Studio); this stages it, directs the camera, keeps the feed clean, asks the server for
-- the take's own server cues, logs its beats and puts everything back. A test tool: attach() does nothing outside the
-- beta place and Studio, the remote is watched for (FindFirstChild + ChildAdded, never WaitForChild), and nothing here
-- sends a save request (grow's growSeen is swapped for a no-op until every staged moment has finished).
--   camera   never CameraType. CFrame, Focus and FieldOfView written every frame from RenderPriority.Last + 10, so the
--            machine's capsule shot, PetCamera and the clamp cannot fight it; DECK and GAME beats write nothing. At the
--            end: unbound, the FOV put back, the CFrame put back once only if the camera is still Custom.
--   content  hatch: the machine's deliver (the crank, the roll) then GiftStage.show with a staged Common Paint Egg
--            record (RackShop.stageRecord), no act / landed / seen / closed (nothing reaches the server); dismissed at
--            the end. glimmer: HatchAnnounceClient.celebrate on this client only. helmet, cute, golden, wish: server
--            cues. grow: GrowClient's own moment with a no-op send, each stage in turn, then its state put back. pot:
--            PotClient.drawPlant stepped through the five looks, then the real look drawn again. merge: the deck opened
--            (the Deck key's own path) and framed by its own camera; Spencer plays the round.
--   restore  on the take's end, /clip stop, the End key, the character dying, the owner leaving the garden, a refusal:
--            every restore the take registered runs (last first), then the feed and the camera.
--   log      one `[ClipMarkers] {json}` print per take: id, shape, staged flags, beat and cue times from the first frame.
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local HttpService=game:GetService("HttpService")
local Director={}
Director.Remote="ClipCue"
Director.Step="ClipDirector"
Director.StopAction="ClipDirectorStop"
Director.StopKey=Enum.KeyCode.End
Director.ReelBlack=12   -- s: the reel's black lifts by itself when no next take comes
Director.DeckWait=5     -- s: merge waits this long for the deck to come up
Director.PotStep=1.2    -- s between the pot's looks (brief: one look every 1.2 s)
Director.TripleHold=1.2 -- s a triple's settled reveal stays before its own iris shuts it
Director.PalNear=12     -- studs: dusk's clock starts once the pal is this near the avatar
Director.PalWait=6      -- s: dusk waits this long for the pal
Director.WalkSpeed=6.5  -- studs/s: dusk's avatar; the pal keeps about 8 studs off at this pace
Director.WalkFrom=12    -- studs along the path: dusk starts clear of the dais
Director.WalkReach=3    -- studs from a path point: on to the next
Director.SkyRise=18     -- studs: the wish's tilt ends this far over the pal
local D={};D.__index=D
Director.D=D

local function shared(name)return require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild(name))end
local function try(fn,...)local ok,v=pcall(fn,...);return if ok then v else nil end

-- env: {clientUI, roomView} (init.client's one statement). -> the director, or nil off the beta place and Studio.
function Director.attach(env)
	local okPlaces,Places=pcall(shared,"Places")
	if not okPlaces then return nil end
	if game.PlaceId==Places.Live then return nil end
	if game.PlaceId~=Places.Beta and not RunService:IsStudio()then return nil end
	local self=setmetatable({env=env or {},serial=0,rolling=nil,inReel=false,cleanOn=false},D)
	local remotes=ReplicatedStorage:FindFirstChild("Remotes")
	if not remotes then return self end
	-- v2: the round on the deck is recorded for /clip replay (its first state and the server's reveals; read only)
	local driver=self.env.clientUI and self.env.clientUI.clientSim
	local module=script.Parent:FindFirstChild("ClipReplay")
	if driver and driver.round and module then
		local okReplay,Replay=pcall(require,module)
		if okReplay then
			local replay=Replay.new({driver=driver})
			self.replay=replay
			RunService.Heartbeat:Connect(function()pcall(replay.poll,replay)end)
			task.spawn(function()
				local sim=remotes:WaitForChild(shared("BoardLockstep").RemoteName,60)
				if sim then sim.OnClientEvent:Connect(function(kind,packet)pcall(replay.message,replay,kind,packet)end)end
			end)
		else warn("[Clip] replay not loaded: "..tostring(Replay))end
	end
	local function start(remote)
		if self.remote or not remote:IsA("RemoteEvent")or remote.Name~=Director.Remote then return end
		self.remote=remote
		pcall(Director.quietCommands)
		remote.OnClientEvent:Connect(function(packet)
			local ok,problem=pcall(self.receive,self,packet)
			if not ok then warn("[Clip] "..tostring(problem))end
		end)
	end
	local found=remotes:FindFirstChild(Director.Remote)
	if found then start(found)else remotes.ChildAdded:Connect(start)end
	return self
end

-- A chat bubble already up stays its full 15 s whatever the feed sets, so a typed command would hang over the avatar in
-- the take: a `/` message draws an empty, clear bubble here. Ordinary chat keeps its bubble.
function Director.quietCommands()
	game:GetService("TextChatService").OnBubbleAdded=function(message)
		if string.sub(message.Text,1,1)~="/"then return nil end
		local props=Instance.new("BubbleChatMessageProperties")
		props.BackgroundTransparency=1;props.TailVisible=false;props.Text=" "
		return props
	end
end
function D:modules()
	if self.Shots then return true end
	local ok,problem=pcall(function()
		self.Shots=shared("ClipShots")
		self.Cam=shared("ClipCamera")
		self.Feed=require(script.Parent:WaitForChild("ClipFeed"))
		self.feed=self.Feed.new()
	end)
	if not ok then warn("[Clip] not loaded: "..tostring(problem));self.Shots=nil end
	return ok
end
function D:send(packet)if self.remote then pcall(self.remote.FireServer,self.remote,packet)end end
function D:say(text)print("[Clip] "..text)end

function D:receive(packet)
	if type(packet)~="table"or not self:modules()then return end
	local kind=packet.kind
	if kind=="take"then self:take(packet)
	elseif kind=="arm"then self:arm()
	elseif kind=="disarm"then self:disarm()
	elseif kind=="stop"then
		self:disarm()
		self:callOff()
		if self.rolling then self:finish("stop",true)end
		self:reelOver()
	elseif kind=="reelEnd"then self:reelOver()
	elseif kind=="clean"then
		self.cleanOn=packet.on==true
		if not self.rolling and not self.inReel then
			if self.cleanOn then self.feed:apply(nil)elseif not self.armedOn then self.feed:release()end
		end
	elseif kind=="frame"then self.feed:frame(packet.mode)end
end
-- The reel is over (or stopped): the black lifts, the feed comes back unless clean was asked for outside takes.
function D:reelOver()
	self.inReel=false
	if self.rolling then return end
	self.feed:curtain(false,self.Shots.Fade)
	if self.armedOn then return end -- a real reveal is up: its clean feed stays
	if self.cleanOn then self.feed:apply(nil)else self.feed:release()end
end

-- ── The world's subjects ───────────────────────────────────────────────────────────────────────────────────────────
local UP=Vector3.new(0,1,0)
local function flat(v)
	local f=Vector3.new(v.X,0,v.Z)
	return if f.Magnitude>1e-4 then f.Unit else Vector3.new(0,0,-1)
end
local function modelSubject(model,kind)
	if typeof(model)~="Instance"or not model.Parent then return nil end
	local ok,cf,size=pcall(function()return model:GetBoundingBox()end)
	if not ok or not cf then return nil end
	local body=model.PrimaryPart
	local look=if body then body.CFrame.LookVector else cf.LookVector
	return {base=Vector3.new(cf.X,cf.Y-size.Y/2,cf.Z),height=size.Y,width=math.max(size.X,.1),look=flat(look),kind=kind}
end
function D:room()return self.env.roomView end
function D:machine()
	local ui=self.env.clientUI
	return ui and ui.eggMachine
end
function D:machineParts()
	local m=self:machine()
	return m and m.parts -- never bind() here: it rebuilds the machine's parts
end
function D:machineLook(parts)
	if parts.cup and parts.body then return flat(parts.cup.Position-parts.body.Position)end
	return flat(parts.body and parts.body.CFrame.LookVector or Vector3.new(0,0,-1))
end
-- A subject by name, or nil.
function D:subject(name)
	local room=self:room()
	if name=="pal"then
		local pet=room and room.pet
		return pet and modelSubject(pet.model,"pal")
	end
	if name=="guest"then
		-- the golden guest's model (GuestClient tags it GardenGuest = its id): found once, looked for again at most
		-- twice a second while it is missing
		local found=self.guestModel
		if not(found and found.Parent)then
			found=nil
			if os.clock()-(self.guestLook or -math.huge)>=.5 then
				self.guestLook=os.clock()
				local Cast=try(shared,"GuestCast")
				for _,d in ipairs(workspace:GetDescendants())do
					local id=d:IsA("Model")and d:GetAttribute("GardenGuest")
					if id and Cast and Cast.isSpecial(id)then found=d;break end
				end
				self.guestModel=found
			end
		end
		return found and modelSubject(found,"pal")
	end
	if name=="handle"or name=="cup"or name=="egg"then
		local parts=self:machineParts()
		if not parts then return nil end
		local look=self:machineLook(parts)
		if name=="handle"then
			local dial=parts.dial and parts.dial.part
			if not dial then return nil end
			return {base=dial.Position-UP*(dial.Size.Y/2),height=dial.Size.Y,width=dial.Size.X,look=look,kind="prop",eye=.5}
		end
		if name=="egg"then
			local egg=parts.drop and parts.drop.part
			if egg and egg.Transparency<1 then
				return {base=egg.Position-UP*(egg.Size.Y/2),height=egg.Size.Y,width=egg.Size.X,look=look,kind="prop",eye=.5}
			end
		end
		if parts.cup then return {base=parts.cup.Position,height=.8,width=.8,look=look,kind="prop",eye=.5}end
		return nil
	end
	if name=="pot"then
		local ctrl=try(function()return require(script.Parent.PotClient).current end)
		local pot=ctrl and ctrl.pot
		if not pot or not pot.frame then return nil end
		local top=if pot.soilTop then pot.soilTop.Position.Y else pot.frame.Position.Y+.8
		return {base=pot.frame.Position,height=math.max(top-pot.frame.Position.Y+.2,.4),width=1,look=flat(pot.frame.LookVector),kind="prop",eye=.9}
	end
	if name=="sky"then
		local pal=self:subject("pal")
		if not pal then return nil end
		return {base=self.Cam.eye(pal)+UP*Director.SkyRise+pal.look*6,height=0,width=0,look=pal.look,kind="point"}
	end
	return nil
end
-- The subject a shot asks for; the pal when it is missing (logged once), nil when neither is there.
function D:resolve(take,name)
	local s=self:subject(name)
	if s then return s end
	if name~="pal"then
		take.missing=take.missing or {}
		if not take.missing[name]then take.missing[name]=true;self:say(take.id..": no "..name.." in the world, framing the pal")end
		return self:subject("pal")
	end
	return nil
end

-- ── Refusals and staging ────────────────────────────────────────────────────────────────────────────────────────────
function D:deckUp()
	local room=self:room()
	return room~=nil and(room.mode=="Board"or room.target=="Board")
end
function D:root()
	local character=Players.LocalPlayer and Players.LocalPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end
-- Why this client cannot roll the take now (nil: it can). Nothing has changed yet.
function D:refusal(seq)
	local room=self:room()
	if not room then return "no garden here"end
	if room.focusing then return "pet focus is open"end
	if seq.id=="replay"then return self:replayRefusal()end
	if seq.id~="merge"and self:deckUp()then return "the deck is up"end
	-- Studio pass: an open menu (the Pocket menu, a picker, the journal) hides the garden's controls, so every moment
	-- refuses; the clean feed would hide the menu itself and the take would look empty for no visible reason
	if seq.id~="merge"and(room.menuOpen or(room.overlayOpen and room.overlayOpen()))then return "a menu is open (close it first)"end
	local Stage=try(function()return require(script.Parent.GiftStage)end)
	if Stage and Stage.isOpen()then return "a reveal is open"end
	if not self:root()then return "no character"end
	local palSeq=seq.id~="hatch"and seq.id~="triple"and seq.id~="merge"and seq.id~="pot"
	if palSeq and not(room.pet and room.pet.model)then return "no pal out"end
	if seq.id=="hatch"or seq.id=="triple"then
		local m=self:machine()
		if not m or not m:on()then return "the egg machine is off here"end
		if not self:machineParts()then return "the egg machine is not bound yet"end
		if m:reduced()then return "Reduced Motion is on (the crank would be cut short)"end
		if m:busy()or m.pending or m.armed or(m.shotActive and m:shotActive())then return "the machine has a crank, shot or reveal waiting"end
		if not self.Shots.stagedOk(seq.staged and seq.staged.rarity)then return "a staged Rare or above"end
	end
	if seq.id=="helmet"or seq.id=="cute"then
		local near=try(function()return shared("PetMoments").Near end)or 20
		local pet=room.pet
		if pet and pet.origin and(self:root().Position-pet.origin).Magnitude>near then return "the pal is over "..near.." studs away"end
		-- Studio pass: the moment's own gate refuses a pal that is leading, parked, cared for or dashing ("Busy"); say so
		-- before the take instead of a camera move round a moment that never plays
		local actor=room.ownActor
		if actor and actor.lead~=nil then return "the pal is leading you to its nest (tuck the egg first)"end
		if actor and(actor.parkId~=nil or actor.care~=nil or actor.dash~=nil)then return "the pal is busy (park, care or dash)"end
	end
	if seq.id=="dusk"then
		local humanoid=self:root().Parent:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health<=0 then return "no character"end
		if humanoid.Sit or self:root().Anchored then return "you are sitting or held in place"end
		if#self:path()<2 then return "no arrival path in this world"end
		local actor=room.ownActor
		if not actor then return "no pal out"end
		if actor.lead~=nil then return "the pal is leading you to its nest (tuck the egg first)"end
		if actor.parkId~=nil or actor.care~=nil or actor.dash~=nil then return "the pal is busy (park, care or dash)"end
	end
	if seq.id=="grow"then
		local g=room.grow
		if not g or g.destroyed then return "growing up is not running here"end
		if g.playing then return "a growth moment is playing"end
		if not(room.shownPet and room.shownPet.id)then return "no pal out"end
	end
	if seq.id=="pot"then
		local ctrl=try(function()return require(script.Parent.PotClient).current end)
		if not(ctrl and ctrl.pot and ctrl.view)then return "no pot here (the sprout pot needs a graduated save)"end
	end
	return nil
end
-- A restore for the take (run last first, each once, protected).
local function onEnd(take,fn)table.insert(take.restores,fn)end

-- hatch: the staged reveal's record and options (a Common Paint Egg colour; display only, no callbacks). nth (triple):
-- one colour from a family of its own for each egg.
function D:stagedHatch(take,nth)
	local Rack=require(script.Parent.RackShop)
	local Colours=shared("ColourCatalog")
	local UICopy=shared("UICopy")
	local colour,family,seen=nil,nil,0
	for _,row in ipairs(Colours.Rows)do
		if row.tier=="common"and Colours.dealable(row.id)and(colour==nil or row.family~=family)then
			colour,family=row.id,row.family
			seen+=1
			if seen>=(nth or 1)then break end
		end
	end
	if not colour then error("no Common colour to stage",0)end
	local room=self:room()
	local petId=room and room.shownPet and room.shownPet.id or "pip"
	local rarity=take.seq.staged.rarity
	local record=Rack.stageRecord({id="clip:"..take.serial..":"..(nth or 1),item=colour,rarity=rarity,pet=petId,kind="colour"},"paint")
	local options={text=function(key,vars)return UICopy.get(key,vars)end,audio=room and room.audio,
		reduced=function()return false end,reduceEffects=function()return false end,
		itemName=Rack.pickName("paint",petId,colour,Colours.name(colour)),rarity=rarity,eggName=UICopy.get("hatch.egg.paint.name"),shell="paint",petId=petId,
		detail=Rack.rarityName(rarity),paintAppearance=Rack.painted(petId,colour)}
	take.flags.staged=take.flags.staged or {}
	table.insert(take.flags.staged,{egg="paint",item=colour,rarity=rarity,displayOnly=true})
	return record,options
end
function D:deliver(take,nth)
	local m=self:machine()
	if not m then return false,"no machine"end
	local Stage=require(script.Parent.GiftStage)
	local record,options=self:stagedHatch(take,nth)
	local open=function()
		if self.rolling~=take then return end
		-- code review 3: a real reveal that opened during the crank (mailbox, Friend Egg, a gift replay) is never replaced
		if Stage.isOpen()then return end
		local pg=Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if pg and Stage.show(pg,record,options)then
			take.stageToken=Stage.openToken()
			self:mark(take,"reveal")
		end
	end
	-- the machine's crank-speed streak is the only state a delivery moves outside its own crank: put back as it was
	local streak,lastLand,summoned=m.streakCount,m.lastLand,m.summonedAt
	if not take.delivered then onEnd(take,function()
		m.summonedAt=summoned
		if take.stageToken then Stage.dismiss(take.stageToken)end
		-- code review blocker 1: the staged reveal has no closed callback, so the machine never gets revealClosed and its
		-- shot keeps the camera Scriptable at Shot B. Hand it back here, only while the shot is still the staged crank's.
		if take.machineShot and m.shot==take.machineShot then pcall(m.giveBack,m,take.machineShot)end
		m.streakCount,m.lastLand=streak,lastLand
	end)end
	take.delivered=true
	-- Studio pass: away from the machine the game plays its short "pocket" crank and the card covered the whole take. The
	-- owner counts as brought to the machine (the game's own rule for a buy from afar), so the full crank is filmed.
	m.summonedAt=m.clock()
	local shell=try(function()return require(script.Parent.HatchWarmup).shellOf("paint")end)
	local ok,took=pcall(m.deliver,m,"Hue",open,{isOpen=Stage.isOpen},shell)
	if not(ok and took==true)then return false,"the machine did not take it"end
	take.machineShot=m.shot
	return true
end
-- triple: three deliveries in turn. Each reveal settles, holds, and shuts by its own iris; the machine keeps its camera
-- between them, and the streak is cleared so every crank is whole.
function D:triple(take)
	local m=self:machine()
	local count=take.seq.staged.count
	local ok,why=self:deliver(take,1)
	if not ok then return false,why end
	local function still()return self.rolling==take end
	task.spawn(function()
		for nth=1,count do
			while still()and not take.stageToken do task.wait()end
			local token=take.stageToken
			while still()and not(token and token.settled())do task.wait()end
			if not still()then return end
			if nth==count then self:mark(take,"last reveal settled");return end
			task.wait(Director.TripleHold)
			if not still()then return end
			token.flow.choose(false)
			while still()and(token.up()or m:busy()or m.pending)do task.wait()end
			if not still()then return end
			take.stageToken=nil
			m.streakCount,m.lastLand=nil,nil
			local took,reason=self:deliver(take,nth+1)
			if not took then self:say("triple: egg "..(nth+1).." not played ("..tostring(reason)..")");return end
		end
	end)
	return true
end
function D:celebrate(take)
	local Announce=shared("HatchAnnounce")
	local me=Players.LocalPlayer
	local Colours=shared("ColourCatalog")
	local packet=Announce.packet(me.UserId,me.DisplayName,{rarity="glimmer",percent=.2,item=Colours.name("glimmer")or "Glimmer",kind="mat"})
	if not packet then return false,"no glimmer packet"end
	take.flags.celebrate="local only"
	return require(script.Parent.HatchAnnounceClient).celebrate(packet)~=nil,"the party did not play"
end
-- grow: GrowClient's own moment on this client, display only. Its send is a no-op, its card skipped, and its state
-- (done, sent, played) put back once every staged moment has finished, so a late send can never reach the server.
function D:stageGrow(take)
	local room=self:room()
	local g=room.grow
	local Grow=require(script.Parent.GrowClient)
	local id=room.shownPet.id
	local stages=take.seq.growStages
	local saved={done=g.done[id],sent=g.sent[id],played=g.played,send=g.d.send,hold=rawget(g,"hold"),want=rawget(g,"want"),card=rawget(g,"card")}
	g.d.send=function()end
	g.played=true
	g.done[id]=nil
	local first=stages[1]
	g.hold=function(_,pid)if pid==id then return g.done[id]or first end;return Grow.Ctrl.hold(g,pid)end
	g.want=function(_,pid)if pid==id then return g.done[id]or first end;return Grow.Ctrl.want(g,pid)end
	g.card=function()end
	take.growAt=1
	take.flags.grow={stages=stages,displayOnly=true}
	pcall(room.showPet,room,room.shownPet)
	onEnd(take,function()
		task.spawn(function()
			-- code review 4: no time cap: the real send comes back only once no staged moment can still send
			while g.playing and not g.destroyed do task.wait(.25)end
			g.d.send=saved.send
			g.hold,g.want,g.card=saved.hold,saved.want,saved.card
			g.done[id],g.sent[id],g.played=saved.done,saved.sent,saved.played
			if not g.destroyed and room.shownPet and room.shownPet.id==id then pcall(room.showPet,room,room.shownPet)end
		end)
	end)
end
function D:grow(take)
	local room=self:room()
	local g=room.grow
	if not g or g.playing then return false,"a moment is still playing"end
	local stages=take.seq.growStages
	local at=take.growAt+1
	if not stages[at]then return false,"no stage left"end
	take.growAt=at
	local Stages=shared("GrowStages")
	local to,from=stages[at],stages[at-1]
	g:play(room.shownPet.id,{day=Stages.Rows[to].from,stage=to,seen=from})
	return true
end
-- pot: the five looks stepped on the pot (its own step held), then the real look drawn again.
function D:stagePot(take)
	local ctrl=require(script.Parent.PotClient).current
	local saved=ctrl.busyUntil
	ctrl.busyUntil=math.huge
	take.flags.pot={looks=shared("SproutPot").Looks,golden=true,displayOnly=true}
	onEnd(take,function()
		ctrl.busyUntil=saved
		pcall(function()
			local Pot=require(script.Parent.PotClient)
			local view=ctrl.view
			if ctrl.pot and view and not ctrl.destroyed then
				local look=Pot.look(view,ctrl.now())
				Pot.drawPlant(ctrl.pot,look,view.fruit,view.golden)
				ctrl.shownLook=look
			end
		end)
	end)
end
function D:pot(take)
	local Pot=require(script.Parent.PotClient)
	local ctrl=Pot.current
	if not(ctrl and ctrl.pot)then return false,"no pot"end
	task.spawn(function()
		for _,look in ipairs(shared("SproutPot").Looks)do
			if self.rolling~=take or not ctrl.pot then return end
			Pot.drawPlant(ctrl.pot,look,"golden",true)
			pcall(ctrl.growIn,ctrl)
			pcall(ctrl.cue,ctrl,"look")
			task.wait(Director.PotStep)
		end
	end)
	return true
end
function D:deck(take)
	if self:deckUp()then return true end
	local ui=self.env.clientUI
	local room=self:room()
	if not(ui and ui.playDeck)then return false,"no deck key"end
	if room.busy or(ui.roomOverlayOpen and ui.roomOverlayOpen())then return false,"a screen is open over the garden"end
	pcall(room.requestSwitch,room,ui.playDeck)
	take.flags.deck="opened by the take"
	return true
end
-- ── v2: the deck replay ─────────────────────────────────────────────────────────────────────────────────────────────
function D:replayRefusal()
	if not self.replay then return "the deck replay is not running here"end
	if not self:deckUp()then return "open the deck and play a round first"end
	local ui=self.env.clientUI
	if not ui or not ui.mirror then return "this deck does not draw its own round"end
	if ui.deck and ui.deck.tourHold then return "the deck tour is up"end
	return nil
end
function D:replayRun(take)
	local replay=self.replay
	if not(replay and replay.play)then return false,"nothing to replay"end
	replay:run()
	return true
end
-- ── v2: dusk's walk ─────────────────────────────────────────────────────────────────────────────────────────────────
function D:path()
	local World=try(shared,"HollowWorldLayout")
	return World and World.Routes and World.Routes.ArrivalToHub or {}
end
-- The avatar on the dais at the path's start, its controls held. job.undo puts it back.
function D:stageWalk(job)
	local root=self:root()
	local path=self:path()
	local saved=root.CFrame
	local character=root.Parent
	local lock=require(script.Parent.MovementLock).shared()
	local walker=character:FindFirstChildOfClass("Humanoid")
	local speed=walker.WalkSpeed
	job.walk={path=path,at=2,going=false}
	table.insert(job.restores,function()
		job.walk.going=false
		local humanoid=character:FindFirstChildOfClass("Humanoid")
		if walker.WalkSpeed==Director.WalkSpeed then walker.WalkSpeed=speed end
		if root.Parent then root.AssemblyLinearVelocity=Vector3.zero;character:PivotTo(saved)end
		if humanoid and root.Parent then humanoid:MoveTo(saved.Position)end -- the last MoveTo must not walk it off again
		lock:release("clip")
	end)
	lock:acquire("clip")
	-- review: the walk passes the garden's finds, and one within reach is claimed without a tap (XP, a real save). The
	-- world takes no input until the avatar is home; a frame's grace, so the last step claims nothing either.
	local Input=require(script.Parent.WorldInput)
	Input.set("clip",true)
	table.insert(job.restores,1,function()Input.set("clip",false)end)
	local World=shared("HollowWorldLayout")
	walker.WalkSpeed=Director.WalkSpeed
	local from,to=path[1],path[2]
	from+=(to-from).Unit*math.min(Director.WalkFrom,(to-from).Magnitude/2)
	local feet=World.groundY(from.X,from.Y)
	if type(feet)~="number"then feet=saved.Y-3 end
	local at=Vector3.new(from.X,feet+4,from.Y)
	character:PivotTo(CFrame.lookAt(at,Vector3.new(to.X,at.Y,to.Y)))
end
-- Each frame: on to the path's next point while it is going.
function D:walkStep(walk)
	local root=self:root()
	local humanoid=root and root.Parent:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	local point=walk.path[walk.at]
	if point and(Vector2.new(root.Position.X,root.Position.Z)-point).Magnitude<=Director.WalkReach then
		walk.at+=1
		point=walk.path[walk.at]
	end
	if walk.going and point then humanoid:MoveTo(Vector3.new(point.X,root.Position.Y,point.Y))
	else humanoid:MoveTo(root.Position)end
end
-- ── v2: the real thing (armed) ──────────────────────────────────────────────────────────────────────────────────────
-- The next real Epic or better reveal on the full-screen stage gets the clean feed, its own camera untouched; once it
-- has gone and the machine gave the camera back, the server is asked to roll ClipShots.Armed.
function D:arm()
	self:disarm()
	local Stage=require(script.Parent.GiftStage)
	local last=Stage.openToken() -- one already up is not the next
	self.armedWatch=RunService.Heartbeat:Connect(function()
		if self.rolling or self.preparing then return end
		local token=Stage.openToken()
		if self.armedOn then
			if token==self.armedOn or self.armedOn.up()then return end
			local m=self:machine()
			if m and m:cameraHeld()then return end
			self.armedOn=nil
			self.armedWatch:Disconnect();self.armedWatch=nil
			self:say("glimmer armed: the reveal is over, the garden cameras roll")
			self:send({kind="armedGo"})
			return
		end
		if token==nil or token==last then return end
		last=token
		if not self.Shots.armedOn(token.rarity,token.recordId)then return end
		self.armedOn=token
		self.feed:apply({"EggDropGiftStage"})
		self:say("glimmer armed: a real "..tostring(token.rarity).." reveal")
	end)
	self:say("armed for the next real Epic, Legendary or Glimmer")
end
function D:disarm()
	if self.armedWatch then self.armedWatch:Disconnect();self.armedWatch=nil end
	local was=self.armedOn
	self.armedOn=nil
	if not self.rolling and not self.inReel and(was or self.feed.on)then
		if self.cleanOn then self.feed:apply(nil)else self.feed:release()end
	end
end

-- ── v2: a take that needs a moment before its clock starts (replay: the check; dusk: the pal) ───────────────────────
function D:undo(job)
	for i=#job.restores,1,-1 do
		local ok,problem=pcall(job.restores[i])
		if not ok then warn("[Clip] restore: "..tostring(problem))end
	end
	job.restores={}
end
function D:callOff()
	local job=self.preparing
	if not job then return end
	self.preparing=nil
	self:undo(job)
	self:bindStop(false)
end
-- The End key: a take, or one getting ready.
function D:bindStop(on)
	pcall(function()
		local CAS=game:GetService("ContextActionService")
		if not on then CAS:UnbindAction(Director.StopAction);return end
		CAS:BindActionAtPriority(Director.StopAction,function(_,state)
			if state==Enum.UserInputState.Begin then
				local job=self.preparing
				if self.rolling then self:finish("stop")
				elseif job then
					self:callOff()
					self:send({kind="ended",serial=job.serial,why="stop"})
					if not self.inReel then self:reelOver()end
				end
			end
			return Enum.ContextActionResult.Sink
		end,false,Enum.ContextActionPriority.High.Value+900,Director.StopKey)
	end)
end
-- Yields. -> true, or false and why.
function D:prepare(seq,job)
	local character=Players.LocalPlayer.Character
	local humanoid=character and character:FindFirstChildOfClass("Humanoid")
	local function gone()
		return self.preparing~=job or Players.LocalPlayer.Character~=character or not humanoid or humanoid.Health<=0
	end
	if seq.id=="replay"then
		local replay,ui=self.replay,self.env.clientUI
		table.insert(job.restores,function()replay:exit();replay:release(ui)end)
		self:say("replay: checking the round")
		local plan,why=replay:prepare({wait=function()RunService.Heartbeat:Wait()end,gone=gone})
		if not plan then return false,why end
		if gone()then return false,"stopped"end
		replay:enter(plan,ui,self.env.jolt)
		job.flags={chain=plan.best.chain,tier=plan.best.tier,seconds=math.floor((plan.stop-plan.start)/shared("BoardLockstep").TicksPerSecond*10+.5)/10,real=true}
		return true
	end
	if seq.id=="dusk"then
		-- the feed now, not at the clock: the chat bubble of the command itself needs a moment to go
		self.feed:apply(seq.payoff,{avatar=seq.avatar==true})
		self:stageWalk(job)
		local from=os.clock()
		while not gone()do
			local root,pal=self:root(),self:subject("pal")
			if root and pal and os.clock()-from>.8 and(pal.base-root.Position).Magnitude<=Director.PalNear then return true end
			if os.clock()-from>Director.PalWait then return false,"the pal did not come along"end
			task.wait(.1)
		end
		return false,"stopped"
	end
	return true
end

-- A cue at its time: client cues here, server cues asked of ClipHost (it runs only the take's own, each once).
function D:cue(take,cue)
	local name=self.Shots.cueName(cue)
	local row=self.Shots.Cues[name]
	if not row then return end
	local ok,done,why=true,true,nil
	if row.side=="server"then self:send({kind="cue",serial=take.serial,cue=cue})
	elseif name=="deliver"then ok,done,why=pcall(self.deliver,self,take)
	elseif name=="celebrate"then ok,done,why=pcall(self.celebrate,self,take)
	elseif name=="grow"then ok,done,why=pcall(self.grow,self,take)
	elseif name=="pot"then ok,done,why=pcall(self.pot,self,take)
	elseif name=="deck"then ok,done,why=pcall(self.deck,self,take)
	elseif name=="replay"then ok,done,why=pcall(self.replayRun,self,take)
	elseif name=="triple"then ok,done,why=pcall(self.triple,self,take)
	elseif name=="walk"or name=="stay"then
		if take.walk then take.walk.going=name=="walk"else done,why=false,"no path"end
	end
	if not ok then why=tostring(done);done=false end
	local entry={cue=cue,at=self:age(take),ok=done==true,why=if done==true then nil else tostring(why)}
	table.insert(take.log.cues,entry)
	if row.side=="server"and name=="moment"and done==true then self:watchMoment(take,entry,select(2,self.Shots.cueName(cue)))end
	if done~=true then self:say(take.id..": "..cue.." not played ("..tostring(why)..")")end
end
function D:mark(take,name)table.insert(take.log.cues,{cue=name,at=self:age(take),ok=true})end
-- Studio pass 2026-12-18: a moment cue only asks the server, so `ok` said "sent", and a moment the garden refused
-- (the gate, after MomentsClient's ForceWait) still logged ok. The cue's row says whether this pal really played it:
-- played=true once the moment starts, false (and said) if it never does while the take rolls.
D.MomentWatch=11 -- s: MomentsClient.ForceWait (10) and a beat
function D:watchMoment(take,entry,name)
	-- code review: ok stays false until it plays, so a row printed before the watch ends never reads as played; a
	-- run of the same moment already going when the cue was sent does not count
	entry.ok=false
	entry.sent=true
	local room0=self:room()
	local before=room0 and room0.moments and room0.moments.playing
	task.spawn(function()
		local t0=os.clock()
		while self.rolling==take and os.clock()-t0<D.MomentWatch do
			local room=self:room()
			local playing=room and room.moments and room.moments.playing
			if playing and playing~=before and playing.name==name then entry.played=true;entry.ok=true;return end
			if playing~=before then before=nil end
			task.wait(.1)
		end
		if entry.played then return end
		entry.played=false
		entry.ok=false
		if self.rolling==take then self:say(take.id..": moment:"..tostring(name).." never played (the garden was not free)")end
	end)
end

-- ── The take ────────────────────────────────────────────────────────────────────────────────────────────────────────
local function round(x)return math.floor(x*1000+.5)/1000 end
function D:age(take)return round(os.clock()-take.clock0)end
function D:shapeFor(seq,asked)
	if asked and table.find(seq.shapes,asked)then return asked end
	local camera=workspace.CurrentCamera
	local size=camera and camera.ViewportSize or Vector2.new(16,9)
	local window=if size.X<size.Y then "9x16"else "16x9"
	return if table.find(seq.shapes,window)then window else seq.shapes[1]
end
function D:take(packet)
	local Shots=self.Shots
	local serial=tonumber(packet.serial)or 0
	local seq=Shots.sequence(packet.id,packet.part)
	if not seq then self:send({kind="ended",serial=serial,why="unknown take"});return end
	if self.rolling or self.preparing then self:send({kind="ended",serial=serial,why="refused: a take is rolling here"});return end
	local function refuse(why)
		self:say(seq.id..": refused ("..why..")")
		self:send({kind="ended",serial=serial,why="refused: "..string.sub(why,1,70)})
		if not self.inReel then self:reelOver()end
	end
	local why=self:refusal(seq)
	if why then refuse(why);return end
	if packet.reel then self.inReel=true end
	if not seq.prepare then self:roll(packet,seq,serial,{restores={}});return end
	local job={serial=serial,restores={}}
	self.preparing=job
	self:bindStop(true)
	task.spawn(function()
		local ok,ready,reason=pcall(self.prepare,self,seq,job)
		if self.preparing~=job then self:undo(job);return end -- called off meanwhile (the server was told)
		self.preparing=nil
		if ok and ready==true then
			ok,ready=pcall(self.roll,self,packet,seq,serial,job)
			if ok or self.rolling then return end -- (a take that began restores by its own end)
		end
		self:undo(job)
		self:bindStop(false)
		refuse(tostring(if ok then reason else ready))
	end)
end
-- The take's clock starts. job.restores run last, after the take's own.
function D:roll(packet,seq,serial,job)
	local Shots=self.Shots
	local camera=workspace.CurrentCamera
	local shape=self:shapeFor(seq,packet.shape)
	local take={serial=serial,id=seq.id,part=seq.part,seq=seq,shape=shape,aspect=Shots.Shapes[shape],restores=job.restores,walk=job.walk,
		flags={server=packet.staged,replay=job.flags},preroll=Shots.preroll(seq),clock0=os.clock(),beat=0,fired={},
		saved={camera=camera,cframe=camera.CFrame,fov=camera.FieldOfView},log={beats={},cues={}},connections={}}
	self.rolling=take
	-- code review 2: any error while setting the take up ends it (every restore runs), never a wedged half-take
	local okSetup,setupProblem=pcall(self.setUp,self,take,seq,shape)
	if not okSetup and self.rolling==take then self:finish("error: "..tostring(setupProblem))end
end
function D:setUp(take,seq,shape)
	local Shots=self.Shots
	-- the clean feed (the payoff guis kept), the input bar hidden for the take, the guide hidden unless held
	self.feed:apply(seq.payoff,{avatar=seq.avatar==true})
	self.feed:hideInput()
	self.feed:setRolling(true)
	self.feed:curtain(false,Shots.Fade)
	-- the sequence's own staging (each registers its restore)
	local ok,problem=pcall(function()
		if seq.id=="grow"then self:stageGrow(take)end
		if seq.id=="pot"then self:stagePot(take)end
	end)
	if not ok then self:finish("refused: "..tostring(problem));return end
	-- the cues in time order
	take.cues={}
	for _,b in ipairs(seq.beats)do
		if b.cue then table.insert(take.cues,{cue=b.cue,at=b.t0+(b.cueAt or 0)})end
	end
	table.sort(take.cues,function(a,b)return a.at<b.at end)
	-- the end: /clip stop (server), the End key, the character dying or going
	self:bindStop(true)
	local me=Players.LocalPlayer
	local character=me.Character
	local humanoid=character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then table.insert(take.connections,humanoid.Died:Connect(function()if self.rolling==take then self:finish("died")end end))end
	table.insert(take.connections,me.CharacterRemoving:Connect(function()if self.rolling==take then self:finish("died")end end))
	if seq.id=="replay"then
		table.insert(take.connections,RunService.Heartbeat:Connect(function(dt)
			if self.rolling==take then self.replay:step(dt)end
		end))
	end
	RunService:BindToRenderStep(Director.Step,Enum.RenderPriority.Last.Value+10,function()
		local okFrame,err=pcall(self.frame,self,take)
		if not okFrame then
			if not take.warned then take.warned=true;warn("[Clip] frame: "..tostring(err))end
		end
	end)
	self:say(string.format("%s%s rolling (%s, %.1f s)",seq.id,if seq.part then " "..seq.part else "",shape,Shots.total(seq)))
end
-- The take's own exposure, over the garden's: the garden clock goes on writing its value, so a value that is not ours is
-- the new base. The base is put back at the end.
function D:expose(take,offset)
	local Lighting=game:GetService("Lighting")
	local now=Lighting.ExposureCompensation
	local held=take.exposure
	if not held then
		held={base=now};take.exposure=held
		onEnd(take,function()if math.abs(Lighting.ExposureCompensation-held.set)<1e-3 then Lighting.ExposureCompensation=held.base end end)
	elseif math.abs(now-held.set)>1e-3 then held.base=now end
	held.set=held.base+offset
	Lighting.ExposureCompensation=held.set
end
-- One frame of the take: the cues due, the beat, the pose.
function D:frame(take)
	if self.rolling~=take then return end
	local Shots=self.Shots
	local seq=take.seq
	local t=os.clock()-take.clock0+take.preroll
	if take.walk then self:walkStep(take.walk)end
	if seq.exposure then self:expose(take,seq.exposure)end
	if seq.id=="replay"and not(self:deckUp()and self.replay:alive())then self:finish("the round ended");return end
	for _,c in ipairs(take.cues)do
		if not take.fired[c]and t>=c.at then take.fired[c]=true;self:cue(take,c.cue)end
	end
	if t>=seq.length+Shots.Tail then self:finish("done");return end
	local index=1
	for i,b in ipairs(seq.beats)do if t>=b.t0 then index=i end end
	local b=seq.beats[index]
	if index~=take.beat then self:enter(take,index)end
	local u=math.clamp((t-b.t0)/(b.t1-b.t0),0,1)
	local pose=self:pose(take,b,u,t)
	if pose then
		pose=self:unblock(pose)
		local camera=workspace.CurrentCamera
		camera.CFrame=self.Cam.cframe(pose)
		camera.Focus=CFrame.new(pose.focus or pose.aim)
		camera.FieldOfView=pose.fov
		take.pose=pose
		take.wrote=true
	end
end
-- Studio pass 2026-12-18: a solved pose behind the nest, a tree or a wall hid the pal for a whole beat. The camera comes
-- in front of the first solid thing on the line from the aim (as Roblox's own camera does); see-through parts, small
-- props (flowers, grass) and every character and the pal itself don't count. -> the pose, moved or as it was.
D.Unblock=table.freeze({see=.6,small=2.5,margin=.6,near=1.5,tries=8})
function D:unblock(pose)
	local U=D.Unblock
	local from=pose.aim
	local offset=pose.position-from
	if offset.Magnitude<U.near then return pose end
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Exclude
	params.IgnoreWater=true
	local skip={}
	for _,p in ipairs(Players:GetPlayers())do if p.Character then table.insert(skip,p.Character)end end
	local room=self:room()
	if room and room.pet and room.pet.model then table.insert(skip,room.pet.model)end
	params.FilterDescendantsInstances=skip
	for _=1,U.tries do
		local hit=workspace:Raycast(from,offset,params)
		if not hit then return pose end
		local part=hit.Instance
		local solid=part:IsA("BasePart")and part.Transparency<U.see and part.LocalTransparencyModifier<U.see
			and part.Size.Magnitude>=U.small
		if solid or part:IsA("Terrain")then
			local gap=(hit.Position-from).Magnitude-U.margin
			-- code review: too close to pull in (the camera would sit in the obstacle or the pal): keep the solved pose
			if gap<U.near then return pose end
			local moved=table.clone(pose)
			moved.position=from+offset.Unit*gap
			return moved
		end
		params:AddToFilter(part)
	end
	return pose
end
-- The pose the camera holds now (a DECK or GAME beat: its own camera, read back for the next beat).
function D:current(take)
	if take.pose then return take.pose end
	local cf=workspace.CurrentCamera.CFrame
	return {position=cf.Position,aim=cf.Position+cf.LookVector*10,fov=workspace.CurrentCamera.FieldOfView}
end
function D:enter(take,index)
	local b=take.seq.beats[index]
	local s=b.shot
	take.beat=index
	table.insert(take.log.beats,{beat=index,move=s.move,t0=b.t0,t1=b.t1,at=self:age(take)})
	local prev=self:current(take)
	if self.Shots.Hands[s.move]then
		-- the game's own camera from here (the reveal's framing, the deck's lock): its lens back as it was
		take.pose=nil
		if take.wrote then pcall(function()workspace.CurrentCamera.FieldOfView=take.saved.fov end)end
	end
	local state={move=s.move}
	local Cam=self.Cam
	if s.move=="LOCK"or s.move=="STILL"then
		local subject=self:resolve(take,s.subject)
		state.pose=if subject then Cam.solve(subject,s,take.aspect)else prev
	elseif s.move=="HOLD"then state.pose=prev
	elseif s.move=="PUSH"and s.push then state.from=prev
	elseif s.move=="RACK"then
		local subject=self:resolve(take,s.subject)
		state.from=if subject then Cam.solve(subject,s,take.aspect)else prev
		state.eye=if subject then Cam.eye(subject)else prev.aim
	elseif s.move=="TILT"then
		local subject=self:resolve(take,s.subject)
		state.from=if index==1 and subject then Cam.solve(subject,s,take.aspect)else prev
	elseif s.move=="WHIP"then state.from=prev end
	take.state=state
end
function D:pose(take,b,u,t)
	local s=b.shot
	local state=take.state
	local Cam=self.Cam
	if self.Shots.Hands[s.move]then return nil end
	local e=Cam.ease(s.ease or "inout",u)
	if state.pose then return state.pose end
	if s.move=="PUSH"and s.push then return Cam.push(state.from,s.push,e,s.fovTo)end
	if s.move=="RACK"then return Cam.rack(state.from,state.eye,s.fov+(s.fovTo-s.fov)*e)end
	if s.move=="TILT"then
		local to=self:resolve(take,s.subjectTo)
		local point=if to then(if to.kind=="point"then to.base else Cam.eye(to))else state.from.aim
		return {position=state.from.position,aim=state.from.aim:Lerp(point,e),fov=state.from.fov}
	end
	local subject=self:resolve(take,s.subject)
	if not subject then return take.pose end
	if s.move=="WHIP"then
		local w=Cam.ease("whip",math.clamp((t-b.t0)/s.whip,0,1))
		return Cam.blend(state.from,Cam.solve(subject,s,take.aspect),w)
	end
	-- FOLLOW, ORBIT, CRANE, PUSH (size or dist): re-solved on the live subject
	return(Cam.solve(subject,Cam.shotAt(s,if s.move=="FOLLOW"then 0 else e),take.aspect))
end
-- The take is over: every restore, then the feed and the camera, the beat log, the server told.
function D:finish(why,quiet)
	local take=self.rolling
	if not take then return end
	self.rolling=nil
	pcall(function()RunService:UnbindFromRenderStep(Director.Step)end)
	pcall(function()game:GetService("ContextActionService"):UnbindAction(Director.StopAction)end)
	for _,c in ipairs(take.connections)do c:Disconnect()end
	for i=#take.restores,1,-1 do
		local ok,problem=pcall(take.restores[i])
		if not ok then warn("[Clip] restore: "..tostring(problem))end
	end
	-- the camera: never its type; the FOV back, the CFrame back once only while it is still Custom (a take that only
	-- watched the game's own camera, merge, wrote nothing and puts nothing back)
	local saved=take.saved
	if take.wrote then
		pcall(function()
			local camera=saved.camera
			camera.FieldOfView=saved.fov
			if camera.CameraType==Enum.CameraType.Custom then camera.CFrame=saved.cframe end
		end)
	end
	self.feed:setRolling(false)
	local reelGoesOn=self.inReel and(why=="done"or string.find(tostring(why),"^refused")~=nil)
	if reelGoesOn then
		-- the reel's black: the feed stays clean under it until the next take or reelEnd (or ReelBlack s)
		self.feed:curtain(true,self.Shots.Fade)
		local serial=take.serial
		task.delay(Director.ReelBlack,function()
			if self.inReel and not self.rolling and self.lastSerial==serial then self:say("reel: no next take, the black lifts");self:reelOver()end
		end)
	else
		self.inReel=false
		self.feed:curtain(false,0)
		self.feed:release()
		if self.cleanOn then self.feed:apply(nil)end
	end
	self.lastSerial=take.serial
	local log={id=take.id,part=take.part,shape=take.shape,serial=take.serial,staged=take.flags,preroll=round(take.preroll),
		handle=self.Shots.Handle,length=take.seq.length,tail=self.Shots.Tail,ended=why,ran=self:age(take),
		beats=take.log.beats,cues=take.log.cues}
	local okJson,json=pcall(HttpService.JSONEncode,HttpService,log)
	print("[ClipMarkers] "..(if okJson then json else "{}"))
	if not quiet then self:send({kind="ended",serial=take.serial,why=why})end
end

return Director
