-- Retention slice 5 (artifacts/retention-2026-12-03/SLICE5-PLAN.md and its architect review; Onboard `handoff`): the
-- server and shared halves.
--   OnboardConfig: `/onboard handoff on|off|clear`, `all` includes it; the server holds it like every switch
--   the funnel: EggOpenedAlone routes to FirstSession:beat only (never record()), one V4Beat a session, and it is a
--   timer-like beat for LeftAt (the egg opened itself: never "where they were")
-- Offline: scripts/run_dash_server_specs.py. Studio: require(ServerScriptService.Server.ZZSpecs.Retention5Server)(Server).
return function(server)
	local Config=require(server.OnboardConfig)
	local FirstSession=require(server.FirstSession)
	local Onboard=require(game:GetService("ReplicatedStorage").Shared.Onboard)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	test("OnboardConfig: /onboard handoff on|off|clear parses; all includes it; nothing else changed",function()
		local on=Config.parse("/onboard handoff on");assert(on and #on.features==1 and on.features[1]=="handoff"and on.value==true)
		local off=Config.parse("/onboard handoff off");assert(off and off.value==false)
		local clear=Config.parse("/onboard handoff clear");assert(clear and clear.value==nil)
		local all=Config.parse("/onboard all on");assert(table.find(all.features,"handoff")and #all.features==#Onboard.Features)
		assert(table.find(Config.Features,"handoff")and Config.Features[#Config.Features]==Config.Order4,"order4 stays last in the publisher's list")
		assert(Onboard.key("handoff")=="onboard_handoff"and Onboard.attribute("handoff")=="Onboard_handoff")
	end)

	test("the funnel: EggOpenedAlone is a beat (never a record), once, and never LeftAt's last beat",function()
		assert(Onboard.Beats.EggOpenedAlone==true and Onboard.route("EggOpenedAlone")=="beat")
		local hook,detail=Onboard.beatParts("EggOpenedAlone");assert(hook=="EggOpenedAlone"and detail==nil)
		assert(not Onboard.Events.EggOpenedAlone,"not a custom event name (Roblox caps them at 100)")
		assert(FirstSession.V4Beats.EggOpenedAlone=="V4_EggOpenedAlone")
		local log,t={},100
		local s=FirstSession.new({Name="spec",UserId=7},{rank=0,newSave=true},{force=true,v3=true,flags={FirstSessionFunnel=true,FirstSessionV4=true},
			delay=function()end,clock=function()return t end,arm=function()return "order3"end,
			log=function(_,kind,...)table.insert(log,{kind,...})end})
		s:hit("BoardReady");s:hit("BearMet")
		t+=30;assert(s:beat("EggOpenedAlone"));assert(not s:beat("EggOpenedAlone"),"once a session")
		local n,value=0,nil
		for _,e in ipairs(log)do if e[1]=="event"and e[2]=="V4Beat"and e[4][2]=="V4_EggOpenedAlone"then n+=1;value=e[3]end end
		assert(n==1 and value==30,"one V4Beat at the session second")
		local _,_,fields=s:leftAt()
		assert(fields[2]=="V4_03_BearHatched","LeftAt keeps the last beat the player reached")
		for _,e in ipairs(log)do assert(not(e[1]=="event"and e[2]=="EggOpenedAlone"),"never record()'s own event")end
	end)
	return {passed=#cases,cases=cases}
end
