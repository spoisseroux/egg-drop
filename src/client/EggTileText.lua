-- Beta 61 row 14 (Spencer: "the font on Customization Egg on the hatch egg screen is way too small"): the Hatch eggs
-- tile's name sizes. A name shows at its full size (18, 15 on a phone), shrinks only down to the floor (15, 13 on a
-- phone: the size of the names beside it), then takes two lines at the floor; the line under it moves down, or hides
-- when two lines leave it no room (the pane still says what the egg gives). The name's width runs from its 16 px inset
-- to 8 px before the price's own text (right-aligned, ending 16 px in, stepped left by the "?"'s shift), not the
-- price's whole 68 px box (a phone's names had 84 px before). Pure: measure(size) -> the name's width at that size.
local Text={}
Text.Sizes=table.freeze({full=18,floor=15,phoneFull=15,phoneFloor=13,line=18,phoneLine=14})
Text.MinWidth=40
function Text.lineHeight(phone)return if phone then Text.Sizes.phoneLine else Text.Sizes.line end
function Text.width(w,shift,costW)return math.max(Text.MinWidth,w-16-(shift or 0)-(costW or 0)-8-16)end
-- {size, lines (1 | 2), nameY, nameH, lineY, showLine} for a tile `h` tall.
function Text.fit(width,h,phone,measure)
	local S=Text.Sizes
	local full,floor=if phone then S.phoneFull else S.full,if phone then S.phoneFloor else S.floor
	local lineH=Text.lineHeight(phone)
	local size=full
	while size>floor and measure(size)>width do size-=1 end
	local lines=if measure(size)>width then 2 else 1
	local nameH=math.ceil(size*1.2)*lines
	local showLine=lines==1 or nameH+lineH+2<=h-8
	local top=math.floor((h-(nameH+(if showLine then lineH+2 else 0)))/2)
	return {size=size,lines=lines,nameY=top,nameH=nameH,lineY=top+nameH+2,showLine=showLine}
end
return table.freeze(Text)
