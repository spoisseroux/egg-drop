-- Deck v2 Daily (DeckDaily, DeckDailyBoard, HatchProgress daily rules; Fable DECK-V2-DESIGN C): the same layout and seed
-- for everyone on a game day; the board keeps each player's best of the day (never lowered, writes queued at most every
-- 30 s, a new day starts fresh); the Here list sorts best first; the award takes a 36-drop Daily and pays its +3 once a
-- game day. Pure / fake stores. Offline: scripts/run_dash_server_specs.py.
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local D=require(Shared.DeckDaily)
	local Board=require(server.DeckDailyBoard)
	local H=require(server.HatchProgress)
	local Daily=require(Shared.DailyContracts)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end

	test("the day decides the layout and seed; the same for every caller; Medium aim goals; 36 drops; unlock at 5",function()
		local t=1700000000
		local day=D.day(t)
		assert(tostring(day)==Daily.dayOf(t),"the game day (05:00 UTC rollover)")
		local a,b=D.descriptor(day,true),D.descriptor(day,true)
		assert(a.id==b.id and a.seed==b.seed and a.id==D.layout(day))
		assert(D.layout(day+1)~=D.layout(day),"tomorrow is another layout")
		assert(a.heat=="medium"and D.Budget==36 and D.FirstBonus==3)
		assert(not D.unlocked(4)and D.unlocked(5)and not D.unlocked(nil))
		local left=D.secondsLeft(t);assert(left>0 and left<=86400 and D.day(t+left)==day+1 and D.day(t+left-1)==day)
		assert(D.leftText(5*3600+10)=="5 h"and D.leftText(600)=="10 min"and D.leftText(5)=="<1 min")
		assert(D.storeName(day)=="DeckDaily_"..day and D.layout("x")==nil)
	end)

	test("the board: bests never lower, writes are queued and spaced, Here sorts best first, a new day starts fresh",function()
		local now=1700000000
		local writes={}
		local store={GetAsync=function(_,key)return if key=="7"then 500 else nil end,
			UpdateAsync=function(_,key,fn)writes[key]=fn(writes[key])end}
		local b=Board.new({store=function()return store end,now=function()return now end})
		assert(b:load(7,"Mika")==500)
		assert(not b:record(7,"Mika",400),"lower than today's best")
		assert(b:record(7,"Mika",720)and b:bestOf(7)==720)
		assert(b:record(8,"Ren",900))
		local old=task.spawn;task.spawn=function(f)f()end
		b:flush(now);assert(writes["7"]==720 and writes["8"]==900)
		assert(b:record(7,"Mika",800));b:flush(now+5);assert(writes["7"]==720,"spaced 30 s")
		b:flush(now+31);assert(writes["7"]==800)
		task.spawn=old
		local here=Board.hereList(b.best,{[7]="Mika",[8]="Ren",[9]="Ash"})
		assert(#here==2 and here[1].n=="Ren"and here[2].n=="Mika"and Board.placeOf(here,7)==2)
		assert(not b:record(7,"Mika",9999,D.day(now)-1),"yesterday's round never counts today")
		now+=86400;b:roll(now);assert(b:bestOf(7)==0,"a new day")
	end)

	test("the friends list: me and friends with a best today, best first",function()
		local bests={[1]=500,[2]=900,[3]=0,[4]=700,[99]=2000}
		local list=Board.friendsList(bests,1,"Me",{[2]="Ren",[3]="Ash",[4]="Kai",[1]="Dup"})
		assert(#list==3 and list[1].n=="Ren"and list[2].n=="Kai"and list[3].n=="Me","sorted, zero and strangers left out")
		assert(#Board.friendsList(bests,5,"New",{})==0,"no best today, no friends: empty")
		local many={};local names={}
		for i=10,40 do many[i]=i;names[i]="F"..i end
		assert(#Board.friendsList(many,1,"Me",names)==Board.HereSize,"capped")
	end)

	test("a friend's best is read from the store once per 5 minutes, never under budget",function()
		local reads,left=0,100
		local store={GetAsync=function(_,key)reads+=1;return if key=="42"then 1500 else nil end}
		local now=D.Epoch or 1_800_000_000
		local b=Board.new({store=function()return store end,now=function()return now end,budget=function()return left end})
		b:roll(now)
		assert(b:peek(42,now)==1500 and b:peek(43,now)==0 and reads==2)
		assert(b:peek(42,now+60)==1500 and b:peek(43,now+60)==0 and reads==2,"cached, a miss too")
		left=5;assert(b:peek(42,now+400)==1500 and reads==2,"low budget keeps the cached best")
		assert(b:peek(44,now+400)==0 and reads==2,"low budget: no read")
		left=100;b:record(42,"Kai",1800);assert(b:peek(42,now+400)==1800,"this server's best wins")
	end)

	test("the award takes a 36-drop Daily and pays the day's +3 once",function()
		local db,c={}, {now=1700000000,serial=0}
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "op"..c.serial end,random=function()return .1 end,
			wait=function()end,update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		local h=H.load(1,{rank=1},adapter);assert(h.status=="Ready")
		local function summary(f)
			local s={family="pip",day=tostring(Daily.dayOf(c.now)),success=true,clean=false,score=900,chain=3,clears=0,drops=36,
				heat="medium",maxTier=5,goalsMet=2,templateId="bank_pair",merges=10,itemsUsed=0,daily=true}
			for k,v in pairs(f or {})do s[k]=v end
			return s
		end
		local before=h.state.nectar
		assert(H.award(h,1,6,summary(),{}))
		local r=H.public(h).lastRunReward
		assert(r.dailyBonus==3 and r.daily==true and h.state.nectar==before+r.total and r.total==6+3,"first Daily: +3 ("..tostring(r.total)..")")
		assert(H.award(h,2,6,summary(),{}));assert(H.public(h).lastRunReward.dailyBonus==nil,"once a day")
		local plain=summary();plain.daily=nil
		local ok,why=H.award(h,3,6,plain,{});assert(not ok and why=="InvalidSummary","36 drops without daily")
		ok,why=H.award(h,3,6,summary({drops=24}),{});assert(not ok and why=="InvalidSummary","a won Daily is 36 drops")
		-- a save whose last Daily bonus was another day pays again (the lease would lapse over a real day in this fixture)
		h.state.deckDailyDay="1";db.player_1.hatching.deckDailyDay="1"
		assert(H.award(h,3,6,summary(),{}));assert(H.public(h).lastRunReward.dailyBonus==3,"the next day pays again")
	end)

	return {passed=#cases,cases=cases}
end
