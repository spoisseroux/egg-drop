local Trials = require(script.Parent.PocketTrials)
local BaseColors = require(script.Parent.PetBaseColors)
local PalEgg = require(script.Parent.PalEgg)

-- All pets share one voice ("pet" cue) until each new pet gets its own set (Spencer, 2026-11-12).
local Pets = {
	{ id = "pip", name = "Bear", charge = 6, cue = "pet", color = Color3.fromHex("#E5DBD0") },
	{ id = "puddle", name = "Ovelle", charge = 12, cue = "pet", color = Color3.fromHex("#D3DBD9") },
	{ id = "wick", name = "Tikket", charge = 24, cue = "pet", color = Color3.fromHex("#DDD6CA") },
	{ id = "orbit", name = "Nuum", charge = 36, cue = "pet", color = Color3.fromHex("#D9D9D4") },
}

Pets.rares = {
	{ id = "bloom_pip", name = "Vezzi", family = "pip", trial = Trials.HighRoller,
		cue = "pet", color = Color3.fromHex("#E4D9CD") },
	{ id = "foxfire_wick", name = "Kiprik", family = "wick", trial = Trials.Fivefold,
		cue = "pet", color = Color3.fromHex("#DEDAD7"), accent = Color3.fromHex("#AC9DC1") },
	{ id = "eclipse_orbit", name = "Nolli", family = "orbit", trial = Trials.DoubleSweep,
		cue = "pet", color = Color3.fromHex("#D3D3CC"), accent = Color3.fromHex("#9795AC") },
}
Pets.collection = table.clone(Pets)
for _, pet in ipairs(Pets.rares) do
	table.insert(Pets.collection, pet)
