# Hatch a Handheld Pal v4: the Garden Board, the Album and the meta around them

**Status: scope for approval, 2026-12-01. Nothing here is built.** No code, save format, Studio place, Creator Hub setting, product or published build was changed. Live is public v1204. Every number marked **[PLACEHOLDER]** is a starting value to tune from play data. None of them is a measured fact or an outside benchmark.

It answers Spencer's ask (2026-12-01): take the meta layers that hold players in Monopoly GO (MGO) and wrap them around our merge-arcade core: *"take what makes people lose weekends to MGO, wrap it tightly in our merged/fenced/server-authoritative/fairness-first engine identity, and land it in a form where every core loop still feels cozy and toy-box-like, never casino-like."* His brief asked for ten sections (Design Philosophy Reference through Scope Cutlines) and open questions, and this doc keeps that order. Section 0 summarises the answers, and section 1 lists what exists today, as the house scope docs do.

**The source breakdown** was the takeaway paragraph in the ask. No separate document was attached. Its revenue figure is not checked here, and nothing in this doc depends on it.

Read for this pass:
- Docs: `AGENTS.md`, `TODO.md` (the post-v1204 roadmap), `V2-SCOPE-2026-11-19.md`, `GARDEN-STUFF-SCOPE-2026-11-21.md`, `CHAO-GARDEN-DIRECTION.md`, `SPRING-MEADOW.md`.
- Memory notes:
  - the gacha rule (2026-11-27);
  - all eggs crank;
  - all eggs in Hatch eggs;
  - testing unlocks everything;
  - the pet lives in the garden and the handheld gets more games.
- Code: a read-only map of `src/`, covering the modules named in section 1.

No mockups and no Studio session yet. Mockups come after the open questions are answered, so they draw the chosen options.

---

## 0. The answer in one place

| Spencer asked | Recommendation | Why |
|---|---|---|
| Garden as the board | **Garden Plots**: one personal row of 6 plots [PLACEHOLDER] on the Spring Meadow lawn. Each plot takes a landmark (pet house, pond, bench, gate, lantern, arch) built in 3 stages [PLACEHOLDER], each stage bought with Stars and built instantly. Filling every plot finishes a **garden tier**: a celebration, then the next themed **garden look** unlocks for good. Earlier looks stay selectable. | Spring Meadow is shared by up to a full server, so personal building has to happen in a "your view" layer (section 3.1). That decision drives the whole section. |
| Landmark bonuses | **Speed-to-cap only, never past a cap.** For example: a finished pond near your pet makes garden finds appear a little sooner, but the 12 a day cap stays. A finished pet house adds more heart sparkles when petting. No bonus touches Stars, stat XP caps, odds or deck score. | Landmarks are bought with Stars, and Stars are sold for Robux, so any bonus that raises a cap is a paid bonus. |
| Collectible album | **The Album**: a new set of pages in the existing collection book (`BookView`). First album, **Seedlings**: 24 stickers [PLACEHOLDER] in two rows of 12. **Sprout Row** (the starter 12) gives a permanent pal finish, a badge and a ceremony. The full album gives a unique floating **Seedling charm** that follows your pet, plus a flat Star gift. | Reuses the book's silhouette atlas and milestones instead of a second catalog UI. A charm is evergreen and cosmetic and stacks with nothing, unlike a Star multiplier (section 4.5). |
| Random source | **Seed Packets**, not "nests": the Bonus Egg is already the Sleepy **Nest** (`Nest.lua`). A packet holds 2 stickers [PLACEHOLDER]. Odds are shown before opening, the roll happens on the server, a pity counter is always visible, and duplicates turn into a fixed Stars amount, rounded up. | Packets are never sold for Stars or Robux, so they are not paid random items. Anything sold for Stars counts as paid, because Stars are sold for Robux. |
| Fairness overlay | **Defined here as a named standard** (section 4.4). The code has no "fairness overlay" yet; the term comes from Snack Attack. The pieces exist: `OddsText`, the disclosure views, `PaidRandomPolicy`, `RareGuarantee`. v4 gathers them into one component every random surface uses. | One component means one place to get it right. |
| Sources | Six sources, each with a daily cap (section 5), so a session usually ends with something still pending. The existing `TomorrowStrip` ("Coming up") shows what tomorrow brings. | |
| Friend gifts | **Lucky Blossoms**: once a day, gift a blossom to a friend in the same server. Both players get the blossom buff, +5 points on the round packet chance today [PLACEHOLDER], up to 3 stacked [PLACEHOLDER], and both see "You and Sam both got Lucky Blossoms today!" | **There is no friend or gifting code today.** The daily gift flow in the ask is Snack Attack's. This is new work, so v4 starts same-server only (section 6). |
| Events and tournaments | A weekly rotation on the existing `ThisWeek` calendar: **Chain Week, Tidy Week, Cuddle Week and Bloom Week** (a server-wide goal). Each has a personal milestone track that anyone can finish, with an exclusive event sticker at the end. Tournaments are friend boards first, global boards later. | **No leaderboards exist today.** Rank-only prizes are cosmetic ribbons, never album completion (section 7.3). |
| Monetization | Cosmetics only, inside the existing gacha rule: landmark skins and garden looks come from a **Garden Egg** for Stars, with odds shown, plus the free pass track and events. A **Garden Club** season pass has a full free track and a premium track. Nothing anywhere sells packets, blossoms, pity, odds or caps. | The brief's direct Robux cosmetic bundles would reverse the 2026-11-27 gacha rule and the 2026-12-01 decline of direct packs. **That is question 1.** |
| Engine | New sub-records inside the fenced `HatchProgress` record (`AlbumState`, `PlotState`, `BlossomState`, `EventState`). They are optional and additive, with no version bump, following the v11 rule. Every Star move goes through `transact`. | No parallel currency and no second save. |
| When | **After the Dec 8 read and the drop-off fix (roadmap steps 1–3).** The Album is v4.0. Plots and the second garden look are v4.1. Blossoms and events are v4.2. Boards are v4.3. The season pass waits for hundreds of daily players (roadmap step 6). | It is all retention work, and the roadmap puts retention first, after the numbers are read. |

