-- Server-wide rare hatch (2026-11-30; Spencer: "something quick to build and push to live is server wide rare hatch
-- notifications etc"): the pure rules (HatchAnnounce), the server's hits from the eggs' own odds and saved records
-- (HatchAnnounceHost), its queue and sends on fakes, and the switch (HatchAnnounceConfig).
-- Usage (Server): require(ServerScriptService.Server.ZZSpecs.RareHatch)(ServerScriptService.Server)
-- Offline: scripts/run_dash_server_specs.py
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local A=require(Shared.HatchAnnounce)
	local UICopy=require(Shared.UICopy)
	local Rack=require(Shared.DailyRack)
	local Paint=require(Shared.PaintRack)
	local Look=require(Shared.LookEggCatalog)
	local Names=require(Shared.NameCatalog)
	local Pets=require(Shared.PetCatalog)
	local Host=require(server.HatchAnnounceHost)
	local Config=require(server.HatchAnnounceConfig)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	test("the threshold (Spencer 2026-12-01): Rare, Epic and Sparkle at 8% or less (his 7% Rare says it); Common and Uncommon never",function()
		assert(A.TopMaxPercent==8 and A.AnyMaxPercent==8)
		for _,ok in ipairs({{"epic",2.152},{"epic",5},{"epic",8},{"epic",.4},{"legendary",1},{"sparkle",1},{"rare",1.2},{"rare",2},{"rare",6},{"rare",7},{"rare",8},{"EPIC",3},
			-- slice R1 (architect row 4): a rarity this build does not know is legendary, never dropped
			{"mythic",1},{"glimmer",.2}})do
			assert(A.eligible(ok[1],ok[2]),ok[1].." "..ok[2])
		end
		for _,no in ipairs({{"epic",8.01},{"epic",16.7},{"legendary",30},{"rare",8.01},{"rare",10},{"rare",11},{"uncommon",1},{"common",.5},
			{"epic",0},{"epic",100},{"epic",0/0},{"epic",math.huge},{"mythic",30},{"",1},{nil,1},{"epic","2"}})do
			assert(not A.eligible(no[1],no[2]),tostring(no[1]).." "..tostring(no[2]))
		end
	end)
	test("the words: the tier word, the item phrase, the exact chance; malformed or not rare enough says nothing",function()
		local function line(word,item,kind,percent)
			return(A.text({kind="hatch",userId=1,name="Sky",item=item,itemKind=kind,word=word,percent=percent}))
		end
		assert(line("epic","Pebble","charm",2/102*100)=="✨ Sky hatched an EPIC Pebble Charm! (1.961%)")
		assert(line("sparkle","Angel Wings","outfit",1)=="✨ Sky hatched a SPARKLE Angel Wings! (1%)")
		assert(line("rare","Bureau","name",1.2)=="✨ Sky hatched a RARE “Bureau” name! (1.2%)")
		assert(line("epic","Thunderbun","name",.4)=="✨ Sky hatched an EPIC “Thunderbun” name! (0.4%)")
		assert(line("epic","Mint Pom Beanie","outfit",2*99/(100*92)*100)=="✨ Sky hatched an EPIC Mint Pom Beanie! (2.152%)")
		assert(line("epic","Scout","plate",3.571)=="✨ Sky hatched an EPIC Scout faceplate! (3.571%)")
		assert(line("epic","Jelly","mat",1.5)=="✨ Sky hatched an EPIC Jelly finish! (1.5%)")
		assert(line("epic","Odd","nonsense",1.5)=="✨ Sky hatched an EPIC Odd! (1.5%)","an unknown kind: the bare name")
		assert(line("rare","Velvet","name",10)==nil and line("uncommon","Velvet","name",1)==nil)
		assert(A.text(nil)==nil)
		for _,bad in ipairs({5,{},{kind="won"},{kind="hatch",word="epic",percent=1,item="X"},
			{kind="hatch",name="",word="epic",percent=1,item="X"},{kind="hatch",name=string.rep("a",41),word="epic",percent=1,item="X"},
			{kind="hatch",name="Sky",word="epic",percent=1,item=string.rep("b",61)},{kind="hatch",name="Sky",word="epic",percent=1,item=7}})do
			assert(A.text(bad)==nil)
		end
		-- every key the words use resolves
		for _,word in ipairs({"rare","epic","sparkle"})do assert(UICopy.has("rareHatch.say."..word),word)end
		for kind in pairs(A.Kinds)do assert(UICopy.has("rareHatch.item."..kind),kind)end
	end)
	test("the packet: the server's DisplayName and the hit; nothing for a bad name, item or a hit under the bar",function()
		local p=A.packet(7,"Sky",{rarity="legendary",percent=1,item="Angel Wings",kind="outfit"})
		assert(p.kind=="hatch"and p.userId==7 and p.name=="Sky"and p.word=="sparkle"and p.percent==1 and p.item=="Angel Wings"and p.itemKind=="outfit")
		assert(A.packet(7,"Sky",{rarity="epic",percent=1,item="X",kind="weird"}).itemKind=="item")
		assert(A.packet("7","Sky",{rarity="epic",percent=1,item="X"})==nil and A.packet(7,nil,{rarity="epic",percent=1,item="X"})==nil)
		assert(A.packet(7,"Sky",{rarity="rare",percent=10,item="X"})==nil and A.packet(7,"Sky",nil)==nil)
	end)
	test("a rack view's hit: units over total for the id it gave; the sparkle row is Sparkle; fixed, owned or absent: nil",function()
		local found
		for day=20000,20120 do
			for _,pet in ipairs(Pets.active)do
				local view=Rack.view(pet.id,day,{},"random",false)
				if view.sparkle and view.sparkle.units>0 then
					for _,row in ipairs(view.items)do if row.rarity=="epic"and row.units>0 then found={view=view,row=row,pet=pet.id,day=day}end end
				end
				if found then break end
			end
			if found then break end
		end
		assert(found,"an outfit day with an epic pick and a sparkle")
		local hit=A.fromView(found.view,found.row.id,"outfit")
		assert(hit.rarity=="epic"and hit.kind=="outfit"and hit.item==found.row.name)
		assert(math.abs(hit.percent-found.row.units/found.view.total*100)<1e-9 and hit.percent>0)
		local s=A.fromView(found.view,found.view.sparkle.id,"outfit")
		assert(s.rarity=="legendary"and math.abs(s.percent-1)<1e-9,"the sparkle pick is a flat 1%")
		assert(A.fromView(found.view,"not-on-it","outfit")==nil)
		local fixed=Rack.view(found.pet,found.day,{},"fixed",false)
		assert(A.fromView(fixed,found.row.id,"outfit")==nil and A.fromView(fixed,fixed.next,"outfit")==nil,"a restricted player's pick never announces")
		local owned=Rack.view(found.pet,found.day,{found.row.id},"random",false)
		assert(A.fromView(owned,found.row.id,"outfit")==nil,"an owned row has no chance")
		-- the Paint Egg: a charm row names its kind
		local paint=Paint.view(found.day,{colours={},mats={}},"random",Look.missing({}))
		for _,row in ipairs(paint.items)do
			if row.kind=="charm"then
				local c=A.fromView(paint,row.id,"item")
				assert(c.kind=="charm"and c.rarity=="epic"and A.eligible(c.rarity,c.percent))
				break
			end
		end
	end)
	test("the host's rack hit: the saved record's tier, the odds before the roll; another egg's record or no odds: nil",function()
		local view={mode="random",total=100,items={{id="a",rarity="epic",units=2,name="Alpha"},{id="b",rarity="common",units=98,name="Beta"}}}
		local hit=Host.rackHit(view,"outfit",{egg="outfit",item="a",rarity="epic"})
		assert(hit.percent==2 and hit.kind=="outfit"and hit.item=="Alpha")
		assert(Host.rackHit(view,"outfit",{egg="toy",item="a",rarity="epic"})==nil and Host.rackHit(nil,"outfit",{egg="outfit",item="a"})==nil)
		assert(Host.rackHit(view,"toy",{egg="toy",item="a",rarity="epic"}).kind=="toy")
		assert(Host.rackHit(view,"outfit",{egg="outfit",item="a",rarity="legendary"}).rarity=="legendary","the save's tier wins")
		assert(Host.rackBefore({},"outfit",{mode="fixed",day=1,petId="pip"})==nil,"fixed: no read")
	end)
	test("the Names Egg: a new random Epic (0.4%) or Rare (1.2%) piece; fixed, duplicate or unknown: nil",function()
		local epic,rare
		for _,id in ipairs(Names.pool())do
			if Names.rarity(id)=="epic"then epic=epic or id elseif Names.rarity(id)=="rare"then rare=rare or id end
		end
		local e=Host.nameHit({kind="egg",mode="r",piece=epic,rarity="epic",dup=false})
		assert(e.kind=="name"and e.item==Names.text(epic)and math.abs(e.percent-.4)<1e-9 and A.eligible(e.rarity,e.percent))
		local r=Host.nameHit({kind="egg",mode="r",piece=rare,dup=false})
		assert(r.rarity=="rare"and math.abs(r.percent-1.2)<1e-9 and A.eligible(r.rarity,r.percent))
		assert(Host.nameHit({kind="egg",mode="f",piece=epic,rarity="epic"})==nil,"a fixed pick")
		assert(Host.nameHit({kind="egg",mode="r",piece=epic,rarity="epic",dup=true})==nil,"a repeat gives nothing")
		assert(Host.nameHit({kind="egg",mode="r",piece="nope"})==nil and Host.nameHit({kind="rename"})==nil and Host.nameHit(nil)==nil)
	end)
	test("the queue: each line waits Hold; one a player each PlayerGap, the rarest held winning; stale lines drop",function()
		local q=A.Queue.new()
		local function hit(p)return{rarity="epic",percent=p,item="X"}end
		assert(q:offer(1,hit(2),0)and not q:offer(1,{rarity="rare",percent=10},0)and not q:offer("1",hit(2),0))
		assert(q:take(A.Hold-.1)==nil,"the hatcher's reveal first")
		local out=q:take(A.Hold)
		assert(out.userId==1 and out.hit.percent==2)
		q:offer(1,hit(3),10);q:offer(1,hit(1),12);q:offer(1,hit(4),13)
		assert(q:take(A.Hold+A.PlayerGap-.1)==nil,"one line a player each 20 s")
		out=q:take(A.Hold+A.PlayerGap)
		assert(out.hit.percent==1,"the rarest held one wins")
		assert(not q:pending())
		q:offer(1,hit(2),100)
		assert(q:take(100+A.Stale+1)==nil and not q:pending(),"a line held past Stale drops")
	end)
	test("the server's limits: ServerGap between lines, ServerMax a window; across players the rarest goes first",function()
		local q=A.Queue.new()
		local function hit(p)return{rarity="epic",percent=p,item="X"}end
		q:offer(1,hit(3),0);q:offer(2,hit(1),0)
		assert(q:take(A.Hold).userId==2,"rarest first")
		assert(q:take(A.Hold+A.ServerGap-.1)==nil)
		assert(q:take(A.Hold+A.ServerGap).userId==1)
		local r=A.Queue.new()
		local t=0
		for user=1,A.ServerMax+2 do r:offer(user,hit(2),0)end
		local sent=0
		for step=0,200 do t=A.Hold+step*.5;if r:take(t)then sent+=1 end;if t>=A.ServerWindow-1 then break end end
		assert(sent==A.ServerMax,"at most ServerMax in the window, got "..sent)
	end)
	test("the host: a fresh hit goes to the audience after the hold; the switch off, a replayed or common hit: nothing",function()
		local now,on,fired,loops=0,true,{},{}
		local h=Host.new({clock=function()return now end,on=function()return on end,audience=function()return{"viewerA","viewerB"}end,
			fire=function(viewer,packet)table.insert(fired,{viewer,packet})end,spawn=function(fn)table.insert(loops,fn)end,
			wait=function()end,warn=function()end})
		local player={UserId=5,DisplayName="Sky"}
		assert(not h:report(player,{rarity="rare",percent=10,item="X"}),"rare at 10% is too common")
		assert(h:report(player,{rarity="epic",percent=2,item="Pebble",kind="charm"}))
		assert(#loops==1 and h.running)
		assert(h:flush()==nil and #fired==0)
		now=A.Hold
		local packet=h:flush()
		assert(packet and packet.name=="Sky"and packet.word=="epic"and #fired==2 and fired[1][1]=="viewerA"and fired[2][2]==packet)
		on=false
		assert(not h:report(player,{rarity="epic",percent=2,item="Pebble",kind="charm"}),"switched off")
		on=true
		assert(not h:report({UserId=6,DisplayName=""},{rarity="epic",percent=2,item="Pebble"}),"no name, no line")
		-- a throwing fire never stops the others
		local h2=Host.new({clock=function()return 100 end,on=function()return true end,audience=function()return{"a","b"}end,
			fire=function(viewer)if viewer=="a"then error("gone")end;table.insert(fired,viewer)end,spawn=function()end,wait=function()end,warn=function()end})
		h2:report(player,{rarity="epic",percent=2,item="Pebble"})
		h2.queue.held[5].ready=0
		assert(h2:flush()and fired[#fired]=="b")
	end)
	test("the switch: FeatureFlags.RareHatchAnnounce is the ceiling (default on); rare_hatch_say false is off; /rarehatch",function()
		assert(require(Shared.FeatureFlags).RareHatchAnnounce==true,"ships on")
		assert(A.ceiling({flags={RareHatchAnnounce=true}})and not A.ceiling({flags={}}))
		assert(A.resolve(nil,nil,true)==true and A.resolve(false,nil,true)==false and A.resolve("false",nil,true)==true)
		assert(A.resolve(false,true,true)==true and A.resolve(true,false,true)==false and A.resolve(true,true,false)==false)
		local p=Config.parse(" /RAREHATCH Off ")
		assert(p.feature=="rarehatch"and p.value==false and Config.parse("/rarehatch clear").value==nil and Config.parse("/rarehatch on").value==true)
		for _,odd in ipairs({"/rarehatch","/rarehatch maybe","rarehatch on","/catchup on",5})do assert(Config.parse(odd)==nil,tostring(odd))end
		-- on a fake ConfigService: on before it loads, then the key
		local held,attr={},{}
		local snap={GetValue=function(_,key)return if key==A.Key then false else nil end,Refresh=function()end,
			UpdateAvailable={Connect=function()end}}
		local c=Config.new({service=function()return{GetConfigAsync=function()return snap end}end,now=function()return 0 end,
			ceiling=function()return true end,hold=function(v)table.insert(held,v)end,set=function(n,v)attr[n]=v end,
			wait=function()end,spawn=function(fn)fn()end,warn=function()end})
		c.start()
		assert(held[1]==true,"on before the config loads")
		assert(held[#held]==false and attr[A.Attribute]==false,"rare_hatch_say = false turns it off")
		assert(c.command("/rarehatch on")and held[#held]==true)
	end)
	return{passed=#cases,cases=cases}
end
