-- Beta (60) note 11 (Spencer: "how come when i join back after a new beta update before doing /freshsave my bear says
-- a new egg for you! a free egg is available"). The save from the last pass: owed the gift chain, the Outfit gift given
-- and seen at the tuck, under two rounds after it. On a later server day (the day after an update) the Paint gift
-- falls due (GiftEggs.due: two rounds after the Outfit record, or a later day), so the server's snapshot says
-- `ready = "paint"` and the pet asks "A gift for you! / Free egg at the machine!" on every join (an exempt step). But
-- with the colour system on, the new Paint Egg tile ("paint") replaces the old one ("look") on Hatch eggs, and the
-- Paint gift's tile was still "look": GiftShop.mode was nil, so the machine opened the normal shop with no free egg and
-- the gift could never be given. Fixed in GiftShop (the Paint gift lives on whichever Paint Egg tile the list has).
-- Also: a save whose chain is done says nothing on a later day; a ready Bonus Egg is the nest's own bubble.
-- Offline: scripts/run_dash_server_specs.py (the client half needs the offline trees). Studio: the server half only,
-- require(ServerScriptService.Server.ZZSpecs.GiftRejoin)(Server).
return function(server,offline)
	local H=require(server.HatchProgress)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Rack=require(Shared.DailyRack)
	local Gifts=require(Shared.GiftEggs)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local fixtures=0
	local function adapterFor(db,c)
		return {now=function()return c.now end,guid=function()c.serial+=1;return c.prefix..c.serial end,random=function()return .5 end,
			wait=function()end,update=function(key,transform)
				local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)
			end}
	end
	local function fresh()
		fixtures+=1
		local db,c={},{now=1795410000+3600,serial=0,prefix="gr"..fixtures.."op"}
		local h=H.load(1,{},adapterFor(db,c));assert(h.status=="Ready","fixture "..tostring(h.status))
		assert(H.grantStarter(h,false,true))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		h.restricted=false
		return h,db,c
	end
	local function rejoin(h,db,c,changes,later)
		H.release(h)
		c.now+=later or 200
		local saved=db.player_1.hatching
		saved.lease.expiresAt=0
		for k,v in pairs(changes or {})do saved[k]=copy(v)end
		local again=H.load(1,{},adapterFor(db,c));assert(again.status=="Ready","rejoin "..tostring(again.status))
		again.restricted=false
		return again
	end
	-- Last pass's save: the tuck, the Outfit gift given and its card closed (seen), no round after it.
	local function lastPass()
		local h,db,c=fresh()
		h=rejoin(h,db,c,{nest={at=c.now,n=0,tucked=true,pet="pip"}})
		local ok,why=H.giftEgg(h,"outfit",{nest=true,petId="pip"});assert(ok and why=="Saved",tostring(why))
		local seen=H.giftSeen(h,"outfit");assert(seen)
		return h,db,c
	end
	-- The owner snapshot the client reads (init.server adds `gifts` while Onboard "gifts" is on).
	local function snapshot(h)
		local s=H.public(h);s.gifts=H.giftsPublic(h,{nest=true,petId="pip"});return s
	end

	local okAll,problem=pcall(function()
	Rack.inject({flags={DailyRack=true},studio=true})
	test("the repro: the same day nothing is ready; the day after an update the Paint gift is not (retired, beta 61 row 2)",function()
		local h,db,c=lastPass()
		local same=snapshot(h)
		assert(same.gifts.owed and same.gifts.granted.outfit and same.gifts.ready==nil and same.gifts.unseen==nil,"the pass ends quiet")
		h=rejoin(h,db,c,nil,86400)
		local next=snapshot(h)
		assert(next.gifts.ready~="paint"and next.gifts.unseen==nil and not next.gifts.granted.paint,"a later day: no Paint gift")
		assert(select(2,Gifts.due(h.state,"paint",tostring(Rack.today(c.now)),{nest=true,rack=true,petId="pip"}))=="Retired")
		-- the Toy gift now counts from the Outfit record (a later day)
		assert(next.gifts.ready=="toy","the Toy gift follows the Outfit gift: "..tostring(next.gifts.ready))
		local ok,why=H.giftEgg(h,"paint",{nest=true});assert(not ok and why=="Retired","asked anyway: refused, nothing written")
		assert(db.player_1.hatching.gifts.paint==nil)
	end)

	test("a save whose chain is all given and seen says nothing on a later day (no gift is owed again)",function()
		local h,db,c=lastPass()
		h=rejoin(h,db,c,{stats=(function()local s=copy(db.player_1.hatching.stats);s.rounds=(s.rounds or 0)+2;return s end)()})
		assert(H.giftEgg(h,"toy",{nest=true}));assert(H.giftSeen(h,"toy"))
		h=rejoin(h,db,c,nil,86400)
		local s=snapshot(h)
		assert(s.gifts.ready==nil or s.gifts.ready=="snack","only the Snack (after a race) is left: "..tostring(s.gifts.ready))
		assert(s.gifts.unseen==nil,"every card seen: nothing replays")
	end)

	test("an older save given the Paint gift (before beta 61) keeps it; its unseen card replays once, then latches",function()
		local h,db,c=lastPass()
		h=rejoin(h,db,c,{gifts=(function()local g=copy(db.player_1.hatching.gifts);g.paint={op="old-paint",item="tide",day="20000"};return g end)()})
		local s=snapshot(h)
		assert(s.gifts.granted.paint and s.gifts.unseen and s.gifts.unseen.kind=="paint"and s.gifts.unseen.item=="tide","the unseen Paint card replays")
		local ok,why,r=H.giftEgg(h,"paint",{nest=true});assert(ok and why=="AlreadyGranted"and r.item=="tide","the record stays readable")
		assert(H.giftSeen(h,"paint"))
		local after=snapshot(h)
		assert(after.gifts.unseen==nil and db.player_1.hatching.gifts.paint.seen==true,"seen: once")
	end)

	if offline and offline.new and offline.new.client then
		local client=offline.new.client
		local GiftShop=offline.new.require(client.GiftShop)
		local RackShop=offline.new.require(client.RackShop)
		local Chain=offline.new.require(client.GiftChain)
		test("the client half: on the day after an update the pet never asks for a Paint gift and the shop never offers one",function()
			local h,db,c=lastPass()
			h=rejoin(h,db,c,nil,86400)
			local s=snapshot(h)
			local f=Chain.facts(s,{returned=true,teach=true})
			assert(Chain.next(f)~="paint"and Chain.parked(f,nil)~="paint","no Paint bubble, ribbon or row")
			s.rack=s.rack or {pets={}};s.rack.paint=s.rack.paint or {items={},price=25}
			s.pendingHueResult=nil
			local order=RackShop.order({"toy","look","stat"},s)
			assert(table.find(order,"paint")and not table.find(order,"look"),"the colour system's list: "..table.concat(order,","))
			assert(GiftShop.mode("paint",s,order)==nil and GiftShop.mode("paint",s,{"toy","look","stat"})==nil,"no free Paint egg")
			-- the Paint gift's tile is still known (an older save's unseen card)
			assert(GiftShop.tileFor("paint",order)=="paint"and GiftShop.tileFor("paint",{"toy","look","stat"})=="look")
		end)
	end
	end)
	Rack.inject(nil)
	assert(okAll,problem)
	return{passed=#cases,cases=cases}
end
