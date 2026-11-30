-- Onboarding part 2 (TeachLessons, TeachPointer; ONBOARDING-P2-BRIEF section 2, ARCH-REVIEW-P2 sections 1 and 4; Onboard
-- "teach"): each lesson is done only by its saved fact, whoever caused it; never by a timer; one pointer at a time, the
-- first lesson whose button is on screen; "Later" skips Dress up to the deck; "What's next?" asks for the Menu; ignored
-- 12 s: it fades and waits for the next session; a rejoin lets the deck come first; veterans and unowed saves: nothing.
-- The pointer's ring shape, tip, beat, glide, label words and spot. Fake deps and a fake clock only.
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.TeachLessons)(PlayerScripts.Client).
return function(client)
	local Lessons=require(client.TeachLessons)
	local Pointer=require(client.TeachPointer)
	local Coach=require(game:GetService("ReplicatedStorage").Shared.CoachMarks)
	local Teach=require(game:GetService("ReplicatedStorage").Shared.TeachMarks)
	local function latched(...)local m=0;for _,id in ipairs({...})do m=Teach.with(m,id)end;return m end
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function snapshot(over)
		local s={totalWins=0,coachMask=0,stats={rounds=0},toyUnlocks={},petHues={},gifts={owed=true,granted={paint=true}},dash={ribbons={}}}
		for k,v in pairs(over or {})do s[k]=v end
		return s
	end
	local painted={pip={main={rose=1}}}
	local function facts(over,live)return Lessons.facts(snapshot(over),live or {teach=true})end

	test("pure: each lesson's saved fact (painted, a field round, menuSeen, a fetch, a ribbon), never a timer",function()
		local f=facts()
		for _,id in ipairs(Lessons.Order)do assert(not Lessons.done(id,f),id)end
		assert(Lessons.done("dress",facts({petHues=painted})),"a pot used: any pet holds paint")
		assert(not Lessons.done("dress",facts({petHues={pip={main={rose=0}}}})),"cleared (hueClear): shows again")
		assert(Lessons.done("deck",facts({stats={rounds=1}}))and not Lessons.done("deck",facts({stats={rounds=0}})),"one field round; the Welcome round is not counted")
		assert(Lessons.done("menu",facts({coachMask=Coach.bit("menuSeen")})))
		assert(Lessons.done("menu",Lessons.facts(snapshot(),{teach=true,mask=Coach.bit("menuSeen")})),"this session's bit counts at once")
		assert(Lessons.done("park",facts({stats={rounds=0,fetches=1}})))
		assert(Lessons.done("dash",facts({dash={ribbons={fun=1}}}))and not Lessons.done("dash",facts({dash={ribbons={}}})))
	end)

	test("pure: the order and triggers; Later skips to the deck; What's next? asks for the Menu; off, veterans, unowed: nothing",function()
		local s={skipped={},asked={},parked={}}
		assert(Lessons.next(facts(),s)=="dress","the Paint card seen, nothing painted: Dress up")
		assert(Lessons.next(facts({gifts={owed=true,granted={paint=true},unseen={kind="paint"}}}),s)==nil,"the card not closed yet")
		assert(Lessons.next(facts({gifts={owed=true,granted={}}}),s)==nil,"no Paint gift yet: nothing")
		s.skipped.dress=true
		local c=Lessons.candidates(facts(),s)
		assert(c[1]=="dress"and c[2]=="deck","Later: the deck may come (Dress up stays lit on the pet screen)")
		assert(Lessons.next(facts({petHues=painted}),{})=="reset","painted: the colour reset (on the pet screen)")
		assert(Lessons.candidates(facts({petHues=painted}),{})[2]=="deck","and the deck (in the garden: the first one on screen lights)")
		local reset=latched("reset")
		assert(Lessons.next(facts({petHues=painted,teachMask=reset}),{})=="deck","painted: the deck")
		-- beta 44 (ONBOARD-SIMPLIFY-BRIEF 4): the course ends at the deck; menu, park, Dash, snacks, stats and the wardrobe
		-- are Things to do rows, never a pointer
		-- beta 60: the stamp book after it, under Onboard `order3` only (OnboardOrder3.spec)
		assert(table.concat(Lessons.Order,",")=="dress,reset,deck,stamp")
		assert(Lessons.next(facts({petHues=painted,teachMask=reset,stats={rounds=1}}),{})==nil,"a field round: nothing more")
		assert(Lessons.next(facts({petHues=painted,teachMask=latched("reset","deckTour")}),{})==nil,"the tour seen: the deck lesson is done")
		assert(Lessons.done("deck",facts({teachMask=latched("deckTour")}))and Lessons.done("deck",facts({teachMask=latched("deck")})),"the tour, or its ignored latch")
		assert(Lessons.candidates(facts({petHues=painted,teachMask=reset}),{asked={menu=true}})[2]==nil,"What's next? never lights the Menu")
		local toy={petHues=painted,teachMask=latched("reset","deckTour"),stats={rounds=2},gifts={owed=true,granted={paint=true,toy=true}}}
		assert(Lessons.next(facts(toy),{})==nil,"the Toy gift given: no park lesson (its gift bubble and the Things row stay)")
		assert(Lessons.next(Lessons.facts(snapshot(),{teach=false}),{})==nil,"teach off: nothing lit")
		assert(Lessons.next(facts({totalWins=50}),{})=="dress","teach more 0.1: a save owed the chain is never a veteran for lessons")
		assert(Lessons.next(facts({teachMask=latched("done")}),{})==nil,"graduated: no pointers")
		assert(Lessons.next(facts({gifts={owed=false,granted={paint=true}}}),{})==nil,"a save never owed the chain: nothing")
		assert(Lessons.next(facts({gifts=false}),{})==nil,"gifts off: nothing")
	end)

	test("teach more, pure: every lesson a latch (Back to white keeps Dress up done); a feature off is done; the new triggers",function()
		local cleared={pip={main={rose=0}}}
		assert(Lessons.done("dress",facts({petHues=cleared,teachMask=latched("dress")})),"the latch outlives the fact (reset to white)")
		assert(Lessons.done("dash",facts({dash=false})),"no Garden Dash here: done")
		assert(Lessons.done("park",Lessons.facts(snapshot(),{teach=true,park=false})),"no Pet Park here: done")
		assert(Lessons.done("deckTour",facts({stats={rounds=1}}))and Lessons.done("level",facts({stats={rounds=2}}))and not Lessons.done("level",facts({stats={rounds=1}})))
		assert(Lessons.done("snacks",Lessons.facts(snapshot(),{teach=true,teachMask=latched("snacks")})),"this session's latch counts at once")
		local f=facts({petHues=painted})
		assert(Lessons.ready("reset",f)and not Lessons.ready("reset",Lessons.facts(snapshot({petHues=painted}),{teach=true,wipe=true})),"after the wipe, not during it")
		assert(not Lessons.ready("quests",facts({stats={rounds=1}}))and Lessons.ready("quests",facts({stats={rounds=1},teachMask=latched("level")})),"quests after the level step")
		assert(not Lessons.ready("quests",facts({teachMask=latched("level")})),"never in the first round")
		assert(Lessons.ready("snacks",facts({statEgg={pouch={{id=1}}}}))and not Lessons.ready("snacks",facts()),"a snack in the pouch")
		assert(Lessons.ready("stats",facts({teachMask=latched("snacks")}))and not Lessons.ready("stats",facts()),"after the snack")
		assert(Lessons.ready("stats",facts({dash={ribbons={fun=1}}})),"or off the Dash with an empty pouch: nothing dead-ends")
		local w=facts({teachMask=latched("stats")})
		assert(Lessons.ready("wardrobe",w,{})and not Lessons.ready("wardrobe",Lessons.facts(snapshot({teachMask=latched("stats")}),{teach=true,visit=3}),{statsVisit=3}),"the next pet screen visit")
		-- beta 44: the course is the tour
		assert(table.concat(Teach.Course,",")=="deckTour")
		assert(Lessons.finished(facts({teachMask=latched("deckTour")}))and not Lessons.finished(facts()),"the tour latched: finished")
	end)

	test("beta 44, pure (ARCH-REVIEW-SIMPLIFY 5): what the tour's end owes: the card, a silent graduation, or nothing",function()
		assert(Lessons.allSet(facts())==nil,"still in the course")
		assert(Lessons.allSet(facts({teachMask=latched("deckTour")}))=="card","the tour seen: You're all set!")
		assert(Lessons.allSet(Lessons.facts(snapshot(),{teach=true,teachMask=latched("deckTour")}))=="card","this session's latch counts at once")
		assert(Lessons.allSet(facts({teachMask=latched("deckTour","needs")}))=="silent","the need bubbles ended by an older build: graduate, no card")
		assert(Lessons.allSet(facts({teachMask=latched("deckTour","done")}))==nil,"graduated another way (12 rounds, veteran): no card")
		assert(Lessons.allSet(facts({teachMask=latched("deck")}))=="silent","the deck lesson ignored three sessions: graduate, no card")
		assert(Lessons.allSet(Lessons.facts(snapshot({teachMask=latched("deckTour")}),{teach=false}))==nil,"teach off: nothing")
		assert(Lessons.allSet(facts({teachMask=latched("deckTour"),gifts={owed=false,granted={}}}))==nil,"never owed the chain: nothing")
	end)

	test("beta 46 note 1 (DIAGNOSIS 1, fix 3): a field round played with no tour seen still ends the course this session",function()
		assert(Lessons.allSet(facts({stats={rounds=1}}))=="card","a round played, no latch: You're all set! now (not after a rejoin)")
		assert(Lessons.allSet(facts({stats={rounds=1},teachMask=latched("needs")}))=="silent","the need bubbles already over: no card")
		assert(Lessons.allSet(facts({stats={rounds=1},teachMask=latched("done")}))==nil,"graduated: nothing")
		assert(Lessons.allSet(facts({stats={rounds=0}}))==nil,"the Welcome round is not counted")
	end)

	test("beta 44, pure (ARCH-REVIEW-SIMPLIFY 10): the ignore clock counts focused time only, a frame at most MaxDt",function()
		assert(Lessons.tick(.25,true)==.25 and Lessons.tick(.25,false)==0 and Lessons.tick(.25,nil)==.25)
		assert(Lessons.tick(30,true)==Lessons.MaxDt,"a hitch (or the first frame back) never jumps the clock")
		assert(Lessons.tick(-1,true)==0)
	end)

	-- the controller with fake targets
	local function rig(state)
		local r={state=state,now=0,shown={},hidden=0,events={},targets={},sent={}}
		r.pointer={show=function(_,target,words)r.at=target;r.words=words;return true end,hide=function()r.at=nil;r.hidden+=1 end,step=function()end}
		r.lessons=Lessons.new({state=function()return r.state end,mask=function()return r.mask end,teach=function()return r.teach~=false end,
			park=function()return true end,clock=function()return r.now end,pointer=r.pointer,text=function(k)return k end,
			event=function(n,id)table.insert(r.events,n..":"..tostring(id))end,send=function(v)table.insert(r.sent,v)end,
			target=function(id)local t=r.targets[id];if t then return t.node,t.words end;return nil end})
		function r.run(seconds)
			local t=0
			while t<seconds-1e-9 do r.now+=.25;t+=.25;r.lessons:step(r.now,.25)end
		end
		return r
	end

	test("controller: the first lesson whose button is up; done by the fact whoever caused it; ignored 12 s: parked",function()
		local r=rig(snapshot())
		r.run(1);assert(r.at==nil,"the pet screen is not open: nothing lit")
		r.targets.dress={node="DressUp",words="dress"}
		r.run(.5);assert(r.at=="DressUp"and r.words=="teach.dress"and r.events[1]=="TeachShown:dress")
		r.targets.dress={node="PaintKey",words="paint"}
		r.run(.5);assert(r.at=="PaintKey"and r.words=="teach.paint","the second tap: Tap Paint!")
		r.state=snapshot({petHues=painted})
		r.run(.5);assert(r.at==nil and r.events[2]=="TeachDone:dress","the pot used: done")
		r.targets.deck={node="Deck",words="deck"}
		r.run(.5);assert(r.at=="Deck"and r.words=="teach.deck")
		r.run(Lessons.Ignore+.5);assert(r.at==nil and r.lessons.session.parked.deck,"untouched 12 s: it fades for this session")
		r.run(60);assert(r.at==nil,"not again this session")
		-- the fact closes it anyway: a field round played; beta 44: nothing comes after it (the Menu is a Things row)
		r.state=snapshot({petHues=painted,stats={rounds=1}})
		r.targets.menu={node="Menu",words="menu"}
		r.run(.5);assert(r.at==nil,"no Menu lesson")
		-- beta 44 note 13: alt-tabbed away, the ignore clock stops (Dress up is never parked by typing a note)
		local f=rig(snapshot());local focused=true
		f.lessons.d.focused=function()return focused end
		f.targets.dress={node="DressUp",words="dress"};f.run(.5)
		focused=false;f.run(60);assert(f.at=="DressUp"and not f.lessons.session.parked.dress,"unfocused: still lit, not parked")
		focused=true;f.run(Lessons.Ignore+.5);assert(f.lessons.session.parked.dress,"focused again: 12 s of it parks as before")
	end)

	test("controller: Later and a rejoin let the deck come first; What's next? lights the Menu; off mid-lesson hides it",function()
		local r=rig(snapshot())
		r.targets.deck={node="Deck",words="deck"}
		r.run(.5);assert(r.at=="Deck","a rejoin (the card seen last session): the deck may come first")
		local l=rig(snapshot({gifts={owed=true,granted={paint=true},unseen={kind="paint"}}}))
		l.targets.deck={node="Deck",words="deck"};l.run(.5);assert(l.at==nil,"the card is up this session")
		l.state=snapshot();l.run(.5);assert(l.at==nil,"its card closed this session: Dress up first")
		l.lessons:skip("dress");l.run(.5);assert(l.at=="Deck","Later: the deck")
		local m=rig(snapshot({petHues=painted}))
		m.targets.reset={node="More",words="more"};m.run(.5);assert(m.at=="More")
		m.teach=false;m.run(.5);assert(m.at==nil,"teach off: nothing lit")
		assert(not m.lessons:ask("menu"),"off: the card opens Things itself")
		local v=rig(snapshot({totalWins=50,teachMask=latched("done")}));v.targets.dress={node="DressUp",words="dress"};v.run(1);assert(v.at==nil,"graduated")
	end)

	test("teach more, controller: ignored sends park:<id> once; the reset is show-only; finished asks done; Skip the tips",function()
		local r=rig(snapshot({petHues=painted,teachMask=latched("reset")}))
		r.targets.deck={node="Deck",words="deck"}
		r.run(Lessons.Ignore+1);assert(r.lessons.session.parked.deck and table.find(r.sent,"park:deck"),"ignored: the server counts the session")
		local n=#r.sent;r.run(30);assert(#r.sent==n,"once a session")
		local z=rig(snapshot({petHues=painted}))
		z.targets.reset={node="White",words="reset"}
		z.run(Lessons.ResetSeen+.5);assert(table.find(z.sent,"reset"),"the ringed card was on screen: saved")
		z.run(1);assert(z.at=="White","saved, and the ring stays while Back to white is on screen (beta 43 Studio check)")
		z.targets.reset=nil;z.run(.5);assert(z.at==nil,"the card left the screen: the ring lets go")
		z.targets.reset={node="White",words="reset"};z.run(.5);assert(z.at==nil,"latched: not again on the next visit")
		local q=rig(snapshot({petHues=painted}));q.targets.reset={node="More",words="more"}
		q.run(Lessons.Ignore+.5);assert(q.lessons.session.parked.reset,"the Dress up ring parks like any other")
		-- beta 44 (ARCH-REVIEW-SIMPLIFY 5): never asked by itself any more; the card at the tour's end asks (finish)
		local g=rig(snapshot({teachMask=latched("deckTour")}));g.run(.5);assert(not table.find(g.sent,"done:finished"),"no automatic graduation")
		assert(g.lessons:finish()and table.find(g.sent,"done:finished")and g.lessons:graduated(),"the card: done, this session at once")
		assert(Teach.has(g.lessons.live,"needs"),"and the need bubbles with it")
		assert(not g.lessons:finish(),"once")
		local k=rig(snapshot());k.targets.dress={node="DressUp",words="dress"};k.run(.5);assert(k.at=="DressUp")
		assert(k.lessons:skipAll()and table.find(k.sent,"done:skipped"));k.run(.5);assert(k.at==nil,"skipped: nothing lit, this session too")
		k.teach=false;assert(not k.lessons:skipAll(),"off: nothing to skip")
	end)

	test("the pointer (beta 42 notes 1 and 4): a true circle or a concentric ring, the tip and side, the beat, the glide; words with keys; the label's spot",function()
		local function near(a,b)return math.abs(a-b)<1e-6 end
		-- the ring: round or square-ish targets a circle (max + 12); wide tiles 6 px out, corner = theirs + 6 (none: 14)
		local c=Pointer.shape(56,48)
		assert(c.circle and c.w==68 and c.h==68,"the Menu button: a circle")
		assert(Pointer.shape(70,52).circle and not Pointer.shape(70,51).circle,"w/h 1.35 is the line")
		assert(not Pointer.shape(110,220,12).circle and Pointer.shape(52,70).circle,"beta 43: a tall card is a rounded rect; h/w 1.35 is the line too")
		assert(not Pointer.shape(56,48,12,nil,true).circle,"rect: the deck's packed cards never get a circle")
		local r=Pointer.shape(600,100,12)
		assert(not r.circle and r.w==612 and r.h==112 and r.corner==18,"a wide tile: concentric")
		assert(Pointer.shape(600,100).corner==14,"no UICorner: 14")
		assert(Pointer.shape(600,100,12,12).w==624 and Pointer.shape(600,100,12,12).corner==24,"the breath grows the pad, never a scale")
		assert(near(Pointer.cornerPx(.5,0,600,100,1),50)and near(Pointer.cornerPx(0,12,600,100,.5),6),"scale radii resolve against min(w, h)")
		assert(Pointer.pad(0)==6 and near(Pointer.pad(.6),12)and near(Pointer.pad(1.2),6)and Pointer.pad(.6,true)==6)
		-- the tip: round centre + .2s, wide (x + .68w, y + .6h), from below-right; near the bottom from above-left, mirrored
		local x,y,rot,side=Pointer.tip({x=100,y=100,w=60,h=60},{w=800,h=600})
		assert(near(x,142)and near(y,142)and rot==150 and side=="belowRight")
		x,y,rot=Pointer.tip({x=100,y=200,w=600,h=100},{w=1280,h=720})
		assert(near(x,508)and near(y,260)and rot==150,"a tile: clear of its title and the FREE badge")
		x,y,rot,side=Pointer.tip({x=700,y=530,w=60,h=60},{w=800,h=600})
		assert(near(x,718)and near(y,548)and rot==-30 and side=="aboveLeft","the Menu button at the bottom: from above-left")
		local ax,ay=Pointer.axis(150);assert(ax>0 and ay>0,"below-right: the hand lies down-right of the tip")
		ax,ay=Pointer.axis(-30);assert(ax<0 and ay<0)
		-- the beat: hover 10 back with a bob, dip to touch, press x .92 with the flash, lift past 10 (3 px), rest; the ripple at .70
		local b=Pointer.beat(0);assert(near(b.back,10)and b.scale==1 and not b.flash and b.ripple==nil)
		assert(Pointer.beat(.1375).back>10 and Pointer.beat(.4125).back<10,"the bob")
		b=Pointer.beat(.70);assert(b.back==0 and b.scale==.92 and b.flash and b.ripple==0,"the press and the tap ripple")
		assert(not Pointer.beat(.79).flash and Pointer.beat(.79).scale==.92)
		local peak=0;for i=0,40 do peak=math.max(peak,Pointer.beat(.8+.2*i/40).back)end
		assert(peak>12.5 and peak<13.5,"the lift overshoots about 3 px")
		assert(near(Pointer.beat(1.1).back,10)and near(Pointer.beat(1.2+.70).ripple,0),"rest, then the next beat")
		b=Pointer.beat(.70,true);assert(b.back==10 and b.scale==1 and b.ripple==nil,"Reduced Motion: no press, no ripple")
		local d,alpha=Pointer.ripple(0);assert(d==28 and near(alpha,.1));d,alpha=Pointer.ripple(1);assert(d==76 and alpha==1)
		-- the glide: .38 s on an arc lifted toward screen-up, x1.08 mid-flight; the rings swap (.12 out, pop at .26)
		local gx,gy,gs,_,done=Pointer.glide(0,100,500,700,300)
		assert(gx==100 and gy==500 and gs==1 and not done)
		gx,gy,gs,_,done=Pointer.glide(.38,100,500,700,300)
		assert(near(gx,700)and near(gy,300)and near(gs,1)and done)
		local mx,my,ms,me=Pointer.glide(.1,100,500,700,300)
		assert(my<500+(300-500)*me-1 and ms>1 and mx>100,"lifted, and larger mid-flight")
		local old,new,pad=Pointer.ringSwap(0);assert(old==1 and new==0)
		old,new=Pointer.ringSwap(.2);assert(old==0 and new==0,"one ring at a time")
		old,new,pad=Pointer.ringSwap(.26);assert(new==0 and pad==20);old,new,pad=Pointer.ringSwap(.44);assert(new==1 and pad==6)
		assert(Pointer.words("Open the Menu!","Keyboard","M","Y")=="Open the Menu!  [M]")
		assert(Pointer.words("Open the Menu!","Gamepad","M","Y")=="Open the Menu!  (Y)")
		assert(Pointer.words("Open the Menu!","Touch","M","Y")=="Open the Menu!","touch: the words only")
		local x,y,side=Pointer.labelSpot({x=100,y=300,w=60,h=44},{w=800,h=600},120)
		assert(side=="above"and y<300 and x==70)
		local _,y2,side2=Pointer.labelSpot({x=100,y=10,w=60,h=44},{w=800,h=600},120)
		assert(side2=="below"and y2>=54,"no room on top: under it")
		local x3=Pointer.labelSpot({x=780,y=300,w=40,h=44},{w=800,h=600},120)
		assert(x3<=800-120-4,"kept on the screen")
		local _,y4=Pointer.labelSpot({x=100,y=300,w=60,h=44},{w=800,h=600},120,nil,48)
		assert(y4==y-48,"the hand from above: the label 48 px higher")
		assert(Lessons.Keys.menu.key=="M"and Lessons.Keys.menu.glyph=="Y"and Lessons.Keys.throw.key=="F"and Lessons.Keys.throw.glyph=="R2"and Lessons.Keys.dress.glyph=="R1")
	end)

	-- Beta (50) notes 4 and 5 (artifacts/qa-2026-11-29-beta50, shots 90 and 91): the hand at the Pocket Deck button was
	-- cut off by the right edge; the deck tour's last label sat under the Roblox top bar.
	test("beta (50): the hand comes from the inside near an edge, the fingertip on the target; labels keep out of the top bar",function()
		local function inside(x,y,rot,screen)return Pointer.handFits(x,y,rot,screen)end
		-- a landscape phone (GUI px, under Small: the hand at .8): the deck button at the right edge, above the jump button
		local phone={w=810,h=402}
		local deck={x=752,y=253,w=48,h=48}
		local x,y,rot,side=Pointer.tip(deck,phone)
		assert(side=="belowLeft"and rot==-150,"the right edge: from below-left, got "..tostring(side))
		assert(x>=deck.x and x<=deck.x+deck.w and y>=deck.y and y<=deck.y+deck.h,"the fingertip stays on the target")
		assert(inside(x,y,rot,phone),"the whole hand on the screen")
		local ax,ay=Pointer.axis(rot);assert(ax<0 and ay>0,"the hand lies down-left of the tip")
		-- the default still wins where it fits; the Menu button rule (near the bottom) still comes from above-left
		local _,_,r1,s1=Pointer.tip({x=100,y=100,w=60,h=60},{w=800,h=600});assert(r1==150 and s1=="belowRight")
		local _,_,r2,s2=Pointer.tip({x=700,y=530,w=60,h=60},{w=800,h=600});assert(r2==-30 and s2=="aboveLeft")
		-- the bottom-left corner: from above-right; the bottom-right: above-left
		local bx,by,r3,s3=Pointer.tip({x=4,y=540,w=50,h=50},{w=800,h=600})
		assert(s3=="aboveRight"and r3==30 and inside(bx,by,r3,{w=800,h=600}))
		local _,_,r4,s4=Pointer.tip({x=746,y=546,w=50,h=50},{w=800,h=600});assert(s4=="aboveLeft"and r4==-30)
		-- the top right: below-left; no side fits (a tiny screen): the first choice
		local _,_,_,s5=Pointer.tip({x=760,y=4,w=36,h=36},{w=800,h=600});assert(s5=="belowLeft")
		local _,_,r6,s6=Pointer.tip({x=10,y=10,w=20,h=20},{w=40,h=400});assert(r6==150 and s6=="belowRight")
		assert(Pointer.handScale({w=800,h=402})==.8 and Pointer.handScale({w=1280,h=720})==1)
		for name,side in pairs(Pointer.Sides)do assert(Pointer.Sides[name].rot==side.rot)end
		-- the label: above the target unless that reaches into the top bar, then under it; never above `top`
		local tile={x=200,y=98,w=130,h=50}
		local _,ly,ls=Pointer.labelSpot(tile,phone,180)
		assert(ls=="above"and ly<98,"no top bar: above as before")
		local top=Pointer.safeTopFrom(58,58,-58) -- IgnoreGuiInset: the drawing's top is the screen's
		assert(top==58+Pointer.TopMargin,"the bar's bottom in the drawing's px: "..top)
		local _,ty,ts=Pointer.labelSpot(tile,phone,180,nil,nil,top)
		assert(ts=="below"and ty==tile.y+tile.h+Pointer.Gap and ty>=top,"under the target, clear of the bar")
		local _,ay2,as2=Pointer.labelSpot({x=200,y=200,w=130,h=50},phone,180,nil,nil,top)
		assert(as2=="above"and ay2>=top+4,"room above the bar: above")
		local _,cy=Pointer.labelSpot({x=200,y=20,w=130,h=10},phone,180,nil,nil,top);assert(cy>=top+4,"never above top")
		assert(Pointer.safeTopFrom(58,58,0)==Pointer.TopMargin,"a drawing already under the bar: only the margin")
		assert(Pointer.safeTopFrom(0,0,0)==0 and Pointer.safeTopFrom(nil,nil,nil)==0,"no bar: nothing kept out")
		assert(Pointer.safeTopFrom(36,36,200)==0,"a drawing far down the screen")
	end)

	test("the pointer (code review, beta 43): hide() takes the drawing fading out of another ScreenGui with it (never frozen half-visible)",function()
		local gone=0
		local root={Parent=true,Visible=true,Destroy=function()gone+=1 end}
		local p=Pointer.new({})
		p.v={root={Visible=true}}
		p.leaving={v={root=root},at=0}
		p:hide()
		assert(p.leaving==nil and gone==1,"the fading drawing goes with the hide")
		assert(p.v.root.Visible==false and p.target==nil)
		p:hide();assert(gone==1,"twice: nothing more")
	end)

	-- Beta (51) note 2 (shot-95): "The radial highlight on the pocket deck ui icon on the let's play a game onboarding gets
	-- cut off on the right side": the dock keeps the Deck button 12 px from its gui's edge, the gui clips there, and the
	-- ring (pad 6 to 12, the pop's 20, a 7 px stroke outside it) crossed it.
	test("beta (51): the ring and the ripple stay inside the screen for a button at the bottom-right corner (812x375, 667x375)",function()
		for _,screen in ipairs({{w=812,h=375},{w=667,h=375},{w=812,h=330}})do
			for _,margin in ipairs({12,4,0})do
				local target={x=screen.w-48-margin,y=screen.h-48-90,w=48,h=48}
				local function inside(pad,what)
					local x0,y0,x1,y1=Pointer.ringBox(target,pad)
					assert(x0>=0 and y0>=0 and x1<=screen.w and y1<=screen.h,
						string.format("%s at %dx%d margin %d: ring %.1f..%.1f x %.1f..%.1f",what,screen.w,screen.h,margin,x0,x1,y0,y1))
				end
				for t=0,Pointer.Period,.05 do inside(Pointer.fitPad(target,Pointer.pad(t,false),screen),"the breath")end
				inside(Pointer.fitPad(target,Pointer.PopPad,screen),"the pop")
				inside(Pointer.fitPad(target,Pointer.Pad,screen),"at rest")
				-- the tap ripple at the fingertip, at its widest
				local x,y=Pointer.tip(target,screen)
				local d=Pointer.fitRipple(Pointer.Ripple.to,x,y,screen)
				local k=d/2+Pointer.Ripple.stroke
				assert(x-k>=0 and x+k<=screen.w and y-k>=0 and y+k<=screen.h,"the ripple inside")
			end
		end
		-- room to spare: exactly as before (the full breath and pop)
		local mid={x=300,y=150,w=48,h=48};local screen={w=812,h=375}
		assert(Pointer.fitPad(mid,Pointer.PadPulse,screen)==Pointer.PadPulse and Pointer.fitPad(mid,Pointer.PopPad,screen)==Pointer.PopPad)
		assert(Pointer.fitRipple(Pointer.Ripple.to,324,174,screen)==Pointer.Ripple.to)
		-- 12 px from the edge (the dock): the ring hugs the button, still outside it
		local dock={x=812-48-12,y=200,w=48,h=48}
		local pad=Pointer.fitPad(dock,Pointer.PadPulse,screen)
		assert(pad>=0 and pad<=3,"hugs: "..pad)
	end)

	return {passed=#cases,cases=cases}
end
