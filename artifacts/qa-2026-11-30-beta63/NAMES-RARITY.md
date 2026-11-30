# Names Egg rarities (beta 63 row 8)

Spencer: "repeats with no refunds" / "and rarities for names too".

Every Names Egg piece has a rarity. The tiers and weights are the daily eggs' own (`DailyRack.Weights`): common 18, uncommon 12, rare 6, epic 2. The egg rolls by those weights over all 40 pieces, including ones you already have. A repeat costs the 8 Stars and gives nothing back.

## The odds

The 40 pieces split 18 / 10 / 8 / 4, so the weights add up to exactly 500. That makes every chance exact to one decimal, and the 40 chances add up to exactly 100% with no "rounded" note:

| Rarity | Pieces | Each piece | The tier in total |
|---|---|---|---|
| Common | 18 | 3.6% | 64.8% |
| Uncommon | 10 | 2.4% | 24% |
| Rare | 8 | 1.2% | 9.6% |
| Epic | 4 | 0.4% | 1.6% |

The brief asked for roughly 20 / 10 / 7 / 3. That split gives a total of 528, which makes the odds 3.409%, 2.273%, 1.136% and 0.3788%. Those are four-significant-digit figures that need a "may not add up" note. Moving two commons up (one to rare, one to epic) makes every figure clean.

## The list

To change a tier, edit `rarity=` on that piece in `src/shared/NameCatalog.lua`, update this file and `scripts/Beta63Names.spec.lua` (its `Tiers` table), and bump `NameCatalog.PoolVersion`. Any split still works. If the total is no longer 500, the odds just show more digits.

### Epic (4)

- **Thunderbun**: the best mash-up in the egg. A thundercloud that is also a bunny is the one name kids will want to show off.
- **Afterparty**: the funniest thing to call a tiny pet. It sounds like the pet has had a big night.
- **Sidequest**: a gamer word. It makes the pet sound like a little adventure of its own, and it is the piece a player brags about.
- **Snickerdoodle**: the longest and silliest word in the egg. The name tag already shrinks to fit it, so it reads as the special one.

### Rare (8)

- **Mooncrumb**: a made-up, dreamy word, unlike anything else in the list.
- **Bureau**: an absurdly formal name for a baby pet ("this is Bureau").
- **Somewhat**: a deadpan joke name. It is funny because it says nothing.
- **Almost**: the same deadpan joke ("Almost Sprout").
- **Gazebo**: a garden building as a pet name. It is silly and fits the garden.
- **Overture**: a grand, theatrical word for a small pet.
- **Moonboots**: a funny picture (a pet in moon boots) and a cosmic pair with Mooncrumb.
- **Stardust**: the most magical word in the egg, and the sparkle piece.

### Uncommon (10)

These have a bit more character than the plain cosy words: Rumpus, Hiccup, Encore, Detour, Keepsake, Marshmallow, Pocketful, Lantern, Marmalade, Velvet.

### Common (18)

Plain, cosy food and garden words: Teacup, Noodle, Crumpet, Waffle, Dumpling, Apricot, Pickle, Pudding, Bramble, Maple, Clover, Pebble, Tumble, Peapod, Splash, Pretzel, Sunday, Mittens.

## Where it shows

- **Hatch eggs, the Names pane.** There is one row per tier: its rarity pill (the Customization picks' colours), "×18" and each piece's chance, then the pieces left and "See every piece ›".
- **The every-piece sheet.** Each tile shows its rarity pill and its own chance under the name, common first and epic last.
- **The naming screen's egg card.** Each piece's row has its pill and its chance.
- **The reveal.**
  - The tag reads "RARE NAME PIECE".
  - The chip reads "Rare · 1.2%", like the Outfit Egg's reveal.
  - The stage plays at its tier, with epic playing as Rare like the Outfit Egg's epic picks.
  - A repeat says "Already yours!" with no Stars.
- **The "?" card.** It says the pieces come in four rarities and that you can get one you have. The pieces left move to the card's pill.

Restricted players (PaidRandomPolicy) still get the fixed next-unowned order with no odds. Their sheet tiles show the pill without a chance, and their reveal chip shows the rarity alone.

With every piece owned, the egg rests ("All name pieces collected", no charge) in both modes. Without a refund, selling it then would be 8 Stars for a certain repeat.
