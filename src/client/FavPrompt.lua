-- Retention slice 4 (artifacts/retention-2026-12-03/SLICE4-PLAN.md 4 and its architect review, SLICE4-BRIEF.md section 3;
-- Onboard `order4`): the Favourite step after the tuck.
--   When     order4 only (the save's arm, order3 on), the nest egg really tucked (a waiver is not a tuck: no toast to
--            follow), in the course (not graduated) and never asked before (TeachMarks `favAsked`, bit 25). Once a save.
--   Beat     Fav.After s after this client first sees the tuck (the tuck toast), the garden free: a small plate at the
--            bottom centre (a heart and "Favourite the game to find your egg again.") rises in; Fav.Read s later Roblox's
--            prompt: pcall(AvatarEditorService.PromptSetFavorite, AES, game.PlaceId, Enum.AvatarItemType.Asset, true)
--            (documented for avatar items; the place id use is unofficial, so every call is pcall'd and a failure skips).
--            The plate fades when the prompt answers or errors.
--   Marked   favAsked is sent on show, BEFORE the prompt, so it never repeats once saved (a leave before the save lands may
--            ask once more: accepted).
--   Holds    the gift chain's deck step (and the deck lesson's pointer) wait while Fav.holding(): from the tuck until
--            PromptSetFavoriteCompleted, an error, or Fav.Timeout s, so "Let's learn to play!" never covers the prompt
--            (Roblox's prompt is not a menu the garden's gate sees).
--   Garden   not free for Fav.FreeWait s once due: skipped this session (the bit stays unset: next session asks).
--   Funnel   the server's V4Beat beats only: "FavShown", then "FavResult:<result>" (Onboard.FavResults). No reward, ever.
-- Pure rules first (spec-checked), then the controller on injected deps; init.client starts it through Order4.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Teach=require(Shared:WaitForChild("TeachMarks"))
local Fav={};Fav.__index=Fav
Fav.Bit="favAsked"
Fav.After=1.5    -- s after the tuck (its toast) before the plate
Fav.Read=1.8     -- s the plate is read before Roblox's prompt
Fav.Timeout=20   -- s the chain waits for the prompt's answer
Fav.FreeWait=10  -- s the garden may stay busy once due before this session skips it
Fav.SayAfter=.5  -- s after the prompt closes before the nest's "Tucked in!" line (Fable render review 3)
Fav.SayCap=25    -- s from the tuck (first seen) the "Tucked in!" line ever waits (re-review: no hold without an end)
Fav.Plate=table.freeze({phone=table.freeze({w=360,h=48,radius=14,heart=22,text=15}),desktop=table.freeze({w=440,h=56,radius=14,heart=26,text=17}),
	bottom=24,rise=8,fadeIn=.24,fadeOut=.16})

