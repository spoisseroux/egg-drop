-- The retention Comeback slice (artifacts/handoff-2026-12/PLAN-RETENTION.md Comeback row; Fable's brief
-- FABLE-BRIEFS-RETENTION 1), the client:
--   ComeBack.pick  the order (pal > napping egg > tomorrow's milestone > growth > a milestone 2-3 days ahead > away
--                  finds > the stamp line) and the skip rules (no snapshot; days rows need today's tick; G2's
--                  public.grow and slice 9's public.away skip when missing; a paused or ready egg; a gift the server
--                  does not promise); the rail line's data (heart, 7 s, the taps); the switch reads comeback and days
--   CoachCards     the slot: with the switch on, one pick once a session, ComeBackShown, the goodbye with the same words;
--                  off, the method is never reached (today's two lines)
--   DaysClient     the HUD chip's words (wide, under 600 px), yesterday's number until the pop counts, shown only on,
--                  graduated and free; the card's line is the pick; day 14 on the model, the card bar and the gift line
--   RackShop       the Outfit Egg in the days bank (banked count, the free request)
-- Offline: DASH_SPECS="Comeback" python scripts/run_dash_server_specs.py
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local UICopy=require(Shared.UICopy)
	local Nest=require(Shared.Nest)
	local Teach=require(Shared.TeachMarks)
	local ComeBack=require(client.ComeBack)
	local Chips=require(client.TomorrowChips)
	local Cards=require(client.CoachCards)
	local Coach=require(Shared.CoachMarks)
	local Days=require(client.DaysClient)
	local RackShop=require(client.RackShop)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local NOW=1795410000
	local R=ComeBack.Rows
	local function snap(extra)
		local s={stamps=3,dailyAvailable=false}
		for k,v in pairs(extra or {})do s[k]=v end
		return s
	end
	local function days(n,nextDay,kind,today)
		return {n=n,today=today~=false,ticked=false,next=if nextDay then {day=nextDay,kind=kind}else nil,eggs={toy=0,paint=0},paid={}}
	end
	local palNest={at=NOW,readyAt=NOW+3*3600,n=0,egg=1,tucked=true,pet="pip",gift={kind="pet",stars=10}}
	local hatNest={at=NOW,readyAt=NOW+5*3600,n=1,egg=2,tucked=true,pet="pip",gift={kind="hat",stars=10}}

	local ok,problem=pcall(function()
		test("pick: no snapshot, no line; row 7 (the stamp line) when nothing else is waiting",function()
			assert(ComeBack.pick(nil,NOW)==nil and ComeBack.pick("x",NOW)==nil)
			local p=ComeBack.pick(snap(),NOW)
			assert(p.row==R.stamp and p.text==Chips.rail(snap())and p.open=="quests")
		end)
		test("pick: the order, first match wins (1 pal, 2 egg, 3 tomorrow, 4 grow, 5 soon, 7 stamp)",function()
			local grow={pets={pip={day=6,stage=2,next=7}}}
			local full=snap({nest=palNest,days=days(6,7,"paint"),grow=grow})
			local p1=ComeBack.pick(full,NOW,{petId="pip",petName="Pip"})
			assert(p1.row==R.pal and p1.text==Chips.palRail(full,NOW)and p1.open=="nest")
			full.nest=hatNest
			local p2=ComeBack.pick(full,NOW,{petId="pip",petName="Pip"})
			assert(p2.row==R.egg and p2.text==UICopy.get("comeBack.egg",{hours=5}))
			full.nest=nil
			local p3=ComeBack.pick(full,NOW,{petId="pip",petName="Pip"})
			assert(p3.row==R.milestoneTomorrow and p3.open=="days"
				and p3.text==UICopy.get("comeBack.milestoneTomorrow",{day=7,gift=UICopy.get("days.gift.paint")}))
			full.days=days(6,14,"outfit")
			local p4=ComeBack.pick(full,NOW,{petId="pip",petName="Pip"})
			assert(p4.row==R.grow and p4.text==UICopy.get("comeBack.grow",{pet="Pip"})and p4.open=="days")
			full.grow=nil
			full.days=days(11,14,"outfit")
			local p5=ComeBack.pick(full,NOW,{petId="pip"})
			assert(p5.row==R.milestoneSoon and p5.text==UICopy.get("comeBack.milestoneSoon",{day=14,count=3,gift=UICopy.get("days.gift.outfit")}))
			full.days=days(10,14,"outfit")
			assert(ComeBack.pick(full,NOW).row==R.stamp,"4 days ahead: not soon")
		end)
		test("pick: the napping egg uses its real clock (minutes under an hour), never when paused, ready or the pal's",function()
			local p=ComeBack.pick(snap({nest={at=NOW,readyAt=NOW+600,n=1,tucked=true,gift={kind="stars",stars=10}}}),NOW)
			assert(p.row==R.egg and p.text==UICopy.get("comeBack.eggMinutes",{minutes=10}))
			assert(not string.find(string.lower(p.text),"tomorrow",1,true),"nest lines never say tomorrow")
			assert(ComeBack.pick(snap({nest={at=NOW,readyAt=NOW+600,n=1,paused=true,gift={kind="stars"}}}),NOW).row==R.stamp,"paused")
			assert(ComeBack.pick(snap({nest={at=NOW,readyAt=NOW,ready=true,n=1,gift={kind="stars"}}}),NOW).row==R.stamp,"ready")
			assert(ComeBack.pick(snap({nest=hatNest}),nil).row==R.stamp,"no clock: no line")
			local untucked=snap({nest={at=NOW,readyAt=NOW+Nest.Seconds,n=0,paused=true,tucked=false,gift={kind="pet",stars=10}}})
			assert(ComeBack.pick(untucked,NOW).text==UICopy.get("tomorrow.railPalUntucked"),"row 1 keeps its untucked ask")
		end)
		test("pick: the days rows need today's tick and a gift the server promises; grow and away skip when missing",function()
			assert(ComeBack.pick(snap({days=days(6,7,"paint",false)}),NOW).row==R.stamp,"before today's tick: not tomorrow")
			assert(ComeBack.pick(snap({days=days(6,7,"charm")}),NOW).row==R.milestoneTomorrow,"days.gift.charm exists")
			assert(ComeBack.pick(snap({days=days(6,7,"nope")}),NOW).row==R.stamp,"an unknown gift: never named")
			assert(ComeBack.pick(snap({days=days(16,nil)}),NOW).row==R.stamp,"no next (day 14 off, or all paid): no milestone line")
			local g={pets={pip={day=2,stage=1,next=3}}}
			assert(ComeBack.pick(snap({grow=g,days=days(20,nil)}),NOW,{petId="pip",petName="Pip"}).row==R.grow)
			assert(ComeBack.pick(snap({days=days(20,nil)}),NOW,{petId="pip",petName="Pip"}).row==R.stamp,"no public.grow (G2 off)")
			assert(ComeBack.pick(snap({grow=g,days=days(20,nil)}),NOW,{}).row==R.stamp,"no pet out")
			assert(ComeBack.pick(snap({grow=g,days=days(20,nil)}),NOW,{petId="blip"}).row==R.stamp,"another pet")
			assert(ComeBack.pick(snap({grow={pets={pip={day=5,stage=2,next=7}}},days=days(20,nil)}),NOW,{petId="pip",petName="Pip"}).row==R.stamp)
			assert(ComeBack.pick(snap({grow={pets={pip={day=40,stage=5}}},days=days(40,nil)}),NOW,{petId="pip",petName="Pip"}).row==R.stamp,"Old pal")
			-- slice 9 is not built: public.away and its copy key are both needed
			local away=ComeBack.pick(snap({away={},days=days(20,nil)}),NOW,{petId="pip",petName="Pip"})
			assert(away.row==(if UICopy.has("away.promise")then R.away else R.stamp))
			assert(ComeBack.pick(snap({days=days(20,nil)}),NOW,{petId="pip",petName="Pip"}).row==R.stamp,"no key: skipped")
		end)
		test("pick: never the word streak, a countdown word, or more than one line",function()
			for _,key in ipairs({"comeBack.egg","comeBack.eggMinutes","comeBack.milestoneTomorrow","comeBack.milestoneSoon","comeBack.grow","days.hud"})do
				local text=string.lower(UICopy.get(key))
				assert(UICopy.has(key),key)
				for _,bad in ipairs({"streak","last chance","don't lose","hurry"})do assert(not string.find(text,bad,1,true),key)end
			end
		end)
		test("the rail line: the heart, 7 s; taps open the Days card (3-5), the notice (7), nothing for 1, 2 and 6",function()
			local opened=0
			local open=function()opened+=1;return true end
			local notices={detail=function(id)return{id=id}end}
			local d3=ComeBack.railData({row=3,text="x",open="days"},open,notices)
			assert(d3.icon=="♥"and d3.duration==Chips.RailSeconds and d3.priority==-2 and d3.activate==open and d3.detail==nil)
			local d7=ComeBack.railData({row=7,text="y",open="quests"},open,notices)
			assert(d7.detail.id=="tomorrow"and d7.activate==nil)
			local d1=ComeBack.railData({row=1,text="z",open="nest"},open,notices)
			assert(d1.activate==nil and d1.detail==nil)
			assert(ComeBack.railData(nil)==nil)
		end)
		test("the switch: comeback and days (env); the game's default reads Onboard (off offline)",function()
			assert(ComeBack.on({comeback=true,days=true})and not ComeBack.on({comeback=true,days=false})and not ComeBack.on({days=true}))
			assert(ComeBack.on()==false,"no attribute: off")
		end)

		-- ── CoachCards ────────────────────────────────────────────────────────────────────────────────────────────────
		test("CoachCards: on, the slot shows one pick once a session, ComeBackShown, the same words to the goodbye",function()
			local Rail=require(client.NotificationRail)
			local enqueueWas,goodbyeWas=Rail.enqueue,Days.goodbye
			local queued,events,said={},{},{}
			Rail.enqueue=function(owner,key,data)table.insert(queued,{key=key,data=data});return {cancel=function()end}end
			Days.goodbye=function(text)table.insert(said,text);return true end
			local okC,why=pcall(function()
				local fake=setmetatable({options={now=function()return NOW end,event=function(name)table.insert(events,name)end,comeBack=function()return true end},
					host={},bornAt=0,sawResults=true,tomorrowShown=false,companionId="pip",
					snapshot=snap({days=days(6,7,"paint")})},{__index=Cards})
				assert(fake:comeBackOn())
				local base={mode="Room",canRoam=true,open={},windowActive=true,idleFor=.1,awayFor=0,owned=1,mask=Coach.with(0,"gardenIntro"),seen={},totalWins=0,revealPending=false}
				fake:stepComeBack(base,Coach.GardenSettle,10)
				assert(#queued==1 and queued[1].key=="tomorrow"and queued[1].data.icon=="♥")
				assert(queued[1].data.text==UICopy.get("comeBack.milestoneTomorrow",{day=7,gift=UICopy.get("days.gift.paint")}))
				assert(events[1]=="ComeBackShown"and said[1]==queued[1].data.text and fake.tomorrowShown)
				assert(ComeBack.session.petId=="pip"and ComeBack.session.shown.row==R.milestoneTomorrow)
				fake:stepComeBack(base,Coach.GardenSettle,20)
				assert(#queued==1 and #said==1,"once a session")
				local early=setmetatable({options=fake.options,host={},bornAt=0,sawResults=false,tomorrowShown=false,snapshot=fake.snapshot},{__index=Cards})
				early:stepComeBack(base,Coach.GardenSettle,60)
				assert(#queued==1,"not before results or 240 s")
				local onboarding=setmetatable({options=fake.options,host={},bornAt=0,sawResults=true,tomorrowShown=false,snapshot=fake.snapshot},{__index=Cards})
				onboarding:stepComeBack({mode="Room",canRoam=true,open={},windowActive=true,owned=1,mask=0,seen={},totalWins=0},Coach.GardenSettle,300)
				assert(#queued==1,"never during onboarding")
				local off=setmetatable({options={comeBack=function()return false end}},{__index=Cards})
				assert(not off:comeBackOn())
			end)
			Rail.enqueue,Days.goodbye=enqueueWas,goodbyeWas
			if not okC then error(why,0)end
		end)

		-- ── DaysClient ────────────────────────────────────────────────────────────────────────────────────────────────
		test("Days HUD: the words (wide, under 600 px), yesterday's number until the pop counts, shown only on + graduated + free",function()
			assert(Days.hudText(5,1200)==Days.Heart.." "..UICopy.get("days.hud",{n=5}))
			assert(Days.hudText(5,599)==Days.Heart.." 5"and Days.hudText(5,0)==Days.Heart.." "..UICopy.get("days.hud",{n=5}))
			assert(Days.hudText(0,1200)==nil and Days.hudText(nil,1200)==nil)
			local m=Days.model({days={n=5,today=true,ticked=true}})
			assert(Days.hudNumber(m,{celebrated=false})==4,"the pop is still owed: yesterday's")
			assert(Days.hudNumber(m,{celebrated=true,counting=true})==4,"the pop is playing: yesterday's until it counts")
			assert(Days.hudNumber(m,{celebrated=true})==5)
			assert(Days.hudNumber(Days.model({days={n=1,ticked=true}}),{})==1,"never below 1")
			assert(Days.hudNumber(Days.model({days={n=9,ticked=false}}),{})==9)
			local all={on=true,model=m,graduated=true,free=true}
			assert(Days.hudShown(all))
			for _,k in ipairs({"on","graduated","free"})do local s=table.clone(all);s[k]=false;assert(not Days.hudShown(s),k)end
			local s=table.clone(all);s.model=nil;assert(not Days.hudShown(s),"no public.days")
			assert(Days.graduated({teachMask=Teach.with(0,"done")})and not Days.graduated({teachMask=0})and not Days.graduated(nil))
			assert(Days.Hud.phone==28 and Days.Hud.desktop==32 and Days.Hud.hit==44 and Days.Hud.pop==1.25 and Days.Hud.popSeconds==.35)
		end)
		test("Days card: the pick's line replaces its own; day 14 on the model, the bar and the gift line",function()
			local m=Days.model({days={n=12,ticked=true,next={day=14,kind="outfit"},eggs={outfit=0},paid={outfit14=false}}})
			local card=Days.cardModel(m,"Pip",3,"Tomorrow is Day 14!")
			assert(card.line=="Tomorrow is Day 14!"and card.picked)
			assert(Days.cardModel(m,"Pip",3).line==UICopy.get("days.line",{next=13})and not Days.cardModel(m,"Pip",3).picked)
			assert(card.next.text==UICopy.get("days.next",{day=14,gift=UICopy.get("days.gift.outfit")}))
			assert(math.abs(card.next.progress-5/7)<1e-6,"from day 7 to day 14")
			local paid=Days.model({days={n=14,ticked=true,eggs={outfit=1},paid={toy3=true,paint7=true,outfit14=true}}})
			assert(paid.eggs.outfit==1 and paid.paid.outfit14)
			assert(Days.giftLine(paid)==UICopy.get("days.eggReady",{day=14,gift=UICopy.get("days.gift.outfit")}))
			assert(Days.model({days={n=3}}).paid.outfit14==false and Days.model({days={n=3}}).eggs.outfit==0)
		end)
		test("ComeBack.cardLine: the same pick, with the pet remembered from the rail",function()
			ComeBack.remember("pip")
			local s=snap({grow={pets={pip={day=2,stage=1,next=3}}},days=days(20,nil)})
			local line=ComeBack.cardLine(s,NOW)
			assert(line==ComeBack.pick(s,NOW,{petId="pip"}).text)
		end)

		-- ── RackShop ──────────────────────────────────────────────────────────────────────────────────────────────────
		test("RackShop: the Outfit Egg joins the days bank (banked count, the free request with bank days)",function()
			assert(RackShop.DaysEggs.outfit==true)
			assert(RackShop.daysBanked({days={eggs={outfit=1}}},"outfit")==1 and RackShop.daysBanked({days={eggs={}}},"outfit")==0)
			local rack={day=20000,price=25,mode="random"}
			local view={pet="pip",poolKey="k",items={}}
			local r=RackShop.request(rack,view,"op1",false,"outfit",nil,true,"days")
			assert(r and r.free==true and r.bank=="days"and r.price==0 and r.egg=="outfit"and r.petId=="pip")
		end)
	end)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
