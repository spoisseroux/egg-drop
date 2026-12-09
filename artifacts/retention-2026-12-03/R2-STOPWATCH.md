# R2 stopwatch: a fresh start on the phone view (2026-12-09)

Opus, in Studio on the beta place (code at v288), with the phone view at 750x381. This was a fresh save on today's live course: order3, with petfirst and gifthere off. The chat switches did not take, and that turned out to be the right baseline. A logger on the client recorded every visible text showing or hiding, every tap, and the camera and walk-speed changes, every 0.1 s.

**How to read this.** My own input lag is 5 to 40 s per action, so the clock-time gaps between beats are not a player's. The table splits each stretch into two parts:
- **Game:** measured from the log. The player can do nothing, or nothing new.
- **Player:** time spent waiting on a tap. For a real player this is an estimate of about 1 to 3 s.

## Beats

| Beat | What happens | Game (measured) | Player (estimate) |
|---|---|---|---|
| Board ready | The deck and "Drop a ball!" are up; the aim hint follows 1.4 s later | - | - |
| Welcome round | 3 drops at 1.2 s apart: "It moved!", "It's cracking!", "It's hatching!" | 5.8 s of play | - |
| Hatching to the deck closing | The deck hides | 1.4 s | 0 |
| **Stork** "A delivery!" | Lands; a Skip button shows after 0.6 s | **5.1 s** | 0 (Skip if found) |
| "Click the egg!" | 3 taps to crack. With no taps, the hint repeats every 7.5 s and the egg opens by itself after **22 s** | tap timing not measured (my clicks missed) | about 3 s |
| Reveal card | "A NEW LITTLE WONDER! BEAR"; "Meet Bear" shows after 1.0 s | 1.0 s | 2 to 3 s (reading) |
| **"Meet Bear" to "Pet me!"** | The card closes in 0.3 s; "Pet me!" waits another 2.5 s | **2.9 s** | 0 |
| (overlap) | "First round cleared +14" toast at the same moment, 5.2 s | - | - |
| "Pet me!" tapped to the pet screen | "Rub Bear!" | 0.2 s | about 2 s to find the bubble |
| **First touch** (petfirst off) | A tap gives a heart and nothing else; the reward needs a rub of about 2.1 s | 2.1 s rub | the tap-only player is stuck (R3) |
| **Reward to the screen closing** | "First hello! +3 ★" shows for 1.7 s, then the screen holds until it closes by itself | **5.3 s** | 0 |
| Gift bubble | "A gift for you! / Free egg at the machine!" 0.4 s later, over the Bear | 0.4 s | - |
| **Walk to the machine** (gifthere off) | 149 studs in a straight line at WalkSpeed 14 | **11 to 13 s** | holding forward |
| Machine prompt to the shop open | "Free egg!" (E / tap) | 0.2 s | about 2 s |
| "Hatch free!" to "So cute!" | The crank, the emerge, "RARE!" | **6.6 s** | 0 |
| "So cute!" to the hat on | The card closes, the camera comes back | 0.6 s | about 2 s |
| Hat on to "Let's learn to play!" | The deck invite (order3) | 1.1 s | - |

From the deck's hatch to the hat on, the game alone holds the player for about **36 s**: stork 5.1 s, reveal 1.0 s, Meet to Pet me 2.9 s, rub 2.1 s, pet screen hold 5.3 s, walk about 12 s, crank 6.6 s, and the other small gaps. A real player adds about 15 to 20 s of taps and reading. Estimated total: **about 55 s** from the hatch to the hat, if nothing goes wrong. The tap-only first petting and the 22 s egg are the two ways it does go wrong.

## Stretches over 5 s with nothing new to do (cut candidates)

| # | Stretch | Seconds | Cut | Size | Notes |
|---|---|---|---|---|---|
| 1 | The walk to the machine | 11 to 13 | **Already built:** R4 `gifthere` (the gift hops to the player and opens in place) | 0 (switch) | Turn it on live after the beta run |
| 2 | Pet screen hold after the reward | 5.3 | Close 1.5 s after "First hello!" (or as soon as the gift is ready) | S | Saves about 4 s |
| 3 | Stork | 5.1 (+0.6 to Skip) | Shorter flight on the first session, about 3 s | S-M | The landing look is Fable's; Skip stays |
| 4 | The crank | 6.6 | **Keep**: Spencer's rule that every egg plays the crank and emerge. Maybe trim the gap before "RARE!" | - | Fable's call if trimmed |
| 5 | The egg with no taps | 22 | The hint after 3 s, open by itself after about 8 s | S | Only for players who don't tap |
| 6 | "Meet Bear" to "Pet me!" | 2.9 | Show "Pet me!" as the card closes, and hold the "First round cleared" toast until after | S | Under 5 s, but it's the moment the player is told what to do next |
| 7 | First touch | stuck | **Already built:** R3 `petfirst` (the first touch pays) | 0 (switch) | Turn it on live after the beta run |

Not seen in Studio: the garden loading in. Studio has every asset at hand, so a hitch on a real phone (the "garden preloaded behind the Welcome round" candidate) needs a phone run to size.

## Recommendation for slice 5 (R6)

Build cuts 2, 5 and 6 (all S, client-only, one switch `onboard_handoff`), and ask Fable for cut 3 (the shorter first-session stork). Together with R3 and R4 switched on, the game's own hold from the hatch to the hat drops from about 36 s to about 15 s: the stork about 3, reveal 1, rub 0, hold 1.5, no walk, crank 6.6, small gaps about 3.
