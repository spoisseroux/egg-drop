# Live deck round data: what exists (2026-12-02)

Read-only investigation for Spencer's "tune on real players, not bots". **Result: no per-round data from live exists yet.**

- `RoundRecorder` runs only in Studio (`src/server/init.server.lua:59-60`) behind a ServerStorage switch (`src/server/RoundRecorder.lua:34`), keeping the last 32 rounds in memory. `ClientSimHost`'s detailed stats are Studio-only (`:743`).
- Live analytics per saved round: a bare `RoundWon` / `RoundLost` (no heat, layout, reason, score, chain or tier; `init.server.lua:2976`), the Stars income `RoundReward:<heat>` (`:2973`) and `SessionRounds` on leave (`:1501`).
- Saves (`EggDropLaunchV3`, `player_<userId>`) hold lifetime totals (`stats.rounds`, wins per heat, `tidyWins`, `tierFive`, `bestChain`, `merges`, `itemsUsed`; `LifetimeState.lua`), "ever won" flags per layout/heat, the last reward and `bestScore`. Reading them needs `universe-datastores.objects:list/read` on universe 10774758591 (not granted: Studio list returned 403; `.env` only has the localization key).
- Only indirect real numbers: Creator Hub 2026-11-25: 57% of 107 users started a second round; average session 4.0 min; 24% still playing at 5 min (`artifacts/growth-2026-11-26/CREATOR-HUB-2026-11-25.md`).

Caveats for future numbers: abandoned rounds are never counted (events fire after the Stars save); the first 3 rounds of a session before a first win are forced Easy (`HeatRequest.lua:9-11`); loss reasons are only "Overflow" or "<layout> incomplete" (`FieldRun.lua:123`); analytics do nothing in Studio (`EconomyAnalytics.lua:9`).

Events to add (server, `EconomyAnalytics.event`, ≤3 fields), merged with Fable's DECK-V2-DESIGN section E in the build:
`DeckRoundStart` (round # this session | heat | layout | guided/picked/default), `DeckRoundEnd` (score | heat | layout | win_tidy/win/overflow/incomplete), `DeckRoundStats` (peak chain | t1-t5 | goals+clears | drops bucket), `DeckRoundQuit` (drops | heat | layout | restart/closed/left), `DeckSessionEnd` (rounds | last outcome | last heat | rounds bucket). Keep `RoundWon`/`RoundLost`. Optional save counters: `roundsEasy/Medium/Hard`, `overflowLosses`.

Existing data without code: Creator Hub (Spencer's login): custom events `RoundWon`, `RoundLost`, `SessionRounds`; Economy by `RoundReward:*`; Funnels step 9; Engagement session length.
