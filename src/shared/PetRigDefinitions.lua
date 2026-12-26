-- Authored by Astra in Blender; garden-size geometry, +Z front and paws origin.
local definitions=game:GetService("HttpService"):JSONDecode([=[{"pip":{"schema":1,"id":"zivvi","legacyId":"pip","axes":{"up":"+Y","front":"+Z","right":"+X"},"units":"studs at garden size","nativeScaleFactor":1.3888888888888888,"palette":{"body":"#E5DBD0","secondary":"#C595A0","face":"#443641","mouth":"#855763","ivory":"#FFF6E9","blush":"#D9A6A2"},"anchors":{"Root":[0,0,0],"Head":[0,0.89,0],"Body":[0,0.445,0],"HandL":[-0.354,0.575,0.09],"HandR":[0.354,0.575,0.09],"FootL":[-0.24,0.112,0.035],"FootR":[0.24,0.112,0.035],"EyeLine":[0,0.987,0.44],"HandCatch":[0,0.54,0.43],"CharmAnchor":[0,1.752,0.005]},"pieces":[{"name":"Body","channel":"Body","shape":"ellipsoid","center":[0,0.442,0.0],"size":[0.837,0.83,0.733],"xyzEulerDeg":[0,0,0],"colorRole":"body"},{"name":"Head","channel":"Head","shape":"ellipsoid","center":[0,1.045,0.016],"size":[1.31,0.897,0.928],"xyzEulerDeg":[0,0,0],"colorRole":"body"},{"name":"CrownL","channel":"Head","shape":"ellipsoid","center":[-0.26,1.386,-0.039],"size":[0.313,0.277,0.303],"xyzEulerDeg":[0,0,-10],"colorRole":"body"},{"name":"CrownR","channel":"Head","shape":"ellipsoid","center":[0.264,1.373,-0.063],"size":[0.258,0.236,0.282],"xyzEulerDeg":[0,0,10],"colorRole":"body"},{"name":"FootL","channel":"FootL","shape":"ellipsoid","center":[-0.24,0.12,0.08],"size":[0.34,0.24,0.389],"xyzEulerDeg":[0,0,0],"colorRole":"secondary"},{"name":"HandL","channel":"HandL","shape":"ellipsoid","center":[-0.366,0.586,0.2],"size":[0.254,0.292,0.261],"xyzEulerDeg":[0,0,13],"colorRole":"body"},{"name":"CuffTrimL","channel":"HandL","shape":"ellipsoid","center":[-0.397,0.526,0.239],"size":[0.151,0.099,0.153],"xyzEulerDeg":[0,0,13],"colorRole":"secondary"},{"name":"EyeL","channel":"Head","shape":"ellipsoid","center":[-0.258,0.989,0.438],"size":[0.176,0.191,0.044],"xyzEulerDeg":[0,-17,0],"colorRole":"face"},{"name":"GlintL","channel":"Head","shape":"ellipsoid","center":[-0.281,1.029,0.466],"size":[0.049,0.047,0.013],"xyzEulerDeg":[0,0,0],"colorRole":"ivory"},{"name":"CheekL","channel":"Head","shape":"ellipsoid","center":[-0.421,0.916,0.394],"size":[0.144,0.071,0.03],"xyzEulerDeg":[0,-20,0],"colorRole":"blush"},{"name":"FootR","channel":"FootR","shape":"ellipsoid","center":[0.24,0.12,0.08],"size":[0.34,0.24,0.389],"xyzEulerDeg":[0,0,0],"colorRole":"secondary"},{"name":"HandR","channel":"HandR","shape":"ellipsoid","center":[0.366,0.586,0.2],"size":[0.254,0.292,0.261],"xyzEulerDeg":[0,0,-13],"colorRole":"body"},{"name":"CuffTrimR","channel":"HandR","shape":"ellipsoid","center":[0.397,0.526,0.239],"size":[0.151,0.099,0.153],"xyzEulerDeg":[0,0,-13],"colorRole":"secondary"},{"name":"EyeR","channel":"Head","shape":"ellipsoid","center":[0.258,0.989,0.438],"size":[0.176,0.191,0.044],"xyzEulerDeg":[0,17,0],"colorRole":"face"},{"name":"GlintR","channel":"Head","shape":"ellipsoid","center":[0.23500000000000001,1.029,0.466],"size":[0.049,0.047,0.013],"xyzEulerDeg":[0,0,0],"colorRole":"ivory"},{"name":"CheekR","channel":"Head","shape":"ellipsoid","center":[0.421,0.916,0.394],"size":[0.144,0.071,0.03],"xyzEulerDeg":[0,20,0],"colorRole":"blush"},{"name":"MouthSmile","channel":"Head","shape":"ellipsoid","center":[0,0.895,0.47],"size":[0.38,0.123,0.046],"xyzEulerDeg":[0,0,0],"colorRole":"mouth"},{"name":"MouthO","channel":"Head","shape":"ellipsoid","center":[0,0.902,0.491],"size":[0.1,0.117,0.048],"xyzEulerDeg":[0,0,0],"colorRole":"mouth"},{"name":"Teeth1","channel":"Head","shape":"tooth","center":[-0.125,0.9317396585839779,0.46827777777777774],"size":[0.043,0.036,0.022],"xyzEulerDeg":[0,0,0],"colorRole":"ivory"},{"name":"Teeth2","channel":"Head","shape":"tooth","center":[-0.07500000000000001,0.9212562117095494,0.4745],"size":[0.043,0.036,0.022],"xyzEulerDeg":[0,0,0],"colorRole":"ivory"},{"name":"Teeth3","channel":"Head","shape":"tooth","center":[-0.025,0.9150610790737133,0.4776111111111111],"size":[0.043,0.036,0.022],"xyzEulerDeg":[0,0,0],"colorRole":"ivory"},{"name":"Teeth4","channel":"Head","shape":"tooth","center":[0.025,0.9150610790737133,0.4776111111111111],"size":[0.043,0.036,0.022],"xyzEulerDeg":[0,0,0],"colorRole":"ivory"},{"name":"Teeth5","channel":"Head","shape":"tooth","center":[0.07500000000000001,0.9212562117095494,0.4745],"size":[0.043,0.036,0.022],"xyzEulerDeg":[0,0,0],"colorRole":"ivory"},{"name":"Teeth6","channel":"Head","shape":"tooth","center":[0.125,0.9317396585839779,0.46827777777777774],"size":[0.043,0.036,0.022],"xyzEulerDeg":[0,0,0],"colorRole":"ivory"},{"name":"CharmDot","channel":"Charm","shape":"ellipsoid","center":[0,1.752,0.005],"size":[0.22,0.22,0.22],"xyzEulerDeg":[0,0,0],"colorRole":"secondary"}]},"puddle":{"schema":1,"id":"ovelle","legacyId":"puddle","axes":{"up":"+Y","front":"+Z","right":"+X"},"units":"studs at garden size","nativeScaleFactor":1.3888888888888888,"palette":{"body":"#D3DBD9","secondary":"#A2BCAA","face":"#404149","mouth":"#7C626C","ivory":"#FFFAF0","blush":"#D6AFB0"},"anchors":{"Root":[0,0,0],"Head":[0,0.914,0.015],"Body":[0,0.47,0.005],"HandL":[-0.314,0.579,0.08],"HandR":[0.314,0.579,0.08],"CuffL":[-0.314,0.579,0.08],"CuffR":[0.314,0.579,0.08],"FootL":[-0.153,0.165,0.052],"FootR":[0.153,0.165,0.052],"EyeLine":[0,1.0,0.431],"HandCatch":[0,0.56,0.44],"CharmAnchor":[0,1.739,0]},"pieces":[{"name":"Body","channel":"Body","shape":"ellipsoid","center":[0,0.466,0.0],"size":[0.704,0.704,0.649],"xyzEulerDeg":[0,0,0],"colorRole":"body"},{"name":"Head","channel":"Head","shape":"ellipsoid","center":[0,1.0925,0.016],"size":[1.46,0.835,0.87],"xyzEulerDeg":[0,0,0],"colorRole":"body"},{"name":"FootL","channel":"FootL","shape":"ellipsoid","center":[-0.142,0.182,0.052],"size":[0.236,0.188,0.263],"xyzEulerDeg":[0,0,0],"colorRole":"secondary"},{"name":"HandL","channel":"HandL","shape":"ellipsoid","center":[-0.333,0.552,0.146],"size":[0.196,0.301,0.232],"xyzEulerDeg":[0,0,17],"colorRole":"body"},{"name":"CuffTrimL","channel":"CuffL","shape":"ellipsoid","center":[-0.357,0.454,0.182],"size":[0.114,0.079,0.133],"xyzEulerDeg":[0,0,17],"colorRole":"secondary"},{"name":"EyeL","channel":"Head","shape":"ellipsoid","center":[-0.265,1.011,0.411],"size":[0.164,0.195,0.044],"xyzEulerDeg":[0,-17,0],"colorRole":"face"},{"name":"GlintL","channel":"Head","shape":"ellipsoid","center":[-0.28800000000000003,1.05,0.434],"size":[0.049,0.047,0.013],"xyzEulerDeg":[0,0,0],"colorRole":"ivory"},{"name":"CheekL","channel":"Head","shape":"ellipsoid","center":[-0.428,0.942,0.37],"size":[0.144,0.071,0.03],"xyzEulerDeg":[0,-20,0],"colorRole":"blush"},{"name":"FootR","channel":"FootR","shape":"ellipsoid","center":[0.142,0.182,0.052],"size":[0.236,0.188,0.263],"xyzEulerDeg":[0,0,0],"colorRole":"secondary"},{"name":"HandR","channel":"HandR","shape":"ellipsoid","center":[0.333,0.552,0.146],"size":[0.196,0.301,0.232],"xyzEulerDeg":[0,0,-17],"colorRole":"body"},{"name":"CuffTrimR","channel":"CuffR","shape":"ellipsoid","center":[0.357,0.454,0.182],"size":[0.114,0.079,0.133],"xyzEulerDeg":[0,0,-17],"colorRole":"secondary"},{"name":"EyeR","channel":"Head","shape":"ellipsoid","center":[0.265,1.011,0.411],"size":[0.164,0.195,0.044],"xyzEulerDeg":[0,17,0],"colorRole":"face"},{"name":"GlintR","channel":"Head","shape":"ellipsoid","center":[0.24200000000000002,1.05,0.434],"size":[0.049,0.047,0.013],"xyzEulerDeg":[0,0,0],"colorRole":"ivory"},{"name":"CheekR","channel":"Head","shape":"ellipsoid","center":[0.428,0.942,0.37],"size":[0.144,0.071,0.03],"xyzEulerDeg":[0,20,0],"colorRole":"blush"},{"name":"MouthSmile","channel":"Head","shape":"smile","center":[0,0.926,0.439],"size":[0.18,0.058,0.024],"xyzEulerDeg":[0,0,0],"colorRole":"mouth"},{"name":"MouthO","channel":"Head","shape":"ellipsoid","center":[0,0.932,0.456],"size":[0.101,0.112,0.042],"xyzEulerDeg":[0,0,0],"colorRole":"mouth"},{"name":"CharmDot","channel":"Charm","shape":"ellipsoid","center":[0,1.739,0],"size":[0.22,0.22,0.22],"xyzEulerDeg":[0,0,0],"colorRole":"secondary"}]}}]=])
for id,definition in pairs(require(script.Parent.NewBabyRigDefinitions))do definitions[id]=definition end
-- v1 pet (2026-11-12): the account id `pip` now renders the plush Bear (PET-STYLE-GUIDE.md).
-- The Zivvi definition above stays for reference only.
definitions.zivvi_legacy=definitions.pip
definitions.pip=require(script.Parent.BearRigDefinition)
-- Rotation slice 2 (ROTATION-2-BRIEF 3, ARCH-REVIEW-ROTATION-2 3): Angel Wings, the egg-only Back item
-- (WearableCatalog.EggBases). No new art: two rows on Back that reuse the authored stage 5 wing templates (`name` and
-- `template` are the template's, so PetAttachments.template finds every part), drawn in their own Snow colour (stage 5 feature rows take
-- `secondary`). `piece` names each side; `scale` (1.25 about the wing root) and the halo are lane E's to draw. Worn, the
-- Back slot is occupied, so PetAttachmentRules hides the pet's own grown wings; off, they come back. The Bunny inherits
-- these rows with the Bear's `attachments` table (BunnyRigDefinition.inheritFromBear). Older builds have no such rows:
-- PetAttachmentRules.normalize drops the unknown Back=angelwings pair and the save keeps it.
do
 local bear=definitions.pip
 local list=type(bear)=="table"and bear.attachments
 local mounted=false
 for _,a in ipairs(type(list)=="table"and list or {})do if a.item=="angelwings"then mounted=true end end
 if type(list)=="table"and not mounted then
  local rows={}
  for _,a in ipairs(list)do
   if a.feature=="wings"and a.stage==5 and(a.name=="WingL_S5"or a.name=="WingR_S5")then
    table.insert(rows,{name=a.name,template=a.name,slot="Back",anchor=a.anchor,channel=a.channel,colorRole="own",color="#F4F6FB",
     center=table.clone(a.center),size=table.clone(a.size),piece=if a.side=="L"then "WingL"else "WingR",item="angelwings",
     side=a.side,scale=1.25})
   end
  end
  if #rows==2 then for _,row in ipairs(rows)do table.insert(list,row)end end
 end
