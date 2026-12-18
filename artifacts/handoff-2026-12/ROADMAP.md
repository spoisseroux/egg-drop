# Roadmap to the hand-off (Spencer, 2026-12-15)

Spencer: "only hand off to [me] when the game and all its possible improvements are made / thats your goal / then i can test". So: build the whole list below with the normal reviews (plan, architect, Fable for anything seen or heard, code review, Studio check), publish each to the beta as a checkpoint, and send ONE test pass at the end. Anything only Spencer can decide is built default-off and listed in "Decisions for Spencer" at the end.

Order follows the standing rule: retention before traffic before revenue (ROADMAP after v1204), Fable's living-garden order, and the growth plan (`artifacts/audit-2026-12-13/PLAN.md`).

## In flight

- [x] N1 (54c89113): test command replies, the Bear's "Come with me!" lead, whistle key hidden (`artifacts/qa-2026-12-15-beta89/SLICE-N1-PLAN.md`). Built, reviewed.
- [x] V1 (54c89113): garden guests, 11 when alone, unlabelled. Spot bake done 2026-12-18 (28 spots, 51 edges, ring of 8 round the arrival dais); a dozen guests seen roaming in Studio Play.
- [x] Onboarding re-time 2026-12-18: about 2:50 for an efficient player (full steps in FEEDBACK row 8). The nest tuck trap it found is fixed. Cuts (fold the stamp step into "What's next?", end the deck tour on a real round) go to Decisions for Spencer.

## Living garden (Fable's LIVING-GARDEN-DESIGN order)

- [x] Growing up (G2, 25937a13): visible stages per pet, always babies (Q4 approved).
- [x] Cute moments batch 1 + the pet-weighted camera (M1, 25937a13).
- [x] Sprout pot v1 (a8b15313, Alive `sprout`; watering cut).
- [x] Cute moments batch 2a, wishing star, golden guest (a8b15313; 2b cut: NO-GO in PLAN-2).

## Clip moments and rare (memory: clip-moments-next)

- [x] Rare-hatch garden celebration (R1, 25937a13).
- [x] Rare tier with stated odds (R1; rack_glimmer off until Spencer OKs 1 in 500) (a "Glimmer" variant, its own hatch sting).
- [x] Rare pets look rare across the garden (a8b15313, Alive `rarelook`).
- [x] Share prompt after a rare hatch (R1) (CaptureService, built in, no off-platform reward).

- [x] Clip director v1 (Spencer 2026-12-18): `/clip` owner tool for recording TikToks and trailers (CLIP-DIRECTOR-PLAN.md). [ ] v2: glimmer armed, triple, dusk, deck round replay.

## Retention slices

- [x] Slice 8 (42033ac6, dark): pings (never for under-13s; Creator Hub templates are Spencer's: default off).
- [x] Slice 9: away finds (602f27bf).
- [x] Slice 10: Friend Egg + Mailbox (built, Onboard `invitereward`, default off until Spencer answers the five questions and posts the banner).
- [x] Slice 11: treats (bd2b1751). [x] 12a PalCard writer (602f27bf). [ ] 12b Pals screen (NO-GO until 12a has run and a second account exists). [x] 13a your other pal as a guest (49c16398). [ ] 13b friends' pals (after 12a). Top today guests dropped (Fable). [x] Slice 14: Together (42033ac6).
- [x] (Comeback, 49c16398) A visible streak and a clear "come back tomorrow for ..." at session end (ROADMAP v1204 item 4), if Days together doesn't already cover it.

## Content

- [x] Pet slots part A, safe goodbye (a8b15313, Alive `pal_page`; never deletes). [ ] Part B twins: NO-GO until Spencer's decision 6.
- [x] Level rewards, medals at 25/50/75/99 (a8b15313, `levels_topup`).

## Income (default off: products are Spencer's to create)

- [x] Hatch x3 built dark (a8b15313; Spencer creates the pass). [ ] Pal slot pass: NO-GO without part B. [ ] Private servers: a Creator Hub setting, Spencer's.

## Polish and open bugs

- [x] Stats panel: a level-up ticket tapped while open switches to that stat. (built, not on the beta: PolishBugs)
- [x] Stars notifications: something to open, or no chevron. (built, not on the beta: PolishBugs)
- [x] Confirm dialog with a gamepad: the A that opened it never presses Yes. (built, not on the beta: PolishBugs)
- [ ] Fable render reviews owed: slice 7 card, hub button, Beat line; slice 6 "?" card and Days chip; guests line-up day and night.

## Decisions for Spencer (collected, asked once at the hand-off)

- Batch 2: golden guest has no odds; wish pays XP; pot payouts; goodbye never deletes; the 99 line; badges; the word "Sprout"; the golden guest's name (Fable picked "Golden Waffle"; alternates Golden Crumpet, Marmalade Sunday); the guest is a Blip (build) vs the Bunny (brief); whether the pot hides its Stars once the day's 8 are paid (today it can read "+0 ★"); create the Hatch x3 pass (99 R$). Fable's copy notes: FABLE-COPY-REVIEW-2.md.
- Slice 10: register the RTBF key pattern `u_{UserId}` for `Mailbox_v1` in Creator Hub; a second account for the two-account test; keep or drop `/mail add`.
- Slice 10's five questions (inviter trigger, invitee age gate, invite line, banner line, second account).
- Whistle: dropped from the dock (edge chip kept); he didn't pick, so this is the default.
- Clip director (Fable's three): may a Hatch x3 clip be posted; the Glimmer 1 in 500 and Glimmer live before any Glimmer clip; your avatar in `dusk` or the pal alone.
- Onboarding cuts (re-time 2026-12-18, about 2:50): fold Menu > Quests > Stamp today into the "What's next?" card; end the deck tour on a real round (today step 6's Enter closes the deck before any round).
- Live ships, the store listing, ads, spend, Creator Hub strings and products.
