-- A level-up ticket tapped while the stats panel is open (ROADMAP "Polish and open bugs": "a level-up ticket tapped
-- while open switches to that stat"). The ticket that comes while the panel is open is nearly always its own feed's:
-- the Snacks view feeds in place, the pet levels up as it eats, and the tap lands during the eat. StatsPanel:focusStat
-- answered "done" there and did nothing, so the ticket went and the panel stayed where it was. Now the switch waits for
-- the eat to end. Pure: `panel` is any table with visible, feeding and pendingFocus.
local Focus={}

-- A tap's focus. False when the panel is closed (the host opens it on the stat instead). While the pet eats, the latest
-- tap waits in panel.pendingFocus; otherwise apply(stat, petId, rowId) switches now. True either way: the tap is answered.
function Focus.request(panel,stat,petId,rowId,apply)
	if type(panel)~="table"or not panel.visible then return false end
	if panel.feeding then
		panel.pendingFocus={stat=stat,petId=petId,rowId=rowId}
		return true
	end
	apply(stat,petId,rowId)
	return true
end

-- The eat ended (or the panel closed): a waiting switch runs once, only while the panel is still open. True when it ran.
function Focus.settle(panel,apply)
	if type(panel)~="table"then return false end
	local wanted=panel.pendingFocus
	if panel.feeding or not wanted then return false end
	panel.pendingFocus=nil
	if not panel.visible then return false end
	apply(wanted.stat,wanted.petId,wanted.rowId)
	return true
end

return Focus
