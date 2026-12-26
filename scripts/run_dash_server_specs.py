"""Run the Garden Dash server and client specs (slices S6, S7) in the Luau command line tool, with Roblox mocks (no Studio).

    python scripts/run_dash_server_specs.py [path to luau.exe] [base commit] [live commit] [v1203 commit]
    DASH_SPECS="ParkDirector MedalEggs" ...   other specs by name (some need engine parts the mocks do not have)

Bundles src/shared and src/server of this tree, plus the same folders of two commits read with git: `base` (the
commit this slice starts from, for the off-parity JSON) and `live` (the published build, for the cross-version
save check). Each tree has its own module cache and its own `game`; the mocks (offline_roblox.luau) are shared.
The specs are the same files Studio runs from ZZSpecs; DashCrossVersion.spec needs the two old trees, so it is
offline only.
Live release (2026-11-30): a fourth tree, `v1203` (default hotfix/v1203, what live runs today), for RollbackV1203 and
ExistingSaves.
"""
import json
import os
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LUAU = str(Path(sys.argv[1]).resolve()) if len(sys.argv) > 1 else str(ROOT / "build/luau-cli/luau.exe")
BASE = sys.argv[2] if len(sys.argv) > 2 else "46ab954"
# Live v1211 (2026-12-13): slice H + retention fixes, the build live runs (slice 6's cross-version spec loads on it).
LIVE = sys.argv[3] if len(sys.argv) > 3 else "ed2c349d"
# Live release (2026-11-30): the build live runs today (hotfix/v1203), for the rollback and existing-save specs.
V1203 = sys.argv[4] if len(sys.argv) > 4 else "hotfix/v1203"
ONLY = os.environ.get("DASH_SPECS", "").split()
SPECS = ["FirstSessionV4", "Retention3Server", "Retention4Server", "Retention5Server", "GardenG1Server", "DeckAimGoals", "DeckEvents", "DeckStars", "DeckStarsAward", "DeckBests", "DeckDaily", "DeckDailyEgg", "Dash", "DashConfig", "DashWire", "DashDirector", "DashState", "DashPrize", "DashGating", "DashHost",
         "DashOffParity", "DashCrossVersion", "CloseProgress", "GardenHour", "GardenHourBook",
         # Beta (12) QA quick fixes: pet catch-up (G1), the fresh-save key switch (T1), finds near the player (G2).
         "PetCatchup", "CatchupConfig", "GardenState", "ProgressKey", "FreshSave", "FindsState", "FindsHost",
         # Garden life round 3 and the nest remodel (beta 12 QA O2): the nest's spot and the pets kept off it.
         "NestSpot",
         # Beta (12) QA Dash and Deck UI: the start grid (U5).
         "DashGrid",
         # The Hush greybox (HUSH-GREYBOX-BUILD-PLAN): the gate and data, the switch, the host; the island edges it extends.
         "Hush", "HushConfig", "HushHost", "IslandBounds", "IslandBoundsHost",
         # The upper tier, greybox T0 (UPPER-TIER-BUILD-PLAN).
         "Tier", "TierConfig", "TierHost",
         # The Play Den, step A (PLAY-DEN-BUILD-PLAN).
         "PlayDen", "DenConfig", "DenHost",
         # The egg corner (EGG-CORNER-BUILD-PLAN): its numbers and switches.
         "EggCorner",
         # The Sleepy Nest landmark (NEST-LANDMARK-LOOK): its numbers and states.
         "NestLandmark",
         # Beta (17) QA U8: the care hold the owner never asked for (forced), offline too.
         "GardenCare",
         # Beta 17 world (WORLD-ALIVE-LOOK): the Dash fete set and the river stones.
         "DashFete",
         # The park sites and the Hollow (WORLD-ALIVE-LOOK section 2): the pinned arrival and grove, the multi-site director.
         "ParkSites", "MultipleParks", "ParkDirector",
         # The Top Lawn's toys x1.25 (ROUND7-LOOK 7): every k = 1 site pinned, the scaled toys, seats and slots.
         "ParkToyScale",
         # Beta (34) QA: park walks go round the toys (ParkRoute), every leg on every site walked.
         "ParkRoute",
         # The cliff path / Play Den / terrace top (CLIFF-DEN-ISLAND-SCOPE): the beta's server-start swap and its data.
         "CliffDen",
         # Live growth cuts G1 + G2, ported to the beta (PORT-TO-BETA.md): the Welcome bonus and the first hello (pure
         # and the HatchProgress fixture).
         "StarterBonus", "FirstHello",
         # Pets go up and the Top Lawn (WORLD-FINISH-LOOK slices A and B).
         "TierPets",
         # The world finish art (WORLD-FINISH-ART-BUILD.md): the mount and its data.
         "WorldFinish",
         # The hill's sound zones and night (WORLD-FINISH-LOOK slice F).
         "HillNight",
         # Beta 34 QA Pocket Deck: the goals as plain instructions (GoalWords).
         "GoalWords",
         # Bumble balls (GARDEN-PLAY-BRIEF 1): the shared sim, the checks and the blend maths; the host and the pets' bunt.
         "BumbleBalls", "BumbleBallHost",
         # GARDEN-PLAY-BRIEF-2: pets go round the garden's solid props (GardenKeepOut); the fruit's Heart XP (GardenFruit).
         "GardenKeepOut", "GardenFruit",
         # AERO-JUICE-BRIEF (beta 36) section 3: the Aero hatch screens' palettes, contrast, bubbles and switch.
         "HatchAero",
         # "This week" (GARDEN-PLAY-BRIEF-2 section 8): the weekly wardrobe pick's rotation, prices, listing and purchase.
         "ThisWeek",
         # Onboarding v3 brief (qa-2026-11-27-beta37) section 2: the glow steps' pure rules (TrailGlow).
         "TrailGlow",
         # The petting screen (ONBOARDING-V3-BRIEF section 4, switch pet2): the heart, the lean, the mitten, the spots.
         "PetCuddle",
         # Paint, Shine, Dress (PAINT-SHINE-DRESS-PLAN): the pot rules and request order, the save path, the live and base
         # builds loading a save with pots, and the words.
         "PaintPotState", "PaintPotProgress", "PaintPotCrossVersion", "PaintCopy",
         # Onboarding v3 brief section 1 (qa-2026-11-27-beta37): the lead's shared rules and the server's garden pet.
         "PetLead",
         # Onboarding v3 brief section 3: the one-time welcome gift (the rules, the save path, the request order) and
         # the live and base builds loading a save that holds the flag.
         "WelcomeGift", "WelcomeGiftCrossVersion",
         # The onboarding fun pass section 2 (Onboard "gifts"): the gift chain's free eggs (the rules, the save path, the
         # Snack's gift buy, the guard, a malformed field, the request order) and the live and base builds loading them.
         "GiftEggs", "GiftEggCrossVersion",
         # Beta (60) note 11: the free-egg bubble on a rejoin (the Paint gift had no tile with the colour system on).
         "GiftRejoin",
         # GIFT-ART-BRIEF (beta 40): the chip, ribbon, card, paint wipe and nest Peek's pure rules.
         "GiftArt",
         # Onboarding part 2 (qa-2026-11-27-beta40, ARCH-REVIEW-P2 1): the coach mask with lesson C's menuSeen bit.
         "CoachMask",
         # Teach more (qa-2026-11-27-beta42, ARCH-REVIEW-TEACH): the lessons remembered (teachMask), and older builds keeping it.
         "TeachMarks", "TeachMarksCrossVersion",
         # Onboarding shorter (qa-2026-11-28-beta44, ARCH-REVIEW-SIMPLIFY Q1 and 1): the deck tour's untouched round.
         "TourRound",
         # The daily rack (qa-2026-11-28-rotation, ARCH-REVIEW-ROTATION): the Outfit Egg's pure rules, its save path and
         # the Outfit gift, the Paint Egg's daily splash and no pity, and the live and base builds loading a rack save.
         "DailyRack", "RackEgg", "RackCrossVersion",
         # DECK-AERO-BRIEF (qa-2026-11-28-beta44, switch deckglass): the glass palette from every plate (the brief's
         # 25-plate table, the rule for plates without a row), the contrast floors, the recipe, pill states and motion.
         "DeckGlass",
         # The daily rack, lane C (wear and finishes): the closet's rules and the server's refusal, and older saves keeping
         # their clothes in the closet.
         "WardrobeCloset", "ClosetCrossVersion",
         # Rotation slice 2, lane A (ROTATION-2-BRIEF, ARCH-REVIEW-ROTATION-2): the three switches, Angel Wings, the Toy
         # Colour Egg and the Deck Egg (odds against 100k rolls on 30 days each), toySkinWear, the deck closet, the caps.
         "RackSlice2",
         # Beta (46) note 12: the fruit's little training boost (the rule, the save, the transaction, the host) and older
         # builds loading a save that holds it.
         "FruitBoost", "FruitBoostCrossVersion",
         # Onboarding guardrails (qa-2026-11-29-beta52): the Welcome failsafe, the tuck waiver, the watchdog, the stuck
         # sessions, reconciliation at load, Skip the tips' bits and the welcome gift when the course is ended.
         "OnboardGuard",
         # Beta 60 review: the daily stamp card (a brand-new save under `order3` may stamp on day 1).
         "StampCard",
         # Beta 54 note 5 (TOY-EGG-PLAN): the daily Toy Egg's switch, deal, odds, grant, refusals and fixed path.
         "ToyEgg",
         # Beta 54 deck lag fix (qa-2026-11-29-beta54/DECK-LAG-PLAN.md): the Welcome round on the client sim (the opener on
         # the shared sim's aim grid, the Welcome host, field parity with the live build, the switch, the server's clocks,
         # whole Welcome rounds through the client path at 0-300 ms with jitter and loss).
         "WelcomeClientSim",
         # The colour system (qa-2026-11-29-beta54/COLOUR-SYSTEM-PLAN.md, switch rack_colours): the frozen catalogue, the
         # daily deal and its per-tier rates, the save path (the Paint Egg, paintWear, lookBuy NotReady, Guard) and the
         # live and base builds loading a save with rack.paint.
         "ColourCatalog", "PaintRack", "PaintEgg", "PaintCrossVersion",
         # Beta (62) row 10: the blush follows the body colour (PetPalette.blushFor, the cheek rest, the cut-out tint).
         "PetBlush",
         # NEW until tapped, the server lane (qa-2026-11-29-beta55/PLAN-ONE-ENTRY.md B, "Revised"): rack.fresh's one hook
         # in transact, rackSeen in memory and its merges, the wear clears, a malformed list, and older builds keeping it.
         "RackFresh", "FreshCrossVersion",
         # Beta 61 row 12: hatching away from the machine brings the player there first (the rules, the spot, the host).
         "MachineSummon",
         # Beta 61 row 15: the pet names catalogue and the Names Egg (40 pieces in its pool, PoolVersion 2).
         "PetNames",
         # Server-wide rare hatch (2026-11-30, Spencer: "server wide rare hatch notifications"): the threshold, words, queue,
         # the hits from the eggs' odds and records, the host's sends and the switch.
         "RareHatch",
         # Live release (2026-11-30): Shared.Places and every feature gate on it (beta and live on, a third place off).
         "Places",
         # Live release (2026-11-30): v1203 saves load graduated on this build (config loaded or not), and v1203 keeps this
         # build's fields on a rollback (both against the hotfix/v1203 tree).
         "ExistingSaves", "RollbackV1203",
         # Test unlock (2026-11-30, Spencer: "we should always have access to everything in testing"): the owner's /unlockall
         # refuses on live and for a non-owner, grants everything on the beta and in Studio, and v1203 keeps it on a rollback.
         "TestUnlock",
         # Slice H (artifacts/audit-2026-12-13/SLICE-H-PLAN.md): the save lockout repair and its SaveLoad event, the lease
         # timings, the store's re-checks and announce, the switch snapshot.
         "SliceH",
         # Retention slice 6 (SLICE6-PLAN): Days together, the night-one pal, the days bank; and the live build v1211
         # loading a slice 6 save (its days, rack.last.src and nest.gift kept; a stored pal pays its Stars).
         "Retention6Server", "Retention6CrossVersion",
         # Retention slice 7 (SLICE7-PLAN): invites (the join read, the record on a new save, the switches, the landing
         # one-shots, the client action's caps, Beat's label); and the live build v1211 keeping `invite` and bit 26.
         "Invite7Server", "Invite7CrossVersion",
         # Slice N1 (artifacts/qa-2026-12-15-beta89/SLICE-N1-PLAN.md): the owner's test replies (TestReply, the configs'
         # readback, InviteHost's say), gifthere off by default and Egg time! on its own gate.
         "SliceN1Server"]
