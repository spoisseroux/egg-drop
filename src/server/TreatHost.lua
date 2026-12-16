-- Treats v1's host (retention slice 11 v1; artifacts/handoff-2026-12/PLAN-RETENTION.md row "11 v1 Treats", which wins;
-- Fable's brief FABLE-BRIEFS-RETENTION 8). Server only; the client names a target pet (PetHello's request shape) and a
-- fixed sticker id, never text, a friend or an amount.
--   give     checks, all the server's own: the switch (Alive `treats`, frozen into both writes), the packet, not your own
--            pet, the target pet as the card saw it (owner, pet, character and pet generations: else Stale), the
--            sender's account 7 days or older, the two pals within 40 studs, a Roblox friend (TogetherHost's per-pair
--            cache, asked here when not answered yet), both saves loaded and idle, and the receiver able to take one more
--            today. Then two writes: the sender's allowance (Hatching.treatSend), then the receiver's credit
--            (Hatching.treatGet, keyed treat:<sender>:<day>). The day is read once and used by both.
--            A sender whose allowance for this friend is already spent today (FriendLimit) completes the credit when the
--            friend's save does not have it yet (a send cut off mid-way: the friend left, a store error); the key pays it
--            at most once. A receiver who left between the writes: the allowance stays spent (fail closed), "Missed".
--   opened   the receiver opened the sticker choice (logged once a treat)
--   thanks   the receiver's sticker (paw, heart or star), once a treat, any time this session: the sticker pops over both
--            pals on both screens and the sender hears "{name} says thanks!"
-- Analytics: one event name, `Treat` (field 1 sent / opened / thanks, field 2 "here" in v1, field 3 the sticker); the
-- receiver's Stars are an economy source ("Gameplay", "Treat").
local Rules=require(game:GetService("ReplicatedStorage").Shared.PetHelloRules)
local State=require(script.Parent.TreatState)

local Host={};Host.__index=Host
Host.Remote="Treat"
Host.MinGap=.5   -- s between a player's give requests (closer: dropped unanswered)
Host.Keep=64     -- treats remembered for their thanks (oldest dropped first)
Host.Sku="Treat"
-- Answers the client shows as their own line (TreatClient); every other refusal reads as "Missed".
Host.Shown=table.freeze({Accepted=true,FriendLimit=true,Limit=true,Far=true})

-- d: boards (player -> board), nursery (HatchProgress), canProgress(board), publish(board), economy, friends
-- (TogetherHost), garden ({actors, inputs, position}), on(), fire(player, packet), player(userId), point(player) (the
-- character root's position or nil), now() (the garden's clock), clock() (os.clock), dayOf(now).
function Host.new(d)
	return setmetatable({d=d or {},serial=0,last={},busy={},treats={},order={}},Host)
end
function Host:on()
	if self.d.on then return self.d.on()==true end
	return require(game:GetService("ReplicatedStorage").Shared.Alive).on("treats")
end
local function seqOf(packet)
	return if type(packet)=="table"and Rules.whole(packet.seq,1,2147483647)then packet.seq else 0
end
local function reply(packet,status,reason,extra)
	local out={kind="reply",seq=seqOf(packet),status=status,reason=reason}
	if extra then for k,v in pairs(extra)do out[k]=v end end
	return out
end
local function idle(d,board)
	return board~=nil and not board.closing and d.canProgress(board)and not board.nurseryBusy and board.nursery~=nil
		and not board.nursery.busy and not board.nursery.pending
end
-- `Treat` (one name): field 1 what, field 2 where ("here" in v1), field 3 the sticker.
function Host:log(player,what,sticker)
	local Economy=self.d.economy
	if not Economy then return end
	local ok,problem=pcall(function()Economy.event(player,"Treat",1,{what,"here",sticker})end)
	if not ok then warn("[Treat] event: "..tostring(problem))end
end
function Host:remember(t)
	self.serial+=1
	t.id=self.serial
	self.treats[t.id]=t
	table.insert(self.order,t.id)
	while #self.order>Host.Keep do self.treats[table.remove(self.order,1)]=nil end
	return t.id
