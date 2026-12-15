-- The Paint Egg's daily deal, the colours a save owns and what each pet wears (COLOUR-SYSTEM-PLAN.md with the architect
-- review's changes; switch DailyRack "colours"). Pure and shared: the server deals, grants and validates (PaintRackState,
-- RackState, HatchProgress), the client draws only the snapshot (`public.rack.paint`) and never deals from its own clock.
--
-- The day is DailyRack.today (DailyContracts.dayOf: 05:00 UTC, the server's clock).
--   appearance  a colour or finish of tier t is dealt on exactly one day in every Every[t] days (common 6, rare 10, epic
--               20, sparkle 30): in cycle c = floor(day / Every[t]) the tier's dealable ids are sorted by
--               DailyRack.hash("<group>:<tier>:<c>", id) and the id at position i (0-based) is dealt on day k = i mod
--               Every[t] of the cycle. So a colour's chance to be on a day is 1 / Every[t] whatever the pool size (Hold
--               moves no rate), it falls as the tier rises, and no id repeats in a day. A tier never deals more than
--               ceil(n / Every[t]) a day: at most one sparkle and one epic finish (PaintRack.spec holds n <= Every).
--   sparkle     one slot a day at most, shared by the sparkle colours and the sparkle finishes (beta 61: Pearl): one
--               sorted pool, group "colour" (its salt kept, "colour:sparkle:<c>"), so each sparkle id still shows on
--               exactly 1 day in Every.sparkle and two never meet. Paint.dealt(group, "sparkle", day) answers that
--               group's share of the slot; Paint.deal's `sparkle` is the slot's id, `sparkleKind` "colour" | "mat".
--   charms      every egg charm the save is missing is an epic row, every day (the Paint Egg keeps the charms).
--   odds        exact integers (DailyRack.roll): weight common 18, rare 6, epic 2 over today's rows the save does not
--               own (W). The sparkle colour, unowned, is a flat 1%: units W of 100 W, each row 99 w. Owned rows have 0
--               units (no duplicates, ever); all owned = the egg rests (never a 100% sparkle).
--   fixed       restricted players (PaidRandomPolicy) never roll: `next` is the first unowned row, commons first, then
--               deal order (colours, finishes, charms). The sparkle colour is never on the fixed path.
--   glimmer     slice R1 (PLAN-G2-M1-R1 R1, switch rack_glimmer frozen by the caller): the Glimmer finish, unowned, is a
--               flat 0.2% (1 in 500) in every Paint Egg: total 500 x 100 x W, Glimmer 100 W, the sparkle 499 W, each row
--               499 x 99 x w (499 x 100 x w with no sparkle slot open). It takes its share first; the sparkle and the
--               rows keep their proportions (each shown figure x 0.998). Reachable only while W > 0 (the egg still rests
--               when every row is owned). Owned, or the switch off: no row and today's odds exactly. Fixed mode: 0
--               units and no row (restricted players never get it). The switch state and the row fold into poolKey.
--
-- Save (inside the tolerant `rack` field, never part of HatchProgress.valid; older builds keep it as unknown data):
--   rack.paint = {owned = {colourId = true}, mats = {finishId = true},
--                 worn = {[petId] = {main = colourId | "original", secondary = colourId | "original", mat = finishId | "standard"}}}
-- A missing worn key is the pet's old look (its paint doses and shine, exactly as before). Unknown ids (a later build's)
-- are kept, never drawn and never counted; a malformed rack.paint refuses only the paint actions and is never written
-- over (PaintRack.read).
-- Owned also counts what a save had before (PaintRack.derived): read at the time, never written, never re-granted.
local Shared=script.Parent
local Rack=require(Shared.DailyRack)
local Catalog=require(Shared.ColourCatalog)
local Look=require(Shared.LookEggCatalog)
local Paint={Version=1,Egg="paint",Price=Catalog.Price}
Paint.Every=table.freeze({common=6,rare=10,epic=20,sparkle=30}) -- [PLACEHOLDER] days between a colour's appearances
Paint.Weights=table.freeze({common=18,rare=6,epic=2}) -- [PLACEHOLDER] DailyRack's, without uncommon
Paint.SparkleShare=Rack.SparkleShare
Paint.GlimmerShare=500 -- slice R1: the Glimmer row is 1 / GlimmerShare (a flat 0.2%)
Paint.Channels=table.freeze({main=true,secondary=true,mat=true})
Paint.RowTiers=table.freeze({"common","rare","epic"}) -- the rows' order on a day (the sparkle has its own slot)
local rank={common=1,rare=2,epic=3}
local wholeDay=Rack.wholeDay