# Slice V1 (artifacts/qa-2026-12-15-beta89/SLICE-V1-PLAN.md): the garden guests (GuestCast, GuestSchedule, GuestDirector,
# GuestBake, the `guests` default).
SPECS += ["GuestsServer"]
# Slice G2 (artifacts/handoff-2026-12/PLAN-G2-M1-R1.md G2): Growing up's stages, save field, hook, switch and token; and the
# live build v1211 keeping `grow`.
SPECS += ["GrowServer", "GrowCrossVersion"]
# Slice R1 (PLAN-G2-M1-R1 R1): Glimmer's odds, pool key and roll; the glimmer word; party/share defaults; rare_photo.
SPECS += ["RareHatchR1"]
# Slice M1 (PLAN-G2-M1-R1 M1): the cute moments' server half (the zoomies decided from server-seen causes, its cooldown,
# lap points through the checks; the 20 s hold through the real GardenIntent listener; /moment; pet_moment).
SPECS += ["MomentsServer"]
# The retention Comeback slice: the `comeback` switch (live off, beta and Studio on), day 14's gated Outfit Egg, and the
# live build v1211 keeping days.eggs.outfit.
SPECS += ["ComebackServer", "ComebackCrossVersion"]
# Retention slice 9, away finds: the `awayfinds` switch, AwayState's tiers and fail-closed read, the pay at load, the
# farm and the lock, the tap's seen on the renew, AwayHost; and the live build v1211 keeping `away`.
SPECS += ["AwayServer", "AwayCrossVersion"]
# Retention slice 12a (PLAN-RETENTION 12a): the PalCard writer (switch, card shape and size, throttle, Ready gate, the
# leave write, errors, userIds, the fail-closed read).
SPECS += ["PalCardServer"]
# Retention slice 14, Together (PLAN-RETENTION 14): the switch, the award's Star (friend only, 30 s, 5 a day, the rollover,
# a retry paying once, the frozen friend check, the caps, fail closed), TogetherHost's cache, /together, the client row; and
# the live build v1211 keeping `together`.
SPECS += ["TogetherServer", "TogetherCrossVersion"]
# Retention slice 8, pings (PLAN-RETENTION 8): the switch off everywhere, the value and key, due time and quiet hours,
# the daily and weekly caps and the refund, the 3-unanswered structure, the ask rules, the fail-closed read, PingHost (join
# delete, launch whitelist, reports, leave write after the release); and the live build v1211 keeping `ping`.
SPECS += ["PingServer", "PingCrossVersion"]
# Retention slice 11 v1, treats (PLAN-RETENTION 11 v1): the switch, friend only, the sender's 3 a day and 1 per friend, the
# receiver's 5 paid, a retry paying once, a send cut off mid-way (the receiver leaving), the rollover, ids for today only,
# fail closed, TreatHost's checks and two writes, the sticker thanks, /treat, the client's lines; and live v1211 keeping it.
SPECS += ["TreatServer", "TreatCrossVersion"]
# Batch 2 lane C (artifacts/handoff-2026-12/PLAN-2.md): the rare look's rules and pick, the switches' defaults, the level
# top-up's name pieces and Golden, the level-99 line (once, from the crossing), the Hatch x3 pass's listing.
SPECS += ["Batch2LaneCServer"]
# Batch 2 lane A, the sprout pot (PLAN-2 "Sprout pot"): the switch, the numbers, the fail-closed read, plant / pick and
# their timers and caps, the seeds riding the award, find and away writes, the hold, PotHost, /pot, /unlockall, the client;
# and the live build v1211 keeping `pot`. Pet slots part A (PLAN-2): the goodbye, its refusals, the equip refusal, the
# chips; and live keeping `gone`.
SPECS += ["PotServer", "PotCrossVersion", "PalServer", "PalCrossVersion"]
# Batch 2 lane B: the wishing star's server half (StarClock parity, FindsHost's star find) and the golden guest (the week
# hash, days 1-2, its 120 s, the single Golden grant, /golden).
SPECS += ["WishServer", "GoldenServer"]
# Retention slice 10 (SLICE7-PLAN 10.1-10.5, architect 10.1-10.7): the Mailbox, InviteState's Friend Egg rules, the
# credit / send / claim writes, the rack's friend bank, InviteHost's reward path, MailHost; live v1211 keeping them.
SPECS += ["Invite10Server", "Invite10CrossVersion"]
# The Pal Egg, lane A (artifacts/pals-2026-12-26/PLAN.md Part 1): the pure rules and live parity with the flag off, the mesh
# id gate (PalAssetsScan), the save path and its refusals; live v1211's real load, round, egg and save on a save with all six.
SPECS += ["PalEgg", "PalEggServer", "PalEggCrossVersion"]
# Client specs: the Dash, Things, Finds, onboarding v3 and garden life modules (with Wind, AmbientAudio and AliveBudget) as they are, small stand-ins for the screens they borrow, and
# RoomView's hooks cut out of RoomView.lua (the rest of it needs an engine). One realm: the mocks answer IsServer and
# IsStudio true.
CLIENT = ["DeckPhone", "DeckLearn", "DeckDirectHit", "DashPredict", "DashCamera", "DashFade", "DashHints", "DashInput", "DashHud", "DashClient", "DashAnnounce", "DashSheets", "DeckResultsLayout", "FocusRow", "TipChime",
          "FindsClient", "ThingsTrail", "ThingsTips", "LifeSim", "GardenLife", "Wind", "AliveBudget", "AmbientAudio",
          "BearNeeds", "FollowBear", "NestClient", "TomorrowStrip", "GardenHourPets", "AeroKit",
          "HushClient", "DenClient", "DashLine", "WorldFeel", "LifeSceneSim", "LifeScene", "WorldMotion",
          "GroundDressing", "LifePet", "EggMachineClient",
          # Beta (17) QA U2, U4, U6, U8: the cursor registry, the preview's UI scale, the shadow spot, the set-down search.
          "Beta17Fixes",
          # Beta (17) U1: the HUD chip rules (the play date ticket, the egg ticket's slot order).
          "HudChips",
          # The ASMR hatch and the vibration cap (ASMR-AND-SCALE-LOOK 1, 2): the variation picker, the beat schedule, the gate.
          "HatchAsmr",
          # Beta (19): the Bear's eye in his head (the curious glance, PetEyeGlance).
          "PetEyeGlance",
          # Live growth cuts G1 + G2, ported to the beta (PORT-TO-BETA.md): the strip, the nudge, the coach rules, the
          # trail, pill and calm deck rules.
          "TomorrowChips", "ResultsNudge", "GrowthCoach", "GrowthG2", "GrowthPort",
          # The hill at night (WORLD-FINISH-LOOK slice F): the lanterns, the glow-caps, the terrace fireflies.
          "HillNightClient",
          # The First Hatch (onboarding-2026-11-26): the crack ritual's clock hold.
          "CrackRitual",
          # Player scale (player-scale-2026-11-26): the knob.
          "PlayerScale",
          # Beta (34) notes: the Wobble Egg on the crag (GARDEN-PLAY-BRIEF 3).
          "WobbleEgg",
          # Beta 34 QA Pocket Deck: the computer text knob.
          "DeckText",
          # Bumble balls (GARDEN-PLAY-BRIEF 1): one ball's drawn state (predict, join mid-arc, blend, correct, fade).
          "BumbleBallView",
          # GARDEN-B38-BRIEF 1: the three plain balls' patterns (Felt patchwork, Dot, Hoop), from the band and disc system.
          "BumbleBallLook",
          # GARDEN-B38-BRIEF 4a: the tree grades, the trunk pack, the graded kit and every reader on it (placeholder: today).
          "TreeGrades",
          # The garden's crunchy toys (GARDEN-PLAY-BRIEF 2026-11-26 section 2): spots, budget, switch, timings, the client.
          "CrunchToys",
          # The garden's drift lanterns and seed fluff (GARDEN-PLAY-BRIEF section 4): spots, heights, night, the client.
          "DriftLanterns",
          # Beta (34) QA: the walk feel (eased legs, turns, corners) and the pause's look round (PetWalkBeats).
          "PetWalk",
          # Beta (35) water: the world heard from the player's head (AudioListener's choice, blend and facing).
          "AudioListener",
          # Beta (35): every egg comes out of the machine (the one path: every egg type and every buy send).
          "EggDelivery",
          # GARDEN-PLAY-BRIEF-2 section 7: the Dash start balloon (DashBalloon: its cues, motion, parts and stillness).
          "DashBalloon",
          # Beta (35) deck net audit: one deck round through the client path under simulated latency, jitter and loss.
          "DeckNetFeel",
          # Onboarding v2 (qa-2026-11-26-beta35/ONBOARDING-V2.md): the five steps' rules, the safe reveal card.
          "OnboardV2", "RevealLayout", "EggCrackPaths",
          # Onboarding v3 section 5 (qa-2026-11-27-beta37/ONBOARDING-V3-BRIEF.md, Onboard "deck2"): the cuter Welcome deck.
          "OnboardDeck2",
          # AERO-JUICE-BRIEF 1 and 2: the Aero Glass palette and shading, the Pocket Deck juice pass, the UI counters.
          "AeroJuice",
          # Onboarding v3 brief section 2: the glow steps' view, ThingsTrail's guide and lead, PetTrail's switch.
          "GlowSteps",
          # Paint, Shine, Dress: the door's switch and tabs, the Colour cards, the pot intent and its buy-then-paint chain.
          "DressUp",
          # GARDEN-B38-BRIEF 4b (P1): the understory's spots against every keep list, its budget, switch, art and motion.
          "Understory",
          # Onboarding v3 brief sections 1 and 3: the lead's client half (BearNeeds, NestLead), the all-set card.
          "NestLead",
          # Onboarding v3 brief section 3: the all-set card's welcome gift (its clock, roll-up, cues and words).
          "AllSetGift",
          # The onboarding fun pass section 2 (Onboard "gifts"): the gift chain's client controller.
          "GiftChain",
          # Onboarding part 2 (qa-2026-11-27-beta40): the shop's gift mode and latch, the five lessons and the pointer.
          "GiftShop", "TeachLessons",
          # Beta 42 note 5: the free egg's reveal on the regular full-screen hatch stage.
          "GiftStage",
          # Teach more (qa-2026-11-27-beta42): the first field round's deck tour and tips.
          "DeckTour",
          # DECK-FEEL-BRIEF (beta 40 notes 9-17, switch deckfeel): the open, holds, body press, life, stepper, polish,
          # results; the stale-balls gate (DeckFresh, always on).
          "DeckFeel",
          # DECK-FEEL2-PLAN (qa-2026-12-09, switch deckfeel2 with deckjuice): the hit-stop ladder, the lean, the chain bank,
          # the crunch, the f2_ buzz map, the push, flights and recoil; off = today's deck (parity).
          "DeckFeel2",
          # Beta (42) D13-D17 (qa-2026-11-27-beta42): the carry icons' id table, the torso-with-feet hop rules, the
          # petting screen's hint name and vignette order.
          "CareIcons", "PetHop", "PetCuddleUI",
          # MUSIC-BRIEF 3 and 4 (qa-2026-11-28-music, switch music2): the ids, the night weight, the equal-power gains,
          # the sample sync, the deck's lite cross and the deck pair in AmbientAudio.
          "MusicTracks",
          # Beta (44) note 18: the pet click's gates (see-through GUI, the roam reason, the need bubble's drawn hit).
          "PetClickGates",
          # Onboarding shorter (qa-2026-11-28-beta44): Things to do's learn rows and ticks, Show me, the window focus.
          "ThingsLearn",
          # The daily rack, lane C: the Wardrobe's colour selector (its one-at-a-time equip queue) and the sparkle picks'
          # animated finishes.
          "WardrobeSwatches", "WearableFinish",
          # The daily rack, lane B (qa-2026-11-28-rotation): the Outfit Egg's request, retries and answers, the odds rows
          # and the Today's picks sheet, the onboarding pointer's path, the gift order, the Paint odds under their switches.
          "RackShop",
          # Rotation slice 2, lane C (toy colours): the rows as the brief's table, a skin on its own toy and named part,
          # the sparks, the snapshot and public-field readers, the swatch row and its one-at-a-time wear queue.
          "ToySkinLook",
          # Rotation slice 2, lane D: Deck style as a closet under rack_deck (DeckCloset's pure rules).
          "DeckCloset",
          # Rotation slice 2, lane E (ROTATION-2-BRIEF 3): Angel Wings' look, halo, finish, preview pose and closet cards.
          "AngelWings",
          # The Hidden Grove (qa-2026-11-28-grove, ARCH-REVIEW-GROVE): the switch, the WorldGrove contract (placeholder and
          # a fixture through the generator), budgets, clearances, the ring, its hides in AeroWorld, the light's rules.
          "Grove",
          # Rotation slice 2, lane B: the Toy Colour Egg and Deck Egg tiles, requests, answers, rows, sheet cards, reveals,
          # Angel Wings on the sparkle pick, every copy key the lanes use, and no clock word.
          "RackShop2",
          # Weekly Daily egg (WEEKLY-DAILY-EGG "Revised 12-03"): the free Paint Egg's offer, request and lines, the pips, the
          # Things to do row.
          "DailyEggClient",
          # Beta (46) notes 11-12: the fruit's cuter eat, its reward popup over the pet and the happy wiggle.
          "FruitReward",
          # Beta (46) notes 6 and 9: the ground seat (GroundProbe) and the napping egg's reveal on the stage (NestReveal).
          "GroundProbe", "NestReveal",
          # The Pocket Deck's one-tap buffer (Spencer 2026-11-28).
          "DropBuffer",
          # Beta (49) note 3: a wearable reveal shows the item alone, then on the pet's base look (WearReveal, GiftStage.wearDelay).
          "WearReveal",
          # Beta 49 notes 4 and 6 (qa-2026-11-29-beta49): the world input switch (no click through the deck) and the
          # deck's open without the per-frame layouts (DeckRide, DeckTransition's riders, DeckScreen's modes in the rise).
          "WorldInput", "DeckOpen",
          # Beta (52) notes 1, 3, 4, 5 (INFO-CARD-BRIEF): the info card's layout per size, every egg's and Things row's
          # card, and the Things to do order.
          "InfoCard",
          # Onboarding guardrails (qa-2026-11-29-beta52): the gift chain's breaker, the all-set ceiling, Skip the tips, the
          # tuck waiver on the client and the parked chip's Tuck it in.
          "OnboardGuardClient", "OnboardCuts",
          # Beta 60 rows 12 to 14 (qa-2026-11-30-beta60/PLAN-ONBOARD-ORDER, Onboard `order3`): the new order, the stamp book
          # lesson, Tutorial complete and the +5 card's settle gate.
          "OnboardOrder3",
          # Beta (54) notes 2, 3, 4, 6: the Bonus Egg card's turning egg and Z's (and its loop's stop), the tab bar's
          # drag vs tap, the egg tile's "?" on the right edge, the onboarding notice on the picks sheet.
          "Beta54Polish",
          # Beta 54 note 5 (TOY-EGG-PLAN): the daily Toy Egg's tile, rows, preview sheet, reveal, Next row and words.
          "ToyEggClient",
          # The colour system, the client half: the Paint Egg's tile, rows, sheet and reveal, the Colour and Shine tabs'
          # cards, the wear intent, the worn colours and face ink in PetPalette.
          "PaintClient",
          # One entry per item and NEW until tapped (qa-2026-11-29-beta55/PLAN-ONE-ENTRY.md): the client's FreshSeen set,
          # the base-name cards, the colour row's layout and names, the Toys screen's locked cards and the roll-up dots.
          "FreshSeen", "OneEntry",
          # Beta (58) notes 4 and 5 (qa-2026-11-29-beta57/LOOK-BETA58.md): the Today's picks sheet's layout, live previews
          # and framing; the reveal keys' geometry and the worn pet's yaw.
          "PicksLayout", "StageKeys",
          # Beta 61 rows 4, 6, 7, 18 (qa-2026-11-30-beta61): the hatch build-up and its stretched clock, the reveal loop and
          # pet idle, the name plate's pop, the treasure sting.
          "HatchDrama",
          # Beta (60) note 5: the Wardrobe pane top-down, the button at the foot (WardrobePaneLayout).
          "WardrobePane",
          # Beta 61 rows 13 to 15 (qa-2026-11-30-beta61): the tile names' fit, the sheet of every name piece and its row.
          "Beta61Eggs",
          # Beta 61 rows 10 and 11: the finishes' part cues (PetMaterialCues); the swatch rows, chip and colour sheet.
          "MaterialCues", "SwatchGrid",
          # Beta 61 merge review: the hatch clock captured per stage; medals on the old clock.
          "HatchClockCapture",
          # Beta (62) rows 6, 12, 13, 14 (qa-2026-11-30-beta62): Today's customizations and the odds heading row, charm
          # framing, one tile name size with "…", the names sheet in the safe area, the Deck Egg's landscape previews.
          "Beta62Eggs",
          # Beta (62) rows 8 and 11: the Names and Snack reveals on the item reveal card (its key row, words and a
          # duplicate's line); the reveal pet turned by hand (ItemSpin).
          "Beta62Reveal",
          # Beta (63) row 8: the Names Egg's rarities (tiers, weights, exact odds adding up to 100%) and the every-piece
          # sheet's rarity pills and chances.
          "Beta63Names",
          # Beta (62) row 19: every egg's hatch art warmed before its hatch screen (HatchWarmup's lists, dedupe and
          # trigger; the machine's warm-at-press and bounded reveal hold).
          "HatchWarmup",
          # Beta (64) row 1: the petting view's free rect and framed plan (the pet centred and big between the controls).
          "PetFocusFrame",
          # Beta (64) rows 4 and 5: Show me's targets (ThingsShowMe): the Pet park outside its nearest walkable
          # gateway, the Garden Dash at the Den's gate (the live prompt part first), the meadow pad only with it closed.
          "ThingsShowMe",
          # Beta (64) rows 2 and 3 (qa-2026-11-30-beta64): the course's bubbles locked (no x, never parked), the gift's
          # bubble over the egg machine, and the Bear's run to the machine in the plaza (GiftBearRun).
          "Beta64Onboard",
          # Beta (65) rows 2 and 3 (qa-2026-11-30-beta65): the gift bubble over the Bear until the plaza (its hysteresis
          # and glide), and the nest's rail ticket opening the Bonus Egg card.
          "Beta65Onboard",
          # Beta (66) (Spencer: "a free gift for you! took way too long to appear over the bears head after petting"): the
          # hello's gift ready on the client's own hello only where GiftEggs.due agrees, its 0.3 s beat, the early ask.
          "Beta66GiftHello", "Retention3", "Retention4",
          # Retention slice 5 (SLICE5-PLAN, Onboard `handoff`): the first session's hand-off cuts.
          "Retention5",
          # Garden slice G1 (SLICE-G1-PLAN): the heart, the whistle, the pet camera and the pet scale (GardenG1 spec).
          "GardenG1",
          # Server-wide rare hatch (2026-11-30): the chat line's colour, translator, rail fallback, escaping, burst gate.
          "RareHatchClient",
          # Slice H2 (SLICE-H-PLAN): every custom event name the server can send, counted from the source (EventNameScan),
          # pinned at 70 or fewer (Roblox drops names past its cap silently). Listed with the client specs for the scan.
          "EventNames",
          # Retention slice 6: the pal in the nest, its rail line, the stamp-seven chip, the days bank tiles, Days together.
          "Retention6",
          # Retention slice 7 (SLICE7-PLAN): the invite client and the Daily picker's Beat line.
          "Invite7",
          # Slice N1 (SLICE-N1-PLAN): the first gift's "Come with me!" lead and its run from anywhere, Egg time! with gifthere
          # off, the whistle's dock key hidden (the edge key kept), the test reply's chat line.
          "SliceN1"]
