-- Test unlock (2026-11-30). Spencer: "we should always have access to everything in testing".
-- The owner's /unlockall (TestUnlock, HatchProgress.betaUnlockAll, init's owner chat block):
--   1. it refuses on the live place id and for a non-owner (the command, and HatchProgress on its own);
--   2. it grants every collectible this build knows on the beta place and in Studio, and the grants really unlock
--      (AppearanceCatalog for every plate and background, PetCharmCatalog for every charm, the toy and paint readers);
--   3. the result passes HatchProgress.valid and the rollback rules (the RollbackV1203 pattern: hotfix/v1203 loads it,
--      writes over it and keeps every field; this build loads it back).
-- Offline only (scripts/run_dash_server_specs.py), where `offline.v1203` is the hotfix/v1203 tree.
return function(server,offline)
	local new,old=offline.new,offline.v1203
	assert(old,"the runner bundles hotfix/v1203 as offline.v1203")
	local Unlock=require(server.TestUnlock)
	local Places=require(game:GetService("ReplicatedStorage").Shared.Places)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local function same(a,b)
		if type(a)~=type(b)then return false end
		if type(a)~="table"then return a==b or(a~=a and b~=b)end
		for k,v in pairs(a)do if not same(v,b[k])then return false end end
		for k in pairs(b)do if a[k]==nil then return false end end
		return true
	end
	local function open(tree,db,c)
		local TH=tree.require(tree.server.HatchProgress)
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "tu"..c.serial end,
			random=function()return .37 end,wait=function()end,
			update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		local h=TH.load(1,{},adapter);h.restricted=false
		return h,TH
	end
	local function later(db,c)c.now+=200;db.player_1.hatching.lease.expiresAt=0 end
	-- A save with the Bear (the starter, its reveal put away) and a few things already owned and worn, so the grant
	-- is proven to add beside them and never move what is worn.
	local function starter()
		local db,c={},{now=1795410000+3600,serial=0}
		local h,H=open(new,db,c)
		assert(h.status=="Ready")
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		H.release(h);later(db,c)
		local saved=db.player_1.hatching
		saved.faceplates={"aqua_pop"}
		saved.ballThemes={owned={"smileys","marbles","gems"},equipped="gems"}
		local W=require(game:GetService("ReplicatedStorage").Shared.WearableCatalog)
		local first=W.forPet("pip",math.huge).order[1]
		saved.petWearables={pip={owned={first.id},equipped={[first.keys[1]]=first.id}}}
		saved.rack={v=1,toy={owned={ball_sky=true},worn={ball="ball_sky"}},paint={owned={},mats={gloss=true},worn={pip={mat="gloss"}}}}
		saved.toyUnlocks={ball=true}
		h,H=open(new,db,c);assert(h.status=="Ready","the starter save loads: "..tostring(h.status))
		return db,c,h,H,first
	end
	local BETA={place=Places.Beta,studio=false}
	local LIVE={place=Places.Live,studio=false}
	local STUDIO={place=0,studio=true}

	test("parse: /unlockall and /unlockall reset, any case and spacing; nothing else",function()
		assert(Unlock.parse("/unlockall")=="all"and Unlock.parse("  /UnlockAll ")=="all")
		assert(Unlock.parse("/unlockall reset")=="reset"and Unlock.parse("/UNLOCKALL   Reset ")=="reset")
		for _,odd in ipairs({"unlockall","/unlockall now","/unlockalls","/unlock all","/stars 5","/freshsave",5,{},true})do
			assert(Unlock.parse(odd)==nil,tostring(odd))
		end
		assert(Unlock.parse(nil)==nil)
	end)

	test("refuses on the live place and for a non-owner: the command writes nothing; HatchProgress refuses the live place",function()
		assert(Places.Beta==107705084891479 and Places.Live==96451847774961)
		assert(Unlock.placeAllowed(BETA)and Unlock.placeAllowed(STUDIO))
		assert(not Unlock.placeAllowed(LIVE),"never the live place")
		assert(not Unlock.placeAllowed({place=12345,studio=false}),"never another place")
		assert(not Unlock.placeAllowed({place=Places.Live,studio=true}),"never the live place, not even in Studio")
		local calls,said=0,{}
		local function deps(env)
			return {env=env,unlock=function()calls+=1;return true end,after=function()calls+=1 end,warn=function(t)table.insert(said,t)end}
		end
		local liveOwner={place=Places.Live,studio=false,owner=true}
		local betaStranger={place=Places.Beta,studio=false,owner=false}
		local studioStranger={place=0,studio=true,owner=false}
		for _,env in ipairs({liveOwner,betaStranger,studioStranger})do
			for _,text in ipairs({"/unlockall","/unlockall reset"})do
				local action,ok,why=Unlock.command({UserId=7},text,deps(env))
				assert(action~=nil and ok==false and why=="NotAllowed",text)
			end
		end
		assert(calls==0 and #said==0,"nothing called, nothing said")
		-- HatchProgress on its own: the live place id (explicit env, and the running server's own PlaceId and Studio flag)
		local db,c,h,H=starter()
		local before=copy(db.player_1.hatching)
		assert(select(2,H.betaUnlockAll(h,LIVE))=="BetaOnly")
		local RS=offline.services.RunService
		local studio,place=RS.IsStudio,game.PlaceId
		RS.IsStudio=function()return false end;game.PlaceId=Places.Live
		local ok,why=H.betaUnlockAll(h)
		assert(not Unlock.allowed({UserId=7}),"the live server, owner or not")
		RS.IsStudio=studio;game.PlaceId=place
		assert(ok==false and why=="BetaOnly","the running live place: "..tostring(why))
		assert(same(db.player_1.hatching,before),"the save is untouched")
		H.release(h)
	end)

	-- Every DailyRack part on (RollbackV1203's switches), so the NEW-until-tapped hook in transact is live.
	local Rack=require(game:GetService("ReplicatedStorage").Shared.DailyRack)
	local function rackOn(on)
		if not on then Rack.inject(nil);return end
		local rackEnv={flags={DailyRack=true},studio=true}
		for feature in pairs(Rack.Attributes)do rackEnv[feature]=true end
		assert(Rack.inject(rackEnv))
	end
	local function grantsEverything(env,label)
		local db,c,h,H,first=starter()
		rackOn(true)
		local ok,why=H.betaUnlockAll(h,env)
		rackOn(false)
		assert(ok,label..": "..tostring(why))
		local s=db.player_1.hatching
		assert(s.rack.fresh==nil,"a test grant marks nothing NEW")
		assert(H.valid(s),label..": the saved record passes valid()")
		-- every target owned, the coverage full
		local cover=Unlock.coverage(s)
		for key,pair in pairs(cover)do assert(pair[2]>0 and pair[1]==pair[2],label..": "..key.." "..pair[1].."/"..pair[2])end
		local Shared=game:GetService("ReplicatedStorage").Shared
		local Eggs=require(Shared.EggCatalog)
		assert(Eggs.isOwned(s.inventoryMask,"blip")and Eggs.isOwned(s.inventoryMask,"pip"),"the Bunny and the Bear")
		assert(require(game:GetService("ReplicatedStorage").Shared.TeachMarks).has(s.teachMask,"allOpen"),"a new save's side systems (Unlocks)")
		local t=Unlock.targets()
		assert(#t.balls>=14 and #t.plates>=25 and #t.colours>=55 and #t.mats>=10 and #t.toys==6 and #t.skins==24 and #t.names>=72)
		assert(table.find(t.plates,"bookworm")and table.find(t.plates,"stargazer")and table.find(t.plates,"storm_glass"),"Book-only and level-goal plates")
		assert(table.find(t.balls,"tangerine_pop"),"the level-goal ball theme")
		local Colours=require(Shared.ColourCatalog)
		for id in pairs(Colours.Hold)do assert(s.rack.paint.owned[id]or s.rack.paint.mats[id],"held "..id)end
		-- both pets' closets, Angel Wings among them; nothing worn moved
		for _,pet in ipairs({"pip","blip"})do
			local ids=Unlock.wearables(pet)
			assert(#ids>0 and #s.petWearables[pet].owned==math.min(#ids,128),pet.." closet: "..#s.petWearables[pet].owned.."/"..#ids)
			assert(#s.petWearables[pet].owned<=128,"the write cap v1203 still loads")
		end
		assert(table.find(s.petWearables.pip.owned,"angelwings"),"Angel Wings")
		assert(s.petWearables.pip.owned[1]==first.id and s.petWearables.pip.equipped[first.keys[1]]==first.id,"the worn item stays")
		assert(next(s.petWearables.blip.equipped)==nil,"nothing put on the Bunny")
		assert(s.ballThemes.equipped=="gems"and s.ballThemes.owned[3]=="gems","the equipped theme stays")
		assert(s.faceplates[1]=="aqua_pop"and #s.faceplates<=64 and #s.ballThemes.owned<=64)
		assert(s.rack.toy.worn.ball=="ball_sky"and s.rack.paint.worn.pip.mat=="gloss","worn toy colour and finish stay")
		-- the grants unlock: every plate and background equips, every charm is usable, every toy colour shows
		local Appearance=require(Shared.AppearanceCatalog)
		local Trials=require(Shared.PocketTrials)
		local profile={rank=0,trials=Trials.earned(0,Unlock.Trials.chain,Unlock.Trials.score,Unlock.Trials.clears)}
		assert(profile.trials==Trials.ClubMask,"the three club trials, no rare bit")
		local facts=Appearance.facts(profile,s)
		for _,id in ipairs(t.plates)do assert(Appearance.canEquip("theme",id,facts),"plate "..id)end
		local Backgrounds=require(Shared.DeckBackgrounds)
		for _,id in ipairs(Backgrounds.Order)do assert(Appearance.canEquip("background",id,facts),"background "..id)end
		local Charms=require(Shared.PetCharmCatalog)
		for _,id in ipairs(Charms.Order)do assert(Charms.usable(id,Charms.facts(s)),"charm "..id)end
		local Skins=require(Shared.ToySkins)
		for _,id in ipairs(Skins.Order)do assert(Skins.read(s.rack.toy).owned[id],"skin "..id)end
		local Paint=require(Shared.PaintRack)
		local owned=Paint.owned(s)
		for _,row in ipairs(Colours.Rows)do assert(owned.colours[row.id],"colour "..row.id)end
		for _,row in ipairs(Colours.Mats)do assert(owned.mats[row.id],"finish "..row.id)end
		-- the grant reaches the pets: wear a Bunny item and a paint colour through the regular writes
		local wings=H.equipWearable(h,"tu-eq","blip","Back","angelwings")
		assert(wings,"the Bunny wears Angel Wings")
		rackOn(true)
		local painted,pwhy=H.paintWear(h,"tu-paint","blip","main",Colours.Rows[#Colours.Rows].id)
		rackOn(false)
		assert(painted,"the Bunny wears a granted colour: "..tostring(pwhy))
		-- once more: nothing new, no write
		local revision=h.state.revision
		local again,awhy=H.betaUnlockAll(h,env)
		assert(again==false and awhy=="NothingNew"and h.state.revision==revision,"a second /unlockall writes nothing")
		H.release(h);later(db,c)
		-- this build loads it back
		local back,BH=open(new,db,c)
		assert(back.status=="Ready",label..": this build loads it: "..tostring(back.status))
		BH.release(back);later(db,c)
		return db,c
	end

	test("grants everything on the beta place: every theme, plate, background, wardrobe, colour, charm, toy, name, the Bunny",function()
		grantsEverything(BETA,"beta")
	end)
	test("grants everything in Studio (any place id)",function()
		grantsEverything(STUDIO,"studio")
	end)
	test("the command on the beta: one unlock, the trials and publishes, a message; reset only points at /freshsave",function()
		local db,c,h,H=starter()
		local log,said={}, {}
		local env={place=Places.Beta,studio=false,owner=true}
		local deps={env=env,warn=function(t)table.insert(said,t)end,state=function()return h.state end,
			unlock=function()table.insert(log,"unlock");return H.betaUnlockAll(h,env)end,
			after=function(ok)table.insert(log,"after "..tostring(ok))end}
		local action,ok=Unlock.command({UserId=1},"/unlockall",deps)
		assert(action=="all"and ok and log[1]=="unlock"and log[2]=="after true","unlocked, then the trials and publishes")
		assert(string.find(said[1],"unlocked:",1,true)and string.find(said[1],"names ",1,true),said[1])
		action,ok=Unlock.command({UserId=1},"/unlockall",deps)
		assert(action=="all"and ok==false and log[4]=="after false","NothingNew still records the trials")
		local r,rok,rwhy=Unlock.command({UserId=1},"/unlockall reset",deps)
		assert(r=="reset"and rok==false and rwhy=="NotBuilt"and #log==4,"reset writes nothing")
		assert(string.find(said[#said],"/freshsave",1,true),"reset points at /freshsave")
		H.release(h)
	end)
	test("refuses while a reveal is open, and a malformed rack is never written over",function()
		local db,c,h,H=starter()
		H.release(h);later(db,c)
		db.player_1.hatching.rack={v=1,paint={owned="broken"}}
		h,H=open(new,db,c);assert(h.status=="Ready")
		local before=copy(db.player_1.hatching)
		assert(select(2,H.betaUnlockAll(h,BETA))=="RackBroken")
		assert(same(db.player_1.hatching,before))
		H.release(h);later(db,c)
		db.player_1.hatching.rack=nil
		db.player_1.hatching.lastHatch={id="tu-open",petId="pip",duplicate=true,family="pip",mastery=0,rare=false}
		h,H=open(new,db,c);assert(h.status=="Ready")
		assert(select(2,H.betaUnlockAll(h,BETA))=="RevealPending")
		H.release(h)
	end)

	test("rollback: v1203 loads the unlocked save, writes over it three ways and keeps every field; this build loads it back",function()
		local db,c=grantsEverything(BETA,"rollback")
		local saved=copy(db.player_1.hatching)
		local o,OH=open(old,db,c)
		assert(o.status=="Ready","v1203 loads it: "..tostring(o.status))
		assert(o.state.nectar==saved.nectar)
		assert(OH.grantPurchase(o,"tu-fund",3,false),"v1203 saves a purchase over it")
		assert(OH.coachMark(o,2^4),"v1203 saves a coach card over it")
		assert(OH.equipWearable(o,"tu-v1203","pip","Hat",false)~=nil,"v1203's wardrobe answers")
		OH.release(o);later(db,c)
		local after=db.player_1.hatching
		local V1203_WRITES={nectar=true,revision=true,epoch=true,lease=true,purchases=true,operationSeq=true,coachMask=true,
			lastPurchase=true,petWearables=true,pending=true,lastOperation=true,operations=true}
		for key,value in pairs(saved)do
			if not V1203_WRITES[key]then assert(same(after[key],value),"v1203 keeps "..tostring(key))end
		end
		for pet,row in pairs(saved.petWearables)do assert(same(after.petWearables[pet].owned,row.owned),"v1203 keeps "..pet.."'s closet")end
		assert(after.petWearables.blip.equipped.Back=="angelwings","v1203 keeps the Bunny's wings on")
		assert(after.nectar==saved.nectar+3)
		local back,BH=open(new,db,c)
		assert(back.status=="Ready","this build loads it back: "..tostring(back.status))
		assert(BH.valid(back.state))
		local cover=Unlock.coverage(back.state)
		for key,pair in pairs(cover)do assert(pair[1]==pair[2],"still everything after v1203: "..key)end
		BH.release(back)
	end)

	return {passed=#cases,cases=cases}
end
