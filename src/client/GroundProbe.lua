-- Seating a flat-bottomed garden prop on what is drawn under it (beta 46 note 6: "this egg isnt fully on the rock too
-- its kinda floating"; DIAGNOSIS 6). One centre ray landed on hidden or invisible floor (the egg corner's station marble
-- is hidden with CanQuery off; the walk map's W7C_Ground tiles are invisible), and a flat base on one point overhangs any
-- slope. So: a ring of rays round the rim plus the centre, each skipping parts that are not drawn, inside a window round
-- the expected ground; seat at the highest drawn hit (the second highest once there are five or more, so one stray hit
-- on a pet's foot or a pebble does not lift it), sunk a little; and a skirt down to the lowest hit fills what a slope
-- leaves under the rim. Used by NestClient (the twig nest) and WobbleEggClient (the egg on the crag).
-- Pure parts first (spec: GroundProbe.spec); solidY is the one engine call.
local Probe={}
Probe.Defaults=table.freeze({slack=1,sink=.08,skirtMax=1.2,robustFrom=5})
Probe.Tries=6        -- undrawn parts one ray may pass through
Probe.Undrawn=.95    -- Transparency (or LocalTransparencyModifier) at or over this: not drawn

local function finite(n)return type(n)=="number"and n==n and n~=math.huge and n~=-math.huge end

-- Pure: the probe points round `center` (a Vector3; only X and Z are used, Y is kept): the centre first, then `count`
-- points evenly round a ring of `radius`.
function Probe.points(center,radius,count)
	local list={center}
	for k=0,(count or 8)-1 do
		local a=k/(count or 8)*math.pi*2
		table.insert(list,center+Vector3.new(math.cos(a)*radius,0,math.sin(a)*radius))
	end
	return list
end

-- Pure: is a part with these properties drawn art (a ray may stop on it)? info = {transparency, local, hidden}
-- (local: LocalTransparencyModifier; hidden: the WorldHidden attribute the egg corner and the world finish set).
function Probe.drawn(info)
	if type(info)~="table"then return false end
	if info.hidden==true then return false end
	if not finite(info.transparency)or info.transparency>=Probe.Undrawn then return false end
	if finite(info["local"])and info["local"]>=Probe.Undrawn then return false end
	return true
end

-- Pure: the seat from the probes' heights. hits: {[i] = y or nil}, n entries (nil = no drawn hit there); ref: the
-- expected ground. -> {y, skirt, used, top, low}: y the base's height, skirt how far the base must reach down under
-- y to meet the lowest hit (0 .. skirtMax), used how many hits counted. No hit within `slack` of ref: y = ref.
function Probe.seat(hits,ref,n,options)
	local o=table.clone(Probe.Defaults)
	for k,v in pairs(options or {})do o[k]=v end
	local valid={}
	for i=1,(n or #hits)do
		local y=hits[i]
		if finite(y)and math.abs(y-ref)<=o.slack then table.insert(valid,y)end
	end
	if #valid==0 then return{y=ref,skirt=0,used=0,top=nil,low=nil}end
	table.sort(valid,function(a,b)return a>b end)
	local top=if #valid>=o.robustFrom then valid[2]else valid[1]
	local low=valid[#valid]
	local y=top-o.sink
	return{y=y,skirt=math.clamp(y-low,0,o.skirtMax),used=#valid,top=top,low=low}
end

-- One ray straight down through `at` from `high` to `low` (world Y) that passes through parts that are not drawn (and
-- anything in `exclude`, and players' characters) and returns the first drawn hit's Y, or nil.
function Probe.solidY(at,high,low,exclude)
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Exclude
	local skip={}
	for _,item in ipairs(exclude or {})do if typeof(item)=="Instance"then table.insert(skip,item)end end
	for _,player in ipairs(game:GetService("Players"):GetPlayers())do if player.Character then table.insert(skip,player.Character)end end
	local from=Vector3.new(at.X,high,at.Z)
	for _=1,Probe.Tries do
		params.FilterDescendantsInstances=skip
		local length=from.Y-low
		if length<=0 then return nil end
		local hit=workspace:Raycast(from,Vector3.new(0,-length,0),params)
		if not hit then return nil end
		local part=hit.Instance
		local info={transparency=part.Transparency,hidden=part:GetAttribute("WorldHidden")==true}
		if part:IsA("BasePart")then info["local"]=part.LocalTransparencyModifier end
		if Probe.drawn(info)then return hit.Position.Y end
		table.insert(skip,part)
		from=Vector3.new(at.X,hit.Position.Y+.01,at.Z)
	end
	return nil
end

-- The seat at `center` from a ring of drawn hits. ref: the expected ground's Y; radius, count: the ring; exclude: the
-- prop's own parts. options: Probe.seat's (slack, sink, skirtMax) plus `ray` (a stand-in for solidY: at -> y?).
function Probe.seatAt(center,ref,radius,count,exclude,options)
	options=options or {}
	local slack=options.slack or Probe.Defaults.slack
	local hits={}
	local points=Probe.points(Vector3.new(center.X,ref,center.Z),radius,count)
	for i,p in ipairs(points)do
		local ok,y
		if options.ray then ok,y=pcall(options.ray,p)
		else ok,y=pcall(Probe.solidY,p,ref+slack+.5,ref-slack-.5,exclude)end
		hits[i]=if ok and finite(y)then y else nil
	end
	return Probe.seat(hits,ref,#points,options)
end

return Probe
