-- Slice N1 (artifacts/qa-2026-12-15-beta89/SLICE-N1-PLAN.md, FABLE-CALLS.md Job 1), the client parts, fake deps only:
--   GiftChain       `gifthere` off: the first gift is "Come with me!" over the Bear (never the machine), "Over here!" (the
--                   head only, with the hop) when the player does not follow, never while they head there; at the machine
--                   "Open the egg machine!"; the Bear unable to lead: the old words over the machine; "Egg time!" still
--                   due on its own gate with `gifthere` off
--   GiftBearRun     `anywhere` as a function (the run from where the petting ended, outside the plaza); able()
--   PetCome         the dock key hidden (Come.DockKey false) while the edge key still shows and calls
--   TestReplyClient the line (prefix, cap), chat then legacy then the rail
--   UICopy          the three new words within Fable's limits; the Paint gift's words untouched
-- Offline: DASH_SPECS="SliceN1" python scripts/run_dash_server_specs.py
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Chain=require(client.GiftChain)
	local Run=require(client.GiftBearRun)
	local Come=require(client.PetCome)
	local ReplyClient=require(client.TestReplyClient)
	local Copy=require(Shared.UICopy)
	local Coach=require(Shared.CoachMarks)
	local Teach=require(Shared.TeachMarks)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	-- The chain on fake deps (Retention3's rig): o.giftHere (default false here), o.come, o.pullOn, o.dist.
	local function rig(state,o)
		o=o or {}
		local r={state=state,now=0,dist=o.dist or 60,shown=false,hops=0,leads={},shops={},teachMask=0,shopOpen=false}
		r.chain=Chain.new({state=function()return r.state end,clock=function()return r.now end,gate=function()return nil end,
			busy=function()return false end,near=function(range)return r.dist<=(range or Chain.Near)end,distance=function()return r.dist end,
			bubble={set=function(v,h,s,look)r.shown=v==true;if v then r.head,r.sub,r.look=h,s,look end end,hop=function()r.hops+=1 end},
			openShop=function(kind)table.insert(r.shops,kind)end,teach=function()return true end,order3=function()return true end,
			deckNext=function()return false end,ribbon=function()end,row=function()end,lead=function(t)table.insert(r.leads,t)end,
			crank=function()end,replay=function()end,refused=function()end,mask=function()return Coach.with(0,"needHi")end,
			park=function()return true end,pet=function()return "pip"end,hiAllowed=function()return true end,
			teachMask=function()return r.teachMask end,shopOpen=function()return r.shopOpen end,
			giftHere=function()return o.giftHere==true end,pullOn=function()return o.pullOn~=false end,
			come=if o.come==nil then nil else function()return o.come end,
			hop=function()return true end,free=function()return true end,
			latch=function(id)r.teachMask=bit32.bor(r.teachMask,2^Teach.Bits[id])end,pullIntro=function()end,hello=function()end,cheer=function()end})
		function r.run(seconds,step)
			local t=0
			while t<seconds-1e-9 do r.now+=.1;t+=.1;if step then step(r)end;r.chain:step(r.now)end
		end
		return r
	end
	local function giftState()
		return {gifts={owed=true,granted={},ready="outfit",outfit="sunhat"},inventoryMask=1,coachMask=Coach.with(0,"needHi"),
			stats={rounds=0},toyUnlocks={},nectar=0,totalWins=0,teachMask=0,lastPetAward={id="a"}}
	end

	-- ── The first gift: "Come with me!" ─────────────────────────────────────────────────────────────────────────────
	test("come: gifthere off: Come with me! over the Bear (never the machine), locked, the run wanted; no hop on a tap",function()
		local r=rig(giftState())
		r.run(1)
		local a=r.chain.active
		assert(a and a.step=="outfit"and a.come==true and Chain.comes(a,r.chain:read()))
		assert(r.shown and r.head=="onbGift.lead"and r.sub=="onbGift.leadSub","the lead's words")
		assert(r.look.machine==false and r.look.locked==true,"over the running Bear, no x")
		assert(Chain.runWanted(a),"GiftBearRun runs it")
		r.chain:tap();assert(r.leads[1]=="Eggs"and r.chain.active.phase=="leading","a tap leads (the prints), never a hop")
		r.run(.2);assert(r.shown and r.head=="onbGift.lead"and r.look.machine==false,"leading: still over the Bear")
	end)
	test("come: not following -> Over here! (the head only) with the hop, every LockedNudge s; following never nudges",function()
		local r=rig(giftState())
		r.run(1);r.run(Chain.NudgeAfter)
		assert(r.chain.active.phase=="nudged"and r.hops==1)
		assert(r.head=="onbGift.leadNudge"and r.sub=="onbGift.leadSub","the sub-line stays")
		r.run(Chain.LockedNudge+.2);assert(r.hops==2 and r.chain.active~=nil,"locked: hops again, never parked")
		-- heading there: the headline goes back, no more hops while they come
		local before=r.hops
		r.run(10,function(x)x.dist-=.2 end) -- 2 studs a second, 60 to 40
		assert(r.head=="onbGift.lead"and r.hops==before,"following: Come with me!, the clock stands still")
		local f=rig(giftState())
		f.run(1);f.run(20,function(x)x.dist-=.15 end) -- 60 to 30
		assert(f.chain.active.phase=="invited"and f.hops==0,"a player who follows from the start is never nudged")
	end)
	test("come: at the machine (Near) the existing Open the egg machine! / Your free egg is inside",function()
		local r=rig(giftState())
		r.run(1);r.dist=Chain.Near;r.run(.2)
		assert(r.head=="onbGift.atMachine"and r.sub=="onbGift.atMachineSub")
		r.chain:tap();assert(#r.shops==1,"a tap there opens the shop on the free egg")
	end)
	test("come: the Bear cannot lead (deps.come false) -> the old words over the machine; gifthere on -> the hop path",function()
		local r=rig(giftState(),{come=false})
		r.run(1)
		assert(r.chain.active.come==false and r.head=="onbGift.paint"and r.sub=="onbGift.paintSub"and r.look.machine==true)
		local h=rig(giftState(),{giftHere=true})
		h.run(1)
		assert(h.chain.active.come==false and h.sub=="onbGift.hereSub"and h.look.machine==false,"gifthere on: today's hop bubble")
		assert(not Chain.comes({step="toy",gift="toy",locked=true},{giftHere=false}),"only the first gift")
		assert(not Chain.comes({step="outfit",gift="outfit",locked=false},{giftHere=false}),"only the course's locked gift")
		assert(Chain.bubbleOptions({step="outfit",gift="outfit",locked=true,come=true}).machine==false)
		local w1,s1=Chain.comeWords(true,true);local w2=Chain.comeWords(true,false)
		assert(w1=="onbGift.lead"and s1=="onbGift.leadSub"and w2=="onbGift.leadNudge")
	end)
	test("Egg time!: still due with gifthere off (gifts and corner on: pullOn); off on its own gate",function()
		local DONE=2^16
		local st={gifts={owed=true,granted={outfit=true}},teachMask=DONE,nectar=500,stats={starsSpent=0,rounds=3},totalWins=0,toyUnlocks={},inventoryMask=1}
		local f=Chain.facts(st,{teach=true,giftHere=false,pullOn=true,park=true})
		assert(Chain.pullDue(f)and Chain.next(f)=="pull","gifthere off: due")
		assert(not Chain.pullDue(Chain.facts(st,{teach=true,giftHere=true,pullOn=false,park=true})),"its gate off: not due, gifthere or not")
		local r=rig(st,{giftHere=false})
		r.run(Chain.PullAfter+.5)
		assert(r.chain.active and r.chain.active.step=="pull","the chain offers it")
	end)

	-- ── GiftBearRun ────────────────────────────────────────────────────────────────────────────────────────────────
	test("GiftBearRun: anywhere as a function starts the run outside the plaza; false keeps the plaza test; able()",function()
		local hub=Vector3.new(0,0,0)
		local function runner(any,on)
			local sent={}
			local run=Run.new({on=function()return on~=false end,want=function()return true end,anywhere=any,
				root=function()return Vector3.new(200,0,0)end,pet=function()return Vector3.new(190,0,0)end,hub=function()return hub end,
				spot=function()return Vector3.new(10,0,0)end,actor=function()return nil end,send=function(b)table.insert(sent,b)end,busy=function()return false end})
			return run,sent
		end
		local run,sent=runner(function()return true end)
		run:step(0);assert(#sent==1 and sent[1].kind=="start"and sent[1].to=="machine","from where the petting ended")
		assert(run:able())
		local still,none=runner(function()return false end)
		still:step(0);assert(#none==0 and still.state=="idle","outside the plaza: no run")
		local static,s2=runner(true);static:step(0);assert(#s2==1,"anywhere=true still works (Egg time!'s run)")
		local off=runner(function()return true end,false);assert(not off:able(),"the lead switch off")
		local gave=runner(function()return true end);gave.retryAt=math.huge;assert(not gave:able(),"given up this session")
	end)

	-- ── The whistle ────────────────────────────────────────────────────────────────────────────────────────────────
	test("whistle: the dock key stays hidden while the edge key still shows (and calls)",function()
		assert(Come.DockKey==false)
		local progress=Instance.new("Folder");progress:SetAttribute("ComeReady",true)
		local c=Come.new({build=false,on=function()return true end,progress=progress,clock=function()return 0 end,roam=function()return true end,
			pet=function()return{origin=Vector3.new(0,4,0)}end,actor=function()return{action="follow"}end,trailChip=function()return false end,
			remote={FireServer=function()end},audio={play=function()return true end}})
		local function gui()return{Visible=true,Position=nil,Color=nil,ImageColor3=nil,BackgroundColor3=nil,Scale=1}end
		c.key=gui();c.edgeKey=gui();c.edgeKey.Visible=false;c.pointer=gui();c.edgeRing=gui();c.edgeHeart=gui();c.edgeScale=gui()
		-- my pet off screen (to the right)
		local camera={ViewportSize=Vector2.new(800,600),WorldToViewportPoint=function()return Vector3.new(1200,300,10)end}
		c:step(.1,camera)
		assert(c.key.Visible==false,"the dock key hidden")
		assert(c.edgeKey.Visible==true and c.pointer.Visible==true,"the edge key shows")
		-- on screen: no edge key, the dock key still hidden
		camera.WorldToViewportPoint=function()return Vector3.new(400,300,10)end
		c:step(.1,camera);assert(c.key.Visible==false and c.edgeKey.Visible==false)
		assert(c:call("edge")==true,"the edge key's tap still calls")
	end)

	-- ── The test reply's line ──────────────────────────────────────────────────────────────────────────────────────
	test("TestReplyClient: prefixed and capped; chat first, then legacy, then the rail",function()
		assert(ReplyClient.Remote=="TestReply")
		assert(ReplyClient.line("invite: on (this server)")=="[Test] invite: on (this server)")
		assert(ReplyClient.line("")==nil and ReplyClient.line(nil)==nil and ReplyClient.line(5)==nil)
		assert(#ReplyClient.line(string.rep("x",400))==#ReplyClient.Prefix+ReplyClient.Max+3)
		local got={}
		local function deps(chat,legacy,rail)
			return {print=function()end,chat=function(t,c)table.insert(got,{"chat",t,c});return chat end,
				legacy=function(t)table.insert(got,{"legacy",t});return legacy end,
				rail=if rail then{enqueue=function(_,key,o)table.insert(got,{"rail",o.text})end}else nil,owner=if rail then{}else nil}
		end
		assert(ReplyClient.post("a",deps(true,true,true))=="chat"and got[1][2]=="[Test] a"and got[1][3]==ReplyClient.Colour)
		got={};assert(ReplyClient.post("b",deps(false,true,true))=="legacy"and got[2][1]=="legacy","no RBXGeneral / legacy chat")
		got={};assert(ReplyClient.post("c",deps(false,false,true))=="rail"and got[3][2]=="[Test] c","no chat at all: the rail")
		got={};assert(ReplyClient.post("d",deps(false,false,false))==nil)
	end)

	-- ── The words ──────────────────────────────────────────────────────────────────────────────────────────────────
	test("UICopy: Come with me! / A gift at the egg machine! / Over here! within Fable's limits; the Paint gift's words kept",function()
		assert(Copy.get("onbGift.lead")=="Come with me!"and #Copy.get("onbGift.lead")<=16)
		assert(Copy.get("onbGift.leadSub")=="A gift at the egg machine!"and #Copy.get("onbGift.leadSub")<=28)
		assert(Copy.get("onbGift.leadNudge")=="Over here!"and #Copy.get("onbGift.leadNudge")<=16)
		assert(Copy.get("onbGift.paint")=="A gift for you!"and Copy.get("onbGift.atMachine")=="Open the egg machine!")
		for _,key in ipairs({"onbGift.lead","onbGift.leadSub","onbGift.leadNudge"})do
			assert(not string.find(string.lower(Copy.get(key)),"tap"),"never reads as a button")
		end
	end)
	return {passed=#cases,cases=cases}
end
