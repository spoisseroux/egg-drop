-- The Mailbox (retention slice 10, artifacts/retention-2026-12-03/SLICE7-PLAN.md 10.4; the architect table 10.1-10.7
-- wins): a small cross-server inbox per player, for things another player's server owes this player while they are
-- offline or elsewhere. Kind-agnostic (artifacts/handoff-2026-12/PLAN-RETENTION.md: slice 11 v2 adds a `treat` kind
-- without touching the invite path): this module stores, dedupes and removes items; what an item means, and whether it
-- is paid, is the claimer's (MailHost dispatches on `k`; an unknown kind is left in the box for a later build).
--
-- Store and key: standard DataStore `Mailbox_v1` (the beta universe has its own stores), key `u_<userId>` (the user id in
-- a fixed pattern: register `u_{UserId}` for Mailbox_v1 in Creator Hub > Data Stores Manager > RTBF Deletion), and every
-- UpdateAsync transform returns (value, {userId}) so the key carries its user id. Studio: an in-memory store.
-- Value: {v = 1, items = {{op, k, from, at}, ...}}, at most Max items. `op` (at most OpLimit characters) is the item's
-- fixed id: the same op is never stored twice. Unknown keys in the value or an item are a newer build's and are kept.
--   append(userId, item)   one UpdateAsync. -> ok, "Added" | true, "AlreadyThere" (the op is stored: nothing written) |
--                          false, "Full" (Max items: the transform aborts, nothing written; the writer keeps the item
--                          owed, a full box never drops anything) | false, "Broken" (stored data malformed: never written
--                          over, logged) | false, "Invalid" | false, "Budget" (under the reserve: try later) |
--                          false, "Unavailable" (the call failed)
--   remove(userId, ops)    one UpdateAsync keeping every item whose op is not in `ops` (by op, so an append between a
--                          read and the removal is never lost). -> ok, "Removed" | true, "Nothing" | false, "Broken" |
--                          "Budget" | "Unavailable"
--   get(userId)            one GetAsync, only while the GetAsync budget is at least Reserve (the save loads keep it).
--                          -> items ({} for none), or nil and "Budget" | "Broken" | "Unavailable"
-- Every call is pcall'd; nothing here ever throws to its caller.
local RunService=game:GetService("RunService")
local Box={}
Box.__index=Box
Box.Version=1
Box.StoredV=255      -- frozen: the most `v` a later build may write
Box.StoreName="Mailbox_v1"
Box.Prefix="u_"
Box.Max=10           -- items a box holds (append refuses Full at this many)
Box.StoredLimit=64   -- frozen: the most items a stored box may hold (a later build may allow more; this one reads it)
Box.OpLimit=32       -- frozen: an op's length
Box.KindLimit=16     -- frozen: a kind's length
Box.Reserve=20       -- GetAsync / UpdateAsync budget kept for the save loads and writes
Box.IdLimit=2^53
Box.AtLimit=2^40

local function integer(v,low,high)return type(v)=="number"and v==v and v%1==0 and v>=low and v<high end
local function text(v,limit)return type(v)=="string"and #v>=1 and #v<=limit end
local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end

function Box.key(userId)
	if not integer(userId,1,Box.IdLimit)then return nil end
	return Box.Prefix..string.format("%d",userId)
end
-- Pure: is this a well-formed item? {op, k, from (a user id), at (unix s)}; extra keys allowed.
function Box.validItem(item)
	return type(item)=="table"and text(item.op,Box.OpLimit)and text(item.k,Box.KindLimit)and integer(item.from,1,Box.IdLimit)
		and integer(item.at,0,Box.AtLimit)
end
-- Pure: the tolerant view of a stored value. -> {items = {...}, broken}. nil (no key yet) is an empty box.
function Box.read(value)
	if value==nil then return {items={},broken=false}end
	if type(value)~="table"or not integer(value.v,1,Box.StoredV+1)then return {items={},broken=true}end
	local items=value.items
	if items==nil then return {items={},broken=false}end
	if type(items)~="table"then return {items={},broken=true}end
	local count=0
	for key in pairs(items)do count+=1;if type(key)~="number"then return {items={},broken=true}end end
	if count~=#items or count>Box.StoredLimit then return {items={},broken=true}end
	for _,item in ipairs(items)do if not Box.validItem(item)then return {items={},broken=true}end end
	return {items=items,broken=false}
end
function Box.find(items,op)
	for i,item in ipairs(items)do if item.op==op then return i end end
	return nil
