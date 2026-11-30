-- Beta 61 (artifacts/qa-2026-11-30-beta61): the hatch build-up, the reveal loop and the treasure sting. Pure parts only.
--   row 6  (LOOK-HATCH-DRAMA): the stretched clock (B Common 1.50, Uncommon 1.70, Rare 2.20 with the jackpot +0.48),
--          everything after the burst keeping its offset, the streak's 0.8x, the build-up lanes (settle, the wobble
--          crescendo, the cracks, the pull, the held breath, the burst), Reduced Motion, the foley and ASMR crack 2;
--   row 7  (the reveal pet): the 10 s loop (4 s front hold with a +-10 degree sway, one eased turn, the back-worn pause at
--          150 degrees), the idle (bounce, arrival, head rolls, blinks, never the squint), Reduced Motion;
--   row 4  the name plate's pop: one smooth settle, never a repeating jump;
--   row 18 (AUDIO-HATCH-STING): the pentatonic climb off the burst, the tier lines, the jitter, Reduced Motion and
--          streaks, every cue registered.
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.HatchDrama)(PlayerScripts.Client).
return function(client)
	local Rarity=require(client.HatchRarityCue)
	local Drama=require(client.HatchDrama)
	local Sting=require(client.HatchSting)
	local Motion=require(client.RevealMotion)
	local Asmr=require(client.HatchAsmr)
	local Chime=require(client.TipChime)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b,e)return math.abs(a-b)<=(e or 1e-9)end

	test("row 6: the item clock per tier, the jackpot +0.48, pets unchanged, the beats after the burst keep their offsets",function()
		local C=Rarity.timing("Common","toy",false,false);local U=Rarity.timing("Uncommon","toy",false,false)
		local N=Rarity.timing("Neutral","hue",false,false);local R=Rarity.timing("Rare","toy",false,false)
		assert(near(C.burst,1.50)and near(U.burst,1.70)and near(N.burst,1.50)and near(R.burst,2.20),"B 1.50 / 1.70 / 2.20")
		assert(near(C.ready-C.burst,1.65-.98)and near(U.ready-U.burst,1.65-.98),"the name keeps its 0.67 s after the burst")
		assert(near(C.duration-C.burst,3.1-.98)and near(C.shift,.52)and near(C.bodyAt,.52))
		assert(near(C.quiet,C.ready+Rarity.AnswerEnd))
		local J=Rarity.Jackpot
		assert(R.jackpot and near(J.burst,1.72+.48)and near(J.windup,.95+.48)and near(J.freeze,1.60+.48)and near(J.stamp,2.30+.48)
			and near(J.name,3.15+.48)and near(J.duration,4.6+.48)and near(R.ready,J.name),"every jackpot beat +0.48")
		assert(near(J.layerAt+1.05,J.burst)and near(J.stingAt+.70,J.burst)and near(J.layerAt+1.05+.58,J.stamp),"the jackpot's hits still land")
		local P=Rarity.timing("Common","companion",false,false)
		assert(near(P.burst,.98)and near(P.ready,2.05)and P.shift==0,"pets keep their clock")
		assert(Rarity.BodyGain==0 and Rarity.BurstAt==.98,"the body bed stays off; the pets' burst constant stays")
		local Rd=Rarity.timing("Common","toy",true,false)
		assert(Rd.reduced and near(Rd.burst,.30)and near(Rd.ready,.6),"Reduced Motion is unchanged")
	end)

	test("row 6: a streak (a hatch within 20 s) plays the build-up at 0.8x, the beats after it move up with it",function()
		local C=Rarity.timing("Common","toy",false,true);local R=Rarity.timing("Rare","toy",false,true)
		assert(near(C.burst,1.20)and near(C.ready-C.burst,.67)and C.streak,"Common 1.50 x 0.8")
		assert(near(R.burst,1.76)and near(R.J.windup,1.43*.8)and near(R.J.freeze,2.08*.8)and near(R.J.stamp-R.burst,.58)and near(R.ready,R.J.name))
		assert(near(Rarity.timing("Common","companion",false,true).burst,.98),"a pet never streaks")
		assert(Rarity.isStreak(10,25)and not Rarity.isStreak(10,31)and not Rarity.isStreak(nil,5)and not Rarity.isStreak(10,5))
		-- the module state: timing() without its own `streak` reads the current hatch's
		local saved=Rarity.current.streak
		Rarity.current.streak=true;assert(near(Rarity.timing("Uncommon","toy",false).burst,1.36))
		Rarity.current.streak=false;assert(near(Rarity.timing("Uncommon","toy",false).burst,1.70))
		Rarity.current.streak=saved
	end)

	test("row 6: the build-up's beats: settle, four rocks growing and quickening, cracks, the pull, the held breath",function()
		for _,tier in ipairs({"Common","Uncommon","Rare"})do
			for _,streak in ipairs({false,true})do
				local T=Rarity.timing(tier,"toy",false,streak);local B=T.burst
				local rocks=Drama.rocks(B)
				assert(#rocks==4)
				assert(near(rocks[4].to,B-.45,1e-6),tier.." the wobble ends at B - 0.45")
				assert(rocks[1].from>=.2-1e-9,"the rocks start after the settle")
				for i=2,4 do
					assert(math.abs(rocks[i].amp)>math.abs(rocks[i-1].amp),"each rock is bigger")
					assert(rocks[i].to-rocks[i].from<rocks[i-1].to-rocks[i-1].from,"and quicker")
					assert(rocks[i].amp*rocks[i-1].amp<0,"side to side")
				end
				assert(math.abs(rocks[4].amp)==15 and math.abs(rocks[1].amp)==4)
				local b=Drama.beats(T)
				assert(near(b.crack1,.36)and b.crack2>b.crack1 and near(b.crack2,math.max(.41,B-.75)))
				-- sample the lanes
				local peak=0
				for t=0,B+.8,1/120 do
					local d=Drama.sample(t,T)
					peak=math.max(peak,math.abs(d.rock))
					assert(d.vignette>=0 and d.vignette<=.35+1e-9 and d.scale>=1-1e-9 and d.scale<=1.12+1e-9,"lanes in range at "..t)
					if t>=B-.15 and t<B then assert(d.held and d.rock==0 and d.rayScale==0 and d.leak==1 and near(d.scale,1.12,1e-6),"held breath at "..t)end
					if t<b.crack1 then assert(d.crack==0)end
					if t>=b.crack2 and t<B then assert(d.crack==2 and d.leak>0)end
					if t>=B then assert(d.vignette==0 and d.crack==0,"the vignette snaps off at the burst")end
				end
				assert(near(peak,math.rad(15),math.rad(1)),"the last rock reaches 15 degrees")
				local burst=Drama.sample(B,T)
				assert(burst.flash==1 and near(burst.shake,8)and burst.rayScale==3 and burst.shardAge==0)
				assert(Drama.sample(B+.09,T).flash==0,"the flash is 80 ms")
				assert(Drama.sample(B+.35,T).rayScale==1 and Drama.sample(B+.3,T).shake==0)
				assert(Drama.sample(B+.7,T).shardAge==nil)
				local settle=Drama.sample(.14,T);assert(near(settle.drop,6,.01)and near(settle.squash,.04,1e-3),"the 6 px settle at its low")
			end
		end
		for i=1,10 do
			local x,y,_,a=Drama.shard(i,10,.3);assert(x and y and a>0 and a<1)
			assert(Drama.shard(i,10,.61)==nil and Drama.shard(i,10,-.01)==nil)
		end
	end)

	test("row 6: Reduced Motion: no wobble, scale, shake or flash; the crack drawn and the light fading in, then the cross-fade",function()
		local T=Rarity.timing("Common","toy",true,false)
		for t=0,1.6,.01 do
			local d=Drama.sample(t,T)
			assert(d.rock==0 and d.scale==1 and d.shake==0 and d.flash==0 and d.vignette==0 and d.drop==0,"still at "..t)
		end
		assert(Drama.sample(.15,T).leak>0 and Drama.sample(.15,T).leak<1,"fading in")
		assert(near(Drama.sample(.30,T).leak,1)and Drama.sample(.30,T).crack==2)
		assert(Drama.sample(.46,T).leak==0 and Drama.sample(.46,T).crack==0,"gone with the cross-fade")
	end)

	test("row 6: the foley on the rock peaks (egg_wobble 30% down), the glint on crack 2; ASMR crack 2 moves with B",function()
		local T=Rarity.timing("Uncommon","toy",false,false)
		local foley=Rarity.foley(T,false)
		local peaks=Drama.rockPeaks(T.burst)
		local wobbles=0
		for _,f in ipairs(foley)do
			if f.cue=="egg_wobble"then wobbles+=1;assert(near(f.at,peaks[wobbles]));assert(f.gain<=.40*.7+1e-9)end
			if f.cue=="egg_crack_glint"then assert(near(f.at,T.burst-.75))end
		end
		assert(wobbles==4)
		for _,f in ipairs(Rarity.foley(Rarity.timing("Common","companion",false,false),true))do
			if f.cue=="egg_wobble"then assert(f.gain<=.40*.7+1e-9,"pets' wobbles 30% down too")end
		end
		local function crack2(kind,T2)
			local state={}
			local r=0;local function random()r=(r+.37)%1;return r end
			for _,e in ipairs(Asmr.schedule(T2,kind,random,state,0))do if e.layer=="crack2"then return e.at end end
		end
		assert(near(crack2("toy",T),T.burst-.75,.013),"an item's crack 2 at B - 0.75")
		assert(near(crack2("companion",Rarity.timing("Common","companion",false,false)),.65,.013),"a pet's stays at 0.65")
		-- the tier sting still lands on the burst
		local line=Rarity.events("Common",T.ready,false,"toy",false)
		assert(near(line[1].at+Rarity.Sting.Common.hit,1.50))
	end)

	test("row 18: the sting climbs off the burst: tier lines, gaps shrinking, the last note 0.23 s before B, the resolve on it",function()
		for _,tier in ipairs({"Common","Uncommon","Rare"})do
			local T=Rarity.timing(tier,"toy",false,false);local B=T.burst
			local L=Sting.Lines[tier]
			local events=Sting.schedule(tier,T,.5)
			local notes,unders,resolve={},{},{}
			for _,e in ipairs(events)do
				assert(e.pre and e.layer=="sting"and e.at>=0 and e.gain<=Sting.Gains.max+1e-9,"a quiet pre event")
				if e.cue==Sting.Note and e.at<B then table.insert(notes,e)
				elseif e.cue==Sting.Under then table.insert(unders,e)
				elseif e.at>=B then table.insert(resolve,e)end
			end
			assert(#notes==#L.notes and #unders==#L.notes,tier.." every climb note with its under-note")
			assert(near(notes[#notes].at,B-.23),"the last note 0.23 s before B")
			for i=2,#notes do
				assert(notes[i].speed>notes[i-1].speed,"it climbs")
				if i>2 then assert(notes[i].at-notes[i-1].at<notes[i-1].at-notes[i-2].at+1e-9,"the gaps shrink")end
				assert(notes[i].gain>=notes[i-1].gain,"and it grows")
			end
			for i,n in ipairs(notes)do
				assert(near(n.speed,L.base*2^(L.notes[i]/12)),"speed = 2^(semitones/12)")
				assert(near(unders[i].speed,n.speed*.5)and near(unders[i].gain,n.gain*.35),"the under-note an octave down")
			end
			local shimmer=false
			for _,e in ipairs(resolve)do if e.cue==Sting.Shimmer then shimmer=true;assert(near(e.gain,L.shimmer))end end
			assert(shimmer,"the shimmer on the open")
			assert(near(L.base,if tier=="Rare"then 1 else 1.12))
		end
		-- the tables as the brief has them
		assert(table.concat(Sting.Lines.Common.notes,",")=="0,2,4,7"and table.concat(Sting.Lines.Uncommon.notes,",")=="0,2,4,7,9"
			and table.concat(Sting.Lines.Rare.notes,",")=="0,2,4,7,9,12,14")
		assert(near(Sting.Lines.Rare.before[1],1.20)and near(Sting.Lines.Uncommon.before[1],.80)and near(Sting.Lines.Common.before[1],.62))
		local rare=Sting.schedule("Rare",Rarity.timing("Rare","toy",false,false),.5)
		local sparkle=false
		for _,e in ipairs(rare)do if e.cue==Sting.Sparkle then sparkle=true;assert(near(e.at,2.20+.15))end end
		assert(sparkle,"Rare's boost sparkle at B + 0.15")
	end)

	test("row 18: per-hatch jitter +-2% on the base only (intervals stay true); Reduced Motion and streak lines; cues registered",function()
		local T=Rarity.timing("Uncommon","toy",false,false)
		local lo,hi=Sting.schedule("Uncommon",T,0),Sting.schedule("Uncommon",T,.999999)
		local function first(list)for _,e in ipairs(list)do if e.cue==Sting.Note then return e end end end
		local a,b=first(lo),first(hi)
		assert(near(a.speed,1.12*.98,1e-6)and near(b.speed,1.12*1.02,1e-4),"+-2%")
		local ratio
		for _,list in ipairs({lo,hi})do
			local n={};for _,e in ipairs(list)do if e.cue==Sting.Note and e.at<T.burst then table.insert(n,e.speed)end end
			local r=n[#n]/n[1];if ratio then assert(near(r,ratio,1e-9),"the interval is the same")end;ratio=r
		end
		local function count(list,B)local k=0;for _,e in ipairs(list)do if e.cue==Sting.Note and e.at<B-1e-9 then k+=1 end end;return k end
		local R=Rarity.timing("Uncommon","toy",true,false)
		assert(count(Sting.schedule("Uncommon",R,.5),R.burst+.001)<=2,"Reduced Motion: the last two notes")
		local S=Rarity.timing("Rare","toy",false,true)
		assert(count(Sting.schedule("Rare",S,.5),S.burst)==3,"a streak: the last three")
		-- every cue it plays is a registered voice (BoardAudio registers TipChime's slots and the shared list)
		assert(Chime.cue(1)==Sting.Note and Chime.cue(2)==Sting.ChordVoice and Chime.SoundIds[1]and Chime.SoundIds[2],"tip_chime_1 and _2 have sounds")
		-- the Cue line: an item hatch carries the sting, a pet does not
		local function has(cue)
			for _,e in ipairs(cue.events)do if e.layer=="sting"then return true end end
			return false
		end
		assert(has(Rarity.new("toy",{toyId="none"},1,false,nil,.5)),"an item hatch has the sting")
		assert(not has(Rarity.new("companion",{petId="pip"},1,false,nil,.5)),"a pet's does not")
		local asmr={{at=.1,cue="x",pre=true}}
		local merged=Rarity.new("toy",{toyId="none"},1,false,asmr,.5)
		local seen=false;for _,e in ipairs(merged.events)do if e.cue=="x"then seen=true end end
		assert(seen and has(merged),"the ASMR layer and the sting both ride")
	end)

	test("row 7: the reveal loop: a 4 s front hold swaying +-10 degrees, one eased turn, every 10 s",function()
		assert(Motion.yaw(0)==0 and Motion.yaw(-1)==0)
		for u=0,3.99,.05 do assert(math.abs(Motion.yaw(u))<=math.rad(10)+1e-9,"the front hold at "..u)end
		assert(near(Motion.yaw(.75),math.rad(10),1e-6),"the sway's peak (3 s sine)")
		-- the turn: monotonic, all the way round, the back in view for well under 2 s
		local last,back=-1,0
		for u=4,10,.01 do
			local y=Motion.yaw(u)
			if u>4.01 and u<9.99 then assert(y>=last-1e-9,"the turn only goes one way at "..u);last=y end
			if y>math.rad(90)and y<math.rad(270)then back+=.01 end
		end
		assert(back<2,"the back shows "..back.." s")
		assert(near(Motion.yaw(10),0,1e-6)and near(Motion.yaw(10.75),math.rad(10),1e-6),"it loops")
		assert(Motion.yaw(5,false,true)==0,"Reduced Motion: yaw 0")
		-- back-worn: the first turn pauses 1.2 s at 150 degrees
		local at=Motion.turnTime(math.rad(150))
		assert(near(Motion.yaw(4+at+.6,true),math.rad(150),1e-9),"the pause")
		assert(near(Motion.yaw(4+at+1.3,true),Motion.yaw(4+at+.1,false),1e-6),"then it goes on")
		assert(near(Motion.yaw(11.2+.75,true),math.rad(10),1e-6),"and the next loops are plain")
		assert(Motion.backWorn("Back")and Motion.backWorn("Tail")and not Motion.backWorn("Hat")and not Motion.backWorn(nil))
	end)

	test("row 7: the pet idles: a bounce with a landing squash, the arrival, head rolls and blinks in the front hold, eyes open",function()
		local lowest,squashed=0,false
		for u=0,12,.01 do
			local p=Motion.pet(u,false,false)
			assert(p.eye==1,"never the squint")
			assert(p.lower>=0 and p.lower<=Motion.Bounce.depth+1e-9)
			lowest=math.max(lowest,p.lower);if p.squash>0 then squashed=true end
		end
		assert(near(lowest,.06,1e-3)and squashed,"a 0.06 bounce that lands")
		assert(Motion.pet(.4,false).hand>.5 and Motion.pet(.9,false).hand==0,"the arrival's paw")
		assert(Motion.pet(.2,false).roll>0,"the arrival's head roll")
		assert(Motion.pet(5.07,false).blink<1 and Motion.pet(15.07,false).blink<1 and Motion.pet(6,false).blink==1,"a blink every 5 s")
		assert(Motion.pet(12.3,false).roll~=0 and Motion.pet(22.3,false).roll*Motion.pet(12.3,false).roll<0,"a head roll in each front hold, sides in turn")
		assert(Motion.pet(15.3,false).roll==0 and Motion.pet(2.3,false).roll==0,"none while it turns away, none in the arrival's hold")
		assert(Motion.pet(12.3+1.2,false,true).roll~=0,"a back-worn item's loops are 1.2 s later")
		local r=Motion.pet(7,true);assert(r.hand==0 and r.roll==0 and r.squash==0 and r.blink==1,"Reduced Motion: breathing only")
	end)

	test("row 4: the name plate's pop is one smooth settle over its letters, never a repeating jump",function()
		assert(Motion.namePop(.5,.6,4)==1,"nothing before the letters")
		local prev=math.huge
		for t=.6,1.6,1/240 do
			local k=Motion.namePop(t,.6,4)
			assert(k<=prev+1e-12,"it only settles (no jump back up) at "..t);prev=k
			assert(k>=1 and k<=1.07+1e-9)
		end
		assert(Motion.namePop(.6+4*.04+.14,.6,4)==1,"done after the letters and a short tail")
	end)

	return{passed=#cases,cases=cases}
end
