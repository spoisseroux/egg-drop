-- The Today's picks sheet's layout (RackPicks draws it). Pure: no engine, spec-checked offline (scripts/PicksLayout.spec.lua).
-- Beta (58) look (artifacts/qa-2026-11-29-beta57/LOOK-BETA58.md sections 1 and 3; Spencer: "the todays picks on all of
-- the eggs looks weird on phone, when scrolling the head dissappears too", then "it still has unrounded corners ... it
-- doesnt match the other ui, its no cute"). The sheet is built from Hatch eggs' own parts (Kit.sheet on a phone, the
-- panel on desktop, Kit.header with its title plate and back key, Kit.tile cards, Kit.well wells).
--   phone    Kit.sheet (8 in), the compact header 60, the notice 26, 2 columns 8 apart of 76 px horizontal tiles (their
--            3 px lip inside the gap): a 64 px well on the left (6 in), the name on top right of it, the pill bottom
--            left, the % bottom right; no bottom bar (the back key closes). Three rows show, or two and a peek.
--   desktop  the panel, the header 84, the notice 32, 3 columns (4 at 960 wide and up) 12 apart of vertical tiles (a
--            4 px lip): a square well (at most 176) over 64 px of words; the green B key stays bottom right.
-- The list starts 3 px inside its column so the tiles' 2 px outline is never clipped. The footer line ("Missed one?
-- They come back.") is the scroll's last item. Previews: a card keeps its preview while any part of it is in the
-- window, plus one row above and one below; live at most 10 (phone) or 12 (desktop); opening lands on a row's top.
-- Narrow sheets: a column too narrow for its card drops (2 -> 1 on a phone; desktop to the width that fits), and a
-- words row too narrow for its pill and % shows the pill as a dot, then drops the % (Layout.fitRow).
local Layout={}
Layout.Phone=table.freeze({inset=8,pad=12,header=60,notice=26,noticeGap=6,cols=2,gap=8,lip=3,cardH=76,minCard=140,
	well=64,cardInset=6,name=14,pillH=20,pill=12,counter=14,chip=18,check=14,footer=14,footerH=24,footerGap=8,bottom=8,live=10,
	keyH=36,keyRight=20})
Layout.Desktop=table.freeze({inset=0,pad=24,header=84,notice=32,noticeGap=8,cols=3,wideCols=4,wide=960,gap=12,lip=4,minCard=120,
	wellMax=176,words=64,cardInset=6,name=15,pillH=22,pill=13,counter=16,chip=22,check=16,footer=15,footerH=26,footerGap=12,
	bar=76,keyW=168,keyH=44,live=12,backH=44,keyRight=24})
