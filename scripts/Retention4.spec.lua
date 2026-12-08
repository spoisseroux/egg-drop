-- Retention slice 4 (artifacts/retention-2026-12-03/SLICE4-PLAN.md, its architect review, SLICE4-BRIEF.md; Onboard
-- `order4`): the client halves, fake deps only.
--   the arm as the client reads it (Onboard.armOf: "wait" before the hello, never a fall-back mid-course)
--   the divergence sites in both arms: BearNeeds needNest (order4: after the first gift, not the tour), GiftChain's deck
--   step and TeachLessons.ready("deck") (order4: after the tuck and the Favourite's answer; the check first); order3 and
--   the base order unchanged
--   Order4: giftBehind, deckWait, cardDue, the controller (the card once, bonusEgg on show, "Tuck it in" tucks and cuts,
--   the toast once, order3's after-the-tuck card off in order4)
--   FavPrompt: once a save, favAsked marked before the prompt, the pcall failure path, the timeout, the busy skip, the
--   chain hold
--   NestCut: the framing, the hand-back only while the camera is still the cut's, Reduced Motion's plain cut
--   the copy (onb4)
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.Retention4)(PlayerScripts.Client).
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Needs=require(client.BearNeeds)
	local Chain=require(client.GiftChain)
	local Lessons=require(client.TeachLessons)
	local Order4=require(client.Order4)
	local Fav=require(client.FavPrompt)
	local Cut=require(client.NestCut)
	local Onboard=require(Shared.Onboard)
	local Teach=require(Shared.TeachMarks)
	local Coach=require(Shared.CoachMarks)
	local UICopy=require(Shared.UICopy)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b,eps)return math.abs(a-b)<(eps or 1e-6)end
	local hi=Coach.with(0,"needHi")
	-- an owner snapshot in the course: past the hello, the Outfit given and seen, the egg untucked
	local function snap(over)
		local s={status="Ready",coachMask=hi,teachMask=0,stats={rounds=0},nest={n=0,tucked=false,ready=false},
			gifts={owed=true,granted={outfit=true}}}
		for k,v in pairs(over or {})do s[k]=v end
		return s
	end
	local tucked={n=0,tucked=true,ready=false}

	local ok,problem=pcall(function()
		test("the arm as the client reads it: the save's, order3 past the hello with none, wait before it; nil with order3 off",function()
			assert(Onboard.armOf(snap({onboardArm="order4"}))=="order4"and Onboard.armOf(snap({onboardArm="order3"}))=="order3")
			assert(Onboard.armOf(snap())=="order3","past the hello, no arm: the server can only give it order3")
			assert(Onboard.armOf(snap({coachMask=0}))=="wait","before the hello: wait")
			assert(Order4.arm(snap({onboardArm="order4"}),false)==nil,"order3 off: the base order")
			assert(Order4.arm(snap({onboardArm="order4"}),true)=="order4")
		end)
		test("Order4.giftBehind: the first gift given and seen, or none can come after the hello",function()
			assert(Order4.giftBehind(snap()),"given and seen")
			assert(not Order4.giftBehind(snap({gifts={owed=true,granted={outfit=true},unseen={kind="outfit"}}})),"given, not seen yet")
			assert(not Order4.giftBehind(snap({gifts={owed=true,granted={},ready="outfit",outfit="hat"}})),"ready at the machine")
			assert(not Order4.giftBehind(snap({gifts={owed=true,granted={},outfit="hat"}})),"an Outfit hat still to come")
			assert(Order4.giftBehind(snap({gifts={owed=true,granted={}}})),"no Outfit hat offered: none can come")
			assert(not Order4.giftBehind(snap({coachMask=0,gifts={owed=true,granted={}}})),"before the hello: not yet")
			local noChain=snap();noChain.gifts=nil
			assert(Order4.giftBehind(noChain),"no chain: nothing to wait for")
		end)
		test("BearNeeds needNest: order4 waits for the first gift only; order3 waits for the tour; base unchanged",function()
			local function avail(state,live)
				live.teach=true;live.nest=true
				return Needs.available("needNest",Needs.facts(state,live))
			end
			assert(avail(snap(),{order3=true,arm="order4",giftBehind=true}),"order4: the gift behind, no tour needed")
			assert(not avail(snap(),{order3=true,arm="order4",giftBehind=false}),"order4: the gift first")
			assert(not avail(snap({nest={n=0,tucked=false,ready=true}}),{order3=true,arm="order4",giftBehind=true}),"a ready egg only hatches")
			assert(not avail(snap(),{order3=true,arm="order3",giftBehind=true}),"order3: waits for the tour")
			assert(not avail(snap(),{order3=true}),"order3, no dep: as today")
			assert(avail(snap({teachMask=Teach.with(0,"deckTour")}),{order3=true,arm="order3"}),"order3: after the tour")
			assert(avail(snap(),{arm="order4",giftBehind=false}),"order3 off: the base order (no wait)")
		end)
		test("Order4.deckWait: order4 until tucked and the Favourite answered; wait before the arm; order3 and base never",function()
			local base={order3=true,teach=true}
			local function wait(state,extra)
				local live=table.clone(base);for k,v in pairs(extra or {})do live[k]=v end
				return Order4.deckWait(state,live)
			end
			assert(wait(snap({onboardArm="order4"})),"order4, untucked: waits")
			assert(not wait(snap({onboardArm="order4",nest=tucked})),"tucked: goes")
			assert(not wait(snap({onboardArm="order4",teachMask=Teach.with(0,"tuckWaived")})),"the server's waiver counts")
			assert(wait(snap({onboardArm="order4",nest=tucked}),{favHold=true}),"the Favourite's prompt holds it")
			assert(not wait(snap({onboardArm="order3"})),"order3: never")
			assert(not wait(snap()),"past the hello with no arm: order3")
			assert(wait(snap({coachMask=0})),"no arm yet in the course: wait (never order3 mid-course)")
			assert(not wait(snap({onboardArm="order4"}),{order3=false}),"order3 off: the base order")
			assert(not wait(snap({onboardArm="order4",teachMask=Teach.doneBits()})),"graduated: nothing waits")
			assert(not wait(snap({onboardArm="order4"}),{teach=false}),"teach off: nothing waits")
			local noNest=snap({onboardArm="order4"});noNest.nest=nil
			assert(not wait(noNest),"no nest to tuck: nothing to wait for")
		end)
		test("GiftChain: the deck step waits on deckWait (order4); order3 and the base order unchanged",function()
			local state=snap({onboardArm="order4"})
			local function step(live)
				live.teach=true;live.deckNext=true
				return Chain.next(Chain.facts(state,live))
			end
			assert(step({order3=true})=="deck","order3: the deck after the gift, as today")
			assert(step({order3=true,deckWait=false})=="deck")
			assert(step({order3=true,deckWait=true})==nil,"order4 before the tuck: held, nothing else in the course")
			assert(step({})=="deck","the base order: as today")
		end)
		test("TeachLessons.ready(deck): order4's check first, above every early answer; order3 unchanged",function()
			local state=snap({onboardArm="order4"})
			local f=Lessons.facts(state,{teach=true,order3=true,deckWait=true})
			assert(not Lessons.ready("deck",f,{asked={deck=true}}),"a card's ask does not pass it")
			assert(not Lessons.ready("deck",f,{skipped={dress=true}}),"nor a skipped dress")
			local o3=Lessons.facts(state,{teach=true,order3=true})
			assert(Lessons.ready("deck",o3,{asked={deck=true}}),"order3: as today")
			assert(Lessons.ready("deck",Lessons.facts(state,{teach=true,order3=true,deckWait=false}),{asked={deck=true}}))
		end)
		test("Order4.cardDue: order4 in the course, the gift behind, the nest drawn and untucked, never twice",function()
			local live={arm="order4",teach=true,nestShown=true}
			assert(Order4.cardDue(snap({onboardArm="order4"}),live))
			assert(not Order4.cardDue(snap({onboardArm="order4",teachMask=Teach.with(0,"bonusEgg")}),live),"bonusEgg: shown once a save")
			assert(not Order4.cardDue(snap({onboardArm="order4"}),{arm="order4",teach=true,teachMask=Teach.with(0,"bonusEgg"),nestShown=true}),"this session's latch too")
			assert(not Order4.cardDue(snap({onboardArm="order4",nest=tucked}),live),"tucked: after the tuck, no card")
			assert(not Order4.cardDue(snap({onboardArm="order4",gifts={owed=true,granted={},ready="outfit",outfit="hat"}}),live),"the gift first")
			assert(not Order4.cardDue(snap({onboardArm="order4"}),{arm="order4",teach=true,nestShown=false}),"no nest drawn here")
			assert(not Order4.cardDue(snap({onboardArm="order3"}),{arm="order3",teach=true,nestShown=true}),"order3: its card after the tuck, as today")
			assert(not Order4.cardDue(snap({onboardArm="order4",nest={n=0,tucked=false,ready=true}}),live),"a ready egg only hatches")
		end)
		test("Order4 controller: the compact card once (bonusEgg on show), Tuck it in tucks and cuts, one toast, explain off",function()
			local t=0
			local state=snap({onboardArm="order4"})
			local log={}
			local opened,runCard=nil,nil
			local closedCard=false
			local quiets={}
			local nest={isOpen=true}
			function nest:tuckFromChip()table.insert(log,"tuck");closedCard=true;return true end
			function nest:cutAnchor()return CFrame.new(10,0,10),-1.7 end
			local ui={nest=nest,teach={live=function()return 0 end}}
			local free=true
			local c=Order4.new({state=function()return state end,ui=ui,teach=function()return true end,order3=function()return true end,
				free=function()return free end,mode=function()return "Room"end,clock=function()return t end,
				send=function(action,value)table.insert(log,action..":"..value)end,
				open=function(spec,options)opened,runCard=spec,options.run;return true end,
				cut=function(target,reduced,interrupted)table.insert(log,"cut");assert(typeof(target)=="CFrame"and reduced==false and interrupted()==false)end,
				toast=function()table.insert(log,"toast")end,reduced=function()return false end,
				cardOpen=function()return opened~=nil and not closedCard end,quiet=function(on)table.insert(quiets,on)end})
			c:step();assert(opened==nil and ui.bonusExplained==true,"order4: the after-the-tuck card is off")
			assert(#quiets==0,"no quiet before the card")
			t=Order4.Settle-.01;c:step();assert(opened==nil,"the garden free for Settle s first")
			t=Order4.Settle;c:step()
			assert(opened and opened.compact==true and opened.noOutside==true and opened.halfShade==true and opened.primary.action=="tuck")
			assert(opened.title==UICopy.get("onb4.card.title")and opened.tagline==UICopy.get("onb4.card.line")and opened.primary.text==UICopy.get("onb4.card.button"))
			assert(table.concat(log,",")=="teachMark:bonusEgg","marked on show")
			t+=5;c:step();assert(#log==1,"once")
			assert(#quiets==1 and quiets[1]==true,"the card: the quiet spell on (machine plate, rail) at the next look")
			runCard("tuck")
			assert(log[2]=="tuck"and log[3]=="cut","the tuck from anywhere, then the cut")
			-- the snapshot says tucked: the toast once (the lead did not toast)
			state=snap({onboardArm="order4",nest=tucked});t+=.5;c:step();t+=.5;c:step()
			assert(log[4]=="toast"and #log==4 and ui.tuckToasted==true)
			assert(#quiets==2 and quiets[2]==false,"no Favourite step rigged: the spell ends with the toast")
			-- the lead's own toast first: none from here
			local ui2={nest=nest,teach={live=function()return 0 end},tuckToasted=true}
			local d2=Order4.new({state=function()return state end,ui=ui2,teach=function()return true end,order3=function()return true end,
				free=function()return true end,clock=function()return t end,send=function()end,toast=function()error("no second toast")end})
			d2.toastAt=t;t+=1;d2:step()
			-- order3: no card, explain stays
			local ui3={nest=nest,teach={live=function()return 0 end}}
			local o3=Order4.new({state=function()return snap({onboardArm="order3"})end,ui=ui3,teach=function()return true end,order3=function()return true end,
				free=function()return true end,clock=function()return t end,send=function()error("no mark")end,open=function()error("no card")end})
			o3:step();t+=1;o3:step();assert(ui3.bonusExplained==nil)
			-- the modules' reads with no controller: the base order
			local saved=Order4.current;Order4.current=nil
			assert(Order4.needsNow()==nil and Order4.deckWaitNow()==false)
			Order4.current=c
			state=snap({onboardArm="order4"})
			assert(Order4.deckWaitNow()==true and Order4.needsNow().arm=="order4"and Order4.needsNow().giftBehind==true)
			Order4.current=saved
		end)
		test("Order4: a refused tuck (none to tuck) cuts nothing; the lead carries on",function()
			local log={}
			local nest={isOpen=true}
			function nest:tuckFromChip()return false end
			local c=Order4.new({state=function()return snap({onboardArm="order4"})end,ui={nest=nest},teach=function()return true end,
				order3=function()return true end,cut=function()table.insert(log,"cut")end})
			assert(c:tuck()==false and #log==0)
		end)

		-- ── FavPrompt ───────────────────────────────────────────────────────────────────────────────────────────────
		test("FavPrompt.due: order4 only, tucked, in the course, never asked",function()
			local live={arm="order4",teach=true}
			assert(Fav.due(snap({nest=tucked}),live))
			assert(Fav.due(snap({nest={n=1,tucked=false}}),live),"an egg hatched once counts as tucked")
			assert(not Fav.due(snap(),live),"not tucked yet")
			assert(Fav.due(snap({nest=tucked,teachMask=Teach.with(0,"tuckWaived")}),live),"a waiver over a tuck still asks")
			assert(not Fav.due(snap({teachMask=Teach.with(0,"tuckWaived")}),live),"a waiver alone is not a tuck")
			assert(not Fav.due(snap({nest=tucked}),{arm="order3",teach=true}),"order3: never")
			assert(not Fav.due(snap({nest=tucked,teachMask=Teach.with(0,"favAsked")}),live),"asked once a save")
			assert(not Fav.due(snap({nest=tucked}),{arm="order4",teach=true,teachMask=Teach.with(0,"favAsked")}),"this session's latch")
			assert(not Fav.due(snap({nest=tucked,teachMask=Teach.doneBits()}),live),"graduated")
			assert(Teach.Bits.favAsked==25 and Teach.validId("favAsked"),"bit 25, the client may ask for it")
		end)
		local function rig(promptFn)
			local r={t=0,log={},free=true}
			r.state=snap({nest=tucked})
			r.fav=Fav.new({state=function()return r.state end,live=function()return{arm="order4",teach=true,teachMask=r.mask}end,
				free=function()return r.free end,clock=function()return r.t end,
				mark=function(id)table.insert(r.log,"mark:"..id);r.mask=Teach.with(r.mask or 0,id)end,
				event=function(name)table.insert(r.log,"event:"..name)end,
				plate=function(show)table.insert(r.log,"plate:"..tostring(show))end,
				prompt=promptFn or function(done)table.insert(r.log,"prompt");r.done=done;return true end})
			return r
		end
		test("FavPrompt: After s, the plate, favAsked marked before the prompt, the answer, once; the chain held throughout",function()
			local r=rig()
			Fav.current=r.fav
			assert(r.fav:step()=="waiting"and Fav.holding(),"due: the deck step holds from the tuck")
			r.t=Fav.After-.01;assert(r.fav:step()=="waiting")
			r.t=Fav.After;assert(r.fav:step()=="reading")
			assert(table.concat(r.log,",")=="mark:favAsked,event:FavShown,plate:true","marked first, then the beat and the plate")
			r.t+=Fav.Read-.01;r.fav:step();assert(r.done==nil)
			r.t=Fav.After+Fav.Read+.001;assert(r.fav:step()=="prompting"and r.log[4]=="prompt","Roblox's prompt after Read s")
			assert(Fav.holding(),"held until the answer")
			r.done(true)
			assert(r.fav.result=="Success"and r.log[5]=="plate:false"and r.log[6]=="event:FavResult:Success")
			assert(not Fav.holding(),"answered: the deck step goes")
			r.t+=100;r.fav:step();assert(#r.log==6,"once")
			-- the next session: the saved bit
			local again=rig();again.mask=Teach.with(0,"favAsked");again.fav:step();again.t=10;again.fav:step()
			assert(#again.log==0,"never asked twice")
			Fav.current=nil
			assert(not Fav.holding())
		end)
		test("FavPrompt: a failing call (pcall) or false finishes Error; no answer finishes Timeout; never a reward",function()
			local r=rig(function()error("PromptSetFavorite is not supported")end)
			r.fav:step();r.t=Fav.After;r.fav:step();r.t+=Fav.Read+.001;r.fav:step()
			assert(r.fav.result=="Error"and r.log[#r.log]=="event:FavResult:Error")
			local f=rig(function()return false end)
			f.fav:step();f.t=Fav.After;f.fav:step();f.t+=Fav.Read+.001;f.fav:step()
			assert(f.fav.result=="Error")
			local w=rig()
			w.fav:step();w.t=Fav.After;w.fav:step();w.t+=Fav.Read+.001;w.fav:step()
			local asked=w.t
			w.t=asked+Fav.Timeout-.01;w.fav:step();assert(w.fav.result==nil)
			w.t=asked+Fav.Timeout+.001;w.fav:step();assert(w.fav.result=="Timeout"and w.log[#w.log]=="event:FavResult:Timeout")
			w.done(true);assert(w.fav.result=="Timeout","a late answer changes nothing")
			for _,entry in ipairs(w.log)do assert(not string.find(entry,"Stars")and not string.find(entry,"reward"))end
			assert(Fav.resultName("PermissionDenied")=="PermissionDenied"and Fav.resultName(false)=="Failed"and Fav.resultName("Robux")=="Failed")
			for _,name in ipairs({"Success","PermissionDenied","Failed","Error","Timeout"})do assert(Onboard.FavResults[name])end
		end)
		test("FavPrompt: the garden busy for FreeWait s skips this session (the bit unset); the plate's sizes",function()
			local r=rig();r.free=false
			r.fav:step();r.t=Fav.After;r.fav:step()
			r.t=Fav.After+Fav.FreeWait-.01;r.fav:step();assert(r.fav.phase==nil)
			r.t=Fav.After+Fav.FreeWait+.001;assert(r.fav:step()=="skipped"and #r.log==0,"no mark: the next session asks")
			assert(Fav.plateSize(750,381).w==360 and Fav.plateSize(1920,1080).w==440 and Fav.plateSize(1920,1080).h==56)
		end)

		-- ── NestCut ─────────────────────────────────────────────────────────────────────────────────────────────────
		test("NestCut.frame: 8 studs, 32 degrees up, swung 30 away from the sign, looking at the centre + 1.2 (Fable review 2)",function()
			assert(Cut.Look.distance==8 and Cut.Look.up==32 and Cut.Look.swing==30 and Cut.Look.fov==50 and Cut.Look.lookUp==1.2)
			local root=CFrame.new(0,0,0)
			local cf,at=Cut.frame(root,-1.7)
			local eye=cf.Position
			assert(near((eye-root.Position).Magnitude,8,1e-4),"distance "..(eye-root.Position).Magnitude)
			assert(near(eye.Y,8*math.sin(math.rad(32)),1e-4)and eye.Z<0,"above, on the front (-Z)")
			assert(near(eye.X,8*math.cos(math.rad(32))*math.sin(math.rad(30)),1e-4),"swung 30 degrees")
			assert(eye.X>0,"a sign on the left: the camera swings right")
			local other=Cut.frame(root,0).Position;assert(other.X<0,"the landmark's sign: the other side")
			assert(near(at.Y,1.2))
			local look=(at-eye).Unit;assert(cf.LookVector:Dot(look)>.9999,"looking at the centre")
		end)
		local function camRig(opts)
			opts=opts or {}
			local r={t=0,log={},tweens=0}
			r.camera={CFrame=CFrame.new(0,20,30),FieldOfView=70,CameraType="Custom",CameraSubject=nil}
			r.root={Position=Vector3.new(0,3,0)}
			r.d={camera=r.camera,root=r.root,humanoid="hum",target=Cut.frame(CFrame.new(5,0,5),-1.7),reduced=opts.reduced==true,
				scriptable="Scriptable",custom="Custom",
				lock={acquire=function(_,reason)table.insert(r.log,"lock:"..reason)end,release=function(_,reason)table.insert(r.log,"unlock:"..reason)end},
				shot={capture=function(cam,root)return{transform=cam.CFrame,fov=cam.FieldOfView,position=root.Position}end,restore=function()return false end},
				tween=function(object,_,_,goal)r.tweens+=1;for k,v in pairs(goal)do object[k]=v end;return{Cancel=function()end}end,
				wait=function(s)r.t+=s;if opts.onWait then opts.onWait(r)end end,clock=function()return r.t end,
				interrupted=function()return opts.interrupted~=nil and opts.interrupted(r)end}
			return r
		end
		test("NestCut.play: in, hold, out, then Custom; movement locked for the cut; the camera's FOV and CFrame back",function()
			local r=camRig()
			local start=r.camera.CFrame
			assert(Cut.play(r.d)=="done")
			assert(r.camera.CameraType=="Custom"and r.camera.CameraSubject=="hum"and r.camera.FieldOfView==70)
			assert((r.camera.CFrame.Position-start.Position).Magnitude<1e-6,"back where it was")
			assert(r.log[1]=="lock:nestCut"and r.log[#r.log]=="unlock:nestCut"and r.tweens==2)
			assert(r.t>=Cut.Look.inTime+Cut.Look.hold+Cut.Look.outTime-1e-6)
		end)
		test("NestCut.play: someone else takes the camera: left to them; a modal ends it early and gives it back",function()
			local r=camRig({onWait=function(r)if r.t>Cut.Look.inTime+.3 then r.camera.CameraType="Scriptable";r.camera.CFrame=CFrame.new(99,9,9)end end})
			assert(Cut.play(r.d)=="taken")
			assert(r.camera.CameraType=="Scriptable"and r.camera.CFrame.Position.X==99,"the other owner keeps it")
			assert(r.log[#r.log]=="unlock:nestCut","the lock is released either way")
			local m=camRig({interrupted=function(r)return r.t>Cut.Look.inTime+.2 end})
			assert(Cut.play(m.d)=="interrupted"and m.camera.CameraType=="Custom"and m.camera.FieldOfView==70)
		end)
		test("NestCut.play: Reduced Motion: plain cuts, no tween, no FOV change",function()
			local r=camRig({reduced=true})
			local fovs={}
			r.d.wait=function(s)r.t+=s;fovs[r.camera.FieldOfView]=true end
			assert(Cut.play(r.d)=="done"and r.tweens==0)
			assert(fovs[70]and not fovs[Cut.Look.fov],"the FOV never changes")
			assert(r.camera.CameraType=="Custom")
			assert(not Cut.owned({CameraType="Custom",CFrame=r.d.target},r.d.target,"Scriptable"))
			assert(Cut.owned({CameraType="Scriptable",CFrame=r.d.target},r.d.target,"Scriptable"))
		end)
		-- ── Review fixes (code review 1-3, should-fixes, the deck tap, Fable render review 1-3) ───────────────────────────
		test("Order4: the Favourite step's live read never asks the hold back (no recursion on the default path)",function()
			local state=snap({onboardArm="order4",nest=tucked})
			local d={state=function()return state end,ui={teach={live=function()return 0 end}},teach=function()return true end,
				order3=function()return true end}
			local fav=Fav.new({state=d.state,live=Order4.favLive(d),free=function()return true end,clock=function()return 0 end,
				mark=function()end})
			d.fav=fav
			local c=Order4.new(d)
			local savedC,savedF=Order4.current,Fav.current
			Order4.current,Fav.current=c,fav
			local okLive,live=pcall(c.live,c,state) -- before the fix: Order4:live -> Fav.holding -> dueNow -> live -> ... overflow
			Order4.current,Fav.current=savedC,savedF
			assert(okLive,tostring(live))
			assert(live.favHold==true and live.arm=="order4","tucked and never asked: the Favourite holds")
			assert(c:baseLive(state).favHold==nil,"the base read has no hold")
		end)
		test("Order4:step: the Favourite step first, in its own pcall",function()
			local calls={}
			local broken=Order4.new({state=function()error("state broke")end,fav={step=function()table.insert(calls,"fav")end}})
			assert(not pcall(broken.step,broken)and calls[1]=="fav","a fault below never stops the Favourite step")
			local after=Order4.new({state=function()table.insert(calls,"state");return nil end,fav={step=function()error("fav broke")end}})
			after:step()
			assert(calls[#calls]=="state","its fault never stops the rest")
		end)
		test("Order4.quietDue: order4 only, the card through the Favourite step; QuietMax caps the spell",function()
			assert(not Order4.quietDue({arm="order3",cardOpen=true})and not Order4.quietDue({cardOpen=true}),"order4 only")
			assert(Order4.quietDue({arm="order4",cardOpen=true})and Order4.quietDue({arm="order4",toastPending=true}))
			assert(Order4.quietDue({arm="order4",favDue=true,favPhase="prompting"}))
			assert(not Order4.quietDue({arm="order4",favDue=true,favPhase="done"})and not Order4.quietDue({arm="order4",cardOpen=true,favPhase="skipped"}))
			assert(not Order4.quietDue({arm="order4"}))
			local t,quiets=0,{}
			local c=Order4.new({state=function()return snap({onboardArm="order4"})end,ui={},teach=function()return true end,
				order3=function()return true end,clock=function()return t end,cardOpen=function()return true end,
				quiet=function(on)table.insert(quiets,on)end,free=function()return false end})
			c.cardShown=true
			c:step();t=Order4.QuietMax-.01;c:step();assert(#quiets==1 and quiets[1]==true)
			t=Order4.QuietMax+.01;c:step();assert(#quiets==2 and quiets[2]==false,"a safety: never longer than QuietMax")
			-- the Favourite step's end ends it
			local q2,t2={},0
			local r={phase=nil}
			function r:dueNow()return self.phase~="done"end
			function r:step()end
			local c2=Order4.new({state=function()return snap({onboardArm="order4",nest=tucked})end,ui={},teach=function()return true end,
				order3=function()return true end,clock=function()return t2 end,quiet=function(on)table.insert(q2,on)end,fav=r})
			c2:step();assert(q2[1]==true,"the Favourite due: quiet")
			r.phase="done";t2+=1;c2:step();assert(q2[2]==false,"answered: the spell ends")
		end)
		test("Rail quiet: new timed lines wait unless through; showing lines and the clocks carry on (NotificationQueue admit)",function()
			local Queue=require(client.NotificationQueue)
			local q=Queue.new(3)
			local yes=function()return true end
			local function admits(data)return data.through==true end
			q:add("o","a",{text="New picks every day!"},false)
			local list=q:step(10,yes,false,admits)
			assert(#list==0,"held during the spell")
			q:add("o","b",{text="Sweet dreams!",through=true},false)
			list=q:step(10,yes,false,admits)
			assert(#list==1 and list[1].data.text=="Sweet dreams!","the tuck's toast enters")
			local tuck=list[1]
			list=q:step(1,yes,false,nil)
			assert(#list==2 and list[2].data.text=="New picks every day!","after the spell it enters")
			assert(tuck.age>=1-1e-6,"the shown line's clock ran through the spell")
		end)
		test("RailFit: shrinks a point at a time to 12, then two lines when the face is tall enough (Fable review 1)",function()
			local Fit=require(client.RailFit)
			local function fullUnder(w)return function(size)return size*20<=w end end -- a line 20 em wide
			local size,wrapped=Fit.size(14,32,fullUnder(280));assert(size==14 and not wrapped,"fits at 14")
			size,wrapped=Fit.size(14,32,fullUnder(260));assert(size==13 and not wrapped,"13 fits")
			size,wrapped=Fit.size(14,32,fullUnder(240));assert(size==12 and not wrapped)
			size,wrapped=Fit.size(14,32,fullUnder(100));assert(size==12 and wrapped,"two lines in a 32 px face")
			size,wrapped=Fit.size(13,23,fullUnder(100));assert(size==12 and not wrapped,"a short face truncates as before")
			size,wrapped=Fit.size(12,21,fullUnder(1000));assert(size==12 and not wrapped)
		end)
		test("FavPrompt.holdsSay: the nest's Tucked in! waits through the step and SayAfter s after the answer",function()
			local r=rig()
			Fav.current=r.fav
			assert(Fav.holdingSay(),"due")
			r.fav:step();r.t=Fav.After;r.fav:step();r.t+=Fav.Read+.001;r.fav:step()
			assert(Fav.holdingSay(),"prompting")
			r.done(false)
			assert(Fav.holdingSay(),"just answered")
			r.t+=Fav.SayAfter-.01;assert(Fav.holdingSay())
			r.t+=.02;assert(not Fav.holdingSay(),"then the line")
			local o=rig();Fav.current=o.fav;o.free=false
			o.fav:step();o.t=Fav.After;o.fav:step();o.t=Fav.After+Fav.FreeWait+.001;o.fav:step()
			assert(o.fav.phase=="skipped"and not Fav.holdingSay(),"skipped: no hold")
			Fav.current=nil
			assert(not Fav.holdingSay(),"no step (every other arm): no hold")
			local Nest=require(client.NestClient)
			local before=Nest.holdSay
			Nest.holdSay=nil;assert(Nest.sayHeld()==false,"no hook: says on time")
			Nest.holdSay=function()return true end;assert(Nest.sayHeld()==true)
			Nest.holdSay=function()error("broke")end;assert(Nest.sayHeld()==false,"a broken hook never holds")
			Nest.holdSay=before
		end)
		test("Order4.retryDeckLoop: the tap once, then the request alone; ends for good once Mode leaves Room; busy stops it",function()
			local t,firsts,asks,mode,busy=0,0,0,"Room",false
			local fire -- the Mode signal's listener
			local disconnected=false
			local d={mode=function()return mode end,busy=function()return busy end,wait=function(s)t+=s end,clock=function()return t end,
				first=function()firsts+=1 end,
				modeChanged=function(fn)fire=fn;return{Disconnect=function()disconnected=true end}end}
			d.ask=function()asks+=1;if asks==2 then mode="Board"end end
			assert(Order4.retryDeckLoop(d)=="opened"and firsts==1 and asks==2,"the server took the second re-ask; the tap ran once")
			assert(disconnected,"the signal let go")
			-- a deck opened and closed between two looks: the signal latched it, no ask after
			t,firsts,asks,mode=0,0,0,"Room"
			d.ask=function()asks+=1 end
			d.wait=function(s)t+=s;if t>=2 and t<2.5 then mode="Board";fire();mode="Room"end end
			assert(Order4.retryDeckLoop(d)=="opened"and asks==1,"opened and closed in between: never asked for again")
			d.wait=function(s)t+=s end
			t,firsts,asks=0,0,0
			assert(Order4.retryDeckLoop(d)=="gave up"and firsts==1 and asks==Order4.DeckRetryFor/Order4.DeckRetryEvery)
			t,firsts,asks,busy=0,0,0,true
			assert(Order4.retryDeckLoop(d)=="busy"and firsts==1 and asks==0,"something else up: no re-ask")
		end)
		test("Order4.openDeck: one loop at a time; the garden not free or a question stops it; other arms once as before",function()
			local saved=Order4.current
			Order4.current=nil
			local once=0
			assert(Order4.openDeck(function()once+=1 end)==false and once==1,"no controller: once, as before")
			Order4.current=Order4.new({state=function()return snap({onboardArm="order3"})end,order3=function()return true end,ui={},
				mode=function()return "Room"end,ask=function()error("no re-ask in order3")end})
			assert(Order4.openDeck(function()once+=1 end)==false and once==2,"order3: once, as before")
			-- order4: the loop parks on its first wait (a yield), so a second tap finds it running
			local t,asks,free=0,0,true
			local waiting
			local c=Order4.new({state=function()return snap({onboardArm="order4"})end,order3=function()return true end,ui={},
				mode=function()return "Room"end,ask=function()asks+=1 end,free=function()return free end,
				clock=function()return t end,wait=function(s)waiting=coroutine.running();t+=s;coroutine.yield()end})
			Order4.current=c
			local taps=0
			assert(Order4.openDeck(function()taps+=1 end)==true and taps==1 and c.deckAsking==true)
			assert(Order4.openDeck(function()taps+=1 end)==true and taps==1,"a second tap while it runs: nothing")
			coroutine.resume(waiting);assert(asks==1,"re-asked once")
			free=false
			coroutine.resume(waiting);assert(asks==1 and c.deckAsking==false,"an info card or reveal up: stopped, latch freed")
			Order4.current=saved
		end)
		test("Order4.leadToast: order4's one tuck toast (fit, through); nil leaves every other arm as before",function()
			local saved=Order4.current
			Order4.current=nil
			assert(Order4.leadToast({},"onbLead.toast")==nil)
			Order4.current=Order4.new({state=function()return snap({onboardArm="order3"})end,order3=function()return true end,ui={}})
			local ui3={}
			assert(Order4.leadToast(ui3,"onbLead.toast")==nil and ui3.tuckToasted==nil,"order3: as before, no latch")
			Order4.current=Order4.new({state=function()return snap({onboardArm="order4"})end,order3=function()return true end,ui={}})
			local ui={}
			assert(Order4.leadToast(ui,"onbLead.hello")==nil,"another key")
			local o=Order4.leadToast(ui,"onbLead.toastMin")
			assert(type(o)=="table"and o.fit==true and o.through==true and ui.tuckToasted==true)
			assert(Order4.leadToast(ui,"onbLead.toast")==false,"once")
			Order4.current=saved
		end)
		test("NestCut: the lock and Cut.active() always come back (an error mid-cut); camera takes during a cut save Custom",function()
			local seen=false
			local r=camRig({onWait=function()seen=seen or Cut.active()end})
			assert(Cut.play(r.d)=="done"and seen and not Cut.active(),"active while it runs")
			local e=camRig()
			e.d.tween=function()error("tween broke")end
			local ok=pcall(Cut.play,e.d)
			assert(not ok and e.log[#e.log]=="unlock:nestCut"and not Cut.active(),"released and not running after an error")
			local Lock=require(client.DeckCameraLock)
			local S,C=Enum.CameraType.Scriptable,Enum.CameraType.Custom
			assert(Lock.savedType(S)==S and Lock.savedType(C)==C,"no cut: as before")
			Cut.running=1
			local okType,during=pcall(Lock.savedType,S)
			Cut.running=0
			assert(okType and during==C,"during the cut: Custom, never the cut's Scriptable")
			assert(Lock.savedType(C)==C)
		end)
		test("Order4 quiet: a fault or early return still releases and caps; each hold on its own pcall",function()
			local t,quiets,broken=0,{},false
			local c=Order4.new({state=function()if broken then error("state broke")end;return snap({onboardArm="order4"})end,ui={},
				teach=function()return true end,order3=function()return true end,clock=function()return t end,
				cardOpen=function()return true end,quiet=function(on)table.insert(quiets,on)end,free=function()return false end})
			c.cardShown=true
			c:step();assert(quiets[1]==true)
			broken=true;t+=1
			assert(not pcall(c.step,c),"the step's own read throws")
			assert(quiets[2]==false,"the spell still let go")
			broken=false;local nonTable=Order4.new({state=function()return nil end,quiet=function(on)error("never on")end})
			nonTable:step() -- no snapshot: an early return, the spell never on
			-- the default holds: the rail's fault never leaves the Eggs plate held
			local Stations=require(client.LoungeStations)
			Order4.applyQuiet(true) -- the rail is a stub offline: its quiet() errors in its own pcall
			assert(Stations.held("Eggs"),"the Eggs hold applied despite the rail")
			Order4.applyQuiet(false)
			assert(not Stations.held("Eggs"),"and released")
		end)
		test("FavPrompt: the Tucked in! wait is capped at SayCap s from the tuck; a throwing free() reads busy",function()
			local r=rig()
			Fav.current=r.fav
			r.fav:step() -- first sight of the tuck at t=0
			r.free=nil;r.fav.d.free=function()error("gate broke")end
			r.t=Fav.After;assert(r.fav:step()=="waiting","free() threw: not free, no error")
			assert(Fav.holdingSay())
			r.t=Fav.SayCap-.01;assert(Fav.holdingSay())
			r.t=Fav.SayCap+.01;assert(not Fav.holdingSay(),"never past the cap")
			Fav.current=nil
		end)
		test("the copy: onb4 (Fable's words; never 'tomorrow')",function()
			assert(UICopy.get("onb4.card.title")=="A second egg!"and UICopy.get("onb4.card.line")=="It hatches while you're away.")
			assert(UICopy.get("onb4.card.button")=="Tuck it in"and UICopy.get("onb4.fav")=="Favourite the game to find your egg again.")
		end)
	end)
	Fav.current=nil
	Order4.current=nil
	assert(ok,problem)
	return {passed=#cases,cases=cases}
end
