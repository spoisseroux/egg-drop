-- Deck aim benchmark (2026-12-02, Spencer: "most of the time i can just spam the merge game and win"; Fable's
-- artifacts/deck-difficulty-2026-12-02/APPROACH.md). Real BoardRoundSim rounds driven by bots, per heat:
--   random   taps anywhere as fast as the deck allows
--   center   always the middle
--   sides    the two walls in turn
--   careful  "careful kid": no look-ahead; aims the next ball at a same-tier ball in the current goal's zone (else the
--            zone's lowest spot, else any same-tier ball, else the lowest spot), with a small wobble
--   expert   tries 9 aims per drop on a snapshot, keeps the best (the ceiling)
-- Reports win %, Stars per round (HeatPayout.roundStars of the reward; misses at 0) and tidy %. A measurement, not a
-- gate: run with `PYTHONIOENCODING=utf-8 DASH_SPECS="DeckAimBench" python scripts/run_dash_server_specs.py`.
-- AIM_SEEDS (default 30) per layout for the cheap bots, EXPERT_SEEDS (default 6) for the expert.
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local RoundSim=require(Shared.BoardRoundSim)
	local Sim=require(Shared.BoardSim)
	local Config=require(Shared.BoardConfig)
	local Objectives=require(Shared.FieldObjectives)
	local Payout=require(Shared.HeatPayout)
	local DeckStars=require(Shared.DeckStars)
	local cases={}
	local function env(name,default)local ok,v=pcall(function()return os.getenv(name)end);return tonumber(ok and v)or default end
	local SEEDS,EXPERT=env("AIM_SEEDS",30),env("EXPERT_SEEDS",6)
	-- AIM_GOALS=1: Medium deals the "Aim pays" goals (FieldObjectives options.aim). AIM_HEAT=medium: one heat only.
	local AIM=true -- the beta deals Medium's aim goals (FeatureFlags.DeckAimGoals); set false for today's live goals
	local ONLY=(function()local ok,v=pcall(function()return os.getenv("AIM_HEAT")end);return ok and v or nil end)()
	local STEPS=Sim.AimSteps
	local FIXED=Config.FixedStep
	-- Each aim index's free flight from the spawn (x at each height), for a cheap aimAt.
	local paths={}
	for index=0,STEPS do
		local vx,vy=Sim.launchVelocity(index)
		local p,v=Config.launchPosition(),Vector2.new(vx,vy)
		local pts={}
		for _=1,400 do
			p,v=Config.advanceFlight(p,v,FIXED)
			table.insert(pts,p)
			if p.Y<0 then break end
		end
		paths[index]=pts
	end
	local function xAt(index,y)
		for _,p in ipairs(paths[index])do if p.Y<=y then return p.X end end
		return paths[index][#paths[index]].X
	end
	local function aimAt(x,y)
		local best,dist=math.floor(STEPS/2),math.huge
		for index=0,STEPS,2 do
			local d=math.abs(xAt(index,y)-x)
			if d<dist then best,dist=index,d end
		end
		return best
	end
	local function lowestX(board,lo,hi)
		lo,hi=lo or -Config.Width/2+.8,hi or Config.Width/2-.8
		local bestX,bestTop=(lo+hi)/2,math.huge
		for i=0,8 do
			local x=lo+(hi-lo)*i/8
			local top=0
			for _,egg in ipairs(board.eggs)do
				if math.abs(egg.x-x)<egg.radius+.4 then top=math.max(top,egg.y+egg.radius)end
			end
			if top<bestTop then bestX,bestTop=x,top end
		end
		return bestX,bestTop
	end
	local function carefulAim(host,rng)
		local board=host.board
		local goal=host.goals[host.stage+1]
		local tier=Sim.nextTier(board)
		local lo,hi=nil,nil
		if goal and goal.kind=="merge"then lo,hi=goal.zoneMin,goal.zoneMax end
		local function inZone(x)return(not lo or x>=lo)and(not hi or x<=hi)end
		local target
		for _,egg in ipairs(board.eggs)do
			if egg.tier==tier and inZone(egg.x)and(not target or egg.y>target.y)then target=egg end
		end
		local x,y
		if target then x,y=target.x,target.y+target.radius
		else
			x,y=lowestX(board,if lo then math.max(lo,-Config.Width/2+.8)else nil,if hi then math.min(hi,Config.Width/2-.8)else nil)
			y=y+Config.Tiers[tier].radius
		end
		local aim=aimAt(x,y)+rng:NextInteger(-8,8) -- a kid's hand: about 2% of the aim range
		return math.clamp(aim,0,STEPS)
	end
	local function score(h)
		if h.outcome and not h.outcome.success then return -1e6 end
		local top=0
		for _,egg in ipairs(h.board.eggs)do top=math.max(top,egg.y+egg.radius)end
		return h.stage*1000+h.progress*300+h.merges*5-math.max(0,top-(h.overflowY-2))*80-top*2+(if h.outcome and h.outcome.success then 5000 else 0)
	end
	local function expertAim(host,rng)
		local options={carefulAim(host,rng)}
		for i=0,7 do table.insert(options,math.floor(STEPS*(i+.5)/8))end
		local best,bestScore=options[1],-math.huge
		for _,aim in ipairs(options)do
			local h=RoundSim.restore(RoundSim.snapshot(host))
			local ok=RoundSim.apply(h,{n=h.lastN+1,tick=h.board.tick,kind="drop",aim=aim})
			if ok then
				for _=1,150 do if h.over then break end;RoundSim.step(h)end
				local s=score(h)
				if s>bestScore then best,bestScore=aim,s end
			end
		end
		return best
	end
	local function run(spec,policy,rng)
		local host=assert(RoundSim.new(spec))
		local turn=0
		local direct,watchId,watchTouched=0,nil,false
		for _=1,RoundSim.MaxTicks do
			if host.over then break end
			local board=host.board
			local tick=board.tick
			if host.phase=="Playing"and board.drops<host.budget and Sim.canDrop(board)
				and(not host.lastDropTick or tick-host.lastDropTick>=host.intervalTicks)then
				turn+=1
				local aim
				if policy=="random"then aim=rng:NextInteger(0,STEPS)
				elseif policy=="center"then aim=math.floor(STEPS/2)
				elseif policy=="sides"then aim=if turn%2==0 then 0 else STEPS
				elseif policy=="careful"then aim=carefulAim(host,rng)
				else aim=expertAim(host,rng)end
				RoundSim.apply(host,{n=host.lastN+1,tick=tick,kind="drop",aim=aim})
			end
			-- Direct hits as ClientBoardMirror counts them: the falling ball untouched (no contact, wall or mark) before
			-- the step, no impact on it during the step, and a merge that takes it.
			local board=host.board
			local fid=board.fallingId
			if fid~=watchId then watchId,watchTouched=fid,false end
			if fid and not watchTouched then
				for _,egg in ipairs(board.eggs)do
					if egg.id==fid then
						if egg.hasContact or egg.mark~=nil or math.abs(egg.x)+egg.radius>=Config.Width/2-1e-3 then watchTouched=true end
						break
					end
				end
			end
			local impacts={}
			local events=RoundSim.step(host,impacts)
			if fid and not watchTouched and impacts[fid]then watchTouched=true end
			if events and fid and not watchTouched then
				for _,m in ipairs(events.merges)do
					if m.firstId==fid or m.secondId==fid then direct+=1;watchTouched=true;break end
				end
			end
		end
		local r=RoundSim.result(host)
		r.directHits=direct
		return r
	end
	local lines={}
	local function pct(list,p)
		if #list==0 then return 0 end
		table.sort(list)
		return list[math.clamp(math.ceil(#list*p),1,#list)]
	end
	-- "daily" = Medium rules with 36 drops (Fable DECK-V2-DESIGN C), for the tier V and line numbers.
	-- "hardaim" = Hard dealing the aim goals plus its third (FieldObjectives options.aimHard; FeatureFlags.DeckHardAim).
	-- (os.getenv is not available to the offline runner, so modes are listed here, not read from the environment.)
	for _,mode in ipairs(if ONLY then {ONLY} else {"easy","easyaim","medium","hard","hardaim","daily"})do
		local heat=if mode=="daily"then "medium"elseif mode=="hardaim"then "hard"elseif mode=="easyaim"then "easy"else mode
		for _,policy in ipairs({"random","center","sides","careful","expert"})do
			local seeds=if policy=="expert"then EXPERT else SEEDS
			local wins,tidy,stars,total,overflow,fives=0,0,0,0,0,0
			local winScores,allScores,heights,directs,chains,clearRounds={},{},{},{},{},0
			local sharpN,threeN,v2Stars=0,0,0
			local byTemplate={}
			for _,id in ipairs(Objectives.Order)do
				local w=0
				for seed=1,seeds do
					local descriptor=Objectives.create(id,seed*7919%2147483646+1,heat,{aim=AIM,aimHard=mode=="hardaim",aimEasy=mode=="easyaim"})
					local spec=RoundSim.fieldSpec("Springy",0,descriptor,heat,false)
					if mode=="daily"then
						spec.budget=36
						local queue,starsQ=RoundSim.plan(seed*7919%2147483646+1,require(Shared.BoardConfig).heat(heat).bag,heat,false)
						while #queue<36 do for i=1,#queue do if #queue>=36 then break end;table.insert(queue,queue[i]);table.insert(starsQ,false)end end
						spec.queue,spec.stars=queue,starsQ
					end
					local r=run(spec,policy,Random.new(seed))
					total+=1
					table.insert(allScores,r.score);table.insert(heights,r.maxHeight or 0)
					if r.success then wins+=1;w+=1;stars+=Payout.roundStars(r.reward,heat);table.insert(winScores,r.score)end
					if r.tidy then tidy+=1 end
					if r.reason=="Overflow"then overflow+=1 end
					if(r.maxTier or 0)>=5 then fives+=1 end
					table.insert(directs,r.directHits or 0);table.insert(chains,r.peakChain or 0)
					if(r.clears or 0)>0 then clearRounds+=1 end
					local e=DeckStars.evaluate({heat=heat,success=r.success,tidy=r.tidy,score=r.score,clears=r.clears})
					if e.sharp then sharpN+=1 end
					if e.stars==3 then threeN+=1 end
					v2Stars+=Payout.roundStars(e.reward,heat)
				end
				table.insert(byTemplate,id.."="..w.."/"..seeds)
			end
			table.insert(lines,string.format("%s %-7s win %3d%%  stars/round %.1f  tidy %3d%%  (%d rounds) | %s",mode,policy,
				math.floor(wins/total*100+.5),stars/total,math.floor(tidy/total*100+.5),total,table.concat(byTemplate," ")))
			table.insert(lines,string.format("%s %-7s   score win p25/p50/p65/p90 %d/%d/%d/%d  all p50 %d  tierV %d%%  overflow %d%%  height p50/p90 %.1f/%.1f",
				mode,policy,pct(winScores,.25),pct(winScores,.5),pct(winScores,.65),pct(winScores,.9),pct(allScores,.5),
				math.floor(fives/total*100+.5),math.floor(overflow/total*100+.5),pct(heights,.5),pct(heights,.9)))
			table.insert(lines,string.format("%s %-7s   direct p25/p50/p75/p90 %d/%d/%d/%d  peakChain p50/p90 %d/%d  clear(V+V) %d%%",
				mode,policy,pct(directs,.25),pct(directs,.5),pct(directs,.75),pct(directs,.9),pct(chains,.5),pct(chains,.9),
				math.floor(clearRounds/total*100+.5)))
			table.insert(lines,string.format("%s %-7s   v2 stamps: sharp %d%% of rounds  three %d%%  stars/round v2 %.1f (today %.1f)",
				mode,policy,math.floor(sharpN/total*100+.5),math.floor(threeN/total*100+.5),v2Stars/total,stars/total))
		end
	end
	for _,line in ipairs(lines)do print("AIM "..line);table.insert(cases,line)end
	return {passed=#cases,cases=cases}
end
