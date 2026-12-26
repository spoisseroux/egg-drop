local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Art = require(script.Parent.DeckArt)

local SaveNotice=require(script.Parent.SaveNotice)
local RigBounds=require(script.Parent.PetRigBounds)
-- Slice F (overnight 2026-11-14): the focus card's bond pips (Kit card, BondPips row).
local Kit=require(script.Parent.DeckKit)
local BondPips=require(script.Parent.BondPips)
-- ONBOARDING-V3-BRIEF section 4 (Alive "pet2", beta and Studio): the cuter petting screen, built on the first open with
-- the switch on and read at each open; off, nothing of it exists and this screen is exactly as before.
local Cuddle=require(script.Parent.PetCuddleUI)
local Focus = {}
Focus.__index = Focus
local serial = 0

-- Keep character settings separate from camera state so either can be restored
-- after a replacement camera, a reset, or a mode change. Release is idempotent.
function Focus.lockHumanoid(humanoid)
	if not humanoid then return function() end end
	local saved = {
		WalkSpeed = humanoid.WalkSpeed, JumpPower = humanoid.JumpPower,
		JumpHeight = humanoid.JumpHeight, AutoRotate = humanoid.AutoRotate,
		jumping = humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping),
	}
	humanoid.WalkSpeed, humanoid.JumpPower, humanoid.JumpHeight, humanoid.AutoRotate = 0, 0, 0, false
	humanoid.Jump = false
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	humanoid:Move(Vector3.zero)
	local released = false
	return function()
		if released then return end
		released = true
		-- A destroyed humanoid no longer needs restoration, but reset can leave
		-- the old character parented briefly. Restore that object, never its replacement.
		if not humanoid.Parent then return end
		humanoid.WalkSpeed, humanoid.JumpPower = saved.WalkSpeed, saved.JumpPower
		humanoid.JumpHeight, humanoid.AutoRotate = saved.JumpHeight, saved.AutoRotate
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, saved.jumping)
	end
end

function Focus.projectBounds(camera, model, root, rigFrame, rigSize)
	if not camera or not model or not model.Parent or root.AbsoluteSize.X <= 0 or root.AbsoluteSize.Y <= 0 then return nil end
	local box,size=rigFrame,rigSize
	if not box then box,size=model:GetBoundingBox()end
	local low, high = Vector2.new(math.huge, math.huge), Vector2.new(-math.huge, -math.huge)
	for x = -1, 1, 2 do for y = -1, 1, 2 do for z = -1, 1, 2 do
		-- WorldToScreenPoint and AbsolutePosition both use core-safe GUI coordinates.
		local point = camera:WorldToScreenPoint(box:PointToWorldSpace(size * Vector3.new(x, y, z) * 0.5))
		if point.Z <= 0 then return nil end
		local p = Vector2.new(point.X, point.Y) - root.AbsolutePosition
		low = Vector2.new(math.min(low.X, p.X), math.min(low.Y, p.Y))
		high = Vector2.new(math.max(high.X, p.X), math.max(high.Y, p.Y))
	end end end
	local left = math.clamp(low.X - 10, 0, root.AbsoluteSize.X)
	local top = math.clamp(low.Y - 10, 0, root.AbsoluteSize.Y)
	local right = math.clamp(high.X + 10, 0, root.AbsoluteSize.X)
	local bottom = math.clamp(high.Y + 10, 0, root.AbsoluteSize.Y)
	if right - left < 8 or bottom - top < 8 then return nil end
	local width,height=math.min(root.AbsoluteSize.X,math.max(44,right-left)),math.min(root.AbsoluteSize.Y,math.max(44,bottom-top))
	left=math.clamp((left+right-width)*.5,0,root.AbsoluteSize.X-width)
	top=math.clamp((top+bottom-height)*.5,0,root.AbsoluteSize.Y-height)
	return Vector2.new(left, top),Vector2.new(width,height)
end

local function frame(parent, name, position, size, color, z)
	local node = Instance.new("Frame")
	node.Name, node.Position, node.Size = name, position, size
	node.BorderSizePixel,node.BackgroundColor3,node.ZIndex,node.Parent=0,if type(color)=="string"then Art.paletteColor(color)else color,z or 1,parent
 if type(color)=="string"then Art.bind(node,{BackgroundColor3=color})end
	return node
end

local function button(parent, name, text, anchor, position, tint)
	local node = Instance.new("TextButton")
	node.Name, node.Text, node.Font, node.TextSize = name, text, Enum.Font.GothamBold, 14
	node.AnchorPoint, node.Position, node.Size = anchor, position, UDim2.fromOffset(108, 44)
	node.BackgroundColor3,node.TextColor3,node.BorderSizePixel=if type(tint)=="string"then Art.paletteColor(tint)else tint,Art.Silver,0
	node.ZIndex, node.Parent = 10, parent
	if type(tint)=="string"then Art.bind(node,{BackgroundColor3=tint})end;Art.bind(node,{TextColor3="text"})
 Art.corner(node, 10)
	Art.stroke(node, "line", 0.3, 1)
	return node
end

