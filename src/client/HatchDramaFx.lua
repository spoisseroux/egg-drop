-- Draws HatchDrama's build-up on the item reveal stage (beta 61 row 6): the cracks on the egg (crack 1 short, crack 2
-- forked) with the tier's light in them (a 2 px core over an 8 px glow) and four thin rays, crack 1's flakes, the edge
-- vignette, the 80 ms white flash (inside the well, as the bloom: the stage keeps no full-screen flash for
-- photosensitivity) and the shards at the burst. The egg is wherever the scene says it is
-- (scene:eggScreenRect(): its centre and height in screen px, as posed this frame); the lines turn with its rock.
-- One layer on the stage root (its z + 8: over the well and the egg, under the words). Every piece is made once.
--   local fx=HatchDramaFx.new(root, z, tierColour) ; fx:paint(drama, egg, rock, well) ; fx:hide() ; fx:destroy()
local Drama=require(script.Parent.HatchDrama)
local Fx={};Fx.__index=Fx
Fx.Ink=Color3.fromHex("#15143A");Fx.CrackInk=Color3.fromHex("#4A3524");Fx.Core=Color3.fromHex("#FFFBE6")
Fx.Shard=Color3.fromHex("#FBF8DC");Fx.Width=3
-- The cracks in egg heights from the egg's centre (x right, y down; the egg is about 0.75 heights wide): crack 1 one
-- short run; crack 2 its fork and two more runs (the light shows in crack 2's runs).
Fx.Shapes={
 {{{-.30,-.02},{-.17,.06},{-.05,-.04},{.07,.05}}},
 {{{.07,.05},{.19,-.05},{.31,.03}},{{-.05,-.04},{-.01,-.16},{.07,-.24}},{{-.17,.06},{-.20,.19},{-.11,.28}},{{.19,-.05},{.24,-.18}}},
}
Fx.RayAngles={-62,-24,18,58} -- degrees from straight up, from the fork
Fx.Fork={.07,.05}

local function node(class,parent,props)
 local o=Instance.new(class);for k,v in pairs(props)do o[k]=v end;o.Parent=parent;return o
end
local function bar(parent,name,color,z)
 return node("Frame",parent,{Name=name,BackgroundColor3=color,BorderSizePixel=0,AnchorPoint=Vector2.new(.5,.5),ZIndex=z,Visible=false,Active=false})
end

function Fx.new(root,z,color)
 local layer=node("Frame",root,{Name="HatchDrama",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=z,Active=false})
 local self=setmetatable({layer=layer,color=color or Color3.new(1,1,1),segments={},rays={},shards={},flakes={},edges={}},Fx)
 -- the vignette: four edge bands, ink at the edge fading to clear inside
 for index,side in ipairs({{"Top",UDim2.fromScale(0,0),UDim2.fromScale(1,.34),90},{"Bottom",UDim2.fromScale(0,.66),UDim2.fromScale(1,.34),-90},
  {"Left",UDim2.fromScale(0,0),UDim2.fromScale(.26,1),0},{"Right",UDim2.fromScale(.74,0),UDim2.fromScale(.26,1),180}})do
  local band=node("Frame",layer,{Name="Vignette"..side[1],BackgroundColor3=Fx.Ink,BorderSizePixel=0,Position=side[2],Size=side[3],ZIndex=z,
   BackgroundTransparency=1,Visible=false,Active=false})
  node("UIGradient",band,{Rotation=side[4],Transparency=NumberSequence.new(0,1)})
  self.edges[index]=band
 end
 -- the cracks: per segment a glow (tier colour), the dark line and the light's core
 for stage,lines in ipairs(Fx.Shapes)do
  for _,line in ipairs(lines)do
   for i=1,#line-1 do
    table.insert(self.segments,{stage=stage,a=line[i],b=line[i+1],share=(i-1)/(#line-1),span=1/(#line-1),
     glow=bar(layer,"CrackGlow",self.color,z+1),line=bar(layer,"Crack",Fx.CrackInk,z+2),core=bar(layer,"CrackCore",Fx.Core,z+3)})
   end
  end
 end
 for index=1,#Fx.RayAngles do
  self.rays[index]=node("Frame",layer,{Name="LeakRay"..index,BackgroundColor3=self.color,BorderSizePixel=0,AnchorPoint=Vector2.new(.5,.5),
   ZIndex=z,Visible=false,Active=false})
  node("UIGradient",self.rays[index],{Rotation=-90,Transparency=NumberSequence.new(0,1)})
 end
 for index=1,Drama.Crack.flakes do self.flakes[index]=bar(layer,"Flake"..index,Fx.Shard,z+4)end
 for index=1,Drama.Burst.shards do
  local shard=bar(layer,"Shard"..index,Fx.Shard,z+4)
  node("UIStroke",shard,{Color=Fx.Ink,Thickness=1.5,Transparency=.3})
  self.shards[index]=shard
 end
 self.flash=node("Frame",layer,{Name="Flash",BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,Size=UDim2.fromScale(1,1),ZIndex=z+6,
  BackgroundTransparency=1,Visible=false,Active=false,AnchorPoint=Vector2.new(.5,.5)})
 self.flashCorner=node("UICorner",self.flash,{CornerRadius=UDim.new(0,16)})
 return self
end
-- Pure: an egg-height point turned by the egg's rock (radians, counter-clockwise on screen), in px from the centre.
function Fx.turn(p,h,rock)
 local x,y=p[1]*h,p[2]*h
 local c,s=math.cos(rock),math.sin(rock)
 return Vector2.new(x*c+y*s,-x*s+y*c)
end
local function place(o,a,b,width)
 local d=b-a;local length=d.Magnitude
 if length<.5 then o.Visible=false;return end
 local mid=(a+b)*.5
 o.Position=UDim2.fromOffset(mid.X,mid.Y);o.Size=UDim2.fromOffset(length+width*.5,width)
 o.Rotation=math.deg(math.atan2(d.Y,d.X));o.Visible=true
end
function Fx:hide()
 for _,o in ipairs(self.layer:GetDescendants())do if o:IsA("GuiObject")then o.Visible=false end end
 self.shown=false
end
-- drama: HatchDrama.sample; egg: {center (absolute px), height} or nil; rock: the egg's rock (radians); well: the
-- stage's well {x, y (its centre), w, h, radius} in the layer's px (the flash fills it; nil: the whole layer).
function Fx:paint(d,egg,rock,well)
 if not d then if self.shown then self:hide()end;return end
 self.shown=true
 local origin=self.layer.AbsolutePosition
 -- the vignette and the flash are the screen's own
 for _,band in ipairs(self.edges)do band.Visible=d.vignette>.001;band.BackgroundTransparency=1-d.vignette end
 self.flash.Visible=d.flash>0;self.flash.BackgroundTransparency=1-.85*d.flash
 if self.flash.Visible then
  if well then
   self.flash.Position=UDim2.fromOffset(well.x,well.y);self.flash.Size=UDim2.fromOffset(well.w,well.h)
   self.flashCorner.CornerRadius=UDim.new(0,well.radius or 16)
  else self.flash.Position=UDim2.fromScale(.5,.5);self.flash.Size=UDim2.fromScale(1,1)end
 end
 if not egg or egg.height<4 then
  for _,seg in ipairs(self.segments)do seg.glow.Visible=false;seg.line.Visible=false;seg.core.Visible=false end
  for _,o in ipairs(self.rays)do o.Visible=false end
  for _,o in ipairs(self.flakes)do o.Visible=false end
  for _,o in ipairs(self.shards)do o.Visible=false end
  return
 end
 local h=egg.height;local c=egg.center-origin;rock=rock or 0
 local unit=math.max(1,h/150) -- px per design px (the brief's 2 px core, 8 px glow at a 150 px egg)
 local L=Drama.Leak
 for _,seg in ipairs(self.segments)do
  local on=seg.stage<=d.crack
  if on then
   -- the newest stage grows outward over Crack.grow
   local grow=if seg.stage==d.crack then math.clamp((d.crackGrow-seg.share)/seg.span,0,1)else 1
   on=grow>0
   if on then
    local a=c+Fx.turn(seg.a,h,rock);local b=a:Lerp(c+Fx.turn(seg.b,h,rock),grow)
    place(seg.line,a,b,Fx.Width*unit)
    local leak=if seg.stage==2 then d.leak else d.leak*.6
    seg.glow.Visible=leak>.01;seg.core.Visible=leak>.01
    if leak>.01 then
     place(seg.glow,a,b,L.glow*unit);seg.glow.BackgroundTransparency=1-.55*leak
     place(seg.core,a,b,L.core*unit);seg.core.BackgroundTransparency=1-leak
    end
   end
  end
  if not on then seg.glow.Visible=false;seg.line.Visible=false;seg.core.Visible=false end
 end
 -- the light's rays from the fork (after the burst they reach out as they fade)
 local fork=c+Fx.turn(Fx.Fork,h,rock)
 local after=d.burstAge>=0
 for index,ray in ipairs(self.rays)do
  local alpha=d.leakRays
  ray.Visible=alpha>.01
  if ray.Visible then
   local length=h*(.45+.35*alpha)*(if after then 1.8 else 1)
   -- a GuiObject turns about its middle: the ray's middle sits half its length out from the fork
   local angle=Fx.RayAngles[index]-math.deg(rock)
   local a=math.rad(angle)
   local mid=fork+Vector2.new(math.sin(a),-math.cos(a))*length*.5
   ray.Position=UDim2.fromOffset(mid.X,mid.Y);ray.Size=UDim2.fromOffset(math.max(2,3*unit),length)
   ray.Rotation=angle;ray.BackgroundTransparency=1-.75*alpha
  end
 end
 -- crack 1's flakes fall from where it started
 local start=c+Fx.turn(Fx.Shapes[1][1][1],h,rock)
 for index,flake in ipairs(self.flakes)do
  local age=d.flakes
  flake.Visible=age~=nil and age<.5 and d.burstAge<0
  if flake.Visible then
   local dir=index-2
   flake.Position=UDim2.fromOffset(start.X+(dir*18+6)*unit*age*2,start.Y+(160*age*age+8*index*age)*unit)
   local size=(3+index)*unit;flake.Size=UDim2.fromOffset(size,size*.7);flake.Rotation=age*400*(if index%2==0 then 1 else -1)
   flake.BackgroundTransparency=(age/.5)^2
  end
 end
 -- the shards at the burst
 local n=#self.shards
 for index,shard in ipairs(self.shards)do
  local x,y,turn,alpha=nil,nil,nil,nil
  if d.shardAge then x,y,turn,alpha=Drama.shard(index,n,d.shardAge)end
  shard.Visible=x~=nil
  if x then
   shard.Position=UDim2.fromOffset(c.X+x*h,c.Y+y*h)
   local size=(8+(index%3)*3)*unit;shard.Size=UDim2.fromOffset(size,size*.75);shard.Rotation=turn
   shard.BackgroundTransparency=1-alpha
  end
 end
end
function Fx:destroy()self.layer:Destroy()end

return Fx
