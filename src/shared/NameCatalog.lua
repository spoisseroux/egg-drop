-- Pet names (v2, V2-CUTE-ICONS-AND-NAMES-2026-11-20 section 2). A name is one or two curated
-- pieces; nobody ever types. Pieces belong to the account; the chosen name is saved per pet
-- (server: NameState). The server stores and sends piece ids, never text; every client builds
-- the text from this catalogue, so there is nothing to filter (see the text-filter note in
-- PLAY-BUILD / TODO for 2026-11-20).
--
-- Frozen at ship (architect review 2026-11-20): piece ids and their order are APPEND-ONLY and an
-- id is never reused or renamed (display text may change). A piece is retired with
-- `retired=true`, never deleted: it leaves the Names Egg pool but stays owned, usable and shown.
-- EggOrder (the restricted players' fixed order) is the egg pieces in catalogue order, so it is
-- append-only too. Bump PoolVersion whenever the egg pool's membership, a retirement or Price
-- changes (scripts/NameCatalog.spec.lua checks the ids against a committed golden list).
--
-- Lanes: starter (free with the first pet), egg (Names Egg, 8 Stars; any piece by its rarity, a repeat gives nothing
-- back), stat (any owned pet reaches the level), keeper (the best owned pet's total level; Champion: any
-- stat of any owned pet at 99), book (claimed collection book milestones).
--
-- Beta (63) row 8 (Spencer: "repeats with no refunds" / "and rarities for names too"): every egg piece has a rarity
-- (common / uncommon / rare / epic: the daily eggs' tiers) and the random egg rolls by the daily eggs' weights
-- (DailyRack.Weights: 18 / 12 / 6 / 2) over every piece, owned or not. The tier list and why each rare and epic piece
-- is one: artifacts/qa-2026-11-30-beta63/NAMES-RARITY.md. 18 / 10 / 8 / 4 pieces make the weight total 500, so every
-- chance is exact to one decimal (3.6%, 2.4%, 1.2%, 0.4%) and the 40 add up to exactly 100%. A retier changes the
-- odds: bump PoolVersion (the quote key also carries the weight total).
local Catalog={}

Catalog.Version=1
-- beta 61: 20 more egg pieces (40 in the pool). 3, Beta (62) row 8 (Spencer: "we should not be guaranteed to get a
-- new piece every time"): the random egg rolls over every piece in the pool, owned or not, so its odds changed; the bump
-- makes any quote shown under the old odds PoolChanged (no charge). 4, Beta (63) row 8: rarities (weighted odds) and
-- no refund for a repeat.
Catalog.PoolVersion=4
Catalog.Price=8
Catalog.Rarities=table.freeze({"common","uncommon","rare","epic"}) -- the daily eggs' tiers, likeliest first
Catalog.MaxPieces=2 -- a name is one or two different pieces
Catalog.Attribute="PetNames" -- the public board attribute: {v=1, pets={[petId]={ids}}}
Catalog.LaneOrder=table.freeze({"starter","egg","stat","keeper","book","guest"}) -- batch 2: "guest" (Golden)

local pieces={
	-- Starter (6).
	{id="biscuit",text="Biscuit",lane="starter"},{id="puddle",text="Puddle",lane="starter"},
	{id="tuesday",text="Tuesday",lane="starter"},{id="parade",text="Parade",lane="starter"},
	{id="button",text="Button",lane="starter"},{id="sprinkle",text="Sprinkle",lane="starter"},
	-- Names Egg (20, and 20 more after the book), in the restricted fixed order.
	{id="velvet",text="Velvet",lane="egg",rarity="uncommon"},{id="sidequest",text="Sidequest",lane="egg",rarity="epic"},
	{id="bureau",text="Bureau",lane="egg",rarity="rare"},{id="mooncrumb",text="Mooncrumb",lane="egg",rarity="rare"},
	{id="almost",text="Almost",lane="egg",rarity="rare"},{id="marmalade",text="Marmalade",lane="egg",rarity="uncommon"},
	{id="teacup",text="Teacup",lane="egg",rarity="common"},{id="thunderbun",text="Thunderbun",lane="egg",rarity="epic"},
	{id="noodle",text="Noodle",lane="egg",rarity="common"},{id="overture",text="Overture",lane="egg",rarity="rare"},
	{id="pocketful",text="Pocketful",lane="egg",rarity="uncommon"},{id="moonboots",text="Moonboots",lane="egg",rarity="rare"},
	{id="crumpet",text="Crumpet",lane="egg",rarity="common"},{id="detour",text="Detour",lane="egg",rarity="uncommon"},
	{id="waffle",text="Waffle",lane="egg",rarity="common"},{id="stardust",text="Stardust",lane="egg",rarity="rare"},
	{id="dumpling",text="Dumpling",lane="egg",rarity="common"},{id="keepsake",text="Keepsake",lane="egg",rarity="uncommon"},
	{id="apricot",text="Apricot",lane="egg",rarity="common"},{id="afterparty",text="Afterparty",lane="egg",rarity="epic"},
	-- Stats (18): per stat, levels 10, 25 and 50 on any owned pet.
	{id="cuddle",text="Cuddle",lane="stat",stat="heart",level=10},{id="sweetpea",text="Sweetpea",lane="stat",stat="heart",level=25},
	{id="heartsong",text="Heartsong",lane="stat",stat="heart",level=50},
	{id="bonk",text="Bonk",lane="stat",stat="power",level=10},{id="mighty",text="Mighty",lane="stat",stat="power",level=25},
	{id="thunderpaw",text="Thunderpaw",lane="stat",stat="power",level=50},
	{id="fizz",text="Fizz",lane="stat",stat="energy",level=10},{id="sparky",text="Sparky",lane="stat",stat="energy",level=25},
	{id="lightning",text="Lightning",lane="stat",stat="energy",level=50},
	{id="boing",text="Boing",lane="stat",stat="jump",level=10},{id="hopscotch",text="Hopscotch",lane="stat",stat="jump",level=25},
	{id="moonbounce",text="Moonbounce",lane="stat",stat="jump",level=50},
	{id="zoomies",text="Zoomies",lane="stat",stat="speed",level=10},{id="speedy",text="Speedy",lane="stat",stat="speed",level=25},
	{id="rocket",text="Rocket",lane="stat",stat="speed",level=50},
	{id="hmm",text="Hmm",lane="stat",stat="smarts",level=10},{id="clever",text="Clever",lane="stat",stat="smarts",level=25},
	{id="professor",text="Professor",lane="stat",stat="smarts",level=50},
	-- Keeper tiers (4): the best owned pet's total level; Champion is any stat at 99.
	{id="sprout",text="Sprout",lane="keeper",total=60},{id="bloom",text="Bloom",lane="keeper",total=150},
	{id="starbloom",text="Starbloom",lane="keeper",total=450},{id="champion",text="Champion",lane="keeper",anyLevel=99},
	-- Book (4): claimed collection book milestones (24 at ship; claims are never removed).
	{id="dogear",text="Dogear",lane="book",claimed=1},{id="bookworm",text="Bookworm",lane="book",claimed=10},
	{id="footnote",text="Footnote",lane="book",claimed=12},{id="librarian",text="Librarian",lane="book",claimed=24},
	-- Names Egg, pool 2 (beta 61 row 15, Fable's final list): 20 more, appended after the book (ids are append-only);
	-- EggOrder takes them after the first 20. Marshmallow and Snickerdoodle are the two pieces past 10 letters: the
	-- name tag and the reveal title shrink to fit them.
	{id="pickle",text="Pickle",lane="egg",rarity="common"},{id="pudding",text="Pudding",lane="egg",rarity="common"},
	{id="bramble",text="Bramble",lane="egg",rarity="common"},{id="maple",text="Maple",lane="egg",rarity="common"},
	{id="clover",text="Clover",lane="egg",rarity="common"},{id="pebble",text="Pebble",lane="egg",rarity="common"},
	{id="tumble",text="Tumble",lane="egg",rarity="common"},{id="peapod",text="Peapod",lane="egg",rarity="common"},
	{id="marshmallow",text="Marshmallow",lane="egg",rarity="uncommon"},{id="snickerdoodle",text="Snickerdoodle",lane="egg",rarity="epic"},
	{id="splash",text="Splash",lane="egg",rarity="common"},{id="pretzel",text="Pretzel",lane="egg",rarity="common"},
	{id="lantern",text="Lantern",lane="egg",rarity="uncommon"},{id="sunday",text="Sunday",lane="egg",rarity="common"},
	{id="mittens",text="Mittens",lane="egg",rarity="common"},{id="rumpus",text="Rumpus",lane="egg",rarity="uncommon"},
	{id="gazebo",text="Gazebo",lane="egg",rarity="rare"},{id="hiccup",text="Hiccup",lane="egg",rarity="uncommon"},
	{id="somewhat",text="Somewhat",lane="egg",rarity="rare"},{id="encore",text="Encore",lane="egg",rarity="uncommon"},
	-- Batch 2 lane C, the level top-up (FABLE-BRIEFS-2 4.1, Fable's names): per stat, levels 75 and 99 on any owned pet.
	-- `topup`: earned and listed only while Levels.topup() is on (an owned one always stays). Never sold, never rolled.
	{id="darling",text="Darling",lane="stat",stat="heart",level=75,topup=true},{id="starheart",text="Starheart",lane="stat",stat="heart",level=99,topup=true},
	{id="boulder",text="Boulder",lane="stat",stat="power",level=75,topup=true},{id="titan",text="Titan",lane="stat",stat="power",level=99,topup=true},
	{id="dynamo",text="Dynamo",lane="stat",stat="energy",level=75,topup=true},{id="supernova",text="Supernova",lane="stat",stat="energy",level=99,topup=true},
	{id="skyhop",text="Skyhop",lane="stat",stat="jump",level=75,topup=true},{id="cloudleap",text="Cloudleap",lane="stat",stat="jump",level=99,topup=true},
	{id="whoosh",text="Whoosh",lane="stat",stat="speed",level=75,topup=true},{id="comet",text="Comet",lane="stat",stat="speed",level=99,topup=true},
	{id="genius",text="Genius",lane="stat",stat="smarts",level=75,topup=true},{id="wizard",text="Wizard",lane="stat",stat="smarts",level=99,topup=true},
	-- Batch 2 (PLAN-2 "Golden guest"): lane "guest", granted only by meeting the golden guest (lane B's GuestDirector) and
	-- /unlockall. Never earned from progress, never in the Names Egg, never sold; hidden on the naming screen until owned.
	{id="golden",text="Golden",lane="guest"},
}
local byId,eggOrder,laneCount={},{},{}
for index,piece in ipairs(pieces)do
	piece.index=index
	assert(byId[piece.id]==nil,"duplicate name piece id "..piece.id)
	byId[piece.id]=table.freeze(piece)
	laneCount[piece.lane]=(laneCount[piece.lane]or 0)+1
	if piece.lane=="egg"then
		assert(table.find(Catalog.Rarities,piece.rarity),"egg piece without a rarity: "..piece.id)
		table.insert(eggOrder,piece.id)
	end
end
for index,piece in ipairs(pieces)do pieces[index]=byId[piece.id]end
Catalog.Pieces=table.freeze(pieces)
Catalog.ById=table.freeze(byId)
Catalog.EggOrder=table.freeze(eggOrder)
Catalog.LaneCount=table.freeze(laneCount)

function Catalog.piece(id)return if type(id)=="string"then byId[id]else nil end
function Catalog.text(id)local piece=Catalog.piece(id);return piece and piece.text or nil end
local function isOwned(owned,id)
	if type(owned)~="table"then return false end
	if owned[id]==true then return true end
	return table.find(owned,id)~=nil
end
-- A set from an owned list (or a set already).
function Catalog.ownedSet(owned)
	local set={}
	if type(owned)=="table"then
		for key,value in pairs(owned)do
			if type(value)=="string"then set[value]=true elseif value==true and type(key)=="string"then set[key]=true end
		end
	end
	return set
end

-- The text of a name from its ids. Any unknown id (an older catalogue on this client) shows the
-- fallback for the whole name, never half a name. Nil or empty ids = the fallback.
function Catalog.display(ids,fallback)
	if type(ids)~="table"or #ids==0 or #ids>Catalog.MaxPieces then return fallback end
	local words={}
	for _,id in ipairs(ids)do
		local text=Catalog.text(id)
		if not text then return fallback end
		table.insert(words,text)
	end
	return table.concat(words," ")
end

-- A valid choice for a rename: 0..2 known, distinct ids, each owned. Returns ok, reason.
function Catalog.validChoice(ids,owned)
	if type(ids)~="table"or #ids>Catalog.MaxPieces then return false,"InvalidName"end
	local count=0;for _ in pairs(ids)do count+=1 end
	if count~=#ids then return false,"InvalidName"end
	local seen={}
	for _,id in ipairs(ids)do
		if not byId[id]then return false,"UnknownPiece"end
		if seen[id]then return false,"SamePiece"end
		seen[id]=true
		if not isOwned(owned,id)then return false,"NotOwned"end
	end
	return true
end

-- Earned pieces (stat, keeper, book) for `progress` = {levels = { {statId=level,...} per owned
-- pet }, claimed = n}. Catalogue order, so the order ids are added is the same on every retry.
function Catalog.earned(piece,progress)
	local levels=type(progress)=="table"and type(progress.levels)=="table"and progress.levels or {}
	if piece.lane=="stat"then
		for _,pet in ipairs(levels)do if type(pet[piece.stat])=="number"and pet[piece.stat]>=piece.level then return true end end
		return false
	elseif piece.lane=="keeper"then
		for _,pet in ipairs(levels)do
			if piece.anyLevel then
				for _,level in pairs(pet)do if type(level)=="number"and level>=piece.anyLevel then return true end end
			else
				local total=0;for _,level in pairs(pet)do if type(level)=="number"then total+=level end end
				if total>=piece.total then return true end
			end
		end
		return false
	elseif piece.lane=="book"then
		return type(progress.claimed)=="number"and progress.claimed>=piece.claimed
	end
	return false
end
-- Batch 2 lane C: `topup` (nil asks Levels.topup()) adds the level 75 and 99 stat pieces; off, they are never earned.
function Catalog.earnedIds(progress,topup)
	if topup==nil then topup=Catalog.topupOn()end
	local result={}
	for _,piece in ipairs(pieces)do
		if(piece.lane=="stat"or piece.lane=="keeper"or piece.lane=="book")and(topup==true or not piece.topup)and Catalog.earned(piece,progress)then table.insert(result,piece.id)end
	end
	return result
end
-- Batch 2 lane C: the level top-up switch (read lazily: Levels loads FeatureFlags and Places).
function Catalog.topupOn()
	local ok,on=pcall(function()return require(script.Parent.Levels).topup()end)
	return ok and on==true
end
-- Batch 2 lane C: is a piece listed for a player who owns `ownedSet`? A top-up piece only while the top-up is on, a guest
-- piece only once owned; an owned piece always is. (Retired pieces: the caller's own rule.)
function Catalog.listed(piece,ownedSet,topup)
	if type(piece)~="table"then return false end
	if type(ownedSet)=="table"and ownedSet[piece.id]then return true end
	if piece.lane=="guest"then return false end
	if piece.topup then
		if topup==nil then topup=Catalog.topupOn()end
		return topup==true
	end
	return true
end
function Catalog.starterIds()
	local result={}
	for _,piece in ipairs(pieces)do if piece.lane=="starter"then table.insert(result,piece.id)end end
	return result
end

-- Beta (62) row 8: the random Names Egg's pool, every egg piece not retired (owned or not), in EggOrder; one already
-- owned is a repeat (beta (63) row 8: nothing back).
function Catalog.pool()
	local result={}
	for _,id in ipairs(eggOrder)do if not byId[id].retired then table.insert(result,id)end end
	return result
end
-- Beta (63) row 8: the tier weights are the daily eggs' own (DailyRack.Weights), read on first use so this module
-- never loads DailyRack's catalogue chain while it is itself loading.
local rackWeights=nil
function Catalog.weights()
	if not rackWeights then rackWeights=require(script.Parent.DailyRack).Weights end
	return rackWeights
end
-- An egg piece's rarity (nil for a piece from another lane or an unknown id).
function Catalog.rarity(id)
	local piece=Catalog.piece(id)
	return if piece and piece.lane=="egg"then piece.rarity else nil
end
-- An egg piece's roll weight (its rarity's; 0 for anything else, so it is never rolled).
function Catalog.weight(id)
	local rarity=Catalog.rarity(id)
	return if rarity then Catalog.weights()[rarity]or 0 else 0
end
-- The random egg's odds as exact integers over the pool: {total, rows = {{id, rarity, weight}} (pool order),
-- tiers = {{rarity, count, weight}} (Rarities order, only tiers with pieces)}. A piece's chance is weight / total.
function Catalog.odds()
	local rows,total,counts={},0,{}
	for _,id in ipairs(Catalog.pool())do
		local rarity,weight=Catalog.rarity(id),Catalog.weight(id)
		table.insert(rows,{id=id,rarity=rarity,weight=weight})
		total+=weight
		counts[rarity]=(counts[rarity]or 0)+1
	end
	local tiers={}
	for _,rarity in ipairs(Catalog.Rarities)do
		if counts[rarity]then table.insert(tiers,{rarity=rarity,count=counts[rarity],weight=Catalog.weights()[rarity]or 0})end
	end
	return {total=total,rows=rows,tiers=tiers}
end
-- One piece's chance in percent (weight / total x 100; 0 for a piece not in the pool).
function Catalog.percent(id)
	local odds=Catalog.odds()
	local weight=if table.find(Catalog.pool(),id)then Catalog.weight(id)else 0
	return if odds.total>0 then weight/odds.total*100 else 0
end
-- The disclosed text of each tier's per-piece chance (OddsText.precise: exact as "3.6%", else four significant
-- digits; every piece of a tier reads the same). -> {[rarity] = text}, rounded (any shown value was rounded: show
-- the "may not add up" note).
function Catalog.tierText()
	local OddsText=require(script.Parent.OddsText)
	local odds=Catalog.odds()
	local out,rounded={},false
	for _,tier in ipairs(odds.tiers)do
		if odds.total>0 and tier.weight>0 then
			local text,r=OddsText.precise(tier.weight/odds.total*100)
			out[tier.rarity]=text
			rounded=rounded or r==true
		else out[tier.rarity]="0%"end
	end
	return out,rounded
end
-- One piece's disclosed chance ("1.2%"), or nil when it is not in the random pool.
function Catalog.chanceText(id)
	if not table.find(Catalog.pool(),id)then return nil end
	return Catalog.tierText()[Catalog.rarity(id)or ""]
end
-- The egg pieces still to find: not owned and not retired, in EggOrder (the restricted fixed order's pool).
function Catalog.remaining(owned)
	local set=Catalog.ownedSet(owned)
	local result={}
	for _,id in ipairs(eggOrder)do if not set[id]and not byId[id].retired then table.insert(result,id)end end
	return result
end
function Catalog.selectionMode(restricted)return if restricted==false then "random"else "fixed"end
-- Fixed mode: the first piece of the list (the server passes `remaining`: never a repeat). Random (beta (63) row 8):
-- one piece of the list by its rarity's weight, from `unit` in [0, 1) on the exact integer weights (the server passes
-- Catalog.pool(): a repeat can come). A list with no weight (no egg pieces) rolls nothing.
function Catalog.pick(remaining,mode,unit)
	local n=#remaining
	if n==0 then return nil end
	if mode~="random"then return remaining[1]end
	if type(unit)~="number"or unit~=unit then return nil end
	local total=0
	for _,id in ipairs(remaining)do total+=Catalog.weight(id)end
	if total<=0 then return nil end
	local r=math.clamp(math.floor(unit*total),0,total-1)
	for _,id in ipairs(remaining)do
		local w=Catalog.weight(id)
		if r<w then return id end
		r-=w
	end
	return nil
end
-- The quote the card showed. Any commit moves the count and serial, so a stale quote is
-- "PoolChanged" with no charge. Random mode also carries the weight total (beta (63) row 8: a retuned weight is a
-- changed pool even if nobody bumped PoolVersion). At most ~45 characters (the request caps it at 64).
function Catalog.quoteKey(mode,remaining,serial)
	local n=if type(remaining)=="table"then #remaining else 0
	local nextId=if mode~="random"and n>0 then remaining[1]else ""
	return string.format("%d|%d|%s|%d|%s|%d|%d",Catalog.PoolVersion,Catalog.Price,if mode=="random"then "r"else "f",n,nextId,
		if type(serial)=="number"and serial==serial and serial>=0 and serial%1==0 then serial else 0,
		if mode=="random"then Catalog.odds().total else 0)
end

-- What unlocks a piece, for the locked tile and the hint: {lane, stat?, level?, total?, anyLevel?, claimed?}.
function Catalog.requirement(id)
	local piece=Catalog.piece(id)
	if not piece then return nil end
	return {lane=piece.lane,stat=piece.stat,level=piece.level,total=piece.total,anyLevel=piece.anyLevel,claimed=piece.claimed}
end

return table.freeze(Catalog)
