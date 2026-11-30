-- Beta (65) rows 2 and 3 (artifacts/qa-2026-11-30-beta65/FEEDBACK.md). Fake deps only:
--   * row 2 (Spencer: "A gift for you! Free egg at the machine should be above the bear until the player enters the
--     plaza where it moves to above the egg machine"): EggCorner.inPlaza's edge (in at Plaza, out past PlazaLeave),
--     GiftBubble over the Bear out of the plaza, over the machine in it, gliding between, back over the Bear on leaving;
--     no root() dep keeps beta 64 (always the machine); Reduced Motion snaps
--   * row 3 (Spencer: "The bonus egg notification should be clickable (i didn't check if it is) to explain the bonus
--     egg again like the onboarding card"): the nest's rail ticket opens the Bonus Egg card (deps.help); ready, that
--     card's key is Hatch; the Show me trail only when the card cannot open
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.Beta65Onboard)(PlayerScripts.Client).
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Corner=require(Shared.EggCorner)
	local Layout=require(Shared.HollowWorldLayout)
	local Bubble=require(client.GiftBubble)
	local Run=require(client.GiftBearRun)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b,eps)return(a-b).Magnitude<=(eps or 1e-3)end
	local HUB=Layout.Hub
	local function at(d)return HUB+Vector3.new(d,0,0)end

	test("row 2 pure: the plaza's edge has hysteresis: in at Plaza, out only past PlazaLeave",function()
		assert(Corner.Plaza==18 and Corner.PlazaLeave>Corner.Plaza,"in at 18, out past "..Corner.PlazaLeave)
		assert(Corner.inPlaza(at(17.9),HUB,false)and not Corner.inPlaza(at(18.5),HUB,false),"coming in: 18")
		assert(Corner.inPlaza(at(21.9),HUB,true)and not Corner.inPlaza(at(Corner.PlazaLeave+.1),HUB,true),"going out: 22")
		assert(not Corner.inPlaza(nil,HUB,true)and not Corner.inPlaza(at(1),nil,true),"no player or no hub: out")
		assert(Corner.inPlaza(at(5)+Vector3.new(0,40,0),HUB,false),"flat: height does not count")
		-- a walk out and back along the edge: one change each way, never a flicker on the line
		local walk={25,20,18,18.4,17.9,19,21,21.9,20.5,22.1,21,19,18.2,17.5}
		local want={false,false,true,true,true,true,true,true,true,false,false,false,false,true}
		local was,changes=false,0
		for i,d in ipairs(walk)do
			local now=Corner.inPlaza(at(d),HUB,was)
			assert(now==want[i],"step "..i.." at "..d..": "..tostring(now))
			if now~=was then changes+=1 end
			was=now
		end
		assert(changes==3,"in, out, in: "..changes)
		assert(Run.inPlaza(at(17),HUB)and not Run.inPlaza(at(19),HUB),"GiftBearRun's test is the same (in at 18)")
		assert(Run.inPlaza(at(21),HUB,true),"and holds like the bubble's")
	end)

	test("row 2 pure: over the machine only wanted, in the plaza and with its point; the glide eases out to 1",function()
		local p=Vector3.new(1,2,3)
		assert(Bubble.overMachine(true,true,p))
		assert(not Bubble.overMachine(true,false,p),"out of the plaza: over the Bear")
		assert(not Bubble.overMachine(false,true,p),"not a machine bubble")
		assert(not Bubble.overMachine(true,true,nil),"no machine: over the Bear")
		assert(Bubble.glideK(0)==0 and Bubble.glideK(Bubble.Glide)==1 and Bubble.glideK(Bubble.Glide*3)==1 and Bubble.glideK(-1)==0)
		assert(Bubble.glideK(Bubble.Glide/2)>.5,"eased out: past halfway at half time")
		local last=0
		for i=1,10 do local k=Bubble.glideK(Bubble.Glide*i/10);assert(k>=last);last=k end
		assert(Bubble.Glide>0 and Bubble.Glide<=.6,"a short hand-off")
	end)

	-- A GiftBubble with fake points: the Bear stands at BEAR (out by the arch), the machine's point is MACHINE.
	local BEAR=at(30)
	local MACHINE=Corner.Spot+Vector3.new(0,9,0)
	local function rig(over)
		local r={root=at(30),still=false,machinePoint=MACHINE}
		local options={parent=Instance.new("Folder"),origin=function()return BEAR end,text=function(k)return k end,
			reduced=function()return r.still end,hidden=function()return false end,
			machine=function()return r.machinePoint end,root=function()return r.root end,hub=function()return HUB end}
		for k,v in pairs(over or {})do options[k]=v end
		r.bubble=Bubble.new(options)
		function r.frame(dt)r.bubble:step(dt or 0);r.bubble:place(dt or 0)end
		function r.pos()return r.bubble.anchor.CFrame.Position end
		function r.settle()for _=1,40 do r.frame(1/30)end end
		r.bubble:set(true,"onbGift.paint","onbGift.paintSub",{locked=true,machine=true})
		r.frame(0)
		return r
	end
	local function overBear(p)return math.abs(p.X-BEAR.X)<1e-3 and math.abs(p.Z-BEAR.Z)<1e-3 end
	local function overMachine(p)return near(p,MACHINE)end

	test("row 2: out of the plaza the gift's bubble is over the Bear; in it, it glides to the machine; out, it glides back",function()
		local r=rig()
		assert(r.bubble.anchor,"the anchor (offline mock)")
		assert(r.bubble.gui.Enabled,"shown")
		assert(overBear(r.pos()),"shot-02: away from the plaza it is over the Bear, not a far machine")
		r.settle();assert(overBear(r.pos()))
		r.root=at(17)
		r.frame(1/30)
		local p=r.pos()
		assert(not overBear(p)and not overMachine(p),"entering: a glide, not a jump")
		r.settle();assert(overMachine(r.pos()),"in the plaza: over the machine")
		r.root=at(20);r.settle();assert(overMachine(r.pos()),"past 18 but inside 22: it stays (no flicker)")
		r.root=at(17.5);r.settle();r.root=at(18.5);r.settle();r.root=at(17.9);r.settle()
		assert(overMachine(r.pos()),"dithering on the line changes nothing")
		r.root=at(Corner.PlazaLeave+1)
		r.frame(1/30)
		assert(not overBear(r.pos())and not overMachine(r.pos()),"leaving: a glide back")
		r.settle();assert(overBear(r.pos()),"out of the plaza: back over the Bear")
		r.bubble:destroy()
	end)

	test("row 2: a quick turn back mid-glide never jumps; Reduced Motion and a hidden bubble snap",function()
		local r=rig()
		r.root=at(10);r.frame(1/30);r.frame(1/30)
		local mid=r.pos()
		r.root=at(30);r.frame(1/30)
		assert((r.pos()-mid).Magnitude<(MACHINE-BEAR).Magnitude*.5,"turned back from where it was drawn")
		r.settle();assert(overBear(r.pos()))
		r.bubble:destroy()
		local still=rig();still.still=true
		still.root=at(10);still.frame(1/30);assert(overMachine(still.pos()),"Reduced Motion: a snap")
		still.root=at(30);still.frame(1/30);assert(overBear(still.pos()))
		still.bubble:destroy()
		local hidden=rig({hidden=function()return true end})
		assert(not hidden.bubble.gui.Enabled)
		hidden.root=at(10);hidden.frame(1/30);assert(overMachine(hidden.pos()),"not drawn: a snap")
		hidden.bubble:destroy()
	end)

	test("row 2: beta 64 kept: no root dep is always over the machine; no machine point is over the Bear; the Bear's bubble ignores the plaza",function()
		local old=rig({root=false})
		old.settle()
		assert(overMachine(old.pos()),"no root(): as beta 64")
		old.bubble:destroy()
		local none=rig();none.root=at(5);none.machinePoint=nil;none.settle()
		assert(overBear(none.pos()),"no machine: over the Bear")
		none.bubble:destroy()
		local deck=rig();deck.bubble:set(true,"teach.deckLearn",nil,{locked=true});deck.root=at(5);deck.settle()
		assert(overBear(deck.pos())and not deck.bubble.close.Visible,"the deck invite: over the Bear, still no x")
		local gift=rig();gift.root=at(5);gift.settle()
		assert(not gift.bubble.close.Visible,"the gift: still no x")
		deck.bubble:destroy();gift.bubble:destroy()
	end)

	-- ── Row 3: the nest's rail ticket ──────────────────────────────────────────────────────────────────────────────
	local Onboard=require(Shared.Onboard)
	local Nest=require(Shared.Nest)
	local Client=require(client.NestClient)
	local UICopy=require(Shared.UICopy)
	local ENV={flags={OnboardingV3=true},studio=true,nestfirst=false,gifts=false}
	local NOW=1800000000
	local function signal()
		local s={list={}}
		function s:Connect(fn)
			local c={Connected=true}
			function c:Disconnect()self.Connected=false;local i=table.find(s.list,fn);if i then table.remove(s.list,i)end end
			table.insert(s.list,fn)
			return c
		end
		function s:Fire(...)for _,fn in ipairs(table.clone(s.list))do fn(...)end end
		return s
	end
	local function nest(over)
		Onboard.inject(ENV)
		local r={helps=0,shows=0,tickets={},now=NOW,helpOk=true}
		local kids={}
		local remotes={ChildAdded=signal(),FindFirstChild=function(_,name)return kids[name]end}
		local function add(name)
			local remote={Name=name,OnClientEvent=signal(),FireServer=function()end}
			kids[name]=remote;remotes.ChildAdded:Fire(remote)
			return remote
		end
		r.event=add(Client.Event);add(Client.Claim)
		local deps={remotes=remotes,world=Instance.new("Folder"),player={CharacterAdded=signal()},step=false,now=function()return r.now end,
			root=function()return Client.Spot+Vector3.new(10,0,0)end,free=function()return true end,busy=function()return false end,
			reduced=function()return false end,compact=function()return false end,narrow=function()return false end,
			measure=function(text,size)return #text*size*.5 end,show=function()r.shows+=1 end,toast=function()end,
			audio={play=function()return true end},
			status=function(data)local t={data=data};function t:update(v)for k,x in pairs(v)do self.data[k]=x end end;function t:cancel()end;table.insert(r.tickets,t);return t end,
			help=function(n)r.helps+=1;r.card=n:infoNow();return r.helpOk end}
		for k,v in pairs(over or {})do deps[k]=v end
		r.client=Client.mount(deps)
		function r.state(ago)
			local landed=NOW-ago
			r.event.OnClientEvent:Fire({kind="state",public={at=landed,readyAt=landed+Nest.Seconds,left=math.max(0,Nest.Seconds-ago),
				ready=ago>=Nest.Seconds,n=1,egg=2,week=false,gift={kind="stars",stars=5},tucked=true,pet="bear"}})
			r.client:step(0)
		end
		return r
	end

	test("row 3 pure: the ticket's tap opens the card when it can, else Show me, else nothing",function()
		assert(Client.ticketAction(true,true)=="help"and Client.ticketAction(true,false)=="help")
		assert(Client.ticketAction(false,true)=="show"and Client.ticketAction(false,false)==nil)
	end)

	test("row 3: the \"8 h\" ticket opens the Bonus Egg card (the nest's \"?\" card), not the trail",function()
		local r=nest()
		r.state(3600)
		local d=r.tickets[1]and r.tickets[1].data
		assert(d and d.text==UICopy.get("onb3.nest.chipHours",{hours=7})and type(d.activate)=="function","the countdown ticket")
		d.activate()
		assert(r.helps==1 and r.shows==0,"a tap: the card ("..r.helps..", "..r.shows..")")
		assert(r.card and r.card.id=="nest"and r.card.primary.action=="close","the Bonus Egg card, Got it")
		assert(r.client:ticketTap()=="help")
		Onboard.inject(nil)
	end)

	test("row 3: ready, \"Hatch egg!\" opens the same card, whose key is Hatch (hatch, or Show me from afar)",function()
		local r=nest()
		r.state(Nest.Seconds+5)
		local d=r.tickets[1].data
		assert(d.text==UICopy.get("onb3.nest.chipReady")and d.tone=="gold")
		d.activate()
		assert(r.helps==1 and r.shows==0)
		assert(r.card.primary.action=="hatch"and r.card.status.state=="good","Hatch me!, then the Hatch key")
		Onboard.inject(nil)
	end)

	test("row 3: the card cannot open (refused, or no help dep): the tap lays the Show me trail as before",function()
		local r=nest();r.helpOk=false
		r.state(3600)
		r.tickets[1].data.activate()
		assert(r.helps==1 and r.shows==1,"refused: Show me")
		Onboard.inject(nil)
		local bare=nest({help=false})
		bare.client.d.help=nil
		bare.state(3600)
		assert(bare.client:ticketTap()=="show"and bare.shows==1)
		Onboard.inject(nil)
	end)

	return {passed=#cases,cases=cases}
end
