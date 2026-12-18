-- Server-wide rare hatch (2026-11-30), the client half. Spencer: "something quick to build and push to live is server
-- wide rare hatch notifications etc". The server (HatchAnnounceHost) sends one packet to everyone who may see it (the
-- hatcher too): {kind="hatch", userId, name (DisplayName), item (catalogue name), itemKind, word, percent}.
--   the line   a coloured system message in the chat window (DashAnnounce.chat, the Garden Dash path: TextChatService
--              RBXGeneral, rich text escaped), in this player's language when the cloud table has the key
--              (DashAnnounce.format). Legacy chat or the chat window off: the notification rail instead.
--   the burst  one ParticleEmitter burst of stars over the hatcher's head, for anyone within Near studs of it; its part
--              is gone after Life seconds. Reduced Motion: no burst. Silent: the hatcher's own reveal sound plays once.
-- Every step is protected; a packet that fails is dropped with one warning.
local Players=game:GetService("Players")
local Debris=game:GetService("Debris")
local Shared=game:GetService("ReplicatedStorage").Shared
local Announce=require(Shared.HatchAnnounce)
local Client={}
Client.Near=150   -- studs from the camera to the hatcher: nearer sees the burst
Client.Life=3     -- seconds before the burst's part is removed
Client.Count=24   -- stars in the burst
Client.Lift=2.6   -- studs over the head
Client.RailSeconds=5
Client.Texture="rbxasset://textures/particles/sparkles_main.dds" -- the built-in spark the garden finds burst with
Client.Folder="EggDropRareHatch"

local warned=false
local function warnOnce(problem)
	if warned then return end
	warned=true
	warn("[RareHatch] "..tostring(problem))
end

-- The line. deps: chat(text, colour) -> bool (specs replace it), translator, rail (NotificationRail), owner (the rail's
-- owner folder). Answers "chat", "rail" or nil.
function Client.post(packet,deps)
	deps=deps or {}
	local Dash=require(script.Parent.DashAnnounce)
	local translator=deps.translator
	local text,key,word=Announce.text(packet,function(k,v)return Dash.format(k,v,translator)end)
	if not text then return nil end
	local ok,posted=pcall(deps.chat or Dash.chat,text,Announce.chatColour(word)) -- batch 2 lane C: a level-99 line's stat colour
	if ok and posted==true then return "chat"end
	if not ok then warnOnce("chat message: "..tostring(posted))end
	if deps.rail and deps.owner then
		local sent=pcall(deps.rail.enqueue,deps.owner,key..":"..tostring(packet.userId),{text=text,icon="•",duration=Client.RailSeconds})
		if sent then return "rail"end
	end
	return nil
end

-- Pure: whether this viewer draws the burst (the hatcher's head this many studs from the camera, Reduced Motion).
function Client.sees(distance,reduced)
	return reduced~=true and type(distance)=="number"and distance==distance and distance<=Client.Near
end
local function reducedMotion()
	local ok,on=pcall(function()return game:GetService("GuiService").ReducedMotionEnabled end)
	return ok and on==true
end
local function folder()
	local found=workspace:FindFirstChild(Client.Folder)
	if found then return found end
	local made=Instance.new("Folder")
	made.Name=Client.Folder
	made.Parent=workspace
	return made
end
-- The burst over the hatcher (local parts only, nothing replicates). -> true when it drew.
function Client.burst(packet)
	if type(packet)~="table"or type(packet.userId)~="number"then return false end
	local word=Announce.word(packet.word)
	if not word or not Announce.eligible(word,packet.percent)then return false end
	local player=Players:GetPlayerByUserId(packet.userId)
	local character=player and player.Character
	local head=character and(character:FindFirstChild("Head")or character:FindFirstChild("HumanoidRootPart"))
	local camera=workspace.CurrentCamera
	if not head or not head:IsA("BasePart")or not camera then return false end
	local at=head.Position+Vector3.new(0,Client.Lift,0)
	if not Client.sees((camera.CFrame.Position-at).Magnitude,reducedMotion())then return false end
	local part=Instance.new("Part")
	part.Name="RareHatchBurst"
	part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch,part.CastShadow=true,false,false,false,false
	part.Transparency=1
	part.Size=Vector3.new(.2,.2,.2)
	part.CFrame=CFrame.new(at)
	local tint=Announce.Colours[word]or Announce.Colours.sparkle
	local e=Instance.new("ParticleEmitter")
	e.Texture=Client.Texture
	e.Rate=0
	e.Color=ColorSequence.new(Color3.new(1,1,1),tint)
	e.LightEmission,e.LightInfluence=1,0
	e.Lifetime=NumberRange.new(.6,1.1)
	e.Speed=NumberRange.new(5,9)
	e.SpreadAngle=Vector2.new(180,180)
	e.Drag=3
	e.Acceleration=Vector3.new(0,-4,0)
	e.Rotation=NumberRange.new(0,360)
	e.RotSpeed=NumberRange.new(-120,120)
	e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.7),NumberSequenceKeypoint.new(.3,.55),NumberSequenceKeypoint.new(1,0)})
	e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.7,.1),NumberSequenceKeypoint.new(1,1)})
	e.Parent=part
	part.Parent=folder()
	e:Emit(Client.Count)
	Debris:AddItem(part,Client.Life)
	return true
