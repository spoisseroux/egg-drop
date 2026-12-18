-- Clip director v1 (artifacts/handoff-2026-12/CLIP-DIRECTOR-PLAN.md, Revision 1): ClipShots, the takes as data. Fable's
-- camera rules (CLIP-DIRECTOR-BRIEF section 2) checked on every sequence and every `cute` part: the lens 25-60, at most one
-- WHIP, the 1.2 s handle and the 1.0 s tail, contiguous beats, known cues; the reel a permutation of the v1 ids in Fable's
-- order; golden and wish Studio only; `parse` for every form, and junk refused.
-- Offline: DASH_SPECS="ClipShots" python scripts/run_dash_server_specs.py
return function()
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Shots=require(Shared.ClipShots)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local V1={"hatch","glimmer","helmet","cute","grow","pot","merge","golden","wish"}

	test("v1 is exactly Revision 1's nine ids, every one keeps Fable's rules",function()
		local n=0
		for id,seq in pairs(Shots.Sequences)do
			n+=1
			assert(table.find(V1,id),id.." is a v1 id")
			assert(seq.id==id,id.." names itself")
			local why=Shots.check(seq)
			assert(why==nil,id..": "..tostring(why))
		end
		assert(n==#V1,"nine sequences, got "..n)
		for _,part in ipairs(Shots.Sequences.cute.parts)do
			local one=Shots.sequence("cute",part)
			assert(one and one.length==5 and #one.beats==1,"cute "..part.." is one 5 s shot")
			assert(Shots.check(one)==nil,"cute "..part..": "..tostring(Shots.check(one)))
		end
	end)
	test("the lens: every fov 25-60, close-ups and the deck 30-35, a zoom only in a RACK or a PUSH",function()
		for id,seq in pairs(Shots.Sequences)do
			for i,b in ipairs(seq.beats)do
				local s=b.shot
				for _,key in ipairs({"fov","fovTo"})do
					if s[key]then assert(s[key]>=25 and s[key]<=60,id.." beat "..i.." "..key.." "..s[key])end
				end
				if s.fovTo then assert(s.move=="RACK"or s.move=="PUSH",id.." beat "..i..": a zoom outside RACK/PUSH")end
				if s.height then assert(s.height<=0,id.." beat "..i..": over the eye line")end
			end
		end
		-- the checker itself refuses a bad lens, a second WHIP and a gap
		local function seqWith(beats)return {id="x",length=beats[#beats].t1,hour="day",shapes={"9x16"},beats=beats}end
		assert(Shots.check(seqWith({{t0=0,t1=2,shot={move="LOCK",subject="pal",size=.4,fov=70}}}))~=nil,"fov 70 refused")
		assert(Shots.check(seqWith({{t0=0,t1=2,shot={move="LOCK",subject="pal",size=.4,fov=20}}}))~=nil,"fov 20 refused")
		assert(Shots.check(seqWith({{t0=0,t1=2,shot={move="LOCK",subject="pal",size=.4,fov=40}},
			{t0=2,t1=3,shot={move="WHIP",subject="pal",size=.4,fov=40,whip=.2}},
			{t0=3,t1=4,shot={move="WHIP",subject="pal",size=.4,fov=40,whip=.2}}}))=="more than one WHIP","two WHIPs refused")
		assert(Shots.check(seqWith({{t0=0,t1=2,shot={move="LOCK",subject="pal",size=.4,fov=40}},
			{t0=2.5,t1=4,shot={move="HOLD"}}}))~=nil,"a gap refused")
		assert(Shots.check(seqWith({{t0=0,t1=2,shot={move="LOCK",subject="pal",size=.4,fov=40},cue="explode"}}))~=nil,"an unknown cue refused")
		assert(Shots.check(seqWith({{t0=0,t1=2,shot={move="LOCK",subject="pal",size=.4,fov=40,fovTo=50}}}))~=nil,"a LOCK zoom refused")
	end)
	test("at most one WHIP per sequence, and it is fast",function()
		for id,seq in pairs(Shots.Sequences)do
			local whips=0
			for _,b in ipairs(seq.beats)do if b.shot.move=="WHIP"then whips+=1;assert(b.shot.whip<=.3,id.." whip")end end
			assert(whips<=1,id.." has "..whips.." WHIPs")
		end
		assert(Shots.Sequences.glimmer.beats[2].shot.move=="WHIP"and Shots.Sequences.glimmer.beats[2].shot.whip==.2,"glimmer's 0.2 s whip")
	end)
	test("handles: 1.2 s before, 1.0 s after; beats contiguous from 0 to the length; the brief's lengths",function()
		assert(Shots.Handle==1.2 and Shots.Tail==1.0,"handles")
		local lengths={hatch=14,glimmer=18,helmet=10,cute=15,grow=15,pot=12,merge=12,golden=16,wish=17}
		for id,seq in pairs(Shots.Sequences)do
			assert(seq.length==lengths[id],id.." length "..seq.length)
			local at=0
			for i,b in ipairs(seq.beats)do
				assert(b.t0==at,id.." beat "..i.." starts at "..b.t0)
				assert(b.t1>b.t0,id.." beat "..i.." empty")
				at=b.t1
			end
			assert(at==seq.length,id.." ends at "..at)
			assert(Shots.preroll(seq)<=-Shots.Handle,id.." has its handle")
			assert(math.abs(Shots.total(seq)-(seq.length+Shots.Tail-Shots.preroll(seq)))<1e-9,id.." total")
		end
		-- the wish's star: sent 11.5 s early so the fall (16.5 s after the call) lands on 5.0
		local wish=Shots.Sequences.wish
		assert(wish.beats[1].cue=="wish"and wish.beats[1].t0+wish.beats[1].cueAt+16.5==5,"the fall lands at 5.0")
		assert(Shots.preroll(wish)==-11.5)
	end)
	test("cues: every one known, the right side, the right switch",function()
		for id,seq in pairs(Shots.Sequences)do
			for _,b in ipairs(seq.beats)do
				if b.cue then assert(Shots.knownCue(b.cue),id.." cue "..b.cue)end
			end
		end
		assert(Shots.knownCue("moment:helmet")and Shots.knownCue("moment:splash"))
		assert(not Shots.knownCue("moment:zoomies"),"zoomies is not a take's moment")
		assert(not Shots.knownCue("moment")and not Shots.knownCue("golden:now")and not Shots.knownCue("nuke"),"junk cues")
		local server=Shots.serverCues(Shots.Sequences.cute)
		assert(server["moment:butterfly"]and server["moment:splash"]and server["moment:hiccups"],"cute asks the server for its three")
		assert(next(Shots.serverCues(Shots.Sequences.hatch))==nil,"hatch asks the server for nothing")
		assert(next(Shots.serverCues(Shots.Sequences.grow))==nil and next(Shots.serverCues(Shots.Sequences.pot))==nil,"grow and pot are client only")
		assert(Shots.serverCues(Shots.Sequences.golden).golden and Shots.serverCues(Shots.Sequences.wish).wish)
		local function has(list,x)return table.find(list,x)~=nil end
		local needs=Shots.needs(Shots.Sequences.cute)
		assert(has(needs,"moments")and has(needs,"moments2"),"splash needs moments2")
		assert(has(Shots.needs(Shots.Sequences.golden),"guests_golden")and has(Shots.needs(Shots.Sequences.wish),"wish"))
		assert(has(Shots.needs(Shots.Sequences.grow),"grow")and has(Shots.needs(Shots.Sequences.pot),"sprout"))
		assert(#Shots.needs(Shots.Sequences.hatch)==0 and #Shots.needs(Shots.Sequences.merge)==0)
		assert(not has(Shots.needs(Shots.sequence("cute","butterfly")),"moments2"),"butterfly alone needs no moments2")
	end)
	test("the reel: a permutation of the v1 ids in Fable's order, v2 left out",function()
		local reel=Shots.reel()
		assert(#reel==#V1,"nine in the reel")
		local seen={}
		for _,id in ipairs(reel)do assert(Shots.Sequences[id]and not seen[id],id);seen[id]=true end
		local want={"hatch","helmet","merge","cute","grow","pot","golden","wish","glimmer"}
		for i,id in ipairs(want)do assert(reel[i]==id,"reel "..i.." is "..tostring(reel[i]))end
		for id in pairs(Shots.V2)do assert(not seen[id],id.." is v2")end
	end)
	test("Studio only: golden and wish, nothing else; golden has no hello beat",function()
		for id,seq in pairs(Shots.Sequences)do
			assert((seq.studio==true)==(id=="golden"or id=="wish"),id.." studio flag")
		end
		for _,b in ipairs(Shots.Sequences.golden.beats)do assert(b.cue==nil or b.cue=="golden","golden cues only the arrival")end
		assert(Shots.listText(false):find("golden 16 s %(Studio only%)"),"the list says so off Studio")
		assert(not Shots.listText(true):find("Studio only"),"in Studio it does not")
	end)
	test("staged hatch: Common or Uncommon only",function()
		assert(Shots.stagedOk("common")and Shots.stagedOk("Uncommon"))
		for _,r in ipairs({"rare","epic","sparkle","legendary","glimmer"})do assert(not Shots.stagedOk(r),r)end
		assert(not Shots.stagedOk(nil)and not Shots.stagedOk(3))
		assert(Shots.stagedOk(Shots.Sequences.hatch.staged.rarity))
	end)
	test("payoff guis: merge keeps the deck's four, hatch the gift stage, the rest none",function()
		local merge=Shots.Sequences.merge.payoff
		for _,name in ipairs({"EggDrop","EggDropDeck","EggDropBleed","EggDropOverlays"})do assert(table.find(merge,name),name)end
		assert(#Shots.Sequences.hatch.payoff==1 and Shots.Sequences.hatch.payoff[1]=="EggDropGiftStage")
		for _,id in ipairs({"glimmer","helmet","cute","grow","pot","golden","wish"})do assert(#Shots.Sequences[id].payoff==0,id)end
	end)
	test("parse: every form",function()
		local function eq(message,want)
			local got=Shots.parse(message)
			assert(got,message.." parses")
			for k,v in pairs(want)do assert(got[k]==v,message..": "..k.." = "..tostring(got[k]))end
			for k in pairs(got)do assert(want[k]~=nil,message..": extra "..k)end
		end
		eq("/clip list",{kind="list"})
		eq("/clip stop",{kind="stop"})
		eq("/CLIP Stop",{kind="stop"})
		eq("  /clip reel",{kind="reel"})
		eq("/clip reel from cute",{kind="reel",from="cute"})
		eq("/clip clean on",{kind="clean",on=true})
		eq("/clip clean off",{kind="clean",on=false})
		for _,mode in ipairs({"9x16","16x9","hold","off"})do eq("/clip frame "..mode,{kind="frame",mode=mode})end
		for _,id in ipairs(V1)do eq("/clip "..id,{kind="take",id=id})end
		eq("/clip hatch 16x9",{kind="take",id="hatch",shape="16x9"})
		eq("/clip helmet 9x16",{kind="take",id="helmet",shape="9x16"})
		eq("/clip cute splash",{kind="take",id="cute",part="splash"})
		eq("/clip cute hiccups 9x16",{kind="take",id="cute",part="hiccups",shape="9x16"})
	end)
	test("parse: junk, unknown and v2 ids refused",function()
		for _,message in ipairs({"/clip","/clip ","/clips list","/clip dance","/clip triple","/clip dusk","/clip glimmer armed",
			"/clip reel from","/clip reel from dusk","/clip reel from reel","/clip reel cute","/clip clean","/clip clean maybe",
			"/clip frame 4x3","/clip frame","/clip list now","/clip stop now","/clip helmet 16x9","/clip cute nap",
			"/clip cute 9x16 splash","/clip hatch 9x16 9x16","/clip hatch splash","/clip cute splash hiccups","clip list",
			"/clip hatch 16x9 extra","hello /clip list",""})do
			assert(Shots.parse(message)==nil,"refused: '"..message.."'")
		end
		assert(Shots.parse(nil)==nil and Shots.parse(42)==nil)
	end)
	return {passed=#cases,cases=cases}
end
