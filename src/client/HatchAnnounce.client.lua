-- Server-wide rare hatch (2026-11-30; Spencer: "something quick to build and push to live is server wide rare hatch
-- notifications etc"): the chat line and star burst when anyone in the server hatches an Epic or Sparkle item
-- (HatchAnnounceClient). A separate LocalScript, as DeckNet.client.lua: init.client.lua is at its top-level local limit.
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Flags=require(ReplicatedStorage.Shared.FeatureFlags)
if Flags.RareHatchAnnounce~=true then return end
local Announce=require(ReplicatedStorage.Shared.HatchAnnounce)
local remote=ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(Announce.Remote,120)
if not remote then warn("[RareHatch] no remote; no rare hatch lines this session");return end
local ok,problem=pcall(require(script.Parent.HatchAnnounceClient).start,remote)
if not ok then warn("[RareHatch] not started: "..tostring(problem))end
