-- Growing up's stage table (slice G2, artifacts/handoff-2026-12/FABLE-BRIEFS.md 1.2; PLAN-G2-M1-R1 G2 wins). Shared and
-- pure: the server's GrowState counts the days and the client draws the size. Names live in UICopy (grow.stage.<n>).
-- They stay babies: only the whole pet's size changes in this slice (the tail, cheeks and stage moves are a later pass).
local Stages={}
Stages.Max=5
-- stage, the first pet day of it, the size on PetScale.world(), the tail piece (unused until the behaviour pass)
Stages.Rows=table.freeze({
	table.freeze({stage=1,from=1,size=.90,tail=.85}),
	table.freeze({stage=2,from=3,size=1.00,tail=1.00}),
	table.freeze({stage=3,from=7,size=1.08,tail=1.20}),
	table.freeze({stage=4,from=14,size=1.15,tail=1.35}),
	table.freeze({stage=5,from=30,size=1.15,tail=1.35}),
})
-- Brief 1.2: the product of the knob and the stage is clamped to PetScale's top (1.39 x 1.15 = 1.598, inside).
Stages.Base=.72   -- PetScale.Base (PetFactory's garden scale)
Stages.Top=1.6    -- PetScale.Max

-- A whole stage 1..Max, or nil.
function Stages.valid(stage)
	return type(stage)=="number"and stage==stage and stage%1==0 and stage>=1 and stage<=Stages.Max
end
-- The stage of a pet day (below 1 or junk reads as Day 1).
function Stages.of(day)
	day=if type(day)=="number"and day==day then math.floor(day)else 1
	local stage=1
	for _,row in ipairs(Stages.Rows)do if day>=row.from then stage=row.stage end end
	return stage
end
-- The first pet day of the stage after `stage`, or nil at the last.
function Stages.nextDay(stage)
	local row=Stages.Rows[(tonumber(stage)or 0)+1]
	return row and row.from or nil
end
-- The size multiplier of a stage (1 for nil or junk: today's size).
function Stages.size(stage)
	return if Stages.valid(stage)then Stages.Rows[stage].size else 1
end
-- The drawn world scale: `base` (PetFactory.worldScale(), Base x the knob) times the stage's size, the knob x size product
-- clamped at Top. A nil stage is `base` exactly (the switch off).
function Stages.world(base,stage)
	if type(base)~="number"or base<=0 then base=Stages.Base end
	if not Stages.valid(stage)then return base end
	return math.min(base*Stages.size(stage),Stages.Base*Stages.Top)
end
return table.freeze(Stages)
