-- The item reveal stage's layout (HatchItemStage.geometry; GiftStage and HueItemReveal open that stage). Pure: no
-- engine, spec-checked offline (scripts/StageKeys.spec.lua) and in Studio (HatchItemStage.spec).
-- Landscape is drawn on the 844 x 390 phone design and scaled to fit (PC: centred in a band, at most 1.35x); portrait
-- stacks the well on top. Rects are {x, y, w, h} in stage px, whole pixels.
-- Beta (58) look (artifacts/qa-2026-11-29-beta57/LOOK-BETA58.md section 2; Spencer: the reveal keys sat "way too close
-- to the bottom" on a phone):
--   * o.free (no Hatch another, pity tray or odds tray: the gift reveals): landscape well 24, 24, 380, 310; the keys
--     48 high at y 286, their bottoms level with the well's, under the text column (Later 420-616, the primary
--     626-820); one key alone (L.single) is 240 wide at x 420. Portrait: the keys 16 under the text block.
--   * Reveal card (artifacts/qa-2026-11-29-beta58/LOOK-REVEAL.md; Spencer: "fill the space and make the desc font bigger /
--     more fun"): a free stage that is not quietText (o.card ~= false) puts its words on a cream card (L.card: 420, 24,
--     400, 250, its sides the Later key's left and the primary key's right (beta 59 note a); its top level with the
--     well's, its foot 12 x scale above the keys; portrait 16, 370, 358 wide, the keys 16 under it): the stage's close
--     inside its top-right corner (L.cardClose, beta 59 note b), the NEW! sticker left of it (L.newBadge, 48 square),
--     the rarity chip (L.sticker), the name (L.name), the description (L.line1, up to 3 lines) and the odds and egg
--     pills (L.line2). Odds-tray stages keep their rects (no card, the close in the screen's corner); their name is 40
--     and their description the Fun role's 18.
--   * every stage: the foot rule. Landscape keys end at least max(56 x scale, 24 + safe bottom) above the screen's
--     foot, portrait keys at least 32 + safe bottom; the side margins are 24 + safe. Stages with the odds tray keep
--     their layout and move their key row up by the rule (the tray and the well shrink to it).
local Layout={}
Layout.Design=table.freeze({landscape=table.freeze({w=844,h=390}),portrait=table.freeze({w=390,h=844})})
Layout.MaxScale=1.35
Layout.Foot=table.freeze({landscape=56,floor=24,portrait=32,side=24}) -- the foot rule (design px; floor and side: screen px)
Layout.KeyGap=16 -- portrait: the keys under the text block
Layout.TextGap=12 -- the description ends this far above the keys
Layout.MinKey=44

-- Pure: DeckKit.compactRule (a landscape phone), kept here so the layout runs without the engine.
function Layout.compact(W,H)return W>=H*1.2 and(H<500 or W<1000)end

local function rect(x,y,w,h)return {x=math.floor(x+.5),y=math.floor(y+.5),w=math.floor(w+.5),h=math.floor(h+.5)}end
local Keys={"again","pityTray","secondary","primary","single"}

-- Pure: the side and bottom safe insets the layout trusts. A real device's are a few percent of the screen (an iPhone
-- in landscape: 59 a side, 21 at the foot); one over Layout.InsetMax of its side is a misreading (beta 58 Studio check:
-- a stage slid down by its CoverShift read the slide, ~490 px, as its safe bottom) and counts as 0. -> l, r, b
Layout.InsetMax=.2
function Layout.insets(safe,W,H)
	safe=type(safe)=="table"and safe or {}
	local function trust(value,side)
		value=if type(value)=="number"and value==value then math.max(0,value)else 0
		return if value>side*Layout.InsetMax then 0 else value
	end
	return trust(safe.l,W),trust(safe.r,W),trust(safe.b,H)
end

-- Pure: the top inset the layout trusts (as insets(): one over InsetMax of the height is a misreading and counts as 0).
function Layout.insetTop(safe,H)
	local value=type(safe)=="table"and safe.t or 0
	value=if type(value)=="number"and value==value then math.max(0,value)else 0
	return if value>H*Layout.InsetMax then 0 else value
end
-- Pure: how much of the top to keep clear: the Roblox top bar (with the notification row in it) plus 6 px, or the safe
-- top when that is larger. bar = {height, maxX} or nil.
function Layout.topClear(safe,bar,H)
	local t=Layout.insetTop(safe,H or math.huge)
	if type(bar)=="table"and type(bar.height)=="number"and bar.height>0 then t=math.max(t,bar.height+6)end
	return t
end
-- Pure (QA v775 note 11; beta 61 row 16): the screen-corner close of a stage with no reveal card (the odds-tray stages:
-- the Names and Stat Egg reveals): the top-right corner, a thumb-safe inset in from the safe area. bar.maxX is where the
-- top bar's free space ends (GuiService.TopbarInset.Max.X): a phone's bar is free to the right edge, so the close sits
-- in the bar's row beside the Roblox buttons; where Roblox has buttons on the right too it drops just under the bar (4 px:
-- the words start 6 under it). Misread insets (over InsetMax of a side) count as 0, so it never drops to the foot.
-- -> x, y, size
Layout.Close=table.freeze({size=44,phone=table.freeze({x=24,y=16}),regular=table.freeze({x=32,y=28})})
function Layout.closeRect(W,H,phone,safe,bar)
	local size=Layout.Close.size
	local inset=if phone then Layout.Close.phone else Layout.Close.regular
	local _,sr=Layout.insets(safe,W,H)
	local x=W-sr-inset.x-size
	local y=Layout.insetTop(safe,H)+inset.y
	if type(bar)=="table"and type(bar.height)=="number"and type(bar.maxX)=="number"and bar.height>y and bar.maxX<x+size then y=bar.height+4 end
	x=math.clamp(x,0,math.max(0,W-size));y=math.clamp(y,0,math.max(0,H-size))
	return math.floor(x),math.floor(y),size
