-- One entry per item and NEW until tapped, the client's pure rules (qa-2026-11-29-beta55/PLAN-ONE-ENTRY.md A and C,
-- LOOK-ONE-ENTRY.md). A closet card reads its base's name whatever colour its face shows, and a swatch its colour part
-- ("Mint Pom"); the colour row at 36 px, 10 apart, centred, a row of one when one colour is owned, scrolling past the
-- width and opened on the chosen one; the Toys screen lists every toy (the unowned ones locked) with toy colours on;
-- and every roll-up dot asks the card rule (FreshBadges) over the cards it stands for, never with nothing to tap, and
-- nothing at all with the `freshbadge` switch off.
-- Offline: scripts/run_dash_server_specs.py (client). Studio: require(PlayerScripts.Client.ZZSpecs.OneEntry)(Client).
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Wear=require(Shared.WearableCatalog)
	local Fresh=require(Shared.FreshItems)
	local ToyCatalog=require(Shared.ToyCatalog)
	local Colours=require(Shared.ColourCatalog)
	local Row=require(client.SwatchRow)
	local Badges=require(client.FreshBadges)
	local Seen=require(client.FreshSeen)
	local Look=require(client.ToySkinLook)
	local Skins=require(Shared.ToySkins)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local PET="pip"
	local function fresh(list)local s=Seen.new({send=function()end});s:update(list);return s end

	local ok,problem=pcall(function()
	test("card name is the base: every closet card reads its base's name, whichever colour is its face",function()
		local all=Wear.forPet(PET,math.huge).byId
		local count=0
		for _,tab in ipairs(Wear.Tabs)do
			for _,item in ipairs(Wear.closetTab(PET,tab.slot,{}))do
				if not item.variant then
					count+=1
					assert(Wear.closetName(PET,item.id)==item.name,"a base reads its own name: "..item.id)
					for _,row in ipairs(Wear.family(PET,item.id))do
						local face=Wear.closetFace(PET,item.id,{row.id},{})
						assert(face==row.id,"the face is the one colour owned")
						assert(Wear.closetName(PET,item.id)==item.name,"the card still reads "..item.name.." on "..face)
					end
				end
			end
		end
		assert(count>0 and Wear.closetName(PET,"beanie")==all.beanie.name and all.beanie_mint.name=="Mint Pom Beanie")
		assert(Wear.closetName(PET,"nope")==nil and Wear.closetName(nil,"beanie")==nil)
	end)

	test("the swatch's colour name: the colour part, else the whole name",function()
		assert(Row.colourName("Mint Pom Beanie","Beanie")=="Mint Pom")
		assert(Row.colourName("Beanie","Beanie")=="Beanie","the base itself keeps its name")
		assert(Row.colourName("Sky Ball","Ball")=="Sky")
		assert(Row.colourName("Ball of Sky","Ball")=="of Sky"and Row.colourName("Starry Cape","Beanie")=="Starry Cape")
		assert(Row.colourName(nil,"Beanie")==""and Row.colourName("Mint",nil)=="Mint")
		-- the real family: each colour less the base's own name ("Pom Beanie": "Mint Pom Beanie" reads "Mint")
		local base=Wear.closetName(PET,"beanie")
		for _,row in ipairs(Wear.family(PET,"beanie"))do
			local name=Row.colourName(row.name,base)
			assert(name~=""and(row.id=="beanie"or not string.find(name,base,1,true)),row.id..": "..name)
		end
		assert(Row.colourName("Mint Pom Beanie",base)==(if base=="Pom Beanie"then "Mint"else Row.colourName("Mint Pom Beanie",base)))
		assert(Row.label("Mint Pom",true,true)=="Mint Pom, wearing"and Row.label("Mint Pom",false,true)=="Mint Pom, new"and Row.label("Mint Pom")=="Mint Pom")
	end)

	test("swatch layout: 36 px, 10 apart, centred; one colour is a row of one; past the width it scrolls from the edge",function()
		assert(Row.Size==36 and Row.Gap==10 and Row.Hit==44 and Row.Ring==3 and Row.RingGap==2 and Row.Above==8 and Row.NameGap==4)
		local xs,canvas,scroll=Row.layout(1,176)
		assert(#xs==1 and canvas==176 and not scroll)
		assert(xs[1]==math.floor((176-(36+Row.Edge*2))/2)+Row.Edge,"one swatch, centred")
		xs,canvas,scroll=Row.layout(3,200)
		assert(xs[2]-xs[1]==46 and xs[3]-xs[2]==46 and not scroll)
		assert(xs[1]-Row.Edge>=0 and xs[3]+36+Row.Edge<=200,"the chosen ring stays inside the window")
		xs,canvas,scroll=Row.layout(8,176)
		assert(scroll and xs[1]==Row.Edge and canvas==8*36+7*10+Row.Edge*2,"left-aligned, a wider canvas")
		assert(Row.scrollFor(1,8,176)==0 and Row.scrollFor(8,8,176)==canvas-176,"opens on the chosen one")
		assert(Row.scrollFor(2,3,200)==0,"fits: no scroll")
		assert(Row.height(false)==36+4+18 and Row.height(true)==36+4+16)
		assert(#Row.layout(0,100)==0)
		-- the Wardrobe's row from one owned colour (WearableCatalog.swatchRow) and its chosen fallback
		local one=Wear.swatchRow(PET,"beanie",{"beanie"})
		assert(one and #one==1,"a row of one")
		assert(Row.chosenIndex({{id="beanie"}},"beanie")==1 and Row.chosenIndex({{id="a"},{id="b"}},"b")==2 and Row.chosenIndex({{id="a"}},"zz")==1)
	end)

	test("locked swatches (beta 57): read aloud with the level, never the fallback chosen; tapped, they are chosen",function()
		assert(Row.Lock==14)
		assert(Row.lockedLabel("Rose Pom",{stat="heart",level=15})=="Rose Pom, needs Heart 15")
		assert(Row.lockedLabel("Golden",{total=300})=="Golden, needs total level 300")
		assert(Row.label("Rose Pom",true,true,{stat="heart",level=15})=="Rose Pom, needs Heart 15","locked words win over wearing / new")
		assert(Row.label("Mint Pom",true,false,nil)=="Mint Pom, wearing","owned swatches unchanged")
		local owned,locked={id="beanie"},{id="beanie_rose",locked=true}
		assert(Row.chosenIndex({owned,locked},"zz")==1 and Row.chosenIndex({locked,owned},"zz")==2,"the fallback is the first unlocked")
		assert(Row.chosenIndex({locked},"zz")==nil,"only locked: nothing chosen until one is tapped")
		assert(Row.chosenIndex({owned,locked},"beanie_rose")==2,"a previewed locked colour is the chosen one (ring, no check)")
	end)

	test("the Toys screen: every toy with toy colours on (the unowned ones locked); owned only with them off",function()
		local on={toyUnlocks={ball=true},rack={toy={owned={},worn={}}}}
		local cards=Look.toyCards(on)
		assert(#cards==#ToyCatalog.Order,"every toy")
		local seen={}
		for i,c in ipairs(cards)do
			assert(c.id==ToyCatalog.Order[i],"catalogue order")
			seen[c.id]=c
			assert(c.locked==not c.owned)
		end
		assert(seen.none.owned and seen.ball.owned and seen.bone.locked and seen.pocket_deck.locked)
		local off=Look.toyCards({toyUnlocks={ball=true}})
		assert(#off==2 and off[1].id=="none"and off[2].id=="ball","switch off: today's owned list")
		-- the colour row: Original first, then the owned colours, each by its colour part
		local skin=Look.forToy("ball")[1]
		local state={toyUnlocks={ball=true},rack={toy={owned={[skin.id]=true},worn={}}}}
		local list=Look.swatches(state,"ball","Original")
		local entries=Look.swatchEntries(list,ToyCatalog.ById.ball.name)
		assert(#entries==2 and entries[1].original and entries[1].name=="Original"and entries[1].id==Look.None)
		assert(entries[2].id==skin.id and entries[2].name==Row.colourName(skin.name,"Ball"))
		local only=Look.swatchEntries(Look.swatches({toyUnlocks={ball=true},rack={toy={owned={}}}},"ball","Original"),"Ball")
		assert(#only==1 and only[1].name=="Original","an owned toy with no colours: a row of one")
		assert(Look.swatchEntries(nil,"Ball")==nil)
		assert(Skins.get(skin.id)~=nil)
	end)

	test("card badges: a Wardrobe card is NEW for its base or any owned colour; locked and other pets never",function()
		Badges.forced=true
		local f=fresh({Fresh.outfit(PET,"beanie_sky"),Fresh.outfit("bear","beanie_mint")})
		local beanie=Wear.forPet(PET,math.huge).byId.beanie
		assert(Badges.outfitCard(f,PET,beanie,true,{"beanie","beanie_sky"}),"a new colour of a base you own")
		assert(not Badges.outfitCard(f,PET,beanie,true,{"beanie"}),"not owned: no NEW (a locked card has none)")
		assert(not Badges.outfitCard(f,PET,Wear.forPet(PET,math.huge).byId.beanie_mint,false,{"beanie_mint"}),"another pet's key")
		assert(not Badges.outfitCard(f,PET,{id="none",none=true},true,{}),"None never")
		local keys=Badges.outfitKeys(PET,beanie,true)
		assert(#keys==#Wear.family(PET,"beanie")and keys[1]=="outfit:pip:beanie","the card stands for its family")
		assert(#Badges.outfitKeys(PET,beanie,false)==1,"the shop's card: itself")
		-- the face rule: tapping the card sees the face's key; the new colour that is not the face stays
		f:seen(Fresh.outfit(PET,"beanie"))
		assert(Badges.outfitCard(f,PET,beanie,true,{"beanie","beanie_sky"}),"the face (beanie) was not the new colour")
		f:seen(Fresh.outfit(PET,"beanie_sky"))
		assert(not Badges.outfitCard(f,PET,beanie,true,{"beanie","beanie_sky"}),"its swatch tapped: clear")
		Badges.forced=nil
	end)

	test("roll-ups: the slot tab, the Outfit tab, Dress up, the Toys row, Colour, Shine and Charm use the card rule",function()
		Badges.forced=true
		local owned={"beanie","beanie_sky","tee"}
		local f=fresh({Fresh.outfit(PET,"beanie_sky")})
		assert(Badges.outfitSlot(f,PET,"Hat",owned,true)and not Badges.outfitSlot(f,PET,"Shirt",owned,true))
		assert(Badges.outfitPet(f,PET,owned,true))
		assert(not Badges.outfitPet(f,PET,{"beanie"},true),"a key for a colour not owned: no dot with nothing to tap")
		f:seen(Fresh.outfit(PET,"beanie_sky"))
		assert(not Badges.outfitSlot(f,PET,"Hat",owned,true)and not Badges.outfitPet(f,PET,owned,true),"tapped: the dots go too")
		-- toys: the toy or any of its colours; never a locked toy's
		local skin=Look.forToy("ball")[1]
		local state={toyUnlocks={ball=true},rack={toy={owned={[skin.id]=true},worn={}}}}
		local t=fresh({Fresh.toySkin(skin.id),Fresh.toy("bone")})
		assert(Badges.toyCard(t,"ball",state)and Badges.toys(t,state))
		assert(not Badges.toyCard(t,"bone",state),"bone is not owned: a locked card, no NEW")
		assert(Badges.toySwatchKey("ball","none")=="toy:ball"and Badges.toySwatchKey("ball",skin.id)=="toyskin:"..skin.id)
		t:seen(Fresh.toySkin(skin.id))
		assert(not Badges.toys(t,state),"the Toys row's dot goes with the last NEW toy")
		-- Colour, Shine, Charm and the Dress up button
		local colour=Colours.Rows[1].id
		local paint={rack={paint={owned={[colour]=true},mats={gloss=true},worn={}}},petWearables={}}
		local c=fresh({Fresh.paint(colour),Fresh.mat("gloss"),Fresh.charm("star")})
		assert(Badges.colourKey("c:"..colour)=="paint:"..colour and Badges.colourKey("m:gloss")=="mat:gloss"and Badges.colourKey("x")==nil)
		assert(Badges.colourCard(c,"c:"..colour)and Badges.colourCard(c,"m:gloss")and not Badges.colourCard(c,"c:original"))
		assert(Badges.colourTab(c,paint)and Badges.shineTab(c,paint))
		assert(not Badges.colourTab(c,{rack={}}),"no colour system: no Colour dot")
		assert(Badges.charmCard(c,"star")and not Badges.charmCard(c,"none")and Badges.charmTab(c)and not Badges.charmTab(c,{"dot"}))
		assert(Badges.dressUp(c,paint,PET))
		c:seen(Fresh.paint(colour));c:seen(Fresh.mat("gloss"));c:seen(Fresh.charm("star"))
		assert(not Badges.dressUp(c,paint,PET),"all seen: no dot on Dress up")
		Badges.forced=nil
	end)

	test("beta 60 rows 7 and 8: Customize (Colour, Materials, Charm) and the Wardrobe (outfits) have their own dots",function()
		Badges.forced=true
		local colour=Colours.Rows[1].id
		local state={rack={paint={owned={[colour]=true},mats={gloss=true},worn={}}},petWearables={[PET]={owned={"beanie","beanie_sky"}}}}
		local only=fresh({Fresh.outfit(PET,"beanie_sky")})
		assert(Badges.wardrobe(only,state,PET),"an owned outfit NEW: the Wardrobe tile")
		assert(not Badges.customize(only,state,PET),"an outfit never lights Customize")
		local looks=fresh({Fresh.mat("gloss")})
		assert(Badges.customize(looks,state,PET)and not Badges.wardrobe(looks,state,PET),"a material lights Customize, not the Wardrobe")
		assert(Badges.customize(fresh({Fresh.charm("star")}),state,PET)and Badges.customize(fresh({Fresh.paint(colour)}),state,PET))
		assert(not Badges.wardrobe(only,state,nil)and not Badges.customize(only,nil,PET))
		Badges.forced=false
		assert(not Badges.wardrobe(only,state,PET)and not Badges.customize(looks,state,PET),"switch off: neither")
		Badges.forced=nil
	end)

	test("switch off (freshbadge): no badge or dot anywhere",function()
		Badges.forced=false
		local f=fresh({Fresh.outfit(PET,"beanie_sky"),Fresh.charm("star"),Fresh.toy("ball")})
		assert(not Badges.has(f,Fresh.charm("star")))
		assert(not Badges.outfitPet(f,PET,{"beanie","beanie_sky"},true)and not Badges.toys(f,{toyUnlocks={ball=true}}))
		assert(not Badges.charmTab(f)and not Badges.dressUp(f,{},PET))
		Badges.forced=nil
		assert(Badges.Feature=="freshbadge"and table.find(require(Shared.Alive).Features,"freshbadge")and require(Shared.FeatureFlags).AliveFreshBadge==true)
		assert(not Badges.has(nil,"charm:star")and not Badges.has(f,nil))
	end)
	end)
	Badges.forced=nil
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
