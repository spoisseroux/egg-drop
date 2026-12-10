-- One signed presentation translation. Input targets inherit it; simulation stays fixed.
local Recipe=require(script.Parent.CareFeedbackData).jolt
local Lean=require(script.Parent.DeckPressLean)
-- Deck feel 2 (8a, tier V): the recoil's curve (DeckFeel2.recoilAt). Nil recoil = every frame exactly as before.
local Feel2=require(script.Parent.DeckFeel2)
local Jolt={};Jolt.__index=Jolt
-- G1 (QA 2026-11-16): a harder screen kick that scales with the merged tier and
-- with every chain step. {peak pixels, seconds}; these supersede the amplitudes in
-- the care-feedback recipe (its key curve is still used). `scale` (set by the host)
-- shrinks the kick on a small phone board.
Jolt.Kick={tierII={4,.11},tierIII={7,.14},tierIV={10,.17},tierV={13,.2},clear={16,.24}}
Jolt.PeakPixels=16
Jolt.ChainStep,Jolt.ChainSteps=.12,4 -- +12% per chain step after the first, up to +48%
function Jolt.amplitude(tier,chain,cleared,scale)
 local entry=if cleared then Jolt.Kick.clear elseif tier>=5 then Jolt.Kick.tierV elseif tier==4 then Jolt.Kick.tierIV elseif tier==3 then Jolt.Kick.tierIII else Jolt.Kick.tierII
 local boost=1+Jolt.ChainStep*math.clamp((chain or 1)-1,0,Jolt.ChainSteps)
 return math.min(Jolt.PeakPixels,entry[1]*boost)*math.clamp(scale or 1,.5,1),entry[2]
end
local dropKeys={{0,0,0},{.2,0,2},{.6,0,-.7},{1,0,0}}
local peak=0;for _,key in ipairs(Recipe.keys)do peak=math.max(peak,Vector2.new(key[2],key[3]).Magnitude)end
function Jolt.new(nodes)
 local self=setmetatable({nodes={},seen={},ring={},cursor=0,offset=Vector2.zero},Jolt)
 for _,node in ipairs(nodes)do table.insert(self.nodes,{node=node,base=node.Position})end
 return self
end
function Jolt:reset()
 self.active=nil;self.offset=Vector2.zero;self.written=nil;self.recoilAt=nil
 for _,entry in ipairs(self.nodes)do if entry.node.Parent then entry.node.Position=entry.base end end
end
function Jolt:rebase()
 self.active=nil;self.offset=Vector2.zero
 -- A node still where this wrote it keeps its rest (a layout mid-press never bakes the offset in) and goes back to it
 -- (beta 41 review: it stayed offset by the last jolt); a moved one rebases.
 local w=self.written
 for _,entry in ipairs(self.nodes)do
  if w and entry.node.Position==entry.base+UDim2.fromOffset(w.X,w.Y)then
   if entry.node.Parent then entry.node.Position=entry.base end
  else entry.base=entry.node.Position end
 end
 self.written=nil
end
function Jolt:setOwner(visible,serial,reduced)
 if self.visible~=visible or self.serial~=serial or self.reduced~=reduced then self:reset()end
 if self.serial~=serial then table.clear(self.seen);table.clear(self.ring);self.cursor=0 end
 self.visible,self.serial,self.reduced=visible,serial,reduced
end
function Jolt:emit(serial,id,tier,chain,cleared,now)
 if self.destroyed or not self.visible or self.serial~=serial or self.reduced or(type(id)~="number"and type(id)~="string")or self.seen[id]then return false end
 self.cursor=self.cursor%64+1;local old=self.ring[self.cursor];if old~=nil then self.seen[old]=nil end
 self.ring[self.cursor],self.seen[id]=id,true
 local amplitude,duration=Jolt.amplitude(tier,chain,cleared,self.scale)
 if self.active and now-self.active.at<self.active.duration and amplitude<self.active.amplitude then return false end
 self.active={kind="merge",at=now,duration=duration,amplitude=amplitude};return true
end
-- Accepted replication only; a merge always retains the stronger shared owner.
function Jolt:drop(serial,id,now)
 if self.destroyed or not self.visible or self.serial~=serial or self.reduced or type(id)~="number"then return false end
 local key="drop:"..id
 if self.seen[key]then return false end
 self.cursor=self.cursor%64+1;local old=self.ring[self.cursor];if old~=nil then self.seen[old]=nil end
 self.ring[self.cursor],self.seen[key]=key,true
 if self.active and self.active.kind=="merge"and now-self.active.at<self.active.duration then return false end
 self.active={kind="drop",at=now,duration=.09,amplitude=2};return true
