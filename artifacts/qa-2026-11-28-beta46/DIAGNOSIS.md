# Beta (46) diagnosis (Opus, read-only, 2026-11-28; lines as of 45173071)

Format as beta 44: cause with file:line, likely fix, specs to touch. Nothing in `src/` was edited. Note: the main checkout
has an **uncommitted** edit to `src/client/GroveWorld.lua` (another session, note 2); lines below are the committed tip.

## 1. BLOCKER: the deck tour never starts (onboarding stuck)

**Cause: the tour's ready gate opens about 3.4 s after the deck's input is live, so the player's first tap drops a ball,
and `drops > 0` disqualifies that opener for good.**

- Gate: `DeckTour.lua:268-279` (`stepGate`) needs `Tour.bootDone` (`:63-68`): a boot **finish** counted after the deck
  opened (`finishes > mark`), or `NoBoot` = 4 s (`:38`), then `ReadyAfter` .4 s (`:37`).
- A boot finish is counted only in `Boot:finish` (`DeckBoot.lua:77`), which only `Boot:play` reaches. With Alive
  `deckfeel` on, only the **session's first** open plays the sheet (`DeckTransition.lua:308-313`, `Feel.fullBoot`,
  `DeckFeel.lua:61`). Every later open is `Boot:scanOpen` (`DeckTransition.lua:316`; `DeckBoot.lua:196-224`): `mark`
  never plays, so **`finishes` never moves**.
- On a fresh save the first open is the Welcome deck (route "initial", `RoomView.lua:1522`). So the tour's opener, the
  second open, falls back to `NoBoot`: ready at about 4.5 s. Input is live at 1.05 s (`DeckFeel.lua:46`;
  `revealFeel` returns, `DeckTransition.lua:325`, RoomView `busy` clears).
- Nothing holds drops before the tour is active: `dropEgg` checks only `deck.tourHold` (`init.client.lua:3138`), which
  is set only once the tour starts (`DeckTour.lua:318`).
- First drop → `Tour.opener` false (`:52`, `drops == 0`) → `Tour.wants` false forever. The round ends →
  `stats.rounds = 1` → `Tour.wants` refuses (`:58`), and the deck lesson counts as done (`TeachLessons.lua:96`).
- The course still cannot end this session: `Lessons.allSet` (`TeachLessons.lua:157-163`) needs the `deckTour` latch,
  which only the tour sets (`DeckTour.lua:222`). The server backfills it from `rounds >= 1` only on the next load
  (`TeachMarks.lua:191`). So the session has no tour, no "You're all set!", and no graduation. That matches the note.
- Ruled out: lesson facts (the deck invite showed, so `f.on`, `rounds == 0`, no latch); the Outfit-gift ordering
  (`TeachLessons.lua:116` opens `deck` on `outfitSeen`; correct); plan/cards (glass HUD keeps the card names as direct
  children, `DeckScreen.lua:1238-1300, 1506+`); WindowFocus (the tour never reads focus; see 15); guided round (shot-83
  is unguided, "Easy ×0.8", which `opener` accepts).

**Pure reproduction** (a scratch Luau rig on the real `DeckTour.lua`, fake deck, 0.05 s steps):
`boot.finishes = 1` (the Welcome open), `bootHost.Visible` for .47 s (scan .12 + mark .2 + lit .15), no `playing`:
- t = 1.10 s, input live: tour not active, `tourHold = false`.
- Tap at ~1.55 s (`ctx.drops = 1`): **tour never starts** (checked to t = 11.6 s).
- Control, untouched: the tour starts at t = 4.55 s (NoBoot 4 + .4).
- Control, `finishes` 1 → 2 (a real boot end): starts at .95 s.

Existing specs pass: DeckTour (10), TourRound (4), TeachLessons, GiftChain, BearNeeds, TeachMarks (7). The DeckTour
rig models only `play`/`finish` boots (`scripts/DeckTour.spec.lua:93-97`), never a scan open. That is why this shipped.
`DeckBoot.spec` is Studio-only (it fails offline with "require of a missing module"; this was already so).

