-- Pocket Deck results in place, the v3 look (beta 12 QA U7, DASH-DECK-UI-LOOK; behind DeckLook.on()). Pure geometry for
-- DeckResultsInPlace: the panes and the See you tomorrow strip under them, the compact action stack, and the gamepad
-- moves between its buttons. Button ids are DeckResultsInPlace's: 1 Replay, 3 Difficulty, 5 Hatch, 2 Leave.
local Layout={}
Layout.StripH=48
Layout.StripGap=6
-- Beta 44 note 21 (shot-76, ONBOARD-SIMPLIFY-BRIEF 3, DIAGNOSIS 21): 8 px of pane show between a key's lip and the next
-- key on every row, and between Hatch and Leave; the stack sits 8 in from the pane's sides and foot. A key's lip hangs
-- under its rect (Kit.buttonLip: Replay, the primary, 6; the cream keys 3), so a row's pitch is its height, its lip and
-- the gap.
Layout.Pad=8
Layout.Gap=8
Layout.Edge=table.freeze({[1]=6,[3]=3,[5]=3,[2]=3})
function Layout.edge(id)return Layout.Edge[id]or 3 end
Layout.Replay=44
Layout.Difficulty=36
Layout.Half=40
Layout.Full=36 -- a row of the fallback stack (a label too long for half a button)
Layout.TextSize=13
Layout.SmallText=11

-- The three panes ({x, y, w, h} each) and, with the strip on, the panes 54 pt shorter and the strip across the whole
-- LCD under them: from the left pane's left edge to the right pane's right edge.
function Layout.panes(left,middle,right,strip)
	local function copy(r)return{x=r.x,y=r.y,w=r.w,h=r.h}end
	local out={left=copy(left),middle=copy(middle),right=copy(right)}
	if strip then
		local give=Layout.StripH+Layout.StripGap
		local bottom=0
		for _,name in ipairs({"left","middle","right"})do
			local r=out[name]
			r.h-=give
			bottom=math.max(bottom,r.y+r.h)
		end
		out.strip={x=left.x,y=bottom+Layout.StripGap,w=right.x+right.w-left.x,h=Layout.StripH}
	end
	return out
end
-- The text size that fits both half buttons ("Hatch", "Leave") at `half` px wide, or nil (none does: two full rows).
-- measure(text, size) -> px.
-- opts (Fable PHONE-READABILITY A4, phones): {pad = 6, sizes = {13, 12}, gap = 6}: less padding, never under 12.
function Layout.halfText(half,labels,measure,opts)
	local pad=opts and opts.pad or 12
	for _,size in ipairs(opts and opts.sizes or {Layout.TextSize,Layout.SmallText})do
		local fits=true
		for _,text in ipairs(labels)do if measure(text,size)+pad>half then fits=false end end
		if fits then return size end
	end
	return nil
end
-- The action rows inside a right pane `rw` wide: {total, rows = {[id] = {x, y, w, h}}, textSize}, y from the stack's
-- top; `total` includes the bottom row's lip. 148 in all when Hatch and Leave share a row (44 + 6 + 8, 36 + 3 + 8,
-- 40 + 3); 191 when they cannot.
function Layout.actions(rw,labels,measure,opts)
	local w=rw-Layout.Pad*2
	local gap=opts and opts.gap or Layout.Gap
	local half=math.floor((w-gap)/2)
	local size=Layout.halfText(half,labels,measure,opts)
	local rows={}
	local y=0
	local function pitch(id,h)return h+Layout.edge(id)+Layout.Gap end
	rows[1]={x=0,y=y,w=w,h=Layout.Replay};y+=pitch(1,Layout.Replay)
	rows[3]={x=0,y=y,w=w,h=Layout.Difficulty};y+=pitch(3,Layout.Difficulty)
	if size then
		rows[5]={x=0,y=y,w=half,h=Layout.Half}
		rows[2]={x=w-half,y=y,w=half,h=Layout.Half}
		y+=Layout.Half+Layout.edge(2)
	else
		rows[5]={x=0,y=y,w=w,h=Layout.Full};y+=pitch(5,Layout.Full)
		rows[2]={x=0,y=y,w=w,h=Layout.Full};y+=Layout.Full+Layout.edge(2)
	end
	return{total=y,rows=rows,textSize=size or(opts and opts.sizes and opts.sizes[1])or Layout.TextSize,paired=size~=nil}
end
-- The 2 x 2 grid (a wide pane): Replay and Difficulty, then Hatch and Leave; `cell` wide keys 44 tall, Gap apart
-- across, and the top row's deeper lip (Replay's) plus Gap down. -> {cell, total, at(i) -> x, y (i = 1..4 in order)}.
function Layout.grid(w)
	local cell=math.floor((w-Layout.Gap)/2)
	local down=44+math.max(Layout.edge(1),Layout.edge(3))+Layout.Gap
	return{cell=cell,total=down+44+math.max(Layout.edge(5),Layout.edge(2)),
		at=function(i)return((i-1)%2)*(cell+Layout.Gap),math.floor((i-1)/2)*down end}
