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
	-- Beta (62) row 2 (Spencer: "Can we build metallic and frosted? Is it possible with all the colors etc?")
	test("beta 62 row 2: Metallic and Frosted are catalogue finishes with a cue, their words, and their own shapes",function()
		local Copy=require(game:GetService("ReplicatedStorage").Shared.UICopy)
		for _,id in ipairs({"metallic","frosted"})do
			assert(Cues.of({paintMat=id})==id and C.mat(id)and C.mat(id).tier=="epic"and Copy.has("colours.mat."..id),id)
		end
		assert(Cues.hasParts("frosted")and Cues.wants({appearance={paintMat="frosted"}}))
		-- Metallic v3: its reflection is the mirror shells (parts), so it syncs every frame like the other parts finishes
		assert(Cues.hasParts("metallic")and Cues.wants({appearance={paintMat="metallic"}}))
		assert(Cues.wants({appearance={paintMat="metallic"},cueKey="gloss"})and Cues.wants({appearance={paintMat="metallic"},cueKey="metallic"}))
		-- a dressed token (Metallic's old-look base is Glossy, Frosted's is Matte): the worn id still wins
		assert(Cues.of(C.dress({paintMat="metallic"}))=="metallic"and Cues.of(C.dress({paintMat="frosted"}))=="frosted")
		local m,f=Cues.spec("metallic"),Cues.spec("frosted")
		assert(m.rim==nil and m.shine==nil and m.sparkle==nil and m.tone==nil,"Metallic v3: no rim, streak or dots, the colour untouched")
		-- Metallic v3 (Spencer on v2's painted bands: "um the gradients are like inverted? sometihng weird"): nothing is
		-- painted. A mirror shell (a bare mesh copy, full Reflectance) shows the real sky, a hair off the surface so the
		-- face stays on top; only Metallic has one, and v2's fixed painted glow is gone
		local mirror=m.mirror
		assert(mirror and mirror.reflectance==1 and mirror.material=="SmoothPlastic"and Enum.Material[mirror.material]~=nil)
		assert(mirror.pad>0 and mirror.pad<=.006,"the shell clears the surface but stays under the blush, mouth and eyes: "..mirror.pad)
		assert(m.emissive==nil and Cues.emissive==nil,"no painted glow mask any more")
		for id,spec in pairs(Cues.Specs)do assert(id=="metallic"or spec.mirror==nil,id)end
		-- the mirror's share follows the colour's brightness, so a dark body keeps its colour under a bright sky
		local black,white,navy=Cues.mirror(Color3.new(0,0,0),mirror),Cues.mirror(Color3.new(1,1,1),mirror),Cues.mirror(Color3.fromHex(C.colour("midnight").hex),mirror)
		assert(black==mirror.low and near(white,mirror.high,1e-6)and navy>black and navy<white and navy<.16,"midnight "..navy)
		assert(mirror.low>=.1 and mirror.high<=.25 and mirror.low<mirror.high,"a sheen over the colour, never a mirror ball")
		for _,row in ipairs(C.Rows)do
			local share=Cues.mirror(Color3.fromHex(row.hex),mirror)
			assert(share>=mirror.low-1e-6 and share<=mirror.high+1e-6,row.id)
		end
		assert(Cues.mirror(nil,mirror)==mirror.low and Cues.mirror(Color3.new(1,1,1),nil)==0)
		-- it fades out with the daylight: a night sky is dark, and a mirror would put the dark on top of the pet
		assert(Cues.mirrorDay(1,mirror)==1 and Cues.mirrorDay(.9,mirror)==1 and Cues.mirrorDay(.12,mirror)==0 and Cues.mirrorDay(0,mirror)==0)
		local dusk=Cues.mirrorDay(.55,mirror)
		assert(dusk>0 and dusk<1 and Cues.mirrorDay(.4,mirror)<dusk,"a smooth step through dusk")
		assert(Cues.mirrorDay(nil,mirror)==1 and Cues.mirrorDay(0/0,mirror)==1,"no clock: full")
		-- the body-colour pieces only: never the face, a charm, a wearable or the secondary trims
		assert(Cues.mirrors({name="Head",colorRole="body"})and Cues.mirrors({name="FootL",colorRole="body"}))
		assert(not Cues.mirrors({name="Muzzle",colorRole="secondary"})and not Cues.mirrors({name="EyeL",colorRole="face"}))
		assert(not Cues.mirrors({name="CharmDot",colorRole="secondary",role="charm"})and not Cues.mirrors({name="Hat",colorRole="body",role="wear"}))
		assert(not Cues.mirrors({name="Cheek",colorRole="body",faceRole="cheek"})and not Cues.mirrors(nil))
		assert(f.rim.material=="Ice"and f.rim.frost==.5 and f.sparkle.still==true and f.sparkle.dots==8 and f.shine==nil)
		assert(Enum.Material[f.rim.material]~=nil)
		assert(Cues.glow("metallic")==.6 and Cues.glow("frosted")==.35)
		assert(Cues.reflectance("metallic")==.2 and Cues.reflectance("frosted")==0)
		-- every finish with a rim keeps its own look: no two share material and transparency
		local seen={}
		for id,spec in pairs(Cues.Specs)do
			if spec.rim then
				local key=spec.rim.material..":"..spec.rim.transparency
				assert(not seen[key],id.." shares a rim with "..tostring(seen[key]));seen[key]=id
			end
		end
	end)
	test("beta 62 row 2: both read on every colour: Metallic the colour itself (the mirror is a shell over it), Frosted paler and icier",function()
		local function luma(c)return .299*c.R+.587*c.G+.114*c.B end
		for _,row in ipairs(C.Rows)do
			local c=Color3.fromHex(row.hex)
			-- Metallic: the catalogue colour untouched (the mirror shell lays the sky over it)
			local m=Cues.tone(c,"metallic",0,false)
			assert(m==c,row.id.." metallic keeps the colour")
			-- Frosted: 28% toward ice, so paler (or as pale) and bluer, and still nearer its own colour than to ice
			local f=Cues.tone(c,"frosted",0,false)
			local ice=Cues.Ice.tone
			assert(f.B>=c.B-1e-6 and luma(f)>=luma(c)-.02,row.id.." frosted is paler")
			local own=math.abs(f.R-c.R)+math.abs(f.G-c.G)+math.abs(f.B-c.B)
			local toIce=math.abs(f.R-ice[1])+math.abs(f.G-ice[2])+math.abs(f.B-ice[3])
			assert(own<=toIce+1e-6 or toIce<.2,row.id.." frosted keeps its colour")
			-- the coat and the specks stand off the frosted body: ice white, or glacier blue on the palest ones
			local frost=Cues.frost(f)
			local gap=math.abs(frost.R-f.R)+math.abs(frost.G-f.G)+math.abs(frost.B-f.B)
			assert(gap>=.2,row.id.." frost specks vanish: "..gap)
		end
		-- white and cream: the frost turns ice blue so the coat still shows
		local white=Cues.tone(Color3.new(1,1,1),"frosted",0,false)
		local frost=Cues.frost(white)
		assert(frost.R<.5 and frost.B==.95,"glacier blue on white")
		local dark=Cues.frost(Color3.new(.1,.1,.3))
		assert(dark.R>.9 and dark.G>.9,"ice white on a dark body")
		assert(Cues.frost(nil).R==Cues.Ice.white[1])
		local sky=Cues.frost(Cues.tone(Color3.fromHex(C.colour("tide").hex),"frosted",0,false))
		assert(sky.R>.9,"a blue body takes the white frost")
		-- the Ice shell is pulled half-way to the frost colour
		local c=Color3.new(.2,.5,.3)
		local rim=Cues.rimColor(c,Cues.spec("frosted").rim)
		local l=Cues.lighten(c,.35)
		local fr=Cues.frost(c)
		assert(near(rim.R,(l.R+fr.R)/2)and near(rim.G,(l.G+fr.G)/2)and near(rim.B,(l.B+fr.B)/2))
		assert(Cues.rimColor(c,Cues.spec("satin").rim).R==Cues.lighten(c,.30).R,"the other rims: lightened only")
		-- Frosted's specks never twinkle (no emitter, one steady transparency); Glitter's still do
		local sp=Cues.spec("frosted").sparkle
		assert(Cues.dotTransparency(1,0,false,sp)==.1 and Cues.dotTransparency(1,.8,false,sp)==.1 and Cues.dotTransparency(4,nil,true,sp)==.1)
		local g=Cues.spec("glitter").sparkle
		assert(Cues.dotTransparency(1,0,false,g)~=Cues.dotTransparency(1,.8,false,g))
	end)
	test("beta 62 row 2: Metallic wears its own surface only when the template is verified (two-tone: both); else the Glossy one",function()
		local Config=require(client.PetMaterialConfig)
		assert(Config.MatProfiles.metallic=="BodyMetallic"and Config.MatProfiles.frosted==nil,"Frosted wears the Matte surface")
		assert(Config.TwoToneProfiles.BodyMetallic=="BodyTwoToneMetallic")
		local function template(name,verified)
			local attributes={MaterialVersion=Config.Version,MaterialProfile=name,NativeVerified=verified}
			return{Name=name,IsA=function(_,class)return class=="SurfaceAppearance"end,GetAttribute=function(_,key)return attributes[key]end}
		end
		local function pack(children)
			local signal={Connect=function()end}
			local self={ChildAdded=signal,ChildRemoved=signal}
			function self:GetChildren()return children end
			for _,child in ipairs(children)do child.Parent=self end
			return self
		end
		local worn={paintMat="metallic"}
		local ready=pack({template("BodyMetallic",true)})
		local pending=pack({template("BodyMetallic",false)})
		assert(Materials.matProfile(ready,worn,false)=="BodyMetallic")
		assert(Materials.matProfile(pending,worn,false)==nil,"not verified: the old-look surface stays")
		assert(Materials.matProfile(pending,worn,true)=="BodyMetallic","a preview that allows unverified finishes")
		assert(Materials.matProfile(pack({}),worn,false)==nil and Materials.matProfile(nil,worn,false)==nil)
		assert(Materials.matProfile(ready,{paintMat="frosted"},false)==nil and Materials.matProfile(ready,{paintMat="gloss"},false)==nil)
		assert(Materials.matProfile(ready,{},false)==nil and Materials.matProfile(ready,nil,false)==nil)
		-- a two-tone pet needs its two-tone variant too
		assert(Materials.matProfile(ready,worn,false,pack({template("BodyTwoToneMetallic",true)}))=="BodyMetallic")
		assert(Materials.matProfile(ready,worn,false,pack({template("BodyTwoToneMetallic",false)}))==nil)
		assert(Materials.matProfile(ready,worn,false,false)==nil,"no two-tone pack at all")
	end)
	test("beta 62 row 10: a blush cut-out takes the cheek colour as its surface tint; a plain cheek only its part colour",function()
		local Face=require(client.PetFace)
		local Palette=require(game:GetService("ReplicatedStorage").Shared.PetPalette)
		local skin={}
		local part={Color=Color3.new(1,1,1),Material=Enum.Material.SmoothPlastic}
		function part:FindFirstChildWhichIsA(class)return if class=="SurfaceAppearance"then skin else nil end
		skin.Parent=part
		local entry={part=part,faceRole="cheek",faceBaseColor=Color3.new(1,.7,.75),faceBaseMaterial=Enum.Material.SmoothPlastic}
		local rose=Color3.new(.6,.1,.3)
		Face.paint(entry,true,rose,1)
		local want=Palette.cutoutTint(rose)
		assert(part.Color==rose and near(skin.Color.R,want.R)and near(skin.Color.G,want.G)and near(skin.Color.B,want.B))
		local first=skin.Color
		Face.paint(entry,true,rose,1)
		assert(skin.Color==first,"the same colour is not written again")
		-- a plain cheek (no surface): the part colour only, and never an error
		local plain={Color=Color3.new(1,1,1),Material=Enum.Material.SmoothPlastic,FindFirstChildWhichIsA=function()return nil end}
		local e2={part=plain,faceRole="cheek",faceBaseColor=rose,faceBaseMaterial=Enum.Material.SmoothPlastic}
		Face.paint(e2,true,nil,1)
		assert(plain.Color==rose and e2.cheekSkin==false)
		-- an eye glint is not a cheek: no lookup
		local glint={Color=Color3.new(1,1,1),Material=Enum.Material.SmoothPlastic}
		Face.paint({part=glint,faceRole="spark",faceBaseColor=rose,faceBaseMaterial=Enum.Material.SmoothPlastic},false,nil,1)
	end)
	return{passed=#cases,cases=cases}
end
