-- Batch 2 lane A, pet slots part A (artifacts/handoff-2026-12/PLAN-2.md row "Pet slots part A", which wins; Fable's brief
-- FABLE-BRIEFS-2 7.1):
--   Switch        Alive `pal_page` appended with AlivePalPage; an explicit `=false` default, on for the beta and Studio
--   Goodbye       hides a pal and keeps every byte; refused for the pal out (Equipped), the last pal (LastPal), a pal not
--                 owned, before graduation, with the switch off; idempotent; Welcome back undoes it
--   Fail closed   no field, a non-table or bad `pets` reads nobody gone; an entry not `true` or not a known pet is
--                 ignored; unknown keys and a newer build's pet ids kept
--   Equip         GardenCareHost:switch refuses a gone pal ("Gone") while the switch is on; off, nobody is gone
--   Snapshot      public.pals only while on ({gone, goodbye}); off, the Pets page as before
--   Owner         /pals parse, betaPals refuses the live place
--   Client        CompanionsHub's chips (With you / In the garden / Resting), canGoodbye; the copy within Fable's caps
-- Offline: DASH_SPECS="PalServer" python scripts/run_dash_server_specs.py
return function(server,offline)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Alive=require(Shared.Alive)
	local Flags=require(Shared.FeatureFlags)
	local Places=require(Shared.Places)
	local UICopy=require(Shared.UICopy)
	local Pets=require(Shared.PetCatalog)
	local Eggs=require(Shared.EggCatalog)
	local Teach=require(Shared.TeachMarks)
	local H=require(server.HatchProgress)
	local G=require(server.PalGone)
	local Care=require(server.GardenCareHost)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local DONE=Teach.with(0,"done")
	local attr=Alive.attribute("pal_page")
	local was=workspace:GetAttribute(attr)
	local function on(v)workspace:SetAttribute(attr,v==true)end
	local A,B="pip","blip"
	local function pure(fields)
		local s={teachMask=DONE,inventoryMask=Eggs.mask({A,B})}
		for k,v in pairs(fields or {})do s[k]=v end
		return s
	end
	local START=1795410000+7200
	local function save()
		local db,c={},{now=START,serial=0,writes=0}
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "pal"..c.serial end,random=function()return .5 end,
			wait=function()end,update=function(key,transform)c.writes+=1;local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		local h=H.load(1,{},adapter);h.restricted=false
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		H.release(h);c.now+=100
		local s=db.player_1.hatching
		s.lease.expiresAt=0;s.teachMask=DONE;s.inventoryMask=Eggs.mask({A,B})
		h=H.load(1,{},adapter);h.restricted=false;assert(h.status=="Ready")
		return h,db,c
	end

	local ok,problem=pcall(function()
		test("switch: pal_page appended with AlivePalPage, an explicit false default, on for the beta and Studio",function()
			assert(table.find(Alive.Features,"pal_page")==table.find(Alive.Features,"sprout")+1)
			assert(Flags.AlivePalPage==true and Alive.Defaults.pal_page==false and Alive.BetaDefaults.pal_page==true)
			local function at(place,studio,config)
				return Alive.resolve("pal_page",config,nil,Alive.ceiling("pal_page",{AlivePalPage=true},place,studio),Alive.beta(place,studio))
			end
			assert(at(Places.Live,false)==false and at(Places.Beta,false)==true and at(Places.Live,true)==true and at(Places.Live,false,true)==true)
			assert(Pets.isActive(A)and Pets.isActive(B),"two pals in this build")
		end)
		test("goodbye: refusals (Off, InvalidPal, NotOwned, NotGraduated, Equipped, LastPal); idempotent; back undoes it",function()
			local s=pure()
			assert(select(2,G.goodbye(s,{pet=B,equipped=A,on=false}))=="Off")
			assert(select(2,G.goodbye(s,{pet="zzz",equipped=A,on=true}))=="InvalidPal")
			assert(select(2,G.goodbye(pure({inventoryMask=Eggs.mask({A})}),{pet=B,equipped=A,on=true}))=="NotOwned")
			assert(select(2,G.goodbye(pure({teachMask=0}),{pet=B,equipped=A,on=true}))=="NotGraduated")
			assert(select(2,G.goodbye(s,{pet=A,equipped=A,on=true}))=="Equipped")
			assert(G.goodbye(s,{pet=B,equipped=A,on=true})and G.is(s,B)and s.gone.v==1)
			assert(select(2,G.goodbye(s,{pet=B,equipped=A,on=true}))=="AlreadyGone","idempotent")
			assert(select(2,G.goodbye(s,{pet=A,equipped=nil,on=true}))=="LastPal","never the last pal")
			local only=pure({inventoryMask=Eggs.mask({A})})
			assert(select(2,G.goodbye(only,{pet=A,equipped=nil,on=true}))=="LastPal")
			assert(G.back(s,{pet=B,on=true})and not G.is(s,B))
			assert(select(2,G.back(s,{pet=B,on=true}))=="NotGone")
		end)
		test("read: no field, a non-table, bad pets read nobody gone; bad entries ignored; unknown keys and ids kept",function()
			assert(next(G.set(pure()))==nil and next(G.set(pure({gone="junk"})))==nil and next(G.set(pure({gone={pets=5}})))==nil)
			assert(next(G.set(pure({gone={pets={[B]="yes",zzz=true}}})))==nil)
			local s=pure({gone={v=1,later="keep",pets={[B]=true,future_pal=true}}})
			assert(G.is(s,B))
			assert(G.back(s,{pet=B,on=true})and s.gone.later=="keep"and s.gone.pets.future_pal==true and s.gone.pets[B]==nil)
			assert(G.public(pure())==nil and G.public(pure({gone={pets={[B]=true}}}))[1]==B)
		end)
		test("through the save: palGone / palBack keep every other byte; refused from memory with no write",function()
			local h,db,c=save()
			on(true)
			local before=copy(db.player_1.hatching)
			local writes=c.writes
			assert(select(2,H.palGone(h,A,A))=="Equipped"and c.writes==writes,"refused: no write")
			local okG,why=H.palGone(h,B,A);assert(okG and why=="Saved",tostring(why))
			local after=db.player_1.hatching
			assert(after.gone.pets[B]==true)
			for _,k in ipairs({"nectar","inventoryMask","teachMask","stamps","totalWins"})do assert(after[k]==before[k],"kept "..k)end
			local Same=function(x,y)return game:GetService("HttpService"):JSONEncode(x)==game:GetService("HttpService"):JSONEncode(y)end
			pcall(function()assert(Same(after.stats,before.stats),"kept stats")end)
			assert(select(2,H.palGone(h,B,A))=="AlreadyGone")
			assert(H.palIsGone(h,B)and not H.palIsGone(h,A))
			assert(H.public(h).pals.gone[1]==B and H.public(h).pals.goodbye==true)
			on(false)
			assert(not H.palIsGone(h,B),"off: nobody is gone")
			assert(H.public(h).pals==nil,"off: no key")
			assert(select(2,H.palBack(h,B))=="Off")
			on(true)
			assert(H.palBack(h,B)and db.player_1.hatching.gone.pets[B]==nil)
			assert(select(2,H.betaPals(h,{place=Places.Live,studio=true}))=="BetaOnly")
			assert(H.palGone(h,B,A)and H.betaPals(h)and G.public(db.player_1.hatching)==nil)
			assert(type(H.palsDescribe(h,A))=="string")
			on(false)
			H.release(h)
		end)
		test("equip: GardenCareHost:switch refuses a gone pal while on; off it goes through to the usual checks",function()
			local h=save()
			on(true)
			assert(H.palGone(h,B,A))
			local host=setmetatable({d={canProgress=function()return true end,inventory=function()return Eggs.mask({A,B})end,
				progress={stageCompanion=function()return {}end,flushOnce=function()end}}},{__index=Care})
			host.bind=function()end
			local board={player={UserId=1},mode="Room",nursery=h,profile={companionId=A,saving=false},closing=false}
			assert(select(2,host:switch(board,B))=="Gone")
			on(false)
			local okS,why=host:switch(board,B)
			assert(why~="Gone","off: not refused as gone ("..tostring(why)..")")
			H.release(h)
		end)
		test("review 1: no goodbye or welcome back while a Follow is staged; never the pal that Follow equips",function()
			assert(G.staged({profile={companionId=A}},"palGone",B)==nil,"nothing staged: go on")
			assert(G.staged({profile={companionId=A},careEquip={}},"palGone",B)=="Busy","careEquip staged")
			assert(G.staged({profile={companionId=A},careEquip={}},"palBack",B)=="Busy")
			assert(G.staged({profile={companionId=A,companionChange={petId=B}}},"palGone",B)=="Equipped","the pal being equipped")
			assert(G.staged({profile={companionId=A,companionChange={petId=A}}},"palGone",B)=="Busy","any pending change")
			assert(G.staged(nil,"palGone",B)=="Busy")
		end)
		test("review 2: the companion fallback skips a gone pal while on; off it is today's first owned active",function()
			local s=pure({gone={v=1,pets={[A]=true}}})
			local mask=Eggs.mask({A,B})
			assert(G.firstHere(s,mask,true)==B,"the gone Bear is skipped")
			assert(G.firstHere(s,mask,false)==A,"off: as before")
			assert(G.firstHere(pure(),mask,true)==A)
			local h=save()
			on(true);assert(H.palGone(h,B,A));assert(H.palFirstHere(h,mask)==A)
			on(false);H.release(h)
		end)
		test("/pals: parse",function()
			assert(G.parse("/pals").what=="status"and G.parse("/PALS back").what=="back"and G.parse("/pals bye")==nil and G.parse("/pal")==nil)
		end)
		test("client: chips and the goodbye rule; copy within Fable's caps",function()
			local Hub=offline.new.require(offline.new.client.PalChips) -- CompanionsHub.pals / chip / canGoodbye
			local pals=Hub.pals({pals={gone={B},goodbye=true}})
			assert(Hub.pals({})==nil,"off: no chips")
			local a,b={id=A},{id=B}
			assert(Hub.chip(a,A,pals,false)=="withYou"and Hub.chip(b,A,pals,false)=="garden")
			local here=Hub.pals({pals={gone={},goodbye=true}})
			assert(Hub.chip(b,A,here,true)=="garden"and Hub.chip(b,A,here,false)=="resting"and Hub.chip({id=B,adopt=true},A,here,false)==nil)
			assert(Hub.canGoodbye({a,b},b,A,here)and not Hub.canGoodbye({a,b},a,A,here),"never the pal with you")
			assert(not Hub.canGoodbye({a,b},b,A,pals),"already gone")
			assert(not Hub.canGoodbye({a,b},b,A,Hub.pals({pals={gone={},goodbye=false}})),"not graduated")
			assert(not Hub.canGoodbye({b},b,nil,here),"never the last pal")
			local caps={["pal.chip.withYou"]=10,["pal.chip.garden"]=14,["pal.chip.resting"]=10,["pal.bring"]=12,["pal.header"]=10,
				["pal.goodbye"]=12,["pal.ask.no"]=8,["pal.ask.yes"]=12,["pal.back"]=12}
			for key,cap in pairs(caps)do assert(utf8.len(UICopy.get(key))<=cap,key)end
			assert(utf8.len(UICopy.get("pal.ask.title",{name="Biscuit"}))<=34 and utf8.len(UICopy.get("pal.gone",{name="Biscuit"}))<=30)
			-- FABLE-COPY-REVIEW-2 item 3: the header and "{name} is back!" are wired; the hold ring is not built, its key is gone
			assert(UICopy.get("pal.backDone",{name="Biscuit"})=="Biscuit is back!"and not UICopy.has("pal.hold"))
			assert(not UICopy.has("hatch3.summary")and not UICopy.has("hatch3.wear")and not UICopy.has("hatch3.done"),"no x3 summary card")
		end)
	end)
	workspace:SetAttribute(attr,was)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
