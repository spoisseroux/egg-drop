-- Deck feel 2 (artifacts/qa-2026-12-09/DECK-FEEL2-PLAN.md, its "Deck feel 2 calls" and "Revised after the architect
-- review"; design LIVING-GARDEN-DESIGN.md section 8, Spencer note 9: "the merge has to feel insanely good"). Pure:
-- numbers, tables and pickers only; no instances, no clocks of its own. The pieces that draw, play and buzz read it:
--   3  hit stop   the merge's presentation hold by tier (II 0, III 25, IV 45, V 70 ms; AeroJuice:mergeHold) and a white
--                 impact frame for JellyLCD.FlashFor (JellyLCD `white`). The sim never waits.
--   4  lean       matching balls within 1.2 radii are "near"; the nearest match leans 1 LCD px toward it, 120 ms in and
--                 out (BallFaces, found in its 10 Hz check); the merged smile lasts 0.4 s; neighbours glance at the new
--                 ball for 0.4 s (Faces:nudge toward it).
--   5a bank       during a live chain the HUD score holds; at the chain's end (DeckScreen's chain-end timer) the points
--                 tick in: count_blip, at most 6 over 0.35 s, pitch 1.0 to 1.26, volume .20, then goal_tick 80 ms after
--                 the last at 1.0 / .30. The pips burn down like a fuse over the chain window.
--   6  crunch     a dry crunch under every merge at -8 dB of the body, six variants, never the same twice running;
--                 tier V adds the glass thunk; at most 4 layers on IV, V and clears, 3 otherwise.
--   7  buzz       Haptics' own f2_ set (Haptics.Feel2): drop 10 ms light, land 15 ms, merge II to V 20 to 90 ms at .25 to
--                 1.0, a heartbeat tick 60 ms after the merge from chain 3 inside the one pattern, the clear's 250 ms
--                 swell, a low danger pulse at most once a second.
--   8a world      neighbours pushed away by tier (LCD px: II .5, III 1, IV 1.5, V 2, never past a quarter of the pushed
--                 ball's radius), out in 40 ms and back over 180 ms with one small overshoot; "+N" pops fly to the score
--                 card; tier V recoils the handheld 6 px and flashes its LED.
-- Switch: Alive "deckfeel2" AND "deckjuice" (DeckFeel2.switch). Off, every reader takes today's path exactly.
-- Reduced Motion (AeroJuice.allows): sound, buzz, colour and faces only. AliveBudget level 2: none of it but the buzz.
-- Specs: scripts/DeckFeel2.spec.lua.
local Shared=game:GetService("ReplicatedStorage").Shared
local Alive=require(Shared.Alive)
local Config=require(Shared.BoardConfig)

local F={}
F.Feature="deckfeel2"
F.Needs="deckjuice"

-- ── The switch ──────────────────────────────────────────────────────────────────────────────────────────────────
-- Pure: on only with deckjuice too (as deckglass needs deckfeel).
function F.resolve(feel2,juice)return feel2==true and juice==true end
local override=nil
function F.setSwitch(value)override=value end
-- Specs set an override (true / false / nil = the real switch); the juice's own switch (AeroJuice.switch, its override
-- included) is always read, so deckjuice off is deck feel 2 off.
function F.switch()
 local juiceOk,juice=pcall(function()return require(script.Parent.AeroJuice).switch()end)
 juice=juiceOk and juice==true
 if override~=nil then return F.resolve(override==true,juice)end
 local ok,on=pcall(Alive.on,F.Feature)
 return F.resolve(ok and on==true,juice)
end

