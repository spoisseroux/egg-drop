# Slices G2, M1, R1: plan (Fable's briefs + architect table)

Briefs: `FABLE-BRIEFS.md` (Fable, 2026-12-15). Audio: `AUDIO-NOTES.md` (three new synth sounds, not yet heard by a human or uploaded). Architect review 2026-12-15: all three GO WITH CHANGES; the tables below win over the briefs. All three wait for the V1 guests merge (they touch `Alive.lua`, `RoomView`, `PetInspect`, the init.server do-block).

## G2 Growing up (switch Alive `grow`)

Server `GrowState.lua` (the `grow` save field, per pet start day), ticked by DaysHost, `public.grow`; the stage rides the appearance token through `PetAppearance.public`. Client: the stage multiplier into `PetFactory.create` as an option; the card and Pets-page pips in their own modules.

| # | Required |
|---|---|
| 1 | `Alive.Defaults` gets `grow=false`, `moments=false` (a missing key resolves ON otherwise); beta/Studio defaults on (V1's pattern); FeatureFlags entries. |
| 2 | Shown stage = max(stage from the pet's day, `seen`); pet day >= 1 (DaysState can rebuild `n` lower). |
| 3 | A missing pet entry reads `from=1`; pets adopted while off skip Newborn (accepted). |
| 4 | `grow` only acts when Onboard `days` is on. |
| 5 | RoomView's rebuild check compares against world x stage, not `Factory.worldScale()` alone. |
| 6 | Under the puff: build the new visual off-screen, swap once PetAssetReadiness is ready; rebuild only when not held. |
| 7 | Park, dash and care poses scale by `worldScale/.72` (ParkPetPose, DashPose, PetAffection): pass the stage-free scale into them. |
| 8 | Recompute the token on a mid-session day tick; other players' copies rebuild with no puff. |
| 9 | Save field outside `valid`, bump `Hatching.Build`, cross-version spec against live ed2c349d. |

## M1 Cute moments batch 1 (switch Alive `moments`, `/moment <name>`)

| # | Required |
|---|---|
| 1 | Zoomies is a server GardenState action (`zoomies`, the `comeRun` pattern), decided by the server from events it already sees (a snack finished, a won deck round); server cooldown; lap points pass GardenKeepOut/IslandBounds. Helmet and butterfly: the client sends `GardenIntent{kind="moment"}`, accepted as a hold of at most 20 s; local movement within 1.5 studs, eased back. The rest are owner-only poses. |
| 2 | One module-owned Heartbeat that disconnects when idle; one reused fluff part; AliveBudget read at start (level 1: no particles or butterfly; level 2: face and sound only). Not wired through init.client. |
| 3 | Cut the FOV 70 -> 66 lean. Keep the share, cap and drop. |
| 4 | The Deck peeker is swapped for hiccup bubbles. |
| 5 | The helmet's tap card goes through PetInspect (after V1). |
| 6 | One analytics event `pet_moment` with a `name` field. |

## R1 Rare-hatch party, Glimmer, Photo (switches `rare_hatch_party`, `rack_glimmer`, `rare_hatch_share`)

Party: client-only on HatchAnnounceClient, gated by a workspace attribute, no wire change. Glimmer: an optional `view.glimmer` row in `Paint.view`; integer odds total = 500*100*W, Glimmer 100W, Sparkle 499W, each row 499*99*w; reachable only while W > 0.

| # | Required |
|---|---|
| 1 | `glimmer` and the switch state fold into `Rack.poolKey`; the switch is frozen once per request and the same value goes to the view and the roll. |
| 2 | Restricted (fixed) mode: Glimmer 0 units, no row; `tierOf` / `rarityOf` updated. |
| 3 | `Rack.Defaults.glimmer=false`, `Needs` = `colours`; in `/unlockall`, never live. Off until Spencer OKs 1 in 500. |
| 4 | `glimmer` in HatchAnnounce `Words`, `Said`, `Top`, `Colours`, `ChatColours`; every rarity switch treats unknown values as legendary. |
| 5 | The party's guest hops via `Room:visitors()` (V1); pets only change locally. |
| 6 | Photo: hide our own UI ourselves before the capture; every CaptureService call in pcall, close quietly on failure; Share gated on PolicyService where available (check the docs with get_best_practices / docs search before building); Save stays. |
| 7 | One analytics event `rare_photo` with an `action` field. |

### CaptureService, checked in the engine docs 2026-12-15

- Use `CaptureService:TakeScreenshotCaptureAsync(onReady, {UICaptureMode = Enum.UICaptureMode.None})`: UI is excluded by default (`UICaptureMode.None`), so our own UI does not need hiding (still hide nothing extra; keep pcall). `onReady(result, screenshotCapture)`: proceed only on `Enum.ScreenshotCaptureResult.Success`.
- Share: `CaptureService:PromptShareCapture(Content.fromObject(capture), launchData, onAccepted, onDenied)`: the native share sheet with an invite link; for users or devices not eligible for share sheets Roblox itself prompts a download instead, so no PolicyService gate of our own is needed. `launchData` stays empty (no referral reward; slice 7 already records referrals via join data).
- Save: `CaptureService:PromptSaveCapturesToGallery({capture}, cb)`.
- `CaptureBegan` / `CaptureEnded` exist if anything needs hiding later.
