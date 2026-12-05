-- Beta 61 row 12: the server's half of the machine summon (MachineSummon). The client asks with "machineSummon" on
-- HatchRequest just before an egg buy sent away from the machine; this checks MachineSummon.allowed against the
-- server's own facts (board.mode, board.dashHeld, the character, the machine's model in the world) and moves the
-- character to the machine's front, facing it. No reply: the buy's own answer follows on the same remote, and the
-- client's capsule shot reads the moved character (MachineSummon.fresh covers a late replication).
-- deps (specs): room() -> EggDropLounge, clock, read(player) -> view, place(view, cframe), moved(player),
-- canHatch(board) -> bool (default Host.canHatch). True means moved: init then tells the client (its capsule shot plays
-- at the machine only after a move that happened, code review beta 61).
local Shared=game:GetService("ReplicatedStorage").Shared
local Summon=require(Shared.MachineSummon)

local Host={}
Host.Model="EggMachine" -- EggCornerWorld.Model: parented to the room only while the corner is on

function Host.read(player)
	local character=player.Character
	local root=character and character:FindFirstChild("HumanoidRootPart")
	local humanoid=character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or not character:IsDescendantOf(workspace)then return nil end
	local lift=humanoid.HipHeight+root.Size.Y/2+.1
	if humanoid.RigType==Enum.HumanoidRigType.R6 then
		local leg=character:FindFirstChild("Left Leg")
		if leg then lift+=leg.Size.Y end
	end
	return {character=character,root=root,position=root.Position,lift=lift,alive=humanoid.Health>0,
		seated=humanoid.SeatPart~=nil or humanoid.Sit==true}
end
function Host.place(view,cframe)
	view.character:PivotTo(cframe)
	view.root.AssemblyLinearVelocity=Vector3.zero
	view.root.AssemblyAngularVelocity=Vector3.zero
end
-- The machine's frame (its pivot is EggCorner.frame: +Z the front). Specs replace it (no GetPivot in the mocks).
function Host.pivot(model)return model:GetPivot()end
local function machineIn(room)
	local model=room and room:FindFirstChild(Host.Model)
	if not(model and model:IsA("Model")and model:GetAttribute("EggMachine")==true)then return nil end
	local frame=Host.pivot(model)
	local body=model:FindFirstChild("Body")
	return frame,if body and body:IsA("BasePart")then body.Position else frame.Position
end

-- Code review (beta 61): never a free teleport. The player can hatch now: Stars for the cheapest egg on the list, a
-- banked free Stat Egg, or a gift ready (HatchProgress.giftReady, the gifts switch on).
Host.Prices={"NameCatalog","ColourCatalog","DailyRack","DeckRack","ToySkins","StatEggCatalog","LookEggCatalog","ToyCatalog","HueCatalog"}
function Host.cheapest()
	local prices={}
	for _,name in ipairs(Host.Prices)do
		local module=Shared:FindFirstChild(name)
		local ok,catalog=pcall(function()return module and require(module)end)
		if ok and type(catalog)=="table"then table.insert(prices,tonumber(catalog.Price)or tonumber(catalog.Cost))end
	end
	return Summon.cheapest(prices)
end
function Host.canHatch(board)
	local handle=board and board.nursery
	local state=handle and handle.state
	if type(state)~="table"then return false end
	local free=0
	pcall(function()free=require(script.Parent.StatEggState).free(state)end)
	local gift=false
	pcall(function()
		local Onboard=require(Shared.Onboard)
		if Onboard.on("gifts")then gift=require(script.Parent.HatchProgress).giftReady(handle,{nest=Onboard.on("nest")})~=nil end
	end)
	return Summon.canHatch({stars=tonumber(state.nectar)or 0,cheapest=Host.cheapest(),free=free,gift=gift})
end
-- One ask. Returns ok, reason (the reason is for specs and logs; the client hears nothing).
function Host.summon(player,board,deps)
	deps=deps or {}
	local clock=deps.clock or os.clock
	local room=if deps.room then deps.room()else workspace:FindFirstChild("EggDropLounge")
	local frame,body=machineIn(room)
	local view=(deps.read or Host.read)(player)
	local now=clock()
	local can=board~=nil and(deps.canHatch or Host.canHatch)(board)==true
	local ok,reason=Summon.allowed({closing=board==nil or board.closing==true,canHatch=can,machine=frame~=nil,mode=board and board.mode,
		dash=board~=nil and board.dashHeld==true,alive=view~=nil and view.alive==true,seated=view~=nil and view.seated==true,
		away=view~=nil and Summon.away(view.position,body),since=if board and board.summonedAt then now-board.summonedAt else nil})
	if not ok then return false,reason end
	board.summonedAt=now
	;(deps.place or Host.place)(view,Summon.standFrame(frame,view.lift))
	if deps.moved then pcall(deps.moved,player)end
	-- Retention slice 3 (gifthere's hop): the Bear comes too, to its spot by the machine (EggCorner.BearSpot, GiftBearRun's
	-- own spot). Its own pcall (architect review 4): a carry error never swallows the move that already happened.
	if deps.carry then
		local okSpot,spot=pcall(Host.hopBearSpot,frame,deps.look)
		if okSpot and typeof(spot)=="Vector3"then pcall(deps.carry,board,spot)end
	end
	return true
end
-- The Bear's spot by the machine (machine-local EggCorner.BearSpot), GiftBearRun's own.
function Host.bearSpot(frame)
	local Corner=require(Shared.EggCorner)
	return(frame*CFrame.new(Corner.BearSpot)).Position
end
-- The hop's carry (Fable render review fix 2): in the landing shot, beside the player on the camera's side (look: the
-- client's flat camera heading, Summon.look, or nil).
function Host.hopBearSpot(frame,look)
	return(frame*CFrame.new(Summon.hopBearOffset(frame,look))).Position
end

return Host
