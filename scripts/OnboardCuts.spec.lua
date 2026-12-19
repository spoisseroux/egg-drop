-- The two onboarding cuts (artifacts/handoff-2026-12/PLAN-ONBOARD-CUTS.md and FABLE-ONBOARD-CUTS.md; Spencer OK'd both
-- 2026-12-19): Onboard `stampcard` (today's stamp pressed on "Tutorial complete!") and `tourplay` (the deck tour hands over
-- the live round; a ring on the first results' Leave). Pure rules, fake deps and a fake clock:
--   * the switches: off by default, on in the beta, nothing without order3 / teach
--   * the lessons: no stamp book lesson, the card owed on the tour and the tuck, never a silent end with the stamp owed
--   * the card: due, press, resend, landed (the gift asked only then), given up, landed late; when its button closes it
--   * the tour: step 6 on NEXT, no close, the hold let go; the wiring's deck wait, hold and Leave ring
-- The guard's paused clocks are OnboardGuard.spec's.
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.OnboardCuts)(PlayerScripts.Client).
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Onboard=require(Shared.Onboard)
	local UICopy=require(Shared.UICopy)
	local Lessons=require(client.TeachLessons)
	local Wiring=require(client.TeachWiring)
	local Card=require(client.AllSetCard)
	local Tour=require(client.DeckTour)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b)return type(a)=="number"and math.abs(a-b)<1e-6 end

	test("switches: appended, off by default, on in the beta, nothing without the switch they ride on",function()
		for _,id in ipairs({"stampcard","tourplay"})do
			assert(table.find(Onboard.Features,id)and Onboard.key(id)=="onboard_"..id,id)
			assert(Onboard.Defaults[id]==false and Onboard.BetaDefaults[id]==true,id)
		end
		local function set(over)
			local env={flags={OnboardingV3=true},studio=true,teach=true,order3=true}
			for k,v in pairs(over)do env[k]=v end
			Onboard.inject(env)
		end
		local ok,why=pcall(function()
			set({});assert(not Onboard.stampCardOn()and not Onboard.tourPlayOn(),"not set: off")
			set({stampcard=true});assert(Onboard.stampCardOn()and not Onboard.tourPlayOn())
			set({stampcard=true,order3=false});assert(not Onboard.stampCardOn(),"order3 off: nothing")
			set({tourplay=true});assert(Onboard.tourPlayOn()and not Onboard.stampCardOn())
			set({tourplay=true,teach=false});assert(not Onboard.tourPlayOn(),"teach off: nothing")
		end)
		Onboard.inject(nil)
		assert(ok,why)
	end)

	test("words: every new line exists and the fill-ins fill",function()
		for _,key in ipairs({"teach.tourPlay","teach.leaveEgg","teach.leaveStamp","teach.leaveGarden","onbAllSet.stampTitle","onbAllSet.stampSub",
			"onbAllSet.stampNext","onbAllSet.stampLater"})do assert(UICopy.get(key)~=key,key)end
		assert(UICopy.get("teach.leaveGarden",{pet="Pip"})=="Pip is waiting for you!")
		for _,key in ipairs({"stamp.button","stamp.landed"})do
			assert(string.find(UICopy.get(key,{reward=4}),"+4",1,true),key)
		end
	end)

	test("lessons: with the stamp on the card the book lesson never lights and the card needs the tour and the tuck only",function()
		local function f(over)
			local t={on=true,graduated=false,order3=true,stampCard=true,tucked=true,stamps=0,rounds=0,latched={deckTour=true}}
			for k,v in pairs(over or {})do t[k]=v end
			return t
		end
		assert(Lessons.allSet(f())=="card","the stamp still owed: the card")
		assert(Lessons.allSet(f({stampCard=false}))==nil,"off: waits for the stamp")
		assert(Lessons.allSet(f({tucked=false}))==nil and Lessons.allSet(f({latched={}}))==nil)
		assert(Lessons.allSet(f({latched={deckTour=true,needs=true}}))=="card","architect 7: never a silent end with the stamp owed")
		assert(Lessons.allSet(f({latched={deckTour=true,needs=true},stamps=1}))=="silent","stamped already: as before")
	end)

	test("the snapshot's stamp: the save's own days, never dailyAvailable (false while a save retries)",function()
		local v=Card.stampView({stampDay="20100",dailyDay="20101",dailyAvailable=false,stamps=0,stampReward=4})
		assert(v.due and v.stamps==0 and v.reward==4)
		assert(not Card.stampView({stampDay="20101",dailyDay="20101",stamps=1}).due)
		assert(not Card.stampView(nil).due and not Card.stampView({}).due,"no snapshot: nothing to press")
		assert(not Card.stampLanded(v,Card.stampView(nil)),"a missing snapshot is not a stamp")
		assert(Card.stampLanded(v,{due=false,stamps=1,reward=5})and not Card.stampLanded(v,v))
	end)

	-- A card without its drawing: the stamp's clock on fake deps.
	local function rig(over)
		local r={state={stampDay="1",dailyDay="2",stamps=0,stampReward=4},claims=0,gifts=0,cues={},buzz={}}
		local card=setmetatable({open=true,t=0,title={},sub={},stay=true,copy=UICopy.get},Card)
		card.deps={course=true,reduced=function()return r.reduced==true end,
			stamp={view=function()return Card.stampView(r.state)end,claim=function()r.claims+=1 end},
			gift=function(done)r.gifts+=1;r.giftDone=done end,
			play=function(name)table.insert(r.cues,name)end,haptic=function(name)table.insert(r.buzz,name)end}
		local view=card.deps.stamp.view()
		card.stampDue={phase="due",before=view,reward=view.reward}
		r.card=card
		function r.run(to,dt)dt=dt or .05;while card.t<to-1e-9 do card.t+=dt;card:stepStamp()end end
		function r.land()r.state={stampDay="2",dailyDay="2",stamps=1,stampReward=5}end
		return r
	end

	test("card: pressable once its button shows; the press claims once and buzzes; the gift waits for the stamp",function()
		local r=rig()
		r.run(Card.T.sub-.1);assert(r.card:act("button")==nil,"not before the button shows")
		r.run(Card.T.sub+.05);assert(r.card:act("button")=="stamp"and r.card:act("key")==nil and not r.card:canClose())
		assert(r.gifts==0,"the server refuses the gift before the stamp")
		assert(r.card:stampPress()and not r.card:stampPress()and r.claims==1 and r.buzz[1]=="settle","one press")
		assert(r.card:act("button")==nil,"saving: nothing to press")
		r.run(Card.T.sub+.5);r.land();r.run(Card.T.sub+.55)
		local c=r.card.stampDue.landedAt
		assert(r.card.stampDue.phase=="landed"and r.gifts==1 and r.claims==1 and table.find(r.cues,"charge"))
		assert(r.card.title.Text==nil,"the title swaps after the stamp");r.run(c+Card.Stamp.swap+.05)
		assert(r.card.title.Text==UICopy.get("onbAllSet.done")and r.card.sub.Text==UICopy.get("onbAllSet.stampNext")and table.find(r.cues,"rarity_common"))
		local cues=#r.cues;r.run(c+1);assert(#r.cues==cues and r.gifts==1,"each beat once")
	end)

	test("card: the gift's clock starts at the stamp (architect 2); the button closes a second after the last beat",function()
		local r=rig();r.run(9);r.card:stampPress();r.land();r.run(9.1)
		local c=r.card.stampDue.landedAt
		assert(near(r.card.base+Card.T.gift,c+Card.Stamp.gift),"the gift's beat is C + .7")
		r.giftDone(5);assert(r.card.giftStars==5,"shown, however late on the card")
		local g=r.card.giftArrived-r.card.base
		assert(near(Card.giftAt(g),Card.T.gift)and Card.giftCount(Card.T.gift+3,g,5,false)==5)
		local settled=Card.stampSettled(r.card.stampDue.swapAt,r.card.base,r.card.giftArrived,5,false)
		assert(math.abs(settled-(c+1.62))<.02,"the last beat about C + 1.62")
		r.card.t=settled+Card.SettleGap-.05;assert(r.card:act("button")==nil)
		r.card.t=settled+Card.SettleGap+.01;assert(r.card:act("button")=="press"and r.card:canClose())
		local none=rig();none.run(2);none.card:stampPress();none.land();none.run(2.05)
		none.card.t=none.card.stampDue.landedAt+1.43;assert(none.card:act("button")=="press","no gift: C + 1.42")
	end)

	test("card: no answer: sent again every 1.5 s, three in all, then given up at 6 s; a late stamp still lands, once",function()
		assert(Card.inking(1,1,1)==nil and Card.inking(1.5,1.5,1)=="resend"and Card.inking(5,2,3)==nil and Card.inking(6,0,1)=="later")
		local r=rig();r.run(2);r.card:stampPress();r.run(2+Card.Stamp.giveUp-.2)
		assert(r.claims==Card.Stamp.tries and r.card.stampDue.phase=="inking"and r.card:act("button")==nil)
		r.run(2+Card.Stamp.giveUp+.1)
		assert(r.card.stampDue.phase=="later"and r.card.title.Text==UICopy.get("onbAllSet.done")and r.card.sub.Text==UICopy.get("onbAllSet.stampLater")and r.gifts==0)
		r.run(r.card.t+1.2);assert(r.card:act("button")=="press","never stuck")
		local parties=0;r.land();r.run(r.card.t+.5)
		for _,cue in ipairs(r.cues)do if cue=="rarity_common"then parties+=1 end end
		assert(r.card.stampDue.phase=="landed"and parties==1 and r.gifts==1 and r.card.sub.Text==UICopy.get("onbAllSet.stampNext"),"late: the stamp and the gift, no second party")
	end)

	test("card: stamped elsewhere while it is up lands by itself; the layout's fourth slot is the empty one",function()
		local r=rig();r.run(1);r.land();r.run(1.1);assert(r.card.stampDue.phase=="landed"and r.claims==0)
		local due,today=Card.layout(true,true),Card.layout(true)
		assert(due.title=="onbAllSet.stampTitle"and today.title=="onbAllSet.done"and #due.stamps==4 and #today.stamps==4)
		for _,row in ipairs(due.cues)do assert(row.cue~="rarity_common","no fanfare yet")end
		for _,row in ipairs(due.buzz)do assert(row.at<Card.Stamp.slot,"three landings, none for the empty slot")end
		assert(Card.layout(false,true).title=="onbAllSet.title","never on today's card")
	end)

	test("card: the pulse and the +4; Reduced Motion never moves",function()
		assert(near(Card.pulse(0,1.2,.08),1)and near(Card.pulse(.6,1.2,.08),1.08))
		assert(Card.stampPop(.05)==nil and Card.stampPop(2)==nil)
		local rise,fade=Card.stampPop(.6,false);assert(near(rise,Card.Stamp.popRise)and fade==0)
		rise,fade=Card.stampPop(.6,true);assert(rise==0 and fade==0)
	end)

	test("card: a late gift on a card that stays still shows; a card that leaves refuses it as before",function()
		local late=setmetatable({open=true,t=Card.T.life+1,stay=true,deps={stamp={}}},Card)
		assert(late:gift(5)and near(late.t-late.base,Card.T.gift))
		assert(not setmetatable({open=true,t=Card.T.life,stay=true,deps={}},Card):gift(5),"stampcard off: as before")
		assert(not setmetatable({open=true,t=Card.T.life},Card):gift(5))
	end)

	-- Code review (2026-12-19): `self.due` fell through to the function Card.due, so every card with no stamp due threw while
	-- it was built. These open and step the real card (mock instances), drawing and all.
	local function shown(course,stampState,withStamp)
		local r={state=stampState,cues={},next=0,gifts=0,claims=0}
		local parent=Instance.new("ScreenGui")
		r.card=Card.show(parent,{course=course,stay=course,pet="Pip",petId="pip",copy=UICopy.get,reduced=function()return false end,
			canHatch=function()return false end,play=function(name)table.insert(r.cues,name)end,haptic=function()end,
			gift=function(done)r.gifts+=1;r.giftDone=done end,next=function()r.next+=1 end,
			stamp=if withStamp then{view=function()return Card.stampView(r.state)end,claim=function()r.claims+=1 end}else nil})
		assert(r.card,"the card opens")
		-- its own frames, as the game runs them (the last time and Reduced Motion are the link's)
		local frames=game:GetService("RunService").RenderStepped
		function r.run(to)while r.card.open and r.card.t<to-1e-9 do frames:Fire(.05)end;assert(r.card.open,"still up: a step that throws closes the card")end
		return r
	end

	test("the real card, no stamp due (switch off, already stamped, today's three-stamp card): opens, steps and closes as before",function()
		local done={stampDay="2",dailyDay="2",stamps=1,stampReward=5}
		-- one at a time: every open card steps on the same frame event
		for name,open in pairs({off={true,false},stamped={true,true},old={false,false}})do
			local r=shown(open[1],done,open[2])
			assert(not r.card.stampDue and r.card.slot==nil and r.gifts==1,name..": no slot, the gift asked at once")
			assert(r.card.layout.title~="onbAllSet.stampTitle",name)
			assert(r.card:act("button")==nil and not r.card:canClose(),name..": not before its button")
			r.run(1);r.giftDone(5);r.run(Card.T.life-.2)
			assert(r.card.open and r.card.stamps[#r.card.stamps].holder.Visible,name..": the last stamp landed")
			assert(r.card:act("button")=="press"and r.claims==0,name..": What's next?")
			r.card:close();assert(not r.card.open)
		end
	end)

	test("the real card, the stamp due: the empty slot, the press, the landing, the gift, the button; and given up",function()
		local r=shown(true,{stampDay="1",dailyDay="2",stamps=0,stampReward=4},true)
		local c=r.card
		assert(c.stampDue and c.slot and r.gifts==0)
		r.run(Card.T.sub+.1)
		assert(c.slot.holder.Visible and c.slot.hit.Visible and not c.stamps[4].holder.Visible and c.stamps[3].holder.Visible,"three landed, the fourth empty")
		assert(c.button.Text==UICopy.get("stamp.button",{reward=4})and c.title.Text==UICopy.get("onbAllSet.stampTitle"))
		assert(not table.find(r.cues,"rarity_common"),"no fanfare yet")
		assert(c:act("button")=="stamp"and c:stampPress()and r.claims==1);r.run(c.t+.3)
		assert(not c.slot.hit.Visible and c.button.BackgroundTransparency==Card.Stamp.dim,"saving: dimmed")
		r.state={stampDay="2",dailyDay="2",stamps=1,stampReward=5};r.run(c.t+.1);r.giftDone(5);r.run(c.t+.15)
		assert(c.stamps[4].holder.Visible and not c.slot.holder.Visible and c.slot.pop.Visible and c.slot.pop.Text==UICopy.get("stamp.landed",{reward=4}))
		r.run(c.t+3)
		assert(c.title.Text==UICopy.get("onbAllSet.done")and c.button.Text==UICopy.get("onbAllSet.next")and c:act("button")=="press"and not c.slot.pop.Visible)
		assert(c.giftStars==5 and c.button.BackgroundTransparency==0)
		c:close()
		local late=shown(true,{stampDay="1",dailyDay="2",stamps=0,stampReward=4},true)
		late.run(2);late.card:stampPress();late.run(2+Card.Stamp.giveUp+1.5)
		assert(late.card.slot.holder.Visible and not late.card.stamps[4].holder.Visible and late.card:act("button")=="press","given up: the slot stays empty, the card closes")
		late.card:close()
	end)

	test("tour: `tourplay` ends on NEXT; the same saves, never a close, the hold let go; off it is today's",function()
		local steps=Tour.stepsFor(true)
		assert(#steps==6 and steps[6].id=="play"and steps[6].cards[1]=="Next"and steps[6].words=="teach.tourPlay")
		assert(Tour.stepsFor(false)==Tour.Steps and Tour.Steps[6].id=="quests")
		for i=1,5 do assert(steps[i]==Tour.Steps[i])end
		local has=function(name)return name~="Next"end
		assert(#Tour.plan(has,steps)==6,"no NEXT card: Goals stands in")
		for _,play in ipairs({true,false})do
			local r={saved={},events={},closes=0,now=0,ctx={mode="Board",phase="Playing",drops=0,over=false,overlay=false}}
			local f={on=true,graduated=false,latched={},rounds=0}
			local cards={}
			for _,name in ipairs({"Goals","EggsLeft","WinPays","Difficulty","Score","Chain","QuestHandle","Next"})do
				cards[name]={Name=name,Visible=true,IsA=function(_,class)return class=="GuiObject"end}
			end
			local deck={hudRoot={FindFirstChild=function(_,name)return cards[name]end},visible=true,tourHold=false,
				boot={playing=false,finishes=0},bootHost={Visible=false},teachDim=function()end}
			local tour=Tour.new({facts=function()return f end,ctx=function()return table.clone(r.ctx)end,deck=function()return deck end,
				latch=function(id)table.insert(r.saved,id);f.latched[id]=true end,text=function(k)return k end,
				pointer={show=function(_,target)r.at=target;return true end,hide=function()r.at=nil end,step=function()end},
				hold=function(on)deck.tourHold=on end,close=function()r.closes+=1;r.ctx.mode="Room";return true end,
				event=function(n)table.insert(r.events,n)end,playerGui=function()return nil end,listen=false,play=function()return play end})
			local function run(s)for _=1,s*4 do r.now+=.25;tour:step(r.now,.25)end end
			deck.boot.playing=true;run(.5);deck.boot.playing=false;deck.boot.finishes=1;run(1)
			local last
			for _=1,6 do last=r.at and r.at.Name;tour:act("next");run(.25)end
			assert(last==(if play then "Next"else "QuestHandle"),tostring(last))
			for _,id in ipairs(Tour.Saves)do assert(table.find(r.saved,id),id)end
			run(Tour.CloseAfter+1)
			assert(not deck.tourHold and not tour:busy())
			if play then assert(r.closes==0 and r.ctx.mode=="Board","the round is theirs")
			else assert(r.closes>=1 and r.ctx.mode=="Room","off: it closes itself")end
		end
	end)

	local function wiring(f,over)
		local w={finished=0,mode="Room",free=true,play=true,cards=0,latches={}}
		for k,v in pairs(over or {})do w[k]=v end
		w.ui={}
		w.pointer={show=function(_,target,words)w.at,w.words=target,words;return true end,hide=function()w.at=nil end,step=function()end}
		w.wire=Wiring.new({lessons={read=function()return f end,latch=function(_,id)table.insert(w.latches,id);return true end,
				finish=function()w.finished+=1;f.graduated=true;return true end,skipAll=function()end},
			teach=function()return true end,clientUI=w.ui,roomView={focusing=false},picker={},pointer=w.pointer,
			board={GetAttribute=function(_,name)if name=="Mode"then return w.mode end;return nil end},attr=function()return nil end,
			text=function(key)return key end,live=function(node)return node~=nil end,focused=function()return true end,
			gardenFree=function()return w.free end,allSet=function()w.cards+=1;return true end,
			tourPlay=function()return w.play end,hold=function()return w.held==true end,recap=function()return w.recap end})
		w.now=0
		function w.run(s)for _=1,s*4 do w.now+=.25;w.wire:step(w.now,.25)end end
		return w
	end
	local function course(over)
		local f={on=true,graduated=false,order3=true,stampCard=true,tucked=true,stamps=0,rounds=1,latched={deckTour=true}}
		for k,v in pairs(over or {})do f[k]=v end
		return f
	end

	test("wiring (architect 1, 3): rounds on the deck never run the card's 90 s down; the hold does wait, inside the cap",function()
		local w=wiring(course(),{mode="Board"});w.run(300)
		assert(w.finished==0 and w.cards==0,"still owed after five minutes of play")
		w.mode="Room";w.run(2);assert(w.cards==1 and w.finished==0 and #w.latches==0,"back in the garden: the card")
		local off=wiring(course(),{mode="Board",play=false});off.run(95);assert(off.finished==1,"tourplay off: the ceiling as before")
		local held=wiring(course(),{held=true});held.run(10);assert(held.cards==0)
		held.held=false;held.run(2);assert(held.cards==1)
		local stuck=wiring(course(),{held=true});stuck.run(Wiring.AllSetWait+2);assert(stuck.finished==1,"a stuck hold never strands the course")
		local claimed=wiring(course({stampClaimed=true}));claimed.run(2)
		assert(claimed.cards==1 and claimed.latches[1]=="stampBook","today's stamp already behind the save: latched before the card graduates")
	end)

	test("wiring: the ring on the first results' Leave, once settled, with what waits; gone for good when they choose",function()
		local leave={IsA=function()return false end} -- in no ScreenGui: the ring draws where it stands
		local w=wiring(course({tucked=false}),{mode="Board",recap={visible=true,pending=true,leave=leave}})
		w.run(5);assert(w.at==nil,"not while the Stars save")
		w.recap.pending=false;w.run(2);assert(w.at==nil);w.run(1)
		assert(w.at==leave and w.words=="teach.leaveEgg")
		w.recap.visible=false;w.run(.5);assert(w.at==nil)
		w.recap.visible=true;w.run(5);assert(w.at==nil,"once a session")
		local menu=wiring(course(),{mode="Board",recap={visible=true,leave=leave}});menu.run(4);assert(menu.at==leave)
		menu.ui.deckOverlayOpen=function()return menu.over==true end
		menu.over=true;menu.recap.visible=false;menu.run(1);assert(menu.at==nil)
		menu.over=false;menu.recap.visible=true;menu.run(4);assert(menu.at==leave,"Quests opened over the results: the ring comes back")
		assert(Wiring.leaveWords(course())=="teach.leaveStamp"and Wiring.leaveWords(course({stamps=1}))=="teach.leaveGarden")
		assert(Wiring.leaveWords(course({stampCard=false}))=="teach.leaveGarden")
		for name,over in pairs({off={play=false},noLeave={recap={visible=true,canLeave=false,leave=leave}}})do
			local n=wiring(course(),{mode="Board",play=if name=="off"then false else true,recap=over.recap or{visible=true,leave=leave}})
			n.run(6);assert(n.at==nil,name)
		end
		local done=wiring(course({graduated=true}),{mode="Board",recap={visible=true,leave=leave}});done.run(6);assert(done.at==nil,"course over: never")
	end)

	test("pointer: the Leave label stands over the whole button block, the ring stays on Leave",function()
		local Pointer=require(client.TeachPointer)
		local leave={x=1250,y=760,w=160,h=44}
		local block=Pointer.union(leave,{{x=1240,y=582,w=180,h=60},{x=1240,y=650,w=180,h=44}})
		assert(block.x==1240 and block.y==582 and block.w==180 and block.h==222)
		local x,y,side=Pointer.labelSpot(block,{w=2107,h=864},186,nil,0,0,true)
		assert(side=="above"and y+Pointer.LabelH<=582 and y==582-Pointer.Gap-Pointer.LabelH and x==1330-93)
		local _,hand=Pointer.labelSpot(block,{w=2107,h=864},186,nil,0,0);assert(hand<y,"room for the hand only where it is")
		assert(Pointer.union(leave,{}).y==leave.y)
	end)

	return {passed=#cases,cases=cases}
end
