-- Beta 49 note 6 (artifacts/qa-2026-11-29-beta49/DECK-OPEN.md): "theres a weird jitter when opening the pocket deck?".
-- The deckfeel rise scales the Backdrop (.92 -> 1, a UIScale), which changes its AbsoluteSize every frame, and every
-- Backdrop AbsoluteSize change laid the whole deck out again (from the shrunken size). This spec measures that offline:
-- the rise's frames at 60 Hz, how many of them changed the size (the old hook's layouts), the DeckScreen modes the
-- shrunken sizes resolve to (a mode change destroys and builds the whole HUD again), and the pure geometry's own cost
-- (os.clock). Then the new rules (DeckRide): no layout while the handheld rides, one owed to the settle, none for a size
-- the deck was laid out for; and DeckTransition's ride: the Backdrop's DeckRiding attribute, the deck host riding in the
-- same frame at the same scale, all of it put back at rest.
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.DeckOpen)(PlayerScripts.Client).
return function(client)
	local Ride=require(client.DeckRide)
	local Feel=require(client.DeckFeel)
	local Screen=require(client.DeckScreen)
	local Layout=require(client.DeckLayout)
	local Transition=require(client.DeckTransition)
	local Config=require(game:GetService("ReplicatedStorage").Shared.BoardConfig)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local aspect=(Config.Width+.8)/(Config.Height+.8)
	-- Common windows, less Roblox's 58 px top bar (the Backdrop sits in CoreUISafeInsets).
	local sizes={{1280,662},{1366,710},{1536,806},{1920,1022},{844,390}}
	local frames=Ride.frames(Feel,math.floor(662*.42),60)

	-- The old hook: one full layout per size change; a DeckScreen HUD key change on top of it rebuilds the HUD
	-- (Screen:placeAll: the mode; Screen:layoutCompact on a phone: "Compact2:WxH:kx:kh", so every new size).
	local function hudKey(g)
		if g.phone then return string.format("Compact2:%dx%d:%d:%d",g.W,g.H,g.kx,g.kh),g.mode end
		return g.mode,g.mode
	end
	local function rise(W,H)
		local layouts=Ride.sizeChanges(frames,{X=W,Y=H})
		local rest,restMode=hudKey(Screen.resolve(Vector2.new(W,H),aspect,{kx=116,kh=58}))
		local last,rebuilds,modes=rest,0,{[restMode]=true}
		for _,f in ipairs(frames)do
			local key,mode=hudKey(Screen.resolve(Vector2.new(math.floor(W*f.s+.5),math.floor(H*f.s+.5)),aspect,{kx=116,kh=58}))
			if key~=last then rebuilds+=1;last=key;modes[mode]=true end
		end
		local list={};for m in pairs(modes)do table.insert(list,m)end;table.sort(list)
		return layouts,rebuilds,table.concat(list,"/")
	end
	local rows={}
	for _,size in ipairs(sizes)do
		local layouts,rebuilds,modes=rise(size[1],size[2])
		table.insert(rows,string.format("%dx%d %d layouts, %d HUD rebuilds (%s)",size[1],size[2],layouts,rebuilds,modes))
	end
	test("measured, the old open (60 Hz, "..#frames.." frames in the .38 s rise): "..table.concat(rows,"; "),function()
		assert(#frames>=22 and #frames<=25,"about 23 frames")
		local layouts,rebuilds=rise(1280,662)
		assert(layouts>=20,"nearly every frame of the rise laid the deck out")
		assert(rebuilds>=2,"1280 x 720: the shrunken rise crosses Regular / Small and back, the HUD built twice more")
		assert(rise(1920,1022)>=20)
		local _,phone=rise(844,390)
		assert(phone>=20,"a phone: the compact HUD's key carries the size, so it was destroyed and built again every frame")
	end)

	-- The pure geometry's own cost (instances, text measures and the HUD writes come on top in the engine).
	local n=2000
	local started=os.clock()
	for i=1,n do Screen.resolve(Vector2.new(1280-i%7,662),aspect,{kx=116,kh=58})end
	local screenMs=(os.clock()-started)*1000/n
	started=os.clock()
	for i=1,n do Layout.resolve(Vector2.new(1280-i%7,662),(Config.Width+.8)/(Config.Height+.8),{utilityWidth=80,utilityHeight=44,queueHeight=60,lineHeight=16,walletLineHeight=22,countWidth=40})end
	local layoutMs=(os.clock()-started)*1000/n
	test(string.format("measured, the pure geometry per layout: DeckScreen.resolve %.4f ms, DeckLayout.resolve %.4f ms (the rest is engine work)",screenMs,layoutMs),function()
		assert(screenMs<1 and layoutMs<1,"the maths is not the cost: the per-frame instance writes are")
	end)

	test("the new rules: no layout while it rides (owed to the settle), none for the size it was laid out for",function()
		assert(Ride.layoutCall(true)=="owe"and Ride.layoutCall(nil)=="run"and Ride.layoutCall(false)=="run")
		local size=Vector2.new(1280,662)
		assert(not Ride.sizeWants(true,size,Vector2.new(1178,609)),"a frame of the rise: nothing")
		assert(not Ride.sizeWants(nil,size,size),"back to scale 1 after the rise: the deck is laid out for this")
		assert(Ride.sizeWants(nil,size,Vector2.new(1300,662)),"a real resize: lay out")
		assert(Ride.sizeWants(nil,nil,size),"never laid out: lay out")
		assert(not Ride.settleWants(nil,size,size),"the settle after a quiet rise: nothing (it ran under the shade)")
		assert(Ride.settleWants(true,size,size),"a layout asked for while it rode: the settle runs it")
		assert(Ride.settleWants(nil,size,Vector2.new(1300,662)),"resized while it rode")
		-- the new open, counted: one layout under the shade (onPrepare), none in the rise, none at the settle
		local laidOut,owed,count=nil,nil,0
		local function layout(riding,at)if Ride.layoutCall(riding)=="owe"then owed=true;return end;owed=nil;laidOut=at;count+=1 end
		layout(nil,size) -- onPrepare
		for _,f in ipairs(frames)do
			local at=Vector2.new(math.floor(size.X*f.s+.5),math.floor(size.Y*f.s+.5))
			if Ride.sizeWants(true,laidOut,at)then layout(true,at)end
		end
		if Ride.sizeWants(nil,laidOut,size)then layout(nil,size)end -- scale back to 1
		if Ride.settleWants(owed,laidOut,size)then layout(nil,size)end
		assert(count==1,"one layout per open, under the opaque shade")
	end)

	test("the ride: the Backdrop says DeckRiding, the deck host rides in the same frame at the same scale, all put back at rest",function()
		local saved=UDim2
		UDim2={fromOffset=function(x,y)return Vector2.new(x,y)end}
		local ok,problem=pcall(function()
			local device=Instance.new("Frame");device.Position=Vector2.new(0,0)
			local host=Instance.new("Frame");host.Position=Vector2.new(5,7);host.Parent=Instance.new("ScreenGui")
			local self=setmetatable({device=device,riders={host},motions={}},Transition)
			self:ride(true)
			assert(device:GetAttribute(Ride.Attribute)==true,"init.client's layout and mirror read this")
			self:placeRiders(40,.92)
			assert(host.Position.X==5 and host.Position.Y==47,"down with the handheld, from its own rest")
			assert(host.FeelRise and host.FeelRise.Scale==.92,"the same scale as the Backdrop's FeelRise")
			self:placeRiders(0,1)
			assert(host.Position.Y==7 and host.FeelRise.Scale==1)
			self:placeRiders(12,.97);self.home=Vector2.new(0,0)
			self:restDevice()
			assert(device:GetAttribute(Ride.Attribute)==nil,"at rest: the layout and the mirror are back")
			assert(host.Position.X==5 and host.Position.Y==7 and host.FeelRise.Scale==1,"the host at rest, scale 1")
			assert(self.riderHomes==nil and self.riding==false)
			self:ride(false);assert(device:GetAttribute(Ride.Attribute)==nil,"idempotent")
		end)
		UDim2=saved
		if not ok then error(problem,0)end
	end)

	test("prepare: the deck's layout runs under the opaque shade (onPrepare), timed on the shade's PrepareMs",function()
		local ran=0
		local shade=Instance.new("Frame")
		local self=setmetatable({onPrepare=function()ran+=1 end,shade=shade},Transition)
		self:prepare()
		assert(ran==1 and type(self.prepareMs)=="number"and shade:GetAttribute("PrepareMs")~=nil)
		local quiet=setmetatable({},Transition);quiet:prepare() -- no hook: nothing
		local broken=setmetatable({onPrepare=function()error("boom")end,shade=shade},Transition)
		broken:prepare() -- a failing layout never stops the open
	end)

	return {passed=#cases,cases=cases}
end
