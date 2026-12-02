-- v2 pet names: the Names Egg hatch on the v2 Pop-Out Stage (HatchItemStage, kind "name").
-- The egg shakes, cracks and pops in the well, and a cream name key (the piece, with the egg
-- mark) springs out of it. The result card says the piece is yours for every pet, shows the pool
-- it came from in the open (the egg card's odds, or the fixed order), and ends on Use it
-- (primary: puts the piece in the next free slot of the naming screen) and Done.
-- Own ScreenGui above the naming screen, its own ContextAction and its own hatch clock.
local ContextActionService=game:GetService("ContextActionService")
local GuiService=game:GetService("GuiService")
local RunService=game:GetService("RunService")
local Shared=game:GetService("ReplicatedStorage").Shared
local Names=require(Shared.NameCatalog)
local UICopy=require(Shared.UICopy)
local Kit=require(script.Parent.DeckKit)
local Stage=require(script.Parent.HatchItemStage)
local Pose=require(script.Parent.HatchDisplayPose)
local Rarity=require(script.Parent.HatchRarityCue)
local Asmr=require(script.Parent.HatchAsmr)
local PiecesSheet=require(script.Parent.NamePiecesSheet)
local CardWords=require(script.Parent.RevealCardWords)
local Reveal={}
Reveal.__index=Reveal
Reveal.Kind="name"
Reveal.Pink=Color3.fromHex("#FF86C8")

-- A scene for the stage: the 2D egg, then the name key.
-- Beta 61 row 17 (Spencer: "the 2d egg on the egg hatch animation for the name egg was just empty?"): the egg was the
-- hatch atlas's plain white silhouette tinted a pale pink, a blank shape on the bright well. It is now the Names Egg's
-- own shell as the Hatch eggs tile shows it (EggArt, the Material Egg's art: EggHatchView's artOf("name"), beta 57),
-- in a CanvasGroup so it fades and rocks as one. The cracks, the light and the shards are the stage's build-up
-- (HatchDramaFx), placed on it through scene:eggScreenRect().
-- 2026-12-02 (Spencer: "Three of the eggs have the same texture"): the Names Egg's own art (EggArtAssets' second sheet)
Reveal.EggArt="name"
Reveal.EggBox=table.freeze({size=.70,y=.527,ovalTop=.07,ovalBottom=.89}) -- EggArt's ovoid spans .07 to .89 of its square
local function nameScene(receipt)
	local root=Instance.new("Frame");root.Name="NameEggScene";root.BackgroundTransparency=1;root.Size=UDim2.fromScale(1,1)
	local box=Reveal.EggBox
	local egg=Instance.new("CanvasGroup");egg.Name="NameEgg";egg.BackgroundTransparency=1;egg.AnchorPoint=Vector2.new(.5,.5)
	egg.Position=UDim2.fromScale(.5,box.y);egg.Size=UDim2.fromScale(box.size,box.size);egg.ZIndex=root.ZIndex;egg.Parent=root
	local aspect=Instance.new("UIAspectRatioConstraint");aspect.AspectRatio=1;aspect.Parent=egg
	require(script.Parent.EggArt).create(egg,Reveal.EggArt,UDim2.fromScale(0,0),UDim2.fromScale(1,1),egg.ZIndex+1,"NameEggShell")
	-- The hero: a cream key with the piece's name (a proper name: never auto-translated).
	local holder=Instance.new("Frame");holder.Name="NameKeyHolder";holder.BackgroundTransparency=1;holder.AnchorPoint=Vector2.new(.5,.5)
	holder.Position=UDim2.fromScale(.5,.52);holder.Size=UDim2.fromScale(.86,.26);holder.Parent=root
	local scale=Instance.new("UIScale");scale.Parent=holder
	local lip=Instance.new("Frame");lip.Name="Lip";lip.BackgroundColor3=Kit.Color.ink;lip.Position=UDim2.fromScale(0,.08);lip.Size=UDim2.fromScale(1,1);lip.Parent=holder
	Kit.corner(lip,999)
	local key=Instance.new("Frame");key.Name="NameKey";key.BackgroundColor3=Kit.Color.cream;key.Size=UDim2.fromScale(1,1);key.ZIndex=2;key.Parent=holder
	Kit.corner(key,999)
	local stroke=Instance.new("UIStroke");stroke.Color=Kit.Color.ink;stroke.Thickness=3;stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;stroke.Parent=key
	local mark=Instance.new("Frame");mark.Name="EggMark";mark.BackgroundColor3=Reveal.Pink;mark.AnchorPoint=Vector2.new(0,.5)
	mark.Position=UDim2.new(.06,0,.5,0);mark.Size=UDim2.fromScale(.11,.62);mark.ZIndex=3;mark.Parent=key
	Kit.corner(mark,999);local ms=Instance.new("UIStroke");ms.Color=Kit.Color.ink;ms.Thickness=2;ms.Parent=mark
	local text=Instance.new("TextLabel");text.Name="Piece";text.BackgroundTransparency=1;text.Position=UDim2.fromScale(.2,.08);text.Size=UDim2.fromScale(.74,.84)
	text.FontFace=Kit.DisplayFace or Kit.Type.Strong[3];text.TextScaled=true;text.TextColor3=Kit.Color.ink;text.AutoLocalize=false;text.ZIndex=3
	text.Text=Names.text(receipt.piece)or "?";text.Parent=key
	local scene={ready=true,root=root}
	function scene:borrow(seat)root.Parent=seat;return root end
	function scene:release(token)if token==root then root.Parent=nil end end
	function scene:setBare()end
	function scene:setVeil()end
	function scene:layout()end
	function scene:setSpin()return false end
	-- Where the egg is on screen (HatchItemStage's build-up draws on it): the ovoid's centre and height in screen px.
	function scene:eggScreenRect()
		if not egg.Visible or egg.AbsoluteSize.X<1 then return nil end
		local side=math.min(egg.AbsoluteSize.X,egg.AbsoluteSize.Y)
		local top=egg.AbsolutePosition+(egg.AbsoluteSize-Vector2.new(side,side))*.5
		return {center=top+Vector2.new(side*.5,side*(box.ovalTop+box.ovalBottom)*.5),height=side*(box.ovalBottom-box.ovalTop),width=side*.67}
	end
	function scene:render(sample)
		local shell=sample.shellAlpha or 0
		egg.Visible=shell>.01
		egg.GroupTransparency=1-shell
		-- the rock turns counter-clockwise for a positive angle, as the 3D eggs do (HatchDramaFx turns the cracks with it)
		egg.Rotation=-math.deg(sample.rock or 0)
		local k=box.size*(sample.eggScale or 1)*(.4+.6*(sample.shellScale or 1))
		egg.Size=UDim2.fromScale(k,k)
		egg.Position=UDim2.fromScale(.5,box.y-.05*(sample.eggLift or 0))
		local hero=sample.heroAlpha or 0
		holder.Visible=hero>.01
		key.BackgroundTransparency=1-hero;lip.BackgroundTransparency=1-hero;mark.BackgroundTransparency=1-hero
		text.TextTransparency=1-hero;stroke.Transparency=1-hero;ms.Transparency=1-hero
		scale.Scale=math.max(.01,sample.heroScale or 1)
	end
	function scene:destroy()self.destroyed=true;root:Destroy()end
	return scene
end
Reveal.scene=nameScene

-- Pure: the card's words. Beta (62) row 8 (Spencer: "we should not be guaranteed to get a new piece every time"): a roll
-- of a piece already owned (receipt.dup from the server lane; guarded when it is missing) says so and gets no NEW!
-- sticker (RevealCardWords.names). Beta (63) row 8 (Spencer: "repeats with no refunds" / "and rarities for names too"):
-- the line is just "Already yours!", the tag names the rarity and the chip its chance.
Reveal.copy=CardWords.names

function Reveal.new(playerGui,audio)
	local gui=Instance.new("ScreenGui");gui.Name="EggDropNameReveal";gui.ResetOnSpawn=false;gui.DisplayOrder=16
	gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.ScreenInsets=Enum.ScreenInsets.None;gui.IgnoreGuiInset=true;gui.Enabled=false;gui.Parent=playerGui
	local host=Instance.new("Frame");host.Name="StageHost";host.BackgroundTransparency=1;host.Size=UDim2.fromScale(1,1);host.Parent=gui
	local done=Instance.new("TextButton");done.Name="Done";done.Size=UDim2.fromOffset(0,0);done.BackgroundTransparency=1;done.TextTransparency=1;done.Parent=gui
	local use=Instance.new("TextButton");use.Name="UseIt";use.Size=UDim2.fromOffset(0,0);use.BackgroundTransparency=1;use.TextTransparency=1;use.Parent=gui
	done.Text=UICopy.get("names.reveal.done");use.Text=UICopy.get("names.reveal.use")
	local self=setmetatable({gui=gui,host=host,doneSource=done,useSource=use,audio=audio,open=false},Reveal)
	-- Beta (17) U2: the reveal's buttons need a free PC cursor (ModalCursor's registry).
	self.unregisterCursor=require(script.Parent.ModalCursor).register(self,function()return self.open==true end)
	return self
