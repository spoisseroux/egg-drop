# Slice 4 look brief: card, camera cut, Favourite line

Fable, 2026-12-08. For Opus (SLICE4-PLAN.md 3 and 4). Sizes: px at 750x381 phone / desktop.

## 1. Bonus Egg card (before the tuck)

Not the HowItWorks set frame (too heavy) nor the full InfoCard (632x311 hides the garden): a compact variant of
InfoCard's glass card, hosted through `HowItWorks.openInfo` (keys, cursor and modal checks come free).

- **Size:** 420x168 / 500x208, centred, top never under 52. Radius 16 / 20, 2 px ink stroke `#15143A`. Half-strength shade.
- **Left:** hero window 132x136 / 168x168, the sleepy nest egg (hero `nest`, grass).
- **Right:** title FredokaOne 24 / 30, `#FFFFFF`. Line BuilderSans Medium 15 / 17, `#DCE5FF`, two lines at most. No pill, facts or "More".
- **Button:** bottom right, green key `#43DB5F`, ink text, 148x44 / 180x48, FredokaOne 16 / 18, ledge 6.
- **Close X: yes.** 32 drawn in a 44 hit / 40, inset 12, cream `#FFF4DC`. B / Backspace close. A tap outside does
  **not** close this card.
- **Motion:** pop .92 to 1, Back Out, .22 s; out .12 s. Reduced Motion: none.

Copy (`onb4.card`): title `A second egg!`, line `It hatches while you're away.`, button `Tuck it in`.

## 2. Camera cut to the nest

- **Framing:** 9 studs from the nest centre, on its front (the sign's side), 20 degrees above level, swung 15 degrees
  away from the sign. Look at the centre + 1.2 studs. FOV 50.
- **In:** .45 s Quad Out from the current CFrame and FOV, as the card pops out. **Hold:** 1.6 s. **Out:** .5 s Quad
  InOut to the saved CFrame and FOV, then Custom.
- **Reduced Motion:** cut in, hold 1.6 s, cut back. No tween, no FOV change.

## 3. Favourite step

A small plate, not a rail toast (the rail caps at 260 px).

- **Plate:** bottom centre, 24 above the safe area. 360x48 / 440x56, radius 14, panel fill, 2 px ink stroke. Heart
  icon 22 / 26, `#FF5A4D`, left. Text BuilderSans Medium 15 / 17, `#FFFFFF`, one line.
- **Timing:** 1.5 s after the tuck toast, rise 8 px and fade in .24 s; **1.8 s** to read; then Roblox's prompt. The
  plate fades (.16 s) when the prompt returns or errors. Reduced Motion: fades only.
- No button, reward or second ask. The same for every age.

Copy (`onb4.fav`): `Favourite the game to find your egg again.`

## Copy flags for Spencer

1. "tomorrow" became "again": the egg naps `{hours}` hours, and `InfoCards.Pressure` bans "tomorrow".
2. So keep the existing `onbLead.toast` ("Sweet dreams! It hatches in {hours} h."), not the plan's "Come back tomorrow
   to hatch it."
