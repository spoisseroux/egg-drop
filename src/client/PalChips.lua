-- Pet slots part A on the client, the pure rules (batch 2 lane A; PLAN-2 "Pet slots part A"; FABLE-BRIEFS-2 7.1). Used by
-- CompanionsHub (Hub.pals, Hub.chip, Hub.canGoodbye); kept apart so the PalServer spec loads them without the screens.
-- Snapshot-driven: `public.pals` is only there while Alive `pal_page` is on.
local Chips={}
-- -> {gone = {[petId] = true}, goodbye} or nil (off)
function Chips.pals(state)
 local p=type(state)=="table"and state.pals or nil
 if type(p)~="table"then return nil end
 local gone={}
 if type(p.gone)=="table"then for _,id in ipairs(p.gone)do if type(id)=="string"then gone[id]=true end end end
 return {gone=gone,goodbye=p.goodbye==true}
end
-- The card's chip: "withYou" | "garden" | "resting", or nil (off, or an adopt card). inGarden: a guest wears it now.
function Chips.chip(card,activeId,pals,inGarden)
 if not pals or type(card)~="table"or card.adopt then return nil end
 if card.id==activeId then return "withYou"end
 if pals.gone[card.id]or inGarden==true then return "garden"end
 return "resting"
end
-- May this card's pane offer "Say goodbye"? Not the pal with me, not one already gone, never the last pal here.
function Chips.canGoodbye(cards,card,activeId,pals)
 if not pals or not pals.goodbye or type(card)~="table"or card.adopt or card.id==activeId or pals.gone[card.id]then return false end
 local others=0
 for _,c in ipairs(cards or {})do if not c.adopt and c.id~=card.id and not pals.gone[c.id]then others+=1 end end
 return others>=1
end

return Chips
