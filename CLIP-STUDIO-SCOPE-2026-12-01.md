# Clip Studio: tooling to shoot short vertical clips in Studio

**Status: scope for approval, 2026-12-01. Nothing here is built.** No game code, save format, place or published build was changed. One probe ran: a 13 s test recording in the beta place in Studio Play (section 1.1). Numbers marked **[P]** are placeholders. Every measured number says so.

Spencer, 2026-12-01: *"scope out building tooling in studio that lets us take really good clips to upload to TikTok and whatever for engagement?? Don't build it yet but do deep scoping."*

**Two halves:**
- **Creative (Fable):** [`artifacts/clip-studio-scope-2026-12-01/CREATIVE.md`](artifacts/clip-studio-scope-2026-12-01/CREATIVE.md). It has the format rules, seven series, a 48-clip shot catalogue, the camera vocabulary, edit templates, audio direction, honesty rules, and the capability checklist this tool is designed against (section 8 there, M1–M17, S1–S11, N1–N7).
- **Engineering (this file):** how the tool works and what it costs.

Read for this pass:
- `CREATIVE.md`;
- `artifacts/store-listing/VIDEO-SHOTLIST.md` (the old trailer plan and the Roblox video rules);
- `scripts/RevealCaptureFixture.lua`;
- `src/server/RoundRecorder.lua`, `src/shared/BoardRoundSim.lua`, `src/server/TestUnlock.lua`, `src/shared/FeatureFlags.lua`;
- `scripts/launch/strip_test_content.lua`.

**Revision 1 (Spencer, 2026-12-01):** *"we already have supoclip and postiz on the homelab, we just need a way to get clips agentically? look if theres anything that exists already?"*

The edit and posting half already exists in the `clipping` repo: SupoClip lanes, the promo bridge, then Postiz drafts (`docs/promo-bridge.md`, decided 2026-11-25). So this tool shrinks to **getting good footage out of the game**. What already exists, checked 2026-12-01:

