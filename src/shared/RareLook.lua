-- Rare pets look rare across the garden (batch 2 lane C; artifacts/handoff-2026-12/FABLE-BRIEFS-2.md 3, PLAN-2's architect
-- row wins: "tier once per appearance token; nearest 6 on screen at ~4 Hz; emitter made once per pet; no catch-light on
-- Glitter; Old pal glint + golden guest count toward the 6; `rarelook=false`"). Pure and shared: the rules only. The
-- garden pass is PetMaterialCues (client), the inspect card's gem and Rarest line PetInspect / PetNameText.
--
-- One ladder, read from the rarest thing the pet WEARS right now (never what the player owns): its finish (paintMat),
-- its two colours (mainColour, secondaryColour) and its outfit pieces (wearables).
--   Common, Rare   nothing
--   Epic           a catch-light: one sparkle every 5 to 7 s, the Epic pill's colour, seen from 40 studs
--   Sparkle        two gold sparkles every 3 to 4 s, seen from 60 studs, and three at its feet on each landing or stop
--   Glimmer        R1's own look (PetMaterialCues `glimmer`), never this pass: it is not one of the 6
-- At most Cap (6) pets twinkle on one screen, nearest first, on screen only; the Old pal glint (G2, kind "glint") and the
-- golden guest (lane B, a forced "sparkle") take places among the 6. AliveBudget 1: Sparkle (and the golden guest)
-- inside 20 studs only, no Epic, no glint; 2: nothing. Reduced Motion: nothing (the gem on the card stays).
-- Guests never get it (the cast wears common things on purpose), except a forced tier (the golden guest).
local Shared=script.Parent
local RareLook={}
RareLook.Cap=6          -- twinkling pets on one screen (Epic, Sparkle, the glint and the golden guest together)
RareLook.Hz=4           -- the pick runs this often
RareLook.Rank=table.freeze({epic=1,sparkle=2,glimmer=3})
RareLook.Tiers=table.freeze({"epic","sparkle","glimmer"})
RareLook.Range=table.freeze({epic=40,sparkle=60,glint=40}) -- studs: nothing past the "seen from" range
RareLook.Near=20        -- AliveBudget 1: Sparkle only, inside this
-- The gem's colours: the Epic pill's (RackShop.Pill.epic), gold, and Glimmer's three (cycled over GemPeriod s).
RareLook.Gem=table.freeze({epic="#9B6BE8",sparkle="#FFD66B",glimmer=table.freeze({"#9FF3E6","#C9B8FF","#FFE9A6"})})
RareLook.GemPeriod=8
RareLook.GemSize=6      -- px
-- The emitter (the built-in spark the finds use) and each tier's beat: every `every` s (a range), `count` sparkles.
RareLook.Texture="rbxasset://textures/particles/sparkles_main.dds"
RareLook.Beat=table.freeze({
	epic=table.freeze({every=table.freeze({5,7}),count=1,size=.10,life=.5,colour="#9B6BE8"}),
	sparkle=table.freeze({every=table.freeze({3,4}),count=2,size=.10,life=.5,colour="#FFD66B"}),
})
-- Sparkle's star steps: three gold sparkles at its feet on each landing from a hop or stop after a walk.
RareLook.Steps=table.freeze({count=3,size=.08,life=.4,spread=.6,colour="#FFD66B",moving=1,air=.05})

local function rank(tier)return if type(tier)=="string"then RareLook.Rank[tier]or 0 else 0 end
-- A ColourCatalog / wearable rarity as a ladder tier (nil below Epic).
local function tierOfRarity(r)
	if r=="epic"then return "epic"end
	if r=="sparkle"or r=="legendary"then return "sparkle"end
	if r=="glimmer"then return "glimmer"end
	return nil
end
RareLook.tierOfRarity=tierOfRarity

-- Pure: the rarest thing an appearance token wears, or nil (nothing Epic or above). -> {tier, kind ("finish" | "colour" |
-- "item"), id, name}. Ties: the finish, then the main colour, the secondary colour, then outfit pieces in shop-tab order.
function RareLook.of(petId,appearance)
	if type(appearance)~="table"then return nil end
	local Colours=require(Shared.ColourCatalog)
	local best=nil
	local function offer(tier,kind,id,name)
		if tier and rank(tier)>rank(best and best.tier)then best={tier=tier,kind=kind,id=id,name=name}end
	end
	local mat=type(appearance.paintMat)=="string"and Colours.mat(appearance.paintMat)or nil
	if mat then offer(tierOfRarity(mat.tier),"finish",mat.id,mat.name)end
	for _,key in ipairs({"mainColour","secondaryColour"})do
		local row=type(appearance[key])=="string"and Colours.colour(appearance[key])or nil
		if row then offer(tierOfRarity(row.tier),"colour",row.id,row.name)end
	end
	local worn=appearance.wearables
	if type(worn)=="table"and type(petId)=="string"then
		local Wearables=require(Shared.WearableCatalog)
		local all=Wearables.forPet(petId,math.huge)
		for _,tab in ipairs(Wearables.Tabs)do
			local id=Wearables.equippedIn(petId,worn,tab.slot)
			local item=id and all.byId[id]
			if item then offer(tierOfRarity(item.rarity),"item",item.id,item.name)end
		end
	end
	return best
end
-- Pure: just the tier (nil below Epic).
function RareLook.tier(petId,appearance)local r=RareLook.of(petId,appearance);return r and r.tier or nil end

-- Pure: the signal this pet runs in the garden pass, or nil. `cue` is the pet's finish cue (PetMaterialCues.of): Glitter
-- already runs a rate-6 emitter, so its Epic catch-light is dropped (a Sparkle tier on a Glitter pet still twinkles).
-- Glimmer is R1's own look. `guest`: a garden guest (nothing, unless `forced`, the golden guest's tier).
function RareLook.signal(tier,cue,guest,forced)
	if type(forced)=="string"and(forced=="epic"or forced=="sparkle")then return forced end
	if guest==true then return nil end
	if tier=="sparkle"then return "sparkle"end
	if tier=="epic"and cue~="glitter"then return "epic"end
	return nil
