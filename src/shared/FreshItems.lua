-- NEW until tapped (Spencer, 2026-11-29: "if we had a new color, or new item make sure it has the badge until we
-- click it"; artifacts/qa-2026-11-29-beta55/PLAN-ONE-ENTRY.md). The save keeps `rack.fresh`, an array of keys for
-- things newly owned and not yet tapped, oldest first, capped. Pure: no services, no instances.
--   outfit:<petId>:<itemId>   a wearable row (outfits are owned per pet; ids repeat across pets)
--   toy:<toyId>               a toy
--   toyskin:<skinId>          a toy colour
--   paint:<colourId>          a paint colour
--   mat:<finishId>            a paint finish (Shine)
--   charm:<charmId>           a charm
-- Unknown prefixes are kept (a later build's keys survive a rollback: the rack header rule).
local Fresh={}
Fresh.Cap=48
Fresh.MaxKey=80
Fresh.Batch=16 -- keys per seen send
Fresh.SendEvery=1 -- seconds between seen sends (client)
Fresh.Kinds=table.freeze({"outfit","toy","toyskin","paint","mat","charm"})

local function ok(part)return type(part)=="string"and part~=""end
function Fresh.outfit(petId,itemId)return if ok(petId)and ok(itemId)then "outfit:"..petId..":"..itemId else nil end
function Fresh.toy(id)return if ok(id)then "toy:"..id else nil end
function Fresh.toySkin(id)return if ok(id)then "toyskin:"..id else nil end
function Fresh.paint(id)return if ok(id)then "paint:"..id else nil end
function Fresh.mat(id)return if ok(id)then "mat:"..id else nil end
function Fresh.charm(id)return if ok(id)then "charm:"..id else nil end

-- A key the save may hold: a string of 3..MaxKey characters with a "kind:" prefix.
function Fresh.valid(key)
 return type(key)=="string"and #key>=3 and #key<=Fresh.MaxKey and string.find(key,"^%w+:.")~=nil
end
-- Tolerant read: whatever is there, as a clean array (invalid entries and repeats dropped, the newest Cap kept).
-- Never errors on a malformed field: a bad `fresh` must never refuse an egg.
function Fresh.read(rack)
 local raw=type(rack)=="table"and rack.fresh or nil
 local result,seen={},{}
 if type(raw)~="table"then return result end
 for _,key in ipairs(raw)do
  if Fresh.valid(key)and not seen[key]then seen[key]=true;table.insert(result,key)end
 end
 while #result>Fresh.Cap do table.remove(result,1)end
 return result
end
-- A new list: `list` with `keys` added at the end (a key already listed moves to the end), the oldest dropped past Cap.
function Fresh.push(list,keys)
 local result=table.clone(type(list)=="table"and list or {})
 for _,key in ipairs(type(keys)=="table"and keys or {})do
  if Fresh.valid(key)then
   local at=table.find(result,key);if at then table.remove(result,at)end
   table.insert(result,key)
  end
 end
 while #result>Fresh.Cap do table.remove(result,1)end
 return result
end
-- A new list without `keys` (an array or a {key=true} set).
function Fresh.remove(list,keys)
 local drop={}
 if type(keys)=="table"then
  for k,v in pairs(keys)do
   if type(k)=="number"and type(v)=="string"then drop[v]=true elseif type(k)=="string"and v==true then drop[k]=true end
  end
 end
 local result={}
 for _,key in ipairs(type(list)=="table"and list or {})do if not drop[key]then table.insert(result,key)end end
 return result
end
-- {key=true} for the keys in `list` not in `hidden` ({key=true}, the keys tapped this session).
function Fresh.set(list,hidden)
 local result={}
 for _,key in ipairs(type(list)=="table"and list or {})do
  if type(key)=="string"and not(type(hidden)=="table"and hidden[key])then result[key]=true end
 end
 return result
end
-- What a hatching save owns, as {key=true} (the server's one hook, PLAN-ONE-ENTRY "Revised": before vs after a write).
-- Tolerant: a malformed part owns nothing. petWearables[pet].owned (outfit:<pet>:<item>), toyUnlocks (toy:),
-- rack.toy.owned (toyskin:), rack.paint.owned (paint:), rack.paint.mats (mat:), charmUnlocks (charm:, account-wide).
function Fresh.owned(state)
 local result={}
 if type(state)~="table"then return result end
 local function flags(map,make)
  if type(map)~="table"then return end
  for id,v in pairs(map)do if v==true then local key=make(id);if key then result[key]=true end end end
 end
 if type(state.petWearables)=="table"then
  for pet,row in pairs(state.petWearables)do
   if type(row)=="table"and type(row.owned)=="table"then
    for _,item in ipairs(row.owned)do local key=Fresh.outfit(pet,item);if key then result[key]=true end end
   end
  end
 end
 flags(state.toyUnlocks,Fresh.toy)
 local rack=state.rack
 if type(rack)=="table"then
  if type(rack.toy)=="table"then flags(rack.toy.owned,Fresh.toySkin)end
  if type(rack.paint)=="table"then flags(rack.paint.owned,Fresh.paint);flags(rack.paint.mats,Fresh.mat)end
 end
 flags(state.charmUnlocks,Fresh.charm)
 return result
end
-- A small state-shaped copy of just what Fresh.owned reads (taken before a write mutates the save in place).
function Fresh.snapshot(state)return {__fresh=Fresh.owned(state)}end
-- The keys owned in `after` and not in `before` (states, or a Fresh.snapshot for `before`), sorted, valid only: a
-- duplicate or a refund adds no row, so it adds no key.
function Fresh.diff(before,after)
 local old=if type(before)=="table"and type(before.__fresh)=="table"then before.__fresh else Fresh.owned(before)
 local result={}
 for key in pairs(Fresh.owned(after))do if not old[key]and Fresh.valid(key)then table.insert(result,key)end end
 table.sort(result)
 return result
end
-- True when any key in `set` starts with `prefix` (e.g. "outfit:pip:" for the pet's Outfit tab).
function Fresh.anyPrefix(set,prefix)
 if type(set)~="table"or type(prefix)~="string"then return false end
 for key in pairs(set)do if string.sub(key,1,#prefix)==prefix then return true end end
 return false
end
return Fresh