end
-- Earned pets (overnight 2026-11-14, slice E): appended after the rares, never into the `Pets`
-- array, so the legacy rank migration (HatchProgress.migrate walks Pets[1..rank]) and every
-- saved bit above are unchanged. Blip is collection index 8 (bit 0x80), granted on the 7th
-- stamp once EarnedPets.enabled("blip"). `ownPalette` keeps his showcase green as the undyed
-- base (SYSTEMS-SCOPE 8 #3) instead of the neutral white pass below.
-- v2 (2026-11-19, Sol; V2-PET-REDESIGN): the never-granted Blip slot now holds the Bunny. The account
-- id stays "blip" (bit 0x80) so live servers, which already know that id in every save namespace,
-- keep loading a Bunny owner's save; the rig id is "bunny" (as `pip` renders the Bear). It starts
-- undyed white and grey like the Bear. favouriteStat: +10% XP in that stat (StatState.grant).
Pets.earned = {
	{ id = "blip", name = "Bunny", cue = "pet", earned = true, favouriteStat = "jump",
		color = Color3.fromHex("#FFFFFF") },
}
for _, pet in ipairs(Pets.earned) do
	table.insert(Pets.collection, pet)
end
-- One line under the reveal name plate (UI-SPEC-REDESIGN-CELEBRATIONS 1.4),
-- 60 characters at most, in the garden's warm and quirky voice.
local descriptions = {
	pip = "Soft as a nap. Hugs first, asks questions never.",
	puddle = "Hums to puddles. The puddles have started humming back.",
	wick = "Ticks like a tiny clock. Always early for snacks.",
	orbit = "Floats in slow circles, collecting quiet thoughts.",
	bloom_pip = "A bear in bloom. Smells faintly of tomorrow's picnic.",
	foxfire_wick = "Glows when happy. Glows a lot, honestly.",
	eclipse_orbit = "Borrows the night sky and always gives it back.",
	blip = "Shy for a second, then bouncy for the rest of the day.",
}
-- The Pal Egg (PalEgg.enabled; artifacts/pals-2026-12-26/PLAN.md): the six dormant ids are the pals, with the pal's name,
-- line and own colours. Off: the rows above exactly. Never EarnedPets (stamp grants and adoption are the Bunny's).
if PalEgg.enabled() then
	for _, pet in ipairs(Pets.collection) do
		local pal = PalEgg.byId[pet.id]
		if pal then
			pet.name, pet.color, pet.accent, pet.ownPalette = pal.name, pal.color, pal.accent, true
			descriptions[pet.id] = pal.description
		end
	end
end
Pets.byId = {}
for index, pet in ipairs(Pets.collection) do
	pet.description = descriptions[pet.id] or "A brand new friend for your garden."
	pet.index = index
	if not pet.ownPalette then pet.color, pet.accent = BaseColors.body, BaseColors.secondary end
	Pets.byId[pet.id] = pet
end
-- Permanent collection/order/ownership bits above retain all seven saved identities.
-- Availability is a separate set; retiring an outcome never deletes an owned pet.
-- v1 (2026-11-11): one pet, Zivvi, met through onboarding. Ovelle, Nuum and
-- Tikket stay in the catalog for a later, more deliberate roster design.
-- Slice E: an earned pet joins the active set only when EarnedPets.enabled() says so (the
-- SecondPet flag and a rig definition), the same gate the server grants with.
do
	local EarnedPets = require(script.Parent.EarnedPets)
	local active, activeById = { Pets.byId.pip }, { pip = true }
	for _, pet in ipairs(Pets.earned) do
		if EarnedPets.enabled(pet.id) then table.insert(active, pet); activeById[pet.id] = true end
	end
	-- The pals, common to legendary, after the Bear and the Bunny. `fitFrom` marks a pal's rig (all six ids also have an old
	-- baby's definition, which must never join).
	if PalEgg.enabled() then
		local rigs = require(script.Parent.PetRigDefinitions)
		for _, row in ipairs(PalEgg.Rows) do
			if rigs[row.id] and rigs[row.id].fitFrom then table.insert(active, Pets.byId[row.id]); activeById[row.id] = true end
		end
	end
	Pets.active = table.freeze(active)
	Pets.activeById = table.freeze(activeById)
end
function Pets.isActive(pet)
 return Pets.activeById[if type(pet)=="table"then pet.id else pet]==true
end

function Pets.isUnlocked(pet, rank, trials, inventoryMask)
	if inventoryMask ~= nil then
		return bit32.band(inventoryMask, bit32.lshift(1, pet.index - 1)) ~= 0
	end
	if pet.trial then
		return bit32.band(trials, pet.trial.bit) ~= 0
	end
	return pet.index <= rank
end

function Pets.ownedCount(rank, trials, inventoryMask)
	if inventoryMask ~= nil then
		local count = 0
		for _, pet in ipairs(Pets.collection) do
			if Pets.isUnlocked(pet, rank, trials, inventoryMask) then count += 1 end
		end
		return count
	end
	local count = math.min(rank, #Pets)
	for _, pet in ipairs(Pets.rares) do
		if Pets.isUnlocked(pet, rank, trials) then
			count += 1
		end
	end
	return count
end

function Pets.activeOwnedCount(rank, trials, inventoryMask)
 local count=0
 for _,pet in ipairs(Pets.active)do if Pets.isUnlocked(pet,rank,trials,inventoryMask)then count+=1 end end
 return count
end
function Pets.collectionSummary(rank,trials,inventoryMask)
 local active=Pets.activeOwnedCount(rank,trials,inventoryMask)
 local retained=Pets.ownedCount(rank,trials,inventoryMask)-active
 return string.format("%02d/%02d",active,#Pets.active)..(if retained>0 then " · "..retained.." retained"else "")
end

-- A pet's display name by id ("pip" -> "Bear"), or nil for an unknown or nameless id. Shared by the nest's words
-- (NestClient, beta (12) QA O1) and the garden life; callers choose their own fallback.
function Pets.petName(id)
 local pet=type(id)=="string"and Pets.byId[id]or nil
 return if pet and type(pet.name)=="string"and pet.name~=""then pet.name else nil
end

return Pets
