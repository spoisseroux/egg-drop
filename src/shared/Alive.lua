-- Alive pass switches (ALIVE-BUILD-PLAN-2026-11-22, revisions 1 and 2). Shared and pure: the server
-- writes one boolean workspace attribute per feature (AliveConfig); everyone else only reads them.
-- Beta and Studio only until PlaceId changes: the ceiling is false on every other place.
local RunService=game:GetService("RunService")
local Flags=require(script.Parent.FeatureFlags)
local Alive={}
local Places=require(script.Parent.Places) -- Live release (2026-11-30): the beta and live places (was Alive.PlaceId, the beta alone)
-- Beta 14 (GARDEN-LIFE-BUILD-PLAN, architect r1): `scene` is the W3 additions (the big breath, chimes, dapple, koi, the
-- far flock, lamps and the shooting star, dragonflies, ground plates); `snack` is my pet's Dewdrop snack alone.
-- Beta 17 (WORLD-ALIVE-LOOK 1.3 D): `windbed` is the continuous wind bed (AmbientAudio) for Spencer to hear first; it is
-- the one feature whose missing value is OFF (Alive.Defaults).
-- ASMR-AND-SCALE-LOOK 1 and 2: `asmr` is the ASMR hatch (HatchAsmr: layered cracks and the pop) and the vibration
-- (Haptics: the hatch beats, Pocket Deck merges, the Vibration setting). Missing = on.
-- Beta 34 notes (GARDEN-PLAY-BRIEF 3): `wobble` is the Wobble Egg on the crag (WobbleEggClient). Missing = on.
-- GARDEN-PLAY-BRIEF 1 and 2: `balls` is the five Bumble balls (BumbleBalls, BumbleBallHost, BumbleBallsClient). Missing = on.
-- GARDEN-PLAY-BRIEF 2026-11-26: `crunch` is the crunchy toys round the garden (CrunchToysClient), `air` the drift
-- balloons (since GARDEN-PLAY-BRIEF-2 section 6: hot-air balloons, three with a mascot) and seed fluff over it
-- (DriftLanternsClient). Missing = on.
-- GARDEN-PLAY-BRIEF-2 (beta 35 notes 4 and 8): `fruit` is the 3D fruit, the tree shake, the five-bite snack and its Heart
-- XP (GardenFruit, FruitHost); `keepout` is the pets going round the garden's solid props (GardenKeepOut). Missing = on.
-- AERO-JUICE-BRIEF (beta 36) section 3: `aerohatch` is the Sky / Meadow / Aurora hatch and reveal cards (HatchAero,
-- HatchItemStage, RevealStage); off is the old orange sunburst look. Missing = on.
-- AERO-JUICE-BRIEF 2 (beta 36 notes): `deckjuice` is the Pocket Deck juice pass (AeroJuice: the merge's impact frame,
-- hold, beads, layered sound, combos, drop and land, idle life, rolling counters, glints). Missing = on. The Aero Glass
-- default ball palette is not behind it: it is simply the new default.
-- PAINT-SHINE-DRESS-PLAN (beta 37 audit): `paint` is the Dress up door, its four tabs (Colour, Shine, Outfit, Charm), the
-- new names (Paint Egg, Snack Egg) and the fixed-price paint pots (potBuy; the server refuses NotReady when off). Off is
-- today exactly. Missing = on.
-- ONBOARDING-V3-BRIEF section 4 (beta 37 notes): `pet2` is the cuter petting screen (PetCuddle, PetCuddleUI: the mitten,
-- the Happy heart, the lean, the glass plates, the spots). Missing = on. Off = the petting screen exactly as before.
-- MUSIC-BRIEF (qa-2026-11-28-music) 3 and 4: `music2` is the v2 music (MusicTracks: the garden's day and night pair crossed
-- with the hour, the deck track and its lite variant). Missing = on; off, or while its ids are 0, today's music exactly.
-- DECK-AERO-BRIEF (qa-2026-11-28-beta44): `deckglass` is the Pocket Deck's glass HUD and Welcome deck (DeckGlass,
-- DeckGlassUI): plate-coloured glass cards, gel pills, tracks and the well's frame. It dresses the `deckfeel` HUD, so it
-- needs that switch too. Missing = on. Off = the deck exactly as before.
-- GROVE-BUILD-PLAN (qa-2026-11-28-grove, ARCH-REVIEW-GROVE 4): `grove` is the Hidden Grove round the island (GroveWorld,
-- GroveLight: the hollow's ring, rays, motes, bubbles and lanterns, the floating-island backdrop hidden). It also needs
-- the Aero look (Shared.Grove.on). Missing = on (slice H5: pinned in Alive.Defaults; it has shipped live since v1204).
-- INFO-CARD-BRIEF (qa-2026-11-29-beta52): `infocard` is the glass info card (InfoCard, Shared.InfoCards): the Bonus Egg's
-- card, a "?" on every Hatch eggs tile and every Things to do row, and the new Things to do order. Missing = on. Off = the
-- nest's dotted "?" list, no new "?" discs and the Things order as before.
-- PLAN-ONE-ENTRY C (qa-2026-11-29-beta55): `freshbadge` is NEW until tapped (FreshBadges): the card stickers, the swatch
-- dots and the roll-up dots on Dress up, its tabs, the Wardrobe slot tabs and the Companions Toys row. Missing = on.
-- Off = no badge or dot from rack.fresh anywhere (the server still records it).
-- DECK-FEEL2-PLAN (qa-2026-12-09, Spencer note 9): `deckfeel2` is the merge feel pass (DeckFeel2: the hit-stop ladder,
-- the lean, the chain bank, the crunch, the f2_ buzz map, the neighbour push and the pop flights). It needs `deckjuice`
-- too. Missing = OFF (Alive.Defaults); off = the deck exactly as before.
Alive.Features=table.freeze({"springs","menus","close","wind","life","scene","snack","windbed","asmr","wobble","balls","crunch","air",
 "fruit","keepout","aerohatch","deckjuice","pet2","paint","deckfeel","music2","deckglass","grove","infocard","freshbadge",
 "mine","come","petcam","deckfeel2","guests",
 "grow","moments",
 "guestmine", -- retention slice 13a (PLAN-RETENTION 13a): your other pal as a guest (GuestClient)
 "palcard", -- retention slice 12a (PLAN-RETENTION 12a): the PalCard writer (server data only, PalCard)
 "together", -- retention slice 14 (PLAN-RETENTION 14): +1 Star a deck round with a Roblox friend here (TogetherHost)
 "treats", -- retention slice 11 v1 (PLAN-RETENTION 11 v1): Give a treat to a Roblox friend's pal in this server (TreatHost)
 "sprout", -- batch 2 lane A (PLAN-2 "Sprout pot"): the sprout pot beside the nest (PotState, PotHost, PotClient)
 "pal_page", -- batch 2 lane A (PLAN-2 "Pet slots part A"): where-is-my-pal chips and the goodbye (CompanionsHub, PalGone)
 "wish", -- batch 2 lane B (PLAN-2 "Wishing star"): the pets watch the night's star and one find lands (FindsHost, WishClient)
 "moments2", -- batch 2 lane B (PLAN-2 "Moments 2a"): the deck peeker, the hat gust, the fountain splash (MomentsClient)
 "guests_golden", -- batch 2 lane B (PLAN-2 "Golden guest"): a golden Blip, Golden Waffle (GuestCast.Special), visits on the save's golden day (GuestDirector)
 "rarelook"}) -- batch 2 lane C (PLAN-2 "Rare look"): Epic and Sparkle looks twinkle in the garden (PetMaterialCues, RareLook)
local FlagNames=table.freeze({springs="AliveSprings",menus="AliveMenus",close="AliveClose",wind="AliveWind",life="AliveLife",
 scene="AliveScene",snack="AliveSnack",windbed="AliveWindbed",asmr="AliveAsmr",wobble="AliveWobble",balls="AliveBalls",
 crunch="AliveCrunch",air="AliveAir",fruit="AliveFruit",keepout="AliveKeepOut",aerohatch="AliveAeroHatch",deckjuice="AliveDeckJuice",pet2="AlivePet2",paint="AlivePaint",deckfeel="AliveDeckFeel",music2="AliveMusic2",deckglass="AliveDeckGlass",grove="AliveGrove",infocard="AliveInfoCard",freshbadge="AliveFreshBadge",
 mine="AliveMine",come="AliveCome",petcam="AlivePetcam",deckfeel2="AliveDeckFeel2",guests="AliveGuests",
 grow="AliveGrow",moments="AliveMoments",
 guestmine="AliveGuestMine",
 palcard="AlivePalCard",
 together="AliveTogether",
 treats="AliveTreats",
 sprout="AliveSprout",
 pal_page="AlivePalPage",
 wish="AliveWish",moments2="AliveMoments2",guests_golden="AliveGuestsGolden",
 rarelook="AliveRareLook"})
-- What a missing or malformed config value means (the ceiling first: off outside the beta and live places and Studio).
-- Slice H5 (SLICE-H-PLAN, architect review): `grove` is pinned ON; it resolved on wherever ConfigService had no key
-- (live included) since Places.on() (2026-11-30), so this states what live already runs.
-- Garden slice G1 (artifacts/qa-2026-12-09/SLICE-G1-PLAN.md): `mine` the heart over my own pet, `come` the pet coming
-- to me (the whistle, standing still, the arrival run), `petcam` the pet-weighted camera. L1 (SLICE-H-PLAN, the live
-- ship): ON when missing, so live behaviour is in the repo; a ConfigService false still turns each off
-- (scripts/GardenG1.spec.lua pins both).
-- deckfeel2 (DECK-FEEL2-PLAN): off when missing, so the deck is unchanged until `/alive deckfeel2 on` (Spencer's phone check).
Alive.Defaults=table.freeze({windbed=false,grove=true,mine=true,come=true,petcam=true,deckfeel2=false,guests=false,
 -- Slices G2 and M1 (artifacts/handoff-2026-12/PLAN-G2-M1-R1.md, G2 row 1): `grow` is Growing up (GrowState, GrowClient:
 -- per pet stages, the growth moment and card, the Pets page pips); `moments` is M1's cute moments (reserved here so the
 -- next slice finds it). Off when missing (a missing key resolves ON otherwise); on in the beta place and Studio below.
 grow=false,moments=false,
 -- Retention slice 13a (PLAN-RETENTION 13a): `guestmine`, your other pal as one of the guests (GuestClient). Off when
 -- missing (a missing key resolves ON otherwise); on in the beta place and Studio below. Needs `guests`.
 guestmine=false,
 -- Retention slice 12a (PLAN-RETENTION 12a): `palcard`, the PalCard writer (a new DataStore record per player; Spencer
 -- has not OK'd one for every live player yet). Off when missing; on in the beta place and Studio below.
 palcard=false,
 -- Retention slice 14 (PLAN-RETENTION 14): `together`, +1 Star a finished deck round of 30 s or more with a Roblox friend
 -- in the server, 5 a game day (TogetherState, TogetherHost). Off when missing; on in the beta place and Studio below.
 together=false,
 -- Retention slice 11 v1 (PLAN-RETENTION 11 v1): `treats`, Give a treat to a Roblox friend's pal in this server (3 a day,
 -- 1 per friend; the friend's pal +2 Stars and +6 Heart XP, 5 paid a day) (TreatState, TreatHost, TreatClient). Off when
 -- missing; on in the beta place and Studio below.
 treats=false,
 -- Batch 2 lane A (PLAN-2): `sprout`, the sprout pot (seeds, a planted clock, XP and up to 8 flat Stars a game day), and
 -- `pal_page`, the Pets page's where-is-my-pal chips and the goodbye that hides a pal and keeps its data. Off when missing
 -- (a missing key resolves ON otherwise); on in the beta place and Studio below.
 sprout=false,pal_page=false,
 -- Batch 2 lane B (PLAN-2): `wish` the wishing star (needs `scene`, the garden hour and finds), `moments2` cute moments
 -- 2a (needs `moments`), `guests_golden` the golden guest (needs `guests`; GuestDirector). Off when missing (a missing key
 -- resolves ON otherwise); on in the beta place and Studio below.
 wish=false,moments2=false,guests_golden=false,
 -- Batch 2 lane C (PLAN-2 "Rare look"): `rarelook`, the catch-light and gold twinkles on Epic and Sparkle looks and the
 -- inspect card's gem and Rarest line. Off when missing (a missing key resolves ON otherwise); on in the beta and Studio.
 rarelook=false})
-- Garden guests (slice V1, artifacts/qa-2026-12-15-beta89/SLICE-V1-PLAN.md row 8, changed by the brief): with no config
-- key, `guests` is ON in the beta place and in Studio and OFF on the live place (Defaults says off; BetaDefaults wins on
-- the beta and in Studio). `alive_guests` or `/alive guests on|off|clear` still decides either way.
Alive.BetaDefaults=table.freeze({guests=true,
 grow=true,moments=true, -- slices G2 and M1 (PLAN-G2-M1-R1 G2 row 1): V1's pattern, on in the beta place and Studio
 guestmine=true, -- retention slice 13a: the same pattern
 palcard=true, -- retention slice 12a: the same pattern
 together=true, -- retention slice 14: the same pattern
 treats=true, -- retention slice 11 v1: the same pattern
 sprout=true,pal_page=true, -- batch 2 lane A: the same pattern
 wish=true,moments2=true,guests_golden=true, -- batch 2 lane B: the same pattern
 rarelook=true}) -- batch 2 lane C: the same pattern
-- The beta place or Studio (specs pass place and studio; the game passes nothing).
function Alive.beta(place,studio)
 if studio==nil then studio=RunService:IsStudio()end
 if place==nil then place=game.PlaceId end
 return studio==true or place==Places.Beta
end

function Alive.attribute(feature)return "Alive_"..feature end
function Alive.key(feature)return "alive_"..feature end
-- Specs pass flags, place and studio; the game passes nothing.
function Alive.ceiling(feature,flags,place,studio)
 local name=FlagNames[feature]
 if not name or(flags or Flags)[name]~=true then return false end
 if studio==nil then studio=RunService:IsStudio()end
 return Places.on(place) or studio==true
end
-- A missing or malformed value (anything but a boolean) is the shipped default: on (Alive.Defaults: off for windbed).
-- `beta` (specs): the beta place or Studio, for Alive.BetaDefaults; nil asks Alive.beta().
function Alive.resolve(feature,configValue,override,ceiling,beta)
 if ceiling==nil then ceiling=Alive.ceiling(feature)end
 if not ceiling then return false end
 if type(override)=="boolean"then return override end
 if type(configValue)=="boolean"then return configValue end
 local betaDefault=Alive.BetaDefaults[feature]
 if betaDefault~=nil then
  if beta==nil then beta=Alive.beta()end
  if beta then return betaDefault end
 end
 return Alive.Defaults[feature]~=false
end
-- A missing attribute is off: the server always writes booleans, so absence means no kill switch.
function Alive.on(feature)
 return Alive.ceiling(feature)and workspace:GetAttribute(Alive.attribute(feature))==true
end
function Alive.changed(feature)return workspace:GetAttributeChangedSignal(Alive.attribute(feature))end
return Alive
