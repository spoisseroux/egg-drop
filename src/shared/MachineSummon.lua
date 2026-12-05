-- Beta 61 row 12 (Spencer: "when a player is hatching an egg but is away from the machine it should teleport them there,
-- and then show the egg coming out of the machine, before the 2d hatch animation"). An egg bought from Hatch eggs opened
-- away from the machine (the Pocket menu) first brings the player to the machine's front, facing it, so the machine's
-- crank and the egg coming out (EggMachineClient's capsule shot) play before the reveal, never the pocket version.
-- The client asks ("machineSummon" on HatchRequest, sent just before the buy on the same remote); the server decides
-- (MachineSummonHost: the rules below, then the move). Never mid-round (the deck), never in a Dash (queued or racing),
-- never sitting, never with no live character, never when already near. Pure: no clock, no world reads.
local Summon={}

Summon.Range=24      -- farther than this from the machine's body: summoned (EggMachineClient.PocketRange)
Summon.Ahead=4.5     -- the stand spot, machine-local studs in front (+Z) of its base centre: outside its prompt box
Summon.Cooldown=1.5  -- a second ask this soon after a move is refused
Summon.Fresh=3       -- the client treats its own ask as moved for this long (the capsule shot, not the pocket version)
Summon.Action="machineSummon"
-- Retention slice 3 (SLICE3-BRIEF R4, Onboard `gifthere`; architect review 4): the first gift's hop. The ask carries
-- {hop = id} (a client id, HopIdMax characters at most); the server answers that id, moved or not ({moved, reason,
-- hop}), and brings the Bear along to the machine's BearSpot (EggCorner). A buy's plain ask and its answer are as before.
Summon.HopIdMax=40
-- Fable render review fix 2 (SLICE3-RENDER-REVIEW.md): the hop lands the Bear in the landing shot (at the BearSpot it
-- stood behind the globe). The camera keeps its garden heading through the move, so the client sends that heading with
-- the ask ({hop, look}); the Bear goes HopBear.distance studs beside the stand spot, at 90 degrees off the line to the
-- machine, on the side nearer the camera. No heading: Fable's fallback, toward the camera of a player facing the
-- machine (machine-local +Z), HopBear.angle off that line.
Summon.HopBear=table.freeze({distance=3,angle=math.rad(30)})
-- Pure: a flat unit heading from the ask's `look` (a finite Vector3 with some flat length), or nil.
function Summon.look(value)
	local v=type(value)=="table"and value.look or nil
	if typeof(v)~="Vector3"or v.X~=v.X or v.Z~=v.Z or math.abs(v.X)>1e3 or math.abs(v.Z)>1e3 then return nil end
	local flat=Vector3.new(v.X,0,v.Z)
	if flat.Magnitude<.1 then return nil end
	return flat.Unit
end
-- Pure: the Bear's hop spot, machine-local. machine: the machine's frame (only its rotation is read), look: a flat
-- camera heading (world) or nil.
function Summon.hopBearOffset(machine,look)
	local h=Summon.HopBear
	if typeof(machine)=="CFrame"and typeof(look)=="Vector3"then
		-- the camera looks along `look`: the side whose offset points back at the camera (most negative dot) is in front
		local right=machine:VectorToWorldSpace(Vector3.new(1,0,0))
		local side=if right:Dot(look)<=0 then 1 else -1
		return Vector3.new(side*h.distance,0,Summon.Ahead)
	end
	return Vector3.new(math.sin(h.angle)*h.distance,0,Summon.Ahead+math.cos(h.angle)*h.distance)
end
-- Pure: the hop id an ask carries, or nil (a buy's plain ask, anything malformed).
function Summon.hopId(value)
	if type(value)~="table"then return nil end
	local id=value.hop
	if type(id)~="string"or #id<1 or #id>Summon.HopIdMax then return nil end
	return id
end
-- Pure (client): does this answer complete the hop asked as `id`? -> "moved" (the move happened, or the player was
-- already near: straight to the machine), "refused", or nil (not this hop's answer: a buy's {moved = true} never counts).
function Summon.hopAnswer(packet,id)
	if type(packet)~="table"or type(id)~="string"or packet.hop~=id then return nil end
	if packet.moved==true or packet.reason=="Near"then return "moved"end
	return "refused"
end

-- Where the character's pivot goes: Ahead in front of the machine's frame (its model pivot, +Z the front), lifted by
-- `lift` (hip height and half the root), looking flat at the machine.
function Summon.standFrame(machine,lift)
	local spot=(machine*CFrame.new(0,0,Summon.Ahead)).Position+Vector3.new(0,tonumber(lift)or 3,0)
	local base=machine.Position
	return CFrame.lookAt(spot,Vector3.new(base.X,spot.Y,base.Z))
end
-- Away from the machine (the pocket version would play)?
function Summon.away(root,body)
	if typeof(root)~="Vector3"or typeof(body)~="Vector3"then return false end
	return(root-body).Magnitude>Summon.Range
end
-- The server's rules. f: {machine (bool: the corner's model is in the world), alive, seated, mode ("Room" in the
-- garden), dash (queued or racing), closing, away, since (seconds since this player's last move), canHatch (code review,
-- beta 61: Stars for the cheapest egg, a free egg or a gift ready; never a free teleport)}. ok, reason.
function Summon.allowed(f)
	if type(f)~="table"then return false,"Invalid"end
	if f.closing then return false,"Closing"end
	if f.canHatch~=true then return false,"CannotHatch"end
	if not f.machine then return false,"NoMachine"end
	if f.mode~="Room"then return false,"InRound"end
	if f.dash then return false,"InDash"end
	if not f.alive then return false,"NoCharacter"end
	if f.seated then return false,"Seated"end
	if not f.away then return false,"Near"end
	if type(f.since)=="number"and f.since<Summon.Cooldown then return false,"Throttled"end
	return true
end
-- Able to hatch now? f: {stars, cheapest (the cheapest egg's price), free (banked free eggs), gift (a gift ready)}.
function Summon.canHatch(f)
	if type(f)~="table"then return false end
	if f.gift==true or(tonumber(f.free)or 0)>0 then return true end
	local cheapest=tonumber(f.cheapest)
	return cheapest~=nil and(tonumber(f.stars)or 0)>=cheapest
end
-- The cheapest price in a list (nil and non-numbers skipped).
function Summon.cheapest(prices)
	local best=nil
	for _,p in pairs(prices or {})do if type(p)=="number"and p>0 and(best==nil or p<best)then best=p end end
	return best
end
-- The client's half: ask only from the garden (not the deck, not a Dash) and only when away.
function Summon.shouldAsk(f)
	if type(f)~="table"then return false end
	return f.garden==true and f.dash~=true and Summon.away(f.root,f.body)
end
-- The capsule shot reads the player as near for Fresh seconds after its own ask (the move's replication may lag).
function Summon.fresh(askedAt,now)
	return type(askedAt)=="number"and type(now)=="number"and now>=askedAt and now-askedAt<=Summon.Fresh
end

return table.freeze(Summon)
