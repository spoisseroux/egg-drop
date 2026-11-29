-- The colour system (COLOUR-SYSTEM-PLAN.md, switch rack_colours): the client side of `paintWear`. One pick in flight;
-- a Retrying answer keeps it (the same id goes again on retry(), so the server's signature resumes it, never a second
-- write); a refusal lets go with a kind line. Answers ride WearableResult (action "paintWear"); the snapshot that
-- follows carries the new worn pick (public.rack.paint.worn).
-- deps: id() -> a fresh operation id, send(value), clock(), changed(intent).
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Copy=require(Shared:WaitForChild("UICopy"))
local Intent={};Intent.__index=Intent
Intent.Timeout=12 -- s with no answer: let go, kindly (the server's answer may still land: the snapshot shows it)
function Intent.new(d)return setmetatable({d=d or {},pending=nil,status="Ready",message=nil},Intent)end
function Intent:notify()if self.d.changed then pcall(self.d.changed,self)end end
local function reasonText(reason)
	local key="colours.reason."..tostring(reason)
	return if Copy.has(key)then Copy.get(key)else Copy.get("colours.reason.Oops")
end
Intent.reasonText=reasonText
-- Wear `colourId` on `petId`'s `channel` ("main" | "secondary" | "mat"). False while another pick is out.
function Intent:wear(petId,channel,colourId)
	if self.pending then return false end
	if type(petId)~="string"or type(channel)~="string"or type(colourId)~="string"then return false end
	local value={id="paint-"..tostring(self.d.id and self.d.id()or os.clock()),petId=petId,channel=channel,colourId=colourId}
	self.pending={value=value,at=(self.d.clock or os.clock)()}
	self.status="Pending";self.message=nil
	if self.d.send then self.d.send(value)end
	self:notify()
	return true
end
-- The same pick again (its id unchanged) after a Retrying answer.
function Intent:retry()
	local p=self.pending
	if not p then return false end
	p.at=(self.d.clock or os.clock)();self.status="Pending";self.message=nil
	if self.d.send then self.d.send(p.value)end
	self:notify()
	return true
end
-- A WearableResult packet: true when it was this pick's answer.
function Intent:receive(packet)
	local p=self.pending
	if not p or type(packet)~="table"or packet.action~="paintWear"or packet.id~=p.value.id then return false end
	if packet.status=="Saved"then
		self.pending=nil;self.status="Saved";self.message=nil
	elseif packet.status=="Retrying"then
		self.status="Retrying";self.message=reasonText("Retrying")
	else
		self.pending=nil;self.status="Rejected";self.message=reasonText(packet.reason)
	end
	self:notify()
	return true
end
-- No answer for Timeout s: let go with a kind line. True when it let go.
function Intent:step(now)
	local p=self.pending
	if not p or now-p.at<Intent.Timeout then return false end
	self.pending=nil;self.status="Rejected";self.message=reasonText("Busy")
	self:notify()
	return true
end
return Intent
