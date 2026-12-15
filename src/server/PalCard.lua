-- The PalCard writer (retention slice 12a, artifacts/handoff-2026-12/PLAN-RETENTION.md "12a PalCard" row, which wins over
-- Fable's brief FABLE-BRIEFS-RETENTION 6 / 12a). Data only: nobody sees a card yet. Later slices read them (13b friends'
-- pals as guests, 12b the Pals screen), so this is what a friend may see of your pal while you are offline.
--
-- Store and key: DataStore `PalCard_v1`, key `u_<userId>` (one key per player, the user id in a fixed pattern, so a
-- right-to-be-forgotten request is one key; register the template `u_{UserId}` for PalCard_v1 in Creator Hub > Data
-- Stores Manager > RTBF Deletion), and every SetAsync passes {userId} as its userIds argument.
-- Studio: an in-memory store (as ProgressStore), never a real DataStore.
--
-- The card (v1), ids only, never text a player typed (there is none: names are NameCatalog piece ids) and never the
-- display name (read it live from Roblox when it is shown):
--   v  1                              the card's version
--   p  "pip"                          the pal with you (profile.companionId): its species / catalogue id
--   k  {a, b, x, m, f, c, o}          its look, from the public appearance token every client already draws: a main
--                                     colour, b second colour, x body mix, m worn paint finish, f finish, c the charm's
--                                     shape (only when shown), o outfit item ids (at most 4, sorted). Doses left out.
--   n  {"biscuit", "sprout"}          its name as NameCatalog piece ids (at most 4); none: the species name
--   g  1..5                           G2's shown stage (GrowState.token, only while `grow` is on)
--   d  n                              Days together count
--   l  n                              the pal's total level (StatState.publicLevels)
--   t  os.time()                      when it was written (never part of the change check)
-- Never on it: Stars, purchases, what is owned but not worn, play time, today's Daily best (the Daily board's own
-- OrderedDataStore already holds it and it would change the card on every Daily).
--
-- When it writes (the plan): only from a publish while the save is Ready; at most once every Gap seconds and only when
-- the card changed; once more at leave, AFTER the save's release, in pcall, only when it changed and only while the
-- SetIncrementAsync budget is at least Reserve. Errors are swallowed and logged: a card never blocks or fails a save.
-- About 3 writes a session (the join, maybe one change, the leave).
--
-- Switch: Alive `palcard` (explicit `=false` default: off on live with no key; on in the beta place and Studio through
-- Alive.BetaDefaults). Off: nothing is built, no DataStore is opened, nothing is written or read.
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local Card={}
Card.Version=1
Card.StoreName="PalCard_v1"
Card.Prefix="u_"
Card.Gap=300          -- s between two publish writes of one player's card
-- SetIncrementAsync budget kept for the saves: UpdateAsync (every save and lease write) draws on the same Set budget
-- (and the Get one), so a card only spends what is left above this. The leave write keeps one more per release still
-- pending on this server (Card.reserve), and is skipped outright while the server shuts down.
Card.Reserve=10
Card.ReadReserve=20   -- GetAsync budget kept for save loads before a card is read
Card.CacheSeconds=300 -- a read card is kept this long
Card.MissSeconds=60   -- a failed or missing read is kept this long (fail closed, never hammered)
Card.CacheMax=200     -- read cards kept at most (expired ones go first, then the soonest to expire)
Card.ReadWait=10      -- s a second read of the same id waits for the one in flight (then nil)
Card.MaxBytes=400     -- the encoded card's ceiling (a real card is well under 300)
Card.IdMax=40
Card.Outfit=4
Card.NamePieces=4

local function id(value)
	return type(value)=="string"and #value>=1 and #value<=Card.IdMax and string.match(value,"^[%w_%-]+$")~=nil
end
local function count(value,high)return type(value)=="number"and value==value and value%1==0 and value>=0 and value<=high end
local function copy(value)
	if type(value)~="table"then return value end
	local out={}
	for k,v in pairs(value)do out[k]=copy(v)end
	return out
end

function Card.key(userId)
	if not count(userId,2^53)or userId<1 then return nil end
	return Card.Prefix..string.format("%d",userId)
end
-- The switch (pcall: a broken Alive reads off).
function Card.on()
	local ok,on=pcall(function()return require(ReplicatedStorage.Shared.Alive).on("palcard")end)
	return ok and on==true
end

