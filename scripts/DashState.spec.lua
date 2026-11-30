-- Garden Dash save field (V3-DASH-BUILD-PLAN-2026-11-22, S6): repair per subfield, fail closed, the daily cap, clock
-- rollback, wallet cap, ribbons, cups, best and title. Pure tables only.
-- Usage (Server): require(ServerScriptService.Server.ZZSpecs.DashState)(ServerScriptService.Server)
return function(server)
	local S=require(server.DashState)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local DAY="19680"
	local function race(place,more)
		local r={kind="race",mode="fun",place=place or 1,us=35000000,inputs=12,seed=7,prize=true}
		for key,value in pairs(more or {})do r[key]=value end
		return r
	end
	local function trial(us,prize)return{kind="trial",mode="trial",place=1,us=us,inputs=9,seed=3,prize=prize~=false}end
	local function write(state,id,results,day)return S.apply(state,{id=id,results=results},day or DAY)end
	test("a first race: 2 Stars plus the place bonus (beta 66: 1st +3, 2nd +2, 3rd +1), one ribbon, a receipt and the proof",function()
		local pays={5,4,3,2,2,2,2,2}
		for place,id in ipairs({"gold","silver","bronze","green","green","green","green","green"})do
			local state={nectar=10}
			assert(S.payFor({place=place})==pays[place],"Beta (66): 1st 5, 2nd 4, 3rd 3, the rest 2")
			assert(write(state,"op"..place,{race(place)})and state.nectar==10+S.payFor({place=place})and state.dash.paid==1 and state.dash.day==DAY)
			assert(state.dash.ribbons[id]==1 and state.dash.weekRibbons==1,id)
			assert(S.committed(state,"op"..place)and not S.committed(state,"other"))
			local receipt=S.receipt(state,"op"..place)
			assert(receipt.stars==S.payFor({place=place})and receipt.balance==10+receipt.stars and receipt.place==place and receipt.seed==7 and S.receipt(state,"other")==nil)
		end
	end)
	test("five races a day are paid, the sixth is a ribbon and 0 Stars; the next day pays again",function()
		-- Beta (66): 2nd place pays 2 + 2
		local state={nectar=0}
		for i=1,7 do assert(write(state,"a"..i,{race(2)}))end
		assert(state.nectar==20 and state.dash.paid==5 and state.dash.ribbons.silver==7 and S.receipt(state,"a7").stars==0)
		assert(write(state,"b",{race(2)},"19681")and state.nectar==24 and state.dash.paid==1)
		-- one flight of places 1..8: the first five are paid (5+4+3+2+2), the receipt says so
		local batch={nectar=0}
		local eight={};for i=1,8 do eight[i]=race(i)end
		assert(write(batch,"c",eight)and batch.nectar==16 and S.receipt(batch,"c").stars==16)
	end)
	test("Beta (66) place bonus with the daily limit: five wins pay 25, a sixth pays 0 but still gets its ribbon",function()
		local state={nectar=0}
		for i=1,5 do assert(write(state,"w"..i,{race(1)})and S.receipt(state,"w"..i).stars==5)end
		assert(state.nectar==25 and state.dash.paid==5 and state.dash.ribbons.gold==5)
		assert(write(state,"w6",{race(1)})and state.nectar==25 and state.dash.paid==5 and S.receipt(state,"w6").stars==0)
		assert(state.dash.ribbons.gold==6 and state.dash.weekRibbons==6,"the sixth win still gets its ribbon")
		-- five wins in one flight: the receipt holds 25, the most it may (it survives a read)
		local batch={nectar=0}
		local six={};for i=1,6 do six[i]=race(1)end
		assert(write(batch,"b",six)and batch.nectar==25 and S.receipt(batch,"b").stars==25 and S.read(batch).receipt.stars==25)
		assert(batch.dash.ribbons.gold==6 and batch.dash.paid==5)
		local over={nectar=0,dash={day=DAY,paid=0,ribbons={},receipt={op="x",stars=26,balance=0}}}
		assert(S.read(over).receipt==nil,"no flight can pay more than 25")
	end)
	test("clock rollback: a later saved day is kept and still counts; it never starts again",function()
		local state={nectar=0,dash={day="19690",paid=4,ribbons={}}}
		for i=1,4 do assert(write(state,"r"..i,{race(1)}))end
		assert(state.nectar==5 and state.dash.day=="19690"and state.dash.paid==5)
	end)
	test("what does not pay: too few inputs, unfinished, too slow, prizes off, a Time Trial",function()
		for _,odd in ipairs({{inputs=2},{us="none"},{us=49000001},{prize=false}})do
			local r=race(1,odd);if odd.us=="none"then r.us=nil end
			local state={nectar=0};assert(write(state,"x",{r})and state.nectar==0 and state.dash.paid==0)
			local ribbon=S.ribbon(r)
			if odd.us=="none"then assert(ribbon=="green","an unfinished seated pet still gets the Finisher ribbon")
			elseif odd.us then assert(ribbon=="gold")
			else assert(ribbon==nil,"no ribbon for idle racers, none with prizes off")end
		end
		local slow=race(1,{us=49000000});local state={nectar=0};assert(write(state,"x",{slow})and state.nectar==5,"exactly 2x Gold still pays (1st: 2 + 3)")
		local banded=race(1,{mode="stats",band=1,us=55000000});state={nectar=0};assert(write(state,"x",{banded})and state.nectar==5)
		state={nectar=0};assert(write(state,"x",{trial(24000000)})and state.nectar==0 and state.dash.paid==0 and state.dash.cups==7)
	end)
	test("a full wallet pays 0 and stays valid",function()
		local state={nectar=S.Wallet-1};assert(write(state,"x",{race(1)})and state.nectar==S.Wallet-1 and S.receipt(state,"x").stars==0)
	end)
	test("cups OR together once each, best only improves; prizes off still keeps the best",function()
		local state={nectar=0}
		assert(write(state,"1",{trial(28500000)})and state.dash.cups==1 and S.best(state)==28500000)
		assert(write(state,"2",{trial(26000000)})and state.dash.cups==3 and S.best(state)==26000000)
		assert(write(state,"3",{trial(28900000)})and state.dash.cups==3 and S.best(state)==26000000)
		assert(write(state,"4",{trial(24000000,false)})and state.dash.cups==3 and S.best(state)==24000000)
		assert(S.pointless(state,trial(24000000,false))and not S.pointless(state,trial(24000000)),"the gold cup is still owed")
		assert(S.pointless(state,trial(27000000))and S.pointless(state,trial(nil))and S.pointless(state,race(1,{prize=false}))and not S.pointless(state,race(1)))
	end)
	test("a best belongs to its course: the first course's and any other's are ignored, kept and never block this one",function()
		local state={nectar=0,dash={day=DAY,paid=2,ribbons={gold=3},cups=3,best=20000000,trials={["1"]=21000000,["77"]=5}}}
		assert(S.best(state)==nil and S.public(state,DAY).best==nil and S.public(state,DAY).cups==3)
		assert(not S.pointless(state,trial(28000000,false)),"slower than another course's best is still a first time here")
		assert(write(state,"t1",{trial(28000000)})and S.best(state)==28000000 and S.public(state,DAY).best==28000000)
		assert(state.dash.best==20000000 and state.dash.trials["1"]==21000000 and state.dash.trials["77"]==5 and state.dash.trials[S.Course]==28000000)
		assert(state.dash.paid==2 and state.dash.ribbons.gold==3)
		assert(S.pointless(state,trial(28500000,false)))
		for _,odd in ipairs({"x",5,false,{[S.Course]="a"},{[S.Course]=0/0},{[S.Course]=-1},{[2]=9},{["02"]=9},{["1e0"]=9},{["1000"]=9}})do
			local bad={nectar=0,dash={day=DAY,paid=0,trials=odd}}
			assert(S.best(bad)==nil and S.read(bad).trials==nil and write(bad,"z",{trial(27000000)})and S.best(bad)==27000000)
		end
	end)
	test("the title is derived: five ribbons this week, gone on Monday",function()
		local state={nectar=0}
		for i=1,5 do assert(not S.public(state,DAY).title);assert(write(state,"t"..i,{race(8)}))end
		assert(S.public(state,DAY).title and S.marks(state,DAY).title)
		assert(not S.public(state,"19695").title and S.public(state,"19695").ribbons.green==5)
	end)
	test("malformed fields are repaired one by one and fail closed: a bad day or paid is five paid today",function()
		local bad={false,true,"x",5,0/0,math.huge,{},{1,2},{day=19680,paid=0},{day="19680"},{paid=0},{day="19680",paid=-1},{day="19680",paid=6},{day="019680",paid=0},{day="19680",paid=1.5},{day="19680",paid="0"}}
		for _,value in ipairs(bad)do
			local state={nectar=0,dash=value}
			assert(write(state,"m",{race(1)}),"never refuses a save")
			assert(state.nectar==0 and state.dash.paid==5 and state.dash.ribbons.gold==1)
			assert(write(state,"n",{race(1)},"19681")and state.nectar==5,"it recovers the next day")
		end
		local state={nectar=0,dash={day=DAY,paid=2,week="x",weekRibbons=3,ribbons={gold=-1,silver=4,bronze="x",green=0/0},cups=9,best=0/0,op={},receipt={op="x",stars=99},extra=1}}
		local read=S.read(state)
		assert(read.paid==2 and read.week==nil and read.weekRibbons==0 and read.ribbons.gold==0 and read.ribbons.silver==4 and read.ribbons.bronze==0 and read.ribbons.green==0)
		assert(read.cups==0 and read.best==nil and read.op==nil and read.receipt==nil and read.extra==nil)
		assert(S.read(nil).paid==0 and S.read({}).closed==nil)
		for _,odd in ipairs({1,"x",{},{dash=1}})do S.public(if type(odd)=="table"then odd else {},DAY)end
	end)
	test("results are checked before they are written; nothing malformed is ever applied",function()
		for _,odd in ipairs({{place=0},{place=9},{place=1.5},{inputs=-1},{inputs=0/0},{us=0},{us=120000001},{us=0/0},{seed=-1},{prize=1},{mode="stats"},{mode="stats",band=6},{mode="x"},{kind="x"},{kind="trial"}})do
			local state={nectar=0};assert(not write(state,"x",{race(1,odd)})and state.dash==nil and state.nectar==0)
		end
		local nine={};for i=1,9 do nine[i]=race(1)end
		for _,list in ipairs({{},nine,"x"})do assert(not S.apply({nectar=0},{id="x",results=list},DAY))end
		assert(not S.apply({nectar=0},{id="",results={race(1)}},DAY)and not S.apply({nectar=0/0},{id="x",results={race(1)}},DAY)and not S.apply({nectar=0},{id="x",results={race(1)}},"today"))
		assert(S.digest({race(1)})~=S.digest({race(2)})and S.digest({race(1)})==S.digest({race(1)}))
	end)
	test("the digest is 24 characters for any batch, and one changed field changes it",function()
		local worst={kind="race",mode="stats",band=5,place=8,us=120000000,inputs=1000000,seed=4294967295,prize=false}
		local seen={}
		for n=1,8 do
			local list={};for i=1,n do list[i]=table.clone(worst)end
			local d=S.digest(list);assert(#d==24 and not seen[d],d);seen[d]=true
			for key,value in pairs({kind="trial",mode="fun",band=4,place=7,us=119999999,inputs=999999,seed=4294967294,prize=true})do
				local keep=list[n][key];list[n][key]=value;local other=S.digest(list);assert(#other==24 and not seen[other],key);seen[other]=true;list[n][key]=keep
			end
			assert(S.digest(list)==d)
		end
	end)
	test("the owner's snapshot never carries the seed",function()
		local state={nectar=0};write(state,"x",{race(1)})
		local public=S.public(state,DAY);assert(public.last.stars==5 and public.last.seed==nil and public.seed==nil and public.paid==1 and public.limit==5)
	end)
	return{passed=#cases,cases=cases}
end
