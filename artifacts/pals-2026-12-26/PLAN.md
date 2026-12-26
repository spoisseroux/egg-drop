# Pals from eggs, and a simpler start (2026-12-26 overnight)

Spencer, 2026-12-26: new pals from eggs YES; hide side systems from new players YES; beta then live if checks pass;
sell Hatch x3 (pass 2133998554, off sale until live runs this build) and Glimmer 1 in 500. Studio is signed out tonight:
no mesh uploads, no Studio look, no publish. So everything lands FAIL-CLOSED: a pal with no uploaded mesh is not in the
pool, and with none ready there is no Pal Egg tile and the game is as before.

## Part 1: Pal Egg

### Rules
- Six pals in the dormant ids: Common puddle, wick; Uncommon orbit, bloom_pip; Rare foxfire_wick; Legendary eclipse_orbit.
  Live v1211 (ed2c349d) already accepts all eight inventoryMask bits. NO new save fields.
- NO DUPLICATES: the pool is the ready pals you do not own. Weights 30, 30, 14, 14, 9, 3, rescaled over what is left.
  Copy: "Always a new pal. All 6 in 6 eggs."
- Price by pal-egg pals owned: 0, 40, 70, 110, 160, 220 Stars. The first is free (price 0, NOT `free`, which means banked).
- Restricted players: fixed mode, the next pal common to legendary, 100%, no roll.
- Bunny stays out (nest, 7-stamp promise, 400-Star adoption all assume it).

### Contract: src/shared/PalEgg.lua (pure; must not require PetCatalog or EggCatalog)
Rows {id, rig, name, description, tier, weight, color, accent}; price(owned), ready(id), tier(id), view(mask, mode, ready).
Snapshot `rack.pal` = {price, mode, poolKey (<=32 chars), rest, total, items={{id,name,rarity,units}}, next, owned}.
Reveal record {kind="rackPal", item=<pet id>, rarity}. `ready` = the template Model exists in ReplicatedStorage.PetAssets
and every part has a mesh id. Rig ids are NEW (the species name), never one of the six legacy ids: capitalised they name the
template Model (GardenPetVisual:81), and the legacy models stay in PetAssets.rbxmx for v1211.

### Template: a rack egg
RackShop buyer -> HatchRequest rackEgg (init.server ~3316-3400) -> HatchProgress.rackEgg (~1672) -> RackState.apply -> reply
-> crank (deps.deliver) -> GiftStage.show. Grant, debit and receipt (rack.last, rack.ops) are one write.
TRAPS: Hatching.command("hatch") / EggCatalog.ById.meadow (sets lastHatch, blocks play, refunds, misses, trial rarity).
Adding pals to EarnedPets (stamp grants, adopt cards).

### Lane A (data, server)
1. PalEgg.lua. 2. PetRigDefinitions: loop after the Bunny block (fitFrom="pip", legacyId); WearableCatalog.Fit rows.
3. PetCatalog: name, description, palette from the table; add to `active` when FeatureFlags.PalEgg and the rig exists; pip first.
4. DailyRack / RackConfig / FeatureFlags: egg `pal`, feature `pals`, key rack_pals, needs rack, default on.
5. PalEggState.lua (server) + RackState.Eggs entry: grant sets the bit, refuses AlreadyOwned; entry.priceOf(state) used by
   State.price(egg,state), State.apply and HatchProgress.rackEgg. Request petId is `pip` (always owned).
6. HatchProgress.rackPublic: the `pal` view once the Welcome round is done; the same gate in rackEgg.
7. init.server rackEgg handler: `pal` in the analytics names; a `pal` kind in HatchAnnounce / HatchAnnounceHost.
8. TestUnlock: all ready pals. BookCatalog: pals never grow the wardrobe page (its milestones would be unreachable).
9. Specs PalEgg, PalEggServer, PalCrossVersion (new -> v1211 -> new, all bits, an equipped dressed pal, Stars intact).

