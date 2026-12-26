local Stars=require(script.Parent.StarText)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService=game:GetService("TextService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Art = require(script.Parent.DeckArt)
local Portrait = require(script.Parent.PetPortrait)
local HatchCinematic = require(script.Parent.HatchCinematic)
local RevealStage = require(script.Parent.RevealStage)
local Pets = require(ReplicatedStorage.Shared.PetCatalog)
local Catalog = require(ReplicatedStorage.Shared.EggCatalog)
local EggArt = require(script.Parent.EggArt)
local HueCatalog=require(ReplicatedStorage.Shared.HueCatalog)
local OddsText=require(ReplicatedStorage.Shared.OddsText)
local MaterialCatalog=require(ReplicatedStorage.Shared.MaterialCatalog)
local JarArt=require(script.Parent.HueJarArt)
local ToyCatalog=require(ReplicatedStorage.Shared.ToyCatalog);local FeatureCatalog=require(ReplicatedStorage.Shared.FeatureCatalog)
local ShelfEffects=require(script.Parent.EggShelfEffects)
local Kit=require(script.Parent.DeckKit)
local UICopy=require(ReplicatedStorage.Shared.UICopy)
local EggPreview=require(script.Parent.EggPreview3D)
local Peek=require(script.Parent.PetPeek)
local FeatureFlags=require(ReplicatedStorage.Shared.FeatureFlags)
local NextItem=require(script.Parent.NextItemText)
local C=require(script.Parent.CelebrationKit)
local HintGlyphs=require(script.Parent.HintGlyphs)
-- QA v2 (R1/R3 re-cut): the stamp card and the daily stamp button moved from Hatch eggs
-- to Quests (QuestLog, R3), where the daily things live together. Hatch eggs keeps no
-- daily state; `send("daily", day)` stays the server action the quest screen sends.
-- v1 sells item eggs only; the Companion Egg is retired (one pet, Zivvi). The Feature
-- Egg is hidden with the Features tab (Shared.FeatureFlags); a pending feature hatch
-- still opens through "Open saved feature". The Material Egg is off for v1
-- (MaterialCatalog.EnablePurchases); a pending finish still opens through "Open saved material".
-- Customization Egg (slice 4, 2026-11-16): it replaces the Hue Egg on the list. A saved Hue
-- Egg result still opens through "Open saved jar". Its art reuses the Hue Egg's until the new
-- egg art lands (LookArt).
local LookEgg=require(game:GetService("ReplicatedStorage").Shared.LookEggCatalog)
local liveOrder={"toy","look"}
if MaterialCatalog.EnablePurchases then table.insert(liveOrder,2,"material")end
if FeatureFlags.Features then table.insert(liveOrder,2,"feature")end
-- v2 Stat Eggs: last on the list. Its card and button come from StatEggOdds; the hatch is
-- StatEggReveal (onOpenStat), not the item cinematic (the hatch redesign comes later).
local StatEggCatalog=require(game:GetService("ReplicatedStorage").Shared.StatEggCatalog)
local StatOdds=require(script.Parent.StatEggOdds)
if StatEggCatalog.Enabled then table.insert(liveOrder,"stat")end
-- The art each egg borrows until its own shell exists.
-- Slice 2: the Toy Colour Egg wears the Toy Egg's shell, the Deck Egg the Customization Egg's (EggCorner's drops).
-- Beta 57: the Names Egg wears the Material Egg's shell (not sold in v1, so never beside it) until it has its own; the
-- machine drops the same shell for it (init's onNameEgg).
-- Beta (62) row 19: the table lives in HatchWarmup (which warms each egg's art before its hatch), read from there.
-- 2026-12-02: the 2D art is the egg's own once the second sheet has it (HatchWarmup.art2D), else the borrowed one
local function artOf(id)return require(script.Parent.HatchWarmup).art2D(id)end
-- Round 3: the 3D shell type for an egg (the Stat Egg has its own; the 2D art still borrows Feature's).
local function shellOf(id)return require(script.Parent.HatchWarmup).shellOf(id)end
-- The daily rack (ROTATION-BRIEF 3, switch daily_rack): the Outfit Egg's tile joins the list (above the Paint Egg)
-- only while the snapshot carries `rack`; its pane, odds rows and sheet are RackShop's and RackPicks'. Off: no tile.
local RackShop=require(script.Parent.RackShop)
-- state: the snapshot, for the Pal Egg only (its price is by pals owned; every other egg's is its catalogue's).
local function shopRecipe(id,state)
 if id=="pal"then return {id="pal",name=UICopy.get("hatch.egg.pal.name"),cost=RackShop.price(state,"pal")or 0}end
 if id=="outfit"then return {id="outfit",name=UICopy.get("hatch.egg.outfit.name"),cost=require(ReplicatedStorage.Shared.DailyRack).Price}end
 -- Rotation slice 2 (ROTATION-2-BRIEF 1, 2): the Toy Colour Egg and the Deck Egg (their prices: ToySkins, DeckRack).
 if id=="toycolour"then return {id="toycolour",name=UICopy.get("hatch.egg.toycolour.name"),cost=require(ReplicatedStorage.Shared.ToySkins).Price}end
 -- The colour system (switch rack_colours): the Paint Egg as a rack egg (PaintRack: today's colours, finishes, charms).
 if id=="paint"then return {id="paint",name=UICopy.get("hatch.egg.paint.name"),cost=require(ReplicatedStorage.Shared.PaintRack).Price}end
 if id=="deck"then return {id="deck",name=UICopy.get("hatch.egg.deck.name"),cost=require(ReplicatedStorage.Shared.DeckRack).Price}end
 if id=="stat"then return {id="stat",name=UICopy.get("hatch.egg.stat.name"),cost=StatEggCatalog.Price}end
 -- Beta 57: the Names Egg (NameCatalog.Price; the snapshot's names.price is the same number, RackShop.namesPrice)
 if id=="name"then return {id="name",name=UICopy.get("hatch.egg.name.name"),cost=require(ReplicatedStorage.Shared.NameCatalog).Price}end
 if id=="hue"then return {id="hue",name="Hue Egg",cost=HueCatalog.Cost}end
 if id=="look"then return {id="look",name=UICopy.get("hatch.egg.look.name"),cost=LookEgg.Price}end
 if id=="toy"then return {id="toy",name="Toy Egg",cost=ToyCatalog.Cost}end
 if id=="feature"then return {id="feature",name="Feature Egg",cost=FeatureCatalog.Cost}end
 if id=="material"then return {id="material",name="Material Egg",cost=MaterialCatalog.Cost}end
 local source=Catalog.ById[id]or Catalog.ById.meadow
 return {id=source.id,name=if id=="meadow"then "Companion Egg"else source.name,cost=source.cost}
end

local SaveNotice=require(script.Parent.SaveNotice)
local View = {}
View.shellOf=shellOf
View.__index = View
-- ── Gift mode (ONBOARDING-P2-BRIEF section 1, ARCH-REVIEW-P2 2; Onboard "gifts") ─────────────────────────────
-- The gift chain's free egg comes out of this screen: the gift's tile is selected and lit (the lesson pointer's ring and
-- hand, TeachPointer, from init; a FREE sticker in place of its price), the other tiles sit dimmed but still select and
-- buy, and the pane's button reads "Hatch free!". Beta 42 note 4: the first tap on the gift's tile only picks it (a
-- bounce, self.giftPicked; GiftShop.route "pick"), and the pointer glides to Hatch free! (GiftShop.aim); cleared on
-- every open.
-- That press is the gift branch, first in actPrimary: it never sends a buy and never opens a buy page (onOpen*). It
-- calls onGift(kind, done) (the chain's shopCrank, the same ask the chip sent) and stays latched until done.
-- view.giftSource() -> the kind the chain offers now (GiftChain:shopGift) is asked on every update; the snapshot must
-- still say it is ready and not given.
-- The rules are GiftShop's (pure, spec-checked); this draws them.
local GiftShop=require(script.Parent.GiftShop)
View.GiftTile=GiftShop.Tile
View.GiftPink=Color3.fromHex("#FF6FA8")
View.GiftDim=.4   -- the other tiles at 60%: a veil of the panel over them (never blocking a tap)
-- The eggs on the list for this snapshot: liveOrder, with the rack tiles while `rack` is there (RackShop.order: the
-- Outfit Egg before the Paint Egg; slice 2's Toy Colour Egg after the Toy Egg once a toy is owned, the Deck Egg after
-- the Paint Egg once the Snack gift is recorded).
-- A simpler start (UnlockClient; Onboard `unlocks`): then only the eggs that are open (the Pal, Outfit and Toy Eggs always
-- are); `order` itself when all are. Anything missing or broken is open.
function View.openEggs(order)
 local ok,out=pcall(function()return require(script.Parent.UnlockClient).openEggs(order)end)
 return if ok then out else order
end
function View.orderFor(state)return View.openEggs(RackShop.order(liveOrder,state))end
-- The client-local "New" dot (ROTATION-2-BRIEF 4): on a new rack tile until it is first opened, this session.
View.seenTiles={}
function View:eggOrder()return View.orderFor(self.state)end
function View.giftMode(kind,state)return GiftShop.mode(kind,state,View.orderFor(state))end
-- Is the selected tile the gift's?
function View:giftSelected()
 return GiftShop.route({gift=self.gift,lastHatch=self.state.lastHatch,selected=self.selected})=="gift"
end
-- Every update: gift mode from the chain's offer and the snapshot. While latched (the ask is out) the mode holds on the
-- snapshot alone (the chain is cranking then); the switch going off (no `gifts`) drops the mode and the latch.
function View:refreshGift()
 -- the pick is this open's (beta 42 note 4)
 if self.giftPickSerial~=self.openSerial then self.giftPickSerial=self.openSerial;self.giftPicked=nil;self.giftOddsDone=nil end
 local latch=self.giftLatch
 if latch and not GiftShop.held({at=self.giftLatchAt},self.state,os.clock())then self.giftLatch=nil;latch=nil end
 local asked=latch
 if not asked and self.giftSource then local ok,kind=pcall(self.giftSource);if ok then asked=kind end end
 local mode=View.giftMode(asked,self.state)
 local was=self.gift
 self.gift=mode
 -- First seen on this open: the gift's tile is selected (and scrolled into view by the selection's own path).
 if mode and self.giftOpenSerial~=self.openSerial and not self.state.lastHatch then
  self.giftOpenSerial=self.openSerial
  local tile=View.GiftTile[mode]
  if self.selected~=tile and not self.pending then self.selected=tile;self.refocusRecipeId=tile end
 end
 self:aimPal()
 return was~=mode
end
-- Once per open: the Pal Egg's tile is the one selected. A route to another egg (selectRecipe after the open) wins.
function View:aimPal()
 if not self.shade.Visible or self.palOpenSerial==self.openSerial then return end
 self.palOpenSerial=self.openSerial
 if self.pending or not RackShop.palAim(self.state,self.gift)or self.selected=="pal"then return end
 self.selected="pal";self.refocusRecipeId="pal"
end
-- A tap on a tile: on the gift's own tile, not yet picked, it only picks it (selects it, a bounce; the pointer moves to
-- Hatch free!). True when the tap was that pick.
function View:pickGift(id,tile)
 if not self.gift or View.GiftTile[self.gift]~=id then return false end
 if GiftShop.route({latch=self.giftLatch,gift=self.gift,lastHatch=self.state.lastHatch,selected=id,tile=true,picked=self.giftPicked})~="pick"then return false end
 self.giftPicked=true
 if self.selected~=id then self:selectRecipe(id)end
 if tile then Kit.boing(tile)end
 return true
end
-- The gift press: latched until the chain's done (never a second ask, never a paid buy while it is out).
function View:hatchGift()
 local kind=self.gift
 if not kind or self.giftLatch or not self.onGift then return false end
 self.giftLatch=kind;self.giftLatchAt=os.clock()
 local finished=false
 local function done()
  if finished then return end
  finished=true
  if self.giftLatch==kind then self.giftLatch=nil end
  if not self.destroyed and self.shade.Visible then self:update(self.state)end
 end
 self:refreshFooter()
 local ok,sent=pcall(self.onGift,kind,done)
 if not ok or sent~=true then done();return false end
 if self.onAccepted then self.onAccepted("confirm")end
 return true
end

-- ── The Outfit Egg and the Today's picks sheet (ROTATION-BRIEF 3, switch daily_rack) ───────────────────────────
-- The press goes to self.onRackEgg(done) (RackShop.mount: a fresh request id per press, a retry reuses it); the button
-- reads "Saving…" until done(outcome). A kind line (self.rackNote) under the odds says what the server answered; a
-- reveal closes the screen (the egg comes out of the machine, then its card).
-- Slice 2: every rack egg (outfit, toycolour, deck) presses through here with its own egg id; one press at a time.
function View:hatchOutfit(egg)
 egg=RackShop.kindOf(egg or self.selected)
 if self.rackLatch or self.pending then return false end
 local a=RackShop.action(self.state,egg,self.gift~=nil)
 if a.short then self:askStars(shopRecipe(egg,self.state));return false end
 if not a.enabled then if a.note then self.rackNote=a.note;self:refreshFooter()end;return false end
 if not self.onRackEgg then return false end
 self.rackLatch=os.clock();self.rackNote=nil
 local finished=false
 local ok,sent=pcall(self.onRackEgg,function(outcome)
  if finished then return end
  finished=true
  self.rackLatch=nil
  self.rackNote=type(outcome)=="table"and outcome.text or nil
  if not self.destroyed and self.shade.Visible then self:update(self.state)end
 end,egg)
 if not ok or sent~=true then self.rackLatch=nil;self:refreshFooter();return false end
 Peek.hop()
 if self.onAccepted then self.onAccepted("confirm")end
 self:refreshFooter()
 return true
end
-- ── The Names Egg (beta 57: "dont we need a names egg??") ───────────────────────────────────────────────────────
-- The press goes to self.onNameEgg(done) (init: NameScreen.mount's shopBuy, the naming screen's own nameEggBuy with
-- its quote, op id and retry); the button reads "Saving…" until done(outcome), and a refusal's kind line
-- (self.nameNote) sits under the odds. A Saved answer closes this screen: the egg comes out of the machine, then the
-- Names Egg reveal (NameEggReveal), whose Use it opens the naming screen with the new piece.
function View:hatchName()
 if self.nameLatch or self.pending then return false end
 local a=RackShop.namesAction(self.state)
 if a.short then self:askStars(shopRecipe(RackShop.NamesTile));return false end
 if not a.enabled or not self.onNameEgg then return false end
 self.nameLatch=os.clock();self.nameNote=nil
 local finished=false
 local ok,sent=pcall(self.onNameEgg,function(outcome)
  if finished then return end
  finished=true
  self.nameLatch=nil
  self.nameNote=type(outcome)=="table"and outcome.text or nil
  if not self.destroyed and self.shade.Visible then self:update(self.state)end
 end)
 if not ok or sent~=true then self.nameLatch=nil;self:refreshFooter();return false end
 Peek.hop()
 if self.onAccepted then self.onAccepted("confirm")end
 self:refreshFooter()
 return true
end
-- The rack's pet (the one out) and its look, for the sheet's previews.
function View:rackPet()
 local view=RackShop.view(self.state)
 return view and view.pet or "pip"
end
-- Tap an odds row: the sheet on it (the Outfit Egg's picks, the gift pinned first in gift mode; the Paint Egg's pots).
-- Beta 54 note 6: while the gift chain holds the shop (gift mode: still onboarding), the sheet says on top that these
-- picks come after the tutorial (RackShop.laterNotice); the gift's own pinned hat stays first.
function View:openPicks(rowId)
 if self.picks or not self.shopPanel or self.selected=="pal"then return false end -- (the Pal Egg has no picks sheet)
 local phone=self.shopGeom~=nil and self.shopGeom.phone
 local onboarding=type(self.gift)=="string"
 local model
 if self.selected==RackShop.Tile then
  local gift=if self:giftSelected()and self.gift=="outfit"then View.outfitGift(self.state)else nil
  model=RackShop.sheet(RackShop.view(self.state),{gift=gift,onboarding=onboarding,focus=rowId,phone=phone,petId=self:rackPet()})
 elseif RackShop.isTile(self.selected,self.state)then
  -- slice 2: the Toy Colour Egg's toys in their colours, the Deck Egg's plates and ball themes
  model=RackShop.sheet(RackShop.eggView(self.state,self.selected),{egg=self.selected,onboarding=onboarding,focus=rowId,phone=phone,petId=self:rackPet()})
 elseif self.selected=="look"then
  model=RackShop.paintSheet(View.lookOdds(self.state).rows,self.state,{onboarding=onboarding,focus=rowId,phone=phone,petId=self:rackPet()})
 else return false end
 local petId=model.petId or self:rackPet()
 local ok,sheet=pcall(function()
  return require(script.Parent.RackPicks).open(self.shopPanel,model,{petId=petId,phone=phone,reduced=function()return self:eggReduced()end,
   appearance=function()return if self.appearanceFor then self.appearanceFor(petId)else {}end,
   onClose=function()
    self.picks=nil
    if self.gift=="outfit"and self:giftSelected()then self.giftOddsDone=true end
    if not self.destroyed and self.shade.Visible then self:refreshFooter()end
   end})
 end)
 if not ok then warn("[RackPicks] "..tostring(sheet));return false end
 self.picks=sheet
 return true
end
function View:closePicks()if self.picks then local s=self.picks;self.picks=nil;pcall(s.close,s)end end
-- The pointer's targets (GiftShop.aim "odds" and "sheet").
function View:oddsTarget()
 local holder=self.oddsHolder;if not holder then return nil end
 for _,row in ipairs(holder:GetChildren())do
  local tap=row:FindFirstChild("Tap")
  if tap and row:GetAttribute("Order")==1 then return tap end
 end
 return nil
end
function View:picksTarget()return self.picks and self.picks.button or nil end
-- The Outfit gift's hat (the server's `gifts.outfit`), or nil.
function View.outfitGift(state)
 local g=type(state)=="table"and state.gifts or nil
 return if type(g)=="table"and type(g.outfit)=="string"then g.outfit else nil
end

local function frame(parent, name, color, position, size, z)
	return Art.frame(parent, name, color, position, size, z or 23)
end

local function label(parent, name, content, position, size, color, maximum)
	local node = Art.text(parent, name, content, position,size,if color==Art.Amber then "reward"else color or "text",maximum or 14,
		Art.Font.Body)
	Art.fitText(node, maximum or 14, 10, 4, true)
	return node
end

local function button(parent, name, content, position, size, color, z)
	local node = Instance.new("TextButton")
	node.Name, node.Text, node.Position, node.Size = name, content, position, size
	node.BackgroundColor3 = if type(color)=="string"then Art.paletteColor(color)else color or Art.Raised
	node.TextColor3 = if color == Art.Amber or color == Art.Leaf then Art.Ink else Art.Silver
	node.Font, node.TextSize, node.ZIndex = Art.Font.Action, 14, z or 24
	node.BorderSizePixel, node.Parent = 0, parent
	if type(color)=="string"then Art.bind(node,{BackgroundColor3=color})elseif not color then Art.bind(node,{BackgroundColor3="raised"})end
 Art.bind(node,{TextColor3=if color==Art.Amber or color==Art.Leaf then "ink"else "text"})
 Art.button(node, 10)
	Art.fitText(node, 14, 10, 8, true)
	return node
end

local function eggGraphic(parent, recipeId, color, y)
	local scene = frame(parent, "EggStand", "ink", UDim2.fromOffset(0, y), UDim2.new(1, -5, 0, 112))
	Art.corner(scene, 14)
	Art.shade(scene, 1.1, 0.82)
	local halo = frame(scene, "WarmLight", color, UDim2.new(0.5, -42, 0.5, -42), UDim2.fromOffset(84, 84))
	halo.BackgroundTransparency = 0.91
	Art.corner(halo, 1000)
	Art.stroke(halo, color, 0.72, 2)
	local plinth = frame(scene, "Stand", Art.Canopy, UDim2.new(0.5, -54, 0.5, 25), UDim2.fromOffset(108, 19))
	Art.corner(plinth, 1000)
	Art.stroke(plinth, Art.Leaf, 0.48, 2)
	for side = -1, 1, 2 do
		Art.leaf(scene, "Leaf", UDim2.new(0.5, side * 35 - 8, 0.5, 9),
			UDim2.fromOffset(14, 31), Art.Leaf, side * 48)
	end
	EggArt.create(scene, artOf(recipeId), UDim2.new(0.5, -32, 0.5, -44), UDim2.fromOffset(64, 82), scene.ZIndex + 2)
end

function View.new(parent, audio, reduceEffects, sendCommand)
	local shade = frame(parent, "EggHatchView", "ink", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 20)
	shade.BackgroundTransparency, shade.Active, shade.Visible = 1, true, false
	local card = frame(shade, "Card", "panel", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(560, 540), 21)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	Art.panel(card, 16, "accent")
	local heading = label(card, "Heading", "Hatch eggs", UDim2.fromOffset(12, 6), UDim2.new(1, -148, 0, 24), "text", 20)
	heading.Font = Art.Font.Heading
	-- QA v2: the card's old Stars chip is gone. The shared header's wallet (WalletStar) is
	-- the one Stars counter on Hatch eggs; the result card never showed it.
	local note = label(card, "Notice", "Earn Stars. Choose an egg for your pet.", UDim2.fromOffset(12, 29),
		UDim2.new(1, -24, 0, 16), "muted", 11)
	local body = Instance.new("ScrollingFrame")
	body.Name, body.Position, body.Size = "Body", UDim2.fromOffset(12, 48), UDim2.new(1, -24, 1, -110)
	body.BackgroundTransparency, body.BorderSizePixel, body.ZIndex = 1, 0, 22
	body.ClipsDescendants=true
	body.ScrollBarThickness=4;Art.bind(body,{ScrollBarImageColor3="accent"})
	body.ScrollingDirection, body.ElasticBehavior = Enum.ScrollingDirection.Y, Enum.ElasticBehavior.Never
	body.Parent = card
	local close = button(card, "Close", "×", UDim2.new(0, 12, 1, -56), UDim2.new(0.30, -18, 0, 44), "raised", 60)
	Art.bareClose(close)
	local action = button(card, "Action", "Hatch", UDim2.new(0.30, 2, 1, -56), UDim2.new(0.70, -14, 0, 44), "accent", 60)
	local meet = button(card, "Meet", "Meet friend", UDim2.new(0, 12, 1, -56), UDim2.new(0.50, -18, 0, 44), "accent", 60)
	meet.Visible = false
	-- Shown only once a Robux store page is attached; the header owns its place.
	local getStars = Instance.new("TextButton")
	getStars.Name, getStars.Text, getStars.Size, getStars.ZIndex, getStars.BorderSizePixel = "GetStars", "Get Stars", UDim2.fromOffset(100, 44), 60, 0
	getStars.BackgroundColor3, getStars.TextColor3, getStars.Visible = Art.Raised, Art.Silver, false
	getStars.Parent = card
	Art.bind(getStars, { BackgroundColor3 = "raised", TextColor3 = "text" })
	Art.button(getStars, 10)
	Art.type(getStars, "Action", true)
	local revealHost = frame(card, "RevealHost", "inset", UDim2.fromOffset(10, 10), UDim2.new(1, -20, 1, -80), 40)
	revealHost.Visible = false
	Art.corner(revealHost, 14)
	local self = setmetatable({
		shade = shade, card = card, body = body, heading = heading, note = note,
		closeButton = close, action = action, meetButton = meet, getStars = getStars, revealHost = revealHost, audio = audio,
		reduceEffects = reduceEffects, sendCommand = sendCommand, selected = liveOrder[1], state = {}, pending = false,
		intentToken = 0, presentationGeneration = 0,
	}, View)
 self.shelfEffects=ShelfEffects.new(shade,{audio=audio,reduceEffects=reduceEffects,owns=function()return shade.Visible and not self:isStoreOpen() and not self.state.lastHatch and (not audio or audio.deviceActive~=false)end})
	self.cinematic = HatchCinematic.new(revealHost, audio, reduceEffects, function()
		return shade.Visible and (not self.ownsPresentation or self.ownsPresentation())
	end)
	-- Full-screen reveal (UI-SPEC-REDESIGN-CELEBRATIONS 1): the egg beats play in
	-- the card, then RevealStage covers the card and owns Meet / Play again.
	-- `revealHost`, `meetButton` and `action` keep their roles underneath.
	self.stageLayer = frame(shade, "RevealLayer", "ink", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 70)
	self.stageLayer.BackgroundTransparency, self.stageLayer.Visible = 1, false
	-- QA v2 R1.2 / R1.5: the stage covers the whole screen, under the Roblox top bar too
	-- (the menu gui is inset, so a 1x1-scale layer stopped short of the edges).
	Kit.coverScreen(self.stageLayer)
	-- QA v2 R1.3: the egg beats before the hand-off play on the same full-screen black as
	-- the stage, so no card-sized rect shows between the deck and the reveal. In result
	-- mode the card and the cinematic draw no panel of their own.
	self.revealBackdrop = Kit.frame(shade, "RevealBackdrop", nil, UDim2.new(), UDim2.fromScale(1, 1))
	self.revealBackdrop.ZIndex = shade.ZIndex
	self.revealBackdrop.BackgroundColor3, self.revealBackdrop.BackgroundTransparency = C.Stage, 0
	self.revealBackdrop.Active, self.revealBackdrop.Visible = true, false
	Kit.coverScreen(self.revealBackdrop)
	self.cinematic:setBleed(true)
	-- QA v2 (R2.5 slice): the footer legend follows the last input.
	self.inputLink = UserInputService.LastInputTypeChanged:Connect(function()
		if self.shopRoot and self.hintRow and View.inputKind() ~= self.hintKind then self:paintHints() end
	end)
	shade.Destroying:Connect(function() self:retire() end)
	self.cinematic.stageHandoff = function(info) return self:showRevealStage(info) end
	self.cinematic.stageClear = function() self:hideRevealStage() end
	-- The First Hatch: "Tap the egg" sits over the full-screen stage while it covers the card.
	self.cinematic.promptLayer = function() return self.stageLayer end
	self.cinematic.promptSpot = function() return self.reveal and self.reveal.cueSpot and self.reveal:cueSpot() end
	self.cinematic.inputKind = function() return View.inputKind() end
	Art.watchTextPreference(shade,function()return shade.Visible end,function()
		self:layout()
		if self.state.lastHatch and self.cinematic.result then
			-- Preferred text can change native leading without changing the stage size.
			self.cinematic:layout()
			self:layout()
		end
	end)
	self.sizeLink=shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:layout() end)
	self.bodySizeLink=body:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if not self.destroyed and shade.Visible then self:renderBody() end
	end)
	self:layout()
	close.Activated:Connect(function() self:close("close") end)
	getStars.Activated:Connect(function() self:openStore() end)
	meet.Activated:Connect(function() self:chooseResult("meet") end)
	action.Activated:Connect(function() self:actPrimary() end)
	return self
end

-- Retire before descendant destruction can dispatch a queued geometry change.
-- In particular, a destroyed Notice must never be reparented by layout().
function View:retire()
 if self.destroyed then return end
 self.destroyed=true
 self.selectionLayoutEpoch=(self.selectionLayoutEpoch or 0)+1
 self.presentationGeneration=(self.presentationGeneration or 0)+1
 self.legendToken=nil;self.ackRetryScheduledToken=nil;self.ackRetryNeededToken=nil
 for _,key in ipairs({"inputLink","sizeLink","bodySizeLink","eggClock"})do
  local connection=self[key];if connection then connection:Disconnect();self[key]=nil end
 end
 if self.eggWell then Peek.hide(self.eggWell)end
 if self.egg3D then self.egg3D:destroy();self.egg3D=nil end
end

-- The one primary action: Hatch (or open a saved receipt) from the list, Play again on a result.
function View:actPrimary()
		if not self.shade.Visible or self.pending then return end
		-- Gift mode (ARCH-REVIEW-P2 2): first, latched, and never a send or an onOpen* (a paid buy).
		local route=GiftShop.route({latch=self.giftLatch,gift=self.gift,lastHatch=self.state.lastHatch,selected=self.selected})
		if route=="latched"then return end
		if route=="gift"then self:hatchGift();return end
		local current = self.state
		-- The Outfit Egg (daily rack): its own press (RackShop's buyer); short of Stars, the card.
		if RackShop.isTile(self.selected,current)and not current.lastHatch and not(self.selected=="toy"and current.pendingToyResult)then self:hatchOutfit(self.selected);return end
		if not self.action.Interactable then return end
		if self.selected==RackShop.NamesTile and not current.lastHatch then self:hatchName();return end
		if self.selected=="stat"and not current.lastHatch then
			local a=StatOdds.action(current,self.statPet and self.statPet())
			if a.enabled and self.onOpenStat then Peek.hop();self.onOpenStat(a.free==true)
			elseif a.need then self:askStars(shopRecipe("stat"))end
			return
		end
		if current.lastHatch then
			self:chooseResult(View.secondaryIntent(current.lastHatch))
		-- v842 phone bug: only the selected egg's own saved result opens here. A result from
		-- another egg (the Customization jar) no longer turns the Toy Egg's Hatch into "Open
		-- saved jar"; HatchFlow stores that result quietly, then hatches the egg tapped.
		elseif View.ownPending(self.selected,current)then
			local _,s=View.ownPending(self.selected,current)
			if s=="look"then if self.onOpenLook then self.onOpenLook(false)end
			elseif s=="hue"then if self.onOpenHue then self.onOpenHue(false)end
			elseif s=="toy"then if self.onOpenToy then self.onOpenToy(false)end
			elseif s=="feature"then if self.onOpenFeature then self.onOpenFeature(false)end
			elseif s=="material"then if self.onOpenMaterial then self.onOpenMaterial(false)end end
        elseif (current.nectar or 0) < shopRecipe(self.selected).cost then
			self:askStars(shopRecipe(self.selected))
		else
			-- QA v751 P2: the panel's egg no longer plays its own hatch pop here. The full-screen
			-- stage owns the one hatch the player sees; the panel only waits for the result.
			-- QA v2 R1.8: the pet peeking into the egg preview gets excited (a hop and a cheer).
			Peek.hop()
			if self.selected=="toy"then if self.onOpenToy then self.onOpenToy(true)end elseif self.selected=="feature"then if self.onOpenFeature then self.onOpenFeature(true)end elseif self.selected=="material"then if self.onOpenMaterial then self.onOpenMaterial(true)end elseif self.selected=="hue"then if self.onOpenHue then self.onOpenHue(true)end elseif self.selected=="look"then if self.onOpenLook then self.onOpenLook(true)end else self:send("hatch",self.selected)end
		end
	end

-- Stars store access: short of Stars, the egg's button opens the "need more Stars" card
-- (Get Stars opens the store page below in place; Play a round is the old "earn" close).
-- Without the card route (specs), the old close("earn") still runs.
function View:askStars(recipe)
 local price=if self.selected=="stat"then((self.state.statEgg or {}).price or recipe.cost)else recipe.cost
 if require(script.Parent.StarsShort).ask({price=price,wallet=self.state.nectar,item=recipe.name,from="hatch"},self)then return true end
 if not require(script.Parent.StarsShort).hasRoute()then self:close("earn")end
 return false
end
-- Robux store page (StoreView). It replaces the egg card while open, so the egg
-- shop remains the one presentation, Back and controller-focus owner.
function View:isStoreOpen()
	return self.store ~= nil and self.store:isOpen()
end
function View:attachStore(store)
	self.store = store
	-- Get Stars restyle (2026-11-21): the store draws its own Toy Shell panel at this shop's
	-- geometry; Hatch eggs hides only its panel and keeps the shared dim under it.
	store.geometry = View.shopGeometry
	store.onOpened = function()
		self.card.Visible = false
		if self.shopPanel then self.shopPanel.Visible = false end
		self:syncShopShade()
		self:syncEggClock()
		self:bumpControllerEpoch()
	end
	store.onClosed = function(reason)
		-- Spencer 2026-11-21: "when i click back or x it goes back to hatch eggs screen even if i
		-- wasn't there before". Opened from another screen (storeReturn, set by init's store route),
		-- Back leaves Hatch eggs too and reopens that screen (true: the garden, or the hub through
		-- machineReturn).
		local back = self.storeReturn
		self.storeReturn = nil
		self.card.Visible = self.state.lastHatch ~= nil or not self.shopRoot
		if self.shopPanel then self.shopPanel.Visible = true end
		if back and reason == "back" and self.shade.Visible then
			-- "storeBack": Back already sounded once (the store's own close).
			self:close("storeBack")
			if type(back) == "function" then task.defer(back) end
			return
		end
		self:syncEggClock()
		self:bumpControllerEpoch()
		if self.shade.Visible then
			self:layout()
			if self:ownsInput() and string.match(UserInputService:GetLastInputType().Name, "^Gamepad") then
				GuiService.SelectedObject = if self.getStars.Visible then self.getStars else self:openingFocusTarget()
			end
		end
	end
	if self.shade.Visible then self:layout() end
end
function View:openStore()
	if not self.store or not self.shade.Visible or self.state.lastHatch or self.pending or self:isStoreOpen() or not self:ownsInput() then return false end
	if self.onAccepted then self.onAccepted("confirm") end
	self.store:open(self.state.nectar or 0)
	return true
end
function View:getSaveNotice()
	return if self.noticeManaged then self.managedSaveNotice else SaveNotice.resolve(nil,self.state)
end
function View:setSaveNotice(notice)
	local previous=self:getSaveNotice()
	self.noticeManaged,self.managedSaveNotice=true,notice
	if SaveNotice.key(previous)==SaveNotice.key(notice)then return false end
	self:layout();return true
end
function View:restoreRevealParent()
	if self.revealHost.Parent~=self.card then
		-- Offset size survives reparenting without a cinematic resize/replay.
		local size=self.revealHost.AbsoluteSize
		self.revealHost.Size=UDim2.fromOffset(size.X,size.Y);self.revealHost.Parent=self.card
	end
	self.revealHost.Position,self.revealHost.Size=UDim2.fromOffset(10,10),UDim2.new(1,-20,1,-80)
	self.note.Parent=self.card
end
-- Reveal stage host. `info` comes from HatchCinematic:handoff.
function View:showRevealStage(info)
	self:hideRevealStage()
	if not self.shade.Visible or not info or not info.result then return false end
	local pet = info.pet or Pets.byId[info.result.petId] or Pets.byId.pip
	local name = info.displayName or pet.name or "friend"
	-- Visible before the stage starts, so its first cue sees an owned stage.
	self.stageLayer.Visible = true
	local ok, stage = pcall((self.stageRenderer or RevealStage).show, self.stageLayer, {
		pet = pet, name = info.displayName, appearance = info.appearance,
  scene=info.scene,externalClock=info.externalClock,result=info.result,consumeSkipInput=info.consumeSkipInput,
		tag = RevealStage.tagKind(info.result, info.kind), description = pet.description,
		next = info.result.starterGoal, instant = info.instant, fresh = info.fresh, voice = false, audio = self.audio,
		reduced = function()
			return if type(self.reduceEffects) == "function" then self.reduceEffects() == true else self.reduceEffects == true
		end,
		owns = function() return self:ownsInput() end,
		-- QA v2 R1.5: the first Bear (the starter) is onboarding, so B leaves the reveal for
		-- the garden ("Back") instead of starting another round.
		buttons = { View.secondaryButton(info.result), { id = "meet", text = "Meet " .. name, glyph = "A", primary = true } },
		onButton = function(id) if id == "play" or id == "exit" then self:revealPlay() else self:chooseResult(id) end end,
		onSkip = function() if self.cinematic and self.cinematic.skip then self.cinematic:skip() end end,
		-- The First Hatch: a press while the Bear's egg waits cracks it, never settles the stage.
		tapFirst = function(position) return self.cinematic ~= nil and self.cinematic.crackTap ~= nil and self.cinematic:crackTap(position) end,
	})
	if not ok then
		warn("Reveal stage could not open: " .. tostring(stage))
		self.stageLayer.Visible = false
		return false
	end
	self.reveal = stage
	-- The card stays underneath (its scene, receipts and footer keep working)
	-- but cannot take selection or clicks while the stage covers it.
	self.card.Interactable = false
	self:syncRevealButtons()
	return if info.scene then stage else true
end
function View:hideRevealStage()
	local stage = self.reveal
	self.reveal = nil
	-- QA R4: a stage on screen leaves smoothly in its own gui (RevealStage:dismiss).
	if stage and not (type(stage.dismiss) == "function" and stage:dismiss()) then stage:destroy() end
	if self.stageLayer then self.stageLayer.Visible = false end
	if self.card then self.card.Interactable = true end
end
-- Footer state mirrored onto the stage buttons (labels, Saving…, enabled).
function View:syncRevealButtons()
	local stage = self.reveal
	if not stage or not self.state.lastHatch then return end
	local pet = Pets.byId[self.state.lastHatch.petId]
	local play = if self.pending then "Saving…" elseif not self.ackReady then "Hatching…" elseif self.retryAvailable then "Try again" else "Play again"
	local meet = if self.pending then "Saving…" else "Meet " .. (if pet then pet.name else "friend")
	local playEnabled = self.action.Interactable
	-- Touch exit: with Play again unavailable after the intro, the button becomes Close.
	if View.revealExit(self.ackReady, playEnabled) == "close" then play, playEnabled = "Close", true end
	local exit = if self.pending then "Saving…" else UICopy.get("r1.reveal.exit")
	stage:setButtons({ meet = { text = meet, enabled = self.meetButton.Interactable }, play = { text = play, enabled = playEnabled },
		exit = { text = exit, enabled = playEnabled } })
	if stage.exiting and not self.ackIntent and not self.pending then stage:restore() end
end
-- B / Esc on the stage means "Play again" (1.6). False when no stage is up.
-- When Play again is unavailable (a save is Busy / Pending / refused, or an error is
-- up) B falls through to close(), so the player is never stuck on the stage.
function View:revealBack()
	if not self.reveal or not self.shade.Visible or self:isStoreOpen() then return false end
	if View.revealExit(self.ackReady, self.action.Interactable) == "close" then return false end
	self.reveal:back()
	return true
end
function View:revealPlay()
	if View.revealExit(self.ackReady, self.action.Interactable) == "close" then self:close("close"); return end
	self:chooseResult(View.secondaryIntent(self.state.lastHatch))
end
-- Pure (QA v2 R1.5): what the secondary choice (B / Play again / Back) acknowledges a
-- result with. The starter Bear is onboarding: "exit" leaves the reveal for the garden.
function View.secondaryIntent(result)
	return if type(result) == "table" and result.starter == true then "exit" else "play"
end
-- Pure: the stage's B button for a result.
function View.secondaryButton(result)
	if View.secondaryIntent(result) == "exit" then return { id = "exit", text = UICopy.get("r1.reveal.exit"), glyph = "B" } end
	return { id = "play", text = "Play again", glyph = "B" }
end
-- Pure: the reason View:close gets once a choice is acknowledged. "exit" is neither a
-- meet nor a new round: the player stays in the garden with the pet following.
function View.closeReason(intent)
	if intent == "meet" then return "meet" end
	if intent == "exit" then return "exit" end
	return "afterHatch"
end
-- Reveal backdrop (QA v2 R1.3): on in result mode, a short fade in from the world.
function View:showRevealBackdrop(on)
	local backdrop = self.revealBackdrop
	if not backdrop then return end
	on = on == true and self.shade.Visible
	if backdrop.Visible == on then return end
	backdrop.Visible = on
	if on then
		-- AERO-JUICE-BRIEF 3 (the Alive `aerohatch` switch): the egg beats before the hand-off play on the Sky backdrop
		-- (HatchAero Sky back to backDeep, top to bottom) instead of the black stage, so the card opens onto the same sky.
		local Aero = require(ReplicatedStorage.Shared.HatchAero)
		local aero = Aero.on()
		local sky = Aero.palette("Common")
		local gradient = backdrop:FindFirstChild("AeroSky")
		if aero and not gradient then
			gradient = Kit.node("UIGradient", backdrop, { Name = "AeroSky", Rotation = 90, Color = ColorSequence.new(sky.back, sky.backDeep) })
		end
		if gradient then gradient.Enabled = aero end
		backdrop.BackgroundColor3 = if aero then Color3.new(1, 1, 1) else C.Stage
	end
	if on and not self:eggReduced() then
		backdrop.BackgroundTransparency = 1
		Kit.tween(backdrop, .15, { BackgroundTransparency = 0 })
	else
		backdrop.BackgroundTransparency = 0
	end
	if on then
		-- The card is a frame for the cinematic only; no glass panel or edge over the black.
		self.card.BackgroundTransparency, self.revealHost.BackgroundTransparency = 1, 1
		for _, child in ipairs(self.card:GetChildren()) do
			if child:IsA("UIStroke") then child.Enabled = false end
		end
	end
end
function View:headerKey()
	return table.concat({self.headerTitle or self.heading.Text,tostring(self.state.nectar or 0),self.statusText or "",self.selected,tostring(self.state.lastHatch~=nil)},"|")
end
function View:footerRowHeight(button,width)
	local tight=self.compactShop or self.card.Size.X.Offset<400 or self.shade.AbsoluteSize.Y<200
	return math.max(44,Art.textHeight(button,width,0)+(if tight then 8 else 12))
end
local function nativeHeight(content,size,font,width)
	return math.ceil(TextService:GetTextSize(content,size,font,Vector2.new(math.max(1,width),10000)).Y)+2
end
function View:recipeMetrics(columnWidth,compact,columns)
	columns=columns or (if compact then 2 else 1)
	local choiceW=(columnWidth-8-(columns-1)*8)/columns
	local textX=if compact then 38 else 76
	local textW=math.max(1,choiceW-textX-8)
	local nameH,costH=0,0
	for _,id in ipairs(liveOrder)do
		local option=shopRecipe(id)
		nameH=math.max(nameH,nativeHeight(option.name,if compact then 14 else 16,Art.Font.Body,textW))
		costH=math.max(costH,nativeHeight(string.format(if compact then "%d Stars"else "%d Stars per hatch",option.cost),12,Art.Font.Body,textW))
	end
	return{columns=columns,width=choiceW,textX=textX,textWidth=textW,nameH=nameH,costH=costH,height=math.max(if compact then 44 else 83,nameH+costH+3+8),artH=if compact then 32 else 66}
end
function View:queueSelectedRecipe()
	if self.destroyed or self.bodyFocusFallback then return end
	self.selectionLayoutEpoch=(self.selectionLayoutEpoch or 0)+1
	local token,owner=self.selectionLayoutEpoch,self.shade:GetAttribute("ControllerEpoch")
	task.defer(function()
		game:GetService("RunService").Heartbeat:Wait()
		if not self.destroyed and self.shade.Parent and self.shade.Visible and not self.state.lastHatch and token==self.selectionLayoutEpoch and not self.bodyFocusFallback and self.shade:GetAttribute("ControllerEpoch")==owner then self:ensureSelectedRecipe()end
	end)
end
function View:ensureSelectedRecipe()
	if self.bodyFocusFallback then return end
	local column=self.body:FindFirstChild("EggColumn");local row=column and column:FindFirstChild("Recipe_"..self.selected)
	local focused=GuiService.SelectedObject
	if focused and column and focused.Parent==column and (focused.Name:match("^Recipe_")or focused.Name=="DailyNectar")and focused.Interactable and focused.Selectable then row=focused end
	if not row then return end
	local top,height=row.Position.Y.Offset,View.listWindow(self.body);local current=self.body.CanvasPosition.Y
	local wanted=if row.Size.Y.Offset>height then math.max(0,top-4)elseif top<current then math.max(0,top-4)elseif top+row.Size.Y.Offset>current+height then top+row.Size.Y.Offset-height else current
	self.body.CanvasPosition=Vector2.new(0,math.clamp(wanted,0,math.max(0,self.body.CanvasSize.Y.Offset-height)))
end
function View:layout()
	if self.destroyed or not self.shade.Parent then return end
	if not self.state.lastHatch then return self:layoutShop() end
	if self.layingOutResult then return end
	self.layingOutResult = true
	self:useShopChrome(false)
	local size = self.shade.AbsoluteSize
	local notice = self:getSaveNotice()
	self.compactShop, self.budgetCompact = false, false
	self.card.Size = UDim2.fromOffset(math.clamp(size.X-32,1,560), math.clamp(size.Y-(if size.Y<200 then 16 else 32),1,580))
	self.cinematic.compactLandscape=self.card.Size.X.Offset>=480 and self.card.Size.Y.Offset<400
	self.closeButton.Position, self.closeButton.Size = UDim2.new(1,-56,0,6), UDim2.fromOffset(44,44)
	self.heading.Visible, self.note.Visible = false, false
	self:showRevealBackdrop(true)
	self.getStars.Visible = false
	self.meetButton.Visible = true
	local width = (self.card.Size.X.Offset-36)/2
	local footerH = math.max(44,self:footerRowHeight(self.action,width),self:footerRowHeight(self.meetButton,width))
	self.footerHeight = footerH
	self.action.Size, self.action.Position = UDim2.new(.5,-18,0,footerH), UDim2.new(.5,6,1,-footerH-12)
	self.meetButton.Size, self.meetButton.Position = UDim2.new(.5,-18,0,footerH), UDim2.new(0,12,1,-footerH-12)
	local stageW, normalH = math.max(1,self.card.Size.X.Offset-20), math.max(1,self.card.Size.Y.Offset-80)
	local function minimumHeight(w,h)
		return if self.cinematic.minimumHeightForWidth then self.cinematic:minimumHeightForWidth(w,h) else self.cinematic.minimumHeight or 0
	end
	-- Choose the owner once from the normal candidate, independent of whichever
	-- typography was painted by an earlier direct or scrolling layout.
	local shortStage = minimumHeight(stageW,normalH)>normalH
	if shortStage then stageW = math.max(1,self.card.Size.X.Offset-76) end
	local stageH = normalH
	for _=1,3 do
		local nextHeight = math.max(stageH,minimumHeight(stageW,stageH))
		if nextHeight == stageH then break end
		stageH = nextHeight
	end
	self.resultScrollable = notice ~= nil or shortStage
	-- The stage rectangle is solved independently of save status, preserving its
	-- exact hero and epoch while the same result moves into the scrolling owner.
	self.note.Parent = self.card
	if self.resultScrollable then
		local top = if notice then 48 else 8
		local gap = if size.Y<200 then 4 else 12
		local bodyW = self.card.Size.X.Offset-(if shortStage and not notice then 72 else 24)
		self.body.Visible = true
		self.action.Position, self.meetButton.Position = UDim2.new(.5,6,1,-footerH-gap), UDim2.new(0,12,1,-footerH-gap)
		self.body.Position, self.body.Size = UDim2.fromOffset(12,top), UDim2.fromOffset(bodyW, math.max(1,self.card.Size.Y.Offset-top-footerH-gap-4))
		self.revealHost.Size = UDim2.fromOffset(stageW,stageH)
		self.revealHost.Parent, self.revealHost.Position = self.body, UDim2.fromOffset(0,0)
		for _,child in ipairs(self.body:GetChildren()) do if child~=self.revealHost then child:Destroy() end end
		local total = stageH+4
		if notice then
			self.heading.Visible = true; self.heading.Text = notice.short; Art.type(self.heading,"Body",true)
			self.heading.Position, self.heading.Size = UDim2.fromOffset(12,4), UDim2.new(1,-80,0,44)
			self.note.Parent, self.note.Visible, self.note.Text = self.body, true, notice.detail
			Art.type(self.note,"Body",true)
			local h = Art.textHeight(self.note,self.card.Size.X.Offset-32,24)
			self.note.Position, self.note.Size = UDim2.fromOffset(4,stageH+8), UDim2.fromOffset(self.card.Size.X.Offset-32,h)
			total = stageH+8+h+4
		end
		self.body.CanvasSize = UDim2.fromOffset(0,total)
		self.body.ScrollingEnabled = total>self.body.Size.Y.Offset
		self.body.CanvasPosition = Vector2.new(0,math.clamp(self.body.CanvasPosition.Y,0,math.max(0,total-self.body.Size.Y.Offset)))
	else
		-- Move the live scene before hiding its former scrolling ancestor.
		self:restoreRevealParent()
		self.body.Visible = false
	end
	self.layoutHeaderKey = self:headerKey()
	self.layingOutResult = false
	if not self.refreshingFooterLayout then self.refreshingFooterLayout=true;self:refreshFooter();self.refreshingFooterLayout=nil end
end

function View:refreshShopHeader()
	local notice=self:getSaveNotice()
	self.statusText=if notice then notice.detail elseif self.pending or self.state.status=="Busy"or self.state.status=="Pending"then "Finishing your last action…"else self.errorMessage or self.state.message
	self.headerTitle=if notice then notice.short elseif self.pending or self.state.status=="Busy"or self.state.status=="Pending"then "Saving…"elseif self.errorMessage then "Try again"else "Hatch eggs"
	self.headerShortTitle=if notice then notice.narrow elseif self.statusText then self.headerTitle else "Hatch eggs"
	if self.state.lastHatch then self.heading.Text=self.headerTitle end
	self.note.Text=self.statusText or "Earn Stars. Choose an egg for your pet."
end

function View:revokeIntent()
	self.intentToken += 1
	self.ackIntent = nil
	self.ackRetryScheduledToken = nil
	self.ackRetryNeededToken = nil
end

function View:chooseResult(intent)
 if not self:ownsInput()then return false end
 if self.cinematic:consumeSkipInput()or self.cinematic:skip()then return false end
	local result = self.state.lastHatch
	if (intent ~= "meet" and intent ~= "play" and intent ~= "exit") or not self.shade.Visible or not result
		or not self.ackReady or self.pending or self.ackIntent
		or (self.state.status ~= nil and self.state.status ~= "Ready") then return end
	self.intentToken += 1
	self.ackRetryCount, self.retryAvailable = 0, false
	-- Install this before send: a local transport can synchronously deliver Ready.
	self.ackIntent = table.freeze({ id = result.id, petId = result.petId, intent = intent, starter = result.starter == true,
		sourceRevision = self.state.revision or 0, token = self.intentToken })
	self:send("ack", result.id)
	if self.reveal then self.reveal:exit(intent) end
end

function View:ownsInput()
	if self.destroyed or not self.shade.Parent or not self.shade.Visible or GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox()
		or (self.audio and self.audio.deviceActive == false)
		or (self.ownsPresentation and not self.ownsPresentation()) then return false end
	local ancestor = self.shade
	while ancestor do
		if ancestor:IsA("GuiObject") and (not ancestor.Visible or not ancestor.Interactable)
			or ancestor:IsA("ScreenGui") and not ancestor.Enabled then return false end
		ancestor = ancestor.Parent
	end
	return self.shade.Parent ~= nil
end

function View:selectResultAction()
	if not self:ownsInput() or not string.match(UserInputService:GetLastInputType().Name, "^Gamepad") then return end
	local selected = GuiService.SelectedObject
	if selected == self.closeButton then return end
	if self.meetButton.Interactable then GuiService.SelectedObject = if self.reveal then self.reveal:primaryButton() else self.meetButton end
end

function View:send(command, value)
	if self.pending then return end
	self.pending = true
	self.errorMessage = nil
	self:refreshFooter()
	if self.onAccepted then self.onAccepted("confirm")end
	self.sendCommand(command, value, self.state.revision)
end

function View:isOpen()
	return not self.destroyed and self.shade.Parent~=nil and self.shade.Visible
end

function View:refreshFooter()
	local state = self.state
	local ready = state.status == nil or state.status == "Ready"
	local textValue, canAct
	local shortTap=false -- Stars store access: a short egg still takes a press (the card)
	if state.lastHatch then
		local secondary = if state.lastHatch.starter then UICopy.get("r1.reveal.exit") else "Play again"
		textValue = if self.ackReady then (if self.retryAvailable then "Try again" else secondary) else "Hatching…"
		canAct = self.ackReady
		local pet = Pets.byId[state.lastHatch.petId]
		self.meetButton.Text = if self.pending then "Saving…" elseif self.shade.AbsoluteSize.Y<200 or self.card.Size.X.Offset<400 then "Meet" else "Meet " .. (if pet then pet.name else "friend")
	else
		local planned = View.hatchAction(self.selected, state, self.statPet and self.statPet(), self.gift ~= nil)
		if self:giftSelected() then planned = {text=UICopy.get("onbGift.shop.hatch"), enabled=self.giftLatch==nil}
		elseif RackShop.isTile(self.selected,state) and self.rackLatch then planned = {text="Saving…", enabled=false}
		elseif self.selected==RackShop.NamesTile and self.nameLatch then planned = {text="Saving…", enabled=false} end
		textValue, canAct = planned.text, planned.enabled
		shortTap = type(planned.need)=="string" and planned.need~=""
	end
	Art.type(self.action,"Action",self.compactShop or self.card.Size.X.Offset<400)
	Art.type(self.meetButton,"Action",self.card.Size.X.Offset<400)
	self.action.Text = if self.pending then "Saving…" else textValue
	if state.lastHatch and (self.shade.AbsoluteSize.Y<200 or self.card.Size.X.Offset<400) then
		local width=(self.card.Size.X.Offset-36)/2
		-- Names and hatch progress already have their own hero; tight footer verbs stay one line.
		if self:footerRowHeight(self.action,width)>44 then
			self.action.Text=if self.pending then "Saving" elseif not self.ackReady then "Wait…" elseif self.retryAvailable then "Retry" else "Play"
		end
		if self:footerRowHeight(self.meetButton,width)>44 then self.meetButton.Text=if self.pending then "Saving" else "Meet" end
	end
	local canPress = ready and not self.pending and canAct == true
	self.action.TextTransparency=0
	Art.control(self.action,not state.lastHatch,canPress)
	-- After Art.control (it writes Interactable): a short egg keeps the dim paint but takes a press.
	self.actionShort = not canPress and ready and not self.pending and shortTap
	self.action.Interactable = canPress or self.actionShort;self.action.Active=self.action.Interactable
	self.meetButton.Interactable = state.lastHatch ~= nil and canPress
	self.meetButton.TextTransparency=0
	Art.control(self.meetButton,true,self.meetButton.Interactable)
	self:refreshShopHeader()
	if state.lastHatch then
		local width=(self.card.Size.X.Offset-36)/2
		local needed=math.max(self:footerRowHeight(self.action,width),self:footerRowHeight(self.meetButton,width))
		if self.footerHeight and (self.footerHeight~=needed or self.layoutHeaderKey~=self:headerKey()) then self:layout() end
	elseif self.shopPane and not self.renderingBody then
		self:paintEggPane()
	end
	self:syncRevealButtons()
end

local function liveShopTarget(node,shade)
	local playerGui=game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui")
	if not node or not node.Parent or not node:IsA("GuiObject")or not node.Selectable or not node.Interactable or not node:IsDescendantOf(shade)or not playerGui or not node:IsDescendantOf(playerGui)then return false end
	local ancestor=node
	while ancestor do
		if ancestor:IsA("GuiObject")and (not ancestor.Visible or not ancestor.Interactable) then return false end
		if ancestor:IsA("ScreenGui")and not ancestor.Enabled then return false end
		ancestor=ancestor.Parent
	end
	return true
end
function View:restoreBodyFocus(previous,action,epoch)
	if not action or not self.shade.Parent or not self.shade.Visible or self.state.lastHatch or self.shade:GetAttribute("ControllerEpoch")~=epoch
		or GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox()then return end
	local current=GuiService.SelectedObject
	local column=self.body:FindFirstChild("EggColumn")
	local target=column and column:FindFirstChild(action)
	-- Disabling the current gift may make Roblox choose its scrolling parent.
	-- Only this same-shop automatic fallback can be replaced by neutral X.
	local disabledDaily=action=="DailyNectar" and not liveShopTarget(target,self.shade)
	if current and current~=previous and current.Parent and not(current==self.body and disabledDaily)then return end
	if not liveShopTarget(target,self.shade)then
		target=self.shopBackButton or self.closeButton;self.bodyFocusFallback=true;self.selectionLayoutEpoch=(self.selectionLayoutEpoch or 0)+1
	end
	if liveShopTarget(target,self.shade)then GuiService.SelectedObject=target;if target.Parent==column then self:queueSelectedRecipe()end end
end
-- ── Hatch eggs list + preview pane (UI-SPEC-REDESIGN-MENUS-2026-11-12 section 3) ──
-- Pure: one line and a two-line description per egg.
-- The lines live in Shared.UICopy (hatch.egg.<id>), already frozen.
View.EggCopy=UICopy.section("hatch.egg")
-- Pure: the eggs on the list, in order. The Feature Egg joins only with Features on, the
-- Material Egg only while it is sold (flags.MaterialEgg, default MaterialCatalog.EnablePurchases).
function View.liveOrder(flags)
 flags=flags or FeatureFlags
 local material=flags.MaterialEgg;if material==nil then material=MaterialCatalog.EnablePurchases end
 local order={"toy","look"}
 if material then table.insert(order,2,"material")end
 if flags.Features then table.insert(order,2,"feature")end
 if flags.StatEgg==true then table.insert(order,"stat")end
 return order
end
-- Pure: the cheapest egg on the live list (its Stars), for "You're all set!"'s "Hatch one!" (the onboarding fun pass).
function View.cheapestCost()
 local best=nil
 for _,id in ipairs(View.openEggs(liveOrder))do
  local cost=shopRecipe(id).cost
  if type(cost)=="number"and(best==nil or cost<best)then best=cost end
 end
 return best
end
-- Pure: the odds block for one egg. Values always come from OddsText.list, so the
-- shares of one egg add up to 100% and equal shares read the same (1/6 each: "1 in 6").
-- Returns {rows = {{id, name, value}}, per = "1 toy per egg", empty = text or nil}.
-- Restricted players (snapshot `restricted`, F1 policy) never roll: the block is one
-- "Next: <item>" row (or "All collected") from `nextFixed`, and `restricted` is true.
function View.oddsRows(id,state,petId)
 state=state or {}
 if id=="stat"then return StatOdds.rows(state,petId)end
 -- beta 57: the Names Egg's own block (its restricted players see the next piece: never the generic Next line)
 if id==RackShop.NamesTile then return RackShop.namesOdds(state)end
 if id=="material"and(state.materialPoolVersion or MaterialCatalog.PoolVersion)==4 then return require(script.Parent.MaterialDisclosure).rows(state)end
 if id=="look"then
  local odds=View.lookOdds(state)
  -- the daily rack: the Paint Egg's rows open the same sheet (today's pots on the pet)
  if RackShop.on(state)and not odds.restricted then odds.tappable=true end
  return odds
 end
 if RackShop.isTile(id,state)then
  local odds=RackShop.rows(RackShop.eggView(state,id),id)
  odds.tappable=id~="pal";odds.calm=true
  return odds
 end
 if NextItem.restricted(state)then
  local notReady=id=="material"and not state.materialAvailable and NextItem.itemId("material",state)~=nil
  return{rows={{id="next",name=NextItem.line(id,state),value=""}},per=(View.EggCopy[id]or {}).per or "",
   empty=if notReady then "Material Eggs are not ready yet."else nil,restricted=true}
 end
 local rows,chances={},{};local empty=nil
 local function add(rowId,name,probability)table.insert(rows,{id=rowId,name=name});table.insert(chances,probability)end
 if id=="toy"then
  for _,r in ipairs(ToyCatalog.odds(state.toyUnlocks))do add(r.id,ToyCatalog.ById[r.id].name,r.probability)end
  if #rows==0 then empty="All toys owned"end
 elseif id=="material"then
  for _,r in ipairs(MaterialCatalog.odds(state.materialUnlocks,state.materialPoolVersion))do add(r.id,MaterialCatalog.ById[r.id].name,r.probability)end
  if #rows==0 then empty="All materials owned"elseif not state.materialAvailable then empty="Material Eggs are not ready yet."end
 elseif id=="hue"then
  for _,itemId in ipairs(HueCatalog.RollOrder)do local item=HueCatalog.Items[itemId];add(itemId,item.name,item.weight)end
 elseif id=="feature"then
  for _,r in ipairs(FeatureCatalog.odds())do add(r.id,FeatureCatalog.ById[r.id].name,r.probability)end
 end
 local texts,rounded=OddsText.list(chances)
 for index,text in ipairs(texts)do rows[index].value=text end
 -- Paid random items: a rounded table says so under the odds (an info row, like the pity line).
 if rounded and #rows>0 then table.insert(rows,{id="rounded",name=UICopy.get("hatch.odds.rounded"),value="",info=true})end
 return{rows=rows,per=(View.EggCopy[id]or {}).per or "",empty=empty,rounded=rounded==true}
end
-- Pure: the Customization Egg's odds (plan §5.2). Values come straight from the integer
-- table (LookEggCatalog.odds), never OddsText.list, so the label is the real odds. One Charm
-- row carries the charm total and names the missing shapes. `note` is the pity line.
-- Restricted: the named next item and the charm countdown.
local function lookName(itemId)
 local kind=LookEgg.kind(itemId)
 if kind=="hue"then return if require(script.Parent.DressUp).on()then UICopy.get("paint.pot."..itemId)else HueCatalog.ById[itemId].name end
 if kind=="finish"then return UICopy.get("hatch.look.jar."..itemId)end
 if kind=="charm"then return require(game:GetService("ReplicatedStorage").Shared.PetCharmCatalog).ById[LookEgg.shape(itemId)].name.." charm"end
 return tostring(itemId)
end
View.lookName=lookName
function View.lookOdds(state)
 state=state or {}
 local Charms=require(game:GetService("ReplicatedStorage").Shared.PetCharmCatalog)
 local missing=LookEgg.missing(state.charmUnlocks)
 local misses=if LookEgg.validMisses(state.lookCharmMisses)then state.lookCharmMisses else 0
 local per=(View.EggCopy.look or {}).per or ""
 local empty=if state.lookAvailable==false then UICopy.get("hatch.look.notReady")else nil
 if NextItem.restricted(state)then
  local fixed=LookEgg.fixedNext(missing,misses,state.hueInventory,state.finishInventory)
  local rows={{id="next",name=UICopy.get("hatch.next.line",{item=lookName(fixed)}),value=""}}
  if #missing>0 then table.insert(rows,{id="charmCountdown",name=UICopy.get("hatch.look.restrictedCharm",{count=math.max(1,LookEgg.RestrictedCharmEvery-misses)}),value=""})end
  return{rows=rows,per=per,empty=empty,restricted=true,note=UICopy.get("hatch.look.promise.fixed")}
 end
 local rows,charmTotal,shapes={},0,{}
 -- The daily rack's Paint switches (RackShop.lookTable, ARCH-REVIEW-ROTATION 7): `lookDay` (look_daily) shows that
 -- day's splash table, `lookNoPity` (look_nopity) never a guaranteed charm and no "charm in N". Off: today's egg.
 local t=RackShop.lookTable(state)
 -- The pity egg (LISTING.md section 7): this egg is always a charm, so the jars read 0% and the
 -- charm row 100%, split evenly over the missing shapes (100% / missing each).
 local due=t.due
 for _,row in ipairs(t.rows)do
  if LookEgg.kind(row.id)=="charm"then charmTotal+=row.percent;table.insert(shapes,Charms.ById[LookEgg.shape(row.id)].name)
  else table.insert(rows,{id=row.id,name=lookName(row.id),value=if due then "0%"else row.percent.."%"})end
 end
 local each=if due then(OddsText.equalShare(math.max(1,#missing)))else t.charm.."%"
 if #missing>0 then
  table.insert(rows,{id="charm",name=UICopy.get("hatch.look.charmName"),value=if due then "100%"else charmTotal.."%",
   label=UICopy.get("hatch.look.charmRow",{each=each,shapes=table.concat(shapes,", ")})})
 end
 local left=t.left
 local note,short
 if t.noPity and #missing>0 then note,short=UICopy.get("rack.look.noPity"),UICopy.get("rack.look.noPityShort")
 else
  note=if not left then UICopy.get("hatch.look.allCharms")elseif left<=1 then UICopy.get("hatch.look.pityOne")else UICopy.get("hatch.look.pity",{count=left})
  short=if not left then UICopy.get("hatch.look.allCharmsShort")elseif left<=1 then UICopy.get("hatch.look.pityOne")else UICopy.get("hatch.look.pityShort",{count=left})
 end
 -- The pity line is a row of its own (disclosed beside the odds); the missing shapes are named
 -- under the egg's description (`shapes`).
 table.insert(rows,{id="pity",name=short,label=note,value="",info=true})
 local shapesLine=if #shapes>0 then UICopy.get("hatch.look.missing",{each=each,shapes=table.concat(shapes,", ")})else nil
 return{rows=rows,per=per,empty=empty,note=note,shapes=shapesLine}
end
-- Pure: the primary button for the selected egg. With too few Stars it is disabled
-- and `need` says how many more ("N more Stars needed").
-- Pure (v842): the saved result that belongs to egg `id` (the Customization and Hue eggs share
-- the Hue result), or nil. Another egg's result never takes this egg's button.
-- A result whose egg is not on the list (the Feature Egg behind its flag, the Material Egg
-- while it is not sold) has no button of its own, so it still opens from any egg.
local ownField={hue="pendingHueResult",look="pendingHueResult",toy="pendingToyResult",feature="pendingFeatureResult",material="pendingMaterialResult"}
local fieldKind={pendingHueResult="look",pendingToyResult="toy",pendingFeatureResult="feature",pendingMaterialResult="material"}
-- Pure: the gift's own odds (GiftEggs.odds): each colour 1 in 4 for the Paint gift, each toy left for the Toy gift; the
-- Snack gift is the Stat Egg's own pool (its normal rows).
function View.giftOdds(kind,state)
 if kind=="snack"then return View.oddsRows("stat",state,nil)end
 -- The Outfit gift (daily rack): not random and says so: "Your gift", its hat at 100%; a tap shows today's picks.
 if kind=="outfit"then
  local item=View.outfitGift(state)
  local view=RackShop.view(state)
  local petId=view and view.pet or "pip"
  local rows={}
  if item then table.insert(rows,{id=item,name=RackShop.name(petId,item),value="100%",tap=true,pill=UICopy.get("rack.yourGift"),
   color=RackShop.color(petId,{id=item,rarity="common"})})end
  return {rows=rows,per=UICopy.get("rack.gift.per"),label=UICopy.get("rack.yourGift"),restricted=false,tappable=true,calm=true,
   empty=if #rows==0 then UICopy.get("onbGift.card.free")else nil}
 end
 local Gifts=require(ReplicatedStorage.Shared.GiftEggs)
 local rows={}
 for _,r in ipairs(Gifts.odds(kind,state))do
  local name=r.id
  if kind=="paint"then local hue=HueCatalog.ById[r.id];name=hue and hue.name or r.id
  else local toy=ToyCatalog.ById[r.id];name=toy and toy.name or r.id end
  table.insert(rows,{id=r.id,name=name,value=OddsText.precise(r.percent)})
 end
 local per=UICopy.get(if kind=="paint"then "onbGift.card.potOdds"else "onbGift.card.toyOdds",{count=#rows})
 return {rows=rows,per=per,restricted=false,empty=if #rows==0 then UICopy.get("onbGift.card.free")else nil}
end
function View.ownPending(id,state)
 if not state then return nil end
 local field=ownField[id]
 if field and state[field]then return state[field],if id=="hue"then "hue"else fieldKind[field]end
 for f,kind in pairs(fieldKind)do
  if state[f]and not table.find(liveOrder,kind)and not(kind=="look"and table.find(liveOrder,"hue"))then return state[f],kind end
 end
 return nil
end
-- gift: a gift chain egg is waiting (the weekly Daily egg's free Paint Egg waits behind it; RackShop.action).
function View.hatchAction(id,state,petId,gift)
 state=state or {}
 if id=="stat"then return StatOdds.action(state,petId)end
 if id==RackShop.NamesTile then
  local a=RackShop.namesAction(state)
  if a.short then return{text=a.text,enabled=false,need=require(script.Parent.ShopPriceState).need(a.price,state.nectar)}end
  return{text=a.text,enabled=a.enabled,need=nil}
 end
 if RackShop.isTile(id,state)and not(id=="toy"and state.pendingToyResult)then
  local a=RackShop.action(state,id,gift)
  if a.short then return{text=a.text,enabled=false,need=require(script.Parent.ShopPriceState).need(RackShop.price(state,id)or 0,state.nectar)}end
  return{text=a.text,enabled=a.enabled,need=nil,note=a.note,free=a.free,promise=a.promise}
 end
 local own,ownKind=View.ownPending(id,state)
 if own and(ownKind=="look"or ownKind=="hue")then
  local kind=LookEgg.kind(own.itemId)
  return{text=if kind=="charm"then UICopy.get("hatch.look.openSaved.charm")elseif kind=="finish"then UICopy.get("hatch.look.openSaved.finish")else "Open saved jar",enabled=true}
 end
 if own and ownKind=="toy"then return{text="Open saved toy",enabled=true}end
 if own and ownKind=="feature"then return{text="Open saved feature",enabled=true}end
 if own and ownKind=="material"then return{text="Open saved material",enabled=true}end
 if id=="toy"and #ToyCatalog.remaining(state.toyUnlocks)==0 then return{text="All toys owned",enabled=false}end
 if id=="feature"and FeatureCatalog.full(state.featureStock or {})then return{text="All stacks full",enabled=false}end
 -- The server always publishes lookAvailable; only an explicit false shows Not ready.
 if id=="look"and state.lookAvailable==false then return{text=UICopy.get("hatch.look.notReady"),enabled=false}end
 if id=="material"then
  if #MaterialCatalog.remaining(state.materialUnlocks,state.materialPoolVersion)==0 then return{text="All materials owned",enabled=false}end
  if not state.materialAvailable or not require(script.Parent.MaterialDisclosure).ready(state)then return{text="Materials not ready",enabled=false}end
 end
 local recipe=shopRecipe(id)
 local missing=math.max(0,recipe.cost-(state.nectar or 0))
 local text="★ Hatch "..recipe.cost
 if missing>0 then return{text=text,enabled=false,need=require(script.Parent.ShopPriceState).need(recipe.cost,state.nectar)}end
 return{text=text,enabled=true}
end
-- Pure: the "something inside" beat, t seconds into a 0.35 s beat. A 6 to 9 degree
-- tilt (amp, side = +1 or -1), a quick counter-tilt, a 4% squash and a short hop.
-- Returns rotation (degrees), squash (Y scale; X takes the inverse share) and hop (px up).
View.BeatLength=.35
function View.eggBeat(t,amp,side)
 amp=amp or 7.5;side=side or 1
 if t<=0 or t>=View.BeatLength then return 0,1,0 end
 local u=t/View.BeatLength
 local rotation=side*amp*math.sin(u*math.pi*2)*(1-u*.6)
 local squash=1-.04*math.max(0,math.sin(u*math.pi*3))*(if u<.34 then 1 else 0)
 local hop=if u>.3 then 6*math.sin((u-.3)/.7*math.pi)else 0
 return rotation,squash,hop
end
-- Pure: the wait before the next beat, 2.4 to 3.6 s (r in [0, 1)).
function View.nextBeatGap(r)return 2.4+1.2*math.clamp(r or .5,0,1)end
-- Pure: what B / the stage's Play again does on a hatch result. "play" acknowledges,
-- "wait" settles the intro, "close" leaves the shop (play is unavailable: a save is
-- Busy / Pending / refused, or an error is up), so nobody is stuck on the stage.
function View.revealExit(ackReady,playEnabled)
 if not ackReady then return "wait"end
 if playEnabled then return "play"end
 return "close"
end
-- Pure: a scrolling window's height in its own offset units (AbsoluteSize carries every
-- ancestor UIScale; CanvasSize and CanvasPosition do not).
function View.listWindow(body)
 local size=body.Size
 if size.Y.Scale==0 and size.Y.Offset>0 then return size.Y.Offset end
 return body.AbsoluteSize.Y
end
-- Pure: the odds rows' grid. Two columns past three rows; on a phone only when each has room for a name, its rarity and
-- its odds (a 600 or 667 px wide one cut every name to nothing): else one column that scrolls, never squeezed.
-- -> columns, rows a column, the pitch, whether it scrolls
View.NarrowPane=420
View.OddsColumn=150
function View.oddsGrid(count,width,room,phone)
 local pitch=if phone then 18 else 28
 local cols=if count>3 and not(phone and(width-8)/2<View.OddsColumn)then 2 else 1
 local perCol=math.max(1,math.ceil(count/cols))
 if phone then return cols,perCol,pitch,perCol*pitch>room end
 return cols,perCol,math.min(pitch,math.floor(room/perCol)),false
end
-- The small phone's one line of news under the egg's name: its height, 16 a line, as many as it wraps to (the odds under
-- it scroll), so it never loses its end.
function View.tightLine(text,width)
 if text==""then return 0 end
 local one=Kit.measure(text,"Body",12).Y
 return 16*math.clamp(math.floor(Kit.measure(text,"Body",12,width-4).Y/math.max(1,one)+.5),1,4)
end
-- Pure: shop chrome geometry (panel units on desktop, pixels on a phone sheet).
function View.shopGeometry(W,H,phone)
 if phone then
  return{phone=true,W=W,H=H,list={x=20,y=64,w=226,h=H-84},rowH=56,rowGap=8,pane={x=252,y=64,w=W-20-252,h=H-84},pad=12,actionH=44}
 end
 return{phone=false,W=848,H=608,list={x=24,y=84,w=334,h=452},rowH=72,rowGap=12,pane={x=368,y=84,w=456,h=452},pad=16,actionH=56}
end

function View:buildShopChrome(view)
 if self.egg3D then self.egg3D:destroy();self.egg3D=nil end
 if self.eggWell then Peek.hide(self.eggWell)end
 if self.shopRoot then
  if self.body.Parent~=self.card then self.body.Parent=self.card end
  self.shopRoot:Destroy()
 end
 local phone=view~=nil
 local g=View.shopGeometry(if phone then view.W else 848,if phone then view.H else 608,phone)
 self.shopGeom=g;self.shopKey=if phone then string.format("%dx%d",view.W,view.H)else "regular"
 local root=Kit.frame(self.shade,"HatchEggs",nil,UDim2.new(),UDim2.fromScale(1,1));root.ZIndex=self.shade.ZIndex+1;root.Visible=false
 self.shopRoot=root
 -- QA v2: the shared full-screen shade (Kit.modalShade + the shade stack), on every
 -- device. The old local dim stopped under the top bar and was clear on phones.
 local dim=Kit.modalShade(root,"Shade",root.ZIndex+1)
 self.shopDim=dim
 local panel=Kit.frame(root,"Panel","panel",UDim2.fromScale(.5,.5),UDim2.fromOffset(g.W,g.H),30);panel.Active=true
 panel.ZIndex=dim.ZIndex+1
 Kit.halftone(panel,"hatch",phone)
 self.shopPanel=panel;self.shopScale=Kit.node("UIScale",panel,{Scale=1})
 local body=panel
 if phone then
  panel.BackgroundTransparency=1
  local sheet=Kit.sheet(panel,g.W,g.H)
  body=Kit.frame(panel,"Body",nil,UDim2.new(),UDim2.fromScale(1,1));body.ZIndex=sheet.ZIndex+3
 else
  panel.AnchorPoint=Vector2.new(.5,.5);panel.ClipsDescendants=true;Kit.stroke(panel)
  local gradient=Kit.frame(panel,"Gradient",nil,UDim2.new(),UDim2.fromScale(1,1));gradient.BackgroundTransparency=0;gradient.BackgroundColor3=Color3.new(1,1,1)
  Kit.node("UIGradient",gradient,{Rotation=90,Color=ColorSequence.new(Color3.new(1,1,1),Color3.new(0,0,0)),Transparency=NumberSequence.new(.97,.88)})
 end
 self.shopBody=body
 self.shopHeader=Kit.header(body,{title="Hatch eggs",eyebrow="Garden",tint="hatch",compact=phone,width=g.W,left=24,onBack=function()self:close("close")end})
 self.shopBackButton=self.shopHeader.back.root;self.shopBackButton.Selectable=true
 -- QA v685 R10: today's stamp at a glance (the card itself stays in Quests); opens Quests.
 self.stampChip=require(script.Parent.StampChip).new(self.shopHeader,{compact=phone,onOpen=function()if self.onQuests then self.onQuests()end end})
 -- Pane: egg well, name + price chip, description, odds, need line, primary button.
 -- QA v685 U3: the stitched seam read as a broken border on the phone pane.
 local pane=Kit.card(body,"EggPane",nil,{pad=g.pad,seam=not phone});pane.Position=UDim2.fromOffset(g.pane.x,g.pane.y);pane.Size=UDim2.fromOffset(g.pane.w,g.pane.h)
 self.shopPane=pane
 local p=g.pad
 local wellR=if phone then {x=p,y=p,w=if g.pane.w<View.NarrowPane then 104 else 150,h=g.pane.h-p*2}else {x=p,y=p,w=g.pane.w-p*2,h=152}
 local _,well=Kit.previewWell(pane,"EggWell",UDim2.fromOffset(wellR.x,wellR.y),UDim2.fromOffset(wellR.w,wellR.h),12)
 Kit.dotGrid(well) -- T7 LCD dot grid under the egg (nothing until the asset id lands)
 self.eggWell=well
 -- T4: the pet peeks up into the egg preview from the well's bottom edge, right of the egg (desktop only).
 self.peekRect={x=wellR.w-140,y=0,w=128,h=wellR.h}
 local eggH=math.min(wellR.h-36,if phone then 120 else 112);local eggW=math.floor(eggH*.78)
 local floorY=if phone then wellR.h*.5+eggH*.5+8 else wellR.h-22
 -- Beta (17) U4: centred on the well itself (the RoundedContent clip is 4 px narrower than wellR).
 local shadow=Kit.frame(well,"EggShadow",nil,UDim2.new(.5,0,0,floorY),UDim2.fromOffset(eggW*1.1,10),999)
 shadow.AnchorPoint=Vector2.new(.5,.5);shadow.BackgroundTransparency=.55;shadow.BackgroundColor3=Color3.new(0,0,0)
 local turntable=Kit.frame(well,"Turntable",nil,UDim2.new(.5,0,0,floorY+2),UDim2.fromOffset(eggW*1.9,14),999)
 turntable.AnchorPoint=Vector2.new(.5,.5);turntable.BackgroundTransparency=1
 -- No outlined turntable ring: it read as a stray green pill under the egg (Studio 2026-11-13).
 local holder=Kit.frame(well,"EggPreview",nil,UDim2.new(.5,0,0,floorY),UDim2.fromOffset(eggW,eggH))
 holder.AnchorPoint=Vector2.new(.5,1)
 self.eggHolder,self.eggShadow,self.eggSize,self.eggFloor=holder,shadow,Vector2.new(eggW,eggH),floorY
 self.eggArtId=nil
 -- 3D egg (Shared.EggModels): the 2D shell above stays until the meshes load, and is the fallback.
 self.previewRetry=Kit.button(well,"RetryPreview",{variant="secondary",text=UICopy.get("qa.retryPreview"),size=Vector2.new(math.min(140,wellR.w-12),44),textSize=12,selectable=true})
 self.previewRetry.AnchorPoint=Vector2.new(.5,1);self.previewRetry.Position=UDim2.new(.5,0,1,-6);self.previewRetry.ZIndex=well.ZIndex+20;self.previewRetry.Visible=false
 self.previewRetry.Activated:Connect(function()if self.egg3D then self.egg3D:retry()end end)
 self.egg3D=EggPreview.new(well,{audio=self.audio,reduced=function()return self:eggReduced()end,onLoaded=function()self:sync3D()end})
 local tx=if phone then wellR.x+wellR.w+12 else p
 local tw=g.pane.w-tx-p
 local y=if phone then p else wellR.y+wellR.h+12
 self.eggName=Kit.text(pane,"Title","","text",{Name="EggName",Position=UDim2.fromOffset(tx,y),Size=UDim2.fromOffset(tw-80,if phone then 24 else 30),TextSize=if phone then 18 else 24,TextTruncate=Enum.TextTruncate.AtEnd})
 self.eggPrice=Kit.chip(pane,"★ 0","sticker",if phone then 22 else 26);self.eggPrice.root.AnchorPoint=Vector2.new(1,.5)
 self.eggPrice.root.Position=UDim2.fromOffset(tx+tw,y+(if phone then 12 else 15))
 y+=if phone then 26 else 32
 self.descY,self.tightPane=y,phone and g.pane.w<View.NarrowPane
 self.eggDescription=Kit.text(pane,"Body","","soft",{Name="EggDescription",Position=UDim2.fromOffset(tx,y),Size=UDim2.fromOffset(tw,if phone then 32 else 40),TextSize=if phone then 12 else 15,TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top})
 y+=if phone then 34 else 46
 self.oddsLabel=Kit.text(pane,"Label","Odds","dim",{Name="OddsLabel",Position=UDim2.fromOffset(tx,y),Size=UDim2.fromOffset(tw/2,16),TextSize=12})
 self.oddsPer=Kit.text(pane,"Label","","dim",{Name="OddsPer",Position=UDim2.fromOffset(tx+tw/2,y),Size=UDim2.fromOffset(tw/2,16),TextSize=12,TextXAlignment=Enum.TextXAlignment.Right})
 y+=if phone then 16 else 20
 self.oddsTop,self.oddsX,self.oddsW=y,tx,tw
 -- On a phone the rows may be taller than the room (a small one lists them in one column): they scroll.
 if phone then
  self.oddsHolder=Kit.node("ScrollingFrame",pane,{Name="Odds",Position=UDim2.fromOffset(tx,y),Size=UDim2.fromOffset(tw,10),BackgroundTransparency=1,
   BorderSizePixel=0,ScrollBarThickness=4,ScrollingDirection=Enum.ScrollingDirection.Y,CanvasSize=UDim2.new(),Selectable=false,ZIndex=pane.ZIndex+1})
  Art.bind(self.oddsHolder,{ScrollBarImageColor3="accent"})
 else self.oddsHolder=Kit.frame(pane,"Odds",nil,UDim2.fromOffset(tx,y),UDim2.fromOffset(tw,10))end
 self.oddsFor=nil
 self.needLine=Kit.text(pane,"Small","","dangerText",{Name="NeedLine",Size=UDim2.fromOffset(tw,18),TextSize=if phone then 12 else 14})
 local button,state=Kit.button(pane,"HatchButton",{variant="primary",text="Hatch",glyph="A",size=Vector2.new(tw,g.actionH),textSize=if phone then 16 else nil,selectable=true})
 button.Position=UDim2.fromOffset(tx,g.pane.h-p-g.actionH);self.hatchButton=button
 button.Activated:Connect(function()self:actPrimary()end)
 self.buttonY=g.pane.h-p-g.actionH
 self.hintRow,self.legendLine,self.hintKind=nil,nil,nil
 if not phone then
  self.hintRow=Kit.frame(body,"Hints",nil,UDim2.fromOffset(24,566),UDim2.fromOffset(560,24))
  -- QA v2 (R2.5 slice): one line, once a session, says what Browse / Hatch / Back do in
  -- the words of the last input; it sits in the gap between the pane and the hint row.
  self.legendLine=Kit.text(body,"Small","","soft",{Name="HintLegend",Position=UDim2.fromOffset(24,540),Size=UDim2.fromOffset(800,20),TextSize=13,Visible=false,TextTruncate=Enum.TextTruncate.AtEnd})
  Kit.text(body,"Small",UICopy.get("hatch.promise"),"dim",{Name="Promise",Position=UDim2.fromOffset(424,566),Size=UDim2.fromOffset(400,24),TextXAlignment=Enum.TextXAlignment.Right})
  self:paintHints()
 end
end
-- ── Footer hints (QA v2, R2.5 Hatch eggs slice) ─────────────────────────────
-- Chips and the legend come from R2's HintGlyphs (one map for every menu footer):
-- gamepad + / A / B, keyboard WASD / ENTER / BKSP, touch none (the legend line only).
-- Every chip is live: WASD/arrows (init) or the D-pad (native selection) browse, Enter /
-- A hatch the picked egg, Backspace / B leave (EggDropPickerBack).
-- Pure: "Keyboard" | "Gamepad" | "Touch" for an input type (default: the last input).
function View.inputKind(inputType)
 return HintGlyphs.kindOf(inputType or UserInputService:GetLastInputType())
end
-- Pure: the hint chips for an input, {glyph, label, action}.
function View.hintPairs(kind)
 return HintGlyphs.rows({{"browse",UICopy.get("input.action.browse")},{"confirm",UICopy.get("r1.hatchHints.hatch")},
  {"back",UICopy.get("input.action.back")}},kind)
end
-- Pure: the one-time legend line for an input.
function View.legendText(kind)
 return UICopy.get(HintGlyphs.legendKey(kind))
end
View.LegendSeconds=8
local legendShown=false -- once a session
function View.resetLegend()legendShown=false end
function View:paintHints()
 local row=self.hintRow;if not row then return end
 local kind=View.inputKind();self.hintKind=kind
 for _,child in ipairs(row:GetChildren())do if child:IsA("GuiObject")then child:Destroy()end end
 local x=0
 local list=View.hintPairs(kind)
 for _,pair in ipairs(list)do
  local chip=Kit.glyph(row,pair[1],false,22,true);chip.Position=UDim2.fromOffset(x,1)
  x+=chip.Size.X.Offset+6
  Kit.text(row,"Small",pair[2],"soft",{Name="Hint_"..pair[2],Position=UDim2.fromOffset(x,0),Size=UDim2.fromOffset(120,24),AutomaticSize=Enum.AutomaticSize.X})
  x+=math.ceil(Kit.measure(pair[2],"Small",14).X)+18
 end
 row:SetAttribute("HintInput",kind)
 if self.legendLine and self.legendLine.Visible then self.legendLine.Text=View.legendText(kind)end
end
-- The legend shows on the first Hatch eggs open of the session, then fades.
function View:showLegendOnce()
 local line=self.legendLine
 if legendShown or not line or not self.shade.Visible or self.state.lastHatch or self:isStoreOpen() then return end
 legendShown=true
 line.Text=View.legendText(View.inputKind());line.Visible=true;line.TextTransparency=0
 local token={};self.legendToken=token
 task.delay(View.LegendSeconds,function()
  if self.legendToken~=token or not line.Parent then return end
  if self:eggReduced()then line.Visible=false;return end
  Kit.tween(line,.4,{TextTransparency=1})
  task.delay(.45,function()if self.legendToken==token and line.Parent then line.Visible=false end end)
 end)
end
-- Shop chrome shade on the shared stack (one dim at a time; a screen over it covers it).
function View:syncShopShade()
 local dim=self.shopDim
 local on=dim~=nil and dim.Parent~=nil and self.shade.Visible and self.shopRoot~=nil and self.shopRoot.Visible and not self.state.lastHatch
 if on then
  Kit.shadeOpen(self,dim,function(covered)if self.shopPanel then self.shopPanel.Interactable=not covered end end)
 elseif Kit.shadeIsOpen(self)then
  Kit.shadeClose(self)
 end
end
-- Shop chrome on (list + pane) or off (the result card keeps its old frame).
function View:useShopChrome(on)
 local store=self:isStoreOpen()
 -- The store page keeps shopRoot (and its dim) up and only hides the egg panel.
 if self.shopRoot then self.shopRoot.Visible=on end
 if self.shopPanel then self.shopPanel.Visible=not store end
 self.card.Visible=not on and not store
 if on then
  if self.body.Parent~=self.shopBody then self.body.Parent=self.shopBody end
 elseif self.body.Parent~=self.card then self.body.Parent=self.card end
 if on then self:showRevealBackdrop(false)end
 self:syncEggClock()
 self:syncShopShade()
 if on and self.shopRoot and self.shopRoot.Visible then self:showLegendOnce()end
end
function View:layoutShop()
 if self.destroyed or not self.shade.Parent then return end
 if self.layingOut then return end;self.layingOut=true
 self.bodyFocusFallback=false;self:restoreRevealParent();self:refreshShopHeader()
 local size=self.shade.AbsoluteSize
 local phone=Kit.compactRule(size.X,size.Y)
 local view=nil
 -- QA v2 R3.2 (follow-up 2026-11-14): the phone sheet starts at Kit.sheetTop, so an inset host is not pushed down twice.
 if phone then local top=Kit.sheetTop(self.shade);view={W=math.floor(size.X),H=math.max(1,math.floor(size.Y)-top),top=top}end
 local key=if view then string.format("%dx%d",view.W,view.H)else "regular"
 if self.shopKey~=key or not self.shopRoot then self:buildShopChrome(view)end
 local panel=self.shopPanel
 if view then panel.AnchorPoint=Vector2.zero;panel.Position=UDim2.fromOffset(0,view.top);panel.Size=UDim2.fromOffset(view.W,view.H);self.shopScale.Scale=1
 else panel.AnchorPoint=Vector2.new(.5,.5);panel.Position=UDim2.fromScale(.5,.5);panel.Size=UDim2.fromOffset(848,608)
  self.shopScale.Scale=math.max(.1,math.min(1.2,(size.X-24)/848,(size.Y-24)/608))end
 self.compactShop=phone;self.budgetCompact=phone
 self:useShopChrome(true)
 local g=self.shopGeom
 self.meetButton.Visible,self.revealHost.Visible=false,false
 self.getStars.Visible=self.store~=nil
 self.body.Visible=true
 self.body.Position,self.body.Size=UDim2.fromOffset(g.list.x-3,g.list.y-3),UDim2.fromOffset(g.list.w,g.list.h+6)
 self.body.ScrollBarThickness=4
 self.footerHeight=g.actionH
 self.layoutHeaderKey=self:headerKey();self.layingOut=false
 if self.shade.Visible then self:renderBody();self:ensureSelectedRecipe()end
 if not self.refreshingFooterLayout then self.refreshingFooterLayout=true;self:refreshFooter();self.refreshingFooterLayout=nil end
end
-- The list: one text-only row per egg (name, what it gives, price), then the daily
-- gift and the Stars store.
function View:renderBody()
 if self.destroyed or not self.shade.Parent or self.state.lastHatch or self.renderingBody or not self.shopGeom then return end;self.renderingBody=true
 local previous=GuiService.SelectedObject;local action=previous and previous:IsDescendantOf(self.body)and previous.Name or nil
 local owner=self.shade:GetAttribute("ControllerEpoch");local canvas=self.body.CanvasPosition
 self.revealHost.Visible=false;self:restoreRevealParent()
 local g=self.shopGeom;local phone=g.phone
 local left=self.body:FindFirstChild("EggColumn")
 for _,child in ipairs(self.body:GetChildren())do if child~=left then child:Destroy()end end
 left=left or Kit.frame(self.body,"EggColumn",nil,UDim2.fromOffset(0,0),UDim2.fromOffset(100,100))
 local keep={GetStars=true,NestRow=true}
 local order=self:eggOrder()
 for _,id in ipairs(order)do keep["Recipe_"..id]=true end
 -- Beta 61 row 14 ("remove the categories like looks and snacks in the hatch egg screen"): no section headings; the
 -- eggs keep RackShop.order's order (looks first, the Snack Egg last). No pot strip: pots come only from the Paint Egg
 -- (Spencer, beta 38: "we want a gacha focused game").
 for _,child in ipairs(left:GetChildren())do if not keep[child.Name]then child:Destroy()end end
 local w=g.list.w-10 -- 3 px inset each side plus the 4 px scrollbar
 left.Position=UDim2.fromOffset(0,0);left.Size=UDim2.fromOffset(g.list.w,1)
 left:SetAttribute("RecipeColumns",1)
 local y=3
 -- QA v685 U3: on a phone the rows shrink (never under 44 px) so the eggs, the note and
 -- Get Stars all fit the list window; a longer egg list still scrolls.
 local rowH,rowGap,noteH,tail=g.rowH,g.rowGap,28,8
 if phone then
  rowGap,noteH,tail=6,22,2
  local fixed=3+#order*rowGap+noteH+(if self.store then 44+tail else 0)+4
  rowH=math.clamp(math.floor((View.listWindow(self.body)-fixed-(if self:nestRowModel()then 44+rowGap else 0))/math.max(1,#order)),44,g.rowH)
 end
 y=self:layoutNestRow(left,y,w,phone,rowGap)
 for _,id in ipairs(order)do
  local recipe=shopRecipe(id,self.state);local copy=View.EggCopy[id]or {}
  local n=left:FindFirstChild("Recipe_"..id)
  if not n then
   -- T2: a pressable tile with a lip (4 px, 3 on phones) inside the 12 / 8 px row gap.
   n=Kit.tile(left,"Recipe_"..id,{radius=12,compact=phone,selectable=true})
   n.Activated:Connect(function()
    if not liveShopTarget(n,self.shade)then return end
    if self:pickGift(id,n)then return end
    -- Beta (63) row 4 (Spencer: "it must always require a hatch egg button press from the right"): a second tap on the
    -- chosen egg never hatches; only the Hatch button does
    if self.selected~=id then self:selectRecipe(id)end;Kit.boing(n)
   end)
   n.SelectionGained:Connect(function()if self.selected~=id and liveShopTarget(n,self.shade)then self:selectRecipe(id)end end)
   local name=Kit.text(n,"Name",recipe.name,"text",{Name="RecipeName",TextTruncate=Enum.TextTruncate.AtEnd})
   local line=Kit.text(n,"Small",copy.line or "","soft",{Name="RecipeLine",TextTruncate=Enum.TextTruncate.AtEnd})
   local cost=Kit.text(n,"Counter","★ "..recipe.cost,"stars",{Name="Cost",TextXAlignment=Enum.TextXAlignment.Right})
   local _=name;_=line;_=cost
  end
  local h=rowH
  n.Position,n.Size=UDim2.fromOffset(3,y),UDim2.fromOffset(w,h)
  Kit.setTileLip(n,Kit.tileLip(phone))
  local name,line,cost=n.RecipeName,n.RecipeLine,n.Cost
  -- Read each layout, so the paint switch's names (Paint Egg, Snack Egg) follow it.
  name.Text=recipe.name;line.Text=if UICopy.has("hatch.egg."..id..".line")then UICopy.get("hatch.egg."..id..".line")else copy.line or ""
  -- the Pal Egg's price moves with the pals owned; every pal found: "6/6" and the line that says so
  local priceLabel=recipe.cost.." Stars"
  if id=="pal"then
   local found=RackShop.palFound(self.state)
   cost.Text=if found then found elseif recipe.cost==0 then UICopy.get("onbGift.shop.price")else "★ "..recipe.cost
   if found then line.Text=UICopy.get("palEgg.rest")end
   if found or recipe.cost==0 then priceLabel=cost.Text end
  end
  line.TextSize=if phone then 12 else 14;cost.TextSize=if phone then 15 else 18
  cost.Position,cost.Size=UDim2.fromOffset(w-84,0),UDim2.fromOffset(68,h)
  local selected=self.selected==id
  Kit.paint(n,"BackgroundColor3",if selected then "selected"else "raised")
  local stroke=Kit.tileState(n).stroke;stroke.Thickness=if selected then 2 else 1;stroke.Transparency=if selected then 0 else .86
  Kit.paint(stroke,"Color",function()return Kit.color("ink")end) -- Toy Shell: the outline is always ink
  n.Interactable,n.Selectable=not self.pending,not self.pending;n:SetAttribute("Selected",selected)
  n:SetAttribute("AccessibleLabel",recipe.name..", "..line.Text..", "..priceLabel)
  self:paintGiftTile(n,id,w,h)
  self:paintNewDot(n,id,w,h)
  -- INFO-CARD-BRIEF 4, beta 54 note 4: the "?" at the tile's right edge, centred; the price and the name step left of it
  local askAt=self:paintInfoAsk(n,id,w,h,phone)
  if askAt then
   local shift=askAt.shift
   cost.Position=UDim2.fromOffset(w-84-shift,0)
   local sticker=n:FindFirstChild("GiftFree");if sticker then sticker.Position=UDim2.new(0,w-14-shift,0,h/2)end
  end
  -- beta 61 row 14: the name fits up to the price's text (or the gift's FREE sticker, 60 wide), never 11 px
  local costW=math.ceil(Kit.measure(cost.Text,"Counter",cost.TextSize).X)
  local gift=n:FindFirstChild("GiftFree")
  if gift and gift:IsA("GuiObject")and gift.Visible then costW=math.max(costW,gift.Size.X.Offset)end
  View.fitTileName(name,line,View.tileNameWidth(w,askAt and askAt.shift or 0,costW),h,phone)
  y+=h+rowGap
 end
 y+=if phone then 0 else 8
 local note=Kit.text(left,"Small",UICopy.get(if phone then "hatch.footer.phone"else "hatch.footer.desktop"),"soft",{Name="ListNote",Position=UDim2.fromOffset(8,y),Size=UDim2.fromOffset(w-8,20),TextSize=if phone then 12 else 14})
 local _=note
 y+=noteH
 -- QA v2: the stamp card and the daily stamp button live in Quests now (R3). Seam: this
 -- list ends with the eggs, the note and Get Stars; nothing here reads daily state.
 if self.store then
  self.getStars.Parent=left;Art.type(self.getStars,"Action",phone)
  self.getStars.TextTransparency=if self.gift then 1-View.GiftDim*1.5 else 0
  local sh=math.max(44,Art.actionHeight(self.getStars,w));self.getStars.Position,self.getStars.Size=UDim2.fromOffset(3,y),UDim2.fromOffset(w,sh);y+=sh+tail
 end
 -- QA v2 R1.9: the list always scrolls (wheel, drag, pad focus) once it outgrows its
 -- window, so more eggs fit later. The window is measured in offset units: AbsoluteSize
 -- carries the panel's UIScale and used to keep a slightly long list from scrolling.
 local window=View.listWindow(self.body)
 left.Size=UDim2.fromOffset(g.list.w,y);self.body.CanvasSize=UDim2.fromOffset(0,y+4);self.body.ScrollingEnabled=true
 self.body:SetAttribute("Scrolls",y+4>window)
 self.body.CanvasPosition=Vector2.new(0,math.clamp(canvas.Y,0,math.max(0,y+4-window)));self.renderingBody=false
 self:paintEggPane()
 self.shelfEffects:setEggs({self.eggArt})
 self:restoreBodyFocus(previous,action,owner)
 if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(left)then self:queueSelectedRecipe()end
end
-- Gift mode on one tile: the gift's tile wears a FREE sticker (with a small bow) in place of its "★ 12"; every other
-- tile sits under a 60% veil that never takes a tap. Off: nothing extra, the price as before. Beta 42 note 3: the veil
-- has the tile's own corner (one UICorner, Kit.Radius.tile; radius 999 was a pill), and there is no static ring: the
-- pointer's ring is the only one.
-- The "New" dot (ROTATION-2-BRIEF 4): a small pink dot on a slice 2 rack tile's corner until that tile is first opened
-- (selected) this session. Client-local: nothing is saved.
function View:paintNewDot(n,id,w,h)
 local dot=n:FindFirstChild("NewDot")
 local show=RackShop.newDot(id,self.state)and not View.seenTiles[id]and self.selected~=id -- beta 60: Names waits for the chain
 if self.selected==id and RackShop.New[id]then View.seenTiles[id]=true end
 if not show then if dot then dot:Destroy()end;n:SetAttribute("New",nil);return end
 if not dot then
  dot=Kit.frame(n,"NewDot",nil,UDim2.fromOffset(0,0),UDim2.fromOffset(10,10),999)
  dot.BackgroundTransparency=0;dot.BackgroundColor3=View.GiftPink;dot.Active=false
 end
 dot.ZIndex=n.ZIndex+6;dot.Position=UDim2.fromOffset(4,math.max(4,math.floor(h/2-(if h<56 then 18 else 22))))
 n:SetAttribute("New",true)
end
-- INFO-CARD-BRIEF 4 (Spencer, beta 52 note 4: "add ?s next to each egg in the egg machine which click open a card
-- explaining the egg"), with Alive `infocard`. Beta 54 note 4: the header's round cream "?" key (Kit.roundMarkKey: ink
-- outline, cream lip), drawn 32 (28 on a phone) at the tile's right edge and centred on its height (InfoCard.tileAsk);
-- its 44 px pad sits above the tile's own button and the gift veil, so a tap on it never selects or buys; in gift mode
-- it stays lit on the dimmed tiles. It opens that egg's InfoCard. Returns InfoCard.tileAsk's rects when shown, else nil.
function View:paintInfoAsk(n,id,w,h,phone)
 local InfoCard=require(script.Parent.InfoCard)
 local ask=n:FindFirstChild("InfoAsk")
 local on=InfoCard.on()and require(ReplicatedStorage.Shared.InfoCards).egg(id,{})~=nil
 if not on then if ask then ask:Destroy()end;return nil end
 local at=InfoCard.tileAsk(w,h,phone)
 if ask and(ask:GetAttribute("Drawn")~=at.disc.size or ask:GetAttribute("Round")~=true)then ask:Destroy();ask=nil end
 if not ask then
  ask=Kit.roundMarkKey(n,at.disc.size,InfoCard.TileAsk.hit,at.textSize,"InfoAsk").root
  ask:SetAttribute("Drawn",at.disc.size);ask:SetAttribute("Round",true);ask:SetAttribute("Mark","?")
  ask.ZIndex=n.ZIndex+10
  ask.Activated:Connect(function()
   if not liveShopTarget(n,self.shade)then return end
   self:openInfo(id)
  end)
 end
 ask.AnchorPoint=Vector2.zero
 ask.Position=UDim2.fromOffset(at.pad.x,at.pad.y);ask.Size=UDim2.fromOffset(at.pad.w,at.pad.h)
 ask:SetAttribute("AccessibleLabel",UICopy.get("info.ask")..", "..shopRecipe(id).name)
 return at
end
-- Pure: an egg's info card context from the snapshot (prices and counts read now, never typed).
function View.infoContext(id,state,gift,statPet)
 state=state or {}
 local recipe=shopRecipe(id)
 -- a rack egg's price is the snapshot's (the server's number); the others' are their catalogues'
 local price=if RackShop.isTile(id,state)then RackShop.price(state,id)else nil
 local ctx={name=recipe.name,price=price or recipe.cost,free=gift==true,shell=shellOf(id),
  restricted=NextItem.restricted(state),pity=StatEggCatalog.PityAt}
 if id=="toy"then ctx.left=#ToyCatalog.remaining(state.toyUnlocks);ctx.daily=RackShop.isTile(id,state)end
 if id=="look"then ctx.charms=#LookEgg.missing(state.charmUnlocks)end
 -- beta 57: the Names Egg's price, pieces left and mode are the snapshot's (`names`); fixed mode is its restricted one
 if id==RackShop.NamesTile then
  local names=RackShop.namesView(state)
  ctx.price=RackShop.namesPrice(state)
  ctx.left=if names and type(names.remaining)=="table"then #names.remaining else nil
  ctx.restricted=names~=nil and names.mode~="random" -- (beta (63) row 8: no refund for a repeat any more)
 end
 -- slice R1: the Paint Egg's "?" card names Glimmer while its row is on the egg (rack_glimmer, random mode, unowned)
 if id=="paint"then local v=RackShop.eggView(state,"paint");ctx.glimmer=type(v)=="table"and type(v.glimmer)=="table"and(tonumber(v.glimmer.units)or 0)>0 end
 if ctx.restricted then
  local ok,odds=pcall(View.oddsRows,id,state,statPet)
  local first=ok and type(odds)=="table"and odds.rows and odds.rows[1]
  if first and(first.id=="next"or id=="pal")then ctx.next=first.name end
 end
 if id=="pal"then ctx.all=RackShop.palFound(state)~=nil end
 return ctx
end
function View:openInfo(id)
 local Cards=require(ReplicatedStorage.Shared.InfoCards)
 local giftTile=self.gift and View.GiftTile[self.gift]or nil
 local spec=Cards.egg(id,View.infoContext(id,self.state,giftTile==id,self.statPet and self.statPet()))
 if not spec then return false end
 return require(script.Parent.InfoCard).open(spec)
end
-- The weekly Daily egg (WEEKLY-DAILY-EGG "Revised 12-03"): with no gift chain egg waiting, the Paint Egg tile wears the
-- same FREE sticker while a banked egg can be hatched (RackShop.dailyTile: never while RackDone / ShelfFull, a sticker
-- that cannot be tapped is a tease). It dims no other tile and never selects itself: the rack's buyer hatches it.
function View:paintGiftTile(n,id,w,h)
 local giftTile=self.gift and View.GiftTile[self.gift]or nil
 -- the same condition as the pane's button and the press (self.gift, not its tile): never FREE over a paid press
 -- retention slice 6: a Days together egg (the Toy or Paint Egg) wears the same sticker (RackShop.freeOn)
 local dailyTile=if self.gift==nil and RackShop.freeOn(self.state,id,false)then id else nil
 -- the Pal Egg's free first pal wears the same sticker (RackShop.palFree)
 local mine=giftTile==id or(dailyTile~=nil and dailyTile==id)or(self.gift==nil and id=="pal"and RackShop.palFree(self.state))
 local cost=n:FindFirstChild("Cost")
 local ring=n:FindFirstChild("GiftRing")
 local sticker=n:FindFirstChild("GiftFree")
 local veil=n:FindFirstChild("GiftVeil")
 n:SetAttribute("Gift",mine or nil);n:SetAttribute("DailyEggFree",(dailyTile~=nil and dailyTile==id)or nil)
 if cost then cost.Visible=not mine end
 if mine then
  if ring then ring:Destroy()end
  if not sticker then
   local chip=Kit.chip(n,UICopy.get("onbGift.shop.free"),"sticker",24)
   chip.root.Name="GiftFree";chip.set(UICopy.get("onbGift.shop.free"),"sticker",View.GiftPink)
   chip.root.AnchorPoint=Vector2.new(1,.5)
   sticker=chip.root
   pcall(function()require(script.Parent.GiftEggArt).bow(sticker,20,UDim2.new(1,-4,0,-8),sticker.ZIndex+4)end)
  end
  sticker.Position=UDim2.new(0,w-14,0,h/2);sticker.Size=UDim2.fromOffset(60,24)
 else
  if ring then ring:Destroy()end
  if sticker then sticker:Destroy()end
 end
 -- A Friend Egg (the Outfit Egg's free pull from the `friend` bank): the tile's line says who it is from. The FRIEND
 -- ribbon under FREE hung over the tile's edge (Fable, 2026-12-19: FREE only).
 local friend=dailyTile~=nil and dailyTile==id and RackShop.freeBank(self.state,id,false)=="friend"
 local from=friend and RackShop.friendLine(self.state)or nil
 local line=n:FindFirstChild("RecipeLine")
 if from and line then line.Text=from end
 local dim=giftTile~=nil and not mine
 if dim and not veil then
  veil=Kit.frame(n,"GiftVeil",nil,UDim2.new(),UDim2.fromScale(1,1),Kit.Radius.tile);veil.Active=false;veil.ZIndex=n.ZIndex+8
  veil.BackgroundTransparency=1-View.GiftDim;Kit.paint(veil,"BackgroundColor3","panel")
 elseif not dim and veil then veil:Destroy()end
end
-- Beta 61 row 15: the sheet of every piece in the Names Egg, over Hatch eggs (NamePiecesSheet; B closes it first).
function View:openNamePieces()
 local gui=self.shade and self.shade:FindFirstAncestorOfClass("ScreenGui")
 if not gui then return false end
 require(script.Parent.NamePiecesSheet).open(gui,{names=function()return RackShop.namesView(self.state)end,zIndex=400})
 return true
end
-- Beta 61 row 14 ("the font on Customization Egg on the hatch egg screen is way too small"): the sizes are EggTileText's
-- (pure, spec'd offline); this sets the labels.
local TileText=require(script.Parent.EggTileText)
View.tileNameFit,View.tileNameWidth=TileText.fit,TileText.width
View.oddsHeadSplit=TileText.headSplit -- beta (62) row 6: the odds heading row
function View.fitTileName(name,line,width,h,phone)
 local fit=TileText.fit(width,h,phone,function(size)return Kit.measure(name.Text,"Name",size).X end)
 -- Beta (62) row 12: one size for every egg's name, one line, "…" when it is too long
 name.TextSize=fit.size;name.TextWrapped=false;name.TextScaled=false
 name.TextTruncate=Enum.TextTruncate.AtEnd
 name:SetAttribute("Truncated",fit.truncated)
 name.Position,name.Size=UDim2.fromOffset(16,fit.nameY),UDim2.fromOffset(width,fit.nameH)
 line.Visible=fit.showLine
 line.Position,line.Size=UDim2.fromOffset(16,fit.lineY),UDim2.fromOffset(width,TileText.lineHeight(phone))
 return fit
end
-- Beta 14 D1 (WORLD-AND-NEST-LOOK, Nest merge rulings R2 3): the napping egg's quiet row at the top of the list, above
-- the eggs that cost Stars. No lip, no price: the nest icon, "Napping egg" and its clock ("Hatch me!" in gold when
-- ready). A tap (or A) closes the screen ("nest": no menu reopens) and self.nest.show() lays the trail, from the Deck
-- by leaving it first. Set by init's nest mount (self.nest = {row, show}); nil: no row, the list as before.
View.NestIcon="rbxassetid://114080030018596"
function View:nestRowModel()
 local nest=self.nest
 if type(nest)~="table"or type(nest.row)~="function"then return nil end
 local ok,model=pcall(nest.row)
 return if ok and type(model)=="table"then model else nil
end
function View:layoutNestRow(left,y,w,phone,rowGap)
 local model=self:nestRowModel()
 local row=left:FindFirstChild("NestRow")
 if not model then if row then row:Destroy()end;self.nestRow=nil;return y end
 local h=if phone then 44 else 56
 if not row then
  row=Instance.new("TextButton");row.Name="NestRow";row.Text="";row.AutoButtonColor=false;row.BorderSizePixel=0;row.Selectable=true
  row.ZIndex=left.ZIndex+1
  Kit.paint(row,"BackgroundColor3","well");Kit.corner(row,12)
  local stroke=Instance.new("UIStroke");stroke.Thickness=1;stroke.Transparency=.86;stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;stroke.Parent=row
  Kit.paint(stroke,"Color",function()return Kit.color("ink")end)
  local icon=Instance.new("ImageLabel");icon.Name="NestIcon";icon.BackgroundTransparency=1;icon.Image=View.NestIcon;icon.AnchorPoint=Vector2.new(0,.5)
  icon.ZIndex=row.ZIndex+1;icon.Parent=row
  Kit.text(row,"Name","","text",{Name="Title",TextTruncate=Enum.TextTruncate.AtEnd})
  Kit.text(row,"Counter","","soft",{Name="Clock",TextXAlignment=Enum.TextXAlignment.Right})
  row.Activated:Connect(function()
   if not liveShopTarget(row,self.shade)then return end
   self:actNestRow()
  end)
  row.Parent=left
 end
 local icon,title,clock=row.NestIcon,row.Title,row.Clock
 local size=if phone then 22 else 28
 row.Position,row.Size=UDim2.fromOffset(3,y),UDim2.fromOffset(w,h)
 icon.Size,icon.Position=UDim2.fromOffset(size,size),UDim2.new(0,12,.5,0)
 title.TextSize=if phone then 14 else 16;clock.TextSize=if phone then 13 else 15
 title.Position,title.Size=UDim2.fromOffset(12+size+8,0),UDim2.fromOffset(w-(12+size+8)-104,h)
 clock.Position,clock.Size=UDim2.fromOffset(w-112,0),UDim2.fromOffset(100,h)
 self.nestRow=row
 self:paintNestRow(model)
 return y+h+rowGap
end
function View:paintNestRow(model)
 local row=self.nestRow
 if not row or not row.Parent then return end
 model=model or self:nestRowModel()
 if not model then return end
 if row.Title.Text~=model.title then row.Title.Text=model.title end
 if row.Clock.Text~=model.clock then row.Clock.Text=model.clock end
 if row:GetAttribute("Ready")~=model.ready then
  row:SetAttribute("Ready",model.ready)
  Kit.paint(row.Clock,"TextColor3",if model.ready then "stars"else "soft")
 end
 row.Interactable,row.Selectable=not self.pending,not self.pending
 row:SetAttribute("AccessibleLabel",model.label)
end
function View:actNestRow()
 local nest=self.nest
 if self.pending or type(nest)~="table"or type(nest.show)~="function"then return false end
 self:close("nest")
 local ok,shown=pcall(nest.show)
 return ok and shown==true
end
-- The right pane for the selected egg. Preview swaps at once, then a 120 ms settle.
function View:paintEggPane()
 if not self.shopPane then return end
 local id=self.selected;local recipe=shopRecipe(id,self.state);local copy=View.EggCopy[id]or {}
 local g=self.shopGeom;local phone=g.phone
 local shell=View.shellOf(id)
 if self.egg3D and self.egg3D.type~=shell then self.egg3D:setType(shell)end
 if self.eggArtId~=id then
  for _,child in ipairs(self.eggHolder:GetChildren())do child:Destroy()end
  self.eggArt=EggArt.create(self.eggHolder,artOf(id),UDim2.fromScale(0,0),UDim2.fromScale(1,1),self.eggHolder.ZIndex+1)
  self.eggArtId=id
  if not self:eggReduced()then
   local scale=self.eggHolder:FindFirstChildOfClass("UIScale")or Kit.node("UIScale",self.eggHolder,{Scale=1.04})
   scale.Scale=1.04;Kit.tween(scale,.12,{Scale=1})
  end
  self.nextBeat=os.clock()+.6
 end
 self.eggName.Text=recipe.name
 local promise=self.shopRoot and self.shopRoot:FindFirstChild("Promise",true)
 local statPet=self.statPet and self.statPet()
 if promise then promise.Text=if id=="stat"then(StatOdds.rows(self.state,statPet).note or UICopy.get("hatch.promise"))elseif id=="look"then View.lookOdds(self.state).note elseif id==RackShop.NamesTile then(RackShop.namesOdds(self.state).note or UICopy.get("names.egg.line"))elseif id=="pal"then UICopy.get("info.egg.pal.price")elseif RackShop.isTile(id,self.state)then UICopy.get("rack.back")elseif id=="material"and(self.state.materialPoolVersion or MaterialCatalog.PoolVersion)==4 then require(script.Parent.MaterialDisclosure).promise(self.state)else UICopy.get("hatch.promise")end
 self.eggPrice.set("★ "..recipe.cost,"sticker",Kit.Color.stars) -- T6: the pane's one sticker
 local gift=self:giftSelected()
 if gift then
  self.eggPrice.set(UICopy.get("onbGift.shop.price"),"sticker",View.GiftPink)
  if promise then promise.Text=UICopy.get("onbGift.shop.from",{pet=self.giftPet and self.giftPet()or ""})end
 elseif RackShop.isTile(id,self.state)then
  -- the weekly Daily egg: "Free" on the Paint Egg's pane and its promise line ("For 5 Dailies this week!"), or, banked
  -- but not hatchable today, the line that says it waits (deck.daily.egg.wait / saved)
  local planned=RackShop.action(self.state,id,self.gift~=nil)
  if planned.free then self.eggPrice.set(UICopy.get("onbGift.shop.price"),"sticker",View.GiftPink)end
  if promise and planned.promise then promise.Text=planned.promise end
  local found=if id=="pal"then RackShop.palFound(self.state)else nil
  if found then self.eggPrice.set(found,"sticker",Kit.Color.stars);if promise then promise.Text=""end end
 end
 self.eggDescription.Text=copy.description or ""
 -- beta 54 note 5: the daily Toy Egg (toy_daily) says what it hatches now
 if id=="toy"and not gift and RackShop.isTile(id,self.state)then self.eggDescription.Text=(View.EggCopy.toyDaily or {}).description or self.eggDescription.Text end
 local extra=if id=="look"then View.lookOdds(self.state).shapes or ""elseif id=="stat"then StatOdds.stockLine(self.state)
  elseif id=="pal"and not RackShop.palFound(self.state)then RackShop.palLine(RackShop.eggView(self.state,"pal"))else "" -- the guarantee, on every screen
 if extra~=""then self.eggDescription.Text..=" "..extra end
 -- Fable 2026-12-19: a small phone has no room for the description (it ended mid-sentence): only a line with news of its
 -- own stays (today's shapes, the Level Egg's stock), and the odds take the room.
 if self.tightPane then
  local descH=View.tightLine(extra,self.oddsW)
  self.eggDescription.Text=extra;self.eggDescription.Visible=descH>0
  self.eggDescription.Size=UDim2.fromOffset(self.oddsW,descH)
  local top=self.descY+(if descH>0 then descH+2 else 0)
  for _,label in ipairs({self.oddsLabel,self.oddsPer})do label.Position=UDim2.fromOffset(label.Position.X.Offset,top)end
  self.oddsTop=top+16;self.oddsHolder.Position=UDim2.fromOffset(self.oddsX,self.oddsTop)
 end
 local odds=if gift then View.giftOdds(self.gift,self.state)else View.oddsRows(id,self.state,statPet)
 -- the Outfit Egg's calm line ("New picks every day") keeps its own case; TODAY'S PICKS is its label
 self.oddsPer.Text=if odds.calm then odds.per else string.upper(odds.per)
 self.oddsLabel.Text=string.upper(odds.label or(if odds.restricted then UICopy.get("hatch.next.label")else "Odds"))
 -- Beta (62) row 6: "TODAY'S CUSTOMIZATIONS" is wider than half the row; the heading takes the room it needs and the
 -- line on the right keeps the rest (truncated with "…"), so the two never overlap
 do
  local labelW=math.ceil(Kit.measure(self.oddsLabel.Text,"Label",12).X)
  local perW=math.ceil(Kit.measure(self.oddsPer.Text,"Label",12).X)
  local split=View.oddsHeadSplit(self.oddsW,labelW,perW)
  local y=self.oddsLabel.Position.Y.Offset
  self.oddsLabel.Position,self.oddsLabel.Size=UDim2.fromOffset(self.oddsX,y),UDim2.fromOffset(split.label,16)
  self.oddsPer.Position,self.oddsPer.Size=UDim2.fromOffset(self.oddsX+split.perX,y),UDim2.fromOffset(split.per,16)
  self.oddsLabel.TextTruncate=Enum.TextTruncate.AtEnd;self.oddsPer.TextTruncate=Enum.TextTruncate.AtEnd
 end
 for _,child in ipairs(self.oddsHolder:GetChildren())do child:Destroy()end
 local a=View.hatchAction(id,self.state,statPet,self.gift~=nil)
 if gift then a={text=UICopy.get("onbGift.shop.hatch"),enabled=self.giftLatch==nil,need=nil}end
 local rackLine=if RackShop.isTile(id,self.state)and not gift then(self.rackNote or a.note or odds.note)
  elseif id==RackShop.NamesTile then self.nameNote else nil
 local need=self.statusText or rackLine or a.need
 -- Beta 43 note: the gift line above Hatch free! sat under the pointer's ring; the pane's footer already says "A gift
 -- from {pet}!", so the gift has no line here (a status, e.g. Busy, still shows).
 self.needLine.Text=need or "";self.needLine.Visible=need~=nil
 Kit.paint(self.needLine,"TextColor3",if a.need and not self.statusText and not rackLine and not gift then "dangerText"else "soft")
 local limit=self.buttonY-(if need then 22 else 6)
 local rows=odds.rows
 if odds.empty then rows={{id="empty",name=odds.empty,value=""}}end
 local room=limit-self.oddsTop
 local cols,perCol,pitch,scrolls=View.oddsGrid(#rows,self.oddsW,room,phone)
 local oddsW=self.oddsW-(if scrolls then 8 else 0)
 local rowH=math.max(14,pitch-(if phone then 2 else 4))
 local cw=(oddsW-(cols-1)*8)/cols
 local tapOrder=0
 for i,r in ipairs(rows)do
  local c,ri=math.floor((i-1)/perCol),(i-1)%perCol
  local row=Kit.frame(self.oddsHolder,"Odds_"..r.id,if phone then nil else "well",UDim2.fromOffset(c*(cw+8),ri*pitch),UDim2.fromOffset(cw,rowH),6)
  if not phone then row.BackgroundTransparency=0 end
  local textSize=if phone then 13 else 15;local inset=if phone then 0 else 12
  -- the rack's rows carry a pill too, so their odds column is only as wide as "17%" (beta 45: names were cut to 3 letters)
  local valueWidth=math.max(if r.pill and not odds.restricted then 34 else 70,math.ceil(Kit.measure(r.value,"Counter",textSize).X)+4)
  -- the daily rack: a colour dot before the name and a rarity pill before the odds (the rows are buttons)
  local dotW=if r.color then rowH*.5+6 else 0
  local pillW=if r.pill and not odds.restricted then math.ceil(Kit.measure(r.pill,"Small",if phone then 10 else 12).X)+12 else 0
  local nameW=if odds.restricted then cw-inset*2-dotW else math.max(12,cw-inset*2-valueWidth-8-dotW-(if pillW>0 then pillW+6 else 0))
  Kit.text(row,"Body",r.name,"text",{Name="Name",Position=UDim2.fromOffset(inset+dotW,0),Size=UDim2.fromOffset(nameW,rowH),TextSize=textSize,TextTruncate=Enum.TextTruncate.AtEnd})
  Kit.text(row,"Counter",r.value,"text",{Name="Value",Position=UDim2.fromOffset(cw-inset-valueWidth,0),Size=UDim2.fromOffset(valueWidth,rowH),TextSize=textSize,TextXAlignment=Enum.TextXAlignment.Right})
  if r.color then
   local ok,color=pcall(Color3.fromHex,r.color)
   local dot=Kit.frame(row,"Dot",nil,UDim2.new(0,inset,.5,0),UDim2.fromOffset(rowH*.5,rowH*.5),999)
   dot.AnchorPoint=Vector2.new(0,.5);dot.BackgroundTransparency=0;dot.BackgroundColor3=if ok then color else Color3.new(1,1,1)
  end
  if pillW>0 then
   local ok,color=pcall(Color3.fromHex,RackShop.Pill[r.rarity or ""]or RackShop.Pill.legendary)
   local pill=Kit.frame(row,"Rarity",nil,UDim2.new(0,cw-inset-valueWidth-6-pillW,.5,0),UDim2.fromOffset(pillW,math.max(12,rowH-6)),999)
   pill.AnchorPoint=Vector2.new(0,.5);pill.BackgroundTransparency=0;pill.BackgroundColor3=if ok then color else Color3.new(1,1,1)
   local word=Kit.text(pill,"Small",r.pill,"text",{Name="Word",Size=UDim2.fromScale(1,1),TextSize=if phone then 10 else 12,TextXAlignment=Enum.TextXAlignment.Center})
   Kit.paint(word,"TextColor3",function()return Color3.new(1,1,1)end)
  end
  row:SetAttribute("OddsText",r.value)
  row:SetAttribute("AccessibleLabel",(r.label or r.name).." "..r.value)
  if r.info then row:FindFirstChild("Name").Size=UDim2.fromOffset(cw-inset*2,rowH)end
  -- beta 61 row 15: the Names Egg's "See every piece ›" opens the sheet of every piece (owned marked)
  if r.open=="names"then
   local nameLabel=row:FindFirstChild("Name")
   if nameLabel then Kit.paint(nameLabel,"TextColor3","stars")end
   local tap=Instance.new("TextButton");tap.Name="Tap";tap.Text="";tap.BackgroundTransparency=1;tap.Size=UDim2.fromScale(1,1)
   tap.ZIndex=row.ZIndex+5;tap.Selectable=true;tap.AutoButtonColor=false
   tap:SetAttribute("AccessibleLabel",r.name)
   tap.Activated:Connect(function()if liveShopTarget(tap,self.shade)then self:openNamePieces()end end)
   tap.Parent=row
  end
  -- Tap a row: the Today's picks sheet on it (gamepad A on the focused row the same)
  if odds.tappable and not r.info and r.id~="empty"then
   tapOrder+=1
   row:SetAttribute("Order",tapOrder)
   local tap=Instance.new("TextButton");tap.Name="Tap";tap.Text="";tap.BackgroundTransparency=1;tap.Size=UDim2.fromScale(1,1)
   tap.ZIndex=row.ZIndex+5;tap.Selectable=true;tap.AutoButtonColor=false
   tap:SetAttribute("AccessibleLabel",(r.label or r.name).." "..r.value)
   local rowId=r.id
   tap.Activated:Connect(function()if liveShopTarget(tap,self.shade)then self:openPicks(rowId)end end)
   tap.Parent=row
  end
 end
 -- (by its class: the pane repaints once with the old size's numbers while the window changes)
 local rolls=self.oddsHolder:IsA("ScrollingFrame")
 self.oddsHolder.Size=UDim2.fromOffset(self.oddsW,if rolls then math.min(room,perCol*pitch)else perCol*pitch)
 if rolls then
  self.oddsHolder.CanvasSize=UDim2.fromOffset(0,perCol*pitch);self.oddsHolder.ScrollingEnabled=scrolls
  if self.oddsFor~=id then self.oddsFor=id;self.oddsHolder.CanvasPosition=Vector2.zero end
 end
 self.needLine.Position=UDim2.fromOffset(self.oddsX,self.buttonY-20)
 local text=if self.pending or self.giftLatch or(RackShop.isTile(id,self.state)and self.rackLatch)or(id==RackShop.NamesTile and self.nameLatch)then "Saving…"else a.text
 Kit.setText(self.hatchButton,text)
 -- the gift's button: no static ring (beta 42 note 3); the pointer rings it once the tile is picked
 local giftRing=self.hatchButton:FindFirstChild("GiftButtonRing")
 if giftRing then giftRing:Destroy()end
 self.hatchButton:SetAttribute("Gift",gift or nil)
 Kit.setEnabled(self.hatchButton,self.action.Interactable and not self.actionShort)
 Kit.setTappable(self.hatchButton,self.actionShort==true)
 Kit.setGlyphVisible(self.hatchButton,not phone or not Kit.lastInputTouch())
 -- Batch 2 lane C: Hatch x3's button beside Hatch (owners only: state.hatch3; HatchThree)
 do local ok,problem=pcall(function()require(script.Parent.HatchThree).paint(self,id,phone)end);if not ok and not self.threeWarned then self.threeWarned=true;warn("[HatchThree] "..tostring(problem))end end
 self.shopHeader.setTitle(if self.headerTitle and self.headerTitle~="Hatch eggs"then self.headerTitle else "Hatch eggs")
 if self.shopHeader.wallet then self.shopHeader.wallet.set(self.state.nectar or 0)end
 -- (it opens Quests: not shown while Quests is hidden, UnlockClient; built invisible, only `set` shows it)
 local okQuests,questsOpen=pcall(function()return require(script.Parent.UnlockClient).open("quests")end)
 if self.stampChip and not(okQuests and questsOpen==false)then self.stampChip:set(self.state)end
 self.shopPanel:SetAttribute("SelectedEgg",id);self.shopPanel:SetAttribute("OddsRows",#odds.rows);self.shopPanel:SetAttribute("OddsRestricted",odds.restricted==true)
 self.shopPanel:SetAttribute("GiftMode",self.gift)
end
function View:sync3D()
 local egg=self.egg3D;if not egg then return end
 local on=egg.loaded
 if self.previewRetry then self.previewRetry.Visible=not on and egg.loadReason~=nil end
 if self.eggHolder then self.eggHolder.Visible=not on end
 if self.eggShadow then self.eggShadow.Visible=not on end
 -- Round 3: the 3D preview has the Stat Egg's own shell (the 2D fallback still borrows Feature's).
 if on then egg:setType(View.shellOf(self.selected),true)end
 self:syncEggClock()
end
function View:eggReduced()
 return GuiService.ReducedMotionEnabled or(if type(self.reduceEffects)=="function"then self.reduceEffects()==true else self.reduceEffects==true)
end
-- The egg sways gently and every 2.4 to 3.6 s does a "something inside" beat.
-- 2D shell fallback until the 3D egg shells are modelled (build plan).
function View:syncEggClock()
 -- Code review (store restyle): shopRoot stays up under the Get Stars page, so the egg clock,
 -- preview sounds and peek stop while the store is open.
 local wanted=self.shade.Visible and self.shopRoot~=nil and self.shopRoot.Visible and not self.state.lastHatch and not self:isStoreOpen()
 if self.eggWell then
  if wanted then Peek.show(self.eggWell,{rect=self.peekRect,align="right",key="hatch",compact=self.shopGeom==nil or self.shopGeom.phone})
  else Peek.hide(self.eggWell)end
 end
 if self.egg3D then self.egg3D:setActive(wanted and self.egg3D.loaded)end
 if self.egg3D and self.egg3D.loaded then wanted=false end
 if not wanted then if self.eggClock then self.eggClock:Disconnect();self.eggClock=nil end;return end
 if self.eggClock then return end
 self.nextBeat=os.clock()+1;self.beatStart=nil
 self.eggClock=game:GetService("RunService").RenderStepped:Connect(function()
  local holder=self.eggHolder;if not holder or not holder.Parent then return end
  if self:eggReduced()or GuiService.MenuIsOpen then
   holder.Rotation=0;holder.Size=UDim2.fromOffset(self.eggSize.X,self.eggSize.Y);holder.Position=UDim2.new(holder.Position.X.Scale,holder.Position.X.Offset,0,self.eggFloor);return
  end
  local now=os.clock()
  if not self.beatStart and now>=(self.nextBeat or now)then
   self.beatStart=now;self.beatAmp=6+math.random()*3;self.beatSide=if math.random()<.5 then -1 else 1
   if self.audio and self.audio.play then pcall(function()self.audio:play("egg_wobble",1,.4)end)end
  end
  local rotation,squash,hop=0,1,0
  if self.beatStart then
   rotation,squash,hop=View.eggBeat(now-self.beatStart,self.beatAmp,self.beatSide)
   if now-self.beatStart>=View.BeatLength then self.beatStart=nil;self.nextBeat=now+View.nextBeatGap(math.random())end
  end
  local sway=2*math.sin(now*1.3)
  holder.Rotation=rotation+sway
  holder.Size=UDim2.fromOffset(self.eggSize.X*(2-squash),self.eggSize.Y*squash)
  holder.Position=UDim2.new(holder.Position.X.Scale,holder.Position.X.Offset,0,self.eggFloor-hop)
  if self.eggShadow then self.eggShadow.BackgroundTransparency=.55+hop*.04 end
 end)
end

-- Keyboard: W / S / Up / Down move the list selection (gamepad uses native selection).
function View:moveRecipe(delta)
	if not self.shade.Visible or self.state.lastHatch or self:isStoreOpen() then return false end
	local order=self:eggOrder()
	local at=table.find(order,self.selected)or 1
	local nextIndex=math.clamp(at+delta,1,#order)
	if nextIndex==at then return false end
	local ok=self:selectRecipe(order[nextIndex])
	local column=self.body:FindFirstChild("EggColumn");local row=column and column:FindFirstChild("Recipe_"..self.selected)
	if ok and row and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(self.shade)then GuiService.SelectedObject=row end
	return ok
end
function View:selectRecipe(id)
	if self.pending or self.state.lastHatch or not table.find(self:eggOrder(),id) then return false end
	if id~=self.selected then self.rackNote=nil;self.nameNote=nil;self:closePicks()end
 if self.onRouteChanged then self.onRouteChanged("recipe")end
 if id==self.selected then return true end
	self.bodyFocusFallback=false
	local focused=GuiService.SelectedObject
	if focused and focused:IsDescendantOf(self.body)and focused.Name:match("^Recipe_")then self.refocusRecipeId=id end
	self.selected = id
	-- Beta (62) row 19: the picked egg's hatch art (egg sprites, shell texture, meshes) loads now, before its hatch.
	pcall(function()require(script.Parent.HatchWarmup).select(id)end)
	self:renderBody()
	self:ensureSelectedRecipe()
	self:refreshFooter()
	self:queueSelectedRecipe()
	if self.onAccepted then self.onAccepted("tab")end
	return true
end

function View:update(state)
	if self.destroyed or not self.shade.Parent then return end
	local wasResult=self.state.lastHatch~=nil
	self.state = state or {}
	-- the daily rack switched off under the Outfit Egg's tile: back to the first egg (its sheet goes with it)
	if not table.find(self:eggOrder(),self.selected)then self:closePicks();self.selected=liveOrder[1];self.rackNote=nil end
	if self.store then
		self.store:setBalance(self.state.nectar or 0)
		if self.state.lastHatch and self.store:isOpen() then self.store:close("forced") end
	end
	if wasResult~=(self.state.lastHatch~=nil)then self:bumpControllerEpoch()end
	if self.errorMessage and self.errorRevision and self.state.status=="Ready" and (self.state.revision or 0)>self.errorRevision then self.errorMessage,self.errorRevision=nil,nil end
	local intent = self.ackIntent
	local result = self.state.lastHatch
    if result and self.appearanceFor then self.cinematic:setAppearance(self.appearanceFor(result.petId))end
	if result and self.shade.Visible and self.playingId ~= result.id then self.body.CanvasPosition = Vector2.zero end
	if intent and result and result.id ~= intent.id then
		self:revokeIntent()
		intent = nil
	end
	if intent and self.shade.Visible and self.state.status == "Ready" and not result
		and (self.state.revision or 0) > intent.sourceRevision and intent.token == self.intentToken then
		-- Dequeue before callbacks, which can synchronously reopen/update this view.
		self:revokeIntent()
		self.pending = false
		self:close(View.closeReason(intent.intent), intent)
		return
	end
	self.pending = self.ackIntent ~= nil or self.state.status == "Busy"
	self:refreshGift()
	self.note.Text = self.errorMessage or self.state.message or "Earn Stars. Choose an egg for your pet."
	self:layout()
	if self.shade.Visible then
		if result then
			self.revealHost.Visible = true
			if self.playingId ~= result.id then
				self.presentationGeneration += 1
				local generation = self.presentationGeneration
				local skipIntro = self.lastPresentedId == result.id
				self.playingId, self.ackReady = result.id, false
				local presentation = table.clone(result)
				local pet = Pets.byId[result.petId]
				local family = result.family or (pet and (pet.family or pet.id))

				-- The First Hatch (Fable, can wait): with the nest first, the Bear's first ask is tomorrow's egg, so the reveal
				-- does not point at the Toy Egg (a nil goal hides the NEXT line); switch off, as before.
				local nestFirst = false
				pcall(function() nestFirst = require(ReplicatedStorage.Shared.Onboard).on("nestfirst") end)
				if result.starter and not nestFirst then
					local recipe = shopRecipe(self.selected)
					local balance = self.state.nectar or 0
					presentation.starterGoal = if balance >= recipe.cost then recipe.name .. " ready · choose it in Menu"
						else Stars.format("%s · %d/%d Stars · win quests", recipe.name, balance, recipe.cost)
				end
				local completed = false
				self.cinematic:play(presentation, function()
					-- A cancelled intro may finish after X and a same-ID reopen.
					if completed or self.presentationGeneration ~= generation or not self.shade.Visible
						or not self.state.lastHatch or self.state.lastHatch.id ~= result.id then return end
					completed = true
					self.ackReady = true
					self:refreshFooter()
					if self:ownsInput() then self:selectResultAction() end
				end, { nativeDisplay=self.nativeDisplay~=false,appearance=self.appearanceFor and self.appearanceFor(result.petId),skipIntro = skipIntro,
					-- The First Hatch (Onboard "crack"): the player cracks the Bear's starter egg
					crack = result.starter == true and result.petId == "pip" and (function() local ok, on = pcall(function() return require(ReplicatedStorage.Shared.Onboard).on("crack") end); return ok and on == true end)(),
					onPresented = function()
					if self.presentationGeneration == generation and self.shade.Visible
						and self.state.lastHatch and self.state.lastHatch.id == result.id then
						-- One bounded session marker survives X; it never acknowledges a result.
						self.lastPresentedId = result.id
					end
				end })
				self:layout()
			end
		else
			if self.playingId then
				self.presentationGeneration += 1
				self.cinematic:cancel()
			end
			self.playingId, self.ackReady = nil, false
			self:renderBody()
		end
	end
	self:refreshFooter()
	if self.ackRetryNeededToken then self:retryAcknowledgement() end
end

function View:setError(message)
	local status = self.state.status
	-- Feedback can precede its public snapshot. Only explicit acknowledgement
	-- rejection releases the choice; throttle, locks and unknown save/network
	-- failures cannot prove that this session's operation did not commit.
	local rejected = message == "HatchChanged" or message == "InvalidCommand" or message == "UnknownAction"
		or message == "RevisionChanged" or message == "Your hatch progress updated. Try again."
	if rejected then self:revokeIntent() end
	self.pending = self.ackIntent ~= nil or status == "Busy"
	self.errorMessage = message
	self.errorRevision=self.state.revision or 0
	self.note.Text = message or "Earn Stars. Choose an egg for your pet."
	if message == "One moment…" or message == "Finishing your last save…"
		or message == "Finishing your last hatch action…"
		or message == "Retry the previous action while it saves." then self:retryAcknowledgement() end
	self:refreshFooter()
end

function View:retryAcknowledgement()
	local intent = self.ackIntent
	local status = self.state.status
	if not intent or not self.shade.Visible then return end
	self.ackRetryNeededToken = intent.token
	if (status ~= nil and status ~= "Ready") or self.ackRetryScheduledToken == intent.token then return end
	if self.ackRetryCount >= 3 then
		self:revokeIntent()
		self.pending, self.retryAvailable = false, true
		return
	end
	self.ackRetryScheduledToken = intent.token
	task.delay(0.6, function()
		if self.ackRetryScheduledToken ~= intent.token then return end
		self.ackRetryScheduledToken = nil
		local result, currentStatus = self.state.lastHatch, self.state.status
		if not self.shade.Visible or self.ackIntent ~= intent or self.intentToken ~= intent.token
			or not result or result.id ~= intent.id or (currentStatus ~= nil and currentStatus ~= "Ready") then return end
		self.ackRetryCount += 1
		self.ackRetryNeededToken = nil
		-- Only explicit pre-dispatch throttle/lock feedback reaches this path.
		-- Reuse the captured ID/revision; never replay a purchase or roll an egg.
		self.sendCommand("ack", intent.id, intent.sourceRevision)
	end)
end

function View:bumpControllerEpoch()
	self.shade:SetAttribute("ControllerEpoch",(self.shade:GetAttribute("ControllerEpoch")or 0)+1)
end
function View:getControllerFocus()
	if self:isStoreOpen() then return self.store:getControllerFocus() end
	if not self.shade.Visible or self.state.lastHatch~=nil then return nil end
	local back=self.shopBackButton or self.closeButton
	return{root=self.shade,epoch=self.shade:GetAttribute("ControllerEpoch")or 0,
		target=function()
			local column=self.body:FindFirstChild("EggColumn");local row=column and column:FindFirstChild("Recipe_"..self.selected)
			return if row and row.Selectable then row else back
		end,fallback=back}
end
function View:openingFocusTarget()
	if self.state.lastHatch and not self.ackReady then return nil end
	if not self.state.lastHatch and self.shopRoot then
		local column=self.body:FindFirstChild("EggColumn");local row=column and column:FindFirstChild("Recipe_"..self.selected)
		-- Beta 14 D1: the first egg type, unless the napping egg is ready (then its row).
		local nest=self.nestRow
		if nest and nest.Parent==column and nest:GetAttribute("Ready")==true and nest.Selectable then return nest end
		return row or self.shopBackButton
	end
	local target = if self.state.lastHatch then self.meetButton else self.action
	return if target.Interactable then target else self.closeButton
end
function View:open(state)
 if self.onRouteChanged then self.onRouteChanged("open")end
	self:bumpControllerEpoch()
	if not self.shade.Visible then
		self.previousSelection = GuiService.SelectedObject
		self.body.CanvasPosition = Vector2.zero
	end
	self.errorMessage = nil
	local fresh = not self.shade.Visible
	if fresh then self.openSerial = (self.openSerial or 0) + 1 end
	self.shade.Visible = true
	-- Beta 14 D1: the napping egg row's clock, once a second while the screen is up (text only, no relayout).
	if fresh and self.nest then
		self.nestTicker = (self.nestTicker or 0) + 1
		local ticker = self.nestTicker
		task.spawn(function()
			while not self.destroyed and self.nestTicker == ticker and self.shade.Visible do
				task.wait(1)
				if self.nestTicker == ticker and self.shade.Visible then pcall(self.paintNestRow, self) end
			end
		end)
	end
	self:update(state or self.state)
 if not self.state.lastHatch then self:queueSelectedRecipe()end
 -- Beta (62) row 19 (Spencer: "the textures for egg when they hatch should be already loaded in before getting to the
 -- hatch screen!!"): the selected egg's hatch art jumps the queue the moment Hatch eggs opens.
 if fresh and not self.state.lastHatch then pcall(function()require(script.Parent.HatchWarmup).select(self.selected)end)end
 -- Beta 14 B1: a fresh shop open rises on the menus spring (the panel from its fitted spot); never a hatch result or
 -- reveal, never the store page, never a reopen. Springs off (live) or Reduced Motion: nothing, as before.
 if fresh and not self.state.lastHatch and not self:isStoreOpen() and self.shopPanel and self.shopRoot and self.shopRoot.Visible then
  Kit.arrive(self.shopPanel, self.shopPanel.Position)
 end
	if self:ownsInput() and string.match(UserInputService:GetLastInputType().Name, "^Gamepad") then
		GuiService.SelectedObject = self:openingFocusTarget()
	end
end

function View:close(reason, choice)
	require(script.Parent.ConfirmDialog).cancelFor(self) -- a "need more Stars" card this view raised
	-- Beta (62) code review: the every-piece sheet has its own ScreenGui now; it never outlives Hatch eggs
	pcall(function()require(script.Parent.NamePiecesSheet).close()end)
	if self:isStoreOpen() then
		-- Back or X leaves the store page first; every other reason closes both.
		if reason == nil or reason == "close" then self.store:close("back"); return end
		self.store:close("forced")
	end
	self.storeReturn = nil
	if self.shade.Visible then self:bumpControllerEpoch()end
	if not self.shade.Visible then return end
 self:closePicks();self.rackNote=nil;self.nameNote=nil
 if self.onRouteChanged then self.onRouteChanged("close",reason)end
 if (reason==nil or reason=="close"or reason=="earn")and self.onAccepted then self.onAccepted(if reason=="earn"then "confirm"else "back")end
	self:revokeIntent()
	self.presentationGeneration += 1
	self.shade.Visible = false
	self:syncEggClock()
	self:syncShopShade()
	if self.revealBackdrop then self.revealBackdrop.Visible = false end
	self.legendToken = nil
	if self.legendLine then self.legendLine.Visible = false end
	self.cinematic:cancel()
	self:restoreRevealParent()
	self.revealHost.Visible = false
	self.playingId, self.ackReady, self.pending, self.retryAvailable = nil, false, false, false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(self.shade) then
		GuiService.SelectedObject = if require(script.Parent.DeckKit).focusable(self.previousSelection) then self.previousSelection else nil
	end
	if self.onClosed then self.onClosed(reason or "close", choice) end
end

return View
