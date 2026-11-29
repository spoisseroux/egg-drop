# Pocket Deck lag: plan (beta 54, note 1)

Spencer (phone): "it takes a second for things to combine, things settle then suddenly teleport somewhere else", worst in the first onboarding round. Planning only. Nothing has been built or measured on a phone yet.

## 1. Root cause

**The Welcome round is the only round still on the server-simulated path.** `reset()` closes any lockstep session and builds `WelcomeSeed.create(Simulation, …)` (init.server.lua:956-960). `ClientSimHost.begin` returns nil without a descriptor (ClientSimHost.lua:116-126). The server steps it in the fixed-step loop (init.server.lua:3133), counts combos there (3160) and fires `BoardMerge` (3171). The client draws it from the 30 Hz snapshot stream (init.server.lua:3234, BoardNet.lua:20). Field rounds use the client sim (`DeckClientSim=true`, FeatureFlags.lua:114).

- **Merges show late.** The ghost ball stops dead when it touches a ball of the same tier (GhostFlight.lua:100). Merge prediction is off (GhostDrops.lua:44-48, measured 1 confirmed in 4). So nothing combines until the server's merge event reaches the snapshot render clock (init.client.lua:4785). That costs a full round trip plus the buffer delay: 0.05-0.25 s jitter delay plus up to 0.1 s starvation margin (BoardSnapshots.lua:17, 175). On a 150-300 ms phone link that adds up to roughly 0.3-0.7 s. Welcome is all same-tier merges, so it feels this the most.
- **"Settle then teleport."**
  - The ghost flies 1-3 studs off the server ball, because it pushes nothing it lands on (GhostDrops.lua:44). Once both have settled, it slides to the server position at up to 0.25 studs a frame (GhostDrops.lua:19, 22, 425-445), and the balls it landed on jump when the snapshots catch up.
  - Secondary causes: a hard clock resync past 0.25 s (BoardSnapshots.lua:19) jumps every ball; a 1 s stream silence drops to 8 Hz Part replication (BoardNetClient.lua:20, BoardNet.lua:22).
  - Welcome only: `WelcomeSeed.refresh` swaps the whole board for the opener when it is full or the spawn is blocked (init.server.lua:3112, WelcomeSeed.lua:30-45).
- **Field rounds** draw their own host, so none of the above applies, except:
  - the no-hello fallback (5 s in Board mode),
  - the desync fallback after 3 resyncs,
  - rollback corrections (eased at 0.5 studs a frame, popped past 4 studs: ClientBoardMirror.lua:260-293, 489-493). These look the same as the Welcome symptom.

  Phone desync is possible (the ARM64 FMA caveat, BoardSim.lua:15-16), and the counters are Studio-only (ClientSimHost.lua:673-675). So we can't rule it out yet.

## 2. Options

1. **(a) Run Welcome on the client sim (recommended).** Merges become local, there is no ghost hand-off and no snapshot clock. It reuses the proven lockstep, rollback and fallback code, and the server learns combos from its own verified host. Cost: a Welcome mode in the shared round host.
2. **(c) Client-authoritative Welcome.** The client claims combos and the server grants at 3. The trust risk is low, because Skip (120 s) and the failsafe (240 s) grant the Bear anyway. But it needs a new runner beside the driver, which is more new code than (a).
3. **(b) Smooth the server path.** This can't remove the round trip before a merge. Prediction flickers when it undoes, and slower slides are still slides. Partial at best.

**Pick (a).** It goes behind a new runtime switch: FeatureFlags ceiling `WelcomeClientSim` AND ConfigService key `welcome_client_sim` (missing = **off**; Onboard switches default on, so not that), Studio attribute override, testers (`SimCheck.isOwner`) first. It is read once in `reset()`. Off = today, byte for byte. It also requires `Host.enabled(player)` and `Onboard.on("opener")` at reset time; otherwise today's path.

## 3. Changes

