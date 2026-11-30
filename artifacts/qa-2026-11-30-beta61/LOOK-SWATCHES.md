# LOOK: many-colour swatches (row 11) — Fable, 2026-11-30

Today: one row, 36 px swatches, 10 px gap, sideways scroll with no bar. Past about 6 colours on a phone the rest are hidden with no hint.

## Pick: wrap to two rows, then a "+N" chip that opens a colour sheet

Not a vertical scroll inside the row: a scroller nested in the Customize panel fights the panel's own scroll and eats the well.

| Colours | Phone (row about 300 px, fits 6) | Desktop (row about 460 px, fits 10) |
|---|---|---|
| 1 | one swatch, centred, chosen | same |
| 5 | one row, centred | same |
| 12 | two rows of 6 | two rows (10 + 2), left-aligned |
| 30 | row 1: 6; row 2: 5 + chip "+19" | row 1: 10; row 2: 9 + chip "+11" |

Sizes
- Swatch 36, gap 10, row gap 10, hit 44 (unchanged). Two rows = 82 px plus the name line.
- Two rows at most. The well gives up 46 px for row 2, never more.
- Chip: 36 px circle, cream fill, 1.5 px ink edge, "+19" in Strong 12. Last slot of row 2.
- Order: chosen first, then fresh (NEW dot), owned, locked last. The chosen colour always shows in the rows.

Colour sheet (the chip)
- Phone: bottom sheet, 60% of the height at most. Desktop: a 360 px popover above the row.
- Title: the item's name and "30 colours".
- Grid: 44 px swatches, 12 px gap, 5 columns phone / 7 desktop; vertical scroll with a visible 4 px bar.
- Past 20 colours: grouped by family (`ColourCatalog.Families`) with 12 px labels.
- Tap previews on the pet and updates the name; the sheet stays open. "Done" (44 px high) or a tap outside closes it.
- Locked: the lock mark; a tap shows its gate line.
- Opens scrolled to the chosen swatch.

Accessibility
- Chip label: "19 more colours".
- Gamepad: the chip is selectable; the sheet holds focus.
- Reduced Motion: the sheet fades 150 ms, no slide.

Caveat: row widths are estimates. Take "fits N" from `Row.layout` at the real width.
