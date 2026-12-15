# Slice V1: garden guests (2026-12-15)

Spencer, 2026-12-09 (FEEDBACK 2026-12-09 row 2): "have a set of rotating semi random but pregened pets that roam around / play/ nap/ etc when the server is less busy. if the server takes twelve people, if no one else is in the server there should be 11". Unlabelled ("they dont need to be labelled, just show them"). 2026-12-15 beta (89) rows 6-7: "i dont see other pets in lobby?", "do pets interact with each other randomly?"; then "yes just do everything". Design: LIVING-GARDEN-DESIGN section 1 (Fable); the cast and rules: `FABLE-CALLS.md` Job 2 (24 regulars, Bears and Bunnies, habits, tap card, rotation, night, ten never-rules). Code map: below.

## Goal

A player alone sees 11 cute pets living in the garden: wandering, sitting, napping at the rest nooks, strolling to the park, saying hello to each other. Everyone in a server sees the same guests in the same places. Tapping one opens its card ("Peach Sun Hat · Outfit Egg"). No labels, no rewards, no buy buttons. Phones step down to 6 or 3.

## Shape (one switch: Alive `guests`, default on, `/alive guests on|off|clear`)

**Server: `GuestDirector` (new, src/server).** Holds the stage: slots `{id, at, leaveAt?}`. Stage size `12 - #players` (min 0). Every 240 s (480 s at night) the longest-present guest gets `leaveAt` and a newcomer `at = now + trot` (seeded pick, never one of the last three out, role mix per FABLE-CALLS). A player joins: the oldest slot leaves (v1: oldest, not nearest the gate). A player leaves: a newcomer within 20 s. Publishes ONE attribute `Guests` (JSON `{seed, slots}`, a few hundred bytes) on the existing `ReplicatedStorage.GardenState` folder, only when the stage changes. No server pets, no physics, no per-frame traffic.

