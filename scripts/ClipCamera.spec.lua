-- Clip director v1 (CLIP-DIRECTOR-BRIEF section 2): ClipCamera, the pure solver. The subject's size in the frame matches
-- the target in both shapes (by height and by width), the 9:16 eye line sits 55-62% up, a pal's lens is at its eye height or
-- up to 5 degrees under it, and every eased move lands exactly on both ends.
-- Offline: DASH_SPECS="ClipCamera" python scripts/run_dash_server_specs.py
return function()
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Cam=require(Shared.ClipCamera)
	local Shots=require(Shared.ClipShots)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b,tol)return math.abs(a-b)<=(tol or 1e-6)end
	local function vnear(a,b,tol)return(a-b).Magnitude<=(tol or 1e-6)end
	local pal={base=Vector3.new(10,2,-4),height=2.4,width=2,look=Vector3.new(1,0,1).Unit,kind="pal"}
	local guest={base=Vector3.new(-30,0,12),height=3,width=2.6,look=Vector3.new(0,0,-1),kind="pal"}
	local shapes={{"9x16",9/16},{"16x9",16/9}}

	test("size: the subject fills the asked part of the frame, by height, both shapes",function()
		for _,subject in ipairs({pal,guest})do
			for _,shape in ipairs(shapes)do
				for _,size in ipairs({.25,.3,.45,.55})do
					for _,fov in ipairs({30,35,45,55})do
						local pose=Cam.solve(subject,{size=size,fov=fov,yaw=20,height=-.05},shape[2])
						local got=Cam.measure(pose,shape[2],subject)
						assert(near(got,size,.01),string.format("%s size %.2f fov %d got %.4f",shape[1],size,fov,got))
						assert(pose.fov==fov,"the lens is the shot's")
					end
				end
			end
		end
	end)
	test("size: by width (the close-up's face 60-70% of the frame's width), both shapes",function()
		for _,shape in ipairs(shapes)do
			for _,size in ipairs({.6,.65,.7})do
				local pose=Cam.solve(pal,{size=size,by="width",fov=30,yaw=20},shape[2])
				local got=Cam.measure(pose,shape[2],pal,"width")
				assert(near(got,size,.01),string.format("%s width %.2f got %.4f",shape[1],size,got))
			end
		end
	end)
	test("the eye line: 55-62% up the frame, for every v1 shot that frames a subject",function()
		assert(Cam.EyeLine>=.55 and Cam.EyeLine<=.62)
		for id,seq in pairs(Shots.Sequences)do
			for i,b in ipairs(seq.beats)do
				local s=b.shot
				if s.subject and s.fov and s.move~="TILT"then
					for _,shape in ipairs(shapes)do
						local pose=Cam.solve(pal,s,shape[2])
						local _,line=Cam.measure(pose,shape[2],pal)
						assert(line>=.55 and line<=.62,string.format("%s beat %d %s: eye line %.3f",id,i,shape[1],line))
					end
				end
			end
		end
	end)
	test("the 9:16 frame: the crown under the top 12%, the eye line in the band at a hero size",function()
		local _,shape=nil,9/16
		local pose=Cam.solve(pal,{size=.5,fov=40,yaw=20,height=0},shape)
		local cf=Cam.cframe(pose)
		local _,top=Cam.project(cf,pose.fov,shape,pal.base+Vector3.new(0,pal.height,0))
		assert((top+1)/2<=.88,"crown below the top 12%: "..(top+1)/2)
		local _,line=Cam.measure(pose,shape,pal)
		assert(line>=.55 and line<=.62)
	end)
	test("height: a pal's lens at its eye or up to 5 degrees under it, never above",function()
		for _,h in ipairs({0,-.1,-.5,-5,.4})do
			local pose,d=Cam.solve(pal,{size=.4,fov=40,yaw=0,height=h},9/16)
			local eye=Cam.eye(pal)
			local drop=eye.Y-pose.position.Y
			assert(drop>=-1e-9,"never above the eye line")
			assert(math.deg(math.atan(drop/d))<=Cam.BelowMax+1e-6,"at most 5 degrees under")
		end
	end)
	test("yaw: 0 faces the camera from the subject's front, 90 from its side",function()
		local front=Cam.solve(pal,{dist=5,fov=40,yaw=0},9/16)
		local eye=Cam.eye(pal)
		local off=front.position-eye
		assert(near(Vector3.new(off.X,0,off.Z).Unit:Dot(pal.look),1,1e-6),"in front")
		local side=Cam.solve(pal,{dist=5,fov=40,yaw=90},9/16)
		local soff=side.position-eye
		assert(near(Vector3.new(soff.X,0,soff.Z).Unit:Dot(pal.look),0,1e-6),"beside")
		assert(near(Vector3.new(soff.X,0,soff.Z).Magnitude,5,1e-6),"at the asked distance")
	end)
	test("eases: every kind hits 0 and 1 exactly, clamps outside, and is monotonic",function()
		for kind in pairs(Cam.Eases)do
			assert(Cam.ease(kind,0)==0 and Cam.ease(kind,1)==1,kind.." ends")
			assert(Cam.ease(kind,-2)==0 and Cam.ease(kind,9)==1,kind.." clamps")
			local last=0
			for i=1,50 do
				local v=Cam.ease(kind,i/50)
				assert(v>=last-1e-12,kind.." monotonic")
				last=v
			end
		end
		assert(Cam.ease("land",.2)>.2,"land is quick then slow")
		assert(near(Cam.ease("inout",.5),.5),"inout is symmetric")
	end)
	test("moves land on both ends: PUSH by distance and by size, ORBIT, CRANE, RACK, blend, a push along the lens",function()
		local push={dist=5,distTo=3,fov=30,yaw=0}
		local a=Cam.solve(pal,Cam.shotAt(push,0),9/16)
		local b=Cam.solve(pal,Cam.shotAt(push,1),9/16)
		assert(near((a.position-Cam.eye(pal)).Magnitude,5,1e-6)and near((b.position-Cam.eye(pal)).Magnitude,3,1e-6),"5 to 3 studs")
		local grow={size=.45,sizeTo=.6,fov=32,yaw=20}
		assert(near(Cam.measure(Cam.solve(pal,Cam.shotAt(grow,0),9/16),9/16,pal),.45,.01))
		assert(near(Cam.measure(Cam.solve(pal,Cam.shotAt(grow,1),9/16),9/16,pal),.6,.01))
		local orbit={size=.45,fov=35,yaw=20,yawTo=60}
		local o1=Cam.solve(pal,Cam.shotAt(orbit,1),9/16)
		local want=Cam.solve(pal,{size=.45,fov=35,yaw=60},9/16)
		assert(vnear(o1.position,want.position,1e-6),"orbit ends at its yawTo")
		local crane={size=.32,fov=50,yaw=160,rise=6}
		local c0=Cam.solve(pal,Cam.shotAt(crane,0),9/16)
		local c1=Cam.solve(pal,Cam.shotAt(crane,1),9/16)
		assert(near(c1.position.Y-c0.position.Y,6,.05),"the crane rises 6 studs")
		local rack0=Cam.solve(guest,{dist=16,fov=50,yaw=30},16/9)
		local r1=Cam.rack(rack0,Cam.eye(guest),44)
		assert(vnear(r1.position,rack0.position)and r1.fov==44,"a rack keeps the camera and changes the lens")
		local _,line=Cam.measure(r1,16/9,guest)
		assert(line>=.55 and line<=.62,"a rack keeps the eye line")
		local from={position=Vector3.new(0,0,0),aim=Vector3.new(0,0,-10),fov=30}
		local to={position=Vector3.new(4,2,0),aim=Vector3.new(4,0,-10),fov=50}
		local s0,s1=Cam.blend(from,to,0),Cam.blend(from,to,1)
		assert(vnear(s0.position,from.position)and s0.fov==30 and vnear(s1.position,to.position)and s1.fov==50,"a blend's ends")
		local p1=Cam.push(from,-3,1,35)
		assert(vnear(p1.position,Vector3.new(0,0,3))and vnear(p1.aim,Vector3.new(0,0,-7))and p1.fov==35,"a pull back 3 studs")
		local p0=Cam.push(from,-3,0,35)
		assert(vnear(p0.position,from.position)and p0.fov==30,"and its start")
	end)
	return {passed=#cases,cases=cases}
end
