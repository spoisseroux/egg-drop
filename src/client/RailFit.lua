-- Retention slice 4 (Fable render review 1: "Sweet dreams! It hatches in 8 h." lost its hours on a phone): a rail line
-- with data.fit shrinks a point at a time from its size's text down to Fit.Min until the whole line shows, then wraps to
-- two lines at Fit.Min when the face has the height for them (else it truncates at Fit.Min, as before). Pure:
-- NotificationRail.fitText runs it on its geometry; the Retention4 spec checks it.
local Fit={}
Fit.Min=12
-- text: the size's text size; textH: the face's text height; fullAt(textSize) -> the whole line shows at that size.
-- -> textSize, wrapped.
function Fit.size(text,textH,fullAt)
	text=tonumber(text)or 14
	local floor=math.min(text,Fit.Min)
	for textSize=text,floor,-1 do
		if fullAt(textSize)==true then return textSize,false end
	end
	return floor,(tonumber(textH)or 0)>=2*floor
end
return Fit
