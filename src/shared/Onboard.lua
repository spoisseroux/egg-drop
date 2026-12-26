-- Onboarding v3 switches (ONBOARDING-V3-PLAN-2026-11-23, architect review), the Things pattern. Shared and pure:
-- FeatureFlags.OnboardingV3 is the build ceiling, and it opens only on the beta place or in Studio; each part also
-- needs Things to do on (Things.on()) and its own runtime switch. Off is exactly the game before this build: the
-- five-card tour, the beats, the pill, no bubbles, no nest, no `public.nest`, and the new coach ids are refused.
--   Onboard.on("follow")  follow the Bear: the tour and beats off, auto trail, station label tips, idle hint
--   Onboard.on("needs")   the need bubbles over the Bear and the Things to do top row
--   Onboard.on("nest")    the Sleepy Nest: save field, snapshot key, garden egg, chip, strip nest chip
--   Onboard.on("corner")  the egg corner (EGG-CORNER-BUILD-PLAN): the egg machine is station Eggs, the old station's
--                         glass and glow hidden, the nest's "?" card and Peek, no Napping egg row (EggCorner)
--   Onboard.on("capsule")  the egg machine's capsule shot on a buy (EggMachineClient; CAPSULE-AND-HUD-LOOK 1)
--   Onboard.on("landmark") the Sleepy Nest as a landmark (bowl, woven nest, moon lantern) at the corner's spot (NestLandmark)
-- The First Hatch (artifacts/onboarding-2026-11-26/PLAN.md; Spencer: "three combos and the egg hatches"):
--   Onboard.on("opener")    the Welcome round: a seeded opener (a chain on drop two) and the egg hatching on 3 combos
--   Onboard.on("crack")     the Bear's hatch: three taps crack the egg (it opens by itself untouched)
--   Onboard.on("nestfirst") the nest bubble straight after the first hello (needs `needs` and `nest` on)
-- Onboarding v2 (artifacts/qa-2026-11-26-beta35/ONBOARDING-V2.md; Spencer: "the new onboarding doesnt help?"):
--   Onboard.on("egg3d")     step 1: the Welcome deck's 3D spinning egg, one instruction a step and three shell pips
--   Onboard.on("stork")     steps 2 and 3: a stork brings the egg into the garden and three taps crack it there; no
--                           deck hatch modal (needs `opener` and `crack`: Onboard.storyOn)
--   Onboard.on("safecard")  step 4: every pet reveal card (RevealStage) inside the CoreUISafeInsets rect
--   Onboard.on("guide")     step 5: one worded bubble at a time (Pet, Tuck the egg in, Play for Stars) and the end card
-- All four off is exactly beta (35).
-- Onboarding v3 (artifacts/qa-2026-11-27-beta37/ONBOARDING-V3-BRIEF.md; Spencer: "a cuter Welcome deck"):
--   Onboard.on("deck2")     section 5: the cuter Welcome deck inside the two existing cards (glass sky card, looping step
--                           pictures, the egg on its grass knocking from inside, egg pips, the combo moment). Presentation
--                           only; it dresses the egg3d deck, so it needs `egg3d` on too. Off is exactly beta (37).
-- Onboarding v3 brief (artifacts/qa-2026-11-27-beta37/ONBOARDING-V3-BRIEF.md):
--   Onboard.on("trail2")    section 2, glow steps: every trail (PetTrail, ThingsTrail) draws glowing paws with a wave
--                           toward a gold target ring, guide trails stay while their prompt is open, and a leading pet
--                           lays its own prints (Shared.TrailGlow, client GlowSteps). Off is the trails as before.
-- Onboarding v3 brief (artifacts/qa-2026-11-27-beta37/ONBOARDING-V3-BRIEF.md; Spencer's beta 37 notes 3 to 7):
--   Onboard.on("lead")      section 1: the two-line bubble, the Bear runs to the nest and the player follows (PetLead,
--                           NestLead, GardenState:lead), "Play for Stars!" closes on a round played (needs `guide`)
--   Onboard.on("allset2")   section 3: the "You're all set!" celebration, only once all three are truly done (AllSetCard)
-- Both off is beta (37) plus its bug fixes.
-- The onboarding fun pass (artifacts/qa-2026-11-27-beta37/ONBOARDING-FUN-PASS.md section 2; Spencer: "Yes, all three"):
--   Onboard.on("gifts")     the gift chain: one idea at a time, every step ends in a hatch. Three free cranks once per
--                           save (Paint after the tuck, Toy, Snack after a Dash finish; GiftEggs), the paid-pull, park
--                           and nest invites (GiftChain). Replaces ONBOARDING-V3-BRIEF section 6 (`invites`). Off is
--                           beta (38): no `public.gifts`, no lead, no chip; a save owed it keeps its field.
-- Onboarding part 2 (artifacts/qa-2026-11-27-beta40/ONBOARDING-P2-BRIEF.md section 2, Spencer's beta 40 note 8):
--   Onboard.on("teach")     five small lessons on the real buttons (TeachLessons, TeachPointer): Dress up in three lit
--                           taps after the Paint gift, the Pocket Deck, the Menu (coach bit menuSeen), the Pet Park's
--                           Throw and the Garden Dash's Go. Each is done only by its saved fact. Off is beta (40) with
--                           the free eggs through the shop (`gifts`) and the camera fix.
--                           Teach more (qa-2026-11-27-beta42/TEACH-MORE-BRIEF, ARCH-REVIEW-TEACH): the first field
--                           round's deck tour and tips (DeckTour), the reset, quests, snacks, stats and wardrobe
--                           lessons, Settings > Skip the tips, and "done for good" (TeachMarks: `teachMask`). Off is
--                           beta (42): the saved latches are kept but never read.
-- Beta 60 rows 12 to 14 (artifacts/qa-2026-11-30-beta60/PLAN-ONBOARD-ORDER.md; Spencer: "the order of the onboarding
-- (after the first hatch) should be egg machine, then the pocket deck tutorial ..., and then the bonus egg, and then the
-- stamp book"):
--   Onboard.on("order3")    after the Bear's hello: the egg machine's gift, the Pocket Deck ("Let's learn to play!"),
--                           the tuck and its Bonus Egg card, the stamp book lesson (Menu, Quests, Stamp), then
--                           "Tutorial complete!" with the +5 welcome gift; the toy, snack, park, Dash and nest invites
--                           wait for the course's end. Off is today's order (hi, tuck, gift, deck, all set).
-- Retention slice 3 (artifacts/retention-2026-12-03/SLICE3-BRIEF.md, SLICE3-PLAN.md; architect review applied). L1
-- (SLICE-H-PLAN, the live ship): both ON when their key is missing (Onboard.Defaults), as slice 5's handoff; a
-- ConfigService false turns each off exactly as before.
--   Onboard.on("petfirst")  R3: the first touch of the petting screen pays at once (the heart full, the burst, the
--                           award asked at once and retried); "Pet me!" closes only on the paid fact (lastPetAward) and
--                           re-asks 2 s after a back-out. Rides the guide (Onboard.petFirstOn).
--   Onboard.on("gifthere")  R4: the first gift's tap hops the player (and the Bear) to the egg machine and opens Hatch
--                           eggs there; the later "Egg time!" lead at the first affordable egg, once per save.
-- ConfigService keys `onboard_follow`, `onboard_needs`, `onboard_nest` (server OnboardConfig): off until the config has
-- loaded once, then missing or malformed = on. The server publishes `Onboard_<feature>` as its own value AND Things.on()
-- and republishes when Things changes, so the attribute alone is the truth for clients; on() checks Things too, so a
-- Things flip is off at once. The server is on only while its held value and the attribute both say so.
-- Read the tour switch through sessionFollow(): it is captured once per session so a mid-session flip never starts
-- (or cuts) the old tour half way.
local RunService=game:GetService("RunService")
local Flags=require(script.Parent.FeatureFlags)
local Things=require(script.Parent.Things)
local Onboard={}
local Places=require(script.Parent.Places) -- Live release (2026-11-30): the beta and live places (was Onboard.PlaceId, the beta alone)
Onboard.Features=table.freeze({"follow","needs","nest","corner","landmark","capsule","opener","crack","nestfirst","egg3d","stork","safecard","guide","deck2","trail2","lead","allset2","gifts","teach","order3","petfirst","gifthere","handoff","nestpal","days","invitedby","invite","dailybeat","comeback","awayfinds","pings","invitereward","stampcard","tourplay","unlocks"})
Onboard.Attributes=table.freeze({follow="Onboard_follow",needs="Onboard_needs",nest="Onboard_nest",corner="Onboard_corner",landmark="Onboard_landmark",capsule="Onboard_capsule",opener="Onboard_opener",crack="Onboard_crack",nestfirst="Onboard_nestfirst",
	egg3d="Onboard_egg3d",stork="Onboard_stork",safecard="Onboard_safecard",guide="Onboard_guide",deck2="Onboard_deck2",trail2="Onboard_trail2",lead="Onboard_lead",allset2="Onboard_allset2",gifts="Onboard_gifts",teach="Onboard_teach",order3="Onboard_order3",
	petfirst="Onboard_petfirst",gifthere="Onboard_giftHere",handoff="Onboard_handoff",
	-- retention slice 6 (SLICE6-PLAN): the night-one pal in nest egg 1, and Days together
	nestpal="Onboard_nestPal",days="Onboard_days",
	-- retention slice 7 (SLICE7-PLAN, architect review 7.3: the switch split): recording the referral, the invite's prompts
	-- and toasts, and the Daily picker's "Beat Sam" line
	invitedby="Onboard_invitedBy",invite="Onboard_invite",dailybeat="Onboard_dailyBeat",
	-- the retention Comeback slice (artifacts/handoff-2026-12/PLAN-RETENTION.md): the HUD Day chip, the one Tomorrow line,
	-- the pet's goodbye wave and the day 14 Outfit Egg (with DailyRack `rack`)
	comeback="Onboard_comeBack",
	-- retention slice 9 (PLAN-RETENTION row 9): away finds (the Stars paid at load, the leaf bundle, the promise line)
	awayfinds="Onboard_awayFinds",
	-- retention slice 8 (PLAN-RETENTION row 8): pings (the ask card, the queue at leave; nothing sends without the strings)
	pings="Onboard_pings",
	-- retention slice 10 (SLICE7-PLAN slice 10, architect 10.1-10.7): the Friend Egg (the invitee's credit, the inviter's
	-- send and claim, the Mailbox, the rack's `friend` bank's new credits, the nudge, the offers' egg line)
	invitereward="Onboard_inviteReward",
	-- the two onboarding cuts (artifacts/handoff-2026-12/PLAN-ONBOARD-CUTS.md): the day's stamp on the end card, and the
	-- deck tour ending on the live round it dealt
	stampcard="Onboard_stampCard",tourplay="Onboard_tourPlay",
	-- a simpler start (artifacts/pals-2026-12-26/PLAN.md Part 2; Shared.Unlocks): a new player's side systems hidden until
	-- they have played a little
	unlocks="Onboard_unlocks"})
Onboard.Keys=table.freeze({follow="onboard_follow",needs="onboard_needs",nest="onboard_nest",corner="onboard_corner",landmark="onboard_landmark",capsule="onboard_capsule",opener="onboard_opener",crack="onboard_crack",nestfirst="onboard_nestfirst",
	egg3d="onboard_egg3d",stork="onboard_stork",safecard="onboard_safecard",guide="onboard_guide",deck2="onboard_deck2",trail2="onboard_trail2",lead="onboard_lead",allset2="onboard_allset2",gifts="onboard_gifts",teach="onboard_teach",order3="onboard_order3",
	petfirst="onboard_petfirst",gifthere="onboard_gifthere",handoff="onboard_handoff",nestpal="onboard_nestpal",days="onboard_days",
	invitedby="onboard_invitedby",invite="onboard_invite",dailybeat="onboard_dailybeat",
	comeback="onboard_comeback",
	awayfinds="onboard_awayfinds",
	pings="onboard_pings",
	invitereward="onboard_invitereward",stampcard="onboard_stampcard",tourplay="onboard_tourplay",unlocks="onboard_unlocks",
	-- retention slice 4: the R5 split's share (a number, Onboard.share), never a switch: not in Features or Attributes
	order4="onboard_order4"})
-- Onboarding v2's one-time events the client reports (the server records each name once, FirstSession:record, and only
-- for a save that owns a pet). EggTapped, BearMet, FirstPet and NestTucked are already recorded where they happen.
-- Onboarding v3 brief (switch `lead`): LeadStarted, LeadParked, NestReached.
-- The gift chain (switch `gifts`): GiftShown, GiftParked, GiftCranked, GiftDone, PeekShown (the first of each).
-- Onboarding part 2 (switch `teach`): TeachShown, TeachDone (the first of each).
-- Teach more: TeachGraduated_<finished|skipped|movedOn> is recorded by the server when its write graduates the save.
-- Slice H2: every name here is sent as the one event "Onboard" (the name in CustomField01), TeachGraduated_<x> as
-- "TeachGraduated" (x in the field): FirstSession.fold.
Onboard.Events=table.freeze({StorkShown=true,EggSetDown=true,AllSet=true,OnboardSkipped_Stork=true,LeadStarted=true,LeadParked=true,NestReached=true,
	GiftShown=true,GiftParked=true,GiftCranked=true,GiftDone=true,PeekShown=true,TeachShown=true,TeachDone=true,TourShown=true,TourDone=true,
	-- beta 44 (ONBOARD-SIMPLIFY-BRIEF): the tour skipped, the deck closed by itself after it, the all-set card at its end
	TourSkipped=true,TourClosed=true,AllSetTour=true,
	-- retention slice 6: the pal's rail line shown (the come-back moment), the Days together card opened
	ComeBackShown=true,DaysCardOpened=true})
-- Retention slice 3 (architect review 7): the petting screen's funnel beats. Sent whatever the switches say (a baseline);
-- the server passes them to FirstSession:beat ONLY, never record() (Roblox caps custom event names at 100: a beat is a
-- field of the one V4Beat event).
Onboard.Beats=table.freeze({PetOpened=true,PetBackedOut=true,
	-- Retention slice 5 (SLICE5-PLAN 3, architect review): the untapped first egg opened itself (Onboard `handoff`)
	EggOpenedAlone=true})
-- Retention slice 4 (SLICE4-PLAN 4, architect review): the Favourite step's beats. FavShown is a plain beat; the result
-- comes as "FavResult:<result>", the result checked against this fixed list (anything else is refused) and logged as a
-- field of the FavResult beat. Never a reward.
Onboard.FavResults=table.freeze({Success=true,PermissionDenied=true,Failed=true,Error=true,Timeout=true})
-- Pure: an onboardEvent beat's hook and its detail ("FavResult:Success" -> "FavResult", "Success"), or nil.
function Onboard.beatParts(name)
	if type(name)~="string"or #name>40 then return nil end
	local result=string.match(name,"^FavResult:(%a+)$")
	if result then
		if Onboard.FavResults[result]then return "FavResult",result end
		return nil
	end
	if name=="FavShown"or Onboard.Beats[name]then return name,nil end
	return nil
end
-- Pure: how the server takes an onboardEvent name: "beat", "record" or nil (unknown).
function Onboard.route(name)
	if type(name)~="string"then return nil end
	if Onboard.beatParts(name)~=nil then return "beat"end
	if Onboard.Events[name]then return "record"end
	return nil
end
-- What a missing or malformed config value means (the Alive.Defaults pattern). L1 (SLICE-H-PLAN): petfirst, gifthere and
-- handoff ship ON (were off until set); listed so the live default is stated here. Order4's share is OnboardConfig's.
-- Retention slice 6 (SLICE6-PLAN, architect review 5): nestpal and days ship ON with no key (days is outside `valid`);
-- an explicit false is exactly the build before them.
-- Retention slice 7 (architect review 7.3): `invitedby` (the join's referral recorded on a new save, nothing paid) ships ON
-- with the build so no Roblox-menu invite is lost; `invite` (the three offers, the prompt and the landing toasts) and
-- `dailybeat` ship OFF until Spencer OKs the line and Fable's render review (the beta turns them on in its config).
-- Slice N1 (artifacts/qa-2026-12-15-beta89/SLICE-N1-PLAN.md 2; Spencer's beta (89) note 2): `gifthere` ships OFF: the
-- first gift's Bear runs to its spot by the machine and the player follows ("Come with me!"), no hop. A ConfigService
-- `onboard_gifthere` true still turns the hop back on. "Egg time!" no longer rides it (Onboard.eggTimeOn).
Onboard.Defaults=table.freeze({petfirst=true,gifthere=false,handoff=true,nestpal=true,days=true,invitedby=true,invite=false,dailybeat=false,
	-- the retention Comeback slice (PLAN-RETENTION cross-cutting): off when missing (live is today exactly); BetaDefaults
	-- below turns it on in the beta place and Studio. An explicit config value or `/onboard comeback on|off` still wins.
	comeback=false,
	-- retention slice 9 (PLAN-RETENTION cross-cutting): the same rule, off on live with no key
	awayfinds=false,
	-- retention slice 8 (PLAN-RETENTION row 8): OFF EVERYWHERE with no key, the beta place and Studio too (never in
	-- BetaDefaults) until Spencer's strings, key and host exist; `/onboard pings on` turns it on for one server, and even
	-- then nothing is asked or queued while Pings.MessageIds has no strings for the place
	pings=false,
	-- retention slice 10 (SLICE7-PLAN, Risks): OFF on live with no key; turned on live the same day Spencer publishes the
	-- Referral Rewards banner (they go on and off together). BetaDefaults below turns it on in the beta place and Studio.
	-- Off: no credit, no send, no Mailbox read, no claim; a banked Friend Egg stays spendable (the days bank's rule).
	invitereward=false,
	-- the two onboarding cuts (Spencer OK'd both 2026-12-19, beta first): off on live with no key
	stampcard=false,tourplay=false,
	-- a simpler start: off on live with no key. Before live turns it on, raise Unlocks.SinceBuild and HatchProgress.Build
	-- in that publish, or players who joined since the build before it lose tiles
	unlocks=false})
-- Alive.BetaDefaults' pattern: with no config key, these resolve to this value in the beta place and in Studio.
Onboard.BetaDefaults=table.freeze({comeback=true,
	awayfinds=true,invitereward=true,stampcard=true,tourplay=true,unlocks=true})
-- The beta place or Studio (specs pass place and studio; the game passes nothing).
function Onboard.beta(place,studio)
	if studio==nil then studio=RunService:IsStudio()end
	if place==nil then place=game.PlaceId end
	return studio==true or place==Places.Beta
end
function Onboard.attribute(feature)return Onboard.Attributes[feature]end
function Onboard.key(feature)return Onboard.Keys[feature]end

-- Specs pass env = {flags, place, studio} (or inject it, below); the game passes nothing.
-- The build ceiling only (flag and place): what OnboardConfig starts on. on() also needs Things.on().
local injected=nil
function Onboard.ceiling(env)
	env=env or injected or {}
	if(env.flags or Flags).OnboardingV3~=true then return false end
	local studio=env.studio
	if studio==nil then studio=RunService:IsStudio()end
	return Places.on(env.place) or studio==true
end
-- The ceiling and Things to do on (injected: env.things, default on).
function Onboard.open(env)
	env=env or injected
	if not Onboard.ceiling(env)then return false end
	if env then return env.things~=false end
	return Things.on()
end
-- A simpler start's live trap: live ran the build that brought `unlocks` (UnlocksFrom) with the switch off, so the saves made
-- there since carry its stamp and no `allOpen`, and turning it on would take menus away from them. Until a publish raises
-- Unlocks.SinceBuild past it, only the beta place and Studio can have it on, whatever the config key or Defaults say.
-- (Unlocks is required here, not above: it reaches this module through TeachMarks. Unreadable: refused.)
Onboard.UnlocksFrom=20261226
function Onboard.refused(feature,beta,since)
	if feature~="unlocks"then return false end
	if beta==nil then beta=Onboard.beta()end
	if beta then return false end
	if since==nil then
		local ok,value=pcall(function()return require(script.Parent.Unlocks).SinceBuild end)
		since=if ok then value else nil
	end
	return not(type(since)=="number"and since>Onboard.UnlocksFrom)
end
-- Pure: a switch value. Anything but a boolean (missing, malformed) is the shipped default: on, or
-- Onboard.Defaults[feature] (L1: all on). `feature` nil: on, as before. `beta` (specs): the beta place or Studio, for
-- Onboard.BetaDefaults; nil asks Onboard.beta().
function Onboard.resolve(configValue,override,ceiling,feature,beta)
	if ceiling==nil then ceiling=Onboard.open()end
	if not ceiling then return false end
	if type(override)=="boolean"then return override end
	if Onboard.refused(feature,beta)then return false end
	if type(configValue)=="boolean"then return configValue end
	local betaDefault=Onboard.BetaDefaults[feature or ""]
	if betaDefault~=nil then
		if beta==nil then beta=Onboard.beta()end
		if beta then return betaDefault end
	end
	return Onboard.Defaults[feature or ""]~=false
end
-- Server only (OnboardConfig): the resolved values every server check reads. Off until they are set.
local switches={follow=false,needs=false,nest=false,corner=false,landmark=false,capsule=false,opener=false,crack=false,nestfirst=false,
	egg3d=false,stork=false,safecard=false,guide=false,deck2=false,trail2=false,lead=false,allset2=false,gifts=false,teach=false,order3=false,petfirst=false,gifthere=false,handoff=false,nestpal=false,days=false,
	invitedby=false,invite=false,dailybeat=false,comeback=false,
	awayfinds=false,
	pings=false,invitereward=false,stampcard=false,tourplay=false,unlocks=false}
function Onboard.setSwitch(feature,value)
	if not RunService:IsServer()or switches[feature]==nil then return false end
	switches[feature]=value==true
	return true
end
function Onboard.switch(feature)
	if Onboard.Attributes[feature]==nil then return false end
	if RunService:IsServer()and switches[feature]~=true then return false end
	return workspace:GetAttribute(Onboard.Attributes[feature])==true
end
-- Fires when the server republishes a part (its own value or a Things flip both land here).
function Onboard.changed(feature)return workspace:GetAttributeChangedSignal(Onboard.Attributes[feature or"follow"])end

-- Spec seam: every later ceiling(), open(), on() reads `env` (each part on unless env[feature] == false; Things on
-- unless env.things == false) until inject(nil). Also forgets the session captures. Refused outside Studio.
local captured={}
function Onboard.inject(env)
	if not RunService:IsStudio()then return false end
	injected=if type(env)=="table"then table.clone(env)else nil
	table.clear(captured)
	return true
end
-- Is this part on right now? An unknown feature is off.
function Onboard.on(feature)
	if Onboard.Attributes[feature]==nil then return false end
	-- (slice 3 review: a feature that defaults off is off in a spec's env unless it says true; none does since L1)
	if injected then
		local value=injected[feature]
		local on=if Onboard.Defaults[feature]==false then value==true else value~=false
		return on and Onboard.open(injected)
	end
	return Onboard.open()and Onboard.switch(feature)
end
-- Onboarding v2 steps 2 and 3 need the Welcome opener (the egg hatches on 3 combos) and the crack (three taps).
function Onboard.storyOn()return Onboard.on("stork")and Onboard.on("opener")and Onboard.on("crack")end
-- Beta 60: the new order rides the lessons (the deck lesson, the stamp book, the course's end): `order3` and `teach` on.
function Onboard.order3On()return Onboard.on("order3")and Onboard.on("teach")end
-- The two onboarding cuts (PLAN-ONBOARD-CUTS): the stamp on "Tutorial complete!" rides the order whose course ends in the
-- stamp; the tour that hands over its round rides the lessons.
function Onboard.stampCardOn()return Onboard.on("stampcard")and Onboard.order3On()end
function Onboard.tourPlayOn()return Onboard.on("tourplay")and Onboard.on("teach")end
-- Slice 3: R3 rides the guide's "Pet me!"; R4 rides the gift chain and the egg corner (the machine it hops to).
function Onboard.petFirstOn()return Onboard.on("petfirst")and Onboard.on("guide")end
function Onboard.giftHereOn()return Onboard.on("gifthere")and Onboard.on("gifts")and Onboard.on("corner")end
-- Slice N1 (SLICE-N1-PLAN 2): "Egg time!" (GiftChain's pullDue, TeachMarks' eggTime latches) has its own gate: the gift
-- chain and the egg corner it walks to, never `gifthere` (off by default now).
function Onboard.eggTimeOn()return Onboard.on("gifts")and Onboard.on("corner")end
-- Slice 5 (SLICE5-PLAN, R6): Onboard.on("handoff") is read through the client's OnboardHandoff.session() only (captured
-- once a session, at the crack or the needs' first ready); the server never reads it.
-- ── Retention slice 4: the R5 split (SLICE4-PLAN, "Revised after the architect review") ──────────────────────────────
-- order4 = pet -> the first gift -> the Bonus Egg card and its tuck -> the Favourite -> the deck tour -> the stamp book.
-- It builds on order3 (every order3 site stays as it is) and only for a save whose arm says so. The arm is saved once, in
-- the hello's own write (the needHi bit or the first pet award: both orders are the same up to it), never switched.
--   state.onboardArm   "order4" | "order3" | nil (not picked yet: the hello's write picks it)
Onboard.Arms=table.freeze({order4=true,order3=true})
Onboard.Salt="r5-2026-12"
-- Pure: the share of new saves in order4, 0..1, from a config value: a number 0..1; 1 < n <= 100 read as a percent;
-- true -> 1; false, nil, NaN, a negative, over 100 or anything else -> 0 (never through resolve: any non-boolean there
-- reads as on).
function Onboard.share(raw)
	if raw==true then return 1 end
	if type(raw)~="number"or raw~=raw or raw<0 or raw>100 then return 0 end
	if raw<=1 then return raw end
	return raw/100
end
-- 32-bit maths in doubles (no precision lost: each product stays under 2^53).
local function mul32(a,b)
	local al,ah=a%65536,a//65536
	local bl,bh=b%65536,b//65536
	return((((ah*bl+al*bh)%65536)*65536)+al*bl)%4294967296
end
-- Pure: the userId's salted hash in [0, 1) (FNV-1a over "<salt>:<userId>", then murmur3's finaliser).
function Onboard.unit(userId)
	local text=Onboard.Salt..":"..tostring(userId)
	local h=2166136261
	for i=1,#text do h=mul32(bit32.bxor(h,string.byte(text,i)),16777619)end
	h=bit32.bxor(h,bit32.rshift(h,16));h=mul32(h,0x85EBCA6B)
	h=bit32.bxor(h,bit32.rshift(h,13));h=mul32(h,0xC2B2AE35)
	h=bit32.bxor(h,bit32.rshift(h,16))
	return h/4294967296
end
-- Pure: the arm for this userId at this share. Same user, same arm, every server.
function Onboard.pickArm(userId,share)
	return if Onboard.unit(userId)<Onboard.share(share)then "order4"else "order3"
end
-- Server only (OnboardConfig): the share every pick reads; 0 until the config has loaded (or an owner override).
local order4Share=0
function Onboard.setShare(value)
	if not RunService:IsServer()then return false end
	order4Share=Onboard.share(value)
	return true
end
function Onboard.order4Share()return if RunService:IsServer()then order4Share else 0 end
-- Pure: has the save met its hello (the needHi bit saved, or a pet award)?
function Onboard.helloDone(state)
	if type(state)~="table"then return false end
	if state.lastPetAward~=nil then return true end
	local ok,has=pcall(function()return require(script.Parent.CoachMarks).has(state.coachMask,"needHi")end)
	return ok and has==true
end
function Onboard.armValid(state)return type(state)~="table"or state.onboardArm==nil or Onboard.Arms[state.onboardArm]==true end
-- Pure: the arm a write sets on `state`, or nil (none). hello: this write is the hello; order3: Onboard.order3On() and
-- picked: pickArm's answer, both frozen with the write's candidate. Only on a save in the course (owed the gift chain,
-- not graduated) with no arm: past the hello already (an older build's, or order3 off then) it is "order3", never a
-- switch mid-course; at the hello it is the pick.
function Onboard.armAt(state,hello,order3,picked)
	if order3~=true or type(state)~="table"or state.onboardArm~=nil then return nil end
	local ok,open=pcall(function()
		local view=require(script.Parent.GiftEggs).read(state)
		return view.owed==true and not require(script.Parent.TeachMarks).has(state.teachMask,"done")
	end)
	if not(ok and open==true)then return nil end
	if Onboard.helloDone(state)then return "order3"end
	if hello==true and Onboard.Arms[picked]then return picked end
	return nil
end
-- Is this save in order4 now? Its arm, and order3 on (off: the base order, whatever the arm).
function Onboard.order4For(state)
	return type(state)=="table"and state.onboardArm=="order4"and Onboard.order3On()
end
-- The one read of the orders for a save (every server context: the guard's and the gift's). -> order3, order4.
function Onboard.orders(state)
	local ok,order3=pcall(Onboard.order3On)
	order3=ok and order3==true
	return order3,order3 and type(state)=="table"and state.onboardArm=="order4"
end
-- Pure: the arm as the client's divergence sites read it (the owner snapshot): "order4" or "order3" from the save;
-- "order3" for a save past the hello with none (the server's armAt can only ever give it that); "wait" before the hello
-- (the hello's write picks it): order4-only steps wait, they never fall back to order3.
function Onboard.armOf(state)
	local arm=type(state)=="table"and state.onboardArm or nil
	if Onboard.Arms[arm or ""]then return arm end
	return if Onboard.helloDone(state)then "order3"else "wait"
end
-- The v3 brief's lead rides the v2 guide's prompts (BearNeeds reads both once a session).
function Onboard.leadOn()return Onboard.on("lead")and Onboard.on("guide")end
-- May a coach card that belongs to this part be shown and saved now? (CoachMarks.allows)
function Onboard.allows(part)return Onboard.on(part)end

-- The follow switch for this session: read once, at the first call, then the same answer until the session ends.
-- Call it when the tour would start (garden ready), not at boot: the attribute may not have replicated yet.
-- `who` keys the capture on the server (a Player or UserId); the client passes nothing. forget(who) on leave.
local SELF={}
function Onboard.sessionFollow(who)
	local key=if who==nil then SELF else who
	local value=captured[key]
	if value==nil then
		value=Onboard.on("follow")
		captured[key]=value
	end
	return value
end
function Onboard.forget(who)captured[if who==nil then SELF else who]=nil end
return table.freeze(Onboard)
