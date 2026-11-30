-- Garden Dash sheets (beta 12 QA U3 and U6): the mode picker and results layouts on every screen, the results model
-- (place, time, best, Stars, the field), the podium hops and the stage camera. Pure parts only. Beta 60 row 3: the
-- results, picker and line-up pose loops (DashPose samplers).
-- Usage (Client): require(ZZSpecs.DashSheets)(StarterPlayerScripts.Client)
-- Offline: scripts/run_dash_server_specs.py
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local UICopy=require(Shared.UICopy)
	local Layout=require(client.DashSheetLayout)
	local Results=require(client.DashResults)
	local Pose=require(client.DashPose)
	local Stage=require(client.DashStage)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function inside(b,w,h)return b.x>=0 and b.y>=0 and b.x+b.w<=w and b.y+b.h<=h end
	local function apart(a,b)return a.x+a.w<=b.x or b.x+b.w<=a.x or a.y+a.h<=b.y or b.y+b.h<=a.y end
	-- Spencer's phone, a 667 phone, the smallest phone, the Roblox bar's leftovers, a tablet and desktops.
	local SCREENS={{874,402},{667,375},{568,320},{667,317},{579,317},{844,332},{600,360},{1024,768},{1280,720},{1920,1080}}
	local function onScreen(g,W,H)
		local c=g.card
		return c.x>=0 and c.y>=0 and c.x+g.w*g.scale<=W+1 and c.y+g.h*g.scale<=H+1
	end

	test("the mode picker: on screen, every piece inside the card and apart, tiles big enough to tap",function()
		for _,s in ipairs(SCREENS)do
			local W,H=s[1],s[2]
			local g=Layout.gate(W,H)
			assert(onScreen(g,W,H),"on screen at "..W.."x"..H)
			local pieces={stage=g.stage,title=g.title,close=g.close,stats=g.stats,foot=g.foot,tile1=g.tiles[1],tile2=g.tiles[2],tile3=g.tiles[3],line=g.line}
			local names={}
			for name,b in pairs(pieces)do assert(inside(b,g.w,g.h),name.." at "..W.."x"..H);table.insert(names,name)end
			for i=1,#names do for j=i+1,#names do
				assert(apart(pieces[names[i]],pieces[names[j]]),names[i].." and "..names[j].." at "..W.."x"..H)
			end end
			for _,tile in ipairs(g.tiles)do assert(tile.h>=44 and tile.w>=88,"tile at "..W)end
			assert(inside(g.pedestal,g.stage.w,g.stage.h)and inside(g.name,g.stage.w,g.stage.h)and g.name.y>=g.pedestal.y+g.pedestal.h+6,"name under the pedestal")
			if H<=430 and not g.small then assert(g.w==620 and g.h==276 and g.scale==1 and g.stage.w==196 and g.tiles[1].w==122,"the phone sheet as drawn at "..W)end
			if g.small then assert(g.h==236 and g.line==nil and g.band==nil)end
			if H>430 then assert(g.scale>1 and g.scale<=Layout.Big)end
		end
		assert(not Layout.gate(568,320).tileSub and Layout.gate(667,375).tileSub,"the line under each tile goes below 600")
	end)
	test("the results card: on screen, rows stacked, Race again twice Done, the field only with room",function()
		for _,s in ipairs(SCREENS)do
			local W,H=s[1],s[2]
			for _,opts in ipairs({{earned=true,field=true,strip=true},{earned=true,field=true},{earned=false,field=true},{earned=true},{}})do
				local g=Layout.results(W,H,opts)
				assert(onScreen(g,W,H),"on screen at "..W.."x"..H)
				local rows={g.headline,g.time,g.earned,g.field}
				local last=nil
				for _,b in pairs(rows)do assert(inside(b,g.w,g.h))end
				for _,b in ipairs({g.headline,g.time})do if last then assert(b.y>=last.y+last.h)end;last=b end
				if g.earned then assert(g.earned.y>=g.time.y+g.time.h)end
				if g.field then assert(g.field.y>=(g.earned or g.time).y+40)end
				assert(inside(g.stage,g.w,g.h)and inside(g.again,g.w,g.h)and inside(g.done,g.w,g.h)and apart(g.again,g.done))
				assert(g.again.y>=g.stage.y+g.stage.h and g.again.h>=44 and math.abs(g.again.w-2*g.done.w)<=g.done.w*.1,"two to one at "..W)
				if g.strip then assert(g.strip.y>=g.stage.y+g.stage.h and g.again.y>=g.strip.y+g.strip.h and g.strip.h==48)end
				assert((g.field~=nil)==(opts.field==true and not(W<640 or H<390)),"the field row at "..W.."x"..H)
			end
		end
		local g=Layout.results(874,402,{earned=true,field=true,strip=true})
		assert(g.h==312 and g.again.w==388 and g.done.w==196 and g.stage.h==172,"Spencer's phone, as drawn")
		assert(Layout.results(874,402,{earned=true,field=true}).h==256)
		assert(Layout.results(667,375,{earned=true,field=true,strip=true}).h==272,"H under 390: the field goes")
	end)
	test("the results model: place and medal, time and best, new best, and every Stars case",function()
		local packet={place=2,us=41230000,mode="fun",seat=1,seats={{seat=3,place=1,us=40000000},{seat=1,place=2,us=41230000}}}
		local m=Results.model(packet,nil,nil,{prizes=true})
		assert(m.headline=="You finished 2nd!"and m.time=="41.2"and m.medal.ordinal=="2nd"and m.medal.color=="#DCE5FF"and m.celebrate)
		assert(m.earned.state=="saving"and m.earned.text==UICopy.get("dash.result.saving"),"nothing shown before the save")
		local mine={best=41230000,paid=2,limit=5,last={op="b",stars=3}}
		m=Results.model(packet,mine,"a",{prizes=true,bestBefore=42000000})
		assert(m.earned.state=="paid"and m.earned.stars==3 and m.earned.done==2 and m.earned.total==5 and m.newBest and m.best=="41.2")
		m=Results.model(packet,mine,"b",{prizes=true,bestBefore=41230000})
		assert(m.earned.state=="saving"and not m.newBest,"an old receipt is not this race's; an equal best is not new")
		m=Results.model(packet,{paid=5,limit=5,last={op="b",stars=2}},"b",{prizes=true})
		assert(m.earned.state=="usedUp"and m.earned.text==UICopy.get("dash.result.tomorrow")and m.earned.done==5,"used up: no +0")
		m=Results.model(packet,{paid=2,limit=5,last={op="c",stars=0}},"b",{prizes=true})
		assert(m.earned.state=="none")
		assert(Results.model(packet,mine,"a",{prizes=false}).earned==nil,"prizes off: the row is left out")
		m=Results.model({place=6,us=50000000,seat=1,seats={{seat=1,place=6}}},nil,nil,{})
		assert(not m.celebrate and m.medal.color==Results.Cream and m.field==nil,"a race of one has no field; never a sad screen")
	end)
	test("the field: the top three and you; yours marked; names by seat; a Time Trial has none",function()
		local seats={}
		for place=1,8 do seats[place]={seat=9-place,place=place,us=40000000+place*100000}end
		local names={}
		for seat=1,8 do names[seat]="Pet"..seat end
		for _,mySeat in ipairs({8,6,3})do
			local myPlace=9-mySeat
			local m=Results.model({place=myPlace,us=1,seat=mySeat,seats=seats},nil,nil,{names=names})
			assert(#m.field==4,mySeat)
			for index=1,3 do assert(m.field[index].place==index)end
			local mineCount=0
			for _,chip in ipairs(m.field)do if chip.mine then mineCount+=1;assert(chip.name=="Pet"..mySeat and chip.place==myPlace)end end
			assert(mineCount==1)
			if myPlace<=3 then assert(m.field[4].place==4)else assert(m.field[4].place==myPlace)end
		end
		local m=Results.model({trial=true,place=1,us=29900000,medal="gold",seat=1,seats={{seat=1,place=1}}},nil,nil,{prizes=true})
		assert(m.field==nil and m.medal.cup=="gold"and m.medal.color=="#FFC14D"and m.earned.state=="cup"and m.celebrate)
		m=Results.model({trial=true,place=1,us=39900000,seat=1},nil,nil,{prizes=true})
		assert(m.medal.stopwatch and m.earned.state=="noCup"and m.earned.text==UICopy.get("dash.result.tryAgain")and not m.celebrate)
		assert(Results.key(Results.model(seats[1],nil,nil,{prizes=true}))~=Results.key(Results.model(seats[1],{paid=1,limit=5,last={op="z",stars=2}},nil,{prizes=true})))
	end)
	-- Beta 60 row 3 (LOOK-DASH-ANIM): the results, the picker and the line-up never stand still and are never sad.
	local FIELDS={"lift","lower","hand","roll","pitch","yaw","squash"}
	local function copy(out)local c={};for _,f in ipairs(FIELDS)do c[f]=out[f]end;return c end
	-- Every 1 s window over `seconds` has some lever changing (sample(t) answers the sample table).
	local function alive(sample,seconds,why)
		local step=1/60
		local frames={}
		for i=0,math.floor(seconds/step)do frames[i]=copy(sample(i*step))end
		local span=math.floor(1/step)
		for i=0,#frames-span do
			local a=frames[i];local moved=false
			for j=i+1,i+span do
				for _,f in ipairs(FIELDS)do if math.abs(frames[j][f]-a[f])>1e-4 then moved=true;break end end
				if moved then break end
			end
			assert(moved,why..": still for a second from "..string.format("%.2f",i*step).." s")
		end
	end
	test("beta 60 row 3: every place, the picker and the line-up keep moving (no 1 s with nothing changing), Reduced Motion too",function()
		for _,reduced in ipairs({false,true})do
			local tag=if reduced then " RM" else ""
			for place=1,8 do
				local out,prev={},0
				alive(function(t)local o=Pose.podiumSample(out,t,prev,place,reduced);prev=t;return o end,10,"place "..place..tag)
			end
			alive(function(t)return Pose.treadmillSample({},t,-1,reduced)end,10,"picker"..tag)
			alive(function(t)return Pose.treadmillSample({},t,t-1,reduced)end,3,"picker, a pick"..tag)
			for lane=1,4 do
				alive(function(t)return Pose.lineupSample({},t,lane,nil,reduced)end,10,"line-up lane "..lane..tag)
				alive(function(t)return Pose.lineupSample({},t,lane,1-t*.5,reduced)end,2,"line-up on 1"..tag)
			end
		end
	end)
	test("beta 60 row 3: the results loops (1st jump-spin 1.4 with a full turn and hands up, 2nd/3rd hop .9 and wave, 4th on two bounces and a wiggle)",function()
		local function peak(place,field,seconds)
			local high,low=-math.huge,math.huge
			for t=0,seconds,1/240 do
				local v=Pose.podiumSample({},t,t,place,false)[field]
				high=math.max(high,v);low=math.min(low,v)
			end
			return high,low
		end
		assert(math.abs(peak(1,"lift",2.4)-Pose.PodiumTop)<.01,"1st: 1.4 high")
		assert(peak(1,"yaw",2.4)>math.pi*1.9,"1st: a full turn")
		assert(math.abs(peak(1,"hand",2.4)-.12)<.005,"1st: hands up")
		assert(math.abs(peak(2,"lift",2.2)-.9)<.01 and math.abs(peak(3,"hand",2.2)-.1)<.005,"2nd and 3rd: hop .9 and the wave")
		local high,low=peak(2,"roll",2.2)
		assert(high>math.rad(8)and low<-math.rad(8),"the wave's head roll")
		assert(math.abs(peak(5,"lift",2.4)-.5)<.01,"4th on: bounces .5")
		high,low=peak(4,"yaw",2.4)
		assert(high>math.rad(11)and low<-math.rad(11)and high<math.rad(12.5),"the good-try wiggle")
		assert(peak(6,"hand",2.4)>.11,"hands up on the last beat")
		for _,place in ipairs({1,2,4})do
			assert(peak(place,"squash",2.4)>.9,"a landing squash for place "..place)
		end
		assert(Pose.podiumLift(.375,1,2,false)>Pose.PodiumTop*2*.95,"podiumLift: x k")
	end)
	test("beta 60 row 3: 4th and lower never slump, sit or look sad, on the sample and on the visual",function()
		local maxLower=Pose.BreathDepth+Pose.Crouch+1e-6
		for place=4,8 do
			local out,prev={},0
			for t=0,12,1/60 do
				Pose.podiumSample(out,t,prev,place,false);prev=t
				assert(out.pitch<=0,"head never down")
				assert(out.lift>=0 and out.lower>=0 and out.lower<=maxLower,"no slump: only breath and the hop crouch")
				assert(out.hand>=0,"hands never droop")
			end
			local v,state={worldScale=.72},{}
			for _=1,600 do
				Pose.podium(v,state,1/60,place,false)
				assert(v.expression=="cheer"and v.activitySit==false and v.carePitch==0 and v.careHeadPitch<=0,"cheer, standing, head up")
				assert(v.poseDirty==true and v.origin.Y>=0)
			end
		end
	end)
	test("beta (61) note 20: the Dash stages smile with open eyes (cheer), never joy's squint",function()
		local Expression=require(client.PetExpression)
		local cheer,joy=Expression.get("cheer"),Expression.get("joy")
		assert(Expression.poses.cheer and cheer.eye>=1 and cheer.mouth=="smile","open eyes and a smile")
		assert(cheer.hand==joy.hand and cheer.blush>0,"joy's happy hands and blush")
		local v,state={worldScale=.72},{}
		Pose.treadmill(v,state,1/60,false);assert(v.expression=="cheer","the gate's treadmill")
		Pose.treadmill(v,state,1/60,true);assert(v.expression=="cheer","the gate, Reduced Motion")
		Pose.podium(v,{},1/60,1,false);assert(v.expression=="cheer","the results")
	end)
	test("beta 60 row 3 Reduced Motion: no lift, spin, yaw or squash anywhere; standing, joy, sway within 3 degrees, hands up 1st to 3rd",function()
		local sway=math.rad(3)+1e-6
		for place=1,6 do
			local out,prev={},0
			local v,state={worldScale=.72},{}
			for t=0,8,1/60 do
				Pose.podiumSample(out,t,prev,place,true);prev=t
				assert(out.lift==0 and out.yaw==0 and out.squash==0 and out.event==nil,"still feet, place "..place)
				assert(math.abs(out.roll)<=sway and out.lower<=Pose.BreathDepth+1e-6)
				assert(if place<=3 then out.hand>=.1 else out.hand==0)
				Pose.podium(v,state,1/60,place,true)
				assert(v.origin.Y==0 and v.yaw==0 and v.activitySit==false and v.expression=="cheer"and v.careSquash==0)
			end
		end
		for t=0,8,1/60 do
			local a=Pose.treadmillSample({},t,t*.3,true)
			local b=Pose.lineupSample({},t,2,if t<1 then .5 else nil,true)
			for _,o in ipairs({a,b})do
				assert(o.lift==0 and o.yaw==0 and o.squash==0 and math.abs(o.roll)<=sway and o.lower<=Pose.BreathDepth+1e-6)
			end
		end
	end)
	test("beta 60 row 3: the confetti moments, a burst on each 1st spin landing, a puff on 4th's first bounce, none for 2nd or RM",function()
		local function count(place,reduced,seconds,kind)
			local out,prev,n={},0,0
			for t=1/60,seconds,1/60 do
				Pose.podiumSample(out,t,prev,place,reduced);prev=t
				if out.event==kind then n+=1 end
				assert(out.event==nil or out.event==kind)
			end
			return n
		end
		assert(count(1,false,2.4*3,"burst")==3 and count(4,false,2.4*3,"puff")==3)
		assert(count(2,false,8,"burst")==0 and count(1,true,8,"burst")==0 and count(5,true,8,"puff")==0)
	end)
	test("beta 60 row 3: the line-up, a join hop-spin, offset hops per lane, a crouch on 1; the picker's look and pick hop",function()
		local o=Pose.lineupSample({},.375,1,nil,false)
		assert(o.lift>.7 and o.yaw>math.pi*.5,"the join: hop .8 with a spin")
		-- Lanes .12 s apart: their hops never land together.
		local function liftAt(lane,t)return Pose.lineupSample({},t,lane,nil,false).lift end
		local same=0
		for t=1,4,1/60 do if math.abs(liftAt(1,t)-liftAt(2,t))<1e-4 and liftAt(1,t)>0 then same+=1 end end
		assert(same==0,"lanes out of step")
		local high=0
		for t=1,2,1/240 do high=math.max(high,liftAt(3,t))end
		assert(math.abs(high-.18)<.005,"hops .18")
		local ready=Pose.lineupSample({},5,1,.4,false)
		assert(ready.lift==0 and ready.yaw==0 and ready.lower>=Pose.ReadyCrouch,"on 1: crouched, ready")
		local look=Pose.treadmillSample({},3.4,-1,false)
		assert(look.pitch<-math.rad(5.5),"a look to the camera")
		local pick=Pose.treadmillSample({},.5,.31,false)
		assert(pick.lift>.68 and pick.hand>.1,"the pick: hop .7, hands up")
		-- On a visual through Pose.step: the line-up moves, and a countdown that stopped coming goes stale.
		local v,s={worldScale=.72,origin=Vector3.zero},Pose.state()
		Pose.begin(v,s)
		local ys={}
		for i=1,120 do Pose.step(v,s,0,false,1,{},false,1/60,false,1);ys[i]=v.origin.Y;assert(v.poseDirty==true and v.expression=="cheer")end
		assert(ys[1]~=ys[30]and ys[60]~=ys[90])
		Pose.countdown(.5);Pose.step(v,s,0,false,1,{},false,1/60,false,1)
		assert(v.careBodyLower>=Pose.ReadyCrouch*.99,"crouched on 1")
		local base=v.origin.Y
		assert(Pose.untilGo==.5)
		local hopped=false
		for _=1,60 do Pose.step(v,s,0,false,1,{},false,1/60,false,1);if v.origin.Y>base+.01 then hopped=true end end
		assert(hopped,"stale countdown: back to the hops")
		Pose.clear(v);assert(v.careSquash==0 and v.careHeadRoll==0)
	end)
	test("the stage camera: the pet in the middle third, its feet on the pedestal line, looking a little down",function()
		local size=Vector3.new(2,2.4,2)
		local eye,look=Stage.camera(size,1.2,196,248,150)
		assert(eye.Y>look.Y and eye.Z>0 and eye.X>0,"front three-quarter, from the right, from above")
		local away=(eye-look).Magnitude
		local tanH=math.tan(math.rad(Stage.Fov)/2)*196/248
		assert(2/(2*away*tanH)<=Stage.Fill+.05,"fills at most about 60% of the width")
	end)
	test("Studio check beta 12: every pet's whole box (ears, horns, hats) and its highest hop stay inside the stage, feet on the line",function()
		-- Bear with its ears, a horned or hatted pet, a tall thin one, a wide low one, a big one.
		local pets={Vector3.new(1.1,1.75,.95),Vector3.new(1,2.6,1),Vector3.new(.7,2.2,.7),Vector3.new(2.6,1,1.6),Vector3.new(2.4,3.2,2)}
		local stages={}
		for _,screen in ipairs(SCREENS)do
			local W,H=screen[1],screen[2]
			local g=Layout.gate(W,H)
			table.insert(stages,{w=g.stage.w,h=g.stage.h,feet=g.pedestal.y+g.pedestal.h*.45})
			for _,opts in ipairs({{earned=true,field=true,strip=true},{}})do
				local r=Layout.results(W,H,opts)
				table.insert(stages,{w=r.stage.w,h=r.stage.h,feet=r.podium.y+r.podium.h*.45})
			end
		end
		local top=math.max(Stage.Headroom,math.floor(150*.06))
		for _,st in ipairs(stages)do
			local top=math.max(Stage.Headroom,math.floor(st.h*.06))
			for _,size in ipairs(pets)do
				for _,lift in ipairs({0,Pose.JumpHeight})do
					local centre=size.Y/2
					local eye,look=Stage.camera(size,centre,st.w,st.h,st.feet,lift)
					local _,feet=Stage.project(eye,look,Vector3.new(0,0,0),st.w,st.h)
					assert(math.abs(feet-st.feet)<=1,"feet on the line ("..feet.." vs "..st.feet..")")
					for _,rise in ipairs({0,lift})do
						for _,sx in ipairs({-1,1})do for _,sy in ipairs({-1,1})do for _,sz in ipairs({-1,1})do
							local x,y=Stage.project(eye,look,Vector3.new(sx*size.X/2,centre+rise+sy*size.Y/2,sz*size.Z/2),st.w,st.h)
							assert(y>=top-.5,"headroom over a "..tostring(size.Y).."-stud pet in a "..st.w.."x"..st.h.." stage: "..y)
							assert(x>=Stage.Side-.5 and x<=st.w-Stage.Side+.5,"inside the sides")
						end end end
					end
				end
			end
		end
		assert(top>0)
	end)
	test("FABLE-REVIEW-R1 7: the results pet is 84 pt on a tall stage and 62 on a short one, hops 24 or 16, 8 clear at the top",function()
		for _,screen in ipairs(SCREENS)do
			local W,H=screen[1],screen[2]
			for _,opts in ipairs({{earned=true,field=true,strip=true},{earned=true},{}})do
				local r=Layout.results(W,H,opts)
				local tall=r.stage.h>=150
				local pod,pet=r.podium,r.pet
				assert(pod.w==math.min(if tall then 132 else 110,r.stage.w-16)and pod.h==(if tall then 22 else 18))
				assert(r.stage.h-(pod.y+pod.h)==(if tall then 14 else 10),"the step above the bottom")
				assert(pet.height==(if tall then 84 else 62)and pet.hop==(if tall then 24 else 16)and pet.shift==10 and pet.clear==8)
				-- A Bear-sized pet with its ears: the box is pet.height on screen, and the top of its hop stays 8 clear.
				local size=Vector3.new(1.1,1.75,.95)
				local feetY=pod.y+pod.h*.45
				local hop=pet.hop*size.Y/pet.height
				local eye,look=Stage.camera(size,size.Y/2,r.stage.w,r.stage.h,feetY,hop,pet)
				local _,feet=Stage.project(eye,look,Vector3.new(0,0,0),r.stage.w,r.stage.h)
				local _,crown=Stage.project(eye,look,Vector3.new(0,size.Y,0),r.stage.w,r.stage.h)
				assert(math.abs((feet-crown)-pet.height)<=2,"pet "..(feet-crown).." pt on a "..r.stage.h.." stage")
				assert(math.abs(feet-feetY)<=1)
				for _,sx in ipairs({-1,1})do for _,sz in ipairs({-1,1})do
					local _,y=Stage.project(eye,look,Vector3.new(sx*size.X/2,size.Y+hop,sz*size.Z/2),r.stage.w,r.stage.h)
					assert(y>=pet.clear-.5,"clear over the hop: "..y)
				end end
			end
		end
	end)
	test("beta 60 row 3: the results camera fits the 1st place jump-spin (1.4 lift, the box swept round a turn), 8 clear",function()
		for _,screen in ipairs(SCREENS)do
			local r=Layout.results(screen[1],screen[2],{earned=true,field=true,strip=true})
			for _,size in ipairs({Vector3.new(1.1,1.75,.95),Vector3.new(2.6,1,1.6)})do
				local pet=r.pet
				local feetY=r.podium.y+r.podium.h*.45
				local hop=pet.hop*size.Y/pet.height*Pose.PodiumTop/Pose.JumpHeight
				local d=math.sqrt(size.X*size.X+size.Z*size.Z)
				local swept=Vector3.new(d,size.Y,d)
				local eye,look=Stage.camera(swept,size.Y/2,r.stage.w,r.stage.h,feetY,hop,pet)
				for _,sx in ipairs({-1,1})do for _,sz in ipairs({-1,1})do
					local x,y=Stage.project(eye,look,Vector3.new(sx*d/2,size.Y+hop,sz*d/2),r.stage.w,r.stage.h)
					assert(y>=pet.clear-.5 and x+pet.shift>=Stage.Side-.5 and x+pet.shift<=r.stage.w-Stage.Side+.5,"the spin fits")
				end end
			end
		end
	end)
	test("beta 60 row 3: the confetti burst fans up from the pet and falls",function()
		local Sheet=require(client.DashResultsSheet)
		for i=1,12 do
			local _,up=Sheet.burstAt(i,12,.1)
			local _,down=Sheet.burstAt(i,12,.7)
			assert(up<0 and down>up,"up, then down")
		end
	end)
	return{passed=#cases,cases=cases}
end
