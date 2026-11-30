-- Beta 60 rows 12 to 14 (artifacts/qa-2026-11-30-beta60/PLAN-ONBOARD-ORDER.md, Onboard `order3`; Spencer: "the order of
-- the onboarding (after the first hatch) should be egg machine, then the pocket deck tutorial ..., and then the bonus
-- egg, and then the stamp book" + "we need to make the tutorial complete!" + "thing with the 5 extra stars wait at least a
-- second after its animation finishes before it can be clicked closed"). The client half, pure rules and fake deps:
--   * a fresh save walks each step in order (the Bear, the egg machine's gift, the deck, the tuck, the stamp book,
--     Tutorial complete) and the later invites wait for the course's end; order3 off is today's order
--   * a blocked gift never stalls the deck; old saves at each mid-step land on the right next step
--   * the stamp lesson's four pointer steps, its show-only ring, its ignores (told to the server, back after a rest)
--   * the +5 retry waits for the stamp; Skip the tips; the card's settle gate and its four-stamp layout
-- The server half (the guard's ladder, the waivers, the load rules) is OnboardGuard.spec.
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.OnboardOrder3)(PlayerScripts.Client).
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Lessons=require(client.TeachLessons)
	local Chain=require(client.GiftChain)
	local Needs=require(client.BearNeeds)
	local Wiring=require(client.TeachWiring)
	local Card=require(client.AllSetCard)
	local Coach=require(Shared.CoachMarks)
	local Teach=require(Shared.TeachMarks)
	local Gift=require(Shared.WelcomeGift)
	local UICopy=require(Shared.UICopy)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function latched(...)local m=0;for _,id in ipairs({...})do m=Teach.with(m,id)end;return m end
	local function near(a,b)return type(a)=="number"and math.abs(a-b)<1e-6 end
	local hi=Coach.with(0,"needHi")
	local untucked={n=0,tucked=false,ready=false}
	local tuckedNest={n=0,tucked=true,ready=false}
	-- The owner snapshot along the course. over: fields to set.
	local function snap(over)
		local s={status="Ready",totalWins=0,coachMask=0,nectar=0,stats={rounds=0},toyUnlocks={},petHues={},stamps=0,welcomeGift=0,
			inventoryMask=1,nest=untucked,gifts={owed=true,granted={}},dash={ribbons={}}}
		for k,v in pairs(over or {})do s[k]=v end
		return s
	end
	local function lessonFacts(state,order3,teachMask)return Lessons.facts(state,{teach=true,order3=order3~=false,nestOn=true,teachMask=teachMask})end
	local function chainFacts(state,order3,deckNext)return Chain.facts(state,{teach=true,order3=order3~=false,deckNext=deckNext==true})end
	local function needFacts(state,order3)return Needs.facts(state,{teach=true,order3=order3~=false,nest=true,saidHi=Coach.has(state.coachMask,"needHi")})end
	local function deckNext(state,order3)return table.find(Lessons.candidates(lessonFacts(state,order3),{skipped={},asked={},parked={}}),"deck")~=nil end
	local function chainNext(state,order3)return Chain.next(chainFacts(state,order3,deckNext(state,order3)))end

	test("a fresh save walks the new order: the Bear, the egg machine, the deck, the tuck, the stamp book, Tutorial complete",function()
		-- 1. the Bear: Pet Bear! first, nothing else
		local s=snap()
		assert(Needs.current(needFacts(s),{on=true,owned=1,order=Needs.GuideOrder})=="needHi")
		assert(Lessons.next(lessonFacts(s),{})==nil and chainNext(s)==nil)
		-- 2. the hello saved: the egg machine's gift (the server's ready; GiftEggs.due opens it at the hello)
		s=snap({coachMask=hi,gifts={owed=true,granted={},ready="outfit"}})
		assert(chainNext(s)=="outfit","the egg machine's gift first")
		assert(not deckNext(s),"the deck waits for the gift")
		assert(not Needs.available("needNest",needFacts(s)),"the tuck waits for the deck tour")
		assert(Needs.current(needFacts(s),{on=true,owned=1,order=Needs.GuideOrder})==nil,"no Bear bubble over the gift")
		-- 3. the gift given and seen: the Pocket Deck, "Let's learn to play!"
		s=snap({coachMask=hi,gifts={owed=true,granted={outfit=true}}})
		assert(deckNext(s)and chainNext(s)=="deck","the deck invite")
		assert(Chain.head("deck",chainFacts(s))=="teach.deckLearn"and UICopy.get("teach.deckLearn")=="Let's learn to play!")
		assert(Lessons.allSet(lessonFacts(s))==nil)
		-- the later invites are held, not dropped, while the course runs
		local held=snap({coachMask=hi,stats={rounds=0},gifts={owed=true,granted={outfit=true,paint=true},ready="toy"}})
		assert(chainNext(held)=="deck","the deck invite before a Toy gift")
		held.teachMask=latched("deckTour")
		assert(chainNext(held)==nil,"the tour seen: a Toy gift ready still waits for the course's end")
		-- 4. the tour seen: the tuck (its Bonus Egg card follows the first tuck, NestLead's own)
		local tour=latched("deckTour")
		s=snap({coachMask=hi,teachMask=tour,gifts={owed=true,granted={outfit=true}}})
		assert(Needs.available("needNest",needFacts(s))and Needs.current(needFacts(s),{on=true,owned=1,order=Needs.GuideOrder})=="needNest")
		assert(Lessons.next(lessonFacts(s),{})==nil,"the stamp book waits for the tuck")
		assert(Lessons.allSet(lessonFacts(s))==nil,"no card yet")
		assert(chainNext(s)==nil)
		-- 5. tucked: the stamp book
		s=snap({coachMask=hi,teachMask=tour,nest=tuckedNest,gifts={owed=true,granted={outfit=true}}})
		assert(Lessons.next(lessonFacts(s),{})=="stamp")
		assert(Lessons.allSet(lessonFacts(s))==nil,"Tutorial complete waits for the stamp")
		-- 6. stamp 1 on the card: Tutorial complete! (the +5 is its gift)
		s.stamps=1
		assert(Lessons.next(lessonFacts(s),{})==nil and Lessons.allSet(lessonFacts(s))=="card")
		assert(Lessons.finished(lessonFacts(s)),"the course's lessons all done (Course3)")
		assert(not Lessons.finished(lessonFacts(snap({teachMask=tour,nest=tuckedNest}))),"the tour alone is not the new course")
		-- 7. graduated: the held invites come back
		held.teachMask=latched("deckTour","done","needs");held.nest=tuckedNest;held.stamps=1
		assert(chainNext(held)=="toy","after the course: the Toy gift")
		assert(Lessons.allSet(lessonFacts(held))==nil)
	end)

	test("order3 off is today's order: the tuck after the hello, the gift after it, the card at the tour, no stamp lesson",function()
		local s=snap({coachMask=hi,gifts={owed=true,granted={}}})
		assert(Needs.available("needNest",needFacts(s,false)),"the tuck right after the hello")
		assert(not deckNext(s,false)and chainNext(s,false)==nil,"no deck before a gift")
		assert(Chain.head("deck",chainFacts(s,false))=="teach.deckInvite")
		local toured=snap({coachMask=hi,teachMask=latched("deckTour"),gifts={owed=true,granted={paint=true}}})
		assert(Lessons.allSet(lessonFacts(toured,false))=="card","You're all set! at the tour's end, tucked or not")
		local tucked=snap({coachMask=hi,teachMask=latched("deckTour"),nest=tuckedNest,gifts={owed=true,granted={paint=true}}})
		assert(table.find(Lessons.candidates(lessonFacts(tucked,false),{}),"stamp")==nil,"no stamp lesson")
		local held=snap({coachMask=hi,teachMask=latched("deckTour"),gifts={owed=true,granted={paint=true},ready="toy"}})
		assert(chainNext(held,false)=="toy","no hold")
		assert(Lessons.finished(lessonFacts(toured,false)),"Course: the tour alone")
	end)

	test("a gift that can never come (no hat left, closet full) never stalls the deck; a gift still coming holds it",function()
		local blocked=snap({coachMask=hi,gifts={owed=true,granted={}}}) -- the server has nothing ready, nothing given
		assert(deckNext(blocked)and chainNext(blocked)=="deck","no gift coming: the deck")
		local unseen=snap({coachMask=hi,gifts={owed=true,granted={outfit=true},unseen={kind="outfit"}}})
		assert(not Lessons.ready("deck",lessonFacts(unseen),{}),"its card still to see: it waits")
		-- the hello only in this session's coach bits (not saved yet): the snapshot's gifts may not say ready yet, so wait
		local early=snap({coachMask=0,gifts={owed=true,granted={}}})
		assert(not Lessons.ready("deck",Lessons.facts(early,{teach=true,order3=true,mask=hi}),{}),"the saved hello, never a guess")
	end)

	test("old saves mid-course land on the right next step (at the tuck, past the tour untucked, past the tour tucked, graduated)",function()
		-- at today's tuck step (hello, egg untucked, no gift yet): the gift and the deck first, the tuck after the tour
		local atTuck=snap({coachMask=hi,gifts={owed=true,granted={},ready="outfit"}})
		assert(chainNext(atTuck)=="outfit"and not Needs.available("needNest",needFacts(atTuck)))
		-- past the gift and the tour, not tucked (the old order's waiver aside): the tuck, then the stamp
		local pastTour=snap({coachMask=hi,teachMask=latched("deckTour"),gifts={owed=true,granted={outfit=true}}})
		assert(Needs.available("needNest",needFacts(pastTour))and Lessons.next(lessonFacts(pastTour),{})==nil)
		-- past the tour with the old waiver saved (tuckWaived): the stamp book, then the card
		local waived=snap({coachMask=hi,teachMask=latched("deckTour","tuckWaived"),gifts={owed=true,granted={outfit=true}}})
		assert(Lessons.next(lessonFacts(waived),{})=="stamp"and Lessons.allSet(lessonFacts(waived))==nil)
		-- a save that stamped in an earlier session: the book is behind it
		waived.stamps=2
		assert(Lessons.next(lessonFacts(waived),{})==nil and Lessons.allSet(lessonFacts(waived))=="card")
		-- the need bubbles over from an older build (silent graduation): it still waits for the stamp book
		local silent=snap({coachMask=hi,teachMask=latched("deckTour","needs"),nest=tuckedNest,gifts={owed=true,granted={outfit=true}}})
		assert(Lessons.allSet(lessonFacts(silent))==nil and Lessons.next(lessonFacts(silent),{})=="stamp")
		silent.teachMask=latched("deckTour","needs","stampWaived")
		assert(Lessons.allSet(lessonFacts(silent))=="silent","the server's waiver closes it")
		-- graduated: nothing at all
		local done=snap({coachMask=hi,teachMask=latched("deckTour","done"),nest=tuckedNest})
		assert(Lessons.next(lessonFacts(done),{})==nil and Lessons.allSet(lessonFacts(done))==nil)
		-- the nest off in this world counts as tucked
		local noNest=snap({coachMask=hi,teachMask=latched("deckTour"),nest=nil,gifts={owed=true,granted={outfit=true}}})
		assert(Lessons.next(Lessons.facts(noNest,{teach=true,order3=true,nestOn=false}),{})=="stamp")
		assert(Lessons.next(Lessons.facts(noNest,{teach=true,order3=true,nestOn=true}),{})==nil,"the nest on, no egg yet: the guard's tuck waiver frees it")
	end)

	-- the controller with fake targets (TeachLessons.spec's rig, the stamp lesson's steps)
	local function rig(state)
		local r={state=state,now=0,events={},targets={},sent={}}
		r.pointer={show=function(_,target,words)r.at=target;r.words=words;return true end,hide=function()r.at=nil end,step=function()end}
		r.lessons=Lessons.new({state=function()return r.state end,mask=function()return 0 end,teach=function()return r.teach~=false end,
			park=function()return true end,pointer=r.pointer,text=function(k)return k end,order3=function()return r.order3~=false end,nestOn=function()return true end,
			event=function(n,id)table.insert(r.events,n..":"..tostring(id))end,send=function(v)table.insert(r.sent,v)end,
			stampDone=function()r.closed=(r.closed or 0)+1 end, -- beta 61 row 3: the quest log and the menu close
			target=function(id)local t=r.targets[id];if t then return t.node,t.words end;return nil end})
		function r.run(seconds)
			local t=0
			while t<seconds-1e-9 do r.now+=.25;t+=.25;r.lessons:step(r.now,.25)end
		end
		function r.count(value)local n=0;for _,v in ipairs(r.sent)do if v==value then n+=1 end end;return n end
		return r
	end
	local function ready()return snap({coachMask=hi,teachMask=latched("deckTour"),nest=tuckedNest,gifts={owed=true,granted={outfit=true}}})end

	test("the stamp lesson: Open the Menu!, Your daily stamp!, Tap to stamp!, then A new stamp every day! saves the book",function()
		local r=rig(ready())
		r.targets.stamp={node="MenuButton",words="stampMenu"}
		r.run(.5);assert(r.at=="MenuButton"and r.words=="teach.menu"and r.events[1]=="TeachShown:stamp")
		r.targets.stamp={node="QuestsTile",words="stampQuests"}
		r.run(.5);assert(r.at=="QuestsTile"and r.words=="teach.stampQuests")
		r.targets.stamp={node="StampButton",words="stampTap"}
		r.run(.5);assert(r.at=="StampButton"and r.words=="teach.stampTap")
		-- the stamp lands (stamp 1, +4 Stars): the card rings a moment before the book is saved
		r.state=ready();r.state.stamps=1
		r.targets.stamp={node="StampCard",words="stampDaily"}
		r.run(.5);assert(r.at=="StampCard"and r.words=="teach.stampDaily","A new stamp every day!")
		assert(r.count("stampBook")==0,"not before StampSeen s")
		r.run(Lessons.StampSeen);assert(r.count("stampBook")==1 and r.at==nil,"saved, the ring goes")
		r.run(5);assert(r.at==nil and r.count("stampBook")==1,"once")
		assert(Lessons.allSet(r.lessons:read())=="card","Tutorial complete! is owed")
		for _,key in ipairs({"teach.menu","teach.stampQuests","teach.stampTap","teach.stampDaily"})do assert(UICopy.get(key)~=key,key)end
		-- the quest log closed right after the stamp: the book is saved at once
		local q=rig(ready());q.targets.stamp={node="StampButton",words="stampTap"};q.run(.5)
		q.state=ready();q.state.stamps=1;q.targets.stamp=nil
		q.run(.25);assert(q.count("stampBook")==1)
		-- today's stamp already claimed (no stamp button): the card's ring alone, show-only, saves it
		local claimedState=ready();claimedState.stampDay="19700";claimedState.dailyDay="19700"
		local c=rig(claimedState);c.targets.stamp={node="StampCard",words="stampDaily"}
		c.run(Lessons.StampSeen+.25);assert(c.count("stampBook")==1 and c.lessons.live~=nil and Teach.has(c.lessons.live,"stampBook"))
		-- off: no stamp lesson
		local off=rig(ready());off.order3=false;off.targets.stamp={node="MenuButton",words="stampMenu"};off.run(1);assert(off.at==nil)
	end)

	-- Beta 60 review 2: the client latches only by the server's own rule (stamp 1, or today's stamp claimed by the
	-- snapshot's days); a Stamp button hidden for any other reason (a save not Ready, a stale day) is not a stamp.
	test("beta 60 review: no ring and no latch for a hidden Stamp button the server would not count; Tutorial complete waits",function()
		for _,why in ipairs({{},{stampDay="19699",dailyDay="19700"}})do
			local s=ready();for k,v in pairs(why)do s[k]=v end
			local r=rig(s);r.targets.stamp={node="StampCard",words="stampDaily"}
			r.run(Lessons.StampSeen+3)
			assert(r.at==nil and r.count("stampBook")==0,"no ring, no latch")
			assert(not Teach.has(r.lessons.live,"stampBook")and Lessons.allSet(r.lessons:read())==nil,"Tutorial complete! still waits")
		end
		assert(Lessons.stampBehind({stamps=1})and Lessons.stampBehind({stampClaimed=true})and not Lessons.stampBehind({stamps=0}))
		local f=Lessons.facts(snap({stampDay="19700",dailyDay="19700"}),{teach=true,order3=true})
		assert(f.stampClaimed and not Lessons.facts(snap({stampDay="19699",dailyDay="19700"}),{teach=true,order3=true}).stampClaimed)
		-- the stamp button pressed, the save answered the stamp: the ring, then the latch (the normal path)
		local q=rig(ready());q.targets.stamp={node="StampButton",words="stampTap"};q.run(.5)
		q.state=ready();q.state.stamps=1;q.targets.stamp={node="StampCard",words="stampDaily"}
		q.run(Lessons.StampSeen+.5);assert(q.count("stampBook")==1)
		-- the server's waiver landed while the ring would show: no refused latch is sent, the lesson is done
		local w=rig(ready());w.targets.stamp={node="StampButton",words="stampTap"};w.run(.5)
		w.state=ready();w.state.teachMask=latched("deckTour","stampWaived");w.targets.stamp={node="StampCard",words="stampDaily"}
		w.run(3);assert(w.count("stampBook")==0 and w.at==nil and Lessons.allSet(w.lessons:read())=="card")
	end)

	-- Beta 60 review 3: the deck tour's own waiver (the tuck and the stamp book wait behind it): the server's `tourWaived`
	-- counts as the tour seen everywhere; ignored deck invites and pointers are told ("park:tour").
	test("beta 60 review: the deck tour waived lets the tuck, the stamp book and Tutorial complete go on; ignores are told",function()
		local waived=snap({coachMask=hi,teachMask=latched("tourWaived"),gifts={owed=true,granted={outfit=true}}})
		assert(Needs.available("needNest",needFacts(waived)),"the tuck")
		assert(not deckNext(waived)and chainNext(waived)==nil,"no deck invite any more")
		waived.nest=tuckedNest
		assert(Lessons.next(lessonFacts(waived),{})=="stamp","the stamp book")
		waived.stamps=1
		assert(Lessons.allSet(lessonFacts(waived))=="card","Tutorial complete!")
		assert(Gift.due(waived,true,nil,nil,nil,true),"the +5 is due (the waiver stands in for the tour)")
		assert(not Teach.validId("tourWaived")and Teach.parse("tourWaived")==nil and Teach.Bits.tourWaived==22)
		local p=Teach.parse("park:tour");assert(p and p.kind=="park"and p.id=="tour")
		-- an ignored deck pointer tells the server under order3 (and park:deck as before); off: only park:deck
		local deckState=snap({coachMask=hi,gifts={owed=true,granted={outfit=true}}})
		local r=rig(deckState);r.targets.deck={node="Deck",words="deck"}
		r.run(Lessons.Ignore+.5);assert(r.count("park:tour")==1 and r.count("park:deck")==1)
		local o=rig(deckState);o.order3=false;o.targets.deck={node="Deck",words="deck"}
		o.run(Lessons.Ignore+.5);assert(o.count("park:tour")==0 and o.count("park:deck")==1)
		-- an ignored deck invite bubble tells the server through deps.deckIgnored when GiftChain parks it. Beta (64) row 3
		-- (Spencer: "we shouldn't be able to close the free egg! ... And the game one too"): in the course the deck invite
		-- is locked, so it is never parked (it hops again) and nothing is told; the server's own TourAfter clock stays.
		local told=0
		local now=0
		local chain=Chain.new({state=function()return deckState end,clock=function()return now end,gate=function()return nil end,busy=function()return false end,
			near=function()return false end,bubble={set=function()end,hop=function()end},ribbon=function()end,row=function()end,lead=function()end,
			crank=function()end,replay=function()end,mask=function()return 0 end,park=function()return true end,teach=function()return true end,
			deckNext=function()return true end,order3=function()return true end,deckIgnored=function()told+=1 end})
		for _=1,200 do now+=.25;chain:step(now)end
		assert(told==0 and chain.active and chain.active.step=="deck"and chain.active.locked,"beta (64) row 3: locked, never parked")
	end)

	test("an ignored stamp pointer fades, is told to the server each time, and comes back after StampRest s (never a soft lock)",function()
		local r=rig(ready())
		r.targets.stamp={node="MenuButton",words="stampMenu"}
		r.run(Lessons.Ignore+.5);assert(r.at==nil and r.count("park:stamp")==1,"ignored once: told")
		r.run(Lessons.StampRest-1);assert(r.at==nil,"resting")
		r.run(1.5);assert(r.at=="MenuButton","back after its rest")
		r.run(Lessons.Ignore+.5);assert(r.count("park:stamp")==2,"ignored twice: the server waives it (OnboardGuard)")
		-- the waiver lands in the snapshot: the lesson is done, the card is owed
		r.state=ready();r.state.teachMask=latched("deckTour","stampWaived")
		r.run(Lessons.StampRest+1);assert(r.at==nil and Lessons.allSet(r.lessons:read())=="card")
		-- Skip the tips: nothing more, and the server pays the +5 once (its ended ask)
		local k=rig(ready());k.targets.stamp={node="MenuButton",words="stampMenu"};k.run(.5);assert(k.at=="MenuButton")
		assert(k.lessons:skipAll()and k.count("done:skipped")==1);k.run(1);assert(k.at==nil and Lessons.allSet(k.lessons:read())==nil)
		assert(not k.lessons:skipAll()or k.count("done:skipped")==1,"asked once")
		assert(Gift.due({welcomeGift=0,inventoryMask=1,totalWins=0,teachMask=Teach.doneBits()},true,nil,nil,true,true),"ended: paid once by its receipt")
	end)

	test("the stamp lesson's targets: only in the garden; the Menu, the hub's Quests, the Stamp button, the card",function()
		local function step(view)return Wiring.stampStep(view)end
		assert(step({mode="Board",free=true})==nil,"never mid-round (the Menu there is the Pocket menu)")
		assert(step({mode="Room",free=true})=="stampMenu")
		assert(step({mode="Room",free=false})==nil,"a card or prompt up: wait")
		assert(step({mode="Room",menu={open=true}})=="stampQuests")
		assert(step({mode="Room",menu={open=true,page=true}})==nil,"Things to do's page: wait")
		assert(step({mode="Room",log={visible=true,tab="daily",stamp=true,card=true}})=="stampTap")
		assert(step({mode="Room",log={visible=true,tab="daily",stamp=false,card=true}})=="stampDaily")
		assert(step({mode="Room",log={visible=true,tab="weekly",stamp=true,card=true}})==nil)
	end)

	test("the +5 retry waits for the stamp book under order3 (never a toast before Tutorial complete!); off as before",function()
		local s=snap({coachMask=hi,teachMask=latched("deckTour"),nest=tuckedNest})
		local clock={}
		for t=0,120,5 do assert(not Gift.shouldAsk(s,true,0,clock,t,true),"no stamp: never asks")end
		local off={};local asked=false
		for t=0,40,5 do if Gift.shouldAsk(s,true,0,off,t)then asked=true end end
		assert(asked,"today's order: asks after AskAfter s")
		s.stamps=1
		local after={};asked=false
		for t=0,40,5 do if Gift.shouldAsk(s,true,0,after,t,true)then asked=true end end
		assert(asked,"stamped: asks again")
		local latch={};asked=false
		s.stamps=0
		for t=0,40,5 do if Gift.shouldAsk(s,true,0,latch,t,true,latched("stampBook"))then asked=true end end
		assert(asked,"this session's latch counts")
	end)

	test("the +5 card: taps, B/Esc and its button wait a second after the last beat; Tutorial complete!'s four stamps",function()
		-- no gift: the button at T.sub, closable a second later
		assert(Card.settled(nil)==Card.T.sub and not Card.closable(Card.T.sub+.99)and Card.closable(Card.T.sub+1))
		-- the gift at 0.9: the fifth Star lands at +0.67, the pill punches 0.25 more
		local at=Card.T.gift
		assert(near(Card.settled(at,5,false),at+4*Card.Gift.gap+Card.Gift.fly+Card.Gift.punchTime),"about at + 0.92")
		assert(not Card.closable(at+.92+.99,at,5,false)and Card.closable(at+.92+1,at,5,false))
		-- a late gift pushes it back, and the card's own life still ends later
		local late=4
		assert(not Card.closable(5.5,late,5,false)and Card.closable(late+.92+1,late,5,false))
		assert(Card.life(late)>Card.settled(late,5,false)+Card.SettleGap,"the life always comes later")
		local edge=Card.T.life-.01
		assert(Card.life(edge)>=Card.settled(edge,5,false)+Card.SettleGap)
		-- Reduced Motion: the count lands at once (settled at the gift's start, never before the button)
		assert(Card.settled(at,5,true)==math.max(Card.T.sub,at)and Card.settled(3,5,true)==3)
		-- too late to show: as no gift
		assert(Card.settled(Card.T.life,5,false)==Card.T.sub)
		-- Tutorial complete!: four stamps, before the title; today's three
		local course,old=Card.layout(true),Card.layout(false)
		assert(#course.stamps==4 and #old.stamps==3 and course.title=="onbAllSet.done"and old.title=="onbAllSet.title")
		assert(UICopy.get("onbAllSet.done")=="Tutorial complete!")
		for i,stamp in ipairs(course.stamps)do
			assert(UICopy.get(stamp.key)~=stamp.key,stamp.key)
			assert(Card.stampScale(i,course.at[i]-.01,course.at)==nil and Card.stampScale(i,course.at[i]+Card.T.stamp,course.at)==1)
			assert(course.at[i]+Card.T.stamp<=Card.T.title+.07,"lands by the title")
		end
		local labels={}
		for _,stamp in ipairs(course.stamps)do table.insert(labels,UICopy.get(stamp.key))end
		assert(table.concat(labels,",")=="Hatch,Play,Nest,Stamp")
		assert(#Card.due(course.buzz,-1,1)==6 and #Card.due(course.cues,-1,1)==6)
		-- the four fit the card: outer labels inside its width
		local half=(#course.stamps-1)/2*course.gap+36
		assert(half<=Card.Size.w/2,"the outer labels stay on the glass")
	end)

	-- Beta (61) row 3 (Spencer: "after i did the stamp (which it didnt even say why i was doing it and what it was) it
	-- was pointing past the bottom of the screen with a big rect highlight that eventually disappeared, after the stamp is
	-- gotten and the animation finishes it should automatically close and the complete thing should show until the
	-- player clicks things to do").
	test("beta 61 row 3: the words say what a stamp is and why, and only true things (every stamp pays, the 7th the most)",function()
		local Stamp=require(Shared.StampCard)
		assert(UICopy.get("teach.stampQuests")=="Stamps! Get one every day you visit.","what: at the Quests step")
		assert(UICopy.get("teach.stampDaily")=="Fill the card for a big ★ prize!","why: on the card after the stamp")
		local biggest=0;for i=1,Stamp.Length-1 do assert(Stamp.Rewards[i]>0);biggest=math.max(biggest,Stamp.Rewards[i])end
		assert(Stamp.Rewards[Stamp.Length]>biggest,"the card's last stamp is the big prize")
		-- StampCardView.PopSeconds (1.2) plus its .2 fade (the view is not bundled offline)
		assert(Lessons.StampSeen>=1.2+.5,"the ring outlasts the stamp's boing and its +N pop")
	end)

	test("beta 61 row 3: a pointer only on a target really on screen (a phone list's fold, the screen's edge)",function()
		local list={x=20,y=64,w=300,h=200}
		assert(Wiring.inside({x=40,y=100,w=120,h=44},list),"in the window")
		assert(not Wiring.inside({x=40,y=290,w=120,h=44},list),"the Stamp button below the fold: not shown")
		assert(not Wiring.inside({x=40,y=250,w=120,h=44},list),"mostly clipped (its centre past the edge): not shown")
		assert(Wiring.inside({x=18,y=62,w=120,h=44},list),"a lip or shadow a few px past the edge still counts")
		assert(not Wiring.inside({x=40,y=100,w=0,h=44},list)and not Wiring.inside(nil,list),"nothing to point at")
	end)

	test("beta 61 row 3: the stamp lands, its ring waits out the animation, the book is saved, the log and menu close once",function()
		local r=rig(ready())
		r.targets.stamp={node="StampButton",words="stampTap"};r.run(.5)
		r.state=ready();r.state.stamps=1
		r.targets.stamp={node="StampCard",words="stampDaily"}
		r.run(Lessons.StampSeen-.5);assert(r.closed==nil and r.at=="StampCard","the stamp's animation: nothing closes yet")
		r.run(1);assert(r.count("stampBook")==1 and r.closed==1,"saved, then the quest log and the menu close by themselves")
		r.run(5);assert(r.closed==1,"once")
		assert(Lessons.allSet(r.lessons:read())=="card","Tutorial complete! next, in the garden")
		-- the quest log closed by the player first: saved at once, nothing closed for them
		local q=rig(ready());q.targets.stamp={node="StampButton",words="stampTap"};q.run(.5)
		q.state=ready();q.state.stamps=1;q.targets.stamp=nil;q.run(.5)
		assert(q.count("stampBook")==1 and q.closed==nil)
		-- the wiring's close: every menu, never back to the hub
		local calls={}
		local ui={questFromHub=true,closeAllMenus=function(reason)table.insert(calls,reason);return true end}
		local w=setmetatable({d={clientUI=ui}},Wiring)
		assert(w:stampDone()and ui.questFromHub==nil and calls[1]=="tutorial")
	end)

	test("beta 61 row 3: Tutorial complete! stays until its button (no life, no tap-away, no B/Esc); the button after its settle",function()
		assert(Card.stays(true)and not Card.stays(false)and not Card.stays(nil))
		local settled=Card.settled(nil)+Card.SettleGap
		-- the course's card: taps and B/Esc never close it; its button (A / Enter on a pad or keyboard) after the settle
		for _,t in ipairs({0,1,settled+.01,60,600})do
			assert(Card.input("tap",t,true)==nil and Card.input("back",t,true)==nil,"stays at "..t)
		end
		assert(Card.input("button",settled-.05,true)==nil,"the 1 s gate stays")
		assert(Card.input("button",settled+.01,true)=="press","Things to do")
		-- a late gift pushes the button back, as before
		assert(Card.input("button",4.5,true,4,5,false)==nil and Card.input("button",4+.92+1.01,true,4,5,false)=="press")
		-- the old card: a tap or B/Esc closes it once settled; its 5 s life as before
		assert(Card.input("tap",settled+.01,false)=="close"and Card.input("back",settled+.01,false)=="close")
		assert(Card.input("tap",settled-.05,false)==nil)
	end)

	-- Beta (61) row 2: the Paint gift is retired, so in the old order with no first gift coming (rack off, or an Outfit
	-- gift that can never be given) the deck lesson follows the tuck instead of waiting for a gift forever.
	test("beta 61 row 2: the old order's deck lesson, with no first gift coming, follows the tuck",function()
		local none=snap({coachMask=hi,nest=tuckedNest,gifts={owed=true,granted={}}})
		local f=lessonFacts(none,false)
		assert(f.firstNone and Lessons.ready("deck",f,{}),"no gift coming, tucked: the deck")
		assert(not Lessons.ready("deck",lessonFacts(snap({coachMask=hi,nest=untucked,gifts={owed=true,granted={}}}),false),{}),"before the tuck: wait")
		local offered=snap({coachMask=hi,nest=tuckedNest,gifts={owed=true,granted={},outfit="beanie"}})
		assert(not lessonFacts(offered,false).firstNone and not Lessons.ready("deck",lessonFacts(offered,false),{}),"an Outfit gift to come: it waits")
		local stale=snap({coachMask=hi,nest=tuckedNest,gifts={owed=true,granted={},ready="paint"}})
		assert(lessonFacts(stale,false).firstNone,"a stale ready Paint is no gift (retired)")
		local given=snap({coachMask=hi,nest=tuckedNest,gifts={owed=true,granted={outfit=true}}})
		assert(Lessons.ready("deck",lessonFacts(given,false),{}),"the Outfit gift seen: as before")
	end)

	return {passed=#cases,cases=cases}
end
