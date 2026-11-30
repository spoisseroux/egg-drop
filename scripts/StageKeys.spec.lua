-- Beta (58) note 5 (Spencer: the reveal's "So cute!" and the other keys sat "way too close to the bottom of the screen
-- on mobile"; artifacts/qa-2026-11-29-beta57/LOOK-BETA58.md section 2): the item reveal stage's keys (ItemStageLayout,
-- HatchItemStage.geometry). A free stage (no Hatch another, pity tray or odds tray: the gift reveals) puts its keys level
-- with the well's bottom under the text column; every stage keeps the foot rule (56 x scale, never under 24 + the safe
-- bottom; portrait 32 + the safe bottom) and the side margin (24 + safe). And the onboarding Pom Beanie's pet faced away
-- (reveal-beanie.webp): a pet shown wearing a new item or colour holds the 3/4 yaw (HatchDisplayItem.petYaw).
-- Pure, no screen. Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.StageKeys)(PlayerScripts.Client).
return function(client)
	local Layout=require(client.ItemStageLayout)
	local Item=require(client.HatchDisplayItem)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function bottom(r)return r.y+r.h end
	local function right(r)return r.x+r.w end
	local function rectText(r)return string.format("{%d,%d,%d,%d}",r.x,r.y,r.w,r.h)end
	local Keys={"secondary","primary","single"}

	test("the free stage on the 844 x 390 design: well 24,24,380,310; keys at y 286, level with the well; one key 240 at x 420",function()
		local L=Layout.geometry(844,390,0,{free=true})
		local w=L.wellSeat
		assert(w.x==24 and w.y==24 and w.w==380 and w.h==310,"the well "..rectText(w))
		assert(L.secondary.x==420 and L.secondary.y==286 and L.secondary.w==196 and L.secondary.h==48,"Later "..rectText(L.secondary))
		assert(L.primary.x==626 and L.primary.y==286 and L.primary.w==194 and right(L.primary)==820,"the primary "..rectText(L.primary))
		assert(L.single.x==420 and L.single.y==286 and L.single.w==240,"one key "..rectText(L.single))
		assert(bottom(L.primary)==bottom(w)and bottom(L.secondary)==bottom(w)and bottom(w)==334,"keys level with the well")
		assert(390-bottom(L.primary)==56 and L.foot==56,"the foot is 56")
		assert(L.secondary.x>=right(w),"the keys sit under the text column, not the well")
		assert(Layout.textEnd(L)==286-12 and Layout.textEnd(L)>bottom(L.line2),"the description ends 12 above the keys")
		assert(Layout.primaryRect(L,true)==L.single and Layout.primaryRect(L,false)==L.primary)
	end)

	test("a stage with the odds tray keeps its layout and lifts its key row by the foot rule",function()
		local L=Layout.geometry(844,390)
		assert(not L.free and L.single==nil and Layout.primaryRect(L,true)==L.primary,"one key stays in the primary's place")
		assert(L.wellSeat.x==24 and L.wellSeat.y==20 and L.tray.x==420 and L.primary.x==626 and L.secondary.x==420)
		assert(bottom(L.primary)==334 and L.primary.y==L.again.y and L.again.y==L.pityTray.y,"the key row at 286-334 (was 322-370)")
		assert(bottom(L.tray)<=L.primary.y-6 and bottom(L.wellSeat)<=L.again.y-8,"the tray and the well end above the row")
		assert(Layout.textEnd(L)==L.tray.y-2,"the lines end at the tray")
	end)

	test("every size, free or not, with and without a safe area: on screen, the foot and side rules, 44 px keys",function()
		local sizes={{812,354},{844,390},{568,320},{667,375},{926,428},{1280,720},{1649,734},{1920,1080},{390,844},{375,667},{428,926}}
		local safes={{l=0,t=0,r=0,b=0},{l=47,t=0,r=47,b=21},{l=0,t=47,r=0,b=34}}
		for _,size in ipairs(sizes)do
			local W,H=size[1],size[2]
			for _,safe in ipairs(safes)do
				for _,free in ipairs({true,false})do
					for _,top in ipairs({0,58})do
						local L=Layout.geometry(W,H,top,{free=free,safe=safe})
						local at=W.."x"..H.." free "..tostring(free).." safe "..safe.l.."/"..safe.b.." top "..top
						for _,key in ipairs({"wellCentre","wellSeat","again","pityTray","sticker","name","tray","secondary","primary","single"})do
							local r=L[key]
							if r then assert(r.x>=0 and r.y>=0 and right(r)<=W and bottom(r)<=H,key.." off screen at "..at..": "..rectText(r))end
						end
						local foot=if L.landscape then math.max(56*L.s,24+safe.b)else 32+safe.b
						for _,key in ipairs(Keys)do
							local r=L[key]
							if r then
								assert(r.h>=44,key.." under 44 at "..at)
								assert(bottom(r)<=H-foot+1,key.." too near the foot at "..at..": "..bottom(r).." > "..(H-foot))
								assert(right(r)<=W-(if L.landscape then 24 else 0)-safe.r,key.." past the side margin at "..at)
								assert(r.y>=L.top,key.." under the top bar at "..at)
							end
						end
						assert(L.primary.x>=right(L.secondary),"the keys overlap at "..at)
						if L.landscape then
							assert(L.secondary.x>=right(L.wellSeat),"the keys reach under the well at "..at)
							if free then assert(bottom(L.primary)==bottom(L.wellSeat),"free keys level with the well at "..at)end
							assert(L.wellSeat.x>=math.floor(safe.l*.5)-1,"the well at most half under the notch at "..at)
							assert(right(L.name)<=W-safe.r*.5+1,"the words clear of the right inset at "..at)
						else
							if free then
								-- the text block (the effect or fun line, then the host line) ends 16 x scale over the keys
								local block=L.line1.y+L.line1.h+2+L.line2.h*2+2
								assert(L.secondary.y>=block+math.floor(16*L.s)-2,"portrait keys under the text block at "..at)
							else
								assert(bottom(L.again)<=L.secondary.y-8,"Hatch another above the keys at "..at)
							end
						end
						assert(Layout.textEnd(L)>L.line1.y,"the lines have room at "..at)
					end
				end
			end
		end
	end)

	test("Studio 733 x 391 (iPhone 16) and phones: keys on screen, a tall well, free keys level with it, a slid stage's bogus inset ignored",function()
		local sizes={{733,391},{667,375},{800,360},{852,393},{956,440},{874,402}}
		-- a real iPhone's insets, none, and the slid stage's misreading (its CoverShift read as a ~490 px safe bottom)
		local safes={{l=0,t=0,r=0,b=0},{l=59,t=0,r=59,b=21},{l=0,t=0,r=0,b=489},{l=400,t=0,r=-3,b=0/0}}
		for _,size in ipairs(sizes)do
			local W,H=size[1],size[2]
			for _,safe in ipairs(safes)do
				for _,free in ipairs({true,false})do
					for _,top in ipairs({0,64})do
						local L=Layout.geometry(W,H,top,{free=free,safe=safe})
						local at=W.."x"..H.." free "..tostring(free).." safe b "..tostring(safe.b).." top "..top
						for _,key in ipairs({"secondary","primary","single","again","pityTray"})do
							local r=L[key]
							if r then assert(r.x>=0 and r.y>=top and right(r)<=W and bottom(r)<=H and r.h>=44,key.." off screen at "..at..": "..rectText(r))end
						end
						-- free: 60% of the screen; with the odds tray (its key row under the well): 60% of the room under the top bar
						local room=if free then H else H-top
						assert(L.wellSeat.h>=.6*room,"the well is "..L.wellSeat.h.." tall (under 60% of "..room..") at "..at)
						assert(L.wellSeat.w>=L.wellSeat.h,"the well is no strip at "..at)
						if free then assert(bottom(L.primary)==bottom(L.wellSeat)and bottom(L.secondary)==bottom(L.wellSeat),"free keys level with the well at "..at)end
					end
				end
			end
		end
		local l,r,b=Layout.insets({l=59,r=59,b=489},733,391)
		assert(l==59 and r==59 and b==0,"a bottom inset of 489 is a misreading")
		l,r,b=Layout.insets(nil,733,391);assert(l==0 and r==0 and b==0)
	end)

	test("the top bar: the layout moves down, the foot stays measured from the screen's foot",function()
		local L=Layout.geometry(844,390,58,{free=true})
		assert(L.top==58 and L.H==390 and L.wellSeat.y>=58)
		assert(390-bottom(L.primary)>=math.max(56*L.s,24)-1,"the foot under a top bar")
		assert(bottom(L.primary)==bottom(L.wellSeat))
	end)

	test("reveal-beanie: a pet shown wearing a new item or colour faces the camera at the 3/4 yaw and never turns",function()
		assert(Item.StillYaw==-.35,"the cards' 3/4 yaw (CardPreviewCache.Yaw)")
		for _,toyYaw in ipairs({0,math.rad(9),math.rad(18)})do
			assert(Item.petYaw({toyYaw=toyYaw},nil,true)==Item.StillYaw,"the flight's toyYaw never turns a still pet")
		end
		local wings={yaw=-math.rad(35),pull=1.15}
		assert(Item.petYaw({toyYaw=math.rad(18)},wings,true)==wings.yaw,"Angel Wings keep their own pose")
		-- the finish Bear (QA R2) still turns with the item
		assert(Item.petYaw({toyYaw=math.rad(18)},nil,false)==math.rad(18)and Item.petYaw(nil,nil,false)==0)
	end)

	return{passed=#cases,cases=cases}
end
