# ICON-DIRECTION: a fuller icon (L)

Fable, 29 Nov 2026. Spencer: icon K "feels a bit empty"; add toys around it. Not rendered yet.
Built like K (`../store-listing/v3-handheld/build_v3.py`): our Studio cut-outs plus PIL shapes. No AI art, no text.
Style cues only (90s toy pages in general, nothing copied from a real ad): a starburst behind the hero, tilted
cut-outs with white sticker edges and hard shadows, a halftone corner, flat colour blocks.

Palette: sky `#3BA7FF`, lemon `#FFD84A`, bubblegum `#FF7EB6`, mint `#7FE0CF`, cherry `#E9574C`, white, `Stage.Ink`.

Every toy: 10 px white outline, 8 px ink shadow down-right, no blur. Coords on 1024.

## L1 "Toy crown" (my pick)
K's Bear, egg and deck at 0.88, moved down 40. A 16-point lemon starburst behind, centre 512, 480, radii 440 / 370,
with a sky disc (radius 300) inside it so the white face keeps its edge.
Toys on an arc (centre 512, 560, radius 430):
- Squeaky Carrot 140, 345, turned -24°, 190 tall
- Ball 297, 188, 170
- Wobble Top 512, 130, turned 8°, 200
- Bone 727, 188, turned 18°, 190 wide
- the egg's cap 884, 345 (it joins the arc)
- Sparkler 110, 600, turned -20°, behind the deck's corner

Halftone dots fade out of the bottom-right corner. K's bubbles and sparkles go.

## L2 "Toy burst"
Bear and egg larger (head 520 wide), deck cropped by the foot. Diagonal block: sky above, bubblegum below right.
Eight cut-outs around the starburst, four bleeding off the edges; the Pocket Deck toy at 860, 720.

## L3 "Sticker shelf"
Lemon band y 0 to 330, halftone, scalloped edge; five toys in a row, turned ±12°. Sky below, K's hero at 0.8.
Strongest colour block, but it reads as a shop shelf.

## At size
- 150 px: L1 is a white face on a blue disc in a yellow star, four colour spots crowning it. The head stays 45%
  of the width or more.
- 50 px: the toys become colour confetti; white outlines keep them off the blue. If the face drops under 20 px,
  cut to three toys.
- Build `icons-KL.png` at 512 / 150 / 50 before choosing.
