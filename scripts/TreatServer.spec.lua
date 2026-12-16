-- Retention slice 11 v1, treats (artifacts/handoff-2026-12/PLAN-RETENTION.md row "11 v1 Treats", which wins; Fable's
-- brief FABLE-BRIEFS-RETENTION 8):
--   Switch        Alive `treats`: appended last with AliveTreats; an explicit `=false` default (live with no key is off),
--                 on in the beta place and Studio (Alive.BetaDefaults); a key or override decides
--   Friend only   TreatHost refuses a stranger (TogetherHost's cache, asked when unanswered), a young account, a far pal,
--                 a stale target, your own pal; nothing is written
--   Allowance     3 a day, 1 per friend a day; +1 Bond XP on the sender's pal; never Stars to the sender
--   Receiver      +2 Stars and Heart XP on the treated pal, 5 paid a day; a sixth arrives unpaid; Stars logged as the
--                 economy source Treat; one event name, Treat
--   Retry         the credit is keyed treat:<sender>:<day>: an ambiguous write pays once; the same sender again is refused
--   Mid-send      the receiver leaving between the writes: the allowance stays spent, nothing credited ("Missed"); the
--                 next tap the same day completes the credit once
--   Rollover      a new game day drops yesterday's ids and opens again
--   Today only    the saved user ids are today's; a new day's write replaces them
--   Fail closed   a malformed field reads closed (no send, no pay), is repaired by the next write, tomorrow opens; a day
--                 one ahead is left alone; unknown keys kept
--   Thanks        one sticker of three per treat, to the receiver only, both screens; nothing saved
--   Owner         /treat and /treat reset parse; TestReply knows the word; betaTreats refuses the live place
--   Client        TreatClient's reply lines and offer rule; the copy within Fable's caps
-- Offline: DASH_SPECS="TreatServer" python scripts/run_dash_server_specs.py
return function(server,offline)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Alive=require(Shared.Alive)
	local Flags=require(Shared.FeatureFlags)
	local Places=require(Shared.Places)
	local Daily=require(Shared.DailyContracts)
	local UICopy=require(Shared.UICopy)
	local Pets=require(Shared.PetCatalog)
	local H=require(server.HatchProgress)
	local T=require(server.TreatState)
	local Host=require(server.TreatHost)
	local Friends=require(server.TogetherHost)
	local Reply=require(server.TestReply)
	local Client=offline.new.require(offline.new.client.TreatClient)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local START=1795410000+7200
	local DAY=86400
	local PET=Pets[1].id

	-- A world of saves sharing one store and one clock. c.fail[userId] = "before" | "after" (the next write errors).
	local function world()
		local db,c={}, {now=START,serial=0,fail={}}
		local handles={}
		local function adapter(userId)
			return {now=function()return c.now end,guid=function()c.serial+=1;return "tr"..c.serial end,random=function()return .1 end,
				wait=function()end,update=function(key,transform)
					local f=c.fail[userId]
					if f=="before"then c.fail[userId]=nil;error("store down")end
					local value=transform(copy(db[key]))
					if value then db[key]=copy(value)end
					if f=="after"then c.fail[userId]=nil;error("ambiguous: committed")end
					return copy(value)
				end}
		end
		function c.load(userId)
			local h=H.load(userId,{rank=1},adapter(userId));assert(h.status=="Ready","load "..tostring(h.status))
			h.statPetOf=function()return PET end
			handles[userId]=h
			return h
		end
		function c.save(userId)return db["player_"..userId].hatching end
		function c.reload(userId)
			H.release(handles[userId])
			c.save(userId).lease.expiresAt=0
			return c.load(userId)
		end
		return c,db,handles
	end
	local function today(c)return Daily.dayOf(c.now)end

	-- A server of players for TreatHost: ids -> player, board, garden actor (all pals 2 studs apart, friends by `friends`).
	local function server_(ids,opts)
		opts=opts or {}
		local c,db,handles=world()
		local players,boards,byId,list={}, {}, {}, {}
		local garden={actors={},inputs={}}
		function garden:position(actor)return actor.at end
		for i,id in ipairs(ids)do
			local p={UserId=id,Name="P"..id,DisplayName="P"..id,AccountAge=opts.age and opts.age[id]or 30,Parent=true}
			players[id]=p;byId[id]=p;table.insert(list,p)
			boards[p]={player=p,nursery=c.load(id),profile={companionId=PET},closing=false}
			garden.actors[id]={petId=PET,characterId=1,petGeneration=0,at=Vector3.new(i*2,0,0)}
			garden.inputs[id]={alive=true,owned=true,petId=PET,characterId=1,petGeneration=0}
		end
		local friendly=opts.friends or function()return true end
		local s={c=c,db=db,players=players,boards=boards,garden=garden,fired={},events={},sources={},on=true,clock=0,checks=0}
		s.friends=Friends.new({players=function()return list end,spawn=function(fn)fn()end,
			check=function(player,otherId)s.checks+=1;return friendly(player.UserId,otherId)end})
		s.nursery=setmetatable({},{__index=H})
		s.host=Host.new({boards=boards,nursery=s.nursery,friends=s.friends,garden=garden,dayOf=Daily.dayOf,
			canProgress=function(board)return board.nursery.status=="Ready"end,
			publish=function()end,
			economy={event=function(player,name,value,fields)table.insert(s.events,{player.UserId,name,fields[1],fields[2],fields[3]})end,
				source=function(player,amount,balance,kind,sku)table.insert(s.sources,{player.UserId,amount,kind,sku})end},
			on=function()return s.on end,now=function()return 0 end,clock=function()s.clock+=1;return s.clock end,
			player=function(userId)return byId[userId]end,point=function()return nil end,
			fire=function(player,packet)table.insert(s.fired,{player.UserId,packet})end})
		s.seq=0
		function s.give(from,to,f)
			s.seq+=1
			local packet={kind="give",seq=s.seq,ownerId=to,petId=PET,characterId=1,petGeneration=0}
			for k,v in pairs(f or {})do packet[k]=v end
			return s.host:message(players[from],packet)
		end
		-- The next game day: every save released, the clock moved, loaded again (a lease does not outlive a day).
		function s.nextDay()
			for _,p in ipairs(list)do H.release(boards[p].nursery)end
			c.now+=DAY
			for _,p in ipairs(list)do c.save(p.UserId).lease.expiresAt=0;boards[p].nursery=c.load(p.UserId)end
		end
		function s.stars(id)return c.save(id).nectar end
		function s.field(id)return c.save(id).treats end
		function s.got(to)
			for i=#s.fired,1,-1 do local f=s.fired[i];if f[1]==to and f[2].kind=="got"then return f[2]end end
		end
		return s
	end

	local ok,problem=pcall(function()
		-- ── The switch ────────────────────────────────────────────────────────────────────────────────────────────────
		test("switch: treats appended last with AliveTreats, an explicit false default, on for the beta and Studio",function()
			-- batch 2: later switches are appended after it (sprout, pal_page, wish ...); treats keeps its place
			assert(table.find(Alive.Features,"treats")==table.find(Alive.Features,"together")+1,
				"appended, nothing renumbered")
			assert(Flags.AliveTreats==true)
			assert(Alive.ceiling("treats",{AliveTreats=true},Places.Live,false)==true,"the ceiling opens on live (its default keeps it off)")
			assert(Alive.ceiling("treats",{},Places.Live,false)==false,"no flag, no ceiling")
			assert(Alive.Defaults.treats==false,"explicit =false (a missing key resolves ON otherwise)")
			assert(Alive.BetaDefaults.treats==true)
			assert(Alive.attribute("treats")=="Alive_treats"and Alive.key("treats")=="alive_treats")
			local function at(place,studio,config,override)
				return Alive.resolve("treats",config,override,Alive.ceiling("treats",{AliveTreats=true},place,studio),Alive.beta(place,studio))
			end
			assert(at(Places.Live,false)==false and at(Places.Live,false,"junk")==false,"live, no key or malformed: off")
			assert(at(Places.Beta,false)==true and at(Places.Live,true)==true,"beta and Studio, no key: on")
			assert(at(Places.Live,false,true)==true and at(Places.Beta,false,false)==false,"a key wins")
			assert(at(Places.Beta,false,nil,false)==false and at(Places.Live,false,nil,true)==true,"overrides win")
			assert(at(12345,false)==false,"another place: closed")
		end)
		test("switch off: every give answers Off, nothing asked, read or written",function()
			local s=server_({1,2})
			s.on=false
			local before=copy(s.c.save(1))
			local r=s.give(1,2)
			assert(r.status=="Rejected"and r.reason=="Off"and s.checks==0 and s.field(1)==nil and s.field(2)==nil)
			assert(s.stars(1)==before.nectar and #s.fired==0 and #s.events==0)
			local okW,why=H.treatSend(s.boards[s.players[1]].nursery,2,today(s.c),false)
			assert(not okW and why=="Off"and s.field(1)==nil,"the frozen switch refuses inside the write too")
		end)

		-- ── Friend only and the other checks ─────────────────────────────────────────────────────────────────────────
		test("friend only: a stranger, a young account, a far or stale pal and your own are refused; nothing written",function()
			local s=server_({1,2,3},{friends=function(a,b)return(a==1 and b==2)or(a==2 and b==1)end,age={[3]=2}})
			local function refused(r,why)assert(r and r.status=="Rejected"and r.reason==why,why.." got "..tostring(r and r.reason))end
			refused(s.give(1,3),"NotFriend")
			refused(s.give(3,1),"Young")
			refused(s.give(1,1),"Own")
			refused(s.give(1,2,{petId="nope"}),"Stale")
			refused(s.give(1,2,{petGeneration=4}),"Stale")
			refused(s.give(1,2,{ownerId=99}),"Gone")
			refused(s.give(1,2,{seq=0}),"Malformed")
			s.garden.actors[2].at=Vector3.new(2+T.Range+1,0,0)
			refused(s.give(1,2),"Far")
			s.garden.actors[2].at=Vector3.new(2+T.Range-1,0,0)
			for id=1,3 do assert(s.field(id)==nil,"nothing written for "..id)end
			assert(#s.events==0 and #s.sources==0)
			local r=s.give(1,2)
			assert(r.status=="Accepted","a friend within 40 studs: "..tostring(r.reason))
			-- the friend answer is cached per pair (either way round)
			local n=s.checks;s.give(2,1);assert(s.checks==n,"asked once a pair")
		end)
		test("a request inside MinGap is dropped unanswered; a request while busy is Busy",function()
			local s=server_({1,2})
			s.host.d.clock=function()return 5 end
			assert(s.give(1,2)~=nil);assert(s.give(1,2)==nil,"dropped")
			local s2=server_({1,2})
			s2.boards[s2.players[2]].nurseryBusy=true
			local r=s2.give(1,2);assert(r.reason=="Busy"and s2.field(1)==nil,"the friend's save busy: nothing spent")
		end)

		-- ── The two writes ────────────────────────────────────────────────────────────────────────────────────────────
		test("a treat: the sender's allowance (+1 Bond XP, no Stars), then the friend's +2 Stars and Heart XP; logged once",function()
			local s=server_({1,2})
			local a0,b0=s.stars(1),s.stars(2)
			local heart0=((s.c.save(2).petStats or {})[PET]or {}).heart or 0
			local bond0=(s.c.save(1).bond or {})[PET]or 0
			local r=s.give(1,2)
			assert(r.status=="Accepted"and r.to==2 and type(r.id)=="number")
			assert(s.stars(1)==a0,"never Stars to the sender")
			assert(((s.c.save(1).bond or {})[PET]or 0)==bond0+T.BondXP,"+1 Bond XP")
			assert(s.stars(2)==b0+T.Stars,"+2 Stars")
			local heart=((s.c.save(2).petStats or {})[PET]or {}).heart or 0
			assert(heart>=heart0+T.HeartXP,"+6 Heart XP (Bonus XP may double it): "..tostring(heart-heart0))
			local f1,f2=s.field(1),s.field(2)
			assert(f1.day==today(s.c)and #f1.sent==1 and f1.sent[1]==2 and f1.got==nil and f1.paid==nil)
			assert(f2.day==today(s.c)and #f2.got==1 and f2.got[1]==1 and f2.paid==1 and f2.sent==nil)
			local got=s.got(2);assert(got and got.from==1 and got.stars==2 and got.petId==PET and got.id==r.id)
			assert(#s.sources==1 and s.sources[1][1]==2 and s.sources[1][2]==2 and s.sources[1][3]=="Gameplay"and s.sources[1][4]=="Treat")
			assert(#s.events==1 and s.events[1][1]==1 and s.events[1][2]=="Treat"and s.events[1][3]=="sent"and s.events[1][4]=="here")
		end)
		test("the sender's allowance: 3 a day, 1 per friend a day",function()
			local s=server_({1,2,3,4,5})
			assert(s.give(1,2).status=="Accepted")
			local again=s.give(1,2);assert(again.reason=="FriendLimit","1 per friend")
			assert(s.give(1,3).status=="Accepted"and s.give(1,4).status=="Accepted")
			local fourth=s.give(1,5);assert(fourth.reason=="Limit","3 a day")
			assert(#s.field(1).sent==3 and s.field(5)==nil,"the fourth friend got nothing")
			assert(T.left(H.treatsToday(s.boards[s.players[1]].nursery))==0)
		end)
		test("the receiver: 5 paid a day; a sixth arrives (the thanks still works) and pays nothing",function()
			local s=server_({1,2,3,4,5,6,7})
			local b0=s.stars(1)
			for from=2,7 do assert(s.give(from,1).status=="Accepted","from "..from)end
			assert(s.stars(1)==b0+T.Stars*T.PaidCap,"10 Stars a day at most: "..tostring(s.stars(1)-b0))
			assert(s.field(1).paid==5 and #s.field(1).got==6)
			assert(s.got(1).stars==0,"the sixth: no Stars")
			assert(#s.sources==5,"five sources logged")
		end)
		test("retry: an ambiguous credit pays once; the same sender again the same day is refused",function()
			local s=server_({1,2})
			s.c.fail[2]="after" -- the friend's credit commits, then the store errors
			local b0=s.stars(2)
			local r=s.give(1,2)
			assert(r.status=="Rejected"and r.reason=="Missed","an unproven credit is not reported sent")
			local h2=s.boards[s.players[2]].nursery
			assert(h2.status=="Retrying"and h2.pending)
			assert(H.retry(h2),"the retry is the proof")
			assert(s.stars(2)==b0+2 and s.field(2).paid==1,"paid once")
			local again=s.give(1,2)
			assert(again.reason=="FriendLimit"and s.stars(2)==b0+2,"keyed treat:<sender>:<day>")
			-- the credit itself, called twice with the same key: the second is AlreadyTreated
			local okG,why=H.treatGet(h2,1,today(s.c),PET,true)
			assert(not okG and why=="AlreadyTreated"and s.stars(2)==b0+2)
		end)
		test("mid-send: the receiver leaving between the writes keeps the allowance spent and credits nothing; the next tap completes it once",function()
			local s=server_({1,2})
			local p2=s.players[2]
			local board2=s.boards[p2]
			local send=H.treatSend
			s.nursery.treatSend=function(...)
				local a,b,c=send(...)
				s.boards[p2]=nil -- the friend leaves during the first write
				return a,b,c
			end
			local b0=s.stars(2)
			local r=s.give(1,2)
			assert(r.reason=="Missed"and #s.field(1).sent==1 and s.field(2)==nil and s.stars(2)==b0,"spent, nothing credited")
			assert(#s.events==0 and #s.fired==0)
			s.nursery.treatSend=nil
			s.boards[p2]=board2 -- back the same day
			local r2=s.give(1,2)
			assert(r2.status=="Accepted"and s.stars(2)==b0+2 and #s.field(1).sent==1,"completed once, no second allowance")
			assert(s.give(1,2).reason=="FriendLimit"and s.stars(2)==b0+2)
			-- a receiver gone before the first write: nothing spent
			local s2=server_({1,2})
			s2.boards[s2.players[2]].closing=true
			assert(s2.give(1,2).reason=="Gone"and s2.field(1)==nil)
		end)
		test("a store error on the sender's write spends nothing visible and asks again (Busy)",function()
			local s=server_({1,2})
			s.c.fail[1]="before"
			local r=s.give(1,2)
			assert(r.reason=="Busy"and s.field(2)==nil)
			local h1=s.boards[s.players[1]].nursery
			assert(H.retry(h1));h1.status="Ready"
			local r2=s.give(1,2)
			assert(r2.status=="Accepted"and #s.field(1).sent==1,"the friend's credit completes, one allowance")
		end)

		-- ── The day ───────────────────────────────────────────────────────────────────────────────────────────────────
		test("rollover: a new game day drops yesterday's ids and opens the allowance and the pay again",function()
			local s=server_({1,2,3,4})
			for to=2,4 do assert(s.give(1,to).status=="Accepted")end
			assert(s.give(1,2).reason=="FriendLimit")
			s.nextDay()
			local view=H.treatsToday(s.boards[s.players[1]].nursery)
			assert(#view.sent==0 and T.left(view)==3,"yesterday's ids read as gone")
			assert(s.give(1,2).status=="Accepted","the same friend again tomorrow")
			local f=s.field(1)
			assert(f.day==today(s.c)and #f.sent==1 and f.sent[1]==2,"the ids are today's only: "..#f.sent)
			local f2=s.field(2)
			assert(f2.day==today(s.c)and #f2.got==1 and f2.paid==1,"the receiver's day restarts too")
		end)
		test("today only: the saved ids are replaced by a new day's write; the pure read drops them",function()
			local st={treats={v=1,day=tostring(Daily.dayOf(START)),sent={2,3},got={7},paid=1}}
			local tomorrow=tostring(Daily.dayOf(START+DAY))
			local view=T.read(st,tomorrow)
			assert(#view.sent==0 and #view.got==0 and view.paid==0)
			assert(T.send(st,{day=tomorrow,to=9}))
			assert(#st.treats.sent==1 and st.treats.sent[1]==9 and st.treats.got==nil and st.treats.paid==nil and st.treats.day==tomorrow)
		end)

		test("privacy (code review): a save with yesterday's ids loses them on the next renew or release; no extra write",function()
			local s=server_({1,2})
			assert(s.give(1,2).status=="Accepted")
			s.c.save(1).treats.later="keep"
			local h=s.c.reload(1)
			-- an idle player, the next game day: nothing treats, the lease renew runs
			s.c.now+=DAY
			s.c.save(1).lease.expiresAt=s.c.now+100
			local rev=s.c.save(1).revision
			assert(H.renew(h))
			local f=s.c.save(1).treats
			assert(f.sent==nil and f.got==nil and f.day==nil and f.paid==nil and f.later=="keep"and f.v==1,"no ids left")
			assert(s.c.save(1).revision==rev,"the renew's own write, no revision bump")
			-- the receiver's field at release: nothing but ids left, so the field goes
			local h2=s.boards[s.players[2]].nursery
			s.c.save(2).lease.expiresAt=s.c.now+100
			assert(H.release(h2))
			assert(s.c.save(2).treats==nil,"the sender ids are gone")
			-- today's ids stay; a far-future or bad day becomes today's closed repair with no ids
			local today_=tostring(Daily.dayOf(START))
			local st={treats={v=1,day=today_,sent={5}}}
			assert(not T.prune(st,today_)and st.treats.sent[1]==5,"today's kept")
			local ahead={treats={v=1,day=tostring(Daily.dayOf(START)+1),got={5}}}
			assert(not T.prune(ahead,today_),"tomorrow's (another server) left alone")
			for _,bad in ipairs({{day="x",sent={5}},{day=tostring(Daily.dayOf(START)+9),got={5}}})do
				local b={treats=bad}
				assert(T.prune(b,today_)and b.treats.sent==nil and b.treats.got==nil and b.treats.full==true and b.treats.day==today_)
				assert(T.left(T.read(b,today_))==0,"still closed today")
			end
			assert(not T.prune({treats="junk"},today_)and not T.prune({},today_))
		end)

		-- ── Fail closed ───────────────────────────────────────────────────────────────────────────────────────────────
		test("fail closed: a malformed field sends nothing and pays nothing, is repaired, and tomorrow opens",function()
			local day=tostring(Daily.dayOf(START))
			for _,junk in ipairs({"junk",{day="x"},{day=day,sent={2,2}},{day=day,sent={1,2,3,4}},{day=day,paid=9},{day=day,got={"a"}},
				{day=day,full="yes"},{day=tostring(Daily.dayOf(START)+5)}})do
				local st={treats=copy(junk),nectar=100}
				local view=T.read(st,day)
				assert(view.closed and T.left(view)==0,"closed: "..tostring(junk))
				local okS,info=T.send(st,{day=day,to=9})
				assert(okS and info.sent==false and info.repaired,"repaired, nothing sent")
				assert(st.treats.full==true and st.treats.day==day and st.treats.sent==nil)
				assert(T.left(T.read(st,day))==0,"closed today")
				local nextDay=tostring(Daily.dayOf(START)+1)
				assert(T.left(T.read(st,nextDay))==3,"tomorrow opens")
				local st2={treats=copy(junk),nectar=100}
				local okR,got=T.receive(st2,{day=day,from=9,pet=nil})
				assert(okR and got.paid==false and got.stars==0 and st2.nectar==100,"no pay")
				assert(st2.treats.got[1]==9 and st2.treats.full==true,"received, keyed")
				assert(select(2,T.receive(st2,{day=day,from=9}))=="AlreadyTreated")
			end
			-- one day ahead (another server across the roll): closed here, left alone
			local ahead={treats={v=1,day=tostring(Daily.dayOf(START)+1),sent={5}}}
			local view=T.read(ahead,day);assert(view.ahead and T.left(view)==0)
			assert(select(2,T.send(ahead,{day=day,to=9}))=="Limit"and ahead.treats.sent[1]==5,"left alone")
			assert(select(2,T.receive(ahead,{day=day,from=9}))=="Unavailable")
			-- unknown keys kept
			local st={treats={v=1,later="keep"}}
			assert(T.send(st,{day=day,to=4}))
			assert(st.treats.later=="keep"and st.treats.v==1)
		end)
		test("a malformed sender field through the host: Limit, repaired, nothing reaches the friend",function()
			local s=server_({1,2})
			s.c.save(1).treats="junk"
			s.c.reload(1);s.boards[s.players[1]].nursery=s.c.reload(1)
			local r=s.give(1,2)
			assert(r.reason=="Limit"and type(s.field(1))=="table"and s.field(1).full==true and s.field(2)==nil)
		end)
		test("MaxGot: a receiver with a full day's list refuses before the sender spends",function()
			local s=server_({1,2})
			local got={};for i=1,T.MaxGot do got[i]=1000+i end
			s.c.save(2).treats={v=1,day=today(s.c),got=got,paid=5}
			s.boards[s.players[2]].nursery=s.c.reload(2)
			local r=s.give(1,2)
			assert(r.reason=="Missed"and s.field(1)==nil,"nothing spent")
		end)

		-- ── Thanks ────────────────────────────────────────────────────────────────────────────────────────────────────
		test("thanks: the receiver picks paw, heart or star once a treat; both screens pop it; nothing saved",function()
			local s=server_({1,2,3})
			local r=s.give(1,2)
			local rev=s.c.save(2).revision
			local n=#s.fired
			s.host:message(s.players[3],{kind="thanks",id=r.id,sticker="heart"});assert(#s.fired==n,"not the receiver")
			s.host:message(s.players[2],{kind="thanks",id=r.id,sticker="wave"});assert(#s.fired==n,"a fixed id only")
			s.host:message(s.players[2],{kind="thanks",id=r.id,sticker="free text!"});assert(#s.fired==n)
			s.host:message(s.players[2],{kind="opened",id=r.id});s.host:message(s.players[2],{kind="opened",id=r.id})
			s.host:message(s.players[2],{kind="thanks",id=r.id,sticker="star"})
			assert(#s.fired==n+2)
			local a,b=s.fired[n+1],s.fired[n+2]
			assert(a[1]==2 and b[1]==1 and a[2].kind=="sticker"and a[2].sticker=="star"and a[2].from==2 and a[2].to==1)
			s.host:message(s.players[2],{kind="thanks",id=r.id,sticker="paw"});assert(#s.fired==n+2,"once a treat")
			assert(s.c.save(2).revision==rev,"nothing saved")
			local opened,thanks=0,0
			for _,e in ipairs(s.events)do
				if e[3]=="opened"then opened+=1 end
				if e[3]=="thanks"then thanks+=1;assert(e[5]=="star"and e[2]=="Treat")end
			end
			assert(opened==1 and thanks==1)
			s.host:remove(2)
			s.host:message(s.players[2],{kind="thanks",id=r.id,sticker="star"});assert(#s.fired==n+2,"forgotten at leave")
		end)

		-- ── The owner's test command ──────────────────────────────────────────────────────────────────────────────────
		test("owner: /treat and /treat reset parse (any case); TestReply knows the word; reset clears today, refused on live",function()
			assert(T.parse("/treat")=="status"and T.parse("  /TREAT ")=="status"and T.parse("/treat reset")=="reset")
			assert(T.parse("/treat x")==nil and T.parse("treat")==nil and T.parse("/treats")==nil and T.parse(nil)==nil)
			assert(Reply.Words.treat==true and Reply.classify("/treat reset")=="known")
			local s=server_({1,2})
			assert(s.give(1,2).status=="Accepted")
			s.c.save(1).treats.later="keep"
			local h=s.c.reload(1)
			local live,why=H.betaTreats(h,{place=Places.Live,studio=true})
			assert(not live and why=="BetaOnly"and #s.field(1).sent==1,"never the live place")
			assert(H.betaTreats(h))
			assert(s.field(1).day==nil and s.field(1).sent==nil and s.field(1).later=="keep"and T.left(H.treatsToday(h))==3)
			local okN,said=H.betaTreats(s.c.load(9))
			assert(okN and said=="NoChange")
			local line=s.host:describe(s.players[1],H.treatsToday(h),true)
			assert(string.find(line,"switch ON",1,true)and string.find(line,"sent 0 of 3",1,true),line)
		end)

		-- ── The client ────────────────────────────────────────────────────────────────────────────────────────────────
		test("client: reply lines, the offer rule, the fixed stickers; the copy within Fable's caps",function()
			assert(Client.replyKey({status="Accepted"})=="treat.sent")
			assert(Client.replyKey({status="Rejected",reason="FriendLimit"})=="treat.friendLimit")
			assert(Client.replyKey({status="Rejected",reason="Limit"})=="treat.limit"and Client.replyKey({status="Rejected",reason="Far"})=="treat.far")
			assert(Client.replyKey({status="Rejected",reason="Gone"})=="treat.missed"and Client.replyKey(nil)==nil)
			assert(Client.offered({on=true,friend=true,own=false,accountAge=7}))
			assert(not Client.offered({on=false,friend=true,accountAge=30})and not Client.offered({on=true,friend=nil,accountAge=30}))
			assert(not Client.offered({on=true,friend=true,own=true,accountAge=30})and not Client.offered({on=true,friend=true,accountAge=6}))
			assert(#Client.Stickers==3 and Client.Stickers[1]=="paw"and Client.Stickers[2]=="heart"and Client.Stickers[3]=="star")
			for i,id in ipairs(T.Stickers)do assert(Client.Stickers[i]==id)end
			assert(Client.MinAccountDays==T.MinAccountDays)
			local caps={give=14,sent=36,got=28,thanks=10,thanked=28,limit=40,friendLimit=48,far=24,missed=40}
			for key,cap in pairs(caps)do
				local text=UICopy.get("treat."..key,{name="Abcdefghijklmnopqrst"})
				local raw=UICopy.get("treat."..key)
				assert(utf8.len(raw)<=cap,key.." is "..utf8.len(raw).." (cap "..cap..")")
				assert(not string.find(text,"{",1,true),key)
			end
		end)
	end)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
