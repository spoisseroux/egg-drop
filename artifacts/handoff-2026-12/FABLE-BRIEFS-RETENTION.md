# Fable briefs: the remaining retention slices (2026-12-15)

Fable. Look, sound, copy and numbers; Opus plans and builds, the architect reviews. Beta first, each behind its own switch. No AI art: everything below is existing meshes, parts, particles, UI frames and our own synthesized audio.

Covers slices 8, 9, 11, 12, 13, 14 and the streak / "come back tomorrow" piece (ROADMAP v1204 item 4). Slice 10 gets a note only: it is already planned.

## The honest frame

- About 13 players a day, D1 2 to 3%, nearly nobody with a friend in the game (RESEARCH section 0, SOCIAL-DESIGN "The honest frame"). No ads are running (growth audit, 2026-12-13).
- So a slice is worth its build only by **how many of today's players it can touch**. Slices 11, 12 and 14 touch a player only when a Roblox friend also plays. Today that is close to nobody. They are cheap insurance for when invites start to land, not retention work.
- Spencer cannot test 10, 11, 12 (friend rows), 13 (friend source) or 14 without a second account that is a Roblox friend of his and has beta access. That is already question 5 of slice 10.
- Nothing here has a measured lift. Every "why" below is a guess unless it says otherwise.

## What I checked in the tree (54c89113)

| Thing | Where | What it means here |
|---|---|---|
| Days together is built and on by default | `src/server/DaysState.lua`, `DaysHost.lua`, `src/client/DaysClient.lua`; `Onboard.Defaults.days=true` | The count, the pop, the card and its line "Come back tomorrow: Day {next}." exist. See section 1 for what does not |
| Day 14 and day 30 are owed, not paid | `DaysState.Milestones` (`outfit14` has `banked=false`), `State.Banks={toy,paint}`; no `sun` charm mesh | Two of the four approved milestones never pay |
| The Day chip is hidden | `DaysClient` header comment: the chip lives in the pet focus header | A player only sees "Day 5" after tapping the pet. It is not a visible streak |
| The session-end line is almost always empty | `CoachCards.lua:778-796`, `TomorrowChips.palRail`, `Chips.live` | With the nest on (live), the garden's once-a-session line shows only while egg 1 holds the pal and is not ready. From day 2 on it says nothing |
| The come-back card was cut | SLICE6-PLAN architect row 7 ("ComeBack.lua card T2" cut to a rail line) | No module picks "the one best thing waiting" |
| Results screens | `TomorrowStrip.lua` ("Coming up": egg clock, stamp, quests) | Three chips, tight on a phone. No Days chip, and no room for one |
| Last-leave time exists | `hatching.lastAt` (`HatchProgress.lua:2738`, every lease renew and the release write); `ReturnVisit.lua` reads it | Slice 9 needs no new timestamp. It must capture `lastAt` at load, before the first renew overwrites it |
| Finds | `src/shared/Finds.lua`, `FindsHost`, `FindsState`, `FindsClient`: active play only, Smarts XP (`StatCatalog.XP.find=8`), 12 a day | Away finds are a new, separate once-a-day grant that reuses the pop and the XP |
| The arrival run | Alive `come` (`PetCome`, `GardenCome`): the pet gallops over on join | Slice 9's delivery is this run with a prop in its mouth |
| Invites | `InviteHost`, `InviteState`, `Invite.lua`, `InviteClient`, `DailyBeat`; `Invite.MessageIds` both nil; `invite` and `dailybeat` default off | The join read, the referral record and the "Find {name}" trail exist. The id table is the pattern for ping ids |
| No notification code at all | no `ExperienceNotificationService` anywhere in `src` | Slice 8 starts from nothing |
| No PalCard, no Mailbox | grep finds neither in `src` (PalCard writing was deferred to slice 12; Mailbox is slice 10) | Slices 12 and 13 need the writer first; treats to an offline friend need slice 10's Mailbox |
| Guests | `GuestDirector`, `GuestCast`, `GuestSchedule`, `GuestSpots`, `GuestClient`; Alive `guests` (off live, on beta) | Slice 13 is a skin swap on slots that already walk |
| Inspect card | `PetInspect.lua`: Say hello and **Compare** already exist for any pet in the server | The Pals app's Compare is not new |
| Friends Daily board | `DeckDailyBoard`, the `dailyFriends` action, "Beat Sam" | Friends' scores are already shown. The Pals app's score row repeats it |
| There is no "app" grid on the Pocket Deck | `MachineHub.lua` (six tiles), `CompanionsHub.lua` (the Invite button lives in its header, architect 7.2) | "A Pals app" has to be a screen opened from the Companions header |
| Event names | `scripts/EventNames.spec.lua` cap 70 | New events fold into existing names where they can; each brief says which |
| Under-13s | Roblox decides who may be prompted and who receives; `PaidRandomPolicy` is the only policy read we make | Our rule sits on top of Roblox's, never instead of it |

