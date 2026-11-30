# Beta (62) notes, 2026-11-30 (Spencer)

Screenshots `shot-01.png` … `shot-14.png` in this folder:
- 01 and 03: the Pom Beanie gift reveal.
- 02: Hatch eggs on an older client (headers, small Customization Egg name).
- 04: the deck tour with Skip.
- 05: the Bonus Egg Peek prompt over the "hatches in" label.
- 06 and 13: Hatch eggs.
- 07: Deck Egg info.
- 08: Deck Egg picks.
- 09: the Names every-piece sheet under the Roblox bar.
- 10: Today's colours, with charms cut off.
- 11: the Dragonfruit reveal.
- 12: the Names reveal.
- 14: tapping the tucked egg.

Every row stays open until built and visible on his save.

| # | Spencer's words | What we do | Lane | Status |
|---|---|---|---|---|
| 1 | "If a computer pal wins print nothing for garden dash" | Drop the beta 61 "{pet} the pal won" line. A player's pet winning still posts its line, and so does the queue line. | Dash | on beta (63) |
| 2 | "Can we build metallic and frosted? Is it possible with all the colors etc?" | Metallic and Frosted on the pet body, working with every colour (the body's SurfaceAppearance hides Material, so build the look in the SA or its overlays). Both join the Customization Egg's materials. | Customize (Fable look + code) | on beta (63); Studio render 2026-11-30: Frosted reads (pale, matte, specks); Metallic reads as glossy plastic, even at full metalness, and its streak looks like a white sticker. Metallic held from the egg; Fable chrome look next (renders/mat-*.jpg). **Metallic v2 (Fable, 2026-11-30), built, not on the beta yet:** the chrome is painted into the surface (hard-edged light and dark reflections the colour tints, the lit ones glowing), no shell, no streak; Studio renders day, night and ViewportFrame pass (renders/metallic-v2-*.jpg), back in the egg. Puddle (no UVs) only gets the glossy metal, no bands. **Spencer on the v2 render: "um the gradients are like inverted? sometihng weird"** (the Bear's head split left/right, the tummy darker than the body). **Metallic v3 (Fable, 2026-11-30), built, not on the beta yet:** nothing painted; mirror shells over the body pieces show the real sky (bright on top, a horizon, the colour underneath) on all eight rigs, fading out at night; previews and night are polished paint. Renders renders/metallic-v3-*.jpg. Back in the egg. Open until on the beta and seen on his save |
| 3 | "Should we build the pet slot things, so people can have multiple pets" | **Next version** (Spencer: "save that for the next version todo") | Next version | parked |
| 4 | "And a way to delete pets safely? (Player must always have one)" | **Next version** | Next version | parked |
| 5 | "i think we should make the bunny for the next version too, is it already on live" | The Bunny IS on live (since 2026-11-20: 7 stamps or 400 Stars). Spencer: "ok keep bunny live, we jsut have to make it fit with the future pet slots shstem". Next version: fit it to pet slots. | Next version | parked |
| 6 | "Customization previews of percentages and today's items should be headed today's colors but today's customizations, and the charms are cut off in their previews in it" | "Today's colours" → "Today's customizations" (the egg panel's list heading and the picks sheet title). Charm previews frame the charm (it floats above the head and is cut off). | Eggs UI | on beta (63): heading seen; charms above the head (small) |
| 7 | "Why when i tap the napping egg after already tucking it in it does something? Should it just be like already tucked in?" | A tucked egg: tapping it says it is already tucked in ("Tucked in! Hatches in 8 h"), no tuck action or odd icon | Onboarding / nest | on beta (63) (not seen in Studio) |
| 8 | "make the name piece hatch screen consistent with the other ones, the formatting is a bit different, and we should not be guaranteed to get a new piece every time" | The Names reveal uses the same card layout as the other item reveals. The Names Egg can roll a piece you already have (no new-only guarantee; a duplicate gives something back). | Hatch look + Names economy | on beta (63): card seen; duplicates + refund 4 (not rolled in Studio) |
| 9 | "We shouldn't also be guaranteed to get charms after so many hatches etc" | No charm pity on the Customization Egg (turn `looknopity` on by default) | Eggs | on beta (63) (beta place only; live still has pity) |
| 10 | "Should / does the cheek blush on the bear change with the color or something! Should it?" | Today it does not (always the same pink, which vanishes on pink bodies like Dragonfruit). Make the blush follow the body so it always shows: a deeper rose on pink/red bodies, soft pink elsewhere. | Pet look (Fable) | on beta (63); Studio render: rose blush shows on pink and blue bodies |
| 11 | "the customization egg and outfit egg hatch preview can we make the pet preview with it wearing the item more like the smash like first hatch, it's like animating and we can rotate it ourselves?" | Item reveal pet: the first-hatch style 3D stage, animating, and drag to rotate | Hatch look | on beta (63): drag seen in Studio |
| 12 | "Customization egg is too long to fit nicely on the hatch egg screen, should we just make it the same size as the other but with an ..." | Egg tile names all the same size, truncated with "…" | Eggs UI | on beta (63): seen |
| 13 | "The names preview of what's available in the egg is weird and doesn't match the other ui / goes into the Roblox ui area" | The every-piece sheet uses the Kit sheet style, sits below the Roblox bar, and gets a real close button (it shows a broken icon) | Eggs UI | on beta (63): seen |
| 14 | "Deck egg previews need better/bigger previews for balls, and the icons for the pocket deck skins are old, they're the vertical style gameboy" | Bigger ball-theme previews; plate previews show the current landscape Pocket Deck | Eggs UI (Fable look) | on beta (63): seen |
| 15 | "Should the deck egg also include background? Or no?" | Question. Recommendation: not yet. Backgrounds stay level-goal and Book rewards, so the Deck Egg stays plates and balls. | — | answered |
| 16 | "i couldn't get the pocket deck onboarding part of the tutorial to work, i couldn't click the pocket deck screen or a to continue! I just had to click skip (which i don't even want, remove the skip option)" | Fix the tour so it moves on from the box, the lit card or A (on-screen A too), with real buttons instead of a position hit test. Remove Skip. | Onboarding | on beta (63): box, card, A all seen; no Skip |
| 17 | (found in shot-05) | The Bonus Egg "Peek" prompt overlaps the nest's "hatches in 8 h" label | Onboarding / nest | on beta (63) (not seen in Studio) |
| 18 | "in the notification area for the napping egg notif, it doesnt need to say egg, just the icon and time left is enough" | The nest chip reads "8 h" / "40 min" next to its egg icon (no "Egg") | Onboarding / nest | on beta (63) |
| 19 | "the textures for egg when they hatch should be already loaded in before getting to the hatch screen!!" | Every egg's hatch art (2D shells, 3D egg textures, burst images) is warmed before the hatch screen shows, so nothing pops in | Hatch look | on beta (63) (slow network not tried) |
