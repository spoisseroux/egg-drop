# Pocket Deck lag: plan (beta 54, note 1)

Spencer (phone): "takes a second for things to combine, things settle then suddenly teleport", worst in the first onboarding round. This is a plan only: nothing is built yet and nothing has been measured on a phone.

## 1. Root cause

**Welcome is the only round still simulated on the server.**

- `reset()` builds `WelcomeSeed.create(Simulation, …)` (init.server.lua:956-960), and `ClientSimHost.begin` returns nil without a descriptor (ClientSimHost.lua:116-126).
- The server steps the round (init.server.lua:3133), counts combos (3160) and fires `BoardMerge` (3171).
- The client draws it from the 30 Hz snapshot stream (3234, BoardNet.lua:20).
- Field rounds run on the client sim (`DeckClientSim=true`, FeatureFlags.lua:114).

**Merges show late.**

- The ghost ball stops dead on a ball of the same tier (GhostFlight.lua:100).
- Merge prediction is off (GhostDrops.lua:44-48; it was confirmed 1 time in 4).
- So nothing combines until the server's merge event reaches the snapshot render clock (init.client.lua:4785). That costs a round trip plus the buffer: 0.05-0.25 s jitter delay plus up to 0.1 s margin (BoardSnapshots.lua:17, 175). On a 150-300 ms phone link that is about 0.3-0.7 s.
- Welcome is built on same-tier merges, so it feels this most.

**Settle then teleport.**

- The ghost flies 1-3 studs off the server ball, because it pushes nothing (GhostDrops.lua:44).
- Once both have settled it slides up to 0.25 studs a frame to the server ball (GhostDrops.lua:22, 425-445). The balls it landed on jump when the snapshots arrive.
- Secondary causes:
  - a clock resync past 0.25 s jumps every ball (BoardSnapshots.lua:19);
  - 1 s of stream silence falls back to 8 Hz Parts (BoardNetClient.lua:20, BoardNet.lua:22);
  - in Welcome only, `WelcomeSeed.refresh` swaps the whole board when it is full or the spawn is blocked (init.server.lua:3112, WelcomeSeed.lua:30-45).

**Field rounds** draw their own host, so none of the above applies to them, except:

- the no-hello fallback (5 s in Board mode);
- the desync fallback (3 resyncs);
- rollback corrections, eased at 0.5 studs a frame and popped past 4 studs (ClientBoardMirror.lua:260-293, 489-493). These look identical to the Welcome symptom.

A desync on phones (ARM64 FMA, BoardSim.lua:15-16) can't be ruled out, because the counters exist in Studio only (ClientSimHost.lua:673-675).

## 2. Options

1. **(a) Welcome on the client sim (recommended).** Merges become local, with no ghost hand-off and no snapshot clock. It reuses the proven lockstep, rollback and fallback code, and the server counts combos on its own verified host.
2. **(c) Client-authoritative Welcome.** The client claims combos and the server grants at 3. Little is at stake, since Skip (120 s) and the failsafe (240 s) grant the Bear anyway. But it needs a new runner beside the driver, which is more code than (a).
3. **(b) Smooth the server path.** It can't remove the round trip before a merge. Prediction flickers when it undoes, and slower slides are still slides.

**Switch.** A FeatureFlags ceiling `WelcomeClientSim`, AND a ConfigService key `welcome_client_sim` that reads **off** when missing (not an Onboard switch: those default to on). It has a Studio override and is on for testers (`SimCheck.isOwner`) first. It is read once in `reset()`, and only when `Host.enabled(player)` and `Onboard.on("opener")` are true. Off = exactly today's path.

## 3. Changes

| Component | Change |
|---|---|
| BoardSim | Starter `seed.y or RADIUS[tier]` (BoardSim.lua:106). Field starters have no y, so fields are unchanged. |
| BoardRoundSim | `welcomeSpec`: opener starter, `Config.Queue` with slot 1 = 1, contact gate on, `mode="welcome"`. `validSpec` accepts it with no goals. In welcome mode: no budget check, no overflow or MaxEggs end, no `fieldStep`, and `finish` does nothing. The first merge clears the opening (`afterMerge`). `welcomeCombos` +1 per chain-1 merge, capped at 3. The refresh rule runs in ticks and keeps tick, drops and serial. All of this is hashed. |
| ClientSimHost | `beginWelcome(board, preset, serial, fallback)`. A Welcome round never idles out. |
| init.server.lua | The Welcome branch uses `beginWelcome`; its fallback is `WelcomeSeed.create(…, 0, true)`. For a lockstep Welcome the Welcome block (real dt, replay, failsafe, demo) moves to the per-Heartbeat loop (skipped at 3096). `lockstepHooks`: drop → `welcome:input()`/`acceptedDrop()`; merge → `WelcomeCombos` from `host.welcomeCombos`, grant at 3, no `recordTrials` (the 3156 rule). Demo: publish `WelcomeDemoDue`, and the first drop applied while it is due is the demo. |
| Client | The mirror serves `WelcomeCombos` and `FieldPhase="Welcome"`; lines 2746, 2815 and 3841 read them via `clientUI.attr`. The mirror's merge hook (4640) calls `welcomeSpark`. When `WelcomeDemoDue` arrives and there are no local drops: `Driver.drop(DemoAim)`. |
| Telemetry | Record the takeover reason, resyncs and fallback in the first-session funnel, for fields too. |

| Edge case | Behaviour |
|---|---|
| Slow load | It waits in Room. After 5 s in Board mode with no hello: today's Welcome board, at tick 0. |
| Client never answers / stalls | The host stops, but the Welcome clocks run on server time: Skip at 120 s, Bear at 240 s. |
| Desync | Rollback. After 3 resyncs the server runs the round (serverRun), the Welcome rules hold, and the demo goes through `serverInput`. |
| Alt-tab / backgrounded | The same as a stall. `welcomeActive` false holds the demo and the replay. |
| Reconnect | A new board and a new Welcome round (it lives in memory only), as today. |
| 240 s failsafe | Doesn't depend on the host. |
| Deck tour after | The field reset sends `stop` "Reset". The tour round is a normal lockstep round. |

**Tests.**

- Offline (`run_dash_server_specs.py`):
  - Add the welcome spec to BoardRoundDeterminism and BoardRoundParity.
  - Add Welcome cases to ClientSimLockstep, ClientSimRollback and DeckNetFeel at 80, 150 and 300 ms, with jitter and 2% loss. Check: combos are equal on both sides, the grant lands at 3, the no-hello fallback board, a forced desync still grants, the refresh matches.
  - Port WelcomeSeed.spec to BoardSim: a merge for all 401 aims on Springy and Gentle, and the opener at rest.
- Studio, with the Network Simulator and `/netsim` at 150 and 300 ms, on a fresh save:
  - `mergeDelayMs` and tap→ball;
  - `ClientSimStats` (no takeover, 0 resyncs);
  - the egg charges on the merge frame;
  - switch off = today.
- Then Spencer's phone.

**Risks.**

- The opener's "every aim chains" layout was searched on BoardSimulation. BoardSim uses a 400-step aim grid and settles balls differently, so a new search, and Astra's eye, may be needed.
- A phone desync would show the same symptom; the new telemetry tells us.
- The Bear grant still waits one round trip after the 3rd combo.
- The refresh port touches hashed state, so the parity specs gate it.
