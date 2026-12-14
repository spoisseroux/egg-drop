-- "Beat Sam" (retention slice 7, SLICE7-PLAN 7.4, Fable's calls 4, architect review 7.7; Onboard `dailybeat`). Client
-- only: one line under the Daily button, read from the friends board the server already publishes (the board's
-- DailyFriends attribute, JSON {n, s, u}, fetched by the existing `dailyFriends` action). No new event name: a Daily
-- started while the line showed is DeckRoundStart field 3 "beat" (src/server/DeckEvents.lua).
-- Pure; DifficultyPicker draws it.
local Beat={}
Beat.NameMax=12   -- a longer name is cut with "…" so the score is never pushed off a phone
Beat.Window=2     -- s after the picker opens: a later answer is skipped for this open (the picker never jumps)

-- The friend to beat: the lowest friend score above mine; with no score of mine today, the top friend. Nil with no
-- friend score, or when I am already top (Fable: nothing in slice 7). `myBest` defaults to my row in the list.
-- -> {name, score, id} or nil.
function Beat.line(list,myId,myBest)
	if type(list)~="table"then return nil end
	local mine=if type(myBest)=="number"and myBest>0 then myBest else nil
	if mine==nil then
		for _,e in ipairs(list)do
			if type(e)=="table"and e.u==myId and type(e.s)=="number"and e.s>0 then mine=e.s end
		end
	end
	local best
	for _,e in ipairs(list)do
		if type(e)=="table"and e.u~=myId and type(e.s)=="number"and e.s==e.s and e.s>0 and type(e.n)=="string"and e.n~=""then
			if mine==nil then
				if not best or e.s>best.s or(e.s==best.s and(tonumber(e.u)or 0)<(tonumber(best.u)or 0))then best=e end
			elseif e.s>mine then
				if not best or e.s<best.s or(e.s==best.s and(tonumber(e.u)or 0)<(tonumber(best.u)or 0))then best=e end
			end
		end
	end
	return if best then {name=best.n,score=math.floor(best.s),id=best.u}else nil
end
-- "1950" -> "1,950".
function Beat.thousands(n)
	local text=tostring(math.floor(math.max(0,tonumber(n)or 0)))
	local out=text
	while true do
		local nextOut,count=string.gsub(out,"^(%d+)(%d%d%d)","%1,%2")
		out=nextOut
		if count==0 then break end
	end
	return out
end
-- A name cut to NameMax characters (UTF-8 aware) with "…".
function Beat.shortName(name)
	if type(name)~="string"then return ""end
	local ok,len=pcall(utf8.len,name)
	if not ok or not len or len<=Beat.NameMax then return name end
	local cut=utf8.offset(name,Beat.NameMax+1)
	return string.sub(name,1,(cut or Beat.NameMax+1)-1).."…"
end
-- The line's words ("Beat Sam: 1,950"), or nil.
function Beat.text(line)
	if type(line)~="table"then return nil end
	return require(game:GetService("ReplicatedStorage").Shared.UICopy).get("daily.beat",{name=Beat.shortName(line.name),score=Beat.thousands(line.score)})
end
return Beat
