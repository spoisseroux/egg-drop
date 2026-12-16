-- Pet slots part A, the goodbye (batch 2 lane A; artifacts/handoff-2026-12/PLAN-2.md row "Pet slots part A", which wins;
-- Fable's brief FABLE-BRIEFS-2 section 7). Pure, no service. A goodbye hides a pal from the companion list and keeps all
-- of its data (its stats, its name, its look, its grow day: nothing is touched but this field); "Welcome back" undoes it.
-- Writers, inside HatchProgress.transact: Hatching.palGone / Hatching.palBack (init.server's HatchRequest actions
-- "palGone" / "palBack"), and /pals back (owner, beta and Studio). Switch: Alive `pal_page`, frozen in the candidate;
-- off = no write, and every reader treats nobody as gone (the field stays on the save untouched).
-- Save, one optional top-level field of the hatching save, NEVER part of HatchProgress.valid and never repaired at load:
--   gone = {v = 1, pets = {[petId] = true}}
-- Reads are total and fail closed: no field, a non-table, or a bad `pets` reads nobody gone (no pal is ever hidden by a
-- bad field); an entry that is not `true`, or not a known pet, is ignored. Unknown keys (a newer build's) are kept.
-- Refusals: a goodbye to the pal out with the player (Equipped), to the last pal not already gone (LastPal), to a pal
-- not owned (NotOwned), before graduation (NotGraduated). The equip of a gone pal is refused (GardenCareHost:switch).
local Shared=game:GetService("ReplicatedStorage").Shared

local Gone={}
Gone.Version=1
Gone.StoredV=255

local function petKnown(id)
	if type(id)~="string"or #id<1 or #id>40 then return false end
	local ok,known=pcall(function()return require(Shared.PetCatalog).byId[id]~=nil end)
	return ok and known==true
end
local function owned(state,id)
	local ok,yes=pcall(function()return require(Shared.EggCatalog).isOwned(state.inventoryMask or 0,id)end)
	return ok and yes==true
end
-- The set of gone pal ids ({[petId] = true}); never nil.
function Gone.set(state)
	local out={}
	local raw=type(state)=="table"and state.gone or nil
	if type(raw)~="table"or type(raw.pets)~="table"then return out end
	for id,v in pairs(raw.pets)do if v==true and petKnown(id)then out[id]=true end end
	return out
end
function Gone.is(state,petId)return Gone.set(state)[petId]==true end
-- The pals owned and active, in collection order, and those of them not gone.
function Gone.pals(state)
	local Pets=require(Shared.PetCatalog)
	local set=Gone.set(state)
	local all,here={},{}
	for _,pet in ipairs(Pets.collection)do
		if Pets.isActive(pet)and owned(state,pet.id)then
			table.insert(all,pet.id)
			if not set[pet.id]then table.insert(here,pet.id)end
		end
	end
	return all,here
end
function Gone.graduated(state)
	local ok,done=pcall(function()
		return require(Shared.TeachMarks).graduated(type(state)=="table"and state.teachMask or 0)
	end)
	return ok and done==true
end
local function write(state,set)
	local raw=state.gone
	local field={}
	if type(raw)=="table"then for k,v in pairs(raw)do field[k]=v end end
	field.v=if type(field.v)=="number"and field.v%1==0 and field.v>=1 and field.v<=Gone.StoredV then field.v else Gone.Version
	local pets={}
	-- unknown entries of a newer build are kept as they were
	if type(raw)=="table"and type(raw.pets)=="table"then
		for id,v in pairs(raw.pets)do if type(id)=="string"and not petKnown(id)then pets[id]=v end end
	end
	for id in pairs(set)do pets[id]=true end
	field.pets=pets
	state.gone=field
end
-- The goodbye. c = {pet, equipped (the companion id frozen by the host), on}. -> true, "Saved"|"AlreadyGone" | false, reason
function Gone.goodbye(state,c)
	if type(state)~="table"or type(c)~="table"then return false,"InvalidPal"end
	if c.on~=true then return false,"Off"end
	if not petKnown(c.pet)then return false,"InvalidPal"end
	if not owned(state,c.pet)then return false,"NotOwned"end
	if not Gone.graduated(state)then return false,"NotGraduated"end
	local set=Gone.set(state)
	if set[c.pet]then return true,"AlreadyGone"end
	if c.pet==c.equipped then return false,"Equipped"end
	local _,here=Gone.pals(state)
	local others=0
	for _,id in ipairs(here)do if id~=c.pet then others+=1 end end
	if others<1 then return false,"LastPal"end
	set[c.pet]=true
	write(state,set)
	return true,"Saved"
end
-- Welcome back. c = {pet, on}. -> true, "Saved"|"NotGone" | false, reason
function Gone.back(state,c)
	if type(state)~="table"or type(c)~="table"then return false,"InvalidPal"end
	if c.on~=true then return false,"Off"end
	if not petKnown(c.pet)then return false,"InvalidPal"end
	local set=Gone.set(state)
	if not set[c.pet]then return true,"NotGone"end
	set[c.pet]=nil
	write(state,set)
	return true,"Saved"
end
-- Everyone back (/pals back). -> how many came back.
function Gone.allBack(state)
	if type(state)~="table"or state.gone==nil then return 0 end
	local n=0
	for _ in pairs(Gone.set(state))do n+=1 end
	write(state,{})
	return n
end
-- Code review 1: a goodbye or welcome back is refused while a Follow is staged (board.careEquip, or the profile's
-- companionChange not yet saved), and a goodbye is refused for the pal that change would equip, so a staged Follow can
-- never leave the pal out also gone. -> the reason, or nil (go on). board: init's board.
function Gone.staged(board,action,petId)
	if type(board)~="table"then return "Busy"end
	local profile=type(board.profile)=="table"and board.profile or {}
	local change=profile.companionChange
	if board.careEquip~=nil or change~=nil then
		if action=="palGone"and type(change)=="table"and change.petId==petId then return "Equipped"end
		return "Busy"
	end
	return nil
end
-- Code review 2: the first owned active pal that is not gone (the switch on), for publishNursery's companion fallback;
-- nil when none (the caller keeps today's fallback). `active`: SessionProfile's order (PetCatalog.active).
function Gone.firstHere(state,mask,on)
	local set=if on then Gone.set(state)else {}
	local Pets=require(Shared.PetCatalog)
	local Eggs=require(Shared.EggCatalog)
	for _,pet in ipairs(Pets.active)do
		if Eggs.isOwned(mask,pet.id)and not set[pet.id]then return pet.id end
	end
	return nil
end
-- The snapshot's `gone` (a sorted list of pet ids), or nil when nobody is gone.
function Gone.public(state)
	local list={}
	for id in pairs(Gone.set(state))do table.insert(list,id)end
	if #list==0 then return nil end
	table.sort(list)
	return list
end
-- "/pals" -> {what = "status"}, "/pals back" -> {what = "back"}, else nil.
function Gone.parse(message)
	if type(message)~="string"then return nil end
	local text=string.lower(message)
	if string.match(text,"^%s*/pals%s*$")then return {what="status"}end
	if string.match(text,"^%s*/pals%s+back%s*$")then return {what="back"}end
	return nil
end
function Gone.describe(state,on,equipped)
	local all,here=Gone.pals(state)
	local gone=Gone.public(state)or {}
	return string.format("[Pals] switch %s; %d owned, %d here, gone: %s; with you: %s",if on then "ON" else "OFF",#all,#here,
		if #gone>0 then table.concat(gone,", ")else "nobody",tostring(equipped))
end

return Gone
