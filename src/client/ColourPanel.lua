-- The colour system (COLOUR-SYSTEM-PLAN.md, switch rack_colours): the Colour and Materials tabs' cards while the snapshot
-- carries public.rack.paint. Pure model; HueEggView draws them with its card grid, pane and one action, as it draws
-- PaintPanel's. Single picks, no mixing, no pots: one tap previews on the pet, the pane's button (or a second tap) wears
-- it (paintWear, free).
--   Colour (channel "main" | "secondary"): Original, then "Your old paint" (only while that channel has paint doses:
--     the old look, kept until the player picks a colour), then every owned colour by family (ColourCatalog.Families
--     order), light to deep, then "More colours" (how many are still to find: opens the Paint Egg).
--   Materials (channel "mat"; was Shine): Standard, then "Your old material" (only while the pet has a finish or shine
--     doses), then every finish the Customization Egg can deal plus any owned one, in the catalogue's order: owned ones
--     wearable, the rest LOCKED cards (beta 60 row 7, Spencer: "show all the ones that can be unlocked from the colors
--     egg"). A locked card previews on the pet and its button opens the Customization Egg; it never wears.
-- Card ids: "c:<value>" (Colour), "m:<value>" (Materials) and "x:<value>" (a locked material); value is what paintWear
-- sends ("original", "standard", an id, "none" for the old look) or "more". Only "c:" and "m:" cards ever send.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Catalog=require(Shared:WaitForChild("ColourCatalog"))
local Copy=require(Shared:WaitForChild("UICopy"))
local Panel={}
local shadeRank={};for i,s in ipairs(Catalog.Shades)do shadeRank[s]=i end
local familyRank={};for i,f in ipairs(Catalog.Families)do familyRank[f]=i end
local rowRank={};for i,r in ipairs(Catalog.Rows)do rowRank[r.id]=i end

function Panel.paint(state)
	local r=type(state)=="table"and state.rack or nil
	local p=type(r)=="table"and r.paint or nil
	return if type(p)=="table"then p else nil
end
-- Is the colour system's Dress up on for this snapshot?
function Panel.on(state)return Panel.paint(state)~=nil end
function Panel.value(id)return if type(id)=="string"then string.sub(id,3)else nil end
function Panel.isCard(id)
	local p=type(id)=="string"and string.sub(id,1,2)or nil
	return p=="c:"or p=="m:"or p=="x:"
end
-- The pet's worn picks from the snapshot: {main, secondary, mat}.
function Panel.worn(state,petId)
	local p=Panel.paint(state)
	local w=p and type(p.worn)=="table"and p.worn[petId]or nil
	return if type(w)=="table"then w else {}
end
local function doses(state,petId,channel)
	local row=type(state.petHues)=="table"and state.petHues[petId]or nil
	local c=type(row)=="table"and row[channel]or nil
	if type(c)~="table"then return false end
	for _,n in pairs(c)do if type(n)=="number"and n>0 then return true end end
	return false
end
local function oldShine(state,petId)
	local f=type(state.petFinish)=="table"and state.petFinish[petId]or nil
	if type(f)=="table"and((tonumber(f.sheen)or 0)~=0 or(tonumber(f.jelly)or 0)~=0)then return true end
	local m=type(state.petMaterials)=="table"and state.petMaterials[petId]or nil
	return type(m)=="string"and m~="standard"
end
-- The owned colour ids in the panel's order: family, then shade (light to deep), then the catalogue's.
function Panel.ownedColours(state)
	local p=Panel.paint(state)
	local list={}
	for id in pairs(p and type(p.owned)=="table"and p.owned or {})do if Catalog.colour(id)then table.insert(list,id)end end
	table.sort(list,function(a,b)
		local x,y=Catalog.colour(a),Catalog.colour(b)
		if familyRank[x.family]~=familyRank[y.family]then return familyRank[x.family]<familyRank[y.family]end
		if shadeRank[x.shade]~=shadeRank[y.shade]then return shadeRank[x.shade]<shadeRank[y.shade]end
		return rowRank[a]<rowRank[b]
	end)
	return list
end
function Panel.ownedMats(state)
	local p=Panel.paint(state)
	local list={}
	for _,row in ipairs(Catalog.Mats)do if p and type(p.mats)=="table"and p.mats[row.id]then table.insert(list,row.id)end end
	return list
end
local function card(id,name,current,ready,extra)
	local c={id=id,value=Panel.value(id),name=name,current=current==true}
	c.action=if c.value=="more"then "hatch"elseif c.current then "current"else "wear"
	c.button=Copy.get(if c.action=="hatch"then "colours.panel.find"elseif c.current then "colours.panel.wearing"else "colours.panel.wear")
	c.enabled=ready==true and c.action~="current"
	c.status=if c.current then Copy.get("colours.panel.now")else ""
	for k,v in pairs(extra or {})do c[k]=v end
	return c
end
-- Pure: the Colour tab's cards for `channel`. `ready`: nothing saving and the pet can be edited.
function Panel.cards(state,petId,channel,ready)
	state=state or {}
	local worn=Panel.worn(state,petId)[channel]
	local old=doses(state,petId,channel)
	local out={}
	table.insert(out,card("c:original",Copy.get("colours.panel.original"),worn=="original"or(worn==nil and not old),ready,
		{line=Copy.get("colours.panel.originalLine")}))
	if old then
		table.insert(out,card("c:none",Copy.get("colours.panel.oldPaint"),worn==nil,ready,{line=Copy.get("colours.panel.oldPaintLine")}))
	end
	for _,id in ipairs(Panel.ownedColours(state))do
		local row=Catalog.colour(id)
		table.insert(out,card("c:"..id,row.name,worn==id,ready,{hex=row.hex,family=row.family,tier=row.tier,
			line=Copy.get("colours.panel.line",{family=Copy.get("colours.family."..row.family),tier=Copy.get("colours.tier."..row.tier)}),
			pill=if row.tier~="common"then Copy.get("colours.tier."..row.tier)else nil}))
	end
	-- still to find: the colours the egg can deal (not held, not retired) the save does not own
	local left=0
	local p=Panel.paint(state)
	local owned=p and type(p.owned)=="table"and p.owned or {}
	for _,row in ipairs(Catalog.Rows)do if Catalog.dealable(row.id)and not owned[row.id]then left+=1 end end
	if left>0 then
		table.insert(out,card("c:more",Copy.get("colours.panel.more"),false,ready,{line=Copy.get("colours.panel.moreLine",{count=left}),
			status=Copy.get("colours.panel.moreCount",{count=left}),locked=true}))
	end
	return out
end
-- Pure: the Materials tab's cards (beta 60 row 7: every finish the egg can deal, locked until owned; no "More" card).
function Panel.matCards(state,petId,ready)
	state=state or {}
	local worn=Panel.worn(state,petId).mat
	local old=oldShine(state,petId)
	local out={}
	table.insert(out,card("m:standard",Copy.get("colours.panel.standard"),worn=="standard"or(worn==nil and not old),ready,
		{line=Copy.get("colours.panel.standardLine")}))
	if old then table.insert(out,card("m:none",Copy.get("colours.panel.oldShine"),worn==nil,ready,{line=Copy.get("colours.panel.oldShineLine")}))end
	local p=Panel.paint(state)
	local mats=p and type(p.mats)=="table"and p.mats or {}
	for _,row in ipairs(Catalog.Mats)do
		local pill=if row.tier~="common"then Copy.get("colours.tier."..row.tier)else nil
		if mats[row.id]then
			table.insert(out,card("m:"..row.id,row.name,worn==row.id,ready,{tier=row.tier,line=Copy.get("colours.mat."..row.id),pill=pill}))
		elseif Catalog.dealable(row.id)then
			-- locked: its own id and action, so nothing can ever send a paintWear for it
			local c=card("x:"..row.id,row.name,false,ready,{tier=row.tier,pill=pill,locked=true,lock=true,
				line=Copy.get("colours.panel.lockedLine"),status=Copy.get("colours.panel.locked")})
			c.action="hatch";c.button=Copy.get("colours.panel.lockedButton");c.enabled=ready==true
			table.insert(out,c)
		end
	end
	return out
end
-- Pure: the paintWear a card sends, or nil (Find more, the current pick, an unknown card).
function Panel.request(c,petId,channel)
	if type(c)~="table"or c.action~="wear"or type(petId)~="string"then return nil end
	local mat=string.sub(c.id,1,2)=="m:"
	return {petId=petId,channel=if mat then "mat"else channel,colourId=c.value}
end
-- Act on a card: wear it (intent:wear), or (More) go and hatch a Paint Egg. intents = {wear (PaintWearIntent), hatch()}.
function Panel.act(c,intents,petId,channel)
	if type(c)~="table"or not c.enabled then return false end
	if c.action=="hatch"then return type(intents.hatch)=="function"and intents.hatch()==true end
	local r=Panel.request(c,petId,channel)
	if not r or not intents.wear then return false end
	return intents.wear:wear(r.petId,r.channel,r.colourId)
end
-- Pure: the look a focused card previews (nothing saved). Colour cards set the channel's worn id ("none": the old
-- look); Materials cards (and a locked one, to try it on) set the finish's look ("none": the pet's old finish, kept on
-- the token as `oldLook`).
function Panel.preview(a,id,channel)
	a=table.clone(a or {})
	local v=Panel.value(id)
	if string.sub(id,1,2)=="c:"then
		local key=if channel=="secondary"then "secondaryColour"else "mainColour"
		if v=="none"then a[key]=nil elseif v~="more"then a[key]=v end
	elseif(string.sub(id,1,2)=="m:"or string.sub(id,1,2)=="x:")and v~="more"then
		if v=="none"then
			local old=a.oldLook
			a.paintMat=nil
			if type(old)=="table"then a.finish,a.sheen,a.jellyStage=old.finish,old.sheen,old.jellyStage end
		else
			a.paintMat=v;Catalog.dress(a)
		end
	end
	return a
end
return Panel
