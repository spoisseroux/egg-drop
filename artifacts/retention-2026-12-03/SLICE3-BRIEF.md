# Slice 3 brief: the first petting can't fail (R3), the first gift opens here (R4)

Fable, 2026-12-03. Looks, timings and words only. No odds, payouts or save changes. Switches: `Onboard_petfirst`, `Onboard_giftHere`; both off is today exactly. Read from code, not played: the builder should correct any number that fights what is on screen.

Two rules carried over from the v3 brief: a prompt closes only on a saved fact, and an ignored prompt nudges, never blocks.

---

## R3. The first petting

### The first touch (first visit only, `Needs:firstCuddle()` true)

The moment the mitten first touches the pet, the petting counts. Nothing to hold, nothing to fill.

| At | What |
|---|---|
| 0.00 s | Mitten squashes (existing contact squash). Pet leans in (existing 12 degree lean, 0.2 s). `settle` haptic. The award call goes now. |
| 0.00 s | Happy heart jumps to **full** in 0.25 s (ease out), no stage stops. Purr starts at the high pitch (1.15). |
| 0.25 s | The existing burst: 8 hearts, 10 sparkles, the burst chime, `pop` haptic. Pet blushes and does its happy squint. |
| 0.35 s | Gold plate over the pet: `pet.hello` ("First hello! +3 ★"), as G2 shows it today, held 1.6 s. |
| 0.25 s on | Heart drops to 20% (existing `burstTo`) and the screen **stays open**. The hint becomes `pet.cuddle.more`. |

**The rub is the bonus.** From here the heart fills as on any later visit (6 s, favourite spot twice as fast). Each full heart is the normal burst. No extra Stars beyond what petting pays today.

**Leaving.** No auto-close at 0.8 s any more. The Back face pulses once (scale 1.0 to 1.12 to 1.0, 0.4 s) at 2.5 s after the first burst. If the player does nothing for 4 s after the burst, the screen closes itself with the pet's wave (today's first-visit close). Rubbing resets that 4 s. Reduced Motion: no pulse; the 4 s close stays.

**Hint line** (bottom plate, today's `pet.cuddle.rub`): on a first visit it reads `pet.cuddle.touch` until the first touch. 20 px ExtraBold on a computer, 16 px on a phone, as today.

**Sound.** Nothing new. Purr, burst chime, the Star chime under the gold plate. Keep the chime and the Star chime 0.1 s apart so they do not stack.

### "Pet me!" stays and re-asks

- The bubble `onb2.guide.pet` closes only when the save says the first petting is paid (the fact Opus adds). A greeting, a wave, or opening the screen no longer closes it.
- While the petting screen is open the bubble is hidden, not closed.
- **Back-out** (screen closed, nothing paid): the bubble returns **2.0 s** after the garden is free again. It pops in (0 to 1.1 to 1.0, 0.2 s) with one soft `chirp`, and the Bear turns to face the player (`faceOwner`). No trail: the Bear is beside them.
- **Not nagging:** the first re-ask is at 2 s. After that it follows today's guide rhythm: one hop and chirp at 20 s shown, then every 15 s. Chirp gain steps down each time (1.0, 0.7, 0.5, then stays 0.5). After the third back-out in a session the re-ask waits 6 s instead of 2. It never parks and never shows an "x" (this step is the course's door).
- A tap on the bubble, the Bear, or the pet key all open the petting screen, as today.

### While the award is saving

The player should never wait on a save to feel it. Everything in the table above plays at once from the touch.

- The gold plate shows at 0.35 s whatever the save is doing. The Stars count in the HUD ticks up only when the save answers.
- If no answer after **2.5 s**: a small pill under the gold plate's spot, `pet.cuddle.saving`, 14 px Bold, ink at 70% on white at 90%, with three dots cycling at 0.4 s. It leaves the moment the answer lands. No spinner over the pet.
- The screen can be closed while it saves. "Pet me!" stays hidden for up to **6 s** waiting for the answer, so it does not re-ask for something already done.
- Paid: bubble closes for good, the gift bubble follows (R4).
- Refused or timed out: nothing scary is shown. The bubble returns as a normal re-ask and the next touch tries again. `AlreadySaved` counts as paid.

---

## R4. The first gift opens where the player stands

### Choice: bring the player to the machine, softly. No handheld crank.

Use the machine summon that already exists (`MachineSummon`, beta 61), dressed as a hop rather than a teleport.

Why:
1. It is the **real** crank and emerge, so "all eggs crank" holds with nothing faked.
2. It is Spencer's own rule from beta 61: an egg hatched away from the machine brings the player there, "never the pocket version". A handheld crank would be that pocket version again.
3. The server already allows a summon for a ready gift, and the capsule shot already plays after one. Almost no new work.
4. The player ends up standing at the egg corner, 12 to 16 studs from the nest. That sets up slice 4's tuck with no walk either.
5. They learn where the machine is by seeing it, not by walking to it.

The cost is a camera jump. The dressing below is there to make it read as "{pet} took me somewhere", not a glitch.

### The beat