-- ── The deal ─────────────────────────────────────────────────────────────────────────────────────────────────────
local pools=nil
local function build()
	if pools then return pools end
	local out={colour={},mat={}}
	for _,tier in ipairs(Catalog.Tiers)do out.colour[tier]={};out.mat[tier]={}end
	for _,row in ipairs(Catalog.Rows)do if Catalog.dealable(row.id)then table.insert(out.colour[row.tier],row.id)end end
	for _,row in ipairs(Catalog.Mats)do if Catalog.dealable(row.id)then table.insert(out.mat[row.tier],row.id)end end
	for _,group in pairs(out)do for _,list in pairs(group)do table.sort(list)end end
	-- the one sparkle slot's pool: the sparkle colours and the sparkle finishes together
	local slot=table.clone(out.colour.sparkle)
	for _,id in ipairs(out.mat.sparkle)do table.insert(slot,id)end
	table.sort(slot)
	out.slot=slot
	pools=out
	return out
end
-- The ids dealable in a group ("colour" | "mat") and tier, sorted.
function Paint.pool(group,tier)local p=build();return p[group]and p[group][tier]or {}end
-- The sparkle slot's pool (both groups), sorted.
function Paint.slotPool()return build().slot end
-- The ids of one group and tier dealt on `day`, in their cycle order. The sparkle tier deals from the shared slot and
-- keeps this group's id, if the slot's is one.
function Paint.dealt(group,tier,day)
	if tier=="sparkle"and(group=="colour"or group=="mat")then
		local out={}
		for _,id in ipairs(Paint.dealt("slot","sparkle",day))do
			if(group=="colour"and Catalog.colour(id))or(group=="mat"and Catalog.mat(id))then table.insert(out,id)end
		end
		return out
	end
	local ids=if group=="slot"then build().slot else Paint.pool(group,tier)
	local every=Paint.Every[tier]
	if not wholeDay(day)or not every or #ids==0 then return {}end
	local cycle=day//every
	local k=day-cycle*every
	-- the slot keeps the sparkle colours' salt (adding a sparkle finish reorders the cycle, as any new id does)
	local salt=(if group=="slot"then "colour"else group)..":"..tier..":"..cycle
	local sorted=table.clone(ids)
	table.sort(sorted,function(a,b)
		local x,y=Rack.hash(salt,a),Rack.hash(salt,b)
		if x~=y then return x<y end
		return a<b
	end)
	local out={}
	for i,id in ipairs(sorted)do if(i-1)%every==k then table.insert(out,id)end end
	return out
end
-- Today's deal: {colours = {ids: common, rare, epic}, mats = {ids: common, rare, epic}, sparkle = a sparkle colour or
-- finish id or nil, sparkleKind = "colour" | "mat" | nil}.
function Paint.deal(day)
	local d={colours={},mats={},sparkle=nil}
	if not wholeDay(day)then return d end
	for _,tier in ipairs(Paint.RowTiers)do
		for _,id in ipairs(Paint.dealt("colour",tier,day))do table.insert(d.colours,id)end
		for _,id in ipairs(Paint.dealt("mat",tier,day))do table.insert(d.mats,id)end
	end
	d.sparkle=Paint.dealt("slot","sparkle",day)[1]
	d.sparkleKind=if d.sparkle==nil then nil elseif Catalog.mat(d.sparkle)then "mat"else "colour"
	return d
end

-- ── The save field (tolerant, fails closed) ──────────────────────────────────────────────────────────────────────
local function petText(id)return type(id)=="string"and #id>=1 and #id<=40 and string.match(id,"^[%w_]+$")~=nil end
local function set(value,limit)
	if value==nil then return {},0 end
	if type(value)~="table"then return nil end
	local out,count={},0
	for id,on in pairs(value)do
		if not Catalog.idText(id)or on~=true then return nil end
		count+=1;out[id]=true
	end
	if count>limit then return nil end
	return out,count
