-- Slice R1 (artifacts/handoff-2026-12/PLAN-G2-M1-R1.md R1, FABLE-BRIEFS.md 3), the client parts on fakes:
--   RareHatchParty  the plan per tier and gate (off, busy, Reduced Motion, budget), the hoppers (60 studs, 12, ripple),
--                   one party voice per 4 s, the pet gate
--   RarePhoto       who is offered the pill; the flow: a capture that fails, errors, never answers or has no card closes
--                   quietly (the card back, once); a good one shows the card; Share / Save once, from the card only
--   the rest        the Glimmer sting and stamp clock, the treasure line, the rack's Glimmer row and the unknown rarity's
--                   name, the coat's colours and the motes' budget
-- Offline: DASH_SPECS="RareHatchR1Client" python scripts/run_dash_server_specs.py
return function(client)
	local Party=require(client.RareHatchParty)
	local Photo=require(client.RarePhoto)
	local Cue=require(client.HatchRarityCue)
	local Sting=require(client.HatchSting)
	local Cues=require(client.PetMaterialCues)
	local RackShop=require(client.RackShop)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	test("party plan: off draws nothing new; a busy viewer gets the line only; Reduced Motion one chime; budget 2 the burst",function()
		assert(Party.plan("epic",{on=false,free=true})==nil and Party.plan("epic",nil)==nil)
		local rare=Party.plan("rare",{on=true,free=true})
		assert(rare.burst and rare.fountain==nil and rare.hops==0 and #rare.sounds==0,"Rare: today's burst, silent")
		local epic=Party.plan("epic",{on=true,free=true})
		assert(epic.fountain.count==40 and epic.fountain.height==10 and epic.hops==1 and #epic.sounds==2 and epic.petals==0)
		local sp=Party.plan("legendary",{on=true,free=true})
		assert(sp.word=="sparkle"and sp.fountain.count==60 and sp.fountain.height==14 and sp.hops==2 and sp.petals==20)
		local g=Party.plan("glimmer",{on=true,free=true})
		assert(g.shooting and g.petals==40 and g.wave and #g.sounds==1 and g.sounds[1].cue=="garden_glimmer_bell"and g.sounds[1].gain==.3)
		assert(Party.plan("mythic",{on=true,free=true}).word=="sparkle","unknown: legendary")
		local busy=Party.plan("glimmer",{on=true,free=false})
		assert(not busy.burst and busy.hops==0 and #busy.sounds==0,"not free: the chat line only")
		local calm=Party.plan("sparkle",{on=true,free=true,reduced=true})
		assert(not calm.burst and calm.hops==0 and #calm.sounds==1,"Reduced Motion: the line and one chime")
		local low=Party.plan("glimmer",{on=true,free=true,budget=2})
		assert(low.burst and low.fountain==nil and low.hops==0 and #low.sounds==0)
		assert(Party.plan(nil,{on=true,free=true})==nil)
	end)
	test("party: 12 pets at most within 60 studs, nearest first, free only; the hop ripples .05 s per 10 studs",function()
		local list={}
		for i=1,20 do table.insert(list,{id=i,viewer=i*4,hatcher=i*10,free=i~=3})end
		table.insert(list,{id=99,viewer=61,hatcher=0,free=true})
		local hop=Party.hoppers(list)
		assert(#hop==12)
		for _,h in ipairs(hop)do assert(h.id~=3 and h.id~=99)end
		assert(hop[1].id==1 and math.abs(hop[1].delay-.05)<1e-9 and math.abs(hop[2].delay-.1)<1e-9)
		assert(#Party.hoppers(nil)==0)
		assert(Party.mayVoice(nil,10)and not Party.mayVoice(10,13)and Party.mayVoice(10,14))
		assert(Party.petFree({})and not Party.petFree({careState="feed"})and not Party.petFree({gardenAction="toyReturn"}))
		assert(not Party.petFree({destroyed=true})and not Party.petFree(nil)and not Party.petFree({worldContext=false}))
		assert(#Party.colours("glimmer",{glimmer=true})==3)
	end)
	test("photo pill: Epic, Sparkle, Glimmer (and unknown) only, the switch on, never the first session",function()
		for _,r in ipairs({"epic","legendary","glimmer","mythic"})do assert(Photo.offers(r,true,true),r)end
		for _,r in ipairs({"common","uncommon","rare","",nil,5})do assert(not Photo.offers(r,true,true),tostring(r))end
		assert(not Photo.offers("epic",false,true)and not Photo.offers("epic",true,false)and not Photo.offers("epic",true,nil))
		assert(Photo.succeeded("Success")and not Photo.succeeded("Failed")and not Photo.succeeded(nil))
	end)
	local function fakes(service,card)
		local log={shown=0,hidden=0,closed={},reports={},waits={},delays={}}
		local deps={service=function()return service end,hide=function()log.hidden+=1 end,show=function()log.shown+=1 end,
			pose=function()return function()log.undone=true end end,flash=function()log.flashed=true end,
			wait=function(s)table.insert(log.waits,s)end,delay=function(s,fn)table.insert(log.delays,{s=s,fn=fn})end,
			report=function(a)table.insert(log.reports,a)end,closed=function(why)table.insert(log.closed,why)end,
			started=function(f)log.flow=f;log.startedState=f.state end,spawn=function(fn)fn()end,
			card=card or function()return{doneOnly=function()log.doneOnly=true end,destroy=function()log.destroyed=true end}end}
		return deps,log
	end
	test("photo failure path: no service, an erroring capture, a failed result, no card, or no answer: closes quietly once",function()
		local deps,log=fakes(nil)
		local f=Photo.take(deps)
		assert(f.state=="closed"and f.closedWith=="failed"and log.shown==1 and log.hidden==1 and #log.closed==1 and log.undone)
		assert(log.reports[1]=="photo"and #log.reports==1,"the tap counts, nothing else")
		deps,log=fakes({TakeScreenshotCaptureAsync=function()error("no capture here")end})
		f=Photo.take(deps)
		assert(f.state=="closed"and log.shown==1 and #log.closed==1)
		deps,log=fakes({TakeScreenshotCaptureAsync=function(_,cb)cb("Failed",nil)end})
		f=Photo.take(deps)
		assert(f.state=="closed"and log.shown==1)
		deps,log=fakes({TakeScreenshotCaptureAsync=function(_,cb)cb("Success",{})end},function()error("no card")end)
		f=Photo.take(deps)
		assert(f.state=="closed"and log.shown==1 and #log.closed==1)
		local later
		deps,log=fakes({TakeScreenshotCaptureAsync=function(_,cb)later=cb end})
		f=Photo.take(deps)
		assert(f.state=="capturing"and #log.delays==1 and log.delays[1].s==Photo.Timeout)
		log.delays[1].fn()
		assert(f.state=="closed"and log.shown==1)
		later("Success",{}) -- a late answer after the timeout draws nothing
		assert(f.state=="closed"and #log.closed==1 and not f.card)
		assert(not f.close("again"),"closes once")
	end)
	test("photo (code review 1): the flow is handed over before any yield; a teardown in the lead or the capture ends it",function()
		-- a teardown during Photo.Lead: the wait is where the reveal's Esc lands
		local deps,log=fakes({TakeScreenshotCaptureAsync=function()error("never asked")end})
		deps.wait=function()log.flow.close("gone")end
		local f=Photo.take(deps)
		assert(log.startedState=="posing"and log.flow==f,"attached at once")
		assert(f.state=="closed"and f.closedWith=="gone"and log.shown==1 and not log.flashed and #log.delays==0)
		-- the capture never answers: the timeout was set before it was asked for, and a teardown ends it too
		local spawned
		deps,log=fakes({TakeScreenshotCaptureAsync=function()coroutine.yield()end})
		deps.spawn=function(fn)spawned=fn end
		f=Photo.take(deps)
		assert(#log.delays==1 and f.state=="capturing"and spawned,"the timeout first, the capture on its own thread")
		log.flow.close("gone")
		assert(f.state=="closed"and log.shown==1 and log.undone)
		log.delays[1].fn()
		assert(#log.closed==1,"the timeout after a teardown does nothing")
		-- a capture that errors on its thread still closes
		deps,log=fakes({TakeScreenshotCaptureAsync=function()error("boom")end})
		f=Photo.take(deps)
		assert(f.state=="closed"and f.closedWith=="failed"and #log.delays==1)
	end)
	test("photo: a good capture shows the card; Share and Save once, from the card only; Done brings the reveal back",function()
		local asked={}
		local service={TakeScreenshotCaptureAsync=function(_,cb)cb("Success",{id="cap"})end,
			PromptShareCapture=function(_,content,launch)table.insert(asked,{"share",launch})end,
			PromptSaveCapturesToGallery=function(_,list)table.insert(asked,{"save",#list})end}
		local deps,log=fakes(service)
		local f=Photo.take(deps)
		assert(f.state=="card"and log.flashed and log.hidden==1 and log.shown==0 and log.waits[1]==Photo.Lead)
		assert(not Photo.prompt(f,deps,"post"),"only share or save")
		assert(Photo.prompt(f,deps,"share")and asked[1][1]=="share"and asked[1][2]=="","an empty launch: no referral")
		assert(not Photo.prompt(f,deps,"save")and #asked==1 and log.doneOnly,"once: the card reads Done")
		assert(log.reports[1]=="photo"and log.reports[2]=="share"and #log.reports==2)
		assert(f.close("done")and log.shown==1 and log.destroyed and log.undone and log.closed[1]=="done")
		assert(not Photo.prompt(f,deps,"save"),"a closed card asks nothing")
		local fresh,flog=fakes(service)
		local g=Photo.take(fresh)
		assert(Photo.prompt(g,fresh,"save")and asked[2][1]=="save"and asked[2][2]==1 and flog.reports[2]=="save")
	end)
	test("Glimmer hatch: the jackpot clock, rarity_glimmer alone on the burst, the longer treasure line, GLIMMER!",function()
		local result={paintItem="glimmer",rarity="glimmer"}
		assert(Cue.tier("hue",result)=="Rare"and Cue.glimmer("hue",result))
		assert(Cue.tier("hue",{paintItem="red",rarity="epic"})~=nil)
		local G=Cue.Sting.Glimmer
		assert(G.cue=="rarity_glimmer"and G.hit==1.40 and G.length==3.60 and G.gain==1)
		local ev=Cue.glimmerEvents(false,false)
		assert(#ev==1 and math.abs(ev[1].at-(Cue.Jackpot.burst-1.40))<1e-9,"its pop on the jackpot's burst")
		assert(Cue.glimmerEvents(true)[1].at==0)
		local cue=Cue.new("hue",result,3,false,nil,.5)
		local stings,jackpot=0,false
		for _,e in ipairs(cue.events)do
			if e.cue=="rarity_glimmer"then stings+=1 end
			if e.cue==Cue.JackpotCue or e.cue=="rarity_rare"then jackpot=true end
		end
		assert(stings==1 and not jackpot,"never stacked on the jackpot layer")
		assert(#Sting.Lines.Glimmer.notes==9 and #Sting.Lines.Glimmer.resolve==3)
		for _,e in ipairs(Sting.schedule("Glimmer",Cue.timing("Rare","item",false,false),.5))do assert(e.gain<=Sting.Gains.max+1e-9)end
		require(game:GetService("ReplicatedStorage").Shared.UICopy).get("hatch.result.stamp.glimmer")
	end)
	test("the rack: Glimmer's row last with its pill; an unknown rarity is named Sparkle; the coat and the motes",function()
		assert(RackShop.Rank.glimmer>RackShop.Rank.legendary and RackShop.Pill.glimmer=="#9FF3E6")
		assert(RackShop.rarityName("mythic")==RackShop.rarityName("legendary")and RackShop.rarityName(nil)==RackShop.rarityName("common"))
		assert(RackShop.rarityName("glimmer")=="Glimmer")
		-- code review 3: a resting egg (Glimmer at 0 units) shows no Glimmer row
		local P=require(game:GetService("ReplicatedStorage").Shared.PaintRack)
		local function glimmerRows(v)
			local n=0
			for _,e in ipairs(RackShop.entries(v))do if e.glimmer then n+=1 end end
			return n
		end
		if RackShop.entries then
			assert(glimmerRows({items={},total=0,glimmer={id="glimmer",units=0}})==0)
			assert(glimmerRows({items={},total=100,glimmer={id="glimmer",units=20}})==1)
		end
		assert(P.GlimmerShare==500)
		assert(Cues.ByMat.glimmer=="glimmer"and Cues.hasParts("glimmer"))
		assert(Cues.glimmerColour(0,true)==Cues.GlimmerColours[1]and Cues.glimmerColour(nil)==Cues.GlimmerColours[1])
		assert(Cues.moteRate(10,0)==3 and Cues.moteRate(50,0)==1.5 and Cues.moteRate(10,1)==3 and Cues.moteRate(30,1)==0 and Cues.moteRate(5,2)==0)
		assert(Cues.glimmerLit(10,{1,2},.1)and not Cues.glimmerLit(10,{1,2,3},.1)and not Cues.glimmerLit(10,{},.9))
	end)
	return{passed=#cases,cases=cases}
end
