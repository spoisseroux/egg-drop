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
			-- beta 59 note c: a colour previews on both channels (the secondary drawn as its tone)
			if kind=="colour"then assert(look.mainColour==card.id and look.secondaryColour==card.id and look.bodyRank==0)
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
	test("the Materials tab: Standard, the old material, then every dealable finish (owned wearable, the rest locked)",function()
		local s=snapshot({mats={gloss=true},petFinish={pip={sheen=2,jelly=0}}})
		local cards=Panel.matCards(s,"pip",true)
		assert(cards[1].id=="m:standard"and cards[2].id=="m:none"and cards[2].current)
		local byId,order={},{}
		for _,c in ipairs(cards)do byId[c.id]=c;table.insert(order,c.id)end
		-- beta 60 row 7: the catalogue's order, every finish the egg can deal; Glassy is held (ColourCatalog.Hold): absent
		assert(table.concat(order,",")=="m:standard,m:none,x:matte,x:satin,m:gloss,x:jelly,x:glitter,x:pearl,x:velvet,x:metallic,x:frosted","order: "..table.concat(order,","))
		assert(not byId["m:more"]and not byId["x:glassy"]and not byId["m:glassy"],"no More card; a held finish is not listed")
		local req=Panel.request(byId["m:gloss"],"pip","main")
		assert(req.channel=="mat"and req.colourId=="gloss")
		-- a locked card: its own id and action, never a wear; its button opens the Customization Egg
		local jelly=byId["x:jelly"]
		assert(jelly.locked and jelly.lock and jelly.action=="hatch"and jelly.enabled and jelly.name=="Jelly")
		assert(jelly.button==Copy.get("colours.panel.lockedButton")and jelly.button=="Customization Egg")
		assert(jelly.line=="From the Customization Egg"and jelly.status==Copy.get("colours.panel.locked"))
		assert(Panel.request(jelly,"pip","main")==nil,"a locked card never builds a paintWear")
		local hatched,worn=0,0
		local wear={wear=function()worn+=1;return true end}
		assert(Panel.act(jelly,{wear=wear,hatch=function()hatched+=1;return true end},"pip","main")and hatched==1 and worn==0)
		assert(not Panel.matCards(s,"pip",false)[3].enabled,"not ready: a locked card is not pressable either")
		-- a held finish someone already owns stays wearable
		local held=Panel.matCards(snapshot({mats={glassy=true}}),"pip",true)
		local seen=false;for _,c in ipairs(held)do if c.id=="m:glassy"then seen=true;assert(c.action=="wear")end end
		assert(seen,"an owned held finish is still listed")
		-- every material owned: no locked card left
		local all={};for _,row in ipairs(require(game.ReplicatedStorage.Shared.ColourCatalog).Mats)do all[row.id]=true end
		for _,c in ipairs(Panel.matCards(snapshot({mats=all}),"pip",true))do assert(not c.locked and string.sub(c.id,1,2)=="m:",c.id)end
		-- a locked card previews its finish (try it on; nothing saved) and is a ColourPanel card
		assert(Panel.isCard("x:jelly")and Panel.preview({},"x:jelly","main").paintMat=="jelly")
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
		-- beta 59 note c: the secondary channel draws a colour as its tone; the body draws it as its hex
		local second=Palette.resolve("pip",{secondaryColour="lilac"})
		assert(eq(second.secondary,C.secondaryTone(Color3.fromHex(C.colour("lilac").hex)))and eq(second.body,base.body))
		assert(not eq(second.secondary,Color3.fromHex(C.colour("lilac").hex)),"never the plain hex on the tummy & ears")
		local both=Palette.resolve("pip",{mainColour="lilac",secondaryColour="lilac"})
		assert(eq(both.body,Color3.fromHex(C.colour("lilac").hex))and eq(both.secondary,second.secondary))
		local white=Palette.resolve("pip",{secondaryColour="original",secondaryWhite=true})
		assert(not eq(white.secondary,base.secondary),"original second colour follows the free White")
	end)
	test("face ink: on an ink row worn on the body only the mouth turns ivory; the eyes keep their ink; doses never flip",function()
		local base=Palette.resolve("pip")
		assert(not eq(base.mouth,base.ivory))
		for _,row in ipairs(C.Rows)do
			local p=Palette.resolve("pip",{mainColour=row.id})
			-- beta (62) row 10: the blush follows the body (PetBlush.spec); the eyes keep their own
			assert(eq(p.face,base.face)and eq(p.ivory,base.ivory),"eyes keep their own")
			assert(eq(p.blush,Palette.blushFor(p.body,base.blush)),"the blush follows the body")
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
	-- Beta 59 note c (tone-on-tone): the secondary channel's tone of a colour.
	test("the secondary tone: hue kept, saturation x1.18 (cap 1), value x0.93; near-greys only darken x0.95; black stays",function()
		local function near(a,b,e)return math.abs(a-b)<=(e or 1e-4)end
		local function hueGap(a,b)local d=math.abs(a-b)%1;return math.min(d,1-d)end
		local T=C.Tone
		assert(T.sat==1.18 and T.value==.93 and T.grey==.08 and T.greyValue==.95)
		for _,row in ipairs(C.Rows)do
			local from=Color3.fromHex(row.hex)
			local to=C.secondaryTone(from)
			local h0,s0,v0=C.toHSV(from.R,from.G,from.B)
			local h1,s1,v1=C.toHSV(to.R,to.G,to.B)
			assert(to.R>=0 and to.R<=1 and to.G>=0 and to.G<=1 and to.B>=0 and to.B<=1,row.id.." in range")
			if s0<T.grey then
				assert(near(s1,s0,1e-3)and near(v1,v0*T.greyValue,1e-3),row.id.." a near-grey only darkens")
			else
				assert(hueGap(h0,h1)<1e-3,row.id.." keeps its hue")
				assert(near(s1,math.min(1,s0*T.sat),1e-3),row.id.." saturation x1.18: "..s0.." -> "..s1)
				assert(near(v1,v0*T.value,1e-3),row.id.." value x0.93")
			end
		end
		-- worked cases
		local red=C.secondaryTone(Color3.new(1,.5,.5)) -- h 0, s .5, v 1 -> s .59, v .93
		assert(near(red.R,.93)and near(red.G,.93*(1-.59))and near(red.B,red.G),"a pink tone")
		local vivid=C.secondaryTone(Color3.new(0,.9,.2)) -- s 1 stays 1 (the cap)
		local _,sv=C.toHSV(vivid.R,vivid.G,vivid.B);assert(near(sv,1)and near(vivid.G,.9*.93)and near(vivid.R,0))
		local white=C.secondaryTone(Color3.new(1,1,1))
		assert(near(white.R,.95)and near(white.G,.95)and near(white.B,.95),"white: a soft white, no tint")
		local cream=C.secondaryTone(Color3.new(1,.97,.94)) -- s .06: keeps its warmth, value x.95
		local hc,sc=C.toHSV(cream.R,cream.G,cream.B);local h0,s0=C.toHSV(1,.97,.94)
		assert(near(sc,s0,1e-3)and hueGap(hc,h0)<1e-3 and near(cream.R,.95),"a cream keeps its hue")
		local black=C.secondaryTone(Color3.new(0,0,0))
		assert(black.R==0 and black.G==0 and black.B==0,"black stays black")
		local grey=C.secondaryTone(Color3.new(.5,.5,.5));assert(near(grey.R,.475)and near(grey.B,.475))
	end)
	test("wearAll: main, then secondary after Saved and the gap; one pick in flight; a refusal or timeout drops the rest",function()
		local sent,now={},0
		local i=Intent.new({id=function()return tostring(#sent+1)end,clock=function()return now end,send=function(v)table.insert(sent,v)end})
		assert(i:wearAll("pip",{"main","secondary"},"clover"))
		assert(#sent==1 and sent[1].petId=="pip"and sent[1].channel=="main"and sent[1].colourId=="clover","main first")
		assert(not i:wear("pip","mat","gloss")and not i:wearAll("pip",{"main"},"rose"),"one pick in flight")
		assert(not i:step(1)and #sent==1,"nothing more before the answer")
		now=.1
		assert(i:receive({action="paintWear",id=sent[1].id,status="Saved"}))
		assert(#sent==1 and i.queue and i.status=="Pending"and i:busy(),"waits out the gap (the server's .3 s throttle)")
		assert(not i:wear("pip","mat","gloss"),"still one pick")
		now=Intent.Gap-.01;i:step(now);assert(#sent==1)
		now=Intent.Gap;i:step(now)
		assert(#sent==2 and sent[2].channel=="secondary"and sent[2].colourId=="clover"and sent[2].petId=="pip"and sent[2].id~=sent[1].id,
			"then the secondary, its own operation id")
		assert(i.queue==nil and i.pending)
		assert(i:receive({action="paintWear",id=sent[2].id,status="Saved"})and i.status=="Saved"and not i:busy())
		-- a late answer: the next goes at once
		sent={};now=0
		assert(i:wearAll("pip",{"main","secondary"},"rose"));now=5
		assert(i:receive({action="paintWear",id=sent[1].id,status="Saved"})and #sent==2 and sent[2].channel=="secondary")
		i:receive({action="paintWear",id=sent[2].id,status="Saved"})
		-- Retrying keeps the chain; a refusal drops it
		sent={};now=0
		assert(i:wearAll("pip",{"main","secondary"},"tide"))
		assert(i:receive({action="paintWear",id=sent[1].id,status="Retrying"})and i.queue~=nil)
		assert(i:retry()and sent[2].id==sent[1].id)
		assert(i:receive({action="paintWear",id=sent[1].id,status="Rejected",reason="NotOwned"})and i.queue==nil and not i:busy())
		now=10;i:step(now);assert(#sent==2,"nothing after a refusal")
		-- a timeout drops the rest
		sent={};now=0
		assert(i:wearAll("pip",{"main","secondary"},"tide"));now=Intent.Timeout+1
		assert(i:step(now)and i.queue==nil and not i:busy()and #sent==1)
		-- code review (beta 60): the chained secondary refused Throttled / Busy goes again (twice at most), never half-worn
		sent={};now=0
		assert(i:wearAll("pip",{"main","secondary"},"moss"))
		i:receive({action="paintWear",id=sent[1].id,status="Saved"});now=Intent.Gap;i:step(now)
		assert(#sent==2 and sent[2].channel=="secondary")
		assert(i:receive({action="paintWear",id=sent[2].id,status="Rejected",reason="Throttled"})and i:busy()and i.queue~=nil,"re-queued")
		now=now+Intent.Gap*2;i:step(now)
		assert(#sent==3 and sent[3].channel=="secondary"and sent[3].id~=sent[2].id,"the secondary again")
		assert(i:receive({action="paintWear",id=sent[3].id,status="Rejected",reason="Busy"})and i.queue~=nil,"a second try")
		now=now+Intent.Gap*2;i:step(now);assert(#sent==4)
		assert(i:receive({action="paintWear",id=sent[4].id,status="Rejected",reason="Busy"})and not i:busy()and i.status=="Rejected","then it lets go")
		-- a first-channel Throttled is the player's own pick: refused at once
		sent={};now=0
		assert(i:wearAll("pip",{"main","secondary"},"moss"))
		assert(i:receive({action="paintWear",id=sent[1].id,status="Rejected",reason="Throttled"})and not i:busy())
		-- one channel (a finish) and bad input
		sent={}
		assert(i:wearAll("pip",{"mat"},"gloss")and sent[1].channel=="mat"and i.queue==nil)
		i:receive({action="paintWear",id=sent[1].id,status="Saved"})
		assert(not i:wearAll("pip",{},"gloss")and not i:wearAll("pip",{"main",3},"gloss")and not i:wearAll("pip",nil,"gloss"))
	end)
	test("the Paint Egg reveal's Use it!: a colour wears main and secondary (in turn, as the reveal shows it); a finish the finish; a charm nothing",function()
		assert(table.concat(Rack.paintChannels("colour"),",")=="main,secondary")
		assert(table.concat(Rack.paintChannels("mat"),",")=="mat"and Rack.paintChannels("charm")==nil and Rack.paintChannels(nil)==nil)
		local s=snapshot({nectar=99999})
		local log={sent={},shown={},paint={},wire={}}
		local handler
		local now=0
		local intent=Intent.new({id=function()return "w"..(#log.wire+1)end,clock=function()return now end,send=function(v)table.insert(log.wire,v)end})
		local view={isOpen=function()return false end,close=function()end}
		local mount=Rack.mount({view=view,state=function()return s end,id=function()return "r"..(#log.sent+1)end,clock=function()return 0 end,
			result={OnClientEvent={Connect=function(_,fn)handler=fn;return {Disconnect=function()end}end}},
			send=function(r)table.insert(log.sent,r)end,arm=function()end,snapshot=function()end,defer=function()end,
			petId=function()return "pip"end,deliver=function(open)open();return true end,
			show=function(r,options)table.insert(log.shown,{r=r,options=options});return true end,
			paint=function(petId,channels,id)table.insert(log.paint,{petId=petId,channels=channels,id=id});intent:wearAll(petId,channels,id)end,
			deckArt=function()return nil end})
		local function buy(item,kind)
			assert(mount.press(function()end,"paint"),"the Paint Egg presses")
			local r=log.sent[#log.sent]
			handler({action="rackEgg",id=r.id,status="Saved",reason="Saved",rack={id=r.id,egg="paint",pet="pip",item=item,rarity="common",kind=kind}})
			local shown=log.shown[#log.shown]
			assert(shown and shown.r.kind=="rackPaint",item)
			shown.options.act()
			return shown
		end
		local shown=buy("clover","colour")
		assert(shown.options.paintAppearance.mainColour=="clover"and shown.options.paintAppearance.secondaryColour=="clover","the reveal shows both")
		local p=log.paint[1]
		assert(p.petId=="pip"and p.id=="clover"and table.concat(p.channels,",")=="main,secondary","Use it! asks for both channels")
		assert(#log.wire==1 and log.wire[1].channel=="main"and log.wire[1].colourId=="clover"and log.wire[1].petId=="pip")
		now=1;intent:receive({action="paintWear",id=log.wire[1].id,status="Saved"})
		assert(#log.wire==2 and log.wire[2].channel=="secondary"and log.wire[2].colourId=="clover","then the tummy & ears")
		intent:receive({action="paintWear",id=log.wire[2].id,status="Saved"})
		buy("gloss","mat")
		assert(table.concat(log.paint[2].channels,",")=="mat"and log.wire[3].channel=="mat"and log.wire[3].colourId=="gloss")
		intent:receive({action="paintWear",id=log.wire[3].id,status="Saved"})
		buy("charm_ring","charm")
		assert(#log.paint==2,"a charm wears nothing")
		mount.destroy()
	end)
	return {passed=#cases,cases=cases}
end
