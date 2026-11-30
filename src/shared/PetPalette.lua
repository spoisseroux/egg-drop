local Definitions=require(script.Parent.PetRigDefinitions)
local Hue=require(script.Parent.HueCatalog)
local BaseColors=require(script.Parent.PetBaseColors)
local Palette={}
local legacy={
 bloom_pip={body="#F6A786",secondary="#74B971"},wick={body="#F79860",secondary="#F6C557"},orbit={body="#C7AEF3",secondary="#806BBA"},
 foxfire_wick={body="#8EAEFF",secondary="#54EDDC"},eclipse_orbit={body="#7162C8",secondary="#FFD07E"},
}
function Palette.original(petId)
 local def=Definitions[petId];local source=if def then def.palette else legacy[petId]
 if not source then return nil end
 local result={};for role,hex in pairs(source)do result[role]=Color3.fromHex(hex)end
 if not def then result.face=Color3.fromHex("#392846");result.mouth=result.face;result.ivory=Color3.fromHex("#FFF6E9");result.blush=Color3.fromHex("#F4D2F5")end
 result.body=BaseColors.body;result.secondary=BaseColors.secondary
 return result
end
local function linear(c)return if c<=.04045 then c/12.92 else ((c+.055)/1.055)^2.4 end
local function srgb(c)return if c<=.0031308 then c*12.92 else 1.055*c^(1/2.4)-.055 end
function Palette.tint(base,target,weight)
 local function channel(a,b)return srgb(linear(a)*(1-weight)+linear(b)*weight)end
 return Color3.new(channel(base.R,target.R),channel(base.G,target.G),channel(base.B,target.B))
end
function Palette.resolve(petId,appearance)
 local result=Palette.original(petId);if not result then return nil end
 local token=if type(appearance)=="table"then appearance else {}
 local hue=Hue.Mixes[token.bodyMix]or Hue.ById[token.body];local rank=token.bodyRank
 if hue and type(rank)=="number"and rank%1==0 and rank>=1 and rank<=3 then result.body=Palette.tint(result.body,hue.color,Hue.Weights[rank+1])end
 local secondary=Hue.ById[token.secondary];if secondary then result.secondary=secondary.color end
 -- Spencer 2026-11-19: the second colour mixes from white whenever a jar is on it (clean pastels,
 -- like the body); it is grey only when undyed, or white when the free White option is chosen.
 local secondaryBase=if token.secondaryWhite==true then BaseColors.body else nil
 if secondaryBase and not Hue.ById[token.secondary]then result.secondary=secondaryBase end
 for _,channel in ipairs({{"mainDoses","body"},{"secondaryDoses","secondary"}})do
  local counts=token[channel[1]]
  if Hue.validCounts(counts)then
   local original=Palette.original(petId)[channel[2]];local target=Hue.resolveTarget(counts)
   local from=if channel[2]=="secondary"then BaseColors.body else original
   result[channel[2]]=if target then Palette.tint(from,target,Hue.doseStrength(counts))else(if channel[2]=="secondary"and secondaryBase then secondaryBase else original)
  end
 end
 -- The colour system (DailyRack "colours"; Hue.appearance carries the worn ids): a worn colour is its catalogue hex at
 -- full strength, no blend; "original" is the channel's own colour (the free White second colour if chosen). An id
 -- this build does not know keeps the look above. Face ink (architect review 5): only the mouth turns ivory, and only
 -- while the BODY wears a row flagged ink="ivory" (ColourRows, worked out by palette_board.py); the eyes keep `face`
 -- (EyeL draws in it: ivory eyes on ivory whites would go blank). Dosed blends never flip.
 local Colours=require(script.Parent.ColourCatalog)
 for _,channel in ipairs({{"mainColour","body"},{"secondaryColour","secondary"}})do
  local id=token[channel[1]]
  if id==Colours.Original then
   result[channel[2]]=if channel[2]=="secondary"and secondaryBase then secondaryBase else Palette.original(petId)[channel[2]]
  else
   -- beta 59 note c: a colour on the secondary channel draws as its tone (ColourCatalog.secondaryTone)
   local row=Colours.colour(id)
   if row then
    local color=Color3.fromHex(row.hex)
    result[channel[2]]=if channel[2]=="secondary"then Colours.secondaryTone(color)else color
   end
  end
 end
 local inked=Colours.colour(token.mainColour)
 if inked and inked.ink=="ivory"and result.ivory then result.mouth=result.ivory end
 return table.freeze(result)
end
return Palette
