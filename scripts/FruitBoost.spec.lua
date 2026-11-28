-- The garden fruit's little training boost (beta 46 note 12; Spencer: "should like a little stat boost etc?"): the
-- shared rule (GardenFruit.Boost: +1 plain XP to the stat the fruit's variety suits, 3 boosted fruits a pet a day), the
-- save (FruitState's optional `boosts` and receipt stat), the transaction (Hatching.fruitClaim's candidate stat) and the
-- host's "fed" answer, with fake boards and clocks. Heart XP and everything without a stat stay exactly as before.
-- Usage (Server): require(ServerScriptService.Server.ZZSpecs.FruitBoost)(ServerScriptService.Server)
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Fruit=require(Shared.GardenFruit)
	local Eggs=require(Shared.EggCatalog)
	local Daily=require(Shared.DailyContracts)
	local C=require(Shared.StatCatalog)
	local UICopy=require(Shared.UICopy)
	local S=require(server.FruitState)
	local Stat=require(server.StatState)
	local Host=require(server.FruitHost)
	local H=require(server.HatchProgress)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local DAY="19680"
	local PET,OTHER="pip","puddle"
	local B=Fruit.Boost
	local function owned()return{inventoryMask=bit32.bor(Eggs.bit(PET),Eggs.bit(OTHER))}end
	local function xp(state,stat,pet)return Stat.xp(state,pet or PET,stat)end
	local function claim(state,id,stat,day,pet)
		return S.apply(state,{id=id,petId=pet or PET,day=day or DAY,stat=stat},day or DAY)
	end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end

	test("the rule: +1 plain XP, 3 boosted fruits a pet a day; each variety trains one stat (never Heart); every fruit tree has one",function()
		assert(B.xp==1 and B.perPet==3)
		assert(Eggs.bit(OTHER)>0 and Eggs.bit(OTHER)~=Eggs.bit(PET),"two pets for the per-pet cap")
		for variety in pairs(Fruit.Varieties)do
			local stat=B.Of[variety]
			assert(stat and C.ById[stat]and stat~=Fruit.Stat,variety)
		end
		assert(B.Of.sunset=="power"and B.Of.berry=="speed"and B.Of.pear=="jump"and B.Of.golden=="energy")
		for _,tree in ipairs(Fruit.trees())do
			local stat=Fruit.boostStat(tree)
			assert(stat==B.Of[Fruit.VarietyOf[tree.tree]or "sunset"]and Fruit.boostStat(tree.tree)==stat,tree.tree)
		end
		assert(Fruit.boostStat("Tree_07_blossom")=="speed"and Fruit.boostStat("Landmark_BlossomPointTree")=="energy")
		assert(Fruit.boostStat("Unlisted_Tree")=="power","an unlisted tree is a sunset")
		assert(Fruit.boostStat(nil)==nil and Fruit.boostStat(5)==nil)
	end)

	test("the popup words: +2 ♥ and +1 Power (UICopy fruit.popHeart, fruit.popStat)",function()
		assert(UICopy.get("fruit.popHeart",{xp=Fruit.XP})=="+2 ♥")
		assert(UICopy.get("fruit.popStat",{xp=B.xp,stat=UICopy.get("stats.name.power")})=="+1 Power")
	end)

	test("the save: three boosted fruits a pet a day, a fourth pays Heart only; each pet its own three; a new day starts again",function()
		local state=owned()
		Stat.queueBoost(state,PET,"speed",2,50)
		for k=1,B.perPet do
			assert(claim(state,"s"..k,"speed"))
			local r=S.receipt(state,"s"..k)
			assert(r.xp==Fruit.XP and r.stat=="speed"and r.statXp==B.xp,k)
			assert(S.boostsLeft(state,DAY,PET)==B.perPet-k)
		end
		assert(xp(state,"speed")==B.perPet*B.xp,"plain XP: "..xp(state,"speed"))
		assert(state.statBonus==nil and Stat.boosts(state,PET,"speed")[1].left==50,"no Bonus XP, no Stat Snack boost spent")
		assert(claim(state,"s4","speed"))
		local r=S.receipt(state,"s4")
		assert(r.xp==Fruit.XP and r.stat==nil and r.statXp==nil,"past the cap: Heart only")
		assert(xp(state,"speed")==B.perPet and xp(state,"heart")==4*Fruit.XP and S.boostsLeft(state,DAY,PET)==0)
		-- the other pet has its own three
		assert(S.boostsLeft(state,DAY,OTHER)==B.perPet)
		assert(claim(state,"o1","jump",DAY,OTHER)and xp(state,"jump",OTHER)==1 and S.boostsLeft(state,DAY,OTHER)==B.perPet-1)
		assert(xp(state,"jump")==0,"never the pet that did not eat it")
		-- tomorrow: three more
		local tomorrow=tostring(tonumber(DAY)+1)
		assert(S.boostsLeft(state,tomorrow,PET)==B.perPet)
		assert(claim(state,"t1","speed",tomorrow)and xp(state,"speed")==B.perPet+1 and state.fruit.boosts[PET]==1)
		assert(state.fruit.boosts[OTHER]==nil,"yesterday's counts are gone")
		-- a whole day of fruit never passes the cap
		local fresh=owned()
		for k=1,Fruit.DailyLimit do assert(claim(fresh,"d"..k,"power"))end
		assert(xp(fresh,"power")==B.perPet and xp(fresh,"heart")==Fruit.DailyLimit*Fruit.XP and fresh.fruit.count==Fruit.DailyLimit)
		assert(select(2,claim(fresh,"d13","power"))=="DailyLimit"and xp(fresh,"power")==B.perPet)
	end)

	test("no stat (an older host), Heart, an unknown stat: today's write exactly; a stat at its top uses no boost",function()
		local plain,today=owned(),owned()
		assert(claim(plain,"a",nil))
		assert(today.fruit==nil and S.apply(today,{id="a",petId=PET,day=DAY},DAY))
		assert(plain.fruit.boosts==nil and S.receipt(plain,"a").stat==nil)
		for _,key in ipairs({"day","count","op"})do assert(plain.fruit[key]==today.fruit[key],key)end
		assert(xp(plain,"heart")==Fruit.XP and next(plain.petStats[PET])=="heart"and next(plain.petStats[PET],"heart")==nil)
		for _,odd in ipairs({"heart","nope",5,{}})do
			local state=owned()
			assert(claim(state,"h",odd))
			assert(xp(state,"heart")==Fruit.XP and state.fruit.boosts==nil and S.receipt(state,"h").stat==nil,tostring(odd))
		end
		local maxed=owned();maxed.petStats={[PET]={smarts=0,energy=C.MaxXP}}
		assert(claim(maxed,"m","energy")and S.receipt(maxed,"m").statXp==0 and S.boostsLeft(maxed,DAY,PET)==B.perPet,
			"a stat at the top keeps the boost")
	end)

	test("the save, tolerant: a bad count closes that pet's boosts; a bad table is none used; a bad day starts again; never an error",function()
		for _,odd in ipairs({4,-1,1.5,"2",true})do
			local state=owned();state.fruit={day=DAY,count=1,boosts={[PET]=odd}}
			assert(S.boostsLeft(state,DAY,PET)==0 and S.boostsLeft(state,DAY,OTHER)==B.perPet)
			assert(claim(state,"x","speed")and xp(state,"speed")==0 and state.fruit.count==2,"fail closed: "..tostring(odd))
		end
		for _,odd in ipairs({"x",7,true,{[5]=1}})do
			local state=owned();state.fruit={day=DAY,count=1,boosts=odd}
			assert(S.boostsLeft(state,DAY,PET)==B.perPet)
			assert(claim(state,"x","speed")and xp(state,"speed")==1)
		end
		local badDay=owned();badDay.fruit={day=19680,count=1,boosts={[PET]=3}}
		assert(S.boostsLeft(badDay,DAY,PET)==B.perPet and claim(badDay,"x","speed")and xp(badDay,"speed")==1)
		local later=owned();later.fruit={day="19690",count=1,boosts={[PET]=3}}
		assert(claim(later,"r","speed")and xp(later,"speed")==0 and later.fruit.boosts[PET]==3,"a later saved day keeps its count")
		assert(S.boostsLeft(owned(),"bad",PET)==0 and S.boostsLeft(owned(),DAY,5)==0)
		local junk={op="j",petId=PET,xp=2,stat="nope",statXp=1}
		local state=owned();state.fruit={day=DAY,count=1,op="j",receipt=junk}
		assert(S.receipt(state,"j").stat==nil and S.receipt(state,"j").xp==2)
		local random=Random.new(46)
		local odd={nil,0,-1,1.5,0/0,math.huge,"1",{},true,"pip",{pip=2},{pip={}}}
		for _=1,500 do
			local s=owned()
			s.fruit={day=odd[random:NextInteger(1,#odd)],count=odd[random:NextInteger(1,#odd)],boosts=odd[random:NextInteger(1,#odd)],
				receipt=odd[random:NextInteger(1,#odd)]}
			local ok,problem=pcall(claim,s,"f",({"speed","heart",nil,7})[random:NextInteger(1,4)])
			assert(ok,problem)
			assert(xp(s,"speed")<=1)
		end
	end)

	test("the transaction: Hatching.fruitClaim trains the candidate's stat once; a replay is AlreadySaved; a resumed write keeps its stat",function()
		local function fixture(start)
			local db,c={},{now=start or 1700000000,serial=0,writes=0}
			local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "op"..c.serial end,random=function()return .1 end,wait=function()end,
				update=function(key,transform)
					local value=transform(copy(db[key]))
					if value then db[key]=copy(value);c.writes+=1 end
					if c.failAfter then c.failAfter=false;error("after commit")end
					return copy(value)
				end}
			local h=H.load(1,{rank=1},adapter)
			db.player_1.hatching.inventoryMask=Eggs.bit(PET);db.player_1.hatching.lease={token="",expiresAt=0}
			h=H.load(1,{rank=1},adapter)
			assert(h.status=="Ready")
			return h,db,c
		end
		local h,db=fixture()
		assert(H.fruitBoostsLeft(h,PET)==B.perPet)
		local good,why=H.fruitClaim(h,"f1",PET,"speed");assert(good and why=="Saved",why)
		local save=db.player_1.hatching
		assert(xp(save,"speed")==1 and xp(save,"heart")==Fruit.XP and H.fruitReceipt(h,"f1").stat=="speed"and H.fruitReceipt(h,"f1").statXp==1)
		assert(H.fruitBoostsLeft(h,PET)==B.perPet-1)
		good,why=H.fruitClaim(h,"f1",PET,"speed");assert(good and why=="AlreadySaved"and xp(db.player_1.hatching,"speed")==1)
		assert(H.fruitClaim(h,"f2",PET,{})and xp(db.player_1.hatching,"heart")==2*Fruit.XP,"a bad stat: Heart only")
		assert(H.fruitClaim(h,"f3",PET)and H.fruitReceipt(h,"f3").stat==nil,"no stat: as before")
		local start=1700000000
		while Daily.dayOf(start)==Daily.dayOf(start+60)do start+=30 end
		local c
		h,db,c=fixture(start)
		c.failAfter=true
		good,why=H.fruitClaim(h,"r1",PET,"jump");assert(not good and why=="Retrying")
		c.now+=60
		good,why=H.fruitClaim(h,"r1",PET,"power");assert(good and why=="Saved",why)
		save=db.player_1.hatching
		assert(xp(save,"jump")==1 and xp(save,"power")==0 and save.fruit.count==1,"the pending candidate's stat, once")
	end)

	-- The host ---------------------------------------------------------------------------------------------------
	local tree=Fruit.trees()[1]
	local function rig()
		local r={clock=1000,now=1795300000,on=true,fired={},saves=0,stats={}}
		local player={UserId=7,Name="kid"}
		local spot=Vector3.new(tree.x+3,4,tree.z)
		r.root=Vector3.new(tree.x+tree.trunk+1,4,tree.z)
		local state={inventoryMask=Eggs.bit(PET)}
		local handle={state=state,status="Ready",adapter={now=function()return r.now end}}
		r.board={player=player,profileReady=true,nursery=handle,profile={companionId=PET},mode="Room"}
		r.actor={petId=PET,mode="Room",from={spot.X+1,4,spot.Z},to={spot.X+1,4,spot.Z},startTime=0,endTime=1}
		r.state=state
		local nursery={
			fruitLeft=function(h)return S.left(h.state,DAY)end,
			fruitClaim=function(h,op,pet,stat)r.saves+=1;table.insert(r.stats,stat or false)
				return S.apply(h.state,{id=op,petId=pet,day=DAY,stat=stat},DAY)end,
			fruitCommitted=function(h,op)return S.committed(h.state,op)end,
			fruitReceipt=function(h,op)return S.receipt(h.state,op)end,
			retry=function()end}
		r.host=Host.new({boards={[player]=r.board},garden={actors={[7]=r.actor}},nursery=nursery,canProgress=function()return true end,
			publishNursery=function()end,clock=function()return r.clock end,now=function()return r.now end,
			spawn=function(fn)fn()end,wait=function()r.clock+=1 end,on=function()return r.on end,breath=function()return false end,
			root=function()return r.root end,remote={FireClient=function(_,_,packet)table.insert(r.fired,packet)end}})
		function r.send(packet)r.clock+=.3;return r.host:receive(player,packet)end
		function r.eat()
			r.clock+=Fruit.Gap+1
			assert(r.send({kind="shake",tree=1}))
			return r.send({kind="eat",tree=1,x=spot.X,z=spot.Z})
		end
		return r
	end

	test("the host: the tree's stat goes with the claim; fed says +1 of it three times, then Heart only; switch off writes nothing",function()
		local r=rig()
		local stat=Fruit.boostStat(tree)
		for k=1,B.perPet do
			assert(r.eat(),k)
			local fed=r.fired[#r.fired]
			assert(fed.kind=="fed"and fed.xp==Fruit.XP and fed.stat==stat and fed.statXp==B.xp,k)
		end
		assert(r.eat())
		local fed=r.fired[#r.fired]
		assert(fed.kind=="fed"and fed.xp==Fruit.XP and fed.stat==nil and fed.statXp==nil,"the fourth: Heart only")
		for _,s in ipairs(r.stats)do assert(s==stat,"the host always names the tree's stat")end
		assert(xp(r.state,stat)==B.perPet and xp(r.state,"heart")==4*Fruit.XP)
		-- Off: no claim, no write, no answer.
		local off=rig()
		off.on=false
		off.clock+=Fruit.Gap+1
		assert(select(2,off.send({kind="shake",tree=1}))=="Off")
		assert(select(2,off.send({kind="eat",tree=1,x=tree.x+3,z=tree.z}))=="Off")
		assert(off.saves==0 and #off.fired==0 and off.state.fruit==nil and off.state.petStats==nil)
	end)

	return {passed=#cases,cases=cases}
end
