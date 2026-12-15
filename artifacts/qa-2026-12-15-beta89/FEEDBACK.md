# Notes, 2026-12-15 (Spencer, testing beta (89) v301 with TEST-PASS-B89)

Every row stays open until it is built and visible on his save.

| # | Spencer's words | What we do | Lane | Status |
|---|---|---|---|---|
| 1 | "i dont think the commands worked?" (`/onboard invite on`, `/onboard dailybeat on` typed in the Welcome round) | The `/onboard` command is accepted silently: no reply in chat, so a working switch and a typo look the same. Fix: every owner test command answers in chat to the owner only ("invite: on (this server)" or "not a switch"). Until then, the check is the Pals screen's "Invite a friend" button | Opus | proposed |
| 2 | "i think the bear should say lets go to the egg machine! or whatever and run towards it? the thing implies we should click the bear which isnt true?" (the first gift's "A gift for you! / Tap to open it!" bubble, then "For you!", over the Bear) | Turn `gifthere` off by default: the Bear runs to its spot by the egg machine and the player follows (the beta (64) path), with a bubble line like "Let's go to the egg machine!" (Fable picks the words, 16-character headline). Brings back the ~12 s walk that `gifthere` cut | Opus build, Fable copy | proposed |
| 3 | "what does this new button do?" (the whistle key) | Answer: it calls your pet to run to you and sit. | - | answered |
| 4 | "new size looks good" | Pets at 1.39x: keep | - | done (live v1211) |
| 5 | "should the pet not follow us then? if weve added the whistle?" | The pet already follows you and wanders near you when you stop; the whistle mostly duplicates that. Spencer to pick: drop the whistle key (keep the edge chip when the pet is off screen, and the stand-still walk-over), or keep it | Spencer's call | asked |
| 6 | "i dont see other pets in lobby?" | Garden guests (pets filling the empty server slots, 11 when alone) are approved (2026-12-09) but not built; Fable's order had them after slice 6 and growing up | Opus build, Fable cast | not built |
| 7 | "do pets interact with each other randomly?" | Only a hello pose between two players' pets when they meet. Guests bring the play, nap and mingle (LIVING-GARDEN-DESIGN 1) | with row 6 | not built |
| 8 | "is onboarding still too long?" | Last measured 2026-12-09 (R2 stopwatch, before slice 5): about 55 s from the first hatch to the hat on, then the deck tour, the Bonus Egg and the stamp book. Re-measure the whole course on v301 with a logger, then cut | Opus measure | proposed |
