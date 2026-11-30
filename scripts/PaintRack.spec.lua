-- The Paint Egg's daily deal and ownership rules (PaintRack; COLOUR-SYSTEM-PLAN.md, architect review 2 and 4). The
-- per-tier appearance rate (each colour or finish on exactly 1 day in Every[tier]: common 1/6, rare 1/10, epic 1/20,
-- sparkle 1/30, falling as the tier rises, whatever the pool size), no repeat in a day, at most one sparkle and one epic
-- finish a day, the held ids never dealt; the exact integer odds (owned rows 0, the sparkle a flat 1%, resting when all
-- are owned, never a 100% sparkle), the fixed path, the charms as epic rows; the derived ownership table; the tolerant
-- rack.paint read; paintWear's pure rules. Offline: scripts/run_dash_server_specs.py.
return function()
	local Shared=game:GetService("ReplicatedStorage").Shared
	local P=require(Shared.PaintRack)
	local C=require(Shared.ColourCatalog)
	local Rack=require(Shared.DailyRack)
	local Look=require(Shared.LookEggCatalog)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local DAY0=20400 -- a multiple of 60 (6, 10, 20, 30 all divide it)
	local SPAN=600 -- ten full 60-day windows
	local TIERS={"common","rare","epic","sparkle"}

	test("each colour and finish is dealt on exactly 1 day in Every[tier]; the rate falls as the tier rises",function()
		assert(P.Every.common<P.Every.rare and P.Every.rare<P.Every.epic and P.Every.epic<P.Every.sparkle)
		local seen={colour={},mat={}}
		for day=DAY0,DAY0+SPAN-1 do
			for _,group in ipairs({"colour","mat"})do
				for _,tier in ipairs(TIERS)do
					for _,id in ipairs(P.dealt(group,tier,day))do seen[group][id]=(seen[group][id]or 0)+1 end
				end
			end
		end
		local rates={}
		for _,group in ipairs({"colour","mat"})do
			for _,tier in ipairs(TIERS)do
				for _,id in ipairs(P.pool(group,tier))do
					local n=seen[group][id]or 0
					assert(n==SPAN/P.Every[tier],group.." "..id.." dealt "..n.." times in "..SPAN.." days")
					rates[tier]=n/SPAN
				end
			end
		end
		assert(rates.common>rates.rare and rates.rare>rates.epic and rates.epic>rates.sparkle,"the per-tier rate falls")
		assert(math.abs(rates.common-1/6)<1e-9 and math.abs(rates.rare-1/10)<1e-9 and math.abs(rates.epic-1/20)<1e-9
			and math.abs(rates.sparkle-1/30)<1e-9)
		-- with today's Hold (4 rare and 2 epic colours dealable) a rare is still rarer than a common, day by day
		local rareDays,commonDays=0,0
		local anyRare,anyCommon=P.pool("colour","rare")[1],P.pool("colour","common")[1]
		for day=DAY0,DAY0+SPAN-1 do
			local d=P.deal(day)
			if table.find(d.colours,anyRare)then rareDays+=1 end
			if table.find(d.colours,anyCommon)then commonDays+=1 end
		end
		assert(rareDays<commonDays,"a rare colour shows on fewer days than a common one")
	end)
	test("no id twice in a day; at most one sparkle and one epic finish a day; a tier deals floor..ceil of n / Every",function()
		for _,tier in ipairs({"epic","sparkle"})do
			assert(#P.pool("colour",tier)<=P.Every[tier]and #P.pool("mat",tier)<=P.Every[tier],tier.." pool over its period")
		end
		local sparkleDays,epicDays=0,0
		for day=DAY0,DAY0+SPAN-1 do
			local d=P.deal(day)
			local ids={}
			for _,id in ipairs(d.colours)do assert(not ids[id],"repeat "..id);ids[id]=true end
			for _,id in ipairs(d.mats)do assert(not ids[id],"repeat "..id);ids[id]=true end
			-- beta 61: one sparkle slot, shared by the sparkle colours and the sparkle finishes (Pearl)
			if d.sparkle then
				assert(not ids[d.sparkle]);sparkleDays+=1
				assert(#P.dealt("colour","sparkle",day)+#P.dealt("mat","sparkle",day)==1,"one sparkle a day")
				assert(d.sparkleKind==(if C.mat(d.sparkle)then "mat"else "colour"))
			else
				assert(#P.dealt("colour","sparkle",day)+#P.dealt("mat","sparkle",day)==0)
			end
			local epics=0;for _,id in ipairs(d.mats)do if C.mat(id).tier=="epic"then epics+=1 end end
			assert(epics<=1)
			for _,tier in ipairs({"common","rare","epic"})do
				local n,e=#P.pool("colour",tier),P.Every[tier]
				local k=#P.dealt("colour",tier,day)
				assert(k>=math.floor(n/e)and k<=math.ceil(n/e),tier.." "..k)
			end
			for _,id in ipairs(d.colours)do if C.colour(id).tier=="epic"then epicDays+=1;break end end
			assert(#d.colours>=5,"at least five colours every day")
		end
		-- each sparkle id is on 1 day in 30, so the slot fills #slotPool days in 30 (beta 61: 4 colours and Pearl, 1 in 6)
		assert(sparkleDays==#P.slotPool()*SPAN/P.Every.sparkle,"the slot: one id a day at most, each 1 in 30")
		assert(sparkleDays>0 and sparkleDays<=SPAN/6,"a sparkle is a rare day")
		assert(epicDays>0 and epicDays<SPAN/4,"an epic colour is a rare day")
	end)
	test("held ids (the 13 face colours, Treasure Gold, Glassy) are never dealt; the deal is the same every call",function()
		for day=DAY0,DAY0+SPAN-1 do
			local d=P.deal(day)
			for _,id in ipairs(d.colours)do assert(C.Hold[id]~=true,id)end
			for _,id in ipairs(d.mats)do assert(C.Hold[id]~=true,id)end
			assert(d.sparkle==nil or C.Hold[d.sparkle]~=true)
		end
		local a,b=P.deal(DAY0+17),P.deal(DAY0+17)
		assert(table.concat(a.colours,",")==table.concat(b.colours,",")and table.concat(a.mats,",")==table.concat(b.mats,","))
		assert(#P.deal(0.5).colours==0,"a fractional day deals nothing")
	end)
	local function sparkleDay()
		for day=DAY0,DAY0+SPAN do if P.deal(day).sparkle then return day end end
		error("no sparkle day")
	end
	test("odds: exact integer units; owned rows 0; the sparkle a flat 1%; every unit rolls its own row",function()
		local day=sparkleDay()
		local v=P.view(day,{colours={},mats={}},"random",{})
		local W=0;for _,row in ipairs(v.items)do assert(row.units>0 and row.units%1==0);W+=row.weight end
		assert(v.sparkle and v.sparkle.units==W and v.total==P.SparkleShare*W,"the sparkle is units W of 100 W")
		assert(math.abs(v.sparkle.percent-1)<1e-9)
		for _,row in ipairs(v.items)do assert(row.units==(P.SparkleShare-1)*row.weight)end
		-- every unit of the total lands on its own row (DailyRack.roll on the integers)
		local got={}
		for i=0,v.total-1 do local id=Rack.roll(v,(i+.5)/v.total);got[id]=(got[id]or 0)+1 end
		for _,row in ipairs(v.items)do assert(got[row.id]==row.units,row.id)end
		assert(got[v.sparkle.id]==v.sparkle.units)
		-- owning a row takes it out and moves the pool key
		local first=v.items[1]
		local owned={colours={},mats={}}
		if first.kind=="colour"then owned.colours[first.id]=true else owned.mats[first.id]=true end
		local w=P.view(day,owned,"random",{})
		assert(w.items[1].owned and w.items[1].units==0 and w.poolKey~=v.poolKey)
	end)
	test("all owned: the egg rests (no 100% sparkle); restricted players get the first unowned pick, commons first, never the sparkle",function()
		local day=sparkleDay()
		local all={colours={},mats={}}
		for _,row in ipairs(C.Rows)do all.colours[row.id]=true end
		local v=P.view(day,{colours=table.clone(all.colours),mats={}},"random",{})
		for _,row in ipairs(v.items)do if row.kind=="colour"then assert(row.units==0)end end
		local allMats={};for _,row in ipairs(C.Mats)do allMats[row.id]=true end
		local everything=P.view(day,{colours=all.colours,mats=allMats},"random",{})
		assert(everything.rest and everything.total==0 and everything.sparkle.units==0)
		local f=P.view(day,{colours={},mats={}},"fixed",{})
		assert(f.total==1 and f.next==f.items[1].id and f.items[1].tier=="common"and f.sparkle.units==0)
		local n=0;for _,row in ipairs(f.items)do n+=row.units end
		assert(n==1)
		assert(Rack.roll(f,.9)==f.next)
	end)
	test("the missing egg charms are epic rows every day; an owned charm is not on the egg",function()
		for day=DAY0,DAY0+30 do
			local v=P.view(day,{},"random",{"dot","pebble"})
			local charms={}
			for _,row in ipairs(v.items)do if row.kind=="charm"then charms[row.id]=row end end
			assert(charms.charm_dot and charms.charm_pebble and not charms.charm_ring)
			assert(charms.charm_dot.tier=="epic"and charms.charm_dot.weight==P.Weights.epic and charms.charm_dot.rarity=="epic")
		end
		assert(P.tierOf(DAY0,"charm_ring",Look.EggShapes)=="epic")
	end)
	test("derived ownership: pots, doses, ranks and lookFound bits own their colour; the shine table owns Glossy, Matte, Jelly only",function()
		local function owns(state)return P.derived(state)end
		assert(owns({hueInventory={rose=1,tide=0,citrus=0,iris=0,reset=3}}).colours.rose)
		assert(next(owns({hueInventory={rose=0,tide=0,citrus=0,iris=0,reset=3}}).colours)==nil,"a Reset jar owns nothing")
		assert(owns({petHues={pip={main={rose=0,tide=2,citrus=0,iris=0},secondary={rose=0,tide=0,citrus=0,iris=0}}}}).colours.tide)
		assert(owns({petHues={pip={main={rose=0,tide=0,citrus=0,iris=0},secondary={rose=0,tide=0,citrus=0,iris=1}}}}).colours.iris)
		assert(owns({lookFound=Look.bit("citrus")}).colours.citrus)
		assert(owns({hues={pip={ranks={rose=0,tide=0,citrus=0,iris=2},body="iris"}}}).colours.iris)
		local gloss=owns({finishInventory={gloss=1,matte=0,jelly=0}}).mats
		assert(gloss.gloss and not gloss.satin and not gloss.glassy and not gloss.matte,"a gloss jar is Glossy only")
		gloss=owns({petFinish={pip={sheen=2,jelly=0}}}).mats;assert(gloss.gloss and not gloss.satin and not gloss.glassy)
		assert(owns({lookFound=Look.bit("gloss")}).mats.gloss)
		assert(owns({petFinish={pip={sheen=-1,jelly=0}}}).mats.matte)
		assert(owns({finishInventory={gloss=0,matte=2,jelly=0}}).mats.matte)
		assert(owns({petFinish={pip={sheen=0,jelly=1}}}).mats.jelly)
		local metal=owns({materialUnlocks={metal=true}})
		assert(next(metal.mats)==nil,"Metallic has no row: the save keeps it, nothing is derived")
		assert(owns({materialUnlocks={gloss=true}}).mats.gloss)
		assert(next(owns({lookFound="x",petFinish={pip="bad"},hueInventory="bad"}).colours)==nil,"malformed fields own nothing, never an error")
	end)
	test("the rack.paint read is tolerant: unknown ids kept, malformed fails closed, the bounds frozen",function()
		local r=P.read(nil);assert(not r.present and not r.broken)
		r=P.read({owned={rose=true,later_colour=true},mats={gloss=true},worn={pip={main="later_colour",mat="gloss"}},extra=1})
		assert(r.present and not r.broken and r.owned.later_colour and r.count==2 and r.matCount==1)
		for _,bad in ipairs({5,{owned=5},{owned={rose=1}},{owned={["Bad Id"]=true}},{mats={gloss="yes"}},{worn=3},{worn={pip=3}},
			{worn={pip={main=7}}},{worn={["bad pet!"]={main="rose"}}}})do
			assert(P.read(bad).broken,"broken")
		end
		local big={};for i=1,C.OwnedLimit+1 do big["c"..i]=true end
		assert(P.read({owned=big}).broken)
		local pets={};for i=1,C.WornLimit+1 do pets["p"..i]={main="rose"}end
		assert(P.read({worn=pets}).broken)
		-- a worn id this build does not know is not drawn
		local state={rack={paint={owned={rose=true},worn={pip={main="later_colour",secondary="rose",mat="later_finish"}}}}}
		local w=P.worn(state,"pip");assert(w.main==nil and w.secondary=="rose"and w.mat==nil)
	end)
	test("paintWear's pure rules: owned (stored or derived) only, original / standard / none, NoChange",function()
		local state={inventoryMask=1,hueInventory={rose=1,tide=0,citrus=0,iris=0,reset=0},finishInventory={gloss=1,matte=0,jelly=0},
			rack={paint={owned={clover=true},mats={jelly=true},worn={pip={main="clover"}}}}}
		assert(P.wearResult(state,{petId="pip",channel="main",id="rose"})=="rose","a held pot's colour is wearable")
		assert(P.wearResult(state,{petId="pip",channel="secondary",id="clover"})=="clover")
		local _,why=P.wearResult(state,{petId="pip",channel="main",id="clover"});assert(why=="NoChange")
		_,why=P.wearResult(state,{petId="pip",channel="main",id="lagoon"});assert(why=="NotOwned")
		_,why=P.wearResult(state,{petId="pip",channel="main",id="gloss"});assert(why=="InvalidPaint","a finish is not a colour")
		assert(P.wearResult(state,{petId="pip",channel="mat",id="gloss"})=="gloss","a gloss jar wears Glossy")
		_,why=P.wearResult(state,{petId="pip",channel="mat",id="satin"});assert(why=="NotOwned","a gloss jar is not Satin")
		assert(P.wearResult(state,{petId="pip",channel="mat",id="standard"})=="standard")
		assert(P.wearResult(state,{petId="pip",channel="main",id="none"})==false,"none removes the pick")
		_,why=P.wearResult(state,{petId="pip",channel="secondary",id="none"});assert(why=="NoChange")
		assert(P.wearResult(state,{petId="pip",channel="main",id="original"})=="original")
		_,why=P.wearResult(state,{petId="pip",channel="tail",id="rose"});assert(why=="InvalidPaint")
		_,why=P.wearResult({rack={paint=7}},{petId="pip",channel="main",id="rose"});assert(why=="RackBroken")
	end)
	test("beta 61 row 10: the new finishes on the deal (Glitter epic, Velvet rare, Pearl in the sparkle slot), owned in mats, worn on mat",function()
		local pearlDays,epicMats=0,{}
		local pearlDay
		for day=DAY0,DAY0+SPAN-1 do
			local d=P.deal(day)
			if d.sparkle=="pearl"then pearlDays+=1;pearlDay=pearlDay or day;assert(d.sparkleKind=="mat")end
			for _,id in ipairs(d.mats)do if id=="glitter"or id=="velvet"then epicMats[id]=(epicMats[id]or 0)+1 end end
		end
		assert(pearlDays==SPAN/P.Every.sparkle,"Pearl is on 1 day in 30: "..pearlDays)
		assert(epicMats.glitter==SPAN/P.Every.epic and epicMats.velvet==SPAN/P.Every.rare)
		assert(table.find(P.slotPool(),"pearl")and #P.slotPool()<=P.Every.sparkle)
		-- Pearl's day: the sparkle row is a finish, a flat 1%, owned by rack.paint.mats; the sparkle colours keep 1 in 30
		local v=P.view(pearlDay,{colours={},mats={}},"random",{})
		assert(v.sparkle.id=="pearl"and v.sparkle.kind=="mat"and v.sparkle.rarity=="legendary"and v.sparkle.hex==nil)
		assert(math.abs(v.sparkle.percent-1)<1e-9 and P.tierOf(pearlDay,"pearl",{})=="sparkle")
		local owned=P.view(pearlDay,{colours={},mats={pearl=true}},"random",{})
		assert(owned.sparkle.owned and owned.sparkle.units==0 and owned.poolKey~=v.poolKey)
		-- worn on the mat channel once owned; never as a colour
		local state={inventoryMask=1,rack={paint={mats={pearl=true,glitter=true}}}}
		assert(P.wearResult(state,{petId="pip",channel="mat",id="pearl"})=="pearl")
		assert(P.wearResult(state,{petId="pip",channel="mat",id="glitter"})=="glitter")
		local _,why=P.wearResult(state,{petId="pip",channel="mat",id="velvet"});assert(why=="NotOwned")
		_,why=P.wearResult(state,{petId="pip",channel="main",id="pearl"});assert(why=="InvalidPaint")
		assert(P.worn({rack={paint={mats={pearl=true},worn={pip={mat="pearl"}}}}},"pip").mat=="pearl")
	end)
	return {passed=#cases,cases=cases}
end
