# Slice 3 plan: R3 first petting + R4 gift where you stand (Opus, 2026-12-03)

Implementation plan for `SLICE3-BRIEF.md` (Fable, binding for looks, timings and copy) and SCOPE R3/R4. Tree read at
df1564d1. Phase 1: no source changed. Line anchors are at that commit.

## 0. Findings that shape the plan (read these first)

1. **The server cannot pay "at once" today.** `PetContact.lua:15` pays only after `OpportunitySeconds=1.5` of unbroken
   leased contact (begin -> grant round trip -> pulses). A tap-and-lift on a phone never pays. So "the first touch pays"
   needs (a) a client **first hold**: on the first visit the lease keeps pulsing after the finger lifts, until Saved or
   `FirstHold=3` s, while the screen is open; and (b) recommended, a server **first opportunity**: a save with
   `lastPetAward==nil` pays after `FirstOpportunity=.3` s instead of 1.5, behind `petfirst`. (a) alone works but lands
   the Saved receipt at about 2 to 2.8 s, so the 2.5 s "Saving..." pill would show often. `Nursery.awardPet`, the cap,
   the spacing and the lease checks are unchanged either way. The server already says it checks continuity, not touch
   (`PetContact.lua:1`), and a held gamepad X already rubs with no movement, so (a) opens nothing new. **Architect: pick
   (a) only, or (a)+(b).**
2. **The saved fact for "first petting paid" is `state.lastPetAward ~= nil`.** It is in the owner snapshot
   (`init.server.lua:289`, read by GiftChain:177, TeachLessons:113, OnboardGuard:72), written inside the award
   transaction (`HatchProgress.lua:1173`) and never cleared (`FirstHello.lua` header; `validVersion` keeps it while
   `petCount>0`). The PetContactIntent's `saved(receipt)` (`init.client.lua:750`) is the same server answer, earlier,
   and `AlreadySaved` comes back as Saved too. No new field and no new coach bit.
3. **New Onboard switches default ON, on live too.** `Onboard.resolve` (`Onboard.lua:87`) treats a missing key as on,
   and `Places.on` opens live. Plan: `Onboard.Defaults={petfirst=false,giftHere=false}` (the `Alive.Defaults`
   pattern, `Alive.lua:52`). The beta's own ConfigService (universe 10777916361) sets `onboard_petfirst` and
   `onboard_gifthere` to true. Live stays off until Spencer ships.
4. **`/onboard giftHere on` cannot parse.** `OnboardConfig.parse` lowercases the message and then calls `table.find` with
   the exact id (`OnboardConfig.lua:18-20`), so "gifthere" never matches "giftHere". Fix: match case-insensitively.
   The ConfigService key is `onboard_gifthere`. The attribute stays `Onboard_giftHere`, as the task names it.
5. **The summon says nothing when it refuses** (`init.server.lua:2459-2463`). The hop needs a refusal to fall back to
   the lead, so the server answers `{moved=false, reason}` only when the ask carries the new value `"hop"`. Today's
   buy summon sends no value and gets exactly today's behavior.
6. **`Garden:carry(id, spot)`** (`GardenState.lua` after 466, used by the Hush at `init.server.lua:3486`) moves the pet
   with the owner in the same step and poofs it for every client. The hop carries the Bear with it to
   `EggCorner.bearSpot` (`EggCorner.lua:240`, machine-local (2.6, 0, 3), about 3 studs beside the stand spot at
   (0, 0, 4.5)). That is GiftBearRun's own spot, so no run follows (`Run.Home=4`).
7. **Coach bits are full; TeachMarks bits 23 to 30 are free** (`TeachMarks.lua:19-38`, `Teach.valid` accepts any integer,
   OR-only, so v1203 keeps them on a rollback). The server refuses every teachMark once `done` is set
   (`init.server.lua:2922`), and "Egg time!" mostly comes after graduation, so its two bits need an exemption.
8. **Numbers in the brief that fight the code:**
   - The lead's 14 studs/s, 12 ahead and 7 to resume are PetLead's numbers from before beta 40. Today the nest lead uses
     18, 22 and 14 (`PetLead.lua`). The brief says "exactly as the nest lead does", so I keep PetLead as it is.
   - The hint is 16 px on a computer and 14 px on a phone (`PetCuddle.lua:187`), not the 20/16 the brief says is
     "today". Keep 16/14 unless Fable says otherwise.
   - The brief says "seven new strings", but its table lists six.
   - There is no machine "hello" animation. The open crank (`EggMachineClient.lua:320`, clicks and a tok) is the
     nearest thing, so I use it.
