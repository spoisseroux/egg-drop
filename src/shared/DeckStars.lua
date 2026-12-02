-- Deck v2 star rating (2026-12-02, Spencer: "lets ddo all this"; Fable, artifacts/deck-difficulty-2026-12-02/
-- DECK-V2-DESIGN.md section A, revised against the bot bench). A won round earns up to three stamps:
--   Goals  every goal met, no overflow (today's win)
--   Tidy   the pile at or under the heat's tidy line at the end (today's +2)
--   Sharp  the skill stamp, per heat: Easy a score of 1200; Medium 1100 or a V+V clear; Hard a V+V clear AND 1300
-- (bench 2026-12-02, scripts/DeckAimBench.spec.lua: Sharp of all rounds, random / walls / careful / expert: Easy 4/3/28/53%,
-- Medium 8/3/31/33%, Hard 11/14/22/64%; a clear alone on Hard gave spam 29-33%, so Hard needs both)
-- A lost round earns none. Pay is the same shape as today plus the Sharp stamp: 6 +2 tidy +2 sharp (the heat
-- multiplier, passes and Supporter apply on top, as today). Pure; the server settles it from the round's verified
-- values (FeatureFlags.DeckStars); the client shows the same numbers.
local Stars={}
Stars.Base,Stars.TidyBonus,Stars.SharpBonus=6,2,2
Stars.MaxReward=Stars.Base+Stars.TidyBonus+Stars.SharpBonus
-- score: the Sharp score (nil = none); clear: a V+V clear earns Sharp; both: the clear AND the score are needed.
Stars.Sharp=table.freeze({
	easy=table.freeze({score=1200,clear=false}),
	medium=table.freeze({score=1100,clear=true}),
	hard=table.freeze({score=1300,clear=true,both=true}),
	-- the Daily's 36 drops reach Medium's 1100 too easily (bench: random 71%): its own score (careful p65 2060, random p90 2200)
	daily=table.freeze({score=2200,clear=false}),
})
local function heatOf(heat)return if Stars.Sharp[heat]then heat else "medium"end
local function count(n)return if type(n)=="number"and n==n and n>=0 and n<1e9 then math.floor(n)else 0 end

function Stars.sharp(heat,score,clears)
	local rule=Stars.Sharp[heatOf(heat)]
	local byScore=rule.score~=nil and count(score)>=rule.score
	local byClear=rule.clear==true and count(clears)>=1
	if rule.both then return byScore and byClear end
	return byScore or byClear
end
-- r: {heat, success, tidy, score, clears} -> {goals, tidy, sharp, stars, reward}
function Stars.evaluate(r)
	local won=type(r)=="table"and r.success==true
	if not won then return {goals=false,tidy=false,sharp=false,stars=0,reward=0}end
	local tidy=r.tidy==true
	local sharp=Stars.sharp(if r.daily==true then "daily"else r.heat,r.score,r.clears)
	return {goals=true,tidy=tidy,sharp=sharp,stars=1+(if tidy then 1 else 0)+(if sharp then 1 else 0),
		reward=Stars.Base+(if tidy then Stars.TidyBonus else 0)+(if sharp then Stars.SharpBonus else 0)}
end
-- The stamps as a short attribute ("1,1,0" = goals, tidy, sharp) and back.
function Stars.encode(e)
	return(if e.goals then "1"else "0")..","..(if e.tidy then "1"else "0")..","..(if e.sharp then "1"else "0")
end
function Stars.decode(text)
	if type(text)~="string"then return nil end
	local g,t,s=string.match(text,"^([01]),([01]),([01])$")
	if not g then return nil end
	local e={goals=g=="1",tidy=t=="1",sharp=s=="1"}
	if not e.goals then e.tidy,e.sharp=false,false end
	e.stars=if e.goals then 1+(if e.tidy then 1 else 0)+(if e.sharp then 1 else 0)else 0
	return e
end
-- What the nearest missed stamp needs (for the card's hint line): "tidy", "sharp" or nil (all three, or a loss).
function Stars.nextMissing(e,heat)
	if type(e)~="table"or not e.goals then return nil end
	if not e.tidy then return "tidy"end
	if not e.sharp then return "sharp"end
	return nil
end
function Stars.sharpScore(heat)return Stars.Sharp[heatOf(heat)].score end
function Stars.sharpByClear(heat)return Stars.Sharp[heatOf(heat)].clear==true end
return table.freeze(Stars)
