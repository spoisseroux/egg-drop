-- Retention slice 8, pings (artifacts/handoff-2026-12/PLAN-RETENTION.md row 8; Fable's brief FABLE-BRIEFS-RETENTION 3),
-- the server half:
--   Switch     Onboard `pings`: appended, its attribute and key, an explicit `=false` default and NOT in BetaDefaults
--              (off on live, the beta and Studio); Pings.sendable also needs this place's two strings (none yet). Off: no
--              public.ping (the client never asks Roblox), no plan, no queue write, no OrderedDataStore opened, the
--              client's reports ignored, the join opens nothing for a save that never queued
--   Pings      the value (due minute * 10 + kind), the key, the due time (the egg's readyAt, never sooner than MinAway
--              after the leave, moved out of 21:00-08:00 local and past 20:30 so a 30 min late send is still not night),
--              the offset (minutes, 15 min steps: +5:30, -3:30, +5:45, code review 3) from DateTime parts, the launch data
--              whitelist
--   PingState  the read fails closed (no ask, not opted in; a bad week blocks the queue), unknown keys kept; the ask
--              rules (twice per save, 3 game days apart, never after the second No, never once opted in); the opt-in
--              only after an ask; the plan (opted in, an offset, an egg growing, not paused) and the caps: one a UTC day,
--              three a UTC week; the refund of an entry the join found unsent; the 3-unanswered stop is structural
--   Hatching   public.ping only while sendable; pingMark and pingQueue are one write each
--   PingHost   the join's launch label and delete (only for a save that queued lately; the old value refunds); the
--              client's reports (yes / no; zone in minutes only after a yes; no opt-in report, code review 2; capped);
--              the PolicyService age gate (code review 5: once a session, fail closed);
--              the leave: one plan a session, before the release; the entry written after the release only, never at
--              shutdown, under the Set budget reserve; /ping due and /ping ask
-- Offline: DASH_SPECS="PingServer" python scripts/run_dash_server_specs.py
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Onboard=require(Shared.Onboard)
	local Pings=require(Shared.Pings)
	local Teach=require(Shared.TeachMarks)
	local Daily=require(Shared.DailyContracts)
	local H=require(server.HatchProgress)
	local State=require(server.PingState)
	local Host=require(server.PingHost)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local IDS={ids={pal="pal-id",egg="egg-id"}}
	local ON={flags={OnboardingV3=true},studio=true}
	local function env(extra)local e=copy(ON);for k,v in pairs(extra or {})do e[k]=v end;return e end
	local HOUR,DAY=3600,86400
	-- 2026-12-16 12:00 UTC (a Wednesday)
	local NOON=1797422400
	assert(os.date("!%H:%M",NOON)=="12:00"and os.date("!%w",NOON)=="3","the fixture's noon")
	local function minute(t)return math.ceil(t/60)end
	local function clock(m,off)return Pings.localClock(m,off)end

	local ok,problem=pcall(function()
		-- ── The switch ───────────────────────────────────────────────────────────────────────────────────────────────
		test("pings is appended to Onboard: its attribute and key, an explicit false default, not on in the beta or Studio",function()
			local f=Onboard.Features
			assert(table.find(f,"pings"),"listed")
			assert(Onboard.Attributes.pings=="Onboard_pings"and Onboard.Keys.pings=="onboard_pings")
			assert(Onboard.Defaults.pings==false,"explicit =false default")
			assert(Onboard.BetaDefaults==nil or Onboard.BetaDefaults.pings==nil,"not on in the beta place by default")
			Onboard.inject(env())
			assert(Onboard.on("pings")==false,"off in Studio with no key")
			Onboard.inject(env({pings=true}))
			assert(Onboard.on("pings")==true,"on only when set")
			Onboard.inject(nil)
		end)
		test("sendable needs the switch AND both strings; this repository has no strings for any place yet",function()
			Pings.inject(nil)
			for _,place in ipairs({96451847774961,107705084891479,0})do
				assert(Pings.idsReady(place)==false,"no strings for "..tostring(place))
				assert(Pings.sendable(true,place)==false,"no strings: never sendable")
			end
			Pings.inject(IDS)
			assert(Pings.sendable(true)==true and Pings.sendable(false)==false)
			Pings.inject({ids={pal="x"}})
			assert(Pings.sendable(true)==false,"one string missing: off")
			Pings.inject(nil)
		end)

		-- ── Pings: the value, the key, the launch whitelist ──────────────────────────────────────────────────────────
		test("the value is due minute * 10 + kind and decodes back; junk decodes to nil",function()
			local m=minute(NOON)
			assert(Pings.encode(m,2)==m*10+2)
			local d,k=Pings.decode(m*10+1)
			assert(d==m and k==1)
			assert(Pings.decode(m*10)==nil and Pings.decode(m*10+9)==nil and Pings.decode(-1)==nil and Pings.decode("x")==nil)
			assert(Pings.key(123)=="u_123"and Pings.key(0)==nil and Pings.key(-5)==nil and Pings.key(1.5)==nil)
			assert(Pings.userOf("u_77")==77 and Pings.userOf("x_77")==nil)
		end)
		test("launch data: only {\"k\":\"nest\"} and {\"k\":\"treat\"} come through; anything else is nil",function()
			assert(Pings.launchData("pal")=='{"k":"nest"}'and Pings.launchData("egg")=='{"k":"nest"}'and Pings.launchData("treat")=='{"k":"treat"}')
			assert(Pings.parseLaunch('{"k":"nest"}')=="nest")
			assert(Pings.parseLaunch('{"k":"treat"}')=="treat")
			for _,s in ipairs({'{"k":"shop"}','{"k":1}','{"inviter":5}','not json','',string.rep("a",300),'{"k":"nest","x":"'..string.rep("y",250)..'"}'})do
				assert(Pings.parseLaunch(s)==nil,"refused: "..s:sub(1,30))
			end
			assert(Pings.parseLaunch(nil)==nil and Pings.parseLaunch(5)==nil)
		end)

		-- ── Due time and quiet hours ─────────────────────────────────────────────────────────────────────────────────
		test("due: the egg's readyAt, never sooner than MinAway after the leave",function()
			local m=Pings.due(NOON+5*HOUR,NOON,0)
			assert(m==minute(NOON+5*HOUR)and clock(m,0)=="17:00")
			local soon=Pings.due(NOON-HOUR,NOON,0) -- already ready at leave
			assert(soon==minute(NOON+Pings.MinAway),"an hour after the leave: "..clock(soon,0))
			assert(Pings.due(NOON,NOON,nil)==nil and Pings.due(NOON,NOON,20)==nil and Pings.due(NOON,NOON,900)==nil,"no or bad offset: no due")
		end)
		test("quiet hours: nothing from 21:00 to 08:00 local, and nothing after 20:30 (a 30 min late send stays out of the night)",function()
			for _,case in ipairs({
				{ready=NOON+8*HOUR+30*60,off=0,want="20:30"},          -- 20:30 itself is the last minute
				{ready=NOON+8*HOUR+31*60,off=0,want="08:00"},          -- 20:31 -> next day 08:00
				{ready=NOON+10*HOUR,off=0,want="08:00"},               -- 22:00 -> next day 08:00
				{ready=NOON+14*HOUR,off=0,want="08:00"},               -- 02:00 next day -> 08:00 that day
				{ready=NOON+6*HOUR,off=-300,want="13:00"},             -- 18:00 UTC is 13:00 at UTC-5
				{ready=NOON+2*HOUR,off=540,want="08:00"},              -- 14:00 UTC is 23:00 at UTC+9 -> 08:00 next local day
				-- code review 3: half and quarter hour zones
				{ready=NOON+2*HOUR,off=330,want="19:30"},              -- 14:00 UTC is 19:30 at +5:30
				{ready=NOON+3*HOUR,off=330,want="20:30"},              -- 15:00 UTC is 20:30 at +5:30
				{ready=NOON+3*HOUR+15*60,off=330,want="08:00"},        -- 20:45 at +5:30 -> 08:00 there, never 08:30 or 07:30
				{ready=NOON+HOUR+45*60,off=345,want="19:30"},          -- 13:45 UTC is 19:30 at +5:45
				{ready=NOON+3*HOUR,off=345,want="08:00"},              -- 20:45 at +5:45 -> 08:00
				{ready=NOON-2*HOUR+3600*14,off=-210,want="20:30"},     -- 00:00 UTC is 20:30 at -3:30
				{ready=NOON+HOUR*14+15*60,off=-210,want="08:00"},      -- 02:15 UTC is 22:45 at -3:30 -> 08:00 there
				{ready=NOON+HOUR*15+29*60,off=-210,want="08:00"},      -- 03:29 UTC is 23:59 at -3:30 -> 08:00 there
			})do
				local m=Pings.due(case.ready,NOON,case.off)
				local got=clock(m,case.off)
				assert(got==case.want,"off "..case.off.." due "..got.." want "..case.want)
				local localMinute=(m+case.off)%1440
				assert(localMinute>=Pings.QuietTo*60 and localMinute<=Pings.LastMinute,"inside 08:00-20:30 local")
				assert(m>=minute(case.ready),"never before ready")
			end
			-- every valid offset (15 min steps) and every half hour of the day: the due and the latest send (30 min late)
			-- both land between 08:00 and 21:00 local, never before ready, within a day
			for off=Pings.OffsetMin,Pings.OffsetMax,Pings.OffsetStep do
				for h=0,95 do
					local ready=NOON+h*900
					local m=Pings.due(ready,NOON,off)
					local lm=(m+off)%1440
					local late=(m+Pings.LateMinutes+off)%1440
					assert(lm>=480 and lm<=1230 and late>=480 and late<=Pings.QuietFrom*60,"off "..off.." h "..h)
					assert(m>=minute(ready)and m-minute(math.max(ready,NOON+Pings.MinAway))<1440,"off "..off.." h "..h)
				end
			end
		end)
		test("the local offset: minutes from DateTime parts, in 15 min steps, across midnight both ways",function()
			local function parts(y,mo,d,h,mi)return{Year=y,Month=mo,Day=d,Hour=h,Minute=mi}end
			assert(Pings.offset(parts(2026,12,16,7,0),parts(2026,12,16,12,0))==-300)
			assert(Pings.offset(parts(2026,12,17,1,0),parts(2026,12,16,16,0))==540)
			assert(Pings.offset(parts(2026,12,16,23,0),parts(2026,12,17,1,0))==-120)
			assert(Pings.offset(parts(2026,12,16,17,30),parts(2026,12,16,12,0))==330,"+5:30")
			assert(Pings.offset(parts(2026,12,16,17,45),parts(2026,12,16,12,0))==345,"+5:45")
			assert(Pings.offset(parts(2026,12,16,20,30),parts(2026,12,17,0,0))==-210,"-3:30 across midnight")
			assert(Pings.offset(parts(2026,12,16,17,31),parts(2026,12,16,12,0))==330,"a read a minute apart rounds")
			assert(Pings.offset(nil,parts(2026,12,16,12,0))==nil)
			assert(Pings.offset(parts(2026,12,20,12,0),parts(2026,12,16,12,0))==nil,"out of range")
			assert(Pings.validOffset(345)and Pings.validOffset(-720)and Pings.validOffset(840))
			assert(not Pings.validOffset(10)and not Pings.validOffset(855)and not Pings.validOffset(-735)and not Pings.validOffset(5.5))
		end)

		-- ── PingState: the read, the ask rules, the opt-in ───────────────────────────────────────────────────────────
		test("the read fails closed: no field asks; a malformed field or key never asks and is never opted in",function()
			local today=Daily.dayOf(NOON)
			assert(State.public({},today).ask==true,"no field: may be asked")
			for _,bad in ipairs({"junk",5,true,{asks="x"},{asks={n=-1}},{asks={n=1.5}},{no="2"},{yes="yes",asks={n=1}},{asks={n=1,d={}}}})do
				local view=State.read({ping=bad})
				assert(view.closed and not view.yes,"closed")
				assert(State.public({ping=bad},today).ask==false,"never asked")
			end
			assert(State.read({ping={yes=true,no="x"}}).yes==false,"a yes in a malformed field: no")
			assert(State.read({ping={yes=true,week="x"}}).weekBad,"a bad week is remembered")
			local s={ping={yes=true,week="x",asks={n=1,d=today}}}
			assert(select(2,State.plan(s,{now=NOON,offset=0,sendable=true,policy=true,nest={readyAt=NOON+HOUR}}))=="Closed","a bad week blocks the queue")
		end)
		test("the ask: twice per save at most, three game days apart, never after the second No; a No clears a yes",function()
			local d0=tonumber(Daily.dayOf(NOON))
			local s={}
			assert(State.mark(s,"no",tostring(d0)))
			assert(s.ping.asks.n==1 and s.ping.no==1)
			local again,why=State.mark(s,"yes",tostring(d0+2))
			assert(not again and why=="TooSoon")
			assert(State.public(s,tostring(d0+2)).ask==false and State.public(s,tostring(d0+3)).ask==true)
			assert(State.mark(s,"no",tostring(d0+3)))
			assert(State.public(s,tostring(d0+30)).ask==false,"after the second No")
			local _,r=State.mark(s,"yes",tostring(d0+30));assert(r=="Asked"or r=="No")
			-- code review 2: Roblox's opt-in is never recorded; "yes" is what the queue needs, a later "no" clears it
			local o={}
			assert(State.mark(o,"yes",tostring(d0)))
			assert(o.ping.yes==true and o.ping.optin==nil and State.public(o,tostring(d0)).on==true)
			assert(State.mark(o,"no",tostring(d0+3)))
			assert(o.ping.yes==nil and State.public(o,tostring(d0+3)).on==false)
			local n,w=State.mark({},"optin",tostring(d0))
			assert(not n and w=="InvalidPing","no optin mark at all")
			-- two Yes then no more
			local y={}
			assert(State.mark(y,"yes",tostring(d0)))
			assert(State.mark(y,"yes",tostring(d0+3)))
			assert(State.public(y,tostring(d0+9)).ask==false,"twice at most")
		end)
		test("unknown keys in ping are kept on every write",function()
			local d0=Daily.dayOf(NOON)
			local s={ping={later="keep",asks={n=0}}}
			assert(State.mark(s,"yes",d0))
			assert(State.queue(s,{due=minute(NOON+HOUR)},nil))
			assert(s.ping.later=="keep"and s.ping.v==1)
		end)

		-- ── The plan and the caps ────────────────────────────────────────────────────────────────────────────────────
		local function optedIn()return{ping={v=1,asks={n=1,d=Daily.dayOf(NOON)},no=0,yes=true}}end
		local function plan(s,t,readyAt,extra)
			local c={now=t,offset=0,sendable=true,policy=true,nest={readyAt=readyAt or t+2*HOUR,gift={kind="stars"}}}
			for k,v in pairs(extra or {})do c[k]=v end
			return State.plan(s,c)
		end
		test("the plan needs the switch, the opt-in, an offset, an egg and a clock running; pal or egg by the gift",function()
			local s=optedIn()
			assert(select(2,State.plan(s,{now=NOON,offset=0,sendable=false,nest={readyAt=NOON}}))=="Off")
			assert(select(2,plan({},NOON))=="NotOptedIn")
			assert(select(2,plan(s,NOON,nil,{offset=false}))=="NoOffset")
			assert(select(2,State.plan(s,{now=NOON,offset=0,sendable=true,policy=true,nest=false}))=="NoEgg")
			assert(select(2,State.plan(s,{now=NOON,offset=0,sendable=true,policy=true,nest={readyAt=NOON,paused=true}}))=="Paused")
			-- code review 5: the age gate fails closed (not checked, an error, a no)
			assert(select(2,State.plan(s,{now=NOON,offset=0,sendable=true,nest={readyAt=NOON+HOUR}}))=="Policy","not checked")
			assert(select(2,plan(s,NOON,nil,{policy=false}))=="Policy")
			local p=plan(s,NOON)
			assert(p and p.kind==Pings.Kinds.egg and p.value==p.due*10+2)
			local pal=State.plan(s,{now=NOON,offset=0,sendable=true,policy=true,nest={readyAt=NOON+HOUR,gift={kind="pet"}}})
			assert(pal.kind==Pings.Kinds.pal)
		end)
		test("the daily cap: one queued a UTC day; the weekly cap: three a UTC week; a new week starts again",function()
			local s=optedIn()
			local p=plan(s,NOON);assert(State.queue(s,p))
			assert(s.ping.week.n==1 and s.ping.week.q==p.due)
			assert(select(2,plan(s,NOON+HOUR))=="Today","one a day")
			local ok,why=State.queue(s,p);assert(not ok and why=="Today")
			-- Thursday and Friday, then Saturday is capped (Mon-Sun weeks)
			assert(State.queue(s,plan(s,NOON+DAY)))
			assert(State.queue(s,plan(s,NOON+2*DAY)))
			assert(s.ping.week.n==3)
			assert(select(2,plan(s,NOON+3*DAY))=="Week","three a week")
			assert(select(2,plan(s,NOON+4*DAY))=="Week","Sunday too")
			local mon=plan(s,NOON+5*DAY)
			assert(mon,"Monday: a new week")
			assert(State.queue(s,mon)and s.ping.week.n==1)
		end)
		test("an entry the join found still queued (never sent) hands its caps back at the next queue write",function()
			local s=optedIn()
			local p=plan(s,NOON);assert(State.queue(s,p))
			local refund=State.refundOf(p.value)
			assert(refund and refund.day==p.day and refund.week==p.week)
			assert(select(2,plan(s,NOON+HOUR))=="Today")
			local again=plan(s,NOON+HOUR,nil,{refund=refund})
			assert(again,"refunded: the day is free again")
			assert(State.queue(s,again,refund))
			assert(s.ping.week.n==1,"the week counted once")
			assert(State.refundOf("junk")==nil and State.refundOf(5)==nil)
		end)
		test("3 unanswered pings never happen: an entry is written only at leave, one per key, and the join deletes it",function()
			-- structural: one key per user (a second write replaces the first), a plan once a session, the join's delete;
			-- so between two joins at most one ping is ever waiting, and none is ever added without a join first
			local host=Host.new({sendable=function()return true end,store=function()return Host.memoryStore()end,budget=function()return 100 end,
				nursery=function()return H end,now=function()return NOON end,clock=os.clock,warn=function()end,spawn=function(f)f()end,wait=function()end,
				joinData=function()return nil end,setAttribute=function()end})
			local board={player={UserId=9},nursery={status="Ready",state=optedIn()},closing=false,pingOffset=0}
			board.nursery.state.nest=nil
			local first=host:leavePlan(board)
			local second,why=host:leavePlan(board)
			assert(second==false and why=="planned","one plan a session")
			assert(Pings.Unanswered==3 and Pings.DailyCap==1)
			assert(first==false,"no egg: no plan")
		end)

		-- ── Hatching: public.ping, pingMark, pingQueue ───────────────────────────────────────────────────────────────
		local function adapterFor(db,c)
			return {now=function()return c.now end,guid=function()c.serial+=1;return "ping"..c.serial end,random=function()return .5 end,wait=function()end,
				update=function(key,transform)c.writes+=1;local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		end
		local function fresh()
			local db,c={},{now=NOON,serial=0,writes=0}
			local h=H.load(1,{},adapterFor(db,c));h.restricted=false
			assert(h.status=="Ready")
			assert(H.grantStarter(h,false,false))
			assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
			return h,db,c
		end
		test("public.ping only while the switch is on AND the place has strings",function()
			local h=fresh()
			Onboard.inject(env({pings=true}));Pings.inject(nil)
			assert(H.public(h).ping==nil,"on but no strings: no key")
			Onboard.inject(env());Pings.inject(IDS)
			assert(H.public(h).ping==nil,"strings but off: no key")
			Onboard.inject(env({pings=true}))
			local p=H.public(h).ping
			assert(p and p.ask==true and p.on==false)
			Onboard.inject(nil);Pings.inject(nil)
		end)
		test("pingMark and pingQueue are one write each and keep the rest of the save",function()
			local h,db,c=fresh()
			local before=c.writes
			assert(H.pingMark(h,"yes",true))
			assert(c.writes==before+1,"one write")
			assert(db.player_1.hatching.ping.yes==true and db.player_1.hatching.ping.optin==nil,"a yes, never an opt-in")
			assert(not H.pingMark(h,"optin",true),"no optin mark (code review 2)")
			local off,why=H.pingMark(h,"no",false)
			assert(not off and why=="Off","off: refused")
			local p=State.plan(h.state,{now=NOON,offset=0,sendable=true,policy=true,nest={readyAt=NOON+3*HOUR}})
			local w=c.writes
			assert(H.pingQueue(h,p,nil))
			assert(c.writes==w+1 and db.player_1.hatching.ping.week.q==p.due)
			local bad=H.pingMark(h,"other",true)
			assert(not bad)
		end)

		-- ── PingHost ─────────────────────────────────────────────────────────────────────────────────────────────────
		local function rig(over)
			local r={store=Host.memoryStore(),opened=0,attrs={},warned={},budget=100,on=true,now=NOON,spawned={},policyCalls=0,
				policyInfo={AreAdsAllowed=true,IsPhotoToAvatarAllowed=true}}
			r.deps={sendable=function()return r.on end,store=function()r.opened+=1;return r.store end,budget=function()return r.budget end,
				nursery=function()return H end,now=function()return r.now end,clock=function()return 42 end,warn=function(t)table.insert(r.warned,t)end,
				spawn=function(f)f()end,wait=function()end,joinData=function()return r.join end,
				setAttribute=function(_,name,value)r.attrs[name]=value end,
				policy=function()r.policyCalls+=1;if r.policyError then error("policy down")end;return r.policyInfo end}
			for k,v in pairs(over or {})do r.deps[k]=v end
			r.host=Host.new(r.deps):bind({publish=function()r.published=(r.published or 0)+1 end,canProgress=function()return true end})
			return r
		end
		local function boardOf(h)return{player={UserId=1},nursery=h,closing=false}end
		test("switch off: reports ignored, no plan, no write, no OrderedDataStore opened (live and the beta today)",function()
			local r=rig();r.on=false
			local h=fresh();local board=boardOf(h)
			assert(r.host:clientEvent(board,{k="yes"})=="off")
			assert(r.host:clientEvent(board,{k="zone",off=0})=="off")
			local p,why=r.host:leavePlan(board)
			assert(p==false and why=="off")
			assert(r.host:leave(1,true,0,p)=="none")
			r.host:join(boardOf(h))
			assert(r.opened==0 and r.host.writes==0 and r.host.removes==0,"no store opened")
			assert(r.policyCalls==0,"PolicyService never asked while off")
			assert(h.state.ping==nil,"nothing written to the save")
		end)
		test("the ask's reports: yes and no count, zone (minutes) only after a yes, no optin report; capped",function()
			local r=rig()
			local h=fresh();local board=boardOf(h)
			assert(r.host:clientEvent(board,{k="zone",off=0})=="refused","no yes yet")
			assert(r.host:clientEvent(board,{k="accepted",off=0})=="bad","code review 2: no accepted report")
			assert(r.host:clientEvent(board,{k="yes"})=="yes")
			assert(h.state.ping.asks.n==1 and h.state.ping.yes==true and h.state.ping.optin==nil)
			assert(r.host:clientEvent(board,{k="zone",off=330})=="zone"and board.pingOffset==330,"+5:30")
			assert(r.host:clientEvent(board,{k="zone",off=-210})=="zone"and board.pingOffset==-210,"-3:30")
			assert(r.host:clientEvent(board,{k="zone",off=345})=="capped","each kind capped a session")
			assert(r.host:clientEvent(board,{k="what"})=="bad"and r.host:clientEvent(board,"x")=="bad")
			local rb=rig();local hb=fresh();local bb=boardOf(hb)
			rb.host:clientEvent(bb,{k="yes"})
			assert(rb.host:clientEvent(bb,{k="zone",off=20})=="bad"and rb.host:clientEvent(bb,{k="zone",off=855})=="bad","not a 15 min step, out of range")
			assert(r.published and r.published>=1,"each write publishes")
			assert(r.opened==0,"no store opened by the ask")
			-- a "no" this session: the zone is refused even though an older yes is saved
			local r2=rig();local h2=fresh();local b2=boardOf(h2)
			h2.state.ping={v=1,asks={n=1,d="1"},no=0,yes=true}
			assert(r2.host:clientEvent(b2,{k="zone",off=0})=="zone","a saved yes takes the zone")
			local b3=boardOf(h2)
			assert(r2.host:clientEvent(b3,{k="no"})=="no")
			assert(r2.host:clientEvent(b3,{k="zone",off=0})=="refused")
		end)
		test("the age gate (code review 5): PolicyService once a session; anything but a clear allow queues nothing",function()
			local cases={
				{info={AreAdsAllowed=true,IsPhotoToAvatarAllowed=true},want=true},
				{info={AreAdsAllowed=true},want=true},                              -- the age key missing: ads decide
				{info={AreAdsAllowed=false,IsPhotoToAvatarAllowed=true},want=false}, -- under 13: no immersive ads
				{info={AreAdsAllowed=true,IsPhotoToAvatarAllowed=false},want=false}, -- under 13 (or region)
				{info={},want=false},{info="x",want=false},
			}
			for i,case in ipairs(cases)do
				assert(Pings.policyAllows(case.info)==case.want,"case "..i)
			end
			for _,mode in ipairs({"under13","error","allowed"})do
				local r=rig()
				if mode=="under13"then r.policyInfo={AreAdsAllowed=false}end
				if mode=="error"then r.policyError=true end
				local h=fresh();local board=boardOf(h)
				r.host:join(board)
				r.host:clientEvent(board,{k="yes"})
				r.host:clientEvent(board,{k="zone",off=0})
				assert(r.policyCalls==1,"asked once a session")
				h.state.nest={at=NOON-HOUR,n=1,tucked=true}
				local plan,why=r.host:leavePlan(board)
				if mode=="allowed"then assert(type(plan)=="table","allowed: queued")
				else
					assert(plan==false and why=="Policy",mode..": nothing queued ("..tostring(why)..")")
					assert(h.state.ping.week==nil or(h.state.ping.week.n==0 and h.state.ping.week.q==nil),"no cap counted")
				end
			end
			-- not checked yet (the spawned check still running): no queue
			local r=rig();r.deps.spawn=function()end
			local h=fresh();local board=boardOf(h)
			r.host:clientEvent(board,{k="yes"})
			h.state.ping={v=1,asks={n=1,d="1"},no=0,yes=true}
			board.pingOffset=0
			h.state.nest={at=NOON-HOUR,n=1,tucked=true}
			assert(select(2,r.host:leavePlan(board))=="Policy")
		end)
		local function readyToLeave(r)
			local h=fresh();local board=boardOf(h)
			r.host:join(board)
			r.host:clientEvent(board,{k="yes"})
			r.host:clientEvent(board,{k="zone",off=0})
			h.state.nest={at=NOON-HOUR,n=1,tucked=true}
			return h,board
		end
		test("the leave: the plan counted before the release, the entry written after it (u_<id> = due * 10 + kind)",function()
			local r=rig()
			local h,board=readyToLeave(r)
			local plan=r.host:leavePlan(board)
			assert(type(plan)=="table","a plan: "..tostring(select(2,r.host:leavePlan(board))))
			assert(h.state.ping.week.q==plan.due and h.state.ping.week.n==1,"counted in the save")
			assert(r.opened==0,"nothing opened before the release")
			assert(r.host:leave(1,false,0,plan)=="notReleased","only after a release")
			assert(r.host:leave(1,true,0,plan)=="written")
			assert(r.store.data.u_1==plan.value and plan.value%10==Pings.Kinds.egg)
			assert(plan.due==minute(NOON-HOUR+8*HOUR),"due when the egg is ready (8 h after it landed)")
		end)
		test("the leave write: skipped at shutdown and under the budget reserve (+1 per pending release)",function()
			local r=rig()
			local h,board=readyToLeave(r)
			local plan=r.host:leavePlan(board)
			r.budget=Host.Reserve+2
			assert(r.host:leave(1,true,3,plan)=="budget")
			assert(r.host:leave(1,true,2,plan)=="written")
			r.host:shutdown()
			assert(r.host:leave(1,true,0,plan)=="shutdown")
			local again=rig();again.host:shutdown()
			local _,b2=readyToLeave(again)
			assert(select(2,again.host:leavePlan(b2))=="shutdown")
			assert(Host.reserve(-1)==Host.Reserve and Host.reserve(0/0)==Host.Reserve)
		end)
		test("the join: the launch label (whitelisted) and the delete only for a save that queued lately; its old value refunds",function()
			local r=rig()
			local h,board=readyToLeave(r)
			local plan=r.host:leavePlan(board)
			r.host:leave(1,true,0,plan)
			-- rejoin before the ping went out
			r.join={LaunchData='{"k":"nest"}'}
			local b2=boardOf(h)
			assert(r.host:join(b2)=="nest"and b2.pingLaunch=="nest"and r.attrs.PingLaunch=="nest")
			assert(r.store.data.u_1==nil and r.host.removes==1,"deleted at join")
			assert(h.pingRefund and h.pingRefund.day==plan.day,"never went out: refunded")
			-- a join long after the due: nothing opened
			local opened=r.opened
			r.now=NOON+5*DAY;r.join={LaunchData='{"k":"shop"}'}
			local b3=boardOf(h)
			assert(r.host:join(b3)==nil and b3.pingLaunch==nil,"not whitelisted")
			assert(r.opened==opened,"no delete for a ping long gone")
			-- a save that never queued: never opens the store
			local fresh2=rig();fresh2.join=nil
			fresh2.host:join(boardOf(fresh()))
			assert(fresh2.opened==0)
		end)
		test("/ping due names the entry and what blocks it; /ping ask sets the preview attribute; the parse",function()
			assert(State.parse("/ping due")=="due"and State.parse(" /PING ask ")=="ask")
			assert(State.parse("/ping")==nil and State.parse("/ping now")==nil and State.parse("ping due")==nil)
			local r=rig()
			local h=fresh();local board=boardOf(h)
			h.state.nest={at=NOON-HOUR,n=1,tucked=true}
			Onboard.inject(env());Pings.inject(nil)
			local line=r.host:due(board)
			assert(line:find("u_1",1,true)and line:find("pings off",1,true)and line:find("no notification strings",1,true)
				and line:find("no yes on the card",1,true)and line:find("PolicyService not checked",1,true)and line:find("UTC assumed",1,true),line)
			board.pingOffset=330
			assert(r.host:due(board):find("at UTC+5:30",1,true),"a half hour zone in the line")
			assert(line:find('{"k":"nest"}',1,true),"the launch data")
			assert(h.state.ping==nil,"nothing written")
			assert(r.host:preview(board):find("preview",1,true)and r.attrs.PingAskPreview==42)
			Onboard.inject(nil)
		end)
	end)
	Onboard.inject(nil);Pings.inject(nil)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
