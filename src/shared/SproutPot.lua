-- The sprout pot (batch 2 lane A; artifacts/handoff-2026-12/PLAN-2.md row "Sprout pot", which wins; Fable's brief
-- FABLE-BRIEFS-2 section 5). Shared and pure: the numbers, the three clocks, the golden count, the growth looks and the
-- pot's place beside the nest. No service, no save access: PotState (server) owns the save field, PotHost the requests
-- and the hold, PotClient the drawing. Switch: Alive `sprout` (explicit default off; the beta and Studio on).
-- The pet is the gardener and the nest's rules hold: it grows on the server's clock, online or off; no skip of any kind;
-- a ripe fruit waits for ever. The golden fruit is a count (every 5th night fruit), never a chance, so it has no odds.
local Pot={}

Pot.MaxSeeds=5        -- seeds held at most (a new one past this is not granted, and nothing is said)
Pot.Gift=2            -- the first time the pot appears: a save with no `pot` field reads as holding these
Pot.DayCap=8          -- pot Stars a game day at most (flat: never the 2x pass, heat or Supporter)
Pot.GoldenEvery=5     -- every 5th night fruit picked is golden
Pot.FindEvery=4       -- every 4th paid find of a game day brings a seed (FindsState.DailyLimit 12: 3 a day at most)
Pot.AwayHours=8       -- an away find after this many hours brings a seed in its bundle
Pot.RoundSeconds=30   -- the first finished deck round of a game day (server clock, score above 0) brings a seed
Pot.FutureSlack=300   -- a planted time this far ahead of the server clock is still sane; further reads as bad (XP only)
Pot.PlantHold=4       -- s the server holds the pet at the pot for the planting
Pot.PickHold=8        -- s for the picking and the eating

-- The three rows of the planting card (the seed is the same; the choice is how long to wait). xp: {stat, amount} pairs,
-- plain XP under GardenFruit's rules (no Bonus XP, no Stat Snack boost).
Pot.Kinds=table.freeze({
	quick=table.freeze({id="quick",order=1,seconds=20*60,fruit="berry",stars=1,
		xp=table.freeze({table.freeze({"heart",2}),table.freeze({"speed",4})})}),
	slow=table.freeze({id="slow",order=2,seconds=4*3600,fruit="pear",stars=2,
		xp=table.freeze({table.freeze({"heart",2}),table.freeze({"jump",10})})}),
	night=table.freeze({id="night",order=3,seconds=8*3600,fruit="sunset",stars=3,
		xp=table.freeze({table.freeze({"heart",2}),table.freeze({"power",20})})}),
})
Pot.Order=table.freeze({"quick","slow","night"})
Pot.Golden=table.freeze({fruit="golden",stars=5,xp=table.freeze({table.freeze({"heart",2}),table.freeze({"energy",30})})})

function Pot.kind(id)return if type(id)=="string"then Pot.Kinds[id]else nil end
-- Is the next night fruit golden, with `nights` night fruits picked so far? (the 5th, 10th, ...)
function Pot.goldenNext(nights)
	return type(nights)=="number"and nights==nights and nights>=0 and nights%Pot.GoldenEvery==Pot.GoldenEvery-1
end
-- What a planted kind pays when picked: {fruit, stars, xp, golden}. `nights` is the count before this pick.
function Pot.reward(kindId,nights)
	local kind=Pot.kind(kindId)or Pot.Kinds.quick
	if kind.id=="night"and Pot.goldenNext(nights)then
		return {fruit=Pot.Golden.fruit,stars=Pot.Golden.stars,xp=Pot.Golden.xp,golden=true}
	end
	return {fruit=kind.fruit,stars=kind.stars,xp=kind.xp,golden=false}
end
-- The rim's five leaf marks: how many are filled (0..4) after `nights` night fruits; the fifth is the golden one.
function Pot.marks(nights)
	if type(nights)~="number"or nights~=nights or nights<0 then return 0 end
	return math.floor(nights)%Pot.GoldenEvery
end

-- The growth look by share of the time (FABLE-BRIEFS-2 5.4): "soil" (0-10%), "sprout" (10-40%), "leaves" (40-75%),
-- "flower" (75-100%), "ripe".
Pot.Looks=table.freeze({"soil","sprout","leaves","flower","ripe"})
function Pot.look(share)
	if type(share)~="number"or share~=share then return "soil"end
	if share>=1 then return "ripe"end
	if share>=.75 then return "flower"end
	if share>=.4 then return "leaves"end
	if share>=.1 then return "sprout"end
	return "soil"
end
-- Seconds until ripe -> {kind = "hours"|"minutes"|"now", value} (information, never a hurry).
function Pot.countdown(seconds)
	if type(seconds)~="number"or seconds~=seconds or seconds<=0 then return "now",0 end
	if seconds>=3600 then return "hours",math.ceil(seconds/3600)end
	return "minutes",math.max(1,math.ceil(seconds/60))
end

-- Where the pot stands: 3.4 studs along the nest's right (+X of the nest's root, whose -Z faces the plaza), turned to
-- the plaza as the nest is. The landmark's bowl is wider (NestLandmark.Block 5.6 against Nest.Block 4.2), so beside it the
-- pot moves out by the difference's half. Pets keep Keep studs off its middle; the pet stands Stand studs in front of it.
Pot.Right=3.4
Pot.LandmarkRight=3.4+(5.6-4.2)/2
Pot.Keep=1.3
Pot.Stand=1.6
Pot.Reach=14          -- studs: the player stands this near the pot to plant or pick (the server checks it)
-- The nest's root frame on ground `y` (NestClient.frame's rule: -Z at the facing point).
function Pot.nestRoot(spot,facing,y)
	local at=Vector3.new(spot.X,y or spot.Y,spot.Z)
	return CFrame.lookAt(at,Vector3.new(facing.X,y or spot.Y,facing.Z))
end
-- The pot's frame from the nest's root (`landmark`: the landmark bowl stands there).
function Pot.frame(nestRoot,landmark)
	return nestRoot*CFrame.new(if landmark then Pot.LandmarkRight else Pot.Right,0,0)
end
-- Where the pet stands to plant or pick, and the pot's middle it faces.
function Pot.standAt(potFrame)return(potFrame*CFrame.new(0,0,-Pot.Stand)).Position end

-- The `public.pot` snapshot (PotState.public builds it; only while Alive `sprout` is on and the save has graduated):
--   seeds    integer   seeds held (0..MaxSeeds)
--   kind     string?   what is planted (quick | slow | night); nil = the pot is empty
--   fruit    string?   the fruit it grows (berry | pear | sunset | golden)
--   golden   boolean   the planted night fruit is the golden one
--   at       number?   unix s planted; readyAt = at + the kind's seconds (a bad clock reads ripe now)
--   readyAt  number?
--   ripe     boolean
--   marks    integer   the rim's filled leaf marks (0..4)
--   paid     integer   pot Stars paid this game day (0..DayCap); cap = DayCap. paid >= cap: today's pot Stars are all
--                      paid (a closed or unreadable day reads capped), so the client shows the XP only
--   fresh    boolean   never planted (no plant or pick written yet): the first-time teach line
Pot.PublicShape=table.freeze({seeds="integer",kind="string?",fruit="string?",golden="boolean",at="number?",readyAt="number?",
	ripe="boolean",marks="integer",paid="integer",cap="integer",fresh="boolean"})
-- Pure: are today's pot Stars all paid (a `public.pot`-shaped view)? A pick then pays XP only.
function Pot.capped(view)
	return type(view)=="table"and type(view.paid)=="number"and view.paid>=Pot.DayCap
end

return Pot
