-- Deck feel 2 (artifacts/qa-2026-12-09/DECK-FEEL2-PLAN.md, Fable's calls and the architect review's revisions). Pure
-- parts and the layers through fake deps:
--   switch   Alive deckfeel2 (off when missing) and only with deckjuice; /alive deckfeel2 on parses (the %w+ fix)
--   parity   off: the hold, the white frame, offsets, faces, sounds, buzz names and patterns exactly as before
--   3        the hold ladder II 0, III 25, IV 45, V 70 ms; the white frame flag
--   4        near at 1.2 radii, the 0.4 s smile, the lean toward the nearest match eased 120 ms, the glance for 0.4 s
--   5a       the bank's ticks (6 at most over 0.35 s, pitch 1.0 to 1.26, the chime 80 ms after), the fuse, and the
--            DeckScreen bank: hold during a live chain, tick in at the chain's end, a snap at the round's end with no
--            tick after it, chain 1 at once, Reduced Motion at once (offline: task.delay is driven by the spec)
--   6        the crunch never twice running (1000 draws) at -8 dB of the body, the layer caps and drop order, the
--            stand-ins and the long-take swap, the layers through the juice
--   7        every f2 pattern passes the gate; the heartbeat is one start; the chain's priority climbs; the danger pulse
--            is cut by a merge; the confirmation plays the second tick only
--   8a       the push table, its reach, cap and curve; the flight and the recoil; Reduced Motion and budget level 2
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.DeckFeel2)(PlayerScripts.Client).
return function(client,offline)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Alive=require(Shared.Alive)
	local Flags=require(Shared.FeatureFlags)
	local F=require(client.DeckFeel2)
	local Juice=require(client.AeroJuice)
	local Faces=require(client.BallFaces)
	local Haptics=require(client.Haptics)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b,e)return math.abs(a-b)<(e or 1e-6)end

	-- A juice layer with fake audio (records plays and layers) and fake faces.
	local function rig(options)
		options=options or {}
		local plays,layers,ducks,buzz={},{},{},{}
		local audio={play=function(_,cue,speed,gain)table.insert(plays,{cue,speed,gain});return true end,
			playLayer=function(_,cue,speed,gain)table.insert(layers,{cue,speed,gain});return true end,
			duck=function(_,name,seconds,gain)table.insert(ducks,{name,seconds,gain})end}
		local haptics={play=function(name)table.insert(buzz,name);return true end}
		local n=0
		local faces=options.faces or Faces.new()
		local layer=Juice.new({audio=audio,faces=faces,haptics=haptics,reduced=function()return options.reduced==true end,
			random=function()n+=1;return(n*.618)%1 end})
		return layer,{plays=plays,layers=layers,ducks=ducks,buzz=buzz,faces=faces}
	end
	local function switches(juice,feel2,layer)
		Juice.setSwitch(juice);F.setSwitch(feel2)
		if layer then layer.checkedAt=-math.huge;layer:refresh(os.clock())end
	end

	local ok,problem=pcall(function()
		test("switch: Alive deckfeel2 (beta and Studio), off when missing, and only with deckjuice; /alive deckfeel2 on",function()
			assert(table.find(Alive.Features,"deckfeel2")and Flags.AliveDeckFeel2==true)
			assert(Alive.attribute("deckfeel2")=="Alive_deckfeel2"and Alive.key("deckfeel2")=="alive_deckfeel2")
			assert(Alive.ceiling("deckfeel2",{AliveDeckFeel2=true},107705084891479,false))
			assert(not Alive.ceiling("deckfeel2",{AliveDeckFeel2=true},1,false),"never on another place")
			assert(Alive.Defaults.deckfeel2==false and Alive.resolve("deckfeel2",nil,nil,true)==false,"missing: off")
			assert(Alive.resolve("deckfeel2",true,nil,true)==true and Alive.resolve("deckfeel2",nil,true,true)==true)
			assert(F.resolve(true,true)and not F.resolve(true,false)and not F.resolve(false,true)and not F.resolve(nil,true))
			switches(true,true);assert(F.switch())
			switches(false,true);assert(not F.switch(),"deckjuice off: deck feel 2 off")
			switches(true,false);assert(not F.switch())
			local layer=rig();switches(false,true,layer)
			assert(layer.isOn==false and layer.feel2==false,"the layer agrees")
			switches(nil,nil)
			if offline then
				-- The chat parser read names with (%a+): pet2, music2 and deckfeel2 could not be switched from chat.
				local Config=require(offline.new.server.AliveConfig)
				for _,f in ipairs({"deckfeel2","pet2","music2"})do
					local c=Config.parse("/alive "..f.." on")
					assert(c and c.value==true and c.features[1]==f,f)
				end
				local off=Config.parse(" /ALIVE DeckFeel2 off ");assert(off and off.value==false and off.features[1]=="deckfeel2")
				assert(Config.parse("/alive deckfeel3 on")==nil and Config.parse("/alive deck_feel on")==nil)
			end
		end)

		test("parity: off (deckfeel2 off, or deckjuice off) the hold, frame, offsets, faces, sounds and buzz are today's",function()
			for _,juiceOn in ipairs({true,false})do
				local layer,r=rig()
				switches(juiceOn,false,layer)
				assert(layer.feel2==false)
				assert(layer:mergeHold(5)==(if juiceOn then .04 else nil)and layer:mergeHold(3)==(if juiceOn then 0 else nil))
				assert(layer:mergeWhite()==nil and layer:faceFeel()==nil and layer:offset(1,0)==Vector2.zero)
				assert(layer:flightTarget({})==nil)
				if juiceOn then
					layer:mergeSound(5,3,1,false,"body")
					assert(#r.plays==1 and r.plays[1][1]=="merge_jelly"and #r.layers==1 and r.layers[1][1]=="merge_thump","today's two layers")
					layer:dropped(1);assert(r.buzz[1]=="drop")
				else
					assert(layer:mergeSound(5,3,1,false,"body")==false and #r.plays==0)
				end
			end
			-- Faces without mood.feel2: reach 1 radius, the 0.32 s smile, no lean.
			local faces=Faces.new()
			local list={{id=1,tier=2,x=0,y=0,radius=1},{id=2,tier=2,x=3.1,y=0,radius=1}}
			faces:update(0,list,{})
			assert(faces:get(1,0)=="idle","1.1 radii apart is not near today")
			local a,b,amount=faces:lean(1,0);assert(amount==0 and a==0 and b==0)
			faces:merged(1,1);faces:update(1.35,list,{})
			assert(faces:get(1,1.35)=="idle","the smile ends at 0.32 s today")
			-- Haptics: no feel2 flag is today's names and patterns.
			local saved=Haptics.play
			local got={}
			Haptics.play=function(name,p)table.insert(got,{name,p});return true end
			Haptics.merge(3,2,false);Haptics.merge(4,1,false,false);Haptics.merge(5,9,true)
			Haptics.play=saved
			assert(got[1][1]=="merge3_2"and got[1][2]==Haptics.mergePattern(3,2,false))
			assert(got[2][1]=="merge4_1"and got[2][2]==Haptics.Patterns.merge4 and got[3][1]=="clear"and got[3][2]==Haptics.Patterns.clear)
			switches(nil,nil)
		end)

		test("3: the hold ladder II 0, III 25, IV 45, V 70 ms and the white impact frame; Reduced Motion and level 2 keep none",function()
			assert(F.holdFor(2)==0 and F.holdFor(3)==.025 and F.holdFor(4)==.045 and F.holdFor(5)==.07)
			local layer=rig();switches(true,true,layer)
			assert(layer.feel2)
			assert(layer:mergeHold(2)==0 and layer:mergeHold(3)==.025 and layer:mergeHold(4)==.045 and layer:mergeHold(5)==.07)
			assert(layer:mergeWhite()==true)
			local calm=rig({reduced=true});switches(true,true,calm)
			assert(calm:mergeHold(5)==nil,"Reduced Motion: no hold")
			assert(calm:mergeWhite()==true,"colour stays")
			layer.level=2
			assert(layer:mergeHold(5)==nil and layer:mergeWhite()==nil,"level 2: the classic blob")
			switches(nil,nil)
		end)

		test("4: near at 1.2 radii, the 0.4 s smile, the lean toward the nearest match (120 ms in and out), the glance",function()
			local faces=Faces.new()
			local list={{id=1,tier=2,x=0,y=0,radius=1},{id=2,tier=2,x=3.1,y=0,radius=1},{id=3,tier=2,x=-3.15,y=0,radius=1}}
			local mood={feel2=F.FaceFeel.lean}
			faces:update(0,list,mood)
			assert(faces:get(1,0)=="near","1.1 radii apart is near")
			local ux,uy,amount=faces:lean(1,0)
			assert(near(ux,1)and near(uy,0)and amount==0,"the nearest match (2, on the right) at the start of the ease")
			local _,_,half=faces:lean(1,.06);assert(near(half,.5))
			local _,_,full=faces:lean(1,.2);assert(near(full,1))
			-- The match leaves reach: the lean eases out over 120 ms in the same direction.
			list[2].x,list[3].x=9,-9
			faces:update(.3,list,mood)
			assert(faces:get(1,.3)=="idle")
			ux,uy,amount=faces:lean(1,.36);assert(near(ux,1)and near(amount,.5),"easing out")
			assert(select(3,faces:lean(1,.5))==0)
			-- Still (Reduced Motion, a budget): near but no lean.
			local still=Faces.new();list[2].x=3.1
			still:update(0,list,{feel2=F.FaceFeel.still})
			assert(still:get(1,0)=="near"and select(3,still:lean(1,1))==0)
			assert(select(3,Faces.new():lean(1,0))==0,"no ball, no lean")
			-- The smile: 0.4 s.
			faces:merged(1,1);faces:update(1.35,list,mood)
			assert(faces:get(1,1.35)=="merged","still smiling at 0.35 s")
			faces:update(1.45,list,mood);assert(faces:get(1,1.45)~="merged")
			-- Through the juice: 1 LCD px toward the match (world y up, LCD y down).
			local up=Faces.new()
			local pair={{id=7,tier=3,x=0,y=0,radius=1.43},{id=8,tier=3,x=0,y=3.5,radius=1.43}}
			up:update(0,pair,mood)
			local layer=rig({faces=up});switches(true,true,layer)
			assert(layer:offset(7,1)==Vector2.zero,"no lean before the frame's gate is read (code review 4)")
			layer:faceFeel()
			local o=layer:offset(7,1)
			assert(near(o.X,0)and near(o.Y,-1),"leans up on the LCD toward a match above ("..tostring(o)..")")
			local calm=rig({faces=up,reduced=true});switches(true,true,calm)
			assert(calm:faceFeel()==F.FaceFeel.still and calm:offset(7,1)==Vector2.zero,"Reduced Motion: no lean")
			-- The glance: the neighbours' faces turn toward the new ball for 0.4 s.
			local g=Faces.new()
			local gl=rig({faces=g});switches(true,true,gl)
			gl:merge({point=Vector2.new(10,10),radius=8,tier=3,id=1,x=0,y=0,worldRadius=1.43,now=5,
				list={{id=1,tier=3,x=0,y=0,radius=1.43},{id=2,tier=2,x=2,y=0,radius=1.04},{id=3,tier=2,x=-2,y=0,radius=1.04}}})
			assert(select(2,g:get(2,5.1))==-1 and select(2,g:get(3,5.1))==1,"toward the new ball")
			assert(select(2,g:get(2,5.35))==-1 and select(2,g:get(2,5.45))==0,"for 0.4 s")
			switches(nil,nil)
		end)

		test("5a: the bank's ticks (6 at most over 0.35 s, pitch 1.0 to 1.26), the chime 80 ms after; the fuse",function()
			local ticks,chime=F.bankPlan(100,460)
			assert(#ticks==6 and ticks[1].at==0 and near(ticks[6].at,.35)and near(chime,.43))
			assert(near(ticks[1].pitch,1)and near(ticks[6].pitch,1.26)and ticks[6].value==460)
			for i=2,6 do assert(ticks[i].value>=ticks[i-1].value and ticks[i].pitch>ticks[i-1].pitch and ticks[i].at>ticks[i-1].at)end
			local few=F.bankPlan(10,13);assert(#few==3 and few[3].value==13,"3 points: 3 ticks")
			local none,noChime=F.bankPlan(10,10);assert(#none==0 and noChime==nil)
			assert(#F.bankPlan(10,5)==0)
			assert(F.bankValue(100,500,6,6)==500 and F.bankValue(100,500,3,6)==300)
			assert(F.Bank.cue=="count_blip"and near(F.Bank.volume,.2)and F.Bank.chime.cue=="goal_tick"and F.Bank.chime.speed==1 and near(F.Bank.chime.volume,.3))
			assert(F.chainLive(2,1,false)and F.chainLive(3,3,true)and not F.chainLive(3,3,false)and not F.chainLive(1,0,true))
			for i=1,5 do assert(F.fuse(0,1.3,5,i)==1 and F.fuse(1.3,1.3,5,i)==0)end
			assert(F.fuse(1.3*.5,1.3,4,1)==1 and F.fuse(1.3*.5,1.3,4,2)==1 and F.fuse(1.3*.5,1.3,4,3)==0,"right to left")
		end)

		if offline then test("5a: the HUD bank holds a live chain, ticks in at its end, snaps at the round's end; chain 1 and Reduced Motion at once",function()
			local Screen=require(client.DeckScreen)
			local Kit=require(client.DeckKit)
			local savedAero,savedDelay=Kit.aero,task.delay
			local queue={}
			local clock=0
			task.delay=function(t,fn)table.insert(queue,{at=clock+t,fn=fn})end
			local function run(untilTime)
				table.sort(queue,function(a,b)return a.at<b.at end)
				while queue[1]and queue[1].at<=untilTime do local item=table.remove(queue,1);clock=item.at;item.fn()end
				clock=untilTime
			end
			local reduced=false
			local shown,pinned,rolled={},nil,0
			local UI={allows=function(f)return Juice.allows(f,0,reduced)end,
				pin=function(label,v)pinned=label;table.insert(shown,v);return true end,
				pinShow=function(_,v)table.insert(shown,v);return true end,
				unpin=function()pinned=nil;return true end,roll=function()rolled+=1;return true end}
			Kit.aero=function()return UI end
			local sounds={}
			local audio={play=function(_,cue,speed,volume)table.insert(sounds,{cue,speed,volume,clock});return true end}
			local done,why=pcall(function()
				switches(true,true)
				local label={Parent=true}
				local screen=setmetatable({hud={score=label},options={audio=audio},visible=true},{__index=Screen})
				local h=screen.hud
				local function score(v,chain)
					local held=screen:bankScore(label,v,tostring,chain)
					if not held then UI.roll(label,v)end
					-- paintChain's own bookkeeping (the lit state flips on a climb)
					if(chain or 0)>=2 and chain>(h.lastChain or 0)then h.chainLit=true elseif(chain or 0)<2 then h.chainLit=false end
					h.lastChain=chain
					return held
				end
				assert(score(100,1)==false and rolled==1,"chain 1 scores at once")
				assert(score(140,2)==true and pinned==label and shown[1]==100,"chain 2: the HUD holds at 100")
				assert(score(200,3)==true and #shown==1,"still held")
				-- The chain-end timer.
				h.chainLit=false;screen:releaseBank(h)
				run(.5)
				local blips=0
				for _,s in ipairs(sounds)do if s[1]=="count_blip"then blips+=1;assert(near(s[3],.2))end end
				assert(blips==6 and shown[#shown]==200 and pinned==nil,"six ticks to the true score, then the label's own")
				local last=sounds[#sounds];assert(last[1]=="goal_tick"and near(last[4],.43),"the chime 80 ms after the last tick")
				-- A chain, then the round ends mid-bank: a snap, and no tick after it.
				table.clear(sounds);table.clear(shown)
				assert(score(220,1)==false,"a new chain's first merge scores at once")
				assert(score(260,2)==true and shown[1]==220)
				h.chainLit=false;screen:releaseBank(h)
				run(.5+.1)
				local before=#sounds
				screen:flushBank()
				assert(pinned==nil,"the round's end snaps to the true score")
				run(5);assert(#sounds==before,"no tick after the round ends")
				-- Code review 3: the deck hides (or the mode leaves Board) mid-bank: no count_blip or goal_tick after.
				clock=10;assert(score(320,1)==false and score(400,2)==true)
				h.chainLit=false;screen:releaseBank(h)
				run(10.1);local mid=#sounds;assert(mid>before,"ticking")
				screen.visible=false
				run(20);assert(#sounds==mid,"a hidden deck never ticks")
				screen.visible=true;screen:flushBank();assert(pinned==nil)
				assert(score(420,1)==false and score(480,2)==true)
				h.chainLit=false;screen:releaseBank(h)
				local closed=false;screen.bankLive=function()return not closed end
				run(20.1);mid=#sounds;closed=true
				run(30);assert(#sounds==mid,"the deck closed: nothing after")
				screen.bankLive=nil;screen:flushBank()
				before=#sounds
				-- A lower score (a new round) snaps too.
				assert(score(280,1)==false and score(300,2)==true and pinned==label)
				assert(score(0,0)==false and pinned==nil)
				-- Reduced Motion: scores at once.
				reduced=true;rolled=0
				assert(score(50,2)==false and pinned==nil and rolled==1)
				-- Switch off: at once.
				reduced=false;switches(true,false);rolled=0
				assert(score(80,3)==false and rolled==1)
			end)
			Kit.aero,task.delay=savedAero,savedDelay
			switches(nil,nil)
			assert(done,why)
		end)end

		test("6: the crunch never twice running (1000 draws) at -8 dB of the body; layer caps and drop order",function()
			local last,seen=nil,{}
			for i=1,1000 do
				local cue=F.crunchPick(((i*.7548776662)%1),last)
				assert(cue~=last and table.find(F.Crunch,cue),"repeat at "..i)
				seen[cue]=true;last=cue
			end
			for _,cue in ipairs(F.Crunch)do assert(seen[cue],cue)end
			assert(#F.Crunch==6 and near(20*math.log10(F.CrunchGain),-8)and near(F.CrunchGain,.398,1e-3))
			for tier=2,5 do for chain=1,10 do for _,cleared in ipairs({false,true})do
				local l=F.layers(tier,chain,cleared)
				assert(#l<=(if tier>=4 or cleared then 4 else 3),"cap")
				assert(l[1]=="body"and l[2]=="crunch","body and crunch always")
				assert(F.has(l,"thunk")==(tier>=5 or cleared))
			end end end
			assert(table.concat(F.layers(2,1,false),",")=="body,crunch")
			assert(table.concat(F.layers(3,2,false),",")=="body,crunch,sparkle")
			assert(table.concat(F.layers(4,1,false),",")=="body,crunch,sub")
			assert(table.concat(F.layers(4,3,false),",")=="body,crunch,sparkle,sub")
			assert(table.concat(F.layers(5,1,false),",")=="body,crunch,thunk,sub")
			assert(table.concat(F.layers(5,2,false),",")=="body,crunch,thunk,sparkle","the sub drops first")
			assert(F.subCue(5,false)=="merge_bloom"and F.subCue(2,true)=="merge_bloom"and F.subCue(4,false)=="merge_thump")
			-- Stand-ins (Fable's call 5) and the long-take swap.
			for i,c in ipairs({"a","b","c","d","e"})do local cue,speed=F.standIn("merge_crunch_"..c,.1,i);assert(cue=="asmr_flake_"..c and speed==1.25)end
			assert(F.standIn("merge_crunch_f",.1,1)=="asmr_crack1_a")
			local swap,speed=F.standIn("merge_crunch_b",.3,2);assert(swap=="asmr_crack1_b"and speed==1.4,"a take over 0.15 s is swapped")
			local thunk,ts=F.standIn("merge_glass_thunk",2,1);assert(thunk=="land"and ts==.62,"the thunk keeps land at .62")
			assert(F.standIn("merge_bloom",0,1)==nil and F.standIn("crank_click_1",0,1)==nil)
			for _,cue in ipairs({"merge_crunch_a","merge_crunch_f","merge_glass_thunk","merge_bloom","chain_riser","merge_glass_tick_a","merge_thump"})do
				assert(table.find(F.Slots,cue),cue.." has a slot")
			end
			-- Through the juice: V chain 1 plays body + crunch + thunk + the bloom's slot (4); II plays 2; gainScale scales both.
			local layer,r=rig();switches(true,true,layer)
			assert(layer:mergeSound(5,1,1,false,"body",.5))
			assert(#r.plays==1 and r.plays[1][1]=="merge_jelly"and #r.layers==3)
			assert(string.find(r.layers[1][1],"^merge_crunch_")and r.layers[2][1]=="merge_glass_thunk"and r.layers[3][1]=="merge_bloom")
			local ratio=r.layers[1][3]/r.plays[1][3]
			assert(ratio>F.CrunchGain*10^(-2/20)-1e-9 and ratio<F.CrunchGain*10^(2/20)+1e-9,"crunch at -8 dB of the body (jitter 1 dB each)")
			assert(layer:mergeSound(5,1,1,false,"chain")and #r.layers==3,"no sparkle on chain 1")
			table.clear(r.plays);table.clear(r.layers)
			layer:mergeSound(2,1,1,false,"body");assert(#r.plays+#r.layers==2)
			table.clear(r.plays);table.clear(r.layers)
			layer:mergeSound(5,2,1,false,"all");assert(#r.plays+#r.layers==4,"V chain 2: four layers")
			-- Two crunches in a row never match.
			local a=r.layers[1][1];layer:mergeSound(3,1,1,false,"body");assert(r.layers[#r.layers][1]~=a)
			-- Reduced Motion keeps the sound.
			local calm,c=rig({reduced=true});switches(true,true,calm)
			calm:mergeSound(5,1,1,false,"body");assert(#c.layers==3)
			switches(nil,nil)
		end)

		test("7: every f2 pattern passes the gate; the heartbeat is one start; priority climbs a chain; the danger pulse yields",function()
			local G=Haptics.Gate
			for name,p in pairs(Haptics.Feel2)do
				assert(string.sub(name,1,3)=="f2_")
				assert(G.new():try(p,0),name)
			end
			local d,l=Haptics.Feel2.f2_drop,Haptics.Feel2.f2_land
			assert(near(d.on,.010)and near(d.peak,.15)and near(l.on,.015)and near(l.peak,.25))
			local c=Haptics.Feel2.f2_clear;assert(c.major and near(c.length,.25)and c.segments[1][1]<c.segments[1][2],"a 250 ms swell")
			for tier=2,5 do
				local p,name=Haptics.mergePattern2(tier,1,false)
				local ms,strength=F.mergeBuzz(tier)
				assert(string.sub(name,1,3)=="f2_"and near(p.length,ms/1000)and near(p.peak,strength))
				assert(G.new():try(p,0))
			end
			assert(F.mergeBuzz(2)==20 and select(2,F.mergeBuzz(2))==.25 and F.mergeBuzz(5)==90 and select(2,F.mergeBuzz(5))==1)
			-- The heartbeat: from chain 3 a second tick 60 ms after the merge, inside one pattern (one start).
			local beat,name=Haptics.mergePattern2(4,3,false)
			assert(#beat.segments==3 and beat.segments[2][3]==60 and string.sub(name,-1)=="h")
			local ms=F.mergeBuzz(4)
			assert(near(beat.length,(ms+60+20)/1000)and near(beat.on,(ms+20)/1000))
			local g=G.new();assert(g:try(beat,0));assert(#g.starts==1,"one start")
			assert(#Haptics.mergePattern2(4,2,false).segments==1,"chain 2: no heartbeat")
			-- The next merge of a chain cuts the last (priority +0.1 a step); a weaker one is dropped, never queued.
			for chain=1,8 do assert(Haptics.mergePattern2(3,chain+1,false).priority>Haptics.mergePattern2(3,chain,false).priority)end
			g=G.new();assert(g:try(Haptics.mergePattern2(3,1,false),0))
			local okCut,cut=g:try(Haptics.mergePattern2(3,2,false),.02);assert(okCut and cut,"chain 2 cuts chain 1")
			assert(not g:try(Haptics.mergePattern2(2,1,false),.03))
			-- The danger pulse: low, at least 70 ms long, and a merge cuts it.
			local danger=Haptics.Feel2.f2_danger
			assert(danger.length>=.07 and danger.priority<d.priority)
			g=G.new();assert(g:try(danger,0));assert(g:try(Haptics.mergePattern2(2,1,false),.02),"a merge cuts the pulse")
			-- A busy round inside the cap: never more than 6 starts or 250 ms of motor in any second.
			g=G.new();local starts={}
			for i=0,200 do
				local p=Haptics.mergePattern2(2+(i%4),1+(i%6),false)
				if g:try(p,i*.05)then table.insert(starts,{i*.05,p.on})end
			end
			for _,s in ipairs(starts)do
				local count,on=0,0
				for _,o in ipairs(starts)do if o[1]>=s[1]and o[1]<s[1]+1 then count+=1;on+=o[2]end end
				assert(count<=6 and on<=.25+1e-9)
			end
			-- The confirmation of a predicted merge: chain 3 the second tick alone; chain 1-2 nothing; a clear the swell.
			assert(Haptics.confirmPattern2(2,false)==nil and Haptics.confirmPattern2(1,false)==nil)
			assert(Haptics.confirmPattern2(3,false)==Haptics.Feel2.f2_tick and Haptics.confirmPattern2(1,true)==Haptics.Feel2.f2_clear)
			-- Code review 1: the prediction buzzed its guessed chain; the confirmation plays only what it missed.
			assert(Haptics.confirmPattern2(3,false,3)==nil and Haptics.confirmPattern2(5,false,4)==nil,"the heartbeat rode the predicted buzz")
			assert(Haptics.confirmPattern2(3,false,2)==Haptics.Feel2.f2_tick,"guessed 2, was 3: the tick alone")
			assert(Haptics.confirmPattern2(2,false,1)==nil and Haptics.confirmPattern2(1,false,3)==nil,"never a second merge buzz")
			assert(Haptics.confirmPattern2(4,true,4)==Haptics.Feel2.f2_clear)
			-- The guess: the server's rule (1.25 s), corrected by the server's chain.
			local st={}
			assert(F.chainGuess(st,0)==1 and F.chainGuess(st,1)==2 and F.chainGuess(st,2.2)==3 and F.chainGuess(st,4)==1)
			assert(F.chainGuess(st,4.5)==2)
			F.chainSeen(st,1,2,4.6);assert(st.n==1 and F.chainGuess(st,5)==2,"the server said 1: the next guess is 2")
			F.chainSeen(st,4,nil,5.2);assert(st.n==4 and st.at==5.2 and F.chainGuess(st,6)==5,"an unpredicted merge sets the chain")
			assert(F.chainGuess(st,8)==1)
			-- GhostDrops hands the confirmed prediction back (its f2Chain) after `true`; a miss is false alone.
			local Ghosts=require(client.GhostDrops)
			local P={ghost={eggId=11},partnerId=12,partner="p",f2Chain=3}
			local fake=setmetatable({predictions={[P]=true},predictedPartner={p=true},consumed={},list={},byEgg={},stats={confirmed=0},
				host={},logPrediction=function()end,finish=function()end},{__index=Ghosts})
			local hit,got=fake:confirm(11,12,99)
			assert(hit==true and got==P and got.f2Chain==3 and fake.stats.confirmed==1)
			local miss,none=fake:confirm(11,12,99);assert(miss==false and none==nil)
			-- A predicted chain-3 buzz carries the heartbeat in one start.
			local played,pname=Haptics.mergePattern2(3,F.chainGuess({n=2,at=0},.5),false)
			assert(string.sub(pname,-1)=="h"and #played.segments==3)
			-- Through Haptics.merge and the juice: f2_ names.
			local saved=Haptics.play;local got={}
			Haptics.play=function(n)table.insert(got,n);return true end
			Haptics.merge(5,4,false,true);Haptics.confirm2(5,4,false);Haptics.confirm2(5,2,false)
			Haptics.play=saved
			assert(got[1]=="f2_merge5_3h"and got[2]=="f2_tick"and #got==2)
			local layer,r=rig();switches(true,true,layer)
			layer:dropped(1);assert(r.buzz[1]=="f2_drop")
			layer:impacts({{9,Vector2.yAxis,20}},2,false,function()return Vector2.new(1,1),4,2 end)
			assert(r.buzz[2]=="f2_land")
			assert(Haptics.Patterns.f2_drop==nil,"today's table is untouched")
			switches(nil,nil)
		end)

		test("8a: the push (LCD px II .5, III 1, IV 1.5, V 2), its reach, cap and 40 + 180 ms spring; flights; recoil",function()
			assert(table.concat(F.Push.px,",")=="0,0.5,1,1.5,2")
			-- Full at contact, zero 2.5 new-ball radii out, never past a quarter of the pushed ball's radius.
			local R,r=2.35,2.35
			assert(near(F.pushPx(5,R+r,R,r),2),"full at contact")
			assert(F.pushPx(5,2.5*R+r,R,r)==0,"zero at the edge")
			local mid=F.pushPx(5,1.75*R+r,R,r);assert(mid>0 and mid<2)
			assert(near(F.pushPx(5,R+.72,R,.72),.25*.72*F.LcdPerUnit),"capped at a quarter of a small ball's radius")
			assert(F.pushPx(2,1,1,1)==.5 and F.pushPx(1,1,1,1)==0)
			local list={}
			for i=1,10 do list[i]={id=i,x=(if i%2==0 then 1 else -1)*1.5,y=.2*i,radius=1.04}end
			local out=F.pushes(list,0,0,1.43,4,3)
			assert(#out==6,"six at most")
			for _,o in ipairs(out)do
				assert(o.id~=3 and o.px>0 and near(o.ux*o.ux+o.uy*o.uy,1))
				local b=list[o.id];assert(math.sign(o.ux)==math.sign(b.x)and o.uy<=0,"away from the new ball (LCD y down)")
			end
			-- The curve: out in 40 ms, one small overshoot, rest by 220 ms.
			assert(F.pushCurve(0)==0 and near(F.pushCurve(.04),1))
			local low=1
			for t=.04,.2199,.002 do low=math.min(low,F.pushCurve(t))end
			assert(low<0 and low>=-F.Push.overshoot-1e-9,"one small overshoot")
			assert(F.pushCurve(.221)==nil and near(F.PushLife,.22))
			-- Through the juice: pushed away from the merge, back to rest.
			local layer=rig();switches(true,true,layer)
			layer:merge({point=Vector2.new(0,0),radius=10,tier=5,id=1,x=0,y=0,worldRadius=2.35,now=10,
				list={{id=1,tier=5,x=0,y=0,radius=2.35},{id=2,tier=4,x=4.3,y=0,radius=1.88}}})
			local o=layer:offset(2,10.04);assert(o.X>0 and near(o.Y,0),"pushed right")
			assert(layer:offset(2,10.3)==Vector2.zero,"back at rest")
			layer:merge({point=Vector2.new(0,0),radius=10,tier=5,id=1,x=0,y=0,worldRadius=2.35,now=20,cleared=true,
				list={{id=2,tier=4,x=4.3,y=0,radius=1.88}}})
			assert(layer:offset(2,20.04)==Vector2.zero,"a clear pushes nothing")
			-- Fable's Studio review 3: a burst stacks (0, 1, 2), a 4th adds into the newest; another point, or an old pop, is its own.
			local pool={}
			for i=1,4 do pool[i]={active=false}end
			local function add(i,x,y,now)local k,into=F.popStack(pool,x,y,now);if k then pool[i].active,pool[i].bx,pool[i].by,pool[i].born=true,x,y,now end;return k,into end
			assert(add(1,100,100,0)==0 and add(2,104,98,.01)==1 and add(3,100,100,.02)==2)
			local k,into=add(4,101,101,.03);assert(k==nil and into==pool[3],"full: into the newest")
			assert(add(4,200,100,.03)==0,"another merge point")
			assert(F.popStack(pool,100,100,.705)==2 and F.popStack(pool,100,100,.8)==0,"pops older than their life no longer count")
			assert(F.PopStack.px==6 and F.PopStack.gap==.06 and F.PopStack.max==3)
			-- Review 1: no score card on screen, no flight target.
			assert(F.shown(nil)==false and F.shown({})==false)
			-- Flights and the recoil.
			assert(F.flight(0)==0 and F.flight(.1)==0 and near(F.flight(.55-1e-6),1,1e-4)and F.flight(.56)==nil)
			assert(select(2,F.flight(.3))==0 and select(2,F.flight(.54))>0,"fades in its last quarter")
			assert(F.recoilAt(0)==0 and near(F.recoilAt(.04),6)and F.recoilAt(.23)==nil and near(F.Recoil.px,6))
			-- Reduced Motion: no push, flight or recoil; colour and faces stay. Level 2: none (the buzz is `haptics`).
			for _,f in ipairs({"ladder","lean","push","fuse","chainbank","flights","recoil"})do
				assert(not Juice.allows(f,0,true),f.." off under Reduced Motion")
			end
			for _,f in ipairs({"white","glance","crunch","thunk","led","haptics"})do assert(Juice.allows(f,0,true),f.." stays")end
			for _,f in ipairs({"ladder","white","lean","glance","push","crunch","thunk","fuse","chainbank","flights","recoil","led"})do
				assert(table.find(Juice.Features,f)and Juice.allows(f,0,false)and Juice.allows(f,1,false),f)
				assert(not Juice.allows(f,2,false),f.." off at level 2")
			end
			assert(not table.find(Juice.Features,"bank"),"never `bank`: `banks` is the bead banks")
			local calm=rig({reduced=true});switches(true,true,calm)
			calm:merge({point=Vector2.new(0,0),radius=10,tier=5,id=1,x=0,y=0,worldRadius=2.35,now=10,
				list={{id=2,tier=4,x=4.3,y=0,radius=1.88}}})
			assert(calm:offset(2,10.04)==Vector2.zero)
			-- Tier V: recoil and LED through fakes; nothing below V; Reduced Motion keeps the LED only.
			local recoiled,flashed=0,0
			local jolt={recoil=function()recoiled+=1;return true end}
			local deck={flashLed=function()flashed+=1;return true end}
			layer:tierFive(4,jolt,deck,1);assert(recoiled==0 and flashed==0)
			layer:tierFive(5,jolt,deck,1);assert(recoiled==1 and flashed==1)
			calm:tierFive(5,jolt,deck,1);assert(recoiled==1 and flashed==2)
			switches(true,false,layer);layer:tierFive(5,jolt,deck,1);assert(recoiled==1 and flashed==2,"off: nothing")
			switches(nil,nil)
		end)

		test("8a: the jolt's recoil adds 6 px and springs back; no recoil leaves the jolt exactly as before",function()
			local Jolt=require(client.DeckMergeJolt)
			local node={Position=UDim2.fromOffset(0,0),Parent=true}
			local j=Jolt.new({node})
			j:setOwner(true,1,false)
			assert(j:recoil(0,6))
			j:update(.04);assert(j.written and j.written.Y==6 and j.written.X==0,"down 6 px at the peak")
			j:update(.5);assert(j.written==Vector2.zero and j.recoilAt==nil,"back at rest")
			j:setOwner(true,1,true);assert(not j:recoil(1,6),"never under Reduced Motion")
			local plain=Jolt.new({{Position=UDim2.fromOffset(0,0),Parent=true}})
			plain:setOwner(true,2,false)
			plain:update(0);assert(plain.recoilAt==nil and plain.written==nil,"no recoil, no write")
		end)
	end)
	Juice.setSwitch(nil);F.setSwitch(nil)
	assert(ok,problem)
	return{passed=#cases,cases=cases}
end
