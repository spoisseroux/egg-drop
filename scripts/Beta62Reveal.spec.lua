-- Beta (62) rows 8 and 11 (artifacts/qa-2026-11-30-beta62/FEEDBACK.md).
-- Row 8 (Spencer: "make the name piece hatch screen consistent with the other ones, the formatting is a bit different,
-- and we should not be guaranteed to get a new piece every time"): the Names and Snack reveals use the item reveals'
-- card (ItemStageLayout with o.again: Hatch another joins the key row under the card), its words (RevealCardWords: the
-- odds chip, the "+N more" count, the one line) and a duplicate Names roll's words (no NEW!, "Already yours!"; beta (63)
-- row 8: no Stars back, the rarity tag and its chance chip), with or without the server lane's dup / refund / rarity.
-- Row 11 ("can we make the pet preview with it wearing the item more like the smash like first hatch, it's like
-- animating and we can rotate it ourselves?"): the reveal pet turns by hand (ItemSpin): a drag holds and turns it, a
-- release coasts, it rests, then eases back into the reveal loop (RevealMotion.yaw) with no jump.
-- Pure, no screen. Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.Beta62Reveal)(PlayerScripts.Client).
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Layout=require(client.ItemStageLayout)
	local Words=require(client.RevealCardWords)
	local Spin=require(client.ItemSpin)
	local Motion=require(client.RevealMotion)
	local Copy=require(Shared.UICopy)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function bottom(r)return r.y+r.h end
	local function right(r)return r.x+r.w end
	local function rectText(r)return string.format("{%d,%d,%d,%d}",r.x,r.y,r.w,r.h)end
	local function inside(r,c)return r.x>=c.x and r.y>=c.y and right(r)<=right(c)and bottom(r)<=bottom(c)end
	local function overlaps(a,b)return a.x<right(b)and b.x<right(a)and a.y<bottom(b)and b.y<bottom(a)end

	test("row 8: the carded stage with Hatch another on the 844 x 390 design: Hatch another 170, Done 105, Use it 105 under the card",function()
		local L=Layout.geometry(844,390,0,{free=true,again=true})
		assert(L.againRow==true and L.card~=nil,"the card, with Hatch another in its row")
		assert(L.again.x==420 and L.again.y==286 and L.again.w==170 and L.again.h==48,"Hatch another "..rectText(L.again))
		assert(L.secondary.x==600 and L.secondary.y==286 and L.secondary.w==105,"Done "..rectText(L.secondary))
		assert(L.primary.x==715 and L.primary.y==286 and right(L.primary)==820,"Use it "..rectText(L.primary))
		assert(L.single==nil and Layout.primaryRect(L,true)==L.primary,"no lone key over Hatch another")
		local c=L.card
		assert(c.x==420 and right(c)==820 and bottom(c)==286-12,"the card over the whole row "..rectText(c))
		assert(bottom(L.wellSeat)==bottom(L.primary),"the keys level with the well, as the item reveals")
		assert(L.cardClose and inside(L.cardClose,c)and L.newBadge and inside(L.newBadge,c),"the close and NEW! inside the card")
		-- the item reveals (no again) keep their layout exactly
		local G=Layout.geometry(844,390,0,{free=true})
		assert(G.againRow==false and G.secondary.x==420 and G.secondary.w==196 and G.primary.x==626 and G.single~=nil,"the gift reveals unchanged")
		-- again without the card (the medals' quiet stage) never joins the row
		local Q=Layout.geometry(844,390,0,{free=true,card=false,again=true})
		assert(Q.againRow==false,"no card, no row")
	end)

	test("row 8: iPhone 16 landscape (733 x 391 safe) and other phones: everything on screen, under the top bar, in one row",function()
		local sizes={{733,391},{852,393},{874,402},{667,375},{568,320},{812,354},{844,390},{956,440},{1280,720},{1920,1080}}
		local safes={{l=0,t=0,r=0,b=0},{l=59,t=0,r=59,b=21},{l=0,t=0,r=0,b=489}}
		for _,size in ipairs(sizes)do
			local W,H=size[1],size[2]
			for _,safe in ipairs(safes)do
				for _,bar in ipairs({false,{height=58,maxX=W},{height=58,maxX=W-120}})do
					local top=Layout.topClear(safe,bar or nil,H)
					local L=Layout.geometry(W,H,top,{free=true,again=true,safe=safe,close=true})
					local at=W.."x"..H.." safe "..tostring(safe.l).."/"..tostring(safe.b).." bar "..tostring(bar and bar.height)
					assert(L.landscape,"landscape at "..at)
					local c=L.card
					for _,key in ipairs({"card","sticker","name","line1","line2","newBadge","cardClose","again","secondary","primary","wellSeat"})do
						local r=L[key]
						assert(r and r.x>=0 and r.y>=0 and r.w>0 and r.h>0 and right(r)<=W and bottom(r)<=H,key.." off screen at "..at..": "..(if r then rectText(r)else "nil"))
						assert(r.y>=L.top,key.." under the Roblox bar at "..at..": "..rectText(r).." top "..L.top)
					end
					for _,key in ipairs({"again","secondary","primary"})do
						local r=L[key]
						assert(r.h>=44,key.." under 44 at "..at)
						assert(r.y==L.primary.y,key.." out of the row at "..at)
						assert(bottom(r)<=H-L.foot+1,key.." too near the foot at "..at)
						assert(right(r)<=W-24-select(2,Layout.insets(safe,W,H)),key.." past the side margin at "..at)
					end
					assert(right(L.again)<=L.secondary.x and right(L.secondary)<=L.primary.x,"the keys overlap at "..at)
					assert(c.x==L.again.x and right(c)==right(L.primary),"the card's sides are the row's at "..at)
					assert(bottom(c)<L.again.y,"the card ends above the keys at "..at)
					assert(c.x>=right(L.wellSeat),"the card clears the well at "..at)
					assert(bottom(L.primary)==bottom(L.wellSeat),"the keys level with the well at "..at)
					for _,key in ipairs({"sticker","name","line1","line2","cardClose","newBadge"})do
						assert(inside(L[key],c),key.." outside the card at "..at..": "..rectText(L[key]).." in "..rectText(c))
					end
					assert(not overlaps(L.cardClose,L.name)and not overlaps(L.newBadge,L.sticker),"the close and NEW! clear of the words at "..at)
					-- "Hatch another · 8" is about 93 px at 14 px (shot-13 on an 874 x 402 phone); its key keeps room for it
					-- (733 x 391 with the iPhone's 59 px sides: 120; Spencer's 874 x 402: 147; the smallest phones about 105)
					-- (568 x 320 is an SE: no notch, so its 59 px case is not a real phone; it keeps 44 px keys)
					local wide=W>=667
					assert(L.again.w>=(if W>=733 then 112 elseif wide then 100 else Layout.MinKey),"Hatch another is "..L.again.w.." wide at "..at)
					-- "Feed now" is about 58 px at 14 px: Keep / Feed now and Done / Use it keep room for it
					local keyMin=if wide then 64 else Layout.MinKey
					assert(L.secondary.w>=keyMin and L.primary.w>=keyMin,"Done and Use it keep a thumb's width at "..at)
				end
			end
		end
		-- the iPhone 16 at its safe size with the bar: the numbers
		local L=Layout.geometry(733,391,64,{free=true,again=true,safe={l=59,r=59,b=21},close=true})
		assert(L.top==64 and L.card.y>=64 and L.cardClose.y>=64,"nothing under the Roblox bar: "..rectText(L.card))
	end)

	test("row 8: portrait: Hatch another's own row under the card, the keys under it",function()
		for _,size in ipairs({{390,844},{375,667},{428,926}})do
			local W,H=size[1],size[2]
			for _,top in ipairs({0,58})do
				local L=Layout.geometry(W,H,top,{free=true,again=true,safe={l=0,t=47,r=0,b=34}})
				local at=W.."x"..H.." top "..top
				assert(not L.landscape and L.againRow,"portrait, carded at "..at)
				assert(bottom(L.card)<L.again.y and bottom(L.again)<=L.secondary.y-8,"card, Hatch another, then the keys at "..at)
				assert(L.secondary.y==L.primary.y and right(L.secondary)<=L.primary.x,"Done and Use it side by side at "..at)
				for _,key in ipairs({"card","again","secondary","primary"})do
					local r=L[key]
					assert(r.x>=0 and r.y>=L.top and right(r)<=W and bottom(r)<=H,key.." off screen at "..at..": "..rectText(r))
				end
			end
		end
	end)

	test("row 8: the card's words: the won row's odds chip, the \"+N more\" count, the one line",function()
		local odds={rows={{id="thunderbun",name="Thunderbun",value="2.5%"},{id="velvet",name="Velvet",value="2.5%"},
			{id="teacup",name="Teacup",value="2.5%"},{id="note",label="Rounded, so the odds may not add up",info=true,value=""}}}
		assert(Words.oddsChip("Neutral",odds,"thunderbun")==Copy.get("hatch.reveal.chip.Neutral",{value="2.5%"}),"the names chip")
		assert(string.find(Words.oddsChip("Neutral",odds,"thunderbun"),"2.5%",1,true),"it says the chance")
		assert(Words.oddsChip("Rare",{rows={{id="feast",value="6%"}}},"feast")=="Rare · 6%","a tiered chip")
		assert(Words.oddsChip("Rare",odds,"missing")==""and Words.oddsChip("Rare",nil,"x")==""and Words.oddsChip("Rare",odds,nil)=="","no won row, no chip")
		assert(Words.moreCount(odds,"thunderbun")==2,"the other pieces, never the note row")
		assert(Words.moreCount(nil,"x")==0)
		assert(Words.oneLine("Feast within 3 eggs",{line="a",sub="b"})=="Feast within 3 eggs","the host's line first")
		local both=Words.oneLine("",{line="39 pieces left to find",sub="Renaming is free, any time."})
		assert(both==Copy.get("hatch.result.lineJoin",{line="39 pieces left to find",sub="Renaming is free, any time."}),"the pity line and its note")
		assert(Words.oneLine(nil,{line="",sub="4 left in today's nest"})=="4 left in today's nest","the note alone")
		assert(Words.oneLine(nil,nil)=="")
	end)

	-- Beta (63) row 8 (Spencer: "repeats with no refunds" / "and rarities for names too"): the repeat line is just
	-- "Already yours!" (a beta 62 receipt's refund is never shown), the tag names the rarity, the chip its chance.
	test("row 8: a repeated Names roll says so (no NEW!, nothing back); a new piece as before; missing fields are new",function()
		local new=Words.names({piece="thunderbun"})
		assert(new.fresh==true and new.dup==false and new.effect==Copy.get("names.reveal.line"),"a new piece")
		assert(new.rarity=="epic"and new.sticker==Copy.get("names.reveal.stickerTier.epic")and new.sticker=="EPIC NAME PIECE","the tag names the rarity")
		local dup=Words.names({piece="thunderbun",dup=true,refund=0,rarity="epic"})
		assert(dup.fresh==false and dup.dup==true and dup.refund==0,"a repeat: no NEW!")
		assert(dup.effect==Copy.get("names.reveal.dup")and dup.effect=="Already yours!","Already yours!, no Stars")
		assert(dup.sticker=="EPIC NAME PIECE","a repeat's tag keeps its rarity")
		local old=Words.names({piece="thunderbun",dup=true,refund=4})
		assert(old.effect=="Already yours!"and not string.find(old.effect,"4",1,true),"a beta 62 receipt's refund is not shown")
		for _,bad in ipairs({"4",-3,0/0,"lots"})do
			local d,r=Words.dup({dup=true,refund=bad})
			assert(d==true and r==(if bad=="4"then 4 else 0),"refund "..tostring(bad))
		end
		assert(select(1,Words.dup(nil))==false and select(1,Words.dup({dup="yes"}))==false,"only dup == true is a duplicate")
		local none=Words.names(nil)
		assert(none.name=="?"and none.rarity==nil and none.detail==""and none.tier=="Neutral"
			and none.sticker==Copy.get("names.reveal.sticker"),"no receipt: still words, untiered")
		for _,key in ipairs({"names.reveal.dup","names.reveal.stickerDup","hatch.reveal.dragSpin","hatch.result.lineJoin",
			"hatch.reveal.chip.Common","hatch.reveal.chip.Uncommon","hatch.reveal.chip.Rare","hatch.reveal.chip.Neutral",
			"names.reveal.stickerTier.common","names.reveal.stickerTier.uncommon","names.reveal.stickerTier.rare","names.reveal.stickerTier.epic"})do
			assert(Copy.has(key),"UICopy "..key)
		end
	end)

	test("row 8 (beta 63): the chip is the rarity and the piece's chance, like the other eggs' reveals",function()
		local rare=Words.names({piece="bureau",mode="r",rarity="rare"})
		assert(rare.detail=="Rare · 1.2%"and rare.detail==Copy.get("rack.reveal.detail",{rarity="Rare",percent="1.2%"}),rare.detail)
		assert(rare.tier=="Rare")
		assert(Words.names({piece="teacup",mode="r"}).detail=="Common · 3.6%","the catalogue's rarity without the receipt's")
		assert(Words.names({piece="velvet",mode="r"}).detail=="Uncommon · 2.4%")
		local epic=Words.names({piece="afterparty",mode="r"})
		assert(epic.detail=="Epic · 0.4%"and epic.tier=="Rare","epic plays the Rare stage")
		-- a restricted player's fixed piece never rolled: the rarity alone, never a chance
		local fixed=Words.names({piece="sidequest",mode="f"})
		assert(fixed.detail=="Epic"and not string.find(fixed.detail,"%",1,true),fixed.detail)
		-- an unknown rarity on the receipt falls back to the catalogue's
		assert(Words.names({piece="teacup",mode="r",rarity="mythic"}).rarity=="common")
		for rarity,tier in pairs({common="Common",uncommon="Uncommon",rare="Rare",epic="Rare"})do assert(Words.Tier[rarity]==tier)end
	end)
	test("row 11: untouched, the pet follows the reveal loop exactly",function()
		local s=Spin.new(10)
		for _,t in ipairs({10,11,13.9,14.5,17,19.99,25,40})do
			for _,back in ipairs({false,true})do
				local want=Motion.yaw(t-10,back,false)
				local got=Spin.step(s,t,1/60,back,false)
				assert(math.abs(got-want)<1e-9,"the loop at "..t)
			end
		end
		assert(Spin.step(Spin.new(0),5,1/60,false,true)==0,"Reduced Motion: still")
		-- the loop never snaps: the 3 s sway eases out before the turn (it was +8.7 degrees as the 4 s hold ended)
		for _,back in ipairs({false,true})do
			local prev,most=Motion.yaw(0,back,false),0
			for i=1,60*32 do
				local y=Motion.yaw(i/60,back,false)
				most=math.max(most,math.abs(Spin.wrap(y-prev)));prev=y
			end
			assert(most<.06,"the loop's largest step was "..most.." rad (back "..tostring(back)..")")
		end
		assert(math.abs(Motion.yaw(.75)-math.rad(10))<1e-6 and Motion.yaw(Motion.Hold-1e-6)<1e-3,"the sway's peak stays; it ends at the front")
	end)

	test("row 11: a drag holds the pet where it is shown and turns it (0.5 degrees a pixel, 0.6 on a phone; right is positive)",function()
		local s=Spin.new(0)
		local shown=Spin.step(s,6,1/60,false,false)
		Spin.grab(s,6,shown,100)
		assert(Spin.step(s,6.5,.5,false,false)==shown,"held: the loop does not carry it")
		Spin.move(s,6.6,140,false)
		assert(math.abs(Spin.step(s,6.6,.1,false,false)-(shown+math.rad(20)))<1e-9,"40 px right: +20 degrees")
		Spin.move(s,6.7,120,true)
		assert(math.abs(s.yaw-(shown+math.rad(20)-math.rad(12)))<1e-9,"20 px left on a phone: -12 degrees")
		assert(Spin.move(Spin.new(0),1,5,false)==false,"no press, no turn")
	end)

	test("row 11: a flick coasts and slows to a stop; a tap is a boop with no coast",function()
		local s=Spin.new(0)
		Spin.grab(s,1,0,0)
		for i=1,6 do Spin.move(s,1+i/60,i*12,false)end -- 12 px a frame: 360 degrees a second
		assert(Spin.release(s,1+6/60+1/60,false)=="spin"and s.mode=="coast","a flick coasts")
		-- the last 80 ms, the still release frame included (as the first hatch's): between half and all of the drag's speed
		assert(s.omega>math.rad(180)and s.omega<=math.rad(360)+1e-9,"the release speed follows the drag, "..math.deg(s.omega))
		local t,last=1.2,s.yaw
		for _=1,600 do t+=1/60;Spin.step(s,t,1/60,false,false);if s.mode~="coast"then break end end
		assert(s.mode=="rest"and s.omega==0,"it stops")
		local coast=s.yaw-last
		assert(coast>0 and coast<math.rad(360)*Spin.Tune.tau*1.1,"it coasts about omega x tau: "..math.deg(coast))
		-- capped
		local f=Spin.new(0);Spin.grab(f,1,0,0);Spin.move(f,1.01,4000,false);Spin.release(f,1.02,false)
		assert(math.abs(f.omega)<=math.rad(Spin.Tune.cap)+1e-9,"capped at 1,080 degrees a second")
		-- a tap
		local tap=Spin.new(0);Spin.grab(tap,2,.3,50);Spin.move(tap,2.05,53,false)
		assert(Spin.release(tap,2.1,false)=="tap"and tap.mode=="rest"and tap.omega==0,"a tap does not spin")
		assert(Spin.boop(tap,2.1+Spin.Tune.boop/2,false)>.3,"the boop squashes")
		assert(Spin.boop(tap,2.1+Spin.Tune.boop+.01,false)==0 and Spin.boop(tap,2.2,true)==0,"short, and none under Reduced Motion")
		-- Reduced Motion: no coast
		local r=Spin.new(0);Spin.grab(r,1,0,0);for i=1,6 do Spin.move(r,1+i/60,i*12,false)end
		assert(Spin.release(r,1.2,true)=="spin"and r.mode=="rest"and r.omega==0,"Reduced Motion: no coast")
	end)

	test("row 11: let go, it rests, then eases the short way back into the loop's front hold with no jump",function()
		local s=Spin.new(0)
		local t=0
		local function frame(dt)t+=dt;return Spin.step(s,t,dt,false,false)end
		for _=1,300 do frame(1/60)end -- 5 s in: past the front hold
		local shown=Spin.step(s,t,0,false,false)
		Spin.grab(s,t,shown,0)
		Spin.move(s,t+.05,600,false) -- 300 degrees: well past a half turn
		t+=.05;Spin.release(s,t+.5,false);t+=.5 -- held still: no coast
		assert(s.mode=="rest","it rests")
		local prev=Spin.step(s,t,0,false,false)
		local maxStep=0
		local restUntil=t+Spin.Tune.hold-.02
		local sawReturn,sawLoop=false,false
		for _=1,600 do
			local y=frame(1/60)
			if t<restUntil then assert(math.abs(y-prev)<1e-9,"still while it rests")end
			if s.mode=="return"then sawReturn=true end
			if s.mode=="loop"then sawLoop=true end
			maxStep=math.max(maxStep,math.abs(Spin.wrap(y-prev)))
			prev=y
		end
		assert(sawReturn and sawLoop,"it returned, then looped")
		-- the return turns at most ~1.5x pi/back a second (smoothstep's peak) the short way: under 0.13 rad a frame
		assert(maxStep<.13,"no jump: the largest step was "..maxStep.." rad")
		-- the loop started again at its front: right after the return it sways about the front
		local s2=Spin.new(0);Spin.grab(s2,0,math.rad(170),0);Spin.release(s2,0,false)
		local tt=Spin.Tune.hold+Spin.Tune.back+.001
		Spin.step(s2,Spin.Tune.hold,0,false,false) -- starts the return
		local y=Spin.step(s2,tt,0,false,false)
		assert(s2.mode=="loop"and math.abs(Spin.wrap(y))<=Motion.Sway+1e-6,"back at the front hold: "..math.deg(y))
		-- left almost a half turn away: the way back is chosen once, so the sway crossing the half turn never flips it
		for _,away in ipairs({math.pi-.01,-(math.pi-.01),math.pi+.01})do
			local h=Spin.new(0);Spin.grab(h,0,away,0);Spin.release(h,0,false)
			local tt,last,most=0,away,0
			for _=1,math.ceil((Spin.Tune.hold+Spin.Tune.back+1)*60)do
				tt+=1/60
				local y=Spin.step(h,tt,1/60,false,false)
				most=math.max(most,math.abs(Spin.wrap(y-last)));last=y
			end
			assert(most<.13,"no flip from "..away..": "..most)
		end
		-- Reduced Motion: it stays where it was left
		local r=Spin.new(0);Spin.grab(r,0,1,0);Spin.release(r,0,true)
		assert(Spin.step(r,60,1,false,true)==1 and r.mode=="rest","Reduced Motion: no return")
		-- a press lost mid-drag rests (then returns)
		local c=Spin.new(0);Spin.grab(c,0,.5,0);Spin.cancel(c,0)
		assert(c.mode=="rest"and Spin.step(c,.1,.1,false,false)==.5,"a cancelled drag rests")
	end)

	return{passed=#cases,cases=cases}
end
