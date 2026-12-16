-- v2 pet names (NameCatalog, NameState, HatchProgress.nameEggBuy / setPetName / catchUpNames).
-- Isolated adapters only; no DataStore.
-- Usage (Server): require(ServerScriptService.Server.ZZSpecs.PetNames)(ServerScriptService.Server)
return function(server)
	local H=require(server.HatchProgress)
	local N=require(server.NameState)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local C=require(Shared.NameCatalog)
	local Stat=require(Shared.StatCatalog)
	local Eggs=require(Shared.EggCatalog)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local pip=Eggs.bit("pip")
	local function fixture(seed,start)
		local db,c={},{now=start or 1700000000,serial=0,rand={}}
		local adapter={
			now=function()return c.now end,
			guid=function()c.serial+=1;return "op"..c.serial end,
			random=function()return if #c.rand>0 then table.remove(c.rand,1)else .1 end,
			wait=function()end,
			update=function(key,transform)
				local value=transform(copy(db[key]))
				if value then db[key]=copy(value)end
				if c.throwAfter then c.throwAfter=false;error("ambiguous: committed but the reply was lost")end
				return copy(value)
			end,
		}
		if seed then db.player_1=seed end
		return H.load(1,{rank=1},adapter),db,c
	end
	local NONE={}
	local function reseed(db,fields)
		local seed=copy(db.player_1)
		for key,value in pairs(fields)do seed.hatching[key]=if value==NONE then nil else value end
		seed.hatching.lease={token="",expiresAt=0};return seed
	end
	local function ready(fields,nectar)
		local _,db,c=fixture()
		local f={inventoryMask=pip,nectar=nectar or 200}
		for k,v in pairs(fields or {})do f[k]=v end
		c.now+=200
		local h,db2,c2=fixture(reseed(db,f),c.now)
		assert(h.status=="Ready","load "..tostring(h.status))
		return h,db2,c2
	end
	local function owns(h,id)return table.find(N.owned(h.state),id)~=nil end
	local function quote(h)return H.public(h).names.quoteKey end

	-- Frozen at ship: these ids, in this order, must stay a prefix of the catalogue (append only).
	local Golden={"biscuit","puddle","tuesday","parade","button","sprinkle",
		"velvet","sidequest","bureau","mooncrumb","almost","marmalade","teacup","thunderbun","noodle","overture",
		"pocketful","moonboots","crumpet","detour","waffle","stardust","dumpling","keepsake","apricot","afterparty",
		"cuddle","sweetpea","heartsong","bonk","mighty","thunderpaw","fizz","sparky","lightning","boing","hopscotch","moonbounce",
		"zoomies","speedy","rocket","hmm","clever","professor","sprout","bloom","starbloom","champion","dogear","bookworm","footnote","librarian",
		-- beta 61 row 15: the Names Egg's pool 2
		"pickle","pudding","bramble","maple","clover","pebble","tumble","peapod","marshmallow","snickerdoodle",
		"splash","pretzel","lantern","sunday","mittens","rumpus","gazebo","hiccup","somewhat","encore",
		-- batch 2 lane C: the level top-up's stat pieces (75 / 99) and the golden guest's Golden
		"darling","starheart","boulder","titan","dynamo","supernova","skyhop","cloudleap","whoosh","comet","genius","wizard","golden"}
	-- 3: beta 62 row 8, the random egg rolls over every piece; 4: beta (63) row 8, by rarity, no refund
	local GoldenPool={version=4,price=8,count=40}
	-- The unit that rolls `id` on the weighted pool (the middle of its band of the exact integer weights).
	local function unitFor(id)
		local before=0
		for _,other in ipairs(C.pool())do
			if other==id then return (before+C.weight(id)/2)/C.odds().total end
			before+=C.weight(other)
		end
		error("not in the pool: "..tostring(id))
	end

	test("catalogue: golden ids are a frozen prefix, 85 pieces in six lanes, egg order is the egg lane",function()
		for i,id in ipairs(Golden)do assert(C.Pieces[i]and C.Pieces[i].id==id,"piece "..i.." changed: "..tostring(C.Pieces[i]and C.Pieces[i].id))end
		assert(#C.Pieces==85) -- batch 2 lane C: 72 + 12 top-up + Golden
		assert(C.LaneCount.starter==6 and C.LaneCount.egg==40 and C.LaneCount.stat==30 and C.LaneCount.keeper==4 and C.LaneCount.book==4 and C.LaneCount.guest==1)
		for i=1,20 do assert(C.EggOrder[i]==Golden[6+i])end
		for i=21,40 do assert(C.EggOrder[i]==Golden[52+i-20],"pool 2 after the first 20: "..tostring(C.EggOrder[i]))end
		local texts={}
		for _,piece in ipairs(C.Pieces)do local t=string.lower(piece.text);assert(not texts[t],"one piece per word: "..t);texts[t]=true end
		-- A pool change (membership, retirement, price) must bump PoolVersion.
		local active=0;for _,id in ipairs(C.EggOrder)do if not C.ById[id].retired then active+=1 end end
		if active~=GoldenPool.count or C.Price~=GoldenPool.price then assert(C.PoolVersion>GoldenPool.version,"bump PoolVersion")end
		for _,piece in ipairs(C.Pieces)do
			assert(#piece.id<=24 and piece.id:match("^[a-z]+$"),piece.id)
			-- 10 letters or fewer, but Marshmallow and Snickerdoodle (beta 61: the labels shrink to fit them)
			assert(#piece.text<=10 or piece.id=="marshmallow"or piece.id=="snickerdoodle","pieces stay at 10 letters or fewer: "..piece.text)
			assert(piece.text:match("^%u%l+$"),"one capitalised word: "..piece.text)
		end
	end)

	test("catalogue: display, validChoice, earned rules (best pet total, any pet level, distinct book claims)",function()
		assert(C.display({"biscuit","sprout"},"Bear")=="Biscuit Sprout"and C.display({"velvet"},"Bear")=="Velvet")
		assert(C.display({"biscuit","nope"},"Bear")=="Bear"and C.display({},"Bear")=="Bear"and C.display(nil,"Bear")=="Bear")
		assert(C.validChoice({"biscuit"},{"biscuit"})and C.validChoice({},{}))
		assert(select(2,C.validChoice({"biscuit","biscuit"},{"biscuit"}))=="SamePiece")
		assert(select(2,C.validChoice({"velvet"},{"biscuit"}))=="NotOwned")
		assert(select(2,C.validChoice({"zzz"},{"zzz"}))=="UnknownPiece")
		assert(select(2,C.validChoice({"biscuit","puddle","parade"},{"biscuit","puddle","parade"}))=="InvalidName")
		local function lv(t)local r={};for _,s in ipairs(Stat.Order)do r[s]=t[s]or 1 end;return r end
		-- Two pets at total 40 each: no Sprout (60 is the best pet's total, not a sum).
		local e=C.earnedIds({levels={lv({heart=10,power=10,energy=10,jump=5}),lv({heart=10,power=10,energy=10,jump=5})},claimed=0})
		assert(table.find(e,"cuddle")and table.find(e,"bonk")and table.find(e,"fizz")and not table.find(e,"sprout")and not table.find(e,"boing"))
		e=C.earnedIds({levels={lv({speed=25,heart=20,power=20})},claimed=12})
		assert(table.find(e,"zoomies")and table.find(e,"speedy")and not table.find(e,"rocket")and table.find(e,"sprout"))
		assert(table.find(e,"dogear")and table.find(e,"bookworm")and table.find(e,"footnote")and not table.find(e,"librarian"))
		e=C.earnedIds({levels={lv({jump=99})},claimed=0})
		assert(table.find(e,"champion")and table.find(e,"moonbounce"))
		-- fixed: the first; random (beta (63) row 8): by rarity weight (teacup common 18, velvet uncommon 12, sidequest epic 2)
		local list={"teacup","velvet","sidequest"}
		assert(C.pick({"a","b","c"},"fixed",.9)=="a")
		assert(C.pick(list,"random",0)=="teacup"and C.pick(list,"random",17.99/32)=="teacup"and C.pick(list,"random",18/32)=="velvet")
		assert(C.pick(list,"random",29.99/32)=="velvet"and C.pick(list,"random",30/32)=="sidequest"and C.pick(list,"random",.999999)=="sidequest")
		assert(C.pick(list,"random",1)=="sidequest","clamped")
		assert(C.pick({"a","b","c"},"random",.5)==nil and C.pick(list,"random",0/0)==nil,"no weights / no unit: no roll")
	end)

	test("load: an old save gets the six starters once; no pet, no pieces; earned pieces granted at load",function()
		local h=ready()
		for _,id in ipairs(C.starterIds())do assert(owns(h,id),id)end
		assert(h.state.names.starter==1 and #N.owned(h.state)==6)
		local h0=ready({inventoryMask=0,names=NONE})
		assert(#N.owned(h0.state)==0)
		local h2=ready({petStats={pip={speed=Stat.xpFor(25),heart=Stat.xpFor(10)}},statsSeed=1,book={found=0,claimed={"balls.25","toys.25"}}})
		assert(owns(h2,"zoomies")and owns(h2,"speedy")and owns(h2,"cuddle")and not owns(h2,"rocket"))
		assert(owns(h2,"dogear")and not owns(h2,"bookworm"),"two claims: Dogear only")
	end)

	test("transact: a save whose stats rose gets the piece in the same write as any operation",function()
		local h,db=ready()
		assert(not owns(h,"boing"))
		db.player_1.hatching.petStats={pip={jump=Stat.xpFor(10)}}
		h.state.petStats={pip={jump=Stat.xpFor(10)}}
		local ok,why=H.setPetName(h,"pip",{"biscuit"})
		assert(ok,why)
		assert(owns(h,"boing")and table.find(db.player_1.hatching.names.owned,"boing"))
		-- Retuning XP down never takes the piece away.
		db.player_1.hatching.petStats={pip={jump=0}};h.state.petStats={pip={jump=0}}
		assert(H.setPetName(h,"pip",{"puddle"}))
		assert(owns(h,"boing"))
	end)

	test("catchUp: an error is contained (old value restored), an invalid result is restored",function()
		local h=ready()
		local state=copy(h.state)
		local before=copy(state.names)
		state.book={claimed=setmetatable({},{__index=function()error("boom")end,__len=function()error("boom")end})}
		local added=H.catchUpNames(state)
		assert(#added==0 and #state.names.owned==#before.owned)
		local s2=copy(h.state);s2.names.owned={}
		for i=1,N.OwnedStored do s2.names.owned[i]="junk"..i end
		H.catchUpNames(s2)
		assert(#s2.names.owned==N.OwnedStored and N.valid(s2))
	end)

	test("Names Egg (restricted): the fixed next piece, debit, receipt, replay is AlreadySaved, reuse is OperationConflict",function()
		local h=ready(nil,20)
		local pub=H.public(h).names
		assert(pub.mode=="fixed"and pub.next=="velvet"and #pub.remaining==#C.EggOrder and #C.EggOrder==40)
		local ok,why,receipt=H.nameEggBuy(h,"n1",pub.quoteKey)
		assert(ok and why=="Saved"and receipt.piece=="velvet"and receipt.cost==8 and receipt.digest==nil,tostring(why))
		assert(h.state.nectar==12 and owns(h,"velvet"))
		local ok2,why2,r2=H.nameEggBuy(h,"n1",pub.quoteKey)
		assert(ok2 and why2=="AlreadySaved"and r2.piece=="velvet"and h.state.nectar==12)
		assert(select(2,H.nameEggBuy(h,"n1",quote(h)))=="OperationConflict")
		-- A stale quote with a new op is PoolChanged, no charge.
		assert(select(2,H.nameEggBuy(h,"n2",pub.quoteKey))=="PoolChanged"and h.state.nectar==12)
		assert(H.public(h).names.next=="sidequest")
		assert(H.nameEggBuy(h,"n3",quote(h)))
		assert(owns(h,"sidequest")and h.state.nectar==4)
		assert(select(2,H.nameEggBuy(h,"n4",quote(h)))=="NeedStars"and h.state.nectar==4)
	end)

	-- Beta (62) row 8 (Spencer: "we should not be guaranteed to get a new piece every time"); beta (63) row 8 (Spencer:
	-- "repeats with no refunds" / "and rarities for names too").
	test("Names Egg (random): one piece of the whole pool by rarity; a repeat costs 8 and gives nothing back; all owned rests",function()
		local h,db,c=ready(nil,1000)
		h.restricted=false
		local pub=H.public(h).names
		assert(pub.mode=="random"and pub.next==nil and pub.poolSize==40 and pub.refund==nil and pub.poolWeight==500,"no refund in the snapshot")
		assert(C.Refund==nil and C.refundOf==nil and C.poolSize==nil,"the refund and the equal pool size are gone")
		assert(#C.pool()==40 and C.odds().total==500)
		-- encore is uncommon, last in the pool: the top of the unit range rolls it
		c.rand={.999}
		local ok,why,receipt=H.nameEggBuy(h,"r1",pub.quoteKey)
		assert(ok and why=="Saved"and receipt.piece=="encore"and receipt.mode=="r"and receipt.rarity=="uncommon",tostring(why))
		assert(receipt.dup==false and receipt.refund==0 and receipt.cost==8,"a new piece: dup=false, refund=0")
		assert(h.state.nectar==992 and owns(h,"encore"))
		-- The same unit again: encore is owned, so it is a repeat. The pool is every piece, not the pieces left.
		local owned=#N.owned(h.state)
		c.rand={.999}
		local ok2,why2,dup=H.nameEggBuy(h,"r2",quote(h))
		assert(ok2 and why2=="Saved"and dup.piece=="encore"and dup.dup==true and dup.refund==0 and dup.cost==8,tostring(why2))
		assert(h.state.nectar==992-8 and db.player_1.hatching.nectar==984,"the full price, nothing back")
		assert(#N.owned(h.state)==owned,"a repeat adds nothing to owned")
		local saved=N.receipt(db.player_1.hatching,"r2")
		assert(saved.dup==true and saved.refund==nil and saved.rarity=="uncommon"and saved.digest~=nil,"the saved receipt: dup, rarity, no refund")
		-- Replay: AlreadySaved, the same receipt, no second debit.
		local ok3,why3,again=H.nameEggBuy(h,"r2",dup and quote(h))
		assert(not ok3 and why3=="OperationConflict","a new quote under the same op conflicts")
		ok3,why3,again=H.nameEggBuy(h,"r2","x")
		assert(not ok3 and why3=="OperationConflict")
		local key2=saved.digest:sub(6)
		ok3,why3,again=H.nameEggBuy(h,"r2",key2)
		assert(ok3 and why3=="AlreadySaved"and again.dup==true and again.refund==0 and h.state.nectar==984,tostring(why3))
		-- The quote pins the mode: a policy flip makes the old quote PoolChanged.
		local key=quote(h);h.restricted=true
		assert(select(2,H.nameEggBuy(h,"r3",key))=="PoolChanged")
		h.restricted=false
		-- A pool 3 quote (shown under beta 62's equal odds and refund) is PoolChanged, no charge.
		local old=string.gsub(quote(h),"^4|","3|")
		assert(old~=quote(h)and select(2,H.nameEggBuy(h,"r4",old))=="PoolChanged"and h.state.nectar==984)
		-- The weight total is in the quote: a retuned weight is a changed pool.
		assert(string.match(quote(h),"|500$"),quote(h))
		assert(select(2,H.nameEggBuy(h,"r5",(string.gsub(quote(h),"|500$","|528"))))=="PoolChanged"and h.state.nectar==984)
		-- Every piece once (its unit band): new pieces add, repeats only cost, each receipt carries its rarity.
		local spent=0
		for i,id in ipairs(C.pool())do
			local had=owns(h,id)
			if #H.public(h).names.remaining==0 then break end
			c.rand={unitFor(id)}
			local okI,_,r=H.nameEggBuy(h,"rr"..i,quote(h))
			assert(okI and r.piece==id and r.dup==had and r.rarity==C.rarity(id)and r.refund==0,id)
			spent+=8
		end
		local seen={};for _,id in ipairs(N.owned(h.state))do assert(not seen[id],"owned stays a set "..id);seen[id]=true end
		for _,id in ipairs(C.EggOrder)do assert(seen[id])end
		assert(h.state.nectar==984-spent and #H.public(h).names.remaining==0)
		-- All owned: the random egg rests too (no 8 Stars for a certain repeat): AllOwned, no charge.
		local before=h.state.nectar
		c.rand={.3}
		assert(select(2,H.nameEggBuy(h,"r99",quote(h)))=="AllOwned"and h.state.nectar==before)
		h.restricted=true
		assert(select(2,H.nameEggBuy(h,"f99",quote(h)))=="AllOwned"and h.state.nectar==before)
	end)

	test("Names Egg (random): the roll follows the disclosed weights exactly (every unit band, 500 units)",function()
		-- Walk the unit range in 500 equal steps: each piece is hit exactly its weight's number of times.
		local hits={}
		for k=0,499 do
			local id=C.pick(C.pool(),"random",(k+.5)/500)
			hits[id]=(hits[id]or 0)+1
		end
		local total=0
		for _,id in ipairs(C.pool())do
			assert(hits[id]==C.weight(id),id.." "..tostring(hits[id]))
			total+=hits[id]
		end
		assert(total==500)
		local w=C.weights()
		assert(w.common==18 and w.uncommon==12 and w.rare==6 and w.epic==2,"the daily eggs' weights")
	end)

	test("Names Egg: a repeat whose reply is lost is Retrying; the same op replays its receipt, one debit",function()
		local h,db,c=ready(nil,40)
		h.restricted=false
		c.rand={0}
		assert(H.nameEggBuy(h,"d1",quote(h)))
		assert(owns(h,"velvet")and h.state.nectar==32,"unit 0 rolls the pool's first piece")
		local key=quote(h)
		c.rand={0};c.throwAfter=true
		local ok,why=H.nameEggBuy(h,"d2",key)
		assert(not ok and why=="Retrying",tostring(why))
		assert(db.player_1.hatching.nectar==24,"the write committed: -8, nothing back")
		local ok2,why2,receipt=H.nameEggBuy(h,"d2",key)
		assert(ok2 and receipt and receipt.dup==true and receipt.refund==0 and receipt.piece=="velvet",tostring(why2))
		assert(h.state.nectar==24 and db.player_1.hatching.nectar==24,"never charged twice")
		local ok3,why3,r3=H.nameEggBuy(h,"d2",key)
		assert(ok3 and why3=="AlreadySaved"and r3.dup==true and h.state.nectar==24)
		-- A restricted player never gets a repeat: the next unowned piece.
		h.restricted=true
		local _,_,f=H.nameEggBuy(h,"d3",quote(h))
		assert(f.piece=="sidequest"and f.dup==false and f.refund==0 and f.rarity=="epic"and h.state.nectar==16)
	end)

	test("Names Egg: a beta 62 receipt (refund 4, no rarity) still loads and replays as it was saved",function()
		local h=ready({names={owned={"velvet"},serial=1,receipts={{op="old1",kind="egg",digest="name:3|8|r|40||0",piece="velvet",cost=8,mode="r",dup=true,refund=4}}}})
		assert(h.status=="Ready")
		local r=N.publicReceipt(N.receipt(h.state,"old1"))
		assert(r.dup==true and r.refund==4 and r.rarity=="uncommon","kept, with the catalogue's rarity")
		local ok,why,again=H.nameEggBuy(h,"old1","3|8|r|40||0")
		assert(ok and why=="AlreadySaved"and again.piece=="velvet","an old op replays read-only (no second debit or refund)")
		assert(not N.valid({names={receipts={{op="x",kind="egg",rarity=string.rep("r",17)}}}}),"a rarity past its stored bound")
	end)
	test("Names Egg: a commit whose reply is lost is Retrying; a new op is Pending; the same op replays, one debit",function()
		local h,db,c=ready(nil,20)
		local key=quote(h)
		c.throwAfter=true
		local ok,why=H.nameEggBuy(h,"t1",key)
		assert(not ok and why=="Retrying",tostring(why))
		assert(db.player_1.hatching.nectar==12,"the write committed")
		assert(select(2,H.nameEggBuy(h,"t2",key))=="Pending")
		local ok2,why2,receipt=H.nameEggBuy(h,"t1",key)
		assert(ok2 and receipt and receipt.piece=="velvet",tostring(why2))
		assert(h.state.nectar==12 and db.player_1.hatching.nectar==12 and #N.owned(h.state)==7)
		local ok3,why3=H.nameEggBuy(h,"t1",key)
		assert(ok3 and why3=="AlreadySaved"and h.state.nectar==12)
		-- A rename whose reply is lost resumes the same write.
		c.throwAfter=true
		assert(select(2,H.setPetName(h,"pip",{"velvet"}))=="Retrying")
		assert(H.setPetName(h,"pip",{"velvet"}))
		assert(N.petName(h.state,"pip")[1]=="velvet")
	end)

	test("rename: owned distinct pieces only, unowned pet refused, same name Unchanged, clear, public ids only",function()
		local h=ready(nil,20)
		assert(select(2,H.setPetName(h,"pip",{"velvet"}))=="NotOwned")
		assert(select(2,H.setPetName(h,"pip",{"biscuit","biscuit"}))=="SamePiece")
		assert(select(2,H.setPetName(h,"pip",{"nope"}))=="UnknownPiece")
		assert(select(2,H.setPetName(h,"pip",{"biscuit","puddle","parade"}))=="InvalidName")
		assert(select(2,H.setPetName(h,"blip",{"biscuit"}))=="Unowned")
		local rev=h.state.revision
		assert(H.setPetName(h,"pip",{"biscuit","parade"}))
		assert(h.state.revision==rev+1)
		local ok,why=H.setPetName(h,"pip",{"biscuit","parade"})
		assert(ok and why=="Unchanged"and h.state.revision==rev+1)
		local public=N.publicNames(h.state)
		assert(public.v==1 and public.pets.pip[1]=="biscuit"and public.pets.pip[2]=="parade")
		assert(H.public(h).names.petNames.pip[2]=="parade")
		assert(H.setPetName(h,"pip",{}))
		assert(h.state.petNames==nil and next(N.publicNames(h.state).pets)==nil)
	end)

	test("tolerant load: unknown ids and fields kept, malformed parts repaired, never a failed load",function()
		local h=ready({names={owned={"biscuit","later_piece","biscuit",7},serial=-3,receipts={{op="x",kind="egg"},"bad",{op="y",kind="egg",dup="yes"},{op="z",kind="egg",dup=true,refund=-4}},extra={keep=true}},
			petNames={pip={"biscuit","later_piece"},blip="bad",[5]={"x"}}})
		assert(h.status=="Ready")
		assert(owns(h,"later_piece")and h.state.names.extra.keep==true,"unknown kept")
		local n=0;for _,id in ipairs(h.state.names.owned)do if id=="biscuit"then n+=1 end end
		assert(n==1,"deduped")
		assert(h.state.names.serial==0 and #h.state.names.receipts==1)
		assert(h.state.petNames.pip[2]=="later_piece"and h.state.petNames.blip==nil)
		assert(C.display(h.state.petNames.pip,"Bear")=="Bear","unknown piece shows the species name")
		local h2=ready({names="garbage",petNames=7})
		assert(h2.status=="Ready"and #N.owned(h2.state)==6 and h2.state.petNames==nil)
		-- A later build may store up to 4 ids per pet and longer ids: still valid here.
		assert(N.valid({petNames={pip={"a","b","c","d"}},names={owned={string.rep("a",40)}}}))
		assert(not N.valid({petNames={pip={"a","b","c","d","e"}}}))
	end)

	print(("[PetNames] %d passed: %s"):format(#cases,table.concat(cases," | ")))
	return {passed=#cases,cases=cases}
end
