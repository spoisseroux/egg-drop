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
	-- batch 2 lane C: a level-99 line is not about paid random items: every player in the server reads it
	local viewers=if packet.kind=="level99"and self.d.everyone then self.d.everyone()else self.d.audience()
	if packet.kind=="golden"and self.d.everyone then viewers=self.d.everyone()end -- batch 2 lane B: everyone sees the guest
	if packet.kind=="potGolden"and self.d.everyone then viewers=self.d.everyone()end -- the pot's golden fruit: everyone, as level 99
	for _,viewer in ipairs(viewers or {})do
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
		everyone=function()return Players:GetPlayers()end, -- batch 2 lane C: the level-99 line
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

-- ── Batch 2 lane C: the level-99 line (HatchAnnounce.Level99; FABLE-BRIEFS-2 4.3) ─────────────────────────────────────
-- Fired from the 99 medal's award itself: Host.watch(board) runs after every nursery publish (init.server's
-- publishNursery) and compares the save's public levels with the ones it saw last on this board (kept on the board, so no
-- save field). A pet stat that crossed 99 between two looks (Medals.crossed: the starbloom tier) is one line, once: the
-- first look only records, so a rejoin, a load or a switch flip never replays an old 99. Only while Levels.topup() and
-- Levels.on("medals") are on (off: it still records, so turning it on later never floods old 99s).
function Host:reportLevel99(player,petId,stat)
	if not self.d.on()then return false end
	local userId=player and player.UserId
	local packet=Announce.level99Packet(userId,player and player.DisplayName,petId,stat)
	if not packet then return false end
	local held=Announce.level99Hit(packet)
	held.packet=packet
	if not self.queue:offer(-userId,held,self.d.clock())then return false end
	self:run()
	return true
end
-- Pure: the level-99 crossings between two {petId = {statId = level}} maps (nil before: none, it only records).
-- -> {{petId, stat}} in Medals.crossed's order.
function Host.level99s(before,after)
	if type(before)~="table"or type(after)~="table"then return {}end
	local Medals=require(Shared.Medals)
	local out={}
	for _,c in ipairs(Medals.crossed(before,after))do
		if c.tier=="starbloom"then table.insert(out,{petId=c.petId,stat=c.stat})end
	end
	return out
end
-- The public levels of a save ({petId = {statId = level}}), or nil.
function Host.levelsOf(state)
	local ok,levels=pcall(function()
		local Stats=require(script.Parent.StatState)
		local LevelGate=require(Shared.LevelGate)
		return LevelGate.levels(Stats.publicLevels(state).pets)
	end)
	return if ok and type(levels)=="table"then levels else nil
end
-- deps (specs): on() -> the top-up and medals both on, report(player, petId, stat).
function Host.watchWith(board,state,deps)
	if type(board)~="table"then return 0 end
	local after=Host.levelsOf(state)
	if not after then return 0 end
	local before=board.level99Seen
	board.level99Seen=after
	if before==nil or not deps.on()then return 0 end
	local sent=0
	for _,c in ipairs(Host.level99s(before,after))do
		if deps.report(board.player,c.petId,c.stat)then sent+=1 end
	end
	return sent
end
function Host.watch(board)
	if not shared or type(board)~="table"or type(board.nursery)~="table"then return 0 end
	local Levels=require(Shared.Levels)
	local ok,sent=pcall(Host.watchWith,board,board.nursery.state,{
		on=function()return Levels.topup()and Levels.on("medals")end,
		report=function(player,petId,stat)return shared:reportLevel99(player,petId,stat)end})
	return if ok then sent else 0
end
-- Spec seam: the one host (nil: none).
function Host.shared()return shared end
-- Batch 2 lane B: the golden guest came in (GuestDirector's arrival): its line, once, to everyone. -> held
function Host.golden()
	if not shared or not shared.d.on()then return false end
	local packet=Announce.goldenPacket()
	local held=Announce.goldenHit(packet)
	held.packet=packet
	if not shared.queue:offer(Announce.Golden.key,held,shared.d.clock())then return false end
	shared:run()
	return true
end

-- The sprout pot's golden fruit (HatchAnnounce.PotGolden; FABLE-BRIEFS-2 5.5): an accepted golden pick (PotHost:run, after
-- the write paid) holds its line, once. Gated as the level-99 line is: the rare hatch switch (Announce.on: the build flag
-- and `rare_hatch_say`), and the pot's own switch (no pick without Alive `sprout`). -> held
function Host:reportPotGolden(player)
	if not self.d.on()then return false end
	local userId=player and player.UserId
	local packet=Announce.potGoldenPacket(userId,player and player.DisplayName)
	if not packet then return false end
	local held=Announce.potGoldenHit(packet)
	held.packet=packet
	if not self.queue:offer(Announce.potGoldenKey(userId),held,self.d.clock())then return false end
	self:run()
	return true
end
function Host.potGolden(player)
	if not shared then return false end
	local ok,held=pcall(shared.reportPotGolden,shared,player)
	return ok and held==true
end

return Host
