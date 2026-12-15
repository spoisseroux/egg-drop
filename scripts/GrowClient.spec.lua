-- Slice G2 Growing up, the client (GrowClient; FABLE-BRIEFS 1.2-1.4, PLAN-G2-M1-R1 G2 rows 2, 5, 6, 8):
--   model / entry   public.grow checked (junk dropped, a bad seen reads the stage)
--   hold            my pet held at its celebrated stage while its moment is owed and not played this join
--   stageFor        RoomView's held stage first, then the token's; nil (off) is today's size
--   words           the pane line, the card, the pips, Newborn's beat weights
--   controller      off (no key anywhere) never rebuilds or sends; a changed token stage rebuilds when not held; a pet
--                   drawn above its held stage is never shrunk; a moment owed waits for a free garden
-- Offline: DASH_SPECS="GrowClient" python scripts/run_dash_server_specs.py
return function(client)
	local Grow=require(client.GrowClient)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local UICopy=require(Shared.UICopy)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function snap(pets)return {grow={pets=pets}}end

	test("model: no key or junk is nil (off); bad rows dropped; a bad seen reads the stage",function()
		assert(Grow.model({})==nil and Grow.model({grow="x"})==nil and Grow.model({grow={pets=3}})==nil)
		local m=Grow.model(snap({pip={day=5,stage=2,seen=1,next=7},blip={day=0,stage=1},orbit={day=3,stage=9},wick={day=2,stage=1,seen="x"}}))
		assert(m.pets.pip.day==5 and m.pets.pip.seen==1 and m.pets.pip.next==7)
		assert(m.pets.blip==nil and m.pets.orbit==nil,"junk dropped")
		assert(m.pets.wick.seen==1,"a bad seen: no moment")
	end)
	test("hold: the celebrated stage while owed and not played; nil once played, when not owed, or with no entry",function()
		local e={day=8,stage=3,seen=1}
		assert(Grow.hold(e,{},"pip")==1)
		assert(Grow.hold(e,{pip=3},"pip")==nil,"played this join")
		assert(Grow.hold(e,{pip=2},"pip")==1,"played a lower stage only")
		assert(Grow.hold({day=8,stage=3,seen=3},{},"pip")==nil and Grow.hold(nil,{},"pip")==nil)
	end)
	test("stageFor: the held option first, then the token; junk or none is nil (today's size)",function()
		assert(Grow.stageFor({grow=4},{growStage=2})==2)
		assert(Grow.stageFor({grow=4},nil)==4 and Grow.stageFor({grow=4},{growStage=7})==4)
		assert(Grow.stageFor({},nil)==nil and Grow.stageFor(nil,nil)==nil and Grow.stageFor({grow=0},nil)==nil and Grow.stageFor({grow=2.5},{})==nil)
	end)
	test("words: the pane line and its next stage, Old pal's line, never a timer; the card; five pips; Newborn's weights",function()
		assert(Grow.paneText({day=5,stage=2,seen=2,next=7})==UICopy.get("grow.pane",{stage="Little one",n=5}).."   "..UICopy.get("grow.next",{stage="Scamp",day=7}))
		assert(Grow.paneText({day=31,stage=5,seen=5})==UICopy.get("grow.last")and Grow.paneText(nil)==nil)
		for _,key in ipairs(UICopy.keys())do
			if string.sub(key,1,5)=="grow."then
				local text=UICopy.get(key)
				assert(not string.find(string.lower(text),"hour")and not string.find(string.lower(text),"left")and not string.find(text,"%d+ ?h"),key)
			end
		end
		for i=1,5 do assert(#UICopy.get("grow.stage."..i)<=12,"stage name "..i)end
		local card=Grow.cardModel({day=7,stage=3,seen=2},"Biscuit",2)
		assert(card.title=="Biscuit grew!"and card.day=="Day 7 with you"and card.now=="Now a Scamp")
		assert(card.from.name=="Little one"and card.to.name=="Scamp")
		assert(Grow.cardModel({day=30,stage=5,seen=4},"Biscuit").now==UICopy.get("grow.nowLast"))
		local pips=Grow.pips(3)
		assert(#pips==5 and pips[3]and not pips[4])
		local w=Grow.weights(1)
		assert(w.day.wave==0 and w.day.yawn==26 and w.night==nil and Grow.weights(2)==nil and Grow.weights(nil)==nil)
	end)

	-- A stand-in RoomView: what the controller reads and the rebuild it asks for.
	local function room(token,drawn,extra)
		local r={mode="Room",target="Room",shownPet={id="pip"},pet={growStage=drawn,origin=Vector3.zero},shows=0,progress={},
			garden={appearance=function()return {grow=token}end},controls={Visible=true},
			garden1Blocked=function()return false end,overlayOpen=function()return false end}
		function r:showPet()self.shows+=1;local hold=self.grow and self.grow:hold("pip");self.pet={growStage=hold or Grow.stageFor({grow=token}),origin=Vector3.zero}end
		for k,v in pairs(extra or {})do r[k]=v end
		return r
	end
	local function ctrl(r,snapshot,clock)
		local c=Grow.new(r,{snapshot=function()return snapshot end,send=function()error("no send expected")end,now=function()return clock.t end,
			reduced=function()return true end})
		r.grow=c
		return c
	end
	test("controller off: no public.grow and no token: never a rebuild, a hold or a send",function()
		local clock={t=0}
		local r=room(nil,nil)
		local c=ctrl(r,{},clock)
		for i=1,20 do clock.t=i;c:step()end
		assert(r.shows==0 and c:hold("pip")==nil and c.played==false)
	end)
	test("controller: a changed token stage rebuilds when nothing holds the pet, and waits while it is held",function()
		local clock={t=0}
		local r=room(3,2)
		local c=ctrl(r,snap({pip={day=7,stage=3,seen=3}}),clock)
		r.busy=true
		clock.t=1;c:step()
		assert(r.shows==0,"held: no rebuild")
		r.busy=false
		clock.t=2;c:step()
		assert(r.shows==1 and r.pet.growStage==3)
		clock.t=3;c:step()
		assert(r.shows==1,"drawn as wanted: nothing more")
	end)
	test("controller: a moment owed holds the pet at seen and waits for a free garden; never shrinks a pet drawn above it",function()
		local clock={t=0}
		local r=room(3,nil,{mode="Board"})
		local c=ctrl(r,snap({pip={day=7,stage=3,seen=2}}),clock)
		clock.t=1;c:step()
		assert(r.shows==1 and r.pet.growStage==2,"drawn at its celebrated stage")
		for i=2,10 do clock.t=i;c:step()end
		assert(not c.played and r.shows==1,"the deck is up: no moment")
		local r2=room(3,3,{mode="Board"})
		local c2=ctrl(r2,snap({pip={day=7,stage=3,seen=2}}),clock)
		clock.t=20;c2:step()
		assert(r2.shows==0 and r2.pet.growStage==3,"built before the snapshot came: never a shrink")
	end)
	-- Code review 2 and 3
	test("owed (review 2): false with no controller or the switch off, true while my shown pet's moment is owed",function()
		local was=Grow.current
		Grow.current=nil
		assert(Grow.owed()==false)
		local clock={t=0}
		ctrl(room(nil,nil),{},clock)
		assert(Grow.owed()==false,"off: no public.grow")
		local c=ctrl(room(3,nil),snap({pip={day=7,stage=3,seen=2}}),clock)
		assert(Grow.owed()==true)
		c.done.pip=3
		assert(Grow.owed()==false,"played this join")
		c:destroy()
		assert(Grow.current==nil and Grow.owed()==false)
		Grow.current=was
	end)
	test("free (review 3): any screen up (menu, Days card, a reveal, a coach card) blocks the moment and the card",function()
		local clock={t=0}
		local up=false
		local r=room(3,2)
		local c=Grow.new(r,{snapshot=function()return snap({pip={day=7,stage=3,seen=2}})end,now=function()return clock.t end,
			screenUp=function()return up end,send=function()end})
		r.grow=c
		assert(c:free(true)==true,"the card's re-check skips the distance and the arrival time")
		up=true
		assert(c:free(true)==false and c:free()==false)
		for i=1,10 do clock.t=i;c:step()end
		assert(not c.played,"no moment under a screen")
		up=false;r.busy=true
		assert(c:free(true)==false,"the garden busy")
		c:destroy()
	end)
	test("days (review 2): a join with a growth moment owed has no Day pop; the gift line comes after the card",function()
		local Days=require(client.DaysClient)
		local owedWas=Days.growthOwed
		local seq={true,true,false}
		local asked=0
		Days.growthOwed=function()asked+=1;return seq[math.min(asked,#seq)]end
		local toasts,pops={},0
		local popWas=Days.Client.pop
		Days.Client.pop=function()pops+=1 end
		local state={days={n=3,today=true,ticked=true,eggs={toy=1},paid={toy3=true}}}
		local d=Days.mount({subscribe=function(fn)fn(state);return function()end end,gui=function()return nil end,
			free=function()return true end,toast=function(t)table.insert(toasts,t)end})
		assert(pops==0 and #toasts==1 and toasts[1]==Days.giftLine(Days.model(state)),"no pop; the gift line")
		assert(d.session.celebrated==true,"once a session")
		Days.growthOwed=function()return false end
		local d2=Days.mount({subscribe=function(fn)fn(state);return function()end end,gui=function()return nil end,
			free=function()return true end,toast=function(t)table.insert(toasts,t)end})
		assert(pops==1 and #toasts==1,"nothing owed (switch off): today's pop")
		Days.growthOwed=owedWas;Days.Client.pop=popWas
		local _=d2
	end)
	return {passed=#cases,cases=cases}
end
