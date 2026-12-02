-- Deck v2 Daily boards (2026-12-02, Fable DECK-V2-DESIGN C): each player's best Daily score today, kept in the day's
-- OrderedDataStore (DeckDaily.storeName: userId -> best, written only on an improvement, at most once per 30 s a player,
-- as a max so a slower write never lowers a best), a "Here" list (this server's players, live) and a "Top today" list
-- (the store's top 20, refreshed every 60 s). Every store call is pcall'd (Studio has no DataStore access: the boards
-- then show this server only). The lists are published as JSON for the client ({n = name, s = score, u = userId}).
-- deps: store(name) -> OrderedDataStore | nil, now(), names(userIds) -> {[userId] = displayName}, publish(key, json).
local DeckDaily=require(game:GetService("ReplicatedStorage").Shared.DeckDaily)
local Board={}
Board.__index=Board
Board.WriteGap,Board.TopGap,Board.HereSize=30,60,10

function Board.new(deps)
	return setmetatable({deps=deps,day=nil,best={},names={},pending={},lastWrite={},top={},topAt=-math.huge,loaded={},peeked={}},Board)
end
local function score(n)return if type(n)=="number"and n==n and n>=0 and n<1e9 then math.floor(n)else 0 end
-- A new game day starts every list fresh.
function Board:roll(now)
	local day=DeckDaily.day(now)
	if day~=self.day then
		self.day=day;self.best={};self.pending={};self.lastWrite={};self.top={};self.topAt=-math.huge;self.loaded={};self.peeked={}
	end
	return day
end
function Board:store()
	local name=DeckDaily.storeName(self.day)
	if not name or not self.deps.store then return nil end
	local ok,store=pcall(self.deps.store,name)
	return if ok then store else nil
end
-- A joining player's saved best today (async-safe: never lowers a best recorded meanwhile).
function Board:load(userId,name)
	self:roll(self.deps.now())
	self.names[userId]=name
	if self.loaded[userId]then return self.best[userId]end
	self.loaded[userId]=true
	local store=self:store()
	if store then
		local ok,value=pcall(function()return store:GetAsync(tostring(userId))end)
		if ok and score(value)>(self.best[userId]or 0)then self.best[userId]=score(value)end
	end
	return self.best[userId]
end
-- A finished Daily round: true when it beats today's best (queued for the store).
function Board:record(userId,name,value,day)
	self:roll(self.deps.now())
	if day~=nil and day~=self.day then return false end -- a round from yesterday counts for yesterday only
	self.names[userId]=name or self.names[userId]
	value=score(value)
	if value<=(self.best[userId]or 0)then return false end
	self.best[userId]=value
	self.pending[userId]=value
	return true
end
function Board:bestOf(userId)return self.best[userId]or 0 end
Board.PeekGap,Board.PeekBudget=300,40
-- Friends board: someone's best today (this server's, else the day's store), store reads cached server-wide for PeekGap
-- (a miss caches 0) and skipped while the GetAsync budget is under PeekBudget (deps.budget() -> number | nil).
function Board:peek(userId,now)
	if self.best[userId]then return self.best[userId]end
	local cached=self.peeked[userId]
	if cached and now-cached.at<Board.PeekGap then return cached.s end
	local store=self:store()
	if not store then return 0 end
	if self.deps.budget then
		local ok,left=pcall(self.deps.budget)
		if ok and type(left)=="number"and left<Board.PeekBudget then return if cached then cached.s else 0 end
	end
	local day=self.day
	local ok,value=pcall(function()return store:GetAsync(tostring(userId))end)
	if self.day~=day then return 0 end -- code review: the day rolled during the read (yesterday's best never caches as today's)
	if not ok then return if cached then cached.s else 0 end
	self.peeked[userId]={s=score(value),at=now}
	return score(value)
end
-- Writes the queued bests (at most once per WriteGap a player), as a max.
-- `sync` writes everything now, in order (server close). A failed write is queued again (code review).
function Board:flush(now,sync)
	local store=nil
	for userId,value in pairs(self.pending)do
		if sync or now-(self.lastWrite[userId]or -math.huge)>=Board.WriteGap then
			store=store or self:store()
			self.pending[userId]=nil;self.lastWrite[userId]=if sync then 0 else now
			if store then
				local function write()
					local ok=pcall(function()store:UpdateAsync(tostring(userId),function(old)return math.max(score(old),value)end)end)
					if not ok and(self.pending[userId]or 0)<value then self.pending[userId]=value end
				end
				if sync then write()else task.spawn(write)end
			end
		end
	end
end
-- Pure: the Here list for these present players (userId -> name), best first, at most HereSize.
function Board.hereList(best,present,size)
	local list={}
	for userId,name in pairs(present)do
		local s=best[userId]
		if s and s>0 then table.insert(list,{u=userId,n=name,s=s})end
	end
	table.sort(list,function(a,b)if a.s~=b.s then return a.s>b.s end;return a.u<b.u end)
	while #list>(size or Board.HereSize)do table.remove(list)end
	return list
end
-- Pure: the Friends list: the viewer and their friends (userId -> name) with a best today, best first, at most `size`.
-- `bests` (userId -> score) holds every best known (this server's and the store's).
function Board.friendsList(bests,me,meName,friends,size)
	local list={}
	local function add(userId,name)
		local s=bests[userId]
		if s and s>0 then table.insert(list,{u=userId,n=name,s=s})end
	end
	add(me,meName)
	for userId,name in pairs(friends)do if userId~=me then add(userId,name)end end
	table.sort(list,function(a,b)if a.s~=b.s then return a.s>b.s end;return a.u<b.u end)
	while #list>(size or Board.HereSize)do table.remove(list)end
	return list
end
-- A player's place on the Here list (1 = first), or nil.
function Board.placeOf(list,userId)for i,e in ipairs(list)do if e.u==userId then return i end end;return nil end
function Board:refreshTop(now)
	if now-self.topAt<Board.TopGap then return false end
	self.topAt=now
	local store=self:store()
	if not store then return false end
	local ok,pages=pcall(function()return store:GetSortedAsync(false,DeckDaily.BoardSize)end)
	if not ok or not pages then return false end
	local ok2,page=pcall(function()return pages:GetCurrentPage()end)
	if not ok2 or type(page)~="table"then return false end
	local ids,list={}, {}
	for _,entry in ipairs(page)do
		local userId=tonumber(entry.key)
		if userId then table.insert(ids,userId);table.insert(list,{u=userId,s=score(entry.value)})end
	end
	-- code review: only ask for names not seen yet (cached across refreshes)
	local unknown={}
	for _,userId in ipairs(ids)do if not self.names[userId]then table.insert(unknown,userId)end end
	if self.deps.names and #unknown>0 then
		local okN,found=pcall(self.deps.names,unknown)
		if okN and type(found)=="table"then for userId,name in pairs(found)do self.names[userId]=name end end
	end
	for _,e in ipairs(list)do e.n=self.names[e.u]or "Player"end
	self.top=list
	return true
end
return Board
