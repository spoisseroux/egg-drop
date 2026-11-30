-- Beta 61 rows 13 to 15 (qa-2026-11-30-beta61/FEEDBACK.md): the Hatch eggs tile names at a readable size (EggTileText:
-- shrink to a floor near the other names, then two lines), the sheet of every Names Egg piece (NamePiecesSheet: rows
-- with owned marked, the grid's layout, the "+N more" cell's id), the Names Egg's "See every piece" row, and the new
-- pieces with the name tag's shrink rule (NameScreen.fitSize is a copy of the same loop: here its rule on the pair).
-- Pure, no screen. Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.Beta61Eggs)(PlayerScripts.Client).
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Text=require(client.EggTileText)
	local Sheet=require(client.NamePiecesSheet)
	local Rack=require(client.RackShop)
	local Names=require(Shared.NameCatalog)
	local Copy=require(Shared.UICopy)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	-- a stand-in measure: .56 em a letter
	local function measurer(text)return function(size)return #text*size*.56 end end

	test("row 14: a name that fits stays at full size on one line, the line under it shown",function()
		local fit=Text.fit(200,72,false,measurer("Outfit Egg"))
		assert(fit.size==18 and fit.lines==1 and fit.showLine,"desktop full")
		local phone=Text.fit(109,48,true,measurer("Toy Egg"))
		assert(phone.size==15 and phone.lines==1 and phone.showLine,"phone full")
	end)
	test("row 14: a long name shrinks only to the floor (15, 13 on a phone), then takes two lines; never 11 px",function()
		local name="Customization Egg"
		local fit=Text.fit(160,72,false,measurer(name))
		assert(fit.size>=Text.Sizes.floor and fit.size<=18,"desktop: "..fit.size)
		local phone=Text.fit(84,48,true,measurer(name))
		assert(phone.size==Text.Sizes.phoneFloor and phone.lines==2,"phone: the floor, two lines")
		assert(not phone.showLine,"two lines in a 48 px tile: the line under it hides")
		local tall=Text.fit(84,72,false,measurer(name))
		assert(tall.lines==2 and tall.showLine and tall.lineY>=tall.nameY+tall.nameH,"room for both: the line moves down")
		assert(tall.nameY>=0 and tall.lineY+Text.lineHeight(false)<=72,"inside the tile")
	end)
	test("row 14: the name's width runs to the price's text, not its 68 px box (the phone had 84 px)",function()
		assert(Text.width(216,32,35)==216-16-32-35-8-16)
		assert(Text.width(216,32,35)>84,"wider than before on a phone")
		assert(Text.width(60,40,60)==Text.MinWidth)
	end)
	test("row 13: the Deck Egg's tile waits only for the Welcome round; its New dot for the chain",function()
		assert(Rack.newDot("deck",{})and not Rack.newDot("deck",{gifts={owed=true,granted={outfit=true}}}))
		assert(Rack.namesReady({gifts={owed=true,granted={outfit=true}}})and not Rack.namesReady({gifts={owed=true,granted={}},stats={rounds=0}}))
	end)
	test("row 15: the sheet's rows: every egg piece in the egg's order, owned marked, found and total",function()
		local rows,found,total=Sheet.rows({owned={"biscuit","velvet","pickle"},remaining={}})
		assert(total==#Names.EggOrder and total==40 and found==2,found.." of "..total)
		for i,row in ipairs(rows)do assert(row.id==Names.EggOrder[i]and row.text==Names.text(row.id))end
		assert(rows[1].owned and rows[21].id=="pickle"and rows[21].owned and not rows[2].owned)
		-- an older snapshot without `owned`: the pieces not left in the pool are owned
		local old,oldFound=Sheet.rows({remaining={"sidequest"}})
		assert(oldFound==#Names.EggOrder-1 and not old[2].owned)
		local none,zero=Sheet.rows(nil)
		assert(#none==40 and zero==0,"no snapshot: every piece, none owned")
		local words=Sheet.copy(2,40)
		assert(words.title==Copy.get("names.sheet.title")and words.count==Copy.get("names.sheet.count",{found=2,total=40}))
		assert(string.find(words.count,"2 of 40",1,true),words.count)
	end)
	test("row 15: the sheet's grid fits the screen; 40 pieces scroll on a phone, never past the card",function()
		for _,s in ipairs({{844,390,true},{667,375,true},{1366,768,false},{1920,1080,false}})do
			local L=Sheet.layout(s[1],s[2],40,s[3])
			assert(L.card.x>=0 and L.card.y>=0 and L.card.x+L.card.w<=s[1]and L.card.y+L.card.h<=s[2],"inside the screen")
			assert(L.cols>=2 and L.cols*L.cellW+(L.cols-1)*L.gap<=L.card.w-L.pad*2,"cells inside the card")
			assert(L.viewH>0 and L.header+L.pad*2+L.viewH<=L.card.h+1,"the list inside the card")
			assert(L.scrolls==(L.contentH>L.viewH))
			if s[3]then assert(L.cellH>=34 and L.cellW>=100,"tappable cells")end
		end
		assert(Sheet.MoreId=="more","the tray's last cell (HatchItemStage.trayCells)")
	end)
	test("row 15: the Names Egg's odds end on See every piece (random and restricted); an empty egg has none",function()
		local names={price=8,mode="random",remaining=table.clone(Names.EggOrder),quoteKey="q"}
		local odds=Rack.namesOdds({names=names})
		local last=odds.rows[#odds.rows]
		assert(last.id=="all"and last.open=="names"and last.info and string.find(last.name,Copy.get("names.sheet.see"),1,true))
		names.mode="fixed"
		local fixed=Rack.namesOdds({names=names})
		assert(fixed.rows[#fixed.rows].open=="names")
		assert(#Rack.namesOdds({names={remaining={}}}).rows==0)
	end)
	test("row 15: 20 new pieces in the egg's pool; Marshmallow Snickerdoodle shrinks the tag, never under its floor",function()
		for _,id in ipairs({"pickle","pudding","bramble","maple","clover","pebble","tumble","peapod","marshmallow","snickerdoodle",
			"splash","pretzel","lantern","sunday","mittens","rumpus","gazebo","hiccup","somewhat","encore"})do
			assert(Names.ById[id]and Names.ById[id].lane=="egg"and table.find(Names.EggOrder,id),id)
		end
		-- PoolVersion 3 since beta 62 row 8 (the random egg rolls over every piece, duplicates give Stars back)
		assert(Names.PoolVersion>=2 and #Names.EggOrder==40)
		local pair=Names.display({"marshmallow","snickerdoodle"},nil)
		assert(pair=="Marshmallow Snickerdoodle")
		-- the tag's rule (NameScreen.fitSize): a phone well 200 wide leaves 160 for the text
		local function fitSize(size,floor,width,measure)while size>floor and measure(size)>width do size-=1 end;return size end
		local size=fitSize(14,10,160,measurer(pair))
		assert(size<14 and size>=10,"shrunk: "..size)
	end)
	return {passed=#cases,cases=cases}
end