**Fix (all three):**
1. Count the scan open: at the end of `Boot:scanOpen` (`DeckBoot.lua:220-224`), `if ok then self.finishes=(self.finishes
   or 0)+1 end`. `showing` (bootHost visible until `Boot:fade` ends, `:126`) still holds the ring until the LCD is lit.
2. Close the race: in `Tour:step` (`DeckTour.lua:311`), while `Tour.wants(f, ctx with ready=true)` holds but the
   gate is not ready yet, call `self:hold(true)` (a pending flag). Release it if the opener stops qualifying (left, over,
   overlay). Even with fix 1, input goes live (+.35 s after the fade) before the ready gate opens (+.4 s). Also lower
   `NoBoot` to ~1.5 s, so a missed boot signal never holds drops for 4 s.
3. Safety net: `Lessons.allSet` (`TeachLessons.lua:161`) treats `Lessons.done("deckTour", f)` (a round played) as the
   tour seen. Then a missed tour still gets "You're all set!" in the same session, instead of only after a rejoin.

Specs: DeckTour (a scan-open case: `finishes` unchanged, host shown .47 s, ready .4 s after the fade; a tap during the
gate is held, never drops; pending hold released on leave), TeachLessons (`allSet` with `rounds=1` and no latch →
"card"), DeckBoot (Studio: scanOpen bumps `finishes`), TourRound unchanged.

## 2. Grove distant falls under a white plane

- `GroveWorld.lua:33` (committed): `Falls.out = .6`. Beams `~:137-168`: one **straight** Beam per fall, top → bottom,
  pushed .6 along the flattened normal, `Segments = 1` (`:165`; `:171` in the uncommitted copy).
- The mesh is not straight. `scripts/build_world_grove.py:549-553` draws each sheet with an ease-out profile
  (`1-(1-s)^2` horizontally, linear vertically): it bows out ahead of the top-to-bottom chord by 25% of the
  horizontal run at mid height. The falls run 13.8 to 16.7 studs horizontally (WorldGrove falls), so the sheet is
  ~3.5-4.2 studs in front of the beam mid-fall.
- The template is opaque, vertex-white, double-sided, emissive .8 (grove manifest `GV_Falls__fall`; `:1408-1411`).
  So it hides the beam everywhere except near the ends, where sheet and chord meet: "animation underneath at the top".
- The uncommitted edit (aqua, Transparency .32, out 1.1) only half-fixes it: 1.1 < ~4.
- **Fix:** bend each beam onto the sheet. The profile is an exact quadratic: P0 = top, P2 = bottom,
  P1 = (bottom's X/Z, mid Y). Use cubic handles C1 = P0 + 2/3(P1−P0), C2 = P2 + 2/3(P1−P2).
  - Attachment0: `CFrame.fromMatrix(top+n*out, unit(C1−P0), across)`, `CurveSize0 = |C1−P0|`.
  - Attachment1: Axis `unit(P2−C2)`, `CurveSize1 = |P2−C2|`.
  - SecondaryAxis stays `across` (still ⟂ the tangent), `Segments ~10`, `out ~.4`.
  - Keep the sheet's translucency. A pure `GroveWorld.fallCurve(fall)` goes in Grove.spec (handles on the sheet's
    midpoint ±.05).
- Alternative: export the sheet's 8 `line` points per fall in the manifest and chain 7 beams.

## 3-5. Cliff stairs seams, the big chunk, missing colliders

**Who owns the cliff path:**
- `CliffDenSwap.lua:39-76` swaps in `W7_CD_CliffPath__cliff_rock` / `__dirt_path` (WorldBeta pack). It adds invisible
  collision boxes `W7C_CD_Box_*` (`:80-95`; CliffDenData: 49 tread, 31 backwall, 19 lip, 15 wall, and others) and the
  `W7C_CD_Ground_*` 8×8 columns.
