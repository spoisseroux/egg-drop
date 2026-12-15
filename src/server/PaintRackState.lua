-- The Paint Egg as a rack egg, and paintWear (COLOUR-SYSTEM-PLAN.md, architect review GO WITH CHANGES; switch DailyRack
-- "colours"). Server rules over PaintRack's pure ones, in RackState's one shared write (RackState.Eggs.paint) and
-- HatchProgress.paintWear. The save field is rack.paint (PaintRack header): tolerant, never part of HatchProgress.valid,
-- older builds keep it as unknown data.
--   egg    the view is PaintRack.view over what the save owns (stored and derived) and its missing egg charms; the grant
--          writes rack.paint.owned (a colour), rack.paint.mats (a finish) or charmUnlocks (an egg charm, a field every
--          build already accepts), re-checking ownership on the save being written. `kind` lands in rack.last.kind.
--   wear   one write, free: a colour (or "original") on main or secondary, a finish (or "standard") on mat, or "none"
--          (back to the pet's old look). Refused while another reveal or reservation is open (Guard.other), on a
--          malformed rack or rack.paint (RackBroken, never written over), for a pet the save does not own, an id it does
--          not own (NotOwned), anything else (InvalidPaint); an unchanged pick is NoChange.
--   glimmer slice R1 (architect row 1): the egg's view takes c.glimmer, the rack_glimmer switch frozen once in the request's
--          candidate (HatchProgress.rackEgg), so the view, its poolKey and the roll agree; the snapshot reads the switch
--          as it publishes (a flip in between answers PoolChanged, no charge).
local Shared=game:GetService("ReplicatedStorage").Shared
local Paint=require(Shared.PaintRack)
local Catalog=require(Shared.ColourCatalog)
local Look=require(Shared.LookEggCatalog)
local Eggs=require(Shared.EggCatalog)
local Guard=require(script.Parent.HatchGuard)
local State={}
local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end

local function missing(state)return Look.missing(state.charmUnlocks)end
-- The egg's view for this save on `day` in `mode`.
function State.view(state,day,mode)
	return Paint.view(day,Paint.owned(state),mode,missing(state))
end
-- rack.paint with its parts filled in (a copy), for a write.
local function field(state)
	local rack=if type(state.rack)=="table"then copy(state.rack)else {}
	-- a new rack field gets its version (RackState.read refuses a field without one); a broken one never gets here
	if rack.v==nil then rack.v=1 end
	local paint=if type(rack.paint)=="table"then rack.paint else {}
	paint.owned=if type(paint.owned)=="table"then paint.owned else {}
	paint.mats=if type(paint.mats)=="table"then paint.mats else {}
	rack.paint=paint
	return rack,paint
end

-- RackState.Eggs.paint (review 5's per-egg entry: view, grant, rarity, plus kind for rack.last.kind).
State.egg={price=Paint.Price,switch="colours",
	view=function(state,c)
		local owned=Paint.owned(state)
		if owned.read.broken then return nil,"RackBroken"end
		local view=Paint.view(c.day,owned,c.mode,missing(state),c.glimmer==true)
		local full=owned.read.count>=Catalog.OwnedLimit or owned.read.matCount>=Catalog.OwnedLimit
		return view,if full then "ShelfFull"else nil
	end,
	grant=function(state,c,item)
		local kind=Catalog.kind(item)
		local owned=Paint.owned(state)
		if owned.read.broken then return false,"RackBroken"end
		if kind=="colour"then
			if owned.colours[item]then return false,"AlreadyOwned"end
			if owned.read.count>=Catalog.OwnedLimit then return false,"ShelfFull"end
			local rack,paint=field(state);paint.owned[item]=true;state.rack=rack
			return true
		elseif kind=="mat"then
			if owned.mats[item]then return false,"AlreadyOwned"end
			if owned.read.matCount>=Catalog.OwnedLimit then return false,"ShelfFull"end
			local rack,paint=field(state);paint.mats[item]=true;state.rack=rack
			return true
		elseif kind=="charm"then
			local shape=Look.shape(item)
			if type(state.charmUnlocks)=="table"and state.charmUnlocks[shape]==true then return false,"AlreadyOwned"end
			local unlocks=copy(state.charmUnlocks)or {};unlocks[shape]=true;state.charmUnlocks=unlocks
			return true
		end
		return false,"InvalidRack"
	end,
	rarity=function(c,item)
		if item==Catalog.Glimmer then return "glimmer"end -- slice R1 (DailyRack.roll answers it itself)
		local tier=Paint.tierOf(c.day,item,Look.EggShapes)
		return if tier then Catalog.TierRarity[tier]else "common"
	end,
	kind=function(_,item)return Catalog.kind(item)end}

-- paintWear: c = {petId, channel, id}. -> the stored value (false = removed), or nil and the refusal (no write).
-- `rackBroken` (RackState.broken(state)) is passed by the caller so a malformed rack is never written over.
function State.wearResult(state,c,rackBroken)
	if Guard.other(state,nil)then return nil,"RevealPending"end
	if rackBroken then return nil,"RackBroken"end
	if type(c)~="table"or type(c.petId)~="string"or not Eggs.isOwned(state.inventoryMask,c.petId)then return nil,"Unowned"end
	return Paint.wearResult(state,c)
end
function State.applyWear(state,c,rackBroken)
	local wanted,why=State.wearResult(state,c,rackBroken)
	if wanted==nil then return false,why end
	local rack,paint=field(state)
	local worn=if type(paint.worn)=="table"then paint.worn else {}
	local row=if type(worn[c.petId])=="table"then worn[c.petId]else {}
	row[c.channel]=if wanted==false then nil else wanted
	worn[c.petId]=if next(row)==nil then nil else row
	if next(worn)==nil then paint.worn=nil else paint.worn=worn end
	-- the counts the read allows (a new pet past WornLimit is refused, never written)
	if not Paint.read(paint).present or Paint.read(paint).broken then return false,"RackBroken"end
	state.rack=rack
	return true
end

-- The snapshot (owner only, the colours switch on): the egg's view, what the save owns and wears.
--   {price, mode, broken, full, rest, next?, total, poolKey, day, items, sparkle, egg="paint",
--    owned = {colourId = true}, mats = {finishId = true}, worn = {[petId] = {main, secondary, mat}}, derived = {colours, mats}}
function State.public(state,day,mode)
	local owned=Paint.owned(state)
	local view=Paint.view(day,owned,mode,missing(state),require(Shared.DailyRack).on("glimmer"))
	view.broken=owned.read.broken
	view.full=owned.read.count>=Catalog.OwnedLimit or owned.read.matCount>=Catalog.OwnedLimit
	if view.broken then view.rest=true end
	local colours,mats={},{}
	for id in pairs(owned.colours)do if Catalog.colour(id)then colours[id]=true end end
	for id in pairs(owned.mats)do if Catalog.mat(id)then mats[id]=true end end
	view.owned=colours;view.mats=mats
	local worn={}
	for pet in pairs(owned.read.worn)do
		local w=Paint.worn(state,pet)
		if next(w)then worn[pet]=w end
	end
	view.worn=worn
	return view
end
return State
