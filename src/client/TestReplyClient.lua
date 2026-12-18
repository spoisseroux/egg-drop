-- The owner's test command replies, the client half (slice N1, artifacts/qa-2026-12-15-beta89/SLICE-N1-PLAN.md 1;
-- Spencer's beta (89) note 1: the commands were silent). The server (TestReply, inside init's beta/Studio owner block)
-- sends this owner alone one plain line on the TestReply remote; it shows as a system line in the chat window through
-- DashAnnounce's helper (TextChatService RBXGeneral, rich text escaped), in a cool blue so it never reads as the
-- garden's gold. Legacy chat: its own system message (ChatMakeSystemMessage); no chat window or no RBXGeneral: the
-- notification rail; and always the output. English only: an owner's test tool, never a player's words.
local Players=game:GetService("Players")
local Client={}
Client.Remote="TestReply" -- TestReply.Remote on the server
Client.Colour="#8FD3FF"
Client.Prefix="[Test] "
Client.Max=300
Client.RailSeconds=6

-- Pure: the line as shown (prefixed, capped), or nil for anything that is not a non-empty string.
function Client.line(text)
	if type(text)~="string"or text==""then return nil end
	if #text>Client.Max then text=string.sub(text,1,Client.Max).."..."end
	return Client.Prefix..text
end
-- Legacy chat's system message; false when this game is not on legacy chat.
function Client.legacy(text)
	local TextChatService=game:GetService("TextChatService")
	if TextChatService.ChatVersion~=Enum.ChatVersion.LegacyChatService then return false end
	game:GetService("StarterGui"):SetCore("ChatMakeSystemMessage",{Text=text,Color=Color3.fromHex(Client.Colour)})
	return true
end
-- Clip director v1: while the clean feed is on (ClipFeed sets the LocalPlayer's `ClipClean` attribute) a reply goes to
-- the output only, never the chat window, the rail or a take.
Client.CleanAttribute="ClipClean"
function Client.clean()
	local ok,on=pcall(function()
		local me=Players.LocalPlayer
		return me~=nil and me:GetAttribute(Client.CleanAttribute)==true
	end)
	return ok and on==true
end
-- deps (specs): chat(text, colour) -> bool (DashAnnounce.chat), legacy(text) -> bool, rail, owner, print(text), clean() -> bool.
-- -> "chat", "legacy", "rail", "output" (clean) or nil (the output only).
function Client.post(text,deps)
	deps=deps or {}
	local line=Client.line(text)
	if not line then return nil end
	pcall(deps.print or print,line)
	if(deps.clean or Client.clean)()==true then return "output"end
	local chat=deps.chat or function(t,c)return require(script.Parent.DashAnnounce).chat(t,c)end
	local ok,posted=pcall(chat,line,Client.Colour)
	if ok and posted==true then return "chat"end
	ok,posted=pcall(deps.legacy or Client.legacy,line)
	if ok and posted==true then return "legacy"end
	if deps.rail and deps.owner then
		local sent=pcall(deps.rail.enqueue,deps.owner,"testReply:"..line,{text=line,icon="•",duration=Client.RailSeconds})
		if sent then return "rail"end
	end
	return nil
end
-- Listens on the server's remote (TestReply.client.lua calls this once it exists).
function Client.start(remote)
	local owner=Instance.new("Folder")
	owner.Name="TestReplyRailOwner"
	owner.Parent=Players.LocalPlayer:WaitForChild("PlayerGui")
	remote.OnClientEvent:Connect(function(text)
		local ok,problem=pcall(Client.post,text,{rail=require(script.Parent.NotificationRail),owner=owner})
		if not ok then warn("[TestReply] "..tostring(problem))end
	end)
end

return Client
