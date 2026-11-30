# Test pass: beta (61), 2026-11-30 (overnight)

**Build:** Pocket Pals Beta, **v210**. Join a **new** server. `/freshsave` then rejoin for the onboarding. Live untouched (its icon is L1, approved).

**Covers:** all 15 of your beta (60) notes (`FEEDBACK.md` here: every row, its status).

**Checked in Studio (simulated iPhone 16):** the first round; petting; "A gift for you! Free egg at the machine!" before any tuck; the free Pom Beanie reveal on the card with the Bear facing you; "Let's learn to play!" with the deck button ringed; the deck tour; "This way!" to the nest; the Pocket menu's book picture; Companions with Wardrobe and Customize tiles; Customize with Colour, Materials, Charm; Materials listing Matte, Satin, Glossy and Jelly locked; the Wardrobe pane laid out with room above the button; the textured balls (Studio render). 199 offline specs pass. Code reviews of every part, their fixes applied.

**Not walked in Studio:** the tuck onward (the stamp-book lesson, "Tutorial complete!", the +5 card's 1 s wait), the Dash (message, icon, animations), the Names Egg tile showing up, the Toys pane. Studio's test client kept sending E to the Bear's "Say hi" instead of the nest's "Tuck in", so please try the tuck on your phone (tap the Tuck in button).

| # | Try | Look for |
|---|---|---|
| 12 | Fresh save, after the Bear hatches | Pet Bear → the free egg at the machine → "Let's learn to play!" and the deck → the nest and Bonus Egg → "Open the Menu!" → Quests → "Tap to stamp!" (+4 ★) → "A new stamp every day!" |
| 13 | Right after the stamp | "Tutorial complete!" with four stamps and +5 ★ |
| 14 | On that card, tap fast | It waits about a second after the Stars land before it closes |
| 9 | Hatch eggs after your first gift | The Names Egg tile, ★ 8 |
| 8 | Companions | Wardrobe and Customize are two tiles; Customize has Colour, Materials, Charm (no outfits); the Paint Egg is now the Customization Egg |
| 7 | Customize > Materials | Every material the egg can give, locked until you get it |
| 5 | Wardrobe and Toys on your phone | Swatches, name, line, then the button with room |
| 6 | Wardrobe > Cheek | No Blush Stickers card unless you own it |
| 10 | Pocket menu | The Collection book tile shows a book |
| 11 | Rejoin an older save | No "free egg" bubble unless a gift is really waiting (the Paint gift now hatches from the Customization Egg tile) |
| 1 | Start a Garden Dash | A chat line: "🏁 A Garden Dash is starting at the gate!" |
| 2 | The DASH button | The lightning bolt sits centred |
| 3 | Dash joining and results | Pets bob and hop; 1st spins with confetti, 2nd and 3rd wave, 4th and later bounce happily |
| 4 | The garden balls | One soft sphere with the pattern painted on, no stuck-on discs |

Switches: `/onboard order3 off` brings back the old onboarding order.