---

## 1. What exists today (checked 2026-12-01)

| Fact | Where |
|---|---|
| Stars and nearly all progress live in one fenced record. Stars are the field `state.nectar`. Every credit or debit goes through `transact(...)`, which takes a lease, then runs revision checks, then records an operation id. An ambiguous write keeps the same random draw on retry. | `server/HatchProgress.lua` |
| The save is schema v11. New fields are "optional, additive, no version bump". Each sub-record has its own `*State` module with `valid`/`apply`/`proof`. | `HatchProgress.lua`; `BondState`, `StatState`, `FindsState`, `RackState`, `QuestState`, … |
| Receipts: a 64-entry purchase id ring, so a repeat returns `AlreadyGranted`; `NotProcessedYet` after 15 s. | `server/PurchaseState.lua`, `server/StoreService.lua` |
| Companion eggs: rare guaranteed after 7 misses, and duplicates refund half the price in Stars. | `shared/EggCatalog.lua` (`RareGuarantee=7`, `DuplicateRefund=0.5`) |
| Item eggs, the daily rack (owned items leave the pool), the Sleepy Nest (Bonus Egg) and gift eggs. | `LookEggCatalog`, `StatEggCatalog`, `DailyRack`, `Nest.lua`, `GiftEggs.lua` |
| Odds text and disclosure views. Paid-random policy fails closed: a restricted player gets a fixed, shown next item. | `shared/OddsText.lua`, `StatEggOdds`, `RackShop`, `server/PaidRandomPolicy.lua` |
| The collection book: six pages, milestones at 25/50/75/100%, a silhouette atlas for unowned items. | `client/BookView.lua`, `shared/BookCatalog.lua` |
| The celebration kit, plus the medal moment and reveal stages. | `client/CelebrationKit.lua`, `MedalView`, `RevealStage`, `RecapFeedback` |
| The garden: world v7; Spring Meadow is `World.Spring`; garden finds (about 24 spots, 12 a day, Smarts XP); petting (+1 Star, 10 a day); day and night. | `HollowWorldLayout`, `Finds`, `FindsState`, `PetContact`, `HollowClock` |
| Saying hello to another player's pet; inspect card. | `server/PetHello.lua`, `client/PetInspect.lua` |
| Toasts, notice cards, the rare-hatch chat line, the "Coming up" strip. | `NotificationRail`, `NoticeCards`, `HatchAnnounce*`, `TomorrowStrip` |
| Weekly calendar: This Week, the weekly shelf, quest rotation, a stamp card ("No streak, no penalty"). | `ThisWeek`, `WeeklyShelf`, `QuestRotation`, `StampCard` |
| Deck round data: `score`, `peakChain`, `merges`, `maxTier`; tidy wins (`TidyBonus`). | `BoardConfig`, `BoardRoundSim`, `HeatPayout` |
| Store: `doubleStars` (299 R$) and `supporter` (99 R$) passes; Star packs; a once-per-player starter pack. | `shared/StoreCatalog.lua` |
| Medals exist, but badge ids are nil. BadgeService is never called. | `shared/Medals.lua` |
| **Not in the code:** friend APIs, gifting between players, leaderboards or OrderedDataStore, MessagingService, any "fairness overlay" component, a season pass, streaks. | |
| Specs use the house format, run in Studio from `ZZSpecs` copies. About 600 spec sources. | `scripts/*.spec.lua`, `src/*/ZZSpecs` |

---

## 2. Design philosophy reference

### 2.1 What we take from MGO, and what we don't

The breakdown's point is that the core can be simple; the layers around it do the holding. Mapping each MGO layer:

