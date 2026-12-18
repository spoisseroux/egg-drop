-- The sprout pot's host (batch 2 lane A; artifacts/handoff-2026-12/PLAN-2.md row "Sprout pot", which wins; Fable's brief
-- FABLE-BRIEFS-2 section 5). Server only. The client names a kind ("quick" | "slow" | "night") or nothing (the pick);
-- never a time, an amount or a pet.
--   plant / pick   checks, all the server's own: the switch (Alive `sprout`, frozen into the write), the packet, the save
--                  loaded and idle, graduated, the player in the garden and within SproutPot.Reach of the pot (the nest's
--                  place on this server: EggCorner and the landmark, as NestClient draws it), then THE HOLD: the pet out
--                  walks to its spot in front of the pot (GardenState:potHold; the stretch checked against the island's
--                  ground and the lead keep-outs) or, with no clear way, stands where it is (GardenState:momentHold), for
--                  SproutPot.PlantHold / PickHold s. No hold (the pet busy: a lead, the park, care, the dash, a call, a
--                  moment): refused "Busy", nothing written. Then one write (Hatching.potPlant / potPick); a refused write
--                  lets the pet go at once (GardenState:momentEnd).
-- Analytics: one event name, `sprout` (field 1 planted | picked | seed, field 2 the kind or the seed's source, field 3 for
-- a pick the hours waited past ripe, bucketed, and "golden"); the pot's Stars are an economy source ("Gameplay", "SproutPot").
local Shared=game:GetService("ReplicatedStorage").Shared
local Pot=require(Shared.SproutPot)

local Host={};Host.__index=Host
Host.Remote="SproutPot"
Host.MinGap=.5     -- s between a player's requests (closer: dropped unanswered)
Host.Sku="SproutPot"
Host.Hold=table.freeze({plant=Pot.PlantHold,pick=Pot.PickHold})
-- Answers the client words itself (PotClient); every other refusal reads as "Busy" there.
Host.Shown=table.freeze({Accepted=true,NoSeeds=true,NotRipe=true,Far=true,Busy=true,Planted=true,Empty=true})

-- d: boards (player -> board), nursery (HatchProgress), canProgress(board), publish(board), economy (optional), garden
-- (GardenState), ground(point, anchor) -> Vector3 | nil, keepOut() -> the lead keep-outs, point(player) -> the character
-- root's position or nil, guid(), on() (optional), clock() (optional, os.clock), frame() (optional: the pot's CFrame),
-- announce(player) (optional: the golden fruit's chat line; default HatchAnnounceHost.potGolden).
function Host.new(d)
	return setmetatable({d=d or {},last={},busy={},serial=0},Host)
end
function Host:on()
	if self.d.on then return self.d.on()==true end
	return require(Shared.Alive).on("sprout")
end
-- The pot's frame on this server (the nest's place now). Pure enough for specs: d.frame overrides it.
function Host:frame()
	if self.d.frame then return self.d.frame()end
	local Corner=require(Shared.EggCorner)
	local Land=require(Shared.NestLandmark)
	local on=Corner.on()
	local split=Corner.split()
	local spot=Corner.nestSpot(on,split)
	local landmark=Land.applies(Land.on(),on and spot==Corner.NestSpot)
	return Pot.frame(Pot.nestRoot(spot,if on then Corner.nestFacing()else require(Shared.Nest).Facing,spot.Y),landmark)
end
local function seqOf(packet)
	return if type(packet)=="table"and type(packet.seq)=="number"and packet.seq==packet.seq and packet.seq%1==0
		and packet.seq>=1 and packet.seq<=2147483647 then packet.seq else 0
end
local function reply(packet,status,reason,extra)
	local out={kind="reply",of=if type(packet)=="table"then packet.kind else nil,seq=seqOf(packet),status=status,reason=reason}
	if extra then for k,v in pairs(extra)do out[k]=v end end
	return out
end
local function idle(d,board)
	return board~=nil and not board.closing and d.canProgress(board)and not board.nurseryBusy and board.nursery~=nil
		and not board.nursery.busy and not board.nursery.pending
