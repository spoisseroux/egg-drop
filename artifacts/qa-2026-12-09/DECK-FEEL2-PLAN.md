# Deck feel 2: plan (merge feel, Spencer note 9)

Spencer 2026-12-10: "Yes, start it". Design: Fable, `LIVING-GARDEN-DESIGN.md` section 8. Beta first, behind a new switch, deck files only.

## Goal

With `/alive deckfeel2 on`, every merge on the Pocket Deck lands harder: a hit stop that grows by tier, balls that lean in before they merge, a dry crunch under every merge, a clearer buzz map, a chain that "banks" into the score, and neighbours that get pushed. With the switch off, the deck plays exactly as today (pinned by specs).

## The switch

- `src/shared/Alive.lua:44-50`: `deckfeel2` in Features, `deckfeel2="AliveDeckFeel2"` in FlagNames, Default false. `src/shared/FeatureFlags.lua:169`: `AliveDeckFeel2=true`.
- **Fix** `src/server/AliveConfig.lua:33`: the chat parser reads the feature name with `(%a+)`, so names with digits (`pet2`, `music2`, and now `deckfeel2`) can't be switched from chat. Change to `(%w+)`.
- New pure client module `src/client/DeckFeel2.lua` (numbers, tables, pickers; no instances). On only when `deckfeel2` **and** `deckjuice` are on (like `deckglass` needs `deckfeel`). Stored as `clientUI.DeckFeel2` near `init.client.lua:638`; init.client edits are lines inside existing functions only (200-register limit).
- Rules for every change: the client sim never pauses (hooks run once, synchronously, in `playMerge`; nothing yields; nothing per frame grows). Reduced Motion keeps sound, buzz and colour (and faces) only: no hold, push, lean, recoil.

## This slice

| # | Today | Change | Files |
|---|---|---|---|
| 3 Hit stop ladder | `Juice.Hold=.04` from tier IV (`AeroJuice.lua:34,89`); impact frame uses the tier light colour (`JellyLCD.lua:47,648`) | Hold by tier: II 0, III .025, IV .045, V .07 s through `Juice:mergeHold` (`AeroJuice.lua:223`); a white flash flag on the merge command for the impact frame. Picture only: the sim is untouched. | AeroJuice, JellyLCD, DeckFeel2 |
| 4 Anticipation | "near" = same tier within 1 radius gap (`BallFaces.lua:186`); smile .32 s (`:21`) | Reach 1.2 radii; smile .4 s; lean = 1 LCD px draw offset toward the match (`init.client.lua:5530` draw); neighbours glance at the new ball .4 s (`Faces:nudge`, `BallFaces.lua:242`, direction reversed) | BallFaces, init draw, DeckFeel2 |
| 5a Chain banks | Chain window 1.25 s (`BoardRoundSim.lua:54`); counter pops gold (`DeckScreen.lua:1466`); pips pop (`DeckFeelScreen.lua:327`) | Pips burn down over the chain window like a fuse. At chain end, the chain's points tick into the HUD score with `count_blip`, then a chime (reuse `tip_chime_*`/`goal_tick`). HUD only: results and goals read the true score. | DeckFeelScreen, DeckScreen, DeckFeel2 |
| 6 Dry crunch | Three layers (`AeroJuice.lua:155,415`); glass-tick and thump slots are 0 in `BoardAudio.lua:225-231` | A crunch under every merge at -8 dB (x0.398), six variants, never the same twice in a row; tier V adds glass thunk + low bloom; max 4 layers on IV/V, 3 otherwise. Stand-ins until Fable's sounds: existing `asmr_crack1_*`/`asmr_flake_*` or `crank_click_*`. | AeroJuice, BoardAudio, DeckFeel2 |
| 7 Haptic map | Patterns in `Haptics.lua:38-63`; cap 6 starts/s, 70 ms gap, 250 ms motor-on/s (`:20,105-126`) | A second pattern set chosen in `Haptics.merge` (`:271`) when the switch is on: drop 10 ms light, land 15 ms, merge II-V 20->90 ms at .25->1.0, clear 250 ms swell; from chain 3 the merge pattern carries a second tick 60 ms later **inside one pattern** (a second start would hit the 70 ms gap rule); danger line a low-priority pulse at most once a second (`BoardDanger.lua:184` beat). All inside the existing cap; over-cap plays are dropped, never queued. | Haptics, BoardDanger, DeckFeel2 |
| 8a The world answers | Neighbour nudge face-only 1 px (`AeroJuice.lua:37,321`); "+N" pops rise 18 px (`FieldEffects.lua:258`); screen kick 4-16 px (`DeckMergeJolt.lua:9`) | Neighbour body push by tier (1,2,3,5 LCD sub-steps, spring back) as a draw offset; "+N" pops fly to the score card; tier V: handheld recoil 6 px (`DeckFeelScreen` kick) and an LED colour flash | AeroJuice, FieldEffects, DeckFeelScreen, init draw |

