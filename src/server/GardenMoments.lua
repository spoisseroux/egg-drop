-- Cute moments batch 1 on the server (slice M1, PLAN-G2-M1-R1 M1 row 1; Shared.PetMoments holds the shared rules).
-- Pure; GardenState moves the pet, init.server feeds it.
--   zoomies  decided here only from events the server already sees: a snack fed (snackEffects) or a won deck round
--            (the round's settle), then the owner back in the garden roam. One roll a cause, a 3 min cooldown a board,
--            45 s after any moment the client reported; every lap point and stretch passes the island bounds and the
--            keep-outs (init's check), else the small circle, else nothing.
--   hold     helmet and butterfly: GardenIntent {kind = "moment", name} holds the pet still for at most HoldMax s
--            (GardenState:momentHold); {kind = "momentEnd"} lets it go early.
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Moments=require(ReplicatedStorage.Shared.PetMoments)
local GM={}
GM.CauseDelay=4  -- s after the snack or the round's end before the run (the snack's own beat plays first)
GM.CauseLife=90  -- s a cause stays good
GM.HoldGap=1     -- s between accepted holds a board
GM.ShownCap=8    -- pet_moment events a board a minute (a client can say "shown" no more often)
GM.HoldBudget=20 -- s of hold a board may have inside any HoldWindow (a client resending "moment" cannot keep it frozen)
GM.HoldWindow=60
GM.HoldMin=.5    -- a grant shorter than this is refused (Budget)

function GM.on()return Moments.on()end

-- Pure: may the zoomies run now? f: {on, cause = {kind, at}, last (this board's last run), shown (the last moment the
-- client reported), now, petted, mode (the board's), free (GardenCome.actorFree's answer), still (the owner standing),
-- roll (0..1)}. ok, why, drop (true: forget the cause).
function GM.zoomiesDue(f)
	if type(f)~="table"or f.on~=true then return false,"Off",true end
	local cause=f.cause
	if type(cause)~="table"or(cause.kind~="snack"and cause.kind~="deck")or type(cause.at)~="number"then return false,"NoCause",true end
	local now=f.now
	if type(now)~="number"then return false,"Clock",true end
	if now-cause.at>GM.CauseLife then return false,"Stale",true end
	if now-(f.last or -math.huge)<Moments.Cooldown.zoomies then return false,"Cooldown",true end
	if now-cause.at<GM.CauseDelay then return false,"Wait",false end
	if f.petted~=true then return false,"FirstPet",true end
	if f.mode~="Room"then return false,"Mode",false end
	if now-(f.shown or -math.huge)<Moments.Gap then return false,"Gap",false end
	if f.free~=true then return false,"Busy",false end
	if f.still~=true then return false,"Moving",false end
	if not Moments.roll("zoomies",f.roll)then return false,"Roll",true end
	return true,nil,true
end

-- Pure: the lap points round `centre` (the owner) starting where the pet is (`from`), each checked: check(point, prev)
-- answers the ground point (a Vector3) or nil (off the island, in a keep-out, or the stretch from prev crosses one).
-- The big circle first, then the small one, else nil. points (laps x steps, then the skid), laps, radius.
function GM.plan(centre,from,check)
	if typeof(centre)~="Vector3"or typeof(from)~="Vector3"or type(check)~="function"then return nil end
	local Z=Moments.Zoom
	local offset=Vector3.new(from.X-centre.X,0,from.Z-centre.Z)
	local a0=if offset.Magnitude>.05 then math.atan2(offset.X,offset.Z)else 0
	for _,ring in ipairs({{Z.laps,Z.radius},{Z.smallLaps,Z.smallRadius}})do
		local laps,radius=ring[1],ring[2]
		local lap,ok={},true
		local prev=from
		for i=1,Z.steps do
			local a=a0+i*2*math.pi/Z.steps
			local p=check(Vector3.new(centre.X+math.sin(a)*radius,from.Y,centre.Z+math.cos(a)*radius),prev)
			if typeof(p)~="Vector3"then ok=false;break end
			lap[i]=p;prev=p
		end
		-- the closing stretch of a lap (last point to the first) is checked too
		if ok and typeof(check(lap[1],lap[Z.steps]))~="Vector3"then ok=false end
		if ok then
			-- the skid: on along the tangent at the lap's end (counter to the start angle's turn)
			local last=lap[Z.steps]
			local tangent=Vector3.new(math.cos(a0),0,-math.sin(a0))
			local skid=check(last+tangent*Z.skid,last)
			if typeof(skid)=="Vector3"then
				local points={}
				for _=1,laps do for i=1,Z.steps do table.insert(points,lap[i])end end
				table.insert(points,skid)
				return points,laps,radius
			end
		end
	end
	return nil
end

