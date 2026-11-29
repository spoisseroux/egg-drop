-- Onboarding guardrails (artifacts/qa-2026-11-29-beta52/ONBOARDING-GUARDRAILS.md; Spencer: "no soft blocking"), the client
-- half: the gift chain's circuit breaker (three frames in a row that throw shut it down: no hold, no bubble), the all-set
-- card's ceiling (90 s owed in a garden that never frees up: the course finishes quietly; an error finishes it too),
-- Settings > Skip the tips shown whenever the course is open (the Bear's guide too, whatever `teach` says) and asking
-- with `teach` off, the server's tuck waiver closing the nest prompt, and the parked chip's "Tuck it in" from anywhere.
-- Fake deps and a fake clock only.
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.OnboardGuardClient)(PlayerScripts.Client).
return function(client)
	local Chain=require(client.GiftChain)
	local Wiring=require(client.TeachWiring)
	local Lessons=require(client.TeachLessons)
	local Needs=require(client.BearNeeds)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Teach=require(Shared.TeachMarks)
	local Coach=require(Shared.CoachMarks)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	test("the gift chain's circuit breaker: three errors in a row shut it down (no hold, no bubble, no ribbon); a good frame resets",function()
		assert(Chain.MaxErrors==3)
		local r={shown=true,ribbon=true,row="paint",guides={}}
		local chain=Chain.new({state=function()return{gifts={owed=true,granted={},ready="paint"}}end,clock=function()return 0 end,
			gate=function()return nil end,busy=function()return false end,near=function()return false end,
			bubble={set=function(v)r.shown=v==true end,hop=function()end},ribbon=function(v)r.ribbon=v end,row=function(k)r.row=k end,
			guide=function(g)table.insert(r.guides,g)end,lead=function()end,openShop=function()end,crank=function()end,replay=function()end,
			mask=function()return 0 end,park=function()return true end})
		chain.active={step="paint",gift="paint",phase="invited",at=0}
		assert(chain:holds(),"an invite holds the garden's prompts")
		assert(not chain:failed()and not chain:failed(),"two errors: still running")
		chain:healthy()
		assert(not chain:failed()and not chain:failed(),"a good frame between: counted from zero again")
		assert(chain:failed(),"the third in a row shuts it down")
		assert(chain.dead and not chain:holds()and chain.active==nil,"no hold: the Bear's prompts and the tips go on")
		assert(r.shown==false and r.ribbon==false and r.row==nil,"the bubble, the ribbon and the row released")
		assert(not chain:failed(),"reported once")
		chain:step(10);assert(chain.active==nil and not chain:holds(),"no step after")
		assert(not chain:resume()and not chain:tap()and not chain:shopCrank("paint")and chain:offer()==nil and not chain:replayUnseen(),"no way back in this session")
	end)

	-- A TeachWiring with fake lessons: f is what lessons:read() answers.
	local function wiring(f,over)
		local w={finished=0,mode="Board",free=true,teach=true,needs=nil,sent={}}
		for k,v in pairs(over or {})do w[k]=v end
		w.lessons={read=function()return f end,latch=function()return true end,finish=function()w.finished+=1;f.graduated=true;return true end,
			skipAll=function(_,anyway)table.insert(w.sent,anyway==true);return true end}
		w.picker={}
		w.ui={deck=nil,needs=nil}
		w.wire=Wiring.new({lessons=w.lessons,teach=function()return w.teach end,clientUI=w.ui,roomView={focusing=false},
			board={GetAttribute=function(_,name)if name=="Mode"then return w.mode end;return nil end},attr=function()return nil end,
			text=function(key)return key end,live=function(node)return node~=nil end,picker=w.picker,focused=function()return w.focused~=false end,
			gardenFree=function()if w.throw then error("boom")end;return w.free end,allSet=function()w.cards=(w.cards or 0)+1;return true end})
		return w
	end
	local function owedCard()return{on=true,graduated=false,latched={deckTour=true}}end

	test("the all-set card's ceiling: AllSetWait s owed with no free garden finishes the course quietly; an error finishes it too",function()
		assert(Wiring.AllSetWait==90)
		assert(Lessons.allSet(owedCard())=="card")
		local w=wiring(owedCard())
		for i=1,89*4 do w.wire:step(i*.25,.25)end
		assert(w.finished==0 and not w.cards,"89 s on the deck: still waiting")
		w.focused=false
		for i=1,400 do w.wire:step(100+i*.25,.25)end
		assert(w.finished==0,"alt-tabbed away: the wait stops")
		w.focused=true
		for i=1,8 do w.wire:step(300+i*.25,.25)end
		assert(w.finished==1 and not w.cards,"90 s: finished, no card")
		for i=1,8 do w.wire:step(400+i*.25,.25)end
		assert(w.finished==1,"once")
		-- a garden that frees up in time still gets the card
		local ok=wiring(owedCard(),{mode="Room"})
		for i=1,8 do ok.wire:step(i*.25,.25)end
		assert(ok.cards==1 and ok.finished==0,"free: the card (its showing graduates)")
		-- the error branch: finished, never left open with the card gone for the session
		local bad=wiring(owedCard(),{mode="Room",throw=true})
		bad.wire:step(1,.25)
		assert(bad.finished==1 and bad.wire.allSetDone,"an error still ends the course")
	end)

	test("Skip the tips: shown whenever the course is open, the Bear's guide too whatever `teach` says; it asks with `teach` off",function()
		assert(Wiring.courseOpen({on=true,graduated=false},true,nil),"the lessons' course")
		assert(not Wiring.courseOpen({on=true,graduated=false},false,nil),"teach off and no guide: nothing to skip")
		assert(Wiring.courseOpen({on=false,graduated=false},false,{running=true,done=false}),"the Bear's guide still running")
		assert(not Wiring.courseOpen({on=false},false,{running=true,done=true}),"the guide all set")
		assert(not Wiring.courseOpen({on=true,graduated=true},true,{running=true}),"graduated: never")
		local w=wiring({on=false,graduated=false,latched={}},{teach=false})
		assert(w.picker.skipTipsShown()==false)
		local abandoned=0
		w.ui.needs={guide=true,dead=false,allSet=false,abandon=function(n)abandoned+=1;n.dead=true end}
		assert(w.picker.skipTipsShown()==true,"teach off, the guide running: the row shows")
		-- the confirm: the lessons ask "done:skipped" anyway, and the guide goes for this session
		local Confirm=require(client.ConfirmDialog)
		local ask=Confirm.ask
		Confirm.ask=function(o)o.onConfirm();return {}end
		local okSkip,why=pcall(w.picker.onSkipTips)
		Confirm.ask=ask
		assert(okSkip,why)
		assert(w.sent[1]==true and abandoned==1,"asked with `anyway`; the Bear's guide ended")
		-- TeachLessons: off and not `anyway` still refuses; `anyway` sends, latches done and the tuck for this session
		local sent={}
		local l=Lessons.new({state=function()return{gifts={owed=true,granted={}}}end,teach=function()return false end,send=function(v)table.insert(sent,v)end})
		assert(not l:skipAll(),"off: nothing to skip")
		assert(l:skipAll(true)and table.find(sent,"done:skipped"))
		assert(Teach.has(l.live,"done")and Teach.has(l.live,"tuckWaived"),"this session at once, as the server saves it")
	end)

	test("the tuck waived (TeachMarks `tuckWaived`, any switch): the nest prompt is closed, the guide truly done, no resume, no chip",function()
		local hi=Coach.with(0,"needHi")
		local nest={at=1,n=0,tucked=false}
		local open=Needs.facts({coachMask=hi,nest=nest,stats={rounds=1}},{nest=true})
		assert(not Needs.closed("needNest",open)and not Needs.trulyDone(open,true),"not tucked: the prompt is open")
		local waived=Needs.facts({coachMask=hi,nest=nest,stats={rounds=1},teachMask=Teach.with(0,"tuckWaived")},{nest=true})
		assert(waived.tuckWaived and Needs.closed("needNest",waived)and Needs.trulyDone(waived,true),"the waiver closes it")
		assert(not waived.nestTucked,"never a tuck (no celebration)")
		local live=Needs.facts({coachMask=hi,nest=nest,stats={rounds=1}},{nest=true,teachMask=Teach.with(0,"tuckWaived"),teach=false})
		assert(Needs.closed("needNest",live),"queued this session, and read with `teach` off")
		assert(Needs.resumable({coachMask=hi,nest=nest,stats={rounds=1}}),"an untucked egg: a rejoin resumes the guide")
		assert(not Needs.resumable({coachMask=hi,nest=nest,stats={rounds=1},teachMask=Teach.with(0,"tuckWaived")}),"a rejoin never resumes a waived tuck")
	end)

	test("the parked chip's Tuck it in: the nest's tuck from anywhere; it falls back to the lead when it cannot send",function()
		local tucks,unparks=0,0
		local can=true
		local n=Needs.new({tuckNow=function()if can then tucks+=1 end;return can end})
		n.nestLead={parked=true,unpark=function(lead)unparks+=1;lead.parked=false;return true end}
		n.stepAt=10
		assert(n:chipTap()and tucks==1 and unparks==0 and n.tuckAsked==10,"tucked from the chip")
		can=false
		assert(n:chipTap()and unparks==1 and n.forceNest,"no egg to tuck: the lead again, as before")
		assert(not n:chipTap(),"not parked: nothing")
		local old=Needs.new({})
		old.nestLead={parked=true,unpark=function(lead)lead.parked=false;return true end}
		assert(old:chipTap()and old.forceNest,"no tuckNow: as before")
		-- the nest's side: only an egg drawn, growing and not tucked, nothing in flight
		local Nest=require(client.NestClient)
		local fired={}
		local fake=setmetatable({isOpen=true,view={at=0,readyAt=1000,n=0,tucked=false},now=function()return 10 end,
			claimRemote={FireServer=function(_,body)table.insert(fired,body.kind)end},play=function()end},{__index=Nest})
		assert(fake:tuckFromChip()and fired[1]=="tuck"and fake.tuck~=nil,"sent")
		assert(not fake:tuckFromChip()and #fired==1,"one in flight: not twice")
		fake.tuck=nil;fake.view.tucked=true;assert(not fake:tuckFromChip(),"tucked already")
		fake.view.tucked=false;fake.now=function()return 2000 end;assert(not fake:tuckFromChip(),"ready: it only hatches")
	end)

	return{passed=#cases,cases=cases}
end