# Slice V1: the garden guests' client (GuestClient, the idle and walk beats a guest uses).
CLIENT += ["GuestsClient"]
# Slice G2: Growing up's client (GrowClient: the hold, the words, the controller's rebuilds).
CLIENT += ["GrowClient"]
# Slice R1: the garden party's plan, the Photo flow's failure path, the Glimmer sting, rack row and coat.
CLIENT += ["RareHatchR1Client"]
# Slice M1: the cute moments' client (trigger rules and cooldowns, the budget tiers, the poses, the camera lean).
CLIENT += ["MomentsClient"]
# The retention Comeback slice (artifacts/handoff-2026-12/PLAN-RETENTION.md): the picker's order and skip rules, the slot,
# the HUD chip's rules, the card's line, the Outfit Egg in the days bank.
CLIENT += ["Comeback"]
# Retention slice 9: away finds on the client (the snapshot view, the phases, the line, ComeBack row 6, the caps).
CLIENT += ["AwayFinds"]
# Retention slice 8: the ping ask on the client (the view, the tuck, Roblox's answer gating the card, the copy).
CLIENT += ["Pings"]
# ROADMAP polish bugs: the stats panel's ticket focus (StatFocus), the Stars chevron (NoticeCards.leads), the confirm arm.
CLIENT += ["PolishBugs"]
# Batch 2 lane C: the rare look on the garden pets (PetMaterialCues), the name's marks, Hatch x3's button and its run.
CLIENT += ["Batch2LaneCClient"]
# Batch 2 lane B: the wishing star on my screen (WishClient) and cute moments 2a (the peeker, hat gust, fountain splash).
CLIENT += ["WishClient", "Moments2Client"]
# Clip director v1 (artifacts/handoff-2026-12/CLIP-DIRECTOR-PLAN.md, Revision 1): the takes as data, the camera solver,
# the server's /clip host, and the clean feed's ledger.
SPECS += ["ClipShots", "ClipCamera", "ClipHost"]
CLIENT += ["ClipFeed", "ClipReplay"]
# The Pal Egg, lane B: the Hatch eggs tile, its request, the reveal's way out and the words (PalReveal's pure parts).
CLIENT += ["PalEggClient"]
# The hatch host as it is in the file (PetArrivalHatch, over a stand-in stage and scene): the Bunny's arrival and the Pal
# Egg's reveal from GiftStage.show, and what every way out gives back (the lock, the keys, the rail, the cursor).
CLIENT += ["ArrivalHatchHost"]
SPECS += CLIENT
# A simpler start (artifacts/pals-2026-12-26/PLAN.md Part 2): what a new player sees and when, on real saves of three builds.
SPECS += ["Unlocks", "UnlocksCrossVersion", "UnlockClient"]
CLIENT += ["UnlockClient"]
# Client specs that run only when named in DASH_SPECS (not in the default run): the Aero waterfall layers.
CLIENT_EXTRA = ["AeroFalls"]
STUBS = {
    "PetFollow": "return{CadenceCap=3,stride=function()return 2 end,bob=function()return 0 end,rest=function(v)v.gaitWeight=0 end,weight=function(s)return math.clamp((s-.03)/1.6,0,1)end}",
    "PetFactory": "return{}", "DeckKit": "return{Tint={},focusable=function(object)return object.ok==true end}", "NotificationRail": "return{}",
    "ConfirmDialog": "return{isOpen=function()return false end}",
    # The hatch stage and its scene need the engine: empty, filled in by the ArrivalHatchHost spec in its own trees.
    "RevealStage": "return{}", "HatchDisplayScene": "return{}",
    # The deck net audit's round-end case: RoundEndPresentation's art helpers (observe never draws).
    "DeckArt": "return{Ink=Color3.new(0,0,0),Amber=Color3.new(1,.7,0),Leaf=Color3.new(0,1,0)}",
    # Garden hour E: PetFace reads HollowClock.lastDaylight (the spec sets it); the real clock needs Lighting. GardenLife
    # and PetMaterials gate on hourOn (no Aero look offline: off; their specs swap it).
    "HollowClock": "return{daylight=function()return 1 end,hourOn=function()return false end}",
}


