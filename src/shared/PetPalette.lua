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
 -- The Pal Egg's pals (`ownPalette`) hatch in their own colours; dyes and worn colours go over them as on any pet.
 if not(def and def.ownPalette)then result.body=BaseColors.body;result.secondary=BaseColors.secondary end
 return result
end
local function linear(c)return if c<=.04045 then c/12.92 else ((c+.055)/1.055)^2.4 end
local function srgb(c)return if c<=.0031308 then c*12.92 else 1.055*c^(1/2.4)-.055 end
function Palette.tint(base,target,weight)
 local function channel(a,b)return srgb(linear(a)*(1-weight)+linear(b)*weight)end
 return Color3.new(channel(base.R,target.R),channel(base.G,target.G),channel(base.B,target.B))
end
-- Beta (62) row 10 (Spencer: "Should / does the cheek blush on the bear change with the color or something! Should
-- it?"; Fable, artifacts/qa-2026-11-30-beta62/LOOK-MATERIALS-BLUSH.md, board blush_board.py). The blush was one fixed
-- pink, so it vanished on pink bodies. Now it is derived from the body colour and always reads as a warm rose:
--   pale or grey body (saturation under Pale[1])   the rig's own soft blush, untouched (an undyed pet looks as before)
--   coloured body, hue far from rose (blue, green) the candy rose: hue 348, saturation .50, value .97
--   pink / red / magenta body (within Near[1] deg) deeper and richer: the body's hue pulled half-way to rose,
--                                                  saturation max(s + .22, .85), value x .62
--   dark body (luma under Dark[1])                 a light rose instead: saturation .42, value min(1, v + .5)
-- Each zone blends into the next by a smoothstep, so dosed blends between catalogue colours never jump. Pure (its own
-- HSV maths: the offline Color3 has none). Display only: nothing here is saved.
Palette.Blush=table.freeze({Rose=348/360,Pale=table.freeze({.10,.32}),Near=table.freeze({28,62}),Dark=table.freeze({.30,.42}),
 Candy=table.freeze({sat=.50,value=.97}),Deep=table.freeze({satAdd=.22,satFloor=.85,value=.62,pull=.5}),
 Lift=table.freeze({sat=.42,valueAdd=.50}),Rest=.82})
-- The pink of the authored blush cut-outs (the Bear's and the Bunny's BlushL / BlushR: bunny-blush.png, a flat #FFB0BC
-- with a soft alpha). Their SurfaceAppearance.Color multiplies it, so a blush is reached by dividing it out.
Palette.CutoutPink=Color3.fromHex("#FFB0BC")
local function smooth(a,b,x)local t=math.clamp((x-a)/(b-a),0,1);return t*t*(3-2*t)end
local function toHSV(r,g,b)
 local max,min=math.max(r,g,b),math.min(r,g,b);local d=max-min;local h=0
 if d>0 then
  if max==r then h=((g-b)/d)%6 elseif max==g then h=(b-r)/d+2 else h=(r-g)/d+4 end
  h/=6
 end
 return h,(if max>0 then d/max else 0),max
end
local function fromHSV(h,s,v)
 h=h%1;local i=math.floor(h*6)%6;local f=h*6-math.floor(h*6)
 local p,q,t=v*(1-s),v*(1-f*s),v*(1-(1-f)*s)
 if i==0 then return v,t,p elseif i==1 then return q,v,p elseif i==2 then return p,v,t
 elseif i==3 then return p,q,v elseif i==4 then return t,p,v else return v,p,q end
end
local function mix(r,g,b,r2,g2,b2,t)return r+(r2-r)*t,g+(g2-g)*t,b+(b2-b)*t end
-- Pure: blushFor(body Color3, the rig's own blush Color3) -> the blush Color3 that body wears.
function Palette.blushFor(body,own)
 if typeof(body)~="Color3"or typeof(own)~="Color3"then return own end
 local B=Palette.Blush
 local h,s,v=toHSV(body.R,body.G,body.B)
 local coloured=smooth(B.Pale[1],B.Pale[2],s)
 local turn=(B.Rose-h+.5)%1-.5 -- signed turns from the body's hue to rose
 local near=coloured*(1-smooth(B.Near[1],B.Near[2],math.abs(turn)*360))
 local dark=1-smooth(B.Dark[1],B.Dark[2],.299*body.R+.587*body.G+.114*body.B)
 local cr,cg,cb=fromHSV(B.Rose,B.Candy.sat,B.Candy.value)
 local r,g,b=mix(own.R,own.G,own.B,cr,cg,cb,coloured)
 local dr,dg,db=fromHSV(h+turn*B.Deep.pull,math.min(1,math.max(s+B.Deep.satAdd,B.Deep.satFloor)),v*B.Deep.value)
 r,g,b=mix(r,g,b,dr,dg,db,near)
 local lr,lg,lb=fromHSV(B.Rose,B.Lift.sat,math.min(1,v+B.Lift.valueAdd))
 r,g,b=mix(r,g,b,lr,lg,lb,dark)
 return Color3.new(r,g,b)
end
-- Pure: the cheek piece's resting colour (the blush at Rest over the body under it; affection lifts it to the full
-- blush). An undyed pet keeps its authored face body under the blush, so its cheeks are exactly as they were.
function Palette.cheekRest(petId,body,blush)
 local def=Definitions[petId]
 local under=body
 if body.R==BaseColors.body.R and body.G==BaseColors.body.G and body.B==BaseColors.body.B and def and(def.faceBody or def.palette)then under=Color3.fromHex(def.faceBody or def.palette.body)end
 return Color3.new(mix(under.R,under.G,under.B,blush.R,blush.G,blush.B,Palette.Blush.Rest))
end
-- Pure: the SurfaceAppearance.Color that turns a blush cut-out (CutoutPink) into `color` (a channel the pink cannot
-- reach stays at the pink's: the tint only multiplies).
function Palette.cutoutTint(color)
 local p=Palette.CutoutPink
 return Color3.new(math.min(1,color.R/p.R),math.min(1,color.G/p.G),math.min(1,color.B/p.B))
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
 -- Beta (62) row 10: the blush follows the body (Palette.blushFor); `cheek` is the cheek piece's resting colour.
 if result.blush then
  local own=result.blush
  result.blush=Palette.blushFor(result.body,own)
  result.cheek=Palette.cheekRest(petId,result.body,result.blush)
 end
 return table.freeze(result)
end
return Palette
