-- The garden guests' spot bake (slice V1, artifacts/qa-2026-12-15-beta89/SLICE-V1-PLAN.md "Revised" 1 and 3). Studio
-- only, in Play, on the SERVER: every spot and edge is asked of the server's own validWander through the Studio probe
-- init.server.lua makes (ServerStorage.GuestBakeProbe), so a guest only ever stands and walks where a player's pet may.
-- How to run (once per world change; GuestsServer.spec fails on a stale world hash):
--   1. Studio, the beta place, Play (Server + Client is fine). In chat: /alive all on (every keep-out prop in the scene).
--   2. Command bar, switched to Server: paste this whole file and run it (or put it in a Script under
--      ServerScriptService for one Play). It takes a few seconds.
--   3. The output prints the module between "-- BEGIN GuestSpots" and "-- END GuestSpots"; it is also written to
--      ServerStorage.GuestSpotsBaked (a ModuleScript) when the command bar may set Source. Paste it over
--      src/shared/GuestSpots.lua, then run GuestsServer (DASH_SPECS="GuestsServer" python scripts/run_dash_server_specs.py).
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local ServerStorage=game:GetService("ServerStorage")
local Shared=ReplicatedStorage:WaitForChild("Shared")
local Bake=require(Shared.GuestBake)
local World=require(Shared.HollowWorldLayout)
local Layout=require(Shared.GardenLayout)
local Balls=require(Shared.BumbleBalls)
local Bounds=require(Shared.IslandBounds)

