-- Live release (2026-11-30, LIVE-RELEASE-PLAN step 4): existing live players never meet the new course. A save written by
-- hotfix/v1203 (what live runs today: the Bear, rounds played, coach cards, no teachMask, no gifts, no welcomeGift) loads
-- on this build graduated (`done`, `needs`, `deckTour`) whether OnboardConfig has loaded yet or not, with `order3` on: no
-- course, no gift chain, no deck tour, no +5 card, and `gifts` / `welcomeGift` are never written. A save that quit before
-- the Welcome round (no pet yet) still gets the whole course. Offline only (scripts/run_dash_server_specs.py), where
-- `offline.v1203` is the hotfix/v1203 tree; the same shape is also built by hand, so the rule is checked without it too.
return function(_,offline)
	local new,old=offline.new,offline.v1203
	assert(old,"the runner bundles hotfix/v1203 as offline.v1203")
	local H=new.require(new.server.HatchProgress)
	local Teach=new.require(new.shared.TeachMarks)
	local Onboard=new.require(new.shared.Onboard)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local function open(tree,db,c)
		local TH=tree.require(tree.server.HatchProgress)
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "es"..c.serial end,random=function()return .37 end,wait=function()end,
			update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		return TH.load(1,{},adapter),TH
	end
	local function later(db,c)c.now+=200;db.player_1.hatching.lease.expiresAt=0 end

	-- The config's two states for this spec: loaded (every Onboard part on, `order3` and `teach` among them) and not loaded
	-- yet (every part off: OnboardConfig holds false until its first ConfigService answer).
	local LOADED={flags={OnboardingV3=true},studio=true}
	local NOT_LOADED={flags={OnboardingV3=true},studio=true}
	for _,feature in ipairs(Onboard.Features)do NOT_LOADED[feature]=false end
	local function loaded(on)Onboard.inject(if on then LOADED else NOT_LOADED)end

	-- A live (v1203) save: the Bear acked, coach cards, a purchase, then rounds and wins as a live player's.
	local COACH=2^0+2^1+2^3
	local function liveSave(rounds)
		local db,c={},{now=1700000000,serial=0}
		local o,OH=open(old,db,c)
		assert(o.status=="Ready","v1203 loads a new save")
		if rounds~=nil then
			assert(OH.grantStarter(o),"v1203 grants the Bear")
			assert(OH.command(o,"ack",o.state.lastHatch.id,o.state.revision))
			assert(OH.coachMark(o,COACH),"v1203 saves coach cards")
			assert(OH.grantPurchase(o,"v1203-fund",3,false))
		end
		OH.release(o);later(db,c)
		local saved=db.player_1.hatching
		if rounds~=nil then
			saved.stats=saved.stats or {}
			saved.stats.rounds=rounds;saved.totalWins=math.max(saved.totalWins or 0,math.min(rounds,4))
		end
		return db,c
	end
	-- The same shape by hand (no old tree): this build's save with the Bear, then every newer field taken off.
	local function handSave(rounds)
		local db,c={},{now=1700000000,serial=0}
		loaded(false)
		local h=open(new,db,c)
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		H.release(h);later(db,c)
		local saved=db.player_1.hatching
		saved.teachMask,saved.teachParked,saved.gifts,saved.welcomeGift=nil,nil,nil,nil
		saved.coachMask=COACH
		saved.stats=saved.stats or {};saved.stats.rounds=rounds;saved.totalWins=math.min(rounds,4)
		return db,c
	end
	local function noNewFields(db,label)
		local saved=db.player_1.hatching
		assert(saved.gifts==nil,label..": gifts never written")
		assert(saved.welcomeGift==nil,label..": welcomeGift never written")
	end
	-- What the client reads to start the course, the chain, the tour and the +5 card, all closed.
	local function graduated(h,label,rounds)
		local m=h.state.teachMask
		assert(Teach.has(m,"done")and Teach.has(m,"needs"),label..": done and needs")
		assert(Teach.has(m,"deckTour")==(rounds>=1),label..": the deck tour iff a round was played")
		local public=H.public(h)
		assert(Teach.has(public.teachMask,"done")and Teach.has(public.teachMask,"needs"),label..": the client reads graduated")
		if Onboard.on("gifts")then
			assert(public.gifts and public.gifts.owed==false and public.gifts.ready==nil,label..": no gift chain")
		else assert(public.gifts==nil,label..": no gifts key while the switch is off")end
		assert(public.welcomeGift==nil,label..": no +5 card owed")
		local ok,why=H.welcomeGift(h,{nest=true,ended=true,order3=true})
		assert(ok==false and why=="NotOwed",label..": the +5 card refused, "..tostring(why))
		local gok,gwhy=H.giftEgg(h,"toy",{nest=true})
		assert(gok==false,label..": no free gift egg, "..tostring(gwhy))
		local sok,swhy=H.grantStarter(h,true,true)
		assert(sok==true and swhy=="AlreadyOwned",label..": the Bear's grant never marks an owned save")
		assert(h.state.gifts==nil and h.state.welcomeGift==nil,label..": nothing marked in memory")
	end

	for _,source in ipairs({{"a v1203-written save",liveSave},{"the same shape by hand",handSave}})do
		local label,make=source[1],source[2]
		for _,on in ipairs({false,true})do
			local when=if on then "config loaded" else "config not loaded"
			test(label..", "..when..": graduated at load, no course, chain, tour or +5 card; gifts and welcomeGift never written",function()
				local db,c=make(6)
				loaded(on)
				assert(Onboard.on("order3")==on and Onboard.on("teach")==on,"the switches as named")
				local h=open(new,db,c)
				assert(h.status=="Ready",tostring(h.status))
				graduated(h,label.." ("..when..")",6)
				assert(h.state.coachMask==COACH,"the coach cards kept")
				H.release(h);later(db,c)
				noNewFields(db,label)
				-- the config loads afterwards (the window closes): a rejoin is still graduated, nothing marked
				loaded(true)
				local again=open(new,db,c)
				assert(again.status=="Ready")
				graduated(again,label.." (rejoin, config loaded)",6)
				H.release(again);later(db,c)
				noNewFields(db,label.." (rejoin)")
				Onboard.inject(nil)
			end)
		end
	end

	test("a live save with the Bear but no round saved: done and needs, no deck tour bit (done alone closes the tour)",function()
		for _,on in ipairs({false,true})do
			local db,c=liveSave(0)
			loaded(on)
			local h=open(new,db,c)
			graduated(h,"no rounds",0)
			H.release(h);later(db,c);noNewFields(db,"no rounds")
		end
		Onboard.inject(nil)
	end)

	test("a save that quit before the Welcome round (no pet): the full course, the gift chain and the +5 card",function()
		local db,c=liveSave(nil)
		assert(db.player_1.hatching.inventoryMask==0,"no pet yet")
		-- the config not loaded: nothing graduates it either
		loaded(false)
		local early=open(new,db,c)
		assert(not Teach.has(early.state.teachMask,"done"),"not graduated while the config is not loaded")
		H.release(early);later(db,c)
		loaded(true)
		local h=open(new,db,c)
		assert(h.status=="Ready"and not Teach.has(h.state.teachMask,"done")and not Teach.has(h.state.teachMask,"needs"),"in the course")
		assert(Teach.existingSave(h.state)==0)
		assert(H.grantStarter(h,Onboard.on("allset2"),Onboard.on("gifts")),"the Welcome round's Bear")
		assert(h.state.welcomeGift==0 and type(h.state.gifts)=="table","owed the +5 card and the chain")
		local public=H.public(h)
		assert(public.gifts.owed==true and public.welcomeGift==0,"the client sees both owed")
		assert(not Teach.has(public.teachMask,"done")and not Teach.has(public.teachMask,"deckTour"),"the course and the tour ahead")
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		H.release(h);later(db,c)
		-- and its next load leaves it in the course (it owns the Bear, but it is owed the chain and the +5 card)
		local again=open(new,db,c)
		assert(not Teach.has(again.state.teachMask,"done"),"still in the course on rejoin")
		H.release(again)
		Onboard.inject(nil)
	end)

	test("the pure rule: owned pet, no gifts, no welcomeGift; malformed or partial saves add nothing or only what is true",function()
		local done=Teach.doneBits()
		assert(Teach.existingSave({inventoryMask=1})==done)
		assert(Teach.existingSave({inventoryMask=1,stats={rounds=1}})==Teach.with(done,"deckTour"))
		assert(Teach.existingSave({inventoryMask=1,gifts={v=1}})==0,"owed the chain")
		assert(Teach.existingSave({inventoryMask=1,welcomeGift=0})==0,"owed the +5 card")
		assert(Teach.existingSave({inventoryMask=1,welcomeGift=5})==0,"paid it: the backfill's own rules")
		assert(Teach.existingSave(nil)==0)
		for _,bad in ipairs({5,"x",{},{inventoryMask=0},{inventoryMask=-1},{inventoryMask="3"},{inventoryMask=0/0}})do
			assert(Teach.existingSave(bad)==0,"no pet: "..tostring(bad))
		end
		assert(Teach.existingSave({inventoryMask=1,stats="junk"})==done,"junk stats: no tour bit, no error")
	end)

	return {passed=#cases,cases=cases}
end
