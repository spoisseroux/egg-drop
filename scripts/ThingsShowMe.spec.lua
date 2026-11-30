-- Show me's park and race targets (ThingsShowMe). Beta (64) row 4, Spencer: "Clicking show me! For the pet park in things
-- to do doesn't lead us anywhere"; row 5: "clicking show me! For the garden dash leads us to the old entrance, not the cave".
-- The park: a dry lawn point just outside the nearest gateway the player can walk to (a terrace park only from up there),
-- the pin over the park, a dry fallback. The race: in front of the Den's gate while the Den is open (the live prompt part
-- before DenLayout's numbers), the meadow pad only with it closed.
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.ThingsShowMe)(PlayerScripts.Client).
return function(client)
	local Show=require(client.ThingsShowMe)
	local Trail=require(client.ThingsTrail)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Park=require(Shared.ParkLayout)
	local DenLayout=require(Shared.DenLayout)
	local Course=require(Shared.DashCourse)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function flat(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end
	local function dryAround(at)
		for _,step in ipairs({Vector3.new(1,0,0),Vector3.new(0,0,1)})do
			if not Trail.dry({at-step,at+step})then return false end
		end
		return true
	end
	local function site(id)return Park.ById[id]end
	local plaza=Vector3.new(-30,4.12,4)       -- the hub plaza, by the egg machine
	local spawnAt=Vector3.new(96,4.52,66)     -- the arrival dais
	local denFoot=Vector3.new(-7,4.6,-80)     -- the plaza side of the cliff, below the Top Lawn

	test("row 4: every gateway's outside point is dry lawn outside its park, ParkOut from the gateway",function()
		for _,s in ipairs(Park.Sites)do
			for _,gate in ipairs(s.Gateways)do
				local at=Show.parkOutside(s,gate)
				assert(math.abs(flat(at,gate.position)-Show.ParkOut)<.01,s.Id.." "..gate.id.." distance")
				assert(not s.inside(at,0),s.Id.." "..gate.id.." is outside the park")
				assert(flat(at,s.Center)>flat(gate.position,s.Center),s.Id.." "..gate.id.." further from the middle")
				if not s.Terrace then assert(dryAround(at),s.Id.." "..gate.id.." dry")end
				if s.Terrace then assert(math.abs(at.Y-s.FloorY)<.1,"on the terrace floor")end
			end
		end
	end)
	test("row 4: from the plaza and the arrival, Show me reaches a park (outside its gateway, pin over it, dry fallback)",function()
		for _,from in ipairs({plaza,spawnAt,denFoot})do
			local t=Show.park(Park.Sites,from,{name="Pet Park"})
			assert(t and t.kind=="park"and t.name=="Pet Park"and typeof(t.position)=="Vector3",tostring(from))
			local s=site(t.site)
			assert(s and not s.Terrace,"from the ground: never the terrace park ("..tostring(t.site)..")")
			assert(dryAround(t.position),"ends on dry lawn")
			assert(t.pinAt and flat(t.pinAt,s.Center)<.01 and t.pinAt.Y>s.Center.Y,"the pin over the park's middle")
			assert(t.fallback and #t.fallback>=2 and Trail.dry(t.fallback),"a dry fallback")
			assert(t.fallback[1]==from and t.fallback[#t.fallback]==t.position,"from the player to the end")
			-- the nearest walkable gateway (flat)
			for _,g in ipairs(s.Gateways)do assert(flat(Show.parkOutside(s,g),from)>=flat(t.position,from)-1e-6)end
		end
		assert(Show.park(Park.Sites,spawnAt).gate=="east","from the arrival: the east gateway")
		assert(Show.park(Park.Sites,plaza).gate=="southwest","from the plaza: the south-west gateway")
	end)
	test("row 4: up on the Top Lawn its own park is the one shown; a terrace-only world still shows it",function()
		local lawn=site("grove")
		if lawn.Terrace then
			local up=lawn.Center+Vector3.new(0,0,0)
			local t=Show.park(Park.Sites,up)
			assert(t and t.site=="grove","up there: the Top Lawn")
			local only=Show.park({lawn},Vector3.new(0,4.5,0))
			assert(only and only.site=="grove","no ground park: the terrace one rather than nothing")
		end
		assert(Show.park({},plaza)==nil and Show.park(Park.Sites,nil)==nil)
	end)
	local L=DenLayout.current({cliffDen=true,data=require(Shared.CliffDenData)})
	assert(L,"the den's layout")
	local gate=DenLayout.prompts(L).gate
	test("row 5: Den open: the prints end just in front of the Den's Dash gate, in its prompt's reach, never the meadow pad",function()
		local t=Show.dash({from=plaza,denOpen=true,layout=L,pad=Course.Pad,name="Garden Dash"})
		assert(t and t.kind=="den"and t.name=="Garden Dash")
		assert(math.abs(t.position.Y-L.floorY)<.01,"on the den floor")
		assert(math.abs(flat(t.position,gate)-Show.GateFront)<.01,"GateFront in front of the gate")
		local bay=DenLayout.bay(L,"dash")
		assert((t.position-gate):Dot(bay.frame.LookVector)>0,"on the players' side")
		assert(DenLayout.inRoom(L,t.position,0),"inside the den")
		assert(flat(t.position,gate)+t.arrive<=5.1,"arriving puts the player inside the prompt's 6-stud reach (3.2 up)")
		assert(t.pinAt and flat(t.pinAt,gate)<.01,"the pin over the gate")
		local pad=Vector3.new(Course.Pad.x/100,Course.Pad.y/100,Course.Pad.z/100)
		assert(flat(t.position,pad)>60,"not the old meadow pad")
		-- the fallback: dry legs to the doorstep, in through the mouth to the gate
		assert(t.fallback and t.fallback[1]==plaza and t.fallback[#t.fallback]==t.position and Trail.dry(t.fallback))
		assert(table.find(t.fallback,L.doorstep.at)and table.find(t.fallback,L.pin),"by the doorstep and the mouth")
		local m=L.mouth
		local inner=t.fallback[#t.fallback-1]
		local u=(m.z-inner.Z)/(t.position.Z-inner.Z)
		local x=inner.X+(t.position.X-inner.X)*u
		assert(u>=0 and u<=1 and x>m.x1 and x<m.x2,"the last leg passes through the mouth")
	end)
	test("row 5: the live Den_gate part wins over the layout's numbers (never stale)",function()
		local moved=gate+Vector3.new(4,0,-2)
		local t=Show.dash({from=plaza,denOpen=true,gateAt=moved,layout=L,pad=Course.Pad})
		assert(math.abs(flat(t.position,moved)-Show.GateFront)<.01 and flat(t.pinAt,moved)<.01,"follows the part")
		-- no layout: the part alone, on the floor under its prompt point
		local bare=Show.dash({from=plaza,denOpen=true,gateAt=moved,pad=Course.Pad})
		assert(bare.kind=="den"and flat(bare.position,moved)<.01 and math.abs(bare.position.Y-(moved.Y-DenLayout.Kinds.dash.prompt.Y))<.01)
		-- the part lookup: the folder DenClient builds
		local part={Name="Den_gate",IsA=function(_,class)return class=="BasePart"end}
		local folder={FindFirstChild=function(_,name)return if name=="Den_gate"then part else nil end}
		local world={FindFirstChild=function(_,name)return if name=="EggDropDenPrompts"then folder else nil end}
		assert(Show.denGatePart(world)==part)
		assert(Show.denGatePart({FindFirstChild=function()return nil end})==nil and Show.denGatePart(nil)==nil)
	end)
	test("row 5: Den closed (live, or no gate at all): the meadow pad's edge on the player's side, as before",function()
		local pad=Vector3.new(Course.Pad.x/100,Course.Pad.y/100,Course.Pad.z/100)
		for _,ctx in ipairs({{from=plaza,denOpen=false,layout=L,pad=Course.Pad},{from=plaza,denOpen=true,pad=Course.Pad}})do
			local t=Show.dash(ctx)
			assert(t and t.kind=="pad")
			assert(math.abs(flat(t.position,pad)-Course.Pad.r/100)<.01 and flat(t.position,plaza)<flat(pad,plaza),"the near edge")
			assert(t.fallback[1]==plaza and t.fallback[2]==t.position)
		end
		assert(Show.dash(nil)==nil and Show.dash({denOpen=true,layout=L})==nil)
	end)
	return{passed=#cases,cases=cases}
end
