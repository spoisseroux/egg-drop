-- The item reveal stage's layout (HatchItemStage.geometry; GiftStage and HueItemReveal open that stage). Pure: no
-- engine, spec-checked offline (scripts/StageKeys.spec.lua) and in Studio (HatchItemStage.spec).
-- Landscape is drawn on the 844 x 390 phone design and scaled to fit (PC: centred in a band, at most 1.35x); portrait
-- stacks the well on top. Rects are {x, y, w, h} in stage px, whole pixels.
-- Beta (58) look (artifacts/qa-2026-11-29-beta57/LOOK-BETA58.md section 2; Spencer: the reveal keys sat "way too close
-- to the bottom" on a phone):
--   * o.free (no Hatch another, pity tray or odds tray: the gift reveals): landscape well 24, 24, 380, 310; the keys
--     48 high at y 286, their bottoms level with the well's, under the text column (Later 420-616, the primary
--     626-820); one key alone (L.single) is 240 wide at x 420. Portrait: the keys 16 under the text block.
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

-- geometry(W, H, top?, o?) -> L. `top` (optional): rows kept clear at the top for Roblox's top bar and the notification
-- row (Spencer 2026-11-20); the layout uses the area below and every rect moves down by `top`. o = {free = bool,
-- safe = {l, t, r, b}}.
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
	local L={W=W,H=H,landscape=W>=H*1.15,phone=Layout.compact(W,H)or W<760,top=0,free=free}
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
		if free then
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
		if free then
			-- the text block: the effect or fun line, then the host line (line1 + 2 + line2 + 2 + line2 = 506)
			local y=506+Layout.KeyGap
			L.secondary=r(16,y,174,48);L.primary=r(200,y,174,48);L.single=r(16,y,240,48)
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
		-- portrait: the keys hang 16 under the text block (the effect or fun line, then the host line), never into it
		local y=L.line1.y+L.line1.h+2+L.line2.h*2+2+math.floor(Layout.KeyGap*L.s+.5)
		for _,key in ipairs({"secondary","primary","single"})do L[key].y=y end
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
	local gap=L.primary.x-(L.secondary.x+L.secondary.w)
	if L.primary.x+L.primary.w>right then
		local room=math.max(2*Layout.MinKey,right-L.secondary.x-gap)
		local k=room/(L.secondary.w+L.primary.w)
		L.secondary.w=math.floor(L.secondary.w*k);L.primary.x=L.secondary.x+L.secondary.w+gap;L.primary.w=math.max(Layout.MinKey,right-L.primary.x)
	end
	if L.single and L.single.x+L.single.w>right then L.single.w=math.max(Layout.MinKey,right-L.single.x)end
	L.tray.h=math.max(40,math.min(L.tray.h,(if L.landscape then L.primary.y else L.again.y)-6-L.tray.y))
	if free and L.landscape then
		-- the keys' bottoms are level with the well's
		L.wellSeat.h=math.max(80,L.primary.y+L.primary.h-L.wellSeat.y)
	else
		L.wellSeat.h=math.max(80,math.min(L.wellSeat.h,L.again.y-8-L.wellSeat.y))
	end
	L.margin=24
	L.text={sticker=math.max(12,math.floor(12*L.s+.5)),name=math.max(18,math.floor(34*L.s+.5)),line=math.max(12,math.floor(14*L.s+.5)),
		small=math.max(12,math.floor(12*L.s+.5)),cell=math.max(12,math.floor(13*L.s+.5)),button=math.max(14,math.floor(16*L.s+.5)),stamp=math.max(40,math.floor(64*L.s+.5))}
	L.radius=math.max(12,math.floor(16*L.s))
	return L
end

-- Pure: where the description's lines may end (y, stage px): 12 above the keys on a free stage, above the tray otherwise.
function Layout.textEnd(L)
	if L.free then return math.min(L.primary.y,L.secondary.y)-math.floor(Layout.TextGap*L.s+.5)end
	return L.tray.y-2
end
-- Pure: the primary key's rect when it is alone (`alone`: no Later key shown): L.single on a free stage.
function Layout.primaryRect(L,alone)
	return if alone and L.single then L.single else L.primary
end

return Layout
