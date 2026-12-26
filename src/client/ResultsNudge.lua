-- The results nudge and the Welcome bonus row (growth cuts 2026-11-25, GROWTH-CUTS-LOOK section 3;
-- FeatureFlags.StarterBonus). Pure (spec-checked); init.client's resultsData fills the screen's data from it.
--   Which egg: the Toy Egg while the player owns no toy (and one is left), else the Customization Egg; when that is
--   not on sale here, the Toy Egg (if a toy is left), else no line.
--   With the Pal Egg there (rack.pal), the rack's Paint Egg there (rack.paint) or a simpler start on (UnlockClient; artifacts/pals-2026-12-26/PLAN.md), only an egg
--   whose tile is on the Hatch eggs list and can be hatched: the Pal Egg while a pal is left, then the rule above with the
--   rack's own Toy and Paint Eggs where they took those places. The id is the tile's, so the results' button selects it.
--   The line: "{egg}: you have enough!" (gold) or "{egg}: N more Stars" after this round's payout; "this one is free!".
local Shared=game:GetService("ReplicatedStorage").Shared
local UICopy=require(Shared.UICopy)
local Toys=require(Shared.ToyCatalog)
local LookEgg=require(Shared.LookEggCatalog)
local Nudge={}

local function toyName()
	local ok,Models=pcall(require,Shared.EggModels)
	return if ok and type(Models)=="table"and Models.toy and Models.toy.name then Models.toy.name else "Toy Egg"
end

-- Is the Customization Egg on sale to this snapshot? (Restricted players still buy it: their next item is fixed.)
function Nudge.lookOnSale(state)
	return LookEgg.EnablePurchases==true and type(state)=="table"and state.lookAvailable~=false
end
-- A rack egg that can be hatched now or for more Stars (not resting, full or broken), or nil.
local function offer(state,id)
	local Rack=require(script.Parent.RackShop)
	local action=Rack.action(state,id)
	if action.enabled~=true and type(action.short)~="number"then return nil end
	local free=action.free==true
	return{id=id,name=UICopy.get(Rack.Kinds[id].name),cost=if free then 0 else Rack.price(state,id),free=free or nil}
end
-- The pick among the open tiles; false when the old rule holds (no Pal Egg, a simpler start off, and the Customization Egg
-- still on the list: once the rack's Paint Egg has its place, naming it sent the results' button to a tile that is not there).
local function openEgg(state)
	local Rack,Unlock=require(script.Parent.RackShop),require(script.Parent.UnlockClient)
	local pal=Rack.eggView(state,"pal")~=nil
	if not pal and Unlock.switch()~=true and not Rack.eggView(state,"paint")then return false end
	local found=if pal then offer(state,"pal")else nil
	if found then return found end
	local unlocks=if type(state.toyUnlocks)=="table"then state.toyUnlocks else {}
	local toy=nil
	if Rack.eggView(state,"toy")then toy=offer(state,"toy")
	elseif #Toys.remaining(unlocks)>0 then toy={id="toy",name=toyName(),cost=Toys.Cost}end
	if toy and next(unlocks)==nil then return toy end
	if Rack.eggView(state,"paint")then
		found=if Unlock.eggOpen("paint")then offer(state,"paint")else nil
	elseif Nudge.lookOnSale(state)and Unlock.eggOpen("look")then
		found={id="look",name=UICopy.get("hatch.egg.look.name"),cost=LookEgg.Price}
	end
	return found or toy
end
-- {id = the egg's tile, name, cost, free?} or nil.
function Nudge.egg(state)
	if type(state)~="table"then return nil end
	local ok,open=pcall(openEgg,state)
	if ok and open~=false then return open end
	local unlocks=if type(state.toyUnlocks)=="table"then state.toyUnlocks else {}
	local ownsToy=next(unlocks)~=nil
	local ok,left=pcall(Toys.remaining,unlocks)
	local toyLeft=ok and type(left)=="table"and #left>0
	local toy={id="toy",name=toyName(),cost=Toys.Cost}
	if not ownsToy and toyLeft then return toy end
	if Nudge.lookOnSale(state)then return{id="look",name=UICopy.get("hatch.egg.look.name"),cost=LookEgg.Price}end
	if toyLeft then return toy end
	return nil
end
-- {text, ready, short} for `egg` and the wallet after this round's payout; nil without an egg.
function Nudge.line(egg,balance)
	if type(egg)~="table"or type(egg.cost)~="number"then return nil end
	if egg.free==true then return{text=UICopy.get("results.next.free",{egg=egg.name}),ready=true,short=0}end
	balance=if type(balance)=="number"and balance==balance then math.floor(balance)else 0
	local short=egg.cost-balance
	if short<=0 then return{text=UICopy.get("results.next.ready",{egg=egg.name}),ready=true,short=0}end
	if short==1 then return{text=UICopy.get("results.next.shortOne",{egg=egg.name}),ready=false,short=1}end
	return{text=UICopy.get("results.next.short",{egg=egg.name,count=short}),ready=false,short=short}
end
-- The payout row for a saved receipt's Welcome bonus (nil when it paid none). Goes first, in gold.
function Nudge.starterRow(reward)
	local starter=type(reward)=="table"and reward.starter
	if type(starter)~="number"or starter~=starter or starter<=0 then return nil end
	return{name=UICopy.get("results.starter.row"),short=UICopy.get("results.short.welcome"),amount=math.floor(starter),gold=true,starter=true}
end
-- Retention slice 14 (Together): the receipt's Together Star (0 when it paid none). Flat, so resultsData takes it out
-- of the "2× Stars" remainder.
function Nudge.togetherAmount(reward)
	local n=type(reward)=="table"and reward.together
	if type(n)~="number"or n~=n or n<=0 then return 0 end
	return math.floor(n)
end
-- Its payout row ("Together  +1"; on the day's fifth "Together bonus: all 5 today!"), nil when it paid none.
function Nudge.togetherRow(reward)
	local n=Nudge.togetherAmount(reward)
	if n<=0 then return nil end
	return{name=UICopy.get(if reward.togetherDone==true then "together.done"else "together.badge"),short=UICopy.get("together.badge"),
		amount=n,signed=true,together=true}
end
-- Hatch eggs becomes the primary button: the line says "enough" in a round that paid a Welcome bonus.
function Nudge.hatchPrimary(line,reward)
	return type(line)=="table"and line.ready==true and Nudge.starterRow(reward)~=nil
end

return Nudge
