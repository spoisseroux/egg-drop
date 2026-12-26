-- Beta (62) row 19 (Spencer): "the textures for egg when they hatch should be already loaded in before getting to the
-- hatch screen!!" Every hatch (Toy, Outfit, Customization, Names, Deck, Snack/Stat, Paint, Toy Colour, the nest's Bonus
-- Egg, the machine's crank and emerge) draws the same few egg assets; until this module they were fetched on the hatch
-- screen itself, so the egg's art popped in late:
--   2D  HatchItemStage.Art's two atlases (the waiting and lid egg sprites "egg" / "statEgg", rays, dots, glow, confetti),
--       DeckKit.Checker (the card backdrop), HatchDisplayItem.Burst, EggArtAssets (the Hatch eggs shells: the atlas and
--       the per-type fallbacks);
--   3D  EggModels.Egg's shell and core meshes (EggPreview3D's templates, also the machine's dropped egg), the split lower
--       halves (HatchDisplayAssets.Halves, HatchDisplayScene's loader) and the egg type's colorMap (EggModels.Types);
--       the Stat Egg's snack (SnackAssets meshes, the biscuit texture, the stat icon decals, the Pocket Buddies atlas);
--       the nest's Stars token colorMap (EggModels.Star).
-- When: start() once from the client entry, shortly after join (after the garden appears and a short settle, so the
-- critical startup loads go first) at background priority .5 (above StylePreload's 0, below on-screen tiles' 1), a few
-- at a time; then select(id) at priority 2 when the Hatch eggs panel opens or a tile is picked, and when the machine's
-- crank starts (EggMachineClient deps.warmEgg), for that one egg. Everything goes through the existing machinery:
-- UIAssetWarmup.shared (typed ImageLabel requests, deduped, bounded), EggPreview3D/HatchDisplayScene's own mesh loaders,
-- ContentProvider:PreloadAsync on Instances only (a hidden shell clone per colorMap, the SnackAssets folder), never on
-- raw ids and never a mesh id as an image. Readiness is read with ContentProvider:GetAssetFetchStatus (ready(id)),
-- which EggMachineClient's bounded reveal hold (Machine.AssetHold, at most .6 s) asks before the hatch screen opens.
local Warm={}
Warm.Cap=40          -- at most this many images from this module, ever (the shared queue's own cap is 128)
Warm.Batch=4         -- background: images handed to the queue per step
Warm.Gap=.25         -- background: seconds between batches
Warm.Settle=2        -- background: seconds after the garden appears before the first batch (StylePreload waits 4)
Warm.GardenWait=30   -- give up waiting for the garden after this long and warm anyway
Warm.Background=.5   -- queue priority of the background pass
Warm.Chosen=2        -- queue priority of the chosen egg (panel open, tile picked, crank started)
-- The egg ids the hatch screens are reached with: every Hatch eggs tile, the machine's drops (lower-case EggModels
-- types), the nest's Bonus Egg and the pet's own egg. Background order: the eggs on sale first.
Warm.Kinds=table.freeze({"toy","look","stat","name","outfit","paint","deck","toycolour","hue","material","feature","nest","companion","pal"})

-- ── Pure ─────────────────────────────────────────────────────────────────────────────────────────────────────────
-- The 2D shell each egg borrows until it has its own (EggHatchView's art column; read from here). Slice 2: the Toy
-- Colour Egg wears the Toy Egg's shell, the Outfit, Paint and Deck Eggs the Customization Egg's (the Hue art); beta 57:
-- the Names Egg the Material Egg's. The Pal Egg wears the pet's own egg (companion), 2D and 3D.
function Warm.artOf(id)
 return if id=="look"or id=="outfit"or id=="deck"or id=="paint"then "hue"elseif id=="toycolour"then "toy"
  elseif id=="stat"then "feature"elseif id=="name"then "material"elseif id=="pal"then "companion"else id
end
-- Round 3: the 3D shell type (EggModels.Types): the Stat Egg has its own; the rest wear their 2D art's.
-- 2026-12-02 (Spencer: "Three of the eggs have the same texture, can we fix that"): the Outfit, Paint, Deck, Toy Colour
-- and Names Eggs have their own shells too (Fable, artifacts/egg-shells-2026-12-02). Each wears its own as soon as
-- `models` (EggModels; the live one when omitted) has that type, else the borrowed one above.
Warm.OwnShells=table.freeze({outfit=true,paint=true,deck=true,toycolour=true,name=true})
local liveModels=nil
local function modelsOr(models)
 if models then return models end
 if liveModels==nil then
  local ok,found=pcall(function()return require(game:GetService("ReplicatedStorage").Shared.EggModels)end)
  liveModels=if ok and type(found)=="table"then found else false
 end
 return liveModels or nil
end
function Warm.shellOf(id,models)
 if id=="stat"then return "stat"end
 if Warm.OwnShells[id]then
  local m=modelsOr(models)
  if m and type(m.Types)=="table"and m.Types[id]then return id end
 end
 return Warm.artOf(id)
end
-- What a hatch of `id` draws (the tables above, plus the nest's Bonus Egg: flat art on the Customization shell,
-- NestReveal / GiftStage "nest"; never a Hatch eggs tile, so EggHatchView's two stay as they were).
-- The 2D shell art (EggArt) egg `id` is drawn with: its own on EggArtAssets' second sheet (Columns2, 2026-12-02) when
-- `eggArt` (the live table when omitted) has it, else the borrowed one (artOf).
local liveArt=nil
function Warm.art2D(id,eggArt)
 if not eggArt then
  if liveArt==nil then
   local ok,found=pcall(function()return require(script.Parent.EggArtAssets)end)
   liveArt=if ok and type(found)=="table"then found else false
  end
  eggArt=liveArt or nil
 end
 if eggArt and type(eggArt.Columns2)=="table"and eggArt.Columns2[id]~=nil then return id end
 return Warm.artOf(id)
end
function Warm.hatchArt(id,eggArt)return if id=="nest"then "hue"else Warm.art2D(id,eggArt)end
-- Spencer 2026-12-03: the Bonus Egg hatches in its own shell (EggModels.Types.nest) once the models have it, else the hue
function Warm.hatchShell(id,models)
	if id=="nest"then local m=modelsOr(models);return if m and type(m.Types)=="table"and m.Types.nest then "nest"else "hue"end
	return Warm.shellOf(id,models)
end

-- "rbxassetid://<n>" (or a bare number) -> "rbxassetid://<n>"; anything else nil.
function Warm.canonical(uri)
 if type(uri)~="string"then return nil end
 local id=uri:match("^rbxassetid://(%d+)$")or uri:match("^(%d+)$")
 return if id then "rbxassetid://"..id else nil
end
-- Every image id in a nested table (sorted keys, so the order is stable), skipping `mesh` keys: a mesh id asked for as
-- an image fails ("Asset type does not match requested type").
function Warm.collect(value,add,visited)
 visited=visited or {}
 if type(value)=="string"then add(value)
 elseif type(value)=="table"and not visited[value]then
  visited[value]=true
  local keys={}
  for k in pairs(value)do table.insert(keys,k)end
  table.sort(keys,function(a,b)return tostring(a)<tostring(b)end)
  for _,k in ipairs(keys)do
   if not(type(k)=="string"and k:lower():find("mesh",1,true))then Warm.collect(value[k],add,visited)end
  end
 end
end
local function list()
 local out,seen={},{}
 return out,function(uri)
  local id=Warm.canonical(uri)
  if id and not seen[id]then seen[id]=true;table.insert(out,id)end
 end
end

-- The images the egg `id`'s hatch shows of the egg itself (what the reveal hold waits for): its 3D shell's hatchMap (beta
-- (63) row 3: the same art without the painted zig-zag; HatchDisplayScene.shellMap) then its colorMap (the panel's egg),
-- the stage atlases (its waiting and lid egg sprites), the Hatch eggs shell art, the card's checker backdrop.
-- src: {models = EggModels, eggArt = EggArtAssets, stageArt = HatchItemStage.Art, burst = HatchDisplayItem.Burst.image,
-- checker = DeckKit.Checker.image, snack = SnackModel}; any field may be missing.
function Warm.eggImages(id,src)
 src=src or {}
 local out,add=list()
 local models=src.models
 local typ=models and models.Types and models.Types[Warm.hatchShell(id,models)]
 add(typ and typ.hatchMap)
 add(typ and typ.colorMap)
 Warm.collect(src.stageArt,add)
 add(src.burst)
 local art=src.eggArt
 if type(art)=="table"then
  local kind=Warm.hatchArt(id,art)
  add(if type(art.Columns2)=="table"and art.Columns2[kind]~=nil then art.Atlas2 else art.Atlas);add(art[kind])
 end
 add(src.checker)
 return out
end
-- Everything the hatch of `id` shows: its egg images, then the extras of that egg (the Stat Egg's snack: the biscuit
-- texture, the stat icons, the Pocket Buddies atlas; the nest's Stars token).
function Warm.imagesFor(id,src)
 src=src or {}
 local out,add=list()
 for _,uri in ipairs(Warm.eggImages(id,src))do add(uri)end
 local snack=src.snack
 if Warm.hatchShell(id,src.models)=="stat"and type(snack)=="table"then
  add(snack.BiscuitTexture)
  Warm.collect(snack.IconDecal,add)
  add(snack.Atlas)
 end
 if id=="nest"then local star=src.models and src.models.Star;add(star and star.colorMap)end
 return out
end
-- The background list: every kind's images in Warm.Kinds order, deduplicated, at most `cap` (Warm.Cap).
function Warm.allImages(src,cap)
 local out,add=list()
 for _,id in ipairs(Warm.Kinds)do for _,uri in ipairs(Warm.imagesFor(id,src))do add(uri)end end
 cap=cap or Warm.Cap
 while #out>cap do table.remove(out)end
 return out
end
-- The 3D shell types to keep a textured clone of (the colorMaps a MeshPart wears), in Warm.Kinds order.
function Warm.shellTypes(models)
 local out,seen={},{}
 for _,id in ipairs(Warm.Kinds)do
  local shell=Warm.hatchShell(id,models)
  local typ=models and models.Types and models.Types[shell]
  if typ and typ.colorMap and not seen[shell]then seen[shell]=true;table.insert(out,shell)end
 end
 return out
end
-- Which of `images` to hand the queue now at `priority`: not loaded (loaded(uri) true skips it), not asked already at
-- this priority or higher (asked[uri] = the highest priority asked), or asked but failed since (failed[uri]). Marks
-- asked. Pure: the dedupe for every trigger (a panel reopen or the same tile picked again asks for nothing).
function Warm.plan(images,asked,failed,priority,loaded)
 local out={}
 for _,uri in ipairs(images)do
  if loaded and loaded(uri)then continue end
  local was=asked[uri]
  if was==nil or was<priority or failed[uri]then asked[uri]=math.max(was or priority,priority);table.insert(out,uri)end
 end
 return out
end
-- The selection trigger: a known egg id (a tile, a lower-case machine drop) -> the id to warm; anything else nil.
function Warm.kindOf(id)
 if type(id)~="string"then return nil end
 id=id:lower()
 return if table.find(Warm.Kinds,id)then id else nil
end
-- The selection trigger's rate: egg `kind` asked at `now` warms again only if it was never asked or was last asked
-- Warm.Again seconds ago or more (a reveal hold asks every frame; a tile tapped twice asks once). Marks `last`.
Warm.Again=1
function Warm.trigger(last,kind,now)
 if not kind then return false end
 local was=last[kind]
 if was~=nil and now-was<Warm.Again then return false end
 last[kind]=now
 return true
end
-- Ready: every image `status(uri)` says is loaded ("Success").
function Warm.readyWith(images,status)
 for _,uri in ipairs(images)do if status(uri)~="Success"then return false end end
 return true
end

-- ── Engine ───────────────────────────────────────────────────────────────────────────────────────────────────────
-- The real tables (lazy and guarded: a module being rewritten, or missing, only drops its art from the list).
local cachedSources
function Warm.sources()
 if cachedSources then return cachedSources end
 local src={}
 local function try(fn)local ok,value=pcall(fn);return if ok then value else nil end
 local Shared=game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
 src.models=try(function()return require(Shared.EggModels)end)
 src.eggArt=try(function()return require(script.Parent.EggArtAssets)end)
 src.stageArt=try(function()return require(script.Parent.HatchItemStage).Art end)
 src.burst=try(function()return require(script.Parent.HatchDisplayItem).Burst.image end)
 src.checker=try(function()return require(script.Parent.DeckKit).Checker.image end)
 src.snack=try(function()return require(script.Parent.SnackModel)end)
 cachedSources=src
 return src
end
local asked,failed,ready={},{},{}
Warm.asked,Warm.failed,Warm.loaded=asked,failed,ready
local function provider()return game:GetService("ContentProvider")end
-- The engine's own word on an id ("Success", "Loading", "Failure", "None", ...), never a PreloadAsync on the raw id.
function Warm.status(uri)
 local ok,status=pcall(function()return provider():GetAssetFetchStatus(uri)end)
 return if ok and typeof(status)=="EnumItem"then status.Name else "None"
end
local function loaded(uri)return ready[uri]==true or Warm.status(uri)=="Success"end
-- Hands `images` to the shared queue at `priority` (deduped by plan; a failed one is retried through the queue).
function Warm.request(images,priority,done)
 local queue=require(script.Parent.UIAssetWarmup).shared
 local wanted=Warm.plan(images,asked,failed,priority,loaded)
 local pending=#wanted
 if pending==0 then if done then done()end;return 0 end
 for _,uri in ipairs(wanted)do
  local retry=failed[uri];failed[uri]=nil
  local function back(ok)
   if ok then ready[uri]=true else failed[uri]=true end
   pending-=1;if pending==0 and done then done()end
  end
  if retry then queue:retry({uri},back,priority)else queue:request({uri},back,priority)end
 end
 return #wanted
end
-- A hidden textured clone of the egg shell per colorMap (never parented; kept here), preloaded as an Instance so the
-- shell texture is fetched the way a MeshPart asks for it. At most one per shell type.
local rack={}
Warm.rack=rack
function Warm.rackShells(types)
 local Preview=require(script.Parent.EggPreview3D)
 local src=Warm.sources()
 Preview.loadTemplates(function(ok)
  if not ok then return end
  local fresh={}
  for _,shell in ipairs(types)do
   local typ=src.models and src.models.Types[shell]
   if not rack[shell]and typ and typ.colorMap then
    local copies=Preview.cloneTemplates()
    if not copies then break end
    for key,part in pairs(copies)do if key~="TopShell"then part:Destroy()end end
    -- beta (63) row 3: the map the hatching shell wears (no zig-zag), as HatchDisplayScene sets it
    local part=copies.TopShell;part.Name="HatchWarm_"..shell;part.TextureID=typ.hatchMap or typ.colorMap;part.Transparency=1
    rack[shell]=part;table.insert(fresh,part)
   end
  end
  if #fresh>0 then task.spawn(function()pcall(function()provider():PreloadAsync(fresh)end)end)end
 end)
end
-- The meshes: the egg templates and split halves (HatchDisplayScene.prewarm: also retries a load that failed on a slow
-- join), and for the Stat Egg the snack pack (as an Instance) and its runtime mesh copies.
local snackAsked=false
function Warm.meshes(id)
 pcall(function()require(script.Parent.HatchDisplayScene).prewarm()end)
 if Warm.hatchShell(id or "")=="stat"and not snackAsked then
  snackAsked=true
  pcall(function()require(script.Parent.SnackModel).warm()end)
  local pack=game:GetService("ReplicatedStorage"):FindFirstChild("SnackAssets")
  if pack then task.spawn(function()pcall(function()provider():PreloadAsync({pack})end)end)end
 end
end
-- Just in time: the Hatch eggs panel opened on, or picked, egg `id`; or the machine's crank started for it.
local lastSelect={}
function Warm.select(id)
 local kind=Warm.kindOf(id)
 if not Warm.trigger(lastSelect,kind,os.clock())then return false end
 local src=Warm.sources()
 Warm.request(Warm.imagesFor(kind,src),Warm.Chosen)
 Warm.meshes(kind)
 local shell=Warm.hatchShell(kind)
 if not rack[shell]then Warm.rackShells({shell})end
 return true
end
-- Is egg `id`'s own art in (its egg images by GetAssetFetchStatus, the egg meshes built)? Asks for it if not.
function Warm.ready(id)
 local kind=Warm.kindOf(id)
 if not kind then return true end
 local images=Warm.eggImages(kind,Warm.sources())
 -- Beta (62) code review: failed egg meshes never hold every hatch the full 0.6 s (nothing more will come)
 local state=require(script.Parent.EggPreview3D).loadState()
 local meshes=state=="ready"or state=="failed"
 if meshes and Warm.readyWith(images,function(uri)return if loaded(uri)then "Success"else "Loading"end)then return true end
 Warm.select(kind)
 return false
end
-- The background pass (once): after the game and the garden, a short settle, then every hatch image a few at a time,
-- the meshes, the Stat Egg's snack and the textured shells.
function Warm.start()
 if Warm.started then return false end
 Warm.started=true
 task.spawn(function()
  if not game:IsLoaded()then game.Loaded:Wait()end
  local waited=0
  while not workspace:FindFirstChild("EggDropLounge")and waited<Warm.GardenWait do waited+=task.wait(.5)end
  task.wait(Warm.Settle)
  local src=Warm.sources()
  local images=Warm.allImages(src)
  for index=1,#images,Warm.Batch do
   local batch=table.move(images,index,math.min(#images,index+Warm.Batch-1),1,{})
   local done=false
   Warm.request(batch,Warm.Background,function()done=true end)
   local spent=0
   repeat spent+=task.wait(Warm.Gap)until done or spent>4
  end
  Warm.meshes("stat")
  Warm.rackShells(Warm.shellTypes(src.models))
  Warm.finished=true
 end)
 return true
end
return Warm
