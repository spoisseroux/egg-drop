-- Retention slice 7 (artifacts/retention-2026-12-03/SLICE7-PLAN.md, Fable's calls and the architect table 7.1-7.7), the
-- client:
--   InviteClient  the latch gating (once a save, not marked while the invite cannot be sent, nothing while `invite` is
--                 off), the park rules (alone in one site, the 20 s clock, once a session), the one-shot landing parse
--                 and toasts (each `s` once, never over a busy garden), the Find line (new saves after graduation,
--                 returning 5 s after; only with the inviter here; once), the trail's stops, the prompt's options and
--                 reports (shown, sent with the count, closed), the card's sizes; switch off = today's behaviour
--   DailyBeat     the friend to beat (the lowest score above mine, the top with no score, nothing when I'm top), the
--                 thousands separators, the 12-character cut
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.Invite7)(PlayerScripts.Client).
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Teach=require(Shared.TeachMarks)
	local Invite=require(Shared.Invite)
	local C=require(client.InviteClient)
	local Beat=require(client.DailyBeat)
	local HttpService=game:GetService("HttpService")
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	-- A controller on fakes. opts: on, canSend, mask, free, inviterHere, inviterMode, inviterInPark, me, others.
	local function rig(opts)
		opts=opts or {}
		local t={clock=0,reports={},marks={},rails={},shown={},closedFns={},attrs={},attrFns={},prompts={},trails={},opts=opts}
		local cardApi={}
		function cardApi.show(text,go,later,onGo,onLater)table.insert(t.shown,{text=text,go=go,later=later});t.onGo,t.onLater=onGo,onLater end
		function cardApi.hide()t.hidden=(t.hidden or 0)+1 end
		local board={GetAttribute=function(_,k)return t.attrs[k]end,
			GetAttributeChangedSignal=function(_,k)return {Connect=function(_,f)t.attrFns[k]=f;return {Disconnect=function()end}end}end}
		local social={GameInvitePromptClosed={Connect=function(_,f)table.insert(t.closedFns,f);return {Disconnect=function()end}end},
			CanSendGameInviteAsync=function()if opts.canSendError then error("down")end return opts.canSend~=false end,
			PromptGameInvite=function(_,player,options)table.insert(t.prompts,{player=player,options=options})end}
		t.player={UserId=5}
		local trailObj={}
		function trailObj.stop(self)self.target=nil;t.stopped=(t.stopped or 0)+1 end
		t.trail=trailObj
		t.c=C.mount({board=board,player=t.player,social=social,clock=function()return t.clock end,card=cardApi,
			heartbeat={Connect=function()return {Disconnect=function()end}end},
			on=function(f)return f=="invite"and opts.on~=false end,
			state=function()return {teachMask=t.mask or opts.mask or 0}end,
			free=function()return opts.free~=false and not t.busy end,
			report=function(stage,where,n)table.insert(t.reports,{stage=stage,where=where,n=n})end,
			mark=function(id)table.insert(t.marks,id)end,
			rail=function(text,activate,duration,key)
				local entry={text=text,activate=activate,duration=duration,key=key,cancelled=false}
				entry.cancel=function()entry.cancelled=true end
				table.insert(t.rails,entry)
				return entry
			end,
			trail=function(target)trailObj.target=target;table.insert(t.trails,target);return trailObj end,
			positions=function()return t.me or opts.me,t.others or opts.others or {}end,
			siteAt=function(at)return if at.X<100 then "lawn"elseif at.X<200 then "hollow"else nil end,
			inviterInfo=function()return {here=t.inviterHere~=false and opts.inviterHere==true,at=Vector3.new(10,0,0),
				mode=t.inviterMode or "Room",inPark=t.inviterInPark==true}end})
		function t.step(seconds)
			for _=1,math.ceil((seconds or C.Every)/C.Every)do t.clock+=C.Every;t.c:step(C.Every)end
		end
		function t.set(attr,value)t.attrs[attr]=value;if t.attrFns[attr]then t.attrFns[attr]()end end
		return t
	end
	local function railText(t,key)
		for _,r in ipairs(t.rails)do if r.key==key then return r end end
		return nil
	end

	local ok,problem=pcall(function()
		-- ── Pure ──────────────────────────────────────────────────────────────────────────────────────────────────────
		test("palDue: on, can send, not asked (the save), not shown this session",function()
			assert(C.palDue({on=true,available=true,asked=false,session=false}))
			assert(not C.palDue({on=false,available=true}))
			assert(not C.palDue({on=true,available=false}))
			assert(not C.palDue({on=true,available=true,asked=true}))
			assert(not C.palDue({on=true,available=true,session=true})and not C.palDue(nil))
			assert(C.asked({teachMask=Teach.with(0,"inviteAsked")})and not C.asked({teachMask=0})and not C.asked(nil))
			assert(C.menuDue({on=true,available=true})and not C.menuDue({on=false,available=true})and not C.menuDue({on=true}))
		end)
		test("parkAlone: inside a site, nobody else in that site (others elsewhere do not count)",function()
			local siteAt=function(at)return if at.X<100 then "lawn"elseif at.X<200 then "hollow"else nil end
			assert(C.parkAlone(Vector3.new(10,0,0),{},siteAt))
			assert(C.parkAlone(Vector3.new(10,0,0),{Vector3.new(150,0,0),Vector3.new(500,0,0)},siteAt))
			assert(not C.parkAlone(Vector3.new(10,0,0),{Vector3.new(20,0,0)},siteAt))
			assert(not C.parkAlone(Vector3.new(500,0,0),{},siteAt),"outside the park")
			assert(not C.parkAlone(nil,{},siteAt))
		end)
		test("parkTick: ParkAlone s alone and free, then once; company or busy resets the clock",function()
			local st={alone=0}
			local live={on=true,available=true,free=true}
			for _=1,C.ParkAlone/C.Every-1 do assert(C.parkTick(st,true,C.Every,live)==nil)end
			assert(C.parkTick(st,false,C.Every,live)==nil and st.alone==0,"company resets")
			for _=1,C.ParkAlone/C.Every-1 do C.parkTick(st,true,C.Every,live)end
			assert(C.parkTick(st,true,C.Every,live)=="show")
			assert(C.parkTick(st,true,100,live)==nil,"once a session")
			local off={alone=0}
			assert(C.parkTick(off,true,100,{on=false,available=true,free=true})==nil and C.parkTick(off,true,100,{on=true,available=false,free=true})==nil)
		end)
		test("parse: the board attributes are junk-safe; toastKey picks here/away/joined",function()
			local v=C.parse(HttpService:JSONEncode({s=3,n="Sam",here=true,id=77,new=true}))
			assert(v.s==3 and v.n=="Sam"and v.here and v.id==77 and v.new)
			for _,bad in ipairs({nil,"","{","[]",'{"n":"Sam"}',string.rep("x",401),5})do assert(C.parse(bad)==nil)end
			assert(C.parse('{"s":1,"n":""}').n==nil,"an empty name is no name")
			assert(C.toastKey("landing",{here=true})=="invite.land.here"and C.toastKey("landing",{here=false})=="invite.land.away")
			assert(C.toastKey("joined",{})=="invite.land.joined")
		end)
		test("findDue: here only; a new save after graduation; a returning one FindAfter s later",function()
			assert(not C.findDue({here=false,new=true},{graduated=true,inviterHere=true}))
			assert(not C.findDue({here=true,new=true},{graduated=true,inviterHere=false}))
			assert(not C.findDue({here=true,new=true},{graduated=false,since=999,inviterHere=true}))
			assert(C.findDue({here=true,new=true},{graduated=true,since=0,inviterHere=true}))
			assert(not C.findDue({here=true,new=false},{since=C.FindAfter-1,inviterHere=true}))
			assert(C.findDue({here=true,new=false},{since=C.FindAfter,inviterHere=true}))
		end)
		test("trailStops: 30 s, the inviter gone, in a round (Board/Dash) or in the Park",function()
			assert(not C.trailStops({age=1,inviterHere=true,inviterMode="Room"}))
			assert(C.trailStops({age=C.TrailMax,inviterHere=true}))
			assert(C.trailStops({age=1,inviterHere=false}))
			assert(C.trailStops({age=1,inviterHere=true,inviterMode="Board"}))
			assert(C.trailStops({age=1,inviterHere=true,inviterMode="Room",inviterInPark=true}))
		end)
		test("cardSize: the phone card under 900 x 500; both buttons one size",function()
			assert(C.cardSize(800,400)==C.Card.phone and C.cardSize(1280,720)==C.Card.desktop and C.cardSize(nil,nil)==C.Card.phone)
			assert(C.Card.phone.bw*2+12<=C.Card.phone.w and C.Card.desktop.bw*2+12<=C.Card.desktop.w)
		end)

		-- ── The controller ────────────────────────────────────────────────────────────────────────────────────────────
		test("offer 1: ~2 s after the arrival, the card once (marked on show), Invite opens the picker with our options",function()
			local t=rig()
			t.step(1) -- CanSend resolves
			t.c:offerPal("blip")
			t.step(1)
			assert(#t.shown==0,"not before PalDelay")
			t.step(1.5)
			assert(#t.shown==1 and t.shown[1].text=="Show a friend your new pal?"and t.shown[1].go=="Invite"and t.shown[1].later=="Not now")
			assert(#t.marks==1 and t.marks[1]=="inviteAsked","marked on show")
			t.onGo()
			assert(#t.prompts==1 and t.prompts[1].player==t.player)
			local options=t.prompts[1].options
			assert(options.PromptMessage=="Pick a friend to meet your pal!"and Invite.parseLaunch(options.LaunchData)=="pal")
			assert(#t.reports==1 and t.reports[1].stage=="shown"and t.reports[1].where=="pal")
			for _,f in ipairs(t.closedFns)do f(t.player,{11,12})end
			assert(t.reports[2].stage=="sent"and t.reports[2].n==2)
			t.c:offerPal("pip");t.step(5)
			assert(#t.shown==1,"once a session (and the save's bit is sent)")
		end)
		test("offer 1: Not now and the 12 s close; a closed picker reports closed",function()
			local t=rig()
			t.step(1);t.c:offerPal("blip");t.step(3)
			t.onLater()
			assert(t.hidden==1 and #t.prompts==0)
			local u=rig()
			u.step(1);u.c:offerPal("blip");u.step(3)
			u.step(C.PalClose+1)
			assert(u.hidden==1 and #u.prompts==0,"closes itself")
			local w=rig()
			w.step(1)
			assert(w.c:prompt("menu"))
			for _,f in ipairs(w.closedFns)do f(w.player,{})end
			assert(w.reports[2].stage=="closed"and w.reports[2].where=="menu")
			for _,f in ipairs(w.closedFns)do f({UserId=9},{1})end
			assert(#w.reports==2,"another player's close is not mine")
		end)
		test("offer 1: never when asked before, never marked when the invite cannot be sent, nothing with `invite` off",function()
			local t=rig({mask=Teach.with(0,"inviteAsked")})
			t.step(1);t.c:offerPal("blip");t.step(5)
			assert(#t.shown==0 and #t.marks==0)
			local u=rig({canSend=false})
			u.step(1);u.c:offerPal("blip");u.step(5)
			assert(#u.shown==0 and #u.marks==0,"not marked: a later arrival may ask")
			local e=rig({canSendError=true})
			e.step(1);e.c:offerPal("blip");e.step(5)
			assert(#e.shown==0 and not e.c:menuShown(),"an error is no")
			local off=rig({on=false})
			off.step(1);off.c:offerPal("blip");off.step(5)
			assert(#off.shown==0 and #off.marks==0 and not off.c:menuShown()and not off.c:prompt("menu")and #off.prompts==0)
		end)
		test("code review 1: the card closes (as Not now) when the garden stops being free or the switch goes off",function()
			local t=rig()
			t.step(1);t.c:offerPal("blip");t.step(3)
			assert(#t.shown==1 and not t.hidden)
			t.busy=true;t.step(1)
			assert(t.hidden==1 and #t.prompts==0,"a round or a menu took the garden")
			local u=rig()
			u.step(1);u.c:offerPal("blip");u.step(3)
			u.opts.on=false;u.step(1)
			assert(u.hidden==1 and #u.prompts==0,"the switch went off")
			u.opts.on=true;u.c:offerPal("pip");u.step(5)
			assert(#u.shown==1,"never again this session")
		end)
		test("offer 1: waits for a free garden up to PalFree s, then lets this arrival go",function()
			local t=rig()
			t.step(1);t.busy=true;t.c:offerPal("blip");t.step(4)
			assert(#t.shown==0)
			t.busy=false;t.step(1)
			assert(#t.shown==1)
			local u=rig()
			u.step(1);u.busy=true;u.c:offerPal("blip");u.step(C.PalDelay+C.PalFree+2)
			u.busy=false;u.step(2)
			assert(#u.shown==0 and #u.marks==0)
		end)
		test("offer 2: 20 s alone in a park site, a rail line for 10 s (tap prompts `park`), once a session",function()
			local t=rig({me=Vector3.new(10,0,0)})
			t.step(C.ParkAlone-1)
			assert(railText(t,"invite:park")==nil)
			t.step(1.5)
			local line=railText(t,"invite:park")
			assert(line and line.text=="It's quiet today. Invite a friend to play?"and line.duration==C.ParkShow)
			line.activate()
			assert(#t.prompts==1 and Invite.parseLaunch(t.prompts[1].options.LaunchData)=="park")
			t.me=Vector3.new(500,0,0);t.step(1)
			assert(line.cancelled,"gone when the owner leaves")
			t.me=Vector3.new(10,0,0);t.step(60)
			local count=0
			for _,r in ipairs(t.rails)do if r.key=="invite:park"then count+=1 end end
			assert(count==1,"once a session")
			local crowd=rig({me=Vector3.new(10,0,0),others={Vector3.new(20,0,0)}})
			crowd.step(60)
			assert(railText(crowd,"invite:park")==nil)
		end)
		test("menu: the hub's button shows with `invite` on and CanSend; prompt(menu) reports shown",function()
			local t=rig()
			assert(not t.c:menuShown(),"before CanSend answers")
			t.step(1)
			assert(t.c:menuShown())
			assert(t.c:prompt("menu")and t.reports[1].where=="menu")
			assert(not t.c:prompt("menu"),"a double tap within 1 s is one prompt")
			assert(not t.c:prompt("daily"),"unknown places refused")
		end)
		test("landing: each `s` once, when the garden is free; the inviter's joined line; no name says A friend",function()
			local t=rig({inviterHere=true})
			t.busy=true
			t.set("InviteLanding",HttpService:JSONEncode({s=1,n="Sam",here=true,id=77,new=false}))
			t.step(2)
			assert(railText(t,"invite:landing:1")==nil,"never over a busy garden")
			t.busy=false;t.step(1)
			assert(railText(t,"invite:landing:1").text=="Sam invited you! They're here in the garden.")
			t.set("InviteLanding",HttpService:JSONEncode({s=1,n="Sam",here=true,id=77,new=false}))
			t.step(1)
			local count=0
			for _,r in ipairs(t.rails)do if r.key=="invite:landing:1"then count+=1 end end
			assert(count==1,"the same s once")
			t.set("InviteJoined",HttpService:JSONEncode({s=2,n="Lee"}))
			t.step(1)
			assert(railText(t,"invite:joined:2").text=="Lee is here! They came from your invite.")
			t.set("InviteLanding",HttpService:JSONEncode({s=3,here=false}))
			t.step(1)
			assert(railText(t,"invite:landing:3").text=="A friend invited you. Welcome!")
			local off=rig({on=false})
			off.set("InviteLanding",HttpService:JSONEncode({s=1,n="Sam",here=true,id=77}))
			off.step(3)
			assert(#off.rails==0,"`invite` off: nothing")
		end)
		test("find: a returning invitee's Find line 5 s after the toast, once; a tap starts the trail; the trail stops",function()
			local t=rig({inviterHere=true})
			t.set("InviteLanding",HttpService:JSONEncode({s=1,n="Sam",here=true,id=77,new=false}))
			t.step(1)
			assert(railText(t,"invite:find")==nil)
			t.step(C.FindAfter+1)
			local find=railText(t,"invite:find")
			assert(find and find.text=="Find Sam"and find.duration==C.FindShow)
			t.step(30)
			local count=0
			for _,r in ipairs(t.rails)do if r.key=="invite:find"then count+=1 end end
			assert(count==1,"no repeat")
			assert(find.activate()==true and #t.trails==1 and t.trails[1].name=="Sam"and t.trails[1].arrive==C.TrailArrive)
			t.step(1)
			assert(not t.stopped)
			t.inviterMode="Board";t.step(1)
			assert(t.stopped==1,"the inviter went into a round")
		end)
		test("find: a new save only after graduation; never when the inviter is away",function()
			local t=rig({inviterHere=true})
			t.set("InviteLanding",HttpService:JSONEncode({s=1,n="Sam",here=true,id=77,new=true}))
			t.step(20)
			assert(railText(t,"invite:find")==nil,"in the course")
			t.mask=Teach.with(0,"done");t.step(1)
			assert(railText(t,"invite:find"))
			local away=rig({inviterHere=false})
			away.set("InviteLanding",HttpService:JSONEncode({s=1,n="Sam",here=true,id=77,new=false}))
			away.step(20)
			assert(railText(away,"invite:find")==nil)
		end)

		-- ── DailyBeat ─────────────────────────────────────────────────────────────────────────────────────────────────
		test("Beat.line: the lowest friend score above mine; the top with no score; nil when I'm top or no friends",function()
			local list={{u=5,n="Me",s=1200},{u=7,n="Sam",s=1950},{u=8,n="Ava",s=1500},{u=9,n="Lo",s=900}}
			local line=Beat.line(list,5)
			assert(line.name=="Ava"and line.score==1500)
			assert(Beat.line(list,5,1600).name=="Sam","myBest wins over the list")
			assert(Beat.line({{u=5,n="Me",s=3000},{u=7,n="Sam",s=1950}},5)==nil,"top: nothing")
			assert(Beat.line({{u=7,n="Sam",s=1950},{u=8,n="Ava",s=1500}},5).name=="Sam","no score of mine: the top")
			assert(Beat.line({{u=5,n="Me",s=10}},5)==nil and Beat.line({},5)==nil and Beat.line(nil,5)==nil and Beat.line("x",5)==nil)
			assert(Beat.line({{u=7,n="",s=50},{u=8,s=60},{u=9,n="Ok",s=0/0},"junk"},5)==nil,"junk rows skipped")
		end)
		test("Beat.text: thousands separators, names cut at 12 with an ellipsis",function()
			assert(Beat.thousands(1950)=="1,950"and Beat.thousands(1234567)=="1,234,567"and Beat.thousands(12)=="12"and Beat.thousands(-3)=="0")
			assert(Beat.shortName("Sam")=="Sam"and Beat.shortName("Abcdefghijkl")=="Abcdefghijkl")
			assert(Beat.shortName("Abcdefghijklm")=="Abcdefghijkl…")
			assert(Beat.text({name="Sam",score=1950})=="Beat Sam: 1,950"and Beat.text(nil)==nil)
		end)
	end)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
