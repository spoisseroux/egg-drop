# Retention slices: plan (Fable's FABLE-BRIEFS-RETENTION.md + architect table, 2026-12-15)

Architect: all GO WITH CHANGES; 12b (Pals screen) and 13b (friends' pals as guests) NO-GO until 12a has run for weeks and a second account exists. This file wins over the briefs.

## Cross-cutting

- Every new switch gets an explicit `=false` in Defaults (a missing key resolves ON); beta via BetaDefaults: `comeback`, `awayfinds`, `pings`, `palcard`, `together`, `treats`, `guestmine`.
- Bump `Hatching.Build` per save-field slice (G2 set 20261216).
- Event names: 61/70 on the G2+R1 tree; R1 `rare_photo` + M1 `pet_moment` = 63; fold `AwayFind` into the Return/finds events; only `Treat` new (Pals waits) -> 64.
- Nothing new in init.client; owners: DaysClient, RoomView, CompanionsHub.
- Shared files (UICopy, switch defaults, build number, TestReply) are touched by implementers only with added lines; the coordinator reconciles at merge.

## Slices

| Slice | Shape | Required |
|---|---|---|
| Comeback | Client pure `ComeBack.pick`, the chip in DaysClient/HudChips; server DaysState `outfit` bank, `public.days.eggs.outfit` | Day 14 Outfit Egg: add `outfit` to `DaysState.Banks` and the client's `RackShop.DaysEggs`; `banked=true`; credit and promise only while `DailyRack.on("rack")`. Saves past day 14 get one egg at the next tick (owed, by design). Picker rows reading G2/slice 9 keys skip when missing. |
| 9 Away finds | New `AwayState` (pure) + `AwayHost` (own write), not in DaysHost | Store `handle.joinLastAt` in acquire; `away={v,day,b,seen}` out of `valid`, fail closed to "paid today"; PAY at load in a server write, the tap only sets `seen` (merged by the lease renew); gate on graduated. |
| 8 Pings (dark) | Client ask card; `PingHost` OrderedDataStore `u_<id>` at leave (value = due minute*10 + kind); Worker with dry-run in its own directory | Build everything but a real send; `ping={asks,no,optin,week}`; re-check the Experience Notifications docs at build (CanPromptOptInAsync semantics, string limits, `{experienceName}`). Off everywhere until Spencer's strings, key and host exist. |
| 13a Your other pal as a guest | Client only: GuestClient per-slot look override, PetInspect branch | Pin the viewer's slot (first in-garden slot inside the budget cap, held until it leaves); deterministic pick (newest pal) instead of "longest unequipped"; fade and rebuild, never re-skin mid-walk; apply G2's stage (after G2). |
| 12a PalCard writer | `PalCard.lua` (server) + a hook on HatchProgress's publish | Key `u_<userId>`, `{userId}` in SetAsync's userIds, `v` field, G2 stage token; write only when Ready, <= every 5 min and on change; the leave write after release, pcall, skipped under a budget reserve. Default off on live. |
| 14 Together | `together={day,n}` inside `Hatching.award` via `boost.together` | Friend check frozen in the award candidate (IsFriendsWithAsync cached per pair); inside the `roundStarsToday` caps. |
| 11 v1 Treats | Sender's allowance write, then receiver's credit | Receiver credit keyed `treat:<sender>:<day>` (a retry pays once); friend ids kept for today only. After slice 9. |
| 13b, 12b, 11 v2 | | Later (NO-GO now). |

## Build order (two lanes after G2 and R1 merge)

| | Lane A (save/server) | Lane B (client/outside the save) |
|---|---|---|
| 1 | Comeback | 13a |
| 2 | Slice 9 | 12a PalCard |
| 3 | 14 Together | Pings (in-game + Worker) |
| 4 | 11 v1 Treats | |