-- Pure: the card's look from one pet's public appearance token (PetAppearance.public(...)[petId]).
function Card.look(token)
	if type(token)~="table"then return nil end
	local k={}
	local a=if id(token.mainColour)then token.mainColour elseif id(token.body)then token.body else nil
	local b=if id(token.secondaryColour)then token.secondaryColour elseif id(token.secondary)then token.secondary else nil
	k.a,k.b=a,b
	if id(token.bodyMix)then k.x=token.bodyMix end
	if id(token.paintMat)then k.m=token.paintMat end
	if id(token.finish)then k.f=token.finish end
	if token.charmVisible==true and id(token.charmShape)then k.c=token.charmShape end
	if type(token.wearables)=="table"then
		local seen,o={},{}
		for _,item in pairs(token.wearables)do
			if id(item)and not seen[item]then seen[item]=true;table.insert(o,item)end
		end
		table.sort(o)
		while #o>Card.Outfit do table.remove(o)end
		if #o>0 then k.o=o end
	end
	return k
end

-- Pure: a fixed-order text of everything but `t` (the change check; JSON key order is not promised).
function Card.signature(card)
	if type(card)~="table"then return ""end
	local k=type(card.k)=="table"and card.k or {}
	local parts={tostring(card.v),tostring(card.p),tostring(k.a),tostring(k.b),tostring(k.x),tostring(k.m),tostring(k.f),tostring(k.c),
		if type(k.o)=="table"then table.concat(k.o,",")else "",if type(card.n)=="table"then table.concat(card.n,",")else "",
		tostring(card.g),tostring(card.d),tostring(card.l)}
	return table.concat(parts,"|")
end
function Card.size(card)
	local ok,text=pcall(function()return game:GetService("HttpService"):JSONEncode(card)end)
	return if ok and type(text)=="string"then #text else math.huge
end

-- Pure: is this a card a reader may use? (a later build's extra keys are allowed; v must be a number we can read)
function Card.valid(card)
	if type(card)~="table"or not count(card.v,1000)or card.v<1 or not id(card.p)then return false end
	if card.k~=nil then
		if type(card.k)~="table"then return false end
		for _,key in ipairs({"a","b","x","m","f","c"})do if card.k[key]~=nil and not id(card.k[key])then return false end end
		if card.k.o~=nil then
			if type(card.k.o)~="table"or #card.k.o>Card.Outfit then return false end
			for _,item in ipairs(card.k.o)do if not id(item)then return false end end
		end
	end
	if card.n~=nil then
		if type(card.n)~="table"or #card.n>Card.NamePieces then return false end
		for _,piece in ipairs(card.n)do if not id(piece)then return false end end
	end
	for _,key in ipairs({"g","d","l","t"})do if card[key]~=nil and not count(card[key],2^40)then return false end end
	return true
end

-- The card for a save (the hatching state) and its profile (companionId, petAppearanceSaved, whiteSecond), or nil.
-- `token` (specs) stands in for the appearance token. Reads only; never writes the state.
function Card.build(state,profile,token)
	if type(state)~="table"or type(profile)~="table"then return nil end
	local petId=profile.companionId
	if not id(petId)then return nil end
	local Eggs=require(ReplicatedStorage.Shared.EggCatalog)
	if not Eggs.isOwned(state.inventoryMask or 0,petId)then return nil end
	if token==nil then
		local tokens=require(script.Parent.PetAppearance).public(profile,state.hues,state.petHues,state.petMaterials,state.petToys,
			state.petFeatures,petId,state.petWearables,state)
		token=tokens and tokens[petId]
	end
	local card={v=Card.Version,p=petId,k=Card.look(token)}
	local okN,pieces=pcall(function()return require(script.Parent.NameState).petName(state,petId)end)
	if okN and type(pieces)=="table"then
		local n={}
		for _,piece in ipairs(pieces)do if id(piece)and #n<Card.NamePieces then table.insert(n,piece)end end
		if #n>0 then card.n=n end
	end
	if type(token)=="table"and count(token.grow,5)and token.grow>=1 then card.g=token.grow end
	local okD,view=pcall(function()return require(script.Parent.DaysState).read(state,nil,state.stamps)end)
	if okD and type(view)=="table"and view.present and count(view.n,2^31)then card.d=view.n end
	local okL,levels=pcall(function()return require(script.Parent.StatState).publicLevels(state)end)
	local row=okL and type(levels)=="table"and type(levels.pets)=="table"and levels.pets[petId]
	if type(row)=="table"and count(row.total,2^31)then card.l=row.total end
	-- Over the ceiling (never with catalogue ids): drop the outfit, then the name; still over: no card.
	if Card.size(card)>Card.MaxBytes and card.k then card.k.o=nil end
	if Card.size(card)>Card.MaxBytes then card.n=nil end
	if Card.size(card)>Card.MaxBytes then return nil end
	return card
end

-- A board's card (init's publish hook): the hatching state and profile the publish just sent.
function Card.fromBoard(board)
	local nursery=type(board)=="table"and board.nursery
	return Card.build(nursery and nursery.state,board and board.profile)
