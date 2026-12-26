-- Live release (2026-11-30): wherever a note below says "the beta place or Studio" (X.PlaceId), read Shared.Places: the
-- beta AND live places, or Studio. Each flag here is still that feature's build ceiling on every place.
-- Build flags (redesign build plan 2026-11-13). Features=false hides the Features tab
-- and drops the Feature Egg from the hatch list; saved features keep rendering.
-- DayNight=false (batch 2026-11-13, W1) locks the garden clock to dusk: HollowClock.sample
-- returns the dusk state and the world keeps the WorldDusk lighting and sky.
-- Park=false (Pet Park K1, 2026-11-13) leaves GardenState without a ParkDirector: no playground
-- membership, slots or Play date, and the garden snapshot exactly as before. ON for the private
-- two-account test build (2026-11-13); confirm with Spencer before any public publish.
-- TestFreshSaves (TEST ONLY, Spencer 2026-11-13): true gives each private publish a fresh progress
-- store keyed by PlaceVersion (ProgressStore). v1 launch build (2026-11-17): false, so every
-- save persists in "EggDropLaunchV3" across updates. Never turn it back on in a public build.
-- PseudoLocale=true (v1 track C, text-fit check): UICopy.get returns every string ~35% longer
-- with accented letters in [brackets]. Studio only (UICopy ignores it outside Studio); keep false.
-- SecondPet (overnight 2026-11-14, slice E): the earned pet in collection bit 8 (account id `blip`).
-- ON since 2026-11-19 (v2 Bunny wiring, Sol): the slot now holds the Bunny (BunnyRigDefinition), free on
-- the 7th stamp or adopted for 400 Stars (EarnedPets.Rules). EarnedPets.enabled() also needs the rig.
-- WeeklyShelf=true (slice C): the Monday-reset spotlight shelf with 20% off; false hides it.
-- DeckNet* (deck network rework, artifacts/qa-2026-11-16c-v775/deck-network-plan.md): Ticks stamps the
-- sim tick on board events (S0, presentation data only); Stream sends the owner a 30 Hz snapshot
-- and runs the client clock in shadow (S1); Render draws the deck from it and moves the shared
-- Parts at 8 Hz (S2, needs Stream); Drop answers a tap at once and acks it, with a one-deep server
-- drop queue (S4); Ghost (S5) shows the tapped ball at once and lets the next tap go on its local
-- touch-down (needs Drop; off until verified in Studio). Off = today's path. The server stays authoritative.
-- SimCheck (client-run board B0, artifacts/qa-2026-11-17-v887/B0-plan.md): for the experience creator
-- only (anyone in Studio), the client replays three logged rounds through the shared BoardSim after
-- the loading screen and the server says whether its hashes match (one rail line). Proves a real
-- phone steps the shared sim to the server's bits. No board, save or other player is touched.
-- DeckClientSim (client-run board, B2-plan.md): field rounds run in lockstep on BoardRoundSim, stepped to
-- the owner's reported tick (ClientSimHost / ClientRoundDriver); the deck still draws the server's Parts
-- until B3. Studio only: ServerStorage attribute DeckClientSim = true turns it on at the next round reset.
-- False = today's server-run BoardSimulation.
-- DeckClientSimTesters (2026-11-17): lockstep rounds for Spencer's test accounts only (SimCheck.isOwner), so he
-- can feel the client-run deck on his phone before B4/B5 and the flag flip. Everyone else: today's path.
-- WelcomeClientSim (beta 54, artifacts/qa-2026-11-29-beta54/DECK-LAG-PLAN.md): the build ceiling for the Welcome round
-- on the client sim (lockstep, as fields). Also needs lockstep on for the player (ClientSimHost.enabled), Onboard
-- "opener" and the server's switch (WelcomeSimConfig: welcome_client_sim true or "testers"; missing = OFF). Read once
-- per Welcome round. false: the Welcome round runs on the server exactly as before.
-- SimCheck off for launch (Spencer 2026-11-17): phone and PC matched the server on v903; the
-- owner-only check has done its job. True again re-runs it for SimCheck.isOwner accounts.
-- Alive* (ALIVE-BUILD-PLAN-2026-11-22): the build ceiling for springs, menu rises, the close plate and the
-- wind; AliveLife (ALIVE-LIFE-BUILD-PLAN-2026-11-22) for the garden life (petals, bubbles, birds, butterflies). Each also needs the beta place or Studio (Alive.PlaceId) and the server's switch (AliveConfig).
-- AliveWindbed (beta 17, WORLD-ALIVE-LOOK 1.3 D): the continuous wind bed; its switch alone is OFF when missing.
-- LevelsMatter (V3-LEVELS-BUILD-PLAN-2026-11-22): the build ceiling for levels, gates, medals and deck juice. Also
-- needs the beta place or Studio (Levels.PlaceId) and the server's switch (LevelsConfig). Missing = off.
-- GardenDash (V3-DASH-BUILD-PLAN-2026-11-22): the build ceiling for the pet race. Also needs the beta place or
-- Studio (Dash.PlaceId) and the server's switches (DashConfig: garden_dash, garden_dash_prizes). Missing = off.
-- AeroWorld (WORLD-PLAN-2026-11-22 section 9): the build ceiling for the client's Frutiger Aero look. Also needs the
-- beta place or Studio (Aero.PlaceId) and the server's switch (AeroConfig: aero_world). Missing = off.
-- ThingsToDo (V3-THINGS-TO-DO-PLAN-2026-11-22): the build ceiling for the Things to do tile, page, trail and tips. Also needs
-- the beta place or Studio (Things.PlaceId) and the server's switches (ThingsConfig: things_to_do, things_tips). Missing = off.
-- GardenFinds (V3-FINDS-BUILD-PLAN-2026-11-22): the build ceiling for the lawn sparkles that pay Smarts. Also needs the beta
-- place or Studio (Finds.PlaceId) and the server's switch (FindsConfig: garden_finds). Missing = off.
-- IslandBounds (WORLD-PASS-2026-11-22 item 5): the build ceiling for the wall top-ups at the climbable slope feet and the
-- safe-spot return. Also needs the beta place or Studio (IslandBounds.PlaceId) and the server's switch (IslandBoundsConfig:
-- island_bounds). Missing = off.
-- FirstSessionFunnel (funnel fix 2026-11-23): the onboarding funnel and first-session custom events
-- (FirstSession.lua). False logs nothing: FirstSession.new returns nil, as in Studio.
-- OnboardingV3 (ONBOARDING-V3-PLAN-2026-11-23): the build ceiling for follow the Bear, the need bubbles and the Sleepy
-- Nest. Also needs the beta place or Studio (Onboard.PlaceId), Things to do on, and the server's switches (OnboardConfig:
-- onboard_follow, onboard_needs, onboard_nest). Missing = off.
-- GardenHour (GARDEN-HOUR-BUILD-PLAN-2026-11-23): the build ceiling for the one-hour day and night. Also needs the beta
-- place or Studio (GardenHour.PlaceId), the Aero look on, and the server's switch (GardenHourConfig: garden_hour).
-- Missing = off. Never touches DayNight.
-- PetCatchup (beta (12) QA G1): the build ceiling for pets hopping to their owner when far or stuck. Also needs the beta
-- place or Studio (PetCatchup.PlaceId) and the server's switch (CatchupConfig: pet_catchup). Missing = off.
-- Hush (HUSH-GREYBOX-BUILD-PLAN, artifacts/qa-2026-11-23-beta14): the build ceiling for the cave passage, the Underway and the
-- Hush greybox. Also needs the beta place or Studio (Hush.PlaceId) and the server's switch (HushConfig: garden_hush).
-- Missing = off: the cave stays blocked and nothing is built.
-- Hush = false (2026-11-24, architect): retired with Spencer's upper-tier direction; its code stays until the tier is
-- approved, then goes. Tier (UPPER-TIER-BUILD-PLAN, artifacts/qa-2026-11-24-beta15): the build ceiling for the upper
-- tier greybox. Also needs the beta place or Studio (Tier.PlaceId) and the server's switch (TierConfig: garden_tier).
-- FreshSaveCommand (beta (12) QA T1): the owner's /freshsave and /freshsave restore (ProgressKey, FreshSave). Also needs
-- the beta place and universe, or the in-memory store (Studio). Missing = off: every save is player_<id>, as before.
-- WorldFeel (beta 14 QA W4): the build ceiling for the lower arrival camera, the zoom cap, the haze and the walk speed
-- test. Also needs the beta place or Studio (WorldFeel.PlaceId) and the server's switches (WorldFeelConfig: world_feel,
-- world_walk). Missing = off.
-- PlayerScale (artifacts/player-scale-2026-11-26/PLAN.md): the build ceiling for drawing the avatar smaller so the world
-- reads bigger. Also needs the beta place or Studio (PlayerScale.PlaceId). Missing = off: scale 1, nothing touched.
-- CliffDen (CLIFF-DEN-ISLAND-SCOPE): with the WorldBeta pack mounted (under Tier's ceiling), true swaps in the sculpted
-- island (the cliff path, the Play Den's room, the terrace top: DenLayout's step B); false swaps only the cave's bars
-- out of the palette (no room then: step A's pocket is retired, so the den and the terrace stay closed). Either way the
-- bars hide while the den is open. No pack: the live island.
-- PlayDen (PLAY-DEN-BUILD-PLAN, artifacts/qa-2026-11-24-beta16): the build ceiling for the Play Den (the cave as the games
-- room). Also needs the beta place or Studio (PlayDen.PlaceId), the server's switch (DenConfig: play_den, missing = on) and the
-- island's sculpt (CliffDen) for its room.
-- ParkHollow (WORLD-ALIVE-LOOK section 2, 2026-11-25): the second park becomes the Hollow (a round glade backed into the
-- cliff, no kerb). Shared layout data read at require time, so it is a place gate only, no server switch: the beta
-- place or Studio (Shared.Places since the live release). false, or any other place, keeps the old grove park exactly.
-- Growth cuts (GROWTH-CUTS-LOOK 2026-11-25, live G1, ported 2026-11-25), each false = the game before them. On the beta
-- an onboarding v3 part that owns the same moment wins while its switch is on (artifacts/growth-2026-11-26/PORT-TO-BETA.md):
-- TomorrowStrip: the TOMORROW chips on every field-round results screen and one garden rail line a session
-- (Onboard.on("nest") on: the v3 Coming up strip and the nest ticket instead).
-- GardenTourCut: new players get one "say hi" rail line instead of the four "Your garden" cards (Show tips again keeps them)
-- (follow the Bear on: the need bubbles instead).
-- StarterBonus: +12, +4, +4 Welcome bonus on a new save's first three field rounds (StarterBonus.lua) and the
-- results nudge line ("{egg}: you have enough!").
-- G2 first session (G2-FIRST-SESSION-LOOK 2026-11-25, live G2, ported 2026-11-25), each false = the game before them:
-- PetTrail: paw prints from the player to the pet, a ring at the pet and a screen-edge chip, with the say-hi line (on the
-- beta with follow the Bear on: when the garden step would have opened, before the need bubbles' own prints).
-- FirstHelloBonus: the first paid pet on a new save pays +2 more ("First hello! +3 ★"), once per save (FirstHello.lua).
-- RoundTwoNudge: the round-two pill after the first toy; a tap starts a round (the need bubbles on: the deck bubble instead).
-- ToyPillCopy: "Hatch a toy for {pet}" / "A toy for {pet}" instead of "Hatch your first egg" / "Your first egg".
-- CalmFirstDeck: the Welcome round's deck shows the board, Next, the egg and the coach card only (DeckCalm.lua).
-- TierPets (WORLD-FINISH-LOOK slice A, 2026-11-25): the build ceiling for pets following their owners up the cliff path,
-- onto the terrace and back. Also needs Tier's ceiling (the beta place or Studio), the tier open, the pet catch-up switch
-- and the server's switch (TierPetsConfig: garden_tier_pets, missing = on). false: pets wait at the path's foot.
-- ParkTopLawn (WORLD-FINISH-LOOK slice B, 2026-11-25): the second park moves up to the terrace (the Top Lawn) and the
-- Hollow's spot becomes the Paw Glade. A place gate like ParkHollow (shared layout data read at require time): the beta
-- place or Studio. Membership up there also needs the TierPets gate; ParkMount builds the Top Lawn only with the
-- island's sculpt (CliffDen). false: the Hollow exactly as before (the old site spec stays behind this for one beta);
-- the terrace's greybox clump and the pets' rest spots up there stay where slice B put them either way (beta only).
-- ThisWeek (GARDEN-PLAY-BRIEF-2 section 8, Spencer 2026-11-26): the build ceiling for the "This week" wardrobe pick, one
-- recolour a week at its full price on a stated cycle (ThisWeek.lua). Also needs the beta place or Studio
-- (ThisWeek.PlaceId) and the server's switch (ThisWeekConfig: this_week). Missing = off: no weekly row listed or sold.
-- DailyRack (artifacts/qa-2026-11-28-rotation/ROTATION-BRIEF.md, ARCH-REVIEW-ROTATION): the build ceiling for the daily
-- Outfit Egg rack, its onboarding gift and the Paint Egg's daily odds / no-pity switches (DailyRack.lua). Also needs the
-- beta place or Studio (DailyRack.PlaceId) and the server's switches (RackConfig: daily_rack, look_daily, look_nopity).
-- Missing = off: no rack, no Outfit gift, the gift chain and the Paint Egg exactly as before. Live never opens it.
-- DeckAimGoals / DeckDirectHit (2026-12-02 "Aim pays", artifacts/deck-difficulty-2026-12-02/APPROACH.md): Medium rounds deal
-- their own goals (FieldObjectives.AimGoals: zoned, a centre goal in every layout) and a dropped ball that merges with
-- its match on first contact gets a "Direct hit!" callout. false = today's Medium goals / no callout.
-- DeckStars (deck v2 slice 2, DeckStars.lua): a won round is rated Goals / Tidy / Sharp and pays 6 +2 +2.
-- DeckBests (deck v2 slice 3, DeckBests.lua): the best score and stamps per layout, heat and goals, with "New best!".
-- DeckDaily (deck v2 slice 5, DeckDaily.lua / DeckDailyBoard): one shared 36-drop Daily a game day, Here + Top today boards.
-- DeckPhoneText (Fable PHONE-READABILITY, Spencer 2026-12-03 "make sure everything is readable on mobile"): the phone results
-- card (glyph stamps, foot note, short payout rows, one-line goals), the picker's ink-on-yellow, Today's board at phone size.
-- DeckDailyEgg (Fable WEEKLY-DAILY-EGG "Revised 12-03", needs DeckDaily): finish the Daily on 5 game days of one quest
-- week, win or miss, and one free Paint Egg is banked (0 to 3, never expires), hatched through the rack's Paint Egg in its
-- free mode. Save: optional `deckDailyWeek` / `deckDailyEggs`, never part of HatchProgress.valid. false = exactly today:
-- no pips, no counting, nothing saved, a free pull refused NotReady.
-- DeckHardAim (2026-12-03, Spencer "yes" to the Hard spam fix; Fable's pick): Hard deals Medium's aim goals (+ its third)
-- and pays ×2 (HeatPayout.tenths), so wall-tapping stops out-earning Medium and careful play is worth more on Hard.
-- DeckEasyAim (2026-12-03, Spencer "Go" on the Easy fix): after a save's first 5 rounds, Easy deals its own gentler aim
-- goals (FieldObjectives.AimGoalsEasy), so wall-tapping Easy (84% wins, 5.1 Stars a round) stops out-earning Medium.
-- DeckLearn (Fable DECK-V2-LEARN, artifacts/qa-2026-12-03-beta77; Spencer "Yes" to teaching each deck v2 feature once):
-- four one-time moments, presentation only (DeckLearn.lua): the results card walks the three stars once (coach bit
-- starsLearn), Easy's aim goals get a goal-card line and an "Aim your drops!" callout on a save's first three aim rounds
-- (stats.rounds 5 to 7) and a miss note, the Daily gets an opening note on round 5's card and a NEW! sticker and line on
-- the picker until the first Daily is finished (snapshot dailyPlayed), and the first V's "Big one!" grows into three
-- beats once (coach bit jackpotLearn). Nothing blocks input. false = exactly today: no moment, no bit sent.
-- PalEgg (artifacts/pals-2026-12-26/PLAN.md): the build ceiling for the six pals and the Pal Egg (PalEgg.lua). Also needs the
-- server's switch (RackConfig: rack_pals). false until the commit that adds the pals' mesh ids: no pet joins PetCatalog.active,
-- no pal rig is loaded, no snapshot key, no tile. Read once at require (PetCatalog, PetRigDefinitions).
return table.freeze({PalEgg=false,DeckLearn=true,DeckEasyAim=true,DeckHardAim=true,DeckDailyEgg=true,DeckPhoneText=true,DeckDaily=true,DeckBests=true,DeckStars=true,DeckAimGoals=true,DeckDirectHit=true,NestTuckClock=true,PetTrail=true,FirstHelloBonus=true,RoundTwoNudge=true,ToyPillCopy=true,CalmFirstDeck=true,TomorrowStrip=true,GardenTourCut=true,StarterBonus=true,FirstSessionFunnel=true,FirstSessionV4=true,ReturnVisit=true,SimCheck=false,DeckClientSim=true,DeckClientSimTesters=true,WelcomeClientSim=true,Features=false,DayNight=false,Park=true,TestFreshSaves=false,PseudoLocale=false,SecondPet=true,WeeklyShelf=true,
 DeckNetTicks=true,DeckNetStream=true,DeckNetRender=true,DeckNetDrop=true,DeckNetGhost=true,
 AliveSprings=true,AliveMenus=true,AliveClose=true,AliveWind=true,AliveLife=true,AliveScene=true,AliveSnack=true,AliveWindbed=true,
 -- AliveAsmr (ASMR-AND-SCALE-LOOK 1, 2): the ASMR hatch sounds and the vibration (HatchAsmr, Haptics); beta and Studio only.
 AliveAsmr=true,
 -- AliveWobble (beta 34, GARDEN-PLAY-BRIEF 3): the Wobble Egg on the crag; beta and Studio only.
 AliveWobble=true,
 -- AliveBalls (GARDEN-PLAY-BRIEF 1): the three Bumble balls everyone and the pets can kick; beta and Studio only.
 AliveBalls=true,
 -- AliveCrunch (GARDEN-PLAY-BRIEF 2026-11-26 section 2): the crunchy toys round the garden (client only); beta and Studio only.
 AliveCrunch=true,
 -- AliveAir (GARDEN-PLAY-BRIEF 2026-11-26 section 4): the drift lanterns and seed fluff (client only); beta and Studio only.
 AliveAir=true,
 -- AliveFruit (GARDEN-PLAY-BRIEF-2 section 5): the 3D fruit, the tree shake, the five-bite snack and its server-granted
 -- Heart XP (GardenFruit, FruitHost); beta and Studio only.
 AliveFruit=true,
 -- AliveKeepOut (GARDEN-PLAY-BRIEF-2 section 4): pets go round the garden's solid props (GardenKeepOut); beta and Studio.
 AliveKeepOut=true,
 -- AliveAeroHatch (AERO-JUICE-BRIEF beta 36, section 3): the Aero hatch screens (HatchAero); beta and Studio only.
 AliveAeroHatch=true,
 -- AliveDeckJuice (AERO-JUICE-BRIEF 2): the Pocket Deck juice pass (AeroJuice, AeroUI); beta and Studio only.
 AliveDeckJuice=true,
 -- AlivePet2 (ONBOARDING-V3-BRIEF section 4): the cuter petting screen (PetCuddle, PetCuddleUI); beta and Studio only.
 AlivePet2=true,
 -- AlivePaint (PAINT-SHINE-DRESS-PLAN): Dress up, the renames and the paint pots; beta and Studio only.
 AlivePaint=true,
 -- AliveDeckFeel (DECK-FEEL-BRIEF, beta 40 notes 9-17): the Pocket Deck feel pass (DeckFeel); beta and Studio only.
 AliveDeckFeel=true,
 -- AliveMusic2 (MUSIC-BRIEF 3 and 4, qa-2026-11-28-music): the v2 music (MusicTracks); beta and Studio only.
 AliveMusic2=true,
 -- AliveDeckGlass (DECK-AERO-BRIEF, qa-2026-11-28-beta44): the Pocket Deck's glass HUD (DeckGlass); beta and Studio only.
 AliveDeckGlass=true,
 -- AliveGrove (GROVE-BUILD-PLAN, qa-2026-11-28-grove): the Hidden Grove round the island (GroveWorld); beta and Studio only.
 AliveGrove=true,
 -- AliveInfoCard (INFO-CARD-BRIEF, qa-2026-11-29-beta52): the glass info card and its "?" discs (InfoCard); beta and Studio only.
 AliveInfoCard=true,
 -- AliveFreshBadge (PLAN-ONE-ENTRY C, qa-2026-11-29-beta55): NEW until tapped (FreshBadges: card stickers, swatch and roll-up
 -- dots); beta and Studio only. Off: no badge or dot anywhere (the server still records rack.fresh).
 AliveFreshBadge=true,
 -- AliveMine / AliveCome / AlivePetcam (garden slice G1, artifacts/qa-2026-12-09/SLICE-G1-PLAN.md): the heart over my
 -- own pet (PetMineMarker), the pet coming to me (call, stand still, arrival: GardenCome, PetCome) and the pet-weighted
 -- camera (PetCamera inside CameraClamp). Their switches' missing value is OFF (Alive.Defaults), so live is unchanged.
 AliveMine=true,AliveCome=true,AlivePetcam=true,
 -- AliveDeckFeel2 (DECK-FEEL2-PLAN, qa-2026-12-09): the merge feel pass (DeckFeel2); beta and Studio only, needs
 -- AliveDeckJuice too. Its switch's missing value is OFF (Alive.Defaults).
 AliveDeckFeel2=true,
 -- AliveGuests (slice V1, artifacts/qa-2026-12-15-beta89/SLICE-V1-PLAN.md): the garden guests (GuestDirector, GuestClient).
 -- With no config key the switch is on in the beta place and Studio, off on live (Alive.BetaDefaults).
 AliveGuests=true,
 -- AliveGrow / AliveMoments (slices G2 and M1, artifacts/handoff-2026-12/PLAN-G2-M1-R1.md): Growing up (GrowState,
 -- GrowClient) and the cute moments. With no config key each is on in the beta place and Studio, off on live.
 AliveGrow=true,AliveMoments=true,
 -- AliveGuestMine (retention slice 13a, artifacts/handoff-2026-12/PLAN-RETENTION.md): your other pal as one of the
 -- garden guests (GuestClient, client only). With no config key on in the beta place and Studio, off on live.
 AliveGuestMine=true,
 -- AlivePalCard (retention slice 12a, artifacts/handoff-2026-12/PLAN-RETENTION.md): the PalCard writer (PalCard, server
 -- data only). With no config key on in the beta place and Studio, off on live.
 AlivePalCard=true,
 -- AliveTogether (retention slice 14, artifacts/handoff-2026-12/PLAN-RETENTION.md): the Together Star (TogetherState,
 -- TogetherHost). With no config key on in the beta place and Studio, off on live.
 AliveTogether=true,
 -- AliveTreats (retention slice 11 v1, artifacts/handoff-2026-12/PLAN-RETENTION.md): treats to a friend's pal in this
 -- server (TreatState, TreatHost, TreatClient). With no config key on in the beta place and Studio, off on live.
 AliveTreats=true,
 -- AliveSprout and AlivePalPage (batch 2 lane A, artifacts/handoff-2026-12/PLAN-2.md): the sprout pot (PotState, PotHost,
 -- PotClient) and the Pets page's chips and goodbye (CompanionsHub, PalGone). With no config key on in the beta place and
 -- Studio, off on live.
 AliveSprout=true,AlivePalPage=true,
 -- AliveWish, AliveMoments2 and AliveGuestsGolden (batch 2 lane B, artifacts/handoff-2026-12/PLAN-2.md): the wishing star
 -- (FindsHost, WishClient), cute moments 2a (MomentsClient, PetPeek) and the golden guest (GuestDirector, GuestClient). With
 -- no config key on in the beta place and Studio, off on live.
 AliveWish=true,AliveMoments2=true,AliveGuestsGolden=true,
 -- AliveRareLook (batch 2 lane C, artifacts/handoff-2026-12/PLAN-2.md "Rare look"): the garden's rare look (PetMaterialCues
 -- with RareLook, the inspect card's gem and Rarest line). With no config key on in the beta place and Studio, off on live.
 AliveRareLook=true,
 -- StoreHatch3 (batch 2 lane C, PLAN-2 "Hatch x3"): the build ceiling for the Hatch x3 pass's switch (StoreCatalog,
 -- StoreConfig `store_hatch3`, off everywhere when missing). The pass itself is id 0 until Spencer creates it.
 StoreHatch3=true,
 -- PetScale (G1 part 1): the build ceiling for the pet size knob (PetScale, PetScaleConfig). Default 1 = today's size.
 PetScale=true,
 LevelsMatter=true,GardenDash=true,AeroWorld=true,ThingsToDo=true,GardenFinds=true,IslandBounds=true,OnboardingV3=true,GardenHour=true,
 -- RareHatchAnnounce (server-wide rare hatch, 2026-11-30; Spencer: "something quick to build and push to live is server
 -- wide rare hatch notifications etc"): the kill switch for the chat line and star burst when anyone hatches an Epic or
 -- Sparkle item (HatchAnnounce). No place gate: live and beta. Also the server's switch (HatchAnnounceConfig:
 -- rare_hatch_say). Missing = on. false: no line, no burst, nothing sent.
 RareHatchAnnounce=true,
 PetCatchup=true,FreshSaveCommand=true,Hush=false,WorldFeel=true,PlayerScale=true,Tier=true,PlayDen=true,ParkHollow=true,CliffDen=true,TierPets=true,ParkTopLawn=true,ThisWeek=true,DailyRack=true})
