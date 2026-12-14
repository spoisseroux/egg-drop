-- Deck round analytics (2026-12-02, Spencer: "lets ddo all this": tune the merge game on real players, not bots).
-- Live had only a bare RoundWon / RoundLost per saved round (artifacts/deck-live-data-2026-12-02/FINDINGS.md), so the
-- deck could not be tuned from real play. These are the round's own events, fired by the server at the moment they
-- happen (not after the Stars save, so an abandoned or unsaved round still counts). Pure: each builder returns
-- {name, value, fields} (at most three short, low-cardinality string fields; EconomyAnalytics.event sends them).
--   DeckRoundStart  value: round number this session  fields: heat | layout | guided / chosen / beat (retention slice 7: a
--                   Daily chosen while the picker showed "Beat {name}"; dashboards that sum `chosen` add it)
--   DeckRoundEnd    value: score                      fields: heat | layout | win_tidy / win / overflow / incomplete
--   DeckRoundStats  value: peak chain                 fields: t1-t5 (biggest ball) | g<goals>c<clears, 3+> | drops bucket
--   DeckRoundQuit   value: drops so far               fields: heat | layout | restart / left
--   DeckStars       value: stamps 0-3 (deck v2)   fields: heat | layout | sharp / plain
--   DeckSessionEnd  value: rounds finished            fields: last outcome or none | last heat or none | rounds bucket
-- `layout` is the goal layout id with ":aim" for Medium's aim goals (FieldObjectives variant), so a change of goals
-- reads as its own row. RoundWon / RoundLost stay as they are (history stays comparable).
local Events={}

local function heatOf(value)return if value=="easy"or value=="medium"or value=="hard"then value else "medium"end
function Events.layout(templateId,variant)
	local id=if type(templateId)=="string"and templateId~=""then string.sub(templateId,1,24)else "unknown"
	return if variant=="aim"then id..":aim"elseif variant=="aimEasy"then id..":easyaim"else id
end
function Events.dropsBucket(drops)
	drops=tonumber(drops)or 0
	if drops>=24 then return "24+"elseif drops>=19 then return "19-23"elseif drops>=13 then return "13-18"elseif drops>=7 then return "7-12"end
	return "1-6"
end
function Events.roundsBucket(rounds)
	rounds=tonumber(rounds)or 0
	if rounds<=0 then return "0"elseif rounds==1 then return "1"elseif rounds==2 then return "2"elseif rounds<=5 then return "3-5"
	elseif rounds<=10 then return "6-10"end
	return "11+"
end
-- The round's end as one word: a win (tidy or not), an overflow, or the drops ran out.
function Events.outcome(success,tidy,reason)
	if success then return if tidy then "win_tidy"else "win"end
	return if reason=="Overflow"then "overflow"else "incomplete"
end

-- info: {heat, templateId, variant, guided (bool), beat (bool, slice 7), round (this session's round number)}
function Events.start(info)
	return {name="DeckRoundStart",value=math.max(1,math.floor(tonumber(info.round)or 1)),
		fields={heatOf(info.heat),Events.layout(info.templateId,info.variant),if info.guided then "guided"elseif info.beat then "beat"else "chosen"}}
end
-- s: settleReward's summary plus variant, tidy (bool), reason (FieldRun outcome reason).
function Events.finish(s)
	local layout=Events.layout(s.templateId,s.variant)
	local tier=math.clamp(math.floor(tonumber(s.maxTier)or 0),0,5)
	local clears=math.clamp(math.floor(tonumber(s.clears)or 0),0,3)
	return {
		{name="DeckRoundEnd",value=math.max(0,math.floor(tonumber(s.score)or 0)),
			fields={heatOf(s.heat),layout,Events.outcome(s.success==true,s.tidy==true,s.reason)}},
		{name="DeckRoundStats",value=math.max(0,math.floor(tonumber(s.chain)or 0)),
			fields={"t"..tier,"g"..math.clamp(math.floor(tonumber(s.goalsMet)or 0),0,3).."c"..(if clears>=3 then "3+"else tostring(clears)),
				Events.dropsBucket(s.drops)}},
	}
end
-- A round with at least one drop left without an end: cause "restart" (a new round) or "left" (the player left).
function Events.quit(info,cause)
	return {name="DeckRoundQuit",value=math.max(0,math.floor(tonumber(info.drops)or 0)),
		fields={heatOf(info.heat),Events.layout(info.templateId,info.variant),if cause=="left"then "left"else "restart"}}
end
function Events.sessionEnd(rounds,lastOutcome,lastHeat)
	return {name="DeckSessionEnd",value=math.max(0,math.floor(tonumber(rounds)or 0)),
		fields={if type(lastOutcome)=="string"then lastOutcome else "none",if type(lastHeat)=="string"then heatOf(lastHeat)else "none",
			Events.roundsBucket(rounds)}}
end

-- Board-side bookkeeping (the server's board table), so each round logs start once, end or quit once.
-- started(board, info): the round's first drop. ended(board, summary): the round settled. abandoned(board, cause):
-- a reset or a leave while a started round had not ended. Each returns the events to send (a list, maybe empty).
function Events.started(board,info)
	if type(board)~="table"then return {}end
	board.deckSessionRounds=(board.deckSessionRounds or 0)+1
	info.round=board.deckSessionRounds
	board.deckRound={heat=info.heat,templateId=info.templateId,variant=info.variant,ended=false}
	return {Events.start(info)}
end
function Events.ended(board,summary)
	local round=type(board)=="table"and board.deckRound
	if not round or round.ended then return {}end
	round.ended=true
	board.deckFinished=(board.deckFinished or 0)+1
	board.deckLastOutcome=Events.outcome(summary.success==true,summary.tidy==true,summary.reason)
	board.deckLastHeat=summary.heat
	local list=Events.finish(summary)
	-- Deck v2 stars: the round's stamps as their own event (DeckRoundEnd is at Roblox's three-field limit).
	if type(summary.stars)=="number"then
		table.insert(list,{name="DeckStars",value=math.clamp(math.floor(summary.stars),0,3),
			fields={heatOf(summary.heat),Events.layout(summary.templateId,summary.variant),if summary.sharp then "sharp"else "plain"}})
	end
	return list
end
function Events.abandoned(board,drops,cause)
	local round=type(board)=="table"and board.deckRound
	board.deckRound=nil
	if not round or round.ended or(tonumber(drops)or 0)<1 then return {}end
	if cause=="left"then board.deckLastOutcome="quit"end
	return {Events.quit({heat=round.heat,templateId=round.templateId,variant=round.variant,drops=drops},cause)}
end

return table.freeze(Events)
