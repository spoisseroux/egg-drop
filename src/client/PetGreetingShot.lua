-- Pure bounded framing and greeting-camera lifetime helpers.
local Shot = { Fov = 43, StageReach = 6.7, frontFirst = false }
-- QA v2 R1.4: while on, greeting plans start with the staged front spot (pass 2). The
-- client turns it on for the first Meet after the starter reveal and off when that
-- greeting ends.
function Shot.setFrontFirst(on) Shot.frontFirst = on == true end
local IdleMotion=require(script.Parent.PetIdleMotion)
local function inside(point, floor, margin)
	local p = floor.cf:PointToObjectSpace(point)
	return math.abs(p.X) <= floor.size.X * .5 - margin and math.abs(p.Z) <= floor.size.Z * .5 - margin
end

-- edge: the share of each half-screen the subject may use before the insets (.90, a 5% margin, unless a free
-- frame's insets already carry their own gap; see Shot.freeInsets).
function Shot.fits(camera, center, size, aspect, fov, crestPixelReserve, viewportHeight, safeTopInset, safeBottomInset, safeLeftInset, safeRightInset, edge)
	edge=edge or .90
	local vertical = math.tan(math.rad(fov or Shot.Fov) * .5) * edge
	local width=math.max(1,(viewportHeight or 1000)*aspect)
	local left=math.tan(math.rad(fov or Shot.Fov)*.5)*aspect*math.max(.1,edge-2*(safeLeftInset or 0)/width)
	local right=math.tan(math.rad(fov or Shot.Fov)*.5)*aspect*math.max(.1,edge-2*(safeRightInset or 0)/width)
	local reserve=(crestPixelReserve or 0)+(safeTopInset or 0)
	local top=if reserve>0 then math.tan(math.rad(fov or Shot.Fov)*.5)*math.max(.1,edge-2*reserve/math.max(1,viewportHeight or 1))else vertical
	local bottom=math.tan(math.rad(fov or Shot.Fov)*.5)*math.max(.1,edge-2*(safeBottomInset or 0)/math.max(1,viewportHeight or 1))
	for x = -1, 1, 2 do for y = -1, 1, 2 do for z = -1, 1, 2 do
		local point = camera:PointToObjectSpace(center + Vector3.new(size.X*x,size.Y*y,size.Z*z)*.5)
		local depth = -point.Z
		if depth < .5 or point.X>depth*right or -point.X>depth*left or point.Y>depth*top or -point.Y>depth*bottom then return false end
	end end end
	return true
end

-- Height of the actual rest silhouette as a fraction of the full viewport.
-- Animation/crest padding is kept separate so it cannot masquerade as pet size.
function Shot.projectedHeight(camera,center,size,fov)
	local low,high=math.huge,-math.huge
	local tangent=math.tan(math.rad(fov or Shot.Fov)*.5)
	for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do
		local p=camera:PointToObjectSpace(center+size*Vector3.new(x,y,z)*.5)
		if p.Z>=-.5 then return math.huge end
		local y=p.Y/(-p.Z*tangent)
		low,high=math.min(low,y),math.max(high,y)
	end end end
	return(high-low)*.5
end

-- Capture the renderer's existing piece list once per accepted/reframed shot.
-- An aggregate box adds empty corners above the sprig and below the slippers.
function Shot.captureSilhouette(pet,bounds)
	local points={}
	local basis=CFrame.new(bounds.Position)*CFrame.Angles(0,pet.yaw or 0,0)
	for _,entry in ipairs(pet.pieces or {})do
		local part=entry.part
		if part and part.Parent and part.Transparency<.99 and entry.role~="ripple"and entry.role~="charm"and entry.faceRole~="spark"then
			local transform=basis:ToObjectSpace(part.CFrame)
			local size=part.Size
			for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do
				table.insert(points,transform:PointToWorldSpace(size*Vector3.new(x,y,z)*.5))
			end end end
		end
	end
	return if #points>0 then points else nil
end

function Shot.projectedPointsHeight(camera,points,rotation,fov)
	local transform=camera:ToObjectSpace(rotation or CFrame.identity)
	local low,high=math.huge,-math.huge
	local tangent=math.tan(math.rad(fov or Shot.Fov)*.5)
	for _,point in ipairs(points)do
		local p=transform:PointToWorldSpace(point)
		if p.Z>=-.5 then return math.huge end
		local y=p.Y/(-p.Z*tangent)
		low,high=math.min(low,y),math.max(high,y)
	end
	return(high-low)*.5
end

-- Factory focus uses a bounded sweep of the real piece geometry. Each piece
-- keeps its own swept box, so floating Dot headroom cannot invent near corners
-- across the full width/depth of the body. Called only on focus/geometry changes.
function Shot.captureFocusedSubject(pet)
 local key=tostring(pet.rigRevision or 0)..":"..tostring(IdleMotion.Version)..":"..tostring(pet.charmVisible~=false)..":"..tostring(pet.scale or pet.worldScale)..":"..#pet.pieces
	local cached=pet.focusEnvelopeCache and pet.focusEnvelopeCache[key]
	if cached then
		local body=CFrame.new(pet.origin)*CFrame.Angles(0,pet.yaw or 0,0)*CFrame.new(cached.center)
		return body,cached.size,cached.body,cached.envelope,true
	end
 local keys={"reducedEffects","idleMotionFrozen","origin","yaw","time","greeting","focusPose","gaitWeight","movementBob","affectionTilt","lastFrame","expression","petting","affection","gardenAction","actionPhase","cuddle"}
	local saved={};for _,key in ipairs(keys)do saved[key]=pet[key]end
	-- pet2's lean and look (PetCuddleUI) never shape the cached focus envelope.
	pet.cuddle=nil
	pet.reducedEffects=false
 pet.idleMotionFrozen=true
	pet.origin,pet.yaw,pet.time=Vector3.zero,0,0
	pet.greeting,pet.focusPose,pet.gaitWeight,pet.movementBob,pet.affectionTilt=2,true,0,0,0
	pet.expression,pet.petting,pet.affection,pet.gardenAction,pet.actionPhase="neutral",false,0,nil,0
	pet:update(0)
	local bodyFrame,bodySize=pet.bodyBoundsFrame,pet.bodyBoundsSize
	local bodyCenter=bodyFrame.Position
	local bodyPoints=Shot.captureSilhouette(pet,bodyFrame)
	local boxes={}
	local function include()
		for _,entry in ipairs(pet.pieces)do
			local part=entry.part
			if not part or not part.Parent or part.Transparency>=.99 or entry.role=="ripple"then continue end
			local box=boxes[entry]
			if not box then box={name=part.Name,min=Vector3.new(math.huge,math.huge,math.huge),max=Vector3.new(-math.huge,-math.huge,-math.huge)};boxes[entry]=box end
			for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do
				local point=part.CFrame:PointToWorldSpace(part.Size*Vector3.new(x,y,z)*.5)-bodyCenter
				box.min=Vector3.new(math.min(box.min.X,point.X),math.min(box.min.Y,point.Y),math.min(box.min.Z,point.Z))
				box.max=Vector3.new(math.max(box.max.X,point.X),math.max(box.max.Y,point.Y),math.max(box.max.Z,point.Z))
			end end end
		end
	end
	include()
	for _,expression in ipairs({"curious","affectionate"})do
		pet.expression=expression
		for _,greeting in ipairs({.6,2})do
			pet.greeting=greeting
			for _,swayTime in ipairs({-math.pi/4,math.pi/4})do
				pet.time=swayTime
				for _,tilt in ipairs({-.045,.045})do pet.affectionTilt=tilt;pet:update(0);include()end
			end
		end
	end
	local points,names={},{}
	local low,high=Vector3.new(math.huge,math.huge,math.huge),Vector3.new(-math.huge,-math.huge,-math.huge)
	local padding=Vector3.one*.012*(pet.scale or pet.worldScale or 1)
	for _,entry in ipairs(pet.pieces)do
		local box=boxes[entry];if not box then continue end
  local motionPadding=IdleMotion.padding(pet,entry)
  box.min-=padding+motionPadding;box.max+=padding+motionPadding
		low=Vector3.new(math.min(low.X,box.min.X),math.min(low.Y,box.min.Y),math.min(low.Z,box.min.Z))
		high=Vector3.new(math.max(high.X,box.max.X),math.max(high.Y,box.max.Y),math.max(high.Z,box.max.Z))
		for x=0,1 do for y=0,1 do for z=0,1 do
			table.insert(points,Vector3.new(if x==0 then box.min.X else box.max.X,if y==0 then box.min.Y else box.max.Y,if z==0 then box.min.Z else box.max.Z))
			table.insert(names,box.name)
		end end end
	end
	for _,key in ipairs(keys)do pet[key]=saved[key]end
	pet:update(0)
	local worldBody=CFrame.new(saved.origin)*CFrame.Angles(0,saved.yaw or 0,0)*CFrame.new(bodyCenter)
	-- Beta (63) row 1 (Spencer: "I think the petting screen should be more zoomed in on the pet?"): the motion envelope fills
	-- .72 of the safe height (was .58), so the pet itself reads big on a phone. Beta (64) row 1: only for a plan with
	-- no free frame; the petting screen's framed plan sizes the body by Shot.FrameFill inside the free rect instead.
	local envelope={points=points,names=names,center=(low+high)*.5,size=high-low,targetFraction=.72,sweepSamples=17,motionBoundsVersion=IdleMotion.Version}
	pet.focusEnvelopeCache=pet.focusEnvelopeCache or {}
	pet.focusEnvelopeCache[key]={center=bodyCenter,size=bodySize,body=bodyPoints,envelope=envelope}
	return worldBody,bodySize,bodyPoints,envelope,false
end

function Shot.sweptFits(camera,envelope,rotation,aspect,fov,crest,viewportHeight,topInset,bottomInset,leftInset,rightInset,edge)
	edge=edge or .90
	local height=math.max(1,viewportHeight or 1000);local width=math.max(1,height*aspect)
	local tangent=math.tan(math.rad(fov or Shot.Fov)*.5)
	local left=tangent*aspect*math.max(.1,edge-2*(leftInset or 0)/width)
	local right=tangent*aspect*math.max(.1,edge-2*(rightInset or 0)/width)
	local top=tangent*math.max(.1,edge-2*((crest or 0)+(topInset or 0))/height)
	local bottom=tangent*math.max(.1,edge-2*(bottomInset or 0)/height)
	local transform=camera:ToObjectSpace(rotation or CFrame.identity)
	local minimum,part,edge=math.huge,nil,nil
	for i,point in ipairs(envelope.points)do
		local p=transform:PointToWorldSpace(point);local depth=-p.Z
		local nearMargin,leftMargin,rightMargin,topMargin,bottomMargin=depth-.5,depth*left+p.X,depth*right-p.X,depth*top-p.Y,depth*bottom+p.Y
		local margin=math.min(nearMargin,leftMargin,rightMargin,topMargin,bottomMargin)
		if margin<minimum then
			minimum,part=margin,envelope.names[i]
			edge=if margin==nearMargin then "near"elseif margin==leftMargin then "left"elseif margin==rightMargin then "right"elseif margin==topMargin then "top"else "bottom"
		end
		if margin<0 then return false,part,edge,margin end
	end
	return true,part,edge,minimum
end

function Shot.maximumReach(size, aspect, crestPixelReserve, viewportHeight, safeTopInset, animationTopReserve)
	local horizontal=math.max(size.X,size.Z)+.5
	local reserve=(crestPixelReserve or 0)+(if (crestPixelReserve or 0)>0 then safeTopInset or 0 else 0)
	local topScale=if reserve>0 then math.max(.1,.90-reserve/math.max(1,viewportHeight or 1))else 1
	local pad=math.max(1.6,2*(animationTopReserve or 0))
	local start=math.max(4.6,(size.Y+pad)*.5/(math.tan(math.rad(Shot.Fov)*.5)*topScale),
		horizontal*.5/(math.tan(math.rad(Shot.Fov)*.5)*math.max(.1,aspect)))
	return start*1.12^8+2.8+size.Magnitude*.5+1
end
-- Code review (beta 65): maximumReach counts only the top inset, but a framed plan (Shot.plan with `frame`) sizes the
-- body by the free rect's whole height, so its lens can stand farther back. This is the framed search's own first
-- distance (Shot.plan's `start` with the free rect's safe fraction) a step out, plus the lens' lift and shift at that
-- distance, the staged spot's reach and the body: the foliage collected up front for the usual framed plan.
-- (RoomView.planGreeting still grows the set when a candidate stands farther out: Shot.blockReach.)
function Shot.framedReach(size,aspect,viewportHeight,frame,crestPixelReserve,animationTopReserve,animationSideReserve)
	if type(frame)~="table"then return 0 end
	local height=math.max(1,viewportHeight or 1000)
	local tangent=math.tan(math.rad(Shot.Fov)*.5)
	local safeFraction=math.max(.1,1-((frame.top or 0)+(frame.bottom or 0))/height)
	local horizontal=math.max(size.X,size.Z)+(animationSideReserve or .35)
	local start=math.max(2,(size.Y+(animationTopReserve or .8)+.08)/(tangent*safeFraction),horizontal/(tangent*math.max(.1,aspect)))
	local distance=start*1.25
	local lift=math.abs((crestPixelReserve or 0)+(frame.top or 0)-(frame.bottom or 0))/height*distance*tangent
	local shift=math.abs((frame.right or 0)-(frame.left or 0))/height*distance*tangent
	return distance+lift+shift+.18+Shot.StageReach+size.Magnitude+1
end
-- Pure (code review, beta 65): the reach (from the player's root) the visual blockers must cover for one candidate
-- lens: every point of a segment lies no farther from the root than its farther end, so the lens and the target (the
-- pet's body, `size` round it) bound every ray `clear` casts.
function Shot.blockReach(rootPosition,position,target,size)
	return math.max((position-rootPosition).Magnitude,(target-rootPosition).Magnitude+size.Magnitude)+.5
end

-- Finite segment against a conservatively padded oriented visual box. This
-- handles authored CanQuery=false signs/foliage without changing their physics.
function Shot.segmentBlocked(from, to, parts)
	local delta=to-from
	for _, part in ipairs(parts) do
		if not part.Parent then continue end
		local a=part.CFrame:PointToObjectSpace(from)
		local b=part.CFrame:VectorToObjectSpace(delta)
		local half=part.Size*.5+Vector3.new(.08,.08,.08)
		local enter,leave,hit=0,1,true
		for _,axis in ipairs({"X","Y","Z"}) do
			if math.abs(b[axis])<.00001 then
				if math.abs(a[axis])>half[axis] then hit=false;break end
			else
				local near,far=(-half[axis]-a[axis])/b[axis],(half[axis]-a[axis])/b[axis]
				if near>far then near,far=far,near end
				enter,leave=math.max(enter,near),math.min(leave,far)
				if enter>leave then hit=false;break end
			end
		end
		if hit then return true end
	end
	return false
end

-- Beta (64) row 1 (Spencer: "The petting screen moved the camera up? So the bear is lower? I kinda wanted the
-- opposite"). The petting view frames the pet in the FREE rect: below the top controls (the name pill), above the
-- bottom pill ("Rub Bear!"), right of the Customize / Stats / Snacks column and left of the Happy heart. Why the Bear
-- sat low with its feet cut: (1) the plan knew only the old top row (+24 px) and nothing at the bottom or the sides, so
-- it centred the pet too low and let it run into the Rub pill; (2) it aimed at the motion envelope's centre, which sits
-- above the body (greeting, ears, charm headroom), so the body itself landed lower still; (3) pet2's camera then moved
-- 15% closer along the same line (RoomView.cuddleShot), which scales the shot about the screen centre and pushed the
-- already-low feet off the bottom edge. A plan given `frame` (these insets) aims at the body's own centre, fits the
-- whole envelope inside the free rect, sizes the body up to FrameFill of the free height, and is final (no closer).
Shot.FreeGap=8 -- px kept clear between the pet and any control or screen edge
Shot.FrameFill=.86 -- the rest body's share of the free height (Studio check: the envelope fit no longer binds first)
-- viewport: Vector2 (camera.ViewportSize). root: {x,y,w,h}, the focus root's rect in viewport px. reserve: the
-- root-local px the controls take from each side ({top,bottom,left,right}, FocusRow.freeReserve). Returns the free
-- rect as insets from each viewport edge, in viewport px.
function Shot.freeInsets(viewport,root,reserve,gap)
	gap=gap or Shot.FreeGap;reserve=reserve or {}
	local left=math.max(0,root.x+(reserve.left or 0)+gap)
	local right=math.max(0,viewport.X-(root.x+root.w)+(reserve.right or 0)+gap)
	-- Beta (65) row 1 (Spencer: "The pet is a bit off center (too far to the right) on the petting screen"): the free rect
	-- was centred between the wide left column and the narrow heart, so the pet sat right of the screen's middle. The
	-- sides are now symmetric (the wider of the two), so the pet is centred on the screen.
	local side=math.max(left,right)
	return{top=math.max(0,root.y+(reserve.top or 0)+gap),bottom=math.max(0,viewport.Y-(root.y+root.h)+(reserve.bottom or 0)+gap),
		left=side,right=side}
end
-- Pure: the on-screen box (viewport px) of points given in `rotation`'s space, seen through `camera` (vertical fov).
function Shot.screenBox(camera,points,rotation,viewport,fov)
	local transform=camera:ToObjectSpace(rotation or CFrame.identity)
	local tangent=math.tan(math.rad(fov or Shot.Fov)*.5);local aspect=viewport.X/math.max(1,viewport.Y)
	local box={left=math.huge,right=-math.huge,top=math.huge,bottom=-math.huge}
	for _,point in ipairs(points)do
		local p=transform:PointToWorldSpace(point);local depth=-p.Z
		if depth<=.01 then return nil end
		local x=viewport.X*.5*(1+p.X/(depth*tangent*aspect));local y=viewport.Y*.5*(1-p.Y/(depth*tangent))
		box.left,box.right,box.top,box.bottom=math.min(box.left,x),math.max(box.right,x),math.min(box.top,y),math.max(box.bottom,y)
	end
	return box
end
-- The rest body's own centre (pet space, body-relative): its silhouette's box centre, or the bounds centre.
function Shot.bodyCentre(silhouette)
	if not silhouette or #silhouette==0 then return Vector3.zero end
	local low,high=Vector3.new(math.huge,math.huge,math.huge),Vector3.new(-math.huge,-math.huge,-math.huge)
	for _,p in ipairs(silhouette)do
		low=Vector3.new(math.min(low.X,p.X),math.min(low.Y,p.Y),math.min(low.Z,p.Z))
		high=Vector3.new(math.max(high.X,p.X),math.max(high.Y,p.Y),math.max(high.Z,p.Z))
	end
	return(low+high)*.5
end

function Shot.plan(args)
	if not args.floor or args.aspect <= 0 then return nil end
	local forward = Vector3.new(args.forward.X,0,args.forward.Z)
	if forward.Magnitude < .01 then forward = Vector3.new(0,0,-1) else forward = forward.Unit end
	local horizontalSize = math.max(args.size.X,args.size.Z) + (args.animationSideReserve or .35)
	local rise=args.animationTopReserve or .8
	-- Greetings rise above the rest hull. Reserving that same space below the
	-- feet used to make every pet unnecessarily distant.
	local padded = Vector3.new(horizontalSize,args.size.Y+rise+.08,horizontalSize)
	local envelopeCenter=Vector3.new(0,(rise-.08)*.5,0)
	local radius = Vector3.new(args.size.X,0,args.size.Z).Magnitude*.5 + .5
	local height=math.max(1,args.viewportHeight or 1000)
	local topInset,bottomInset=args.safeTopInset or 0,args.safeBottomInset or 0
	local leftInset,rightInset=args.safeLeftInset or 0,args.safeRightInset or 0
	-- Beta (64) row 1: a free frame (Shot.freeInsets) replaces the insets; its gap replaces the 5% edge margin.
	local frame=args.frame
	-- Beta (64) Studio check: fitting the whole greeting envelope inside the free rect left the Bear at ~40% of the
	-- screen (smaller than beta 63). Framed, the REST body fills FrameFill of the free rect, and the motion envelope
	-- only has to stay on screen (the screen's own safe insets), so a hop may pass over a pill for a moment.
	local screenTop,screenBottom,screenLeft,screenRight=topInset,bottomInset,leftInset,rightInset
	if frame then topInset,bottomInset,leftInset,rightInset=frame.top,frame.bottom,frame.left,frame.right end
	local edge=if frame then 1 else .90
	local bodyAim=if frame then Shot.bodyCentre(args.silhouette)else nil
	local reserve=(args.crestPixelReserve or 0)+topInset
	local safeFraction=math.max(.1,1-(topInset+bottomInset)/height)
	local tangent=math.tan(math.rad(Shot.Fov)*.5)
	local start=math.max(2,padded.Y/(tangent*safeFraction),horizontalSize/(tangent*args.aspect))
	local preferred=if type(args.preferredBearing)=="number"then math.floor(args.preferredBearing)%8 else 0
	local nearEdge=not inside(args.rootPosition,args.floor,radius+5.4)
	local towardCenter=Vector3.new(args.floor.cf.Position.X-args.rootPosition.X,0,args.floor.cf.Position.Z-args.rootPosition.Z)
	-- QA v2 R1.4: the first meet after the starter reveal skips the pet's current spot
	-- (often against a wall, behind the player) and plans a staged spot in front of the
	-- player, on the ground (raycast), facing the camera: the second pass below.
	for pass=if Shot.frontFirst or args.frontFirst then 2 else 1,2 do
	for index = 0, 7 do
		local bearing=(preferred+index)%8
		local angle = bearing * math.pi/4
		local direction = CFrame.Angles(0,angle,0):VectorToWorldSpace(forward)
		local yaw = math.atan2(-direction.X,-direction.Z)
		local rotation=CFrame.Angles(0,yaw,0)
		local offset = rotation:VectorToWorldSpace(args.centerOffset)
		local right=CFrame.lookAt(-direction,Vector3.zero).RightVector
		local focusEnvelope=args.focusEnvelope
		-- Beta (64) row 1: framed, the lens aims at the body's own centre (the envelope's headroom above it no
		-- longer drags the body low); the fit below still keeps the whole envelope inside the free rect.
		local envelopeOffset=if bodyAim then rotation:VectorToWorldSpace(bodyAim)elseif focusEnvelope then rotation:VectorToWorldSpace(focusEnvelope.center)else Vector3.new(0,(rise-.08)*.5,0)
		local function candidate(distance)
			local lift=(reserve-bottomInset)/height*distance*tangent
			local shift=(rightInset-leftInset)/(height*args.aspect)*distance*tangent*args.aspect
			local target=envelopeOffset+Vector3.new(0,lift,0)+right*shift
			return CFrame.lookAt(-direction*distance+Vector3.new(0,.18,0)+target,target),target
		end
		local function fits(distance)
			local camera=candidate(distance)
			if focusEnvelope and frame then
				if not Shot.sweptFits(camera,focusEnvelope,rotation,args.aspect,Shot.Fov,0,height,screenTop,screenBottom,screenLeft,screenRight,.98)then return false end
			elseif focusEnvelope then
				if not Shot.sweptFits(camera,focusEnvelope,rotation,args.aspect,Shot.Fov,args.crestPixelReserve,height,topInset,bottomInset,leftInset,rightInset,edge)then return false end
			elseif not Shot.fits(camera,envelopeCenter,padded,args.aspect,Shot.Fov,args.crestPixelReserve,height,topInset,bottomInset,leftInset,rightInset,edge)then return false end
			local occupancy=if args.silhouette then Shot.projectedPointsHeight(camera,args.silhouette,rotation)else Shot.projectedHeight(camera,Vector3.zero,args.size)
			return occupancy/safeFraction<=(if frame then Shot.FrameFill elseif focusEnvelope then focusEnvelope.targetFraction elseif args.silhouette then .64 else .60)
		end
		local distance,framed=start,false
		for _=1,8 do if fits(distance)then framed=true;break end;distance*=1.25 end
		if not framed then continue end
		local low,high=.5,distance
		for _=1,22 do local mid=(low+high)*.5;if fits(mid)then high=mid else low=mid end end
		distance=high
		local _,targetOffset=candidate(distance)
		-- The pet's activity destination has its own reach budget. Lens distance
		-- only frames the subject; a large rig or Dot cannot push it out of care.
		local origin = if pass==1 then args.actualOrigin else args.rootPosition + direction*4.8 + right*2.4
		if typeof(origin)~="Vector3"then continue end
		if pass==2 and bearing==args.preferredBearing and typeof(args.preferredOrigin)=="Vector3"
			and(args.preferredOrigin-args.rootPosition).Magnitude<=Shot.StageReach then origin=args.preferredOrigin end
		if not inside(origin,args.floor,radius)then continue end
		if nearEdge and(origin-args.rootPosition):Dot(towardCenter)<-.001 then continue end
		local ground = args.ground(origin)
		if not ground then continue end
		origin = Vector3.new(origin.X,ground,origin.Z)
		if(origin-args.rootPosition).Magnitude>Shot.StageReach then continue end
		local localOrigin=args.floor.cf:PointToObjectSpace(origin)
		local floorTop=args.floor.cf:PointToWorldSpace(Vector3.new(localOrigin.X,args.floor.size.Y*.5,localOrigin.Z)).Y
		if math.abs(ground-floorTop) > .65 then continue end
		local target=origin+offset+targetOffset
		local position=target-direction*distance+Vector3.new(0,.18,0)
		local camera=CFrame.lookAt(position,target)
		if inside(position,args.floor,.6) and (not args.clear or args.clear(position,target,origin)) then
			local bodyFraction=if args.silhouette then Shot.projectedPointsHeight(camera,args.silhouette,CFrame.new(origin)*rotation*CFrame.new(args.centerOffset))/safeFraction else nil
			local limitingPart,limitingEdge
			if focusEnvelope then local _,part,side=Shot.sweptFits(camera,focusEnvelope,CFrame.new(origin)*rotation*CFrame.new(args.centerOffset),args.aspect,Shot.Fov,args.crestPixelReserve,height,topInset,bottomInset,leftInset,rightInset,edge);limitingPart,limitingEdge=part,side end
			-- framed: this camera is final (RoomView.cuddleShot leaves it where it is).
			-- Studio check (beta 64): the body's world centre, so pet2 can move in along that ray (RoomView.cuddleShot)
			local bodyWorld=if frame then(CFrame.new(origin)*rotation*CFrame.new(args.centerOffset)):PointToWorldSpace(bodyAim or Vector3.zero)else nil
			return {origin=origin,camera=camera,target=target,yaw=yaw,bodyWorld=bodyWorld,framingSize=if focusEnvelope then focusEnvelope.size else padded,fov=Shot.Fov,bearing=bearing,
				bodyFraction=bodyFraction,fitLimited=bodyFraction~=nil and bodyFraction<.545,limitingPart=limitingPart,limitingEdge=limitingEdge,
				framed=frame~=nil,free=frame}
		end
	end
	end
	return nil
end

-- Code review (beta 65): the framed plan first; when no framed lens fits (the free rect is narrower, so its fit can
-- stand the camera back past the floor or into the foliage `clear` refuses) the plan without `frame` (the beta 63
-- path), so focus and a reframe never fail where the old plan stood. plain: the args the old path changes (its own
-- top inset). Pure apart from args' callbacks.
function Shot.planFramed(args,plain)
	local plan=Shot.plan(args)
	if plan or args.frame==nil then return plan end
	local again=table.clone(args)
	again.frame=nil
	for key,value in pairs(plain or {})do again[key]=value end
	return Shot.plan(again)
end

function Shot.capture(camera, root)
	return {camera=camera,root=root,character=root and root.Parent,position=root and root.Position,
		transform=camera.CFrame,focus=camera.Focus,fov=camera.FieldOfView}
end

function Shot.restore(saved, camera, root)
	if not saved or saved.camera ~= camera or saved.root ~= root or not root or not root.Parent
		or saved.character ~= root.Parent then return false end
	local delta=root.Position-saved.position
	camera.CFrame=saved.transform+delta
	camera.Focus=saved.focus+delta
	camera.FieldOfView=saved.fov
	return true
end
return Shot
