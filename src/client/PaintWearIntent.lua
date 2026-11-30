-- The colour system (COLOUR-SYSTEM-PLAN.md, switch rack_colours): the client side of `paintWear`. One pick in flight;
-- a Retrying answer keeps it (the same id goes again on retry(), so the server's signature resumes it, never a second
-- write); a refusal lets go with a kind line. Answers ride WearableResult (action "paintWear"); the snapshot that
-- follows carries the new worn pick (public.rack.paint.worn).
-- Beta 59 note c: wearAll sends one colour to several channels (the Paint Egg reveal's "Use it!": main, then
-- secondary). The server takes one channel a request and refuses a second while one is out (Pending) or within .3 s of
-- the last (Throttled), so the next channel goes only after the previous one's Saved and Intent.Gap after its send;
-- a refusal or a timeout drops the rest. The whole chain is one pick: wear() is refused until it is done.
-- deps: id() -> a fresh operation id, send(value), clock(), changed(intent).
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Copy=require(Shared:WaitForChild("UICopy"))
local Intent={};Intent.__index=Intent
Intent.Timeout=12 -- s with no answer: let go, kindly (the server's answer may still land: the snapshot shows it)
Intent.Gap=.4 -- s from one send of a chain to the next (the server's request throttle is .3 s)
Intent.ChainRetries=2 -- a chained channel refused Throttled or Busy goes again this many times (code review, beta 60)
function Intent.new(d)return setmetatable({d=d or {},pending=nil,queue=nil,status="Ready",message=nil},Intent)end
function Intent:notify()if self.d.changed then pcall(self.d.changed,self)end end
local function reasonText(reason)
	local key="colours.reason."..tostring(reason)
	return if Copy.has(key)then Copy.get(key)else Copy.get("colours.reason.Oops")
end
Intent.reasonText=reasonText
function Intent:clock()return(self.d.clock or os.clock)()end
function Intent:send(petId,channel,colourId)
	local value={id="paint-"..tostring(self.d.id and self.d.id()or os.clock()),petId=petId,channel=channel,colourId=colourId}
	self.pending={value=value,at=self:clock()}
	self.status="Pending";self.message=nil
	if self.d.send then self.d.send(value)end
end
-- True while a pick (or the rest of a chain) is out.
function Intent:busy()return self.pending~=nil or self.queue~=nil end
-- Wear `colourId` on `petId`'s `channel` ("main" | "secondary" | "mat"). False while another pick is out.
function Intent:wear(petId,channel,colourId)
	if self:busy()then return false end
	if type(petId)~="string"or type(channel)~="string"or type(colourId)~="string"then return false end
	self:send(petId,channel,colourId)
	self:notify()
	return true
end
-- Wear `colourId` on each of `channels` (a list, or one channel) in turn. False while another pick is out.
function Intent:wearAll(petId,channels,colourId)
	if type(channels)=="string"then channels={channels}end
	if self:busy()or type(channels)~="table"or #channels<1 then return false end
	for _,channel in ipairs(channels)do if type(channel)~="string"then return false end end
	if not self:wear(petId,channels[1],colourId)then return false end
	if #channels>1 then
		self.queue={petId=petId,colourId=colourId,channels=table.move(channels,2,#channels,1,{}),ready=nil}
	end
	return true
end
-- The chain's next channel, when its time has come (`now`). True when it went.
function Intent:advance(now)
	local q=self.queue
	if not q or self.pending or not q.ready or now<q.ready then return false end
	local channel=table.remove(q.channels,1)
	if #q.channels==0 then self.queue=nil end
	self:send(q.petId,channel,q.colourId)
	self.pending.chained=true;self.pending.tries=q.tries or 0
	self:notify()
	return true
end
-- The same pick again (its id unchanged) after a Retrying answer.
function Intent:retry()
	local p=self.pending
	if not p then return false end
	p.at=self:clock();self.status="Pending";self.message=nil
	if self.d.send then self.d.send(p.value)end
	self:notify()
	return true
end
-- A WearableResult packet: true when it was this pick's answer.
function Intent:receive(packet)
	local p=self.pending
	if not p or type(packet)~="table"or packet.action~="paintWear"or packet.id~=p.value.id then return false end
	if packet.status=="Saved"then
		self.pending=nil;self.message=nil
		if self.queue then
			-- the chain goes on: its next channel Gap after this one's send
			self.queue.ready=p.at+Intent.Gap;self.status="Pending"
			if self:advance(self:clock())then return true end
		else
			self.status="Saved"
		end
	elseif packet.status=="Retrying"then
		self.status="Retrying";self.message=reasonText("Retrying")
	elseif p.chained and(packet.reason=="Throttled"or packet.reason=="Busy")and(p.tries or 0)<Intent.ChainRetries then
		-- code review (beta 60): a chained channel refused by the shared throttle or a save in flight (another action
		-- right after "Use it!") goes again, so the pet is never left half-worn; its own channel first, then the rest
		self.pending=nil
		local rest=if self.queue then self.queue.channels else {}
		table.insert(rest,1,p.value.channel)
		self.queue={petId=p.value.petId,colourId=p.value.colourId,channels=rest,ready=self:clock()+Intent.Gap*2,tries=(p.tries or 0)+1}
		self.status="Pending"
	else
		self.pending=nil;self.queue=nil;self.status="Rejected";self.message=reasonText(packet.reason)
	end
	self:notify()
	return true
end
-- Each frame: a chain's next channel when its Gap is up; no answer for Timeout s: let go with a kind line (and drop the
-- rest of a chain). True when it let go.
function Intent:step(now)
	if self:advance(now)then return false end
	local p=self.pending
	if not p or now-p.at<Intent.Timeout then return false end
	self.pending=nil;self.queue=nil;self.status="Rejected";self.message=reasonText("Busy")
	self:notify()
	return true
end
return Intent