| Component | Change |
|---|---|
| BoardSim | Starter `seed.y or RADIUS[tier]` (BoardSim.lua:106). Field starters carry no y, so fields don't change. |
| BoardRoundSim | `welcomeSpec(preset, serial)`: opener starter, `Config.Queue` with slot 1 = 1, contact gate on, `mode="welcome"`. `validSpec` takes it with no goals and checks y. In welcome mode: no budget or phase check in `drop`, no overflow or MaxEggs end, no `fieldStep`, `finish` does nothing; first merge clears the opening (= `WelcomeSeed.afterMerge`); `welcomeCombos` +1 per chain-1 merge (cap 3); refresh rule in ticks (gate 216) rebuilds the opener keeping tick, drops and serial. Hash and encode include the new fields. |
| ClientSimHost | `beginWelcome(board, preset, serial, fallback)`. Welcome never idles out (the failsafe owns that). `serverInput` still serves serverRun. |
| init.server.lua | Welcome branch uses it. Fallback = `WelcomeSeed.create(Simulation, preset, serial, 0, true)`. For a lockstep Welcome, the Welcome block (step with real dt, replay, failsafe, demo) moves to the per-Heartbeat loop; the fixed-step loop skips it (3096). `lockstepHooks`: drop → `welcome:input()` + `acceptedDrop()`; merge → combos from `host.welcomeCombos` → `WelcomeCombos`, grant at 3, no `recordTrials` on Welcome (keeps the 3156 rule). Demo: publish `WelcomeDemoDue` (epoch); the first applied drop while it is open counts as the demo. |
| Client | Mirror serves `WelcomeCombos` and `FieldPhase="Welcome"`. init.client.lua 2746, 2815 and 3841 read via `clientUI.attr`. The mirror merge hook (4640) calls `welcomeSpark`. On `WelcomeDemoDue` with zero local drops: `Driver.drop(DemoAim)`. |
| Telemetry | First-session funnel gets the takeover reason, resyncs and fallback, for Welcome and fields. |

### Edge cases

| Case | Behaviour |
|---|---|
| Slow client load | Waits in Room (beta 47 rule). In Board mode, no hello in 5 s → today's Welcome board at tick 0 (nothing was lost). |
| Client never answers / stalls | The host doesn't advance. The Welcome clocks run on server time. Skip at 120 s, Bear at 240 s. |
| Desync | Rollback; after 3 resyncs serverRun keeps the Welcome rules, and the demo goes through `serverInput`. |
| Alt-tab / backgrounded | Same as a stall. `welcomeActive` false holds demo and replay. The failsafe counts while live. |
| Reconnect | New board and a new Welcome (memory-only, as today). |
| 240 s failsafe | Doesn't depend on the host. A grant while the session runs is fine. |
| Deck tour after | The field reset sends a `stop` "Reset". The tour's round is a normal lockstep field. |
| Demo never sent | Nothing happens (the failsafe covers it). |

### Test plan

- **Offline** (`run_dash_server_specs.py`):
  - Extend BoardRoundDeterminism and BoardRoundParity with the welcome spec.
  - Add Welcome cases to ClientSimLockstep, ClientSimRollback and DeckNetFeel at 80/150/300 ms, with jitter and 2% loss: server combos = client combos, grant at 3, the NoHello fallback board, a forced desync still grants, and the refresh is identical on both sides.
  - Port WelcomeSeed.spec to BoardSim: a merge on all 401 aims on Springy and Gentle, and the opener still for 120 ticks.
- **Studio**, Network Simulator plus `/netsim` at 150 and 300 ms, on a fresh save:
  - mirror `mergeDelayMs` and tap→ball;
  - `ClientSimStats` (no takeover, 0 resyncs);
  - the egg charges on the merge frame;
  - switch off = today.
- **Then** Spencer's phone on the beta.

### Risks

- The opener's "3-chain on every aim" was searched on BoardSimulation. BoardSim aims on a 400-step grid, and its rest positions differ. If it fails, the opener has to be searched again on BoardSim, and the layout becomes Astra's call.
- An ARM64 desync would show the same symptom through rollbacks. The new telemetry decides that.
- The grant still comes one round trip after the local 3rd combo, so the egg's crack waits for `Applied`, as today.
- Porting the refresh rule touches hashed state. The parity specs gate it.
