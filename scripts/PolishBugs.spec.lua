-- ROADMAP "Polish and open bugs" (artifacts/handoff-2026-12/ROADMAP.md), the pure halves:
--   StatFocus    a level-up ticket tapped while the stats panel is open switches it to that stat; during the pet's eat
--                (the usual case: its own feed levelled it) the switch waits for the eat to end, once, and a closed
--                panel forgets it (StatsPanel:focusStat used to answer "done" and do nothing)
--   NoticeCards  leads: a Stars line's card leads on only where its button can go (its own run, or canGo); mid-round or in
--                the quest log the card had no button, so NotificationRail.tappable now draws no chevron there
--   ConfirmArm   a gamepad ask ignores its yes until the A that opened it is up (plus a grace for that release's
--                Activated) and its arm time has passed; keyboard, mouse and touch asks are never held
-- Offline: DASH_SPECS="PolishBugs" python scripts/run_dash_server_specs.py
-- Usage (Client): require(PlayerScripts.Client.ZZSpecs.PolishBugs)(PlayerScripts.Client)
return function(client)
	local Focus=require(client.StatFocus)
	local Notices=require(client.NoticeCards)
	local Arm=require(client.ConfirmArm)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function recorder()
		local calls={}
		return calls,function(stat,petId,rowId)table.insert(calls,{stat=stat,petId=petId,rowId=rowId})end
	end

	local ok,problem=pcall(function()
		-- ── StatFocus ────────────────────────────────────────────────────────────────────────────────────────────────
		test("StatFocus: a closed panel refuses (the host opens it), an open one switches at once",function()
			local calls,apply=recorder()
			assert(Focus.request({visible=false},"power","bear",nil,apply)==false and #calls==0)
			assert(Focus.request(nil,"power","bear",nil,apply)==false and #calls==0)
			local panel={visible=true,feeding=false}
			assert(Focus.request(panel,"jump","bear","jump15",apply)==true)
			assert(#calls==1 and calls[1].stat=="jump"and calls[1].petId=="bear"and calls[1].rowId=="jump15")
			assert(panel.pendingFocus==nil)
		end)
		test("StatFocus: a tap while the pet eats waits (the latest wins) and switches once the eat ends",function()
			local calls,apply=recorder()
			local panel={visible=true,feeding=true}
			assert(Focus.request(panel,"power","bear",nil,apply)==true,"the tap is answered (the ticket goes)")
			assert(Focus.request(panel,"energy","bear","energy12",apply)==true)
			assert(#calls==0,"nothing switches mid-eat")
			assert(Focus.settle(panel,apply)==false and #calls==0,"still eating: still waiting")
			panel.feeding=false
			assert(Focus.settle(panel,apply)==true)
			assert(#calls==1 and calls[1].stat=="energy"and calls[1].rowId=="energy12")
			assert(Focus.settle(panel,apply)==false and #calls==1,"once only")
		end)
		test("StatFocus: a panel closed during the eat forgets the switch; a settle with nothing waiting does nothing",function()
			local calls,apply=recorder()
			local panel={visible=true,feeding=true}
			Focus.request(panel,"speed","bear",nil,apply)
			panel.visible=false;panel.feeding=false
			assert(Focus.settle(panel,apply)==false and #calls==0 and panel.pendingFocus==nil)
			assert(Focus.settle({visible=true,feeding=false},apply)==false and #calls==0)
			assert(Focus.settle(nil,apply)==false)
		end)

		-- ── NoticeCards.leads ────────────────────────────────────────────────────────────────────────────────────────
		test("NoticeCards.leads: the Stars cards lead on only where their button can go",function()
			local asked={}
			local garden=function(target)table.insert(asked,target);return true end
			local away=function()return false end
			for _,id in ipairs({"questReady","questClaimed","firstStars"})do
				local detail=Notices.detail(id,{quest="Merge 10",reward=3})
				assert(Notices.leads(detail,garden)==true,id.." in the garden")
				assert(Notices.leads(detail,away)==false,id.." mid-round or in the quest log: no chevron")
				assert(Notices.leads(detail,nil)==false,id.." with no route at all")
			end
			assert(asked[1]=="quests"and asked[2]=="hatch"and asked[3]=="hatch","each card's own target is asked")
		end)
		test("NoticeCards.leads: a card with its own run leads on anywhere; no card or no button leads nowhere",function()
			local away=function()return false end
			assert(Notices.leads(Notices.detail("firstSpend",nil,function()end),away)==true)
			assert(Notices.leads(Notices.detail("welcome"),function()return true end)==false,"welcome has no button")
			assert(Notices.leads(nil,function()return true end)==false)
			assert(Notices.leads({id="nope"},function()return true end)==false)
		end)

		-- ── ConfirmArm ───────────────────────────────────────────────────────────────────────────────────────────────
		test("ConfirmArm: keyboard, mouse and touch asks are never held",function()
			local arm=Arm.new(100,false,false)
			assert(arm==nil and Arm.ready(arm,100,false)==true)
			assert(Arm.new(100,nil,true)==nil,"only a gamepad ask arms")
		end)
		test("ConfirmArm: the A that opened a gamepad ask never presses Yes (held, its release, or its Activated)",function()
			local arm=Arm.new(100,true,true)
			assert(Arm.ready(arm,100,true)==false,"the opening A, still down")
			assert(Arm.ready(arm,100.5,true)==false,"still down long after the arm time")
			Arm.release(arm,100.6)
			assert(Arm.ready(arm,100.6,false)==false,"that release's Activated on Yes")
			assert(Arm.ready(arm,100.6+Arm.ReleaseGrace*.5,false)==false)
			assert(Arm.ready(arm,100.6+Arm.ReleaseGrace+.01,true)==true,"a new press after the grace counts")
			Arm.release(arm,200);assert(arm.releasedAt==100.6,"one release recorded")
		end)
		test("ConfirmArm: a release never seen (Activated before InputEnded) is recorded at the first yes with A up",function()
			local arm=Arm.new(10,true,true)
			assert(Arm.ready(arm,10.4,false)==false and arm.releasedAt==10.4,"shut, release noted")
			assert(Arm.ready(arm,10.45,false)==false,"inside the grace")
			assert(Arm.ready(arm,10.4+Arm.ReleaseGrace+.01,true)==true)
		end)
		test("ConfirmArm: a gamepad ask without A down waits the arm time only",function()
			local arm=Arm.new(50,true,false)
			assert(Arm.ready(arm,50,true)==false and Arm.ready(arm,50+Arm.Seconds*.5,true)==false)
			assert(Arm.ready(arm,50+Arm.Seconds,true)==true)
			assert(Arm.Seconds>0 and Arm.Seconds<=.35 and Arm.ReleaseGrace>0 and Arm.ReleaseGrace<=.2,"short: a real press is never lost")
		end)
	end)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
