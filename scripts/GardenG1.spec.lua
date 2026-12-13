-- Garden slice G1 (artifacts/qa-2026-12-09/SLICE-G1-PLAN.md and its "Revised after the architect review" table): the
-- client halves, fake deps only.
--   L1 defaults (SLICE-H-PLAN): Alive mine / come / petcam on when missing (false off); PetScale.Default 1 (0.72 unchanged)
--   PetScale on the client: value() from the workspace attribute, clamped, 1 outside the ceiling
--   the heart (PetMineMarker): 26 px alone growing to 34 px over 0.25 s with another pet within 15 studs (flat), back
--     again; Reduced Motion jumps; hidden with the switch off, while a need bubble shows, while held / focus / dash / deck
--   the whistle (PetCome): the local gate (switch, ComeReady, the roam, held, the 1.5 s gap: extra taps a no-op, no
--     sound), the two notes, ears up, one GardenIntent {kind = "call"}; the key shows only when ready; the landing on
--     comeRun -> comeSit only; the edge key only while the pet is off screen
--   the pet camera (PetCamera): 35 % of (pet - player) on the camera's right / up, capped at 3, 0.4 lower, zero past 20
--     studs; the spring settles near the target in about 0.35 s; nothing with the switch off, under Reduced Motion or
--     in first person; CameraClamp.shifted moves the camera and its focus together
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.GardenG1)(PlayerScripts.Client).
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Alive=require(Shared.Alive)
	local PetScale=require(Shared.PetScale)
	local Marker=require(client.PetMineMarker)
	local Come=require(client.PetCome)
	local Cam=require(client.PetCamera)
	local Clamp=require(client.CameraClamp)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b,e)return math.abs(a-b)<(e or 1e-6)end
	local function vnear(a,b,e)return(a-b).Magnitude<(e or 1e-6)end

	local ok,problem=pcall(function()
		test("L1: the three switches are on when missing, off when set false; the pet scale's Default is today's size",function()
			for _,f in ipairs({"mine","come","petcam"})do
				assert(Alive.Defaults[f]==true and Alive.resolve(f,nil,nil,true)==true and Alive.resolve(f,false,nil,true)==false,f)
			end
			assert(PetScale.Default==1 and near(PetScale.Base,.72))
		end)
		test("PetScale.value: the published attribute, clamped; 1 before it is published; 1 outside the ceiling",function()
			local before=workspace:GetAttribute("PetScale")
			assert(PetScale.inject({flags={PetScale=true},place=107705084891479,studio=false,config=1.18}))
			assert(near(PetScale.value(),1.18)and near(PetScale.world(),.72*1.18))
			assert(PetScale.inject({flags={PetScale=true},place=1,studio=false,config=1.18}))
			assert(PetScale.value()==1,"outside the ceiling")
			assert(PetScale.inject({flags={PetScale=true},place=107705084891479,studio=false,config=nil,override=7}))
			assert(PetScale.value()==1.6,"clamped")
			PetScale.inject(nil)
			workspace:SetAttribute("PetScale",nil)
			if PetScale.ceiling()then
				assert(PetScale.value()==1,"not published yet")
				workspace:SetAttribute("PetScale",1.3);assert(near(PetScale.value(),1.3))
				workspace:SetAttribute("PetScale","x");assert(PetScale.value()==1)
			end
			workspace:SetAttribute("PetScale",before)
		end)

		-- ── The heart ─────────────────────────────────────────────────────────────────────────────────────────────
		test("heart: 26 px alone, 34 px with a pet within 15 studs, over 0.25 s and back; Reduced Motion jumps",function()
			assert(Marker.Small==26 and Marker.Big==34 and Marker.Grow==.25 and Marker.Near==15)
			local me=Vector3.new(0,4,0)
			assert(not Marker.crowded(me,{}))
			assert(Marker.crowded(me,{Vector3.new(14.9,9,0)}),"flat distance")
			assert(not Marker.crowded(me,{Vector3.new(15.1,4,0)})and not Marker.crowded(nil,{me}))
			local px=Marker.Small
			px=Marker.size(px,true,.125,false);assert(near(px,30),"half way at 0.125 s")
			px=Marker.size(px,true,.125,false);assert(near(px,34))
			px=Marker.size(px,true,.5,false);assert(near(px,34),"never past Big")
			px=Marker.size(px,false,.25,false);assert(near(px,26),"back in 0.25 s")
			assert(Marker.size(26,true,0,true)==34 and Marker.size(34,false,0,true)==26,"Reduced Motion")
		end)
		test("heart: shown only with the switch on, my pet drawn, no need bubble and nothing holding the pet",function()
			assert(Marker.visible({on=true,pet=true}))
			assert(not Marker.visible({on=false,pet=true}),"switch off")
			assert(not Marker.visible({on=true,pet=false}),"no pet")
			assert(not Marker.visible({on=true,pet=true,bubble=true}),"the need bubble wins")
			assert(not Marker.visible({on=true,pet=true,blocked=true}),"held, focus, dash or deck")
			assert(not Marker.visible(nil))
			-- the stepped marker, no instances: fades in, grows when crowded, fades out when blocked
			local state={on=true,blocked=false,bubble=false,others={}}
			local pet={origin=Vector3.new(0,4,0),model={}}
			local m=Marker.new({build=false,on=function()return state.on end,pet=function()return pet end,
				others=function()return state.others end,bubble=function()return state.bubble end,blocked=function()return state.blocked end})
			assert(m:step(.1)==true and m.alpha<1 and near(m.px,26))
			state.others={Vector3.new(5,4,5)};m:step(.25);assert(near(m.px,34),"grown")
			state.bubble=true;assert(m:step(.1)==false,"bubble")
			state.bubble=false;state.blocked=true;assert(m:step(.1)==false,"blocked")
			state.blocked=false;state.on=false;assert(m:step(.1)==false,"switch off")
			for _=1,10 do m:step(.1)end;assert(m.alpha==1,"faded out")
		end)

		test("switch off: the heart and the whistle read nothing and build nothing each frame",function()
			local reads=0
			local function count()reads+=1;return nil end
			local m=Marker.new({on=function()return false end,pet=function()reads+=1;return{origin=Vector3.zero,model={}}end,
				others=function()reads+=1;return{}end,bubble=function()reads+=1;return false end,blocked=count})
			for _=1,5 do assert(m:step(.1)==false)end
			assert(reads==0 and m.anchor==nil and m.gui==nil,"no scans, no anchor part")
			local progress=Instance.new("Folder");progress:SetAttribute("ComeReady",true)
			local c=Come.new({on=function()return false end,progress=progress,controls=Instance.new("Frame"),gui=Instance.new("ScreenGui"),
				pet=count,roam=count,actor=count})
			for _=1,5 do assert(c:step(.1,nil)==false)end
			assert(reads==0 and c.key==nil and c.edgeKey==nil,"no reads, no keys")
			assert(not c:active(),"not active: a fresh save keeps today's in-place sit")
			local ready=Come.new({build=false,on=function()return true end,progress=progress})
			assert(ready:active())
			progress:SetAttribute("ComeReady",nil);assert(not ready:active(),"on but no first petting: not active")
		end)

		-- ── The whistle ───────────────────────────────────────────────────────────────────────────────────────────
		test("whistle gate: switch, ready (first petting), the roam, held, the 1.5 s gap",function()
			local function gate(o)
				local f={on=true,ready=true,roam=true,now=10}
				for k,v in pairs(o or {})do f[k]=v end
				return Come.gate(f)
			end
			assert(gate())
			assert(select(2,gate({on=false}))=="Off"and select(2,gate({ready=false}))=="NotReady")
			assert(select(2,gate({roam=false}))=="Busy"and select(2,gate({held=true}))=="Held")
			assert(select(2,gate({last=8.6}))=="Throttled"and gate({last=8.5}))
			assert(Come.Gap==1.5)
			assert(Come.showKey({on=true,ready=true,roam=true,pet=true}))
			assert(not Come.showKey({on=true,ready=false,roam=true,pet=true}),"not before the first petting")
			assert(not Come.showKey({on=false,ready=true,roam=true,pet=true})and not Come.showKey({on=true,ready=true,roam=false,pet=true}))
		end)
		test("a call: two rising notes, ears up, one GardenIntent; taps inside the gap do nothing",function()
			local t,played,fired,greeted=0,{},{},0
			local progress=Instance.new("Folder");progress:SetAttribute("ComeReady",true)
			local pet={origin=Vector3.new(0,4,0),greet=function()greeted+=1 end}
			local c=Come.new({build=false,on=function()return true end,progress=progress,clock=function()return t end,
				roam=function()return true end,pet=function()return pet end,cue=function()return"chirp"end,
				audio={play=function(_,cue,pitch,volume)table.insert(played,{cue,pitch,volume});return true end},
				remote={FireServer=function(_,packet)table.insert(fired,packet)end}})
			assert(c:call("key")==true)
			assert(#fired==1 and fired[1].kind=="call","one ask")
			assert(#played==1 and played[1][1]=="count_blip"and played[1][2]==1 and played[1][3]==.3,"count_blip at 1.0 now (the second is delayed)")
			assert(Come.Notes[2].pitch>Come.Notes[1].pitch and Come.Notes[2].at>0,"rising")
			assert(greeted==1,"ears up")
			t=1;assert(c:call("key")==false and #fired==1 and #played==1,"inside the gap: nothing, no sound")
			t=1.5;assert(c:call("edge")==true and #fired==2)
			pet.careState="Carried";t=4;assert(c:call("key")==false,"held")
			pet.careState=nil;progress:SetAttribute("ComeReady",nil);assert(c:call("key")==false,"not ready")
		end)
		test("landing: only comeRun -> comeSit on my own actor; the edge key only off screen",function()
			assert(Come.arrived("comeRun","comeSit"))
			assert(not Come.arrived("comeWalk","comeSit"),"the still walk-over sits quietly")
			assert(not Come.arrived("comeSit","comeSit")and not Come.arrived(nil,"comeSit")and not Come.arrived("comeRun","follow"))
			local actor={action="follow"}
			local progress=Instance.new("Folder")
			local c=Come.new({build=false,on=function()return true end,progress=progress,pet=function()return{origin=Vector3.new(0,4,0)}end,
				actor=function()return actor end,roam=function()return true end})
			c:step(.1);actor={action="comeRun"};c:step(.1);assert(c.landed==nil)
			actor={action="comeSit"};c:step(.1);assert(c.landed==1,"landed once")
			c:step(.1);assert(c.landed==1)
			local view=Vector2.new(800,600)
			assert(Come.edge(view,Vector3.new(400,300,10))==nil,"on screen")
			local e=Come.edge(view,Vector3.new(1200,300,10));assert(e and e.x<800 and near(e.y,300),"pinned to the right edge")
			assert(Come.edge(view,Vector3.new(400,300,-5))~=nil,"behind")
		end)

		test("the call's sounds: count_blip 1.0 then 1.335 (the chirp at 1.19 / 1.59 where it does not play); the answer; the land",function()
			assert(Come.Notes[1].cue=="count_blip"and Come.Notes[1].pitch==1 and Come.Notes[2].pitch==1.335 and near(Come.Notes[2].at,.13))
			assert(Come.Notes[1].fallback==1.19 and Come.Notes[2].fallback==1.59 and Come.NoteVolume==.3)
			local played={}
			local loaded={count_blip=false,pet=true,land=true,chirp=true}
			local progress=Instance.new("Folder");progress:SetAttribute("ComeReady",true)
			local actor={action="follow"}
			local c=Come.new({build=false,on=function()return true end,progress=progress,clock=function()return 0 end,roam=function()return true end,
				pet=function()return{origin=Vector3.zero}end,cue=function()return"chirp"end,actor=function()return actor end,remote={FireServer=function()end},
				audio={play=function(_,cue,pitch,volume)if loaded[cue]then table.insert(played,{cue,pitch,volume})end;return loaded[cue]end}})
			assert(c:call("key")and #played==1 and played[1][1]=="chirp"and played[1][2]==1.19,"count_blip not loaded: the chirp")
			played={}
			actor={action="comeRun"};c:step(.1)
			assert(#played==1 and played[1][1]=="pet"and played[1][2]==1.12 and played[1][3]==.26,"the pet answers")
			c:step(.1);assert(#played==1,"once")
			actor={action="comeSit"};c:step(.1)
			assert(#played==2 and played[2][1]=="land"and played[2][2]==1.3 and played[2][3]==.22 and c.landed==1,"the land with the puff")
		end)
		test("the whistle's gap: 0.55 then back over the last 0.2 s with 1.08 to 1; the edge key's scale-in",function()
			local tr,sc,cooling=Come.cooldown(1.5);assert(tr==.55 and sc==1 and cooling)
			tr,sc=Come.cooldown(.21);assert(tr==.55 and sc==1)
			tr,sc=Come.cooldown(.2);assert(near(tr,.55)and near(sc,1.08))
			tr,sc=Come.cooldown(.1);assert(near(tr,.275)and near(sc,1.04))
			tr,sc,cooling=Come.cooldown(0);assert(tr==0 and sc==1 and not cooling)
			assert(near(Come.appear(0),1.12)and Come.appear(.25)==1 and Come.appear(.1)<1.12 and Come.appear(.1)>1)
		end)
		test("the heart's look: scale-in 0.6 to 1 (Back, Out) over 0.2 s, a pop to 1.25x, a 0.08-stud bob over 2.4 s",function()
			assert(near(Marker.scale(0,nil,false),.6)and Marker.scale(.2,nil,false)==1 and Marker.scale(nil,nil,false)==1)
			local over=false;for i=1,19 do if Marker.scale(i/100,nil,false)>1 then over=true end end;assert(over,"Back overshoots")
			assert(near(Marker.scale(nil,.12,false),1.25)and near(Marker.scale(nil,.22,false),1.125)and Marker.scale(nil,.4,false)==1)
			assert(Marker.scale(0,0,true)==1,"Reduced Motion: no scale-in, no pop")
			assert(near(Marker.bob(.6,false),.08)and near(Marker.bob(1.8,false),-.08)and near(Marker.bob(2.4,false),0)and Marker.bob(.6,true)==0)
			assert(Marker.Rim.grow==4 and near(Marker.Rim.see,.15)and near(Marker.Rim.color.R,0x24/255)and near(Marker.Rim.color.G,0x30/255)and near(Marker.Rim.color.B,0x4F/255))
		end)

		test("the heart sits on the body's top (no hat): 0.45 studs + 10% of the body's height; grey bond colours get the pink",function()
			assert(Marker.Lift==.45 and Marker.LiftScale==.1)
			local origin=Vector3.new(0,4,0)
			-- the body (no hat) 1.2 tall, its top 1.5 over the origin; a hat would only be in the model's box
			local visual={bodyBoundsFrame=CFrame.new(Vector3.new(0,4.9,0)),bodyBoundsSize=Vector3.new(1,1.2,1)}
			local top,height=Marker.body(visual,origin)
			assert(near(top,1.5)and near(height,1.2))
			assert(near(Marker.height(top,height),1.5+.45+.12),"0.45 + 10% of the body")
			assert(Marker.body({},origin)==nil and Marker.body(visual,nil)==nil,"no bounds yet: the model's box")
			local pink=Marker.Floor.color
			local function same(a,b)return near(a.R,b.R)and near(a.G,b.G)and near(a.B,b.B)end
			assert(same(Marker.tint(Color3.new(.9,.9,.88)),pink),"the white Bear's grey: pink")
			assert(same(Marker.tint(Color3.new(.5,.1,.1)),pink),"dark: pink")
			local strong=Color3.new(.2,.6,1);assert(Marker.tint(strong)==strong,"a strong colour stays")
			assert(same(Marker.tint(nil),pink))
			local s,v=Marker.hsv(Color3.new(1,.5,.5));assert(near(s,.5)and near(v,1))
		end)
		test("the heart's billboard: the rim is built behind the heart, 4 px larger, #24304F at 0.15 once shown",function()
			local pet={origin=Vector3.new(0,4,0),model={}}
			local m=Marker.new({on=function()return true end,pet=function()return pet end,others=function()return{}end,
				bubble=function()return false end,blocked=function()return false end,reduced=function()return true end,image="rbxassetid://78220417355081",
				color=function()return Color3.new(.2,.6,1)end,world=Instance.new("Folder")})
			m:step(.1)
			assert(m.rim and m.heart and m.rim.Parent==m.holder and m.heart.Parent==m.holder and m.holder.Parent==m.gui,"rim and heart in the holder")
			assert(m.rim.ZIndex<m.heart.ZIndex and m.rim.Image==m.heart.Image and m.rim.Image~="","the same sprite, behind")
			assert(near(m.rim.ImageTransparency,.15)and m.heart.ImageTransparency==0,"shown: the rim at 0.15")
			assert(m.gui.Enabled==true and m.gui.AlwaysOnTop==true and m.gui.LightInfluence==0)
			m:destroy()
		end)

		-- ── The pet camera ────────────────────────────────────────────────────────────────────────────────────────
		test("camera target: 35 % on right / up, capped at 3, 0.4 lower; zero past 20 studs",function()
			assert(Cam.Share==.35 and Cam.Cap==3 and Cam.Drop==.4 and Cam.Range==20)
			local cf=CFrame.new(Vector3.new(0,10,20),Vector3.new(0,5,0)) -- looking down -Z
			local player=Vector3.new(0,4,0)
			local t=Cam.target(player+Vector3.new(4,0,0),player,cf)
			assert(near(t:Dot(cf.RightVector),1.4,1e-4),"35 % of 4 to the right")
			assert(vnear(t,cf.RightVector*1.4-Vector3.new(0,.4,0),1e-4),"right only, 0.4 lower")
			local up=Cam.target(player+cf.UpVector*4,player,cf)
			assert(vnear(up,cf.UpVector*1.4-Vector3.new(0,.4,0),1e-4),"35 % of 4 up")
			local far=Cam.target(player+Vector3.new(15,0,0),player,cf)
			assert(near((far+Vector3.new(0,.4,0)).Magnitude,3,1e-4),"capped at 3")
			local fading=Cam.target(player+Vector3.new(19,0,0),player,cf)
			assert(near(fading:Dot(cf.RightVector),19*.35*.25,1e-4),"faded from 16 to 20: a quarter at 19")
			assert(near(fading.Y,-.1,1e-4),"the drop fades too")
			assert(Cam.target(player+Vector3.new(19.99,0,0),player,cf).Magnitude<.03,"next to nothing at 20: no pop")
			assert(Cam.target(player+Vector3.new(20.5,0,0),player,cf)==Vector3.zero,"past 20: nothing")
			local depth=Cam.target(player+cf.LookVector*6,player,cf)
			assert(near(depth:Dot(cf.LookVector),-.4*Vector3.new(0,1,0):Dot(cf.LookVector),1e-4),"the look axis is never moved (only the drop)")
			assert(Cam.target(nil,player,cf)==Vector3.zero)
		end)
		test("camera spring: settles near the target in about 0.35 s; no overshoot",function()
			local x,v=Vector3.zero,Vector3.zero
			local target=Vector3.new(1,0,0)
			local peak=0
			for _=1,21 do x,v=Cam.spring(x,v,target,1/60);peak=math.max(peak,x.X)end
			assert(x.X>.85 and x.X<1,"about 0.35 s: most of the way ("..x.X..")")
			for _=1,120 do x,v=Cam.spring(x,v,target,1/60);peak=math.max(peak,x.X)end
			assert(near(x.X,1,1e-3)and peak<=1+1e-6,"critically damped")
		end)
		test("camera offset: nothing switch off, Reduced Motion or first person; eases back to nothing",function()
			local s={on=true,reduced=false,t=0}
			local player=Vector3.new(0,4,0)
			local c=Cam.new({on=function()return s.on end,reduced=function()return s.reduced end,clock=function()return s.t end,
				pet=function()return player+Vector3.new(6,0,0)end,player=function()return player end})
			local cf=CFrame.new(Vector3.new(0,10,20),Vector3.new(0,5,0))
			local focus=Vector3.new(0,5,0)
			local o
			for _=1,60 do s.t+=1/60;o=c:offset(1/60,cf,focus)end
			assert(o and near(o:Dot(cf.RightVector),2.1,.05),"6 studs right: 2.1")
			s.on=false;s.t+=1/60;assert(c:offset(1/60,cf,focus)==nil,"switch off")
			s.on,s.reduced=true,true;s.t+=1/60;assert(c:offset(1/60,cf,focus)==nil,"Reduced Motion")
			s.reduced=false;s.t+=1/60
			assert(c:offset(1/60,CFrame.new(Vector3.new(0,5.5,.5),Vector3.new(0,5,0)),focus)==nil,"first person")
			local cam=Cam.new({on=function()return true end,clock=function()return s.t end,pet=function()return player+Vector3.new(40,0,0)end,player=function()return player end})
			for _=1,120 do s.t+=1/60;o=cam:offset(1/60,cf,focus)end
			assert(o==nil or near((o+Vector3.new(0,.4,0)).Magnitude,0,1e-3),"past 20: only the drop or nothing")
		end)
		test("start zoom: 11 studs once, the beta and live places (L1) and Studio, inside the player's own limits, which come back",function()
			assert(Cam.StartZoom==11 and Cam.BetaPlace==107705084891479)
			assert(Cam.zoomPlace({place=107705084891479,studio=false})and Cam.zoomPlace({place=1,studio=true}))
			assert(Cam.zoomPlace({place=96451847774961,studio=false}),"live too (L1, Places.on)")
			assert(not Cam.zoomPlace({place=1,studio=false}),"never another place")
			assert(Cam.zoomWithin(11,.5,400)==11 and Cam.zoomWithin(11,12,400)==12 and Cam.zoomWithin(11,.5,8)==8)
			local player={CameraMinZoomDistance=.5,CameraMaxZoomDistance=28}
			local seen
			assert(Cam.startZoom(player,function()seen={player.CameraMinZoomDistance,player.CameraMaxZoomDistance}end))
			assert(seen[1]==11 and seen[2]==11,"pinned for a frame")
			assert(player.CameraMinZoomDistance==.5 and player.CameraMaxZoomDistance==28,"the limits back")
		end)
		test("CameraClamp.shifted moves the camera and its focus together (the clamp's cast then runs from the moved focus)",function()
			local cf=CFrame.new(Vector3.new(0,10,20),Vector3.new(0,5,0))
			local focus=Vector3.new(0,5,0)
			local shift=Vector3.new(1,-.4,0)
			local moved,mfocus,did=Clamp.shifted(cf,focus,shift)
			assert(did and vnear(moved.Position,cf.Position+shift)and vnear(mfocus,focus+shift))
			assert(vnear(moved.LookVector,cf.LookVector),"never turned")
			local same,sfocus,none=Clamp.shifted(cf,focus,nil);assert(not none and same==cf and sfocus==focus)
			assert(not select(3,Clamp.shifted(cf,focus,Vector3.zero)))
		end)
	end)
	PetScale.inject(nil)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
