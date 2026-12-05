-- Beta 61 row 12: hatching away from the machine brings the player to it first (MachineSummon, MachineSummonHost). The
-- rules (never mid-round, in a Dash, seated, with no live character, already near, or twice within the cooldown), the
-- stand spot (in front of the machine, facing it, lifted), the client's ask rule and fresh window, and the host's move
-- with stand-ins for the character and the room.
-- Usage (Server): require(ServerScriptService.Server.ZZSpecs.MachineSummon)(ServerScriptService.Server)
-- Offline: python scripts/run_dash_server_specs.py
return function(server)
	local RS=game:GetService("ReplicatedStorage")
	local Summon=require(RS.Shared.MachineSummon)
	local Corner=require(RS.Shared.EggCorner)
	local Host=require(server.MachineSummonHost)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function facts(o)
		local f={machine=true,mode="Room",dash=false,alive=true,seated=false,away=true,closing=false,canHatch=true}
		for k,v in pairs(o or {})do f[k]=v end
		return f
	end

	test("the rules: the garden, away, alive and standing only; the cooldown",function()
		assert(Summon.allowed(facts()))
		for key,want in pairs({InRound={mode="Board"},InDash={dash=true},NoCharacter={alive=false},Seated={seated=true},
			Near={away=false},NoMachine={machine=false},Closing={closing=true},Throttled={since=.5}})do
			local ok,why=Summon.allowed(facts(want))
			assert(not ok and why==key,key.." "..tostring(why))
		end
		assert(Summon.allowed(facts({since=Summon.Cooldown+.1})))
		assert(not Summon.allowed(nil))
	end)
	test("away: more than 24 studs from the body (the pocket version's range)",function()
		local body=Vector3.new(-41,7.7,2)
		assert(Summon.Range==24 and Summon.away(Vector3.new(-41,4,40),body)and not Summon.away(Vector3.new(-41,4,10),body))
		assert(not Summon.away(nil,body)and not Summon.away(Vector3.zero,nil))
	end)
	test("the stand spot: Ahead in front of the machine (towards Face), lifted, looking flat at it",function()
		local frame=Corner.frame(4.13)
		local stand=Summon.standFrame(frame,3)
		local flat=Vector3.new(stand.Position.X-frame.Position.X,0,stand.Position.Z-frame.Position.Z)
		assert(math.abs(flat.Magnitude-Summon.Ahead)<1e-3,"Ahead from the base centre")
		assert(flat.Unit:Dot(Corner.facing())>.999,"on the front (Face) side")
		assert(math.abs(stand.Position.Y-(4.13+3))<1e-3,"lifted")
		local look=stand.LookVector
		assert(math.abs(look.Y)<1e-6 and look:Dot(-flat.Unit)>.999,"faces the machine")
		assert((stand.Position-Corner.trailEnd(4.13)).Magnitude<4,"next to where the Hatch eggs trail ends")
	end)
	test("can hatch now: Stars for the cheapest egg, a banked free egg or a gift ready; the cheapest price",function()
		assert(Summon.canHatch({stars=8,cheapest=8})and not Summon.canHatch({stars=7,cheapest=8}))
		assert(Summon.canHatch({stars=0,cheapest=8,free=1})and Summon.canHatch({stars=0,cheapest=8,gift=true}))
		assert(not Summon.canHatch({stars=99})and not Summon.canHatch(nil),"no price known: no move")
		assert(Summon.cheapest({25,8,nil,"x",12})==8 and Summon.cheapest({})==nil)
		assert(not Summon.allowed({machine=true,mode="Room",alive=true,away=true,canHatch=false}))
		assert(Host.canHatch({nursery={state={nectar=0}}})==false and Host.canHatch(nil)==false)
		assert(Host.canHatch({nursery={state={nectar=999}}})==true,"Stars for an egg")
	end)
	test("the client asks only from the garden and only when away; it reads itself near for Fresh seconds",function()
		local body=Vector3.new(-41,7.7,2)
		assert(Summon.shouldAsk({garden=true,root=Vector3.new(-41,4,40),body=body}))
		assert(not Summon.shouldAsk({garden=false,root=Vector3.new(-41,4,40),body=body}))
		assert(not Summon.shouldAsk({garden=true,dash=true,root=Vector3.new(-41,4,40),body=body}))
		assert(not Summon.shouldAsk({garden=true,root=Vector3.new(-41,4,6),body=body}))
		assert(Summon.fresh(10,12)and not Summon.fresh(10,13.5)and not Summon.fresh(nil,12)and not Summon.fresh(10,9))
	end)
	test("the host: moves an away player to the stand spot once; refuses a round, a Dash, near and the cooldown",function()
		local lounge=Instance.new("Folder");lounge.Name="EggDropLounge"
		local model=Instance.new("Model");model.Name="EggMachine"
		local body=Instance.new("Part");body.Name="Body";body.Position=Vector3.new(-41,7.7,2);body.Parent=model
		model:SetAttribute("EggMachine",true)
		local pivot=Host.pivot
		Host.pivot=function()return Corner.frame(4.13)end
		model.Parent=lounge
		local now=50
		local placed,moved={},0
		local root=Vector3.new(-41,4,40)
		local function deps()
			return {room=function()return lounge end,clock=function()return now end,
				read=function()return {position=root,lift=3,alive=true,seated=false}end,
				place=function(_,cframe)table.insert(placed,cframe)end,moved=function()moved+=1 end,
				canHatch=function(board)return board.broke~=true end}
		end
		local board={mode="Room"}
		assert(Host.summon({},board,deps()))
		assert(#placed==1 and moved==1 and board.summonedAt==now,"moved and the bounds told")
		local stand=placed[1]
		assert((Vector3.new(stand.Position.X,0,stand.Position.Z)-Vector3.new(-41,0,2)).Magnitude<Summon.Range,"next to the machine")
		local ok,why=Host.summon({},board,deps())
		assert(not ok and why=="Throttled"and #placed==1,"the cooldown")
		now+=5
		for _,case in ipairs({{board={mode="Board"},why="InRound"},{board={mode="Room",dashHeld=true},why="InDash"},
			{board={mode="Room",closing=true},why="Closing"}})do
			local good,reason=Host.summon({},case.board,deps())
			assert(not good and reason==case.why and #placed==1,case.why.." "..tostring(reason))
		end
		-- code review: never a free teleport (no Stars for any egg, no free egg, no gift)
		local poor,poorWhy=Host.summon({},{mode="Room",broke=true},deps())
		assert(not poor and poorWhy=="CannotHatch"and #placed==1,tostring(poorWhy))
		root=Vector3.new(-41,4,8)
		local good,reason=Host.summon({},{mode="Room"},deps())
		assert(not good and reason=="Near","near: never moved")
		root=Vector3.new(-41,4,40)
		model.Parent=nil
		good,reason=Host.summon({},{mode="Room"},deps())
		assert(not good and reason=="NoMachine","the corner off: no machine, no move")
		Host.pivot=pivot
	end)
	-- Retention slice 3 (Onboard `gifthere`, architect review 4): the first gift's hop
	test("the hop: its id, only that id's answer counts (Near is a success), a buy's reply never does",function()
		assert(Summon.hopId({hop="abc"})=="abc"and Summon.hopId({hop=""})==nil and Summon.hopId({hop=string.rep("x",Summon.HopIdMax+1)})==nil)
		assert(Summon.hopId(nil)==nil and Summon.hopId("hop")==nil and Summon.hopId({})==nil and Summon.hopId({hop=5})==nil)
		assert(Summon.hopAnswer({moved=true,hop="a"},"a")=="moved")
		assert(Summon.hopAnswer({moved=false,reason="Near",hop="a"},"a")=="moved","already near: straight to the machine")
		assert(Summon.hopAnswer({moved=false,reason="Seated",hop="a"},"a")=="refused")
		assert(Summon.hopAnswer({moved=true},"a")==nil,"a buy's plain {moved = true} never completes a hop")
		assert(Summon.hopAnswer({moved=true,hop="b"},"a")==nil,"another hop's answer")
		assert(Summon.hopAnswer(nil,"a")==nil and Summon.hopAnswer({moved=true,hop="a"},nil)==nil)
	end)
	test("the hop's carry: the Bear to the BearSpot after the move; a carry error never undoes the move; none without it",function()
		local lounge=Instance.new("Folder");lounge.Name="EggDropLounge"
		local model=Instance.new("Model");model.Name="EggMachine"
		local body=Instance.new("Part");body.Name="Body";body.Position=Vector3.new(-41,7.7,2);body.Parent=model
		model:SetAttribute("EggMachine",true);model.Parent=lounge
		local pivot=Host.pivot
		Host.pivot=function()return Corner.frame(4.13)end
		local placed,carried=0,{}
		local function deps(carry)
			return {room=function()return lounge end,clock=function()return 100 end,
				read=function()return {position=Vector3.new(-41,4,40),lift=3,alive=true,seated=false}end,
				place=function()placed+=1 end,canHatch=function()return true end,carry=carry}
		end
		assert(Host.summon({},{mode="Room"},deps(function(_,spot)table.insert(carried,spot);return true end)))
		local want=(Corner.frame(4.13)*CFrame.new(Summon.hopBearOffset())).Position
		assert(placed==1 and #carried==1 and(carried[1]-want).Magnitude<1e-3,"carried to the hop spot")
		-- Fable render review fix 2: no heading: toward the camera of a player facing the machine, 3 studs from the stand
		local o=Summon.hopBearOffset()
		assert(o.Z>Summon.Ahead and o.X>0 and math.abs((o-Vector3.new(0,0,Summon.Ahead)).Magnitude-3)<1e-6,"behind the player, to the right")
		-- a heading: beside the stand spot, on the side nearer the camera
		local m=CFrame.new(10,0,0)*CFrame.Angles(0,math.rad(40),0)
		local right=m:VectorToWorldSpace(Vector3.new(1,0,0))
		local a=Summon.hopBearOffset(m,right) -- the camera looks along the machine's +X: the -X side faces it
		local b=Summon.hopBearOffset(m,-right)
		assert(a==Vector3.new(-3,0,Summon.Ahead)and b==Vector3.new(3,0,Summon.Ahead),"the side facing the camera")
		assert(Summon.look({look=Vector3.new(0,-1,0)})==nil and Summon.look({look=Vector3.new(0/0,0,1)})==nil and Summon.look({})==nil
			and Summon.look({look="x"})==nil and(Summon.look({look=Vector3.new(2,-1,0)})-Vector3.new(1,0,0)).Magnitude<1e-6,"look is sanitised")
		local seen
		assert(Host.summon({},{mode="Room"},(function()local d=deps(function(_,spot)seen=spot;return true end);d.look=right;return d end)()))
		assert((seen-(Corner.frame(4.13)*CFrame.new(Summon.hopBearOffset(Corner.frame(4.13),right))).Position).Magnitude<1e-3,"the heading reaches the carry")
		assert(Host.summon({},{mode="Room"},deps(function()error("carry broke")end))==true and placed==3,"a carry error: still moved")
		assert(Host.summon({},{mode="Room"},deps(nil))==true and placed==4 and #carried==1,"a buy's ask: no carry")
		local ok,why=Host.summon({},{mode="Board"},deps(function()table.insert(carried,true)end))
		assert(not ok and why=="InRound"and #carried==1,"refused: nothing carried")
		Host.pivot=pivot
	end)
	return {passed=#cases,cases=cases}
end
