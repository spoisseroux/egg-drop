-- Retention slice 12a, the PalCard writer (artifacts/handoff-2026-12/PLAN-RETENTION.md "12a PalCard" row; Fable's brief
-- FABLE-BRIEFS-RETENTION 6 / 12a). Data only:
--   Switch   Alive `palcard`: appended last with its flag; an explicit `=false` default (live with no key is off), on in
--            the beta place and Studio (Alive.BetaDefaults); a key or override decides
--   Card     the shape (v, p, k, n, g, d, l; t only on the written copy), catalogue ids only (no free text), under 300
--            bytes for a real save, a worst case under MaxBytes
--   Writes   only while Ready; at most once a Gap and only on a change; the leave write after the release (released
--            only), ignoring the gap, skipped under the budget reserve; every SetAsync passes {userId} on key u_<id>
--   Errors   a throwing build, store, budget or switch never reaches the caller (and never the save)
--   Off      nothing built, no store or budget asked, no writes, read nil
--   Read     fails closed (off, junk, error, low budget) and caches
-- Offline: DASH_SPECS="PalCardServer" python scripts/run_dash_server_specs.py
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Alive=require(Shared.Alive)
	local Places=require(Shared.Places)
	local Flags=require(Shared.FeatureFlags)
	local Card=require(server.PalCard)
	local H=require(server.HatchProgress)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local START=1795410000+3600
	local function adapterFor(db,c)
		return {now=function()return c.now end,guid=function()c.serial+=1;return "pc_"..c.serial end,
			random=function()return .5 end,wait=function()end,
			update=function(key,transform)
				c.writes+=1
				local value=transform(copy(db[key]))
				if value then db[key]=copy(value)end
				return copy(value)
			end}
	end
	-- A real save that owns the Bear (pip), Ready.
	local function save()
		local db,c={},{now=START,serial=0,writes=0}
		local h=H.load(1,{},adapterFor(db,c));assert(h.status=="Ready","fixture "..tostring(h.status))
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		return h,db,c
	end
	-- The tracker's deps, every call counted.
	local function rig(over)
		local r={on=true,now=START,left={SetIncrementAsync=100,GetAsync=100},sets={},gets=0,stored={},warns={},opened=0,budgets=0,waits=0}
		r.store={
			SetAsync=function(_,key,value,userIds)
				if r.setFail then error("set boom")end
				table.insert(r.sets,{key=key,value=copy(value),userIds=copy(userIds)});r.stored[key]=copy(value)
			end,
			GetAsync=function(_,key)
				r.gets+=1
				if r.getFail then error("get boom")end
				return copy(r.stored[key])
			end}
		r.deps={on=function()return r.on end,store=function()r.opened+=1;return r.store end,
			budget=function(kind)r.budgets+=1;return r.left[kind]end,now=function()return r.now end,
			warn=function(t)table.insert(r.warns,t)end,spawn=function(fn)fn()end,wait=function()r.waits+=1 end}
		for k,v in pairs(over or {})do r.deps[k]=v end
		r.t=Card.new(r.deps)
		return r
	end
	local BASE={v=1,p="pip",k={a="original",b="default",f="standard"},d=3,l=6}
	local function cardWith(changes)local c=copy(BASE);for k,v in pairs(changes or {})do c[k]=v end;return function()return copy(c)end end

	local ok,problem=pcall(function()
		-- ── The switch ────────────────────────────────────────────────────────────────────────────────────────────────
		test("switch: palcard appended last with AlivePalCard, an explicit false default, on for the beta and Studio",function()
			assert(table.find(Alive.Features,"palcard")==table.find(Alive.Features,"guestmine")+1,"appended, nothing renumbered") -- (slice 14 appends `together` after it)
			assert(Flags.AlivePalCard==true)
			assert(Alive.ceiling("palcard",{AlivePalCard=true},Places.Live,false)==true,"the ceiling opens on live (its default keeps it off)")
			assert(Alive.ceiling("palcard",{},Places.Live,false)==false,"no flag, no ceiling")
			assert(Alive.Defaults.palcard==false,"explicit =false (a missing key resolves ON otherwise)")
			assert(Alive.BetaDefaults.palcard==true)
			assert(Alive.attribute("palcard")=="Alive_palcard"and Alive.key("palcard")=="alive_palcard")
		end)
		test("switch: no key is OFF on live, ON on the beta place and in Studio; a key or an override decides",function()
			local function at(place,studio,config,override)
				return Alive.resolve("palcard",config,override,Alive.ceiling("palcard",{AlivePalCard=true},place,studio),Alive.beta(place,studio))
			end
			assert(at(Places.Live,false)==false,"live, no key: off")
			assert(at(Places.Live,false,"junk")==false,"live, malformed: off")
			assert(at(Places.Beta,false)==true,"beta, no key: on")
			assert(at(Places.Live,true)==true,"Studio, no key: on")
			assert(at(Places.Live,false,true)==true,"a config true wins on live")
			assert(at(Places.Beta,false,false)==false,"a config false wins on the beta")
			assert(at(Places.Beta,false,nil,false)==false and at(Places.Live,false,nil,true)==true,"overrides win")
			assert(at(12345,false)==false,"another place: closed")
		end)
		test("switch: Card.on reads the published attribute",function()
			local was=workspace:GetAttribute(Alive.attribute("palcard"))
			workspace:SetAttribute(Alive.attribute("palcard"),true);assert(Card.on()==true)
			workspace:SetAttribute(Alive.attribute("palcard"),false);assert(Card.on()==false)
			workspace:SetAttribute(Alive.attribute("palcard"),was)
		end)

		-- ── The card ──────────────────────────────────────────────────────────────────────────────────────────────────
		test("card: a real save's card is v1, the pal's id, look, days and level; ids only; under 300 bytes",function()
			local h=save()
			h.state.petNames={pip={"biscuit","sprout"}}
			local card=Card.build(h.state,{companionId="pip"})
			assert(type(card)=="table"and Card.valid(card),"a card")
			assert(card.v==1 and card.p=="pip")
			assert(type(card.k)=="table"and type(card.k.a)=="string"and type(card.k.b)=="string"and type(card.k.f)=="string")
			assert(card.n and card.n[1]=="biscuit"and card.n[2]=="sprout","the name as NameCatalog piece ids")
			assert(type(card.l)=="number"and card.l>=0,"the total level")
			assert(card.t==nil,"the write time goes on the written copy only")
			local allowed={v=true,p=true,k=true,n=true,g=true,d=true,l=true}
			for key in pairs(card)do assert(allowed[key],"no other key: "..tostring(key))end
			for key in pairs(card.k)do assert(string.find("abxmfco",key,1,true),"look key "..key)end
			assert(Card.size(card)<300,"under 300 bytes: "..Card.size(card))
			-- the Days count and G2's stage when the save has them
			h.state.days={v=1,n=12,day="20000",paid=0,eggs={toy=0,paint=0}}
			local withDays=Card.build(h.state,{companionId="pip"},{body="original",secondary="default",finish="standard",grow=3})
			assert(withDays.d==12 and withDays.g==3,"days "..tostring(withDays.d).." stage "..tostring(withDays.g))
		end)
		test("card: no pal with you or not owned is no card; never Stars, the wallet or text",function()
			local h=save()
			assert(Card.build(h.state,{companionId=nil})==nil)
			assert(Card.build(h.state,{companionId="blip"})==nil,"not owned")
			assert(Card.build(nil,{companionId="pip"})==nil and Card.build(h.state,nil)==nil)
			-- a typed-looking value on the token or in the name is dropped, never written
			h.state.petNames={pip={"Hello there!"}}
			local card=Card.build(h.state,{companionId="pip"},{mainColour="my cool colour",body="original",secondary="default",
				charmVisible=true,charmShape="star",wearables={hat="party_hat",neck="bow tie"}})
			assert(card.n==nil,"a piece that is not a catalogue id is left out")
			assert(card.k.a=="original"and card.k.c=="star")
			assert(#card.k.o==1 and card.k.o[1]=="party_hat","only id-shaped outfit items")
			local text=Card.signature(card)
			assert(not string.find(text,"Hello",1,true)and not string.find(text,"cool",1,true))
			assert(card.nectar==nil and card.stars==nil)
		end)
		test("card: the worst case stays under MaxBytes (outfit capped at 4, names at 4, every id at 40)",function()
			local long=string.rep("x",40)
			local h=save()
			h.state.petNames={pip={long,string.rep("y",40),string.rep("z",40),string.rep("w",40)}}
			local wear={}
			for i=1,8 do wear["s"..i]=string.rep(string.char(96+i),40)end
			local card=Card.build(h.state,{companionId="pip"},{mainColour=long,secondaryColour=long,bodyMix=long,paintMat=long,finish=long,
				charmVisible=true,charmShape=long,wearables=wear,grow=5})
			assert(card and Card.size(card)<=Card.MaxBytes,"size "..tostring(card and Card.size(card)))
			assert(card.k.o==nil or #card.k.o<=Card.Outfit)
			assert(Card.valid(card))
		end)
		test("card: the change check ignores t and sees every field",function()
			local a=copy(BASE);local b=copy(BASE);b.t=123
			assert(Card.signature(a)==Card.signature(b))
			for _,change in ipairs({{p="puddle"},{d=4},{l=7},{g=2},{n={"biscuit"}},{k={a="rose",b="default",f="standard"}}})do
				local c=copy(BASE);for k,v in pairs(change)do c[k]=v end
				assert(Card.signature(c)~=Card.signature(a))
			end
		end)
		test("card: key u_<userId>; a bad id has none",function()
			assert(Card.key(123)=="u_123"and Card.key(4294967296)=="u_4294967296")
			assert(Card.key(-1)==nil and Card.key(0)==nil and Card.key(1.5)==nil and Card.key("123")==nil)
		end)

		-- ── Writes ────────────────────────────────────────────────────────────────────────────────────────────────────
		test("writes: SetAsync on u_<id> with {userId}; the written copy carries t",function()
			local r=rig()
			assert(r.t:note(77,true,cardWith())=="writing")
			assert(#r.sets==1 and r.sets[1].key=="u_77")
			assert(type(r.sets[1].userIds)=="table"and #r.sets[1].userIds==1 and r.sets[1].userIds[1]==77,"userIds = {userId}")
			assert(r.sets[1].value.t==START and r.sets[1].value.p=="pip")
			r.now+=1000
			assert(r.t:leave(77,true)=="same")
			r.t:note(78,true,cardWith());r.t.entries[78].card.d=9;r.t.entries[78].sig=Card.signature(r.t.entries[78].card)
			assert(r.t:leave(78,true)=="written")
			assert(r.sets[#r.sets].key=="u_78"and r.sets[#r.sets].userIds[1]==78,"the leave write passes {userId} too")
		end)
		test("writes: only on a change, and at most once a Gap",function()
			local r=rig()
			assert(r.t:note(5,true,cardWith())=="writing"and #r.sets==1)
			r.now+=10
			assert(r.t:note(5,true,cardWith())=="same","no change, no write")
			assert(r.t:note(5,true,cardWith({d=4}))=="gap","a change inside the gap waits")
			r.now+=Card.Gap-11
			assert(r.t:note(5,true,cardWith({d=4}))=="gap")
			r.now+=1
			assert(r.t:note(5,true,cardWith({d=4}))=="writing"and #r.sets==2 and r.sets[2].value.d==4)
			r.now+=Card.Gap*3
			assert(r.t:note(5,true,cardWith({d=4}))=="same"and #r.sets==2,"a quiet hour: no write")
			-- a session: join, one change, leave = 3 writes
			local s=rig()
			s.t:note(6,true,cardWith())
			for i=1,30 do s.now+=60;s.t:note(6,true,cardWith({l=6+math.floor(i/10)}))end
			s.t:note(6,true,cardWith({l=10}));assert(s.t:leave(6,true)=="written")
			assert(#s.sets<=9,"bounded by the gap: "..#s.sets)
			local q=rig()
			q.t:note(7,true,cardWith());q.now+=400;q.t:note(7,true,cardWith({l=7}));q.now+=100;q.t:note(7,true,cardWith({l=8}))
			assert(q.t:leave(7,true)=="written"and #q.sets==3,"join, one change, leave: "..#q.sets)
		end)
		test("writes: only while Ready (nothing built, nothing written otherwise)",function()
			local r=rig()
			local built=0
			local function build()built+=1;return copy(BASE)end
			assert(r.t:note(9,false,build)=="notReady"and r.t:note(9,nil,build)=="notReady")
			assert(built==0 and #r.sets==0 and r.opened==0)
			assert(r.t:leave(9,true)=="none","no card built while Ready: no leave write")
			assert(#r.sets==0)
			-- the hook's real gate: board.nursery.status == "Ready" and not closing
			local h=save()
			for _,status in ipairs({"Retrying","Unavailable","InvalidData","Locked","Released"})do
				h.status=status
				assert(r.t:note(10,h.status=="Ready",function()return Card.build(h.state,{companionId="pip"})end)=="notReady")
			end
			h.status="Ready"
			assert(r.t:note(10,h.status=="Ready",function()return Card.build(h.state,{companionId="pip"})end)=="writing")
		end)
		test("leave: after the release only; the gap does not apply; under the reserve it is skipped",function()
			local r=rig()
			r.t:note(11,true,cardWith());r.now+=5;r.t:note(11,true,cardWith({d=8}))
			assert(r.t:leave(11,false)=="notReleased"and #r.sets==1,"not released: no write")
			assert(r.t.entries[11]==nil,"the entry goes with the player")
			r.t:note(12,true,cardWith());r.now+=5;r.t:note(12,true,cardWith({d=8}))
			assert(r.t:leave(12,true)=="written"and #r.sets==3 and r.sets[3].value.d==8,"inside the gap, still written at leave")
			r.t:note(13,true,cardWith());r.now+=5;r.t:note(13,true,cardWith({d=8}))
			r.left.SetIncrementAsync=Card.Reserve-1
			assert(r.t:leave(13,true)=="budget"and #r.sets==4,"under the reserve: skipped")
			r.left.SetIncrementAsync=100
			-- a publish write is also held under the reserve (and tried again later)
			r.left.SetIncrementAsync=0
			assert(r.t:note(14,true,cardWith())=="budget"and #r.sets==4)
			r.left.SetIncrementAsync=100
			assert(r.t:note(14,true,cardWith())=="writing"and #r.sets==5)
			-- the init hook's released: the drain's ok AND "Released" (NoAcquiredLease is ok but released nothing)
			local h,db,c=save()
			local okR,reason=H.release(h)
			assert(okR==true and reason=="Released",tostring(reason))
		end)
		test("errors: a throwing build, store, budget or switch never reaches the caller",function()
			local r=rig()
			assert(r.t:note(20,true,function()error("build boom")end)=="none")
			r.setFail=true
			local okN,res=pcall(r.t.note,r.t,21,true,cardWith())
			assert(okN and res=="writing"and r.t.entries[21].flightSig==nil and r.t.entries[21].writtenSig==nil,"a failed write is not marked written")
			assert(#r.warns>=2,"logged")
			r.now+=Card.Gap
			local okL,why=pcall(r.t.leave,r.t,21,true)
			assert(okL and why=="failed")
			r.setFail=false
			local bad=rig({budget=function()error("budget boom")end})
			assert(bad.t:note(22,true,cardWith())=="budget"and #bad.sets==0,"an unreadable budget reads as none left")
			local off=rig({on=function()error("switch boom")end})
			assert(off.t:note(23,true,cardWith())=="off"and off.t:leave(23,true)=="off"and off.t:read(23)==nil)
			local spawnless=rig({spawn=function()error("spawn boom")end})
			assert(spawnless.t:note(24,true,cardWith())=="writing"and spawnless.t.entries[24].flightSig==nil)
			-- the save around it is untouched: a card failure next to a real release
			local h=save()
			local before=h.state.revision
			r.setFail=true
			pcall(r.t.note,r.t,25,h.status=="Ready",function()return Card.build(h.state,{companionId="pip"})end)
			local okR,reason=H.release(h)
			assert(okR and reason=="Released"and h.state.revision==before)
			r.setFail=false
		end)
		test("off: nothing built, no store or budget asked, no writes, read nil",function()
			local r=rig();r.on=false
			local built=0
			assert(r.t:note(30,true,function()built+=1;return copy(BASE)end)=="off")
			assert(r.t:leave(30,true)=="off"and r.t:read(30)==nil)
			assert(built==0 and r.opened==0 and r.budgets==0 and #r.sets==0 and r.gets==0)
			assert(string.find(r.t:describe(30),"off",1,true))
			-- the real deps open nothing while off (the attribute false)
			local was=workspace:GetAttribute(Alive.attribute("palcard"))
			workspace:SetAttribute(Alive.attribute("palcard"),false)
			assert(Card.read(30)==nil)
			assert(Card.shared():note(30,true,function()error("never built")end)=="off")
			assert(Card.shared():leave(30,true)=="off")
			workspace:SetAttribute(Alive.attribute("palcard"),was)
		end)

		-- ── Read ──────────────────────────────────────────────────────────────────────────────────────────────────────
		test("read: a stored card, cached; junk, a failed read, a low budget or a bad id is nil (fail closed)",function()
			local r=rig()
			r.t:note(40,true,cardWith())
			local got=r.t:read(40)
			assert(got and got.p=="pip"and got.t==START and r.gets==1)
			got.p="changed"
			assert(r.t:read(40).p=="pip"and r.gets==1,"cached, and a copy")
			r.now+=Card.CacheSeconds
			assert(r.t:read(40)and r.gets==2,"the cache runs out")
			r.stored.u_41={v=1,p="pip pip!"}
			assert(r.t:read(41)==nil,"junk: nil")
			r.stored.u_42={v="1",p="pip"}
			assert(r.t:read(42)==nil)
			r.stored.u_43="text"
			assert(r.t:read(43)==nil)
			assert(r.t:read(44)==nil,"missing: nil")
			local gets=r.gets
			assert(r.t:read(44)==nil and r.gets==gets,"a miss is cached too")
			r.getFail=true
			assert(r.t:read(45)==nil and #r.warns>0,"an error: nil, logged")
			r.getFail=false
			r.left.GetAsync=Card.ReadReserve-1
			gets=r.gets
			assert(r.t:read(46)==nil and r.gets==gets,"under the read reserve: nothing asked")
			assert(r.t:read(-5)==nil and r.t:read("x")==nil)
			-- a later version's extra key is fine
			r.left.GetAsync=100
			r.stored.u_47={v=2,p="pip",z="later"}
			assert(r.t:read(47)and r.t:read(47).z=="later")
		end)
		-- ── Code review (GO WITH CHANGES) ─────────────────────────────────────────────────────────────────────────────
		test("review 1: after shutdown() no card is written (leave or publish); the entry still goes",function()
			local r=rig()
			r.t:note(60,true,cardWith());r.now+=5;r.t:note(60,true,cardWith({d=9}))
			r.t:shutdown()
			assert(r.t:leave(60,true,0)=="shutdown"and #r.sets==1 and r.t.entries[60]==nil)
			assert(r.t:note(61,true,cardWith())=="shutdown"and #r.sets==1)
		end)
		test("review 2: the leave keeps one more of the Set budget per pending release",function()
			assert(Card.reserve(nil)==Card.Reserve and Card.reserve(0)==Card.Reserve and Card.reserve(-3)==Card.Reserve)
			assert(Card.reserve(5)==Card.Reserve+5 and Card.reserve(0/0)==Card.Reserve)
			local r=rig()
			r.left.SetIncrementAsync=Card.Reserve+2
			r.t:note(62,true,cardWith());r.now+=5;r.t:note(62,true,cardWith({d=9}))
			assert(r.t:leave(62,true,3)=="budget"and #r.sets==1,"3 pending: skipped")
			r.t:note(63,true,cardWith());r.now+=5;r.t:note(63,true,cardWith({d=9}))
			assert(r.t:leave(63,true,2)=="written","2 pending: written")
		end)
		test("review 3: a build that throws is warned once per entry, not on every publish",function()
			local r=rig()
			local function boom()error("build boom")end
			for _=1,20 do assert(r.t:note(64,true,boom)=="none")end
			assert(#r.warns==1,"once: "..#r.warns)
			r.t:take(64)
			r.t:note(64,true,boom)
			assert(#r.warns==2,"a new session's entry warns once again")
		end)
		test("review 4: the read cache is capped, expired ids go first, one GetAsync per id in flight",function()
			local r=rig()
			for i=1,Card.CacheMax+25 do r.t:read(1000+i)end
			assert(r.t.cached==Card.CacheMax,"capped: "..r.t.cached)
			local n=0;for _ in pairs(r.t.cache)do n+=1 end
			assert(n==Card.CacheMax)
			r.now+=Card.MissSeconds
			r.t:read(5000)
			n=0;for _ in pairs(r.t.cache)do n+=1 end
			assert(n==1 and r.t.cached==1,"every expired id evicted first: "..n)
			-- a second read of the same id while one is in flight asks nothing and fails closed after ReadWait
			local inner="unset"
			r.stored.u_70={v=1,p="pip"}
			local get=r.store.GetAsync
			r.store.GetAsync=function(s,key)
				if inner=="unset"then inner=r.t:read(70)end
				return get(s,key)
			end
			local gets=r.gets
			local got=r.t:read(70)
			assert(got and got.p=="pip"and inner==nil and r.gets==gets+1,"one GetAsync")
			assert(r.waits>0 and r.waits<=math.ceil(Card.ReadWait/.1)+1)
			assert(r.t.reading[70]==nil,"the flight is cleared")
			assert(r.t:read(70).p=="pip"and r.gets==gets+1,"then the cache")
			r.store.GetAsync=get
		end)
		test("review 5: take() clears the entry before the close can throw; a rejoin's new entry is untouched",function()
			local r=rig()
			r.t:note(66,true,cardWith());r.now+=5;r.t:note(66,true,cardWith({d=9}))
			local taken=r.t:take(66)
			assert(taken and r.t.entries[66]==nil,"gone at closeBoard")
			-- the drain throws: leave never runs, nothing left behind
			local okD=pcall(function()error("drain boom")end)
			assert(not okD and next(r.t.entries)==nil)
			-- or it finishes: the taken card is written, and a new session's entry on this server is not touched
			r.t:note(66,true,cardWith({d=10}))
			assert(r.t:leave(66,true,0,taken)=="written"and r.sets[#r.sets].value.d==9)
			assert(r.t.entries[66]and r.t.entries[66].card.d==10,"the rejoin keeps its entry")
			assert(r.t:take(67)==false and r.t:leave(67,true,0,false)=="none","nothing taken: nothing written")
		end)
		test("owner: /palcard parses (any case), the line names the card and its state",function()
			assert(Card.parse("/palcard")and Card.parse("  /PalCard ")and Card.parse("/palcard x")==nil and Card.parse("palcard")==nil)
			local Reply=require(server.TestReply)
			assert(Reply.Words.palcard==true and Reply.classify("/palcard")=="known")
			local r=rig()
			assert(string.find(r.t:describe(50),"no card yet",1,true))
			r.t:note(50,true,cardWith({n={"biscuit"}}))
			local line=r.t:describe(50)
			assert(string.find(line,"u_50",1,true)and string.find(line,"biscuit",1,true)and string.find(line,"written",1,true),line)
		end)
	end)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