end
local function flat(a,b)
	if typeof(a)~="Vector3"or typeof(b)~="Vector3"then return math.huge end
	return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude
end
local function hoursBucket(seconds)
	if type(seconds)~="number"or seconds<3600 then return "0h"end
	if seconds<6*3600 then return "1-6h"end
	if seconds<24*3600 then return "6-24h"end
	return "24h+"
end
-- `sprout` (one name): field 1 what, field 2 the kind or source, field 3 the extra.
function Host:log(player,what,second,third)
	local Economy=self.d.economy
	if not Economy then return end
	local ok,problem=pcall(function()Economy.event(player,"sprout",1,{what,second,third})end)
	if not ok then warn("[Pot] event: "..tostring(problem))end
end
-- Send the notes the save's writes left (seed sources, plants and picks; Hatching.potNotes drains them).
function Host:flush(player,board)
	if not board or not board.nursery then return end
	local ok,list=pcall(self.d.nursery.potNotes,board.nursery)
	if not ok or type(list)~="table"then return end
	for _,note in ipairs(list)do
		if type(note)=="table"then
			if note.what=="seed"then self:log(player,"seed",note.source)
			elseif note.what=="planted"then self:log(player,"planted",note.kind)
			elseif note.what=="picked"then self:log(player,"picked",note.kind,hoursBucket(note.waited)..(if note.golden then ",golden"else ""))end
		end
	end
end

-- The hold: the pet walks to its spot in front of the pot and faces it, or stands where it is. -> true | false
function Host:hold(player,seconds)
	local d=self.d
	local garden=d.garden
	local uid=player.UserId
	local actor,input=garden.actors[uid],garden.inputs[uid]
	if not actor or not input then return false end
	local frame=self:frame()
	local stand=Pot.standAt(frame)
	local face=frame.Position
	local ok,held=pcall(function()
		if garden.potHold and d.ground then
			local Activity=require(Shared.GardenActivity)
			local sample=Activity.sample(actor,garden.options.now())
			local from=sample and sample.position or input.anchor
			local spot=d.ground(Vector3.new(stand.X,input.anchor.Y,stand.Z),input.anchor)
			local keep=d.keepOut and d.keepOut()or {}
			local KeepOut=require(Shared.GardenKeepOut)
			if typeof(spot)=="Vector3"and typeof(from)=="Vector3"and not KeepOut.hit(from,spot,keep,.3)then
				if garden:potHold(uid,spot,Vector3.new(face.X,spot.Y,face.Z),seconds)then return true end
			end
		end
		return garden:momentHold(uid,seconds)==true
	end)
	if ok and held then pcall(garden.publish,garden)end
	return ok and held==true
end
function Host:release(player)
	local garden=self.d.garden
	if garden and garden:momentEnd(player.UserId)then pcall(garden.publish,garden)end
end

-- A plant or pick request. -> the reply to send, or nil (dropped: too soon after the last, or no board).
function Host:request(player,packet)
	local d=self.d
	local uid=player.UserId
	local board=d.boards[player]
	if not board or board.closing then return nil end
	local now=(d.clock or os.clock)()
	if now-(self.last[uid]or -math.huge)<Host.MinGap then return nil end
	self.last[uid]=now
	if not self:on()then return reply(packet,"Rejected","Off")end
	local what=packet.kind
	if what=="plant"and not Pot.kind(packet.pot)then return reply(packet,"Rejected","Malformed")end
	if self.busy[uid]then return reply(packet,"Rejected","Busy")end
	if not idle(d,board)then return reply(packet,"Rejected","Busy")end
	if board.mode~="Room"then return reply(packet,"Rejected","Busy")end
	local State=require(script.Parent.PotState)
	if not State.graduated(board.nursery.state)then return reply(packet,"Rejected","NotGraduated")end
	local frame=self:frame()
	if flat(d.point(player),frame.Position)>Pot.Reach then return reply(packet,"Rejected","Far")end
	-- what the save says now (checked again inside the write): no hold for a request that cannot be written
	local view=State.read(board.nursery.state,board.nursery.adapter.now(),nil)
	if what=="plant"then
		if State.planted(view)then return reply(packet,"Rejected","Planted")end
		if view.seeds<1 then return reply(packet,"Rejected","NoSeeds")end
	else
		if not State.planted(view)then return reply(packet,"Rejected","Empty")end
		if not State.ripe(view,board.nursery.adapter.now())then return reply(packet,"Rejected","NotRipe")end
	end
	local petId=board.profile and board.profile.companionId
	if what=="pick"and type(petId)~="string"then return reply(packet,"Rejected","NoPet")end
	self.busy[uid]=true
	local ok,result=pcall(self.run,self,player,packet,board,what,petId)
	self.busy[uid]=nil
	if not ok then warn("[Pot] "..tostring(what)..": "..tostring(result));self:release(player);return reply(packet,"Rejected","Busy")end
	return result
