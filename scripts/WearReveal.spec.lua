-- Beta 49 note 3 (Spencer: "it needs to show the outfit item won from the egg first, by itself, and then put it on the
-- pet; only that outfit item won on the base mesh of the pet"): a wearable's reveal clock (WearReveal) and the words'
-- wait (GiftStage.wearDelay, HatchItemStage.textDelayFor's rule). The stage order: the item alone, then it flies onto the
-- pet and pops, then the words. Reduced Motion: no turn, fly or pop; the item alone, a short cross-fade, then the words.
-- Pure, no screen. Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.WearReveal)(PlayerScripts.Client).
return function(client)
	local Wear=require(client.WearReveal)
	local Gift=require(client.GiftStage)
	local W,R=Wear.Timing,Wear.Reduced
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b)return math.abs(a-b)<1e-9 end
	-- the hatch clock's plain beats (HatchRarityCue.Base: burst .98, ready 1.65; Reduced ready .6; the Rare jackpot's
	-- burst 1.72, name 3.15)
	local Plain={burst=.98,ready=1.65};local Rare={burst=1.72,ready=3.15};local Quiet={burst=.30,ready=.6}

	test("the order: the item alone, it flies onto the pet, it pops, it is on; phases never go back",function()
		local seen,last={},0
		for i=0,400 do
			local p=Wear.phase(i*.01,0,false)
			local at=table.find(Wear.Order,p.phase)
			assert(at and at>=last,"phase order at "..i*.01)
			if at>last then table.insert(seen,p.phase);last=at end
		end
		assert(#seen==4 and seen[1]=="alone"and seen[2]=="fly"and seen[3]=="pop"and seen[4]=="on")
	end)

	test("1 alone (~0.9 s): the item by itself, in its solo pose, slowly turning; no pet",function()
		assert(W.alone>=.8 and W.alone<=1.0,"about 0.9 s")
		local a,b=Wear.phase(W.appear+.1,0,false),Wear.phase(W.appear+.8,0,false)
		assert(a.phase=="alone"and a.alone==1 and a.pet==0 and a.item==1 and a.scale==1)
		assert(b.turn>a.turn and near(b.turn-a.turn,W.turn*.7),"it turns at a steady, slow rate")
		assert(W.turn<=math.rad(60),"slow")
		assert(Wear.phase(0,0,false).pet==0,"before the hatch too: no pet")
	end)

	test("2 fly: from the solo pose to its slot, the turn unwinding, the pet fading in under it",function()
		local flyAt=W.appear+W.alone
		local start,mid,last=Wear.phase(flyAt,0,false),Wear.phase(flyAt+W.fly*.5,0,false),Wear.phase(flyAt+W.fly-1e-6,0,false)
		assert(start.phase=="fly"and near(start.alone,1)and start.pet==0)
		assert(mid.alone<1 and mid.alone>0 and math.abs(mid.turn)<math.abs(start.turn)and mid.pet>0)
		assert(last.alone<1e-3 and math.abs(last.turn)<1e-3 and last.pet==1,"it arrives on its slot, the pet all there")
	end)

	test("3 pop: on its slot, 1 -> over -> 1; then 4 on: the pet wearing it, still",function()
		local popAt=W.appear+W.alone+W.fly
		local top=Wear.phase(popAt+W.grow*.5,0,false)
		assert(top.phase=="pop"and top.alone==0 and near(top.scale,W.over)and top.over==nil)
		assert(near(Wear.phase(popAt,0,false).scale,1),"it lands at full size")
		local on=Wear.phase(Wear.endAt(0,false),0,false)
		assert(on.phase=="on"and on.alone==0 and on.scale==1 and on.pet==1 and on.item==1)
		assert(Wear.phase(99,0,false).phase=="on","a skip (the clock at its end): the final state")
	end)

	test("the Rare jackpot's later burst moves the whole reveal by the same shift",function()
		local shift=Rare.burst-Plain.burst
		for _,t in ipairs({1.2,1.9,2.2,2.6,2.9})do
			local a,b=Wear.phase(t,0,false),Wear.phase(t+shift,shift,false)
			assert(a.phase==b.phase and near(a.alone,b.alone)and near(a.scale,b.scale)and near(a.pet,b.pet))
		end
		assert(near(Wear.endAt(shift,false),Wear.endAt(0,false)+shift))
	end)

	test("then the words: they wait until the item is on (every tier); before, a tap still skips to the end",function()
		local delay,at=Gift.wearDelay(Plain,Plain.burst,false)
		assert(near(Plain.ready+delay,at)and near(at,Wear.endAt(0,false)),"the name lands as the item is on")
		assert(Wear.phase(Plain.ready+delay-.01,0,false).phase~="on"and Wear.phase(Plain.ready+delay,0,false).phase=="on")
		local rd,rat=Gift.wearDelay(Rare,Plain.burst,false)
		assert(near(Rare.ready+rd,math.max(Rare.ready,rat)),"the jackpot: its name or the item, whichever is later")
		assert(near(rat,Wear.endAt(Rare.burst-Plain.burst,false)))
		assert(Wear.textDelay(5,0,false)==0,"never a negative wait")
	end)

	test("Reduced Motion: no turn, fly or pop; the item alone, a short cross-fade (out, in), the pet wearing it, the words",function()
		for i=0,200 do
			local p=Wear.phase(i*.01,0,true)
			assert(p.turn==0 and p.scale==1,"still")
			assert(p.alone==1 or p.alone==0,"no in-between pose (no fly)")
			assert(p.phase=="alone"or p.phase=="on")
			if p.alone==1 then assert(p.pet==0,"the item by itself")end
		end
		local before,dip,after=Wear.phase(R.swap-.01,0,true),Wear.phase(R.swap+R.cross*.5,0,true),Wear.phase(R.swap+R.cross,0,true)
		assert(before.phase=="alone"and before.item==1)
		assert(dip.item<.01,"the cross-fade's middle: out")
		assert(after.phase=="on"and after.pet==1 and after.item==1,"in: the pet wearing it")
		assert(R.cross<=.3,"short")
		local delay,at=Gift.wearDelay(Quiet,Plain.burst,true)
		assert(near(at,R.swap+R.cross)and near(Quiet.ready+delay,at),"the words after the cross-fade")
		local d2,at2=Gift.wearDelay({burst=.30,ready=.9},Plain.burst,true)
		assert(near(at2,at)and near(.9+d2,at),"the Rare's Reduced clock: no burst shift")
		assert(at<=1.6,"inside the Reduced clock (1.6 s), so a skip to its end shows it on")
	end)

	test("the solo pose fills the pet's box: big, never shrunk, capped",function()
		local hat={X=.2,Y=.1,Z=.2};local pet={X=1,Y=1.2,Z=.9}
		assert(near(Wear.soloScale(hat,pet),W.fill*1.2/.2))
		assert(Wear.soloScale({X=2,Y=2,Z=2},pet)==1,"never smaller than worn")
		assert(Wear.soloScale({X=.001,Y=.001,Z=.001},pet)==W.maxGrow,"a tiny piece: capped")
		assert(Wear.soloScale(hat,{X=0,Y=0,Z=0})==1,"no pet box: as worn")
	end)

	return {passed=#cases,cases=cases}
end
