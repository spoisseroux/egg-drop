-- Beta (58) note 5 (Spencer: the reveal's "So cute!" and the other keys sat "way too close to the bottom of the screen
-- on mobile"; artifacts/qa-2026-11-29-beta57/LOOK-BETA58.md section 2): the item reveal stage's keys (ItemStageLayout,
-- HatchItemStage.geometry). A free stage (no Hatch another, pity tray or odds tray: the gift reveals) puts its keys level
-- with the well's bottom under the text column; every stage keeps the foot rule (56 x scale, never under 24 + the safe
-- bottom; portrait 32 + the safe bottom) and the side margin (24 + safe). And the onboarding Pom Beanie's pet faced away
-- (reveal-beanie.webp): a pet shown wearing a new item or colour holds the 3/4 yaw (HatchDisplayItem.petYaw).
-- LOOK-REVEAL (qa-2026-11-29-beta58; Spencer on a phone's Paint Egg reveal: "can we fill the space and make the desc
-- font bigger / more fun?"): a free stage's words sit on a cream card from the well's top to 12 x scale above the keys
-- (portrait: the keys 16 under it), the chip, name, description and pills inside it, the NEW! sticker for a
-- first-owned result only (GiftStage.isNew). Beta 59 notes a and b: the card's sides are the keys' (Later's left, the
-- primary's right); the stage's close sits inside its top-right corner and NEW! just left of it, clear of the words.
-- Pure, no screen. Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.StageKeys)(PlayerScripts.Client).
return function(client)
	local Layout=require(client.ItemStageLayout)
	local Item=require(client.HatchDisplayItem)
	local Gift=require(client.GiftStage)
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
		local c=L.card
		-- beta 59 note a: the card's sides are the keys' (Later's left 420, the primary's right 820)
		assert(c and c.x==420 and c.y==24 and c.w==400 and c.h==250 and bottom(c)==286-12,"the card "..(if c then rectText(c)else "nil"))
		assert(Layout.textEnd(L)==bottom(L.line1)and bottom(L.line2)<=bottom(c),"the description ends in the card")
		assert(Layout.primaryRect(L,true)==L.single and Layout.primaryRect(L,false)==L.primary)
		-- the medals' quiet stage (no card) keeps the old column
		local Q=Layout.geometry(844,390,0,{free=true,card=false})
		assert(Q.card==nil and Q.newBadge==nil and Q.name.x==420 and Q.text.name==34,"no card on a quiet stage")
		assert(Layout.textEnd(Q)==286-12 and Layout.textEnd(Q)>bottom(Q.line2),"the description ends 12 above the keys")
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
								-- the keys hang 16 x scale under the card
								assert(L.card and L.secondary.y==bottom(L.card)+math.floor(16*L.s+.5),"portrait keys 16 under the card at "..at)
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

	test("LOOK-REVEAL: the card fills the free stage, 12 above the keys, the words inside it, nothing negative",function()
		local function inside(r,c)return r.x>=c.x and r.y>=c.y and right(r)<=right(c)and bottom(r)<=bottom(c)end
		local sizes={{733,391},{844,390},{956,440},{1280,720},{390,844},{812,354},{568,320},{667,375},{1920,1080},{375,667},{428,926}}
		local safes={{l=0,t=0,r=0,b=0},{l=59,t=0,r=59,b=21},{l=0,t=47,r=0,b=34}}
		for _,size in ipairs(sizes)do
			local W,H=size[1],size[2]
			for _,safe in ipairs(safes)do
				for _,top in ipairs({0,58})do
					local L=Layout.geometry(W,H,top,{free=true,safe=safe})
					local at=W.."x"..H.." safe "..safe.l.."/"..safe.b.." top "..top
					local c=L.card
					assert(c,"a free stage has its card at "..at)
					for _,key in ipairs({"card","sticker","name","line1","line2","newBadge","secondary","primary","single","wellSeat"})do
						local r=L[key]
						assert(r.x>=0 and r.y>=0 and r.w>0 and r.h>0,key.." negative at "..at..": "..rectText(r))
						assert(right(r)<=W and bottom(r)<=H,key.." off screen at "..at..": "..rectText(r))
					end
					local keyTop=math.min(L.secondary.y,L.primary.y,L.single.y)
					local gap=if L.landscape then math.floor(12*L.s+.5)else math.floor(16*L.s+.5)
					assert(bottom(c)==keyTop-gap,"the card's foot "..gap.." above the keys at "..at..": "..bottom(c).." vs "..keyTop)
					assert(c.y>=L.top,"the card under the top bar at "..at)
					for _,key in ipairs({"sticker","name","line1","line2"})do
						assert(inside(L[key],c),key.." outside the card at "..at..": "..rectText(L[key]).." in "..rectText(c))
					end
					assert(L.sticker.y+L.sticker.h<=L.name.y and bottom(L.name)<=L.line1.y and bottom(L.line1)<L.line2.y,"the words stack at "..at)
					assert(L.line1.h>=L.text.fun,"room for a Fun line at "..at)
					assert(L.newBadge.y>=L.top,"the sticker under the top bar at "..at)
					if L.landscape then
						assert(c.x>=right(L.wellSeat),"the card clears the well at "..at)
						assert(c.y<=L.wellSeat.y or c.y<=L.top+math.floor(24*L.s+.5),"the card fills up to the well's top at "..at)
					else
						assert(c.y>=bottom(L.wellSeat),"the portrait card under the well at "..at)
					end
				end
			end
		end
		-- the brief's sizes: the design's rects; the phone's, desktop's and portrait's text px
		local P=Layout.geometry(844,390,0,{free=true})
		assert(P.sticker.x==436 and P.sticker.y==36 and P.sticker.h==28 and P.sticker.w==279,"the chip "..rectText(P.sticker))
		assert(P.name.x==436 and P.name.y==80 and P.name.w==368 and P.name.h==48,"the name "..rectText(P.name))
		assert(P.line1.x==436 and P.line1.y==134 and P.line1.w==368 and P.line1.h==84,"the description "..rectText(P.line1))
		assert(P.line2.x==436 and P.line2.y==228 and P.line2.h==32,"the odds pill "..rectText(P.line2))
		assert(P.cardClose.x==773 and P.cardClose.y==27 and P.cardClose.w==44,"the close in the card's corner "..rectText(P.cardClose))
		assert(P.newBadge.w==48 and P.newBadge.x==723 and P.newBadge.y==28,"NEW! left of the close: "..rectText(P.newBadge))
		local T=P.text
		assert(T.name==44 and T.nameMin==28 and T.fun==22 and T.sticker==14 and T.pill==15 and T.new==14,"the design's text px")
		local D=Layout.geometry(1280,720,0,{free=true}).text
		assert(D.name==59 and D.fun==30 and D.sticker==19 and D.pill==20 and D.new==19,"desktop text px")
		local F=Layout.geometry(733,391,0,{free=true,safe={l=59,r=59,b=0}})
		assert(math.abs(F.s-.8)<.01 and F.text.name==35 and F.text.fun==18 and F.text.sticker==12 and F.text.pill==12 and F.text.new==12,"phone text px")
		local Pt=Layout.geometry(390,844,0,{free=true})
		assert(Pt.card.x==16 and Pt.card.y==370 and Pt.card.w==358 and Pt.card.h==250 and Pt.secondary.y==636,"portrait card "..rectText(Pt.card))
		-- odds-tray stages: no card (the close keeps the screen's corner), name 40, Fun 18
		local O=Layout.geometry(844,390)
		assert(O.card==nil and O.newBadge==nil and O.cardClose==nil and O.text.name==40 and O.text.fun==18 and O.name.x==420,"the odds-tray stage keeps its column")
		local Q=Layout.geometry(844,390,0,{free=true,card=false})
		assert(Q.cardClose==nil,"the medals' quiet stage keeps the screen's close")
		-- a stage with no close: NEW! takes the corner
		local N=Layout.geometry(844,390,0,{free=true,close=false})
		assert(N.cardClose==nil and right(N.newBadge)==right(N.card)-10 and N.newBadge.y==28,"NEW! in the corner "..rectText(N.newBadge))
	end)

	test("beta 59 notes a and b: the card's sides are the keys'; the close and NEW! inside its top-right corner, clear of the words",function()
		local function inside(r,c)return r.x>=c.x and r.y>=c.y and right(r)<=right(c)and bottom(r)<=bottom(c)end
		local function overlaps(a,b)return a.x<right(b)and b.x<right(a)and a.y<bottom(b)and b.y<bottom(a)end
		local sizes={{733,391},{844,390},{956,440},{1280,720},{390,844},{375,667},{428,926},{568,320},{812,354},{1920,1080}}
		local safes={{l=0,t=0,r=0,b=0},{l=59,t=0,r=59,b=21},{l=0,t=47,r=0,b=34}}
		for _,size in ipairs(sizes)do
			local W,H=size[1],size[2]
			for _,safe in ipairs(safes)do
				for _,top in ipairs({0,58})do
					for _,close in ipairs({true,false})do
						local L=Layout.geometry(W,H,top,{free=true,safe=safe,close=close})
						local at=W.."x"..H.." safe "..safe.l.."/"..safe.b.." top "..top.." close "..tostring(close)
						local c=L.card
						assert(c.x==L.secondary.x and c.x==L.single.x,"the card's left is Later's at "..at..": "..c.x.." vs "..L.secondary.x)
						assert(right(c)==right(L.primary),"the card's right is the primary's at "..at..": "..right(c).." vs "..right(L.primary))
						local b=L.newBadge
						assert(inside(b,c),"NEW! inside the card at "..at..": "..rectText(b).." in "..rectText(c))
						assert(not overlaps(b,L.name)and not overlaps(b,L.sticker)and not overlaps(b,L.line1),"NEW! clear of the words at "..at)
						if close then
							local x=L.cardClose
							assert(x and x.w==44 and x.h==44,"the close keeps its 44 px hit at "..at)
							assert(inside(x,c),"the close inside the card at "..at..": "..rectText(x).." in "..rectText(c))
							assert(x.x>=0 and x.y>=0 and right(x)<=W and bottom(x)<=H,"the close on screen at "..at)
							assert(x.y>=L.top,"the close under the top bar at "..at)
							-- its 30 px key 10 in from the card's top and right edges
							assert(right(c)-(right(x)-7)==10 and(x.y+7)-c.y==10,"the key 10 in at "..at..": "..rectText(x))
							assert(not overlaps(x,b),"NEW! clear of the close at "..at)
							assert(right(b)<=x.x+7,"NEW! left of the close's key at "..at)
							for _,key in ipairs({"name","sticker","line1","line2"})do
								assert(not overlaps(x,L[key]),"the close clear of "..key.." at "..at..": "..rectText(x).." / "..rectText(L[key]))
							end
						else
							assert(L.cardClose==nil,"no close, no corner rect at "..at)
						end
					end
				end
			end
		end
	end)

	test("LOOK-REVEAL: the Fun line fits up to its lines, shrinking to its floor",function()
		-- a fake measure: every character is size * .5 wide, a line is size * 1.2 high, words wrap at the width
		local function measure(text,size,width)
			local cw=size*.5;local perLine=math.max(1,math.floor(width/cw))
			local lines=math.max(1,math.ceil(#text/perLine))
			return {X=math.min(width,#text*cw),Y=lines*size*1.2}
		end
		local text=string.rep("a",60)
		assert(Layout.funFit(text,376,92,22,12,3,measure)==22,"60 characters fit three lines at 22 on the card")
		assert(Layout.funFit(string.rep("a",120),376,92,22,12,3,measure)<22,"a long line shrinks")
		assert(Layout.funFit(string.rep("a",900),376,92,22,12,3,measure)==12,"never under the floor")
		assert(Layout.funFit("",376,20,18,12,1,measure)==18)
		assert(Layout.funFit(text,380,22,18,12,1,measure)<=12,"one line on the odds-tray stage")
	end)

	test("LOOK-REVEAL: NEW! for a first-owned result only (GiftStage.isNew)",function()
		for _,record in ipairs({{kind="paint",item="pot_rose"},{kind="toy",item="ball"},{kind="outfit",item="pom_beanie"},
			{kind="rack",item="pom_beanie"},{kind="rackToy",item="ball_pink",toy="ball"},{kind="rackDeck",item="plate_moon"},
			{kind="rackPaint",item="colour_mint",paintKind="colour"},{kind="nest",gift="hat",item="pom_beanie"},
			{kind="nest",gift="charm",item="nest_charm"},{kind="nest",gift="toy",item="ball"}})do
			assert(Gift.isNew(record)==true,"new: "..record.kind.." "..tostring(record.gift))
		end
		for _,record in ipairs({{kind="nest",gift="stars",item="stars",stars=20},{kind="rackPaint",item="colour_mint",owned=true},
			{kind="rack",item="pom_beanie",duplicate=true},{kind="mystery",item="x"},{kind="paint"},"paint"})do
			assert(Gift.isNew(record)==false,"not new: "..(if type(record)=="table"then tostring(record.kind)else record))
		end
		local words=Gift.words({kind="rackPaint",item="colour_mint",rarity="common"},{text=function(key)return key end,eggName="Paint Egg"})
		assert(words.fresh==true and words.egg=="Paint Egg","the words carry NEW! and the egg pill")
		local stars=Gift.words({kind="nest",gift="stars",item="stars",stars=20},{text=function(key)return key end})
		assert(stars.fresh==false and stars.egg==nil,"Stars: no NEW!, no egg pill")
	end)

	test("the top bar: the layout moves down, the foot stays measured from the screen's foot",function()
		local L=Layout.geometry(844,390,58,{free=true})
		assert(L.top==58 and L.H==390 and L.wellSeat.y>=58)
		assert(390-bottom(L.primary)>=math.max(56*L.s,24)-1,"the foot under a top bar")
		assert(bottom(L.primary)==bottom(L.wellSeat))
	end)

	test("beta 61 row 16: the Names and Snack Egg reveals (odds tray): the close top right under the bar, the well and words below it",function()
		-- names-reveal.webp / snack-reveal.webp: the close sat at the bottom right and the well under the Roblox bar. The
		-- full-screen hosts never slide, so the capsule shot's CoverShift read as a ~430 px safe top: that bogus top is
		-- ignored now (and the stage no longer takes the slide off a root that does not move).
		local function overlaps(a,b)return a.x<b.x+b.w and b.x<a.x+a.w and a.y<b.y+b.h and b.y<a.y+a.h end
		-- bar.maxX: where the bar's free space ends (a phone's runs to the right edge; a PC's stops at its right buttons)
		local safes={{l=0,t=0,r=0,b=0},{l=59,t=0,r=59,b=21},{l=0,t=431,r=0,b=0},{l=0,t=0/0,r=0,b=0}}
		for _,size in ipairs({{733,391},{844,390},{667,375},{852,393},{874,402}})do
			local W,H=size[1],size[2]
			local bars={{height=58,maxX=W},{height=58,maxX=W-120},{height=44,maxX=W-100},false}
			for bi=1,4 do
				local bar=bars[bi] or nil
				for _,safe in ipairs(safes)do
					local top=Layout.topClear(safe,bar,H)
					local L=Layout.geometry(W,H,top,{free=false,safe=safe})
					local x,y,sz=Layout.closeRect(W,H,L.phone,safe,bar)
					local close={x=x,y=y,w=sz,h=sz}
					local at=W.."x"..H.." bar "..tostring(bar and bar.height).." safe t "..tostring(safe.t)
					assert(top<H*.25,"the top clear is the bar's, not a misread inset, at "..at)
					assert(right(close)>=W*.85 and y+sz<=H*.4,"the close is in the top-right corner at "..at..": "..rectText(close))
					if bar then
						if bar.maxX<right(close)then assert(y>=bar.height,"the close is under the Roblox bar's right buttons at "..at)
						else assert(y<bar.height,"a free bar row: the close sits in it, beside the Roblox buttons, at "..at)end
						for _,key in ipairs({"wellSeat","sticker","name"})do assert(L[key].y>=bar.height,key.." under the bar at "..at)end
					end
					for _,key in ipairs({"wellSeat","sticker","name","line1","line2","tray","secondary","primary","again","pityTray"})do
						local r=L[key]
						assert(r.x>=0 and right(r)<=W and bottom(r)<=H,key.." on screen at "..at..": "..rectText(r))
						assert(not overlaps(close,r),"the close covers "..key.." at "..at..": "..rectText(close).." "..rectText(r))
					end
					assert(bottom(L.tray)<=L.primary.y and bottom(L.primary)<=H-L.foot+1,"the tray and keys fit at "..at)
				end
			end
		end
		assert(Layout.insetTop({t=431},391)==0 and Layout.insetTop({t=47},844)==47 and Layout.insetTop(nil,391)==0)
	end)

	test("reveal-beanie: a pet shown wearing a new item or colour starts at the 3/4 yaw (beta 61: the reveal loop turns it from there)",function()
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
