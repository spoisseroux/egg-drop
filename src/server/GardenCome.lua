-- Come to you (garden slice G1 part 3, artifacts/qa-2026-12-09/SLICE-G1-PLAN.md and its "Revised after the architect
-- review" table; Fable's LIVING-GARDEN-DESIGN section 4). The Alive `come` switch (missing = OFF). The server's rules,
-- pure; GardenState moves the pet, init.server feeds the inputs and the call.
--   call      the whistle (GardenIntent {kind = "call"}): once per CallGap s, never while the pet is held, cared for,
--             racing, in a park, leading (GiftBearRun too), standing for the first hatch, in Focus or on the deck, and
--             never before the save's first petting (the onboarding owns the Bear until then). The pet runs (action
--             comeRun) to the normal follow anchor while the owner moves, to the feet spot once they stand still, and
--             sits there (comeSit). The call lasts CallFor s.
--   still     the owner stands still Still s (not seated, not at the hatch machine; the deck, the dash and the park are
--             never Room follow): one walk-over (comeWalk) a still spell to the feet spot, then comeSit. The 3.5 s wander
--             and the settle sit wait while it is pending.
--   sit       comeSit is a rest of SitHold s facing the owner (PetSitPose.fromActivity sits it on every screen), held
--             again in place while the owner stays still; moving ends it (GardenState:sync's owner-moved release).
--   arrival   once a session, latched on the board (never on a fresh save's first session, never before the first
--             petting): the pet appears Ahead studs in front of the owner on safe ground (with the catch-up hop) and
--             the call runs it in.
-- The feet spot is Feet studs in front of the owner, on ground the catch-up landing accepts; none: no walk-over, and a
-- call goes to the follow anchor.
local Come={}
Come.Still=6        -- s of owner stillness before the walk-over
Come.CallGap=1.5    -- s between accepted calls
Come.CallFor=4      -- s a call stays pending
Come.Feet=2.2       -- studs in front of the owner
Come.Ahead=12       -- studs: the arrival's first place
Come.SitHold=30     -- s of comeSit before it is held again (>= PetSitPose.RestLength 4)
Come.Arrive=.75     -- studs from the come target: arrived
Come.WalkFor=6      -- s a still spell's walk-over may take before it gives up (the spell's walk-over is used); the
                    -- gentle walk from the follow spot to the feet takes about 3.8 s, so 4 s would cut real walks off
Come.MachineRange=8 -- studs from the hatch machine's body: "at the machine" (no walk-over)
Come.OwnerStill=.5  -- studs/s: under this the owner counts as standing for a call's feet spot
Come.Actions=table.freeze({comeRun=true,comeWalk=true,comeSit=true})

local function finite(n)return type(n)=="number"and n==n and math.abs(n)<math.huge end

-- Is the `come` switch on (Alive, beta and live places or Studio, missing = off)?
function Come.on()
	local ok,on=pcall(function()return require(game:GetService("ReplicatedStorage").Shared.Alive).on("come")end)
	return ok and on==true
end
-- Pure: a flat unit vector from a look vector, or nil.
function Come.flat(look)
	if typeof(look)~="Vector3"then return nil end
	local flat=Vector3.new(look.X,0,look.Z)
	if flat.Magnitude<1e-3 then return nil end
	return flat.Unit