## Not this slice

- **1 Prove the buzz:** Spencer's phone test (his Q8). `Haptics.lua:9` says unproven on phones; `KeyUnits` is unverified.
- **2 Well zoom (1.06 + panel dim):** high risk. Size-change handlers would fire every frame (`fx:clear()` at init:4932 wipes merge effects; `updateHud`, `drawAim`), and aim is read from the zoomed viewport. Needs a Studio test of handler fires and aim drift first. The 70% panel dim alone could ship later.
- **5b riser:** needs a new sound, and "cut 80 ms before the last hit" can't be known live.
- **8b clear slow-mo + shoulder confetti; clear hold 110 ms:** follow-up (clears draw no merge blob).
- **8c pet peeker:** moment 10 under `pet_moments`; needs gasp/clap poses.

## Edge cases

| Case | Expected |
|---|---|
| Switch off | Hold, faces, sounds, haptics, pops identical to today (spec parity) |
| `deckjuice` off, `deckfeel2` on | deckfeel2 is off |
| Reduced Motion | No hold, lean, push, recoil; crunch, buzz, bank ticks, colour, faces stay |
| Many merges in one frame | Each plays its hold/crunch; layers capped; haptics over cap dropped |
| Round ends mid-bank | HUD snaps to the true score; no tick sounds after the round ends |
| Danger line held | Pulse at most once a second, low priority, stops when danger clears |
| Phone budget | AliveBudget ignores deck rounds; nothing here scales per frame |

## Tests

- New `scripts/DeckFeel2.spec.lua` (client list in `scripts/run_dash_server_specs.py:155-227`, module list `:445`): switch parity (off = old hold/patterns), hold ladder, reach 1.2 and smile .4, push table, crunch never repeats (1000 draws) at -8 dB, layer caps, every new haptic pattern passes `Gate:try` and the heartbeat is one start, bank timing and the round-end snap, Reduced Motion allowances.
- Update `Alive.spec.lua`, `AliveConfig.spec.lua` (`/alive deckfeel2 on` parses), `HatchAsmr.spec.lua` (old patterns pinned).
- Full offline suite green.
- Studio (phone 750x381): play rounds with the switch on and off; watch frame time in long chains; console clean; capture merges at tiers III-V and a chain bank for Fable.

## Risks

- Hold at 30 Hz LCD redraw: 25 ms is 0 or 1 frame; acceptable (III is the lightest).
- HUD score trailing the real score by up to ~1.3 s during a bank: results and goals must read the true score.
- Sound voices: one voice per cue, so six crunch variants are six voices.
- Haptics remain unproven on phones until Spencer's test.

## Deck feel 2 calls (Fable, 2026-12-10)

I cannot hear the cues, so the sound picks are by role and name; the checks below settle them.

1. **Push: LCD px, halved.** My "1, 2, 3, 5" was written for screen px. In LCD px: II 0.5, III 1, IV 1.5, V 2. If the draw cannot do half steps: II 0 (face nudge only), III 1, IV 1, V 2. Never more than a quarter of the pushed ball's radius. Reach 2.5 radii of the new ball, full at contact, zero at the edge. Out in 40 ms, spring back over 180 ms with one small overshoot.
2. **Lean: yes, 1 LCD px.** Toward the nearest match only. Ease in 120 ms, out 120 ms when the match leaves reach. Eyes widen with it.
3. **Clear hold: drop it.** It ships with 8b, where the slow motion gives it something to hold.
4. **Riser cut: yes, at the window close.** When 5b comes: fade the riser over 60 ms as the window closes, 80 ms of silence, then the bank. The silence moves from before the last hit to before the bank; that reads the same.
5. **Crunch stand-ins: `asmr_flake_a` to `_e` plus `asmr_crack1_a`,** speed 1.25, at the -8 dB level. Not `crank_click_*`: that click belongs to the egg machine. Check `TimeLength` first; any take over 0.15 s is swapped for an `asmr_crack1_*` at speed 1.4. Tier V stand-ins: thunk = `land` at .62, bloom = none until made.
   Sounds I will make (recipes in `scripts/synth_asmr.py`):
   - `merge_crunch_a` to `_f`: dry clicks, 10 to 30 ms, no tail.
   - `merge_glass_thunk`: one thick glass knock, 90 ms.
   - `merge_bloom`: a soft low swell, about 70 Hz, 350 ms.
   - `chain_riser`: 1.5 s rising breath, made to be cut.
   - Owed: `merge_glass_tick_a` to `_c`, `merge_thump`.
