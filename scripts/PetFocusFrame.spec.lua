-- Beta (64) row 1 (qa-2026-11-30-beta64/FEEDBACK.md, shot-01; Spencer: "The petting screen moved the camera up? So the
-- bear is lower? I kinda wanted the opposite"). The petting view's framing, pure: the free rect between the screen's
-- controls (FocusRow.freeReserve, PetGreetingShot.freeInsets) and the framed plan (PetGreetingShot.plan with `frame`):
-- the whole idle-motion envelope inside the free rect, the rest body centred in it and big. Projected through the plan's
-- own camera at the phone (874 x 402 with the 58 px top bar and the notch insets) and desktop sizes.
-- Usage: offline in scripts/run_dash_server_specs.py (pure; no engine).
return function(client)
	local Shot=require(client.PetGreetingShot)
	local Row=require(client.FocusRow)
	local C=require(game:GetService("ReplicatedStorage").Shared.PetCuddle)
	local cases,metrics={},{}
	local function test(name,run)run();table.insert(cases,name)end
	local function corners(low,high)
		local out={}
		for x=0,1 do for y=0,1 do for z=0,1 do
			table.insert(out,Vector3.new(if x==0 then low.X else high.X,if y==0 then low.Y else high.Y,if z==0 then low.Z else high.Z))
		end end end
		return out
	end
	-- A Bear-sized rest body (body-relative, 1.72 tall) and its idle-motion envelope (head turn, breath, greeting:
	-- a little headroom above, less below and at the sides), as captureFocusedSubject returns them.
	local body=corners(Vector3.new(-.62,-.86,-.5),Vector3.new(.62,.86,.5))
	local function envelopeOf(low,high)
		local points=corners(low,high);local names={}
		for i=1,#points do names[i]="Piece"end
		return{points=points,names=names,center=(low+high)*.5,size=high-low,targetFraction=.72}
	end
	local bear=envelopeOf(Vector3.new(-.7,-.9,-.58),Vector3.new(.7,.98,.58))
	-- A floating charm (Dot) well above the head: the envelope's centre sits far above the body's.
	local charmed=envelopeOf(Vector3.new(-.7,-.9,-.58),Vector3.new(.7,1.5,.58))
	local floor={cf=CFrame.new(0,3.5,0),size=Vector3.new(112,1,96)}
	local function args(viewport,envelope,frame,top,bottom)
		return{rootPosition=Vector3.new(0,7,0),forward=Vector3.new(0,0,-1),size=Vector3.new(1.24,1.72,1),silhouette=body,focusEnvelope=envelope,
			centerOffset=Vector3.new(0,.86,0),aspect=viewport.X/viewport.Y,viewportHeight=viewport.Y,safeTopInset=top or 0,safeBottomInset=bottom or 0,
			animationTopReserve=.4,frame=frame,floor=floor,ground=function()return 4.025 end,clear=function()return true end}
	end
	local function boxes(plan,argument,viewport,camera)
		local pose=CFrame.new(plan.origin)*CFrame.Angles(0,plan.yaw,0)*CFrame.new(argument.centerOffset)
		return Shot.screenBox(camera or plan.camera,body,pose,viewport),Shot.screenBox(camera or plan.camera,argument.focusEnvelope.points,pose,viewport)
	end
	local function within(box,free,viewport,label)
		local l,r,t,b=free.left,viewport.X-free.right,free.top,viewport.Y-free.bottom
		assert(box.left>=l-.5 and box.right<=r+.5 and box.top>=t-.5 and box.bottom<=b+.5,
			string.format("%s: box %.1f..%.1f x %.1f..%.1f leaves the free rect %.1f..%.1f x %.1f..%.1f",label,box.left,box.right,box.top,box.bottom,l,r,t,b))
	end
	-- The phone of shot-01: 874 x 402 points, the 58 px Roblox top bar, the focus root inside the notch insets (62 left,
	-- 67 right), so 745 x 344 from (62, 58).
	local PHONE=Vector2.new(874,402)
	local function phoneFree(cuddle)
		local reserve=Row.freeReserve({cuddle=cuddle,sizes=if cuddle then C.layout(745,344)else nil,leftColumn=124,rowHeight=48})
		return Shot.freeInsets(PHONE,{x=62,y=58,w=745,h=344},reserve),reserve
	end
	local function framed(label,viewport,free,envelope,minimumFill)
		local argument=args(viewport,envelope,free)
		local plan=assert(Shot.plan(argument),label..": no plan")
		assert(plan.framed==true and plan.free==free,label..": the plan is final (cuddleShot leaves it)")
		local bodyBox,envelopeBox=boxes(plan,argument,viewport)
		-- Studio check (beta 64): the motion envelope only has to stay on screen; the rest body fills the free rect
		within(envelopeBox,{left=0,right=0,top=0,bottom=0},viewport,label.." envelope")
		within(bodyBox,free,viewport,label.." body")
		local freeH,freeW=viewport.Y-free.top-free.bottom,viewport.X-free.left-free.right
		local freeY,freeX=free.top+freeH*.5,free.left+freeW*.5
		local bodyY,bodyX=(bodyBox.top+bodyBox.bottom)*.5,(bodyBox.left+bodyBox.right)*.5
		local fill=(bodyBox.bottom-bodyBox.top)/freeH
		assert(math.abs(bodyY-freeY)<=freeH*.04,string.format("%s: body centre y %.1f, free centre %.1f",label,bodyY,freeY))
		assert(math.abs(bodyX-freeX)<=freeW*.03,string.format("%s: body centre x %.1f, free centre %.1f",label,bodyX,freeX))
		assert(fill>=minimumFill,string.format("%s: body fills %.2f of the free height (want %.2f+)",label,fill,minimumFill))
		assert(fill<=Shot.FrameFill+.03,label..": body over FrameFill")
		table.insert(metrics,string.format("%s: free y %d..%d x %d..%d; body y %.0f..%.0f (centre %.0f vs %.0f) x %.0f..%.0f (centre %.0f vs %.0f), fills %.2f",
			label,free.top,viewport.Y-free.bottom,free.left,viewport.X-free.right,bodyBox.top,bodyBox.bottom,bodyY,freeY,bodyBox.left,bodyBox.right,bodyX,freeX,fill))
		return plan,bodyBox
	end
	local ok,problem=pcall(function()
		test("the phone's free rect: under the name pill, over the Rub pill, between the left column and the heart",function()
			local free,reserve=phoneFree(true)
			assert(reserve.top==48 and reserve.bottom==46 and reserve.left==124 and reserve.right==72,"pet2 reserve (phone sizes)")
			-- 58 + 48 + 8; 46 + 8; 62 + 124 + 8; 67 + 72 + 8.
			-- beta 65 row 1: the sides are symmetric (the wider one), so the pet is centred on the screen
			assert(free.top==114 and free.bottom==54 and free.left==194 and free.right==194,
				string.format("free %d %d %d %d",free.top,free.bottom,free.left,free.right))
			local off=phoneFree(false)
			assert(off.top==58+60+8 and off.bottom==40+8 and off.left==194 and off.right==194,"without pet2: the top row and the hint line")
			-- No column laid out yet: the Back key still holds the left; a column that exists reserves its width.
			assert(Row.freeReserve({cuddle=false}).left==60 and Row.freeReserve({cuddle=false,column=true}).left==124)
		end)

		test("phone (874 x 402): the Bear's whole envelope sits in the free rect, its body centred and big",function()
			framed("phone pet2",PHONE,phoneFree(true),bear,.80)
			framed("phone",PHONE,phoneFree(false),bear,.80)
		end)

		test("a charm above the head: the body stays centred (the headroom no longer drags it low) and the charm fits",function()
			framed("phone pet2 charm",PHONE,phoneFree(true),charmed,.55)
		end)

		test("desktop and a small phone keep the same framing",function()
			local desk=Vector2.new(1920,1080)
			local deskRoot={x=0,y=58,w=1920,h=1022}
			local deskFree=Shot.freeInsets(desk,deskRoot,Row.freeReserve({cuddle=true,sizes=C.layout(1920,1022),leftColumn=124,rowHeight=48}))
			assert(deskFree.top==58+54+8 and deskFree.bottom==52+8 and deskFree.left==132 and deskFree.right==132,"desktop free rect (beta 65: symmetric sides)")
			framed("desktop pet2",desk,deskFree,bear,.80)
			framed("desktop pet2 charm",desk,deskFree,charmed,.55)
			local small=Vector2.new(667,375)
			framed("small phone pet2",small,Shot.freeInsets(small,{x=0,y=58,w=667,h=317},Row.freeReserve({cuddle=true,sizes=C.layout(667,317),leftColumn=124,rowHeight=48})),bear,.80)
		end)

		test("the beta 64 shot (old insets, envelope aim, 15% closer) put the Bear low and into the Rub pill",function()
			local free=phoneFree(true)
			local argument=args(PHONE,bear,nil,58+48+24,0)
			local plan=assert(Shot.plan(argument))
			assert(not plan.framed,"no frame: the old plan")
			local closer=CFrame.new(plan.target+(plan.camera.Position-plan.target)*(1-C.CameraCloser))*plan.camera.Rotation
			local bodyBox=boxes(plan,argument,PHONE,closer)
			local freeBottom=PHONE.Y-free.bottom
			local freeY=(free.top+freeBottom)*.5
			local bodyY=(bodyBox.top+bodyBox.bottom)*.5
			assert(bodyBox.bottom>freeBottom and bodyY>freeY+20,string.format("old body y %.0f..%.0f, free bottom %d",bodyBox.top,bodyBox.bottom,freeBottom))
			table.insert(metrics,string.format("beta 64 (old): body y %.0f..%.0f (centre %.0f vs free %.0f), %.0f px into the Rub pill's band",
				bodyBox.top,bodyBox.bottom,bodyY,freeY,bodyBox.bottom-freeBottom))
		end)

		test("code review (beta 65): no framed lens fits (the floor, the foliage): the plan without frame, never nil",function()
			local free=phoneFree(true)
			local plainTop=58+48+24
			local function lens(p)return(p.camera.Position-p.target).Magnitude end
			local framedPlan=assert(Shot.plan(args(PHONE,bear,free)))
			local plainPlan=assert(Shot.plan(args(PHONE,bear,nil,plainTop,0)))
			local refused=lens(framedPlan)
			assert(math.abs(refused-lens(plainPlan))>.05,"the framed and the old lens differ: "..refused.." vs "..lens(plainPlan))
			-- a clear that refuses the framed lens wherever it stands (as a bush in front of it would)
			local argument=args(PHONE,bear,free)
			argument.clear=function(position,target)return math.abs((position-target).Magnitude-refused)>.01 end
			assert(Shot.plan(argument)==nil,"the framed plan alone: refused (beta 65: NoGreetingPlan)")
			local plan=assert(Shot.planFramed(argument,{safeTopInset=plainTop}),"the old path takes over")
			assert(plan.framed==false and plan.free==nil and math.abs(lens(plan)-lens(plainPlan))<.01,"the old plan exactly")
			assert(argument.frame==free,"the caller's args untouched")
			-- a framed lens that fits: the framed plan; no frame and nothing fits: nil, one try
			assert(Shot.planFramed(args(PHONE,bear,free),{safeTopInset=plainTop}).framed==true)
			local tries=0
			local none=args(PHONE,bear,nil,plainTop,0);none.clear=function()tries+=1;return false end
			assert(Shot.planFramed(none,{safeTopInset=plainTop})==nil)
			local once=tries;tries=0;Shot.plan(none);assert(tries==once,"no second plan without a frame")
		end)

		test("code review (beta 65): the blockers' reach covers a framed lens (maximumReach counted only the top inset)",function()
			local root=Vector3.new(0,7,0)
			local desk=Vector2.new(1920,1080)
			local small=Vector2.new(667,375)
			for _,case in ipairs({
				{"phone pet2",PHONE,phoneFree(true),bear},{"phone pet2 charm",PHONE,phoneFree(true),charmed},
				{"desktop pet2",desk,Shot.freeInsets(desk,{x=0,y=58,w=1920,h=1022},Row.freeReserve({cuddle=true,sizes=C.layout(1920,1022),leftColumn=124,rowHeight=48})),bear},
				{"small phone pet2",small,Shot.freeInsets(small,{x=0,y=58,w=667,h=317},Row.freeReserve({cuddle=true,sizes=C.layout(667,317),leftColumn=124,rowHeight=48})),bear},
			})do
				local label,viewport,free,envelope=case[1],case[2],case[3],case[4]
				local argument=args(viewport,envelope,free)
				local plan=assert(Shot.plan(argument),label)
				local size=argument.size
				local reach=Shot.framedReach(size,argument.aspect,viewport.Y,free,0,argument.animationTopReserve)
				local lensFromRoot=(plan.camera.Position-root).Magnitude
				assert(reach>=lensFromRoot,string.format("%s: framed reach %.1f, lens %.1f from the root",label,reach,lensFromRoot))
				local old=Shot.maximumReach(size,argument.aspect,0,viewport.Y,free.top,argument.animationTopReserve)
				table.insert(metrics,string.format("%s: lens %.1f from the root; framedReach %.1f (maximumReach %.1f)",label,lensFromRoot,reach,old))
				-- and the lazy guard: any lens farther out is covered by its own blockReach
				local need=Shot.blockReach(root,plan.camera.Position,plan.target,size)
				assert(need>=lensFromRoot and need>=(plan.target-root).Magnitude+size.Magnitude,label..": blockReach")
			end
			assert(Shot.framedReach(Vector3.one,1,400,nil)==0,"no frame: nothing extra")
		end)
	end)
	if not ok then error(problem,0)end
	for _,line in ipairs(metrics)do print("  "..line)end
	return{passed=#cases,cases=cases,metrics=metrics}
end
