-- Garden Dash across versions (V3-DASH-BUILD-PLAN-2026-11-22, S6). Offline only (scripts/run_dash_server_specs.py), where
-- `offline` holds three trees: new (this one), base (the commit the slice starts from) and live (the published
-- build). Off-parity byte for byte as JSON, and the live build loads a new save and back.
return function(_,offline)
	local new,base,live,encode=offline.new,offline.base,offline.live,offline.encode
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local function open(tree,db,c)
		local H=tree.require(tree.server.HatchProgress)
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "op"..c.serial end,random=function()return .37 end,wait=function()end,
			update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		return H.load(1,{rank=1},adapter),H
	end
	local function dashOn(on)local Dash=new.require(new.shared.Dash);Dash.inject(if on then{flags={GardenDash=true},studio=true}else nil)end
	local RACE={kind="race",mode="fun",place=2,us=35000000,inputs=9,seed=1,prize=true}
	local function play(tree)
		-- Beta (25): the default faceplate moved to Cloud Glass. This spec is about Dash parity, so the new tree
		-- plays with the base build's default ("sherbet") and the bytes still compare.
		local Themes=tree==new and new.require(new.shared.DeckThemes)or nil
		local themeDefault=Themes and Themes.Default
		if Themes then Themes.Default="sherbet"end
		local db,c,out={},{now=1700000000,serial=0},{}
		local h,H=open(tree,db,c)
		-- Beta 61 row 15: the Names Egg's pool grew (NameCatalog PoolVersion 2, 40 pieces), so its card's pool fields
		-- (remaining, poolSize, poolVersion, quoteKey) are left out of the snapshot on both trees; PetNames spec covers them.
		-- Beta 62 row 8: so is `refund` (a duplicate's Stars back, PoolVersion 3). Beta (63) row 8: and `poolWeight` (the
		-- rarity weights' total, PoolVersion 4; refund is gone).
		-- Live release (2026-11-30): this fixture is an existing save (a legacy rank 1 profile: the Bear, no gifts, no
		-- welcomeGift), so this build graduates it at load on every switch (TeachMarks.existingSave). That teachMask is
		-- left out of the new tree's snapshots and saves; ExistingSaves spec covers it.
		local Teach=if tree==new then new.require(new.shared.TeachMarks)else nil
		local function graduation(m)
			-- A simpler start (2026-12-26): and it is an existing player's, so `allOpen` is set in the same load (UnlocksCrossVersion)
			if Teach~=nil and Teach.has(m,"allOpen")then m-=Teach.bit("allOpen")end
			return Teach~=nil and m~=nil and(m==Teach.doneBits()or m==Teach.with(Teach.doneBits(),"deckTour"))
		end
		local function public()
			local p=copy(H.public(h))
			if graduation(p.teachMask)then p.teachMask=nil end
			-- Weekly Daily egg (FeatureFlags.DeckDailyEgg): its snapshot block is this build's own (DeckDailyEgg spec covers it)
			if type(p)=="table"then p.dailyEgg=nil end
			-- Deck v2 learn (FeatureFlags.DeckLearn): `dailyPlayed` is this build's own too (DeckDailyEgg spec covers it)
			if type(p)=="table"then p.dailyPlayed=nil end
			-- A simpler start: `unlocksAll` is this build's own (UnlocksCrossVersion spec covers it)
			if type(p)=="table"then p.unlocksAll=nil end
			if type(p)=="table"and type(p.names)=="table"then
				p.names.remaining=nil;p.names.poolSize=nil;p.names.poolVersion=nil;p.names.quoteKey=nil;p.names.next=nil;p.names.refund=nil
				p.names.poolWeight=nil
			end
			return p
		end
		local function saves()
			local s=copy(db)
			if s.player_1 and s.player_1.hatching and graduation(s.player_1.hatching.teachMask)then s.player_1.hatching.teachMask=nil end
			return s
		end
		local function note(...)table.insert(out,encode({...}));table.insert(out,encode(public()));table.insert(out,encode(saves()))end
		note(h.status)
		for day=1,3 do
			note(H.award(h,h.nextRunSeq,8,{family="pip",day=tostring(19680+day),success=true,clean=false,score=900,chain=4,clears=2,drops=24}))
			h.nextRunSeq+=1
			note(H.command(h,"daily",nil,h.state.revision));note(H.parkPlay(h,"park"..day,4,"pip",1));note(H.coachMark(h,day))
			note(H.command(h,"hatch","meadow",h.state.revision));note(H.command(h,"ack",nil,h.state.revision))
			note(H.statEggBuy(h,"egg"..day,"pip",true,""));note(H.renew(h))
			c.now+=86400;db.player_1.hatching.lease.expiresAt=c.now+60
		end
		note(H.release(h))
		if Themes then
			Themes.Default=themeDefault
			-- Cloud Glass is a free starter now, so the Book's Faceplates page lists one plate fewer (12, was 13).
			for i,line in ipairs(out)do out[i]=string.gsub(line,'("name":"Faceplates",[^{}]-"total":)12','%113')end
			-- Beta (60) note 6: retired bases (Blush Stickers) leave the Book's Wardrobe page, one per pet that has one.
			local Wear,Pets=new.require(new.shared.WearableCatalog),new.require(new.shared.PetCatalog)
			local retired=0
			for _,pet in ipairs(Pets.active)do
				for _,item in ipairs(Wear.forPet(pet.id,math.huge).order)do if not item.variant and Wear.Retired[item.id]then retired+=1 end end
			end
			for i,line in ipairs(out)do
				out[i]=string.gsub(line,'("name":"Wardrobe",[^{}]-"total":)(%d+)',function(head,total)return head..tostring(tonumber(total)+retired)end)
			end
		end
		-- Retention R1 (2026-12-03): the lease renew and release now stamp the save's `lastAt` (an additive field the base
		-- build never writes); everything else must still match byte for byte.
		for i,line in ipairs(out)do out[i]=string.gsub(line,'"lastAt":%d+,?',"")end
		-- Slice H1 (2026-12-13): every hatching write carries the writing build's stamp (`build`), additive too.
		for i,line in ipairs(out)do out[i]=string.gsub(line,'"build":%d+,?',"")end
		-- Slice H3: the lease lasts 150 s (was 90): its expiry is the lease's own clock, not the player's data.
		for i,line in ipairs(out)do out[i]=string.gsub(line,'("lease":{"expiresAt":)%d+','%10')end
		return out
	end
	test("off: every reply, snapshot and save of a three-day script is the base build's, byte for byte",function()
		dashOn(false)
		local a,b=play(base),play(new);assert(#a==#b and #a>60)
		for i=1,#a do assert(a[i]==b[i],"step "..i.."\n"..a[i].."\n"..b[i])end
	end)
	test("on, nobody racing: saves are still the base build's byte for byte; snapshots add only the dash block",function()
		dashOn(true);local b=play(new);dashOn(false);local a=play(base)
		assert(#a==#b)
		local blocks=0
		for i=1,#a do
			local stripped,n=string.gsub(b[i],'"dash":{.-"weekRibbons":%d+},',"");blocks+=n
			assert(a[i]==stripped,"step "..i.."\n"..a[i].."\n"..stripped)
		end
		assert(blocks>20)
	end)
	test("off: twelve pets in and around both parks for five minutes: no Dash in any garden snapshot, the base build's fields",function()
		local function garden(tree)
			local Garden=tree.require(tree.server.GardenState);local Park=tree.require(tree.server.ParkDirector);local Layout=tree.require(tree.shared.ParkLayout)
			local now,seed,out,inputs=1000,9,{},{}
			local function at(id,t)
				local centre=if id%3==0 then Vector3.new(60,0,20)else Layout.Sites[id%#Layout.Sites+1].Center
				local x,z=centre.X+math.sin(id+t*.05)*6,centre.Z+math.cos(id*2+t*.03)*5
				return Vector3.new(x,Layout.ground(x,z),z)
			end
			for id=1,12 do inputs[id]={petId="pip",owned=true,alive=true,characterId=1,petGeneration=0,mode="Room",yaw=0,charmVisible=id%2==0}end
			local g=Garden.new({sharedToyEnabled=false,now=function()return now end,publish=function(s)table.insert(out,encode(s))end,validFocus=function()return true end})
			Park.attach(g,{enabled=true,random=function()seed=(seed*1103515245+12345)%2147483648;return seed/2147483648 end,finished=function()end})
			for step=1,600 do
				now+=.5
				for id,input in pairs(inputs)do
					input.anchor=at(id,now);input.position=input.anchor+Vector3.new(0,3,0)
					input.mode=if id==5 and step%120<20 then "Board"else "Room";input.alive=not(id==6 and step%200<6)
				end
				g:step(.5,table.clone(inputs))
				if step%40==0 then g:focus(2,{kind="focus",seq=step,petId="pip"})end
			end
			return out
		end
		-- The Hollow (ParkLayout, WORLD-ALIVE-LOOK 2) is a beta-or-Studio place gate and the mocks answer IsStudio true:
		-- this build is compared as a live server loads it, with the old grove (a fresh tree, ParkLayout required off Studio).
		local liveNew=offline.fresh("new")
		local RunService=offline.services.RunService;local studio=RunService.IsStudio
		RunService.IsStudio=function()return false end
		local ok,Layout=pcall(liveNew.require,liveNew.shared.ParkLayout)
		RunService.IsStudio=studio
		assert(ok,"ParkLayout off Studio failed to load: "..tostring(Layout))
		assert(not Layout.HollowOn,"ParkLayout off Studio keeps the old grove")
		assert(not Layout.TopLawnOn and Layout.Glade==nil and not Layout.ById.grove.Terrace,"off Studio: no Top Lawn, no Paw Glade")
		-- Beta (34) changes how pets walk (park walks round the toys, ParkRoute; eased legs and gentler turns, GardenActivity),
		-- so a garden snapshot is no longer the base build's byte for byte. With the Dash off it still carries no Dash: no
		-- dash key in any snapshot, exactly the base build's snapshot fields, and as many snapshots within 10%.
		local a,b=garden(base),garden(liveNew);assert(#b>400 and math.abs(#a-#b)<=#a*.1,"snapshots "..#a.." vs "..#b)
		local function fields(list)
			local set,names={},{}
			for _,snapshot in ipairs(list)do for name in string.gmatch(snapshot,'"([%a_]+)":')do
				if not set[name]then set[name]=true;table.insert(names,name)end
			end end
			table.sort(names)
			return table.concat(names,",")
		end
		assert(fields(a)==fields(b),"snapshot fields\n"..fields(a).."\n"..fields(b))
		for i,snapshot in ipairs(b)do assert(not string.find(snapshot,'"dash"',1,true),"snapshot "..i.." carries the Dash")end
	end)
	test("a save with races in it: the live build loads it, plays, keeps the field exactly, and this build carries on",function()
		dashOn(true);local db,c={},{now=1700000000,serial=0}
		local h,H=open(new,db,c);for i=1,3 do assert(H.dashResults(h,"f"..i,{RACE,{kind="trial",mode="trial",place=1,us=31000000,inputs=9,seed=2,prize=true}}))end
		assert(H.release(h));c.now+=1
		local field=encode(db.player_1.hatching.dash);local wallet=db.player_1.hatching.nectar
		local old,L=open(live,db,c);assert(old.status=="Ready"and old.state.nectar==wallet,old.status)
		assert(L.valid(old.state)and L.parkPlay(old,"p",1,"pip")and L.public(old).dash==nil and encode(db.player_1.hatching.dash)==field)
		assert(L.award(old,old.nextRunSeq,6,nil)and L.renew(old)and L.release(old)and encode(db.player_1.hatching.dash)==field);c.now+=1
		h,H=open(new,db,c);assert(h.status=="Ready"and H.public(h).dash.paid==3 and select(2,H.dashResults(h,"f3",{RACE}))=="AlreadySaved")
		-- Beta (66): RACE is 2nd, 2 + 2 Stars; two more paid races fill the day
		wallet=h.state.nectar;for i=4,9 do assert(H.dashResults(h,"f"..i,{RACE}))end;assert(h.state.nectar==wallet+8 and h.state.dash.paid==5 and h.state.dash.ribbons.silver==9)
		dashOn(false)
	end)
	test("1, 2, 3 and 8 worst-case results: the live build's own validity check passes and it loads, plays and keeps them",function()
		dashOn(true)
		for _,n in ipairs({1,2,3,8})do
			local db,c={},{now=1700000000,serial=0}
			local h,H=open(new,db,c);local list={}
			for i=1,n do list[i]={kind="race",mode="stats",band=5,place=8,us=120000000,inputs=1000000,seed=4294967295,prize=true}end
			assert(H.dashResults(h,"dash-"..string.rep("f",36),list))
			local L=live.require(live.server.HatchProgress);assert(L.valid(db.player_1.hatching),n.." results")
			H.release(h);c.now+=1
			local field=encode(db.player_1.hatching.dash);local old=open(live,db,c)
			assert(old.status=="Ready"and L.parkPlay(old,"p",1,"pip")and L.release(old)and encode(db.player_1.hatching.dash)==field);c.now+=1
			h=open(new,db,c);assert(h.status=="Ready"and h.state.dash.ribbons.green==n)
		end
		dashOn(false)
	end)
	test("Beta (66): five wins in one flight (a 25 Stars receipt, the most there is): the live build loads, plays and keeps it",function()
		dashOn(true);local db,c={},{now=1700000000,serial=0}
		local h,H=open(new,db,c);local wallet=h.state.nectar;local list={}
		for i=1,6 do list[i]={kind="race",mode="fun",place=1,us=35000000,inputs=9,seed=i,prize=true}end
		assert(H.dashResults(h,"five",list)and h.state.nectar==wallet+25 and H.dashReceipt(h,"five").stars==25)
		local L=live.require(live.server.HatchProgress);assert(L.valid(db.player_1.hatching))
		H.release(h);c.now+=1
		local field=encode(db.player_1.hatching.dash);local old=open(live,db,c)
		assert(old.status=="Ready"and old.state.nectar==wallet+25 and L.parkPlay(old,"p",1,"pip")and L.release(old)and encode(db.player_1.hatching.dash)==field);c.now+=1
		h,H=open(new,db,c);assert(h.status=="Ready"and H.public(h).dash.last.stars==25 and H.public(h).dash.paid==5 and h.state.dash.ribbons.gold==6)
		dashOn(false)
	end)
	test("a malformed field loads in both builds and never costs anything else in the save",function()
		for _,bad in ipairs({"x",7,true,{},{day=1,paid={}},{ribbons="x",op=5}})do
			dashOn(true);local db,c={},{now=1700000000,serial=0}
			local h,H=open(new,db,c);H.release(h);db.player_1.hatching.dash=bad;c.now+=1
			local old,L=open(live,db,c);assert(old.status=="Ready"and L.parkPlay(old,"p",1,"pip")and L.release(old)and encode(db.player_1.hatching.dash)==encode(bad));c.now+=1
			h,H=open(new,db,c);local wallet=h.state.nectar;assert(h.status=="Ready"and H.public(h).dash.paid==5 and H.dashResults(h,"f",{RACE})and h.state.nectar==wallet)
			H.release(h);c.now+=1;old=open(live,db,c);assert(old.status=="Ready")
		end
		dashOn(false)
	end)
	return{passed=#cases,cases=cases}
end
