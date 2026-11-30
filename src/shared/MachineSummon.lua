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
-- garden), dash (queued or racing), closing, away, since (seconds since this player's last move)}. ok, reason.
function Summon.allowed(f)
	if type(f)~="table"then return false,"Invalid"end
	if f.closing then return false,"Closing"end
	if not f.machine then return false,"NoMachine"end
	if f.mode~="Room"then return false,"InRound"end
	if f.dash then return false,"InDash"end
	if not f.alive then return false,"NoCharacter"end
	if f.seated then return false,"Seated"end
	if not f.away then return false,"Near"end
	if type(f.since)=="number"and f.since<Summon.Cooldown then return false,"Throttled"end
	return true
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
