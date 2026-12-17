-- Garden guests (slice V1, artifacts/qa-2026-12-15-beta89/SLICE-V1-PLAN.md; Fable's cast: FABLE-CALLS.md Job 2). The 24
-- regulars as Fable wrote them: Bears (pip) and Bunnies (blip), one look each for good, no labels, nothing earned or rare.
-- Pure and frozen; ids are Fable's and never reused. `name` is NameCatalog piece ids (the client builds the text), `outfit`
-- WearableCatalog item ids, main / secondary / finish the PaintRack worn row ("original" = the undyed channel, "standard"
-- = no finish). Every look comes from an egg, so the tap card can name it (Outfit, Paint, Names). GuestCast.spec (the
-- GuestsServer spec) checks every id against the catalogues and keeps the rare, gated and weekly lists out.
--
-- What the code reads per row (the habit column, as far as v1 plays it; "later" habits play Fable's fallback):
--   role   rest | ball | park | social | wander (the stage's role mix; GuestDirector)
--   home   the baked spot kind it is drawn back to: rest | ball | park | path | lawn (GuestSpots kinds)
--   pose   what it does at a spot: nap (the nook sit, dozy then sleepy), sit (a long settle), stand (idle beats)
--   stay   0..1, how often a cycle has no stroll (Sunday's long sits, the nappers)
--   beats  optional idle-beat weights by day ("wave", "sneeze", "stretch", "night": Pudding's night weights all day)
--   pause  optional pause beat after a stroll (PetWalkBeats kind: 0 look round, 1 sniff)
--   follows optional: strolls to a spot beside that guest's (Dumpling behind Apricot), when it is on stage
--   pair   optional partner: arrives and leaves one rotation apart (GuestDirector)
--   shy    optional: keeps this many studs from players (Marshmallow), else GuestCast.Keep from a player's pet
--   night  "awake" keeps it up at night whenever it is on stage (Lantern)
local Shared=script.Parent
local Cast={Version=1}
Cast.Keep=6 -- studs a guest keeps from any player's pet (FABLE-CALLS never-rule 1; local ease, GuestClient)
Cast.Roles=table.freeze({"rest","ball","park","social","wander"})
-- The stage when full keeps at least these (FABLE-CALLS "Rotation"); the initial order's roles (first three: one rest,
-- one ball, one social; the first six add a park guest; pairs side by side).
Cast.Minimum=table.freeze({rest=2,ball=1,park=2,social=2})
Cast.Order=table.freeze({"rest","ball","social","social","park","park","wander","rest","wander","park","wander"})

local function row(t)
	t.name=table.freeze(t.name);t.outfit=table.freeze(t.outfit)
	if t.beats then t.beats=table.freeze(t.beats)end
	return table.freeze(t)
end
Cast.Rows=table.freeze({
	row({id="teacup",name={"teacup"},species="pip",main="peach_fuzz",secondary="peaches_cream",finish="matte",outfit={"sunhat_peach","beads"},role="rest",home="rest",pose="nap",stay=.6}),
	row({id="noodle",name={"noodle"},species="blip",main="sea_glass",secondary="mint_cream",finish="standard",outfit={"tee_tangerine"},role="ball",home="ball",pose="sit",stay=.4}),
	row({id="waffle",name={"waffle","parade"},species="pip",main="honey",secondary="buttercup",finish="gloss",outfit={"partyhat","bands"},role="social",home="path",pose="stand",stay=.2,beats={wave=30,wiggle=24}}),
	row({id="crumpet",name={"crumpet"},species="blip",main="cookie_dough",secondary="caramel",finish="velvet",outfit={"specs","tee"},role="wander",home="lawn",pose="sit",stay=.3,pause=0}),
	row({id="dumpling",name={"dumpling"},species="pip",main="cotton_candy",secondary="bubblegum",finish="satin",outfit={"flowercrown_bubblegum","heart"},role="social",home="lawn",pose="stand",stay=.2,follows="apricot",pair="apricot"}),
	row({id="apricot",name={"apricot"},species="blip",main="cantaloupe",secondary="peach_fuzz",finish="standard",outfit={"bowtail_tangerine","ring"},role="social",home="lawn",pose="stand",stay=.1,pair="dumpling"}),
	row({id="marmalade",name={"marmalade"},species="pip",main="tangerine",secondary="honey",finish="gloss",outfit={"beanie_tangerine","tee_forest"},role="park",home="park",pose="sit",stay=.3}),
	row({id="pickle",name={"pickle"},species="blip",main="green_apple",secondary="spring_leaf",finish="matte",outfit={"partyhat_tangerine","blep"},role="park",home="park",pose="sit",stay=.3}),
	row({id="pudding",name={"pudding"},species="pip",main="lemon_chiffon",secondary="buttercup",finish="satin",outfit={"beanie_mint","sleepy"},role="rest",home="rest",pose="nap",stay=.6,beats={night=true}}),
	row({id="bramble",name={"bramble"},species="pip",main="pine_tree",secondary="clover",finish="matte",outfit={"sunhat_cocoa","acorn"},role="wander",home="lawn",pose="stand",stay=.1,pause=1}),
	row({id="maple",name={"maple"},species="blip",main="cinnamon",secondary="caramel",finish="velvet",outfit={"tee_berry","acorn_cherry"},role="park",home="park",pose="sit",stay=.3}),
	row({id="clover",name={"clover"},species="blip",main="clover",secondary="mint_cream",finish="standard",outfit={"flowercrown","starstud_mint"},role="rest",home="lawn",pose="sit",stay=.5}),
	row({id="pebble",name={"pebble","tuesday"},species="pip",main="pebble",secondary="stormcloud",finish="matte",outfit={"beanie","happy"},role="ball",home="ball",pose="sit",stay=.4}),
	row({id="tumble",name={"tumble"},species="blip",main="tide",secondary="sky_blue",finish="gloss",outfit={"hoodie_cherry","bands_cherry"},role="park",home="park",pose="sit",stay=.3,pair="peapod"}),
	row({id="peapod",name={"peapod"},species="pip",main="spring_leaf",secondary="green_apple",finish="standard",outfit={"tee_butter","w"},role="park",home="park",pose="sit",stay=.3,pair="tumble"}),
	row({id="splash",name={"splash"},species="blip",main="lagoon",secondary="sea_glass",finish="jelly",outfit={"beads_sky"},role="rest",home="rest",pose="nap",stay=.6}),
	row({id="pretzel",name={"pretzel"},species="pip",main="caramel",secondary="cookie_dough",finish="matte",outfit={"bellcollar","round"},role="wander",home="lawn",pose="stand",stay=.2,beats={sneeze=24,scratch=20}}),
	row({id="sunday",name={"sunday"},species="pip",main="sky_blue",secondary="baby_blue",finish="satin",outfit={"sunhat","lash"},role="wander",home="lawn",pose="sit",stay=.7}),
	row({id="mittens",name={"mittens"},species="blip",main="lavender_milk",secondary="lilac",finish="velvet",outfit={"hoodie","bands_grape"},role="wander",home="lawn",pose="stand",stay=.2,beats={stretch=26,wiggle=22}}),
	row({id="marshmallow",name={"marshmallow"},species="pip",main="original",secondary="original",finish="standard",outfit={"bellcollar_rose","sparkle"},role="social",home="lawn",pose="stand",stay=.3,shy=10}),
	row({id="lantern",name={"lantern"},species="blip",main="iris",secondary="lilac",finish="gloss",outfit={"specs_bubblegum","starstud_grape"},role="wander",home="path",pose="nap",stay=.5,night="awake"}),
	row({id="hiccup",name={"hiccup"},species="pip",main="strawberry",secondary="watermelon",finish="matte",outfit={"partyhat_cherry","blep"},role="wander",home="lawn",pose="stand",stay=.1}),
	row({id="rumpus",name={"rumpus"},species="pip",main="blueberry",secondary="bluebell",finish="metallic",outfit={"tee_snow","ring_sky"},role="park",home="park",pose="sit",stay=.3}),
	-- Detour (later: butterflies): v1 plays Fable's fallback, never a straight line (it strolls more often) and the look round.
	row({id="detour",name={"detour"},species="blip",main="grape_soda",secondary="lilac",finish="satin",outfit={"bowtail","acorn_grape"},role="wander",home="lawn",pose="stand",stay=0,pause=0}),
})
-- Batch 2 lane B, the golden guest (FABLE-BRIEFS-2 section 6, PLAN-2 "Golden guest"): one special row OUTSIDE Cast.Rows,
-- so the regulars, their role mix, GuestDirector's picks and the GuestsServer spec's lists never see it. GuestDirector
-- brings it in on its own schedule (a golden day, its own 120 s leave); ById and Index carry it so the schedule, the
-- client and the tap card read it like any guest. Every look is hatchable: Honey (the catalogue's nearest to #F0B429),
-- Lemon Chiffon (the nearest cream), the Metallic finish, the Golden Flower Crown. Its name is Fable's to pick ("Honey" +
-- "Bun" do not exist as pieces): Fable picked "Golden Waffle" (FABLE-COPY-REVIEW-2; Spencer may still rename). Never Glimmer, never sold.
Cast.Special=table.freeze({
	golden=row({id="golden",name={"golden","waffle"},species="blip",main="honey",secondary="lemon_chiffon",finish="metallic",
		outfit={"flowercrown_golden"},role="wander",home="lawn",pose="stand",stay=.2,night="awake",special=true}),
})
function Cast.isSpecial(id)return type(id)=="string"and Cast.Special[id]~=nil end
local byId,index={},{}
for i,r in ipairs(Cast.Rows)do
	assert(byId[r.id]==nil,"GuestCast: duplicate id "..r.id)
	assert(table.find(Cast.Roles,r.role),"GuestCast: role "..r.id)
	byId[r.id]=r;index[r.id]=i
end
do -- batch 2 lane B: the special rows after the regulars (their Index past #Rows)
	local n=#Cast.Rows
	for _,id in ipairs({"golden"})do
		local r=Cast.Special[id]
		assert(byId[id]==nil,"GuestCast: duplicate id "..id)
		n+=1;byId[id]=r;index[id]=n
	end
end
Cast.ById=table.freeze(byId)
Cast.Index=table.freeze(index)

-- The species a row draws as: the Bunny rows draw as Bears while the Bunny is not active (FABLE-CALLS look rules; the
-- cast never shrinks). `bunnyOn` is EarnedPets.enabled("blip") on the client.
function Cast.species(r,bunnyOn)
	if r.species=="blip"and bunnyOn~=true then return "pip"end
	return r.species
end
-- The appearance token PetFactory draws for a row (DashLook.appearance's shape: a fresh look, nothing of a player's).
-- `wear(species)` is WearableCatalog.forPet(species, math.huge).byId (passed in so this stays a data module).
function Cast.appearance(r,species,byIdWear)
	local wearables={}
	for _,id in ipairs(r.outfit)do
		local item=byIdWear and byIdWear[id]
		if item then for _,key in ipairs(item.keys)do wearables[key]=id end end
	end
	return {body="original",bodyRank=0,secondary="default",secondaryWhite=false,finish="standard",sheen=0,jellyStage=0,
		charmShape="dot",charmVisible=false,toyId="none",featureStages={horns=0,claws=0,wings=0},wearables=wearables,appearanceGeneration=0,
		mainColour=r.main,secondaryColour=r.secondary,paintMat=if r.finish~="standard"then r.finish else nil}
end
-- The tap card's look rows (FABLE-CALLS "The tap card"), in order: outfit, paint, finish, name pieces, each
-- "{item} · {egg}" (UICopy inspect.fromEgg with the egg tiles' own names). No row for an undyed channel, the standard
-- finish or a starter name piece.
function Cast.lookRows(r)
	local UICopy=require(Shared.UICopy)
	local Colours=require(Shared.ColourCatalog)
	local Names=require(Shared.NameCatalog)
	local out={}
	local function add(item,eggKey)table.insert(out,UICopy.get("inspect.fromEgg",{item=item,egg=UICopy.get(eggKey)}))end
	local wear=require(Shared.WearableCatalog).forPet("pip",math.huge).byId
	for _,id in ipairs(r.outfit)do local item=wear[id];if item then add(item.name,"hatch.egg.outfit.name")end end
	if r.main~="original"then add(Colours.name(r.main),"hatch.egg.paint.name")end
	if r.secondary~="original"and r.secondary~=r.main then add(Colours.name(r.secondary),"hatch.egg.paint.name")end
	if r.finish~="standard"then add(Colours.name(r.finish),"hatch.egg.paint.name")end
	for _,id in ipairs(r.name)do
		local piece=Names.piece(id)
		if piece and piece.lane~="starter"and piece.lane~="guest"then add(piece.text,"hatch.egg.name.name")end -- batch 2: Golden is no egg's
	end
	return out
end
return table.freeze(Cast)
