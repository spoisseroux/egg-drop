-- The Hatch eggs tile's name. Beta 61 row 14 sized it per name (shrink to a floor, then two lines); Beta (62) row 12
-- (Spencer: "Customization egg is too long to fit nicely on the hatch egg screen, should we just make it the same size
-- as the other but with an ..."): every tile name is the same size (18, 15 on a phone) on one line, and a name too long
-- for its width ends in "…" (TextTruncate AtEnd); it never shrinks and never wraps. The line under it always shows.
-- The name's width runs from its 16 px inset to 8 px before the price's own text (right-aligned, ending 16 px in,
-- stepped left by the "?"'s shift), not the price's whole 68 px box. Pure: measure(size) -> the name's width at that size.
local Text={}
Text.Sizes=table.freeze({full=18,phoneFull=15,line=18,phoneLine=14})
Text.MinWidth=40
function Text.lineHeight(phone)return if phone then Text.Sizes.phoneLine else Text.Sizes.line end
function Text.size(phone)return if phone then Text.Sizes.phoneFull else Text.Sizes.full end
function Text.width(w,shift,costW)return math.max(Text.MinWidth,w-16-(shift or 0)-(costW or 0)-8-16)end
-- {size, lines (always 1), truncated, nameY, nameH, lineY, showLine (always true)} for a tile `h` tall.
function Text.fit(width,h,phone,measure)
	local size=Text.size(phone)
	local lineH=Text.lineHeight(phone)
	local truncated=measure~=nil and measure(size)>width
	local nameH=math.ceil(size*1.2)
	local top=math.floor((h-(nameH+lineH+2))/2)
	return {size=size,lines=1,truncated=truncated,nameY=top,nameH=nameH,lineY=top+nameH+2,showLine=true}
end
-- Beta (62) row 6: the odds heading row on the egg's pane ("TODAY'S CUSTOMIZATIONS" on the left, "NEW COLOURS EVERY
-- DAY" on the right). The heading keeps its whole width when it can and at least half the row; the line gets what is
-- left after a gap, at least a quarter of the row, and truncates. -> {label, perX, per} (the widths, the line's x).
Text.HeadGap=8
function Text.headSplit(w,labelW,perW)
	w=math.max(0,w or 0);labelW=math.max(0,labelW or 0);perW=math.max(0,perW or 0)
	local gap=Text.HeadGap
	local half=math.floor(w/2)
	local label
	if labelW+gap+perW<=w then
		-- both fit: half the row as before, unless the heading or the line needs more
		label=math.max(labelW,math.min(half,w-gap-perW))
	else
		label=math.min(labelW,w-gap-math.floor(w/4))
		label=math.max(label,math.min(half,labelW))
	end
	label=math.clamp(label,0,w)
	local perX=math.min(w,label+gap)
	return {label=label,perX=perX,per=math.max(0,w-perX)}
end
return table.freeze(Text)