-- Pure: may this board hold its pet for a moment now? f: {on, name, mode, closing, petted, actor, now, serverNow,
-- last (the last accepted hold)}. ok, why.
function GM.holdGate(f)
	if type(f)~="table"or f.on~=true then return false,"Off"end
	if not Moments.Hold[f.name]then return false,"Name"end
	if Moments.Batch2[f.name]and f.on2~=true and not Moments.on2()then return false,"Off"end -- batch 2: `moments2` too
	if f.closing then return false,"Closing"end
	if f.mode~="Room"then return false,"Mode"end
	if f.petted~=true then return false,"FirstPet"end
	if type(f.now)=="number"and f.now-(f.last or -math.huge)<GM.HoldGap then return false,"Gap"end
	local actor=f.actor
	if type(actor)~="table"then return false,"NoPet"end
	if actor.call~=nil then return false,"Call"end
	if actor.action=="moment"or actor.action=="zoomies"then return false,"Holding"end
	if type(f.holds)=="table"and type(f.now)=="number"and GM.holdLeft(f.holds,f.now)<GM.HoldMin then return false,"Budget"end
	return true
end
-- The hold budget (pure; a board's list of {from, to}): seconds held inside the last HoldWindow, pruning older ones.
function GM.holdUsed(list,now)
	local start=now-GM.HoldWindow
	local used=0
	for i=#list,1,-1 do
		local h=list[i]
		if type(h)~="table"or type(h.from)~="number"or type(h.to)~="number"or h.to<start then table.remove(list,i)
		else used+=math.max(0,math.min(h.to,now)-math.max(h.from,start))+math.max(0,h.to-math.max(h.from,now))end
	end
	return used
end
function GM.holdLeft(list,now)return math.max(0,GM.HoldBudget-GM.holdUsed(list,now))end
-- A granted hold: at most the asked seconds and what is left of the budget; nil when under HoldMin.
function GM.holdGrant(list,now,asked)
	local seconds=math.min(GM.holdSeconds(asked),GM.holdLeft(list,now))
	if seconds<GM.HoldMin then return nil end
	return seconds
end
function GM.holdSpend(list,now,seconds)table.insert(list,{from=now,to=now+seconds})end
-- momentEnd: the running hold stops counting now.
function GM.holdStop(list,now)
	for _,h in ipairs(list)do if type(h)=="table"and type(h.to)=="number"and h.to>now and h.from<=now then h.to=now end end
end
-- Pure: the hold's length: the asked seconds (a number), at most HoldMax, at least a frame.
function GM.holdSeconds(seconds)
	if type(seconds)~="number"or seconds~=seconds then return Moments.HoldMax end
	return math.clamp(seconds,.05,Moments.HoldMax)
end

-- Pure: may the client's "shown" report become one pet_moment event? rec: the board's {count, from}.
function GM.shownOk(rec,name,now)
	if not Moments.known(name)or type(rec)~="table"or type(now)~="number"then return false end
	if now-(rec.from or -math.huge)>=60 then rec.from,rec.count=now,0 end
	if(rec.count or 0)>=GM.ShownCap then return false end
	rec.count=(rec.count or 0)+1
	return true
end

-- Pure: "/moment <name>" -> the name (lower case; "" when none is given, an unknown word as typed); nil: not this command.
function GM.parse(message)
	if type(message)~="string"then return nil end
	local rest=string.match(message,"^%s*/[Mm][Oo][Mm][Ee][Nn][Tt]%f[%s%z](.*)$")
	if rest==nil then return nil end
	return string.lower(string.match(rest,"^%s*(%S*)")or "")
end

-- ── The host (init.server mounts it once where the ceiling is open, live too; live is today because GM.on() is false) ─
-- d: {remotes, garden, boards, ground(point, anchor) -> Vector3 | nil (init's comeGround), keepOut() -> the lead's
-- keep-out list, petted(board), clock (os.clock), random}.
local Host={};Host.__index=Host
GM.Host=Host
GM.Remote="PetMoment"
function GM.new(d)
	return setmetatable({d=d,clock=d.clock or os.clock,random=d.random or Random.new(),stepAt=-math.huge},Host)
end
function GM.mount(d)
	local okCeiling,ceiling=pcall(function()return require(ReplicatedStorage.Shared.Alive).ceiling(Moments.Feature)end)
	if not(okCeiling and ceiling)then return nil end
	local self=GM.new(d)
	local remote=Instance.new("RemoteEvent")
	remote.Name=GM.Remote
	self.remote=remote
	remote.OnServerEvent:Connect(function(player,packet)
		local ok,problem=pcall(self.receive,self,player,packet)
		if not ok then warn("[Moments] packet: "..tostring(problem))end
	end)
	remote.Parent=d.remotes
	return self
end
-- The owner's client says a moment played ({kind = "shown", name}): one pet_moment event (capped), and the 45 s gap
-- the zoomies wait for. Zoomies are counted here when they start, never from a client.
function Host:receive(player,packet)
	local board=self.d.boards[player]
	if not board or board.closing or type(packet)~="table"or packet.kind~="shown"then return end
	local name=packet.name
	if name=="zoomies"or not Moments.known(name)or not GM.on()then return end
	if Moments.Batch2[name]and not Moments.on2()then return end -- batch 2 (moments2 off: as today)
	local now=self.clock()
	board.momentShown=board.momentShown or {}
	if not GM.shownOk(board.momentShown,name,now)then return end
	board.momentShownAt=now
	self:event(player,name)
end
function Host:event(player,name)
	if self.d.event then pcall(self.d.event,player,name);return end
	pcall(function()
		local Economy=require(script.Parent.EconomyAnalytics)
		Economy.event(player,"pet_moment",1,{name})
	end)
end
-- The pet free for the run: free in GardenState's sense, plainly following (never a call, a walk-over or a sit at the
-- feet, a hop's rest), and its owner standing.
function Host:free(actor)
	local garden=self.d.garden
	if not actor or not garden:momentFree(actor,garden.options.now())then return false,false end
	local Come=require(script.Parent.GardenCome)
	local free=actor.behavior=="follow"and not Come.Actions[actor.action]
	return free,(actor.ownerVelocity or Vector3.zero).Magnitude<.5
end
-- Every Heartbeat (init), at most 4 times a second: each board with a cause asks zoomiesDue.
function Host:step()
	local now=self.clock()
	if now-self.stepAt<.25 then return end
	self.stepAt=now
	local on=GM.on()
	for player,board in pairs(self.d.boards)do
		if not on then
			-- The switch flipped off: drop the cause and end a run in progress (not only its cause).
			board.momentCause=nil
			local garden=self.d.garden
			local actor=garden.actors and garden.actors[player.UserId]
			if actor and actor.action=="zoomies"and garden.zoomiesEnd and garden:zoomiesEnd(player.UserId)and garden.publish then garden:publish()end
			continue
		end
		local cause=board.momentCause
		if cause==nil then continue end
		if board.closing then board.momentCause=nil;continue end
		local actor=self.d.garden.actors[player.UserId]
		local free,still=self:free(actor)
		local ok,_,drop=GM.zoomiesDue({on=on,cause=cause,last=board.zoomiesAt,shown=board.momentShownAt,now=now,
			petted=self.d.petted(board)==true,mode=board.mode,free=free,still=still,roll=self.random:NextNumber()})
		if drop then board.momentCause=nil end
		if ok then self:run(player,board)end
	end
end
-- Plan and start the run round the owner. ok, why.
function Host:run(player,board)
	local garden=self.d.garden
	local id=player.UserId
	local actor,input=garden.actors[id],garden.inputs[id]
	if not actor or not input then return false,"NoPet"end
	local root=input.root
	local centre=if typeof(root)=="Instance"and root.Parent then root.Position elseif typeof(input.position)=="Vector3"then input.position else nil
	if not centre then return false,"NoOwner"end
	local GardenActivity=require(ReplicatedStorage.Shared.GardenActivity)
	local sample=GardenActivity.sample(actor,garden.options.now())
	local from=sample and sample.position or input.anchor
	local KeepOut=require(ReplicatedStorage.Shared.GardenKeepOut)
	local keep=self.d.keepOut and self.d.keepOut()or {}
	local function check(point,prev)
		local spot=self.d.ground(point,input.anchor)
		if typeof(spot)~="Vector3"then return nil end
		if typeof(prev)=="Vector3"and KeepOut.hit(prev,spot,keep,.3)then return nil end
		return spot
	end
	local points=GM.plan(Vector3.new(centre.X,input.anchor.Y,centre.Z),Vector3.new(from.X,input.anchor.Y,from.Z),check)
	if not points then return false,"NoGround"end
	local Z=Moments.Zoom
	if not garden:zoomies(id,points,Z.speed,Z.flop+Z.pop)then return false,"NotFree"end
	board.zoomiesAt=self.clock();board.momentShownAt=board.zoomiesAt
	garden:publish()
	self:event(player,"zoomies")
	return true
end
-- /moment <name> (the owner block, beta and Studio): plays one now, ignoring rates, cooldowns and the 45 s gap. Zoomies
-- run here (the pet must still be free and have ground); the rest are told to the owner's client.
function Host:force(player,board,name)
	if not GM.on()then return false,"the moments switch is off (/alive moments on)"end
	if not Moments.known(name)then return false,"names: "..table.concat(Moments.Names,", ")end
	if Moments.Batch2[name]and not Moments.on2()then return false,"the moments2 switch is off (/alive moments2 on)"end
	if name=="zoomies"then
		local actor=self.d.garden.actors[player.UserId]
		if not actor or not self.d.garden:momentFree(actor,self.d.garden.options.now())then return false,"the pet is busy"end
		return self:run(player,board)
	end
	if not self.remote then return false,"no remote"end
	self.remote:FireClient(player,{kind="play",name=name})
	return true
end

return table.freeze(GM)
