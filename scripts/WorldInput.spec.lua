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
		local grace,clock=World.Grace,World.clock
		World.Grace=0
		local ok,problem=pcall(run)
		World.Grace,World.clock=grace,clock
		World.reset()
		if not ok then error(problem,0)end
		table.insert(cases,name)
	end
	-- A duck-typed GUI chain for World.showing: class, parent, Visible / Enabled, attributes.
	local function gui(class,parent,props)
		local node={ClassName=class,Parent=parent,Visible=true,Enabled=true,attributes={}}
		for k,v in pairs(props or {})do node[k]=v end
		function node:IsA(kind)
			if kind==self.ClassName then return true end
			if kind=="LayerCollector"then return self.ClassName=="ScreenGui"end
			if kind=="GuiObject"then return self.ClassName=="Frame"or self.ClassName=="TextButton"end
			return false
		end
		function node:GetAttribute(name)return self.attributes[name]end
		function node:SetAttribute(name,value)self.attributes[name]=value end
		return node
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
		-- Beta 53 review: the Bonus Egg card's Hatch key runs while the card's block is still held (its close and grace);
		-- its tap was on the card, so it hatches, and the world's own E still does not.
		local sent={}
		fake.action="hatch";fake.send=function(_,what)table.insert(sent,what);return true end
		assert(fake:act()==false and #sent==0,"E through the block: no claim")
		assert(fake:infoAct("hatch")==true and sent[1]=="claim"and fake.waiting~=nil,"the card's Hatch key claims")
		World.set("deck",false)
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

	test("beta 52 note 2 (the reported case): the Bonus Egg's card (a registered card) blocks the world and the machine",function()
		local open=false
		local drop=Cursor.register("SpecBonusEgg",function()return open end)
		local service={Enabled=true}
		local cursor=Cursor.new({isOpen=function()return false end,prompts=service})
		cursor:step()
		assert(not World.blocked()and service.Enabled==true,"nothing open: the world is free")
		open=true;cursor:step()
		assert(World.blocked()and World.holds("card"),"the card holds \"card\"")
		assert(service.Enabled==false,"every ProximityPrompt off: the egg machine's, the stations', the nest's, the parks'")
		-- the egg machine's station prompt (TurnEggs, station Eggs) and the nest's "?" card never act under it
		local player,routed={},0
		local prompt={Enabled=true,GetAttribute=function()return "Eggs"end}
		local stations=setmetatable({records={[prompt]={}},dependencies={player=player,read=function()return{}end,routes={Eggs=function()routed+=1 end}}},
			{__index={eligible=function()return true end,nearest=function()return prompt end,refresh=function()end,dispatch=Stations.dispatch}})
		assert(stations:dispatch(prompt,player)==false and routed==0,"no Hatch eggs through the card")
		local shown=0
		local nest=setmetatable({isOpen=true,view={n=0},d={help=function()shown+=1;return true end}},{__index=Nest})
		assert(nest:help()==false and shown==0)
		open=false;cursor:step()
		assert(not World.blocked()and service.Enabled==true,"closed: free, the prompts back")
		assert(stations:dispatch(prompt,player)==true and routed==1,"and the machine opens again")
		drop();cursor:destroy()
	end)

	test("the prompts are off while any reason holds (the deck, a screen), at once, and back as they were",function()
		local service={Enabled=true}
		local cursor=Cursor.new({isOpen=function()return false end,prompts=service})
		World.set("deck",true)
		assert(service.Enabled==false,"the deck's open edge: off without waiting for a frame")
		World.set("modal",true);World.set("deck",false)
		assert(service.Enabled==false,"a screen still holds")
		World.set("modal",false)
		assert(service.Enabled==true,"the last reason: back")
		service.Enabled=false;World.set("deck",true);World.set("deck",false)
		assert(service.Enabled==false,"back to the value from before, not true")
		service.Enabled=true;World.set("deck",true);cursor:destroy()
		assert(service.Enabled==true,"destroy puts them back")
	end)

	test("a GUI marked BlocksWorld blocks while it shows: its attribute, every Visible / Enabled above it, under a PlayerGui",function()
		local playerGui=gui("PlayerGui",nil)
		local screen=gui("ScreenGui",playerGui)
		local shade=gui("Frame",screen,{Visible=false})
		assert(World.mark(shade)==shade and shade:GetAttribute(World.Marker)==true and World.markedCount()==1)
		assert(not World.showing(shade),"hidden")
		shade.Visible=true;assert(World.showing(shade)and World.markedOpen())
		screen.Enabled=false;assert(not World.showing(shade),"its ScreenGui off");screen.Enabled=true
		local host=gui("Frame",screen,{Visible=false});shade.Parent=host
		assert(not World.showing(shade),"a hidden parent");host.Visible=true;assert(World.showing(shade))
		screen.Parent=nil;assert(not World.showing(shade),"not under a PlayerGui");screen.Parent=playerGui
		World.mark(shade,false)
		assert(shade:GetAttribute(World.Marker)==nil and World.markedCount()==0 and not World.markedOpen(),"unmarked")
		-- the cursor reads the marks with its card registry: "card" held, the cursor free, the prompts off
		World.mark(shade)
		local service={Enabled=true}
		local cursor=Cursor.new({isOpen=function()return false end,prompts=service})
		cursor:step()
		assert(World.holds("card")and cursor.free and service.Enabled==false,"a marked shade is a card")
		shade.Visible=false;cursor:step()
		assert(not World.blocked()and not cursor.free and service.Enabled==true,"hidden: free")
		cursor:destroy()
	end)

	test("grace: a tap that closes a card never lands behind it (blocked() outlasts the last reason; held() does not)",function()
		local now=100
		World.clock=function()return now end
		World.Grace=.35
		World.set("card",true);World.set("card",false)
		assert(World.blocked()and not World.held(),"the close's own release")
		now+=.2;assert(World.blocked())
		now+=.2;assert(not World.blocked(),"then free")
		local tap=World.guard(function()return "tapped"end)
		World.set("modal",true);World.set("modal",false)
		assert(tap()==nil,"guard() waits it out too");now+=.4;assert(tap()=="tapped")
	end)

	return {passed=#cases,cases=cases}
end
