local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = require(ReplicatedStorage.Shared.EggCatalog)
local Pets = require(ReplicatedStorage.Shared.PetCatalog)
local Mastery = require(ReplicatedStorage.Shared.FamilyMastery)
local Daily = require(ReplicatedStorage.Shared.DailyContracts)
local QuestState = require(script.Parent.QuestState)
local QuestRotation = require(ReplicatedStorage.Shared.QuestRotation)
-- Retired daily contracts (hatching v3 to v8). Kept only to validate and
-- upgrade old saves; v9 replaces them with `quests`.
local LegacyContracts = { { id = "runs", target = 2 }, { id = "chain", target = 3 }, { id = "score", target = 500 } }
local function legacyContracts(day) return { day = day, progress = { runs = 0, chain = 0, score = 0 }, claimedMask = 0 } end
local HueState=require(script.Parent.HueState)
-- Customization Egg (plan 2026-11-16): optional v11 fields and the lookBuy rules.
local LookState=require(script.Parent.LookState)
local LookEgg=require(ReplicatedStorage.Shared.LookEggCatalog)
local MaterialState=require(script.Parent.MaterialState)
local MaterialCatalog=require(ReplicatedStorage.Shared.MaterialCatalog)

local ToyState=require(script.Parent.ToyState)
local FeatureState=require(script.Parent.FeatureState)
local ToyCatalog=require(ReplicatedStorage.Shared.ToyCatalog)
local FeatureCatalog=require(ReplicatedStorage.Shared.FeatureCatalog)
local Guard=require(script.Parent.HatchGuard)
-- Beta (12) QA T1: the save key (player_<id>, or the owner's fresh-save key on the beta), resolved by Progress.load.
local ProgressKey=require(script.Parent.ProgressKey)
local Purchases=require(script.Parent.PurchaseState)
local Faceplates=require(script.Parent.FaceplateState)
local Wearables=require(script.Parent.WearableState)
local BallThemes=require(script.Parent.BallThemeState)
local Lifetime=require(script.Parent.LifetimeState)
local PlayDate=require(script.Parent.PlayDateState)
local Coach=require(ReplicatedStorage.Shared.CoachMarks)
-- The lessons remembered (TEACH-MORE-BRIEF 3, ARCH-REVIEW-TEACH): optional `teachMask` and `teachParked` beside coachMask.
local TeachMarks=require(ReplicatedStorage.Shared.TeachMarks)
-- A simpler start (Onboard `unlocks`): the existing-player bit at load, `unlocksAll` in the snapshot.
local Unlocks=require(ReplicatedStorage.Shared.Unlocks)
-- Growth cuts (2026-11-25): the Welcome bonus on a new save's first three field rounds (optional `starterRounds`).
local StarterBonus=require(ReplicatedStorage.Shared.StarterBonus)
-- G2 (2026-11-25): the first hello, +2 Stars on a new save's first paid pet (optional `firstHello`).
local FirstHello=require(ReplicatedStorage.Shared.FirstHello)
-- Onboarding v3 section 3 (2026-11-27): the one-time +5 welcome gift on "You're all set!" (optional `welcomeGift`).
local WelcomeGift=require(ReplicatedStorage.Shared.WelcomeGift)
-- The gift chain (ONBOARDING-FUN-PASS section 2, Onboard "gifts"): the optional `gifts` field and its free eggs.
local GiftEggs=require(ReplicatedStorage.Shared.GiftEggs)
-- The daily rack (ROTATION-BRIEF, ARCH-REVIEW-ROTATION): the Outfit Egg (optional `rack` field), the Outfit gift and the
-- Paint Egg's daily splash / no-pity switches. Off (DailyRack.on false): nothing read, written or published.
local DailyRack=require(ReplicatedStorage.Shared.DailyRack)
local RackState=require(script.Parent.RackState)
local PalEggState=require(script.Parent.PalEggState)
-- The colour system (DailyRack "colours"): paintWear's rules over rack.paint.
local PaintRackState=require(script.Parent.PaintRackState)
-- NEW until tapped (qa-2026-11-29-beta55/PLAN-ONE-ENTRY.md B, "Revised"): rack.fresh, read on its own and tolerantly.
local Fresh=require(ReplicatedStorage.Shared.FreshItems)
local BoardConfig=require(ReplicatedStorage.Shared.BoardConfig)
-- Deck v2 stars (2026-12-02): a summary that carries `sharp` is checked against DeckStars, whatever the switch says.
local DeckStars=require(ReplicatedStorage.Shared.DeckStars)
-- Deck v2 Daily (DeckDaily): 36-drop rounds; the first Daily finished each game day adds +3 (optional `deckDailyDay`).
local DeckDaily=require(ReplicatedStorage.Shared.DeckDaily)
-- Weekly Daily egg (WEEKLY-DAILY-EGG "Revised 12-03"): optional `deckDailyWeek` / `deckDailyEggs`, never part of `valid`.
local DailyEgg=require(script.Parent.DeckDailyEggState)
local HeatPayout=require(ReplicatedStorage.Shared.HeatPayout)
local StampCard=require(ReplicatedStorage.Shared.StampCard)
local BookCatalog=require(ReplicatedStorage.Shared.BookCatalog)
local HueCatalog=require(ReplicatedStorage.Shared.HueCatalog)
-- Overnight 2026-11-14 (slices E, C, F): earned pets, the weekly shelf and bond XP.
local EarnedPets=require(ReplicatedStorage.Shared.EarnedPets)
local FeatureFlags=require(ReplicatedStorage.Shared.FeatureFlags)
local Bond=require(script.Parent.BondState)
-- v2 pet stats (S1): optional petStats / statBonus / statsSeed fields, the BondState pattern.
local Stats=require(script.Parent.StatState)
local StatXP=require(game:GetService("ReplicatedStorage").Shared.StatCatalog).XP
local StatCaps=require(game:GetService("ReplicatedStorage").Shared.StatCatalog).Caps
-- v2 Stat Eggs: optional snackPouch / statEgg fields (StatEggState) and petBoosts (StatState).
local StatEggs=require(script.Parent.StatEggState)
local StatEggCatalog=require(ReplicatedStorage.Shared.StatEggCatalog)
-- Levels matter (2026-11-22): medal eggs are derived from the saved XP (MedalEggs); off = not read.
local MedalEggs=require(script.Parent.MedalEggs)
local Levels=require(ReplicatedStorage.Shared.Levels)
-- Garden Dash (2026-11-22): the optional dash field (DashState); off = not read, not written, no snapshot key.
local DashState=require(script.Parent.DashState)
local Dash=require(ReplicatedStorage.Shared.Dash)
-- Garden finds (S9): the optional finds field (FindsState); off = not read, not written, no snapshot key.
local FindsState=require(script.Parent.FindsState)
-- Garden fruit (GARDEN-PLAY-BRIEF-2 section 5): the optional fruit field (FruitState), Heart XP a fruit, a daily cap.
local FruitState=require(script.Parent.FruitState)
local Finds=require(ReplicatedStorage.Shared.Finds)
-- Onboarding v3 slice C: the optional Sleepy Nest field (NestState); off = not read, not written, no snapshot key.
local NestState=require(script.Parent.NestState)
local Onboard=require(ReplicatedStorage.Shared.Onboard)
-- Retention slice 6 (SLICE6-PLAN 3, Onboard `days`): the optional `days` field (DaysState), never part of `valid`.
local DaysState=require(script.Parent.DaysState)
-- Slice G2 (PLAN-G2-M1-R1 G2, Alive `grow` with Onboard `days`): the optional `grow` field (GrowState), never part of `valid`.
local GrowState=require(script.Parent.GrowState)
-- v2 pet names: optional names / petNames fields (NameState); earned pieces granted by catchUp.
local Names=require(script.Parent.NameState)
-- Paint pots (PAINT-SHINE-DRESS-PLAN): the optional paintPots field and the potBuy rules.
local PaintPots=require(script.Parent.PaintPotState)
local PaintPotCatalog=require(ReplicatedStorage.Shared.PaintPotCatalog)
local NameCatalog=require(ReplicatedStorage.Shared.NameCatalog)
-- Test unlock (2026-11-30): the owner's /unlockall on the beta or in Studio (Hatching.betaUnlockAll).
local TestUnlock=require(script.Parent.TestUnlock)
-- Batch 2 lane A: the sprout pot's shared numbers (PotState owns the field; the riders below read the seed rules).
local PotRules=require(ReplicatedStorage.Shared.SproutPot)
-- Alive `sprout`, read where a write's candidate is made (frozen in it, so a retry seeds the same way). Errors read off.
local function potOn()
	local ok, on = pcall(function() return require(ReplicatedStorage.Shared.Alive).on("sprout") end)
	return ok and on == true
end
-- Alive `pal_page` (pet slots part A), the same way. Errors read off.
local function palOn()
	local ok, on = pcall(function() return require(ReplicatedStorage.Shared.Alive).on("pal_page") end)
	return ok and on == true
end
-- v2 S2: the pet that earns XP for actions with no pet of their own (quests, the daily stamp,
-- book milestones). The host sets handle.statPetOf; read once per call, so retries are stable.
local function statPet(handle)
	local ok,petId=pcall(function()return handle.statPetOf and handle.statPetOf()end)
	return if ok and type(petId)=="string"and Pets.byId[petId]then petId else nil
end
-- Lane K's WeeklyShelf: a build without it (or with the flag off) has no shelf week, so
-- every purchase pays the catalogue price and no boundary check runs.
local shelfModule=ReplicatedStorage.Shared:FindFirstChild("WeeklyShelf")
local Shelf=if shelfModule then require(shelfModule)else nil
local function shelfWeek(now)
	if Shelf==nil or FeatureFlags.WeeklyShelf~=true then return nil end
	return Shelf.week(now)
end
-- "This week" (ThisWeek): the week a weekly wardrobe pick is sold in, frozen in its purchase (nil for every other item).
local ThisWeek=require(ReplicatedStorage.Shared.ThisWeek)
local function listWeek(itemId, now)
	if not ThisWeek.isWeekly(itemId) then return nil end
	return ThisWeek.week(now)
end

-- Slice H3 (SLICE-H-PLAN, architect review): the lease is renewed every RenewSeconds and lasts LeaseSeconds (was 20 / 90,
-- about 3 writes a minute per player on the one key). A failed or locked load is retried every RetrySeconds (a separate
-- loop in init.server); a crashed server's lease now runs out after up to 150 s, so the worst-case rejoin after a crash
-- grows from about 110 s to about 170 s (lease plus one retry). A Retrying save with nothing pending is renewed on the
-- RetrySeconds loop too (about 7 attempts inside one lease). An InvalidData load is retried every InvalidRetrySeconds
-- (slice H1: a later build or the player's other session may fix it).
local Hatching = { LeaseSeconds = 150, RenewSeconds = 45, RetrySeconds = 20, InvalidRetrySeconds = 120 }
-- Slice H1: the build stamp written on every hatching write (`state.build`, the highest build that wrote the record; an
-- optional additive field no validator reads). A record stamped by a newer build is never repaired here (an older build
-- would drop that build's catalogue ids and fields): every load repair is undone and the record loads as it is, or stays
-- InvalidData. After a rollback, records the newer build stamped are not repaired by the older one: roll forward rather
-- than back; a rollback build that must load them has to raise Hatching.Build (and accepts the older repairs).
-- Bump it with every publish that adds a save field, validator or catalogue id.
Hatching.Build = 20261226 -- a simpler start: teachMask `allOpen` for a save an older build wrote (Unlocks.SinceBuild; keep Build >= it); 20261223 retention slice 10: invite.paid/eggs/got/gotDay (the Friend Egg: the invitee's credit and the inviter's sent mark and claim; an inviter-only `invite` field holds no by/at), rack.last.src "friend" (the rack's friend bank); batch 2 lane A: `gone` (pet slots part A: the pals said goodbye to, data kept); `pot` (the sprout pot: seeds, the planted kind and time, night fruits, today's pot Stars, the first-round seed day); retention slice 11 v1: `treats` (today's sent and got user ids, paid count); retention slice 14: `together` (the Together Stars counted per game day); retention slice 9: `away` (the away find paid day, Stars, seen); retention Comeback: days.eggs.outfit (day 14's Outfit Egg, paid bit outfit14); slice G2: `grow` (per pet start day and celebrated stage); retention slice 7: `invite`, TeachMarks inviteAsked (bit 26); slice 6: `days`, nest.gift "pet:<id>", rack.last.src
-- Petting pays +1 Star up to this many times a day (QA v2 R5.5: 5 -> 10, alongside the faster
-- PetContact window). Saves written with the old cap (0..5) stay valid.
Hatching.PetDailyCap = 10
local store = require(script.Parent.ProgressStore)
local random = Random.new()

local function clone(value)
	if type(value) ~= "table" then return value end
	local result = {}
	for key, child in pairs(value) do result[key] = clone(child) end
	return result
end

local function integer(value, maximum)
	return type(value) == "number" and value == math.floor(value)
		and value >= 0 and value <= (maximum or 1000000000)
end

local function defaultAdapter()
	return {
		now = function() return DateTime.now().UnixTimestampMillis / 1000 end,
		guid = function() return HttpService:GenerateGUID(false) end,
		random = function() return random:NextNumber() end,
		wait = task.wait,
		update = function(key, transform)
			return store:UpdateAsync(key, transform)
		end,
		-- Growth cuts: the live adapter pays the Welcome bonus (with FeatureFlags.StarterBonus). Specs build their
		-- own adapters and keep their exact payouts unless they opt in (scripts/StarterBonus.spec.lua).
		starterBonus = true,
		-- G2: the live adapter pays the first hello (with FeatureFlags.FirstHelloBonus); spec adapters opt in.
		firstHello = true,
	}
end

local function legacyRecord(profile)
	profile = profile or {}
	local trials = if integer(profile.trials, 31) then profile.trials else 0
	return {
		rank = profile.rank or 0, hatchCharge = profile.charge or 0,
		trials = bit32.band(trials, 7), rareTrials = bit32.band(trials, 24),
		companionId = profile.companionId,
	}
end

local function dayOf(now)
	return Daily.dayOf(now)
end

local function migrate(record, now)
	local mask = 0
	local rank = if integer(record.rank) then math.min(record.rank, #Pets) else 0
	local trials = bit32.bor(if integer(record.trials, 31) then record.trials else 0,
		if integer(record.rareTrials, 31) then record.rareTrials else 0)
	for index = 1, rank do mask = bit32.bor(mask, Catalog.bit(Pets[index].id)) end
	for _, pet in ipairs(Pets.rares) do
		if bit32.band(trials, pet.trial.bit) ~= 0 then mask = bit32.bor(mask, Catalog.bit(pet.id)) end
	end
	local nextPet = Pets[rank + 1]
	local charge = if nextPet and integer(record.hatchCharge, 1000000)
		then math.min(record.hatchCharge, nextPet.charge - 1) else 0
	local mastery, challenges = {}, {}
	for _, family in ipairs(Catalog.Families) do mastery[family], challenges[family] = 0, 0 end
	local state = {
		version = 5, hueAssignments = {}, migrated = true, welcomeCredited = true,
		nectar = charge + 6, inventoryMask = mask, mastery = mastery, misses = 0,
		masteryChallenges = challenges, masteryLegacyMask = 0, totalWins = 0,
		contracts = legacyContracts(dayOf(now)),
		revision = 0, epoch = 0, operationSeq = 0, lastAwardSeq = 0,
		-- beta 60 review (Onboard `order3`): a brand-new save (no pet yet) starts with today's stamp open, so the stamp
		-- book lesson teaches the tap and its +4 on day 1 (yesterday's day: the claim gate only asks claimed < today;
		-- the stamp count never resets, so no streak moves). Off, or a migrated player: the load day counts as claimed.
		dailyClaimDay = if mask == 0 and Onboard.order3On() then tostring(tonumber(dayOf(now)) - 1) else dayOf(now),
		petDay = dayOf(now), petCount = 0,
		lease = { token = "", expiresAt = 0 },
	}
	return FeatureState.upgrade(ToyState.upgrade(MaterialState.upgrade(HueState.upgrade(state))))
end

local function validBase(state,version)
	if type(state) ~= "table" or state.version ~= version or state.migrated ~= true
		or state.welcomeCredited ~= true or not integer(state.nectar)
		or not integer(state.inventoryMask, 255) or not integer(state.misses, 7)
		or not integer(state.revision) or not integer(state.epoch)
		or not integer(state.operationSeq) or not integer(state.lastAwardSeq)
		or type(state.dailyClaimDay) ~= "string"
		or type(state.mastery) ~= "table" or type(state.masteryChallenges) ~= "table"
		or not integer(state.masteryLegacyMask, 15) or not integer(state.totalWins)
		or (version < 9 and (type(state.contracts) ~= "table" or type(state.contracts.progress) ~= "table"
			or type(state.contracts.day) ~= "string" or not integer(state.contracts.claimedMask, 7)))
		or (version >= 9 and state.contracts ~= nil)
		or type(state.lease) ~= "table"
		or type(state.lease.token) ~= "string" or type(state.lease.expiresAt) ~= "number" then
		return false
	end
	local claimDay = tonumber(state.dailyClaimDay)
	if state.lease.expiresAt~=state.lease.expiresAt or math.abs(state.lease.expiresAt)==math.huge then return false end
	if state.lastOperation~=nil and(type(state.lastOperation)~="table"or type(state.lastOperation.id)~="string"
		or not integer(state.lastOperation.sequence)or state.lastOperation.sequence<1 or state.lastOperation.sequence~=state.operationSeq
		or(state.lastOperation.digest~=nil and(type(state.lastOperation.digest)~="string"or #state.lastOperation.digest>120)))then return false end
	if not claimDay or claimDay ~= math.floor(claimDay) or math.abs(claimDay) > 1000000000 then return false end
	for _, family in ipairs(Catalog.Families) do
		if not integer(state.mastery[family], Mastery.MaxPoints)
			or not integer(state.masteryChallenges[family], 7) then return false end
	end
	if version < 9 then
		local contractDay = tonumber(state.contracts.day)
		if not contractDay or contractDay ~= math.floor(contractDay) or math.abs(contractDay) > 1000000000 then return false end
		for _, item in ipairs(LegacyContracts) do
			if not integer(state.contracts.progress[item.id], item.target) then return false end
		end
	end
	if state.lastHatch ~= nil then
		if type(state.lastHatch) ~= "table" or type(state.lastHatch.id) ~= "string"
			or not Pets.byId[state.lastHatch.petId] then return false end
	end
	return true
end

local function canonicalDay(value)
	local number=if type(value)=="string"then tonumber(value)else nil
	return number~=nil and number==math.floor(number)and math.abs(number)<=1000000000 and tostring(number)==value
end
local function validVersion(state,version,legacy)
	if not validBase(state,version)or not canonicalDay(state.petDay)or not integer(state.petCount,Hatching.PetDailyCap)or not(if legacy then HueState.validLegacy(state)else HueState.valid(state))then return false end
	local receipt=state.lastPetAward
	if state.petCount==0 then return receipt==nil end
	return type(receipt)=="table"and type(receipt.id)=="string"and #receipt.id>0 and #receipt.id<=100
		and integer(receipt.sequence)and receipt.sequence>=state.petCount and receipt.sequence<=state.operationSeq
		and receipt.day==state.petDay and Pets.byId[receipt.petId]~=nil
		and (receipt.sequence~=state.operationSeq or (state.lastOperation and state.lastOperation.id==receipt.id))
end

local function validV6(state)return validVersion(state,6,false)end
local function validV7(state)
 -- Version-specific historical validation never interprets new working fields.
 return validVersion(state,7,false)and HueState.validHistorical(state)and MaterialState.valid(state)
end
local function validV8(state)return validVersion(state,8,false)and MaterialState.valid(state)and ToyState.valid(state)and FeatureState.valid(state)and Guard.valid(state)and Purchases.valid(state)and Faceplates.valid(state)end
-- v9: daily contracts retired, quests added (QUESTS-DIFFICULTY-PLAN section 3).
local function validV9(state)return validVersion(state,9,false)and QuestState.valid(state.quests)and MaterialState.valid(state)and ToyState.valid(state)and FeatureState.valid(state)and Guard.valid(state)and Purchases.valid(state)and Faceplates.valid(state)end
-- v10: pet wearables (owned + equipped per pet) beside the wallet.
local function validV10(state)return validVersion(state,10,false)and Wearables.valid(state)and QuestState.valid(state.quests)and MaterialState.valid(state)and ToyState.valid(state)and FeatureState.valid(state)and Guard.valid(state)and Purchases.valid(state)and Faceplates.valid(state)end
-- v11 (batch 2026-11-13): ball themes (owned + equipped) and the play-forever
-- lifetime fields (`stats` counters, `stamps`, collection `book` claims).
-- Pet Park (K1): optional additive `playDate` on v11, valid when missing (no version bump).
-- Onboarding (v1 track A): optional additive `coachMask` on v11, valid when missing (no version bump).
-- Bond levels (overnight 2026-11-14, slice F): optional additive `bond` on v11, valid when missing (no version bump).
-- Customization Egg (2026-11-16): optional additive finishInventory, petFinish, charmUnlocks,
-- lookCharmMisses and lookFound on v11 (LookState.valid, run inside HueState.valid).
-- Welcome bonus (growth cuts 2026-11-25): optional additive `starterRounds` on v11, valid when missing (no version bump).
-- First hello (G2 2026-11-25): optional additive `firstHello` on v11, valid when missing (no version bump).
-- Deck v2 Daily: optional `deckDailyDay` (the game day the Daily's +3 was last paid), valid when missing.
local function validDeckDaily(state)return state.deckDailyDay==nil or(type(state.deckDailyDay)=="string"and #state.deckDailyDay<=16)end
-- Slice H1: the v11 check as a named list, in the order of the old AND (so `valid` short-circuits exactly as before and
-- keeps its exact truth value; scripts/SliceH.spec.lua pins it on fixtures). failingValidators names the ones that fail.
Hatching.Validators=table.freeze({
	{name="deckDaily",fn=validDeckDaily},{name="version",fn=function(state)return validVersion(state,11,false)end},
	{name="onboardArm",fn=Onboard.armValid},{name="paintPots",fn=PaintPots.valid},{name="ballThemes",fn=BallThemes.valid},
	{name="lifetime",fn=Lifetime.valid},{name="playDate",fn=PlayDate.valid},{name="coach",fn=Coach.valid},
	{name="teachMarks",fn=TeachMarks.valid},{name="starterBonus",fn=StarterBonus.valid},{name="firstHello",fn=FirstHello.valid},
	{name="welcomeGift",fn=WelcomeGift.valid},{name="bond",fn=Bond.valid},{name="stats",fn=Stats.valid},
	{name="boosts",fn=Stats.validBoosts},{name="statEggs",fn=StatEggs.valid},{name="names",fn=Names.valid},
	{name="wearables",fn=Wearables.valid},{name="quests",fn=function(state)return QuestState.valid(state.quests)end},
	{name="material",fn=MaterialState.valid},{name="toy",fn=ToyState.valid},{name="feature",fn=FeatureState.valid},
	{name="guard",fn=Guard.valid},{name="purchases",fn=Purchases.valid},{name="faceplates",fn=Faceplates.valid},
})
local validators=Hatching.Validators
local function valid(state)
	for _,check in ipairs(validators)do if not check.fn(state)then return false end end
	return true
end
Hatching.validV10,Hatching.valid=validV10,valid
-- Slice H1 (support and the SaveLoad event): every validator that fails `state`, by name, in order. Each check runs on
-- its own (pcall'd: a check that throws on a broken record counts as failing), so a broken save names all its problems.
function Hatching.failingValidators(state)
	local out={}
	for _,check in ipairs(validators)do
		local ok,passed=pcall(check.fn,state)
		if not(ok and passed)then table.insert(out,check.name)end
	end
	return out
end
-- Slice H1: the build stamp. stampOf: the record's stamp, 0 when it has none, math.huge when it is malformed (read as
-- newer: never repaired). stamp: the highest build that wrote it (never lowered by an older build).
local function stampOf(state)
	local value=if type(state)=="table"then state.build else nil
	if value==nil then return 0 end
	return if integer(value)then value else math.huge
end
local function stamp(state)
	if type(state)~="table"then return end
	local now=stampOf(state)
	state.build=if now==math.huge or now<Hatching.Build then Hatching.Build else now
end
Hatching.stampOf=stampOf

-- Upgrade only inside the lease-acquisition UpdateAsync callback. Legacy
-- duplicate marks and already-earned sparkle finishes survive without new credits.
local function upgrade(state, now, userId)
	if type(state)~="table"then return state end
	local nextState=state
	if state.version==2 then
		nextState=clone(state)
		if type(nextState.mastery)~="table"then return state end
		local challenges,legacy={},0
		for index,family in ipairs(Catalog.Families)do
			if not integer(nextState.mastery[family],3)then return state end
			challenges[family]=0
			if nextState.mastery[family]==3 then legacy=bit32.bor(legacy,bit32.lshift(1,index-1))end
		end
		nextState.version,nextState.masteryChallenges,nextState.masteryLegacyMask=3,challenges,legacy
		nextState.totalWins,nextState.contracts=0,legacyContracts(dayOf(now))
	end
	if nextState.version==3 then
		if not validBase(nextState,3)or nextState.petDay~=nil or nextState.petCount~=nil or nextState.lastPetAward~=nil then return state end
		nextState=clone(nextState);nextState.version=4;nextState.petDay=dayOf(now);nextState.petCount=0
	end
	if nextState.version==4 then
        -- Validate the complete historical record before adding any v5 namespace.
        if not validVersion(nextState,4,true)or nextState.hueAssignments~=nil or nextState.heldHueEgg~=nil or nextState.hueLastPurchase~=nil then return state end
        nextState=clone(nextState);nextState.version=5;nextState.hueAssignments={}
    end
	if nextState.version==5 then
		if not validBase(nextState,5)or not canonicalDay(nextState.petDay)or not integer(nextState.petCount,Hatching.PetDailyCap)or not HueState.validV5(nextState)
			or nextState.hueInventory~=nil or nextState.petHues~=nil or nextState.hueItemReceipts~=nil or nextState.hueReceiptOrder~=nil
			or nextState.hueReservation~=nil or nextState.pendingHueResult~=nil or nextState.hueMigrationId~=nil or nextState.hueMigrationAcknowledged~=nil or nextState.legacyHueEgg~=nil or nextState.legacyHueRedemption~=nil or nextState.legacyLastHueResult~=nil then return state end
		-- Validate the full old award namespace as well, before freezing its proofs.
		if not validVersion(nextState,5,false)then return state end
		nextState=HueState.upgrade(nextState)
	end
	if nextState.version==6 then
		if not validV6(nextState)then return state end
		for _,key in ipairs({"materialUnlocks","petMaterials","materialReceipts","materialReceiptOrder","materialReservation","pendingMaterialResult","lastMaterialResult"})do if nextState[key]~=nil then return state end end
		nextState=MaterialState.upgrade(nextState)
	end
	if nextState.version==7 then
		if not validV7(nextState)then return state end
		for _,key in ipairs({"toyUnlocks","petToys","toyReceipts","toyReceiptOrder","toyReservation","pendingToyResult","lastToyResult","featureStock","petFeatures","featureReceipts","featureReceiptOrder","featureReservation","pendingFeatureResult","lastFeatureResult"})do if nextState[key]~=nil then return state end end
		nextState=FeatureState.upgrade(ToyState.upgrade(nextState))
	end
	if nextState.version==8 then
		-- Validate the whole v8 record, then retire contracts and draw quests.
		if not validV8(nextState)or nextState.quests~=nil then return state end
		nextState=clone(nextState);nextState.contracts=nil;nextState.version=9
		nextState.quests=QuestRotation.fresh(userId,tonumber(dayOf(now)))
	end
	if nextState.version==9 then
		-- Validate the whole v9 record (quests sanitised first, as at load), then
		-- add an empty wearables namespace. Wallet, pets and everything else carry over.
		-- v9 never wrote petWearables: a stray one is sanitised (kept only if it is a
		-- valid v10 namespace for this record), never a reason to fail the load.
		local stray=nextState.petWearables
		local candidate=clone(nextState);candidate.petWearables=nil
		candidate.quests=QuestState.sanitize(candidate.quests,dayOf(now),userId)
		if not validV9(candidate)then return state end
		nextState=Wearables.upgrade(candidate)
		if stray~=nil then
			local probe=clone(nextState);probe.petWearables=clone(stray)
			if Wearables.valid(probe)then nextState=probe end
		end
	end
	if nextState.version==10 then
		-- Validate the whole v10 record (quests sanitised first, as at load), then add
		-- the v11 namespaces with empty defaults. v10 never wrote them: a stray field is
		-- dropped, never a reason to fail the load. Wallet, pets and everything else carry over.
		local candidate=clone(nextState)
		candidate.ballThemes,candidate.stats,candidate.stamps,candidate.book=nil,nil,nil,nil
		candidate.quests=QuestState.sanitize(candidate.quests,dayOf(now),userId)
		if not validV10(candidate)then return state end
		candidate.version=11
		candidate.ballThemes=BallThemes.fresh()
		candidate.stats=Lifetime.freshStats();candidate.stamps=0;candidate.book=Lifetime.freshBook()
		nextState=candidate
	end
	return nextState
end

local function accept(handle, record, acquiring)
	if acquiring then
		handle.profileRecord = {}
		for key, value in pairs(record) do
			if key ~= "hatching" then handle.profileRecord[key] = clone(value) end
		end
	end
	handle.state = clone(record.hatching)
	handle.companionId = if Catalog.isOwned(handle.state.inventoryMask, record.companionId)
		then record.companionId else nil
	handle.nextRunSeq = math.max(handle.nextRunSeq or 1, handle.state.lastAwardSeq + 1)
end

function Hatching.load(userId, profile, adapter)
	adapter = adapter or defaultAdapter()
	local handle = {
		key = if profile and type(profile.key) == "string" then profile.key else ProgressKey.of(userId), userId = userId, adapter = adapter, token = adapter.guid(),
		status = "Loading", busy = false, nextRunSeq = 1, restricted = true,
	}
	if profile and profile.loadFailed then
		handle.state = upgrade(migrate(legacyRecord(profile), adapter.now()), adapter.now(), userId)
		handle.state.nectar = 0
		handle.state.charmUnlocks = {}
		handle.status = "Temporary"
		return handle
	end
	local reason = "Unavailable"
	-- Slice H1 (architect review): what this acquire run repaired or dropped, and the validators a rejected run failed.
	-- Reset at the top of every run (UpdateAsync may run the callback more than once); nothing is saved in the record.
	local repairs, failing = {}, nil
	local function note(name) if not table.find(repairs, name) then table.insert(repairs, name) end end
	local function acquire(previous)
		repairs, failing = {}, nil
		-- Retention slice 9 (AwayState): the save's lastAt as this acquire read it, before any lease renew stamps a new one
		handle.joinLastAt = if type(previous) == "table" and type(previous.hatching) == "table" and type(previous.hatching.lastAt) == "number" then previous.hatching.lastAt else nil
		local root = if type(previous) == "table" then clone(previous) else legacyRecord(profile)
		local state = root.hatching
		-- Slice H1 (code review): a record a newer build stamped keeps every field as written. The repairs below still
		-- run (their order is unchanged) and are then undone; nothing repaired is committed.
		local newer = type(state) == "table" and stampOf(state) > Hatching.Build
		local original = if newer then clone(state) else nil
		-- Customization Egg (plan §2.2, R3): this acquire creates the save when it has no hatching
		-- yet. A record with no hatching but signs of play under the old charm rules (a saved charm
		-- choice or a best score) counts as legacy (code review 2026-11-16): those players owned the
		-- three shapes. The public launch starts on a fresh DataStore, so this only reaches testers.
		local priorPlay = type(previous) == "table" and ((type(previous.petAppearance) == "table" and next(previous.petAppearance) ~= nil)
			or (type(previous.bestScore) == "number" and previous.bestScore > 0))
		local fresh = state == nil and not priorPlay
		state = upgrade(if state == nil then migrate(root, adapter.now()) else state, adapter.now(), userId)
		-- Malformed or old-catalogue quests become a fresh draw; never a failed load.
		if type(state) == "table" and type(state.version) == "number" and state.version >= 10 then state.quests = QuestState.sanitize(state.quests, dayOf(adapter.now()), userId) end
		-- A malformed Play date field is dropped, never a failed load.
		if type(state) == "table" and state.playDate ~= nil then state.playDate = PlayDate.sanitize(state.playDate) end
		-- A malformed coach mask is dropped (reads 0), never a failed load.
		if type(state) == "table" and state.coachMask ~= nil then state.coachMask = Coach.sanitize(state.coachMask) end
		-- The lessons remembered (ARCH-REVIEW-TEACH 2): malformed teach fields are dropped, then, with Onboard `teach` on,
		-- the load-time rules OR their bits in (veteran, moved on, the facts already true). In this callback, so no write of
		-- their own; never a failed load (an error drops both fields: at worst a repeat lesson). Off: the save is untouched.
		if type(state) == "table" then
			if state.teachMask ~= nil then state.teachMask = TeachMarks.sanitize(state.teachMask) end
			if state.teachParked ~= nil then state.teachParked = TeachMarks.sanitize(state.teachParked) end
			-- Retention slice 4 (Onboard `order4`): a malformed arm is dropped (read as not picked), never a failed load; a
			-- save in the course already past its hello with no arm is "order3" (Onboard.armAt: never a pick here)
			if not Onboard.armValid(state) then state.onboardArm = nil; note("onboardArm") end
			local okArm, arm = pcall(Onboard.armAt, state, false, Onboard.order3On(), nil)
			if okArm and arm then state.onboardArm = arm end
			if TeachMarks.allows() then
				-- beta 60 (Onboard `order3`): the new order's load rules (no tuck waiver from a gift; stamp 1 is the book seen)
				-- slice 4 (architect review): a save with an arm keeps them during a config reload too (else chainPastTuck
				-- would waive an order4 tuck for good)
				local backfilled, problem = pcall(TeachMarks.backfill, state, { order3 = Onboard.order3On() or state.onboardArm == "order4" })
				if not backfilled then warn("Egg Drop: dropped teach marks at load:", problem); state.teachMask = nil; state.teachParked = nil; note("teachMarks") end
			end
		end
		-- A malformed Welcome bonus counter is dropped (then read as a save that has played: no bonus), never a failed load.
		if type(state) == "table" and state.starterRounds ~= nil then state.starterRounds = StarterBonus.sanitize(state.starterRounds) end
		-- G2: a malformed first-hello field is dropped (then read by its rule: a save with a paid pet is done), never a failed load.
		if type(state) == "table" and state.firstHello ~= nil then state.firstHello = FirstHello.sanitize(state.firstHello) end
		-- The welcome gift: a malformed field is dropped (then not owed: it never pays), never a failed load.
		if type(state) == "table" and state.welcomeGift ~= nil then state.welcomeGift = WelcomeGift.sanitize(state.welcomeGift) end
		-- Live release (2026-11-30, LIVE-RELEASE-PLAN step 4): existing players. A save that owns a pet and has neither `gifts`
		-- nor `welcomeGift` (every v1203 live save) is graduated on every load (`done`, `needs`, and `deckTour` once it has
		-- played a round): no course, no need bubbles, no deck tour. NOT behind Onboard `teach` (the backfill above is, and
		-- `teach` reads false until OnboardConfig's first ConfigService load, which a mass rejoin after a restart beats).
		-- OR-only, in this callback, after the fields are sanitized; never writes `gifts` or `welcomeGift` (such a save is
		-- owed neither). An error drops nothing and adds nothing: never a failed load.
		if type(state) == "table" then
			local ok, bits = pcall(TeachMarks.existingSave, state)
			if ok and type(bits) == "number" and bits > 0 then state.teachMask = TeachMarks.merge(state.teachMask, bits)
			elseif not ok then warn("Egg Drop: existing-save graduation skipped at load:", bits); note("graduation") end
		end
		-- A simpler start (Unlocks): a save that owns a pet and was last written by a build before this one keeps every side
		-- system (TeachMarks `allOpen`), whatever `teach` and `unlocks` say; before stamp() raises the build. OR-only.
		if type(state) == "table" then
			local ok, before = pcall(Unlocks.existing, state)
			if not ok or before then state.teachMask = TeachMarks.merge(state.teachMask, TeachMarks.bit("allOpen")) end
			if not ok then warn("Egg Drop: unlock check failed at load, all open:", before); note("unlocks") end
		end
		-- Malformed bond XP is repaired (bad entries dropped), never a failed load.
		if type(state) == "table" and state.bond ~= nil then state.bond = Bond.sanitize(state.bond) end
		-- v2 stats (S1): malformed stat fields are repaired, never a failed load.
		if type(state) == "table" then Stats.sanitize(state) end
		-- v2 Stat Eggs: the pouch, egg counters and receipts are repaired one subfield at a time.
		if type(state) == "table" then StatEggs.sanitize(state) end
		-- Never a failed load (architect review): a field that still does not validate is dropped on its
		-- own, never with petStats beside it. Unreachable while sanitize is complete; logged if hit.
		if type(state) == "table" and not Stats.validBoosts(state) then warn("Egg Drop: dropped petBoosts at load"); state.petBoosts = nil; note("boosts") end
		if type(state) == "table" and not StatEggs.valid(state) then warn("Egg Drop: dropped statEgg/snackPouch at load"); state.statEgg = nil; state.snackPouch = nil; note("statEggs") end
		-- v2 names: repaired one subfield at a time; still invalid drops receipts, petNames, owned in turn.
		-- Code review: guarded like catchUp, so a repair error drops the names fields, never the load.
		if type(state) == "table" then
			local repaired, problem = pcall(function() Names.sanitize(state); Names.dropInvalid(state) end)
			if not repaired then warn("Egg Drop: dropped names at load:", problem); state.names = nil; state.petNames = nil; note("names") end
		end
		-- Paint pots (architect review item 4): newer or malformed receipts are repaired before validation, never a
		-- failed load; still invalid drops the receipts alone (the jars and Stars live in validated fields).
		if type(state) == "table" then
			local repaired = pcall(PaintPots.sanitize, state)
			if not repaired or not PaintPots.valid(state) then warn("Egg Drop: dropped paintPots at load"); state.paintPots = nil; note("paintPots") end
		end
		-- "No default charm" (plan §2.2): a save written before this build has no charmUnlocks and
		-- keeps Snowflake, Ring and Pebble (everyone owned them under the old rules); a save this
		-- acquire creates starts with none. Written once here, so every later reader sees one form.
		if type(state) == "table" and state.charmUnlocks == nil then
			state.charmUnlocks = if fresh then {} else Hatching.legacyCharms()
		end
		-- Slice H1 (architect review): the one repair before reject. A malformed Deck Daily day (the game day its +3 was last
		-- paid) is dropped (read as not paid today), never on a record a newer build wrote. Every other validator guards
		-- bought items or exactly-once proofs: it stays InvalidData (retried slowly, logged, the player told).
		if type(state) == "table" and not newer and not validDeckDaily(state) then state.deckDailyDay = nil; note("deckDaily") end
		if newer then
			-- the repairs above are undone (and not logged as committed); the record as written is valid or it is rejected
			if #repairs > 0 then warn("Egg Drop: newer build's save, load repairs undone:", table.concat(repairs, ",")) end
			state, repairs = original, {}
		end
		if not valid(state) then reason = "InvalidData"; failing = Hatching.failingValidators(state); return nil end
		if not newer then
			-- v2 stats (S1, architect review): credit play from before stats once, after the save is
			-- known valid. Reads only the snapshot, so a retried callback seeds identically.
			Stats.seed(state)
			-- Code review: a seed problem must never lock a player out; drop the stats instead.
			if not Stats.valid(state) then state.petStats = nil; note("petStats") end
			-- Levels matter: a malformed medal egg count fails closed (all used). After the seed, which may
			-- itself earn medals. Never a failed load.
			local counted, problem = pcall(MedalEggs.sanitize, state)
			if not counted then warn("Egg Drop: medal egg repair failed:", problem); note("medalEggs") end
			-- v2 names (architect review): starters and every earned piece the save already qualifies for.
			-- Protected: an error or an invalid result restores the old value, never a failed load.
			Hatching.catchUpNames(state)
		end
		state = clone(state)
		local now = adapter.now()
		-- A timed-out acquire may already have committed. Retry the same token
		-- without taking another epoch or locking this connection out of itself.
		if state.lease.token == handle.token and state.lease.expiresAt > now then
			root.hatching = state
			return root
		end
		if state.lease.token ~= "" and state.lease.expiresAt > now then reason = "Locked"; return nil end
		state.epoch += 1
		state.revision += 1
		state.lease = { token = handle.token, expiresAt = now + Hatching.LeaseSeconds }
		stamp(state)
		root.hatching = state
		return root
	end
	local ok, record
	for attempt = 1, 3 do
		ok, record = pcall(adapter.update, handle.key, acquire)
		if ok then break end
		if attempt < 3 and adapter.wait then adapter.wait(attempt * 0.5) end
	end
	if ok and record and record.hatching and record.hatching.lease.token == handle.token then
		accept(handle, record, true)
		handle.epoch = handle.state.epoch
		handle.status = "Ready"
		-- Slice H1: the committed run's repairs (the host logs one SaveLoad event; Hatching.saveLoadEvent)
		if #repairs > 0 then handle.saveLoad = { reason = "repaired", names = repairs } end
		if handle.state.hueReservation then Hatching.resumeHueReservation(handle) end
		if handle.state.materialReservation then Hatching.resumeMaterialReservation(handle)end
		if handle.state.toyReservation then Hatching.resumeItemReservation(handle,"toy")end
		if handle.state.featureReservation then Hatching.resumeItemReservation(handle,"feature")end
	else
		handle.state = upgrade(migrate(legacyRecord(profile), adapter.now()), adapter.now(), userId)
		handle.state.nectar = 0
		handle.state.charmUnlocks = {}
		handle.status = if ok then reason else "Unavailable"
		if not ok then warn("Egg Drop hatching load failed:", record) end
		-- Slice H1: a rejected save names its failing validators (the host logs SaveLoad once a session, retries slowly)
		if handle.status == "InvalidData" then handle.saveLoad = { reason = "invalid", names = failing or {} } end
	end
	return handle
end

-- Slice H1: the SaveLoad custom event for a load (name, value, fields) or nil: field 1 the reason ("repaired" |
-- "invalid"), field 2 the validator names (comma-joined, cut to 50), field 3 this build's stamp.
Hatching.SaveLoadEvent = "SaveLoad"
function Hatching.saveLoadEvent(handle)
	local info = type(handle) == "table" and handle.saveLoad or nil
	if type(info) ~= "table" then return nil end
	local names = if type(info.names) == "table" then table.concat(info.names, ",") else ""
	return Hatching.SaveLoadEvent, 1, { info.reason, string.sub(if names == "" then "none" else names, 1, 50), tostring(Hatching.Build) }
end

-- Paid-random-items policy (BUILD-PLAN F1 architect change 6). The host sets
-- `handle.restricted` (true until PolicyService says otherwise: fail closed). A
-- restricted player's Star-priced egg gives this fixed next item instead of a roll;
-- the same values are published so the client can show "Next: <item>" before buying.
function Hatching.nextFixed(state)
	local hatch = {}
	for id, recipe in pairs(Catalog.ById) do
		if not recipe.retired then hatch[id] = Catalog.fixedNext(id, state.inventoryMask) end
	end
	return {
		hatch = hatch,
		toy = ToyCatalog.fixedNext(ToyCatalog.remaining(state.toyUnlocks)),
		material = MaterialCatalog.fixedNext(MaterialCatalog.remaining(state.materialUnlocks)),
		hue = HueCatalog.fixedNext(state.hueInventory),
		feature = FeatureCatalog.fixedNext(state.featureStock),
		look = LookState.fixedNext(state),
	}
end
local function isRestricted(handle) return handle.restricted ~= false end
-- Every egg shape: what a save written before the Customization Egg build keeps.
function Hatching.legacyCharms()
	local unlocks = {}
	for _, shape in ipairs(LookEgg.EggShapes) do unlocks[shape] = true end
	return unlocks
end
-- Customization Egg sale gate (switch plus verified finish templates). `handle.lookAvailable`
-- is a spec seam only; the host never sets it.
function Hatching.lookAvailable(handle)
	if handle and handle.lookAvailable ~= nil then return handle.lookAvailable == true end
	return LookEgg.available(ReplicatedStorage:FindFirstChild("PetMaterials"), ReplicatedStorage:FindFirstChild("PetMaterialsTwoTone"))
end
local function lookContext(handle)
	return { available = Hatching.lookAvailable(handle), selectionMode = LookEgg.selectionMode(handle.restricted) }
end

function Hatching.public(handle)
	local state = handle.state
	if not state then return { status = handle.status, revision = 0, unlocksAll = true } end
	local ranks, details = {}, {}
	for _, family in ipairs(Catalog.Families) do
		ranks[family] = Mastery.rank(state.mastery[family], state.masteryChallenges[family])
		details[family] = Mastery.describe(state.mastery[family], state.masteryChallenges[family])
	end
	local public = {
		status = handle.status, revision = state.revision, nectar = state.nectar,
		masteryRanks = ranks, masteryDetails = details, masteryChallenges = clone(state.masteryChallenges),
		masteryLegacyMask = state.masteryLegacyMask, totalWins = state.totalWins,
		quests = QuestState.public(state.quests, dayOf(handle.adapter.now()), handle.userId, handle.passMultiplier or 1, handle.adapter.now()),
		lastRunReward = clone(state.lastRunReward), lastQuestClaim = clone(state.lastQuestClaim),
		misses = state.misses, inventoryMask = state.inventoryMask, mastery = clone(state.mastery),
		lastHatch = clone(state.lastHatch),
		hues=clone(state.hues or {}),lastHueResult=HueState.publicReceipt(state.lastHueResult),
        heldHueEgg=clone(state.heldHueEgg),hueLastPurchase=HueState.publicReceipt(state.hueLastPurchase),
		petDay = state.petDay, petCount = state.petCount, lastPetAward = clone(state.lastPetAward),
		-- dailyBonus: the reward of the stamp the next daily claim adds (stamps % 7).
		dailyDay = dayOf(handle.adapter.now()), dailyBonus = StampCard.reward(state.stamps),
		dailyAvailable = handle.status == "Ready" and tonumber(state.dailyClaimDay) < tonumber(dayOf(handle.adapter.now())),
	}
	-- Play-forever v1 (additive): stamp card, collection book, lifetime records, and the
	-- paid-random-items policy view (restricted players see the fixed next item).
	public.stamps = state.stamps or 0
	public.stampReward = StampCard.reward(state.stamps)
	public.stampDay = state.dailyClaimDay
	public.stampCard = { rewards = table.clone(StampCard.Rewards), onCard = StampCard.onCard(state.stamps), next = StampCard.position(state.stamps) }
	public.book = BookCatalog.public(state)
	local stats = {}
	for key, value in pairs(state.stats or {}) do if key ~= "parkGames" then stats[key] = value end end
	public.stats = stats
	-- Pet Park Play date progress for today: {day, count, target, reward, done}.
	public.playDate = PlayDate.public(state, dayOf(handle.adapter.now()))
	-- Garden Dash: today's paid races, ribbons, cups, best time and title. Never the seed.
	if Dash.on() then public.dash = DashState.public(state, dayOf(handle.adapter.now())) end
	-- Garden finds: today's paid finds and the daily limit, only while the switch is on.
	if Finds.on() then public.finds = FindsState.public(state, dayOf(handle.adapter.now())) end
	-- The Sleepy Nest: the egg growing in the nest, only while the switch is on (no key until the first egg lands).
	if Onboard.on("nest") and not NestState.halted then public.nest = NestState.public(state, handle.adapter.now()) end
	-- Days together (slice 6, Onboard `days`): the count, today's tick, the next milestone and the banked eggs.
	if Onboard.on("days") then
		local today = dayOf(handle.adapter.now())
		-- the Comeback slice: day 14's Outfit Egg is promised (and banked) only while its gate is on
		public.days = DaysState.public(state, today, handle.daysTicked == today, state.stamps, { outfit = Hatching.daysOutfitOn() })
		-- "I missed you!" (Fable 4): this session's tick came after a gap of 2 or more game days (never how many)
		if public.days and public.days.ticked then public.days.missed = (handle.daysGap or 0) >= 2 end
	end
	-- Retention slice 10 (Onboard `invitereward`; InviteState.public): the banked Friend Eggs, the offers' egg line and
	-- the latest source's display name (InviteHost resolves it into handle.inviteFromName). Off with nothing banked: no key.
	public.invite = require(script.Parent.InviteState).public(state, Onboard.on("invitereward"), handle.inviteFromName)
	-- Retention slice 9 (Onboard `awayfinds`, AwayState.public): today's find paid, and a paid find not opened yet (any day).
	-- Off: no key (ComeBack's row 6 skips). Nil until the save has graduated.
	if Onboard.on("awayfinds") then
		public.away = require(script.Parent.AwayState).public(state, dayOf(handle.adapter.now()), handle.userId, handle.awaySeen)
	end
	-- Retention slice 8 (Onboard `pings` AND this place's two notification strings, Pings.sendable; PingState.public): may
	-- this save be asked today, and is it opted in. Off or no strings: no key, so the client never asks Roblox anything.
	if require(ReplicatedStorage.Shared.Pings).sendable() then
		public.ping = require(script.Parent.PingState).public(state, dayOf(handle.adapter.now()))
	end
	-- Slice G2 (G2 rows 2, 4; GrowState.public): each owned pet's day, shown stage and celebrated stage (off: no key).
	if GrowState.on() then public.grow = GrowState.public(state) end
	-- Onboarding: one-time coach cards already shown (0 when the field is missing).
	public.coachMask = Coach.mask(state.coachMask)
	-- The lessons remembered: latched lessons, tips and `done`. No key while nothing is latched (the client reads that as
	-- 0), so a save that never met the lessons publishes the snapshot it did before.
	public.teachMask = if TeachMarks.mask(state.teachMask) > 0 then TeachMarks.mask(state.teachMask) else nil
	-- A simpler start: always a boolean (the client reads a missing one as an older server: everything open).
	public.unlocksAll = Unlocks.allFor(handle.status, state)
	-- Bond XP per pet (slice F): {} when the field is missing. Levels come from BondCatalog.
	public.bond = Bond.public(state).bond
	-- v2 stats (S1): per owned pet XP, levels and total; Bonus XP left today per stat.
	public.petStats = Stats.public(state, dayOf(handle.adapter.now()))
	-- v2 Stat Eggs: pouch, eggs left today, free eggs, the Feast promise and per pet quote keys.
	public.statEgg = StatEggs.public(state, dayOf(handle.adapter.now()), StatEggCatalog.selectionMode(handle.restricted), Levels.on("medals"))
	-- v2 names: owned pieces, per-pet names and the Names Egg card (odds or the fixed next piece).
	public.names = Names.public(state, NameCatalog.selectionMode(handle.restricted))
	-- Weekly shelf (slice C): the week the server prices with (nil while the shelf is off).
	-- The client may also derive it from dailyDay; this is the authoritative copy.
	public.shelfWeek = shelfWeek(handle.adapter.now())
	-- "This week": the week the server sells the weekly pick in (nil while its switch is off).
	public.thisWeek = if ThisWeek.on() then ThisWeek.week(handle.adapter.now()) else nil
	-- QA Q5: Stars from rounds saved today in this session (not saved; no daily cap).
	public.todayEarned = Hatching.roundStarsToday(handle, dayOf(handle.adapter.now()))
	public.restricted = isRestricted(handle)
	public.nextFixed = Hatching.nextFixed(state)
	for key,value in pairs(HueState.public(state))do public[key]=value end
	for key,value in pairs(MaterialState.public(state))do public[key]=value end
	for key,value in pairs(ToyState.public(state))do public[key]=value end
	for key,value in pairs(FeatureState.public(state))do public[key]=value end
	for key,value in pairs(Purchases.public(state))do public[key]=value end
	for key,value in pairs(Faceplates.public(state))do public[key]=value end
	for key,value in pairs(Wearables.public(state))do public[key]=value end
	for key,value in pairs(BallThemes.public(state))do public[key]=value end
	public.materialAvailable=MaterialCatalog.available(ReplicatedStorage:FindFirstChild("PetMaterials"),ReplicatedStorage:FindFirstChild("PetMaterialsTwoTone"))
 public.materialSelectionMode=MaterialCatalog.selectionMode(handle.restricted)
	-- Customization Egg (slice 1, nothing on sale): owned finish jars, finish looks, egg charm
	-- shapes, pity counter, found items, the sale gate and the selection mode.
	for key,value in pairs(LookState.public(state))do public[key]=value end
	public.lookAvailable=Hatching.lookAvailable(handle)
	public.lookSelectionMode=LookEgg.selectionMode(handle.restricted)
	public.catalogVersion=require(ReplicatedStorage.Shared.HueCatalog).CatalogVersion
	-- Paint pots: the last receipt, only once a pot was bought (an untouched snapshot is unchanged).
	for key,value in pairs(PaintPots.public(state))do public[key]=value end
	-- The gift chain (Onboard "gifts"): only while the switch is on (off: no key, the snapshot as before).
	if Onboard.on("gifts") then public.gifts = Hatching.giftsPublic(handle, { nest = Onboard.on("nest") }) end
	-- The daily rack (DailyRack "rack"): today's Outfit Egg per owned pet (off: no key, the snapshot as before).
	if DailyRack.on("rack") then public.rack = Hatching.rackPublic(handle) end
	-- Weekly Daily egg (FeatureFlags.DeckDailyEgg; off: no key): {days, need, granted, banked} for this quest week.
	if DailyEgg.on() then public.dailyEgg = DailyEgg.public(state, dayOf(handle.adapter.now())) end
	-- Deck v2 learn moments (FeatureFlags.DeckLearn; off: no key): has this save ever finished a Daily? The Daily's +3 day
	-- (`deckDailyDay`) or a weekly Daily egg week (`deckDailyWeek`) says so. The picker's NEW! sticker shows while false.
	if FeatureFlags.DeckLearn == true and FeatureFlags.DeckDaily == true then
		public.dailyPlayed = state.deckDailyDay ~= nil or type(state.deckDailyWeek) == "table"
	end
	-- The Paint Egg's daily splash and no pity (their switches; off: no keys). The client shows LookEggCatalog.odds with
	-- `lookDay` and sends it back beside the lookBuy quote; `lookNoPity` hides the "charm in N" line.
	if DailyRack.on("lookdaily") then public.lookDay = DailyRack.today(handle.adapter.now()) end
	if DailyRack.on("looknopity") then public.lookNoPity = true end
	-- The welcome gift's state (Onboard "allset2"), so the client can ask again while the save is still owed.
	if Onboard.on("allset2") then public.welcomeGift = WelcomeGift.sanitize(state.welcomeGift) end
	-- Retention slice 4: the save's course arm ("order4" | "order3"; no key until the hello picks it), read by the client's
	-- divergence sites from the same message as the state they gate
	if Onboard.Arms[state.onboardArm or ""] then public.onboardArm = state.onboardArm end
	-- Batch 2 lane A: the sprout pot (Alive `sprout`; off or not graduated: no key, the snapshot as before)
	if potOn() then public.pot = Hatching.potPublic(handle) end
	-- Batch 2 lane A, pet slots part A (Alive `pal_page`; off: no key, the Pets page as before)
	if palOn() then
		local Gone = require(script.Parent.PalGone)
		public.pals = { gone = Gone.public(state) or {}, goodbye = Gone.graduated(state) }
	end
	return public
end

local function fenced(handle, state, now)
	return valid(state) and state.epoch == handle.epoch and state.lease.token == handle.token
		and state.lease.expiresAt > now
end

-- Pending operations retain their identity and RNG candidate after an ambiguous
-- write failure. A callback retry can never charge twice or choose another pet.
local function petProof(pending,state)
	local receipt=state.lastPetAward
	return pending.kind=="pet"and receipt and receipt.id==pending.id and receipt.sequence==pending.sequence
		and receipt.sequence==pending.candidate.sequence
		and receipt.day==pending.candidate.day and receipt.petId==pending.candidate.petId
end
local function committed(pending,state)
	if pending.kind=="pet"then return petProof(pending,state)end
	if pending.kind=="hue"then return HueState.proof(state,pending.candidate)end
	if pending.kind=="material"then return MaterialState.proof(state,pending.candidate)end
	if pending.kind=="toy"then return ToyState.proof(state,pending.candidate)end
	if pending.kind=="feature"then return FeatureState.proof(state,pending.candidate)end
	if pending.kind=="pot"then return PaintPots.proof(state,pending.candidate)end
	-- The digest binds an operation id to its arguments: a reused id with other
	-- arguments is not proof that this request committed.
	return state.lastOperation and state.lastOperation.id==pending.id and state.lastOperation.digest==pending.digest
end
local function reusedId(pending,state)
	return state.lastOperation and state.lastOperation.id==pending.id and state.lastOperation.digest~=pending.digest
end
-- QA 2026-11-13 Q5 results strip ("Today: ★ N earned"): Stars this session's saved
-- rounds paid today. Session memory on the handle only, never saved and never a
-- required field: a rejoin starts the count again, and a new day resets it.
local function noteRoundStars(handle, pending)
	if type(pending) ~= "table" or string.sub(pending.signature or "", 1, 6) ~= "award:" then return end
	local reward = handle.state and handle.state.lastRunReward
	local day = pending.candidate and pending.candidate.day
	if type(reward) ~= "table" or type(reward.total) ~= "number" or reward.total ~= reward.total or day == nil then return end
	local today = handle.roundStarsToday
	if type(today) ~= "table" or today.day ~= tostring(day) then
		today = { day = tostring(day), stars = 0 }
		handle.roundStarsToday = today
	end
	today.stars = math.min(1000000000, today.stars + math.max(0, math.floor(reward.total)))
end
function Hatching.roundStarsToday(handle, day)
	local today = handle and handle.roundStarsToday
	if type(today) ~= "table" or today.day ~= tostring(day) then return 0 end
	return today.stars
end

-- rack.fresh (PLAN-ONE-ENTRY "Revised"). Never part of valid() or RackState.read's broken rule: Fresh.read is tolerant,
-- unknown prefixes are kept, and a malformed rack (not a table) is never written over. A missing rack gets one (v 1).
local function writeFresh(state, list)
	local rack = state.rack
	if rack == nil then
		if #list > 0 then state.rack = { v = RackState.Version, fresh = list } end
		return
	end
	if type(rack) ~= "table" then return end
	local field = table.clone(rack); field.fresh = list; state.rack = field
end
-- Remove the tapped keys (`seen`, {key=true}) from the saved list. Assigns at the end, so an error changes nothing.
-- A module field so the specs can make it fail (a failed merge never fails the write that carries it).
function Hatching.mergeFresh(state, seen)
	local list = Fresh.read(state.rack)
	local left = Fresh.remove(list, seen)
	if #left ~= #list then writeFresh(state, left) end
	return true
end
-- What one write's grant made new (`before`, a Fresh.snapshot), pushed oldest-first and capped. Direct Star purchases
-- (`wearable:`) and the starter are not new finds: bought on purpose, seen at the till.
-- Test unlock (2026-11-30): the owner's /unlockall grants everything at once (TestUnlock); a test grant, not a find.
local function freshTracked(signature)
	return type(signature) == "string" and signature ~= "starter" and string.sub(signature, 1, 9) ~= "wearable:"
		and string.sub(signature, 1, 10) ~= "unlockall:"
end
local function pushFresh(state, before)
	local new = Fresh.diff(before, state)
	if #new > 0 then writeFresh(state, Fresh.push(Fresh.read(state.rack), new)) end
end
-- A wear write the player makes clears its keys in that same write (wearing it on purpose = seen, no extra write).
local function wearing(apply, keysOf)
	return function(state, c)
		local ok, why = apply(state, c)
		if ok then
			local cleared = pcall(function()
				local set = {}
				for _, key in ipairs(keysOf(c)) do set[key] = true end
				Hatching.mergeFresh(state, set)
			end)
			if not cleared then warn("Egg Drop: fresh wear clear skipped") end
		end
		return ok, why
	end
end
-- rackSeen (and a wear that needed no write): hide tapped keys in memory now, merge them into the save with the next
-- real transact, the lease renew or release. Only keys the save lists are kept, so the set stays bounded.
function Hatching.freshSeen(handle, keys)
	if type(handle) ~= "table" or type(handle.state) ~= "table" or type(keys) ~= "table" then return false end
	local listed = Fresh.set(Fresh.read(handle.state.rack))
	local seen = handle.freshSeen or {}
	local changed = false
	for i = 1, Fresh.Batch do
		local key = keys[i]
		if key == nil then break end
		if Fresh.valid(key) and listed[key] and not seen[key] then seen[key] = true; changed = true end
	end
	handle.freshSeen = seen
	return changed
end
local function seenCopy(handle)
	return if type(handle.freshSeen) == "table" and next(handle.freshSeen) ~= nil then table.clone(handle.freshSeen) else nil
end
local function seenMerged(handle, merged)
	if merged and type(handle.freshSeen) == "table" then for key in pairs(merged) do handle.freshSeen[key] = nil end end
end

local function transact(handle, signature, expectedRevision, apply, candidate, operationId, kind, digest)
	if handle.busy then return false, "Busy" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local pending = handle.pending
	if pending and pending.signature ~= signature then return false, "Pending" end
	if not pending then
		if expectedRevision ~= handle.state.revision then return false, "RevisionChanged" end
		-- Reject impossible stage/ownership/balance requests locally. The same
		-- checks run again inside UpdateAsync against its authoritative snapshot.
		local allowed, failure = apply(clone(handle.state), candidate)
		if not allowed then return false, failure end
		pending = {
			signature = signature, id = operationId or handle.adapter.guid(), revision = expectedRevision, kind=kind,
			sequence = handle.state.operationSeq + 1, apply = apply, candidate = candidate, digest = digest,
		}
		if reusedId(pending, handle.state) then return false, "OperationConflict" end
		handle.pending = pending
	end
	handle.busy = true
	local reason = "Unavailable"
	local seen, seenWritten = seenCopy(handle), nil
	-- New finds are recorded only while the daily rack is on (DailyRack's rule: off, nothing written).
	local tracking = freshTracked(pending.signature) and DailyRack.on("rack")
	-- Slice G2 (G2 rows 3, 4): read once per write, outside the callback (a retried callback acts the same)
	local growing = GrowState.on()
	local ok, record = pcall(handle.adapter.update, handle.key, function(previous)
		seenWritten = nil
		if type(previous) ~= "table" or not fenced(handle, previous.hatching, handle.adapter.now()) then
			reason = "SessionLost"; return nil
		end
		local root = clone(previous)
		local state = root.hatching
		if committed(pending,state)then return root end -- Proof precedes calendar expiry.
		if reusedId(pending,state)then reason = "OperationConflict"; return nil end
		if state.revision ~= pending.revision or state.operationSeq + 1 ~= pending.sequence then
			 reason = "RevisionChanged"; return if pending.kind=="pet"or pending.kind=="hue"or pending.kind=="material"or pending.kind=="toy"or pending.kind=="feature"or pending.kind=="pot"then root else nil
		end
		local before = { nectar = state.nectar, inventoryMask = state.inventoryMask }
		-- PLAN-ONE-ENTRY "Revised": one hook for every grant (rack eggs, gifts, the old Toy Egg, charms, the nest).
		local freshBefore = if tracking then select(2, pcall(Fresh.snapshot, state)) else nil
		local allowed, failure = pending.apply(state, pending.candidate)
		if not allowed then reason = failure; return if pending.kind=="pet"or pending.kind=="hue"or pending.kind=="material"or pending.kind=="toy"or pending.kind=="feature"or pending.kind=="pot"then root else nil end
		-- ARCH-REVIEW-TEACH 1: a lesson whose fact this write made true (a pot used, a snack fed, a ribbon won, the
		-- twelfth round) is latched in the same write, before a later one can make the fact false again.
		if TeachMarks.allows() then
			local latched = pcall(TeachMarks.latch, state)
			if not latched then warn("Egg Drop: teach latch skipped") end
		end
		-- Slice G2 (G2 row 3; GrowState.adopt): while `grow` is on, a pet this write granted (not in `before`) starts on
		-- its own Day 1 in the same write; any other pet with no `grow` entry is recorded from the save's Day 1 (code
		-- review 1). Never fails the write; off: nothing read, nothing written.
		if growing and not pcall(GrowState.adopt, state, before.inventoryMask) then warn("Egg Drop: grow adopt skipped") end
		-- `now` is read here, inside the callback, so the state-derived Discoveries
		-- (BookCatalog.stateBits) see the clock of this attempt.
		Lifetime.record(before, state, pending.signature, handle.adapter.now())
		-- rack.fresh: the taps held in memory first, then what this write made new. Never fails the write.
		if seen and pcall(Hatching.mergeFresh, state, seen) then seenWritten = seen end
		if type(freshBefore) == "table" and not pcall(pushFresh, state, freshBefore) then warn("Egg Drop: fresh push skipped") end
		-- v2 names: a level-up, a book claim or a first pet and its name pieces commit in one write.
		Hatching.catchUpNames(state)
		state.revision += 1
		state.operationSeq = pending.sequence
		state.lastOperation = { id = pending.id, sequence = pending.sequence, digest = pending.digest }
		state.lease.expiresAt = handle.adapter.now() + Hatching.LeaseSeconds
		stamp(state)
		if not valid(state)then reason="InvalidData";return previous end
		return root
	end)
	handle.busy = false
	if ok and record and record.hatching and committed(pending,record.hatching)then
		accept(handle, record)
		seenMerged(handle, seenWritten)
		handle.pending = nil
		handle.status = "Ready"
		noteRoundStars(handle, pending)
		return true, "Saved"
	end
	if ok and(pending.kind=="pet"or pending.kind=="hue"or pending.kind=="material"or pending.kind=="toy"or pending.kind=="feature"or pending.kind=="pot")and record and fenced(handle,record.hatching,handle.adapter.now())then
		-- A fenced unchanged return proves that this operation did not commit.
		-- Expired-day/revision refusals must not strand Retrying with no pending.
		accept(handle,record);handle.pending=nil;handle.status="Ready"
		return false,reason
	end
	if not ok then
		handle.status = "Retrying"
		warn("Egg Drop hatching save failed:", record)
		return false, "Retrying"
	end
	handle.pending = nil
	if reason == "SessionLost" then handle.status = "SessionLost" end
	return false, reason
end

-- Resume the saved operation without rebuilding a command, drawing another
-- candidate, or changing its revision/identity after a transient store error.
function Hatching.retry(handle)
	local pending = handle.pending
	if not pending then return false, "NoPending" end
	if pending.phase=="reserve"then return Hatching.reserveHue(handle,pending.candidate)end
	if pending.phase=="materialReserve"then return Hatching.reserveMaterial(handle,pending.candidate)end
	if pending.phase=="toyReserve"or pending.phase=="featureReserve"then return Hatching.reserveItem(handle,pending.kind,pending.candidate)end
	return transact(handle, pending.signature, pending.revision, pending.apply, pending.candidate)
end

-- A durable private candidate closes the retry/reconnect RNG gap. Reservation
-- changes neither revision nor wallet; settlement alone is a visible operation.
function Hatching.resumeHueReservation(handle)
	local candidate=handle.state.hueReservation
	if not candidate then return false,"NoPending"end
	handle.pending={kind="hue",signature="hue:"..candidate.quote.id,id=candidate.operationId,sequence=candidate.sequence,
		revision=handle.state.revision,apply=HueState.apply,candidate=clone(candidate)}
	handle.status="Retrying"
	return Hatching.retry(handle)
end
function Hatching.reserveHue(handle,candidate)
	if handle.busy then return false,"Busy"end
	-- Live lookBuy checks (switch, policy, pool) run here, at reserve time only (plan R4).
	local context=if candidate.quote.action=="lookBuy"then lookContext(handle)else nil
	handle.busy=true
	local reason="Unavailable"
	local ok,record=pcall(handle.adapter.update,handle.key,function(previous)
		if type(previous)~="table"or not fenced(handle,previous.hatching,handle.adapter.now())then reason="SessionLost";return nil end
		local root=clone(previous);local state=root.hatching
		local receipt,same=HueState.find(state,candidate.quote)
		if receipt then reason=if same then "AlreadySaved"else "OperationConflict";return root end
		if state.hueReservation then
			if not HueState.same(state.hueReservation,candidate)then reason="PurchasePending"end
			return root
		end
		if state.revision~=candidate.quote.revision or state.operationSeq+1~=candidate.sequence then reason="RevisionChanged";return root end
		local allowed,why=HueState.purchaseEligibility(state,candidate.quote,context);if not allowed then reason=why;return root end
		state.hueReservation=clone(candidate);stamp(state)
		-- Never write a reservation this build could not load again.
		if not valid(state)then reason="InvalidData";return previous end
		return root
	end)
	handle.busy=false
	if not ok then handle.status="Retrying";warn("Egg Drop Hue reservation failed:",record);return false,"Retrying"end
	if not record or not record.hatching or not fenced(handle,record.hatching,handle.adapter.now())then
		handle.pending=nil;handle.status="SessionLost";return false,"SessionLost"
	end
	accept(handle,record)
	if HueState.proof(handle.state,candidate)then handle.pending=nil;handle.status="Ready";return true,"AlreadySaved"end
	if not HueState.same(handle.state.hueReservation,candidate)then handle.pending=nil;handle.status="Ready";return false,reason end
	handle.pending.phase=nil;handle.pending.revision=handle.state.revision
	return Hatching.retry(handle)
end

function Hatching.hueCommand(handle,action,value,revision)
	local quote=HueState.quote(action,value,revision)
	if not quote then return false,"InvalidHue"end
	if handle.status~="Ready"and handle.status~="Retrying"then return false,handle.status end
	if handle.pending and handle.pending.kind=="hue"and handle.pending.candidate.quote.id==quote.id
		and not HueState.same(handle.pending.candidate.quote,quote)then return false,"OperationConflict"end
	if handle.busy then return false,"Busy"end
	local receipt,same=HueState.find(handle.state,quote)
	if receipt then
		if not same then return false,"OperationConflict"end
		return true,"AlreadySaved",HueState.publicReceipt(receipt)
	end
	local signature="hue:"..quote.id
	local candidate=handle.pending and handle.pending.candidate
	if not handle.pending then
		if revision~=handle.state.revision then return false,"RevisionChanged"end
		if quote.catalogVersion==nil then return false,"LegacyPurchaseClosed"end
		-- v1 launch: the Hue Egg is retired (the Customization Egg sells hue jars). A new hueBuy
		-- is closed; a saved hueBuy receipt still replays above (HueState.find) and a reservation
		-- already in flight still settles (the pending branches below), so old saves keep working.
		-- `handle.hueBuyFixture` is spec-only (never set from a request), like `lookAvailable`: the
		-- old-receipt specs make a real hueBuy receipt through it.
		if action=="hueBuy"and handle.hueBuyFixture~=true then return false,"LegacyPurchaseClosed"end
		candidate={quote=clone(quote),operationId=handle.adapter.guid(),sequence=handle.state.operationSeq+1}
		if action=="hueBuy"or action=="lookBuy"then
			if action=="lookBuy"then
				-- Customization Egg: a stale pool version is closed; the switch, policy, price and
				-- bound pool are checked against this handle (NotReady, PolicyChanged, PoolChanged).
				if quote.poolVersion~=LookEgg.PoolVersion then return false,"LegacyPurchaseClosed"end
				-- The colour system (DailyRack "colours", architect review 7): the Paint Egg is the rack egg "paint", so a new
				-- lookBuy is NotReady. A saved receipt still replays (HueState.find above) and a reservation already in
				-- flight still settles (the pending branches below).
				if DailyRack.on("colours")then return false,"NotReady"end
				-- The daily splash (DailyRack "lookdaily", ARCH-REVIEW-ROTATION 7): the day the client showed rides beside the
				-- quote (`lookDay`) and must be today, else PoolChanged with no charge; the roll uses that day's table. No pity
				-- ("looknopity"): never a guaranteed charm (misses still count, capped at MissesLimit). PoolVersion stays 1.
				local options={}
				if DailyRack.on("lookdaily")then
					local day=DailyRack.dayArg(type(value)=="table"and value.lookDay or nil)
					if day==nil or day~=DailyRack.today(handle.adapter.now())then return false,"PoolChanged"end
					options.day=day
				end
				options.noPity=DailyRack.on("looknopity")
				local allowed,why=HueState.purchaseEligibility(handle.state,quote,lookContext(handle));if not allowed then return false,why end
				candidate.itemId=if quote.selectionMode=="fixed"then quote.fixedItemId else LookEgg.roll(handle.adapter.random(),quote.missingCharms,quote.charmMisses,options)
			else
				local allowed,why=HueState.purchaseEligibility(handle.state);if not allowed then return false,why end
				candidate.itemId=if isRestricted(handle)then HueCatalog.fixedNext(handle.state.hueInventory)else HueCatalog.roll(handle.adapter.random())
			end
			if not candidate.itemId then return false,"InvalidRoll"end
			handle.pending={kind="hue",signature=signature,id=candidate.operationId,sequence=candidate.sequence,revision=revision,apply=HueState.apply,candidate=candidate,phase="reserve"}
			local ok,why=Hatching.reserveHue(handle,candidate)
			local saved=if ok then HueState.find(handle.state,quote)else nil
			return ok,why,if saved then HueState.publicReceipt(saved)else nil
		end
	elseif handle.pending.signature~=signature then return false,"Pending"
	elseif handle.pending.phase=="reserve"then
		local ok,why=Hatching.reserveHue(handle,candidate);local saved=if ok then HueState.find(handle.state,quote)else nil
		return ok,why,if saved then HueState.publicReceipt(saved)else nil
	end
	local ok,reason=transact(handle,signature,revision,HueState.apply,candidate,if not handle.pending then candidate.operationId else nil,"hue")
	local result=if ok then HueState.find(handle.state,quote)else nil
	return ok,reason,if result then HueState.publicReceipt(result)else nil
end

function Hatching.resumeMaterialReservation(handle)
 local candidate=handle.state.materialReservation;if not candidate then return false,"NoPending"end
 handle.pending={kind="material",signature="material:"..candidate.quote.id,id=candidate.operationId,sequence=candidate.sequence,
  revision=handle.state.revision,apply=MaterialState.apply,candidate=clone(candidate)}
 handle.status="Retrying";return Hatching.retry(handle)
end
function Hatching.reserveMaterial(handle,candidate)
 if handle.busy then return false,"Busy"end;handle.busy=true
 local reason="Unavailable"
 local ok,record=pcall(handle.adapter.update,handle.key,function(previous)
  if type(previous)~="table"or not fenced(handle,previous.hatching,handle.adapter.now())then reason="SessionLost";return nil end
  local root=clone(previous);local state=root.hatching
  local receipt,same=MaterialState.find(state,candidate.quote)
  if receipt then reason=if same then "AlreadySaved"else "OperationConflict";return root end
  if state.materialReservation then
   if not MaterialState.same(state.materialReservation,candidate)then reason="PurchasePending"end;return root
  end
  if candidate.quote.poolVersion==4 and candidate.quote.selectionMode~=MaterialCatalog.selectionMode(handle.restricted)then reason="PolicyChanged";return root end
  if state.revision~=candidate.quote.revision or state.operationSeq+1~=candidate.sequence then reason="RevisionChanged";return root end
  local allowed,why=MaterialState.purchaseEligibility(state,candidate.quote);if not allowed then reason=why;return root end
  state.materialReservation=clone(candidate);stamp(state)
  if not valid(state)then reason="InvalidData";return previous end
  return root
 end)
 handle.busy=false
 if not ok then handle.status="Retrying";warn("Egg Drop Material reservation failed:",record);return false,"Retrying"end
 if not record or not record.hatching or not fenced(handle,record.hatching,handle.adapter.now())then handle.pending=nil;handle.status="SessionLost";return false,"SessionLost"end
 accept(handle,record)
 if MaterialState.proof(handle.state,candidate)then handle.pending=nil;handle.status="Ready";return true,"AlreadySaved"end
 if not MaterialState.same(handle.state.materialReservation,candidate)then handle.pending=nil;handle.status="Ready";return false,reason end
 handle.pending.phase=nil;handle.pending.revision=handle.state.revision;return Hatching.retry(handle)
end
function Hatching.materialCommand(handle,action,value,revision)
 local quote=MaterialState.quote(action,value,revision);if not quote then return false,"InvalidMaterial"end
 if handle.status~="Ready"and handle.status~="Retrying"then return false,handle.status end
 if handle.pending and handle.pending.kind=="material"and handle.pending.candidate.quote.id==quote.id and not MaterialState.same(handle.pending.candidate.quote,quote)then return false,"OperationConflict"end
 if handle.busy then return false,"Busy"end
 local receipt,same=MaterialState.find(handle.state,quote)
 if receipt then return if same then true else false,if same then "AlreadySaved"else "OperationConflict",if same then MaterialState.publicReceipt(receipt)else nil end
 local signature="material:"..quote.id;local candidate=handle.pending and handle.pending.candidate
 if not handle.pending then
  if revision~=handle.state.revision then return false,"RevisionChanged"end
  candidate={quote=clone(quote),operationId=handle.adapter.guid(),sequence=handle.state.operationSeq+1}
  if action=="materialBuy"then
   if quote.poolVersion~=MaterialCatalog.PoolVersion then return false,"LegacyPurchaseClosed"end
   local allowed,why=MaterialState.purchaseEligibility(handle.state,quote);if not allowed then return false,why end
   if quote.poolVersion==4 and quote.selectionMode~=MaterialCatalog.selectionMode(handle.restricted)then return false,"PolicyChanged"end
   candidate.finishId=if isRestricted(handle)then MaterialCatalog.fixedNext(quote.eligible,quote.poolVersion)else MaterialCatalog.roll(quote.eligible,handle.adapter.random(),quote.poolVersion);if not candidate.finishId then return false,"InvalidRoll"end
   handle.pending={kind="material",signature=signature,id=candidate.operationId,sequence=candidate.sequence,revision=revision,apply=MaterialState.apply,candidate=candidate,phase="materialReserve"}
   local ok,why=Hatching.reserveMaterial(handle,candidate);local saved=if ok then MaterialState.find(handle.state,quote)else nil
   return ok,why,if saved then MaterialState.publicReceipt(saved)else nil
  end
 elseif handle.pending.signature~=signature then return false,"Pending"
 elseif handle.pending.phase=="materialReserve"then
  local ok,why=Hatching.reserveMaterial(handle,candidate);local saved=if ok then MaterialState.find(handle.state,quote)else nil
  return ok,why,if saved then MaterialState.publicReceipt(saved)else nil
 end
 local ok,reason=transact(handle,signature,revision,MaterialState.apply,candidate,if not handle.pending then candidate.operationId else nil,"material")
 local saved=if ok then MaterialState.find(handle.state,quote)else nil
 return ok,reason,if saved then MaterialState.publicReceipt(saved)else nil
end

-- Paint pots (PAINT-SHINE-DRESS-PLAN): one fixed-price pot, one transact. No roll, so no reservation: the quote id,
-- the digest and the sequence prove it (PaintPotState.proof). A saved receipt replays first; a new operation checks
-- the revision and the live price; the Stars and every refusal are checked again inside UpdateAsync (apply). The
-- switch, the rate limits and Busy are the host's (PaintPotHost), after the receipt lookup.
-- Beta (38), gacha only: no request reaches this now (PaintPotHost refuses every new buy as NotSold). It stays for the
-- beta (38) receipts' proof (`committed`, kind "pot") and for the save-path and cross-version specs.
function Hatching.potCommand(handle,action,value,revision)
	local quote=PaintPots.quote(action,value,revision)
	if not quote then return false,"InvalidPot"end
	if handle.status~="Ready"and handle.status~="Retrying"then return false,handle.status end
	local receipt,same=PaintPots.find(handle.state,quote)
	if receipt then
		if same then return true,"AlreadySaved",PaintPots.publicReceipt(receipt)end
		return false,"OperationConflict"
	end
	if handle.busy then return false,"Busy"end
	local signature="pot:"..quote.id
	local pending=handle.pending
	local candidate
	if pending and pending.signature==signature then
		if pending.digest~=PaintPots.digest(quote)then return false,"OperationConflict"end
		candidate=pending.candidate
	elseif pending then return false,"Pending"
	else
		if revision~=handle.state.revision then return false,"RevisionChanged"end
		if quote.price~=PaintPotCatalog.Price then return false,"PriceChanged"end
		candidate={quote=clone(quote),operationId=handle.adapter.guid(),sequence=handle.state.operationSeq+1,digest=PaintPots.digest(quote)}
	end
	local ok,reason=transact(handle,signature,revision,PaintPots.apply,candidate,if pending then nil else candidate.operationId,"pot",candidate.digest)
	local saved=if ok then PaintPots.find(handle.state,quote)else nil
	return ok,reason,if saved then PaintPots.publicReceipt(saved)else nil
end

-- These two bounded item families share the existing root writer and fence.
local itemStates={toy=ToyState,feature=FeatureState}
local itemCatalogs={toy=ToyCatalog,feature=FeatureCatalog}
function Hatching.resumeItemReservation(handle,kind)
 local api=itemStates[kind];local candidate=handle.state[kind.."Reservation"]
 if not api or not candidate then return false,"NoPending"end
 handle.pending={kind=kind,signature=kind..":"..candidate.quote.id,id=candidate.operationId,sequence=candidate.sequence,
  revision=handle.state.revision,apply=api.apply,candidate=clone(candidate)}
 handle.status="Retrying";return Hatching.retry(handle)
end
function Hatching.reserveItem(handle,kind,candidate)
 local api=itemStates[kind];local key=kind.."Reservation"
 if handle.busy then return false,"Busy"end;handle.busy=true
 local reason="Unavailable"
 local ok,record=pcall(handle.adapter.update,handle.key,function(previous)
  if type(previous)~="table"or not fenced(handle,previous.hatching,handle.adapter.now())then reason="SessionLost";return nil end
  local root=clone(previous);local state=root.hatching
  local receipt,same=api.find(state,candidate.quote)
  if receipt then reason=if same then "AlreadySaved"else "OperationConflict";return root end
  if state[key]then if not api.same(state[key],candidate)then reason="PurchasePending"end;return root end
  if state.revision~=candidate.quote.revision or state.operationSeq+1~=candidate.sequence then reason="RevisionChanged";return root end
  local allowed,why=api.purchaseEligibility(state,candidate.quote);if not allowed then reason=why;return root end
  state[key]=clone(candidate);stamp(state)
  if not valid(state)then reason="InvalidData";return previous end
  return root
 end)
 handle.busy=false
 if not ok then handle.status="Retrying";warn("Egg Drop item reservation failed:",record);return false,"Retrying"end
 if not record or not record.hatching or not fenced(handle,record.hatching,handle.adapter.now())then handle.pending=nil;handle.status="SessionLost";return false,"SessionLost"end
 accept(handle,record)
 if api.proof(handle.state,candidate)then handle.pending=nil;handle.status="Ready";return true,"AlreadySaved"end
 if not api.same(handle.state[key],candidate)then handle.pending=nil;handle.status="Ready";return false,reason end
 handle.pending.phase=nil;handle.pending.revision=handle.state.revision;return Hatching.retry(handle)
end
local function itemCommand(handle,kind,action,value,revision)
 local api,catalog=itemStates[kind],itemCatalogs[kind]
 local quote=api.quote(action,value,revision);if not quote then return false,if kind=="toy"then "InvalidToy"else "InvalidFeature"end
 if handle.status~="Ready"and handle.status~="Retrying"then return false,handle.status end
 if handle.pending and handle.pending.kind==kind and handle.pending.candidate.quote.id==quote.id and not api.same(handle.pending.candidate.quote,quote)then return false,"OperationConflict"end
 if handle.busy then return false,"Busy"end
 local receipt,same=api.find(handle.state,quote)
 if receipt then return same,if same then "AlreadySaved"else "OperationConflict",if same then api.publicReceipt(receipt)else nil end
 local signature=kind..":"..quote.id;local candidate=handle.pending and handle.pending.candidate
 if not handle.pending then
  if revision~=handle.state.revision then return false,"RevisionChanged"end
  candidate={quote=clone(quote),operationId=handle.adapter.guid(),sequence=handle.state.operationSeq+1}
  if action==kind.."Buy"then
   -- Slice D: a new Toy Egg purchase must quote the current pool (a stale client still on an
   -- older pool is refused, like materialBuy). A reservation made before the pool bump
   -- resumes above and settles on the pool it was quoted from.
   if kind=="toy"and quote.poolVersion~=catalog.PoolVersion then return false,"LegacyPurchaseClosed"end
   -- Beta 54 note 5 (architect review 1): while the Toy Egg is daily (toy_daily) a NEW flat Toy Egg purchase is closed;
   -- a receipt replay (above) and a reservation already made (the pending branch below, resumed at load) still finish.
   if kind=="toy"and DailyRack.on("toydaily")then return false,"LegacyPurchaseClosed"end
   local allowed,why=api.purchaseEligibility(handle.state,quote);if not allowed then return false,why end
   local awarded
   if isRestricted(handle)and kind=="toy"then awarded=catalog.fixedNext(quote.eligible)
   elseif isRestricted(handle)then awarded=catalog.fixedNext(handle.state.featureStock)
   elseif kind=="toy"then awarded=catalog.roll(quote.eligible,handle.adapter.random())
   else awarded=catalog.roll(handle.adapter.random())end
   if not awarded then return false,"InvalidRoll"end
   candidate[if kind=="toy"then "toyId"else "featureId"]=awarded
   handle.pending={kind=kind,signature=signature,id=candidate.operationId,sequence=candidate.sequence,revision=revision,apply=api.apply,candidate=candidate,phase=kind.."Reserve"}
   local ok,why=Hatching.reserveItem(handle,kind,candidate);local saved=if ok then api.find(handle.state,quote)else nil
   return ok,why,if saved then api.publicReceipt(saved)else nil
  end
 elseif handle.pending.signature~=signature then return false,"Pending"
 elseif handle.pending.phase==kind.."Reserve"then
  local ok,why=Hatching.reserveItem(handle,kind,candidate);local saved=if ok then api.find(handle.state,quote)else nil
  return ok,why,if saved then api.publicReceipt(saved)else nil
 end
 -- PLAN-ONE-ENTRY "Revised": choosing a toy (toyEquip) clears its key in that write.
 local apply=if kind=="toy"and action=="toyEquip"then wearing(api.apply,function(c)return {Fresh.toy(c.quote.toyId)}end)else api.apply
 local ok,reason=transact(handle,signature,revision,apply,candidate,if not handle.pending then candidate.operationId else nil,kind)
 if not ok and reason=="NoChange"and kind=="toy"and action=="toyEquip"then Hatching.freshSeen(handle,{Fresh.toy(quote.toyId)})end
 local saved=if ok then api.find(handle.state,quote)else nil
 return ok,reason,if saved then api.publicReceipt(saved)else nil
end
function Hatching.toyCommand(handle,action,value,revision)return itemCommand(handle,"toy",action,value,revision)end
function Hatching.featureCommand(handle,action,value,revision)return itemCommand(handle,"feature",action,value,revision)end

function Hatching.petCandidate(handle,leaseId,petId)
	return table.freeze({id=handle.adapter.guid(),day=dayOf(handle.adapter.now()),petId=petId,leaseId=leaseId,sequence=handle.state.operationSeq+1})
end
function Hatching.awardPet(handle,candidate)
	if type(candidate)~="table"then return false,"InvalidPetAward"end
	for key in pairs(candidate)do if key~="id"and key~="day"and key~="petId"and key~="leaseId"and key~="sequence"then return false,"InvalidPetAward"end end
	if type(candidate.id)~="string"or #candidate.id<1 or #candidate.id>100 or not canonicalDay(candidate.day)
		or not integer(candidate.sequence)or candidate.sequence<1
		or not Pets.byId[candidate.petId]or type(candidate.leaseId)~="string"or #candidate.leaseId<1 or #candidate.leaseId>100 then return false,"InvalidPetAward"end
	local receipt=handle.state.lastPetAward
	if receipt and receipt.id==candidate.id and receipt.sequence==candidate.sequence and receipt.day==candidate.day and receipt.petId==candidate.petId then return true,"AlreadySaved"end
	if candidate.sequence~=handle.state.operationSeq+1 then return false,"StalePetAward"end
	-- G2: the first-hello switch is read once here, after the key check, and frozen with the candidate (a retry
	-- resumes the pending candidate, so it pays the same way).
	local fixed=clone(candidate)
	fixed.hello=FeatureFlags.FirstHelloBonus==true and handle.adapter.firstHello==true
	-- Retention slice 4: the R5 arm the hello picks, frozen with the candidate as the hello (a retry picks the same)
	fixed.order3=Onboard.order3On()
	fixed.arm=if fixed.order3 then Onboard.pickArm(handle.userId,Onboard.order4Share())else nil
	fixed=table.freeze(fixed)
	return transact(handle,"pet:"..fixed.id,handle.state.revision,function(state,captured)
		local current=dayOf(handle.adapter.now())
		if captured.day~=current then return false,"ExpiredDay"end
		if tonumber(current)<tonumber(state.petDay)then return false,"ClockRollback"end
		if state.lastHatch then return false,"RevealPending"end
		if not Catalog.isOwned(state.inventoryMask,captured.petId)then return false,"PetChanged"end
		local count=if tonumber(current)>tonumber(state.petDay)then 0 else state.petCount
		if count>=Hatching.PetDailyCap then return false,"PetCap"end
		-- G2: the first hello is read from this snapshot BEFORE lastPetAward (its "never petted" marker) is written.
		local hello=if captured.hello and FirstHello.due(state)then FirstHello.Bonus else 0
		if state.nectar+1+hello>1000000000 then hello=0 end -- never refuse the pet itself for the hello
		if state.nectar+1>1000000000 then return false,"BalanceLimit"end
		if hello>0 then FirstHello.apply(state)end
		-- slice 4: the arm, read before lastPetAward (the hello's marker) is written; never switched once saved
		local arm=Onboard.armAt(state,true,captured.order3,captured.arm)
		if arm then state.onboardArm=arm end
		state.nectar+=1+hello;state.petDay=current;state.petCount=count+1
		state.lastPetAward={id=captured.id,sequence=state.operationSeq+1,day=current,petId=captured.petId,hello=if hello>0 then hello else nil}
		-- Bond (slice F): +1 XP per paid pet, so at most PetDailyCap a day. Never fails.
		Bond.add(state,captured.petId,Bond.XP.pet)
		-- v2 S2: Heart for an accepted petting pulse (already capped by PetDailyCap).
		Stats.grant(state,captured.petId,"heart",StatXP.pet,current)
		return true
	end,fixed,fixed.id,"pet")
end

function Hatching.command(handle, action, value, expectedRevision)
	local dailyPet = if action == "daily" then statPet(handle) else nil
	if type(action) ~= "string" or type(value) ~= "string" or #value > 100
		or not integer(expectedRevision) then return false, "InvalidCommand" end
	local signature = action .. ":" .. value .. ":" .. expectedRevision
	local candidate = handle.pending and handle.pending.candidate
	-- Slice 6 (architect review 2): the stamp freezes Onboard `days` in its candidate (the record and stamp seven's Paint Egg).
	if action == "daily" and not handle.pending then candidate = table.freeze({ days = Onboard.on("days") }) end
	if action == "hatch" and not handle.pending then
		local recipe = Catalog.ById[value]
		if not recipe then return false, "UnknownEgg" end
		if recipe.retired then return false,"RetiredEgg"end
		if handle.busy then return false, "Busy" end
		if handle.status ~= "Ready" then return false, handle.status end
		if expectedRevision ~= handle.state.revision then return false, "RevisionChanged" end
		if handle.state.lastHatch or Guard.other(handle.state,"companion") then return false, "RevealPending" end
		if not Catalog.isOwned(handle.state.inventoryMask, "pip") then return false, "MeetPipFirst" end
		if handle.state.nectar < recipe.cost then return false, "NeedNectar" end
		-- Restricted players draw no random number: the pet is the recipe's fixed next one.
		if isRestricted(handle) then
			candidate = { id = handle.adapter.guid(), unit = 0, fixed = true }
		else
			candidate = { id = handle.adapter.guid(), unit = handle.adapter.random() }
		end
	end
	return transact(handle, signature, expectedRevision, function(state, choice)
		if action == "ack" then
			if Guard.other(state,"companion")then return false,"RevealPending"end
			if not state.lastHatch or state.lastHatch.id ~= value then return false, "HatchChanged" end
			state.lastHatch = nil
			return true
		elseif action == "daily" then
			local day = dayOf(handle.adapter.now())
			if value ~= day then return false, "DayChanged" end
			if tonumber(state.dailyClaimDay) >= tonumber(day) then return false, "DailyClaimed" end
			-- The daily gift is the stamp card: one stamp a day, paying the reward of the
			-- stamp being added (4,4,5,5,6,6,12 by stamps % 7). The count never resets.
			local stamps = state.stamps or 0
			local reward = StampCard.reward(stamps)
			if state.nectar + reward > 1000000000 then return false, "BalanceLimit" end
			if stamps >= Lifetime.Cap then return false, "StampLimit" end
			state.nectar += reward
			state.stamps = stamps + 1
			state.dailyClaimDay = day
			-- v2 S2: Smarts for the stamp, to the pet that is out.
			if dailyPet then Stats.grant(state, dailyPet, "smarts", StatXP.stamp, day) end
			-- Days together (slice 6): the one ensure both writers use, then stamp seven's Paint Egg (day 7's bit).
			if type(choice) == "table" and choice.days == true then
				DaysState.ensure(state, day, stamps)
				DaysState.creditStamp(state, state.stamps, day)
			end
			return true
		elseif action == "hatch" then
			local recipe = Catalog.ById[value]
			if not recipe then return false, "UnknownEgg" end
			if recipe.retired then return false,"RetiredEgg"end
			if state.lastHatch or Guard.other(state,"companion") then return false, "RevealPending" end
			if not Catalog.isOwned(state.inventoryMask, "pip") then return false, "MeetPipFirst" end
			if state.nectar < recipe.cost then return false, "NeedNectar" end
			local petId = if choice.fixed then Catalog.fixedNext(value, state.inventoryMask) else Catalog.roll(value, state.misses, choice.unit)
			if not petId then return false, "UnknownEgg" end
			local pet = Pets.byId[petId]
			local family = Catalog.family(petId)
			local duplicate = Catalog.isOwned(state.inventoryMask, petId)
			local previousRank = Mastery.rank(state.mastery[family], state.masteryChallenges[family])
			-- A duplicate refunds half its price so every paid outcome gives something
			-- (Roblox paid-random-items policy). Frozen legacy marks remain intact.
			local refund = if duplicate then math.floor(recipe.cost * Catalog.DuplicateRefund) else 0
			state.nectar += refund - recipe.cost
			state.inventoryMask = bit32.bor(state.inventoryMask, Catalog.bit(petId))
			-- Preserve earned protection while the active pool has no rare outcomes.
			if Catalog.hasRarePool(value)then state.misses = if pet.trial then 0 else math.min(7, state.misses + 1)end
			state.lastHatch = { id = choice.id, petId = petId, duplicate = duplicate, refund = refund,
				family = family, mastery = state.mastery[family], rare = pet.trial ~= nil, recipe = value,
				masteryRank = Mastery.rank(state.mastery[family], state.masteryChallenges[family]),
				promotedTo = if Mastery.rank(state.mastery[family], state.masteryChallenges[family]) > previousRank
					then Mastery.rank(state.mastery[family], state.masteryChallenges[family]) else 0 }
			return true
		end
		return false, "UnknownAction"
	end, candidate)
end

-- `owed` (Onboard "allset2" on, read by the caller): this brand-new save is owed the welcome gift (`welcomeGift` = 0,
-- in this same write). Saves whose Bear came earlier, or with the switch off, are never owed it.
-- `giftsOwed` (Onboard "gifts" on, read by the caller): this brand-new save is owed the gift chain (`gifts.v`, in this
-- same write; GiftEggs.mark). The same rule: never an older save, never one whose Bear came with the switch off.
function Hatching.grantStarter(handle, owed, giftsOwed)
	if Catalog.isOwned(handle.state.inventoryMask, "pip") then return true, "AlreadyOwned" end
	return transact(handle, "starter", handle.state.revision, function(state, candidate)
		if Catalog.isOwned(state.inventoryMask, "pip") then return true end
		if state.lastHatch or Guard.other(state,"companion")then return false, "RevealPending" end
		-- The Welcome round is the first Stars round (onboarding v1): its Stars arrive with
		-- the Bear, in this same transaction, so they cannot be missed or paid twice.
		local stars = Coach.WelcomeStars
		if state.nectar + stars > 1000000000 then stars = 0 end
		state.nectar += stars
		state.inventoryMask = bit32.bor(state.inventoryMask, Catalog.bit("pip"))
		state.lastHatch = { id = candidate.id, petId = "pip", duplicate = false,
			family = "pip", mastery = state.mastery.pip, rare = false, starter = true, stars = stars }
		if candidate.welcome then WelcomeGift.mark(state) end
		if candidate.gifts then GiftEggs.mark(state) end
		return true
	end, { id = handle.adapter.guid(), welcome = owed == true, gifts = giftsOwed == true })
end

-- The welcome gift (ONBOARDING-V3-BRIEF section 3; Spencer 2026-11-27): +WelcomeGift.Bonus Stars once per save, ever,
-- when "You're all set!" is truly done in the save. ctx = {nest (false: the nest is off in this world), mask (coach
-- bits the board holds but has not saved yet)}, frozen into the candidate so a retry pays the same way.
-- Exactly once: the field is the receipt. It is read and set to the Stars paid inside the same UpdateAsync, so a
-- replayed request, a retry after a store error (the pending operation resumes, and committed() proves an ambiguous
-- write), a rejoin or a second server all meet `welcomeGift` > 0 and answer AlreadyGranted with nothing paid.
function Hatching.welcomeGift(handle, ctx)
	ctx = if type(ctx) == "table" then ctx else {}
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "welcomeGift"
	local resuming = handle.pending and handle.pending.signature == signature
	if not resuming and WelcomeGift.paid(handle.state) then return true, "AlreadyGranted" end
	local candidate = if resuming then handle.pending.candidate
		else table.freeze({ nest = ctx.nest ~= false, mask = Coach.mask(ctx.mask), teach = Coach.mask(ctx.teach), ended = ctx.ended == true,
			order3 = ctx.order3 == true })
	local ok, reason = transact(handle, signature, handle.state.revision, function(state, captured)
		-- Code review: never under another open reservation or reveal (the write would not validate, InvalidData, and
		-- operationSeq must not move under a saved toy or look reservation): RevealPending, which the host waits on.
		if Guard.other(state, nil) then return false, "RevealPending" end
		-- beta 44 (ARCH-REVIEW-SIMPLIFY 6): ctx.teach, the board's queued teach latches (the deck tour stands in for a round)
		-- beta 60 (Onboard `order3`): the stamp book is a fourth fact (the gift is "Tutorial complete!"'s, after it)
		local due, why = WelcomeGift.due(state, captured.nest, captured.mask, captured.teach, captured.ended, captured.order3)
		if not due then return false, why end
		if state.nectar + WelcomeGift.Bonus > 1000000000 then return false, "BalanceLimit" end
		WelcomeGift.apply(state)
		-- Onboarding guardrails (P0 5): the coach and teach bits this gift was paid on are saved with it (OR-only), so a
		-- quick leave never pays the gift and then loses the tour, All set or the tips it read.
		if (captured.mask or 0) > 0 then state.coachMask = Coach.merge(state.coachMask, captured.mask) end
		if (captured.teach or 0) > 0 then state.teachMask = TeachMarks.merge(state.teachMask, captured.teach) end
		return true
	end, candidate, nil, nil, "welcome:" .. WelcomeGift.Bonus)
	if not ok and reason == "AlreadyGranted" then return true, reason end
	return ok, reason
end

-- The gift chain's Paint and Toy Eggs (GiftEggs; ONBOARDING-FUN-PASS section 2, Onboard "gifts"). One free crank each,
-- once per save, only when its trigger is true in the save. ctx = {nest (false: the nest is off in this world), mask}.
-- -> ok, reason, record (GiftEggs.publicRecord; for AlreadyGranted, the record already saved, so an unseen reveal can
-- still show). Exactly once: the kind's record is the proof, read and written in the same UpdateAsync as the pot or
-- the toy. The candidate (its op, the roll or the fixed pick, the day) is frozen, so a retry after a store error
-- resumes it and draws the same item; an ambiguous write is proved by lastOperation (id + digest); a replay, a rejoin
-- or a second server meets the record and is AlreadyGranted with nothing written. Nothing is written under another
-- open reservation or reveal (HatchGuard: RevealPending, which the host waits on), so operationSeq never moves
-- under a saved toy or look reservation.
function Hatching.giftEgg(handle, kind, ctx)
	if type(kind) ~= "string" or not GiftEggs.Crankable[kind] then return false, "InvalidGift" end
	ctx = if type(ctx) == "table" then ctx else {}
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "gift:" .. kind
	local resuming = handle.pending and handle.pending.signature == signature
	if not resuming then
		if GiftEggs.granted(handle.state, kind) then
			return true, "AlreadyGranted", GiftEggs.publicRecord(kind, GiftEggs.record(handle.state, kind))
		end
		-- beta 61 row 2: the Paint gift is retired (GiftEggs.Retired): refused before any write; a saved one answered above
		if GiftEggs.Retired[kind] then return false, "Retired" end
		if handle.pending then return false, "Pending" end
	end
	local candidate
	if resuming then candidate = handle.pending.candidate
	else
		-- The Outfit gift (DailyRack "rack"): only while the rack is on; the order (Outfit first) is frozen with it.
		local rack = DailyRack.on("rack")
		if kind == "outfit" and not rack then return false, "NotReady" end
		local fixed = isRestricted(handle)
		candidate = table.freeze({ kind = kind, op = handle.adapter.guid(), day = dayOf(handle.adapter.now()), nest = ctx.nest ~= false,
			mask = Coach.mask(ctx.mask), fixed = fixed, unit = if fixed then nil else handle.adapter.random(),
			rack = rack, pet = if rack then (ctx.petId or statPet(handle) or "pip") else nil,
			-- beta 60 (Onboard `order3`): the first gift opens at the hello (frozen with the candidate, as the rack)
			order3 = Onboard.order3On() })
	end
	local found -- the record the authoritative snapshot already holds (a stale copy here, another server's grant)
	local ok, reason = transact(handle, signature, handle.state.revision, function(state, c)
		if Guard.other(state, nil) then return false, "RevealPending" end
		local due, why = GiftEggs.due(state, c.kind, dayOf(handle.adapter.now()), { nest = c.nest, mask = c.mask, rack = c.rack, petId = c.pet, order3 = c.order3 })
		if not due then
			if why == "AlreadyGranted" then found = GiftEggs.record(state, c.kind) end
			return false, why
		end
		local item = GiftEggs.draw(state, c)
		if not item then return false, if c.kind == "outfit" then "AllOwned" else "InvalidRoll" end
		if c.kind == "outfit" then
			-- The hat goes on the pet that is out, worn in the same write; ownership and the 128 cap are checked again.
			local granted, refusal = Wearables.grant(state, c.pet, item, true)
			if not granted then return false, refusal end
			GiftEggs.with(state, c.kind, { op = c.op, item = item, day = c.day, rev = state.revision + 1, seq = state.operationSeq + 1,
				pet = c.pet, rounds = GiftEggs.facts(state).rounds })
			return true
		end
		if c.kind == "paint" then
			if type(state.hueInventory) ~= "table" then return false, "InvalidData" end
			local before = state.hueInventory[item] or 0
			if not integer(before, HueCatalog.StackLimit) or before >= HueCatalog.StackLimit then return false, "StackLimit" end
			local stock = table.clone(state.hueInventory); stock[item] = before + 1; state.hueInventory = stock
			local bit = LookEgg.bit(item)
			local mask = if integer(state.lookFound, LookEgg.FoundLimit) then state.lookFound else 0
			if bit then state.lookFound = bit32.bor(mask, bit) end
		else
			if type(state.toyUnlocks) ~= "table" then return false, "InvalidData" end
			local unlocks = table.clone(state.toyUnlocks); unlocks[item] = true; state.toyUnlocks = unlocks
		end
		-- With the rack on, the Paint and Toy records keep the rounds they were given at (the next gift counts from them).
		GiftEggs.with(state, c.kind, { op = c.op, item = item, day = c.day, rev = state.revision + 1, seq = state.operationSeq + 1,
			rounds = if c.rack then GiftEggs.facts(state).rounds else nil })
		return true
	end, candidate, candidate.op, nil, "gift:" .. kind .. ":" .. candidate.op)
	if ok then return true, reason, GiftEggs.publicRecord(kind, GiftEggs.record(handle.state, kind)) end
	if reason == "AlreadyGranted" then
		return true, reason, GiftEggs.publicRecord(kind, found or GiftEggs.record(handle.state, kind))
	end
	return false, reason
end
-- The gift's reveal was seen ("Paint {pet}!", "Play!" or Later): `seen` goes true, never back. Idempotent: already seen
-- answers at once with no write; no record (or a broken field) is NoGift. Never under another open reveal.
function Hatching.giftSeen(handle, kind)
	if type(kind) ~= "string" or not GiftEggs.Crankable[kind] then return false, "InvalidGift" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "giftSeen:" .. kind
	local resuming = handle.pending and handle.pending.signature == signature
	local r = GiftEggs.record(handle.state, kind)
	if not resuming then
		if not r then return false, "NoGift" end
		if r.seen == true then return true, "AlreadySaved" end
		if handle.pending then return false, "Pending" end
	end
	local candidate = if resuming then handle.pending.candidate else table.freeze({ kind = kind, op = r.op })
	local ok, reason = transact(handle, signature, handle.state.revision, function(state, c)
		if Guard.other(state, nil) then return false, "RevealPending" end
		local saved = GiftEggs.record(state, c.kind)
		if not saved or saved.op ~= c.op then return false, "NoGift" end
		if saved.seen == true then return false, "AlreadySaved" end
		local copy = clone(saved); copy.seen = true
		GiftEggs.with(state, c.kind, copy)
		return true
	end, candidate, nil, nil, "giftSeen:" .. kind .. ":" .. candidate.op)
	if not ok and reason == "AlreadySaved" then return true, reason end
	return ok, reason
end
-- The gift ready now (the first of paint, toy, snack whose trigger holds and that can be delivered), or nil. The
-- Snack also needs the Stat Egg on sale, room in the pouch and a stat left to grow for the pet that is out (never
-- advertise a gift that cannot be given: architect review 5). ctx = {nest, mask, petId}.
-- The context GiftEggs.due reads for this save, as giftReady and giftsPublic build it (code review, beta 61: the Snack
-- gift's buy checked due with an empty one, so a save with no Paint record waited for the tuck and every buy was NotDue).
function Hatching.giftContext(handle, petId, nest)
	if nest == nil then nest = Onboard.on("nest") end
	-- slice 4: the orders from the one helper (Onboard.orders), order4 from the save's arm
	local order3, order4 = Onboard.orders(handle.state)
	return table.freeze({ nest = nest, rack = DailyRack.on("rack"), petId = petId or statPet(handle) or "pip", order3 = order3, order4 = order4 })
end
-- Retention slice 4 (architect review): the ONE guard context (OnboardGuard's ctx) every server site builds: the
-- LeadParked count, the guard's tick, the tour and stamp parks. held = {coach, teach, parked}: the board's queued bits.
-- order3 and order4 from the save (Onboard.orders); with order4, outfitWaiting: the Outfit gift can still come (due
-- now and not given), so the tuck's waiver clock waits for it (TuckAfter would else count the walk, crank and reveal).
function Hatching.guardContext(handle, held)
	held = if type(held) == "table" then held else {}
	local state = handle.state
	local okNest, nestOn = pcall(Onboard.on, "nest")
	local order3, order4 = Onboard.orders(state)
	local ctx = { nest = not okNest or nestOn == true, coach = held.coach, teach = held.teach, parked = held.parked, order3 = order3, order4 = order4 }
	if order4 and type(state) == "table" then
		local ok, due = pcall(function()
			return Onboard.on("gifts") and GiftEggs.due(state, "outfit", dayOf(handle.adapter.now()), { nest = ctx.nest, mask = held.coach,
				teach = held.teach, rack = DailyRack.on("rack"), petId = statPet(handle) or "pip", order3 = true }) == true
		end)
		ctx.outfitWaiting = ok and due == true
	end
	return ctx
end
function Hatching.giftReady(handle, ctx)
	ctx = if type(ctx) == "table" then ctx else {}
	local state = handle.state
	if type(state) ~= "table" then return nil end
	local today = dayOf(handle.adapter.now())
	local rack = DailyRack.on("rack")
	local outPet = ctx.petId or statPet(handle) or "pip"
	local order3 = Onboard.order3On()
	for _, kind in ipairs(GiftEggs.kinds(rack)) do
		local due = GiftEggs.due(state, kind, today, { nest = ctx.nest, mask = ctx.mask, rack = rack, petId = outPet, order3 = order3 })
		if due and kind == "snack" then
			local petId = ctx.petId or statPet(handle) or "pip"
			due = StatEggCatalog.Enabled == true and #StatEggs.pouch(state) < StatEggCatalog.PouchSize
				and Catalog.isOwned(state.inventoryMask, petId) and #StatEggs.eligible(state, petId) > 0
		end
		if due then return kind end
	end
	return nil
end
-- What the owner's client sees (only while Onboard "gifts" is on): owed, which kinds are granted, the one ready now,
-- an unseen Paint or Toy record (its reveal replays) and the Snack record.
function Hatching.giftsPublic(handle, ctx)
	local state = handle.state
	local view = GiftEggs.read(state)
	local granted = {}
	local rack = DailyRack.on("rack")
	for _, kind in ipairs(GiftEggs.kinds(rack)) do granted[kind] = GiftEggs.granted(state, kind) end
	local unseenKind, unseen = GiftEggs.unseen(state, rack)
	local public = { owed = view.owed, granted = granted, fetch = view.fetch, ready = if view.owed then Hatching.giftReady(handle, ctx) else nil,
		unseen = if unseenKind then GiftEggs.publicRecord(unseenKind, unseen) else nil,
		snack = GiftEggs.publicRecord("snack", GiftEggs.record(state, "snack")) }
	-- The rack on: the Outfit gift's hat for the pet that is out ("A gift: Pom Beanie, 100%"), nil once given or none left.
	if rack and not granted.outfit then
		public.outfit = GiftEggs.outfitItem(state, ctx.petId or statPet(handle) or "pip")
	end
	return public
end

-- The Outfit Egg (DailyRack "rack"; ROTATION-BRIEF 5, ARCH-REVIEW-ROTATION 1-3). Paid (DailyRack.Price Stars) and
-- repeatable, so idempotent by the client's request id: signature `rack:<id>`, the id saved in `rack.ops` with the
-- write. request = {requestId, petId, day, price, mode, poolKey, equip?}: what the player saw. Before the first attempt
-- the day is compared with the server's (DayChanged), the price (PriceChanged), the policy (PolicyChanged: restricted
-- players see `fixed`) and, through the clone check, the pool (PoolChanged): each answers with no charge and the host
-- publishes a fresh snapshot. A retry after a store error resumes the frozen candidate (its day and unit), so it can
-- never roll again or charge twice. Inside UpdateAsync: RackState.apply's rules (Guard.other, a broken field, the op
-- already saved, ownership, the bound pool, RackDone, ClosetFull at 128, Stars). -> ok, reason, record (RackState.publicLast).
-- AlreadySaved (a replay) answers true with the saved record when it was the last one.
-- Beta 54 note 5: `egg` may also be "toy" (the daily Toy Egg, switch toy_daily, the Toy Egg's price).
-- Slice 2 (ROTATION-2-BRIEF, ARCH-REVIEW-ROTATION-2 5): `egg` is "outfit", "toycolour" or "deck" (RackState.Eggs), each
-- with its own price and switch (rack, rack_toys, rack_deck), the same request shape and one shared write; `petId` is
-- the pet that is out for the toy and deck eggs (saved in `last.pet`). The outfit candidate freezes rack_wings.
-- Weekly Daily egg: request.free == true is the free mode (a banked Daily egg): only for egg "paint" at price 0 (else
-- InvalidRack), refused NotReady while FeatureFlags.DeckDailyEgg is off; `free` is frozen in the candidate and bound in
-- the digest. RackState.apply spends the bank instead of Stars (NoFreeEgg when none). An older server answers the price-0
-- request PriceChanged and charges nothing.
-- The Pal Egg: `egg` "pal" (RackState.Eggs.pal, switch pals): the price is this save's (PalEgg.price: 0 for the first), read
-- here and again inside the write; `petId` is "pip" (always owned); the record's item is the pal's account id.
-- frozen (optional, server-side only, slice R1): {glimmer} read once by the caller, so the announce's odds read
-- (HatchAnnounceHost.rackBefore) and this candidate see one rack_glimmer value; nil reads the switch here.
function Hatching.rackEgg(handle, egg, request, frozen)
	if type(egg) ~= "string" or RackState.Eggs[egg] == nil or type(request) ~= "table" then return false, "InvalidRack" end
	local op, petId, price, mode, poolKey = request.requestId, request.petId, request.price, request.mode, request.poolKey
	local day = DailyRack.dayArg(request.day)
	if not RackState.opaque(op) or type(petId) ~= "string" or #petId < 1 or #petId > 32 or day == nil
		or type(price) ~= "number" or (mode ~= "random" and mode ~= "fixed") or type(poolKey) ~= "string" or #poolKey > 32 then
		return false, "InvalidRack"
	end
	local free = request.free == true
	-- Slice 6: bank "days" (Days together's banked eggs: the Toy Egg and the Paint Egg); none = the weekly Daily egg.
	-- Slice 10: bank "friend" (banked Friend Eggs, InviteState): the Outfit Egg only. Live v1211 refuses it InvalidRack.
	local bank = if free and (request.bank == "days" or request.bank == "friend") then request.bank else nil
	if free and (price ~= 0 or (bank == nil and egg ~= "paint") or (bank == "days" and not DaysState.Banks[egg])
		or (bank == "friend" and egg ~= "outfit")) then return false, "InvalidRack" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "rack:" .. op
	local resuming = handle.pending and handle.pending.signature == signature
	local candidate
	if resuming then candidate = handle.pending.candidate
	else
		local saved = RackState.find(handle.state, op)
		if saved then return true, "AlreadySaved", RackState.publicLast(if type(saved) == "table" then saved else nil) end
		if handle.pending then return false, "Pending" end
		if not DailyRack.on(RackState.switch(egg)) then return false, "NotReady" end
		-- Beta 54 note 5 (architect review 1): the Toy Colour Egg folds into the daily Toy Egg; a new request is refused
		-- (no charge) while toy_daily is on, a saved one (RackState.find above) or a resumed one still answers.
		if egg == "toycolour" and DailyRack.on("toydaily") then return false, "NotReady" end
		-- The Pal Egg opens once the Welcome round is done and a pal's art is in this place (the snapshot's own rule)
		if egg == "pal" and not PalEggState.open(handle.state) then return false, "NotReady" end
		if free and bank == nil and not DailyEgg.on() then return false, "NotReady" end
		if bank == "days" and not Onboard.on("days") and not DaysState.canSpend(handle.state, egg) then return false, "NotReady" end
		-- slice 10: a banked Friend Egg stays spendable with `invitereward` off (never stranded); none banked: NotReady
		if bank == "friend" and not Onboard.on("invitereward") and not require(script.Parent.InviteState).canSpend(handle.state) then return false, "NotReady" end
		if day ~= DailyRack.today(handle.adapter.now()) then return false, "DayChanged" end
		if not free and price ~= RackState.price(egg, handle.state) then return false, "PriceChanged" end
		local current = RackState.selectionMode(handle.restricted)
		if mode ~= current then return false, "PolicyChanged" end
		candidate = table.freeze({ op = op, egg = egg, petId = petId, day = day, price = price, mode = mode, poolKey = poolKey,
			equip = request.equip == true, unit = if mode == "random" then handle.adapter.random() else nil,
			wings = if egg == "outfit" and DailyRack.on("wings") then true else nil, free = if free then true else nil, bank = bank,
			glimmer = if egg ~= "paint" then nil
				elseif type(frozen) == "table" then (if frozen.glimmer == true then true else nil)
				elseif DailyRack.on("glimmer") then true else nil }) -- slice R1: frozen for the view and roll
	end
	local digest = "rack:" .. egg .. ":" .. candidate.petId .. ":" .. candidate.day .. ":" .. candidate.price .. ":" .. candidate.mode .. ":" .. candidate.poolKey
		.. (if candidate.free then ":free" .. (if candidate.bank then ":" .. candidate.bank else "") else "")
	local ok, reason = transact(handle, signature, handle.state.revision, RackState.apply, candidate, candidate.op, nil, digest)
	if ok then return true, reason, RackState.publicLast(RackState.read(handle.state).last) end
	if reason == "AlreadySaved" then
		local saved = RackState.find(handle.state, candidate.op)
		return true, reason, RackState.publicLast(if type(saved) == "table" then saved else nil)
	end
	return false, reason
end
-- The keys a toy colour pick clears (PLAN-ONE-ENTRY "Revised": wearing it = seen): the toy and, unless "none", the colour.
local function toyWearKeys(c)
	local keys = { Fresh.toy(c.toyId) }
	if c.skinId ~= "none" then table.insert(keys, Fresh.toySkin(c.skinId)) end
	return keys
end
-- paintWear's keys: an owned colour on main/secondary (paint:), an owned finish (mat:); "original", "standard", "none" none.
local function paintWearKeys(c)
	if c.id == "none" or c.id == "original" or c.id == "standard" then return {} end
	return { if c.channel == "mat" then Fresh.mat(c.id) else Fresh.paint(c.id) }
end
-- toySkinWear (DailyRack "toys"; ROTATION-2-BRIEF 1): wear an owned colour on an unlocked toy, or skinId "none" for the
-- original colour. One write, idempotent by the client's operation id (signature `toyskin:<id>`, digest binds toy and
-- skin); an unchanged choice is NoChange (a success, no write). RackState.applyToyWear's refusals: RackBroken (a
-- malformed rack or rack.toy, never written over), LockedToy, NotOwned, InvalidSkin. Off: NotReady (rack.toy untouched).
function Hatching.toySkinWear(handle, operationId, toyId, skinId)
	if type(operationId) ~= "string" or #operationId < 1 or #operationId > 80 or type(toyId) ~= "string" or #toyId > 32
		or type(skinId) ~= "string" or #skinId > 32 then return false, "InvalidSkin" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "toyskin:" .. operationId
	local resuming = handle.pending and handle.pending.signature == signature
	if not resuming then
		if not DailyRack.on("toys") then return false, "NotReady" end
		local _, why = RackState.toyWearResult(handle.state, { toyId = toyId, skinId = skinId })
		if why == "NoChange" then Hatching.freshSeen(handle, toyWearKeys({ toyId = toyId, skinId = skinId })); return true, why end
		if why then return false, why end
	end
	local candidate = resuming and handle.pending.candidate or table.freeze({ toyId = toyId, skinId = skinId, operationId = operationId })
	if candidate.toyId ~= toyId or candidate.skinId ~= skinId then return false, "OperationConflict" end
	local digest = "toyskin:" .. candidate.toyId .. ":" .. candidate.skinId
	local ok, reason = transact(handle, signature, handle.state.revision, wearing(RackState.applyToyWear, toyWearKeys), candidate, signature, nil, digest)
	if not ok and reason == "NoChange" then Hatching.freshSeen(handle, toyWearKeys(candidate)); return true, reason end
	return ok, reason
end

-- paintWear (the colour system, DailyRack "colours"; COLOUR-SYSTEM-PLAN.md): one pick on one pet's channel, free.
-- channel "main" | "secondary" (an owned colour, "original" or "none") | "mat" (an owned finish, "standard" or "none").
-- One write, idempotent by the client's operation id (signature `paintwear:<id>`, digest binds pet, channel and id); an
-- unchanged pick is NoChange (a success, no write). PaintRackState.applyWear's refusals: RevealPending (Guard.other),
-- RackBroken (a malformed rack or rack.paint, never written over), Unowned, NotOwned, InvalidPaint. Off: NotReady.
function Hatching.paintWear(handle, operationId, petId, channel, id)
	if type(operationId) ~= "string" or #operationId < 1 or #operationId > 80 or type(petId) ~= "string" or #petId > 32
		or type(channel) ~= "string" or #channel > 16 or type(id) ~= "string" or #id > 32 then return false, "InvalidPaint" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "paintwear:" .. operationId
	local resuming = handle.pending and handle.pending.signature == signature
	if not resuming then
		if not DailyRack.on("colours") then return false, "NotReady" end
		if handle.pending then return false, "Pending" end
		local _, why = PaintRackState.wearResult(handle.state, { petId = petId, channel = channel, id = id }, RackState.broken(handle.state))
		if why == "NoChange" then Hatching.freshSeen(handle, paintWearKeys({ channel = channel, id = id })); return true, why end
		if why then return false, why end
	end
	local candidate = resuming and handle.pending.candidate or table.freeze({ petId = petId, channel = channel, id = id, operationId = operationId })
	if candidate.petId ~= petId or candidate.channel ~= channel or candidate.id ~= id then return false, "OperationConflict" end
	local digest = "paintwear:" .. candidate.petId .. ":" .. candidate.channel .. ":" .. candidate.id
	local apply = wearing(function(state, c) return PaintRackState.applyWear(state, c, RackState.broken(state)) end, paintWearKeys)
	local ok, reason = transact(handle, signature, handle.state.revision, apply, candidate, signature, nil, digest)
	if not ok and reason == "NoChange" then Hatching.freshSeen(handle, paintWearKeys(candidate)); return true, reason end
	return ok, reason
end

-- What the owner's client sees (only while DailyRack "rack" is on): RackState.public for every owned pet, `outfit`
-- the pet that is out, and the toy and deck eggs while their switches are on.
function Hatching.rackPublic(handle)
	local state = handle.state
	if type(state) ~= "table" then return nil end
	local pets = {}
	for _, pet in ipairs(Pets.active) do table.insert(pets, pet.id) end
	local public = RackState.public(state, DailyRack.today(handle.adapter.now()), isRestricted(handle), statPet(handle) or "pip", pets)
	-- NEW until tapped (PLAN-ONE-ENTRY B): the saved list, oldest first, minus the keys tapped this session.
	public.fresh = Fresh.remove(Fresh.read(state.rack), handle.freshSeen or {})
	-- The Pal Egg (pals): its view (PalEgg.view) once the Welcome round is done and a pal is ready; no key otherwise.
	if DailyRack.on("pals") and PalEggState.open(state) then
		public.pal = PalEggState.public(state, public.mode, public.broken)
	end
	return public
end

-- Earned pets (overnight 2026-11-14, slice E; SYSTEMS-SCOPE 1.3). Grants `petId` once its
-- rule is met (Blip: 7 lifetime stamps). Flag, rule and ownership are re-checked inside
-- UpdateAsync. The ownership bit is the idempotency receipt: a replayed callback, a retried
-- write or a second server all converge, and "already owned" is a success with no write.
-- Deliberately no `lastHatch`: a reveal receipt would block petting, awards and items behind
-- RevealPending until an ack. The client shows the arrival card from coach bit `petArrived`.
function Hatching.grantEarnedPet(handle, petId)
	local rule = if type(petId) == "string" then EarnedPets.Rules[petId] else nil
	if not rule or not Pets.byId[petId] then return false, "UnknownPet" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "earnedpet:" .. petId
	local resuming = handle.pending and handle.pending.signature == signature
	if not resuming and Catalog.isOwned(handle.state.inventoryMask, petId) then return true, "AlreadyOwned" end
	local candidate = if resuming then handle.pending.candidate else table.freeze({ petId = petId })
	local ok, reason = transact(handle, signature, handle.state.revision, function(state, captured)
		local need = EarnedPets.Rules[captured.petId]
		if not need or not EarnedPets.enabled(captured.petId) then return false, "Disabled" end
		if Catalog.isOwned(state.inventoryMask, captured.petId) then return false, "AlreadyOwned" end
		if (if integer(state.stamps) then state.stamps else 0) < need.stamps then return false, "NotEarned" end
		state.inventoryMask = bit32.bor(state.inventoryMask, Catalog.bit(captured.petId))
		return true
	end, candidate, nil, nil, signature)
	if not ok and reason == "AlreadyOwned" then return true, reason end
	return ok, reason
end

-- Star adoption of an earned pet (v2 Bunny, V2-PET-AND-SNACKS-SCOPE 1.7): a fixed price from
-- EarnedPets.Rules[petId].stars, never random, never Robux. Shaped like buyFaceplate: the client's
-- operation id is the idempotency key, the digest binds it to the pet and price (a reused id for
-- another pet or price is OperationConflict), and the debit and the ownership bit commit in one
-- UpdateAsync. Owning the pet already (the 7th-stamp grant won the race, or another server) is a
-- success with no charge ("AlreadyOwned"); the apply re-checks the gate, the price and the wallet.
-- A save that has earned the pet (stamps at the rule) is never charged: the adopt becomes the free
-- grant (code review 2026-11-19: the grant loop waits for a quiet window, so a paid adopt could
-- otherwise land first).
local function earnedFree(state, rule)
	return (if integer(state.stamps) then state.stamps else 0) >= rule.stamps
end
local function adoptApply(state, candidate, now)
	local rule = EarnedPets.Rules[candidate.petId]
	if not rule or type(rule.stars) ~= "number" or not EarnedPets.enabled(candidate.petId) then return false, "Disabled" end
	if Catalog.isOwned(state.inventoryMask, candidate.petId) then return false, "AlreadyOwned" end
	if earnedFree(state, rule) then return false, "EarnedFree" end
	-- Slice 6: the pal is already on its way in the Bonus Egg (a stale client never spends Stars on it). Only while the
	-- nest runs (candidate.nest: Onboard `nest` on and the nest not halted, frozen at the press).
	if candidate.nest == true and now and NestState.holdsPal(state, candidate.petId, now) then return false, "InNest" end
	if candidate.price ~= rule.stars then return false, "PriceChanged" end
	if not integer(state.nectar) or state.nectar < candidate.price then return false, "NotEnoughStars" end
	state.nectar -= candidate.price
	state.inventoryMask = bit32.bor(state.inventoryMask, Catalog.bit(candidate.petId))
	return true
end
function Hatching.adoptPet(handle, operationId, petId, price)
	if type(operationId) ~= "string" or #operationId < 1 or #operationId > 80 or type(petId) ~= "string" or #petId > 32
		or EarnedPets.Rules[petId] == nil or not Pets.byId[petId] then return false, "InvalidAdopt" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "adopt:" .. operationId
	local resuming = handle.pending and handle.pending.signature == signature
	if not resuming and Catalog.isOwned(handle.state.inventoryMask, petId) then return true, "AlreadyOwned" end
	-- Earned already: hand it over through the free grant ("EarnedFree" on success, no Stars).
	local function free()
		local ok, reason = Hatching.grantEarnedPet(handle, petId)
		if ok then return true, (if reason == "AlreadyOwned" then reason else "EarnedFree") end
		return false, reason
	end
	if not resuming and earnedFree(handle.state, EarnedPets.Rules[petId]) then return free() end
	-- Slice 6 (code review 2): the nest switch and its halt gate the pal guard; a halted or switched-off nest never blocks
	local nestOn = Onboard.on("nest") and not NestState.halted
	if not resuming and nestOn and NestState.holdsPal(handle.state, petId, handle.adapter.now()) then return false, "InNest" end
	local candidate = if resuming then handle.pending.candidate else table.freeze({ petId = petId, price = price, operationId = operationId,
		nest = if nestOn then true else nil })
	if candidate.petId ~= petId or candidate.price ~= price then return false, "OperationConflict" end
	local digest = "adopt:" .. candidate.petId .. ":" .. tostring(candidate.price)
	local ok, reason = transact(handle, signature, handle.state.revision, function(state, c)
		return adoptApply(state, c, handle.adapter.now())
	end, candidate, signature, nil, digest)
	if not ok and reason == "AlreadyOwned" then return true, reason end
	if not ok and reason == "EarnedFree" then return free() end
	return ok, reason
end

-- One-time coach cards (onboarding v1): OR `bits` into the optional `coachMask`. Already saved
-- is a success with no write. OR-only, so an ambiguous write retried later is harmless.
-- The lessons remembered (ARCH-REVIEW-TEACH): `teach` (teachMask bits) and `parked` (teachParked bits) ride the same
-- write, so the coach and teach queues cost one revision bump per quiet window. Either may be 0 or nil; all three 0 is
-- refused.
function Hatching.coachMark(handle, bits, teach, parked)
	bits = if bits == nil then 0 else bits
	teach = if teach == nil then 0 else teach
	parked = if parked == nil then 0 else parked
	if not Coach.integer(bits) or not TeachMarks.integer(teach) or not TeachMarks.integer(parked) or bits + teach + parked < 1 then return false, "InvalidCoach" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	if Coach.covers(handle.state.coachMask, bits) and TeachMarks.covers(handle.state.teachMask, teach)
		and TeachMarks.covers(handle.state.teachParked, parked) then return true, "AlreadySaved" end
	local signature = if teach == 0 and parked == 0 then "coach:" .. bits else "coach:" .. bits .. ":" .. teach .. ":" .. parked
	local pending = handle.pending
	if pending and pending.signature ~= signature then return false, "Pending" end
	-- Retention slice 4: the needHi bit is the hello too, so its write picks the R5 arm (frozen with the candidate)
	local order3 = Onboard.order3On()
	local candidate = if pending then pending.candidate else table.freeze({ bits = bits, teach = teach, parked = parked,
		order3 = order3, arm = if order3 then Onboard.pickArm(handle.userId, Onboard.order4Share()) else nil })
	return transact(handle, signature, handle.state.revision, function(state, captured)
		-- slice 4: read before the bits are merged (a save past its hello with no arm gets "order3", never a pick)
		local arm = Onboard.armAt(state, Coach.has(captured.bits or 0, "needHi"), captured.order3, captured.arm)
		if arm then state.onboardArm = arm end
		if (captured.bits or 0) > 0 then state.coachMask = Coach.merge(state.coachMask, captured.bits) end
		if (captured.teach or 0) > 0 then state.teachMask = TeachMarks.merge(state.teachMask, captured.teach) end
		if (captured.parked or 0) > 0 then state.teachParked = TeachMarks.merge(state.teachParked, captured.parked) end
		return true
	end, candidate, nil, nil, signature)
end

-- Private beta only (Spencer 2026-11-20: "give me stars to buy the bunny"): a one-time Star
-- top-up for the owner's test save. `grantId` goes in the purchase id ledger so it lands once on
-- any server, but it is not a purchase: no starter flag, no purchase count, no lastPurchase.
-- The caller gates it to the beta place and the owner; this refuses any other place too.
-- Live release (2026-11-30): dev-only, deliberately NOT on Shared.Places; it stays on the beta place (or Studio).
Hatching.BetaPlaceId = 107705084891479
function Hatching.betaGrantStars(handle, grantId, stars)
	if game.PlaceId ~= Hatching.BetaPlaceId then return false, "BetaOnly" end
	if type(grantId) ~= "string" or #grantId < 1 or #grantId > 100 then return false, "InvalidGrant" end
	if type(stars) ~= "number" or stars < 1 or stars > 100000 or stars % 1 ~= 0 then return false, "InvalidGrant" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	if Purchases.granted(handle.state, grantId) then return true, "AlreadyGranted" end
	local candidate = table.freeze({ id = grantId, stars = stars })
	return transact(handle, "beta:" .. grantId, handle.state.revision, function(state, c)
		if Purchases.granted(state, c.id) then return false, "AlreadyGranted" end
		if state.nectar + c.stars > 1000000000 then return false, "BalanceLimit" end
		local p = state.purchases or { ids = {}, total = 0 }
		p = { ids = table.clone(p.ids), starter = p.starter, total = p.total }
		table.insert(p.ids, c.id)
		while #p.ids > Purchases.Limit do table.remove(p.ids, 1) end
		state.purchases = p
		state.nectar += c.stars
		return true
	end, candidate)
end

-- Private beta and Studio only (Spencer 2026-11-21: "i have too many stars now to test need more
-- stars?"): the owner's `/stars N` chat command sets the test save's balance to N (0..100000).
-- Never on the live place: this refuses unless the place is the beta or the session is Studio.
-- Not a purchase and not a grant: no ledger entry, no Economy event.
function Hatching.betaSetStars(handle, stars)
	if game.PlaceId ~= Hatching.BetaPlaceId and not game:GetService("RunService"):IsStudio() then return false, "BetaOnly" end
	if type(stars) ~= "number" or stars < 0 or stars > 100000 or stars % 1 ~= 0 then return false, "InvalidStars" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	return transact(handle, "betaSetStars:" .. tostring(stars) .. ":" .. tostring(handle.state.revision), handle.state.revision, function(state, c)
		state.nectar = c.stars
		return true
	end, table.freeze({ stars = stars }))
end

-- Test unlock (2026-11-30). Spencer: "we should always have access to everything in testing". The owner's `/unlockall`
-- chat command grants the save every collectible this build knows (TestUnlock.apply: ball themes, faceplates, every
-- owned pet's wardrobe, colours and finishes, charms, toys and toy colours, name pieces, the Bunny), in one write.
-- Gated like betaSetStars: never on the live place; this refuses unless the place is the beta or the session is Studio
-- (`env`, specs only: {place, studio}). The owner half of the gate is the caller's (init's owner chat block, TestUnlock).
-- Not a purchase and not a grant: no ledger entry, no Economy event, no NEW marks (freshTracked).
function Hatching.betaUnlockAll(handle, env)
	if not TestUnlock.placeAllowed(env) then return false, "BetaOnly" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	return transact(handle, "unlockall:" .. tostring(handle.state.revision), handle.state.revision, function(state)
		local ok, why = TestUnlock.apply(state)
		return ok, why
	end, table.freeze({}))
end

-- Weekly Daily egg test commands (beta place or Studio, never live; the owner half is the caller's): action "week"
-- (`/dailyegg`: this week at EggDays - 1 days, `granted` cleared, today's Daily counting again) or "bank"
-- (`/dailyegg bank`: one more banked egg, up to the bank's limit). `env` as betaUnlockAll (specs only).
function Hatching.betaDailyEgg(handle, action, env)
	if not TestUnlock.placeAllowed(env) then return false, "BetaOnly" end
	if not DailyEgg.on() then return false, "NotReady" end
	if action ~= "week" and action ~= "bank" then return false, "InvalidAction" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local day = dayOf(handle.adapter.now())
	return transact(handle, "dailyegg:" .. action .. ":" .. tostring(handle.state.revision), handle.state.revision, function(state, c)
		return DailyEgg.betaApply(state, c.action, c.day)
	end, table.freeze({ action = action, day = day }))
end

-- Robux purchase grant. The purchase id is the durable idempotency key, so a
-- repeated ProcessReceipt on any server can never grant twice.
function Hatching.grantPurchase(handle, purchaseId, stars, once)
	if type(purchaseId) ~= "string" or #purchaseId < 1 or #purchaseId > 100 then return false, "InvalidPurchase" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	if Purchases.granted(handle.state, purchaseId) then return true, "AlreadyGranted" end
	local candidate = table.freeze({ purchaseId = purchaseId, stars = stars, once = once == true })
	local ok, reason = transact(handle, "purchase:" .. purchaseId, handle.state.revision, Purchases.apply, candidate, "purchase:" .. purchaseId)
	if not ok and reason == "AlreadyGranted" then return true, reason end
	return ok, reason
end

-- Weekly shelf (slice C; SYSTEMS-SCOPE 3.2). A Star purchase freezes the shelf week in its
-- candidate; the price check inside the write uses that week. If the week rolled over
-- between the request and this apply, the write is refused as ShelfChanged with no charge
-- (the client re-reads the snapshot). transact checks committed() before apply, so a write
-- that already landed still proves "Saved" after the boundary.
-- Levels matter: whether gated items are sold is frozen here too, so a purchase already in flight
-- finishes when the runtime switch goes off (a pending operation keeps this closure).
local function shelfApply(handle, apply)
	local gates = Levels.on("gates")
	return function(state, captured)
		if captured.week ~= nil and shelfWeek(handle.adapter.now()) ~= captured.week then return false, "ShelfChanged" end
		-- The same for a "This week" pick: sold in the week it was asked for, by the server's clock, or not at all.
		if captured.listWeek ~= nil and ThisWeek.week(handle.adapter.now()) ~= captured.listWeek then return false, "ShelfChanged" end
		return apply(state, captured, gates)
	end
end

-- Faceplate Star purchase. `operationId` (client-made, per press) is the
-- idempotency key: a retry of the same id resumes the same pending operation,
-- and owning the plate already is a success that never charges again.
function Hatching.buyFaceplate(handle, operationId, plateId, price)
	if type(operationId) ~= "string" or #operationId < 1 or #operationId > 80 or type(plateId) ~= "string" or #plateId > 64 then return false, "InvalidFaceplate" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "faceplate:" .. operationId
	if Faceplates.owns(handle.state, plateId) and not (handle.pending and handle.pending.signature == signature) then return true, "AlreadyOwned" end
	local candidate = handle.pending and handle.pending.signature == signature and handle.pending.candidate
		or table.freeze({ plateId = plateId, price = price, operationId = operationId, week = shelfWeek(handle.adapter.now()),
			-- Deck style as a closet (DailyRack "deck", ARCH-REVIEW-ROTATION-2 7): frozen when asked (FaceplateState.check).
			closet = if DailyRack.on("deck") then true else nil })
	if candidate.plateId ~= plateId or candidate.price ~= price then return false, "OperationConflict" end
	-- The digest binds the id to its plate and price, so a reused id for another plate (or
	-- at another price) is refused as OperationConflict instead of matching lastOperation as "Saved".
	local digest = "plate:" .. candidate.plateId .. ":" .. tostring(candidate.price)
	local ok, reason = transact(handle, signature, handle.state.revision, shelfApply(handle, Faceplates.apply), candidate, signature, nil, digest)
	if not ok and reason == "AlreadyOwned" then return true, reason end
	return ok, reason
end

-- Wearable Star purchase: fixed server price, debit and ownership in one fenced
-- transact, idempotent by the client's operation id; an owned item never charges again.
-- `equip` wears it at once in the same write.
function Hatching.buyWearable(handle, operationId, petId, itemId, price, equip)
	if type(operationId) ~= "string" or #operationId < 1 or #operationId > 80 or type(petId) ~= "string" or #petId > 32
		or type(itemId) ~= "string" or #itemId > 32 then return false, "InvalidWearable" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "wearable:" .. operationId
	local resuming = handle.pending and handle.pending.signature == signature
	if Wearables.owns(handle.state, petId, itemId) and not resuming then return true, "AlreadyOwned" end
	local candidate = resuming and handle.pending.candidate
		or table.freeze({ petId = petId, itemId = itemId, price = price, operationId = operationId, equip = equip == true,
			week = shelfWeek(handle.adapter.now()), listWeek = listWeek(itemId, handle.adapter.now()),
			-- Closet mode (DailyRack "rack"): frozen when asked, so a retry decides the same way (WearableState.check).
			closet = if DailyRack.on("rack") then true else nil })
	if candidate.petId ~= petId or candidate.itemId ~= itemId or candidate.price ~= price then return false, "OperationConflict" end
	local digest = "buy:" .. candidate.petId .. ":" .. candidate.itemId .. ":" .. tostring(candidate.price)
	local ok, reason = transact(handle, signature, handle.state.revision, shelfApply(handle, Wearables.applyBuy), candidate, signature, nil, digest)
	if not ok and reason == "AlreadyOwned" then return true, reason end
	return ok, reason
end

-- An outfit put on (PLAN-ONE-ENTRY "Revised"): its per-pet key is seen. Taking a slot off (itemId false) clears nothing.
local function outfitWearKeys(c)return if type(c.itemId) == "string" then { Fresh.outfit(c.petId, c.itemId) } else {} end
-- Equip (itemId) or take off (itemId == false) one slot. Ownership is checked
-- against the saved record; an unchanged slot is a success with no write.
function Hatching.equipWearable(handle, operationId, petId, slot, itemId)
	if type(operationId) ~= "string" or #operationId < 1 or #operationId > 80 or type(petId) ~= "string" or #petId > 32
		or type(slot) ~= "string" or #slot > 32 or (itemId ~= false and (type(itemId) ~= "string" or #itemId > 32)) then return false, "InvalidWearable" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "wear:" .. operationId
	local resuming = handle.pending and handle.pending.signature == signature
	if not resuming then
		local row, why = Wearables.equipResult(handle.state, petId, slot, itemId)
		if not row then return false, why end
		if Wearables.same(row.equipped, Wearables.equipped(handle.state, petId)) then
			Hatching.freshSeen(handle, outfitWearKeys({ petId = petId, itemId = itemId })); return true, "NoChange"
		end
	end
	local candidate = resuming and handle.pending.candidate
		or table.freeze({ petId = petId, slot = slot, itemId = itemId, operationId = operationId })
	local digest = "wear:" .. candidate.petId .. ":" .. candidate.slot .. ":" .. tostring(candidate.itemId)
	local ok, reason = transact(handle, signature, handle.state.revision, wearing(Wearables.applyEquip, outfitWearKeys), candidate, signature, nil, digest)
	if not ok and reason == "NoChange" then Hatching.freshSeen(handle, outfitWearKeys(candidate)); return true, reason end
	return ok, reason
end

-- Ball theme Star purchase (hatching v11). Same pattern as buyFaceplate: the client's
-- operation id is the idempotency key and the digest binds it to theme + price, so
-- a reused id for another theme or price is OperationConflict, never a false Saved.
function Hatching.buyBallTheme(handle, operationId, themeId, price, equip)
	if type(operationId) ~= "string" or #operationId < 1 or #operationId > 80 or type(themeId) ~= "string" or #themeId > 32
		or type(price) ~= "number" then return false, "InvalidBallTheme" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "balltheme:" .. operationId
	local resuming = handle.pending and handle.pending.signature == signature
	if BallThemes.owns(handle.state, themeId) and not resuming then return true, "AlreadyOwned" end
	local candidate = resuming and handle.pending.candidate
		or table.freeze({ themeId = themeId, price = price, operationId = operationId, equip = equip == true,
			week = shelfWeek(handle.adapter.now()),
			-- Deck style as a closet (DailyRack "deck"): frozen when asked (BallThemeState.check).
			closet = if DailyRack.on("deck") then true else nil })
	if candidate.themeId ~= themeId or candidate.price ~= price then return false, "OperationConflict" end
	local digest = "ball:" .. candidate.themeId .. ":" .. tostring(candidate.price)
	local ok, reason = transact(handle, signature, handle.state.revision, shelfApply(handle, BallThemes.applyBuy), candidate, signature, nil, digest)
	if not ok and reason == "AlreadyOwned" then return true, reason end
	return ok, reason
end

-- Equip an owned (or free) ball theme. An unchanged choice is a success with no write.
function Hatching.equipBallTheme(handle, operationId, themeId)
	if type(operationId) ~= "string" or #operationId < 1 or #operationId > 80 or type(themeId) ~= "string" or #themeId > 32 then return false, "InvalidBallTheme" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "balluse:" .. operationId
	local resuming = handle.pending and handle.pending.signature == signature
	if not resuming and BallThemes.equipped(handle.state) == themeId then return true, "NoChange" end
	local candidate = resuming and handle.pending.candidate or table.freeze({ themeId = themeId, operationId = operationId })
	if candidate.themeId ~= themeId then return false, "OperationConflict" end
	local ok, reason = transact(handle, signature, handle.state.revision, BallThemes.applyEquip, candidate, signature, nil, "balluse:" .. candidate.themeId)
	if not ok and reason == "NoChange" then return true, reason end
	return ok, reason
end

-- Collection book (play-forever F1; BUILD-PLAN architect changes 1 and 3). The page
-- percent is recomputed inside the transaction from the UpdateAsync snapshot (current
-- catalogue ids only, capped 100); `book.claimed` is the double-pay guard; the
-- book-only faceplate is granted here (never through Faceplates.apply, which charges
-- and refuses unpriced plates) and re-checked on every claim so a missed grant repairs.
-- Slice C (overnight 2026-11-14): more than one book-only plate (Bookworm for any three
-- pages, Stargazer for Discoveries 100%). The list and its rules are BookCatalog's
-- (BookOnlyPlates / platesOwed, Lane K); a catalogue without them is the single Bookworm rule.
local function bookPlateIds()
	local ids = {}
	if type(BookCatalog.BookOnlyPlates) == "table" then
		for _, row in ipairs(BookCatalog.BookOnlyPlates) do
			local id = if type(row) == "table" then row.id else row
			if type(id) == "string" and #id >= 1 and #id <= 64 and not table.find(ids, id) then table.insert(ids, id) end
		end
	end
	if #ids == 0 then table.insert(ids, BookCatalog.BookOnlyFaceplate) end
	return ids
end
-- Book-only plates the save has earned and does not hold, in catalogue order. Only ids in
-- bookPlateIds() can ever be returned, so this path never hands out a priced plate.
local function bookPlatesOwed(state)
	local owed = {}
	local book = state.book
	if type(book) ~= "table" then return owed end
	local wanted = {}
	if type(BookCatalog.platesOwed) == "function" then
		local list = BookCatalog.platesOwed(state)
		for _, id in ipairs(if type(list) == "table" then list else {}) do
			if type(id) == "string" then wanted[id] = true end
		end
	elseif BookCatalog.faceplateEarned(book.claimed) then
		wanted[BookCatalog.BookOnlyFaceplate] = true
	end
	for _, id in ipairs(bookPlateIds()) do
		if wanted[id] and not Faceplates.owns(state, id) then table.insert(owed, id) end
	end
	return owed
end
local function bookFaceplateOwed(state)
	return #bookPlatesOwed(state) > 0
end
-- Grants every owed plate that fits under the faceplate limit. True when one was added.
local function grantBookFaceplate(state)
	local owed = bookPlatesOwed(state)
	if #owed == 0 then return false end
	local owned = table.clone(state.faceplates or {})
	local granted = false
	for _, id in ipairs(owed) do
		if #owned < Faceplates.Limit then table.insert(owned, id); granted = true end
	end
	if granted then state.faceplates = owned end
	return granted
end
-- candidate = { milestoneId, reward, operationId }
local function applyBookClaim(state, candidate)
	local milestone = BookCatalog.milestone(candidate.milestoneId)
	if not milestone then return false, "InvalidMilestone" end
	if milestone.reward ~= candidate.reward then return false, "RewardChanged" end
	local book = state.book
	if type(book) ~= "table" or type(book.claimed) ~= "table" then return false, "InvalidData" end
	if table.find(book.claimed, milestone.id) then
		-- A repeat never pays; it only repairs a missed book-only faceplate.
		if grantBookFaceplate(state) then return true end
		return false, "AlreadyClaimed"
	end
	if BookCatalog.pagePercent(state, milestone.page) < milestone.percent then return false, "NotReached" end
	if state.nectar + milestone.reward > 1000000000 then return false, "BalanceLimit" end
	if not Lifetime.claim(state, milestone.id) then return false, "BookFull" end
	state.nectar += milestone.reward
	grantBookFaceplate(state)
	return true
end
-- The client's operation id is the idempotency key; the digest binds it to milestone +
-- reward, so a reused id for another milestone is OperationConflict, never a false Saved.
function Hatching.bookClaim(handle, operationId, milestoneId, reward)
	if type(operationId) ~= "string" or #operationId < 1 or #operationId > 80
		or type(milestoneId) ~= "string" or #milestoneId > 40 then return false, "InvalidMilestone" end
	local milestone = BookCatalog.milestone(milestoneId)
	if not milestone then return false, "InvalidMilestone" end
	if reward ~= nil and reward ~= milestone.reward then return false, "RewardChanged" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "book:" .. milestone.id
	local resuming = handle.pending and handle.pending.signature == signature
	if not resuming and table.find(handle.state.book.claimed, milestone.id) and not bookFaceplateOwed(handle.state) then
		return true, "AlreadyClaimed"
	end
	local candidate = if resuming then handle.pending.candidate
		else table.freeze({ milestoneId = milestone.id, reward = milestone.reward, operationId = operationId,
			-- v2 S2 (code review): the pet and day are frozen with the operation, stable on resume.
			statPet = statPet(handle), day = dayOf(handle.adapter.now()) })
	local digest = "book:" .. candidate.milestoneId .. ":" .. tostring(candidate.reward)
	-- v2 S2: Smarts for a book milestone, to the pet that is out.
	local ok, why = transact(handle, signature, handle.state.revision, function(state, c)
		local wasClaimed = table.find(state.book.claimed, c.milestoneId) ~= nil
		local applied, reason = applyBookClaim(state, c)
		if applied and c.statPet and c.day and not wasClaimed then Stats.grant(state, c.statPet, "smarts", StatXP.milestone, c.day) end
		return applied, reason
	end, candidate, "bookop:" .. operationId, nil, digest)
	if not ok and why == "AlreadyClaimed" then return true, why end
	return ok, why
end
Hatching.bookFaceplateOwed = bookFaceplateOwed
Hatching.bookPlatesOwed = bookPlatesOwed
Hatching.bookPlateIds = bookPlateIds
-- Set of the book-only plates a state holds (the host diffs it around a claim).
function Hatching.bookPlatesOwned(state)
	local owned = {}
	for _, id in ipairs(bookPlateIds()) do
		if Faceplates.owns(state, id) then owned[id] = true end
	end
	return owned
end
-- Round-item kind bits for the award summary's `itemKinds` (slice D, win_each_item).
Hatching.itemKindBit = Lifetime.itemKindBit

-- boost = { multiplier = 1|2, bonus = 0|1 } from the player's game passes.
-- petId (slice F, optional): the companion that played the round; it earns bond XP in this
-- same write (+2, or +3 on a win). Also read from boost.petId, so the close-drain path
-- (CloseProgress passes payout.boost) carries it. Frozen in the candidate, never in the
-- signature; an unknown or unowned pet simply earns nothing and the award is unaffected.
-- The amount a round summary must pay: today's 6 / 8 / 0, or with Deck v2 stars (the summary carries `sharp`) the
-- DeckStars reward recomputed from its own verified values (never the flag alone).
function Hatching.expectedAmount(summary)
	if summary.sharp ~= nil then
		local e = DeckStars.evaluate({ heat = summary.heat, success = summary.success, tidy = summary.clean,
			score = summary.score, clears = summary.clears, daily = summary.daily })
		if e.sharp ~= (summary.sharp == true) then return -1 end
		return e.reward
	end
	return if summary.success then (if summary.clean then 8 else 6) else 0
end
function Hatching.award(handle, runSequence, amount, summary, boost, petId)
	if not integer(runSequence) or runSequence < 1 or (amount ~= 0 and amount ~= 6 and amount ~= 8 and amount ~= DeckStars.MaxReward) then
		return false, "InvalidReward"
	end
	boost = if type(boost) == "table" then boost else {}
	if petId == nil then petId = boost.petId end
	petId = if type(petId) == "string" and Pets.byId[petId] then petId else nil
	local multiplier = if boost.multiplier == 2 then 2 else 1
	local bonus = if boost.bonus == 1 then 1 else 0
	if runSequence <= handle.state.lastAwardSeq then return true, "AlreadyAwarded" end
	if summary ~= nil then
		if type(summary) ~= "table" or type(summary.family) ~= "string"
			or not Mastery.ownsFamily(handle.state.inventoryMask, summary.family)
			or type(summary.day) ~= "string" or not tonumber(summary.day)
			or tonumber(summary.day) ~= math.floor(tonumber(summary.day))
			or math.abs(tonumber(summary.day)) > 1000000000
			or type(summary.success) ~= "boolean" or type(summary.clean) ~= "boolean"
			or not integer(summary.score) or not integer(summary.chain, 10000)
			or (summary.daily ~= nil and type(summary.daily) ~= "boolean")
			or not integer(summary.clears, 10000) or not integer(summary.drops, if summary.daily == true then DeckDaily.Budget else 24)
			or (summary.success and summary.drops ~= (if summary.daily == true then DeckDaily.Budget else 24))
			or (summary.clean and not summary.success)
			or (summary.heat ~= nil and not BoardConfig.validHeat(summary.heat))
			or (summary.maxTier ~= nil and not integer(summary.maxTier, 5))
			or (summary.goalsMet ~= nil and not integer(summary.goalsMet, 3))
			or (summary.templateId ~= nil and (type(summary.templateId) ~= "string" or #summary.templateId > 40))
			-- Lifetime counters (play-forever F1): bounded integers; a NaN or a huge
			-- value is refused here rather than failing valid() inside every award.
			or (summary.merges ~= nil and not integer(summary.merges, Lifetime.RunMerges))
			or (summary.itemsUsed ~= nil and not integer(summary.itemsUsed, Lifetime.RunItems))
			-- Slice D: item kinds used this round, a 4-bit mask (swap, pop, bomb, magnet).
			or (summary.itemKinds ~= nil and not integer(summary.itemKinds, Lifetime.ItemKindsMask))
			or (summary.sharp ~= nil and (type(summary.sharp) ~= "boolean" or (summary.sharp and not summary.success)))
			or amount ~= Hatching.expectedAmount(summary) then
			return false, "InvalidSummary"
		end
	end
	-- The run's heat is set by the server at its first drop; no summary is Medium.
	local heat = if summary and summary.heat then summary.heat else BoardConfig.DefaultHeat
	-- Copy once: the host's mutable board and day clock must never alter a
	-- pending transaction when DataStore invokes its callback again later.
	-- Growth cuts: the Welcome bonus switch is read once here and frozen in the candidate (a retry pays the same way).
	local starter = FeatureFlags.StarterBonus == true and handle.adapter.starterBonus == true
	-- Weekly Daily egg: its switch read once and frozen too (a retry counts the day the same way).
	local candidate = { summary = clone(summary), day = dayOf(handle.adapter.now()), multiplier = multiplier, bonus = bonus, userId = handle.userId, petId = petId, starter = starter,
		dailyEgg = DailyEgg.on() }
	-- Retention slice 14 (TogetherState; Alive `together`, read by the host): the friend check and the server-measured
	-- round length, frozen here (nil: nothing read or written). A pending retry reuses this candidate, so it pays the same.
	candidate.together = require(script.Parent.TogetherState).freeze(boost.together)
	-- Batch 2 lane A (sprout pot; Alive `sprout`, read by the host): the switch and the server-measured round length,
	-- frozen here (nil: no seed read or written). The day's first finished round of 30 s+ that scored brings a seed.
	if type(boost.sprout) == "table" and boost.sprout.on == true and type(boost.sprout.seconds) == "number" and boost.sprout.seconds == boost.sprout.seconds then
		candidate.sprout = table.freeze({ on = true, seconds = math.clamp(math.floor(boost.sprout.seconds), 0, 86400) })
	end
	local signature = "award:" .. runSequence .. ":" .. amount .. ":" .. heat
	return transact(handle, signature, handle.state.revision, function(state, captured)
		if runSequence <= state.lastAwardSeq then return false, "AwardChanged" end
		local run = captured.summary
		local marks, promoted = 0, 0
		-- Welcome bonus (growth cuts): read from this snapshot before the round is counted, flat (no heat, pass or
		-- Supporter), saved in this same write. StarterBonus.apply writes `starterRounds` only when it pays.
		local starter = 0
		if run then
			if not Mastery.ownsFamily(state.inventoryMask, run.family) then return false, "FamilyChanged" end
			if captured.starter then starter = StarterBonus.apply(state) end
			if run.success then
				-- Saved wins still unlock independent cosmetics; family facts are archived.
				state.totalWins += 1
			end
			Lifetime.recordRun(state, run, heat)
		end
		-- Quests: roll the calendar (auto-credit) and count this run, atomically
		-- with the payout. Quest Stars are claimed by hand, never added here.
		local quests, credited, moved = QuestState.onRun(state.quests, run, captured.day, captured.userId, captured.multiplier or 1)
		state.quests = quests
		-- Heat multiplier on the round amount (base and tidy), before the pass. A missed
		-- round with a goal met adds the flat finish pay (onboarding v1, no heat multiplier).
		local missPay = if run then HeatPayout.missStars(run.success, run.goalsMet, run) else 0
		local roundStars = HeatPayout.roundStars(amount, heat) + missPay
		local paid = roundStars * (captured.multiplier or 1) + (if run then captured.bonus or 0 else 0)
		-- `total` includes the Welcome bonus; `bonus` keeps its meaning (the pass and Supporter share of the round).
		-- Deck v2 Daily: the first Daily played to its end this game day adds a flat +3 (never the pass or heat).
		local dailyBonus = if run and run.daily == true and state.deckDailyDay ~= captured.day then DeckDaily.FirstBonus else 0
		local total = paid + starter + dailyBonus
		-- Retention slice 14 (Together): +1 flat (never the pass, heat or Supporter) inside this same write, at most
		-- TogetherState.Cap a game day; a malformed field pays nothing and is repaired below. Never fails the award.
		local togetherStars, togetherField, togetherDone = 0, nil, false
		if captured.together and run then
			local okT, stars, field, _, done = pcall(require(script.Parent.TogetherState).decide, state, captured.day, captured.together, run)
			if okT and type(stars) == "number" then togetherStars, togetherField, togetherDone = stars, field, done == true end
		end
		total += togetherStars
		if state.nectar + total + credited > 1000000000 then return false, "BalanceLimit" end
		if togetherField then state.together = togetherField end
		if dailyBonus > 0 then state.deckDailyDay = captured.day end
		-- Weekly Daily egg: the day counts in this same write, only where the Daily's +3 pays (finished, win or miss; once a
		-- game day; a quit never reaches here). The week is the round's day's. Never fails the award: a malformed field, a
		-- stored newer week or the switch off writes nothing (DeckDailyEggState.countDay -> nil).
		local eggDay = nil
		if dailyBonus > 0 and captured.dailyEgg == true then
			local counted, result = pcall(DailyEgg.countDay, state, captured.day, true)
			eggDay = if counted then result else nil
		end
		state.nectar += total + credited
		state.lastAwardSeq = runSequence
		state.lastRunReward = { sequence = runSequence, base = amount, heat = heat, roundStars = roundStars, total = total, bonus = paid - roundStars, missPay = missPay, starter = starter,
			questAuto = credited, quests = moved, masteryPoints = marks, family = if run then run.family else nil, promotedTo = promoted,
			-- Deck v2 stars: the stamps themselves (8 no longer means tidy once Sharp pays +2)
			tidy = if run and run.success then run.clean == true else nil, sharp = if run and run.success then run.sharp == true else nil,
			dailyBonus = if dailyBonus > 0 then dailyBonus else nil, daily = if run and run.daily == true then true else nil,
			-- the round that counted today: {days, need, earned, banked} for the results card's pips
			dailyEgg = if eggDay then { days = eggDay.days, need = DailyEgg.Days, earned = eggDay.earned, banked = eggDay.banked, week = eggDay.week } else nil }
		-- Retention slice 14: the round's Together Star (in `total`) and whether it used the day's last one.
		if togetherStars > 0 then state.lastRunReward.together = togetherStars; state.lastRunReward.togetherDone = togetherDone or nil end
		-- Bond (slice F): a saved round finished with this companion. Ownership is checked
		-- inside Bond.add against this snapshot; it can never fail the award.
		if run then Bond.add(state, captured.petId, if run.success then Bond.XP.win else Bond.XP.round) end
		-- v2 S2: pet stats from this round (never fails the award). Power from merges, chains and
		-- top tiers (capped per round); Energy from finishing, winning, tidy and goals; Heart +1.
		if run and captured.petId then
			local pid, day, gains = captured.petId, captured.day, {}
			local power = (run.merges or 0) * StatXP.merge + math.max(0, (run.chain or 0) - 1) * StatXP.chainLink
				+ (if run.maxTier == 5 then StatXP.topTier else 0) + (run.clears or 0) * StatXP.topClear
			power = math.min(power, StatCaps.powerPerRound)
			local energy = StatXP.round + (run.goalsMet or 0) * StatXP.goal
			if run.success then
				energy += if heat == "easy" then StatXP.winEasy elseif heat == "hard" then StatXP.winHard else StatXP.winMedium
				if run.clean then energy += StatXP.tidy end
			end
			gains.power = Stats.grant(state, pid, "power", power, day)
			gains.energy = Stats.grant(state, pid, "energy", energy, day)
			gains.heart = Stats.grant(state, pid, "heart", StatXP.roundWithPet, day)
			state.lastRunReward.stats = gains
		end
		-- v2 Stat Eggs: the first finished round each day brings a free Stat Egg (never fails the award).
		if run and StatEggs.grantDaily(state, captured.day) then state.lastRunReward.freeStatEgg = true end
		-- Batch 2 lane A (sprout pot): the game day's first finished deck round of 30 s+ that scored brings a seed, in this
		-- same write (PotState.seed: graduated, under 5 held, once a day by `sday`). Never fails the award.
		if run and captured.sprout and captured.sprout.seconds >= PotRules.RoundSeconds and type(run.score) == "number" and run.score > 0 then
			local okSeed, granted = pcall(require(script.Parent.PotState).seed, state, "deck", captured.day, true, handle.adapter.now())
			if okSeed and granted == true then state.lastRunReward.seed = true end
		end
		return true
	end, candidate)
end

-- Quest claim (plan section 5): signature quest:<scope>:<period>:<slot>. A repeat
-- returns true, "AlreadyClaimed"; an ambiguous write resumes the same pending
-- operation, so a claim pays exactly once. boost.multiplier doubles it (2x pass).
function Hatching.questClaim(handle, scope, slot, period, boost)
	if (scope ~= "daily" and scope ~= "weekly") or not integer(slot, 3) or type(period) ~= "string" or #period > 12 then return false, "InvalidQuest" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "quest:" .. scope .. ":" .. period .. ":" .. slot
	local candidate = if handle.pending and handle.pending.signature == signature then handle.pending.candidate
		else table.freeze({ scope = scope, slot = slot, period = period, day = dayOf(handle.adapter.now()), userId = handle.userId,
			multiplier = if type(boost) == "table" and boost.multiplier == 2 then 2 else 1 })
	-- v2 S2: Smarts for the claim, to the pet that is out (read once here, stable on retries).
	local pid = statPet(handle)
	local ok, reason = transact(handle, signature, handle.state.revision, function(state, c)
		local claimed, why = QuestState.claim(state, c)
		if claimed and pid then
			local xp = if c.scope == "daily" then StatXP.questDaily else StatXP.questWeekly + (if c.slot == 0 then StatXP.questAllWeekly else 0)
			Stats.grant(state, pid, "smarts", xp, c.day)
		end
		return claimed, why
	end, candidate)
	if not ok and reason == "AlreadyClaimed" then return true, reason end
	return ok, reason
end

-- Pet Park Play date (K1): `count` finished park activities in one write. Adds stats.parkGames,
-- moves today's playDate count (capped at 3) and pays +4 Stars once when it reaches 3. The
-- signature is keyed by day (park:<day>); the caller's operation id is the idempotency key and
-- playDate.op the proof the host reads to subtract exactly what committed.
-- petId (slice F, optional): the companion; it earns bond XP once, in the write whose count
-- completes today's Play date. Not in the digest (playDate.op stays the proof).
-- fetches (v2 S0, optional): how many of `count` are park fetches (0..count), saved to stats.fetches.
function Hatching.parkPlay(handle, operationId, count, petId, fetches)
	if type(operationId) ~= "string" or #operationId < 1 or #operationId > 100 or not integer(count, PlayDate.MaxBatch) or count < 1 then return false, "InvalidParkPlay" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	if PlayDate.committed(handle.state, operationId) then return true, "AlreadySaved" end
	local day = dayOf(handle.adapter.now())
	local signature = "park:" .. day
	local pending = handle.pending
	if pending and (pending.signature ~= signature or pending.id ~= operationId) then return false, "Pending" end
	local candidate = if pending then pending.candidate else table.freeze({ id = operationId, day = day, count = count,
		petId = if type(petId) == "string" and Pets.byId[petId] then petId else nil,
		fetches = if integer(fetches, count) and fetches > 0 then fetches else nil })
	return transact(handle, signature, handle.state.revision, function(state, captured)
		local today = dayOf(handle.adapter.now())
		local doneBefore = PlayDate.done(state, today)
		local ok, why = PlayDate.apply(state, captured, today)
		-- Bond (slice F): only the write that crosses the Play date target pays XP.
		if ok and not doneBefore and PlayDate.done(state, today) then Bond.add(state, captured.petId, Bond.XP.playDate) end
		-- v2 S2: Jump for park activities (and today's Play date), Speed for fetches.
		if ok and captured.petId then
			local fetches = captured.fetches or 0
			Stats.grant(state, captured.petId, "jump", math.max(0, captured.count - fetches) * StatXP.park, captured.day)
			if fetches > 0 then Stats.grant(state, captured.petId, "speed", fetches * StatXP.fetch, captured.day) end
			if not doneBefore and PlayDate.done(state, today) then Stats.grant(state, captured.petId, "jump", StatXP.playDate, captured.day) end
		end
		return ok, why
	end, candidate, operationId, nil, "park:" .. candidate.day .. ":" .. candidate.count .. ":" .. (candidate.fetches or 0))
end
function Hatching.parkCommitted(handle, operationId) return PlayDate.committed(handle.state, operationId) end
function Hatching.parkCompletion(handle, operationId) return PlayDate.completion(handle.state, operationId) end
function Hatching.playDateDone(handle) return PlayDate.done(handle.state, dayOf(handle.adapter.now())) end

-- Garden Dash (DashState): up to 8 finished races and Time Trials in one write. `operationId` is the host's
-- flight id, kept across retries; dash.op is the proof, so a retry, a replay or a second session pays once.
-- The day is read inside the write. No 2x pass and no XP. `results` is copied and frozen here.
function Hatching.dashResults(handle, operationId, results)
	if type(operationId) ~= "string" or #operationId < 1 or #operationId > 80 or not DashState.validResults(results) then return false, "InvalidDash" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	if DashState.committed(handle.state, operationId) then return true, "AlreadySaved" end
	local signature = "dash:" .. operationId
	local pending = handle.pending
	if pending and pending.signature ~= signature then return false, "Pending" end
	local candidate = if pending then pending.candidate else table.freeze({ id = operationId, results = table.freeze(clone(results)) })
	return transact(handle, signature, handle.state.revision, function(state, captured)
		return DashState.apply(state, captured, dayOf(handle.adapter.now()))
	end, candidate, operationId, nil, DashState.digest(candidate.results))
end
function Hatching.dashCommitted(handle, operationId) return DashState.committed(handle.state, operationId) end
function Hatching.dashReceipt(handle, operationId) return DashState.receipt(handle.state, operationId) end

-- Garden finds (FindsState): one find for the pet the host captured when it accepted the claim. `operationId` is the
-- host's id, kept across retries; finds.op is the proof, so a retry, a replay or a second session pays once. A pending
-- write resumes its own frozen candidate. The count's day is read inside the write; the XP day is the candidate's.
-- A refusal (DailyLimit, NoPet) writes nothing.
function Hatching.findClaim(handle, operationId, petId)
	if type(operationId) ~= "string" or #operationId < 1 or #operationId > 80 or type(petId) ~= "string" or #petId < 1 or #petId > 40 then return false, "InvalidFind" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	if FindsState.committed(handle.state, operationId) then return true, "AlreadySaved" end
	local signature = "find:" .. operationId
	local pending = handle.pending
	if pending and pending.signature ~= signature then return false, "Pending" end
	local candidate = if pending then pending.candidate else table.freeze({ id = operationId, petId = petId, n = 1, day = dayOf(handle.adapter.now()),
		sprout = if potOn() then true else nil })
	-- Batch 2 lane A (sprout pot): every 4th paid find of a game day brings a seed in this same write (the switch frozen in
	-- the candidate; PotState.seed never fails the find).
	local seeded = false
	local ok, reason = transact(handle, signature, handle.state.revision, function(state, captured)
		seeded = false
		local today = dayOf(handle.adapter.now())
		local before = FindsState.DailyLimit - FindsState.left(state, today)
		local done, why = FindsState.apply(state, captured, today)
		if done and captured.sprout == true then
			local after = FindsState.DailyLimit - FindsState.left(state, today)
			local PotState = require(script.Parent.PotState)
			if PotState.findSeedDue(before, after) then
				local okSeed, granted = pcall(PotState.seed, state, "find", today, true, handle.adapter.now())
				seeded = okSeed and granted == true
			end
		end
		return done, why
	end, candidate, operationId, nil, "find:" .. candidate.day .. ":" .. candidate.petId)
	if ok and reason == "Saved" and seeded then Hatching.potSeedNote(handle, "find") end
	return ok, reason
end
function Hatching.findCommitted(handle, operationId) return FindsState.committed(handle.state, operationId) end
function Hatching.findReceipt(handle, operationId) return FindsState.receipt(handle.state, operationId) end

-- Garden fruit (FruitState): one fruit eaten by the pet the host captured when it accepted the claim, the findClaim way.
-- `operationId` is the host's id, kept across retries; fruit.op is the proof (paid once under retry, replay and a
-- second session). The count's day is read inside the write; the XP day is the candidate's. DailyLimit and NoPet
-- write nothing. `stat` (optional, beta 46 note 12): the stat the host says the fruit's tree trains (GardenFruit.Boost);
-- it rides on the candidate, so a retry trains the same stat.
function Hatching.fruitClaim(handle, operationId, petId, stat)
	if type(operationId) ~= "string" or #operationId < 1 or #operationId > 80 or type(petId) ~= "string" or #petId < 1 or #petId > 40 then return false, "InvalidFruit" end
	if stat ~= nil and (type(stat) ~= "string" or #stat < 1 or #stat > 40) then stat = nil end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	if FruitState.committed(handle.state, operationId) then return true, "AlreadySaved" end
	local signature = "fruit:" .. operationId
	local pending = handle.pending
	if pending and pending.signature ~= signature then return false, "Pending" end
	local candidate = if pending then pending.candidate else table.freeze({ id = operationId, petId = petId, day = dayOf(handle.adapter.now()), stat = stat })
	return transact(handle, signature, handle.state.revision, function(state, captured)
		return FruitState.apply(state, captured, dayOf(handle.adapter.now()))
	end, candidate, operationId, nil, "fruit:" .. candidate.day .. ":" .. candidate.petId)
end
function Hatching.fruitCommitted(handle, operationId) return FruitState.committed(handle.state, operationId) end
function Hatching.fruitReceipt(handle, operationId) return FruitState.receipt(handle.state, operationId) end
function Hatching.fruitLeft(handle) return FruitState.left(handle.state, dayOf(handle.adapter.now())) end
function Hatching.fruitBoostsLeft(handle, petId) return FruitState.boostsLeft(handle.state, dayOf(handle.adapter.now()), petId) end

-- The Sleepy Nest (NestState, Onboarding v3 slice C). Each is one write through transact; `operationId` is the host's id,
-- kept across retries, and a pending write resumes its own frozen candidate. The clock is read inside the write.
-- nestLand: an egg lands for `petId` when there is none (or the saved one is malformed), keeping the count; "Growing"
-- otherwise, writing nothing.
local function nestId(value) return type(value) == "string" and #value >= 1 and #value <= 80 end
local function nestPet(value) return type(value) == "string" and #value >= 1 and #value <= 40 end
-- Slice 6: `pal` (Onboard `nestpal`, captured by NestHost) is frozen in the candidate and bound in the digest.
function Hatching.nestLand(handle, operationId, petId, pal)
	if not nestId(operationId) or not nestPet(petId) then return false, "InvalidNest" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "nestLand:" .. operationId
	local pending = handle.pending
	if pending and pending.signature ~= signature then return false, "Pending" end
	local candidate = if pending then pending.candidate else table.freeze({ id = operationId, petId = petId, pal = if pal == true then true else nil })
	return transact(handle, signature, handle.state.revision, function(state, captured)
		return NestState.land(state, captured, handle.adapter.now())
	end, candidate, operationId, nil, "nestLand:" .. candidate.petId .. (if candidate.pal then ":pal" else ""))
end
-- nestClaim: hatch the egg the host saw. `n` (optional) is the count the host captured when it accepted the claim;
-- without it the count is captured here, once, and frozen with the candidate. nest.op is the proof, so a retry, a
-- replay or a second session pays once; the claim checks n == captured n and ready inside the write.
function Hatching.nestClaim(handle, operationId, petId, n)
	if not nestId(operationId) or not nestPet(petId) then return false, "InvalidNest" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	if NestState.committed(handle.state, operationId) then return true, "AlreadySaved" end
	local signature = "nestClaim:" .. operationId
	local pending = handle.pending
	if pending and pending.signature ~= signature then return false, "Pending" end
	if n ~= nil and not integer(n) then return false, "InvalidNest" end
	local candidate = if pending then pending.candidate
		else table.freeze({ id = operationId, petId = petId, n = if n ~= nil then n else NestState.read(handle.state, handle.adapter.now()).n })
	return transact(handle, signature, handle.state.revision, function(state, captured)
		return NestState.claim(state, captured, handle.adapter.now())
	end, candidate, operationId, nil, "nestClaim:" .. candidate.n .. ":" .. candidate.petId)
end
-- nestTuck: Tuck in for the egg with count `n`; refused (nothing written) when it is gone or tucked already.
function Hatching.nestTuck(handle, operationId, n)
	if not nestId(operationId) or not integer(n) then return false, "InvalidNest" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "nestTuck:" .. operationId
	local pending = handle.pending
	if pending and pending.signature ~= signature then return false, "Pending" end
	local candidate = if pending then pending.candidate else table.freeze({ id = operationId, n = n })
	return transact(handle, signature, handle.state.revision, function(state, captured)
		return NestState.tuck(state, captured, handle.adapter.now())
	end, candidate, operationId, nil, "nestTuck:" .. candidate.n)
end
function Hatching.nestCommitted(handle, operationId) return NestState.committed(handle.state, operationId) end
function Hatching.nestReceipt(handle, operationId) return NestState.receipt(handle.state, operationId) end

-- Days together (slice 6, SLICE6-PLAN 3; architect review 2, 3): the day's tick, one write. The switch and the game day
-- are frozen in the candidate; inside the write the day is read again (DayChanged when it moved) and DaysState.tick runs
-- (AlreadyToday: no write). On success handle.daysTicked is today (session memory: `public.days.ticked`). -> ok, reason,
-- info ({n, created, veteran, credited, gap}; ok only).
function Hatching.daysTick(handle)
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local day = dayOf(handle.adapter.now())
	local signature = "days:" .. day
	local pending = handle.pending
	if pending and pending.signature ~= signature then return false, "Pending" end
	if not pending then
		local view = DaysState.read(handle.state, day, handle.state.stamps)
		if view.present and view.day and tonumber(day) <= view.day then return false, "AlreadyToday" end
	end
	-- the Comeback slice: whether day 14 banks its Outfit Egg is frozen in the candidate with the switch
	local candidate = if pending then pending.candidate else table.freeze({ day = day, on = Onboard.on("days"),
		outfit = if Hatching.daysOutfitOn() then true else nil })
	local info
	local ok, reason = transact(handle, signature, handle.state.revision, function(state, c)
		if c.on ~= true then return false, "Off" end
		if dayOf(handle.adapter.now()) ~= c.day then return false, "DayChanged" end
		local done, result = DaysState.tick(state, { day = c.day, stamps = state.stamps, outfit = c.outfit == true })
		if not done then return false, result end
		info = result
		return true
	end, candidate, nil, nil, "days:" .. candidate.day)
	if ok then handle.daysTicked = candidate.day; handle.daysGap = if info then info.gap else nil end
	return ok, reason, if ok then info else nil
end
-- The retention Comeback slice (PLAN-RETENTION Comeback row): day 14's Outfit Egg is credited and promised only while
-- Onboard `comeback` and the daily rack (DailyRack `rack`, the egg it is pulled from) are both on. Off: today exactly.
function Hatching.daysOutfitOn()
	return Onboard.on("comeback") and DailyRack.on("rack")
end
-- Beta place or Studio, the owner (`/days <n>`; `env` as betaUnlockAll): the count at n with yesterday as its day, so the
-- next tick counts today. n = 0 clears the record.
function Hatching.betaDays(handle, n, env)
	if not TestUnlock.placeAllowed(env) then return false, "BetaOnly" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local day = dayOf(handle.adapter.now())
	return transact(handle, "betadays:" .. tostring(handle.state.revision), handle.state.revision, function(state, c)
		return DaysState.betaSet(state, c.n, c.day)
	end, table.freeze({ n = n, day = day }))
end
-- Slice G2 (FABLE-BRIEFS 1.3: "the server writes `seen` when the client reports the moment shown (idempotent)"): the
-- equipped pet's growth moment played up to `stage`. The switch is frozen in the candidate; inside the write GrowState.see
-- clamps to the pet's stage and only moves up (AlreadySeen: no write). -> ok, reason.
function Hatching.growSeen(handle, petId, stage)
	if type(petId) ~= "string" or #petId > 32 or not integer(stage, GrowState.Max) or stage < 2 then return false, "InvalidGrow" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "growseen:" .. petId .. ":" .. stage
	local pending = handle.pending
	if pending and pending.signature ~= signature then return false, "Pending" end
	local candidate = if pending then pending.candidate else table.freeze({ pet = petId, stage = stage, on = GrowState.on() })
	return transact(handle, signature, handle.state.revision, function(state, c)
		if c.on ~= true then return false, "Off" end
		return GrowState.see(state, c)
	end, candidate, nil, nil, signature)
end
-- Beta place or Studio, the owner (`/grow <n>`; `env` as betaUnlockAll): the pet's own day at n (its moment replays at a
-- stage's first day); n = 0 drops `grow`. Needs the switch on (row 4: and a days record).
function Hatching.betaGrow(handle, petId, n, env)
	if not TestUnlock.placeAllowed(env) then return false, "BetaOnly" end
	if not GrowState.on() then return false, "Off" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	return transact(handle, "betagrow:" .. tostring(handle.state.revision), handle.state.revision, function(state, c)
		return GrowState.betaSet(state, c.pet, c.n)
	end, table.freeze({ pet = petId, n = n }))
end
-- Beta place or Studio, the owner (`/nest ready`): the egg in the nest is ready now (its clock moved back Nest.Seconds;
-- a waiting first egg counts as tucked).
function Hatching.betaNestReady(handle, env)
	if not TestUnlock.placeAllowed(env) then return false, "BetaOnly" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	return transact(handle, "betanest:" .. tostring(handle.state.revision), handle.state.revision, function(state)
		return NestState.betaReady(state, handle.adapter.now())
	end, table.freeze({}))
end

-- Invites (retention slice 7, SLICE7-PLAN 7.3, architect review 7.3/7.4; InviteState): record the join's inviter on a
-- brand-new save, once. The caller (InviteHost) decides the save is new and the switch (`invitedby`) is on; `f` is the
-- one IsFriendsWithAsync answer it got (1 friends, else 0). The inviter, the time, the game day and `f` are frozen in
-- the candidate; inside the write the field is checked again (AlreadyRecorded: anything stored, `by` never changes).
-- Nothing is paid (slice 7 pays nothing). -> ok, reason.
function Hatching.inviteRecord(handle, by, f)
	local InviteState = require(script.Parent.InviteState)
	if not InviteState.validId(by) then return false, "InvalidInvite" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "invite:" .. string.format("%d", by)
	local pending = handle.pending
	if pending and pending.signature ~= signature then return false, "Pending" end
	if not pending and InviteState.recorded(handle.state) then return false, "AlreadyRecorded" end
	local now = handle.adapter.now()
	local candidate = if pending then pending.candidate
		else table.freeze({ by = by, at = math.floor(now), day = dayOf(now), f = if f == 1 or f == true then 1 else 0 })
	return transact(handle, signature, handle.state.revision, function(state, c)
		return InviteState.record(state, c)
	end, candidate, nil, nil, signature)
end
-- Beta place or Studio, the owner (`/invite clear`; `env` as betaUnlockAll): drop `invite`, so the test save records again.
function Hatching.betaInviteClear(handle, env)
	if not TestUnlock.placeAllowed(env) then return false, "BetaOnly" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local InviteState = require(script.Parent.InviteState)
	return transact(handle, "betainvite:" .. tostring(handle.state.revision), handle.state.revision, function(state)
		return InviteState.clear(state)
	end, table.freeze({}))
end
-- Retention slice 10 (SLICE7-PLAN 10.2, architect 10.4; InviteState.credit): the invitee's own Friend Egg, once the save
-- has graduated and the pair are friends (now, `friends`, or at the join, `f`). The record's inviter and the friends
-- answer are frozen in the candidate; inside the write the record, the paid bit, graduation (read from the save being
-- written) and the bank (a full bank leaves paid.me clear: owed) are checked again. The switch is the caller's (and
-- checked here for a new write). -> ok, reason.
function Hatching.inviteCredit(handle, friends)
	local InviteState = require(script.Parent.InviteState)
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local view = InviteState.read(handle.state)
	local pending = handle.pending
	local signature = "invitecredit:" .. (if view.by then string.format("%d", view.by) else "none")
	if pending and pending.signature ~= signature then return false, "Pending" end
	if not pending then
		if not view.by then return false, "NoInvite" end
		if not Onboard.on("invitereward") then return false, "Off" end
	end
	local candidate = if pending then pending.candidate else table.freeze({ by = view.by, friends = if friends == true then true else nil })
	return transact(handle, signature, handle.state.revision, function(state, c)
		return InviteState.credit(state, { by = c.by, friends = c.friends, graduated = TeachMarks.graduated(state.teachMask) })
	end, candidate, nil, nil, signature)
end
-- Slice 10 (architect 10.2): the invitee's one `sent` mark, written AFTER the inviter's Mailbox holds the op (a crash
-- between the two appends again next session; the Mailbox dedupes on the op and the inviter's `got` decides a replay the
-- same way). -> ok, reason (AlreadySent: nothing written).
function Hatching.inviteSent(handle)
	local InviteState = require(script.Parent.InviteState)
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local view = InviteState.read(handle.state)
	local pending = handle.pending
	local signature = "invitesent:" .. (if view.by then string.format("%d", view.by) else "none")
	if pending and pending.signature ~= signature then return false, "Pending" end
	if not pending and not view.by then return false, "NoInvite" end
	local candidate = if pending then pending.candidate else table.freeze({ by = view.by })
	return transact(handle, signature, handle.state.revision, function(state, c)
		return InviteState.markSent(state, c)
	end, candidate, nil, nil, signature)
end
-- Slice 10 (SLICE7-PLAN 10.5 with architect 10.1: no ring, `invite.got` is the receipt; InviteState.claim): the inviter's
-- claim of the Mailbox's `inv:` items, one write. `items` {{op, from, at}, ...} and `friends` {[tostring(from)] = true |
-- false} (the host's IsFriendsWithAsync answers; missing = unknown, never "not friends"), the game day, the time and the claimer are frozen in the candidate. Nothing to
-- write (every op a removal by receipt, or waiting): no write at all. -> true, "Saved" | "NoChange", decisions
-- ({{op, from, outcome}}, InviteState.decide's outcomes) | false, reason.
function Hatching.mailClaim(handle, items, friends)
	local InviteState = require(script.Parent.InviteState)
	if type(items) ~= "table" then return false, "InvalidClaim" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local list = {}
	for _, item in ipairs(items) do
		if type(item) == "table" and type(item.op) == "string" and #item.op <= 32 and InviteState.validId(item.from) then
			table.insert(list, table.freeze({ op = item.op, from = item.from, at = if type(item.at) == "number" then item.at else nil }))
		end
	end
	if #list == 0 then return true, "NoChange", {} end
	local signature = "mailclaim:" .. list[1].op .. ":" .. #list
	local pending = handle.pending
	if pending and pending.signature ~= signature then return false, "Pending" end
	local candidate
	if pending then candidate = pending.candidate
	else
		local now = handle.adapter.now()
		local answers = {}
		if type(friends) == "table" then
			for key, value in pairs(friends) do if value == true or value == false then answers[tostring(key)] = value end end
		end
		local base = { items = table.freeze(list), friends = table.freeze(answers), day = dayOf(now), now = math.floor(now), self = handle.userId }
		local done, result, decisions = InviteState.claim(clone(handle.state), base)
		if not done then
			if result == "NoChange" then return true, "NoChange", decisions or {} end
			return false, result
		end
		-- the dry run's decisions ride the candidate: a resumed write whose commit already landed never calls apply
		base.expect = result.decisions
		candidate = table.freeze(base)
	end
	local info
	local ok, reason = transact(handle, signature, handle.state.revision, function(state, c)
		local done, result, decisions = InviteState.claim(state, c)
		if done then info = result; return true end
		info = { decisions = decisions or {}, changed = false }
		return false, result
	end, candidate, nil, nil, signature)
	if ok then return true, reason, if info then info.decisions else (candidate.expect or {}) end
	if reason == "NoChange" then return true, "NoChange", info and info.decisions or {} end
	return false, reason
end
-- Beta place or Studio, the owner (`/invite age`; `env` as betaUnlockAll): the record 16 h and one game day older, so the
-- inviter's send is due at the next check (InviteState.betaAge).
function Hatching.betaInviteAge(handle, env)
	if not TestUnlock.placeAllowed(env) then return false, "BetaOnly" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local InviteState = require(script.Parent.InviteState)
	return transact(handle, "betainviteage:" .. tostring(handle.state.revision), handle.state.revision, function(state)
		return InviteState.betaAge(state)
	end, table.freeze({}))
end

-- The free daily reroll: signature reroll:<day>:<slot>; saved as `rerolled`.
function Hatching.questReroll(handle, slot, day, boost)
	if not integer(slot, 3) or slot < 1 or type(day) ~= "string" or #day > 12 then return false, "InvalidQuest" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local signature = "reroll:" .. day .. ":" .. slot
	local candidate = if handle.pending and handle.pending.signature == signature then handle.pending.candidate
		else table.freeze({ slot = slot, period = day, day = dayOf(handle.adapter.now()), userId = handle.userId,
			multiplier = if type(boost) == "table" and boost.multiplier == 2 then 2 else 1 })
	return transact(handle, signature, handle.state.revision, QuestState.reroll, candidate)
end

-- v2 Stat Eggs (StatEggState). Both are idempotent by the client's operation id: the pending
-- candidate is resumed on a retry (same frozen roll), a saved receipt with the same digest is
-- "AlreadySaved" with that receipt, and the id reused for anything else is "OperationConflict".
-- No reservation is needed (architect review 2026-11-19): no result reaches the client before the
-- write is proven, and a roll that never committed was never shown or charged.
local function snackOperation(handle, signature, operationId, digest, makeCandidate, apply)
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local resuming = handle.pending and handle.pending.signature == signature
	if not resuming then
		local saved = StatEggs.receipt(handle.state, operationId)
		if saved then
			if saved.digest == digest then return true, "AlreadySaved", StatEggs.publicReceipt(saved) end
			return false, "OperationConflict"
		end
	end
	local candidate = if resuming then handle.pending.candidate else makeCandidate()
	if candidate.digest ~= digest then return false, "OperationConflict" end
	local ok, reason = transact(handle, signature, handle.state.revision, apply, candidate, signature, nil, digest)
	local saved = StatEggs.receipt(handle.state, operationId)
	if saved and saved.digest == digest and (ok or reason == "AlreadySaved") then return true, if ok then reason else "AlreadySaved", StatEggs.publicReceipt(saved) end
	return ok, reason
end

-- Buy and hatch one Stat Egg for `petId` (the pet that is out; the host checks that), paid with
-- Stars or, when `free`, one banked free egg (then one medal egg, while medals are on). `quoteKey` is the key the player's card showed
-- (StatEggCatalog.quoteKey): any change to the pool, price, mode, promise or position is
-- "PoolChanged" with no charge. A restricted (or unknown) policy draws no random number.
-- `gift` (the gift chain's Snack Egg, GiftEggs; needs `free`): an explicit request, in the digest, that opens only the
-- gift (StatEggState.buy re-checks GiftEggs.due and never falls back to the bank or a medal egg). Without it the gift is
-- never touched. A replay of the gift's own op answers from `gifts.snack` (the Stat Egg receipt ring keeps 32).
function Hatching.statEggBuy(handle, operationId, petId, free, quoteKey, gift)
	if type(operationId) ~= "string" or #operationId < 1 or #operationId > 80 or type(petId) ~= "string" or #petId > 32
		or not Pets.byId[petId] or type(free) ~= "boolean" or type(quoteKey) ~= "string" or #quoteKey > 64
		or (gift ~= nil and type(gift) ~= "boolean") or (gift == true and not free) then return false, "InvalidStatEgg" end
	gift = gift == true
	local signature = "statEgg:" .. operationId
	local digest = "egg:" .. petId .. ":" .. (if free then "1" else "0") .. ":" .. quoteKey .. (if gift then ":gift" else "")
	if gift and not(handle.pending and handle.pending.signature == signature) then
		local record = GiftEggs.record(handle.state, "snack")
		if record and record.op == operationId and not StatEggs.receipt(handle.state, operationId) then
			return true, "AlreadySaved", Hatching.giftSnackReceipt(record)
		end
	end
	return snackOperation(handle, signature, operationId, digest, function()
		local mode = StatEggCatalog.selectionMode(handle.restricted)
		local random = mode == "random"
		return table.freeze({ op = operationId, digest = digest, petId = petId, free = free, quoteKey = quoteKey, mode = mode,
			day = dayOf(handle.adapter.now()), medals = Levels.on("medals"), gift = gift,
			-- code review (beta 61): the Snack gift's due check reads the same context giftReady offers it with
			giftCtx = if gift then Hatching.giftContext(handle, petId) else nil,
			unitStat = if random then handle.adapter.random() else nil, unitSize = if random then handle.adapter.random() else nil })
	end, function(state, c)
		return StatEggs.buy(state, c, dayOf(handle.adapter.now()))
	end)
end

-- The Snack gift's receipt as the client reads a Stat Egg one, from `gifts.snack` (the replay of its own op once the
-- Stat Egg receipt has left the ring).
function Hatching.giftSnackReceipt(record)
	if type(record) ~= "table" then return nil end
	return { op = record.op, kind = "buy", snackId = record.snackId, stat = record.stat, size = record.size, petId = record.petId,
		free = true, cost = 0, source = "gift", day = record.day }
end

-- Feed one snack from the pouch to `petId`. The host checks the live conditions first (the pet is
-- out, no round, park, care or carry, the feed cooldown); this checks the save (StatEggState.feed).
function Hatching.snackFeed(handle, operationId, snackId, petId)
	if type(operationId) ~= "string" or #operationId < 1 or #operationId > 80 or type(petId) ~= "string" or #petId > 32
		or not Pets.byId[petId] or not integer(snackId, StatEggCatalog.SerialLimit) or snackId < 1 then return false, "InvalidSnack" end
	local signature = "snack:" .. operationId
	local digest = "feed:" .. snackId .. ":" .. petId
	return snackOperation(handle, signature, operationId, digest, function()
		return table.freeze({ op = operationId, digest = digest, snackId = snackId, petId = petId })
	end, StatEggs.feed)
end

-- v2 names. catchUp never fails its caller: an error restores the old value (architect review).
function Hatching.catchUpNames(state)
	if type(state) ~= "table" then return {} end
	local before = state.names
	local ok, added = pcall(Names.catchUp, state)
	if not ok then state.names = before; warn("Egg Drop: name catch-up failed:", added); return {} end
	return added
end

local function nameOperation(handle, signature, operationId, digest, makeCandidate, apply)
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local resuming = handle.pending and handle.pending.signature == signature
	if not resuming then
		local saved = Names.receipt(handle.state, operationId)
		if saved then
			if saved.digest == digest then return true, "AlreadySaved", Names.publicReceipt(saved) end
			return false, "OperationConflict"
		end
	end
	local candidate = if resuming then handle.pending.candidate else makeCandidate()
	if candidate.digest ~= digest then return false, "OperationConflict" end
	local ok, reason = transact(handle, signature, handle.state.revision, apply, candidate, signature, nil, digest)
	local saved = Names.receipt(handle.state, operationId)
	if saved and saved.digest == digest and (ok or reason == "AlreadySaved") then return true, if ok then reason else "AlreadySaved", Names.publicReceipt(saved) end
	return ok, reason
end

-- One Names Egg (8 Stars). Beta (62) row 8 (Spencer: "we should not be guaranteed to get a new piece every time"):
-- random mode rolls one piece of the whole pool (NameCatalog.pool), so a duplicate can come. Beta (63) row 8 (Spencer:
-- "repeats with no refunds" / "and rarities for names too"): the roll is weighted by each piece's rarity (the daily
-- eggs' weights) and a repeat gives nothing back; the receipt (NameState.publicReceipt) carries dup, rarity and
-- refund 0. Every piece owned: AllOwned, no charge.
-- `quoteKey` is the key the card showed (NameCatalog.quoteKey); any change is "PoolChanged" with no charge. A
-- restricted (or unknown) policy draws no random number: the fixed next unowned piece in NameCatalog.EggOrder.
function Hatching.nameEggBuy(handle, operationId, quoteKey)
	if type(operationId) ~= "string" or #operationId < 1 or #operationId > 80
		or type(quoteKey) ~= "string" or #quoteKey < 1 or #quoteKey > 64 then return false, "InvalidNameEgg" end
	local signature = "nameEgg:" .. operationId
	local digest = "name:" .. quoteKey
	return nameOperation(handle, signature, operationId, digest, function()
		local mode = NameCatalog.selectionMode(handle.restricted)
		return table.freeze({ op = operationId, digest = digest, quoteKey = quoteKey, mode = mode,
			unit = if mode == "random" then handle.adapter.random() else nil })
	end, Names.buy)
end

-- Rename a pet (free): 0..2 owned, distinct piece ids. Same name as saved = "Unchanged", no write.
function Hatching.setPetName(handle, petId, ids)
	if type(petId) ~= "string" or #petId > 32 or not Pets.byId[petId] or type(ids) ~= "table" or #ids > NameCatalog.MaxPieces then return false, "InvalidName" end
	local clean = {}
	for index = 1, #ids do
		local v = ids[index]
		if type(v) ~= "string" or #v < 1 or #v > 40 then return false, "InvalidName" end
		clean[index] = v
	end
	local n = 0; for _ in pairs(ids) do n += 1 end
	if n ~= #ids then return false, "InvalidName" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	if not handle.pending and Names.sameName(handle.state, petId, clean) then return true, "Unchanged" end
	local signature = "petName:" .. petId .. ":" .. table.concat(clean, "+")
	local candidate = if handle.pending and handle.pending.signature == signature then handle.pending.candidate
		else table.freeze({ petId = petId, ids = table.freeze(clean) })
	return transact(handle, signature, handle.state.revision, Names.setName, candidate)
end

-- Studio only (the EggDropStatTestGrant hook): stat XP through a real transaction, so a level-up and
-- its name piece commit the way live play does. Refused outside Studio.
function Hatching.studioGrantStat(handle, petId, statId, xp)
	if not game:GetService("RunService"):IsStudio() then return false, "StudioOnly" end
	local candidate = table.freeze({ petId = petId, stat = statId, xp = xp })
	return transact(handle, "studioStat:" .. handle.adapter.guid(), handle.state.revision, function(state, c)
		return Stats.grant(state, c.petId, c.stat, c.xp, nil, true) > 0, "NoChange"
	end, candidate)
end

-- Away finds (retention slice 9, PLAN-RETENTION row 9; AwayState, AwayHost): the find's pay, one write at load. The
-- Stars are worked out from the join's lastAt (handle.joinLastAt, read by the acquire before any renew), frozen in the
-- candidate with the switch, the game day and the pet out; inside the write AwayState.pay checks the day, the graduation
-- and "not paid today" again (AlreadyToday: no write). Once a session (handle.awayDone): a session across the game day
-- never pays twice on one absence. -> ok, reason, info ({stars, xp, repaired, bucket}; ok only).
function Hatching.awayPay(handle)
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local AwayState = require(script.Parent.AwayState)
	local now = handle.adapter.now()
	local day = dayOf(now)
	local signature = "away:" .. day
	local pending = handle.pending
	if pending and pending.signature ~= signature then return false, "Pending" end
	local candidate
	if pending then candidate = pending.candidate
	else
		if handle.awayDone then return false, "AlreadySession" end
		local stars, tier = AwayState.owed(handle.state, { today = day, lastAt = handle.joinLastAt, now = now })
		if stars == nil then return false, tier end
		candidate = table.freeze({ day = day, stars = stars, on = Onboard.on("awayfinds"), pet = statPet(handle), xpDay = day,
			bucket = if type(tier) == "table" then tier.bucket else nil,
			-- batch 2 lane A (sprout pot): an away find of 8 h or more brings a seed in its bundle (the switch frozen here)
			seed = if potOn() and type(tier) == "table" and require(script.Parent.PotState).awaySeedDue(tier.hours) then true else nil })
	end
	local info
	local ok, reason = transact(handle, signature, handle.state.revision, function(state, c)
		if c.on ~= true then return false, "Off" end
		if dayOf(handle.adapter.now()) ~= c.day then return false, "DayChanged" end
		local done, result = AwayState.pay(state, c)
		if not done then return false, result end
		-- code review 1: the pay write also stamps lastAt, so a crash before the first renew (around 05:00 UTC) can never
		-- pay the same absence again on the new day
		state.lastAt = math.floor(handle.adapter.now())
		info = result
		-- batch 2 lane A: the seed in the bundle (a paid find only, never the repair write; never fails the pay)
		if c.seed == true and type(result) == "table" and (result.stars or 0) > 0 then
			local okSeed, granted = pcall(require(script.Parent.PotState).seed, state, "away", c.day, true, handle.adapter.now())
			if okSeed and granted == true then result.seed = true end
		end
		return true
	end, candidate, nil, nil, signature)
	if ok then
		handle.awayDone = true
		if info then info.bucket = candidate.bucket end
		if info and info.seed then Hatching.potSeedNote(handle, "away") end
	end
	return ok, reason, if ok then info else nil
end
-- The bundle's tap (the client's "awaySeen"): memory only, merged into the save by the next lease renew or the release
-- (no write of its own). Hidden from the snapshot at once. -> true when it changed something.
function Hatching.awaySeen(handle, day)
	if type(handle) ~= "table" or type(handle.state) ~= "table" or type(day) ~= "string" or #day > 16 then return false end
	local open = require(script.Parent.AwayState).public(handle.state, dayOf(handle.adapter.now()), handle.userId, handle.awaySeen)
	if not (open and open.open and open.open.day == day) then return false end
	handle.awaySeen = day
	return true
end
-- Beta place or Studio, the owner (`/away <hours>`; `env` as betaUnlockAll): the join's lastAt moved to `hours` ago and the
-- stored find day cleared (one write, only when there is a field), so AwayHost pays again within seconds.
function Hatching.betaAway(handle, hours, env)
	if not TestUnlock.placeAllowed(env) then return false, "BetaOnly" end
	if type(hours) ~= "number" or hours ~= hours or hours < 0 or hours > 2160 then return false, "InvalidAway" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local AwayState = require(script.Parent.AwayState)
	if handle.state.away ~= nil then
		local ok, why = transact(handle, "betaaway:" .. tostring(handle.state.revision), handle.state.revision, function(state)
			return AwayState.betaClear(state)
		end, table.freeze({}))
		if not ok then return false, why end
	end
	handle.joinLastAt = math.floor(handle.adapter.now() - hours * 3600)
	handle.awayDone, handle.awaySeen = nil, nil
	return true, "Saved"
end
-- Retention slice 14 test (`/together reset`, owner, beta place or Studio): today's Together count dropped (one write;
-- nothing to drop answers "NoChange" with no write).
function Hatching.betaTogether(handle, env)
	if not TestUnlock.placeAllowed(env) then return false, "BetaOnly" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	if handle.state.together == nil then return true, "NoChange" end
	local TogetherState = require(script.Parent.TogetherState)
	return transact(handle, "betatogether:" .. tostring(handle.state.revision), handle.state.revision, function(state)
		return TogetherState.betaClear(state)
	end, table.freeze({}))
end
-- Retention slice 14: today's Together Stars paid (TogetherState.read; a malformed field reads as the cap).
function Hatching.togetherToday(handle)
	return (require(script.Parent.TogetherState).read(handle.state, dayOf(handle.adapter.now())))
end
-- Pings (retention slice 8, PLAN-RETENTION row 8; PingState, PingHost). The client's answer to the ask, one write:
-- "yes" | "no" (an ask counted on today's game day, only while the save may be asked; "no" clears a yes). Roblox's opt-in
-- is never recorded (code review 2: the sender checks it). The switch and the strings are frozen in the candidate (PingHost reads Pings.sendable).
function Hatching.pingMark(handle, what, sendable)
	if what ~= "yes" and what ~= "no" then return false, "InvalidPing" end
	local day = dayOf(handle.adapter.now())
	local candidate = table.freeze({ what = what, day = day, on = sendable == true })
	return transact(handle, "ping:" .. what .. ":" .. day .. ":" .. tostring(handle.state.revision), handle.state.revision, function(state, c)
		if c.on ~= true then return false, "Off" end
		return require(script.Parent.PingState).mark(state, c.what, c.day)
	end, candidate)
end
-- The leave's queue write (PingHost:leavePlan, in the close task BEFORE the release): the plan's caps counted (and a
-- refund handed back: an entry the join found unsent). The ODS entry is written only after the release, so a failed
-- release leaves the caps counted and no entry (fail closed: fewer pings, never more). -> ok, reason
function Hatching.pingQueue(handle, plan, refund)
	if type(plan) ~= "table" then return false, "InvalidPing" end
	local candidate = table.freeze({ due = plan.due, kind = plan.kind, refund = if type(refund) == "table" then table.freeze(table.clone(refund)) else nil })
	return transact(handle, "pingqueue:" .. tostring(plan.due) .. ":" .. tostring(handle.state.revision), handle.state.revision, function(state, c)
		return require(script.Parent.PingState).queue(state, { due = c.due, kind = c.kind }, c.refund)
	end, candidate)
end

-- Treats (retention slice 11 v1, PLAN-RETENTION row 11 v1; TreatState, TreatHost; Alive `treats`, read by the host and
-- frozen in each candidate). Two writes on two saves, the sender's first. The sender's allowance, keyed by the friend
-- and the game day (a retry resumes the same write): -> ok, reason, info ({sent, left}; {sent = false, repaired} when a
-- malformed field closed today; nil when a pending write was resumed).
function Hatching.treatSend(handle, toId, day, on)
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local TreatState = require(script.Parent.TreatState)
	if type(day) ~= "string" or #day > 16 or TreatState.dayNumber(day) == nil then return false, "InvalidTreat" end
	local signature = "treatsend:" .. tostring(toId) .. ":" .. day
	local candidate = table.freeze({ day = day, to = toId, on = on == true, pet = statPet(handle) })
	local info
	local ok, reason = transact(handle, signature, handle.state.revision, function(state, c)
		if c.on ~= true then return false, "Off" end
		local done, result = TreatState.send(state, c)
		if not done then return false, result end
		info = result
		return true
	end, candidate, nil, nil, signature)
	return ok, reason, if ok then info else nil
end
-- The receiver's credit, keyed treat:<sender>:<day> (the signature and TreatState's `got`): a retry, or the same sender
-- again today, pays once. `petId` is the treated pal (its Heart XP). -> ok, reason, info ({paid, stars, xp, repaired})
function Hatching.treatGet(handle, fromId, day, petId, on)
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local TreatState = require(script.Parent.TreatState)
	if type(day) ~= "string" or #day > 16 or TreatState.dayNumber(day) == nil then return false, "InvalidTreat" end
	local signature = "treat:" .. tostring(fromId) .. ":" .. day
	local candidate = table.freeze({ day = day, from = fromId, on = on == true, xpDay = day,
		pet = if type(petId) == "string" and Pets.byId[petId] then petId else nil })
	local info
	local ok, reason = transact(handle, signature, handle.state.revision, function(state, c)
		if c.on ~= true then return false, "Off" end
		local done, result = TreatState.receive(state, c)
		if not done then return false, result end
		info = result
		return true
	end, candidate, nil, nil, signature)
	return ok, reason, if ok then info else nil
end
-- Today's treats from the save (TreatState.read; a malformed field reads closed).
function Hatching.treatsToday(handle)
	return require(script.Parent.TreatState).read(handle.state, dayOf(handle.adapter.now()))
end
-- Retention slice 11 v1 test (`/treat reset`, owner, beta place or Studio): today's sent, got and paid dropped (one write;
-- nothing to drop answers "NoChange" with no write).
function Hatching.betaTreats(handle, env)
	if not TestUnlock.placeAllowed(env) then return false, "BetaOnly" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	if handle.state.treats == nil then return true, "NoChange" end
	local TreatState = require(script.Parent.TreatState)
	return transact(handle, "betatreats:" .. tostring(handle.state.revision), handle.state.revision, function(state)
		return TreatState.betaClear(state)
	end, table.freeze({}))
end

-- The sprout pot (batch 2 lane A, PLAN-2 "Sprout pot"; PotState, PotHost). Plant and pick are one write each through
-- transact; `operationId` is the host's id, kept across retries (pot.op is the proof, so a retry, a replay or a second
-- session acts once). The switch (Alive `sprout`, read by the host) and the pet are frozen in the candidate; the clock and
-- the game day are read inside the write. -> ok, reason, info (ok only: PotState's info, or the receipt when replayed).
local function potId(value) return type(value) == "string" and #value >= 1 and #value <= 80 end
function Hatching.potPlant(handle, operationId, kind, on)
	if not potId(operationId) or type(kind) ~= "string" or #kind > 16 then return false, "InvalidPot" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local PotState = require(script.Parent.PotState)
	if PotState.committed(handle.state, operationId) then return true, "AlreadySaved" end
	local signature = "potPlant:" .. operationId
	local pending = handle.pending
	if pending and pending.signature ~= signature then return false, "Pending" end
	local candidate = if pending then pending.candidate else table.freeze({ id = operationId, kind = kind, on = on == true })
	local info
	local ok, reason = transact(handle, signature, handle.state.revision, function(state, c)
		local now = handle.adapter.now()
		local done, result = PotState.plant(state, c, now, dayOf(now))
		if not done then return false, result end
		info = result
		return true
	end, candidate, operationId, nil, "potPlant:" .. candidate.kind)
	if ok then Hatching.potSeedNote(handle, nil, { what = "planted", kind = candidate.kind }) end
	return ok, reason, if ok then info else nil
end
function Hatching.potPick(handle, operationId, petId, on)
	if not potId(operationId) or type(petId) ~= "string" or #petId > 40 then return false, "InvalidPot" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local PotState = require(script.Parent.PotState)
	if PotState.committed(handle.state, operationId) then return true, "AlreadySaved", PotState.receipt(handle.state, operationId) end
	local signature = "potPick:" .. operationId
	local pending = handle.pending
	if pending and pending.signature ~= signature then return false, "Pending" end
	local candidate = if pending then pending.candidate
		else table.freeze({ id = operationId, pet = petId, on = on == true, day = dayOf(handle.adapter.now()) })
	local info
	local ok, reason = transact(handle, signature, handle.state.revision, function(state, c)
		local now = handle.adapter.now()
		local done, result = PotState.pick(state, c, now, dayOf(now))
		if not done then return false, result end
		info = result
		return true
	end, candidate, operationId, nil, "potPick:" .. candidate.pet)
	if ok and info then Hatching.potSeedNote(handle, nil, { what = "picked", kind = info.kind, waited = info.waited, golden = info.golden }) end
	return ok, reason, if ok then info else nil
end
-- The snapshot's `pot` (PotState.public; nil until graduated). Only read while the switch is on.
function Hatching.potPublic(handle)
	local now = handle.adapter.now()
	return require(script.Parent.PotState).public(handle.state, now, dayOf(now))
end
-- Analytics notes for PotHost (memory only, drained and sent as the `sprout` event): a seed's source, a plant or a pick.
-- At most 16 kept (the oldest dropped).
function Hatching.potSeedNote(handle, source, note)
	if type(handle) ~= "table" then return end
	local list = handle.potNotes or {}
	table.insert(list, note or { what = "seed", source = source })
	while #list > 16 do table.remove(list, 1) end
	handle.potNotes = list
end
function Hatching.potNotes(handle)
	local list = handle.potNotes
	handle.potNotes = nil
	return list or {}
end
-- Batch 2 lane A test (`/pot seeds <n>|ripe|golden|clear`, owner, beta place or Studio; PotState.beta): one write.
function Hatching.betaPot(handle, what, n, env)
	if not TestUnlock.placeAllowed(env) then return false, "BetaOnly" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local PotState = require(script.Parent.PotState)
	if what == "clear" and handle.state.pot == nil then return true, "NoChange" end
	return transact(handle, "betapot:" .. tostring(handle.state.revision), handle.state.revision, function(state, c)
		local now = handle.adapter.now()
		return PotState.beta(state, c.what, c.n, now, dayOf(now))
	end, table.freeze({ what = what, n = n }))
end
function Hatching.potDescribe(handle, on)
	local now = handle.adapter.now()
	return require(script.Parent.PotState).describe(handle.state, now, dayOf(now), on)
end
-- Batch 2 lane C test (`/level <stat> <n>`, owner, beta place or Studio): one owned pet's stat at exactly level n (its XP
-- set to StatCatalog.xpFor(n)), to try the level 75 / 99 name pieces, the medal on the name and the level-99 line.
function Hatching.betaLevel(handle, petId, stat, level, env)
	if not TestUnlock.placeAllowed(env) then return false, "BetaOnly" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local StatRows = require(game:GetService("ReplicatedStorage").Shared.StatCatalog)
	if not StatRows.ById[stat] or type(level) ~= "number" or level % 1 ~= 0 or level < 1 or level > StatRows.MaxLevel then return false, "InvalidLevel" end
	if type(petId) ~= "string" or not Pets.byId[petId] or not Catalog.isOwned(handle.state.inventoryMask or 0, petId) then return false, "NotOwned" end
	return transact(handle, "betalevel:" .. tostring(handle.state.revision), handle.state.revision, function(state, c)
		local stats = if type(state.petStats) == "table" then clone(state.petStats) else {}
		local row = if type(stats[c.pet]) == "table" then clone(stats[c.pet]) else {}
		row[c.stat] = StatRows.xpFor(c.level)
		stats[c.pet] = row
		state.petStats = stats
		return true
	end, table.freeze({ pet = petId, stat = stat, level = level }))
end

-- Pet slots part A (batch 2 lane A, PLAN-2 "Pet slots part A"; PalGone): Say goodbye / Welcome back, one write each.
-- `equipped` (the companion out now) and the switch (Alive `pal_page`) are the host's, frozen in the candidate.
-- -> ok, reason ("Saved" | "AlreadyGone" | "NotGone" | a refusal)
local function palWrite(handle, verb, petId, equipped)
	if type(petId) ~= "string" or #petId < 1 or #petId > 40 then return false, "InvalidPal" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local Gone = require(script.Parent.PalGone)
	local candidate = table.freeze({ pet = petId, equipped = if type(equipped) == "string" then equipped else nil, on = palOn() })
	-- answered from memory (nothing to write): refused, or already so
	local probe = { gone = handle.state.gone, inventoryMask = handle.state.inventoryMask, teachMask = handle.state.teachMask }
	local okProbe, why = Gone[verb](probe, candidate)
	if not okProbe then return false, why end
	if why ~= "Saved" then return true, why end
	if handle.pending then return false, "Pending" end
	local answer
	local ok, reason = transact(handle, "pal" .. verb .. ":" .. petId .. ":" .. tostring(handle.state.revision), handle.state.revision, function(state, c)
		local done, result = Gone[verb](state, c)
		answer = result
		return done, result
	end, candidate, nil, nil, "pal:" .. verb .. ":" .. petId)
	if ok and reason == "Saved" and answer ~= "Saved" then return true, answer end
	return ok, reason
end
function Hatching.palGone(handle, petId, equipped) return palWrite(handle, "goodbye", petId, equipped) end
function Hatching.palBack(handle, petId) return palWrite(handle, "back", petId, nil) end
-- Is this pal gone? (the switch off: nobody is; GardenCareHost:switch refuses a gone pal's equip)
function Hatching.palIsGone(handle, petId)
	return palOn() and require(script.Parent.PalGone).is(handle.state, petId)
end
-- /pals back (owner, beta place or Studio): everyone back, one write.
function Hatching.betaPals(handle, env)
	if not TestUnlock.placeAllowed(env) then return false, "BetaOnly" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	if require(script.Parent.PalGone).public(handle.state) == nil then return true, "NoChange" end
	return transact(handle, "betapals:" .. tostring(handle.state.revision), handle.state.revision, function(state)
		require(script.Parent.PalGone).allBack(state)
		return true
	end, table.freeze({}))
end
-- Code review 2: publishNursery's companion fallback skips a gone pal (switch off: today's first owned active).
function Hatching.palFirstHere(handle, mask)
	return require(script.Parent.PalGone).firstHere(handle.state, mask, palOn())
end
function Hatching.palsDescribe(handle, equipped)
	return require(script.Parent.PalGone).describe(handle.state, palOn(), equipped)
end

-- Batch 2 lane B, the golden guest (FABLE-BRIEFS-2 6.1; GuestDirector, init's GoldenHello): the first hello ever grants
-- the name piece "golden" (NameState.grantPiece: a guest-lane piece in names.owned; no new save field). Owned already:
-- true, "Owned" and no write, so later hellos are just hellos. `on` (Alive `guests` and `guests_golden`, and the golden
-- guest in the garden: the caller's checks) is frozen in the candidate. -> ok, reason ("Granted" | "Owned" | a failure)
function Hatching.goldenHello(handle, on)
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	local NameState = require(script.Parent.NameState)
	local Names = require(game:GetService("ReplicatedStorage").Shared.NameCatalog)
	if Names.ownedSet(NameState.owned(handle.state)).golden then return true, "Owned" end
	local ok, reason = transact(handle, "goldenHello:" .. tostring(handle.state.revision), handle.state.revision, function(state, c)
		if c.on ~= true then return false, "Off" end
		if not NameState.grantPiece(state, "golden") then return false, "Owned" end
		return true
	end, table.freeze({ on = on == true }))
	if ok then return true, "Granted" end
	return false, reason
end

local function maintain(handle, releasing)
	if handle.busy then return false, "Busy" end
	if handle.status ~= "Ready" and handle.status ~= "Retrying" then return false, handle.status end
	handle.busy = true
	local reason = "SessionLost"
	-- PLAN-ONE-ENTRY "Revised": the lease write carries the tapped keys (no revision bump), pcall-wrapped so a failed
	-- merge never fails the lease.
	local seen, seenWritten = seenCopy(handle), nil
	local awaySeen, awayWritten = handle.awaySeen, nil -- retention slice 9: the away find's tap
	local ok, record = pcall(handle.adapter.update, handle.key, function(previous)
		seenWritten = nil
		if type(previous) ~= "table" or not fenced(handle, previous.hatching, handle.adapter.now()) then return nil end
		local root = clone(previous)
		root.hatching.lease.expiresAt = if releasing then 0 else handle.adapter.now() + Hatching.LeaseSeconds
		-- Return visits (retention R1, 2026-12-03): the last time this save was in play, on every renew and the release
		-- (additive and optional; ReturnVisit reads the one the save had at join, before the first renew here).
		root.hatching.lastAt = math.floor(handle.adapter.now())
		stamp(root.hatching)
		if seen then
			local merged = clone(root.hatching)
			if pcall(Hatching.mergeFresh, merged, seen) then root.hatching = merged; seenWritten = seen
			else warn("Egg Drop: fresh merge skipped") end
		end
		-- Retention slice 9 (AwayState.markSeen): the away find's tap held in memory rides this write (pcall: never fails it)
		awayWritten = nil
		if awaySeen ~= nil then
			local merged = clone(root.hatching)
			if pcall(function() return require(script.Parent.AwayState).markSeen(merged, awaySeen) end) then root.hatching = merged; awayWritten = awaySeen
			else warn("Egg Drop: away seen merge skipped") end
		end
		-- Retention slice 11 v1 (code review, privacy; TreatState.prune): an earlier day's treat ids leave the save on this
		-- renew or release (no write of its own; pcall: never fails the lease)
		if type(root.hatching.treats) == "table" then
			local merged = clone(root.hatching)
			local okPrune, changed = pcall(require(script.Parent.TreatState).prune, merged, dayOf(handle.adapter.now()))
			if okPrune and changed then root.hatching = merged elseif not okPrune then warn("Egg Drop: treats prune skipped") end
		end
		return root
	end)
	handle.busy = false
	if ok and record and record.hatching and record.hatching.lease.token == handle.token then
		accept(handle, record)
		seenMerged(handle, seenWritten)
		if awayWritten ~= nil and handle.awaySeen == awayWritten then handle.awaySeen = nil end -- slice 9: now in the save
		if handle.pending and committed(handle.pending,handle.state)then
			handle.pending = nil
		end
		handle.status = if releasing then "Released" elseif handle.pending then "Retrying" else "Ready"
		return true, handle.status
	end
	if not ok then reason = "Retrying"; warn("Egg Drop hatching lease write failed:", record) end
	handle.status = reason
	return false, reason
end

function Hatching.renew(handle) return maintain(handle, false) end
function Hatching.release(handle) return maintain(handle, true) end

return Hatching
