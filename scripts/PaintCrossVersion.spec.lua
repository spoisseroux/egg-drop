-- The colour system across versions (COLOUR-SYSTEM-PLAN.md "Existing saves"): a save with Paint Eggs opened (rack.paint
-- owned and mats, rack.last with its kind, an egg charm in charmUnlocks), picks worn (rack.paint.worn) and old pots and
-- doses loads on the live build and on the base commit with its Stars, pots and doses intact; they save over it and
-- keep rack.paint as it was; this build loads it back, replays the saved request with no charge and still wears the
-- picks. Offline only (scripts/run_dash_server_specs.py), where `offline` holds the new tree, the base and the live build.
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
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "px"..c.serial end,random=function()return .37 end,wait=function()end,
			update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		local h=H.load(1,{},adapter);h.restricted=false
		return h,H
	end
	local function later(db,c)c.now+=200;db.player_1.hatching.lease.expiresAt=0 end
	local Rack=new.require(new.shared.DailyRack)
	assert(Rack.inject({flags={DailyRack=true},studio=true}),"inject needs the offline mocks")

	local ok,problem=pcall(function()
	for _,pair in ipairs({{"live",live},{"base",base}})do
		local label,old=pair[1],pair[2]
		test("Paint Eggs opened and picks worn load on the "..label.." build, which saves over them and keeps rack.paint",function()
			local db,c={},{now=1795410000+3600,serial=0}
			local h,H=open(new,db,c)
			assert(H.grantStarter(h,false,true)and H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
			H.release(h);later(db,c)
			local s=db.player_1.hatching
			s.nectar=600;s.hueInventory={rose=2,tide=0,citrus=0,iris=0,reset=0};s.finishInventory={gloss=1,matte=0,jelly=0}
			h,H=open(new,db,c)
			local bought={}
			for i=1,4 do
				local rack=H.public(h).rack
				local okB,why,r=H.rackEgg(h,"paint",{requestId="pcv-"..i,petId="pip",day=rack.day,price=rack.paint.price,mode=rack.paint.mode,poolKey=rack.paint.poolKey})
				assert(okB and why=="Saved",tostring(why));table.insert(bought,r)
			end
			assert(H.paintWear(h,"pcv-w1","pip","main","rose")and H.paintWear(h,"pcv-w2","pip","mat","gloss"))
			H.release(h);later(db,c)
			local saved=copy(db.player_1.hatching)
			assert(saved.rack.paint and saved.rack.paint.worn.pip.main=="rose"and saved.rack.last.kind~=nil)
			local o,OH=open(old,db,c)
			assert(o.status=="Ready",label.." loads it: "..tostring(o.status))
			assert(o.state.nectar==saved.nectar and same(o.state.hueInventory,saved.hueInventory)and same(o.state.finishInventory,saved.finishInventory),
				label.." keeps the Stars, pots and jars")
			assert(same(o.state.charmUnlocks,saved.charmUnlocks),label.." keeps the charms")
			assert(OH.grantPurchase(o,"fund-paint",3,false),label.." saves over it")
			assert(same(db.player_1.hatching.rack,saved.rack),label.." keeps rack.paint and rack.last")
			OH.release(o);later(db,c)
			local back,BH=open(new,db,c)
			assert(back.status=="Ready"and back.state.nectar==saved.nectar+3)
			local stars=back.state.nectar
			local rack=BH.public(back).rack
			local again,whyAgain,r=BH.rackEgg(back,"paint",{requestId="pcv-4",petId="pip",day=rack.day,price=rack.paint.price,mode=rack.paint.mode,poolKey=rack.paint.poolKey})
			assert(again and whyAgain=="AlreadySaved"and r.item==bought[4].item and back.state.nectar==stars,"a replay after the round trip")
			assert(rack.paint.worn.pip.main=="rose"and rack.paint.worn.pip.mat=="gloss","still wearing the picks")
		end)
	end
	end)
	Rack.inject(nil)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
