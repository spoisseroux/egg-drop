-- The daily Toy Egg (beta 54 note 5; artifacts/qa-2026-11-29-beta54/TOY-EGG-PLAN.md and its architect review), the
-- shared rules and the save path. The switch (toy_daily under rack_toys under daily_rack, missing = on, the beta-only
-- ceiling); the data (6 toys x 5 entries: the original and 4 colours) and the deal (every toy every day in today's
-- colour, every entry back within 5 days); the odds (exact integers, the roll is the shown odds, owned picks leave,
-- the egg rests); the grant (an original unlocks its toy; a colour of a toy the save lacks gives both and wears it; a
-- colour of an owned toy is only the colour; one charge per request id; the save still loads); a broken rack or
-- rack.toy rests it (review 2: one rule, no fallback); while it is on, a NEW Toy Colour Egg or flat Toy Egg request is
-- refused with no charge, while a replay or a reservation already made still finishes (review 1); off is the game
-- before; restricted players' fixed path: what the snapshot says is next is what the server grants (review 7).
-- Offline: scripts/run_dash_server_specs.py. Studio: require(ServerScriptService.Server.ZZSpecs.ToyEgg)(Server).
return function(server)
	local H=require(server.HatchProgress)
	local RackState=require(server.RackState)
	local Config=require(server.RackConfig)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Rack=require(Shared.DailyRack)
	local Skins=require(Shared.ToySkins)
	local Toys=require(Shared.ToyCatalog)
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
	local DAY0=20420
	local function on(parts)
		local env={flags={DailyRack=true},studio=true}
		for k,v in pairs(parts or {})do env[k]=v end
		assert(Rack.inject(env),"inject needs Studio (or the offline mocks)")
	end
	local ALLTOYS={ball=true,bone=true,sparkler=true,wobble_top=true,squeaky_carrot=true,pocket_deck=true}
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
	local function fresh(changes)
		fixtures+=1
		local db,c={},{now=1795410000+3600,serial=0,writes=0,prefix="te_"..fixtures.."_"}
		local h=H.load(1,{},adapterFor(db,c));assert(h.status=="Ready","fixture "..tostring(h.status))
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		h.restricted=false
		local base={nectar=5000,toyUnlocks={}}
		for k,v in pairs(changes or {})do base[k]=v end
		return rejoin(h,db,c,base),db,c
	end
	local serial=0
	-- The request the client sends for what it was shown (RackShop.request's shape).
	local function ask(h,egg,overrides)
		local rack=H.public(h).rack
		local view=if egg=="toy"then rack.toyEgg elseif egg=="toycolour"then rack.toy else rack[egg]
		serial+=1
		local r={requestId="tereq-"..serial,petId="pip",day=rack.day,price=view.price,mode=view.mode,poolKey=view.poolKey}
		for k,v in pairs(overrides or {})do r[k]=v end
		return r,view
	end
	-- The roll's unit that lands on `id` (the middle of its units).
	local function unitFor(view,id)
		local at=0
		for _,row in ipairs(view.items)do
			if row.id==id then assert(row.units>0,id.." has no units");return(at+row.units*.5)/view.total end
			at+=row.units
		end
		error("not on the view: "..tostring(id))
	end

	local ok,problem=pcall(function()
	test("the switch: toy_daily (missing = on) needs rack_toys and daily_rack, the beta-only ceiling; owner chat",function()
		assert(table.find(Rack.Features,"toydaily")and Rack.Defaults.toydaily==true and Rack.Needs.toydaily=="toys")
		assert(Rack.key("toydaily")=="toy_daily"and Rack.attribute("toydaily")=="ToyDaily_on")
		assert(table.find(Rack.Eggs,"toy")and Rack.EggSwitch.toy=="toydaily"and RackState.switch("toy")=="toydaily")
		assert(RackState.price("toy")==Toys.Cost,"the Toy Egg's own price, never a typed number")
		on();assert(Rack.on("toydaily")and Rack.on("toys"))
		on({toys=false});assert(not Rack.on("toydaily"),"needs rack_toys")
		on({rack=false});assert(not Rack.on("toydaily"),"needs daily_rack")
		on({toydaily=false});assert(not Rack.on("toydaily")and Rack.on("toys"))
		Rack.inject({flags={DailyRack=true},studio=false,place=1});assert(not Rack.on("toydaily"),"another place: the ceiling is closed")
		assert(Rack.resolve("toydaily",nil,nil,true)==true and Rack.resolve("toydaily",false,nil,true)==false and Rack.resolve("toydaily",true,nil,false)==false)
		local p=Config.parse("/rack toydaily off");assert(p and p.features[1]=="toydaily"and p.value==false)
		Rack.inject(nil)
	end)

	test("the data and the deal: 6 toys x 5 entries; every toy every day in today's colour; every entry back within 5 days",function()
		local total=0
		for _,toy in ipairs(Skins.Toys)do
			local list=Skins.dailyColours(toy)
			assert(#list==5,toy)
			local originals=0
			for _,row in ipairs(list)do
				assert(Skins.dailyRow(row.id)==row and row.toy==toy)
				if row.original then originals+=1;assert(row.id==toy and row.rarity=="common")else assert(Skins.ById[row.id]==row)end
			end
			assert(originals==1,toy)
			total+=#list
		end
		assert(total==30 and Skins.dailyRow("none")==nil and Skins.dailyRow(nil)==nil and Skins.DailyPerDay==6 and Skins.dailyPeriod()==1)
		assert(#Skins.dailyPicks(1.5)==0 and #Skins.dailyPicks(0/0)==0)
		local seen,last,mixes={},{},{}
		for d=DAY0,DAY0+59 do
			local picks=Skins.dailyPicks(d)
			assert(#picks==6,"every toy every day")
			local toys,mix={},{}
			for _,row in ipairs(picks)do
				assert(not toys[row.toy],"one pick per toy");toys[row.toy]=true
				local list=Skins.dailyColours(row.toy)
				assert(row.id==list[d%5+1].id,"today's colour of the toy")
				assert(row.weight==Rack.Weights[row.rarity])
				if last[row.id]then assert(d-last[row.id]<=5,row.id.." back within 5 days")end
				last[row.id]=d;seen[row.id]=true
				table.insert(mix,row.rarity)
			end
			table.sort(mix);mixes[table.concat(mix,",")]=true
		end
		local count=0;for _ in pairs(seen)do count+=1 end
		assert(count==30,"every entry is dealt")
		local kinds=0;for _ in pairs(mixes)do kinds+=1 end
		assert(kinds>1,"the rarity mix, and so the odds, change from day to day")
	end)

	test("the odds: exact integers, the roll is the shown odds; owned picks leave; the egg rests; its own pool key",function()
		for d=DAY0,DAY0+29 do
			local view=Skins.dailyView(d,{},{},"random")
			assert(not view.rest and view.mode=="random")
			local sum,percent=0,0
			for _,row in ipairs(view.items)do
				assert(row.units==row.weight and row.owned==false and row.toyOwned==false)
				sum+=row.units;percent+=row.percent
			end
			assert(sum==view.total and math.abs(percent-100)<1e-9)
			local counts={}
			for u=0,view.total-1 do local id=Rack.roll(view,(u+.5)/view.total);counts[id]=(counts[id]or 0)+1 end
			for _,row in ipairs(view.items)do assert((counts[row.id]or 0)==row.units,"enumerated "..row.id)end
		end
		local view=Skins.dailyView(DAY0,ALLTOYS,{},"random")
		for _,row in ipairs(view.items)do
			assert(row.toyOwned==true)
			if row.original then assert(row.owned and row.units==0,"an owned toy's original is Yours")else assert(not row.owned and row.units>0)end
		end
		local all={};for _,row in ipairs(Skins.Rows)do all[row.id]=true end
		local done=Skins.dailyView(DAY0,ALLTOYS,all,"random")
		assert(done.rest and done.total==0 and Rack.roll(done,.5)==nil,"everything owned: the egg rests")
		local ids={};for _,row in ipairs(Skins.dailyPicks(DAY0))do table.insert(ids,row.id)end
		assert(Skins.dailyKey(ids)~=Skins.poolKey(ids),"a Toy Colour Egg pool key never matches the daily egg's")
	end)

	test("the grant: an original unlocks its toy; a colour of a toy the save lacks gives both, worn; one charge per id",function()
		on()
		local h,db,c=fresh()
		local pub=H.public(h).rack
		assert(pub.toyEgg and pub.toyEgg.price==Toys.Cost and #pub.toyEgg.items==6 and not pub.toyEgg.rest and pub.toyEgg.mode=="random")
		assert(pub.toy~=nil,"rack_toys is on: the swatches' owned and worn are published too")
		local skin,original
		for _,row in ipairs(pub.toyEgg.items)do
			if row.original then original=original or row else skin=skin or row end
		end
		assert(skin,"a colour is dealt today")
		local stars=h.state.nectar
		local r,view=ask(h,"toy")
		c.unit=unitFor(view,skin.id)
		local okB,why,record=H.rackEgg(h,"toy",r)
		assert(okB and why=="Saved"and record.item==skin.id and record.egg=="toy"and record.rarity==skin.rarity,tostring(why))
		assert(h.state.nectar==stars-Toys.Cost,"the Toy Egg's price")
		assert(h.state.toyUnlocks[skin.toy]==true,"the toy came with its colour")
		assert(h.state.rack.toy.owned[skin.id]==true and h.state.rack.toy.worn[skin.toy]==skin.id,"and arrives in that colour")
		local again,whyAgain,r2=H.rackEgg(h,"toy",r)
		assert(again and whyAgain=="AlreadySaved"and r2.item==skin.id and h.state.nectar==stars-Toys.Cost,"a replay: no second charge")
		if original then
			local r3,v3=ask(h,"toy")
			c.unit=unitFor(v3,original.id)
			local okO,whyO,rec=H.rackEgg(h,"toy",r3)
			assert(okO and whyO=="Saved"and rec.item==original.id and h.state.toyUnlocks[original.toy]==true)
			assert(h.state.rack.toy.worn[original.toy]==nil,"an original is the toy in its own colour")
		end
		-- the stale view (owned since): no charge, a fresh snapshot
		local before=h.state.nectar
		local okS,whyS=H.rackEgg(h,"toy",{requestId="stale-1",petId="pip",day=r.day,price=r.price,mode=r.mode,poolKey=r.poolKey})
		assert(not okS and whyS=="PoolChanged"and h.state.nectar==before)
		-- buy out the day: the egg rests, RackDone, nothing charged
		for _=1,8 do
			local view2=H.public(h).rack.toyEgg
			if view2.rest then break end
			local okN,whyN=H.rackEgg(h,"toy",(ask(h,"toy")));assert(okN,tostring(whyN))
		end
		assert(H.public(h).rack.toyEgg.rest)
		local rest=h.state.nectar
		local okR,whyR=H.rackEgg(h,"toy",(ask(h,"toy")))
		assert(not okR and whyR=="RackDone"and h.state.nectar==rest)
		local back=rejoin(h,db,c)
		assert(back.state.nectar==rest and same(back.state.toyUnlocks,h.state.toyUnlocks)and same(back.state.rack,h.state.rack),"the save loads as written")
		Rack.inject(nil)
	end)

	test("a colour of a toy already owned is only the colour (the worn one stays); owned skins and toys are never re-granted",function()
		on()
		local h,_,c=fresh({toyUnlocks=ALLTOYS,rack={v=1,toy={owned={},worn={ball="ball_gold"}}}})
		-- ball_gold is worn but not owned: the read keeps it, shown never draws it (ToySkins.shown)
		local view=H.public(h).rack.toyEgg
		local pick
		for _,row in ipairs(view.items)do if not row.original then pick=row;break end end
		assert(pick and pick.toyOwned)
		local r=ask(h,"toy")
		local before=copy(h.state.rack.toy.worn)
		c.unit=unitFor(view,pick.id)
		local okB,why=H.rackEgg(h,"toy",r)
		assert(okB and why=="Saved",tostring(why))
		assert(h.state.rack.toy.owned[pick.id]and same(h.state.rack.toy.worn,before),"the worn colours are the player's choice")
		assert(same(h.state.toyUnlocks,ALLTOYS))
		-- RackState's grant never takes an owned entry
		local s={toyUnlocks=table.clone(ALLTOYS),rack={v=1,toy={owned={[pick.id]=true}}}}
		assert(select(2,RackState.Eggs.toy.grant(s,{day=DAY0},pick.id))=="AlreadyOwned")
		assert(select(2,RackState.Eggs.toy.grant(s,{day=DAY0},"ball"))=="AlreadyOwned")
		assert(select(2,RackState.Eggs.toy.grant(s,{day=DAY0},"nope"))=="InvalidRack")
		Rack.inject(nil)
	end)

	test("review 2: a broken rack or rack.toy rests the egg (RackBroken), never written over, no fallback",function()
		on()
		for _,bad in ipairs({{v=1,toy={owned="junk"}},{v="x"}})do
			local h,db=fresh({rack=bad})
			local pub=H.public(h).rack
			assert(pub.toyEgg.rest and pub.toyEgg.broken,"it rests")
			local stars=h.state.nectar
			local okB,why=H.rackEgg(h,"toy",(ask(h,"toy")))
			assert(not okB and why=="RackBroken"and h.state.nectar==stars)
			assert(same(db.player_1.hatching.rack,bad),"never written over")
		end
		Rack.inject(nil)
	end)

	test("review 1: while on, a NEW Toy Colour Egg or flat Toy Egg request is refused (no charge); replays and reservations finish",function()
		on({toydaily=false})
		local h,db,c=fresh({toyUnlocks={ball=true}})
		-- a Toy Colour Egg bought before the switch
		local r=ask(h,"toycolour")
		local okT,whyT,rec=H.rackEgg(h,"toycolour",r);assert(okT and whyT=="Saved",tostring(whyT))
		-- a flat Toy Egg whose reservation hit a store error before the switch
		local revision=h.state.revision
		local quote={id=revision..":toy-before",catalogVersion=Toys.CatalogVersion,poolVersion=Toys.PoolVersion,eligible=Toys.remaining(h.state.toyUnlocks)}
		c.failNext="before"
		local okQ,whyQ=H.toyCommand(h,"toyBuy",quote,revision)
		assert(not okQ and whyQ=="Retrying",tostring(whyQ))
		on()
		local stars=h.state.nectar
		local again,whyAgain,r2=H.rackEgg(h,"toycolour",r)
		assert(again and whyAgain=="AlreadySaved"and r2.item==rec.item and h.state.nectar==stars,"a replay still answers")
		local okR,whyR=H.toyCommand(h,"toyBuy",quote,revision)
		assert(okR,"the reservation made before the switch finishes: "..tostring(whyR))
		assert(h.state.nectar==stars-Toys.Cost and h.state.pendingToyResult~=nil)
		stars=h.state.nectar
		local okA,whyA=H.toyCommand(h,"toyBuy",quote,revision)
		assert(okA and whyA=="AlreadySaved","its receipt replays")
		assert(H.toyCommand(h,"toyAck",{id=h.state.revision..":toy-ack",catalogVersion=Toys.CatalogVersion,resultId=h.state.pendingToyResult.id},h.state.revision))
		local okN,whyN=H.rackEgg(h,"toycolour",(ask(h,"toycolour")))
		assert(not okN and whyN=="NotReady"and h.state.nectar==stars,"a new Toy Colour Egg: refused, no charge")
		local now=h.state.revision
		local fresh2={id=now..":toy-after",catalogVersion=Toys.CatalogVersion,poolVersion=Toys.PoolVersion,eligible=Toys.remaining(h.state.toyUnlocks)}
		local wallet=h.state.nectar
		local okF,whyF=H.toyCommand(h,"toyBuy",fresh2,now)
		assert(not okF and whyF=="LegacyPurchaseClosed"and h.state.nectar==wallet and h.pending==nil,"a new flat Toy Egg: closed")
		local pub=H.public(h).rack
		assert(pub.toy and pub.toy.owned[rec.item],"the Toy Colour Egg's colours stay owned and published")
		Rack.inject(nil)
	end)

	test("off is the game before: no toyEgg, the toy egg NotReady, the flat Toy Egg buys, the Toy Colour Egg sells",function()
		on({toydaily=false})
		local h=fresh({toyUnlocks={ball=true}})
		local pub=H.public(h).rack
		assert(pub.toyEgg==nil and pub.toy~=nil)
		local stars=h.state.nectar
		local okD,whyD=H.rackEgg(h,"toy",{requestId="off-1",petId="pip",day=pub.day,price=Toys.Cost,mode="random",poolKey="00000000"})
		assert(not okD and whyD=="NotReady"and h.state.nectar==stars)
		local okT,whyT=H.rackEgg(h,"toycolour",(ask(h,"toycolour")));assert(okT and whyT=="Saved")
		local revision=h.state.revision
		local quote={id=revision..":toy-off",catalogVersion=Toys.CatalogVersion,poolVersion=Toys.PoolVersion,eligible=Toys.remaining(h.state.toyUnlocks)}
		assert(H.toyCommand(h,"toyBuy",quote,revision),"the flat Toy Egg sells")
		Rack.inject(nil)
	end)

	test("review 7: restricted players' fixed path: the snapshot's next is the client's next and the server's grant",function()
		on()
		local h=fresh({toyUnlocks={ball=true}})
		h.restricted=true
		for _=1,8 do
			local pub=H.public(h).rack
			local view=pub.toyEgg
			assert(view.mode=="fixed")
			if view.rest then break end
			local client=Skins.dailyView(view.day,h.state.toyUnlocks,RackState.toy(h.state).owned,"fixed")
			assert(view.next and client.next==view.next,"the client's next is the server's")
			assert(Rack.roll(view,nil)==view.next and view.total==1,"the fixed roll is next, no unit")
			local units=0;for _,row in ipairs(view.items)do units+=row.units end
			assert(units==1)
			local okB,why,rec=H.rackEgg(h,"toy",(ask(h,"toy")))
			assert(okB and why=="Saved"and rec.item==view.next,"granted what it said: "..tostring(why))
		end
		assert(H.public(h).rack.toyEgg.rest)
		-- the tie-break: on a day with a common original and a common colour both open, the original comes first
		local found=false
		for d=DAY0,DAY0+60 do
			local v=Skins.dailyView(d,{},{},"fixed")
			local hasColour,hasOriginal=false,false
			for _,row in ipairs(v.items)do
				if row.rarity=="common"and not row.original then hasColour=true end
				if row.original then hasOriginal=true end
			end
			if hasColour and hasOriginal then
				assert(Skins.dailyRow(v.next).original==true and Skins.dailyRow(v.next).rarity=="common",d)
				found=true;break
			end
		end
		assert(found)
		Rack.inject(nil)
	end)
	end)
	Rack.inject(nil)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
