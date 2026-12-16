-- Retention slice 14, Together (artifacts/handoff-2026-12/PLAN-RETENTION.md row 14, which wins; Fable's brief
-- FABLE-BRIEFS-RETENTION 7):
--   Switch        Alive `together`: appended last with AliveTogether; an explicit `=false` default (live with no key is
--                 off), on in the beta place and Studio (Alive.BetaDefaults); a key or override decides
--   Friend only   no candidate (no friend, a stranger, junk) pays exactly as before: no Star, no `together` written
--   30 s          a round under TogetherState.MinSeconds (the server's clock) or scoring 0, or no summary, pays nothing
--   5 a day       +1 a round to the cap, the fifth marks `togetherDone`, the sixth pays nothing; flat (never the 2x pass,
--                 heat or Supporter)
--   Rollover      a new game day opens again from 0
--   Retry         an ambiguous write that committed pays once (the retry is the proof); AlreadyAwarded after
--   Frozen        the friend check rides the pending candidate: a retry pays as the first try decided, whatever the
--                 next call's boost says
--   Caps          BalanceLimit counts the Star (a refused write writes no `together`); the pass doubles the round only;
--                 Supporter's `bonus` unchanged; roundStarsToday counts it (it is in `total`)
--   Fail closed   a malformed field reads as capped today and is repaired with no Star; tomorrow opens; unknown keys kept;
--                 a day one ahead is left alone; a far-future day is repaired
--   Host          TogetherHost: once per pair (either way round), an error not cached, guests and the same user never
--                 asked, the candidate from the cache only, the server's seconds
--   Owner         /together and /together reset parse; TestReply knows the word; betaTogether refuses the live place
--   Client        ResultsNudge.togetherRow / togetherAmount; the copy within Fable's caps
-- Offline: DASH_SPECS="TogetherServer" python scripts/run_dash_server_specs.py
return function(server,offline)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Alive=require(Shared.Alive)
	local Flags=require(Shared.FeatureFlags)
	local Places=require(Shared.Places)
	local Daily=require(Shared.DailyContracts)
	local UICopy=require(Shared.UICopy)
	local H=require(server.HatchProgress)
	local T=require(server.TogetherState)
	local Host=require(server.TogetherHost)
	local Reply=require(server.TestReply)
	local Nudge=offline.new.require(offline.new.client.ResultsNudge)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local START=1795410000+7200
	local DAY=86400
	local FRIEND={friend=true,seconds=45}

	local function fixture(nectar)
		local db,c={}, {now=START,serial=0,writes=0,fail=nil}
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "tg"..c.serial end,random=function()return .1 end,
			wait=function()end,update=function(key,transform)
				c.writes+=1
				if c.fail=="before"then c.fail=nil;error("store down")end
				local value=transform(copy(db[key]))
				if value then db[key]=copy(value)end
				if c.fail=="after"then c.fail=nil;error("ambiguous: committed")end
				return copy(value)
			end}
		local h=H.load(1,{rank=1},adapter);assert(h.status=="Ready","load "..tostring(h.status))
		if nectar then
			H.release(h)
			local s=db.player_1.hatching
			s.lease.expiresAt=0
			if nectar then s.nectar=nectar end
			h=H.load(1,{rank=1},adapter);assert(h.status=="Ready")
		end
		c.reload=function(changes,advance)
			H.release(h)
			c.now+=advance or 0
			local s=db.player_1.hatching
			s.lease.expiresAt=0
			for k,v in pairs(changes or {})do s[k]=copy(v)end
			h=H.load(1,{rank=1},adapter);assert(h.status=="Ready","reload "..tostring(h.status))
			return h
		end
		return h,c,db
	end
	local function summary(f)
		local s={family="pip",day=tostring(Daily.dayOf(START)),success=true,clean=false,score=900,chain=3,clears=0,drops=24,
			heat="medium",maxTier=4,goalsMet=2,templateId="bank_pair",merges=10,itemsUsed=0}
		for k,v in pairs(f or {})do s[k]=v end
		return s
	end
	local function today(c)return Daily.dayOf(c.now)end
	local function wallet(db)return db.player_1.hatching.nectar end
	local function field(db)return db.player_1.hatching.together end
	-- One finished round: -> ok, why, receipt, Stars this write added to the saved wallet.
	local function round(h,db,seq,boost,f)
		local before=wallet(db)
		local ok,why=H.award(h,seq,6,summary(f),boost or {})
		return ok,why,H.public(h).lastRunReward,wallet(db)-before
	end

	local ok,problem=pcall(function()
		-- ── The switch ────────────────────────────────────────────────────────────────────────────────────────────────
		test("switch: together appended last with AliveTogether, an explicit false default, on for the beta and Studio",function()
			assert(table.find(Alive.Features,"together")==table.find(Alive.Features,"palcard")+1, -- retention slice 11 v1's `treats` follows it
				"appended, nothing renumbered")
			assert(Flags.AliveTogether==true)
			assert(Alive.ceiling("together",{AliveTogether=true},Places.Live,false)==true,"the ceiling opens on live (its default keeps it off)")
			assert(Alive.ceiling("together",{},Places.Live,false)==false,"no flag, no ceiling")
			assert(Alive.Defaults.together==false,"explicit =false (a missing key resolves ON otherwise)")
			assert(Alive.BetaDefaults.together==true)
			assert(Alive.attribute("together")=="Alive_together"and Alive.key("together")=="alive_together")
			local function at(place,studio,config,override)
				return Alive.resolve("together",config,override,Alive.ceiling("together",{AliveTogether=true},place,studio),Alive.beta(place,studio))
			end
			assert(at(Places.Live,false)==false and at(Places.Live,false,"junk")==false,"live, no key or malformed: off")
			assert(at(Places.Beta,false)==true and at(Places.Live,true)==true,"beta and Studio, no key: on")
			assert(at(Places.Live,false,true)==true and at(Places.Beta,false,false)==false,"a key wins")
			assert(at(Places.Beta,false,nil,false)==false and at(Places.Live,false,nil,true)==true,"overrides win")
			assert(at(12345,false)==false,"another place: closed")
			local was=workspace:GetAttribute(Alive.attribute("together"))
			workspace:SetAttribute(Alive.attribute("together"),nil);assert(Alive.on("together")==false,"no attribute: off")
			workspace:SetAttribute(Alive.attribute("together"),was)
		end)

		-- ── Friend only ───────────────────────────────────────────────────────────────────────────────────────────────
		test("friend only: no candidate, a stranger or junk pays exactly as before (no Star, no field); a friend adds +1",function()
			local base
			for _,boost in ipairs({{},{together={friend=false,seconds=90}},{together="yes"},{together={friend=true}},{together={friend=true,seconds=0/0}}})do
				local h,c,db=fixture()
				local ok,why,r,gained=round(h,db,1,boost)
				assert(ok,tostring(why))
				assert(r.together==nil and r.togetherDone==nil and field(db)==nil,"nothing written")
				base=base or gained
				assert(gained==base and r.total==base,"the same pay "..tostring(gained))
			end
			local h,c,db=fixture()
			local ok,why,r,gained=round(h,db,1,{together=FRIEND})
			assert(ok,tostring(why))
			assert(gained==base+1 and r.total==base+1 and r.together==1,"+1 "..tostring(gained))
			local f=field(db)
			assert(f.v==1 and f.day==today(c)and f.n==1,"the day's count")
			assert(H.togetherToday(h)==1)
		end)

		-- ── 30 s and a score ──────────────────────────────────────────────────────────────────────────────────────────
		test("30 s: 29 s pays nothing and writes nothing; 30 s pays; a 0 score or no summary pays nothing",function()
			local h,c,db=fixture()
			local _,_,r,g0=round(h,db,1,{together={friend=true,seconds=29.9}})
			assert(r.together==nil and field(db)==nil,"29.9 s")
			local _,_,r1,g1=round(h,db,2,{together={friend=true,seconds=T.MinSeconds}})
			assert(r1.together==1 and g1==g0+1 and field(db).n==1,"30 s")
			local ok=H.award(h,3,0,summary({success=false,score=0,drops=10,goalsMet=0}),{together=FRIEND})
			assert(ok and H.public(h).lastRunReward.together==nil and field(db).n==1,"a 0 score")
			assert(H.award(h,4,0,nil,{together=FRIEND}))
			assert(H.public(h).lastRunReward.together==nil and field(db).n==1,"no summary")
			local miss=H.award(h,5,0,summary({success=false,score=300,drops=10,goalsMet=0}),{together=FRIEND})
			assert(miss and H.public(h).lastRunReward.together==1 and field(db).n==2,"a scored miss still counts")
			assert(T.eligible({friend=true,seconds=30},{score=1})and not T.eligible({friend=true,seconds=30},{score=0}))
		end)

		-- ── 5 a day ───────────────────────────────────────────────────────────────────────────────────────────────────
		test("5 a day: +1 five times (the fifth says done), the sixth and seventh pay nothing; the field stays at 5",function()
			local h,c,db=fixture()
			local paid=0
			for seq=1,7 do
				local ok,why,r=round(h,db,seq,{together=FRIEND})
				assert(ok,tostring(why))
				if seq<=5 then
					assert(r.together==1,"round "..seq);paid+=1
					assert((r.togetherDone==true)==(seq==5),"done on the fifth only")
				else
					assert(r.together==nil and r.togetherDone==nil,"capped "..seq)
				end
			end
			assert(paid==T.Cap and field(db).n==5 and H.togetherToday(h)==5)
		end)

		-- ── Rollover ──────────────────────────────────────────────────────────────────────────────────────────────────
		test("rollover: the next game day opens again from 0; the field moves to the new day",function()
			local h,c,db=fixture()
			for seq=1,5 do assert((round(h,db,seq,{together=FRIEND})))end
			assert(round(h,db,6,{together=FRIEND})and H.public(h).lastRunReward.together==nil)
			h=c.reload(nil,DAY)
			local _,_,r=round(h,db,7,{together=FRIEND})
			assert(r.together==1 and field(db).day==today(c)and field(db).n==1,"day two")
			assert(T.read({together={day=tostring(Daily.dayOf(START)),n=5}},Daily.dayOf(START+DAY))==0)
		end)

		-- ── A retry pays once ─────────────────────────────────────────────────────────────────────────────────────────
		test("retry: an ambiguous write that committed pays the Star once; the retry proves it; then AlreadyAwarded",function()
			local h,c,db=fixture()
			local before=wallet(db)
			c.fail="after"
			local ok,why=H.award(h,1,6,summary(),{together=FRIEND})
			assert(not ok and why=="Retrying","ambiguous "..tostring(why))
			assert(field(db).n==1,"it committed")
			local committed=wallet(db)
			local again,how=H.award(h,1,6,summary(),{together=FRIEND})
			assert(again and how=="Saved","the retry "..tostring(how))
			assert(wallet(db)==committed and field(db).n==1,"never twice")
			assert(H.public(h).lastRunReward.together==1)
			local third,said=H.award(h,1,6,summary(),{together=FRIEND})
			assert(third and said=="AlreadyAwarded")
			assert(wallet(db)-before==7 and field(db).n==1)
		end)

		-- ── The friend check is frozen ────────────────────────────────────────────────────────────────────────────────
		test("frozen: the first try's friend check rides the pending candidate (a friend who left still pays; one who came does not)",function()
			local h,c,db=fixture()
			c.fail="before"
			local ok,why=H.award(h,1,6,summary(),{together=FRIEND})
			assert(not ok and why=="Retrying"and field(db)==nil)
			local again=H.award(h,1,6,summary(),{}) -- the friend has gone by the retry
			assert(again and H.public(h).lastRunReward.together==1 and field(db).n==1,"paid as frozen")
			c.fail="before"
			assert(not H.award(h,2,6,summary(),{}))
			assert(H.award(h,2,6,summary(),{together=FRIEND}),"a friend arrived by the retry")
			assert(H.public(h).lastRunReward.together==nil and field(db).n==1,"not paid: the first try had no friend")
			-- the frozen copy is the award's own: changing the host's table later changes nothing
			local mine={friend=true,seconds=40}
			local frozen=T.freeze(mine);mine.seconds=1;mine.friend=false
			assert(frozen.friend==true and frozen.seconds==40 and table.isfrozen(frozen))
		end)

		-- ── The existing caps ─────────────────────────────────────────────────────────────────────────────────────────
		test("caps: flat (the 2x pass and Supporter unchanged); BalanceLimit counts it and a refusal writes nothing; roundStarsToday counts it",function()
			local h,c,db=fixture()
			local _,_,plain,g=round(h,db,1,{})
			local _,_,r2,g2=round(h,db,2,{multiplier=2,together=FRIEND})
			assert(g2==g*2+1 and r2.bonus==plain.bonus+g and r2.together==1,"the pass doubles the round only: "..tostring(g2))
			local _,_,r3,g3=round(h,db,3,{bonus=1,together=FRIEND})
			assert(g3==g+2 and r3.bonus==1 and r3.together==1,"Supporter's +1 and Together's +1")
			assert(H.roundStarsToday(h,today(c))==g+g2+g3,"the session's today count includes it")
			-- BalanceLimit: the wallet one round short of the limit
			local limit=1000000000
			local hb,cb,dbb=fixture(limit-g)
			local okb,whyb=H.award(hb,1,6,summary(),{together=FRIEND})
			assert(not okb and whyb=="BalanceLimit","the Star counts toward the limit: "..tostring(whyb))
			assert(field(dbb)==nil and wallet(dbb)==limit-g,"nothing written")
			local hc,cc,dbc=fixture(limit-g)
			assert(H.award(hc,1,6,summary(),{}),"without it the round fits exactly")
			assert(wallet(dbc)==limit)
			-- the round amount itself is still checked as before
			local bad,why=H.award(h,9,7,summary(),{together=FRIEND})
			assert(not bad and why=="InvalidReward")
		end)

		-- ── Fail closed ───────────────────────────────────────────────────────────────────────────────────────────────
		test("fail closed: a malformed field reads capped, is repaired with no Star, and tomorrow opens; unknown keys kept",function()
			for _,junk in ipairs({"junk",{day="x",n=1},{day="1",n=9},{day=true,n=1},{n=2},7})do
				local h,c,db=fixture()
				h=c.reload({together=junk})
				assert(H.togetherToday(h)==T.Cap,"reads capped")
				local ok,why,r=round(h,db,1,{together=FRIEND})
				assert(ok,tostring(why))
				assert(r.together==nil,"no Star")
				assert(field(db).day==today(c)and field(db).n==T.Cap and field(db).v==1,"repaired to capped today")
				h=c.reload(nil,DAY)
				local _,_,r2=round(h,db,2,{together=FRIEND})
				assert(r2.together==1 and field(db).n==1,"tomorrow opens")
			end
			local h,c,db=fixture()
			h=c.reload({together={v=1,day=today(c),n=2,later="keep"}})
			local _,_,r=round(h,db,1,{together=FRIEND})
			assert(r.together==1 and field(db).n==3 and field(db).later=="keep","unknown keys kept")
			local ahead=tostring(tonumber(today(c))+1)
			h=c.reload({together={v=1,day=ahead,n=1}})
			local _,_,ra=round(h,db,2,{together=FRIEND})
			assert(ra.together==nil and field(db).day==ahead and field(db).n==1,"a day ahead: capped here, left alone")
			h=c.reload({together={v=1,day=tostring(tonumber(today(c))+5),n=1}})
			local _,_,rf=round(h,db,3,{together=FRIEND})
			assert(rf.together==nil and field(db).day==today(c)and field(db).n==T.Cap,"far future: repaired")
		end)

		-- ── TogetherHost ──────────────────────────────────────────────────────────────────────────────────────────────
		test("host: once per pair, the cache only at the end, an error not cached, guests and the same user never asked",function()
			local A,B,C,G={UserId=1,Name="A"},{UserId=2,Name="B"},{UserId=3,Name="C"},{UserId=-5,Name="Guest"}
			local here={A,B,C,G}
			local friends={["1:3"]=true}
			local calls,queued,errors=0,{},{}
			local host=Host.new({players=function()return here end,spawn=function(fn)table.insert(queued,fn)end,
				check=function(player,other)
					calls+=1
					local a,b=player.UserId,other;if a>b then a,b=b,a end
					if errors[a..":"..b]then error("web")end
					return friends[a..":"..b]==true
				end})
			local function run()local list=queued;queued={};for _,fn in ipairs(list)do fn()end end
			assert(host:candidate(A,0,40)==nil,"nothing answered yet: no friend (it asks now)")
			assert(#queued==2,"B and C asked; the guest never")
			run()
			local cand=host:candidate(A,100.2,145.9)
			assert(cand and cand.friend==true and cand.seconds==45,"C is a friend: "..tostring(cand and cand.seconds))
			assert(host:candidate(B,0,60)==nil,"B has no friend here")
			run()
			local before=calls
			host:warm(C);host:warm(A);run()
			assert(calls==before,"every pair answered once, either way round: "..tostring(calls-before))
			assert(host:pair(1,3)==true and host:pair(3,1)==true and host:pair(1,2)==false)
			-- an error is not cached and counts as not friends
			local D={UserId=4,Name="D"};table.insert(here,D);friends["1:4"]=true;errors["1:4"]=true
			host:warm(A);run()
			assert(host:pair(1,4)==nil,"not cached")
			errors["1:4"]=nil;host:warm(A);run()
			assert(host:pair(1,4)==true,"asked again, answered")
			-- C leaves: D is still a friend; D leaves too: none
			table.remove(here,table.find(here,C))
			assert(host:candidate(A,0,40)~=nil)
			table.remove(here,table.find(here,D))
			assert(host:candidate(A,0,40)==nil,"the friend must be in the server at the end")
			-- no first drop (the Welcome round): no candidate
			table.insert(here,C)
			assert(host:candidate(A,nil,40)==nil)
			-- the same user and a guest are never asked
			local n=calls;host:ask(A,{UserId=1});host:ask(A,G);host:ask(G,A);run()
			assert(calls==n)
			local line=host:describe(A,true,2,5)
			assert(string.find(line,"switch ON",1,true)and string.find(line,"friend here: C",1,true)and string.find(line,"today 2 of 5",1,true),line)
		end)

		test("round clock (code review): a held lockstep payout measures to the round's end, not the later settle",function()
			local board={}
			Host.start(board,100)
			Host.ended(board,120)      -- the round ends at 20 s; the save is busy, the payout held
			Host.ended(board,160)      -- the Heartbeat's retry calls over() again: the first end stands
			local s,e=Host.take(board,170) -- settled 70 s after the start
			assert(s==100 and e==120 and board.togetherAt==nil and board.togetherEndAt==nil)
			local A,C={UserId=1,Name="A"},{UserId=3,Name="C"}
			local host=Host.new({players=function()return{A,C}end,spawn=function(fn)fn()end,check=function()return true end})
			host:warm(A)
			local cand=host:candidate(A,s,e)
			assert(cand.seconds==20 and not T.eligible(T.freeze(cand),{score=900}),"20 s: no Star")
			Host.start(board,200);local s2,e2=Host.take(board,245)
			assert(s2==200 and e2==245,"a server-run round settles as it ends")
			Host.ended(board,300);Host.start(board,400)
			assert(board.togetherEndAt==nil,"a new round's first drop clears a stale end")
			local s3,e3=Host.take(board,450);assert(e3==450)
			assert(select(1,Host.take({},10))==nil,"no first drop (the Welcome round): no start, no candidate")
		end)

		-- ── The owner's test command ──────────────────────────────────────────────────────────────────────────────────
		test("owner: /together and /together reset parse (any case); TestReply knows the word; reset clears today, refused on live",function()
			assert(T.parse("/together")=="status"and T.parse("  /TOGETHER ")=="status"and T.parse("/together reset")=="reset")
			assert(T.parse("/together x")==nil and T.parse("together")==nil and T.parse(nil)==nil)
			assert(Reply.Words.together==true and Reply.classify("/together reset")=="known")
			local h,c,db=fixture()
			for seq=1,3 do assert((round(h,db,seq,{together=FRIEND})))end
			db.player_1.hatching.together.later="keep";h=c.reload()
			local live,why=H.betaTogether(h,{place=Places.Live,studio=true})
			assert(not live and why=="BetaOnly"and field(db).n==3,"never the live place")
			assert(H.betaTogether(h))
			assert(field(db).day==nil and field(db).n==nil and field(db).later=="keep"and H.togetherToday(h)==0)
			local _,_,r=round(h,db,4,{together=FRIEND})
			assert(r.together==1 and field(db).n==1)
			local h2=fixture()
			local okN,said=H.betaTogether(h2)
			assert(okN and said=="NoChange")
		end)

		-- ── The client's row and copy ─────────────────────────────────────────────────────────────────────────────────
		test("client: the Together row (badge, the fifth's done line), none without it; the copy within Fable's caps",function()
			assert(Nudge.togetherRow(nil)==nil and Nudge.togetherRow({})==nil and Nudge.togetherRow({together=0})==nil)
			assert(Nudge.togetherAmount({together=1})==1 and Nudge.togetherAmount({together=0/0})==0 and Nudge.togetherAmount("x")==0)
			local row=Nudge.togetherRow({together=1,total=7})
			assert(row.name=="Together"and row.short=="Together"and row.amount==1 and row.signed==true)
			local done=Nudge.togetherRow({together=1,togetherDone=true})
			assert(done.name=="Together bonus: all 5 today!"and done.short=="Together")
			assert(utf8.len(UICopy.get("together.badge"))<=10 and utf8.len(UICopy.get("together.done"))<=32)
		end)
	end)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
