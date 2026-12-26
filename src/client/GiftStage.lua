-- The free egg's reveal on the regular full-screen hatch stage (beta 42 note 5: "why arent we using the regular hatch
-- screen when doing the free egg hatch? ... just use the fullscreen regular egg hatch anim/screen"; DIAGNOSIS A5;
-- Onboard "gifts"). The paid Paint Egg's path, unchanged: HueItemReveal -> HatchCinematic -> HatchItemStage (the lid,
-- the iris, the burst, the tier's well, the name and its line), in its own full-screen ScreenGui. The Toy gift is the
-- Toy Egg's own reveal (the same adapter, recipe "toy", RewardItemArt). The Snack gift already plays the Stat Egg's
-- reveal (SnackHost), so it never comes here.
-- What makes it the gift: the stage's sticker reads "A gift from {pet}!" (in place of the tier word), the line under the
-- name is the gift's own odds ("Each colour: 1 in 4"), and the two keys are the card's: "Paint {pet}!" (or "Play!") and
-- "Later" (the corner x is Later too). No odds tray, no Hatch another, no price.
-- The callbacks are GiftReveal's, unchanged, so init's present() wires both the same way: act(record) at the primary
-- press (lesson A's hand-off), then, once the stage's iris has shut, landed(record) (a primary only), seen(record) and
-- closed() (the machine's camera back, GiftChain's reveal phase over). Each runs once. A stage that is torn down any
-- other way (replaced, its gui gone) before a choice still calls closed() (never seen(): it replays on the next join);
-- after a choice (a key pressed, its iris still shutting) it finishes as chosen: landed, seen, closed. closed(how) says
-- "replaced" when a newer gift's stage is taking over (that stage's shot owns the camera: closed must not hand it back
-- or open the pet screen), "lost" when its gui went, nil otherwise.
-- show(playerGui, record, options) -> true when the stage opened; false (nothing left behind): the caller shows
-- GiftReveal, the fallback card. options = GiftReveal's (text, pet, petId, itemName, poolSize, deeper, act, landed,
-- seen, closed, reduced) plus audio (BoardAudio, the cinematic's sounds) and reduceEffects.
-- Pure parts first (spec-checked: GiftStage.spec); the services and the stage are required only when it shows.
local Stage={}
Stage.IrisShut=.30     -- s after a key: HatchItemStage's iris is shut (Stage.leaveSample), the callbacks run under it
Stage.ReducedShut=.15
Stage.Teardown=.70     -- s after a key: the stage has left (LeaveTime .56), its gui goes
Stage.DisplayOrder=40  -- GiftReveal's card's
Stage.Action="EggDropGiftStage"
-- Beta 46 (Spencer on shot-79) and beta 49 note 3 (Spencer: "it needs to show the outfit item won from the egg first,
-- by itself, and then put it on the pet; only that outfit item won on the base mesh of the pet"): every wearable reveal
-- (the Outfit Egg, the Outfit gift, the napping egg's hat) shows the won item by itself first, then it flies onto the
-- pet in its base look wearing only it (RackShop.wearing), and pops on (WearReveal's clock, HatchDisplayItem draws
-- it); the name, sticker and keys wait for it (wearDelay: the stage's textDelay), and a tap until then skips to the pet
-- wearing it (skipUntil). A soft pop sound (PopCue, BoardAudio's equip pop voice) plays as it lands. Reduced Motion:
-- the item alone, a short cross-fade to the pet wearing it, then the words.
local Wear=require(script.Parent.WearReveal)
-- Pure: a wearable's words wait and its end, on a tier's clock T (HatchRarityCue.timing(tier, "item", reduced)) whose
-- plain burst is baseBurst (HatchRarityCue.Base.burst). -> delay after T.ready, the age the pet is dressed.
function Stage.wearDelay(T,baseBurst,reduced)
	local shift=if reduced then 0 else(T.burst-baseBurst)
	return Wear.textDelay(T.ready,shift,reduced),Wear.endAt(shift,reduced)
end
Stage.PopCue=table.freeze({name="egg_select",speed=1.3,volume=.55})
local current=nil -- the open stage's entry

function Stage.isOpen()return current~=nil end
-- Clip director v1 (/clip stop, a take's end): the open stage, as a token (nil: none), and its close. dismiss(token)
-- closes only that stage (a newer real reveal is left alone; nil closes whatever is open): torn down as a lost gui, so
-- its closed() runs (never seen()). -> true when it closed one.
function Stage.openToken()return current end
function Stage.dismiss(token)
	local entry=current
	if not entry or(token~=nil and token~=entry)then return false end
	entry.lose("lost")
	return true
end
-- The daily rack (ROTATION-BRIEF 3 and 4, switch daily_rack): two wearable records play here too, on the Customization
-- Egg's shell (the machine drops it as "Hue") with the pet wearing the item (HatchDisplayItem's wearable pet, tier from
-- its rarity): `outfit` (the Outfit gift: worn by the server already, one key "So cute!") and `rack` (a paid Outfit Egg
-- from RackShop: the sticker is its rarity, the line its odds, keys "Wear it!" and "Later"). options.wearAppearance is the
-- pet's look with the item on; options.rarity the item's.
Stage.Wearables=table.freeze({outfit=true,rack=true})
-- Beta 46 note 9 (Spencer: "i got a pom beanie from the napping egg, i think it should have a hatch animation and show
-- what we got, like the ui animation like when using the egg machine ... even if its just stars, every time"): the
-- napping egg's hatch plays here too (NestReveal builds the record: {kind = "nest", gift = hat | neck | toy | charm |
-- stars, id, item, stars, pet}). A hat or neck piece is on the pet already (the server wears it): the pet wearing it,
-- one key "So cute!". A toy: the Toy Egg's reveal, "Play!" and "Later". The Nest Charm and Stars have no 3D model: flat
-- art (HatchDisplayItem.nestArt) on the Customization shell; Stars get a big "+N", a gold burst and the "Stars!" sticker.
-- The sticker on the others says where it came from; the line under the name is "+N Stars too" when the egg paid both.
Stage.NestGifts=table.freeze({hat="wear",neck="wear",toy="toy",charm="charm",stars="stars"})
Stage.Nest=table.freeze({
	wear=table.freeze({description="nestReveal.wear.description",primary="nestReveal.wear.ok"}),
	toy=table.freeze({description="nestReveal.toy.description",primary="nestReveal.toy.play",secondary="nestReveal.later"}),
	charm=table.freeze({description="nestReveal.charm.description",primary="nestReveal.charm.ok"}),
	stars=table.freeze({description="nestReveal.stars.description",primary="nestReveal.stars.ok"})})
local function count(n)return if type(n)=="number"and n==n and n>=1 and n%1==0 and n~=math.huge then n else nil end
-- Pure: the hatch result the stage plays for a gift record, and its recipe ("hue" | "toy"); nil for any other gift.
function Stage.result(record,options)
	if type(record)~="table"or type(record.item)~="string"or record.item==""then return nil end
	local id="gift:"..(if record.id~=nil then tostring(record.id)else tostring(record.kind)..":"..record.item)
	if record.kind=="nest"then
		local gift=Stage.NestGifts[record.gift]
		if gift=="wear"then
			options=options or {}
			return {id=id,itemId=record.item,wearableId=record.item,wearPet=record.pet or options.petId,
				wearAppearance=options.wearAppearance,rarity="common"},"hue"
		elseif gift=="toy"then return {id=id,toyId=record.item},"toy"
		elseif gift=="charm"then return {id=id,itemId="nest_charm",nestCharm=record.item},"hue"
		elseif gift=="stars"and count(record.stars)then return {id=id,itemId="nest_stars",starsAmount=record.stars},"hue"end
		return nil
	end
	if record.kind=="paint"then return {id=id,itemId=record.item},"hue"end
	if record.kind=="toy"then return {id=id,toyId=record.item},"toy"end
	if Stage.Wearables[record.kind]then
		options=options or {}
		return {id=id,itemId=record.item,wearableId=record.item,wearPet=record.pet or options.petId,
			wearAppearance=options.wearAppearance,rarity=record.rarity or options.rarity or "common"},"hue"
	end
	-- Rotation slice 2 (ROTATION-2-BRIEF 1, 2): a Toy Colour Egg pick is the Toy Egg's reveal of its toy in that colour
	-- (HatchDisplayItem draws result.toySkin); a Deck Egg pick plays on the Customization shell with its 2D art (the
	-- plate on the handheld, or the five balls: options.resultBuilder, RackArt). Keys "Use it!" and "Later".
	if record.kind=="rackToy"and type(record.toy)=="string"then
		return {id=id,toyId=record.toy,toySkin=record.item,rarity=record.rarity or "common"},"toy"
	end
	if record.kind=="rackDeck"then
		return {id=id,itemId=record.item,deckItem=record.item,deckKind=record.deckKind,rarity=record.rarity or "common"},"hue"
	end
	-- The colour system's Paint Egg (RackShop.stageRecord kind "rackPaint"): a colour or finish is the pet in its base
	-- look wearing it (HatchDisplayItem's paintLook); an egg charm is its capsule, as the old Paint Egg showed it.
	if record.kind=="rackPaint"then
		options=options or {}
		if record.paintKind=="charm"then return {id=id,itemId=record.item,rarity=record.rarity or "epic"},"hue"end
		return {id=id,paintItem=record.item,paintLook=options.paintAppearance,wearPet=record.pet or options.petId,
			rarity=record.rarity or "common"},"hue"
	end
	return nil
end
-- 2026-12-02 (Spencer: "Three of the eggs have the same texture"): the hatching egg wears its own egg's shell. A rack
-- pick says which egg it came from (options.shell, RackShop's egg id: outfit, toycolour, deck, toy, paint); the Outfit
-- gift is the Outfit Egg's. HatchWarmup.shellOf keeps the borrowed shell until EggModels has the egg's own. Nil: the
-- recipe's shell ("hue" / "toy"), as before.
Stage.Shells=table.freeze({outfit="outfit",rack="outfit"})
function Stage.shell(record,options)
	local want=(type(options)=="table"and type(options.shell)=="string"and options.shell)
		or(type(record)=="table"and Stage.Shells[record.kind])or nil
	if not want then return nil end
	local ok,shell=pcall(function()local W=require(script.Parent:WaitForChild("HatchWarmup"));return if want=="nest"then W.hatchShell(want)else W.shellOf(want)end)
	return if ok and type(shell)=="string"then shell else nil
end
-- Pure: does the record grant the player something they did not own (LOOK-REVEAL: the card's NEW! sticker, first time
-- owned only)? Every gift and pick record does: the rack eggs pick only unowned items (RackState and PaintRackState
-- refuse AlreadyOwned), the napping egg pays Stars in place of an item the pet owns (NestState.resolve: kind "stars"),
-- the Nest Charm comes once (the seventh egg), and the onboarding gifts are a fresh save's first. Stars are never new;
-- a record that says it was owned (`owned`, `duplicate`) never is.
function Stage.isNew(record)
	if type(record)~="table"or record.owned==true or record.duplicate==true then return false end
	if record.kind=="nest"then return record.gift~="stars"and Stage.NestGifts[record.gift]~=nil end
	return Stage.result(record)~=nil
end
Stage.Picks=table.freeze({rack={description="rack.reveal.description",primary="rack.reveal.wear"},
	rackToy={description="rack.toy.description",primary="rack.toy.use"},rackDeck={description="rack.deck.description",primary="rack.deck.use"},
	rackPaint={description="colours.reveal.description",primary="colours.reveal.use"}})
-- The rarities a rack pick's words know (slice R1: Glimmer joins; anything else reads as legendary).
Stage.Rarities=table.freeze({common=true,uncommon=true,rare=true,epic=true,legendary=true,glimmer=true})
-- Pure: the stage's words. -> {sticker, name, detail, primary, secondary (nil: one key), description?, fresh (the NEW!
-- sticker), egg? (options.eggName: the card's egg pill)}
function Stage.words(record,options)
	local text=options.text
	local w={sticker=text("onbGift.card.from",{pet=options.pet}),secondary=text("onbGift.card.later"),fresh=Stage.isNew(record)and options.deeper~=true, -- review: a "Deeper" pot is owned
		egg=if type(options.eggName)=="string"and options.eggName~=""then options.eggName else nil}
	if record.kind=="nest"then
		local gift=Stage.NestGifts[record.gift]or "stars"
		local keys=Stage.Nest[gift]
		local stars=count(record.stars)
		if gift=="stars"then
			w.sticker=text("nestReveal.sticker.stars")
			w.name=text("nestReveal.stars.name",{count=stars or 0})
			w.detail=text("nestReveal.stars.detail")
		else
			w.sticker=text("nestReveal.sticker.gift")
			w.name=options.itemName or record.item
			w.detail=if stars then text("nestReveal.plusStars",{count=stars})else text("nestReveal.keep")
		end
		w.description=text(keys.description,{pet=options.pet})
		w.primary=text(keys.primary)
		w.secondary=if keys.secondary then text(keys.secondary)else nil
	elseif record.kind=="outfit"then
		w.name=options.itemName or record.item
		w.detail=text("rack.gift.per")
		w.description=text("rack.gift.description")
		w.primary=text("rack.gift.cute")
		w.secondary=nil
	elseif Stage.Picks[record.kind]then
		local rarity=if type(record.rarity)=="string"then record.rarity else "common"
		-- slice R1 (architect row 4): a rarity this build does not know reads as legendary (Sparkle)
		if not Stage.Rarities[rarity]then rarity="legendary"end
		local keys=Stage.Picks[record.kind]
		w.sticker=text("rack.sticker."..rarity)
		w.name=options.itemName or record.item
		w.detail=options.detail or text("rack.rarity."..rarity)
		w.description=text(if rarity=="glimmer"then "colours.glimmer.description"else keys.description)
		w.primary=text(keys.primary)
		w.secondary=text("rack.reveal.later")
	elseif record.kind=="paint"then
		local name=options.itemName or record.item
		w.name=if options.deeper then text("onbGift.card.deeper",{name=name})else text("onbGift.card.pot",{name=name})
		w.detail=text("onbGift.card.potOdds")
		w.primary=text("onbGift.card.paint",{pet=options.pet})
	else
		w.name=options.itemName or record.item
		w.detail=text("onbGift.card.toyOdds",{count=options.poolSize or 1})
		w.primary=text("onbGift.card.play")
	end
	return w
end
-- Pure: one choice, the callbacks once and in order. leave(acted) dismisses the stage and later calls f.finish().
--   f.choose(acted)   the primary (true) or Later / x (false); a second choice is ignored. -> true when taken
--   f.finish(how)     the stage is gone: nil (after a choice: landed if acted, seen, closed), "lost" (closed only)
--   f.lose(why)       torn down early ("replaced" | "lost"): chosen, it finishes as chosen; unchosen, closed only.
--                     closed hears `why` either way
function Stage.flow(record,options,leave)
	local f={chosen=nil,done=false}
	local function call(name,...)
		local fn=options[name]
		if fn then local ok,problem=pcall(fn,...);if not ok then warn("[GiftStage] "..name..": "..tostring(problem))end end
	end
	function f.choose(acted)
		if f.chosen~=nil or f.done then return false end
		f.chosen=acted==true
		if f.chosen then call("act",record)end
		leave(f.chosen)
		return true
	end
	local function finish(how,why)
		if f.done then return end
		f.done=true
		if how=="lost"or f.chosen==nil then call("closed",why);return end
		if f.chosen then call("landed",record)end
		call("seen",record)
		call("closed",why)
	end
	function f.finish(how)finish(how,if how=="lost"then "lost"else nil)end
	-- Code review (beta 43): a press already chosen is never thrown away by a newer gift within the iris's .3 s
	function f.lose(why)
		why=if why=="replaced"then "replaced"else "lost"
		finish(if f.chosen~=nil then nil else "lost",why)
	end
	return f
end

-- ── The stage ─────────────────────────────────────────────────────────────────────────────────────────────────────
local function node(class,parent,props)
	local n=Instance.new(class)
	for k,v in pairs(props)do n[k]=v end
	n.Parent=parent
	return n
end
-- The Pal Egg's new pal ("rackPal", from RackShop) is a pet's hatch, not an item's: PalReveal draws it, as this module's
-- open stage (isOpen, openToken and dismiss are the same; closed() once, always).
local function showPal(playerGui,record,options)
	if typeof(playerGui)~="Instance"then return false end
	if current then current.lose("replaced")end
	local entry=require(script.Parent:WaitForChild("PalReveal")).open(playerGui,record,options,function(gone)if current==gone then current=nil end end)
	current=entry
	return entry~=nil
end
function Stage.show(playerGui,record,options)
	if type(record)=="table"and record.kind=="rackPal"then return showPal(playerGui,record,options or {})end
	local result,recipe=Stage.result(record,options)
	if not result or typeof(playerGui)~="Instance"then return false end
	if current then current.lose("replaced")end -- the old one finishes first (chosen or not), then this one takes over
	local entry={rarity=options.rarity,recordId=record.id} -- Clip director v2 reads them (its armed take)
	local gui,reveal,unregisterCursor,popWatch
	-- the card has settled (its keys answer) and its gui is still up: Clip director v2
	function entry.settled()local s=reveal and reveal.stage;return s~=nil and s:inputOpen()==true end
	function entry.up()return gui~=nil and gui.Parent~=nil end
	local photo=nil -- slice R1: the Photo pill (RarePhoto), when options.photo offers it
	local ContextActionService=game:GetService("ContextActionService")
	local function reduced()return options.reduced~=nil and options.reduced()==true end
	local function teardown()
		pcall(function()ContextActionService:UnbindAction(Stage.Action)end)
		if popWatch then popWatch:Disconnect();popWatch=nil end
		if photo then pcall(photo.destroy);photo=nil end
		if unregisterCursor then pcall(unregisterCursor);unregisterCursor=nil end
		if reveal then pcall(reveal.destroy,reveal);reveal=nil end
		if gui then gui:Destroy();gui=nil end
	end
	local flow
	local function leave()
		pcall(function()ContextActionService:UnbindAction(Stage.Action)end)
		-- the stage leaves by its iris and lid (HatchItemStage:dismiss); the callbacks run once the iris is shut, so the
		-- camera's hand-back and the pet screen happen under it
		if reveal then pcall(reveal.clear,reveal)end
		task.delay(if reduced()then Stage.ReducedShut else Stage.IrisShut,function()
			if current==entry then current=nil end
			flow.finish()
		end)
		task.delay(Stage.Teardown,teardown)
	end
	flow=Stage.flow(record,options,leave)
	entry.flow=flow
	-- replaced by a newer gift ("replaced"), or its gui gone ("lost"): unchosen, closed (the chain) and never seen;
	-- chosen, finished as chosen. The iris's delayed finish is then nothing (done).
	function entry.lose(why)
		if current==entry then current=nil end
		teardown()
		flow.lose(why)
	end
	local words=Stage.words(record,options)
	local function wearClock(tier,r,c)
		local Rarity=require(script.Parent:WaitForChild("HatchRarityCue"))
		-- c: the stage's own clock (HatchItemStage.clockOf, captured as it opened)
		return Stage.wearDelay(Rarity.timing(tier,"item",r==true,c and c.streak),Rarity.Base.burst,r==true)
	end
	local ok,problem=pcall(function()
		local ItemReveal=require(script.Parent:WaitForChild("HueItemReveal"))
		gui=node("ScreenGui",playerGui,{Name="EggDropGiftStage",ResetOnSpawn=false,IgnoreGuiInset=true,ScreenInsets=Enum.ScreenInsets.None,
			DisplayOrder=Stage.DisplayOrder,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
		local host=node("Frame",gui,{Name="StageHost",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=2})
		-- the cinematic's own frame, under the stage (its scene is borrowed by the stage, which covers it and takes the taps)
		local art=node("Frame",gui,{Name="GiftArt",BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
			Size=UDim2.fromOffset(140,140),ZIndex=1})
		local function owns()return current==entry and gui~=nil and gui.Parent~=nil and gui.Enabled end
		local builder=nil
		if recipe=="toy"then
			local ItemArt=require(script.Parent:WaitForChild("RewardItemArt"))
			builder=function(parent,r,position,size,z)return ItemArt.create(parent,r,position,size,z)end
		elseif result.wearableId then
			-- the 2D fallback (the native 3D pet is HatchDisplayItem's): the pet wearing it in a still viewport
			builder=function(parent,r,position,size,z)
				local Pets=require(game:GetService("ReplicatedStorage").Shared.PetCatalog)
				local entry=require(script.Parent:WaitForChild("CardPreviewCache")).buildPet(Pets.byId[r.wearPet or "pip"],r.wearAppearance,.9)
				if not entry then return nil end
				entry.viewport.Position,entry.viewport.Size,entry.viewport.ZIndex=position,size,z
				entry.viewport.Parent=parent
				return entry.viewport
			end
		elseif result.paintLook then
			-- the colour system's Paint Egg: the 2D fallback is the pet in its new colour or finish in a still viewport
			builder=function(parent,r,position,size,z)
				local Pets=require(game:GetService("ReplicatedStorage").Shared.PetCatalog)
				local entry=require(script.Parent:WaitForChild("CardPreviewCache")).buildPet(Pets.byId[r.wearPet or "pip"],r.paintLook,.9)
				if not entry then return nil end
				entry.viewport.Position,entry.viewport.Size,entry.viewport.ZIndex=position,size,z
				entry.viewport.Parent=parent
				return entry.viewport
			end
		elseif result.starsAmount or result.nestCharm then
			-- the napping egg's Stars or charm (beta 46 note 9): flat art, the same on the native stage and the 2D fallback
			-- Fable STARS-REVEAL (2026-12-03): the live reveal's audio and Reduced Motion; its cues play once per reveal
			local live={audio=options.audio,reduced=reduced}
			builder=function(parent,r,position,size,z)
				local art=require(script.Parent:WaitForChild("HatchDisplayItem")).nestArt(parent,r,position,size,z,live)
				live={audio=options.audio,reduced=reduced,muted=true}
				return art
			end
		elseif type(options.resultBuilder)=="function"then
			-- a Deck Egg pick: its flat art (RackArt), given by RackShop.mount
			builder=options.resultBuilder
		end
		reveal=ItemReveal.new(art,{audio=options.audio,reduceEffects=options.reduceEffects or reduced,recipeId=recipe,shell=Stage.shell(record,options),resultBuilder=builder,owns=owns})
		reveal.options.stage={parent=host,owns=owns,zIndex=20,
			name=function()return words.name end,detail=function()return words.detail end,sticker=function()return words.sticker end,
			description=if words.description then function()return words.description end else nil,
			fresh=function()return words.fresh end,egg=if words.egg then function()return words.egg end else nil,
			actions=function()
				local list={}
				if words.secondary then table.insert(list,{text=words.secondary,primary=false,act=function()flow.choose(false)end})end
				table.insert(list,{text=words.primary,primary=true,act=function()flow.choose(true)end})
				return list
			end,
			close=function()flow.choose(false)end,gone=function()end,
			textDelay=if result.wearableId then function(tier,r)return(wearClock(tier,r))end else nil,
			skipUntil=if result.wearableId then function(tier,r)local _,at=wearClock(tier,r);return at end else nil}
		current=entry
		reveal:show(result,true)
		if not reveal.stage then error("the stage did not open")end
		-- the new outfit landing on the pet (HatchDisplayItem counts pops) plays the soft pop once
		if result.wearableId and options.audio then
			local heard=0
			popWatch=game:GetService("RunService").RenderStepped:Connect(function()
				local scene=reveal and reveal.cinematic and reveal.cinematic.nativeScene
				local pops=scene and scene.item and scene.item.pops or 0
				if pops>heard then
					heard=pops
					if not reduced()then local P=Stage.PopCue;pcall(options.audio.play,options.audio,P.name,P.speed,P.volume)end
				end
			end)
		end
		gui:SetAttribute("GiftKind",record.kind);gui:SetAttribute("GiftItem",record.item)
		-- Slice R1 (rare_hatch_share): the Photo pill over the card's primary key, after an Epic, Sparkle or Glimmer pick.
		-- Anything failing here leaves the card exactly as it was.
		if type(options.photo)=="table"then
			local okPhoto,attached=pcall(function()
				return require(script.Parent.RarePhoto).attach({gui=gui,host=host,art=art,audio=options.audio,
					primary=function()local s=reveal and reveal.stage;local b=s and s.buttons and s.buttons[2];return b and b.node end},options.photo)
			end)
			if okPhoto then photo=attached else warn("[GiftStage] photo: "..tostring(attached))end
		end
		unregisterCursor=require(script.Parent:WaitForChild("ModalCursor")).register(entry,function()return current==entry end)
		-- keys: A / Enter the primary, B / Esc Later, once the card has settled; before that they skip (the stage's rule)
		ContextActionService:BindActionAtPriority(Stage.Action,function(_,state,input)
			if current~=entry or game:GetService("GuiService").MenuIsOpen then return Enum.ContextActionResult.Pass end
			if state~=Enum.UserInputState.Begin then return Enum.ContextActionResult.Sink end
			local k=input.KeyCode
			local stage=reveal and reveal.stage
			local settled=stage~=nil and stage:inputOpen()
			local primary=k==Enum.KeyCode.ButtonA or k==Enum.KeyCode.Return or k==Enum.KeyCode.KeypadEnter or k==Enum.KeyCode.Space
			if not settled then if reveal then reveal:skip()end;return Enum.ContextActionResult.Sink end
			if reveal and reveal:consumeSkipInput()then return Enum.ContextActionResult.Sink end
			flow.choose(primary)
			return Enum.ContextActionResult.Sink
		end,false,Enum.ContextActionPriority.High.Value+830,Enum.KeyCode.ButtonA,Enum.KeyCode.ButtonB,Enum.KeyCode.Return,
			Enum.KeyCode.KeypadEnter,Enum.KeyCode.Space,Enum.KeyCode.Escape,Enum.KeyCode.Backspace)
		gui.AncestryChanged:Connect(function()
			if gui and gui.Parent==nil and current==entry then entry.lose("lost")end
		end)
	end)
	if not ok then
		warn("[GiftStage] not opened (the gift card instead): "..tostring(problem))
		if current==entry then current=nil end
		flow.done=true -- the fallback card owns the callbacks now
		teardown()
		return false
	end
	return true
end
return Stage
