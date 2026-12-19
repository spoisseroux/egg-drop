-- Batch 2 lane C (artifacts/handoff-2026-12/PLAN-2.md, FABLE-BRIEFS-2.md 3, 4 and 8), the client parts on fakes:
--   PetMaterialCues  the rare look's pass: switch off or a viewport draws nothing; 6 twinkle at most, the nearest on
--                    screen; a guest never (the golden guest forced in); Glitter's Epic gets no catch-light; the tier once
--                    per appearance token; one emitter per pet, made once; the beats; Sparkle's star steps; off takes it down
--   PetNameText      the best medal (none below 25; ties in panel order)
--   HatchThree       the button (owners only, graduated saves, Paint / Outfit / Deck, x2 when two picks are left, none
--                    with one, a gift or a free egg; the need line), the ask's words, the reveal order (the rarest last)
--   RackShop         pressThree: three ordinary rackEgg ops, each its own id, each sent only after the last answered;
--                    the reveals one at a time, rarest last; a refusal stops the run and reveals what was bought
-- Offline: DASH_SPECS="Batch2LaneCClient" python scripts/run_dash_server_specs.py
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Cues=require(client.PetMaterialCues)
	local NameText=require(client.PetNameText)
	local Three=require(client.HatchThree)
	local Rack=require(client.RackShop)
	local RareLook=require(Shared.RareLook)
	local Teach=require(Shared.TeachMarks)
	local P=require(Shared.PaintRack)
	local Daily=require(Shared.DailyRack)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	-- ── The garden pass ───────────────────────────────────────────────────────────────────────────────────────────────
	local camera={CFrame={Position=Vector3.new(0,0,0)},WorldToViewportPoint=function(_,p)return Vector3.new(),p.Z>=0 end}
	local function pet(z,appearance,o)
		o=o or {}
		local model=Instance.new("Model");model.Parent=workspace
		local body=Instance.new("Part");body.Name="Body";body.Size=Vector3.new(2,2,2);body.Position=Vector3.new(0,0,z);body.Parent=model
		if o.guest then model:SetAttribute("GardenGuest","g"..z)end
		return {petId="pip",appearance=appearance,worldContext=o.viewport~=true,pieces={{name="Body",part=body}},model=model,
			travelSpeed=0,airLift=0,rareLookTier=o.forced}
	end
	test("rare look: off or in a viewport nothing; on, a Sparkle pet in the world wants the pass and gets one emitter",function()
		local savedCam=workspace.CurrentCamera;workspace.CurrentCamera=camera
		local ok,problem=pcall(function()
			Cues.setRareSwitch(false)
			local v=pet(5,{mainColour="pixie_pink"})
			assert(not Cues.wants(v),"off: nothing")
			Cues.setRareSwitch(true)
			assert(Cues.wants(v)and Cues.rareSignal(v)=="sparkle")
			assert(not Cues.wants(pet(5,{mainColour="pixie_pink"},{viewport=true})),"a viewport: nothing new")
			assert(not Cues.wants(pet(5,{mainColour="clover"})),"a common look: nothing")
			Cues.sync(v,100,1)
			Cues.sync(v,100.3,1) -- picked at 4 Hz
			assert(Cues.rareChosen(v),"picked")
			local body=v.pieces[1].part
			local e=body:FindFirstChild(Cues.RareNames.body)
			assert(e and e.Rate==0 and e.ClassName=="ParticleEmitter","one emitter, Rate 0")
			Cues.sync(v,100.4,1)
			local count=0;for _,c in ipairs(body:GetChildren())do if c.Name==Cues.RareNames.body then count+=1 end end
			assert(count==1,"made once")
			-- the beat: two gold sparkles every 3 to 4 s
			Cues.sync(v,105,1)
			assert(e.emitted==2,"Sparkle: two at its beat ("..tostring(e.emitted)..")")
			Cues.sync(v,105.1,1);assert(e.emitted==2,"not again before the next beat")
			-- a star step: a stop after a walk puts three at its feet
			v.travelSpeed=3;Cues.sync(v,105.2,1)
			v.travelSpeed=0;Cues.sync(v,105.3,1)
			local foot=body:FindFirstChild(Cues.RareNames.foot)
			local steps=foot and foot:FindFirstChild(Cues.RareNames.feet)
			assert(steps and steps.emitted==3,"three at its feet")
			-- the tier once per appearance token: the same table is never read again; a new token is
			v.rareSignalOf="epic"
			assert(Cues.rareSignal(v)=="epic","the same token: the kept answer")
			v.appearance={mainColour="pixie_pink"}
			assert(Cues.rareSignal(v)=="sparkle","a new token: read again")
			-- switched off: it comes down
			Cues.setRareSwitch(false)
			Cues.sync(v,106,1)
			assert(v.rareState==nil and body:FindFirstChild(Cues.RareNames.body)==nil,"off: the emitter goes")
			assert(not Cues.wants(v))
		end)
		Cues.setRareSwitch(nil);workspace.CurrentCamera=savedCam
		assert(ok,problem)
	end)
	test("rare look: 6 at most, the nearest; a guest never, the golden guest forced in; Glitter's Epic gets no catch-light",function()
		local savedCam=workspace.CurrentCamera;workspace.CurrentCamera=camera
		local ok,problem=pcall(function()
			Cues.setRareSwitch(true)
			local list={}
			for i=1,8 do table.insert(list,pet(i*4,{mainColour="pixie_pink"}))end
			local guest=pet(1,{mainColour="pixie_pink"},{guest=true})
			local golden=pet(2,{mainColour="clover"},{guest=true,forced="sparkle"})
			local glitter=pet(3,{paintMat="glitter",mainColour="lemon_zap"})
			assert(Cues.rareSignal(glitter)==nil,"Glitter: no catch-light")
			assert(not Cues.wants(glitter)or Cues.rareSignal(glitter)==nil)
			local all={guest,golden,glitter};for _,v in ipairs(list)do table.insert(all,v)end
			for _,v in ipairs(all)do Cues.sync(v,200,1)end
			Cues.pickRare(200,camera,0)
			local n=0;for _,v in ipairs(all)do if Cues.rareChosen(v)then n+=1 end end
			assert(n==6,"six: "..n)
			assert(not Cues.rareChosen(guest),"a guest never")
			assert(Cues.rareChosen(golden),"the golden guest takes a place")
			assert(Cues.rareChosen(list[1])and Cues.rareChosen(list[5])and not Cues.rareChosen(list[6]),"nearest first")
			-- the Old pal glint's claim counts toward the six
			local glint={}
			Cues.claimRare(glint,"glint",Vector3.new(0,0,.5),200)
			Cues.pickRare(200.01,camera,0)
			assert(Cues.rareChosen(glint)and not Cues.rareChosen(list[5]),"the glint pushes the fifth out")
			-- budget 1: only Sparkle inside 20 studs
			Cues.pickRare(200.02,camera,1)
			assert(Cues.rareChosen(list[5])and not Cues.rareChosen(list[6])and not Cues.rareChosen(glint),"inside 20 studs, no glint")
			Cues.pickRare(200.03,camera,2)
			assert(not Cues.rareChosen(list[1]),"budget 2: none")
		end)
		Cues.setRareSwitch(nil);workspace.CurrentCamera=savedCam
		assert(ok,problem)
	end)

	-- ── The name's marks ──────────────────────────────────────────────────────────────────────────────────────────────
	test("name marks: the best medal; none below 25; ties in panel order",function()
		assert(NameText.bestMedal(nil)==nil and NameText.bestMedal({speed=24})==nil)
		local b=NameText.bestMedal({heart=50,speed=99,jump=99})
		assert(b.stat=="jump"and b.count==4,"jump before speed in panel order")
		assert(NameText.bestMedal({power=25}).count==1)
	end)

	-- ── Hatch x3 ──────────────────────────────────────────────────────────────────────────────────────────────────────
	local DAY=20430
	local function snapshot(o)
		o=o or {}
		local outfit=Daily.view("pip",DAY,{},"random");outfit.full=false
		local rack={day=DAY,price=Daily.Price,mode="random",broken=false,outfit=outfit,pets={pip=outfit}}
		local paint=P.view(DAY,{colours={},mats={}},"random",{"dot","ring","pebble"})
		paint.broken=false;paint.full=false;paint.owned={};paint.mats={};paint.worn={}
		rack.paint=paint
		return {nectar=o.nectar or 5000,rack=rack,hatch3=o.hatch3,teachMask=if o.fresh then nil else Teach.with(0,"done")}
	end
	test("hatch x3: the button only for an owner's graduated save on Paint / Outfit; x2 with two picks left; none with one",function()
		assert(Three.count(snapshot(),"paint")==0,"not owned: none")
		local s=snapshot({hatch3=true})
		assert(Three.count(s,"paint")==3 and Three.count(s,"outfit")==3)
		assert(Three.count(s,"toy")==0 and Three.count(s,"toycolour")==0 and Three.count(s,"name")==0 and Three.count(s,"stat")==0)
		assert(Three.count(s,"paint",true)==0,"a gift waiting: none")
		assert(Three.count(snapshot({hatch3=true,fresh=true}),"paint")==0,"the first session: none")
		local left=0
		for _,e in ipairs(s.rack.paint.items)do left+=1;if left>2 then e.owned=true end end
		if s.rack.paint.sparkle then s.rack.paint.sparkle.owned=true end
		if s.rack.paint.glimmer then s.rack.paint.glimmer.owned=true end
		assert(Three.count(s,"paint")==2,"two left: x2")
		s.rack.paint.items[2].owned=true
		assert(Three.count(s,"paint")==0,"one left: no button")
		-- through the view, which answers with a boolean: false is no gift (the button never showed in the game)
		local function view(over)
			local v={state=snapshot({hatch3=true}),isGift=false,giftSelected=function(self)return self.isGift end}
			for k,x in pairs(over or {})do v[k]=x end
			return v
		end
		assert(Three.current(view(),"paint").n==3,"no gift selected: the button")
		assert(Three.current(view({gift="outfit"}),"paint").n==3,"a gift on another tile: the button")
		assert(Three.current(view({isGift=true}),"paint")==nil and Three.current(view({pending={}}),"paint")==nil and Three.current(view({rackLatch=1}),"paint")==nil)
		-- the pane rebuilt at another size (a phone after a desktop) brings a new Hatch: its own width, its own x button
		do
			local Kit=require(client.DeckKit)
			local saved={Kit.button,Kit.setText,Kit.setEnabled,Kit.setGlyphVisible}
			local savedUDim2=UDim2 -- the offline one keeps no numbers
			UDim2={fromOffset=function(x,y)return {X={Scale=0,Offset=x},Y={Scale=0,Offset=y}}end}
			Kit.button=function(parent,name)local x=Instance.new("TextButton");x.Name=name;x.Parent=parent;return x end
			Kit.setText=function(x,text)x:SetAttribute("Said",text)end
			Kit.setGlyphVisible=function(x,on)x:SetAttribute("Cap",on)end
			Kit.setEnabled=function()end
			local ok,problem=pcall(function()
				local v=view()
				local function pane(w)
					local f=Instance.new("Frame")
					local h=Instance.new("TextButton");h.Name="HatchButton";h.Size=UDim2.fromOffset(w,44);h.Position=UDim2.fromOffset(10,0);h.Parent=f
					v.hatchButton=h
					return h
				end
				local function row(h,w,three)
					local x=h.Parent:FindFirstChild("HatchThreeButton")
					assert(x and x.Visible,"the pane has its own x button")
					assert(h.Size.X.Offset==w-three-8 and x.Size.X.Offset==three,"Hatch "..h.Size.X.Offset..", x3 "..x.Size.X.Offset.." in "..w)
					assert(x.Position.X.Offset+three==10+w,"both end where Hatch alone did")
				end
				local desk=pane(424);Three.paint(v,"paint",false);row(desk,424,Three.Width.desktop)
				assert(desk:GetAttribute("Said")==nil and desk:GetAttribute("Cap")==nil,"desktop: Hatch keeps its price and its key cap")
				local phone=pane(174);Three.paint(v,"paint",true);row(phone,174,Three.Width.phone)
				assert(phone.Size.X.Offset>=80 and phone:GetAttribute("Said")=="Hatch"and phone:GetAttribute("Cap")==false,"a phone: room for one word")
				Three.paint(v,"paint",true);row(phone,174,Three.Width.phone)
				Three.paint(v,"toy",true);assert(phone.Size.X.Offset==174,"no x button: Hatch at its own width")
				local back=pane(424);Three.paint(v,"toy",false);assert(back.Size.X.Offset==424)
				Three.paint(v,"paint",false);row(back,424,Three.Width.desktop)
			end)
			Kit.button,Kit.setText,Kit.setEnabled,Kit.setGlyphVisible=saved[1],saved[2],saved[3],saved[4]
			UDim2=savedUDim2
			assert(ok,problem)
		end
		local b=Three.button(snapshot({hatch3=true}),"paint")
		local each=Rack.price(s,"paint")
		assert(b.n==3 and b.price==each*3 and b.enabled and b.text==require(Shared.UICopy).get("hatch3.button",{price=each*3}))
		local poor=Three.button(snapshot({hatch3=true,nectar=each*2}),"paint")
		assert(poor and not poor.enabled and poor.short==each and poor.need=="Need "..(each*3).." ★","short: dimmed with the need line")
		local words=Three.ask(b,"Paint Egg")
		assert(words.title=="Hatch 3 Paint Eggs?"and words.line==(each*3).." ★ for three. Same odds as one at a time.")
		assert(words.confirm=="Hatch 3"and words.cancel=="Not now")
		local order=Three.order({{record={rarity="legendary"}},{record={rarity="common"}},{record={rarity="epic"}},{record={rarity="common"}}})
		assert(order[1].record.rarity=="common"and order[2].record.rarity=="common"and order[3].record.rarity=="epic"and order[4].record.rarity=="legendary")
	end)
	local function mounted(s)
		local log={sent={},shown={},defer={},done={}}
		local handler
		local view={isOpen=function()return true end,close=function()log.closed=(log.closed or 0)+1 end,askStars=function()log.stars=true end}
		local mount=Rack.mount({view=view,state=function()return s end,id=function()return "r"..(#log.sent+1)end,clock=function()return 0 end,
			result={OnClientEvent={Connect=function(_,fn)handler=fn;return {Disconnect=function()end}end}},
			send=function(r)table.insert(log.sent,r)end,arm=function()log.arms=(log.arms or 0)+1 end,snapshot=function()end,
			defer=function(seconds,fn)table.insert(log.defer,{s=seconds,fn=fn})end,
			petId=function()return "pip"end,deliver=function(open)open();return true end,
			show=function(r,options)table.insert(log.shown,{r=r,options=options});return true end,deckArt=function()return nil end})
		local function answer(i,rarity,status,reason)
			local r=log.sent[i]
			handler({action="rackEgg",id=r.id,status=status or "Saved",reason=reason or "Saved",
				rack=if(status or "Saved")=="Saved"then {id=r.id,egg="paint",pet="pip",item="item"..i,rarity=rarity,kind="colour"}else nil})
		end
		local function runDefer()local d=table.remove(log.defer,1);assert(d,"a deferred step");d.fn();return d end
		return mount,log,answer,runDefer,view
	end
	test("hatch x3: three ordinary rackEgg ops, each its own id, each after the last answered; reveals one at a time, rarest last",function()
		local s=snapshot({hatch3=true})
		local mount,log,answer,runDefer,view=mounted(s)
		assert(view.onRackThree==mount.pressThree)
		local ended=nil
		assert(mount.pressThree(function(o)ended=o or "ok"end,"paint",3))
		assert(#log.sent==1 and log.sent[1].egg=="paint","one op out")
		assert(not mount.pressThree(function()end,"paint",3),"one run at a time")
		answer(1,"legendary")
		assert(#log.sent==1 and #log.shown==0,"no reveal yet, the next waits its gap")
		local d=runDefer();assert(d.s==Three.Gap)
		assert(#log.sent==2 and log.sent[2].id~=log.sent[1].id and log.sent[2].egg=="paint","the second: its own op")
		answer(2,"common")
		runDefer()
		assert(#log.sent==3 and log.sent[3].id~=log.sent[2].id)
		answer(3,"epic")
		assert(ended=="ok"and log.arms==3,"three cranks; the run ends")
		assert(#log.shown==1 and log.shown[1].r.item=="item2","the commonest first")
		log.shown[1].options.closed()
		local g=runDefer();assert(g.s==Three.RevealGap)
		assert(#log.shown==2 and log.shown[2].r.item=="item3")
		log.shown[2].options.closed();runDefer()
		assert(#log.shown==3 and log.shown[3].r.item=="item1","the rarest last")
		log.shown[3].options.closed()
		assert(#log.defer==0 and #log.sent==3,"nothing more")
		mount.destroy()
	end)
	test("hatch x3: a refusal stops the run and reveals what was bought; nothing bought, nothing shown",function()
		local s=snapshot({hatch3=true})
		local mount,log,answer,runDefer=mounted(s)
		local ended=nil
		assert(mount.pressThree(function(o)ended=o end,"paint",3))
		answer(1,"rare")
		runDefer()
		answer(2,nil,"Rejected","NeedStars")
		assert(ended and ended.kind=="stars"and log.stars,"stopped; the need more Stars card")
		assert(#log.sent==2 and #log.shown==1 and log.shown[1].r.item=="item1","the one bought is revealed")
		assert(#log.defer==0)
		mount.destroy()
		local mount2,log2,answer2=mounted(snapshot({hatch3=true}))
		local ended2=nil
		assert(mount2.pressThree(function(o)ended2=o end,"paint",2))
		answer2(1,nil,"Rejected","RackDone")
		assert(ended2 and ended2.kind=="message"and #log2.shown==0 and #log2.sent==1)
		-- a run of two ends after two
		local mount3,log3,answer3,runDefer3=mounted(snapshot({hatch3=true}))
		assert(mount3.pressThree(function()end,"paint",2))
		answer3(1,"common");runDefer3();answer3(2,"common")
		assert(#log3.sent==2 and #log3.shown==1)
		mount2.destroy();mount3.destroy()
	end)

	return {passed=#cases,cases=cases}
end