end
function Reveal:isOpen()return self.open end
-- receipt: the server's Names Egg receipt {piece, cost, mode}. info: {odds(), pity(), again(), names()} (names: the
-- snapshot's `names`; beta 61 row 15: the tray's "+N more" cell opens the sheet of every piece, NamePiecesSheet).
-- callbacks: use(receipt), done(receipt).
function Reveal:show(receipt,info,callbacks)
	local handover=self.againPressed==true;self.againPressed=nil
	self:close("replaced",handover)
	info=info or {}
	self.receipt,self.callbacks=receipt,callbacks or {}
	local words=Reveal.copy(receipt)
	-- Beta (63) row 8 ("and rarities for names too"): the piece plays its rarity's stage (look, build-up and sting; epic
	-- as Rare, like the Outfit Egg's epic picks). The cue reads the rarity off the receipt, so an older receipt without
	-- one gets the catalogue's here.
	if words.rarity and type(receipt)=="table"and receipt.rarity~=words.rarity then
		receipt=table.clone(receipt);receipt.rarity=words.rarity
	end
	local tier=words.tier or "Neutral"
	self.tier=tier
	self.open=true;self.gui.Enabled=true
	local reduced=Kit.reduced()
	self.scene=nameScene(receipt)
	self.age=0;self.reducedStart=reduced
	Rarity.beginHatch(os.clock()) -- beta 61 row 6: a streak's build-up plays at 0.8x
	self.timing=Rarity.timing(tier,Reveal.Kind,reduced)
	self.cue=Rarity.new(Reveal.Kind,receipt,self.timing.ready,reduced,Asmr.layer(Reveal.Kind,receipt,reduced))
	self.owner={}
	-- Beta (62) row 8 (Spencer: "make the name piece hatch screen consistent with the other ones, the formatting is a bit
	-- different"): the item reveals' card (cardLayout): the tag pill, the piece, its line, the chips (its chance, the
	-- egg, "+N more" for the sheet of every piece), the close and NEW! inside it, Hatch another, Done and Use it under it.
	local stage=Stage.show(self.host,{scene=self.scene,kind=Reveal.Kind,tier=tier,result=receipt,cover=false,fullScreen=true,zIndex=20,lid=not handover,
		cardLayout=true,
		reduced=function()return self.reducedStart end,owns=function()return self.open end,
		name=function()return words.name end,effect=function()return words.effect end,
		description=function()return info.pill or ""end,
		-- beta (63) row 8: the chip is the rarity and its chance ("Rare · 1.2%"), as the other eggs' reveals
		detail=if words.detail~=""then function()return words.detail end else nil,
		sticker=function()return words.sticker end,
		fresh=function()return words.fresh end,
		egg=function()return UICopy.get("names.egg.title")end,
		more=if info.names then function()
			if self.open then PiecesSheet.open(self.gui,{names=info.names,zIndex=200})end
		end else nil,
		stoneColors=function()return {Reveal.Pink,Kit.Color.lemon,Kit.Color.cream}end,
		odds=info.odds,wonId=receipt.piece,pity=info.pity,again=info.again and function()
			local state=info.again()
			if not state then return nil end
			local act=state.act
			return {text=state.text,enabled=state.enabled,reason=state.reason,pending=state.pending or self.againPressed==true,act=function()
				self.againPressed=true
				local ok=act()==true
				if not ok then self.againPressed=nil end
				return ok
			end}
		end or nil,
		actions=function()return {{source=self.doneSource,primary=false,act=function()self:choose("done")end},
			{source=self.useSource,primary=true,act=function()self:choose("use")end}}end,
		onSkip=function()self:skip()end,onClose=function()self:choose("done")end})
	self.stage=stage
	stage.root:SetAttribute("NamePiece",receipt.piece)
	stage.root:SetAttribute("NamePieceDup",words.dup==true)
	-- (beta (62) row 8: the "+N more" chip on the card opens the sheet: options.more above; the tray is not shown)
	self.clock=RunService.RenderStepped:Connect(function(dt)self:step(dt)end)
	self:step(0)
	ContextActionService:BindActionAtPriority("EggDropNameReveal",function(_,state,input)
		if not self.open or GuiService.MenuIsOpen then return Enum.ContextActionResult.Pass end
		if PiecesSheet.isOpen()then return Enum.ContextActionResult.Sink end -- the sheet's own keys close it first
		if state==Enum.UserInputState.Begin then
			local k=input.KeyCode
			local settled=self.stage and self.stage:inputOpen()
			if k==Enum.KeyCode.ButtonA or k==Enum.KeyCode.Return or k==Enum.KeyCode.KeypadEnter or k==Enum.KeyCode.Space then
				if settled then self:choose("use")else self:skip()end
			elseif k==Enum.KeyCode.ButtonB or k==Enum.KeyCode.Escape or k==Enum.KeyCode.Backspace then
				if settled then self:choose("done")else self:skip()end
			elseif k==Enum.KeyCode.ButtonX or k==Enum.KeyCode.X or k==Enum.KeyCode.H then
				if settled and self.stage then self.stage:hatchAnother()end
			end
		end
		return Enum.ContextActionResult.Sink
	end,false,Enum.ContextActionPriority.High.Value+835,Enum.KeyCode.ButtonA,Enum.KeyCode.ButtonB,Enum.KeyCode.ButtonX,Enum.KeyCode.Return,Enum.KeyCode.KeypadEnter,
		Enum.KeyCode.Space,Enum.KeyCode.Escape,Enum.KeyCode.Backspace,Enum.KeyCode.X,Enum.KeyCode.H)
	return true
