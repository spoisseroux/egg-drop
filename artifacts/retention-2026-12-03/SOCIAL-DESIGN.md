# Social and streak layer: creative and UX scope

Fable, 2026-12-03. Design only. Nothing built; no code, Studio, ads or listing touched. Follows `RESEARCH.md` (same folder), whose nine items Spencer approved. Opus scopes the engineering for those; this covers only friends and streaks.

**[guess]** marks inference. API facts are from the Creator Hub pages listed at the end; anything I could not confirm there says so.

## The honest frame

- About 13 players a day, nearly all from ads, most with **no friend in the game**. A friends feature that needs a friend who plays will reach very few people at first.
- So the order is: things that work alone first (Days together), then things that bring a friend in (invite), then things that need a friend who already plays (treats, Pals app, visiting pals).
- Why do it at all: Roblox's Home ranking counts **intentional co-play days** and play days per user, and its retention guide names social mechanics as the D30 lever. Friends who arrive by invite are also the only free traffic we can make ourselves.
- There is no measured Roblox evidence that a login streak lifts D1. The one A/B I found showed nothing. So the streak here is small and cheap, and it rides the pet, not a reward calendar.

## What already exists (built on, not rebuilt)

Daily deck boards with a friends board (25 friends), the weekly Daily egg, the 05:00 UTC day clock, the stamp card, the daily rack, This week, Bond levels, the inspect card with a Stats tab (`PetInspect`), Play dates, pet hellos, and the rare-hatch chat line. Other players' pets already walk the shared garden.

One shared piece is new and comes from retention item 7: **the notification sender**. Roblox allows one notification per user per day per game, so every feature below shares one slot. Priority, highest first: (1) Bonus Egg ready, (2) a friend sent a treat, (3) a friend beat your Daily score. Never more than one. Under-13 accounts get none; everything also shows in the game on the next visit.

---

## 1. Days together (the streak)

