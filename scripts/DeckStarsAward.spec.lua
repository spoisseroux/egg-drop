-- Deck v2 stars at the award (HatchProgress.award; architect review): a summary that carries `sharp` must pay exactly
-- the DeckStars reward recomputed from its own values (10 for three stamps, 8 for tidy-or-sharp, 6, 0); a forged Sharp
-- or a wrong amount is InvalidSummary before any write; an old summary (no `sharp`) pays 6 / 8 / 0 as today; the saved
-- receipt carries tidy and sharp. Isolated adapter; no DataStore. Offline: scripts/run_dash_server_specs.py.
return function(server)
	local H=require(server.HatchProgress)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Daily=require(Shared.DailyContracts)
	local Stars=require(Shared.DeckStars)
	local cases={}
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local function test(name,run)run();table.insert(cases,name)end
	local function fixture()
		local db,c={}, {now=1700000000,serial=0,writes=0}
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "op"..c.serial end,random=function()return .1 end,
			wait=function()end,update=function(key,transform)c.writes+=1;local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		local h=H.load(1,{rank=1},adapter);assert(h.status=="Ready")
		return h,c
	end
	local function summary(f)
		local s={family="pip",day=tostring(Daily.dayOf(1700000000)),success=true,clean=false,score=900,chain=3,clears=0,drops=24,
			heat="medium",maxTier=5,goalsMet=2,templateId="bank_pair",merges=10,itemsUsed=0}
		for k,v in pairs(f or {})do s[k]=v end
		return s
	end

	test("three stamps pay 10; tidy or sharp alone pay 8; the receipt keeps both stamps",function()
		local h=fixture()
		local s=summary({clean=true,score=1150,sharp=true})
		assert(H.award(h,1,10,s,{}))
		local r=H.public(h).lastRunReward
		assert(r.base==10 and r.tidy==true and r.sharp==true,"receipt "..tostring(r.base))
		assert(H.award(h,2,8,summary({clean=false,score=1150,sharp=true}),{}),"sharp, not tidy: 8")
		assert(H.public(h).lastRunReward.tidy==false and H.public(h).lastRunReward.sharp==true)
		assert(H.award(h,3,8,summary({clean=true,score=900,sharp=false}),{}),"tidy, not sharp: 8")
		assert(H.award(h,4,6,summary({sharp=false}),{}))
		assert(H.award(h,5,0,summary({success=false,drops=10,goalsMet=1,sharp=false}),{}))
	end)

	test("a forged Sharp, a wrong amount or Sharp on a loss is InvalidSummary before any write",function()
		local h,c=fixture()
		local writes=c.writes
		for _,bad in ipairs({
			{10,{clean=true,score=900,sharp=true}},   -- Sharp claimed, score short, no clear
			{8,{clean=true,score=1150,sharp=false}},  -- Sharp earned but denied: the amount is not 10
			{10,{clean=false,score=1150,sharp=true}}, -- not tidy: 8, not 10
			{6,{success=false,drops=10,sharp=true}},  -- Sharp on a loss
			{10,{clean=true,score=1150}},             -- no sharp field: today's rule (8 max)
			{8,{clean=true,score=1150,sharp="yes"}},
		})do
			local ok,reason=H.award(h,1,bad[1],summary(bad[2]),{})
			assert(not ok and(reason=="InvalidSummary"or reason=="InvalidReward"),"accepted "..tostring(bad[1]).." "..tostring(reason))
		end
		assert(c.writes==writes)
		assert(not H.award(h,1,12,summary({clean=true,score=1150,sharp=true}),{}),"never more than DeckStars.MaxReward")
	end)

	test("Hard needs the clear and the score; Medium takes either; an old summary pays as today",function()
		local h=fixture()
		assert(H.award(h,1,10,summary({heat="hard",clean=true,score=1300,clears=1,sharp=true}),{}))
		local ok,why=H.award(h,2,10,summary({heat="hard",clean=true,score=1300,clears=0,sharp=true}),{})
		assert(not ok and why=="InvalidSummary","Hard without a clear")
		assert(H.award(h,3,10,summary({heat="medium",clean=true,score=300,clears=1,sharp=true}),{}),"Medium by a clear")
		assert(H.award(h,4,8,summary({clean=true}),{}),"no sharp field: 8")
		assert(H.public(h).lastRunReward.tidy==true and H.public(h).lastRunReward.sharp==false)
		assert(Stars.MaxReward==10)
	end)

	return {passed=#cases,cases=cases}
end