- `WorldFinishMount.lua` slice `path` then hides those two meshes and draws `W7_F_Path*` art. All the art is
  `still` (no collide/query, `:31-34`). `hideBoxes` = lip, fin; lipstone boxes are added instead (WorldFinishData).
- So the path collides only through boxes, and the art can drift .54 studs off them (report `stepMaxDeviation 0.543`).

**Note 3 (see-through at the bottom and top):** the path pack's own build report
(`assets/world/world-finish/world-finish-path.json` → `report`) lists:
- holes `[-71.88, 22.43, -58.0]` area 11.3 "path": at the top (arrival `-71.5, 29, -60.6`);
- holes `[-37.47, 9.44, -93.93]` area 169.4 "flank": at the bottom (path start `-20, 4.6, -88.4`);
- `backingDropped` two backing pieces at `(-32.8, 2.5, -90.3)` and `(-35.0, 4.6, -93.1)`.

Several meshes are not double-sided (`doubleSided` null: PathRocks, PathBacking, PathOverRocks_*, W7_CD_Region__cliff_rock),
so from behind they vanish. **Fix:** in the path builder (WORLD-FINISH-ART-BUILD; Fable lane), close the two holes, keep the
two backing pieces, and mark the backing, rocks and region double-sided. Specs: WorldFinish.

