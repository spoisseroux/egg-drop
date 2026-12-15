-- The photo after a rare hatch (slice R1, artifacts/handoff-2026-12/FABLE-BRIEFS.md 3.4, PLAN-G2-M1-R1.md R1 row 6 and
-- its CaptureService notes; switch rare_hatch_share). For the hatcher only, after an Epic, Sparkle or Glimmer hatch (an
-- unknown rarity reads as Sparkle; never Common, Uncommon or Rare), and never in the player's first session.
--   1  the reveal card gains a third, smaller pill: a camera glyph and "Photo". No pulse, no badge, not the default focus.
--   2  tap: the card hides; the pet in the garden gives a happy hop and a wave under a 16-star burst in the tier's colour
--      (init's pose(): the camera frames the pet, and is put back after); 0.5 s later a white flash (80 ms, 60%) and the
--      shutter (crank_click_2 at 0.5, pitched 1.6; a light tick). CaptureService:TakeScreenshotCaptureAsync takes the
--      shot with UICaptureMode.None (our UI is never in it, so only the card is hidden, for the player's eyes).
--   3  a small card: "Got it!", the picture (240 px wide), Share / Save / Done. Share is Roblox's own share prompt
--      (PromptShareCapture, empty launch data: no referral reward), Save Roblox's own save prompt
--      (PromptSaveCapturesToGallery). Either way the card then reads Done only. Done: back to the reveal card.
--   4  a capture that fails, is refused or never answers (Timeout), or any step that errors: the pill and the card close
--      quietly (the reveal card comes back), no error words.
-- Rules: the prompts open only from the player's tap, once per hatch; nothing is granted for taking, saving or sharing,
-- and nothing counts toward anything. Analytics count the taps (photo, share, save: the server's `rare_photo`), nothing
-- else. Roblox's prompt decides who may share (it offers a download where a share sheet is not allowed): no gate of ours.
local Shared=game:GetService("ReplicatedStorage").Shared
local Announce=require(Shared.HatchAnnounce)
local Copy=require(Shared.UICopy)
local Photo={}
Photo.Lead=.5          -- s from the tap to the flash and the capture (the pet's hop and wave)
Photo.Flash=.08        -- s of white
Photo.FlashTransparency=.4
Photo.Timeout=8        -- s with no capture answer: closed quietly
Photo.Width=240        -- px, the picture on the card
Photo.Burst=16
Photo.Shutter=table.freeze({cue="crank_click_2",speed=1.6,volume=.5})
Photo.DisplayOrder=46  -- over the reveal card (GiftStage 40)
Photo.Plain=table.freeze({common=true,uncommon=true,rare=true}) -- tiers that never offer it

-- Pure ---------------------------------------------------------------------------------------------------------------
-- Does a hatch at this rarity offer the Photo pill? on: rare_hatch_share; returning: this session began as a returning
-- save (nil, not known yet, is no: never the first session).
function Photo.offers(rarity,on,returning)
	if on~=true or returning~=true or type(rarity)~="string"or rarity==""then return false end
	return Photo.Plain[string.lower(rarity)]~=true
end
-- Pure: did a capture succeed (Enum.ScreenshotCaptureResult.Success, or its name)?
function Photo.succeeded(result)
	if result=="Success"then return true end
	local ok,yes=pcall(function()return result==Enum.ScreenshotCaptureResult.Success or(typeof(result)=="EnumItem"and result.Name=="Success")end)
	return ok and yes==true
end
-- The tier word's colour for the burst (an unknown word is Sparkle's).
function Photo.colour(rarity)
	local word=Announce.word(rarity)or "sparkle"
	return Announce.Colours[word]or Announce.Colours.sparkle
end

-- The session ---------------------------------------------------------------------------------------------------------
-- Whether this session began as a returning save, read once from the first Ready snapshot (ThingsTips.returning: the
-- garden intro done, or a veteran). init's gate polls it in; specs set it.
local session={returning=nil}
function Photo.observe(state)
	if session.returning==nil and type(state)=="table"and state.status=="Ready"then
		local ok,returning=pcall(function()return require(script.Parent.ThingsTips).returning(state)end)
		if ok then session.returning=returning==true end
	end
	return session.returning
end
function Photo.setReturning(value)session.returning=value end
-- init.client's gates: state() (the owner snapshot), pet() (my garden pet's visual), report(action) (the server's
-- rare_photo). Setting them starts the once-a-second look for the first Ready snapshot.
local gate={}
function Photo.setGate(g)
	if type(g)~="table"then return end
	gate=g
	if g.state then
		task.spawn(function()
			for _=1,600 do
				if session.returning~=nil then return end
				pcall(function()Photo.observe(g.state())end)
				task.wait(1)
			end
		end)
	end
end
-- The Photo options for a rack egg record (RackShop's reveal), or nil when it does not offer the pill.
function Photo.forRecord(record)
	if type(record)~="table"then return nil end
	if not Photo.offers(record.rarity,Announce.extraOn("share"),session.returning)then return nil end
	return {rarity=record.rarity}
end

-- The flow (pure over deps; specs drive it with fakes) --------------------------------------------------------------
-- deps: service() -> CaptureService (or nil), hide() / show() (the reveal card), pose() (optional: the pet, the burst;
-- may return an undo), flash() (optional: the flash and the shutter), wait(s), delay(s, fn), card(capture, flow) -> the
-- drawn card or nil, report(action), closed(why) (once), started(f) (optional: the flow as it is made, before any
-- yield, so the reveal's teardown can always end it), spawn(fn) (the capture runs on its own thread: task.spawn).
-- The timeout starts before the capture is asked for, so a capture that never answers still closes and restores.
-- -> the flow {state = posing | capturing | card | closed, ...}
function Photo.take(deps)
	local f={state="posing"}
	local function call(fn,...)if type(fn)=="function"then local ok,out=pcall(fn,...);if ok then return out end end;return nil end
	function f.close(why)
		if f.state=="closed"then return false end
		f.state="closed";f.closedWith=why
		if f.card and type(f.card.destroy)=="function"then pcall(f.card.destroy,f.card)end
		call(f.undo)
		call(deps.show)
		call(deps.closed,why)
		return true
	end
	call(deps.started,f)
	call(deps.report,"photo")
	call(deps.hide)
	f.undo=call(deps.pose)
	call(deps.wait,Photo.Lead)
	if f.state~="posing"then return f end
	call(deps.flash)
	f.state="capturing"
	local service=call(deps.service)
	if service==nil then f.close("failed");return f end
	call(deps.delay,Photo.Timeout,function()if f.state=="capturing"then f.close("failed")end end)
	local answered=false
	local spawn=deps.spawn or task.spawn
	local started=pcall(spawn,function()
		local ok=pcall(function()
			local params={UICaptureMode=Enum.UICaptureMode.None}
			service:TakeScreenshotCaptureAsync(function(result,capture)
				if answered then return end
				answered=true
				if f.state~="capturing"then return end
				if not Photo.succeeded(result)or capture==nil then f.close("failed");return end
				f.capture=capture
				local card=call(deps.card,capture,f)
				if not card then f.close("failed");return end
				f.card=card;f.state="card"
			end,params)
		end)
		if not ok and f.state=="capturing"then f.close("failed")end
	end)
	if not started then f.close("failed")end
	return f
end
-- Share or Save, once each, only from the card. -> true when Roblox's prompt was asked for. The card reads Done only.
function Photo.prompt(f,deps,action)
	if type(f)~="table"or f.state~="card"or f.prompted or(action~="share"and action~="save")then return false end
	f.prompted=action
	pcall(deps.report,action)
	local ok=pcall(function()
		local service=deps.service()
		if action=="share"then
			service:PromptShareCapture(Content.fromObject(f.capture),"",function()end,function()end)
		else
			service:PromptSaveCapturesToGallery({f.capture},function()end)
		end
	end)
	if f.card and type(f.card.doneOnly)=="function"then pcall(f.card.doneOnly,f.card)end
	return ok
end

-- Drawn ----------------------------------------------------------------------------------------------------------------
local function node(class,parent,props)
	local n=Instance.new(class)
	for k,v in pairs(props)do n[k]=v end
	n.Parent=parent
	return n
end
local Ink=Color3.fromHex("#2B2140")
local Cream=Color3.fromHex("#FFF8EC")
local function pillButton(parent,name,text,primary)
	local b=node("TextButton",parent,{Name=name,Text=text,AutoButtonColor=true,Font=Enum.Font.GothamBold,TextSize=16,
		TextColor3=if primary then Color3.new(1,1,1)else Ink,BackgroundColor3=if primary then Color3.fromHex("#7A5CF0")else Cream,
		Size=UDim2.fromOffset(74,36),Selectable=true})
	node("UICorner",b,{CornerRadius=UDim.new(.5,0)})
	node("UIStroke",b,{Color=Ink,Thickness=2,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
	return b
end
local function drawCard(playerGui,capture,f,deps)
	local gui=node("ScreenGui",playerGui,{Name="EggDropRarePhoto",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=Photo.DisplayOrder,
		ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
	local w=Photo.Width
	local card=node("Frame",gui,{Name="Card",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(w+28,w*9/16+132),
		BackgroundColor3=Cream})
	node("UICorner",card,{CornerRadius=UDim.new(0,18)})
	node("UIStroke",card,{Color=Ink,Thickness=3})
	node("TextLabel",card,{Name="Title",Text=Copy.get("rarePhoto.title"),Font=Enum.Font.GothamBlack,TextSize=22,TextColor3=Ink,
		BackgroundTransparency=1,Position=UDim2.fromOffset(0,10),Size=UDim2.new(1,0,0,28)})
	local picture=node("ImageLabel",card,{Name="Picture",BackgroundColor3=Color3.new(0,0,0),Position=UDim2.fromOffset(14,44),
		Size=UDim2.fromOffset(w,w*9/16),ScaleType=Enum.ScaleType.Fit})
	node("UICorner",picture,{CornerRadius=UDim.new(0,10)})
	local shown=pcall(function()picture.ImageContent=Content.fromObject(capture)end)
	if not shown and type(capture)=="string"then picture.Image=capture end
	local row=node("Frame",card,{Name="Keys",BackgroundTransparency=1,Position=UDim2.new(0,14,1,-50),Size=UDim2.new(1,-28,0,38)})
	node("UIListLayout",row,{FillDirection=Enum.FillDirection.Horizontal,HorizontalAlignment=Enum.HorizontalAlignment.Center,Padding=UDim.new(0,8)})
	local share=pillButton(row,"Share",Copy.get("rarePhoto.share"),false)
	local save=pillButton(row,"Save",Copy.get("rarePhoto.save"),false)
	local done=pillButton(row,"Done",Copy.get("rarePhoto.done"),true)
	local drawn={gui=gui}
	function drawn:doneOnly()share.Visible=false;save.Visible=false end
	function drawn:destroy()if gui then gui:Destroy();gui=nil end end
	share.Activated:Connect(function()Photo.prompt(f,deps,"share")end)
	save.Activated:Connect(function()Photo.prompt(f,deps,"save")end)
	done.Activated:Connect(function()f.close("done")end)
	return drawn
end
local function flash(playerGui,audio)
	local gui=node("ScreenGui",playerGui,{Name="EggDropRarePhotoFlash",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=Photo.DisplayOrder+1})
	node("Frame",gui,{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=Photo.FlashTransparency,Size=UDim2.fromScale(1,1),BorderSizePixel=0})
	task.delay(Photo.Flash,function()gui:Destroy()end)
	if audio and audio.play then pcall(audio.play,audio,Photo.Shutter.cue,Photo.Shutter.speed,Photo.Shutter.volume)end
	pcall(function()require(script.Parent.Haptics).tick()end)
end
-- The pet's moment: the camera frames my garden pet (from where the camera is, a little closer), a happy hop and a
-- wave, and a 16-star burst in the tier's colour over it. -> undo (the camera put back), or nil.
local function pose(rarity)
	local pet=gate.pet and gate.pet()or nil
	if type(pet)~="table"or typeof(pet.origin)~="Vector3"then return nil end
	local camera=workspace.CurrentCamera
	local saved=camera and{type=camera.CameraType,cf=camera.CFrame,focus=camera.Focus}
	if camera then
		local at=pet.origin+Vector3.new(0,1.2,0)
		local away=camera.CFrame.Position-at
		away=Vector3.new(away.X,0,away.Z)
		if away.Magnitude<.1 then away=Vector3.new(0,0,1)end
		camera.CameraType=Enum.CameraType.Scriptable
		camera.CFrame=CFrame.lookAt(at+away.Unit*7+Vector3.new(0,2.2,0),at)
	end
	pcall(function()
		local Reactions=require(script.Parent.PetReactions)
		if Reactions.trigger(pet,"cheer",os.clock())then pet.poseDirty=true end
		task.delay(.3,function()if not pet.destroyed and pet.greet then pet:greet()end end)
	end)
	pcall(function()
		local part=Instance.new("Part")
		part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch,part.CastShadow=true,false,false,false,false
		part.Transparency=1;part.Size=Vector3.new(.2,.2,.2);part.CFrame=CFrame.new(pet.origin+Vector3.new(0,3,0));part.Parent=workspace
		local e=Instance.new("ParticleEmitter")
		e.Texture="rbxasset://textures/particles/sparkles_main.dds";e.Rate=0;e.Color=ColorSequence.new(Color3.new(1,1,1),Photo.colour(rarity))
		e.LightEmission,e.LightInfluence=1,0;e.Lifetime=NumberRange.new(.6,1);e.Speed=NumberRange.new(4,7);e.SpreadAngle=Vector2.new(180,180)
		e.Drag=3;e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(1,0)});e.Parent=part
		e:Emit(Photo.Burst)
		game:GetService("Debris"):AddItem(part,2)
	end)
	return function()
		-- a Scriptable camera was someone else's shot: put back as Custom (RoomView's rule), so a late undo never
		-- re-locks a camera RoomView has already released
		if camera and saved then
			camera.CameraType=if saved.type==Enum.CameraType.Scriptable then Enum.CameraType.Custom else saved.type
			camera.CFrame=saved.cf;camera.Focus=saved.focus
		end
	end
end
-- GiftStage's half: the pill on the reveal card. stage = {gui (the card's ScreenGui), host, art (the frames to hide),
-- primary() (the card's primary key, to sit by), audio}. options: Photo.forRecord's. -> {destroy()} or nil.
function Photo.attach(stage,options)
	if type(stage)~="table"or typeof(stage.gui)~="Instance"or type(options)~="table"then return nil end
	local Players=game:GetService("Players")
	local playerGui=Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then return nil end
	local attached={used=false}
	local pill=node("TextButton",stage.gui,{Name="RarePhotoPill",Text="📷 "..Copy.get("rarePhoto.pill"),Font=Enum.Font.GothamBold,TextSize=14,
		TextColor3=Ink,BackgroundColor3=Cream,AutoButtonColor=true,Size=UDim2.fromOffset(92,30),ZIndex=60,Visible=false,Selectable=false,
		AnchorPoint=Vector2.new(.5,1)})
	node("UICorner",pill,{CornerRadius=UDim.new(.5,0)})
	node("UIStroke",pill,{Color=Ink,Thickness=2,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
	local follow=game:GetService("RunService").RenderStepped:Connect(function()
		local key=stage.primary and stage.primary()
		local show=not attached.used and typeof(key)=="Instance"and key.Visible and key.AbsoluteSize.X>0
		if show then
			pill.Position=UDim2.fromOffset(math.floor(key.AbsolutePosition.X+key.AbsoluteSize.X/2),math.floor(key.AbsolutePosition.Y-8))
		end
		if pill.Visible~=show then pill.Visible=show end
	end)
	local flow=nil
	local function setStage(on)
		for _,frame in ipairs({stage.host,stage.art})do if typeof(frame)=="Instance"then frame.Visible=on end end
	end
	pill.Activated:Connect(function()
		if attached.used then return end
		attached.used=true;pill.Visible=false
		local deps
		deps={service=function()return game:GetService("CaptureService")end,hide=function()setStage(false)end,show=function()setStage(true)end,
			pose=function()return pose(options.rarity)end,flash=function()flash(playerGui,stage.audio)end,
			wait=task.wait,delay=task.delay,report=function(action)if gate.report then gate.report(action)end end,
			card=function(capture,f)return drawCard(playerGui,capture,f,deps)end,
			started=function(f)flow=f end} -- attached before any yield: the reveal's teardown always ends it
		task.spawn(function()Photo.take(deps)end)
	end)
	function attached.destroy()
		follow:Disconnect()
		if flow and flow.state~="closed"then flow.close("gone")end
		pill:Destroy()
	end
	return attached
end

return Photo