| MGO layer | v4 | Notes |
|---|---|---|
| Energy pacing (dice that refill) | **Rejected.** | The deck stays free to play as often as you like. Pacing comes from daily caps on *rewards*, never on *play*. No timers, no "wait or pay". |
| Random collectibles by rarity | **Yes: the Album and Seed Packets.** | Odds shown first, pity in the player's favour, odds never get worse as you near completion (section 4.3). |
| Social trading | **Replaced by Lucky Blossoms.** | Trading collectibles invites scams, chat pressure and value gaps. Blossoms give the "help each other" feeling with no item changing hands. |
| Attacks and raids | **Rejected.** | Nothing a player owns can be taken or damaged. Unchanged from the garden rules ("Nothing can be taken, blocked or held"). |
| Landmark building that completes into new locations | **Yes: Garden Plots and garden tiers.** | Instant builds. Bonuses limited to speed-to-cap. |
| Daily rewards, rotating events, tournaments | **Yes, all asynchronous.** | Built on the existing stamps, This Week and quests. No lobbies, no live versus. |
| Endless progression | **Yes, in steps.** | New albums and garden tiers ship as content drops. Nothing decays. |

### 2.2 The ground rules (they apply to every section)

1. **Play is never gated.** Rewards have daily caps; play does not. Nothing waits on a timer, and nothing is sold to skip a wait.
2. **Luck is earned, never bought.** No Robux or Stars path to packets, blossoms, pity, odds or caps, direct or indirect.
3. **Odds shown before the roll, the roll made on the server.** The client sends intent ("open"), never a result.
4. **Pity only helps.** Counters are visible, and odds never get worse because you are close to finishing.
5. **Duplicates feel mildly nice.** A fixed Stars amount, rounded up, never zero.
6. **Cosmetic or speed-to-cap only.** Nothing changes deck physics, score, Star payouts or stat caps. This repeats the V2 fairness rule (`V2-SCOPE` 2.3).
7. **Cozy, not casino.** No flashing "almost!" near-miss shows, no slot reels, no countdown pressure in the store, no loss framing. A packet opens like a seed packet tearing; it never spins.
8. **Single-player first.** Everything works alone. Friends make it better, and nothing waits for them.

---

## 3. The Garden as the Board

### 3.1 Where it lives: a personal layer on shared ground

Spring Meadow is shared: every player on the server walks the same lawn. MGO's board is personal. Three ways to square that:

| Option | How | For | Against |
|---|---|---|---|
| **A. "Your view" plots (recommended)** | Six fixed plot spots on the Spring Meadow lawn. Each client draws *its own* landmarks on them. A visitor sees their own garden there. Another player's garden shows on the inspect card's new **Garden** tab, a small diorama. | Fits any server size; no new place; cheap. | Two friends standing side by side see different houses. The garden feels slightly less "shared". |
| B. Tycoon-style yards | The server hands each player their own yard slice. | Everyone sees everyone's build. | Spring Meadow is 14×12 studs at the lawn, so a server's worth of yards does not fit. It means a new map area and server-placed props for every player. |
| C. A personal home place | A separate place per player, reached by teleport. | Unlimited room. | Splits players out of the shared garden that `CHAO-GARDEN-DIRECTION` is built around, and adds teleport flows and load times. L, and against the direction. |

Recommend **A** for v4.1, with B as a candidate later if Garden tabs get used a lot (question 2).

Rules for the plot layer:
- Landmarks are **client-drawn and non-colliding**. The pet walk map is server-owned, so plots sit off pet paths and off the 24 find spots, at least 6 studs from stations, as the garden rules already require.
- **Phone budget:** each finished landmark is ≤ 40 parts or one mesh [PLACEHOLDER]. Six landmarks at stage 3 means ≤ 240 parts, drawn only within 90 studs.

### 3.2 Landmarks and stages

