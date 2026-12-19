-- Pocket Deck Slim: the 2D sprite shell, the wide glass LCD and the round HUD
-- that lives inside it (UI-SPEC-2026-11-12 sections 1, 4, 5.1 and 7).
-- Geometry is pure (DeckScreen.resolve); the instance tree is built once and
-- re-placed on every layout. Input is reported through callbacks; the board
-- renderer and the server rules stay with the caller.
local GuiService=game:GetService("GuiService")
local Shared=game:GetService("ReplicatedStorage").Shared
local Art=require(script.Parent.DeckArt)
local Kit=require(script.Parent.DeckKit)
local Assets=require(script.Parent.DeckAssets)
local Boot=require(script.Parent.DeckBoot)
local Config=require(Shared.BoardConfig)
-- Ball themes (batch 2026-11-13 R1): Next / Then are live themed balls with faces;
-- goals name a ball type with a flat colour circle that also steps in size.
local BallThemes=require(Shared.BallThemes)
local BallFaces=require(script.Parent.BallFaces)
local Sprite=require(script.Parent.JellySprite)
-- Round item icons (QA 2026-11-13 Q1 item 9) on the phone item button.
local ItemIcons=require(script.Parent.ItemIcons)
local UICopy=require(Shared.UICopy)
-- G2: the calm Welcome-round screen (switch CalmFirstDeck).
local FeatureFlags=require(Shared.FeatureFlags)
local Calm=require(script.Parent.DeckCalm)
-- Beta 34 QA: the deck's text knob on a computer (DeckText) and the goals in words (GoalWords).
local DeckText=require(script.Parent.DeckText)
local GoalWords=require(Shared.GoalWords)
-- Deck feel 2 (DECK-FEEL2-PLAN 5a, 8a): the chain bank's numbers and the switch. Off, the HUD as before.
local Feel2=require(script.Parent.DeckFeel2)
local L=Assets.Layout
local Screen={}
Screen.__index=Screen
Screen.Regular=Vector2.new(848,608)
Screen.Compact=Vector2.new(417,299)

local function rect(x,y,w,h)return{x=x,y=y,w=w,h=h}end
-- Section 1. `root` is the inset interactive root in view px; `aspect` is the
-- simulation's (Width + .8) / (Height + .8). The deck never grows past 1:1 so
-- the 1920x1080 reference keeps the mockup's s = 1.0.
-- Compact (phone landscape, UI-SPEC-COMPACT-2026-11-12 sections 1, 4 and 5):
-- no deck body and no UIScale; every rect is in root px. `kx, kh` is the
-- Roblox-controls keep-out at the top left (116 x 58 when unknown).
-- Compact v2, the slim frame (UI-SPEC-COMPACT-FRAME-2026-11-12, section 9 decisions):
-- one glass LCD between two shoulders, every HUD card inside the screen, the board
-- centred. Mirrors frame_geometry() in scripts/deck_art/build_compact_frame_mockups.py.
local RIM,BEZ,PAD,GAP=4,5,3,8
-- Pocket Menu rows (PocketMenu.Items): the pause menu, Resume, Restart, Quit and
-- Settings (QA Q5: the machines moved to the garden hub). One column when four 44 px
-- rows fit, else two columns that fill the left column first.
local POCKET_ITEMS=4
local function pocketGeometry(g)
 local s=g.screen;local pad=12
 local top=math.max(s.y+pad+36,g.kh+4)
 local avail=s.y+s.h-pad-top
 local n=POCKET_ITEMS
 local cols=if n*44+(n-1)*GAP<=avail then 1 else 2
 local rows=if cols==1 then n else math.ceil(n/2)
 local iw=if cols==1 then math.min(300,s.w-2*pad)else math.min(220,math.floor((s.w-2*pad-GAP)/2))
 local gx=s.x+math.floor((s.w-(iw*cols+GAP*(cols-1)))/2)
 local gy=top+math.max(0,math.floor((avail-(rows*44+(rows-1)*GAP))/2))
 local items={}
 for i=1,n do
  local left=cols==1 or i<=rows
  local c=if left then 0 else 1
  local r=if left then i-1 else i-rows-1
  items[i]=rect(gx+c*(iw+GAP),gy+r*(44+GAP),iw,44)
 end
 local tx=if s.y+pad<g.kh then math.max(s.x+pad,g.kx+4)else s.x+pad
 return{cols=cols,items=items,title=rect(tx,s.y+pad,s.x+s.w-pad-tx,28)}
