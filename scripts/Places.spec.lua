-- Live release (2026-11-30, LIVE-RELEASE-PLAN step 1): Shared.Places, the beta and live places, and every feature gate
-- that reads it. Each gate opens on the beta place and on the live place (with its own flag, outside Studio), stays shut
-- on a third place outside Studio, still opens in Studio anywhere, and still needs its own FeatureFlags ceiling. The
-- dev-only gates (the fresh-save key, the 1,000 Star grant) stay on the beta place alone. Server and offline.
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Places=require(Shared.Places)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local BETA,LIVE,OTHER=107705084891479,96451847774961,1

	test("Places: the two ids, on() for either place only, nil asks the running place, frozen and pure",function()
		assert(Places.Beta==BETA and Places.Live==LIVE)
		assert(Places.on(BETA)and Places.on(LIVE))
		for _,id in ipairs({OTHER,0,-1,BETA+1,LIVE-1,10777916361,10774758591})do assert(not Places.on(id),tostring(id))end
		assert(Places.on(nil)==Places.on(game.PlaceId),"nil is the running place")
		assert(table.isfrozen(Places))
		assert(not pcall(function()(Places::any).Beta=OTHER end),"frozen")
	end)

	-- {name, gate(place, studio, flagsOn)}: each gate's own call with its own flag on (or off).
	local function req(name)return require(Shared[name])end
	local gates={
		{"Alive",function(p,s,on)return req("Alive").ceiling("scene",if on then {AliveScene=true}else {},p,s)end},
		{"Aero",function(p,s,on)return req("Aero").ceiling({flags={AeroWorld=on},place=p,studio=s})end},
		{"Levels",function(p,s,on)return req("Levels").ceiling("track",{flags={LevelsMatter=on},place=p,studio=s,shipped={track=true}})end},
		{"DeckLook",function(p,s,on)return req("DeckLook").on({place=p,studio=s,ceiling=on})end},
		{"Things",function(p,s,on)return req("Things").ceiling({flags={ThingsToDo=on},place=p,studio=s})end},
		{"Dash",function(p,s,on)return req("Dash").ceiling({flags={GardenDash=on},place=p,studio=s})end},
		{"Onboard",function(p,s,on)return req("Onboard").ceiling({flags={OnboardingV3=on},place=p,studio=s})end},
		{"Finds",function(p,s,on)return req("Finds").ceiling({flags={GardenFinds=on},place=p,studio=s})end},
		{"GardenHour",function(p,s,on)return req("GardenHour").ceiling({flags={GardenHour=on},place=p,studio=s})end},
		{"Hush",function(p,s,on)return req("Hush").ceiling({flags={Hush=on},place=p,studio=s})end},
		{"IslandBounds",function(p,s,on)return req("IslandBounds").ceiling({flags={IslandBounds=on},place=p,studio=s})end},
		{"PetCatchup",function(p,s,on)return req("PetCatchup").ceiling({flags={PetCatchup=on},place=p,studio=s})end},
		{"PlayDen",function(p,s,on)return req("PlayDen").ceiling({flags={PlayDen=on},place=p,studio=s})end},
		{"PlayerScale",function(p,s,on)return req("PlayerScale").ceiling({flags={PlayerScale=on},place=p,studio=s})end},
		{"ThisWeek",function(p,s,on)return req("ThisWeek").ceiling({flags={ThisWeek=on},place=p,studio=s})end},
		{"Tier",function(p,s,on)return req("Tier").ceiling({flags={Tier=on},place=p,studio=s})end},
		{"TierPets",function(p,s,on)return req("TierPets").ceiling({flags={Tier=true,TierPets=on},place=p,studio=s})end},
		{"WorldFeel",function(p,s,on)return req("WorldFeel").ceiling({flags={WorldFeel=on},place=p,studio=s})end},
		{"DailyRack",function(p,s,on)return req("DailyRack").ceiling({flags={DailyRack=on},place=p,studio=s})end},
		{"ParkLayout.hollowOn",function(p,s,on)return req("ParkLayout").hollowOn({flags={ParkHollow=on},place=p,studio=s})end},
		{"ParkLayout.topLawnOn",function(p,s,on)return req("ParkLayout").topLawnOn({flags={ParkTopLawn=on},place=p,studio=s})end},
		{"CliffDenSwap",function(p,s,on)return require(server.CliffDenSwap).allowed({flags={Tier=on},place=p,studio=s})end},
	}
	test("every gate: the beta and live places open it, a third place does not, Studio still does, the flag still rules",function()
		for _,row in ipairs(gates)do
			local name,gate=row[1],row[2]
			assert(gate(BETA,false,true)==true,name..": the beta place")
			assert(gate(LIVE,false,true)==true,name..": the live place")
			assert(gate(OTHER,false,true)==false,name..": a third place")
			assert(gate(OTHER,true,true)==true,name..": Studio")
			for _,place in ipairs({BETA,LIVE})do assert(gate(place,true,false)==false,name..": its flag off")end
		end
	end)

	test("WelcomeSimConfig's missing-key default follows Places (the beta and live places), resolve itself unchanged",function()
		local Switch=require(server.WelcomeSimConfig)
		assert(Switch.resolve(nil,nil,true,Places.on(LIVE))==true and Switch.resolve(nil,nil,true,Places.on(BETA))==true)
		assert(Switch.resolve(nil,nil,true,Places.on(OTHER))==false and Switch.resolve(nil,nil,false,Places.on(LIVE))==false)
	end)

	test("the dev-only gates stay on the beta place alone: the fresh-save key and the 1,000 Star grant",function()
		local Key=require(server.ProgressKey)
		local on={FreshSaveCommand=true}
		assert(Key.enabled({flags=on,persistent=true,place=BETA,game=Key.BetaUniverse}),"the beta place still has it")
		assert(not Key.enabled({flags=on,persistent=true,place=LIVE,game=Key.BetaUniverse}),"the live place")
		assert(not Key.enabled({flags=on,persistent=true,place=LIVE,game=10774758591}),"the live place and universe")
		local Hatching=require(server.HatchProgress)
		assert(Hatching.BetaPlaceId==BETA)
		-- Offline only (game.PlaceId cannot be written in Studio): the grant refuses on the live place.
		local saved=game.PlaceId
		if pcall(function()(game::any).PlaceId=LIVE end)then
			local ok,why=Hatching.betaGrantStars({status="Ready"},"x",1000)
			;(game::any).PlaceId=saved
			assert(ok==false and why=="BetaOnly","the live place gets no Star grant")
		end
	end)

	return {passed=#cases,cases=cases}
end
