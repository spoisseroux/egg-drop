-- The napping egg's hatch on the machine's reveal stage (NestReveal + GiftStage "nest"; beta 46 note 9, DIAGNOSIS 9):
-- every claim receipt is a reveal, Stars too; a hat or neck piece shows on the pet (worn already: one key "So cute!"),
-- a toy is the Toy Egg's reveal ("Play!" equips it, "Later"), the Nest Charm and Stars are flat art on the Customization
-- shell; Stars get the "Stars!" sticker and a big "+N"; an item egg that paid Stars says "+N Stars too".
-- Pure (show through a stand-in). Offline: scripts/run_dash_server_specs.py. Studio:
-- require(PlayerScripts.Client.ZZSpecs.NestReveal)(PlayerScripts.Client).
return function(client)
	local Reveal=require(client.NestReveal)
	local Stage=require(client.GiftStage)
	local Item=nil
	pcall(function()Item=require(client.HatchDisplayItem)end) -- Studio only (it needs the pet renderer's modules)
	local UICopy=require(game:GetService("ReplicatedStorage").Shared.UICopy)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	test("the record: each gift kind, Stars kept on item eggs; a Stars egg (or an item-less receipt that paid) is a Stars reveal; junk nil",function()
		local r=Reveal.record({egg=3,kind="hat",item="pom_beanie",stars=10,pet="bear"})
		assert(r.kind=="nest"and r.gift=="hat"and r.item=="pom_beanie"and r.stars==10 and r.pet=="bear"and r.id=="nest:3")
		r=Reveal.record({egg=5,kind="stars",stars=15})
		assert(r.gift=="stars"and r.item=="stars"and r.stars==15 and r.id=="nest:5")
		r=Reveal.record({egg=6,kind="toy",item="ball",stars=0,pet="bear"})
		assert(r.gift=="toy"and r.stars==0)
		r=Reveal.record({egg=7,kind="charm",item="nest",stars=25})
		assert(r.gift=="charm"and r.item=="nest")
		r=Reveal.record({kind="hat",stars=8})
		assert(r.gift=="stars"and r.stars==8 and r.id=="nest:stars:8","an item that did not come through: still the Stars")
		assert(Reveal.record({kind="stars",stars=0})==nil and Reveal.record({kind="hat"})==nil and Reveal.record(nil)==nil)
		assert(Reveal.record({kind="stars",stars=1.5})==nil and Reveal.record({kind="weird",item="x"})==nil)
	end)

	test("GiftStage's result for a nest record: the reveal kind per gift (Stars: recipe hue, flat art with the count)",function()
		local result,recipe=Stage.result(Reveal.record({egg=5,kind="stars",stars=15}))
		assert(recipe=="hue"and result.starsAmount==15 and result.itemId=="nest_stars"and result.id=="gift:nest:5")
		assert(result.wearableId==nil and result.toyId==nil)
		result,recipe=Stage.result(Reveal.record({egg=3,kind="neck",item="bow_tie",stars=10,pet="bear"}),{wearAppearance={body="rose"}})
		assert(recipe=="hue"and result.wearableId=="bow_tie"and result.wearPet=="bear"and result.wearAppearance.body=="rose")
		result,recipe=Stage.result(Reveal.record({egg=6,kind="toy",item="ball",pet="bear"}))
		assert(recipe=="toy"and result.toyId=="ball")
		result,recipe=Stage.result(Reveal.record({egg=7,kind="charm",item="nest",stars=25}))
		assert(recipe=="hue"and result.nestCharm=="nest"and result.itemId=="nest_charm")
		assert(Stage.result({kind="nest",gift="stars",item="stars",stars=0})==nil,"no Stars, nothing to show")
	end)

	test("the words: Stars! and +N Stars, one key; the item eggs: where it came from, +N Stars too, the keys per gift",function()
		local function text(key,vars)return UICopy.get(key,vars)end
		local w=Stage.words(Reveal.record({egg=5,kind="stars",stars=15}),{text=text,pet="Bear"})
		assert(w.sticker==UICopy.get("nestReveal.sticker.stars")and w.name==UICopy.get("nestReveal.stars.name",{count=15}))
		assert(w.name=="+15 Stars"and w.primary==UICopy.get("nestReveal.stars.ok")and w.secondary==nil)
		w=Stage.words(Reveal.record({egg=3,kind="hat",item="pom_beanie",stars=10,pet="bear"}),{text=text,pet="Bear",itemName="Pom Beanie"})
		assert(w.sticker==UICopy.get("nestReveal.sticker.gift")and w.name=="Pom Beanie"and w.detail==UICopy.get("nestReveal.plusStars",{count=10}))
		assert(w.description==UICopy.get("nestReveal.wear.description",{pet="Bear"})and w.primary==UICopy.get("nestReveal.wear.ok")and w.secondary==nil,
			"worn already: one key")
		w=Stage.words(Reveal.record({egg=6,kind="toy",item="ball",pet="bear"}),{text=text,pet="Bear",itemName="Ball"})
		assert(w.detail==UICopy.get("nestReveal.keep")and w.primary==UICopy.get("nestReveal.toy.play")and w.secondary==UICopy.get("nestReveal.later"))
		for _,key in ipairs({"nestReveal.sticker.stars","nestReveal.sticker.gift","nestReveal.stars.detail","nestReveal.stars.description",
			"nestReveal.charm.description","nestReveal.charm.ok","nestReveal.toy.description","nestReveal.yourPet"})do
			assert(UICopy.has(key),key)
		end
	end)

	test("the options: the pet's name in the words, the pet's look with the item on, a toy's Play! equips it; show through the stand-in",function()
		local wore=nil
		local o=Reveal.options(Reveal.record({egg=3,kind="hat",item="pom_beanie",pet="bear"}),
			{petName=function(id)return if id=="bear"then "Bear"else nil end,appearance=function()return {body="rose"}end},
			function(look,pet,item)wore={look=look,pet=pet,item=item};local a=table.clone(look);a.wearables={hat=item};return a end)
		assert(o.pet=="Bear"and o.petId=="bear"and o.text("nestReveal.wear.description")==UICopy.get("nestReveal.wear.description",{pet="Bear"}))
		assert(wore.look.body=="rose"and wore.pet=="bear"and wore.item=="pom_beanie"and o.wearAppearance.wearables.hat=="pom_beanie")
		local played=nil
		local t=Reveal.options(Reveal.record({egg=6,kind="toy",item="ball",pet="bear"}),{playToy=function(pet,toy)played=pet..":"..toy end})
		t.act();assert(played=="bear:ball")
		assert(t.pet==UICopy.get("nestReveal.yourPet"),"no name: your pet")
		local closes=0
		local got=nil
		assert(Reveal.show({egg=5,kind="stars",stars=15},{show=function(record,options)got=record;options.closed();return true end,closed=function()closes+=1 end}))
		assert(got.gift=="stars"and closes==1)
		assert(Reveal.show({egg=5,kind="stars",stars=15},{})==false,"no gui: nothing opens")
		assert(Reveal.show({kind="stars",stars=0},{show=function()error("never")end})==false,"nothing to show")
	end)

	if Item then
		test("the Stars art's count words",function()
			assert(Item.starsText(15)=="+15"and Item.starsText(0)==nil and Item.starsText(1.5)==nil and Item.starsText(nil)==nil)
			assert(Item.nestFlat({starsAmount=3})and Item.nestFlat({nestCharm="nest"})and not Item.nestFlat({itemId="rose"}))
		end)
	end

	return {passed=#cases,cases=cases}
end
