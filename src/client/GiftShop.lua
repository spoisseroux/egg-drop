-- The Hatch eggs screen's gift mode, pure (ONBOARDING-P2-BRIEF section 1, ARCH-REVIEW-P2 section 2; Onboard "gifts").
-- EggHatchView draws it; this decides it, so the rules are a spec (GiftShop.spec) without the screen.
--   mode(kind, state, order)  the gift the screen offers on this snapshot: the chain's offer, still ready in the snapshot,
--                             never given, no unseen card waiting, its tile on the list; else nil
--   route(ctx)                what the one primary press does: "latched" (an ask is out: nothing), "gift" (the gift's
--                             tile is selected: the gift ask, never a send or a buy page) or "normal" (today's press).
--                             Beta 42 note 4: a tap on the gift's own tile (ctx.tile) that is not yet picked
--                             (ctx.picked) is "pick": it only marks the tile picked (a bounce); the pointer then moves to
--                             Hatch free!, whose press (or a second tap on the tile) is the gift ask
--   aim(ctx)                  where the shop's pointer goes: "tile" (the gift's tile) until it is picked and selected,
--                             then "hatch" (the pane's Hatch free!); nil with no gift, a hatch result up or the ask out
--   held(latch, state, now)   does an ask's latch still hold? Until the chain's done; the switch going off (no `gifts`)
--                             or Latch s with no answer lets it go
--                             The daily rack's Outfit gift (ROTATION-BRIEF 4, switch daily_rack) takes one more step:
--                             the tile, then an odds row ("odds": "Tap to see today's picks!", opens the sheet), the
--                             sheet's own button while it is open ("sheet"), then Hatch free!; ctx.oddsDone (the
--                             sheet closed on this open), ctx.sheetOpen. Hatch free! works at every step (route).
local Shop={}
-- The tile each gift is hatched from. Beta (60) note 11 ("when i join back after a new beta update ... my bear says ...
-- a free egg"): with the colour system on (rack_colours) the new Paint Egg ("paint") takes the old Paint Egg's tile
-- ("look") off the list (RackShop.order), so the Paint gift had no tile: GiftShop.mode was nil, the machine opened the
-- normal shop with no free egg, and the server's `ready = "paint"` (owed, never given) brought "A gift for you! / Free
-- egg at the machine!" back on every join once the Paint gift fell due (two rounds after the Outfit gift, or a later
-- day: the day after an update). The Paint gift now lives on whichever Paint Egg tile the list has (Shop.tileFor).
local Tiles=table.freeze({paint="look",toy="toy",snack="stat",outfit="outfit"})
-- Pure: the tile `kind`'s gift is hatched from on the list `order` (nil: the classic tiles).
function Shop.tileFor(kind,order)
	if kind=="paint"and type(order)=="table"and not table.find(order,"look")and table.find(order,"paint")then return "paint"end
	return Tiles[kind]
end
-- Shop.Tile[kind]: the tile on the last list mode() was given (EggHatchView reads it as View.GiftTile right after its
-- giftMode, the pointer in init too). Read-only.
local lastOrder=nil
Shop.Tile=setmetatable({},{__index=function(_,kind)return Shop.tileFor(kind,lastOrder)end,
	__newindex=function()error("GiftShop.Tile is read-only",2)end})
-- Beta (61) row 2: the retired gifts (GiftEggs.Retired): the screen never offers one, whatever the snapshot says.
Shop.Retired=table.freeze({paint=true})
Shop.Latch=45 -- s: a latch whose done never came lets go (the chain's own ask times out at 30)
function Shop.mode(kind,state,order)
	if type(order)=="table"then lastOrder=table.clone(order)end
	if type(kind)~="string"or not Tiles[kind]then return nil end
	if Shop.Retired[kind]then return nil end -- beta 61 row 2: the Paint gift is never offered again
	local g=type(state)=="table"and state.gifts or nil
	if type(g)~="table"or g.ready~=kind or type(g.unseen)=="table"then return nil end
	if type(g.granted)=="table"and g.granted[kind]==true then return nil end
	if type(order)=="table"and not table.find(order,Shop.tileFor(kind,order))then return nil end
	return kind
end
function Shop.route(ctx)
	if ctx.latch then return "latched"end
	if ctx.gift and not ctx.lastHatch and ctx.selected==Shop.Tile[ctx.gift]then
		if ctx.tile and not ctx.picked then return "pick"end
		return "gift"
	end
	return "normal"
end
function Shop.aim(ctx)
	if not ctx.gift or ctx.latch or ctx.lastHatch or not Shop.Tile[ctx.gift]then return nil end
	if ctx.picked and ctx.selected==Shop.Tile[ctx.gift]then
		if ctx.gift=="outfit"then
			if ctx.sheetOpen then return "sheet"end
			if not ctx.oddsDone then return "odds"end
		end
		return "hatch"
	end
	return "tile"
end
function Shop.held(latch,state,now)
	if not latch then return false end
	if type(state)~="table"or type(state.gifts)~="table"then return false end
	return(now or 0)-(latch.at or 0)<=Shop.Latch
end
return table.freeze(Shop)
