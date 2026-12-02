-- Deck v2 learn moments (Fable DECK-V2-LEARN, artifacts/qa-2026-12-03-beta77; FeatureFlags.DeckLearn). The rules only:
-- when each of the four one-time moments shows and when it stops. Pure (no Instances); the results card
-- (DeckResultsInPlace), the Goals card (DeckScreen), the picker (DifficultyPicker) and the deck callout (AeroJuice, from
-- init.client) draw them. Never a tutorial: nothing here blocks input or pauses anything.
--  1 Stars explainer: once ever (coach bit starsLearn), on the first rated win's results card (not a Daily round, whose
--    foot holds Today's board chip): the foot box walks Goals, Tidy, Sharp with a ring, then "All 3 pay N ★". The bit is
--    sent when beat 4 shows; closing the card earlier plays it again on the next rated win.
--  2 Easy's aim goals: a save's first three aim rounds (variant "aimEasy" with stats.rounds 5, 6, 7 when the round
--    starts). Round 1 of them: a line on the Goals card and the "Aim your drops!" callout; 2 and 3: the callout only. A
--    lost one whose missed goal names a spot: the foot note. No bit (derived from the save's rounds).
--  3 The Daily opens: the results card of the round that takes stats.rounds to 5 says so; the picker's Daily button wears
--    a NEW! sticker and the goal box says what the Daily is, until a Daily is finished (snapshot dailyPlayed).
--  4 JACKPOT: the first V in a round where a jackpot can happen (not Easy, not Welcome) plays three beats once ever (coach
--    bit jackpotLearn, sent at beat 3, or when a real jackpot comes first).
local Shared=game:GetService("ReplicatedStorage").Shared
local Coach=require(Shared.CoachMarks)
local Learn={}

-- The switch (FeatureFlags.DeckLearn); `flags` lets a spec pass its own table.
function Learn.on(flags)
	flags=flags or require(Shared.FeatureFlags)
	return type(flags)=="table"and flags.DeckLearn==true
end

-- ── 1. Stars explainer ─────────────────────────────────────────────────────────────────────────────────────────────
Learn.StarsDelay=.6 -- seconds after the count "+N ★" lands
Learn.StarsBeat=1.3 -- beats 1 to 3, each
Learn.StarsRingCue="deck_tidy_relight";Learn.StarsRingVolume=.25
-- ctx: {on, mask (coach mask), rated (a won round with its stamps), pending, dailyRound}
function Learn.starsWanted(ctx)
	ctx=ctx or {}
	return ctx.on==true and ctx.rated==true and ctx.pending~=true and ctx.dailyRound~=true and not Coach.has(ctx.mask,"starsLearn")
end
-- The beat at `t` seconds since the count landed: 0 (waiting), 1 to 3 (the ring on that slot), 4 (all three, stays).
function Learn.starsBeat(t)
	if type(t)~="number"or t<Learn.StarsDelay then return 0 end
	return math.min(4,1+math.floor((t-Learn.StarsDelay)/Learn.StarsBeat))
end
-- The foot line's copy key for a beat (heat: the round's heat key); nil for beat 0.
function Learn.starsKey(beat,heat)
	if beat==1 then return "deck.learn.stars.goals"end
	if beat==2 then return "deck.learn.stars.tidy"end
	if beat==3 then return if heat=="hard"then "deck.learn.stars.sharpHard"else "deck.learn.stars.sharp"end
	if beat==4 then return "deck.learn.stars.all"end
	return nil
end
-- This heat's three-star pay (the top of HeatPays' range, the number the picker's "Perfect round pays" uses).
function Learn.topPay(pays,heat)
	local pair=type(pays)=="table"and pays[heat or "medium"]
	return if type(pair)=="table"and type(pair[2])=="number"then pair[2]else nil
end

-- ── 2. Easy's aim goals ────────────────────────────────────────────────────────────────────────────────────────────
Learn.AimFrom=5 -- FieldObjectives.EasyAimAfter: the first aim round starts with 5 rounds played
Learn.AimRounds=3
-- Which of the save's first aim rounds this is (1 to 3), or nil. rounds: stats.rounds when the round started.
function Learn.aimRound(rounds,variant)
	if variant~="aimEasy"or type(rounds)~="number"then return nil end
	local index=rounds-Learn.AimFrom+1
	return if index>=1 and index<=Learn.AimRounds then index else nil
