# Plan: one entry per item, colour under the preview, NEW until tapped (beta 56)

Spencer, 2026-11-29 (before testing v191):
> there should be an entry for every color of toy / for example, it should just be shown in wardrobe as beanie / and then a subselection lets it choose the color if it has multiple colors, default to the only one if theres only one color / else the item is not unlocked in the wardrobe / same with toys it / lets make color seleciton intuitive? / maybe we select the color under the preview? or something
> if we had a new color, or new item / make sure it has the badge until we click it

## Today (v191, from code)

- **Wardrobe closet** (`rack` on): one card per base item (WearableCatalog.closetTab). The card's face is `closetFace` (worn colour, else base, else first owned), and the card reads that colour's full name ("Mint Pom Beanie"). An unowned base reads "Outfit Egg", with no lock. Swatches sit at the foot of the preview well, and only with 2+ owned colours.
- **Toys** (Companions > Toys, HueEggView "toys" via ToyPanel:layoutCards): one card per owned toy, and unowned toys are hidden. The swatch row sits under the cards, not the preview, and only with 2+ entries (Original + skins). The line still says "Toy Colour Egg", which `toydaily` folded away.
- **NEW:** HueEggView `newItems` is client-only, this session only, and fed only by the old `pending*Result` paths. Rack eggs (Outfit, Toy, Paint) feed nothing. No NEW in the Wardrobe or the ColourPanel cards. `rack.last.seen` is validated but never written.

## Changes

### A. One entry per item, colour picked under the preview

1. **WardrobeShop closet cards** always read the **base name** ("Beanie"). The face colour still follows `closetFace`.
2. **Unowned base card: locked.** It gets the lock mark (`Locked.mark`) and the soft "Outfit Egg" status. The pane still says "From the Outfit Egg" and offers to hatch one.
3. **Colour row under the preview, from 1 owned colour** (it was 2+):
   - Round swatches with the chosen colour's name under them ("Mint Pom").
   - With one colour, that swatch shows already chosen.
   - Tap = wear (the existing WardrobeSwatches queue).
   - Swatch size goes up for touch: 36 px, gap 10.
4. **Toys tab:**
   - Unowned toys show as locked cards ("Toy Egg").
   - Tapping a locked card selects it; the pane says "From the Toy Egg" with a button to the Toy Egg.
   - The toy swatch row moves from under the cards to **under the pet preview** in HueEggView, with the same colour-name label. It shows from 1 entry: Original counts, so every owned skinnable toy has a row.
   - The "More colours" line says "Toy Egg".
