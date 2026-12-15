-- Retention slice 9, away finds (artifacts/handoff-2026-12/PLAN-RETENTION.md row 9; Fable's brief FABLE-BRIEFS-RETENTION
-- 2), the server half:
--   Switch     Onboard `awayfinds`: appended after comeback, its attribute and key; an explicit `=false` default (live
--              with no key is off), on in the beta place and Studio through Onboard.BetaDefaults; explicit values win
--   AwayState  the tiers and their boundaries (4/8/24 h -> 2/3/5, never more); once a game day; graduated only; the read
--              fails closed to "paid today" and the next pay writes the repaired form (no Stars), so tomorrow opens;
--              unknown keys kept; markSeen only marks the paid day; the flavour thing is stable
--   Hatching   joinLastAt from the acquire (before the renew stamps lastAt); the pay at load is one write (Stars and the
--              find's XP), once a session and once a day; a rejoin after a renew or release is ~0 h (no farm); a second
--              server is Locked while the first holds the lease and, once it loads, has nothing to pay; the tap only
--              marks `seen` in memory and the lease renew writes it (no extra write, no Stars); a find never opened is
--              shown again next join; public.away only while the switch is on and the save has graduated
--   AwayHost   pays once at load through its loop (quiet window, never mid-round), logs the Stars as the AwayFind source,
--              closes the session on a final answer; off: nothing written
--   Return     field 2 says "find" when an away find waits (after the nest's, before the stamp)
-- Offline: DASH_SPECS="AwayServer" python scripts/run_dash_server_specs.py
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Onboard=require(Shared.Onboard)
	local Places=require(Shared.Places)
	local Daily=require(Shared.DailyContracts)
	local Teach=require(Shared.TeachMarks)
	local H=require(server.HatchProgress)
	local Away=require(server.AwayState)
	local Host=require(server.AwayHost)
	local Return=require(server.ReturnVisit)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local ON={flags={OnboardingV3=true},studio=true}
	local function env(extra)local e=copy(ON);for k,v in pairs(extra or {})do e[k]=v end;return e end
	local START=1795410000+7200
	local HOUR=3600
	local DONE=Teach.with(0,"done")
	local Hatching_LEASE=H.LeaseSeconds
	local fixtures=0
	local function adapterFor(db,c)
		return {now=function()return c.now end,guid=function()c.serial+=1;return c.prefix..c.serial end,
			random=function()return .5 end,wait=function()end,
			update=function(key,transform)
				c.writes+=1
				local value=transform(copy(db[key]))
				if value then db[key]=copy(value)end
				return copy(value)
			end}
	end
	local function load(db,c)
		local h=H.load(1,{},adapterFor(db,c));h.restricted=false
		h.statPetOf=function()return "pip"end
		return h
	end
	-- Leave (the release writes lastAt), `seconds` pass, the save's fields changed, join again.
	local function rejoin(h,db,c,seconds,changes)
		H.release(h);c.now+=seconds
		local saved=db.player_1.hatching
		saved.lease.expiresAt=0
		for k,v in pairs(changes or {})do saved[k]=copy(v)end
		local again=load(db,c);assert(again.status=="Ready","rejoin "..tostring(again.status))
		return again
	end
	local function fresh(changes)
		fixtures+=1
		local db,c={},{now=START,serial=0,writes=0,prefix="aw_"..fixtures.."_"}
		local h=load(db,c);assert(h.status=="Ready","fixture "..tostring(h.status))
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		local base={nectar=100,teachMask=DONE}
		for k,v in pairs(changes or {})do base[k]=v end
		return rejoin(h,db,c,200,base),db,c
	end
	local function saved(db)return db.player_1.hatching end
	local function today(c)return Daily.dayOf(c.now)end

	local ok,problem=pcall(function()
		local function mountHost(boards,on)
			local beat={fns={}}
			function beat:Connect(fn)table.insert(self.fns,fn);return {Disconnect=function()end}end
			local clock={t=0}
			local logged={}
			local host=Host.mount({boards=boards,nursery=H,canProgress=function()return true end,publishNursery=function()end,
				publishState=function()end,economy={source=function(_,amount,balance,kind,sku)table.insert(logged,{amount,balance,kind,sku})end},
				heartbeat=beat,clock=function()return clock.t end,on=function()return on end})
			local function run(seconds)
				for _=1,seconds do clock.t+=1;for _,fn in ipairs(beat.fns)do fn()end end
			end
			return host,run,logged
		end
		-- ── The switch ────────────────────────────────────────────────────────────────────────────────────────────────
		test("switch: awayfinds appended after comeback, Onboard_awayFinds / onboard_awayfinds, an explicit false default",function()
			assert(table.find(Onboard.Features,"awayfinds")==table.find(Onboard.Features,"comeback")+1,"appended, nothing renumbered")
			assert(Onboard.Attributes.awayfinds=="Onboard_awayFinds"and Onboard.Keys.awayfinds=="onboard_awayfinds")
			assert(Onboard.Defaults.awayfinds==false,"explicit =false (a missing key resolves ON otherwise)")
			assert(Onboard.BetaDefaults.awayfinds==true)
		end)
		test("switch: no key is OFF on live, ON on the beta place and in Studio; explicit values and the override win",function()
			assert(Onboard.resolve(nil,nil,true,"awayfinds",false)==false,"live, no key: off")
			assert(Onboard.resolve("junk",nil,true,"awayfinds",false)==false,"live, malformed: off")
			assert(Onboard.resolve(nil,nil,true,"awayfinds",Onboard.beta(Places.Beta,false))==true,"beta: on")
			assert(Onboard.resolve(nil,nil,true,"awayfinds",Onboard.beta(Places.Live,true))==true,"Studio: on")
			assert(Onboard.resolve(nil,nil,true,"awayfinds",Onboard.beta(Places.Live,false))==false)
			assert(Onboard.resolve(false,nil,true,"awayfinds",true)==false and Onboard.resolve(true,nil,true,"awayfinds",false)==true)
			assert(Onboard.resolve(true,false,true,"awayfinds",true)==false,"the override wins")
			Onboard.inject(env())
			assert(not Onboard.on("awayfinds"),"a spec env: off unless it says true")
			Onboard.inject(env({awayfinds=true}))
			assert(Onboard.on("awayfinds"))
		end)

		-- ── AwayState: the numbers ────────────────────────────────────────────────────────────────────────────────────
		test("tiers: under 4 h nothing; 4 h 2, 8 h 3, 24 h 5; a week pays as a day",function()
			local want={{0,0},{4*HOUR-1,0},{4*HOUR,2},{8*HOUR-1,2},{8*HOUR,3},{24*HOUR-1,3},{24*HOUR,5},{7*24*HOUR,5},{90*24*HOUR,5}}
			for _,w in ipairs(want)do assert(Away.stars(w[1])==w[2],tostring(w[1]).." -> "..tostring(Away.stars(w[1])))end
			assert(Away.tier(4*HOUR).bucket=="4-8h"and Away.tier(8*HOUR).bucket=="8-24h"and Away.tier(30*HOUR).bucket=="24h+")
			assert(Away.stars(0/0)==0 and Away.stars(nil)==0)
		end)
		test("owed: no lastAt, a future lastAt, short, not graduated, paid today; else the tier",function()
			local now=START
			local d=Daily.dayOf(now)
			local s={teachMask=DONE}
			assert(select(2,Away.owed(s,{today=d,lastAt=nil,now=now}))=="NoLastAt")
			assert(select(2,Away.owed(s,{today=d,lastAt=now+1000,now=now}))=="NoLastAt")
			assert(select(2,Away.owed(s,{today=d,lastAt=now-3*HOUR,now=now}))=="Short")
			assert(select(2,Away.owed({teachMask=0},{today=d,lastAt=now-5*HOUR,now=now}))=="NotGraduated")
			assert(Away.owed(s,{today=d,lastAt=now-5*HOUR,now=now})==2)
			assert(Away.owed(s,{today=d,lastAt=now-30*HOUR,now=now})==5)
			local paid={teachMask=DONE,away={v=1,day=d,b=2,seen=false}}
			assert(select(2,Away.owed(paid,{today=d,lastAt=now-30*HOUR,now=now}))=="AlreadyToday")
			local yesterday={teachMask=DONE,away={v=1,day=tostring(tonumber(d)-1),b=2,seen=true}}
			assert(Away.owed(yesterday,{today=d,lastAt=now-30*HOUR,now=now})==5)
		end)
		test("pay: Stars and XP once a game day; a second pay the same day refuses; the next day pays",function()
			local s={teachMask=DONE,nectar=10,inventoryMask=0}
			local okP,info=Away.pay(s,{day="100",stars=3})
			assert(okP and info.stars==3 and s.nectar==13 and s.away.day=="100"and s.away.b==3 and s.away.seen==false and s.away.v==1)
			local again,why=Away.pay(s,{day="100",stars=5})
			assert(not again and why=="AlreadyToday"and s.nectar==13)
			assert(Away.pay(s,{day="101",stars=2})and s.nectar==15 and s.away.day=="101"and s.away.b==2)
			assert(select(2,Away.pay({teachMask=0,nectar=0},{day="100",stars=2}))=="NotGraduated")
			assert(select(2,Away.pay({teachMask=DONE,nectar=Away.BalanceLimit},{day="100",stars=2}))=="BalanceLimit")
		end)
		test("fail closed: a malformed field reads as paid today; the pay writes the repaired form with no Stars; tomorrow pays",function()
			for _,bad in ipairs({"junk",42,{day={}},{day="x"},{day="99999999"}})do
				local s={teachMask=DONE,nectar=10,away=copy(bad)}
				local view=Away.read(s,"100")
				assert(view.closed and Away.paidOn(view,"100")and view.b==0,"closed: "..tostring(bad))
				assert(Away.public(s,"100",1).open==nil and Away.public(s,"100",1).paid==true,"nothing to open")
				assert(Away.owed(s,{today="100",lastAt=1,now=8640000})==0,"a repair write, no Stars")
				local okP,info=Away.pay(s,{day="100",stars=0})
				assert(okP and info.repaired and info.stars==0 and s.nectar==10)
				assert(s.away.day=="100"and s.away.seen==true and s.away.b==0)
				assert(select(2,Away.owed(s,{today="100",lastAt=1,now=8640000}))=="AlreadyToday","repaired: closed for today only")
				assert(Away.owed(s,{today="101",lastAt=1,now=8640000+86400})==5,"tomorrow opens")
			end
			-- a bad b or seen: no find to open, the day still counts
			local s={teachMask=DONE,away={v=1,day="100",b="x",seen="y"}}
			local v=Away.read(s,"100")
			assert(not v.closed and v.repaired and v.b==0 and v.seen==true and Away.public(s,"100",1).open==nil)
		end)
		test("unknown keys survive the pay and the seen mark; a newer v is kept",function()
			local s={teachMask=DONE,nectar=0,away={v=3,day="99",b=2,seen=true,later={1}}}
			assert(Away.pay(s,{day="100",stars=2}))
			assert(s.away.v==3 and s.away.later[1]==1)
			assert(Away.markSeen(s,"100")and s.away.seen==true and s.away.later[1]==1)
		end)
		test("markSeen: only the paid day's find, once; the thing is stable per day and user",function()
			local s={teachMask=DONE,away={v=1,day="100",b=3,seen=false}}
			assert(not Away.markSeen(s,"99")and s.away.seen==false)
			assert(Away.markSeen(s,"100")and s.away.seen==true)
			assert(not Away.markSeen(s,"100"),"once")
			assert(not Away.markSeen({away={v=1,day="100",b=0,seen=false}},"100"),"nothing paid, nothing to open")
			assert(Away.thing("100",7)==Away.thing("100",7)and table.find(Away.Things,Away.thing("100",7)))
			local seen={}
			for d=100,140 do seen[Away.thing(tostring(d),7)]=true end
			local n=0;for _ in pairs(seen)do n+=1 end
			assert(n>=4,"the days vary the thing: "..n)
		end)
		test("public: nil until graduated; open while paid and not seen (any day); a tap in memory hides it",function()
			assert(Away.public({teachMask=0,away={v=1,day="100",b=2,seen=false}},"100",1)==nil)
			local s={teachMask=DONE,away={v=1,day="98",b=5,seen=false}}
			local p=Away.public(s,"100",1)
			assert(p.paid==false and p.open and p.open.day=="98"and p.open.stars==5 and Away.Things[1]~=nil,"an old find is never lost")
			assert(Away.public(s,"100",1,"98").open==nil,"tapped this session")
			assert(Away.public({teachMask=DONE},"100",1).open==nil and Away.public({teachMask=DONE},"100",1).paid==false)
		end)
		test("/away: parse and betaClear",function()
			assert(Away.parse("/away 5")==5 and Away.parse("/away 0")==0 and Away.parse("/away 24.5")==24.5)
			assert(Away.parse("/away")==nil and Away.parse("/away x")==nil and Away.parse("/away -1")==nil and Away.parse("/awayy 5")==nil)
			local s={away={v=1,day="100",b=2,seen=true,later=1}}
			assert(Away.betaClear(s)and s.away.day==nil and s.away.later==1)
			local t={away={v=1,day="100"}}
			assert(Away.betaClear(t)and t.away==nil)
			assert(not Away.betaClear({}))
		end)

		-- ── Hatching: joinLastAt, the pay at load, the farm, the lock, the tap ────────────────────────────────────────
		test("joinLastAt: the acquire keeps the lastAt it read; the renew stamps a new lastAt but never moves it",function()
			local h,db,c=fresh()
			local left=saved(db).lastAt
			assert(type(h.joinLastAt)=="number"and h.joinLastAt==left)
			c.now+=60
			assert(H.renew(h))
			assert(saved(db).lastAt==math.floor(c.now)and h.joinLastAt==left,"renew: lastAt moves, joinLastAt does not")
		end)
		test("pay at load: one write pays Stars and the find's XP; public.away opens; once a session",function()
			Onboard.inject(env({awayfinds=true}))
			local h,db,c=fresh()
			h=rejoin(h,db,c,9*HOUR)
			local writes=c.writes
			local okP,why,info=H.awayPay(h)
			assert(okP,tostring(why))
			assert(c.writes==writes+1,"one write")
			assert(info.stars==3 and info.bucket=="8-24h"and info.xp>0,"xp "..tostring(info.xp))
			assert(type(saved(db).petStats)=="table"and type(saved(db).petStats.pip)=="table"and(saved(db).petStats.pip.smarts or 0)>=info.xp,"Smarts XP on the pet out")
			assert(saved(db).nectar==103 and saved(db).away.day==today(c)and saved(db).away.b==3 and saved(db).away.seen==false)
			local p=H.public(h).away
			assert(p and p.paid and p.open and p.open.stars==3 and p.open.day==today(c))
			local again,why2=H.awayPay(h)
			assert(not again and why2=="AlreadySession"and c.writes==writes+1)
		end)
		test("once a game day: a second session later the same day pays nothing; the next day pays again",function()
			Onboard.inject(env({awayfinds=true}))
			local h,db,c=fresh()
			-- the fixture starts 2 h after the game day's start: 9 h later is still today only if the day is long enough
			h=rejoin(h,db,c,5*HOUR)
			local d1=today(c)
			assert(H.awayPay(h))
			h=rejoin(h,db,c,5*HOUR)
			if today(c)==d1 then
				local okP,why=H.awayPay(h)
				assert(not okP and why=="AlreadyToday","same day: "..tostring(why))
			end
			h=rejoin(h,db,c,26*HOUR)
			local okN,whyN,info=H.awayPay(h)
			assert(okN and info.stars==5,tostring(whyN))
			assert(saved(db).nectar==107)
		end)
		test("no rejoin farm: a rejoin after a renew or the release is ~0 h, even on a new game day",function()
			Onboard.inject(env({awayfinds=true}))
			local h,db,c=fresh()
			c.now+=45;assert(H.renew(h))
			h=rejoin(h,db,c,30)
			local okP,why=H.awayPay(h)
			assert(not okP and why=="Short","a quick rejoin: "..tostring(why))
			-- played across the game day boundary (renews every 45 s), then rejoined at once: a new day is not an absence
			local offset=require(Shared.EggCatalog).DayOffsetSeconds
			local boundary=(tonumber(today(c))+1)*86400-offset
			h=rejoin(h,db,c,(boundary-100)-c.now)
			assert(H.awayPay(h),"a long absence pays on the old day")
			local nectar=saved(db).nectar
			for _=1,4 do c.now+=45;assert(H.renew(h))end
			assert(today(c)~=Daily.dayOf(boundary-100),"crossed the day")
			assert(select(2,H.awayPay(h))=="AlreadySession","never twice in one session")
			h=rejoin(h,db,c,120)
			assert(select(2,H.awayPay(h))=="Short")
			assert(saved(db).nectar==nectar and saved(db).away.day==Daily.dayOf(boundary-100))
		end)
		test("code review 1: the pay stamps lastAt; a crash before any renew, rejoined after 05:00 UTC, pays nothing more",function()
			Onboard.inject(env({awayfinds=true}))
			local h,db,c=fresh()
			local offset=require(Shared.EggCatalog).DayOffsetSeconds
			local boundary=(tonumber(today(c))+1)*86400-offset
			h=rejoin(h,db,c,(boundary-30)-c.now)
			local d1=today(c)
			assert(H.awayPay(h))
			assert(saved(db).lastAt==math.floor(c.now),"the pay write stamps lastAt")
			local nectar=saved(db).nectar
			-- the server crashes: no renew, no release; the lease runs out and the player joins on the new day
			c.now+=Hatching_LEASE+10
			assert(today(c)~=d1,"a new game day")
			local again=load(db,c);assert(again.status=="Ready",tostring(again.status))
			local okP,why=H.awayPay(again)
			assert(not okP and why=="Short","the same absence never pays twice: "..tostring(why))
			assert(saved(db).nectar==nectar)
		end)
		test("code review 2: an ambiguous pay committed by Hatching.retry logs its Stars exactly once",function()
			Onboard.inject(env({awayfinds=true}))
			local h,db,c=fresh()
			h=rejoin(h,db,c,9*HOUR)
			-- the next write commits but its reply is lost
			local adapter=h.adapter
			local update=adapter.update
			local lose=true
			adapter.update=function(key,fn)
				local value=update(key,fn)
				if lose then lose=false;error("reply lost")end
				return value
			end
			local player={Name="r"}
			local board={player=player,nursery=h,profileReady=true,mode="Room",lastNurseryCommand=0}
			local host,run,logged=mountHost({[player]=board},true)
			run(5)
			assert(saved(db).away and saved(db).away.b==3 and h.pending~=nil,"committed, the reply lost: pending")
			assert(#logged==0,"not logged while ambiguous")
			assert(H.retry(h),"the retry resumes it")
			assert(h.pending==nil and h.state.away.b==3)
			run(10)
			assert(#logged==1 and logged[1][1]==3 and logged[1][4]=="AwayFind","logged once: "..#logged)
			run(10)
			assert(#logged==1 and saved(db).nectar==103,"never twice, paid once")
			host:destroy()
		end)
		test("two-server lock: the second server is Locked while the first holds the lease; once it loads it has nothing to pay",function()
			Onboard.inject(env({awayfinds=true}))
			local h,db,c=fresh()
			h=rejoin(h,db,c,10*HOUR)
			local other=load(db,c)
			assert(other.status=="Locked","the lease holds: "..tostring(other.status))
			assert(H.awayPay(h))
			-- the first server leaves; the second loads a moment later
			H.release(h);c.now+=5;saved(db).lease.expiresAt=0
			local second=load(db,c);assert(second.status=="Ready")
			local okP,why=H.awayPay(second)
			assert(not okP and why=="Short","the release stamped lastAt: "..tostring(why))
			-- even with an old lastAt (a crashed first server), the day is paid
			second.joinLastAt=c.now-30*HOUR
			assert(select(2,H.awayPay(second))=="AlreadyToday")
			assert(saved(db).nectar==103,"paid once")
			-- a stale first server cannot write any more
			local stale,whyS=H.awayPay(h)
			assert(not stale and saved(db).nectar==103,tostring(whyS))
		end)
		test("the tap only marks seen in memory; the lease renew writes it (no extra write, no Stars, no revision)",function()
			Onboard.inject(env({awayfinds=true}))
			local h,db,c=fresh()
			h=rejoin(h,db,c,25*HOUR)
			assert(H.awayPay(h))
			local writes,revision,nectar=c.writes,saved(db).revision,saved(db).nectar
			local day=today(c)
			assert(not H.awaySeen(h,"1"),"another day's tap is ignored")
			assert(H.awaySeen(h,day))
			assert(c.writes==writes,"memory only")
			assert(H.public(h).away.open==nil,"hidden at once")
			assert(saved(db).away.seen==false)
			c.now+=45;assert(H.renew(h))
			assert(c.writes==writes+1,"the renew's own write")
			assert(saved(db).away.seen==true and saved(db).revision==revision and saved(db).nectar==nectar)
			assert(h.awaySeen==nil,"merged")
			h=rejoin(h,db,c,60)
			assert(H.public(h).away.open==nil,"opened: gone next join")
		end)
		test("a find never opened is shown again next join (and the day after), never lost",function()
			Onboard.inject(env({awayfinds=true}))
			local h,db,c=fresh()
			h=rejoin(h,db,c,5*HOUR)
			assert(H.awayPay(h))
			local day=today(c)
			h=rejoin(h,db,c,60)
			local p=H.public(h).away
			assert(p.open and p.open.day==day and p.open.stars==2,"still there")
			-- a tap that never reached a write (a crash) is not saved: still there next join
			assert(H.awaySeen(h,day))
			local crashed=db.player_1.hatching;crashed.lease.expiresAt=0
			c.now+=60
			h=load(db,c)
			assert(H.public(h).away.open and H.public(h).away.open.day==day)
		end)
		test("public.away only while the switch is on; off: no key, and awayPay refuses inside the write (Off)",function()
			Onboard.inject(env())
			local h,db,c=fresh()
			h=rejoin(h,db,c,9*HOUR)
			assert(H.public(h).away==nil)
			local writes=c.writes
			local okP,why=H.awayPay(h)
			assert(not okP and why=="Off"and c.writes==writes and saved(db).away==nil and saved(db).nectar==100)
		end)
		test("/away <hours>: moves the join's lastAt back and clears the day; the next pay counts",function()
			Onboard.inject(env({awayfinds=true}))
			local h,db,c=fresh()
			h=rejoin(h,db,c,5*HOUR)
			assert(H.awayPay(h))
			assert(H.betaAway(h,30,{place=Places.Beta,studio=false}))
			assert(saved(db).away==nil or saved(db).away.day==nil)
			local okP,why,info=H.awayPay(h)
			assert(okP and info.stars==5,tostring(why))
			assert(not H.betaAway(h,30,{place=Places.Live,studio=true}),"never the live place")
		end)

		-- ── AwayHost ──────────────────────────────────────────────────────────────────────────────────────────────────
		test("AwayHost: pays once at load after the quiet window, logs the AwayFind source; never mid-round; off writes nothing",function()
			Onboard.inject(env({awayfinds=true}))
			local h,db,c=fresh()
			h=rejoin(h,db,c,9*HOUR)
			local player={Name="p"}
			local board={player=player,nursery=h,profileReady=true,mode="Board",round={over=false},lastNurseryCommand=0}
			local host,run,logged=mountHost({[player]=board},true)
			run(5)
			assert(saved(db).away==nil,"mid-round: waits")
			board.mode="Room"
			run(5)
			assert(saved(db).away and saved(db).away.b==3 and saved(db).nectar==103,"paid")
			assert(#logged==1 and logged[1][1]==3 and logged[1][2]==103 and logged[1][3]=="TimedReward"and logged[1][4]=="AwayFind")
			run(10)
			assert(#logged==1 and saved(db).nectar==103,"once")
			host:destroy()
			-- off: nothing
			local h2,db2,c2=fresh()
			h2=rejoin(h2,db2,c2,9*HOUR)
			local p2={Name="q"}
			local host2,run2=mountHost({[p2]={player=p2,nursery=h2,profileReady=true,mode="Room",lastNurseryCommand=0}},false)
			run2(10)
			assert(db2.player_1.hatching.away==nil and db2.player_1.hatching.nectar==100)
			host2:destroy()
		end)
		test("AwayHost.waiting and Return field 2: find after the nest's, before the stamp; off: never",function()
			local now=START
			local s={teachMask=DONE,dailyClaimDay="0"}
			assert(Host.waiting(s,now-5*HOUR,now,true)==true)
			assert(Host.waiting(s,now-5*HOUR,now,false)==false)
			assert(Host.waiting(s,now-HOUR,now,true)==false)
			assert(Host.waiting({teachMask=DONE,away={v=1,day="1",b=2,seen=false}},now-HOUR,now,true)==true,"an unopened find waits")
			local deps={dayOf=Daily.dayOf,nestReady=function()return false end}
			local _,_,f=Return.event({lastAt=now-5*HOUR,dailyClaimDay="0"},now,deps)
			assert(f[2]=="stamp")
			deps.awayFind=true
			local _,_,g=Return.event({lastAt=now-5*HOUR,dailyClaimDay="0"},now,deps)
			assert(g[2]=="find")
			deps.nestReady=function()return true end
			local _,_,e=Return.event({lastAt=now-5*HOUR,nest={},dailyClaimDay="0"},now,deps)
			assert(e[2]=="egg","the nest first")
		end)
	end)
	Onboard.inject(nil)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