end
function Reveal:step(dt)
	local stage=self.stage;if not stage or stage.destroyed or not self.open then return end
	if not stage:holdsClock()then self.age+=math.clamp(dt,0,.1)end
	local T=self.timing
	if self.age>T.duration then self.age=T.duration end
	local sample=Pose.sample(self.age,Reveal.Kind,self.reducedStart,self.tier,self.timing and self.timing.streak)
	self.scene:render(sample)
	stage:updateExternal(self.age,sample)
	if self.cue and self.audio then
		for _,event in ipairs(self.cue:due(self.age,true,true))do
			pcall(function()self.audio:play(event.cue,event.speed,event.gain,self.owner)end)
			Asmr.fire(event)
		end
	end
end
function Reveal:skip()
	if not self.stage or self.stage:inputOpen()or not self.stage.skippable then return false end
	if self.cue then self.cue:cancel()end
	if self.audio and self.audio.stopOwner then pcall(function()self.audio:stopOwner(self.owner)end)end
	self.age=self.timing.duration
	return true
end
function Reveal:choose(choice)
	if not self.open then return end
	local receipt,callbacks=self.receipt,self.callbacks
	self.againPressed=nil
	self:close(choice)
	local callback=callbacks and callbacks[choice]
	if callback then callback(receipt)end
end
function Reveal:close(reason,handover)
	if not self.open then return false end
	self.open=false
	ContextActionService:UnbindAction("EggDropNameReveal")
	if self.detachMore then self.detachMore();self.detachMore=nil end
	PiecesSheet.close()
	if self.clock then self.clock:Disconnect();self.clock=nil end
	if self.cue then self.cue:cancel()end
	if self.audio and self.audio.stopOwner and self.owner then pcall(function()self.audio:stopOwner(self.owner)end)end
	local stage,scene=self.stage,self.scene
	self.stage,self.scene=nil,nil
	if stage then
		local function gone()if scene then scene:destroy()end end
		if not stage:dismiss(gone,{handover=handover,pending=function()return self.againPressed==true end})then stage:destroy();gone()end
	end
	self.gui.Enabled=false
	local _=reason
	return true
end
function Reveal:destroy()self:close("destroy");if self.unregisterCursor then self.unregisterCursor()end;self.gui:Destroy()end
return Reveal
