-- Studio Client. The Levels runtime switch as a client reads it: only a true workspace attribute is on (a
-- missing one, as on a server without LevelsConfig, is off), it cannot be set from here for the server,
-- and the init wiring that depends on it is in the build.
-- Usage: require(PlayerScripts.Client.ZZSpecs.LevelsClient)(PlayerScripts.Client, PlayerGui)
return function(client,parent)
 pcall(function()require(client.UnlockClient).reset(nil,false)end) -- a simpler start: every side system open here, whatever this save has
 local Levels=require(game:GetService("ReplicatedStorage").Shared.Levels)
 local cases={};local function test(name,run)run();table.insert(cases,name)end
 local saved=workspace:GetAttribute(Levels.Attribute)
 local ok,problem=pcall(function()
  test("only true is on; missing, false and odd values are off; changed() fires",function()
   local fired=0
   local link=Levels.changed():Connect(function()fired+=1 end)
   workspace:SetAttribute(Levels.Attribute,true)
   assert(Levels.switch())
   for _,part in ipairs(Levels.Parts)do assert(Levels.on(part)==Levels.ceiling(part),part)end
   for _,odd in ipairs({false,"true",1})do
    workspace:SetAttribute(Levels.Attribute,odd);assert(not Levels.switch()and Levels.key()=="0000",tostring(odd))
   end
   workspace:SetAttribute(Levels.Attribute,nil);assert(not Levels.switch()and Levels.key()=="0000","missing")
   task.wait();link:Disconnect()
   assert(fired>=1)
  end)
  test("a client cannot set the server's value",function()
   assert(Levels.setSwitch(true)==false and not Levels.switch())
  end)
  test("off then on in one session: the parts, the trick baseline and the medal watch start fresh, with no old news",function()
   local Toasts=require(client.StatToasts)
   local Host=require(client.StatsHost)
   local seen,watch={},{}
   local state={bond={},petStats={pets={pip={level={heart=33}}}}}
   for _=1,2 do
    workspace:SetAttribute(Levels.Attribute,false)
    assert(#Toasts.trickUps(seen,state)==0 and Host.watchMedals(watch,{pip={jump=50}})==0)
    seen.tricks=nil -- init's off branch
    workspace:SetAttribute(Levels.Attribute,true)
    assert(Levels.on("medals")==Levels.ceiling("medals"))
    assert(#Toasts.trickUps(seen,state)==0 and Host.watchMedals(watch,{pip={jump=50}})==0,"the first look only records")
   end
   assert(Host.watchMedals(watch,{pip={jump=75}})==(if Levels.on("medals")then 1 else 0))
  end)
  test("wiring: closing every menu closes the medal moment, a committed hatch does too, and an owned gated item is named while off",function()
   local source=client.Source
   assert(string.find(source,"if clientUI.stats and(clientUI.stats.isOpen()or clientUI.stats.isBusy())then clientUI.stats.close(reason)end",1,true),"closeAllMenus")
   assert(string.find(source,"if result and clientUI.stats then clientUI.stats.close(\"forced\")end",1,true),"refreshNursery")
   assert(string.find(source,"or WearableCatalog.forPet(order.petId,math.huge).byId[order.itemId]",1,true),"wardrobe toast")
   local Wear=require(game:GetService("ReplicatedStorage").Shared.WearableCatalog)
   workspace:SetAttribute(Levels.Attribute,false)
   assert(Wear.item("pip","partyhat_lime")==nil and Wear.forPet("pip",math.huge).byId.partyhat_lime.name=="Lime Party Hat")
  end)
  test("off: the trick tickets, the medal watch and the shop chip all stand down",function()
   workspace:SetAttribute(Levels.Attribute,false)
   local Toasts=require(client.StatToasts)
   assert(not Toasts.tricksOn()and #Toasts.trickUps({},{petStats={pets={}}})==0)
   assert(require(client.LockedItem).info({gate={stat="jump",level=15}},{},false)==nil)
   assert(require(client.StatsHost).medalEggs({statEgg={medalEggs=3}})==0)
  end)
 end)
 workspace:SetAttribute(Levels.Attribute,saved)
 assert(ok,problem)
 pcall(function()require(client.UnlockClient).reset()end)
 return{passed=#cases,cases=cases}
end
