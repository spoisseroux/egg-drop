-- Slice R1 (artifacts/handoff-2026-12/PLAN-G2-M1-R1.md R1, FABLE-BRIEFS.md 3): the server and shared parts.
--   Glimmer   the Paint Egg's 1-in-500 finish: exact integer odds (total 500*100*W, Glimmer 100W, the sparkle 499W, each
--             row 499*99*w), folded into the pool key, rolled where the view says; a restricted (fixed) player, an
--             owner of it, or the switch off: no row, today's odds and key exactly. rack_glimmer on by default (2026-12-26).
--   announce  the word `glimmer`, an unknown rarity read as legendary, the Glimmer hit and its chat line.
--   switches  rare_hatch_party / rare_hatch_share: on in the beta place and Studio, off live; owner chat; the publisher.
--   photo     rare_photo analytics: the whitelist, the cap, only while share is on.
-- Offline: DASH_SPECS="RareHatchR1" python scripts/run_dash_server_specs.py
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local A=require(Shared.HatchAnnounce)
	local P=require(Shared.PaintRack)
	local C=require(Shared.ColourCatalog)
	local Rack=require(Shared.DailyRack)
	local Places=require(Shared.Places)
	local Host=require(server.HatchAnnounceHost)
	local Config=require(server.HatchAnnounceConfig)
	local RackConfig=require(server.RackConfig)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local DAY0=20400
	local function dayWith(sparkle)
		for day=DAY0,DAY0+600 do if(P.deal(day).sparkle~=nil)==sparkle then return day end end
		error("no day")
	end
	local function none()return{colours={},mats={}}end
	local function weight(v)local W=0;for _,row in ipairs(v.items)do W+=row.weight end;return W end

	test("Glimmer odds: integers, total 500*100*W, Glimmer 100W (0.2%), the sparkle 499W, each row 499*99*w",function()
		for _,sparkle in ipairs({true,false})do
			local day=dayWith(sparkle)
			local v=P.view(day,none(),"random",{},true)
			local W=weight(v)
			assert(W>0 and v.glimmer and v.glimmer.id==C.Glimmer and v.glimmer.rarity=="glimmer")
			assert(v.total==500*100*W,"total")
			assert(v.glimmer.units==100*W and math.abs(v.glimmer.percent-.2)<1e-9,"Glimmer is 100W, 0.2%")
			local sum=v.glimmer.units
			for _,row in ipairs(v.items)do
				assert(row.units%1==0)
				assert(row.units==499*(if sparkle then 99 else 100)*row.weight,row.id)
				sum+=row.units
			end
			if sparkle then assert(v.sparkle.units==499*W);sum+=v.sparkle.units else assert(v.sparkle==nil or v.sparkle.units==0)end
			assert(sum==v.total,"every unit has a row")
		end
	end)
	test("Glimmer rolls where the view says: the last 100W units, after the sparkle's",function()
		local v=P.view(dayWith(true),none(),"random",{},true)
		local start=v.total-v.glimmer.units
		assert(Rack.roll(v,(start+.5)/v.total)==C.Glimmer)
		local id,rarity=Rack.roll(v,(v.total-.5)/v.total)
		assert(id==C.Glimmer and rarity=="glimmer")
		assert(Rack.roll(v,(start-.5)/v.total)==v.sparkle.id,"the unit before is the sparkle's")
		assert(Rack.roll(v,.5/v.total)==v.items[1].id)
		assert(P.tierOf(v.day,C.Glimmer)=="glimmer"and C.TierRarity.glimmer=="glimmer")
	end)
	test("the pool key folds Glimmer in; the switch off is today's key exactly (live unchanged)",function()
		local day=dayWith(true)
		local off=P.view(day,none(),"random",{})
		local offFalse=P.view(day,none(),"random",{},false)
		local on=P.view(day,none(),"random",{},true)
		assert(off.poolKey==offFalse.poolKey and off.glimmer==nil and offFalse.glimmer==nil)
		assert(on.poolKey~=off.poolKey,"a press under the other switch answers PoolChanged")
		assert(Rack.poolKey({"a","b"},"s")==Rack.poolKey({"a","b"},"s",nil),"no extra: the old key")
		assert(off.total==100*weight(off)and off.sparkle.units==weight(off),"off: today's 1% sparkle")
		-- owning Glimmer: no row, the old odds, its own key (the switch still on)
		local owned=none();owned.mats[C.Glimmer]=true
		local had=P.view(day,owned,"random",{},true)
		assert(had.glimmer==nil and had.total==off.total and had.poolKey~=on.poolKey and had.poolKey~=off.poolKey)
	end)
	test("restricted players (fixed mode) get no Glimmer row and 0 units; the next pick as before",function()
		local day=dayWith(true)
		local f=P.view(day,none(),"fixed",{},true)
		local old=P.view(day,none(),"fixed",{})
		assert(f.glimmer==nil and f.total==1 and f.next==old.next and f.sparkle.units==0)
		assert(P.view(day,none(),"fixed",{},true).poolKey==f.poolKey,"one key while the switch holds")
		assert(Rack.roll(f,.99999)==f.next)
	end)
	test("Glimmer in the catalogue: a flat finish, never dealt daily; rack_glimmer on by default (2026-12-26)",function()
		local row=C.mat(C.Glimmer)
		assert(row and row.tier=="glimmer"and row.flat==true)
		for day=DAY0,DAY0+60 do
			for _,tier in ipairs({"common","rare","epic","sparkle"})do
				for _,id in ipairs(P.dealt("mat",tier,day))do assert(id~=C.Glimmer)end
			end
		end
		assert(Rack.Keys.glimmer=="rack_glimmer"and Rack.Defaults.glimmer==true)
		assert(Rack.resolve("glimmer",nil,nil,true)==true and Rack.resolve("glimmer","on",nil,true)==true,"missing / malformed: the default")
		assert(Rack.resolve("glimmer",false,nil,true)==false and Rack.resolve("glimmer",nil,false,true)==false and Rack.resolve("glimmer",nil,nil,false)==false)
		assert(Rack.resolve("glimmer",true,nil,true)==true and Rack.resolve("glimmer",nil,true,true)==true)
		local p=RackConfig.parse("/rack glimmer on")
		assert(p and p.features[1]=="glimmer"and p.value==true)
	end)
	test("announce: glimmer is its own word, always eligible at 0.2%; an unknown rarity is legendary; the line",function()
		assert(A.word("glimmer")=="glimmer"and A.word("GLIMMER")=="glimmer")
		assert(A.word("mythic")=="sparkle"and A.word("Ultra")=="sparkle","unknown: legendary")
		assert(A.word("")==nil and A.word(nil)==nil and A.word(5)==nil)
		assert(A.eligible("glimmer",.2)and A.Top.glimmer and A.Said.glimmer and A.Colours.glimmer and A.ChatColours.glimmer)
		local line=A.text({kind="hatch",userId=1,name="Sky",item="Glimmer",itemKind="mat",word="glimmer",percent=.2})
		assert(line=="🌟 Sky hatched a GLIMMER finish! (0.2%)",tostring(line))
		local v=P.view(dayWith(true),none(),"random",{},true)
		local hit=Host.rackHit(v,"paint",{egg="paint",item=C.Glimmer,rarity="glimmer"})
		assert(hit and hit.rarity=="glimmer"and A.word(hit.rarity)=="glimmer"and math.abs(hit.percent-.2)<1e-9,"the Glimmer hit at its exact chance")
	end)
	test("party and share: on in the beta place and Studio, off live; a config boolean or an owner override decides",function()
		local flags={RareHatchAnnounce=true}
		local live={flags=flags,place=Places.Live,studio=false}
		local beta={flags=flags,place=Places.Beta,studio=false}
		local studio={flags=flags,place=1,studio=true}
		for _,feature in ipairs({"party","share"})do
			assert(A.extraCeiling(feature,live)and A.extraCeiling(feature,beta)and A.extraCeiling(feature,studio))
			assert(not A.extraCeiling(feature,{flags=flags,place=1,studio=false}),"another place: closed")
			assert(not A.extraCeiling(feature,{flags={},place=Places.Beta,studio=false}),"the build flag off: closed")
			assert(A.resolveExtra(feature,nil,nil,true,A.beta(live))==false,"live: off by default")
			assert(A.resolveExtra(feature,nil,nil,true,A.beta(beta))==true,"beta: on by default")
			assert(A.resolveExtra(feature,"yes",nil,true,A.beta(studio))==true,"Studio: on; malformed is the default")
			assert(A.resolveExtra(feature,true,nil,true,false)==true and A.resolveExtra(feature,false,nil,true,true)==false)
			assert(A.resolveExtra(feature,false,true,true,false)==true and A.resolveExtra(feature,true,nil,false,true)==false)
		end
		assert(A.extraCeiling("nope",studio)==false)
	end)
	test("owner chat and the publisher: /rarehatch party|share on|off|clear; the line's own value untouched",function()
		local p=Config.parse("/rarehatch party on")
		assert(p.feature=="party"and p.value==true)
		p=Config.parse(" /RAREHATCH Share off ");assert(p.feature=="share"and p.value==false)
		assert(Config.parse("/rarehatch share clear").value==nil and Config.parse("/rarehatch on").feature=="rarehatch")
		for _,odd in ipairs({"/rarehatch party","/rarehatch nope on","/rarehatch party maybe"})do assert(Config.parse(odd)==nil,odd)end
		for _,betaPlace in ipairs({false,true})do
			local held,attr={},{}
			local snap={GetValue=function()return nil end,Refresh=function()end,UpdateAvailable={Connect=function()end}}
			local c=Config.new({service=function()return{GetConfigAsync=function()return snap end}end,now=function()return 0 end,
				ceiling=function()return true end,hold=function(v)table.insert(held,v)end,set=function(n,v)attr[n]=v end,
				wait=function()end,spawn=function(fn)fn()end,warn=function()end,beta=function()return betaPlace end})
			c.start()
			assert(attr[A.Attribute]==true and held[#held]==true,"the line: on")
			assert(attr[A.Extras.party.attribute]==betaPlace and attr[A.Extras.share.attribute]==betaPlace,"party and share: the place's default")
			local n=#held
			assert(c.command("/rarehatch party "..(if betaPlace then "off"else "on")))
			assert(attr[A.Extras.party.attribute]==not betaPlace,"party flips")
			for i=n+1,#held do assert(held[i]==true,"the line's own value stays on")end
		end
	end)
	test("rare_photo: photo, share and save only, 10 of each a session, only while share is on; nothing else",function()
		local events={}
		local Economy={event=function(_,name,value,fields)table.insert(events,{name=name,value=value,action=fields[1]})end}
		local board={}
		workspace:SetAttribute(A.Extras.share.attribute,nil)
		assert(not Host.photo({},board,{action="photo"},Economy),"share off: nothing")
		workspace:SetAttribute(A.Extras.share.attribute,true)
		assert(Host.photo({},board,{action="photo"},Economy)and Host.photo({},board,"share",Economy)and Host.photo({},board,{action="save"},Economy))
		for _,odd in ipairs({{action="grant"},{action=5},"Photo",nil,{}})do assert(not Host.photo({},board,odd,Economy))end
		assert(not Host.photo({},nil,{action="photo"},Economy))
		for _=1,20 do Host.photo({},board,{action="photo"},Economy)end
		local photos=0
		for _,e in ipairs(events)do
			assert(e.name=="rare_photo"and e.value==1 and Host.PhotoActions[e.action])
			if e.action=="photo"then photos+=1 end
		end
		assert(photos==Host.PhotoCap and #events==Host.PhotoCap+2)
		workspace:SetAttribute(A.Extras.share.attribute,nil)
	end)
	return{passed=#cases,cases=cases}
end