9. **Spencer, beta 58:** "get rid of the you can hatch an egg! over the pet after onboarding" (`GiftChain.lua:265`).
   R4's "Egg time!" brings back a version of it (once per save, new words, an invite). SCOPE R4 was approved, but
   **Spencer should confirm this before it ships**.

## 1. Switches (`Onboard_petfirst`, `Onboard_giftHere`)

- `src/shared/Onboard.lua:59-61` Features/Attributes/Keys: add `petfirst` (Onboard_petfirst, onboard_petfirst) and
  `giftHere` (Onboard_giftHere, onboard_gifthere); `:82` switches table; new `Onboard.Defaults`; `resolve(configValue,
  override,ceiling,feature)` returns `Onboard.Defaults[feature]~=false` for a missing value (callers without `feature`
  unchanged); `OnboardConfig.lua:30` passes the feature through. Header comment lines for both.
- `Onboard.petFirstOn()` = petfirst and `guide` (R3 rides the guide's "Pet me!"); `Onboard.giftHereOn()` = giftHere and
  `gifts` and `corner`. Both read once per session where noted.
- `OnboardConfig.parse`: case-insensitive feature match.
- **Off contract:** every new branch is `if <switch> then new else today`. The two switches are independent: petfirst
  alone keeps today's gift; giftHere alone keeps today's petting (the `early` hello path then still exists, see 3.5).

## 2. R3: the first petting

### 2.1 Pure rules: `src/shared/PetCuddle.lua`
- `C.Instant=table.freeze({fill=.25,plate=.35,pulse=2.5,pulseScale=1.12,pulseTime=.4,idle=4,saving=2.5,dots=.4,hold=3})`
  (`hold`: the first hold in 0.1, `FirstHold`).
- `C.new(first)` (`:54`): `first` may be `"instant"`; state gets `instant=true`, `touchAge=nil`, seconds = `C.Fill.seconds`
  (the rub after it is a normal visit). `true` keeps today's `C.First` path untouched.
- `C.step` (`:72`): an instant state's first contact sets `touchAge=0` (event `touched`), the shown fill target 1, and at
  `touchAge>=C.Instant.fill` fires the normal burst (`bursts+=1`, fill `burstTo`), then `instant=false`. No stage events
  on the way (no stops). Rubbing after that is today's code.
- `C.idleCloseDue(state,burstAt,lastRubAt,now)`: an instant-mode visit with a burst, idle `C.Instant.idle` s since the
  later of the burst and the last rub. `C.closeDue` (`:59`) is false for an instant state (no 0.8 s close).
- `C.backPulseDue(burstAt,now,done,reduced)`: once, 2.5 s after the first burst, never under Reduced Motion.
- `C.savingDue(touchAt,paid,now)`: no answer `C.Instant.saving` s after the touch; `C.savingDots(t)` -> 1..3.
- `C.firstHold(state,touchAt,paid,now)`: keep the lease alive (finger up allowed) from the touch until paid or `hold` s.

### 2.2 The screen: `src/client/PetCuddleUI.lua`
- `begin` (`:230-264`): read `deps.instant()` once with `deps.first()`; `C.new("instant")` when both. Hint (`:360`, `:500`):
  `pet.cuddle.touch` until the touch, `pet.cuddle.more` after the burst (instant visit), `pet.cuddle.rub` otherwise.
  On an instant visit the hint does not fade on the first rub (it changes words instead).
- `step` (`:544-584`): on `touched`: `settle` haptic, heart pop; `shownFill` eases to 1 over .25 s (Quad out, its own ease
  for this one move); burst at .25 as today (`:561`, chime then); `deps.hello()` at .35 (the gold plate, 2.4); first-burst
  time kept. Closing: instant visits use `C.idleCloseDue` with today's retry/give-up loop (`:571-584`); the Back face pulse
  (a UIScale on `backFace`, built at `:197`) at `C.backPulseDue`.
- Saving pill: a small glass pill (14 px Bold, ink 70%, white 90%) under the plate's spot, `pet.cuddle.saving` + 1..3
  dots, shown while `C.savingDue` and hidden the frame `deps.paid()` is true. Never over the pet.
- Accessors for RoomView: `Cuddle:touched()` (this visit's first touch), `Cuddle:touchAt()`.

### 2.3 Contact: `src/client/RoomView.lua`
- Cuddle deps (`:209-213`): `instant=function()return self.cuddleInstant==true end`, `hello`, `paid`. `cuddleInstant` read
  once beside `cuddleFirstVisit` (`:1310-1312`) from `self.cuddlePetFirst()` (set by init).
- `updatePetContact` (`:1436`): while `C.firstHold` holds, a lifted finger does not end the contact (`contactEligible`
  gets a `held` flag that skips only `focusUI:contactValid()`; focusing, camera, root, menus still end it). The purr
  and boop do not repeat. Closing the screen always ends it (lease `end`; a Saved within `LateSavedSeconds=4` still lands).

### 2.4 The plate and the receipt: `src/client/init.client.lua`
- `roomView.cuddleHello` (new): `affection:showHello(1+FirstHello.Bonus, ...)` when the hello is predicted (flag
  `FirstHelloBonus`, snapshot `lastPetAward==nil`, `stats.rounds==0`); otherwise nothing early. Marks `clientUI.helloShownAt`.
- `saved` (`:750-762`): when the plate already showed for this visit (`helloShownAt` within 6 s), no second plate (the
  HUD count is the truth); `helloQuietUntil` as today. Also sets `clientUI.petPaidAt` (BearNeeds reads it).
- `roomView.cuddlePetFirst=function()return needs:petFirst()end` beside `:6876-6877`.

### 2.5 Server (only with finding 1(b)): `src/server/PetContact.lua`
- `Contact.FirstOpportunity=.3`; `:119` uses `options.opportunity(state)` when given (nil: 1.5 as today). init passes
  `opportunity=function(s)return if s.lastPetAward==nil and Onboard.on("petfirst")then .3 else nil end` (`:1447`).

### 2.6 "Pet me!": `src/client/BearNeeds.lua`
- `Needs.facts` (`:52-82`): `petPaid = state.lastPetAward~=nil or live.petPaid==true`, `petFirst = live.petFirst==true`.
- `Needs.closed` (`:86`): `needHi` = `if f.petFirst then f.petPaid else f.saidHi` (after the mask check, which a
  returning save's saved bit still satisfies). So a greeting, a wave or the screen opening no longer closes it, and the
  mark loop (`:442-446`) sends `needHi` only once paid.
- New pure: `Needs.HiReask=table.freeze({first=2,late=6,lateFrom=3,wait=6,gains={1,.7,.5}})`,
  `Needs.hiReaskAfter(backouts)` (2, or 6 from the third), `Needs.hiChirpGain(n)`, `Needs.hiClose(c)` ->
  `"paid" | "wait" | "backout"` from {paid, touched, closedAt, now} (touched and unpaid: wait up to 6 s, then backout).
- Controller (`:341-557`): `petFirst` read once at ready (`:383-391`, `d.petFirst()`). Track focus edges with
  `d.greeting()`: open -> `PetOpened` (2.7) if unpaid; close -> `Needs.hiClose` with `d.petTouched()`. While it says
  "wait", needHi is hidden (no clock). On a back-out: `backouts+=1`, `PetBackedOut`, `reaskAt = closedAt+hiReaskAfter`,
  `popNext=true`, `shownFor.needHi=0`, `nudgedAt.needHi=nil` (the 20 s/15 s rhythm restarts). The show rule (`:473-479`)
  for needHi after a back-out uses `reaskAt` instead of `Needs.Return`. On its first show after a back-out:
  `bubble:pop()` (new, 0 -> 1.1 -> 1.0, .2 s; plain show under Reduced Motion), `d.chirp(gain)`, `d.faceOwner(1.5)`.
  Nudges (`:510-517`) pass `hiChirpGain`. Never parks, no x (as today).
- `firstCuddle()` (`:238`): with petFirst, `guide and not closed("needHi")` (any unpaid visit is an instant visit, so a
  failed first try is tried again). `firstCuddleDone` is a no-op with petFirst.
- Close transition (`:453-463`): with petFirst, `d.firstPet()` (the settle buzz) is skipped (the touch had it), and
  `d.react("needHi")` (the cheer) waits until the garden is free (the receipt can land while the screen is still open).
- init deps (`:6788`, `:6821-6822`): `petFirst=Onboard.petFirstOn`, `petTouched=function()return roomView:cuddleTouched()end`,
  `chirp(gain)` scales its .3, `faceOwner(seconds)` (the PetTrail `face` helper, `:3824`), `live.petPaid` from `clientUI.petPaidAt`.

### 2.7 Funnel beats (`PetOpened`, `PetBackedOut`), never `record()`
- `Onboard.lua`: `Onboard.Beats=table.freeze({PetOpened=true,PetBackedOut=true})` and pure `Onboard.route(name)` ->
  `"beat"` (Beats), `"record"` (Events), or nil.
- `init.server.lua:1901-1905`: `route=="beat"` -> `board.firstSession:beat(value)` only (has pet, firstSession), return.
  FirstSession.V4Beats already names both (`FirstSession.lua:87-93`), and `PetBackedOut` is already a timer in
  `v4Timer`. Nothing new reaches AnalyticsService but the one `V4Beat` event.
- The client sends each once per session (a latch in BearNeeds), whatever the switches say. The server keeps only
  v4 sessions of new saves. A back-out with petfirst off is "the screen closed with no Saved receipt while Pet me! was
  owed". **Architect: or send them only with petfirst on?**

## 3. R4: the first gift where you stand

### 3.1 Server: the hop
- `src/shared/MachineSummon.lua`: `Summon.Hop="hop"` (the ask's value).
- `src/server/MachineSummonHost.lua:72-86` `summon(player,board,deps)`: after `place`, when `deps.carry`:
  `deps.carry(board,(frame*CFrame.new(Corner.BearSpot)).Position)` (the carry may refuse: pet in park/care/race; then it
  just follows, poof-free as today).
- `init.server.lua:2459-2463`: `local hop=value==Summon.Hop and Onboard.on("giftHere")`; pass
  `carry=if hop then function(b,spot)b.groundAnchor=spot;return garden:carry(player.UserId,spot)end else nil`; on a refusal
  with `hop`, reply `{moved=false,reason=reason}` (today's client ignores `moved~=true`, `init.client.lua:5896`).

### 3.2 Client: `src/client/GiftHop.lua` (new: pure timeline first, then a small controller)
- `Hop.T=table.freeze({squash=.35,dip=.6,clear=.9,shop=1.1,hold=1.2,white=.85,ring=10,fade=.2})`, `Hop.Ring="#FFE58A"`.
- Pure: `Hop.white(t,phase,reduced)` (0 to .85 over .35-.6, held until moved, clears .6-.9 after the move; Reduced: a
  plain .2 s fade to white and back), `Hop.ring(t)` (closing radius .35-.6, opening .6-.9), `Hop.next(c)` ->
  `"ask"|"hold"|"land"|"shop"|"fallback"` from {t, asked, moved, refused, heldFor}.
- Controller: `start(done)` -> bubble squash, Bear chirp and hop at 0; `machineSummon "hop"` sent at .35; the white
  holds until `{moved=true}` and the character is within `Summon.Range` of the machine (replication) plus one frame,
  at most `T.hold` s past .6; then it clears, the ring opens at the machine, the land squash plays, and
  `machine:openCrank()` (the hello). `done(true)` at 1.1 s opens the shop. A refusal, or a timeout, fades the white
  back and calls `done(false)`.
- Ring and white live on one ScreenGui (DisplayOrder over the HUD, under modals; `IgnoreGuiInset`). The sound is the
  existing `poof` at .3 gain. **Risk:** the RoomView camera may ease to the new spot. If a frame of the old place
  shows, snap it under the white (`roomView:snapCamera()` if there is one, else set `CameraSubject` again).

### 3.3 `src/client/GiftChain.lua`
- `Chain.facts` (`:192-247`): `giftHere` (live), `eggTime`/`eggTimeParked` (teach bits, 3.4), `cheapest`,
  `tucked` (nest tucked or n>0, `tuckWaived`, or the nest off), `paid` exists.
- `Chain.nearFor(step,f)` = `MachineSummon.Range` (24) for the first gift (`outfit`) with giftHere, else `Chain.Near` (12).
  `tap` (`:453`) and the at-machine words (`:596`, `:611`) call `self.d.near(range)`; init's `near` (`:7090-7094`) takes
  an optional range.
- `tap` (`:449-463`): first gift + giftHere + not near + `d.hop` + `not f.early` -> `a.phase="hopping"`, hide the bubble,
  `d.hop(function(ok) if ok then self:atMachine() else a.hopRefused=true;a.phase="leading";d.lead("Eggs") end end)`.
  `f.early` (petfirst off, order3's early hello) waits until the snapshot says the gift is ready, up to 1.5 s, then hops;
  otherwise it leads.
- Words: the outfit step's sub becomes `onbGift.hereSub` with giftHere, and `onbGift.paintSub` after `hopRefused` (`Steps` `:108` + a
  `Chain.sub(step,f,a)`). `bubbleOptions` (`:313`): `machine=false` for the outfit step with giftHere (over the Bear,
  brief step 1) until `hopRefused`. Ignored: the locked re-hop every `Chain.LockedNudge=15` s with giftHere (`:605`, 8 today).
- `Chain.Stuck.hopping=5`; `RunPhases` leaves out `hopping` (GiftBearRun stops its run).
- **Egg time! (`pull`)**: `Chain.pullDue(f)` = giftHere, not `eggTime`, `stars>=cheapest`, not `paid` (Stars already
  spent: latched done), `tucked`, not `course` (the deck lesson), not veteran-without-course. `Chain.next` (`:249-274`)
  returns `"pull"` before the `held` return (`:264`) when `pullDue`. `Steps.pull` keeps its keys (the words change in copy).
  `Chain.may`: pull is exempt from count and gap with giftHere. `waitFor("pull")=Chain.PullAfter=3`, and the free-for
  check (`:647`) uses the full 3 s for pull (3 s after a round's result closes), never `Chain.Free`.
- The pull's beats: invite -> `d.pullIntro()` (Bear glances up 0.4 s, faces the player, two 0.6-stud hops 0.35 s each,
  chirp; local visual through the pet's existing hop/look) -> bubble `onbGift.pull` / `onbGift.pullSub` with a price chip
  (`look.price=cheapest`, GiftBubble draws a small Star chip) -> on tap or 4 s shown: `phase="leading"`, the run (3.5).
  Already within 24: straight to at-machine. At the machine (near 12): bubble on the machine (`look.machine`),
  `onbGift.pullHere` / `pullHereSub`, `machine:openCrank()`, GiftGuide glow. The shop opens (`d.shopOpen()`): bubble off,
  `petLead {kind="cheer"}` (the spin), latch `eggTime`. Ignored: a hop with `onb3.thisWay` at 8 s, parked at 16 s
  (the Things row; latch `eggTimeParked`, or `eggTime` if it was already set from an earlier session). The
  "Free egg!" ribbon does not fit an invite, so **Fable: Things row only?**

### 3.4 "Once per save": TeachMarks bits
- `src/shared/TeachMarks.lua:19-38`: `eggTime=23` (done: the machine opened from it, Stars spent, or ignored in two
  sessions), `eggTimeParked=24` (ignored once). `Teach.AfterDone=table.freeze({eggTime=true,eggTimeParked=true})`.
- `init.server.lua:2915-2925`: for an AfterDone id: gated on `Onboard.on("giftHere")` instead of `Teach.allows()`, and
  allowed after `done`. Everything else is unchanged. Neither bit is in `Course`/`Course3`, so graduation is untouched.
- Client: `nurseryRequest:FireServer("teachMark","eggTime")`, and `clientUI.teach.live()` carries it this session.

### 3.5 The pull's run: `src/client/GiftBearRun.lua` + init
- `Run.wanted` (`:30`): `c.anywhere` skips the plaza test. init (`:7177-7188`) makes a second `Run.new` (`pullRun`):
  `want = chain.active is pull and phase leading`, `anywhere=true`, same `spot`, `actor`, `send` and `plan`, and `busy`
  includes `bearRun`. Its `stop` ends only its own lead (as today).

## 4. UICopy (`src/shared/UICopy.lua:248`, `:402-405`)
New: `pet.cuddle.touch` "Touch {pet}!", `pet.cuddle.more` "Keep rubbing!", `pet.cuddle.saving` "Saving…",
`onbGift.hereSub` "Tap to open it!", `onbGift.pullHere` "Pick an egg!", `onbGift.pullHereSub` "Stars turn the crank".
Changed: `onbGift.pull` "Egg time!", `onbGift.pullSub` "You have enough Stars" (unused while giftHere is off: `pull` is
never offered today). Then `export_localization_csv.py` + `sync_localization.py`, recorded in the build's PLAY-BUILD entry.

## 5. Specs (offline, `scripts/run_dash_server_specs.py`)
- `scripts/PetCuddle.spec.lua` (shared, existing): instant visit (touch -> full -> burst at .25, no stage events, then a
  6 s rub); `closeDue` false for instant; `idleCloseDue` (4 s, a rub resets it); `backPulseDue` once, never reduced;
  `savingDue` at 2.5 s only unpaid; `firstHold` window; `C.new(true)` exactly today's First.
- `scripts/Retention3.spec.lua` (new, CLIENT list; add `GiftHop.lua` to the client module patterns `:419`):
  - BearNeeds: needHi closes only on `lastPetAward`/receipt with petFirst; a greeting or the screen opening does not;
    the mask path for an earlier session; `hiReaskAfter` 2,2,6,6; `hiChirpGain` 1,.7,.5,.5; `hiClose` paid / wait (6 s) /
    backout; a controller run: open -> back-out -> hidden -> shown at 2 s with pop + chirp + face; third at 6 s; nudge at 20 s
    then 15 s; never parked; `firstCuddle` true again after an unpaid visit; petFirst off = today (saidHi closes it).
  - GiftChain: `nearFor` 24 only for outfit + giftHere; tap -> hopping -> shop on ok / lead + `paintSub` on refusal;
    `bubbleOptions.machine` false until refused; `early` waits; `pullDue` table (each condition); `next` gives pull past
    `held` only when due; `waitFor("pull")=3` with a full 3 s free; pull exempt; at-machine words; latch on shop open;
    ignored -> parked bit, then done in a later session; giftHere off -> `next` never pull, Near 12, today's words.
  - GiftHop: white curve, ring, `next` (ask at .35, hold to moved, max 1.2 s, fallback), Reduced fade .2 s.
  - Switch parity: both off -> facts/rules equal today's on fixture saves (the Beta66GiftHello fixtures).
- `scripts/MachineSummon.spec.lua` (existing, server): `hop` + refusal -> `{moved=false,reason}`; no value -> no reply;
  `carry` called with the BearSpot only for `hop`; carry refused -> still moved.
- `scripts/FirstSessionV4.spec.lua` (existing): `Onboard.route` (PetOpened/PetBackedOut -> beat, Events -> record, other
  -> nil); `beat("PetOpened")` emits `V4Beat` with `V4_05_PetOpened`, no event named PetOpened, not `lastBeat` for the back-out.
- `scripts/Onboard.spec.lua` (existing): Defaults off for both (missing key off, true on, override wins, ceiling off);
  `OnboardConfig.parse("/onboard giftHere on")`; the other features still default on.
- TeachMarks: in `Retention3.spec.lua`: bits 23/24, `validId`, AfterDone; `Teach.valid` keeps them (rollback).
- Then the full offline run and Studio ZZSpecs copies (memory: studio-spec-running).

## 6. Risks (what could regress)
- **The needs order.** needHi stays open longer (until paid). `NestFirstOrder` and `GuideOrder` wait behind it. The
  nest lead's `Lead.AfterPet` quick return now fires when the receipt lands, which may be while the screen is open; the
  gate holds 2a until the garden is free. Check: tuck lead after a petting with the screen closed by idle and by Back.
- **order3:** the Outfit gift now opens on the paid snapshot, not the live needHi bit (`Chain.helloReady` returns nil
  under petfirst). That is about 1 to 2 s later than beta 66's early path. HelloBeat .3 s still applies. Beta66GiftHello
  must still pass with petfirst off.
- **The tuck lead and the GiftBearRun:** the carry puts the Bear on its spot, so no run should start. A pet in
  care, park or a race refuses the carry and walks. `pullRun` and `bearRun` never both lead (busy).
- **The gift chain's later gifts:** toy, snack, park, Dash, nest and unseen are untouched (giftHere touches only the outfit
  step and pull). The pull is ahead of `held`, so its `pullDue` must stay false during the deck lesson and the tuck, or it
  would hold the course's prompts (`Chain:holds`).
- **Teach and graduation:** the AfterDone exemption covers two ids only. `Course` lists are unchanged.
  TeachLessons:92 iterates `Teach.Bits` (harmless). OnboardGuard's `hi` stall thermometer may count more sessions if
  players back out (it is the same rule).
- **Petting:** the first hold must never outlive the screen (the lease ends on close). The `PetCap` and `Spacing` are
  unchanged. A wrong hello prediction shows "+3" while the receipt says +1; the HUD stays true and this is logged once.
- **Live safety:** with the Defaults off and no config key on live, both switches stay off on live. The new server code
  paths (the `hop` reply, the carry, the beats route, the AfterDone ids) are all inert there.
- **Camera under the white** (3.2), and the shop at 1.1 s covering the machine's hello (Fable's render check 4).

## 7. Order of work (phase 2)
1 switches + Onboard specs; 2 R3 pure (PetCuddle, BearNeeds) + specs; 3 R3 wiring (PetCuddleUI, RoomView, init,
PetContact if chosen); 4 the beats route; 5 R4 server (summon hop/carry, TeachMarks) + specs; 6 GiftHop + GiftChain +
the pull run; 7 UICopy + localization; 8 the full offline run, Studio specs, code review, Fable's render review (6 checks),
then the beta publish with TODO.md, V3-TEST-PASS rows (both switches) and PLAY-BUILD.

## 8. Architect review applied (phase 2, 2026-12-03)

| # | Ruling | As built |
|---|---|---|
| 1 | First touch pays | First hold of a never-paid save retries `begin` every 0.5 s on `granted=false` (not `DailyCap`) until the hold ends (`PetContactIntent.RetryGap`). Server: never-paid save `FirstOpportunity=0.25`. No pulses after the finger lifts. **Deviation:** the `reconcile` refusal branch resets `nextOpportunity` to `now+1` s (`Contact.FirstRetry`), not 0, so a refusal decided inside the write is not retried as a write every pulse. |
| 2 | Paid fact | `lastPetAward~=nil` (or a Saved receipt), checked after the mask. After 3 back-outs in a session needHi closes on the old `saidHi` rule (`Needs.HiReask.escape`; saidHi cleared at the escape so the next greeting closes it). |
| 3 | Switches | `Onboard.Defaults={petfirst=false,gifthere=false}` through `resolve(...,feature)` (OnboardConfig passes the feature) and the specs' `inject` path. Feature `gifthere`, attribute `Onboard_giftHere`. |
| 4 | Hop | `{hop=id}` ask, answered with the id moved or not (`Summon.hopId`/`hopAnswer`); `Near` is success; a buy's `{moved=true}` never completes a hop and a hop reply never calls `summonMoved`. Carry in its own pcall inside `MachineSummonHost.summon`; `groundAnchor` only when carried. On completion the chain checks it is still the same step and the garden is free (no Dash queued or seated, Room mode); else the bubble goes back over the machine, no shop. |
| 5 | Bits 23/24 | The AfterDone exemption replaces both `allows()` and the `done` early return (gated on `giftHereOn`). "Parked before" reads the save's teach mask from the session's first snapshot (`Chain.startTeachMask`). |
| 6 | Order | `pull` after the `held` return and after toy/snack; gated on graduation (`teachMask` done), not the tuck. |
| 7 | Analytics | `PetOpened`/`PetBackedOut` from `PetVisit` whatever the switches; server `Onboard.route` -> `firstSession:beat` only. |

Other build notes: the hop's sound is `spin_whoosh` at 0.3 (no `poof` in the kit; Fable to pick). The shop after a hop opens
directly (`openShop(kind,{direct=true})`) because the land already played the machine's hello. "Egg time!" parks to
nothing visible (no ribbon or Things row: it is an invite). The pull's ignore clock pauses while the player is closing
in on the machine (`Chain.Moving`), so following the run is never "ignored". With `teach` off there is no graduation,
so "Egg time!" never shows.

Code review (GO WITH CHANGES) applied: "Egg time!" parked or done this session is never due again (`pullClosed`, so park,
Dash and nest follow); the never-paid fast retry is capped at `Contact.FirstRetries=3` a session, then SpacingSeconds; a
Saved receipt for the first hold's earlier generation (lease cancelled mid-award, then the retry) is kept (`a.prior`, and
through `recent` after release); the hop carry clears `board.upAnchor` like the tier carry. Specs: Retention3 (2 cases),
new Retention3Server (PetContact cap).