end
-- The hold and the write (busy is held by the caller).
function Host:run(player,packet,board,what,petId)
	local d=self.d
	if not self:hold(player,Host.Hold[what])then return reply(packet,"Rejected","Busy")end
	self.serial+=1
	local operationId=(if d.guid then d.guid()else game:GetService("HttpService"):GenerateGUID(false))
	local on=self:on()
	local before=type(board.nursery.state.nectar)=="number"and board.nursery.state.nectar or 0
	board.nurseryBusy=true
	local called,ok,reason,info
	if what=="plant"then called,ok,reason,info=pcall(d.nursery.potPlant,board.nursery,operationId,packet.pot,on)
	else called,ok,reason,info=pcall(d.nursery.potPick,board.nursery,operationId,petId,on)end
	board.nurseryBusy=false
	if not called then warn("[Pot] write: "..tostring(ok));self:release(player);return reply(packet,"Rejected","Busy")end
	if not ok then
		self:release(player)
		return reply(packet,"Rejected",if Host.Shown[reason]then reason else "Busy")
	end
	pcall(d.publish,board)
	self:flush(player,board)
	local out={hold=Host.Hold[what]}
	if what=="plant"then
		out.pot=packet.pot
	elseif type(info)=="table"then
		out.fruit,out.golden,out.stars,out.xp=info.fruit,info.golden==true,info.stars or 0,info.xp or 0
		if (info.stars or 0)>0 and d.economy then
			local balance=type(board.nursery.state.nectar)=="number"and board.nursery.state.nectar or before+info.stars
			local Economy=d.economy
			local okS,problem=pcall(function()Economy.source(player,info.stars,balance,"Gameplay",Host.Sku)end)
			if not okS then warn("[Pot] source: "..tostring(problem))end
		end
		-- the golden fruit's chat line (FABLE-BRIEFS-2 5.5), once: this accepted pick is its only sender
		if info.golden==true then self:announce(player)end
	end
	return reply(packet,"Accepted",nil,out)
end
-- The golden fruit's line through the rare hatch queue (its Hold lands it after the eating). Never fails the pick.
function Host:announce(player)
	local d=self.d
	local ok,problem=pcall(function()
		if d.announce then return d.announce(player)end
		return require(script.Parent.HatchAnnounceHost).potGolden(player)
	end)
	if not ok then warn("[Pot] golden line: "..tostring(problem))end
end
-- The remote's one entry point: {kind = "plant", pot, seq} | {kind = "pick", seq}. -> the reply, or nil.
function Host:message(player,packet)
	if type(packet)~="table"then return nil end
	if packet.kind=="plant"or packet.kind=="pick"then return self:request(player,packet)end
	return nil
end
-- Every few seconds (init): the seed notes the other writes left (a round, a find, an away find).
function Host:step()
	for player,board in pairs(self.d.boards)do
		if not board.closing then pcall(self.flush,self,player,board)end
	end
end
function Host:remove(userId)self.last[userId],self.busy[userId]=nil,nil end

return Host
