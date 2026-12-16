# Roadmap to the hand-off (Spencer, 2026-12-15)

Spencer: "only hand off to [me] when the game and all its possible improvements are made / thats your goal / then i can test". So: build the whole list below with the normal reviews (plan, architect, Fable for anything seen or heard, code review, Studio check), publish each to the beta as a checkpoint, and send ONE test pass at the end. Anything only Spencer can decide is built default-off and listed in "Decisions for Spencer" at the end.

Order follows the standing rule: retention before traffic before revenue (ROADMAP after v1204), Fable's living-garden order, and the growth plan (`artifacts/audit-2026-12-13/PLAN.md`).

## In flight

- [x] N1 (54c89113): test command replies, the Bear's "Come with me!" lead, whistle key hidden (`artifacts/qa-2026-12-15-beta89/SLICE-N1-PLAN.md`). Built, reviewed.
- [x] V1 (54c89113): garden guests, 11 when alone, unlabelled. Studio spot bake still owed.
- [ ] Onboarding re-time on the new build (R2 stopwatch method), then cut what drags.

## Living garden (Fable's LIVING-GARDEN-DESIGN order)

- [x] Growing up (G2, 25937a13): visible stages per pet, always babies (Q4 approved).
- [x] Cute moments batch 1 + the pet-weighted camera (M1, 25937a13).
- [ ] Sprout pot v1.
- [ ] Cute moments batch 2, wishing star, golden guest (no stated odds: cute extras).

## Clip moments and rare (memory: clip-moments-next)

- [x] Rare-hatch garden celebration (R1, 25937a13).
- [x] Rare tier with stated odds (R1; rack_glimmer off until Spencer OKs 1 in 500) (a "Glimmer" variant, its own hatch sting).
- [ ] Rare pets look rare across the garden (glow/trail).
- [x] Share prompt after a rare hatch (R1) (CaptureService, built in, no off-platform reward).

## Retention slices

- [x] Slice 8 (42033ac6, dark): pings (never for under-13s; Creator Hub templates are Spencer's: default off).
- [x] Slice 9: away finds (602f27bf).
- [ ] Slice 10: Friend Egg + Mailbox (default off until Spencer answers the five questions).
- [ ] Slice 11: treats. [x] 12a PalCard writer (602f27bf). [ ] 12b Pals screen (NO-GO until 12a has run and a second account exists). [x] 13a your other pal as a guest (49c16398). [ ] 13b friends' pals (after 12a). Top today guests dropped (Fable). [x] Slice 14: Together (42033ac6).
- [x] (Comeback, 49c16398) A visible streak and a clear "come back tomorrow for ..." at session end (ROADMAP v1204 item 4), if Days together doesn't already cover it.

## Content

- [ ] Pet slots, safe pet delete (always keep one), the Bunny in slots.
- [ ] Level rewards, medals at 25/50/75/99.

## Income (default off: products are Spencer's to create)

- [ ] Hatch x3 pass, pal slot pass, private servers.

## Polish and open bugs

- [x] Stats panel: a level-up ticket tapped while open switches to that stat. (built, not on the beta: PolishBugs)
- [x] Stars notifications: something to open, or no chevron. (built, not on the beta: PolishBugs)
- [x] Confirm dialog with a gamepad: the A that opened it never presses Yes. (built, not on the beta: PolishBugs)
- [ ] Fable render reviews owed: slice 7 card, hub button, Beat line; slice 6 "?" card and Days chip; guests line-up day and night.

## Decisions for Spencer (collected, asked once at the hand-off)

- Slice 10's five questions (inviter trigger, invitee age gate, invite line, banner line, second account).
- Whistle: dropped from the dock (edge chip kept); he didn't pick, so this is the default.
- Live ships, the store listing, ads, spend, Creator Hub strings and products.
