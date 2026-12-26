-- A simpler start (Shared.Unlocks; Onboard `unlocks`): which side systems this player sees now. The one place the client
-- asks: open(id) for a side system, eggOpen(egg) for a tile on Hatch eggs. No announcements in this build.
--   The switch is captured once per session, after the config has loaded: until OnboardConfig publishes, every Onboard part
--     reads false, so `unlocks` off means nothing until another part reads on (Settle s of it, as the attributes arrive one
--     by one). Until then, and with the switch off, everything is open.
--   Snapshots: the owner's (OwnerSnapshot), and only a usable one ("Ready" or "Retrying"); any other keeps the last good.
--   Open stays open for the session: what a player has seen is never taken away.
-- Every answer fails open. Callers ask through a guarded require for the same reason: hiding must never break a screen.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Onboard=require(Shared:WaitForChild("Onboard"))
local Unlocks=require(Shared:WaitForChild("Unlocks"))
local Client={Settle=1}
local clock=os.clock
local captured,loadedAt=nil,nil -- captured: the session's switch, true or false; nil until it is known
local good=nil                  -- the last usable snapshot
local seen={}                   -- ids and "egg:<egg>" that were open this session
local shut={}                   -- the snapshot each one was last closed on (stations ask every frame)

function Client.switch()
	if captured~=nil then return captured end
	if Onboard.on("unlocks")then captured=true;return true end
	local loaded=false
	for _,feature in ipairs(Onboard.Features)do if Onboard.on(feature)then loaded=true;break end end
	if not loaded then loadedAt=nil;return nil end
	loadedAt=loadedAt or clock()
	if clock()-loadedAt>=Client.Settle then captured=false end
	return captured
end
function Client.state()
	local now=require(script.Parent.OwnerSnapshot).read()
	if type(now)=="table"and(now.status=="Ready"or now.status=="Retrying")then good=now end
	return good
end
local function ask(key,rule,id)
	if Client.switch()~=true or seen[key]then return true end
	local state=Client.state()
	if not state then return true end
	if shut[key]==state then return false end
	if rule(id,state,{on=true,order3=Onboard.order3On(),stampCard=Onboard.stampCardOn()})then seen[key]=true;shut[key]=nil;return true end
	shut[key]=state
	return false
end
local function guarded(key,rule,id)
	local ok,open=pcall(ask,key,rule,id)
	return not ok or open==true
end
function Client.open(id)return guarded(tostring(id),Unlocks.open,id)end
function Client.eggOpen(egg)return guarded("egg:"..tostring(egg),Unlocks.eggOpen,egg)end
-- Hatch eggs' list with only the open tiles: `order` itself when all are open; never an empty list.
function Client.openEggs(order)
	local out={}
	for _,egg in ipairs(order)do if Client.eggOpen(egg)then table.insert(out,egg)end end
	return if #out>0 and #out<#order then out else order
end
-- Specs: a new session. now: their clock; switch: a known switch (false: the Studio specs of today's screens, whatever
-- the save), nil: captured as in the game.
function Client.reset(now,switch)
	clock=now or os.clock
	captured,loadedAt,good=switch,nil,nil
	table.clear(seen);table.clear(shut)
end
return Client
