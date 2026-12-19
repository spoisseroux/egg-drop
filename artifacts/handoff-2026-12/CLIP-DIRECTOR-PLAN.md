# Clip director v1: implementation plan (Opus, 2026-12-18)

Spencer, 2026-12-18: *"can we do a debug tool that makes a bunch of tiktok worthy sequences happen so we can record and clip to be tiktoks, trailers, etc"*.

Creative brief (governs shots, camera rules, clean feed, reel order): `CLIP-DIRECTOR-BRIEF.md` (Fable). Background scope: `CLIP-STUDIO-SCOPE-2026-12-01.md` and its `CREATIVE.md`. This is the small buildable cut: a director in the game that stages each sequence, drives the camera and gives a clean feed. Spencer records it with OBS (60 fps) in Studio or in the Roblox player on the beta.

## Goal

The owner types `/clip hatch` and gets a 14 s, clean, camera-directed take: no HUD, no chat, no nameplates. Every take leaves the save, the camera, the HUD, the hour and the pal as they were. It never runs on live and never writes a save.

## Commands (owner block only: the beta place or Studio, `SimCheck.isOwner`)

| Command | Does |
|---|---|
| `/clip list` | The ids and their lengths (reply line) |
| `/clip <id> [9x16\|16x9]` | Stage and roll one sequence; the shape defaults to the window's |
| `/clip reel [from <id>]` | All sequences in Fable's reel order, 2.0 s black gaps |
| `/clip clean on\|off` | Clean feed outside a take |
| `/clip frame 9x16\|16x9\|hold\|off` | Safe-area guide (hidden when a take rolls unless `hold`) |
| `/clip stop` | End the take, restore everything |
| `/clip glimmer armed` | Wait for the next real Epic+ reveal, then run the glimmer cameras on it |

## Architecture

