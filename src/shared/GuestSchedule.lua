-- Garden guests' schedule (slice V1, artifacts/qa-2026-12-15-beta89/SLICE-V1-PLAN.md; "Revised" 1 and 2 win). Pure and
-- shared: where a guest is, as a garden actor GardenActivity.sample / PetFollow.activity accept, from the server's slot
-- {id, at, leave, lane}, its seed and the server clock alone, so every screen (and a late joiner) draws it in the same place.
--
-- The fixed cycle grid (row 1): cycle k of lane L walks at ws(k) = k * Cycle + L * Cycle / Lanes, for at most Window
-- seconds (Cycle = 3 * Window, 12 lanes, so at most 4 guests walk at once, arrivals and departures included). Leg k goes
-- from leg k-1's destination to dest(k), which comes from (seed, guest, k) alone, along the baked next-hop routes
-- (GuestSpots, or GuestBake.routes over the server's disabled-spot mask); a cycle past `stay` keeps the spot. After a walk:
-- the pause (wanderPause), then the hold (the nook sit, a settle or standing) until the next cycle's walk.
-- Arrival (row 2): the first walk at or after `at` trots in from the arrival spot; `leave`: the first walk at or after it
-- trots out to the arrival spot, then the guest is gone. Night is the garden hour's (server time + Hour_offset; never
-- Lighting): Fable's split by the guest's place in the list (sleepers to a rest spot for the night, the dozy re-settle each
-- cycle, the awake keep to the lawn and the path; Lantern is always awake). Actions are wander / nookApproach /
-- wanderPause / nookRest / settle / none: never a lead* action. Ids are strings ("g:" ...), never a server actor's numbers.
local Shared=script.Parent
local Activity=require(Shared.GardenActivity)
local Bake=require(Shared.GuestBake)
local Schedule={}
Schedule.Lanes=12
Schedule.MaxWalking=4
Schedule.Pace=6      -- the planner's speed for a stroll (GardenActivity: about 2 studs a second along a route)
Schedule.Trot=9      -- arrivals and departures (FABLE-CALLS "Rotation": a trot along the arrival path)
Schedule.Pause=2     -- the look round after a stroll (PetWalkBeats)
Schedule.MinWindow,Schedule.MaxWindow=12,24
Schedule.Refresh=6   -- a cycle with a fresh pick at least every this many (bounds the look-back)
Schedule.HomeWeight=.7
Schedule.Period,Schedule.NightAt=3600,2880 -- GardenHour: night is 2880-3600 of the hour
-- Fable's night split by the guest's place in the published list: with 3, two sleep and one is awake; with 6, four sleep,
-- one dozes, one is awake; with 11, seven sleep, two doze, two are awake (Lantern is always one of them).
Schedule.NightPattern=table.freeze({"sleep","sleep","awake","sleep","dozy","sleep","sleep","dozy","awake","sleep","sleep"})
local ZERO=Vector3.zero

local function mix(h,n)
	n=math.floor(n)%4294967296
	for _=1,4 do
		h=bit32.bxor(h,n%256);n=math.floor(n/256)
		h=((h%256)*16777216+h*403)%4294967296
	end
	return h
end
-- Pure: a number in [0, 1) from integers (the seed, the cast index, the cycle, a salt).
function Schedule.roll(seed,a,b,c)
	local h=mix(mix(mix(mix(2166136261,seed),a),b+2^31),c)
	return h/4294967296
end
local roll=Schedule.roll

-- ── The world: the bake with the server's mask ─────────────────────────────────────────────────────────────────────
local worlds=setmetatable({},{__mode="k"})
local function maskKey(off,cut)
	local a,b={},{}
	for i in pairs(off or {})do table.insert(a,i)end
	for e in pairs(cut or {})do table.insert(b,e)end
	table.sort(a);table.sort(b)
	return table.concat(a,",").."|"..table.concat(b,",")
