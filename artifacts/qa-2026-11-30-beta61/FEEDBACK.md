# Beta (61) notes, 2026-11-30 night (Spencer, phone) — build overnight

Screenshots: `snack-reveal.webp` (Snack Egg reveal), `names-reveal.webp` (Names Egg reveal): the close x sits at the bottom right and the content is pushed up under the Roblox top bar.

Spencer: "remember all of this and do it overnight" and "use fable for all audio stuff too". Every row stays open until built and visible on his save.

| # | Spencer's words | What we do | Lane | Status |
|---|---|---|---|---|
| 1 | "garden dash should be a chat message when the queue starts too, and who wins the game" | Chat lines when a Dash queue opens and when a race ends ("{name} won the Garden Dash!") | Dash | open |
| 2 | "The free egg bubble … can we just get rid of this? that free paint egg" | Remove the free Paint gift from the gift chain entirely (no bubble, no free Paint egg); saves that already have it keep it | Onboarding | open |
| 3 | "after i did the stamp (which it didnt even say why i was doing it and what it was) it was pointing past the bottom of the screen with a big rect highlight that eventually disappeared, after the stamp is gotten and the animation finishes it should automatically close and the complete thing should show until the player clicks things to do" | Stamp lesson explains what stamps are and why (a stamp a day, rewards); fix the pointer/highlight aiming off-screen; after the stamp lands and animates, close the quest log by itself and show "Tutorial complete!" until the player taps Things to do | Onboarding | open |
| 4 | "the Bear text when it hatches looks weird like its trying to animate but is just glitching a little" | Fix the pet-name title animation on the first hatch reveal | Hatch look | open |
| 5 | "the pet me! thing above the bear appears, then disappears, then appears again before staying until pet" | One clean appearance of "Pet me!", no flicker | Onboarding | open |
| 6 | "when the egg is hatching in the 2d ui animation portion it could [be] more exciting and dramatic leading up to it opening and the item being revealed" | A dramatic build-up in the 2D hatch before the reveal (Fable) | Hatch look | open |
| 7 | "the final preview with the bear wearing the item for outfit items, the bear/pet should be animated, not just completely static, and spinning, same with color eggs etc" | The reveal pet idles (bounce, happy) and turns on a slow turntable (lingering on the front) for outfits, colours, materials | Hatch look | open |
| 8 | "i accidentally skipped the pocket deck tutorial bc i kept clicking the controls accidentally, maybe make the player click the box to acknowledge … or only the a will progress if the screen is not pressed / wait a second after the pocket deck opens up and the tutorial is shown to allow proceeding" | The deck tour advances only by tapping its box (or A when not touching the screen); deck controls never skip it; 1 s before it can advance after it shows | Onboarding | open |
| 9 | "the balls in the garden that you supposedly textured are no longer there? why?" | Find why the textured balls don't show on the beta and fix (and make the fallback really catch it) | World | open |
| 10 | "the materials besides jelly dont look different enough / we need some more materials" | Stronger, distinct materials and more of them (Fable) | Customize | open |
| 11 | "how will the swatch selector work when players have many colors of one toy or clothing item? vertical scroll?" | Design and build the many-colours swatch selector (rows that wrap, scroll) | Customize | open |
| 12 | "when a player is hatching an egg but is away from the machine it should teleport them there, and then show the egg coming out of the machine, before the 2d hatch animation" | Hatching away from the machine: bring the player to the machine, play the egg coming out, then the 2D hatch | Eggs | open |
| 13 | "were still missing a deck egg" | The Deck Egg tile on Hatch eggs always (after the first round) | Eggs | open |
| 14 | "the font on Customization Egg on the hatch egg screen is way too small, and remove the categories like looks and snacks in the hatch egg screen" | Egg tile names fit at a readable size; no section headers on Hatch eggs | Eggs | open |
| 15 | "we need more names pieces, and to be able to see all the names somehow" | More name pieces (Fable words) and a way to see every piece (the "+12 more" opens the full list) | Eggs | open |
| 16 | "the names hatch screen and snacks hatch screen … the x got placed at the bottom right … pushing the rest of the content up into the roblox ui" | Odds-tray reveal layout: close x top right in safe space, content below the Roblox bar | Hatch look | open |
| 17 | "the 2d egg on the egg hatch animation for the name egg was just empty?" | The Names Egg's 2D egg art shows in the hatch | Hatch look | open |
| 18 | "we need more suspense in the audio for the egg hatch, think quick legend of zelda chest quip on top of the sounds already there" | An original short rising "treasure" sting layered on the hatch sounds (Fable; original melody, not Zelda's) | Audio | open |
| 19 | "the normals on the tree trunk in the main plaza are inverted?" | Fix the plaza tree trunk's flipped normals | World | open |
| 20 | "stop the eyes squinting in the garden dash preview on starting and results screen too" | No squint expression on the Dash joining/results stages | Dash | open |
| 21 | "use fable for all audio stuff too" | Standing rule: Fable owns audio | — | noted |
| 22 | "when the stork drops the egg and the weaving around it comes off, just disintegrate it, dont leave that fabric with the dots on it on the floor, just get rid of the fabric and the egg is just on the ground" | The stork's bundle cloth dissolves away when it opens; only the egg stays on the ground | Onboarding (stork) | open |
