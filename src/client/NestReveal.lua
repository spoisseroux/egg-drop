-- The napping egg's hatch on the machine's reveal stage (beta 46 note 9; DIAGNOSIS 9). Spencer: "i got a pom beanie from
-- the napping egg, i think it should have a hatch animation and show what we got, like the ui animation like when using
-- the egg machine, and show what we got, even if its just stars, every time".
-- NestClient plays the egg's own crack in the nest (its rock and pop; no machine crank: the egg hatches where it naps),
-- then calls show(receipt, deps) at the pop. That turns the server's receipt ({egg, kind, item, stars, pet}, NestHost) into
-- a GiftStage record and opens the full-screen stage (HueItemReveal -> HatchCinematic -> HatchItemStage). GiftStage has
-- the words and the art per gift (Stage.result and Stage.words, "nest"); this file only builds the record and the options.
-- deps: gui (PlayerGui) or show(record, options) (a stand-in for GiftStage.show), itemName (the gift's name, NestClient's),
--   petName(petId), appearance(petId) -> the pet's look (init's nurseryView.appearanceFor; the hat is drawn on it),
--   playToy(petId, toyId) (a toy's "Play!"), audio (BoardAudio, the stage's sounds), reduced(), closed() (the stage is
--   gone, every way it goes; never called when show answers false: the caller's fallback runs then).
-- Pure parts first (spec: NestReveal.spec); GiftStage and RackShop are required only when it shows.
local UICopy=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("UICopy"))
local Reveal={}
Reveal.Items=table.freeze({hat=true,neck=true,toy=true,charm=true})

local function count(n)return type(n)=="number"and n==n and n>=1 and n%1==0 and n~=math.huge end

-- Pure: the stage record for a claim receipt, or nil (nothing to show). An item egg (hat, neck piece, toy, the Nest
-- Charm) keeps its Stars on the record (the "+N Stars too" line); a Stars egg, or a receipt whose item is missing but
-- that paid Stars, is a Stars reveal.
function Reveal.record(receipt)
	if type(receipt)~="table"then return nil end
	local stars=if count(receipt.stars)then receipt.stars else 0
	local pet=if type(receipt.pet)=="string"and receipt.pet~=""then receipt.pet else nil
	local egg=if count(receipt.egg)then tostring(receipt.egg)else nil
	local kind,item=receipt.kind,receipt.item
	if Reveal.Items[kind]and type(item)=="string"and item~=""and #item<=64 then
		return {kind="nest",gift=kind,id="nest:"..(egg or kind..":"..item),item=item,stars=stars,pet=pet}
	end
	if stars>0 then return {kind="nest",gift="stars",id="nest:"..(egg or "stars:"..stars),item="stars",stars=stars,pet=pet}end
	return nil
end

-- Pure: the stage's options for a record (GiftStage's: text, pet, petId, itemName, wearAppearance, rarity, act, closed,
-- audio, reduced). deps as show's; wearing(appearance, petId, itemId) is RackShop.wearing (passed in by show).
function Reveal.options(record,deps,wearing)
	deps=deps or {}
	local pet=nil
	if record.pet and deps.petName then
		local ok,name=pcall(deps.petName,record.pet)
		if ok and type(name)=="string"and name~=""then pet=name end
	end
	pet=pet or UICopy.get("nestReveal.yourPet")
	local reduced=deps.reduced or function()return false end
	local o={text=function(key,vars)vars=vars or {};if vars.pet==nil then vars.pet=pet end;return UICopy.get(key,vars)end,
		pet=pet,petId=record.pet,itemName=deps.itemName,rarity="common",audio=deps.audio,reduceEffects=reduced,reduced=reduced,
		shell="nest", -- Spencer 2026-12-03: the hatch wears the Bonus Egg's own shell (HatchWarmup.hatchShell)
		closed=function()if deps.closed then pcall(deps.closed)end end}
	if record.gift=="hat"or record.gift=="neck"then
		-- the item on the pet (the server wore it at the claim); RackShop.wearing draws it on the base look, only it (beta 49 note 3)
		local base=nil
		if deps.appearance and record.pet then
			local ok,look=pcall(deps.appearance,record.pet)
			if ok and type(look)=="table"then base=look end
		end
		o.wearAppearance=if wearing then wearing(base or {},record.pet,record.item)else base or {}
	elseif record.gift=="toy"then
		o.act=function()if deps.playToy and record.pet then deps.playToy(record.pet,record.item)end end
	end
	return o
end

-- Open the stage for a claim receipt. -> true when it opened (deps.closed comes later, once); false: nothing is up and
-- closed is never called (NestClient shows its rail toast and "+N" instead).
function Reveal.show(receipt,deps)
	local record=Reveal.record(receipt)
	if not record then return false end
	local wearing=nil
	if record.gift=="hat"or record.gift=="neck"then
		local ok,Rack=pcall(require,script.Parent:WaitForChild("RackShop"))
		if ok and type(Rack)=="table"then wearing=Rack.wearing end
	end
	local options=Reveal.options(record,deps,wearing)
	if deps.show then return deps.show(record,options)==true end
	if typeof(deps.gui)~="Instance"then return false end
	return require(script.Parent:WaitForChild("GiftStage")).show(deps.gui,record,options)==true
end

return Reveal
