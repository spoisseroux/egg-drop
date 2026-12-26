-- A simpler start (artifacts/pals-2026-12-26/PLAN.md Part 2 and its architect review; Onboard `unlocks`): the side systems
-- a new player does not see until they have played a little. Shared and pure (no switch is read here): the client asks it
-- through UnlockClient, the server only for the existing-player bit and the snapshot's `unlocksAll`.
--
-- score = saved rounds + 3 x stamps, both in the snapshot, both only ever going up:
--   quests 7   the Quests tile, chips and toast
--   park   11  the Things to do tile, the Pet Park
--   looks  15  the Paint Egg, Customize, Dress up
--   style  19  the Deck style tile and station, the Deck Egg
--   finds  22  Garden finds
--   dash   25  the Garden Dash
--   book   28  the Collection book
--   stats  31  Stats, Snacks, Names, the Stat Egg and the Names Egg
-- Never listed (open from minute one): the deck and its Daily, the nest, Settings, Hatch eggs with the Pal, Outfit and Toy
-- Eggs, Companions with Pets, Wardrobe and Toys. An id or egg this file does not know is open.
--
-- Presentation only: hidden, never a locked tile, and the server refuses nothing. It fails open: with the switch off, no
-- snapshot, or a snapshot without `unlocksAll` (an older server), everything is open.
-- Opens early when OWED (something waits there) or USED (the player has been there, or owns something from there).
--   ctx = {on = the switch, order3 = Onboard.order3On(), stampCard = Onboard.stampCardOn()}
local Coach=require(script.Parent.CoachMarks)
local Teach=require(script.Parent.TeachMarks)
local Unlocks={}
Unlocks.Order=table.freeze({"quests","park","looks","style","finds","dash","book","stats"})
Unlocks.At=table.freeze({quests=7,park=11,looks=15,style=19,finds=22,dash=25,book=28,stats=31})
Unlocks.StampScore=3
-- Which side system each egg tile belongs to (EggHatchView's tile ids; `look` is the old Paint Egg). Never here: `pal`, the
-- headline of the first session (on the list whenever the snapshot has rack.pal), `outfit` and `toy`.
Unlocks.Eggs=table.freeze({paint="looks",look="looks",deck="style",stat="stats",name="stats"})
-- A save that owns a pet and was last written by a build before this one keeps everything (the `allOpen` teach bit, set at
-- load). A literal on purpose: raising HatchProgress.Build for a later build must not open a new player's garden. The
-- publish that first turns the switch on for live must raise both to that day.
Unlocks.SinceBuild=20261226
-- A second stamp is a second day: Quests holds the stamp card, so it is open from then on.
Unlocks.QuestStamps=2

local function tableOf(value)return if type(value)=="table"then value else{}end
local function count(value)return if type(value)=="number"and value==value and value>0 then value else 0 end
local function anyTrue(map)
	for _,on in pairs(tableOf(map))do if on==true then return true end end
	return false
end
local function anyCount(map)
	for _,n in pairs(tableOf(map))do if count(n)>0 then return true end end
	return false
end
-- A quest waits to be claimed (QuestState.public: a daily or weekly row, or the weekly bonus).
local function questReady(state)
	local quests=tableOf(state.quests)
	for _,scope in ipairs({"daily","weekly"})do for _,row in ipairs(tableOf(quests[scope]))do
		if type(row)=="table"and row.ready==true and row.claimed~=true then return true end
	end end
	return quests.bonusReady==true
end
local function coach(state,id)return Coach.has(state.coachMask,id)end
local function taught(state,id)return Teach.has(state.teachMask,id)end

function Unlocks.score(state)
	state=tableOf(state)
	return count(tableOf(state.stats).rounds)+Unlocks.StampScore*count(state.stamps)
end
-- The ids whose score lies in (before, after], in order. Scores, or snapshots.
function Unlocks.crossed(before,after)
	local from=if type(before)=="number"then before else Unlocks.score(before)
	local to=if type(after)=="number"then after else Unlocks.score(after)
	local out={}
	for _,id in ipairs(Unlocks.Order)do
		if from<Unlocks.At[id]and to>=Unlocks.At[id]then table.insert(out,id)end
	end
	return out
end

-- Server, at load, on the stored save before its build is raised: was it an existing player's?
function Unlocks.existing(state)
	if type(state)~="table"or count(state.inventoryMask)<=0 then return false end
	return not(type(state.build)=="number"and state.build>=Unlocks.SinceBuild)
end
-- Server, for the snapshot: `unlocksAll` (always a boolean). Everything while the save is not usable, or with the bit.
function Unlocks.allFor(status,state)
	if status~="Ready"and status~="Retrying"then return true end
	return type(state)~="table"or taught(state,"allOpen")
end
-- Is every tile open whatever the score?
function Unlocks.all(state,ctx)
	return type(ctx)~="table"or ctx.on~=true or type(state)~="table"or state.unlocksAll~=false or taught(state,"allOpen")
end

-- A deck look that did not come with the save: a plate (the starters are never listed on it) or a ball theme.
local function ownsDeckLook(state)
	local plates,balls=require(script.Parent.DeckThemes),require(script.Parent.BallThemes)
	for _,id in pairs(tableOf(state.faceplates))do
		local row=plates.ById[id]
		if not row or row.tier~="starter"then return true end
	end
	for _,id in pairs(tableOf(tableOf(state.ballThemes).owned))do
		local row=balls.ById[id]
		if not row or row.tier~="starter"then return true end
	end
	return false
end
local function ownsPaint(state)
	local paint=tableOf(tableOf(state.rack).paint)
	return anyTrue(paint.owned)or anyTrue(paint.mats)or Teach.painted(state)or anyCount(state.hueInventory)or anyCount(state.finishInventory)
end

-- Something waits there, or the player has been there already. Facts of the public snapshot only.
local early={
	quests=function(state,ctx)
		if count(state.stamps)>=Unlocks.QuestStamps or coach(state,"quests")then return true end
		-- While the course runs, its own steps place the stamp: today's stamp opens Quests only after it. A course whose
		-- stamp lesson walks Menu > Quests (order3 without the end card's stamp) needs the tile the whole way.
		-- A finished quest waits there too: owed from the course's end, so its Stars and its toast are never out of reach.
		if taught(state,"done")then return state.dailyAvailable==true or questReady(state)end
		return ctx.order3==true and ctx.stampCard~=true
	end,
	park=function(state)
		return coach(state,"park")or coach(state,"needPark")or count(tableOf(state.stats).fetches)>0 or count(tableOf(state.playDate).count)>0
	end,
	looks=function(state)return taught(state,"dress")or ownsPaint(state)end,
	style=function(state)return coach(state,"style")or ownsDeckLook(state)end,
	finds=function(state)return coach(state,"findsIntro")or count(tableOf(state.finds).count)>0 end,
	dash=function(state)return coach(state,"dashSeen")or Teach.raced(state)end,
	book=function(state)return coach(state,"book")end,
	stats=function(state)
		local egg,names=tableOf(state.statEgg),tableOf(state.names)
		-- `names.last` is the last Names Egg pull; the six starter pieces every save gets are never a use of it
		return taught(state,"stats")or taught(state,"snacks")or next(tableOf(egg.pouch))~=nil or type(egg.last)=="table"
			or type(names.last)=="table"or next(tableOf(names.petNames))~=nil
	end,
}
function Unlocks.open(id,state,ctx)
	if Unlocks.At[id]==nil or Unlocks.all(state,ctx)then return true end
	return Unlocks.score(state)>=Unlocks.At[id]or early[id](state,ctx)==true
end

-- A gift, a free egg or a banked egg waits on this egg's tile.
function Unlocks.eggOwed(egg,state)
	if type(state)~="table"then return false end
	if egg=="paint"or egg=="look"then
		local gifts=tableOf(state.gifts)
		return gifts.ready=="paint"or count(tableOf(state.dailyEgg).banked)>0 or count(tableOf(tableOf(state.days).eggs).paint)>0
	end
	if egg=="stat"then return tableOf(state.gifts).ready=="snack"or count(tableOf(state.statEgg).free)>0 end
	return false
end
function Unlocks.eggOpen(egg,state,ctx)
	local id=Unlocks.Eggs[egg]
	return id==nil or Unlocks.open(id,state,ctx)or Unlocks.eggOwed(egg,state)
end
return table.freeze(Unlocks)
