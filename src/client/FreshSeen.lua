-- NEW until tapped, the client side (PLAN-ONE-ENTRY.md B/C). One per player, built in init.client and handed to the
-- Wardrobe (ctx.fresh), Dress up (HueEggView options.fresh), the Toys tab, the Dress up button and the Companions hub.
-- `update(list)` takes the snapshot's rack.fresh; `has(key)` is true while the save lists the key and it was not
-- tapped this session; `seen(key)` hides it at once and queues it; `flush(now)` sends at most Fresh.Batch keys every
-- Fresh.SendEvery seconds through `send(keys)`. A tapped key the server still lists stays hidden this session (a
-- refused or lost send comes back next session, never as a flicker now). Pure apart from the injected send.
local Fresh=require(game:GetService("ReplicatedStorage").Shared.FreshItems)
local Seen={}
Seen.__index=Seen

function Seen.new(options)
 options=options or {}
 return setmetatable({send=options.send,list={},hidden={},queue={},lastSend=-math.huge,listeners={}},Seen)
end
-- The snapshot's rack.fresh (or the rack itself). Listeners run when the visible set changes.
function Seen:update(source)
 local list=if type(source)=="table"and source.fresh~=nil then Fresh.read(source)
  elseif type(source)=="table"then Fresh.read({fresh=source})else {}
 local before=self:key()
 self.list=list
 if self:key()~=before then self:changed()end
end
function Seen:visible()return Fresh.set(self.list,self.hidden)end
function Seen:key()
 local parts={};for key in pairs(self:visible())do table.insert(parts,key)end
 table.sort(parts);return table.concat(parts,"|")
end
function Seen:has(key)
 if type(key)~="string"or self.hidden[key]then return false end
 return table.find(self.list,key)~=nil
end
-- Any visible key under a prefix ("outfit:pip:", "toy:", "toyskin:", "paint:", "mat:", "charm:").
function Seen:any(prefix)return Fresh.anyPrefix(self:visible(),prefix)end
-- Tapped: hide now, send soon. Returns true when it was showing.
function Seen:seen(key)
 if not self:has(key)then return false end
 self.hidden[key]=true
 table.insert(self.queue,key)
 self:changed()
 return true
end
-- Send what is queued (called from a clock; `now` in seconds). Returns the keys sent, or nil.
function Seen:flush(now)
 if #self.queue==0 or type(self.send)~="function"then return nil end
 now=now or os.clock()
 if now-self.lastSend<Fresh.SendEvery then return nil end
 local batch={}
 while #batch<Fresh.Batch and #self.queue>0 do table.insert(batch,table.remove(self.queue,1))end
 self.lastSend=now
 self.send(batch)
 return batch
end
function Seen:onChanged(callback)table.insert(self.listeners,callback);return callback end
function Seen:changed()for _,callback in ipairs(self.listeners)do callback()end end
return Seen
