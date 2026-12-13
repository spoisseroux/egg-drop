-- Retention slice 6 across versions (SLICE6-PLAN architect review 5): the live build (v1211, ed2c349d) loads a save this
-- build wrote with every slice 6 field: Ready; it saves over it and keeps `days`, `rack.last.src` and the nest's stored
-- pal (`nest.gift = "pet:blip"`) as they were; a stored pal claimed on live pays the hat row's 10 Stars (never an
-- error, never a pet); this build loads the save back. Offline only (scripts/run_dash_server_specs.py).
return function(_,offline)
	local new,live=offline.new,offline.live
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
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "r6x"..c.serial end,random=function()return .37 end,wait=function()end,
			update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		local h=H.load(1,{},adapter);h.restricted=false
		return h,H
	end
	local function later(db,c,seconds)c.now+=seconds or 200;db.player_1.hatching.lease.expiresAt=0 end
	-- A save written by this build: the starter, a days record with banked eggs, a committed days-bank pull's `last`,
	-- and the first nest egg holding the pal.
	local function slice6Save()
		local db,c={},{now=1795410000+3600,serial=0}
		local h,H=open(new,db,c)
		assert(h.status=="Ready")
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		H.release(h);later(db,c)
		local s=db.player_1.hatching
		s.days={v=1,n=4,day="20780",paid=1,eggs={toy=1,paint=0},later="keep"}
		s.rack={v=1,ops={"r6x-op"},last={op="r6x-op",egg="toy",pet="pip",item="ball",rarity="common",day="20780",free=true,src="days"}}
		s.nest={at=c.now-40000,n=0,gift="pet:blip",tucked=true,pet="pip"}
		-- this build saves once more (its Build stamp on the record)
		h,H=open(new,db,c)
		assert(h.status=="Ready","this build loads its own save: "..tostring(h.status))
		assert(H.grantPurchase(h,"fund-new",5,false))
		H.release(h);later(db,c)
		return db,c
	end

	test("the live build loads a slice 6 save (Ready), saves over it and keeps days, rack.last.src and the stored pal",function()
		local db,c=slice6Save()
		local before=copy(db.player_1.hatching)
		local o,OH=open(live,db,c)
		assert(o.status=="Ready","live loads it: "..tostring(o.status))
		assert(OH.grantPurchase(o,"fund-live",3,false),"live saves over it")
		local after=db.player_1.hatching
		assert(same(after.days,before.days),"live keeps days")
		assert(type(after.rack)=="table"and type(after.rack.last)=="table"and after.rack.last.src=="days","live keeps rack.last.src")
		assert(type(after.nest)=="table"and after.nest.gift=="pet:blip","live keeps the stored pal")
		OH.release(o);later(db,c)
		local back,BH=open(new,db,c)
		assert(back.status=="Ready","this build loads it back")
		assert(back.state.days.n==4 and back.state.days.eggs.toy==1 and back.state.days.later=="keep")
		BH.release(back)
	end)

	test("a stored pal claimed on the live build pays the hat row's 10 Stars, never a pet, never an error",function()
		local db,c=slice6Save()
		local o,OH=open(live,db,c)
		assert(o.status=="Ready")
		local Nest=live.require(live.shared.Nest)
		later(db,c,Nest.Seconds+10)
		OH.release(o)
		o,OH=open(live,db,c)
		local Eggs=live.require(live.shared.EggCatalog)
		local nectar=o.state.nectar
		local ok,why=OH.nestClaim(o,"r6x-claim","pip")
		assert(ok,"live claims it: "..tostring(why))
		assert(o.state.nectar==nectar+10,"10 Stars (got "..tostring(o.state.nectar-nectar)..")")
		assert(not Eggs.isOwned(o.state.inventoryMask,"blip"),"live never gives the pet")
		OH.release(o)
	end)

	return {passed=#cases,cases=cases}
end
