-- Together (retention slice 14, PLAN-RETENTION row 14): the server's friend cache and the award's candidate. Server only;
-- the client never claims a friend or a round length.
--   Friendship  Player:IsFriendsWithAsync, pcall'd, asked once per pair of user ids for this server's life (a pair, either
--               way round). An error is not cached and counts as "not friends" until a later ask answers. Asks run in
--               their own thread: a round's first drop warms its player's pairs, so the answer is in by the end.
--   candidate   at the round's settle, from the cache only (never yields): {friend = true, seconds} when another player in
--               the server now is a known friend, else nil (nothing read or written by the award). `seconds` is the
--               server's own clock from the first drop. HatchProgress freezes it into the award candidate, so a retry
--               (or the close-drain path, which passes the same boost) pays the same.
-- Guests and the same user never count (user ids above 0, two different ones).
local Players=game:GetService("Players")
local Host={}
Host.__index=Host

function Host.new(deps)
	return setmetatable({d=deps or {},known={},asking={}},Host)
end
local function pairKey(a,b)
	if a>b then a,b=b,a end
	return tostring(a)..":"..tostring(b)
end
local function userId(player)
	if player==nil then return nil end
	local ok,id=pcall(function()return player.UserId end)
	return if ok and type(id)=="number"and id>0 and id%1==0 then id else nil
end
function Host:players()
	if self.d.players then return self.d.players()end
	return Players:GetPlayers()
end
-- true | false | nil (an error: not cached).
function Host:check(player,otherId)
	if self.d.check then return self.d.check(player,otherId)end
	local ok,yes=pcall(player.IsFriendsWithAsync,player,otherId)
	if not ok then return nil end
	return yes==true
end
function Host:spawn(fn)
	if self.d.spawn then return self.d.spawn(fn)end
	task.spawn(fn)
end
-- The cached answer for a pair: true | false | nil (never asked, or still asking).
function Host:pair(a,b)
	if type(a)~="number"or type(b)~="number"or a==b then return nil end
	return self.known[pairKey(a,b)]
end
-- Ask once for this pair (no-op when answered or asking).
function Host:ask(player,other)
	local a,b=userId(player),userId(other)
	if not a or not b or a==b then return end
	local key=pairKey(a,b)
	if self.known[key]~=nil or self.asking[key]then return end
	self.asking[key]=true
	self:spawn(function()
		local ok,answer=pcall(self.check,self,player,b)
		self.asking[key]=nil
		if ok and answer~=nil then self.known[key]=answer==true end
	end)
end
-- Retention slice 11 v1 (TreatHost): the pair's answer now, from the cache or (not yet answered) one ask in this thread
-- (yields; cached the same way, an error not cached). -> true | false | nil (an error: not friends this time).
function Host:friends(player,other)
	local a,b=userId(player),userId(other)
	if not a or not b or a==b then return false end
	local key=pairKey(a,b)
	local known=self.known[key]
	if known~=nil then return known end
	local ok,answer=pcall(self.check,self,player,b)
	if ok and answer~=nil then self.known[key]=answer==true;return answer==true end
	return nil
end
-- Ask about every other player in the server now.
function Host:warm(player)
	for _,other in ipairs(self:players())do
		if other~=player then self:ask(player,other)end
	end
end
-- A known friend in the server now (from the cache only), or nil.
function Host:friendHere(player)
	local a=userId(player)
	if not a then return nil end
	for _,other in ipairs(self:players())do
		local b=userId(other)
		if b and b~=a and self.known[pairKey(a,b)]==true then return other end
	end
	return nil
end
-- The award's Together candidate for a round that settles at `now` and started at `startedAt` (the same clock).
function Host:candidate(player,startedAt,now)
	self:warm(player) -- a pair not answered yet counts for a later round
	if type(startedAt)~="number"or type(now)~="number"or startedAt~=startedAt or now~=now then return nil end
	if not self:friendHere(player)then return nil end
	return {friend=true,seconds=math.max(0,math.floor(now-startedAt))}
end
-- The round's clock on the server's board (code review): `start` at the first drop (clears any end left from an earlier
-- round), `ended` when the round ends (the first call wins, so a lockstep payout held for the save, settled later by the
-- Heartbeat or the close, still measures to the round's real end), `take` at the settle: startedAt, endedAt (the end, or
-- `now` when none was marked: a server-run round settles as it ends), both cleared.
function Host.start(board,now)
	board.togetherAt,board.togetherEndAt=now,nil
end
function Host.ended(board,now)
	if board.togetherEndAt==nil then board.togetherEndAt=now end
end
function Host.take(board,now)
	local startedAt,endedAt=board.togetherAt,board.togetherEndAt or now
	board.togetherAt,board.togetherEndAt=nil,nil
	return startedAt,endedAt
end
-- "/together": one line for the owner's test reply.
function Host:describe(player,on,count,cap)
	local friend=self:friendHere(player)
	local asked,yes=0,0
	local a=userId(player)
	for _,other in ipairs(self:players())do
		local b=userId(other)
		if a and b and b~=a then
			local known=self.known[pairKey(a,b)]
			if known~=nil then asked+=1 end
			if known==true then yes+=1 end
		end
	end
	return string.format("[Together] switch %s; friend here: %s (%d of %d others answered, %d friends); today %d of %d",
		if on then "ON" else "OFF", if friend then tostring(friend.Name) else "none", asked, math.max(0,#self:players()-1), yes,
		count or 0, cap or 5)
end

local shared=nil
function Host.shared()
	if not shared then shared=Host.new()end
	return shared
end

return Host
