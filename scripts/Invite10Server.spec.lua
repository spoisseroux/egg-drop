-- Retention slice 10, the Friend Egg and the Mailbox (artifacts/retention-2026-12-03/SLICE7-PLAN.md 10.1-10.5, the
-- architect table 10.1-10.7 winning), the server and shared parts:
--   Mailbox      key, the tolerant read, append (Added, AlreadyThere by op, Full writes nothing, Broken never written
--                over, Invalid, Budget, Unavailable), the {userId} on every write, remove by op (an append between the
--                read and the removal stays), get (Budget, Broken)
--   InviteState  the read fails closed (bad paid = both bits, bad eggs = 0, bad got = full, bad gotDay = wait), recorded,
--                creditDue / credit, sendDue (a later game day AND 16 h, architect 10.3), decide's every row, claim (one
--                a game day, the bad gotDay repair), public
--   Hatching     Build bumped; the fields outside `valid`; inviteCredit (off, not graduated, not friends, a full bank
--                leaves paid.me clear, once); inviteSent once; mailClaim (one write, replays decided `dup` by `got` with
--                no write); the rack's `friend` bank (spends one, no Stars, src friend, replay, empty, other eggs, a price,
--                the switch off keeps a banked egg spendable, the digest binds the bank)
--   InviteHost   the invitee's credit and toast; the send's gates (day and hours, account age, friends) and its order
--                (append first, then the mark; a failed mark retries and the box never holds it twice); off: nothing
--   MailHost     the join claim (claimed, removed, toast, logged); waits keep the item; notFriends after 7 days and dup by
--                receipt are removed without an egg; Budget defers; a nudge claims; off reads nothing; the commands
--   UICopy       Fable's strings
-- Offline: DASH_SPECS="Invite10Server" python scripts/run_dash_server_specs.py
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Onboard=require(Shared.Onboard)
	local Teach=require(Shared.TeachMarks)
	local Places=require(Shared.Places)
	local Rack=require(Shared.DailyRack)
	local Daily=require(Shared.DailyContracts)
	local H=require(server.HatchProgress)
	local State=require(server.InviteState)
	local Box=require(server.Mailbox)
	local Host=require(server.InviteHost)
	local Mail=require(server.MailHost)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local function same(a,b)
		if type(a)~=type(b)then return false end
		if type(a)~="table"then return a==b end
		for k,v in pairs(a)do if not same(v,b[k])then return false end end
		for k in pairs(b)do if a[k]==nil then return false end end
		return true
	end
	local ON={flags={OnboardingV3=true},studio=true}
	local function env(extra)local e=copy(ON);for k,v in pairs(extra or {})do e[k]=v end;return e end
	local START=1795410000+3600
	local fixtures=0
	local function adapterFor(db,c)
		return {now=function()return c.now end,guid=function()c.serial+=1;return c.prefix..c.serial end,
			random=function()return .5 end,wait=function()end,
			update=function(key,transform)
				if c.down then error("down")end
				c.writes+=1
				local value=transform(copy(db[key]))
				if value then db[key]=copy(value)end
				return copy(value)
			end}
	end
	local function later(h,db,c,seconds,changes)
		H.release(h);c.now+=seconds or 200
		local saved=db.player_1.hatching
		saved.lease.expiresAt=0
		for k,v in pairs(changes or {})do saved[k]=copy(v)end
		local again=H.load(1,{},adapterFor(db,c));assert(again.status=="Ready","rejoin "..tostring(again.status))
		again.restricted=false
		return again
	end
	-- A save past the starter; graduated (TeachMarks `done`) unless young; `changes` written into the save.
	local function fresh(changes,young)
		fixtures+=1
		local db,c={},{now=START,serial=0,writes=0,prefix="i10_"..fixtures.."_"}
		local h=H.load(1,{},adapterFor(db,c));assert(h.status=="Ready","fixture "..tostring(h.status))
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		local base={nectar=5000}
		if not young then base.teachMask=Teach.with(db.player_1.hatching.teachMask,"done")end
		for k,v in pairs(changes or {})do base[k]=v end
		return later(h,db,c,200,base),db,c
	end
	local function saved(db)return db.player_1.hatching end
	local function today(c)return Daily.dayOf(c.now)end
	local function memoryBox(budget)
		local store=Box.memoryStore()
		local calls={get=0,update=0}
		local deps={store=function()return store end,budget=function(kind)
			if kind=="GetAsync"then calls.get+=1 else calls.update+=1 end
			if budget and budget.down then error("store down")end
			return if budget and budget.left then budget.left else 1000
		end,warn=function()end}
		return Box.new(deps),store,calls
	end
	local function item(from,at,op)return {op=op or("inv:"..from),k="inv",from=from,at=at or START}end

	local ok,problem=pcall(function()
		-- ── Mailbox ───────────────────────────────────────────────────────────────────────────────────────────────────
		test("Mailbox: key, validItem, the tolerant read (nil empty; junk, holes, bad items broken; extra keys kept)",function()
			assert(Box.key(77)=="u_77"and Box.key(0)==nil and Box.key(-3)==nil and Box.key(1.5)==nil and Box.key("77")==nil)
			assert(Box.validItem(item(77))and not Box.validItem({op="",k="inv",from=77,at=1})and not Box.validItem({op="x",k="inv",from=0,at=1}))
			assert(not Box.validItem({op=string.rep("a",33),k="inv",from=7,at=1})and not Box.validItem({op="x",k="inv",from=7}))
			local empty=Box.read(nil);assert(#empty.items==0 and not empty.broken)
			for _,bad in ipairs({"x",{v="1"},{v=0},{v=1,items="x"},{v=1,items={item(7),nil,item(8)}},{v=1,items={a=item(7)}},{v=1,items={{op="x"}}}})do
				assert(Box.read(bad).broken,"broken")
			end
			local kept=Box.read({v=1,items={{op="inv:7",k="inv",from=7,at=1,extra=true}},later=2})
			assert(not kept.broken and kept.items[1].extra==true)
			assert(Box.read({v=1}).broken==false,"no items yet")
		end)
		test("Mailbox: append Added, the same op AlreadyThere (stored once), Full at Max writes nothing; {userId} on the write",function()
			local box,store=memoryBox()
			local okA,whyA=box:append(77,item(5))
			assert(okA and whyA=="Added"and #store.data.u_77.items==1 and store.data.u_77.v==1)
			assert(same(store.ids.u_77,{77}),"the key carries its user id")
			local okB,whyB=box:append(77,item(5,START+50))
			assert(okB and whyB=="AlreadyThere"and #store.data.u_77.items==1 and store.data.u_77.items[1].at==START)
			for i=2,Box.Max do assert(box:append(77,item(100+i)))end
			assert(#store.data.u_77.items==Box.Max)
			local before=copy(store.data.u_77)
			local okF,whyF=box:append(77,item(999))
			assert(not okF and whyF=="Full"and same(store.data.u_77,before),"a full box writes nothing")
			assert(select(2,box:append(77,{op="x"}))=="Invalid"and select(2,box:append(0,item(5)))=="Invalid")
		end)
		test("Mailbox: a malformed box is never written over (append and remove Broken; get Broken); Budget; Unavailable",function()
			local box,store=memoryBox()
			store.data.u_77={v=1,items="junk",keep=true}
			assert(select(2,box:append(77,item(5)))=="Broken"and store.data.u_77.items=="junk")
			assert(select(2,box:remove(77,{"inv:5"}))=="Broken"and store.data.u_77.items=="junk")
			local items,why=box:get(77);assert(items==nil and why=="Broken")
			local budget={left=Box.Reserve-1}
			local low=memoryBox(budget)
			assert(select(2,low:append(77,item(5)))=="Budget")
			assert(select(2,low:get(77))=="Budget")
			budget.left=Box.Reserve
			assert(low:append(77,item(5)),"the reserve itself is enough")
			local broken=Box.new({store=function()return {UpdateAsync=function()error("boom")end,GetAsync=function()error("boom")end}end,warn=function()end})
			assert(select(2,broken:append(77,item(5)))=="Unavailable"and select(2,broken:get(77))=="Unavailable")
		end)
		test("Mailbox: remove by op keeps an append that landed after the read; Nothing; get returns copies",function()
			local box,store=memoryBox()
			assert(box:append(1,item(5)))
			local read=box:get(1)
			assert(#read==1 and read[1].op=="inv:5")
			assert(box:append(1,item(6))) -- another server appends between the read and the removal
			local okR,whyR=box:remove(1,{read[1].op})
			assert(okR and whyR=="Removed")
			assert(#store.data.u_1.items==1 and store.data.u_1.items[1].op=="inv:6","the concurrent append stays")
			assert(select(2,box:remove(1,{"inv:404"}))=="Nothing"and select(2,box:remove(1,{}))=="Nothing")
			local got=box:get(1);got[1].op="changed"
			assert(store.data.u_1.items[1].op=="inv:6")
			assert(#box:get(404)==0,"no key: an empty box")
		end)

		-- ── InviteState: pure ─────────────────────────────────────────────────────────────────────────────────────────
		test("read fails closed: bad paid = both bits, bad eggs = 0, bad got = full, bad gotDay waits; a non-table field",function()
			local good=State.read({invite={v=1,by=77,at=START,day="10",f=1,paid=1,eggs=2,got={5,6},gotDay="9"}})
			assert(good.paid==1 and good.eggs==2 and #good.got==2 and not good.gotFull and good.gotDay==9 and good.writable)
			local bad=State.read({invite={v=1,by=77,at=START,paid="x",eggs=-1,got={5,"6"},gotDay={}}})
			assert(bad.paid==State.AllBits and bad.paidBad and bad.eggs==0 and bad.eggsBad and bad.gotFull and bad.gotDayBad)
			assert(State.read({invite={paid=4}}).paid==4 and not State.read({invite={paid=4}}).paidBad,"a later build's bit is kept")
			assert(State.read({invite={paid=-1}}).paid==State.AllBits and State.read({invite={paid=1.5}}).paidBad)
			assert(State.read({invite={eggs=1.5}}).eggs==0 and State.read({invite={eggs=State.StoredCap+1}}).eggs==0)
			assert(State.read({invite={got={5,6,7}}}).gotFull,"three paid is full")
			local junk=State.read({invite="junk"})
			assert(junk.writable==false and junk.paid==State.AllBits and junk.gotFull)
			local none=State.read({})
			assert(none.writable and none.paid==0 and none.eggs==0 and #none.got==0 and not none.gotFull)
		end)
		test("recorded: by or at stored (or a non-table); an inviter-only field is not a record and record merges into it",function()
			assert(not State.recorded({})and State.recorded({invite="x"})and State.recorded({invite={by=77}})and State.recorded({invite={at=1}}))
			local s={invite={v=1,eggs=2,got={9},gotDay="5"}}
			assert(not State.recorded(s))
			assert(State.record(s,{by=77,at=START,day="10",f=1}))
			assert(s.invite.by==77 and s.invite.eggs==2 and s.invite.got[1]==9 and s.invite.gotDay=="5","kept the inviter's keys")
			assert(select(2,State.record(s,{by=88,at=START,day="10",f=0}))=="AlreadyRecorded")
		end)
		test("creditDue and credit: none, paid, young, friends, full; credit once (eggs + 1, paid.me)",function()
			local function v(f,paid,eggs)return State.read({invite={v=1,by=77,at=START,day="10",f=f,paid=paid,eggs=eggs}})end
			assert(select(2,State.creditDue(State.read({}),{graduated=true}))=="none")
			assert(select(2,State.creditDue(v(1,1,0),{graduated=true}))=="paid")
			assert(select(2,State.creditDue(v(1,0,0),{graduated=false}))=="young")
			assert(select(2,State.creditDue(v(0,0,0),{graduated=true}))=="friends")
			assert(State.creditDue(v(0,0,0),{graduated=true,friends=true})=="credit")
			assert(select(2,State.creditDue(v(1,0,State.Cap),{graduated=true}))=="full")
			assert(State.creditDue(v(1,2,0),{graduated=true})=="credit","the sent bit alone is not paid")
			local s={invite={v=1,by=77,at=START,day="10",f=1}}
			assert(select(2,State.credit(s,{by=88,graduated=true}))=="Changed")
			assert(select(2,State.credit(s,{by=77,graduated=false}))=="NotGraduated")
			assert(State.credit(s,{by=77,graduated=true}))
			assert(s.invite.paid==1 and s.invite.eggs==1)
			assert(select(2,State.credit(s,{by=77,graduated=true}))=="AlreadyPaid"and s.invite.eggs==1)
			local full={invite={v=1,by=77,at=START,day="10",f=1,eggs=State.Cap}}
			assert(select(2,State.credit(full,{by=77,graduated=true}))=="Full"and full.invite.paid==nil,"a full bank leaves paid.me clear")
			local paidBad={invite={v=1,by=77,at=START,day="10",f=1,paid="x"}}
			assert(select(2,State.credit(paidBad,{by=77,graduated=true}))=="AlreadyPaid","bad paid never pays")
		end)
		test("sendDue: a later game day AND 16 h after the record (architect 10.3); sent; markSent once",function()
			local v=State.read({invite={v=1,by=77,at=START,day="10",f=1}})
			assert(select(2,State.sendDue(v,"10",START+State.SendSeconds+999))=="day","the same day never")
			assert(select(2,State.sendDue(v,"11",START+State.SendSeconds-1))=="hours","the next day but under 16 h")
			assert(State.sendDue(v,"11",START+State.SendSeconds)==true)
			assert(select(2,State.sendDue(State.read({invite={v=1,by=77,at=START,day="10",paid=2}}),"12",START+99999))=="sent")
			assert(select(2,State.sendDue(State.read({invite={v=1,by=77,at=START,day="x"}}),"12",START+99999))=="day","a bad day waits")
			local s={invite={v=1,by=77,at=START,day="10",f=1,paid=1}}
			assert(State.markSent(s,{by=77})and s.invite.paid==3)
			assert(select(2,State.markSent(s,{by=77}))=="AlreadySent")
			assert(select(2,State.markSent({invite={v=1,by=77,at=1}},{by=88}))=="Changed")
		end)
		test("decide: dup (got, self), capped, waitDaily, wait, notFriends (7 days), full, claimed",function()
			local now=START+100
			local function v(fields)return State.read({invite=fields})end
			local it=item(5,START)
			assert(State.decide(v({got={5}}),it,true,10,now,1)=="dup")
			assert(State.decide(v({}),item(1),true,10,now,1)=="dup","the claimer's own id")
			assert(State.decide(v({got={6,7,8}}),it,true,10,now,1)=="capped")
			assert(State.decide(v({got="x"}),it,true,10,now,1)=="wait","review 2: a malformed got waits (never pays, never drops)")
			assert(State.decide(State.read({invite="junk"}),it,true,10,now,1)=="wait","a non-table field waits too")
			assert(State.public({invite={got="x"}},true).line==false,"a malformed got still reads full for the line")
			assert(State.decide(v({gotDay="10"}),it,true,10,now,1)=="waitDaily")
			assert(State.decide(v({gotDay={}}),it,true,10,now,1)=="waitDaily","bad gotDay waits")
			assert(State.decide(v({gotDay="9"}),it,false,10,now,1)=="wait")
			assert(State.decide(v({}),item(5,now-State.FriendWait),false,10,now,1)=="notFriends")
			assert(State.decide(v({}),item(5,now-State.FriendWait*4),nil,10,now,1)=="wait","review 1: unknown (an error) never drops")
			assert(State.decide(v({}),item(5,now-State.FriendWait+1),false,10,now,1)=="wait")
			assert(State.decide(v({eggs=State.Cap}),it,true,10,now,1)=="full")
			assert(State.decide(v({gotDay="9"}),it,true,10,now,1)=="claimed")
			assert(State.Removes.claimed and State.Removes.dup and State.Removes.capped and State.Removes.notFriends)
			assert(not State.Removes.wait and not State.Removes.waitDaily and not State.Removes.full)
		end)
		test("claim: one a game day (the second waits), NoChange with nothing claimed, the bad gotDay repaired to today",function()
			local s={invite={v=1,eggs=0}}
			local done,info=State.claim(s,{items={item(5),item(6)},friends={["5"]=true,["6"]=true},day="10",now=START,self=1})
			assert(done and info.changed and info.decisions[1].outcome=="claimed"and info.decisions[2].outcome=="waitDaily")
			assert(s.invite.eggs==1 and same(s.invite.got,{5})and s.invite.gotDay=="10")
			local again,why,decisions=State.claim(s,{items={item(5),item(6)},friends={["5"]=true,["6"]=true},day="10",now=START,self=1})
			assert(not again and why=="NoChange"and decisions[1].outcome=="dup"and decisions[2].outcome=="waitDaily")
			assert(State.claim(s,{items={item(6)},friends={["6"]=true},day="11",now=START,self=1}))
			assert(s.invite.eggs==2 and same(s.invite.got,{5,6}))
			local r={invite={v=1,gotDay={}}}
			local okR,infoR=State.claim(r,{items={item(5)},friends={["5"]=true},day="10",now=START,self=1})
			assert(okR and not infoR.changed and infoR.decisions[1].outcome=="waitDaily"and r.invite.gotDay=="10","repair only")
			-- review 1: the answers are tri-state; a missing one is unknown and waits at any age
			local old=item(5,START-State.FriendWait)
			local _,_,unknown=State.claim({invite={v=1}},{items={old},friends={},day="10",now=START,self=1})
			assert(unknown[1].outcome=="wait")
			local _,_,no=State.claim({invite={v=1}},{items={old},friends={["5"]=false},day="10",now=START,self=1})
			assert(no[1].outcome=="notFriends")
			local j={invite="junk"}
			assert(select(2,State.claim(j,{items={item(5)},friends={["5"]=true},day="10",now=START,self=1}))=="NoChange"and j.invite=="junk")
			assert(select(2,State.claim(s,{items={},day="x",now=START}))=="InvalidClaim")
		end)
		test("public: nil with the switch off and nothing banked; a banked egg shows off too (line false); line false at 3 paid",function()
			assert(State.public({},false)==nil)
			local p=State.public({invite={eggs=1}},false,"Sam")
			assert(p.eggs==1 and p.line==false and p.from=="Sam")
			local q=State.public({},true)
			assert(q.eggs==0 and q.line==true and q.from==nil)
			assert(State.public({invite={got={5,6,7}}},true).line==false)
			assert(State.item(5,START).op=="inv:5"and State.item(5,START).k=="inv"and Box.validItem(State.item(5,START)))
			assert(State.parse("/invite age").kind=="age"and State.parse("/invite ages")==nil)
		end)

		-- ── Hatching ──────────────────────────────────────────────────────────────────────────────────────────────────
		test("Build bumped to 20261223+; the slice 10 fields are outside `valid` (junk loads Ready and is kept)",function()
			assert(H.Build>=20261223)
			local h,db,c=fresh()
			local junk={v=1,by=77,at=START,day="x",paid="x",eggs={},got="x",gotDay={},later=true}
			h=later(h,db,c,200,{invite=junk})
			assert(h.status=="Ready")
			assert(H.grantPurchase(h,"fund-i10",3,false))
			assert(same(saved(db).invite,junk),"kept as stored")
			assert(select(2,H.inviteCredit(h,true))=="AlreadyPaid"or select(2,H.inviteCredit(h,true))=="Off","never paid on bad paid")
			assert(saved(db).invite.eggs and same(saved(db).invite,junk))
		end)
		test("inviteCredit: off refuses; not graduated, not friends refuse; a full bank leaves paid.me clear; once",function()
			Onboard.inject(env())
			local h,db=fresh({invite={v=1,by=77,at=START,day="10",f=1}})
			assert(select(2,H.inviteCredit(h,false))=="Off")
			Onboard.inject(env({invitereward=true}))
			-- (NotGraduated is InviteState.credit's, above: a fixture save is graduated at load by TeachMarks.existingSave)
			local n,dbn=fresh({invite={v=1,by=77,at=START,day="10",f=0}})
			assert(select(2,H.inviteCredit(n,false))=="NotFriends")
			assert(H.inviteCredit(n,true)and dbn.player_1.hatching.invite.eggs==1,"friends now")
			local f,dbf=fresh({invite={v=1,by=77,at=START,day="10",f=1,eggs=State.Cap}})
			assert(select(2,H.inviteCredit(f,false))=="Full"and dbf.player_1.hatching.invite.paid==nil)
			local nectar=h.state.nectar
			assert(H.inviteCredit(h,false))
			assert(saved(db).invite.eggs==1 and saved(db).invite.paid==1 and h.state.nectar==nectar,"an egg, never Stars")
			assert(select(2,H.inviteCredit(h,false))=="AlreadyPaid"and saved(db).invite.eggs==1)
			assert(select(2,H.inviteCredit(fresh(),false))=="NoInvite")
			Onboard.inject(env())
		end)
		test("inviteSent: the mark once; mailClaim: one write, replays decided `dup` by the receipt with no write",function()
			Onboard.inject(env({invitereward=true}))
			local h,db,c=fresh({invite={v=1,by=77,at=START,day="10",f=1}})
			assert(H.inviteSent(h)and saved(db).invite.paid==2)
			assert(select(2,H.inviteSent(h))=="AlreadySent")
			local g,dbg,cg=fresh()
			local okC,whyC,decisions=H.mailClaim(g,{item(5,cg.now)},{["5"]=true})
			assert(okC and whyC=="Saved"and decisions[1].outcome=="claimed",tostring(whyC))
			assert(saved(dbg).invite.eggs==1 and same(saved(dbg).invite.got,{5})and saved(dbg).invite.gotDay==today(cg))
			local writes=cg.writes
			local okD,whyD,again=H.mailClaim(g,{item(5,cg.now)},{["5"]=true})
			assert(okD and whyD=="NoChange"and again[1].outcome=="dup"and cg.writes==writes,"a replay writes nothing")
			local okW,whyW,wait=H.mailClaim(g,{item(6,cg.now)},{})
			assert(okW and whyW=="NoChange"and wait[1].outcome=="waitDaily")
			assert(select(2,H.mailClaim(g,"x"))=="InvalidClaim")
			assert(H.public(g).invite.eggs==1)
			Onboard.inject(env())
			assert(c)
		end)
		test("betaInviteAge: the record 16 h and a game day older; refused on the live place",function()
			local h,db=fresh({invite={v=1,by=77,at=START,day="10",f=1}})
			assert(select(2,H.betaInviteAge(h,{place=Places.Live,studio=true}))=="BetaOnly")
			assert(H.betaInviteAge(h,{place=Places.Beta,studio=false}))
			assert(saved(db).invite.at==START-State.SendSeconds and saved(db).invite.day=="9")
		end)

		-- ── The rack's `friend` bank ──────────────────────────────────────────────────────────────────────────────────
		local function rackOn()Rack.inject({flags={DailyRack=true},studio=true,toydaily=true})end
		local serial=0
		local function outfitAsk(h,overrides)
			local rack=H.public(h).rack
			local view=rack.pets.pip
			serial+=1
			local r={requestId="i10-"..serial,petId="pip",day=rack.day,price=0,mode=view.mode or rack.mode,poolKey=view.poolKey,free=true,bank="friend"}
			for k,v in pairs(overrides or {})do r[k]=v end
			return r
		end
		test("the friend bank: the Outfit Egg spends one, no Stars, src friend; replay AlreadySaved; empty NoFreeEgg",function()
			Onboard.inject(env({invitereward=true}));rackOn()
			local h,db=fresh({invite={v=1,eggs=1,got={5}}})
			local r=outfitAsk(h)
			local okB,why,record=H.rackEgg(h,"outfit",r)
			assert(okB and why=="Saved",tostring(why))
			assert(h.state.nectar==5000 and saved(db).invite.eggs==0 and record.src=="friend"and record.free==true)
			assert(h.state.rack.last.src=="friend"and H.public(h).rack.last.src=="friend")
			local again,whyA=H.rackEgg(h,"outfit",r)
			assert(again and whyA=="AlreadySaved"and saved(db).invite.eggs==0,"replay")
			local okE,whyE=H.rackEgg(h,"outfit",outfitAsk(h,{poolKey=H.public(h).rack.pets.pip.poolKey}))
			assert(not okE and whyE=="NoFreeEgg"and h.state.nectar==5000,tostring(whyE))
			assert(same(saved(db).invite.got,{5}),"the receipt untouched")
		end)
		test("the friend bank refuses another egg and a price (keeps the egg); off keeps a banked egg spendable; none is NotReady",function()
			Onboard.inject(env({invitereward=true}));rackOn()
			local h,db=fresh({invite={v=1,eggs=2}})
			local rack=H.public(h).rack
			local toy=rack.toyEgg
			local okT,whyT=H.rackEgg(h,"toy",{requestId="i10-toy",petId="pip",day=rack.day,price=0,mode=toy.mode,poolKey=toy.poolKey,free=true,bank="friend"})
			assert(not okT and whyT=="InvalidRack",tostring(whyT))
			local okP,whyP=H.rackEgg(h,"outfit",outfitAsk(h,{price=rack.price or 100}))
			assert(not okP and whyP=="InvalidRack","free at a price")
			assert(saved(db).invite.eggs==2 and h.state.nectar==5000,"nothing spent")
			Onboard.inject(env())
			assert(H.rackEgg(h,"outfit",outfitAsk(h)),"off: a banked egg stays spendable")
			assert(saved(db).invite.eggs==1)
			local n=fresh()
			local okN,whyN=H.rackEgg(n,"outfit",outfitAsk(n))
			assert(not okN and whyN=="NotReady",tostring(whyN))
		end)
		test("the friend bank: the digest binds the bank (the same op as a paid pull never spends twice)",function()
			Onboard.inject(env({invitereward=true}));rackOn()
			local h,db=fresh({invite={v=1,eggs=1}})
			local r=outfitAsk(h)
			assert(H.rackEgg(h,"outfit",r))
			local r2=copy(r);r2.bank="days"
			local okC,whyC=H.rackEgg(h,"outfit",r2)
			assert(not okC or whyC~="Saved","never a second spend: "..tostring(whyC))
			assert(saved(db).invite.eggs==0 and h.state.nectar==5000)
		end)

		-- ── InviteHost: the reward path ───────────────────────────────────────────────────────────────────────────────
		local HttpService=game:GetService("HttpService")
		local function harness(opts)
			opts=opts or {}
			local h,db,c=fresh(opts.save or {invite={v=1,by=77,at=START,day=tostring(Daily.dayOf(START)),f=1}},opts.young)
			local switches={invitedby=true,invite=false,invitereward=opts.on~=false}
			local logs,attrs={},{}
			local folder={SetAttribute=function(_,k,v)attrs[k]=v end}
			local player={UserId=opts.self or 5,DisplayName="Newbie",Name="Newbie"}
			local board={player=player,nursery=h,profileReady=true,mode="Room",folder=folder,profile={newSave=false}}
			local boards={[player]=board}
			local clock={t=0}
			local box,store=memoryBox(opts.budget)
			local nudges={}
			local state={friends=opts.friends,age=opts.age or 30,canProgress=true}
			local host=Host.mount({boards=boards,nursery=H,canProgress=function()return state.canProgress end,
				economy={event=function(p,name,value,fields)table.insert(logs,{p=p,name=name,value=value,fields=fields})end},
				clock=function()return clock.t end,spawn=function(f)f()end,wait=function()end,
				heartbeat={Connect=function()return {Disconnect=function()end}end},
				on=function(feature)return switches[feature]==true end,
				joinData=function()return {}end,
				friends=function()return state.friends end,
				name=function(id)return if id==77 then "Sam"else nil end,
				inServer=function()return nil end,
				accountAge=function()return state.age end,env=opts.env,
				mailbox=box,nudge=function(id)table.insert(nudges,id)end})
			local function run(seconds)for _=1,seconds do clock.t+=1;host:step()end end
			return {host=host,h=h,db=db,c=c,board=board,logs=logs,attrs=attrs,run=run,switches=switches,store=store,box=box,
				nudges=nudges,state=state}
		end
		local function eggLogs(logs,outcome)
			local out={}
			for _,l in ipairs(logs)do if l.name=="FriendEgg"and l.fields[2]==outcome then table.insert(out,l)end end
			return out
		end
		test("host: the invitee's own egg once graduated (f = 1): credited, logged join, the FriendEgg toast; once",function()
			Onboard.inject(env({invitereward=true}))
			local t=harness()
			t.run(6)
			assert(saved(t.db).invite.eggs==1 and saved(t.db).invite.paid==1)
			local credited=eggLogs(t.logs,"credited")
			assert(#credited==1 and credited[1].fields[1]=="invitee"and credited[1].fields[3]=="join"and credited[1].value==1)
			local toast=HttpService:JSONDecode(t.attrs.FriendEgg)
			if type(toast)=="table"then assert(toast.side=="invitee"and toast.n=="Sam")end
			assert(t.h.inviteFromName=="Sam"and H.public(t.h).invite.from=="Sam")
			t.run(10)
			assert(#eggLogs(t.logs,"credited")==1 and saved(t.db).invite.eggs==1,"once")
		end)
		test("host: the send waits for a later day and 16 h, then a young account (logged once), then friends; then appends and marks",function()
			Onboard.inject(env({invitereward=true}))
			local t=harness({age=3,friends=true})
			t.run(10)
			assert(t.store.data.u_77==nil,"the same day: nothing sent")
			assert(H.betaInviteAge(t.h,{place=Places.Beta,studio=false}))
			t.run(10)
			assert(t.store.data.u_77==nil and #eggLogs(t.logs,"young")==1,"young: owed")
			t.run(Host.SendRetrySeconds+5)
			assert(#eggLogs(t.logs,"young")==1,"logged once a session")
			t.state.age=7;t.state.friends=false
			t.run(Host.SendRetrySeconds+5)
			assert(t.store.data.u_77==nil and #eggLogs(t.logs,"notFriends")==1,"not friends: owed")
			t.state.friends=true
			t.run(Host.FriendRetrySeconds+5)
			local box=t.store.data.u_77
			assert(box and #box.items==1 and box.items[1].op=="inv:5"and box.items[1].from==5,"appended")
			assert(bit32.band(saved(t.db).invite.paid,2)~=0,"then marked")
			assert(#eggLogs(t.logs,"sent")==1 and eggLogs(t.logs,"sent")[1].fields[1]=="inviter")
			assert(#t.nudges==1 and t.nudges[1]==77,"the nudge")
			t.run(30)
			assert(#t.store.data.u_77.items==1 and #eggLogs(t.logs,"sent")==1,"once")
		end)
		test("host: append first, then the mark; a mark that cannot write yet retries and the box holds the op once",function()
			Onboard.inject(env({invitereward=true}))
			local t=harness({friends=true})
			t.run(4)
			assert(saved(t.db).invite.paid==1,"the invitee's own egg first")
			assert(H.betaInviteAge(t.h,{place=Places.Beta,studio=false}))
			t.state.canProgress=false -- the save cannot take the mark (mid-round): the append still runs
			t.run(10)
			assert(t.store.data.u_77 and #t.store.data.u_77.items==1,"appended first")
			assert(bit32.band(saved(t.db).invite.paid,2)==0,"not marked yet")
			t.state.canProgress=true
			t.run(10)
			assert(#t.store.data.u_77.items==1 and bit32.band(saved(t.db).invite.paid,2)~=0,"then marked, the box once")
			-- a lost mark (the session ended between the append and the mark): the next session appends AlreadyThere, then marks
			local s=saved(t.db).invite
			s.paid=1
			local h2=later(t.h,t.db,t.c,200,{invite=s})
			t.board.nursery=h2
			t.host.records[t.board]=nil
			t.run(10)
			assert(#t.store.data.u_77.items==1,"never twice in the box")
			assert(bit32.band(saved(t.db).invite.paid,2)~=0,"marked again")
		end)
		test("host: a failed append (a full box) writes no mark and retries later",function()
			Onboard.inject(env({invitereward=true}))
			local t=harness({friends=true})
			for i=1,Box.Max do assert(t.box:append(77,item(1000+i)))end
			assert(H.betaInviteAge(t.h,{place=Places.Beta,studio=false}))
			t.run(10)
			assert(bit32.band(saved(t.db).invite.paid,2)==0,"no mark without the append")
			t.store.data.u_77.items={}
			t.run(Host.SendRetrySeconds+10)
			assert(#t.store.data.u_77.items==1 and bit32.band(saved(t.db).invite.paid,2)~=0)
		end)
		test("host: `invitereward` off: no credit, no send, no FriendEgg event",function()
			Onboard.inject(env())
			local t=harness({on=false,friends=true})
			assert(H.betaInviteAge(t.h,{place=Places.Beta,studio=false}))
			t.run(30)
			assert(saved(t.db).invite.eggs==nil and t.store.data.u_77==nil and #t.logs==0)
		end)
		test("host: /invite age refused on the live place; runs on the beta",function()
			Onboard.inject(env({invitereward=true}))
			local t=harness({friends=true})
			t.host.d.env={place=Places.Live,studio=true}
			assert(not t.host:command(t.board,"/invite age"))
			t.host.d.env={place=Places.Beta,studio=false}
			assert(t.host:command(t.board,"/invite age"))
			assert(saved(t.db).invite.at==START-State.SendSeconds)
		end)

		-- ── MailHost ──────────────────────────────────────────────────────────────────────────────────────────────────
		local function mailHarness(opts)
			opts=opts or {}
			local h,db,c=fresh(opts.save)
			local logs,toasts={},{}
			local player={UserId=1,DisplayName="Sam",Name="Sam"}
			local board={player=player,nursery=h,profileReady=true,mode="Room",folder={SetAttribute=function()end}}
			local boards={[player]=board}
			local clock={t=0}
			local budget={left=1000}
			local box,store,calls=memoryBox(budget)
			local switch={on=opts.on~=false}
			local friends=opts.friends or {}
			local asked=0
			local host=Mail.mount({boards=boards,nursery=H,canProgress=function()return true end,
				economy={event=function(p,name,value,fields)table.insert(logs,{p=p,name=name,value=value,fields=fields})end},
				clock=function()return clock.t end,spawn=function(f)f()end,
				heartbeat={Connect=function()return {Disconnect=function()end}end},
				on=function()return switch.on end,mailbox=box,
				messaging={SubscribeAsync=function()return {Disconnect=function()end}end,PublishAsync=function()end},
				friends=function(_,id)asked+=1;return friends[id]end,
				inServer=function(id)return if id==1 then player else nil end,
				toast=function(b,side,id)table.insert(toasts,{side=side,id=id})end,env=opts.env})
			local function run(seconds)for _=1,seconds do clock.t+=1;host:step()end end
			return {host=host,h=h,db=db,c=c,board=board,logs=logs,toasts=toasts,run=run,store=store,box=box,budget=budget,calls=calls,
				switch=switch,friends=friends,asked=function()return asked end,clock=clock}
		end
		test("mail: the join claim after JoinDelay: claimed, the egg banked, the op removed, the toast, logged other",function()
			Onboard.inject(env({invitereward=true}))
			local t=mailHarness({friends={[5]=true}})
			assert(t.box:append(1,item(5,t.c.now)))
			t.run(Mail.JoinDelay-2)
			assert(saved(t.db).invite==nil,"not before the delay")
			t.run(4)
			assert(saved(t.db).invite.eggs==1 and same(saved(t.db).invite.got,{5}))
			assert(#t.store.data.u_1.items==0,"removed")
			assert(#t.toasts==1 and t.toasts[1].side=="inviter"and t.toasts[1].id==5)
			local claimed=eggLogs(t.logs,"claimed")
			assert(#claimed==1 and claimed[1].fields[1]=="inviter"and claimed[1].fields[3]=="other")
			t.run(Mail.MinGap*2)
			assert(saved(t.db).invite.eggs==1 and t.calls.get==1,"once a session without a nudge")
		end)
		test("mail: not friends waits (the item stays) and is removed as notFriends after 7 days with no egg",function()
			Onboard.inject(env({invitereward=true}))
			local t=mailHarness({})
			assert(t.box:append(1,item(5,t.c.now)))
			t.run(Mail.JoinDelay+2)
			assert(#t.store.data.u_1.items==1 and saved(t.db).invite==nil and #t.toasts==0)
			local e=mailHarness({}) -- the friends call errors (nil): unknown, the 7-day-old op waits (review 1)
			assert(e.box:append(1,item(5,e.c.now-State.FriendWait)))
			e.run(Mail.JoinDelay+2)
			assert(#e.store.data.u_1.items==1 and #eggLogs(e.logs,"notFriends")==0,"an error never drops the owed egg")
			local u=mailHarness({friends={[5]=false}}) -- an explicit no at 7+ days
			assert(u.box:append(1,item(5,u.c.now-State.FriendWait)))
			u.run(Mail.JoinDelay+2)
			assert(#u.store.data.u_1.items==0 and(saved(u.db).invite==nil or(saved(u.db).invite.eggs or 0)==0)and #u.toasts==0)
			assert(#eggLogs(u.logs,"notFriends")==1)
		end)
		test("mail: a failed removal is decided `dup` by the receipt next time (removed, no second egg); capped; waitDaily stays",function()
			Onboard.inject(env({invitereward=true}))
			local t=mailHarness({save={invite={v=1,eggs=1,got={5},gotDay="1"}},friends={[5]=true,[6]=true,[7]=true,[8]=true}})
			assert(t.box:append(1,item(5,t.c.now)))
			t.run(Mail.JoinDelay+2)
			assert(#t.store.data.u_1.items==0 and saved(t.db).invite.eggs==1 and #t.toasts==0,"dup: removed, no egg")
			local cap=mailHarness({save={invite={v=1,eggs=0,got={5,6,7},gotDay="1"}},friends={[8]=true}})
			assert(cap.box:append(1,item(8,cap.c.now)))
			cap.run(Mail.JoinDelay+2)
			assert(#cap.store.data.u_1.items==0 and saved(cap.db).invite.eggs==0 and #eggLogs(cap.logs,"capped")==1)
			local wait=mailHarness({friends={[5]=true,[6]=true}})
			assert(wait.box:append(1,item(5,wait.c.now)));assert(wait.box:append(1,item(6,wait.c.now)))
			wait.run(Mail.JoinDelay+2)
			assert(saved(wait.db).invite.eggs==1 and #wait.store.data.u_1.items==1 and wait.store.data.u_1.items[1].op=="inv:6")
			assert(#eggLogs(wait.logs,"waitDaily")==1)
		end)
		test("mail: Budget defers BudgetRetry s; a nudge claims after NudgeDelay (MinGap apart); unknown kinds stay",function()
			Onboard.inject(env({invitereward=true}))
			local t=mailHarness({friends={[5]=true,[6]=true}})
			t.budget.left=Box.Reserve-1
			assert(t.store:UpdateAsync("u_1",function()return {v=1,items={item(5,t.c.now),{op="treat:1",k="treat",from=9,at=1}}},{1}end))
			t.run(Mail.JoinDelay+2)
			assert(saved(t.db).invite==nil,"the read waits")
			t.budget.left=1000
			t.run(Mail.BudgetRetry+2)
			assert(saved(t.db).invite.eggs==1)
			assert(#t.store.data.u_1.items==1 and t.store.data.u_1.items[1].k=="treat","another kind stays in the box")
			-- the next day a nudge for this player
			local h2=later(t.h,t.db,t.c,86400)
			t.board.nursery=h2
			assert(t.box:append(1,item(6,t.c.now)))
			assert(t.host:heard("1")and not t.host:heard("junk")and not t.host:heard("404"))
			t.run(Mail.MinGap+2) -- the nudge waits NudgeDelay, and claims stay MinGap apart
			assert(saved(t.db).invite.eggs==2 and same(saved(t.db).invite.got,{5,6}))
		end)
		test("mail: off reads nothing and subscribes nothing; parse and the commands (refused on the live place)",function()
			Onboard.inject(env())
			local t=mailHarness({on=false,friends={[5]=true}})
			assert(t.box:append(1,item(5,t.c.now)))
			local gets=t.calls.get
			t.run(Mail.JoinDelay+Mail.MinGap)
			assert(t.calls.get==gets and t.host.subscribed==nil and saved(t.db).invite==nil)
			assert(Mail.parse("/mail").kind=="show"and Mail.parse("/MAIL claim").kind=="claim"and Mail.parse("/mail add 77").from==77)
			assert(Mail.parse("/mail add 0")==nil and Mail.parse("/mailx")==nil and Mail.parse("/mail claim now")==nil)
			t.host.d.env={place=Places.Live,studio=true}
			assert(not t.host:command(t.board,"/mail"))
			t.host.d.env={place=Places.Beta,studio=false}
			local said={}
			assert(t.host:command(t.board,"/mail",function(s)table.insert(said,s)end))
			assert(string.find(said[1],"inv:5"))
			assert(not t.host:command(t.board,"/mail claim"),"off: refused")
			t.switch.on=true
			Onboard.inject(env({invitereward=true}))
			local later2={}
			assert(t.host:command(t.board,"/mail claim",function()end,function(s)table.insert(later2,s)end))
			t.run(3)
			assert(saved(t.db).invite.eggs==1 and string.find(later2[1]or"","claimed"),tostring(later2[1]))
			assert(t.host:command(t.board,"/mail add 6")and #t.store.data.u_1.items==1)
		end)

		test("review 3: Studio on the live place never credits, sends or claims (the switch on)",function()
			Onboard.inject(env({invitereward=true}))
			local t=harness({friends=true,env={place=Places.Live,studio=true}})
			assert(H.betaInviteAge(t.h,{place=Places.Beta,studio=false}))
			t.run(30)
			assert(saved(t.db).invite.eggs==nil and t.store.data.u_77==nil and #t.logs==0)
			local m=mailHarness({friends={[5]=true},env={place=Places.Live,studio=true}})
			assert(m.box:append(1,item(5,m.c.now)))
			m.run(Mail.JoinDelay+Mail.MinGap)
			assert(m.calls.get==0 and saved(m.db).invite==nil)
			assert(Mail.fenced({place=Places.Live,studio=true})and not Mail.fenced({place=Places.Live,studio=false})
				and not Mail.fenced({place=Places.Beta,studio=true}),"live servers and the beta are not fenced")
		end)
		test("UICopy: Fable's Friend Egg strings; no Stars, no 'reward'",function()
			local UICopy=require(Shared.UICopy)
			assert(UICopy.get("invite.eggLine")=="They get a Friend Egg. You get one when they come back another day.")
			assert(UICopy.get("friendEgg.ribbon")=="FRIEND")
			assert(UICopy.get("friendEgg.from",{name="Sam"})=="A Friend Egg from Sam!")
			assert(UICopy.get("friendEgg.more",{count=3})=="3 Friend Eggs waiting")
			assert(UICopy.get("friendEgg.toast.invitee",{name="Sam"})=="A Friend Egg from Sam! It's at the egg machine.")
			assert(UICopy.get("friendEgg.toast.inviter",{name="Sam"})=="Sam came back! Your Friend Egg is at the egg machine.")
		end)
	end)
	Onboard.inject(nil)
	pcall(Rack.inject,nil)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
