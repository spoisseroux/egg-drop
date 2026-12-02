-- Garden Dash CPU looks (Spencer 2026-12-01: "for the garden dash can we make the cpu pets different colors and
-- different accessories and stuff"). Shared and pure: the server deals each CPU racer's look when it fills a seat
-- (DashDirector:lock, so every client sees the same pet), the roster carries it, and every client checks it here
-- before it builds the pal's appearance. Nothing here trusts a look: clean() answers a copy with known ids only, or nil
-- (the pal then wears its default look).
--
-- A look on the wire: {body=<ColourCatalog colour id>, wear={Hat=<item id>, <Second slot>=<item id>}}. The body
-- colour is drawn on both channels (tone-on-tone, as a Paint Egg colour shows); the items are the pet rig's own
-- wardrobe items or their recolours (WearableCatalog), never an egg-only base, a retired base or this week's pick.
-- About 70 bytes a pal in the roster JSON; at most three pals a race (Director.MinRunners - 1).
local Shared=script.Parent
local Colours=require(Shared.ColourCatalog)
local Wear=require(Shared.WearableCatalog)
local Look={}
Look.First="Hat"
Look.Second=table.freeze({"Neck","Eyewear","Shirt"}) -- one of these, as the rig sells them
local allowed={Hat=true};for _,slot in ipairs(Look.Second)do allowed[slot]=true end
Look.Slots=table.freeze(allowed)

-- Dealable colours (not held, not retired), in catalogue order.
local bodies=nil
function Look.bodies()
	if not bodies then
		bodies={}
		for _,row in ipairs(Colours.Rows)do if Colours.dealable(row.id)then table.insert(bodies,row.id)end end
		table.freeze(bodies)
	end
	return bodies
end
-- The items a CPU may wear in `slot` on this pet's rig (this week's listing), in catalogue order.
function Look.items(petId,slot)
	local out={}
	for _,item in ipairs(Wear.forPet(petId).order)do
		if item.slot==slot and not item.egg and not item.eggBase and not item.weekly and not item.perSide and not Wear.Retired[item.base or item.id]then
			table.insert(out,item.id)
		end
	end
	return out
end
local function draw(list,roll,taken)
	if #list==0 then return nil end
	local fresh={}
	for _,id in ipairs(list)do if not taken[id]then table.insert(fresh,id)end end
	if #fresh==0 then fresh=list end -- every one taken: a repeat beats nothing
	local id=fresh[math.clamp(roll(#fresh),1,#fresh)]
	taken[id]=true
	return id
end
-- Deals one look. roll(n) -> a whole number 1..n; used = {} kept across one race's pals, so no two share a body colour,
-- a hat or a second item while the catalogue has enough of them. -> look, or nil for a pet with no colours at all.
function Look.pick(petId,roll,used)
	used=used or {}
	used.bodies=used.bodies or {};used.wear=used.wear or {}
	local body=draw(Look.bodies(),roll,used.bodies)
	if not body then return nil end
	local wear={}
	local hat=draw(Look.items(petId,Look.First),roll,used.wear)
	if hat then wear[Look.First]=hat end
	local slots={}
	for _,slot in ipairs(Look.Second)do if #Look.items(petId,slot)>0 then table.insert(slots,slot)end end
	if #slots>0 then
		local slot=slots[math.clamp(roll(#slots),1,#slots)]
		wear[slot]=draw(Look.items(petId,slot),roll,used.wear)
	end
	return {body=body,wear=wear}
end
-- A clean copy of a look from the wire, or nil. Every id must be one this build knows for this pet (any week, so a
-- look dealt by a server a week ahead still shows); an unknown slot, item or colour drops the whole look.
function Look.clean(petId,look)
	if type(petId)~="string"or type(look)~="table"or not Colours.colour(look.body)then return nil end
	local out={body=look.body,wear={}}
	if look.wear~=nil then
		if type(look.wear)~="table"then return nil end
		local known=Wear.forPet(petId,math.huge).byId
		local count=0
		for slot,id in pairs(look.wear)do
			count+=1
			local item=type(slot)=="string"and Look.Slots[slot]and type(id)=="string"and known[id]
			if count>2 or not item or item.slot~=slot or item.eggBase or item.perSide then return nil end
			out.wear[slot]=id
		end
	end
	return out
end
-- The appearance token PetFactory draws for a look (a fresh base look: nothing else of a player's), or nil when the
-- look is not clean (the default look).
function Look.appearance(petId,look)
	local clean=Look.clean(petId,look)
	if not clean then return nil end
	local wearables={}
	for _,id in pairs(clean.wear)do
		local item=Wear.forPet(petId,math.huge).byId[id]
		for _,key in ipairs(item.keys)do wearables[key]=id end
	end
	return {body="original",bodyRank=0,secondary="default",secondaryWhite=false,finish="standard",sheen=0,jellyStage=0,
		charmShape="dot",charmVisible=false,toyId="none",featureStages={horns=0,claws=0,wings=0},wearables=wearables,
		mainColour=clean.body,secondaryColour=clean.body}
end
return table.freeze(Look)