end
Screen.pocketGeometry=pocketGeometry
Screen.PocketItems=POCKET_ITEMS
-- Plate grip either side of a phone menu sheet (UI-SPEC-COMPACT-FRAME 4).
-- QA v735 D1: the phone handheld's fit inside the root (px). `side` is the gap to the
-- left, right and bottom edges, `crown` the plate above the glass, `chin` the plate under it.
-- QA v751 P1: `margin` is the clear gap kept on every side of the whole shell (bumpers and
-- rounded corners included) and under the Roblox top bar; `aspect` is the body's locked
-- width / height on a phone. The shell is the largest one of that shape that fits, centred.
Screen.Fit={margin=8,aspect=2.3,crown=16,chin=14}
Screen.PairAngle=55 -- DECK-LAYOUT-SPEC-v834 row 6: A-to-B line, degrees from horizontal
-- v859 phone notes (Spencer): A "a bit more left", B a little down and to the right. Shares of
-- the wing width, applied after the 55 degree placement (the line ends up about 60-64 degrees).
-- Where the closer pair would cut B's hit under 44 px, B drops until the hits clear instead.
Screen.PairNudge=table.freeze({aLeft=.04,bRight=.02,bDown=.035})
-- The paw-print speaker (plate-overlay.png, 57 x 43 px box): hole centres as box shares, hole size.
Screen.SpeakerHoles=table.freeze({{.115,.36},{.29,.78},{.5,.21},{.71,.78},{.885,.36}})
Screen.SpeakerHole=Vector2.new(.21,.42)
function Screen.gripMargin(W)return if W>=800 then 40 elseif W>=700 then 24 else 6 end
-- DECK-LAYOUT-SPEC-v834 1: the wings are a share of the body (0.19, a Game Boy Micro
-- proportion), and every control is a share of its wing. `wingShare` is internal: when the
-- HUD would drop to one column at 0.19, the layout retries at the spec's fallback 0.175.
Screen.WingShare,Screen.WingFallback=.19,.175
function Screen.resolveCompact(W,H,aspect,kx,kh,wingShare)
 if wingShare==nil then
  local g=Screen.resolveCompact(W,H,aspect,kx,kh,Screen.WingShare)
  if g.layout=="one"or(g.column or 0)<96 then g=Screen.resolveCompact(W,H,aspect,kx,kh,Screen.WingFallback)end
  return g
 end
 kx=kx or 116;kh=kh or 58
 -- QA 2026-11-12: the glass starts under the Roblox controls (`top`), never behind them,
 -- and the shoulders are 18 px wider so the screen reads less wide.
 -- QA v735 D1 (the fit): the whole handheld sits inside the root, on every side.
 -- Root cause of the phone deck "wrong size" reports: this function never fitted the
 -- shell. The body was authored to run 32 px off the bottom of the root (H + 32) with
 -- the glass 4 px from the screen edge, and the bumpers sit 12 design px above the body,
 -- so they passed behind Roblox's buttons. It was not a timing fault: one input always
 -- gave that one layout. Now the body is Fit.side px in from the sides and the bottom,
 -- its bumpers start 2 px under the top bar, and the glass, the controls and MENU are
 -- laid out against `B` (the layout bottom, Fit.chin px above the body's edge), not H.
 -- Menu sheets still cover the whole root from `sheetTop`, 18 px under the bar.
 -- QA v751 P1 (real phone, 874x402 logical under a 58 px top bar): that fit stretched the
 -- body to whatever the root was and kept only 4 px at the sides and bottom and 2 px under
 -- the bar, which a phone's rounded screen corners and the bar's own buttons swallow. The
 -- shell is now one locked shape (Fit.aspect), the largest that leaves Fit.margin clear on
 -- all four sides of the safe area under the top bar, centred in it. Everything is laid
 -- out in body coordinates (x from the body's left edge) and shifted by `ox` at the end;
 -- only the menu sheets, which cover the root, and the back button stay in root px.
 local Fit=Screen.Fit
 local rootW=W
 local riseRatio=-L.shoulderL[2]/L.size.Y
 local availW,availH=W-2*Fit.margin,H-kh-2*Fit.margin
 local bodyH=math.floor(availH/(1+riseRatio))
 local bodyW=math.min(availW,math.floor(bodyH*Fit.aspect+.5))
 bodyH=math.min(bodyH,math.floor(bodyW/Fit.aspect+.5))
 local rise=math.ceil(riseRatio*bodyH)
 if bodyH+rise>availH then bodyH=availH-rise end
 local bodyTop=kh+Fit.margin+rise+math.floor((availH-bodyH-rise)/2)
 local bodyBottom=bodyTop+bodyH
 local ox=math.floor((rootW-bodyW)/2)
 W=bodyW
 local tier=if bodyH>=305 then 0 elseif bodyH>=265 then 1 else 2
 -- Spec rows 1-4: wing, d-pad, A and B as fractions (tier stays for everything else).
 local SW=math.floor(wingShare*bodyW+.5)
 local D=math.max(68,math.floor(.62*SW+.5));local A=math.max(64,math.floor(.54*SW+.5))
 -- Spec row 15 (BEZ 0.018 of the body) is not applied: the extra px cost the phone results
 -- screen its second goal row at 750x402 (InPlaceResults). The border stays 5.
 local top=bodyTop+Fit.crown
 local sheetTop=kh+18
 local rootH=H
 H=bodyBottom-Fit.chin+RIM -- B: every rect below is laid out as if the root ended here
 local g={s=1,compact=false,phone=true,mode="Compact",W=W,H=rootH,B=H,kx=kx,kh=kh,aspect=aspect,tier=tier,SW=SW,D=D,A=A,wingShare=wingShare,bez=BEZ,
  deck=rect(0,0,W,H),contentScale=1,pad=0}
 g.top=sheetTop;g.glassTop=top
 g.glass=rect(SW,top,W-2*SW,H-top-RIM)
 g.screen=rect(SW+BEZ,top+BEZ,W-2*SW-2*BEZ,H-top-RIM-2*BEZ)
 local x0,y0=SW+BEZ+PAD,top+BEZ+PAD
 local x1,y1=W-x0,H-(RIM+BEZ+PAD)
 local LW,LH=x1-x0,y1-y0
 g.x0,g.y0,g.x1,g.y1,g.LW,g.LH=x0,y0,x1,y1,LW,LH
 -- Board: full screen height unless the side columns would drop under 96.
 local full=math.floor(LH*aspect+.5)
 local bw=math.min(full,LW-2*GAP-2*96)
 local bh=if bw==full then LH else math.floor(bw/aspect+.5)
 local c2=math.floor((LW-bw-2*GAP)/2)
 local layout=if c2>=144 then "wide"elseif c2>=96 then "narrow"else "one"
 if layout=="one"then bw=math.min(full,LW-GAP-160);bh=if bw==full then LH else math.floor(bw/aspect+.5)end
 g.layout=layout;g.columns=if layout=="one"then 1 else 2
 local by=y0+math.floor((LH-bh)/2)
 local p=if H>=340 then 34 else 26
 g.goalPitch=p
 local t0=if y0<kh then math.max(x0,kx+4)else x0
 g.t0=t0
 local bx
 if layout~="one"then
  bx=x0+math.floor((LW-bw)/2)
  local L0,L1,R0,R1=x0,bx-GAP,bx+bw+GAP,x1
  local c,rc=L1-L0,R1-R0
  g.L0,g.L1,g.R0,g.R1,g.column,g.columnR=L0,L1,R0,R1,c,rc
  local tw=L1-t0
  local gy
  if layout=="wide"then
   if tw>=154 then g.chain=rect(L1-64,y0,64,44);g.score=rect(t0,y0,tw-64-GAP,44);g.chainIn="pill"
   else g.score=rect(t0,y0,tw,44);g.chainIn=if tw>=130 then "score"else "goals"end
   gy=y0+52
  else
   -- Narrow (decision 5): Chain in the first row beside the Roblox controls, Score under it.
   if tw>=64 then g.chain=rect(t0,y0,tw,44);g.chainIn="pill"else g.chainIn="goals"end
   g.score=rect(L0,y0+52,c,44);gy=y0+104
   -- v933 QA: a short phone (568 x 320) has no room for three goals above the quest handle.
   -- There the chain moves into the Goals header and Score takes the first row.
   if tw>=64 and(y1-44-GAP)-gy<24+3*20+6 then
    g.chain=nil;g.chainIn="goals";g.score=rect(t0,y0,tw,44);gy=y0+52
   end
  end
  g.goalsTop=gy;g.goals=rect(L0,gy,c,math.min(24+3*p+6,y1-gy))
  local qp=if H>=380 then 36 else 34;local qh=24+3*qp+8
  if layout=="wide"and y1-qh>=gy+24+3*p+6+GAP then g.quests=rect(L0,y1-qh,c,qh);g.questPitch=qp
  else g.handle=rect(L0,y1-44,c,44)end
  -- v933 QA: three goals (Hard) must end above the quest handle; the row pitch closes to fit.
  if g.handle then
   local room=g.handle.y-GAP-gy
   local fit=math.floor((room-30)/3)
   if fit<p then p=math.max(20,fit);g.goalPitch=p end
   g.goals=rect(L0,gy,c,math.min(24+3*p+6,room))
  end
  local nh=if H>=340 then 64 else 44
  g.next=rect(R0,y0,rc,nh)
  -- Three 44 px rows 52 apart; a short screen (the fitted shell on a 320 px phone) closes
  -- the pitch so Win pays still ends inside the screen.
  local ry=y0+nh+GAP;local rp=math.min(52,math.floor((y1-ry-44)/2))
  g.eggs=rect(R0,ry,rc,44);g.difficulty=rect(R0,ry+rp,rc,44);g.winPays=rect(R0,ry+2*rp,rc,44)
  local top=y0+nh+GAP+156
  local rows=math.min(3,math.floor((y1-top-30)/28))
  if rows>=2 then g.controls=rect(R0,y1-(30+rows*28),rc,30+rows*28);g.controlRows=rows else g.controlRows=0 end
  g.toast=Vector2.new(R0+math.floor(rc/2),y1-48)
 else
  bx=x1-bw
  local L0,L1=x0,bx-GAP;local c=L1-L0
  g.L0,g.L1,g.column,g.columnR=L0,L1,c,0
  local tw=L1-t0
  g.next=rect(L1-76,y0,76,44)
  if tw>=76+GAP+64+GAP+84 then g.chain=rect(L1-76-GAP-64,y0,64,44);g.score=rect(t0,y0,tw-76-64-2*GAP,44);g.chainIn="pill"
  else g.score=rect(t0,y0,tw-76-GAP,44);g.chainIn="goals"end
  local gh=24+3*p+6
  g.goalsTop=y0+52;g.goals=rect(L0,y0+52,c,gh)
  local ry=y0+52+gh+GAP;local ew=if c>=200 then 88 else 58
  g.eggs=rect(L0,ry,ew,44);g.difficulty=rect(L0+ew+GAP,ry,c-ew-GAP,44)
  local wy=ry+52
  g.winPays=rect(L0,wy,c,if wy+44<=y1-52 then 44 else y1-52-wy)
  g.handle=rect(L0,y1-44,c,44);g.controlRows=0
  g.toast=Vector2.new(L0+math.floor(c/2),y1-44-48)
 end
 g.chainInGoals=g.chainIn=="goals"
 g.board=rect(bx,by,bw,bh);g.lcd=g.board;g.boardLocal=rect(0,0,bw,bh);g.authored=Vector2.new(bw,bh)
 -- Shoulders (QA v760, the handheld layout): both grips are composed around the body's
 -- mid height, like the desktop deck. Left: the wordmark 15% of the body's height under
 -- its top edge, the LED, the d-pad centred on the body, MENU at the bottom. Right: A
 -- above and to the outside, B (the item button) below and to the inside, the pair
 -- centred on the same mid line. A and B are a size smaller than before (92 / 58 at the
 -- large tier), still well over 44 px with their hit areas.
 local mid=math.floor((bodyTop+bodyBottom)/2);local cx=math.floor(SW/2)
 -- Spec rows 9-12: one optical line at mid + 0.03 body, the wordmark 60% of the wing and
 -- 13% down the body, a small quiet MENU pill centred 86% down the body.
 local optical=mid+math.floor(.03*bodyH+.5)
 -- (the wordmark keeps 26 px from the body's rounded corner on narrow wings: DeckFit)
 local ww=math.min(math.floor(.60*SW+.5),SW-52);local wh=math.floor(ww*16/41+.5)
 local menuCy=bodyTop+math.floor(.86*bodyH+.5)
 local mhit=math.min(84,SW-8)
 g.menuHit=rect(cx-math.floor(mhit/2),menuCy-22,mhit,44)
 -- The d-pad never comes closer than 76 px to MENU's hit area, so its 144 px hit box
 -- holds; on a short body it then sits a little above the mid line. The wordmark gives
 -- way next (never higher than 6 px under the glass top), then the d-pad moves down.
 local lowest=g.menuHit.y-4-72
 local dcy=math.min(optical,lowest)
 local wordY=math.max(kh+12,top+10,bodyTop+math.floor(bodyH*.13+.5))
 do
  local ledRoom=math.max(8,math.floor(34*math.min(bodyW/L.size.X,bodyH/L.size.Y)+.5))+4
  local need=wh+ledRoom+math.floor(D/2)
  if wordY+need>dcy then
   wordY=math.max(kh+12,top+6,dcy-need)
   dcy=math.min(lowest,math.max(dcy,wordY+need))
  end
 end
 g.dpad=rect(cx-math.floor(D/2),dcy-math.floor(D/2),D,D)
 local mw=math.floor(.45*SW+.5)
 g.menu=rect(cx-math.floor(mw/2),menuCy-12,mw,24)
 -- QA v2 R2.4 (phone d-pad hit areas): one box over the d-pad, the shoulder's width less
 -- 4 px a side, up to 144 high, clear of the keep-out above and of MENU below.
 -- Rounds: Left / Right are the box's two tall halves (Up / Down are off).
 -- Menus: Up, Left + Right and Down are three rows (Up / Down select); a box too short
 -- for three 44 px rows keeps the round split in menus too (g.dpadUp nil).
 local bx0,bw0=4,SW-8;local half=math.floor(bw0/2)
 local reach=math.max(22,math.min(dcy-(kh+4),g.menuHit.y-4-dcy))
 local boxH=math.min(2*reach,math.max(144,D+56))
 local by0=dcy-math.floor(boxH/2)
 g.dpadBox=rect(bx0,by0,bw0,boxH)
 g.dpadLeft=rect(bx0,by0,half,boxH);g.dpadRight=rect(bx0+half,by0,bw0-half,boxH)
 local rh=math.floor(boxH/3)
 if rh>=44 then
  g.dpadUp=rect(bx0,by0,bw0,rh);g.dpadDown=rect(bx0,by0+boxH-rh,bw0,rh)
  g.dpadMenuLeft=rect(bx0,by0+rh,half,boxH-2*rh);g.dpadMenuRight=rect(bx0+half,by0+rh,bw0-half,boxH-2*rh)
 end
 g.wordmark=if ww>=40 and wordY+wh<=g.dpad.y-8 then rect(cx-math.floor(ww/2),wordY,ww,wh)else nil
 -- A and B (spec rows 3-8): A 0.54 of the wing, B 0.63 of A (Spencer: "A big, B smaller"),
 -- 0.10 of the wing apart on a 55 degree diagonal, A up and out, B down and in. The pair's
 -- box (B's left edge to A's right edge) is centred on the wing, then 1.5% of the wing
 -- towards the glass, off the rounded far edge; its visual mass (A's top to the Items
 -- caption's bottom) is centred on the same optical line as the d-pad.
 local ib=math.max(44,math.floor(.63*A+.5))
 local apart=A/2+ib/2+math.floor(.10*SW+.5)
 local dx,dy=math.floor(apart*math.cos(math.rad(Screen.PairAngle))+.5),math.floor(apart*math.sin(math.rad(Screen.PairAngle))+.5)
 local boxW=ib/2+dx+A/2
 local ixc=math.floor(W-cx-boxW/2-.015*SW+ib/2+.5)
 local nudge=Screen.PairNudge
 local nA,nB=math.floor(nudge.aLeft*SW+.5),math.floor(nudge.bRight*SW+.5)
 dy+=math.floor(nudge.bDown*SW+.5)
 -- Closer in x, the hits would be cut at the midpoint below B's 44 px; there B drops a few
 -- more px until the two hits clear each other vertically, so A still gets its whole move.
 if dx-nA-nB<2*(44-math.floor((ib+8)/2))+2 then dy=math.max(dy,math.ceil((A+8)/2)+math.floor((ib+8)/2))end
 local axc=ixc+dx-nA
 ixc+=nB;dx-=nA+nB
 local massH=A/2+dy+ib/2+4+17
 local ay=math.floor(optical-massH/2+A/2+.5)
 ay=math.max(top+4+math.floor((A+8)/2),math.min(ay,H-6-math.floor((ib+8)/2)-dy))
 g.pairAngle=math.deg(math.atan2(dy,dx))
 g.a=Vector2.new(axc,ay)
 local aHit=rect(axc-math.floor((A+8)/2),ay-math.floor((A+8)/2),A+8,A+8)
 -- Round items (BUILD-PLAN 2026-11-13 item 4): the item button is B, below and inside A.
 local iy=ay+dy
 g.item=rect(ixc-math.floor(ib/2),iy-math.floor(ib/2),ib,ib)
 local itemHit=rect(ixc-math.floor((ib+8)/2),iy-math.floor((ib+8)/2),ib+8,ib+8)
 if itemHit.x+itemHit.w>aHit.x and itemHit.y<aHit.y+aHit.h then
  local cut=math.floor((axc+ixc)/2)
  -- 1 px apart (taken from A's larger hit): odd button sizes put the drawn hits on half
  -- pixels, which would touch.
  itemHit.w=cut-itemHit.x;local aRight=aHit.x+aHit.w;aHit.x=cut+1;aHit.w=aRight-cut-1
 end
 g.aHit,g.itemHit=aHit,itemHit
 -- QA v2 R6.1: the full handheld drawn around the same LCD. The body sits 4 px in from
 -- the sides and 16 px above the glass and runs off the bottom edge (the board keeps
 -- H - 80), so the background pattern shows above and beside it. The shell sprites map
 -- the desktop 1600 x 800 layout onto the body; every rect is whole px.
 local body=rect(0,bodyTop,W,bodyBottom-bodyTop)
 local sx,sy=body.w/1600,body.h/800
 local function map(r)
  local mx=body.x+math.floor(r[1]*sx+.5);local my=body.y+math.floor(r[2]*sy+.5)
  return rect(mx,my,body.x+math.floor((r[1]+r[3])*sx+.5)-mx,body.y+math.floor((r[2]+r[4])*sy+.5)-my)
 end
 g.body=body;g.shellScale=math.min(sx,sy)
 g.shell={shadow=map(L.shadow),shoulderL=map(L.shoulderL),shoulderR=map(L.shoulderR),band=body,plate=map(L.plate)}
 -- LED between the wordmark and the d-pad disc; none when they leave no room.
 local ls=math.max(8,math.floor(34*g.shellScale+.5))
 local ledTop=if g.wordmark then g.wordmark.y+g.wordmark.h else kh+4
 local ledGap=g.dpad.y-ledTop
 g.led=if ledGap>=ls+4 then rect(cx-math.floor(ls/2),ledTop+math.floor((ledGap-ls)/2),ls,ls)else nil
 -- v859 (Spencer: "look like that model in game even on mobile"): the desktop's paw-print
 -- speaker, under A and right of B as on the desktop plate, only where it clears A, B, the
 -- Items caption and the body's rounded corner.
 do
  local sw=math.max(26,math.floor(.9*ib+.5));local shh=math.floor(sw*.75+.5)
  local right,bottom=body.x+body.w,body.y+body.h
  local scx=math.min(axc+math.floor(.34*A+.5),right-14-math.floor(sw/2))
  local scy=math.min(iy+math.floor(.62*ib+.5),bottom-10-math.floor(shh/2))
  local sp=rect(scx-math.floor(sw/2),scy-math.floor(shh/2),sw,shh)
  local function clear(r,pad)return sp.x+sp.w+pad<=r.x or r.x+r.w+pad<=sp.x or sp.y+sp.h+pad<=r.y or r.y+r.h+pad<=sp.y end
  local capW=ib+24
  local caption=rect(ixc-math.floor(capW/2),iy+math.floor(ib/2)+4,capW,17)
  local aRect=rect(axc-math.floor(A/2),ay-math.floor(A/2),A,A)
  local ok=clear(g.item,4)and clear(caption,2)and clear(aRect,4)and sp.x>=g.glass.x+g.glass.w+6
  -- The body's corner: treat it as a radius of 0.2 of the body height.
  local r=math.floor(.2*body.h+.5);local ccx,ccy=right-r,bottom-r
  if ok and sp.x+sp.w>ccx and sp.y+sp.h>ccy then
   ok=math.sqrt((sp.x+sp.w-ccx)^2+(sp.y+sp.h-ccy)^2)<=r-6
  end
  g.speaker=if ok then sp else nil
 end
 -- Body coordinates to root coordinates: every rect, point and column edge moves by ox.
 if ox~=0 then
  local moved={}
  local function shift(r)
   if moved[r]then return end
   moved[r]=true;r.x+=ox
  end
  for key,value in pairs(g)do
   if type(value)=="table"and key~="deck"and key~="boardLocal"then
    if value.x and value.w then shift(value)else for _,r in pairs(value)do if type(r)=="table"and r.x and r.w then shift(r)end end end
   end
  end
  for _,key in ipairs({"x0","x1","L0","L1","R0","R1","t0"})do if g[key]then g[key]+=ox end end
  g.toast+=Vector2.new(ox,0);g.a+=Vector2.new(ox,0)
 end
 g.ox=ox;g.bodyW=bodyW
 W=rootW;g.W=W;g.deck=rect(0,0,W,H)
 g.back=rect(W-56,8,44,44)
 -- Menu sheet (section 4): plate grips `mg` either side; v1 rules shift in by mg - 6.
 local mg=Screen.gripMargin(W)
 g.mg=mg;g.off=mg-6
 -- Sheets also sit under the Roblox controls: their content is padded down by `top`
 -- (Screen:placeOverlay), so in sheet coordinates there is no keep-out.
 local SH=rootH-sheetTop
 g.sheet=rect(mg+2,sheetTop,W-2*mg-4,SH-8);g.hx=mg+18
 g.cw=math.floor((W-2*mg-48)/3);g.ch=SH-140;g.actionY=SH-66
 g.pocket=pocketGeometry(g)
 return g
end

function Screen.resolve(root,aspect,keep)
 local W,H=root.X,root.Y
 if W>=H*1.2 and(H<500 or W<1000)then
  return Screen.resolveCompact(W,H,aspect,keep and keep.kx,keep and keep.kh)
 end
 local s=math.min((W-48)/1600,(H-48-12)/800,1)
 local compact=s<.75
 -- QA v735 D1: Small (tablets, small windows) fits the whole handheld too. It used to size
 -- the LCD to the root's height ((H - 8) / 608), which pushed the body off every edge.
 if compact then s=math.min((W-16)/1600,(H-16+L.shoulderL[2])/800)end
 local deck=rect((W-1600*s)/2,(H-800*s)/2+(if compact then -L.shoulderL[2]*s/2 else 10),1600*s,800*s)
 local lcd=rect(deck.x+L.lcd[1]*s,deck.y+L.lcd[2]*s,L.lcd[3]*s,L.lcd[4]*s)
 local authored=if compact then Screen.Compact else Screen.Regular
 local scale=lcd.h/authored.Y
 -- Board: height fixed by padding, width solved from the simulation aspect, centred.
 local pad=if compact then 6 else 12
 local bh=authored.Y-pad*2;local bw=math.floor(bh*aspect+.5)
 local board=rect(math.floor((authored.X-bw)/2+.5),pad,bw,bh)
 local column=math.floor((authored.X-pad*4-bw)/2)
 return{s=s,compact=compact,mode=if compact then "Small"else "Regular",deck=deck,lcd=lcd,authored=authored,
  contentScale=scale,pad=pad,column=column,boardLocal=board,
  board=rect(lcd.x+board.x*scale,lcd.y+board.y*scale,board.w*scale,board.h*scale)}
end

local function image(parent,name,id,z,props)
 local i=Kit.node("ImageLabel",parent,{Name=name,BackgroundTransparency=1,Image=id,ZIndex=z,Active=false,ScaleType=Enum.ScaleType.Stretch})
 if props then for k,v in pairs(props)do i[k]=v end end
 return i
end
local function placeU(node,r,s)node.Position=UDim2.fromOffset(r[1]*s,r[2]*s);node.Size=UDim2.fromOffset(r[3]*s,r[4]*s)end

function Screen.new(options)
 local self=setmetatable({options=options,callbacks={},hud={},held={}},Screen)
 Screen.current=self -- batch 2: the deck peeker's host (MomentsClient; never through init.client)
 local parent=options.parent
 local root=Kit.node("Frame",parent,{Name="PocketDeck",BackgroundTransparency=1,ZIndex=0,Active=false,Size=UDim2.fromOffset(1600,800)})
 self.root=root
 -- QA v760: the deck's own UI is tinted by the equipped faceplate (DeckArt PlateSurface).
 Art.plateSurface(root)
 local I=Assets.Image
 self.shadow=image(root,"Shadow",I.shadow,1,{ScaleType=Enum.ScaleType.Slice,SliceCenter=Rect.new(189,189,191,191)})
 self.shoulders={image(root,"ShoulderL",I.shoulder,2),image(root,"ShoulderR",I.shoulder,2)}
 self.band=image(root,"Band",I.band,3)
 self.plate=image(root,"Faceplate",Assets.Faceplate.sherbet,4)
 -- Finish overlay (gloss, water, aurora, sparkle) sits between the plate and plate-overlay.
 self.finish=image(root,"FinishOverlay","",5,{ImageTransparency=1,Visible=false})
 self.plateOverlay=image(root,"PlateOverlay",I.plateOverlay,5)
 self.wordmarkShadow=image(root,"WordmarkShadow",I.wordmark,6,{ResampleMode=Enum.ResamplerMode.Pixelated,ImageColor3=Color3.new(1,1,1),ImageTransparency=.7})
 self.wordmark=image(root,"Wordmark",I.wordmark,6,{ResampleMode=Enum.ResamplerMode.Pixelated})
 self.glass=image(root,"Glass",I.glass,7)
 self.led=image(root,"Led",I.led,11)
 -- LCD: panel glass with one white 3% to black 12% overlay gradient.
 -- Compact v2: the plate lip and shade, one glass (bezel) between the shoulders and the lit screen in it.
 self.phoneNodes={}
 local function phoneNode(node)node.Visible=false;table.insert(self.phoneNodes,node);return node end
 -- QA v2 R6.1: the phone draws the desktop plate overlay now, so the full-root lip and
 -- shade stay hidden (kept for the instance names).
 self.plateLip=Kit.frame(root,"PlateLip",nil,UDim2.new(),UDim2.new(1,0,.3,0));self.plateLip.ZIndex=5;self.plateLip.Visible=false
 self.plateLip.BackgroundTransparency=0;self.plateLip.BackgroundColor3=Color3.new(1,1,1)
 Kit.node("UIGradient",self.plateLip,{Rotation=90,Transparency=NumberSequence.new(.75,1)})
 self.plateShade=Kit.frame(root,"PlateShade",nil,UDim2.fromScale(0,.62),UDim2.fromScale(1,.38));self.plateShade.ZIndex=5;self.plateShade.Visible=false
 self.plateShade.BackgroundTransparency=0;self.plateShade.BackgroundColor3=Color3.new(0,0,0)
 Kit.node("UIGradient",self.plateShade,{Rotation=90,Transparency=NumberSequence.new(1,.71)})
 self.glassLip=phoneNode(Kit.frame(root,"GlassLip",nil,UDim2.new(),UDim2.new(),18));self.glassLip.ZIndex=5
 Kit.stroke(self.glassLip,nil,1.5,.76)
 self.boardBezel=phoneNode(Kit.frame(root,"Glass",nil,UDim2.new(),UDim2.new(),16));self.boardBezel.ZIndex=6
 self.boardBezel.BackgroundTransparency=0;self.boardBezel.BackgroundColor3=Color3.new(1,1,1)
 Kit.node("UIGradient",self.boardBezel,{Rotation=90,Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromHex("#16181D")),ColorSequenceKeypoint.new(.5,Color3.fromHex("#08090B")),ColorSequenceKeypoint.new(1,Color3.fromHex("#020203"))})})
 Kit.stroke(self.boardBezel,nil,1,.82)
 -- Toy Shell 6 / R1.7: the LCD around the board is the deck's well glass (navy on most
 -- decks), its cards trays; the board itself keeps its own colours.
 local screenPanel=phoneNode(Kit.frame(root,"Screen","well",UDim2.new(),UDim2.new(),11));screenPanel.ZIndex=7
 local stint=Kit.frame(screenPanel,"Gradient",nil,UDim2.new(),UDim2.fromScale(1,1),11);stint.BackgroundTransparency=0;stint.BackgroundColor3=Color3.new(1,1,1)
 Kit.node("UIGradient",stint,{Rotation=90,Color=ColorSequence.new(Color3.new(1,1,1),Color3.new(0,0,0)),Transparency=NumberSequence.new(.97,.88)})
 Kit.stroke(screenPanel,nil,1,.91)
 self.screenPanel=screenPanel
 -- Dark wells the d-pad and A sit in (diameter + 10), as on desktop.
 self.wells={}
 for _,id in ipairs({"DPad","A","B"})do -- v816: B gets A's recessed well too
  local w=phoneNode(Kit.frame(root,id.."Well",nil,UDim2.new(),UDim2.new(),999));w.ZIndex=8
  w.BackgroundTransparency=.66;w.BackgroundColor3=Color3.new(0,0,0);Kit.stroke(w,nil,1.5,.7)
  self.wells[id]=w
 end
 self.rims={}
 local lcd=Kit.frame(root,"LCD","well",UDim2.new(),UDim2.fromOffset(848,608),30);lcd.ZIndex=8;lcd.ClipsDescendants=true
 local tint=Kit.frame(lcd,"Gradient",nil,UDim2.new(),UDim2.fromScale(1,1));tint.BackgroundTransparency=0;tint.BackgroundColor3=Color3.new(1,1,1)
 Kit.node("UIGradient",tint,{Rotation=90,Color=ColorSequence.new(Color3.new(1,1,1),Color3.new(0,0,0)),Transparency=NumberSequence.new(.97,.88)})
 self.lcd=lcd
 local content=Kit.frame(lcd,"Content",nil,UDim2.new(),UDim2.fromOffset(848,608));content.ZIndex=lcd.ZIndex+2
 self.contentScale=Kit.node("UIScale",content,{Scale=1});self.content=content
 -- Hardware: d-pad disc with four hit quadrants, Menu pill, A and B.
 self.dpad=image(root,"DPad",I.dpadDisc,9)
 self.dpadArrows=image(self.dpad,"Arrows",I.dpadArrows,10,{Size=UDim2.fromScale(1,1)})
 self.dpadPress=image(self.dpad,"Press",I.dpadPress,11,{Size=UDim2.fromScale(1,1),Visible=false})
 self.quadrants={}
 for _,dir in ipairs({"Left","Right","Up","Down"})do
  local q=Kit.node("TextButton",root,{Name="DPad"..dir,Text="",BackgroundTransparency=1,AutoButtonColor=false,ZIndex=12,Selectable=false})
  q:SetAttribute("AccessibleLabel","D-pad "..string.lower(dir))
  self.quadrants[dir]=q
  q.InputBegan:Connect(function(input)
   local t=input.UserInputType
   if t==Enum.UserInputType.MouseButton1 or t==Enum.UserInputType.Touch then
    self:keyInput(dir,true,input)
    if self.callbacks.dpad then self.callbacks.dpad(dir,input)end
   end
  end)
  q.InputEnded:Connect(function(input)
   local t=input.UserInputType
   if t==Enum.UserInputType.MouseButton1 or t==Enum.UserInputType.Touch then self:keyInput(dir,false,input)end
  end)
 end
 self.menu=Kit.node("ImageButton",root,{Name="MenuPill",Image=I.menuPill,BackgroundTransparency=1,ZIndex=10,AutoButtonColor=false,
  ScaleType=Enum.ScaleType.Slice,SliceCenter=Rect.new(44,43,204,45),Selectable=false})
 self.menu:SetAttribute("AccessibleLabel","Menu")
 self.menuLabel=Kit.text(self.menu,"Strong","MENU",nil,{Size=UDim2.fromScale(1,1),TextXAlignment=Enum.TextXAlignment.Center,TextColor3=Color3.fromHex("#E6E9EE")})
 self.menuHit=Kit.node("TextButton",self.menu,{Name="Hit",Text="",BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),ZIndex=12,Selectable=false})
 self.menuHit.Activated:Connect(function()if self.callbacks.menu then self.callbacks.menu()end end)
 self.buttons={}
 for _,id in ipairs({"A","B"})do
  local holder=Kit.node("Frame",root,{Name="Button"..id,BackgroundTransparency=1,ZIndex=10})
  local base=image(holder,"Base",I.buttonBase,10,{Size=UDim2.fromScale(1,1)})
  local gloss=image(holder,"Gloss",I.buttonGloss,11,{Size=UDim2.fromScale(1,1)})
  local letter=Kit.text(holder,"Title",id,nil,{Name="Letter",ZIndex=12,AnchorPoint=Vector2.new(.5,.5),TextXAlignment=Enum.TextXAlignment.Center,
   FontFace=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.ExtraBold),LineHeight=1})
  letter.TextColor3=if id=="A"then Kit.Color.ink else Kit.Color.soft
  if id=="B"then base.ImageColor3=Color3.fromHex("#3A3E47")end
  local hit=Kit.node("TextButton",holder,{Name="Hit",Text="",BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),ZIndex=13,Selectable=false})
  hit:SetAttribute("AccessibleLabel",if id=="A"then "A: drop or confirm"else "B: back")
  self.buttons[id]={holder=holder,base=base,gloss=gloss,letter=letter,hit=hit}
  hit.InputBegan:Connect(function(input)
   local t=input.UserInputType
   if t==Enum.UserInputType.MouseButton1 or t==Enum.UserInputType.Touch then
    self:keyInput(id,true,input)
    if id=="A"and t==Enum.UserInputType.Touch and self.feel then self.feel:touchTick()end
   end
  end)
  hit.InputEnded:Connect(function(input)
   local t=input.UserInputType
   if t==Enum.UserInputType.MouseButton1 or t==Enum.UserInputType.Touch then self:keyInput(id,false,input)end
  end)
  hit.Activated:Connect(function()local cb=self.callbacks[id];if cb then cb()end end)
 end
 -- Phone item button under A (round items): front item's glyph and a count badge.
 -- Always drawn on the phone; with an empty belt the caller shows "You have no items".
 do
  -- ZIndex 11: above the B sprite it sits on (QA v2 R6.1).
  local holder=phoneNode(Kit.node("Frame",root,{Name="ButtonItem",BackgroundTransparency=1,ZIndex=11}))
  local disc=Kit.frame(holder,"Disc","raised",UDim2.new(),UDim2.fromScale(1,1),999);disc.BackgroundTransparency=0
  local ring=Kit.node("UIStroke",disc,{Name="Ring",Thickness=2.5,Color=Color3.new(1,1,1),Transparency=.55,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
  -- v842 phone notes: LineHeight 1 so the letter's line box is the glyph's own, centred in
  -- the disc (Kit's text line height pushed it off centre).
  local glyph=Kit.text(disc,"Title","B",nil,{Name="Glyph",Size=UDim2.fromScale(1,1),TextXAlignment=Enum.TextXAlignment.Center,FontFace=Kit.Type.Heading[3],LineHeight=1})
  local icon=ItemIcons.new(disc,nil,nil);icon.Size=UDim2.fromScale(.6,.6)
  -- v816: the count badge sits at B's top-left (top-right pointed into the gap towards A).
  local badge=Kit.frame(holder,"Badge",nil,UDim2.new(0,4,0,4),UDim2.fromOffset(20,20),999)
  badge.AnchorPoint=Vector2.new(.5,.5);badge.BackgroundTransparency=0;badge.BackgroundColor3=Kit.Color.ink;badge.ZIndex=disc.ZIndex+3;badge.Visible=false
  Kit.stroke(badge,nil,1.5,.3)
  local count=Kit.text(badge,"Label","",nil,{Name="Count",Size=UDim2.fromScale(1,1),TextXAlignment=Enum.TextXAlignment.Center,TextColor3=Kit.Color.text})
  local caption=Kit.text(holder,"Label",UICopy.get("phoneDeck.b.items"),"soft",{Name="Caption",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,1,4),Size=UDim2.new(1,24,0,17),TextXAlignment=Enum.TextXAlignment.Center})
  local hit=Kit.node("TextButton",holder,{Name="Hit",Text="",BackgroundTransparency=1,AutoButtonColor=false,AnchorPoint=Vector2.new(.5,.5),
   Position=UDim2.fromScale(.5,.5),ZIndex=disc.ZIndex+5,Selectable=false})
  hit:SetAttribute("AccessibleLabel","Items")
  hit.Activated:Connect(function()local cb=self.callbacks.item;if cb then cb()end end)
  -- The B sprite under it presses with it (QA v2 R6.1).
  hit.InputBegan:Connect(function(input)
   local t=input.UserInputType
   if t==Enum.UserInputType.MouseButton1 or t==Enum.UserInputType.Touch then self:keyInput("B",true,input)end
  end)
  hit.InputEnded:Connect(function(input)
   local t=input.UserInputType
   if t==Enum.UserInputType.MouseButton1 or t==Enum.UserInputType.Touch then self:keyInput("B",false,input)end
  end)
  self.itemButton={holder=holder,disc=disc,ring=ring,glyph=glyph,icon=icon,badge=badge,count=count,caption=caption,hit=hit}
 end
 -- v859: the desktop plate's paw-print speaker, drawn on the phone (the plate overlay that
 -- carries it on desktop is off there). Five holes measured from plate-overlay.png.
 do
  local holder=phoneNode(Kit.node("Frame",root,{Name="Speaker",BackgroundTransparency=1,ZIndex=7}))
  local holes=Kit.node("Frame",holder,{Name="Holes",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=7})
  for index,at in ipairs(Screen.SpeakerHoles)do
   local lip=Kit.node("Frame",holes,{Name="Lip"..index,BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.78,BorderSizePixel=0,AnchorPoint=Vector2.new(.5,.5),
    Position=UDim2.new(at[1],0,at[2],1),Size=UDim2.fromScale(Screen.SpeakerHole.X,Screen.SpeakerHole.Y),ZIndex=7})
   Kit.node("UICorner",lip,{CornerRadius=UDim.new(.5,0)})
   local hole=Kit.node("Frame",holes,{Name="Hole"..index,BackgroundColor3=Color3.fromRGB(9,10,14),BackgroundTransparency=.16,BorderSizePixel=0,AnchorPoint=Vector2.new(.5,.5),
    Position=UDim2.fromScale(at[1],at[2]),Size=UDim2.fromScale(Screen.SpeakerHole.X,Screen.SpeakerHole.Y),ZIndex=8})
   Kit.node("UICorner",hole,{CornerRadius=UDim.new(.5,0)})
  end
  self.speaker={holder=holder,holes=holes}
 end
 -- Board well behind the board renderer. No border (UI-SPEC-REDESIGN-MENUS 6.1):
 -- the well reads as a recess from the LCD gradient, not from a stroke.
 self.well=Kit.frame(content,"BoardWell","well",UDim2.new(),UDim2.new(),14)
 -- The glare floats above every LCD layer, including the board and results.
 -- The overlay parent uses Global ZIndex (board renderer at 1 to 8, its corner mask at 100).
 self.glare=image(options.overlayParent or parent,"LCDGlare",I.glare,120,{ImageTransparency=.15})
 -- The results screen is its own layer at the LCD rect, above the board.
 local results=Kit.frame(options.overlayParent or parent,"DeckResults","well",UDim2.new(),UDim2.fromOffset(848,608),30) -- Toy Shell: LCD glass under the result trays
 results.ZIndex=30;results.ClipsDescendants=true;results.Visible=false;results.Active=true
 Art.plateSurface(results)
 local rtint=Kit.frame(results,"Gradient",nil,UDim2.new(),UDim2.fromScale(1,1));rtint.BackgroundTransparency=0;rtint.BackgroundColor3=Color3.new(1,1,1)
 Kit.node("UIGradient",rtint,{Rotation=90,Color=ColorSequence.new(Color3.new(1,1,1),Color3.new(0,0,0)),Transparency=NumberSequence.new(.97,.88)})
 local rcontent=Kit.frame(results,"Content",nil,UDim2.new(),UDim2.fromOffset(848,608));rcontent.ZIndex=results.ZIndex+2
 self.resultsScale=Kit.node("UIScale",rcontent,{Scale=1})
 self.results,self.resultsContent=results,rcontent
 self.resultsLayer={layer=results,tint=rtint,rim=self:rim(results)}
 results:GetPropertyChangedSignal("Visible"):Connect(function()self:applyTransparency()end)
 self.overlays={}
 -- Boot (section 6): above every LCD layer, below the glare.
 local bootHost=Kit.frame(options.overlayParent or parent,"DeckBoot",nil,UDim2.new(),UDim2.fromOffset(848,608),30)
 bootHost.ZIndex=110;bootHost.ClipsDescendants=true;bootHost.Active=false
 self.bootHost=bootHost;self.boot=Boot.new(bootHost,{audio=options.audio})
 -- Back arrow lives on the interactive root, never on the deck body.
 self.back=Kit.backArrow(options.viewRoot,false)
 self.back.root.Activated:Connect(function()if self.back.enabled and self.callbacks.back then self.callbacks.back()end end)
 self.toaster=Kit.toaster(options.viewRoot)
 GuiService:GetPropertyChangedSignal("PreferredTransparency"):Connect(function()self:applyTransparency()end)
 -- DECK-FEEL-BRIEF 2, 3, 6, 7 (Alive deckfeel): holds, the body press shade, the stepper, the polish.
 self.feel=require(script.Parent.DeckFeelScreen).new(self)
 -- Beta 41 review: a touch on a drawn key that ends anywhere (slid off the key) lets the key go
 self.touchHolds=require(script.Parent.DeckFeel).touches()
 game:GetService("UserInputService").InputEnded:Connect(function(input)
  if input.UserInputType~=Enum.UserInputType.Touch then return end
  local id=self.touchHolds:up(input)
  if id and not self.touchHolds:holding(id)then self:press(id,false)end
 end)
 return self
end

function Screen:on(name,callback)self.callbacks[name]=callback end

-- A full-LCD screen layer above the board (difficulty picker, quest log),
-- placed exactly like the results layer. Content is authored at 848x608 and
-- scaled to the LCD (compact LCDs scale the same layout down).
-- options.lcd (the Pocket Menu): on a phone the layer sits in the lit screen
-- rect between the shoulders instead of becoming a full sheet.
function Screen:addOverlay(name,z,options)
 local layer=Kit.frame(self.options.overlayParent or self.options.parent,name,"panel",UDim2.new(),UDim2.fromOffset(848,608),30)
 layer.ZIndex=z or 32;layer.ClipsDescendants=true;layer.Visible=false;layer.Active=true
 Art.plateSurface(layer)
 local tint=Kit.frame(layer,"Gradient",nil,UDim2.new(),UDim2.fromScale(1,1));tint.BackgroundTransparency=0;tint.BackgroundColor3=Color3.new(1,1,1)
 Kit.node("UIGradient",tint,{Rotation=90,Color=ColorSequence.new(Color3.new(1,1,1),Color3.new(0,0,0)),Transparency=NumberSequence.new(.97,.88)})
 local content=Kit.frame(layer,"Content",nil,UDim2.new(),UDim2.fromOffset(848,608));content.ZIndex=layer.ZIndex+2
 local scale=Kit.node("UIScale",content,{Scale=1})
 local overlay={layer=layer,content=content,scale=scale,tint=tint,lcd=options and options.lcd==true,rim=self:rim(layer)}
 table.insert(self.overlays,overlay)
 layer:GetPropertyChangedSignal("Visible"):Connect(function()self:applyTransparency()end)
 if self.geometry then self:placeOverlay(overlay)end
 return overlay
end
-- Plate grips: a sheet's content is padded in by `off` px left and right, so the
-- screens' v1 edge rules (20, W - 20) land at mg + 14. Padding, not Position:
-- the screens animate their content's Position when they open.
local function inset(content,off,top)
 local pad=content:FindFirstChild("GripInset")or Kit.node("UIPadding",content,{Name="GripInset"})
 pad.PaddingLeft=UDim.new(0,off);pad.PaddingRight=UDim.new(0,off);pad.PaddingTop=UDim.new(0,top or 0)
end
Screen.inset=inset
function Screen:placeOverlay(overlay)
 local g=self.geometry;if not g then return end
 if g.phone and overlay.lcd then
  -- In the lit screen: opaque panel, clipped, scale 1 in screen px.
  local r=g.screen
  overlay.layer.Position=UDim2.fromOffset(r.x,r.y);overlay.layer.Size=UDim2.fromOffset(r.w,r.h);Kit.corner(overlay.layer,11)
  overlay.content.Size=UDim2.fromOffset(r.w,r.h);overlay.scale.Scale=1;inset(overlay.content,0)
  self:dress(overlay,false)
 elseif g.phone then
  -- Compact: the layer covers the whole root at scale 1; the screen draws its own sheet,
  -- moved in by the plate grips (content offset mg - 6, so v1's edge rules hold).
  overlay.layer.Position=UDim2.new();overlay.layer.Size=UDim2.fromOffset(g.W,g.H);Kit.corner(overlay.layer,0)
  overlay.content.Size=UDim2.fromOffset(g.W,g.H);overlay.scale.Scale=1;inset(overlay.content,g.off,g.top)
  self:dress(overlay,true)
 else
  overlay.layer.Position=UDim2.fromOffset(g.lcd.x,g.lcd.y);overlay.layer.Size=UDim2.fromOffset(g.lcd.w,g.lcd.h)
  Kit.corner(overlay.layer,math.floor(L.lcdRadius*g.s))
  overlay.content.Size=UDim2.fromOffset(848,608);overlay.scale.Scale=g.lcd.w/848;inset(overlay.content,0)
  self:dress(overlay,false)
 end
 if overlay.onLayout then overlay.onLayout(self:view(overlay))end
end
-- A phone layer is transparent with the plate as its rim; regular layers are LCD glass.
function Screen:dress(layer,phone)
 layer.layer.BackgroundTransparency=if phone then 1 else 0
 layer.layer.ClipsDescendants=not phone
 layer.tint.Visible=not phone;layer.rim.Visible=phone==true
 if phone then self:placeGrips(layer.rim)end
end
-- The plate texture cropped to its middle 80% x 76% (UI-SPEC-COMPACT 3), with
-- the plate lip and shade and, on grips 24 px or wider, five thumb ridges a side.
local PlateCrop={offset=Vector2.new(102,60),size=Vector2.new(819,379)}
function Screen:rim(parent)
 local i=image(parent,"Rim",Assets.Faceplate.sherbet,parent.ZIndex+1,{Size=UDim2.fromScale(1,1),Visible=false,
  ImageRectOffset=PlateCrop.offset,ImageRectSize=PlateCrop.size})
 local lip=Kit.frame(i,"PlateLip",nil,UDim2.new(),UDim2.new(1,0,.3,0));lip.BackgroundTransparency=0;lip.BackgroundColor3=Color3.new(1,1,1)
 Kit.node("UIGradient",lip,{Rotation=90,Transparency=NumberSequence.new(.75,1)})
 local shade=Kit.frame(i,"PlateShade",nil,UDim2.fromScale(0,.62),UDim2.fromScale(1,.38));shade.BackgroundTransparency=0;shade.BackgroundColor3=Color3.new(0,0,0)
 Kit.node("UIGradient",shade,{Rotation=90,Transparency=NumberSequence.new(1,.71)})
 local grips=Kit.frame(i,"Grips",nil,UDim2.new(),UDim2.fromScale(1,1))
 for side=1,2 do for k=1,5 do
  local ridge=Kit.frame(grips,"Ridge",nil,UDim2.new(),UDim2.new(),2);ridge.BackgroundTransparency=.7;ridge.BackgroundColor3=Color3.new(0,0,0)
  ridge:SetAttribute("Side",side);ridge:SetAttribute("Index",k)
  local edge=Kit.frame(ridge,"Edge",nil,UDim2.new(0,1,1,0),UDim2.new(1,-2,0,1));edge.BackgroundTransparency=.76;edge.BackgroundColor3=Color3.new(1,1,1)
 end end
 table.insert(self.rims,i);return i
end
function Screen:placeGrips(rim)
 local g=self.geometry;local grips=rim:FindFirstChild("Grips")
 if not(g and g.phone and grips)then return end
 grips.Visible=g.mg>=24
 for _,ridge in ipairs(grips:GetChildren())do
  local cx=if ridge:GetAttribute("Side")==1 then g.mg/2 else g.W-g.mg/2
  local w=math.floor(g.mg*.52)
  ridge.Position=UDim2.fromOffset(math.floor(cx-w/2),math.floor(g.H/2+(ridge:GetAttribute("Index")-3)*11-2));ridge.Size=UDim2.fromOffset(w,4)
 end
end
-- What a screen needs to lay itself out: nil (regular / small LCD) or the compact
-- root. Sheet coordinates start `off` px in (the plate grips), so W, kx and hx are
-- given in the sheet's own coordinates. An lcd overlay gets the screen rect instead.
function Screen:view(overlay)
 local g=self.geometry
 if not(g and g.phone)then return nil end
 if overlay and overlay.lcd then
  local r=g.screen;local pg=g.pocket
  local items={}
  for i,it in ipairs(pg.items)do items[i]=rect(it.x-r.x,it.y-r.y,it.w,it.h)end
  return{phone=true,lcd=true,W=r.w,H=r.h,kx=g.kx-r.x,kh=g.kh-r.y,
   pocket={cols=pg.cols,items=items,title=rect(pg.title.x-r.x,pg.title.y-r.y,pg.title.w,pg.title.h)}}
 end
 local off=g.off
 -- The sheet starts below the Roblox controls (content padded by g.top): no keep-out inside it.
 return{phone=true,W=g.W-2*off,H=g.H-g.top,kx=0,kh=0,hx=g.hx-off,cw=g.cw,ch=g.ch,actionY=g.actionY,off=off,mg=g.mg,top=g.top}
end

function Screen:pressDpad(dir,down)
 self.dpadPress.Visible=down
 self.dpadPress.Rotation=({Up=0,Right=90,Down=180,Left=270})[dir]or 0
end
function Screen:pressButton(id,down)
 local b=self.buttons[id];if not b then return end
 b.base.Image=if down then Assets.Image.buttonBasePressed else Assets.Image.buttonBase
 b.gloss.Image=if down then Assets.Image.buttonGlossPressed else Assets.Image.buttonGloss
 local drop=if down then b.diameter*.07 else 0
 b.letter.Position=UDim2.new(.5,0,0,b.diameter/2+drop)
end
-- Keyboard or gamepad presses show on the hardware too. DECK-FEEL-BRIEF 2 (Alive deckfeel): flash is a hold and a
-- release after .10 (90 ms at least on screen), with the press scale, spring and body lean.
function Screen:flash(id)
 if self.feel and self.feel:on()then self.feel:flash(id);return end
 if id=="A"or id=="B"then self:pressButton(id,true);task.delay(.1,function()self:pressButton(id,false)end)
 else self:pressDpad(id,true);task.delay(.1,function()self:pressDpad(id,false)end)end
end
-- Every input mirrors on the hardware for as long as it is held (deckfeel); off: a key down flashes as before.
function Screen:hold(id,down)
 if self.feel and self.feel:on()then self.feel:hold(id,down)elseif down then self:flash(id)end
end
-- A press that has already ended (a touch release that dropped): shown for the 90 ms minimum (deckfeel only).
function Screen:tap(id)
 if self.feel and self.feel:on()then self.feel:tap(id)end
end
-- A drawn key's input began or ended on it: a touch is remembered until it ends anywhere (Screen.new's InputEnded).
function Screen:keyInput(id,down,input)
 local touch=self.touchHolds~=nil and input~=nil and input.UserInputType==Enum.UserInputType.Touch
 if down then
  if touch then self.touchHolds:down(input,id)end
  self:press(id,true)
 else
  if touch then self.touchHolds:up(input)end
  self:press(id,false)
 end
end
-- Beta 41 review: the deck closing (its Sink, Mode back to Room) lets every held key go: A never stays down with its
-- lean. Off (no deckfeel), the drawn keys go back to rest.
function Screen:releaseHolds()
 local touched=if self.touchHolds then self.touchHolds:clear()else {}
 if self.feel and self.feel:on()then self.feel:releaseAll();return end
 for _,id in ipairs(touched)do self:press(id,false)end
end
-- The drawn keys' own touch and mouse presses.
function Screen:press(id,down)
 if self.feel and self.feel:on()then self.feel:hold(id,down)
 elseif id=="A"or id=="B"then self:pressButton(id,down)
 else self:pressDpad(id,down)end
end

-- Merge shake (QA 2026-11-13 Q1 item 8): the whole Pocket Deck (shell, LCD and
-- HUD) follows the board's merge jolt (DeckMergeJolt offset, already scaled by the
-- merge size and short), so the device and its screen move together. Visual only:
-- every hardware hit rect is moved back by the same amount, so its absolute rect
-- never changes. Reduced Motion: no shake.
function Screen.shakeOffset(offset,reduced)
 if reduced or typeof(offset)~="Vector2"then return Vector2.zero end
 return Vector2.new(math.round(offset.X),math.round(offset.Y))