end
local function flat(a,b)
	if typeof(a)~="Vector3"or typeof(b)~="Vector3"then return math.huge end
	return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude
end

-- A give request. -> the reply to send the sender, or nil (dropped: too soon after the last, or no board).
function Host:give(player,packet)
	local d=self.d
	local uid=player.UserId
	local board=d.boards[player]
	if not board or board.closing then return nil end
	local now=(d.clock or os.clock)()
	if now-(self.last[uid]or -math.huge)<Host.MinGap then return nil end
	self.last[uid]=now
	if not self:on()then return reply(packet,"Rejected","Off")end
	if not Rules.validPacket(packet)then return reply(packet,"Rejected","Malformed")end
	if self.busy[uid]then return reply(packet,"Rejected","Busy")end
	local ownerId=packet.ownerId
	if ownerId==uid then return reply(packet,"Rejected","Own")end
	local other=d.player(ownerId)
	local target=other and d.boards[other]
	if not target or target.closing then return reply(packet,"Rejected","Gone")end
	local garden=d.garden
	local actor,input=garden.actors[ownerId],garden.inputs[ownerId]
	if not actor or not input or not input.alive or not input.owned or actor.petId~=packet.petId or input.petId~=actor.petId
		or actor.characterId~=packet.characterId or input.characterId~=actor.characterId
		or actor.petGeneration~=packet.petGeneration or(input.petGeneration or 0)~=actor.petGeneration then
		return reply(packet,"Rejected","Stale")
	end
	local age=0
	pcall(function()age=player.AccountAge end)
	if type(age)~="number"or age<State.MinAccountDays then return reply(packet,"Rejected","Young")end
	local clockNow=d.now()
	local at=garden:position(actor,clockNow)
	local mine=garden.actors[uid]
	local from=if mine then garden:position(mine,clockNow)else nil
	if typeof(from)~="Vector3"then from=d.point(player)end
	if flat(from,at)>State.Range then return reply(packet,"Rejected","Far")end
	self.busy[uid]=true
	local ok,result=pcall(self.run,self,player,packet,board,other,target,actor.petId)
	self.busy[uid]=nil
	if not ok then warn("[Treat] give: "..tostring(result));return reply(packet,"Rejected","Missed")end
	return result
end
-- The friend check and the two writes (busy is held by the caller).
function Host:run(player,packet,board,other,target,petId)
	local d=self.d
	local uid=player.UserId
	local friend=d.friends:friends(player,other) -- may yield: everything below is checked again
	if friend~=true then return reply(packet,"Rejected","NotFriend")end
	if d.boards[player]~=board or d.boards[other]~=target or target.closing then return reply(packet,"Rejected","Gone")end
	if not idle(d,board)or not idle(d,target)then return reply(packet,"Rejected","Busy")end
	local on=self:on()
	if not on then return reply(packet,"Rejected","Off")end
	local day=d.dayOf(board.nursery.adapter.now())
	-- Before the sender spends: the friend's save can take one more today (MaxGot, another server's tomorrow).
	local can,why=State.canTake(target.nursery.state,day,uid)
	if not can then return reply(packet,"Rejected",if why=="Full"then "Missed"else "Busy")end
	-- 1. The sender's allowance.
	board.nurseryBusy=true
	local called,ok,reason,info=pcall(d.nursery.treatSend,board.nursery,packet.ownerId,day,on)
	board.nurseryBusy=false
	if not called then warn("[Treat] send: "..tostring(ok));return reply(packet,"Rejected","Missed")end
	if ok then
		pcall(d.publish,board)
		if type(info)=="table"and info.sent==false then return reply(packet,"Rejected","Limit")end
	elseif reason=="FriendLimit"then
		-- spent earlier today: finish a cut-off send, else this friend's pal has had it
		if d.boards[other]~=target or State.has(target.nursery.state,day,uid)then return reply(packet,"Rejected","FriendLimit")end
	elseif reason=="Limit"then return reply(packet,"Rejected","Limit")
	else return reply(packet,"Rejected",if reason=="Retrying"or reason=="Pending"or reason=="Busy"or reason=="RevisionChanged"then "Busy"else "Missed")end
	-- 2. The receiver's credit (it may have left, or got busy, during the first write).
	if d.boards[other]~=target or not idle(d,target)then return reply(packet,"Rejected","Missed")end
	local before=type(target.nursery.state.nectar)=="number"and target.nursery.state.nectar or 0
	target.nurseryBusy=true
	local called2,ok2,reason2,got=pcall(d.nursery.treatGet,target.nursery,uid,day,petId,on)
	target.nurseryBusy=false
	if not called2 then warn("[Treat] credit: "..tostring(ok2));return reply(packet,"Rejected","Missed")end
	if not ok2 then
		if reason2=="AlreadyTreated"then return reply(packet,"Rejected","FriendLimit")end
		return reply(packet,"Rejected","Missed")
	end
	pcall(d.publish,target)
	local stars=if type(got)=="table"and type(got.stars)=="number"then got.stars else 0
	if stars>0 and d.economy then
		local balance=type(target.nursery.state.nectar)=="number"and target.nursery.state.nectar or before+stars
		local Economy=d.economy
		local okS,problem=pcall(function()Economy.source(other,stars,balance,"Gameplay",Host.Sku)end)
		if not okS then warn("[Treat] source: "..tostring(problem))end
	end
	self:log(player,"sent")
	local id=self:remember({from=uid,to=packet.ownerId,petId=petId,fromPet=board.profile and board.profile.companionId or nil})
	pcall(d.fire,other,{kind="got",id=id,from=uid,stars=stars,petId=petId})
	return reply(packet,"Accepted",nil,{id=id,to=packet.ownerId})