**Shared: `GuestCast` (data, Fable's table), `GuestSpots` (baked data), `GuestSchedule` (pure).**
- `GuestSpots`: ~40 approved standing spots and the allowed straight edges between them, baked once in Studio by a script that runs the server's own `validWander` and the segment walkability checks (GardenWalkability/GardenKeepOut), kept out of the egg machine plaza (`EggCorner.Plaza` 18 studs), the Sleepy Nest, deck seats and the Dash course; tagged by kind (lawn, rest nook, park, arrival). The arrival point is where `Routes.ArrivalToHub` starts (confirm in Studio).
- `GuestSchedule.actor(guest, slot, seed, now, hour)`: a pure function returning an actor table that `GardenActivity.sample` / `PetFollow.activity` accept (legs: walk to a spot over an edge path, then rest/settle/nook pose for a habit-weighted hold). Randomness from `Random.new(hash(seed, id, cycle))`, so every client gets the same legs. Arrival: trot in from the arrival point; `leaveAt`: finish the leg, trot out. Night: Fable's sleeper/dozy/awake split by cast order. At most 4 walking at once (the schedule staggers legs by cast index).
- Habits v1: the 20 "today/today*" ones; "later" ones play Fable's fallback.

**Client: `GuestClient` (new module; init.client only wires it, register limit).**
- Builds visuals with `PetFactory.create` and the appearance table built from the cast row (as `GardenClient:appearance` builds one), reusing the pet asset cache; two builds a second at most, nearest first.
- Each frame drives them through `PetFollow.activity` with the schedule's actor (no owner fields: care, hop and lead branches stay off). Server time: `workspace:GetServerTimeNow()`.
- Budget: `AliveBudget.level()` 0/1/2 -> first 11/6/3 of the server's list. Full animation within 40 studs, 10 Hz and no face past that, a still sit past 90; no collision, no shadows past 40, no particles.
- Local never-rules (client-side displacement only, so the shared picture stays the same within a few studs): a guest eases to keep 6 studs from any player's pet, and 15 studs from a new player's Bear until its first petting (the board's petting bit) and off the Bear-machine line while the first gift is owed.
- Counts toward `RoomCompanions`' render cap? No: guests have their own cap (11) so a full server never shows more than 12 pets total (stage = 12 - players).
- Tap: `PetInspect` gains a guest shape (no board: name from NameCatalog pieces, species, the 3D pet, `{item} · {egg}` rows, Say hello -> the local `PetHelloPose` wave only, `inspect.busy` for a sleeper). No reward, nothing saved, nothing sent to the server.
- Sound: one voice cue inside 30 studs, two guest voices at most.

## Edge cases

| Case | Expected |
|---|---|
| 12 players | No guests. |
| Player joins / leaves | Oldest guest trots out / a newcomer trots in within 20 s; never pops in view. |
| Late joiner | Sees every guest where the others see it (schedule is a function of seed and server time). |
| Slow phone | First 6 or 3 of the same list. |
| Switch off mid-session | Guests fade out locally; the server stops publishing (attribute cleared). |
| Studio (AliveBudget off) | 11. |
| Night | Fable's split, rotation 8 min. |
| Player's pet nearby | Guest keeps 6 studs (local ease). |
| New save before the first petting | Guests keep 15 studs from that player's Bear, out of the plaza. |
| Dash race | Guests never on the course (spots exclude it). |
| Asset not loaded | The simple built-in look first, as for other pets. |

## Not this slice

Ball chasing, butterflies, the sleeping pile, a shared hello wave, friends'/Top today pals as sources (slice 13), the golden guest, guests in the park's booked slots (v1: stroll to the equipment and sit beside it).

## Test plan

- Specs (offline): GuestSchedule determinism (same seed/time -> same actor on two calls; legs only over baked edges; at most 4 walking), GuestDirector stage rules (size 12 - players, rotation timing, never the last three, join/leave), cast data validity (every id exists in WearableCatalog / PaintRack / NameCatalog; no item from the rare/gated lists), the inspect guest shape copy.
- Studio: Play alone: 11 guests, no errors, frame time; 2-player local test: both clients see the same guest at the same spot; `/alive guests off` clears them; a fresh save: none within 15 studs of the Bear during the first petting; tap a guest: the card.

## Risks

Phone frame rate (budget step-down covers it); baked spots going stale when the world changes (the bake script is kept in scripts/ and rerun); the schedule's legs crossing something a straight edge check missed.

## Revised after the architect review (GO WITH CHANGES; this table wins)

| # | Change |
|---|---|
| 1 | Fixed cycle grid: leg k's destination from (seed, id, k) only, starting at leg k-1's destination; routes from a baked all-pairs next-hop table; the longest route fits a cycle's walk window; cache each guest's actor per cycle (no replay of past legs). |
| 2 | `at`/`leaveAt` stamped ~2 s ahead; a departure starts at the next cycle boundary. Night from `GardenHour` (server time + `Hour_offset`), never Lighting. The actor carries `previous` and a string `actionId`/`generation`; never `lead*` actions. |
| 3 | Bake spots that pass `validWander` in every state (petsUp, tier, hush, den, Alive switches). `GuestDirector` re-checks spots and edges with the server's own `validWander` at boot and on every wander-scene reset and publishes a disabled-spot mask in `Guests`. A spec fails when the bake's world hash is stale. Clients never raycast. The bake script lives in `scripts/` (run in Studio Play, server side). |
| 4 | The local ease is clamped to each spot's baked clear radius and never mid-edge. The 15-stud new-Bear rule becomes static exclusions (plaza, nest, the Bear-to-machine line) plus a server `quiet` window while any new save's first petting is pending. |
| 5 | Ball guests sit by the ball in v1 (bunts are server-only); no server change to BumbleBallPets. |
| 6 | Guests stay out of `companions.active`; a merged `{visual=...}` list with no board goes to `visitorBeats`, `coos:step` and `mineMarker.others` (one idle-beat budget, Coos' single voice covers "two voices"). |
| 7 | PetInspect: a separate `openGuest` keyed `"guest:"..id`, early branches in `identity`, `step`, `refresh`, `hello`; guest hits checked after player pets and my own pet miss; no remote. |
| 8 | `Alive.Defaults.guests=false`; on for the beta via the beta switch (ConfigService `alive_guests` on the beta or `/alive guests on`). Touch devices start at 6 until AliveBudget has measured. |
| 9 | `RoomView` owns `GuestClient` (no new init.client locals); the server wiring in a `do` block with no new top-level locals. |