end
-- Deck feel 2 (8a): a tier V merge recoils the handheld `px` down (scaled like the kick) and springs back; it adds to
-- the jolt (and the lean) while it runs. Never while hidden or under Reduced Motion.
function Jolt:recoil(now,px)
 if self.destroyed or not self.visible or self.reduced then return false end
 self.recoilAt,self.recoilPx=now,(px or Feel2.Recoil.px)*math.clamp(self.scale or 1,.5,1)
 return true
end
local function recoilOffset(self,now)
 if not self.recoilAt then return 0 end
 local y=Feel2.recoilAt(now-self.recoilAt,self.recoilPx)
 if not y then self.recoilAt=nil;return 0 end
 return y
end
-- DECK-FEEL-BRIEF 3 (Alive deckfeel): the body press (DeckPressLean) is composed here, so there is one position write a
-- frame and appliedOffset (touch aim) includes it. `offset` is whole px (with the LCD's parallax) or nil.
function Jolt:setLean(offset)
 self.lean=if typeof(offset)=="Vector2"and offset~=Vector2.zero then offset else nil
end
local function write(self,x,y)
 self.written=Vector2.new(x,y)
 for _,entry in ipairs(self.nodes)do if entry.node.Parent then entry.node.Position=entry.base+UDim2.fromOffset(x,y)end end
end
function Jolt:update(now)
 local active=self.active
 local ry=if self.recoilAt then recoilOffset(self,now)else 0
 if not active then
  -- No jolt: the lean alone (and back to rest once, when it ends). Deck feel 2: plus a recoil still springing back.
  if self.recoilAt then
   local lx,ly=if self.lean then self.lean.X else 0,if self.lean then self.lean.Y else 0
   write(self,math.round(lx),math.round(ly+ry));self.leaning=true;return
  end
  if self.lean then write(self,self.lean.X,self.lean.Y);self.leaning=true
  elseif self.leaning then self.leaning=false;write(self,0,0)end
  return
 end
 local t=math.clamp((now-active.at)/active.duration,0,1)
 if t>=1 then local at,px=self.recoilAt,self.recoilPx;self:reset();self.recoilAt,self.recoilPx=at,px;return end
 local x,y=0,0
 local keys=if active.kind=="drop"then dropKeys else Recipe.keys
 for i=2,#keys do local a,b=keys[i-1],keys[i]
  if t<=b[1]then local u=(t-a[1])/(b[1]-a[1]);u=u*u*(3-2*u);x=a[2]+(b[2]-a[2])*u;y=a[3]+(b[3]-a[3])*u;break end
 end
 local offset=Vector2.new(x,y)*(if active.kind=="drop"then 1 else active.amplitude/peak)
 if ry~=0 then offset+=Vector2.new(0,ry)end
 self.offset=offset
 if self.lean then
  -- A merge wins outright; a drop's kick adds to the lean under the 3 px cap.
  x,y=Lean.compose(if active.kind=="merge"then offset else nil,self.lean,if active.kind=="drop"then offset else nil)
  self.leaning=true;write(self,x,y);return
 end
 write(self,offset.X,offset.Y)
end
-- Native UDim pixel offsets quantize the curve. Compensate the displacement
-- actually assigned to the root, so a still finger never changes launch aim.
function Jolt:appliedOffset()
 local entry=self.nodes[1]
 if not entry or not entry.node.Parent then return Vector2.zero end
 local current=entry.node.Position
 return Vector2.new(current.X.Offset-entry.base.X.Offset,current.Y.Offset-entry.base.Y.Offset)
end
function Jolt.normalizedAim(screenX,visibleLeft,width,displacementX)
 local logicalLeft=visibleLeft-(displacementX or 0)
 return math.clamp((screenX-logicalLeft)/math.max(1,width),0,1)
end
function Jolt:pointerAim(screenX,visibleLeft,width)
 return Jolt.normalizedAim(screenX,visibleLeft,width,self:appliedOffset().X)
end

function Jolt:destroy()if self.destroyed then return end;self:reset();self.destroyed=true;table.clear(self.nodes)end
return Jolt
