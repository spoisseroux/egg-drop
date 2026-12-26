-- A simpler start on the client (artifacts/pals-2026-12-26/PLAN.md Part 2; UnlockClient over Shared.Unlocks):
--   * the session's switch: open until it is known, off only once the config has loaded, never changed afterwards
--   * the snapshot: a usable one only; open stays open for the session; everything open without one
--   * no soft-lock: along the whole course, order3 and order4, the stamp on the end card or in Quests, everything an
--     onboarding step points at is open; so is the egg the results screen names, and Quests while a quest waits there
--   * the screens: hidden, never locked: the Pocket menu's tiles, the Coming up strip, Things to do's rows and lines, the
--     invites, the coach cards, the stat tickets, the stations. All open: the very lists of before. (The finds, the race and the
--     Deck style prompt: FindsClient, DashClient and LoungeStations specs.)
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.UnlockClient)(PlayerScripts.Client).
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Onboard=require(Shared.Onboard)
	local Unlocks=require(Shared.Unlocks)
	local Coach=require(Shared.CoachMarks)
	local Teach=require(Shared.TeachMarks)
	local Snapshot=require(client.OwnerSnapshot)
	local Unlock=require(client.UnlockClient)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local now=0
	local done,hi=Teach.with(0,"done"),Coach.with(0,"needHi")
	-- A new player past the course with today's stamp taken. over: fields to set.
	local function snap(over)
		local s={status="Ready",unlocksAll=false,stats={rounds=0},stamps=1,dailyAvailable=false,coachMask=hi,teachMask=done,totalWins=0,nectar=0,
			toyUnlocks={},petHues={},welcomeGift=0,inventoryMask=1,nest={n=0,tucked=true,ready=false},gifts={owed=true,granted={outfit=true}},dash={ribbons={}}}
		for k,v in pairs(over or {})do s[k]=v end
		return s
	end
	local function switches(over)
		local env={flags={OnboardingV3=true},studio=true,teach=true,order3=true,stampcard=true,unlocks=true}
		for k,v in pairs(over or {})do env[k]=v end
		Onboard.inject(env)
	end
	-- A new session on this snapshot.
	local function begin(over,env)
		switches(env);Unlock.reset(function()return now end)
		Snapshot.receive(snap(over))
	end
	local function ids(list)local out={};for _,item in ipairs(list)do table.insert(out,item.id)end;return table.concat(out,",")end
	local function openIds()local out={};for _,id in ipairs(Unlocks.Order)do if Unlock.open(id)then table.insert(out,id)end end;return table.concat(out,",")end
	local All="quests,park,looks,style,finds,dash,book,stats"
	local before=Snapshot.read()
	local ok,why=pcall(function()

	test("the switch: not known is open and remembers nothing; known once something else has loaded; kept for the session",function()
		local nothing={};for _,feature in ipairs(Onboard.Features)do nothing[feature]=false end
		switches(nothing);Unlock.reset(function()return now end)
		Snapshot.receive(snap())
		assert(Unlock.switch()==nil and openIds()==All,"before the config: open")
		now+=60;assert(Unlock.switch()==nil,"however long that takes")
		switches();assert(Unlock.switch()==true and openIds()=="","loaded, on: what was open before it was known is not kept")
		switches({unlocks=false});assert(Unlock.switch()==true and openIds()=="","kept for the session")
		begin(nil,{unlocks=false})
		assert(Unlock.switch()==nil);now+=Unlock.Settle/2;assert(Unlock.switch()==nil and openIds()==All,"the attributes arrive one by one")
		now+=Unlock.Settle;assert(Unlock.switch()==false)
		switches();assert(Unlock.switch()==false and openIds()==All,"off stays off until a rejoin")
	end)

	test("the snapshot: none is open; only Ready and Retrying count, the last good one is kept",function()
		begin({unlocksAll=true});assert(openIds()==All,"an existing player")
		begin();assert(openIds()=="")
		Snapshot.receive(snap({status="SessionLost",unlocksAll=true}));assert(openIds()=="","not usable: nothing flashes open")
		Snapshot.receive(snap({status="Retrying",stats={rounds=8}}));assert(openIds()=="quests,park","8 + 3")
		switches();Unlock.reset(function()return now end);Snapshot.receive({status="Loading",revision=0})
		assert(openIds()==All,"no usable snapshot yet")
		Snapshot.receive(snap());assert(openIds()=="","that was not remembered")
	end)

	test("open stays open for the session: a day's stamp taken does not close Quests; closed is asked again on a new snapshot",function()
		begin({dailyAvailable=true});assert(openIds()=="quests")
		Snapshot.receive(snap());assert(openIds()=="quests")
		begin({statEgg={free=1}});assert(Unlock.eggOpen("stat")and not Unlock.eggOpen("name")and not Unlock.open("stats"))
		Snapshot.receive(snap({statEgg={free=0}}));assert(Unlock.eggOpen("stat")and not Unlock.open("stats"),"the tile, not the system")
		Snapshot.receive(snap({stats={rounds=28}}));assert(openIds()==All and Unlock.eggOpen("name"))
		assert(Unlock.open("nest")and Unlock.eggOpen("outfit")and Unlock.eggOpen(nil)and Unlock.open(nil),"what the table does not know")
	end)

	-- ── No soft-lock: what a step points at is open ────────────────────────────────────────────────────────────────
	local Lessons=require(client.TeachLessons)
	local Chain=require(client.GiftChain)
	local Needs=require(client.BearNeeds)
	local Hub=require(client.MachineHub)
	local Toys=require(Shared.ToyCatalog)
	local GiftEgg={outfit="outfit",paint="paint",toy="toy",snack="stat"}
	local StationId={Park="park",Dash="dash",Customize="style"}
	local function hubIds(things)
		local hub=setmetatable({callbacks={things=things and{on=function()return true end}or nil},index=1,tiles=Hub.Tiles,cols=Hub.Cols},Hub)
		hub:syncTiles()
		return ","..ids(hub.tiles)..",",hub
	end
	-- The egg the results screen names (its button opens Hatch eggs on that tile): on the list, and open. Its id.
	local Nudge,Rack=require(client.ResultsNudge),require(client.RackShop)
	local function nudged(state)
		local egg=Nudge.egg(state)
		if not egg then return nil end
		local listed=Unlock.openEggs(Rack.order({"toy","look","stat"},state))
		assert(table.find(listed,egg.id),"the results name an egg that is not listed: "..egg.id.." of "..table.concat(listed,","))
		return egg.id
	end
	-- Every target the client's guides point at on this save, each asserted open. Returns their names.
	local function points(state,env)
		local out={}
		nudged(state)
		local stampCard=env.stampcard==true
		local live={teach=true,order3=env.order3~=false,nestOn=true,stampCard=stampCard,deckWait=env.deckWait==true}
		local f=Lessons.facts(state,live)
		local wants={}
		for _,id in ipairs(Lessons.candidates(f,{skipped={},asked={},parked={}}))do
			table.insert(out,"lesson:"..id);wants[id]=true
			if id=="stamp"then
				assert(Unlock.open("quests")and string.find(hubIds(true),",quests,",1,true),"the stamp lesson walks Menu, Quests")
			elseif id=="reset"or id=="dress"then assert(Unlock.open("looks"),"the paint lessons are Customize's")
			else assert(id=="deck",id)end -- the deck is never hidden
		end
		local need=Needs.current(Needs.facts(state,{teach=true,order3=env.order3~=false,nest=true,arm=env.arm,giftBehind=env.giftBehind,
			saidHi=Coach.has(state.coachMask,"needHi")}),{on=true,owned=1,order=Needs.GuideOrder})
		if need then table.insert(out,"need:"..need);assert(need=="needHi"or need=="needNest"or need=="needDeck"or(need=="needPark"and Unlock.open("park")),need)end
		local step=Chain.next(Chain.facts(state,{teach=true,order3=env.order3~=false,deckNext=wants.deck==true,deckWait=env.deckWait==true}))
		if step then
			table.insert(out,"step:"..step)
			local place=StationId[Chain.Steps[step].target]
			assert(place==nil or Unlock.open(place),"the invite to a hidden place: "..step)
			local egg=GiftEgg[step]or(step=="unseen"and GiftEgg[state.gifts.unseen.kind])
			assert(not egg or Unlock.eggOpen(egg),"the gift's egg tile: "..step)
		end
		return table.concat(out," ")
	end
	test("no soft-lock: every step of the course, order3 and order4, the stamp on the card or in Quests",function()
		local tour=Teach.with(0,"deckTour")
		local owed,given={owed=true,granted={}},{owed=true,granted={outfit=true}}
		local untucked={n=0,tucked=false,ready=false}
		for _,arm in ipairs({"order3","order4"})do for _,stampcard in ipairs({true,false})do
			local env={stampcard=stampcard,arm=arm}
			local label=arm..(if stampcard then " card"else " quests")
			local seenAll={}
			local function step(name,over,more)
				local e={stampcard=stampcard,arm=arm};for k,v in pairs(more or {})do e[k]=v end
				over.onboardArm=arm
				begin(over,{stampcard=stampcard})
				local got=points(Snapshot.read(),e)
				table.insert(seenAll,got)
				return got
			end
			local base={teachMask=0,stamps=0,dailyAvailable=true}
			local function at(over)local s=table.clone(base);for k,v in pairs(over)do s[k]=v end;return s end
			assert(step("the Bear",at({coachMask=0,nest=untucked,gifts=owed}))=="need:needHi",label)
			assert(step("the first gift",at({nest=untucked,gifts={owed=true,granted={},ready="outfit"}}))=="step:outfit",label)
			assert(step("the gift not seen",at({nest=untucked,gifts={owed=true,granted={outfit=true},unseen={kind="outfit"}}}))=="step:unseen",label)
			if arm=="order4"then
				assert(step("the tuck",at({nest=untucked,gifts=given}),{giftBehind=true,deckWait=true})=="need:needNest",label)
				assert(step("the deck",at({gifts=given}),{giftBehind=true})=="lesson:deck step:deck",label)
			else
				assert(step("the deck",at({nest=untucked,gifts=given}))=="lesson:deck step:deck",label)
				assert(step("the tuck",at({nest=untucked,gifts=given,teachMask=tour}))=="need:needNest",label)
			end
			-- the stamp: a lesson that walks through Quests, or the end card's own button
			local stamp=step("the stamp",at({gifts=given,teachMask=tour}))
			assert(stamp==(if stampcard then ""else "lesson:stamp"),label..": "..stamp)
			local f=Lessons.facts(Snapshot.read(),{teach=true,order3=true,nestOn=true,stampCard=stampcard})
			assert((Lessons.allSet(f)=="card")==stampcard,label..": the end card stamps, or waits for the stamp")
			assert(Unlock.open("quests")==not stampcard,label)
			-- the course over but the stamp never landed (the card gave up, the lesson was waived): it still waits in Quests
			begin(at({gifts=given,teachMask=Teach.with(tour,"done")}),{stampcard=stampcard})
			assert(Unlock.open("quests")and string.find(hubIds(true),",quests,",1,true),label..": the stamp is never out of reach")
		end end
	end)

	test("no soft-lock: the egg the results screen names is on the list, whatever is open",function()
		local oneToy={[Toys.Pools[Toys.PoolVersion][1]]=true}
		local function view(price,more)
			local v={price=price,items={{id="a"},{id="b"}},owned=0};for k,x in pairs(more or {})do v[k]=x end;return v
		end
		local function rack(more)local r={price=12,broken=false,pets={}};for k,x in pairs(more)do r[k]=x end;return r end
		local function named(over,env)begin(over,env);return nudged(Snapshot.read())end
		local two={rounds=2}
		assert(named({stats=two,toyUnlocks=oneToy,nectar=30})=="toy","2 rounds, a toy, 30 Stars: no paint egg yet")
		assert(named({stats=two,toyUnlocks=oneToy,nectar=30,rack=rack({paint=view(12)})})=="toy","the rack's Paint Egg too")
		assert(named({stats={rounds=12},toyUnlocks=oneToy,nectar=30})=="look","Looks is open")
		assert(named({stats={rounds=12},toyUnlocks=oneToy,nectar=30,rack=rack({paint=view(12)})})=="paint","the tile that took its place")
		assert(named({stats={rounds=12},toyUnlocks=oneToy,rack=rack({paint=view(12,{rest=true})})})=="toy","resting: not that one")
		assert(named({stats=two,toyUnlocks=oneToy,dailyEgg={banked=1},rack=rack({paint=view(12)})})=="paint","a free one waits there")
		assert(named({stats=two,rack=rack({pal=view(0)})})=="pal"and named({stats=two,rack=rack({pal=view(40)})})=="pal")
		assert(named({stats=two,toyUnlocks=oneToy,rack=rack({pal=view(220,{rest=true}),paint=view(12)})})=="toy","every pal found")
		assert(named({stats=two,toyUnlocks=oneToy,rack=rack({pal=view(220,{rest=true}),paint=view(12)})},{unlocks=false})=="paint")
		begin({stats=two,toyUnlocks=oneToy},{unlocks=false});assert(Nudge.egg(Snapshot.read()).id=="look","off: as before")
		assert(named({stats=two,toyUnlocks=oneToy,rack=rack({paint=view(12)})},{unlocks=false})=="paint","off: the listed tile, not the one it replaced")
	end)
	test("no soft-lock: a finished quest opens Quests once the course is over, before its toast is asked for",function()
		local function row(ready,claimed)return{id="q",title="Quest",ready=ready,claimed=claimed}end
		local tour=Teach.with(0,"deckTour")
		for _,quests in ipairs({{daily={row(true,false)},weekly={}},{daily={},weekly={row(true,false)}},{daily={},weekly={},bonusReady=true}})do
			begin();assert(not Unlock.open("quests"))
			local heard=nil
			local stop=Snapshot.subscribe(function()heard=Unlock.open("quests")end) -- as init's refreshNursery hears it (onQuests)
			Snapshot.receive(snap({quests=quests}));stop()
			assert(heard==true and string.find(hubIds(true),",quests,",1,true),"its Stars are in reach and its toast is not dropped")
			begin({teachMask=tour,quests=quests});assert(not Unlock.open("quests"),"the course first")
			Snapshot.receive(snap({quests=quests}));assert(Unlock.open("quests"),"then it waits there")
		end
		begin({quests={daily={row(false,true),row(false,false)},weekly={row(true,true)},bonusReady=false}})
		assert(not Unlock.open("quests"),"nothing to claim")
	end)

	test("after the course: the gifts' eggs have their tile, and an invite to a hidden place is passed over",function()
		local env={stampcard=true}
		local allToys={owed=true,granted={outfit=true,toy=true}}
		begin({gifts={owed=true,granted={outfit=true},ready="toy"}});assert(points(Snapshot.read(),env)=="step:toy")
		begin({gifts={owed=true,granted={outfit=true},ready="snack"}});assert(points(Snapshot.read(),env)=="step:snack")
		begin({gifts=allToys,nest={n=1,tucked=true,ready=true}});assert(points(Snapshot.read(),env)=="step:nest","the park is hidden: the next one")
		begin({gifts=allToys,stats={rounds=8},nest={n=1,tucked=true,ready=true}});assert(points(Snapshot.read(),env)=="step:park","open: asked")
		-- a fetch opened the park; the Dash stays hidden
		begin({gifts=allToys,stats={rounds=8,fetches=1}});assert(points(Snapshot.read(),env)=="")
		begin({gifts=allToys,stats={rounds=22,fetches=1}});assert(points(Snapshot.read(),env)=="step:dash")
		begin({gifts=allToys},{unlocks=false});assert(points(Snapshot.read(),env)=="step:park","off: as before")
	end)

	-- ── The screens ────────────────────────────────────────────────────────────────────────────────────────────────
	test("the Pocket menu: no tile for a hidden system, never a locked one; all open: the very lists of before",function()
		begin()
		local list,hub=hubIds(true)
		assert(list==",hatch,companions,settings,"and hub.cols==3,list)
		local again=hub.tiles;hub:syncTiles();assert(hub.tiles==again,"the same list while nothing changed: no rebuild")
		assert(not hub:thingsOn()and not hub:openPage(),"Things to do does not open")
		begin({stats={rounds=5}});list,hub=hubIds(true);assert(list==",hatch,companions,quests,settings,"and hub.cols==2,list)
		begin({stats={rounds=8}});list,hub=hubIds(true)
		assert(string.find(list,",things,",1,true)and string.find(list,",quests,",1,true)and not string.find(list,",style,",1,true)and hub.cols==3,list)
		for _,case in ipairs({{{stats={rounds=28}}},{nil,{unlocks=false}},{{unlocksAll=true}}})do
			begin(case[1],case[2]);list,hub=hubIds(true)
			assert(hub.tiles==Hub.ThingsTiles and hub.cols==Hub.ThingsCols,"all seven")
			list,hub=hubIds(false);assert(hub.tiles==Hub.Tiles and hub.cols==Hub.Cols,"all six")
		end
	end)
	test("the Pocket menu's grid: 1 to 7 tiles stay inside; six and seven as before; a short row stands in the middle",function()
		for _,size in ipairs({{848,608,false},{812,294,true},{568,260,true}})do
			local W,H,phone=size[1],size[2],size[3]
			local six=Hub.geometry(W,H,phone)
			for count=1,7 do
				local g=Hub.geometry(W,H,phone,count,Hub.colsFor(count))
				assert(#g.tiles==count)
				for _,t in ipairs(g.tiles)do
					assert(t.x>=0 and t.x+t.w<=W and t.y>=six.tiles[1].y and t.y+t.h<=six.tiles[6].y+six.tiles[6].h+1 and t.w>=44 and t.h>=44,count.." at "..W)
				end
				if count==3 then
					assert(g.tiles[1].h==six.tiles[1].h and g.tiles[1].y>six.tiles[1].y,"three: a tile's own height, not a tall one")
				end
			end
		end
	end)
	test("the Coming up strip: the egg alone until Quests opens, and its one chip fits",function()
		local Strip=require(client.TomorrowStrip)
		local function model()return Strip.model({on=true,nest={left=3600},state=Snapshot.read(),now=1700000000})end
		begin();assert(ids(model().chips)=="nest")
		for _,width in ipairs({260,420,800})do for _,phone in ipairs({true,false})do
			local f=Strip.fit(model(),width,function(text,size)return #text*size*.6 end,{phone=phone})
			assert(f and #f.chips==1 and f.chips[1].x>=0 and f.chips[1].x+f.chips[1].w<=width,width)
		end end
		begin({stats={rounds=4}});assert(ids(model().chips)=="nest,stamp,quests")
		begin(nil,{unlocks=false});assert(ids(model().chips)=="nest,stamp,quests")
	end)
	test("Hatch eggs: the Pal Egg from the first minute, wherever the snapshot has it; hidden tiles are gone; all open: the same list",function()
		local Rack=require(client.RackShop)
		local base={"toy","look","stat"}
		local pal={price=40,mode="random",owned=0,items={},poolKey="p"}
		begin({teachMask=0,stamps=0,coachMask=0,rack={v=1,pal=pal,pets={}}})
		local order=Rack.order(base,Snapshot.read())
		assert(table.find(order,"pal"),"RackShop lists it: "..table.concat(order,","))
		local open=Unlock.openEggs(order)
		assert(table.find(open,"pal")and table.find(open,"toy")and not table.find(open,"stat")and not table.find(open,"look"),table.concat(open,","))
		assert(#Unlock.openEggs({"stat"})==1,"never an empty list")
		local all={"outfit","pal","paint","name","toy","deck","stat"}
		assert(table.concat(Unlock.openEggs(all),",")=="outfit,pal,toy")
		Snapshot.receive(snap({gifts={owed=true,granted={},ready="snack"}}));assert(table.concat(Unlock.openEggs(all),",")=="outfit,pal,toy,stat")
		begin(nil,{unlocks=false});assert(Unlock.openEggs(all)==all)
		Unlock.reset(nil,false);switches();assert(Unlock.openEggs(all)==all and openIds()==All,"the Studio specs' pin")
	end)
	test("Things to do: no row and no line leads somewhere hidden",function()
		local Page=require(client.ThingsPage)
		local Tips=require(client.ThingsTips)
		local learn={}
		for _,id in ipairs(Page.LearnOrder)do learn[id]={done=false}end
		local function rows(info)return ","..ids(Page.rows({learn=learn,park=true,finds={waiting=1,limit=5,count=0},dash={},gift="snack",info=info}))..","end
		begin();local hidden=rows()
		assert(string.find(hidden,",gift,",1,true)and string.find(hidden,",deck,",1,true),"the gift and the deck stay: "..hidden)
		for id in pairs(Page.RowUnlock)do assert(not string.find(hidden,","..id..",",1,true)and not string.find(rows(true),","..id..",",1,true),id)end
		begin(nil,{unlocks=false});local all=rows()
		for row,id in pairs(Page.RowUnlock)do assert(Unlocks.At[id]and(row=="dash"or string.find(all,","..row..",",1,true)),row..": "..all)end
		local mask=Coach.with(0,"gardenIntro")
		local ctx={mask=mask,seen={},totalWins=0,owned=1,firstEgg=true,findsNear=true,now=1000,
			gate={on=true,mode="Room",canRoam=true,idleFor=5,awayFor=0,roomFor=5,windowActive=true,railEmpty=true,parkPending=0,action="idle"}}
		begin(nil,{unlocks=false});assert(Tips.due(ctx)=="parkInvite")
		begin();assert(Tips.due(ctx)==nil)
		begin({stats={rounds=20}});ctx.mask=Coach.with(mask,"park");assert(Tips.due(ctx)=="findsIntro")
	end)
	test("coach cards and stat tickets: nothing introduces a hidden machine; the levels are still counted",function()
		local Cards=require(client.CoachCards)
		local ctx={mask=0,seen={},owned=1,totalWins=0}
		begin();assert(Cards.machineDue({style=true},{},ctx)==nil and Cards.machineDue({hatch=true},{},ctx)=="hatch")
		begin({stats={rounds=16}});assert(Cards.machineDue({style=true},{},ctx)=="style")
		local Toasts=require(client.StatToasts)
		local Stats=require(Shared.StatCatalog)
		local function pets(jump)return{pets={pip={xp={jump=Stats.xpFor(jump)}}}}end
		begin()
		local toasts=Toasts.new({held=function()return true end})
		toasts:update(pets(1));toasts:update(pets(3))
		assert(next(toasts.pending or {})==nil,"no ticket while Stats is hidden")
		begin({stats={rounds=30}});toasts:update(pets(3));assert(next(toasts.pending or {})==nil,"counted: not told late")
		toasts:update(pets(4));assert(next(toasts.pending or {})~=nil,"open: the next one is")
	end)
	test("the garden: a hidden station does not beckon, unless a need points at it",function()
		local Attract=require(client.StationAttract)
		local folder=Instance.new("Folder");folder.Parent=workspace
		local focus=nil
		begin()
		local attract=Attract.new({world=folder,auto=false,now=function()return 100 end,reduced=function()return true end,focus=function()return focus end,
			positions={Eggs=Vector3.new(30,0,0),Customize=Vector3.new(5,0,0)},single=function()return true end,
			read=function()return{uiReady=true,mode="Room",viewMode="Room",alive=true,position=Vector3.zero}end})
		local fine,problem=pcall(function()
			local style,eggs=attract.stations.Customize,attract.stations.Eggs
			attract:step(.1);assert(style.state=="hidden"and eggs.state=="beckon","the hidden one does not take the one beckon: "..style.state..", "..eggs.state)
			assert(attract.used.Customize==nil,"nor is it learned")
			focus="Customize";attract:step(.1);assert(style.state~="hidden","a need points at it");focus=nil
			Snapshot.receive(snap({stats={rounds=16}}));attract:step(.1);assert(style.state=="invite","open, the moment it is earned")
		end)
		attract:destroy();folder:Destroy();assert(fine,problem)
	end)
	end)
	Onboard.inject(nil);Unlock.reset()
	if before then Snapshot.receive(before)end
	assert(ok,why)
	return{passed=#cases,cases=cases}
end