def client_modules():
    out = {f"client/{name}": source for name, source in STUBS.items()}
    for pattern in ("Dash*.lua", "Things*.lua", "Finds*.lua", "NoticeCards.lua", "Life*.lua", "GardenLife.lua", "Wind*.lua",
                    "AmbientAudio.lua", "AmbientPerches.lua", "AudioListener.lua", "AliveBudget.lua", "AeroAdditions.lua", "AeroFalls.lua",
                    # The island re-export: the Aero world kit (split crowns, falls sheets, rocks).
                    "AeroKit.lua", "AeroFountain.lua",
                    # Onboarding v3 A+B: the needs, the tour gate, the station label tips and the pill's quiet stage.
                    "BearNeeds.lua", "NeedBubble.lua", "BubbleFollow.lua", "BubbleHold.lua", "WorldFeelClient.lua", "CoachCards.lua", "StationAttract*.lua", "LoungeStations.lua",
                    "JournalPromptPriority.lua", "FirstSpendGuide.lua",
                    # Onboarding v3 D+E: the nest in the garden and the See you tomorrow strip.
                    "NestClient.lua", "TomorrowStrip.lua", "DeckResultsLayout.lua", "TierLadder.lua", "FocusRow.lua", "TipChime.lua",
                    # Deck v2 learn moments (Fable DECK-V2-LEARN): the rules.
                    "DeckLearn.lua",
                    # Garden hour E: the pet mood rules and the face that feeds them.
                    "PetFace.lua", "PetExpression.lua", "PetIdleBeats.lua", "PetCoo*.lua", "CareFeedbackData.lua",
                    "PetNightSurfaces.lua", "PetMaterial*.lua",
                    # The Hush: the passage's fade and the region effects.
                    "HushClient.lua",
                    # The Play Den: its prompts.
                    "DenClient.lua",
                    # Beta 14 garden life: the arch chimes (WorldMotion).
                    "WorldMotion.lua", "WorldDressingClient.lua",
                    # The egg corner: the machine's motion, cranks and reveal hold.
                    "EggMachineClient.lua",
                    # Beta (16) B3: the hatch reveal's aim.
                    "HatchAim.lua",
                    # Beta (17) QA U2 and U4: the modal cursor registry and the UI scale space.
                    "ModalCursor.lua", "UIScaleSpace.lua",
                    # Beta (17) R13: Hatch another waits out the server's request spacing.
                    "HatchFlow.lua",
                    # Beta (17) U1: the HUD chip rules.
                    "HudChips.lua",
                    # The ASMR hatch: its schedule and the one vibration module.
                    "HatchAsmr.lua", "Haptics.lua",
                    # Beta 61: the hatch clock, its build-up, the sting and the reveal loop (pure).
                    "HatchRarityCue.lua", "HatchDrama.lua", "HatchSting.lua", "RevealMotion.lua", "HatchDisplayPose.lua",
                    # Beta (19): the curious glance.
                    "PetEyeGlance.lua",
                    # Live growth cuts G1 + G2 (ported): the strip, the nudge, the round-two pill, the trail, the calm deck.
                    "TomorrowChips.lua", "ResultsNudge.lua", "GrowthNudge.lua", "PetTrail.lua", "DeckCalm.lua", "PetLookAt.lua",
                    # The hill at night (WORLD-FINISH-LOOK slice F).
                    "HillNightClient.lua",
                    # The First Hatch: the crack ritual.
                    "CrackRitual.lua",
                    # Beta 34 QA: the Pocket Deck's computer text knob.
                    "DeckText.lua",
                    # Bumble balls: the drawn state (the look and the controller are bundled, never required offline).
                    "BumbleBall*.lua",
                    # The garden's crunchy toys.
                    "CrunchToysClient.lua",
                    # The garden's drift lanterns.
                    "DriftLanternsClient.lua",
                    # Beta (34): the look round in a walk's pause.
                    "PetWalkBeats.lua",
                    # Beta (35) deck net audit: the client-run deck's driver and mirror.
                    "ClientRoundDriver.lua", "ClientBoardMirror.lua", "ClipReplay.lua", "RoundEndPresentation.lua", "FieldQuestText.lua", "StarText.lua",
                    # Onboarding v2: the steps' pure rules (BearNeeds reads the guide's) and the reveal card's layout.
                    "OnboardV2.lua", "RevealLayout.lua", "EggCrackPaths.lua", "EggCrack3D.lua",
                    # Beta 49: the stork's bundle (its pure hang layout; OnboardV2 spec).
                    "StorkModel.lua",
                    # AERO-JUICE-BRIEF 1 and 2: the bubble shading, the deck juice layer, its UI half and the faces.
                    "AeroShade.lua", "AeroJuice.lua", "AeroUI.lua", "BallFaces.lua",
                    # Onboarding v3 brief section 2: the glow steps' view.
                    "GlowSteps.lua",
                    # Paint, Shine, Dress: the switch and tabs, the Colour cards, the pot intent.
                    "DressUp.lua", "PaintPanel.lua", "PaintPotIntent.lua",
                    # GARDEN-B38-BRIEF 4b: the understory's builder and motion.
                    "UnderstoryClient.lua",
                    # Onboarding v3 brief: the lead's client half, its trail adapter and the all-set card.
                    "NestLead.lua", "LeadTrail.lua", "AllSetCard.lua",
                    # The gift chain: its controller; GIFT-ART-BRIEF: the wrapped egg's drawing and the machine's ribbon.
                    "GiftChain.lua", "GiftEggArt.lua", "GiftRibbon.lua", "GiftBubble.lua", "GiftBearRun.lua",
                    # Retention slice 3: the first gift's hop and the petting screen's visits (Retention3 spec).
                    "GiftHop.lua", "PetVisit.lua", "PetContactIntent.lua",
                    # Retention slice 4: order4's card, camera cut and Favourite step (Retention4 spec).
                    "Order4.lua", "NestCut.lua", "FavPrompt.lua", "RailFit.lua", "NotificationQueue.lua", "DeckCameraLock.lua",
                    # Retention slice 5: the hand-off cuts' switch and pure rules (Retention5 spec).
                    "OnboardHandoff.lua",
                    # Retention slice 6: Days together's chip, pop and card (Retention6 spec).
                    "DaysClient.lua",
                    # Retention slice 7: the invite offers, the landing toasts, the Find line and Beat's line (Invite7 spec).
                    "InviteClient.lua", "DailyBeat.lua",
                    # Slice N1: the owner's test reply line (SliceN1 spec).
                    "TestReplyClient.lua",
                    # Slice V1: the garden guests' client (GuestsClient spec).
                    "GuestClient.lua",
                    # Slice G2: Growing up's client (GrowClient spec).
                    "GrowClient.lua",
                    # Slice R1: the rare-hatch party and the Photo pill (RareHatchR1Client spec).
                    "RareHatchParty.lua", "RarePhoto.lua",
                    # Slice M1: the cute moments' client (MomentsClient spec; its engine parts are never required offline).
                    "MomentsClient.lua",
                    # Batch 2 lane B: the wishing star's pets (WishClient spec) and the deck peeker's peek (Moments2Client spec).
                    "WishClient.lua", "PetPeek.lua",
                    # Garden slice G1: the heart over my pet, the whistle, the pet-weighted camera and the clamp it runs in.
                    "PetMineMarker.lua", "PetCome.lua", "PetCamera.lua", "CameraClamp.lua",
                    # Beta (50) note 3: the machine's glow and the prints to it while a gift's step is up.
                    "GiftGuide.lua",
                    # Onboarding part 2: the shop's gift mode, the lessons and their pointer.
                    "GiftShop.lua", "TeachLessons.lua", "TeachPointer.lua", "DeckTour.lua",
                    # Onboarding shorter (beta 44): the lessons' wiring (Show me, the all-set moment) and the window focus.
                    "TeachWiring.lua", "WindowFocus.lua",
                    # Beta 42: the gift's full-screen stage (its pure parts; the stage is required only when it shows).
                    "GiftStage.lua",
                    # The daily rack, lane B: the Outfit Egg's client rules (its sheet's drawing is never required offline).
                    "RackShop.lua",
                    # The Pal Egg: the reveal (PalEggClient spec; its hatch scene is never required offline).
                    "PalReveal.lua",
                    # The hatch host it opens (ArrivalHatchHost spec).
                    "PetArrivalHatch.lua",
                    # Weekly Daily egg: the pips' models and drawer (the drawer is never called offline).
                    "DailyEggPips.lua",
                    # DECK-FEEL-BRIEF: the feel pass's pure rules, the body press and the fresh reopen gate.
                    "DeckFeel.lua", "DeckPressLean.lua", "DeckFresh.lua", "DeckHandoff.lua",
                    # Beta 41 code review: the jolt's rebase and the screen's holds (DeckFeel spec).
                    "DeckMergeJolt.lua", "DeckFeelScreen.lua",
                    # DECK-FEEL2-PLAN: deck feel 2's pure numbers, tables and pickers.
                    "DeckFeel2.lua",
                    # Deck feel 2 code review 1: Ghosts:confirm hands back the confirmed prediction (its guessed chain).
                    "GhostDrops.lua", "GhostFlight.lua",
                    # Beta (42) D13-D17: the carry icons, the hop rules, the petting screen (its pure helpers).
                    "CareIcons.lua", "PetHop.lua", "PetCuddleUI.lua",
                    # MUSIC-BRIEF 3 and 4: the v2 music's ids and rules (AmbientAudio requires it).
                    "MusicTracks.lua",
                    # Beta (44) note 18: the pet's click target (its pure gates) and the rig bounds it reads.
                    "PetClickTarget.lua", "PetRigBounds.lua",
                    # The daily rack, lane C: the swatch row's equip queue and the finishes' pure rules.
                    "WardrobeSwatches.lua", "WearableFinish.lua", "WardrobePaneLayout.lua",
                    # Rotation slice 2, lane C: the toy colours' client reader and wear queue.
                    "ToySkinLook.lua",
                    # Rotation slice 2, lane D: the Deck style closet's pure rules.
                    "DeckCloset.lua",
                    # Rotation slice 2, lane E: Angel Wings' rules and the idle flap they ride.
                    "AngelWings.lua", "PetIdleMotion.lua",
                    # The Hidden Grove: the ring, its light, and the Aero layer that runs them (its room fixtures).
                    "GroveWorld.lua", "GroveLight.lua", "AeroWorld.lua",
                    # Beta (46) notes 11-12: the fruit's reward popup over the pet.
                    "FruitPopup.lua",
                    # Beta (46) notes 6 and 9: the ground seat and the napping egg's reveal.
                    "GroundProbe.lua", "NestReveal.lua", "DropBuffer.lua",
                    # Beta (49) note 3: the wearable reveal's clock (GiftStage requires it).
                    "WearReveal.lua",
                    # Beta 49 notes 4 and 6: the world input switch; the deck's ride rules, its transition and screen geometry.
                    "WorldInput.lua", "DeckRide.lua", "DeckTransition.lua", "PresentationPolicy.lua", "DeckScreen.lua",
                    "DeckAssets.lua", "DeckBoot.lua", "JellySprite.lua", "ItemIcons.lua", "DeckLayout.lua",
                    # Beta (52): the info card (its pure layout; drawing needs the engine).
                    "InfoCard.lua",
                    # Beta (54) note 3: drag and wheel scrolling for a sideways strip (its pure tracker).
                    "DragScroll.lua",
                    # The colour system: the Colour and Shine tabs' cards and the wear intent.
                    "ColourPanel.lua", "PaintWearIntent.lua",
                    # One entry per item (beta 56): the fresh set, the badge rules and the colour row's pure parts.
                    "FreshSeen.lua", "FreshBadges.lua", "SwatchRow.lua",
                    # Beta 61 row 11: the colour sheet behind the "+N" chip (its pure layout; drawing needs the engine).
                    "SwatchSheet.lua",
                    # Beta (58): the picks sheet's and the reveal stage's pure layouts, the previews' framing, the worn pet's yaw.
                    "RackPicksLayout.lua", "ItemStageLayout.lua", "CardPreviewCache.lua", "HatchDisplayItem.lua",
                    # LOOK-REVEAL: the gift reveal's pure words and its NEW! rule (the stage is required only to show).
                    "GiftStage.lua",
                    # Beta 61 rows 14 and 15: the Hatch eggs tile names' sizes, the sheet of every name piece.
                    "EggTileText.lua", "NamePiecesSheet.lua",
                    # Beta (62) rows 6 and 14: the picks sheet's charm framing; the landscape deck and the ball pile.
                    "RackPicks.lua", "RackArt.lua",
                    # Beta (62) rows 8 and 11: the reveal card's words and the reveal pet's turn by hand (pure).
                    "RevealCardWords.lua", "ItemSpin.lua",
                    # Beta (62) row 19: the hatch art warmup and the asset tables its spec reads.
                    "HatchWarmup.lua", "EggArtAssets.lua", "HatchDisplayAssets.lua", "SnackModel.lua",
                    # Beta (64) row 1: the petting view's framing (pure; PetIdleMotion is bundled above).
                    "PetGreetingShot.lua",
                    # ROADMAP polish bugs (PolishBugs spec): the stats panel's ticket focus and the confirm dialog's arm.
                    "StatFocus.lua", "ConfirmArm.lua",
                    # Server-wide rare hatch (2026-11-30): the chat line and burst (pure parts; the burst needs the engine).
                    # Batch 2 lane C: Hatch x3's rules and the name's marks (Batch2LaneCClient spec).
                    "HatchThree.lua", "PetNameText.lua",
                    "HatchAnnounceClient.lua",
                    # A simpler start: the client's unlocks and the screens its spec checks (pure parts; nothing is drawn).
                    "UnlockClient.lua", "OwnerSnapshot.lua", "MachineHub.lua", "MachineHubArt.lua", "ShelfDeal.lua",
                    "StatToasts.lua", "ThingsPage.lua"):
        for path in sorted((ROOT / "src/client").glob(pattern)):
            out[f"client/{path.stem}"] = path.read_text(encoding="utf-8")
    room = (ROOT / "src/client/RoomView.lua").read_text(encoding="utf-8")
    hooks = room[room.index("function Room:enterDash("):room.index("function Room:retryArrivalPlacement()")]
    out["client/RoomViewDash"] = (
        "local Room={};Room.__index=Room\nlocal WorldFeel=require(game:GetService(\"ReplicatedStorage\").Shared.WorldFeel)\n"
        "Room.lock=require(script.Parent.MovementLock).new({})\nlocal MovementLock={shared=function()return Room.lock end}\n"
        "Room.hidden=0\nlocal FocusCharacterVisibility={acquire=function(character)Room.hidden+=1;local scope={character=character}\n"
        "function scope:release()if not self.released then self.released=true;Room.hidden-=1 end end\nreturn scope end}\n"
        "local GuiService={}\nRoom.gui=GuiService\nlocal PetGreetingShot={capture=function(camera,root)return{camera=camera,root=root,position=root and root.Position,"
        "transform=camera.CFrame,focus=camera.Focus,fov=camera.FieldOfView}end,\nrestore=function(saved,camera,root)if not saved or saved.camera~=camera or "
        "saved.root~=root or not root then return false end;camera.CFrame,camera.Focus,camera.FieldOfView=saved.transform,saved.focus,saved.fov;return true end}\n"
        + hooks + "\nreturn Room")
    init = (ROOT / "src/client/init.client.lua").read_text(encoding="utf-8")
    modal = init[init.index("clientUI.anyModalOpen=function(others)"):init.index("-- QA v2 R2.1/R2.2: the same edge")]
    out["client/InitModal"] = "return function(clientUI,isPickerOpen,journal,nurseryView,gameMenu,modal)\n" + modal + "\nreturn clientUI.anyModalOpen\nend"
    out["client/MovementLock"] = (ROOT / "src/client/MovementLock.lua").read_text(encoding="utf-8")
    # Slice M1 (MomentsServer spec): init.server's GardenIntent listener and its /moment handler, cut out as they are.
    host = (ROOT / "src/server/init.server.lua").read_text(encoding="utf-8")
    first = host.index("gardenIntentRemote.OnServerEvent:Connect")
    last = host.index("for _, player in ipairs(Players:GetPlayers())", first)
    out["client/MomentIntentListener"] = (
        "return function(e)local boards,os,gardenIntentRemote,garden,gardenInput,gardenToyResult,parkResult,script,workspace="
        "e.boards,e.os,e.remote,e.garden,e.input,e.toyResult,e.parkResult,e.script,e.workspace\n" + host[first:last] + "\nend")
    start = host.index("player.Chatted:Connect(function(message)\n\t\t\tlocal name = require(script.GardenMoments).parse(message)")
    stop = host.index("\n\t\tend)\n", start) + len("\n\t\tend)\n")
    out["client/MomentChatHandler"] = (
        "return function(e)local player,boards,board,garden,reply,script=e.player,e.boards,e.board,e.garden,e.reply,e.script\n"
        + host[start:stop] + "\nend")
    # The retention Comeback slice: the one Tomorrow line's picker (Comeback spec; CoachCards and DaysClient require it).
    out["client/ComeBack"] = (ROOT / "src/client/ComeBack.lua").read_text(encoding="utf-8")
    # Retention slice 9: the away find's bundle (AwayFinds spec; RoomView requires it).
    out["client/AwayClient"] = (ROOT / "src/client/AwayClient.lua").read_text(encoding="utf-8")
    # Retention slice 8: the ping ask (Pings spec; RoomView requires it).
    out["client/PingClient"] = (ROOT / "src/client/PingClient.lua").read_text(encoding="utf-8")
    # Retention slice 11 v1: treats on the client (TreatServer spec; PetInspect requires it).
    out["client/TreatClient"] = (ROOT / "src/client/TreatClient.lua").read_text(encoding="utf-8")
    # Batch 2 lane A: the sprout pot on the client (PotServer spec; RoomView requires it).
    out["client/PotClient"] = (ROOT / "src/client/PotClient.lua").read_text(encoding="utf-8")
    # Batch 2 lane A: pet slots part A's pure rules (PalServer spec; CompanionsHub requires it).
    out["client/PalChips"] = (ROOT / "src/client/PalChips.lua").read_text(encoding="utf-8")
    # Clip director v1: the clean feed's pure ledger (ClipFeed spec), and ClipHost's source with init's /clip handler (the
    # ClipHost spec's "no Nursery.beta call" check).
    out["client/ClipFeed"] = (ROOT / "src/client/ClipFeed.lua").read_text(encoding="utf-8")
    out["client/ClipSources"] = clip_sources()
    out["client/EggEntryScan"] = egg_entry_scan()
    out["client/EventNameScan"] = event_name_scan()
    out["client/PalAssetsScan"] = pal_assets_scan()
    out["client/EggHatchPending"] = egg_hatch_pending()
    out["client/WorldGroveFixture"] = grove_fixture()
    out["client/GroveKitMaterials"] = grove_kit_materials()
    return out


