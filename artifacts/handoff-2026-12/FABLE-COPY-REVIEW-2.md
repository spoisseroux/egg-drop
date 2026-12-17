# Fable copy review 2: batch 2 and slice 10 strings (2026-12-17)

Fable. Reviewed every string added to `src/shared/UICopy.lua` in `a8b15313` (batch 2) and `0fb855fc` (slice 10), against `CHAO-GARDEN-DIRECTION.md`, `FABLE-BRIEFS-2.md` and the SLICE7-PLAN "Fable calls". Only string values in `UICopy.lua` changed; no keys, no other file, nothing committed, nothing checked in Studio. Lengths are character counts, not renders: the phone checks listed at the end still need a render pass.

## Changes made (`src/shared/UICopy.lua`)

| Key | Old | New | Why |
|---|---|---|---|
| `pot.none` | No seeds yet. Play a round on your Pocket Deck to find one. | No seeds yet. Your first Pocket Deck round each day has one. | The old line promised a seed for any round. Only the first finished round of a game day pays one, so a second round would pay nothing. 60 characters, the cap `PotServer.spec` pins. |
| `pot.seeds` | Seeds: {n}. How long shall it grow? | Seeds: {n}. How long should it grow? | "shall" is stiff for a kid and translates oddly. |
| `pot.foot` | It grows while you are away. It waits for you. | It grows while you're away. It waits for you. | Matches the voice of the rest ("They're", "It's"). |
| `pot.time.now` | now | a moment | It only fills `pot.growing`, which read "Berry · ripe in now". Now "ripe in a moment". |
| `pot.busy` | Not just now. Try again in a moment. | Try again in a moment. | The house line for every other busy refusal. 36 characters is cut off on the rail (see below); 22 fits. |
| `pal.busy` | Not just now. Try again in a moment. | Try again in a moment. | Same line, same reason. |
| `pot.close` | Not now | Close | It is the accessible label of the card's × button, which closes; "Not now" answers a question nobody asked. |
| `pal.back` | Welcome back | Bring back | It is a button under "{name} is in the garden". A greeting does not say what the tap does; "Bring back" pairs with "Bring along". 10 characters, cap 12. My own brief's word, changed on seeing it as a button. |

Everything else stands as written: `invite.eggLine`, all of `friendEgg`, `wish`, `golden`, the rest of `pot` and `pal`, `rareLook`, `levelTopup.say99`, `hatch3`. None says "connection", "streak", a rarity word for the golden guest, an odds figure on an extra, or anything about posting.

## Literals outside UICopy

| File:line | Text | Suggested |
|---|---|---|
| `src/shared/GuestCast.lua:67` | golden guest name `{"golden","biscuit"}` | `{"golden","waffle"}` (see the naming call) |
| `src/shared/StoreCatalog.lua:16-17` | name `Hatch x3`; blurb `Hatch three eggs in one go. Same eggs, same odds. Forever.` | Blurb: `Hatch three eggs in one go. Same eggs, same odds. Yours forever.` ("Forever." alone reads as a broken sentence.) Move to UICopy if the other passes' blurbs live there. |
| `src/client/CompanionsHub.lua:830, 843` | `Saving…` (843 is new in batch 2) | Fine as words. Same literal is hardcoded in about ten older views; one UICopy key would let it translate. Not urgent. |
| `src/shared/NameCatalog.lua:88-93, 96` | the twelve level 75/99 pieces and `Golden` | Fine; catalogue text, as every other piece. Confirm the localization export picks up the new rows. |
| `src/client/PotClient.lua:474`, rail icons `★` `•`, `src/client/WishClient.lua:132` `✨` | glyphs | Fine, nothing to translate. |

No sentence literals in `PotClient`, `PalChips`, `WishClient`, `HatchThree`, `GuestClient` or `HatchAnnounce`: all go through `UICopy.get`. The remaining new literals are `/command` replies and refusal codes, which only testers see.

## For Opus (code, not copy)

1. **Rail lines are cut off.** `NotificationRail` is 260 px wide at most and truncates unless the line passes `fit=true`. `InviteClient:226` passes it; `PotClient`'s `Ctrl:rail` (about line 237) and `WishClient:132` do not. That cuts `pot.ripe` with a two-piece name ("Snickerdoodle Marshmallow's golden fruit is ripe!", 49 characters) and `pot.none` when it is shown as a refused tap (60). Add `fit=true` to both.
2. **`pot.picked` can read "Berry! +0 ★"**, and the planting rows show `{stars} ★` even after the day's 8 Stars are paid. Both promise or announce Stars the build will not pay. Wanted: at the cap the row value shows the XP only, and the picked line drops the Stars half. That needs one new key each (`pot.valueXp` "+{xp} {stat}", `pot.pickedXp` "{fruit}!"); I did not add keys.
3. **Unused keys:** `pot.teach`, `pot.pick` (duplicate of `pot.prompt.pick`), `pal.header`, `pal.hold`, `pal.backDone`, `hatch3.summary`, `hatch3.wear`, `hatch3.done`. Either the piece is not built yet (the first-time teach line, the hold ring's label, the x3 summary card) or the key can go. Say which.
4. **Not built, from the briefs:** the golden fruit's chat line (`🍊 {player}'s pal grew a golden fruit!`, brief 5.5) and the Things to do row `Watch for the wishing star at night` (brief 1.3). No key exists for either.
5. `hatch3.title` builds a plural with `{egg}s`. Fine in English for the three eggs it covers; translators will need whole titles per egg if it ever matters.
6. `src/shared/Alive.lua:60` comment says "a golden Bunny"; the row in `GuestCast` is a Blip.

## Naming call 1: the golden guest

**Pick: Golden Waffle.** Alternates: **Golden Crumpet**, **Marmalade Sunday**.

- It has to be two `NameCatalog` pieces, and "Honey" and "Bun" do not exist. Waffle is honey-gold, funny in a kid's mouth, and known everywhere.
- Keeping "Golden" in its name makes the first-hello gift read as "it shared a piece of its own name", which is the point of the reveal card.
- "Biscuit" is a starter piece, so every player could wear "Golden Biscuit" the minute they meet it, and the guest stops being its own character. Waffle comes from the Names Egg.
- It reads as food and warmth, not as a rare drop or a thing to buy.
- "Marmalade Sunday" is the alternate if Spencer would rather the guest not carry the word at all.

The name is not a UICopy string. Opus: `src/shared/GuestCast.lua:67`, `name={"golden","biscuit"}` to `name={"golden","waffle"}` (both ids exist), and drop "FLAGGED for Fable" from the comment above it.

## Naming call 2: "Sprout"

**Keep "Sprout pot".** The garden is Sprout Hollow, so the pot sounds like it belongs there. The level 25 medal and name piece are also "Sprout", but a kid meets them as "Sprout medal" and a name, never as a pot, so they do not collide.

## Needs Spencer

1. The golden guest's name: Golden Waffle, or one of the alternates.
2. The brief (6.1) describes the golden guest as a Bunny; the build made it a Blip. Either is fine by me; say if you want the Bunny.
3. At the day's 8 pot Stars, should the pot rows and the picked line drop the Stars (item 2 above)? I say yes.
4. Render check at 600x360 with a 20-character player name and a two-piece pet name: `friendEgg.toast.inviter` (up to 69 characters over two rail lines, the tightest line in the set), `friendEgg.toast.invitee`, `pot.ripe`, the pot card's rim line, and `golden.chat` in chat. I could not render these.
