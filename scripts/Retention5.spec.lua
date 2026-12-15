-- Retention slice 5 (artifacts/retention-2026-12-03/SLICE5-PLAN.md R6 and its architect review; Onboard `handoff`): the
-- client halves of the first session's hand-off cuts, fake deps only.
--   the switch: in Features/Attributes/Keys, default on since L1 (SLICE-H-PLAN), the session capture (and its reset)
--   cut 1 Handoff.petCloseDue: 1.6 s after the plate, paid 0.3 s, no hand for 0.5 s; never unpaid, plate-less or not
--      instant
--   cut 2 Handoff.hiWait / calmFor / starsHeld; BearNeeds: "Pet me!" 0.3 s after the hand-off (never during it), 2.5 s on
--      a rejoin's fresh load and after the first show, the switch never read before the reveal; hiPending until the
--      petting screen closes; CoachCards: the held toast told once after the release (or the 6 s cap), gardenDone or not
--   cut 3 CrackRitual `through`: untapped, every stop goes after one auto; a tap first: today's ritual; no option: today's
--   the stork's pace knob is 1 (nothing changes)
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.Retention5)(PlayerScripts.Client).
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Onboard=require(Shared.Onboard)
	local Coach=require(Shared.CoachMarks)
	local Handoff=require(client.OnboardHandoff)
	local Needs=require(client.BearNeeds)
	local Tips=require(client.ThingsTips)
	local Cards=require(client.CoachCards)
	local Ritual=require(client.CrackRitual)
	local V2=require(client.OnboardV2)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b)return math.abs(a-b)<1e-6 end

	local ok,problem=pcall(function()
		-- ── The switch ────────────────────────────────────────────────────────────────────────────────────────────────
		test("switch: handoff appended, its attribute and key, default on since L1 (missing or malformed), the override wins",function()
			assert(Onboard.Features[table.find(Onboard.Features,"comeback")-6]=="handoff","appended last (slices 6 and 7 append nestpal, days, invitedby, invite and dailybeat after it; Comeback appends comeback)")
			assert(Onboard.Attributes.handoff=="Onboard_handoff"and Onboard.Keys.handoff=="onboard_handoff")
			assert(Onboard.Defaults.handoff==true)
			assert(Onboard.resolve(nil,nil,true,"handoff")==true and Onboard.resolve("yes",nil,true,"handoff")==true,"missing or malformed: on (L1)")
			assert(Onboard.resolve(false,nil,true,"handoff")==false,"explicit off: off, as before")
			assert(Onboard.resolve(true,nil,true,"handoff")==true and Onboard.resolve(true,false,true,"handoff")==false)
			assert(Onboard.resolve(nil,true,true,"handoff")==true and Onboard.resolve(true,true,false,"handoff")==false,"the ceiling")
		end)
		test("switch: session() reads it once and keeps the answer until reset()",function()
			assert(Onboard.inject({flags={OnboardingV3=true},studio=true,handoff=true}))
			Handoff.reset()
			assert(Handoff.session()==true)
			Onboard.inject({flags={OnboardingV3=true},studio=true,handoff=false})
			assert(Handoff.session()==true,"a mid-session flip never changes it")
			Handoff.reset();assert(Handoff.session()==false,"a fresh session reads it again")
			Onboard.inject({flags={OnboardingV3=true},studio=true})
			Handoff.reset();assert(Handoff.session()==true,"the default: on since L1")
			Onboard.inject({flags={OnboardingV3=false},studio=true,handoff=true})
			Handoff.reset();assert(Handoff.session()==false,"no ceiling: off")
			Handoff.reset()
		end)

		-- ── Cut 1: the petting screen's close ─────────────────────────────────────────────────────────────────────────
		test("cut 1: petCloseDue: 1.6 s after the plate, paid 0.3 s, no hand 0.5 s; never off, unpaid, plate-less, not instant",function()
			assert(near(Handoff.PetClose,1.6)and near(Handoff.PaidGrace,.3)and near(Handoff.RubGrace,.5))
			local function due(o)
				local s={on=true,instant=true,plateAt=0,paidAt=0,now=1.6}
				for k,v in pairs(o or {})do s[k]=v end
				return Handoff.petCloseDue(s)
			end
			assert(due(),"1.6 s after the plate, paid, untouched")
			assert(not due({now=1.59}),"1.59 s: the plate is still up")
			assert(not due({on=false}),"off")
			assert(not Handoff.petCloseDue(nil)and not Handoff.petCloseDue({}))
			assert(not due({instant=false}),"not an instant visit")
			assert(not due({paidAt=false})and not Handoff.petCloseDue({on=true,instant=true,plateAt=0,now=5}),"unpaid")
			assert(not due({paidAt=1.4}),"paid 0.2 s ago")
			assert(due({paidAt=1.3}),"paid 0.3 s ago")
			assert(not due({plateAt=false}),"no plate shown (FirstHelloBonus off): no cut")
			assert(not due({lastContactAt=1.2}),"a hand on the pet 0.4 s ago")
			assert(due({lastContactAt=1.1}),"0.5 s since the last contact")
			assert(not due({now=5,lastContactAt=4.9}),"still stroking: today's idle rule decides")
		end)

		-- ── Cut 2: "Pet me!" and the toast (pure) ─────────────────────────────────────────────────────────────────────
		test("cut 2: hiWait: off 2.5 (both waits); on with the reveal 0.3; not revealSeen 2.5; after the first show 2.5",function()
			assert(near(Handoff.HiSettle,.3)and Tips.Settle==2.5 and Needs.Return==2.5)
			assert(Handoff.hiWait(false,true,false,Tips.Settle)==Tips.Settle and Handoff.hiWait(false,true,false,Needs.Return)==Needs.Return)
			assert(near(Handoff.hiWait(true,true,false,Tips.Settle),.3)and near(Handoff.hiWait(true,true,nil,Needs.Return),.3))
			assert(Handoff.hiWait(true,false,false,Tips.Settle)==2.5,"a rejoin's fresh load")
			assert(Handoff.hiWait(true,true,true,Needs.Return)==Needs.Return,"after the first show")
			assert(Handoff.calmFor(3,nil)==3 and Handoff.calmFor(3,0)==0 and Handoff.calmFor(3,.2)==.2 and Handoff.calmFor(.1,5)==.1)
		end)
		test("cut 2: starsHeld: only while pending, at most 6 s",function()
			assert(Handoff.StarsHold==6)
			assert(not Handoff.starsHeld(0,1,false)and not Handoff.starsHeld(0,1,nil),"not pending: released")
			assert(Handoff.starsHeld(0,5.9,true)and not Handoff.starsHeld(0,6,true),"the cap")
			assert(not Handoff.starsHeld(nil,1,true),"never wanted")
			assert(Cards.starsHeld==Handoff.starsHeld)
		end)

		-- ── Cut 2: BearNeeds with the game as fakes ───────────────────────────────────────────────────────────────────
		local FRESH={status="Ready",coachMask=0,totalWins=1,nectar=20,stats={rounds=0},petToys={},toyUnlocks={}}
		local function needsRig(o)
			o=o or {}
			local r={state=table.clone(FRESH),mask=0,greeting=false,handing=false,handoff=o.handoff==true,reads=0,
				gate={on=true,mode="Room",canRoam=true,idleFor=5,awayFor=0,roomFor=0,windowActive=true,railEmpty=true,parkPending=0,action="idle",
					revealPending=o.reveal~=false}}
			r.bubble={hops=0}
			function r.bubble:set(icon,visible)self.icon=if visible then icon else nil end
			function r.bubble:hop()self.hops+=1 end
			function r.bubble:step()end
			local deps={bubble=r.bubble,state=function()return r.state end,owned=function()return 1 end,mask=function()return r.mask end,
				mark=function(id)r.mask=Coach.with(r.mask,id)end,finishIntro=function()end,
				follow=function()return false end,needs=function()return true end,returning=function()return false end,
				gate=function()return r.gate end,greeting=function()return r.greeting end,inPark=function()return false end,nest=function()return false end,
				place=function(where)return Vector3.new(#where,0,0),where end,trail=function()return true end,trailActive=function()return false end,
				prompt=function()return false end,sayHi=function()return true end,playDeck=function()return true end,
				quiet=function()end,chirp=function()end,react=function()end,
				guide=function()return true end,words=function(id)return "W:"..id end,far=function()return false end,
				pulseDeck=function()end,allSet=function()end,firstPet=function()end,petShown=function()return true end}
			if o.deps~=false then
				deps.handoff=function()r.reads+=1;return r.handoff end
				deps.handing=function()return r.handing end
			end
			r.needs=Needs.new(deps)
			r.t=0
			-- the garden's free clock (CoachCards' roomSince) runs while nothing blocks
			function r.run(seconds,dt)
				dt=dt or .05
				for _=1,math.max(1,math.floor(seconds/dt+.5))do
					r.t+=dt
					if r.gate.revealPending or r.gate.modal then r.gate.roomFor=0 else r.gate.roomFor+=dt end
					r.needs:step(r.t,dt)
				end
			end
			-- the card's Meet: the reveal clears and the story's hand-off runs `handFor` s
			function r.meet()r.gate.revealPending=false;r.handing=true end
			return r
		end
		test("cut 2: on: no ready or bubble while the hand-off runs; then 'Pet me!' 0.3 s after it",function()
			local r=needsRig({handoff=true})
			r.run(1);assert(not r.needs.ready and r.needs.revealSeen==true,"the card is up")
			r.meet();r.run(1.5)
			assert(not r.needs.ready and r.bubble.icon==nil,"the garden Bear is still hidden under the story's")
			r.handing=false;r.run(.2);assert(r.bubble.icon==nil,"0.2 s after the hand-off")
			r.run(.2);assert(r.needs.ready and r.needs.handoffHi==true and r.bubble.icon=="hand","0.4 s after: Pet me!")
			assert(r.needs:hiPending()==true,"the toast waits while Pet me! is owed")
		end)
		test("cut 2: on, a quick hand-off: 'Pet me!' 0.3 s after the card (was 2.5 s)",function()
			local r=needsRig({handoff=true})
			r.run(.5);r.meet();r.run(.05);r.handing=false
			r.run(.2);assert(r.bubble.icon==nil)
			r.run(.15);assert(r.bubble.icon=="hand","about 0.3 s after the card")
		end)
		test("cut 2: off: today's 2.5 s, whatever the hand-off; hiPending never",function()
			for _,o in ipairs({{handoff=false},{deps=false}})do
				local r=needsRig(o)
				r.run(1);r.meet();r.run(.1);r.handing=false
				r.run(2.3);assert(r.bubble.icon==nil and not r.needs.ready,"2.4 s: not yet")
				r.run(.2);assert(r.needs.ready and r.needs.handoffHi==false)
				r.run(2.6);assert(r.bubble.icon=="hand","the first ready at 2.5 s, then its show")
				assert(r.needs:hiPending()==false)
			end
		end)
		test("cut 2: a rejoin's fresh load (no reveal this session): 2.5 s, the switch never read",function()
			local r=needsRig({handoff=true,reveal=false})
			r.run(2.4);assert(not r.needs.ready)
			r.run(.2);assert(r.needs.ready and r.needs.handoffHi==false and r.reads==0,"never read before a reveal")
		end)
		test("cut 2: after the first show, a long break brings it back after Needs.Return as before",function()
			local r=needsRig({handoff=true})
			r.run(.5);r.meet();r.run(.05);r.handing=false;r.run(.5)
			assert(r.bubble.icon=="hand")
			r.gate.modal=true;r.run(Needs.Steady+.2);assert(r.bubble.icon==nil,"a menu hides it")
			r.gate.modal=nil;r.run(2.3);assert(r.bubble.icon==nil,"no 0.3 s the second time")
			r.run(.4);assert(r.bubble.icon=="hand")
		end)
		test("cut 2: hiPending: owed, then while the petting screen is open, released as it closes",function()
			local r=needsRig({handoff=true})
			r.run(.5);r.meet();r.run(.05);r.handing=false;r.run(.5)
			assert(r.needs:hiPending()==true)
			r.greeting=true;r.gate.greeting=true;r.run(.2)
			assert(r.needs:hiPending()==true,"the petting screen is open (the greeting closed needHi)")
			r.greeting=false;r.gate.greeting=nil;r.run(.1)
			assert(r.needs:hiPending()==false,"closed: released")
		end)

		-- ── Cut 2: CoachCards' held toast ─────────────────────────────────────────────────────────────────────────────
		local function cardsRig(hold)
			local c={shown=0,held=hold}
			c.cards=setmetatable({starterStars=6,toldStars=false,options={holdStars=if hold~=nil then function()return c.held end else nil},
				toaster={show=function()c.shown+=1 end}},{__index=Cards})
			return c
		end
		test("cut 2: the toast: no hold, or the hold false: told at once (as before)",function()
			for _,case in ipairs({{hold=nil},{hold=false}})do
				local c=cardsRig(case.hold)
				c.cards:tellStars(10);assert(c.shown==1 and c.cards.toldStars and not c.cards.starsPending)
				c.cards:tellStars(11);c.cards:stepStars(12);assert(c.shown==1,"once")
			end
		end)
		test("cut 2: the toast held: once after the release, the 6 s cap, gardenDone never strands it",function()
			local c=cardsRig(true)
			c.cards:tellStars(10);assert(c.shown==0 and c.cards.starsPending and c.cards.starsWantedAt==10 and not c.cards.toldStars)
			c.cards:tellStars(11);assert(c.cards.starsWantedAt==10,"a second ask never resets the cap")
			c.cards.gardenDone=true
			c.cards:stepStars(12);assert(c.shown==0)
			c.held=false;c.cards:stepStars(13);assert(c.shown==1 and c.cards.toldStars and not c.cards.starsPending,"released")
			c.cards:stepStars(14);c.cards:tellStars(15);assert(c.shown==1,"once")
			local capped=cardsRig(true)
			capped.cards:tellStars(0);capped.cards:stepStars(5.9);assert(capped.shown==0)
			capped.cards:stepStars(6);assert(capped.shown==1,"6 s at most")
		end)

		-- ── Cut 3: the untapped egg ───────────────────────────────────────────────────────────────────────────────────
		local function ritual(options)
			local t={now=0}
			local r=Ritual.new({1,2,3},function()return t.now end,7,options)
			return r,t
		end
		test("cut 3: through, no taps: every stop goes after one auto; alone",function()
			local r,t=ritual({through=true})
			assert(r:hold(1),"held at the first stop")
			t.now=6.9;assert(r:hold(1))
			t.now=7;assert(not r:hold(1)and r.alone==true,"released by its own clock")
			t.now=7.5;assert(not r:hold(2)and not r:hold(3),"the later stops never hold")
			assert(r:cap(1.5,1)==1,"no cap at a released stop")
			assert(r:done()and r.taps==0)
			assert(r:tap()==false,"done")
		end)
		test("cut 3: through, a tap first: today's ritual (a later untapped stop waits 7 s)",function()
			local r,t=ritual({through=true})
			assert(r:hold(1));assert(r:tap()and r.taps==1)
			assert(not r:hold(1))
			t.now=1;assert(r:hold(2),"the second stop holds")
			t.now=7.9;assert(r:hold(2))
			t.now=8;assert(not r:hold(2)and not r.alone,"7 s, then only that stop")
			t.now=8.1;assert(r:hold(3),"the third still holds")
		end)
		test("cut 3: no option: today's ritual, never alone",function()
			for _,case in ipairs({{options=nil},{options={}},{options={through=false}}})do
				local r,t=ritual(case.options)
				assert(r:hold(1));t.now=7;assert(not r:hold(1))
				t.now=7.1;assert(r:hold(2),"each stop waits its own 7 s")
				assert(r.alone==false and r.through==false)
			end
		end)
		test("the stork's pace knob is 1: nothing changes",function()
			assert(V2.Stork.pace==1 and V2.Stork.total==5)
		end)
	end)
	Onboard.inject(nil)
	Handoff.reset()
	assert(ok,problem)
	return {passed=#cases,cases=cases}
end
