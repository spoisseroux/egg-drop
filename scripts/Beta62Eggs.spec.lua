-- Beta (62) rows 6, 12, 13 and 14 (qa-2026-11-30-beta62/FEEDBACK.md): the Customization Egg's heading and picks title
-- say "Today's customizations" and the pane's heading row never overlaps; a charm card frames the charm (it floated
-- above the head and was cut off); every Hatch eggs tile name is one size with "…" (EggTileText); the sheet of every
-- name piece sits in the safe area under the Roblox controls, built like the picks sheet (NamePiecesSheet.layout);
-- the Deck Egg's cards get a landscape well, the landscape Pocket Deck (RackArt.deckRects) and a pile of big balls
-- (RackArt.ballPile). Pure, no screen. Offline: scripts/run_dash_server_specs.py.
-- Studio: require(PlayerScripts.Client.ZZSpecs.Beta62Eggs)(PlayerScripts.Client).
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Copy=require(Shared.UICopy)
	local Text=require(client.EggTileText)
	local Sheet=require(client.NamePiecesSheet)
	local Layout=require(client.RackPicksLayout)
	local Cache=require(client.CardPreviewCache)
	local Rack=require(client.RackShop)
	local Picks=require(client.RackPicks)
	local Art=require(client.RackArt)
	local Assets=require(client.DeckAssets)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function measurer(text)return function(size)return #text*size*.56 end end
	local function within(r,x,y,w,h)return r.x>=x and r.y>=y and r.x+r.w<=x+w+1e-6 and r.y+r.h<=y+h+1e-6 end

	test("row 6: the Customization Egg's list heading and its picks sheet say Today's customizations",function()
		local want="Today's customizations"
		assert(Copy.get("colours.egg.label")==want and Copy.get("colours.egg.title")==want,"the rack egg's label and title")
		assert(Copy.get("rack.paintTitle")==want,"the Paint Egg's picks sheet")
		assert(Rack.paintSheet({},{},{}).title==want,"paintSheet's title")
		assert(Rack.Kinds.paint.label=="colours.egg.label"and Rack.Kinds.paint.title=="colours.egg.title")
		-- British "colour" stays everywhere else
		assert(Copy.get("colours.egg.line")=="New colours every day"and string.find(Copy.get("hatch.egg.paint.description"),"colours",1,true))
	end)
	test("row 6: the pane's heading row: the heading keeps its width, the line takes the rest, never overlapping",function()
		-- the iPhone pane's words column (~284 px): TODAY'S CUSTOMIZATIONS (~140) and New colours every day (~120)
		local s=Text.headSplit(284,140,120)
		assert(s.label>=140 and s.perX>=s.label+Text.HeadGap and s.perX+s.per==284 and s.per>=120,"both whole")
		-- short words: half the row each, as before
		local short=Text.headSplit(284,30,90)
		assert(short.label==142 and short.perX==150,"half and half")
		-- too long for both: the heading whole, the line truncates (but keeps at least a quarter)
		local long=Text.headSplit(284,200,150)
		assert(long.label==200 and long.perX==208 and long.per==76 and long.per>=math.floor(284/4))
		local huge=Text.headSplit(284,400,150)
		assert(huge.label+Text.HeadGap+huge.per<=284 and huge.per>=math.floor(284/4)and huge.label>=142,"never past the row")
		assert(Text.headSplit(0,10,10).label==0)
	end)
	test("row 6: a charm card frames the charm: its box includes the charm and the band keeps it whole",function()
		assert(Picks.framing({kind="paint",paintKind="charm",paintId="snowflake"},"pip")=="charm")
		assert(Picks.framing({kind="charm"},"pip")=="charm")
		assert(Picks.framing({kind="paint",paintKind="colour"},"pip")=="whole")
		assert(Cache.WithCharm.charm==true and Cache.WithCharm.whole==nil,"only a charm card measures the charm")
		-- a pet 0..3 tall with the charm floating 3.3..3.9: the shot keeps the charm's top and the head under it
		local box={minX=-1,minY=0,minZ=-1,maxX=1,maxY=3.9,maxZ=1}
		local shot=Cache.shot(box,"charm",30,1)
		assert(shot.high==3.9,"the charm's top in the frame")
		assert(shot.low<=3.0-.9 and shot.low>0,"the head and shoulders under it, not the feet: "..shot.low)
		local whole=Cache.shot({minX=-1,minY=0,minZ=-1,maxX=1,maxY=3,maxZ=1},"whole",30,1)
		assert(whole.high==3 and whole.high<3.3,"the old framing stopped under the charm")
	end)
	test("row 12: every tile name is one size on one line; a long one truncates with …, never shrinks or wraps",function()
		for _,phone in ipairs({false,true})do
			local size=if phone then 15 else 18
			local h=if phone then 44 else 72
			local short=Text.fit(if phone then 109 else 200,h,phone,measurer("Toy Egg"))
			local long=Text.fit(84,h,phone,measurer("Customization Egg"))
			assert(short.size==size and long.size==size,"one size")
			assert(short.lines==1 and long.lines==1 and long.truncated and not short.truncated,"one line, the long one truncated")
			assert(short.showLine and long.showLine,"the line under it always shows")
			assert(long.nameY>=0 and long.lineY>=long.nameY+long.nameH and long.lineY+Text.lineHeight(phone)<=h,"inside the tile")
		end
		assert(Text.Sizes.floor==nil and Text.Sizes.phoneFloor==nil,"no shrink floor left")
	end)
	test("row 13: the sheet of every piece sits in the safe area, under the Roblox controls, like the picks sheet",function()
		-- iPhone 16 landscape's safe area (733 x 391), a small phone's, desktops; the controls' keep-out 58 + 2
		for _,s in ipairs({{733,391,true},{667,375,true},{844,390,true},{1366,768,false},{1920,1080,false}})do
			local W,H,phone,top=s[1],s[2],s[3],60
			local L=Sheet.layout(W,H,40,phone,top)
			local at=W.."x"..H
			local P=L.panel
			assert(P.x>=0 and P.x+P.w<=W and P.y>=top and P.y+P.h<=H,"inside the safe area and under the controls at "..at)
			assert(L.header==(if phone then 60 else 84),"Kit.header's height at "..at)
			if phone then assert(P.w==W and P.y==top and P.y+P.h==H and L.S.inset==8,"a phone: Kit.sheet filling the safe area at "..at)end
			assert(within(L.back,0,0,P.w,L.header)and L.back.w>=44 and L.back.h>=44,"the back key's 44 px hit in the header at "..at)
			assert(L.line.y>=L.header and L.list.y>=L.line.y+L.line.h,"the count under the header, the list under it at "..at)
			assert(within(L.list,0,0,P.w,P.h)and L.list.h>=L.cellH,"the list inside the panel at "..at)
			assert(L.cols>=2 and L.cols*L.cellW+(L.cols-1)*L.gap<=L.list.w-Sheet.Origin*2-Sheet.Gutter,"cells inside the list at "..at)
			assert(L.lip<L.gap,"a tile's lip inside the gap at "..at)
			assert(L.scrolls==(L.canvas>L.list.h),"scrolls when it must at "..at)
			local x,y=Sheet.cellAt(L,40)
			assert(x+L.cellW<=L.list.w and y+L.cellH+L.lip<=L.canvas,"the last piece inside the canvas at "..at)
			if phone then assert(L.cellH>=40 and L.cellW>=120,"tappable, readable cells at "..at)end
		end
		-- a short list on desktop: the panel only as tall as it needs, centred under the controls
		local few=Sheet.layout(1920,1080,6,false,60)
		assert(few.panel.h<1080-60-48 and few.panel.y>60 and not few.scrolls,"a short sheet")
	end)
	test("row 13: the sheet's words come from UICopy (no glyph close key: the header's back key)",function()
		local words=Sheet.copy(3,40)
		assert(words.title==Copy.get("names.sheet.title")and words.close==Copy.get("names.sheet.close"))
		assert(string.find(words.count,"3 of 40",1,true))
		assert(Sheet.MoreId=="more")
	end)
	test("row 14: the Deck Egg's cards get a landscape well (phone 112 x 64, desktop wide), others keep the square",function()
		for _,size in ipairs({{724,332},{812,330},{640,300}})do
			local L=Layout.sheet(size[1],size[2],4,{phone=true,notice=false,wide=true})
			local plain=Layout.sheet(size[1],size[2],4,{phone=true,notice=false})
			assert(plain.well.w==64 and plain.well.h==64 and not plain.wide,"the square well stays")
			assert(L.wide and L.well.w>L.well.h and L.well.h==64 and L.well.w<=Layout.WideWell,"a wide well at "..size[1])
			assert(L.words.name.x>=L.well.x+L.well.w+8 and L.words.name.x+L.words.name.w<=L.card.w,"the words right of it")
			assert(L.words.name.w>=L.card.w/2-20,"at least about half the card for the words at "..size[1])
		end
		local D=Layout.sheet(960,640,4,{phone=false,notice=false,wide=true})
		assert(D.well.w>D.well.h and D.well.h<=Layout.Desktop.wellMax and D.card.h==D.well.h+Layout.Desktop.words)
		assert(math.abs(D.well.h/D.well.w-Layout.WideAspect)<.02 or D.well.h==Layout.Desktop.wellMax)
	end)
	test("row 14: the plate preview is the landscape Pocket Deck: d-pad left, A and B right, the screen in the middle",function()
		assert(Art.DeckAspect==2 and Assets.Layout.size.X/Assets.Layout.size.Y==2,"2:1, as the Deck style screen's mini deck")
		local R=Art.deckRects(Assets.Layout)
		for name,r in pairs(R)do
			if type(r)=="table"then assert(r.x>=-1e-6 and r.y>=-1e-6 and r.x+r.w<=1+1e-6 and r.y+r.h<=1.0001,name.." inside the deck")end
		end
		assert(R.dpad.x+R.dpad.w<.5 and R.a.x>.5 and R.b.x>.5,"d-pad left, A and B right")
		assert(math.abs(R.lcd.x+R.lcd.w/2-.5)<.02,"the screen centred")
		assert(R.lcd.w*Art.DeckAspect>R.lcd.h,"a landscape screen")
	end)
	test("row 14: a ball theme is a pile of three big balls filling the well, the biggest in the middle",function()
		assert(#Art.PileTiers==3 and Art.PileTiers[2]==5,"sizes III, V, IV")
		for _,rect in ipairs({{112,64},{332,199},{64,64}})do
			local w,h=rect[1],rect[2]
			local sizes={11,17,14}
			local pile=Art.ballPile(w,h,sizes)
			assert(#pile==3)
			local floor=pile[1].y+pile[1].size
			for i,b in ipairs(pile)do
				assert(b.x>=-1 and b.y>=-1 and b.x+b.size<=w+1 and b.y+b.size<=h+1,"inside the well")
				assert(math.abs(b.y+b.size-floor)<=1,"one floor")
				if i>1 then assert(b.x<pile[i-1].x+pile[i-1].size,"neighbours touch")end
			end
			assert(pile[2].z==2 and pile[1].z==1 and pile[3].z==1,"the biggest on top")
			assert(pile[2].size>pile[3].size and pile[3].size>pile[1].size,"sizes kept in order")
			assert(pile[2].size>=math.min(h*.8,w*.4),"big: "..pile[2].size.." in "..w.."x"..h)
		end
		assert(Art.ballPile(112,64,{11,17,14})[2].size>=48,"the phone card's biggest ball (the old row of dots was about 9 px)")
		assert(#Art.ballPile(0,64,{1})==0)
	end)
	return {passed=#cases,cases=cases}
end
