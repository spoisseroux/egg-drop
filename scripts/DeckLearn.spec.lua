-- Deck v2 learn moments (Fable DECK-V2-LEARN, artifacts/qa-2026-12-03-beta77; DeckLearn.lua, FeatureFlags.DeckLearn):
-- when each of the four one-time moments shows and when it stops. The Stars explainer and the JACKPOT teach are once
-- ever (coach bits starsLearn 29 and jackpotLearn 30, ungated, so veterans get them too); Easy's aim moments ride a save's
-- first three aim rounds (stats.rounds 5 to 7 at the start); the Daily's sticker and line last until a Daily is finished.
-- One learn note a results card: stars, then daily, then aim. Pure. Offline: scripts/run_dash_server_specs.py.
return function(client)
	local Learn=require(client.DeckLearn)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Coach=require(Shared.CoachMarks)
	local UICopy=require(Shared.UICopy)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	test("the switch: DeckLearn on in this build; off means no moment at all",function()
		assert(Learn.on()==true,"FeatureFlags.DeckLearn")
		assert(Learn.on({DeckLearn=true})and not Learn.on({DeckLearn=false})and not Learn.on({}))
		local off={on=false,mask=0,rated=true,daily=true,roundsNow=5,roundsStart=4,variant="aimEasy",outcome="missed",
			goals={{zone={kind="center"}}},stage=0}
		assert(Learn.resultsPick(off)==nil and not Learn.starsWanted(off)and not Learn.dailyOpen(off)and not Learn.aimMiss(off))
		assert(not Learn.aimCard(false,5,"aimEasy")and not Learn.aimCallout(false,5,"aimEasy",0,nil,1))
		assert(not Learn.dailySticker(false,true,false)and not Learn.dailyLine(false,true,false,false))
		assert(not Learn.jackpotWanted({on=false,mask=0,heat="medium"}))
	end)

	test("the coach bits: starsLearn 29 and jackpotLearn 30, appended, ungated, accepted and kept",function()
		assert(Coach.Bits.starsLearn==29 and Coach.Bits.jackpotLearn==30 and Coach.Bits.menuSeen==28)
		assert(Coach.Order[30]=="starsLearn"and Coach.Order[31]=="jackpotLearn"and #Coach.Order==31)
		for _,id in ipairs({"starsLearn","jackpotLearn"})do
			assert(Coach.validId(id)and Coach.allows(id),id.." is a valid, ungated id (the server's coachMark stores it)")
			assert(Coach.bit(id)<=Coach.Max and Coach.sanitize(Coach.with(0,id))==Coach.with(0,id))
		end
		local all=Coach.with(Coach.with(0,"starsLearn"),"jackpotLearn")
		assert(all==2^29+2^30 and Coach.valid({coachMask=all})and Coach.has(all,"starsLearn")and Coach.has(all,"jackpotLearn"))
		assert(Coach.merge(Coach.Max,0)==Coach.Max,"the full mask is still a valid save")
	end)

	test("1 the Stars explainer: a rated win, not a Daily round, once ever; the beats run 0.6 s after the count",function()
		local ctx={on=true,mask=0,rated=true,pending=false,dailyRound=false}
		assert(Learn.starsWanted(ctx))
		assert(not Learn.starsWanted({on=true,mask=0,rated=false}),"a loss or an unrated round: no stars to walk")
		assert(not Learn.starsWanted({on=true,mask=0,rated=true,pending=true}),"waits for the save")
		assert(not Learn.starsWanted({on=true,mask=0,rated=true,dailyRound=true}),"a Daily round's foot holds Today's board: the next win")
		assert(not Learn.starsWanted({on=true,mask=Coach.with(0,"starsLearn"),rated=true}),"the bit: never again")
		assert(Learn.starsWanted({on=true,mask=Coach.Max-2^29,rated=true}),"every other bit set: still due")
		-- beats
		assert(Learn.starsBeat(nil)==0 and Learn.starsBeat(0)==0 and Learn.starsBeat(.59)==0)
		assert(Learn.starsBeat(.6)==1 and Learn.starsBeat(1.88)==1 and Learn.starsBeat(1.92)==2 and Learn.starsBeat(3.22)==3)
		assert(Learn.starsBeat(4.52)==4 and Learn.starsBeat(60)==4,"beat 4 stays until the card closes")
		assert(Learn.starsKey(0)==nil and Learn.starsKey(1)=="deck.learn.stars.goals"and Learn.starsKey(2)=="deck.learn.stars.tidy")
		assert(Learn.starsKey(3,"medium")=="deck.learn.stars.sharp"and Learn.starsKey(3,"hard")=="deck.learn.stars.sharpHard")
		assert(Learn.starsKey(4,"easy")=="deck.learn.stars.all")
		assert(Learn.topPay({medium={6,10},hard={12,20}},"medium")==10 and Learn.topPay({hard={12,20}},"hard")==20)
		assert(Learn.topPay(nil,"medium")==nil and Learn.topPay({medium="x"},"medium")==nil)
		assert(UICopy.get("deck.learn.stars.all",{amount=10})=="All 3 pay 10 ★")
	end)

	test("2 Easy's aim goals: aim rounds 1 to 3 are stats.rounds 5, 6, 7; the card line on the first only; the callout once a round",function()
		assert(Learn.aimRound(4,"aimEasy")==nil and Learn.aimRound(5,"aimEasy")==1 and Learn.aimRound(7,"aimEasy")==3)
		assert(Learn.aimRound(8,"aimEasy")==nil,"round 4 on: nothing")
		assert(Learn.aimRound(5,"aim")==nil and Learn.aimRound(5,nil)==nil,"Medium's aim goals or plain Easy: not this moment")
		assert(Learn.aimRound(nil,"aimEasy")==nil,"unknown rounds: nothing")
		assert(Learn.aimCard(true,5,"aimEasy")and not Learn.aimCard(true,6,"aimEasy")and not Learn.aimCard(true,7,"aimEasy"))
		assert(Learn.aimCallout(true,5,"aimEasy",0,nil,11)and Learn.aimCallout(true,7,"aimEasy",0,10,11))
		assert(not Learn.aimCallout(true,6,"aimEasy",0,11,11),"once a round")
		assert(not Learn.aimCallout(true,6,"aimEasy",1,nil,11),"the first drop is past: no callout")
		assert(not Learn.aimCallout(true,8,"aimEasy",0,nil,11))
		-- the miss note
		local goals={{zone={kind="center"}},{zone={kind="left"}}}
		local miss={on=true,pending=false,outcome="missed",roundsStart=6,variant="aimEasy",goals=goals,stage=0}
		assert(Learn.aimMiss(miss))
		assert(Learn.aimMiss({on=true,outcome="overflow",roundsStart=7,variant="aimEasy",goals=goals,stage=1}),"stopped on the left goal")
		assert(not Learn.aimMiss({on=true,outcome="clear",roundsStart=6,variant="aimEasy",goals=goals,stage=2}),"a win: no note")
		assert(not Learn.aimMiss({on=true,outcome="missed",roundsStart=8,variant="aimEasy",goals=goals,stage=0}),"the fourth aim round: nothing")
		assert(not Learn.aimMiss({on=true,outcome="missed",roundsStart=6,variant="aimEasy",goals={{zone={kind="any"}}},stage=0}),"an unplaced goal missed")
		assert(not Learn.aimMiss({on=true,pending=true,outcome="missed",roundsStart=6,variant="aimEasy",goals=goals,stage=0}))
		assert(Learn.missedPlaced(goals,0)and Learn.missedPlaced(goals,1)and not Learn.missedPlaced(goals,2)and not Learn.missedPlaced(nil,0))
	end)

	test("3 the Daily opens: round 5's card once; the sticker and the line until a Daily is finished",function()
		local base={on=true,daily=true,pending=false,roundsNow=5,roundsStart=4}
		assert(Learn.dailyOpen(base))
		assert(Learn.dailyOpen({on=true,daily=true,roundsNow=5}),"start unknown: the saved count decides")
		assert(not Learn.dailyOpen({on=true,daily=true,roundsNow=6,roundsStart=5}),"round 6's card: no")
		assert(not Learn.dailyOpen({on=true,daily=true,roundsNow=5,roundsStart=5}),"a card that did not add the 5th round")
		assert(not Learn.dailyOpen({on=true,daily=true,pending=true,roundsNow=5,roundsStart=4}),"waits for the save")
		assert(not Learn.dailyOpen({on=true,daily=false,roundsNow=5,roundsStart=4}),"no Daily in this build: no note")
		assert(Learn.DailyAt==require(Shared.DeckDaily).UnlockRounds and Learn.AimFrom==require(Shared.FieldObjectives).EasyAimAfter)
		-- the picker
		assert(Learn.dailySticker(true,true,false))
		assert(not Learn.dailySticker(true,false,false),"still locked")
		assert(not Learn.dailySticker(true,true,true),"a Daily finished: gone for good")
		assert(not Learn.dailySticker(true,true,nil),"unknown (an older server): no sticker")
		assert(Learn.dailyLine(true,true,false,false)and not Learn.dailyLine(true,true,false,true),"another heat tapped: the goal preview")
		assert(not Learn.dailyLine(true,true,true,false))
		assert(Learn.Sticker.text>=13,"the phone floor")
	end)

	test("4 JACKPOT: Medium, Hard, the Daily; never Easy or Welcome; once ever; three beats, the last one big",function()
		local ctx={on=true,mask=0,heat="medium",welcome=false}
		assert(Learn.jackpotWanted(ctx)and Learn.jackpotWanted({on=true,mask=0,heat="hard"}))
		assert(not Learn.jackpotWanted({on=true,mask=0,heat="easy"}),"never spent on Easy")
		assert(not Learn.jackpotWanted({on=true,mask=0,heat="medium",welcome=true}),"never the Welcome round")
		assert(not Learn.jackpotWanted({on=true,mask=Coach.with(0,"jackpotLearn"),heat="medium"}),"the bit: Big one! alone")
		assert(not Learn.jackpotWanted({on=true,mask=0,heat="medium",seen=true}),"taught this session (the bit in flight)")
		local B=Learn.JackpotBeats
		assert(#B==3 and B[1].key=="deck.tension.bigOne"and B[2].key=="deck.tension.another"and B[3].key=="deck.learn.jackpot.two")
		assert(B[1].hold==.9 and B[2].hold==1.1 and B[3].hold==1.4 and B[3].big==true and not B[1].big and not B[2].big)
		assert(B[1].cue=="deck_big_one"and B[2].cue=="deck_tidy_relight"and B[3].cue=="deck_tidy_relight"and B[3].pitch>B[2].pitch)
		for _,b in ipairs(B)do assert(b.cue~="deck_jackpot","never the prize's cue")end
		assert(Learn.jackpotAt(1)==0 and math.abs(Learn.jackpotAt(2)-.9)<1e-9 and math.abs(Learn.jackpotAt(3)-2)<1e-9)
		assert(math.abs(Learn.jackpotLength()-3.4)<1e-9)
	end)

	test("one learn note a results card: stars, then daily, then aim; the loser waits",function()
		local both={on=true,mask=0,rated=true,daily=true,roundsNow=5,roundsStart=4}
		assert(Learn.resultsPick(both)=="stars","round 5's first rated win: the stars first")
		both.mask=Coach.with(0,"starsLearn")
		assert(Learn.resultsPick(both)=="daily","stars learned: the Daily note")
		local miss={on=true,mask=0,daily=true,roundsNow=7,roundsStart=6,variant="aimEasy",outcome="missed",goals={{zone={kind="right"}}},stage=0}
		assert(Learn.resultsPick(miss)=="aim")
		assert(Learn.resultsPick({on=true,mask=Coach.Max,rated=true,roundsNow=9,roundsStart=8,outcome="clear"})==nil,"a veteran's card: nothing")
	end)

	test("the copy: every deck.learn key exists and fits the spec's lengths",function()
		local max={["deck.learn.stars.goals"]=18,["deck.learn.stars.tidy"]=18,["deck.learn.stars.sharp"]=18,["deck.learn.stars.sharpHard"]=18,
			["deck.learn.stars.all"]=18,["deck.learn.aim.card"]=26,["deck.learn.aim.go"]=16,["deck.learn.aim.miss"]=38,
			["deck.learn.daily.open"]=24,["deck.learn.daily.sticker"]=5,["deck.learn.daily.line"]=56,["deck.learn.jackpot.two"]=14}
		for key,n in pairs(max)do
			assert(UICopy.has(key),key)
			local text=UICopy.get(key,{amount=10})
			assert(utf8.len(text)<=n,key.." is "..utf8.len(text).." long, max "..n)
		end
		assert(string.find(UICopy.get("deck.learn.stars.goals"),UICopy.get("deck.stars.goals"),1,true)==1,"the star's own name leads its line")
		assert(string.find(UICopy.get("deck.learn.stars.tidy"),UICopy.get("deck.stars.tidy"),1,true)==1)
		assert(string.find(UICopy.get("deck.learn.stars.sharp"),UICopy.get("deck.stars.sharp"),1,true)==1)
		assert(UICopy.has("deck.tension.bigOne")and UICopy.has("deck.tension.another"))
	end)

	return {passed=#cases,cases=cases}
end
