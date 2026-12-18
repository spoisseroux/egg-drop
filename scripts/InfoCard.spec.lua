-- The info card (artifacts/qa-2026-11-29-beta52/INFO-CARD-BRIEF.md; Alive `infocard`): the card's layout at its three
-- sizes (desktop 640 x 380, phone 632 x 311 at 812 x 375, 587 x 311 at 667 x 375) with every text at the 14 px floor and
-- four facts fitting above the key; every egg and every Things to do row has a card of 2 to 4 facts with no countdown or
-- pressure word (the Bonus Egg's nap is the one clock); the Things to do order with ticks in place and the Dash lesson.
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.InfoCard)(PlayerScripts.Client).
return function(client)
	local Card=require(client.InfoCard)
	local Page=require(client.ThingsPage)
	local Rack=require(client.RackShop)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Cards=require(Shared.InfoCards)
	local UICopy=require(Shared.UICopy)
	local Alive=require(Shared.Alive)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function ids(rows)local out={};for _,r in ipairs(rows)do table.insert(out,r.id)end;return table.concat(out,",")end
	local function resolved(text,where)
		assert(type(text)=="string"and text~="",where.." empty")
		assert(not string.find(text,"^info%.")and not string.find(text,"^onb3%.")and not string.find(text,"^things%."),where.." missing key: "..text)
		assert(not string.find(text,"{%w+}"),where.." unfilled: "..text)
	end
	local function checkCard(card,where,clock)
		assert(type(card)=="table",where.." has a card")
		assert(#card.facts>=Cards.MinFacts and #card.facts<=Cards.MaxFacts,where.." 2 to 4 facts: "..#card.facts)
		resolved(card.title,where.." title");resolved(card.tagline,where.." tagline");resolved(card.primary.text,where.." key")
		for i,f in ipairs(card.facts)do
			resolved(f.text,where.." fact "..i)
			assert(type(f.icon)=="string"and f.icon~="",where.." fact "..i.." icon")
			assert(not string.find(f.text,"%.$"),where.." fact "..i.." has no full stop: "..f.text)
		end
		if card.status then resolved(card.status.text,where.." status")end
		if not clock then assert(Cards.pressure(card)==nil,where.." no countdown or pressure word: "..tostring(Cards.pressure(card)))end
	end

	test("the switch: Alive `infocard`, beta and Studio only; the override for specs",function()
		assert(table.find(Alive.Features,"infocard")and Alive.ceiling("infocard",{AliveInfoCard=true},107705084891479,false))
		assert(table.find(Alive.Features,"infocard")and Alive.ceiling("infocard",{AliveInfoCard=true},96451847774961,false)) -- Live release (2026-11-30): the live place opens it too (Shared.Places)
		assert(not Alive.ceiling("infocard",{AliveInfoCard=true},1,false),"never another place")
		Card.override=true;assert(Card.on());Card.override=false;assert(not Card.on());Card.override=nil
		assert(Cards.Feature==Card.Feature)
	end)

	test("layout: the brief's three sizes, the 14 px floor, four facts above the key, the close clear of the words",function()
		local expect={{1280,720,"desktop",640,380,240,332},{812,375,"phone",632,311,196,279},{667,375,"small",587,311,176,283}}
		for _,e in ipairs(expect)do
			local L=Card.layout(e[1],e[2],{facts=3,pill=true})
			assert(L.class==e[3]and L.w==e[4]and L.h==e[5]and L.hero.w==e[6]and L.hero.h==e[7],e[3].." sizes")
			assert(L.scale==1,e[3].." fits unscaled")
		end
		assert(Card.layout(812,375,{facts=2}).top>=52,"a phone card's top under the chips")
		local screens={{1280,720},{1920,1080},{900,560},{812,375},{812,317},{667,375},{667,317},{568,320}}
		for _,s in ipairs(screens)do
			for n=2,4 do
				for _,pill in ipairs({true,false})do
					for lines=1,2 do
						for _,more in ipairs({true,false})do
							local L=Card.layout(s[1],s[2],{facts=n,pill=pill,tagLines=lines,more=more})
							local label=string.format("%dx%d %s n%d pill %s lines %d",s[1],s[2],L.class,n,tostring(pill),lines)
							assert(L.top>=4 and L.top+L.h*L.scale<=s[2]+.5 and L.w*L.scale<=s[1],label.." on screen")
							for _,size in ipairs({L.title.size,L.tagline.size,L.factText,L.key.text,L.sizes.pill})do assert(size>=Card.Floor,label.." text "..size)end
							assert(#L.facts==n,label.." rows")
							local last=L.facts[n]
							assert(last.y+last.h<=L.key.y-6,label.." the facts end above the key")
							for i,r in ipairs(L.facts)do
								assert(r.h>=L.factText+12,label.." row "..i.." tall enough: "..r.h)
								assert(r.x==L.col.x and r.x+r.w<=L.w-L.sizes.pad,label.." row in the column")
								if i>1 then assert(r.y>=L.facts[i-1].y+L.facts[i-1].h,label.." rows apart")end
							end
							assert(L.disc<=last.h-6,label.." disc in its row")
							assert(L.tagline.y>=L.title.y+L.title.h and L.facts[1].y>=L.tagline.y+L.tagline.h,label.." words in order")
							if L.title.y<L.close.hit.y+L.close.hit.h then assert(L.title.x+L.title.w<=L.close.hit.x,label.." title clear of the x")end
							if L.pill then assert(L.pill.x+L.pill.maxW<=L.close.hit.x and L.pill.h>=L.sizes.pill+6,label.." pill clear of the x")end
							assert(L.close.hit.w>=44 and L.close.hit.h>=44 and L.close.hit.x+L.close.hit.w<=L.w,label.." close hit 44")
							assert(L.key.x+L.key.w<=L.w-L.sizes.pad+.5 and L.key.y+L.key.h+Card.Ledge<=L.h,label.." key in the card")
							if more then assert(L.more and L.more.x>=L.col.x and L.more.x+L.more.w<=L.key.x-8 and L.more.w>=88,label.." More beside the key")end
							assert(L.hero.x+L.hero.w<=L.col.x and L.hero.y+L.hero.h<=L.h,label.." hero left of the words")
							if n==4 and L.class~="desktop"then assert(L.tagline.lines==1,label.." four facts: one tagline line")end
						end
					end
				end
			end
		end
	end)

	test("content: every egg on the list has a card (2 to 4 facts, numbers from the context, no pressure words)",function()
		local eggs={"toy","look","stat"}
		for kind in pairs(Rack.Kinds)do table.insert(eggs,kind)end
		for _,id in ipairs(eggs)do assert(table.find(Cards.EggOrder,id),id.." in EggOrder")end
		for _,id in ipairs(Cards.EggOrder)do
			local card=Cards.egg(id,{name="Some Egg",price=37,left=3,charms=2,pity=8,shell=id})
			checkCard(card,id)
			assert(card.title=="Some Egg"and card.hero.kind=="egg"and card.hero.shell==id and card.primary.action=="close")
			local price=false
			for _,f in ipairs(card.facts)do if f.text==UICopy.get("info.price",{price=37})then price=true end end
			assert(price,id.." its price from the context")
			local free=Cards.egg(id,{name="Some Egg",price=37,free=true,left=3,charms=2,pity=8})
			local gift=false
			for _,f in ipairs(free.facts)do if f.text==UICopy.get("info.free")then gift=true end;assert(not string.find(f.text,"37"),id.." no price as a gift")end
			assert(gift,id.." Free on the gift's tile")
			-- restricted players: the Next line in the pill, never an odds or Feast chip
			local r=Cards.egg(id,{name="Some Egg",price=37,left=3,charms=2,pity=8,restricted=true,next="Next: Ball"})
			checkCard(r,id.." restricted")
			assert(r.status and r.status.text=="Next: Ball",id.." Next in the pill")
			for _,f in ipairs(r.facts)do
				assert(f.text~=UICopy.get("info.egg.look.odds")and f.text~=UICopy.get("info.egg.stat.feast",{count=8}),id.." no odds chip when restricted")
			end
		end
		assert(string.find(Cards.words(Cards.egg("stat",{name="S",price=1,pity=8})),"8",1,true),"the Feast count from StatEggCatalog.PityAt (context)")
		local all=Cards.egg("toy",{name="Toy Egg",price=20,left=0})
		checkCard(all,"toy all");assert(all.status.text==UICopy.get("info.egg.toy.all"),"All collected")
		assert(#Cards.egg("look",{name="P",price=12,charms=0}).facts==3,"no charm chip once every charm is owned")
		assert(Cards.egg("feature",{})==nil and Cards.egg("material",{})==nil and Cards.egg("meadow",{})==nil,"hidden eggs have no card")
	end)

	test("content: every Things to do row has a card; its key is the row's; claims match the switches",function()
		local learn=Page.learn({quests={daily={{ready=true},{}}}})
		local ctx={info=true,gift="paint",learn=learn,park=true,playDate={count=1,target=3},finds={waiting=2,count=1,limit=12},
			dash={phase="gather",count=2},prizes=true,saved={paid=1,limit=5}}
		local rows=Page.rows(ctx)
		assert(#rows==#Cards.ThingOrder,"every row: "..ids(rows))
		for _,row in ipairs(rows)do
			local c=table.clone(ctx);c.row=row;c.closet=true;c.rack=true;c.paint=true
			c.eggs={look="Paint Egg",outfit="Outfit Egg",deck="Deck Egg"}
			local card=Cards.thing(row.id,c)
			checkCard(card,row.id)
			assert(card.title==row.name and card.primary.text==row.button and card.primary.action=="go",row.id.." the row's name and key")
			assert(card.hero.kind=="icon"and card.hero.icon==row.icon,row.id.." the row's icon")
			if row.id=="park"or row.id=="dash"then assert(card.more and card.more.set==row.id,row.id.." More opens its How it works set")end
		end
		local function thing(id,extra)
			local c={row={name="N",line="2 finds waiting",icon="sparkle",button="Show me"},learn=learn}
			for k,v in pairs(extra or {})do c[k]=v end
			return Cards.thing(id,c)
		end
		-- the Dash's Stars chip only with its prizes on; its status only while a race gathers or runs
		local function has(card,key,vars)for _,f in ipairs(card.facts)do if f.text==UICopy.get(key,vars)then return true end end;return false end
		assert(not has(thing("dash",{dash={phase="idle"}}),"info.thing.dash.prizes",{done=0,total=5}),"no Stars chip without prizes")
		assert(thing("dash",{dash={phase="idle"}}).status==nil and thing("dash",{dash={phase="live"}}).status~=nil)
		assert(has(thing("style",{closet=true,eggs={deck="Deck Egg"}}),"info.thing.style.from",{egg="Deck Egg"})and has(thing("style",{closet=false}),"info.thing.style.buy"),
			"styles: the Deck Egg only while Deck style is a closet")
		assert(has(thing("dress",{rack=true,eggs={outfit="Outfit Egg"}}),"info.thing.dress.from",{egg="Outfit Egg"})and has(thing("dress",{rack=false}),"info.thing.dress.buy"))
		assert(thing("finds",{finds={waiting=0}}).status==nil and thing("finds",{finds={waiting=2}}).status.text=="2 finds waiting")
		assert(Cards.thing("finds",{row={name="F",line="Come back later",icon="sparkle",button="Show me",off=true}}).primary.off==true,"dimmed at 0")
		assert(Cards.thing("den",{})==nil)
	end)

	test("the Bonus Egg: four facts, the live clock in the pill, Hatch once ready",function()
		local nap=Cards.nest({hours=8,live="Hatches in 8 h · Egg 1 of 7",ready=false,gift={kindName="a hat",stars=10}})
		checkCard(nap,"nest",true)
		assert(#nap.facts==4 and nap.facts[1].icon=="clock"and nap.facts[2].icon=="gift"and nap.status.text=="Hatches in 8 h · Egg 1 of 7")
		assert(nap.facts[1].text==UICopy.get("info.nest.naps",{hours=8})and nap.facts[2].text==UICopy.get("info.nest.insideKind",{kind="a hat",stars=10}))
		assert(nap.primary.action=="close"and nap.primary.text==UICopy.get("info.gotIt")and nap.hero.kind=="nest"and nap.hero.ground=="grass")
		local ready=Cards.nest({hours=8,live="Hatch me!",ready=true,gift={stars=4}})
		assert(ready.primary.action=="hatch"and ready.primary.text==UICopy.get("info.hatch")and ready.status.state=="good")
		assert(ready.facts[2].text==UICopy.get("info.nest.insideStars",{stars=4}))
		assert(Cards.insideText({item="Bow Tie",stars=10})==UICopy.get("info.nest.inside",{item="Bow Tie",stars=10}))
	end)

	test("the wishing star row (FABLE-BRIEFS-2 1.3): only with ctx.wish; after finds, the race still last; dimmed, no ?",function()
		local base={park=true,finds={waiting=1},dash={phase="idle"}}
		assert(not string.find(ids(Page.rows(base)),"wish"),"off: no row")
		local on=table.clone(base);on.wish=true
		assert(ids(Page.rows(on))=="deck,park,finds,wish,dash","the order: "..ids(Page.rows(on)))
		local row=Page.rows(on)[4]
		assert(row.name==UICopy.get("things.wish.name")and row.line=="Watch for the wishing star at night"and row.off==true)
		assert(utf8.len(row.line)<=38,"Fable's cap")
		on.info=true
		local rows=Page.rows(on)
		assert(rows[#rows].id=="wish"and rows[#rows].help==nil,"info order: at the end, no ? (no card)")
		for _,r in ipairs(rows)do if r.id~="wish"then assert(r.help==r.id,r.id)end end
	end)

	test("Things to do order (brief 5): the new order, ticks in place, the Dash lesson leads, every row asks",function()
		local learn=Page.learn({})
		local all={info=true,learn=learn,park=true,finds={waiting=1},dash={phase="idle"}}
		assert(ids(Page.rows(all))=="deck,customize,dress,stats,dash,park,finds,quests,book,style","the order: "..ids(Page.rows(all)))
		all.gift="paint"
		assert(ids(Page.rows(all))=="gift,deck,customize,dress,stats,dash,park,finds,quests,book,style","a gift leads")
		learn.customize.done=true;learn.book.done=true
		local rows=Page.rows(all)
		assert(ids(rows)=="gift,deck,customize,dress,stats,dash,park,finds,quests,book,style","ticked rows stay in place")
		for _,r in ipairs(rows)do
			assert(r.help==r.id,r.id.." asks")
			if r.id=="customize"or r.id=="book"then assert(r.tick==true)end
			if r.id=="dress"then assert(r.tick==false)end
		end
		all.dashLesson=true
		assert(ids(Page.rows(all))=="gift,dash,deck,customize,dress,stats,park,finds,quests,book,style","the Dash lesson: after the gift")
		all.gift=nil
		assert(string.sub(ids(Page.rows(all)),1,10)=="dash,deck,","the Dash lesson leads")
		assert(ids(Page.rows({info=true,park=true}))=="deck,park","teach off: no learn rows")
		-- off: as before (the learn rows after the deck, ticked ones sink, the race last)
		local before={learn=learn,park=true,dash={phase="idle"}}
		assert(ids(Page.rows(before))=="deck,dress,stats,quests,style,customize,book,park,dash","off: today's order "..ids(Page.rows(before)))
		for _,id in ipairs(Page.InfoOrder)do assert(table.find(Cards.ThingOrder,id))end
		assert(#Page.InfoOrder==#Cards.ThingOrder)
		assert(Page.askDrawn({cols=2},false)==32 and Page.askDrawn({cols=1},true)==32 and Page.askDrawn({cols=1},false)>=32)
	end)

	return{passed=#cases,cases=cases}
end