end
function Screen:shakeHits()
 local list={self.menuHit,self.buttons.A.hit,self.buttons.B.hit}
 for _,q in pairs(self.quadrants)do table.insert(list,q)end
 if self.itemButton then table.insert(list,self.itemButton.hit)end
 return list
end
function Screen:setShake(offset,reduced,parallax)
 local still=reduced==true or Kit.reduced()
 local want=Screen.shakeOffset(offset,still)
 self.shakeWant=want
 -- DECK-FEEL-BRIEF 3: the LCD counter-moves (the screen sits deeper than the keys). Taken off with the shake.
 local p=if typeof(parallax)=="Vector2"and not still then parallax else Vector2.zero
 local hadP=self.parallaxApplied or Vector2.zero
 if p~=hadP and self.lcd then self.lcd.Position+=UDim2.fromOffset(p.X-hadP.X,p.Y-hadP.Y);self.parallaxApplied=p end
 local have=self.shakeApplied or Vector2.zero
 if want==have then return false end
 local d=UDim2.fromOffset(want.X-have.X,want.Y-have.Y)
 self.root.Position+=d
 for _,hit in ipairs(self:shakeHits())do hit.Position-=d end
 self.shakeApplied=want
 return true
end

-- Round items: the phone button shows the front item's glyph and the belt count
-- (an empty belt shows a plain "B" and no badge). `glyph`/`color` come from RoundItems;
-- `id` (QA 2026-11-13) draws the item's icon over the glyph.
function Screen:setItems(count,glyph,color,id)
 local ib=self.itemButton;if not ib then return end
 self.itemState={count=count,glyph=glyph,color=color,id=id}
 -- QA v2 R2.4: in a menu the phone B is Back (plain "B", no badge); Screen:syncControls
 -- puts the belt back when the menu closes.
 if self.controlMode=="menu"then count=0 end
 count=count or 0
 -- v859 (Spencer): B keeps the desktop B face (the sprite's letter); the belt shows only as
 -- the count badge. The glyph text still names the front item for callers and specs.
 ItemIcons.set(ib.icon,nil)
 ib.glyph.Visible=false
 ib.glyph.Text=if count>0 and glyph then glyph else "B"
 ib.glyph.TextColor3=if count>0 and color then color else Kit.Color.soft
 ib.ring.Transparency=1
 ib.badge.Visible=count>0;ib.count.Text=tostring(count)
 ib.hit:SetAttribute("AccessibleLabel",if self.controlMode=="menu"then "B: "..UICopy.get("phoneDeck.b.back")elseif count>0 then "Items: "..count else "Items: none")
end

-- QA v2 R2.4: a deck menu is up when the results or any deck overlay (Pocket Menu,
-- difficulty picker, quest log) shows. The caller routes the phone B with it.
function Screen:menuActive()
 if self.results.Visible then return true end
 for _,o in ipairs(self.overlays or {})do if o.layer.Visible then return true end end
 return false
end
-- Phone hit areas from resolveCompact (the source of truth): rounds use the two tall
-- Left / Right halves of the d-pad box with Up / Down off; menus use the Up, Left +
-- Right and Down rows. The B caption reads Items in rounds and Back in menus. A merge
-- shake in progress stays applied to the moved hit areas.
function Screen:syncControls()
 local g=self.geometry
 if not(g and g.phone)then self.controlMode=nil;return end
 local menu=self:menuActive()
 local mode=if menu then "menu"else "round"
 local shake=self.shakeApplied or Vector2.zero
 local function put(node,r)node.Position=UDim2.fromOffset(r.x-shake.X,r.y-shake.Y);node.Size=UDim2.fromOffset(r.w,r.h)end
 local q=self.quadrants
 local rows=menu and g.dpadUp~=nil
 put(q.Left,if rows then g.dpadMenuLeft else g.dpadLeft);put(q.Right,if rows then g.dpadMenuRight else g.dpadRight)
 if rows then put(q.Up,g.dpadUp);put(q.Down,g.dpadDown)end
 q.Up.Visible=rows;q.Down.Visible=rows
 if self.controlMode==mode then return end
 self.controlMode=mode
 local ib=self.itemButton
 ib.caption.Text=UICopy.get(if menu then "phoneDeck.b.back"else "phoneDeck.b.items")
 local st=self.itemState or {count=0}
 self:setItems(st.count,st.glyph,st.color,st.id)
end

function Screen:applyTransparency()
 -- Reduce transparency: the glare could cost contrast, so it goes.
 -- Phone: the glare sits on the board only and never over text, so any sheet or
 -- the Pocket Menu hides it (desktop keeps it over every LCD layer).
 local covered=false
 if self.geometry and self.geometry.phone then
  covered=self.results.Visible
  for _,o in ipairs(self.overlays or {})do if o.layer.Visible then covered=true end end
 end
 self.glare.Visible=self.visible==true and GuiService.PreferredTransparency>.5 and not covered
 -- Every results / overlay visibility edge lands here, so the phone controls follow it.
 self:syncControls()
end

function Screen:setTheme(id,theme)
 self.plate.Image=Assets.Faceplate[id]or Assets.Faceplate.sherbet
 Assets.plateBase(self.plate,theme)
 for _,r in ipairs(self.rims)do r.Image=self.plate.Image;Assets.plateBase(r,theme,true)end
 local band=theme.bandTint or Color3.new(1,1,1)
 self.band.ImageColor3=band;for _,s in ipairs(self.shoulders)do s.ImageColor3=band end
 self.wordmark.ImageColor3=theme.engrave or Kit.Color.ink;self.wordmark.ImageTransparency=1-(theme.engraveOpacity or .42)
 local accent=theme.ui and theme.ui.accent or theme.buttons
 if self.ledTween then self.ledTween:Cancel();self.ledTween=nil end -- deck feel 2: an LED flash never ends on an old plate
 self.buttons.A.base.ImageColor3=accent;self.dpadArrows.ImageColor3=accent;self.led.ImageColor3=accent
 self.buttons.A.letter.TextColor3=theme.ui and theme.ui.ink or Kit.Color.ink
 self.accent=accent;self.boot:setAccent(accent)
 self:setFinish(theme.overlay)
end

-- Section 8: animate ImageTransparency only, ping-pong between 1 - max and
-- 1 - min over the period; Reduced Motion holds the low opacity.
function Screen:setFinish(overlay)
 self.finishToken=(self.finishToken or 0)+1;local token=self.finishToken
 if self.finishTween then self.finishTween:Cancel();self.finishTween=nil end
 self.finish.Visible=overlay~=nil
 self.finishOverlay=overlay
 if not overlay then return end
 self.finish.Image=overlay.image
 local low,high=1-overlay.min,1-overlay.max
 self.finish.ImageTransparency=low
 if Kit.reduced()then return end
 local tween=game:GetService("TweenService"):Create(self.finish,TweenInfo.new(overlay.period/2,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{ImageTransparency=high})
 self.finishTween=tween
 task.defer(function()if self.finishToken==token then tween:Play()end end)
end
-- Deck juice P2 (AeroJuice, chain 7 and up): one white light sweep across the faceplate: the plate's own gloss overlay
-- up to its max for `seconds`, then its ping-pong again. Nothing on a plate without one or under Reduced Motion.
function Screen:sweepFinish(seconds)
 local overlay=self.finishOverlay
 if not overlay or not self.finish.Visible or Kit.reduced()then return false end
 self.finishToken=(self.finishToken or 0)+1;local token=self.finishToken
 if self.finishTween then self.finishTween:Cancel();self.finishTween=nil end
 local TweenService=game:GetService("TweenService")
 self.finish.ImageTransparency=1-overlay.max
 local back=TweenService:Create(self.finish,TweenInfo.new(seconds or .4,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{ImageTransparency=1-overlay.min})
 back.Completed:Once(function()if self.finishToken==token then self:setFinish(overlay)end end)
 self.finishTween=back;back:Play()
 return true
end

function Screen:setVisible(visible)
 if not visible then self:flushBank()end -- deck feel 2 (code review 3): a hidden deck never ticks its bank
 self.visible=visible
 -- batch 2 (lane B review 4): the peeker's host only while the deck shows; a closed deck hosts nothing
 if visible then Screen.current=self elseif Screen.current==self then Screen.current=nil end
 self.root.Visible=visible;self.back.root.Visible=visible and self.backVisible~=false
 self:applyTransparency()
end

-- Places every sprite and returns the resolved geometry (view px). A merge shake in
-- progress is taken off first and put back after, so layout always works from rest.
function Screen:layout(rootSize,aspect,keep)
 local want=self.shakeWant
 self:setShake(nil,true)
 local g=self:placeAll(rootSize,aspect,keep)
 if want then self:setShake(want,false)end
 return g
end
function Screen:placeAll(rootSize,aspect,keep)
 local g=Screen.resolve(rootSize,aspect,keep);self.geometry=g
 -- QA v685 D2: what this layout was resolved from, readable on the instance (a capture or
 -- a spec can tell two layouts apart; one input always gives one layout).
 self.root:SetAttribute("LayoutKey",string.format("%s:%dx%d:%d:%d",g.mode,math.floor(rootSize.X),math.floor(rootSize.Y),g.kx or 0,g.kh or 0))
 Kit.touchHidesFocus=g.phone==true
 self:showShell(true,g.phone==true)
 self:applyTransparency()
 if g.phone then return self:layoutCompact(g)end
 local s=g.s
 self.root.Position=UDim2.fromOffset(g.deck.x,g.deck.y);self.root.Size=UDim2.fromOffset(g.deck.w,g.deck.h)
 placeU(self.shadow,L.shadow,s);self.shadow.SliceScale=s
 placeU(self.shoulders[1],L.shoulderL,s);placeU(self.shoulders[2],L.shoulderR,s)
 placeU(self.band,L.band,s);placeU(self.plate,L.plate,s);placeU(self.plateOverlay,L.plate,s);placeU(self.finish,L.plate,s)
 placeU(self.wordmark,L.wordmark,s)
 self.wordmarkShadow.Position=UDim2.fromOffset((L.wordmark[1]+1.6)*s,(L.wordmark[2]+2)*s);self.wordmarkShadow.Size=self.wordmark.Size
 placeU(self.glass,L.glass,s);placeU(self.led,L.led,s)
 placeU(self.lcd,L.lcd,s);Kit.corner(self.lcd,math.floor(L.lcdRadius*s))
 self.content.Size=UDim2.fromOffset(g.authored.X,g.authored.Y);self.contentScale.Scale=g.contentScale
 local d=L.dpad.diameter*s;local c=L.dpad.center*s
 self.dpad.Position=UDim2.fromOffset(c.X-d/2,c.Y-d/2);self.dpad.Size=UDim2.fromOffset(d,d)
 local q=math.max(44,96*s)
 local quads={Left=Vector2.new(c.X-d/2,c.Y-q/2),Right=Vector2.new(c.X+d/2-q,c.Y-q/2),Up=Vector2.new(c.X-q/2,c.Y-d/2),Down=Vector2.new(c.X-q/2,c.Y+d/2-q)}
 for dir,p in pairs(quads)do self.quadrants[dir].Position=UDim2.fromOffset(p.X,p.Y);self.quadrants[dir].Size=UDim2.fromOffset(q,q)end
 placeU(self.menu,L.menu,s);self.menu.SliceScale=s;self.menu.Active=true
 self.menuLabel.TextSize=math.max(11,math.floor(19*s))
 self.menuHit.Size=UDim2.new(1,0,0,math.max(44,L.menu[4]*s));self.menuHit.Position=UDim2.fromScale(.5,.5)
 for id,b in pairs(self.buttons)do
  local spec=if id=="A"then L.a else L.b
  local dia=spec.diameter*s;b.diameter=dia
  b.holder.Position=UDim2.fromOffset(spec.center.X*s-dia/2,spec.center.Y*s-dia/2);b.holder.Size=UDim2.fromOffset(dia,dia*1.07)
  b.letter.TextSize=math.floor(.46*dia);b.letter.Size=UDim2.fromOffset(dia,dia)
  b.letter.Position=UDim2.new(.5,0,0,dia/2)
  local hit=math.max(44,dia+16*s)
  b.hit.Size=UDim2.fromOffset(hit,hit);b.hit.Position=UDim2.new(.5,0,0,dia/2)
 end
 -- Overlay layers live in the parent's coordinates.
 local lcdR=g.lcd
 self.glare.Position=UDim2.fromOffset(lcdR.x,lcdR.y);self.glare.Size=UDim2.fromOffset(lcdR.w,lcdR.h)
 self.results.Position=self.glare.Position;self.results.Size=self.glare.Size;Kit.corner(self.results,math.floor(L.lcdRadius*s))
 self.bootHost.Position=self.glare.Position;self.bootHost.Size=self.glare.Size;Kit.corner(self.bootHost,math.floor(L.lcdRadius*s))
 self.resultsContent.Size=UDim2.fromOffset(g.lcd.w,g.lcd.h);self.resultsScale.Scale=1;inset(self.resultsContent,0)
 for _,overlay in ipairs(self.overlays)do self:placeOverlay(overlay)end
 local inset=if g.compact then 12 else 24
 self.back.setCompact(g.compact);self.back.root.Position=UDim2.new(1,-inset,0,inset)
 local b=g.boardLocal
 self.well.Position=UDim2.fromOffset(b.x,b.y);self.well.Size=UDim2.fromOffset(b.w,b.h)
 self.results.BackgroundTransparency=1;self.resultsLayer.tint.Visible=false;self.resultsLayer.rim.Visible=false
 if self.builtMode~=g.mode then self:buildHud(g)end
 return g
end

-- Batch 2, the deck peeker's host slot (PetPeek; FABLE-BRIEFS-2 2.1 #7): above the handheld's top edge, over its right
-- shoulder, in the parent's offset units: the slot's bottom is the deck's top, so the pet's paws rest on the edge and it is
-- never in front of the screen, the score or a button. Returns host, rect, compact (the phone: no peek; PetPeek hides
-- it when the room above is under 64 px), or nil before a layout.
Screen.PeekWidth,Screen.PeekHeight=150,128
function Screen.peekRect(deck)
 if type(deck)~="table"or type(deck.x)~="number"or type(deck.y)~="number"then return nil end
 local h=math.min(Screen.PeekHeight,math.max(0,deck.y))
 return {x=math.floor(deck.x+deck.w*.74-Screen.PeekWidth/2),y=math.floor(deck.y-h),w=Screen.PeekWidth,h=math.floor(h)}
end
function Screen:peekSlot()
 local g=self.geometry
 if self.destroyed or self.visible==false or Screen.current~=self or not g or not self.root or not self.root.Parent then return nil end
 if g.phone then return self.root.Parent,nil,true end
 return self.root.Parent,Screen.peekRect(g.deck),false
end
-- Shell sprites the compact phone does not draw (UI-SPEC-COMPACT 3), and the
-- Compact v2 frame pieces only the phone draws.
-- QA v2 R6.1: the phone (`phone` true) draws the desktop shell too (shadow, shoulders,
-- band, plate overlay, wordmark shadow, LED) around its own glass, wells and item
-- button; only the desktop glass sprite stays desktop-only (the phone bezel is the
-- glass there). `on` false is the old flat phone frame (no caller uses it now).
function Screen:showShell(on,phone)
 for _,node in ipairs({self.shadow,self.shoulders[1],self.shoulders[2],self.band,self.plateOverlay,self.wordmarkShadow,self.led})do node.Visible=on end
 self.plateOverlay.Visible=on and not phone -- authored desktop wells are not the phone control seats
 self.glass.Visible=on and not phone
 for _,node in ipairs(self.phoneNodes)do node.Visible=phone==true end
 self.menu.Visible=true
 -- Phone: Up / Down follow the menu state (Screen:syncControls); desktop: always on.
 self.quadrants.Up.Visible=on and not phone;self.quadrants.Down.Visible=on and not phone
 -- Phone B: the B sprite under the item button, whose hit area is the target.
 local B=self.buttons.B
 -- v859 (Spencer): the phone B is the desktop B (dark glossy sprite and its letter); the
 -- item count is a small badge on it, never a replacement face.
 B.holder.Visible=on;B.letter.Visible=on;B.hit.Visible=not phone
 if on then self.wordmark.Visible=true;Kit.corner(self.well,14)end
 self.plate.ImageRectOffset=if on then Vector2.zero else PlateCrop.offset
 self.plate.ImageRectSize=if on then Vector2.zero else PlateCrop.size
 self.plate.ScaleType=Enum.ScaleType.Stretch
end

-- Compact v2: plate fills the root, one glass LCD between two shoulders, the HUD
-- cards inside the lit screen (UI-SPEC-COMPACT-FRAME section 9).
local function place(node,r)node.Position=UDim2.fromOffset(r.x,r.y);node.Size=UDim2.fromOffset(r.w,r.h)end
function Screen:layoutCompact(g)
 local W,H=g.W,g.H
 self.root.Position=UDim2.new();self.root.Size=UDim2.fromOffset(W,H)
 -- QA v2 R6.1: the handheld shell (resolveCompact's g.shell) around the glass.
 local sh=g.shell
 place(self.shadow,sh.shadow);self.shadow.SliceScale=g.shellScale
 place(self.shoulders[1],sh.shoulderL);place(self.shoulders[2],sh.shoulderR)
 place(self.band,sh.band)
 for _,node in ipairs({self.plate,self.plateOverlay,self.finish})do place(node,sh.plate)end
 if g.led then place(self.led,g.led)end
 self.led.Visible=g.led~=nil
 local gl=g.glass
 place(self.boardBezel,gl);place(self.glassLip,rect(gl.x-2,gl.y-2,gl.w+4,gl.h+4))
 place(self.screenPanel,g.screen)
 local b=g.board
 place(self.lcd,b);Kit.corner(self.lcd,8)
 self.content.Size=UDim2.fromOffset(b.w,b.h);self.contentScale.Scale=1
 self.well.Position=UDim2.new();self.well.Size=UDim2.fromOffset(b.w,b.h);Kit.corner(self.well,8)
 -- Left shoulder: d-pad (hit areas per Screen:syncControls), MENU, wordmark.
 local d=g.dpad
 place(self.dpad,d);place(self.wells.DPad,rect(d.x-5,d.y-5,d.w+10,d.h+10))
 place(self.menu,g.menu);self.menu.SliceScale=.32
 -- The drawn pill is 28 high; its 44 px Hit child is the target.
 self.menu.Active=false
 self.menuLabel.TextSize=12
 self.menuHit.Size=UDim2.fromOffset(g.menuHit.w,g.menuHit.h)
 self.menuHit.Position=UDim2.new(.5,0,0,g.menuHit.y+g.menuHit.h/2-g.menu.y)
 if g.wordmark then
  place(self.wordmark,g.wordmark)
  self.wordmarkShadow.Position=UDim2.fromOffset(g.wordmark.x+1,g.wordmark.y+1);self.wordmarkShadow.Size=self.wordmark.Size
 end
 self.wordmark.Visible=g.wordmark~=nil;self.wordmarkShadow.Visible=g.wordmark~=nil
 -- Right shoulder: A at mid height; B (the item button over the B sprite) under it.
 local A=self.buttons.A;local dia=g.A;A.diameter=dia
 A.holder.Position=UDim2.fromOffset(g.a.X-dia/2,g.a.Y-dia/2);A.holder.Size=UDim2.fromOffset(dia,dia*1.07)
 A.letter.TextSize=math.floor(.46*dia);A.letter.Size=UDim2.fromOffset(dia,dia);A.letter.Position=UDim2.new(.5,0,0,dia/2)
 -- v816: the hit rects are cut where A and B overlap, so they are placed by their own centre.
 local ax0,ay0=g.a.X-dia/2,g.a.Y-dia/2
 A.hit.Size=UDim2.fromOffset(g.aHit.w,g.aHit.h);A.hit.Position=UDim2.fromOffset(g.aHit.x+g.aHit.w/2-ax0,g.aHit.y+g.aHit.h/2-ay0)
 place(self.wells.A,rect(g.a.X-dia/2-5,g.a.Y-dia/2-3,dia+10,dia+10))
 -- B (the item button, round items): the same size as A, its hit 8 px wider, cut at the midpoint.
 local ib=self.itemButton
 place(ib.holder,g.item);ib.hit.Size=UDim2.fromOffset(g.itemHit.w,g.itemHit.h)
 ib.hit.Position=UDim2.fromOffset(g.itemHit.x+g.itemHit.w/2-g.item.x,g.itemHit.y+g.itemHit.h/2-g.item.y)
 place(self.wells.B,rect(g.item.x-5,g.item.y-3,g.item.w+10,g.item.w+10))
 -- "Items" 4 px under B, never wider than the wing beside the screen.
 local screenEdge=g.glass.x+g.glass.w;local itemCx=g.item.x+g.item.w/2
 local capW=math.min(g.item.w+24,math.floor(2*(itemCx-screenEdge))-2)
 ib.caption.Size=UDim2.fromOffset(math.max(1,capW),17)
 -- Spec rows 13-14: the caption is a quiet label (12 pt at 60%; the spec's 11 at the small
 -- tier would break the 12 px text floor CompactPhone audits); the count badge is 0.40 of
 -- B, centred on B's rim at 135 degrees (upper-left).
 ib.caption.TextSize=12;ib.caption.TextTransparency=.4
 local badgeD=math.floor(.40*g.item.w+.5);local rimAt=math.floor(g.item.w/2*(1-math.cos(math.rad(45)))+.5)
 ib.badge.Size=UDim2.fromOffset(badgeD,badgeD);ib.badge.Position=UDim2.fromOffset(rimAt,rimAt)
 ib.count.TextSize=math.max(10,math.floor(badgeD*.6))
 ib.glyph.TextSize=math.floor(g.item.w*.46);ib.caption.Visible=g.item.y+g.item.h+21<=g.body.y+g.body.h-2
 -- QA v2 R6.1: the desktop B sprite under it (the disc keeps only its ring, glyph,
 -- icon and badge); the sprite's own letter and hit stay off (showShell).
 local B=self.buttons.B;local bd=g.item.w;B.diameter=bd
 B.holder.Position=UDim2.fromOffset(g.item.x,g.item.y);B.holder.Size=UDim2.fromOffset(bd,math.floor(bd*1.07+.5))
 B.letter.TextSize=math.floor(.46*bd);B.letter.Size=UDim2.fromOffset(bd,bd);B.letter.Position=UDim2.new(.5,0,0,math.floor(bd/2))
 ib.disc.BackgroundTransparency=1
 -- v859: the speaker under A where it fits (resolveCompact's g.speaker).
 if g.speaker then place(self.speaker.holder,g.speaker)end
 self.speaker.holes.Visible=g.speaker~=nil
 -- Glare on the board only; results and sheets cover the root; the boot plays in the screen.
 place(self.glare,b)
 place(self.results,g.screen);Kit.corner(self.results,11)
 self.resultsContent.Size=UDim2.fromOffset(g.screen.w,g.screen.h);self.resultsScale.Scale=1;inset(self.resultsContent,0)
 self.results.BackgroundTransparency=1;self.resultsLayer.tint.Visible=false;self.resultsLayer.rim.Visible=false
 place(self.bootHost,g.screen);Kit.corner(self.bootHost,11)
 for _,overlay in ipairs(self.overlays)do self:placeOverlay(overlay)end
 self.back.setCompact(true);self.back.root.Position=UDim2.new(1,-12,0,8)
 local key=string.format("Compact2:%dx%d:%d:%d",W,H,g.kx,g.kh)
 if self.builtMode~=key then self:buildHud(g);self.builtMode=key end
 self.controlMode=nil;self:syncControls()
 -- Toasts: over the Controls card (wide) or the Win pays row on the HUD, at the top of a sheet otherwise.
 self.toaster.placement=function()
  local gg=self.geometry
  if not(gg and gg.phone)then return nil,30,false end
  local sheet,lcd=self.results.Visible,false
  for _,o in ipairs(self.overlays)do if o.layer.Visible then if o.lcd then lcd=true else sheet=true end end end
  -- Sheets start at gg.top (under the Roblox controls): below their header row.
  if sheet then return gg.W/2,gg.top+66,true end
  -- The Pocket Menu lives in the screen: toast at its foot, clear of the title row.
  if lcd then return gg.W/2,gg.screen.y+gg.screen.h-36,true end
  return gg.toast.X,gg.toast.Y,true
 end
 return g
end

-- Portrait keeps the stacked case; results then use the compact screen fitted
-- over the case rect.
function Screen.resultsRegions(g)
 local lcd=if g.phone then g.screen else g.lcd
 local b=g.board
 local center=rect(b.x-lcd.x,b.y-lcd.y,b.w,b.h)
 local left=rect(8,8,math.max(48,center.x-16),lcd.h-16)
 local rx=center.x+center.w+8
 local right=rect(rx,8,math.max(48,lcd.w-rx-8),lcd.h-16)
 if g.phone and g.columns==1 then
  left.h=math.floor((lcd.h-24)*.42)
  right=rect(left.x,left.y+left.h+8,left.w,lcd.h-left.h-24)
 end
 return {inPlace=true,phone=g.phone==true,W=lcd.w,H=lcd.h,left=left,center=center,right=right,
  lcd=rect(lcd.x,lcd.y,lcd.w,lcd.h),case=g.body or g.deck}
end
function Screen:resultsView()
 return self.geometry and Screen.resultsRegions(self.geometry)or nil
end
function Screen:caseBounds()
 local g=self.geometry
 return g and(g.body or g.deck)or nil
end
function Screen:placeResults(r)
 local scale=math.min(r.w/Screen.Compact.X,r.h/Screen.Compact.Y)
 local w,h=Screen.Compact.X*scale,Screen.Compact.Y*scale
 self.results.Position=UDim2.fromOffset(r.x+(r.w-w)/2,r.y+(r.h-h)/2);self.results.Size=UDim2.fromOffset(w,h)
 self.resultsContent.Size=UDim2.fromOffset(Screen.Compact.X,Screen.Compact.Y);self.resultsScale.Scale=scale;inset(self.resultsContent,0)
 Kit.corner(self.results,14)
 self.back.setCompact(true);self.back.root.Position=UDim2.new(1,-12,0,12)
 return scale
end

-- ── Round HUD (5.1 regular, 7 compact) ──────────────────────────────────────
-- House personality (QA 2026-11-13 Q1 item 3, UI-PERSONALITY T1/T2/T5/T6/T8): every
-- side panel is an information pane, so it carries the stitched seam (Kit hides it
-- under 150 px); Goals and Daily quests share the quests tint (dot + eyebrow); the
-- difficulty multiplier is the card's one sticker; the difficulty name is in the
-- display face; the Controls card uses the deck's own hint caps. No rect, size, hit
-- area or focus order changes.
Screen.HudTint="quests"
Screen.ChipKind="sticker"
local function card(parent,name,r,label,pad,tint)
 local c,eyebrow=Kit.card(parent,name,label,{pad=pad,labelY=pad==14 and 12 or 6,seam=true})
 c.Position,c.Size=UDim2.fromOffset(r[1],r[2]),UDim2.fromOffset(r[3],r[4])
 if tint and eyebrow then Kit.tintEyebrow(eyebrow,tint)end
 return c,eyebrow
end
-- Goal text: the rich colour circles never grow past the line's own text size, so a
-- circle cannot push its line taller and the text stays centred on its row.
function Screen.capCircles(text,size)
 if type(text)~="string"then return text end
 size=math.floor(size or 16)
 return(string.gsub(text,'size="(%d+)"',function(n)return 'size="'..math.min(tonumber(n)or size,size)..'"' end))
end
-- v834 phone notes: rich text sits every glyph on one baseline, so circles of stepped sizes
-- in one line could not all be centred on their row (the small ones sat low). On the deck's
-- Goals and Quests rows every ball circle is the label's own size; the colour names the ball.
function Screen.evenCircles(text,size)
 if type(text)~="string"then return text end
 size=math.floor(size or 16)
 return(string.gsub(text,'size="(%d+)"','size="'..size..'"'))
end
-- Goal rows on the regular Goals card (244 high, rows from y 40 to 230): each row is
-- its text block (one or two 20 px lines, centred), a 6 px bar 6 px under it and the
-- count beside the bar; the check is centred on the text block. Rows are spaced
-- evenly (gap 14..26) whatever mix of one- and two-line goals the round has.
-- Beta 34 QA (DeckText): `line` is the text's own line height (ceil(TextSize x 1.25), 20 at 16 px), and three
-- two-line goals at the bigger computer size close the gap (down to 2) rather than run past the card.
Screen.GoalRows={top=40,bottom=230,line=20,gapMin=14,gapMax=26,check=22,bar=6}
function Screen.goalRows(lines,line)
 local G=Screen.GoalRows
 line=line or G.line
 local rows,sum={},0
 for index,n in ipairs(lines)do
  local textH=math.clamp(n,1,2)*line
  rows[index]={textH=textH,h=textH+6+G.bar,checkY=math.floor((textH-G.check)/2+.5),barY=textH+6}
  sum+=rows[index].h
 end
 local n=#rows
 local gap=if n>0 then math.clamp(math.floor((G.bottom-G.top-sum)/n),G.gapMin,G.gapMax)else 0
 if n>1 and G.top+sum+(n-1)*gap>G.bottom then gap=math.max(2,math.floor((G.bottom-G.top-sum)/(n-1)))end
 local y=G.top
 for _,row in ipairs(rows)do row.y=y;y+=row.h+gap end
 return rows,gap
end
-- Next / Then: the ball as drawn on the board (pixel runs, its face, a star when it
-- is a power-up ball). `ball` keeps the old holder contract for layout code.
local function egg(parent,diameter)
 local ball=Kit.frame(parent,"Egg",nil,UDim2.new(),UDim2.fromOffset(diameter,diameter))
 local preview=Sprite.preview(ball)
 preview.set(BallThemes.current,1,"idle",0,false)
 return{ball=ball,preview=preview,tier=1,expr="idle",dx=0,star=false}
end
-- Goals: a flat circle in the size's colour with a thin lighter ring, stepped in
-- size inside a fixed slot (scope B5: 52 / 64 / 76 / 88 / 100 %).
local function dot(parent,diameter)
 local ball=Kit.frame(parent,"Egg",nil,UDim2.new(),UDim2.fromOffset(diameter,diameter))
 local circle=Kit.frame(ball,"Circle",nil,UDim2.fromScale(.5,.5),UDim2.fromScale(1,1),999)
 circle.AnchorPoint=Vector2.new(.5,.5);circle.BackgroundTransparency=0
 local ring=Instance.new("UIStroke");ring.Name="Ring";ring.Thickness=1;ring.Transparency=.35;ring.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;ring.Parent=circle
 return{ball=ball,circle=circle,ring=ring}
end
local function dotPaint(slot,tier)
 tier=math.clamp(tier or 1,1,#Config.Tiers)
 local scale=BallThemes.CircleScale[tier]
 slot.circle.Size=UDim2.fromScale(scale,scale)
 slot.circle.BackgroundColor3=BallThemes.color(tier);slot.ring.Color=BallThemes.lightColor(tier)
 slot.ball:SetAttribute("BallTier",tier);slot.ball:SetAttribute("AccessibleLabel",BallThemes.spoken(tier))
end
Screen.dotPaint=dotPaint
local function commas(n)
 local s=tostring(math.floor(n or 0));local out=s:reverse():gsub("(%d%d%d)","%1,"):reverse()
 return(out:gsub("^,",""))
end
Screen.commas=commas
-- Deck juice P5 (AeroUI): the score label keeps its real Text; the digits roll up over it. Nothing while off.
local function plain(n)return tostring(n or 0)end
-- Deck feel 2 (5a): `screen` and `chain` let the chain bank hold the HUD score while a chain is live (Screen:bankScore).
local function rollScore(label,value,format,screen,chain)
 if screen and screen:bankScore(label,value,format,chain)then return end
 local aero=Kit.aero and Kit.aero()
 if aero and type(value)=="number"then aero.roll(label,value,format)end
end
-- Deck feel 2 (5a, architect review): the chain bank. While a chain is live (chain 2 and up, climbing or still lit) the
-- HUD score holds where the chain started (AeroUI.pin: the label's Text stays the true score, so results and goals read
-- it); chain 1 scores at once. At the chain's end (paintChain's existing chain-end timer, or the next non-chain value)
-- the points tick in (DeckFeel2.bankPlan: count_blip, then goal_tick). A lower score (a new round), the round's end
-- (setHud data.over), the switch off, Reduced Motion or budget level 2 snap it to the true score; nothing ticks after.
function Screen:bankOn()
 local UI=Kit.aero and Kit.aero()
 return UI~=nil and Feel2.switch()and UI.allows("chainbank"),UI
end
function Screen:bankScore(label,value,format,chain)
 local h=self.hud
 if not h or type(value)~="number"then return false end
 local b=h.bank
 local on,UI=self:bankOn()
 if not on then
  if b then if b.mode then self:flushBank()end;b.prev=value end
  return false
 end
 if not b then b={token=0};h.bank=b end
 local prev=b.prev;b.prev=value
 if b.mode and(value<(b.target or value)or b.label~=label)then self:flushBank()end
 if Feel2.chainLive(chain,h.lastChain,h.chainLit)then
  if b.mode~="hold"then
   -- A new chain while the last one banks: that bank stops where it is and this chain's end banks both.
   if b.mode=="bank"then b.token+=1 else b.shown=prev or value end
   b.mode,b.label,b.format="hold",label,format
   UI.pin(label,b.shown,format)
  end
  b.target=value
  return true
 end
 if b.mode=="hold"then b.target=value;self:releaseBank(h);return true end
 if b.mode=="bank"then b.target=value;return true end
 return false
end
-- The chain ended: the held points tick into the HUD score.
function Screen:releaseBank(h)
 if h and self.hud~=h then return end
 h=self.hud
 local b=h and h.bank
 if not b or b.mode~="hold"then return end
 local on,UI=self:bankOn()
 if not on then self:flushBank();return end
 local from=b.shown or b.target
 local ticks,chimeAt=Feel2.bankPlan(from,b.target)
 if #ticks==0 then self:flushBank();return end
 b.mode="bank";b.token+=1
 local token,label,n=b.token,b.label,#ticks
 local audio=self.options and self.options.audio
 -- Code review 3: never after the deck closes or hides (the mode change flushes too; this is the backstop).
 local function live()return self.hud==h and h.bank==b and b.token==token and b.mode=="bank"and label.Parent~=nil
  and self.visible==true and(self.bankLive==nil or self.bankLive())end
 for i,tick in ipairs(ticks)do
  task.delay(tick.at,function()
   if not live()then return end
   b.shown=Feel2.bankValue(from,b.target,i,n)
   UI.pinShow(label,b.shown)
   if audio and audio.play then audio:play(Feel2.Bank.cue,tick.pitch,Feel2.Bank.volume)end
  end)
 end
 task.delay(chimeAt,function()
  if not live()then return end
  local chime=Feel2.Bank.chime
  if audio and audio.play then audio:play(chime.cue,chime.speed,chime.volume)end
  b.mode=nil;b.token+=1
  UI.unpin(label,b.target)
 end)
end
-- Snap: the HUD shows the true score now and no tick of the bank plays after this.
function Screen:flushBank()
 local h=self.hud
 local b=h and h.bank
 if not b then return end
 b.token+=1
 if b.mode then
  b.mode=nil
  local UI=Kit.aero and Kit.aero()
  if UI and b.label then UI.unpin(b.label,b.prev)end
 end
end
-- Deck feel 2 (8a): a tier V merge flashes the LED in `color`, back to the plate's accent over `seconds`.
function Screen:flashLed(color,seconds)
 local led=self.led
 if not led or not led.Visible or typeof(color)~="Color3"then return false end
 if self.ledTween then self.ledTween:Cancel()end
 led.ImageColor3=color
 self.ledTween=game:GetService("TweenService"):Create(led,TweenInfo.new(seconds or .3,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
  {ImageColor3=self.accent or color})
 self.ledTween:Play()
 return true
end
-- Deck juice P5: a goal's count pops and ticks when it moves forward (same goal, more progress).
function Screen:popGoal(index,goal,node)
 local h=self.hud;h.goalSeen=h.goalSeen or {}
 local key=goal and(goal.text or goal.short)
 local seen=h.goalSeen[index]
 h.goalSeen[index]=goal and{key=key,progress=goal.progress or 0,done=goal.done==true}or nil
 if not(goal and seen and seen.key==key)then return false end
 if(goal.progress or 0)>seen.progress or(goal.done and not seen.done)then
  local aero=Kit.aero and Kit.aero()
  if aero then return aero.pop(node)end
 end
 return false
end

-- Compact v2 round HUD (UI-SPEC-COMPACT-FRAME 3 and section 9): cards inside the
-- lit screen. Wide (two text columns), narrow (decision 5: board centred,
-- icon-only goals) and the one-column fallback share the card builders below.
local function screenCard(parent,name,r,role,radius)
 local c=Kit.frame(parent,name,role or "raised",UDim2.fromOffset(r.x,r.y),UDim2.fromOffset(r.w,r.h),radius or 10);Kit.stroke(c)
 return c
end
Screen.screenCard=screenCard
-- Zone glyph: a mini tray split in thirds with the goal's third lit (18 x 12).
local function zoneGlyph(parent,x,y)
 local tray=Kit.frame(parent,"Zone",nil,UDim2.fromOffset(x,y),UDim2.fromOffset(18,12),3)
 Kit.stroke(tray,"soft",1.2)
 local lit=Kit.frame(tray,"Lit","soft",UDim2.fromOffset(1.5,1.5),UDim2.fromOffset(5,9),2)
 return{root=tray,lit=lit}
end
function Screen:buildCompactHud(g)
 local host=Kit.frame(self.root,"CompactHUD",nil,UDim2.new(),UDim2.fromScale(1,1));host.ZIndex=14;self.hudRoot=host
 local h={phone=true,geometry=g,layout=g.layout};self.hud=h
 local TextService=game:GetService("TextService")
 local narrow=g.layout=="narrow"
 local function txt(parent,role,content,color,x,y,w,hh,size,props)
  local t=Kit.text(parent,role,content,color,props);t.Position=UDim2.fromOffset(x,y);t.Size=UDim2.fromOffset(w,hh);t.TextSize=size;return t
 end
 local right={TextXAlignment=Enum.TextXAlignment.Right}
 -- Score (label over a Counter 18); Chain shares it when the row is 130..153 wide.
 local sr=g.score
 local score=screenCard(host,"Score",sr)
 txt(score,"Label","SCORE","dim",10,5,sr.w-20,14,12)
 h.score=txt(score,"Counter","0","text",10,21,sr.w-20,22,18)
 if g.chainIn=="score"then
  txt(score,"Label","CHAIN","dim",10,5,sr.w-20,14,12,right)
  h.chain=txt(score,"Counter","×0","text",10,21,sr.w-20,22,18,right)
 elseif g.chain then
  local cr=g.chain;local chain=screenCard(host,"Chain",cr)
  txt(chain,"Label","CHAIN","dim",10,5,cr.w-20,14,12)
  h.chain=txt(chain,"Counter","×0","text",10,21,cr.w-20,22,18)
 end
 -- Next: tall (labels over the eggs) or the 44 high pill.
 local nr=g.next
 local nextCard=screenCard(host,"Next",nr)
 h.next={}
 if nr.h>=64 then
  txt(nextCard,"Label","NEXT","dim",12,5,50,14,12)
  h.next[1]=egg(nextCard,36);h.next[1].ball.Position=UDim2.fromOffset(12,22)
  h.thenLabel=txt(nextCard,"Label","THEN","dim",70,5,60,14,12)
  h.next[2]=egg(nextCard,24);h.next[2].ball.Position=UDim2.fromOffset(70,30)
  if nr.w>=150 then h.next[3]=egg(nextCard,24);h.next[3].ball.Position=UDim2.fromOffset(98,30)end
 else
  local items={}
  if nr.w>=124 then
   local label=txt(nextCard,"Label","NEXT","dim",0,0,34,nr.h,12);table.insert(items,{node=label,w=TextService:GetTextSize("NEXT",12,Enum.Font.BuilderSansBold,Vector2.new(200,40)).X})
  end
  h.next[1]=egg(nextCard,32);table.insert(items,{node=h.next[1].ball,w=32,egg=true})
  if nr.w>=70 then h.next[2]=egg(nextCard,22);table.insert(items,{node=h.next[2].ball,w=22,egg=true})end
  local total=-8;for _,item in ipairs(items)do total+=item.w+8 end
  local x=math.floor((nr.w-total)/2)
  for _,item in ipairs(items)do
   local hh=if item.egg then item.w else nr.h
   item.node.Position=UDim2.fromOffset(x,math.floor((nr.h-hh)/2));if not item.egg then item.node.Size=UDim2.fromOffset(item.w,nr.h)end
   x+=item.w+8
  end
 end
 -- Eggs left: one row in a wide column, label over value otherwise.
 local er=g.eggs
 local eggs=screenCard(host,"EggsLeft",er)
 h.welcomeMeter=eggs
 if g.layout=="wide"then
  txt(eggs,"Label","BALLS LEFT","dim",12,0,100,er.h,12)
  h.budget=txt(eggs,"Counter","/24","soft",er.w-12-40,1,40,er.h,13,right)
  h.eggs=txt(eggs,"Counter","0","text",er.w-12-40-4-60,0,60,er.h,18,right);h.eggsRow=true
 else
  txt(eggs,"Label",if narrow then "BALLS LEFT"else "BALLS","dim",10,5,er.w-20,14,12)
  h.eggs=txt(eggs,"Counter","0","text",10,21,40,22,18)
  if er.w>=88 then h.budget=txt(eggs,"Counter","/24","soft",40,24,40,20,13)end
 end
 -- Difficulty: bars and the name; the multiplier chip on a 170+ column.
 local dr=g.difficulty
 local diff=screenCard(host,"Difficulty",dr)
 local tight=dr.w<120
 h.diffBars={}
 for index,bh in ipairs({10,16,22})do h.diffBars[index]=Kit.frame(diff,"Bar"..index,"stars",UDim2.fromOffset((if tight then 9 else 12)+(index-1)*9,33-bh),UDim2.fromOffset(6,bh),2)end
 h.diffName=txt(diff,"Strong","Medium","text",if tight then 40 else 46,0,dr.w-(if tight then 46 else 52),dr.h,if tight then 14 else 15)
 if dr.w>=170 and g.layout~="one"then
  h.diffChip=Kit.chip(diff,"★ ×1","gold",22);h.diffChip.label.TextSize=12;h.diffChip.set("★ ×1",Screen.ChipKind)
  h.diffChip.root.AnchorPoint=Vector2.new(1,.5);h.diffChip.root.Position=UDim2.new(1,-10,.5,0)
  h.diffName.Size=UDim2.fromOffset(80,dr.h)
 end
 -- Deck v2 tier ladder (Fable PHONE-READABILITY F2): in-round the pips take the card (bars, name and chip hide)
 local hideL={h.diffName,h.diffChip and h.diffChip.root or nil}
 for _,bar in ipairs(h.diffBars)do table.insert(hideL,bar)end
 h.ladder=require(script.Parent.TierLadder).new(diff,{phone=true,hide=hideL})
 -- Win pays: one line, or label over value in a narrow column.
 local pr=g.winPays
 local pays=screenCard(host,"WinPays",pr)
 local vs=if pr.w<160 then 15 else 17
 local pair
 if narrow then
  txt(pays,"Label","WIN PAYS","dim",10,5,pr.w-20,14,12)
  pair=Kit.frame(pays,"Amount",nil,UDim2.fromOffset(10,20),UDim2.fromOffset(0,22))
 else
  local pad=if pr.w<160 then 10 else 12
  txt(pays,"Label","WIN PAYS","dim",pad,0,100,pr.h,12)
  pair=Kit.frame(pays,"Amount",nil,UDim2.new(1,-pad,.5,0),UDim2.fromOffset(0,24));pair.AnchorPoint=Vector2.new(1,.5)
 end
 pair.AutomaticSize=Enum.AutomaticSize.X
 Kit.node("UIListLayout",pair,{FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder})
 local star=Kit.icon(pair,"star",vs);star.LayoutOrder=1
 h.pays=Kit.text(pair,"Counter","6–8","stars",{TextSize=vs,AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.fromOffset(0,22),LayoutOrder=2})
 -- Goals: text rows (wide / one column) or icon rows (narrow).
 local gr=g.goals;local p=g.goalPitch
 local goals=screenCard(host,"Goals",gr)
 h.welcomeCoach=goals
 h.goalsCard=goals
 local gw=gr.w
 h.goalsEyebrow=txt(goals,"Label","GOALS","dim",if narrow then 10 else 12,4,gw-24,20,12)
 -- The HUD tint (dot + eyebrow) where the wide column has room for it.
 if g.layout=="wide"then Kit.tintEyebrow(h.goalsEyebrow,Screen.HudTint);h.tint=Screen.HudTint end
 h.goalsCount=txt(goals,"Counter","","dim",12,4,gw-24,20,12,right)
 if g.chainIn=="goals"then h.chain=txt(goals,if narrow then "Counter"else "Label",if narrow then "×0"else "CHAIN ×0",if narrow then "text"else "soft",10,4,gw-20,20,if narrow then 15 else 13,right);h.chainInGoals=true end
 h.status=txt(goals,"Body","","soft",10,26,gw-20,3*p,14,{TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top,Visible=false})
 h.goals={}
 for index=1,3 do
  local row=Kit.frame(goals,"Goal"..index,nil,UDim2.fromOffset(0,24+(index-1)*p),UDim2.fromOffset(gw,p))
  if narrow then
   local mark=dot(row,22);mark.ball.Position=UDim2.fromOffset(8,math.floor((p-22)/2))
   local glyph=Kit.icon(row,"chain",20,"text");glyph.Position=UDim2.fromOffset(9,math.floor((p-20)/2));glyph.Visible=false
   local plus=txt(row,"Strong","+","text",33,math.floor(p/2)-12,8,16,12)
   local zone=zoneGlyph(row,42,math.floor((p-12)/2))
   local count=txt(row,"Counter","","text",gw-10-40,0,40,p,15,right)
   local check=Kit.check(row,20);check.root.Position=UDim2.fromOffset(gw-30,math.floor((p-20)/2))
   local label=txt(row,"BodyMedium","","text",8,0,gw-8-10-40,p,13,{RichText=true,TextTruncate=Enum.TextTruncate.AtEnd,Visible=false})
   h.goals[index]={row=row,egg=mark,glyph=glyph,plus=plus,zone=zone,count=count,check=check,label=label,icon=true}
  else
   local check=Kit.check(row,20);check.root.Position=UDim2.fromOffset(8,math.floor((p-20)/2))
   local text=txt(row,"BodyMedium","","text",34,0,gw-34-50,p,14,{TextTruncate=Enum.TextTruncate.AtEnd})
   local count=txt(row,"Counter","","text",gw-10-40,0,40,p,15,right)
   h.goals[index]={row=row,check=check,text=text,count=count}
  end
 end
 h.goalPitch=p
 -- Daily quests card (wide, when it clears three goals) or the quest handle. Progress
 -- only (QA Q5): the quest log opens from the garden hub's Quests tile, not from here.
 local function readyDot(parent,x,y)
  local dot=Kit.frame(parent,"ReadyDot","stars",UDim2.fromOffset(x,y),UDim2.fromOffset(8,8),999);dot.Visible=false;return dot
 end
 if g.quests then
  local qr=g.quests;local qp=g.questPitch
  local quests=screenCard(host,"DailyQuests",qr);h.quests=quests
  local roomy=qr.w>=170
  local title=if roomy then "DAILY QUESTS"else "QUESTS"
  txt(quests,"Label",title,"dim",12,4,qr.w-24,20,12)
  h.questDot=readyDot(quests,12+math.ceil(TextService:GetTextSize(title,12,Enum.Font.BuilderSansBold,Vector2.new(400,40)).X)+6,10)
  h.questCount=txt(quests,"Counter","","text",qr.w-26-50,4,50,20,15,right)
  h.daily={}
  for index=1,3 do
   local y=24+(index-1)*qp
   local name,count,bar
   if roomy then
    name=txt(quests,"Body","","text",12,y,qr.w-24-50,qp-12,14,{TextTruncate=Enum.TextTruncate.AtEnd})
    count=txt(quests,"Counter","","text",qr.w-12-46,y,46,qp-12,15,right)
    bar=Kit.progress(quests,4);bar.root.Position=UDim2.fromOffset(12,y+qp-10);bar.root.Size=UDim2.fromOffset(qr.w-24,4)
   else
    name=txt(quests,"Body","","text",12,y,qr.w-24,18,14,{TextTruncate=Enum.TextTruncate.AtEnd})
    count=txt(quests,"Counter","","text",qr.w-12-40,y+16,40,18,15,right)
    bar=Kit.progress(quests,4);bar.root.Position=UDim2.fromOffset(12,y+23);bar.root.Size=UDim2.fromOffset(qr.w-24-46,4)
   end
   h.daily[index]={name=name,count=count,bar=bar}
  end
 else
  local hr=g.handle
  local handle=screenCard(host,"QuestHandle",hr,"well",12)
  local icon=Kit.icon(handle,"quests",18,"text");icon.Position=UDim2.fromOffset(13,13)
  h.questDot=readyDot(icon,12,-3)
  -- Beta 34 QA ("theres no quests button anymore?"): the handle opens the quest log (bindQuestTarget); it says
  -- "Quests" whenever the word fits beside the count, and shows a chevron when there is room for that too.
  local word=UICopy.get("deck.quests.button")
  -- (countW: "0/3" in 13 px mono is about 24 px.)
  local wordW=Kit.measure(word,"Strong",14).X;local countW=26
  local chevron=38+wordW+6+countW+18<=hr.w
  local countRight=if chevron then hr.w-24 else hr.w-10
  if 38+wordW+2<=countRight-countW then txt(handle,"Strong",word,"text",38,0,wordW+2,hr.h,14)end
  h.questCount=txt(handle,"Counter","","text",countRight-50,0,50,hr.h,15,right)
  if chevron then local c=Kit.chevron(handle,10,"down","soft");c.Rotation=-90;c.Position=UDim2.fromOffset(hr.w-18,math.floor((hr.h-10)/2))end
  h.handle=handle
  h.daily={}
 end
 -- Controls: rows for the last input; the card follows the rows shown, bottom-anchored.
 if g.controls then
  local cr=g.controls
  local controls=screenCard(host,"Controls",cr)
  txt(controls,"Label","CONTROLS","dim",12,6,cr.w-24,16,12)
  h.controls={}
  for index=1,g.controlRows do
   local y=24+(index-1)*28
   local holder=Kit.frame(controls,"Hint"..index,nil,UDim2.fromOffset(12,y+2),UDim2.fromOffset(40,24))
   local text=txt(controls,"Body","","text",60,y,cr.w-60-8,28,14)
   h.controls[index]={holder=holder,text=text}
  end
  h.controlsCard=controls
 end
 self.lastHud=nil;self.controlsKey=nil
end

-- v2 has no quest drawer: the quests card and handle open the quest log (bindQuestTarget).
function Screen:closeDrawer()return false end
-- Beta 34 QA ("theres no quests button anymore?"): a small cream key that opens the quest log, drawn above its card's
-- own OpenQuestLog hit. `text` "" with `icon`: the icon alone (the Small deck's Next corner).
function Screen:questKey(parent,text,x,y,w,hh,icon)
 local holder=Kit.frame(parent,"OpenQuests",nil,UDim2.fromOffset(x,y),UDim2.fromOffset(w,hh))
 holder.ZIndex=parent.ZIndex+30
 local key=Kit.button(holder,"QuestKey",{text=if text~=""then text else UICopy.get("deck.quests.button"),size=Vector2.new(w,hh),textSize=14,selectable=false,compact=true})
 local state=Kit.buttonState(key)
 if icon and state then state.label.Visible=false;Kit.icon(state.content,icon,math.min(16,hh-6),"text")end
 key:SetAttribute("AccessibleLabel",UICopy.get("hub.quests.title"))
 key.Activated:Connect(function()if not self:menuActive()and self.callbacks.quests then self.callbacks.quests()end end)
 return holder
end
-- Pure: the longest of a goal's word lines (`goal.words`, longest first, else its text) that fits `lines` wrapped lines
-- of `width` px at `size` px. `measure(text, size, width)` returns the wrapped text's height (Kit.measure().Y).
function Screen.goalLine(goal,lines,width,size,measure)
 local list=goal.words
 if not list then
  list={}
  for _,key in ipairs({"text","short","tiny"})do if type(goal[key])=="string"and goal[key]~=""then table.insert(list,goal[key])end end
  if #list==0 then list={""}end
 end
 return GoalWords.pick(list,function(line)
  local plain=BallThemes.strip(line)
  return measure(plain,size,width)<=size*(lines+.6)
 end)
end
local function measureBody(text,size,width)return Kit.measure(text,"BodyMedium",size,width).Y end
-- Beta 34 QA ("we need to know what the chain does"): the line under the chain counter, the longest that fits.
function Screen:paintChainLine(label,lines)
 if not label then return end
 local width=label.Size.X.Offset
 label.Text=GoalWords.pick({UICopy.get("deck.chain.line"),UICopy.get("deck.chain.short"),UICopy.get("deck.chain.tiny")},function(line)
  local m=Kit.measure(line,"Small",label.TextSize,if lines>1 then width else nil)
  return m.X<=width and m.Y<=label.TextSize*(lines+.6)
 end)
end
-- The chain counter climbs visibly: a pop and Stars gold while the chain is live, back to its own colour once the chain
-- window (1.25 s, BoardRoundSim.ChainSeconds) has passed with no merge. A phone has no room for the line, so its
-- first climb of the session says it once in a toast.
Screen.ChainLive=1.3
function Screen:paintChain(chain)
 local h=self.hud;local label=h and h.chain
 if not label then return end
 chain=chain or 0
 local last=h.lastChain or 0
 h.lastChain=chain
 local role=label:GetAttribute("ChainRole")
 if role==nil then role=if h.chainInGoals and h.layout~="narrow"then "soft"else "text";label:SetAttribute("ChainRole",role)end
 -- Painted only when the state flips (a theme change keeps the right colour, as paintEyebrow).
 local function lit(on)
  if h.chainLit==on then return end
  h.chainLit=on
  -- DECK-AERO-BRIEF 3 (deckglass): the live chain is its pill's `warn` state; gold text only at 18 px and up, and a
  -- label that is itself a pill (the phone's "CHAIN ×n" in Goals) only changes its pill.
  local tab=Kit.hudTabOf(label)
  if tab and tab:GetAttribute("Glass")then require(script.Parent.DeckGlassUI).setState(tab,"GlassLive",on);return end
  if self.feel then self.feel:chainLit(on)end
  Kit.paint(label,"TextColor3",if on and(not self.feel or self.feel:goldText(label.TextSize))then "stars"else role)
 end
 if chain<2 or chain<=last then
  if chain<last or chain<2 then
   h.chainToken=(h.chainToken or 0)+1;lit(false)
   if self.feel and self.feel.fuseStop then self.feel:fuseStop()end -- deck feel 2: a new chain's pips are whole
  end
  return
 end
 lit(true)
 h.chainToken=(h.chainToken or 0)+1;local token=h.chainToken
 if not Kit.reduced()then
  local scale=label:FindFirstChild("ChainPop")or Kit.node("UIScale",label,{Name="ChainPop",Scale=1})
  scale.Scale=1.35
  game:GetService("TweenService"):Create(scale,TweenInfo.new(.28,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
 end
 -- Deck feel 2 (5a): the pips burn down over the chain window; its end banks the chain's points.
 if self.feel and self.feel.fuse then self.feel:fuse(math.min(5,chain),Screen.ChainLive)end
 task.delay(Screen.ChainLive,function()
  if h.chainToken==token then
   if label.Parent then lit(false)end
   self:releaseBank(h)
  end
 end)
 if h.phone and not h.calm and not Screen.chainTold and self.toaster then
  Screen.chainTold=true
  self.toaster.show(UICopy.get("deck.chain.toast",{count=chain}))
 end
end

function Screen:buildHud(g)
 if self.hudRoot then self.hudRoot:Destroy()end
 if g.phone then self:buildCompactHud(g);Kit.hudTabs(self.hudRoot);if self.feel then self.feel:built(g)end;return end
 self.builtMode=g.mode;local compact=g.compact
 local host=Kit.frame(self.content,"HUD",nil,UDim2.new(),UDim2.fromScale(1,1));self.hudRoot=host
 local h={};self.hud=h
 local pad=if compact then 8 else 14
 local col=g.column;local leftX=g.pad;local rightX=g.boardLocal.x+g.boardLocal.w+g.pad
 local function txt(parent,role,content,color,x,y,w,hh,props)
  local t=Kit.text(parent,role,content,color,props);t.Position=UDim2.fromOffset(x,y);t.Size=UDim2.fromOffset(w,hh)
  if not(props and props.TextSize)then Kit.setCompact(t,compact)end;return t
 end
 if not compact then
  -- Left panel.
  local score=card(host,"Score",{leftX,12,col,96},"SCORE",pad)
  h.score=txt(score,"CounterL","0","text",14,31,col-28,40)
  -- Fable PHONE-READABILITY D: 14 bold white (gold once it reads NEW BEST), was 13 dim
  h.best=txt(score,"Counter","BEST 0","text",14,72,col-28,18,{TextSize=14,FontFace=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.Bold)})
  -- Beta 34 QA ("we need to know what the chain does"): the Chain card is 16 taller for its line (Goals and Daily
  -- quests move down 16; Daily quests gives the 16 back with a 34 px row pitch).
  local chain=card(host,"Chain",{leftX,116,col,80},"CHAIN",pad)
  h.chain=txt(chain,"Counter","×0","text",14,30,60,24,{TextSize=22})
  h.chainBar=Kit.progress(chain,10,5);h.chainBar.root.Position=UDim2.fromOffset(84,36);h.chainBar.layout(116,4)
  h.chainLine=txt(chain,"Small","","soft",14,56,col-28,18,{TextSize=13,TextTruncate=Enum.TextTruncate.AtEnd})
  local goals,eyebrow=card(host,"Goals",{leftX,204,col,244},"GOALS",pad,Screen.HudTint);h.goalsEyebrow=eyebrow
  h.welcomeCoach=goals
  h.goalsCount=txt(goals,"Counter","0/2","dim",col-74,10,60,20,{TextSize=13,TextXAlignment=Enum.TextXAlignment.Right})
  h.status=txt(goals,"Small","","soft",14,40,col-28,190,{TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top,Visible=false})
  h.goals={};h.goalWidth=col-60
  -- Rows are re-placed by setHud (Screen:placeGoalRows) once the goal texts are known.
  local rows=Screen.goalRows({2,2,2})
  for index=1,3 do
   local r=rows[index]
   local row=Kit.frame(goals,"Goal"..index,nil,UDim2.fromOffset(0,r.y),UDim2.fromOffset(col,r.h))
   local check=Kit.check(row,22);check.root.Position=UDim2.fromOffset(14,r.checkY)
   local text=txt(row,"BodyMedium","","text",46,0,col-60,r.textH,{TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Center})
   local bar=Kit.progress(row,6);bar.root.Position=UDim2.fromOffset(46,r.barY);bar.root.Size=UDim2.fromOffset(math.min(130,col-104),6)
   local count=txt(row,"Counter","","soft",col-62,r.barY-7,48,20,{TextSize=13,TextXAlignment=Enum.TextXAlignment.Right})
   h.goals[index]={row=row,check=check,text=text,bar=bar,count=count}
  end
  -- Beta 44 note 7 (ONBOARD-SIMPLIFY-BRIEF 3, Alive deckfeel): the target ball beside the words, a 20 px check, 15 px
  -- text, fixed 12 px gaps with a hairline between rows, the block centred (Screen.GoalRows2).
  if require(script.Parent.DeckFeel).switch()then self:buildGoals2(goals,col)end
  local daily=card(host,"DailyQuests",{leftX,456,col,140},"DAILY QUESTS",pad,Screen.HudTint);h.quests=daily
  -- Beta 34 QA ("theres no quests button anymore?"): the card opens the quest log (bindQuestTarget) and says so
  -- with an Open key in its header (QA Q5 had taken the card's chevron away, so it read as progress only).
  h.questOpen=self:questKey(daily,UICopy.get("deck.quests.open"),col-14-60,7,60,26)
  h.daily={}
  for index=1,3 do
   local y=38+(index-1)*34
   local name=txt(daily,"Small","","text",14,y,col-80,18,{TextTruncate=Enum.TextTruncate.AtEnd})
   local count=txt(daily,"Counter","","soft",col-74,y,60,18,{TextSize=13,TextXAlignment=Enum.TextXAlignment.Right})
   local bar=Kit.progress(daily,4);bar.root.Position=UDim2.fromOffset(14,y+22);bar.root.Size=UDim2.fromOffset(col-28,4)
   h.daily[index]={name=name,count=count,bar=bar}
  end
  -- Right panel.
  local nextCard=card(host,"Next",{rightX,12,col,140},"NEXT",pad)
  h.next={egg(nextCard,68)};h.next[1].ball.Position=UDim2.fromOffset(62-34,82-34)
  h.thenLabel=txt(nextCard,"Label","THEN","dim",132,42,60,16)
  h.next[2]=egg(nextCard,40);h.next[2].ball.Position=UDim2.fromOffset(150-20,92-20)
  h.next[3]=egg(nextCard,40);h.next[3].ball.Position=UDim2.fromOffset(math.min(col-46,196-20),92-20)
  local eggs=card(host,"EggsLeft",{rightX,160,col,96},"BALLS LEFT",pad)
  h.welcomeMeter=eggs
  h.eggs=txt(eggs,"CounterL","0","text",14,30,70,40);h.eggs.AutomaticSize=Enum.AutomaticSize.X
  h.budget=txt(eggs,"Counter","/24","dim",70,40,80,24)
  h.eggBar=Kit.progress(eggs,6);h.eggBar.root.Position=UDim2.fromOffset(14,76);h.eggBar.root.Size=UDim2.fromOffset(col-28,6)
  local diff=card(host,"Difficulty",{rightX,264,col,72},nil,pad)
  h.diffBars={}
  for index,bh in ipairs({10,16,22})do
   local bar=Kit.frame(diff,"Bar"..index,"stars",UDim2.fromOffset(16+(index-1)*9,25+22-bh),UDim2.fromOffset(6,bh),2);h.diffBars[index]=bar
  end
  h.diffName=txt(diff,"Name","Medium","text",52,0,100,72)
  h.diffChip=Kit.chip(diff,"★ ×1",Screen.ChipKind,26);h.diffChip.root.AnchorPoint=Vector2.new(1,.5);h.diffChip.root.Position=UDim2.new(1,-14,.5,0)
  -- Deck v2 tier ladder (Fable PHONE-READABILITY F2, desktop fallback): the bars stay, the name (and the chip on a
  -- narrow column) give the pips their room, 13 pt from x 52
  h.ladder=require(script.Parent.TierLadder).new(diff,{phone=false,x0=52,hide={h.diffName,if col<230 then h.diffChip.root else nil},callHide=h.diffBars})
  local pays=card(host,"WinPays",{rightX,344,col,84},"WIN PAYS",pad)
  local star=Kit.icon(pays,"star",26);star.Position=UDim2.fromOffset(14,31)
  h.pays=txt(pays,"Counter","6–8","stars",46,30,col-60,28,{TextSize=26})
  h.paysCaption=txt(pays,"Small","Higher with a tidy stack","dim",14,60,col-28,18,{TextSize=13})
  local controls=card(host,"Controls",{rightX,436,col,160},"CONTROLS",pad)
  h.controls={}
  for index=1,4 do
   local y=42+(index-1)*30
   local holder=Kit.frame(controls,"Hint"..index,nil,UDim2.fromOffset(14,y),UDim2.fromOffset(56,22))
   local textLabel=txt(controls,"Small","","text",76,y,col-90,22)
   h.controls[index]={holder=holder,text=textLabel}
  end
 else
  -- Compact (7): authored at 417x299, padding 6.
  local score=card(host,"Score",{leftX,6,col,54},"SCORE",pad)
  h.score=txt(score,"CounterL","0","text",8,22,col-16,28)
  local goals,eyebrow=card(host,"Goals",{leftX,66,col,136},"GOALS",pad,Screen.HudTint);h.goalsEyebrow=eyebrow
  h.welcomeCoach=goals
  h.goalsCount=txt(goals,"Counter","","dim",col-50,4,42,16,{TextSize=12,TextXAlignment=Enum.TextXAlignment.Right})
  h.status=txt(goals,"Small","","soft",8,24,col-16,108,{TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top,Visible=false})
  h.goals={}
  for index=1,3 do
   local row=Kit.frame(goals,"Goal"..index,nil,UDim2.fromOffset(0,26+(index-1)*34),UDim2.fromOffset(col,32))
   local check=Kit.check(row,20);check.root.Position=UDim2.fromOffset(8,4)
   local text=txt(row,"BodyMedium","","text",34,0,col-40,28,{TextWrapped=true})
   h.goals[index]={row=row,check=check,text=text}
  end
  -- Beta 34 QA: the pips sit beside the counter so the card has two lines for what the chain does.
  local chain=card(host,"Chain",{leftX,208,col,85},"CHAIN",pad)
  h.chain=txt(chain,"Counter","×0","text",8,24,44,24)
  h.chainBar=Kit.progress(chain,6,5);h.chainBar.root.Position=UDim2.fromOffset(56,33);h.chainBar.layout(col-64,3)
  h.chainLine=txt(chain,"Small","","soft",8,50,col-16,30,{TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top})
  local nextCard=card(host,"Next",{rightX,6,col,84},"NEXT",pad)
  -- Beta 34 QA: the Small deck has no quests card, so a quests key sits in the Next card's free corner.
  h.questOpen=self:questKey(nextCard,"",col-6-32,5,32,22,"quests")
  h.next={egg(nextCard,40),egg(nextCard,24)}
  h.next[1].ball.Position=UDim2.fromOffset(12,30);h.next[2].ball.Position=UDim2.fromOffset(66,42)
  local eggs=card(host,"EggsLeft",{rightX,96,col,64},"BALLS LEFT",pad)
  h.welcomeMeter=eggs
  h.eggs=txt(eggs,"CounterL","0","text",8,22,50,26);h.budget=txt(eggs,"Counter","/24","dim",50,26,56,20,{TextSize=15})
  h.eggBar=Kit.progress(eggs,5);h.eggBar.root.Position=UDim2.fromOffset(8,52);h.eggBar.root.Size=UDim2.fromOffset(col-16,5)
  local diff=card(host,"Difficulty",{rightX,166,col,60},nil,pad)
  h.diffBars={}
  for index,bh in ipairs({8,12,16})do h.diffBars[index]=Kit.frame(diff,"Bar"..index,"stars",UDim2.fromOffset(8+(index-1)*7,10+16-bh),UDim2.fromOffset(5,bh),2)end
  h.diffName=txt(diff,"Name","Medium","text",34,6,col-40,22,{TextSize=15})
  local hideL={h.diffName};for _,bar in ipairs(h.diffBars)do table.insert(hideL,bar)end
  h.ladder=require(script.Parent.TierLadder).new(diff,{phone=true,hide=hideL})
  h.diffChip=Kit.chip(diff,"★ ×1","gold",20);h.diffChip.root.Position=UDim2.fromOffset(8,32)
  local pays=card(host,"WinPays",{rightX,232,col,61},"WIN PAYS",pad)
  local star=Kit.icon(pays,"star",18);star.Position=UDim2.fromOffset(8,30)
  h.pays=txt(pays,"Counter","6–8","stars",30,26,col-36,26,{TextSize=17})
 end
 -- Beta 34 QA: the computer text knob (Regular only; DeckText), then the chain line at its final size.
 if not compact then DeckText.apply(host,DeckText.hud(g.mode))end
 self:paintChainLine(h.chainLine,if compact then 2 else 1)
 h.goalLine=math.ceil((h.goals[1]and h.goals[1].text.TextSize or 16)*Kit.LineHeight)
 -- Toy Shell 3.5: the caps labels sit on coloured tabs.
 Kit.hudTabs(host)
 if self.feel then self.feel:built(g)end
 -- A rebuilt HUD has empty control rows; repaint them on the next setHud.
 self.lastHud=nil;self.controlsKey=nil
end

-- The Goals eyebrow: Stars gold while a status line replaces it, else the HUD tint
-- (or `dim` without one). Painted only when the state flips, so a theme change keeps
-- the right colour.
function Screen.paintEyebrow(h,statusOn,tint)
 local state=if statusOn then "status"elseif tint then "tint"else "dim"
 if h.eyebrowState==state then return end
 h.eyebrowState=state
 -- Toy Shell 3.5: a tabbed eyebrow keeps its ink text; the tab turns Stars gold for a status.
 local tab=Kit.hudTabOf(h.goalsEyebrow)
 -- DECK-AERO-BRIEF 2 (deckglass): a gel pill keeps the plate's colour; a status line is its `warn` state.
 if tab and tab:GetAttribute("Glass")then require(script.Parent.DeckGlassUI).setState(tab,"GlassStatus",statusOn);return end
 if tab then tab:SetAttribute("FixedTab",true);tab.BackgroundColor3=if statusOn then Kit.Color.stars else Kit.HudTabColors.GOALS;return end
 local color=if statusOn then Kit.Color.stars else(tint and Kit.tintColor(tint))or Kit.Color.dim
 Kit.paint(h.goalsEyebrow,"TextColor3",function()return color end)
end
-- Regular Goals card: measure each visible goal (one or two lines at the row's
-- width, synchronous Kit.measure) and place the rows evenly (Screen.goalRows).
-- Re-placed only when the line pattern changes.
function Screen:placeGoalRows()
 local h=self.hud
 local lines,key={},""
 for index,slot in ipairs(h.goals)do
  if slot.row.Visible then
   local plain=BallThemes.strip(slot.text.Text)
   local tall=Kit.measure(plain,"BodyMedium",slot.text.TextSize,h.goalWidth-4).Y>slot.text.TextSize*1.6
   lines[index]=if tall then 2 else 1
   key..=tostring(lines[index])
  end
 end
 if h.goalKey==key then return end
 h.goalKey=key
 local rows=Screen.goalRows(lines,h.goalLine)
 for index,slot in ipairs(h.goals)do
  local r=rows[index]
  if r then
   slot.row.Position=UDim2.fromOffset(0,r.y);slot.row.Size=UDim2.fromOffset(slot.row.Size.X.Offset,r.h)
   slot.check.root.Position=UDim2.fromOffset(14,r.checkY)
   slot.text.Size=UDim2.fromOffset(slot.text.Size.X.Offset,r.textH)
   slot.bar.root.Position=UDim2.fromOffset(46,r.barY);slot.count.Position=UDim2.fromOffset(slot.count.Position.X.Offset,r.barY-7)
  end
 end
end
-- ── Beta 44 Goals card (note 7, shot-75; ONBOARD-SIMPLIFY-BRIEF 3; Alive deckfeel) ────────────────────────────────────
-- Regular card (244 high): check 20 at x 14, 6, the target ball 22 (the real ball, as on Next), 8, the words (15 px,
-- line 19, one line preferred, two at most). Rows 34 (one line) or 44 (two), taller by the bar (6 px, 4 under the
-- words) only on a goal that counts above 1; a fixed 12 gap with a 1 px hairline at 12% white in its middle; the block
-- starts 4 under y 40 (Fable 2026-12-19: top-aligned, no longer centred), never stretched. A goal with no ball (merges, chains) starts its words at the ball's x.
Screen.GoalRows2=table.freeze({top=40,bottom=230,check=20,checkX=14,ball=22,ballX=40,textX=70,size=15,line=19,one=34,two=44,
 gap=12,bar=6,barGap=4,right=6,divider=.88})
-- `line` is the drawn line height: the computer text knob (DeckText) makes the words 18 px, not the authored 15, and rows
-- laid out for 15 cut the second line off. Too tall for the card: the gaps close up first (never under 4).
-- Pure: rows = {{lines = 1|2, bar = bool}}; -> placed rows {y, h, textY, textH, checkY, ballY, barY}, divider ys.
function Screen.goalRows2(rows,line)
 local G=Screen.GoalRows2
 line=line or G.line
 local out,sum={},0
 for index,r in ipairs(rows)do
  local textH=math.clamp(r.lines or 1,1,2)*line
  local h=math.max(textH,if(r.lines or 1)>=2 then G.two else G.one)
  if r.bar then h=math.max(h,textH+G.barGap+G.bar+8)end
  local block=textH+(if r.bar then G.barGap+G.bar else 0)
  local textY=math.floor((h-block)/2+.5)
  out[index]={h=h,textH=textH,textY=textY,checkY=math.floor((h-G.check)/2+.5),ballY=math.floor((h-G.ball)/2+.5),
   barY=if r.bar then textY+textH+G.barGap else nil}
  sum+=h
 end
 local n=#out
 local gap=if n>1 then math.clamp(math.floor((G.bottom-G.top-sum)/(n-1)),4,G.gap)else G.gap
 local total=sum+math.max(0,n-1)*gap
 local y=G.top+math.clamp(G.bottom-G.top-total,0,4)
 local dividers={}
 for index,r in ipairs(out)do
  r.y=y;y+=r.h
  if index<n then table.insert(dividers,y+math.floor(gap/2));y+=gap end
 end
 return out,dividers,total
end
function Screen:buildGoals2(goals,col)
 local h=self.hud
 local G=Screen.GoalRows2
 h.goals2=true;h.goalCol=col;h.goals2Frame=goals
 h.dividers={}
 for index=1,2 do
  local line=Kit.frame(goals,"Divider"..index,nil,UDim2.fromOffset(G.checkX,0),UDim2.fromOffset(col-2*G.checkX,1))
  line.BackgroundTransparency=G.divider;line.BackgroundColor3=Color3.new(1,1,1);line.Visible=false
  h.dividers[index]=line
 end
 for _,slot in ipairs(h.goals)do
  slot.check.root:Destroy()
  slot.check=Kit.check(slot.row,G.check)
  slot.ball=egg(slot.row,G.ball);slot.ball.ball.Visible=false
  slot.text.TextSize=G.size;slot.text.TextWrapped=true;slot.text.TextYAlignment=Enum.TextYAlignment.Top
 end
end
-- One goal's words for the restyled row: the ball variant when the goal has a ball, else its usual lines.
function Screen.goalWords2(goal)
 if type(goal)=="table"and type(goal.ball)=="table"and type(goal.ball.words)=="table"then return goal.ball.words,goal.ball.tier end
 return nil,nil
end
function Screen:paintGoals2(goals,hidden)
 local h=self.hud
 local G=Screen.GoalRows2
 local col=h.goalCol
 local specs,lines,lineH={},{},G.line
 for index,slot in ipairs(h.goals)do
  local goal=goals[index]
  slot.row.Visible=goal~=nil and not hidden
  if goal and not hidden then
   local words,tier=Screen.goalWords2(goal)
   local x=if tier then G.textX else G.ballX
   local width=col-x-G.right
   local size=slot.text.TextSize -- what is drawn (the text knob), not G.size
   local text
   if words then
    text=GoalWords.pick(words,function(line)return Kit.measure(line,"BodyMedium",size,width-4).Y<=size*2.6 end)
    slot.text.RichText=false
   else
    text=Screen.evenCircles(Screen.goalLine(goal,2,width,size,measureBody),size);slot.text.RichText=true
   end
   slot.text.Text=text
   if slot.text.RichText then Kit.localizeRich(slot.text)end
   slot.text:SetAttribute("AccessibleLabel",goal.spoken or goal.text)
   local plain=BallThemes.strip(text)
   local two=Kit.measure(plain,"BodyMedium",size,width-4).Y>size*1.6
   lineH=math.max(lineH,math.ceil(size*Kit.LineHeight))
   local counted=(goal.target or 1)>1
   specs[index]={x=x,width=width,tier=tier,counted=counted}
   table.insert(lines,{lines=if two then 2 else 1,bar=counted})
   slot.check.set(goal.done)
   slot.text.TextColor3=Kit.Color.text;slot.text.TextTransparency=if goal.done then .4 else 0
   if tier and slot.ball.tier~=tier then
    slot.ball.tier=tier;slot.ball.preview.set(BallThemes.current,tier,"idle",0,false)
    slot.ball.ball:SetAttribute("AccessibleLabel",BallThemes.spoken(tier))
   end
   slot.ball.ball.Visible=tier~=nil
   slot.bar.set(if goal.done then 1 else goal.progress or 0,if goal.done then 1 else math.max(1,goal.target or 1),false,true)
   slot.count.Text=string.format("%d/%d",if goal.done then goal.target or 1 else goal.progress or 0,goal.target or 1)
   slot.count.AutoLocalize=false;slot.count.TextColor3=Kit.Color.soft
  end
  self:popGoal(index,goal,slot.count or slot.text)
 end
 local placed,dividers=Screen.goalRows2(lines,lineH)
 local last=placed[#placed]
 h.goals2Bottom=if last then last.y+last.h else nil -- deck v2 learn: where a line under the rows may start
 local at=0
 for index,slot in ipairs(h.goals)do
  local s=specs[index]
  if s then
   at+=1
   local r=placed[at]
   slot.row.Position=UDim2.fromOffset(0,r.y);slot.row.Size=UDim2.fromOffset(col,r.h)
   slot.check.root.Position=UDim2.fromOffset(G.checkX,r.checkY)
   slot.ball.ball.Position=UDim2.fromOffset(G.ballX,r.ballY)
   slot.text.Position=UDim2.fromOffset(s.x,r.textY);slot.text.Size=UDim2.fromOffset(s.width,r.textH)
   slot.bar.root.Visible=s.counted;slot.count.Visible=s.counted
   if r.barY then
    local cw=40
    slot.bar.root.Position=UDim2.fromOffset(s.x,r.barY);slot.bar.root.Size=UDim2.fromOffset(math.max(20,s.width-cw-6),G.bar)
    slot.count.Position=UDim2.fromOffset(s.x+s.width-cw,r.barY-7);slot.count.Size=UDim2.fromOffset(cw,20)
   end
  end
 end
 for index,line in ipairs(h.dividers)do
  local y=dividers[index]
  line.Visible=y~=nil and not hidden
  if y then line.Position=UDim2.fromOffset(G.checkX,y)end
 end
end
-- Small deck Goals rows (card 136: rows from 26). Three goals: 34 apart, one line each; two or fewer: 54 apart, two
-- lines each, so the words fit without the old arrow shorthand.
-- Beta 44 (ONBOARD-SIMPLIFY-BRIEF 3, Alive deckfeel): check 18, two or fewer 44 apart, the block centred in the card.
Screen.SmallGoals2=table.freeze({check=18,three=34,few=44,top=26,bottom=132})
function Screen.smallPitch(n,restyled)
 if not restyled then return if n<=2 then 54 else 34,26 end
 local G=Screen.SmallGoals2
 local pitch=if n<=2 then G.few else G.three
 local block=math.max(1,n)*pitch
 return pitch,G.top+math.max(0,math.floor((G.bottom-G.top-block)/2))
end
function Screen:pitchSmallGoals(n)
 local h=self.hud
 local restyled=require(script.Parent.DeckFeel).switch()
 local pitch,top=Screen.smallPitch(n,restyled)
 if restyled then
  if h.smallPitch==pitch and h.smallTop==top then return end
  h.smallPitch,h.smallTop=pitch,top
  for index,slot in ipairs(h.goals)do
   slot.row.Position=UDim2.fromOffset(0,top+(index-1)*pitch);slot.row.Size=UDim2.fromOffset(slot.row.Size.X.Offset,pitch-2)
   slot.text.Size=UDim2.fromOffset(slot.text.Size.X.Offset,pitch-6)
   if slot.check.root.Size.X.Offset~=Screen.SmallGoals2.check then
    slot.check.root:Destroy();slot.check=Kit.check(slot.row,Screen.SmallGoals2.check)
   end
   slot.check.root.Position=UDim2.fromOffset(8,math.floor((pitch-6-Screen.SmallGoals2.check)/2))
  end
  return
 end
 if h.smallPitch==pitch then return end
 h.smallPitch=pitch
 for index,slot in ipairs(h.goals)do
  slot.row.Position=UDim2.fromOffset(0,26+(index-1)*pitch);slot.row.Size=UDim2.fromOffset(slot.row.Size.X.Offset,pitch-2)
  slot.text.Size=UDim2.fromOffset(slot.text.Size.X.Offset,pitch-6)
  slot.check.root.Position=UDim2.fromOffset(8,math.floor((pitch-6-20)/2))
 end
end
local controlRows={
 Gamepad={{"◀▶","Aim"},{"A","Drop"},{"B","Items"},{"MENU","Pocket menu"}},
 Keyboard={{"← →","Aim"},{"Space","Drop"},{"B","Items"},{"M","Pocket menu"}},
 Touch={{"Drag","Drag to aim"},{"A","A or release to drop"},{"MENU","Pocket menu"},{"←","Back arrow leaves"}},
}
-- A Next / Then slot shows `tier` with its current face (stepNext animates it).
local function eggPaint(slot,tier)
 slot.tier=math.clamp(tier or 1,1,#Config.Tiers)
 slot.preview.set(BallThemes.current,slot.tier,slot.expr,slot.dx,slot.star)
 slot.ball:SetAttribute("AccessibleLabel",BallThemes.spoken(slot.tier))
end
-- Per frame from the renderer: Next / Then faces blink, worry and shiver like the
-- board's balls (BallFaces.preview, 10 ticks a second). Slot 1 is the held ball
-- (same phase as the board's held ball), 2 and 3 are Then. Stars mirror the
-- power-up flags R2 publishes (NextPowerUp, PreviewPowerUp1, PreviewPowerUp2).
local starAttributes={"NextPowerUp","PreviewPowerUp1","PreviewPowerUp2"}
function Screen:stepNext(now,mood,themeId,board)
 local h=self.hud;if not h or not h.next or not self.visible then return 0 end
 if self.feel then self.feel:stepNext(now)end
 local tick=math.floor(now/BallFaces.Tick)
 if self.nextTick==tick and self.nextTheme==themeId then return 0 end
 self.nextTick,self.nextTheme=tick,themeId
 local writes=0
 for index,slot in ipairs(h.next)do
  slot.expr,slot.dx=BallFaces.preview(index-1,now,mood)
  slot.star=board~=nil and board:GetAttribute(starAttributes[index])==true
  writes+=slot.preview.set(themeId or BallThemes.current,slot.tier or 1,slot.expr,slot.dx,slot.star)
 end
 return writes
end
-- data: score,best,chain,goals{text,short,done,progress,target},status,daily{title,progress,target},
-- next{t1,t2,t3},eggsLeft,budget,difficulty,multiplier,winPays,input("Gamepad"|"Keyboard"|"Touch")
function Screen:bindQuestTarget()
 local h=self.hud
 local host=h and(h.handle or h.quests)
 if not host or host:FindFirstChild("OpenQuestLog")then return end
 local hit=Kit.node("TextButton",host,{Name="OpenQuestLog",Text="",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=host.ZIndex+20,Selectable=true,AutoButtonColor=false})
 hit:SetAttribute("AccessibleLabel",UICopy.get("hub.quests.title"))
 hit.Activated:Connect(function()if not self:menuActive()and self.callbacks.quests then self.callbacks.quests()end end)
end
-- Deck v2 learn 2 (DeckLearn, Fable DECK-V2-LEARN 2): one gold line under the goals (14 Medium; 13 when a translation
-- runs long, then truncated) on a save's first aim round on Easy. Callers draw it only where it fits under the rows,
-- never over another card; nil text hides it.
Screen.LearnGold=Color3.fromHex("#FFD86B")
local LEARN_FONT=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.Medium)
function Screen:learnLine(parent,text,x,y,w,lineH)
 local h=self.hud
 local label=h.learnLine
 if text==nil or parent==nil then if label then label.Visible=false end;return end
 if not label or label.Parent~=parent then
  if label then label:Destroy()end
  label=Instance.new("TextLabel");label.Name="LearnLine";label.BackgroundTransparency=1;label.BorderSizePixel=0
  label.FontFace=LEARN_FONT;label.TextColor3=Screen.LearnGold;label.TextXAlignment=Enum.TextXAlignment.Left
  label.TextYAlignment=Enum.TextYAlignment.Center;label.TextTruncate=Enum.TextTruncate.AtEnd;label.ZIndex=parent.ZIndex+3
  label.Parent=parent;h.learnLine=label
 end
 label.Text=text
 label.TextSize=if Kit.measure(text,"BodyMedium",14).X>w then 13 else 14
 label.Position=UDim2.fromOffset(x,y);label.Size=UDim2.fromOffset(w,lineH);label.Visible=true
end
function Screen:setHud(data)
 self:bindQuestTarget()
 local h=self.hud;if not h.score then return end
 if h.phone then return self:setCompactHud(data)end
 local compact=self.geometry and self.geometry.compact
 if data.over then self:flushBank()end -- deck feel 2: the round's end snaps the bank
 h.score.Text=tostring(data.score or 0);rollScore(h.score,data.score,plain,self,data.chain)
 if h.best then
  h.best.Text=data.bestText or("BEST "..tostring(data.best or 0))
  local gold=data.bestText~=nil and data.bestText==require(game:GetService("ReplicatedStorage").Shared.UICopy).get("deck.best.chipNew")
  if h.bestGold~=gold then h.bestGold=gold;if gold then h.best.TextColor3=Color3.fromHex("#FFD86B")else Kit.paint(h.best,"TextColor3","text")end end
 end
 h.chain.Text="×"..tostring(data.chain or 0);h.chainBar.set(math.min(5,data.chain or 0));self:paintChain(data.chain)
 local goals=data.goals or {}
 local status=data.message
 h.status.Visible=status~=nil and status~=""
 if h.status.Visible then h.status.Text=status end
 -- Beta 34 QA: the Small deck's rows get two lines each when there are two goals (54 apart in its 136 card).
 if compact then self:pitchSmallGoals(#goals)end
 local done=0
 if h.goals2 and not compact then
  -- beta 44 note 7 (Alive deckfeel): the restyled Goals card
  for _,goal in ipairs(goals)do if goal.done then done+=1 end end
  self:paintGoals2(goals,h.status.Visible)
  -- deck v2 learn 2: the line 8 under the rows, only while it stays inside the card's block
  local G=Screen.GoalRows2
  local ly=(h.goals2Bottom or G.bottom)+8
  local fits=not h.status.Visible and ly+20<=G.bottom+10
  self:learnLine(h.goals2Frame,if fits then data.learnLine else nil,G.checkX,ly,(h.goalCol or 200)-2*G.checkX,20)
 else
  self:learnLine(nil,nil)
 end
 for index,slot in ipairs(if h.goals2 and not compact then {}else h.goals)do
  local goal=goals[index]
  slot.row.Visible=goal~=nil and not h.status.Visible
  if goal then
   if goal.done then done+=1 end
   slot.check.set(goal.done)
   -- Beta 34 QA: the longest word line that fits the row (two lines on the Regular card).
   local size=slot.text.TextSize
   local lines=if compact then GoalWords.linesIn(slot.text.Size.Y.Offset,size,Kit.LineHeight)else 2
   local width=if compact then slot.text.Size.X.Offset else h.goalWidth-4
   slot.text.RichText=true;slot.text.Text=Screen.evenCircles(Screen.goalLine(goal,lines,width,size,measureBody),size);Kit.localizeRich(slot.text)
   slot.text.TextColor3=if goal.done then Kit.Color.soft else Kit.Color.text
   if slot.bar then slot.bar.set(if goal.done then 1 else goal.progress or 0,if goal.done then 1 else math.max(1,goal.target or 1),false,true)end
   -- A ticked goal says so: "Done!" in green where the count was.
   if slot.count then
    slot.count.Text=if goal.done then UICopy.get("deck.goal.done")else string.format("%d/%d",goal.progress or 0,goal.target or 1)
    slot.count.AutoLocalize=goal.done==true
    slot.count.TextColor3=if goal.done then Kit.Color.good else Kit.Color.soft
   end
  end
  self:popGoal(index,goal,slot.count or slot.text)
 end
 if not compact and h.goalWidth and not h.goals2 then self:placeGoalRows()end
 h.goalsCount.Text=if #goals>0 and not h.status.Visible then string.format("%d/%d",done,#goals)else ""
 if compact then h.goalsEyebrow.Text=if #goals>0 and not h.status.Visible then string.format("GOALS %d/%d",done,#goals)else "GOALS";h.goalsCount.Text=""end
 -- Status lines ("Falling", "Settling", save waits) replace the Goals label row.
 local statusOn=data.statusLabel~=nil and data.statusLabel~=""
 if statusOn then h.goalsEyebrow.Text=string.upper(data.statusLabel);h.goalsCount.Text=""
 elseif not compact then h.goalsEyebrow.Text="GOALS"end
 Screen.paintEyebrow(h,statusOn,Screen.HudTint)
 if h.daily then
  for index,slot in ipairs(h.daily)do
   local q=data.daily and data.daily[index]
   slot.name.Visible,slot.count.Visible,slot.bar.root.Visible=q~=nil,q~=nil,q~=nil
   if q then slot.name.RichText=true;slot.name.Text=Screen.evenCircles(BallThemes.questText(q.title,slot.name.TextSize),slot.name.TextSize);slot.count.Text=string.format("%d/%d",math.min(q.progress,q.target),q.target);slot.bar.set(q.progress,q.target,q.done,true)end;Kit.localizeRich(slot.name)
  end
 end
 for index,slot in ipairs(h.next)do eggPaint(slot,data.next and data.next[index])end
 h.eggs.Text=tostring(data.eggsLeft or 0);h.budget.Text="/"..tostring(data.budget or 24)
 local digits=game:GetService("TextService"):GetTextSize(h.eggs.Text,h.eggs.TextSize,Enum.Font.RobotoMono,Vector2.new(500,80)).X
 h.budget.Position=UDim2.fromOffset(h.eggs.Position.X.Offset+digits+6,h.budget.Position.Y.Offset)
 h.eggBar.set(data.eggsLeft or 0,data.budget or 24,false,true)
 local level=({Easy=1,Medium=2,Hard=3})[data.difficulty or "Medium"]or 2
 local tone=if level==1 then Kit.Color.good elseif level==3 then Kit.Color.danger else Kit.Color.stars
 for index,bar in ipairs(h.diffBars)do bar.BackgroundColor3=tone;bar.BackgroundTransparency=if index<=level then 0 else .75 end
 h.diffName.Text=data.difficulty or "Medium";h.diffChip.set("★ "..(data.multiplier or "×1"),if compact then "gold"else Screen.ChipKind)
 if h.ladder then h.ladder:set(data.ladder)end
 h.pays.Text=data.winPays or "6–8"
 if h.controls then
  local rows=Screen.levelHintRows(controlRows[data.input or "Keyboard"]or controlRows.Keyboard,data.levelHint)
  local key=(data.input or "Keyboard")..(if data.levelHint then ":level"else "")
  if self.controlsKey~=key then
   self.controlsKey=key
   for index,slot in ipairs(h.controls)do
    slot.holder:ClearAllChildren()
    local row=rows[index]
    slot.text.Text=row and row[2]or ""
    if row then Kit.glyph(slot.holder,row[1],false,22,true)end
   end
  end
 end
 if self.feel then self.feel:paint(data)end
end
-- DECK-FEEL-BRIEF 6: "▲▼ Level" leads the hints while the Difficulty card is the control (keyboard and gamepad).
function Screen.levelHintRows(rows,on)
 if not on then return rows end
 local out={{"▲▼",UICopy.get("deck.level.hint")}}
 for _,row in ipairs(rows)do table.insert(out,row)end
 return out
end

-- Compact HUD paint: same data contract as setHud. Goals may carry
-- icon={kind,tier,plus,zone} for the narrow icon rows.
local compactRows={
 Gamepad={{"◀▶","Aim"},{"A","Drop"},{"B","Items"}},
 Keyboard={{"← →","Aim"},{"Space","Drop"},{"B","Items"}},
 -- Touch: B carries its own caption under A (Items in rounds, Back in menus), so no row.
 Touch={{"Drag","Aim"},{"A","Drop"}},
}
Screen.compactControlRows=compactRows
local zoneThird={left=0,center=1,right=2}
-- A phone goal label: the longest word line (GoalWords) that fits it, wrapped over two lines where the row has them.
local function fitGoalLabel(label,goal)
 local size=label.TextSize
 local lines=GoalWords.linesIn(label.Size.Y.Offset,size,Kit.LineHeight)
 label.TextWrapped=lines>1
 label.RichText=true
 label.Text=Screen.evenCircles(Screen.goalLine(goal,lines,label.Size.X.Offset,size,measureBody),size);Kit.localizeRich(label)
end
local function paintIconGoal(slot,goal)
 -- v933 QA: a word label when the goal has one. Beta 34 QA: always words now (no arrow and caps zone shorthand).
 local worded=slot.label~=nil and(type(goal.words)=="table"or(type(goal.tiny)=="string"and goal.tiny~=""))
 if slot.label then
  slot.label.Visible=worded
  if worded then fitGoalLabel(slot.label,if goal.words then goal else {words={goal.tiny}})end
 end
 if worded then
  slot.egg.ball.Visible=false;slot.glyph.Visible=false;slot.plus.Visible=false;slot.zone.root.Visible=false
  slot.row:SetAttribute("AccessibleLabel",goal.spoken or BallThemes.strip(goal.text or goal.short or ""))
  return
 end
 local icon=goal.icon or {}
 local kind=icon.kind or "merge"
 local tier=math.clamp(icon.tier or 1,1,#Config.Tiers)
 local isMerge=kind=="merge"
 slot.egg.ball.Visible=isMerge;slot.glyph.Visible=not isMerge
 if isMerge then dotPaint(slot.egg,tier)
 else
  slot.glyph.ImageRectOffset=Assets.Icon[if kind=="chain"then "chain"else "egg"]or Vector2.zero
 end
 slot.plus.Visible=isMerge and icon.plus==true
 local third=zoneThird[icon.zone or "any"]
 slot.zone.root.Visible=third~=nil
 if third then
  slot.zone.root.Position=UDim2.fromOffset(if slot.plus.Visible then 42 else 34,slot.zone.root.Position.Y.Offset)
  slot.zone.lit.Position=UDim2.fromOffset(1.5+third*5,1.5)
 end
 slot.row:SetAttribute("AccessibleLabel",goal.spoken or BallThemes.strip(goal.text or goal.short or ""))
end
-- Deck network S2b: the score and chain alone, for a merge played on the snapshot clock
-- (the rest of the HUD did not change). Same text as setHud / setCompactHud write.
function Screen:setScore(score,chain)
 local h=self.hud;if not h or not h.score then return false end
 if h.phone then
  h.score.Text=commas(score);rollScore(h.score,score,commas,self,chain)
  if h.chain then h.chain.Text=(if h.chainInGoals and h.layout~="narrow"then "CHAIN ×"else "×")..tostring(chain or 0)end
 else
  h.score.Text=tostring(score or 0);rollScore(h.score,score,plain,self,chain)
  h.chain.Text="×"..tostring(chain or 0);h.chainBar.set(math.min(5,chain or 0))
 end
 self:paintChain(chain)
 if self.feel then self.feel:score(score,chain)end
 return true
end
-- Beta 34 QA: phone Goals rows are built for three goals one line each (goalPitch apart). With one or two goals the
-- same card height (24 + 3 x goalPitch + 6) gives each row half a pitch more, room for two lines of words.
function Screen.compactGoalPitch(p,n,room)
 if n>=1 and n<=2 and 24+3*p+6<=room then return math.floor(3*p/2)end
 return p
end
function Screen:pitchCompactGoals(n)
 local h=self.hud;local g=h.geometry
 local p=h.goalPitch
 local pitch=Screen.compactGoalPitch(p,n,g.goals and g.goals.h or 0)
 if h.rowPitch==pitch then return pitch end
 h.rowPitch=pitch
 for index,slot in ipairs(h.goals)do
  slot.row.Position=UDim2.fromOffset(0,24+(index-1)*pitch);slot.row.Size=UDim2.fromOffset(slot.row.Size.X.Offset,pitch)
  local function middle(node,size)if node then node.Position=UDim2.fromOffset(node.Position.X.Offset,math.floor((pitch-size)/2))end end
  middle(slot.check and slot.check.root,20)
  if slot.icon then
   middle(slot.egg.ball,22);middle(slot.glyph,20);middle(slot.zone.root,12)
   slot.plus.Position=UDim2.fromOffset(slot.plus.Position.X.Offset,math.floor(pitch/2)-12)
   slot.label.Size=UDim2.fromOffset(slot.label.Size.X.Offset,pitch)
  else
   slot.text.Size=UDim2.fromOffset(slot.text.Size.X.Offset,pitch)
  end
  slot.count.Size=UDim2.fromOffset(slot.count.Size.X.Offset,pitch)
 end
 return pitch
end
-- Fable PHONE-READABILITY F6: the phone HUD's goal counts, chain and quest count at 15 white (were 13 soft, ~11 on screen).
function Screen:setCompactHud(data)
 local h=self.hud;local g=h.geometry
 if data.over then self:flushBank()end -- deck feel 2: the round's end snaps the bank
 h.score.Text=commas(data.score);rollScore(h.score,data.score,commas,self,data.chain)
 if h.chain then h.chain.Text=(if h.chainInGoals and h.layout~="narrow"then "CHAIN ×"else "×")..tostring(data.chain or 0);self:paintChain(data.chain)end
 local goals=data.goals or {}
 local status=data.message
 h.status.Visible=status~=nil and status~=""
 if h.status.Visible then h.status.Text=status end
 local rowPitch=self:pitchCompactGoals(#goals)
 local done=0
 for index,slot in ipairs(h.goals)do
  local goal=goals[index]
  slot.row.Visible=goal~=nil and not h.status.Visible
  if goal then
   if goal.done then done+=1 end
   local count=if goal.done then string.format("%d/%d",goal.target or 1,goal.target or 1)else string.format("%d/%d",goal.progress or 0,goal.target or 1)
   if slot.icon then
    paintIconGoal(slot,goal)
    -- Done: the check takes the count's place and the row dims.
    slot.check.root.Visible=goal.done==true;slot.check.set(true)
    slot.count.Visible=not goal.done;slot.count.Text=count
    slot.egg.circle.BackgroundTransparency=if goal.done then .45 else 0
    if slot.label then slot.label.TextColor3=if goal.done then Kit.Color.soft else Kit.Color.text end
   else
    slot.check.set(goal.done)
    fitGoalLabel(slot.text,goal)
    slot.text.TextColor3=if goal.done then Kit.Color.soft else Kit.Color.text
    slot.count.Text=if goal.done then UICopy.get("deck.goal.done")else count
    slot.count.AutoLocalize=goal.done==true
    slot.count.TextColor3=if goal.done then Kit.Color.good else Kit.Color.text
   end
  end
  self:popGoal(index,goal,if goal and slot.icon and goal.done then slot.check.root else slot.count)
 end
 h.goalsCount.Text=""
 local statusOn=data.statusLabel~=nil and data.statusLabel~=""
 if statusOn then h.goalsEyebrow.Text=string.upper(data.statusLabel)
 else h.goalsEyebrow.Text=if #goals>0 and not h.status.Visible then string.format("GOALS %d/%d",done,#goals)else "GOALS"end
 Screen.paintEyebrow(h,statusOn,h.tint)
 -- Deck v2 learn 2: one more row for the aim line, only when the card still fits its rect (else the callout alone)
 local learn=if data.welcome or h.status.Visible or h.calm or #goals==0 then nil else data.learnLine
 if learn and 24+(#goals+1)*rowPitch+6>(g.goals and g.goals.h or 0)then learn=nil end
 self:learnLine(h.goalsCard,learn,10,24+#goals*rowPitch,h.goalsCard.Size.X.Offset-20,rowPitch)
 -- Card height follows the goal count (a status message gets two rows, three in a narrow column).
 local n=if data.welcome then 3 elseif h.status.Visible then(if h.layout=="narrow"then 3 else 2)else math.max(1,#goals)+(if learn then 1 else 0)
 local cardH=24+n*(if data.welcome or h.status.Visible then h.goalPitch else rowPitch)+6
 -- G2 (CalmFirstDeck): the calm Welcome screen owns the coach card's size; restoring it clears h.cardH.
 if h.cardH~=cardH and not h.calm then
  h.cardH=cardH
  h.goalsCard.Size=UDim2.fromOffset(h.goalsCard.Size.X.Offset,cardH)
  h.status.Size=UDim2.fromOffset(h.status.Size.X.Offset,n*h.goalPitch)
 end
 -- Daily quests card rows, the handle count and the ready dot.
 local daily=data.daily or {}
 local claimed,ready=0,false
 for index=1,#daily do
  local q=daily[index]
  if q.done then claimed+=1 end
  if q.ready then ready=true end
 end
 for index,slot in ipairs(h.daily)do
  local q=daily[index]
  slot.name.Visible,slot.count.Visible,slot.bar.root.Visible=q~=nil,q~=nil,q~=nil
  if q then
   slot.name.RichText=true;slot.name.Text=Screen.evenCircles(BallThemes.questText(q.title,slot.name.TextSize),slot.name.TextSize);slot.count.Text=string.format("%d/%d",math.min(q.progress,q.target),q.target);Kit.localizeRich(slot.name)
   slot.count.TextColor3=if q.done then Kit.Color.stars else Kit.Color.soft
   slot.bar.set(q.progress,q.target,q.done,true)
  end
 end
 if h.questCount then h.questCount.Text=string.format("%d/%d",claimed,#daily)end
 h.questDot.Visible=ready
 for index,slot in ipairs(h.next)do eggPaint(slot,data.next and data.next[index])end
 h.eggs.Text=tostring(data.eggsLeft or 0)
 if h.budget then
  h.budget.Text="/"..tostring(data.budget or 24)
  if not h.eggsRow then
   local digits=game:GetService("TextService"):GetTextSize(h.eggs.Text,18,Enum.Font.RobotoMono,Vector2.new(500,80)).X
   h.budget.Position=UDim2.fromOffset(10+digits+4,24)
  else
   local bw=game:GetService("TextService"):GetTextSize(h.budget.Text,13,Enum.Font.RobotoMono,Vector2.new(500,80)).X
   local x=h.budget.Position.X.Offset+h.budget.Size.X.Offset-bw-2
   h.eggs.Position=UDim2.fromOffset(x-h.eggs.Size.X.Offset,h.eggs.Position.Y.Offset)
  end
 end
 local level=({Easy=1,Medium=2,Hard=3})[data.difficulty or "Medium"]or 2
 local tone=if level==1 then Kit.Color.good elseif level==3 then Kit.Color.danger else Kit.Color.stars
 for index,bar in ipairs(h.diffBars)do bar.BackgroundColor3=tone;bar.BackgroundTransparency=if index<=level then 0 else .75 end
 h.diffName.Text=data.difficulty or "Medium"
 if h.diffChip then h.diffChip.set("★ "..(data.multiplier or "×1"),Screen.ChipKind);h.diffChip.label.TextSize=12 end
 if h.ladder then h.ladder:set(data.ladder)end
 h.pays.Text=data.winPays or "6–8"
 if h.controls then
  local key=(data.input or "Keyboard")..(if data.levelHint then ":level"else "")
  if self.controlsKey~=key then
   self.controlsKey=key
   local rows=Screen.levelHintRows(compactRows[data.input or "Keyboard"]or compactRows.Keyboard,data.levelHint)
   local shown=math.min(#h.controls,#rows)
   local cr=g.controls;local ch=30+shown*28
   h.controlsCard.Position=UDim2.fromOffset(cr.x,cr.y+cr.h-ch);h.controlsCard.Size=UDim2.fromOffset(cr.w,ch)
   for index,slot in ipairs(h.controls)do
    slot.holder:ClearAllChildren()
    local row=if index<=shown then rows[index]else nil
    slot.text.Text=row and row[2]or ""
    slot.holder.Visible=row~=nil
    if row then
     if row[1]=="Drag"then
      local chip=Kit.frame(slot.holder,"DragChip","well",UDim2.fromOffset(0,1),UDim2.fromOffset(38,20),999);Kit.stroke(chip)
      local arrow=Kit.text(chip,"Strong","↔","soft",{Size=UDim2.fromScale(1,1),TextXAlignment=Enum.TextXAlignment.Center,TextSize=14})
      local _=arrow
     else
      -- The deck's own hint caps (T8): A is the mint cap, B / MENU grey caps.
      Kit.glyph(slot.holder,row[1],false,24,true)
     end
    end
   end
   -- A wide glyph (Space, Bksp) pushes its label right.
   for _,slot in ipairs(h.controls)do
    local glyph=slot.holder:FindFirstChild("Glyph")
    local w=if glyph then glyph.Size.X.Offset else 38
    slot.text.Position=UDim2.fromOffset(math.max(60,12+w+8),slot.text.Position.Y.Offset)
    slot.text.Size=UDim2.fromOffset(cr.w-slot.text.Position.X.Offset-8,28)
   end
  end
 end
 if self.feel then self.feel:paint(data)end
end
-- Welcome borrows existing passive HUD wells; field geometry and all play hit
-- targets remain owned by the unchanged layout. Rebuilds retain cue/input state.
function Screen:setWelcome(snapshot,dependencies)
 local h=self.hud
 if not h or not h.welcomeMeter or not h.welcomeCoach then return end
 if self.welcomeHud~=h then
  local checkpoint=self.welcomeView and self.welcomeView:checkpoint()
  if self.welcomeView then self.welcomeView:destroy()end
  if self.welcomeGesture then self.welcomeGesture:Destroy()end
  self.welcomeGesture=Kit.frame(self.options.overlayParent or self.options.parent,"WelcomeGestureWell",nil,UDim2.new(),UDim2.fromOffset(1,44),40)
  self.welcomeGesture.Active=false;self.welcomeGesture.Selectable=false
  local meter=Kit.frame(h.welcomeMeter,"WelcomeMeterWell",nil,UDim2.new(),UDim2.fromScale(1,1),30)
  local skip=Kit.frame(h.welcomeCoach,"WelcomeSkipWell",nil,UDim2.fromOffset(0,0),UDim2.fromOffset(0,0),30)
  meter.Active,skip.Active=false,false
  -- Kit.frame's last argument is the corner radius, so the well sat at the default ZIndex under the Welcome
  -- instruction cover (ZIndex 29) and the 120 s Skip tutorial failsafe never showed (beta 53 Studio check).
  skip.ZIndex=31
  local d=table.clone(dependencies);d.scale=function()return self.contentScale.Scale end
  self.welcomeView=require(script.Parent.WelcomePresentation).new({meter=meter,gesture=self.welcomeGesture,skip=skip},d)
  self.welcomeView:restore(checkpoint);self.welcomeHud=h
  self.welcomeMeterHost,self.welcomeSkipHost=meter,skip
  h.welcomeStatusSize=h.status.Size;h.welcomeStatusAlignment=h.status.TextYAlignment
 end
 -- Beta (44) note 4: the welcome egg keeps the Welcome layout (and the calm deck) up until it has gone (Calm.held).
 local eggUp=self.welcomeView~=nil and self.welcomeView:eggShown()
 local wanted=Calm.held(snapshot.phase=="Welcome"and(snapshot.owned or 0)==0,true,eggUp)
 -- G2 (CalmFirstDeck): applied and restored only on a change, per HUD instance (a rebuilt HUD starts clean),
 -- before the coach card's size is read below.
 local calm=Calm.held(Calm.wanted(snapshot,FeatureFlags),h.calm~=nil,eggUp)
 if calm and not h.calm then self:applyCalm(h)elseif not calm and h.calm then self:restoreCalm(h)end
 for _,child in ipairs(h.welcomeMeter:GetChildren())do
  if child:IsA("GuiObject")and child~=self.welcomeMeterHost then
   if wanted then
    if child:GetAttribute("WelcomeWasVisible")==nil then child:SetAttribute("WelcomeWasVisible",child.Visible)end
    child.Visible=false
   elseif child:GetAttribute("WelcomeWasVisible")~=nil then
    child.Visible=child:GetAttribute("WelcomeWasVisible");child:SetAttribute("WelcomeWasVisible",nil)
   end
  end
 end
 local coach=h.welcomeCoach;local ch=coach.Size.Y.Offset;local cw=coach.Size.X.Offset
 -- Header + one readable instruction above a full-size Skip. No reflow outside
 -- the existing coach card; insufficient space becomes an explicit capture gate.
 local statusBottom=h.status.Position.Y.Offset+math.max(h.status.TextSize+4,20)
 local available=ch-statusBottom-8
 local scale=math.max(.01,self.contentScale.Scale)
 local hitH=math.ceil(48/scale);local hitW=math.ceil(72/scale);local gap=math.ceil(4/scale)
 -- beta 53 (Spencer): no Skip tutorial in the Welcome round; its well takes no room, so the instruction gets the card
 local showSkip=require(script.Parent.WelcomePresentation).ShowSkip==true
 if not showSkip then hitH=0 end
 local fits=not showSkip or(cw-16>=hitW and available>=hitH)
 self.welcomeSkipHost.Position=UDim2.fromOffset(8,ch-hitH-gap)
 self.welcomeSkipHost.Size=UDim2.fromOffset(if fits and showSkip then cw-16 else 0,if fits then hitH else 0)
 self.welcomeSkipHost:SetAttribute("LayoutBlocked",wanted and not fits)
 if wanted then
  h.status.Size=UDim2.fromOffset(cw-20,math.max(0,ch-hitH-gap-h.status.Position.Y.Offset-gap))
  h.status.TextYAlignment=Enum.TextYAlignment.Top
 elseif h.welcomeStatusSize then
  h.status.Size=h.welcomeStatusSize;h.status.TextYAlignment=h.welcomeStatusAlignment
 end
 local g=self.geometry
 if g and g.board then
  self.welcomeGesture.Position=UDim2.fromOffset(g.board.x,g.board.y+g.board.h*.72)
  self.welcomeGesture.Size=UDim2.fromOffset(g.board.w,44)
 end
 self.welcomeGesture.Visible=self.visible==true
 return self.welcomeView:update(snapshot)
end
-- G2 (CalmFirstDeck, DeckCalm): hide the panels a Welcome round does not need and give their room to the coach card
-- and the egg. Every changed property is saved on this HUD (h.calm) and put back by restoreCalm; nothing here
-- touches the board, its geometry or the play hit areas (the hidden quest card's open button rests with it).
local CalmNames={"Score","Chain","Goals","DailyQuests","QuestHandle","Next","EggsLeft","Difficulty","WinPays","Controls"}
function Screen:applyCalm(h)
 local host=self.hudRoot;if not host or h.calm then return end
 local saved={}
 local function keep(object,property)
  if not object then return end
  saved[object]=saved[object]or {}
  if saved[object][property]==nil then saved[object][property]=object[property]end
 end
 local function hide(object)if object then keep(object,"Visible");object.Visible=false end end
 local cards,rects={},{}
 for _,name in ipairs(CalmNames)do
  local c=host:FindFirstChild(name)
  if c and c:IsA("GuiObject")then
   cards[name]=c
   rects[name]={x=c.Position.X.Offset,y=c.Position.Y.Offset,w=c.Size.X.Offset,h=c.Size.Y.Offset}
  end
 end
 local layout=if h.phone then h.layout elseif self.geometry and self.geometry.compact then "small"else "regular"
 local plan=Calm.plan(layout,rects)
 for _,name in ipairs(plan.hide)do hide(cards[name])end
 -- A chain counter in the Goals header, the THEN balls and their THEN label (with its tab).
 if h.chainInGoals then hide(h.chain)end
 hide(h.questOpen)
 for index=2,#(h.next or {})do hide(h.next[index].ball)end
 if h.thenLabel then hide(h.thenLabel);hide(Kit.hudTabOf(h.thenLabel))end
 local function place(object,r)
  if not object or not r then return end
  keep(object,"Position");keep(object,"Size")
  object.Position=UDim2.fromOffset(r.x,r.y);object.Size=UDim2.fromOffset(r.w,r.h)
 end
 place(cards.Goals,plan.coach);place(cards.EggsLeft,plan.egg);place(cards.Next,plan.next)
 -- The First Hatch: the shorter NEXT card shows its one ball at the right, centred, inside the card.
 local ball=plan.next and h.next and h.next[1]and h.next[1].ball
 if ball then
  -- Beta 42 note 10 (C10): save the ball's true rest, not a bobbed frame, and move the feel's bob base with it (its
  -- stepNext wrote the HUD-build rest back every frame, under the cut card's foot).
  local rest=self.feel and self.feel.nextBase and self.feel.nextBase[1]
  if rest then ball.Position=rest end
  keep(ball,"Position");keep(ball,"Size")
  local side=math.min(ball.Size.X.Offset,plan.next.h-16)
  ball.Size=UDim2.fromOffset(side,side)
  ball.Position=UDim2.fromOffset(plan.next.w-side-14,math.floor((plan.next.h-side)/2))
  if self.feel then self.feel:rebase(1,ball.Position)end
 end
 if h.status then keep(h.status,"TextSize");h.status.TextSize=Calm.textSize(h.phone==true)end
 h.calm={saved=saved}
end
function Screen:restoreCalm(h)
 local calm=h.calm;if not calm then return end
 h.calm=nil
 for object,props in pairs(calm.saved)do
  if object.Parent then for property,value in pairs(props)do object[property]=value end end
 end
 -- C10: NEXT's first ball bobs about its own rest again.
 local ball=h.next and h.next[1]and h.next[1].ball
 local was=ball and calm.saved[ball]and calm.saved[ball].Position
 if was and self.feel then self.feel:rebase(1,was)end
 -- The compact HUD re-applies the coach card's own height on its next paint.
 h.cardH=nil
end
-- Teach more (TEACH-MORE-BRIEF 1, ARCH-REVIEW-TEACH 7; DeckTour): the first field round's tour dims the HUD cards it is
-- not pointing at, on the calm path's own card list. Nothing on a card changes: each gets one inactive veil child (its
-- corner, 40% ink), shown or hidden, so the calm path, the feel pass's NEXT base and the HUD's own paint are untouched.
-- lit = {[card name] = true} or nil (no veil anywhere). A rebuilt HUD starts clean.
Screen.TeachVeil=.6
function Screen:teachDim(lit)
 local host=self.hudRoot;if not host then return end
 for _,name in ipairs(CalmNames)do
  local c=host:FindFirstChild(name)
  if c and c:IsA("GuiObject")then
   local veil=c:FindFirstChild("TeachVeil")
   local want=lit~=nil and not lit[name]
   if want and not veil then
    veil=Kit.node("Frame",c,{Name="TeachVeil",BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=Screen.TeachVeil,BorderSizePixel=0,
     Size=UDim2.fromScale(1,1),ZIndex=c.ZIndex+40,Active=false,Selectable=false})
    local corner=c:FindFirstChildOfClass("UICorner")
    Kit.node("UICorner",veil,{CornerRadius=corner and corner.CornerRadius or UDim.new(0,10)})
   end
   if veil then veil.Visible=want end
  end
 end
end
function Screen:stepWelcome(dt)if self.welcomeView then self.welcomeView:step(dt)end end
function Screen:welcomeInput()if self.welcomeView then self.welcomeView:input()end end
function Screen:welcomeResult(pending)if self.welcomeView then self.welcomeView:setSkipPending(pending)end end
function Screen:destroyWelcome()
 if self.welcomeView then self.welcomeView:destroy();self.welcomeView=nil end
 if self.welcomeGesture then self.welcomeGesture:Destroy();self.welcomeGesture=nil end
end
return Screen
