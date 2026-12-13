# Growth audit plan (2026-12-13)

Two audits, read-only: Fable on design, onboarding, virality and income (`FABLE-AUDIT.md`), Opus on code (`CODE-AUDIT.md`). Numbers are the Dec 3 read; Creator Hub was not signed in on this machine, and the Dec 8 read is not on file.

## The diagnosis in one paragraph

About 250 people have ever played, all from ads, and almost none come back (D1 2.6%, D7 0). The game is well made, but the fixes for the worst measured drop (half of players never finish petting the Bear) are built and sitting switched off on the beta. The egg chase is weak because eggs give hats for the same Bear: live has two pals, so "Hatch a Pal" mostly isn't. Nothing gives a kid a reason to bring a friend. Purchases and region rules are coded correctly, but at 13 players a day there is no one to sell to: roughly 500 to 1,000 daily players for $100 a month.

## Order

**Before more traffic (code, small):**
1. Fix the silent save lockout: a save that fails validation shows 0 Stars forever and Robux purchases never grant (CODE-AUDIT HIGH 1). Log it, tell the player, keep their real data.
2. Ship the analytics fix live on its own: the V4 funnel and return-visit events (commit `df1564d1`), and trim the custom event names under Roblox's 100-name cap (HIGH 2, 3).

**This week (Fable's top 3):**
3. Ship the built retention fixes live: `petfirst`, `gifthere`, `handoff` on, `order4` at 50%.
4. Read the numbers (Dec 8, then weekly) and watch 3 to 5 kids aged 9 to 13 play on a phone.
5. A measuring ad run, $5 a day for 6 days on the fixed build (needs Spencer's OK).

**Next:**
6. Pals come from eggs: a Pal Egg with 6 to 8 pals, rarity tiers and odds shown, starting from the retired babies (L).
7. Night one hatches a second pal; a "come back tomorrow: a new pal hatches" card.
8. Pet presence live (scale, mine heart, come); the deck fills the phone during a round, then deck feel 2 live.
9. Game page: a real hatch thumbnail and video (plays ÷ clicks is only 10%).
10. Social starter: invite prompt after a pal hatch, the Friend Egg, the garden celebrating a rare hatch.
11. Income at 200+ daily players: private servers, a Hatch ×3 pass, a pal slot pass; season pass later.

**Pause:** garden guests, growth stages, v4 MGO, Clip Studio, world reskins, more deck feel. Also from Opus: cut save writes (one write per Stars change, 8 a minute per player before play) before any traffic spike.
