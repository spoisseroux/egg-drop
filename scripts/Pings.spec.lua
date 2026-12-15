-- Retention slice 8, pings on the client (PingClient; FABLE-BRIEFS-RETENTION 3): the snapshot view (no key: nothing),
-- the tuck flip, the ask's rule (once a session, after a tuck seen this session, the garden free, the server's ask),
-- Roblox's answer gating the card (an under-13: CanPromptOptInAsync false, so no card and nothing sent), the copy and
-- its caps, the offset. Offline: DASH_SPECS="Pings" python scripts/run_dash_server_specs.py
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local UICopy=require(Shared.UICopy)
	local Pings=require(Shared.Pings)
	local Ping=require(client.PingClient)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	test("the view: no public.ping (off or no strings) is nil; ask and on read strictly",function()
		assert(Ping.model({})==nil and Ping.model(nil)==nil and Ping.model({ping="x"})==nil)
		local m=Ping.model({ping={ask=true,on="yes"}})
		assert(m.ask==true and m.on==false)
	end)
	test("the tuck: true when tucked and not ready, false for an untucked egg, nil with no egg or a ready egg",function()
		assert(Ping.tucked({nest={tucked=true,ready=false}})==true)
		assert(Ping.tucked({nest={tucked=false}})==false)
		assert(Ping.tucked({nest={tucked=true,ready=true}})==nil and Ping.tucked({})==nil)
		assert(Ping.pal({nest={gift={kind="pet"}}})==true and Ping.pal({nest={gift={kind="stars"}}})==false)
	end)
	test("the ask: only with the server's ask, a tuck this session, not asked yet, the garden free",function()
		local m={ask=true,on=false}
		assert(Ping.shouldAsk({model=m,tuckSeen=true,asked=false,free=true}))
		assert(not Ping.shouldAsk({model={ask=false},tuckSeen=true,free=true}))
		assert(not Ping.shouldAsk({model=m,tuckSeen=false,free=true}),"no tuck this session")
		assert(not Ping.shouldAsk({model=m,tuckSeen=true,asked=true,free=true}),"once a session")
		assert(not Ping.shouldAsk({model=m,tuckSeen=true,free=false}),"not over a round or a menu")
		assert(not Ping.shouldAsk({model=nil,tuckSeen=true,free=true}),"off: never")
	end)
	test("an under-13 (Roblox says no) never sees the card and nothing is sent; Roblox's yes shows it",function()
		local function run(can)
			Ping.asked=nil
			local sent,shown={},0
			local snap={ping={ask=true,on=false},nest={tucked=false}}
			local t=0
			local ctrl=Ping.new({mode="Room",target="Room"},{snapshot=function()return snap end,send=function(v)table.insert(sent,v)end,
				canPrompt=function()return can end,now=function()t+=1;return t end,gui=function()return nil end})
			ctrl.show=function()shown+=1;return true end
			ctrl.free=function()return true end
			ctrl:step()
			snap.nest={tucked=true}
			ctrl:step()
			ctrl:step()
			ctrl:destroy()
			return shown,sent
		end
		local shown,sent=run(false)
		assert(shown==0 and #sent==0,"no trace for a player Roblox will not prompt")
		shown,sent=run(true)
		assert(shown==1 and #sent==0,"shown once; nothing sent until a button")
		Ping.asked=nil
	end)
	test("off (no public.ping): no card, nothing sent, Roblox never asked",function()
		Ping.asked=nil
		local asked=0
		local ctrl=Ping.new({},{snapshot=function()return{nest={tucked=true}}end,send=function()error("sent")end,
			canPrompt=function()asked+=1;return true end,now=function()return os.clock()*1000 end})
		ctrl.free=function()return true end
		ctrl.show=function()error("shown")end
		ctrl:step()
		assert(asked==0)
	end)
	test("the copy is Fable's and within its caps",function()
		local caps={["ping.ask.title"]=34,["ping.ask.sub"]=68,["ping.ask.yes"]=14,["ping.ask.no"]=12}
		for key,cap in pairs(caps)do
			local text=UICopy.get(key)
			assert(text~=key and #text<=cap,key.." "..#text)
		end
		assert(UICopy.get("ping.ask.title")=="Want a ping when it hatches?")
	end)
	test("Yes sends yes and the offset; the prompt's close says and records nothing (code review 2)",function()
		local sent,prompted,closed={},0,nil
		local ctrl=Ping.new({},{snapshot=function()return{}end,send=function(v)table.insert(sent,v)end,
			canPrompt=function()return false end,prompt=function(onClosed)prompted+=1;closed=onClosed end,now=function()return 0 end})
		local saved=Ping.offsetNow
		Ping.offsetNow=function()return 330 end
		Ping.zoneSent=nil
		ctrl:answerYes()
		Ping.offsetNow=saved
		assert(prompted==1)
		closed()
		assert(#sent==2 and sent[1].k=="yes"and sent[2].k=="zone"and sent[2].off==330,"yes, then a +5:30 zone")
		for _,v in ipairs(sent)do assert(v.k~="accepted","never an accepted report")end
		assert(UICopy.get("ping.on")=="ping.on","no Done! line")
		Ping.zoneSent=nil
	end)
	test("the offset from DateTime (minutes, 15 min steps, in range) and the card's timer",function()
		local off=Ping.offsetNow()
		assert(off==nil or Pings.validOffset(off))
		assert(Pings.AskSeconds==12)
	end)
	return {passed=#cases,cases=cases}
end
