-- Server-wide rare hatch (2026-11-30), the server half. Spencer: "something quick to build and push to live is server
-- wide rare hatch notifications etc". The rules, words and queue are HatchAnnounce (shared); this decides from the
-- server's own save and odds and sends. Nothing here trusts the client: the name is the player's DisplayName, the item,
-- tier and chance come from the egg's odds as the server rolled them, and a hit only reaches the queue after the save
-- wrote it (never a replay). Nothing here can reach a hatch: every hook is protected and a failure is one warning.
--
--   hooks (init.server)  the rack eggs (Outfit, Toy Colour, Deck, daily Toy, Paint / Customization): rackBefore reads
--                        the egg's odds before the roll, rack() reports the saved record against them. The Names Egg:
--                        names() with a fresh saved receipt (also one the background retry settled).
--   not hooked           the Snack Egg (its top size, Feast, is 10% with pity), the Sleepy Nest / Bonus egg and the gift
--                        eggs (fixed gifts, no odds), pet eggs (every recipe is retired: no rare pet to roll).
--   audience             every player whose paid random items are not restricted (PaidRandomPolicy resolved false):
--                        the players who see egg odds and roll; a restricted player (or one not resolved yet) never
--                        gets the line or the burst, as they never roll.
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Shared=ReplicatedStorage.Shared
local Announce=require(Shared.HatchAnnounce)
local Host={}
Host.__index=Host
Host.Tick=.5 -- seconds between looks at the queue while something is held

-- deps: clock(), on(), audience() -> {players}, fire(player, packet), spawn(fn), wait(seconds), warn(text); config
-- (optional: Announce's numbers for the queue, specs shorten them).
function Host.new(deps)
	return setmetatable({d=deps,queue=Announce.Queue.new(deps.config),running=false,warned=false},Host)
end
-- A saved hatch's hit ({rarity, percent, item, kind}) for this player. The packet is built now (the name as it is now),
-- held by the queue and sent when the rules allow. -> true when it was held.
function Host:report(player,hit)
	if not self.d.on()or type(hit)~="table"then return false end
	local userId=player and player.UserId
	local packet=Announce.packet(userId,player and player.DisplayName,hit)
	if not packet then return false end
	local held=table.clone(hit)
	held.packet=packet
	if not self.queue:offer(userId,held,self.d.clock())then return false end
	self:run()
	return true
end
-- One look at the queue: the packet sent now (to the audience), or nil.
function Host:flush()
	local out=self.queue:take(self.d.clock())
	if not out or not self.d.on()then return nil end
	local packet=out.hit.packet
	for _,viewer in ipairs(self.d.audience()or {})do
		local ok,problem=pcall(self.d.fire,viewer,packet)
		if not ok then self:warnOnce(problem)end
	end
	return packet
end
function Host:warnOnce(problem)
	if self.warned then return end
	self.warned=true
	pcall(self.d.warn,"[RareHatch] "..tostring(problem))
end
function Host:run()
	if self.running then return end
	self.running=true
	self.d.spawn(function()
		while self.queue:pending()do
			self.d.wait(Host.Tick)
			local ok,problem=pcall(self.flush,self)
			if not ok then self:warnOnce(problem)end
		end
		self.running=false
	end)
end
-- A player left: their per-player gap is forgotten (a line already held still goes: it was earned here).
function Host:forget(userId)self.queue.sent[userId]=nil end

-- The rack eggs ---------------------------------------------------------------------------------------------------
Host.RackKinds=table.freeze({outfit="outfit",toycolour="toy",toy="toy",deck="item",paint="item"})
-- The egg's odds for this request before the roll (RackState.Eggs[egg].view over this save), or nil: the switch off, a
-- fixed (restricted) request, a malformed day, a broken field. Read-only.
-- frozen (optional, slice R1): {glimmer}, the caller's one read of rack_glimmer (the same one HatchProgress.rackEgg
-- freezes into its candidate); nil reads the switch here.
function Host.rackBefore(state,egg,request,frozen)
	if not Announce.on()or type(request)~="table"or request.mode~="random"then return nil end
	local ok,view=pcall(function()
		local RackState=require(script.Parent.RackState)
		local Rack=require(Shared.DailyRack)
		local entry=RackState.Eggs[egg]
		local day=Rack.dayArg(request.day)
		if not entry or day==nil or type(request.petId)~="string"then return nil end
		local c={petId=request.petId,day=day,mode="random",wings=if egg=="outfit"and Rack.on("wings")then true else nil,
			glimmer=if egg~="paint"then nil elseif type(frozen)=="table"then(if frozen.glimmer==true then true else nil)
				elseif Rack.on("glimmer")then true else nil} -- slice R1: the Glimmer row (rack_glimmer)
		return(entry.view(state,c))
	end)
	return if ok then view else nil
