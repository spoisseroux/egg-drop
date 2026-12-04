-- Presentation-side lease owner. The server alone times, rolls and saves awards.
local Intent={};Intent.__index=Intent
function Intent.new(d)return setmetatable({d=d,generation=0,seen={},ring={},cursor=0,alive=true},Intent)end
-- QA Q2.7: a Saved receipt for a pet the owner just let go of still shows (the save
-- often lands a beat after the release). Kept until the next touch or this long.
Intent.LateSeconds=4
-- Retention slice 3 (Onboard `petfirst`; architect review 1): on the first hold of a save never paid for a pet
-- (d.retryFirst(context) true), a refused begin (the save busy, a payout pending, the coach flush's quiet window) asks
-- again every RetryGap s while the hold lasts; never for DailyCap. Absent: a refusal ends the touch, as before.
Intent.RetryGap=.5
function Intent:cancel()
 local a=self.active;self.active=nil
 if a and a.lease then self.d.send("end",a.lease)end
 if a and(a.lease or a.prior)then self.recent={active=a,untilAt=self.d.now()+Intent.LateSeconds}end
end
function Intent:begin(petId,context)
 if not self.alive then return false end
 self:cancel();self.recent=nil;self.generation+=1
 self.active={generation=self.generation,petId=petId,context=context,nextPulse=0}
 self.d.send("begin",{requestGeneration=self.generation,petId=petId});return true
end
function Intent:current(a)return self.alive and self.active==a and self.d.eligible(a.context)end
function Intent:receive(packet)
 if not self.alive or type(packet)~="table"then return false end
 local a=self.active
 local matching=a and packet.requestGeneration==a.generation and packet.petId==a.petId and self:current(a)
 local lease=a and a.lease
 if packet.status=="Saved"and not matching then
  -- code review (slice 3): the first hold's retry bumped the generation after a granted lease was cancelled mid-award;
  -- that award's late Saved receipt still belongs to this hold (a.prior), so the hello plate shows
  local p=a and a.prior
  if p and self:current(a)and packet.leaseId==p.lease and packet.requestGeneration==p.generation and packet.petId==a.petId then
   matching=true;lease=p.lease;a.prior=nil
  end
 end
 if packet.status=="Saved"and not matching then
  local r=self.recent
  if r and self.d.now()<=r.untilAt then
   local old=r.active
   if old.lease and packet.leaseId==old.lease and packet.requestGeneration==old.generation and packet.petId==old.petId then
    a=old;matching=true;lease=old.lease;self.recent=nil
   elseif old.prior and packet.leaseId==old.prior.lease and packet.requestGeneration==old.prior.generation and packet.petId==old.petId then
    a=old;matching=true;lease=old.prior.lease;self.recent=nil
   end
  end
 end
 if packet.status=="Saved"then
  local r=packet.receipt
  if not matching or packet.leaseId~=lease or not lease or type(r)~="table"or type(r.id)~="string"or r.id==""or r.petId~=a.petId or type(r.sequence)~="number"or r.sequence%1~=0 or r.sequence<1 or type(r.day)~="string"or self.seen[r.id]then return false end
  self.cursor=self.cursor%64+1;local old=self.ring[self.cursor];if old then self.seen[old]=nil end
  self.ring[self.cursor]=r.id;self.seen[r.id]=true
  self.d.saved(r,a.context);return true
 end
 if packet.granted==true and type(packet.leaseId)=="string"and packet.leaseId~=""then
  if not matching or a.denied or(a.lease and a.lease~=packet.leaseId)then self.d.send("end",packet.leaseId);return false end
  a.lease=packet.leaseId;return true
 end
 if matching and packet.granted==false then
  -- code review (slice 3): a granted lease cancelled mid-award: its receipt may still land (kept as a.prior)
  if a.lease then a.prior={generation=a.generation,lease=a.lease}end
  a.denied=true;a.lease=nil
  -- QA Q2.7: the day's five are used: say so (once per touch).
  if packet.reason=="DailyCap"and self.d.capped then self.d.capped(a.context)end
  -- slice 3: the first hold asks again
  if packet.reason~="DailyCap"and self:retrying(a)then a.retryAt=self.d.now()+Intent.RetryGap end
 end
 return false
end
-- Slice 3: does this touch retry a refused begin (the first hold of a never-paid save)?
function Intent:retrying(a)
 if not self.d.retryFirst then return false end
 local ok,yes=pcall(self.d.retryFirst,a.context)
 return ok and yes==true
end
function Intent:step()
 local a=self.active;if not a then return end
 if not self:current(a)then self:cancel();return end
 local now=self.d.now()
 if a.denied and a.retryAt and now>=a.retryAt then
  a.retryAt=nil
  if self:retrying(a)then
   self.generation+=1;a.generation=self.generation;a.denied=false;a.lease=nil;a.nextPulse=0
   self.d.send("begin",{requestGeneration=a.generation,petId=a.petId})
  end
  return
 end
 if a.lease and now>=a.nextPulse then a.nextPulse=now+1/3;self.d.send("pulse",a.lease)end
end
function Intent:destroy()if not self.alive then return end;self:cancel();self.alive=false end
return Intent