local Settings={
	Grid=6,          -- candidate spacing (studs)
	Spots=160,       -- spots to try, anchors included (2026-12-18: 40 left the arrival with no edge: 1 spot kept)
	MinGap=7,        -- no two spots closer than this
	EdgeReach=18,    -- the longest straight walk between two spots (short walks pass the bumpy ground far more often)
	ArrivalRing=8,   -- six anchors this far round the arrival spot, so the arrival always has near neighbours
	Step=2,          -- an edge is walked every this many studs
	Slope=.7,        -- the most a step may climb (validWander's own anchor slack)
	Rays=8,          -- directions for a spot's clear radius
}
local probe=ServerStorage:WaitForChild("GuestBakeProbe",10)
assert(probe,"no ServerStorage.GuestBakeProbe: run this in Studio Play, on the server, with this build's init.server")
local room=workspace:FindFirstChild("EggDropLounge")
assert(room and room:FindFirstChild("Floor"),"no EggDropLounge floor yet: wait for the garden to build")

local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={room};params.RespectCanCollide=true
local function ground(x,z)
	local hit=workspace:Raycast(Vector3.new(x,80,z),Vector3.new(0,-200,0),params)
	if not hit or hit.Material==Enum.Material.Water then return nil end
	return Vector3.new(x,hit.Position.Y+.025,z)
end
local function valid(a,b)
	local ok,grounded=pcall(function()return probe:Invoke(a,b)end)
	return ok and typeof(grounded)=="Vector3"and math.abs(grounded.Y-b.Y)<=.3
end
local function spotOk(p,arrival)
	if not p then return false end
	if not arrival and Bake.excluded(p.X,p.Z)then return false end
	return valid(p,p)
end
-- A walk a -> b: no keep-out on the line, every step valid both ways and no step climbing more than Slope.
local function walkable(a,b)
	if Bake.segmentExcluded(a,b)then return false end
	local length=Vector2.new(b.X-a.X,b.Z-a.Z).Magnitude
	local steps=math.max(1,math.ceil(length/Settings.Step))
	local prev=a
	for i=1,steps do
		local t=i/steps
		local point=if i==steps then b else ground(a.X+(b.X-a.X)*t,a.Z+(b.Z-a.Z)*t)
		if not point or math.abs(point.Y-prev.Y)>Settings.Slope then return false end
		if not valid(prev,point)or not valid(point,prev)then return false end
		prev=point
	end
	return true
end
-- How far a guest may lean off the spot: the largest radius every direction is walkable at.
local function clearRadius(p)
	local best=0
	for r=.5,Bake.MaxClear,.5 do
		for k=0,Settings.Rays-1 do
			local angle=k*math.pi*2/Settings.Rays
			local q=ground(p.X+math.cos(angle)*r,p.Z+math.sin(angle)*r)
			if not q or Bake.excluded(q.X,q.Z)or math.abs(q.Y-p.Y)>Settings.Slope*r/Settings.Step+.1 or not valid(p,q)then return best end
		end
		best=r
	end
	return best
end

-- ── Candidates ──────────────────────────────────────────────────────────────────────────────────────────────────────
local started=os.clock()
local chosen={}
local function far(p)
	for _,c in ipairs(chosen)do if Vector2.new(c.p.X-p.X,c.p.Z-p.Z).Magnitude<Settings.MinGap then return false end end
	return true
end
local function take(p,kind)
	table.insert(chosen,{p=p,kind=kind or Bake.kind(p.X,p.Z)})
end
-- the arrival spot: the arrival path's first point (Routes.ArrivalToHub; the dais), exempt from the keep-outs
local route=World.Routes.ArrivalToHub
local arrival=ground(route[1].X,route[1].Y)
assert(spotOk(arrival,true),"the arrival point fails validWander: move Routes.ArrivalToHub[1] or check the dais")
take(arrival,"arrival")
-- anchors first: beside each rest anchor, each ball home, the lamps and the arrival path's outer half
local anchors={}
for k=0,5 do
	local angle=k*math.pi/3
	table.insert(anchors,Vector2.new(route[1].X+math.cos(angle)*Settings.ArrivalRing,route[1].Y+math.sin(angle)*Settings.ArrivalRing))
end
for _,rest in ipairs(Layout.RestAnchors)do
	for k=0,5 do
		local angle=k*math.pi/3
		table.insert(anchors,Vector2.new(rest.position.X+math.cos(angle)*3,rest.position.Z+math.sin(angle)*3))
	end
end
for _,ball in ipairs(Balls.List)do
	for k=0,5 do
		local angle=k*math.pi/3
		table.insert(anchors,Vector2.new(ball.home.X+math.cos(angle)*3.5,ball.home.Y+math.sin(angle)*3.5))
	end
end
for _,lamp in ipairs(World.Lamps or {})do
	local x,z=if typeof(lamp)=="Vector3"then lamp.X else lamp.X,if typeof(lamp)=="Vector3"then lamp.Z else lamp.Y
	table.insert(anchors,Vector2.new(x+2.5,z))
end
for i=2,math.min(Bake.InnerFrom,#route)do table.insert(anchors,Vector2.new(route[i].X+3,route[i].Y))end
for _,a in ipairs(anchors)do
	local p=ground(a.X,a.Y)
	if p and far(p)and spotOk(p)then take(p)end
end
-- the grid inside the island's ring, by farthest point until Settings.Spots
local minX,maxX,minZ,maxZ=math.huge,-math.huge,math.huge,-math.huge
for _,v in ipairs(Bounds.Ring)do minX,maxX,minZ,maxZ=math.min(minX,v.X),math.max(maxX,v.X),math.min(minZ,v.Y),math.max(maxZ,v.Y)end
local grid={}
for x=minX,maxX,Settings.Grid do
	for z=minZ,maxZ,Settings.Grid do
		local p=ground(x,z)
		if p and spotOk(p)then table.insert(grid,p)end
	end
	task.wait()
end
while #chosen<Settings.Spots do
	local best,bestGap=nil,0
	for _,p in ipairs(grid)do
		local gap=math.huge
		for _,c in ipairs(chosen)do gap=math.min(gap,Vector2.new(c.p.X-p.X,c.p.Z-p.Z).Magnitude)end
		if gap>bestGap then best,bestGap=p,gap end
	end
	if not best or bestGap<Settings.MinGap then break end
	take(best)
end

-- ── Edges, the arrival's component, clear radii ─────────────────────────────────────────────────────────────────────
local edges={}
for i=1,#chosen do
	for j=i+1,#chosen do
		local a,b=chosen[i].p,chosen[j].p
		if Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude<=Settings.EdgeReach and walkable(a,b)then table.insert(edges,{i,j})end
	end
	task.wait()
end
local reach={[1]=true}
local grew=true
while grew do
	grew=false
	for _,e in ipairs(edges)do
		if reach[e[1]]~=reach[e[2]]then reach[e[1]],reach[e[2]]=true,true;grew=true end
	end
end
local index,spots={},{}
for i,c in ipairs(chosen)do
	if reach[i]then
		table.insert(spots,{c.p.X,c.p.Y,c.p.Z,c.kind,if c.kind=="arrival"then 0 else clearRadius(c.p)})
		index[i]=#spots
	end
end
local kept={}
for _,e in ipairs(edges)do if index[e[1]]and index[e[2]]then table.insert(kept,{index[e[1]],index[e[2]]})end end
local next,_,longest=Bake.routes(spots,kept)
local rows={}
for a=1,#spots do
	local row={}
	for b=1,#spots do row[b]=next[a][b]end
	rows[a]=row
end
local data={WorldHash=Bake.worldHash(),Longest=math.floor(longest*1000+.5)/1000,Spots=spots,Edges=kept,Next=rows}
local problem=Bake.problem(data)
assert(problem==nil,"bake problem: "..tostring(problem))
local counts={}
for _,s in ipairs(spots)do counts[s[4]]=(counts[s[4]]or 0)+1 end
local summary={}
for kind,n in pairs(counts)do table.insert(summary,kind.." "..n)end
table.sort(summary)
local source=Bake.source(data)
print(string.format("[GuestBake] %d spots (%s), %d edges, longest route %.1f studs, world hash %s, %.1f s; %d candidates dropped off the arrival's component",
	#spots,table.concat(summary,", "),#kept,longest,data.WorldHash,os.clock()-started,#chosen-#spots))
for _,need in ipairs({"rest","ball","park"})do if not counts[need]then warn("[GuestBake] no "..need.." spot: the "..need.." guests will fall back to the lawn")end end
pcall(function()
	local old=ServerStorage:FindFirstChild("GuestSpotsBaked");if old then old:Destroy()end
	local module=Instance.new("ModuleScript");module.Name="GuestSpotsBaked";module.Source=source;module.Parent=ServerStorage
end)
print("-- BEGIN GuestSpots")
for line in string.gmatch(source,"[^\n]+")do print(line)end
print("-- END GuestSpots")