-- ── 3. The hit-stop ladder ──────────────────────────────────────────────────────────────────────────────────────
F.Hold=table.freeze({0,0,.025,.045,.07}) -- by tier (I never merges into; II none)
function F.holdFor(tier)
 tier=math.clamp(math.floor(tonumber(tier)or 2),1,#F.Hold)
 return F.Hold[tier]
end

-- ── 4. Anticipation ─────────────────────────────────────────────────────────────────────────────────────────────
F.NearReach=1.2    -- radii of the ball between the two surfaces (was 1)
F.MergedFor=.4     -- the new ball's smile (was .32)
F.Lean=table.freeze({px=1,ease=.12})
F.Glance=.4        -- neighbours look at the new ball (Faces:nudge toward it)
-- What BallFaces reads from the mood (nil while off): one table with the lean, one without (Reduced Motion, budget).
F.FaceFeel=table.freeze({
 lean=table.freeze({nearReach=F.NearReach,mergedFor=F.MergedFor,lean=true,leanEase=F.Lean.ease}),
 still=table.freeze({nearReach=F.NearReach,mergedFor=F.MergedFor,lean=false,leanEase=F.Lean.ease}),
})
-- Pure: the lean's amount 0..1 `now`, eased over `ease` from `from` (the amount when it last flipped at `at`).
function F.leanAmount(on,from,at,now,ease)
 if at==nil then return 0 end
 local u=math.clamp((now-at)/math.max(ease or F.Lean.ease,1e-6),0,1)
 local target=if on then 1 else 0
 from=from or 0
 return from+(target-from)*u
end

-- ── 5a. The chain bank ──────────────────────────────────────────────────────────────────────────────────────────
F.Bank=table.freeze({ticks=6,over=.35,pitch=table.freeze({1,1.26}),volume=.20,cue="count_blip",
 chime=table.freeze({cue="goal_tick",speed=1,volume=.30,after=.08})})
-- Pure: is the chain live for the bank? (DeckScreen:paintChain's own rule: chain 2 and up, climbing or still lit.)
function F.chainLive(chain,last,lit)
 chain=tonumber(chain)or 0
 return chain>=2 and(chain>(tonumber(last)or 0)or lit==true)
end
-- Pure: the bank's ticks from `from` to `to`: {at (s after the bank starts), value, pitch}, at most F.Bank.ticks, the
-- last one at F.Bank.over and on `to`; and when the chime plays. No points: no ticks, no chime.
function F.bankPlan(from,to)
 from,to=math.floor(tonumber(from)or 0),math.floor(tonumber(to)or 0)
 local gain=to-from
 if gain<=0 then return{},nil end
 local n=math.min(F.Bank.ticks,gain)
 local ticks={}
 for i=1,n do
  local u=if n>1 then(i-1)/(n-1)else 1
  ticks[i]={at=if n>1 then F.Bank.over*u else 0,value=from+math.floor(gain*i/n+.5),
   pitch=F.Bank.pitch[1]+(F.Bank.pitch[2]-F.Bank.pitch[1])*(if n>1 then u else 0)}
 end
 ticks[n].value=to
 return ticks,ticks[n].at+F.Bank.chime.after
end
-- Pure: the value tick `i` of `n` shows when the bank's target has moved to `to` since it was planned.
function F.bankValue(from,to,i,n)
 if i>=n then return to end
 return math.min(to,from+math.floor((to-from)*i/n+.5))
end
-- Pure: the fuse. Cell `i` (1 = left) of `n` lit pips, `t` seconds into a `window`: how much of it is still lit (0..1).
-- The pips burn right to left; all burnt at the window's end.
function F.fuse(t,window,n,i)
 local left=n*(1-math.clamp(t/math.max(window,1e-6),0,1))
 return math.clamp(left-(i-1),0,1)
end

-- ── 6. The crunch layer ─────────────────────────────────────────────────────────────────────────────────────────
F.Crunch=table.freeze({"merge_crunch_a","merge_crunch_b","merge_crunch_c","merge_crunch_d","merge_crunch_e","merge_crunch_f"})
F.CrunchDb=-8
F.CrunchGain=10^(F.CrunchDb/20) -- x0.398 of the body's gain
F.Thunk="merge_glass_thunk"
F.Bloom="merge_bloom"
-- Pure: a crunch variant from r (0..1), never `last`.
function F.crunchPick(r,last)
 local choices={}
 for _,cue in ipairs(F.Crunch)do if cue~=last then table.insert(choices,cue)end end
 return choices[math.clamp(math.floor((r or 0)*#choices)+1,1,#choices)]
end
-- Pure: the layers a merge plays, in order, capped: 4 on IV, V and clears, 3 otherwise. Body and crunch always; V (and a
-- clear) adds the thunk; then the sparkle (chain 2 and up, or a clear), then the sub; the rest drop.
local layerCache={}
function F.layers(tier,chain,cleared)
 tier=math.clamp(math.floor(tonumber(tier)or 2),1,5)
 local chained=cleared==true or(tonumber(chain)or 1)>=2
 local key=tier*4+(if chained then 2 else 0)+(if cleared then 1 else 0)
 local hit=layerCache[key]
 if hit then return hit end
 local cap=if tier>=4 or cleared then 4 else 3
 local out={"body","crunch"}
 if tier>=5 or cleared then table.insert(out,"thunk")end
 if chained then table.insert(out,"sparkle")end
 if tier>=4 or cleared then table.insert(out,"sub")end
 while #out>cap do table.remove(out)end
 layerCache[key]=table.freeze(out)
 return layerCache[key]
end
function F.has(layers,name)return table.find(layers,name)~=nil end
-- The sub's cue: on V and clears the bloom takes the sub's place (no voice until Fable makes it); IV keeps the thump.
function F.subCue(tier,cleared)return if cleared or(tonumber(tier)or 1)>=5 then F.Bloom else "merge_thump" end
-- Stand-ins until Fable's sounds (her call 5): the flakes and the first crack at 1.25; the thunk is `land` at .62. Any
-- take longer than LongTake seconds is swapped for an asmr_crack1_* at 1.4 (BoardAudio reads the voice's TimeLength).
F.StandIns=table.freeze({
 merge_crunch_a=table.freeze({"asmr_flake_a",1.25,1}),merge_crunch_b=table.freeze({"asmr_flake_b",1.25,1}),
 merge_crunch_c=table.freeze({"asmr_flake_c",1.25,1}),merge_crunch_d=table.freeze({"asmr_flake_d",1.25,1}),
 merge_crunch_e=table.freeze({"asmr_flake_e",1.25,1}),merge_crunch_f=table.freeze({"asmr_crack1_a",1.25,1}),
 merge_glass_thunk=table.freeze({"land",.62,1}),
})
F.LongTake=table.freeze({limit=.15,speed=1.4,swap=table.freeze({"asmr_crack1_a","asmr_crack1_b","asmr_crack1_c"})})
-- Pure: the stand-in a layer cue plays: cue, speed scale, gain scale (nil when it has none). `timeLength` of the
-- stand-in's take (0 or nil while unknown) and `index` pick the swap.
function F.standIn(cue,timeLength,index)
 local stand=F.StandIns[cue]
 if not stand then return nil end
 if string.match(stand[1],"^asmr_")and(tonumber(timeLength)or 0)>F.LongTake.limit then
  local swap=F.LongTake.swap
  return swap[((math.floor(tonumber(index)or 1)-1)%#swap)+1],F.LongTake.speed,stand[3]
 end
 return stand[1],stand[2],stand[3]
end
-- Code review 1: a predicted merge buzzes the chain it will most likely be (the server's rule: a merge within 1.25 s of
-- the last one climbs the chain, init.server.lua), so the heartbeat rides the predicted buzz instead of a round-trip
-- later. `state` lives on clientUI (two numbers, reset each round); the server's chain corrects it.
F.ChainWindow=1.25
function F.chainGuess(state,now)
 local n=if state.at and now-state.at<=F.ChainWindow then(state.n or 0)+1 else 1
 state.n,state.at=n,now
 return n
end
-- The server's chain for a merge: a predicted one shifts the guess by its error (later guesses built on it share it);
-- a merge the client did not predict is the chain's newest.
function F.chainSeen(state,chain,guessed,now)
 chain=math.max(1,math.floor(tonumber(chain)or 1))
 if guessed then state.n=math.max(1,(state.n or guessed)+chain-guessed)
 else state.n,state.at=chain,now end
end

-- Fable's sounds to make (scripts/synth_asmr.py): empty slots (0 = no voice) in BoardAudio.AeroIds.
F.Slots=table.freeze({"merge_crunch_a","merge_crunch_b","merge_crunch_c","merge_crunch_d","merge_crunch_e","merge_crunch_f",
 "merge_glass_thunk","merge_bloom","chain_riser","merge_glass_tick_a","merge_glass_tick_b","merge_glass_tick_c","merge_thump"})

-- ── 7. The buzz map (Haptics.Feel2 builds the patterns from these) ──────────────────────────────────────────────
F.Buzz=table.freeze({
 drop=table.freeze({strength=.15,ms=10}),
 land=table.freeze({strength=.25,ms=15}),
 merge=table.freeze({fromMs=20,toMs=90,fromStrength=.25,toStrength=1}),
 heartFrom=3,heart=table.freeze({gap=60,ms=20,scale=.6,min=.25}),
 step=.1,steps=8, -- priority climbs .1 a chain step (8 steps at most), so the next merge of a chain cuts the last
 clear=table.freeze({swell=150,fade=100}),
 tick=table.freeze({strength=.4,ms=20}),
 danger=table.freeze({strength=.15,ms=20,rest=60,every=1}),
})
-- Pure: tier II to V's merge length (ms) and strength.
function F.mergeBuzz(tier)
 tier=math.clamp(math.floor(tonumber(tier)or 2),2,5)
 local u=(tier-2)/3
 local m=F.Buzz.merge
 return math.floor(m.fromMs+(m.toMs-m.fromMs)*u+.5),m.fromStrength+(m.toStrength-m.fromStrength)*u
end

-- ── 8a. The world answers ───────────────────────────────────────────────────────────────────────────────────────
F.LcdPerUnit=64/(Config.Width+.8) -- JellyLCD.Width over the board's drawn width
F.Push=table.freeze({px=table.freeze({0,.5,1,1.5,2}),reach=2.5,cap=.25,out=.04,back=.18,overshoot=.15,max=6})
-- Pure: the push curve `t` s after the merge (0..1 of the push, a small negative overshoot), nil when over.
function F.pushCurve(t)
 local P=F.Push
 if t<0 then return 0 end
 if t<P.out then local u=t/P.out;return 1-(1-u)*(1-u)end
 local b=t-P.out
 if b>=P.back then return nil end
 local u=b/P.back
 -- 1 -> -overshoot at 70% -> 0: one small overshoot past rest.
 if u<.7 then local v=u/.7;v=v*v*(3-2*v);return 1+(-P.overshoot-1)*v end
 local v=(u-.7)/.3;v=v*v*(3-2*v)
 return -P.overshoot*(1-v)
end
F.PushLife=F.Push.out+F.Push.back
-- Pure: how far (LCD px) a neighbour of `radius` (world) at centre distance `d` from a new ball of `newRadius` is
-- pushed by a tier-`tier` merge: full at contact, zero 2.5 new-ball radii from its centre, capped at a quarter of the
-- pushed ball's own radius.
function F.pushPx(tier,d,newRadius,radius)
 local px=F.Push.px[math.clamp(math.floor(tonumber(tier)or 2),1,5)]
 if px<=0 or newRadius<=0 then return 0 end
 local surface=d-(radius or 0)
 local w=math.clamp((F.Push.reach*newRadius-surface)/((F.Push.reach-1)*newRadius),0,1)
 return math.min(px*w,F.Push.cap*(radius or 0)*F.LcdPerUnit)
end
-- Pure: neighbours of a merge at (x, y) (world, y up) to push: up to Push.max {id, ux, uy (LCD, y down), px}.
function F.pushes(list,x,y,newRadius,tier,except,out)
 out=out or {};table.clear(out)
 for _,b in ipairs(list)do
  if #out>=F.Push.max then break end
  if b.id~=except then
   local dx,dy=b.x-x,b.y-y
   local d=math.sqrt(dx*dx+dy*dy)
   if d>.01 then
    local px=F.pushPx(tier,d,newRadius,b.radius or 0)
    if px>0 then table.insert(out,{id=b.id,ux=dx/d,uy=-dy/d,px=px})end
   end
  end
 end
 return out
end
-- "+N" flies to the score card: a short punch where it popped, then an ease-in flight, fading in its last quarter.
F.Flight=table.freeze({hold=.15,travel=.4})
-- Pure: the flight `age` s in: progress 0..1 along the path and the fade (0 shown .. 1 gone); nil when over.
function F.flight(age)
 local f=F.Flight
 if age<0 then return 0,0 end
 if age>=f.hold+f.travel then return nil end
 if age<f.hold then return 0,0 end
 local u=(age-f.hold)/f.travel
 return u*u,math.clamp((u-.75)/.25,0,1)
end
-- Fable's Studio review 3: a burst of pops stacks 6 px up and 60 ms apart, at most 3 alive per merge point (within
-- `near` px, born within `life` s); a 4th adds its points into the newest one there instead.
F.PopStack=table.freeze({px=6,gap=.06,max=3,near=28,life=.7})
-- Pure: `pops` the pool ({active, bx, by, born}); returns the new pop's place in the stack (0, 1, 2) and nil, or nil and
-- the newest pop at that point to add into when the stack is full.
function F.popStack(pops,x,y,now)
 local s=F.PopStack
 local count,newest=0,nil
 for _,p in ipairs(pops)do
  if p.active and p.born and now-p.born<s.life and math.abs((p.bx or 0)-x)<=s.near and math.abs((p.by or 0)-y)<=s.near then
   count+=1
   if not newest or p.born>newest.born then newest=p end
  end
 end
 if count>=s.max then return nil,newest end
 return count,nil
end
-- Fable's Studio review 1: the score card must be on screen (it and every GUI above it Visible, its ScreenGui on) for
-- a pop to fly to it; otherwise the pop rises and fades as today (the welcome round hides the card).
function F.shown(gui)
 if typeof(gui)~="Instance"or not gui:IsA("GuiObject")or gui.AbsoluteSize.X<=0 then return false end
 local node=gui
 while node and node:IsA("GuiObject")do
  if not node.Visible then return false end
  node=node.Parent
 end
 return node~=nil and node:IsA("LayerCollector")and node.Enabled
end
F.Recoil=table.freeze({px=6,out=.04,back=.18})
-- Pure: the tier V recoil's offset (px, down) `t` s in; nil when over. Out in 40 ms, back on the push's curve shape.
function F.recoilAt(t,px)
 px=px or F.Recoil.px
 local k=F.pushCurve(t*(F.Push.out+F.Push.back)/(F.Recoil.out+F.Recoil.back))
 return if k then px*k else nil
end
F.Led=table.freeze({seconds=.3})
F.DangerEvery=F.Buzz.danger.every

return F
