-- v2 pet names: the text of a pet's name on this client. The server sends piece ids only (the
-- owner's snapshot `names.petNames`, other players' board attribute NameCatalog.Attribute); the
-- text comes from NameCatalog. No name, or any piece this client does not know: the species.
-- Names are proper names: every viewer sees the same authored pieces (labels showing them set
-- AutoLocalize=false so they are never machine-translated).
local Shared=game:GetService("ReplicatedStorage").Shared
local HttpService=game:GetService("HttpService")
local Names=require(Shared.NameCatalog)
local Pets=require(Shared.PetCatalog)
local Text={}

function Text.species(petId)local pet=Pets.byId[petId or ""];return pet and pet.name or "Bear"end
-- The saved piece ids for one of the owner's pets (nil when unnamed).
function Text.ownIds(state,petId)
	local names=type(state)=="table"and state.names
	local map=type(names)=="table"and names.petNames
	local ids=type(map)=="table"and map[petId or ""]
	return if type(ids)=="table"and #ids>0 then ids else nil
end
-- The owner's pet: display text and whether it is a real name (not the species).
function Text.own(state,petId)
	local species=Text.species(petId)
	local ids=Text.ownIds(state,petId)
	local display=Names.display(ids,nil)
	return display or species,display~=nil
end

-- Another player's pet from their board folder (the JSON is parsed once per change).
local parsed=setmetatable({},{__mode="k"})
function Text.boardIds(board,petId)
	if not board then return nil end
	local raw=board:GetAttribute(Names.Attribute)
	if type(raw)~="string"or raw==""then return nil end
	local entry=parsed[board]
	if not entry or entry.raw~=raw then
		local ok,data=pcall(HttpService.JSONDecode,HttpService,raw)
		entry={raw=raw,data=if ok and type(data)=="table"then data else nil}
		parsed[board]=entry
	end
	-- An empty Lua table encodes as "[]": `pets` may be an array (no names) or an object.
	local pets=entry.data and entry.data.pets
	local ids=type(pets)=="table"and pets[petId or ""]
	return if type(ids)=="table"and #ids>0 then ids else nil
end
function Text.ofBoard(board,petId)
	local species=Text.species(petId)
	local display=Names.display(Text.boardIds(board,petId),nil)
	return display or species,display~=nil
end


-- ── Batch 2 lane C: the name's marks (artifacts/handoff-2026-12/FABLE-BRIEFS-2.md 3.1 "the plate gem" and 4.2 "the medal
-- on the pet") ───────────────────────────────────────────────────────────────────────────────────────────────────────
-- The garden has no name plates (Spencer, G1: "garden pets carry no name labels"), so the marks sit on the name where a
-- pet's name shows up close: the inspect card (PetInspect). A 6 px round gem LEFT of the name in the rarest worn tier's
-- colour (Epic and up; Glimmer cycles its three) and the pet's best medal RIGHT of it at 14 px in the stat's colour (the
-- highest tier; ties: panel order; none below 25). No word, no number.
local Medals=require(Shared.Medals)
local StatCatalog=require(Shared.StatCatalog)
local RareLook=require(Shared.RareLook)
Text.MedalSize=14
Text.GemGap=4
-- Pure: the best medal of {statId=level}: {stat, count} or nil (nothing at 25 or more).
function Text.bestMedal(levels)
	if type(levels)~="table"then return nil end
	local best=nil
	for _,stat in ipairs(StatCatalog.Order)do
		local n=Medals.count(levels[stat])
		if n>0 and(best==nil or n>best.count)then best={stat=stat,count=n}end
	end
	return best
end
-- Draws (or clears) the marks around a name label. marks = {tier (RareLook tier or nil), medal ({stat, count} or nil),
-- reduced}. The label keeps its own text and size; a UIPadding makes room for the gem.
function Text.marks(label,marks)
	if typeof(label)~="Instance"then return end
	marks=type(marks)=="table"and marks or {}
	local gemHex=RareLook.gem(marks.tier,os.clock(),marks.reduced==true)
	local gem=label:FindFirstChild("RareGem")
	local pad=label:FindFirstChild("RareGemPad")
	if gemHex then
		if not gem then
			gem=Instance.new("Frame");gem.Name="RareGem";gem.BorderSizePixel=0;gem.AnchorPoint=Vector2.new(0,.5)
			gem.Size=UDim2.fromOffset(RareLook.GemSize,RareLook.GemSize);gem.Position=UDim2.new(0,0,.5,0)
			gem.ZIndex=label.ZIndex+1
			local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(.5,0);corner.Parent=gem
			gem.Parent=label
		end
		local ok,colour=pcall(Color3.fromHex,gemHex)
		if ok and gem.BackgroundColor3~=colour then gem.BackgroundColor3=colour end
		if not pad then pad=Instance.new("UIPadding");pad.Name="RareGemPad";pad.PaddingLeft=UDim.new(0,RareLook.GemSize+Text.GemGap);pad.Parent=label end
	else
		if gem then gem:Destroy()end
		if pad then pad:Destroy()end
	end
	local medal=label:FindFirstChild("BestMedal")
	if type(marks.medal)=="table"then
		if not medal then
			local View=require(script.Parent.MedalView)
			local view=View.new(label,Text.MedalSize)
			medal=view.root;medal.Name="BestMedal";medal.AnchorPoint=Vector2.new(0,.5)
			medal:SetAttribute("Stat","");label:SetAttribute("BestMedalView",true)
			Text.medalViews=Text.medalViews or setmetatable({},{__mode="k"})
			Text.medalViews[medal]=view
		end
		local view=Text.medalViews and Text.medalViews[medal]
		if view and(medal:GetAttribute("Stat")~=marks.medal.stat or medal:GetAttribute("Count")~=marks.medal.count)then
			view.set(marks.medal.stat,marks.medal.count)
			medal:SetAttribute("Stat",marks.medal.stat);medal:SetAttribute("Count",marks.medal.count)
		end
		-- right of the text (its width as drawn), clamped inside the label
		local width=label.TextBounds.X
		local left=if gemHex then RareLook.GemSize+Text.GemGap else 0
		local x=math.min(left+width+Text.GemGap,math.max(0,label.AbsoluteSize.X-Text.MedalSize))
		medal.Position=UDim2.new(0,x,.5,0)
	elseif medal then
		medal:Destroy()
	end
end

return Text
