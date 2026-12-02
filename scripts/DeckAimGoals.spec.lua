-- 2026-12-02 "Aim pays" (Spencer: "most of the time i can just spam the merge game and win"; Fable,
-- artifacts/deck-difficulty-2026-12-02/APPROACH.md): Medium's own goals (FieldObjectives.AimGoals), the public payload's
-- variant check, and the plural goal words. Pure. Offline: scripts/run_dash_server_specs.py. The win rates behind the
-- table are scripts/DeckAimBench.spec.lua's (a measurement, not a gate).
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Objectives=require(Shared.FieldObjectives)
	local Words=require(Shared.GoalWords)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function mutable(t)if type(t)~="table"then return t end;local r={};for k,v in pairs(t)do r[k]=mutable(v)end;return r end
	-- What FieldRun:public sends at round start.
	local function public(descriptor,sequence)
		return mutable({sequence=sequence,templateId=descriptor.id,title=descriptor.title,
			dynamics={id=descriptor.dynamics.id,label=descriptor.dynamics.label},goals=descriptor.goals,variant=descriptor.variant,
			step=1,progress=0,target=descriptor.goals[1].target,complete=false})
	end

	test("Medium with the switch: every layout's goals are merges with a ball and a zone, one in the centre, targets 1-3",function()
		for _,id in ipairs(Objectives.Order)do
			for _,seed in ipairs({40001,40002})do
				local d=Objectives.create(id,seed,"medium",{aim=true})
				assert(#d.goals==2,id)
				if Objectives.AimGoals[id]then
					assert(d.variant=="aim",id)
					local centre=false
					for _,g in ipairs(d.goals)do
						assert(g.kind=="merge"and(g.tier or g.minTier)and g.zone.kind~="any",id.." "..g.id)
						assert(g.target>=1 and g.target<=3,id)
						if g.zone.kind=="center"then centre=true end
					end
					assert(centre,id.." has a centre goal")
				else
					assert(d.variant==nil,id.." keeps today's goals");local plain=Objectives.create(id,seed,"medium")
					for i,g in ipairs(d.goals)do assert(g.id==plain.goals[i].id,id)end
				end
			end
		end
	end)

	test("Easy, Hard and Medium without the switch deal exactly today's goals",function()
		for _,id in ipairs(Objectives.Order)do
			for _,heat in ipairs({"easy","hard"})do
				local a,b=Objectives.create(id,40001,heat,{aim=true}),Objectives.create(id,40001,heat)
				assert(a.variant==nil and #a.goals==#b.goals,id..heat)
				for i,g in ipairs(a.goals)do assert(g.id==b.goals[i].id,id..heat)end
			end
			local m=Objectives.create(id,40001,"medium",{aim=false})
			assert(m.variant==nil and m.goals[1].id==Objectives.create(id,40001).goals[1].id,id)
		end
	end)

	test("the public payload: an aim round validates by its variant; a stripped or forged variant fails; old rounds still pass",function()
		for _,id in ipairs(Objectives.Order)do
			local aim=Objectives.create(id,40002,"medium",{aim=true})
			local p=public(aim,9)
			assert(Objectives.validatePublic(p,9),id)
			if aim.variant then
				local stripped=mutable(p);stripped.variant=nil;assert(not Objectives.validatePublic(stripped,9),id.." stripped")
				local plain=public(Objectives.create(id,40002,"medium"),9);plain.variant="aim"
				assert(not Objectives.validatePublic(plain,9),id.." today's goals called aim")
			end
			local forged=mutable(p);forged.variant="easy";assert(not Objectives.validatePublic(forged,9),id.." unknown variant")
			assert(Objectives.validatePublic(public(Objectives.create(id,40001,"medium"),9),9),id.." today's medium")
			assert(Objectives.validatePublic(public(Objectives.create(id,40001,"hard"),9),9),id.." hard")
		end
	end)

	test("a ball wanted twice says how many in every line; one-ball goals read as before",function()
		local d=Objectives.create("lantern_chain",40001,"medium",{aim=true})
		local two=d.goals[1];assert(two.target==2)
		local lines=Words.lines(two,false)
		assert(string.find(lines[1],"2",1,true)and string.find(lines[1],"in the middle",1,true),lines[1])
		assert(string.find(lines[2],"2",1,true)and string.find(lines[3],"2",1,true),lines[2].." / "..lines[3])
		local ball=Words.ball(two);assert(ball and string.find(ball.words[1],"2",1,true),"the Goals card says 2")
		local one=Objectives.create("bank_pair",40001).goals[1]
		assert(not string.find(Words.lines(one,false)[1],"2 ",1,true))
	end)

	test("Hard (DeckHardAim, 2026-12-03): the aim goals plus its third, a valid public payload, pays x2; off: as before",function()
		local Payout=require(Shared.HeatPayout)
		local Flags=require(Shared.FeatureFlags)
		for _,id in ipairs(Objectives.Order)do
			local hard=Objectives.create(id,40001,"hard",{aim=true,aimHard=true})
			local plain=Objectives.create(id,40001,"hard",{aim=true})
			assert(#hard.goals==3 and #plain.goals==3,id)
			if Objectives.AimGoals[id]then
				assert(hard.variant=="aim"and plain.variant==nil,id.." aim only with aimHard")
				local p=public(hard,9)
				assert(Objectives.validatePublic(p,9),id.." hard aim payload")
			end
			assert(hard.goals[3].id==plain.goals[3].id,id.." the third goal stays")
		end
		local tidyHard=Payout.roundStars(8,"hard")
		if Flags.DeckHardAim==true then assert(tidyHard==16 and Payout.roundStars(6,"hard")==12 and Payout.label("hard")=="×2")
		else assert(tidyHard==12 and Payout.label("hard")=="×1.5")end
		assert(Payout.roundStars(8,"medium")==8 and Payout.roundStars(6,"easy")==5,"Easy and Medium unchanged")
	end)

	test("Easy (DeckEasyAim, 2026-12-03): its gentler aim goals, a centre goal each, a valid public payload; never on Medium or Hard",function()
		assert(Objectives.EasyAimAfter==5)
		for _,id in ipairs(Objectives.Order)do
			local easy=Objectives.create(id,40001,"easy",{aimEasy=true})
			local plain=Objectives.create(id,40001,"easy",{aim=true})
			assert(#easy.goals==2 and plain.variant==nil,id)
			if Objectives.AimGoalsEasy[id]then
				assert(easy.variant=="aimEasy",id)
				local centre=false
				for _,g in ipairs(easy.goals)do
					assert(g.target==1 and g.zone.kind~="any",id.." a single merge in a named place")
					if g.zone.kind=="center"then centre=true end
				end
				assert(centre,id.." one goal in the centre")
				local p=public(easy,9)
				assert(Objectives.validatePublic(p,9),id.." easy aim payload")
				local wrong=mutable(p);wrong.variant="aim";assert(not Objectives.validatePublic(wrong,9),id.." not Medium's")
			else
				assert(easy.variant==nil,id.." unchanged layout")
			end
			assert(Objectives.create(id,40001,"medium",{aim=true,aimEasy=true}).variant~="aimEasy",id)
			assert(Objectives.create(id,40001,"hard",{aimEasy=true}).variant==nil,id)
		end
	end)

	return {passed=#cases,cases=cases}
end
