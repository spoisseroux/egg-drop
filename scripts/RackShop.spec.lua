-- The Outfit Egg in Hatch eggs, the client half (RackShop, GiftShop.aim, GiftChain, TeachLessons, GiftStage; ROTATION-
-- BRIEF sections 3 and 4, ARCH-REVIEW-ROTATION 1, 2, 7-12; switch daily_rack): the request binds what the player saw and
-- has a fresh id per press, a retry resends the very same request; every answer is handled kindly (a reveal, a fresh
-- snapshot, a kind line, the Stars card); the odds rows and the Today's picks sheet (order, rarity pills, owned marks,
-- the gift pinned first, the focus, 2/4 across and 6/8 live previews); the onboarding pointer's path (tile -> odds row
-- -> the sheet -> Hatch free!); the Outfit gift first in the chain; the Paint Egg's odds under look_daily / look_nopity.
-- Never a clock in any of the copy. Pure, no screen; the snapshot views are lane A's (DailyRack.view).
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.RackShop)(PlayerScripts.Client).
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Rack=require(client.RackShop)
	local GiftShop=require(client.GiftShop)
	local Chain=require(client.GiftChain)
	local Lessons=require(client.TeachLessons)
	local Stage=require(client.GiftStage)
	local Daily=require(Shared.DailyRack)
	local LookEgg=require(Shared.LookEggCatalog)
	local OddsText=require(Shared.OddsText)
	local Copy=require(Shared.UICopy)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local DAY=20420
	local function snapshot(owned,mode,over)
		local view=Daily.view("pip",DAY,owned or {},mode or "random")
		view.full=false
		local s={nectar=100,rack={day=DAY,price=Daily.Price,mode=view.mode,broken=false,outfit=view,pets={pip=view}}}
		for k,v in pairs(over or {})do s[k]=v end
		return s,view
	end

	test("the snapshot: the tile only with `rack`; the view is the pet that is out unless another is named",function()
		local s,view=snapshot()
		assert(Rack.on(s)and Rack.view(s)==view and Rack.view(s,"pip")==view)
		assert(not Rack.on({})and not Rack.on({rack=true})and Rack.view({})==nil,"off: no tile")
	end)

	test("the request: what the player saw, bound (day, price, mode, pool key), its own id; nil when it cannot be bought",function()
		local s,view=snapshot()
		local r=Rack.request(s.rack,view,"req-1",false)
		assert(r.id=="req-1"and r.egg=="outfit"and r.petId=="pip"and r.day==DAY and r.price==Daily.Price and r.mode=="random"
			and r.poolKey==view.poolKey and r.equip==false)
		assert(Rack.request(s.rack,view,"",false)==nil and Rack.request(s.rack,view,string.rep("x",101),false)==nil,"the id's length")
		local rest=table.clone(view);rest.rest=true
		assert(Rack.request(s.rack,rest,"a")==nil,"resting: nothing to buy")
		local full=table.clone(view);full.full=true
		assert(Rack.request(s.rack,full,"a")==nil,"the closet full: refused before the send")
		local broken=table.clone(s.rack);broken.broken=true
		assert(Rack.request(broken,view,"a")==nil)
		local nokey=table.clone(view);nokey.poolKey=nil
		assert(Rack.request(s.rack,nokey,"a")==nil)
	end)

	test("the button: Hatch at the price, short of Stars the card, resting and closet full say so kindly",function()
		local s=snapshot()
		local a=Rack.action(s)
		assert(a.enabled and a.text==Copy.get("rack.hatch",{count=Daily.Price}))
		local poor=snapshot(nil,nil,{nectar=3})
		assert(Rack.action(poor).short==Daily.Price-3 and not Rack.action(poor).enabled)
		local rest=snapshot();rest.rack.outfit.rest=true
		local b=Rack.action(rest)
		assert(not b.enabled and b.text==Copy.get("rack.restButton")and b.note==Copy.get("rack.rest"))
		local full=snapshot();full.rack.outfit.full=true
		assert(not Rack.action(full).enabled and Rack.action(full).note==Copy.get("rack.answer.full"))
	end)

	test("the buyer: a fresh id per press, one press out, other ids ignored, a retry resends the very same request",function()
		local sent,n,now={},0,0
		local buyer=Rack.buyer({id=function()n+=1;return "id"..n end,clock=function()return now end,send=function(r)table.insert(sent,r)end})
		local s=snapshot()
		local ok,first=buyer:press(s)
		assert(ok and first.id=="id1"and #sent==1)
		assert(not buyer:press(s),"a second press while one is out: refused (never two eggs)")
		assert(buyer:answer({action="rackEgg",id="other",status="Saved"})==nil,"another id: not this press's")
		assert(buyer:answer({action="wearableEquip",id="id1",status="Saved"})==nil,"another action")
		local o=buyer:answer({action="rackEgg",id="id1",status="Rejected",reason="Busy"})
		assert(o.kind=="retry"and buyer:busy())
		assert(buyer:resend()and #sent==2 and sent[2]==first and sent[2].id=="id1","the same request, the same id")
		o=buyer:answer({action="rackEgg",id="id1",status="Retrying",reason="Retrying"})
		assert(o.kind=="retry")
		-- the save landed meanwhile: the replay answers AlreadySaved with its record
		o=buyer:answer({action="rackEgg",id="id1",status="Saved",reason="AlreadySaved",rack={id="id1",item="beanie",rarity="common",pet="pip",day=DAY}})
		assert(o.kind=="reveal"and o.replay==true and o.record.item=="beanie"and o.view and not buyer:busy())
		local ok2,second=buyer:press(s)
		assert(ok2 and second.id=="id2","the next press: a new id")
		-- too many busy answers: a kind line, the press ends
		for _=1,Rack.Tries do assert(buyer:answer({action="rackEgg",id="id2",status="Rejected",reason="Throttled"}).kind=="retry")end
		o=buyer:answer({action="rackEgg",id="id2",status="Rejected",reason="Throttled"})
		assert(o.kind=="message"and o.text==Copy.get("rack.answer.busy")and not buyer:busy())
		-- no answer: resend (the same id) after Timeout, then let go
		local ok3,third=buyer:press(s);assert(ok3)
		assert(buyer:check(now+1)==nil)
		now+=Rack.Timeout
		local before=#sent
		assert(buyer:check(now).kind=="retry"and #sent==before+1 and sent[#sent].id==third.id)
		for _=2,Rack.Tries do now+=Rack.Timeout;buyer:check(now)end
		now+=Rack.Timeout
		assert(buyer:check(now).kind=="message"and not buyer:busy())
	end)

	test("the answers: every reason handled kindly, nothing charged but a reveal",function()
		local function kind(reason,status)return Rack.outcome({action="rackEgg",id="x",status=status or "Rejected",reason=reason})end
		assert(kind("DayChanged").kind=="refresh"and kind("DayChanged").text==Copy.get("rack.answer.day"))
		for _,r in ipairs({"PoolChanged","PriceChanged","PolicyChanged"})do
			assert(kind(r).kind=="refresh"and kind(r).text==Copy.get("rack.answer.changed"),r)
		end
		assert(kind("RackDone").kind=="message"and kind("RackDone").text=="All picked for today — new picks tomorrow")
		assert(kind("ClosetFull").text==Copy.get("rack.answer.full")and kind("NeedStars").kind=="stars")
		assert(kind("RevealPending").text==Copy.get("rack.answer.reveal"))
		for _,r in ipairs({"Busy","Throttled","Pending","Unavailable"})do assert(kind(r).kind=="retry",r)end
		assert(kind(nil,"Retrying").kind=="retry")
		assert(kind("RackBroken").kind=="message"and kind("InvalidRack").text==Copy.get("rack.answer.oops"))
		assert(kind("AlreadySaved","Saved").kind=="refresh","saved long ago (not the last): a fresh snapshot")
		local saved=Rack.outcome({status="Saved",reason="Saved",rack={item="tee",rarity="rare"}})
		assert(saved.kind=="reveal"and saved.replay==false)
	end)

	test("the odds rows: unowned first by rarity, the sparkle pick after them, owned last as Yours; the odds add up",function()
		local _,fresh=snapshot()
		local owned={fresh.items[1].id,fresh.items[2].id}
		local _,view=snapshot(owned)
		local odds=Rack.rows(view)
		assert(odds.label==Copy.get("rack.label")and odds.per==Copy.get("rack.line"))
		local rows={}
		for _,r in ipairs(odds.rows)do if not r.info then table.insert(rows,r)end end
		assert(#rows==#view.items+(if view.sparkle then 1 else 0))
		local seenOwned,seenSparkle,lastRank=false,false,0
		local chances={}
		for _,r in ipairs(rows)do
			assert(r.tap==true and r.pill==Copy.get("rack.rarity."..r.rarity)and type(r.color)=="string")
			if r.owned then seenOwned=true;assert(r.value==Copy.get("rack.yours"))
			else
				assert(not seenOwned,"owned ones last")
				if r.sparkle then seenSparkle=true;assert(r.rarity=="legendary")
				else
					assert(not seenSparkle,"the sparkle pick after the picks")
					assert(Rack.Rank[r.rarity]>=lastRank,"common first");lastRank=Rack.Rank[r.rarity]
				end
			end
		end
		-- the values are OddsText.list over the exact units, in the shown order
		local list=Rack.entries(view)
		for i,e in ipairs(list)do chances[i]=if e.owned then 0 else e.units/view.total end
		local texts=OddsText.list(chances)
		for i,r in ipairs(rows)do if not r.owned then assert(r.value==texts[i],r.id..": "..r.value.." vs "..texts[i])end end
		local whole=0
		for _,r in ipairs(rows)do local n=tonumber(string.match(r.value,"^(%d+)%%$"));if n then whole+=n end end
		assert(whole==100 or odds.rounded,"whole percents add up (or the rounded note shows)")
		if odds.rounded then assert(odds.rows[#odds.rows].info and odds.rows[#odds.rows].id=="rounded")end
		-- restricted players never roll: the next pick only
		local _,fixed=snapshot(nil,"fixed")
		local f=Rack.rows(fixed)
		assert(f.restricted and #f.rows==1 and f.rows[1].id==fixed.next and f.label==Copy.get("hatch.next.label"))
		-- every pick owned: the egg rests and says so
		local all={};for _,item in ipairs(fresh.items)do table.insert(all,item.id)end
		local _,done=snapshot(all)
		assert(done.rest and Rack.rows(done).note==Copy.get("rack.rest"))
	end)

	test("the sheet: the rows' order, rarity pills, Yours, the gift pinned first at 100%, the focus, 2/4 across, 6/8 live",function()
		local _,fresh=snapshot()
		local _,view=snapshot({fresh.items[1].id})
		local sheet=Rack.sheet(view,{focus=view.items[3].id,phone=false})
		assert(sheet.title==Copy.get("rack.title")and sheet.line=="New picks every day"and sheet.footer=="Missed one? They come back.")
		assert(sheet.columns==3 and sheet.live==12 and sheet.button==Copy.get("rack.close"))
		local rows=Rack.rows(view).rows
		for i,c in ipairs(sheet.cards)do
			assert(c.id==rows[i].id and c.value==rows[i].value and c.wear==c.id,"the same order as the rows")
			assert(c.pillColor==Rack.Pill[c.rarity])
		end
		assert(sheet.cards[sheet.focus].id==view.items[3].id,"the tapped row's card")
		local last=sheet.cards[#sheet.cards]
		assert(last.owned and last.value==Copy.get("rack.yours"))
		local phone=Rack.sheet(view,{phone=true,gift="beanie"})
		assert(phone.columns==2 and phone.live==10 and phone.button==Copy.get("rack.gotIt"))
		assert(phone.cards[1].gift and phone.cards[1].id=="beanie"and phone.cards[1].value=="100%"and phone.cards[1].pill==Copy.get("rack.yourGift"))
		local beanies=0;for _,c in ipairs(phone.cards)do if c.id=="beanie"then beanies+=1 end end
		assert(beanies==1,"the gift is never listed twice")
		assert(Rack.sheet(nil,{gift="beanie",petId="pip"}).cards[1].id=="beanie","no rack view yet: the gift alone")
	end)

	test("a preview is the pet's BASE look wearing only the item: no paint, shine, charm, features, clothes or toy; nothing saved",function()
		-- Beta 49 note 3 (Spencer): "only that outfit item won on the base mesh of the pet and then that shows in the preview etc"
		local base={wearables={Hat="partyhat",Other="kept"},body="rose",bodyRank=3,secondary="mint",secondaryWhite=true,finish="gloss",
			sheen=2,jellyStage=1,charmShape="star",charmVisible=true,toyId="ball",featureStages={horns=2,claws=1,wings=1},mainDoses={rose=3}}
		local frozen=table.clone(base)
		for _,from in ipairs({base,{},false})do
			local a=Rack.wearing(from or nil,"pip","beanie")
			local item=Rack.item("pip","beanie")
			for _,key in ipairs(item.keys)do assert(a.wearables[key]=="beanie",key)end
			local n=0;for _ in pairs(a.wearables)do n+=1 end
			assert(n==#item.keys and a.wearables.Other==nil and a.wearables.Hat~="partyhat","only the item is worn")
			assert(a.body=="original"and a.bodyRank==0 and a.secondary=="default"and a.secondaryWhite==false,"the default colours")
			assert(a.finish=="standard"and a.sheen==0 and a.jellyStage==0,"the default finish, no shine")
			assert(a.charmVisible==false,"no charm")
			assert(a.featureStages.horns==0 and a.featureStages.claws==0 and a.featureStages.wings==0,"no grown features")
			assert(a.toyId=="none"and a.mainDoses==nil and a.charm==nil,"no held toy, nothing of the pet's own look")
		end
		for k,v in pairs(frozen)do assert(base[k]==v,"the look itself untouched: "..k)end
		assert(base.wearables.Hat=="partyhat"and base.toyId=="ball")
		local one,two=Rack.wearing(base,"pip","beanie"),Rack.wearing(base,"pip","beanie")
		one.wearables.Extra="x";one.featureStages.wings=5
		assert(two.wearables.Extra==nil and two.featureStages.wings==0 and Rack.BaseLook.toyId=="none","each preview its own table")
		local none=Rack.wearing(base,"pip","no_such_item")
		assert(next(none.wearables)==nil and none.body=="original","an unknown item: the base look, nothing worn")
		local bare=Rack.without(base)
		assert(next(bare.wearables)==nil and bare.body=="original"and bare.finish=="standard","the before: the base look, the item not on yet")
	end)

	test("the onboarding pointer: the Outfit tile, an odds row, the sheet's button, then Hatch free!; Paint unchanged",function()
		local ctx={gift="outfit",selected="outfit"}
		assert(GiftShop.Tile.outfit=="outfit")
		assert(GiftShop.aim(ctx)=="tile")
		ctx.picked=true;assert(GiftShop.aim(ctx)=="odds","picked: an odds row (Tap to see today's picks!)")
		ctx.sheetOpen=true;assert(GiftShop.aim(ctx)=="sheet","the sheet up: its button")
		ctx.sheetOpen=false;ctx.oddsDone=true;assert(GiftShop.aim(ctx)=="hatch","closed: Hatch free!")
		assert(GiftShop.route({gift="outfit",selected="outfit"})=="gift","Hatch free! works at any step")
		assert(GiftShop.aim({gift="paint",selected="look",picked=true})=="hatch","the Paint gift as before")
		assert(GiftShop.mode("outfit",{gifts={owed=true,ready="outfit",granted={}}},{"toy","outfit","look"})=="outfit")
		assert(GiftShop.mode("outfit",{gifts={owed=true,ready="outfit",granted={}}},{"toy","look"})==nil,"the rack off: no tile, no gift mode")
		assert(Copy.get("rack.teach.odds")=="Tap to see today's picks!")
	end)

	test("the chain: the Outfit gift first (the tuck's place), the deck lesson may follow it; no Paint gift (beta 61)",function()
		local f=Chain.facts({nectar=0,totalWins=0,coachMask=0,stats={rounds=0},toyUnlocks={},gifts={owed=true,granted={},ready="outfit"}})
		assert(Chain.next(f)=="outfit"and Chain.giftOf("outfit",f)=="outfit"and Chain.shopGift(f,nil)=="outfit")
		assert(Chain.rules(false).exempt.outfit and Chain.rules(true).exempt.outfit)
		local after=Chain.facts({nectar=0,totalWins=0,coachMask=0,stats={rounds=0},toyUnlocks={},gifts={owed=true,granted={outfit=true}}},
			{teach=true,deckNext=true})
		assert(Chain.next(after)=="deck","after the Outfit gift: the deck invite")
		local paint=Chain.facts({nectar=0,totalWins=0,coachMask=0,stats={rounds=2},toyUnlocks={},gifts={owed=true,granted={outfit=true},ready="paint"}})
		assert(Chain.next(paint)~="paint"and Chain.shopGift(paint,nil)==nil,"beta 61 row 2: no Paint gift after it (retired)")
		local off=Chain.facts({nectar=0,totalWins=0,coachMask=0,stats={rounds=0},toyUnlocks={},gifts={owed=true,granted={}}},{teach=true,deckNext=true})
		assert(Chain.next(off)==nil,"off (no outfit record, no paint): as before")
		local l=Lessons.facts({gifts={owed=true,granted={outfit=true}},stats={rounds=0},toyUnlocks={},petHues={}},{teach=true})
		assert(l.outfitSeen and Lessons.ready("deck",l,{}),"the deck lesson opens after the Outfit gift")
		local unseen=Lessons.facts({gifts={owed=true,granted={outfit=true},unseen={kind="outfit"}},stats={rounds=0},toyUnlocks={},petHues={}},{teach=true})
		assert(not unseen.outfitSeen and not Lessons.ready("deck",unseen,{}),"its card not seen yet: not yet")
	end)

	test("the reveal: the gift and a paid egg play on the hatch stage, worn on the pet, with its rarity and keys",function()
		local function text(key,vars)local s=key;for k,v in pairs(vars or {})do s..="|"..k.."="..tostring(v)end;return s end
		local look={wearables={Hat="beanie"}}
		local r,recipe=Stage.result({kind="rack",id="op1",item="tee_berry",rarity="rare",pet="pip"},{wearAppearance=look})
		assert(recipe=="hue"and r.wearableId=="tee_berry"and r.itemId=="tee_berry"and r.wearPet=="pip"and r.rarity=="rare"and r.wearAppearance==look)
		local w=Stage.words({kind="rack",item="tee_berry",rarity="rare"},{text=text,itemName="Berry Tee",detail="Rare · 6%"})
		assert(w.sticker=="rack.sticker.rare"and w.name=="Berry Tee"and w.detail=="Rare · 6%"and w.primary=="rack.reveal.wear"and w.secondary=="rack.reveal.later")
		local g=Stage.words({kind="outfit",item="beanie"},{text=text,pet="Bear",itemName="Pom Beanie"})
		assert(g.sticker=="onbGift.card.from|pet=Bear"and g.detail=="rack.gift.per"and g.primary=="rack.gift.cute"and g.secondary==nil,"worn already: one key")
		assert(Copy.get("rack.gift.per")=="A gift: 100%"and Copy.get("rack.gift.note")=="New picks every day!")
	end)

	test("the Paint Egg's odds: today's table off; look_daily's splash at 23%, the rest 15; look_nopity: no guarantee, no count",function()
		local missing=LookEgg.missing(nil)
		local off=Rack.lookTable({})
		assert(off.day==nil and not off.noPity and off.splash==nil)
		for i,row in ipairs(LookEgg.odds(missing)or {})do assert(off.rows[i].percent==row.percent)end
		local daily=Rack.lookTable({lookDay=DAY})
		local splash=LookEgg.splashOf(DAY)
		assert(daily.day==DAY and daily.splash==splash)
		for _,row in ipairs(daily.rows)do
			if LookEgg.kind(row.id)=="hue"then assert(row.percent==(if row.id==splash then LookEgg.Splash else 15),row.id)end
		end
		local nearPity=LookEgg.PityAt-1
		assert(Rack.lookTable({lookCharmMisses=nearPity}).due,"pity on: the guaranteed charm")
		local none=Rack.lookTable({lookCharmMisses=nearPity,lookNoPity=true})
		assert(none.noPity and not none.due and none.left==nil,"no pity: never guaranteed, no 'charm in N'")
		local rows={{id=splash,name="Splash",value="23%"},{id="charm",name="Charms",value="2%"},{id="pity",name="x",value="",info=true}}
		local sheet=Rack.paintSheet(rows,{lookDay=DAY},{petId="pip"})
		assert(#sheet.cards==2 and sheet.cards[1].paint==splash and sheet.cards[1].pill==Copy.get("rack.splash")and sheet.cards[2].kind=="charm")
		assert(sheet.line==Copy.get("rack.paintDaily")and Rack.paintSheet(rows,{},{}).line==Copy.get("rack.paintLine"))
		assert(Rack.paintSheet(rows,{},{}).cards[1].pill==nil,"look_daily off: no splash pill")
	end)

	-- ── The Names Egg on Hatch eggs (beta 57: "dont we need a names egg??") ──────────────────────────────────────────
	local Names=require(Shared.NameCatalog)
	local Cards=require(Shared.InfoCards)
	local function names(o)
		o=o or {}
		return {price=o.price,mode=o.mode or "random",remaining=o.remaining or table.clone(Names.EggOrder),next=o.next,quoteKey="q",
			poolSize=o.poolSize,refund=o.refund}
	end
	test("the Names Egg's tile: with the snapshot's `names`, after the gift chain, right after the Paint Egg (Looks group)",function()
		local BASE={"toy","look","stat"}
		assert(Rack.NamesTile=="name"and Rack.New.name==true,"the tile id and its New dot")
		assert(table.concat(Rack.order(BASE,{names=names()}),",")=="toy,look,name,stat","the old Paint Egg, then the Names Egg")
		assert(table.concat(Rack.order(BASE,{}),",")=="toy,look,stat","no `names`: no tile")
		assert(table.concat(Rack.order({"toy"},{names=names()}),",")=="toy,name","no Paint or Snack Egg: last")
		assert(table.concat(Rack.order({"toy","stat"},{names=names()}),",")=="toy,name,stat","no Paint Egg: before the Snack Egg")
		-- beta 60 row 9: the tile is there after the Welcome round (a gift granted or a round played), not held to the chain
		local fresh={owed=true,granted={}}
		assert(not table.find(Rack.order(BASE,{names=names(),gifts=fresh,stats={rounds=0}}),"name"),"the Welcome round: no Names Egg yet")
		local owed={owed=true,granted={paint=true,toy=true}}
		assert(table.find(Rack.order(BASE,{names=names(),gifts=owed}),"name"),"mid-chain: the tile shows")
		assert(table.find(Rack.order(BASE,{names=names(),gifts={owed=true,granted={outfit=true}}}),"name"),"the first gift: the tile")
		assert(table.find(Rack.order(BASE,{names=names(),gifts=fresh,stats={rounds=1}}),"name"),"a round played: the tile")
		assert(table.find(Rack.order(BASE,{names=names(),gifts={owed=true,granted={snack=true}}}),"name"),"the chain done: the tile")
		-- its New dot waits for the chain (snackDone); the Deck Egg's too (beta 61 row 13)
		assert(not Rack.newDot("name",{gifts=owed})and Rack.newDot("name",{gifts={owed=true,granted={snack=true}}})and Rack.newDot("name",{}))
		assert(not Rack.newDot("deck",{gifts=owed})and Rack.newDot("deck",{})and not Rack.newDot("outfit",{}))
		assert(Rack.namesReady({})and not Rack.namesReady(nil),"a save never owed the chain: ready")
		-- the rack on, the colour system's Paint Egg: right after it (before the Deck Egg)
		local s=snapshot()
		s.names=names();s.rack.paint={egg="paint",items={},price=12,mode="random",poolKey="p",day=DAY}
		assert(table.concat(Rack.order(BASE,s),",")=="toy,outfit,paint,name,stat",table.concat(Rack.order(BASE,s),","))
		s.rack.deck={items={{id="x",kind="plate"}},price=10}
		assert(table.concat(Rack.order(BASE,s),",")=="toy,outfit,paint,name,deck,stat",table.concat(Rack.order(BASE,s),","))
		assert(not Rack.isTile("name",s),"not a rack egg: its press is the naming screen's buy")
		local order=Rack.order(BASE,{names=names()})
		assert(order~=BASE and table.concat(BASE,",")=="toy,look,stat","the base list is never changed")
	end)
	test("the Names Egg's price and button: ★ 8 from the snapshot (NameCatalog.Price), short of Stars, all owned disabled",function()
		assert(Names.Price==8 and Rack.namesPrice({names=names()})==8 and Rack.namesPrice({names=names({price=9})})==9)
		local a=Rack.namesAction({nectar=20,names=names()})
		assert(a.enabled and a.text==Copy.get("rack.hatch",{count=8})and a.price==8,a.text)
		local short=Rack.namesAction({nectar=5,names=names()})
		assert(not short.enabled and short.short==3 and short.text==a.text,"short: the Stars card asks for 3")
		-- Beta (63) row 8 ("repeats with no refunds"): every piece owned rests the egg in both modes (a repeat gives
		-- nothing back, so it never sells a certain repeat)
		local all=Rack.namesAction({nectar=99,names=names({remaining={}})})
		assert(not all.enabled and all.all and all.text==Copy.get("names.egg.allShort"),"random, every piece owned: Hatch off")
		local fixedAll=Rack.namesAction({nectar=99,names=names({mode="fixed",remaining={}})})
		assert(not fixedAll.enabled and fixedAll.all and fixedAll.text==Copy.get("names.egg.allShort"),"fixed, every piece owned: Hatch off")
		local odds=Rack.namesOdds({names=names({remaining={}})})
		assert(odds.empty==Copy.get("names.egg.all")and #odds.rows==0,"random: All name pieces collected")
		local fixedOdds=Rack.namesOdds({names=names({mode="fixed",remaining={}})})
		assert(fixedOdds.empty==Copy.get("names.egg.all")and #fixedOdds.rows==0,"fixed: All name pieces collected")
		assert(not Rack.namesAction({nectar=99}).enabled and Rack.namesOdds({}).empty==Copy.get("names.egg.notReady"),"no snapshot: not ready")
	end)
	test("the Names Egg's odds (beta 63 row 8): one row per rarity, its pill, the count and each piece's exact chance",function()
		local odds=Rack.namesOdds({names=names()})
		assert(odds.per==Copy.get("names.egg.shopPer")and odds.calm and not odds.restricted and odds.rounded==false)
		local want={{"common",18,"3.6%"},{"uncommon",10,"2.4%"},{"rare",8,"1.2%"},{"epic",4,"0.4%"}}
		for i,w in ipairs(want)do
			local row=odds.rows[i]
			assert(row.id=="tier_"..w[1]and row.rarity==w[1]and row.count==w[2]and row.value==w[3],row.id.." "..row.value)
			assert(row.pill==Rack.rarityName(w[1])and Rack.Pill[row.rarity]~=nil,"the Customization picks' pill")
			assert(row.name==Copy.get("names.egg.tier",{count=w[2]})and not row.info,"×N, a counted row")
			assert(row.label==Copy.get("names.egg.tierLabel",{rarity=row.pill,count=w[2],each=w[3]}),"read out in full")
		end
		-- the disclosed per-piece chances add up to exactly 100% over the 40 pieces
		local sum=0
		for i=1,4 do sum+=odds.rows[i].count*tonumber((string.gsub(odds.rows[i].value,"%%","")))end
		assert(math.abs(sum-100)<1e-9,"sums to "..sum)
		assert(odds.rows[5].id=="left"and odds.rows[5].name==Copy.get("names.egg.left",{count=40})and odds.note==Copy.get("names.egg.randomLine"))
		local three=Rack.namesOdds({names=names({remaining={"velvet","bureau","almost"}})})
		assert(three.rows[1].value=="3.6%"and three.rows[5].name==Copy.get("names.egg.left",{count=3}),"the pool is every piece, owned or not")
		for _,key in ipairs({"names.egg.line","names.egg.shopPer","names.egg.randomLine","hatch.egg.name.description","hatch.egg.name.line",
			"names.egg.dup","info.egg.name.dup"})do
			local text=string.lower(Copy.get(key))
			assert(not string.find(text,"duplicate",1,true)and not string.find(text,"don't have",1,true),"no new-only promise: "..key)
			assert(not string.find(text,"back",1,true)and not string.find(text,"refund",1,true),"no Stars back: "..key)
		end
		assert(three.rows[#three.rows].id=="all"and three.rows[#three.rows].open=="names","beta 61 row 15: See every piece last")
		for _,row in ipairs(three.rows)do assert(row.id~="dup"and row.id~="each","no refund or equal-share row")end
	end)
	test("the Names Egg for restricted players: the fixed next piece, never odds (as the naming screen's card)",function()
		local odds=Rack.namesOdds({names=names({mode="fixed",next="mooncrumb"})})
		assert(odds.restricted and odds.rows[1].id=="next"and odds.rows[1].piece=="mooncrumb")
		assert(odds.rows[1].name==Copy.get("names.egg.next",{piece="Mooncrumb"}),odds.rows[1].name)
		assert(odds.note==Copy.get("names.egg.fixedLine"))
		for _,row in ipairs(odds.rows)do assert(not string.find(row.name,"%",1,true)and not string.find(row.name,"1 in",1,true),"no odds")end
		local first=Rack.namesOdds({names=names({mode="fixed",remaining={"teacup","noodle"}})})
		assert(first.rows[1].name==Copy.get("names.egg.next",{piece="Teacup"}),"no `next`: the first piece left")
	end)
	test("the Names Egg's ? card: price, rarities and a repeat (never a repeat when restricted), pieces left; all collected",function()
		local card=Cards.egg("name",{name=Copy.get("hatch.egg.name.name"),price=8,left=20,shell="material"})
		assert(card and card.title=="Names Egg"and card.hero.shell=="material"and #card.facts==4)
		local words=Cards.words(card)
		assert(string.find(words,Copy.get("info.price",{price=8}),1,true)and string.find(words,Copy.get("info.egg.name.dup"),1,true))
		assert(string.find(words,Copy.get("info.egg.name.rarity"),1,true),"beta 63 row 8: the pieces have rarities")
		assert(not string.find(words,Copy.get("info.egg.name.never"),1,true),"beta 62 row 8: random never promises a new piece")
		assert(card.status and card.status.text==Copy.get("info.egg.name.left",{count=20})and Cards.pressure(card)==nil,"the pieces left in the pill")
		local r=Cards.egg("name",{name="Names Egg",price=8,left=20,restricted=true,next=Copy.get("names.egg.next",{piece="Velvet"})})
		assert(r.status.text=="Next: Velvet"and not string.find(Cards.words(r),"pieces left",1,true),"restricted: the next piece")
		assert(string.find(Cards.words(r),Copy.get("info.egg.name.never"),1,true),"the fixed order never repeats")
		assert(not string.find(Cards.words(r),Copy.get("info.egg.name.rarity"),1,true)and #r.facts==4)
		assert(Cards.egg("name",{name="Names Egg",price=8,left=0}).status.text==Copy.get("info.egg.name.all"))
		assert(table.find(Cards.EggOrder,"name"))
	end)
	test("kid safety: no clock in any rack word (no countdown, timer, hours, minutes, 'left', 'last chance', 'only today')",function()
		for _,key in ipairs(Copy.keys())do
			-- slice 2: the Toy Colour Egg's and Deck Egg's words too (rack.toy.*, rack.deck.*, rack.wings.*, their hatch.egg rows)
			if string.sub(key,1,5)=="rack."or key=="hatch.egg.outfit.line"or key=="hatch.egg.outfit.description"
				or string.sub(key,1,20)=="hatch.egg.toycolour."or string.sub(key,1,15)=="hatch.egg.deck."then
				local s=string.lower(Copy.get(key))
				for _,bad in ipairs({"hour","minute","second","{h","left","last chance","only today","today only","hurry","ends","expire","timer",
					"countdown","clock","tonight","until"})do
					assert(not string.find(s,bad,1,true),key..": "..bad)
				end
			end
		end
	end)

	return {passed=#cases,cases=cases}
end
