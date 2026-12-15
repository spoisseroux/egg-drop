-- Garden guests' spot bake, the pure half (slice V1, SLICE-V1-PLAN.md "Revised" 1 and 3). The Studio bake
-- (scripts/BakeGuestSpots.server.lua) probes the server's own validWander; everything it decides that needs no engine is
-- here so GuestDirector, GuestSchedule and the specs read the same rules: the static keep-outs (the plaza, the parks'
-- insides, the Dash course, the inner arrival path), the kinds, the all-pairs routes, the module text, the world hash.
local Shared=script.Parent
local Bake={Version=1}
Bake.Kinds=table.freeze({rest=true,ball=true,park=true,path=true,lawn=true,arrival=true})
-- Static keep-outs (FABLE-CALLS never-rules 2 and 6; architect review 4: the new Bear's 15 studs became these):
-- the egg machine plaza (EggCorner.Plaza) plus PlazaMargin, the parks' insides plus ParkMargin (their slots are the players'
-- pets'), CourseKeep studs off the Dash line and the pad, InnerPath studs off the arrival path's inner half (the Bear's line
-- to the machine), the deck stations by StationKeep.
Bake.Keep=table.freeze({PlazaMargin=3,ParkMargin=2,CourseKeep=6,PadKeep=3,InnerPath=5,StationKeep=8,Sample=2})
-- The arrival path's inner half: from this point (the bridge) to the hub (HollowWorldLayout.Routes.ArrivalToHub).
Bake.InnerFrom=4
Bake.MaxClear=4 -- studs a guest may ease off its spot (the bake measures each spot's own, up to this)

local function world()return require(Shared.HollowWorldLayout)end
local function flat(x,z,p)return math.sqrt((x-p.X)^2+(z-p.Y)^2)end
local function segment(x,z,a,b)
	local dx,dz=b.X-a.X,b.Y-a.Y
	local length=dx*dx+dz*dz
	local t=if length>0 then math.clamp(((x-a.X)*dx+(z-a.Y)*dz)/length,0,1)else 0
	return math.sqrt((x-a.X-dx*t)^2+(z-a.Y-dz*t)^2)
end
-- Pure: why (x, z) is no guest spot, or nil. The static list only; the bake also asks validWander and the nest.
function Bake.excluded(x,z)
	if type(x)~="number"or type(z)~="number"or x~=x or z~=z then return "spot"end
	local W=world()
	local Corner=require(Shared.EggCorner)
	local hub=W.Hub or Vector3.new(0,0,0)
	if flat(x,z,Vector2.new(hub.X,hub.Z))<Corner.Plaza+Bake.Keep.PlazaMargin then return "plaza"end
	local ok,Park=pcall(require,Shared.ParkLayout)
	if ok and type(Park)=="table"and Park.Sites then
		for _,site in ipairs(Park.Sites)do
			local probe=Vector3.new(x,0,z)
			local okInside,inside=pcall(site.inside,probe,Bake.Keep.ParkMargin)
			if okInside and inside then return "park"end
		end
	end
	local Catchup=require(Shared.PetCatchup)
	if Catchup.courseDistance(x,z)<Bake.Keep.CourseKeep then return "course"end
	local pad=require(Shared.DashCourse).Pad
	if math.sqrt((x-pad.x/100)^2+(z-pad.z/100)^2)<pad.r/100+Bake.Keep.PadKeep then return "pad"end
	local route=W.Routes and W.Routes.ArrivalToHub
	if route then
		for i=Bake.InnerFrom,#route-1 do if segment(x,z,route[i],route[i+1])<Bake.Keep.InnerPath then return "path"end end
	end
	for name,frame in pairs(W.Stations or {})do
		if name~="ArrivalDais"and name~="ToyLawn"then
			local p=frame.Position
			if flat(x,z,Vector2.new(p.X,p.Z))<Bake.Keep.StationKeep then return "station"end
		end
	end
	return nil
end
-- Pure: does the straight walk a -> b (Vector3s) pass a keep-out? Sampled every Keep.Sample studs.
function Bake.segmentExcluded(a,b)
	local d=Vector2.new(b.X-a.X,b.Z-a.Z)
	local steps=math.max(1,math.ceil(d.Magnitude/Bake.Keep.Sample))
	for i=0,steps do
		local t=i/steps
		local why=Bake.excluded(a.X+(b.X-a.X)*t,a.Z+(b.Z-a.Z)*t)
		if why then return why end
	end
	return nil
end
-- Pure: a spot's kind from where it stands. near(kind) data: the rest anchors (GardenLayout), the ball homes (BumbleBalls),
-- the parks' kerbs (ParkLayout), the arrival path (outer half). Nearest wins in that order; else lawn.
Bake.Near=table.freeze({rest=7,ball=7,park=6,path=6})
function Bake.kind(x,z)
	local Layout=require(Shared.GardenLayout)
	for _,rest in ipairs(Layout.RestAnchors)do if flat(x,z,Vector2.new(rest.position.X,rest.position.Z))<Bake.Near.rest then return "rest"end end
	for _,ball in ipairs(require(Shared.BumbleBalls).List)do if flat(x,z,ball.home)<Bake.Near.ball then return "ball"end end
	local ok,Park=pcall(require,Shared.ParkLayout)
	if ok and type(Park)=="table"and Park.Sites then
		for _,site in ipairs(Park.Sites)do
			local okNear,near=pcall(site.inside,Vector3.new(x,0,z),Bake.Keep.ParkMargin+Bake.Near.park)
			if okNear and near then return "park"end
		end
	end
	local route=world().Routes and world().Routes.ArrivalToHub
	if route then
		for i=1,math.min(Bake.InnerFrom,#route)-1 do if segment(x,z,route[i],route[i+1])<Bake.Near.path then return "path"end end
	end
	return "lawn"
end

-- ── Routes ──────────────────────────────────────────────────────────────────────────────────────────────────────────
local function position(spot)return Vector3.new(spot[1],spot[2],spot[3])end
Bake.position=position
-- Pure: the all-pairs routes over the edges (Floyd-Warshall, studs). off[i] / cut[e] true drop a spot / an edge.
-- Returns next (next[a][b]: the first hop, 0 none), dist (dist[a][b] studs, math.huge none), longest (finite studs).
function Bake.routes(spots,edges,off,cut)
	local n=#spots
	local dist,next={},{}
	for a=1,n do
		dist[a],next[a]={},{}
		for b=1,n do dist[a][b]=if a==b and not(off and off[a])then 0 else math.huge;next[a][b]=if a==b then a else 0 end
	end
	for e,edge in ipairs(edges)do
		local a,b=edge[1],edge[2]
		if not(cut and cut[e])and not(off and(off[a]or off[b]))and spots[a]and spots[b]then
			local d=(position(spots[a])-position(spots[b])).Magnitude
			if d<dist[a][b]then dist[a][b],dist[b][a],next[a][b],next[b][a]=d,d,b,a end
		end
	end
	for k=1,n do
		local dk=dist[k]
		for a=1,n do
			local da=dist[a];local ak=da[k]
			if ak<math.huge then
				local na=next[a]
				for b=1,n do
					local via=ak+dk[b]
					if via<da[b]-1e-9 then da[b]=via;na[b]=na[k]end
				end
			end
		end
	end
	local longest=0
	for a=1,n do for b=1,n do local d=dist[a][b];if d<math.huge and d>longest then longest=d end end end
	return next,dist,longest
end
-- Pure: the spot indices from a to b (a first), or nil when there is no route.
function Bake.path(next,a,b)
	if a==b then return {a}end
	local row=next[a];if not row or not row[b]or row[b]==0 then return nil end
	local out={a};local at=a
	for _=1,#next do
		at=next[at][b]
		if not at or at==0 then return nil end
		table.insert(out,at)
		if at==b then return out end
	end
	return nil
end

-- ── The module text and its check ───────────────────────────────────────────────────────────────────────────────────
local function num(v)
	local text=string.format("%.3f",v)
	text=string.gsub(text,"0+$","");text=string.gsub(text,"%.$","")
	return if text=="-0"then "0"else text
end
-- Pure: the GuestSpots module source for a bake {WorldHash, Longest, Spots, Edges, Next}.
function Bake.source(data)
	local lines={
		"-- GENERATED by scripts/BakeGuestSpots.server.lua (slice V1, artifacts/qa-2026-12-15-beta89/SLICE-V1-PLAN.md, \"Revised\" 1",
		"-- and 3). Do not edit by hand: run the bake in Studio Play (server side) and paste its output over this file.",
		"-- "..#data.Spots.." spots, "..#data.Edges.." edges.",
		"local S={",
	}
	for _,s in ipairs(data.Spots)do table.insert(lines,string.format(" {%s,%s,%s,%q,%s},",num(s[1]),num(s[2]),num(s[3]),s[4],num(s[5])))end
	table.insert(lines,"}")
	local edges={}
	for _,e in ipairs(data.Edges)do table.insert(edges,"{"..e[1]..","..e[2].."}")end
	table.insert(lines,"local E={"..table.concat(edges,",").."}")
	table.insert(lines,"local N={")
	for _,row in ipairs(data.Next)do table.insert(lines," {"..table.concat(row,",").."},")end
	table.insert(lines,"}")
	table.insert(lines,"for _,t in ipairs(S)do table.freeze(t)end;for _,t in ipairs(E)do table.freeze(t)end;for _,t in ipairs(N)do table.freeze(t)end")
	table.insert(lines,string.format("return table.freeze({Version=1,WorldHash=%q,Longest=%s,Spots=table.freeze(S),Edges=table.freeze(E),Next=table.freeze(N)})",
		data.WorldHash,num(data.Longest)))
	return table.concat(lines,"\n").."\n"
end
-- Pure: nil when a bake is well formed (an empty one is), else the reason.
function Bake.problem(data)
	if type(data)~="table"or type(data.Spots)~="table"or type(data.Edges)~="table"or type(data.Next)~="table"then return "shape"end
	if type(data.WorldHash)~="string"or type(data.Longest)~="number"then return "header"end
	local n=#data.Spots
	if n==0 then return if #data.Edges==0 then nil else "edges without spots"end
	local arrivals=0
	for i,s in ipairs(data.Spots)do
		if type(s)~="table"or type(s[1])~="number"or type(s[2])~="number"or type(s[3])~="number"then return "spot "..i end
		if not Bake.Kinds[s[4]]then return "kind "..i end
		if type(s[5])~="number"or s[5]<0 or s[5]>Bake.MaxClear then return "clear "..i end
		if s[4]=="arrival"then arrivals+=1 end
	end
	if arrivals~=1 then return "arrivals "..arrivals end
	for e,edge in ipairs(data.Edges)do
		if type(edge)~="table"or type(edge[1])~="number"or type(edge[2])~="number"or edge[1]==edge[2]
			or not data.Spots[edge[1]]or not data.Spots[edge[2]]then return "edge "..e end
	end
	if #data.Next~=n then return "next"end
	return nil
end
-- The arrival spot's index, or nil.
function Bake.arrival(spots)
	for i,s in ipairs(spots)do if s[4]=="arrival"then return i end end
	return nil
end

-- ── The world hash ──────────────────────────────────────────────────────────────────────────────────────────────────
-- The world data a bake depends on (the modules that place the island, its anchors, plaza, course, walls and balls),
-- serialised with sorted keys; functions are skipped. Numbers are snapped to sevenths of a stud so a Vector3's float32 in
-- Studio and a double offline hash the same (authored decimals never sit on a seventh's half).
Bake.HashModules=table.freeze({"HollowWorldLayout","GardenLayout","EggCorner","DashCourse","IslandBounds","BumbleBalls"})
local function snap(v)return tostring(math.floor(v*7+.5))end
local function serialise(value,out,seen,depth)
	local kind=typeof(value)
	if kind=="number"then table.insert(out,snap(value))
	elseif kind=="string"then table.insert(out,string.format("%q",value))
	elseif kind=="boolean"then table.insert(out,if value then "T"else "F")
	elseif kind=="Vector3"then table.insert(out,"V("..snap(value.X)..","..snap(value.Y)..","..snap(value.Z)..")")
	elseif kind=="Vector2"then table.insert(out,"W("..snap(value.X)..","..snap(value.Y)..")")
	elseif kind=="CFrame"then local p=value.Position;table.insert(out,"C("..snap(p.X)..","..snap(p.Y)..","..snap(p.Z)..")")
	elseif kind=="table"then
		if seen[value]or depth>12 then table.insert(out,"~");return end
		seen[value]=true
		local keys={}
		for key,item in pairs(value)do
			local k=typeof(key)
			if(k=="string"or k=="number")and typeof(item)~="function"then table.insert(keys,key)end
		end
		table.sort(keys,function(a,b)
			if type(a)~=type(b)then return type(a)=="number"end
			return a<b
		end)
		table.insert(out,"{")
		for _,key in ipairs(keys)do
			table.insert(out,(if type(key)=="number"then snap(key)else key).."=")
			serialise(value[key],out,seen,depth+1)
			table.insert(out,";")
		end
		table.insert(out,"}")
	end
end
local function fnv(text)
	local h=2166136261
	for i=1,#text do
		h=bit32.bxor(h,string.byte(text,i))
		h=((h%256)*16777216+h*403)%4294967296
	end
	return h
end
Bake.fnv=fnv
-- Pure: the hash of the world data and of the keep-out numbers, as 8 hex digits.
function Bake.worldHash()
	local out={"v1"}
	for _,name in ipairs(Bake.HashModules)do
		table.insert(out,name)
		serialise(require(Shared[name]),out,{},0)
	end
	serialise(Bake.Keep,out,{},0);serialise(Bake.Near,out,{},0)
	return string.format("%08x",fnv(table.concat(out)))
end
return table.freeze(Bake)
