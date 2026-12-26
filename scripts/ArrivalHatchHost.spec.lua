-- The hatch host (PetArrivalHatch), as it is in the file, for the two who use it: the Bunny's arrival (init.client: no
-- options, no `later`, no `palTier`) and the Pal Egg's reveal (GiftStage.show -> PalReveal). Only the stage and the scene
-- are stand-ins (they need the engine; the runner's STUBS, filled in below): the movement lock, the key sink, the rail
-- hold, the cursor registry, the clock and the buttons' wiring are the real modules.
--   Routing   a rackPal record handed to GiftStage.show is PalReveal's: the module's open stage, closed() once
--   Exits     Meet, Later, B, a frame that fails, a stage that cannot open, a newer reveal, the gui torn down: each gives
--             back the lock, the keys, the rail, the cursor and the clock, and tells the caller once
-- Offline: DASH_SPECS="ArrivalHatchHost" python scripts/run_dash_server_specs.py. The live look: PetArrivalHatch.spec, Studio.
return function(_,offline)
	local cases={}
	local K=Enum.KeyCode
	local ALL={"puddle","wick","orbit","bloom_pip","foxfire_wick","eclipse_orbit"}
	local services=offline.services
	local before={actions=services.ContextActionService,gui=services.GuiService,run=services.RunService,delay=task.delay}

	-- One world: a fresh tree with its engine services watched, and the two stand-ins.
	local function world(pals)
		local w={bound={},frames=offline.signal(),delays={},sent={},played={},shows={},fail={}}
		services.ContextActionService={
			BindActionAtPriority=function(_,name,fn,_,priority,...)w.bound[name]={fn=fn,priority=priority,keys={...}}end,
			UnbindAction=function(_,name)w.bound[name]=nil end}
		services.GuiService={MenuIsOpen=false}
		services.RunService=setmetatable({RenderStepped=w.frames},{__index=before.run}) -- (IsStudio and the rest: the runner's)
		task.delay=function(after,fn)table.insert(w.delays,fn)end
		local t=offline.fresh("new");w.t=t
		if pals then assert(t.require(t.shared.PalEgg).inject({on=true,ready=ALL}))end
		t.require(t.client.DeckKit).reduced=function()return w.reduced==true end
		local Rail=t.require(t.client.NotificationRail);Rail.held=function()return false end
		w.Rail=Rail
		local Scene=t.require(t.client.HatchDisplayScene)
		Scene.new=function(_,options)
			local s={ready=true,options=options}
			function s:render()if w.fail.frame then error("a frame that fails")end end
			function s:destroy()w.sceneGone=(w.sceneGone or 0)+1 end
			return s
		end
		local Stage=t.require(t.client.RevealStage)
		Stage.tagKind=function()return "rare"end
		Stage.show=function(host,options)
			if w.fail.show then error("no stage")end
			local s={host=host,options=options,settled=false}
			table.insert(w.shows,s);w.stage=s
			function s:isSettled()return self.settled end
			function s:updateExternal()end
			function s:back()self.backs=(self.backs or 0)+1 end
			function s:dismiss(gone)
				if w.fail.dismiss then error("a leave that fails")end
				self.left=true;gone();return true
			end
			function s:destroy()self.destroyed=true end
			-- as RevealStage.activate: only a button it was given, by its id
			function s:press(id)
				for _,b in ipairs(options.buttons)do if b.id==id then options.onButton(id);return true end end
				error("no button "..id)
			end
			return s
		end
		w.Lock=t.require(t.client.MovementLock).shared()
		w.Cursor=t.require(t.client.ModalCursor)
		w.Hatch=t.require(t.client.PetArrivalHatch)
		w.parent=Instance.new("PlayerGui")
		w.audio={play=function(_,name)table.insert(w.played,name)end,stopOwner=function()end}
		w.cards=w.Cursor.registered()
		function w.frame(dt)w.frames:Fire(dt or .1)end
		function w.settle()for _=1,60 do w.frame(.1)end;w.stage.settled=true end
		function w.key(action,key)return w.bound[action].fn(action,Enum.UserInputState.Begin,{KeyCode=key})end
		function w.later()local d=w.delays;w.delays={};for _,fn in ipairs(d)do fn()end end
		-- the player is held (while it is up) or has everything back
		function w.held(reason,action,where)
			assert(w.Lock:holds(reason)and w.Lock:count()==1,where..": the movement lock is taken as "..reason)
			assert(w.bound[action]and#w.bound[action].keys==#w.Hatch.Keys,where..": the keys are sunk")
			assert(w.Hatch.railHeld()and w.Rail.held(),where..": the rail waits")
			assert(w.Cursor.cardOpen(),where..": the cursor is free")
			assert(#w.frames.list>=1,where..": the clock runs")
		end
		function w.free(where)
			assert(not w.Lock:isLocked()and w.Lock:count()==0,where..": the movement lock is still held")
			assert(next(w.bound)==nil,where..": the keys are still sunk")
			assert(not w.Hatch.railHeld()and not w.Rail.held(),where..": the rail is still held")
			assert(not w.Cursor.cardOpen(),where..": the cursor is still taken")
			assert(#w.frames.list==0,where..": the clock still runs")
		end
		return w
	end
	local function restore()
		services.ContextActionService,services.GuiService,services.RunService=before.actions,before.gui,before.run
		task.delay=before.delay
	end
	local function test(name,run)
		local ok,problem=xpcall(run,function(e)return tostring(e).."\n"..debug.traceback()end)
		restore()
		assert(ok,problem);table.insert(cases,name)
	end

	-- ── The Bunny's arrival, as init.client opens it ───────────────────────────────────────────────────────────────
	local function bunny(w)
		local hatch=w.Hatch.new(w.parent,w.audio)
		local done={}
		local ok=hatch:play("blip",{onDone=function(meet)table.insert(done,meet)end})
		return hatch,done,ok
	end
	test("the Bunny: its own lock, action and layer, one button (Meet), no tier of a pal; Meet gives everything back",function()
		local w=world(false)
		assert(w.Hatch.LockReason=="arrivalHatch"and w.Hatch.Action=="EggDropArrivalHatch")
		local hatch,done,ok=bunny(w)
		assert(ok==true and hatch:isOpen()and hatch.gui.Enabled and hatch.gui.DisplayOrder==16)
		w.held("arrivalHatch","EggDropArrivalHatch","open")
		local o=w.stage.options
		assert(#o.buttons==1 and o.buttons[1].id=="meet"and o.buttons[1].primary and o.buttons[1].glyph=="A"and o.buttons[1].text=="Meet "..o.pet.name)
		assert(o.pet.id=="blip"and o.result.palTier==nil and o.result.rare==true and hatch.tier=="Rare")
		assert(not hatch:play("blip",{}),"one at a time")
		w.settle();assert(table.find(w.played,"rarity_rare"),"the tier's own line plays")
		w.stage:press("meet")
		assert(#done==1 and done[1]==true,"Meet reaches the caller")
		assert(not hatch:isOpen()and not hatch.gui.Enabled and w.shows[1].left and w.sceneGone==1)
		w.free("Meet")
		assert(not hatch:finish(true)and#done==1,"once")
		-- the same host plays again (the next earned pet)
		assert(hatch:play("blip",{}));w.held("arrivalHatch","EggDropArrivalHatch","again");hatch:finish(false);w.free("again")
		hatch:destroy();assert(w.Cursor.registered()==w.cards and hatch.gui.Parent==nil,"the cursor's card is gone with the host")
	end)
	test("the Bunny: B only settles an unsettled stage, then closes it as not met; every other key is sunk",function()
		local w=world(false);local hatch,done=bunny(w);local A="EggDropArrivalHatch"
		assert(w.key(A,K.ButtonB)==Enum.ContextActionResult.Sink and w.stage.backs==1 and#done==0 and hatch:isOpen())
		w.settle()
		assert(w.key(A,K.W)==Enum.ContextActionResult.Sink and hatch:isOpen())
		w.key(A,K.ButtonB)
		assert(#done==1 and done[1]==false);w.free("B")
	end)
	test("the Bunny: a frame that fails, a stage that cannot open and a leave that fails hold nothing",function()
		local w=world(false);local hatch,done=bunny(w)
		w.fail.frame=true;w.frame()
		assert(not hatch:isOpen()and#done==1 and done[1]==false,"told once, as not met");w.free("a failing frame")
		w.frame();assert(#done==1)
		local no=world(false);no.fail.show=true
		local shut,heard,ok=bunny(no)
		assert(ok==false and not shut:isOpen()and not shut.gui.Enabled and#heard==0,"false, and the caller is not told twice");no.free("no stage")
		-- the first frame already fails: everything was taken by then
		local first=world(false);first.fail.frame=true
		local early,told,opened=bunny(first)
		assert(opened==false and not early:isOpen()and#told==0);first.free("the first frame")
		local stuck=world(false);local held,met=bunny(stuck);stuck.fail.dismiss=true
		stuck.stage:press("meet");assert(#met==1 and met[1]==true and not held.gui.Enabled);stuck.free("a leave that fails")
		local torn=world(false);local gone=bunny(torn);gone:destroy();torn.free("torn down")
	end)

	-- ── The Pal Egg's reveal, through GiftStage.show (RackShop's way in) ───────────────────────────────────────────
	local RECORD={kind="rackPal",id="p1",item="eclipse_orbit",rarity="legendary",pet="eclipse_orbit"}
	local function pal(w,record)
		local remotes=Instance.new("Folder");remotes.Name="Remotes"
		local request=Instance.new("RemoteEvent");request.Name="BoardRequest"
		request.FireServer=function(_,...)table.insert(w.sent,{...})end
		request.Parent=remotes
		local storage=w.t.game:GetService("ReplicatedStorage");remotes.Parent=storage
		w.Gift=w.t.require(w.t.client.GiftStage)
		local closed={}
		local ok=w.Gift.show(w.parent,record or RECORD,{itemName="Dragon",rarity="legendary",audio=w.audio,closed=function(why)table.insert(closed,tostring(why))end})
		return ok,closed
	end
	local function over(w,closed,where)
		w.later()
		assert(#closed==1,where..": closed() ran "..#closed.." times")
		assert(not w.Gift.isOpen(),where..": no stage is left open")
		assert(w.Cursor.registered()==w.cards,where..": the cursor's card is still registered")
		w.free(where)
	end
	test("a rackPal record is the pal's hatch: GiftStage's open stage, its own lock and action, Later and Meet, the pal's tier",function()
		local w=world(true);local ok,closed=pal(w)
		assert(ok==true and#w.shows==1 and w.Gift.isOpen(),"GiftStage.show routes it to PalReveal")
		w.held("palReveal","EggDropPalReveal","open")
		local o=w.stage.options
		assert(o.pet.id=="eclipse_orbit"and o.name=="Dragon"and o.result.palTier=="legendary"and o.result.rare==true)
		assert(#o.buttons==2 and o.buttons[1].id=="later"and o.buttons[1].glyph=="B"and not o.buttons[1].primary and o.buttons[2].id=="meet"and o.buttons[2].primary)
		assert(w.Hatch.new(w.parent,w.audio).gui.DisplayOrder==16 and w.stage.host.Parent.DisplayOrder==40)
		assert(#closed==0 and#w.sent==0)
	end)
	test("Meet asks for the companion and closes; Later and B only close; each gives everything back once",function()
		local w=world(true);local _,closed=pal(w);w.settle();w.stage:press("meet")
		assert(#w.sent==1 and w.sent[1][1]=="companion"and w.sent[1][2]=="eclipse_orbit");w.free("Meet, at the press");over(w,closed,"Meet")
		local l=world(true);local _,put=pal(l);l.settle();l.stage:press("later")
		assert(l.stage.left and#l.sent==0,"Later closes");l.free("Later, at the press");over(l,put,"Later")
		local b=world(true);local _,back=pal(b);b.settle();b.key("EggDropPalReveal",K.ButtonB)
		assert(#b.sent==0);over(b,back,"B")
	end)
	test("a frame that fails, a dismiss and a newer pal close it once; a stage that cannot open is false, for RackShop to say",function()
		local w=world(true);local _,closed=pal(w);w.fail.frame=true;w.frame();assert(#w.sent==0);over(w,closed,"a failing frame")
		local d=world(true);local _,ended=pal(d);d.Gift.dismiss();over(d,ended,"dismissed")
		local n=world(true);local _,old=pal(n);local again,new=pal(n,{kind="rackPal",id="p2",item="wick",rarity="common"})
		assert(again==true and#old==1 and#n.shows==2 and#new==0);n.held("palReveal","EggDropPalReveal","the newer one")
		n.settle();n.stage:press("later");over(n,new,"the newer one");assert(#old==1)
		for _,how in ipairs({"show","frame"})do
			local x=world(true);x.fail[how]=true
			local ok,none=pal(x)
			assert(ok==false and#none==0 and not x.Gift.isOpen()and x.Cursor.registered()==x.cards,how);x.free("cannot open: "..how)
		end
	end)

	return {passed=#cases,cases=cases}
end
