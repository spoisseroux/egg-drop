-- The fruit's training boost across versions (beta 46 note 12). Offline only (scripts/run_dash_server_specs.py), where
-- `offline` holds the new tree, the base commit and the live build. A save whose `fruit` field holds the boost counts
-- (fruit.boosts) and a receipt naming its stat, with the boosted stat's XP in petStats, loads on the live build and on
-- the base commit with its Stars and stats intact; they save over it; this build loads it back, never errors, and never
-- trains past the day's three a pet.
return function(_,offline)
	local new,base,live=offline.new,offline.base,offline.live
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local function open(tree,db,c)
		local H=tree.require(tree.server.HatchProgress)
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "fb"..c.serial end,random=function()return .37 end,wait=function()end,
			update=function(key,transform)local value=transform(copy(db[key]))if value then db[key]=copy(value)end;return copy(value)end}
		local h=H.load(1,{},adapter);h.restricted=false
		return h,H
	end
	local function later(db,c)c.now+=200;db.player_1.hatching.lease.expiresAt=0 end
	local Fruit=new.require(new.shared.GardenFruit)
	local Eggs=new.require(new.shared.EggCatalog)
	local Pets=new.require(new.shared.PetCatalog)

	for _,pair in ipairs({{"live",live},{"base",base}})do
		local label,old=pair[1],pair[2]
		test("a save with fruit boosts loads on the "..label.." build, which saves over it; this build reads it back, at most three a pet a day",function()
			local db,c={},{now=1795410000+3600,serial=0}
			local h,H=open(new,db,c)
			assert(H.grantStarter(h,false,true)and H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
			local pet
			for _,entry in ipairs(Pets.collection)do if Eggs.isOwned(h.state.inventoryMask,entry.id)then pet=entry.id;break end end
			assert(pet,"a starter pet")
			for k=1,2 do
				local ok,why=H.fruitClaim(h,"fruit-"..k,pet,"speed")
				assert(ok and why=="Saved",why)
			end
			assert(db.player_1.hatching.fruit.boosts[pet]==2 and db.player_1.hatching.petStats[pet].speed==2)
			assert(db.player_1.hatching.fruit.receipt.stat=="speed")
			H.release(h);later(db,c)
			local stars=db.player_1.hatching.nectar
			local o,OH=open(old,db,c)
			assert(o.status=="Ready",label.." loads it: "..tostring(o.status))
			assert(o.state.nectar==stars,label.." keeps the Stars")
			assert(OH.grantPurchase(o,"fund-old",3,false),label.." saves over it")
			assert(db.player_1.hatching.petStats[pet].speed==2,label.." keeps the stat XP")
			OH.release(o);later(db,c)
			local back,BH=open(new,db,c)
			assert(back.status=="Ready"and back.state.nectar==stars+3)
			local left=BH.fruitBoostsLeft(back,pet)
			assert(left>=0 and left<=Fruit.Boost.perPet)
			for k=3,8 do assert(BH.fruitClaim(back,"fruit-"..k,pet,"speed"))end
			local speed=back.state.petStats[pet].speed
			assert(speed<=2+Fruit.Boost.perPet and speed==2+left,"never past the day's three: "..speed)
		end)
	end
	return {passed=#cases,cases=cases}
end
