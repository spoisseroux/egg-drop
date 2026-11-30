-- Where Things to do's Show me leads (ThingsTrail targets), pure: the Pet park row and the Garden Dash row.
-- Beta (64) row 4, Spencer: "Clicking show me! For the pet park in things to do doesn't lead us anywhere". The park's
--   target was the gateway point itself, on the rim between the gate posts, with no fallback: when no way to that exact
--   point came back only a far pin was left (no prints). Now the prints end on open lawn ParkOut studs outside the
--   nearest gateway the player can walk to, the pin stands over the park's middle, and a dry way of straight legs (over
--   the bridge when the stream is in the way) is the fallback. A terrace park (the Top Lawn) counts only for a player
--   already up on the terrace; from below the ground park is the one Show me walks to.
-- Beta (64) row 5, Spencer: "clicking show me! For the garden dash leads us to the old entrance, not the cave". With the
--   Play Den open the race is picked at the Den's gate (DenClient's "Race / Garden Dash" prompt), so Show me ends just in
--   front of it, read from the live prompt part (workspace.EggDropDenPrompts.Den_gate) first and DenLayout's numbers
--   second; the meadow pad (DashCourse.Pad) only with the Den closed (live, or the switch off).
-- Every target is the ThingsTrail shape: {position, name, pinAt?, arrive?, fallback?}, plus `kind` for specs and logs.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local DenLayout=require(Shared:WaitForChild("DenLayout"))
local Show={}
Show.ParkOut=3        -- studs outside a park gateway, on the lawn (never between the posts)
Show.ParkPinUp=6      -- the pin over the park's middle
Show.TerraceSlack=4   -- up on a terrace park's floor: Y >= FloorY - this (ParkLayout.member's own slack)
Show.GateFront=2      -- studs in front of the Den's Dash gate, toward the players (the foot reaches 1)
Show.GateArrive=3     -- the prints end this close: inside the gate prompt's reach (6 from 3.2 up)
Show.GatePinUp=1.5    -- the pin over the gate's prompt point (the roof is 13 over the floor)
Show.DenFolder="EggDropDenPrompts"
Show.DenGate="Den_gate"

local function flat(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end
local function vec(v)return typeof(v)=="Vector3"and v.X==v.X and v.Y==v.Y and v.Z==v.Z end
function Show.straight(a,b)return{a,b}end
-- A dry way of straight legs (over a bridge when the stream is in the way: ThingsTrail.route), or nil. `route` for specs.
function Show.dryWay(from,to,route)
	if not vec(from)or not vec(to)then return nil end
	route=route or require(script.Parent.ThingsTrail).route
	local ok,points=pcall(route,Show.straight,from,to)
	return if ok and type(points)=="table"and #points>=2 then points else nil
end

-- Park -------------------------------------------------------------------------------------------------------------
-- A gateway's outside point: ParkOut studs out along the gateway's own outward heading (its yaw faces into the park).
function Show.parkOutside(site,gate)
	local out=Vector3.new(-math.sin(gate.yaw),0,-math.cos(gate.yaw))
	local p=gate.position+out*Show.ParkOut
	local y=if type(site.ground)=="function"then site.ground(p.X,p.Z)else gate.position.Y
	return Vector3.new(p.X,if type(y)=="number"then y else gate.position.Y,p.Z)
end
-- May the player walk to this site's gateways from `from`? A terrace site only from up there.
function Show.reachable(site,from)
	if site.Terrace and type(site.FloorY)=="number"then return from.Y>=site.FloorY-Show.TerraceSlack end
	return true
end
-- sites: ParkLayout.Sites. opts: name, route (specs). The nearest reachable gateway's outside point (flat studs), or nil.
function Show.park(sites,from,opts)
	opts=opts or {}
	if type(sites)~="table"or not vec(from)then return nil end
	local best
	for _,strict in ipairs({true,false})do
		for _,site in ipairs(sites)do
			if not strict or Show.reachable(site,from)then
				for _,gate in ipairs(site.Gateways or {})do
					if vec(gate.position)and type(gate.yaw)=="number"then
						local at=Show.parkOutside(site,gate)
						local d=flat(at,from)
						if not best or d<best.d then best={d=d,at=at,site=site,gate=gate}end
					end
				end
			end
		end
		if best then break end
	end
	if not best then return nil end
	local centre=best.site.Center
	return{kind="park",site=best.site.Id,gate=best.gate.id,position=best.at,name=opts.name,
		pinAt=if vec(centre)then centre+Vector3.new(0,Show.ParkPinUp,0)else nil,
		fallback=Show.dryWay(from,best.at,opts.route)}
end

-- Garden Dash ------------------------------------------------------------------------------------------------------
-- The live gate prompt's anchor part in `world` (DenClient builds it while the Den is open), or nil.
function Show.denGatePart(world)
	local folder=world and world:FindFirstChild(Show.DenFolder)
	local part=folder and folder:FindFirstChild(Show.DenGate)
	return if part and part:IsA("BasePart")then part else nil
end
-- ctx: from, layout (DenLayout, or nil), gateAt (the live prompt point, or nil), name, route. Just in front of the Den's
-- Dash gate on its floor, or nil without a gate.
function Show.denGate(ctx)
	local L=ctx.layout
	local anchor=if vec(ctx.gateAt)then ctx.gateAt elseif L then DenLayout.prompts(L).gate else nil
	if not vec(anchor)then return nil end
	local floorY=if L and type(L.floorY)=="number"then L.floorY else anchor.Y-DenLayout.Kinds.dash.prompt.Y
	local bay=L and DenLayout.bay(L,"dash")
	local front=anchor
	if bay then
		local look=bay.frame.LookVector
		local toward=Vector3.new(look.X,0,look.Z)
		if toward.Magnitude>1e-3 then front=anchor+toward.Unit*Show.GateFront end
	end
	local position=Vector3.new(front.X,floorY,front.Z)
	-- The fallback: dry legs to the doorstep, then in through the mouth (its pin) to the gate.
	local fallback=nil
	local door=L and L.doorstep
	if door and vec(door.landing)and vec(door.at)and vec(L.pin)then
		local way=Show.dryWay(ctx.from,door.landing,ctx.route)
		if way then
			fallback=table.clone(way)
			for _,point in ipairs({door.at,L.pin,position})do table.insert(fallback,point)end
		end
	end
	return{kind="den",position=position,name=ctx.name,arrive=Show.GateArrive,pinAt=anchor+Vector3.new(0,Show.GatePinUp,0),
		fallback=fallback}
end
-- The meadow pad (DashCourse.Pad, hundredths): its edge on the player's side (beta 44 note 23: its centre sits on the
-- start's props, so no path came back), with a straight fallback.
function Show.dashPad(pad,from,name)
	if type(pad)~="table"or not vec(from)then return nil end
	local centre=Vector3.new(pad.x/100,pad.y/100,pad.z/100)
	local edge=centre
	local away=Vector3.new(from.X-centre.X,0,from.Z-centre.Z)
	local r=pad.r/100
	if away.Magnitude>r+1 then edge=centre+away.Unit*r end
	return{kind="pad",position=edge,name=name,fallback={from,edge}}
end
-- ctx: from, denOpen (PlayDen.isOpen()), gateAt, layout, pad, name, route. The Den's gate while it is open, else the pad.
function Show.dash(ctx)
	if type(ctx)~="table"or not vec(ctx.from)then return nil end
	if ctx.denOpen==true then
		local target=Show.denGate(ctx)
		if target then return target end
	end
	return Show.dashPad(ctx.pad,ctx.from,ctx.name)
end
return table.freeze(Show)