Rules that hold in every brief: under-13s get no notifications and never see a notification ask; never a reward for posting, sharing or anything off the platform; no free text anywhere (names come from `NameCatalog`, thanks are stickers); no direct cosmetic packs; every egg cranks at the machine before any reveal; never a countdown, a "last chance" or anything taken away; the house word is "days", never "streak"; guests stay unlabelled; new strings go in `UICopy` and through the localization export; each slice adds its `V3-TEST-PASS.md` row; every new collectible joins `/unlockall`.

**Character limits.** "Max" is the longest the English may be and the width budget for a translation at the stated text size. A translation that runs over shrinks to the house minimum (12 px), then wraps to two lines; it is never cut mid-word. Player names are cut at 12 characters with "…" (`DailyBeat.NameMax`).

---

## The order: retention value per effort

| Rank | Piece | Size | Reaches today | Verdict |
|---|---|---|---|---|
| 1 | Section 1: the Day chip on the HUD and the one Tomorrow line | S | everyone, every session | **Build now** |
| 2 | Slice 9: away finds | S-M | everyone who returns | **Build now** |
| 3 | Slice 8: pings | S-M in the game, M outside it | everyone 13+ who tucks an egg | **Build now, ships dark.** Nothing sends until Spencer supplies three things |
| 4 | Slice 13a: your other pal roams the garden | S | everyone from day 2 | **Build now** (new idea, default off on live) |
| 5 | Slice 12a: the PalCard writer (data only) | S | nobody sees it; it feeds 13b and 12b | **Build now** |
| 6 | Slice 14: Together | S | only with a friend in the server | Build now; it is small |
| 7 | Slice 11 v1: treats in the same server | S | only with a friend in the server | Build now; it is small |
| 8 | Slice 10: Friend Egg + Mailbox | M | invited friends | Already planned; reward default off |
| 9 | Slice 13b: friends' pals as guests | S-M | only with a friend who plays | Build after 12a |
| 10 | Slice 11 v2: treats to an offline friend | S on top of 10 | same | Build after slice 10's Mailbox |
| 11 | Slice 12b: the Pals screen | M | same | **Build last.** It mostly repeats things that exist |
| — | Top today pals as a guest source | S-M | everyone | **Do not build.** The regulars already do this job |
| — | A "friend beat your Daily score" ping | S | friends | **Never** at this size. It is a nag |
| — | A streak that breaks, a rest-day freeze, a card on the Roblox menu | — | — | **Never** |

---

## 1. The visible day count and "come back tomorrow" (ROADMAP v1204 item 4)

**Does Days together already cover it? Half.** The count is right and the card is good. But the count is hidden behind a tap on the pet, and the "come back for ..." line only speaks on night one. From day 2 a player can play a whole session and never be told what is waiting. Four things are missing:

1. The Day chip is not on the HUD.
2. Nothing picks the one best thing waiting and says it at the session's end.
3. Day 14's Outfit Egg and day 30's Sunny charm are owed but never pay.
4. The pet never says goodbye.

Switch: Onboard `comeback` (`onboard_comeback`, attribute `Onboard_comeBack`). **Default off** in `Onboard.Defaults`; the beta turns it on in its config. Off = today exactly. It needs `days` on.

### 1.1 The Day chip on the HUD

- **Sees.** A small cream pill, pink heart and the number, at the left of the Stars capsule: "♥ Day 5". Under 600 px of top bar it drops the word: "♥ 5". Phone 28 px tall, desktop 32 px; touch target 44 px. A tap opens the Days card that exists.
- **When.** From "You're all set!" on. Hidden in a round, in the hatch, in Dress up and during any onboarding beat. The pet-focus chip stays as it is.
- **The tick.** On the day's first tick the HUD chip plays the same pop the pet does: scale 1.0 to 1.25 to 1.0 over 0.35 s, the number rolls up one. One chime for both (the Days chime that exists, 0.28). No second sound.
- **Colours.** `DaysClient.Color` (cream `#FFF4DC`, ink `#15143A`, heart `#FF6F91`). Matte, no glow.

### 1.2 The Tomorrow line

One pure picker, `ComeBack.pick(snapshot, now)`, answers at most one line. First match wins:

| # | Condition (all read from the owner snapshot) | Line |
|---|---|---|
| 1 | The nest egg holds the pal, not ready | the existing `tomorrow.railPal` lines (unchanged) |
| 2 | A nest egg is napping, not ready | `comeBack.egg` |
| 3 | `days.n + 1` is an unpaid milestone | `comeBack.milestoneTomorrow` |
| 4 | Alive `grow` on and the equipped pet's next day is a stage day | `comeBack.grow` |
| 5 | An unpaid milestone 2 or 3 days ahead | `comeBack.milestoneSoon` |
| 6 | Away finds on (slice 9) | `away.promise` |
| 7 | Otherwise | the existing `tomorrow.rail` stamp line |