local function pointer(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

function Focus.new(parentGui, callbacks)
	serial += 1
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.ScreenInsets = "EggDropPetFocus", false, Enum.ScreenInsets.CoreUISafeInsets
	gui.DisplayOrder, gui.ZIndexBehavior, gui.Parent = 9, Enum.ZIndexBehavior.Sibling, parentGui.Parent
	local root = frame(gui, "SafeContent", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), "ink")
	root.BackgroundTransparency = 1
	local panel = frame(root, "FocusControls", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), "ink", 2)
	panel.BackgroundTransparency, panel.Visible = 1, false
	local back = button(panel, "Back", "", Vector2.zero, UDim2.fromOffset(12, 12), "panel")
	back.Size=UDim2.fromOffset(48,48);back:SetAttribute("AccessibleLabel","Back to roaming")
	Art.carryArrow(back,"back")
	local helper = Instance.new("TextLabel")
	helper.Name, helper.Text, helper.Font, helper.TextSize = "PettingHint", "Hold and rub to pet", Enum.Font.GothamMedium, 12
	helper.AnchorPoint, helper.Position, helper.Size = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -14), UDim2.fromOffset(230, 26)
	helper.BackgroundColor3, helper.BackgroundTransparency, helper.TextColor3 = Art.Surface, 0.15, Art.Silver
	helper.BorderSizePixel, helper.ZIndex, helper.Parent = 0, 8, panel
	Art.bind(helper,{BackgroundColor3="panel",TextColor3="text"});Art.corner(helper, 10)
	local hint = helper:Clone()
	hint.Name, hint.AnchorPoint, hint.Position = "RoamPetHint", Vector2.new(1, 0), UDim2.new(1, -12, 0, 64)
	hint.Size, hint.TextSize, hint.Text, hint.Visible, hint.Parent = UDim2.fromOffset(180, 22), 11, "", false, root
	Art.bind(hint,{BackgroundColor3="panel",TextColor3="text"})
 local hit = Instance.new("TextButton")
	hit.Name, hit.Text, hit.BackgroundTransparency, hit.BorderSizePixel = "PettingArea", "", 1, 0
	hit.AutoButtonColor, hit.Selectable, hit.ZIndex, hit.Parent = false, false, 2, panel
	local glove = frame(panel, "PettingGlove", UDim2.fromOffset(0, 0), UDim2.fromOffset(26, 32), "ink", 5)
	glove.BackgroundTransparency, glove.Visible, glove.AnchorPoint = 1, false, Vector2.new(0.45, 0.35)
	local cream = Color3.fromHex("#FFF0CD")
	local palm = frame(glove, "Palm", UDim2.fromOffset(5, 11), UDim2.fromOffset(19, 18), cream, 6)
	Art.corner(palm, 0.5)
	for index = 0, 3 do
		local finger = frame(glove, "Finger" .. index, UDim2.fromOffset(5 + index * 5, 2 + math.abs(index - 1) * 2), UDim2.fromOffset(4, 18), cream, 6)
		Art.corner(finger, 0.5)
	end
	local thumb = frame(glove, "Thumb", UDim2.fromOffset(0, 13), UDim2.fromOffset(7, 13), cream, 6)
	thumb.Rotation = -38
	Art.corner(thumb, 0.5)
	Art.corner(frame(glove, "Cuff", UDim2.fromOffset(7, 27), UDim2.fromOffset(16, 5), Art.Leaf, 7), 0.3)
	local self = setmetatable({ gui = gui, root = root, panel = panel, back = back,
		hit = hit, glove = glove, helper = helper, hint = hint, callbacks = callbacks, connections = {},
		actionPrefix = "EggDropPetFocus" .. serial, active = false, windowActive=true, heldTouches={},retiredTouches=setmetatable({},{__mode="k"}),retiredMouse=false, roamDock=parentGui:FindFirstChild("LoungeControls") }, Focus)
	table.insert(self.connections, back.Activated:Connect(function()if self.active and self:canOwnInput()then callbacks.back()end end))
	self:buildBondCard()
	self:buildStatsButton()
	require(script.Parent.DressUpButton).attach(self) -- Paint, Shine, Dress: the Dress up door (its own module)
	self:buildSnacks()
	table.insert(self.connections,UserInputService.TouchStarted:Connect(function(input)self.heldTouches[input]=true end))
	table.insert(self.connections,UserInputService.TouchEnded:Connect(function(input)self.heldTouches[input]=nil;self:endPointer(input)end))
	table.insert(self.connections,hit.InputBegan:Connect(function(input)self:beginPointer(input)end))
	table.insert(self.connections,UserInputService.InputChanged:Connect(function(input)
  if input.UserInputState==Enum.UserInputState.Cancel then self:endPointer(input)
  elseif self:pointerMatches(input)then self:movePointer(input,false)end
	end))
	table.insert(self.connections,UserInputService.InputEnded:Connect(function(input)self:endPointer(input)end))
	table.insert(self.connections,UserInputService.TextBoxFocused:Connect(function()self:cancelPointer()end))
	table.insert(self.connections,GuiService:GetPropertyChangedSignal("MenuIsOpen"):Connect(function()if GuiService.MenuIsOpen then self:cancelPointer()end end))
	table.insert(self.connections,UserInputService.LastInputTypeChanged:Connect(function(kind)
  local held=self.heldGreet
  if held then
   if kind~=held.device and not(held.device==Enum.UserInputType.Keyboard and kind==Enum.UserInputType.MouseMovement)then self:cancelPointer()end
  elseif kind~=Enum.UserInputType.Touch and kind~=Enum.UserInputType.MouseMovement and kind~=Enum.UserInputType.MouseButton1 then self:cancelPointer()end
	end))
	table.insert(self.connections, UserInputService.WindowFocusReleased:Connect(function()self:loseWindowFocus()end))
 table.insert(self.connections,UserInputService.WindowFocused:Connect(function()self:gainWindowFocus()end))
 -- Beta (44) note 18: alt-tab back by a click may never fire WindowFocused; any input is the player back in the window.
 table.insert(self.connections,UserInputService.InputBegan:Connect(function(input)self:noteInput(input)end))
	table.insert(self.connections,UserInputService.GamepadDisconnected:Connect(function(kind)if self.openingADevice==kind then self.openingADevice=nil end;if self.heldGreet and self.heldGreet.device==kind then self:cancelPointer()end;if self.openingGreetDevice==kind then self.openingGreetDevice=nil end end))
	table.insert(self.connections, parentGui.Destroying:Connect(function() self:destroy() end))
	table.insert(self.connections,root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()self.hintLayoutKey=nil;self.helperLayoutKey=nil;self:layoutRoamHint();self:layoutSaveHelper();self:layoutFocusRow();if self.bondInfo then self:setBond(self.bondInfo)end end))
	Art.watchTextPreference(gui,function()return self.hint.Visible or self.helper.Visible end,function()self.hintLayoutKey=nil;self.helperLayoutKey=nil;self:layoutRoamHint();self:layoutSaveHelper()end)
	self:layoutRoamHint()
	return self
end