end
-- The Goals card's extra line: aim round 1 only.
function Learn.aimCard(on,rounds,variant)return on==true and Learn.aimRound(rounds,variant)==1 end
-- The "Aim your drops!" callout when the first ball is ready: aim rounds 1 to 3, before the first drop, once a round.
function Learn.aimCallout(on,rounds,variant,drops,shownFor,sequence)
	return on==true and Learn.aimRound(rounds,variant)~=nil and(drops or 0)==0 and shownFor~=sequence
end
-- The miss note: one of those rounds lost, and the goal it stopped on names a spot (left, right, centre).
-- goals: the round's goals (each with zone.kind); stage: how many were done. ctx.roundsStart: stats.rounds at the start.
function Learn.missedPlaced(goals,stage)
	local goal=type(goals)=="table"and goals[(tonumber(stage)or 0)+1]
	local zone=type(goal)=="table"and type(goal.zone)=="table"and goal.zone.kind
	return zone=="left"or zone=="right"or zone=="center"
end
function Learn.aimMiss(ctx)
	ctx=ctx or {}
	return ctx.on==true and ctx.pending~=true and ctx.outcome~="clear"and Learn.aimRound(ctx.roundsStart,ctx.variant)~=nil
		and Learn.missedPlaced(ctx.goals,ctx.stage)
end

-- ── 3. The Daily opens ─────────────────────────────────────────────────────────────────────────────────────────────
Learn.DailyAt=5 -- DeckDaily.UnlockRounds
-- The results card of the round that took stats.rounds to 5 (started at 4, saved at 5). started may be nil (unknown):
-- then the saved count alone decides.
function Learn.dailyOpen(ctx)
	ctx=ctx or {}
	return ctx.on==true and ctx.daily==true and ctx.pending~=true and ctx.roundsNow==Learn.DailyAt
		and(ctx.roundsStart==nil or ctx.roundsStart==Learn.DailyAt-1)
end
-- The picker's NEW! sticker: the Daily is open and no Daily was ever finished (dailyPlayed; nil = unknown, no sticker).
function Learn.dailySticker(on,unlocked,dailyPlayed)
	return on==true and unlocked==true and dailyPlayed==false
end
-- The goal box's line: with the sticker, until another heat card was tapped this visit.
function Learn.dailyLine(on,unlocked,dailyPlayed,heatTapped)
	return Learn.dailySticker(on,unlocked,dailyPlayed)and heatTapped~=true
end
Learn.Sticker=table.freeze({w=40,h=18,overlap=6,rotation=-8,text=13,pulses=3,pulse=1.1})

-- ── 4. JACKPOT ─────────────────────────────────────────────────────────────────────────────────────────────────────
-- ctx: {on, mask, heat (the board's heat), welcome, seen (taught this session)}
function Learn.jackpotWanted(ctx)
	ctx=ctx or {}
	return ctx.on==true and ctx.heat~="easy"and ctx.welcome~=true and ctx.seen~=true and not Coach.has(ctx.mask,"jackpotLearn")
end
-- The beats: text key, hold seconds, the callout options. Beat 1 is today's "Big one!" with its own cue.
Learn.JackpotBeats=table.freeze({
	table.freeze({key="deck.tension.bigOne",hold=.9,tier=5,cue="deck_big_one",pitch=1,volume=.38}),
	table.freeze({key="deck.tension.another",hold=1.1,tier=5,cue="deck_tidy_relight",pitch=1,volume=.30}),
	table.freeze({key="deck.learn.jackpot.two",hold=1.4,tier=5,big=true,cue="deck_tidy_relight",pitch=1.12,volume=.30}),
})
-- When each beat starts (seconds after beat 1) and the whole run.
function Learn.jackpotAt(beat)
	local at=0
	for i=1,math.clamp(beat,1,#Learn.JackpotBeats)-1 do at+=Learn.JackpotBeats[i].hold end
	return at
end
function Learn.jackpotLength()return Learn.jackpotAt(#Learn.JackpotBeats)+Learn.JackpotBeats[#Learn.JackpotBeats].hold end

-- ── The results card: one learn note at a time ─────────────────────────────────────────────────────────────────────
-- Order (DECK-V2-LEARN house rules): the Stars explainer, then "Daily is open", then the aim miss note. -> "stars",
-- "daily", "aim" or nil. ctx carries every input above.
function Learn.resultsPick(ctx)
	ctx=ctx or {}
	if Learn.starsWanted(ctx)then return "stars"end
	if Learn.dailyOpen(ctx)then return "daily"end
	if Learn.aimMiss(ctx)then return "aim"end
	return nil
end

return table.freeze(Learn)