- The nest lines use the egg's real clock and never say "tomorrow" (house rule, `UICopy.lua:400`). Days lines may: a day really is a game day.
- No snapshot, no line. It never names a thing that is not truly there.

**Where it shows.**

- **The garden rail,** in the slot that exists (`CoachCards` "tomorrow", `Chips.railDue`): once a session, after the first results screen or 240 s in, only in a settled garden. 7 s (`Chips.RailSeconds`). The icon is the heart. A tap opens the Days card (lines 3 to 5), the nest card (1 and 2) or Quests (7).
- **The pet says it too.** As the rail line shows, the player's pet turns to them, does the wave that exists (`PetHelloPose`) and holds a bubble with the same words for 5 s. One soft `TipChime`. Reduced Motion: the bubble only.
- **The Days card.** Its one line becomes the picker's line, so the card and the rail never disagree.
- **Results screens: no change.** The Coming up strip stays three chips. A fourth does not fit at 240 px.

### 1.3 The owed milestones

- **Day 14: a free Outfit Egg.** Set `outfit14` to banked and add `outfit` to `State.Banks`. The architect cut it from slice 6 (row 7); read why before building. If the Outfit Egg has no free-pull path in `RackState`, say so and stop: do not swap the gift without asking me.
- **Day 30: the Sunny charm.** Spec in SLICE6-PLAN, Fable call 5: mesh `Bear__CharmSun`, a fat disc with eight short rounded rays, from `scripts/build_bear_charm_leaf.py` (pi-turn check), tinted by the pet's secondary palette, earned only. This is a Blender job, M by itself. Ship 1.1 and 1.2 without waiting for it; `comeBack.milestone*` reads `State.nextMilestone`, so day 30 appears the day the mesh lands.
- **After day 30** the card says `days.lineAll` as today. No day-40 gifts now: at 2 to 3% D1 nobody is there to get them.

### Copy

| Key | English | Max |
|---|---|---|
| `days.hud` | `Day {n}` | 8 |
| `comeBack.egg` | `Your Bonus Egg hatches in {hours} h.` | 44 |
| `comeBack.eggMinutes` | `Your Bonus Egg hatches in {minutes} min.` | 44 |
| `comeBack.milestoneTomorrow` | `Tomorrow is Day {day}: {gift}!` | 48 |
| `comeBack.milestoneSoon` | `Day {day} is {count} days away: {gift}.` | 52 |
| `comeBack.grow` | `{pet} grows a little tomorrow!` | 40 |

`{gift}` is `days.gift.*`, which exists. Rail text 14 px, bubble 16 px.

### Must never happen

- The word "streak", a number that goes down, "don't lose", "last chance", a timer bar.
- More than one line a session, or a line during a round, a hatch or onboarding.
- A card when the Roblox menu opens. It is covered and never seen (SLICE6-PLAN section 5).
- A line about a gift the save will not really pay.

**Rides on:** `DaysState`, `DaysClient`, `TomorrowChips`, `CoachCards`, `NotificationRail`, `HudChips`, `NeedBubble`, `PetHelloPose`, `TipChime`, `Nest.countdown`, `RackState` (the `days` bank).
**Events:** `ComeBackShown` joins `Onboard.Events` (field: the row number). No new name.
**Test commands:** `/days <n>` exists. `/days 13` then a rejoin shows row 3 and pays day 14.
**Size:** S (chip, picker, bubble, day 14). The Sunny mesh is a separate M.
**Why first:** every player, every session, and it finally tells them the one thing the seven daily systems were built to say.

---

## 2. Slice 9: away finds

