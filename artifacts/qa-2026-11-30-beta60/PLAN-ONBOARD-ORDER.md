# Onboarding order, Tutorial complete, +5 card close (beta 60 rows 12-14)

Plan only. Card look and copy: Fable.

## Today, after the Bear hatches
1. Pet Bear! (`needHi`, BearNeeds.lua:25).
2. Tuck the egg (`needNest`), then the Bonus Egg card (init.client.lua:6363-6380, bit `bonusEgg` 18).
3. The Outfit or Paint gift, which waits on the tuck (GiftEggs.lua:194). "Open the egg machine!" (GiftChain.lua:466-471), then Hatch free!
4. Deck invite "Let's try playing a game!" (GiftChain.lua:90,183; UICopy.lua:426), then DeckTour.
5. "You're all set!" +5 (TeachWiring.lua:204-225; TeachLessons.lua:157-166). It graduates the save.
6. Toy, snack, park, Dash, nest invites (GiftChain.lua:186-191).

Server ladder: hi → tuck → tour → allset (OnboardGuard.lua:30,67-75). **Nothing teaches the stamp book.** Beta 44 cut the Menu lesson (TeachLessons.lua:8-9). The stamp is at Menu → Quests (MachineHub.lua:34) → Stamp (QuestLog.lua:154-169). A new save has stamp 1 open (HatchProgress.lua:540).

## New order (switch Onboard `order3`, beta only)
1. **Pet Bear!** Unchanged.
2. **Egg machine.** Under `order3`, GiftEggs.due uses `opening=f.hello`. This also removes the Bonus card vs gift clash.
3. **Pocket Deck.** `teach.deckInvite` = "Let's learn to play!". `Lessons.ready("deck")` is also true when no gift is coming, so a blocked Outfit never stalls it.
4. **Bonus Egg.** `needNest` waits for `deckTour` (`BearNeeds.available`). The card is unchanged.
5. **Stamp book (new lesson `stamp`, added at the end of `Lessons.Order`).** Ready once toured, tucked or waived, and no card is up. The pointer moves:
   - Menu button: "Open the Menu!" (M / Y).
   - Quests tile: "Your daily stamp!"
   - Stamp button: "Tap to stamp!" Stamp 1 lands (+4 ★).
   - A 1.5 s show-only ring: "A new stamp every day!"
   - Done: stamps ≥ 1 or `stampBook`. If today's stamp was already claimed, the ring is show-only and latches. Targets go in `TeachWiring:target`.
6. **Tutorial complete! (new card, built from AllSetCard).**
   - Four stamps: Hatch, Play, Nest, Stamp.
   - **The +5 welcome gift stays here as the course-end gift.** "What's next?" opens Things to do.
   - `Lessons.allSet` also needs tucked and `stampBook`.
7. **Free play.** Toy, snack, park, Dash and nest are held, not dropped: `Chain.next` returns nil for them until `done`.

## Save bits (append-only)
- teachMask: **20 `stampBook`**, **21 `stampWaived`** (server only). `Teach.Course = {deckTour, stampBook}`.
- teachParked: `Stalls.stamp=14` (bits 28-29). It is the last free slot.
- Backfill `stampBook` when stamps ≥ 1.
- **Under `order3`, drop the `tuckWaived = chainPastTuck` backfill** (TeachMarks.lua:247). Otherwise every new-order save gets its tuck waived on rejoin and loses the Bonus Egg.
- Old saves mid-course re-sequence from their facts:
  - At the tuck: gift → deck → tuck → stamp → complete.
  - Past the tour: stamp → complete.
  - Graduated: nothing.

## Server guardrails
- OnboardGuard under `order3`: hi → tour → tuck → stamp → allset. The gift counts inside `tour` through the score.
- The tuck waiver is unchanged (300 s or 2 parks).
- New: `StampAfter` (180 s of play) or 2 ignored pointers sets `stampWaived`. The watchdog and `stuckAtJoin` cover `stamp`.
- `WelcomeGift.facts` gains `stamp` (server `due` and client `shouldAsk`). Otherwise the 30 s retry (init.client.lua:7109-7146) pays +5 as a toast before the card.

## +5 card close delay (row 14)
- Today it closes from 0.4 s (AllSetCard.lua:31,79).
- New pure `Card.settled`:
  - No gift: 1.2 s, when the button appears.
  - Gift: `giftLand(n,at)+punchTime`, about `at+0.92`.
  - Reduced Motion: `at`.
- `closable = t ≥ settled + 1.0`, re-read each tap (a late gift pushes it back).
- It gates the tap catcher, the card, B/Esc and the button (:302-319). The card's 5-7 s life always comes later.

## Risks
- **Soft-locks.** Every step has a way out:
  - Gifts park to the ribbon and the Things row.
  - The deck lesson parks for the session and latches after 3 ignored sessions.
  - The tuck and stamp have waivers.
  - The card has AllSetWait (90 s) and the watchdog (20 min).
  - Skip the tips ends everything and pays +5.
- During a round the Menu is the PocketMenu, so the stamp lesson waits for the garden.
- **GiftChain overlap.** The row 11 lane is editing `Chain.facts`/`next`. Ours is about 3 lines. Merge after it, rebased.
- Specs: GiftEggs, GiftChain, BearNeeds, TeachLessons, TeachMarks, OnboardGuard, WelcomeGift, AllSetGift.
