-- The colour system's save path (PaintRackState, RackState.Eggs.paint, HatchProgress.paintWear; COLOUR-SYSTEM-PLAN.md,
-- architect review 1-7): the switch (rack_colours under daily_rack and Alive paint; off = no paint snapshot and NotReady);
-- the Paint Egg as a rack egg (one charge per request id, rack.last.kind, a colour, finish or charm granted, never one
-- the save owns, a stale pool or day refused with no charge, restricted players' `next`); the old Paint Egg's lookBuy
-- NotReady while on, its saved receipt still replaying; paintWear (owned only, refused under Guard.other, NoChange, the
-- worn ids on the public appearance for every client, a worn finish's look); a malformed rack.paint refusing only paint
-- actions and never written over. Offline: scripts/run_dash_server_specs.py.
return function(server)
	local H=require(server.HatchProgress)
	local A=require(server.PetAppearance)
	local HS=require(server.HueState)
	local LS=require(server.LookState)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Rack=require(Shared.DailyRack)
	local P=require(Shared.PaintRack)
	local C=require(Shared.ColourCatalog)
	local Hue=require(Shared.HueCatalog)
	local LE=require(Shared.LookEggCatalog)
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
		again.restricted=h.restricted;again.lookAvailable=true
		return again
	end
	local function fresh(changes)
		fixtures+=1
		local db,c={},{now=1795410000+3600,serial=0,prefix="pe_"..fixtures.."_"}
		local h=H.load(1,{},adapterFor(db,c));assert(h.status=="Ready","fixture "..tostring(h.status))
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		h.restricted=false
		local base={nectar=5000}
		for k,v in pairs(changes or {})do base[k]=v end
		local again=rejoin(h,db,c,base);again.restricted=false
		return again,db,c
	end
	local serial=0
	local function ask(h,overrides)
		local rack=H.public(h).rack
		local view=rack.paint
		serial+=1
		local r={requestId="pe-"..serial,petId="pip",day=rack.day,price=view.price,mode=view.mode,poolKey=view.poolKey}
		for k,v in pairs(overrides or {})do r[k]=v end
		return r,view
	end
	local function lookQuote(h)
		local s=h.state
		return {id=tostring(s.revision)..":look-"..tostring(s.operationSeq+1),catalogVersion=Hue.CatalogVersion,poolVersion=LE.PoolVersion,
			price=LE.Price,selectionMode="random",missingCharms=LE.missing(s.charmUnlocks),charmMisses=LS.misses(s)},s.revision
	end

	local ok,problem=pcall(function()
	test("the switch: rack_colours (missing = on) needs daily_rack and the Alive paint switch; off is the game before",function()
		assert(table.find(Rack.Features,"colours")and Rack.Defaults.colours==true and Rack.Needs.colours=="rack"and Rack.NeedsAlive.colours=="paint")
		assert(Rack.key("colours")=="rack_colours"and Rack.attribute("colours")=="RackColours_on"and Rack.EggSwitch.paint=="colours")
		assert(Rack.resolve("colours",nil,nil,true)==true and Rack.resolve("colours",true,nil,false)==false,"beta-only ceiling")
		on();assert(Rack.on("colours"))
		on({rack=false});assert(not Rack.on("colours"),"under daily_rack")
		on({alive_paint=false});assert(not Rack.on("colours"),"under Alive paint")
		on({colours=false});assert(not Rack.on("colours")and Rack.on("rack"))
		local h=fresh()
		assert(H.public(h).rack.paint==nil,"off: no Paint Egg snapshot")
		local okB,why=H.rackEgg(h,"paint",{requestId="off-1",petId="pip",day=Rack.today(1795410000+3800),price=P.Price,mode="random",poolKey="x"})
		assert(not okB and why=="NotReady"and h.state.nectar==5000)
		local okW,whyW=H.paintWear(h,"off-w","pip","main","rose");assert(not okW and whyW=="NotReady")
		local hues=A.public({},{},h.state.petHues,{},{},{},"pip",{},h.state)
		assert(hues.pip.mainColour==nil and hues.pip.paintMat==nil,"off: no worn ids on the appearance")
	end)
	test("the Paint Egg: one charge per request id, the pick owned, rack.last.kind, a replay read-only",function()
		on()
		local h=fresh()
		local r,view=ask(h)
		assert(view and view.egg=="paint"and not view.rest and view.price==P.Price)
		local okB,why,record=H.rackEgg(h,"paint",r)
		assert(okB and why=="Saved",tostring(why))
		assert(h.state.nectar==5000-P.Price)
		local kind=C.kind(record.item)
		assert(record.egg=="paint"and record.kind==kind and h.state.rack.last.kind==kind,"rack.last.kind")
		local owned=P.owned(h.state)
		assert((kind=="colour"and owned.colours[record.item])or(kind=="mat"and owned.mats[record.item])
			or(kind=="charm"and h.state.charmUnlocks[LE.shape(record.item)]),"the pick is owned")
		local again,whyAgain,r2=H.rackEgg(h,"paint",r)
		assert(again and whyAgain=="AlreadySaved"and r2.item==record.item and h.state.nectar==5000-P.Price,"a replay, no charge")
		-- the snapshot moved on: the old pool key is refused with no charge
		local stale=table.clone(r);stale.requestId="pe-stale"
		local okS,whyS=H.rackEgg(h,"paint",stale)
		assert(not okS and whyS=="PoolChanged"and h.state.nectar==5000-P.Price)
		local late=ask(h,{day=r.day+1})
		local okD,whyD=H.rackEgg(h,"paint",late);assert(not okD and whyD=="DayChanged")
	end)
	test("every unit rolls its row; never a duplicate; buying out a day rests the egg (RackDone)",function()
		on()
		local h=fresh({nectar=100000})
		local seen={}
		for i=1,60 do
			local r,view=ask(h)
			if view.rest then break end
			local okB,why,record=H.rackEgg(h,"paint",r)
			assert(okB and why=="Saved",tostring(why))
			assert(not seen[record.item],"a duplicate "..record.item);seen[record.item]=true
			assert(i<60,"the egg never rested")
		end
		local r,view=ask(h)
		assert(view.rest)
		local okB,why=H.rackEgg(h,"paint",r);assert(not okB and why=="RackDone")
	end)
	test("restricted players never roll: the first unowned pick, commons first",function()
		on()
		local h=fresh();h.restricted=true
		local r,view=ask(h)
		assert(view.mode=="fixed"and view.next~=nil)
		assert(view.sparkle==nil or view.sparkle.units==0,"never the sparkle on the fixed path")
		local okB,why,record=H.rackEgg(h,"paint",r)
		assert(okB and why=="Saved"and record.item==view.next,tostring(why))
		assert(C.colour(record.item)and C.colour(record.item).tier=="common")
	end)
	test("a charm comes out as an epic row into charmUnlocks (a field every build accepts)",function()
		on()
		local h,db,c=fresh()
		-- own every colour and finish dealt today, so the one missing charm is the only row left
		local day=H.public(h).rack.day
		local d=P.deal(day)
		local owned,mats={},{}
		for _,id in ipairs(d.colours)do owned[id]=true end
		if d.sparkle then owned[d.sparkle]=true end
		for _,id in ipairs(d.mats)do mats[id]=true end
		h=rejoin(h,db,c,{rack={v=1,paint={owned=owned,mats=mats}},charmUnlocks={dot=true,ring=true}});h.restricted=false
		local r,view=ask(h)
		assert(#view.items>0 and view.total>0)
		for _,row in ipairs(view.items)do if row.units>0 then assert(row.id=="charm_pebble"and row.tier=="epic",row.id)end end
		local okB,why,record=H.rackEgg(h,"paint",r)
		assert(okB and why=="Saved"and record.item=="charm_pebble"and record.kind=="charm",tostring(why))
		assert(h.state.charmUnlocks.pebble==true and LS.valid(h.state),"charmUnlocks, as every build reads it")
		local _,after=ask(h);assert(after.rest,"all owned: the egg rests")
	end)
	test("the old Paint Egg: lookBuy is NotReady while colours is on; a saved receipt still replays; its reveal blocks paint actions",function()
		on({colours=false})
		local h=fresh()
		local q,rev=lookQuote(h)
		local okL,whyL=H.hueCommand(h,"lookBuy",q,rev)
		assert(okL,"off: the old egg sells: "..tostring(whyL))
		assert(h.state.pendingHueResult~=nil,"its reveal waits to be opened")
		on()
		local q2,rev2=lookQuote(h)
		local okN,whyN=H.hueCommand(h,"lookBuy",q2,rev2)
		assert(not okN and whyN=="NotReady","on: a new lookBuy is NotReady")
		local okR,whyR=H.hueCommand(h,"lookBuy",q,rev)
		assert(okR and whyR=="AlreadySaved","the saved receipt replays")
		local stars=h.state.nectar
		local okP,whyP=H.rackEgg(h,"paint",(ask(h)))
		assert(not okP and whyP=="RevealPending"and h.state.nectar==stars,"the new egg waits for the old reveal")
		local okW,whyW=H.paintWear(h,"pw-guard","pip","main","original")
		assert(not okW and whyW=="RevealPending","paintWear refuses under Guard.other")
		-- the acknowledge still works, then paint actions are free again
		local pending=h.state.pendingHueResult
		local ack={id=tostring(h.state.revision)..":store-1",catalogVersion=Hue.CatalogVersion,resultId=pending.id}
		local okA,whyA=H.hueCommand(h,"hueStore",ack,h.state.revision)
		assert(okA,"hueStore: "..tostring(whyA))
		assert(h.state.pendingHueResult==nil and HS.valid(h.state))
		assert(H.paintWear(h,"pw-after","pip","main","original"))
	end)
	test("paintWear: owned picks only (stored or derived), NoChange, the ids on everyone's appearance, a worn finish's look",function()
		on()
		local h,db,c=fresh()
		h=rejoin(h,db,c,{hueInventory={rose=1,tide=0,citrus=0,iris=0,reset=0},finishInventory={gloss=1,matte=0,jelly=0}})
		local okR,whyR=H.paintWear(h,"pw-1","pip","main","rose");assert(okR,"a held pot's colour: "..tostring(whyR))
		assert(h.state.rack.paint.worn.pip.main=="rose")
		local okN,whyN=H.paintWear(h,"pw-2","pip","main","rose");assert(okN and whyN=="NoChange",tostring(okN)..tostring(whyN))
		local okO,whyO=H.paintWear(h,"pw-3","pip","main","lagoon");assert(not okO and whyO=="NotOwned")
		local okF,whyF=H.paintWear(h,"pw-4","pip","mat","satin");assert(not okF and whyF=="NotOwned","a gloss jar is not Satin")
		assert(H.paintWear(h,"pw-5","pip","mat","gloss"))
		local okU,whyU=H.paintWear(h,"pw-6","puddle","main","rose");assert(not okU and whyU=="Unowned")
		local okI,whyI=H.paintWear(h,"pw-7","pip","main","not_a_colour");assert(not okI and whyI=="InvalidPaint")
		local pub=A.public({},{},h.state.petHues,{},{},{},"pip",{},h.state)
		assert(pub.pip.mainColour=="rose"and pub.pip.paintMat=="gloss"and pub.pip.finish=="gloss"and pub.pip.sheen==0)
		local snap=H.public(h).rack.paint
		assert(snap.worn.pip.main=="rose"and snap.owned.rose and snap.mats.gloss,"the snapshot's owned counts the derived")
		-- back to the old look: the key goes
		assert(H.paintWear(h,"pw-8","pip","main","none"))
		assert(h.state.rack.paint.worn.pip.main==nil and h.state.rack.paint.worn.pip.mat=="gloss")
		-- the save is still one every build loads (rack is never part of HatchProgress.valid)
		h=rejoin(h,db,c);assert(h.state.rack.paint.worn.pip.mat=="gloss")
		on({colours=false})
		pub=A.public({},{},h.state.petHues,{},{},{},"pip",{},h.state)
		assert(pub.pip.paintMat==nil and pub.pip.finish=="standard","off: the old look, the data kept")
	end)
	test("a malformed rack.paint refuses only paint actions and is never written over",function()
		on()
		local h,db,c=fresh()
		h=rejoin(h,db,c,{rack={v=1,paint=7}});h.restricted=false
		local snap=H.public(h).rack
		assert(snap.paint.broken and snap.paint.rest)
		local r={requestId="pe-broken",petId="pip",day=snap.day,price=P.Price,mode=snap.mode,poolKey=snap.paint.poolKey}
		local okB,whyB=H.rackEgg(h,"paint",r);assert(not okB and whyB=="RackBroken",tostring(whyB))
		local okW,whyW=H.paintWear(h,"pw-b","pip","main","original");assert(not okW and whyW=="RackBroken")
		local outfit=snap.pets.pip
		local okO,whyO=H.rackEgg(h,"outfit",{requestId="pe-outfit",petId="pip",day=snap.day,price=snap.price,mode=snap.mode,poolKey=outfit.poolKey})
		assert(okO and whyO=="Saved","the Outfit Egg still works: "..tostring(whyO))
		assert(h.state.rack.paint==7,"never written over")
	end)
	test("lesson A: a worn body colour (paintWear) counts as painted; original and a secondary alone do not (code review)",function()
		local Teach=require(Shared.TeachMarks)
		assert(not Teach.painted({}))
		assert(not Teach.painted({rack={paint={worn={pip={main="original"}}}}}),"original is not paint")
		assert(not Teach.painted({rack={paint={worn={pip={secondary="lagoon"}}}}}),"the main channel only")
		assert(Teach.painted({rack={paint={worn={pip={main="cookie_dough"}}}}}),"a worn colour is paint")
		assert(not Teach.painted({rack={paint=7}}),"a malformed field never errors")
	end)
	end)
	Rack.inject(nil)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
