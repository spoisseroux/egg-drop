# Live release plan: the beta build to live (2026-11-30)

Spencer asked: "lets ship this version and begin ads again".

Today the two places run different builds:
- **Live** (place 96451847774961) runs `hotfix/v1203`, the Nov 25 line.
- **Beta** (place 107705084891479) runs `fix/beta25-feedback`, which is 128 source files ahead.

## What makes this different from a normal update

Every new feature since Nov 25 is gated to the beta place: the beta place id is hard-coded in about 22 modules. Publishing this build to live unchanged would ship the code with almost everything switched off.

Live is also published from `launch.project.json`, which leaves out the world packs these features need: WorldBeta, WorldFinish, AeroKit, AeroTrunks, GroveKit, EggMachine and NestLandmark.

## Proposed approach

1. **One place list.** Add `Shared.Places` listing both place ids, and point every beta gate at `Places.on()`. That is one reviewed change rather than 22 edits. Dev-only commands stay beta and Studio only: `/stars`, the 1,000 Star grant, `/freshsave` and the owner chat commands.
2. **Live project file.** Add the world packs to `launch.project.json` (or publish from `default.project.json` and strip ZZSpecs by hand).
3. **Switches.** Leave every ConfigService switch at its code default. A missing key means on, except `windbed`, `look_daily`, `garden_hour`, `garden_tier` and `welcome_client_sim`. Any of them can be turned off live without a publish.
4. **Existing live players.** Make sure the new tutorial doesn't restart for players who already have saves. They should graduate on load the same way old saves do on the beta, with a spec that covers it.
5. **Rollback.** Confirm the v1203 code keeps unknown save fields (`rack`, `teachMask`, `deckJuice`…) so a rollback can't lose data. If it doesn't, set up a tested rollback path first.
6. **Process.**
   - Architect review of steps 1 to 5, then a code review.
   - A Studio pass on a fresh save AND on a copy of an existing live-style save.
   - Translation sync.
   - A clean session on the live place: download the dev copy, close every window, restore the live version, then Rojo from this commit.
   - Hash check, publish, and restart the servers.

## Decisions for Spencer

| Item | Recommendation |
|---|---|
| Ship everything that's on the beta (Alive look, Aero world, new onboarding, daily egg racks, Customization/Names/Deck Eggs, This Week, Garden Dash, Play Den and upper tier, Finds) | Yes, as tested on the beta |
| Garden Dash Stars (2 to finish, plus 3/2/1 for 1st/2nd/3rd, 5 races a day) | On |
| Daily egg prices and odds (still marked [PLACEHOLDER] in code; the odds are shown in game) | Ship at today's beta values, then tune from data |
| WelcomeClientSim (the client runs the welcome round) | On for testers first, as on the beta |
| Player scale 0.8 | On (tested on the beta, phone) |

## Store page (after the publish, drafts for Spencer's OK)

- **Description:** rewrite for this version (the handheld, hatch eggs, dress up, Garden Dash).
- **Thumbnails:** new captures from this version, for both the carousel and the Home set.
- **Icon:** done (M2a is live).

## Ads (after the publish and a day of stability, with Spencer's go on the exact campaign)

- **Budget:** $5/day for about 7 days ($35).
- **Read:** plays per impression and click-through; afterwards, D1 retention and the onboarding funnel.
- **Creatives:** refresh them to show this version (deck, hatch, dress up). Drafts for his OK first.
