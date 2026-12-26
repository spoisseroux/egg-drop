-- Retention slice 6 (artifacts/retention-2026-12-03/SLICE6-PLAN.md, its Fable calls and architect review), the server:
--   DaysState     read is total and fails closed (bad n rebuilt from stamps, bad paid closes every milestone, bad eggs
--                 read 0, far-future day pulled back, unknown keys kept), ensure (one for both writers), tick (once a game
--                 day, numeric days, AlreadyToday, backwards), milestone credit (days 3 and 7 only; 14 owed), the bank cap,
--                 stamp seven's Paint Egg before the first tick, day 7 and stamp 7 pay one egg, a fuzz pass
--   Hatching      daysTick (DayChanged inside the write, Off, rejoin the same day), the stamp's `daily` action creates
--                 the record, public.days only while on, the rack's "days" bank (spend, refusals, replay, digest)
--   NestState     the first egg holds the pal (switch on, n == 0, not owned, SecondPet on), today's pick otherwise; the
--                 claim pays 10 Stars once and sets the ownership bit; resolve falls back to the hat when the pal was
--                 adopted meanwhile; the adopt refuses InNest; the snapshot never names the pal
--   Switches      `nestpal` and `days` default on; explicit false is exactly today's behaviour
--   DaysHost      the DayCount event's value and fields
-- Offline: DASH_SPECS="Retention6Server" python scripts/run_dash_server_specs.py
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Onboard=require(Shared.Onboard)
	local Eggs=require(Shared.EggCatalog)
	local Nest=require(Shared.Nest)
	local Earned=require(Shared.EarnedPets)
	local Daily=require(Shared.DailyContracts)
	local Rack=require(Shared.DailyRack)
	local H=require(server.HatchProgress)
	local Days=require(server.DaysState)
	local NestState=require(server.NestState)
	local Host=require(server.DaysHost)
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
	-- 06:00 UTC + 1 h on a game day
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
	local function later(h,db,c,days,changes)
		H.release(h);c.now+=200+(days or 0)*86400
		local saved=db.player_1.hatching
		saved.lease.expiresAt=0
		for k,v in pairs(changes or {})do saved[k]=copy(v)end
		local again=H.load(1,{},adapterFor(db,c));assert(again.status=="Ready","rejoin "..tostring(again.status))
		again.restricted=false
		return again
	end
	-- A save with Pip (the starter acked) and `changes` written on it.
	local function fresh(changes)
		fixtures+=1
		local db,c={},{now=START,serial=0,writes=0,prefix="r6_"..fixtures.."_"}
		local h=H.load(1,{},adapterFor(db,c));assert(h.status=="Ready","fixture "..tostring(h.status))
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		local base={nectar=5000}
		for k,v in pairs(changes or {})do base[k]=v end
		return later(h,db,c,0,base),db,c
	end
	local function today(c)return Daily.dayOf(c.now)end
	local function saved(db)return db.player_1.hatching end
	local function stamp(h,c)return H.command(h,"daily",today(c),h.state.revision)end
	local earnedWas=Earned.enabled

	local ok,problem=pcall(function()
		-- ── DaysState: pure ───────────────────────────────────────────────────────────────────────────────────────────
		test("read: no field is absent; a well-formed record reads as stored",function()
			local v=Days.read({},"100",3)
			assert(v.present==false and v.n==0 and v.paid==0 and v.eggs.toy==0)
			v=Days.read({days={v=1,n=4,day="99",paid=1,eggs={toy=1,paint=0}}},"100",0)
			assert(v.present and v.n==4 and v.day==99 and v.paid==1 and v.eggs.toy==1 and not v.repaired)
		end)
		test("read fails closed field by field: bad n from the stamps, bad paid closes all, bad eggs read 0, a far day is today",function()
			local v=Days.read({days={n=-1,day="99",paid=0}},"100",5)
			assert(v.n==5 and v.repaired and v.paid==0,"bad n rebuilt from the stamps")
			v=Days.read({days={n=0.5,day="99",paid=0}},"100",0)
			assert(v.n==1,"never below 1")
			v=Days.read({days={n=4,day="99",paid="x"}},"100",0)
			assert(v.paid==Days.AllBits and v.repaired,"bad paid: every milestone closed")
			v=Days.read({days={n=4,day="99",paid=0,eggs={toy=-1,paint=1.5}}},"100",0)
			assert(v.eggs.toy==0 and v.eggs.paint==0 and v.repaired)
			v=Days.read({days={n=4,day="99",paid=0,eggs="x"}},"100",0)
			assert(v.eggs.toy==0 and v.repaired)
			v=Days.read({days={n=4,day="500",paid=0}},"100",0)
			assert(v.day==100 and v.repaired,"far future pulled back to today")
			v=Days.read({days={n=4,day="101",paid=0}},"100",0)
			assert(v.day==101 and not v.repaired,"one ahead (a clock edge) is kept")
			v=Days.read({days={n=4,day={},paid=0}},"100",0)
			assert(v.day==nil and v.repaired)
			v=Days.read({days="junk"},"100",9)
			assert(v.present and v.n==9 and v.paid==Days.AllBits and v.repaired,"a non-table: rebuilt, closed")
		end)
		test("ensure creates the record once (n from the stamps before, passed milestones closed unpaid); a present one is repaired",function()
			local s={}
			local v,created=Days.ensure(s,"100",0)
			assert(created and v.n==1 and s.days.n==1 and s.days.day=="100"and s.days.paid==0 and s.days.v==1)
			v,created=Days.ensure(s,"100",0)
			assert(not created and v.n==1,"once")
			local vet={}
			Days.ensure(vet,"100",8)
			assert(vet.days.n==8 and vet.days.paid==bit32.bor(Days.Bits.toy3,Days.Bits.paint7),"a veteran: 3 and 7 closed, unpaid")
			assert(vet.days.eggs.toy==0 and vet.days.eggs.paint==0)
			local bad={days={n="x",day="100",paid=0,later=true}}
			Days.ensure(bad,"100",4)
			assert(bad.days.n==4 and bad.days.later==true,"repaired form written, unknown keys kept")
			assert(Days.ensure({},"x",0)==nil,"a bad day writes nothing")
		end)
		test("tick: once a game day, numeric days, AlreadyToday never writes, the count never moves back",function()
			local s={}
			local ok1,info=Days.tick(s,{day="100",stamps=0})
			assert(ok1 and info.created and info.n==1 and not info.veteran)
			local before=copy(s)
			local ok2,why=Days.tick(s,{day="100",stamps=0})
			assert(not ok2 and why=="AlreadyToday"and same(s,before))
			local ok3,why3=Days.tick(s,{day="99",stamps=0})
			assert(not ok3 and why3=="AlreadyToday"and same(s,before),"backwards")
			local ok4,info4=Days.tick(s,{day="101",stamps=0})
			assert(ok4 and info4.n==2 and info4.gap==1 and #info4.credited==0)
			-- numeric, not string: "1000" > "999"
			local t={days={v=1,n=2,day="999",paid=0}}
			assert(Days.tick(t,{day="1000"}),"1000 follows 999")
			assert(not Days.tick(s,{day="x"}))
			-- a gap: one day counted, never the missed ones
			local ok5,info5=Days.tick(s,{day="110"})
			assert(ok5 and info5.n==3 and info5.gap==9)
		end)
		test("milestones: day 3 banks a Toy Egg, day 7 a Paint Egg, each once; day 14 stays owed with the Comeback gate off",function()
			local s={days={v=1,n=2,day="100",paid=0,eggs={toy=0,paint=0}}}
			local _,info=Days.tick(s,{day="101"})
			assert(info.n==3 and info.credited[1]=="toy"and s.days.eggs.toy==1 and bit32.band(s.days.paid,1)==1)
			for d=102,105 do Days.tick(s,{day=tostring(d)})end
			assert(s.days.n==7 and s.days.eggs.paint==1 and s.days.eggs.toy==1,"day 7")
			for d=106,113 do Days.tick(s,{day=tostring(d)})end
			assert(s.days.n==15 and bit32.band(s.days.paid,Days.Bits.outfit14)==0,"day 14's bit stays clear (owed)")
			assert(Days.nextMilestone(Days.read(s))==nil,"nothing ahead this build credits")
			assert(s.days.eggs.outfit==nil,"the Comeback gate off: no outfit key written")
		end)
		test("a full bank leaves the milestone owed; the next tick after a spend pays it",function()
			local s={days={v=1,n=2,day="100",paid=0,eggs={toy=Days.Cap,paint=0}}}
			Days.tick(s,{day="101"})
			assert(s.days.eggs.toy==Days.Cap and bit32.band(s.days.paid,1)==0,"owed")
			assert(Days.spend(s,"toy"))
			Days.tick(s,{day="102"})
			assert(s.days.eggs.toy==Days.Cap and bit32.band(s.days.paid,1)==1,"paid once there was room")
		end)
		test("stamp seven pays the Paint Egg (day 7's bit) before any tick; day 7 then pays nothing more",function()
			local s={}
			Days.ensure(s,"100",6)
			assert(Days.creditStamp(s,7,"100")=="paint"and s.days.eggs.paint==1)
			assert(Days.creditStamp(s,7,"100")==nil,"once")
			assert(Days.creditStamp(s,8,"100")==nil and Days.creditStamp(s,6,"100")==nil,"only the seventh stamp")
			for d=101,106 do Days.tick(s,{day=tostring(d)})end
			assert(s.days.n>=7 and s.days.eggs.paint==1,"one Paint Egg in all")
			-- the other order: day 7 first, stamp 7 later pays nothing
			local t={days={v=1,n=6,day="100",paid=0,eggs={toy=0,paint=0}}}
			Days.tick(t,{day="101"})
			assert(t.days.eggs.paint==1 and Days.creditStamp(t,7,"101")==nil)
		end)
		test("code review 3: spend with a damaged count rebuilds it from the stamps (never saved as 1)",function()
			local s={stamps=12,days={v=1,n="junk",day="100",paid=3,eggs={toy=1,paint=0}}}
			assert(Days.canSpend(s,"toy"))
			assert(Days.spend(s,"toy"))
			assert(s.days.n==12 and s.days.eggs.toy==0,"n from the stamps: "..tostring(s.days.n))
		end)
		test("spend: refuses an empty or unknown bank; unknown keys (in the field and in eggs) survive every write",function()
			local s={days={v=1,n=3,day="100",paid=1,eggs={toy=1,paint=0,outfit=2,later=4},future="keep"}}
			assert(not Days.spend(s,"paint")and not Days.spend(s,"deck")and not Days.spend(s,"later"))
			assert(Days.spend(s,"toy")and s.days.eggs.toy==0)
			assert(s.days.eggs.outfit==2 and s.days.eggs.later==4 and s.days.future=="keep")
			-- the Comeback slice banks the Outfit Egg: a "days" pull spends it
			assert(Days.spend(s,"outfit")and s.days.eggs.outfit==1)
			assert(not Days.spend(s,"toy"),"empty")
		end)
		test("public: the count, today, next milestone, banked eggs, stampEgg until paid; nil with no record",function()
			assert(Days.public({},"100",false,0)==nil)
			local s={days={v=1,n=2,day="100",paid=0,eggs={toy=0,paint=0}}}
			local p=Days.public(s,"100",true,5)
			assert(p.n==2 and p.today and p.ticked and p.next.day==3 and p.next.kind=="toy"and p.stampEgg==true)
			s.days.paid=2
			p=Days.public(s,"101",false,5)
			assert(not p.today and not p.ticked and p.stampEgg==false and p.paid.paint7)
			assert(Days.public({days={v=1,n=2,day="100",paid=0}},"100",false,7).stampEgg==false,"past stamp seven")
		end)
		test("betaSet and parse: /days n sets n with yesterday (the next tick counts today), /days clear removes",function()
			assert(Days.parse("/days 6")==6 and Days.parse("/days clear")==0 and Days.parse("/days x")==nil and Days.parse("/days 0")==nil)
			assert(Days.parse("/dayss 3")==nil and Days.parse("/days 1.5")==nil)
			local s={stamps=0}
			assert(Days.betaSet(s,6,"100"))
			assert(s.days.n==6 and s.days.day=="99")
			local _,info=Days.tick(s,{day="100"})
			assert(info.n==7 and #info.credited==1 and info.credited[1]=="paint","day 3 closed by the set: only the Paint Egg")
			assert(Days.betaSet(s,2,"100"))
			local _,again=Days.tick(s,{day="100"})
			assert(again.n==3 and again.credited[1]=="toy"and s.days.eggs.toy==1 and s.days.eggs.paint==1,"replays day 3, eggs kept")
			assert(Days.betaSet(s,0,"100")and s.days==nil)
		end)
		test("fuzz: read never errors, the written form always reads clean",function()
			local junk={nil,true,"x",-1,0,1.5,1e12,0/0,{},{1},"100","999999999999"}
			for i=1,400 do
				local raw={v=junk[i%#junk+1],n=junk[(i*3)%#junk+1],day=junk[(i*5)%#junk+1],paid=junk[(i*7)%#junk+1],
					eggs=if i%4==0 then junk[i%#junk+1]else {toy=junk[(i*11)%#junk+1],paint=junk[(i*13)%#junk+1]}}
				local s={days=if i%17==0 then "junk"else raw,stamps=junk[(i*2)%#junk+1]}
				local okR=pcall(Days.read,s,"100",s.stamps)
				assert(okR,"read errored on case "..i)
				Days.ensure(s,"100",if type(s.stamps)=="number"then s.stamps else 0)
				assert(not Days.read(s,"100").repaired,"the written form reads clean, case "..i)
				Days.tick(s,{day="101"})
				local v=Days.read(s,"101")
				assert(v.n>=1 and v.eggs.toy>=0 and v.eggs.paint>=0)
			end
		end)
		test("DaysHost: DayCount's value and fields (first, veteran, day; credited; gap bucket)",function()
			local value,fields=Host.event({n=1,created=true,veteran=false,credited={}})
			assert(value==1 and fields[1]=="first"and fields[2]=="none"and fields[3]=="none")
			value,fields=Host.event({n=8,created=true,veteran=true,credited={}})
			assert(value==8 and fields[1]=="veteran")
			value,fields=Host.event({n=3,created=false,credited={"toy"},gap=1})
			assert(fields[1]=="day"and fields[2]=="toy"and fields[3]=="1d")
			assert(Host.gapBucket(2)=="2d"and Host.gapBucket(5)=="3-6d"and Host.gapBucket(30)=="7d+")
		end)

		-- ── The switches ──────────────────────────────────────────────────────────────────────────────────────────────
		test("switches: nestpal and days appended, attributes, keys, default on; explicit false is off",function()
			local n=table.find(Onboard.Features,"comeback")
			assert(Onboard.Features[n-5]=="nestpal"and Onboard.Features[n-4]=="days","slice 7 appends invitedby, invite and dailybeat after them; Comeback appends comeback")
			assert(Onboard.Attributes.nestpal=="Onboard_nestPal"and Onboard.Attributes.days=="Onboard_days")
			assert(Onboard.Keys.nestpal=="onboard_nestpal"and Onboard.Keys.days=="onboard_days")
			assert(Onboard.Defaults.nestpal==true and Onboard.Defaults.days==true)
			assert(Onboard.resolve(nil,nil,true,"days")==true and Onboard.resolve(false,nil,true,"days")==false)
			assert(Onboard.resolve(nil,nil,true,"nestpal")==true and Onboard.resolve(false,nil,true,"nestpal")==false)
			assert(Onboard.inject(env()))
			assert(Onboard.on("days")and Onboard.on("nestpal"))
			assert(Onboard.inject(env({days=false,nestpal=false})))
			assert(not Onboard.on("days")and not Onboard.on("nestpal"))
		end)

		-- ── Hatching: the day tick and the stamp ──────────────────────────────────────────────────────────────────────
		test("daysTick: a brand-new save's first record, AlreadyToday the same day, a rejoin the same day writes nothing",function()
			Onboard.inject(env())
			local h,db,c=fresh()
			local okT,why,info=H.daysTick(h)
			assert(okT,tostring(why))
			assert(info.created and info.n==1 and saved(db).days.n==1 and saved(db).days.day==today(c))
			assert(H.public(h).days.ticked==true and H.public(h).days.n==1)
			local writes=c.writes
			local okA,whyA=H.daysTick(h)
			assert(not okA and whyA=="AlreadyToday"and c.writes==writes)
			h=later(h,db,c,0)
			writes=c.writes
			local okR,whyR=H.daysTick(h)
			assert(not okR and whyR=="AlreadyToday"and c.writes==writes,"a rejoin the same day")
			assert(H.public(h).days.ticked==false,"no pop on the rejoin")
			h=later(h,db,c,1)
			local okN,_,infoN=H.daysTick(h)
			assert(okN and infoN.n==2 and infoN.gap==1)
			h=later(h,db,c,3)
			assert(H.daysTick(h))
			assert(H.public(h).days.missed==true,"a gap of 2+ days: I missed you")
		end)
		test("daysTick: a veteran's first record is backfilled from the stamps, passed milestones closed unpaid",function()
			Onboard.inject(env())
			local h,db=fresh({stamps=9})
			local _,_,info=H.daysTick(h)
			assert(info.created and info.veteran and info.n==9)
			assert(saved(db).days.eggs.toy==0 and saved(db).days.eggs.paint==0,"never paid for a passed milestone")
		end)
		test("daysTick refuses DayChanged when the game day moves inside the write; Off when the switch is off",function()
			Onboard.inject(env())
			local h,db,c=fresh()
			-- 50 s before the game day turns over; the write lands 100 s later, in the next game day
			local boundary=c.now
			while Daily.dayOf(boundary)==today(c)do boundary+=30 end
			c.now=boundary-250
			h=later(h,db,c,0)
			local adapter=h.adapter
			local update=adapter.update
			local moved=false
			adapter.update=function(key,transform)
				if not moved then moved=true;c.now+=100 end
				return update(key,transform)
			end
			local okD,whyD=H.daysTick(h)
			assert(not okD and whyD=="DayChanged"and saved(db).days==nil,tostring(whyD))
			adapter.update=update
			h=later(h,db,c,0)
			Onboard.inject(env({days=false}))
			local okO,whyO=H.daysTick(h)
			assert(not okO and whyO=="Off"and saved(db).days==nil)
			assert(H.public(h).days==nil,"no snapshot key while off")
		end)
		test("the stamp creates the record (the one ensure) and stamp seven banks the Paint Egg before any tick",function()
			Onboard.inject(env())
			local h,db,c=fresh({stamps=6,dailyClaimDay="0"})
			assert(stamp(h,c))
			local d=saved(db).days
			assert(d and d.n==6 and d.day==today(c),"ensure with the stamps before")
			assert(d.eggs.paint==1 and bit32.band(d.paid,Days.Bits.paint7)~=0,"stamp seven's Paint Egg")
			local okT,whyT=H.daysTick(h)
			assert(not okT and whyT=="AlreadyToday","the stamp wrote today")
			assert(H.public(h).days.stampEgg==false)
			h=later(h,db,c,1)
			local _,_,info=H.daysTick(h)
			assert(info.n==7 and #info.credited==0 and saved(db).days.eggs.paint==1,"day 7 pays nothing more")
		end)
		test("switch off: the stamp, the tick and the snapshot are exactly today's (no days field)",function()
			Onboard.inject(env({days=false,nestpal=false}))
			local h,db,c=fresh({stamps=6,dailyClaimDay="0"})
			assert(stamp(h,c))
			assert(saved(db).days==nil and saved(db).stamps==7)
			assert(H.public(h).days==nil)
		end)

		-- ── The rack's "days" bank ────────────────────────────────────────────────────────────────────────────────────
		local function rackOn()Rack.inject({flags={DailyRack=true},studio=true,toydaily=true})end
		local serial=0
		local function ask(h,egg,overrides)
			local rack=H.public(h).rack
			local view=if egg=="toy"then rack.toyEgg else rack[egg]
			serial+=1
			local r={requestId="r6-"..serial,petId="pip",day=rack.day,price=view.price,mode=view.mode,poolKey=view.poolKey}
			for k,v in pairs(overrides or {})do r[k]=v end
			return r,view
		end
		test("the days bank: a free Toy or Paint Egg spends one banked egg and no Stars; replay never spends twice; src on last",function()
			Onboard.inject(env());rackOn()
			local h,db=fresh({days={v=1,n=7,day="1",paid=3,eggs={toy=1,paint=1}}})
			local r=ask(h,"toy",{free=true,price=0,bank="days"})
			local okB,why,record=H.rackEgg(h,"toy",r)
			assert(okB and why=="Saved",tostring(why))
			assert(h.state.nectar==5000 and saved(db).days.eggs.toy==0,"no Stars, the bank down by one")
			assert(record.src=="days"and h.state.rack.last.src=="days"and record.free==true)
			local again,whyA=H.rackEgg(h,"toy",r)
			assert(again and whyA=="AlreadySaved"and saved(db).days.eggs.toy==0,"replay")
			local okP=H.rackEgg(h,"paint",(ask(h,"paint",{free=true,price=0,bank="days"})))
			assert(okP and saved(db).days.eggs.paint==0)
			local okE,whyE=H.rackEgg(h,"paint",(ask(h,"paint",{free=true,price=0,bank="days"})))
			assert(not okE and whyE=="NoFreeEgg"and h.state.nectar==5000,tostring(whyE))
		end)
		test("the days bank refuses another egg, a price, and keeps the weekly Daily egg's bank apart; the digest binds the bank",function()
			Onboard.inject(env());rackOn()
			local h,db=fresh({days={v=1,n=7,day="1",paid=3,eggs={toy=1,paint=1}},deckDailyEggs=0})
			local okD,whyD=H.rackEgg(h,"deck",(ask(h,"deck",{free=true,price=0,bank="days"})))
			assert(not okD and whyD=="InvalidRack")
			local okP,whyP=H.rackEgg(h,"toy",(ask(h,"toy",{free=true,bank="days"})))
			assert(not okP and whyP=="InvalidRack","free at a price")
			local okT,whyT=H.rackEgg(h,"toy",(ask(h,"toy",{free=true,price=0})))
			assert(not okT and whyT=="InvalidRack","no bank: the weekly Daily egg is the Paint Egg only")
			assert(saved(db).days.eggs.toy==1 and saved(db).days.eggs.paint==1)
			-- the same op with another bank is a different digest (OperationConflict or refused, never a spend)
			local r=ask(h,"paint",{free=true,price=0,bank="days"})
			assert(H.rackEgg(h,"paint",r))
			local r2=copy(r);r2.bank=nil
			local okC=H.rackEgg(h,"paint",r2)
			assert(saved(db).days.eggs.paint==0 and(saved(db).deckDailyEggs or 0)==0,"one spend, from the days bank")
			assert(okC==true or okC==false)
		end)
		test("days off: a banked egg can still be spent (never stranded); none banked is NotReady",function()
			Onboard.inject(env({days=false}));rackOn()
			local h,db=fresh({days={v=1,n=3,day="1",paid=1,eggs={toy=1,paint=0}}})
			assert(H.rackEgg(h,"toy",(ask(h,"toy",{free=true,price=0,bank="days"}))))
			assert(saved(db).days.eggs.toy==0)
			local okN,whyN=H.rackEgg(h,"paint",(ask(h,"paint",{free=true,price=0,bank="days"})))
			assert(not okN and whyN=="NotReady",tostring(whyN))
		end)

		-- ── The night-one pal ─────────────────────────────────────────────────────────────────────────────────────────
		Earned.enabled=function(petId)return petId=="blip"end
		test("land: the first egg holds the pal (nestpal on, n == 0, not owned); the snapshot never names it",function()
			Onboard.inject(env())
			local h,db,c=fresh()
			assert(H.nestLand(h,"l1","pip",true))
			assert(saved(db).nest.gift=="pet:blip")
			local pub=H.public(h).nest
			assert(pub.gift.kind=="pet"and pub.gift.item==nil and pub.gift.stars==10)
			assert(NestState.holdsPal(h.state,"blip",c.now))
		end)
		test("land: today's pick with the switch off, with the Bunny owned, on a later egg, or SecondPet off",function()
			Onboard.inject(env())
			local h,db=fresh()
			assert(H.nestLand(h,"l1","pip",false))
			assert(saved(db).nest.gift~="pet:blip","pal not asked")
			h,db=fresh({inventoryMask=bit32.bor(Eggs.mask({"pip"}),Eggs.bit("blip"))})
			assert(H.nestLand(h,"l1","pip",true))
			assert(saved(db).nest.gift~="pet:blip","already owns the Bunny")
			h,db=fresh({nest={n=2}})
			assert(H.nestLand(h,"l1","pip",true))
			assert(saved(db).nest.gift~="pet:blip","a later egg")
			Earned.enabled=function()return false end
			h,db=fresh()
			assert(H.nestLand(h,"l1","pip",true))
			assert(saved(db).nest.gift~="pet:blip","SecondPet off")
			Earned.enabled=function(petId)return petId=="blip"end
		end)
		test("claim: the pal pays its 10 Stars once and sets the ownership bit; a replay never pays twice",function()
			Onboard.inject(env())
			local h,db,c=fresh()
			local tuckWas=NestState.tuckClock
			NestState.tuckClock=false
			assert(H.nestLand(h,"l1","pip",true))
			c.now+=Nest.Seconds+1;saved(db).lease.expiresAt=c.now+H.LeaseSeconds
			local nectar=h.state.nectar
			assert(H.nestClaim(h,"c1","pip"))
			assert(Eggs.isOwned(h.state.inventoryMask,"blip"),"the Bunny is owned")
			assert(h.state.nectar==nectar+10,"10 Stars")
			local receipt=H.nestReceipt(h,"c1")
			assert(receipt.kind=="pet"and receipt.item=="blip")
			assert(H.nestClaim(h,"c1","pip"))
			assert(h.state.nectar==nectar+10,"once")
			assert(saved(db).nest.gift~="pet:blip","the next egg is a normal pick")
			NestState.tuckClock=tuckWas
		end)
		test("resolve: a stored pal no longer givable (adopted, the 7th stamp) falls back to the hat row's own pick",function()
			Onboard.inject(env())
			local h,db,c=fresh()
			assert(H.nestLand(h,"l1","pip",true))
			local state=h.state
			state.inventoryMask=bit32.bor(state.inventoryMask,Eggs.bit("blip"))
			local gift=NestState.resolve(state,NestState.read(state,c.now))
			assert(gift.kind~="pet"and gift.stars>=10,"the hat (or its Stars)")
			assert(not NestState.holdsPal(state,"blip",c.now))
		end)
		test("adopt: refused InNest while the egg holds the pal; the Stars untouched",function()
			Onboard.inject(env())
			local h,db=fresh()
			assert(H.nestLand(h,"l1","pip",true))
			local nectar=h.state.nectar
			local okA,whyA=H.adoptPet(h,"a1","blip",Earned.Rules.blip.stars)
			assert(not okA and whyA=="InNest"and h.state.nectar==nectar,tostring(whyA))
			assert(not Eggs.isOwned(saved(db).inventoryMask,"blip"))
		end)
		test("code review 2: the InNest guard only while the nest runs (switch off or halted: the adopt goes through)",function()
			for _,mode in ipairs({"off","halted"})do
				Onboard.inject(env())
				local h,db=fresh()
				assert(H.nestLand(h,"l1","pip",true))
				local haltedWas=NestState.halted
				if mode=="off"then Onboard.inject(env({nest=false}))else NestState.halted=true end
				local nectar=h.state.nectar
				local okA,whyA=H.adoptPet(h,"a-"..mode,"blip",Earned.Rules.blip.stars)
				NestState.halted=haltedWas
				assert(okA and whyA=="Saved",mode..": "..tostring(whyA))
				assert(Eggs.isOwned(saved(db).inventoryMask,"blip")and h.state.nectar==nectar-Earned.Rules.blip.stars,mode)
			end
			Onboard.inject(env())
		end)
		test("code review 2: the adopt reply's InNest has its own kid-readable line",function()
			local line=require(Shared.UICopy).get("companions.adopt.inNest")
			assert(type(line)=="string"and string.find(line,"Bonus Egg",1,true),line)
		end)
		test("betaNestReady and betaDays are refused on the live place",function()
			local Places=require(Shared.Places)
			local h=fresh()
			assert(select(2,H.betaNestReady(h,{place=Places.Live,studio=true}))=="BetaOnly")
			assert(select(2,H.betaDays(h,3,{place=Places.Live,studio=true}))=="BetaOnly")
			assert(H.betaDays(h,3,{place=Places.Beta,studio=false}))
			assert(h.state.days.n==3)
		end)
	end)
	Earned.enabled=earnedWas
	Onboard.inject(nil)
	Rack.inject(nil)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
