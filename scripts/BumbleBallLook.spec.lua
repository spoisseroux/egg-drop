-- Beta 60 row 4: the textured look (Look.Textured, one sphere with a painted map per kind, no bands or discs) and its
-- squash; the band and disc cases below cover Look.Textured = false.
-- Bumble balls, the look's data (GARDEN-B38-BRIEF section 1, Fable; Spencer's beta 37 note 12): the three plain balls'
-- toy patterns from the band and disc system. Felt: pale sky felt, three meridians 60 degrees apart (coral, teal,
-- mustard), cream caps on the poles where they cross, 6 parts. Wicker (Dot): mustard rubber, fourteen cream dots (six
-- .8 on the axes, eight .6 on the corners), five to seven in any view, 15 parts. Cork (Hoop): deep teal rubber, three
-- cream rings round one axis (-.62, 0, .62; .14, .3, .14 wide), coral pole caps, 6 parts. Every surface matte; every
-- disc sits on the surface over its axis; the ids and homes unchanged; no two bodies alike.
-- Usage (Client): require(PlayerScripts.Client.ZZSpecs.BumbleBallLook)(PlayerScripts.Client)
-- Offline: python scripts/run_dash_server_specs.py
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Balls=require(Shared.BumbleBalls)
	local Look=require(client.BumbleBallLook)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b,eps)return math.abs(a-b)<=(eps or 1e-6)end
	local R=Balls.Radius

	test("the ids, homes and feel unchanged; five kinds, each drawn; the part counts (felt 6, wicker 15, cork 6, patch 7, stripe 5)",function()
		local ids={}
		for _,entry in ipairs(Balls.List or Balls.Places or {})do table.insert(ids,entry.id)end
		if #ids==0 then for id in pairs(Balls.ById)do table.insert(ids,id)end end
		table.sort(ids)
		assert(table.concat(ids,",")=="cork,felt,patch,stripe,wicker","ids "..table.concat(ids,","))
		for _,id in ipairs(ids)do assert(Look.Kinds[id],id.." has a look")end
		assert(Balls.ById.felt.home==Vector2.new(-30,27)and Balls.ById.wicker.home==Vector2.new(42,-11)and Balls.ById.cork.home==Vector2.new(58,30))
		for _,id in ipairs({"felt","wicker","cork"})do assert(Balls.ById[id].feel=="steady",id)end
		-- The band and disc look (Look.Textured = false).
		local want={felt=6,wicker=15,cork=6,patch=7,stripe=5}
		for id,n in pairs(want)do assert(Look.partCount(id,false)==n,id.." parts "..Look.partCount(id,false))end
	end)

	test("textured (beta 60 row 4, ART-BALL): on by default; each kind its own painted map; one body, no bands or discs; Fable's sphere turned back by pi",function()
		assert(Look.Textured==true,"textured by default")
		assert(Look.MeshId:match("^rbxassetid://%d+$")and Look.MeshSize==240,"the uploaded sphere, 240 across")
		local want={felt="136701505530690",wicker="112330917408288",cork="116446328799216",patch="98240177045140",stripe="85165996292575"}
		local seen={}
		for id,kind in pairs(Look.Kinds)do
			assert(kind.texture=="rbxassetid://"..want[id],id.." texture "..tostring(kind.texture))
			assert(not seen[kind.texture],id.." shares a texture");seen[kind.texture]=true
			assert(Look.partCount(id)==1 and Look.partCount(id,true)==1,id.." textured: the body alone")
		end
		-- The FBX lands turned pi about Y (Studio uvcheck: +X showed Fable's -X ring, +Z her -Z disc, +Y her cap).
		local turn=Look.MeshTurn
		assert(turn:VectorToWorldSpace(Vector3.xAxis):Dot(-Vector3.xAxis)>.999,"X flipped")
		assert(turn:VectorToWorldSpace(Vector3.zAxis):Dot(-Vector3.zAxis)>.999,"Z flipped")
		assert(turn:VectorToWorldSpace(Vector3.yAxis):Dot(Vector3.yAxis)>.999,"poles stay on Y")
		assert(Look.TexturedMaterial=="Fabric","matte")
	end)

	test("textured build: a body with one FileMesh SpecialMesh (Fable's sphere, the kind's map, white) and the shadow; no bands or discs; drawn spun and squashed on the ground",function()
		for id,kind in pairs(Look.Kinds)do
			local folder=Instance.new("Folder")
			local look=Look.build(id,folder)
			assert(look.textured and #look.bands==0 and #look.parts==2,id.." two parts")
			local names={}
			for _,child in ipairs(look.model:GetChildren())do names[child.Name]=true;assert(not child.Name:match("^Band")and not child.Name:match("^Disc"),id.." "..child.Name)end
			assert(names.Body and names.Shadow,id.." body and shadow")
			local mesh=look.mesh
			assert(mesh.MeshType==Enum.MeshType.FileMesh and mesh.MeshId==Look.MeshId and mesh.TextureId==kind.texture,id.." mesh")
			local c=look.body.Color
			assert((mesh.VertexColor-Vector3.one).Magnitude<1e-9 and near(c.R,1)and near(c.G,1)and near(c.B,1),id.." untinted")
			-- Rolled a quarter turn and squashed on flat ground at 10: the body turns with the spin, its bottom stays on 10.
			look:roll(Vector3.new(R*math.pi/2,0,0))
			local q=.12
			look:draw(Vector3.new(4,10+R,-3),1,q,10)
			local frame=look.body.CFrame
			assert((frame.Rotation:Inverse()*(look.spin*Look.MeshTurn)).Position.Magnitude<1e-9,"spun")
			local _,tall=Look.squashAxes(look.spin*Look.MeshTurn,q)
			assert(near(frame.Position.Y-R*tall,10,1e-6),id.." on the ground")
			assert(near(look.shadow.CFrame.Position.Y,10.04,1e-6),id.." shadow on the ground")
			look:destroy()
		end
		-- The switch: Look.Textured = false builds today's bands and discs again.
		Look.Textured=false
		local ok,err=pcall(function()
			local old=Look.build("cork",Instance.new("Folder"))
			assert(not old.textured and #old.bands==5 and #old.parts==7,"the band and disc cork")
			old:destroy()
		end)
		Look.Textured=true
		assert(ok,err)
	end)

	test("textured squash: exact along world up when an axis is up, round (no tilt) with none near up, never sinks into the ground",function()
		local q=.18
		-- Upright (and turned about Y): the old squash exactly.
		for _,rotation in ipairs({CFrame.identity,Look.MeshTurn,CFrame.Angles(0,1.3,0)*Look.MeshTurn})do
			local axes,tall=Look.squashAxes(rotation,q)
			assert(near(axes.Y,1-q,1e-9)and near(axes.X,1+q/2,1e-9)and near(axes.Z,1+q/2,1e-9),"upright squash")
			assert(near(tall,1-q,1e-9),"height 1 - squash")
		end
		-- Rolled a quarter turn: the squash moves to the axis now pointing up.
		local axes,tall=Look.squashAxes(CFrame.Angles(0,0,math.pi/2),q)
		assert(near(axes.X,1-q,1e-9)and near(axes.Y,1+q/2,1e-9)and near(tall,1-q,1e-9),"rolled squash")
		-- No axis near up (the body's diagonal up): round, the size of the ball.
		local a,b=Vector3.new(1,-1,0).Unit,Vector3.new(1,1,1).Unit
		local diag=CFrame.fromMatrix(Vector3.zero,a,b,a:Cross(b)):Inverse() -- its local (1,1,1) points up
		assert(diag:VectorToObjectSpace(Vector3.yAxis):Dot(b)>.999999)
		local dAxes,dTall=Look.squashAxes(diag,q)
		assert(math.abs(dAxes.X-dAxes.Y)<1e-6 and math.abs(dAxes.Y-dAxes.Z)<1e-6 and near(dTall,1,1e-6),"diagonal: round")
		-- Any spin: the drawn height (tall) matches the ellipsoid's real vertical half-height, so the bottom stays put.
		local random=Random.new(60)
		for _=1,200 do
			local rotation=CFrame.fromAxisAngle(Vector3.new(random:NextNumber(-1,1),random:NextNumber(-1,1),random:NextNumber(-1,1)+.01).Unit,random:NextNumber(0,math.pi))
			local a,t=Look.squashAxes(rotation,q)
			local up=rotation:VectorToObjectSpace(Vector3.yAxis)
			local h=math.sqrt((a.X*up.X)^2+(a.Y*up.Y)^2+(a.Z*up.Z)^2)
			assert(near(t,h,1e-9)and t<=1+1e-9 and t>=1-q-1e-9,"height "..t)
		end
		local zeroAxes,zeroTall=Look.squashAxes(CFrame.Angles(.4,.9,1.7),0)
		assert(near(zeroAxes.X,1,1e-12)and near(zeroAxes.Y,1,1e-12)and near(zeroAxes.Z,1,1e-12)and near(zeroTall,1,1e-12),"no squash, round")
	end)

	test("matte only: Fabric, Rubber or SmoothPlastic bodies, bands and discs; no Neon, Glass, Metal or Foil; no two bodies the same colour",function()
		local allowed={Fabric=true,Rubber=true,SmoothPlastic=true}
		local bodies={}
		for id,kind in pairs(Look.Kinds)do
			assert(allowed[kind.material],id.." body "..kind.material)
			for _,band in ipairs(kind.bands)do assert(allowed[band.material],id.." band "..band.material)end
			if kind.discs then assert(allowed[kind.discMaterial],id.." disc "..kind.discMaterial)end
			assert(not bodies[kind.color],id.." shares a body colour with "..tostring(bodies[kind.color]))
			bodies[kind.color]=id
		end
		-- Fable B38: the brown family is gone from the old three; felt's body is pale sky, apart from Patch's cream.
		assert(Look.Kinds.felt.color=="#CFE6F2"and Look.Kinds.wicker.color=="#F2C14E"and Look.Kinds.cork.color=="#3E8E86")
	end)

	test("felt: three meridians through both poles, 60 degrees apart, coral, teal and mustard, .9 wide; cream caps on the poles over the band rims",function()
		local kind=Look.Kinds.felt
		assert(#kind.bands==3)
		local colours,normals={}, {}
		for i,band in ipairs(kind.bands)do
			assert(band.offset==0 and near(band.width,.9)and near(band.across,2.42),"band "..i)
			assert(band.material=="Fabric")
			colours[band.color]=true
			-- The disc's axis (local X turned): horizontal, so its rim passes through both poles.
			local axis=(band.turn or CFrame.identity):VectorToWorldSpace(Vector3.xAxis)
			assert(near(axis.Y,0,1e-9),"a meridian")
			table.insert(normals,axis)
		end
		assert(colours["#E8785A"]and colours["#7FB8A4"]and colours["#F2C14E"],"coral, teal, mustard")
		for i=1,3 do
			for j=i+1,3 do
				local angle=math.deg(math.acos(math.clamp(math.abs(normals[i]:Dot(normals[j])),0,1)))
				assert(near(angle,60,1e-3),"60 apart ("..angle..")")
			end
		end
		assert(#kind.discs==2)
		for _,disc in ipairs(kind.discs)do
			assert(math.abs(disc.axis.Y)==1 and disc.color=="#F4E8CF","a cream cap on each pole")
			local f=Look.discFrame(disc.axis,kind.disc.X,kind.proud)
			assert(near(f.Position.Magnitude+kind.disc.X/2,R+kind.proud,1e-9),"proud .04")
			assert(R+kind.proud>kind.bands[1].across/2,"over the band rims")
		end
	end)

	test("wicker (Dot): fourteen cream dots, six .8 on the axes and eight .6 on the corners, on the surface; any view shows five to seven",function()
		local kind=Look.Kinds.wicker
		assert(#kind.bands==0 and #kind.discs==14)
		local axes,corners=0,0
		for _,disc in ipairs(kind.discs)do
			assert(disc.color=="#F4E8CF"and near(disc.axis.Magnitude,1,1e-9))
			local flat=disc.size or kind.disc
			local onAxis=math.abs(math.abs(disc.axis.X)+math.abs(disc.axis.Y)+math.abs(disc.axis.Z)-1)<1e-9
			if onAxis then axes+=1;assert(near(flat.Y,.8),"axis dot .8")
			else corners+=1;assert(near(flat.Y,.6)and near(math.abs(disc.axis.X),1/math.sqrt(3),1e-9),"corner dot .6")end
			local f=Look.discFrame(disc.axis,flat.X,kind.proud)
			assert(near(f.Position.Magnitude+flat.X/2,R+.02,1e-9),"proud .02")
			assert(near(((f*CFrame.new(1,0,0)).Position-f.Position):Dot(disc.axis),1,1e-9),"faces out")
		end
		assert(axes==6 and corners==8)
		-- No two dots overlap (their rims at least a little apart on the surface).
		for i,a in ipairs(kind.discs)do
			for j=i+1,#kind.discs do
				local b=kind.discs[j]
				local arc=math.acos(math.clamp(a.axis:Dot(b.axis),-1,1))*R
				local ra,rb=(a.size or kind.disc).Y/2,(b.size or kind.disc).Y/2
				assert(arc>ra+rb+.1,"dots "..i.." and "..j.." overlap")
			end
		end
		-- Any view: the dots whose middles face the camera within 80 degrees (the ones right on the rim are edge-on).
		local fewest,most,five,views=math.huge,0,0,0
		local random=Random.new(38)
		for _=1,400 do
			local v=Vector3.new(random:NextNumber(-1,1),random:NextNumber(-1,1),random:NextNumber(-1,1))
			if v.Magnitude>.1 then
				v=v.Unit
				local n=0
				for _,disc in ipairs(kind.discs)do if disc.axis:Dot(v)>math.cos(math.rad(80))then n+=1 end end
				fewest,most=math.min(fewest,n),math.max(most,n)
				views+=1
				if n>=5 then five+=1 end
			end
		end
		-- Fable's "five to seven": seven at most, five or more from most angles, never fewer than four.
		assert(fewest>=4 and most<=7 and five/views>=.75,"in view: "..fewest.." to "..most..", five or more "..five.."/"..views)
	end)

	test("cork (Hoop): three cream rings round one axis (-.62, 0, .62; .14, .3, .14), each sized to its section and just proud; coral caps on that axis's poles",function()
		local kind=Look.Kinds.cork
		assert(#kind.bands==3 and #kind.discs==2)
		local want={{-.62,.14},{0,.3},{.62,.14}}
		for i,band in ipairs(kind.bands)do
			assert(near(band.offset,want[i][1])and near(band.width,want[i][2])and band.color=="#F4E8CF"and band.turn==nil,"ring "..i)
			-- Look.build's section maths: the rim a hair over the surface at its offset.
			local d=band.across or 2*math.sqrt(math.max(0,R*R-band.offset*band.offset))+.05
			local rim=Vector2.new(band.offset,d/2).Magnitude
			assert(rim>R and rim<R+.05,"just proud ("..rim..")")
		end
		for _,disc in ipairs(kind.discs)do
			assert(math.abs(disc.axis.X)==1 and disc.color=="#E8785A","a coral cap on each pole of the rings' axis")
			-- Clear of the outer rings.
			local capEdge=math.asin((kind.disc.Y/2)/R)
			local ringAngle=math.acos((.62+.07)/R)
			assert(capEdge<ringAngle,"the cap clears the outer ring")
		end
	end)

	test("beta 61 row 9: the fallback reads the engine's fetch status (never PreloadAsync's callback), waits on None and Loading, fails on Failure, TimedOut or the wait running out",function()
		local S=Enum.AssetFetchStatus
		assert(Look.verdict(S.Success)=="ok"and Look.verdict(S.Failure)=="fail"and Look.verdict(S.TimedOut)=="fail")
		assert(Look.verdict(S.Loading)=="wait"and Look.verdict(S.None)=="wait"and Look.verdict(nil)=="wait")
		local saved={pending=Look.pending,loaded=Look.loaded,failed=Look.failed,fail=Look.fail}
		local ok,err=pcall(function()
			local failedIds={}
			Look.pending,Look.loaded,Look.failed={},{},{}
			Look.fail=function(id)Look.failed[id]=true;table.insert(failedIds,id)end
			Look.pending={a=10,b=10,c=10,d=10}
			local statuses={a=S.Success,b=S.Loading,c=S.Failure}
			local function status(id)if id=="d"then error("offline")end return statuses[id]end
			assert(Look.settle(status,1)==true,"b and d still waiting")
			assert(Look.loaded.a and Look.failed.c and Look.pending.b and Look.pending.d and not Look.pending.a and not Look.pending.c)
			-- Past the wait: whatever has not loaded goes plain.
			assert(Look.settle(status,10)==false and Look.failed.b and Look.failed.d,"timed out")
			assert(#failedIds==3)
		end)
		Look.pending,Look.loaded,Look.failed,Look.fail=saved.pending,saved.loaded,saved.failed,saved.fail
		assert(ok,err)
	end)

	test("code review (beta 61): a 12 s wait; a build whose ids are settled or already waiting asks nothing again; an unparented body goes plain once parented",function()
		assert(Look.ProbeWait==12)
		local saved={pending=Look.pending,loaded=Look.loaded,failed=Look.failed}
		local ok,err=pcall(function()
			Look.pending,Look.loaded,Look.failed={},{a=true},{b=true}
			assert(not Look.claim({"a","b"},0),"settled: no preload")
			assert(Look.claim({"a","c"},0)and Look.pending.c==Look.ProbeWait,"a new id: one preload")
			assert(not Look.claim({"c"},1),"already waiting: none again")
		end)
		Look.pending,Look.loaded,Look.failed=saved.pending,saved.loaded,saved.failed
		assert(ok,err)
		for id in pairs(Look.Kinds)do
			local look=Look.build(id,Instance.new("Folder"))
			if look.textured then
				look.body.Parent=nil
				look:plain()
				assert(not look.isPlain,id.." waits for a parent")
				assert(Look.waitingPlain[look],id.." waiting")
				look.body.Parent=look.model
				if not look.isPlain then local other=Look.build(id,Instance.new("Folder"));other:destroy()end -- the next build retries
				assert(look.isPlain and look.mesh.MeshType==Enum.MeshType.Sphere and not Look.waitingPlain[look],id.." plain once parented")
			end
			look:destroy()
		end
	end)

	test("beta 61 row 9: plain() leaves no FileMesh behind (a fresh Sphere mesh, no MeshId or TextureId), the kind's colour, drawn ball-sized",function()
		for id,kind in pairs(Look.Kinds)do
			local look=Look.build(id,Instance.new("Folder"))
			local before=look.mesh
			look:plain()
			local mesh=look.mesh
			assert(mesh~=before and before.Parent==nil,id.." the textured mesh is gone")
			assert(mesh.MeshType==Enum.MeshType.Sphere and(mesh.MeshId==nil or mesh.MeshId=="")and(mesh.TextureId==nil or mesh.TextureId==""),id.." a plain sphere")
			local c,want=look.body.Color,Color3.fromHex(kind.color)
			assert(mesh.Parent==look.body and near(c.R,want.R)and near(c.G,want.G)and near(c.B,want.B),id.." in its colour")
			look:draw(Vector3.new(0,10+R,0),1,.1,10)
			local scale=look.mesh.Scale
			assert(scale.X<1.2 and scale.Y<1.2 and scale.Z<1.2 and scale.Y>.8,id.." ball-sized, not the 240-wide mesh ("..tostring(scale)..")")
			look:plain() -- twice is harmless
			assert(look.mesh==mesh)
			look:destroy()
		end
	end)

	return{passed=#cases,cases=cases}
end
