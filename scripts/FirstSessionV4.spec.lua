-- First session v4 and return visits (retention SCOPE R1 + architect review, 2026-12-03): the named funnel holds only
-- the forced beats, in order (an early one waits, then flushes); every beat is a once-per-session custom event whose
-- value is the session second; the deck lesson is the first round settled after the Bear; the minute timers; LeftAt
-- reports the last non-timer beat; v4 off logs nothing new. ReturnVisit: lastAt sanity, buckets, what waited.
-- Pure. Offline: scripts/run_dash_server_specs.py.
return function(server)
	local FS=require(server.FirstSession)
	local Return=require(server.ReturnVisit)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function session(v4)
		local log,timers,t={}, {}, 100
		local s=FS.new({Name="spec",UserId=7},{rank=0,newSave=true},{force=true,v3=true,flags={FirstSessionFunnel=true,FirstSessionV4=v4~=false},
			delay=function(after,fn)table.insert(timers,{after,fn})end,clock=function()return t end,arm=function()return "order3"end,
			log=function(_,kind,...)table.insert(log,{kind,...})end})
		return s,log,timers,function(dt)t+=dt end
	end
	local function only(log,kind)local out={};for _,e in ipairs(log)do if e[1]==kind then table.insert(out,e)end end;return out end
	local function named(log,name)for _,e in ipairs(log)do if e[1]=="event"and e[2]=="V4Beat"and e[4][2]==name then return e end end end

	test("four forced beats in the named funnel, in order; an early one is held and flushed",function()
		local s,log=session()
		s:hit("BoardReady");s:hit("InGarden")
		local f=only(log,"funnel")
		assert(#f==1 and f[1][2]=="FirstSessionV4"and f[1][3]=="7"and f[1][4]==1 and f[1][5]=="Board ready","In the garden waits for the Bear")
		s:hit("BearMet")
		f=only(log,"funnel")
		assert(#f==3 and f[2][4]==2 and f[3][4]==3 and f[3][5]=="In the garden","the held step flushes after the Bear")
		s:record("AllSet");s:record("AllSet")
		f=only(log,"funnel")
		assert(#f==4 and f[4][4]==4 and f[4][5]=="Tutorial complete","once")
	end)

	test("every beat is one custom event with the session second as its value",function()
		local s,log,_,tick=session()
		s:hit("BoardReady");tick(42.7);s:record("FirstPet");s:record("FirstPet");s:beat("GiftHatched")
		local pet=named(log,"V4_06_FirstPet")
		assert(pet and pet[3]==42,"value is whole seconds")
		local n=0;for _,e in ipairs(log)do if e[1]=="event"and e[2]=="V4Beat"and e[4][2]=="V4_06_FirstPet"then n+=1 end end
		assert(n==1,"once")
		assert(named(log,"V4_07_GiftHatched"))
		s:hit("FirstMachine","hatch");s:hit("FirstMachine","quest")
		assert(named(log,"V4_08_MachineOpen"),"the Hatch eggs station only")
		s:hit("NestTucked");assert(named(log,"V4_09_Tucked"))
		s:record("Unknown");assert(not named(log,"Unknown_v4"))
	end)

	test("the deck lesson is the first round settled after the Bear; the Welcome round is not",function()
		local s,log=session()
		s:roundStarted();s:roundSettled()
		assert(not named(log,"V4_10_DeckLesson"),"the Welcome round")
		s:hit("BearMet");s:roundStarted();s:roundSettled()
		assert(named(log,"V4_10_DeckLesson"))
	end)

	test("minute beats are scheduled at 1, 3, 5 and 10 minutes and do not count as where they left",function()
		local s,log,timers,tick=session()
		local at={}
		for _,t in ipairs(timers)do at[t[1]]=t[2]end
		assert(at[60]and at[180]and at[300]and at[600])
		s:hit("BoardReady");s:record("FirstPet");tick(61);at[60]()
		assert(named(log,"V4_Min01"))
		local name,value,fields=s:leftAt()
		assert(name=="V4LeftAt"and value==61 and fields[1]=="order3"and fields[2]=="V4_06_FirstPet")
	end)

	test("LeftAt with nothing reached says none; v4 off logs no beats or funnel and no LeftAt",function()
		local s=session()
		local _,_,fields=s:leftAt()
		assert(fields[2]=="none")
		local off,log=session(false)
		off:hit("BoardReady");off:record("FirstPet")
		assert(#only(log,"funnel")==0 and not named(log,"V4_01_BoardReady")and off:leftAt()==nil)
	end)

	test("ReturnVisit: lastAt must be a sane past time",function()
		local now=1e9
		assert(Return.lastAt({lastAt=now-10},now)==now-10)
		assert(Return.lastAt({},now)==nil and Return.lastAt({lastAt="x"},now)==nil and Return.lastAt({lastAt=0/0},now)==nil)
		assert(Return.lastAt({lastAt=now+3600},now)==nil,"far future")
		assert(Return.lastAt(nil,now)==nil)
	end)

	test("ReturnVisit: buckets, hours, what waited",function()
		local now=1e9
		local deps={dayOf=function()return "200"end,nestReady=function(e)return e.ready==true end}
		local n,v,f=Return.event({lastAt=now-30*3600,nest={ready=true},dailyClaimDay="199"},now,deps)
		assert(n=="Return"and v==30 and f[1]=="1-2d"and f[2]=="egg"and f[3]=="none")
		_,_,f=Return.event({lastAt=now-600,dailyClaimDay="199"},now,deps)
		assert(f[1]=="<1h"and f[2]=="stamp")
		_,v,f=Return.event({lastAt=now-400*86400,dailyClaimDay="200"},now,deps,"ping")
		assert(v==Return.MaxHours and f[1]=="7d+"and f[2]=="none"and f[3]=="ping")
		assert(Return.event({},now,deps)==nil,"no lastAt, no event")
		_,_,f=Return.event({lastAt=now-5*3600,nest={},dailyClaimDay=7},now,{dayOf=error,nestReady=error})
		assert(f[1]=="4-24h"and f[2]=="none","a malformed save never throws")
	end)

	-- Retention slice 3 (architect review 7): the petting screen's beats reach FirstSession:beat only, never record()
	test("slice 3: PetOpened and PetBackedOut route to beat only; the events still record; anything else is dropped",function()
		local Onboard=require(game:GetService("ReplicatedStorage").Shared.Onboard)
		assert(Onboard.route("PetOpened")=="beat"and Onboard.route("PetBackedOut")=="beat")
		for name in pairs(Onboard.Events or {})do
			if not Onboard.Beats[name]then assert(Onboard.route(name)=="record",name)end
		end
		assert(Onboard.route("Nope")==nil and Onboard.route(nil)==nil and Onboard.route(5)==nil)
		local s,log=session()
		s:hit("BoardReady");s:beat("PetOpened");s:beat("PetOpened");s:beat("PetBackedOut")
		local n=0;for _,e in ipairs(log)do if e[1]=="event"and e[2]=="V4Beat"and e[4][2]=="V4_05_PetOpened"then n+=1 end end
		assert(n==1,"PetOpened: one V4Beat a session")
		assert(named(log,"V4_PetBackedOut")~=nil,"PetBackedOut: its V4Beat")
		for _,e in ipairs(log)do assert(not(e[1]=="event"and(e[2]=="PetOpened"or e[2]=="PetBackedOut")),"never an event named for the beat")end
	end)
	return {passed=#cases,cases=cases}
end
