-- The owner's test command replies (slice N1, artifacts/qa-2026-12-15-beta89/SLICE-N1-PLAN.md 1): TestReplyClient on
-- the server's TestReply remote. A separate LocalScript, as HatchAnnounce.client.lua: init.client.lua is at its
-- top-level local limit. The beta place and Studio only (the server's owner block is the only sender); the remote is
-- made when the owner joins, so it is watched for (never an endless WaitForChild for every other tester).
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local Places=require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Places"))
if game.PlaceId~=Places.Beta and not RunService:IsStudio()then return end
local Client=require(script.Parent:WaitForChild("TestReplyClient"))
local remotes=ReplicatedStorage:WaitForChild("Remotes")
local started=false
local function start(remote)
	if started or not remote:IsA("RemoteEvent")or remote.Name~=Client.Remote then return end
	started=true
	local ok,problem=pcall(Client.start,remote)
	if not ok then warn("[TestReply] not started: "..tostring(problem))end
end
local found=remotes:FindFirstChild(Client.Remote)
if found then start(found)else remotes.ChildAdded:Connect(start)end
