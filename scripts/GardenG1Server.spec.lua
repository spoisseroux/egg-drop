-- Garden slice G1 (artifacts/qa-2026-12-09/SLICE-G1-PLAN.md and its "Revised after the architect review" table): the
-- server and shared halves.
--   the L1 defaults (SLICE-H-PLAN): Alive mine / come / petcam ON when missing (a config false still turns each off),
--     the pet scale's 1.39 on the beta and live places, Default 1 elsewhere, the flags in the build
--   PetScale: clamp, resolve (ceiling, override, config, default), parse (/petscale, never /scale), PetScaleConfig's
--     owner command publishing the workspace attribute
--   the call's gate: off, onboarding (before the first petting), the deck, a race, held / care / park / lead / the first
--     hatch's stand / Focus, the 1.5 s gap; GardenState:call refusing the same and running the pet in
--   stillness: no walk-over before 6 s (the wander waits), comeWalk at 6 s, comeSit at the feet facing the owner, held
--     in place; moving ends it and starts a new spell; seated, at the machine, the deck and a race excluded; switch off
--     is today's decide
--   the feet spot: 2.2 studs in front, flat; no safe spot: no walk-over and a call goes to the follow anchor
--   arrival: never on a fresh save's first session or before the first petting, once (latched); GardenState:arrive
-- Offline: scripts/run_dash_server_specs.py. Studio: require(ServerScriptService.Server.ZZSpecs.GardenG1Server)(Server).
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Alive=require(Shared.Alive)
	local Flags=require(Shared.FeatureFlags)
	local PetScale=require(Shared.PetScale)
	local PlayerScale=require(Shared.PlayerScale)
	local Activity=require(Shared.GardenActivity)
	local Garden=require(server.GardenState)
	local Come=require(server.GardenCome)
	local ScaleConfig=require(server.PetScaleConfig)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b,e)return math.abs(a-b)<(e or 1e-6)end
	local function flat(a,b)return Vector2.new(a.X-b.X,a.Z-b.Z).Magnitude end

	-- A one-pet garden with an injected clock. come: the switch (nil: no option, today's garden).
	local OWNER=Vector3.new(0,7,0)
	local function fixture(come,extra)
		local c={now=0,inputs={}}
		c.inputs[1]={petId="pip",owned=true,alive=true,characterId=1,mode="Room",position=OWNER,anchor=Vector3.new(2.6,4.025,3),yaw=0,
			charmVisible=true,comeFeet=Vector3.new(0,4.025,-2.2)}
		for k,v in pairs(extra or {})do c.inputs[1][k]=v end
		local options={now=function()return c.now end,publish=function(snapshot)c.snapshot=snapshot end,validFocus=function()return true end,
			sharedToyEnabled=false,validWander=function(_,candidate)return candidate end}
		if come~=nil then c.on=come;options.come=function()return c.on end end
		c.garden=Garden.new(options)
		function c:step(dt)self.now+=dt;self.garden:step(dt,self.inputs)end
		function c:run(seconds)for _=1,math.floor(seconds/.5+.5)do self:step(.5)end end
		function c:actor()return self.garden.actors[1]end
		c:step(.5)
		return c
	end

	local ok,problem=pcall(function()
		-- ── Live-safe defaults ──────────────────────────────────────────────────────────────────────────────────────
		test("L1 defaults: mine / come / petcam are Alive features whose missing value is ON; a config false is off as before",function()
			for _,f in ipairs({"mine","come","petcam"})do
				assert(table.find(Alive.Features,f),f.." listed")
				assert(Alive.Defaults[f]==true,f.." default on (L1)")
				assert(Alive.resolve(f,nil,nil,true)==true and Alive.resolve(f,"on",nil,true)==true,f.." missing or malformed: on")
				assert(Alive.resolve(f,false,nil,true)==false and Alive.resolve(f,nil,false,true)==false,f.." explicit off: off, exactly as before")
				assert(Alive.resolve(f,true,nil,true)==true and Alive.resolve(f,nil,true,true)==true,f.." set: on")
				assert(Alive.resolve(f,nil,nil,false)==false,f.." no ceiling: off")
				assert(Alive.key(f)=="alive_"..f and Alive.attribute(f)=="Alive_"..f)
			end
			assert(Alive.Defaults.deckfeel2==false and Alive.resolve("deckfeel2",nil,nil,true)==false,"deckfeel2 stays off until set")
			assert(Flags.AliveMine==true and Flags.AliveCome==true and Flags.AlivePetcam==true and Flags.PetScale==true,"the ceilings")
			assert(PetScale.Default==1 and PetScale.resolve(nil,nil,true)==1,"Default 1 off the beta and live places")
			-- Fable's G1 render review 8: 1.39; L1 (SLICE-H-PLAN): live too; a config value wins on both
			assert(PetScale.BetaDefault==1.39 and PetScale.resolve(nil,nil,true,true)==1.39 and PetScale.resolve(nil,nil,true,false)==1)
			assert(PetScale.resolve(1.18,nil,true,true)==1.18 and PetScale.resolve(nil,1.0,true,true)==1)
			assert(PetScale.beta({place=107705084891479,studio=false})and PetScale.beta({place=1,studio=true}))
			assert(PetScale.beta({place=96451847774961,studio=false}),"live: 1.39 (L1)")
			assert(PetScale.resolve(nil,nil,true,PetScale.beta({place=96451847774961,studio=false}))==1.39)
			assert(not PetScale.beta({place=1,studio=false}),"another place: Default")
			assert(PetScale.resolve(1.3,nil,false)==1,"no ceiling: 1")
			assert(near(PetScale.world(1),.72)and near(PetScale.world(1.18),.72*1.18),"a multiplier on 0.72")
		end)

		-- ── PetScale ────────────────────────────────────────────────────────────────────────────────────────────────
		test("PetScale: clamp .8-1.6; resolve override > config > Default; parse /petscale only",function()
			assert(PetScale.Min==.8 and PetScale.Max==1.6 and PetScale.Attribute=="PetScale"and PetScale.Key=="pet_scale")
			assert(PetScale.clamp(2)==1.6 and PetScale.clamp(.1)==.8 and PetScale.clamp("1.18")==1.18)
			assert(PetScale.clamp("big")==nil and PetScale.clamp(0/0)==nil and PetScale.clamp(math.huge)==nil and PetScale.clamp(nil)==nil)
			assert(PetScale.resolve(1.39,1.18,true)==1.18,"the override wins")
			assert(PetScale.resolve(1.39,nil,true)==1.39,"then the config")
			assert(PetScale.resolve("x",nil,true)==1,"malformed config: Default")
			assert(PetScale.resolve(9,nil,true)==1.6,"clamped")
			local a=PetScale.parse("/petscale 1.18");assert(a and a.value==1.18)
			local b=PetScale.parse("  /PetScale   clear ");assert(b and b.clear and b.value==nil)
			assert(PetScale.parse("/petscale 5").value==1.6)
			assert(PetScale.parse("/petscale")==nil and PetScale.parse("/petscale big")==nil and PetScale.parse("/scale 1.2")==nil)
			assert(PlayerScale.parse("/petscale 1.2")==nil,"/scale never answers /petscale")
			assert(PetScale.ceiling({flags={PetScale=true},place=1,studio=false})==false,"another place")
			assert(PetScale.ceiling({flags={PetScale=true},place=96451847774961,studio=false})==true,"live opens the knob (its default is 1.39 since L1)")
			assert(PetScale.ceiling({flags={},place=107705084891479,studio=true})==false,"no flag")
		end)
		test("PetScaleConfig: /petscale publishes the workspace attribute; clear goes back to the config or Default",function()
			ScaleConfig.reset()
			local before=workspace:GetAttribute("PetScale")
			assert(ScaleConfig.command("/petscale 1.18")==true)
			assert(workspace:GetAttribute("PetScale")==1.18 and ScaleConfig.current()==1.18)
			assert(near(PetScale.value(),1.18),"the clients read it")
			assert(ScaleConfig.command("/petscale clear")==true and workspace:GetAttribute("PetScale")==(if PetScale.beta()then 1.39 else 1),
				"clear: the config, else the place's default (offline is Studio: 1.39)")
			assert(ScaleConfig.command("/scale 0.8")==false and ScaleConfig.command("hello")==false)
			ScaleConfig.reset();workspace:SetAttribute("PetScale",before)
		end)

		-- ── The call's gate ─────────────────────────────────────────────────────────────────────────────────────────
		test("call gate: the switch, the board, the first petting, a race, the 1.5 s gap, the pet's own state",function()
			local free={mode="Room"}
			local function gate(o)
				local f={on=true,mode="Room",petted=true,now=10,actor=free}
				for k,v in pairs(o or {})do f[k]=v end
				return Come.callGate(f)
			end
			assert(gate())
			assert(select(2,gate({on=false}))=="Off")
			assert(select(2,gate({closing=true}))=="Closing")
			assert(select(2,gate({mode="Board"}))=="Mode","the deck")
			assert(select(2,gate({petted=false}))=="Onboarding","not before the first petting is saved")
			assert(select(2,gate({dash=true}))=="Dash")
			assert(select(2,gate({last=9}))=="Throttled"and select(2,gate({last=8.51}))=="Throttled")
			assert(gate({last=8.5}),"1.5 s later it goes")
			assert(select(2,gate({actor=false}))=="NoPet")
			assert(select(2,gate({actor={mode="Focus"}}))=="Mode","Focus")
			assert(select(2,gate({actor={mode="Carried"}}))=="Mode","held")
			assert(select(2,gate({actor={mode="Board"}}))=="Mode","the deck")
			assert(select(2,gate({actor={mode="Room",care={state="Carried"}}}))=="Care")
			assert(select(2,gate({actor={mode="Room",dash=7}}))=="Dash")
			assert(select(2,gate({actor={mode="Room",park={parkId=1}}}))=="Park")
			assert(select(2,gate({actor={mode="Room",lead={seq=1}}}))=="Lead","the lead and GiftBearRun")
			assert(select(2,gate({actor={mode="Room",standUntil=20},serverNow=15}))=="Stand","the first hatch's stand")
			assert(gate({actor={mode="Room",standUntil=12},serverNow=15}),"a stand that is over")
			assert(Come.petted({lastPetAward={id=1}})and not Come.petted({})and not Come.petted(nil))
			assert(Come.CallGap==1.5 and Come.CallFor==4 and Come.Still==6 and near(Come.Feet,2.2)and Come.Ahead==12)
		end)
		test("GardenState:call: refused when the pet is not free; else the pet runs (comeRun) to the feet and sits (comeSit)",function()
			local c=fixture(true)
			local a=c:actor()
			a.lead={seq=1};assert(not c.garden:call(1),"leading");a.lead=nil
			a.care={state="Carried"};assert(not c.garden:call(1),"care");a.care=nil
			a.standUntil=c.now+5;assert(not c.garden:call(1),"the first hatch's stand");a.standUntil=nil
			c.on=false;assert(not c.garden:call(1),"switch off");c.on=true
			c:step(.5) -- the owner has been standing a moment
			assert(c.garden:call(1))
			assert(a.action=="comeRun"and a.behavior=="follow"and a.call~=nil,"it sets off at once")
			assert(flat(Activity.vector(a.to),c.inputs[1].comeFeet)<.3,"to the feet spot (the owner stands)")
			local sat=false
			for _=1,20 do c:step(.5);if a.action=="comeSit"then sat=true;break end end
			assert(sat and a.behavior=="rest"and a.call==nil,"it sits and the call is answered")
			assert(a.endTime-a.startTime>=4,"a rest of 4 s or more: PetSitPose.fromActivity sits it on every screen")
			local sample=Activity.sample(a,c.now+a.endTime-a.startTime-.1)
			local toOwner=OWNER-sample.position
			assert(math.abs(math.atan2(math.sin(sample.yaw-math.atan2(toOwner.X,toOwner.Z)),math.cos(sample.yaw-math.atan2(toOwner.X,toOwner.Z))))<.05,"facing the owner")
		end)
		test("a call while the feet spot is unsafe goes to the follow anchor and never sits; it runs out after 4 s",function()
			local c=fixture(true,{comeFeet=false})
			c.inputs[1].comeFeet=nil
			local a=c:actor()
			assert(c.garden:call(1)and a.action=="comeRun")
			assert(flat(Activity.vector(a.to),c.inputs[1].anchor)<.3,"the follow anchor")
			c:run(3);assert(a.action=="comeRun")
			c:run(2);assert(a.action~="comeRun"and a.action~="comeSit"and a.call==nil,"over: the plain follow")
		end)

		-- ── Stillness ──────────────────────────────────────────────────────────────────────────────────────────────
		test("still 6 s: no walk-over (and no wander) before; comeWalk at 6 s; comeSit at the feet; held again in place",function()
			local c=fixture(true)
			local a=c:actor()
			assert(a.ownerStillSince~=nil)
			while c.now<5.5 do c:step(.5);assert(a.action~="comeWalk"and a.action~="wander"and a.action~="settle","nothing before 6 s: "..tostring(a.action))end
			c:run(1)
			assert(a.action=="comeWalk"and flat(Activity.vector(a.to),c.inputs[1].comeFeet)<.3,"the walk-over at 6 s")
			local trace={}
			for _=1,20 do c:step(.5);local s=Activity.sample(a,c.now);table.insert(trace,string.format("%.1f %s %s end%.2f",c.now,tostring(a.action),s and tostring(s.position)or"",a.endTime));if a.action=="comeSit"then break end end
			assert(a.action=="comeSit"and a.comeLatch==a.ownerStillSince,"sat; this spell's walk-over used: "..table.concat(trace," | "))
			local id=a.actionId
			c:run(Come.SitHold+2)
			assert(a.action=="comeSit"and a.actionId==id,"held again in place, the same action (no flicker)")
		end)
		test("moving ends the sit and starts a new spell; another walk-over 6 s after the next stop",function()
			local c=fixture(true)
			local a=c:actor()
			c:run(12);assert(a.action=="comeSit")
			local spell=a.ownerStillSince
			c.inputs[1].position=OWNER+Vector3.new(3,0,0);c.inputs[1].anchor=c.inputs[1].anchor+Vector3.new(3,0,0)
			c.inputs[1].comeFeet=c.inputs[1].comeFeet+Vector3.new(3,0,0)
			c:step(.5)
			assert(a.action~="comeSit"and a.behavior=="follow"and a.ownerStillSince~=spell,"released; a new spell")
			c:run(4);assert(a.action~="comeWalk","not yet")
			c:run(3);assert(a.action=="comeWalk"or a.action=="comeSit","the next walk-over")
		end)
		test("excluded: seated, at the hatch machine, the deck (Board), a race; and the switch off is today's garden",function()
			for _,extra in ipairs({{seated=true},{atMachine=true}})do
				local c=fixture(true,extra)
				c:run(12)
				assert(not Come.Actions[c:actor().action],"no walk-over: "..next(extra))
			end
			local deck=fixture(true,{mode="Board"});deck:run(12)
			assert(deck:actor().behavior=="rest"and not Come.Actions[deck:actor().action],"the deck")
			local race=fixture(true);race.garden:setRacer(1,5);race:run(12)
			assert(race:actor().action=="dash","racing")
			local off=fixture(false);local seen={}
			for _=1,30 do off:step(.5);seen[off:actor().action or "nil"]=true end
			assert(not seen.comeWalk and not seen.comeSit and seen.wander,"switch off: the wander, no come")
			local none=fixture(nil);seen={}
			for _=1,30 do none:step(.5);seen[none:actor().action or "nil"]=true end
			assert(not seen.comeWalk and not seen.comeSit and seen.wander and none:actor().call==nil,"no option: today's decide")
		end)
		test("a fresh save (no first petting): init gives no feet spot, so standing still 8 s brings nothing over",function()
			assert(Come.ready(true,{lastPetAward={id=1}})and not Come.ready(true,{})and not Come.ready(true,nil)and not Come.ready(false,{lastPetAward={id=1}}))
			local c=fixture(true)
			c.inputs[1].comeFeet=nil -- what gardenInput gives a save that is not ready
			for _=1,16 do c:step(.5);assert(not Come.Actions[c:actor().action],"no come before the first petting: "..tostring(c:actor().action))end
		end)
		test("a walk-over that has not sat in WalkFor s gives up: the spell is used and the wander comes back",function()
			assert(Come.WalkFor==6)
			local c=fixture(true,{comeFeet=Vector3.new(0,4.025,-90)}) -- too far to reach in WalkFor s
			local a=c:actor()
			c:run(7);assert(a.action=="comeWalk","walking over")
			local started=c.now
			while a.action=="comeWalk"and c.now-started<12 do c:step(.5)end
			assert(a.action~="comeWalk"and a.action~="comeSit","gave up")
			assert(c.now-started<=Come.WalkFor+1,"within WalkFor ("..(c.now-started).." s)")
			assert(a.comeLatch==a.ownerStillSince and not Come.pending(a,c.inputs[1]),"this spell's walk-over is used")
			local seen={}
			for _=1,30 do c:step(.5);seen[a.action or"nil"]=true end
			assert(not seen.comeWalk and(seen.wander or seen.settle),"the wander and the settle are no longer held")
		end)
		test("switch off is today's garden: the snapshot is identical to a garden with no come option at all",function()
			local function same(x,y,path)
				if type(x)~="table"or type(y)~="table"then
					assert(x==y or(typeof(x)=="Vector3"and typeof(y)=="Vector3"and(x-y).Magnitude<1e-9),path..": "..tostring(x).." vs "..tostring(y))
					return
				end
				for k,v in pairs(x)do same(v,y[k],path.."."..tostring(k))end
				for k in pairs(y)do assert(x[k]~=nil,path.."."..tostring(k).." only in one")end
			end
			local off,none=fixture(false),fixture(nil)
			for i=1,60 do
				if i==20 then -- the owner walks a little, then stands again
					for _,c in ipairs({off,none})do c.inputs[1].position=OWNER+Vector3.new(4,0,2);c.inputs[1].anchor=c.inputs[1].anchor+Vector3.new(4,0,2)end
				end
				off:step(.5);none:step(.5)
				off.garden:publish();none.garden:publish()
				same(off.snapshot,none.snapshot,"step "..i)
			end
			assert(off.snapshot~=nil)
		end)
		test("Come.want: a still spell's walk-over needs a feet spot and stillOk; pending only until it is used",function()
			local actor={mode="Room",ownerStillSince=0}
			local input={mode="Room",anchor=Vector3.new(1,4,1),comeFeet=Vector3.new(0,4,-2.2)}
			assert(Come.want(actor,input,5.9,0)==nil)
			local w=Come.want(actor,input,6,0);assert(w and w.action=="comeWalk"and w.sit and w.kind=="still")
			assert(Come.pending(actor,input))
			actor.comeLatch=0;assert(not Come.pending(actor,input)and Come.want(actor,input,9,0)==nil,"one walk-over a spell")
			actor.comeLatch=nil
			assert(Come.want(actor,{mode="Room",anchor=input.anchor},9,0)==nil,"no feet spot: none")
			assert(Come.want(actor,{mode="Room",anchor=input.anchor,comeFeet=input.comeFeet,seated=true},9,0)==nil,"seated")
			actor.call={untilTime=10}
			local moving=Come.want(actor,input,8,5);assert(moving.target==input.anchor and not moving.sit,"called while moving: the follow anchor")
			local still=Come.want(actor,input,8,0);assert(still.target==input.comeFeet and still.sit and still.action=="comeRun")
		end)

		-- ── The feet spot ───────────────────────────────────────────────────────────────────────────────────────────
		test("feet spot: Feet studs in front on the flat look, at the anchor's height; nothing without a look",function()
			local p=Come.feetPoint(Vector3.new(10,7,10),Vector3.new(0,-.6,-.8),nil,4.025)
			assert(near(p.X,10)and near(p.Z,10-2.2)and near(p.Y,4.025),tostring(p))
			local q=Come.feetPoint(Vector3.new(0,7,0),Vector3.new(1,0,0))
			assert(near(q.X,2.2)and near(q.Y,7))
			assert(Come.feetPoint(Vector3.new(0,7,0),Vector3.new(0,1,0))==nil and Come.feetPoint(nil,Vector3.new(1,0,0))==nil)
			local ahead=Come.aheadPoints(Vector3.new(0,7,0),Vector3.new(0,0,-1),4)
			assert(#ahead==7 and near(ahead[1].Z,-12)and near(ahead[1].Y,4)and near(ahead[2].Z,-10)and near(ahead[3].Z,-8))
			for i=4,7 do assert(near(flat(ahead[i],Vector3.new(0,4,0)),12),"turned candidates at 12")end
		end)

		test("the sit spot is beside the owner on camera-right (mirrored when unsafe), 2.4 studs; the whistle's 2.8",function()
			assert(Come.Side==2.4 and Come.CallSide==2.8 and near(Come.SideBack,.17)and near(Come.SideAcross,.98))
			local owner=Vector3.new(0,7,0)
			local look,right=Vector3.new(0,0,-1),Vector3.new(1,0,0) -- the camera behind: c = (0, 0, 1)
			local spots=Come.sidePoints(owner,look,right,2.4,4)
			assert(#spots==2)
			assert(near(spots[1].X,.98*2.4)and near(spots[1].Z,-.17*2.4)and near(spots[1].Y,4),"camera-right, a little away from the camera")
			assert(near(spots[2].X,-.98*2.4)and near(spots[2].Z,-.17*2.4),"the mirror on camera-left")
			assert(near(flat(spots[1],owner),2.4*math.sqrt(.17^2+.98^2)))
			assert(Come.pick(spots,function(p)return p end)==spots[1])
			assert(Come.pick(spots,function(p)return if p.X<0 then p else nil end)==spots[2],"right unsafe: the left")
			assert(Come.pick(spots,function()return nil end)==nil,"neither: today's spot in front (init)")
			assert(Come.pick(spots,function()error("x")end)==nil)
			local call=Come.sidePoints(owner,look,right,Come.CallSide)
			assert(near(flat(call[1],owner),2.8*math.sqrt(.17^2+.98^2)))
		end)
		test("the sitting pet faces the owner turned 30 degrees toward the camera; the spot is sampled once",function()
			local owner=Vector3.new(0,7,0)
			local at=Vector3.new(2.352,4,-.408)
			local toOwner=math.atan2(owner.X-at.X,owner.Z-at.Z)
			local yaw=Come.faceYaw(at,owner,Vector3.new(0,0,1))
			assert(near(yaw,toOwner+math.rad(30),1e-6),"turned toward the camera (yaw 0)")
			assert(near(Come.faceYaw(at,owner,nil),toOwner),"no camera: the owner")
			assert(near(Come.faceYaw(Vector3.new(0,4,-3),owner,Vector3.new(0,0,1)),0,1e-6),"already facing the camera: no more than the gap")
			-- in the garden: a call sits at the whistle's spot, facing as above
			local callSpot=Vector3.new(2.744,4.025,-.476)
			local c=fixture(true,{comeCallFeet=callSpot,comeCam=Vector3.new(0,0,1)})
			local a=c:actor()
			c:step(.5)
			assert(c.garden:call(1)and flat(Activity.vector(a.to),callSpot)<.3,"the whistle's spot")
			for _=1,20 do c:step(.5);if a.action=="comeSit"then break end end
			assert(a.action=="comeSit")
			local sample=Activity.sample(a,c.now+a.endTime-a.startTime-.1)
			local want=Come.faceYaw(sample.position,OWNER,Vector3.new(0,0,1))
			assert(math.abs(math.atan2(math.sin(sample.yaw-want),math.cos(sample.yaw-want)))<.05,"a three-quarter face")
			-- the stand-still walk-over keeps the spot it started with when the owner turns in place
			local w=fixture(true)
			local wa=w:actor()
			w:run(7);assert(wa.action=="comeWalk")
			local first=Activity.vector(wa.to)
			w.inputs[1].comeFeet=Vector3.new(-2.35,4.025,-.4) -- the owner turned: a new spot
			w:step(.5)
			assert(wa.action=="comeWalk"or wa.action=="comeSit")
			assert(flat(Activity.vector(wa.to),first)<.3 or wa.action=="comeSit","not chasing the turn")
		end)

		-- ── Arrival ─────────────────────────────────────────────────────────────────────────────────────────────────
		test("arrival: never on a fresh save's first session or before the first petting; latched; GardenState:arrive",function()
			assert(Come.arrivalDue({on=true,petted=true,mode="Room"}))
			assert(not Come.arrivalDue({on=true,petted=true,mode="Room",newSave=true}),"a fresh save's first session: onboarding owns it")
			assert(not Come.arrivalDue({on=true,petted=false,mode="Room"}),"before the first petting")
			assert(not Come.arrivalDue({on=true,petted=true,mode="Room",done=true}),"once a session")
			assert(not Come.arrivalDue({on=false,petted=true,mode="Room"})and not Come.arrivalDue({on=true,petted=true,mode="Board"}))
			local c=fixture(true)
			local a=c:actor()
			local spot=Vector3.new(0,4.025,-12)
			local seq=a.hop and a.hop.seq or 0
			assert(c.garden:arrive(1,spot))
			assert(a.action=="catchup"and flat(Activity.vector(a.to),spot)<.01 and a.hop.seq==seq+1 and a.hop.why=="arrival","appears there with the hop")
			assert(a.call~=nil,"the call runs it in")
			local ran,sat=false,false
			for _=1,20 do c:step(.5);ran=ran or a.action=="comeRun";if a.action=="comeSit"then sat=true;break end end
			assert(ran and sat,"runs to the owner and sits at their feet")
			c.on=false;assert(not c.garden:arrive(1,spot),"switch off: never")
		end)
	end)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
