-- Test unlock (2026-11-30). Spencer: "we should always have access to everything in testing".
-- The owner's `/unlockall`: one HatchProgress transaction (Hatching.betaUnlockAll) that grants the save every collectible
-- this build knows, plus the club Pocket Trials on the profile (PlayerProgress.recordTrials) for the trial backgrounds.
--
-- Gated exactly like `/stars` and the beta Star grant: the beta place (Places.Beta, 107705084891479) or Studio, and the
-- owner (SimCheck.isOwner). init connects it only inside its owner chat block; `command` checks the gate again and
-- HatchProgress.betaUnlockAll refuses any other place too, so a live server (Places.Live) never runs it.
--
-- What it grants (Unlock.apply, pure over the hatching state; every list stays inside its stored limit and valid() rule):
--   ball themes   every BallThemes id (Order and the level-gated ones) into ballThemes.owned (BallThemeState.Limit 64)
--   faceplates    every DeckThemes plate (sold, starter, Book-only, level-goal) into faceplates (FaceplateState.Limit 64)
--   backgrounds   rule-derived (AppearanceCatalog): totalWins raised to Unlock.Wins (Rank II), and the caller records
--                 the three club Pocket Trials on the profile (High Roller, Triple Pop, Clean Sweep)
--   wearables     every WearableCatalog row ever released (math.huge: variants, weekly picks, egg-only bases such as
--                 Angel Wings) for every owned pet, the Bunny included, up to WearableState.Limit (128, the write cap
--                 every build since v1203 loads); nothing is equipped
--   colours       every ColourCatalog row and finish (held and retired ones included) into rack.paint.owned / .mats
--   charms        the egg shapes into charmUnlocks; the earned shapes by their facts: the Wardrobe page claim
--                 (Heart), weekly bonuses raised to 4 (Star), stamps raised to 14 (Leaf)
--   toys          every ToyCatalog toy into toyUnlocks, and every ToySkins colour into rack.toy.owned (none worn)
--   name pieces   every NameCatalog piece into names.owned (NameState.OwnedStored 256)
--   the Bunny     the earned pet's ownership bit (EarnedPets, while it is enabled in this build)
--   the pals      every Pal Egg pal whose art is in this place (PalEgg.enabled and ready), their closets too
--   side systems  the teach bit `allOpen` (Unlocks: nothing hidden on a new save)
--   Stars         not granted: `/stars N` already sets the balance (0..100000).
-- Monotonic only: nothing owned is removed, nothing worn or equipped changes, raised facts never go down.
--
-- `/unlockall reset` is NOT built: taking the grants back safely means undoing every pet's wardrobe and worn picks, the
-- toy colours and paint worn, name pieces a pet's name uses, and the Bunny with her stats, bond and closet, across
-- writes made since. Not cheap to do safely. `/freshsave` gives a clean save (and `/freshsave restore` the old one), so
-- the way to test on a scratch save is `/freshsave`, rejoin, `/unlockall`. The reset command only says that.
local RunService=game:GetService("RunService")
local Shared=game:GetService("ReplicatedStorage").Shared
local Places=require(Shared.Places)
local BallThemes=require(Shared.BallThemes)
local DeckThemes=require(Shared.DeckThemes)
local WearableCatalog=require(Shared.WearableCatalog)
local Colours=require(Shared.ColourCatalog)
local Paint=require(Shared.PaintRack)
local Charms=require(Shared.PetCharmCatalog)
local Toys=require(Shared.ToyCatalog)
local Skins=require(Shared.ToySkins)
local NameCatalog=require(Shared.NameCatalog)
local Pets=require(Shared.PetCatalog)
local Eggs=require(Shared.EggCatalog)
local EarnedPets=require(Shared.EarnedPets)
local Teach=require(Shared.TeachMarks)
local PalEgg=require(Shared.PalEgg)
local Rack=require(script.Parent.RackState)
local Guard=require(script.Parent.HatchGuard)
local BallState=require(script.Parent.BallThemeState)
local Faceplates=require(script.Parent.FaceplateState)
local Wearables=require(script.Parent.WearableState)
local Names=require(script.Parent.NameState)
local Lifetime=require(script.Parent.LifetimeState)

local Unlock={}
Unlock.Wins=10 -- AppearanceCatalog's rankII (Copperleaf, Lantern); also covers firstWin and rankI
Unlock.Stamps=14 -- PetCharmCatalog stamps14 (Leaf); past EarnedPets' 7 too
Unlock.WeeklyBonuses=4 -- PetCharmCatalog weekly4 (Star)
Unlock.WardrobeClaim="wardrobe.100" -- PetCharmCatalog wardrobe100 (Heart)
-- The trial facts the caller records on the profile: PlayerProgress.recordTrials(profile, chain, score, clears) with
-- these values sets the three club bits (Triple Pop 1, High Roller 2, Clean Sweep 4) and neither rare bit.
Unlock.Trials=table.freeze({chain=3,score=250,clears=1})
Unlock.Reset="/unlockall reset is not built (not cheap to undo safely). /freshsave gives a clean save; /freshsave restore brings the old one back."

