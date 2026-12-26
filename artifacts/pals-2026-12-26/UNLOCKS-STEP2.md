# Part 2, step 2: the edits held back from step 1

**Status 2026-12-26: 1 to 7 are in the checkout.** Two differences: 3c is not needed (the Toy Egg is always open, so
`liveOrder[1]` stays), and the list filter lives in `UnlockClient.openEggs`. The last section (players made while the
switch is off) is a refusal in the code instead: see "The trap".

## 1. src/server/HatchProgress.lua

**1a. Module.** After `local TeachMarks=require(ReplicatedStorage.Shared.TeachMarks)`:

```lua
-- A simpler start (Onboard `unlocks`): the existing-player bit at load, `unlocksAll` in the snapshot.
local Unlocks=require(ReplicatedStorage.Shared.Unlocks)
```
(Check the file's local count: Luau allows 200 per function. If it is close, require it inline in 1c and 1d.)

**1b. Build** (`Hatching.Build = 20261223 -- ...`): the number becomes `20261226` and the comment names the
`allOpen` bit (and Part 1's field, if that lane raised it first). It must be >= `Unlocks.SinceBuild` (20261226), or every
new player reads as an existing one on the second join.

**1c. `Hatching.load`, in `acquire`.** Directly after the block that ends
`elseif not ok then warn("Egg Drop: existing-save graduation skipped at load:", bits); note("graduation") end` + `end`,
and so before `if newer then` and `stamp(state)`, insert:

```lua
		-- A simpler start (Unlocks): a save that owns a pet and was last written by a build before this one keeps every side
		-- system (TeachMarks `allOpen`). Whatever `teach` and `unlocks` say; before stamp() raises the build. OR-only.
		if type(state) == "table" then
			local ok, before = pcall(Unlocks.existing, state)
			if not ok or before then state.teachMask = TeachMarks.merge(state.teachMask, TeachMarks.bit("allOpen")) end
			if not ok then warn("Egg Drop: unlock check failed at load, all open:", before); note("unlocks") end
		end
```

**1d. `Hatching.public`.**
- old `if not state then return { status = handle.status, revision = 0 } end`
- new `if not state then return { status = handle.status, revision = 0, unlocksAll = true } end`
- after `public.teachMask = if TeachMarks.mask(state.teachMask) > 0 then ...`:
```lua
	-- A simpler start: always a boolean (the client reads a missing one as an older server: everything open).
	public.unlocksAll = Unlocks.allFor(handle.status, state)
```

## 2. src/server/TestUnlock.lua

- Module: `local Teach=require(Shared.TeachMarks)`.
- `Unlock.apply`, after the `Lifetime.claim(... WardrobeClaim)` line:
```lua
	-- Every side system open (Unlocks)
	if not Teach.has(state.teachMask,"allOpen")then state.teachMask=Teach.merge(state.teachMask,Teach.bit("allOpen"));note("unlocks",1,0)end
```
- Header list: one line for it. TestUnlock.spec: `teachMask` changes on the first run; NothingNew on the second still holds.
- `/freshsave` needs no edit: a new key has no pet (`existing` false) and is written with the new Build, so it is paced.

## 3. src/client/EggHatchView.lua

**3a.** Above `function View.orderFor`:
```lua
-- A simpler start (UnlockClient; Onboard `unlocks`): only the eggs that are open; never an empty list. A missing module is open.
function View.openEggs(order)
 local ok,out=pcall(function()
  local Unlock,list=require(script.Parent.UnlockClient),{}
  for _,id in ipairs(order)do if Unlock.eggOpen(id)then table.insert(list,id)end end
  return list
 end)
 return if ok and #out>0 and #out<#order then out else order
end
```
**3b.** `function View.orderFor(state)return RackShop.order(liveOrder,state)end`
-> `function View.orderFor(state)return View.openEggs(RackShop.order(liveOrder,state))end`

**3c.** `View:update`: in `if not table.find(self:eggOrder(),self.selected)then self:closePicks();self.selected=liveOrder[1];...`
`liveOrder[1]` -> `self:eggOrder()[1]`.

**3d.** `View.cheapestCost`: `for _,id in ipairs(liveOrder)do` -> `for _,id in ipairs(View.openEggs(liveOrder))do`
(only this loop; `recipeMetrics` keeps liveOrder).

**3e.** The stamp chip opens Quests. `if self.stampChip then self.stampChip:set(self.state)end`
-> `if self.stampChip and require(script.Parent.UnlockClient).open("quests")then self.stampChip:set(self.state)end`
(it is built invisible and only `set` shows it).

Gift mode needs nothing: `orderFor` keeps the Stat Egg while `gifts.ready=="snack"`, and the session keeps it after.
Check when landing: the tile list is rebuilt when its length changes in the middle of a visit (an egg opening).

## 4. src/client/CompanionsHub.lua, `Hub.rowsFor`

Rename nothing; filter at the end. `return out` ->
```lua
 -- A simpler start (UnlockClient; Onboard `unlocks`): Stats and Names wait for `stats`, Customize for `looks`. Missing is open.
 local ok,open=pcall(function()
  local Unlock,list=require(script.Parent.UnlockClient),{}
  local needs={stats="stats",name="stats",customize="looks"}
  for _,row in ipairs(out)do if needs[row.id]==nil or Unlock.open(needs[row.id])then table.insert(list,row)end end
  return list
 end)
 return if ok then open else out
```
Pets, Wardrobe and Toys always stay (3 tiles). `self.lastRow` is an index: keep it by id if rows can appear between visits.

## 5. src/client/init.client.lua (fields and inline requires only)

- `clientUI.noticeCanGo`: `and roomView.canRoam()==true and not gameMenu:isOpen()`
  -> the same `and require(script.UnlockClient).open(target)` (ids it does not know, such as hatch, are open).
- `clientUI.onQuests`: `if clientUI.questReady and row.ready and not clientUI.questReady[key]then`
  -> `if clientUI.questReady and row.ready and not clientUI.questReady[key]and require(script.UnlockClient).open("quests")then`
  (`ready[key]` is still recorded, so no late toast).
- `clientUI.allSetCard` copy: `if tourEnd and key=="onbAllSet.sub"then` ->
  `if tourEnd and key=="onbAllSet.sub"and require(script.UnlockClient).open("park")then` (the line names Things to do).
  "What's next?" is safe as it is: openThings opens the Pocket menu, and `openPage` stays on it while the page is hidden.
- The need bubbles' deps: `nest=function()return nestAt()~=nil end,park=function()return Attract.parkAnchor()~=nil end,`
  -> park `return Attract.parkAnchor()~=nil and require(script.UnlockClient).open("park")`.
- Results' live strip: `if Flags.TomorrowStrip==true and nurseryState and require(script.TomorrowChips).live()then`
  -> add `and require(script.UnlockClient).open("quests")`. The live game only (the beta draws TomorrowStrip).

The gift chain's and the lessons' own `park=` deps need no edit (GiftChain.facts asks; no lesson points at the park).

## 6. scripts/run_dash_server_specs.py

- Before `SPECS += CLIENT`: `SPECS += ["Unlocks", "UnlocksCrossVersion"]` and `CLIENT += ["UnlockClient"]`.
- `client_modules()` patterns, after `"HatchAnnounceClient.lua"`: `"UnlockClient.lua", "OwnerSnapshot.lua", "MachineHub.lua",
  "MachineHubArt.lua", "ShelfDeal.lua", "StatToasts.lua", "ThingsPage.lua"`.
- `STUBS["DeckKit"]`: `return{focusable=...` -> `return{Tint={},focusable=...` (MachineHub reads Kit.Tint at load).
- Then delete the `if client.UnlockClient==nil then return end` line from FindsClient.spec and DashClient.spec.

## 7. Specs to write then

- `scripts/UnlocksCrossVersion.spec.lua`: saves of v1203, live v1211 and the last beta, each with a pet, load here with
  `allOpen`, `unlocksAll==true`, every id open; saved, loaded by the old build and back, the bit is kept; a save with no
  pet yet, and a new one played here and rejoined, stay paced; a newer build's record is left as written.
- `Unlocks.spec`: drop the `if s.unlocksAll==nil` line in the real-snapshot case. Add: no state gives `unlocksAll==true`.
- EggHatchView (orderFor, cheapestCost), CompanionsHub.rowsFor: closed, owed, open, switch off is the same list.
- TestUnlock.spec: the bit; `/unlockall` on a paced save opens everything.

## The trap: decided, not building the stamp

A player made while `unlocks` is off has build >= SinceBuild and no bit, so switching it on hides what they had. Stamping
those saves at load was rejected (config not loaded yet on a fresh server, the very first session, a false "off").

Instead the code refuses it: `Onboard.refused` keeps `unlocks` off outside the beta place and Studio, whatever
`onboard_unlocks` says, while `Unlocks.SinceBuild` is 20261226. The publish that turns it on for live must raise
`Unlocks.SinceBuild` and `Hatching.Build` to its day; Unlocks.spec's last case checks both.
