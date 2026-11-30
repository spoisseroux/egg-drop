# Beta (60) notes, 2026-11-30 (Spencer, phone)

Screenshots `shot-01.png` … `shot-14.png` in this folder (01 the Dash gate, 02 the Dash race, 03 the Dash results, 04 the plaza, 05-07 Wardrobe, 08 Dress up Shine, 09 Companions, 10 Toys, 11 Pocket menu, 12 Hatch eggs, 13 Name your Bear, 14 Dress up Colour).

Spencer: "You need to remember to implement fix everything i tell you, even if you compact". Every row below stays open until it is built and checked; none is dropped.

| # | Spencer's words | What we do | Status |
|---|---|---|---|
| 1 | "There's no server message on a garden dash game about to start" | A server chat line when a Dash gathers ("A Garden Dash is starting at the gate!"), no countdown wording | built (DashClient showed the line to nobody in the race; now everyone) |
| 2 | "The dash button lightning bolt symbol needs to be pushed slightly right on the button" | Nudge the DASH icon right (optically centred) | built (4 px right) |
| 3 | "The animations on the results screen like the pet animations look so stiff and sad / And on the joining screen too" | Happy, bouncy pet animations on the Dash results and joining screens (Fable look) | built (DashPose samplers) |
| 4 | "The balls in the garden to play with look prismitive ... dots aren't textures but like meshes taped to it stiffly" | Rebuild the garden play balls with a real texture (Fable art) | built (textured mesh, Studio-checked) |
| 5 | "In the wardrobe the content under the preview is aligned weirdly, it crowded the button when there's more vertical space ... On like all items / And in toys too" | Lay the pane out top-down: swatches, name, line, then the button at the foot with room | built (WardrobePaneLayout; Toys pane) |
| 6 | "Aren't blush stickers default? Why are they an item?" | The Bear is born blushing, so Blush Stickers duplicates it: retire it from the Outfit Egg (owners keep it) | built (retired from the Outfit Egg; owners keep it) |
| 7 | "Call shine materials, and show all the ones that can be unlocked from the colors egg" | Shine → Materials everywhere; the tab lists every finish the egg can give (locked until owned) | built (Materials, locked cards) |
| 8 | "we should call the colors egg the customization egg? And make customization and wardrobe different things like they were before / Make the dress up section just the wardrobe and add the customization section back that's just the colors materials and charm / Remove the outfits from that part" | Paint Egg → Customization Egg. Companions: Wardrobe (outfits) and Customize (Colour, Materials, Charm) as two tiles; no Outfit tab inside Customize | built (Customization Egg; Wardrobe + Customize tiles) |
| 9 | "we're still missing the names egg?" | The Names Egg tile was hidden until the onboarding gifts were done: show it on Hatch eggs always (after the first round) | built (shows after the first round) |
| 10 | "The collection book icon in the pocket menu is old bear and not a book?" | A book picture on the Collection book tile | built (drawn book) |
| 11 | "how come when i join back after a new beta update before doing /freshsave my bear says a new egg for you! a free egg is available" | Find why an existing save gets a free-egg bubble after an update; stop it unless a gift is really owed | built (the Paint gift had no tile after the colour system; now the Paint Egg tile) |
| 12 | "the order of the onboarding (after the first hatch) should be egg machine, then the pocket deck tutorial (make the bear say "lets learn to play" or something not lets play a game, and then the bonus egg, and then the stamp book (important bc it teaches the palyer to use the pocket menu, and the stamps (a reason to come back)" | Reorder the course after the first hatch: egg machine → Pocket Deck lesson (the Bear: "Let's learn to play!") → Bonus Egg → stamp book (through the Pocket menu) | built behind Onboard order3 (beta default on); Studio walk: gift at the machine before the tuck, "Let's learn to play!", deck, then "This way!" to the nest; review fixes in progress (day-1 stamp open, latch rule, deck-tour waiver) |
| 13 | "and we need to make the tutorial complete!" | A clear "Tutorial complete!" moment at the end of the course | built ("Tutorial complete!" card, four stamps, +5); not walked in Studio yet |
| 14 | "thing with the 5 extra stars wait at least a second after its animation finishes before it can be clicked closed" | The +5 Stars card ignores taps until 1 s after its animation ends | built (taps ignored until 1 s after the last beat) |
| 15 | "track all of this and do it overnight too" | All rows built overnight, beta only, with a test doc by morning | done: beta (61) v210, TEST-PASS-B61.md |


**Beta (61), v210:** all rows built and on the beta. Not walked in Studio: the tuck onward (stamp lesson, Tutorial complete!, the 1 s gate), the Dash (rows 1-3), the Names Egg tile showing. Every other row checked on a simulated iPhone 16.
