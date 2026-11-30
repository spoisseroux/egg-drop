-- Beta (62) row 10 (Spencer: "Should / does the cheek blush on the bear change with the color or something! Should
-- it?"; Fable, artifacts/qa-2026-11-30-beta62/LOOK-MATERIALS-BLUSH.md): the blush follows the body (PetPalette.blushFor).
-- An undyed pet keeps its own blush exactly; on every catalogue colour the blush is a warm rose that stands off the
-- body (CIE76 delta E of 24 or more); deeper and richer on pink, red and magenta bodies (Dragonfruit); a light rose on
-- dark bodies; the candy rose on blue and green ones; and every blush is a colour the Bear's pink cut-out can be
-- tinted to (PetPalette.cutoutTint). Offline: scripts/run_dash_server_specs.py.
return function()
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Palette=require(Shared.PetPalette)
	local C=require(Shared.ColourCatalog)
	local Hue=require(Shared.HueCatalog)
	local Defs=require(Shared.PetRigDefinitions)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b,eps)return math.abs(a-b)<=(eps or 1e-6)end
	local function same(a,b,eps)return near(a.R,b.R,eps)and near(a.G,b.G,eps)and near(a.B,b.B,eps)end
	local function luma(c)return .299*c.R+.587*c.G+.114*c.B end
	local function hsv(c)
		local max,min=math.max(c.R,c.G,c.B),math.min(c.R,c.G,c.B)
		local d=max-min
		local h=0
		if d>0 then
			if max==c.R then h=((c.G-c.B)/d)%6 elseif max==c.G then h=(c.B-c.R)/d+2 else h=(c.R-c.G)/d+4 end
			h/=6
		end
		return h*360,(if max>0 then d/max else 0),max
	end
	local function lab(c)
		local function lin(x)return if x<=.04045 then x/12.92 else((x+.055)/1.055)^2.4 end
		local r,g,b=lin(c.R),lin(c.G),lin(c.B)
		local X,Y,Z=.4124*r+.3576*g+.1805*b,.2126*r+.7152*g+.0722*b,.0193*r+.1192*g+.9505*b
		local function f(t)return if t>.008856 then t^(1/3)else 7.787*t+16/116 end
		local fx,fy,fz=f(X/.9505),f(Y),f(Z/1.089)
		return 116*fy-16,500*(fx-fy),200*(fy-fz)
	end
	local function deltaE(a,b)
		local l1,a1,b1=lab(a)
		local l2,a2,b2=lab(b)
		return math.sqrt((l1-l2)^2+(a1-a2)^2+(b1-b2)^2)
	end
	local OWN=Color3.fromHex("#FFB0BC") -- the Bear's
	local function hex(id)return Color3.fromHex(C.colour(id).hex)end

	test("an undyed pet keeps its own blush exactly, and its cheeks rest as they did",function()
		local n=0
		for petId,def in pairs(Defs)do
			if type(def)=="table"and def.palette and def.palette.blush then
				local p=Palette.resolve(petId)
				local own=Color3.fromHex(def.palette.blush)
				assert(same(p.blush,own,0),petId.." blush moved")
				local under=Color3.fromHex(def.faceBody or def.palette.body)
				local rest=Palette.Blush.Rest
				assert(near(p.cheek.R,under.R+(own.R-under.R)*rest)and near(p.cheek.G,under.G+(own.G-under.G)*rest)
					and near(p.cheek.B,under.B+(own.B-under.B)*rest),petId.." cheek")
				n+=1
			end
		end
		assert(n>=2,"rigs with a blush: "..n)
		assert(same(Palette.blushFor(Color3.new(1,1,1),OWN),OWN,0),"white: the rig's own")
		assert(Palette.blushFor(nil,OWN)==OWN and Palette.Blush.Rest==.82)
	end)
	test("every catalogue colour: a rose (hue 325..12 degrees) that stands off the body by delta E 24 or more",function()
		local weakest,weakestId=math.huge,nil
		for _,row in ipairs(C.Rows)do
			local body=Color3.fromHex(row.hex)
			local blush=Palette.blushFor(body,OWN)
			local h,s=hsv(blush)
			assert(h>=325 or h<=12,row.id.." blush hue "..h)
			assert(s>=.25 and blush.R>blush.G and blush.R>blush.B,row.id.." is not a rose")
			local e=deltaE(body,blush)
			if e<weakest then weakest,weakestId=e,row.id end
		end
		assert(weakest>=24,("weakest: %s %.1f"):format(tostring(weakestId),weakest))
		-- the four pots, their mixes and partial doses (any colour the body can be) stay roses too
		for _,item in ipairs(Hue.Order)do
			for _,weight in ipairs({.3,.65,1})do
				local body=Palette.tint(Color3.new(1,1,1),item.color,weight)
				local blush=Palette.blushFor(body,OWN)
				local h=hsv(blush)
				assert(h>=325 or h<=12,item.id.." "..weight)
				assert(deltaE(body,blush)>=20,item.id.." "..weight.." "..deltaE(body,blush))
			end
		end
	end)
	test("the old fixed pink failed where the new blush reads: the light pinks (Cotton Candy, Bubblegum, Watermelon)",function()
		for _,id in ipairs({"cotton_candy","bubblegum","watermelon","peach_fuzz"})do
			local body=hex(id)
			assert(deltaE(body,Palette.blushFor(body,OWN))>deltaE(body,OWN)+10,id)
		end
	end)
	test("pink, red and magenta bodies: deeper and richer (Dragonfruit); dark bodies: a lighter rose; blue and green: candy rose",function()
		for _,id in ipairs({"dragonfruit","rose","bubblegum","cotton_candy","pixie_pink","strawberry","watermelon"})do
			local body=hex(id)
			local blush=Palette.blushFor(body,OWN)
			local _,sb=hsv(body)
			local _,s=hsv(blush)
			assert(luma(blush)<luma(body)-.12,id.." is not deeper")
			assert(s>=sb+.08 and s>=.6,id.." is not richer")
		end
		for _,id in ipairs({"midnight","liquorice","chocolate","galaxy","ruby_jam","charcoal"})do
			local body=hex(id)
			assert(luma(Palette.blushFor(body,OWN))>luma(body)+.2,id.." needs a lighter blush")
		end
		local B=Palette.Blush
		for _,id in ipairs({"sky_blue","tide","clover","green_apple","lagoon","iris"})do
			local h,s,v=hsv(Palette.blushFor(hex(id),OWN))
			assert(near(h,B.Rose*360,.5)and near(s,B.Candy.sat,.01)and near(v,B.Candy.value,.01),id..": the candy rose")
		end
		-- softer on a pale body: between the rig's own blush and the candy rose
		local _,pale=hsv(Palette.blushFor(hex("lavender_milk"),OWN))
		local _,own=hsv(OWN)
		assert(pale>=own-1e-6 and pale<B.Candy.sat,"a pale body keeps a soft blush: "..pale)
	end)
	test("no jump between neighbours: a small step in the body is a small step in the blush",function()
		local worst=0
		for _,row in ipairs(C.Rows)do
			local a=Color3.fromHex(row.hex)
			for _,d in ipairs({{.01,0,0},{0,.01,0},{0,0,.01}})do
				local b=Color3.new(math.clamp(a.R+d[1],0,1),math.clamp(a.G+d[2],0,1),math.clamp(a.B+d[3],0,1))
				local x,y=Palette.blushFor(a,OWN),Palette.blushFor(b,OWN)
				worst=math.max(worst,math.abs(x.R-y.R),math.abs(x.G-y.G),math.abs(x.B-y.B))
			end
		end
		assert(worst<.08,"a 1% step moved the blush "..worst)
	end)
	test("resolve carries it: a worn colour, a pot and a dose all give blushFor(body); the face ink stays",function()
		local base=Palette.resolve("pip")
		local own=base.blush
		for _,token in ipairs({{mainColour="dragonfruit"},{body="rose",bodyRank=3},{mainColour="midnight",secondaryColour="rose"}})do
			local p=Palette.resolve("pip",token)
			assert(same(p.blush,Palette.blushFor(p.body,own),0),"blush follows the body")
			assert(not same(p.blush,own,1e-3),"it moved")
			assert(same(p.cheek,Palette.cheekRest("pip",p.body,p.blush),0))
			assert(same(p.face,base.face,0)and same(p.ivory,base.ivory,0),"the eyes keep their ink")
		end
		-- the second colour alone never moves the blush (the cheeks sit on the body colour)
		local s=Palette.resolve("pip",{secondaryColour="dragonfruit"})
		assert(same(s.blush,own,0))
	end)
	test("the blush cut-outs: every blush is a tint of their pink (cutoutTint multiplies back to it)",function()
		local pink=Palette.CutoutPink
		assert(same(pink,Color3.fromHex("#FFB0BC"),0))
		assert(same(Palette.cutoutTint(pink),Color3.new(1,1,1),1e-6),"the pink itself: no tint")
		for _,row in ipairs(C.Rows)do
			local blush=Palette.blushFor(Color3.fromHex(row.hex),OWN)
			local t=Palette.cutoutTint(blush)
			assert(t.R<=1 and t.G<=1 and t.B<=1 and t.R>=0 and t.G>=0 and t.B>=0)
			assert(near(t.R*pink.R,blush.R,1e-4)and near(t.G*pink.G,blush.G,1e-4)and near(t.B*pink.B,blush.B,1e-4),
				row.id.." is out of the cut-out's reach")
		end
		-- a colour the pink cannot reach clamps (never above 1)
		local t=Palette.cutoutTint(Color3.new(1,1,1))
		assert(t.R==1 and t.G==1 and t.B==1)
	end)
	return{passed=#cases,cases=cases}
end
