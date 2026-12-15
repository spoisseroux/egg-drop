-- Retention slice 9, away finds (artifacts/handoff-2026-12/PLAN-RETENTION.md row 9; Fable's brief
-- FABLE-BRIEFS-RETENTION 2), the client:
--   AwayClient  the snapshot's checked view (no key: nothing; a bad open: none; an unknown thing: the pebble), the find not
--               yet opened this session, the rail line (Fable's words, the thing as a whole phrase), the phases (carry,
--               drop once free and near or after the arrival run, the pick-up after 20 s, a tap opens from any phase)
--   ComeBack    row 6 says the promise with the pet's name once public.away exists (its copy is in UICopy now); no key:
--               the stamp line, as before
--   UICopy      every away key within Fable's caps
-- Offline: DASH_SPECS="AwayFinds" python scripts/run_dash_server_specs.py
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local UICopy=require(Shared.UICopy)
	local Away=require(client.AwayClient)
	local ComeBack=require(client.ComeBack)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local NOW=1795410000
	local function snap(away)return {stamps=3,dailyAvailable=false,away=away}end

	local ok,problem=pcall(function()
		test("model: no key is nil (the switch off or not graduated); a bad open is none; an unknown thing is the pebble",function()
			assert(Away.model(nil)==nil and Away.model({})==nil and Away.model(snap("x"))==nil)
			local m=Away.model(snap({today="100",paid=true}))
			assert(m and m.paid==true and m.open==nil)
			assert(Away.model(snap({open={day="100",stars=0,thing="acorn"}})).open==nil,"no Stars, nothing to open")
			assert(Away.model(snap({open={day=100,stars=3}})).open==nil,"a day is a string")
			local o=Away.model(snap({paid=true,open={day="100",stars=3,thing="mystery"}})).open
			assert(o.day=="100"and o.stars==3 and o.thing=="pebble")
			assert(Away.model(snap({open={day="100",stars=5,thing="feather"}})).open.thing=="feather")
		end)
		test("find: the open find until this session opened it",function()
			local s=snap({paid=true,open={day="100",stars=2,thing="shell"}})
			assert(Away.find(s,{}).day=="100")
			assert(Away.find(s,{["100"]=true})==nil)
			assert(Away.find(snap({paid=true}),{})==nil)
		end)
		test("line: Fable's words with the pet, the thing phrase and the Stars; the unnamed fallback",function()
			local text=Away.line({day="100",stars=3,thing="pebble"},"Pip")
			assert(text==UICopy.get("away.line",{pet="Pip",thing=UICopy.get("away.thing.pebble"),count=3}),text)
			assert(string.find(text,"Pip found a shiny pebble while you were away! +3",1,true),text)
			assert(string.find(Away.line({day="1",stars=2,thing="acorn"},nil),UICopy.get("pet.unnamed"),1,true))
			assert(Away.line(nil,"Pip")==nil)
		end)
		test("phase: carry first; drop when free and near (or arrived) after the arrival time; picked up after 20 s and carried; a tap opens",function()
			local find={day="100",stars=2,thing="leaf"}
			assert(Away.phase("none",{find=nil,pet=true})=="none")
			assert(Away.phase("none",{find=find,pet=false})=="none","no pet: nothing drawn")
			assert(Away.phase("none",{find=find,pet=true})=="carry")
			assert(Away.phase("carry",{find=find,pet=true,free=true,near=true,shownFor=.5})=="carry","the arrival run first")
			assert(Away.phase("carry",{find=find,pet=true,free=false,near=true,shownFor=5})=="carry","never over a screen")
			assert(Away.phase("carry",{find=find,pet=true,free=true,near=false,shownFor=5})=="carry","far: it keeps carrying")
			assert(Away.phase("carry",{find=find,pet=true,free=true,near=true,shownFor=5})=="dropped")
			assert(Away.phase("carry",{find=find,pet=true,free=true,arrived=true,shownFor=5})=="dropped","sat at my feet")
			assert(Away.phase("dropped",{find=find,pet=true,droppedFor=19})=="dropped")
			assert(Away.phase("dropped",{find=find,pet=true,droppedFor=Away.PickUpSeconds})=="carried","picked back up, never lost")
			assert(Away.phase("carried",{find=find,pet=true,free=true,near=true,arrived=true,shownFor=60})=="carried","it follows with it: no second drop")
			for _,from in ipairs({"carry","dropped","carried"})do
				assert(Away.phase(from,{find=find,pet=true,tapped=true})=="opening",from)
			end
			assert(Away.phase("opening",{find=find,pet=false})=="opening","an open plays out")
		end)
		test("ComeBack row 6: the promise with the pet's name once public.away exists; no key: the stamp line",function()
			assert(UICopy.has("away.promise"))
			local pick=ComeBack.pick(snap({today="100",paid=false}),NOW,{petId="pip",petName="Pip"})
			assert(pick and pick.row==ComeBack.Rows.away and pick.text==UICopy.get("away.promise",{pet="Pip"}),pick and pick.text)
			local none=ComeBack.pick(snap(nil),NOW,{petId="pip",petName="Pip"})
			assert(none==nil or none.row~=ComeBack.Rows.away)
		end)
		test("copy: every away key within Fable's caps; things are whole phrases",function()
			local caps={["away.bubble"]=24,["away.promise"]=56,["away.open"]=8}
			for key,max in pairs(caps)do
				local text=UICopy.get(key,{pet="Pip"})
				assert(#text<=max,key..": "..#text)
			end
			for thing in pairs(Away.Things)do
				local text=UICopy.get("away.thing."..thing)
				assert(#text<=20 and string.match(text,"^an? "),thing)
			end
			-- the longest line with an 8-letter name stays within 64 (the ★ counts as one character)
			local longest=UICopy.get("away.line",{pet="Pipsqeak",thing=UICopy.get("away.thing.feather"),count=5})
			assert(utf8.len(longest)<=64,tostring(utf8.len(longest)))
			assert(not string.find(string.lower(UICopy.get("away.line",{pet="x",thing="y",count=1})),"miss"),"never a word about missed")
		end)
	end)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