Switch: Onboard `awayfinds` (`onboard_awayfinds`; SCOPE's `AwayFinds`). **Default off**; on for the beta. Off = no roll, no write, no promise line.

### The player sees

1. They join 4 hours or more after they last left. The pet's arrival run plays as it does today, but it carries a leaf bundle in its mouth, ears up.
2. It skids to a stop 4 studs away, drops the bundle (one bounce), sits, wags and looks up. Bubble: "Look what I found!"
3. Tap the bundle or the pet (E / X on a pad). The leaf opens, a small thing sits inside for 1 s (a pebble, an acorn, a feather), and Stars fly to the wallet.
4. A rail line names it: "{pet} found a shiny pebble while you were away! +3 ★".
5. Not tapped within 20 s: the pet picks it back up and follows with it. It can be opened any time this session. Not opened at all: it is there again next join. It is never lost.

The promise is made before they leave: row 6 of the Tomorrow line, and the "You're all set!" card's sub-line on a first session.

### Numbers

| Away for | Stars | Smarts XP |
|---|---|---|
| under 4 h | nothing | — |
| 4 h to 8 h | 2 | 8 (`XP.find`) |
| 8 h to 24 h | 3 | 8 |
| 24 h or more | 5 | 8 |

- **It stops growing at 24 hours.** A week away pays the same as a day. There is never a reason to stay away longer.
- Once a game day (`DailyContracts.dayOf`). At most 5 Stars a day; a deck round pays about 10.
- Only after "Tutorial complete". Its own cap, separate from `Finds.DailyLimit`.
- The thing inside is flavour only, picked from five by a hash of the day and the user id. It is not an item and has no odds. Seeds join the table when the sprout pot exists.
- Save: one optional tolerant field, `away = {v=1, day="<the game day paid>"}`, the `days` pattern (never in `valid()`, fails closed: a bad field reads as "paid today"). The hours come from `lastAt` captured at load. The Stars are paid in the one write that sets `day`, when the client asks; the server re-checks everything.

### Look and sound

- **The bundle.** The Leaf charm mesh that exists, 3x, folded round a 0.5 stud sphere, matte, in the garden's leaf green. Parts only. The thing inside is a plain part: a grey pebble, a brown acorn (two parts), a white feather (one wedge), a cream shell, a curly yellow leaf.
- **Sound.** Paw steps as today. A muffled, happy "mm-mm!" (the pet's coo, pitched down 3 semitones, low-passed: its mouth is full). The drop: the soft land thud. The open: a leaf rustle, then the finds pop that exists, then the wallet's coin ticks. Haptics: a light tick on the drop, a medium one on the open.
- **Order on a first join of the day:** the arrival run with the bundle, the Day pop (3 s), then the drop, then any growth moment (G2). Never two of them at once.

### Copy

| Key | English | Max |
|---|---|---|
| `away.bubble` | `Look what I found!` | 24 |
| `away.line` | `{pet} found {thing} while you were away! +{count} ★` | 64 |
| `away.thing.pebble` | `a shiny pebble` | 20 |
| `away.thing.acorn` | `an acorn` | 20 |
| `away.thing.feather` | `a soft feather` | 20 |
| `away.thing.shell` | `a smooth shell` | 20 |
| `away.thing.leaf` | `a curly leaf` | 20 |
| `away.promise` | `{pet} will look for treasure while you're away.` | 56 |
| `away.open` | `Open` | 8 |

Each thing is a whole phrase with its article, so a translation never has to build grammar.

### Must never happen

- A bigger prize for a longer absence past 24 h, or any word about what was "missed".
- A find that is lost because it was not tapped.
- A modal, a locked camera or a stopped player. It all happens in the world.
- A roll during onboarding, or twice in a game day.
- An item, an egg or anything with odds in the bundle.

**Rides on:** `hatching.lastAt`, `ReturnVisit` (add `find` to what was waiting), Alive `come` (`PetCome`, `GardenCome`), `FindsClient`'s pop, `WalletStar`, `StatCatalog.XP.find`, the `DaysHost` write loop pattern, `Bear__CharmLeaf`.
**Events:** `Return` field 2 gains `find`. One new name, `AwayFind` (value the Stars; f1 the away bucket; f2 `opened` or `carried`), if the cap allows; otherwise fold into the finds event.
**Test command:** `/away <hours>` (beta and Studio): moves the captured `lastAt` back and clears `away.day`.
**Size:** S-M. Shares its carry-and-drop with cute moment 11 ("Present"); build the pose once.
**Why second:** it makes every return pay, not only egg days, and it gives the Tomorrow line something true to promise on a dull day.

---

## 3. Slice 8: pings

Switch: Onboard `pings` (`onboard_pings`). **Default off everywhere,** and off even when the switch is on while `Pings.MessageIds` for the universe is nil. We do not ask a player for permission to send a thing we cannot send.

**What cannot be finished without Spencer:** the notification strings (public text, created in Creator Hub, one set per universe), an Open Cloud key (he creates it and pastes it; agents never type keys), and the sender's host. Until then the slice is built, spec-tested and dark. It cannot be proved end to end in his test pass unless those exist.

### The player sees

1. They tuck an egg in. The tuck toast plays as today.
2. If, and only if, Roblox says this player may be asked (`ExperienceNotificationService:CanPromptOptInAsync`), a small card slides up from the pet: "Want a ping when it hatches?" with "Yes, ping me" and "No thanks".
3. "Yes" opens Roblox's own opt-in prompt. If they accept, a rail line: "Done! One ping when your egg is ready."
4. When the egg is ready and they are not in the game, one Roblox notification: "Your new pal is ready to hatch!" (egg 1) or "Your Bonus Egg is ready to hatch!" (later eggs).
5. Tapping it opens the game with the nest's "Hatch me!" lead already running. Then the egg cranks at the machine like every egg.

### Under-13s

- Roblox does not prompt or deliver to under-13 accounts. `CanPromptOptInAsync` is false for them, so the card never appears. Nothing else differs: no greyed button, no settings row, no line that mentions pings.
- Second gate, ours: a queue entry is written only after the client reports a closed prompt with an accept **and** a second `CanPromptOptInAsync` that now answers false. A forged report gains nothing, because Roblox drops a send to anyone who has not opted in.
- Everything a ping says is also in the game on the next visit (the "Hatch egg!" chip). Nobody misses anything by not getting one.
- **Check at build:** read the current Experience Notifications page for the exact eligibility rule, the string's length limit and whether `{experienceName}` is required. If the docs do not say `CanPromptOptInAsync` is false for under-13s, stop and tell me.

### Numbers

| Rule | Value |
|---|---|
| Pings per user per day | 1 (Roblox's limit, and one queue key per user) |
| Pings per user per week | 3 |
| Unanswered in a row | after 3 pings with no join between them, stop until the player next joins |
| Quiet hours | none sent from 21:00 to 08:00 in the player's local time |
| Local time | a whole-hour UTC offset the client reports at the tuck. No offset, no ping |
| Due time | the later of the egg's ready time and the next 08:00 local |
| Stale | an entry more than 24 h past due is deleted unsent |
| While online | never. The entry is written at leave and deleted on join or on the hatch |
| The ask | at most twice per save, at least 3 game days apart, never again after a second "No thanks" |
| Sender | the cron outside Roblox, every 15 min, and nothing else. It deletes the entry before it sends, so a ping is missed rather than doubled |

What may ever use the one daily slot, highest first: (1) an egg is ready; (2) a friend's treat is waiting (slice 11 v2, its own string, later). Nothing else, ever: not a beaten score, not a day milestone, not "your pet misses you".

### Copy

In the game:

| Key | English | Max |
|---|---|---|
| `ping.ask.title` | `Want a ping when it hatches?` | 34 |
| `ping.ask.sub` | `One Roblox notification when your egg is ready. Nothing else.` | 68 |
| `ping.ask.yes` | `Yes, ping me` | 14 |
| `ping.ask.no` | `No thanks` | 12 |
| `ping.on` | `Done! One ping when your egg is ready.` | 44 |

Creator Hub strings (Spencer creates them; shown to him before they go in):

| Id | English | Max |
|---|---|---|
| `egg` | `Your Bonus Egg is ready to hatch!` | 60 |
| `pal` | `Your new pal is ready to hatch!` | 60 |
| `treat` (later) | `{userId-friend} sent your pal a treat!` | 60 |

- No pet name in a ping. Parameters are not translated, and a name is one more thing to get wrong on a lock screen.
- If Creator Hub requires `{experienceName}`, add " in {experienceName}" to each.
- Launch data: `{"k":"nest"}` or `{"k":"treat"}`, read through a whitelist like `Invite.parseLaunch`. It is a label, never an identity.

### Look and sound

- The ask is the house glass card at the come-back slot: bottom centre, above the HUD rail on a phone, never over the pet or the nest. The "?" pal or the egg sits on the left as on the Peek disc. One `TipChime`. It closes by itself after 12 s, which counts as "not asked", not as a "No".
- No sound, badge or dot in the game for a ping that was sent.

### Must never happen

- An under-13 seeing the ask, or any trace of the feature.
- Anything gated on opting in, or a reward for opting in.
- A ping while the player is in the game, at night, or about a thing that is not really waiting.
- "Hurry", "last chance", "don't miss", a countdown, or a general "come back" to a lapsed player.
- Two senders. A key in the repo. More stored per user than the id, the due time, the kind and the offset.

**Rides on:** `NestHost` (the tuck and `readyAt`), `NestState`, `Invite.MessageIds` (copy it as `Pings.MessageIds`), `Invite.parseLaunch`, `ReturnVisit` field 3 (`ping`), `NestLead`, the OrderedDataStore pattern in `DeckDailyBoard`, `NoticeCards`.
**Events:** `PingAsk` folds into `Onboard` (shown, yes, no, accepted). `Return` field 3 = `ping`.
**Test:** specs for the due-time rule, the caps and the whitelist; a dry-run mode on the sender that logs instead of sending. `/ping due` on the beta prints the entry it would write.
**Size:** S-M in the game. M for the sender and its host. M-L in all.
**Why third:** it is the only thing on this list that reaches a player who is not in the game. It ranks below 1 and 2 only because it cannot go live on our work alone.

---

## 4. Slice 10: Friend Egg + Mailbox (note only)

Already planned: `artifacts/retention-2026-12-03/SLICE7-PLAN.md`, section "Slice 10", with the architect's rows 10.1 to 10.7, which win. Switch `invitereward`, **default off** until Spencer answers the five questions (ROADMAP "Decisions for Spencer") and publishes the Referral Rewards banner the same day. The Friend Egg is an Outfit Egg with its odds shown, and it cranks at the machine. Nothing to add, except: build `Mailbox.lua` so slice 11 v2 can add a `treat` kind without touching the invite path.

---

## 5. Slice 13: more guests (13a your other pal, 13b friends' pals)

Slice 13 is now a skin swap. V1's guests already walk a shared schedule; this only changes **who a slot looks like for one viewer.** The server's stage, the spots and the motion stay the same for everyone.

### 13a. Your other pal (new idea; not in the old plans)

Switch: Alive `guestmine` (`alive_guestmine`). Default off on live, on for the beta (`Alive.BetaDefaults`). Needs `guests`.

- **Sees.** From day 2 most players own two pals, and one of them is in a menu. With this on, the pal that is not with you wanders the garden as one of the guests: your Bunny, in its own paint and hat, napping in the sun while the Bear follows you.
- **Tap it.** Its own inspect card, with one line, "Playing in the garden while {other} is with you.", and one button, "Switch pal", which opens the Pets selector that exists.
- **Numbers.** One slot, the viewer's first. Each viewer sees only their own. With three or more pals, the one not equipped for longest. It follows every guest rule (40 and 90 stud animation steps, at most 4 walking, no collision, no particles).
- **Never.** No heart marker (only the pet with you has it). It never follows, never earns, and is never missing from the selector because it is "out". No change to the save.
- **Why.** The first thing a player earns by coming back is a second pal, and today it vanishes into a list. This puts it in the world for free. Reaches every day-2 player with no friend needed.
- **Size.** S. Rides on `GuestClient` (appearance override per slot), `GardenClient:appearance`, `PetInspect.openGuest`, `CompanionsHub`.

### 13b. Friends' pals

Switch: Alive `guestfriends` (`alive_guestfriends`). Default off on live, on for the beta. Needs `guests` and the PalCard writer (12a).

- **Sees.** Up to two guests are a Roblox friend's real pal, in its real look. Unlabelled, like every guest. Tap one: the card is headed "{name}'s {pet}" with Say hello (the local wave) and, when slice 11 v2 is on, Give a treat.
- **Numbers.** At most 2, the viewer's next slots after 13a. Only friends whose card is under 30 days old. Never a friend who is in this server (their real pet is here). Picked by a hash of the day, so they are the same two all day. On a slow phone (3 guests): your other pal, one friend, one regular.
- **Never.** A username or an avatar over a pet. A line that says the friend "is here". A stranger's pal shown by name.
- **Size.** S-M after 12a. Rides on `GuestClient`, `PetInspect.openGuest`, the PalCard read.

### Not building: Top today pals as guests

Spencer approved this on 2026-12-03, when the garden was empty. The 24 regulars now fill it. A Top today pal would be one more unlabelled pet a player cannot tell from a regular, bought with DataStore reads and a stranger's display name on a card. It adds cost and nothing a player can see. **I recommend dropping it; it reverses an approval, so it is on Spencer's list.**

### Copy

| Key | English | Max |
|---|---|---|
| `guest.mine.title` | `Your {pet}` | 24 |
| `guest.mine.line` | `Playing in the garden while {other} is with you.` | 56 |
| `guest.mine.switch` | `Switch pal` | 12 |
| `guest.friend.title` | `{name}'s {pet}` | 30 |

Sound: none new. Guests keep the one-voice rule.

---

## 6. Slice 12: PalCards (12a) and the Pals screen (12b)

### 12a. The PalCard writer (build now)

Switch: Onboard `palcard` (`onboard_palcard`). **Default on with the build,** like `invitedby`: cards need weeks to pile up before anything reads them, and nothing is shown.

- **The card.** DataStore `PalCard_v1`, key `u_<userId>` (the user id in the key, so a deletion request is one key). At most one write per 5 minutes, only when something on it changed, and once at leave.
- **What is on it:** the equipped pet's id, paint, shine, outfit and charm ids, its name as `NameCatalog` piece ids, total level, the Days count, today's Daily best with its game day, and the write time. Under 300 bytes.
- **Never on it:** Stars, purchases, what the player owns but does not wear, play time, any text a player typed (there is none), the display name (read it live from Roblox when shown).
- **Size.** S. Rides on `HatchProgress`'s publish, `PetAppearance`, `DeckDailyBoard`'s pcall pattern, `GetRequestBudgetForRequestType` (keep a reserve for save loads).

### 12b. The Pals screen (build last)

Switch: Onboard `palsapp` (`onboard_palsapp`). **Default off**; on for the beta.

**Be honest about what it adds.** Friends' Daily scores are already on the friends board and in "Beat Sam". Compare already exists on the inspect card for any pet in the server. With 13b, a friend's pal already walks the garden. What is left for this screen is one thing: seeing the pals of friends who are offline, in a list. For a game where almost nobody has a friend who plays, that is an M-sized build for close to no one. Build it when invites show friends arriving, or last in this run.

- **Where.** There is no app grid on the Pocket Deck. The Companions header's Invite button becomes "Pals"; the Invite button moves inside the screen.
- **Sees.** A row of cards that scrolls sideways. "My card" first (what friends see of you), then friends in this server, then the rest by newest card. Each card: the pal's portrait in its real colours, its name, "Day 12", "Lv 48", and today's Daily score if there is one. A small "Here now" tag only for a friend in this server.
- **Tap a card.** The inspect card with Compare and, when the friend is in this server, "Find {name}" (the trail that exists) and Give a treat.
- **Empty.** "No pals here yet. Invite a friend?" with the Invite button.
- **Numbers.** Cards 132 x 176 px (phone 112 x 150), 8 px apart. Up to 25 friends, read 4 at a time, the first 8 first, cached for the session. Cards older than 30 days are left out. Portraits build 2 a second.
- **Sound.** `UIClick` and the Kit slide. Nothing new.
- **Never.** A last-seen time or any online status beyond "Here now" in this server. A winner banner on Compare. A wallet, purchases, or a list of what a friend owns. Non-friends. Free text. A "Join" teleport (Roblox's own friends list does that).

| Key | English | Max |
|---|---|---|
| `pals.title` | `Pals` | 8 |
| `pals.mine` | `My card` | 10 |
| `pals.level` | `Lv {n}` | 8 |
| `pals.daily` | `Daily {score}` | 16 |
| `pals.here` | `Here now` | 10 |
| `pals.empty` | `No pals here yet. Invite a friend?` | 40 |
| `pals.loading` | `Finding your pals…` | 24 |
| `pals.error` | `Couldn't reach your pals. Try again later.` | 48 |

**Rides on:** `CompanionsHub`, `DeckKit`, `PetPortrait`, `PetInspect` (Compare, `openGuest`), `InviteClient`, the `dailyFriends` limiter.
**Events:** `Pals` (f1 opened, card, compare). One new name.
**Size.** M.

---

## 7. Slice 14: Together

Switch: Onboard `together` (`onboard_together`). **Default off**; on for the beta. Spencer approved the bonus on 2026-12-03 (+1 Star a round, 5 a day).

- **Sees.** When a Roblox friend is in the same server, a two-heart "Together" badge sits in the HUD rail, and once a session a line says: "{name} is here! Rounds pay +1 ★ together." Each deck round's results get a stamped line, "Together +1 ★", until the day's five are used; then, once, "Together bonus: all 5 today!". Play date and Dash results get a "With a friend" stamp and no Stars.
- **Numbers.**
  - +1 Star per finished deck round, at most 5 a game day (`together = {day, n}`, the `days` pattern).
  - The friend must be in the server when the round ends. One friend is enough; more adds nothing.
  - The round must have run 30 s or more and scored above 0.
  - Friendship from `IsFriendsWithAsync`, cached per pair for the session. An error counts as "not friends".
  - The Star is added inside the round's own payout write, never a second write.
- **Look and sound.** The stamp lands like the daily stamp: a 6-degree tilt, the stamp thunk that exists, one light haptic tick. Pink two-heart icon, the Days heart colour. The badge is still: no pulse, no glow.
- **Never.** A bonus for strangers or guests. A "play with a friend to earn more" line on a solo result (the three invite offers that exist are enough). More than 5 a day. Any penalty or greyed-out bonus when alone.

| Key | English | Max |
|---|---|---|
| `together.badge` | `Together` | 10 |
| `together.toast` | `{name} is here! Rounds pay +1 ★ together.` | 48 |
| `together.result` | `Together +{count} ★` | 20 |
| `together.done` | `Together bonus: all 5 today!` | 32 |
| `together.stamp` | `With a friend` | 16 |

**Rides on:** the round payout in `HatchProgress`, `DeckResults` / `DeckResultsInPlace`, `DashResults`, `HudChips` (priority below the egg ticket), `StampCardView`'s stamp, `InviteHost`'s friend check.
**Events:** `DeckRoundStart` field 3 gains `together`. No new name.
**Test command:** `/together reset`. Needs the second account.
**Cut from the old plan:** the "first time together" sticker on both Pal Cards (needs 12b); free private servers are a Creator Hub setting, on Spencer's list.
**Size.** S.
**Why build it at all:** co-play days are a named Home ranking signal, and it is a day's work. It will pay nobody until invites land.

---

## 8. Slice 11: treats

Switch: Onboard `treats` (`onboard_treats`). **Default off**; on for the beta. v1 is the same server only. v2 (an offline friend) waits for slice 10's Mailbox.

**Does it repeat something?** Partly. Say hello is already a reward-free tap on another pet, and Play dates already pay two players for playing together. What treats add is the only thing a player can do **for a friend who is not here** (v2). v1 alone is a nicer Say hello.

### The player sees

1. On a friend's pet, the inspect card's second button is "Give a treat". Compare moves to a 44 px icon beside the close button, for friends only.
2. My pet trots to theirs and drops a leaf-wrapped snack (slice 9's bundle, smaller). Their pet sniffs it and eats it with the five-bite snack that exists.
3. The friend gets a rail line, "A treat from {name}!", with a "Thanks!" button. It opens three stickers: a paw, a heart, a star. One tap.
4. The sticker pops over both pets for 2 s, and I get "{name} says thanks!" and a burst of hearts.
5. v2: the friend is not here. Their pet is holding the bundle when they next join, and the same line shows.

### Numbers

| Rule | Value |
|---|---|
| Send | 3 a day, 1 per friend per day (`treats = {day, sent = {}}`) |
| Receive, paid | 5 a day: +2 Stars and +6 Heart XP each (`XP.care`). 10 Stars a day at most |
| Receive, extra | waits for tomorrow; the Mailbox holds 10 |
| Sender gets | +1 Bond XP, and the thanks. No Stars |
| Who | Roblox friends, both with a save, the sender's account 7 days or older |
| Range (v1) | both pets within 40 studs; mine walks at most 6 s, then hops |
| Thanks | once per treat, any time that session (v1) or at the claim (v2) |

The treat is made on the spot. Nothing a player owns or bought ever moves.

### Look and sound

- The bundle is slice 9's, at 0.6 scale, tied with a pink twist (one part). The three stickers are 48 px billboards made from art that exists: the trail's paw print (`TrailGlow`), the Days heart and the wallet star (`WalletStar`). The deck's old stickers are retired (`DeckStickers`), so nothing comes from there.
- Sound: a leaf rustle on the drop, the snack's own bites, a two-note happy coo from the eater. Thanks: a sticker pop and the hearts chime. Haptics: a light tick for the giver on the drop and for the receiver on the first bite.

### Copy

| Key | English | Max |
|---|---|---|
| `treat.give` | `Give a treat` | 14 |
| `treat.sent` | `Treat sent to {name}'s pal!` | 36 |
| `treat.got` | `A treat from {name}!` | 28 |
| `treat.thanks` | `Thanks!` | 10 |
| `treat.thanked` | `{name} says thanks!` | 28 |
| `treat.limit` | `That's all your treats for today.` | 40 |
| `treat.friendLimit` | `{name}'s pal has had your treat today.` | 48 |
| `treat.far` | `Come a little closer.` | 24 |

### Must never happen

- An owned or bought thing changing hands. Stars to the sender. A treat between non-friends.
- Typed text, or more than the three stickers (SOCIAL-DESIGN's wave is now a paw: no wave art exists).
- A treat that pays a guest's owner, or one given to a regular for Stars.
- A dropped treat when the Mailbox is full: the sender is told the limit and nothing is spent.
- A treat ping before slice 8 is live with its own string.

**Rides on:** `PetInspect`, `PetHello`'s request shape and server checks, `SnackEating`, `SnackModel`, slice 9's bundle, `BondState`, `StatState` (Heart), `InviteHost`'s friend check, `NotificationRail`, `TrailGlow`, `WalletStar`; v2: `Mailbox.lua`.
**Events:** `Treat` (f1 sent, opened, thanks; f2 here or mail). One new name.
**Test command:** `/treat reset`. Needs the second account.
**Size.** v1 S. v2 S on top of slice 10.

---

## Assets wanted (all our own)

| Asset | For | How |
|---|---|---|
| The leaf bundle and its five fillers | slices 9 and 11 | Parts in code plus `Bear__CharmLeaf`. No new mesh |
| `Bear__CharmSun` | day 30 | Blender, from `scripts/build_bear_charm_leaf.py`. Separate job |
| `away_mm.wav` (the muffled coo) and `away_rustle.wav` | slices 9 and 11 | `scripts/synth_*.py`, the pet-voice and hatch families |
| Two-heart icon, 2 sizes | slice 14 | Drawn from the Days heart, UI frames only |

I owe a render review of each: the HUD chip at 320 px, the pet's goodbye bubble, the bundle in the pet's mouth day and night, the ping ask card, the Together stamp, the friend inspect card with three actions, the Pals row on a phone.

---

## Decisions only Spencer can make

1. **Pings: three things.** (a) Create the notification strings in Creator Hub for both universes: "Your Bonus Egg is ready to hatch!" and "Your new pal is ready to hatch!" (public text; OK the wording first). (b) Create an Open Cloud key (ordered data store read/write, user notifications) and paste it into the host. (c) OK the Cloudflare Worker cron as the host. Until all three, `pings` stays off and no player is asked.
2. **Pings: where to prove it.** If the beta universe is not eligible to send, the first real ping is on live, to your own account only. OK?
3. **Drop Top today pals as guests.** You approved it on 2026-12-03; the regulars now do the job. OK to drop?
4. **Your other pal roams the garden (13a).** A new idea. On for the beta. OK for live later?
5. **Day 30's Sunny charm** needs a new Blender mesh. Build it now, or let day 30 wait?
6. **Away finds pay Stars:** 2, 3 or 5 once a day, capped at 24 hours away. New Stars income; OK?
7. **Together and treats** add Stars too (+5 a day and up to +10 a day, friends only). Together was approved; treats' +2 was in the design you approved. Confirm both stand.
8. **Free private servers** (Creator Hub setting), so friends can find each other.
9. **A second account,** a Roblox friend of yours with beta access. Without it, slices 10, 11, 13b, 14 and the Pals screen cannot be in your test pass. (Already question 5 of slice 10.)
10. **Slice 10's five questions,** unchanged.