end

-- The in-memory store (Studio and specs): UpdateAsync(key, transform) and GetAsync(key), as DataStore's.
function Box.memoryStore()
	local data,ids={},{}
	local store={data=data,ids=ids}
	function store.UpdateAsync(_,key,transform)
		local value,userIds=transform(copy(data[key]),nil)
		if value~=nil then data[key]=copy(value);ids[key]=copy(userIds)end
		return copy(data[key])
	end
	function store.GetAsync(_,key)return copy(data[key])end
	return store
end
-- The real services, opened lazily (nothing is asked of DataStoreService until a call).
function Box.realDeps()
	local store=nil
	return {
		store=function()
			if store==nil then
				store=if RunService:IsStudio()then Box.memoryStore()else game:GetService("DataStoreService"):GetDataStore(Box.StoreName)
			end
			return store
		end,
		budget=function(kind)
			if RunService:IsStudio()then return math.huge end
			return game:GetService("DataStoreService"):GetRequestBudgetForRequestType(Enum.DataStoreRequestType[kind])
		end,
		warn=warn,
	}
end
-- deps: store() -> {UpdateAsync(self, key, transform), GetAsync(self, key)}, budget(kind) ("GetAsync" | "UpdateAsync"),
-- warn(text). Box.new() with no deps uses the real services.
function Box.new(deps)
	return setmetatable({d=deps or Box.realDeps()},Box)
end
local shared=nil
function Box.shared()
	if not shared then shared=Box.new()end
	return shared
end
function Box:warn(line)
	if self.d.warn then pcall(self.d.warn,"[Mailbox] "..line)end
end
function Box:budgetOk(kind)
	if not self.d.budget then return true end
	local ok,left=pcall(self.d.budget,kind)
	return ok and type(left)=="number"and left>=Box.Reserve
end
-- One UpdateAsync with `change(view) -> value | nil (abort), outcome`. -> ok (the call ran), outcome.
function Box:update(userId,change)
	local key=Box.key(userId)
	if not key then return false,"Invalid"end
	if not self:budgetOk("UpdateAsync")then return false,"Budget"end
	local outcome="Unavailable"
	local called,problem=pcall(function()
		self.d.store():UpdateAsync(key,function(current)
			local view=Box.read(current)
			if view.broken then outcome="Broken";return nil end
			local value,result=change(view,current)
			outcome=result
			if value==nil then return nil end
			return value,{userId}
		end)
	end)
	if not called then
		self:warn("update "..key..": "..tostring(problem))
		return false,"Unavailable"
	end
	if outcome=="Broken"then self:warn(key.." is malformed: left as stored")end
	return true,outcome
end
local function rebuilt(current,items)
	local value=if type(current)=="table"then copy(current)else {}
	value.v=if integer(value.v,1,Box.StoredV+1)then value.v else Box.Version
	value.items=items
	return value
end
function Box:append(userId,item)
	if not Box.validItem(item)then return false,"Invalid"end
	local called,outcome=self:update(userId,function(view,current)
		if Box.find(view.items,item.op)then return nil,"AlreadyThere"end
		if #view.items>=Box.Max then return nil,"Full"end
		local items=copy(view.items)
		table.insert(items,copy(item))
		return rebuilt(current,items),"Added"
	end)
	if not called then return false,outcome end
	return outcome=="Added"or outcome=="AlreadyThere",outcome
end
function Box:remove(userId,ops)
	if type(ops)~="table"or #ops==0 then return true,"Nothing"end
	local drop={}
	for _,op in ipairs(ops)do if type(op)=="string"then drop[op]=true end end
	local called,outcome=self:update(userId,function(view,current)
		local items={}
		for _,item in ipairs(view.items)do if not drop[item.op]then table.insert(items,copy(item))end end
		if #items==#view.items then return nil,"Nothing"end
		return rebuilt(current,items),"Removed"
	end)
	if not called then return false,outcome end
	return outcome=="Removed"or outcome=="Nothing",outcome
end
function Box:get(userId)
	local key=Box.key(userId)
	if not key then return nil,"Invalid"end
	if not self:budgetOk("GetAsync")then return nil,"Budget"end
	local called,value=pcall(function()return self.d.store():GetAsync(key)end)
	if not called then
		self:warn("get "..key..": "..tostring(value))
		return nil,"Unavailable"
	end
	local view=Box.read(value)
	if view.broken then self:warn(key.." is malformed: left as stored");return nil,"Broken"end
	return copy(view.items)
end
return Box
