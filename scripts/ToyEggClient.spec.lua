-- The daily Toy Egg (beta 54 note 5; artifacts/qa-2026-11-29-beta54/TOY-EGG-PLAN.md and its architect review), the
-- client half. The tile takes the Toy Egg's own place and the Toy Colour Egg's tile goes (one egg); "toy" is a rack
-- tile only while the snapshot carries `toyEgg` (review 6: isTile needs the snapshot); the request (the Toy Egg's price,
-- the pet that is out); the odds rows ("Original Ball", the colours' names and dots, "Yours", the rounded line); a tap
-- opens Today's toys on that card, the toy in that colour (an original: no skin); the reveal's record and "Use it!"
-- (the colour on, the toy out to play); restricted players' one "Next" row is the snapshot's next and Rack.roll's
-- (review 7); the first-egg pill hides after a toy egg (review 5); kindOf / eggOfView know the new egg (review 6).
-- Pure, no screen. Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.ToyEggClient)(Client).
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Rack=require(client.RackShop)
	local Stage=require(client.GiftStage)
	local Guide=require(client.FirstSpendGuide)
	local Daily=require(Shared.DailyRack)
	local Skins=require(Shared.ToySkins)
	local Toys=require(Shared.ToyCatalog)
	local Copy=require(Shared.UICopy)
	local Cards=require(Shared.InfoCards)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local DAY=20420
	local BASE={"toy","look","stat"}
	local ALLTOYS={ball=true,bone=true,sparkler=true,wobble_top=true,squeaky_carrot=true,pocket_deck=true}
	-- A snapshot as RackState.public draws it with toy_daily on (o.daily == false: off).
	local function snapshot(o)
		o=o or {}
		local outfit=Daily.view("pip",o.day or DAY,{},o.mode or "random",false)
		outfit.full=false
		local rack={day=o.day or DAY,price=Daily.Price,mode=outfit.mode,broken=false,outfit=outfit,pets={pip=outfit}}
		local unlocks=o.unlocks or {}
		local toy=Skins.view(o.day or DAY,unlocks,o.skins or {},o.mode or "random")
		toy.price=Skins.Price;toy.broken=false;toy.full=false;toy.owned=o.skins or {};toy.worn=o.worn or {}
		rack.toy=toy
		if o.daily~=false then
			local egg=Skins.dailyView(o.day or DAY,unlocks,o.skins or {},o.mode or "random")
			egg.price=Toys.Cost;egg.broken=false;egg.full=false
			rack.toyEgg=egg
		end
		return {nectar=o.nectar or 500,toyUnlocks=unlocks,petToys=o.petToys or {},gifts=o.gifts,rack=rack,revision=5,status="Ready",inventoryMask=1}
	end

	test("the tiles: the daily Toy Egg takes the Toy Egg's place; no Toy Colour Egg tile; off is the tiles before",function()
		local s=snapshot({unlocks={ball=true}})
		assert(table.concat(Rack.tiles(s),",")=="outfit,toy",table.concat(Rack.tiles(s),","))
		assert(not table.find(Rack.tiles(s),"toycolour"),"one egg: the Toy Colour Egg folds in")
		assert(table.concat(Rack.order(BASE,s),",")=="toy,outfit,look,stat",table.concat(Rack.order(BASE,s),","))
		assert(table.concat(Rack.order({"look"},s),",")=="toy,outfit,look","a list without it gets it first")
		local off=snapshot({unlocks={ball=true},daily=false})
		assert(table.concat(Rack.tiles(off),",")=="outfit,toycolour"and table.concat(Rack.order(BASE,off),",")=="toy,toycolour,outfit,look,stat")
		-- review 6: "toy" is a rack tile only with the snapshot's toyEgg
		assert(Rack.isTile("toy",s)and not Rack.isTile("toy",off)and not Rack.isTile("toy")and not Rack.isTile("toy",{}))
		assert(Rack.isTile("outfit",s)and Rack.isTile("toycolour",s)and not Rack.isTile("look",s)and not Rack.isTile(nil,s))
		assert(Rack.kindOf("toy")=="toy"and Rack.kindOf("nope")=="outfit")
		assert(not Rack.New.toy,"the Toy Egg's tile is not new")
	end)

	test("the request: the Toy Egg's price from ToyCatalog, the pet that is out, the view's pool key; rest and Stars",function()
		local s=snapshot()
		local r=Rack.request(s.rack,s.rack.toyEgg,"t1",false,"toy","pip")
		assert(r.egg=="toy"and r.price==Toys.Cost and r.petId=="pip"and r.day==DAY and r.mode=="random"and r.poolKey==s.rack.toyEgg.poolKey)
		assert(Rack.price(s,"toy")==Toys.Cost)
		local a=Rack.action(s,"toy");assert(a.enabled and a.text==Copy.get("rack.hatch",{count=Toys.Cost}))
		local poor=snapshot({nectar=Toys.Cost-1});assert(Rack.action(poor,"toy").short==1)
		local all={};for _,row in ipairs(Skins.Rows)do all[row.id]=true end
		local done=snapshot({unlocks=ALLTOYS,skins=all})
		assert(done.rack.toyEgg.rest)
		local d=Rack.action(done,"toy");assert(not d.enabled and d.note==Copy.get("rack.toyEgg.rest"))
		assert(Rack.request(done.rack,done.rack.toyEgg,"t2",false,"toy","pip")==nil,"a resting egg sends nothing")
		local o=Rack.outcome({status="Rejected",reason="RackDone"},"toy");assert(o.kind=="message"and o.text==Copy.get("rack.toyEgg.rest"))
	end)

	test("the odds rows: originals read the toy's own name, colours their names and dots; owned rows are Yours; all tappable",function()
		local s=snapshot({unlocks={ball=true}})
		local view=s.rack.toyEgg
		local odds=Rack.rows(view,"toy")
		assert(odds.egg=="toy"and odds.label==Copy.get("rack.toyEgg.label")and odds.per==Copy.get("rack.toyEgg.line"))
		local rows=0
		for _,r in ipairs(odds.rows)do
			if not r.info then
				rows+=1
				assert(r.tap==true and r.pill~=nil)
				local row=Skins.dailyRow(r.id)
				if row.original then assert(r.name==Copy.get("rack.toyEgg.original",{toy=Toys.ById[row.toy].name}),r.name)
				else assert(r.name==row.name and r.color==row.hex)end
				if row.original and row.toy=="ball"then assert(r.owned and r.value==Copy.get("rack.yours"))end
			end
		end
		assert(rows==6)
		assert(Rack.eggOfView(view)=="toy"and Rack.eggOfView(s.rack.toy)=="toycolour","the views say which egg they are")
		-- the tapped row opens Today's toys on that card: the toy in that colour (an original: its own colour)
		for _,item in ipairs(view.items)do
			local sheet=Rack.sheet(view,{egg="toy",focus=item.id,petId="pip"})
			assert(sheet.kind=="toy"and sheet.title==Copy.get("rack.toyEgg.title"))
			local card=sheet.cards[sheet.focus]
			assert(card.id==item.id and card.kind=="toy"and card.toy==item.toy and not card.locked)
			if item.original then assert(card.skin==nil and card.original)else assert(card.skin==item.id)end
		end
	end)

	test("review 7: restricted players see one Next row, the snapshot's next and Rack.roll's, never a roll",function()
		for d=DAY,DAY+9 do
			local s=snapshot({day=d,mode="fixed",unlocks={ball=true}})
			local view=s.rack.toyEgg
			local odds=Rack.rows(view,"toy")
			assert(odds.restricted and #odds.rows==1)
			assert(odds.rows[1].id==view.next and Daily.roll(view,nil)==view.next and Daily.roll(view,.99)==view.next)
			local server=Skins.dailyView(d,{ball=true},{},"fixed")
			assert(server.next==view.next and server.poolKey==view.poolKey)
		end
	end)

	test("the reveal: the Toy Egg's stage of the toy (colour or original); Use it! wears the colour and puts the toy out",function()
		local s=snapshot({unlocks={ball=true}})
		local skin,original
		for _,item in ipairs(s.rack.toyEgg.items)do if item.original then original=original or item else skin=skin or item end end
		local r,egg=Rack.stageRecord({id="e1",item=skin.id,rarity=skin.rarity,pet="pip"},"toy")
		assert(egg=="toy"and r.kind=="rackToy"and r.toy==skin.toy and not r.original)
		local result,recipe=Stage.result(r,{})
		assert(recipe=="toy"and result.toyId==skin.toy and result.toySkin==skin.id)
		if original then
			local o=Rack.stageRecord({id="e2",item=original.id,rarity="common",pet="pip",egg="toy"})
			assert(o.kind=="rackToy"and o.toy==original.toy and o.original)
		end
		-- Use it!: a colour not worn yet goes on; the toy goes out when the pet is not holding it
		local plan=Rack.toyUse(s,"pip","ball","ball_sky")
		assert(plan.wear=="ball_sky"and plan.hold==true)
		local worn=snapshot({unlocks={ball=true},worn={ball="ball_sky"},petToys={pip="ball"}})
		plan=Rack.toyUse(worn,"pip","ball","ball_sky");assert(plan.wear==nil and plan.hold==false,"already worn and held")
		plan=Rack.toyUse(worn,"pip","bone",nil);assert(plan.wear==nil and plan.hold==true,"an original: only the hold")
		assert(next(Rack.toyUse(nil,"pip",nil,nil))==nil)
		-- the mount's wiring: the press cranks the Toy shell, Use it! wears then (after HoldAfter) holds
		local log={sent={},armed={},worn={},held={},deferred={}}
		local handler
		local view={isOpen=function()return false end,close=function()end}
		local shown
		local mount=Rack.mount({view=view,state=function()return s end,id=function()return "r"..(#log.sent+1)end,clock=function()return 0 end,
			result={OnClientEvent={Connect=function(_,fn)handler=fn;return {Disconnect=function()end}end}},
			send=function(req)table.insert(log.sent,req)end,arm=function(_,action)table.insert(log.armed,action)end,
			snapshot=function()end,defer=function(t,fn)table.insert(log.deferred,t);fn()end,petId=function()return "pip"end,
			deliver=function(open,shell)log.shell=shell;open();return true end,
			show=function(rec,options)shown={r=rec,options=options};return true end,
			wearToy=function(toyId,skinId)table.insert(log.worn,toyId..":"..skinId)end,
			holdToy=function(petId,toyId)table.insert(log.held,petId..":"..toyId)end,
			toast=function(text)log.toast=text end})
		assert(mount.press(function()end,"toy"))
		local req=log.sent[1]
		assert(req.egg=="toy"and req.price==Toys.Cost and log.armed[1]=="toyBuy")
		handler({action="rackEgg",id=req.id,status="Saved",reason="Saved",rack={id=req.id,egg="toy",pet="pip",item=skin.id,rarity=skin.rarity}})
		assert(log.shell=="Toy"and shown and shown.r.kind=="rackToy")
		shown.options.act()
		assert(log.worn[1]==skin.toy..":"..skin.id and log.held[1]=="pip:"..skin.toy and log.deferred[1]==Rack.HoldAfter)
		assert(log.toast==Copy.get("rack.toyEgg.worn",{item=skin.name}))
		mount.destroy()
	end)

	test("review 5: after a toy egg the first-egg pill hides (stage done), with no toy receipt",function()
		local state={revision=3,status="Ready",inventoryMask=1,nectar=40,toyUnlocks={ball=true},petToys={},
			rack={v=1,last={op="x",egg="toy",pet="pip",item="ball_sky",rarity="common",day=DAY},toy={owned={ball_sky=true},worn={ball="ball_sky"}}}}
		local stage=Guide.stage(state,{eligible=true})
		assert(stage=="done"and Guide.shown(stage,false)~="purchase"and Guide.shown(stage,true)~="purchase",tostring(stage))
		local before={revision=1,status="Ready",inventoryMask=1,nectar=Toys.Cost,toyUnlocks={},petToys={}}
		assert(Guide.stage(before,{eligible=true})=="purchase","before it, the pill is offered")
	end)

	test("the words and the card: every key the egg uses exists; the info card says daily, never 'toys left'",function()
		for _,key in pairs(Rack.Kinds.toy)do
			if type(key)=="string"and string.find(key,"%.")then assert(Copy.has(key),key)end
		end
		for _,key in ipairs({"rack.toyEgg.name","rack.toyEgg.original","hatch.egg.toyDaily.description","info.egg.toyDaily.tagline","info.egg.toyDaily.per"})do
			assert(Copy.has(key),key)
		end
		for _,key in ipairs({"rack.toyEgg.line","rack.toyEgg.rest","rack.toyEgg.restButton","hatch.egg.toyDaily.description"})do
			local text=string.lower(Copy.get(key))
			for _,word in ipairs({"hour","minute","second","left","hurry","last chance","only today","ends"})do
				assert(not string.find(text,word,1,true),key..": "..word)
			end
		end
		local card=Cards.egg("toy",{name="Toy Egg",price=Toys.Cost,daily=true,left=0})
		assert(card.tagline==Copy.get("info.egg.toyDaily.tagline")and card.status==nil,"never 'All collected' while colours remain")
		local flat=Cards.egg("toy",{name="Toy Egg",price=Toys.Cost,left=0})
		assert(flat.tagline==Copy.get("info.egg.toy.tagline")and flat.status~=nil,"off: the card as before")
	end)

	return {passed=#cases,cases=cases}
end
