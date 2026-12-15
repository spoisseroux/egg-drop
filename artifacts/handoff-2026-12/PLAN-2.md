# Batch 2 plan (Fable's FABLE-BRIEFS-2.md + architect table, 2026-12-15). This file wins over the briefs.

Merge treats (Build 20261220) and the polish fixes first; they touch Alive, UICopy, PetInspect, ConfirmDialog/ConfirmArm, NotificationRail, HatchProgress, init.server.

| Item | Verdict | Shape | Required |
|---|---|---|---|
| Wishing star | GO W/C | New shared pure `StarClock` (move `Scene.Star`/`starTimes` out of client LifeSceneSim); FindsHost places the find at streak 3; client `WishClient` mounted from LifeScene | Server hour clock == client hourClock incl. /hour; use an existing finds spot (keep-out); never replace a find queued/being written; dedupe in memory by hour number (no save field); `wish=false`, BetaDefaults on. Reduced Motion gets the find without the star drawn (note it). |
| Moments 2a | GO W/C | Client: PetMoments, MomentsClient, PetPeek + deck host slot, Wind, AeroFountain | Hat gust inside M1's 1.5-stud local move; hats local copy only; no new event (pet_moment); `moments2=false`. |
| Moments 2b | NO-GO | | Needs a GuestClient movement override (M). Cut. |
| Rare look | GO W/C | PetMaterialCues pass, plate gem in PetNameText, PetInspect line | Tier once per appearance token; nearest 6 on screen at ~4 Hz; emitter made once per pet; no catch-light on Glitter (it already runs a rate-6 emitter); Old pal glint + golden guest count toward the 6; `rarelook=false`. |
| Level top-up | GO W/C | NameCatalog (12 pieces + golden list), StatRewards, plate medal, a 99 line in HatchAnnounceHost | `levels_topup` explicit off (the levels_matter pattern resolves missing ON); fire the 99 line from the 99 medal award (no field). |
| Sprout pot (L) | GO W/C | New PotState/PotHost/PotClient (NestClient spot) | `pot` outside valid, Build 20261221, cross-version spec; bad/future `at` pays XP only, bad day/paid reads capped; `sday` for the first-round seed; seeds ride existing award/finds/away writes; pot Stars flat (no 2x/heat/Supporter); plant/pick through a server hold; watering a local lean within 2 studs or cut. 8 Stars a day max. |
| Golden guest | GO W/C | GuestDirector special slot (own 120 s leave), GuestCast special row outside spec lists, GuestClient, PetInspect | "Golden" is a new NameCatalog piece (lane C adds it); Honey/Bun named by Fable; first hello is a write that stops once owned; hash the week; days 1-2 never golden; never market as a rare drop. |
| Pet slots part A | GO W/C | Chips client-side in CompanionsHub; goodbye = `gone` field, refused for equipped and last pal; equip refuses gone | Build 20261222 + cross-version spec; goodbye uses the polished ConfirmArm hold. |
| Part B twins | NO-GO | | No V3 save owns puddle/wick, but old servers would show a twin as Ovelle and a missing rig; needs Spencer's decision 6 and a fixed per-id rig table; live only after every server migrates. |
| Hatch x3 | GO W/C | Client sequence through EggMachineClient; StoreCatalog row id 0 | Three ordinary rackEgg buys, each its own op, each waiting for the previous WearableResult (three cranks, same odds); passes never touch ProcessReceipt; gate on restricted==false (fails closed); switch off = not listed; never turned off for an owner. |
| Pal slot pass | NO-GO | | Nothing to sell without part B. |

Stars ceiling across new sources: away 5 + together 5 + treats 10 + pot 8 = 28 a day (a 24 h return can land it all, ~2.3 eggs).
Events: only `sprout` and `pal` are new (66/70); wish folds into finds, x3 into rack, golden into a guests field.
/unlockall gives seeds 5 and the new name pieces. Nothing new in init.client. Every new Alive switch: `=false` in Defaults, true in BetaDefaults.

## Lanes (each top to bottom)

| Lane A (save) | Lane B (garden client) | Lane C (looks, store) |
|---|---|---|
| Sprout pot | Wishing star | Rare look |
| Part A goodbye | Moments 2a | Level top-up (owns NameCatalog, adds "Golden") |
| | Golden guest (after C's rare look) | Hatch x3 |

Shared files (UICopy, defaults, TestReply, HatchAnnounceHost): added lines only; PetInspect goes to C first, then B.
