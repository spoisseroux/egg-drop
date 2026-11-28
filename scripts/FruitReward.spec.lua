-- Studio Client. The fruit's cuter eat and its reward over my pet (beta 46 notes 11-12): each of the five bites a softer,
-- higher nom over a crumb tick at random pitches, a lighter gulp, the happy squeak and then the coo; the server's "fed"
-- answer as "+2 ♥" (and "+1 Power" for a boost, with a soft sparkle) rising and fading over the pet, and a happy wiggle
-- that leaves the pet upright. With `fruit` off: the old cue, nothing new. Fake visual, actor and clock.
-- Usage: require(PlayerScripts.Client.ZZSpecs.FruitReward)(PlayerScripts.Client); offline in
-- scripts/run_dash_server_specs.py.
return function(client)
	local Pet=require(client.LifePet)
	local Popup=require(client.FruitPopup)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Fruit=require(Shared.GardenFruit)
	local C=require(Shared.StatCatalog)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b,eps)return math.abs(a-b)<=(eps or 1e-6)end
	local Sounds=Fruit.Sounds

	local function visual(at)
		local v={origin=at or Vector3.new(0,4.025,0),yaw=0,time=0,pieces={},updates=0,worldScale=1}
		function v:update(dt)
			self.updates+=1;self.time+=dt or 0
			-- the pose writes each piece upright at its rest frame
			for _,entry in ipairs(self.pieces)do entry.part.CFrame=entry.rest end
		end
		return v
	end
	local serial=0
	local function fruitAt(position)
		serial+=1
		return{id="r:"..serial,key=1,rest=position+Vector3.new(0,.5,0),t5=0,t6=1000,start=-2,lands={},r4=0,pose={},stem=position,
			sway=0,dot=1,release=position,p1=position,p2=position,p3=position,p4=position,length=1,heading=Vector3.new(1,0,0),
			t1=-1.9,t2=-1.3,t3=-1.1,t4=-.9,crownY=12,gone=1001}
	end
	local function rig(options)
		options=options or {}
		local r={now=100,sounds={},claims={},reduced=options.reduced==true}
		r.pet=Pet.new({alive={ceiling=function(f)return f=="snack"end,on=function(f)return f=="snack"end},listen=false,
			random=Random.new(11),now=function()return r.now end,busy=function()return false end,reduced=function()return r.reduced end,
			owner=function()return Vector3.new(0,4,-2)end,ownerStill=function()return true end,scene=function()return false end,
			breath=function()return 0,nil end,world=workspace,life=function()return true end,userId=function()return 10 end,
			rivals=function()return {}end,fruit=function()return options.fruit~=false end,
			audio=function(cue,_,volume,pitch)table.insert(r.sounds,{cue=cue,volume=volume,pitch=pitch,at=r.now})end,
			claim=function(loose)table.insert(r.claims,loose)end})
		r.actor={mode="Room",behavior="rest",action="settle"}
		r.visual=visual()
		local rest=CFrame.new(0,5,0)
		r.visual.pieces={{name="Body",part={Position=Vector3.new(0,5,0),CFrame=rest,Size=Vector3.one},rest=rest}}
		r.sample=r.visual.origin
		function r.frame(dt)
			r.now+=dt
			r.visual.origin=r.sample
			r.visual.careHeadPitch=0
			r.pet:drive(r.visual,r.actor,r.now,dt)
			r.visual:update(dt)
			r.pet:pose(r.visual,dt)
		end
		function r.run(seconds)for _=1,math.floor(seconds*30+.5)do r.frame(1/30)end end
		return r
	end
	local function cues(r,name)
		local out={}
		for _,s in ipairs(r.sounds)do if s.cue==name then table.insert(out,s)end end
		return out
	end

	test("cuter eat: five softer, higher noms each over a crumb tick at random pitches; a lighter gulp; the squeak, then the coo",function()
		local r=rig()
		r.run(.2)
		assert(r.pet:notice(fruitAt(Vector3.new(4,4,0)),r.now))
		r.run(10)
		local noms,crunches,pitches={},{},{}
		for _,s in ipairs(r.sounds)do
			if table.find(Sounds.bites,s.cue)then table.insert(noms,s)end
			if table.find(Sounds.crunch,s.cue)then table.insert(crunches,s)end
		end
		assert(#noms==Fruit.Bites.count and #crunches==Fruit.Bites.count,#noms.." "..#crunches)
		for i,s in ipairs(noms)do
			assert(s.volume<.6 and s.pitch>=Sounds.bitePitch[1]and s.pitch<=Sounds.bitePitch[2],"softer and higher than the snack's .6 at 1")
			assert(crunches[i].at==s.at and crunches[i].volume<s.volume+.01,"a crumb tick under each bite")
			pitches[string.format("%.4f",s.pitch)]=true
		end
		local distinct=0;for _ in pairs(pitches)do distinct+=1 end
		assert(distinct>=4,"random pitches: "..distinct)
		local gulp,happy,coo=cues(r,Sounds.gulp),cues(r,Sounds.happy),cues(r,Sounds.coo)
		assert(#gulp==1 and gulp[1].pitch>1 and gulp[1].volume<.5)
		assert(#happy==1 and happy[1].pitch>=Sounds.happyPitch[1]and happy[1].pitch<=Sounds.happyPitch[2])
		assert(#coo==1 and near(coo[1].at-happy[1].at,Sounds.cooAfter,.05)and coo[1].pitch>1,"the coo after the squeak")
		assert(#r.claims==1)
		-- only the snack and ASMR takes already uploaded (BoardAudio snackIds, AsmrIds): no new audio
		for _,cue in ipairs({Sounds.gulp,Sounds.happy,Sounds.coo,Sounds.sparkle,table.unpack(Sounds.bites)})do
			assert(string.sub(cue,1,6)=="snack_",cue)
		end
		for _,cue in ipairs(Sounds.crunch)do assert(string.match(cue,"^asmr_flake_[a-e]$"),cue)end
		-- `fruit` off: the old nibble, none of these
		local old=rig({fruit=false})
		old.run(.2)
		assert(old.pet:notice(fruitAt(Vector3.new(4,4,0)),old.now))
		old.run(6)
		assert(#old.sounds>0)
		for _,s in ipairs(old.sounds)do assert(s.cue=="dewdrop_nibble",s.cue)end
		assert(#old.claims==0)
	end)

	test("the popup's lines: +2 ♥ in Heart's colour; +1 Power in Power's for a boost; nothing for nothing or a stranger",function()
		local lines=Popup.lines({kind="fed",xp=2})
		assert(#lines==1 and lines[1].text=="+2 ♥"and lines[1].colour==C.ById.heart.color)
		lines=Popup.lines({kind="fed",xp=2,stat="power",statXp=1})
		assert(#lines==2 and lines[2].text=="+1 Power"and lines[2].colour==C.ById.power.color and lines[2].stat=="power")
		lines=Popup.lines({kind="fed",xp=0,stat="speed",statXp=1})
		assert(#lines==1 and lines[1].text=="+1 Speed")
		for _,odd in ipairs({nil,{},{kind="refused",xp=2},{kind="fed",xp=0},{kind="fed",xp=-1},{kind="fed",xp=1.5},
			{kind="fed",xp=0,stat="nope",statXp=1},{kind="fed",xp=0,stat="heart",statXp=1},{kind="fed",xp=0,stat="speed",statXp=0}})do
			assert(#Popup.lines(odd)==0)
		end
	end)

	test("the popup's motion: pops in, rises, fades by the end; Reduced stays put; the wiggle eases out to nothing",function()
		local rise0,scale0,fade0=Popup.at(0,false)
		assert(rise0==0 and scale0==0 and fade0==0)
		local _,peak=Popup.at(Popup.Pop*.6,false)
		assert(near(peak,Popup.Overshoot,1e-3))
		local riseEnd,scaleEnd,fadeEnd=Popup.at(Popup.Time,false)
		assert(near(riseEnd,Popup.Rise)and scaleEnd==1 and fadeEnd==1)
		assert(select(3,Popup.at(Popup.Time-Popup.Fade-.01,false))==0,"solid until the fade")
		local riseR,scaleR=Popup.at(.5,true)
		assert(riseR==0 and scaleR==1)
		local W=Popup.Wiggle
		local most=0
		for k=0,60 do most=math.max(most,math.abs(Popup.wiggle(k/60*W.time,false)))end
		assert(most>0 and most<=math.rad(W.angle))
		assert(Popup.wiggle(W.time,false)==0 and Popup.wiggle(.1,true)==0 and Popup.wiggle(-1,false)==0)
	end)

	test("fed over my pet: the words over it, a sparkle for a boost, a wiggle that ends upright; gone after Time",function()
		local r=rig()
		r.run(.2)
		assert(r.pet:fed({kind="fed",xp=2,stat="power",statXp=1}))
		r.frame(1/30)
		local reward=r.pet.reward
		assert(reward and reward.popup and reward.popup.part,"drawn the next frame")
		local part=reward.popup.part
		assert(part.Parent==workspace and near(part.CFrame.Position.Y,r.visual.origin.Y+Popup.Height,.2))
		assert(#cues(r,Sounds.sparkle)==1,"a soft sparkle for the boost")
		local tilted=false
		for _=1,math.floor(Popup.Wiggle.time*30)do
			r.frame(1/30)
			local p=r.visual.pieces[1].part.CFrame
			if not near(p.UpVector.Y,1,1e-4)then tilted=true end
		end
		assert(tilted,"the pet wiggles")
		r.run(.2)
		assert(near(r.visual.pieces[1].part.CFrame.UpVector.Y,1,1e-6),"upright after the wiggle")
		r.run(Popup.Time)
		assert(r.pet.reward==nil and reward.popup.part==nil,"gone after Time")
		-- Heart only: no sparkle; nothing paid: nothing at all
		local h=rig()
		assert(h.pet:fed({kind="fed",xp=2}))
		h.frame(1/30)
		assert(h.pet.reward and #cues(h,Sounds.sparkle)==0)
		local z=rig()
		assert(z.pet:fed({kind="fed",xp=0})==false and z.pet.reward==nil)
		-- Reduced Motion: the words, no wiggle
		local q=rig({reduced=true})
		q.run(.2)
		assert(q.pet:fed({kind="fed",xp=2}))
		q.run(.3)
		assert(q.pet.reward and q.pet.reward.popup and near(q.visual.pieces[1].part.CFrame.UpVector.Y,1,1e-6))
		q.pet:destroy()
		assert(q.pet.reward==nil)
	end)

	return{passed=#cases,cases=cases}
end