end
-- -> {present, broken, owned (set), mats (set), worn ({pet = {main, secondary, mat}}), count, matCount}
function Paint.read(field)
	if field==nil then return {present=false,broken=false,owned={},mats={},worn={},count=0,matCount=0}end
	local broken={present=true,broken=true,owned={},mats={},worn={},count=0,matCount=0}
	if type(field)~="table"then return broken end
	local owned,count=set(field.owned,Catalog.OwnedLimit)
	local mats,matCount=set(field.mats,Catalog.OwnedLimit)
	if not owned or not mats then return broken end
	local worn={}
	if field.worn~=nil then
		if type(field.worn)~="table"then return broken end
		local pets=0
		for pet,row in pairs(field.worn)do
			pets+=1
			if not petText(pet)or type(row)~="table"then return broken end
			for _,key in ipairs({"main","secondary","mat"})do
				if row[key]~=nil and not Catalog.idText(row[key])then return broken end
			end
			worn[pet]={main=row.main,secondary=row.secondary,mat=row.mat}
		end
		if pets>Catalog.WornLimit then return broken end
	end
	return {present=true,broken=false,owned=owned,mats=mats,worn=worn,count=count,matCount=matCount}
end
function Paint.field(state)
	local rack=type(state)=="table"and state.rack or nil
	return if type(rack)=="table"then rack.paint else nil
end