end
-- v2 (2026-11-19): the earned slot `blip` renders the Bunny. It wears the Bear's attachment meshes:
-- the keys in inheritFromBear (attachments, slots, wearableItems, ...) are the Bear's own tables,
-- so the wardrobe sells the same items and the server validates against the same list.
do
 local bunny=require(script.Parent.BunnyRigDefinition)
 for _,key in ipairs(bunny.inheritFromBear or {})do
  if bunny[key]==nil then bunny[key]=definitions.pip[key]end
 end
 definitions.blip=bunny
end
-- The Pal Egg (PalEgg.enabled; artifacts/pals-2026-12-26/PLAN.md): the six dormant account ids render the pals' own rigs,
-- which wear the Bear's attachment meshes as the Bunny does and keep their own palette (PetBaseColors `ownPalette`). Off:
-- no pal rig is loaded and the old babies' definitions stay.
do
 local PalEgg=require(script.Parent.PalEgg)
 if PalEgg.enabled()then
  for _,row in ipairs(PalEgg.Rows)do
   local rig=require(script.Parent["Pal"..row.template.."Rig"])
   for _,key in ipairs(rig.inheritFromBear or {})do
    if rig[key]==nil then rig[key]=definitions.pip[key]end
   end
   rig.ownPalette=true
   -- The Dragon's own meshes have horns and wings: its grown ones are earned, saved and counted but not drawn.
   if row.id=="eclipse_orbit"then rig.undrawnFeatures=table.freeze({horns=true,wings=true})end
   definitions[row.id]=rig
  end
 end
end
local neutral=require(script.Parent.PetBaseColors)
for _,definition in pairs(definitions)do
 neutral.applyDefinition(definition)
end
return definitions