- **`src/shared/ClipShots.lua`** (pure data and checks): each sequence is `{id, length, hour, shapes, avatar, payoff={guis}, beats={{t0,t1,cue?,shot={move,subject,size,fov,height,yaw,ease}}}}`. Pure checks used by the specs: FOV inside 25-60; at most one WHIP; 1.2 s handle and 1.0 s tail; beats contiguous; every cue a known cue name; reel order is a permutation of the ids. Also `ClipShots.parse(message)` for the command (pure).
- **`src/shared/ClipCamera.lua`** (pure math): solve a camera CFrame from a subject (position, look vector, height), the wanted size in frame (fraction of height or width), FOV, aspect (9:16 / 16:9), yaw offset and height offset; the vertical rule (eye line 55-62% up). Moves are eased interpolations between two solved poses (LOCK, PUSH, TILT, ORBIT, FOLLOW, CRANE, WHIP, RACK=FOV change, STILL). Unit-testable without Roblox (CFrame stubs in the spec runner as the other camera specs do).
- **Server `src/server/ClipHost.lua`**: the `/clip` handler (one `reply.run` in the owner block) and the server cues a sequence needs. All are calls the owner block already makes: `/hour at` through `GardenHourConfig.command`, `garden.moments:force`, `garden.guestDirector:goldenNow()`, `garden.findsHost:wishNow(board)`. **No `Nursery.beta*` call** (those write the save). It sends the take to the owner's client on a new RemoteEvent `ClipCue` (made like `TestReply.remote()`), only in the owner block. Refuses (with the reason) when a switch the sequence needs is off.
- **Client `src/client/ClipDirector.lua`** + **`ClipFeed.lua`**:
  - Attached with ONE statement inside an existing `do` block in `init.client.lua` (no new top-level local: the 200-register limit), passing `{clientUI, roomView, eggMachine}`.
  - **Camera:** its own Scriptable camera, written every frame from `RunService:BindToRenderStep("ClipDirector", Enum.RenderPriority.Last.Value + 10, ...)` so the machine's capsule shot, PetCamera and the clamp can't fight it. It saves CameraType, CFrame, Focus, FOV and CameraSubject and restores Custom on the humanoid at the end (RoomView's rule). It refuses to start while `roomView.focusing` or the deck is up, except in `merge`.
  - **Clean feed (`ClipFeed`):** every PlayerGui ScreenGui `Enabled=false` (each one's old value saved; `ChildAdded` catches new ones), except the take's declared payoff guis (the reveal card in `hatch`/`triple`/`glimmer armed`, the deck in `merge`). It never touches `controls.Visible`: moments, the whistle and grow check that. Roblox's own: `StarterGui:SetCoreGuiEnabled(All,false)`, TextChatService `ChatWindowConfiguration`/`ChatInputBarConfiguration`/`BubbleChatConfiguration` off, `ProximityPromptService.Enabled=false`. Every BillboardGui under Workspace `Enabled=false` (saved; DescendantAdded caught). Other players' characters and pets hidden with `LocalTransparencyModifier`. The avatar is hidden the same way except in `dusk`. Restore puts back exactly what it saved and nothing else.
  - **Test replies in clean mode:** `TestReplyClient` prints to the output instead of chat while the player has the `ClipClean` attribute.
  - **Safe frame:** its own ScreenGui (DisplayOrder max), drawn from Fable's numbers (eye line band, top 12%, bottom 20%, right 15%, left 6%). Hidden when a take rolls unless `hold`.
  - **Beat log:** one `print("[ClipMarkers] " .. json)` per take (id, shape, staged flags, beat and cue times since the first frame). Claude reads it with `get_console_output`; it goes into the take's `markers.json`.
  - **Music bed:** off for the take (the music channel's volume, saved), effects on.

## Sequences in v1

| id | Content source (no save writes) | Camera subject |
|---|---|---|
| `hatch` (+`dusk`) | Display only: `eggMachine:deliver(kind, openFn)` for the crank and emerge, then `GiftStage.show` with a staged Common/Uncommon record (`RackShop.stageRecord`). No Stars, no save. Staged flag in the beat log. Refuses a Rare or above. | Machine handle, cup, egg (world anchors from the machine model) |
| `glimmer` (showcase) | `HatchAnnounceClient.celebrate(packet)` on the owner's client only (no server broadcast), the pal wearing Glimmer if owned (`/unlockall` first) | Pal |
| `glimmer armed` | Hooks the owner's next real Epic+ reveal (the client already knows the reveal's rarity), then runs the glimmer cameras | Egg, then pal |
| `helmet`, `cute [name]` | `garden.moments:force` (server), the director keeps the pal on screen within 20 studs (the moment gate) | Pal |
| `golden` | `guestDirector:goldenNow()`; the hello without a tap (N5) if it is one call | Gate anchor, then the guest |
| `wish` | `/hour at 3100` cue, then `findsHost:wishNow` sent early so the fall lands on 5.0 s | Pal, sky, landing |
| `grow` | Client only: `GrowClient.current:play(id, entry)` with each stage in turn (no `/grow`, no save) | Pal on a mark |
| `pot` | Client only: `PotClient.drawPlant(pot, look, fruit, golden)` stepped through the five looks, then restored from the snapshot | Pot rim |
| `dusk` | `/hour at 2900`, the avatar walks a fixed path (`Humanoid:MoveTo` waypoints from a named anchor list), the pal follows | Pal, behind |
| `merge` (live) | Opens the deck; clean feed keeps the deck; Spencer plays a real round; the director only frames it. Round replay (N6) is v2. | Deck |
| `triple` | Three display-only `deliver` + staged Common/Uncommon reveals. Shoot only (Fable rule 7). | Cup |

## Edge cases

| Case | Behaviour |
|---|---|
| Typed on live | Never reached: the owner block gate; `ClipHost` also checks the place id / Studio; no remote is made on live |
| A take while another runs | Refused "a take is rolling (/clip stop)" |
| `/clip stop` mid-take, or the player resets / the character dies | Everything restored; the take ends |
| A switch the sequence needs is off (moments, guests_golden, wish, sprout) | Refused with the switch's name, before anything changes |
| Moment gate fails (pal far, busy) | The director brings the pal (a Come call) and retries once, then refuses |
| Golden guest: no free lane / already here | Refused with that reason; reel moves on |
| A gui created mid-take (reveal card, toast) | Hidden unless it is the take's payoff gui |
| The capsule shot or another module writes the camera | The director's Last+10 render step wins each frame; restored after |
| Restore after the machine's own shot ended mid-take | Restore to Custom on the humanoid, not to a stale saved CFrame |
| Reel: one sequence refuses | Logged, reel moves on |
| Staged result asked for Rare+ | Refused (honesty rule 4) |
| Another player on the beta server | Never sees anything: every cue is owner-client only; nothing is broadcast (the celebrate is local, the golden line is the guest's normal line) |

## Not in v1 (and why)

- N6 deck round replay under a new camera: medium-large; `merge` v1 frames a real live round instead.
- Frame-stepped slow motion, OBS automation, `markers.json` file writing from the PC side: the edit side's job; v1 prints markers.
- Spawned extra pals, a backdrop studio, depth of field: later.
- A pet hold (N7) beyond keeping the pal on screen: only if the pal's roam owner has a one-call hold.

## Test plan

- Specs (offline runner): `ClipShots` (every sequence obeys Fable's rules: FOV range, one WHIP, handles, contiguous beats, known cues, reel is a permutation, Rare+ staged refused), `ClipShots.parse` (every command form, junk refused), `ClipCamera` (solve: subject size in frame matches the wanted fraction for both shapes; eye line in the band for 9:16; eased moves hit both ends), `ClipFeed` pure part (restore returns every saved value and touches nothing else, payoff allow-list), never-live (ClipHost refuses a live place id; `clip` in `TestReply.Words`), no save write (ClipHost source calls no `Nursery.beta*`).
- Studio: each sequence once in Play with Fable reviewing an MCP preview capture; `/clip stop` mid-take restores; a beta session with a second client sees nothing.

## Risks

- Hiding every ScreenGui may hide something a moment needs to run (it should not: the checks read `controls.Visible`, which stays true).
- Re-enabling a gui on restore that its owner disabled during the take: restore only what the director itself changed, and skip guis whose `Enabled` changed after we set it.
- The machine's `deliver` may assume a purchase flow is running; v1 checks it plays clean with a no-op `openFn`, else falls back to its `bought` path in a display-only mode.

## Revision 1 (Software Architect review, 2026-12-18)

| Original | Revised | Reviewer's reason |
|---|---|---|
| Scriptable camera, restore Custom | **Never touch `CameraType`.** Write `CFrame`, `Focus`, `FieldOfView` at `RenderPriority.Last+10` every frame. End = unbind, put back the FOV, and put back the saved CFrame once only if the type is still Custom. | The machine (`EggMachineClient.lua:1084`, `:1213`) and `DeckCameraLock.lua:45-50` save `CameraType` and write it back, so a take ending early would leave the camera stuck Scriptable |
| Disable every ScreenGui | Same, but `merge` keeps the main `gui`, `deckGui`, `bleed`, `overlayGui` on (`init.client.lua:855-863` copies the main gui's Enabled to them; `canPresent` `:4957` needs it). A module's write mid-take is recorded as that gui's new value and re-hidden; restore writes that value back, with the main gui last. Billboards in PlayerGui are covered too. The avatar's `LocalTransparencyModifier` follows the same rule (`ghost(0)` at `:6011`). | Restoring a stale value, or skipping a changed gui, leaves the HUD wrong |
| `ProximityPromptService.Enabled=false` | `MaxPromptsVisible=0`, saved and restored | `ModalCursor:setPrompts` (`ModalCursor.lua:104-116`) also saves and restores `Enabled` |
| `deliver` + `GiftStage.show` | Copy `init.client.lua:7578-7582`; `GiftStage.show` with no `act`/`landed`/`seen`/`closed` callbacks (nothing reaches the server). New `GiftStage.dismiss()` for `/clip stop`. Refuse the take while `GiftStage.isOpen()` or the machine has a reveal, crank or shot waiting. | `show` drops an open real reveal (`GiftStage.lua:229`); `deliver` opens a waiting one early (`:457`) |
| `wish`, `golden` on the beta | **Studio only** in v1. `golden` has no hello beat (`Nursery.goldenHello` saves, `:4266`); its arrival line and `goldenLast` only touch the Studio server. | `wishNow` places a real claimable find; golden's line goes to every player and blocks real golden days for an hour |
| `grow` via `GrowClient:play` | `play` with a no-op `send` and `self.done[id]` put back after | `send` saves through `Hatching.growSeen` (`GrowClient.lua:302`) |
| `/hour at` | Restore the exact old `Hour_offset` value (nil included) at the end | The attribute is the whole server's |
| ClipCue `WaitForChild` | `FindFirstChild` plus a `ChildAdded` watch; `clientUI.eggMachine` read lazily | Live must never wait on a remote that doesn't exist there |
| `glimmer armed`, `triple`, `dusk` in v1 | **v2.** Armed needs a hook on every reveal path; back-to-back deliveries collide; dusk needs anchors placed in the world | Size |

v1 sequences:
- `hatch`
- `glimmer` (showcase)
- `helmet`
- `cute`
- `grow`
- `pot`
- `merge` (live)
- `golden` (Studio only)
- `wish` (Studio only)

The reel plays them in Fable's order and skips the v2 ids.

---

# Version 2 (2026-12-19): deck replay, triple, glimmer armed, dusk

Goal: the four takes v1 left out, on the same rules (owner only, beta place or Studio, nothing saved, nothing sent that a
take does not own, everything put back). No change to the live paths except two fields on GiftStage's open entry.

| Command | Does |
|---|---|
| `/clip replay [9x16\|16x9]` | The best chain of the rounds played in this session, replayed on the deck (12 s) |
| `/clip triple` | Three display-only hatches back to back, the rarest (Uncommon) last |
| `/clip glimmer armed` | Arms: the next real Epic, Legendary or Glimmer reveal gets a clean feed; when it closes, the garden cameras roll |
| `/clip dusk [alone]` | The walk home along the arrival path; `alone` hides the avatar (Spencer's open question, both answers built) |

## Deck replay: `src/client/ClipReplay.lua` (new, on the strip list)

- **Record.** A Heartbeat poll of `ClientRoundDriver.round()` (read only). On a state first seen (not Welcome, not joined):
  `RoundSim.snapshot(state.host)` and its `lastN`. Each frame: copies of the new entries of `state.log` (n above the last
  copied; the driver trims verified ones). Marks every chain peak (tick, size) from `host.chain`. Keeps the last 3 rounds.
- **Check (honesty: a real round).** Before rolling: restore the snapshot, copy the real host's revealed queue and star
  slots into it, apply the inputs at their ticks to the real host's present tick, and compare `BoardLockstep.hash`. Not
  equal (a server correction mid-round): refused, "that round was corrected, play another". Budget: stepped over frames.
- **Window.** The biggest chain's peak lands at 4.5 s of the 12 s; clamped to the round's start and to 0.5 s before the round's
  end (so the local round end and its results never play).
- **Play.** Fast forward the fresh host to the window's start with no view, then swap `clientUI.mirror.driver` for a small
  stand-in `{round, alpha, attach}` whose round is a replay state carrying the *current* board's `resetId`. The mirror
  releases the real round and adopts the replay by its own `current ~= self.state` rule, and the HUD reads the replay host
  through `mirror:value`. A Heartbeat steps it at `Config.Pace` and calls `mirror:beforeStep / afterStep / input`. The real
  driver keeps calling its hooks; the mirror already ignores a state that is not its own.
- **The real round** is paused the normal way (`clientSim.pause(true)`, an input the server knows) and resumed with
  `clientUI.syncPause()`. Nothing else is sent. At the end (or stop / End / death / the deck closing): the real driver put
  back, the mirror adopts the real round again, its balls come back.
- **Needs** the deck up on a live lockstep round that is not over (the mirror draws only the board's present `ResetId`).
  Refusals say so: "open the deck and start a round", "no round recorded yet".

## triple

`seq.staged={rarity}` becomes a list for triple: common, common, uncommon (the `Shots.stagedOk` rule on each). Three `deliver`
cues in turn through the machine as v1's `hatch`, each reveal dismissed when the next crank is due; the same restore. The
crank and roll take about 5 s each, so the length is 24 s instead of the brief's 16 (each crank stays whole; the edit trims).
Not in the reel until Spencer's call (honesty rule 7). Flag `reel=false`.

## glimmer armed

- Server: `ClipHost.command{arm}` stores `armed=true` and sends `{kind="arm"}`; `{kind="armedGo"}` from the owner's client
  starts `glimmer` part `armed` through `start()` (switch checks, hour, serial, timeout as any take). `/clip stop` disarms.
- Client: armed, a Heartbeat watch of `GiftStage.openToken()`. A new token whose `entry.rarity` ranks Epic or above, and that
  is not a staged one: the clean feed with payoff `EggDropGiftStage`, no camera write. When it closes: `armedGo`.
- The part: CRANE 0-5, STILL 5-9, ORBIT 9-14 on the pal, no `celebrate` cue (the real party is the server's own).
- GiftStage: `entry.rarity=options.rarity; entry.recordId=record.id` on the open entry. Nothing else.

## dusk

- `avatar=true` on the sequence; ClipFeed already has `options.avatar`.
- Client cue `walk`: the avatar's CFrame saved, pivoted to the path's start, then `Humanoid:MoveTo` along points of
  `HollowWorldLayout.Routes.ArrivalToHub` from (60,50) to (14,21); stops 6.0-9.0; goes on 9.0-12.0. Controls: the walk is re-issued
  every frame it is due. At the end the avatar is put back where it stood.
- Beats: FOLLOW 0-6 behind the pal, STILL 6-9, CRANE 9-12 rise 8.

## Tests

ClipShots (rules, parse, reel without triple), ClipHost (arm, go, stop, one shot), ClipReplay (a recorded round through the real
driver harness replays to the same hash; a changed input refuses; nothing is sent while replaying; the real driver back after
every end), then each take in Studio.

## Version 2, Revision 1 (2026-12-19, after the architect's review; this wins)

| Was | Now |
|---|---|
| Replay the best chain of the last rounds | Only the round on the deck now: goals, heat, line and budget on the HUD are that round's |
| Copy the final queue into the snapshot | The snapshot at first sight plus every `reveal` message as it came, all applied before the first step |
| Copy new log entries each frame | Keep the driver's state; `state.log` is never trimmed |
| Check, then roll inside the take | Pause, wait for a clean driver (no want, replay, future) and the server's checkpoint, check, and only then start the take's clock. `seq.prepare` seconds go on the server's timeout |
| Chain peaks polled from `host.chain` | Read from the merge events of the checked run, at or before the last tick the server confirmed |
| Swap the driver under the mirror | The same, plus `lastDrops` from the host on both swaps, `tourHold` on (no drop, no item), `syncPause` held, the coach's `send` a no-op with `jackpotLearn` set for the replay (no teach, nothing saved), `ladderState`, `bigOneSerial`, the jolt's and the juice's seen ids put right on both sides |
| triple: common, common, uncommon | Three different Common colours: the Paint Egg has no Uncommon, and a Common shown as one would be false |
| triple: three timed cues | One cue that runs the three in turn: reveal settled, 1.2 s, its own iris shut, the machine free, the streak cleared (each crank whole). The machine keeps its camera between cranks |
| armed: go when the reveal closes | Go when the reveal's gui is gone and the machine has given the camera back. A Names Egg or a fallback card is ignored (still armed) |
| dusk from (60,50) | The whole ArrivalToHub; the movement lock held before the first MoveTo; the clock starts once the pal is near; refused when seated, anchored, or the pal is busy |

## Version 2, as built (2026-12-19, after the code reviews, Fable's look and the Studio takes)

- Exposure: a sequence may carry `exposure` (dusk -0.4); held each frame for the take, the base restored at its end.
- The full crank from anywhere: a staged `deliver` sets the machine's `summonedAt`, so it never falls to the 1 s pocket crank. Refused under Reduced Motion (the crank would be cut short).
- The dusk walk holds `WorldInput` ("clip"), so it can't claim a find; released last, once the avatar is home.
- Owner `/` messages draw no chat bubble (`Director.quietCommands`).
- Guide trails are hidden by `MaxDistance`, so prints switched on mid-take stay hidden and come back after it.