def grove_kit_materials():
    """The grove templates' Enum.Material tokens (Grove spec): the fixture's through the generator's rule, and the
    committed GroveKit.rbxmx's as read from the file."""
    sys.path.insert(0, str(ROOT / "scripts"))
    import build_world_grove_assets as g

    def table(rows):
        return "{" + ",".join(f"{name}={token}" for name, token in sorted(rows.items())) + "}"
    return ("return{fixture=" + table(g.fixture_materials(ROOT / "scripts" / "fixtures")) + ",kit=" + table(g.kit_materials())
            + ",tokens={Plastic=%d,SmoothPlastic=%d,Concrete=%d}}" % (g.PLASTIC, g.SMOOTH_PLASTIC, g.CONCRETE))


def grove_fixture():
    """The Hidden Grove spec's data: scripts/fixtures/grove-fixture-*.json through the real generator's contract and
    binding (build_world_grove_assets.fixture_lua), never the real grove."""
    sys.path.insert(0, str(ROOT / "scripts"))
    import build_world_grove_assets
    return build_world_grove_assets.fixture_lua(ROOT / "scripts" / "fixtures")


def clip_sources():
    """Clip director v1 (ClipHost spec): ClipHost.lua and init.server's /clip handler as text."""
    host = (ROOT / "src/server/ClipHost.lua").read_text(encoding="utf-8")
    init = (ROOT / "src/server/init.server.lua").read_text(encoding="utf-8")
    start = init.index("-- Clip director v1")
    stop = init.index("\n\t\tend)\n", init.index("board.clipHost:command(parsed)", start)) + len("\n\t\tend)\n")
    def quote(text):
        level = 1
        while ("]" + "=" * level + "]") in text:
            level += 1
        eq = "=" * level
        return f"[{eq}[\n{text}]{eq}]"
    return f"return{{host={quote(host)},handler={quote(init[start:stop])}}}"


