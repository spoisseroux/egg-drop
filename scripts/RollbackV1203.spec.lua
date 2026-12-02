-- Live release (2026-11-30, LIVE-RELEASE-PLAN step 5): a rollback to hotfix/v1203 (what live runs today) never loses
-- what this build saves. Offline only (scripts/run_dash_server_specs.py), where `offline.v1203` is that tree.
-- HatchProgress: one save written by this build's own requests with every new field at once (the rack with outfit, toy
-- colour, deck and paint eggs, paint and finish worn, the gift chain and its outfit, welcomeGift paid, teachMask and
-- teachParked, toyUnlocks, a Customization Egg's lookFound and charm, paintPots, the Garden Dash, Names Egg receipts
-- (pool 4, a duplicate, the rarities), fruit boosts, the fresh keys, Angel Wings). v1203's valid() and acquire load it,
-- v1203 writes over it (a purchase, a coach card, a wardrobe equip) and every field it does not know is kept exactly;
-- this build loads it back. PlayerProgress: v1203's flush keeps the `deckJuice` setting (and its stamp and writer).
return function(_,offline)
	local new,old=offline.new,offline.v1203
	assert(old,"the runner bundles hotfix/v1203 as offline.v1203")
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
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "rb"..c.serial end,
			random=function()return c.unit or .37 end,wait=function()end,
			update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		local h=TH.load(1,{},adapter);h.restricted=false
		return h,TH
	end
	local function later(db,c)c.now+=200;db.player_1.hatching.lease.expiresAt=0 end

	-- Every switch on: Onboard (teach among them), every DailyRack part, the Dash.
	local Onboard=new.require(new.shared.Onboard)
	local Rack=new.require(new.shared.DailyRack)
	local Dash=new.require(new.shared.Dash)
	local function switches(on,colours)
		if not on then Onboard.inject(nil);Rack.inject(nil);Dash.inject(nil);return end
		-- order3 off: the outfit gift opens at the tuck (the saved nest), as RackCrossVersion has it
		assert(Onboard.inject({flags={OnboardingV3=true},studio=true,order3=false}))
		local env={flags={DailyRack=true},studio=true}
		for feature in pairs(Rack.Attributes)do env[feature]=true end
		-- the daily Toy Egg off: it replaces the Toy Colour Egg and the plain toy buy (both are bought here)
		env.toydaily=false
		if colours==false then env.colours=false;env.lookdaily=false end
		assert(Rack.inject(env))
		assert(Dash.inject({flags={GardenDash=true},studio=true,race=true,prizes=true}))
	end

	-- The new fields this build writes (top level of `hatching`), each of which v1203 must keep exactly.
	local NEW={"rack","gifts","welcomeGift","teachMask","teachParked","toyUnlocks","lookFound","charmUnlocks","lookCharmMisses",
		"paintPots","dash","names","petNames","petBoosts","petWearables","faceplates","ballThemes","hueInventory","nest"}

	local function kitchenSink()
		local db,c={},{now=1795410000+3600,serial=0}
		switches(true)
		local h,H=open(new,db,c)
		assert(h.status=="Ready")
		assert(H.grantStarter(h,true,true)and h.state.welcomeGift==0 and h.state.gifts.v,"the Bear owed the chain and the +5 card")
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		H.release(h);later(db,c)
		local saved=db.player_1.hatching
		saved.nest={at=c.now,n=0,tucked=true,pet="pip"};saved.nectar=20000
		-- toys owned (RackCrossVersion slice 2's set), so the Toy Colour Egg has toys to dress; one more is bought below
		saved.toyUnlocks={ball=true,bone=true,sparkler=true,wobble_top=true,squeaky_carrot=true}
		-- a jar and a finish owned (PaintCrossVersion's), so the paint and finish worn below are owned
		saved.hueInventory={rose=2,tide=0,citrus=0,iris=0,reset=0};saved.finishInventory={gloss=1,matte=0,jelly=0}
		h,H=open(new,db,c);assert(h.status=="Ready","with the nest: "..tostring(h.status))
		local function okay(label,ok,why)assert(ok,label..": "..tostring(why))end
		-- a Customization Egg rolled to a charm (lookFound, charmUnlocks): the colour system closes that egg, so it is off for
		-- this one buy (a beta save from before rack_colours)
		switches(true,false)
		local LE=new.require(new.shared.LookEggCatalog)
		local LS=new.require(new.server.LookState)
		local Hue=new.require(new.shared.HueCatalog)
		local missing=LE.missing(h.state.charmUnlocks)
		local cumulative=0;c.unit=nil
		for _,row in ipairs(LE.odds(missing))do
			if not table.find(LE.JarOrder,row.id)then c.unit=(cumulative+row.percent/2)/100;break end -- the first charm row
			cumulative+=row.percent
		end
		local revision=h.state.revision
		local q={id=tostring(revision)..":look-rb",catalogVersion=Hue.CatalogVersion,poolVersion=LE.PoolVersion,price=LE.Price,selectionMode="random",
			missingCharms=missing,charmMisses=LS.misses(h.state)}
		h.lookAvailable=true -- HatchProgress's spec seam: the finish templates are an engine asset
		okay("look egg",H.hueCommand(h,"lookBuy",q,revision))
		h.lookAvailable=nil
		c.unit=nil
		-- the reveal is put away (hueStore), as the client does after the card
		assert(h.state.pendingHueResult,"the look egg's reveal is pending")
		revision=h.state.revision
		okay("look stored",H.hueCommand(h,"hueStore",{id=tostring(revision)..":store-rb",catalogVersion=Hue.CatalogVersion,resultId=h.state.pendingHueResult.id},revision))
		switches(true)
		-- the coach and teach bits, the course's parked lessons, graduation and the +5 card paid (the course ended)
		local Teach=new.require(new.shared.TeachMarks)
		okay("coach",H.coachMark(h,2^2,Teach.with(Teach.with(0,"deckTour"),"stampBook"),2^6))
		okay("graduate",H.coachMark(h,0,Teach.doneBits(),0))
		okay("+5 card",H.welcomeGift(h,{nest=true,ended=true,order3=true}))
		-- the gift chain's outfit, then every daily rack egg
		okay("outfit gift",H.giftEgg(h,"outfit",{nest=true}))
		local function rack(egg,i,equip)
			local r=H.public(h).rack
			local view=if egg=="outfit"then {price=r.price,mode=r.mode,poolKey=r.pets.pip.poolKey}
				elseif egg=="toycolour"then r.toy elseif egg=="deck"then r.deck else r.paint
			local ok,why,record=H.rackEgg(h,egg,{requestId="rb-"..egg..i,petId="pip",day=r.day,price=view.price,mode=view.mode,poolKey=view.poolKey,equip=equip})
			okay("rack "..egg,ok,why);return record
		end
		rack("outfit",1,true);rack("outfit",2,false);rack("toycolour",1,true);rack("deck",1);rack("paint",1);rack("paint",2)
		-- paint and finish worn
		okay("paint worn",H.paintWear(h,"rb-w1","pip","main","rose"))
		okay("finish worn",H.paintWear(h,"rb-w2","pip","mat","gloss"))
		-- a paint pot
		revision=h.state.revision
		okay("pot",H.potCommand(h,"potBuy",{id=tostring(revision)..":pot-rb",itemId="iris",price=15},revision))
		-- a toy (toyUnlocks), FreshCrossVersion's buy
		local Toys=new.require(new.shared.ToyCatalog)
		revision=h.state.revision
		okay("toy",H.toyCommand(h,"toyBuy",{id=revision..":toy-rb",catalogVersion=Toys.CatalogVersion,poolVersion=Toys.PoolVersion,eligible=Toys.remaining(h.state.toyUnlocks)},revision))
		-- the Garden Dash
		local RACE={kind="race",mode="fun",place=2,us=35000000,inputs=9,seed=1,prize=true}
		for i=1,2 do okay("dash",H.dashResults(h,"rb-dash"..i,{RACE}))end
		-- Names Egg receipts: the same roll twice is a duplicate
		for i=1,3 do
			local ok,why=H.nameEggBuy(h,"rb-name"..i,H.public(h).names.quoteKey)
			okay("names egg "..i,ok,why)
		end
		-- a fruit boost
		okay("fruit",H.fruitClaim(h,"rb-fruit","pip","speed"))
		H.release(h);later(db,c)
		-- Angel Wings owned and worn (the rotation's new wearable), beside what the eggs gave
		saved=db.player_1.hatching
		table.insert(saved.petWearables.pip.owned,"angelwings");saved.petWearables.pip.equipped.Back="angelwings"
		-- this build loads its own save (the hand-placed wings too) and leaves it as it is
		local check=open(new,db,c);assert(check.status=="Ready","this build loads the kitchen sink: "..tostring(check.status))
		new.require(new.server.HatchProgress).release(check);later(db,c)
		switches(false)
		return db,c
	end

	test("v1203 loads a save with every new field, writes over it three ways and keeps each field exactly; this build loads it back",function()
		local db,c=kitchenSink()
		local saved=copy(db.player_1.hatching)
		-- every field is really there, with the shapes the brief names
		for _,key in ipairs({"rack","gifts","welcomeGift","teachMask","teachParked","toyUnlocks","lookFound","paintPots","dash","names","petWearables"})do
			assert(saved[key]~=nil,"the kitchen sink holds "..key)
		end
		assert(saved.welcomeGift==5 and saved.gifts.outfit and saved.rack.paint and saved.rack.toy,"the +5 card paid, the outfit gift, paint and toy colours")
		assert(type(saved.rack.paint.worn)=="table"and saved.rack.paint.worn.pip and saved.rack.paint.worn.pip.main=="rose"and saved.rack.paint.worn.pip.mat=="gloss","paint and finish worn")
		local receipts=saved.names.receipts or saved.names.r
		assert(type(receipts)=="table"and #receipts>=3,"three Names Egg receipts")
		-- pool 4: the receipt's digest is "name:" .. the quote key, whose first field is NameCatalog.PoolVersion
		assert(new.require(new.shared.NameCatalog).PoolVersion==4,"the Names Egg pool is version 4")
		local dup,rarity=false,true
		for _,r in ipairs(receipts)do
			assert(string.sub(tostring(r.digest),1,7)=="name:4|","a pool 4 receipt: "..tostring(r.digest))
			if r.dup==true then dup=true end
			if type(r.rarity)~="string"then rarity=false end
		end
		assert(dup,"a duplicate receipt")
		assert(rarity,"every receipt carries its rarity")
		assert(table.find(saved.petWearables.pip.owned,"angelwings"))
		local o,OH=open(old,db,c)
		assert(o.status=="Ready","v1203 loads it: "..tostring(o.status))
		assert(o.state.nectar==saved.nectar,"v1203 keeps the Stars")
		assert(OH.grantPurchase(o,"rb-fund",3,false),"v1203 saves a purchase over it")
		assert(OH.coachMark(o,2^4),"v1203 saves a coach card over it")
		local wore=OH.equipWearable(o,"rb-eq","pip","Hat",false)
		assert(wore~=nil,"v1203's wardrobe answers")
		OH.release(o);later(db,c)
		local after=db.player_1.hatching
		for _,key in ipairs(NEW)do
			if key~="petWearables"then assert(same(after[key],saved[key]),"v1203 keeps "..key)end
		end
		-- the wardrobe: v1203 may take the hat off (its own write), and keeps everything else in the closet
		assert(same(after.petWearables.pip.owned,saved.petWearables.pip.owned),"v1203 keeps every owned item, the new ones too")
		assert(after.petWearables.pip.equipped.Back=="angelwings","v1203 keeps Angel Wings worn")
		-- every other field this build wrote and v1203 does not write is kept too
		local V1203_WRITES={nectar=true,revision=true,epoch=true,lease=true,purchases=true,operationSeq=true,coachMask=true,
			lastPurchase=true,petWearables=true,pending=true,lastOperation=true,operations=true}
		for key,value in pairs(saved)do
			if not V1203_WRITES[key]then assert(same(after[key],value),"v1203 keeps "..tostring(key))end
		end
		assert(after.nectar==saved.nectar+3)
		switches(true)
		local back,BH=open(new,db,c)
		assert(back.status=="Ready","this build loads it back: "..tostring(back.status))
		local Teach=new.require(new.shared.TeachMarks)
		assert(Teach.has(back.state.teachMask,"done")and back.state.welcomeGift==5 and back.state.nectar==saved.nectar+3)
		BH.release(back)
		switches(false)
	end)

	-- Weekly Daily egg (code review 3): v1203 keeps deckDailyWeek and deckDailyEggs through its own writes, written by this
	-- build's own award (the 5th Daily banking an egg), and a malformed pair too, untouched; this build reads them back.
	test("v1203 keeps the weekly Daily egg's fields (good and malformed) through its own writes",function()
		local DailyContracts=new.require(new.shared.DailyContracts)
		local Q=new.require(new.shared.QuestRotation)
		for _,variant in ipairs({"good","malformed"})do
			local db,c={},{now=1795410000+3600,serial=0}
			local h,H=open(new,db,c)
			assert(H.grantStarter(h,false,false));assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
			H.release(h);later(db,c)
			local day=DailyContracts.dayOf(c.now)
			local saved=db.player_1.hatching
			if variant=="good"then
				saved.deckDailyWeek={week=tostring(Q.week(tonumber(day))),days=4,granted=false};saved.deckDailyEggs=1
				h,H=open(new,db,c)
				local s={family="pip",day=tostring(day),success=true,clean=false,score=900,chain=3,clears=0,drops=36,heat="medium",
					maxTier=5,goalsMet=2,templateId="bank_pair",merges=10,itemsUsed=0,daily=true}
				assert(H.award(h,h.state.lastAwardSeq+1,6,s,{}),"this build's award")
				assert(db.player_1.hatching.deckDailyEggs==2 and db.player_1.hatching.deckDailyWeek.granted==true,"the 5th Daily banked")
				H.release(h);later(db,c)
			else
				saved.deckDailyWeek={week={},days="x"};saved.deckDailyEggs="lots"
			end
			local before=copy(db.player_1.hatching)
			local o,OH=open(old,db,c)
			assert(o.status=="Ready","v1203 loads it ("..variant.."): "..tostring(o.status))
			assert(OH.grantPurchase(o,"rb-egg-"..variant,3,false),"v1203 saves a purchase over it")
			assert(OH.coachMark(o,2^4),"v1203 saves a coach card over it")
			OH.release(o);later(db,c)
			local after=db.player_1.hatching
			assert(after.nectar==before.nectar+3,"v1203's own writes landed")
			assert(same(after.deckDailyWeek,before.deckDailyWeek)and same(after.deckDailyEggs,before.deckDailyEggs),"v1203 keeps both ("..variant..")")
			local back,BH=open(new,db,c)
			assert(back.status=="Ready","this build loads it back ("..variant..")")
			local pub=BH.public(back).dailyEgg
			if variant=="good"then assert(pub.banked==2 and pub.days==5 and pub.granted==true)
			else assert(pub.banked==0 and pub.days==0,"malformed reads as nothing")end
			BH.release(back)
		end
	end)

	test("PlayerProgress: v1203's flush keeps deckJuice (and its stamp and writer); this build reads it back",function()
		-- PlayerProgress starts a 12 s flush loop at require; the mocks' task.wait never yields, so it is not started here.
		local spawn=task.spawn
		task.spawn=function()end
		local P=new.require(new.server.PlayerProgress)
		local OP=old.require(old.server.PlayerProgress)
		task.spawn=spawn
		local Store=new.require(new.server.ProgressStore)
		local OStore=old.require(old.server.ProgressStore)
		local Juice=new.require(new.shared.DeckJuiceCatalog)
		-- this build saves a deck juice choice
		local profile=P.fromRecord(1,nil,true)
		local choice={}
		for _,row in ipairs(Juice.Rows)do if choice[row.kind]==nil then choice[row.kind]=row.id end end
		assert(choice.pop and choice.trail and choice.start,"a choice for each kind")
		P.setSetting(profile,"deckJuice",choice)
		P.recordScore(profile,1234)
		assert(P.flushOnce(profile),"this build saves the profile")
		local record=Store:GetAsync(profile.key)
		assert(type(record)=="table"and same(record.deckJuice,choice)and record.deckJuiceAt and record.deckJuiceWriter,"saved with its stamp")
		-- the same record on v1203's store, which loads it, writes a better score and keeps the field
		OStore:UpdateAsync(profile.key,function()return copy(record)end)
		local oldProfile=OP.fromRecord(1,copy(record),true)
		assert(oldProfile.bestScore==1234)
		OP.recordScore(oldProfile,5678)
		assert(OP.flushOnce(oldProfile),"v1203 saves over it")
		local after=OStore:GetAsync(oldProfile.key)
		assert(after.bestScore==5678,"v1203's own write landed")
		assert(same(after.deckJuice,record.deckJuice)and after.deckJuiceAt==record.deckJuiceAt and after.deckJuiceWriter==record.deckJuiceWriter,"v1203 keeps deckJuice")
		-- and this build reads it back
		local back=P.fromRecord(1,copy(after),true)
		assert(same(back.deckJuice,Juice.decode(record.deckJuice)),"this build reads the choice back")
	end)

	return {passed=#cases,cases=cases}
end
