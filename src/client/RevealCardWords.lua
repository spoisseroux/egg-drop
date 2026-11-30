-- The words on the reveal card for the stages that used to show the odds tray (beta (62) row 8; Spencer: "make the name
-- piece hatch screen consistent with the other ones, the formatting is a bit different, and we should not be guaranteed
-- to get a new piece every time"). The Names and Snack reveals now use the item reveals' card (HatchItemStage
-- options.cardLayout): a tag pill, the title, one line, the chips (the won row's odds, the egg, and "+N more" where the
-- host can show every piece), the close and NEW! inside it. Pure: no instances, spec-checked offline (Beta62Reveal).
--   Words.oddsChip(tier, odds, wonId) -> "Rare · 6%" ("" when the won row is not in the odds)
--   Words.moreCount(odds, wonId)      -> how many other pieces the egg holds (the "+N more" chip)
--   Words.oneLine(description, pity)  -> the card's line: the host's description, else the pity line and its note
--   Words.dup(receipt)                -> dup, refund: a Names Egg roll of a piece already owned (the server lane's
--                                        receipt.dup and receipt.refund; works with or without those fields; beta
--                                        (63) row 8: refund is 0 on every new receipt and never shown)
--   Words.rarity(receipt)             -> the piece's rarity (the receipt's, else NameCatalog's), or nil
--   Words.names(receipt)              -> {name, effect, sticker, detail (the chip), rarity, tier (the stage's), fresh,
--                                        dup, refund}
local Shared=game:GetService("ReplicatedStorage").Shared
local Copy=require(Shared.UICopy)
local Names=require(Shared.NameCatalog)
local Words={}

local function rows(odds)return if type(odds)=="table"and type(odds.rows)=="table"then odds.rows else {}end
local function counted(row)return type(row)=="table"and not row.info and row.value~=nil and row.value~=""end

function Words.oddsChip(tier,odds,wonId)
	if wonId==nil then return ""end
	for _,row in ipairs(rows(odds))do
		if counted(row)and row.id==wonId then
			local key="hatch.reveal.chip."..(if tier=="Common"or tier=="Uncommon"or tier=="Rare"then tier else "Neutral")
			return Copy.get(key,{value=tostring(row.value)})
		end
	end
	return ""
end

function Words.moreCount(odds,wonId)
	local n=0
	for _,row in ipairs(rows(odds))do if counted(row)and row.id~=wonId then n+=1 end end
	return n
end

function Words.oneLine(description,pity)
	if type(description)=="string"and description~=""then return description end
	if type(pity)~="table"then return ""end
	local line=if type(pity.line)=="string"then pity.line else ""
	local sub=if type(pity.sub)=="string"then pity.sub else ""
	if line~=""and sub~=""then return Copy.get("hatch.result.lineJoin",{line=line,sub=sub})end
	return if line~=""then line else sub
end

-- Guarded: the fields may be missing (an older server), a string or a number.
function Words.dup(receipt)
	if type(receipt)~="table"then return false,0 end
	local dup=receipt.dup==true or receipt.duplicate==true
	local refund=tonumber(receipt.refund)
	refund=if refund and refund==refund and refund>0 then math.floor(refund)else 0
	return dup,refund
end

-- The rolled piece's rarity: the receipt's (the server's, as it rolled), else the catalogue's; nil for none.
local Rarities={common=true,uncommon=true,rare=true,epic=true}
function Words.rarity(receipt)
	if type(receipt)~="table"then return nil end
	if type(receipt.rarity)=="string"and Rarities[receipt.rarity]then return receipt.rarity end
	return Names.rarity(receipt.piece)
end
-- The stage tier a rarity plays as (HatchRarityCue's: epic plays as Rare, like the Outfit Egg's epic picks).
Words.Tier=table.freeze({common="Common",uncommon="Uncommon",rare="Rare",epic="Rare"})

-- Beta (63) row 8 (Spencer: "repeats with no refunds" / "and rarities for names too"): a repeat's line is just
-- "Already yours!" (no Stars back; an old receipt's refund is not shown either), the tag names the rarity ("RARE NAME
-- PIECE"), and the chip is the rarity and the piece's chance ("Rare · 1.2%", as the Outfit Egg's reveal; a restricted
-- player's fixed piece, which never rolled, shows the rarity alone).
function Words.names(receipt)
	receipt=if type(receipt)=="table"then receipt else {}
	local dup,refund=Words.dup(receipt)
	local rarity=Words.rarity(receipt)
	local effect=if dup then Copy.get("names.reveal.dup")else Copy.get("names.reveal.line")
	local sticker=if rarity then Copy.get("names.reveal.stickerTier."..rarity)
		else Copy.get(if dup then "names.reveal.stickerDup"else "names.reveal.sticker")
	local detail=""
	if rarity then
		local word=Copy.get("rack.rarity."..rarity)
		local chance=if receipt.mode~="f"then Names.chanceText(receipt.piece)else nil
		detail=if chance then Copy.get("rack.reveal.detail",{rarity=word,percent=chance})else word
	end
	return {name=Names.text(receipt.piece)or "?",effect=effect,sticker=sticker,detail=detail,rarity=rarity,
		tier=if rarity then Words.Tier[rarity]else "Neutral",fresh=not dup,dup=dup,refund=refund}
end

return table.freeze(Words)