-- ── Pure ─────────────────────────────────────────────────────────────────────────────────────────────────────────
-- Is the Favourite due on this snapshot? live = {arm (Onboard.armOf, with order3 on; nil off), teach (Onboard `teach`
-- on), teachMask (this session's latches)}.
function Fav.due(state,live)
	live=live or {}
	if type(state)~="table"or live.arm~="order4"or live.teach~=true then return false end
	local g=state.gifts
	if type(g)~="table"or g.owed~=true then return false end
	local mask=Teach.merge(state.teachMask,live.teachMask)
	if Teach.has(mask,"done")or Teach.has(mask,Fav.Bit)then return false end
	local nest=type(state.nest)=="table"and state.nest or nil
	return nest~=nil and(nest.tucked==true or(tonumber(nest.n)or 0)>=1)
end
-- Pure: the result's name for the server (Onboard.FavResults): an AvatarPromptResult (its Name), a boolean, or ours.
function Fav.resultName(result)
	if typeof(result)=="EnumItem"then result=result.Name end
	if result==true then return "Success"end
	if result==false then return "Failed"end
	if result=="Success"or result=="PermissionDenied"or result=="Failed"or result=="Error"or result=="Timeout"then return result end
	return "Failed"
end
-- Pure: the plate's size for a screen W x H (the phone plate under 900 wide or 500 high).
function Fav.plateSize(W,H)
	return if(tonumber(W)or 0)<900 or(tonumber(H)or 0)<500 then Fav.Plate.phone else Fav.Plate.desktop
end

-- ── The controller ─────────────────────────────────────────────────────────────────────────────────────────────────
-- deps: state(), live() -> {arm, teach, teachMask}, free() -> the garden is free (no menu, card, round), clock(),
--   mark(id) (teachMark), event(name) (onboardEvent), plate(show) (draws or fades the plate; optional),
--   prompt(done(result)) -> false when the call errored (default: AvatarEditorService, Fav.live).
Fav.current=nil -- the running controller (GiftChain and TeachLessons read Fav.holding())
function Fav.new(deps)
	local self=setmetatable({d=deps,phase=nil,seenAt=nil,freeSince=nil,dueSince=nil,result=nil},Fav)
	return self
end
-- Is it due now (this snapshot, this session not finished)?
function Fav:dueNow()
	if self.phase=="done"or self.phase=="skipped"then return false end
	if self.phase~=nil then return true end -- shown: the bit is set now, the step runs to its end
	local ok,live=pcall(self.d.live)
	return Fav.due(self.d.state(),if ok then live else nil)
end
-- Does it hold the chain's deck step now?
function Fav:holds()return self:dueNow()end
function Fav.holding()
	local c=Fav.current
	if not c then return false end
	local ok,holds=pcall(c.holds,c)
	return ok and holds==true
end
-- Does it hold the nest's "Tucked in!" line now? While due or running, and Fav.SayAfter s after it finished.
function Fav:holdsSay()
	if self.phase=="skipped"then return false end
	local now=self.d.clock()
	if self.phase=="done"then
		if not(self.doneAt~=nil and now-self.doneAt<Fav.SayAfter)then return false end
	elseif not self:dueNow()then return false end
	-- capped: from the tuck (the step's first sight of it), never longer than SayCap s
	self.sayFrom=self.sayFrom or self.seenAt or now
	return now-self.sayFrom<Fav.SayCap
end
function Fav.holdingSay()
	local c=Fav.current
	if not c then return false end
	local ok,holds=pcall(c.holdsSay,c)
	return ok and holds==true
end
function Fav:event(name)if self.d.event then pcall(self.d.event,name)end end
function Fav:plate(show)if self.d.plate then pcall(self.d.plate,show)end end
function Fav:finish(result)
	if self.phase=="done"then return end
	self.phase="done"
	local okClock,now=pcall(self.d.clock)
	self.doneAt=if okClock then now else nil
	self.result=Fav.resultName(result)
	self:plate(false)
	self:event("FavResult:"..self.result)
end
-- One look (the controller calls it a few times a second).
function Fav:step()
	local now=self.d.clock()
	if self.phase=="done"or self.phase=="skipped"then return self.phase end
	if self.phase==nil then
		if not self:dueNow()then self.seenAt=nil;self.dueSince=nil;return nil end
		self.seenAt=self.seenAt or now
		if now-self.seenAt<Fav.After then return "waiting"end
		self.dueSince=self.dueSince or now
		local okFree,isFree=pcall(self.d.free)
		local free=okFree and isFree==true
		if not free then
			self.freeSince=nil
			if now-self.dueSince>=Fav.FreeWait then self.phase="skipped";return self.phase end
			return "waiting"
		end
		-- shown: marked first (before the prompt), then the beat and the plate
		self.phase="reading";self.shownAt=now
		self.d.mark(Fav.Bit)
		self:event("FavShown")
		self:plate(true)
		return self.phase
	end
	if self.phase=="reading"then
		if now-self.shownAt<Fav.Read then return self.phase end
		self.phase="prompting";self.promptAt=now
		local called,sent=pcall(self.d.prompt,function(result)self:finish(result)end)
		if not called or sent==false then self:finish("Error")end
		return self.phase
	end
	if self.phase=="prompting"and now-self.promptAt>=Fav.Timeout then self:finish("Timeout")end
	return self.phase
end

-- The game's prompt: Roblox's Favourite prompt for this place, its answer through PromptSetFavoriteCompleted (the first
-- one after the call). -> false when the call errored (Studio, an unsupported client).
function Fav.live(done)
	local Service=game:GetService("AvatarEditorService")
	local link
	local okLink=pcall(function()
		link=Service.PromptSetFavoriteCompleted:Connect(function(result)
			if link then link:Disconnect();link=nil end
			done(result)
		end)
	end)
	if not okLink then return false end
	local ok=pcall(Service.PromptSetFavorite,Service,game.PlaceId,Enum.AvatarItemType.Asset,true)
	if not ok then
		if link then link:Disconnect();link=nil end
		return false
	end
	task.delay(Fav.Timeout+1,function()if link then link:Disconnect();link=nil end end)
	return true
end

-- The plate (SLICE4-BRIEF 3): bottom centre, 24 over the safe area, panel fill and a 2 px ink stroke, a heart and one
-- line. Rises 8 px and fades in .24 s; fades .16 s. Reduced Motion: fades only. -> plate(show).
function Fav.drawer(playerGui,text,reduced)
	local gui,root,heart,label,stroke
	local TweenService=game:GetService("TweenService")
	local function build()
		if gui and gui.Parent then return end
		local Kit=require(script.Parent.DeckKit)
		gui=Instance.new("ScreenGui");gui.Name="EggDropFavPrompt";gui.ResetOnSpawn=false;gui.DisplayOrder=35
		gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
		local camera=workspace.CurrentCamera
		local size=Fav.plateSize(camera and camera.ViewportSize.X or 0,camera and camera.ViewportSize.Y or 0)
		root=Instance.new("Frame");root.Name="Plate";root.AnchorPoint=Vector2.new(.5,1)
		root.Position=UDim2.new(.5,0,1,-Fav.Plate.bottom);root.Size=UDim2.fromOffset(size.w,size.h)
		local okFill,fill=pcall(Kit.color,"panel")
		root.BackgroundColor3=if okFill and typeof(fill)=="Color3"then fill else Color3.fromHex("#2B2A5E");root.BorderSizePixel=0
		local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,size.radius);corner.Parent=root
		stroke=Instance.new("UIStroke");stroke.Color=Color3.fromHex("#15143A");stroke.Thickness=2;stroke.Parent=root
		heart=Instance.new("TextLabel");heart.Name="Heart";heart.BackgroundTransparency=1;heart.AutoLocalize=false;heart.Text="♥"
		heart.TextColor3=Color3.fromHex("#FF5A4D");heart.TextSize=size.heart;heart.Font=Enum.Font.GothamBold
		heart.Size=UDim2.fromOffset(size.heart+8,size.h);heart.Position=UDim2.fromOffset(14,0);heart.Parent=root
		label=Instance.new("TextLabel");label.Name="Text";label.BackgroundTransparency=1;label.Text=text
		label.TextColor3=Color3.new(1,1,1);label.TextSize=size.text;label.FontFace=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.Medium)
		label.TextXAlignment=Enum.TextXAlignment.Left;label.TextTruncate=Enum.TextTruncate.AtEnd
		label.Position=UDim2.fromOffset(size.heart+30,0);label.Size=UDim2.new(1,-(size.heart+44),1,0);label.Parent=root
		root.Parent=gui
		gui.Parent=playerGui
	end
	return function(show)
		if show then
			build()
			local still=reduced and reduced()==true
			local goal=UDim2.new(.5,0,1,-Fav.Plate.bottom)
			root.Position=if still then goal else goal+UDim2.fromOffset(0,Fav.Plate.rise)
			root.BackgroundTransparency,heart.TextTransparency,label.TextTransparency,stroke.Transparency=1,1,1,1
			local info=TweenInfo.new(Fav.Plate.fadeIn,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
			TweenService:Create(root,info,{Position=goal,BackgroundTransparency=0}):Play()
			TweenService:Create(heart,info,{TextTransparency=0}):Play()
			TweenService:Create(label,info,{TextTransparency=0}):Play()
			TweenService:Create(stroke,info,{Transparency=0}):Play()
		elseif gui and gui.Parent then
			local info=TweenInfo.new(Fav.Plate.fadeOut,Enum.EasingStyle.Quad,Enum.EasingDirection.In)
			TweenService:Create(root,info,{BackgroundTransparency=1}):Play()
			TweenService:Create(heart,info,{TextTransparency=1}):Play()
			TweenService:Create(label,info,{TextTransparency=1}):Play()
			TweenService:Create(stroke,info,{Transparency=1}):Play()
			local old=gui;gui=nil
			task.delay(Fav.Plate.fadeOut+.05,function()old:Destroy()end)
		end
	end
end
return Fav