def pal_assets_scan():
    """The Pal Egg (PalEgg spec): the pals' Models between PetAssets.rbxmx's PALS markers, each MeshPart's name and mesh id."""
    text = (ROOT / "assets/garden-babies/PetAssets.rbxmx").read_text(encoding="utf-8").replace("\r\n", "\n")
    block = text[text.index("<!-- BEGIN PALS"):text.index("<!-- END PALS")] if "<!-- BEGIN PALS" in text else ""
    models = []
    for model in block.split('<Item class="Model"')[1:]:
        name = re.search(r'<string name="Name">(\w+)</string>', model).group(1)
        parts = re.findall(r'<Item class="MeshPart".*?<string name="Name">(\w+)</string>.*?<Content name="MeshId">(.*?)</Content>', model, re.S)
        rows = ",".join(f'{part}="{"".join(re.findall(r"<url>(.*?)</url>", mesh))}"' for part, mesh in parts)
        models.append(f"{name}={{{rows}}}")
    return "return{" + ",".join(models) + "}"


def event_name_scan():
    """Slice H2 (EventNames.spec): the custom event names src/server sends, read statically. Economy.event/eventNow with a
    literal name (an `if .. then "A" else "B"` gives both), the literal names in the modules whose events the host sends
    on (DeckEvents' name=, ReturnVisit's return, FirstSession's V4 constants, HatchProgress' SaveLoadEvent), the
    EggOpened_ family resolved at its three sites, and firstSession:record / deps.record names (literal, or a literal
    prefix with a sample suffix: FirstSession.fold decides what is sent). FirstSession's own records are left to the
    spec, which drives the module. Any other non-literal name at a send site is listed in `unknown`."""
    server = ROOT / "src/server"
    direct, recorded, prefixes, passthrough, unknown = set(), set(), set(), [], []
    def lua_list(values):
        return "{" + ",".join(repr(v).replace("'", '"') for v in sorted(values)) + "}"
    # (the glob includes init.server.lua)
    for path in sorted(server.glob("*.lua")):
        text = path.read_text(encoding="utf-8")
        name = path.name
        for m in re.finditer(r"Economy\.event(?:Now)?\(\s*player\s*,\s*([^,)]+)", text):
            arg = m.group(1).strip()
            lit = re.fullmatch(r'"(\w+)"', arg)
            both = re.fullmatch(r'if .+ then "(\w+)" else "(\w+)"', arg)
            if lit:
                direct.add(lit.group(1))
            elif both:
                direct.update(both.groups())
            elif arg in ("name", "e.name", "last.name"):
                passthrough.append(f"{name}:{arg}")
            elif arg == '"EggOpened_" .. tostring(family' or arg == '"EggOpened_"..egg':
                pass
            else:
                unknown.append(f"{name}: Economy.event {arg}")
        if name == "DeckEvents.lua":
            direct.update(re.findall(r'name\s*=\s*"(\w+)"', text))
        if name == "ReturnVisit.lua":
            direct.update(re.findall(r'return\s+"(\w+)"\s*,', text))
        if name == "FirstSession.lua":
            direct.update(re.findall(r'FirstSession\.V4(?:Event|LeftAt)\s*=\s*"(\w+)"', text))
            continue
        if name == "HatchProgress.lua":
            direct.update(re.findall(r'Hatching\.SaveLoadEvent\s*=\s*"(\w+)"', text))
        for m in re.finditer(r'(?:firstSession:|deps\.)record\(\s*([^)]*)\)', text):
            arg = m.group(1).strip()
            lit = re.fullmatch(r'"(\w+)"', arg)
            pre = re.match(r'"(\w+)"\s*\.\.', arg)
            if lit:
                recorded.add(lit.group(1))
            elif pre:
                prefixes.add(pre.group(1))
            elif arg in ("value", "name"):
                passthrough.append(f"{name}:record({arg})")
            else:
                unknown.append(f"{name}: record({arg})")
        for m in re.finditer(r'\brecord\(\s*"(\w+)"\s*\)', text):
            if name == "WelcomeLockstep.lua":
                recorded.add(m.group(1))
    # The EggOpened_ family: EconomyAnalytics.eggOpened's callers (a literal family, or itemKind: toy / feature), the
    # literal EggOpened_<x> names, and init's daily rack eggs (the `names` table's keys at that site).
    init = (server / "init.server.lua").read_text(encoding="utf-8")
    eggs = set(re.findall(r'"EggOpened_(\w+)"', init))
    for path in sorted(server.glob("*.lua")):
        text = path.read_text(encoding="utf-8")
        eggs.update(re.findall(r'Economy\.eggOpened\(\s*player\s*,\s*"(\w+)"', text))
        if re.search(r'Economy\.eggOpened\(\s*player\s*,\s*itemKind\b', text):
            eggs.update(["toy", "feature"])
    rack = re.search(r'local names=\{([^}]*)\}[^\n]*\n(?:.*\n){0,30}?.*"EggOpened_"\.\.egg', init)
    if rack:
        eggs.update(re.findall(r'(\w+)=', rack.group(1)))
    else:
        unknown.append("init.server.lua: the daily rack's EggOpened_ names table was not found")
    direct.update("EggOpened_" + egg for egg in eggs)
    return ("return{direct=" + lua_list(direct) + ",recorded=" + lua_list(recorded) + ",prefixes=" + lua_list(prefixes)
            + ",passthrough=" + lua_list(set(passthrough)) + ",unknown=" + lua_list(set(unknown)) + "}")


