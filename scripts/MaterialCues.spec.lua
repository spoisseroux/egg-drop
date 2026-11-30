-- Beta 61 row 10 (qa-2026-11-30-beta61/LOOK-MATERIALS.md): every finish's part cue (PetMaterialCues). Matte darker and
-- chalkier at half glow, Satin a soft rim, Glossy a catchlight and more Reflectance, Glitter Matte plus sparkles, Pearl
-- Glossy with a +-12 degree hue drift over 6 s (held under Reduced Motion), Velvet no glow and a bright rim; the worn id
-- picks the cue, an old look keeps its own; Jelly, Glassy, Standard and unknown ids take none; face pieces never.
-- Offline: scripts/run_dash_server_specs.py (client). Studio: require(PlayerScripts.Client.ZZSpecs.MaterialCues)(Client).
return function(client)
	local Cues=require(client.PetMaterialCues)
	local Materials=require(client.PetMaterials)
	local C=require(game:GetService("ReplicatedStorage").Shared.ColourCatalog)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b,eps)return math.abs(a-b)<=(eps or 1e-6)end

	test("the worn id picks the cue; Jelly, Glassy, Standard and unknown ids take none",function()
		for _,id in ipairs({"matte","satin","gloss","glitter","pearl","velvet"})do
			assert(Cues.of({paintMat=id})==id,id)
			assert(C.mat(id),id.." is a catalogue finish")
		end
		for _,id in ipairs({"jelly","glassy","standard","later_finish"})do assert(Cues.of({paintMat=id})==nil,id)end
		-- a worn finish wins over the old look's fields (the dressed token carries both)
		assert(Cues.of({paintMat="glitter",finish="matte"})=="glitter"and Cues.of({paintMat="pearl",finish="gloss"})=="pearl")
		assert(Cues.of({paintMat="standard",finish="gloss",sheen=2})==nil,"Standard is plain")
		-- no worn finish: the old look's cue
		assert(Cues.of({finish="matte"})=="matte"and Cues.of({finish="gloss"})=="gloss")
		assert(Cues.of({finish="standard",sheen=-2})=="matte"and Cues.of({sheen=1})=="satin"and Cues.of({sheen=3})=="gloss")
		assert(Cues.of({sheen=1,jellyStage=2})==nil and Cues.of({})==nil and Cues.of(nil)==nil)
		-- every dealable finish with a cue has its words
		for _,row in ipairs(C.Mats)do
			if Cues.ByMat[row.id]then assert(require(game:GetService("ReplicatedStorage").Shared.UICopy).has("colours.mat."..row.id),row.id)end
		end
	end)
	test("the brief's numbers: Reflectance, glow, Matte's tone, the rims and the catchlight",function()
		assert(Cues.reflectance("matte")==0 and Cues.reflectance("satin")==.03 and Cues.reflectance("gloss")==.12)
		assert(Cues.reflectance("pearl")==.12 and Cues.reflectance("glitter")==0 and Cues.reflectance("velvet")==0)
		assert(Cues.reflectance(nil,.2)==.2,"no cue: the part's own")
		assert(Cues.glow("matte")==.5 and Cues.glow("glitter")==.5 and Cues.glow("velvet")==0 and Cues.glow("satin")==1 and Cues.glow(nil)==1)
		local satin,velvet=Cues.spec("satin").rim,Cues.spec("velvet").rim
		assert(satin.scale==1.03 and satin.lighten==.30 and satin.transparency==.9)
		assert(velvet.lighten==.25 and velvet.material=="Fabric"and velvet.transparency<satin.transparency,"velvet's rim is brighter")
		assert(Cues.spec("gloss").shine.width==.14 and Cues.spec("pearl").shine.width==.14)
		local g=Cues.spec("glitter").sparkle
		assert(g.rate==6 and g.lifetime==.5 and g.dots==8)
		assert(Cues.spec("satin").shine==nil and Cues.spec("matte").rim==nil,"each finish its own shape")
	end)
	test("Matte: 6% darker, 8% less saturated; Pearl: +-12 degrees over 6 s, held mid under Reduced Motion",function()
		local c=Color3.new(.8,.4,.2)
		local h0,s0,v0=Cues.toHSV(c.R,c.G,c.B)
		local m=Cues.tone(c,"matte",0,false)
		local h1,s1,v1=Cues.toHSV(m.R,m.G,m.B)
		assert(near(h1,h0,1e-4)and near(s1,s0*.92,1e-4)and near(v1,v0*.94,1e-4),("matte %.3f %.3f"):format(s1/s0,v1/v0))
		assert(Cues.tone(c,"satin",0,false)==c and Cues.tone(c,nil,0,false)==c,"no tone: the colour itself")
		assert(near(Cues.hueShift("pearl",1.5,false),12/360),"a quarter period: +12 degrees")
		assert(near(Cues.hueShift("pearl",4.5,false),-12/360),"three quarters: -12")
		assert(near(Cues.hueShift("pearl",0,false),0)and near(Cues.hueShift("pearl",6,false),0,1e-9))
		assert(Cues.hueShift("pearl",1.5,true)==0,"Reduced Motion holds the middle hue")
		assert(Cues.hueShift("gloss",1.5,false)==0)
		local p=Cues.tone(c,"pearl",1.5,false)
		local hp,sp,vp=Cues.toHSV(p.R,p.G,p.B)
		assert(near((hp-h0)*360,12,.01)and near(sp,s0,1e-4)and near(vp,v0,1e-4),"pearl keeps saturation and value")
		assert(Cues.tone(c,"pearl",1.5,true)==c,"held: the colour itself")
		local w=Cues.lighten(Color3.new(0,.5,1),.3)
		assert(near(w.R,.3)and near(w.G,.65)and near(w.B,1))
	end)
	test("paintPart: the cue's Reflectance on the piece, the part's own back when the cue goes; the toned colour",function()
		local entry={part={Reflectance=.05}}
		local c=Color3.new(.6,.6,.9)
		local out=Cues.paintPart(entry,{appearance={paintMat="gloss"}},c)
		assert(entry.part.Reflectance==.12 and out==c)
		out=Cues.paintPart(entry,{appearance={paintMat="matte"}},c)
		assert(entry.part.Reflectance==0 and out~=c and out.B<c.B)
		Cues.paintPart(entry,{appearance={paintMat="standard"}},c)
		assert(entry.part.Reflectance==.05,"no cue: the authored Reflectance again")
		assert(Cues.paintPart(entry,{appearance={paintMat="velvet"}},c)==c and entry.part.Reflectance==0)
	end)
	test("the catchlight and dots sit on the piece's ellipsoid; a shell hides with its piece",function()
		local half=Vector3.new(1,2,3)
		local p,n=Cues.surfacePoint(half,Vector3.new(0,0,5),1)
		assert(near(p.Z,3)and near(p.X,0)and near(n.Z,1),"on the surface, the normal outward")
		p=Cues.surfacePoint(half,Vector3.new(1,1,1),1)
		local k=(p.X/1)^2+(p.Y/2)^2+(p.Z/3)^2
		assert(near(k,1,1e-6),"on the ellipsoid: "..k)
		p=Cues.surfacePoint(half,Vector3.new(1,1,1),.97)
		k=(p.X/1)^2+(p.Y/2)^2+(p.Z/3)^2
		assert(k<1,"inset sits just inside")
		assert(Cues.shellTransparency(1,.9)==1 and near(Cues.shellTransparency(0,.9),.9)and near(Cues.shellTransparency(.5,.9),.95))
		assert(Cues.dotTransparency(3,nil,false)==Cues.dotTransparency(3,10,true),"Reduced Motion: still dots")
		local a,b=Cues.dotTransparency(1,0,false),Cues.dotTransparency(1,.8,false)
		assert(a~=b and a>=0 and a<=1 and b>=0 and b<=1,"they twinkle")
		local f,u,r=Vector3.new(0,0,-1),Vector3.new(0,1,0),Vector3.new(1,0,0)
		for i=1,8 do assert(Cues.dotDirection(i,f,u,r):Dot(f)>0,"dot "..i.." faces front")end
	end)
	test("never on the face: profile Body only (eyes, catchlights, charms and textured pieces have none)",function()
		local fake={IsA=function()return false end}
		assert(Materials.profile({name="Body",colorRole="body",part=fake})=="Body")
		assert(Materials.profile({name="EyeL",colorRole="body",part=fake})=="Eye")
		assert(Materials.profile({name="EyeGlint",colorRole="ink",faceRole="spark",part=fake})=="Catchlight")
		assert(Materials.profile({name="CharmDot",role="charm",colorRole="secondary",part=fake})=="Charm")
		assert(Materials.profile({name="MouthSmile",colorRole="ink",part=fake})==nil)
		for _,name in ipairs(Cues.RimPieces)do assert(name=="Body"or name=="Head")end
	end)
	test("code review: no per-frame sync where nothing is drawn; Pearl drifts at 10 Hz; cue parts are marked",function()
		for _,cue in ipairs({"satin","gloss","glitter","pearl","velvet"})do assert(Cues.hasParts(cue),cue)end
		assert(not Cues.hasParts("matte")and not Cues.hasParts(nil),"Matte and Standard draw no parts")
		-- wants: only a parts finish, or the last one's parts still to take down
		assert(not Cues.wants({appearance={paintMat="matte"}})and not Cues.wants({appearance={}}))
		assert(Cues.wants({appearance={paintMat="glitter"}}))
		assert(Cues.wants({appearance={paintMat="matte"},cueKey="gloss"}),"switching off Glossy clears its catchlights once")
		assert(not Cues.wants({appearance={paintMat="matte"},cueKey="matte"})and not Cues.wants({appearance={},cueKey=""}))
		-- Pearl's colour is sampled 10 times a second: the same within a tenth, so the part colour is not rewritten
		assert(Cues.DriftHz==10 and Cues.driftTime(1.23)==1.2 and Cues.driftTime(1.29)==1.2 and Cues.driftTime(1.31)==1.3)
		local c=Color3.new(.8,.4,.2)
		local a,b=Cues.tone(c,"pearl",Cues.driftTime(2.01),false),Cues.tone(c,"pearl",Cues.driftTime(2.08),false)
		assert(a.R==b.R and a.G==b.G and a.B==b.B)
		assert(Cues.Attribute=="FinishCue"and Cues.isCue({GetAttribute=function(_,k)return k=="FinishCue"end})and not Cues.isCue(nil))
	end)
	return{passed=#cases,cases=cases}
end
