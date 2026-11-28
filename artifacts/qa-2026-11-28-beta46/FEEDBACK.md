# Notes on beta (46), 2026-11-28

Build: beta (46), v162, runtime 972ac506, Pocket Pals Beta. The tester's verdict on the grove: "the new grove looks soo good tho!"

Shots in this folder:
- `shot-77.png`: a gorge waterfall under a white plane
- `shot-78.png`: the Free egg! badge on the machine
- `shot-79.png`: the Party Hat gift reveal
- `shot-80.png`: the cliff stairs
- `shot-81.png`: the egg on the rock
- `shot-82.png`: "Let's try playing a game!"
- `shot-83.png`: the deck HUD

## A. Blocker

| # | Note (the tester's words, trimmed) | Lane |
|---|---|---|
| 1 | "when i did the pocket deck onboarding after lets play a game nothing happened? no onboarding or tutorial occurred" / "so i wasnt able to complete the onboarding bc im stuck at the pocket deck one never showing/progressing" (shot-83: a full round with Score 250, no tour ring) | Teach (DeckTour) |

## B. Grove and world

| # | Note | Lane |
|---|---|---|
| 2 | "the distant waterfalls animations are covered by like a white plane, i can see the animation underneath at the top" (shot-77) | Grove (GV_Falls__fall vs the 12 fall beams) |
| 3 | "theres still some unconnected meshes at the bottom of the cliff stairs, and at the top, that players can see thru" (shot-80) | World (island cliff path) |
| 4 | "a big chunk above the bottom of the cliff path" | World |
| 5 | "a lot of missing colliders around on meshes too, just in general, players can walk thru some stuff" | World (collision audit) |
| 6 | "this egg isnt fully on the rock too its kinda floating" (shot-81: the napping egg on the rock) | Nest / egg corner |
| 7 | "we can ride the balloons? why?" | Question: answer, or remove the ride |

## C. Hatch, machine and gifts

| # | Note | Lane |
|---|---|---|
| 8 | "the free egg world ui badge needs to be a bit further out or something, its kinda clipping into the mesh of the egg machine now" (shot-78) | Machine badge |
| 9 | "i got a pom beanie from the napping egg, i think it should have a hatch animation and show what we got, like the ui animation when using the egg machine, and show what we got, even if its just stars, every time" | Nest hatch reveal |
| 10 | "oh for outfit egg hatch previews were showing the outfit item on the bare / default mesh of the currently active pet? or how is this working?" (shot-79) | Question + maybe a fix |

## D. Pet care

| # | Note | Lane |
|---|---|---|
| 11 | "the pet eating the fruit sound needs to be cuter" | Audio |
| 12 | "and should like a little stat boost etc?" | Design (fruit → stats) |
| 13 | "also we need to add stats to the onboarding?" | Teach / design |

## E. Onboarding and deck

| # | Note | Lane |
|---|---|---|
| 14 | "lets try playing a game isnt centered etc" (shot-82) | Bubble layout |
| 15 | "theres no indicator showing to click the pocket deck ui icon anymore? ... nvm wait its there its only bc i didnt have the window focused" | Focus (WindowFocus): the ring hides while the window is unfocused |
| 16 | "the ui looks good, but the margins etc on the side tiles are [in]consistent, this needs to be more coherent" (shot-83) | Deck glass HUD (Fable) |
| 17 | "still sometimes its like waiting to catch up with the network etc" | Deck netcode (ClientSim) |

## Follow-up (the tester, 2026-11-28)

| # | Note | Lane |
|---|---|---|
| 18 | On note 10: "i think it can show the current look but only show the outfit item that we got on it. maybe show the model at first in the preview, and then transition into it on the model?" | Lane N: the reveal keeps the pet's current look and wears only the new item; the pet shows first, then the item pops on. The Today's picks cards follow the same rule |
