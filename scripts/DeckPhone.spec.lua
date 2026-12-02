-- Deck v2 phone readability (Fable PHONE-READABILITY, Spencer 2026-12-03 "make sure everything is readable on mobile")
-- and the tier ladder (TierLadder; PHONE-READABILITY E/F): the ladder's state over a round (I and II lit from the start,
-- the biggest ball made, V balls on the board, the jackpot), the "make another" call, the phone pip size; the phone
-- action stack's 12 pt floor; the payout plan without the eyebrow and with the stats paired. Pure. Offline:
-- scripts/run_dash_server_specs.py.
return function(client)
	local Ladder=require(client.TierLadder)
	local Layout=require(client.DeckResultsLayout)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	test("the ladder: I and II from the start, the biggest ball made, one V calls, the jackpot ends the call",function()
		local s=Ladder.fresh()
		assert(s.max==2 and s.v==0 and not s.jackpot)
		s=Ladder.step(s,3,false);assert(s.max==3)
		s=Ladder.step(s,2,false);assert(s.max==3,"a smaller merge never lowers it")
		assert(not Ladder.calling(s,true))
		s=Ladder.step(s,5,false);assert(s.max==5 and s.v==1)
		assert(Ladder.calling(s,true),"one V on the board calls on Medium")
		assert(not Ladder.calling(s,false),"Easy has no burst pip, so no call")
		s=Ladder.step(s,5,false);assert(s.v==2 and not Ladder.calling(s,true),"two Vs on the board: no call")
		s=Ladder.step(s,5,true);assert(s.jackpot and s.v==0 and s.max==5 and not Ladder.calling(s,true),"the jackpot")
		s=Ladder.step(s,5,false);assert(s.v==1 and not Ladder.calling(s,true),"after the jackpot the call stays off")
		local bad=Ladder.step(nil,99,false);assert(bad.max==5 and bad.v==1,"a tier over V is V")
	end)

	test("phone pips: floor((inner - 15) / 6), 12 to 16, nil under 12",function()
		assert(Ladder.pipSize(88,6)==12)
		assert(Ladder.pipSize(100,6)==14)
		assert(Ladder.pipSize(400,6)==16)
		assert(Ladder.pipSize(80,6)==nil)
		assert(Ladder.pipSize(80,5)==13)
	end)

	test("the phone action stack: 6 of padding, a 6 gap and never under 12; desktop as before",function()
		local function measure(text,size)return #text*size*.55 end
		local labels={"Hatch","Leave"}
		local phone=Layout.actions(108,labels,measure,{pad=6,gap=6,sizes={13,12}})
		assert(phone.textSize>=12)
		local tiny=Layout.actions(60,labels,measure,{pad=6,gap=6,sizes={13,12}})
		assert(not tiny.paired and tiny.textSize==13,"too narrow: two full rows at the phone size, never 11")
		local desk=Layout.actions(108,labels,measure)
		assert(desk.textSize==Layout.TextSize or desk.textSize==Layout.SmallText)
	end)

	test("the phone payout plan: no eyebrow room, the stats always two to a line",function()
		local plan=Layout.payoutPlan(108,225,2,2,{title=8,paired=true,heights={22,22}})
		assert(plan.perLine==2 and plan.mode=="paired")
		local before=Layout.payoutPlan(108,225,2,2,{heights={22,22}})
		assert(plan.height<before.height or before.perLine==1,"the culled eyebrow gives its 20 back")
		local h=Layout.payoutPlan(108,225,2,0,{title=8,paired=true})
		assert(h.height==8+2*h.row+h.total,"title 8, two rows, the total")
	end)

	test("the Stars reveal (Fable STARS-REVEAL, 2026-12-03): at most 9 small Stars, the last landing shows the amount, the same pile every time, junk draws nothing",function()
		local Item=require(client.HatchDisplayItem)
		assert(Item.starsCount(15)==9 and Item.starsCount(1)==1 and Item.starsCount(4)==4)
		assert(Item.starsCount(0)==0 and Item.starsCount(-3)==0 and Item.starsCount(2.5)==0 and Item.starsCount("9")==0)
		assert(Item.starsShown(15,9)==15 and Item.starsShown(1,1)==1 and Item.starsShown(15,0)==0)
		assert(Item.starsShown(15,4)==6,"a share as each lands")
		local a,b=Item.starsLayout(15),Item.starsLayout(15)
		assert(#a==9)
		for i=1,9 do
			assert(a[i].x==b[i].x and a[i].y==b[i].y and a[i].roll==b[i].roll,"same layout for the same amount")
			assert(a[i].x>=.26 and a[i].x<=.74 and a[i].y>=.71 and a[i].y<=.81,"on the grass")
			assert(math.abs(a[i].roll)<=20 and math.abs(a[i].yaw)<=25)
		end
		assert(a[9].at>a[1].at,"front row lands last")
		assert(#Item.starsLayout(0)==0)
	end)

	return {passed=#cases,cases=cases}
end
