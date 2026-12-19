-- Studio Play (Client), with the real DeckKit: the small cards whose first piece stands straight in a ScreenGui open
-- for real, and the stat medals stay inside their frame. (The offline suite stubs DeckKit, so it never saw that a
-- ScreenGui has no ZIndex: the sprout pot's and the treat's cards never opened, found 2026-12-19.)
-- Usage: require(PlayerScripts.Client.ZZSpecs.KitCards)(PlayerScripts.Client, parent)
return function(client,parent)
	local Kit=require(client.DeckKit)
	local Pot=require(client.PotClient)
	local Treat=require(client.TreatClient)
	local Rules=require(game:GetService("ReplicatedStorage").Shared.SproutPot)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local box=Instance.new("Folder");box.Name="_KitCardsSpec";box.Parent=parent
	local ok,problem=pcall(function()
		test("Kit.over: 1 in a ScreenGui, BillboardGui or SurfaceGui, one above a Frame",function()
			for _,class in ipairs({"ScreenGui","BillboardGui","SurfaceGui"})do
				local gui=Instance.new(class);assert(Kit.over(gui)==1,class);gui:Destroy()
			end
			local f=Instance.new("Frame");f.ZIndex=7;assert(Kit.over(f)==8);f:Destroy()
		end)
		test("the planting card: three rows, the close, gone on close",function()
			local ctrl=Pot.new({mode="Room"},{parent=box,now=function()return 0 end,snapshot=function()return nil end})
			local gui=ctrl:openCard(Pot.model({pot={seeds=2,marks=0,paid=0}}),"plant")
			assert(gui and gui.Parent==box and ctrl.cardOpen)
			for _,id in ipairs(Rules.Order)do assert(gui.PotCard:FindFirstChild("Row_"..id),id)end
			assert(gui.PotCard:FindFirstChild("Close"))
			ctrl:closeCard();assert(not ctrl.cardOpen and#box:GetChildren()==0)
			if Pot.current==ctrl then Pot.current=nil end
		end)
		test("the Thanks! card: three stickers, gone on close",function()
			local sent={}
			local treat=setmetatable({d={parent=box,remote={FireServer=function(_,packet)table.insert(sent,packet)end}},connections={}},Treat)
			local choice=treat:choose("t1","Sky")
			assert(choice and sent[1].kind=="opened")
			local card=box:FindFirstChild("TreatThanks").ThanksCard
			for _,id in ipairs(Treat.Stickers)do assert(card:FindFirstChild("Sticker_"..id),id)end
			choice.close();assert(#box:GetChildren()==0)
		end)
		test("a chip's words never take its own fill colour",function()
			local gui=Instance.new("ScreenGui");gui.Parent=box
			for _,kind in ipairs({"plain","accent","lemon","gold","danger"})do
				local chip=Kit.chip(gui,"Now",kind)
				assert(chip.label.TextColor3~=chip.root.BackgroundColor3,kind)
			end
			gui:Destroy()
		end)
		test("the confirm dialog shows all of a two-line ask",function()
			local Confirm=require(client.ConfirmDialog)
			local handle=Confirm.ask({title="Say goodbye to Bear?",confirm="Say goodbye",cancel="Not now",onConfirm=function()end,
				line="Bear will go and live in the garden. You can bring them back any time."})
			assert(handle,"it opens");task.wait(.1)
			local line=Confirm.panel().Line
			assert(line.TextFits and line.TextBounds.Y>line.TextSize*1.5,"two whole lines: "..tostring(line.TextBounds).." in "..tostring(line.AbsoluteSize))
			handle.cancel()
		end)
		test("the golden guest wins a tap",function()
			local Inspect=require(client.PetInspect)
			assert(Inspect.beats(40,true,5,false)and not Inspect.beats(5,false,40,true))
			assert(Inspect.beats(5,false,40,false)and not Inspect.beats(40,false,5,false))
			assert(Inspect.beats(5,false,math.huge,false),"the first one")
		end)
	end)
	box:Destroy()
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
