-- Garden guests' director (slice V1, artifacts/qa-2026-12-15-beta89/SLICE-V1-PLAN.md; "Revised" rows 1-3 and 8 win;
-- Fable's rotation: FABLE-CALLS.md Job 2 "Rotation"). Server only and small: it decides WHO is in the garden and when
-- each arrives and leaves; GuestSchedule (shared, pure) says where each one is from the published slots and the clock.
--   stage       12 minus the players, at most 11, none while the switch is off
--   slots       {id, at, leave, lane, n}: at / leave stamped Ahead seconds out, so every screen gets them before they
--               take effect; lane: the walk lane (unique among guests still walking in or out); n: the night place
--   rotation    every 240 s (480 at night) the oldest leaves and a newcomer of the same role arrives (a pair partner
--               first), never one of the last three out; a pair leaves one rotation apart
--   quiet       while any new save's first petting is pending, nothing arrives, leaves or rotates (the 15-stud rule)
--   bake        an empty GuestSpots logs one line and publishes nothing; a stale world hash refuses the same way; every
--               spot and edge is re-checked with the server's own validWander at boot and whenever the wander scene is
--               rebuilt, and the disabled ones ride the published mask (`off`, `cut`)
-- Publishes ReplicatedStorage.GardenState's "Guests" attribute (JSON) only on change; "" while there are none.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Cast=require(Shared.GuestCast)
local Bake=require(Shared.GuestBake)
local Schedule=require(Shared.GuestSchedule)
local Director={};Director.__index=Director
Director.Stage=12        -- the garden's head count: players plus guests (FABLE-CALLS "Rotation")
Director.Max=11
Director.Rotation=240
Director.NightRotation=480
Director.Ahead=2         -- seconds a stamp leads the clock (architect review 2)
Director.LastOut=3       -- a newcomer is never one of the last three to leave
Director.Memory=12       -- cycles a departed slot stays published (the schedule's look-back reads it: GuestSchedule.Refresh)
Director.Attribute="Guests"
-- Batch 2 lane B, the golden guest (FABLE-BRIEFS-2 6.2; PLAN-2 "Golden guest"): no odds, a schedule. Each save has one
-- golden day in every Week Days-together days (a hash of the user id and the week, floor((n - 1) / 7)); days 1 and 2
-- never. On it, once that player has been in the garden InGarden s (this server, this game day), the golden guest comes
-- at the next guest swap (or within Rotation s). It is extra: never counted in the stage, never picked, never rotated;
-- its slot carries its own leave (Stay s after it arrives). At most one visit a server a Gap, one a save a game day (in
-- memory: no save field). deps.golden = {on() (Alive `guests_golden`), players() -> {{userId, n, day, garden}}}.
Director.Golden=table.freeze({id="golden",stay=120,inGarden=180,gap=3600,week=7,reach=20})

-- deps: now() server time; players() count; on() the switch; quiet() first petting pending; hour() {on, offset};
-- ready() the garden floor exists; valid(a, b) the server's validWander for a straight walk a -> b (true / false);
-- scene() the wander scene's identity (a new one = re-check); publish(text); log(text); seed (number); bake (GuestSpots);
-- hash (the world hash now: GuestBake.worldHash()).
function Director.new(deps)
	local self=setmetatable({deps=deps,slots={},lastOut={},rotations=0,nextRotation=nil,published="",checked=nil,
		seed=math.floor(tonumber(deps.seed)or 1)%2147483647,bake=deps.bake or require(Shared.GuestSpots),logged={}},Director)
	-- why there can be no guests (logged once, the first time the switch is on: live's server log stays as today)
	local problem=Bake.problem(self.bake)
	if problem then self.refused="guests: the GuestSpots bake is malformed ("..problem.."); no guests"
	elseif #self.bake.Spots==0 then self.refused="guests: no baked spots yet (run scripts/BakeGuestSpots.server.lua in Studio Play); no guests"
	elseif self.bake.WorldHash~=(deps.hash or Bake.worldHash)()then
		self.refused="guests: the GuestSpots bake is stale (world hash "..tostring(self.bake.WorldHash).." vs now); re-run the bake; no guests"
	else self.usable=true end
	return self
end
function Director:once(key,text)
	if self.logged[key]then return end
	self.logged[key]=true
	if self.deps.log then self.deps.log(text)end
end

-- ── The re-check (architect review 3) ───────────────────────────────────────────────────────────────────────────────
-- Every spot and edge against validWander now; returns the masks.
function Director:recheck()
	local spots,edges=self.bake.Spots,self.bake.Edges
	local off,cut={},{}
	for i,s in ipairs(spots)do
		local p=Bake.position(s)
		local ok,good=pcall(self.deps.valid,p,p)
		if not ok or not good then off[i]=true end
	end
	for e,edge in ipairs(edges)do
		local a,b=Bake.position(spots[edge[1]]),Bake.position(spots[edge[2]])
		if off[edge[1]]or off[edge[2]]then cut[e]=true
		else
			local ok1,there=pcall(self.deps.valid,a,b)
			local ok2,back=pcall(self.deps.valid,b,a)
			if not(ok1 and there and ok2 and back)then cut[e]=true end
		end
	end
	self.off,self.cut=off,cut
	self.world=Schedule.world(self.bake,off,cut)
	local offCount,cutCount=0,0
	for _ in pairs(off)do offCount+=1 end
	for _ in pairs(cut)do cutCount+=1 end
	if(offCount>0 or cutCount>0)and self.deps.log then
		self.deps.log(string.format("guests: %d of %d spots and %d of %d edges failed the re-check (masked)",offCount,#spots,cutCount,#edges))
	end
	if not self.world.usable then self:once("unusable","guests: no spot is reachable from the arrival spot after the re-check; no guests")end
	return off,cut
end

-- ── Who ─────────────────────────────────────────────────────────────────────────────────────────────────────────────
local function active(self)
	local list={}
	for _,slot in ipairs(self.slots)do if slot.leave==nil then table.insert(list,slot)end end
	return list
end
Director.active=active
local function onStage(self,id)
	for _,slot in ipairs(self.slots)do if slot.id==id then return true end end
	return false
end
local function hash(a,b)
	local h=2166136261
	for _,n in ipairs({a,b})do
		n=math.floor(n)%4294967296
		for _=1,4 do h=bit32.bxor(h,n%256);n=math.floor(n/256);h=((h%256)*16777216+h*403)%4294967296 end
	end
	return h
end
-- The role the stage needs next: Cast.Order's place for the next arrival, else the most short of Cast.Minimum.
function Director:neededRole()
	local here=active(self)
	local counts={}
	for _,slot in ipairs(here)do local r=Cast.ById[slot.id];if r then counts[r.role]=(counts[r.role]or 0)+1 end end
	local want={}
	for i=1,#here+1 do local role=Cast.Order[i]or "wander";want[role]=(want[role]or 0)+1 end
	for i=1,#here+1 do
		local role=Cast.Order[i]or "wander"
		if(counts[role]or 0)<want[role]then return role end
	end
	return Cast.Order[#here+1]or "wander"
end
-- A newcomer of `role`: a pair partner of someone here first, else by the seed; never here, never one of the last out.
function Director:pick(role)
	local excluded={}
	for _,id in ipairs(self.lastOut)do excluded[id]=true end
	local function free(r)return not excluded[r.id]and not onStage(self,r.id)end
	for _,slot in ipairs(active(self))do
		local r=Cast.ById[slot.id]
		local partner=r and r.pair and Cast.ById[r.pair]
		if partner and partner.role==role and free(partner)then return partner.id end
	end
	local pool={}
	for _,r in ipairs(Cast.Rows)do if r.role==role and free(r)then table.insert(pool,r.id)end end
	if #pool==0 then for _,r in ipairs(Cast.Rows)do if free(r)then table.insert(pool,r.id)end end end
	if #pool==0 then return nil end
	local random=Random.new(hash(self.seed,self.rotations*31+#self.slots))
	return pool[random:NextInteger(1,#pool)]
end
-- A free walk lane: one no slot still walking in or out holds (a departed slot frees its lane once it is gone). The lane
-- whose next walk window comes soonest after `at`.
function Director:lane(at,now)
	local W=self.world
	local used={}
	for _,slot in ipairs(self.slots)do
		if slot.leave==nil or now<Schedule.goneAt(W,slot)then used[slot.lane]=true end
	end
	local best,bestAt=nil,math.huge
	for lane=0,Schedule.Lanes-1 do
		if not used[lane]then
			local k=math.ceil((at-lane*W.spacing)/W.cycle-1e-9)
			local start=Schedule.walkStart(W,lane,k)
			if start<bestAt then best,bestAt=lane,start end
		end
	end
	return best
end
-- The lowest night place no guest here holds.
function Director:place()
	local used={}
	for _,slot in ipairs(active(self))do used[slot.n]=true end
	for n=1,Director.Max do if not used[n]then return n end end
	return Director.Max
end
-- Stamps are rounded to hundredths here (code review 5): the server keeps exactly the values it publishes.
local function stamp(t)return math.floor(t*100+.5)/100 end
Director.stamp=stamp
function Director:arrive(id,now)
	local at=stamp(now+Director.Ahead)
	local lane=self:lane(at,now)
	if lane==nil then return false end
	table.insert(self.slots,{id=id,at=at,lane=lane,n=self:place()})
	return true
end
function Director:depart(slot,now)
	if slot.leave~=nil then return end
	slot.leave=stamp(now+Director.Ahead)
	table.insert(self.lastOut,1,slot.id)
	while #self.lastOut>Director.LastOut do table.remove(self.lastOut)end
end
-- The oldest guest here (earliest arrival; the list order breaks ties), or the pair partner owed a leave.
function Director:oldest()
	local here=active(self)
	if self.owed then
		for _,slot in ipairs(here)do if slot.id==self.owed then return slot end end
		self.owed=nil
	end
	local oldest=nil
	for _,slot in ipairs(here)do if not oldest or slot.at<oldest.at then oldest=slot end end
	return oldest
end
function Director:leaveOldest(now)
	local slot=self:oldest()
	if not slot then return nil end
	self:depart(slot,now)
	if self.owed==slot.id then self.owed=nil
	else
		local r=Cast.ById[slot.id]
		if r and r.pair and onStage(self,r.pair)then self.owed=r.pair end -- a pair leaves one rotation apart
	end
	return slot
end

-- ── Batch 2 lane B: the golden guest ────────────────────────────────────────────────────────────────────────────────
-- Pure: is Days-together day `n` this user's golden day? Week w = floor((n - 1) / 7) has one golden day; week 0's is one
-- of days 3 to 7 (days 1 and 2 never), every later week's any of its seven.
function Director.goldenDay(userId,n)
	if type(userId)~="number"or type(n)~="number"or n~=math.floor(n)or n<3 or n>1e6 then return false end
	local G=Director.Golden
	local week=math.floor((n-1)/G.week)
	local h=hash(userId,week*7919+101)
	local index=if week==0 then 2+h%(G.week-2)else h%G.week
	return(n-1)%G.week==index
end
-- Pure: "/golden" (the owner's test, beta and Studio).
function Director.parseGolden(message)
	return type(message)=="string"and string.match(string.lower(message),"^%s*/golden%s*$")~=nil
end
function Director:goldenOn()
	local g=self.deps.golden
	if type(g)~="table"or type(g.on)~="function"then return false end
	local ok,on=pcall(g.on)
	return ok and on==true
end
-- The golden slot still in the garden at `now` (arrived or on its way in, not gone), or nil.
function Director:goldenSlot(now)
	for _,slot in ipairs(self.slots)do
		if slot.id==Director.Golden.id and(self.world==nil or now<Schedule.goneAt(self.world,slot))then return slot end
	end
	return nil
end
-- Is the golden guest in the garden right now (its arrival walk begun, its departure walk not over)? The hello's check.
function Director:goldenHere(now)
	now=now or self.deps.now()
	local slot=self:goldenSlot(now)
	return slot~=nil and now>=slot.at
end
-- Where the golden guest is at `now` by the published schedule (the same sample every screen draws), or nil.
function Director:goldenPosition(now)
	now=now or self.deps.now()
	local slot=self:goldenSlot(now)
	if not slot or not self.world then return nil end
	local hour=self.deps.hour and self.deps.hour()or nil
	local actor=Schedule.actor(self.world,Cast.ById[Director.Golden.id],slot,self.seed,now,hour,Schedule.stage(self.slots))
	local sample=actor and require(Shared.GardenActivity).sample(actor,now)
	return sample and sample.position or nil
end
-- The hello's check (lane B review 2): is `point` (a player's root) within Director.Golden.reach studs of the guest now?
function Director:goldenNear(point,now)
	if typeof(point)~="Vector3"then return false end
	now=now or self.deps.now()
	if not self:goldenHere(now)then return false end
	local at=self:goldenPosition(now)
	return at~=nil and(at-point).Magnitude<=Director.Golden.reach
end
function Director:goldenArrive(now)
	if self:goldenSlot(now)then return false,"Here"end
	local at=stamp(now+Director.Ahead)
	local lane=self:lane(at,now)
	if lane==nil then return false,"NoLane"end
	table.insert(self.slots,{id=Director.Golden.id,at=at,leave=stamp(at+Director.Golden.stay),lane=lane,n=0})
	self.goldenLast=now
	if self.deps.golden and self.deps.golden.arrived then pcall(self.deps.golden.arrived)end
	return true
end
-- Once a step while the guests run: the garden minutes, the golden day, the swap it waits for.
function Director:goldenStep(now)
	if not self:goldenOn()then self.goldenDue=nil;return end
	local G=Director.Golden
	local dt=math.clamp(now-(self.goldenAt or now),0,5)
	self.goldenAt=now
	self.goldenSeen=self.goldenSeen or {}
	self.goldenServed=self.goldenServed or {}
	local ok,list=pcall(self.deps.golden.players)
	if ok and type(list)=="table"then
		for _,p in ipairs(list)do
			local id=p.userId
			local seen=self.goldenSeen[id]
			if not seen or seen.day~=p.day then seen={day=p.day,t=0};self.goldenSeen[id]=seen end
			if p.garden==true then seen.t+=dt end
			if not self.goldenDue and seen.t>=G.inGarden and self.goldenServed[id]~=p.day and Director.goldenDay(id,p.n)then
				self.goldenDue={userId=id,day=p.day,at=now}
			end
		end
	end
	local due=self.goldenDue
	if not due then return end
	if now-(self.goldenLast or -math.huge)<G.gap or self:goldenSlot(now)then return end
	-- at the next guest swap (an arrival, a leave or the rotation), or within one Rotation of the due
	if(self.swapAt or -math.huge)>=due.at or now-due.at>=Director.Rotation then
		if self:goldenArrive(now)then
			self.goldenServed[due.userId]=due.day
			self.goldenDue=nil
		end
	end
end
-- `/golden`: in now, past its day and the hour's gap (still one at a time; needs `guests` and `guests_golden`).
function Director:goldenNow()
	if not(self.deps.on()and self.usable and self.world and self.world.usable)then return false,"guests are off here (/alive guests on)"end
	if not self:goldenOn()then return false,"the golden guest is off (/alive guests_golden on)"end
	local done,why=self:goldenArrive(self.deps.now())
	if not done then return false,if why=="Here"then "the golden guest is already here"else "no free walk lane right now; try again"end
	return true
end

-- ── The step ────────────────────────────────────────────────────────────────────────────────────────────────────────
function Director:target()
	return math.clamp(Director.Stage-(self.deps.players()or 0),0,Director.Max)
end
function Director:step(now)
	now=now or self.deps.now()
	local on=self.deps.on()
	if on and self.refused then self:once("refused",self.refused)end
	on=on and self.usable
	if on and self.deps.ready()then
		local scene=self.deps.scene()
		if scene~=self.checked then self.checked=scene;self:recheck()end
	end
	if not on or not self.world or not self.world.usable then
		if #self.slots>0 then table.clear(self.slots);table.clear(self.lastOut);self.owed=nil;self.nextRotation=nil end
		self:publish()
		return
	end
	local W=self.world
	-- forget departed slots once the schedule can no longer look back at them
	for i=#self.slots,1,-1 do
		local slot=self.slots[i]
		if slot.leave~=nil and now>Schedule.goneAt(W,slot)+Director.Memory*W.cycle then table.remove(self.slots,i)end
	end
	if not self.deps.quiet()then
		local target=self:target()
		local here=active(self)
		if #here>target then
			for _=1,#here-target do self:leaveOldest(now)end
			self.swapAt=now -- batch 2: the golden guest waits for a swap
		elseif #here<target then
			local id=self:pick(self:neededRole())
			if id then self:arrive(id,now);self.swapAt=now end
		elseif target>0 then
			local hour=self.deps.hour()
			local night=Schedule.isNight(now,hour)
			if not self.nextRotation then self.nextRotation=now+(if night then Director.NightRotation else Director.Rotation)end
			if now>=self.nextRotation then
				local leaving=self:leaveOldest(now)
				local role=leaving and Cast.ById[leaving.id]and Cast.ById[leaving.id].role or self:neededRole()
				local id=self:pick(role)
				if id then self:arrive(id,now)end
				self.rotations+=1
				self.nextRotation=now+(if night then Director.NightRotation else Director.Rotation)
				self.swapAt=now -- batch 2
			end
		end
		if #active(self)~=target then self.nextRotation=nil end
		-- batch 2: the golden guest (its own switch; off: nothing, as today)
		local okGolden,why=pcall(self.goldenStep,self,now)
		if not okGolden then self:once("golden","guests: golden step: "..tostring(why))end
	end
	self:publish()
end
-- The published text: {v, seed, slots, off, cut}; "" with no slots.
function Director:encode()
	if #self.slots==0 then return ""end
	local slots={}
	for _,slot in ipairs(self.slots)do
		table.insert(slots,{id=slot.id,at=slot.at,leave=slot.leave,lane=slot.lane,n=slot.n})
	end
	local off,cut={},{}
	for i in pairs(self.off or {})do table.insert(off,i)end
	for e in pairs(self.cut or {})do table.insert(cut,e)end
	table.sort(off);table.sort(cut)
	return game:GetService("HttpService"):JSONEncode({v=1,seed=self.seed,slots=slots,off=off,cut=cut})
end
function Director:publish()
	local text=self:encode()
	if text==self.published then return end
	self.published=text
	self.deps.publish(text)
end

return Director
