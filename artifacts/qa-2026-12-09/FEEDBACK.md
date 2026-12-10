# Notes, 2026-12-09 (Spencer, in chat, after the R2 stopwatch)

Every row stays open until it is built and visible on his save.

| # | Spencer's words | What we do | Lane | Status |
|---|---|---|---|---|
| 1 | "yeah" (build slice 5 with the stopwatch picks) | Slice 5 (R6): the pet screen closes 1.5 s after "First hello!", "Pet me!" as the Bear's card closes (the round toast waits), the untapped egg opens itself after about 8 s; Fable brief for a ~3 s first-session stork | Opus build, Fable stork | on the beta (84) v289, switch `onboard_handoff` off until tested |
| 2 | "have a set of rotating semi random but pregened pets that roam around / play/ nap/ etc when the server is less busy. if the server takes twelve people, if no one else is in the server there should be 11" | Visitor pets fill the empty player slots: pregenerated pets (species, colours, outfits, names) on a rotation, roaming, playing and napping; one leaves when a real player joins. Fable designs it; scoped against SOCIAL-DESIGN.md S5 "visiting pals" | Fable design, then Opus | on the beta (86) v295, deck feel 2 (switches `/alive deckjuice on`, `/alive deckfeel2 on`, `/alive asmr on` for the buzz); open until on his save |
| 3 | "we need a way to distinguish our pet, a cursor over it? idk" | A marker that says "yours" at a glance (Fable picks: cursor, ring, name tag, heart) | Fable design | on the beta (85) v291, G1 (switches `/alive mine|come|petcam on`); open until on his save |
| 4 | "we should somehow make the game more pet focused too, like maybe the pets should be bigger?" | Fable: the pet's size against the player and the world (the player is already 0.8 scale) and the camera; what "pet focused" means on screen | Fable design | on the beta (85) v291, G1 (switches `/alive mine|come|petcam on`); open until on his save |
| 5 | "come over to you?" | Pets come to the player (when called, when idle, when the player arrives) | Fable design | on the beta (85) v291, G1 (switches `/alive mine|come|petcam on`); open until on his save |
| 6 | "Change as they age?" | Visible growth stages over days | Fable design | design |
| 7 | "add some grow a garden esque gameplay things?" | Real-time growing in the garden (plant, wait, harvest) in our own way; ties to the nest and the tomorrow hook | Fable design | design |
| 8 | "we need more adorableness factor, random cute viral moments, etc" | A list of small, random, cute moments (clip-worthy), sized; ties to clip-moments-next | Fable design | design |
| 9 | "the merge game needs to feel insanely good too" | A feel pass on the merge deck: hits, merges, combos, sound, haptics; Fable critiques the current feel from captures | Fable design, then Opus | design |

## Spencer's answers to Fable's garden questions (2026-12-09, in chat)

| Q | Spencer's words | Decision |
|---|---|---|
| 1 Guests labelled? | "they dont need to be labelled, just show them, we know theyre not real bc theyre not with a player, have them roam aroubnd like chaos from sa2" | **No "guest" tag.** Guests just roam free: wander, play, nap, mingle, like a virtual-pet garden. Our own pets and look (genre feel, not a copy). Tapping one may still show its card. Overrides Fable's leaf-tag rule. |
| 2 11 guests, 6/3 on slow phones | "sure" | Yes |
| 3 Size 0.85 then 1.0 | "sure" | Yes: try `pet_scale` 0.85 first |
| 4 Grow but always babies | "yes" | Yes |
| 5 Sprout pot after slice 9 | "sure" | Yes |
| 6 Guests before the social slices | "tes" (yes) | Yes |
| 7 Odds 1/20, 1/200, +1 Star | "liek what?", then "we dont need theyre odds stated, theyre just cute visuals/additives" | **No stated odds.** The rare moments (golden fruit, golden guest, wishing star) are cute visual extras, not a feature to advertise; Fable's rates stay as tuning. |
| 8 Merge clip + vibration | "i will later" | Open, his to do |

