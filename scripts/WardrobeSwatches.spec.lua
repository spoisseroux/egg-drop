-- The Wardrobe's colour selector (lane C of the daily rack; ROTATION-BRIEF 2, ARCH-REVIEW-ROTATION 13). The equip queue
-- (WardrobeSwatches): one equip in flight, the last tap waiting behind it and replacing any earlier waiting tap, sent
-- when the one in flight answers (saved or refused), dropped when it would change nothing; any other answer is not its.
-- The row's layout (36 px, 10 px gap since LOOK-ONE-ENTRY 1, centred, a sideways canvas when it does not fit) and
-- labels; the swatches it draws are the owned colours alone (WearableCatalog.swatchRow, from one) and each one is an id
-- the equip path accepts.
-- Offline: scripts/run_dash_server_specs.py (client). Studio: require(PlayerScripts.Client.ZZSpecs.WardrobeSwatches)(Client).
return function(client,offline)
	local Swatches=require(client.WardrobeSwatches)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Wear=require(Shared.WearableCatalog)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function order(id,item)return {id=id,itemId=item,wear=item,slot="Hat",petId="pip"}end

	test("one in flight: the first tap is sent, the next ones wait in one slot, the last tap wins",function()
		local q=Swatches.new()
		assert(not q:busy())
		local a=order("a","beanie_sky")
		local send,dropped=q:tap(a);assert(send==a and dropped==nil and q:busy())
		local b=order("b","beanie_gold")
		send,dropped=q:tap(b);assert(send==nil and dropped==nil,"waits")
		local c=order("c","beanie_mint")
		send,dropped=q:tap(c);assert(send==nil and dropped==b,"c replaces b: b is never sent")
		local open=q:open();assert(#open==2 and open[1]==a and open[2]==c,"shown: a, then the last tap")
		local nextOrder,mine=q:settle("b");assert(nextOrder==nil and mine==false,"not the one in flight")
		nextOrder,mine=q:settle("a");assert(mine and nextOrder==c,"a answered: the last tap goes")
		assert(q.inflight==c and q.queued==nil)
		nextOrder,mine=q:settle("c");assert(mine and nextOrder==nil and not q:busy(),"done")
		assert(#q:open()==0)
	end)

	test("a waiting tap that changes nothing is dropped; a refusal still sends the last tap",function()
		local q=Swatches.new()
		q:tap(order("a","beanie_sky"));q:tap(order("b","beanie"))
		local nextOrder=q:settle("a",function()return false end)
		assert(nextOrder==nil and not q:busy(),"back to what is worn: nothing sent")
		q:tap(order("c","beanie_sky"));q:tap(order("d","beanie_gold"))
		nextOrder=q:settle("c",function(o)return o.itemId=="beanie_gold"end)
		assert(nextOrder and nextOrder.id=="d","refused or saved, the answer frees the slot")
		q:clear();assert(not q:busy()and #q:open()==0)
		assert(q:tap(nil)==nil and not q:busy(),"a bad tap is ignored")
	end)

	test("layout: 36 px swatches 10 px apart, centred when they fit, a wider canvas when they do not",function()
		assert(Swatches.Size==36 and Swatches.Gap==10)
		local xs,canvas=Swatches.layout(3,200)
		assert(#xs==3 and canvas==200)
		assert(xs[2]-xs[1]==46 and xs[3]-xs[2]==46)
		assert(xs[1]==math.floor((200-(3*46-10))/2),"centred")
		xs,canvas=Swatches.layout(8,176)
		assert(xs[1]==0 and canvas==8*46-10 and canvas>176,"scrolls sideways on a phone pane")
		local none,width=Swatches.layout(0,120);assert(#none==0 and width==120)
		assert(Swatches.label({name="Sky Pom Beanie"},true)=="Sky Pom Beanie, wearing"and Swatches.label({name="X"},false)=="X")
	end)

	test("what the row draws: owned colours of the focused base, each one wearable through the equip path, then locked",function()
		local Levels=require(Shared.Levels)
		Levels.inject({flags={LevelsMatter=true},studio=true,shipped={gates=true,track=true,medals=true,juice=true}})
		local W=offline.new.require(offline.new.server.WearableState)
		local owned={"beanie","beanie_sky","beanie_rainbow","tee","beanie_rose"}
		local state={inventoryMask=1,petWearables={pip={owned=owned,equipped={}}}}
		local Eggs=require(Shared.EggCatalog)
		if not Eggs.isOwned(state.inventoryMask,"pip")then state.inventoryMask=Eggs.bit("pip")end
		local row,locked=Wear.swatchRow("pip","beanie",owned)
		local mine=0
		for _,item in ipairs(row)do if not locked[item.id]then mine+=1 end end
		assert(row and mine==4,"base, egg colour, sparkle pick, owned gated colour")
		assert(#row>mine and locked.beanie_lime,"then the gated colour not owned, locked (beta 57)")
		for index,item in ipairs(row)do
			if index>mine then assert(locked[item.id]and not table.find(owned,item.id));continue end
			assert(table.find(owned,item.id),"owned colours first")
			assert(item.slot=="Hat")
			local result=W.equipResult(state,"pip","Hat",item.id)
			assert(result and result.equipped.Hat==item.id,"review 13: equips "..item.id)
		end
		local tee,teeShut=Wear.swatchRow("pip","tee",owned)
		assert(tee and tee[1].id=="tee"and not teeShut.tee and #Wear.swatches("pip","tee",owned)==1,"a single colour owned: one owned swatch")
		for i=2,#tee do assert(teeShut[tee[i].id],"the rest are locked gated colours")end
		local hats=Wear.swatchRow("pip","sunhat",owned)
		assert(hats and #hats==#Wear.lockedSwatches("pip","sunhat",owned),"nothing owned: its locked gated colours alone")
		Levels.inject(nil)
	end)

	-- Code review (beta 45): a Retrying answer is the server's last word on that equip, so the queue lets go of it and
	-- sends the tap waiting behind it (before, every later swatch waited for the whole session). Studio only (GUI module).
	if not offline then
		test("a Retrying answer frees the queue: the waiting tap is sent",function()
			local Shop=require(client.WardrobeShop)
			local q=Swatches.new()
			local a,b=order("a","beanie_sky"),order("b","beanie_gold")
			q:tap(a);q:tap(b)
			local sent={}
			local fake={equips={a},swatchQueue=q,pending=a,confirmed={},petId="pip",callbacks={equip=function(o)table.insert(sent,o)end}}
			Shop.result(fake,{id="a",status="Retrying"})
			assert(#sent==1 and sent[1]==b and fake.pending==b and q.inflight==b and q.queued==nil,"the waiting tap goes out")
			Shop.result(fake,{id="b",status="Retrying"})
			assert(not q:busy(),"nothing left in flight")
		end)
		-- Beta 57: a locked gated colour is previewed and focused in the pane; it never sends a wear, and the pad's
		-- cycle steps over it back to the owned face.
		test("a locked swatch tap previews it and sends no wear; the cycle never wears it",function()
			local Shop=require(client.WardrobeShop)
			local Levels=require(Shared.Levels)
			Levels.inject({flags={LevelsMatter=true},studio=true,shipped={gates=true,track=true,medals=true,juice=true}})
			local sent={}
			local fake=setmetatable({tiles={{id="beanie",family="beanie"}},index=1,petId="pip",
				ctx={closet=true,row={owned={"beanie"},equipped={Hat="beanie"}}},
				callbacks={equip=function(o)table.insert(sent,o)end},refresh=function()end},{__index=Shop})
			local okT,why=pcall(function()
				assert(fake:tapSwatch("beanie_rose")==true and #sent==0 and fake.swatchQueue==nil,"previewed, no wear order")
				assert(fake:focusedId()=="beanie_rose","the pane shows the locked colour")
				assert(fake:tapSwatch("beanie_rose")==false and #sent==0,"again: nothing")
				assert(fake:cycleSwatch(1)==true and #sent==0 and fake:focusedId()=="beanie_lime","the pad steps on to the next locked colour, previewed")
				assert(fake:cycleSwatch(1)==true and #sent==0 and fake:focusedId()=="beanie","and wraps back to the owned face (already worn: no wear)")
				assert(fake:tapSwatch("beanie_mint")==false and #sent==0,"an unowned egg colour is not in the row")
			end)
			Levels.inject(nil)
			assert(okT,why)
		end)
	end
	return {passed=#cases,cases=cases}
end