Layout.Ring=2       -- the colour chip's white ring
Layout.ChipInset=4  -- the chip from the well's bottom right
Layout.Origin=3     -- the cards' inset in the scroll (their 2 px outline stays inside it)
Layout.Gutter=6     -- the scroll bar's lane on the right
Layout.Dot=10       -- a pill with no room for its word: a dot in its colour
Layout.RowGap=6     -- between the pill and the %
-- Beta (62) row 14 (Spencer: "Deck egg previews need better/bigger previews for balls, and the icons for the pocket
-- deck skins are old, they're the vertical style gameboy"): the Deck Egg's cards (o.wide) get a landscape well, since
-- the landscape Pocket Deck (2:1) and a pile of big balls read far better wide. Phone: 112 x 64 on the left (the deck
-- 104 x 52 inside it); desktop: the card's full width, 0.6 of it high (at most 176).
Layout.WideWell=112
Layout.WideAspect=.6

-- Pure: every rect for a sheet W x H with `count` cards. o = {phone = bool, notice = bool}.
-- -> {phone, S, pad, col {x,w}, back {x,y,w,h} (the header's back key's 44 px hit), notice?, list {x,y,w,h}, cols, gap,
--     card {w,h}, well {x,y,w,h} (in a card), words {name, pill, value, locked} (in a card), chip {x,y,size} (in the
--     well), rows, pitch, footer {x,y,w,h} (in the scroll), canvas (the scroll's height), key? {x,y,w,h} (desktop)}
function Layout.sheet(W,H,count,o)
	o=o or {}
	local phone=o.phone==true
	local S=if phone then Layout.Phone else Layout.Desktop
	local L={phone=phone,S=S,W=W,H=H,pad=S.pad,count=math.max(0,count or 0)}
	-- the header's back key (Kit.headerGeometry: its 44 px hit, centred on the control at y 34 / 44)
	local controlH=if phone then S.keyH else S.backH
	local cy=if phone then 34 else 44
	L.back={x=W-S.keyRight-controlH/2-22,y=cy-22,w=44,h=44}
	L.header={x=0,y=0,w=W,h=S.header}
	local colX=S.inset+S.pad
	L.col={x=colX,w=math.max(0,W-colX*2)}
	local top=S.header
	if o.notice then
		L.notice={x=colX,y=top+S.noticeGap,w=L.col.w,h=S.notice}
		top=L.notice.y+S.notice
	end
	top+=S.noticeGap
	local bottom=H-(if phone then S.inset+S.bottom else S.bar)
	local origin=Layout.Origin
	L.list={x=colX,y=top,w=L.col.w,h=math.max(0,bottom-top)}
	local inner=math.max(0,L.list.w-origin*2-Layout.Gutter)
	local cols=if phone then S.cols elseif W>=S.wide then S.wideCols else S.cols
	local function width(n)return math.floor((inner-S.gap*(n-1))/n)end
	while cols>1 and width(cols)<S.minCard do cols-=1 end
	L.cols=cols;L.gap=S.gap;L.lip=S.lip
	local cw=math.max(0,width(cols))
	local ci=S.cardInset
	local wide=o.wide==true
	L.wide=wide
	if phone then
		L.card={w=cw,h=S.cardH}
		-- a wide well keeps at least half the card for the words
		local wellW=if wide then math.max(S.well,math.min(Layout.WideWell,cw-ci-10-math.floor(cw/2)))else S.well
		L.well={x=ci,y=ci,w=wellW,h=S.well}
		local x=ci+wellW+10;local w=math.max(0,cw-x-10)
		L.words={name={x=x,y=10,w=w,h=18},pill={x=x,y=S.cardH-10-S.pillH,h=S.pillH},value={x=x,y=S.cardH-10-S.pillH,w=w,h=S.pillH},
			locked={x=x,y=30,w=w,h=S.cardH-36}}
	else
		local square=math.max(0,math.min(cw-ci*2,S.wellMax))
		local wellW,wellH=square,square
		if wide then wellW=math.max(0,cw-ci*2);wellH=math.min(S.wellMax,math.floor(wellW*Layout.WideAspect))end
		-- the words sit under the well
		L.card={w=cw,h=wellH+S.words}
		L.well={x=math.floor((cw-wellW)/2),y=ci,w=wellW,h=wellH}
		local y=ci+wellH+8;local w=math.max(0,cw-20)
		L.words={name={x=10,y=y,w=w,h=20},pill={x=10,y=y+26,h=S.pillH},value={x=10,y=y+26,w=w,h=S.pillH},
			locked={x=10,y=y+22,w=w,h=S.words-30}}
	end
	L.chip={size=S.chip,x=math.max(0,L.well.w-Layout.ChipInset-Layout.Ring-S.chip),y=math.max(0,L.well.h-Layout.ChipInset-Layout.Ring-S.chip)}
	L.pitch=L.card.h+S.gap
	L.rows=math.ceil(L.count/cols)
	-- the last row's lip sits under it like the others'
	local rowsEnd=origin+math.max(0,L.rows*L.pitch-S.gap+S.lip)
	L.footer={x=origin,y=rowsEnd+S.footerGap,w=inner,h=S.footerH}
	L.canvas=L.footer.y+L.footer.h+origin
	if not phone then
		L.key={x=W-S.pad-S.keyW,y=H-S.bar+math.floor((S.bar-S.keyH)/2),w=S.keyW,h=S.keyH}
	end
	L.live=S.live
	return L
end

-- Pure: what a words row of `room` px shows for a pill `pillW` wide (nil: no pill) and a % `valueW` wide (the check
-- included): {pill = "word" | "dot" | nil, value = bool}. The word first, then the dot, then the % goes.
function Layout.fitRow(room,pillW,valueW)
	room=math.max(0,room or 0);valueW=math.max(0,valueW or 0)
	local gap=Layout.RowGap
	if not pillW then return{pill=nil,value=valueW<=room}end
	if pillW+gap+valueW<=room then return{pill="word",value=true}end
	if Layout.Dot+gap+valueW<=room then return{pill="dot",value=true}end
	if Layout.Dot<=room then return{pill="dot",value=false}end
	return{pill=nil,value=false}
end

-- Pure: card i's top left in the scroll (1-based).
function Layout.cardAt(L,i)
	local c,r=(i-1)%L.cols,math.floor((i-1)/L.cols)
	return Layout.Origin+c*(L.card.w+L.gap),Layout.Origin+r*L.pitch,r
end

-- Pure: does a card (top y, height) show any part in the window (top `at`, height `window`)?
function Layout.showing(y,h,at,window)return y<at+window and y+h>at end

-- Pure: the cards that keep a preview with the scroll at `at` and a window `window` high (the scroll's own, unscaled
-- px: the same space as its CanvasPosition): every card with any part in the window, then the cards one row above and
-- below it, at most L.live; the shown ones first (nearest the window's middle first), so a card in view never loses
-- its preview to one out of view. -> {index...}, set {[index] = true}
function Layout.live(L,at,window)
	local shown,near={},{}
	local first,last=math.huge,-math.huge
	for i=1,L.count do
		local _,y,r=Layout.cardAt(L,i)
		if Layout.showing(y,L.card.h,at,window)then first=math.min(first,r);last=math.max(last,r)end
	end
	local middle=at+window*.5
	for i=1,L.count do
		local _,y,r=Layout.cardAt(L,i)
		local d=math.abs(y+L.card.h*.5-middle)
		if Layout.showing(y,L.card.h,at,window)then table.insert(shown,{i=i,d=d})
		elseif first<math.huge and(r==first-1 or r==last+1)then table.insert(near,{i=i,d=d})end
	end
	local function order(a,b)if a.d~=b.d then return a.d<b.d end;return a.i<b.i end
	table.sort(shown,order);table.sort(near,order)
	local list,set={},{}
	for _,group in ipairs({shown,near})do
		for _,e in ipairs(group)do
			if #list<L.live then table.insert(list,e.i);set[e.i]=true end
		end
	end
	return list,set
end

-- Pure: where the scroll opens for the tapped card `focus`: its row's top, or the last row top that still lets the
-- window fill (never mid-card). `window`: the scroll's height.
function Layout.landing(L,focus,window)
	local most=math.max(0,L.canvas-window)
	local r=math.floor((math.clamp(focus or 1,1,math.max(1,L.count))-1)/L.cols)
	while r>0 and r*L.pitch>most do r-=1 end
	return r*L.pitch
end

return Layout
