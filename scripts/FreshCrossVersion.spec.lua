-- rack.fresh across versions (qa-2026-11-29-beta55/PLAN-ONE-ENTRY.md "Revised": "Older servers keep it (rack is copied
-- whole)"). A save whose rack holds `fresh` (this build's keys and a later build's prefix), on its own (a rack made by
-- the list alone) or beside Outfit Eggs, loads on the live build and on the base commit with its Stars and wardrobe
-- intact; they save over it (a Star grant, a wardrobe equip, the lease) and keep rack.fresh as it was; this build loads it
-- back and still publishes it, a replay charges nothing and pushes nothing. Offline only (scripts/run_dash_server_specs.py),
-- where `offline` holds the new tree, the base and the live build.
return function(_,offline)
	local new,base,live=offline.new,offline.base,offline.live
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
	local function open(tree,db,c)
		local H=tree.require(tree.server.HatchProgress)
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "fx"..c.serial end,random=function()return .37 end,wait=function()end,
			update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		local h=H.load(1,{},adapter);h.restricted=false
		return h,H
	end
	local function later(db,c)c.now+=200;db.player_1.hatching.lease.expiresAt=0 end
	local Rack=new.require(new.shared.DailyRack)
	local Fresh=new.require(new.shared.FreshItems)
	local W=new.require(new.server.WearableState)
	local Catalog=new.require(new.shared.WearableCatalog)
	assert(Rack.inject({flags={DailyRack=true},studio=true}),"inject needs the offline mocks")

	local ok,problem=pcall(function()
	for _,pair in ipairs({{"live",live},{"base",base}})do
		local label,old=pair[1],pair[2]
		test("a save with rack.fresh beside Outfit Eggs loads on the "..label.." build, which saves over it and keeps fresh",function()
			local db,c={},{now=1795410000+3600,serial=0}
			local h,H=open(new,db,c)
			assert(H.grantStarter(h,false,false)and H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
			H.release(h);later(db,c)
			db.player_1.hatching.nectar=500
			db.player_1.hatching.rack={v=1,fresh={"zzz:later"}}
			h,H=open(new,db,c)
			local items,request={},nil
			for i=1,2 do
				local rack=H.public(h).rack
				request={requestId="fcv-"..label..i,petId="pip",day=rack.day,price=rack.price,mode=rack.mode,poolKey=rack.pets.pip.poolKey,equip=false}
				local okB,why,r=H.rackEgg(h,"outfit",request)
				assert(okB and why=="Saved",tostring(why));table.insert(items,r.item)
			end
			assert(H.freshSeen(h,{Fresh.outfit("pip",items[1])}))
			H.release(h);later(db,c)
			local saved=copy(db.player_1.hatching)
			assert(same(saved.rack.fresh,{"zzz:later",Fresh.outfit("pip",items[2])}),"pushed, and the tap merged at release")
			local o,OH=open(old,db,c)
			assert(o.status=="Ready",label.." loads it: "..tostring(o.status))
			assert(o.state.nectar==saved.nectar and same(o.state.petWearables,saved.petWearables),label.." keeps the Stars and the closet")
			assert(OH.grantPurchase(o,"fund-fresh",3,false),label.." saves over it")
			local slot=Catalog.forPet("pip",math.huge).byId[items[2]].slot
			assert(OH.equipWearable(o,"fcv-old-wear-"..label,"pip",slot,items[2]),label.." wears an egg item")
			OH.release(o);later(db,c)
			if OH.freshSeen then
				-- a build with the list (live since v1211): wearing the item marks it seen, the rest kept (a later prefix too)
				local after=db.player_1.hatching.rack
				local rest,was=copy(after),copy(saved.rack);rest.fresh=nil;was.fresh=nil
				assert(same(rest,was),label.." keeps the rest of rack")
				assert(table.find(after.fresh,"zzz:later"),label.." keeps a later build's prefix")
				for _,key in ipairs(after.fresh)do assert(table.find(saved.rack.fresh,key),label.." adds nothing to fresh")end
			else
				assert(same(db.player_1.hatching.rack,saved.rack),label.." keeps rack.fresh (and the rest of rack) as it was")
			end
			local kept=copy(db.player_1.hatching.rack.fresh)
			local back,BH=open(new,db,c)
			assert(back.status=="Ready"and back.state.nectar==saved.nectar+3)
			assert(W.equipped(back.state,"pip")[slot]~=nil)
			local rack=BH.public(back).rack
			assert(same(rack.fresh,kept),"this build publishes it again (as the old build left it)")
			local stars=back.state.nectar
			local again,whyAgain=BH.rackEgg(back,"outfit",request)
			assert(again and whyAgain=="AlreadySaved"and back.state.nectar==stars,"a replay after the round trip")
			assert(same(Fresh.read(db.player_1.hatching.rack),kept),"and pushes nothing")
		end)
		test("a rack made by the fresh list alone loads on the "..label.." build and survives its writes",function()
			local db,c={},{now=1795410000+3600,serial=0}
			local h,H=open(new,db,c)
			assert(H.grantStarter(h,false,false)and H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
			H.release(h);later(db,c)
			db.player_1.hatching.toyUnlocks={ball=true}
			db.player_1.hatching.rack=nil
			h,H=open(new,db,c)
			local revision=h.state.revision
			local Toys=new.require(new.shared.ToyCatalog)
			local quote={id=revision..":toy-fcv",catalogVersion=Toys.CatalogVersion,poolVersion=Toys.PoolVersion,eligible=Toys.remaining(h.state.toyUnlocks)}
			local inject=Rack.inject({flags={DailyRack=true},studio=true,toydaily=false})
			assert(inject)
			local okT,whyT,receipt=H.toyCommand(h,"toyBuy",quote,revision)
			assert(Rack.inject({flags={DailyRack=true},studio=true}))
			assert(okT,"toyBuy: "..tostring(whyT))
			H.release(h);later(db,c)
			local saved=copy(db.player_1.hatching.rack)
			assert(same(saved,{v=1,fresh={Fresh.toy(receipt.toyId)}}),"the rack is the list alone")
			local o,OH=open(old,db,c)
			assert(o.status=="Ready",label.." loads it: "..tostring(o.status))
			assert(OH.grantPurchase(o,"fund-alone",2,false))
			OH.release(o);later(db,c)
			assert(same(db.player_1.hatching.rack,saved),label.." keeps it")
			local back=open(new,db,c)
			assert(back.status=="Ready"and same(Fresh.read(back.state.rack),saved.fresh))
		end)
	end
	end)
	Rack.inject(nil)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
