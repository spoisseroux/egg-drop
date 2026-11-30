-- Beta (58) note 4 (Spencer: "the todays picks on all of the eggs looks weird on phone, when scrolling the head
-- dissappears too, the ui looks very crude and not mobile sized"; artifacts/qa-2026-11-29-beta57/LOOK-BETA58.md section
-- 1, then section 3: Hatch eggs' shell, header and tiles): the Today's picks sheet's layout (RackPicksLayout) and its previews' framing.
-- The phone's 76 px horizontal cards in two columns fit the window (the old ~350 px cards never did, so the "card
-- middle in the window" rule took the preview away mid-scroll); a card keeps its preview while any part of it shows,
-- plus a row either side, at most 10 (phone) / 12 (desktop); opening lands on a row's top.
-- Pure, no screen. Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.PicksLayout)(PlayerScripts.Client).
return function(client)
	local Layout=require(client.RackPicksLayout)
	local Cache=require(client.CardPreviewCache)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function inside(r,W,H)return r.x>=0 and r.y>=0 and r.x+r.w<=W and r.y+r.h<=H end
	local function near(a,b,e)return math.abs(a-b)<=(e or 1e-6)end
	-- the beta 57 phone's sheet (844 x 390 under the top bar), a small phone's, and desktop sheets
	local Phone={{724,332},{812,330},{568,280},{640,300}}
	local Desktop={{900,600},{960,640},{1180,720},{760,560}}

	test("phone: Kit.sheet's 8 px inset, the compact header 60 with its back key, the notice, 2 columns of 76 px tiles, no bottom bar",function()
		for _,size in ipairs(Phone)do
			local W,H=size[1],size[2]
			for _,notice in ipairs({false,true})do
				local L=Layout.sheet(W,H,9,{phone=true,notice=notice})
				local at=W.."x"..H.." notice "..tostring(notice)
				assert(L.cols==2 and L.gap==8 and L.lip==3 and L.card.h==76 and L.S.inset==8 and L.S.header==60,"the phone grid at "..at)
				assert(L.lip<L.gap,"the lip sits inside the gap at "..at)
				assert(L.col.x==20 and L.list.x==L.col.x and Layout.Origin==3,"the list 3 px inside its column at "..at)
				assert(L.well.x==6 and L.well.y==6 and L.well.w==64 and L.well.h==64,"the 64 px well on the left at "..at)
				assert(L.card.h>=L.well.y+L.well.h+6,"the well sits inside the card at "..at)
				assert(L.words.name.x>=L.well.x+L.well.w+8 and L.words.name.x+L.words.name.w<=L.card.w,"the words right of the well at "..at)
				assert(L.words.pill.y+L.words.pill.h<=L.card.h-6 and L.words.name.y+L.words.name.h<=L.words.pill.y,"name on top, pill under it at "..at)
				assert(L.S.name==14 and L.S.pillH==20 and L.S.pill==12 and L.S.counter==14)
				local inner=L.list.w-Layout.Origin*2-Layout.Gutter
				assert(L.cols*L.card.w+(L.cols-1)*L.gap<=inner,"the two columns fit at "..at)
				assert(L.card.h*2+L.gap<=L.list.h,"two whole rows fit the window at "..at)
				if H>=320 then
					-- three rows, or two and a clear peek of the third (never a shrunk tile)
					local three=3*L.card.h+2*L.gap+L.lip+Layout.Origin<=L.list.h
					assert(three or L.list.h>=2*L.pitch+24,"three rows or two and a peek at "..at)
				end
				assert(L.key==nil and L.list.y+L.list.h==H-L.S.inset-L.S.bottom,"no bottom bar, the list ends on the sheet at "..at)
				assert(L.list.y>=L.S.header,"the list under the header at "..at)
				assert(L.back.w>=44 and L.back.h>=44 and inside(L.back,W,H)and L.back.y+L.back.h<=L.S.header,"the back key's 44 px hit in the header at "..at)
				if notice then
					assert(L.notice.h==26 and L.notice.y>=L.S.header and L.list.y>=L.notice.y+L.notice.h,"the notice under the header at "..at)
				else assert(L.notice==nil)end
				-- the colour chip: 18 px, 4 in from the well's bottom right (outside its 2 px ring)
				assert(L.chip.size==18 and L.chip.x+L.chip.size+Layout.Ring+Layout.ChipInset==L.well.w and L.chip.y+L.chip.size+Layout.Ring+Layout.ChipInset==L.well.h)
				-- the footer is the scroll's last item, under the last row's lip
				local _,lastY=Layout.cardAt(L,9)
				assert(L.footer.y>=lastY+L.card.h+L.lip and L.canvas>=L.footer.y+L.footer.h,"the footer after the last row at "..at)
				for i=1,9 do
					local x,y=Layout.cardAt(L,i)
					assert(x>=Layout.Origin and x+L.card.w<=L.list.w-Layout.Gutter and y+L.card.h<=L.canvas,"card "..i.." in the scroll at "..at)
				end
			end
		end
	end)

	test("desktop: the header 84, 3 columns (4 at 960 wide and up) of vertical tiles, a square well up to 176 over 64 px, the B key",function()
		for _,size in ipairs(Desktop)do
			local W,H=size[1],size[2]
			local L=Layout.sheet(W,H,12,{phone=false,notice=true})
			local at=W.."x"..H
			assert(L.cols==(if W>=960 then 4 else 3),"columns at "..at)
			assert(L.gap==12 and L.lip==4 and L.pad==24 and L.S.header==84 and L.well.w==L.well.h and L.well.w<=176 and L.card.h==L.well.h+64,"the vertical tile at "..at)
			assert(L.well.x>=0 and L.well.x+L.well.w<=L.card.w,"the well inside the card at "..at)
			assert(L.words.name.y>=L.well.y+L.well.h and L.words.pill.y+L.words.pill.h<=L.card.h,"the words under the well at "..at)
			assert(L.cols*L.card.w+(L.cols-1)*L.gap<=L.list.w-Layout.Origin*2-Layout.Gutter,"the columns fit at "..at)
			assert(L.card.h<=L.list.h,"a whole card fits the window at "..at)
			assert(L.key and L.key.w==168 and L.key.h==44 and inside(L.key,W,H)and L.key.x+L.key.w==W-L.pad and L.key.y>=L.list.y+L.list.h,"the green B key bottom right at "..at)
			assert(L.notice.h==32 and L.notice.y>=84 and L.chip.size==22 and inside(L.back,W,H))
		end
	end)

	test("narrow sheets (code review): widths never negative, a column drops before a card gets too narrow, the row drops the pill's word, then the %",function()
		for _,case in ipairs({{366,640,true},{300,500,true},{220,400,true},{200,200,true},{420,500,false},{300,400,false},{200,200,false}})do
			local W,H,phone=case[1],case[2],case[3]
			local L=Layout.sheet(W,H,7,{phone=phone,notice=true})
			local at=W.."x"..H.." phone "..tostring(phone)
			assert(L.card.w>=0 and L.list.w>=0 and L.list.h>=0 and L.footer.w>=0,"no negative size at "..at)
			for _,r in pairs(L.words)do assert((r.w or 0)>=0,"a negative words width at "..at)end
			assert(L.well.w>=0 and L.well.h>=0 and L.chip.x>=0 and L.chip.y>=0,"the well at "..at)
			if L.cols>1 then assert(L.card.w>=L.S.minCard,"a too-narrow card kept its column at "..at)end
			if not phone then assert(L.well.x+L.well.w<=math.max(L.card.w,L.well.w)and L.well.w<=math.max(0,L.card.w-12),"the desktop well fits its card at "..at)end
		end
		assert(Layout.sheet(366,640,7,{phone=true}).cols==2 and Layout.sheet(260,640,7,{phone=true}).cols==1,"a phone sheet drops to one column")
		-- the words row (room, pill, %): word + %, then dot + %, then the dot alone, then nothing
		local F=Layout.fitRow
		local a=F(140,70,30);assert(a.pill=="word"and a.value)
		local b=F(74,70,30);assert(b.pill=="dot"and b.value,"\"Sparkle\" in a 74 px row: a dot and the %")
		local c=F(20,70,30);assert(c.pill=="dot"and not c.value,"no room for the %: the dot alone")
		local d=F(4,70,30);assert(d.pill==nil and not d.value)
		local e=F(-12,70,30);assert(e.pill==nil and not e.value,"a negative room shows nothing")
		local f=F(40,nil,30);assert(f.pill==nil and f.value);assert(not F(20,nil,30).value)
		-- the beta 57 phone's words row is wide enough for "Legendary" and "100%"
		local L=Layout.sheet(724,332,9,{phone=true,notice=true})
		assert(F(L.words.value.w,72,40).pill=="word","the phone row at 724 keeps the word")
	end)

	test("previews: a partly shown card stays live, a row either side joins, the caps hold, every shown card is live",function()
		for _,case in ipairs({{724,332,true,14},{568,280,true,9},{900,640,false,15},{1180,720,false,24}})do
			local W,H,phone,n=case[1],case[2],case[3],case[4]
			local L=Layout.sheet(W,H,n,{phone=phone,notice=true})
			local window=L.list.h
			assert(L.live==(if phone then 10 else 12))
			local most=math.max(0,L.canvas-window)
			for at=0,most,3 do
				local list,set=Layout.live(L,at,window)
				assert(#list<=L.live,"over the cap")
				local shown=0
				for i=1,n do
					local _,y=Layout.cardAt(L,i)
					if Layout.showing(y,L.card.h,at,window)then shown+=1 end
				end
				for i=1,n do
					local _,y,r=Layout.cardAt(L,i)
					if Layout.showing(y,L.card.h,at,window)and shown<=L.live then
						assert(set[i],"card "..i.." shows (part of it) but has no preview at scroll "..at.." ("..W.."x"..H..")")
					end
				end
				-- shown cards come first in the list
				local seenNear=false
				for _,i in ipairs(list)do
					local _,y=Layout.cardAt(L,i)
					local s=Layout.showing(y,L.card.h,at,window)
					if not s then seenNear=true else assert(not seenNear,"a shown card after a buffered one")end
				end
			end
		end
		-- the regression: a card whose middle has left the window but whose head still shows keeps its preview
		local L=Layout.sheet(724,332,8,{phone=true,notice=true})
		local _,y=Layout.cardAt(L,1)
		local at=y+math.floor(L.card.h*.7) -- 70% of the first row scrolled away, its middle out of the window
		assert(y+L.card.h*.5<at,"its middle is out")
		local _,set=Layout.live(L,at,L.list.h)
		assert(set[1]and set[2],"the first row still shows: live")
		-- one row above and below the shown ones (room under the cap)
		local M=Layout.sheet(724,332,20,{phone=true,notice=false})
		local row=4;local top=Layout.Origin+row*M.pitch
		local list2,set2=Layout.live(M,top,M.pitch*2-M.gap)
		assert(not set2[(row-2)*2+1],"two rows above: none")
		assert(set2[(row-1)*2+1]and set2[(row-1)*2+2],"the row above joins")
		assert(set2[(row+2)*2+1]and set2[(row+2)*2+2],"the row below joins")
		assert(#list2<=M.live)
	end)

	test("opening lands on a row's top, the tapped card in view",function()
		for _,case in ipairs({{724,332,true,14},{724,332,true,3},{568,280,true,9},{900,640,false,15}})do
			local L=Layout.sheet(case[1],case[2],case[4],{phone=case[3],notice=true})
			local window=L.list.h
			for focus=1,case[4]do
				local at=Layout.landing(L,focus,window)
				assert(at%L.pitch==0,"a row top for card "..focus)
				assert(at<=math.max(0,L.canvas-window),"inside the scroll for card "..focus)
				local _,y=Layout.cardAt(L,focus)
				assert(Layout.showing(y,L.card.h,at,window),"card "..focus.." in view")
			end
			assert(Layout.landing(L,nil,window)==0 and Layout.landing(L,999,window)<=math.max(0,L.canvas-window))
		end
	end)

	test("framing per slot: head and shoulders, head to belly, the wings pose, the whole pet; fitted with 10% headroom",function()
		assert(Cache.framing("Hat")=="head"and Cache.framing("Eyewear")=="head"and Cache.framing("Mouth")=="head"and Cache.framing("Cheek")=="head")
		assert(Cache.framing("EarPiercing")=="head"and Cache.framing("Eyes")=="head")
		assert(Cache.framing("Neck")=="neck"and Cache.framing("Back")=="wings")
		assert(Cache.framing("Shirt")=="whole"and Cache.framing("Ankle")=="whole"and Cache.framing("Wrist")=="whole"and Cache.framing("Tail")=="whole")
		assert(Cache.framing(nil)=="whole"and Cache.framing(5)=="whole")
		assert(Cache.Headroom==1.1 and Cache.Yaw==-.35)
		-- a pet 2 wide, 3 tall, 1.6 deep (a hat on top), a 30 degree camera into a square well
		local box={minX=-1,minY=0,minZ=-.8,maxX=1,maxY=3,maxZ=.8}
		local fov=30;local tanV=math.tan(math.rad(fov/2))
		for _,f in ipairs({"head","neck","wings","whole"})do
			local s=Cache.shot(box,f,fov,1)
			assert(near(s.high,3),f.." keeps the top (the hat) in")
			assert(near(s.low,3-3*Cache.Band[f]),f.." band")
			assert(near(s.y,(s.low+s.high)/2)and near(s.x,0)and near(s.z,0))
			-- at the box's front face the frame's half height holds the band and the half width with 10% to spare
			local half=(s.distance-.8)*tanV
			assert(half>=(s.high-s.low)/2*1.1-1e-6 and half>=1*1.1-1e-6,f.." fits")
			assert(near(half,math.max((s.high-s.low)/2,1)*1.1,1e-6),f.." fits tightly (nothing small in the well)")
		end
		assert(Cache.Band.head<Cache.Band.neck and Cache.Band.neck<1 and Cache.Band.whole==1 and Cache.Band.wings==1)
		-- a wide frame fits the height; a tall narrow one the width
		local wide=Cache.shot(box,"whole",fov,2);local narrow=Cache.shot(box,"whole",fov,.5)
		assert(near((wide.distance-.8)*tanV,1.5*1.1,1e-6),"wide: the height decides")
		assert(near((narrow.distance-.8)*tanV*.5,1*1.1,1e-6),"narrow: the width decides")
	end)

	return{passed=#cases,cases=cases}
end
