-- "Levels matter" switches (V3-LEVELS-BUILD-PLAN-2026-11-22). Shared and pure: FeatureFlags.LevelsMatter
-- is the build ceiling, and a part is on only on the beta place or in Studio, while the runtime switch
-- is on. Off is exactly the game before this build: shops, shelf weeks, Book totals, snapshots and
-- writes. Missing flag = off.
--   Levels.on(part)   part is "track" (S1), "gates" (S2), "medals" (S4) or "juice" (S3)
-- The runtime switch (server LevelsConfig; ConfigService key `levels_matter`, off until it has loaded
-- once, then missing = on) is for all four parts. The server is on only while its own resolved value and
-- the attribute it published both say so: an attribute alone never turns it on, and it never sells what
-- clients were told is off. Clients read the workspace attribute the server writes, and a missing one
-- (no such server code, or not started) is off.
local RunService=game:GetService("RunService")
local Flags=require(script.Parent.FeatureFlags)
local Levels={}
local Places=require(script.Parent.Places) -- Live release (2026-11-30): the beta and live places (was Levels.PlaceId, the beta alone)
Levels.Attribute="Levels_matter"
Levels.Key="levels_matter"
Levels.Parts=table.freeze({"track","gates","medals","juice"})
-- A part whose code has not landed in this build is false here (land order: S1, S2, S4, S3).
Levels.Shipped=table.freeze({track=true,gates=true,medals=true,juice=true})

-- Specs pass env = {flags, place, studio, shipped}; the game passes nothing.
function Levels.ceiling(part,env)
 env=env or {}
 if not table.find(Levels.Parts,part)or(env.shipped or Levels.Shipped)[part]~=true then return false end
 if(env.flags or Flags).LevelsMatter~=true then return false end
 local studio=env.studio
 if studio==nil then studio=RunService:IsStudio()end
 return Places.on(env.place) or studio==true
end

-- True when any part is allowed in this build and place: the switch has something to turn off.
function Levels.allowed(env)
 for _,part in ipairs(Levels.Parts)do if Levels.ceiling(part,env)then return true end end
 return false
end
-- Pure: the switch value. Anything but a boolean (missing, malformed) is the shipped default, on.
function Levels.resolve(configValue,override,ceiling)
 if ceiling==nil then ceiling=Levels.allowed()end
 if not ceiling then return false end
 if type(override)=="boolean"then return override end
 if type(configValue)=="boolean"then return configValue end
 return true
end
-- Server only (LevelsConfig): the resolved value every server check reads. Off until it is set.
local switch=false
function Levels.setSwitch(value)
 if not RunService:IsServer()then return false end
 switch=value==true
 return true
end
function Levels.switch()
 if RunService:IsServer()and not switch then return false end
 return workspace:GetAttribute(Levels.Attribute)==true
end
-- Fires when the switch flips (the server also pushes a fresh snapshot to every player).
function Levels.changed()return workspace:GetAttributeChangedSignal(Levels.Attribute)end

-- Spec seam: every later Levels.on reads `env` (switch on unless env.switch==false) until inject(nil).
-- Refused outside Studio, so no code path on a live server can turn a part on.
local injected=nil
function Levels.inject(env)
 if not RunService:IsStudio()then return false end
 injected=if type(env)=="table"then table.clone(env)else nil
 return true
end
function Levels.on(part)
 if injected then return injected.switch~=false and Levels.ceiling(part,injected)end
 return Levels.ceiling(part)and Levels.switch()
end
-- "1010": the four parts in order, for cache keys that depend on them.
function Levels.key()
 local out={}
 for index,part in ipairs(Levels.Parts)do out[index]=if Levels.on(part)then "1"else "0"end
 return table.concat(out)
end
-- ── Batch 2 lane C: the level top-up (artifacts/handoff-2026-12/PLAN-2.md "Level top-up", FABLE-BRIEFS-2.md 4) ────────
-- Its own switch beside `levels_matter`: ConfigService `levels_topup` (attribute Levels_topup), owner chat on the beta and
-- in Studio `/levels topup on|off|clear` (LevelsConfig.Topup). EXPLICIT off: a missing or malformed key is OFF on the
-- live place and ON in the beta place and Studio (the Alive.BetaDefaults pattern; `levels_matter` resolves missing as
-- on, this one never does). It also needs Levels.on("track") (the stat names) and, for the medal on the name and the
-- level-99 line, Levels.on("medals"). Off: the 12 new stat name pieces are not earned or listed (owned ones stay), no
-- medal on the name, no level-99 line.
Levels.TopupAttribute="Levels_topup"
Levels.TopupKey="levels_topup"
-- Pure: the top-up value. ceiling: Levels.allowed(); beta: the beta place or Studio (nil asks Places / RunService).
function Levels.resolveTopup(configValue,override,ceiling,beta)
 if ceiling==nil then ceiling=Levels.allowed()end
 if not ceiling then return false end
 if type(override)=="boolean"then return override end
 if type(configValue)=="boolean"then return configValue end
 if beta==nil then beta=RunService:IsStudio()or game.PlaceId==Places.Beta end
 return beta==true
end
local topupSwitch=false
function Levels.setTopup(value)
 if not RunService:IsServer()then return false end
 topupSwitch=value==true
 return true
end
-- On: the switch (server: its own value and the attribute; clients: the attribute) and Levels.on("track").
-- The spec seam: injected.topup (true / false; missing = off).
function Levels.topup()
 if injected then return injected.topup==true and Levels.on("track")end
 if RunService:IsServer()and not topupSwitch then return false end
 return workspace:GetAttribute(Levels.TopupAttribute)==true and Levels.on("track")
end
return table.freeze(Levels)
