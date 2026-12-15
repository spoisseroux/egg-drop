-- Studio Client. Alive switches (ALIVE-BUILD-PLAN-2026-11-22 step 0, revisions 1 and 2): the ceiling needs
-- the flag and the beta place or Studio; a missing key is on; a missing attribute is off.
-- Usage: require(PlayerScripts.Client.ZZSpecs.Alive)(PlayerScripts.Client, PlayerGui)
return function(client,parent)
 local Shared=game:GetService("ReplicatedStorage").Shared
 local Alive=require(Shared.Alive);local Flags=require(Shared.FeatureFlags)
 local cases={};local function test(name,run)run();table.insert(cases,name)end
 local saved={}
 for _,f in ipairs(Alive.Features)do saved[f]=workspace:GetAttribute(Alive.attribute(f))end
 local ok,problem=pcall(function()
  test("five features, their attributes and config keys; every flag is in the build",function()
   assert(table.concat(Alive.Features," ")=="springs menus close wind life scene snack windbed asmr wobble balls crunch air fruit keepout aerohatch deckjuice pet2 paint deckfeel music2 deckglass grove infocard freshbadge mine come petcam deckfeel2 guests")
   assert(Alive.attribute("wind")=="Alive_wind"and Alive.key("wind")=="alive_wind")
   assert(Flags.AliveSprings and Flags.AliveMenus and Flags.AliveClose and Flags.AliveWind and Flags.AliveLife and Flags.AliveScene and Flags.AliveSnack)
   assert(Flags.AliveWindbed and Flags.AliveAsmr and Flags.AliveWobble and Flags.AliveBalls and Flags.AliveCrunch and Flags.AliveAir and Flags.AliveFruit and Flags.AliveKeepOut and Flags.AliveAeroHatch and Flags.AliveDeckJuice and Flags.AlivePet2 and Flags.AliveDeckFeel and Flags.AliveMusic2 and Flags.AliveDeckGlass and Flags.AliveGrove and Flags.AliveInfoCard and Flags.AliveFreshBadge and Flags.AliveMine and Flags.AliveCome and Flags.AlivePetcam and Flags.AliveDeckFeel2 and Flags.AliveGuests)
   assert(Alive.attribute("life")=="Alive_life"and Alive.key("life")=="alive_life")
  end)
  test("ceiling: flag and (beta place or Studio); never the live place; unknown features are off",function()
   local on={AliveSprings=true,AliveMenus=true,AliveClose=true,AliveWind=true,AliveLife=true,AliveScene=true,AliveSnack=true,AliveWindbed=true,AliveAsmr=true,AliveWobble=true,AliveBalls=true,AliveCrunch=true,AliveAir=true,AliveFruit=true,AliveKeepOut=true,AliveAeroHatch=true,AliveDeckJuice=true,AlivePet2=true,AlivePaint=true,AliveDeckFeel=true,AliveMusic2=true,AliveDeckGlass=true,AliveGrove=true,AliveInfoCard=true,AliveFreshBadge=true,AliveMine=true,AliveCome=true,AlivePetcam=true,AliveDeckFeel2=true,AliveGuests=true}
   for _,f in ipairs(Alive.Features)do
    assert(Alive.ceiling(f,on,107705084891479,false),f.." on the beta")
    assert(Alive.ceiling(f,on,96451847774961,false),f.." on the live place") -- Live release (2026-11-30): the live place opens it too (Shared.Places)
    assert(Alive.ceiling(f,on,1,true),f.." in Studio")
    assert(not Alive.ceiling(f,on,1,false),f.." on another place")
    assert(not Alive.ceiling(f,{},107705084891479,true),f.." without its flag")
   end
   assert(not Alive.ceiling("nope",on,107705084891479,true)and not Alive.on("nope"))
  end)
  test("resolve: ceiling, then override, then config, then on; malformed config counts as missing",function()
   assert(Alive.resolve("wind",true,true,false)==false,"the ceiling wins")
   assert(Alive.resolve("wind",true,false,true)==false and Alive.resolve("wind",false,true,true)==true)
   assert(Alive.resolve("wind",false,nil,true)==false and Alive.resolve("wind",true,nil,true)==true)
   assert(Alive.resolve("wind",nil,nil,true)==true,"missing")
   for _,odd in ipairs({"false",0,1,"",{}})do assert(Alive.resolve("wind",odd,nil,true)==true,"malformed "..tostring(odd))end
   assert(Alive.resolve("wind",nil,"off",true)==true,"an override is a boolean or nothing")
   -- Beta 17: the wind bed's missing (or malformed) value is off; a config or an override still turns it on.
   assert(Alive.resolve("windbed",nil,nil,true)==false and Alive.resolve("windbed","yes",nil,true)==false)
   assert(Alive.resolve("windbed",true,nil,true)==true and Alive.resolve("windbed",nil,true,true)==true)
   -- The Hidden Grove (ARCH-REVIEW-GROVE 4): missing is off too.
   assert(Alive.resolve("grove",nil,nil,true)==true and Alive.resolve("grove",false,nil,true)==false)
   -- Garden slice G1: the heart, the come and the pet camera are off when missing (live unchanged until set).
   -- DECK-FEEL2-PLAN: deck feel 2 is off when missing too.
   for _,f in ipairs({"mine","come","petcam","deckfeel2"})do
    assert(Alive.resolve(f,nil,nil,true)==false and Alive.resolve(f,"yes",nil,true)==false,f.." missing: off")
    assert(Alive.resolve(f,true,nil,true)==true and Alive.resolve(f,nil,true,true)==true,f.." set: on")
   end
  end)
  test("guests (slice V1): missing is on in the beta place and Studio, off on live; config and override still decide",function()
   assert(Alive.resolve("guests",nil,nil,true,true)==true and Alive.resolve("guests",nil,nil,true,false)==false)
   assert(Alive.beta(107705084891479,false)and Alive.beta(1,true)and not Alive.beta(96451847774961,false))
   assert(Alive.resolve("guests",false,nil,true,true)==false and Alive.resolve("guests",true,nil,true,false)==true)
   assert(Alive.resolve("guests",nil,false,true,true)==false and Alive.resolve("guests",nil,true,true,false)==true)
  end)
  test("on(): only a true attribute; missing, false or odd is off; changed() fires",function()
   local fired=0
   for _,f in ipairs(Alive.Features)do
    local name=Alive.attribute(f)
    workspace:SetAttribute(name,nil);assert(not Alive.on(f),f.." missing")
    local link=Alive.changed(f):Connect(function()fired+=1 end)
    workspace:SetAttribute(name,true);assert(Alive.on(f)==Alive.ceiling(f))
    workspace:SetAttribute(name,false);assert(not Alive.on(f))
    workspace:SetAttribute(name,"true");assert(not Alive.on(f),f.." string")
    task.wait();link:Disconnect()
   end
   assert(fired>=#Alive.Features,"changed() fired "..fired)
  end)
 end)
 for _,f in ipairs(Alive.Features)do workspace:SetAttribute(Alive.attribute(f),saved[f])end
 assert(ok,problem)
 return{passed=#cases,cases=cases}
end
