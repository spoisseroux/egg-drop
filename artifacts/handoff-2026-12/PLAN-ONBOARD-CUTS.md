# Two onboarding cuts (Spencer OK'd both, 2026-12-19)

> "fold Menu > Quests > Stamp today into the "What's next?" card; end the deck tour on a real round, since today the 6th
> step's Enter closes the deck before any round is played."

**Goal.** A new player plays a real round inside onboarding, and the course ends on one card with one tap for the stamp,
in place of Menu > Quests tile > Stamp button > wait > card.

Two switches, the `comeback` pattern: `Onboard.Defaults` false (live with no key is today exactly), `BetaDefaults` true.
Appended last in Features, with Attributes, Keys and the server `switches` row. Off, each is byte-for-byte today's path.

| Switch | Rides | What it does |
|---|---|---|
| `stampcard` | `order3On()` | `Onboard.stampCardOn()`. The stamp book lesson never lights; the end card carries the stamp |
| `tourplay` | `teach` | `Onboard.tourPlayOn()`. The tour's last Next leaves the deck open with the dealt round live |

## Cut A: the stamp on the end card (`stampcard`)

1. `TeachLessons`: `facts.stampCard`. With it, `ready("stamp")` is false, and `allSet` no longer waits for the stamp
   (still the tour and the tuck, or their waivers). A save mid-lesson on an older build just gets the card.
2. `AllSetCard`, course card only, `deps.stamp = {view() -> {state = "due"|"done"|"wait", reward}, claim()}`:
   - opens with three stamps landed (Hatch, Play, Nest) and the fourth slot empty (dashed ring, gentle pulse);
   - the button says `Stamp today +4` (existing `stamp.button`, the server's `stampReward`). A press (tap, A, Enter)
     claims through the existing `daily` request, the same day and revision the quest log sends;
   - when the snapshot shows it behind the save (`stamps` went up, or no longer `dailyAvailable`) the fourth stamp lands
     with its tick, `charge` and buzz, "+4 Stars" pops, THEN the welcome gift is asked (its server rule needs the stamp);
   - the button becomes `What's next?`. The existing settle rule guards it, measured from the last beat;
   - not due at open (already stamped, waived, day claimed): all four land as today and the gift is asked at open;
   - a claim with no answer in 1.5 s is re-sent with the fresh revision, at most 3 times; after 6 s the button becomes
     `What's next?` anyway (never stuck, no error shown). Today's stamp is then still in Quests;
   - a nursery "error" toast for this claim ("One moment...") stays suppressed while the card waits.
3. Graduation: unchanged, as the card shows (`done:finished`). If the day was already claimed with 0 stamps, `stampBook`
   is latched BEFORE `finish` (the server refuses every latch after `done`).
4. `WelcomeGift.due` is unchanged. A player who leaves the card unstamped keeps the +5 owed; `shouldAsk` pays it the first
   time they stamp.
5. `OnboardGuard` is unchanged for the ladder: the stamp step now lasts from the tuck to the card.

## Cut B: the tour ends on a real round (`tourplay`)

1. `DeckTour:finish`: with `deps.play()` true, "done" latches the same three ids, sends `TourDone`, and takes today's old
   Skip path: no close, the drop hold lets go `SkipGrace` s later, the round is theirs.
2. The last step's words change to hand over the round (Fable).
3. After their first round's results have settled, if the course is still open, one ring on the results' Leave button with
   a line that says what waits (Fable). Shown for that one results screen, never blocks Replay, no key bound.
4. Leaving by Back mid-round or before a drop is today's path; the tour is latched, so the course goes on in the garden.
5. `init.server guardOnboarding`: the guard's clocks pause while the board is on the deck past the tour step (else five
   minutes of rounds would waive the tuck and skip the Bonus Egg, and three would waive the stamp and pay +5 as a toast).
   The tour step's own clock still runs on the deck.

## Edge cases

| Case | Expected |
|---|---|
| Quit with the card up, unstamped | Graduated; stamp open in Quests; +5 paid when they stamp |
| Claim committed but the answer lost | The next snapshot shows the stamp; it lands; a re-send answers DailyClaimed |
| UTC midnight between show and press | The claim sends the snapshot's day; refused, re-sent with the fresh day |
| Reveal or another save in flight | Refused busy; re-sent |
| Player replays ten rounds | Guard paused; 12 rounds graduates as today (MovedOn) |
| Switch flipped mid-session | Read when the card or the tour's last step happens |
| `order3` off (base order) | Neither the stamp slot nor the claim: the old card |

## Not in this slice
Cutting tour steps 1 to 5; the results screen itself; order4's Favourite step; live defaults.

## Tests
Offline specs: AllSetGift (the stamp state machine: due, landing, re-send, give up, not due, gift order), TeachLessons and
OnboardOrder3 (allSet without the stamp; off = today), DeckTour (play end: hold released, no close), OnboardGuard (paused
clocks), Onboard (switches). Studio: a fresh save end to end, timed, at desktop and phone size.

## Revisions after review (2026-12-19, all taken)

| # | Original | Revised | Why (architect review) |
|---|---|---|---|
| 1 | `AllSetWait` unchanged | Never counts while the board is on the deck with `tourplay` on | In order4 the card is owed at the last Next; 90 s of rounds would finish the course silently |
| 2 | The gift's clock runs from the card's open | It starts at the stamp landing (`self.base`); a card that stays shows a late gift | A gift past the card's 5 s life was refused |
| 3 | The card opens 0.6 s after the tuck | It waits for the Bonus Egg card and the Favourite step, inside the 90 s cap | The Bonus Egg card opened on top of it and its mark is refused after `done` |
| 4 | "Claimed" read from `dailyAvailable` | `stampDay` against `dailyDay`, or `stamps` rising | `dailyAvailable` is also false while a save retries |
| 5 | Guard pause only | Plus: a save graduated on rounds with the +5 owed is paid once, back in the garden | 12 rounds graduates with the gift stranded |
| 6 | The client's gift retry unchanged | Quiet while the course is open with `stampcard` on | It would toast +5 mid-round |
| 7 | `allSet` "silent" with `needs` latched | "card" while the stamp is owed | Those saves never got asked for their stamp |

The look, copy and beat times are FABLE-ONBOARD-CUTS.md. Specs: `scripts/OnboardCuts.spec.lua` and one case in
`scripts/OnboardGuard.spec.lua`.
