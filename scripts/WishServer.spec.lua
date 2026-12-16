-- Batch 2 lane B, the wishing star on the server (artifacts/handoff-2026-12/PLAN-2.md "Wishing star"; FABLE-BRIEFS-2 1):
--   StarClock   the shared night (the client's LifeSceneSim reads the same functions), the server's hour clock and the
--               client's are one clock (Hour_offset moves both), the wish window, /wish's forced timeline
--   FindsHost   one star find a night a player at streak 3 + 1.5 s, an existing finds spot near the player; three waiting:
--               the oldest waiting goes, never a queued or written one; deduped by the hour number in memory; a busy
--               player is skipped; off (switch, hour or finds): nothing; /wish fires the client and places past the dedupe
--   switches    Alive `wish` declared off live and on on the beta, its FeatureFlags ceiling
-- Offline: DASH_SPECS="WishServer" python scripts/run_dash_server_specs.py
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local StarClock=require(Shared.StarClock)
	local Hour=require(Shared.GardenHour)
	local Finds=require(Shared.Finds)
	local Alive=require(Shared.Alive)
	local Flags=require(Shared.FeatureFlags)
	local Daily=require(Shared.DailyContracts)
	local Catalog=require(Shared.EggCatalog)
	local Host=require(server.FindsHost)
	local H=require(server.HatchProgress)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b,e)return math.abs(a-b)<(e or 1e-6)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local function finds()Finds.inject({flags={GardenFinds=true},studio=true})end
	local function signal()
		local s={list={}}
		function s:Connect(fn)table.insert(s.list,fn);return{Disconnect=function()local at=table.find(s.list,fn);if at then table.remove(s.list,at)end end}end
		function s.fire(...)for _,fn in ipairs(table.clone(s.list))do fn(...)end end
		return s
	end
	local HOME=Vector3.new(0,5,0)
	-- FindsHost's own spec rig (fake players, remotes and clock over the real save transactions), with the wish's deps.
	local function rig()
		local c={now=1000,serial=0,players={},boards={},remotes={},parked={},beat=signal(),hour=nil,wishOn=true}
		local function player(id)
			local p={UserId=id,Parent=true}
			local root={Position=HOME}
			p.root=root;p.humanoid={Health=100}
			p.Character={FindFirstChild=function(_,name)return if name=="HumanoidRootPart"then root else nil end,
				FindFirstChildOfClass=function()return p.humanoid end,IsDescendantOf=function()return true end}
			c.players[id]=p
			local db,ctl={},{now=1700000000,serial=0}
			local adapter={now=function()return ctl.now end,guid=function()ctl.serial+=1;return id.."-"..ctl.serial end,random=function()return .1 end,wait=function()end,
				update=function(key,transform)
					local value=transform(copy(db[key]))
					if value then db[key]=copy(value)end
					return copy(value)
				end}
			H.load(id,{rank=1},adapter)
			local key="player_"..id
			db[key].hatching.inventoryMask=Catalog.bit("pip");db[key].hatching.lease={token="",expiresAt=0}
			local board={player=p,mode="Room",closing=false,profileReady=true,profile={companionId="pip"},nursery=H.load(id,{rank=1},adapter)}
			p.board=board;c.boards[p]=board
			c.garden.actors[id]={petId="pip",mode="Room"}
			return p
		end
		c.garden={actors={}}
		c.d={remotes={},garden=c.garden,boards=c.boards,players={GetPlayerByUserId=function(_,id)return c.players[id]end},nursery=H,
			canProgress=function(board)return board.profileReady and board.nursery.status=="Ready"and not board.nurseryBusy end,
			active=function(board)return not board.conflict end,
			publishNursery=function()end,publishState=function()end,dayOf=Daily.dayOf,
			clock=function()return c.now end,guid=function()c.serial+=1;return "g"..c.serial end,random=Random.new(7),
			remote=function(_,name)
				local remote={sent={},OnServerEvent=signal()}
				function remote:FireClient(to,packet)table.insert(self.sent,{to=to,packet=packet})end
				c.remotes[name]=remote
				return remote
			end,heartbeat=c.beat,
			spawn=function(fn)local ok,e=coroutine.resume(coroutine.create(fn));assert(ok,e)end,
			wait=function(seconds)table.insert(c.parked,{due=c.now+seconds,co=coroutine.running()});coroutine.yield()end,
			hourClock=function()return c.hour end,wishOn=function()return c.wishOn end}
		player(1)
		c.host=Host.mount(c.d)
		-- Eight steps a second; the hour clock moves with the server clock (when it is on).
		function c.run(seconds)
			for _=1,math.floor(seconds*8+.5)do
				c.now+=.125
				if c.hour then c.hour+=.125 end
				c.beat.fire()
				for i=#c.parked,1,-1 do
					local parked=c.parked[i]
					if parked.due<=c.now then table.remove(c.parked,i);local ok,e=coroutine.resume(parked.co);assert(ok,e)end
				end
			end
		end
		function c.got(kind)
			local out={}
			for _,e in ipairs(c.remotes.FindsEvent and c.remotes.FindsEvent.sent or {})do
				if kind==nil or e.packet.kind==kind then table.insert(out,e.packet)end
			end
			return out
		end
		function c.spots()local all=c.got("spots");local last=all[#all];return last and last.list or {}end
		function c.stars()local n=0;for _,f in ipairs(c.spots())do if f.star then n+=1 end end;return n end
		function c.rec()return c.host:record(c.players[1].board)end
		return c
	end

	local ok,problem=pcall(function()
		-- ── StarClock ───────────────────────────────────────────────────────────────────────────────────────────────
		test("StarClock: the night's three streaks in 3120-3360 s of the hour, 6-9 s apart; the same numbers every call",function()
			for hour=0,40 do
				local times=StarClock.starTimes(hour)
				assert(#times==3 and times[1]>=hour*3600+3120 and times[3]+StarClock.Star.time<=hour*3600+3360,"in the window "..hour)
				for j=2,3 do local gap=times[j]-times[j-1];assert(gap>=6-1e-9 and gap<=9+1e-9,"gap")end
				local again=StarClock.starTimes(hour)
				assert(again[1]==times[1]and again[3]==times[3],"pure")
				local j,u,h=StarClock.starAt(times[2]+.1);assert(j==2 and near(u,.1/.7)and h==hour)
			end
			assert(StarClock.starAt(5*3600+100)==nil and StarClock.starAt(0/0)==nil and StarClock.starAt("x")==nil)
		end)
		test("parity: the server's hour clock (Hour.time) is the client's (now + Hour.offset), Hour_offset included",function()
			local saved=workspace:GetAttribute(Hour.OffsetAttribute)
			local okOffset,why=pcall(function()
				for _,offset in ipairs({0,1000,-30.5,3600*5+3125})do
					workspace:SetAttribute(Hour.OffsetAttribute,offset)
					local now=workspace:GetServerTimeNow()
					local server=Hour.time()                -- init.server's FindsHost hourClock
					local client=now+Hour.offset()          -- GardenLife's data.hourClock(now)
					assert(near(server,client,.5),"offset "..offset)
					assert(StarClock.hourOf(server)==StarClock.hourOf(client)or near(server%3600,0,.5)or near(server%3600,3600,.5),"one hour")
				end
			end)
			workspace:SetAttribute(Hour.OffsetAttribute,saved)
			assert(okOffset,why)
		end)
		test("the wish window: streak 3 + 1.5 s for 20 s, once an hour number; /wish's forced streaks and landing",function()
			local hour=7
			local at=StarClock.wishAt(hour)
			assert(near(at,StarClock.starTimes(hour)[3]+1.5))
			assert(StarClock.wishDue(at-.1,nil)==nil and StarClock.wishDue(at,nil)==hour and StarClock.wishDue(at+19.9,nil)==hour)
			assert(StarClock.wishDue(at+20,nil)==nil and StarClock.wishDue(at+1,hour)==nil,"after the window; the same hour")
			assert(StarClock.wishDue(nil,nil)==nil and StarClock.wishDue(0/0,nil)==nil)
			assert(StarClock.forcedAt(.4)==nil and StarClock.forcedAt(.6)==1 and StarClock.forcedAt(7.6)==2 and StarClock.forcedAt(15.1)==3)
			assert(StarClock.forcedAt(16)==nil and near(StarClock.forcedLand(),16.5))
		end)
		test("Finds.pickWish: the nearest open spot to the player, never a live one, never past the cliff unless it is open",function()
			local spot=Finds.pickWish({},HOME,false)
			assert(type(spot)=="number","a spot")
			local flat=function(s)local p=Finds.position(s);return Vector2.new(p.X-HOME.X,p.Z-HOME.Z).Magnitude end
			for s=1,#Finds.Spots do
				if not Finds.isUp(s)then assert(flat(spot)<=flat(s)+1e-6,"nearest")end
			end
			assert(Finds.pickWish({spot},HOME,false)~=spot,"not a live spot")
			assert(Finds.pickWish({},nil,false)==nil)
		end)

		-- ── FindsHost ───────────────────────────────────────────────────────────────────────────────────────────────
		test("one star find a night at streak 3 + 1.5 s, near the player, marked star; never twice in the hour",function()
			finds();local c=rig();c.run(1.5)
			local hour=9
			c.hour=StarClock.wishAt(hour)-3;c.run(2)
			assert(c.stars()==0,"not before the landing")
			c.run(2);assert(c.stars()==1 and #c.spots()==1,"the find")
			assert(c.host.wished[1]==hour,"deduped by the hour number")
			c.run(15);assert(c.stars()==1,"once")
			c.host.wishHour=nil;c.run(1);assert(c.stars()==1,"a second pass in the same hour: the player's dedupe holds")
			c.hour=StarClock.wishAt(hour+1)+.5;c.run(1);assert(c.stars()==2,"the next night's")
		end)
		test("three waiting: the oldest waiting goes for the star; a queued or written claim is never touched",function()
			finds();local c=rig();c.run(1.5)
			local rec=c.rec()
			for i=1,Finds.Waiting do table.insert(rec.live,{id="old"..i,spot=i*2})end
			local queued={id="queued",spot=20};local flight={id="flying"}
			table.insert(rec.queue,queued);rec.flight=flight
			c.hour=StarClock.wishAt(3)+.5;c.run(1)
			assert(#rec.live==Finds.Waiting,"still three")
			assert(rec.live[1].id=="old2"and rec.live[2].id=="old3"and rec.live[3].star==true,"the oldest went")
			assert(#rec.queue==1 and rec.queue[1]==queued and rec.flight==flight,"the queue and the write untouched")
		end)
		test("a busy player (the deck, a race or a hatch) is skipped that night; off: nothing at all",function()
			finds();local c=rig();c.run(1.5)
			local board=c.players[1].board
			board.mode="Board";c.hour=StarClock.wishAt(4)+.5;c.run(2)
			assert(c.stars()==0 and c.host.wished[1]==nil,"skipped")
			board.mode="Room";c.run(2);assert(c.stars()==0,"the night was handed out once")
			c.wishOn=false;c.hour=StarClock.wishAt(5)+.5;c.run(2);assert(c.stars()==0,"Alive wish off")
			c.wishOn=true;c.hour=nil;c.run(2);assert(c.stars()==0,"the hour off")
			c.hour=StarClock.wishAt(6)+.5;c.run(1);assert(c.stars()==1,"on again")
		end)
		test("/wish: the owner's screen plays the star now, its find past the dedupe forcedLand s later",function()
			assert(Host.parseWish("/wish")and Host.parseWish("  /WISH ")and not Host.parseWish("/wish me")and not Host.parseWish("/wishes"))
			finds();local c=rig();c.run(1.5)
			local board=c.players[1].board
			c.hour=StarClock.wishAt(2)+.5;c.run(1);assert(c.stars()==1 and c.host.wished[1]==2)
			assert(c.host:wishNow(board)==true)
			local told=c.got("wish");assert(#told==1,"the client told")
			c.run(StarClock.forcedLand()-.5);assert(c.stars()==1,"not yet")
			c.run(1);assert(c.stars()==2 and c.host.wished[1]==2,"placed; the night's dedupe unchanged")
			c.wishOn=false;local done,why=c.host:wishNow(board);assert(done==false and type(why)=="string","off: refused with a reason")
		end)
		test("switch: Alive `wish` declared, off on live, on on the beta; the FeatureFlags ceiling",function()
			assert(table.find(Alive.Features,"wish")and Alive.ceiling("wish",{AliveWish=true},nil,true)and not Alive.ceiling("wish",{},nil,true))
			assert(Alive.Defaults.wish==false and Alive.BetaDefaults.wish==true and Flags.AliveWish==true)
		end)
	end)
	Finds.inject(nil)
	assert(ok,problem)
	return{passed=#cases,cases=cases}
end
