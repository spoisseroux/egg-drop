-- The Wardrobe's preview pane, laid out top-down (beta (60) note 5: "the content under the preview is aligned weirdly,
-- it crowded the button when there's more vertical space ... On like all items"). Pure: numbers only, no instances.
--
-- From the top: the preview well, the colour row (closet only: the swatches, then the colour's name), the item's name
-- with its rarity chip, then two lines: the slot note and the status (a locked item: the level line and its bar). The
-- action button is pinned to the pane's foot; whatever room is left over sits between the words and the button, never
-- less than Clear. Before, the well's 80 px floor pushed the stack past the foot on a phone, so the bar and the level
-- line were squeezed onto the name and the button.
--
-- A short pane gives way in this order until the well has its WellMin: tighter lines and a 44 px button; then the
-- colour's name under the swatches (the item's name already says the colour); then the note's line (an unlocked item
-- shows its status alone). The room is kept for the worst case (an unlocked item's two lines), so the pane never jumps
-- between items.
local Swatch=require(script.Parent.SwatchRow)

local Layout={}
Layout.Bar=8 -- the level bar
Layout.BarGap=4 -- between the level line and its bar
Layout.Clear=10 -- the least room between the words (or the bar) and the button
Layout.WellFloor=40
Layout.WellShare=.8 -- the well is at most this share of the pane's inner width tall

local function sizes(compact,tight)
	if compact then
		return{pad=12,gap=8,nameH=if tight then 20 else 22,nameSize=18,nameGap=2,lineH=if tight then 16 else 18,lineGap=0,
			statusH=if tight then 18 else 20,action=if tight then 44 else 48,wellMin=72,rowName=Swatch.nameHeight(true)}
	end
	return{pad=16,gap=12,nameH=30,nameSize=24,nameGap=4,lineH=18,lineGap=4,statusH=20,action=56,wellMin=120,
		rowName=Swatch.nameHeight(false)}
end
Layout.sizes=sizes

-- The words' block: the name and two lines (or one, with no note line), or the level line and its bar when that is
-- taller (no note line). A locked item's bar goes under the note only when the leftover room takes it.
local function block(s,note)
	return s.nameH+s.nameGap+math.max((if note then s.lineH+s.lineGap else 0)+s.statusH,s.statusH+Layout.BarGap+Layout.Bar)
end
local function rowBlock(s,row,rowName)
	if not row then return 0 end
	return Swatch.Above+Swatch.Size+(if rowName then Swatch.NameGap+s.rowName else 0)
end

-- Beta 61 row 11 (LOOK-SWATCHES): a second colour row costs the well Swatch.RowStep (46 px) at most, never more. It is
-- taken only after everything above is placed, from the leftover first, and only while the well keeps Row2Well.
Layout.Row2Well=table.freeze({compact=72,regular=96})

-- pw, ph: the pane's size; compact: the phone pane; opts.row: the colour row is shown (the closet); opts.rows: the rows
-- it would like (1 or 2, default 1).
-- Answers {pad, well={y,h}, row={y,name,rows}|nil, name={y,h,size}, lines={note,noteH,status,statusH} (an unlocked
-- item), locked={status,statusH,bar,note} (a locked item; note: whether its note line stays), action={y,h},
-- note (the note line is kept), tight, width (the inner width)}.
function Layout.plan(pw,ph,compact,opts)
	opts=opts or {}
	local row=opts.row==true
	local tight,rowName,note=false,row,true
	local s
	local function need()
		return s.pad+rowBlock(s,row,rowName)+s.gap+block(s,note)+Layout.Clear+s.action+s.pad
	end
	s=sizes(compact,false)
	if ph-need()<s.wellMin then tight=true;s=sizes(compact,true)end
	if ph-need()<s.wellMin and rowName then rowName=false end
	if ph-need()<s.wellMin then note=false end
	local inner=pw-s.pad*2
	local avail=ph-need()
	local cap=math.max(s.wellMin,math.floor(inner*Layout.WellShare))
	local well=math.max(Layout.WellFloor,math.min(avail,cap))
	-- the second row: out of the leftover first, then the well, while the well keeps Row2Well
	local rows=1
	if row and(opts.rows or 1)>=2 then
		local avail2=avail-Swatch.RowStep
		if avail2>=(if compact then Layout.Row2Well.compact else Layout.Row2Well.regular)then
			rows=2;avail=avail2
			well=math.max(Layout.WellFloor,math.min(avail,cap))
		end
	end
	local out={pad=s.pad,width=inner,tight=tight,note=note,gap=s.gap}
	local y=s.pad
	out.well={y=y,h=well};y+=well
	if row then
		out.row={y=y+Swatch.Above,name=rowName,rows=rows}
		y+=rowBlock(s,true,rowName)+(rows-1)*Swatch.RowStep
	end
	y+=s.gap
	out.name={y=y,h=s.nameH,size=s.nameSize}
	y+=s.nameH+s.nameGap
	local first=y
	if note then
		out.lines={note=first,noteH=s.lineH,status=first+s.lineH+s.lineGap,statusH=s.statusH}
	else
		out.lines={note=first,noteH=0,status=first,statusH=s.statusH}
	end
	out.action={y=ph-s.pad-s.action,h=s.action}
	-- A locked item: the level line under the note when the leftover room takes the bar too, else in the note's place.
	local spare=avail-well
	local keepNote=note and spare>=Layout.BarGap+Layout.Bar
	local status=if keepNote then out.lines.status else first
	out.locked={status=status,statusH=s.statusH,bar=status+s.statusH+Layout.BarGap,note=keepNote}
	return out
end

-- Pure: where the note and the status stand for an item (gate: locked), and whether the note shows.
function Layout.lines(plan,gate)
	if not gate then return plan.lines,plan.note end
	local l=plan.locked
	return{note=plan.lines.note,noteH=plan.lines.noteH,status=l.status,statusH=l.statusH},l.note
end

-- Pure: the name's room beside the rarity chip (chipW 0: no chip), and the text size that fits it (down to
-- size - 4, then it truncates). measure(text, size) -> width.
Layout.ChipGap=8
function Layout.nameFit(plan,chipW,text,measure)
	local width=plan.width-(if chipW and chipW>0 then chipW+Layout.ChipGap else 0)
	local size=plan.name.size
	if measure and type(text)=="string"then
		for try=plan.name.size,plan.name.size-4,-1 do
			size=try
			if measure(text,try)<=width then break end
		end
	end
	return width,size
end

return Layout
