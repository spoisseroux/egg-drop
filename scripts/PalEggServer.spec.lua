-- The Pal Egg's save path (artifacts/pals-2026-12-26/PLAN.md Part 1; PalEggState, RackState, HatchProgress.rackEgg /
-- rackPublic, TestUnlock), through the real HatchProgress over an isolated adapter:
--   Offered   no `rack.pal` and NotReady (nothing charged or written) with the build flag off, the switch off, no pal's
--             art in the place, or before the Welcome round is done; else `rack.pal` = PalEgg.view of this save
--   Paid      0, 40, 70, 110, 160, 220 Stars, a new pal each time; all six owned: RackDone; the price is read from the save
--             being written, so the free price works once; NeedStars; a replay and a store error charge and grant once
--   Fixed     a restricted player gets the pals common to legendary; an unseen policy or pool answers with no charge
--   Traps     no lastHatch, no banked egg, no EarnedPets grant; /unlockall grants the ready pals and their closets
-- Offline: DASH_SPECS="PalEggServer" python scripts/run_dash_server_specs.py
return function(_,offline)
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
	local ALL={"puddle","wick","orbit","bloom_pip","foxfire_wick","eclipse_orbit"}
	local PRICES={0,40,70,110,160,220}
	local function tree(isOn,ready)
		local t=offline.fresh("new")
		local P=t.require(t.shared.PalEgg)
		assert(P.inject({on=isOn,ready=ready}))
		assert(t.require(t.shared.DailyRack).inject({flags={DailyRack=true},studio=true}))
		return {t=t,P=P,H=t.require(t.server.HatchProgress),Rack=t.require(t.shared.DailyRack),Eggs=t.require(t.shared.EggCatalog),
			State=t.require(t.server.RackState)}
	end
	local on=tree(true,ALL)
	local function adapterFor(db,c)
		return {now=function()return c.now end,guid=function()c.serial+=1;return "pg"..c.serial end,random=function()c.rolls+=1;return c.unit end,wait=function()end,
			update=function(key,transform)
				c.writes+=1
				if c.failNext=="before"then c.failNext=nil;error("store down")end
				local value=transform(copy(db[key]));if value then db[key]=copy(value)end
				if c.failNext=="after"then c.failNext=nil;error("response lost")end
				return copy(value)
			end}
	end
	-- A save past the Welcome round, with `changes` written into it.
	local function save(m,changes,welcome)
		local db,c={},{now=1795410000+3600,serial=0,writes=0,rolls=0,unit=0}
		local h=m.H.load(1,{},adapterFor(db,c));h.restricted=false;assert(h.status=="Ready")
		if welcome==false then return h,db,c end
		assert(m.H.grantStarter(h,false,false)and m.H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		m.H.release(h);c.now+=100
		local s=db.player_1.hatching;s.lease.expiresAt=0;s.nectar=1000
		for k,v in pairs(changes or {})do s[k]=copy(v)end
		h=m.H.load(1,{},adapterFor(db,c));h.restricted=false;assert(h.status=="Ready",tostring(h.status))
		return h,db,c
	end
	-- SessionProfile requires PlayerProgress, whose save loop never yields offline (ProgressKey.spec): loaded with spawn off.
	local function sessionOf(t)
		local spawn=task.spawn
		task.spawn=function()end
		local ok,session=pcall(t.require,t.server.SessionProfile)
		task.spawn=spawn
		assert(ok,tostring(session));return session
	end
	local serial=0
	local function ask(m,h,over)
		local rack=m.H.public(h).rack
		local v=rack.pal or m.P.view(h.state.inventoryMask,rack.mode)
		serial+=1
		local r={requestId="pal-"..serial,petId="pip",day=rack.day,price=v.price,mode=v.mode,poolKey=v.poolKey}
		for k,x in pairs(over or {})do r[k]=x end
		return r,v
	end
	-- Refused with nothing charged, granted or written.
	local function refused(m,h,db,request,why)
		local before,held=copy(db.player_1),copy(h.state)
		local ok,reason=m.H.rackEgg(h,"pal",request)
		assert(not ok and reason==why,"wanted "..why..", got "..tostring(ok).." "..tostring(reason))
		assert(h.state.nectar==held.nectar and h.state.inventoryMask==held.inventoryMask and same(db.player_1.hatching.rack,before.hatching and before.hatching.rack))
	end

	local ok,problem=pcall(function()
	test("the snapshot: rack.pal is the save's own view after the Welcome round; the price is 0 for the first",function()
		local h=save(on)
		local pal=on.H.public(h).rack.pal
		assert(pal and pal.egg=="pal"and pal.price==0 and pal.mode=="random"and #pal.items==6 and pal.total==100 and pal.owned==0 and not pal.rest and not pal.all)
		assert(same(pal,on.P.view(h.state.inventoryMask,"random",ALL)))
		h.restricted=nil;assert(on.H.public(h).rack.pal.mode=="fixed","an unresolved policy is restricted")
	end)
	test("not offered: flag off, switch off, no art, before the Welcome round: no key, NotReady, nothing charged",function()
		local function closed(m,h,db,name)
			assert(on.P.price(0)==0)
			local pub=m.H.public(h).rack
			assert(pub==nil or pub.pal==nil,name)
			local r={requestId="closed-"..name,petId="pip",day=m.Rack.today(1795410000+3600),price=0,mode="random",poolKey=m.P.view(1,"random").poolKey}
			refused(m,h,db,r,"NotReady")
		end
		local flagOff=tree(false,ALL)
		local h,db=save(flagOff);closed(flagOff,h,db,"flag")
		assert(#flagOff.t.require(flagOff.t.shared.PetCatalog).active==2)
		local noArt=tree(true,{});h,db=save(noArt);closed(noArt,h,db,"art")
		local early=tree(true,ALL);h,db=save(early,nil,false);closed(early,h,db,"welcome")
		local shut=tree(true,ALL);h,db=save(shut)
		assert(shut.Rack.inject({flags={DailyRack=true},studio=true,pals=false}));closed(shut,h,db,"switch")
	end)
	test("six eggs, six pals: 0, 40, 70, 110, 160, 220 Stars, never one twice; then RackDone; no lastHatch, no other field",function()
		local h,db,c=save(on)
		local stars,mask,base=1000,h.state.inventoryMask,copy(h.state)
		local rolls={.99,.5,.2,.7,0,.4}
		for i=1,6 do
			c.unit=rolls[i]
			local r,v=ask(on,h)
			assert(v.price==PRICES[i]and #v.items==7-i)
			local okB,why,record=on.H.rackEgg(h,"pal",r)
			assert(okB and why=="Saved",tostring(why))
			stars-=PRICES[i]
			assert(h.state.nectar==stars and db.player_1.hatching.nectar==stars)
			assert(record.egg=="pal"and record.id==r.requestId and record.pet=="pip"and record.rarity==on.P.tier(record.item)and record.free==nil and record.kind==nil)
			assert(not on.Eggs.isOwned(mask,record.item)and h.state.inventoryMask==bit32.bor(mask,on.Eggs.bit(record.item)),"one new pal")
			mask=h.state.inventoryMask
			assert(h.state.lastHatch==nil and #db.player_1.hatching.rack.ops==i and db.player_1.hatching.rack.last.item==record.item)
		end
		for key in pairs(h.state)do assert(base[key]~=nil or key=="rack"or key=="grow","a new save field: "..key)end
		local pal=on.H.public(h).rack.pal
		assert(pal.all and pal.rest and pal.price==220 and #pal.items==0)
		refused(on,h,db,(ask(on,h)),"RackDone")
		refused(on,h,db,(ask(on,h,{price=160})),"PriceChanged")
	end)
	test("the free price works once: a second request built before the first is PriceChanged, on this server or another",function()
		local h,db=save(on)
		local first,second=ask(on,h),ask(on,h)
		assert(on.H.rackEgg(h,"pal",first))
		refused(on,h,db,second,"PriceChanged")
		-- the check inside the write, on the save being written: the pal came after the quote
		local state=copy(h.state)
		local okA,whyA=on.State.apply(state,{op="late",egg="pal",petId="pip",day=second.day,price=0,mode="random",poolKey=second.poolKey,unit=0})
		assert(not okA and whyA=="PriceChanged"and same(state,h.state))
		assert(on.State.price("pal",state)==40 and on.State.price("outfit",state)==25 and on.State.price("nope",state)==nil)
		-- the right price over the old pool is PoolChanged
		okA,whyA=on.State.apply(state,{op="late2",egg="pal",petId="pip",day=second.day,price=40,mode="random",poolKey=second.poolKey,unit=0})
		assert(not okA and whyA=="PoolChanged")
		local state2=copy(h.state)
		assert(select(2,on.State.Eggs.pal.grant(state2,{},h.state.rack.last.item))=="AlreadyOwned"and select(2,on.State.Eggs.pal.grant(state2,{},"blip"))=="InvalidRack")
	end)
	test("a replay answers the saved pal with no write; a store error before or after the write grants and charges once",function()
		local h,db,c=save(on,{inventoryMask=on.Eggs.mask({"pip","puddle"})})
		local r=ask(on,h)
		local okB,_,record=on.H.rackEgg(h,"pal",r);assert(okB and h.state.nectar==960)
		local writes=c.writes
		local okR,whyR,again=on.H.rackEgg(h,"pal",r)
		assert(okR and whyR=="AlreadySaved"and again.item==record.item and c.writes==writes and h.state.nectar==960)
		for i,when in ipairs({"before","after"})do
			c.unit=.6;r=ask(on,h);c.failNext=when
			local price,stars=r.price,h.state.nectar
			local okF,whyF=on.H.rackEgg(h,"pal",r);assert(not okF and whyF=="Retrying")
			c.unit=0
			local okT,_,saved=on.H.rackEgg(h,"pal",r)
			assert(okT and saved.id==r.requestId and h.state.nectar==stars-price and db.player_1.hatching.nectar==stars-price,when)
			assert(on.P.owned(db.player_1.hatching.inventoryMask)==2+i,"one pal, "..when)
		end
	end)
	test("NeedStars, an unseen policy, pool or day, a banked egg and an open reveal: refused, no charge",function()
		local h,db=save(on,{inventoryMask=on.Eggs.mask({"pip","wick"}),nectar=39})
		refused(on,h,db,(ask(on,h)),"NeedStars")
		refused(on,h,db,(ask(on,h,{mode="fixed"})),"PolicyChanged")
		refused(on,h,db,(ask(on,h,{poolKey="pal.00.3f.random"})),"PoolChanged")
		local r=ask(on,h);refused(on,h,db,(ask(on,h,{day=r.day-1})),"DayChanged")
		for _,bank in ipairs({false,"days","friend"})do refused(on,h,db,(ask(on,h,{free=true,price=0,bank=bank or nil})),"InvalidRack")end
		h,db=save(on,{rack={v=1,ops="junk"}})
		assert(on.H.public(h).rack.pal.rest);refused(on,h,db,(ask(on,h)),"RackBroken")
	end)
	test("restricted: the pals common to legendary, one each, no random number drawn",function()
		local h,_,c=save(on);h.restricted=true
		for i=1,6 do
			local r,v=ask(on,h);assert(r.mode=="fixed"and v.next==ALL[i])
			local okB,_,record=on.H.rackEgg(h,"pal",r)
			assert(okB and record.item==ALL[i])
		end
		assert(c.rolls==0 and h.state.nectar==400)
	end)
	test("only the pals with art are dealt; a later one opens the egg again",function()
		local m=tree(true,{"puddle"})
		local h,db=save(m)
		assert(m.H.rackEgg(h,"pal",(ask(m,h)))and h.state.rack.last.item=="puddle")
		local pal=m.H.public(h).rack.pal
		assert(pal.rest and not pal.all and pal.price==40);refused(m,h,db,(ask(m,h)),"RackDone")
		assert(m.P.inject({on=true,ready={"puddle","orbit"}}))
		assert(m.H.rackEgg(h,"pal",(ask(m,h)))and h.state.rack.last.item=="orbit"and h.state.nectar==960)
	end)
	test("a pal takes the Bear's things: its Outfit Egg view, a hat, a colour and a name, all saved",function()
		local h,db=save(on,{inventoryMask=on.Eggs.mask({"pip","orbit"}),petWearables={orbit={owned={"beanie"},equipped={}}},
			rack={v=1,paint={owned={midnight=true}}}})
		local rack=on.H.public(h).rack
		assert(rack.pets.orbit and #rack.pets.orbit.items==8)
		assert(on.H.rackEgg(h,"outfit",{requestId="fit-1",petId="orbit",day=rack.day,price=rack.price,mode=rack.mode,poolKey=rack.pets.orbit.poolKey}))
		assert(on.H.equipWearable(h,"hat-1","orbit","Hat","beanie"))
		local okN,whyN=on.H.setPetName(h,"orbit",{h.state.names.owned[1]});assert(okN,tostring(whyN))
		assert(db.player_1.hatching.petWearables.orbit.equipped.Hat=="beanie"and #db.player_1.hatching.petWearables.orbit.owned==2)
		assert(sessionOf(on.t).usable(h.state.inventoryMask,"orbit"))
	end)
	test("/unlockall grants every ready pal and its closet, and says so; with the flag off, nothing about pals",function()
		local h=save(on)
		local U=on.t.require(on.t.server.TestUnlock)
		assert(on.H.betaUnlockAll(h,{studio=true,place=107705084891479}))
		assert(on.P.owned(h.state.inventoryMask)==6 and h.state.petWearables.eclipse_orbit)
		assert(same(U.coverage(h.state).pals,{6,6})and string.find(U.describe(h.state),"pals 6/6",1,true))
		local off=tree(false,ALL)
		h=save(off);U=off.t.require(off.t.server.TestUnlock)
		assert(off.H.betaUnlockAll(h,{studio=true,place=107705084891479}))
		assert(off.P.owned(h.state.inventoryMask)==0 and U.coverage(h.state).pals==nil and not string.find(U.describe(h.state),"pals",1,true))
	end)
	end)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
