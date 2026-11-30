-- The Today's picks sheet's layout (RackPicks draws it). Pure: no engine, spec-checked offline (scripts/PicksLayout.spec.lua).
-- Beta (58) look (artifacts/qa-2026-11-29-beta57/LOOK-BETA58.md section 1; Spencer: "the todays picks on all of the
-- eggs looks weird on phone, when scrolling the head dissappears too"). The phone cards were ~380 x 350 in a ~190 px
-- window, so no card ever fitted and the old "card middle in the window" rule took the preview away mid-scroll.
--   phone    one header row (12 pad, 40 high), the notice 26, 2 columns 8 apart of 76 px horizontal cards: a 64 px well
--            on the left (6 in), the name on top right of it, the pill bottom left, the % bottom right; no bottom bar
--            (the close x closes); three rows show without scrolling.
--   desktop  24 pad, a 64 header, the notice 32, 3 columns (4 at 960 wide and up) 12 apart of vertical cards: a square
--            well (at most 176) over 64 px of words; the green B key stays bottom right.
-- The footer line ("Missed one? They come back.") is the scroll's last item. Previews: a card keeps its preview while
-- any part of it is in the window, plus one row above and one below; live at most 10 (phone) or 12 (desktop); opening
-- lands on a row's top.
local Layout={}
Layout.Phone=table.freeze({pad=12,header=40,title=20,line=14,close=32,hit=44,notice=26,noticeGap=6,cols=2,gap=8,cardH=76,
	well=64,inset=6,name=14,pillH=20,pill=12,counter=14,chip=18,check=14,footer=14,footerH=24,footerGap=8,bottom=8,live=10})
Layout.Desktop=table.freeze({pad=24,header=64,title=26,line=15,close=40,hit=44,notice=32,noticeGap=8,cols=3,wideCols=4,wide=960,
	gap=12,wellMax=176,words=64,inset=6,name=15,pillH=22,pill=13,counter=16,chip=22,check=16,footer=15,footerH=26,footerGap=12,
	bar=76,keyW=168,keyH=44,live=12})
Layout.Ring=2       -- the colour chip's white ring
Layout.ChipInset=4  -- the chip from the well's bottom right
Layout.Origin=2     -- the cards' inset in the scroll (their strokes stay inside it)
Layout.Gutter=6     -- the scroll bar's lane on the right

-- Pure: every rect for a sheet W x H with `count` cards. o = {phone = bool, notice = bool}.
-- -> {phone, S, pad, header {x,y,w,h}, close {x,y,size, hit {x,y,w,h}}, notice?, list {x,y,w,h}, cols, gap, card {w,h},
--     well {x,y,w,h} (in a card), words {...} (in a card), chip {x,y,size} (in the well), rows, pitch, footer {x,y,w,h}
--     (in the scroll), canvas (the scroll's height), key? {x,y,w,h} (desktop)}
function Layout.sheet(W,H,count,o)
	o=o or {}
	local phone=o.phone==true
	local S=if phone then Layout.Phone else Layout.Desktop
	local L={phone=phone,S=S,W=W,H=H,pad=S.pad,count=math.max(0,count or 0)}
	local pad=S.pad
	L.close={size=S.close,x=W-pad-S.close,y=pad+math.floor((S.header-S.close)/2)}
	L.close.hit={x=L.close.x-math.floor((S.hit-S.close)/2),y=L.close.y-math.floor((S.hit-S.close)/2),w=S.hit,h=S.hit}
	-- the title and the line share one baseline: both boxes end at the row's bottom (text aligned to it)
	L.header={x=pad,y=pad,w=math.max(40,L.close.hit.x-8-pad),h=S.header-math.floor(S.header*.2)}
	local top=pad+S.header
	if o.notice then
		L.notice={x=pad,y=top,w=W-pad*2,h=S.notice}
		top+=S.notice+S.noticeGap
	end
	local bottom=H-(if phone then S.bottom else S.bar)
	local origin=Layout.Origin
	L.list={x=pad-origin,y=top,w=W-pad*2+origin*2,h=math.max(S.cardH or 80,bottom-top)}
	local inner=L.list.w-origin*2-Layout.Gutter
	local cols=if phone then S.cols elseif W>=S.wide then S.wideCols else S.cols
	L.cols=cols;L.gap=S.gap
	local cw=math.floor((inner-S.gap*(cols-1))/cols)
	if phone then
		L.card={w=cw,h=S.cardH}
		L.well={x=S.inset,y=S.inset,w=S.well,h=S.well}
		local x=S.inset+S.well+10;local w=cw-x-10
		L.words={name={x=x,y=10,w=w,h=18},pill={x=x,y=S.cardH-10-S.pillH,h=S.pillH},value={x=x,y=S.cardH-10-S.pillH,w=w,h=S.pillH},
			locked={x=x,y=30,w=w,h=S.cardH-36}}
	else
		local side=math.max(48,math.min(cw-S.inset*2,S.wellMax))
		L.card={w=cw,h=side+S.words}
		L.well={x=math.floor((cw-side)/2),y=S.inset,w=side,h=side}
		local y=S.inset+side+8;local w=cw-20
		L.words={name={x=10,y=y,w=w,h=20},pill={x=10,y=y+26,h=S.pillH},value={x=10,y=y+26,w=w,h=S.pillH},
			locked={x=10,y=y+22,w=w,h=S.words-30}}
	end
	L.chip={size=S.chip,x=L.well.w-Layout.ChipInset-Layout.Ring-S.chip,y=L.well.h-Layout.ChipInset-Layout.Ring-S.chip}
	L.pitch=L.card.h+S.gap
	L.rows=math.ceil(L.count/cols)
	local rowsEnd=origin+math.max(0,L.rows*L.pitch-S.gap)
	L.footer={x=origin,y=rowsEnd+S.footerGap,w=inner,h=S.footerH}
	L.canvas=L.footer.y+L.footer.h+origin
	if not phone then
		L.key={x=W-pad-S.keyW,y=H-S.bar+math.floor((S.bar-S.keyH)/2),w=S.keyW,h=S.keyH}
	end
	L.live=S.live
	return L
end

-- Pure: card i's top left in the scroll (1-based).
function Layout.cardAt(L,i)
	local c,r=(i-1)%L.cols,math.floor((i-1)/L.cols)
	return Layout.Origin+c*(L.card.w+L.gap),Layout.Origin+r*L.pitch,r
end

-- Pure: does a card (top y, height) show any part in the window (top `at`, height `window`)?
function Layout.showing(y,h,at,window)return y<at+window and y+h>at end

-- Pure: the cards that keep a preview with the scroll at `at` and a window `window` high: every card with any part in
-- the window, then the cards one row above and below it, at most L.live; the shown ones first (nearest the window's
-- middle first), so a card in view never loses its preview to one out of view. -> {index...}, set {[index] = true}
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