end
-- Pure: the point `distance` (default Feet) studs in front of `position` along the flat `look`, at `y` (or the owner's).
function Come.feetPoint(position,look,distance,y)
	local flat=Come.flat(look)
	if typeof(position)~="Vector3"or not flat then return nil end
	local at=position+flat*(tonumber(distance)or Come.Feet)
	return Vector3.new(at.X,if finite(y)then y else position.Y,at.Z)
end
-- Pure: the arrival's candidates in order (Ahead along the look, then nearer, then turned a little each way).
function Come.aheadPoints(position,look,y)
	local flat=Come.flat(look)
	if typeof(position)~="Vector3"or not flat then return {}end
	local out={}
	local function add(direction,distance)
		local at=position+direction*distance
		table.insert(out,Vector3.new(at.X,if finite(y)then y else position.Y,at.Z))
	end
	add(flat,Come.Ahead);add(flat,Come.Ahead-2);add(flat,Come.Ahead-4)
	for _,degrees in ipairs({35,-35,70,-70})do
		local a=math.rad(degrees)
		local c,s=math.cos(a),math.sin(a)
		add(Vector3.new(flat.X*c-flat.Z*s,0,flat.X*s+flat.Z*c),Come.Ahead)
	end
	return out
end
-- Pure: has this save been petted (its first petting saved: HatchProgress's lastPetAward, never cleared)?
function Come.petted(state)
	return type(state)=="table"and state.lastPetAward~=nil
end
-- Pure: is this save ready for the come (the switch on and its first petting saved)? Until then init gives the decide
-- no feet spot, so neither a call nor a still spell's walk-over moves the Bear (the onboarding owns it).
function Come.ready(on,state)
	return on==true and Come.petted(state)
end
-- Pure: may the owner's still spell bring the pet over? input: {mode, seated, atMachine}.
function Come.stillOk(input)
	return type(input)=="table"and input.mode=="Room"and input.seated~=true and input.atMachine~=true
end
-- Pure: can this actor be called now? A free garden pet in Room mode, nothing else owning it. ok, reason.
function Come.actorFree(actor,now)
	if type(actor)~="table"then return false,"NoPet"end
	if actor.mode~="Room"then return false,"Mode"end -- Focus, Board (the deck), Carried, Docked
	if actor.care then return false,"Care"end
	if actor.dash then return false,"Dash"end
	if actor.park then return false,"Park"end
	if actor.lead then return false,"Lead"end -- the lead to the nest and GiftBearRun's run
	if actor.standUntil and type(now)=="number"and now<actor.standUntil then return false,"Stand"end
	return true
end
-- Pure: the whistle's gate on the server. f: {on, closing, mode (the board's), petted, dash (board.dashHeld), last (the
-- last accepted call's clock), now, actor}. ok, reason.
function Come.callGate(f)
	if type(f)~="table"then return false,"Invalid"end
	if f.on~=true then return false,"Off"end
	if f.closing then return false,"Closing"end
	if f.mode~="Room"then return false,"Mode"end
	if f.petted~=true then return false,"Onboarding"end
	if f.dash then return false,"Dash"end
	if type(f.last)=="number"and type(f.now)=="number"and f.now-f.last<Come.CallGap then return false,"Throttled"end
	return Come.actorFree(f.actor,f.serverNow or f.now)
end
-- Pure: the arrival run is due for this board now? f: {on, done (latched), newSave (a fresh save's first session),
-- petted, mode}.
function Come.arrivalDue(f)
	if type(f)~="table"or f.done then return false end
	return f.on==true and f.newSave~=true and f.petted==true and f.mode=="Room"
end
-- Pure: how long the owner has stood still (s), from the actor's ownerStillSince.
function Come.stillFor(actor,now)
	if type(actor)~="table"or type(actor.ownerStillSince)~="number"or type(now)~="number"then return 0 end
	return math.max(0,now-actor.ownerStillSince)
end
-- Pure: is a walk-over pending this still spell (it may yet happen, so the wander and the settle wait)?
function Come.pending(actor,input)
	return type(actor)=="table"and Come.stillOk(input)and typeof(input.comeFeet)=="Vector3"and actor.ownerStillSince~=nil
		and actor.comeLatch~=actor.ownerStillSince
end
-- Pure: what the come wants of this actor now, or nil (the normal follow). -> {target, action, sit, kind}.
-- `ownerSpeed`: the owner's sampled flat speed (studs/s).
function Come.want(actor,input,now,ownerSpeed)
	if type(actor)~="table"or type(input)~="table"then return nil end
	if not Come.actorFree(actor,now)then return nil end
	local feet=if typeof(input.comeFeet)=="Vector3"then input.comeFeet else nil
	local call=actor.call
	if call and type(call.untilTime)=="number"and now<=call.untilTime then
		local standing=(tonumber(ownerSpeed)or 0)<Come.OwnerStill and Come.stillFor(actor,now)>0
		if standing and feet then return {target=feet,action="comeRun",sit=true,kind="call"}end
		if typeof(input.anchor)=="Vector3"then return {target=input.anchor,action="comeRun",sit=false,kind="call"}end
		return nil
	end
	if Come.pending(actor,input)and Come.stillFor(actor,now)>=Come.Still then
		return {target=feet,action="comeWalk",sit=true,kind="still"}
	end
	return nil
end
return Come
