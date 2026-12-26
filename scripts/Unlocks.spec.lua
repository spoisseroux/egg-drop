-- A simpler start (artifacts/pals-2026-12-26/PLAN.md Part 2 and its architect review; Shared.Unlocks, Onboard `unlocks`):
--   * the switch (off by default, on in the beta) and the server-only `allOpen` bit
--   * the table, the score (rounds + 3 x stamps), crossed, and what counts as owed and used
--   * everything open with the switch off, no snapshot, an older server's snapshot, a save not Ready, or `allOpen`
--   * the real snapshot (HatchProgress.public) of a new save hides exactly the eight, and its field names are the ones read
--   * existing: which stored saves are an existing player's
-- What the screens do with it, and that no onboarding step points at something hidden: UnlockClient.spec.
-- Usage (Server): require(ServerScriptService.Server.ZZSpecs.Unlocks)(ServerScriptService.Server)
return function(server)
	local H=require(server.HatchProgress)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Unlocks=require(Shared.Unlocks)
	local Teach=require(Shared.TeachMarks)
	local Coach=require(Shared.CoachMarks)
	local Onboard=require(Shared.Onboard)
	local Places=require(Shared.Places)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local on={on=true,order3=true,stampCard=true}
	local done=Teach.with(0,"done")
	-- A new player's snapshot, past the course, today's stamp taken. over: fields to set.
	local function snap(over)
		local s={status="Ready",unlocksAll=false,stats={rounds=0},stamps=1,dailyAvailable=false,coachMask=0,teachMask=done}
		for k,v in pairs(over or {})do s[k]=v end
		return s
	end
	local function openIds(state,ctx)
		local out={}
		for _,id in ipairs(Unlocks.Order)do if Unlocks.open(id,state,ctx or on)then table.insert(out,id)end end
		return table.concat(out,",")
	end
	local All="quests,park,looks,style,finds,dash,book,stats"

	test("the switch: appended, off by default, on in the beta; the bit is 27 and only the server's",function()
		assert(table.find(Onboard.Features,"unlocks")and Onboard.key("unlocks")=="onboard_unlocks"and Onboard.attribute("unlocks")=="Onboard_unlocks")
		assert(Onboard.Defaults.unlocks==false and Onboard.BetaDefaults.unlocks==true)
		assert(Onboard.resolve(nil,nil,true,"unlocks",false)==false and Onboard.resolve(nil,nil,true,"unlocks",true)==true)
		assert(Onboard.resolve(false,nil,true,"unlocks",true)==false and Onboard.resolve(nil,true,true,"unlocks",false)==true)
		assert(Teach.Bits.allOpen==27 and Teach.validId("allOpen")==false and Teach.parse("allOpen")==nil)
	end)

	test("the table and the score",function()
		assert(#Unlocks.Order==8)
		local last=0
		for _,id in ipairs(Unlocks.Order)do assert(Unlocks.At[id]>last,id);last=Unlocks.At[id]end
		assert(Unlocks.score({stats={rounds=5},stamps=2})==11)
		assert(Unlocks.score(nil)==0 and Unlocks.score({})==0 and Unlocks.score({stats={rounds=0/0},stamps="3"})==0,"malformed reads 0")
		assert(openIds(snap())=="")
		assert(openIds(snap({stats={rounds=4}}))=="quests","4 + 3")
		assert(openIds(snap({stats={rounds=3}}))=="")
		assert(openIds(snap({stats={rounds=16}}))=="quests,park,looks,style")
		assert(openIds(snap({stats={rounds=28}}))==All)
		assert(Unlocks.open("nest",snap(),on)and Unlocks.open("deck",snap(),on),"an id it does not list is open")
	end)

	test("crossed: the ids between two scores, once",function()
		assert(table.concat(Unlocks.crossed(6,11),",")=="quests,park")
		assert(#Unlocks.crossed(7,10)==0 and #Unlocks.crossed(11,7)==0)
		assert(Unlocks.crossed(snap({stats={rounds=3}}),snap({stats={rounds=4}}))[1]=="quests")
	end)

	test("fail open: the switch off, no snapshot, an older server's, allOpen",function()
		assert(openIds(snap(),{on=false})==All and Unlocks.open("quests",snap(),nil))
		assert(openIds(nil)==All)
		local old=snap();old.unlocksAll=nil
		assert(openIds(old)==All,"no `unlocksAll` key: a server before this build")
		assert(openIds(snap({unlocksAll=true}))==All)
		assert(openIds(snap({teachMask=Teach.with(done,"allOpen")}))==All)
		assert(Unlocks.eggOpen("deck",snap(),{on=false})and Unlocks.eggOpen("deck",nil,on))
	end)

	test("quests: the second stamp, a claimable stamp only after the course, and a course that walks through it",function()
		assert(openIds(snap({stamps=2}))=="quests")
		assert(openIds(snap({dailyAvailable=true}))=="quests","day two: today's stamp waits there")
		assert(openIds(snap({teachMask=0,stamps=0,dailyAvailable=true}))=="","in the course the end card stamps")
		local walks={on=true,order3=true,stampCard=false}
		assert(openIds(snap({teachMask=0,stamps=0,dailyAvailable=true}),walks)=="quests","the stamp lesson goes Menu, Quests")
		assert(openIds(snap({teachMask=0,stamps=0}),walks)=="quests","the whole way, whatever the day says")
		assert(openIds(snap(),walks)=="","graduated: the score again")
		assert(openIds(snap({teachMask=0,stamps=0}),{on=true,order3=false,stampCard=false})=="")
		assert(openIds(snap({coachMask=Coach.with(0,"quests")}))=="quests")
	end)

	test("used: been there, or something from there; starters never count",function()
		local function coach(id)return snap({coachMask=Coach.with(0,id)})end
		assert(openIds(coach("park"))=="park"and openIds(coach("needPark"))=="park"and openIds(snap({stats={rounds=0,fetches=1}}))=="park")
		assert(openIds(coach("tipPark"))==""and openIds(coach("tipStyle"))=="","a label tip is not a visit")
		assert(openIds(coach("style"))=="style"and openIds(coach("book"))=="book")
		assert(openIds(coach("findsIntro"))=="finds"and openIds(snap({finds={count=1}}))=="finds"and openIds(snap({finds={count=0}}))=="")
		assert(openIds(coach("dashSeen"))=="dash"and openIds(snap({dash={ribbons={gold=1}}}))=="dash"and openIds(snap({dash={ribbons={gold=0}}}))=="")
		assert(openIds(snap({rack={paint={owned={rose=true}}}}))=="looks"and openIds(snap({rack={paint={mats={glossy=true}}}}))=="looks")
		assert(openIds(snap({rack={paint={owned={},mats={},worn={}}}}))=="")
		assert(openIds(snap({hueInventory={rose=1}}))=="looks"and openIds(snap({hueInventory={rose=0}}))=="")
		assert(openIds(snap({teachMask=Teach.with(done,"dress")}))=="looks")
		assert(openIds(snap({ballThemes={owned={"smileys","marbles"}}}))=="","the two starter ball themes")
		assert(openIds(snap({faceplates={"sherbet"}}))=="","a starter plate")
		assert(openIds(snap({faceplates={"a_later_build"}}))=="style"and openIds(snap({ballThemes={owned={"smileys","a_later_build"}}}))=="style")
		assert(openIds(snap({statEgg={pouch={{id=1}}}}))=="stats"and openIds(snap({statEgg={pouch={}}}))=="")
		assert(openIds(snap({names={owned={"biscuit","puddle"},petNames={}}}))=="","the starter name pieces")
		assert(openIds(snap({names={last={kind="egg",piece="moon"}}}))=="stats"and openIds(snap({names={petNames={pip={"biscuit"}}}}))=="stats")
	end)

	test("eggs: with their side system, or alone while something waits on the tile",function()
		for _,egg in ipairs({"pal","outfit","toy","toycolour","a_later_egg"})do assert(Unlocks.eggOpen(egg,snap(),on),egg.." from minute one")end
		for _,egg in ipairs({"paint","look","deck","stat","name"})do assert(not Unlocks.eggOpen(egg,snap(),on),egg.." hidden")end
		assert(Unlocks.eggOpen("deck",snap({stats={rounds=16}}),on))
		for _,waiting in ipairs({{dailyEgg={banked=1}},{days={eggs={paint=1}}},{gifts={ready="paint"}}})do
			assert(Unlocks.eggOpen("paint",snap(waiting),on)and Unlocks.eggOpen("look",snap(waiting),on)and openIds(snap(waiting))=="","the tile, not Customize")
		end
		assert(Unlocks.eggOpen("stat",snap({gifts={ready="snack"}}),on)and Unlocks.eggOpen("stat",snap({statEgg={free=1}}),on))
		assert(not Unlocks.eggOpen("name",snap({statEgg={free=1}}),on))
	end)

	test("a pal counts like any pet: its owner is a player, an old one's save opens everything, and it opens nothing by itself",function()
		local Eggs=require(Shared.EggCatalog)
		for _,pal in ipairs({"puddle","wick","orbit","bloom_pip","foxfire_wick","eclipse_orbit"})do
			local mask=Eggs.bit(pal);assert(mask>0,pal)
			assert(Unlocks.existing({inventoryMask=mask,build=20261223})and not Unlocks.existing({inventoryMask=mask,build=Unlocks.SinceBuild}),pal)
			assert(openIds(snap({inventoryMask=bit32.bor(Eggs.bit("pip"),mask)}))=="",pal)
		end
	end)
	test("server helpers: whose save opens everything",function()
		assert(Unlocks.existing({inventoryMask=1})and Unlocks.existing({inventoryMask=1,build=20261223})and Unlocks.existing({inventoryMask=1,build="?"}))
		assert(not Unlocks.existing({inventoryMask=1,build=Unlocks.SinceBuild}))
		assert(not Unlocks.existing({inventoryMask=0})and not Unlocks.existing({})and not Unlocks.existing(nil),"no pet: a new player")
		assert(Unlocks.allFor("Loading",nil)and Unlocks.allFor("SessionLost",{})and Unlocks.allFor("Temporary",{})and Unlocks.allFor("Ready",nil))
		assert(Unlocks.allFor("Ready",{})==false and Unlocks.allFor("Retrying",{teachMask=done})==false)
		assert(Unlocks.allFor("Ready",{teachMask=Teach.with(0,"allOpen")}))
	end)

	test("the real snapshot: a new save with its Bear hides the eight; its fields are the ones read here",function()
		Onboard.inject({flags={OnboardingV3=true},studio=true,unlocks=true,stampcard=true})
		local ok,why=pcall(function()
			local db,serial={},0
			local adapter={now=function()return 1700000000 end,guid=function()serial+=1;return "un"..serial end,random=function()return .9 end,wait=function()end,
				update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
			local h=H.load(1,{},adapter);assert(h.status=="Ready")
			assert(H.grantStarter(h,false,true)and H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
			local s=H.public(h)
			assert(s.unlocksAll==false,"a new save is not an existing player's")
			assert(openIds(s)=="","nothing early on a new save: "..openIds(s))
			for _,egg in ipairs({"paint","look","deck","stat","name"})do assert(not Unlocks.eggOpen(egg,s,on),egg)end
			assert(type(s.stats.rounds)=="number"and type(s.stamps)=="number"and type(s.dailyAvailable)=="boolean"and type(s.coachMask)=="number")
			assert(type(s.playDate)=="table"and type(s.playDate.count)=="number"and type(s.hueInventory)=="table"and type(s.finishInventory)=="table")
			assert(type(s.faceplates)=="table"and type(s.ballThemes.owned)=="table"and type(s.statEgg.pouch)=="table"and type(s.statEgg.free)=="number")
			assert(type(s.names.owned)=="table"and #s.names.owned>=6 and type(s.names.petNames)=="table"and s.names.last==nil)
		end)
		Onboard.inject(nil)
		assert(ok,why)
	end)
	test("live can only turn it on with both build numbers raised, or players who joined in between lose menus",function()
		-- 20261226 is the build that brought `allOpen`. Live runs it with the switch off, so its new saves carry that stamp and
		-- no bit. The publish that makes `unlocks` live's default (or a config key that turns it on) needs a newer SinceBuild.
		if Onboard.Defaults.unlocks==true then assert(Unlocks.SinceBuild>20261226,"raise Unlocks.SinceBuild to this publish's date")end
		-- the code refuses the config key itself until then (Onboard.refused); the beta, Studio and an owner's override do not
		-- ask; every other switch follows its key
		local raised=Unlocks.SinceBuild>20261226
		assert(Onboard.UnlocksFrom==20261226)
		assert(Onboard.resolve(true,nil,true,"unlocks",false)==raised,"live: onboard_unlocks=true is refused")
		assert(Onboard.resolve(true,nil,true,"unlocks",true)and Onboard.resolve(nil,nil,true,"unlocks",true)and not Onboard.resolve(false,nil,true,"unlocks",true))
		assert(Onboard.resolve(nil,true,true,"unlocks",false)and not Onboard.resolve(true,false,true,"unlocks",true),"the owner's override")
		assert(Onboard.resolve(true,nil,true,"stampcard",false)and Onboard.resolve(true,nil,true,nil,false))
		assert(Onboard.refused("unlocks",false,20261226)and not Onboard.refused("unlocks",false,20261227)and not Onboard.refused("unlocks",true,20261226))
		assert(Onboard.beta(Places.Beta,false)and Onboard.beta(Places.Live,true)and not Onboard.beta(Places.Live,false),"which places those are")
		assert(H.Build>=Unlocks.SinceBuild,"raise HatchProgress.Build too")
	end)
	return{passed=#cases,cases=cases}
end