-- Slice F: the focus card. The pet's name with five bond pips under it, top right of the
-- focus view (clear of Back at the top left and the hint lane in the middle). It takes
-- no input. Hidden until setBond gives it a pet (no bond data: no card).
function Focus:buildBondCard()
	local card=Kit.frame(self.panel,"BondCard","panel",UDim2.new(1,-12,0,12),UDim2.fromOffset(140,56),12)
	card.AnchorPoint=Vector2.new(1,0);card.BackgroundTransparency=.08;card.Visible=false;card.Active=false;card.ZIndex=8
	Kit.stroke(card)
	-- Beta (42) D13: the card is a light pill, so its words are ink (the shell's text role read light on light).
	Kit.setSurface(card,"light")
	self.bondCard=card
	self.bondName=Kit.text(card,"Name","","ink",{Name="PetName",Position=UDim2.fromOffset(12,6),Size=UDim2.new(1,-24,0,20),TextSize=16,TextTruncate=Enum.TextTruncate.AtEnd,AutoLocalize=false})
	self.bondLevel=Kit.text(card,"Small","","soft",{Name="BondLabel",TextSize=12,TextXAlignment=Enum.TextXAlignment.Right,TextTruncate=Enum.TextTruncate.AtEnd})
	self.bondPips=nil
	self.bondCompact=nil
end
-- v2 S3: a Stats button left of the focus card (the pet is the way into its stats).
-- Click / tap, or Y on a gamepad while focus owns input.
function Focus:buildStatsButton()
	if not self.callbacks.stats then return end
	local b=Kit.button(self.panel,"StatsButton",{text=require(game:GetService("ReplicatedStorage").Shared.UICopy).get("stats.open"),glyph="Y",showGlyph=false,
		size=Vector2.new(112,48),textSize=17,selectable=false})
	b.ZIndex=8;for _,d in ipairs(b:GetDescendants())do if d:IsA("GuiObject")then d.ZIndex+=7 end end
	self.statsButton=b
	table.insert(self.connections,b.Activated:Connect(function()if self.active and self:canOwnInput()then self.callbacks.stats()end end))
end
-- v2 Stat Snacks: the Snacks button opens a tray of the pouch under the pet. Drag a snack onto
-- the pet, or pick one and press Feed; on a gamepad the d-pad picks, A feeds, B closes the tray.
-- callbacks.snackModel() -> SnackTray model; callbacks.snackFeed(snackId, onBusy) -> bool;
-- callbacks.snackCarry(kind, group) (the pet watches, opens its mouth, sniffs).
function Focus:buildSnacks()
	if not self.callbacks.snackModel then return end
	local UICopy=require(game:GetService("ReplicatedStorage").Shared.UICopy)
	local b,bState=Kit.button(self.panel,"SnacksButton",{text=UICopy.get("stats.snacks.open"),glyph="X",showGlyph=false,size=Vector2.new(112,48),textSize=17,selectable=false})
	b.ZIndex=8;for _,d in ipairs(b:GetDescendants())do if d:IsA("GuiObject")then d.ZIndex+=7 end end
	self.snacksButton,self.snacksState=b,bState
	table.insert(self.connections,b.Activated:Connect(function()if self.active and self:canOwnInput()then self:toggleSnacks()end end))
	local card=Kit.card(self.panel,"SnackTrayCard",nil,{pad=12});card.AnchorPoint=Vector2.new(.5,1);card.Position=UDim2.new(.5,0,1,-12)
	card.Size=UDim2.fromOffset(440,150);card.Visible=false;card.Active=true;card.ZIndex=12
	local host=Kit.frame(card,"TrayHost",nil,UDim2.fromOffset(12,10),UDim2.new(1,-24,1,-20))
	self.trayCard=card
	self.tray=require(script.Parent.SnackTray).new(host,{compact=true,carryLayer=self.panel,
		petName=function()return self.bondInfo and self.bondInfo.name or "Bear"end,
		dropTarget=function()return self.petRectPosition,self.petRectSize end,
		onCarry=function(kind,group)if self.callbacks.snackCarry then self.callbacks.snackCarry(kind,group)end end,
		onSelect=function(group)if self.callbacks.snackCarry then self.callbacks.snackCarry("pick",group)end end,
		onFeed=function(group)
			local sent=self.callbacks.snackFeed(group.ids[1],function(busy)if self.tray then self.tray:setBusy(busy)end end)==true
			-- Spencer 2026-11-20: the pouch closes on Feed so the pet can be seen eating.
			-- "fed": hide the tray without the carry "close" (that cancels the eating it just started).
			if sent then task.defer(function()self:closeSnacks("fed")end)end
			return sent
		end,
		-- Round 3 (Spencer): the X at the pouch's top right closes it (as B and the Snacks key do).
		onClose=function()self:closeSnacks("close")end})
end
function Focus:snacksOpen()return self.trayCard~=nil and self.trayCard.Visible end
function Focus:refreshSnacks(select)
	if not self.tray then return end
	local model=self.callbacks.snackModel()
	model.select=select
	self.tray:set(model)
end
-- Opens the tray (with `snackId` picked when given).
function Focus:openSnacks(snackId)
	if not self.trayCard then return false end
	self.trayCard.Visible=true
	self:refreshSnacks(snackId)
	self:layoutTray()
	self:bindTray(self.active)
	self:paintSnacksKey()
	return true
end
-- Spencer 2026-11-20: while the pouch is open the Snacks key is lit (lemon, thick outline) and reads
-- "Close", so it is clear a second press closes it.
function Focus:paintSnacksKey()
	local b,state=self.snacksButton,self.snacksState
	if not b or not state then return end
	local open=self:snacksOpen()
	local UICopy=require(game:GetService("ReplicatedStorage").Shared.UICopy)
	state.selected=open
	Kit.setText(b,UICopy.get(if open then "stats.snacks.close"else "stats.snacks.open"))
	b:SetAttribute("Open",open)
	Kit.paintButton(b)
end
function Focus:closeSnacks(reason)
	if self.tray and reason~="fed"then self.tray:cancelCarry()end
	if not self.trayCard or not self.trayCard.Visible then return end
	self.trayCard.Visible=false
	self:bindTray(false)
	self:paintSnacksKey()
	if self.callbacks.snackCarry and reason~="fed"then self.callbacks.snackCarry("close")end
end
function Focus:toggleSnacks()if self:snacksOpen()then self:closeSnacks()else self:openSnacks()end end
-- Bottom centre, clear of the Stats / Snacks column on the left (FocusRow). Tall enough for the
-- tiles and the Feed key with its lip (Spencer 2026-11-20: Feed hung out of the card).
Focus.TrayHeight=158
-- Retention slice 3 (Studio check 2026-12-05): on the first visit's instant heart a press IS the touch. Before, a still
-- press or a quick tap needed a 9 px stroke and only greeted, so "Touch {pet}!" could fail. Contact holds this long
-- from the press (a tap's release included) so the server's first pulse (PetContact.FirstOpportunity) lands.
Focus.FirstTouchHold=1.5
function Focus:layoutTray()
	if not self.trayCard then return end
	local size=self.root.AbsoluteSize
	local left=(self.leftColumn or 0)+(if self.leftColumn and self.leftColumn>0 then 10 else 12)
	local w=math.min(440,math.max(200,size.X-left-12))
	local cx=math.max(size.X/2,left+w/2)
	self.trayCard.AnchorPoint=Vector2.new(.5,1)
	self.trayCard.Position=UDim2.new(0,math.floor(cx),1,-12)
	self.trayCard.Size=UDim2.fromOffset(w,Focus.TrayHeight)
end
function Focus:bindTray(on)
	local name=self.actionPrefix.."Tray"
	ContextActionService:UnbindAction(name)
	if not on or not self:snacksOpen()then return end
	local K=Enum.KeyCode
	ContextActionService:BindActionAtPriority(name,function(_,state,input)
		if not self.active or not self:canOwnInput()or not self:snacksOpen()then return Enum.ContextActionResult.Pass end
		if state~=Enum.UserInputState.Begin then return Enum.ContextActionResult.Sink end
		local key=input.KeyCode
		if key==K.ButtonB or key==K.Escape then self:closeSnacks()
		elseif key==K.ButtonX then self:closeSnacks()
		else self.tray:input(key)end
		return Enum.ContextActionResult.Sink
	end,false,Enum.ContextActionPriority.High.Value+260,K.ButtonA,K.ButtonB,K.ButtonX,K.DPadLeft,K.DPadRight,K.Escape,K.Return,K.KeypadEnter,K.F,
		K.One,K.Two,K.Three,K.Four,K.Five,K.Six,K.Left,K.Right)
end
function Focus:handleStats(state)
	if not self.active or not self:canOwnInput()or not(self.statsButton and self.statsButton.Visible)then return Enum.ContextActionResult.Pass end
	if state==Enum.UserInputState.Begin then self.callbacks.stats()end
	return Enum.ContextActionResult.Sink
end
-- info: {name, bond = BondPips.info(...)} or nil. animate: a level-up (the new pip pops).
-- Levels matter (S1): info.heart (a Heart level) shows the Heart chip in the pips' place.
function Focus:setBond(info,animate)
	if self.destroyed or not self.bondCard then return end
	self.bondInfo=info
	if not info or not(info.bond or info.heart)then self.bondCard.Visible=false;return end
	if info.heart then self:setHeart(info,animate);return end
	if self.heartChip then self.heartChip.set(nil);self.bondCard:SetAttribute("HeartLevel",nil)end
	self.bondRange=nil;self.statShown=nil
	local compact=true -- five hearts and their progress bar fit the shared48px row.
 if self.bondPips==nil or self.bondCompact~=compact then
  if self.bondPips then self.bondPips.root:Destroy()end
  self.bondPips=BondPips.new(self.bondCard,compact);self.bondCompact=compact
  self.bondPips.root.ZIndex=self.bondCard.ZIndex+1;animate=false
 end
 local pips=self.bondPips;local label=BondPips.label(info.bond)
 local labelW=math.ceil(Kit.measure(label,"Small",12).X)+4
 self.bondWidth=math.clamp(12+pips.width+8+labelW+12,150,190)
 self.bondName.Text=info.name or "";self.bondName.Position=UDim2.fromOffset(12,3)
 self.bondName.Size=UDim2.new(1,-24,0,18);self.bondName.TextSize=14
 pips.root.Position=UDim2.fromOffset(12,23)
 self.bondLevel.Text=label;self.bondLevel.TextSize=12
 self.bondLevel.Position=UDim2.fromOffset(12+pips.width+6,21)
 self.bondLevel.Size=UDim2.fromOffset(self.bondWidth-12-pips.width-6-8,20)
 self.bondCard.Visible=true;pips.set(info.bond,animate==true)
 self.bondCard:SetAttribute("BondLevel",info.bond.shown)
 self:layoutFocusRow()
end
-- The card with the pet's name and its top stat chip (no pips, no "Lv" label). Beta 12 U2: one row 48 tall,
-- `12 | name | 10 | chip | 10`, the card hugging its words (120 to 220, the name truncating first), the chip centred on
-- the row; info.stat = {id, level} (the top stat, Heart when all are equal), info.heart the Heart level.
Focus.TagMin=120
Focus.TagMax=220
Focus.SmallTag=700 -- under this width the chip drops its word
function Focus:setHeart(info,animate)
 if self.bondPips then self.bondPips.set(nil)end
 local Panel=require(script.Parent.StatsPanel)
 self.heartChip=self.heartChip or Panel.statChip(self.bondCard)
 local chip=self.heartChip
 chip.root.ZIndex=self.bondCard.ZIndex+1
 local stat=info.stat or {id="heart",level=info.heart}
 local small=self.root.AbsoluteSize.X>0 and self.root.AbsoluteSize.X<Focus.SmallTag
 local before=self.statShown
 chip.set(stat.id,stat.level,small)
 local width,nameW=require(script.Parent.FocusRow).tagWidth(Kit.measure(info.name or "","Name",16).X+2,chip.width,Focus.TagMin,Focus.TagMax)
 self.bondWidth=width;self.bondRange={Focus.TagMin,Focus.TagMax}
 self.bondName.Text=info.name or "";self.bondName.Position=UDim2.fromOffset(12,0)
 self.bondName.Size=UDim2.fromOffset(math.max(0,nameW),48);self.bondName.TextSize=16
 chip.root.AnchorPoint=Vector2.new(0,.5);chip.root.Position=UDim2.new(0,12+nameW+10,.5,0)
 self.bondLevel.Text=""
 self.statShown=stat.id..":"..tostring(stat.level)
 if animate==true or(before and before~=self.statShown and before:match("^[^:]+")==stat.id)then Kit.boing(chip.disc)end
 self.bondCard.Visible=true
 self.bondCard:SetAttribute("BondLevel",nil);self.bondCard:SetAttribute("HeartLevel",info.heart)
 self.bondCard:SetAttribute("TopStat",stat.id);self.bondCard:SetAttribute("TopStatLevel",stat.level)
 self:layoutFocusRow()
end
-- GardenCare supplies its existing button; this is its only geometry owner.
function Focus:bindPickup(pickup)
 self.pickupButton=pickup
 self.carePickupWidth=if pickup then 48 else nil
 self:layoutFocusRow()
end
-- A simpler start (UnlockClient; Onboard `unlocks`): no Stats and Snacks buttons while Stats is hidden. Anything missing or broken is open.
local function unlocked(id)
 local ok,open=pcall(function()return require(script.Parent.UnlockClient).open(id)end)
 return not ok or open~=false
end
-- Dress up opens before Stats does: `dressSlot` is the bottom of the empty column, where it sits meanwhile (DressUpButton).
function Focus:layoutFocusRow()
 if not self.bondCard then return end
 local stats=unlocked("stats")
 local function layout(shown)
  return require(script.Parent.FocusRow).layout(self.root.AbsoluteSize.X,self.bondWidth,self.pickupButton~=nil and self.pickupButton.Visible,self.statsButton~=nil and shown,self.snacksButton~=nil and shown,self.root.AbsoluteSize.Y,self.bondRange)
 end
 local row=layout(stats)
 self.dressSlot=nil
 if not stats then local full=layout(true);self.dressSlot=full.snacks or full.stats end
 self.leftColumn=row.leftColumn
 if self.dressSlot and self.dressLayout and unlocked("looks")then
  self.leftColumn=math.max(row.leftColumn or 0,self.dressSlot.x+math.max(self.dressSlot.w,require(script.Parent.DressUpButton).Size.X))
 end
 if self.statsButton then self.statsButton.Visible=row.stats~=nil end
 if self.snacksButton then self.snacksButton.Visible=row.snacks~=nil end
 self:layoutTray()
 for _,entry in ipairs({{self.back,row.back},{self.bondCard,row.bond},{self.pickupButton,row.pickup},{self.statsButton,row.stats},{self.snacksButton,row.snacks}})do
  local object,g=entry[1],entry[2]
  if object and g then object.AnchorPoint=Vector2.zero;object.Position=UDim2.fromOffset(g.x,g.y);object.Size=UDim2.fromOffset(g.w,g.h)end
 end
 self.controlHeight=row.height
 if self.bondPips and self.bondLevel then
  self.bondLevel.Size=UDim2.fromOffset(math.max(12,row.bond.w-12-self.bondPips.width-6-8),20)
 end
 if self.dressLayout then self.dressLayout()end
end

-- Beta (64) row 1: what the controls take from each side of the root (FocusRow.freeReserve), the root's GUI position
-- and size, for the petting camera's free rect. cuddleOn: pet2 will draw its screen (read before the visit begins).
function Focus:framingReserve(cuddleOn)
 local size=self.root.AbsoluteSize
 local sizes=if cuddleOn then require(game:GetService("ReplicatedStorage").Shared.PetCuddle).layout(size.X,size.Y)else nil
 local reserve=require(script.Parent.FocusRow).freeReserve({cuddle=cuddleOn==true,sizes=sizes,leftColumn=self.leftColumn,
  column=self.statsButton~=nil or self.snacksButton~=nil,rowHeight=self.controlHeight})
 return reserve,self.root.AbsolutePosition,size
end
function Focus:now()return if self.clock then self.clock()else os.clock()end
function Focus:retireFocusHint()
	self.focusLessonRetired=true
	self.helper.Visible=self.saveNotice~=nil and self.active
end
function Focus:retireRoamHint()self.roamHintRetired=true;if not self.saveNotice then self.hint.Visible=false end end
function Focus:cancelPointer(released)
 if self.pointer and not released then
  if self.pointer.UserInputType==Enum.UserInputType.Touch then
   self.retiredTouches=self.retiredTouches or setmetatable({},{__mode="k"});self.retiredTouches[self.pointer]=true
  elseif self.pointer.UserInputType==Enum.UserInputType.MouseButton1 then self.retiredMouse=true end
 end
	if self.contactAttempted then
		self.contactAttempted=false
		if self.callbacks.petContact then self.callbacks.petContact(false)end
	end
 self.heldGreet=nil;self.lingerContact=false;self.firstTouch=nil
	self.pointer,self.previousPoint,self.strokeDistance,self.contactDeadline=nil,nil,0,nil
	self.wasRub,self.rubAccepted=false,false
	self.glove.Visible=false
end
function Focus:loseWindowFocus()
 local held=self.heldGreet
 local blockedE=self.openingGreetE or(held and held.key==Enum.KeyCode.E)
 local blockedDevice=self.openingGreetDevice or(held and held.key==Enum.KeyCode.ButtonX and held.device)
 self.windowActive=false;self:cancelPointer();self.openingMouse=false;self.openingADevice=nil
 self.openingGreetE=blockedE;self.openingGreetDevice=blockedDevice;self.openingTouches={}
 if self.heldTouches then table.clear(self.heldTouches)end
end
function Focus:gainWindowFocus()self.windowActive=true end
-- Beta (44) note 18: any input (a key, a click, a touch, a pad button) while away counts as focus back.
function Focus:noteInput(input)
 if self.windowActive==false and input~=nil and input.UserInputType~=Enum.UserInputType.MouseMovement then self:gainWindowFocus()end
end

function Focus:checkContactDeadline()
 if self.windowActive==false then self:cancelPointer();return true end
 local held=self.heldGreet
 if held and not held.active and self:now()-held.started>=.35 then
  if not self.active or not self:canOwnInput()or not self.callbacks.canReact()then self:cancelPointer();return true end
  held.active=true;self.contactAttempted=true
  if self.callbacks.petContact then self.callbacks.petContact(true,"held")end
 end
	if self.contactDeadline and self:now()>=self.contactDeadline then
		-- A brief rest ends the reward lease, not ownership of this finger. Only
		-- fresh deliberate motion can restart it; idle updates never do.
		self.contactDeadline=nil;self.strokeDistance=0;self.rubAccepted=false;self.lingerContact=false;self.firstTouch=nil
		if self.contactAttempted then self.contactAttempted=false;if self.callbacks.petContact then self.callbacks.petContact(false)end end
		self.glove.Visible=false
		return true
	end
	return false
end
function Focus:pointerMatches(input)
	return self.pointer and(input==self.pointer or(self.pointer.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement))
end
function Focus:inside(point)
	local at,size=self.hit.Position,self.hit.Size
	if point.X<at.X.Offset or point.Y<at.Y.Offset or point.X>at.X.Offset+size.X.Offset or point.Y>at.Y.Offset+size.Y.Offset then return false end
	if self.cuddleOn and self.cuddle and self.cuddle:blocks(point)then return false end
	for _,node in ipairs({self.back,self.helper,self.bondCard,self.pickupButton,self.statsButton,self.snacksButton,self.trayCard})do
		if node and node.Visible then
			local p,s=node.AbsolutePosition-self.root.AbsolutePosition,node.AbsoluteSize
			if point.X>=p.X and point.X<=p.X+s.X and point.Y>=p.Y and point.Y<=p.Y+s.Y then return false end
		end
	end
	return true
end
function Focus:beginPointer(input)
 self:noteInput(input)
 if not pointer(input)or self.windowActive==false or self.pointer or not self.active or not self:canOwnInput()or not self.callbacks.canReact()then return false end
 if(input.UserInputType==Enum.UserInputType.Touch and self.retiredTouches and self.retiredTouches[input])
  or(input.UserInputType==Enum.UserInputType.MouseButton1 and self.retiredMouse)then return false end
 if(self.openingMouse and input.UserInputType==Enum.UserInputType.MouseButton1)or(self.openingTouches and self.openingTouches[input])then return false end
	local point=Vector2.new(input.Position.X,input.Position.Y)-self.root.AbsolutePosition
	if not self:inside(point)then return false end
 if self.heldGreet then self:cancelPointer()end
	self.pointer,self.previousPoint,self.strokeDistance=input,point,0
	self.pointerStartedAt,self.wasRub,self.rubAccepted=self:now(),false,false
	self.lingerContact=false
	self:movePointer(input,true)
	if self:instantFirst()then self:touchFirst()end
	return true
end
-- Slice 3: is the petting screen on the first visit's instant heart, before its burst (PetCuddle state.instant)?
function Focus:instantFirst()
 local cuddle=self.cuddleOn and self.cuddle
 return cuddle~=nil and cuddle~=false and type(cuddle.state)=="table"and cuddle.state.instant==true
end
-- Slice 3: the press is the touch: contact now, held Focus.FirstTouchHold s (not a greet on release).
function Focus:touchFirst()
 if not self.pointer then return end
 -- code review: a press during the first touch's hold (tap, tap) takes the lease over: no greet, no early end
 if self.contactAttempted then self.wasRub=true;self.firstTouch=true;return end
 self.wasRub=true
 if not self.rubAccepted then
  self.rubAccepted=self.callbacks.pet()==true
  if self.rubAccepted then self:retireFocusHint()end
 end
 if not self.rubAccepted then return end
 self.firstTouch=true;self.contactAttempted=true;self.contactDeadline=self:now()+Focus.FirstTouchHold
 if self.callbacks.petContact then self.callbacks.petContact(true,"pointer")end
end
function Focus:movePointer(input,began)
 if input.UserInputState==Enum.UserInputState.Cancel then self:endPointer(input);return end
	if not self.pointer then return end
	if not self.active or not self:canOwnInput()or not self.callbacks.canReact()then self:cancelPointer();return end
	self:checkContactDeadline()
	if not self.pointer then return end
	local point=Vector2.new(input.Position.X,input.Position.Y)-self.root.AbsolutePosition
	if not self:inside(point)then self:cancelPointer();return end
	local traveled=if self.previousPoint then(point-self.previousPoint).Magnitude else 0
	self.glove.Position,self.glove.Visible=UDim2.fromOffset(point.X,point.Y),not self.cuddleOn
	self.glove.Rotation=if self.previousPoint then math.clamp((point.X-self.previousPoint.X)*.7,-16,16)else 0
	self.previousPoint=point
	if not began then self.strokeDistance+=traveled end
	if not began and self.strokeDistance>=9 then
		self.wasRub=true
		if not self.rubAccepted then
			self.rubAccepted=self.callbacks.pet()==true
			if self.rubAccepted then self:retireFocusHint()end
		end
		if self.rubAccepted and not self.contactAttempted then
			self.contactAttempted=true;self.contactDeadline=self:now()+.8
			if self.callbacks.petContact then self.callbacks.petContact(true,"pointer")end
		end
	end
	if self.contactAttempted and traveled>.5 then self.contactDeadline=math.max(self.contactDeadline or 0,self:now()+.8)end
end
function Focus:endPointer(input)
	if input.UserInputType==Enum.UserInputType.MouseButton1 then self.openingMouse=false;self.retiredMouse=false end
 if input.UserInputType==Enum.UserInputType.Touch and self.retiredTouches then self.retiredTouches[input]=nil end
	if self.openingTouches then self.openingTouches[input]=nil end
	local matches=input==self.pointer or(self.pointer and self.pointer.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseButton1)
	if not matches then return end
	-- slice 3: the first touch's release keeps its contact to the deadline (checkContactDeadline ends it)
	if self.firstTouch and self.contactAttempted and self.contactDeadline and self:now()<self.contactDeadline then
		self.firstTouch=nil;self.lingerContact=true
		self.pointer,self.previousPoint,self.strokeDistance=nil,nil,0
		self.wasRub,self.rubAccepted=false,false
		return
	end
	local point=Vector2.new(input.Position.X,input.Position.Y)-self.root.AbsolutePosition
	local distance=(self.strokeDistance or 0)+(if self.previousPoint then(point-self.previousPoint).Magnitude else 0)
	if input.UserInputState~=Enum.UserInputState.Cancel and not self.wasRub and distance<9 and self:now()-(self.pointerStartedAt or 0)<=.45 and self.active and self:canOwnInput()and self.callbacks.canReact()and self:inside(point)then
		if self.callbacks.greet()==true then self:retireFocusHint()end
	end
	self:cancelPointer(true)
end

-- Beta (42) D17 (smooth petting): the petting box from the pet's resting body, not its posed one. The body bounds are
-- cached in the pet's own root frame (origin, yaw) the first frame focus sees them, per visit, pet, rig and scale, so
-- the lean and look the box drives can no longer move the box (the feedback loop that jittered). `memo` is the
-- visit's table; frame/size are RigBounds.getBody's (nil passes through).
function Focus.restBounds(memo,pet,frame,size)
	if not memo or not frame or not size then return frame,size end
	local origin=pet and pet.origin
	local root=if typeof(origin)=="Vector3"then CFrame.new(origin)*CFrame.Angles(0,tonumber(pet.yaw)or 0,0)else nil
	local key=tostring(pet and pet.rigRevision)..":"..tostring(pet and pet.scale)
	-- Until the pet first settles (its walk faded, the opening hello hop over) the box keeps following it; then it holds
	-- for the visit (a later hello or a rub's lean never moves it).
	if memo.pet~=pet or memo.key~=key then memo.settled=false end
	local settling=pet~=nil and((tonumber(pet.gaitWeight)or 0)>.05 or(tonumber(pet.greeting)or 2)<1.2)
	if not memo.settled or not memo.size then
		memo.pet,memo.key,memo.size,memo.world=pet,key,size,frame
		memo.localFrame=if root then root:ToObjectSpace(frame)else nil
		memo.settled=not settling
	end
	if memo.localFrame and root then return root*memo.localFrame,memo.size end
	return memo.world,memo.size
end

function Focus:setActive(active)
	active = active == true
	if self.destroyed or self.active == active then return end
	-- D17: each visit measures its own resting box.
	self.restBody={}
	self.active, self.panel.Visible = active, active and self:canOwnInput()
	-- A transparent fullscreen frame still participates in GUI hit testing.
	-- Only raise this surface above game navigation while focus owns input.
	self.gui.DisplayOrder = if self.panel.Visible then 40 else 9
	self:cancelPointer()
	local prefix = self.actionPrefix
	if active then
		self.cuddleOn=Cuddle.on()
		if self.cuddleOn then
			self.cuddle=self.cuddle or Cuddle.new(self,self.callbacks.cuddle)
			self.cuddle:begin();self.lastStepAt=nil
		end
  self.openingGreetE=UserInputService:IsKeyDown(Enum.KeyCode.E)
  local greetKind=UserInputService:GetLastInputType()
  self.openingGreetDevice=if string.match(greetKind.Name,"^Gamepad")and UserInputService:IsGamepadButtonDown(greetKind,Enum.KeyCode.ButtonX)then greetKind else nil
		self.openingMouse=UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
		self.openingTouches={};for input in pairs(self.heldTouches)do self.openingTouches[input]=true end
		local kind=UserInputService:GetLastInputType()
		self.openingADevice=if string.match(kind.Name,"^Gamepad")and UserInputService:IsGamepadButtonDown(kind,Enum.KeyCode.ButtonA)then kind else nil
		local priority = Enum.ContextActionPriority.High.Value + 200
		ContextActionService:BindActionAtPriority(prefix .. "Back", function(_, state)
			return self:handleBack(state)
		end, false, priority + 1, Enum.KeyCode.ButtonB)
		-- pet2: Esc leaves too (the brief's exit: Back, B, Esc or any walk input).
		if self.cuddleOn then
			ContextActionService:BindActionAtPriority(prefix .. "Escape", function(_, state)return self:handleBack(state)end, false, priority + 1, Enum.KeyCode.Escape)
		end
		ContextActionService:BindActionAtPriority(prefix .. "Greet", function(_, state,input)
			return self:handleGreet(state,input)
		end, false, priority, Enum.KeyCode.E, Enum.KeyCode.ButtonX)
		if self.statsButton then
			ContextActionService:BindActionAtPriority(prefix .. "Stats", function(_, state)return self:handleStats(state)end, false, priority, Enum.KeyCode.ButtonY)
		end
		self:bindTray(true)
		if self.snacksButton then
			ContextActionService:BindActionAtPriority(prefix .. "Snacks", function(_, state)
				if not self.active or not self:canOwnInput()or not self.snacksButton.Visible then return Enum.ContextActionResult.Pass end
				if state==Enum.UserInputState.Begin then self:toggleSnacks()end
				return Enum.ContextActionResult.Sink
			end, false, priority, Enum.KeyCode.DPadDown)
		end
		ContextActionService:BindActionAtPriority(prefix .. "Move", function(_,state,input)return self:handleMove(state,input)end,
			false, priority, Enum.PlayerActions.CharacterForward, Enum.PlayerActions.CharacterBackward,
			Enum.PlayerActions.CharacterLeft, Enum.PlayerActions.CharacterRight, Enum.PlayerActions.CharacterJump,
			Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D, Enum.KeyCode.Up, Enum.KeyCode.Down,
			Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.Space, Enum.KeyCode.Thumbstick1, Enum.KeyCode.ButtonA)
		if string.match(UserInputService:GetLastInputType().Name, "^Gamepad") then GuiService.SelectedObject = self.back end
	else
		if self.focusLessonStarted then self:retireFocusHint()end
		self.openingADevice=nil;self.openingTouches=nil;self.openingMouse=false;self.openingGreetE=false;self.openingGreetDevice=nil
		for _, suffix in ipairs({ "Back", "Greet", "Move", "Stats", "Snacks", "Escape" }) do ContextActionService:UnbindAction(prefix .. suffix) end
		self:closeSnacks()
		if self.cuddleOn then
			self.cuddleOn=false
			if self.cuddle then self.cuddle:finish()end
			-- The bond card comes back exactly as the pill found it.
			if self.bondInfo then self:setBond(self.bondInfo)end
		end
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(self.panel) then GuiService.SelectedObject = nil end
	end
end

function Focus:layoutActions()self.controlHeight=44 end

function Focus:layoutRoamHint()
	if self.destroyed then return end
	local size=self.root.AbsoluteSize
	local dock=self.roamDock
	local dockBottom=if dock and dock.Parent then dock.AbsolutePosition.Y+dock.AbsoluteSize.Y-self.root.AbsolutePosition.Y+8 else 64
	-- QA v2 R2.6: the dock moved to the lower right (clear of Roblox's player list).
	-- QA v775: the lane above the dock belongs to the park's Throw button and "Pets playing"
	-- counter, so the line (a save notice or feedback; the always-on "say hi" hint is gone,
	-- it lives in the Your garden guide) sits on the dock's own row, to its left.
	local dockTop=if dock and dock.Parent then dock.AbsolutePosition.Y-self.root.AbsolutePosition.Y else nil
	local dockLow=dockTop~=nil and dockTop>size.Y/2
	local dockLeft=if dockLow then dock.AbsolutePosition.X-self.root.AbsolutePosition.X else size.X
	local key=self.hint.Text..tostring(size)..tostring(dockBottom)..tostring(dockLow)..tostring(dockLeft)..GuiService.PreferredTextSize.Name
	if self.hintLayoutKey==key then return end;self.hintLayoutKey=key
	Art.type(self.hint,if self.saveNotice then "Body"else "Supporting",size.Y<280)
	local padH,padW=Focus.padHint(self.hint)
	self.hint.AnchorPoint=Vector2.zero
	if dockLow then
		local room=math.max(1,dockLeft-8-12)
		local width=math.min(room,math.max(math.min(180,room),math.min(if self.saveNotice then room else 360,Art.textWidth(self.hint)+padW)))
		local height=Art.textHeight(self.hint,width,24)+padH
		local dockHeight=dock.AbsoluteSize.Y
		-- Centred on the dock's row; a tall (wrapped) line grows up from the dock's bottom edge.
		local y=if height<=dockHeight then dockTop+(dockHeight-height)/2 else dockTop+dockHeight-height
		self.hint.Position,self.hint.Size=UDim2.fromOffset(math.max(8,dockLeft-8-width),math.max(8,math.floor(y))),UDim2.fromOffset(width,height)
		return
	end
	local width=math.min(math.max(1,size.X-24),math.max(180,math.min(if self.saveNotice then math.max(1,size.X-24)else 360,Art.textWidth(self.hint)+padW)))
	local height=Art.textHeight(self.hint,width,24)+padH
	local y=math.max(8,math.min(dockBottom,math.max(8,size.Y-height-8)))
	self.hint.Position,self.hint.Size=UDim2.fromOffset(math.max(8,size.X-width-12),y),UDim2.fromOffset(width,height)
end

-- Beta (12) QA U1 (Fable, DASH-DECK-UI-LOOK.md U1): the hint cards' words sat high. PettingHint and RoamPetHint
-- get a UIPadding of 6 top, 4 bottom, 12 each side; the card is the words' height + 10 and width + 24 (was + 8 and
-- + 16: 4 / 4 and 8 / 8). Art.type zeroes a UIPadding's top and bottom, so this runs after it, every layout.
Focus.HintPad=table.freeze({top=6,bottom=4,side=12})
function Focus.padHint(label)
	local pad=Focus.HintPad
	local inset=label:FindFirstChildOfClass("UIPadding")
	if not inset then inset=Instance.new("UIPadding");inset.Name="HintPad";inset.Parent=label end
	inset.PaddingTop,inset.PaddingBottom=UDim.new(0,pad.top),UDim.new(0,pad.bottom)
	inset.PaddingLeft,inset.PaddingRight=UDim.new(0,pad.side),UDim.new(0,pad.side)
	return pad.top+pad.bottom,pad.side*2
end
function Focus:layoutSaveHelper()
	local size=self.root.AbsoluteSize
	local value=if self.saveNotice then self.saveNotice.detail else self.helper.Text
	local key=value..tostring(size)..GuiService.PreferredTextSize.Name..tostring(self.saveNotice~=nil)..tostring(self.carePickupWidth)
	if self.helperLayoutKey==key then return end;self.helperLayoutKey=key
	local topHint=not self.saveNotice and size.X>size.Y and size.Y<420
	local available=size.X-24
	if topHint then
		-- CoreUISafeInsets already excludes system controls. Preserve the Back lane
		-- symmetrically so the one existing lesson sits in sky, clear of the pet's feet.
		local lane=math.max(self.back.Position.X.Offset+self.back.Size.X.Offset+12,(self.carePickupWidth or 0)+24)
		available=size.X-lane*2
	end
	if self.saveNotice then self.helper.Text=value end
	Art.type(self.helper,"Supporting",if self.saveNotice then size.Y<280 else true)
	local padH,padW=Focus.padHint(self.helper)
	local width=math.max(1,math.min(available,Art.textWidth(self.helper)+padW))
	self.helper.Size=UDim2.fromOffset(width,Art.textHeight(self.helper,width,26)+padH)
	self.helper.AnchorPoint=Vector2.new(.5,if topHint then 0 else 1)
	self.helper.Position=if topHint then UDim2.new(.5,0,0,8)else UDim2.new(.5,0,1,-14)
end
function Focus:setSaveNotice(notice)
	if SaveNotice.key(self.saveNotice)==SaveNotice.key(notice)then return false end
	self.saveNotice=notice;self.hintLayoutKey=nil;self.helperLayoutKey=nil
	if notice then self.hint.Text=notice.detail;self.helper.Text=notice.detail else
		local pad=string.match(UserInputService:GetLastInputType().Name,"^Gamepad")
		self.hint.Text=""
		self.helper.Text=if pad then "X  Pet    B  Back"else "Tap or rub to pet"
	end
	self:layoutRoamHint();self:layoutSaveHelper();return true
end

function Focus:update(camera, pet, roamHint)
	if self.destroyed then return end
	self:layoutActions()
	local ownsInput = self:canOwnInput()
	self.panel.Visible = self.active and ownsInput
	self.gui.DisplayOrder = if self.panel.Visible then 40 else 9
	local feedback=(self.feedbackUntil or 0)>os.clock()
	-- QA v775: no always-on "say hi" hint (it covered the park's "Pets playing" counter; the
	-- Your garden guide teaches it). The line only carries a save notice or short feedback.
	self.hint.Visible = not self.active and ownsInput and (feedback or self.saveNotice~=nil)
	local kind = UserInputService:GetLastInputType()
	self.hint.Text = if self.saveNotice then self.saveNotice.detail elseif feedback then self.feedbackText else ""
	self:layoutRoamHint()
	if not self.active then return end
	self.helper.Text = if self.saveNotice then self.saveNotice.detail elseif string.match(kind.Name, "^Gamepad") then "Hold X to pet · B Back" else "Tap or rub · hold E to pet"
	self:layoutSaveHelper()
	local canReact = ownsInput and self.callbacks.canReact()
	if self.currentPet~=pet or self.currentCamera~=camera then self:cancelPointer()end
	self.currentPet,self.currentCamera=pet,camera
	local rigFrame,rigSize
	if pet and pet.model and pet.model.Parent then
		rigFrame,rigSize=RigBounds.getBody(pet)
		self.restBody=self.restBody or {}
		rigFrame,rigSize=Focus.restBounds(self.restBody,pet,rigFrame,rigSize)
	end
	local position,size=Focus.projectBounds(camera,pet and pet.model,self.root,rigFrame,rigSize)
	-- The snack drop target: the pet's on-screen box (SnackTray grows it 30%, at least 96 px).
	self.petRectPosition=if position then position+self.root.AbsolutePosition else nil
	self.petRectSize=size
	if position and canReact and not self.saveNotice then self.focusLessonStarted=true end
	-- pet2: the "Rub {pet}!" pill teaches it; this line only carries a save notice.
	self.helper.Visible=self.saveNotice~=nil or(not self.cuddleOn and self.focusLessonStarted and not self.focusLessonRetired)
	self:checkContactDeadline()
	self.hit.Visible, self.hit.Interactable = position ~= nil and canReact, canReact
	if position then
        local top=math.max(position.Y,(self.controlHeight or 44)+24)
        local bottom=position.Y+size.Y
        self.hit.Position,self.hit.Size=UDim2.fromOffset(position.X,top),UDim2.fromOffset(size.X,math.max(0,bottom-top))
        if bottom-top<8 then self.hit.Visible=false;self.hit.Interactable=false end
    end
	if not canReact or not position then self:cancelPointer() end
	if not ownsInput and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(self.panel) then GuiService.SelectedObject = nil end
	if self.cuddleOn and self.cuddle then
		local now=os.clock()
		local dt=if self.lastStepAt then now-self.lastStepAt else 0
		self.lastStepAt=now
		self.cuddle:step(dt,camera,pet,position,size)
	end
end

function Focus:canOwnInput()
	return self.windowActive~=false and not GuiService.MenuIsOpen and UserInputService:GetFocusedTextBox() == nil
		and (not self.callbacks.canOwnInput or self.callbacks.canOwnInput())
end

function Focus:handleBack(state)
	if not self.active or not self:canOwnInput() then return Enum.ContextActionResult.Pass end
	if state == Enum.UserInputState.Begin then self.callbacks.back() end
	return Enum.ContextActionResult.Sink
end

function Focus:contactValid()
 if self.windowActive==false or not self.contactAttempted or not self.active or not self:canOwnInput()or not self.callbacks.canReact()then return false end
 return(self.heldGreet~=nil and self.heldGreet.active)or((self.pointer~=nil or self.lingerContact==true)and self.contactDeadline~=nil and self:now()<self.contactDeadline)
end
function Focus:handleGreet(state,input)
 local device=if input then input.UserInputType else Enum.UserInputType.Keyboard
 local key=if input then input.KeyCode else Enum.KeyCode.E
 local opener=(key==Enum.KeyCode.E and self.openingGreetE)or(key==Enum.KeyCode.ButtonX and self.openingGreetDevice==device)
 if opener then
  if state==Enum.UserInputState.End or state==Enum.UserInputState.Cancel then if key==Enum.KeyCode.E then self.openingGreetE=false else self.openingGreetDevice=nil end end
  return if self.active and self:canOwnInput()then Enum.ContextActionResult.Sink else Enum.ContextActionResult.Pass
 end
 local held=self.heldGreet
 if held and held.device==device and held.key==key and(state==Enum.UserInputState.End or state==Enum.UserInputState.Cancel)then self:cancelPointer();return Enum.ContextActionResult.Sink end
 if self.windowActive==false or not self.active or not self:canOwnInput()then self:cancelPointer();return Enum.ContextActionResult.Pass end
 if state==Enum.UserInputState.Begin and not held and self.callbacks.canReact()then
  self:cancelPointer()
  if self.callbacks.greet()==true then
   self:retireFocusHint();self.heldGreet={device=device,key=key,started=self:now(),active=false}
  end
 end
 return Enum.ContextActionResult.Sink
end

function Focus:handleMove(state,input)
	if not self.active or not self:canOwnInput()then return Enum.ContextActionResult.Pass end
	-- pet2: the left stick moves the mitten; any other walk input (not A) leaves, as Back does.
	if self.cuddleOn and input then
		if input.KeyCode==Enum.KeyCode.Thumbstick1 then
			if self.cuddle then self.cuddle:stick(if state==Enum.UserInputState.End or state==Enum.UserInputState.Cancel then nil else input.Position)end
			return Enum.ContextActionResult.Sink
		end
		if input.KeyCode~=Enum.KeyCode.ButtonA then
			if state==Enum.UserInputState.Begin then self.callbacks.back()end
			return Enum.ContextActionResult.Sink
		end
	end
	if input and input.KeyCode==Enum.KeyCode.ButtonA then
		if self.openingADevice==input.UserInputType then
			if state==Enum.UserInputState.End or state==Enum.UserInputState.Cancel then self.openingADevice=nil end
			return Enum.ContextActionResult.Sink
		end
		if GuiService.SelectedObject==self.back then return Enum.ContextActionResult.Pass end
	end
	return Enum.ContextActionResult.Sink
end

function Focus:showFeedback(message)
    self.feedbackText=message;self.hint.Text=message;self.hint.Visible=true
    self.feedbackUntil=os.clock()+3
end
-- Charm editing lives in each Journal row's customization page.
function Focus:setCharmVisible()end

function Focus:destroy()
	if self.destroyed then return end
	self:setActive(false)
	self:cancelPointer()
	self.destroyed = true
	if self.tray then self.tray:destroy();self.tray=nil end
	if self.cuddle then self.cuddle:destroy();self.cuddle=nil end
	for _, connection in ipairs(self.connections) do connection:Disconnect() end
	table.clear(self.connections)
	self.gui:Destroy()
end

return Focus