end

-- The real services, opened lazily: nothing is asked of DataStoreService until a switched-on write or read.
local function memoryStore()
	local data,ids={},{}
	return{data=data,ids=ids,
		SetAsync=function(_,key,value,userIds)data[key]=copy(value);ids[key]=copy(userIds);return "memory"end,
		GetAsync=function(_,key)return copy(data[key])end}
end
function Card.realDeps()
	local store=nil
	return{
		on=Card.on,
		store=function()
			if store==nil then
				store=if RunService:IsStudio()then memoryStore()else game:GetService("DataStoreService"):GetDataStore(Card.StoreName)
			end
			return store
		end,
		budget=function(kind)
			if RunService:IsStudio()then return math.huge end
			return game:GetService("DataStoreService"):GetRequestBudgetForRequestType(Enum.DataStoreRequestType[kind])
		end,
		now=os.time,warn=warn,spawn=task.spawn,wait=task.wait,
	}
end

-- The Set budget a card write must leave: Reserve, plus one for each release still pending (`pending`, init's closing count).
function Card.reserve(pending)
	return Card.Reserve+(if type(pending)=="number"and pending==pending and pending>0 then math.floor(pending)else 0)
end

-- deps: on(), store() -> {SetAsync(self, key, value, userIds), GetAsync(self, key)}, budget(kind) (kind:
-- "SetIncrementAsync" | "GetAsync"), now() (s), warn(text), spawn(fn), wait(s) (a read waiting on one in flight).
function Card.new(deps)
	local self={entries={},cache={},cached=0,reading={},writes=0,shuttingDown=false}
	local function say(text)pcall(deps.warn,"[PalCard] "..text)end
	local function on()local ok,v=pcall(deps.on);return ok and v==true end
	local function budget(kind)
		local ok,left=pcall(deps.budget,kind)
		return if ok and type(left)=="number"then left else -1
	end
	-- One SetAsync with {userId}. -> ok. Never throws.
	local function write(userId,card)
		local key=Card.key(userId)
		if not key then return false end
		local ok,problem=pcall(function()
			local store=deps.store()
			store:SetAsync(key,card,{userId})
		end)
		if ok then self.writes+=1 else say("write "..key..": "..tostring(problem))end
		return ok
	end

	-- The publish hook: `ready` is the save's status == "Ready" (and the board not closing); build() makes the card.
	-- -> what happened ("off", "notReady", "none", "same", "busy", "gap", "budget", "writing").
	function self:note(userId,ready,build)
		if not on()then return "off"end
		if self.shuttingDown then return "shutdown"end
		if ready~=true then return "notReady"end
		local e=self.entries[userId]
		if not e then e={lastAt=-math.huge};self.entries[userId]=e end
		local okB,card=pcall(build)
		-- code review 3: a build that throws is said once per entry (a session), never on every publish
		if not okB then
			if not e.buildWarned then e.buildWarned=true;say("build: "..tostring(card))end
			return "none"
		end
		if not Card.valid(card)then return "none"end
		local sig=Card.signature(card)
		e.card,e.sig=card,sig
		if sig==e.writtenSig or sig==e.flightSig then return "same"end
		if e.flightSig then return "busy"end
		local now=deps.now()
		if now-e.lastAt<Card.Gap then return "gap"end
		if budget("SetIncrementAsync")<Card.Reserve then return "budget"end
		e.lastAt,e.flightSig=now,sig
		local out=copy(card);out.t=now
		local okS,problem=pcall(deps.spawn,function()
			local ok=write(userId,out)
			if ok then e.writtenSig=sig end
			e.flightSig=nil
		end)
		if not okS then e.flightSig=nil;say("spawn: "..tostring(problem))end
		return "writing"
	end

	-- code review 5: init takes the player's entry out at closeBoard, before anything can throw (CloseProgress.drain), so
	-- a close that never finishes leaks nothing and a rejoin to this server starts a fresh entry. -> the entry or false.
	function self:take(userId)
		local e=self.entries[userId]
		self.entries[userId]=nil
		return e or false
	end
	-- code review 1: BindToClose calls this first; from then on no card is written (the saves have the budget).
	function self:shutdown()self.shuttingDown=true end
	-- The leave write (init's close task, spawned AFTER CloseProgress.drain released the save). `released`: the drain's
	-- ok and "Released". `pending`: releases still pending on this server (each keeps one more of the Set budget).
	-- `taken`: the entry take() gave (false: none); nil takes it now. The gap does not apply (a short session's change is
	-- not lost); only the last card built while Ready is written.
	-- -> what happened ("off", "shutdown", "notReleased", "none", "same", "budget", "written", "failed").
	function self:leave(userId,released,pending,taken)
		local e=if taken==nil then self:take(userId)else taken
		if not on()then return "off"end
		if self.shuttingDown then return "shutdown"end
		if released~=true then return "notReleased"end
		if not e or not e.card then return "none"end
		if e.sig==e.writtenSig or e.sig==e.flightSig then return "same"end
		if budget("SetIncrementAsync")<Card.reserve(pending)then return "budget"end
		local out=copy(e.card);out.t=deps.now()
		return if write(userId,out)then "written"else "failed"
	end

	-- UNUSED until 13b / 12b. A friend's card, or nil (fails closed: off, junk, a failed read, low budget). Cached.
	function self:read(userId)
		if not on()then return nil end
		local key=Card.key(userId)
		if not key then return nil end
		local now=deps.now()
		local hit=self.cache[userId]
		if hit and now<hit.til then return copy(hit.card)end
		-- code review 4: a second read of the same id waits for the one in flight (one GetAsync), up to ReadWait s
		local flight=self.reading[userId]
		if flight then
			local waited=0
			while not flight.done and waited<Card.ReadWait do
				local okW=pcall(deps.wait,.1)
				if not okW then break end
				waited+=.1
			end
			return if flight.done then copy(flight.card)else nil
		end
		if budget("GetAsync")<Card.ReadReserve then return nil end
		flight={done=false}
		self.reading[userId]=flight
		local ok,value=pcall(function()return deps.store():GetAsync(key)end)
		local card=if ok and Card.valid(value)then copy(value)else nil
		if not ok then say("read "..key..": "..tostring(value))end
		self:remember(userId,card,deps.now())
		flight.card,flight.done=card,true
		self.reading[userId]=nil
		return copy(card)
	end
	-- The read cache: at most CacheMax ids. Expired ones go first; still full, the one soonest to expire.
	function self:remember(userId,card,now)
		if self.cache[userId]==nil then
			if self.cached>=Card.CacheMax then
				for id,row in pairs(self.cache)do
					if now>=row.til then self.cache[id]=nil;self.cached-=1 end
				end
			end
			if self.cached>=Card.CacheMax then
				local soonest,til=nil,math.huge
				for id,row in pairs(self.cache)do if row.til<til then soonest,til=id,row.til end end
				if soonest~=nil then self.cache[soonest]=nil;self.cached-=1 end
			end
			self.cached+=1
		end
		self.cache[userId]={card=copy(card),til=now+(if card then Card.CacheSeconds else Card.MissSeconds)}
	end

	-- The owner's /palcard line: this player's card as last built, and whether it is written.
	function self:describe(userId)
		if not on()then return "[PalCard] off here (alive palcard)"end
		local e=self.entries[userId]
		if not e or not e.card then return "[PalCard] on; no card yet (a pal with you and a Ready save)"end
		local c=e.card
		local state=if e.sig==e.writtenSig then "written"elseif e.flightSig then "writing"else "changed, waiting for the 5 min gap or leave"
		return string.format("[PalCard] %s %s | %s | look %s/%s%s | stage %s | Day %s | Lv %s | %s (writes this server %d, %d bytes)",
			Card.key(userId)or "?",c.p,if c.n then table.concat(c.n," ")else "(species name)",tostring(c.k and c.k.a),tostring(c.k and c.k.b),
			if c.k and c.k.o then " +"..table.concat(c.k.o,",")else "",tostring(c.g),tostring(c.d),tostring(c.l),state,self.writes,Card.size(c))
	end
	return self
end

-- Pure: is this message the owner's /palcard command? true or nil.
function Card.parse(message)
	return if type(message)=="string"and string.match(string.lower(message),"^%s*/palcard%s*$")then true else nil
end

-- The server's one tracker (init's hooks) and the reader later slices use.
local shared=nil
function Card.shared()
	if shared==nil then shared=Card.new(Card.realDeps())end
	return shared
end
-- UNUSED until 13b / 12b: a player's card from the store, or nil. pcall'd and cached; fails closed.
function Card.read(userId)
	local ok,card=pcall(function()return Card.shared():read(userId)end)
	return if ok then card else nil
end
return Card
