# Snack Attack coordination: answers from egg-drop (2026-12-02)

Source of truth: egg-drop repo, branch `fix/beta25-feedback`. Live v1207 was published from runtime `0b5e3c39` on this branch (`PLAY-BUILD.md:11`); `src/` is unchanged since then. Public Roblox web APIs were read on 2026-12-02. Read-only pass: no game code, place or Studio was touched.

Decisions (a) and the same-vs-new half of (b) are **Spencer's**. What's below is a recommendation, not a commitment.

---

## (a) Shared dependency (post-launch `pocket-universe-assets` submodule)

**Recommendation: yes, with conditions.** Egg-drop's runtime assets are already generated from source files and manifests by scripts (`scripts/build_bear_assets.py`, `scripts/build_bunny_assets.py`, `scripts/export_bear_attachments.py`), so a pinned submodule of those sources keeps both games in step without tying their releases together.

The conditions:
- Pin it to a commit. Egg-drop bumps it on purpose, never automatically.
- Source assets and data only: `.blend`/FBX, `*-export-manifest.json`, palette JSON and the style guide.
- No runtime Lua from it goes into egg-drop's Rojo build.
- Ids and colour ids are append-only, as egg-drop's saves already require (`src/shared/ColourCatalog.lua:5-7`).

Spencer to confirm.

## (b) Canonical species roster

Both lists below come from `src/shared/PetCatalog.lua`.

**Shipped and playable on live v1207: two species.**

| Display name (exact) | Account / save id | Rig id | How you get it | Evidence |
|---|---|---|---|---|
| **Bear** | `pip` | `bear` | Every player starts with it | `PetCatalog.lua:6`, `:67`; `PetRigDefinitions.lua:4-7`; `BearRigDefinition.lua:3` |
| **Bunny** | `blip` | `bunny` | Earned. Free on the 7th lifetime stamp, or adopted for a fixed 400 Stars (never random, never Robux). Favourite stat: Jump. | `PetCatalog.lua:33-36`; `EarnedPets.lua:19-25`; `FeatureFlags.lua:120` (`SecondPet=true`) |

The active set is exactly Bear plus any enabled earned pet (`PetCatalog.lua:65-73`). Pets do not come from eggs on today's Hatch eggs screen: the eggs hatch items.

**Defined but not released.** These are retired from the active set and kept only so old saves still load (`PetCatalog.lua:59-62`). Not available on live or beta:

| Name | Id | Notes |
|---|---|---|
| Ovelle | `puddle` | `PetCatalog.lua:7` |
| Tikket | `wick` | `PetCatalog.lua:8` |
| Nuum | `orbit` | `PetCatalog.lua:9` |
| Vezzi | `bloom_pip` | rare, `PetCatalog.lua:13` |
| Kiprik | `foxfire_wick` | rare, `PetCatalog.lua:15` |
| Nolli | `eclipse_orbit` | rare, `PetCatalog.lua:17` |
| Zivvi | (rig `zivvi_legacy`) | the pre-v1 look of `pip`, reference only (`PetRigDefinitions.lua:4-6`) |

Nothing is beta-only: the beta has the same Bear and Bunny.

Other creatures on live are not species:
- Garden Dash CPU racers are Bear and Bunny rigs in dealt colours (`src/shared/DashLook.lua:1-10`).
- Birds and butterflies are unnamed scenery.

Players name their own pets (Names Egg). "Bear" and "Bunny" are the species names.