### Lane B (client)
1. RackShop: tile first in the order, eggView, rows, sheet, stageRecord, palFree(state).
2. EggHatchView: live price for `pal` (shopRecipe has fixed prices), FREE sticker at 0, selected on open while free.
   HatchWarmup: `pal` = the companion shell.
3. InfoCards, UICopy: odds, the guarantee line, "Next: <pal>" for restricted players.
4. PalReveal.lua: wraps its own PetArrivalHatch; GiftStage.show routes rackPal to it and Stage.isOpen includes it. Meet fires
   `companion`. `closed` ALWAYS runs so the machine camera returns.
5. HatchRarityCue / RevealStage tiers (RevealStage:288 prints RARE FRIEND from pet.trial: use the tier). Legendary = the Rare
   jackpot plus a LEGENDARY stamp.
6. CompanionsHub: locked silhouette cards "Hatch from the Pal Egg"; every card.adopt branch ignores them.
7. BookView: a pet thumbnail from the 3D preview, blacked out when missing.
8. Rigs with fitFrom use the Bear's rules: GardenPetVisual 52, 475; PetPlayVisual 11; PetFollow 36; PetPortrait 13-60.
9. The end card (init.client ~6795, inside the existing allSetCard callbacks, no new captures): "Hatch one!" when palFree.
10. Spec PalEggClient; grep ThingsPage, TeachLessons, EggMachineClient for a new egg id.

### Edge cases
Leaves mid-hatch: saved, on the Pets page, no replay. Double click: AlreadySaved, one charge. Second request at the old price:
PriceChanged, so the free egg works once. Two servers: SessionLost. Not enough: NeedStars. All owned: RackDone, "You found
them all". `/rack pals off`: tile hidden, NotReady, owned pals still work. Meshes missing on the server: out of the pool.
Mesh fails on the client: 3.5 s, then the fallback shape. PoolChanged / DayChanged: no charge.

## Part 2: a simpler start

score = stats.rounds + 3 x stamps (both saved, public, only go up). src/shared/Unlocks.lua (pure): score, open(id,state),
eggOpen(id,state), crossed(before,after), and the table:

| id | score | Opens |
|---|---|---|
| quests | 7 | Quests tile, chips, toast (still in session one) |
| park | 11 | Things to do tile, Pet Park |
| looks | 15 | Paint Egg, Customize, Dress up |
| style | 19 | Deck style tile and station, Deck Egg |
| finds | 22 | Garden finds |
| dash | 25 | Garden Dash |
| book | 28 | Collection book |
| stats | 31 | Stats, Snacks, Names and their eggs |

From minute one: the deck and its Daily, the nest, Settings, Hatch eggs (Pal Egg, Outfit Egg), Companions (Pets, Wardrobe,
Toys once one is owned).
Opens early when OWED (quests at stamps >= 2 or a claimable stamp; an egg tile while its gift, free or banked egg waits), when
USED (its first-visit coach bit; an item from that egg owned), and everything is open when the switch is off, there is no
snapshot, or allOpen. Never closes again.
EXISTING PLAYERS: at load, a save that owns a pet and whose stored state.build is missing or below Unlocks.SinceBuild gets
teachMask bit allOpen = 27 for good (beside TeachMarks.existingSave, HatchProgress ~507, reading the build BEFORE stamp()
raises it). The client may not request the bit. Exposed as public.unlocksAll. SinceBuild = this publish's Hatching.Build.
Presentation only: the server refuses nothing. Hidden, never a locked tile.
Call sites: MachineHub.syncTiles; EggHatchView orderFor / first-visible fallback (~1923) / cheapestCost / chip 1832;
TomorrowStrip:174; CompanionsHub.rowsFor; PetFocusUI 364-365; DressUpButton; ThingsPage.rows; GiftChain.next, ThingsTips.due,
CoachCards.machineDue; init.client noticeCanGo ~2062, quest toast ~4515, 6793, 6804; StatToasts; StationAttract 490, 494;
LoungeStations hold; FindsClient:131; DashClient:1060 (the prompt only).
client/UnlockClient.lua reads OwnerSnapshot: open(id), one "New: ..." line on the notification rail (never in a round or the
course, never on the first snapshot), and the goal ticket on NotificationRail.status, priority -50: "Next pal: 12/40 ★",
tap opens Hatch eggs. The end card's What's next? goes to Hatch eggs while Things to do is hidden.
Switch: Onboard `unlocks`, default on; `stampcard` default on in the same commit (else a lesson points at a hidden tile).
/onboard unlocks on|off|clear; /unlockall sets allOpen; /freshsave gives a paced save.
Risks, each with a spec: a lesson aimed at a hidden tile (order3 and order4); the day-two stamp unreachable; a gift with no tile;
a quest asking for a hidden feature; an existing player losing a tile (v1203, live, beta fixtures all open); a tile hidden again.
Specs: Unlocks, UnlockClient, UnlocksCrossVersion.