def egg_entry_scan():
    """Beta (35), the standing rule "all eggs have the crank animation": what EggDelivery.spec reads from the tree. Every
    `"...Buy"` send named anywhere in src (file by file), and the sources the hand-offs live in."""
    buys = {}
    for path in sorted((ROOT / "src").rglob("*.lua")):
        for action in sorted(set(re.findall(r'"([a-z][A-Za-z]*Buy)"', path.read_text(encoding="utf-8")))):
            buys.setdefault(action, []).append(path.relative_to(ROOT).as_posix())
    sources = {name: (ROOT / f"src/client/{file}").read_text(encoding="utf-8")
               for name, file in (("init", "init.client.lua"), ("SnackHost", "SnackHost.lua"), ("HatchCinematic", "HatchCinematic.lua"))}

    def long(text):
        level = 1
        while f"]{'=' * level}]" in text:
            level += 1
        return f"[{'=' * level}[\n{text}]{'=' * level}]"
    rows = ",".join(f'{action}={{{",".join(repr(p) for p in paths)}}}' for action, paths in buys.items())
    texts = ",".join(f"{name}={long(text)}" for name, text in sources.items())
    return f"return{{buys={{{rows}}},sources={{{texts}}}}}"


def egg_hatch_pending():
    """The colour system (PaintClient.spec, architect review 7): EggHatchView's saved-result routing as it is in the file
    (ownField, fieldKind and View.ownPending, cut out: the rest of the view needs an engine), with hatchAction's text up
    to its ownPending call, so the spec proves nothing gates an old Paint Egg result's open before that routing."""
    text = (ROOT / "src/client/EggHatchView.lua").read_text(encoding="utf-8").replace("\r\n", "\n")
    a = text.index("local ownField=")
    b = text.index("\n", text.index("local fieldKind="))
    c = text.index("function View.ownPending(")
    d = text.index("function View.hatchAction(")
    e = text.index("local own,ownKind=View.ownPending(id,state)", d)
    head = text[d:e]
    level = 1
    while f"]{'=' * level}]" in head:
        level += 1
    quoted = f"[{'=' * level}[\n{head}]{'=' * level}]"
    return ("return function(liveOrder)\nlocal View={}\n" + text[a:b] + "\n" + text[c:d] + "\nreturn View," + quoted + "\nend")


