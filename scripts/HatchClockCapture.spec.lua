-- Code review (beta 61 merge): the hatch clock is captured per stage, never read from the last hatch. The medal stage
-- (MedalView, kind "medal": no build-up drawn) keeps the old clock (burst 0.98, name 1.65, 3.1 s) whatever the streak;
-- a pose sampled with its own streak ignores Rarity.current (an old hatch closing after Again keeps its clock), and nil
-- still reads it (the callers that capture nothing).
-- Offline: scripts/run_dash_server_specs.py (client). Studio: require(PlayerScripts.Client.ZZSpecs.HatchClockCapture)(Client).
return function(client)
	local Rarity=require(client.HatchRarityCue)
	local Pose=require(client.HatchDisplayPose)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local saved=Rarity.current.streak
	local function with(streak,fn)Rarity.current.streak=streak;local ok,err=pcall(fn);Rarity.current.streak=saved;if not ok then error(err,0)end end

	test("medals keep the old clock: burst 0.98, name 1.65, 3.1 s, never a streak or a jackpot",function()
		local B=Rarity.Base
		for _,streak in ipairs({false,true})do
			with(streak,function()
				local T=Rarity.timing("Neutral","medal",false)
				assert(T.burst==B.burst and T.ready==B.ready and T.duration==B.duration and T.shift==0 and T.bodyAt==0,"medal "..tostring(streak))
				assert(not T.streak and not T.jackpot)
				assert(Rarity.timing("Rare","medal",false).burst==B.burst,"no jackpot on a medal")
				local R=Rarity.timing("Neutral","medal",true)
				assert(R.reduced and R.ready==Rarity.Reduced.ready and R.burst==Rarity.Reduced.fadeFrom)
				-- the item clock does stretch (and a streak scales it): medals are the exception
				assert(Rarity.timing("Neutral","item",false).burst==Rarity.Burst.Common*(if streak then Rarity.StreakScale else 1))
			end)
		end
		assert(Rarity.Flat.medal==true and Rarity.Flat.item==nil)
		local e=Rarity.events("Common",B.ready,false,"medal")
		assert(#e==1 and math.abs(e[1].at-(B.burst-Rarity.Sting.Common.hit))<1e-9,"the medal sting lands on 0.98")
	end)
	test("a pose sampled with its captured streak ignores the next hatch's; nil reads Rarity.current",function()
		local age=1.0
		local calm=Pose.sample(age,"item",false,"Common",false)
		local quick=Pose.sample(age,"item",false,"Common",true)
		assert(calm.streak==false and quick.streak==true and calm.ready~=quick.ready,"the streak moves the clock")
		with(true,function()
			local kept=Pose.sample(age,"item",false,"Common",false)
			assert(kept.ready==calm.ready and kept.streak==false,"an old hatch keeps its own clock after Again")
			assert(Pose.sample(age,"item",false,"Common").streak==true,"nil: Rarity.current")
			assert(Pose.readyAt("item","Common",false,false)==calm.ready and Pose.durationOf("item","Common",false,false)==calm.duration)
			assert(Pose.settled("item",false,"Common",false).age==calm.duration)
		end)
		with(false,function()
			assert(Pose.sample(age,"item",false,"Common",true).ready==quick.ready,"and the other way round")
		end)
	end)
	return{passed=#cases,cases=cases}
end