end
-- Pure: the bake as the schedule reads it, with `off` spots and `cut` edges ({[index]=true}) taken out. Cached per mask.
function Schedule.world(bake,off,cut)
	local key=maskKey(off,cut)
	local byMask=worlds[bake];if not byMask then byMask={};worlds[bake]=byMask end
	if byMask[key]then return byMask[key]end
	local spots,positions={},{}
	for i,s in ipairs(bake.Spots or {})do spots[i]=s;positions[i]=Bake.position(s)end
	local next=bake.Next
	if key~="|"then next=Bake.routes(spots,bake.Edges,off,cut)end
	local arrival=Bake.arrival(spots)
	local W={bake=bake,key=key,spots=spots,positions=positions,next=next,arrival=arrival,kinds={},any={},neighbours={}}
	local window=math.clamp((bake.Longest or 0)/(Schedule.Pace*.35)+2,Schedule.MinWindow,Schedule.MaxWindow)
	W.window=window;W.cycle=window*3;W.spacing=W.cycle/Schedule.Lanes
	if arrival and not(off and off[arrival])then
		for i,s in ipairs(spots)do
			local reach=i~=arrival and not(off and off[i])and next[arrival]and next[arrival][i]~=0 and next[i]and next[i][arrival]~=0
			if reach then
				W.kinds[s[4]]=W.kinds[s[4]]or{};table.insert(W.kinds[s[4]],i);table.insert(W.any,i)
			end
		end
	end
	for e,edge in ipairs(bake.Edges or {})do
		if not(cut and cut[e])then
			local a,b=edge[1],edge[2]
			W.neighbours[a]=W.neighbours[a]or{};table.insert(W.neighbours[a],b)
			W.neighbours[b]=W.neighbours[b]or{};table.insert(W.neighbours[b],a)
		end
	end
	W.usable=#W.any>0
	byMask[key]=W
	return W
end

-- ── Who and where ───────────────────────────────────────────────────────────────────────────────────────────────────
-- Pure: the stage from the published list: {count, lantern, rank[id], slot[id]}. A guest's night place is its slot's `n`
-- (the server gives each newcomer the lowest free place, kept until it leaves), so a join or a leave never moves another
-- guest's night role mid-night.
function Schedule.stage(slots)
	local out={count=0,rank={},slot={}}
	for _,slot in ipairs(slots or {})do
		out.rank[slot.id]=slot.n;out.slot[slot.id]=slot
		if slot.leave==nil then out.count+=1 end
	end
	return out
end
function Schedule.isNight(t,hour)
	if type(hour)~="table"or hour.on~=true then return false end
	return((t+(tonumber(hour.offset)or 0))%Schedule.Period)>=Schedule.NightAt
end
-- Pure: "sleep" | "dozy" | "awake" at night for a guest by its night place. `lanternHere`: Lantern is in the garden at
-- that moment by the clock (Schedule.present), so it takes the second awake place; dropping a departed record later
-- never changes anyone's role (code review 8).
function Schedule.nightRole(guest,rank,lanternHere)
	if guest.night=="awake"then return "awake"end
	local role=Schedule.NightPattern[rank or 99]or "sleep"
	if role=="awake"and rank==9 and lanternHere==true then role="sleep"end
	return role
end
local function ws(W,lane,k)return k*W.cycle+lane*W.spacing end
Schedule.walkStart=ws
local function firstCycle(W,lane,t)return math.ceil((t-lane*W.spacing)/W.cycle-1e-9)end
-- The cycles of a slot: ka (the arrival's walk), kd (the departure's walk, nil while it stays).
function Schedule.cycles(W,slot)
	local lane=slot.lane or 0
	local ka=firstCycle(W,lane,slot.at or -math.huge)
	local kd=if type(slot.leave)=="number"then math.max(ka+1,firstCycle(W,lane,slot.leave))else nil
	return ka,kd
end
-- Pure: is a slot's guest in the garden at time t by the clock (its arrival walk done, its departure walk not begun)?
function Schedule.present(W,slot,t)
	if type(slot)~="table"then return false end
	local la,ld=Schedule.cycles(W,slot)
	local lane=slot.lane or 0
	return t>=ws(W,lane,la)+W.window and not(ld and t>=ws(W,lane,ld))
end
local function roleAt(W,guest,stage,t,hour)
	if not Schedule.isNight(t,hour)then return "day"end
	local lantern=stage and stage.slot.lantern
	return Schedule.nightRole(guest,stage and stage.rank[guest.id],lantern~=nil and Schedule.present(W,lantern,t))
