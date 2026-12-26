-- NEW until tapped, the server lane (artifacts/qa-2026-11-29-beta55/PLAN-ONE-ENTRY.md B and "Revised after the architect
-- review"): rack.fresh. One hook in HatchProgress transact pushes what a write made new (before vs after, FreshItems.diff):
-- once, never for a duplicate, a refund or a write with no new row, capped at 48 with the oldest dropped, outfit keys
-- carrying the pet. rackSeen (Hatching.freshSeen) hides keys in memory at once with no write and merges them with the lease
-- renew (no revision bump), the next real write and the release; a failed merge never fails either. A malformed `fresh`
-- never refuses an egg and a later build's prefixes are kept. The player's own wear writes clear their keys in that same
-- write (a NoChange wear hides in memory). Direct Star purchases (`wearable:`) and the starter are never marked.
-- Offline: scripts/run_dash_server_specs.py. Studio: require(ServerScriptService.Server.ZZSpecs.RackFresh)(Server).
return function(server)
	local H=require(server.HatchProgress)
	local RackState=require(server.RackState)
	local W=require(server.WearableState)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Rack=require(Shared.DailyRack)
	local Fresh=require(Shared.FreshItems)
	local Skins=require(Shared.ToySkins)
	local Toys=require(Shared.ToyCatalog)
	local Look=require(Shared.LookEggCatalog)
	local Catalog=require(Shared.WearableCatalog)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local function same(a,b)
		if type(a)~=type(b)then return false end
		if type(a)~="table"then return a==b end
		for k,v in pairs(a)do if not same(v,b[k])then return false end end
		for k in pairs(b)do if a[k]==nil then return false end end
		return true
	end
	local function on(parts)
		local env={flags={DailyRack=true},studio=true}
		for k,v in pairs(parts or {})do env[k]=v end
		assert(Rack.inject(env),"inject needs Studio (or the offline mocks)")
	end
	local fixtures=0
	local function adapterFor(db,c)
		return {now=function()return c.now end,guid=function()c.serial+=1;return c.prefix..c.serial end,
			random=function()return c.unit or .5 end,wait=function()end,
			update=function(key,transform)
				c.writes+=1
				if c.failNext=="before"then c.failNext=nil;error("store down")end
				local value=transform(copy(db[key]))
				if value then db[key]=copy(value)end
				return copy(value)
			end}
	end
	local function rejoin(h,db,c,changes)
		H.release(h);c.now+=200
		local saved=db.player_1.hatching
		saved.lease.expiresAt=0
		for k,v in pairs(changes or {})do saved[k]=copy(v)end
		local again=H.load(1,{},adapterFor(db,c));assert(again.status=="Ready","rejoin "..tostring(again.status))
		again.restricted=h.restricted
		return again
	end
	local function fixture(changes)
		fixtures+=1
		local db,c={},{now=1795410000+3600,serial=0,writes=0,prefix="rf_"..fixtures.."_"}
		local h=H.load(1,{},adapterFor(db,c));assert(h.status=="Ready","fixture "..tostring(h.status))
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		h.restricted=false
		local base={nectar=5000}
		for k,v in pairs(changes or {})do base[k]=v end
		return rejoin(h,db,c,base),db,c
	end
	local function saved(db)return Fresh.read(db.player_1.hatching.rack)end
	local serial=0
	-- An Outfit Egg for pip, as the client sends it (RackShop.request's shape).
	local function outfit(h,overrides)
		local rack=H.public(h).rack
		serial+=1
		local r={requestId="rfreq-"..serial,petId="pip",day=rack.day,price=rack.price,mode=rack.mode,poolKey=rack.pets.pip.poolKey,equip=false}
		for k,v in pairs(overrides or {})do r[k]=v end
		local ok,why,record=H.rackEgg(h,"outfit",r)
		assert(ok and why=="Saved","the Outfit Egg: "..tostring(why))
		return record,r
	end
	local function ask(h,egg)
		local rack=H.public(h).rack
		local view=if egg=="toy"then rack.toyEgg elseif egg=="toycolour"then rack.toy else rack[egg]
		serial+=1
		return {requestId="rfreq-"..serial,petId="pip",day=rack.day,price=view.price,mode=view.mode,poolKey=view.poolKey}
	end
	local function keys(prefix,n)local list={};for i=1,n do table.insert(list,prefix..i)end;return list end

	local ok,problem=pcall(function()
	test("a grant pushes its key once: the Outfit Egg (the pet in the key), its replay none, the next egg after it; published",function()
		on()
		local h,db=fixture()
		assert(#saved(db)==0,"the starter is not a new find")
		local record,request=outfit(h)
		local key=Fresh.outfit("pip",record.item)
		assert(string.sub(key,1,11)=="outfit:pip:"and same(saved(db),{key}),"the outfit key carries the pet")
		assert(same(H.public(h).rack.fresh,{key}),"published in state.rack.fresh")
		local again,whyAgain=H.rackEgg(h,"outfit",request);assert(again and whyAgain=="AlreadySaved")
		assert(same(saved(db),{key}),"a replay pushes nothing")
		local second=outfit(h)
		assert(same(saved(db),{key,Fresh.outfit("pip",second.item)}),"oldest first")
		assert(not RackState.broken(db.player_1.hatching),"the rack still reads")
		Rack.inject(nil)
	end)

	test("one hook: the daily Toy Egg (a colour of a new toy gives both keys) and the Paint Egg (colour, finish or charm)",function()
		on()
		local h,db=fixture({toyUnlocks={}})
		local okT,whyT,rec=H.rackEgg(h,"toy",(ask(h,"toy")));assert(okT and whyT=="Saved",tostring(whyT))
		local row=Skins.dailyRow(rec.item)
		local want={Fresh.toy(row.toy)}
		if not row.original then table.insert(want,Fresh.toySkin(rec.item))end
		table.sort(want)
		assert(same(saved(db),want),"the toy egg's keys")
		local okP,whyP,paint=H.rackEgg(h,"paint",(ask(h,"paint")));assert(okP and whyP=="Saved",tostring(whyP))
		local key=if paint.kind=="colour"then Fresh.paint(paint.item)elseif paint.kind=="mat"then Fresh.mat(paint.item)
			else Fresh.charm(Look.shape(paint.item))
		local list=saved(db)
		assert(#list==#want+1 and list[#list]==key,"the Paint Egg's "..tostring(paint.kind).." key, after the toy's")
		Rack.inject(nil)
	end)

	test("a duplicate, a refund or a write with no new row pushes nothing",function()
		on()
		local before={petWearables={pip={owned={"beanie"},equipped={}}},toyUnlocks={ball=true},charmUnlocks={dot=true},
			rack={v=1,toy={owned={ball_sky=true}},paint={owned={rose=true},mats={}}}}
		assert(#Fresh.diff(before,copy(before))==0,"the same rows: nothing new")
		local refund=copy(before);refund.petWearables.pip.owned={};refund.toyUnlocks={};refund.rack.paint.owned={}
		assert(#Fresh.diff(before,refund)==0,"a row taken away: nothing new")
		local off=copy(before);off.toyUnlocks.bone=false;off.charmUnlocks.ring="yes"
		assert(#Fresh.diff(before,off)==0,"only true flags are owned")
		local more=copy(before);table.insert(more.petWearables.pip.owned,"beanie");more.rack.paint.mats.gloss=true
		assert(same(Fresh.diff(before,more),{"mat:gloss"}),"a repeated row is not new; the finish is")
		local h,db=fixture()
		outfit(h)
		local list=saved(db)
		assert(H.grantPurchase(h,"rf-stars",3,false))
		assert(same(saved(db),list),"a Star grant adds no row")
		Rack.inject(nil)
	end)

	test("the cap: 48 kept, the oldest drops; a key pushed again moves to the end",function()
		on()
		local h,db,c=fixture()
		h=rejoin(h,db,c,{rack={v=1,fresh=keys("toy:k",48)}})
		local record=outfit(h)
		local list=saved(db)
		assert(#list==Fresh.Cap and list[1]=="toy:k2"and list[48]==Fresh.outfit("pip",record.item),"49 -> the oldest drops")
		local pushed=Fresh.push({"toy:a","toy:b","toy:c"},{"toy:a"})
		assert(same(pushed,{"toy:b","toy:c","toy:a"}))
		assert(#Fresh.push(keys("toy:x",40),keys("toy:y",40))==Fresh.Cap)
		Rack.inject(nil)
	end)

	test("outfit keys carry the pet: one item id on two pets is two keys",function()
		local owned=Fresh.owned({petWearables={pip={owned={"beanie"}},blip={owned={"beanie"}}}})
		assert(owned["outfit:pip:beanie"]and owned["outfit:blip:beanie"])
		local new=Fresh.diff({petWearables={pip={owned={"beanie"}}}},{petWearables={pip={owned={"beanie"}},blip={owned={"beanie"}}}})
		assert(same(new,{"outfit:blip:beanie"}))
	end)

	test("rackSeen hides at once in memory (no write), merges with the lease renew without a revision bump",function()
		on()
		local h,db,c=fixture()
		h=rejoin(h,db,c,{rack={v=1,fresh={"toy:a","toy:b","zzz:later"}}})
		local writes,revision=c.writes,h.state.revision
		assert(H.freshSeen(h,{"toy:a"}),"a listed key is hidden")
		assert(c.writes==writes,"no write for a tap")
		assert(same(H.public(h).rack.fresh,{"toy:b","zzz:later"}),"hidden from the snapshot at once")
		assert(same(saved(db),{"toy:a","toy:b","zzz:later"}),"still saved until the next write")
		assert(not H.freshSeen(h,{"toy:a"}),"already hidden: no change")
		assert(not H.freshSeen(h,{"toy:zzz",5,string.rep("x",200),{}}),"unlisted, malformed: nothing kept")
		assert(H.renew(h))
		assert(same(saved(db),{"toy:b","zzz:later"})and db.player_1.hatching.revision==revision,"merged, no revision bump")
		assert(next(h.freshSeen)==nil,"merged keys leave the memory set")
		assert(same(H.public(h).rack.fresh,{"toy:b","zzz:later"}))
		-- a batch: at most FreshItems.Batch keys are read from one send
		h=rejoin(h,db,c,{rack={v=1,fresh=keys("toy:n",20)}})
		assert(H.freshSeen(h,keys("toy:n",20)))
		assert(#H.public(h).rack.fresh==20-Fresh.Batch,"only the first "..Fresh.Batch)
		Rack.inject(nil)
	end)

	test("the next real write and the release carry the taps too",function()
		on()
		local h,db,c=fixture()
		h=rejoin(h,db,c,{rack={v=1,fresh={"toy:a","toy:b","toy:c"}}})
		assert(H.freshSeen(h,{"toy:a"}))
		assert(H.grantPurchase(h,"rf-carry",3,false))
		assert(same(saved(db),{"toy:b","toy:c"})and next(h.freshSeen)==nil,"merged in the write")
		assert(H.freshSeen(h,{"toy:b"}))
		local record=outfit(h)
		assert(same(saved(db),{"toy:c",Fresh.outfit("pip",record.item)}),"a tap merged and a grant pushed in one write")
		assert(H.freshSeen(h,{"toy:c"}))
		H.release(h)
		assert(same(saved(db),{Fresh.outfit("pip",record.item)}),"the release carries it")
		Rack.inject(nil)
	end)

	test("a failed merge never fails the lease or a write; the tap stays hidden and merges later",function()
		on()
		local h,db,c=fixture()
		h=rejoin(h,db,c,{rack={v=1,fresh={"toy:a","toy:b"}}})
		local real=H.mergeFresh
		H.mergeFresh=function()error("merge down")end
		local okM,result=pcall(function()
			assert(H.freshSeen(h,{"toy:a"}))
			local renewed,status=H.renew(h)
			assert(renewed and status=="Ready","the lease renews: "..tostring(status))
			assert(H.grantPurchase(h,"rf-merge",3,false),"a write still saves")
			assert(same(saved(db),{"toy:a","toy:b"})and h.freshSeen["toy:a"],"not merged, still held")
			assert(same(H.public(h).rack.fresh,{"toy:b"}),"still hidden")
		end)
		H.mergeFresh=real
		if not okM then error(result,0)end
		assert(H.renew(h))
		assert(same(saved(db),{"toy:b"}),"merged once it works")
		Rack.inject(nil)
	end)

	test("a malformed fresh never refuses an egg; a later build's keys are kept",function()
		on()
		for _,bad in ipairs({5,"toy:ball",true,{"zzz:later",7,"toy:ball",foo="bar"},{[3]="toy:ball"}})do
			local h,db,c=fixture()
			h=rejoin(h,db,c,{rack={v=1,fresh=bad}})
			assert(not RackState.broken(h.state),"fresh is never in the broken rule")
			local stars=h.state.nectar
			local record=outfit(h)
			assert(h.state.nectar<stars,"the egg was opened")
			local list=saved(db)
			assert(list[#list]==Fresh.outfit("pip",record.item))
			if type(bad)=="table"and bad[1]=="zzz:later"then
				assert(same(list,{"zzz:later","toy:ball",Fresh.outfit("pip",record.item)}),"valid keys kept, junk dropped")
				assert(H.public(h).rack.fresh[1]=="zzz:later","an unknown prefix is published as is")
			end
		end
		Rack.inject(nil)
	end)

	test("wearing it on purpose clears its key in that same write; a NoChange wear hides it in memory",function()
		on()
		local h,db,c=fixture({toyUnlocks={ball=true,bone=true}})
		local record=outfit(h)
		local key=Fresh.outfit("pip",record.item)
		local slot=Catalog.forPet("pip",math.huge).byId[record.item].slot
		local revision=h.state.revision
		assert(H.equipWearable(h,"rf-wear","pip",slot,record.item))
		assert(h.state.revision==revision+1 and not table.find(saved(db),key),"the outfit equip clears it, one write")
		h=rejoin(h,db,c,{rack={v=1,toy={owned={ball_sky=true},worn={}},paint={owned={rose=true},mats={gloss=true}},
			fresh={"toy:ball","toyskin:ball_sky","toy:bone","paint:rose","mat:gloss",key}}})
		assert(H.toySkinWear(h,"rf-skin","ball","ball_sky"))
		assert(same(saved(db),{"toy:bone","paint:rose","mat:gloss",key}),"a toy colour clears the colour and its toy")
		local rev=h.state.revision
		local quote={id=rev..":toy-rfequip",catalogVersion=Toys.CatalogVersion,petId="pip",toyId="bone",
			expectedToy=(h.state.petToys or {}).pip or Toys.Default}
		local okE,whyE=H.toyCommand(h,"toyEquip",quote,rev);assert(okE,"toyEquip: "..tostring(whyE))
		assert(same(saved(db),{"paint:rose","mat:gloss",key}),"choosing the toy clears it")
		assert(H.paintWear(h,"rf-paint","pip","main","rose")and H.paintWear(h,"rf-mat","pip","mat","gloss"))
		assert(same(saved(db),{key}),"a colour and a finish worn clear theirs")
		local writes=c.writes
		local okN,whyN=H.equipWearable(h,"rf-again","pip",slot,record.item)
		assert(okN and whyN=="NoChange"and c.writes==writes,"already worn: no write")
		assert(h.freshSeen[key]and #H.public(h).rack.fresh==0,"but seen: hidden now")
		assert(H.renew(h)and #saved(db)==0,"and merged with the lease")
		Rack.inject(nil)
	end)

	test("a direct Star purchase (wearable:) is never marked, even when it lands with the rack on",function()
		on({rack=false})
		local h,db,c=fixture()
		local price=W.price("pip","sunhat")
		c.failNext="before"
		local okA,whyA=H.buyWearable(h,"rf-buy","pip","sunhat",price,false)
		assert(not okA and whyA=="Retrying","held: "..tostring(whyA))
		on()
		local okB,whyB=H.buyWearable(h,"rf-buy","pip","sunhat",price,false)
		assert(okB and whyB=="Saved","the purchase lands: "..tostring(whyB))
		assert(W.owns(db.player_1.hatching,"pip","sunhat")and Fresh.owned(db.player_1.hatching)["outfit:pip:sunhat"])
		assert(#saved(db)==0,"bought on purpose: no NEW")
		Rack.inject(nil)
	end)

	test("the old flat Toy Egg's toy is a new find with the rack on; off (daily rack off) nothing is recorded or written",function()
		local function buy(h)
			local revision=h.state.revision
			local quote={id=revision..":toy-rf",catalogVersion=Toys.CatalogVersion,poolVersion=Toys.PoolVersion,eligible=Toys.remaining(h.state.toyUnlocks)}
			local okT,whyT,receipt=H.toyCommand(h,"toyBuy",quote,revision);assert(okT,"toyBuy: "..tostring(whyT))
			return receipt
		end
		on({toydaily=false})
		local h,db=fixture({toyUnlocks={ball=true}})
		local receipt=buy(h)
		assert(same(saved(db),{Fresh.toy(receipt.toyId)}),"a missing rack gets one, with the key")
		assert(db.player_1.hatching.rack.v==RackState.Version and not RackState.broken(db.player_1.hatching))
		on({rack=false})
		local g,dbg=fixture({toyUnlocks={ball=true}})
		buy(g)
		assert(dbg.player_1.hatching.rack==nil,"off: no rack field written")
		Rack.inject(nil)
	end)
	end)
	Rack.inject(nil)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
