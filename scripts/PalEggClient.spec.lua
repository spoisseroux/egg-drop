-- The Pal Egg, lane B (artifacts/pals-2026-12-26/PLAN.md, lane B and its architect review), the client half:
--   Off      no rack.pal: today's tiles, order, rows, requests and free eggs; no FREE sticker, no aim
--   Tile     first in the order, the live price, FREE at 0, the odds and the guarantee, "Next:" when restricted, rest
--   Buying   the rack egg request at the view's own price (0 for the first pal: no `free`, no bank), petId the Bear's
--   Reveal   the stage record; the pal's own tier (legendary is the Rare jackpot); PalReveal gives the camera back ONCE on
--            every way out, and sends Meet only for Meet
--   Words    every key there, no clock or pressure word
-- Offline: DASH_SPECS="PalEggClient" python scripts/run_dash_server_specs.py. The screens themselves (Hatch eggs, the
-- stage, Companions, the Book) need the engine: Studio.
return function(client,offline)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local ALL={"puddle","wick","orbit","bloom_pip","foxfire_wick","eclipse_orbit"}
	local t=offline.fresh("new")
	local Pal=t.require(t.shared.PalEgg)
	assert(Pal.inject({on=true,ready=ALL}))
	local Rack=t.require(t.client.RackShop)
	local Copy=t.require(t.shared.UICopy)
	local Cards=t.require(t.shared.InfoCards)
	local Daily=t.require(t.shared.DailyRack)
	local Teach=t.require(t.shared.TeachMarks)
	local Reveal=t.require(t.client.PalReveal)
	local BASE={"toy","look","stat"}
	local DAY=20420
	local DONE=0 -- the graduated save's mark
	for mask=0,30 do if Teach.has(bit32.lshift(1,mask),"done")then DONE=bit32.lshift(1,mask)end end
	assert(Teach.has(DONE,"done"))
	local function snapshot(o)
		o=o or {}
		local outfit=Daily.view("pip",DAY,{},o.mode or "random",false)
		outfit.full=false
		local rack={day=DAY,price=Daily.Price,mode=o.mode or "random",broken=o.broken==true,outfit=outfit,pets={pip=outfit}}
		if o.pal~=false then
			rack.pal=Pal.view(o.mask or 1,o.mode or "random",o.ready)
			if o.broken then rack.pal.rest=true end
		end
		return {nectar=o.nectar or 500,rack=rack,teachMask=o.teach or DONE,inventoryMask=o.mask or 1,lastHatch=o.lastHatch,status=o.status}
	end
	local function list(t)return table.concat(t,",")end

	test("off: no rack.pal is today's Hatch eggs (tiles, order, free eggs, no sticker, no aim, no request)",function()
		local s=snapshot({pal=false})
		assert(not table.find(Rack.tiles(s),"pal")and not table.find(Rack.order(BASE,s),"pal"))
		assert(list(Rack.order(BASE,s))=="toy,outfit,look,stat",list(Rack.order(BASE,s)))
		assert(not Rack.isTile("pal",s)and not Rack.palFree(s)and not Rack.palAim(s,nil)and Rack.palFound(s)==nil)
		assert(Rack.price(s,"pal")==nil or not Rack.action(s,"pal").enabled,"nothing to press")
		assert(Rack.action(s,"outfit").text==Copy.get("rack.hatch",{count=Daily.Price}),"the Outfit Egg is as it was")
		-- the build flag off too: the client of today
		local R=require(client.RackShop)
		assert(list(R.order(BASE,s))==list(Rack.order(BASE,s)))
	end)

	test("the tile leads the list; the price is live; the first pal is free (a price of 0, never a banked egg)",function()
		local first=snapshot({mask=1,nectar=0})
		assert(Rack.order(BASE,first)[1]=="pal"and Rack.isTile("pal",first)and Rack.New.pal==true)
		assert(Rack.palFree(first)and Rack.price(first,"pal")==0 and Rack.freeBank(first,"pal")==nil)
		local a=Rack.action(first,"pal")
		assert(a.enabled and a.free and not a.short and a.note==Copy.get("palEgg.free")and a.text==Copy.get("onbGift.shop.hatch"))
		local prices,mask={0,40,70,110,160,220},1
		for index,row in ipairs(Pal.Rows)do
			local s=snapshot({mask=mask})
			assert(Rack.price(s,"pal")==prices[index],"price "..index)
			if index>1 then
				assert(not Rack.palFree(s)and Rack.action(s,"pal").text==Copy.get("rack.hatch",{count=prices[index]}))
				local poor=Rack.action(snapshot({mask=mask,nectar=prices[index]-5}),"pal")
				assert(not poor.enabled and poor.short==5,"short of Stars asks as for any egg")
			end
			mask+=bit32.lshift(1,row.bit)
		end
		assert(not Rack.palFree(snapshot({broken=true})),"a broken rack is not free")
	end)

	test("the aim: free, graduated, no gift egg, no hatch waiting, no save under way",function()
		assert(Rack.palAim(snapshot(),nil))
		assert(not Rack.palAim(snapshot(),{egg="toy"}),"never over a gift egg")
		assert(not Rack.palAim(snapshot({teach=0}),nil),"never in the first session")
		assert(not Rack.palAim(snapshot({lastHatch={id="x"}}),nil)and not Rack.palAim(snapshot({status="Busy"}),nil))
		assert(not Rack.palAim(snapshot({mask=3}),nil),"not once it costs Stars")
		assert(not Rack.palAim(nil,nil))
	end)

	test("the odds: every pal left with its chance and its own colour; Legendary by name; the guarantee; none is a button",function()
		local view=snapshot().rack.pal
		local block=Rack.rows(view)
		assert(#block.rows==6 and block.per==Copy.get("hatch.egg.pal.per")and block.label==Copy.get("palEgg.label")and block.egg=="pal")
		local sum=0
		for index,row in ipairs(block.rows)do
			assert(row.id==Pal.Rows[index].id and row.name==Pal.Rows[index].name and row.tap==false)
			assert(row.color=="#"..Pal.Rows[index].color:ToHex())
			sum+=tonumber((string.gsub(row.value,"%%","")))
		end
		assert(math.abs(sum-100)<.11,"adds up: "..sum)
		assert(block.rows[1].value=="30%"and block.rows[6].value=="3%"and block.rows[6].pill==Copy.get("palEgg.rarity.legendary"))
		assert(Rack.palLine(view)=="Always a new pal. All 6 in 6 eggs.")
		-- the count is the pals the egg really gives: those ready
		assert(Rack.palLine(Pal.view(1,"random",{"puddle","wick"}))=="Always a new pal. All 2 in 2 eggs.")
		assert(Rack.palLine(Pal.view(1,"random",{"puddle"}))==Copy.get("palEgg.lineOne"))
		local left=Rack.rows(Pal.view(3,"random")).rows
		assert(left[1].id=="wick"and left[5].id=="eclipse_orbit"and(left[6]==nil or left[6].info),"an owned pal is out of the egg")
	end)

	test("restricted: 'Next:' names the one pal, no chances",function()
		local block=Rack.rows(snapshot({mode="fixed"}).rack.pal)
		assert(block.restricted and block.label==Copy.get("hatch.next.label")and #block.rows==1 and block.rows[1].id=="puddle")
		assert(not string.find(tostring(block.rows[1].value or ""),"%%")or block.rows[1].value=="100%")
	end)

	test("every pal found: 6/6, one kind line, the button rests, nothing can be asked",function()
		local s=snapshot({mask=127})
		assert(Rack.palFound(s)=="6/6"and not Rack.palFree(s))
		local block=Rack.rows(s.rack.pal)
		assert(#block.rows==0 and block.empty==Copy.get("palEgg.rest"))
		local a=Rack.action(s,"pal")
		assert(not a.enabled and a.text==Copy.get("palEgg.restButton")and a.note==nil and not a.short)
		assert(Rack.request(s.rack,s.rack.pal,"r1",false,"pal","pip")==nil)
		assert(Rack.palFound(snapshot({broken=true}))==nil,"a rack at rest is not 'all found'")
	end)

	test("the request: the rack's day, the view's price, mode and key, the Bear's id; 0 for the free pal with no free or bank",function()
		local sent={}
		local buyer=Rack.buyer({id=function()return "id"..#sent end,send=function(r)table.insert(sent,r)end,clock=function()return 0 end})
		local s=snapshot()
		assert(buyer:press(s,"pip",false,"pal",nil))
		local r=sent[1]
		assert(r.egg=="pal"and r.price==0 and r.day==DAY and r.mode=="random"and r.poolKey==s.rack.pal.poolKey and r.petId=="pip")
		assert(r.free==nil and r.bank==nil)
		local paid=Rack.request(snapshot({mask=3}).rack,snapshot({mask=3}).rack.pal,"r2",false,"pal","pip")
		assert(paid.price==40 and paid.free==nil)
	end)

	test("the answers and the stage record: the pal, on its own tier",function()
		local o=Rack.outcome({status="Saved",rack={id="p1",egg="pal",item="eclipse_orbit",rarity="legendary",pet="pip"}},"pal")
		assert(o.kind=="reveal")
		local r,egg=Rack.stageRecord(o.record,"pal")
		assert(egg=="pal"and r.kind=="rackPal"and r.id=="p1"and r.item=="eclipse_orbit"and r.rarity=="legendary"and r.pet=="eclipse_orbit")
		assert(Rack.outcome({status="Rejected",reason="RackDone"},"pal").text==Copy.get("palEgg.rest"))
		assert(Rack.outcome({status="Rejected",reason="PriceChanged"},"pal").kind=="refresh")
		assert(Rack.pickName("pal",nil,"wick")=="Kitten")
		assert(Rack.unknownEgg("dragon")and not Rack.unknownEgg("pal"),"an egg this build does not know draws nothing")
	end)

	test("the info card: two to four facts, the first pal's own line, all found",function()
		assert(table.find(Cards.EggOrder,"pal"))
		for _,ctx in ipairs({{price=0},{price=40},{price=40,all=true},{price=0,next="Puppy"}})do
			local card=Cards.egg("pal",ctx)
			assert(card and #card.facts>=Cards.MinFacts and #card.facts<=Cards.MaxFacts)
			assert(Cards.pressure(card)==nil)
			for _,f in ipairs(card.facts)do assert(not string.find(f.text,"^info%.")and not string.find(f.text,"{%w+}"),f.text)end
		end
	end)

	test("the hatch: the pet's own egg is warmed; each tier's cue, legendary the Rare jackpot",function()
		local Warm=t.require(t.client.HatchWarmup)
		assert(table.find(Warm.Kinds,"pal")and Warm.shellOf("pal")==Warm.shellOf("companion"))
		local Cue=t.require(t.client.HatchRarityCue)
		assert(Cue.tier("companion",{palTier="legendary"})=="Rare")
		assert(Cue.tier("companion",{palTier="common"})=="Common"and Cue.tier("companion",{palTier="uncommon"})~="Rare")
		local Hatch=Cue.tier("companion",{petId="blip"})
		assert(Hatch==t.require(t.client.HatchRarityCue).tier("companion",{petId="blip",palTier=nil}),"the Bunny's is its own")
	end)

	-- ── PalReveal over a fake hatch ─────────────────────────────────────────────────────────────────────────────────
	local function stand(o)
		o=o or {}
		local w={closed={},gone=0,met={},delays={},destroyed=0,frames=0,finished={}}
		local hatch={gui={Parent=true},up=false,stage={isSettled=function()return w.settled==true end}}
		function hatch:isOpen()return self.up end
		function hatch:play(petId,info)
			w.petId,w.info=petId,info
			if o.play=="error"then error("no stage")end
			if o.play==false then return false end
			self.up=true;return true
		end
		function hatch:finish(meet)
			if not self.up then return end
			self.up=false;self.stage=nil;table.insert(w.finished,meet)
			w.info.onDone(meet)
		end
		function hatch:close()self.up=false;self.stage=nil;w.closedHatch=true end
		function hatch:destroy()w.destroyed+=1;self.destroyed=true end
		w.hatch=hatch
		w.env={hatch=function()if o.build=="error"then error("no gui")end;return hatch end,
			frame=function(fn)w.step=fn;return function()w.step=nil end end,
			delay=function(after,fn)table.insert(w.delays,{after,fn})end,
			meet=function(id)table.insert(w.met,id);if o.meet=="error"then error("no remote")end end}
		w.entry=Reveal.open("gui",o.record or {kind="rackPal",id="p1",item="eclipse_orbit",rarity="legendary"},
			{itemName="Dragon",closed=function(why)table.insert(w.closed,tostring(why));if o.closed=="error"then error("x")end end},
			function(entry)w.gone+=1;w.goneEntry=entry end,w.env)
		function w.run()local d=w.delays;w.delays={};for _,e in ipairs(d)do e[2]()end end
		return w
	end

	test("Meet: the companion is asked for at the press, then the camera back once, then the gui goes",function()
		local w=stand()
		assert(w.entry and w.petId=="eclipse_orbit"and w.info.palTier=="legendary"and w.info.name=="Dragon"and w.info.later==Copy.get("rack.reveal.later"))
		assert(w.entry.recordId=="p1"and w.entry.rarity=="legendary"and w.entry.up()and not w.entry.settled())
		w.settled=true;assert(w.entry.settled())
		w.hatch:finish(true)
		assert(list(w.met)=="eclipse_orbit"and #w.closed==0,"asked at the press")
		w.run()
		assert(#w.closed==1 and w.gone==1 and w.goneEntry==w.entry and w.destroyed==1 and not w.entry.up())
		w.entry.lose("replaced");w.entry.flow.choose(true);w.run()
		assert(#w.closed==1 and #w.met==1 and w.gone==1,"only once")
	end)

	test("every other way out closes once and never sends Meet",function()
		local later=stand();later.hatch:finish(false);later.run()
		assert(#later.closed==1 and #later.met==0)
		local dropped=stand();dropped.entry.lose("replaced")
		assert(list(dropped.closed)=="replaced"and #dropped.met==0 and dropped.closedHatch and dropped.destroyed==1);dropped.run()
		assert(#dropped.closed==1)
		local lost=stand();lost.hatch.gui.Parent=nil;lost.step(.016);lost.run()
		assert(list(lost.closed)=="lost"and #lost.met==0)
		-- the hatch closed itself (a frame that failed) without a choice
		local quiet=stand();quiet.hatch.up=false;quiet.step(.016);quiet.run()
		assert(#quiet.closed==1 and #quiet.met==0)
		-- the clip director's press
		local driven=stand();driven.entry.flow.choose(false);driven.run()
		assert(#driven.closed==1 and #driven.met==0 and #driven.finished==1)
		-- a Meet that cannot be sent, or a closed() that fails, still ends it
		local noRemote=stand({meet="error"});noRemote.hatch:finish(true);noRemote.run();assert(#noRemote.closed==1)
		local bad=stand({closed="error"});bad.hatch:finish(false);bad.run();assert(#bad.closed==1 and bad.gone==1 and bad.destroyed==1)
	end)

	test("a hatch that never settles closes itself; one waiting for the player's press never does",function()
		local w=stand()
		for _=1,math.ceil(Reveal.Patience/.1)+1 do if w.step then w.step(.1)end end
		w.run();assert(#w.closed==1 and #w.met==0)
		local calm=stand();calm.settled=true
		for _=1,2000 do calm.step(.1)end
		assert(#calm.closed==0 and calm.entry.up(),"the player takes as long as they like")
		local hitch=stand();hitch.step(60);assert(#hitch.closed==0,"one long frame is not a stuck hatch")
	end)

	test("not opened: nil, nothing left behind, closed() left to the caller (RackShop says what was won)",function()
		for _,o in ipairs({{play=false},{play="error"},{build="error"},{record={kind="rackPal",id="x",item="pip"}},{record={kind="rack",id="x",item="wick"}}})do
			local w=stand(o)
			assert(w.entry==nil and #w.closed==0 and w.gone==0 and w.step==nil and #w.met==0)
			assert(o.build or o.record or w.destroyed==1)
		end
	end)

	test("the words: every key there, plain, no clock and no pressure",function()
		local bad={"hour","minute","second","last chance","only today","hurry","ends","expire","timer","countdown","clock","tonight","until","don't miss","limited","left"}
		local seen=0
		for _,key in ipairs(Copy.keys())do
			if string.sub(key,1,7)=="palEgg."or string.sub(key,1,14)=="hatch.egg.pal."or string.sub(key,1,13)=="info.egg.pal."then
				seen+=1
				local words=string.lower(Copy.get(key))
				for _,word in ipairs(bad)do assert(not string.find(words,word,1,true),key..": "..word)end
			end
		end
		assert(seen>=25,"scanned "..seen)
	end)

	return {passed=#cases,cases=cases}
end
