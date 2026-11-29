-- Beta 49 note 4 (artifacts/qa-2026-11-29-beta49/FEEDBACK.md, DECK-OPEN.md): the Goals card's tap in the Pocket Deck's
-- tour went through the deck to the Bonus Egg's "?" pill in the garden behind it. WorldInput is the one switch every
-- world click/tap/prompt handler asks: its reasons ("deck", "modal") hold and let go on their own, a listener hears only
-- the edges, guard() turns a handler off while held; the nest's "?" card and its prompt action, a station's prompt and
-- the cursor's screen edge all follow it; the deck tour's step sinks every tap (one clear Active frame) and takes it
-- away with the step.
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.WorldInput)(PlayerScripts.Client).
return function(client)
	local World=require(client.WorldInput)
	local Nest=require(client.NestClient)
	local Stations=require(client.LoungeStations)
	local Cursor=require(client.ModalCursor)
	local Tour=require(client.DeckTour)
	local cases={}
	local function test(name,run)
		World.reset()
		local ok,problem=pcall(run)
		World.reset()
		if not ok then error(problem,0)end
		table.insert(cases,name)
	end

	test("reasons: any one holds the world; each lets go on its own; why() lists them sorted",function()
		assert(not World.blocked())
		assert(World.set("deck",true)==true,"the first reason blocks")
		assert(World.blocked()and World.holds("deck"))
		assert(World.set("modal",true)==false,"a second reason: already blocked, no edge")
		local why=World.why();assert(#why==2 and why[1]=="deck"and why[2]=="modal")
		assert(World.set("deck",false)==false,"modal still holds it")
		assert(World.blocked()and not World.holds("deck"))
		assert(World.set("modal",false)==true,"the last reason frees it")
		assert(not World.blocked()and #World.why()==0)
		assert(World.set("modal",false)==false,"idempotent")
		assert(not pcall(World.set,"",true),"a reason is a name")
	end)

	test("changed: a listener hears the edges only, and can be removed; guard() does nothing while held",function()
		local heard={}
		local stop=World.changed(function(blocked)table.insert(heard,blocked)end)
		World.set("deck",true);World.set("modal",true);World.set("deck",false);World.set("modal",false)
		assert(#heard==2 and heard[1]==true and heard[2]==false,"two edges")
		stop();World.set("deck",true)
		assert(#heard==2,"removed")
		World.set("deck",false)
		local calls=0
		local tap=World.guard(function(n)calls+=n;return "tapped"end)
		assert(tap(1)=="tapped"and calls==1)
		World.set("deck",true)
		assert(tap(1)==nil and calls==1,"no tap through the deck")
	end)

	test("the nest (the reported case): its \"?\" card and its prompt action never open through the deck",function()
		local shown=0
		local fake=setmetatable({isOpen=true,view={n=0},d={help=function()shown+=1;return true end}},{__index=Nest})
		assert(fake:help()==true and shown==1,"free: the card opens")
		World.set("deck",true)
		assert(fake:help()==false and shown==1,"the deck is up: the Goals card's tap never opens the Bonus Egg's card")
		fake.action="peek"
		assert(fake:act()==false,"nor E / the prompt's click")
	end)

	test("a station's prompt never dispatches through the deck",function()
		local player={}
		local routed=0
		local prompt={Enabled=true,GetAttribute=function()return "Eggs"end}
		local fake=setmetatable({records={[prompt]={}},dependencies={player=player,read=function()return{}end,routes={Eggs=function()routed+=1 end}}},
			{__index={eligible=function()return true end,nearest=function()return prompt end,refresh=function()end,dispatch=Stations.dispatch}})
		assert(fake:dispatch(prompt,player)==true and routed==1,"free: it routes")
		World.set("deck",true)
		assert(fake:dispatch(prompt,player)==false and routed==1,"blocked: nothing")
	end)

	test("the cursor's screen edge holds \"modal\" (a full screen is open) and its destroy lets go",function()
		local open=false
		local cursor=Cursor.new({isOpen=function()return open end})
		cursor:setOpen(true)
		assert(World.holds("modal"))
		cursor:setOpen(false)
		assert(not World.blocked())
		cursor:setOpen(true);cursor:destroy()
		assert(not World.blocked(),"destroy never leaves the world held")
	end)

	test("the tour's step sinks every tap: one clear Active frame over its overlay, gone with the step",function()
		assert(Tour.Sink.active==true and Tour.Sink.transparency==1)
		local tour=Tour.new({listen=false,deck=function()return nil end})
		local gui=Instance.new("ScreenGui")
		local sink=tour:sink(gui)
		assert(sink and sink.Parent==gui and sink.Active==true and sink.Name==Tour.Sink.name,"over the overlay")
		assert(tour:sink(gui)==sink,"one, reused while the step shows")
		tour:hide()
		assert(sink.Parent==nil and tour.sinkFrame==nil,"the step gone: no sink")
		tour:sink(gui);tour:destroy()
		assert(tour.sinkFrame==nil,"destroy too")
	end)

	return {passed=#cases,cases=cases}
end
