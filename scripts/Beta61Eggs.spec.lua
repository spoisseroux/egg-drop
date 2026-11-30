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

	-- row 14's shrink-then-wrap rule gave way to beta (62) row 12's one size with "…" (Beta62Eggs.spec)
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
		-- beta (63) row 8: by rarity (common first), each tier in the egg's order
		local order={}
		for _,rarity in ipairs(Names.Rarities)do for _,id in ipairs(Names.EggOrder)do if Names.rarity(id)==rarity then table.insert(order,id)end end end
		for i,row in ipairs(rows)do assert(row.id==order[i]and row.text==Names.text(row.id))end
		local byId={};for _,row in ipairs(rows)do byId[row.id]=row end
		assert(byId.velvet.owned and byId.pickle.owned and not byId.teacup.owned)
		-- an older snapshot without `owned`: the pieces not left in the pool are owned
		local old,oldFound=Sheet.rows({remaining={"sidequest"}})
		local oldById={};for _,row in ipairs(old)do oldById[row.id]=row end
		assert(oldFound==#Names.EggOrder-1 and not oldById.sidequest.owned and oldById.velvet.owned)
		local none,zero=Sheet.rows(nil)
		assert(#none==40 and zero==0,"no snapshot: every piece, none owned")
		local words=Sheet.copy(2,40)
		assert(words.title==Copy.get("names.sheet.title")and words.count==Copy.get("names.sheet.count",{found=2,total=40}))
		assert(string.find(words.count,"2 of 40",1,true),words.count)
	end)
	-- the sheet's layout was rebuilt for beta (62) row 13 (Kit sheet, safe area): Beta62Eggs.spec checks it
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
		-- PoolVersion 3 since beta 62 row 8 (the random egg rolls over every piece), 4 since beta 63 row 8 (by rarity)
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