end
Schedule.roleAt=roleAt
-- When a departed slot is surely gone (its departure walk's window has passed): the server frees its lane then.
function Schedule.goneAt(W,slot)
	local _,kd=Schedule.cycles(W,slot)
	return if kd then ws(W,slot.lane or 0,kd)+W.window+1 else math.huge
end

local function pickFrom(W,list,seed,index,k,salt)
	if not list or #list==0 then list=W.kinds.lawn end
	if not list or #list==0 then list=W.any end
	return list[1+math.floor(roll(seed,index,k,salt)*#list)]
end
-- dest(k) for one guest: a spot index (the arrival spot before it arrives or once it leaves).
local function destination(W,guest,slot,seed,k,hour,stage,depth,asLeader)
	local index=require(Shared.GuestCast).Index[guest.id]or 0
	local lane=slot.lane or 0
	local ka,kd=Schedule.cycles(W,slot)
	if k<ka or(kd and k>=kd)then return W.arrival end
	local night=Schedule.isNight(ws(W,lane,k),hour)
	local role=roleAt(W,guest,stage,ws(W,lane,k),hour)
	if role=="sleep"or role=="dozy"then
		-- one rest spot for the whole night (the hour's index keys it)
		local n=math.floor((ws(W,lane,k)+(tonumber(hour and hour.offset)or 0))/Schedule.Period)
		return pickFrom(W,W.kinds.rest,seed,index,-(n+1),4)
	end
	-- Dumpling strolls beside Apricot while Apricot is here (a neighbour of Apricot's spot). "Here" is by the clock (the
	-- leader's arrival walk done, its departure walk not begun), so the answer for a past cycle never changes.
	-- Any depth (code review 3): a past cycle's answer must match what was drawn then; only the leader's own call skips it.
	local leaderSlot=not asLeader and guest.follows and stage and stage.slot[guest.follows]
	local t=ws(W,lane,k)
	if leaderSlot and not Schedule.present(W,leaderSlot,t)then leaderSlot=nil end
	if leaderSlot then
		local Cast=require(Shared.GuestCast)
		local leader=Cast.ById[guest.follows]
		local kl=math.floor((t-(leaderSlot.lane or 0)*W.spacing)/W.cycle) -- the leader's latest walk at or before t
		local spot=leader and destination(W,leader,leaderSlot,seed,kl,hour,stage,0,true)
		if spot and spot~=W.arrival then
			for _,near in ipairs(W.neighbours[spot]or{})do
				if near~=W.arrival and table.find(W.any,near)then return near end
			end
		end
	end
	local nightBefore=Schedule.isNight(ws(W,lane,k-1),hour)
	local fresh=k==ka or k%Schedule.Refresh==0 or night~=nightBefore or roll(seed,index,k,3)>=(guest.stay or 0)
	if not fresh and(depth or 0)<Schedule.Refresh+2 then return destination(W,guest,slot,seed,k-1,hour,stage,(depth or 0)+1,asLeader)end
	local list
	if night then list=if roll(seed,index,k,1)<.5 then W.kinds.path else W.kinds.lawn -- awake: no park, no ball
	elseif roll(seed,index,k,1)<Schedule.HomeWeight then list=W.kinds[guest.home]end
	return pickFrom(W,list,seed,index,k,2)
end
Schedule.destination=destination

-- ── Walks ───────────────────────────────────────────────────────────────────────────────────────────────────────────
local routeCache,routeCount={},0
local function heading(W,route)
	if not route or #route<2 then return nil end
	local a,b=W.positions[route[#route-1]],W.positions[route[#route]]
	return math.atan2(b.X-a.X,b.Z-a.Z)
end
-- A guest's facing at a spot, from (seed, guest, spot) alone (code review 1): every walk ends turned to it, so a guest
-- holding one spot for any length of time faces the same way on every screen.
local function facing(seed,index,spot)return roll(seed,index,spot or 0,7)*math.pi*2 end
Schedule.facing=facing
local function wrap(a)return math.atan2(math.sin(a),math.cos(a))end
-- The legs of a walk along `route` (spot indices), from rest to rest, at `speed`, ending turned to `endYaw`, fitted
-- inside the window.
local function legs(W,route,speed,yaw,endYaw)
	local key=W.key..":"..table.concat(route,",")..":"..speed..":"..math.floor((yaw or 0)*1000)..":"..math.floor((endYaw or 0)*1000)
	local cached=routeCache[key];if cached then return cached.path,cached.total end
	local from=W.positions[route[1]]
	local points={}
	for i=2,#route do table.insert(points,W.positions[route[i]])end
	local path,total
	for _=1,3 do
		path,total=Activity.through(from,points,ZERO,speed,yaw or 0)
		if not path then
			path,total={},0
			local at,turn=from,yaw or 0
			for _,point in ipairs(points)do
				local hop,seconds=Activity.plan(at,point,ZERO,speed,0,turn)
				for _,leg in ipairs(hop)do table.insert(path,leg)end
				total+=seconds;at=point
				local last=hop[#hop];if last then turn=(last.yaw or 0)+(last.turn or 0)end
			end
		end
		-- the closing turn in place to the spot's facing
		local last=path[#path]
		if last and endYaw then
			local _,_,arrived=Activity.legPose(last,last.duration)
			local turn=wrap(endYaw-(arrived or endYaw))
			if math.abs(turn)>.001 then
				local d=Activity.turnSeconds(turn)
				local at=last.to
				table.insert(path,{from=at,to=at,v0=Activity.pack(ZERO),v1=Activity.pack(ZERO),duration=d,yaw=arrived,turn=turn,turnDuration=d,pivot=true})
				total+=d
			end
		end
		if total<=W.window then break end
		speed*=total/W.window*1.05
	end
	if total>W.window then
		-- last resort (a masked detour longer than any baked route): the same curves, quicker
		local f=W.window/total
		for _,leg in ipairs(path)do leg.duration*=f;if leg.turnDuration then leg.turnDuration*=f end end
		total=W.window
	end
	if routeCount>400 then table.clear(routeCache);routeCount=0 end
	routeCache[key]={path=path,total=total};routeCount+=1
	return path,total
end
local function still(W,spot,startTime,endTime,yaw,behavior,action,id)
	local p=Activity.pack(W.positions[spot])
	return{behavior=behavior,action=action,from=p,to=p,startTime=startTime,endTime=endTime,yaw=yaw,mode="Room",
		actionId=id,generation=id,spot=spot}
end
-- The walk-pause kind PetWalkBeats reads from a string id's "~n" tail (0 look round, 1 sniff, 2 nothing).
local function pauseKind(guest,seed,index,k)
	if guest.pause then return guest.pause end
	return math.floor(roll(seed,index,k,5)*3)
end

-- Pure: the guest's actor at server time `now`, or nil when it is not in the garden (before its arrival walk, after its
-- departure walk). hour {on, offset}: the garden hour (nil: always day). stage: Schedule.stage of the published list.
function Schedule.actor(W,guest,slot,seed,now,hour,stage)
	if not W or not W.usable or type(now)~="number"or type(slot)~="table"then return nil end
	local Cast=require(Shared.GuestCast)
	local index=Cast.Index[guest.id]or 0
	local lane=slot.lane or 0
	local k=math.floor((now-lane*W.spacing)/W.cycle)
	local ka,kd=Schedule.cycles(W,slot)
	if k<ka or(kd and k>kd)then return nil end
	local tag="g:"..guest.id..":"..k
	local memo={}
	local function dest(j)
		local v=memo[j]
		if v==nil then v=destination(W,guest,slot,seed,j,hour,stage);memo[j]=v end
		return v
	end
	-- the latest cycle at or before `upto` that walked (its from and to), within the look-back
	local function lastWalk(upto)
		for j=upto,math.max(ka,upto-2*Schedule.Refresh),-1 do
			local a,b=dest(j-1),dest(j)
			if a~=b then return j,a,b end
		end
		return nil
	end
	local from=dest(k-1)
	local to=dest(k)
	local start=ws(W,lane,k)
	local role=roleAt(W,guest,stage,start,hour)
	-- the hold before this cycle's walk (its yaw: the last hop it walked in on)
	local function holdAction(spot)
		local kind=W.spots[spot]and W.spots[spot][4]
		if role=="sleep"or role=="dozy"or(role=="day"and guest.pose=="nap")then return "rest",if kind=="rest"then "nookRest"else "settle"end
		if role=="day"and guest.pose=="sit"then return "rest","settle"end
		return "idle","none"
	end
	local route=if from~=to then Bake.path(W.next,from,to)else nil
	-- the yaw it stands at before this cycle: its facing at the spot it holds (code review 1)
	local priorYaw=facing(seed,index,from)
	if route then
		local speed=if k==ka or k==kd then Schedule.Trot else Schedule.Pace
		local yaw=facing(seed,index,to)
		local path,total=legs(W,route,speed,priorYaw,yaw)
		local behavior,action=holdAction(to)
		local walkAction=if action=="nookRest"and to~=W.arrival then "nookApproach"else "wander"
		local before=still(W,from,start-W.cycle+W.window,start,priorYaw,"idle","none",tag..":h0")
		if now<start+total then
			local p,q=Activity.pack(W.positions[from]),Activity.pack(W.positions[to])
			return{behavior="investigate",action=walkAction,from=p,to=q,path=path,startTime=start,endTime=start+total,yaw=priorYaw,mode="Room",
				actionId=tag..":w",generation=tag..":w",previous=before,arriving=k==ka,leaving=k==kd,route=route}
		end
		if k==kd then return nil end
		local walked={behavior="investigate",action=walkAction,from=Activity.pack(W.positions[from]),to=Activity.pack(W.positions[to]),path=path,
			startTime=start,endTime=start+total,yaw=priorYaw,mode="Room",actionId=tag..":w",generation=tag..":w"}
		local pause=still(W,to,start+total,start+total+Schedule.Pause,yaw,"rest","wanderPause",tag..":p~"..pauseKind(guest,seed,index,k))
		if now<start+total+Schedule.Pause then pause.previous=walked;return pause end
		local hold=still(W,to,start+total+Schedule.Pause,start+W.cycle,yaw,behavior,action,"g:"..guest.id..":"..k..":h:"..action)
		pause.previous=nil;hold.previous=pause
		return hold
	end
	if kd and k>=kd then return nil end
	-- No walk this cycle: the same hold that began when its last walk ended (code review 6: the start is that walk's
	-- own end, so the age never steps back and a sleeper's face never flickers awake). Past the look-back the stretch is
	-- dated from the arrival (earlier: the age only grows). The dozy settle again each cycle.
	local behavior,action=holdAction(to)
	local began,from0=start,k
	if role~="dozy"then
		local lastJ,lastA,lastB=lastWalk(k-1)
		if lastJ then
			local walkedRoute=Bake.path(W.next,lastA,lastB)
			local _,walkedTotal=legs(W,walkedRoute,if lastJ==ka then Schedule.Trot else Schedule.Pace,facing(seed,index,lastA),facing(seed,index,lastB))
			began,from0=ws(W,lane,lastJ)+walkedTotal+Schedule.Pause,lastJ
		else began,from0=ws(W,lane,ka)+W.window+Schedule.Pause,ka end
	end
	local id="g:"..guest.id..":"..from0..":h:"..action
	local hold=still(W,to,began,start+W.cycle,priorYaw,behavior,action,id)
	hold.previous=still(W,to,began-W.cycle,began,priorYaw,behavior,action,id.."-")
	return hold
end
-- Pure: is this actor walking at `now` (a stroll, an arrival or a departure)?
function Schedule.walking(actor,now)
	return type(actor)=="table"and(actor.action=="wander"or actor.action=="nookApproach")and now>=actor.startTime and now<actor.endTime
end
-- Pure: the client's read of the published text: {seed, slots, off={[i]=true}, cut={[e]=true}} or nil.
function Schedule.decode(text)
	if type(text)~="string"or text==""then return nil end
	local ok,data=pcall(function()return game:GetService("HttpService"):JSONDecode(text)end)
	if not ok or type(data)~="table"or data.v~=1 or type(data.slots)~="table"then return nil end
	local slots={}
	for _,slot in ipairs(data.slots)do
		if type(slot)=="table"and require(Shared.GuestCast).ById[slot.id]and type(slot.at)=="number"and type(slot.lane)=="number"then
			table.insert(slots,{id=slot.id,at=slot.at,leave=if type(slot.leave)=="number"then slot.leave else nil,lane=slot.lane,n=slot.n})
		end
	end
	local off,cut={},{}
	for _,i in ipairs(type(data.off)=="table"and data.off or {})do if type(i)=="number"then off[i]=true end end
	for _,e in ipairs(type(data.cut)=="table"and data.cut or {})do if type(e)=="number"then cut[e]=true end end
	return {seed=tonumber(data.seed)or 1,slots=slots,off=off,cut=cut}
end
return table.freeze(Schedule)