end
-- The gamepad on the compact stack: down from Difficulty goes to Hatch; right from Hatch to Leave and left back; up
-- from either goes to Difficulty. Answers the id to focus, or nil (no move: the caller's own rule).
-- Beta 14 F1: `chips` (0 to 3) "Coming up" chips under the stack take ids 6, 7, 8 (egg, stamp, quests): down from the
-- bottom row onto them, left and right along them, up back to the row (the left ones to Hatch, the right one to Leave).
function Layout.move(focus,dx,dy,paired,chips)
	chips=chips or 0
	if chips>0 then
		local last=5+chips
		if focus>=6 then
			if dx>0 then return math.min(focus+1,last)end
			if dx<0 then return math.max(focus-1,6)end
			if dy<0 then return if not paired then 2 elseif focus==last and chips>1 then 2 else 5 end
			return focus
		end
		if dy>0 and paired and focus==5 then return 6 end
		if dy>0 and paired and focus==2 then return last end
		if dy>0 and not paired and focus==2 then return 6 end
	elseif focus>=6 then
		return 1 -- the chips went away (a save pending, the strip gone): back to Replay
	end
	if dy<0 and(focus==5 or focus==2)then return 3 end
	if dy>0 and focus==3 then return 5 end
	if paired then
		if dx>0 and focus==5 then return 2 end
		if dx<0 and focus==2 then return 5 end
		if dx~=0 and(focus==5 or focus==2)then return focus end
	end
	if dy>0 and focus==5 then return if paired then focus else 2 end
	if dy>0 and focus==2 then return focus end
	return nil
end
-- Studio check beta 12 and FABLE-REVIEW-R1 8: the payout pane's foot and its stat rows on a phone.
Layout.WalletChip=28
Layout.WalletBottom=8 -- the chip's foot above the pane's bottom
Layout.WalletGap=6    -- and the scrolling rows end this far above the chip: 42 in all
Layout.DiscBelow=150  -- a pane narrower than this shows the level as a 14 pt disc with the number only
-- Pure: how far above the pane's bottom the scrolling rows stop (nothing draws under the wallet chip).
function Layout.payoutFoot()return Layout.WalletBottom+Layout.WalletChip+Layout.WalletGap end
-- Pure: one stat row in a pane `paneW` wide with `pad` each side: a 10 pt dot, the name (truncated with an ellipsis
-- when it must give way, never overlapped), the gain, and on a level-up the "Lv n" pill right-aligned at the padding
-- (the gain's right edge 6 left of it), or under DiscBelow a 14 pt disc with the number (gaps of 4:
-- 10 | dot 10 | 4 | name | 4 | gain | 4 | disc 14 | 10). nameW and gainW are the measured words. x in row space.
function Layout.statRow(paneW,pad,nameW,gainW,up,pillW)
	local inner=paneW-2*pad
	local disc=paneW<Layout.DiscBelow
	local gap=if disc then 4 else 6
	local out={disc=disc,dot={x=0,w=10}}
	local right=inner
	if up then
		local w=if disc then 14 else(pillW or 34)
		out.pill={x=inner-w,w=w}
		right=out.pill.x-gap
	end
	local nameX=10+gap
	local room=math.max(0,right-nameX-gap-gainW)
	out.name={x=nameX,w=math.min(nameW,room),truncated=nameW>room}
	out.gain={x=nameX+out.name.w+gap,w=gainW}
	return out
end
-- Beta 14 B6: the payout pane's blocks fitted to its scroll window (the pane less payoutFoot), tried in order:
--   normal  rows 22, the total 32, 14 before the stats, a stat a line (the name shown);
--   tight   rows 20, the total 28, 6 before the stats, a stat a line;
--   paired  tight, with the stats two to a line (no name: the colour carries it; a level-up's disc takes the dot's place);
-- and when even paired is over, `overflow` (the pane keeps its scroll and shows a fade at the window's foot).
-- options: noStars (the 44 pt "No Stars" line in place of the rows), today (today's 18 pt line, the strip off),
-- heights (each row's measured height: a wrapped or translated name; a row is never shorter than the mode's).
-- The wallet chip keeps 28 (Kit.WalletSpec has no 24 with the 3D Star), so the foot stays 42.
Layout.Payout=table.freeze({title=28,stat=18,noStars=44,today=18,pairGap=6,
	modes=table.freeze({
		table.freeze({name="normal",row=22,total=32,gap=14,perLine=1}),
		table.freeze({name="tight",row=20,total=28,gap=6,perLine=1}),
		table.freeze({name="paired",row=20,total=28,gap=6,perLine=2}),
	})})
-- Phones (Fable PHONE-READABILITY A1): options.title (the eyebrow's room: 8 with it culled) and options.paired (the stats
-- always two to a line: start at the paired mode).
function Layout.payoutPlan(paneW,paneH,rowCount,statCount,options)
	options=options or {}
	local P=Layout.Payout
	local window=math.max(0,paneH-Layout.payoutFoot())
	rowCount=math.clamp(math.floor(tonumber(rowCount)or 0),0,8)
	statCount=math.clamp(math.floor(tonumber(statCount)or 0),0,8)
	local plan
	for index,mode in ipairs(P.modes)do if options.paired and mode.perLine<2 then continue end
		local rows=if options.noStars then P.noStars else rowCount*mode.row
		if not options.noStars and type(options.heights)=="table"then
			rows=0
			for i=1,rowCount do rows+=math.max(mode.row,tonumber(options.heights[i])or 0)end
		end
		local lines=if statCount==0 then 0 else math.ceil(statCount/mode.perLine)
		local height=(options.title or P.title)+rows+mode.total+(if options.today then P.today else 0)+(if statCount>0 then mode.gap+lines*P.stat else 0)
		plan={mode=mode.name,row=mode.row,total=mode.total,gap=mode.gap,perLine=mode.perLine,lines=lines,height=height,window=window,
			half=math.floor((paneW-20-P.pairGap)/2),overflow=height>window}
		if not plan.overflow then return plan end
	end
	return plan
end
-- Pure: one stat in half a paired line `half` wide: the disc (a level-up, 14) or the dot (10) at 0, the gain 4 after it.
function Layout.pairedStat(half,gainW,up)
	local mark=if up then 14 else 10
	return{mark={x=0,w=mark},gain={x=mark+4,w=math.max(0,math.min(gainW,half-mark-4))},clipped=gainW>half-mark-4}
end
return Layout