5. Colour tab (ColourPanel): already one card per colour (single pick, no mixing: Spencer's rule). There's no sub-selection, only the NEW badge (C).

### B. Saved "fresh" list (server)

- `rack.fresh`: an array of keys `"outfit:<itemId>"`, `"toy:<toyId>"`, `"toyskin:<skinId>"`, `"paint:<colourId>"`, `"mat:<id>"`, `"charm:<id>"`. It's capped at 48 (the oldest drop).
- It's pushed in `RackState.apply` when a grant adds a row the save didn't have. It's never pushed for a duplicate or a refund.
- The onboarding gifts (GiftEggs paths that grant outfits) push too.
- New action `rackSeen {keys}`, batched by the client (one send per 1 s at most, up to 16 keys). The server removes the keys and saves on the normal dirty path, not one DataStore write per tap.
- Validate: strings only, the known prefixes, and the cap. An older server drops the unknown field (cross-version: badges are lost, nothing else).
- It's published in the snapshot's `state.rack.fresh`.

### C. NEW badge until tapped (client)

- **Card NEW** (CustomizeCards sticker style): it shows while any fresh key under that card is unseen.
  - Wardrobe: the base or any of its colours.
  - Toys: the toy or any of its skins.
  - Colour and Shine: that colour or finish.
  - Charm: that charm.
- **Swatch dot:** a small gold dot on a fresh colour's swatch.
- **What clears it:**
  - Tapping a card clears the key of the face it shows: a new item with one colour clears on its first tap.
  - Tapping a swatch clears that colour.
  - A card whose new colour isn't its face keeps NEW until that swatch is tapped.
- **Seen locally at once.** The client hides the key the moment it's tapped (an optimistic set) and sends `rackSeen`. A key the server still lists after its answer stays hidden this session.
- **Roll-up dots** (no count):
  - the Dress up button;
  - the Outfit, Colour, Shine and Charm tabs;
  - the Wardrobe slot tab;
  - the Companions Toys row;
  - all from `rack.fresh`.
- Switches: the `rack` features gate each part (closet/toys/colours already switch). New Alive switch `freshbadge` turns the badges off (with it off, nothing shows and the server still records).

## Edge cases

| Case | Expected |
|---|---|
| Hatch a colour of a Beanie you own | Beanie card NEW, Outfit tab + Dress up dot; Beanie's new swatch has a dot; tap swatch clears all |
| Hatch a brand-new Beanie (one colour) | Card NEW; tap card clears |
| Duplicate / refund | no fresh key |
| 49 new things unseen | oldest drops, cap 48 |
| Rejoin before tapping | badge still there (saved) |
| Tap while offline / refused | stays hidden this session; returns next session |
| Toy you don't own | locked card, "From the Toy Egg" |
| Owned toy, original only | row with one swatch, chosen, "Original" |
| Unowned outfit base, gated row for sale | unchanged (sale card, level chip) |
| Old server loads save | drops `fresh`, no error |
| Welcome round, deck | untouched |

## Not this slice

- No mixing colours (Spencer's rule).
- No primary/secondary split (his call pending).
- No NEW on deck faceplates or balls.

## Tests

- Offline specs:
  - **RackFresh:** grant pushes once; duplicate none; cap; rackSeen removes; validate drops junk; prefixes.
  - **ClosetName:** the card name is the base.
  - **ToyLocked:** the list includes unowned toys, locked.
  - **Swatches:** layout at 36 px; one colour gives a row of 1.
  - **FreshRollup:** card / tab / button keys.
  - Updated specs: closet and swatchRow callers.
- Studio, on the beta place:
  - Hatch an Outfit Egg colour of an owned item: NEW on the card and the swatch, dots on the tab and the button; tap clears; rejoin keeps an untapped one.
  - Toys locked cards, the swatch under the preview.
  - Phone layout of the colour row.

## Revised after the architect review and Fable's look brief

| Original plan | Revised | Why |
|---|---|---|
| `rackSeen` saves on "the normal dirty path" | Tapped keys are kept in memory on the handle and hidden from `rackPublic` at once. They're written with the next real `transact`, the 20 s lease renew (`maintain`, no revision bump) and release. The merge is wrapped in a pcall. | There is no dirty path. Every `transact` is an UpdateAsync that bumps the revision, so a write per tap would starve egg saves and break Hue/material quotes and toy reservations (HatchProgress :659-735, :1207, :1288). |
| `rackSeen` throttle unspecified | Its own throttle; it never takes `nurseryBusy` or `board.lastHatchRequest`. | A badge tap must not make the next egg answer "Throttled". |
| `fresh` validated with the rack | Read separately and tolerantly (like `toy`), never in `RackState.read`'s broken rule. Unknown prefixes are kept. | A bad field would otherwise refuse every rack egg (RackBroken), and dropping unknown keys erases a later build's data after a rollback. |
| `outfit:<itemId>` | `outfit:<pet>:<itemId>` | Outfits are owned per pet, and ids repeat across pets. |
| Pushed per egg in `RackState.apply` and GiftEggs | One hook in `transact`: what the save owns before `pending.apply` vs after (beside `Lifetime.record`). Direct purchases (`wearable:`) and `starter` are skipped. | One point covers rack eggs, onboarding gifts, the old Toy Egg results, charms and the nest. |
| "An older server drops `fresh`" | Older servers keep it (rack is copied whole). | Read in RackState :220/:253. Cross-version spec added. |
| Replace HueEggView `newItems` | Merge: `newItems` stays for Hue jars/materials, `rack.fresh` adds the rest. | Those have no fresh prefix. |
| Card NEW hides while worn | NEW shows even while worn, until tapped. Wearing it on purpose (Wear, a swatch, "Use it!") clears it, inside the wear write it already makes. Every roll-up dot uses the same check as the card badge. | Gifts and new toys arrive already worn; otherwise a dot would show with nothing to tap. |
| Toy swatch row "under the pet preview" | Anchored to `chromeWell` (the portrait dock), under the well. | ToyPanel's own layout is hidden in that mode. |
| Locked toy cards | The focus list carries `locked`; `choose()` and the pane branch to "From the Toy Egg" + a Toy Egg button, never "Give to". The preview still shows the pet holding it (try before you hatch). | `choose()` doesn't check ownership; the pane would otherwise offer to give it. |
| Wardrobe row inside the well's foot | Under the well: well, 8 px, swatches (36 px, gap 10, 44 px hit), 4 px, colour name ("Mint Pom"). The chosen swatch gets an ink ring plus a check. One colour: a row of one, chosen. | Fable's brief. At 36 px plus a name it would cover the pet's feet on a phone. |
| NEW look | The CustomizeCards sticker with a 1 px ink stroke; a 10 px gold dot with an ink edge on a swatch; the same dot on tabs, the Toys row and Dress up (12 px). No counts, no pulse. | Fable's brief: shape and corner, not hue alone. |
