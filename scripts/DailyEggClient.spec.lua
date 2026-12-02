-- Weekly Daily egg, the client half (Fable WEEKLY-DAILY-EGG "Revised 12-03"; RackShop's free Paint Egg, DailyEggPips,
-- ThingsPage's row): the free offer only with an egg banked, no gift chain egg waiting and the Paint Egg sellable; the
-- request at price 0 with free = true (never another egg); "Hatch free!" and its promise and "more" lines; RackDone and
-- ShelfFull keep their buttons with the wait / saved line and no offer; a stale bank (NoFreeEgg) refreshes; the press
-- picks the free pull only while it is offered; the pips' models and the text that fits; the Things to do row; every
-- copy key. Pure, no screen. Offline: scripts/run_dash_server_specs.py.
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Rack=require(client.RackShop)
	local Pips=require(client.DailyEggPips)
	local Page=require(client.ThingsPage)
	local P=require(Shared.PaintRack)
	local Daily=require(Shared.DailyRack)
	local Copy=require(Shared.UICopy)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local DAY=20430
	local function snapshot(o)
		o=o or {}
		local outfit=Daily.view("pip",DAY,{},"random")
		outfit.full=false
		local rack={day=DAY,price=Daily.Price,mode="random",broken=false,outfit=outfit,pets={pip=outfit}}
		local owned={colours={},mats={}}
		local paint=P.view(DAY,owned,"random",{"dot","ring","pebble"})
		paint.broken=false;paint.full=o.full==true;paint.owned=owned.colours;paint.mats=owned.mats;paint.worn={}
		if o.rest then paint.rest=true end
		rack.paint=paint
		return {nectar=o.nectar or 500,rack=rack,dailyEgg=o.dailyEgg}
	end
	local function egg(banked)return {days=2,need=5,granted=false,banked=banked}end

	test("the offer: an egg banked, no gift waiting, the Paint Egg sellable; never at RackDone or ShelfFull",function()
		assert(Rack.DailyTile=="paint")
		assert(Rack.dailyOffer(snapshot(),false)==nil and Rack.dailyBanked(snapshot())==0,"switch off: no key")
		assert(Rack.dailyOffer(snapshot({dailyEgg=egg(0)}),false)==nil,"none banked")
		assert(Rack.dailyOffer(snapshot({dailyEgg=egg(2)}),false)==2 and Rack.dailyTile(snapshot({dailyEgg=egg(2)}),false)=="paint")
		assert(Rack.dailyOffer(snapshot({dailyEgg=egg(1)}),true)==nil,"the gift chain goes first")
		assert(Rack.dailyOffer(snapshot({dailyEgg=egg(1),rest=true}),false)==nil and Rack.dailyBlock(snapshot({rest=true}))=="rest")
		assert(Rack.dailyOffer(snapshot({dailyEgg=egg(1),full=true}),false)==nil and Rack.dailyBlock(snapshot({full=true}))=="full")
		assert(Rack.dailyBanked({dailyEgg={banked="x"}})==0 and Rack.dailyBanked({dailyEgg={banked=1.5}})==0,"malformed reads 0")
		assert(Rack.dailyRow(snapshot({dailyEgg=egg(1)}),false)==Copy.get("deck.daily.egg.row"))
		assert(Rack.dailyRow(snapshot({dailyEgg=egg(1),rest=true}),false)==nil,"no row that leads to a refusal")
	end)

	test("the button: Hatch free! with its lines; the rest and full states keep theirs and add the wait / saved line",function()
		local a=Rack.action(snapshot({dailyEgg=egg(1),nectar=0}),"paint",false)
		assert(a.enabled and a.free and a.text==Copy.get("onbGift.shop.hatch")and a.short==nil,"free, even with no Stars")
		assert(a.promise==Copy.get("deck.daily.egg.from")and a.note==nil)
		local many=Rack.action(snapshot({dailyEgg=egg(3)}),"paint",false)
		assert(many.note==Copy.get("deck.daily.egg.more",{count=3}))
		local gifted=Rack.action(snapshot({dailyEgg=egg(1)}),"paint",true)
		assert(not gifted.free and gifted.text==Copy.get("rack.hatch",{count=P.Price}),"behind the gift: a bought one")
		local rest=Rack.action(snapshot({dailyEgg=egg(1),rest=true}),"paint",false)
		assert(not rest.enabled and rest.text==Copy.get("colours.egg.restButton")and rest.promise==Copy.get("deck.daily.egg.wait"))
		local full=Rack.action(snapshot({dailyEgg=egg(1),full=true}),"paint",false)
		assert(not full.enabled and full.text==Copy.get("colours.egg.fullButton")and full.promise==Copy.get("deck.daily.egg.saved"))
		assert(Rack.action(snapshot({dailyEgg=egg(0)}),"paint",false).free==nil,"none banked: as today")
		assert(Rack.action(snapshot({dailyEgg=egg(2)}),"outfit",false).free==nil,"only the Paint Egg")
	end)

	test("the request: price 0 with free = true for the Paint Egg only; the press picks it only while offered",function()
		local s=snapshot({dailyEgg=egg(1)})
		local r=Rack.request(s.rack,s.rack.paint,"id-1",false,"paint","pip",true)
		assert(r and r.free==true and r.price==0 and r.egg=="paint"and r.poolKey==s.rack.paint.poolKey)
		assert(Rack.request(s.rack,s.rack.outfit,"id-2",false,"outfit",nil,true)==nil,"never another egg")
		local paid=Rack.request(s.rack,s.rack.paint,"id-3",false,"paint","pip")
		assert(paid.free==nil and paid.price==P.Price)
		local sent={}
		local serial=0
		local buyer=Rack.buyer({id=function()serial+=1;return "b"..serial end,clock=function()return 0 end,send=function(q)table.insert(sent,q)end})
		assert(buyer:press(s,"pip",false,"paint",false))
		assert(sent[1].free==true and sent[1].price==0)
		buyer.pending=nil
		assert(buyer:press(s,"pip",false,"paint",true))
		assert(sent[2].free==nil and sent[2].price==P.Price,"a gift waiting: a bought one")
		buyer.pending=nil
		assert(buyer:press(snapshot({dailyEgg=egg(0)}),"pip",false,"paint",false))
		assert(sent[3].free==nil)
		-- a stale bank: nothing charged, a fresh snapshot
		local o=Rack.outcome({status="Rejected",reason="NoFreeEgg"},"paint")
		assert(o.kind=="refresh"and o.text==Copy.get("rack.answer.changed"))
	end)

	test("the pips: the picker's line, the results card's line and button, the text that fits, the stamp's timing",function()
		assert(Pips.model(nil)==nil)
		local m=Pips.model({days=3,need=5,granted=false,banked=0})
		assert(m.days==3 and m.need==5 and m.text==Copy.get("deck.daily.egg.tile",{count=3}))
		assert(Pips.model({days=5,need=5,granted=true,banked=1}).text==Copy.get("deck.daily.egg.tileDone"))
		assert(Pips.model({days=2,need=5,granted=false,banked=3}).text==Copy.get("deck.daily.egg.tileFull"),"a full bank says so")
		assert(Pips.model({days=9,need=5,banked=-1}).days==5,"clamped")
		assert(Pips.result({},nil)==nil and Pips.result({dailyEgg="x"},nil)==nil,"only the round that counted")
		local day=Pips.result({dailyEgg={days=2,need=5,earned=false,banked=0}},nil)
		assert(day.text==Copy.get("deck.daily.egg.progress",{count=2})and day.go==nil and day.wait==nil)
		local fifth=Pips.result({dailyEgg={days=5,need=5,earned=true,banked=1}},nil)
		assert(fifth.earned and fifth.text==Copy.get("deck.daily.egg.earned")and fifth.go==Copy.get("deck.daily.egg.go"))
		local waits=Pips.result({dailyEgg={days=5,need=5,earned=true,banked=1}},"rest")
		assert(waits.go==nil and waits.wait==Copy.get("deck.daily.egg.wait"),"no button that leads to a refusal")
		assert(Pips.result({dailyEgg={days=5,need=5,earned=true,banked=1}},"full").wait==Copy.get("deck.daily.egg.saved"))
		local measure=function(text)return #text*7 end
		assert(Pips.width(5)==74)
		assert(Pips.fit(300,5,{"long enough line","short"},measure)=="long enough line")
		assert(Pips.fit(74+8+40,5,{"long enough line","short"},measure)=="short")
		assert(Pips.fit(90,5,{"long enough line","short"},measure)==nil,"the pips alone")
		assert(Pips.TextSize>=13,"never under 13 pt")
		local miss,p0=Pips.stampDelay(nil,.55,.35,false)
		assert(math.abs(miss-.85)<1e-6 and not p0,"after the headline on a miss")
		local two=Pips.stampDelay({goals=true,tidy=true},.55,.35,false)
		assert(math.abs(two-(.55+.35+.3))<1e-6,"0.3 s after the last stamp")
		local held,perfect=Pips.stampDelay({goals=true,tidy=true,sharp=true},.55,.35,true)
		assert(perfect and held>.55+3*.35+.9-1e-6,"held past the perfect chord")
	end)

	test("Things to do: the free egg's row behind the gift chain's",function()
		local rows=Page.rows({dailyEgg=Copy.get("deck.daily.egg.row")})
		assert(rows[1].id=="dailyEgg"and rows[1].line==Copy.get("deck.daily.egg.row")and rows[1].name==Copy.get("onbGift.row.name"))
		local gift=Page.rows({gift="paint",dailyEgg=Copy.get("deck.daily.egg.row")})
		assert(gift[1].id=="gift"and gift[2].id~="dailyEgg","one at a time")
		assert(Page.rows({})[1].id~="dailyEgg")
	end)

	test("every copy key, with Fable's words",function()
		for _,key in ipairs({"tile","tileDone","tileFull","progress","earned","go","from","more","row","help","wait","saved"})do
			assert(Copy.has("deck.daily.egg."..key),key)
		end
		assert(Copy.get("deck.daily.egg.tile",{count=3})=="Free egg: 3/5")
		assert(Copy.get("deck.daily.egg.wait")=="Your free egg waits for new colours.")
		for _,key in ipairs({"tile","progress","earned","from","more","row","help","wait","saved"})do
			local text=string.lower(Copy.get("deck.daily.egg."..key,{count=2}))
			assert(not string.find(text,"streak")and not string.find(text,"reward")and not string.find(text,"challenge"),key)
		end
	end)

	return {passed=#cases,cases=cases}
end