-- ── What a save owns from before (architect review 4) ────────────────────────────────────────────────────────────
-- Read at the time, never written, never re-granted:
--   colour (a row's `legacy` pot: Rose, Tide, Citrus, Iris)  that pot held (hueInventory), any dose of it on any pet
--                                                            (petHues), a v5 rank of it (hues), or its lookFound bit
--   Glossy   a gloss jar, sheen > 0 on any pet, the gloss lookFound bit, or materialUnlocks.gloss   (never Satin or Glassy)
--   Matte    a matte jar, sheen < 0 on any pet, the matte lookFound bit, or materialUnlocks.matte
--   Jelly    a jelly jar, a Jelly stage > 0 on any pet, the jelly lookFound bit, or materialUnlocks.jelly
--   Metallic (materialUnlocks.metal) has no row: the save keeps it, petMaterials keeps it selected, and PetMaterials
--   draws it Standard until its template is NativeVerified (as today).
local function count(t,key)return if type(t)=="table"and type(t[key])=="number"and t[key]==t[key]then t[key]else 0 end
local function anyPet(map,test)
	if type(map)~="table"then return false end
	for _,row in pairs(map)do if type(row)=="table"and test(row)then return true end end
	return false
end
local function found(state,id)
	local bit=Look.bit(id)
	local mask=state.lookFound
	return bit~=nil and type(mask)=="number"and mask==mask and mask%1==0 and mask>=0 and mask<=Look.FoundLimit and bit32.band(mask,bit)~=0
end
local function unlocked(state,id)return type(state.materialUnlocks)=="table"and state.materialUnlocks[id]==true end
local legacyOf={}
for _,row in ipairs(Catalog.Rows)do if row.legacy then legacyOf[row.legacy]=row.id end end
Paint.LegacyColours=table.freeze(table.clone(legacyOf))
Paint.DerivedMats=table.freeze({
	gloss=function(state)return count(state.finishInventory,"gloss")>0 or found(state,"gloss")or unlocked(state,"gloss")
		or anyPet(state.petFinish,function(r)return count(r,"sheen")>0 end)end,
	matte=function(state)return count(state.finishInventory,"matte")>0 or found(state,"matte")or unlocked(state,"matte")
		or anyPet(state.petFinish,function(r)return count(r,"sheen")<0 end)end,
	jelly=function(state)return count(state.finishInventory,"jelly")>0 or found(state,"jelly")or unlocked(state,"jelly")
		or anyPet(state.petFinish,function(r)return count(r,"jelly")>0 end)end,
})
-- -> {colours = set, mats = set}
function Paint.derived(state)
	local out={colours={},mats={}}
	if type(state)~="table"then return out end
	for pot,id in pairs(legacyOf)do
		if count(state.hueInventory,pot)>0 or found(state,pot)
			or anyPet(state.petHues,function(r)return count(r.main,pot)>0 or count(r.secondary,pot)>0 end)
			or anyPet(state.hues,function(r)return count(r.ranks,pot)>0 end)then out.colours[id]=true end
	end
	for id,test in pairs(Paint.DerivedMats)do if test(state)then out.mats[id]=true end end
	return out
end
-- Everything the save owns: stored (rack.paint) and derived. -> {colours, mats, read}
function Paint.owned(state)
	local read=Paint.read(Paint.field(state))
	local d=Paint.derived(state)
	local colours,mats=table.clone(d.colours),table.clone(d.mats)
	for id in pairs(read.owned)do colours[id]=true end
	for id in pairs(read.mats)do mats[id]=true end
	return {colours=colours,mats=mats,read=read}
end
-- A pet's worn picks this build can draw: {main?, secondary?, mat?} (an unknown id: nil, the old look).
function Paint.worn(state,petId)
	local read=Paint.read(Paint.field(state))
	local row=not read.broken and read.worn[petId]or nil
	if not row then return {}end
	local function colour(id)return if id==Catalog.Original or Catalog.colour(id)then id else nil end
	return {main=colour(row.main),secondary=colour(row.secondary),mat=if row.mat==Catalog.Standard or Catalog.mat(row.mat)then row.mat else nil}
end

-- ── The egg's view (the DailyRack.view shape, rolled by DailyRack.roll) ──────────────────────────────────────────
-- owned = Paint.owned(...) (or {colours, mats}); missing = LookEggCatalog.missing(charmUnlocks); mode "random" | "fixed".
-- -> {egg, day, mode, rest, next?, total, poolKey, price, items = {{id, kind, tier, rarity, weight, units, percent, owned,
--     name, hex?}}, sparkle = {id, kind, tier="sparkle", rarity="legendary", units, percent, owned, name, hex} or nil,
--     glimmer = {id, kind="mat", tier="glimmer", rarity="glimmer", units, percent, owned=false, name} or nil}
-- glimmer (slice R1): the rack_glimmer switch as the caller froze it (true: on); anything else is off.
function Paint.view(day,owned,mode,missing,glimmer)
	mode=if mode=="fixed"then "fixed"else "random"
	owned=type(owned)=="table"and owned or {}
	local colours=type(owned.colours)=="table"and owned.colours or {}
	local mats=type(owned.mats)=="table"and owned.mats or {}
	local d=Paint.deal(day)
	local rows={}
	for _,id in ipairs(d.colours)do
		local r=Catalog.colour(id)
		table.insert(rows,{id=id,kind="colour",tier=r.tier,name=r.name,hex=r.hex,owned=colours[id]==true})
	end
	for _,id in ipairs(d.mats)do
		local r=Catalog.mat(id)
		table.insert(rows,{id=id,kind="mat",tier=r.tier,name=r.name,owned=mats[id]==true})
	end
	if wholeDay(day)and Look.validMissing(missing)then
		for _,shape in ipairs(missing)do
			local id=Look.charmItem(shape)
			table.insert(rows,{id=id,kind="charm",tier="epic",name=Catalog.name(id),owned=false})
		end
	end
	local W,unowned=0,{}
	for _,row in ipairs(rows)do
		row.rarity=Catalog.TierRarity[row.tier];row.weight=Paint.Weights[row.tier]
		if not row.owned then W+=row.weight;table.insert(unowned,row.id)end
	end
	-- the sparkle slot: a colour (its hex) or a finish (beta 61: Pearl), owned by its own set
	local sKind=d.sparkleKind
	local s=d.sparkle and(if sKind=="mat"then Catalog.mat(d.sparkle)else Catalog.colour(d.sparkle))
	local sOwned=s~=nil and(if sKind=="mat"then mats[s.id]==true else colours[s.id]==true)
	local sparkleOpen=s~=nil and not sOwned and W>0
	-- slice R1: the Glimmer row (random mode, the switch on, not owned); open while the egg can roll at all
	local gOn=glimmer==true
	local gRow=if gOn and mode=="random"and mats[Catalog.Glimmer]~=true then Catalog.mat(Catalog.Glimmer)else nil
	local gOpen=gRow~=nil and W>0
	local rest=if gOpen then Paint.GlimmerShare-1 else 1
	local nextId=nil
	if W>0 then
		local best=nil
		for index,row in ipairs(rows)do
			if not row.owned and(best==nil or rank[row.tier]<rank[rows[best].tier])then best=index end
		end
		nextId=rows[best].id
	end
	local total
	if mode=="fixed"then total=if nextId then 1 else 0
	elseif gOpen then total=Paint.GlimmerShare*Paint.SparkleShare*W
	else total=if sparkleOpen then Paint.SparkleShare*W else W end
	for _,row in ipairs(rows)do
		local units=0
		if not row.owned then
			if mode=="fixed"then units=if row.id==nextId then 1 else 0
			elseif gOpen then units=rest*(if sparkleOpen then Paint.SparkleShare-1 else Paint.SparkleShare)*row.weight
			else units=if sparkleOpen then(Paint.SparkleShare-1)*row.weight else row.weight end
		end
		row.units=units;row.percent=if total>0 then units/total*100 else 0
	end
	local sparkle=nil
	if s then
		local units=if mode=="random"and sparkleOpen then rest*W else 0
		sparkle={id=s.id,kind=sKind or "colour",tier="sparkle",rarity="legendary",name=s.name,hex=s.hex,owned=sOwned,
			units=units,percent=if total>0 then units/total*100 else 0}
	end
	local glimmerView=nil
	if gRow then
		local units=if gOpen then Paint.SparkleShare*W else 0
		glimmerView={id=gRow.id,kind="mat",tier="glimmer",rarity="glimmer",name=gRow.name,owned=false,
			units=units,percent=if total>0 then units/total*100 else 0}
	end
	return {egg=Paint.Egg,day=day,mode=mode,rest=W==0,next=if mode=="fixed"then nextId else nil,total=total,price=Paint.Price,
		poolKey=Rack.poolKey(unowned,if sparkleOpen then s.id else nil,if gOn then(if gOpen then "glimmer"else "glimmer0")else nil),
		items=rows,sparkle=sparkle,glimmer=glimmerView}
end
-- The tier of an id on `day`'s deal (nil when it is not on it). Charms are epic every day.
function Paint.tierOf(day,id,missing)
	local view=Paint.view(day,{},"random",missing)
	for _,row in ipairs(view.items)do if row.id==id then return row.tier end end
	if view.sparkle and view.sparkle.id==id then return "sparkle"end
	if id==Catalog.Glimmer then return "glimmer"end -- slice R1: the egg's own flat row, any day
	return nil
end

-- ── Wearing (paintWear) ──────────────────────────────────────────────────────────────────────────────────────────
-- c = {petId, channel ("main" | "secondary" | "mat"), id}. id: an owned colour (or finish on "mat"), "original" (the
-- channel's own colour) or "standard" (no finish) on its channel, or "none": back to the pet's old look (the key
-- removed). -> the stored value (false for "none"), or nil and the refusal: RackBroken, InvalidPaint, NotOwned, NoChange.
function Paint.wearResult(state,c)
	if type(c)~="table"or not petText(c.petId)or not Paint.channels(c.channel)or type(c.id)~="string"then return nil,"InvalidPaint"end
	local owned=Paint.owned(state)
	if owned.read.broken then return nil,"RackBroken"end
	local id=c.id
	local wanted
	if id=="none"then wanted=false
	elseif c.channel=="mat"then
		if id==Catalog.Standard then wanted=id
		elseif Catalog.mat(id)then
			if not owned.mats[id]then return nil,"NotOwned"end
			wanted=id
		else return nil,"InvalidPaint"end
	else
		if id==Catalog.Original then wanted=id
		elseif Catalog.colour(id)then
			if not owned.colours[id]then return nil,"NotOwned"end
			wanted=id
		else return nil,"InvalidPaint"end
	end
	local row=owned.read.worn[c.petId]
	local current=row and row[c.channel]or nil
	if current==(if wanted==false then nil else wanted)then return nil,"NoChange"end
	return wanted
end
function Paint.channels(channel)return type(channel)=="string"and Paint.Channels[channel]==true end

return table.freeze(Paint)
