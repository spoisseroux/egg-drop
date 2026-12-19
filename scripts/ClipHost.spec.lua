-- Clip director v1 (CLIP-DIRECTOR-PLAN Revision 1): ClipHost, the server half of /clip. It refuses the live place (in
-- Studio too) and any place but the beta outside Studio; its source, and init's /clip handler, have no Nursery.beta call;
-- `clip` is a TestReply word. With fake deps: a take's needed switches refuse before anything changes, the hour is set and
-- put back exactly (nil included), only the take's own server cues run and each once, a refusal is said, Studio-only
-- takes refuse off Studio, the reel goes in Fable's order and skips a refusal, /clip stop ends it, the owner leaving puts
-- the hour back, and a silent client is timed out.
-- Offline: DASH_SPECS="ClipHost" python scripts/run_dash_server_specs.py
return function(server,offline)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Host=require(server.ClipHost)
	local Shots=require(Shared.ClipShots)
	local Places=require(Shared.Places)
	local Reply=require(server.TestReply)
	local Sources=offline.new.require(offline.new.client.ClipSources)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local player={Name="owner"}
	local function harness(opt)
		opt=opt or {}
		local h={sent={},said={},calls={},timers={},hour=opt.hour,features=opt.features}
		local deps={
			player=player,env=opt.env or {place=Places.Beta,studio=false},
			send=function(p)table.insert(h.sent,p)end,
			say=function(t)table.insert(h.said,t)end,
			on=function(f)if h.features then return h.features[f]==true end return true end,
			ready=opt.ready,
			hour={get=function()return h.hour end,
				set=function(at)table.insert(h.calls,"hour "..at);if opt.hourRefused then return false end;h.hour=at;return true end,
				put=function(v)table.insert(h.calls,"put "..tostring(v));h.hour=v end},
			moment=function(name)table.insert(h.calls,"moment "..name);return opt.momentOk~=false,"the pal is busy" end,
			golden=function()table.insert(h.calls,"golden");return true end,
			wish=function()table.insert(h.calls,"wish");return true end,
			delay=function(s,fn)table.insert(h.timers,{s=s,fn=fn})end,
		}
		h.host=Host.new(deps)
		function h.last()return h.sent[#h.sent]end
		function h.fire()local t=table.remove(h.timers,1);if t then t.fn()end;return t end
		return h
	end
	local function cmd(h,message)return h.host:command(Shots.parse(message))end

	test("the place gate: never live (Studio too), the beta, any place in Studio, nothing else",function()
		assert(not Host.placeAllowed({place=Places.Live,studio=false}),"live")
		assert(not Host.placeAllowed({place=Places.Live,studio=true}),"live opened in Studio")
		assert(Host.placeAllowed({place=Places.Beta,studio=false}),"beta")
		assert(Host.placeAllowed({place=0,studio=true})and Host.placeAllowed({place=123,studio=true}),"Studio")
		assert(not Host.placeAllowed({place=123,studio=false})and not Host.placeAllowed(nil),"another place")
		local h=harness({env={place=Places.Live,studio=false}})
		local ok,why=cmd(h,"/clip helmet")
		assert(not ok and why=="never on this place"and #h.sent==0 and #h.calls==0,"live refuses, nothing sent or changed")
		assert(h.host:receive(player,{kind="cue",serial=1,cue="moment:helmet"})==false)
	end)
	test("no Nursery.beta call anywhere in ClipHost or init's /clip handler; `clip` is a TestReply word",function()
		assert(#Sources.host>1000 and #Sources.handler>200,"the sources were found")
		for _,src in ipairs({Sources.host,Sources.handler})do
			assert(not src:find("Nursery%.beta"),"a Nursery.beta call")
			assert(not src:find("Nursery%.[%w_]*[Ss]ave"),"a save call")
			assert(not src:find("DataStore"),"no data store")
		end
		assert(Sources.handler:find("ClipHost"),"the handler mounts ClipHost")
		assert(Reply.Words.clip==true,"clip is a word")
		assert(Reply.classify("/clip list")=="known")
	end)
	test("a take: switches checked first, the hour set and its old offset put back exactly (nil too)",function()
		for _,old in ipairs({false,120}) do
			local h=harness({hour=if old then old else nil})
			local ok,text=cmd(h,"/clip helmet")
			assert(ok and text:find("helmet: rolling"),tostring(text))
			local take=h.last()
			assert(take.kind=="take"and take.id=="helmet"and type(take.serial)=="number")
			assert(h.hour==Shots.Hours.day and h.calls[1]=="hour 950","Day")
			assert(h.host:receive(player,{kind="ended",serial=take.serial,why="done"}))
			assert(h.hour==(if old then old else nil),"the old offset back exactly")
			assert(h.calls[#h.calls]=="put "..tostring(if old then old else nil))
		end
		local h=harness({features={moments=true}})
		local ok,why=cmd(h,"/clip cute")
		assert(not ok and why:find("moments2")and #h.sent==0 and #h.calls==0,"splash's switch refuses before anything changes")
		local ok2=cmd(h,"/clip cute butterfly")
		assert(ok2,"butterfly alone needs only moments")
		local h2=harness({ready=function(id)return id~="golden","the golden guest is off"end,env={place=0,studio=true}})
		local ok3,why3=cmd(h2,"/clip golden")
		assert(not ok3 and why3=="the golden guest is off"and #h2.calls==0)
	end)
	test("cues: only the take's own server cues, each once, from the owner, on the current serial",function()
		local h=harness()
		cmd(h,"/clip cute")
		local serial=h.last().serial
		assert(h.host:receive(player,{kind="cue",serial=serial,cue="moment:butterfly"}))
		assert(not h.host:receive(player,{kind="cue",serial=serial,cue="moment:butterfly"}),"once")
		assert(not h.host:receive(player,{kind="cue",serial=serial,cue="moment:helmet"}),"not this take's")
		assert(not h.host:receive(player,{kind="cue",serial=serial,cue="golden"}),"not this take's")
		assert(not h.host:receive(player,{kind="cue",serial=serial+1,cue="moment:splash"}),"another serial")
		assert(not h.host:receive({Name="other"},{kind="cue",serial=serial,cue="moment:splash"}),"another player")
		assert(not h.host:receive(player,"junk")and not h.host:receive(player,{kind="cue",serial=serial,cue=5}))
		local n=0;for _,c in ipairs(h.calls)do if c:find("^moment")then n+=1 end end
		assert(n==1,"one moment ran")
		local h2=harness({momentOk=false})
		cmd(h2,"/clip helmet")
		h2.host:receive(player,{kind="cue",serial=h2.last().serial,cue="moment:helmet"})
		assert(h2.said[#h2.said]:find("not played %(the pal is busy%)"),"a refused cue is said")
	end)
	test("one take at a time; Studio only off Studio; unknown ids not understood",function()
		local h=harness()
		assert(cmd(h,"/clip hatch"))
		local ok,why=cmd(h,"/clip grow")
		assert(not ok and why:find("rolling"),"a take is rolling")
		local ok2,why2=cmd(h,"/clip reel")
		assert(not ok2 and why2:find("rolling"))
		local h2=harness()
		local ok3,why3=cmd(h2,"/clip golden")
		assert(not ok3 and why3:find("Studio only")and #h2.calls==0)
		local ok4,why4=cmd(h2,"/clip wish")
		assert(not ok4 and why4:find("Studio only"))
		assert(select(2,h2.host:command(nil))=="not understood")
		local ok5,list=cmd(h2,"/clip list")
		assert(ok5 and list:find("hatch 14 s")and list:find("cute parts"))
	end)
	test("stop: the client told, the hour back, nothing rolling",function()
		local h=harness({hour=7})
		cmd(h,"/clip pot")
		assert(h.hour==Shots.Hours.golden)
		local ok,text=cmd(h,"/clip stop")
		assert(ok and text:find("stopped"))
		local kinds={}
		for _,p in ipairs(h.sent)do kinds[p.kind]=true end
		assert(kinds.stop,"the client told")
		assert(h.hour==7 and h.host.take==nil)
		local _,again=cmd(h,"/clip stop")
		assert(again:find("nothing was rolling"))
	end)
	test("the reel: Fable's order, a refusal skipped and said, the gap, reelEnd at the end",function()
		local h=harness({features={moments=true,grow=true,sprout=true}}) -- no moments2: cute refuses; off Studio: golden, wish
		local ok=cmd(h,"/clip reel")
		assert(ok)
		local order={}
		local function roll()
			local p=h.last()
			assert(p.kind=="take",tostring(p.kind))
			table.insert(order,p.id)
			assert(p.reel and p.reel.count==10)
			h.host:receive(player,{kind="ended",serial=p.serial,why="done"})
			-- the timeout timer first, then the gap timer: fire the gap (the last one)
			local gap=table.remove(h.timers)
			assert(gap and math.abs(gap.s-(Shots.Gap-2*Shots.Fade))<1e-9,"the gap")
			h.timers={}
			gap.fn()
		end
		for _=1,7 do roll()if h.last().kind=="reelEnd"then break end end
		assert(table.concat(order,",")=="hatch,helmet,merge,grow,pot,dusk,glimmer",table.concat(order,","))
		assert(h.last().kind=="reelEnd")
		local skipped=0
		for _,line in ipairs(h.said)do if line:find("skipped")then skipped+=1 end end
		assert(skipped==3,"cute, golden and wish said skipped: "..skipped)
		local h2=harness()
		cmd(h2,"/clip reel from pot")
		assert(h2.last().id=="pot","from pot")
		cmd(h2,"/clip stop")
		assert(h2.last().kind=="reelEnd"and h2.host.reel==nil)
	end)
	test("armed: one real reveal starts the garden cameras as a take; stop lets it go; a refusal disarms the client",function()
		local h=harness({hour=7})
		assert(not h.host:receive(player,{kind="armedGo"}),"not armed: nothing starts")
		local ok,text=cmd(h,"/clip glimmer armed")
		assert(ok and text:find("armed")and h.last().kind=="arm"and #h.calls==0 and h.host.take==nil,"armed, nothing changed yet")
		assert(not h.host:receive({Name="other"},{kind="armedGo"}),"another player")
		assert(h.host:receive(player,{kind="armedGo"}),"go")
		local p=h.last()
		assert(p.kind=="take"and p.id=="glimmer"and p.part=="armed"and h.hour==Shots.Hours.dusk,"the armed part, at dusk")
		assert(not h.host:receive(player,{kind="armedGo"}),"once")
		assert(not cmd(h,"/clip glimmer armed"),"not while a take rolls")
		h.host:receive(player,{kind="ended",serial=p.serial,why="done"})
		assert(h.hour==7,"the hour back")
		cmd(h,"/clip glimmer armed")
		local okStop,said=cmd(h,"/clip stop")
		assert(okStop and said:find("stopped")and h.host.armed==false,"stop lets it go")
		assert(not h.host:receive(player,{kind="armedGo"}),"nothing after")
		local busy=harness()
		cmd(busy,"/clip glimmer armed")
		cmd(busy,"/clip helmet")
		assert(busy.last().kind=="take"and busy.host.armed==false,"a take asked for now wins")
		assert(not busy.host:receive(player,{kind="armedGo"})and busy.last().kind=="take","and the late go starts nothing")
	end)
	test("a take that gets ready first has the time on the server's clock",function()
		local h=harness()
		cmd(h,"/clip replay")
		local seq=Shots.Sequences.replay
		assert(seq.prepare==30 and h.timers[1].s==Shots.total(seq)+Host.Margin+30,"replay's check")
	end)
	test("the owner leaving, a silent client, a died take: the hour back each time",function()
		local h=harness({hour=55})
		cmd(h,"/clip helmet")
		h.host:destroy()
		assert(h.hour==55 and h.host.take==nil,"left")
		local h2=harness({hour=55})
		cmd(h2,"/clip helmet")
		local timeout=h2.timers[1]
		assert(timeout.s==Shots.total(Shots.Sequences.helmet)+Host.Margin)
		h2.fire()
		assert(h2.hour==55 and h2.host.take==nil and h2.said[#h2.said]:find("no word"),"timed out")
		local toldStop=false
		for _,p in ipairs(h2.sent or {})do if p.kind=="stop"then toldStop=true end end
		assert(toldStop,"code review 2: a timed-out take tells the client to stop")
		local h3=harness({hour=55})
		cmd(h3,"/clip reel")
		h3.host:receive(player,{kind="ended",serial=h3.last().serial,why="died"})
		assert(h3.hour==55 and h3.host.reel==nil and h3.last().kind=="reelEnd","a death ends the reel")
		local h4=harness({hourRefused=true,hour=9})
		cmd(h4,"/clip helmet")
		h4.host:receive(player,{kind="ended",serial=h4.last().serial,why="done"})
		assert(h4.hour==9 and not h4.calls[#h4.calls]:find("^put"),"a refused /hour at is never put back over")
	end)
	return {passed=#cases,cases=cases}
end
