# Beta (57) notes, 2026-11-29 (Spencer, phone)

Screenshots in this folder: `picks-outfit.webp` (Today's picks, the onboarding Outfit gift), `picks-colours.webp` (Today's colours, Paint Egg), `reveal-beanie.webp` (the onboarding Pom Beanie reveal).

> get rid of the you can hatch an egg! over the pet after onobarding,
> and also dont we need a names egg??
>
> when navigating the menu the stars thing is randomly making sounds switching between pages/categories
>
> and the todays picks on all of the eggs looks weird on phone
> when scrolling the head dissappears too
> The ui looks very crude and not mobile sized
>
> on the hatch screen for stuff
> and the onobarding beanie hatch, should the so cute! and other buttns be more in line with the preview, it seems way too lcose to the botton of the screen on mobile
>
> otherwise good

## Triage

| # | Note | Cause | Fix |
|---|---|---|---|
| 1 | "You can hatch an egg!" over the pet after onboarding | GiftChain `pull` step (Stars cover an egg, course over) | Removed: the chain never offers it (0e900cee) |
| 2 | "dont we need a names egg??" | The Names Egg exists, but only inside Companions > Name; it isn't in Hatch eggs | Question for Spencer |
| 3 | Stars chip sounds on page switches | Every page built its wallet capsule at 0, then set the real amount: the count roll (count_blip ticks) and the earn juice played | The first value a new capsule gets is only remembered (0e900cee) |
| 4 | Today's picks / Today's colours sheets crude on phone; the head disappears when scrolling | RackPicks sheet: desktop-sized cards, the 3D pet cropped at the head, the colour circles cut off | Phone layout redesign (Fable look, then build) |
| 5 | Reveal buttons ("So cute!", Later / Wear it) too close to the bottom on phone | GiftStage / HueItemReveal anchor the buttons to the screen foot | Buttons sit in line with the preview (Fable look, then build) |