end
-- The receiver's "opened" and "thanks" (nothing saved; v1 thanks are for this session only).
function Host:answer(player,packet)
	local d=self.d
	if type(packet)~="table"or not Rules.whole(packet.id,1,2147483647)then return end
	local t=self.treats[packet.id]
	if not t or t.to~=player.UserId then return end
	if packet.kind=="opened"then
		if not t.opened then t.opened=true;self:log(player,"opened")end
		return
	end
	if packet.kind~="thanks"or t.thanked or not State.sticker(packet.sticker)then return end
	t.thanked=true
	self:log(player,"thanks",packet.sticker)
	local pop={kind="sticker",id=t.id,sticker=packet.sticker,from=player.UserId,to=t.from}
	pcall(d.fire,player,pop)
	local sender=d.player(t.from)
	if sender then pcall(d.fire,sender,pop)end
end
-- The remote's one entry point: {kind = "give" | "opened" | "thanks", ...}. -> the reply for the sender, or nil.
function Host:message(player,packet)
	if type(packet)~="table"then return nil end
	if packet.kind=="give"then return self:give(player,packet)end
	if packet.kind=="opened"or packet.kind=="thanks"then self:answer(player,packet)end
	return nil
end
-- Forget a leaving player (their thanks owed and owing go too).
function Host:remove(userId)
	self.last[userId],self.busy[userId]=nil,nil
	for id,t in pairs(self.treats)do
		if t.from==userId or t.to==userId then
			self.treats[id]=nil
			local at=table.find(self.order,id)
			if at then table.remove(self.order,at)end
		end
	end
end
-- "/treat": one line for the owner's test reply.
function Host:describe(player,view,on)
	local friends,asked,yes=self.d.friends,0,0
	local a=player.UserId
	for _,other in ipairs(friends:players())do
		local b=other.UserId
		if b~=a then
			local known=friends:pair(a,b)
			if known~=nil then asked+=1 end
			if known==true then yes+=1 end
		end
	end
	local age=0
	pcall(function()age=player.AccountAge end)
	return string.format("[Treat] switch %s; account %d days (needs %d); friends here %d of %d answered; today sent %d of %d, got %d (paid %d of %d)%s",
		if on then "ON" else "OFF",age,State.MinAccountDays,yes,asked,#view.sent,State.SendCap,#view.got,view.paid,State.PaidCap,
		if view.closed then ", the field reads closed (repaired by the next treat)" elseif view.full then ", closed today" else "")
end

return Host
