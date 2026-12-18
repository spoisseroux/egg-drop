-- Batch 2 lane A, the sprout pot (artifacts/handoff-2026-12/PLAN-2.md row "Sprout pot", which wins; Fable's brief
-- FABLE-BRIEFS-2 section 5):
--   Switch        Alive `sprout` appended with AliveSprout; an explicit `=false` default, on for the beta and Studio
--   Numbers       three kinds (20 min / 4 h / 8 h; 1 / 2 / 3 Stars), every 5th night fruit golden (a count), 5 seeds held
--   Fail closed   no field: the 2-seed gift; a non-table: closed (no seeds, Stars capped); bad seeds / nights read 0; a bad
--                 or unknown kind, a bad `at` or one past the slack pays XP only; bad day / paid capped (Together's
--                 pattern); a day one ahead left alone; a bad sday reads today; unknown keys kept
--   Plant / pick  refusals (Off, NotGraduated, NoSeeds, Planted, Empty, NotRipe, NoPet, BalanceLimit); the timers; Stars
--                 flat and 8 a game day at most (the XP still pays); the op proves a write (a replay acts once)
--   Seeds         the day's first deck round of 30 s+ that scored (sday), every 4th paid find, an away find of 8 h+;
--                 graduated only, never past 5, never with the switch off; each inside the write it rides
--   Hold          GardenState:potHold walks the pet to its spot and holds it (MomentMax), refused when not free
--   Host          PotHost: off, malformed, far, not graduated, busy, no hold; a refused write lets the pet go; the
--                 `sprout` event and the economy source
--   Owner         /pot parse, betaPot refuses the live place; /unlockall gives 5 seeds while on
--   Client        PotClient's pure reads (model, look, action, card, reply lines); copy within Fable's caps
--   Copy review 2 past the day's pot Stars the rows and the picked line say the XP only (never "+0 ★"); public.pot.fresh
--                 and the first-time teach line; the golden fruit's chat line (HatchAnnounce potGolden: once, from the
--                 accepted golden pick, to everyone, under its own queue key); pot.pick gone
-- Offline: DASH_SPECS="PotServer" python scripts/run_dash_server_specs.py
return function(server,offline)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Alive=require(Shared.Alive)
	local Flags=require(Shared.FeatureFlags)
	local Places=require(Shared.Places)
	local Daily=require(Shared.DailyContracts)
	local UICopy=require(Shared.UICopy)
	local Pets=require(Shared.PetCatalog)
	local Eggs=require(Shared.EggCatalog)
	local Teach=require(Shared.TeachMarks)
	local Pot=require(Shared.SproutPot)
	local Onboard=require(Shared.Onboard)
	local H=require(server.HatchProgress)
	local P=require(server.PotState)
	local Host=require(server.PotHost)
	local Garden=require(server.GardenState)
	local Activity=require(Shared.GardenActivity)
	local Unlock=require(server.TestUnlock)
	local Reply=require(server.TestReply)
	local Client=offline.new.require(offline.new.client.PotClient)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local START=1795410000+7200
	local HOUR,DAY=3600,86400
	local DONE=Teach.with(0,"done")
	local attr=Alive.attribute("sprout")
	local was=workspace:GetAttribute(attr)
	local function on(v)workspace:SetAttribute(attr,v==true)end
	local fixtures=0
	local function adapterFor(db,c)
		return {now=function()return c.now end,guid=function()c.serial+=1;return c.prefix..c.serial end,
			random=function()return .5 end,wait=function()end,
			update=function(key,transform)
				c.writes+=1
				local f=c.fail;c.fail=nil
				if f=="before"then error("store down")end
				local value=transform(copy(db[key]))
				if value then db[key]=copy(value)end
				if f=="after"then error("ambiguous: committed")end
				return copy(value)
			end}
	end
	local function load(db,c)
		local h=H.load(1,{},adapterFor(db,c));h.restricted=false
		h.statPetOf=function()return "pip"end
		return h
	end
	local function rejoin(h,db,c,seconds,changes)
		H.release(h);c.now+=seconds
		local saved=db.player_1.hatching
		saved.lease.expiresAt=0
		for k,v in pairs(changes or {})do saved[k]=copy(v)end
		local again=load(db,c);assert(again.status=="Ready","rejoin "..tostring(again.status))
		return again
	end
	-- A graduated save with the starter pal and 100 Stars (changes: more fields, or teachMask = 0).
	local function fresh(changes)
		fixtures+=1
		local db,c={},{now=START,serial=0,writes=0,prefix="pot_"..fixtures.."_"}
		local h=load(db,c);assert(h.status=="Ready","fixture "..tostring(h.status))
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		local base={nectar=100,teachMask=DONE}
		for k,v in pairs(changes or {})do base[k]=v end
		return rejoin(h,db,c,200,base),db,c
	end
	local function saved(db)return db.player_1.hatching end
	local function today(c)return Daily.dayOf(c.now)end
	local PET="pip"
	local function pure(fields)
		local s={teachMask=DONE,inventoryMask=Eggs.mask({PET}),nectar=0}
		for k,v in pairs(fields or {})do s[k]=v end
		return s
	end
	local NOW=START
	local T=Daily.dayOf(NOW)
	local TN=tonumber(T)

	local ok,problem=pcall(function()
		-- ── The switch ────────────────────────────────────────────────────────────────────────────────────────────────
		test("switch: sprout appended after treats with AliveSprout, an explicit false default, on for the beta and Studio",function()
			assert(table.find(Alive.Features,"sprout")and table.find(Alive.Features,"sprout")>table.find(Alive.Features,"treats"),"appended")
			assert(Flags.AliveSprout==true and Alive.Defaults.sprout==false and Alive.BetaDefaults.sprout==true)
			local function at(place,studio,config,override)
				return Alive.resolve("sprout",config,override,Alive.ceiling("sprout",{AliveSprout=true},place,studio),Alive.beta(place,studio))
			end
			assert(at(Places.Live,false)==false and at(Places.Live,false,"junk")==false,"live, no key or malformed: off")
			assert(at(Places.Beta,false)==true and at(Places.Live,true)==true,"beta and Studio: on")
			assert(at(Places.Live,false,true)==true and at(Places.Beta,false,false)==false,"a key wins")
			local AliveConfig=require(server.AliveConfig)
			assert(AliveConfig.parse("/alive sprout on")~=nil and AliveConfig.parse("/alive pal_page off")~=nil,"/alive parses both words")
		end)

		-- ── Numbers ─────────────────────────────────────────────────────────────────────────────────────────────────
		test("numbers: 20 min / 4 h / 8 h, 1 / 2 / 3 Stars; every 5th night fruit golden (5 Stars), a count; marks; looks",function()
			assert(Pot.Kinds.quick.seconds==1200 and Pot.Kinds.slow.seconds==4*HOUR and Pot.Kinds.night.seconds==8*HOUR)
			assert(Pot.Kinds.quick.stars==1 and Pot.Kinds.slow.stars==2 and Pot.Kinds.night.stars==3 and Pot.Golden.stars==5)
			assert(Pot.MaxSeeds==5 and Pot.Gift==2 and Pot.DayCap==8 and Pot.FindEvery==4 and Pot.AwayHours==8 and Pot.RoundSeconds==30)
			for n=0,4 do assert(Pot.reward("night",n).golden==(n==4),"night "..n)end
			assert(Pot.reward("night",9).golden and not Pot.reward("quick",4).golden and Pot.reward("bogus",0).fruit=="berry")
			assert(Pot.marks(0)==0 and Pot.marks(4)==4 and Pot.marks(5)==0 and Pot.marks(0/0)==0)
			assert(Pot.look(0)=="soil"and Pot.look(.1)=="sprout"and Pot.look(.4)=="leaves"and Pot.look(.75)=="flower"and Pot.look(1)=="ripe")
			assert(Pot.countdown(0)=="now"and select(2,Pot.countdown(90))==2 and select(2,Pot.countdown(4*HOUR))==4)
			local nest=Pot.nestRoot(Vector3.new(0,4,0),Vector3.new(0,4,-10),4)
			local pot=Pot.frame(nest,false)
			assert(math.abs((pot.Position-nest.Position).Magnitude-Pot.Right)<1e-4 and (Pot.frame(nest,true).Position-nest.Position).Magnitude>Pot.Right,
				"3.4 studs along the nest's right; out a little more beside the landmark")
			assert(math.abs((Pot.standAt(pot)-pot.Position).Magnitude-Pot.Stand)<1e-4)
		end)

		-- ── Fail-closed reads ───────────────────────────────────────────────────────────────────────────────────────
		test("read: no field the gift; a non-table closed; bad seeds / nights 0; Together's day pattern; bad sday today",function()
			local v=P.read(pure(),NOW,T);assert(v.seeds==2 and not v.kind and v.paid==0 and not v.capped and not v.present)
			v=P.read(pure({pot="junk"}),NOW,T);assert(v.closed and v.seeds==0 and v.capped and v.paid==Pot.DayCap)
			v=P.read(pure({pot={seeds=9,nights=-1}}),NOW,T);assert(v.seeds==0 and v.nights==0)
			v=P.read(pure({pot={seeds=2.5,nights=0/0}}),NOW,T);assert(v.seeds==0 and v.nights==0)
			assert(P.read(pure({pot={seeds=3,day=T,paid=5}}),NOW,T).paid==5)
			v=P.read(pure({pot={seeds=3,day=T,paid=99}}),NOW,T);assert(v.capped and v.dayClosed,"bad paid: capped and closed")
			v=P.read(pure({pot={seeds=3,day="x",paid=1}}),NOW,T);assert(v.capped and v.dayClosed,"bad day")
			v=P.read(pure({pot={seeds=3,day=tostring(TN+1),paid=1}}),NOW,T);assert(v.capped and not v.dayClosed,"one ahead: capped, left alone")
			v=P.read(pure({pot={seeds=3,day=tostring(TN+5),paid=1}}),NOW,T);assert(v.capped and v.dayClosed,"far ahead: closed")
			v=P.read(pure({pot={seeds=3,day=tostring(TN-1),paid=8}}),NOW,T);assert(v.paid==0 and not v.capped,"yesterday: a new day")
			v=P.read(pure({pot={seeds=3,sday={}}}),NOW,T);assert(v.sday==TN and v.sdayBad,"a bad sday reads today")
			v=P.read(pure({pot={seeds=1,kind="weird",at=NOW}}),NOW,T);assert(v.kind=="quick"and v.bad,"a bad kind: XP only")
			v=P.read(pure({pot={seeds=1,kind="slow",at=NOW+Pot.FutureSlack+1}}),NOW,T);assert(v.kind=="slow"and v.bad,"a future at: XP only")
			v=P.read(pure({pot={seeds=1,kind="slow",at=NOW+60}}),NOW,T);assert(not v.bad,"inside the slack is sane")
			v=P.read(pure({pot={seeds=1,at=NOW}}),NOW,T);assert(v.kind=="quick"and v.bad,"an at with no kind: planted, XP only")
			assert(P.read(pure(),NOW,"junk").capped,"no game day: Stars capped")
		end)

		-- ── Plant, the timers, pick ─────────────────────────────────────────────────────────────────────────────────
		test("plant: Off, InvalidPot, NotGraduated, NoSeeds, Planted; a seed spent, the kind and now written, unknown keys kept",function()
			local s=pure()
			assert(select(2,P.plant(s,{id="a",kind="quick",on=false},NOW,T))=="Off")
			assert(select(2,P.plant(s,{id="a",kind="nope",on=true},NOW,T))=="InvalidPot")
			assert(select(2,P.plant(pure({teachMask=0}),{id="a",kind="quick",on=true},NOW,T))=="NotGraduated")
			assert(select(2,P.plant(pure({pot={seeds=0}}),{id="a",kind="quick",on=true},NOW,T))=="NoSeeds")
			assert(select(2,P.plant(pure({pot="junk"}),{id="a",kind="quick",on=true},NOW,T))=="NoSeeds","closed: no plant")
			s=pure({pot={seeds=3,later="keep"}})
			local okP,info=P.plant(s,{id="a",kind="slow",on=true},NOW,T)
			assert(okP and info.readyAt==NOW+4*HOUR and s.pot.seeds==2 and s.pot.kind=="slow"and s.pot.at==NOW and s.pot.later=="keep"and s.pot.op=="a")
			assert(select(2,P.plant(s,{id="b",kind="quick",on=true},NOW,T))=="Planted")
			assert(P.committed(s,"a")and not P.committed(s,"b"))
			local gift=pure();assert(P.plant(gift,{id="g",kind="quick",on=true},NOW,T)and gift.pot.seeds==1,"the gift's first seed")
		end)
		test("timers: not ripe a second early, ripe at its time; a ripe fruit waits for ever",function()
			for _,kind in ipairs(Pot.Order)do
				local s=pure({pot={seeds=1}})
				assert(P.plant(s,{id="p",kind=kind,on=true},NOW,T))
				local v=P.read(s,NOW,T)
				assert(not P.ripe(v,NOW+Pot.Kinds[kind].seconds-1),kind.." early")
				assert(P.ripe(v,NOW+Pot.Kinds[kind].seconds)and P.ripe(v,NOW+400*DAY),kind.." ripe and waits")
				assert(select(2,P.pick(s,{id="x",pet=PET,on=true,day=T},NOW+10,T))=="NotRipe")
			end
		end)
		test("pick: XP to the pet, flat Stars, 8 a game day (XP still pays), a bad clock XP only, the receipt, refusals",function()
			local s=pure({pot={seeds=5}})
			local stars=0
			for i=1,5 do
				local t=NOW+(i-1)*10*HOUR
				assert(P.plant(s,{id="p"..i,kind="night",on=true},t,T))
				local okK,info=P.pick(s,{id="k"..i,pet=PET,on=true,day=T},t+8*HOUR,T)
				assert(okK and info.xp>0,"pick "..i)
				stars+=info.stars
				if i==3 then assert(info.stars==2 and s.pot.paid==8,"the third night fruit stops at the cap (3+3+2)")end
				if i>3 then assert(info.stars==0,"past the cap: XP only")end
			end
			assert(stars==8 and s.nectar==8,"8 Stars a game day at most")
			assert(s.pot.nights==5 and s.pot.receipt.op=="k5")
			-- the 5th night fruit was golden (nights 4 before it)
			assert(s.pot.receipt.golden==true and s.pot.receipt.fruit=="golden")
			-- a bad clock: XP only, no Stars, no night counted
			local b=pure({pot={seeds=0,kind="night",at=NOW+DAY,nights=4}})
			local okB,infoB=P.pick(b,{id="b",pet=PET,on=true,day=T},NOW,T)
			assert(okB and infoB.stars==0 and infoB.xp>0 and not infoB.golden and b.pot.nights==4 and b.pot.at==nil and b.pot.kind==nil)
			-- closed field: XP only, repaired capped today
			local cl=pure({pot={seeds=0,kind="quick",at=NOW-DAY,day="bad",paid=0}})
			local okC,infoC=P.pick(cl,{id="c",pet=PET,on=true,day=T},NOW,T)
			assert(okC and infoC.stars==0 and cl.pot.day==T and cl.pot.paid==Pot.DayCap)
			-- another server on tomorrow: its day and paid are left alone, nothing paid
			local tm=pure({pot={seeds=0,kind="quick",at=NOW-DAY,day=tostring(TN+1),paid=1}})
			local okM,infoM=P.pick(tm,{id="m",pet=PET,on=true,day=T},NOW,T)
			assert(okM and infoM.stars==0 and tm.pot.day==tostring(TN+1)and tm.pot.paid==1)
			-- a new game day opens again
			assert(P.read(s,NOW+DAY,Daily.dayOf(NOW+DAY)).paid==0)
			-- refusals
			assert(select(2,P.pick(pure({pot={seeds=1}}),{id="e",pet=PET,on=true},NOW,T))=="Empty")
			local np=pure({pot={kind="quick",at=NOW-DAY}})
			assert(select(2,P.pick(np,{id="n",pet="nobody",on=true},NOW,T))=="NoPet")
			assert(select(2,P.pick(np,{id="n",pet=PET,on=false},NOW,T))=="Off")
			local rich=pure({nectar=P.BalanceLimit,pot={kind="quick",at=NOW-DAY}})
			assert(select(2,P.pick(rich,{id="r",pet=PET,on=true},NOW,T))=="BalanceLimit"and rich.pot.kind=="quick","nothing written")
		end)

		-- ── Seeds ───────────────────────────────────────────────────────────────────────────────────────────────────
		test("seeds: deck once a game day (sday), never past 5, graduated only, never off; finds every 4th; away 8 h+",function()
			local s=pure({pot={seeds=1}})
			assert(P.seed(s,"deck",T,true,NOW)and s.pot.seeds==2 and s.pot.sday==T)
			assert(select(2,P.seed(s,"deck",T,true,NOW))=="AlreadyToday")
			assert(P.seed(s,"deck",tostring(TN+1),true,NOW+DAY)and s.pot.seeds==3,"tomorrow again")
			assert(P.seed(s,"find",T,true,NOW)and P.seed(s,"away",T,true,NOW)and s.pot.seeds==5)
			assert(select(2,P.seed(s,"find",T,true,NOW))=="Full"and s.pot.seeds==5,"never past 5")
			assert(select(2,P.seed(pure(),"deck",T,false,NOW))=="Off")
			local young=pure({teachMask=0});assert(select(2,P.seed(young,"deck",T,true,NOW))=="NotGraduated"and young.pot==nil)
			assert(select(2,P.seed(pure(),"bogus",T,true,NOW))=="Invalid")
			local gift=pure();assert(P.seed(gift,"find",T,true,NOW)and gift.pot.seeds==3,"the gift plus one")
			assert(P.findSeedDue(3,4)and P.findSeedDue(7,9)and not P.findSeedDue(4,5)and not P.findSeedDue(0,3)and not P.findSeedDue(nil,4))
			assert(P.awaySeedDue(8)and P.awaySeedDue(24)and not P.awaySeedDue(4)and not P.awaySeedDue(nil))
		end)

		-- ── Through the save ─────────────────────────────────────────────────────────────────────────────────────────
		test("writes: potPlant / potPick through the save; a replay acts once; an ambiguous write pays once; the switch frozen",function()
			local h,db,c=fresh()
			local okP,why=H.potPlant(h,"op1","quick",true);assert(okP and why=="Saved",why)
			assert(saved(db).pot.seeds==1 and saved(db).pot.kind=="quick")
			local writes=c.writes
			assert(select(2,H.potPlant(h,"op1","quick",true))=="AlreadySaved"and c.writes==writes,"replay: no write")
			assert(select(2,H.potPlant(h,"op2","quick",false))=="Off")
			assert(select(2,H.potPick(h,"k1",PET,true))=="NotRipe")
			assert(H.betaPot(h,"ripe"),"ripe now (the lease would not outlive 20 min of spec time)")
			local wallet=saved(db).nectar
			c.fail="after"
			local okK,whyK=H.potPick(h,"k1",PET,true)
			assert(not okK and whyK=="Retrying","ambiguous: retrying")
			local okK2,whyK2,info=H.potPick(h,"k1",PET,true)
			assert(okK2 and(whyK2=="Saved"or whyK2=="AlreadySaved"),tostring(whyK2))
			assert(saved(db).nectar==wallet+1,"paid once")
			local again,_,receipt=H.potPick(h,"k1",PET,true)
			assert(again and receipt and receipt.stars==1,"the replay answers from the receipt")
			assert(info==nil or info.stars==1)
			H.release(h)
		end)
		test("public.pot: only while the switch is on and the save has graduated; off is the snapshot as before",function()
			local h=fresh()
			on(false);assert(H.public(h).pot==nil,"off: no key")
			on(true);local p=H.public(h).pot;assert(p and p.seeds==2 and p.ripe==false and p.cap==8 and p.kind==nil,"the gift")
			assert(H.potPlant(h,"o","night",true))
			p=H.public(h).pot;assert(p.kind=="night"and p.fruit=="sunset"and p.readyAt==p.at+8*HOUR and not p.ripe)
			local young=fresh();young.state.teachMask=0;assert(H.public(young).pot==nil,"not graduated: no pot") -- (a save with a pal graduates at load: TeachMarks.existingSave)
			on(false)
			H.release(h);H.release(young)
		end)
		test("award: the day's first finished round of 30 s+ that scored brings a seed in the award's write; once a day",function()
			local h,db,c=fresh()
			local function summary(score)
				return {family="pip",day=today(c),success=true,clean=false,score=score or 900,chain=3,clears=0,drops=24,
					heat="medium",maxTier=4,goalsMet=2,templateId="bank_pair",merges=10,itemsUsed=0}
			end
			local writes=c.writes
			assert(H.award(h,1,6,summary(),{sprout={on=true,seconds=20}}));assert(saved(db).pot==nil,"under 30 s: none")
			assert(c.writes==writes+1,"one write")
			assert(H.award(h,2,6,summary(0),{sprout={on=true,seconds=40}}));assert(saved(db).pot==nil,"no score: none")
			assert(H.award(h,3,6,summary(),{}));assert(saved(db).pot==nil,"the switch off (no boost): none")
			assert(H.award(h,4,6,summary(),{sprout={on=true,seconds=45}}))
			assert(saved(db).pot.seeds==3 and saved(db).pot.sday==today(c)and saved(db).lastRunReward.seed==true,"the gift plus one")
			assert(H.award(h,5,6,summary(),{sprout={on=true,seconds=45}}))
			assert(saved(db).pot.seeds==3 and saved(db).lastRunReward.seed==nil,"once a game day")
			H.release(h)
		end)
		test("finds: every 4th paid find of a game day brings a seed in the find's write (3 a day at most); off none",function()
			local h,db=fresh()
			on(true)
			for i=1,4 do assert(H.findClaim(h,"f"..i,PET),"find "..i)end
			assert(saved(db).pot.seeds==3,"the 4th")
			local notes=H.potNotes(h);assert(#notes==1 and notes[1].source=="find")
			on(false)
			for i=5,8 do assert(H.findClaim(h,"f"..i,PET))end
			assert(saved(db).pot.seeds==3,"off: none")
			H.release(h)
		end)
		test("away: an away find after 8 h or more brings a seed in its bundle; 4 h none",function()
			Onboard.inject({flags={OnboardingV3=true},studio=true,awayfinds=true})
			on(true)
			local h,db,c=fresh()
			local back=rejoin(h,db,c,9*HOUR)
			local okA=H.awayPay(back);assert(okA,"paid")
			assert(saved(db).pot.seeds==3,"8 h+: a seed")
			local short,db2,c2=fresh()
			local back2=rejoin(short,db2,c2,5*HOUR)
			assert(H.awayPay(back2));assert(saved(db2).pot==nil,"4-8 h: none")
			on(false)
			Onboard.inject(nil)
			H.release(back);H.release(back2)
		end)

		-- ── The hold ─────────────────────────────────────────────────────────────────────────────────────────────────
		test("potHold: walks to the spot, faces the pot, holds; capped; refused when not free; momentEnd lets go",function()
			local c={now=0,inputs={}}
			c.inputs[1]={petId="pip",owned=true,alive=true,characterId=1,mode="Room",position=Vector3.new(0,7,0),anchor=Vector3.new(2.6,4.025,3),yaw=0,charmVisible=true}
			c.garden=Garden.new({now=function()return c.now end,publish=function()end,validFocus=function()return true end,
				sharedToyEnabled=false,validWander=function(_,candidate)return candidate end})
			local function step(dt)c.now+=dt;c.garden:step(dt,c.inputs)end
			step(.5);for _=1,4 do step(.5)end
			local actor=c.garden.actors[1]
			local stand=Vector3.new(8,4.025,3)
			assert(c.garden:potHold(1,stand,Vector3.new(8,4.025,1),Pot.PlantHold))
			assert(actor.action=="moment"and actor.momentUntil>c.now)
			for _=1,math.ceil((actor.momentUntil-c.now)/.5)-1 do step(.5)end
			local at=Activity.sample(actor,c.now).position
			assert(Vector2.new(at.X-stand.X,at.Z-stand.Z).Magnitude<.5,"at the pot")
			assert(c.garden:momentEnd(1)and actor.action~="moment")
			actor.call={untilTime=c.now+4};assert(not c.garden:potHold(1,stand,stand,4),"a call: refused");actor.call=nil
			assert(not c.garden:potHold(1,Vector3.new(400,4,0),stand,4),"too far to walk in the cap")
			assert(not c.garden:potHold(2,stand,stand,4)and not c.garden:potHold(1,stand,stand,0/0))
		end)

		-- ── PotHost ──────────────────────────────────────────────────────────────────────────────────────────────────
		local function hostFixture(opts)
			opts=opts or {}
			local h=fresh()
			if opts.young then h.state.teachMask=0 end
			local player={UserId=1,Parent=true}
			local board={player=player,nursery=h,profile={companionId=PET},mode="Room",closing=false}
			local s={events={},sources={},announced={},held=0,released=0,on=true,clock=0,point=Vector3.new(0,4,0)}
			local garden={actors={[1]={}},inputs={[1]={anchor=Vector3.new(0,4,0)}},options={now=function()return 0 end}}
			function garden:momentHold()if opts.noHold then return false end;s.held+=1;return true end
			function garden:momentEnd()s.released+=1;return true end
			function garden:publish()end
			s.host=Host.new({boards={[player]=board},nursery=H,canProgress=function(b)return b.nursery.status=="Ready"end,
				publish=function()end,garden=garden,point=function()return s.point end,
				frame=function()return CFrame.new(0,4,0)end,on=function()return s.on end,
				clock=function()s.clock+=1;return s.clock end,guid=function()s.clock+=1;return "g"..s.clock end,
				announce=function(p)table.insert(s.announced,p)end,
				economy={event=function(_,name,value,fields)table.insert(s.events,{name,fields[1],fields[2],fields[3]})end,
					source=function(_,amount,balance,kind,sku)table.insert(s.sources,{amount,kind,sku})end}})
			s.board,s.h,s.player=board,h,player
			function s.send(packet)return s.host:message(player,packet)end
			return s
		end
		test("host: off, malformed, far, not graduated, busy, no hold; plant and pick hold, write, log `sprout` and the source",function()
			local s=hostFixture()
			s.on=false;assert(s.send({kind="plant",pot="quick",seq=1}).reason=="Off");s.on=true
			assert(s.send({kind="plant",pot="huge",seq=2}).reason=="Malformed")
			s.point=Vector3.new(40,4,0);assert(s.send({kind="plant",pot="quick",seq=3}).reason=="Far");s.point=Vector3.new(0,4,0)
			s.board.mode="Board";assert(s.send({kind="plant",pot="quick",seq=4}).reason=="Busy");s.board.mode="Room"
			assert(s.send({kind="pick",seq=5}).reason=="Empty"and s.held==0,"no hold for a request that cannot be written")
			local r=s.send({kind="plant",pot="quick",seq=6});assert(r.status=="Accepted"and r.hold==Pot.PlantHold and s.held==1,tostring(r.reason))
			assert(s.events[1][1]=="sprout"and s.events[1][2]=="planted"and s.events[1][3]=="quick")
			assert(s.send({kind="plant",pot="quick",seq=7}).reason=="Planted")
			assert(H.betaPot(s.h,"ripe"))
			r=s.send({kind="pick",seq=8});assert(r.status=="Accepted"and r.stars==1 and r.fruit=="berry"and r.hold==Pot.PickHold,tostring(r.reason))
			assert(s.sources[1][1]==1 and s.sources[1][2]=="Gameplay"and s.sources[1][3]=="SproutPot","the economy source")
			local last=s.events[#s.events];assert(last[2]=="picked"and last[3]=="quick")
			assert(s.send("junk")==nil and s.send({kind="water"})==nil)
			local young=hostFixture({young=true})
			assert(young.send({kind="plant",pot="quick",seq=1}).reason=="NotGraduated")
			local busy=hostFixture({noHold=true})
			assert(busy.send({kind="plant",pot="quick",seq=1}).reason=="Busy"and busy.h.state.pot==nil,"no hold: nothing written")
		end)
		test("host: a golden pick sends the golden fruit's line once; a plain pick and a refused pick never",function()
			local s=hostFixture()
			assert(s.send({kind="plant",pot="quick",seq=1}).status=="Accepted")
			assert(H.betaPot(s.h,"ripe"))
			assert(s.send({kind="pick",seq=2}).status=="Accepted"and #s.announced==0,"a berry: no line")
			assert(s.send({kind="pick",seq=3}).reason=="Empty"and #s.announced==0)
			assert(H.betaPot(s.h,"seeds",3)and s.send({kind="plant",pot="night",seq=4}).status=="Accepted")
			assert(H.betaPot(s.h,"golden")and H.betaPot(s.h,"ripe"))
			local r=s.send({kind="pick",seq=5})
			assert(r.status=="Accepted"and r.golden==true and #s.announced==1 and s.announced[1]==s.player,"the golden fruit: once")
			s.host.d.announce=function()error("queue down")end
			assert(s.send({kind="plant",pot="night",seq=6}).status=="Accepted")
			assert(H.betaPot(s.h,"golden")and H.betaPot(s.h,"ripe"))
			r=s.send({kind="pick",seq=7})
			assert(r.status=="Accepted"and r.golden==true and #s.announced==1,"a failing line never fails the pick")
		end)
		test("host: a refused write lets the pet go at once; requests closer than MinGap are dropped",function()
			local s=hostFixture()
			s.h.state.pot={seeds=1}
			local real=H.potPlant
			local stub=setmetatable({potPlant=function()return false,"Pending"end},{__index=H})
			s.host.d.nursery=stub
			local r=s.send({kind="plant",pot="quick",seq=1});assert(r.reason=="Busy"and s.held==1 and s.released==1)
			s.host.d.nursery=H
			assert(real==H.potPlant)
			s.host.d.clock=function()return 100 end;s.host.last[1]=99.8
			assert(s.send({kind="plant",pot="quick",seq=2})==nil,"too soon")
		end)

		-- ── Owner and unlock ─────────────────────────────────────────────────────────────────────────────────────────
		test("/pot: parse; betaPot refuses the live place; seeds, ripe, golden, clear; TestReply knows the word",function()
			assert(P.parse("/pot").what=="status"and P.parse("/POT seeds 3").n==3 and P.parse("/pot ripe").what=="ripe")
			assert(P.parse("/pot golden").what=="golden"and P.parse("/pot clear").what=="clear"and P.parse("/pot dance")==nil and P.parse("/pots")==nil)
			assert(Reply.Words.pot and Reply.Words.pals)
			local h,db,c=fresh()
			assert(select(2,H.betaPot(h,"seeds",3,{place=Places.Live,studio=true}))=="BetaOnly")
			assert(H.betaPot(h,"seeds",4)and saved(db).pot.seeds==4)
			assert(H.potPlant(h,"x","night",true))
			assert(H.betaPot(h,"golden")and Pot.goldenNext(saved(db).pot.nights))
			assert(H.betaPot(h,"ripe"))
			local okK,_,info=H.potPick(h,"k",PET,true);assert(okK and info.golden and info.stars==5)
			assert(H.betaPot(h,"clear")and saved(db).pot==nil)
			assert(type(H.potDescribe(h,true))=="string")
			c.now+=1
			H.release(h)
		end)
		test("/unlockall: 5 seeds while the switch is on (never lowers); off writes no pot",function()
			local s=pure({pot={seeds=1}})
			on(false);local before=copy(s.pot);pcall(Unlock.apply,s);assert(s.pot.seeds==before.seeds,"off: no change")
			on(true)
			local u=pure({pot={seeds=1}});assert(P.unlock(u)==4 and u.pot.seeds==5 and P.unlock(u)==0)
			local junk=pure({pot="junk"});assert(P.unlock(junk)==5 and junk.pot.seeds==5,"repaired")
			on(false)
		end)

		-- ── Client ───────────────────────────────────────────────────────────────────────────────────────────────────
		test("client: model, look, action, card rows, reply lines; no public.pot draws nothing",function()
			assert(Client.model({})==nil and Client.model({pot="x"})==nil)
			local empty=Client.model({pot={seeds=2,marks=0,paid=0}})
			assert(Client.action(empty,0)=="plant"and Client.look(empty,0)=="empty")
			local card=Client.card(empty,0);assert(#card.rows==3 and card.rows[1].id=="quick")
			assert(Client.action(Client.model({pot={seeds=0}}),0)=="look"and Client.card(Client.model({pot={seeds=0}}),0).rows==nil)
			local grow=Client.model({pot={seeds=1,kind="slow",fruit="pear",at=0,readyAt=4*HOUR}})
			assert(Client.action(grow,HOUR)=="look"and Client.look(grow,HOUR)=="sprout"and Client.look(grow,3.5*HOUR)=="flower")
			assert(Client.action(grow,4*HOUR)=="pick"and Client.look(grow,4*HOUR)=="ripe")
			assert(Client.card(grow,HOUR).line==UICopy.get("pot.growing",{fruit="Pear",time="3 h"}))
			local goldenRow=Client.card(Client.model({pot={seeds=1,marks=4}}),0).rows[3]
			assert(goldenRow.name==UICopy.get("pot.row.golden"),"the 5th night row says golden")
			assert(Client.replyKey({status="Rejected",reason="Far"})=="pot.far"and Client.replyKey({status="Rejected",reason="Pending"})=="pot.busy")
			assert(Client.replyKey({status="Accepted"})==nil and Client.replyKey({status="Rejected",reason="Off"})==nil)
		end)
		test("copy review 2: XP only past the day's pot Stars (never +0); fresh and the teach line; pot.pick gone",function()
			local open=Client.model({pot={seeds=2,marks=0,paid=7}})
			assert(not Pot.capped(open)and Pot.capped(Client.model({pot={seeds=2,marks=0,paid=8}})))
			local rows=Client.card(open,0).rows
			assert(rows[1].value==UICopy.get("pot.value",{xp=4,stat="Speed",stars=1}),"under the cap: the Stars")
			local capped=Client.card(Client.model({pot={seeds=2,marks=4,paid=8}}),0).rows
			for _,row in ipairs(capped)do assert(not string.find(row.value,"★"),"capped: "..row.value)end
			assert(capped[1].value=="+4 Speed"and capped[3].value=="+30 Energy","the golden row too")
			assert(Client.pickedText({fruit="berry",stars=1})=="Berry! +1 ★")
			assert(Client.pickedText({fruit="berry",stars=0})=="Berry!"and Client.pickedText({fruit="golden"})=="Golden fruit!","never +0 ★")
			-- the server's side of it: a capped day's snapshot reads capped
			local st=pure({pot={v=1,seeds=2,day=T,paid=8}})
			assert(Pot.capped(P.public(st,NOW,T)))
			assert(not Pot.capped(P.public(pure({pot={v=1,seeds=2,day=tostring(TN-1),paid=8}}),NOW,T)),"yesterday's cap: open")
			-- fresh: never planted
			assert(P.public(pure(),NOW,T).fresh==true,"the gift")
			assert(P.public(pure({pot={v=1,seeds=3}}),NOW,T).fresh==true,"seeds from rounds: still never planted")
			local planted=pure({pot={v=1,seeds=2}})
			assert(P.plant(planted,{id="t1",kind="quick",on=true},NOW,T))
			assert(P.public(planted,NOW,T).fresh==false)
			planted.pot.kind,planted.pot.at=nil,nil
			assert(P.public(planted,NOW,T).fresh==false,"after a pick: op written")
			assert(P.public(pure({pot="junk"}),NOW,T).fresh==false,"closed: no teach")
			assert(Client.teachDue(Client.model({pot={seeds=2,fresh=true}}))and not Client.teachDue(Client.model({pot={seeds=0,fresh=true}})))
			assert(not Client.teachDue(Client.model({pot={seeds=2,fresh=true,kind="quick"}}))and not Client.teachDue(Client.model({pot={seeds=2}})))
			assert(utf8.len(UICopy.get("pot.teach",{name="Pip"}))<=48,"the teach line")
			assert(not UICopy.has("pot.pick")and UICopy.has("pot.prompt.pick"),"the duplicate is gone")
		end)
		test("golden fruit line: the packet, the words, its own queue key, everyone hears it; a bad packet says nothing",function()
			local Announce=require(Shared.HatchAnnounce)
			local AHost=require(server.HatchAnnounceHost)
			local p=Announce.potGoldenPacket(7,"Sky")
			assert(p.kind=="potGolden"and Announce.potGoldenPacket(7,"")==nil and Announce.potGoldenPacket(nil,"Sky")==nil)
			local text,key,word=Announce.text(p)
			assert(text=="🍊 Sky's pal grew a golden fruit!"and key=="pot.goldenChat"and word=="potGolden",text)
			assert(Announce.chatColour(word)==Announce.PotGolden.colour and Announce.words(p)==nil,"never read as a hatch")
			assert(Announce.text({kind="potGolden",name=""})==nil)
			assert(Announce.potGoldenKey(5)~=-5 and Announce.potGoldenKey(5)~=Announce.Golden.key,"its own key")
			local fired={}
			local now=0
			local on=true
			local h=AHost.new({clock=function()return now end,on=function()return on end,audience=function()return {"a"}end,
				everyone=function()return {"a","r"}end,fire=function(v,packet)table.insert(fired,{v,packet.kind})end,
				spawn=function()end,wait=function()end,warn=function()end})
			local player={UserId=5,DisplayName="Sky"}
			assert(h:reportLevel99(player,"pip","speed")and h:reportPotGolden(player),"a held 99 never drops the fruit")
			now=10;assert(h:flush()~=nil)
			now=20;assert(h:flush()~=nil)
			assert(#fired==4 and(fired[1][2]=="potGolden"or fired[3][2]=="potGolden"),"both lines, to everyone")
			on=false
			assert(not h:reportPotGolden(player),"rare_hatch_say off: nothing")
			assert(AHost.shared()~=nil or AHost.potGolden(player)==false,"no host: nothing")
		end)
		test("copy: Fable's caps",function()
			local caps={["pot.prompt.plant"]=14,["pot.prompt.look"]=6,["pot.prompt.pick"]=10,["pot.title"]=12,["pot.none"]=60,
				["pot.foot"]=48,["pot.rim"]=34,["pot.seed"]=8,["pot.info"]=80,["pot.row.quick"]=24,["pot.row.slow"]=24,["pot.row.night"]=24}
			for key,cap in pairs(caps)do assert(utf8.len(UICopy.get(key))<=cap,key)end
			assert(utf8.len(UICopy.get("pot.seeds",{n=5}))<=38)
			assert(utf8.len(UICopy.get("pot.value",{xp=30,stat="Energy",stars=5}))<=20)
			assert(utf8.len(UICopy.get("pot.valueXp",{xp=30,stat="Energy"}))<=20)
		end)
	end)
	workspace:SetAttribute(attr,was)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
