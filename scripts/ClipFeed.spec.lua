-- Clip director v1 (CLIP-DIRECTOR-PLAN Revision 1; CLIP-DIRECTOR-BRIEF section 3): ClipFeed's pure parts. The ledger gives
-- back exactly the values it saved, a value a module wrote mid-take included (and hides it again), never touches what it
-- did not change, and restores the main gui last; the keep rule leaves merge's four deck guis and hatch's gift stage on.
-- Offline: DASH_SPECS="ClipFeed" python scripts/run_dash_server_specs.py
return function(client)
	local Feed=require(client.ClipFeed)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	-- plain tables as instances; every write logged in order
	local function world()
		local w={log={}}
		w.io={get=function(o,k)return o[k]end,set=function(o,k,v)o[k]=v;table.insert(w.log,{o=o,k=k,v=v})end}
		return w
	end

	test("restore gives back exactly the saved values (nil and numbers too), the ledger empty after",function()
		local w=world()
		local main={Name="EggDrop",Enabled=true}
		local hud={Name="Hud",Enabled=true}
		local off={Name="Already",Enabled=false}
		local group={Volume=.35}
		local part={LocalTransparencyModifier=.4}
		local config={Enabled=nil}
		local L=Feed.ledger(w.io)
		L:hold(main,"Enabled",false,true)
		L:hold(hud,"Enabled",false)
		L:hold(off,"Enabled",false)
		L:hold(group,"Volume",0)
		L:hold(part,"LocalTransparencyModifier",1)
		L:hold(config,"Enabled",false)
		assert(main.Enabled==false and hud.Enabled==false and group.Volume==0 and part.LocalTransparencyModifier==1)
		assert(L:count()==6)
		local n=L:restore()
		assert(n==6,"six put back")
		assert(main.Enabled==true and hud.Enabled==true and off.Enabled==false,"Enabled back")
		assert(group.Volume==.35 and part.LocalTransparencyModifier==.4,"numbers back exactly")
		assert(config.Enabled==nil,"nil back as nil")
		assert(L:count()==0 and L:restore()==0,"empty after")
	end)
	test("a module's write mid-take is the new value to give back, and is hidden again",function()
		local w=world()
		local deckBleed={Name="EggDropBleed",Enabled=false}
		local avatar={LocalTransparencyModifier=0}
		local L=Feed.ledger(w.io)
		L:hold(deckBleed,"Enabled",false)
		L:hold(avatar,"LocalTransparencyModifier",1)
		-- init copies the main gui's Enabled to the bleed; the machine's ghost(0) shows the avatar
		deckBleed.Enabled=true
		assert(L:wrote(deckBleed,"Enabled",true)==true,"seen")
		assert(deckBleed.Enabled==false,"hidden again")
		avatar.LocalTransparencyModifier=0
		assert(L:wrote(avatar,"LocalTransparencyModifier",0)==true and avatar.LocalTransparencyModifier==1)
		-- our own writes (and a write of the held value) are not news
		assert(L:wrote(avatar,"LocalTransparencyModifier",1)==false,"the held value is ours")
		assert(L:wrote({},"Enabled",true)==false,"a value it never held is left alone")
		L:restore()
		assert(deckBleed.Enabled==true,"the module's value given back, not the first one")
		assert(avatar.LocalTransparencyModifier==0)
	end)
	test("holding twice keeps the first saved value; the writes during restore are not news",function()
		local w=world()
		local gui={Enabled=true}
		local L=Feed.ledger(w.io)
		L:hold(gui,"Enabled",false)
		L:hold(gui,"Enabled",false)
		assert(L:count()==1)
		-- a watcher firing inside restore (the set itself) must not re-hide
		local io=w.io
		local inner
		local L2=Feed.ledger({get=io.get,set=function(o,k,v)io.set(o,k,v);if inner then inner:wrote(o,k,v)end end})
		inner=L2
		local g2={Enabled=true}
		L2:hold(g2,"Enabled",false)
		L2:restore()
		assert(g2.Enabled==true,"restore is not undone by its own watcher")
		L:restore()
		assert(gui.Enabled==true)
	end)
	test("restore order: everything else first, the main gui (EggDrop) last",function()
		local w=world()
		local main={Name="EggDrop",Enabled=true}
		local deck={Name="EggDropDeck",Enabled=true}
		local a={Name="A",Enabled=true}
		local L=Feed.ledger(w.io)
		L:hold(main,"Enabled",false,true)
		L:hold(a,"Enabled",false)
		L:hold(deck,"Enabled",false)
		w.log={}
		L:restore()
		assert(#w.log==3 and w.log[3].o==main,"the main gui last")
	end)
	test("the keep rule: merge's four deck guis, hatch's gift stage, the feed's own guis",function()
		local Shots=require(game:GetService("ReplicatedStorage").Shared.ClipShots)
		local merge=Shots.Sequences.merge.payoff
		for _,name in ipairs({"EggDrop","EggDropDeck","EggDropBleed","EggDropOverlays"})do
			assert(Feed.keeps(merge,name),"merge keeps "..name)
		end
		assert(not Feed.keeps(merge,"EggDropGiftStage")and not Feed.keeps(merge,"Hud"))
		local hatch=Shots.Sequences.hatch.payoff
		assert(Feed.keeps(hatch,"EggDropGiftStage")and not Feed.keeps(hatch,"EggDrop"),"hatch keeps only its stage")
		for _,name in ipairs({"ClipSafeFrame","ClipCurtain"})do assert(Feed.keeps(nil,name)and Feed.keeps({},name))end
		assert(not Feed.keeps(nil,"EggDrop")and not Feed.keeps(Shots.Sequences.helmet.payoff,"EggDropDeck"))
		assert(Feed.Main=="EggDrop")
	end)
	test("the safe frame: Fable's numbers, and the frame's rectangle in both window shapes",function()
		local S=Feed.SafeFrame
		assert(S.eyeLow==.55 and S.eyeHigh==.62 and S.top==.12 and S.bottom==.20 and S.right==.15 and S.left==.06)
		local r=Feed.frameRect("9x16",16/9)
		assert(math.abs(r.w-(9/16)/(16/9))<1e-9 and r.h==1 and math.abs(r.x-(1-r.w)/2)<1e-9,"a 9:16 slice of a wide window")
		local r2=Feed.frameRect("16x9",16/9)
		assert(math.abs(r2.w-1)<1e-9 and math.abs(r2.h-1)<1e-9,"16:9 on 16:9 is the whole window")
		local r3=Feed.frameRect("16x9",9/16)
		assert(r3.w==1 and r3.h<1,"letterboxed on a tall window")
	end)
	return {passed=#cases,cases=cases}
end
