# Beta 49 notes 4 and 6: the Pocket Deck's input sink and its open

Lane D (Opus), on e52d0ac7. Offline evidence: `scripts/WorldInput.spec.lua`, `scripts/DeckOpen.spec.lua` (both run by
`scripts/run_dash_server_specs.py`). Nothing here has been checked in Studio yet; see "Check in Studio" at the end.

## Note 4: "it opened the bonus egg thing? did it click thru the pocket deck"

**Yes, it clicked through.** The click went to the Bonus Egg's pill in the garden behind the deck.

- The egg corner's pill (`NestClient:drawEgg`) is a **BillboardGui hosted in PlayerGui** (a billboard under a workspace
  part never gets clicks), with `Active = true` and two clear TextButtons on it: `HelpTap` over the words and `HelpDisc`
  on the "?". Both call `help()`, which opens the Bonus Egg's "?" card.
- When the deck opens, the avatar stays in the garden. `paintPill` fades the pill by the avatar's distance only, so near
  the nest it stayed `Enabled`, drawn behind the opaque deck but still able to take input. (The nest's ProximityPrompt
  was already gated on `free()`, which means garden mode only. The billboard's buttons had no such gate.)
- The deck's cards (`DeckScreen` HUD frames such as Goals), its root (`PocketDeck`, `Active = false`), the full-screen
  BoardBacking and the tour's pointer overlay are all plain Frames with `Active = false`. **They never sink a click.**
  So a click on the ringed Goals card fell through every ScreenGui to the first Active GUI under the cursor, the pill's
  `HelpTap`. The tour's own Next listener (`UserInputService.InputBegan`) also fired, because it never sinks either.
- The same fall-through reaches ClickDetectors (the pet's `PetClick`), a clickable ProximityPrompt and every
  screen-space world tap (PetClickTarget, PetInspect, NeedBubble's `TouchTapInWorld`).

### The fix: one guard plus a sink

- **`src/client/WorldInput.lua`** is one switch. `WorldInput.blocked()` is true while any reason holds it:
  - `"deck"` (RoomView): held from the first frame of an open (`setMode` / `startPresentation`, while the shade is still
    over the garden) until `show("Room")` at the close's swap. A switch back before any swap lets go at once.
  - `"modal"` (ModalCursor's screen-list edge, the same list as `anyModalOpen`). Its `destroy` lets go.
  - The reasons show on PlayerGui's `WorldInputBlocked` attribute, comma separated.
- **Every world handler checks it:**
  - the nest: `help()`, `act()`, the prompt's `Enabled`, and the pill billboard, which is off (`Enabled = false`) while
    blocked
  - the pet: ClickDetector `tapPet`, the "Say hi" prompt, and PetClickTarget's screen tap
  - stations (`LoungeStations:dispatch`), which covers the egg machine, workbench and journal
  - the inspect chip, its prompt and its tap (`PetInspect:allowed`)
  - the need bubble's tap, the gift bubble, the gift ribbon tag, the Den prompts, the garden toy prompt, the fruit trees'
    Shake and the Dash gate prompt
  - The Things trail pin is already `Active = false` with no handler, so nothing was needed there.
- **The tour sinks its taps.** While a step shows, `DeckTour` puts one clear, Active, full-screen Frame
  (`EggDropTourSink`) on its pointer overlay (DisplayOrder 11). Its pointer hide, overlay wait, missing-card wait,
  finish and destroy all remove it. The tour still reads the tap (InputBegan fires for sunk input) and still finds the
  Skip pill by position.
  - Side effect: during a tour step, tapping the deck's own buttons (the menu, for example) only advances the tour.
    Keyboard and gamepad are unchanged.

## Note 6: "a weird jitter when opening the pocket deck? some weird frame skip/drop?"

### What was found (by reading, and measured offline)

1. **A full layout on every frame of the rise.** The deckfeel open (`DeckTransition.revealFeel`) grows the handheld
   from .92 to 1 with a `UIScale` on the Backdrop. A UIScale changes its parent's own AbsoluteSize, and init.client had
   `backdrop:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)`. That means a full `layout()` on every frame of
   the .38 s rise.
   - Each `layout()` does:
     - about 16 TextService/Art text measures
     - DeckLayout.resolve and DeckScreen:layout → placeAll
     - about 55 Position/Size writes in init alone, plus every DeckScreen place call
     - the backdrop case, `clearPlayInputs` and a jolt reset
   - It also computed everything from the shrunken size, so the HUD reflowed while the UIScale shrank it again.
2. **Whole-HUD rebuilds inside the rise.** A DeckScreen HUD key change destroys the HUD and builds it again
   (`buildHud`).
   - On desktop, the key is the mode. Common windows cross the Regular / Small line at the rise's .92 scale.
   - On a phone, the compact key is `Compact2:WxH:kx:kh`, so every new size during the rise rebuilt the compact HUD.
3. **The screen trailed the shell by a frame.** The deck screen's host (`DeckHost`, in its own ScreenGui) followed the
   Backdrop through AbsolutePosition/AbsoluteSize changed signals. Those fire after layout, so during every rise and sink
   the LCD and HUD lagged one frame behind the shell.
4. **Two more full passes at visible moments.**
   - The mode change ran `layout(); updateHud()` deferred, on the shade's first frame with the garden still visible.
   - `onSettled` ran it again on the frame the handheld settles, right before the scanline opens.
   - On phones, the `.25 s` recheck saw the scaled size mid-rise and laid out once more.

What was ruled out:

- **Not the cause:** DeckBoot `scanOpen`, which is light (4 frame writes a frame for .12 s).
- **Not the cause:** the CardPreviewCache and DeckGlassUI builds. They are built once, and the HUD is not rebuilt per
  open unless its key changes, as above.
- **Not changed, and lighter than the above:** the music crossfade (`ambient:setRound`) and the camera lock. Neither
  builds GUI.

### Measured (DeckOpen.spec, offline, 60 Hz)

Rise: 24 frames in .38 s. Sizes are the window less the 58 px top bar.

| Root (px) | Layouts during one rise (old) | HUD rebuilds during one rise (old) | Modes crossed |
|---|---|---|---|
| 1280 x 662 | 20 | 2 | Regular / Small |
| 1366 x 710 | 21 | 2 | Regular / Small |
| 1536 x 806 | 21 | 0 | Regular |
| 1920 x 1022 | 21 | 0 | Regular |
| 844 x 390 (phone) | 20 | 20 | Compact (the key carries the size) |

- **The geometry is not the cost.** The pure geometry per layout measures about 0.001 ms for DeckScreen.resolve and
  about 0.006 ms for DeckLayout.resolve (`os.clock`, 2000 calls). The cost is the engine work each pass triggers: the
  text measures, the hundreds of property writes and the re-layout they force. That work can only be timed in Studio.
  `PrepareMs` (below) records the one remaining pass.
- **New: one layout per open, under the opaque shade.** None in the rise, none at the settle for an unchanged size, and
  no HUD rebuild in the rise (the spec counts it).

### The fix

- **`src/client/DeckRide.lua`** holds the pure rules that init.client's one-line hooks ask.
  - While DeckTransition moves the handheld (the rise loop, or a rise/sink tween), the Backdrop carries `DeckRiding`.
  - `layout()` only marks `DeckLayoutOwed` while riding. It records `DeckLaidOut` (the AbsoluteSize it ran for).
  - The AbsoluteSize hook lays out only when not riding and the size differs from `DeckLaidOut`. So the return to
    scale 1 runs nothing.
  - The DeckHost mirror waits while riding and re-syncs when the attribute clears.
  - The phone `.25 s` recheck skips while riding.
- **DeckTransition riders:**
  - `riders = {DeckHost}` move in the same frame as the Backdrop, from their own rest. The rise loop writes them, and
    the tweens get paired tweens with the same info.
  - They get the same `FeelRise` scale, so the shell, the board and the screen move as one body.
  - `restDevice` (every end and cancel path) puts them back and clears `DeckRiding`.
- **`Transition:prepare()`**:
  - It runs `onPrepare` (`layout(); updateHud()`) at the start of every reveal into the deck, while the shade is still
    opaque. That covers the feel rise, the old rise, the logo boot, the still boot and a cut open.
  - It times the pass on the shade's `PrepareMs` attribute.
  - The mode change's own deferred pass now runs only when no animated open will prepare (`policy.active == nil`).
  - `onSettled` lays out only when one is owed or the size changed (`DeckRide.settleWants`).

The init.client changes are one-line hooks with no new locals. The file still compiles.

## Check in Studio (beta)

1. **Note 4.** Stand next to the Bonus Egg so its pill shows, open the Pocket Deck and run the tour (a fresh save, or
   clear `deckTour`). Click the ringed Goals card, then other cards and the well.
   - **Expected:** no Bonus Egg "?" card, the tour steps on.
   - PlayerGui `WorldInputBlocked` reads `deck` while the deck is up and is empty in the garden.
   - The pill comes back after closing.
2. **Note 4, other world clicks.** With the deck open over your pet, a visitor pet, a station or the egg machine,
   click where they would be behind the deck.
   - **Expected:** nothing happens.
   - In the garden, the pet click, Say hi, the inspect chip, the stations, the nest "?" and the need and gift bubbles
     all still work.
3. **Note 6.** Open the deck at 1280 x 720 and at 1920 x 1080 (and the phone emulator).
   - **Expected:** a smooth rise, with the LCD and HUD locked to the shell (no one-frame lag) and no stall when the
     scanline opens.
   - The MicroProfiler should show no `layout` work during the rise.
   - Read `DeckHandoff`'s `PrepareMs` for the one pass under the shade.
   - The Backdrop's `DeckRiding` must be nil at rest.
4. **Resize the window while the deck is open, and while it rises.** The deck should lay out correctly at rest (the
   settle runs an owed layout).
5. **During a tour step:** the Skip pill works, and a tap anywhere is Next. The deck's own buttons do not act during a
   step; keyboard M and Escape do.