end

-- Slice R1 (rare_hatch_party): the garden's party for the same packet (RareHatchParty). Off, or the party module
-- failing in any way: today's burst exactly. On: the party's plan says whether the burst draws (a busy viewer, Reduced
-- Motion: the chat line only) and adds the fountain, hops, petals and sound. -> "burst" | "party" | nil.
function Client.celebrate(packet)
	if type(packet)=="table"and packet.kind=="level99"then return Client.level99(packet)end -- batch 2 lane C
	-- the pot's golden fruit (FABLE-BRIEFS-2 5.5): the same Epic garden reaction (pets within 60 studs turn and hop once)
	if type(packet)=="table"and packet.kind=="potGolden"then return Client.level99(packet)end
	if type(packet)=="table"and packet.kind=="golden"then return nil end -- batch 2 lane B: the line only (GuestClient rings the bell)
	local ok,Party=pcall(require,script.Parent.RareHatchParty)
	local plan=nil
	if ok then
		local got,found=pcall(Party.planFor,packet)
		if got then plan=found else warnOnce(found)end
	end
	if plan==nil then return if Client.burst(packet)then "burst"else nil end
	if plan.burst then Client.burst(packet)end
	local played,problem=pcall(Party.play,packet,plan)
	if not played then warnOnce(problem)end
	return "party"
end

-- Batch 2 lane C (FABLE-BRIEFS-2 4.3): a level-99 line's garden moment. The party's Epic plan for this viewer (its
-- switch, a free viewer, Reduced Motion, AliveBudget), without the fountain, petals, shooting star or wave: free pets
-- within 60 studs turn and hop once, and two chimes a fifth apart (HatchAnnounce.Level99.sounds). No burst. A viewer who
-- is not free (deck, reveal, onboarding) reads the line only. -> "level99" | nil.
function Client.level99Plan(plan)
	if type(plan)~="table"then return nil end
	local out=table.clone(plan)
	out.fountain=nil;out.petals=0;out.shooting=false;out.wave=false
	if out.hops>1 then out.hops=1 end
	if #(out.sounds or {})>0 then out.sounds=Announce.Level99.sounds end
	return out
end
function Client.level99(packet)
	local ok,Party=pcall(require,script.Parent.RareHatchParty)
	if not ok then return nil end
	local got,plan=pcall(Party.planFor,{word="epic",userId=packet.userId})
	if not got or plan==nil then return nil end
	plan=Client.level99Plan(plan)
	local played,problem=pcall(Party.play,packet,plan)
	if not played then warnOnce(problem)end
	return "level99"
end

-- Listens on the server's remote (HatchAnnounce.client.lua calls this once).
function Client.start(remote)
	local Dash=require(script.Parent.DashAnnounce)
	local player=Players.LocalPlayer
	local owner=Instance.new("Folder")
	owner.Name="RareHatchRailOwner"
	owner.Parent=player:WaitForChild("PlayerGui")
	remote.OnClientEvent:Connect(function(packet)
		local ok,problem=pcall(Client.post,packet,{translator=Dash.translator(),rail=require(script.Parent.NotificationRail),owner=owner})
		if not ok then warnOnce(problem)end
		ok,problem=pcall(Client.celebrate,packet)
		if not ok then warnOnce(problem)end
	end)
	Dash.translator()
end

return Client
