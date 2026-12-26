-- Weekly Daily egg (Fable WEEKLY-DAILY-EGG "Revised 12-03"; DeckDailyEggState, HatchProgress.award / rackEgg,
-- RackState.apply's free mode): a Daily finished (win or miss) counts its game day once, in the award's own write, by the
-- round's quest week; a quit or a plain round does not; a new week resets the days and keeps the bank; the 5th day banks
-- one free Paint Egg in that same write, never past 3; the free pull refuses with none banked, spends one and no Stars;
-- a malformed field grants nothing and never blocks the payout; the switch off writes nothing; the beta-only test
-- commands. Offline: scripts/run_dash_server_specs.py.
return function(server)
	local H=require(server.HatchProgress)
	local E=require(server.DeckDailyEggState)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Rack=require(Shared.DailyRack)
	local P=require(Shared.PaintRack)
	local D=require(Shared.DeckDaily)
	local Q=require(Shared.QuestRotation)
	local Daily=require(Shared.DailyContracts)
	local Places=require(Shared.Places)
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
	local function on()assert(Rack.inject({flags={DailyRack=true},studio=true}),"inject needs Studio (or the offline mocks)")end
	local fixtures=0
	local function adapterFor(db,c)
		return {now=function()return c.now end,guid=function()c.serial+=1;return c.prefix..c.serial end,
			random=function()return c.unit or .5 end,wait=function()end,
			update=function(key,transform)
				c.writes+=1
				local value=transform(copy(db[key]))
				if value then db[key]=copy(value)end
				return copy(value)
			end}
	end
	-- A rejoin `days` game days later (0: the same day), with `changes` written onto the save first.
	local function later(h,db,c,days,changes)
		H.release(h);c.now+=200+(days or 0)*86400
		local saved=db.player_1.hatching
		saved.lease.expiresAt=0
		for k,v in pairs(changes or {})do saved[k]=copy(v)end
		local again=H.load(1,{},adapterFor(db,c));assert(again.status=="Ready","rejoin "..tostring(again.status))
		again.restricted=false;again.lookAvailable=true
		return again
	end
	local function fresh(changes)
		fixtures+=1
		-- a Monday's 06:00 UTC game day + 1 h, so a few days later is still the same quest week
		local db,c={},{now=1795410000+3600,serial=0,writes=0,prefix="dde_"..fixtures.."_"}
		local h=H.load(1,{},adapterFor(db,c));assert(h.status=="Ready","fixture "..tostring(h.status))
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		local base={nectar=5000}
		for k,v in pairs(changes or {})do base[k]=v end
		return later(h,db,c,0,base),db,c
	end
	local function today(c)return Daily.dayOf(c.now)end
	local function week(c)return Q.week(tonumber(today(c)))end
	local function summary(c,f)
		local s={family="pip",day=tostring(today(c)),success=true,clean=false,score=900,chain=3,clears=0,drops=36,
			heat="medium",maxTier=5,goalsMet=2,templateId="bank_pair",merges=10,itemsUsed=0,daily=true}
		for k,v in pairs(f or {})do s[k]=v end
		return s
	end
	-- One finished round: the Daily by default (a win, 6 Stars); `miss` = a missed Daily (0 Stars).
	local function finish(h,c,f,miss)
		local s=summary(c,f)
		local amount=6
		if miss then s.success=false;s.drops=30;s.goalsMet=0;amount=0 end
		local ok,why=H.award(h,h.state.lastAwardSeq+1,amount,s,{})
		assert(ok,"award "..tostring(why))
		return H.public(h).lastRunReward
	end
	local serial=0
	local function ask(h,overrides)
		local rack=H.public(h).rack
		local view=rack.paint
		serial+=1
		local r={requestId="dde-"..serial,petId="pip",day=rack.day,price=view.price,mode=view.mode,poolKey=view.poolKey}
		for k,v in pairs(overrides or {})do r[k]=v end
		return r,view
	end

	local ok,problem=pcall(function()
	test("the switch and the numbers: 5 days, a bank of 3, the quest week",function()
		assert(D.EggDays==5 and D.EggBank==3 and E.Days==5 and E.Bank==3)
		assert(E.parse("/dailyegg")=="week"and E.parse(" /DailyEgg bank ")=="bank"and E.parse("/dailyeggs")==nil and E.parse("/dailyegg x")==nil)
		local _,_,c=fresh()
		assert(Q.week(tonumber(today(c)))==(tonumber(today(c))+3)//7)
	end)

	test("a day counts once: the first Daily finished today, in the award's write; the snapshot follows",function()
		on();E.override=true
		local h,db,c=fresh()
		local p=H.public(h).dailyEgg
		assert(p and p.days==0 and p.need==5 and p.granted==false and p.banked==0,"an empty week")
		local r=finish(h,c)
		assert(r.dailyBonus==3,"the +3 stays")
		assert(r.dailyEgg and r.dailyEgg.days==1 and r.dailyEgg.need==5 and r.dailyEgg.earned==false and r.dailyEgg.banked==0)
		local saved=db.player_1.hatching
		assert(saved.deckDailyWeek.week==tostring(week(c))and saved.deckDailyWeek.days==1 and saved.deckDailyWeek.granted==false)
		assert(saved.deckDailyEggs==nil,"no bank written before an egg")
		assert(saved.deckDailyDay==tostring(today(c)),"the same write as the +3")
		local r2=finish(h,c)
		assert(r2.dailyBonus==nil and r2.dailyEgg==nil and db.player_1.hatching.deckDailyWeek.days==1,"another try today adds nothing")
		assert(H.public(h).dailyEgg.days==1)
		h=later(h,db,c,1)
		assert(finish(h,c).dailyEgg.days==2 and H.public(h).dailyEgg.days==2,"the next day counts")
		E.override=nil
	end)

	-- Deck v2 learn 3 (Fable DECK-V2-LEARN, FeatureFlags.DeckLearn): the picker's NEW! sticker reads `dailyPlayed`.
	test("deck v2 learn: dailyPlayed is false until a Daily is finished (win or miss), then true for good; a plain round leaves it",function()
		on();E.override=true
		local Flags=require(Shared.FeatureFlags)
		assert(Flags.DeckLearn==true and Flags.DeckDaily==true,"both switches on in this build")
		local h,db,c=fresh()
		assert(H.public(h).dailyPlayed==false,"a fresh save: never played")
		assert(H.award(h,h.state.lastAwardSeq+1,6,summary(c,{daily=false,drops=24}),{}))
		assert(H.public(h).dailyPlayed==false,"a plain round is not a Daily")
		finish(h,c,nil,true)
		assert(H.public(h).dailyPlayed==true,"a missed Daily counts: it was played to its end")
		h=later(h,db,c,9)
		assert(H.public(h).dailyPlayed==true,"remembered across a rejoin and a new week")
		local week=fresh({deckDailyWeek={week="1",days=1,granted=false}})
		assert(H.public(week).dailyPlayed==true,"an egg week alone says so too")
		E.override=nil
	end)

	test("a quit does not count (no payout); a plain round does not count",function()
		on();E.override=true
		local h,db,c=fresh()
		-- a quit or an abandoned round never reaches the award: nothing is written
		assert(db.player_1.hatching.deckDailyWeek==nil)
		local plain=summary(c,{daily=false,drops=24})
		assert(H.award(h,h.state.lastAwardSeq+1,6,plain,{}))
		assert(H.public(h).lastRunReward.dailyEgg==nil and db.player_1.hatching.deckDailyWeek==nil,"a plain round")
		assert(H.award(h,h.state.lastAwardSeq+1,0,nil,{}))
		assert(db.player_1.hatching.deckDailyWeek==nil,"a round with no summary")
		assert(H.public(h).dailyEgg.days==0)
		E.override=nil
	end)

	test("a miss counts (finished, not won)",function()
		on();E.override=true
		local h,db,c=fresh()
		local r=finish(h,c,nil,true)
		assert(r.dailyBonus==3 and r.dailyEgg.days==1 and db.player_1.hatching.deckDailyWeek.days==1)
		E.override=nil
	end)

	test("a new week resets the days and keeps the bank; a stored newer week is never reset backwards",function()
		on();E.override=true
		local h,db,c=fresh()
		h=later(h,db,c,0,{deckDailyEggs=2,deckDailyWeek={week=tostring(week(c)-1),days=4,granted=true,extra="kept?"}})
		local r=finish(h,c)
		local w=db.player_1.hatching.deckDailyWeek
		assert(w.week==tostring(week(c))and w.days==1 and w.granted==false and w.extra==nil,"a fresh week")
		assert(db.player_1.hatching.deckDailyEggs==2 and r.dailyEgg.banked==2,"the bank stays")
		-- the same week keeps a newer build's unknown keys
		h=later(h,db,c,1,{deckDailyWeek={week=tostring(week(c)),days=1,granted=false,extra="kept"}})
		finish(h,c)
		assert(db.player_1.hatching.deckDailyWeek.extra=="kept"and db.player_1.hatching.deckDailyWeek.days==2)
		-- a newer stored week (another server's clock): skip, never backwards
		local newer={week=tostring(week(c)+1),days=3,granted=true}
		h=later(h,db,c,1,{deckDailyWeek=newer})
		local r3=finish(h,c)
		assert(r3.dailyBonus==3 and r3.dailyEgg==nil and same(db.player_1.hatching.deckDailyWeek,newer),"untouched")
		-- the snapshot reads another week as 0 days
		local p=H.public(h).dailyEgg
		assert(p.days==0 and p.granted==false and p.banked==2)
		E.override=nil
	end)

	test("the 5th day banks one egg in the same write as the payout; once a week",function()
		on();E.override=true
		local h,db,c=fresh()
		h=later(h,db,c,0,{deckDailyWeek={week=tostring(week(c)),days=4,granted=false}})
		local writes,nectar=c.writes,h.state.nectar
		local r=finish(h,c)
		assert(c.writes==writes+1,"one write ("..(c.writes-writes)..")")
		local saved=db.player_1.hatching
		assert(r.dailyEgg.days==5 and r.dailyEgg.earned==true and r.dailyEgg.banked==1 and r.dailyEgg.week==week(c),"the award's own week")
		assert(saved.deckDailyEggs==1 and saved.deckDailyWeek.days==5 and saved.deckDailyWeek.granted==true and saved.deckDailyWeek.earned==tostring(today(c)))
		assert(saved.nectar==nectar+r.total and r.dailyBonus==3,"the payout in that write")
		local p=H.public(h).dailyEgg
		assert(p.days==5 and p.granted==true and p.banked==1)
		h=later(h,db,c,1)
		local r2=finish(h,c)
		assert(r2.dailyEgg.days==5 and r2.dailyEgg.earned==false and db.player_1.hatching.deckDailyEggs==1,"a 6th day adds nothing")
		E.override=nil
	end)

	test("the bank stops at 3: the 5th day does not latch `granted`, so a later day with room banks it",function()
		on();E.override=true
		local h,db,c=fresh()
		h=later(h,db,c,0,{deckDailyEggs=3,deckDailyWeek={week=tostring(week(c)),days=4,granted=false}})
		local r=finish(h,c)
		assert(r.dailyEgg.days==5 and r.dailyEgg.earned==false and r.dailyEgg.banked==3)
		assert(db.player_1.hatching.deckDailyEggs==3 and db.player_1.hatching.deckDailyWeek.granted==false)
		h=later(h,db,c,1,{deckDailyEggs=2})
		local r2=finish(h,c)
		assert(r2.dailyEgg.earned==true and db.player_1.hatching.deckDailyEggs==3 and db.player_1.hatching.deckDailyWeek.granted==true)
		E.override=nil
	end)

	test("the free pull: refused with none banked, never another egg or a price, no Stars",function()
		on();E.override=true
		local h=fresh()
		local r=ask(h,{free=true,price=0})
		local okB,why=H.rackEgg(h,"paint",r)
		assert(not okB and why=="NoFreeEgg"and h.state.nectar==5000 and h.state.rack==nil,tostring(why))
		local okP,whyP=H.rackEgg(h,"paint",(ask(h,{free=true})))
		assert(not okP and whyP=="InvalidRack","free at a price")
		local okD,whyD=H.rackEgg(h,"deck",(ask(h,{free=true,price=0})))
		assert(not okD and whyD=="InvalidRack","only the Paint Egg")
		-- a price-0 request without `free` is the old server's answer: PriceChanged, nothing charged
		local okO,whyO=H.rackEgg(h,"paint",(ask(h,{price=0})))
		assert(not okO and whyO=="PriceChanged"and h.state.nectar==5000)
		E.override=nil
	end)

	test("the free pull spends one banked egg and no Stars; a replay never spends twice; the rack's own refusals keep it",function()
		on();E.override=true
		local h,db,c=fresh({deckDailyEggs=2})
		local r=ask(h,{free=true,price=0})
		local okB,why,record=H.rackEgg(h,"paint",r)
		assert(okB and why=="Saved",tostring(why))
		assert(h.state.nectar==5000 and db.player_1.hatching.nectar==5000,"no Stars")
		assert(db.player_1.hatching.deckDailyEggs==1 and H.public(h).dailyEgg.banked==1,"the bank down by 1")
		assert(record.egg=="paint"and h.state.rack.last.op==r.requestId,"the reveal's record")
		assert(record.free==true and h.state.rack.last.free==true,"the committed pull says free (the server's label)")
		local owned=P.owned(h.state)
		assert(owned.colours[record.item]or owned.mats[record.item]or(type(h.state.charmUnlocks)=="table"),"the pick is owned")
		local again,whyAgain=H.rackEgg(h,"paint",r)
		assert(again and whyAgain=="AlreadySaved"and db.player_1.hatching.deckDailyEggs==1,"a replay")
		-- a bought one still charges
		local okP,whyP,paid=H.rackEgg(h,"paint",(ask(h)))
		assert(okP and whyP=="Saved"and h.state.nectar==5000-P.Price and db.player_1.hatching.deckDailyEggs==1)
		assert(paid.free==nil and h.state.rack.last.free==nil,"a bought one is never labelled free")
		-- RackDone: the egg stays banked
		h=later(h,db,c,0,{nectar=100000})
		for i=1,80 do
			local q,view=ask(h)
			if view.rest then break end
			assert(H.rackEgg(h,"paint",q))
			assert(i<80,"the egg never rested")
		end
		local okR,whyR=H.rackEgg(h,"paint",(ask(h,{free=true,price=0})))
		assert(not okR and whyR=="RackDone"and db.player_1.hatching.deckDailyEggs==1,tostring(whyR))
		E.override=nil
	end)

	test("a malformed field grants nothing, is never written over, and never blocks the payout or the free pull's refusal",function()
		on();E.override=true
		for _,bad in ipairs({{deckDailyEggs="x"},{deckDailyEggs=-1},{deckDailyEggs=1.5},{deckDailyWeek={week={},days=1,granted=false}},
			{deckDailyWeek={week="99999999",days=9,granted=false}},{deckDailyWeek="w"},{deckDailyWeek={week="99999999",days=1}}})do
			local h,db,c=fresh(bad)
			if bad.deckDailyWeek==nil then
				h=later(h,db,c,0,{deckDailyWeek={week=tostring(week(c)),days=4,granted=false}})
			end
			local nectar=h.state.nectar
			local r=finish(h,c)
			assert(r.dailyBonus==3 and h.state.nectar==nectar+r.total,"the payout")
			assert(r.dailyEgg==nil,"nothing counted")
			for k,v in pairs(bad)do assert(same(db.player_1.hatching[k],v),"never written over: "..k)end
			local okB,why=H.rackEgg(h,"paint",(ask(h,{free=true,price=0})))
			if bad.deckDailyEggs~=nil then assert(not okB and why=="NoFreeEgg",tostring(why))end
			local pub=H.public(h).dailyEgg
			if bad.deckDailyWeek~=nil then assert(pub.days==0 and pub.granted==false,"a malformed week reads as none")
			else assert(pub.banked==0,"a malformed bank reads as none")end
		end
		E.override=nil
	end)

	test("a malformed week record is replaced by a round in a later week than it names; the same week keeps it; the bank stays",function()
		on();E.override=true
		for _,stale in ipairs({function(w)return {week=tostring(w-1),days=9,granted=false}end,function(w)return {week=w-2,days=1,granted=false}end,
			function(w)return {week=tostring(w-1),days=2}end})do
			local h,db,c=fresh()
			h=later(h,db,c,0,{deckDailyEggs=2,deckDailyWeek=stale(week(c))})
			local r=finish(h,c)
			local w=db.player_1.hatching.deckDailyWeek
			assert(r.dailyEgg and r.dailyEgg.days==1 and w.week==tostring(week(c))and w.days==1 and w.granted==false,"replaced")
			assert(db.player_1.hatching.deckDailyEggs==2,"the bank is its own field, untouched")
		end
		local h,db,c=fresh()
		local bad={week=tostring(week(c)),days=9,granted=false}
		h=later(h,db,c,0,{deckDailyWeek=bad})
		local r=finish(h,c)
		assert(r.dailyBonus==3 and r.dailyEgg==nil and same(db.player_1.hatching.deckDailyWeek,bad),"this week's broken record stays")
		E.override=nil
	end)

	test("the switch off writes nothing, publishes nothing and refuses the free pull",function()
		on();E.override=false
		local h,db,c=fresh({deckDailyEggs=1})
		local r=finish(h,c)
		assert(r.dailyBonus==3 and r.dailyEgg==nil)
		assert(db.player_1.hatching.deckDailyWeek==nil and db.player_1.hatching.deckDailyEggs==1)
		assert(H.public(h).dailyEgg==nil,"no snapshot key")
		local okB,why=H.rackEgg(h,"paint",(ask(h,{free=true,price=0})))
		assert(not okB and why=="NotReady"and db.player_1.hatching.deckDailyEggs==1)
		local okT,whyT=H.betaDailyEgg(h,"bank",{place=Places.Beta})
		assert(not okT and whyT=="NotReady")
		E.override=nil
	end)

	test("the test commands: beta place or Studio only, never live; 4 days with granted cleared, +1 banked up to 3",function()
		on();E.override=true
		local h,db,c=fresh()
		local okL,whyL=H.betaDailyEgg(h,"week",{place=Places.Live,studio=true});assert(not okL and whyL=="BetaOnly")
		local okX,whyX=H.betaDailyEgg(h,"week",{place=1,studio=false});assert(not okX and whyX=="BetaOnly")
		finish(h,c)
		assert(H.betaDailyEgg(h,"week",{place=Places.Beta}))
		local w=db.player_1.hatching.deckDailyWeek
		assert(w.days==4 and w.granted==false and w.week==tostring(week(c))and db.player_1.hatching.deckDailyDay==nil)
		local r=finish(h,c)
		assert(r.dailyEgg.earned==true and db.player_1.hatching.deckDailyEggs==1,"finish one more today")
		assert(H.betaDailyEgg(h,"bank",{place=Places.Beta}))
		assert(H.betaDailyEgg(h,"bank",{place=1,studio=true}))
		assert(db.player_1.hatching.deckDailyEggs==3)
		local okF,whyF=H.betaDailyEgg(h,"bank",{place=Places.Beta});assert(not okF and whyF=="BankFull")
		E.override=nil
	end)
	end)
	E.override=nil
	Rack.inject(nil)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
