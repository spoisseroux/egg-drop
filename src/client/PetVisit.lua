-- Retention slice 3 (artifacts/retention-2026-12-03/SLICE3-BRIEF.md R3, SLICE3-PLAN.md, architect review 2 and 7): the
-- petting screen's visits as the funnel and "Pet me!" read them. Pure state, no game reads: init steps it every frame
-- with the screen's state (RoomView.focusing), the paid fact (the snapshot's lastPetAward, or a Saved receipt) and the
-- visit's touch (RoomView:cuddleTouched).
--   open      the screen opened: the beat "PetOpened" once a session (whatever the switches say: a baseline)
--   close     the screen closed with nothing paid. Touched: the award may still be landing, so it waits up to Wait s
--             (BearNeeds keeps "Pet me!" hidden meanwhile); paid in that time is no back-out
--   back-out  the close (or the wait) ended unpaid: `backouts` counts them this session; the beat "PetBackedOut" once
-- The beats go to the server's FirstSession:beat only (Onboard.Beats), never record().
local Visit={};Visit.__index=Visit
Visit.Wait=6 -- s a touched visit's close waits for the save's answer before it counts as a back-out

-- Pure: a closed visit's outcome now. c = {paid, touched, closedAt, now} -> "paid" | "wait" | "backout".
function Visit.outcome(c)
	if type(c)~="table"then return "backout"end
	if c.paid==true then return "paid"end
	if c.touched==true and type(c.closedAt)=="number"and type(c.now)=="number"and c.now-c.closedAt<Visit.Wait then return "wait"end
	return "backout"
end
function Visit.new()
	return setmetatable({open=false,backouts=0,lastBackoutAt=nil,pending=nil,sent={}},Visit)
end
-- One frame. -> the beat names to send now (an empty list most frames).
function Visit:step(now,focusing,paid,touched)
	local out={}
	local function beat(name)if not self.sent[name]then self.sent[name]=true;table.insert(out,name)end end
	if focusing==true and not self.open then
		self.open=true;self.pending=nil
		beat("PetOpened")
	elseif focusing~=true and self.open then
		self.open=false
		if paid~=true then self.pending={at=now,touched=touched==true}end
	end
	local p=self.pending
	if p then
		local result=Visit.outcome({paid=paid,touched=p.touched,closedAt=p.at,now=now})
		if result=="paid"then self.pending=nil
		elseif result=="backout"then
			self.pending=nil
			self.backouts+=1;self.lastBackoutAt=now
			beat("PetBackedOut")
		end
	end
	return out
end
-- A closed, touched visit still waiting for the save's answer?
function Visit:waiting()return self.pending~=nil end
return Visit
