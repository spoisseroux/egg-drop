-- NEW until tapped, which card shows it (PLAN-ONE-ENTRY.md C, LOOK-ONE-ENTRY.md 2). One rule per card kind, and every
-- roll-up dot (the Dress up button, the Dress up tabs, the Wardrobe slot tabs, the Companions Toys row) asks the same
-- card rule over the cards it stands for, so a dot never shows with nothing under it to tap.
-- `fresh` is the client's FreshSeen (has(key)). The Alive `freshbadge` switch off: nothing shows anywhere (the server
-- still records). Pure apart from the two drawn parts at the end (the card sticker and the dot), which load DeckKit
-- only when drawn.
--   FreshBadges.on()                                   the switch (`forced` is a spec seam)
--   FreshBadges.has(fresh, key)                        one key, through the switch
--   FreshBadges.outfitKeys(petId, item, closet)        the keys a Wardrobe card stands for
--   FreshBadges.outfitCard(fresh, petId, item, closet, owned)
--   FreshBadges.outfitSlot(fresh, petId, slot, owned, closet)   a Wardrobe slot tab (its cards)
--   FreshBadges.outfitPet(fresh, petId, owned, closet)          the Dress up Outfit tab (every slot)
--   FreshBadges.toyKeys(toyId) / toyCard(fresh, toyId, state) / toys(fresh, state)
--   FreshBadges.colourKey(cardId) / colourCard(fresh, cardId) / colourTab(fresh, state) / shineTab(fresh, state)
--   FreshBadges.charmCard(fresh, id) / charmTab(fresh, ids)
--   FreshBadges.customize(fresh, state, petId)         the Customize button and tile (Colour, Materials, Charm)
--   FreshBadges.wardrobe(fresh, state, petId)          the Wardrobe tile (this pet's outfits)
--   FreshBadges.dressUp(fresh, state, petId)           either
--   FreshBadges.sticker(parent) / dot(parent, size)    the drawn parts
local Shared=game:GetService("ReplicatedStorage").Shared
local Fresh=require(Shared.FreshItems)
local Alive=require(Shared.Alive)
local Wear=require(Shared.WearableCatalog)
local ToyCatalog=require(Shared.ToyCatalog)
local CharmCatalog=require(Shared.PetCharmCatalog)
local Badges={Feature="freshbadge",forced=nil}
Badges.Sticker=Vector2.new(36,16)
Badges.Dot=10 -- tabs, the Toys row, a swatch
Badges.ButtonDot=12 -- the Customize button
Badges.Inset=4

function Badges.on()
	if Badges.forced~=nil then return Badges.forced==true end
	local ok,on=pcall(Alive.on,Badges.Feature)
	return ok and on==true
end
function Badges.has(fresh,key)
	if type(key)~="string"or type(fresh)~="table"or type(fresh.has)~="function"or not Badges.on()then return false end
	return fresh:has(key)==true
end
local function any(fresh,keys)
	for _,key in ipairs(keys)do if Badges.has(fresh,key)then return true end end
	return false
end
Badges.any=any
-- A cheap first look: no visible key under `prefix` means no card under it can be NEW (the roll-ups skip their walk).
local function none(fresh,prefix)
	return type(fresh)~="table"or(type(fresh.any)=="function"and not fresh:any(prefix))
end
local function ownedSet(owned)
	local set={};for _,id in ipairs(type(owned)=="table"and owned or {})do set[id]=true end
	return set
end

-- Wardrobe -----------------------------------------------------------------------------------------------------------
-- A closet base card stands for its whole family (every colour of the base); any other card (None excepted) for itself.
function Badges.outfitKeys(petId,item,closet)
	if type(item)~="table"or item.none or type(item.id)~="string"then return {}end
	local keys={}
	if closet==true and not item.variant then
		for _,row in ipairs(Wear.family(petId,item.id))do table.insert(keys,Fresh.outfit(petId,row.id))end
	end
	if #keys==0 then table.insert(keys,Fresh.outfit(petId,item.id))end
	return keys
end
-- Only an owned colour counts (an unowned card is locked: no NEW).
function Badges.outfitCard(fresh,petId,item,closet,owned)
	local mine=ownedSet(owned)
	for _,key in ipairs(Badges.outfitKeys(petId,item,closet))do
		local id=string.match(key,"^outfit:[^:]+:(.+)$")
		if id and mine[id]and Badges.has(fresh,key)then return true end
	end
	return false
end
-- The cards of one slot tab: the closet's (one per base) or the shop's, an egg-only base only once owned (as the
-- Wardrobe lists them, WardrobeShop.slotCards).
function Badges.slotCards(petId,slot,owned,closet)
	local items=if closet==true then Wear.closetTab(petId,slot,owned)else Wear.shopTab(petId,slot,owned)
	return require(script.Parent.AngelWings).ownedOnly(items,owned)
end
function Badges.outfitSlot(fresh,petId,slot,owned,closet)
	if not Badges.on()or type(petId)~="string"or none(fresh,"outfit:"..petId..":")then return false end
	for _,item in ipairs(Badges.slotCards(petId,slot,owned,closet))do
		if Badges.outfitCard(fresh,petId,item,closet,owned)then return true end
	end
	return false
end
function Badges.outfitPet(fresh,petId,owned,closet)
	if not Badges.on()or type(petId)~="string"or none(fresh,"outfit:"..petId..":")then return false end
	for _,tab in ipairs(Wear.Tabs)do
		if Badges.outfitSlot(fresh,petId,tab.slot,owned,closet)then return true end
	end
	return false
end

-- Toys ---------------------------------------------------------------------------------------------------------------
-- A toy card stands for the toy and each of its colours.
function Badges.toyKeys(toyId)
	if not ToyCatalog.known(toyId)or toyId==ToyCatalog.Default then return {}end
	local keys={Fresh.toy(toyId)}
	for _,row in ipairs(require(script.Parent.ToySkinLook).forToy(toyId))do table.insert(keys,Fresh.toySkin(row.id))end
	return keys
end
-- Only an owned toy counts (an unowned one is a locked card: no NEW).
function Badges.toyCard(fresh,toyId,state)
	if type(state)=="table"and not ToyCatalog.owns(state.toyUnlocks,toyId)then return false end
	return any(fresh,Badges.toyKeys(toyId))
end
-- A swatch's key: the toy's own colour ("none", Original) is the toy; any other is that colour.
function Badges.toySwatchKey(toyId,skinId)
	return if skinId==nil or skinId=="none"then Fresh.toy(toyId)else Fresh.toySkin(skinId)
end
function Badges.toys(fresh,state)
	if not Badges.on()or none(fresh,"toy")then return false end
	for _,id in ipairs(ToyCatalog.Order)do if Badges.toyCard(fresh,id,state or {})then return true end end
	return false
end

-- Colour and Shine (ColourPanel card ids "c:<id>" and "m:<id>") ---------------------------------------------------------
function Badges.colourKey(cardId)
	if type(cardId)~="string"then return nil end
	local kind,value=string.match(cardId,"^(%a):(.+)$")
	if kind=="c"then return Fresh.paint(value)elseif kind=="m"then return Fresh.mat(value)end
	return nil
end
function Badges.colourCard(fresh,cardId)return Badges.has(fresh,Badges.colourKey(cardId))end
function Badges.colourTab(fresh,state)
	if not Badges.on()or none(fresh,"paint:")then return false end
	local Panel=require(script.Parent.ColourPanel)
	if not Panel.on(state)then return false end
	for _,id in ipairs(Panel.ownedColours(state))do if Badges.has(fresh,Fresh.paint(id))then return true end end
	return false
end
function Badges.shineTab(fresh,state)
	if not Badges.on()or none(fresh,"mat:")then return false end
	local Panel=require(script.Parent.ColourPanel)
	if not Panel.on(state)then return false end
	for _,id in ipairs(Panel.ownedMats(state))do if Badges.has(fresh,Fresh.mat(id))then return true end end
	return false
end

-- Charm --------------------------------------------------------------------------------------------------------------
function Badges.charmCard(fresh,id)
	return id~="none"and CharmCatalog.known(id)and Badges.has(fresh,Fresh.charm(id))
end
-- `ids`: the charm cards shown (default: every shape).
function Badges.charmTab(fresh,ids)
	if not Badges.on()or none(fresh,"charm:")then return false end
	for _,id in ipairs(ids or CharmCatalog.Order)do if Badges.charmCard(fresh,id)then return true end end
	return false
end

-- Beta 60 rows 7 and 8: Customize and the Wardrobe are two doors again, so their dots are two checks.
-- Customize (the focus view's Customize button, the Companions Customize tile): Colour, Materials and Charm.
function Badges.customize(fresh,state,petId)
	if not Badges.on()or type(state)~="table"then return false end
	return Badges.colourTab(fresh,state)or Badges.shineTab(fresh,state)or Badges.charmTab(fresh)
end
-- The Wardrobe (the Companions Wardrobe tile): this pet's owned outfits.
function Badges.wardrobe(fresh,state,petId)
	if not Badges.on()or type(state)~="table"or type(petId)~="string"then return false end
	local row=type(state.petWearables)=="table"and state.petWearables[petId]or nil
	local owned=type(row)=="table"and row.owned or {}
	local closet=require(Shared.DailyRack).on("rack")
	return Badges.outfitPet(fresh,petId,owned,closet)
end
-- Both (kept for callers that want any look NEW on this pet).
function Badges.dressUp(fresh,state,petId)
	return Badges.customize(fresh,state,petId)or Badges.wardrobe(fresh,state,petId)
end

-- Drawn parts ----------------------------------------------------------------------------------------------------------
-- The card sticker (CustomizeCards' NEW: 36 x 16, Stars fill, ink text) with a 1 px ink stroke so it holds on light
-- themes. The caller positions it (top right) and shows it.
function Badges.sticker(parent)
	local Kit=require(script.Parent.DeckKit)
	local UICopy=require(Shared.UICopy)
	local badge=Kit.frame(parent,"NewBadge",nil,UDim2.new(),UDim2.fromOffset(Badges.Sticker.X,Badges.Sticker.Y),8)
	badge.BackgroundTransparency=0;badge.BackgroundColor3=Kit.Color.stars;badge.ZIndex=parent.ZIndex+2
	Kit.node("UIStroke",badge,{Name="Ink",Thickness=1,Color=Kit.Color.ink,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
	local text=Instance.new("TextLabel");text.Name="Text";text.BackgroundTransparency=1;text.Size=UDim2.fromScale(1,1)
	text.FontFace=Kit.Type.Label[3];text.TextSize=10;text.TextColor3=Kit.Color.ink;text.Text=UICopy.get("r4.customize.newBadge")
	text.Active=false;text.ZIndex=badge.ZIndex+1;text.Parent=badge
	badge.Visible=false
	return badge
end
-- The roll-up / swatch dot: a round Stars dot with a 1.5 px ink edge. No number, no pulse.
function Badges.dot(parent,size)
	local Kit=require(script.Parent.DeckKit)
	size=size or Badges.Dot
	local dot=Kit.frame(parent,"FreshDot",nil,UDim2.new(),UDim2.fromOffset(size,size),999)
	dot.BackgroundTransparency=0;dot.BackgroundColor3=Kit.Color.stars;dot.ZIndex=parent.ZIndex+4;dot.Active=false
	Kit.node("UIStroke",dot,{Name="Ink",Thickness=1.5,Color=Kit.Color.ink,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
	dot.Visible=false
	return dot
end
-- A dot at the top right of `parent`, `inset` px in (a negative inset overhangs), made once and shown or hidden.
function Badges.cornerDot(parent,shown,size,inset)
	local dot=parent:FindFirstChild("FreshDot")
	if not dot then
		if not shown then return nil end
		dot=Badges.dot(parent,size)
	end
	size=size or Badges.Dot;inset=inset or Badges.Inset
	dot.AnchorPoint=Vector2.new(1,0);dot.Position=UDim2.new(1,-inset,0,inset);dot.Size=UDim2.fromOffset(size,size)
	dot.Visible=shown==true
	parent:SetAttribute("FreshDot",shown==true)
	return dot
end
return Badges