**Snack Pack pals: same or new? (Spencer's call.)** Recommendation:
- Treat any Snack Pack pal that is a bear or a bunny as the **same** Bear and Bunny: same names, two-tone body, and the undyed white and grey look (`PetBaseColors.lua`).
- Make every other Snack Pack species **new**, with fresh ids.
- Never reuse the retired names or ids above. Egg-drop saves still hold those ids.

Heads-up: egg-drop already uses "snack" for items. The Stat Egg hatches Nibble, Snack and Feast, and onboarding has a "Snack gift" (`assets/localization/egg-drop-strings.csv:530-532`). A "Snack Pack" pal name could be confused with those.

## (c) Asset format standards

What exists is egg-drop-internal. There is no cross-game standard or versioned shared schema yet, beyond the rig JSON's `schema: 1`. The main spec is `PET-STYLE-GUIDE.md`.

**Scale and axes**
- In Blender, 1 unit = 1 stud at garden size. Front is −Y, up is +Z, left is −X, and the feet sit at z = 0 (`PET-STYLE-GUIDE.md:144`).
- FBX export settings: `axis_forward="-Z"`, `axis_up="Y"`, `global_scale=1.0`, `apply_unit_scale=True`, meshes only, `add_leaf_bones=False`, no animation, world transforms baked (`scripts/export_bear_attachments.py:7-8`, `:196-198`).
- Studio imports at 100× (MeshSize/100). The build script corrects for that.
- Blender (x, y, z) maps to the runtime definition as (x, z, −y) (`scripts/build_bear_assets.py:5`, `:10-14`; `PET-STYLE-GUIDE.md:379`).
- The runtime is front +Z, up +Y, paws at the origin (`BearRigDefinition.lua:1-3`). An imported template faces −Z and is turned by π once.
- Rendered size = authored × `nativeScaleFactor` 1.3889. The Bear is 1.475 studs authored and about 2.05 studs in the garden. The player avatar is drawn at 0.8 on beta and live (`src/shared/PlayerScale.lua:10`).

**Rig and topology**
- There is no skinned skeleton and no Bone instances. A pet is rigid mesh pieces, each on a "channel": `Root`, `Body`, `Head`, `HandL`, `HandR`, `FootL`, `FootR` (plus `Charm`). Animation is procedural per channel.
- Each anchor is an empty named `<Pet>__Anchor_<Name>`. Meshes are `<Pet>__<Role>`, parented to their anchor with an identity transform. Every mesh has custom properties `role`/`channel` (plus `slot` on wearables), one material and a UV map. Left and right parts are always separate meshes, and nothing uses negative scale (`PET-STYLE-GUIDE.md:142-156`, `:166-181`).
- Triangle budget: about 1,200–1,800 per pet, up to 3,000 for a long feature, with a hard cap of 4,000 (`:91`). A whole outfit adds at most about 800 (`:243`). One item is at most 600, and the export fails above that (`:311`).
- Body colour is exactly two colours, driven by the UV gradient: v = 0 is fully secondary and v ≥ 0.64 is fully primary. In Roblox, MeshPart `Color` is the primary and an Overlay SurfaceAppearance `Color` is the secondary (`:95-110`).

**Outfit attachment points**
- 46 anchors: HatCrown, HornL/R, HelixL/R, LobeL/R, EarL/R, EyeL/R, FaceBridge, EyeLine, Forehead, CheekL/R, Nose, Mouth, Head, Neck, Torso, Chest, Back, WingL/R, Tail, HandL/R, WristL/R, ClawL/R, FootL/R, AnkleL/R, ToeL/R, CharmFloat/Left/Right/Center, HandCatch, Ground.
- Each has a fixed position in Bear root-local studs and a kind: Surface (+Z out of the surface), Face (identity) or Swap (`PET-STYLE-GUIDE.md:185-216`).
- Slot keys: Hat, Horns, EarPiercing (one per side), Earring, Eyes, Eyewear, Mouth, Nose, Forehead, Cheek, Neck, Shirt (pieces Torso, SleeveL and SleeveR), Chest, Back, Tail, Claws, Wrist, Ankle, Charm, Aura (`BearRigDefinition` `slots`).
- Blocking rules hide items, never unequip them (`PET-STYLE-GUIDE.md:220-237`).
- Item meshes are named `<Slot>_<Variant>[_<Piece>]` (`:309`). Wearables are authored at Bear size, and other species fit them with one factor per channel (`fit.Head`, `fit.Body`; `:179`). The Bunny inherits the Bear's attachment tables (`PetRigDefinitions.lua:32-40`).
- No legs and no pants slot.

**Colour token vocabulary**
- Rig palette roles: `body`, `secondary`, `face`, `mouth`, `ivory`, `blush` (and `nose` on the Bunny). The undyed body is `#FFFFFF` with secondary `#A8A5AE` (`PetBaseColors.lua`).
- Paint colours: 55 append-only ids in `ColourRows.lua`, for example `watermelon`, `strawberry`, `cherry_pop`, `citrus`.
  - Families: Reds, Pinks, Oranges, Yellows, Greens, Teals, Blues, Purples, Browns, Neutrals, Pastels.
  - Shades: light, soft, medium, vivid, deep, special.
  - Tiers: common, rare, epic, sparkle.
- Finishes: matte, satin, gloss, jelly, glassy, glitter, pearl, velvet, metallic, frosted (`ColourCatalog.lua:38-47`).
- UI tokens:
  - `DeckPalette`: Ink, Paper, Backdrop, Tray, Shell, Rim, Panel, Primary, JellyBlue, Lime, Amber, Ember.
  - `Pico8`: the 16 standard colours.
  - Rarity pills: common `#9AA3B2`, uncommon `#5CC27A`, rare `#4F8DF5`, epic `#9B6BE8`, legendary/Sparkle `#F0B429` (`RackShop.lua:35`).

## (d) Ownership

From `games.roblox.com/v1/games?universeIds=10774758591`, read 2026-12-02: the creator is **User "keehar01", id 10716920546, `type: "User"`**. It is not a group. `users.roblox.com` confirms the account.

The upload manifests in the repo record `userId 10716920546` as the uploader (for example `artifacts/qa-2026-11-23-beta14/audio/asset-ids.json`). So egg-drop's mesh, image and audio asset ids belong to that personal account.

The beta universe 10777916361 is private: the public API returns "[TITLE UNAVAILABLE]", so its owner can't be confirmed from here. It is believed to be the same account.

What this means for sharing:
- If Snack Attack is owned by the same user account, the ids can be used directly.
- If it is owned by a group or another account, private assets (audio especially) need explicit permission grants to that experience, or a re-upload under the new owner.
- I did not verify Roblox's current permission rules here.
- Snack Attack's owner is unknown to this repo.

## (e) Licence inventory

The repo has no LICENSE or CREDITS file, and **no CC-BY material was found**.

Project rules require original art, with no AI-generated art or audio (`V3-SCOPE-2026-11-21.md:458`, `:481`, `:592`). The pets, wearables, world meshes and textures are made in-house by scripts or in Blender.

Third-party items:

| Item | Licence | Source | In shipped code? |
|---|---|---|---|
| Crickets Night 2 (9112764558), Crickets Canyon 2 (9112764023), Crickets And Cicadas 1 (9112762451, fallback). Pro Sound Effects recordings from the Roblox library. | Roblox Creator Store/library terms. Not CC; usable only inside Roblox. Credit requirement unconfirmed. | `src/client/AmbientAudio.lua:228-232`; `artifacts/qa-2026-11-23-beta12/QA-R2-LOOK.md:72` | Yes. Plays only at night with Alive life on. Whether it is on live depends on the Alive switches (unconfirmed). |
| Roblox built-in particle textures `rbxasset://textures/particles/sparkles_main.dds`, `smoke_main.dds` | Roblox engine content | e.g. `src/client/NestClient.lua:116`, `PetPoof.lua:10` | Yes |
| Fonts: Builder Sans, Fredoka One, Roboto Mono, Gotham, Nunito, Source Sans | Roblox built-in fonts, served by Roblox with no upload. Upstream: Fredoka One SIL OFL 1.1; Roboto Mono Apache 2.0 (unverified here). | `DeckKit.lua:112-154` | Yes |
| "Squeak toy sounds" by bart | CC0 1.0 | https://opengameart.org/content/squeak-toy-sounds (`assets/audio/sample-sources/opengameart-2026-11-14/provenance.json`) | **No.** Used only in the v3 music loops 73327108010209 and 108432047352639, replaced 2026-11-16 by Spencer's own tracks (`assets/audio/music/manifest.json`). Neither id is in `src/`. |
| "Bubble sound effects" by BMacZero | CC0 1.0 | https://opengameart.org/content/bubble-sound-effects | **No**, same as above |
| Kenney packs, Quaternius packs | CC0 | `TODO.md:692`; `ALIVE-BRIEF-2026-11-22.md:118-122`; `MUSIC-BRIEF.md:121-131` | **No.** Researched only, never imported or downloaded. |

Unconfirmed: the live place's cloud Workspace was not inspected (out of scope). Anything inserted there from Studio and not mirrored in the repo is not covered here.

## (f) Pixel font

**Egg-drop uses no pixel font.** The LCD/marquee text uses Roblox built-in fonts:
- **Roboto Mono Bold** for anything that ticks: counters, Stars, score. `Font.new("rbxasset://fonts/families/RobotoMono.json", Bold)` (`DeckKit.lua:113`, `:124-125`; `DeckArt.lua:9`).
- **Builder Sans** for words.
- **Fredoka One** for titles (`DeckKit.lua:117`).

The rule is "Builder Sans for words, Roboto Mono for anything that ticks" (`UI-DESIGN-SYSTEM.md:44`; `UI-SPEC-2026-11-12.md:105-106`).

There is no font asset id and nothing was uploaded. "Marquee" does not appear in the code.

If both games want one shared pixel font, that is a new joint decision. A Roblox built-in family would avoid any asset sharing.

## (g) Odds display: the exact on-screen text today (guardrail)

Shown on the Hatch eggs screen, on the egg's pane, **before** the buy button.

**Daily-rack eggs** (Outfit, Customization, Deck, Toy, Toy Colour):
- Heading on the left, upper-cased (`EggHatchView.lua:1673`): "TODAY'S PICKS", or "TODAY'S CUSTOMIZATIONS", "TODAY'S TOYS", "TODAY'S TOY COLOURS".
- Line on the right, case kept: "New picks every day" or "New colours every day" (`UICopy.lua:386`, `:411`, `:424`, `:427`, `:1009`).
- One row per pick: a colour dot, the item name, a rarity pill, then the percentage (`EggHatchView.lua:1706-1729`; `RackShop.lua:567-577`).
  - Pill words: **Common · Uncommon · Rare · Epic · Sparkle** (`UICopy.lua:393`).
  - An owned pick reads **"Yours"**. A toy colour you can't get yet reads **"Get toy"**.
- When a value was rounded, an extra row reads: **"Rounded, so the odds may not add up to exactly 100%."** (`UICopy.lua:52`)
- The button reads **"★ Hatch {price}"**, the price in Stars.
- The footer reads **"Give one a shake. The odds are on the label."** on desktop and **"The odds are on the label"** on phone.

**How percentages are written** (`OddsText.lua:1-82`):
- Whole percents, rounded by largest remainder so they sum to 100%.
- A tiny chance reads "<1%".
- No row reads 100% when there is more than one outcome.
- Equal shares read exact or 4 significant figures ("25%", "12.5%", "16.67%", "8.333%").

**Names Egg** (`RackShop.lua:230-260`; `UICopy.lua:714-718`, `:1003`):
- "1 name piece per egg".
- One row per rarity: "×{count}" with a pill and the chance of each piece. The screen-reader label is "{rarity}: {count} pieces, {each} each".
- Then "{count} pieces left to find" and "See every piece ›".
- Note: "Rarer pieces are less likely. Odds are for each piece."

**Players under paid-random-item restrictions** (`PolicyService.ArePaidRandomItemsRestricted`, `src/server/PaidRandomPolicy.lua`) never roll:
- They see "NEXT ITEM" and "Next: {item}" (`UICopy.lua:74`).
- On the Names Egg they see "Pieces come in a fixed order, shown before you buy." and "No surprises. Your next piece is shown above."

**After opening:**
- The reveal reads "{rarity} · {percent}" (`UICopy.lua:397`).
- A rare hatch is announced to the server as "✨ {player} hatched a RARE {item}! ({chance})" (EPIC and SPARKLE read the same way).

**Store listing:** "Every egg shows its odds before you hatch it."

**Robux** (`src/shared/StoreCatalog.lua`):
- Robux buys only Stars (5 products, 20–400 Stars) and two passes (2× Stars, Supporter).
- **No Robux-paid random item exists.** Eggs cost Stars only.
- Stars can be bought with Robux, so the eggs are treated as paid random items (`OddsText.lua:10-15`).
