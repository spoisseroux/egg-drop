# Deck "waiting to catch up with the network" (beta 47, note 17)

Spencer: "Right after a tap, like it's waiting for the network to actually drop a ball."

## Measured first (offline, `scripts/DeckNetFeel.spec.lua`)

The real client path (ClientRoundDriver + ClientBoardMirror) against the real server lockstep (ClientSimHost) over
DeckNetSim links (half the round trip each way, jitter, loss with head-of-line resends), 60 Hz. The player taps on a
seeded gap; a tap the drawn board cannot take (FieldReady false: the 0.6 s contact gate) is the deck's canPlay
refusing it ("wasted", not a network wait). 6 rounds per row, 24 drops each.

### Steady play (the reveal window): before = after

| Pace | Link | Taps | Held | Held ms max / mean | Let go | Wasted (gate) |
|---|---|---|---|---|---|---|
| fast 250-450 ms | 80 ms +/-20 | 144 | 0 (0.0%) | 0 / 0 | 0 | 138 |
| fast | 150 ms +/-40 | 144 | 0 (0.0%) | 0 / 0 | 0 | 138 |
| fast | 300 ms +/-80 | 144 | 0 (0.0%) | 0 / 0 | 0 | 138 |
| fast | 300 ms +/-80, 2% loss | 144 | 0 (0.0%) | 0 / 0 | 0 | 138 |
| normal 700-1200 ms | 80 ms +/-20 | 144 | 0 (0.0%) | 0 / 0 | 0 | 3 |
| normal | 150 ms +/-40 | 144 | 0 (0.0%) | 0 / 0 | 0 | 3 |
| normal | 300 ms +/-80 | 144 | 0 (0.0%) | 0 / 0 | 0 | 3 |
| normal | 300 ms +/-80, 2% loss | 144 | 0 (0.0%) | 0 / 0 | 0 | 3 |

No reason (Unrevealed / Backlog / Hello) ever fires in steady play. The window is `server drops + min(queued, 2) + 5`
and the contact gate caps drops at about one per 0.46 s, so even 1 s round trips keep fewer than 3 drops in flight
(the existing 1000 ms +/-250, 5% loss case: 0 held, 4 preview flips). **L.Reveal is not the bottleneck; it is left at 5.**

### The session's first round (Hello): the real wait

The server deals the first round when the save loads, with the board in the garden (Room), while a phone is often
still loading the place. The start waits in the remote's queue until the client's driver runs. The no-hello fallback
counted wall time from the start (`L.HelloSeconds` 5 s), so a client that loaded later than 5 s lost lockstep for
that whole round: every drop went to the server and back (ghost ball, server ball one round trip later, merges on the
snapshot clock). It's "sometimes" because it hits only the first round of a session, and only on slow loads.

| Load / deck opened | Link | Before: fell back | After: fell back | After: held |
|---|---|---|---|---|
| 2 s / 4 s | 150, 300 ms | 0/3, 0/3 | 0/3, 0/3 | 0 of 72 taps each |
| 8 s / 10 s | 150, 300 ms | **3/3, 3/3** | 0/3, 0/3 | 0 of 72 |
| 20 s / 25 s | 150, 300 ms | **3/3, 3/3** | 0/3, 0/3 | 0 of 72 |
| 8 s / 8.3 s | 150, 300 ms | **3/3, 3/3** | 0/3, 0/3 | 0 of 72 |

## The change (server only, protocol unchanged)

`ClientSimHost.advance`: before the hello, a board not in Board mode is "waiting". While it waits, neither the
no-hello clock (`state.helloWait`, now Board-mode seconds) nor the wall estimate (`wall`, `allow`) runs, and it
does not count as stalled. In Board mode nothing changes, and the fallback still fires after 5 s (spec: 5.02 s).
No packet, constant or client rule changed, so older clients behave exactly as before.

Checked:
- Anti-cheat: the reveal window is untouched. A modified client that queues 16 drops at future ticks still sees at
  most `drops + 2 + 5` slots (new spec). The server never refused drops by slot; it applies its own tiers, and a
  client host that guessed differs in the hash and is rolled back.
- Clock guards: a round waiting in the garden banks no wall time (`wall = allow = 0` after 30 s with no hello), so
  a late hello cannot buy run-ahead.
- Early taps: the server's fallback can only come later than before, so the client's `EarlyTapSeconds` rule stays on
  the safe side.
- Rollback, resends, the round end and joins: unchanged (all DeckNetFeel cases, including forced desync, pass).
- UI: still shows Next plus the two previews it already showed. No extra queue information is drawn.

## Specs

`DeckNetFeel` (offline, in `run_dash_server_specs.py`): the steady-play table asserts at most 2% held at 150 ms and at
most 5% at 300 ms, no tap let go, no lost tap, equal end hashes. The first-round table asserts 0 fallbacks. Two more
cases: the reveal window under a future-tick drop flood, and Room waits for the hello while Board still falls back
after HelloSeconds (with a late hello from the garden kept). The driver now counts `heldWhy` and `heldMsSum`.

## Not verified / to watch

- Studio/beta: the beta's driver stats on a phone's first round (`takeover`, `held`, `heldWhy`) were not read. The
  fix is offline-proven only.
- The gate: fast tappers lose about one tap per drop to the 0.6 s contact gate (138 of 282 taps). That is a game
  rule, not the network, but "tap, nothing, tap, ball" can feel like waiting. A short tap buffer (play a gate-refused
  tap when the gate opens, within ~0.25 s) would be a feel change, and it is Spencer's and Astra's call.
