-- Slice N1 (artifacts/qa-2026-12-15-beta89/SLICE-N1-PLAN.md; Spencer's beta (89) notes 1, 2, 5), the server and shared
-- parts:
--   TestReply     the words (every owner command's real first word, from each parse), the classification (known,
--                 unknown, Roblox's own, plain chat), claim then done / refused / unclaimed / still running / never
--                 answered, the switch path with its readback (a gate that keeps it off says so), the formatting
--   AliveConfig   the publisher's readback (the resolved values as published, per feature or all)
--   InviteHost    command's `say` gets its warn lines (the owner's reply)
--   Onboard       `gifthere` defaults OFF; "Egg time!" rides `gifts` and `corner` (eggTimeOn, TeachMarks' latches) and
--                 stays due with `gifthere` off
-- Offline: DASH_SPECS="SliceN1Server" python scripts/run_dash_server_specs.py
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Reply=require(server.TestReply)
	local Onboard=require(Shared.Onboard)
	local Teach=require(Shared.TeachMarks)
	local Places=require(Shared.Places)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	-- A fake clock for deps.delay: run(s) fires every timer due by then, in order.
	local function clock()
		local c={now=0,timers={},sent={}}
		c.deps={send=function(text)table.insert(c.sent,text)end,delay=function(s,fn)table.insert(c.timers,{at=c.now+s,fn=fn})end,warn=function()end}
		function c.run(s)
			local stop=c.now+s
			while true do
				table.sort(c.timers,function(a,b)return a.at<b.at end)
				local t=c.timers[1]
				if not t or t.at>stop then break end
				table.remove(c.timers,1);c.now=t.at;t.fn()
			end
			c.now=stop
		end
		c.reply=Reply.new(c.deps)
		return c
	end

	-- ── The words ───────────────────────────────────────────────────────────────────────────────────────────────────
	test("words: every owner command's first word, read from its own parse (and only those)",function()
		local samples={
			{"/alive all on",require(server.AliveConfig).parse},{"/levels on",require(server.LevelsConfig).parse},
			{"/dash prizes off",require(server.DashConfig).parse},{"/aero lime",require(server.AeroConfig).parse},
			{"/todo tips on",require(server.ThingsConfig).parse},{"/onboard invite on",require(server.OnboardConfig).parse},
			{"/feel all clear",require(server.WorldFeelConfig).parse},{"/bounds off",require(server.IslandBoundsConfig).parse},
			{"/finds on",require(server.FindsConfig).parse},{"/welcomesim testers",require(server.WelcomeSimConfig).parse},
			{"/thisweek on",require(server.ThisWeekConfig).parse},{"/rack all on",require(server.RackConfig).parse},
			{"/hour at 360",require(server.GardenHourConfig).parse},{"/catchup on",require(server.CatchupConfig).parse},
			{"/rarehatch on",require(server.HatchAnnounceConfig).parse},{"/hush on",require(server.HushConfig).parse},
			{"/tier on",require(server.TierConfig).parse},{"/tierpets off",require(server.TierPetsConfig).parse},
			{"/scale 0.75",require(server.PlayerScaleConfig).parse},{"/petscale 1.2",require(server.PetScaleConfig).parse},
			{"/den on",require(server.DenConfig).parse},{"/netsim 200 20 1",require(Shared.DeckNetSim).command},
			{"/freshsave",require(server.FreshSave).parse},{"/unlockall",require(server.TestUnlock).parse},
			{"/dailyegg bank",require(server.DeckDailyEggState).parse},{"/invite from 88",require(server.InviteState).parse},
			{"/days 2",require(server.DaysState).parse},
			{"/grow 7",require(server.GrowState).parse}, -- slice G2
			{"/moment sneeze",require(server.GardenMoments).parse}, -- slice M1
			{"/palcard",require(server.PalCard).parse}, -- retention slice 12a
			{"/away 5",require(server.AwayState).parse}, -- retention slice 9
			{"/together reset",require(server.TogetherState).parse}, -- retention slice 14
			{"/ping due",require(server.PingState).parse}, -- retention slice 8
			{"/treat reset",require(server.TreatState).parse}, -- retention slice 11 v1
			{"/mail claim",require(server.MailHost).parse}, -- retention slice 10: the Mailbox's tests
			{"/wish",require(server.FindsHost).parseWish}, -- batch 2 lane B: the wishing star
			{"/golden",require(server.GuestDirector).parseGolden}, -- batch 2 lane B: the golden guest
			{"/pot seeds 3",require(server.PotState).parse}, -- batch 2 lane A: the sprout pot
			{"/pals back",require(server.PalGone).parse}, -- batch 2 lane A: pet slots part A
			{"/rarelook",require(server.TopupTests).parse}, -- batch 2 lane C: the rare look's readout
			{"/level speed 99",require(server.TopupTests).parse}, -- batch 2 lane C: a stat at a level
			{"/levels topup on",require(server.LevelsConfig).Topup.parse}, -- batch 2 lane C: the level top-up's switch
			{"/store hatch3 on",require(server.StoreConfig).parse}, -- batch 2 lane C: the Hatch x3 listing switch
			{"/clip list",require(Shared.ClipShots).parse}, -- clip director v1: the owner's /clip
			{"/stars 500",function(m)return string.match(m,"^%s*/stars%s+(%d+)%s*$")end},
			{"/nest ready",function(m)return string.match(m,"^/nest%s+ready%s*$")end},
		}
		local seen={}
		for _,row in ipairs(samples)do
			assert(row[2](row[1])~=nil,row[1].." parses")
			local kind,word=Reply.classify(row[1])
			assert(kind=="known",row[1].." is known");seen[word]=true
		end
		for word in pairs(Reply.Words)do assert(seen[word],"/"..word.." has a parse in this build")end
		assert(Reply.classify("/playerscale 0.8")=="unknown","PlayerScale's word is /scale")
	end)
	test("classify: known (any case), unknown, Roblox's own, plain chat",function()
		assert(Reply.classify("/Onboard INVITE on")=="known"and select(2,Reply.classify("  /DAYS 2"))=="days")
		local kind,word=Reply.classify("/foo bar");assert(kind=="unknown"and word=="foo")
		for _,m in ipairs({"/e dance","/emote wave","/w Sam hi","/whisper Sam hi","/mute Sam","/unmute Sam","/help","/console","/t hi","/team hi"})do
			assert(Reply.classify(m)=="roblox",m)
		end
		assert(Reply.classify("hello")==nil and Reply.classify("/")==nil and Reply.classify("  ")==nil and Reply.classify(nil)==nil)
		assert(Reply.unknown("foo")=="Not a test command: /foo")
	end)

	-- ── The flow ────────────────────────────────────────────────────────────────────────────────────────────────────
	test("flow: a claim answered at once is said once; nothing more at the verdict",function()
		local c=clock()
		c.reply.heard("/onboard invite on")
		local token=c.reply.claim("/onboard invite on")
		token.done("invite: on (this server)")
		assert(#c.sent==1 and c.sent[1]=="invite: on (this server)")
		c.run(2);assert(#c.sent==1,"no second line")
		token.done("again");assert(#c.sent==1,"a token answers once")
	end)
	test("flow: claimed then refused -> not done (why) at the verdict; unclaimed known -> not done (not understood)",function()
		local c=clock()
		c.reply.heard("/onboard nope on");c.run(.5);assert(#c.sent==0,"nothing before Wait")
		c.run(.6);assert(c.sent[1]=="/onboard nope on: not done (not understood)")
		c.reply.heard("  /stars 50  ")
		assert(c.reply.run("  /stars 50  ",true,function(token)token.refuse("busy, try again")end))
		assert(#c.sent==1,"a refusal waits for the verdict")
		c.run(1.1);assert(c.sent[2]=="/stars 50: not done (busy, try again)")
		-- an error inside the handler refuses with it
		c.reply.heard("/days 2")
		c.reply.run("/days 2",2,function()error("boom",0)end)
		c.run(1.1);assert(c.sent[3]=="/days 2: not done (boom)")
		-- a handler that returns without an answer: not done, no reason
		c.reply.heard("/den on");c.reply.run("/den on",true,function()end)
		c.run(1.1);assert(c.sent[4]=="/den on: not done")
	end)
	test("flow: unknown -> Not a test command; Roblox's own and plain chat -> nothing",function()
		local c=clock()
		c.reply.heard("/foo");c.reply.heard("/e dance");c.reply.heard("hi all");c.reply.heard("/w Sam hi")
		c.run(1.1)
		assert(#c.sent==1 and c.sent[1]=="Not a test command: /foo")
	end)
	test("flow: a claim still running at the verdict waits for its answer; never answered: not done (no answer)",function()
		local c=clock()
		c.reply.heard("/unlockall")
		local token=c.reply.claim("/unlockall")
		c.run(5);assert(#c.sent==0,"still running: no verdict yet")
		token.done("[TestUnlock] unlocked: ...");assert(c.sent[1]=="[TestUnlock] unlocked: ...")
		c.run(60);assert(#c.sent==1)
		local d=clock()
		d.reply.heard("/freshsave");local t2=d.reply.claim("/freshsave")
		d.run(5);t2.refuse("Throttled");assert(d.sent[1]=="/freshsave: not done (Throttled)","a late refusal is said at once")
		local e=clock()
		e.reply.heard("/dailyegg");e.reply.claim("/dailyegg")
		e.run(Reply.Wait+Reply.Late+.1);assert(e.sent[1]=="/dailyegg: not done (no answer)")
		-- two handlers on one word (/finds on and /finds now's parse): one answer wins
		local f=clock()
		f.reply.heard("/finds now");f.reply.run("/finds now",false,function()error("never")end)
		f.reply.run("/finds now",true,function(token)token.done("finds now: one placed near you")end)
		f.run(2);assert(#f.sent==1 and f.sent[1]=="finds now: one placed near you")
	end)

	-- ── The switch path and the readback ───────────────────────────────────────────────────────────────────────────
	test("switch: accepted -> the values as resolved (read back); refused -> not done (not in this build); not parsed: no claim",function()
		local c=clock()
		local attrs={}
		local Publisher=require(server.AliveConfig)
		-- a switch whose gate keeps `invite` off whatever the override says (the ceiling false for it)
		local gate={follow=true,invite=false}
		local config=Publisher.new({switch={Features={"follow","invite"},attribute=function(f)return "T_"..f end,key=function(f)return "t_"..f end,
			resolve=function(f,value,override)if not gate[f]then return false end;if type(override)=="boolean"then return override end;return value~=false end},
			set=function(name,value)attrs[name]=value end,get=function(name)return attrs[name]end,ceiling=function()return true end,
			wait=function()end,spawn=function()end,now=function()return 0 end,warn=function()end,service=function()error("no")end})
		local fake={parse=function(m)local f,v=string.match(m,"^/onboard (%a+) (%a+)$");return f and{features={f},value=v=="on"}or nil end}
		fake.command=function(m)local p=fake.parse(m);config.overrides[p.features[1]]=p.value;config.publish();return true end
		fake.readback=config.readback
		c.reply.heard("/onboard follow off");assert(c.reply.switch("/onboard follow off",fake))
		assert(c.sent[1]=="follow: off (this server)")
		c.reply.heard("/onboard invite on");c.reply.switch("/onboard invite on",fake)
		assert(c.sent[2]=="invite: off (this server)","the gate keeps it off and says so")
		local all=config.readback(nil);assert(#all==2 and all[1][1]=="follow"and all[2][2]==false,"nil: every feature")
		local refusing={parse=function()return{value=true}end,command=function()return false end}
		c.reply.heard("/tier on");c.reply.switch("/tier on",refusing);c.run(1.1)
		assert(c.sent[3]=="/tier on: not done (not in this build)")
		assert(c.reply.switch("hello",fake)==false,"not parsed: not claimed")
	end)
	test("readback: on/off/unset/numbers, many counted with the off ones named; featuresOf",function()
		assert(Reply.readback({{"invite",true}})=="invite: on (this server)")
		assert(Reply.readback({{"scale",.75},{"x",nil}})=="scale: 0.75, x: unset (this server)")
		assert(Reply.value(1)=="1"and Reply.value(0)=="0"and Reply.value(.5)=="0.5"and Reply.value("testers")=="testers")
		local rows={}
		for i=1,6 do table.insert(rows,{"f"..i,i~=3})end
		assert(Reply.readback(rows)=="all: 5 on, 1 off (off: f3) (this server)")
		assert(Reply.readback(nil)=="done (this server)")
		assert(Reply.featuresOf({features={"a","b"}})[2]=="b"and Reply.featuresOf({feature="race"})[1]=="race"and Reply.featuresOf({value=true})==nil)
		assert(Reply.notDone(string.rep("x",300),nil)==string.rep("x",Reply.Max).."...: not done")
	end)
	test("the real configs answer through readback: OnboardConfig, LevelsConfig, PlayerScaleConfig, PetScaleConfig",function()
		for _,name in ipairs({"AliveConfig","LevelsConfig","DashConfig","AeroConfig","ThingsConfig","OnboardConfig","WorldFeelConfig","IslandBoundsConfig",
			"FindsConfig","WelcomeSimConfig","ThisWeekConfig","RackConfig","GardenHourConfig","CatchupConfig","HatchAnnounceConfig","HushConfig","TierConfig",
			"TierPetsConfig","PlayerScaleConfig","PetScaleConfig","DenConfig"})do
			local config=require(server[name])
			assert(type(config.parse)=="function"and type(config.command)=="function"and type(config.readback)=="function",name)
			assert(type(config.readback(nil))=="table",name.." reads back")
		end
		local rows=require(server.OnboardConfig).readback({"invite"})
		assert(#rows==1 and rows[1][1]=="invite")
	end)
	test("InviteHost: command's say gets its warn lines (the owner's reply)",function()
		local Host=require(server.InviteHost)
		local said={}
		local ok=Host.command({d={env={place=Places.Beta,studio=false}}},{player={UserId=5}},"/invite from 0",function(t)table.insert(said,t)end)
		assert(ok==false and said[1]=="[Invite] /invite from: no such player")
		assert(Host.command({d={env={place=Places.Live,studio=true}}},{player={UserId=5}},"/invite from 0",function(t)table.insert(said,t)end)==false and #said==1,
			"never the live place")
	end)

	-- ── The first gift and Egg time! ───────────────────────────────────────────────────────────────────────────────
	local ON={flags={OnboardingV3=true},studio=true}
	local function env(extra)local e=table.clone(ON);for k,v in pairs(extra or {})do e[k]=v end;return e end
	test("gifthere: defaults OFF (missing or malformed); an explicit true still turns the hop on",function()
		assert(Onboard.Defaults.gifthere==false)
		assert(Onboard.resolve(nil,nil,true,"gifthere")==false and Onboard.resolve("yes",nil,true,"gifthere")==false)
		assert(Onboard.resolve(true,nil,true,"gifthere")==true and Onboard.resolve(nil,true,true,"gifthere")==true)
		Onboard.inject(env())
		assert(not Onboard.on("gifthere")and not Onboard.giftHereOn(),"off with no value")
		Onboard.inject(env({gifthere=true}))
		assert(Onboard.giftHereOn())
		Onboard.inject(nil)
	end)
	test("Egg time!: its own gate (gifts and corner), open with gifthere off; TeachMarks' latches follow it",function()
		Onboard.inject(env())
		assert(Onboard.eggTimeOn()and not Onboard.giftHereOn(),"gifthere off, Egg time! on")
		assert(Teach.AfterDone.eggTime=="eggtime"and Teach.AfterDone.eggTimeParked=="eggtime")
		assert(Teach.afterDoneOpen("eggTime")and Teach.afterDoneOpen("eggTimeParked"))
		Onboard.inject(env({gifts=false}))
		assert(not Onboard.eggTimeOn()and not Teach.afterDoneOpen("eggTime"),"no gift chain")
		Onboard.inject(env({corner=false}))
		assert(not Onboard.eggTimeOn()and not Teach.afterDoneOpen("eggTimeParked"),"no egg corner")
		Onboard.inject(nil)
	end)
	return {passed=#cases,cases=cases}
end
