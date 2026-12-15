# Slice N1: Spencer's beta (89) notes 1, 2, 5 (2026-12-15)

Spencer: "yes just do everything". FEEDBACK rows 1 (commands silent), 2 (the first gift should be the Bear leading to the egg machine), 5 (whistle duplicates follow: drop the key, keep the edge chip). Fable's words: `FABLE-CALLS.md` Job 1. Architect: GO WITH CHANGES (table below wins).

## 1. Test command replies

- New server module `TestReply`: a fixed set of the owner command first words (`/alive`, `/onboard`, `/dash`, `/aero`, `/todo`, `/feel`, `/bounds`, `/finds`, `/welcomesim`, `/thisweek`, `/rack`, `/hour`, `/catchup`, `/rarehatch`, `/hush`, `/tier`, `/tierpets`, `/playerscale`, `/petscale`, `/den`, `/netsim`, `/freshsave`, `/stars`, `/unlockall`, `/dailyegg`, `/invite`, `/nest`, `/days`, `/levels`: read the real words from each XConfig parse).
- Each handler **claims** the message as soon as it parses (before any yield). After ~1 s: a known word nobody claimed or that was refused -> "<message>: not done (<why if known>)"; an unknown `/word` -> "Not a test command: <word>"; Roblox's own (`/e`, `/emote`, `/w`, `/whisper`, `/mute`, `/unmute`, `/help`, `/console`, `/t`, `/team`) -> nothing.
- An accepted switch replies with the value **as resolved**, read back from its workspace attribute ("invite: on (this server)"), so a gate that keeps it off says so. Commands that only warned (days, nest, dailyegg, invite, stars, unlockall, freshsave) reply with the same text.
- To the owner only: a RemoteEvent; the client line reuses DashAnnounce's system-line helper (legacy chat and a missing RBXGeneral covered). Inside the existing beta/Studio owner block only: live never runs it.

## 2. The first gift: "Come with me!"

- `Onboard.Defaults.gifthere` true -> false: the Bear runs to its spot by the egg machine, the player follows, the hop is gone (MachineSummonHost's plain summon stays).
- **Egg time! keeps working:** move `Chain.pullDue` and the server's `eggTime` latch (TeachMarks.AfterDone) to their own gate (`gifts` and `corner`), not `gifthere`.
- New UICopy keys (do not edit `onbGift.paint`, the Paint gift shares it): `onbGift.lead = "Come with me!"`, `onbGift.leadSub = "A gift at the egg machine!"`, `onbGift.leadNudge = "Over here!"`.
- The bubble **rides over the running Bear**; at the machine it becomes the existing "Open the egg machine!" / "Your free egg is inside".
- The run **starts where the petting ends** (GiftBearRun's 18-stud plaza gate must not hold it: `deps.anywhere` or equivalent for this step), so the line never sits over a Bear standing still.
- ConfigService `onboard_gifthere` beats the code default and SLICE3 set it true on the beta: check the beta and live values (Studio Play log of the resolved switch); report if a cloud key must change.
- Spec pins: Retention3 64-73, Invite7Server 211 (eggTime open by default), any other gifthere default pin.

## 3. Whistle key

- Hide only the dock key (`key.Visible=false` through a new constant `Come.DockKey=false`); keep `Come.showKey` and the edge chip (its tap calls), the stand-still walk-over and the arrival run.

## Checks

Compile every changed file, the full offline suite, then Studio: a fresh save end to end (the Bear leads, Egg time! later), `/onboard invite on` answers in chat, `/foo` answers "Not a test command", `/days 2` answers.

## After the build

- Code review: GO WITH CHANGES. Applied: `GiftBearRun:able()` answers false while another lead holds the pet (`busy`), so "Come with me!" never sits over a still Bear. Noted, not changed: `/freshsave`'s reply may not arrive before the kick (the kick message says it).
- ConfigService on the beta (universe 10777916361), read in Studio Play 2026-12-15: `onboard_gifthere`, `onboard_petfirst`, `onboard_handoff`, `onboard_order4`, `alive_come`, `alive_guests`, `onboard_invite`, `onboard_dailybeat` are all unset, so the code defaults apply. Live's keys: check at the live publish (L1 relied on code defaults there too).
