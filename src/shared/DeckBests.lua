-- Deck v2 personal bests (2026-12-02, Spencer: "lets ddo all this": "little to chase"; Fable DECK-V2-DESIGN B): the best
-- score and the most stamps per goal layout, heat and goal variant, kept in the player's profile (PlayerProgress), written
-- only from a settled round (the server's verified score and stamps). Score and stamps are separate bests (a round can
-- beat one and not the other). Pure.
--   key "lantern_chain|medium|aim" (variant "base" when none)  entry {s = score, t = stamps 0-3}
local Bests={}
Bests.MaxKeys=72 -- 6 layouts x 3 heats x 2 variants x 2 (room for the Daily)
Bests.MaxScore=1000000
local function int(n,max)return type(n)=="number"and n==n and n>=0 and n<=max and n%1==0 end

function Bests.key(templateId,heat,variant)
	if type(templateId)~="string"or templateId==""or #templateId>24 then return nil end
	if heat~="easy"and heat~="medium"and heat~="hard"and heat~="daily"then return nil end
	-- 2026-12-03: Easy's aim goals (variant "aimEasy") keep their own best ("easyaim"), apart from the old Easy goals
	return templateId.."|"..heat.."|"..(if variant=="aim"then "aim"elseif variant=="aimEasy"or variant=="easyaim"then "easyaim"else "base")
end
local function validKey(k)
	if type(k)~="string"or #k>40 then return false end
	local t,h,v=string.match(k,"^([%w_]+)|(%a+)|(%a+)$")
	return t~=nil and Bests.key(t,h,v)==k
end
function Bests.entry(e)
	if type(e)~="table"then return nil end
	local s=if int(e.s,Bests.MaxScore)then e.s else 0
	local t=if int(e.t,3)then e.t else 0
	if s==0 and t==0 then return nil end
	return {s=s,t=t}
end
-- A stored table, cleaned: valid keys and entries only, at most MaxKeys (extra keys dropped deterministically).
function Bests.decode(value)
	local out,n={},0
	if type(value)~="table"then return out end
	local keys={}
	for k in pairs(value)do if validKey(k)then table.insert(keys,k)end end
	table.sort(keys)
	for _,k in ipairs(keys)do
		local e=Bests.entry(value[k])
		if e and n<Bests.MaxKeys then out[k]=e;n+=1 end
	end
	return out
end
-- The per-key maximum of two best tables (score and stamps each their own max). Never lowers anything.
function Bests.merge(a,b)
	local out=Bests.decode(a)
	for k,e in pairs(Bests.decode(b))do
		local cur=out[k]
		if cur then out[k]={s=math.max(cur.s,e.s),t=math.max(cur.t,e.t)}
		else
			local n=0;for _ in pairs(out)do n+=1 end
			if n<Bests.MaxKeys then out[k]=e end
		end
	end
	return out
end
-- A settled round against its previous best: {score = new best score?, stars = new best stamps?, first = no best yet}.
-- `beatScore` only when a previous score existed and is beaten (a first score is "saved", not "new best").
function Bests.compare(prev,score,stars)
	prev=Bests.entry(prev)
	score=if int(score,Bests.MaxScore)then score else 0
	stars=if int(stars,3)then stars else 0
	local first=prev==nil
	local beatScore=not first and score>prev.s
	local beatStars=not first and stars>prev.t
	return {first=first,beatScore=beatScore,beatStars=beatStars,
		best={s=math.max(score,prev and prev.s or 0),t=math.max(stars,prev and prev.t or 0)},
		previous=prev}
end
-- "s,t" for a board attribute (the best before this round), or "" for none; and back.
function Bests.encode(e)e=Bests.entry(e);return if e then e.s..","..e.t else ""end
function Bests.decodeAttr(text)
	if type(text)~="string"then return nil end
	local s,t=string.match(text,"^(%d+),([0-3])$")
	if not s then return nil end
	return Bests.entry({s=tonumber(s),t=tonumber(t)})
end
return table.freeze(Bests)