def git(*args):
    return subprocess.run(["git", *args], cwd=ROOT, check=True, capture_output=True).stdout.decode("utf-8")


def files(commit):
    """{"shared/X": source} for every plain module (no init scripts, no nested folders)."""
    out = {}
    for side in ("shared", "server"):
        if commit is None:
            for path in sorted((ROOT / "src" / side).glob("*.lua")):
                if not path.name.startswith("init."):
                    out[f"{side}/{path.stem}"] = path.read_text(encoding="utf-8")
        else:
            for name in git("ls-tree", "--name-only", f"{commit}:src/{side}").split():
                if name.endswith(".lua") and not name.startswith("init."):
                    out[f"{side}/{name[:-4]}"] = git("show", f"{commit}:src/{side}/{name}")
    return out


def tree(name, commit):
    sources = files(commit)
    if commit is None:
        sources.update(client_modules())
    body = "\n".join(
        f'trees.{name}["{path}"]=function(script,require,game)\n{source}\nend' for path, source in sources.items())
    return f"trees.{name}={{}}\n{body}"


specs = ONLY or SPECS
for name in specs:
    assert (ROOT / f"scripts/{name}.spec.lua").exists(), name
# The trees are built once; the specs are dealt out to JOBS luau processes (each spec has its own module cache, so the
# split changes nothing). DASH_JOBS=1 runs them in one process as before.
JOBS = max(1, min(int(os.environ.get("DASH_JOBS", "0")) or max(1, (os.cpu_count() or 2) - 3), 8, len(specs)))
TREES = "\n".join(["local trees={}", tree("new", None), tree("base", BASE), tree("live", LIVE), tree("v1203", V1203)])
TAIL = "\n".join([
    f"local CLIENT={{{','.join(name + '=true' for name in CLIENT + CLIENT_EXTRA)}}}",
    (ROOT / "scripts/offline_roblox.luau").read_text(encoding="utf-8")])


def bundle_of(some):
    return "\n".join([
        TREES,
        "local specs={}",
        "\n".join(f"specs.{name}=function(game,require)\n{(ROOT / f'scripts/{name}.spec.lua').read_text(encoding='utf-8')}\nend"
                  for name in some),
        f"local ORDER={{{','.join(repr(name) for name in some)}}}",
        TAIL])


def where_in(lines):
    def where(match):
        """A bundle line as file:line."""
        number = int(match.group(1))
        for at in range(min(number, len(lines)) - 1, -1, -1):
            start = re.match(r'(?:specs\.(\w+)|trees\.(\w+)\["([\w/]+)"\])=function\(', lines[at])
            if start:
                spec, which, path = start.groups()
                name = f"scripts/{spec}.spec.lua" if spec else f"{which}:src/{path}.lua"
                return f"{name}:{number - at - 1}"
        return match.group(0)
    return where


def run_shard(some):
    bundle = bundle_of(some)
    with tempfile.TemporaryDirectory() as folder:
        path = os.path.join(folder, "dash_server_specs.luau")
        Path(path).write_text(bundle, encoding="utf-8")
        run = subprocess.run([LUAU, "-O1", path], capture_output=True)
    text = (run.stdout + run.stderr).decode("utf-8", "replace")
    return run.returncode, re.sub(r"\S*dash_server_specs\.luau:(\d+)", where_in(bundle.splitlines()), text)


# Dealt longest first onto the least loaded process, by the seconds each spec took last time (build/spec-times.json).
TIMES = ROOT / "build/spec-times.json"
try:
    times = json.loads(TIMES.read_text())
except (OSError, ValueError):
    times = {}
shards = [[0.0, []] for _ in range(JOBS)]
for name in sorted(specs, key=lambda n: -times.get(n, 1.0)):
    least = min(shards, key=lambda s: (s[0], len(s[1])))
    least[0] += times.get(name, 1.0)
    least[1].append(name)
with ThreadPoolExecutor(JOBS) as pool:
    # DASH_SHUFFLE=<seed> runs each process's specs in another order, to find a spec that leaves something behind.
    if os.environ.get("DASH_SHUFFLE"):
        import random
        for _, some in shards:
            random.Random(os.environ["DASH_SHUFFLE"]).shuffle(some)
    results = list(pool.map(run_shard, [some for _, some in shards if some]))
for _, text in results:
    print(text)
    times.update({n: float(s) for n, s in re.findall(r"^PASS (\w+) \(\d+ cases, ([\d.]+) s\)", text, re.M)})
try:
    TIMES.write_text(json.dumps(times, indent=0, sort_keys=True))
except OSError:
    pass
sys.exit(max((abs(code) for code, _ in results), default=0))