Tier 1, **Spring Meadow** (6 plots) [PLACEHOLDER: names, art and order are Fable's call]:

| Plot | Landmark | Stage 1 → 2 → 3 | Cost per stage (Stars) [PLACEHOLDER] |
|---|---|---|---|
| 1 | Pet House | a crate → a cottage → a cottage with a lit window and a flower box | 30 / 60 / 100 |
| 2 | Lily Pond | a puddle → a pond → a pond with lilies and a frog | 30 / 60 / 100 |
| 3 | Bench | a log → a bench → a bench with a cushion and a lantern | 30 / 60 / 100 |
| 4 | Garden Gate | posts → a gate → an arched gate with vines | 30 / 60 / 100 |
| 5 | Lantern Post | a stake → a lantern → a double lantern that glows at night | 30 / 60 / 100 |
| 6 | Bird Bath | a stone → a bath → a bath with birds that visit | 30 / 60 / 100 |

**Tier 1 total: 1,140 Stars [PLACEHOLDER].** That is roughly 1–2 weeks for a daily player. V2 estimated about 900 Stars a week for an engaged player; that figure is a design estimate from 2026-11-19, not a measurement, and it needs re-checking against live sinks.

Tier 2 costs ×1.5 [PLACEHOLDER], tier 3 ×2 [PLACEHOLDER]. Stages build **instantly** on purchase: a short "pop-up" animation (0.6 s [PLACEHOLDER]), confetti from `CelebrationKit`, a crunchy build sound (Fable owns the audio).

Each purchase is one `transact` with an operation id: debit Stars, set `plot[i].stage`. A double tap or a retry cannot charge twice.

### 3.3 Bonuses (speed-to-cap only)

| Landmark (at stage 3) | Bonus [PLACEHOLDER] | Why it stays fair |
|---|---|---|
| Pet House | More heart sparkles when petting. Your pet naps in it sometimes. | Pure looks. |
| Lily Pond | Garden finds respawn 10% sooner while your pet is within 30 studs. | The 12 a day find cap and the Smarts XP cap are unchanged. You reach the cap a little sooner, never past it. |
| Bench | Sit with your pet: an idle cuddle animation. | Pure looks. |
| Garden Gate | Your pet greets visitors at the gate. | Pure looks. |
| Lantern Post | Night fireflies around your plots. | Pure looks. |
| Bird Bath | More birds land nearby. | Pure looks. |

Rejected: anything that raises petting Stars (the 10 a day cap), stat XP per action, packet odds, or deck payouts. The brief's "hearts gained while petting nearby" is kept as **visual hearts**. It is not Heart XP, because Heart is a stat that counts in pet competitions, and the landmarks are paid with Stars.

### 3.4 Finishing a tier: new garden looks

When stage 3 is reached on all six plots, the **garden tier completes**:
1. A ceremony through `CelebrationKit` + `MedalView`: the plots light up in turn, the pet cheers, a banner.
2. The next **garden look** unlocks for good.

A garden look is a **client-side theme of the whole shared garden, for you**: ground texture and colour, sky and fog, an ambient audio mood, swaps of tree and bush templates, lamp colour. Every look you have unlocked stays selectable in a **Garden looks** picker, which covers "old gardens remain revisitable". New plots then appear for the next tier.

| Tier | Look (working names, Fable to direct) [PLACEHOLDER] | Mood |
|---|---|---|
| 1 | Spring Meadow (today's garden) | Bright, birdsong |
| 2 | Autumn Orchard | Amber leaves, soft wind, apple trees |
| 3 | Snowglobe Hollow | Pale blue, gentle snow, chimes |
| 4 | Candy Blossom | Pink trees, sparkly air |

Every look must follow the ambient realism taste (textured, matte, believable surroundings so the pets stand out) and Roblox phone budgets. A look swaps materials and templates; it does not rebuild geometry. Each look is about one Fable art slice plus one implementation slice.

Visitors on the same server see their own look. Your inspect card shows your selected look as a chip.

---

## 4. Collectible Album engine

### 4.1 Structure

- **Album** = a set of **collections**. Each collection = **rows** of stickers.
- It lives in the **existing collection book** as new pages after the current six, with an "Album" tab at the top of `BookView`. It reuses the silhouette atlas, the milestone ribbons (25/50/75/100%) and the page-turn. It is **not** a separate catalog UI (question 3).
- First collection, **Seedlings**: 24 stickers [PLACEHOLDER]. A seed, then a sprout, then a bloom, each with a small face in the house sticker style. The theme fits the garden and "Hatch". Fable decides whether it should be seeds or tiny pocket toys after a sketch pass (question 4).
  - **Sprout Row**: 12 (the starter row).
  - **Bloom Row**: 12.

Rarities [PLACEHOLDER]:

| Rarity | Count in Seedlings | Card frame |
|---|---|---|
| Common | 12 | plain |
| Uncommon | 7 | silver edge |
| Rare | 4 | gold edge, shimmer |
| Sparkle | 1 | animated, its own sound |

Sticker states in the grid:
1. **Unknown**: a "?" tile. It belongs to a row not yet seen.
2. **Silhouette**: a dark shape with the name hidden, once its row is visible.
3. **Unlocked**: the art in colour with its name, plus "×2", "×3" when you have pulled duplicates (the count is cosmetic; duplicates are not stored as items).
4. **Revealed**: the first view after unlocking. It plays the reveal once, then settles to Unlocked.

### 4.2 Seed Packets (the random source)

- A packet holds **2 stickers [PLACEHOLDER]**. Before opening, the packet card shows **the odds per slot**, how many you own in each rarity, and the pity counter.
- **Per-slot odds [PLACEHOLDER]:** Common 70%, Uncommon 22%, Rare 7%, Sparkle 1%. Within a rarity every sticker is equally likely (`OddsText.equalShare`), whether you own it or not. That is the honest, simple rule; pity does the helping (4.3).
- **Opening:** tap, and the packet tears open with an ASMR tear and crunch, two cards flip, and new ones fly to their album slot. Built from `RevealStage` + `CelebrationKit`; Reduced Motion gives a plain flip.
- **Packets are not eggs.** No crank and no Hatch eggs tile; those standing rules are for eggs. If Spencer would rather packets *be* eggs, they take the crank and a tile (question 5).

### 4.3 Pity (in the player's favour, always visible)

| Counter [PLACEHOLDER] | Rule |
|---|---|
| **New sticker guarantee** | After 4 packets in a row with no new sticker, the next packet's first slot is a sticker you don't own. Shown as "New sticker guaranteed in 2 packets". |
| **Rare guarantee** | At least one Rare-or-better within every 10 packets. Shown as "Rare or better within 6 packets". This mirrors `RareGuarantee=7` on Companion eggs. |
| **No anti-pity** | **Odds never get worse near completion.** MGO-style "the last sticker is extra rare" is ruled out. The last sticker has the same odds as when you started, plus the new-sticker guarantee. |

Counters live in `AlbumState` per collection and are reset by the server when they trigger.

### 4.4 The fairness overlay (defined here, used everywhere)

The code has no single fairness component. v4 makes **`FairnessOverlay`**, one client component, from the existing pieces. Every random surface shows it: packet cards, the Garden Egg, event reward tracks, and later the existing eggs.

- **Odds:** the full table, with `OddsText` formatting and the rounded-percent note.
- **Pity:** each counter as "guaranteed in N".
- **Source and cap:** for drops, where it came from and "2 of 6 packets today".
- **Paid flag:** "Can't be bought" on packets and blossoms; "Bought with Stars: Roblox paid random item rules apply" on the Garden Egg.
- **Policy:** players that `PaidRandomPolicy` restricts get the fixed-next path, shown plainly, for any Stars-bought random item. Packets never need it, because they are never sold.

### 4.5 Rewards

| Milestone | Reward [PLACEHOLDER] | Notes |
|---|---|---|
| 25 / 50 / 75% of Seedlings | Stars 10 / 20 / 30, a book ribbon | Reuses the book's milestone ribbons. |
| **Sprout Row complete (12)** | **A permanent "Seedling" pal finish** (a leafy recolour of a pal you own) + **badge** + ceremony | A new species is months of art. A finish on an existing pal is one slice. If Spencer wants a new species here, that is question 6. |
| **Full Seedlings (24)** | **The Seedling charm**: a floating sprout charm that follows your pet with a little bob and bloom (CHAO direction: optional floating charms), + a 100 Star gift + badge + the big ceremony | Evergreen and cosmetic. No multiplier: a permanent Star multiplier would stack with the `doubleStars` pass and inflate everything priced later. |

**Badges:** BadgeService is not used anywhere yet. Two badges means creating them in Creator Hub (a free daily quota applies; past it they cost Robux) and wiring `BadgeService:AwardBadge` server-side, with a retry. Medal badges can share that path.

### 4.6 Duplicates

**Fixed Stars per duplicate [PLACEHOLDER]:** Common 2, Uncommon 4, Rare 10, Sparkle 25. Whole numbers, so nothing needs rounding. If a multiplier ever applies (question 7: does `doubleStars` double duplicate Stars?), the result is rounded **up**. A duplicate plays a small coin chime and a "+4 ★" pop, never a sad sound.

---

## 5. Source tapestry

Every system feeds the Album a little, each source has its own daily cap, and the total is capped. [PLACEHOLDER all values]

| Source | Rule | Daily cap |
|---|---|---|
| **Deck rounds: merges** | Making a tier-5 merge in a round gives an 8% chance of a packet at the recap (+5 points per Lucky Blossom). | 2 a day |
| **Deck rounds: first win** | The first win each day guarantees a packet on the recap. | 1 a day |
| **Stamp card** | Stamp days 3 and 7 add a packet to the Stars. | 2 a week |
| **Garden finds** | Every 4th find in a day pops a packet. | 3 a day (12 finds ÷ 4) |
| **Saying hello to another player's pet** | The first hello each day to a pet you haven't greeted today: a 25% chance. | 1 a day |
| **Events** | Milestone tracks (section 7). | per event |
| **Total** | | **6 packets a day** |

Notes:
- **Streak milestones** were in the brief. The stamp card is deliberately "no streak, no penalty", so v4 uses stamp days, which count up and never reset (question 8). Roadmap step 4's visible streak count, if it ships first, can feed the same slot.
- **Session close:** `TomorrowStrip` gains a line such as "2 packets left today: win a round" or "Tomorrow: your first win gives a packet". There is always a next thing, and never a wall.
- **Pace check (an estimate, not a measurement).** At 6 packets a day and 2 stickers a packet, the odds above give a rough time to finish all 24. A pure-Lua simulation (`scripts/album_sim.luau`, written first) will produce the real estimate, and its output sets these numbers. Target [PLACEHOLDER]: Sprout Row in about 1 week, the full album in 3–5 weeks for a daily player.

---

## 6. Friend gift synergy: Lucky Blossoms

There is no friend or gifting code today, so this is new.

- **What:** once a day, give one blossom to a Roblox friend who is in the same server. The player prompt is on their pet ("Give a Lucky Blossom"). The server checks `Player:IsFriendsWith` (cached for the session).
- **Effect:** both players get a Lucky Blossom for the day: +5 points on the round packet chance [PLACEHOLDER], up to 3 stacked [PLACEHOLDER], so three different friends can each add one. Both see a toast: "You and Sam both got Lucky Blossoms today!" A blossom also floats over both pets for the day.
- **Fair:** it is mutual and capped. Gifting can't be farmed with alts, because sender and receiver both need a fresh friend pair each time [PLACEHOLDER: 3 different friends a day max]. It is never sold. It doesn't touch the daily packet total, only how quickly you reach it.
- **Later (v4.3+): cross-server gifting** through a small mailbox record (DataStore), so friends don't have to share a server. That costs extra DataStore writes and needs abuse limits.

Stored in `BlossomState`: day, the friend ids given and received today, and the stack count.

---

## 7. Event and tournament calendar

### 7.1 Rotation

Events ride the existing `ThisWeek` and `QuestRotation` calendar: one event a week, four formats in rotation [PLACEHOLDER].

| Week | Event | Personal milestone track (5 steps) [PLACEHOLDER] |
|---|---|---|
| 1 | **Chain Week** | Reach peak chains of 3, 5, 7, 9, 11 in rounds (`peakChain`). |
| 2 | **Tidy Week** | 1, 3, 6, 10, 15 tidy wins (`TidyBonus`). |
| 3 | **Cuddle Week** | Heart XP from petting and hellos: 20, 50, 100, 160, 250. |
| 4 | **Bloom Week** | A server-wide goal: packets opened by everyone on the server. At 50 / 150 / 300, the whole server gets double drops for an hour. |

Steps pay packets and small Stars. The fifth step gives that event's **exclusive event sticker**.

**Event stickers live in a separate "Event Pressings" page.** They never count toward Seedlings completion, so missing a week never blocks the main album. Each sticker comes back in a later rotation, recoloured, matching the "This week" items rule.

Events show up on the existing rails:
- a `NotificationRail` pill on join ("Chain Week: 2 days left");
- a `NoticeCards` card explaining it;
- `HatchAnnounce`-style chat lines for Bloom Week goals.

### 7.2 Bloom Week is per server first

A true cross-server community goal needs MessagingService or MemoryStoreService, and neither is used yet. v4.2 makes it **per server**, from the server's own count. A global goal is a v4.3 candidate.

### 7.3 Tournaments (v4.3)

- **Friend boards first:** your score next to your Roblox friends' scores, for the week's event metric. Each player writes a tiny public **summary record** (best chain this week, tidy wins this week, album count). Reading friends' summaries is a cached `GetAsync` per friend, so no global ordered store is needed.
- **Global top 100** later, via one `OrderedDataStore` per event week [PLACEHOLDER].
- **Prizes by rank are cosmetic only:** a ribbon on the inspect card and a trophy for your plots. **Exclusive stickers come from the personal track, never from rank**, so everyone can earn them.
- **Boards never rank anything Stars can buy.** Plot progress and garden looks are bought with Stars, which are sold for Robux, so they are never ranked. Boards rank play only: chains, tidy wins, Heart XP, album count. Album count is fair because packets can't be bought.

---

## 8. Monetization within fair play

### 8.1 The conflict to settle first (question 1)

The brief proposes **direct Robux cosmetic bundles** (landmark skins, festive garden re-skins, reveal effects). Two earlier decisions say otherwise:
- **2026-11-27 gacha rule:** cosmetics come from eggs, with no direct cosmetic purchases.
- **2026-12-01:** "$1–3 direct cosmetic packs" were declined from another model's notes, because they break that rule.

**Recommendation: keep the gacha rule.**
- Landmark skins, the extra garden looks and packet reveal effects come from a **Garden Egg** sold for Stars [PLACEHOLDER: 25 Stars, like the daily rack]. It has full odds disclosure, `PaidRandomPolicy` handling, the machine crank and a Hatch eggs tile.
- They also come from the free pass track and from events.
- Robux reach them only through Star packs, as today.

If Spencer wants direct bundles after all, the safe form is a fixed-price Stars shelf, not Robux dev products per bundle.

### 8.2 Garden Club (season pass), gated on the roadmap

Roadmap step 6: the pass waits until daily players are in the hundreds. When it comes:

| Track | Contents [PLACEHOLDER] |
|---|---|
| **Free (fully completable without paying)** | Stars, Garden Eggs, a garden-look accent, an event-sticker frame, the **extra blossom slot** (+1 friend a day) |
| **Premium (Robux)** | Exclusive landmark skins, a premium garden look, a pet hat, a packet reveal effect, a name-plate frame, a seasonal Stars bonus (+10% Stars from rounds for the season [PLACEHOLDER], counted in no board) |

The brief put **extra blossom capacity** on the pass. Blossoms raise packet chance, so on the premium track that would be paid luck. **It goes on the free track only.** Also excluded from premium: packets, pity, odds and caps of any kind.

The seasonal Stars bonus is the one borderline item, since Stars buy cosmetics, not power, and boards don't rank Stars. Keep it or cut it: question 9.

### 8.3 The "free hat with any first purchase on iOS" idea

**Recommend platform-neutral instead.** The existing `starter` pack (49 R$, once per player) gains a free pet hat for everyone.
- Roblox can only guess the platform (from input type).
- Treating iOS buyers differently confuses players and risks store-policy trouble.

Question 10.

### 8.4 Never sold, anywhere in v4

- Seed Packets.
- Lucky Blossoms.
- Pity progress.
- Odds changes.
- Cap raises.
- Event track skips.
- Stat XP.
- Deck score.
- Anything ranked on a board.

---

## 9. Engineering integration notes

### 9.1 Save

New optional sub-records in the `HatchProgress` record. Additive, no version bump (the v11 rule), and a missing field means empty.

| Sub-record | Holds |
|---|---|
| `AlbumState` | per collection: owned bitmask, dupe counts (for "×N" display, capped at 99), pity counters, `packetDay` + per-source counts, unopened packets (max 20 [PLACEHOLDER]; overflow converts to Stars at the duplicate rate) |
| `PlotState` | tier, stage per plot, unlocked looks bitmask, selected look |
| `BlossomState` | day, given-to ids, got-from ids, stack |
| `EventState` | event id, metric progress, claimed steps |

Each new module follows the `*State` pattern (`valid`/`apply`/`proof`), and `valid()` rejects out-of-range values. Size check: Seedlings plus 4 event pages comes to under 1 KB [PLACEHOLDER].

### 9.2 Server

- **Packet open:** `Hatching.command("openPacket", collectionId)` runs inside `transact` with an operation id. The draw is made once and kept with the pending operation, so a retry reuses it (the `Hatching.retry` precedent). Duplicates credit Stars in the same transaction. The client gets back `{stickers, dupes, stars, pity}` only.
- **Plot stage buy:** `transact`, debit Stars, set the stage. It is idempotent on the operation id.
- **Drop grants:** packets are granted inside the transactions that already pay round recaps, finds, stamps and hellos, so each source and its packet commit together.
- **Analytics:**
  - `EconomyAnalytics` sources `AlbumDuplicate`, `AlbumMilestone`, `EventTrack`; sink `PlotStage`.
  - Custom events: packet opened (rarity), plot stage bought, tier completed, blossom given.

### 9.3 Shared catalogs (new)

- `shared/AlbumCatalog.lua`: collections, rows, stickers, rarity, odds, pity, dupe Stars.
- `shared/PlotCatalog.lua`: tiers, plots, stages, costs, bonuses.
- `shared/GardenLooks.lua`: per-look material, sky, audio and template swaps.
- `shared/EventCalendar.lua`: rotation on top of `ThisWeek`.

All copy goes in `UICopy`, then through the translation sync before each publish.

### 9.4 Client (new and changed)

- **New:**
  - `AlbumPages` (inside `BookView`);
  - `PacketReveal` (`RevealStage` + `CelebrationKit`, no fork);
  - `FairnessOverlay`;
  - `PlotLayer` (client-drawn landmarks);
  - `GardenLookPicker`;
  - `BlossomPrompt`;
  - `EventTrack` card.
- **Changed:**
  - `DeckResults` (a packet slot on the recap);
  - `TomorrowStrip` (the "packets left" line);
  - `PetInspect` (Garden tab, look chip, ribbons).
- **Celebrations:**
  - Sprout Row and full album use `MedalView` + `CelebrationKit`.
  - A tier completion uses the same, plus a plot light-up sequence. If the kit can't sequence world objects, that is the one justified addition: a `CelebrationKit.sequence` helper, not a fork.

### 9.5 Rules carried over

- `/unlockall` (beta and Studio only) grants every sticker, every plot stage and every look, so testing sees everything.
- Nothing ships to live with debug unlocks.
- New collectibles also join the Hatch eggs and book listings where relevant.

---

## 10. Testing strategy

**Specs first, house format (`ZZSpecs`), written before the code they cover:**

1. **Stars debit on a plot stage:** exact cost; insufficient Stars is rejected with no state change; a double submit with the same operation id charges once; a stale revision is rejected.
2. **Receipt replay:** the starter pack's added hat grants once per purchase id (`PurchaseState` ring).
3. **Packet roll idempotency:** an ambiguous write retried returns the same two stickers and the same Stars, never two draws.
4. **Odds:** 100,000 seeded server draws match the table within tolerance; each sticker in a rarity has an equal share.
5. **Pity:** new-sticker and rare guarantees fire exactly on the Nth packet and reset; no anti-pity (odds identical at 0/24 and 23/24 owned).
6. **Duplicates:** fixed Stars per rarity; rounding up under any multiplier; never zero.
7. **Caps:** each source stops at its cap; the total stops at 6; the day rolls over on the canonical day; a packet granted at the boundary lands on one day only.
8. **Migration:** an old v11 save with no new fields loads, validates, and reads as an empty album, no plots and no blossoms. A malformed sub-record is rejected by `valid()` without breaking the rest of the save.
9. **Blossoms:** friend check required; one gift a day; stack cap; both sides credited in one server action; the same pair can't repeat in a day.
10. **Event tracks:** steps claim once; a week rollover keeps unclaimed rewards claimable for 24 h [PLACEHOLDER].
11. **Policy:** a restricted player's Garden Egg uses fixed-next; packets are unaffected.
12. **Boards:** a player's summary never includes Stars-bought progress.

Also:
- **Simulation:** `scripts/album_sim.luau` (pure, offline) runs 10,000 simulated daily players to set the cap and odds placeholders, and records the time-to-complete distribution in the build plan.
- **Live checks in Studio:** a real Play pass of opening packets, buying all six stages, a tier ceremony and switching looks. Phone emulation for part counts and frame time with six stage-3 landmarks. Then the beta place, and Spencer's test pass (`V3-TEST-PASS.md` rows for each slice).

---

## 11. Scope cutlines

| Release | In | Size |
|---|---|---|
| **v4.0 Album** | Seedlings (24), Seed Packets, `FairnessOverlay`, pity, duplicates, sources (rounds, first win, stamps, finds, hellos), recap packet slot, TomorrowStrip lines, Sprout Row finish + full-album charm, badges | L (Fable: 24 stickers, packet, charm, sounds) |
| **v4.1 Garden Board** | Six plots × 3 stages, instant builds, bonuses, tier ceremony, Autumn Orchard look, look picker, inspect Garden tab, Garden Egg for skins | L (Fable: 18 landmark stages, 1 look) |
| **v4.2 Friends and events** | Lucky Blossoms (same server), four-event rotation, Event Pressings page, per-server Bloom Week | M |
| **v4.3 Boards** | Friend boards from summary records, then a global top 100; cross-server blossoms; global Bloom goal | M |
| **Later** | Garden Club pass (when daily players are in the hundreds), tiers 3–4, a second album, tycoon-style shared yards if wanted | |
| **Never** | Energy or dice, attacks or raids, trading, paid luck of any kind, timers on builds, anti-pity, rank-only album items, Robux-only odds | |

**Ordering against the roadmap:** v4.0 starts after roadmap steps 1–3 (the Dec 3 and Dec 8 reads and the worst-drop-off fix). It sits alongside step 4 (make the daily loop visible), which it extends, and before step 5's pet slots unless the funnel says otherwise.

---

## 12. Open questions for Spencer

1. **Direct Robux cosmetic bundles, or keep the gacha rule** (skins via a Stars Garden Egg plus the pass and events)? The brief and the 2026-11-27 rule disagree. The recommendation is to keep the rule.
2. **Plots as "your view"** (each client sees its own garden on shared plot spots), or server-placed shared yards (needs a new, bigger area)? The recommendation is "your view".
3. **Album inside the existing collection book** (new pages and a tab), or its own screen?
4. **Seedlings theme:** seeds to sprouts to blooms, or tiny pocket toys? The recommendation is to let Fable sketch both.
5. **Packets not eggs** (no crank, no Hatch eggs tile), or make them eggs and follow the egg rules?
6. **Sprout Row reward:** a Seedling finish on a pal you own (one slice), or a whole new pet species (months of art)?
7. **Does the `doubleStars` pass double duplicate Stars?** The recommendation is no, to keep the album economy flat.
8. **Stamp days instead of streak milestones** (the stamp card is "no streak, no penalty"), or should roadmap step 4's streak count feed packets?
9. **The seasonal Stars bonus on the premium pass track:** keep it (Stars buy only cosmetics) or cut it to keep the premium track purely cosmetic?
10. **First-purchase hat for everyone** on the starter pack, instead of iOS only?
11. **Badges:** OK to create Roblox badges for the album, plus the medals that already have nil ids? Past the free daily quota, badge creation costs Robux.
12. **Naming:** "Seed Packets", "Lucky Blossoms", "Garden Club", "Event Pressings" are working names. Change any?
13. **Overlap with Snack Attack:** that game is built around this same genre's meta (album, events, daily gifts). Should both games carry it? Or should Hatch a Handheld Pal keep a lighter version (Album plus Plots only) so the two feel distinct?
14. **File name:** `V4-POCKET-DECK-SCOPE-2026-11-22.md` already uses "v4" for the handheld's next games. Keep both under v4, or call this one v5?

---

## Files

- This doc: `V4-SCOPE-MGO-ADAPTATION-2026-12-01.md`.
- Builds on: `V2-SCOPE-2026-11-19.md` (fairness rule 2.3), `V3-SCOPE-2026-11-21.md`, `GARDEN-STUFF-SCOPE-2026-11-21.md` (garden rules section 2), `CHAO-GARDEN-DIRECTION.md` (charms, shared garden), `SPRING-MEADOW.md`, `TODO.md` (roadmap after v1204).
- Code referenced (read only): `server/HatchProgress.lua`, `server/PurchaseState.lua`, `server/StoreService.lua`, `server/PaidRandomPolicy.lua`, `shared/EggCatalog.lua`, `shared/OddsText.lua`, `shared/BookCatalog.lua`, `client/BookView.lua`, `client/CelebrationKit.lua`, `client/MedalView.lua`, `shared/Finds.lua`, `server/PetContact.lua`, `server/PetHello.lua`, `client/PetInspect.lua`, `shared/ThisWeek.lua`, `shared/StampCard.lua`, `client/TomorrowStrip.lua`, `client/NotificationRail.lua`, `shared/StoreCatalog.lua`, `shared/Medals.lua`.
