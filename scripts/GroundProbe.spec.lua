-- Seating a flat-bottomed prop on what is drawn under it (GroundProbe; beta 46 note 6, DIAGNOSIS 6): the probe ring,
-- which hits count as drawn (not invisible, not hidden, not locally faded), and the seat: the highest drawn hit within
-- the slack (the second highest from five hits, so one stray hit never lifts it), sunk a little, a skirt to the lowest.
-- Pure, no rays. Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.GroundProbe)(PlayerScripts.Client).
return function(client)
	local Probe=require(client.GroundProbe)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b)return math.abs(a-b)<1e-6 end

	test("the points: the centre first, then the ring evenly round it at the radius, Y kept",function()
		local c=Vector3.new(-31,4.07,-11)
		local list=Probe.points(c,1.6,8)
		assert(#list==9 and list[1]==c)
		for i=2,9 do
			local p=list[i]
			assert(near(Vector3.new(p.X-c.X,0,p.Z-c.Z).Magnitude,1.6)and near(p.Y,c.Y),"on the ring")
		end
		assert(near((list[2]-list[6]).Magnitude,3.2),"opposite points across the ring")
	end)

	test("drawn: the hidden station marble, the invisible walk-map tile and a locally faded landmark are not drawn",function()
		assert(Probe.drawn({transparency=0})and Probe.drawn({transparency=.5,["local"]=0}))
		assert(not Probe.drawn({transparency=1}),"W7C_Ground: invisible")
		assert(not Probe.drawn({transparency=0,hidden=true}),"WorldHidden (the egg corner's station marble)")
		assert(not Probe.drawn({transparency=0,["local"]=1}),"LocalTransparencyModifier 1 (the Wobble Egg's old landmark)")
		assert(not Probe.drawn({transparency=.96})and not Probe.drawn(nil)and not Probe.drawn({transparency=0/0}))
	end)

	test("the seat: the highest drawn hit sunk, a skirt to the lowest; hits outside the slack never count",function()
		local s=Probe.seat({4.1,4.3,3.9,nil},4.07,4,{sink=.08})
		assert(near(s.y,4.22)and near(s.skirt,4.22-3.9)and s.used==3 and near(s.top,4.3)and near(s.low,3.9))
		s=Probe.seat({4.1,6.5,1.0},4.07,3,{sink=.08})
		assert(near(s.y,4.02)and s.used==1 and s.skirt==0,"a pet's back (6.5) and a drop (1.0) are outside the slack")
		s=Probe.seat({nil,nil},4.07,2)
		assert(s.y==4.07 and s.skirt==0 and s.used==0,"no drawn hit: the expected ground, no sink")
		s=Probe.seat({4,4,4,4,4,4,4,4,4.9},4,9,{sink=0})
		assert(near(s.y,4),"five hits or more: one stray high hit (a pebble, a pet's foot) does not lift it")
		s=Probe.seat({4,4.9},4,2,{sink=0})
		assert(near(s.y,4.9),"fewer than five: the highest")
		s=Probe.seat({4.5,3.5},4,2,{sink=0,skirtMax=.5})
		assert(near(s.skirt,.5),"the skirt is capped")
	end)

	test("seatAt: the ring through a ray stand-in (a slope under the rim); a ray that throws counts as no hit",function()
		local c=Vector3.new(0,10,0)
		local s=Probe.seatAt(c,10,1.6,8,nil,{sink=.1,ray=function(p)return 10+p.X*.2 end})
		assert(s.used==9 and near(s.y,10+1.6*.2*math.cos(math.rad(45))-.1),"the second highest (two rim points tie high)")
		assert(s.skirt>0 and near(s.low,10-1.6*.2))
		local t=Probe.seatAt(c,10,1.6,8,nil,{ray=function()error("no")end})
		assert(t.y==10 and t.used==0)
	end)

	return {passed=#cases,cases=cases}
end