end

-- Pure: may a candidate run at all at this distance and AliveBudget level? kind: "epic" | "sparkle" | "glint".
function RareLook.allowed(kind,distance,budget,reduced)
	if reduced==true then return false end
	local range=RareLook.Range[kind]
	if not range or type(distance)~="number"or distance~=distance or distance>range then return false end
	budget=tonumber(budget)or 0
	if budget>=2 then return false end
	if budget>=1 then return kind=="sparkle"and distance<=RareLook.Near end
	return true
end
-- Pure: the pick. candidates: {{key, kind, d (studs from the camera), screen (bool)}}. -> {[key]=true} for at most Cap,
-- the nearest first (ties: key order), on screen and allowed only.
function RareLook.pick(candidates,budget,reduced,cap)
	local list={}
	for _,c in ipairs(type(candidates)=="table"and candidates or {})do
		if type(c)=="table"and c.screen==true and RareLook.allowed(c.kind,c.d,budget,reduced)then table.insert(list,c)end
	end
	table.sort(list,function(a,b)
		if a.d~=b.d then return a.d<b.d end
		return tostring(a.key)<tostring(b.key)
	end)
	local out={}
	for index,c in ipairs(list)do
		if index>(cap or RareLook.Cap)then break end
		out[c.key]=true
	end
	return out
end
-- Pure: the next beat time after `now` for a tier, from `unit` in [0, 1).
function RareLook.nextAt(tier,now,unit)
	local beat=RareLook.Beat[tier]
	if not beat then return math.huge end
	local u=math.clamp(tonumber(unit)or .5,0,1)
	return(tonumber(now)or 0)+beat.every[1]+(beat.every[2]-beat.every[1])*u
end
-- Pure: a star step this frame? prev/now = {moving (bool), air (studs)}. A landing (air above Steps.air, now on the
-- ground) or a stop (was moving, now still).
function RareLook.stepped(prev,now)
	if type(prev)~="table"or type(now)~="table"then return false end
	local A=RareLook.Steps.air
	if(tonumber(prev.air)or 0)>A and(tonumber(now.air)or 0)<=A then return true end
	return prev.moving==true and now.moving~=true
end
-- Pure: the gem's colour (a hex) for a tier at time t (Glimmer cycles its three over GemPeriod s; Reduced Motion: the
-- first, held). nil below Epic.
function RareLook.gem(tier,t,reduced)
	if tier=="glimmer"then
		local C=RareLook.Gem.glimmer
		if reduced==true or type(t)~="number"then return C[1]end
		local i=math.floor((t%RareLook.GemPeriod)/RareLook.GemPeriod*#C)%#C+1
		return C[i]
	end
	return RareLook.Gem[tier or ""]
end
-- Pure: the inspect card's Rarest line ("Rarest: Pearl finish · Sparkle"), or nil. get = UICopy.get.
function RareLook.line(rarest,get)
	if type(rarest)~="table"or type(get)~="function"then return nil end
	local item=if rarest.kind=="finish"then get("rareLook.finish",{name=rarest.name})else rarest.name
	return get("rareLook.line",{item=item,tier=get("rareLook.tier."..rarest.tier)})
end
return table.freeze(RareLook)