end
-- Pure: the hit for a saved rack record ({egg, item, rarity}) against the odds read before its roll, or nil.
function Host.rackHit(before,egg,record)
	if type(record)~="table"or type(record.item)~="string"or record.egg~=egg then return nil end
	local hit=Announce.fromView(before,record.item,Host.RackKinds[egg]or "item")
	if not hit then return nil end
	-- the saved tier is the truth (the view's agrees unless the save changed under it)
	if type(record.rarity)=="string"then hit.rarity=record.rarity end
	return hit
end

-- The Names Egg ---------------------------------------------------------------------------------------------------
-- Pure: the hit for a fresh Names Egg receipt (NameState.publicReceipt), or nil: a fixed pick, a duplicate piece (it
-- gives nothing), an unknown piece.
function Host.nameHit(receipt)
	if type(receipt)~="table"or receipt.kind~="egg"or receipt.mode~="r"or receipt.dup==true then return nil end
	local Names=require(Shared.NameCatalog)
	local piece=receipt.piece
	local item=type(piece)=="string"and Names.text(piece)or nil
	if not item then return nil end
	local rarity=if type(receipt.rarity)=="string"then receipt.rarity else Names.rarity(piece)
	return {rarity=rarity,percent=Names.percent(piece),item=item,kind="name"}
end

-- The Photo pill (slice R1, architect row 7) -----------------------------------------------------------------------
-- Analytics only: the hatcher's taps on the Photo pill after a rare hatch, one event `rare_photo` with the action in
-- field 1 ("photo" | "share" | "save": FABLE-BRIEFS 3.4, taps and nothing else). Whitelisted, at most PhotoCap of each
-- action a session, only while rare_hatch_share is on. Nothing is granted, saved or counted toward anything.
Host.PhotoActions=table.freeze({photo=true,share=true,save=true})
Host.PhotoCap=10
-- -> true when it was logged. `Economy` (specs): EconomyAnalytics' stand-in.
function Host.photo(player,board,value,Economy)
	if type(board)~="table"or not Announce.extraOn("share")then return false end
	local action=if type(value)=="table"then value.action else value
	if type(action)~="string"or not Host.PhotoActions[action]then return false end
	board.rarePhotoTaps=board.rarePhotoTaps or {}
	local n=(board.rarePhotoTaps[action]or 0)+1
	if n>Host.PhotoCap then return false end
	board.rarePhotoTaps[action]=n
	Economy=Economy or require(script.Parent.EconomyAnalytics)
	local ok,problem=pcall(function()Economy.event(player,"rare_photo",1,{action})end)
	if not ok then warn("[RareHatch] rare_photo: "..tostring(problem))end
	return ok
end

-- The one host in the game ----------------------------------------------------------------------------------------
local shared=nil
-- options.audience() -> the players who may see the line (init.server: the boards whose random items are not
-- restricted). Creates ReplicatedStorage.Remotes.HatchAnnounce and starts the switch. Ceiling off: nothing.
function Host.start(options)
	if shared or not Announce.ceiling()then return false end
	options=options or {}
	local remotes=ReplicatedStorage:WaitForChild("Remotes")
	local remote=remotes:FindFirstChild(Announce.Remote)
	if not remote then
		remote=Instance.new("RemoteEvent")
		remote.Name=Announce.Remote
		remote.Parent=remotes
	end
	shared=Host.new({clock=os.clock,on=Announce.on,spawn=task.spawn,wait=task.wait,warn=warn,
		audience=options.audience or function()return Players:GetPlayers()end,
		fire=function(player,packet)remote:FireClient(player,packet)end})
	Players.PlayerRemoving:Connect(function(player)shared:forget(player.UserId)end)
	local ok,problem=pcall(function()require(script.Parent.HatchAnnounceConfig).start()end)
	if not ok then warn("[RareHatch] config not started: "..tostring(problem))end
	return true
end
-- init.server's hooks. Each is protected: a rare hatch line can never break a hatch.
function Host.rack(player,before,egg,record)
	if not shared or before==nil then return false end
	local ok,held=pcall(function()return shared:report(player,Host.rackHit(before,egg,record))end)
	return ok and held==true
end
function Host.names(player,receipt)
	if not shared then return false end
	local ok,held=pcall(function()return shared:report(player,Host.nameHit(receipt))end)
	return ok and held==true
end

return Host
