-- Beta (63) row 8 (artifacts/qa-2026-11-30-beta63/FEEDBACK.md; Spencer: "repeats with no refunds" / "and rarities for
-- names too"): every Names Egg piece has a rarity (the daily eggs' tiers and weights, DailyRack.Weights), the random egg
-- rolls by them, the disclosed per-piece chances are exact and add up to 100%, and the every-piece sheet shows each
-- piece's rarity pill and chance. The tier list: artifacts/qa-2026-11-30-beta63/NAMES-RARITY.md (kept in step below).
-- The server lane (the weighted roll, no refund, AllOwned) is in PetNames.spec; the pane rows in RackShop.spec; the
-- reveal's words in Beta62Reveal.spec. Pure, no screen. Offline: scripts/run_dash_server_specs.py.
-- Studio: require(PlayerScripts.Client.ZZSpecs.Beta63Names)(PlayerScripts.Client).
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Names=require(Shared.NameCatalog)
	local Rack=require(Shared.DailyRack)
	local Copy=require(Shared.UICopy)
	local Sheet=require(client.NamePiecesSheet)
	local Shop=require(client.RackShop)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	-- NAMES-RARITY.md's list (change both together).
	local Tiers={
		common={"teacup","noodle","crumpet","waffle","dumpling","apricot","pickle","pudding","bramble","maple","clover","pebble",
			"tumble","peapod","splash","pretzel","sunday","mittens"},
		uncommon={"rumpus","hiccup","encore","detour","keepsake","marshmallow","pocketful","lantern","marmalade","velvet"},
		rare={"mooncrumb","bureau","somewhat","almost","gazebo","overture","moonboots","stardust"},
		epic={"thunderbun","afterparty","sidequest","snickerdoodle"},
	}

	test("every egg piece has one of the daily eggs' tiers, as NAMES-RARITY.md lists (18 / 10 / 8 / 4)",function()
		local seen=0
		for rarity,ids in pairs(Tiers)do
			for _,id in ipairs(ids)do assert(Names.rarity(id)==rarity,id.." is "..tostring(Names.rarity(id)));seen+=1 end
		end
		assert(seen==40 and #Names.EggOrder==40,"every egg piece listed once")
		for _,id in ipairs(Names.EggOrder)do assert(table.find(Names.Rarities,Names.rarity(id)),id)end
		-- other lanes have no rarity (they are earned, never rolled)
		assert(Names.rarity("biscuit")==nil and Names.rarity("cuddle")==nil and Names.rarity("nope")==nil and Names.weight("biscuit")==0)
		for _,rarity in ipairs(Names.Rarities)do
			assert(table.find(Rack.RarityOrder,rarity)and Shop.Pill[rarity]~=nil and Copy.has("rack.rarity."..rarity),"a daily-egg tier: "..rarity)
		end
		assert(Names.PoolVersion==4,"the retier bumped the pool")
	end)

	test("the weights are DailyRack.Weights, the total 500, every chance exact and the 40 add up to exactly 100%",function()
		for rarity,w in pairs(Rack.Weights)do if Names.weights()[rarity]then assert(Names.weights()[rarity]==w)end end
		assert(Names.weights()==Rack.Weights,"read from DailyRack, never a copy")
		local odds=Names.odds()
		assert(odds.total==500 and #odds.rows==40)
		local counts={};for _,t in ipairs(odds.tiers)do counts[t.rarity]=t.count end
		assert(counts.common==18 and counts.uncommon==10 and counts.rare==8 and counts.epic==4)
		local text,rounded=Names.tierText()
		assert(text.common=="3.6%"and text.uncommon=="2.4%"and text.rare=="1.2%"and text.epic=="0.4%"and rounded==false,"exact, no rounding note")
		local units,sum=0,0
		for _,row in ipairs(odds.rows)do
			units+=row.weight
			sum+=Names.percent(row.id)
			assert(Names.chanceText(row.id)==text[row.rarity],row.id)
		end
		assert(units==500 and math.abs(sum-100)<1e-9,"sums to "..sum)
		-- the tiers' totals: 64.8 / 24 / 9.6 / 1.6
		assert(math.abs(18*3.6-64.8)<1e-9 and 10*2.4==24 and math.abs(8*1.2-9.6)<1e-9 and math.abs(4*.4-1.6)<1e-9)
		assert(Names.chanceText("biscuit")==nil,"not in the egg: no chance")
	end)

	test("the quote key pins the pool version and the weight total (a stale card never charges)",function()
		local random=Names.quoteKey("random",Names.EggOrder,7)
		assert(random=="4|8|r|40||7|500",random)
		local fixed=Names.quoteKey("fixed",{"velvet"},7)
		assert(fixed=="4|8|f|1|velvet|7|0",fixed)
		assert(#random<=64 and #Names.quoteKey("fixed",{"snickerdoodle"},999999)<=64)
	end)

	test("the every-piece sheet: each tile's rarity pill and chance, common first; a restricted player sees no chance",function()
		local rows,found,total=Sheet.rows({mode="random",owned={"velvet","afterparty"},remaining={}})
		assert(total==40 and found==2)
		local last=0
		for _,row in ipairs(rows)do
			local rank=table.find(Names.Rarities,row.rarity)
			assert(rank and rank>=last,"rarest last: "..row.id);last=rank
			assert(row.pill==Copy.get("rack.rarity."..row.rarity)and row.value==Names.chanceText(row.id),row.id)
		end
		assert(rows[1].rarity=="common"and rows[40].rarity=="epic")
		local fixed=Sheet.rows({mode="fixed",owned={},remaining=Names.EggOrder})
		for _,row in ipairs(fixed)do assert(row.value==""and row.pill~=nil,"fixed order: the pill, no chance")end
		local none=Sheet.rows(nil)
		assert(none[1].value=="3.6%","no snapshot: the random odds")
	end)

	test("the sheet's tiles fit their two lines: the name, then the pill and the chance, inside the tile",function()
		for _,s in ipairs({{733,391,true},{667,375,true},{844,390,true},{1366,768,false},{1920,1080,false}})do
			local L=Sheet.layout(s[1],s[2],40,s[3],60)
			local at=s[1].."x"..s[2]
			for _,owned in ipairs({false,true})do
				local P=Sheet.cellParts(L,owned)
				local function inside(r,w)return r.x>=0 and r.y>=0 and r.x+(w or r.w)<=L.cellW and r.y+r.h<=L.cellH end
				assert(inside(P.name)and inside(P.value)and inside(P.pill,48),"inside the tile at "..at)
				assert(P.pill.y>=P.name.y+P.name.h and P.value.y==P.pill.y,"the pill's line under the name at "..at)
				-- the widest pill ("Uncommon", ~6 px a letter at 10-11 px) and the chance never meet
				assert(P.pill.x+60<=P.value.x+P.value.w-26,"pill and chance apart at "..at)
				if owned then assert(P.check.x>=P.name.x+P.name.w and P.check.x+L.S.check<=L.cellW,"the check right of the name at "..at)end
			end
			assert(L.cellH==L.S.cellH and L.cellH>=54,"two-line tiles at "..at)
		end
	end)

	test("the words: no refund anywhere in the Names Egg's copy; rarity words for the tags and the pane",function()
		for _,key in ipairs({"names.egg.line","names.egg.randomLine","names.egg.dup","names.reveal.dup","info.egg.name.dup",
			"hatch.egg.name.description","names.egg.tier","names.egg.tierLabel","info.egg.name.rarity"})do
			assert(Copy.has(key),key)
			local text=string.lower(Copy.get(key))
			assert(not string.find(text,"back",1,true)and not string.find(text,"refund",1,true)and not string.find(text,"★",1,true),key)
		end
		assert(not Copy.has("names.egg.allHave")and not Copy.has("names.egg.each")and not Copy.has("names.reveal.dupNone"),"the refund lines are gone")
		assert(Copy.get("names.reveal.dup")=="Already yours!")
		for _,rarity in ipairs(Names.Rarities)do
			assert(Copy.get("names.reveal.stickerTier."..rarity)==string.upper(Copy.get("rack.rarity."..rarity)).." NAME PIECE")
		end
	end)

	return {passed=#cases,cases=cases}
end
