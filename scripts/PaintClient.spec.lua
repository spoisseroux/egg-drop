-- The colour system, the client half (COLOUR-SYSTEM-PLAN.md, architect review 5-8): the Paint Egg's tile taking the old
-- one's place (which stays while its saved result waits, so that reveal still reaches its acknowledge in EggHatchView),
-- its request, rows (hex dots, tier pills), sheet cards (the pet in each pick), reveal record and words, an unknown egg's
-- answer skipped (never drawn as an Outfit Egg); the Colour and Shine tabs' cards (Original, the old look, owned colours
-- by family and shade, More with only dealable colours counted), their requests and previews; the wear intent;
-- PetPalette's worn colours (exact hex, no blend) and the face ink (the mouth ivory, the eyes kept, never on doses);
-- Hue.appearance carrying the worn ids. Pure, no screen. Offline: scripts/run_dash_server_specs.py.
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Rack=require(client.RackShop)
	local Stage=require(client.GiftStage)
	local Panel=require(client.ColourPanel)
	local Intent=require(client.PaintWearIntent)
	local Pending=require(client.EggHatchPending)
	local P=require(Shared.PaintRack)
	local C=require(Shared.ColourCatalog)
	local Palette=require(Shared.PetPalette)
	local Hue=require(Shared.HueCatalog)
	local Daily=require(Shared.DailyRack)
	local Copy=require(Shared.UICopy)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local DAY=20430
	local BASE={"toy","look","stat"}
	local function snapshot(o)
		o=o or {}
		local outfit=Daily.view("pip",DAY,{},"random")
		outfit.full=false
		local rack={day=DAY,price=Daily.Price,mode="random",broken=false,outfit=outfit,pets={pip=outfit}}
		if o.paint~=false then
			local owned={colours=o.owned or {},mats=o.mats or {}}
			local paint=P.view(DAY,owned,o.mode or "random",o.missing or {"dot","ring","pebble"})
			paint.broken=false;paint.full=false;paint.owned=owned.colours;paint.mats=owned.mats;paint.worn=o.worn or {}
			rack.paint=paint
		end
		return {nectar=o.nectar or 500,rack=rack,pendingHueResult=o.pendingHueResult,petHues=o.petHues,petFinish=o.petFinish}
	end

	test("the Paint Egg's tile takes the old one's place; the old tile stays while its saved result waits",function()
		local s=snapshot()
		local order=Rack.order(BASE,s)
		assert(table.find(order,"paint")and not table.find(order,"look"),"the new Paint Egg alone")
		assert(table.find(order,"outfit")<table.find(order,"paint"))
		local waiting=snapshot({pendingHueResult={id="r1",itemId="rose",quantity=1,inventoryAfter=1}})
		order=Rack.order(BASE,waiting)
		assert(table.find(order,"look")and table.find(order,"paint"),"the old egg's result can still be opened")
		-- EggHatchView's own routing (View.ownPending, read from the file): the saved result belongs to the old tile
		local View,head=Pending(BASE)
		local own,kind=View.ownPending("look",waiting)
		assert(own and own.id=="r1"and kind=="look","its button opens the saved result")
		assert(not string.find(head,"colours")and not string.find(head,"ColourPanel"),"nothing gates the open before the routing")
		local off=snapshot({paint=false})
		assert(table.find(Rack.order(BASE,off),"look")and not table.find(Rack.order(BASE,off),"paint"),"off: the game before")
	end)
	test("the request, the rows (hex dots, tier pills) and the sheet's cards (the pet in each pick)",function()
		local s=snapshot()
		local view=Rack.eggView(s,"paint")
		assert(view and view.egg=="paint"and Rack.price(s,"paint")==P.Price)
		local r=Rack.request(s.rack,view,"id-1",false,"paint","pip")
		assert(r and r.egg=="paint"and r.petId=="pip"and r.price==P.Price and r.poolKey==view.poolKey and r.day==DAY)
		local rows=Rack.rows(view,"paint")
		assert(rows.egg=="paint"and #rows.rows>=#view.items)
		for _,row in ipairs(rows.rows)do
			if not row.info then
				local colour=C.colour(row.id)
				if colour then assert(row.color==colour.hex,"a colour's dot is its hex")end
				assert(type(row.pill)=="string"and row.tap==true)
			end
		end
		local sheet=Rack.sheet(view,{egg="paint",petId="pip"})
		assert(sheet.kind=="paint"and #sheet.cards>0)
		for _,card in ipairs(sheet.cards)do
			assert(card.kind=="paint"and card.paintId==card.id)
			local look=Rack.painted("pip",card.id)
			local kind=C.kind(card.id)
			if kind=="colour"then assert(look.mainColour==card.id and look.bodyRank==0)
			elseif kind=="mat"then assert(look.paintMat==card.id and look.finish==C.matLook(card.id).finish)
			else assert(look.charmVisible and look.charmShape==string.sub(card.id,7))end
		end
		assert(Rack.action(s,"paint").enabled)
		local rest=snapshot({owned={},nectar=0})
		assert(Rack.action(rest,"paint").short)
	end)
	test("the reveal: a rackPaint record with the kind from rack.last; a colour on the pet; an unknown egg is skipped",function()
		local record={id="op1",egg="paint",item="clover",rarity="common",pet="pip",kind="colour"}
		local r=Rack.stageRecord(record)
		assert(r.kind=="rackPaint"and r.paintKind=="colour")
		local result,recipe=Stage.result(r,{paintAppearance=Rack.painted("pip","clover")})
		assert(recipe=="hue"and result.paintLook.mainColour=="clover"and result.wearPet=="pip"and result.wearableId==nil)
		local charm=Stage.result(Rack.stageRecord({id="op2",egg="paint",item="charm_ring",rarity="epic",pet="pip",kind="charm"}),{})
		assert(charm.itemId=="charm_ring")
		local w=Stage.words(r,{text=function(key,vars)return Copy.get(key,vars)end,pet="Bear"})
		assert(w.primary==Copy.get("colours.reveal.use")and w.secondary==Copy.get("rack.reveal.later"))
		local o=Rack.outcome({action="rackEgg",status="Saved",rack=record},"paint")
		assert(o.kind=="reveal")
		local unknown=Rack.outcome({action="rackEgg",status="Saved",rack={id="x",egg="later_egg",item="thing",pet="pip"}})
		assert(unknown.kind=="refresh","an egg this build does not know is never shown as an Outfit Egg")
		assert(Rack.unknownEgg("later_egg")and not Rack.unknownEgg("paint")and not Rack.unknownEgg(nil))
	end)
	test("the Colour tab: Original, the old paint while doses are on, owned colours by family and shade, More (dealable only)",function()
		local doses={pip={main={rose=2,tide=0,citrus=0,iris=0},secondary={rose=0,tide=0,citrus=0,iris=0},legacyLocked={main=true,secondary=false}}}
		local s=snapshot({owned={tide=true,watermelon=true,cotton_candy=true,rose=true,sky_blue=true},petHues=doses})
		local cards=Panel.cards(s,"pip","main",true)
		assert(cards[1].id=="c:original"and not cards[1].current)
		assert(cards[2].id=="c:none"and cards[2].current,"the old paint is worn until a pick")
		local ids={};for _,c in ipairs(cards)do table.insert(ids,c.id)end
		assert(table.concat(ids,",")=="c:original,c:none,c:watermelon,c:cotton_candy,c:rose,c:sky_blue,c:tide,c:more",table.concat(ids,","))
		local more=cards[#cards]
		local dealable=0;for _,row in ipairs(C.Rows)do if C.dealable(row.id)then dealable+=1 end end
		assert(more.action=="hatch"and string.find(more.line,tostring(dealable-5)),"held colours are not counted")
		-- the secondary channel has no doses: Original is current, no old-paint card
		local second=Panel.cards(s,"pip","secondary",true)
		assert(second[1].current and second[2].id~="c:none")
		-- a worn pick is current; the request
		local worn=snapshot({owned={tide=true},worn={pip={main="tide"}}})
		local list=Panel.cards(worn,"pip","main",true)
		local tide;for _,c in ipairs(list)do if c.id=="c:tide"then tide=c end end
		assert(tide.current and tide.action=="current"and not tide.enabled)
		local req=Panel.request(list[1],"pip","main")
		assert(req.petId=="pip"and req.channel=="main"and req.colourId=="original")
		assert(Panel.request(tide,"pip","main")==nil)
	end)
	test("the Shine tab: Standard, the old shine, owned finishes (a gloss jar is Glossy only), More",function()
		local s=snapshot({mats={gloss=true},petFinish={pip={sheen=2,jelly=0}}})
		local cards=Panel.matCards(s,"pip",true)
		assert(cards[1].id=="m:standard"and cards[2].id=="m:none"and cards[2].current and cards[3].id=="m:gloss")
		assert(cards[#cards].id=="m:more")
		local req=Panel.request(cards[3],"pip","main")
		assert(req.channel=="mat"and req.colourId=="gloss")
		-- previews: nothing saved
		local a={finish="standard",sheen=2,jellyStage=0,oldLook={finish="standard",sheen=2,jellyStage=0}}
		local p=Panel.preview(a,"m:gloss","main");assert(p.finish=="gloss"and p.sheen==0 and p.paintMat=="gloss")
		p=Panel.preview(p,"m:none","main");assert(p.paintMat==nil and p.sheen==2)
		p=Panel.preview({},"c:clover","secondary");assert(p.secondaryColour=="clover"and p.mainColour==nil)
		p=Panel.preview({mainColour="clover"},"c:none","main");assert(p.mainColour==nil)
		assert(not Panel.on({})and Panel.on(s))
	end)
	test("the wear intent: one pick in flight, Retrying keeps its id, a refusal lets go kindly, a timeout too",function()
		local sent,now={},0
		local i=Intent.new({id=function()return tostring(#sent+1)end,clock=function()return now end,send=function(v)table.insert(sent,v)end})
		assert(i:wear("pip","main","clover")and not i:wear("pip","main","rose"),"one at a time")
		local id=sent[1].id
		assert(not i:receive({action="paintWear",id="other",status="Saved"}))
		assert(i:receive({action="paintWear",id=id,status="Retrying"})and i.pending and i.status=="Retrying")
		assert(i:retry()and sent[2].id==id,"the same id again")
		assert(i:receive({action="paintWear",id=id,status="Saved"})and i.pending==nil)
		assert(i:wear("pip","mat","gloss"))
		assert(i:receive({action="paintWear",id=sent[3].id,status="Rejected",reason="NotOwned"})and i.message==Copy.get("colours.reason.NotOwned"))
		assert(i:wear("pip","main","rose"));now=Intent.Timeout+1
		assert(i:step(now)and i.pending==nil)
	end)
	-- Colour3 by value (Studio's Color3 compares by value; the offline mock's does not)
	local function eq(a,b)return a~=nil and b~=nil and math.abs(a.R-b.R)<1e-6 and math.abs(a.G-b.G)<1e-6 and math.abs(a.B-b.B)<1e-6 end
	test("PetPalette: a worn colour is its hex (no blend); original; an unknown id keeps the old look",function()
		local base=Palette.resolve("pip")
		local doses={rose=3,tide=0,citrus=0,iris=0}
		local blended=Palette.resolve("pip",{mainDoses=doses,secondaryDoses=Hue.emptyCounts()})
		local worn=Palette.resolve("pip",{mainDoses=doses,secondaryDoses=Hue.emptyCounts(),mainColour="clover"})
		assert(eq(worn.body,Color3.fromHex(C.colour("clover").hex)),"the worn colour wins over the doses")
		assert(not eq(blended.body,worn.body))
		local original=Palette.resolve("pip",{mainDoses=doses,secondaryDoses=Hue.emptyCounts(),mainColour="original"})
		assert(eq(original.body,base.body))
		local unknown=Palette.resolve("pip",{mainDoses=doses,secondaryDoses=Hue.emptyCounts(),mainColour="later_colour"})
		assert(eq(unknown.body,blended.body))
		local second=Palette.resolve("pip",{secondaryColour="lilac"})
		assert(eq(second.secondary,Color3.fromHex(C.colour("lilac").hex))and eq(second.body,base.body))
		local white=Palette.resolve("pip",{secondaryColour="original",secondaryWhite=true})
		assert(not eq(white.secondary,base.secondary),"original second colour follows the free White")
	end)
	test("face ink: on an ink row worn on the body only the mouth turns ivory; the eyes keep their ink; doses never flip",function()
		local base=Palette.resolve("pip")
		assert(not eq(base.mouth,base.ivory))
		for _,row in ipairs(C.Rows)do
			local p=Palette.resolve("pip",{mainColour=row.id})
			assert(eq(p.face,base.face)and eq(p.blush,base.blush)and eq(p.ivory,base.ivory),"eyes and blush keep their own")
			if row.ink=="ivory"then assert(eq(p.mouth,base.ivory),row.id.." mouth ivory")else assert(eq(p.mouth,base.mouth),row.id)end
			local s=Palette.resolve("pip",{secondaryColour=row.id})
			assert(eq(s.mouth,base.mouth),"the second colour never inks the face")
		end
		for rose=0,5 do
			local p=Palette.resolve("pip",{mainDoses={rose=rose,tide=5,citrus=0,iris=5},secondaryDoses=Hue.emptyCounts()})
			assert(eq(p.mouth,base.mouth)and eq(p.face,base.face),"a dosed blend never flips")
		end
	end)
	test("every word the colour system uses exists; kid safety: no clock word in any of them",function()
		for _,K in pairs({Rack.Kinds.paint})do
			for field,key in pairs(K)do if field~="shell"and field~="press"and field~="field"then assert(Copy.has(key),key)end end
		end
		for _,field in ipairs({"name","line","description","per"})do assert(Copy.has("hatch.egg.paint."..field))end
		for _,family in ipairs(C.Families)do assert(Copy.has("colours.family."..family),family)end
		for _,tier in ipairs(C.Tiers)do assert(Copy.has("colours.tier."..tier))end
		for _,row in ipairs(C.Mats)do assert(Copy.has("colours.mat."..row.id))end
		local bad={"hour","minute","second","{h","left","last chance","only today","today only","hurry","ends","expire","timer",
			"countdown","clock","tonight","until","before it","gone soon","don't miss","limited"}
		local scanned=0
		local function walk(node)
			for _,v in pairs(node)do
				if type(v)=="table"then walk(v)
				elseif type(v)=="string"then
					scanned+=1
					local low=string.lower(v)
					for _,word in ipairs(bad)do assert(not string.find(low,word,1,true),"'"..word.."' in: "..v)end
				end
			end
		end
		walk(Copy.Table.colours);walk(Copy.Table.hatch.egg.paint)
		assert(scanned>40)
	end)
	test("Hue.appearance carries the worn ids; nil worn is the old token exactly",function()
		local hues=Hue.appearance(nil,"pip",nil,{main="clover",secondary="original",mat="gloss"})
		assert(hues.mainColour=="clover"and hues.secondaryColour=="original"and hues.paintMat=="gloss")
		local plain=Hue.appearance(nil,"pip",nil)
		assert(plain.mainColour==nil and plain.secondaryColour==nil and plain.paintMat==nil and plain.body=="original")
	end)
	return {passed=#cases,cases=cases}
end