**Sees and taps.** A small chip by the pet's name: a heart and "Day 5". It counts the days the player has visited, per save. It only goes up. Tapping it opens a card: this week's seven pips (the stamp card's own stamps, not a second system), the next milestone, and one line: "Come back tomorrow: Day 6." On the first join of a day the pet runs over, the chip ticks up with a chime, and the stamp is one tap away.

**No break, no loss.** A missed day does not reset anything. The pet says "I missed you!" and the count carries on. House words: "days", never "streak".

**Reward and limits.** Milestones pay eggs, never Stars piles, so colours still come from eggs:

| Day | Gift |
|---|---|
| 2 | the second pal (retention item 8) |
| 3 | a free Toy Egg |
| 7 | a free Paint Egg (replaces the pet on stamp seven, as agreed in item 8) |
| 14 | a free Outfit Egg |
| 30 | the "30 days" charm, earned only, never sold |

One count per game day on the existing day clock. Nothing to farm: it is per account and needs real days.

**API.** None. Save field plus `DailyContracts.dayOf`.

**Effect.** D1: small by itself. D7: modest **[guess]**. Its real job is to give the end-of-session card one clear line and to put a date on the next gift. Evidence is weak (the Bad Cat A/B showed no lift from daily rewards), which is why it is sized S and adds no new reward loop.

**Size.** S (chip, card, counter), plus the milestone grants riding the existing free-egg path.

**Proof.** `DayCount` (value = day number) on the first join of each day; the share of Day 1 players who log Day 2, 3 and 7. `MilestoneEgg_<day>`.

**Spencer's call.** A true "in a row" count with one free rest day a week is the alternative. I recommend against it: a broken streak is the usual day a kid quits for good.

---

## 2. Invite a friend

**Sees and taps.** Three places, each at a happy moment, never a wall:
1. Right after the second pal hatches on day two: "Show a friend your new pal?" with an Invite button.
2. An Invite button on the Pals app (section 4).
3. At the Pet Park when alone: "Play dates need two pals. Invite a friend?"

The button opens Roblox's own friend picker. The friend gets a Roblox invite. When they join, they land beside the inviter, and both pets run to each other and wave.

**Reward and limits.** A **Friend Egg** each: a free Outfit Egg with its odds shown.
- The friend gets theirs at "Tutorial complete".
- The inviter gets theirs only when the friend **comes back on a second day and hatches their own second pal**. This pays for a friend who stayed, and it is the alt-account gate: an alt costs two real days.
- Also required: the two are Roblox friends (checked on the server), the friend's save is new, the friend's account is at least 7 days old, one rewarded friend per day, three in total.
- An invite to someone who already plays pays nothing but still works.

**API.** `SocialService:CanSendGameInviteAsync` then `PromptGameInvite` with `ExperienceInviteOptions` (`PromptMessage`, optional `InviteUser`, `LaunchData` up to 200 characters, `InviteMessageId` for custom invite text, which must contain `{experienceName}`). On join, `Player:GetJoinData()` gives `LaunchData` and `ReferredByPlayerId`; launch data can arrive a few seconds late. Roblox's Friend Invite Reward System adds a reward banner in Creator Hub (Engagement > Referral Rewards) with an optional per-inviter limit; the banner must match what the game really gives, and only one can be live.
**Caveats.** Referral links are not limited to friends, so the server must check friendship itself. The game never rewards posting outside Roblox; this is Roblox's own invite only.

**Effect.** D1/D7 for the inviter: small. For the invited friend: much better than an ad player **[guess]**, because someone they know is standing there. Co-play days are a named Home ranking signal. Volume will be tiny until daily players are in the hundreds.

**Size.** S for the prompt and landing. M with the day-two reward gate and the banner.

**Proof.** `InviteShown_<place>`, `InviteSent`, `JoinedByInvite`, `FriendEggInvitee`, `FriendEggInviter`. Creator Hub: plays from the Friends source, and D1 by source.

**Spencer's call.** The banner and any custom invite line are public text. Draft: "{displayName} wants you to meet their pal in {experienceName}!"

---

## 3. Treats for a friend's pal

**Sees and taps.** On a friend's pet (in the garden, on the Pals app, or a visiting pal) the inspect card gets one button: "Give a treat". The player's own pet trots over and drops a wrapped snack. The friend sees it at once if they are here. If not, their pet is holding it when they next join: "A treat from Sam!" They tap, the pet eats, and a one-tap "Thanks!" sends hearts back. No typing anywhere: three stickers only (wave, heart, star).

**Reward and limits.**
- The treat is **made on the spot**, not taken from the sender's things. Nothing owned or bought ever moves between players, so this is not trading.
- Receiver: +2 Stars and a little Heart XP for the pet. Sender: the thank-you hearts, and +1 Bond XP. Nothing else.
- Send up to 3 a day, one per friend per day. Receive up to 5 a day (10 Stars at most, about one deck round). Extra treats wait for tomorrow; the mailbox holds 10.
- Roblox friends only, both must have a save here, sender's account 7 days or older.

**API.** Friend check on the server (`Players:GetFriendsAsync`, already used for the Daily board; the page I read gives no rate limit, and the code caps at 25 friends and four fetches at once). A mailbox in a DataStore for offline friends. Optional ping through the shared sender: "{displayName} sent {pet} a treat!" Roblox drops a notification that names a non-friend, and under-13s get none.
**Caveats.** No free text. No paid or random items change hands, so the paid-item trading policy flag does not apply; confirm that reading in review. This replaces "Lucky Blossoms" in the v4 scope (same idea, simpler).

**Effect.** D7 more than D1. A treat waiting is a personal reason to open the game, and a personal, actionable message is exactly what Roblox's notification guidelines ask for.

**Size.** S for same-server treats. M with the mailbox. The ping is free once the sender exists.

**Proof.** `TreatSent`, `TreatOpened`, `TreatThanks`; `Return` with "treat waiting"; ping CTR in the Notifications tab.

---

## 4. The Pals app (friends' pets and stats)

**Sees and taps.** A new app on the Pocket Deck: **Pals**. A scrolling row of friend cards, friends who play first. Each card: the friend's pal in its real colours and outfit, the pal's name, "Day 12", its level, and today's Daily score if any. Tap a card for the full Pal Card (the existing inspect card and Stats tab) with three buttons: Give a treat, Compare, Join (if they are online here).
- **Compare** puts the two pals side by side, stat by stat, with the taller bar wiggling. No winner banner. It is for showing off, not ranking.
- **My card** is first in the row: what friends see of you.
- Empty state: "No pals here yet. Invite a friend?" with the Invite button.

**Reward.** None. It is a window.

**Limits and API.** Each player publishes a small public card on save: pet look, pet name (names come from the Names Egg, so no free text), levels, day count. No wallet, no purchases. Read for up to 25 friends, a few at a time, cached for the session. `Players:GetFriendsAsync` for the list.

**Friend challenge on the Daily (cheap, do first).** The Daily picker shows one line when a friend has a score: "Beat Sam: 1,950". It rides the friends board that already exists. With the sender: "{displayName} beat your Daily score!", at most once a day and last in the queue.

**Effect.** D7 and later **[guess]**. The compare view and the Daily line give the stats and the Daily a person to aim at.

**Size.** S for the Daily line. M for the app and the public card.

**Proof.** `PalsOpened`, `PalCardViewed`, `CompareOpened`, `DailyBeatFriend`; Daily rounds per player when a friend's score is shown against when it is not.

---

## 5. Visiting pals

**Sees and taps.** One or two friends' pals wander the player's garden even when the friend is offline, each with a soft tag: "Sam's Blip". They sniff the player's pet, nap, chase a leaf. Tap one for its Pal Card and the treat button. When the real friend is in the server, their real pet is there instead.

This fixes the quiet garden. With 13 players a day a new player often has the "lively shared garden" to themselves.

**Reward.** None directly; treats go through section 3.

**Limits and API.** Built from the same public card as the Pals app. Friends only, two at a time, swapped every few minutes. No chat, no trade.

**Effect.** First-session feel for players with friends; D7 through treats **[guess]**.

**Size.** M to L (spawning a pet from card data, wander rules, tags).

**Proof.** `VisitorSeen`, `VisitorTapped`, treats sent from a visitor.

**Spencer's call.** Players with no friends here still get an empty garden. Option: fill with pals from today's "Top today" Daily board, tagged with the display name the board already shows. I lean yes, friends first.

---

## 6. Play together (later)

- **Friend in the garden.** While a Roblox friend is in the same server: a "Together" badge and +1 Star per deck round, at most 5 a day. Small enough that an alt is not worth it. Spencer's call (it touches Stars income).
- **Play dates and the Dash** already work for two. Add a "with a friend" stamp on the result, and a first-time-together sticker on both Pal Cards.
- **Free private servers**, if not already on, so friends can find each other.

Size S each. Effect: co-play days, a Home ranking signal. Proof: `TogetherRound`, sessions with a friend present.

---

## Not doing

- No trading, no gifting of owned or paid items, no free text.
- No reward for anything outside Roblox.
- No streak that breaks, no "last chance" timers, no ping that is really an ad.
- No Stars gifts between players (one wallet, and it would be farmed).

---

## Build order, merged with the retention plan

| Order | What | Size | Rides on |
|---|---|---|---|
| 1 | Retention 1 to 6 (funnel, petting, gift in place, tuck early, handoff) | | unchanged; nothing social goes ahead of these |
| 2 | **Days together** chip and card; milestones | S | ships with retention 8 (day two pal), so day two has a number and a gift |
| 3 | **Invite** at the day-two hatch; landing beside the friend | S | retention 8 |
| 4 | **"Beat Sam" line** on the Daily picker | S | existing friends board |
| 5 | Retention 7 (the sender) with the three-level priority built in | M | |
| 6 | **Invite reward** (Friend Eggs, day-two gate, Creator Hub banner) | M | 3 and retention 8 |
| 7 | **Treats**: same server, then mailbox, then the ping | S then M | 5 |
| 8 | **Pals app** and the public card; Compare | M | |
| 9 | **Visiting pals** | M to L | 8 |
| 10 | Together bonus, friend stamps | S | |

Steps 2 to 4 are cheap and safe to do now. Steps 6 to 10 pay off only once there are friends to find, so read the invite numbers first.

## Needs Spencer

1. Days together as a count that never breaks (recommended), or a true in-a-row streak with a rest day.
2. Milestone eggs on days 3, 7, 14 and the day 30 charm.
3. Friend Egg as the invite reward, the three-friend cap, and the inviter being paid only when the friend returns.
4. The referral banner and invite line (public text).
5. Treats replacing Lucky Blossoms in the v4 scope.
6. Visiting pals from the Daily board when a player has no friends here.
7. The +1 Star "Together" bonus.

## Sources

- Invite prompts (`PromptGameInvite`, `ExperienceInviteOptions`, launch data 200 characters, custom invite text): https://create.roblox.com/docs/production/promotion/invite-prompts
- Friend Invite Reward System (`ReferredByPlayerId`, banner, one-time and cooldown advice, links not limited to friends): https://create.roblox.com/docs/production/promotion/referral-system
- Experience notifications (13+, opt-in, one a day, friend mentions, guidelines): https://create.roblox.com/docs/production/promotion/experience-notifications
- `Players:GetFriendsAsync`: https://create.roblox.com/docs/reference/engine/classes/Players
- `AvatarEditorService` (`PromptSetFavorite`, used in retention item 5): https://create.roblox.com/docs/reference/engine/classes/AvatarEditorService
- Paid random items and the trading policy flags: https://create.roblox.com/docs/production/monetization/paid-random-items
- Discovery signals (co-play days, play days per user): https://create.roblox.com/docs/discovery
- Retention guide (social mechanics for D30): https://create.roblox.com/docs/production/analytics/retention
- Daily rewards A/B with no lift (one developer): https://devforum.roblox.com/t/do-daily-rewards-actually-keep-players-retention/3556728