local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
local function count(t)local n=0;for _ in pairs(t)do n+=1 end;return n end
local function integer(v)return type(v)=="number"and v==v and v%1==0 and v>=0 end
-- Ids of a catalogue map ordered by each row's `order` (ties by id), so every retry writes the same order.
local function byOrder(map)
	local ids={}
	for id in pairs(map)do table.insert(ids,id)end
	table.sort(ids,function(a,b)
		local x,y=tonumber(map[a].order)or math.huge,tonumber(map[b].order)or math.huge
		if x~=y then return x<y end
		return a<b
	end)
	return ids
end

-- Pure: "all", "reset" or nil.
function Unlock.parse(message)
	if type(message)~="string"then return nil end
	local text=string.lower(message)
	if string.match(text,"^%s*/unlockall%s*$")then return "all"end
	if string.match(text,"^%s*/unlockall%s+reset%s*$")then return "reset"end
	return nil
end

-- The place half of the gate (HatchProgress.betaUnlockAll's, the betaSetStars rule): the beta place or Studio.
-- env (specs): {place = a PlaceId, studio = boolean}; missing fields read the running server.
function Unlock.placeAllowed(env)
	env=env or {}
	local place=if env.place~=nil then env.place else game.PlaceId
	local studio=if env.studio~=nil then env.studio==true else RunService:IsStudio()
	-- Never the live place, not even in Studio (a Studio session on the live place writes real live saves)
	if place==Places.Live then return false end
	return place==Places.Beta or studio
end
-- The whole gate: the place and the owner. env.owner (specs) stands in for SimCheck.isOwner(player).
function Unlock.allowed(player,env)
	env=env or {}
	if not Unlock.placeAllowed(env)then return false end
	if env.owner~=nil then return env.owner==true end
	local ok,owner=pcall(function()return require(Shared.SimCheck).isOwner(player)end)
	return ok and owner==true
end

-- Every id each grant aims at (this build's catalogues). Pure; the spec reads it to prove the grant is complete.
function Unlock.targets()
	local t={}
	t.balls=byOrder(BallThemes.ById)
	t.plates=byOrder(DeckThemes.Plates)
	t.colours={};for _,row in ipairs(Colours.Rows)do table.insert(t.colours,row.id)end
	t.mats={};for _,row in ipairs(Colours.Mats)do table.insert(t.mats,row.id)end
	t.eggShapes=table.clone(Charms.EggShapes)
	t.toys={};for _,id in ipairs(Toys.Order)do if id~=Toys.Default then table.insert(t.toys,id)end end
	t.skins=table.clone(Skins.Order)
	t.names={};for _,piece in ipairs(NameCatalog.Pieces)do table.insert(t.names,piece.id)end
	t.earned={};for _,id in ipairs(EarnedPets.Order)do if EarnedPets.enabled(id)then table.insert(t.earned,id)end end
	t.pals=if PalEgg.enabled()then PalEgg.readyIds()else {}
	return t
end
-- Every wearable id a pet can own in this build (rows, recolours, weekly picks, egg-only bases), in catalogue order.
function Unlock.wearables(petId)
	local list=WearableCatalog.forPet(petId,math.huge)
	local ids={}
	for _,item in ipairs(list.order)do table.insert(ids,item.id)end
	for _,item in ipairs(list.eggBases or {})do table.insert(ids,item.id)end
	return ids
end

-- Append the ids not yet in `list` (an array), up to `limit`. -> added, skipped.
local function appendAll(list,ids,limit)
	local added,skipped=0,0
	for _,id in ipairs(ids)do
		if not table.find(list,id)then
			if #list<limit then table.insert(list,id);added+=1 else skipped+=1 end
		end
	end
	return added,skipped
end
-- Set every id in a set (id -> true), up to `limit` keys. -> added, skipped.
local function setAll(set,ids,limit)
	local added,skipped,n=0,0,count(set)
	for _,id in ipairs(ids)do
		if set[id]~=true then
			if n<limit then set[id]=true;n+=1;added+=1 else skipped+=1 end
		end
	end
	return added,skipped
end

-- The grant, inside HatchProgress.transact (its pre-check on a copy, then the UpdateAsync callback). Mutates `state`.
-- -> true, nil, summary | false, why. Refuses RevealPending (a hatch reveal or a reservation is open: a toy reservation
-- pins the toys still to find), RackBroken (a malformed rack, rack.toy or rack.paint is never written over) and
-- NothingNew (everything is already owned: no empty write). valid() runs after it in transact.
function Unlock.apply(state)
	if type(state)~="table"then return false,"InvalidData"end
	if Guard.other(state,nil)then return false,"RevealPending"end
	local rackView=Rack.read(state)
	if rackView.broken or rackView.toy.broken then return false,"RackBroken"end
	if Paint.read(Paint.field(state)).broken then return false,"RackBroken"end
	local t=Unlock.targets()
	local got,skipped={},{}
	local function note(key,a,s)got[key]=(got[key]or 0)+a;if s>0 then skipped[key]=(skipped[key]or 0)+s end end

	-- The Bunny and the pals first, so their closets are filled below.
	local mask=state.inventoryMask
	for _,petId in ipairs(t.earned)do
		if not Eggs.isOwned(mask,petId)then mask=bit32.bor(mask,Eggs.bit(petId));note("pets",1,0)end
	end
	for _,petId in ipairs(t.pals)do
		if not Eggs.isOwned(mask,petId)then mask=bit32.bor(mask,Eggs.bit(petId));note("pals",1,0)end
	end
	state.inventoryMask=mask

	-- The facts the rule-derived unlocks read (raised, never lowered).
	if not integer(state.totalWins)or state.totalWins<Unlock.Wins then state.totalWins=Unlock.Wins;note("wins",1,0)end
	if not integer(state.stamps)or state.stamps<Unlock.Stamps then state.stamps=Unlock.Stamps;note("stamps",1,0)end
	if type(state.stats)=="table"then
		local weekly=state.stats.weeklyBonuses
		if not integer(weekly)or weekly<Unlock.WeeklyBonuses then
			local stats=table.clone(state.stats);stats.weeklyBonuses=Unlock.WeeklyBonuses;state.stats=stats;note("weekly",1,0)
		end
	end
	if Lifetime.claim(state,Unlock.WardrobeClaim)then note("claims",1,0)end
	if not Teach.has(state.teachMask,"allOpen")then state.teachMask=Teach.merge(state.teachMask,Teach.bit("allOpen"));note("unlocks",1,0)end

	-- Ball themes and faceplates.
	local balls=copy(if type(state.ballThemes)=="table"then state.ballThemes else BallState.fresh())
	note("balls",appendAll(balls.owned,t.balls,BallState.Limit))
	state.ballThemes=balls
	local plates=if type(state.faceplates)=="table"then table.clone(state.faceplates)else {}
	note("plates",appendAll(plates,t.plates,Faceplates.Limit))
	state.faceplates=plates

	-- Every owned pet's closet (nothing equipped).
	local rows=copy(if type(state.petWearables)=="table"then state.petWearables else {})
	for _,pet in ipairs(Pets.collection)do
		if Eggs.isOwned(state.inventoryMask,pet.id)then
			local ids=Unlock.wearables(pet.id)
			if #ids>0 then
				local row=rows[pet.id]or {owned={},equipped={}}
				note("wearables",appendAll(row.owned,ids,Wearables.Limit))
				rows[pet.id]=row
			end
		end
	end
	state.petWearables=rows

	-- Egg charms and toys.
	local charms=copy(if type(state.charmUnlocks)=="table"then state.charmUnlocks else {})
	note("charms",setAll(charms,t.eggShapes,#t.eggShapes))
	state.charmUnlocks=charms
	local toys=copy(if type(state.toyUnlocks)=="table"then state.toyUnlocks else {})
	note("toys",setAll(toys,t.toys,#t.toys))
	state.toyUnlocks=toys

	-- rack.toy and rack.paint (a new rack field gets its version; unknown keys are kept).
	local rack=copy(if type(state.rack)=="table"then state.rack else {})
	if rack.v==nil then rack.v=Rack.Version end
	local toy=if type(rack.toy)=="table"then rack.toy else {}
	toy.owned=if type(toy.owned)=="table"then toy.owned else {}
	note("skins",setAll(toy.owned,t.skins,Skins.OwnedLimit))
	rack.toy=toy
	local paint=if type(rack.paint)=="table"then rack.paint else {}
	paint.owned=if type(paint.owned)=="table"then paint.owned else {}
	paint.mats=if type(paint.mats)=="table"then paint.mats else {}
	note("colours",setAll(paint.owned,t.colours,Colours.OwnedLimit))
	note("finishes",setAll(paint.mats,t.mats,Colours.OwnedLimit))
	rack.paint=paint
	state.rack=rack

	-- Name pieces.
	local names=copy(if type(state.names)=="table"then state.names else {})
	names.owned=if type(names.owned)=="table"then names.owned else {}
	note("names",appendAll(names.owned,t.names,Names.OwnedStored))
	state.names=names

	-- Batch 2 lane A: the sprout pot's seeds raised to 5 (PotState.unlock; only while Alive `sprout` is on: off writes nothing).
	local okSprout,sproutOn=pcall(function()return require(Shared.Alive).on("sprout")end)
	if okSprout and sproutOn==true then note("seeds",require(script.Parent.PotState).unlock(state),0)end

	-- The fields the tolerant readers own must still read clean (never part of valid()).
	local after=Rack.read(state)
	if after.broken or after.toy.broken or Paint.read(Paint.field(state)).broken then return false,"RackBroken"end
	local changed=false
	for _,n in pairs(got)do if n>0 then changed=true end end
	if not changed then return false,"NothingNew"end
	return true,nil,{got=got,skipped=skipped}
end

-- What the save owns of each target now: {key = {have, of}} (the owner's message and the spec).
function Unlock.coverage(state)
	local t=Unlock.targets()
	local function inList(list,ids)local n=0;for _,id in ipairs(ids)do if type(list)=="table"and table.find(list,id)then n+=1 end end;return n end
	local function inSet(set,ids)local n=0;for _,id in ipairs(ids)do if type(set)=="table"and set[id]==true then n+=1 end end;return n end
	local rack=type(state.rack)=="table"and state.rack or {}
	local toy=type(rack.toy)=="table"and rack.toy or {}
	local paint=type(rack.paint)=="table"and rack.paint or {}
	local balls=type(state.ballThemes)=="table"and state.ballThemes.owned or nil
	local names=type(state.names)=="table"and state.names.owned or nil
	local out={balls={inList(balls,t.balls),#t.balls},plates={inList(state.faceplates,t.plates),#t.plates},
		colours={inSet(paint.owned,t.colours),#t.colours},finishes={inSet(paint.mats,t.mats),#t.mats},
		charms={inSet(state.charmUnlocks,t.eggShapes),#t.eggShapes},toys={inSet(state.toyUnlocks,t.toys),#t.toys},
		skins={inSet(toy.owned,t.skins),#t.skins},names={inList(names,t.names),#t.names}}
	local have,of=0,0
	for _,pet in ipairs(Pets.collection)do
		if Eggs.isOwned(state.inventoryMask,pet.id)then
			local ids=Unlock.wearables(pet.id)
			local row=type(state.petWearables)=="table"and state.petWearables[pet.id]
			have+=inList(row and row.owned,ids);of+=math.min(#ids,Wearables.Limit)
		end
	end
	out.wearables={have,of}
	local pets=0;for _,id in ipairs(t.earned)do if Eggs.isOwned(state.inventoryMask,id)then pets+=1 end end
	out.earnedPets={pets,#t.earned}
	if #t.pals>0 then
		local pals=0;for _,id in ipairs(t.pals)do if Eggs.isOwned(state.inventoryMask,id)then pals+=1 end end
		out.pals={pals,#t.pals}
	end
	return out
end
function Unlock.describe(state)
	local c=Unlock.coverage(state)
	local parts={}
	for _,key in ipairs({"balls","plates","wearables","colours","finishes","charms","toys","skins","names","earnedPets","pals"})do
		if c[key]then table.insert(parts,key.." "..c[key][1].."/"..c[key][2])end
	end
	return table.concat(parts,", ")
end

-- The chat command. deps (init, specs):
--   env           {place, studio, owner} (specs; missing reads the server and SimCheck.isOwner)
--   unlock()      -> ok, why (the board's Nursery.betaUnlockAll under its busy checks)
--   after(ok)     the profile's trials and the publishes (on a grant, and on NothingNew so the trials still land)
--   state()       -> the hatching state, for the message
--   warn(text)
-- -> handled ("all" | "reset" | nil), ok, why
function Unlock.command(player,message,deps)
	deps=deps or {}
	local action=Unlock.parse(message)
	if not action then return nil end
	local say=deps.warn or warn
	if not Unlock.allowed(player,deps.env)then return action,false,"NotAllowed"end
	if action=="reset"then pcall(say,"[TestUnlock] "..Unlock.Reset);return action,false,"NotBuilt"end
	local ok,why=false,"NoBoard"
	if deps.unlock then
		local done,a,b=pcall(deps.unlock)
		if done then ok,why=a,b else ok,why=false,tostring(a)end
	end
	if ok or why=="NothingNew"then
		if deps.after then pcall(deps.after,ok)end
		local state=deps.state and deps.state()
		local text=if type(state)=="table"then Unlock.describe(state)else ""
		pcall(say,"[TestUnlock] "..(if ok then "unlocked: "else "already had everything: ")..text)
	else
		pcall(say,"[TestUnlock] /unlockall not done: "..tostring(why))
	end
	return action,ok,why
end

return Unlock