end

-- geometry(W, H, top?, o?) -> L. `top` (optional): rows kept clear at the top for Roblox's top bar and the notification
-- row (Spencer 2026-11-20); the layout uses the area below and every rect moves down by `top`. o = {free = bool,
-- safe = {l, t, r, b}, card = false (a free stage with no reveal card: the medals' quietText), close = false (no close:
-- the card's NEW! sticker takes its corner), again = true (beta (62) row 8: a carded stage with Hatch another in its key
-- row, L.againRow)}.
function Layout.geometry(W,H,top,o)
	o=o or {}
	top=math.max(0,math.floor(top or 0))
	if top>0 and H-top>=200 then
		local L=Layout.geometry(W,H-top,0,o)
		for _,r in pairs(L)do if type(r)=="table"and r.y and r.h then r.y+=top end end
		L.H=H;L.top=top
		return L
	end
	local sl,sr,sb=Layout.insets(o.safe,W,H)
	local free=o.free==true
	local card=free and o.card~=false
	-- Beta (62) row 8 (Spencer: "make the name piece hatch screen consistent with the other ones, the formatting is a bit
	-- different"): the Names and Snack reveals use the card too, and their Hatch another joins the key row under it
	-- (L.againRow; landscape: Hatch another 170, the secondary 105, the primary 105; portrait: its own row over the keys).
	local againRow=card and o.again==true
	local L={W=W,H=H,landscape=W>=H*1.15,phone=Layout.compact(W,H)or W<760,top=0,free=free,carded=card,closeInCard=o.close~=false,againRow=againRow}
	-- the design scales to the width less half the side insets (the camera island sits mid-edge: the well's rounded
	-- side may pass it; the keys keep 24 + safe by the side rule below). The whole insets made a phone's well a strip
	-- (Studio 733 x 391: 58% of the height); half keeps it over 60%.
	local Wa=math.max(200,W-(sl+sr)*.5)
	if L.landscape then
		local s=math.min(Wa/844,H/390,Layout.MaxScale);L.s=s
		local ox=math.floor((W-844*s)*.5+(sl-sr)*.25);local oy=math.floor((H-390*s)*.5)
		local function r(x,y,w,h)return rect(ox+x*s,oy+y*s,w*s,h*s)end
		L.wellCentre=r(232,20,380,346)
		L.wellSeat=if free then r(24,24,380,310)else r(24,20,380,292)
		L.again=r(24,322,182,48);L.pityTray=r(214,322,190,48)
		L.sticker=r(420,40,300,26);L.name=r(420,72,380,40);L.line1=r(420,114,380,20);L.line2=r(420,134,380,18)
		L.tray=r(420,156,400,156)
		if card then L.card=r(412,24,408,250)end
		if againRow then
			L.again=r(420,286,170,48);L.secondary=r(600,286,105,48);L.primary=r(715,286,105,48)
		elseif free then
			L.secondary=r(420,286,196,48);L.primary=r(626,286,194,48);L.single=r(420,286,240,48)
		else
			L.secondary=r(420,322,196,48);L.primary=r(626,322,194,48)
		end
		L.textX=L.name.x;L.textW=L.name.w
		-- a screen taller than the design's 844 x 390 (the scale set by its width) gives the spare height above to the
		-- well, never past 16 x scale from the top (Studio 733 x 391: the odds-tray well stays over 60% of the height)
		local grow=math.max(0,math.min(oy,L.wellSeat.y-math.floor(16*s)))
		L.wellSeat.y-=grow;L.wellSeat.h+=grow
	else
		local s=math.min(Wa/390,H/844,Layout.MaxScale);L.s=s
		local ox=math.floor((W-390*s)*.5+(sl-sr)*.25);local oy=math.floor((H-844*s)*.5)
		local function r(x,y,w,h)return rect(ox+x*s,oy+y*s,w*s,h*s)end
		L.wellCentre=r(16,120,358,340);L.wellSeat=r(16,60,358,300)
		L.sticker=r(16,374,300,26);L.name=r(16,404,358,40);L.line1=r(16,446,358,20);L.line2=r(16,466,358,18)
		L.tray=r(16,492,358,170)
		L.again=r(16,676,172,48);L.pityTray=r(196,676,178,48)
		if card then L.card=r(16,370,358,250)end
		if free then
			-- the text block: the effect or fun line, then the host line (line1 + 2 + line2 + 2 + line2 = 506)
			local y=506+Layout.KeyGap
			L.secondary=r(16,y,174,48);L.primary=r(200,y,174,48);L.single=r(16,y,240,48)
			if againRow then L.again=r(16,y,358,48);L.single=nil end
		else
			L.secondary=r(16,760,174,48);L.primary=r(200,760,174,48)
		end
		L.textX=L.name.x;L.textW=L.name.w
	end
	-- Keys keep a 44 px target on the smallest phones (568 x 320); they grow upward.
	for _,key in ipairs(Keys)do
		local r=L[key];if r and r.h<Layout.MinKey then r.y-=Layout.MinKey-r.h;r.h=Layout.MinKey end
	end
	if free and not L.landscape then
		-- portrait: the keys hang 16 under the card, or under the text block (the effect or fun line, then the host
		-- line) on a stage with no card, never into it
		local y=if L.card then L.card.y+L.card.h+math.floor(Layout.KeyGap*L.s+.5)
			else L.line1.y+L.line1.h+2+L.line2.h*2+2+math.floor(Layout.KeyGap*L.s+.5)
		-- beta (62) row 8: Hatch another's own row first, the keys 8 x scale under it
		if againRow then L.again.y=y;y+=L.again.h+math.floor(8*L.s+.5)end
		for _,key in ipairs({"secondary","primary","single"})do if L[key]then L[key].y=y end end
	end
	-- the foot rule: the key row ends at least `foot` above the screen's foot (moved up, never down)
	local F=Layout.Foot
	L.foot=math.ceil(if L.landscape then math.max(F.landscape*L.s,F.floor+sb)else F.portrait+sb)
	local bottom=H-L.foot
	for _,key in ipairs(Keys)do
		local r=L[key];if r and r.y+r.h>bottom then r.y=math.floor(bottom-r.h)end
	end
	if not L.landscape then
		-- portrait: Hatch another's row stays above the keys
		for _,key in ipairs({"again","pityTray"})do
			local r=L[key];r.y=math.min(r.y,L.secondary.y-8-r.h)
		end
	end
	-- the side rule (landscape): the key row ends 24 + safe from the right edge (the keys narrow, the gap stays);
	-- portrait keeps its design margins inside the safe width
	local right=if L.landscape then W-F.side-sr else W-sr
	-- the row: Later and the primary, with Hatch another first when it shares the row (beta (62) row 8)
	local row=if againRow and L.landscape then {L.again,L.secondary,L.primary}else {L.secondary,L.primary}
	local last=row[#row]
	if last.x+last.w>right then
		local gaps,widths={},0
		for i=1,#row-1 do gaps[i]=row[i+1].x-(row[i].x+row[i].w)end
		for _,key in ipairs(row)do widths+=key.w end
		local spare=0
		for _,g in ipairs(gaps)do spare+=g end
		local room=math.max(#row*Layout.MinKey,right-row[1].x-spare)
		local k=room/widths
		for i=1,#row-1 do row[i].w=math.floor(row[i].w*k);row[i+1].x=row[i].x+row[i].w+gaps[i]end
		last.w=math.max(Layout.MinKey,right-last.x)
	end
	if L.single and L.single.x+L.single.w>right then L.single.w=math.max(Layout.MinKey,right-L.single.x)end
	if againRow and not L.landscape and L.again.x+L.again.w>right then L.again.w=math.max(Layout.MinKey,right-L.again.x)end
	L.tray.h=math.max(40,math.min(L.tray.h,(if L.landscape then L.primary.y else L.again.y)-6-L.tray.y))
	if free and L.landscape then
		-- the keys' bottoms are level with the well's
		L.wellSeat.h=math.max(80,L.primary.y+L.primary.h-L.wellSeat.y)
	else
		L.wellSeat.h=math.max(80,math.min(L.wellSeat.h,L.again.y-8-L.wellSeat.y))
	end
	L.margin=24
	local function px(design,floor)return math.max(floor,math.floor(design*L.s+.5))end
	-- LOOK-REVEAL: the card's chip 14, name 44 (shrinks to one line, floor 28), Fun 22 (floor 16), NEW! 14 (its 48
	-- sticker inside the card, beta 59), pills 15; odds-tray stages: name 40, Fun 18; the medals' quiet stage keeps its 34
	L.text={sticker=if card then px(14,12)else px(12,12),name=if card then px(44,28)elseif free then px(34,18)else px(40,18),
		nameMin=if card then 28 else 18,fun=if card then px(22,16)else px(18,14),new=px(14,12),pill=px(15,12),
		line=px(14,12),small=px(12,12),cell=px(13,12),button=px(16,14),stamp=px(64,40)}
	L.radius=math.max(12,math.floor(16*L.s))
	if L.card then Layout.placeCard(L)end
	return L
end

-- Pure: the reveal card's final rect and the words on it (LOOK-REVEAL), once the keys have their places. Its sides are
-- the keys' (beta 59 note a: its left edge the Later key's, its right edge the primary key's). Landscape: the card's top
-- is the well's (it grows with it on a taller screen, never above 24 x scale), its foot TextGap x scale above the keys;
-- portrait: its design top, its foot KeyGap x scale above the keys. Inside, 16 x scale in from its sides:
--   * the top row (beta 59 note b): the stage's close (L.cardClose, its 44 px hit; the 30 px key CloseInset in from
--     the card's top and right edges) and the NEW! sticker (48 square, 4 down) just left of it (in the corner when the
--     stage has no close); the chip (28 high) centred on the row, never reaching the sticker;
--   * the name (48 high) 4 under the row; the odds pill 14 above the foot (32 high); the description from 6 under the
--     name to 10 above the pill.
-- A card taller than the design (a desktop's) keeps the description box to its design share (92 for a 22 px Fun line:
-- three lines) and centres the name and description between the top row and the pill.
Layout.DescShare=92/22
Layout.CloseSize=44 -- the close's hit (HatchItemStage.CloseSize)
Layout.CloseKey=30 -- its round key, centred in the hit
Layout.CloseInset=10 -- the key in from the card's top and right edges (screen px)
Layout.Badge=48 -- the NEW! sticker (design px)
function Layout.placeCard(L)
	local c,s=L.card,L.s
	local function k(v)return math.floor(v*s+.5)end
	local keyTop=math.min(L.secondary.y,L.primary.y,if L.single then L.single.y else math.huge,if L.againRow then L.again.y else math.huge)
	-- beta (62) row 8: with Hatch another in the row, the card's left is its left
	c.x=if L.againRow and L.landscape then L.again.x else L.secondary.x;c.w=L.primary.x+L.primary.w-c.x
	if L.landscape then
		c.y=math.max(L.wellSeat.y,L.top+k(24))
		c.h=keyTop-k(Layout.TextGap)-c.y
	else
		c.h=keyTop-k(Layout.KeyGap)-c.y
	end
	-- the top row: the sticker 4 down, the close's hit (CloseInset - its margin) down; the row ends at the lower
	local size=k(Layout.Badge)
	local margin=math.floor((Layout.CloseSize-Layout.CloseKey)/2)
	local hitIn=math.max(0,Layout.CloseInset-margin)
	local row=math.max(k(4)+size,hitIn+Layout.CloseSize)
	-- a short screen: the card keeps the row, name, three Fun lines and the pill (it rises, never past the top)
	local need=row+k(4)+k(48)+k(6)+math.max(16,k(22))*3+k(10)+k(32)+k(14)
	if c.h<need then
		local bottom=c.y+c.h
		c.y=math.max(L.top+k(4),bottom-need);c.h=bottom-c.y
	end
	local x,w=c.x+k(16),c.w-k(32)
	local bottom=c.y+c.h
	local right=c.x+c.w
	if L.closeInCard~=false then
		L.cardClose={x=right-hitIn-Layout.CloseSize,y=c.y+hitIn,w=Layout.CloseSize,h=Layout.CloseSize}
		-- clear of the close's whole hit (a tap on NEW! never closes): 2 x scale left of it, ~9 px from its key
		L.newBadge={x=L.cardClose.x-k(2)-size,y=c.y+k(4),w=size,h=size}
	else
		L.cardClose=nil
		L.newBadge={x=right-Layout.CloseInset-size,y=c.y+k(4),w=size,h=size}
	end
	local chipH=k(28)
	L.sticker={x=x,y=c.y+math.floor((row-chipH)/2),w=math.max(1,L.newBadge.x-k(8)-x),h=chipH}
	L.name={x=x,y=c.y+row+k(4),w=w,h=k(48)}
	L.line2={x=x,y=bottom-k(14)-k(32),w=w,h=k(32)}
	local top=L.name.y+L.name.h+k(6)
	local room=math.max(1,L.line2.y-k(10)-top)
	local fun=L.text and L.text.fun or math.max(16,k(22))
	local h=math.min(room,math.floor(fun*Layout.DescShare+.5))
	local slack=math.floor((room-h)/2)
	L.name.y+=slack
	L.line1={x=x,y=top+slack,w=w,h=h}
	L.textX=x;L.textW=w
	return L
end

-- Pure: the largest Fun size from `size` down to `floor` whose `text` fits `width` x `height` in at most `lines` lines.
-- measure(text, size, width) -> Vector2-like {X, Y}; one line's height is measure("Ag", size).Y. -> size (`floor` when
-- nothing fits)
function Layout.funFit(text,width,height,size,floor,lines,measure)
	if text==""then return size end
	for at=size,floor,-1 do
		local one=measure("Ag",at,10000).Y
		local h=measure(text,at,width).Y
		if h<=height and h<=one*lines+1 then return at end
	end
	return floor
end
-- Pure: where the description's lines may end (y, stage px): the card's description box, 12 above the keys on a free
-- stage, above the tray otherwise.
function Layout.textEnd(L)
	if L.card then return L.line1.y+L.line1.h end
	if L.free then return math.min(L.primary.y,L.secondary.y)-math.floor(Layout.TextGap*L.s+.5)end
	return L.tray.y-2
end
-- Pure: the primary key's rect when it is alone (`alone`: no Later key shown): L.single on a free stage.
function Layout.primaryRect(L,alone)
	return if alone and L.single then L.single else L.primary
end

return Layout