| Need | Exists? | Use it |
|---|---|---|
| Edit, captions, vertical render | **Yes, ours:** SupoClip (talky) and the Chopify gaming path in `clipping` | `clipcut.py` (section 8) is **dropped**. Takes go to the promo inbox. |
| Scheduling and posting | **Yes, ours:** the promo bridge, then Postiz (TikTok inbox drafts, YouTube private) | Unchanged. Approving on the review page schedules. |
| Agent controls OBS | **Yes, off the shelf:** several MCP servers wrap obs-websocket (record, replay buffer, scenes). One of them, e.g. `obs-studio-mcp`, replaces the planned OBS half of `clipctl.py`. | Install and pin one (they're community projects, so check before trusting) |
| Agent drives the game | **Yes:** Roblox Studio MCP (`execute_luau`, play, `screen_capture`) | The director's API is called through it |
| Replay a round with a new camera | **Yes, ours:** `RoundRecorder` + `BoardRoundSim` | Better fit than the community Roblox replay modules (they replay into a ViewportFrame, not the real deck renderer) |
| **Picking the moments in silent gameplay** | **No.** The clipping repo's own test: the shared selector found **zero** moments in 30 s of gameplay, and SupoClip selects from transcripts. Open-source auto-clippers (kill/explosion detectors, audio energy) are built for shooters. | **This is the real gap, and the game can fill it.** The director knows the exact tick of every merge, chain, hatch and trick, so takes come out pre-cut, with a `markers.json`. The renderer needs no AI selection. |
| A director in the game: camera, HUD, pal poses, looks, staged fixtures | **No.** Nothing off the shelf does this for our game | Still to build (sections 4–7) |

New output contract: each take lands in the promo inbox (`C:\Users\skunk\Videos\promo-inbox\pocket-pals\`, or the homelab inbox) as `<take>.mp4` + `<take>.markers.json` (series, suggested in/out points, event times, caption idea, staged flags). The clipping side gets a small change: when markers exist, use them instead of running selection.

Also found:
- The clipping repo's Pocket Pals brief (`promo/products/pocket-pals.json`) still says **"Pocket Pals: Pet Garden"**. The game has been **Hatch a Handheld Pal** since 2026-11-25.
- `promo-bridge.md` says the `[pocket-pals]` lane has **no accounts connected yet**.

Both need fixing before anything posts.

---

## 0. The answer in one place

| Question | Answer |
|---|---|
| What is it? | **Clip Studio**: a Studio-only director in the game, plus two capture paths and an offline edit pipeline. The operator picks a shot ("clip 11"), and the tool sets the camera, HUD, look, pal and fixture, records, and writes the file with a take log beside it. |
| The big lever | **The deck round can already be replayed exactly.** `BoardRoundSim` rebuilds a round from (spec, inputs), and a Studio-only `RoundRecorder` already logs both. A great chain played once can be re-shot under any camera, plate, ball theme or speed, with real physics and no faking. Fable's top asks (M4, M5, M7, M8) rest on this. |
| Smooth 60 fps | **The capture built into Studio MCP isn't good enough for posting.** Measured: about 10 fps, landscape 2096×848, 67 dropped frames in 13.6 s. It does record audio. It's fine for previews and critique. Final clips use **OBS** (installed, with its websocket plugin), driven by a script, **or a frame-stepped render** for deterministic scenes (section 3). |
| 9:16 at 1080×1920 | Your monitor is 2560×1440, so a 9:16 crop of full-screen Studio is about 765×1360 and has to be scaled up 1.4×, which goes soft. **Recommended: rotate the monitor to portrait for capture sessions** (1440×2560), so the clip is scaled *down* to 1080×1920 and stays crisp (section 5). |
| Never on live | It's built the way `/unlockall` and `RoundRecorder` are: it exists only when `RunService:IsStudio()`, its folders are on the launch strip list, and it never writes a save (section 9). |
| Cost | Five slices. **Slice 0 (probes, S)** and **slice 1 (director + OBS + edit pipeline, M)** give the first ~12 clips (Garden diary, Meet the pals, Fit check). **Slice 2 (deck replay director, M–L)** unlocks the Chain of the day series. Slices 3–4 cover hatches, staging and batch runs. Roughly 1.5–2.5 weeks of agent time in total [P]. |
| Costs no money | OBS, ffmpeg (installed), Python and the Fredoka font (open licence) are free. Nothing posts anywhere: posting stays in Spencer's hands. |

---

## 1. What exists today

### 1.1 Probe: Studio MCP `video_capture` (measured 2026-12-01, beta place, Studio Play)

| Measured | Value |
|---|---|
| Output | H.264 MP4 + AAC audio, with a manifest and per-frame timestamps |
| Resolution | 2096×848, the Studio viewport, landscape |
| Frame rate | **137 frames in 13.6 s ≈ 10 fps** effective (nominal 15), **67 dropped frames** reported |
| Camera scripting during capture | Works: a Scriptable-camera orbit from `execute_luau` recorded fine |
| Fresh Studio save | Opens straight into the Welcome round with the deck covering the screen (`artifacts/clip-studio-scope-2026-12-01/probe/mcp-capture-frame.jpg`), so every session needs a known save fixture first |

**Verdict:** use it for previews, motion critique (Fable reviewing a take) and the take log. Don't use it for posted clips.

### 1.2 Pieces to reuse

| Piece | What it gives the tool | Where |
|---|---|---|
| **Round replay** | A round is reproducible from (spec, inputs). Inputs are `{n, tick, kind, …}`. `snapshot`/`restore`/`hash`. The client-run deck (`DeckClientSim`) is on. | `shared/BoardRoundSim.lua` |
| **Round recorder** | Studio only. Logs each live round's spec, its tick-stamped inputs and what came out (merges, chain, score). `EggDropRoundRecorder:Invoke("take")`. A parity spec already replays the logs. | `server/RoundRecorder.lua`, `scripts/BoardRoundParity.spec.lua` |
| **Reveal fixture** | Runs the *real* hatch and reveal modules on synthetic results with **hand-stepped clocks**, so a frame can be captured at an exact time. | `scripts/RevealCaptureFixture.lua` |
| **Test unlocks** | `/unlockall` on beta and Studio, gated by `IsStudio` or the beta place id. | `server/TestUnlock.lua` |
| **Studio test grants** | `EggDropStoreTestGrant` funds wardrobe shots without Robux. | `VIDEO-SHOTLIST.md` |
| **Camera precedents** | Greeting shot, pet focus frame, dash camera, camera clamp (all with specs). | `PetGreetingShot`, `PetFocusFrame`, `DashCamera` |
| **Garden hour** | Named times of day. | `shared/GardenHour.lua`, `client/HollowClock.lua` |
| **Launch strip** | Removes test content before a live publish; Studio-only hooks are noted as needing nothing. | `scripts/launch/strip_test_content.lua` |
| **Local tools** | ffmpeg/ffprobe (WinGet), OBS Studio with the obs-websocket plugin, Python, an RTX 5070 (NVENC). `obsws-python` is not installed yet (a free pip install). | this PC |

---

## 2. Architecture

```
 Operator (Spencer, Fable, or Claude via MCP)
      │  "shoot clip 11"            shots.json (Fable's catalogue as data)
      ▼
 ┌──────────── Studio (Play) ────────────┐        ┌────────── PC ──────────┐
 │ ClipDirector (client)   ClipHost (server)│      │ clipctl.py              │
 │  camera rig, HUD modes,  pal freeze/pose, │◄────►│  runs a shot: setup →   │
 │  looks, safe frame,      spawned pals,    │ MCP  │  OBS record → cue →     │
 │  replay player, cues     fixtures, hatch  │      │  stop → take log        │
 └──────────────────────────────────────────┘      │ OBS (60 fps NVENC)      │
                                                    │ clipcut.py (ffmpeg):    │
                                                    │  crop, captions, loudness,│
                                                    │  templates, variants    │
                                                    └─────────────────────────┘
```

- **In-game (Studio only):**
  - `ClipDirector` on the client: camera, HUD, look, replay playback, safe-frame overlay.
  - `ClipHost` on the server: pal AI freeze and pose, spawned friend pals, fixtures, staged hatch requests.
  - Both are created only when `RunService:IsStudio()`, as `RoundRecorder` is.
- **On the PC:**
  - `scripts/clips/clipctl.py` sequences a shot. It runs Studio through the MCP tools when Claude operates it, or through a small Studio plugin toolbar when Spencer does (section 4.1). It drives OBS through obs-websocket.
  - `scripts/clips/clipcut.py` does the edit with ffmpeg.
- **Data:**
  - `artifacts/clips/shots.json`: Fable's catalogue as data (series, camera move, subject, HUD mode, look, fixture, length, caption, honesty flags).
  - Takes go to `artifacts/clips/takes/<date>/` as video plus `take.json`. Large videos stay out of git (gitignore). Only take logs, contact sheets and chosen finals [P] are committed.

---

## 3. Capture paths

| Path | Use for | Quality | Speed | Audio |
|---|---|---|---|---|
| **A. OBS, live** (primary) | Anything live: the garden, pals, parks, menus, Dash, petting | 60 fps NVENC, crisp if the viewport is big enough (section 5) | Real time | Game audio through Windows (WASAPI app capture of Studio), music muted by the director |
| **B. Frame-stepped render** | Deterministic scenes: deck replays, hatch and reveal stages, pop frames (M7), true slow motion | Perfect: no dropped frames at any speed | Slow. Each frame is one `screen_capture`; measure in slice 0 [P: about 0.5–1.5 s a frame, so a 10 s clip at 60 fps takes 5–15 min] | Rebuilt in post from the event timeline (section 6.4), sample-accurate |
| **C. MCP `video_capture`** | Previews, Fable critique, quick checks | about 10 fps, landscape (measured) | Real time | Yes |
| D. Roblox player recorder | Real two-account moments (duo play date) if spawned pals aren't enough | 1080p, player client | Real time | Yes |

Path B is the quality trick. Clips 3, 7, 13 and 46 need slow motion, and Roblox can't slow its own renderer. A replay stepped 1/240 s of game time per captured frame plays back at 0.25× and is perfectly smooth. Slice 0 must confirm that `screen_capture` works in a Play client and returns the full viewport; its description says "edit-time screen", so that is the first thing to test.

---

## 4. Clip Mode features, mapped to Fable's checklist

### 4.1 Two ways to drive it

- **Claude or Fable via MCP:** `execute_luau` calls `ClipDirector.shoot("c11")` and `clipctl.py` handles OBS. Claude can run a whole batch while Spencer is away.
- **Spencer by hand:** a **Studio plugin toolbar** (a local plugin file, not published) with a shot dropdown, Setup, Record, Restore, and toggles for the safe frame, HUD mode and time of day. No Luau needed (Fable's "non-technical operator"). The plugin talks to the same `ClipDirector` through a `BindableFunction` in Studio Play.

### 4.2 Must (M1–M17)

| # | Capability | How | Size |
|---|---|---|---|
| M1 | 9:16 framing + safe overlay | The camera's aspect comes from the viewport, so 9:16 means a 9:16 viewport (section 5). The overlay (safe box, thirds) is a ScreenGui that the director hides on Record and that OBS's crop also leaves out. | S |
| M2 | Named camera moves | A Scriptable-camera rig: keyframes `{t, cframe, fov}` with easing. Subjects resolve to attachments (pal head, deck screen, machine mouth). The ten moves in CREATIVE §3 become templates with parameters. Fixed `RenderStepped` sampling of a pure curve, so a re-run is identical. | M |
| M3 | HUD modes | Toggle ScreenGuis by name (a list per mode: all, none, deck only, reveal card only), `StarterGui:SetCoreGuiEnabled(All,false)`, nameplates off (`Humanoid.DisplayDistanceType`), prompts off (`ProximityPromptService.Enabled`). | S |
| M4 | Record and replay a round | Already recorded by `RoundRecorder`. New **ReplayPlayer**: feeds a stored (spec, inputs) into the client deck's round host with the camera free. It plays through the real deck renderer, not a copy. | M (section 6) |
| M5 | Slow motion and speed | The replay driver owns `Config.Pace` (simulation seconds per real second), so 0.25×–4× is just pace. Live (path A) works for ≥1×. Below 1× uses path B. Sound follows through the event timeline. | S (after M4) |
| M6 | Board set-ups | Save a board mid-round (`RoundSim.snapshot`), then start a round from that snapshot. "A chain of N" is a snapshot library made from real rounds where one more real drop sets it off. The drop is real. | M |
| M7 | Capture the pop frame | Path B: step to the merge tick taken from the recorder's merge log, then capture frames around it. | S (with path B) |
| M8 | Deck look on cue | Set plate, ball theme and background on the renderer only (a director override, never `PlayerProgress`), mid-take. | S |
| M9 | Pal look on cue | Server `ClipHost` applies appearance to the live pal model through the same appearance path the wardrobe preview uses, with no save write. It must not reset pose or the camera. | M |
| M10 | Freeze and pose | `ClipHost` pauses that pal's garden activity (a Studio-only override on the activity loop), sets its heading and holds a named face. Release restores it. | M |
| M11 | Behaviour on cue | Calls the existing trick, idle-beat, pet-reaction and park-ride entry points directly (Studio only). The list follows what exists today. | M |
| M12 | Time-of-day presets | Set `GardenHour` / `ClockTime`. **Flag:** `FeatureFlags.DayNight` reads `false` in source. If players don't see night, Night and Dusk-blend clips break the honesty rule (section 10). | S |
| M13 | Queue a hatch | Grow `RevealCaptureFixture` into a director stage: the machine crank and emerge in the world, then the real reveal, with the outcome chosen. **Studio only, and flagged staged in the take log.** | M |
| M14 | Clean audio | Director mutes the music group and its own UI sounds. OBS captures only Studio's audio. Ambience stays toggleable. | S |
| M15 | Nothing saved | Studio uses the in-memory store already. The director also refuses to run if `ProgressStore` isn't in-memory, and **Restore** puts back camera, HUD, lighting, pal AI and spawned objects. | S |
| M16 | Never on live | Section 9. | S |
| M17 | Take log | `take.json`: date, git commit, place version, shot id, camera move, fixture, look, HUD mode, replay id, speed, **staged flags** (chosen outcome, set-up board, spawned pals), the frame/time of every event (S11). | S |

### 4.3 Should and Nice (summary)

- **S1 spawned friend pals:** server-made dummy pals with the real model and looks, placed in a row, a ring or on park equipment. A Studio-only "fake owner" lets two pair up for a play date. M.
- **S2 shot presets:** `shots.json`. S.
- **S3 pre-roll:** OBS replay buffer (built in). S.
- **S4 depth of field:** `DepthOfFieldEffect` with a focus pull on cue. S. Check honesty: the store video rules allow "varied camera angles", and blur is a camera choice.
- **S5 garden events on cue:** call the existing ambient owners. M.
- **S6 avatar hide / hand-only:** S.
- **S7 loop helper:** S.
- **S8 backdrop studio:** a gradient or plain stage far below the map with even light. S (Fable owns the look).
- **S9 Dash staging:** spawned racers. L (later).
- **S10 typical odds rows:** a fixture save without `/unlockall`. S.
- **S11 event markers:** from the replay log, in `take.json`. S.
- **Nice:**
  - N1 multiple decks: L.
  - N2 stems: needs the SFX timeline, S after section 6.4.
  - N3 second camera: possible with path B, M.
  - N4 above 1080×1920: portrait monitor gives 1440×2560, so a 1.33× punch-in, free.
  - N5 contact sheets: S.
  - N6 caption preview overlay: S.
  - N7 turntable: S.

---

## 5. Getting 9:16 at 1080×1920

The camera renders whatever shape the viewport is. Options on this PC:

| Option | Viewport → output | Verdict |
|---|---|---|
| **Rotate the monitor to portrait** for capture sessions (Windows Display settings → Orientation: Portrait), Studio full screen | about 1440×2400 → down to 1080×1920 | **Recommended.** Crisp, real 9:16, OBS captures it straight. Takes about 10 s to switch and is reversible. |
| Landscape full screen, crop the centre | about 765×1360 → up 1.41× | Soft. Fallback only. |
| Studio Device Emulator, custom 1080×1920 | Scaled to fit the window height, about 480×853 actual | Too small. Good only for checking the layout. |
| Undocked Studio window taller than the screen | Windows clamps it to the screen | Doesn't work. |

**The deck is landscape.** The handheld UI is a wide ScreenGui. In a portrait viewport, Roblox lays the deck out for a tall screen, and that layout may look wrong. Two honest answers:
- (a) shoot the deck in landscape and crop the **playfield column**, which is itself tall: the satisfying part;
- (b) a director-only "deck close" layout that scales the real deck screen to fill a portrait frame.

Slice 0 tests the portrait layout and picks.

---

## 6. The deck replay director

### 6.1 Recording

- Play real rounds in Studio with `RoundRecorder` on.
- After each round, `clipctl` pulls the log (`take`) and keeps the good ones in `artifacts/clips/rounds/*.json`, tagged by peak chain, tidy, tier 5 and score. These are real rounds played by a person.
- **Spec version:** `RoundSim.Version = 1`. Each log stores the version and the git commit. A log is replayed only on the same sim version; a sim change marks old logs stale. The existing parity spec guards replays.

### 6.2 Playback

- `ReplayPlayer` (client, Studio only) builds the round host from the spec and applies inputs at their ticks.
- It drives the same renderer the deck uses, with the director's pace, plate, ball theme and background overrides.
- It never talks to the server's round, so nothing pays Stars or writes a save.

### 6.3 Set-ups (M6)

Snapshot any tick of a real log as a "board". A set-up is a board plus the next real input (the drop). "A chain of 4" = the snapshot a moment before a recorded chain-4 drop. Every board in the library came from real play.

### 6.4 The event timeline and sound

- Replays give exact ticks for every drop, merge (tier), chain step, burst, star and round end. That timeline:
  1. places the counter template's numbers;
  2. marks cut points;
  3. in path B, **rebuilds the soundtrack**: `clipcut.py` places the game's own SFX files at those times (from `assets/audio`, mapped the way `BoardAudio` maps them) and mixes them with ffmpeg. The audio lands exactly on the pop in any slow-motion edit, and comes out as stems (N2).
- Live takes (path A) keep their recorded audio.

---

## 7. Hatch, pal and garden staging

- **Hatch stage (M13):**
  - Grows the reveal fixture into the world: the real machine crank and emerge, then `RevealStage`.
  - Clocks are stepped by hand for path B.
  - Outcome chosen in Studio. **Rule from CREATIVE §9:** a staged Rare or above is never posted as a hatch. A staged Common is allowed only if Spencer says yes (question 3).
- **Pal control (M9–M11):** a server `ClipHost` API: `freeze(pal)`, `face(pal, heading)`, `expression(pal, name)`, `trick(pal, id)`, `look(pal, appearance)`, `release(pal)`. Each is a thin call into today's systems, guarded by `IsStudio`.
- **Spawned pals (S1):** `ClipHost.spawnPals(n, looks, layout)` makes owner-less dummy pals from the real models. They are removed on Restore and never sent to inspect or hello systems.
- **Garden events (S5):** call the existing ambient owners (gust, fireflies, lamps) on cue.

---

## 8. Edit pipeline (`clipcut.py`, offline)

> **Superseded by revision 1.** The clipping repo's SupoClip / Chopify renderer and the Postiz bridge do this. Only two pieces move over as small changes there:
> - read `markers.json` instead of running selection;
> - add a "Roblox store" export preset (game SFX only, 16:9).
>
> In path B (frame-stepped), the SFX soundtrack rebuild from the event timeline (section 6.4) stays on the game side, so the take arrives with sound. The rest of this section is kept for reference.

1. **Input:** a take's video and `take.json`, plus the shot's caption and template from `shots.json`.
2. **Crop and scale** to 1080×1920 (Lanczos), 30 or 60 fps per platform [P].
3. **Templates (CREATIVE §6):** hook line, counter, before/after, loop. Captions burned in with **Fredoka One** in the v4 ad style, inside the safe box. The caption text itself is written by a person, never generated as a claim.
4. **Audio:** loudness to about −14 LUFS (an assumption to check, per CREATIVE §7), a short tail fade. Two exports: game sound only, and a version with a quieter bed so Spencer can add a trending sound at post time.
5. **Variants:** one take gives 4–6 cuts (CREATIVE §6, "one 60 s session").
6. **Outputs:** `finals/<series>/<clip>.mp4`, a contact sheet, and a `post-sheet.csv` (clip, series, caption, suggested date, staged flags). **The tool never posts.** Spencer uploads.

---

## 9. Safety: never on live, nothing saved

- `ClipDirector`, `ClipHost` and `ReplayPlayer` live in a `ClipStudio` folder that `launch.project.json` ignores and `strip_test_content.lua` lists (in the same change). Each also self-checks `RunService:IsStudio()` and returns nothing otherwise.
- **Studio, not beta.** Unlike `/unlockall`, Clip Studio is not enabled on the beta place, because a beta server is a real server with real saves [P: question 4].
- **Nothing persists:**
  - all looks are render overrides;
  - spawned pals have no owner;
  - the replay never reaches the server's round;
  - the director checks for the in-memory store first;
  - Restore resets everything.
- **Specs (house format):**
  - the director refuses outside Studio;
  - Restore leaves no instances or overrides;
  - a replay's hash matches the recorded result (the existing parity approach);
  - no `PlayerProgress` or `HatchProgress` write happens during a take;
  - the strip script finds the folder.

---

## 10. Honesty

Fable's twelve rules (CREATIVE §9) are adopted as written: no outcomes players can't get, no staged rare hatches posted as pulls, no pass earnings on screen, no claims, no "free Robux", no reward for posting, no IP bait. Engineering adds:

- **The take log is the receipt.** A final whose take was staged keeps its `staged` flag on the post sheet.
- **Features players can't see are blocked.** The director reads `FeatureFlags` and refuses looks for flagged-off features unless the shot is marked internal. `DayNight=false` in source means the Dusk and Night presets need checking against the live build first (question 5). Same for `Features=false` (the Feature Egg).
- **Store video (Roblox Creator Hub) has stricter rules** than TikTok: no spoken audio, no lyrics, three uploads a month (from `VIDEO-SHOTLIST.md`). `clipcut` gets a "Roblox store" export preset that enforces them: game SFX only, 16:9.

---

## 11. Slices

| Slice | What | Done when | Size [P] |
|---|---|---|---|
| **0. Probes** | `screen_capture` in a Play client (full viewport? time per frame?); portrait monitor with Studio full screen; the deck's portrait layout; OBS websocket start/stop from Python; WASAPI audio from Studio only; CoreGui hide in Studio Play | A short note with measured numbers, and the 9:16 and deck-layout choices made | S (½ day) |
| **1. Director core + OBS MCP + inbox** | `ClipDirector` (M1–M3, M8, M12, M14–M17), an OBS MCP server installed and pinned (rev. 1), takes written to the promo inbox with `markers.json`, the plugin toolbar, `shots.json` for the first series, specs. In the clipping repo: honour `markers.json`, fix the stale brief name | Clips 1–12 from Garden diary, Meet the pals and Fit check reach the SupoClip review page. Fable reviews the takes | S–M |
| **2. Deck replay director** | Round library from `RoundRecorder`, `ReplayPlayer` (M4, M5), set-ups (M6), path B frame-stepping (M7), event timeline and SFX rebuild, counter template | The Chain of the day series: 10 clips, including two at 0.25× | M–L |
| **3. Hatch + pal staging** | Hatch stage (M13), `ClipHost` freeze, pose, behaviour and look (M9–M11), spawned pals (S1), backdrop studio (S8), DoF (S4) | Hatch ASMR and the rest of Meet the pals | M |
| **4. Batch + library** | Batch runs of a whole series, contact sheets, post sheet, pre-roll, loop helper, stems | One command shoots a series overnight; Spencer reviews a contact sheet | S–M |
| Later | Dash staging (S9), multiple decks (N1), second camera (N3) | | L |

Order: 0 → 1 → 2 → 3 → 4. Slice 2 is the most valuable one: the merge chain is the most "satisfying clip" thing the game has. Slice 1 still goes first because it builds the camera, HUD, OBS and edit plumbing that everything else uses.

**Where it fits the roadmap:** traffic comes after retention (TODO roadmap). Slices 0–1 are cheap and can run anytime. Posting volume matters most once the Dec 3 and Dec 8 reads show players stay. Clips made now can be held for that.

---

## 12. Risks

| Risk | Effect | Mitigation |
|---|---|---|
| `screen_capture` doesn't work in a Play client, or is too slow | Path B falls away | Slow motion falls back to OBS at 1×, or to faster pace with ffmpeg frame blending (worse). Find out in slice 0 first. |
| The Studio render differs from the player client (quality level, post effects) | Clips look slightly off from real play | Set Studio graphics quality to max in slice 0. Compare one shot against the Roblox player. |
| The portrait deck layout looks broken | The deck can't be shown in 9:16 | The playfield-column crop or a director "deck close" layout (section 5). |
| Sim changes break saved replays | Lost round library | Version-stamp the logs; the parity spec flags stale logs; re-record (rounds are quick). |
| Large video files in git | Repo bloat | gitignore takes; commit only logs, sheets and chosen finals. |
| Freezing pal AI touches server code | A bug could leak into live | `IsStudio`-only override, a spec that the override is absent outside Studio, strip list. |

---

## 13. Open questions for Spencer

1. **Portrait monitor for capture sessions:** OK to rotate the screen to portrait while shooting? It's the cleanest way to crisp 1080×1920.
2. **Who operates it:** mostly Claude in batches (MCP) with you reviewing contact sheets, or you at the plugin toolbar? Both are planned; this sets which ships first.
3. **Staged common hatches** (Fable's question 3): OK with a neutral caption, or real pulls only?
4. **Studio only, or also the beta place?** The recommendation is Studio only, because the beta has real saves.
5. **Day/night in clips:** does the live build show dusk and night? `FeatureFlags.DayNight` reads `false` in source. If players don't see night, the night clips wait.
6. **Postiz accounts for the game:** the `[pocket-pals]` lane has none connected. Which TikTok / YouTube / Instagram accounts should the game post from? Fable's question 1, made concrete.
7. **A player-facing extra, separate from this tool:** Roblox's `CaptureService:StartVideoCaptureAsync` lets the game record a short clip on the player's own device and offer to save it to their gallery. A "save your hatch" button would mean players making clips themselves. With no reward for posting (house rule), is that worth a scope of its own later?
8. **Fable's other questions** (CREATIVE §10): which platforms first and under what account; whether the backdrop studio is OK for social; a second account for real play dates; the posting cadence you can actually keep.

---

## Files

- This doc: `CLIP-STUDIO-SCOPE-2026-12-01.md`.
- Creative half (Fable): `artifacts/clip-studio-scope-2026-12-01/CREATIVE.md`.
- Probe frame: `artifacts/clip-studio-scope-2026-12-01/probe/mcp-capture-frame.jpg`.
- Would add (not yet):
  - `src/client/ClipStudio/` (`ClipDirector`, `ReplayPlayer`);
  - `src/server/ClipStudio/` (`ClipHost`);
  - `scripts/clips/` (`clipctl.py`, `clipcut.py`, plugin);
  - `artifacts/clips/` (`shots.json`, rounds, takes, finals);
  - entries in `launch.project.json` and `strip_test_content.lua`.