**Note 4 ("a big chunk above the bottom"):** likeliest `W7_CD_Region__cliff_rock` (centre `-26.9, 14.0, -91.0`, 82×25×70:
right above the path's foot) or `W7_F_PathOverRocks__cliff_rock_1817` (`-52.5, 13.3, -81.1`). Needs one Studio look
from the path foot. If it is an invisible block, list `W7C_CD_Box_*` / `W7C_CD_Ground_*` there that rise above the
drawn dirt.

**Note 5, likeliest missing-collider classes:**
- (a) **Aero kit tree trunks**: `cloneTrunk` → `inert` (`AeroKit.lua:61-65, 131-137`); only rocks (balls `:161-170`)
  and the fountain stem collide. If the kit hides the merged `W7_Trunks` (collide true) by transparency, the old
  invisible trunks still collide where no trunk is drawn.
- (b) frond bushes and understory, by design (`LoungeWorldV7Art.lua:363`, `UnderstoryClient.lua:24`,
  `WorldDressingClient.lua:64,105`).
- (c) WorldV7 visuals flagged `collide=false`: Landmarks 2, Stations 3, EggsStation 3, Lantern, Vegetation, Chimes,
  CradleMobile, Crystals (WorldV7Data).
- (d) WorldFinish art between boxes (above).
- (e) the grove, all inert (`GroveWorld.lua` header), if players reach it.

Fix: a Studio audit that lists visible MeshParts ≥2 studs with `CanCollide=false` inside `CliffDenData.safe` / the
walk grid, then adds simple box/ball colliders (as the kit's rocks) for trunks, landmarks and stations.

## 6. Napping egg floats over its rock

- Placement: `EggCorner.nestSpot` → `Corner.NestSpot (-31, 4.07, -11)` (`EggCorner.lua:34, 233-237`): the Eggs
  station is split (WorldV7Data has `W7_EggsStation__*`). The nest is the twig nest there (shot-81 has no awning).
- Ground is one centre ray (`init.client.lua:5361-5366`), used only within `GroundSlack` 1 stud of 4.07
  (`NestClient.lua:102, 530-539`), else 4.07 is used blind. The station marble it stands on is hidden with
  `CanQuery=false` (`EggCornerWorld.lua:249-253`; its bottom was 3.80). The ray then hits the invisible
  `W7C_Ground` tile (top ~4.0), not what is drawn.
- The twig mound is a flat 3.5-stud disc (`NestClient.lua:289`). Any slope, dais edge or rock under it shows a gap.
- **Fix:** sample ~8 rim points at r 1.6 plus the centre, filtered to visible parts (or `WorldMesh` attr). Seat at the
  highest hit, and add a short skirt or straw ring down to the lowest. Or move `NestSpot` onto flat ground. Studio
  probe first: print the hit instance and Y at the centre and the rim (`scripts/probe_nest_spot.luau`). Specs:
  NestSpot, NestClient.

## 7. "We can ride the balloons?"

- Nothing in code makes them rideable. Drift balloons: every part `CanCollide/CanQuery/CanTouch=false`
  (`DriftLanternsClient.lua:116-122`); mascot rigs quieted, also on DescendantAdded (`:124-127, 275-276`). The Dash
  balloon is "never collides" (`DashBalloon.lua:14`).
- The tester was very likely prompted by our own test doc: `TEST-PASS-B46.md:28` "**Ride a balloon** or watch them".
- Fix the wording ("Watch the balloons"). If they did stand on one, check in Studio for a pet-visual write that turns
  `CanCollide` back on a mascot part.

## 8. Free egg! badge clips the machine

- `GiftRibbon.lua:76-78`: `AlwaysOnTop=false` (depth-tested), `StudsOffsetWorldSpace = L.tag − L.bow`. `L.tag = bow +
  (0, −.62, 0)` (`GiftArt.lua:116, 137`) lies in the dial's face plane (`Ribbon.face`, `:39-53`). The machine's
  green collar bulges in front of that plane below the dial, so the pill is cut.
- **Fix:** give the tag an outward Z in face space, `bow + Vector3.new(0, −below, out)` with `out ≈ .9` (GiftArt
  `tag.out`). Optionally `below` ~.4. Keep `AlwaysOnTop` false (it must hide behind the machine from the back).
  Spec: GiftArt (layout tag z > collar radius).

## 9. Nest hatch has no reveal

- The server sends `{kind="claimed", receipt={egg, kind, item, stars, pet}}` (`NestHost.lua:268-269`). The client
  plays a 2 s in-place pop (`NestClient.lua:1363-1368, 1530-1550`), then `reward` (`:1369-1377`): a rail toast "Got
  {item}" plus a "+N ★" float. There is no stage.
- Reuse `GiftStage.show(playerGui, record, options)` (`GiftStage.lua:133`), the machine's full-screen
  HatchItemStage path. Call it at `NestClient:reward` (t ≥ .6), under a busy gate, with:
  - hat/neck as a wearable record: `Stage.Wearables` (`:31`); the pet wearing it via `Rack.wearing`
    (`RackShop.lua:433`), one key "So cute!";
  - toy as the `toy` recipe;
  - charm as a new row;
  - **Stars as a new recipe** (`Stage.result` returns nil today, `:33-56`; HatchDisplayItem needs a Stars display).
- Decision for Spencer: the "all eggs crank" rule (every egg plays the machine crank + emerge before its reveal). Does
  the nest egg keep its own in-place hatch and then the stage, or walk to the machine? Specs: GiftStage, NestClient.

## 10. Outfit Egg previews: whose look?

- The pet's **current** look, not a bare rig. `nurseryView.appearanceFor` (`init.client.lua:1091-1106`) = the
  garden appearance plus toys, features, worn wearables and toy skins. `Rack.wearing` (`RackShop.lua:433-443`) empties
  the item's slot keys and puts the item on. The sheet uses it (`RackPicks.lua:33, 131-134`), and so does the gift
  reveal (`init.client.lua:6455-6456`).
- Shot-79 is a fresh save: the Outfit gift now comes **before** Paint, so the Bear really is unpainted white.
- Caveat: `RackPicks` caches `base` once per sheet (`:131-134`), so a paint or equip made while the sheet is open is not
  reflected. Nothing to fix unless Spencer wants the gift after Paint.

## 11-12. Fruit eating sound; a stat boost

- With Alive `fruit` on (beta): five bites `snack_nom_a/b/c` at .6, `snack_gulp` .5, `snack_happy_squeak` .5
  (`GardenFruit.lua:157-161`; `LifePet.lua:243-258`; ids `BoardAudio.lua:59-60`: 118900084273341, 126750068296693,
  116046377032257, 94280129016754, 118931768213631). These are the Stat-Egg snack takes, chewy rather than cute.
  With `fruit` off, the cue is `dewdrop_nibble` (`LifePet.lua:235, 266`), which has **no id anywhere**: silent.
- For a cuter sound: Fable/Astra picks softer, higher "nom" takes; the playback pitch is ~1.0 (`:248`), and raising it
  to ~1.15-1.25 is a quick test.
- **A stat effect exists but is invisible:** `FruitHost.lua:1-21` pays `GardenFruit.XP = 2` Heart XP
  (`GardenFruit.lua:16-19`, one per 60 s, 12 a day) via `Hatching.fruitClaim` (`HatchProgress.lua:1997`) → FruitState
  → StatState. The client only writes a player attribute on "fed" (`init.client.lua:5679-5683`).
- Hook: on `{kind="fed", xp>0}` show "+2 Heart" over the pet (StatToasts / the nest's float style). A bigger boost is
  a `GardenFruit.XP` change (server-only). Specs: GardenFruit, PetFruitEating.

## 13. Stats in onboarding

- The stats lesson was cut in beta 44 (`ONBOARD-SIMPLIFY-BRIEF.md:72`). `Lessons.Order` is dress, reset, deck
  (`TeachLessons.lua:39`); the `stats` bit 13 remains (`TeachMarks.lua:22`). The Things learn rows are customize,
  dress, quests, book, style (`ThingsPage.lua:14`): **no stats row**.
- The pieces exist: StatsPanel, StatGuide, the pet screen's Stats key (glyph Y), and the old "See {pet} grow!" copy
  (`teach.stats`).
- Cheapest: a `stats` learn row with Show me → pet screen → Stats, ticked by the latch. Or a 7th step after the
  all-set card. Design call (Astra/Fable).

## 14. "Let's try playing a game!" not centred

- `GiftBubble.lua:39-52`: a fixed 260 px pill. Head at y 10, h 26 (the top half) and the sub at y 36. The deck invite
  has a head only (`GiftChain.lua:85`), so the line sits high with an empty bottom half.
- The head is 260−102 = 158 px wide at 20 px ExtraBold, no wrap or scale. The ~230 px line runs under the ×
  (shot-82).
- **Fix:** when `sub == ""`, centre the head (`y = (H−26)/2`). Size the pill to the text (TextService width + 66 + 40,
  clamp ~200-340) and the BillboardGui with it. Or wrap to two lines. Spec: a pure `Bubble.layout(headWidth, hasSub)`.

## 15. Deck-button ring hidden while unfocused

By design: the deck lesson's target needs `gardenFree()` (`init.client.lua:6824-6826`) → `Needs.blocked` →
`ThingsTips.lua:41` "away" when `windowActive == false`. Not part of the blocker (the tour never reads focus).

## 17. Deck "waiting to catch up with the network"

- No such string exists in UICopy, and streaming is off on the beta (PLAY-BUILD beta 15), so it is not the engine's
  pause. Likeliest it is the held tap: `ClientRoundDriver.lua:172-181` (`dropWait`: Hello / **Unrevealed** /
  Backlog) holds a tap up to `HoldTapSeconds` 1.5 s (`:47`).
- The server reveals only `L.Reveal = 5` slots plus 2 queued ahead of its acked drops (`BoardLockstep.lua:43-44`), so
  fast tapping at ~300 ms RTT outruns it. The other candidate is a B4 rollback replay (the mirror eases balls).
- Fix: Studio `/netsim 300` and read `held / heldMsMax / heldExpired / rollbacks` from the driver stats. If held
  dominates, raise `L.Reveal` to ~8 (server change, BoardLockstep spec plus DeckNetFeel.spec). Specs: DeckNetFeel,
  BoardLockstep.
