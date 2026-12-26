-- The rack eggs in Hatch eggs, the client half (artifacts/qa-2026-11-28-rotation/ROTATION-BRIEF.md sections 3 and 4,
-- ARCH-REVIEW-ROTATION 1, 2, 9-12; switch DailyRack "rack"; slice 2: ROTATION-2-BRIEF 1-5, ARCH-REVIEW-ROTATION-2 5).
-- The server owns the rack (DailyRack, RackState): the client draws only the snapshot `public.rack` = {day, price, mode,
-- broken, last, outfit, pets[petId] = view, toy?, deck?} and sends back what the player saw. No clock is read here and
-- no time is ever shown (kid safety: "New picks every day" and "They come back", never a countdown). Off (no `rack` in
-- the snapshot): nothing here is reached; the shop is today's.
-- Three eggs share the buyer, the answers and the sheet. Each is its own Hatch eggs tile (the tile id is the egg id the
-- request sends) with its own snapshot view:
--   outfit     public.rack.outfit (or pets[petId]); its price is rack.price; a tile while `rack` is there
--   toycolour  public.rack.toy  (rack_toys on): toy colours; a tile once the player owns a toy
--   deck       public.rack.deck (rack_deck on): plates and ball themes; a tile after the Welcome round (Rack.namesReady)
--   toy        public.rack.toyEgg (toy_daily on, beta 54 note 5): the daily Toy Egg, today's toys in colours. It takes the
--              Toy Egg's own tile in place (tile id "toy", so the gift chain's pointer is unchanged) and the Toy Colour
--              Egg's tile goes (it folds in). "toy" is a rack tile only while the snapshot carries `toyEgg`: isTile(id,
--              state) needs the snapshot.
--   pal        public.rack.pal  (the Pal Egg, artifacts/pals-2026-12-26/PLAN.md): one new pal per egg, first on the list; a
--              tile only while its view is there. Its price is by pals owned, 0 for the first; it is never a banked egg.
-- No egg on a call = the Outfit Egg, exactly as slice 1.
-- Pure first (scripts/RackShop.spec.lua, RackShop2.spec.lua): the tiles, the request and its id, the answers, the odds
-- rows, the Today's picks sheet's cards (wearable, toy, plate, ball), the Paint Egg's odds under look_daily /
-- look_nopity. Then the buyer (one press in flight, a retry reuses its id) and mount(deps), which init wires once: the
-- press, the answer, the egg out of the machine (every egg cranks), the reveal on the regular hatch stage (GiftStage),
-- "Wear it!" / "Use it!".
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local OddsText=require(Shared:WaitForChild("OddsText"))
local Copy=require(Shared:WaitForChild("UICopy"))
local Wear=require(Shared:WaitForChild("WearableCatalog"))
local LookEgg=require(Shared:WaitForChild("LookEggCatalog"))
local PalEgg=require(Shared:WaitForChild("PalEgg"))
local Rack={}
Rack.Egg="outfit"
Rack.Tile="outfit"   -- the Outfit Egg's Hatch eggs tile id
Rack.Tries=4         -- one press resends its request (the same id) at most this many times
Rack.RetryAfter=.8   -- s before a resend (the server spaces hatch requests .3 s apart)
Rack.Timeout=20      -- s with no answer: resend (the same id), then give up kindly
Rack.Rank=table.freeze({common=1,uncommon=2,rare=3,epic=4,legendary=5,glimmer=6})
-- Rarity pills (ROTATION-BRIEF 3): Common grey, Uncommon green, Rare blue, Epic purple, Sparkle gold; slice R1's
-- Glimmer aqua (FABLE-BRIEFS 3.3).
Rack.Pill=table.freeze({common="#9AA3B2",uncommon="#5CC27A",rare="#4F8DF5",epic="#9B6BE8",legendary="#F0B429",glimmer="#9FF3E6"})
Rack.Columns=table.freeze({phone=2,desktop=3}) -- beta 58: RackPicksLayout draws 4 on a sheet 960 wide and up
Rack.Live=table.freeze({phone=10,desktop=12}) -- previews on cards at once (beta 58: RackPicksLayout.live)
-- The eggs, in tile order. Words are UICopy keys: name (the tile), title (the sheet), label / line (the pane's odds),
-- rest / restButton (every pick owned), full / fullButton (the closet or shelf at its cap), done (a RackDone answer),
-- use (the reveal's key) and worn (its toast). shell: the machine's drop; press: the buy action that cranks it.
Rack.Tiles=table.freeze({"outfit","toycolour","deck","toy","paint","pal"})
Rack.Kinds=table.freeze({
	outfit=table.freeze({name="hatch.egg.outfit.name",title="rack.title",label="rack.label",line="rack.line",rest="rack.rest",
		restButton="rack.restButton",full="rack.answer.full",fullButton="rack.full",done="rack.answer.done",use="rack.reveal.wear",
		worn="rack.reveal.worn",shell="Hue",press="lookBuy"}),
	toycolour=table.freeze({name="rack.toy.title",title="rack.toy.title",label="rack.toy.label",line="rack.toy.line",rest="rack.toy.rest",
		restButton="rack.toy.restButton",full="rack.deck.full",fullButton="rack.deck.fullButton",done="rack.toy.rest",use="rack.toy.use",
		worn="rack.toy.worn",shell="Toy",press="toyBuy",field="toy"}),
	deck=table.freeze({name="rack.deck.title",title="rack.deck.title",label="rack.deck.label",line="rack.deck.line",rest="rack.deck.rest",
		restButton="rack.deck.restButton",full="rack.deck.full",fullButton="rack.deck.fullButton",done="rack.deck.rest",use="rack.deck.use",
		worn="rack.deck.worn",shell="Hue",press="lookBuy",field="deck"}),
	toy=table.freeze({name="rack.toyEgg.name",title="rack.toyEgg.title",label="rack.toyEgg.label",line="rack.toyEgg.line",
		rest="rack.toyEgg.rest",restButton="rack.toyEgg.restButton",full="rack.deck.full",fullButton="rack.deck.fullButton",
		done="rack.toyEgg.rest",use="rack.toy.use",worn="rack.toyEgg.worn",shell="Toy",press="toyBuy",field="toyEgg"}),
	-- The colour system (COLOUR-SYSTEM-PLAN.md, switch rack_colours): the Paint Egg as a rack egg, public.rack.paint.
	paint=table.freeze({name="hatch.egg.paint.name",title="colours.egg.title",label="colours.egg.label",line="colours.egg.line",
		rest="colours.egg.rest",restButton="colours.egg.restButton",full="colours.egg.full",fullButton="colours.egg.fullButton",
		done="colours.egg.rest",use="colours.reveal.use",worn="colours.reveal.worn",shell="Hue",press="lookBuy",field="paint"}),
	-- The Pal Egg, public.rack.pal: never full; the reveal is PalReveal's (GiftStage hands it over), its button is Meet.
	pal=table.freeze({name="hatch.egg.pal.name",title="palEgg.title",label="palEgg.label",line="palEgg.line",rest="palEgg.rest",
		restButton="palEgg.restButton",full="palEgg.rest",fullButton="palEgg.restButton",done="palEgg.rest",use="hatch.egg.pal.name",
		worn="palEgg.saved",shell="Hue",press="lookBuy",field="pal"}),
})
-- Is `id` a rack tile in this snapshot (architect review 6: every caller passes `state`)? "toy" is one only while the
-- snapshot carries the daily Toy Egg (`rack.toyEgg`); without it, "toy" is the flat Toy Egg. The others are rack eggs
-- by id (their tiles only show while their views are there: Rack.tiles). "pal" too only while its view is there.
function Rack.isTile(id,state)
	if type(id)~="string"or Rack.Kinds[id]==nil then return false end
	if id=="toy"or id=="pal"then return Rack.eggView(state,id)~=nil end
	return true
end
local function kindOf(egg)return if type(egg)=="string"and Rack.Kinds[egg]then egg else Rack.Egg end
Rack.kindOf=kindOf
-- An egg this build does not know (a later build's, named in a saved `last` or an answer): its reveal is skipped, never
-- shown as an Outfit Egg (architect review 8). No egg at all is still the Outfit Egg (slice 1's records).
function Rack.unknownEgg(egg)return type(egg)=="string"and Rack.Kinds[egg]==nil end
local function shared(name)
	local module=Shared:FindFirstChild(name)
	if not module then return nil end
	local ok,value=pcall(require,module)
	return if ok then value else nil
end

-- ── The snapshot ─────────────────────────────────────────────────────────────────────────────────────────────────────
function Rack.on(state)
	local r=type(state)=="table"and state.rack or nil
	return type(r)=="table"and type(r.pets)=="table"
end
-- The Outfit Egg's view: `petId`'s, else the pet that is out (`outfit`).
function Rack.view(state,petId)
	if not Rack.on(state)then return nil end
	local r=state.rack
	local v=(type(petId)=="string"and r.pets[petId])or r.outfit
	return if type(v)=="table"and type(v.items)=="table"then v else nil
end
-- The view an egg sells from: the Outfit Egg's (Rack.view), else rack.toy / rack.deck while their switches put them in.
function Rack.eggView(state,egg,petId)
	egg=kindOf(egg)
	if egg=="outfit"then return Rack.view(state,petId)end
	if not Rack.on(state)then return nil end
	local v=state.rack[Rack.Kinds[egg].field]
	return if type(v)=="table"and type(v.items)=="table"then v else nil
end
-- The pet that is out (the toy and deck eggs bind it: the server checks it is owned and writes it in `last`).
function Rack.outPet(state,fallback)
	local r=if Rack.on(state)then state.rack else nil
	local out=r and type(r.outfit)=="table"and r.outfit.pet or nil
	return if type(out)=="string"then out else fallback
end
-- An egg's price: the Outfit Egg's is rack.price (slice 1), the others' their own view's.
function Rack.price(state,egg)
	egg=kindOf(egg)
	if not Rack.on(state)then return nil end
	if egg=="outfit"then return tonumber(state.rack.price)end
	local v=Rack.eggView(state,egg)
	return v and tonumber(v.price)or nil
end
-- The Pal Egg is on sale at price 0 now (the first pal is free): its FREE sticker. Not a bank (Rack.freeBank never names it).
function Rack.palFree(state)
	local v=Rack.eggView(state,"pal")
	return v~=nil and v.rest~=true and v.broken~=true and state.rack.broken~=true and tonumber(v.price)==0
end
-- How many pals the egg gives in all: the ones left in it and the ones owned.
function Rack.palTotal(view)
	return if type(view)=="table"and type(view.items)=="table"then #view.items+(tonumber(view.owned)or 0)else 0
end
-- "6/6" once the egg has nothing left to give, else nil (also for a rack that is only resting).
function Rack.palFound(state)
	local view=Rack.eggView(state,"pal")
	if not view or view.rest~=true or #view.items>0 then return nil end
	local total=Rack.palTotal(view)
	return total.."/"..total
end
-- May this snapshot's Pal Egg pick itself in Hatch eggs (architect review)? Only its free first pal, for a save that has
-- graduated (TeachMarks `done`: never in the first session), and never over a gift egg, a hatch or a save.
function Rack.palAim(state,gift)
	if gift~=nil or type(state)~="table"or state.lastHatch~=nil or state.status=="Busy"then return false end
	return Rack.palFree(state)and require(script.Parent.HatchThree).graduated(state)
end
-- The guarantee line: "Always a new pal. All 6 in 6 eggs."
function Rack.palLine(view)
	local count=Rack.palTotal(view)
	return if count>1 then Copy.get("palEgg.line",{count=count})else Copy.get("palEgg.lineOne")
end
-- Owns a toy (the Toy Colour Egg's tile, ROTATION-2-BRIEF 4)? Any known toy unlocked, the "none" default aside.
function Rack.ownsToy(state)
	local unlocks=type(state)=="table"and state.toyUnlocks or nil
	if type(unlocks)~="table"then return false end
	local Toys=shared("ToyCatalog")
	for id,on in pairs(unlocks)do
		if on==true and type(id)=="string"and id~="none"and(not Toys or Toys.known(id))then return true end
	end
	return false
end
-- The Snack gift recorded (the Deck Egg's tile)? A save never owed the chain (older, gifts off) has nothing to wait for.
function Rack.snackDone(state)
	local g=type(state)=="table"and state.gifts or nil
	if type(g)~="table"or g.owed~=true then return true end
	return(type(g.granted)=="table"and g.granted.snack==true)or type(g.snack)=="table"
end
-- The rack tiles on Hatch eggs for this snapshot, in Rack.Tiles order (ROTATION-2-BRIEF 4). Beta 54 note 5: with the
-- daily Toy Egg there, it is the "toy" tile and the Toy Colour Egg has no tile (one egg).
function Rack.tiles(state)
	local out={}
	if not Rack.on(state)then return out end
	local daily=Rack.eggView(state,"toy")~=nil
	table.insert(out,"outfit")
	if not daily and Rack.eggView(state,"toycolour")and Rack.ownsToy(state)then table.insert(out,"toycolour")end
	-- beta 61 row 13 ("were still missing a deck egg"): after the Welcome round like the Names Egg, not held to the chain
	if Rack.eggView(state,"deck")and Rack.namesReady(state)then table.insert(out,"deck")end
	if daily then table.insert(out,"toy")end
	if Rack.eggView(state,"paint")then table.insert(out,"paint")end
	if Rack.eggView(state,"pal")then table.insert(out,"pal")end
	return out
end
-- ── The weekly Daily egg (Fable WEEKLY-DAILY-EGG "Revised 12-03"; FeatureFlags.DeckDailyEgg) ───────────────────────
-- The snapshot's `dailyEgg` = {days, need, granted, banked} (no key while the switch is off). A banked egg is hatched
-- through the Paint Egg's free mode (a request with free = true at price 0). The gift chain goes first: while a gift egg
-- waits (EggHatchView's GiftShop.mode), `gift` is true and nothing here offers the free egg (one FREE sticker at a time).
Rack.DailyTile="paint"
-- The banked count (0 when the key is missing or malformed).
function Rack.dailyBanked(state)
	local d=type(state)=="table"and state.dailyEgg or nil
	local n=type(d)=="table"and tonumber(d.banked)or 0
	return if n and n>=1 and n%1==0 then n else 0
end
-- Why a banked egg cannot be hatched right now: "rest" (today's picks all owned: RackDone), "full" (the colour shelf:
-- ShelfFull), "notReady" (no Paint Egg view, a broken rack), or nil when it can. Slice 6: `egg` (default the Paint Egg)
-- for Days together's banked Toy Egg too.
function Rack.dailyBlock(state,egg)
	local view=Rack.eggView(state,egg or Rack.DailyTile)
	if not view or view.broken==true or state.rack.broken==true then return "notReady"end
	if view.rest==true then return "rest"end
	if view.full==true then return "full"end
	return nil
end
-- The free egg can be hatched now: one banked, no gift chain egg waiting, the Paint Egg sellable. -> the banked count.
function Rack.dailyOffer(state,gift)
	if gift then return nil end
	local banked=Rack.dailyBanked(state)
	if banked<1 or Rack.dailyBlock(state)~=nil then return nil end
	return banked
end
-- The tile that wears the FREE sticker for the Daily egg (nil: none; the gift chain's own sticker is EggHatchView's).
function Rack.dailyTile(state,gift)return if Rack.dailyOffer(state,gift)then Rack.DailyTile else nil end
-- Retention slice 6 (Days together): the eggs its milestones banked (public.days.eggs: the Toy Egg on day 3, the Paint
-- Egg on day 7 or stamp seven; the Comeback slice: the Outfit Egg on day 14). A free pull sends bank = "days"
-- (HatchProgress.rackEgg). 0 with no snapshot key.
Rack.DaysEggs=table.freeze({toy=true,paint=true,outfit=true})
function Rack.daysBanked(state,egg)
	local days=type(state)=="table"and state.days or nil
	local eggs=type(days)=="table"and type(days.eggs)=="table"and days.eggs or nil
	local n=if eggs and Rack.DaysEggs[egg]then tonumber(eggs[egg])else 0
	return if n and n>=1 and n%1==0 then n else 0
end
-- Retention slice 10 (the Friend Egg): banked Friend Eggs (public.invite.eggs), a free pull of the Outfit Egg with
-- bank = "friend" (HatchProgress.rackEgg). 0 with no snapshot key or for any other egg.
Rack.FriendTile="outfit"
function Rack.friendBanked(state,egg)
	if egg~=Rack.FriendTile then return 0 end
	local invite=type(state)=="table"and state.invite or nil
	local n=type(invite)=="table"and tonumber(invite.eggs)or 0
	return if n and n>=1 and n%1==0 then n else 0
end
-- Which bank a press of `egg` spends now: "daily" (the weekly Daily egg, the Paint Egg), "days", "friend" (slice 10, the
-- Outfit Egg) or nil (a paid press). Never while a gift chain egg waits, never while the egg cannot be hatched (RackDone,
-- ClosetFull, ShelfFull: a tease).
function Rack.freeBank(state,egg,gift)
	if gift then return nil end
	if egg==Rack.DailyTile and Rack.dailyOffer(state,false)then return "daily"end
	if Rack.daysBanked(state,egg)>=1 and Rack.dailyBlock(state,egg)==nil then return "days"end
	if Rack.friendBanked(state,egg)>=1 and Rack.dailyBlock(state,egg)==nil then return "friend"end
	return nil
end
-- Slice 10: the Friend Egg's line on the Outfit Egg's pane while its free pull is next: "{count} Friend Eggs waiting"
-- with 2 or more, else "A Friend Egg from {name}!" when the snapshot has the name (nil: no line).
function Rack.friendLine(state)
	local n=Rack.friendBanked(state,Rack.FriendTile)
	if n>=2 then return Copy.get("friendEgg.more",{count=n})end
	local from=type(state)=="table"and type(state.invite)=="table"and state.invite.from or nil
	if n==1 and type(from)=="string"and from~=""then return Copy.get("friendEgg.from",{name=from})end
	return nil
end
-- Does tile `id` wear the FREE sticker (the Daily egg or a Days together egg)?
function Rack.freeOn(state,id,gift)return Rack.freeBank(state,id,gift)~=nil end
-- The menu's "Gift waiting" row for the Daily egg: its line, only while the egg can be hatched (WEEKLY-DAILY-EGG revised:
-- hidden while it cannot, it would lead to a button that says no).
function Rack.dailyRow(state,gift)return if Rack.dailyOffer(state,gift)then Copy.get("deck.daily.egg.row")else nil end
-- The colour system: the old Paint Egg's tile ("look") stays on the list beside the new one only while a saved Paint
-- Egg result is waiting to be opened (pendingHueResult), so it still reaches its reveal and acknowledge (review 7).
function Rack.keepLook(state)return type(state)=="table"and state.pendingHueResult~=nil end
-- The Hatch eggs list (`base`, EggHatchView's liveOrder) with this snapshot's rack tiles: the Outfit Egg before the
-- Paint Egg (slice 1), the Toy Colour Egg right after the Toy Egg, the Deck Egg after the Paint Egg (before the Snacks).
Rack.New=table.freeze({toycolour=true,deck=true,paint=true,name=true,pal=true}) -- tiles that wear the client-local "New" dot until first opened
-- The rack's part of the list (below, Rack.order adds the Names Egg after it).
local function rackOrder(base,state)
	local tiles=Rack.tiles(state)
	if #tiles==0 then return base end
	local order=table.clone(base)
	local function after(id,anchor,offset)
		if not table.find(tiles,id)then return end
		local at=table.find(order,anchor)
		table.insert(order,if at then at+offset else #order+1,id)
	end
	after("outfit","look",0)
	after("toycolour","toy",1)
	-- the colour system: the new Paint Egg takes the old one's place (which leaves unless its result waits: keepLook)
	if table.find(tiles,"paint")then
		after("paint","look",0)
		local look=table.find(order,"look")
		if look and not Rack.keepLook(state)then table.remove(order,look)end
	end
	after("deck",if table.find(order,"look")then "look"else "paint",1)
	-- the daily Toy Egg takes the Toy Egg's own place (the same tile id); a list without it gets it first
	if table.find(tiles,"toy")and not table.find(order,"toy")then table.insert(order,1,"toy")end
	-- the Pal Egg leads the list
	if table.find(tiles,"pal")then table.insert(order,1,"pal")end
	return order
end

-- ── The Names Egg's tile (beta 57 notes: "dont we need a names egg??"; Spencer: "Yes, add it") ─────────────────────
-- Not a rack egg: it sells from the snapshot's `names` (NameState.public: remaining, mode, next, price, quoteKey) and
-- its press is the naming screen's own nameEggBuy (NameScreen.mount's shopBuy: the same quote, op id, retry and Stars
-- debit). A name piece is a look, so its tile sits in the Looks group right after the Paint Egg. Onboarding: beta 60 row 9
-- (Spencer: "we're still missing the names egg?"): the tile is there whenever Hatch eggs opens after the Welcome round
-- (Rack.namesReady: the first gift granted or a round played), not held until the whole chain like the Deck Egg; only
-- its New dot waits for the chain (Rack.newDot), so the tutorial's own eggs keep the eye.
-- Pure (RackShop.spec): the tile, its place, price, odds rows and button. No clock, no pressure words.
Rack.NamesTile="name"
function Rack.namesView(state)
	local names=type(state)=="table"and state.names or nil
	return if type(names)=="table"then names else nil
end
-- After the Welcome round: a save never owed the chain, any gift granted (or recorded), or a round played.
function Rack.namesReady(state)
	if type(state)~="table"then return false end
	if Rack.snackDone(state)then return true end
	local g=state.gifts
	local granted=type(g)=="table"and type(g.granted)=="table"and g.granted or {}
	for _,kind in ipairs({"outfit","paint","toy","snack"})do
		if granted[kind]==true or(type(g)=="table"and type(g[kind])=="table")then return true end
	end
	local stats=type(state.stats)=="table"and state.stats or nil
	return stats~=nil and(tonumber(stats.rounds)or 0)>0
end
function Rack.namesOn(state)return Rack.namesView(state)~=nil and Rack.namesReady(state)end
-- The client-local "New" dot on a tile (EggHatchView.paintNewDot): the Rack.New tiles, the Names Egg's and the Deck
-- Egg's only once the gift chain is done (Rack.snackDone; beta 60 row 9, beta 61 row 13).
function Rack.newDot(id,state)
	if Rack.New[id]~=true then return false end
	if id==Rack.NamesTile or id=="deck"then return Rack.snackDone(state)end
	return true
end
function Rack.namesPrice(state)
	local names=Rack.namesView(state)
	local price=names and tonumber(names.price)
	if price then return price end
	local Names=shared("NameCatalog")
	return Names and Names.Price or 8
end
local function namesLeft(names)return if type(names)=="table"and type(names.remaining)=="table"then names.remaining else {}end
-- The pane's odds block, the same figures the naming screen's egg card shows (NameScreen.eggOdds): random = every
-- piece in the egg (beta (62) row 8, Spencer: "we should not be guaranteed to get a new piece every time"; by rarity
-- since beta (63) row 8, below); restricted
-- players (fixed mode, F1 policy) never roll and see the next piece instead; every piece owned there = "All name
-- pieces collected". calm: the per line keeps its own case.
-- Beta 61 row 15: the last row, "See every piece ›", opens the sheet of every piece in the egg (NamePiecesSheet;
-- EggHatchView draws a row with `open` as a button).
function Rack.namesSeeAll()
	return {id="all",name=Copy.get("names.sheet.see").." ›",value="",info=true,open="names"}
end
-- Beta (63) row 8 (Spencer: "repeats with no refunds" / "and rarities for names too"): the random block is one row per
-- rarity tier, likeliest first: the rarity pill (the Customization picks' colours), "×18" (how many pieces) and each
-- piece's exact chance (NameCatalog.tierText: the 40 add up to 100%); then the pieces left and See every piece (the
-- sheet lists every piece with its own pill and %). A repeat gives nothing back, and every piece owned rests the egg
-- (random or fixed): "All name pieces collected".
function Rack.namesOdds(state)
	local names=Rack.namesView(state)
	local per=Copy.get("names.egg.shopPer")
	if not names then return {rows={},per=per,calm=true,empty=Copy.get("names.egg.notReady")}end
	local remaining=namesLeft(names)
	if #remaining==0 then return {rows={},per=per,calm=true,empty=Copy.get("names.egg.all"),all=true}end
	if names.mode~="random"then
		local nextId=if type(names.next)=="string"then names.next else remaining[1]
		local Names=shared("NameCatalog")
		local piece=(Names and Names.text(nextId))or "?"
		return {rows={{id="next",name=Copy.get("names.egg.next",{piece=piece}),value="",piece=nextId},
			{id="order",name=Copy.get("names.egg.order"),value="",info=true},Rack.namesSeeAll()},per=per,calm=true,restricted=true,
			note=Copy.get("names.egg.fixedLine")}
	end
	local Names=shared("NameCatalog")
	local rows={}
	local rounded=false
	if Names then
		local texts,r=Names.tierText()
		rounded=r==true
		for _,tier in ipairs(Names.odds().tiers)do
			local each=texts[tier.rarity]or "0%"
			local word=Rack.rarityName(tier.rarity)
			table.insert(rows,{id="tier_"..tier.rarity,name=Copy.get("names.egg.tier",{count=tier.count}),value=each,rarity=tier.rarity,
				pill=word,count=tier.count,label=Copy.get("names.egg.tierLabel",{rarity=word,count=tier.count,each=each})})
		end
	end
	table.insert(rows,{id="left",name=Copy.get("names.egg.left",{count=#remaining}),value="",info=true})
	if rounded then table.insert(rows,{id="rounded",name=Copy.get("hatch.odds.rounded"),value="",info=true})end
	table.insert(rows,Rack.namesSeeAll())
	return {rows=rows,per=per,calm=true,note=Copy.get("names.egg.randomLine"),rounded=rounded}
end
-- The pane's button: {text, enabled, short (Stars missing: the "need more Stars" card), price, all}.
function Rack.namesAction(state)
	local names=Rack.namesView(state)
	if not names then return {text=Copy.get("rack.notReady"),enabled=false}end
	-- beta (63) row 8: a repeat gives nothing back, so with every piece owned the egg rests (random or fixed)
	if #namesLeft(names)==0 then return {text=Copy.get("names.egg.allShort"),enabled=false,all=true}end
	local price=Rack.namesPrice(state)
	local text=Copy.get("rack.hatch",{count=price})
	local missing=price-(tonumber(state.nectar)or 0)
	if missing>0 then return {text=text,enabled=false,short=missing,price=price}end
	return {text=text,enabled=true,price=price}
end
-- The Hatch eggs list (`base`, EggHatchView's liveOrder) with this snapshot's rack tiles, then the Names Egg right after
-- the Paint Egg (the rack's, else the old one), else before the Snack Egg, else last.
function Rack.order(base,state)
	local order=rackOrder(base,state)
	if not Rack.namesOn(state)or table.find(order,Rack.NamesTile)then return order end
	order=table.clone(order)
	local paint=table.find(order,"paint")or table.find(order,"look")
	local stat=table.find(order,"stat")
	table.insert(order,if paint then paint+1 elseif stat then stat else #order+1,Rack.NamesTile)
	return order
end
-- A wearable's catalogue row (every row ever: an egg row is never on sale, ARCH-REVIEW-ROTATION 6).
function Rack.item(petId,id)
	if type(petId)~="string"or type(id)~="string"then return nil end
	return Wear.forPet(petId,math.huge).byId[id]
end
function Rack.name(petId,id,fallback)
	local item=Rack.item(petId,id)
	return(item and item.name)or fallback or tostring(id)
end
-- A pick's name for any egg: a wearable's catalogue name, a toy colour's or a plate's / ball theme's row name.
function Rack.pickName(egg,petId,id,fallback)
	egg=kindOf(egg)
	if egg=="outfit"then return Rack.name(petId,id,fallback)end
	if egg=="toy"then
		-- the daily Toy Egg: a toy in its own colour reads "Original Ball"; a colour, its row's name ("Sky Ball")
		local row=(shared("ToySkins")or {}).dailyRow
		row=row and row(id)
		if row and row.original then return Copy.get("rack.toyEgg.original",{toy=row.name})end
		if row then return row.name end
		return if type(fallback)=="string"and fallback~=""then fallback else tostring(id)
	end
	if type(fallback)=="string"and fallback~=""then return fallback end
	if egg=="pal"then return if PalEgg.isPal(id)then PalEgg.byId[id].name else tostring(id)end
	if egg=="paint"then
		local Colours=shared("ColourCatalog")
		return if Colours then Colours.name(id)else tostring(id)
	end
	local module=shared(if egg=="toycolour"then "ToySkins"else "DeckRack")
	local row=module and module.ById and module.ById[id]
	return(row and row.name)or tostring(id)
end
-- Slice R1 (architect row 4): a rarity text this build does not know reads as legendary; no rarity at all is common.
-- A pal's Legendary is its own word (a legendary item reads "Sparkle").
function Rack.rarityName(rarity,egg)
	local known=if Rack.Rank[rarity]then rarity elseif type(rarity)=="string"and rarity~=""then "legendary"else "common"
	if egg=="pal"and known~="glimmer"then return Copy.get("palEgg.rarity."..known)end
	return Copy.get("rack.rarity."..known)
end

-- ── The request (ARCH-REVIEW-ROTATION 1, 2; ARCH-REVIEW-ROTATION-2 5) ───────────────────────────────────────────────
-- What the player saw, bound: {id, egg, petId, day, price, mode, poolKey, equip}. nil when the view cannot be bought
-- (resting, the closet or shelf full, a malformed snapshot). egg (default outfit): the toy and deck eggs send their own
-- price (view.price) and the pet that is out (`petId`; their views carry no pet); day and mode are the view's when it
-- has them, else the rack's. free (the weekly Daily egg, the Paint Egg only): price 0 and free = true; an older server
-- answers PriceChanged and charges nothing.
function Rack.request(rack,view,id,equip,egg,petId,free,bank)
	egg=kindOf(egg)
	if type(rack)~="table"or type(view)~="table"or type(id)~="string"or #id<1 or #id>100 then return nil end
	if view.rest==true or view.full==true or view.broken==true or rack.broken==true then return nil end
	local mode=view.mode or rack.mode
	local day=if type(view.day)=="number"then view.day else rack.day
	local price=if egg=="outfit"then rack.price else view.price
	local pet=if type(view.pet)=="string"then view.pet else petId
	if type(pet)~="string"or type(day)~="number"or type(price)~="number"or(mode~="random"and mode~="fixed")
		or type(view.poolKey)~="string"then return nil end
	if free==true then
		-- slice 6: bank "days" frees the Toy Egg or the Paint Egg (Comeback: the Outfit Egg); no bank: the weekly Daily egg
		-- slice 10: bank "friend" frees the Outfit Egg only
		if bank=="days"then
			if not Rack.DaysEggs[egg]then return nil end
		elseif bank=="friend"then
			if egg~=Rack.FriendTile then return nil end
		elseif egg~=Rack.DailyTile then return nil end
		return {id=id,egg=egg,petId=pet,day=day,price=0,mode=mode,poolKey=view.poolKey,equip=equip==true,free=true,
			bank=if bank=="days"or bank=="friend"then bank else nil}
	end
	return {id=id,egg=egg,petId=pet,day=day,price=price,mode=mode,poolKey=view.poolKey,equip=equip==true}
end
-- The pane's button for a rack egg (default the Outfit Egg): {text, enabled, short (the Stars missing, the card asks), note,
-- free?, promise?}. The weekly Daily egg (the Paint Egg, `gift` false): "Hatch free!" with free = true and the promise
-- line deck.daily.egg.from (note: "{count} free eggs waiting" with 2 or 3); banked but RackDone / ShelfFull: the rest /
-- full state as today with the promise line deck.daily.egg.wait / saved (the egg stays banked).
function Rack.action(state,egg,gift)
	egg=kindOf(egg)
	local K=Rack.Kinds[egg]
	local view=Rack.eggView(state,egg)
	if not view then return {text=Copy.get("rack.notReady"),enabled=false}end
	local rack=state.rack
	local price=Rack.price(state,egg)or 0
	if rack.broken==true or view.broken==true then return {text=Copy.get("rack.notReady"),enabled=false}end
	local dailyBanked=if egg==Rack.DailyTile and not gift then Rack.dailyBanked(state)else 0
	local banked=dailyBanked+(if not gift then Rack.daysBanked(state,egg)+Rack.friendBanked(state,egg)else 0)
	-- (the Pal Egg's odds block already says "You found them all!": no second line)
	if view.rest==true then return {text=Copy.get(K.restButton),enabled=false,note=if egg~="pal"then Copy.get(K.rest)else nil,
		promise=if dailyBanked>0 then Copy.get("deck.daily.egg.wait")else nil}end
	if view.full==true then return {text=Copy.get(K.fullButton),enabled=false,note=Copy.get(K.full),
		promise=if dailyBanked>0 then Copy.get("deck.daily.egg.saved")else nil}end
	if banked>0 then
		local bank=Rack.freeBank(state,egg,gift)
		-- slice 10: a Friend Egg says where it came from (friendEgg.from / friendEgg.more), never the Daily egg's promise
		if bank=="friend"then
			return {text=Copy.get("onbGift.shop.hatch"),enabled=true,free=true,friend=true,note=Rack.friendLine(state)}
		end
		local daysOnly=bank=="days"
		return {text=Copy.get("onbGift.shop.hatch"),enabled=true,free=true,promise=if daysOnly then nil else Copy.get("deck.daily.egg.from"),
			note=if banked>=2 then Copy.get("deck.daily.egg.more",{count=banked})else nil}
	end
	-- the first pal: a price of 0, sent as price 0 (no `free`, no bank)
	if egg=="pal"and Rack.palFree(state)then return {text=Copy.get("onbGift.shop.hatch"),enabled=true,free=true,note=Copy.get("palEgg.free")}end
	local text=Copy.get("rack.hatch",{count=price})
	local missing=price-(tonumber(state.nectar)or 0)
	if missing>0 then return {text=text,enabled=false,short=missing}end
	return {text=text,enabled=true}
end

-- ── The answers (WearableResult, action "rackEgg") ──────────────────────────────────────────────────────────────────
-- -> {kind, text?, record?, replay?}
--   reveal   Saved (or AlreadySaved: a replay, read-only) with its record: the egg comes out, then its card
--   refresh  the server's rack moved on (DayChanged, PoolChanged, PriceChanged, PolicyChanged; AlreadyOwned: owned
--            since the view): no charge, a fresh snapshot, a kind line
--   retry    a busy save or a spaced request: the same request again (the same id)
--   stars    NeedStars: the "need more Stars" card
--   message  RackDone, ClosetFull, ShelfFull, LockedToy, another reveal open, anything else: a kind line, nothing charged
-- Every refusal the server sends (RackState.apply, HatchProgress.rackEgg, the handler) has its line (Rack.Said); an
-- unknown one is "That didn't work. Try again."
local Retry=table.freeze({Busy=true,Throttled=true,Pending=true,Retrying=true,Unavailable=true})
local Changed=table.freeze({DayChanged="rack.answer.day",PoolChanged="rack.answer.changed",PriceChanged="rack.answer.changed",
	PolicyChanged="rack.answer.changed",AlreadyOwned="rack.answer.changed",
	-- the weekly Daily egg: no egg banked any more (the snapshot was stale): nothing charged, a fresh snapshot
	NoFreeEgg="rack.answer.changed"})
local Said=table.freeze({ClosetFull="rack.answer.full",RevealPending="rack.answer.reveal",NotReady="rack.answer.busy",
	ShelfFull="rack.deck.full",LockedToy="rack.toy.locked",FromDeckEgg="rack.deck.reason",RackBroken="rack.refuse.broken",
	Unowned="rack.refuse.pet",NotOwned="rack.refuse.skin",InvalidSkin="rack.answer.oops",InvalidRack="rack.answer.oops",
	InvalidRoll="rack.answer.oops",OperationConflict="rack.answer.oops"})
Rack.Retry,Rack.Changed,Rack.Said=Retry,Changed,Said
function Rack.outcome(packet,egg)
	if type(packet)~="table"then return {kind="message",text=Copy.get("rack.answer.oops")}end
	-- an egg this build does not know: no reveal (it would draw as an Outfit Egg), only a fresh snapshot (review 8)
	if type(packet.rack)=="table"and Rack.unknownEgg(packet.rack.egg)then return {kind="refresh"}end
	egg=kindOf(egg or(type(packet.rack)=="table"and packet.rack.egg)or nil)
	local reason=packet.reason
	if packet.status=="Saved"then
		if type(packet.rack)=="table"and type(packet.rack.item)=="string"then
			return {kind="reveal",record=packet.rack,replay=reason=="AlreadySaved"}
		end
		return {kind="refresh"}
	end
	if packet.status=="Retrying"or Retry[reason]then return {kind="retry"}end
	if Changed[reason]then return {kind="refresh",text=Copy.get(Changed[reason])}end
	if reason=="NeedStars"then return {kind="stars"}end
	if reason=="RackDone"then return {kind="message",text=Copy.get(Rack.Kinds[egg].done)}end
	if Said[reason]then return {kind="message",text=Copy.get(Said[reason])}end
	return {kind="message",text=Copy.get("rack.answer.oops")}
end

-- ── One press in flight (the buyer) ─────────────────────────────────────────────────────────────────────────────────
-- deps: id() -> a fresh request id (one per press), send(request), clock(). A press while one is out is refused (any
-- egg: one rack press at a time); an answer for another id is ignored; a retry (a busy answer, a timeout) sends the
-- very same request, so the server's rack.ops answers AlreadySaved and never charges twice.
local Buyer={};Buyer.__index=Buyer
function Rack.buyer(deps)return setmetatable({d=deps,pending=nil},Buyer)end
function Buyer:busy()return self.pending~=nil end
-- petId: the Outfit Egg's pet (nil: the one out); for the toy and deck eggs, the pet that is out (nil: the rack's).
-- gift: a gift chain egg is waiting (the weekly Daily egg waits behind it: a Paint Egg press then pays Stars as today).
-- A Paint Egg press with an egg banked (Rack.dailyOffer) is the free pull.
function Buyer:press(state,petId,equip,egg,gift)
	if self.pending then return false,"Pending"end
	egg=kindOf(egg)
	local outfit=egg=="outfit"
	local view=Rack.eggView(state,egg,if outfit then petId else nil)
	local bank=Rack.freeBank(state,egg,gift)
	local free=bank~=nil
	local request=view and Rack.request(state.rack,view,self.d.id(),equip,egg,if outfit then nil else(petId or Rack.outPet(state)),free,
		if bank=="days"or bank=="friend"then bank else nil)
	if not request then return false,"NotReady"end
	self.pending={request=request,tries=0,at=self.d.clock(),view=view}
	self.d.send(request)
	return true,request
end
-- The same request again (its id unchanged). False when nothing is out.
function Buyer:resend()
	local p=self.pending
	if not p then return false end
	p.at=self.d.clock()
	self.d.send(p.request)
	return true
end
-- An answer: nil when it is not this press's; else the outcome. A retry under Tries keeps the press out (the caller
-- resends after RetryAfter); over it, a kind line and the press ends.
function Buyer:answer(packet)
	local p=self.pending
	if not p or type(packet)~="table"or packet.action~="rackEgg"or packet.id~=p.request.id then return nil end
	local o=Rack.outcome(packet,p.request.egg)
	if o.kind=="retry"then
		if p.tries<Rack.Tries then p.tries+=1;o.request=p.request;return o end
		o={kind="message",text=Copy.get("rack.answer.busy")}
	end
	self.pending=nil
	o.request=p.request;o.view=p.view
	return o
end
-- No answer for Timeout s: resend (the same id) while tries remain, else let go with a kind line. -> outcome or nil.
function Buyer:check(now)
	local p=self.pending
	if not p or now-p.at<Rack.Timeout then return nil end
	if p.tries<Rack.Tries then p.tries+=1;self:resend();return {kind="retry",request=p.request}end
	self.pending=nil
	return {kind="message",text=Copy.get("rack.answer.busy"),request=p.request,view=p.view}
end

-- ── The odds rows and the sheet (ROTATION-BRIEF 3, ROTATION-2-BRIEF 1-3) ────────────────────────────────────────────
-- Today's picks in one order, the pane's rows and the sheet's cards alike: the ones you can get first, by rarity (common
-- first: the likeliest on top), then deal order; the sparkle pick after the picks; a locked toy colour after those
-- (its toy comes from the Toy Egg); owned ones last ("Yours").
local function entries(view)
	local list={}
	for index,item in ipairs(view.items or {})do
		if type(item)=="table"and type(item.id)=="string"then
			table.insert(list,{id=item.id,base=item.base,name=item.name,rarity=item.rarity or "common",units=tonumber(item.units)or 0,
				owned=item.owned==true,locked=item.locked==true and item.owned~=true,deal=index,sparkle=false,toy=item.toy,
				deckKind=item.kind,hex=item.hex,original=item.original==true,toyOwned=item.toyOwned})
		end
	end
	local s=view.sparkle
	if type(s)=="table"and type(s.id)=="string"then
		-- Angel Wings (ROTATION-2-BRIEF 3): on a wings day the sparkle pick, a flat 1%, legendary like every sparkle pick
		table.insert(list,{id=s.id,base=s.base,name=if s.wings==true then Copy.get("rack.wings.name")else s.name,rarity="legendary",
			units=tonumber(s.units)or 0,owned=s.owned==true,deal=#list+1,sparkle=true,finish=s.finish,wings=s.wings==true})
	end
	-- Slice R1 (FABLE-BRIEFS 3.2): the Paint Egg's Glimmer row, last of all with its own pill (PaintRack.view `glimmer`:
	-- only in random mode, unowned, rack_glimmer on; a restricted player's view has none)
	local g=view.glimmer
	if type(g)=="table"and type(g.id)=="string"and(tonumber(g.units)or 0)>0 then -- code review 3: a resting egg shows none
		table.insert(list,{id=g.id,name=Copy.get("colours.glimmer.row"),rarity="glimmer",units=tonumber(g.units)or 0,owned=g.owned==true,
			deal=#list+1,sparkle=true,glimmer=true,deckKind="mat"})
	end
	local function group(e)return if e.owned then 3 elseif e.locked then 2 else 1 end
	table.sort(list,function(a,b)
		if group(a)~=group(b)then return group(a)<group(b)end
		if a.sparkle~=b.sparkle then return not a.sparkle end
		local x,y=Rack.Rank[a.rarity]or 9,Rack.Rank[b.rarity]or 9
		if x~=y then return x<y end
		return a.deal<b.deal
	end)
	return list
end
Rack.entries=entries
-- The odds text for the entries, from the exact integer units (OddsText.list: the shares add up, a rounded table says
-- so). Owned: "Yours". Locked: "Get toy". Fixed mode (restricted players never roll): the next pick only, "Next".
local function values(view,list)
	local total=tonumber(view.total)or 0
	local chances={}
	for i,e in ipairs(list)do chances[i]=if total>0 and not e.owned and not e.locked then e.units/total else 0 end
	local texts,rounded=OddsText.list(chances)
	for i,e in ipairs(list)do
		e.value=if e.owned then Copy.get("rack.yours")elseif e.locked then Copy.get("rack.toy.lockedTag")elseif chances[i]>0 then texts[i]else "0%"
		e.chance=chances[i]
	end
	return rounded==true
end
-- The view's egg, read from its shape when no egg is named: toy items carry `toy`, deck items `kind`; a Paint Egg view
-- names itself (view.egg, PaintRack.view).
local function eggOfView(view,egg)
	if type(egg)=="string"and Rack.Kinds[egg]then return egg end
	if type(view)=="table"and(view.egg=="paint"or view.egg=="pal")then return view.egg end
	local first=type(view)=="table"and type(view.items)=="table"and view.items[1]or nil
	if type(first)=="table"then
		-- the daily Toy Egg's items say whether their toy is owned (`toyOwned`); the Toy Colour Egg's do not
		if type(first.toy)=="string"and type(first.toyOwned)=="boolean"then return "toy"end
		if type(first.toy)=="string"then return "toycolour"end
		if first.kind=="plate"or first.kind=="ball"then return "deck"end
	end
	return Rack.Egg
end
Rack.eggOfView=eggOfView
local function plateRow(id)local Plates=shared("DeckThemes");return Plates and Plates.ById and Plates.ById[id]end
-- The colour dot of a row: a recolour's own hex, a toy colour's hex, a plate's accent, a ball theme's middle ball, else
-- its rarity's pill.
function Rack.color(petId,e,egg)
	egg=kindOf(egg)
	if egg=="toycolour"or egg=="toy"then
		-- a toy colour's hex; the daily Toy Egg's originals have none (their rarity's pill)
		local row=(shared("ToySkins")or {}).ById
		row=row and row[e.id]
		return e.hex or(row and row.hex)or Rack.Pill[e.rarity]or Rack.Pill.common
	end
	if egg=="deck"then
		local kind=e.deckKind
		if kind=="plate"then local theme=plateRow(e.id);if theme and theme.accent then return theme.accent end end
		if kind=="ball"then
			local Balls=shared("BallThemes")
			local ok,ramp=pcall(function()return Balls.ramp(3,e.id)end)
			if ok and type(ramp)=="table"and type(ramp.body)=="string"then return ramp.body end
		end
		return Rack.Pill[e.rarity]or Rack.Pill.common
	end
	if egg=="paint"then
		-- a colour's own hex; a finish or a charm wears its rarity's pill
		local Colours=shared("ColourCatalog")
		local row=Colours and Colours.colour(e.id)
		return e.hex or(row and row.hex)or Rack.Pill[e.rarity]or Rack.Pill.common
	end
	if egg=="pal"then
		-- the pal's own body colour
		return if PalEgg.isPal(e.id)then "#"..PalEgg.byId[e.id].color:ToHex()else Rack.Pill[e.rarity]or Rack.Pill.common
	end
	local item=Rack.item(petId,e.id)
	return(item and item.color)or Rack.Pill[e.rarity]or Rack.Pill.common
end
-- The colour system: a Paint Egg pick on the pet's BASE look (as Rack.wearing: display only, the save is never read):
-- a colour on the body and the tummy & ears (beta 59 note c: tone-on-tone, PetPalette draws the secondary as its tone),
-- a finish's look, an egg charm shown. -> an appearance token.
function Rack.painted(petId,id)
	local look=Rack.baseLook(nil)
	local Colours=shared("ColourCatalog")
	if not Colours then return look end
	local kind=Colours.kind(id)
	if kind=="colour"then look.mainColour=id;look.secondaryColour=id
	elseif kind=="mat"then
		local m=Colours.matLook(id);look.finish,look.sheen,look.jellyStage=m.finish,m.sheen,m.jellyStage;look.paintMat=id
	elseif kind=="charm"then
		local Look=shared("LookEggCatalog")
		local shape=Look and Look.shape(id)
		if shape then look.charmVisible=true;look.charmShape=shape end
	end
	return look
end
-- Pure (beta 59 note c): the channels a Paint Egg reveal's "Use it!" wears: a colour on the body and the tummy & ears
-- (as the reveal shows it), a finish as the finish, a charm none (it waits in the Charm tab). -> list | nil
function Rack.paintChannels(kind)
	if kind=="colour"then return {"main","secondary"}end
	if kind=="mat"then return {"mat"}end
	return nil
end
-- The pane's rows: {rows = {{id, name, value, rarity, pill, color, owned, locked, sparkle, tap}}, label, per, note,
-- rounded, restricted, empty, egg}. Every row is a button (tap: the sheet on it), but the Pal Egg's (it has no sheet).
function Rack.rows(view,egg)
	egg=eggOfView(view,egg)
	local K=Rack.Kinds[egg]
	if type(view)~="table"then return {rows={},label=Copy.get(K.label),per=Copy.get(K.line),empty=Copy.get("rack.notReady"),egg=egg}end
	local list=entries(view)
	local petId=view.pet
	local tap=egg~="pal"
	local per=Copy.get(if tap then K.line else "hatch.egg.pal.per") -- (the Pal Egg's guarantee is Rack.palLine, by its name)
	if view.mode=="fixed"then
		local rows={}
		for _,e in ipairs(list)do
			if e.id==view.next then
				table.insert(rows,{id=e.id,name=Copy.get("hatch.next.line",{item=Rack.pickName(egg,petId,e.id,e.name)}),value="",rarity=e.rarity,
					pill=Rack.rarityName(e.rarity,egg),color=Rack.color(petId,e,egg),tap=tap})
			end
		end
		return {rows=rows,label=Copy.get("hatch.next.label"),per=per,restricted=true,
			empty=if #rows==0 then Copy.get(K.rest)else nil,egg=egg}
	end
	local rounded=values(view,list)
	local rows={}
	for _,e in ipairs(list)do
		table.insert(rows,{id=e.id,name=Rack.pickName(egg,petId,e.id,e.name),value=e.value,rarity=e.rarity,pill=Rack.rarityName(e.rarity,egg),
			color=Rack.color(petId,e,egg),owned=e.owned,locked=e.locked,sparkle=e.sparkle,wings=e.wings,glimmer=e.glimmer,tap=tap})
	end
	-- slice R1: the line under the list while the Glimmer row is on the egg
	if type(view.glimmer)=="table"and view.glimmer.owned~=true and(tonumber(view.glimmer.units)or 0)>0 then
		table.insert(rows,{id="glimmerNote",name=Copy.get("colours.glimmer.note"),value="",info=true})
	end
	if rounded and #rows>0 then table.insert(rows,{id="rounded",name=Copy.get("hatch.odds.rounded"),value="",info=true})end
	-- every pal found: nothing is left to list, so the line says so where the rows were
	if egg=="pal"and #rows==0 then return {rows=rows,label=Copy.get(K.label),per="",empty=Copy.get(K.rest),egg=egg}end
	return {rows=rows,label=Copy.get(K.label),per=per,rounded=rounded,
		note=if view.rest==true and egg~="pal"then Copy.get(K.rest)else nil,egg=egg}
end
-- Beta 54 note 6 ("In onboarding, the hat shows 100%; tapping it shows today's real odds"): while the player is in the
-- onboarding gift path (options.gift pinned, or options.onboarding), the sheet carries a notice for its top saying the
-- daily picks come after the tutorial. Pure: the notice text, or nil outside onboarding.
function Rack.laterNotice(options)
	options=options or {}
	if type(options.gift)=="string"and options.gift~=""then return Copy.get("rack.gift.later")end
	if options.onboarding==true then return Copy.get("rack.gift.laterAll")end
	return nil
end
-- The Today's picks sheet: {kind (the egg), title, line, notice, footer, button, cards, focus, columns, live}. options =
-- {egg, gift (the gift's item id, pinned first: "Your gift", 100%), onboarding (the gift path is on: notice), focus (the
-- tapped row's id), phone}. Cards: {id, name,
-- rarity, pill, pillColor, value, owned, sparkle, gift, color} plus, by egg:
--   outfit     wear (the item worn in its preview)
--   toycolour  kind "toy", toy, skin (the toy in that colour), locked (its toy comes from the Toy Egg: the line says so)
--   deck       kind "plate" (plate: its texture on the handheld) | "ball" (ball: its five balls), accent (the trim)
function Rack.sheet(view,options)
	options=options or {}
	local egg=eggOfView(view,options.egg)
	local K=Rack.Kinds[egg]
	local petId=type(view)=="table"and view.pet or options.petId
	local cards={}
	if egg=="outfit"and type(options.gift)=="string"then
		table.insert(cards,{id=options.gift,name=Rack.name(petId,options.gift),rarity="common",pill=Copy.get("rack.yourGift"),
			pillColor=Rack.Pill.legendary,value="100%",gift=true,wear=options.gift,color=Rack.color(petId,{id=options.gift,rarity="common"})})
	end
	if type(view)=="table"then
		local list=entries(view)
		if view.mode=="fixed"then
			for _,e in ipairs(list)do
				e.value=if e.owned then Copy.get("rack.yours")elseif e.locked then Copy.get("rack.toy.locked")elseif e.id==view.next then Copy.get("rack.next")else ""
			end
		else
			values(view,list)
			for _,e in ipairs(list)do if e.locked then e.value=Copy.get("rack.toy.locked")end end
		end
		for _,e in ipairs(list)do
			if not(options.gift and e.id==options.gift)then
				local card={id=e.id,name=Rack.pickName(egg,petId,e.id,e.name),rarity=e.rarity,pill=Rack.rarityName(e.rarity),
					pillColor=Rack.Pill[e.rarity]or Rack.Pill.common,value=e.value,owned=e.owned,sparkle=e.sparkle,wings=e.wings,
					color=Rack.color(petId,e,egg)}
				if egg=="toycolour"then
					card.kind="toy";card.toy=e.toy or(((shared("ToySkins")or {}).ById or {})[e.id]or {}).toy;card.skin=e.id;card.locked=e.locked
				elseif egg=="toy"then
					-- the daily Toy Egg: the toy in that colour (an original: no skin, its own colour); never locked
					local Skins=shared("ToySkins")
					local row=Skins and Skins.dailyRow and Skins.dailyRow(e.id)
					card.kind="toy";card.toy=e.toy or(row and row.toy);card.skin=if row and not row.original then e.id else nil
					card.original=row~=nil and row.original==true
				elseif egg=="deck"then
					card.kind=if e.deckKind=="ball"then "ball"else "plate"
					if card.kind=="plate"then card.plate=e.id else card.ball=e.id end
					card.accent=card.color
				elseif egg=="paint"then
					-- the pet in that colour, finish or charm (Rack.painted); deckKind holds the row's kind
					card.kind="paint";card.paintKind=e.deckKind;card.paintId=e.id
				else
					card.wear=e.id
				end
				table.insert(cards,card)
			end
		end
	end
	local focus=1
	for i,c in ipairs(cards)do if c.id==options.focus then focus=i;break end end
	return {kind=egg,petId=petId,title=Copy.get(K.title),line=Copy.get(K.line),notice=Rack.laterNotice(options),footer=Copy.get("rack.back"),
		button=Copy.get(if options.gift and egg=="outfit"then "rack.gotIt"else "rack.close"),cards=cards,focus=focus,
		columns=if options.phone then Rack.Columns.phone else Rack.Columns.desktop,live=if options.phone then Rack.Live.phone else Rack.Live.desktop}
end

-- Beta 49 note 3 (Spencer: "only that outfit item won on the base mesh of the pet and then that shows in the preview
-- etc"): every wearable preview and reveal (the Outfit Egg's reveal, the Outfit gift's, the napping egg's hat, the
-- Today's picks cards, Angel Wings' card) shows the pet's BASE look wearing only the item: the default body colour
-- (both palettes), the default finish and no shine, no charm, no grown horns, claws or wings, no other clothes and no
-- held toy. Display only: the save is never read for it nor written (an equip still sends slot + item).
Rack.BaseLook=table.freeze({body="original",bodyRank=0,secondary="default",secondaryWhite=false,finish="standard",sheen=0,
	jellyStage=0,charmShape="dot",charmVisible=false,toyId="none"})
-- Pure: a fresh base look wearing `wearables` (slot key -> item id; nil: nothing).
function Rack.baseLook(wearables)
	local a=table.clone(Rack.BaseLook)
	a.featureStages={horns=0,claws=0,wings=0}
	a.wearables=if type(wearables)=="table"then table.clone(wearables)else {}
	return a
end
-- The pet wearing `itemId` in its base look (a preview, never saved): the item's keys, nothing else. `appearance` (the
-- pet's own look) is not used for it; it stays in the signature for the callers.
function Rack.wearing(_appearance,petId,itemId)
	local item=Rack.item(petId,itemId)
	local worn={}
	if item then
		for _,key in ipairs(item.keys or {})do worn[key]=item.id end
	end
	return Rack.baseLook(worn)
end
-- The same base look before the item goes on: nothing worn.
function Rack.without(_appearance)
	return Rack.baseLook(nil)
end

-- ── The Paint Egg's odds under its switches (ARCH-REVIEW-ROTATION 7, 8) ────────────────────────────────────────────
-- state.lookDay (look_daily on): that day's splash table; state.lookNoPity (look_nopity on): never a guaranteed charm,
-- and no "charm in N" line. Both absent: today's egg exactly. -> {missing, misses, day, noPity, due, left, each, rows}
function Rack.lookTable(state)
	state=type(state)=="table"and state or {}
	local missing=LookEgg.missing(state.charmUnlocks)
	local misses=if LookEgg.validMisses(state.lookCharmMisses)then state.lookCharmMisses else 0
	local day=if type(state.lookDay)=="number"and state.lookDay%1==0 then state.lookDay else nil
	local noPity=state.lookNoPity==true
	local due=LookEgg.pityDue(missing,misses,noPity)
	local left=LookEgg.pityLeft(missing,misses,noPity)
	local row=LookEgg.tables(day)[#missing]
	return {missing=missing,misses=misses,day=day,noPity=noPity,due=due,left=left,charm=row and row.charm or 0,
		rows=LookEgg.odds(missing,day)or {},splash=LookEgg.splashOf(day)}
end
-- The Paint Egg's sheet: today's pots (the pet painted each), the shine jars, the charms; the splash pot marked while
-- look_daily is on. `rows` are EggHatchView.lookOdds's. -> the same shape as Rack.sheet.
function Rack.paintSheet(rows,state,options)
	options=options or {}
	local t=Rack.lookTable(state)
	local cards={}
	for _,r in ipairs(rows or {})do
		if not r.info and r.id~="next"and r.id~="charmCountdown"then
			local kind=if r.id=="charm"then "charm"else LookEgg.kind(r.id)
			table.insert(cards,{id=r.id,name=r.name,value=r.value,kind=kind,paint=if kind=="hue"then r.id else nil,
				finishJar=if kind=="finish"then r.id else nil,splash=t.splash~=nil and r.id==t.splash,
				pill=if t.splash~=nil and r.id==t.splash then Copy.get("rack.splash")else nil,pillColor=Rack.Pill.legendary})
		end
	end
	local focus=1
	for i,c in ipairs(cards)do if c.id==options.focus then focus=i;break end end
	return {kind="paint",petId=options.petId,title=Copy.get("rack.paintTitle"),line=Copy.get(if t.day then "rack.paintDaily"else "rack.paintLine"),
		notice=Rack.laterNotice({onboarding=options.onboarding}),
		footer=Copy.get("rack.paintBack"),button=Copy.get("rack.close"),cards=cards,focus=focus,
		columns=if options.phone then Rack.Columns.phone else Rack.Columns.desktop,live=if options.phone then Rack.Live.phone else Rack.Live.desktop}
end

-- The onboarding path (the tile, an odds row, the sheet, Hatch free!) is GiftShop.aim's.

-- ── The daily Toy Egg's "Use it!" (pure) ───────────────────────────────────────────────────────────────────────────
-- What the reveal's button sends for a hatched toy: {wear = the colour to put on (toySkinWear; nil: none needed), hold =
-- true when the pet that is out is not already holding the toy (toyEquip)}. A colour of a toy the save lacked is worn
-- by the grant itself, so only the hold is left; the server spaces requests, so a hold after a wear waits HoldAfter s.
Rack.HoldAfter=1
function Rack.toyUse(state,petId,toyId,skinId)
	state=type(state)=="table"and state or {}
	if type(toyId)~="string"then return {}end
	local worn=type(state.rack)=="table"and type(state.rack.toy)=="table"and type(state.rack.toy.worn)=="table"and state.rack.toy.worn or {}
	local held=type(state.petToys)=="table"and type(petId)=="string"and state.petToys[petId]or nil
	return {wear=if type(skinId)=="string"and worn[toyId]~=skinId then skinId else nil,hold=held~=toyId}
end

-- ── The reveal's record (pure) ──────────────────────────────────────────────────────────────────────────────────────
-- The stage record (GiftStage) for a saved pick: {kind = "rack" | "rackToy" | "rackDeck" | "rackPaint" | "rackPal", id, item, rarity, pet, toy?,
-- deckKind?}. The Toy Colour Egg's names the toy that wears it; the Deck Egg's says plate or ball (the server's
-- `last.kind`, else the DeckRack row).
function Rack.stageRecord(record,egg)
	egg=kindOf(egg or(type(record)=="table"and record.egg)or nil)
	local r={kind="rack",id=record.id,item=record.item,rarity=record.rarity,pet=record.pet}
	if egg=="toycolour"then
		local row=((shared("ToySkins")or {}).ById or {})[record.item]
		r.kind="rackToy";r.toy=row and row.toy or nil
	elseif egg=="toy"then
		-- the daily Toy Egg: the Toy Egg's reveal of the toy (an original: its own colour; GiftStage's toySkin finds no
		-- skin for a toy id), "Use it!" puts it out to play
		local Skins=shared("ToySkins")
		local row=Skins and Skins.dailyRow and Skins.dailyRow(record.item)
		r.kind="rackToy";r.toy=row and row.toy or nil;r.original=row~=nil and row.original==true
	elseif egg=="deck"then
		local Deck=shared("DeckRack")
		r.kind="rackDeck";r.deckKind=if record.kind=="plate"or record.kind=="ball"then record.kind else(Deck and Deck.kindOf(record.item))
	elseif egg=="paint"then
		-- the server's rack.last.kind ("colour" | "mat" | "charm"), else the catalogue's
		local Colours=shared("ColourCatalog")
		r.kind="rackPaint";r.paintKind=if record.kind=="colour"or record.kind=="mat"or record.kind=="charm"then record.kind else(Colours and Colours.kind(record.item))
	elseif egg=="pal"then
		-- the new pal: the item is its pet id, the rarity its tier (PalReveal draws the hatch)
		r.kind="rackPal";r.rarity=PalEgg.tier(record.item)or record.rarity;r.pet=record.item
	end
	return r,egg
end

-- ── The client wiring (init gives the game) ─────────────────────────────────────────────────────────────────────────
-- deps: view (EggHatchView), state(), send(request), arm(id, action) (the machine's buy crank: every egg cranks),
-- snapshot(), id(), clock(), result (the WearableResult remote), deliver(open, shell) -> true when the machine took the
-- reveal, show(record, options) (GiftStage.show), equip(petId, slot, itemId), wearToy(toyId, skinId) (toySkinWear),
-- holdToy(petId, toyId) (the daily Toy Egg's "Use it!": the typed toyEquip, no result id),
-- useDeck(kind, id) (the existing plate and ball equip paths), paint(petId, channels, id) (Rack.paintChannels' list, worn
-- in turn), deckArt(parent, result, position, size, z) (the 2D
-- plate / balls for the stage), petId() (the pet that is out), toast(text), appearance(petId), audio, reduced(),
-- defer(seconds, fn).
function Rack.mount(deps)
	local buyer=Rack.buyer({id=deps.id,clock=deps.clock,send=function(request)deps.send(request)end})
	local mount={buyer=buyer}
	local waiting=nil -- the view's done for the press out
	local function finish(o)
		local done=waiting;waiting=nil
		if done then pcall(done,o)end
	end
	local function present(record,o,after) -- batch 2 lane C: after() once this reveal closes (Hatch x3's next one)
		local r,egg=Rack.stageRecord(record,record.egg or(o.request and o.request.egg))
		local K=Rack.Kinds[egg]
		local petId=record.pet
		local chance
		if o.view then
			-- the odds it had when pressed (the view the press saw, before it was owned)
			local list=entries(o.view)
			if o.view.mode~="fixed"then values(o.view,list)end
			for _,e in ipairs(list)do if e.id==record.item then chance=e end end
		end
		local name=Rack.pickName(egg,petId,record.item,chance and chance.name)
		local options={text=function(key,vars)return Copy.get(key,vars)end,audio=deps.audio,reduceEffects=deps.reduced,reduced=deps.reduced,
			itemName=name,rarity=record.rarity,eggName=Copy.get(K.name), -- the reveal card's egg pill (LOOK-REVEAL)
			shell=egg, -- 2026-12-02: the hatching egg wears this egg's own shell (GiftStage.shell)
			detail=if chance and chance.value and not chance.owned and not chance.locked then Copy.get("rack.reveal.detail",{rarity=Rack.rarityName(record.rarity,egg),percent=chance.value})
				else Rack.rarityName(record.rarity,egg),
			closed=function()if deps.closed then pcall(deps.closed)end;if after then pcall(after)end end}
		-- slice R1 (rare_hatch_share): the Photo pill's offer for an Epic, Sparkle or Glimmer pick (nil: none)
		do local ok,offer=pcall(function()return require(script.Parent.RarePhoto).forRecord(record)end);if ok then options.photo=offer end end
		if egg=="toycolour"then
			options.act=function()
				if r.toy and deps.wearToy then deps.wearToy(r.toy,record.item)end
				if deps.toast then deps.toast(Copy.get(K.worn,{item=name}))end
			end
		elseif egg=="toy"then
			options.act=function()
				local plan=Rack.toyUse(deps.state and deps.state()or nil,petId,r.toy,if r.original then nil else record.item)
				if plan.wear and deps.wearToy then deps.wearToy(r.toy,plan.wear)end
				if plan.hold and deps.holdToy then
					if plan.wear and deps.defer then deps.defer(Rack.HoldAfter,function()deps.holdToy(petId,r.toy)end)
					else deps.holdToy(petId,r.toy)end
				end
				if deps.toast then deps.toast(Copy.get(K.worn,{item=name}))end
			end
		elseif egg=="paint"then
			-- the colour system: the pet in the new colour or finish (its base look), "Use it!" wears it on the body and the
			-- tummy & ears (beta 59 note c: as the reveal shows it) or as the finish; paintWear takes one channel a request,
			-- so deps.paint(petId, channels, id) sends them in turn (PaintWearIntent:wearAll); a charm waits in the Charm tab
			options.paintAppearance=Rack.painted(petId,record.item)
			options.act=function()
				local channels=Rack.paintChannels(r.paintKind)
				if channels and deps.paint then deps.paint(petId,channels,record.item)end
				if deps.toast then deps.toast(Copy.get(if channels then K.worn else "colours.reveal.charm",{item=name}))end
			end
		elseif egg=="pal"then
			-- "Meet" makes the new pal the companion (PalReveal sends it on the existing companion request)
			options.photo=nil
			do local ok,look=pcall(function()return deps.appearance and deps.appearance(record.item)end);options.appearance=if ok and type(look)=="table"then look else nil end
		elseif egg=="deck"then
			options.resultBuilder=deps.deckArt
			options.act=function()
				if r.deckKind and deps.useDeck then deps.useDeck(r.deckKind,record.item)end
				if deps.toast then deps.toast(Copy.get(K.worn,{item=name}))end
			end
		else
			local item=Rack.item(petId,record.item)
			-- beta 49 note 3: the item alone, then on the pet's base look (Rack.wearing never reads the pet's own look)
			options.wearAppearance=Rack.wearing(nil,petId,record.item)
			options.act=function()
				if item and deps.equip then deps.equip(petId,item.slot,record.item)end
				if deps.toast then deps.toast(Copy.get(K.worn,{item=name}))end
			end
		end
		-- Code review (rotation 2, B1): a reveal that cannot open still closes (the machine's revealClosed) and names
		-- what was granted, so a paid egg never ends in nothing.
		local function open()
			if deps.show(r,options)then return end
			if deps.fallback then deps.fallback(r,options);return end
			if deps.toast then pcall(deps.toast,Copy.get(K.worn,{item=name,pet=name}))end
			if options.closed then pcall(options.closed)end
		end
		if not(deps.deliver and deps.deliver(open,K.shell,egg))then open()end
	end
	-- Batch 2 lane C, Hatch x3 (HatchThree): `three` while a run is out: its egg, the buys left, what came back and the
	-- view's done. A reveal answer is kept (no reveal yet) and the next buy goes out Three.Gap s later; any other final
	-- answer ends the run; the end reveals what was bought, one at a time, the rarest last.
	local three=nil
	local function threeEnd(outcome)
		local t=three
		if not t then return end
		three=nil
		if #t.got>0 and deps.view:isOpen()then deps.view:close("gift")end
		pcall(t.done,outcome)
		local Three=require(script.Parent.HatchThree)
		local list=Three.order(t.got)
		local function at(i)
			local g=list[i]
			if not g then return end
			present(g.record,g.o,if list[i+1]then function()deps.defer(Three.RevealGap,function()at(i+1)end)end else nil)
		end
		at(1)
	end
	local function threeGot(o)
		local t=three
		table.insert(t.got,{record=o.record,o=o})
		waiting=nil
		t.left-=1
		if t.left<=0 then threeEnd(nil);return end
		deps.defer(require(script.Parent.HatchThree).Gap,function()
			if three~=t then return end
			if not mount.press(t.inner,t.egg)then threeEnd(nil)end
		end)
	end
	local function handle(o)
		if not o then return end
		if three and o.kind=="reveal"then threeGot(o);return end
		if o.kind=="retry"then
			deps.defer(Rack.RetryAfter,function()if buyer.pending and buyer.pending.request==o.request then buyer:resend()end end)
			return
		end
		if o.kind=="reveal"then
			if deps.view:isOpen()then deps.view:close("gift")end
			present(o.record,o)
		elseif o.kind=="refresh"then
			deps.snapshot()
		elseif o.kind=="stars"then
			local egg=kindOf(o.request and o.request.egg)
			pcall(function()deps.view:askStars({id=egg,name=Copy.get(Rack.Kinds[egg].name),cost=tonumber(o.request and o.request.price)or 0})end)
		end
		if o.kind~="reveal"and deps.refuse then pcall(deps.refuse)end
		finish(o)
	end
	-- The view's press for egg `egg` (nil: the Outfit Egg): true when the request went out; done(outcome) once answered.
	function mount.press(done,egg)
		egg=kindOf(egg)
		-- the toy and deck eggs: the server's pet that is out (rack.outfit), else the one the garden shows
		local state=deps.state()
		-- the Pal Egg is for no pet: it binds the Bear, whom every save owns
		local petId=if egg=="pal"then "pip"elseif egg~="outfit"then Rack.outPet(state,deps.petId and deps.petId()or nil)else nil
		local gift=type(deps.view)=="table"and deps.view.gift~=nil
		local ok,request=buyer:press(state,petId,false,egg,gift)
		if not ok then return false end
		waiting=done
		pcall(deps.arm,request.id,Rack.Kinds[egg].press,egg)
		return true
	end
	mount.connection=deps.result.OnClientEvent:Connect(function(packet)handle(buyer:answer(packet))end)
	function mount.step()handle(buyer:check(deps.clock()))end
	function mount.destroy()if mount.connection then mount.connection:Disconnect();mount.connection=nil end end
	deps.view.onRackEgg=mount.press
	-- Batch 2 lane C: Hatch x3, n (2 or 3) ordinary buys of `egg`, each sent after the last one answered. done(outcome) once
	-- the run ends (outcome: the refusal that stopped it, else nil). -> true when the first buy went out.
	function mount.pressThree(done,egg,n)
		if three or waiting then return false end
		n=math.clamp(math.floor(tonumber(n)or 0),2,3)
		local t={egg=kindOf(egg),left=n,got={},done=done}
		t.inner=function(outcome)if three==t then threeEnd(outcome)end end
		three=t
		if not mount.press(t.inner,t.egg)then three=nil;return false end
		return true
	end
	deps.view.onRackThree=mount.pressThree
	return mount
end

return Rack