| Step | What the player sees | Timing |
|---|---|---|
| 1 | Gift bubble over **the Bear** (not over the machine: it may be off screen). Wrapped-egg chip, head `onbGift.paint`, sub `onbGift.hereSub`. Shows 0.3 s after the petting is paid and the garden is free (`HelloBeat`). No "x", never parks. | |
| 2 | Tap (bubble, Bear, ribbon or Things row). Bubble squashes. The Bear chirps and hops once. | 0.00 to 0.35 s |
| 3 | **Sparkle hop out:** a ring of 10 gold sparkles (`#FFE58A`) closes on the player and the Bear; the screen dips to white at 85%. Sound: the existing `poof` or the lightest whoosh in the kit, gain 0.3. | 0.35 to 0.60 s |
| 4 | The move happens under the white. The Bear is placed 3 studs to the player's right, facing the machine. | at 0.60 s |
| 5 | **Hop in:** white clears, the same ring opens outward at the machine, both land with a small squash. The machine does its hello (dial nudge, one click). | 0.60 to 0.90 s |
| 6 | The Hatch eggs screen opens on the free egg, as it does today at the machine: FREE sticker, `onbGift.shop.from`, button `onbGift.shop.hatch`. | at 1.10 s |
| 7 | Press. The full capsule shot: dial turn, clicks, the egg rolls into the cup, the thud, then the reveal and the Sun Hat on the Bear. First drop of an egg type: not skippable, as today. | existing |

Total from tap to the button: about 1.1 s. Two presses in all.

- **Reduced Motion:** no ring, no squash; a plain 0.2 s fade to white and back.
- **Already within 24 studs:** no hop. The bubble's tap opens the screen directly (today's near path, widened from 12 to the summon range).
- **Summon refused** (seated, mid-Dash, machine not loaded): fall back to today's lead with `onbGift.paintSub`. Never a dead tap.
- **Ignored:** hop and `onbGift.nudge` ("For you!") at 8 s, then every 15 s. Locked, as today.
- This is for the **first gift only**. Later gifts (toy, snack) keep the lead and their words.

### The first walk to the machine: "You can afford an egg"

**When:** the first time Stars reach the cheapest egg's price, the course is finished or the player is back in the free garden, no menu open, and at least 3 s after a deck round's result closes. Once per save. Not during the deck lesson or the tuck.

**What the Bear does:**
1. Looks at the Stars count (head turn up toward the HUD, 0.4 s), then at the player, then jumps twice (0.6 studs, 0.35 s each) with a chirp.
2. Bubble: head `onbGift.pull`, sub `onbGift.pullSub`, Eggs icon. A tiny Star chip on the bubble shows the price.
3. On a tap, or after 4 s shown: the Bear leads, exactly as the nest lead does. Runs at 14 studs/s on the trail route, lays its own glow prints, stops 12 studs ahead to look back and beckon every 2.5 s, resumes when the player is within 7.
4. At the machine: the Bear stops 3 studs off and bounces; the bubble moves onto the machine and reads `onbGift.pullHere` / `onbGift.pullHereSub`; the dial does its hello nudge; the attract ring pulses.
5. The machine opens: bubble closes, the Bear spins once. Whatever the player buys, the lead is done.

**If ignored:** one nudge at 8 s ("Come on!", `onb3.thisWay`), then at 16 s it parks into the existing ribbon and Things row. It returns next session, once. This one is an invite, not a lock: the player may want to save their Stars.

**If they are already within 24 studs:** skip the run; go straight to step 4.

---

## UICopy changes

Limits: headline 16 characters, sub-line 28.

| Key | Today | Change |
|---|---|---|
| `pet.cuddle.touch` | (new) | "Touch {pet}!" |
| `pet.cuddle.more` | (new) | "Keep rubbing!" |
| `pet.cuddle.saving` | (new) | "Saving…" |
| `pet.cuddle.rub` | "Rub {pet}!" | unchanged; later visits only |
| `onb2.guide.pet` | "Pet {pet}!" | unchanged |
| `onbGift.hereSub` | (new) | "Tap to open it!" |
| `onbGift.paintSub` | "Free egg at the machine!" | unchanged; now only the summon-refused fallback and switch off |
| `onbGift.pull` | "You can hatch an egg!" (21: over the limit) | "Egg time!" |
| `onbGift.pullSub` | "Go to the egg machine" | "You have enough Stars" |
| `onbGift.pullHere` | (new) | "Pick an egg!" |
| `onbGift.pullHereSub` | (new) | "Stars turn the crank" |
| `onbGift.atMachine`, `atMachineSub`, `shop.*`, `nudge`, `pet.hello` | | unchanged |

Seven new strings, two changed. Run the localization export and sync before the publish.

## What I will check in the renders

1. First touch: the heart reads as full and the burst fires within a quarter second, on a phone, with a thumb covering the pet.
2. The gold "First hello!" plate and the hint line do not overlap at 568 x 320.
3. The hop: the white dip hides the move completely (no frame of the old place after the jump), and the Bear lands in shot.
4. The Hatch eggs screen at 1.1 s does not cover the machine's hello.
5. "Egg time!" bubble with the price chip at phone size; the Bear's look at the HUD reads as a look, not a twitch.
6. Reduced Motion versions of 1 and 3.
