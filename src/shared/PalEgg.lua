-- The Pal Egg (artifacts/pals-2026-12-26/PLAN.md, Part 1 and its architect review): six pals in the dormant account ids,
-- one new pal per egg, never a duplicate. Pure and shared: the server grants (RackState.Eggs.pal, PalEggState), the client
-- draws only the snapshot (`public.rack.pal`). Must not require PetCatalog, EggCatalog, DailyRack or WearableCatalog: they
-- (or what they require) read this file.
--   pool    the ready pals the save does not own; weights 30, 30, 14, 14, 9, 3 rescaled over what is left
--   price   by how many of the six the save owns: 0 (the first is free), 40, 70, 110, 160, 220
--   ready   the pal's uploaded template: a pal with no meshes is in no egg, and with none ready there is no Pal Egg
--   fixed   restricted players: the next pal in the Rows order, 100%, no roll
-- Names, descriptions and colours are the art's (assets/art-source/pets/<rig>-rig-proposal.lua); PalEgg.spec keeps them
-- equal to the generated rigs. `bit` is the pal's PetCatalog index - 1 (inventoryMask), which never changes.
local RunService=game:GetService("RunService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Flags=require(script.Parent.FeatureFlags)
local PalEgg={}
PalEgg.Id="pal"
PalEgg.Prices=table.freeze({0,40,70,110,160,220}) -- by pals owned, 0 to 5
-- Common to legendary: the order of the odds card and of the fixed path.
PalEgg.Rows={
	{id="puddle",rig="puppy",bit=1,name="Puppy",description="Wags first. Works out why later.",tier="common",weight=30,color="#FFE29A",accent="#C4906E"},
	{id="wick",rig="kitten",bit=2,name="Kitten",description="Naps in sunbeams. Zooms at midnight. No notes.",tier="common",weight=30,color="#CDC4F2",accent="#FFF1DE"},
	{id="orbit",rig="fox",bit=3,name="Fox",description="Knows a shortcut. It is longer, but much more fun.",tier="uncommon",weight=14,color="#FFB08A",accent="#FFF4E4"},
	{id="bloom_pip",rig="fawn",bit=4,name="Fawn",description="All legs and wonder. Bows to every flower.",tier="uncommon",weight=14,color="#C4E6B4",accent="#FFD2AC"},
	{id="foxfire_wick",rig="axolotl",bit=5,name="Axolotl",description="Smiles at everything. Everything smiles back.",tier="rare",weight=9,color="#FFC6D8",accent="#F487A8"},
	{id="eclipse_orbit",rig="dragon",bit=6,name="Dragon",description="Tiny wings, big plans. Breathes warm air, not fire.",tier="legendary",weight=3,color="#7FA9F2",accent="#FFD166"},
}
PalEgg.byId={}
for index,row in ipairs(PalEgg.Rows)do
	row.index=index
	row.color,row.accent=Color3.fromHex(row.color),Color3.fromHex(row.accent)
	row.template=string.upper(string.sub(row.rig,1,1))..string.sub(row.rig,2) -- the Model's name in ReplicatedStorage.PetAssets
	PalEgg.byId[row.id]=table.freeze(row)
end
table.freeze(PalEgg.Rows)
table.freeze(PalEgg.byId)
-- Every piece an uploaded template holds, as `<Template>__<piece>` (the rig's MouthO is drawn in code, never uploaded).
PalEgg.Pieces=table.freeze({"Body","Head","EarL","EarR","EarInnerL","EarInnerR","Muzzle","Nose","MouthSmile","EyeL","EyeR",
	"BlushL","BlushR","Tail","HandL","HandR","FootL","FootR","CharmDot"})

local injected=nil
local found={} -- ids whose template has been seen whole (assets never leave ReplicatedStorage)
-- Spec seam, refused outside Studio. env = {on = boolean, ready = {ids}?} (no `ready`: the real templates); nil clears it.
-- PetCatalog and PetRigDefinitions read enabled() once, when they are first required: inject before that.
function PalEgg.inject(env)
	if not RunService:IsStudio()then return false end
	injected=if type(env)=="table"then table.clone(env)else nil
	table.clear(found)
	return true
end
-- The build flag. The egg's runtime switch is DailyRack.on("pals"), which needs this too.
function PalEgg.enabled()
	if injected and type(injected.on)=="boolean"then return injected.on end
	return Flags.PalEgg==true
end
function PalEgg.isPal(id)return type(id)=="string"and PalEgg.byId[id]~=nil end
function PalEgg.tier(id)local row=type(id)=="string"and PalEgg.byId[id]or nil;return row and row.tier or nil end

local function has(mask,row)return type(mask)=="number"and bit32.band(mask,bit32.lshift(1,row.bit))~=0 end
-- How many of the six this inventoryMask owns.
function PalEgg.owned(mask)
	local count=0
	for _,row in ipairs(PalEgg.Rows)do if has(mask,row)then count+=1 end end
	return count
end
function PalEgg.price(owned)
	local n=if type(owned)=="number"and owned==owned then math.floor(owned)else 0
	return PalEgg.Prices[math.clamp(n+1,1,#PalEgg.Prices)]
end

local function whole(row)
	local assets=ReplicatedStorage:FindFirstChild("PetAssets")
	local model=assets and assets:FindFirstChild(row.template)
	if not model or not model:IsA("Model")then return false end
	local meshed={}
	for _,part in ipairs(model:GetDescendants())do
		if part:IsA("MeshPart")then
			if type(part.MeshId)~="string"or part.MeshId==""then return false end
			meshed[(string.gsub(part.Name,"^.-__",""))]=true
		elseif part:IsA("BasePart")then return false end
	end
	for _,name in ipairs(PalEgg.Pieces)do if not meshed[name]then return false end end
	return true
end
-- Is the pal's art in the place? The Model named by the capitalised rig, every piece a MeshPart with a mesh id. Safe
-- anywhere: false when anything is missing.
function PalEgg.ready(id)
	local row=type(id)=="string"and PalEgg.byId[id]or nil
	if not row then return false end
	if injected and type(injected.ready)=="table"then return table.find(injected.ready,id)~=nil end
	if found[id]then return true end
	local ok,result=pcall(whole,row)
	if ok and result==true then found[id]=true;return true end
	return false
end
function PalEgg.readyIds()
	local list={}
	for _,row in ipairs(PalEgg.Rows)do if PalEgg.ready(row.id)then table.insert(list,row.id)end end
	return list
end

-- The whole egg for a save (the DailyRack.view shape, so DailyRack.roll takes it). `readyIds` nil: PalEgg.readyIds().
-- -> {egg="pal", price, mode, poolKey, rest, total, items={{id,name,rarity,tier,units,percent,owned=false}}, next, owned, all}
--    items  the pals this egg can still give, in the Rows order; units / total is the exact chance
--    next   fixed mode only: the pal it gives. rest: nothing left to give. all: all six owned
-- poolKey is plain text: the owned bits, the ready bits and the mode ("pal.03.3f.random").
function PalEgg.view(mask,mode,readyIds)
	mode=if mode=="fixed"then "fixed"else "random"
	readyIds=if type(readyIds)=="table"then readyIds else PalEgg.readyIds()
	local ownedBits,readyBits,owned,pool,weight=0,0,0,{},0
	for index,row in ipairs(PalEgg.Rows)do
		local bit=bit32.lshift(1,index-1)
		local mine,ready=has(mask,row),table.find(readyIds,row.id)~=nil
		if mine then ownedBits+=bit;owned+=1 end
		if ready then readyBits+=bit end
		if ready and not mine then table.insert(pool,row);weight+=row.weight end
	end
	local total=if mode=="fixed"then math.min(1,#pool)else weight
	local items={}
	for index,row in ipairs(pool)do
		local units=if mode=="random"then row.weight elseif index==1 then 1 else 0
		table.insert(items,{id=row.id,name=row.name,rarity=row.tier,tier=row.tier,units=units,percent=units/total*100,owned=false})
	end
	return {egg=PalEgg.Id,price=PalEgg.price(owned),mode=mode,poolKey=string.format("pal.%02x.%02x.%s",ownedBits,readyBits,mode),
		rest=#pool==0,total=total,items=items,next=if mode=="fixed"and pool[1]then pool[1].id else nil,owned=owned,all=owned==#PalEgg.Rows}
end
return table.freeze(PalEgg)
