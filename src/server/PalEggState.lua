-- The Pal Egg on a save (PalEgg; artifacts/pals-2026-12-26/PLAN.md Part 1): RackState.Eggs.pal, one new pal per egg. It
-- writes one inventoryMask bit in RackState.apply's shared write (every build since v1203 accepts all eight) and no new
-- save field. The price (PalEgg.price, 0 for the first pal) and the pool are read from the save being written, so a
-- second request at the free price is PriceChanged and a pal owned since the view is never given twice.
local Shared=game:GetService("ReplicatedStorage").Shared
local PalEgg=require(Shared.PalEgg)
local Eggs=require(Shared.EggCatalog)
local State={}
-- Is the egg offered to this save? The Welcome round is done (its Bear is owned: HatchProgress.grantStarter) and at least
-- one pal's art is in this place. The switch (DailyRack "pals") is the caller's.
function State.open(state)
	return type(state)=="table"and Eggs.isOwned(state.inventoryMask,"pip")and #PalEgg.readyIds()>0
end
-- The snapshot's `rack.pal`: PalEgg.view, resting while the rack field is broken (every egg refuses RackBroken).
function State.public(state,mode,broken)
	local view=PalEgg.view(state.inventoryMask,mode)
	if broken then view.rest=true end
	return view
end
State.egg={switch="pals",
	priceOf=function(state)return PalEgg.price(PalEgg.owned(state.inventoryMask))end,
	view=function(state,c)
		if not State.open(state)then return nil,"NotReady"end
		return PalEgg.view(state.inventoryMask,c.mode),nil
	end,
	grant=function(state,_,item)
		if not PalEgg.isPal(item)then return false,"InvalidRack"end
		if Eggs.isOwned(state.inventoryMask,item)then return false,"AlreadyOwned"end
		state.inventoryMask=bit32.bor(state.inventoryMask,Eggs.bit(item))
		return true
	end,
	rarity=function(_,item)return PalEgg.tier(item)end}
return State