6. **Bank chime: `goal_tick`,** speed 1.0, volume .30, 80 ms after the last tick. Not `tip_chime_*`: the kalimba means "a tip". Ticks: `count_blip`, at most 6 over 0.35 s whatever the points, pitch 1.0 rising to 1.26, volume .20.

## Revised after the architect review (2026-12-10, GO WITH CHANGES)

| Plan said | Revised | Why (review) |
|---|---|---|
| White flash flag on the merge command | Written on **every** pooled `merge` record (nil included); white only for `FlashFor`, not the whole hold | Draw commands are pooled (JellyLCD:512-521, :714); `flash` lasts the hold (:659) |
| Second haptic pattern set | Own effect names (`f2_*`) and own cache beside `chained` | Effects cached by name (Haptics:203, :321): old waveforms would keep playing |
| Heartbeat on every merge from chain 3 | Prediction already buzzed: at the server's confirmation play only the second tick | init:5168 |
| Chain merges share a priority | Priority rises a little per chain step; danger pulse `{.15,.15,20},{0,0,60}` (>= 70 ms) so a merge cuts it | Haptics:101, :121: equal priority drops the next merge as busy |
| New 1.25 s bank timer | Bank starts from the existing chain-end timer (DeckScreen:1496-1498), lives in `rollScore` (DeckScreen:1204); chain 1 scores at once; Reduced Motion snaps; flushed at round end; feature not named `banks` | Sim seconds != real; `banks` already a Juice feature (AeroJuice:63,66) |
| Crunch adds a layer | Crunch in the `which~="chain"` branch, scaled by `gainScale`; cap 4 on IV/V, 3 otherwise; keep body + crunch always, V adds the thunk, fill to the cap with sparkle then sub (bloom replaces sub when made) | Tier V would be 6 layers (AeroJuice:415-436) |
| New Juice features | Each in `Juice.Features` and in the Reduced Motion and budget-level lists; budget level 2 gets no pop flights or recoil | `allows` returns false otherwise (AeroJuice:63-75) |
| Lean partner in the draw | Lean partner found in the faces' 10 Hz check (BallFaces:186), not per frame | Low-end phones |
| Test pass | The haptic map also needs `/alive asmr on` (Haptics:153) | |

## Studio render review (Fable, 2026-12-10)

Source: `deckfeel2-renders/contact.jpg` and frames f07, f10, f16, f19, f20 (2 fps stills of a 10 fps capture, no sound). I did not watch the mp4.

**Verdict: GO to publish to the beta, switch off.** Nothing in the frames breaks the deck. No must-fix for the publish.

What I can see:
- **Pops fly:** yes. Gold numbers leave the merge and travel left (f16 "30", f20).
- **Pip fuse:** the tick marks beside the well show during chains (f10).
- **Bank:** consistent. f20 shows chain x3 with the score still at 1,070, so the HUD is holding the chain's points.
- **Merge reads bigger:** rings and praise words land on the merge (f07, f10).

What I cannot judge from these frames: push, white frame, LED flash, recoil, hit stop, lean, the bank landing. None was caught at 2 fps.

Fix before Spencer turns the switch on (should, not publish blockers):

1. **The welcome round has no score card.** Only Goals and Next show (f07 to f16), so pops fly toward an empty panel. When the score card is hidden, pops rise 18 px and fade as today.
2. **Pops look cut at the well's left edge** (f20, a part glyph on the border). Either draw the flying pop in a layer above the panels so it reaches the card, or fade it out over the last 12 px inside the well. Check which is happening.
3. **Pops pile up on a big merge** (f10: three numbers on top of each other, unreadable). Offset each pop in a burst by 6 px up and start each 60 ms after the last; at most 3 pops alive per merge point.

From Spencer's phone clip:

- A screen recording at 60 fps **with sound**, one round with the switch off, then one with it on. Not the welcome round, so the score card is up.
- In it: a chain of 3 or more that is left to end (the fuse and the bank), and one tier V merge (white frame, recoil, LED, thunk).
- His words on three things a clip cannot show: does the phone buzz at all; can he feel drop, merge and the second "heartbeat" tick as different; is the crunch pleasant or harsh at his usual volume.