## Order
Lanes A and B together (no shared files), then Part 2, code review of each, full suite, commit. In the morning: sign in, upload
the pals, look at everything in Studio, publish the beta, then live, then put the pass on sale.

## Architect review (2026-12-26): GO WITH CHANGES for both. These win over the text above.

Holds: v1211 keeps all 8 bits, worn items, rack.last egg "pal" and teachMask bit 27; no double free egg or double charge.

Part 1, required:
1. FeatureFlags.PalEgg = false until the commit that adds the mesh ids, with a spec that every rig piece has one. `active` takes a
   pal only with the flag on AND definition.fitFrom set (all six ids already have legacy rigs).
2. BookCatalog:259: pals are uncounted extras on the Pets page (else unclaimed milestones vanish), as on the wardrobe page (:205).
3. PalEgg must not require DailyRack or WearableCatalog (cycle); poolKey is plain text: owned bits, ready bits, mode.
4. ready = at least one MeshPart and every named rig piece; no MeshSize on the server.
5. price(6) returns 220 and the view sets rest (else PriceChanged instead of RackDone).
6. Auto-select the Pal Egg only when self.gift is nil and the save has graduated (EggHatchView refreshGift).
Also: PetBaseColors.applyDefinition forces every rig neutral; pals keep their own palette.

Part 2, required:
1. A claimable stamp opens quests only once teachMask `done` is set (HatchProgress:220).
2. Quests stays open while order3On() and not stampCardOn(), until graduation (TeachWiring:206).
3. public.unlocksAll = true unless the status is Ready or Retrying; UnlockClient ignores non-Ready snapshots.
4. SinceBuild is a literal; raise Hatching.Build (now 20261223) to match. Set the bit in HatchProgress (:512, before stamp() :580).
5. TeachMarks.validId: refuse "allOpen".
6. Latch opened tiles for the session; starter name pieces do not count as "used".
7. Capture `unlocks` once per session, after the config has loaded.

Both: init.client has 218 top-level locals of 219: add none. PalCrossVersion runs v1211's real Hatching.load and valid.
Cut for the first build: `unlocks` on in the beta only (Onboard.BetaDefaults), stampcard unchanged on live; no pal announcement,
Book silhouettes, end card button, goal ticket or "New:" lines.

## Status when work stopped (usage limit, 2026-12-26 about 3 AM)
Done: store slice 7a7fc7ed; scripts/build_pal_assets.py and scripts/pals_readback.edit.luau (dry-run only).
Not started: any game code for Part 1 or Part 2.
Art: first versions of all six pals are on disk (assets/art-source/pets/pet-<species>.blend, *-rig-proposal.lua, pals-export/),
uncommitted. The artist was stopped mid-review. Still to do: signature palettes, rounder inner ears on fox and puppy, PALS.md,
UPLOAD.md, the line-up sheet. assets/garden-babies/mouthTex.png is a stray new file; check it before committing.
Update, same night: art done (026b66f8), Part 1 done and reviewed (8eb379c4), Part 2 done and reviewed (this commit). Next: sign in to Studio (Spencer),
