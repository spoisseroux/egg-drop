-- The invite record (retention slice 7, artifacts/retention-2026-12-03/SLICE7-PLAN.md 7.3 and the architect table 7.3,
-- 7.4, which wins) and the Friend Egg's save half (slice 10, the plan's 10.1-10.5 and "Save fields"; the architect table
-- 10.1-10.7 wins). Pure, no service: the one writer is HatchProgress (Hatching.inviteRecord, inviteCredit, inviteSent,
-- mailClaim, betaInviteAge, and RackState.apply's `friend` bank spend), from InviteHost and MailHost.
-- Save, one optional top-level field of the hatching save, NEVER part of HatchProgress.valid (slice 6's architect rule 1:
-- no validator, no acquire sanitize, no SliceH list edit) and never repaired at load:
--   invite = {v = 1, by = <inviter userId>, at = <unix s>, day = "<game day>", f = <0|1: friends at the join>,   slice 7
--             paid = <bits: me = 1 (the invitee's own egg), sent = 2 (the inviter's egg is in their Mailbox)>,  slice 10
--             eggs = <0..Cap: banked Friend Eggs, either side>, got = {<inviteeId>, ...} (the inviter's paid friends,
--             at most GotCap, the permanent receipt for `inv:` ops), gotDay = "<game day of the last claim>"}
-- An inviter who was never invited holds only the slice 10 keys (no `by`/`at`): a record may still be written on such a
-- field (its other keys kept), never on one that holds `by` or `at` (even a malformed one: a newer build's data).
-- Architect 10.1: no `mail` ring; `got` decides a replayed op the same way every time. 10.2: the invitee appends first,
-- then sets one `sent` bit (no `dlv`). 10.3: the send waits for a game day after the record's AND 16 h after `at`.
-- 10.4: a full bank (eggs == Cap) leaves `paid.me` clear (owed).
-- State.read is total and FAILS CLOSED: a bad `by` or `at` is "no invite" (nothing is ever paid on the invitee's side),
-- a bad `f` reads 0 (not friends), a bad `day` reads nil (never sends), a bad `paid` reads every bit set (never paid or
-- sent twice), a bad `eggs` reads 0, a bad `got` reads full (no more inviter rewards), a bad `gotDay` reads as today
-- (the next claim write repairs it to today: it pays the day after). Unknown keys (and unknown `paid` bits) are a newer
-- build's data and are kept on every write.
local State={}
State.Version=1
State.IdLimit=2^53
State.AtLimit=2^40 -- unix seconds, far past any real clock (frozen)
-- Slice 10
State.Bits=table.freeze({me=1,sent=2})
State.AllBits=3
State.PaidLimit=2^31-1 -- frozen
State.Cap=9            -- banked Friend Eggs at most (a credit or claim past it waits: owed)
State.StoredCap=255    -- frozen: the most a later build may bank
State.GotCap=3         -- inviter rewards ever (Fable's banner: "Up to 3 friends")
State.GotLimit=16      -- frozen: the most ids a stored `got` may hold
State.SendSeconds=16*3600 -- architect 10.3: 16 h after the record, and a later game day
State.AgeDays=7        -- the invitee's account age (days) before the inviter's egg is sent (younger: owed)
State.FriendWait=7*86400 -- an op whose pair is not friends waits this long at claim, then is refused (notFriends)
State.Kind="inv"       -- the Mailbox item kind (Mailbox.lua is kind-agnostic)
State.OpPrefix="inv:"

local function integer(v,low,high)return type(v)=="number"and v==v and v%1==0 and v>=low and v<high end
function State.validId(id)return integer(id,1,State.IdLimit)end
function State.validAt(at)return integer(at,0,State.AtLimit)end
local function validDay(day)return type(day)=="string"and #day>=1 and #day<=16 and tonumber(day)~=nil end
local function dayNumber(day)
	local n=tonumber(day)
	return if n and n==n and n%1==0 and math.abs(n)<1e9 then n else nil
end
State.dayNumber=dayNumber

-- The tolerant view: {present (anything is stored), by, at, day, f (0|1), broken (no valid record of this save's own
-- inviter), writable (absent or a table: a write may go there), paid, eggs, got (list), gotFull, gotDay (number), gotDayBad}.
function State.read(state)
	local raw=type(state)=="table"and state.invite or nil
	if raw==nil then return {present=false,f=0,broken=false,writable=true,paid=0,eggs=0,got={},gotFull=false}end
	if type(raw)~="table"then
		return {present=true,f=0,broken=true,writable=false,paid=State.AllBits,eggs=0,got={},gotFull=true,gotBad=true}
	end
	local out={present=true,f=0,broken=false,writable=true,paid=0,eggs=0,got={},gotFull=false}
	if State.validId(raw.by)and State.validAt(raw.at)then out.by,out.at=raw.by,raw.at else out.broken=true end
	if validDay(raw.day)then out.day=raw.day end
	if raw.f==1 then out.f=1 end
	-- slice 10
	if raw.paid~=nil then
		if integer(raw.paid,0,State.PaidLimit+1)then out.paid=raw.paid else out.paid=State.AllBits;out.paidBad=true end
	end
	if raw.eggs~=nil then
		if integer(raw.eggs,0,State.StoredCap+1)then out.eggs=raw.eggs else out.eggsBad=true end
	end
	if raw.got~=nil then
		local got=raw.got
		local ok=type(got)=="table"
		if ok then
			local count=0
			for key in pairs(got)do count+=1;if type(key)~="number"then ok=false end end
			if ok and(count~=#got or count>State.GotLimit)then ok=false end
			if ok then for _,id in ipairs(got)do if not State.validId(id)then ok=false end end end
		end
		-- malformed: reads full wherever it guards a payout (the line, capped); a claim decides `wait` (review 2)
		if ok then out.got=table.clone(got)else out.gotFull=true;out.gotBad=true end
	end
	if #out.got>=State.GotCap then out.gotFull=true end
	if raw.gotDay~=nil then
		local day=if validDay(raw.gotDay)then dayNumber(raw.gotDay)else nil
		if day then out.gotDay=day else out.gotDayBad=true end
	end
	return out
end
-- Does the field hold a record (or anything that may be one)? A record is never written over it.
function State.recorded(state)
	local raw=type(state)=="table"and state.invite or nil
	if raw==nil then return false end
	return type(raw)~="table"or raw.by~=nil or raw.at~=nil
end
-- Pure: was this join a brand-new save (architect review 7.4)? profile.newSave (no record for the key before this join,
-- PlayerProgress.load; promoted on a reload, init.server) and not a failed load.
function State.newSave(profile)
	return type(profile)=="table"and profile.newSave==true and not profile.loadFailed
end
-- The record, inside the write: c = {by, at, day, f}. Refused AlreadyRecorded when the field holds a record (re-checked
-- inside the write: never two, `by` immutable), InvalidInvite for a bad candidate. -> ok, reason.
function State.record(state,c)
	if type(state)~="table"then return false,"InvalidInvite"end
	if State.recorded(state)then return false,"AlreadyRecorded"end
	if type(c)~="table"or not State.validId(c.by)or not State.validAt(c.at)or not validDay(c.day)then return false,"InvalidInvite"end
	-- slice 10: an inviter-only field (eggs, got, gotDay, no record) keeps its keys
	local field=if type(state.invite)=="table"then table.clone(state.invite)else {}
	field.v=if integer(field.v,1,256)then field.v else State.Version
	field.by,field.at,field.day,field.f=c.by,c.at,c.day,if c.f==1 then 1 else 0
	state.invite=field
	return true
end
-- Beta place or Studio only (Hatching.betaInviteClear): drop the field (a test save can record again).
function State.clear(state)
	if type(state)~="table"or state.invite==nil then return false,"NoInvite"end
	state.invite=nil
	return true
end

-- ── Slice 10: the Friend Egg ───────────────────────────────────────────────────────────────────────────────────────
-- The field for a write (a copy, unknown keys kept), or nil when it is not a table (never written over).
local function fieldOf(state)
	local raw=state.invite
	if raw==nil then return {v=State.Version}end
	if type(raw)~="table"then return nil end
	local field=table.clone(raw)
	if field.got~=nil and type(field.got)=="table"then field.got=table.clone(field.got)end
	return field
end
local function has(paid,bit)return bit32.band(paid,bit)~=0 end
State.has=has

-- The invitee's own egg ("at Tutorial complete", plan 10.2). ctx = {graduated, friends (true | false | nil: not asked)}.
-- -> "credit" | nil, why ("none": no record, "paid", "young": not graduated, "friends": not friends at the join and
-- not now (ask or wait), "full": the bank is full (paid.me stays clear, architect 10.4)).
function State.creditDue(view,ctx)
	if type(view)~="table"or not view.by then return nil,"none"end
	if has(view.paid,State.Bits.me)then return nil,"paid"end
	if type(ctx)~="table"or ctx.graduated~=true then return nil,"young"end
	if view.f~=1 and ctx.friends~=true then return nil,"friends"end
	if view.eggs>=State.Cap then return nil,"full"end
	return "credit"
end
-- Inside the write (Hatching.inviteCredit): c = {by (frozen: the record it was decided on), friends (true when the
-- pair were friends at the decision), graduated (read inside the write by the caller)}. -> ok, reason.
--   NoInvite / Changed (the record is not `by` any more) / AlreadyPaid / NotGraduated / NotFriends / Full
function State.credit(state,c)
	if type(state)~="table"or type(c)~="table"then return false,"NoInvite"end
	local view=State.read(state)
	if not view.by or not view.writable then return false,"NoInvite"end
	if view.by~=c.by then return false,"Changed"end
	if has(view.paid,State.Bits.me)then return false,"AlreadyPaid"end
	if c.graduated~=true then return false,"NotGraduated"end
	if view.f~=1 and c.friends~=true then return false,"NotFriends"end
	if view.eggs>=State.Cap then return false,"Full"end
	local field=fieldOf(state)
	field.paid=bit32.bor(view.paid,State.Bits.me)
	field.eggs=view.eggs+1
	state.invite=field
	return true
end
-- The inviter's egg (plan 10.3, architect 10.3): is the send due on `today` (a day string or number) at `now`? The
-- record's own game day must be behind today AND `at` 16 h back. -> true | nil, why ("none", "sent", "day", "hours").
-- The account age and the friend check are the host's (they are not save facts).
function State.sendDue(view,today,now)
	if type(view)~="table"or not view.by then return nil,"none"end
	if has(view.paid,State.Bits.sent)then return nil,"sent"end
	local t,d=dayNumber(today),dayNumber(view.day)
	if not t or not d or t<=d then return nil,"day"end
	if type(now)~="number"or now-view.at<State.SendSeconds then return nil,"hours"end
	return true
end
-- Inside the write (Hatching.inviteSent), AFTER the Mailbox append (architect 10.2): c = {by}. -> ok, reason
-- (NoInvite / Changed / AlreadySent).
function State.markSent(state,c)
	if type(state)~="table"or type(c)~="table"then return false,"NoInvite"end
	local view=State.read(state)
	if not view.by or not view.writable then return false,"NoInvite"end
	if view.by~=c.by then return false,"Changed"end
	if has(view.paid,State.Bits.sent)then return false,"AlreadySent"end
	local field=fieldOf(state)
	field.paid=bit32.bor(view.paid,State.Bits.sent)
	state.invite=field
	return true
end
-- The inviter's Mailbox item for this invitee (one op per invitee, ever: the Mailbox dedupes on it).
function State.item(inviteeId,now)
	return {op=State.OpPrefix..string.format("%d",inviteeId),k=State.Kind,from=inviteeId,at=math.floor(now)}
end

-- One `inv:` op at claim (plan 10.5's table with architect 10.1: no ring, `got` is the receipt). Pure. view: State.read;
-- item {op, from, at}; friends: the pair's answer at the claim, tri-state (review 1): true, false (IsFriendsWithAsync said
-- no) or nil (unknown: the call failed or was not asked); today a day number; now unix s; selfId the claimer. -> outcome:
--   dup         `from` is in `got` (or is the claimer)                  remove
--   wait        `got` is malformed (review 2: never pays, never drops)  leave it
--   capped      `got` holds GotCap                                      remove
--   waitDaily   a claim already paid today (gotDay == today, or bad)    leave it (it pays on a later day)
--   wait        not friends yet (the op younger than FriendWait), or    leave it
--               the answer unknown (an error never drops an owed egg)
--   notFriends  an explicit "not friends", FriendWait or older          remove
--   full        the bank holds Cap                                      leave it
--   claimed     eggs + 1, `from` into `got`, gotDay = today             remove
State.Removes=table.freeze({dup=true,capped=true,notFriends=true,claimed=true})
function State.decide(view,item,friends,today,now,selfId)
	if item.from==selfId or table.find(view.got,item.from)then return "dup"end
	if view.gotBad then return "wait"end
	if view.gotFull or #view.got>=State.GotCap then return "capped"end
	if view.gotDayBad or(view.gotDay~=nil and today~=nil and view.gotDay>=today)then return "waitDaily"end
	if friends~=true then
		return if friends==false and type(item.at)=="number"and now-item.at>=State.FriendWait then "notFriends"else "wait"
	end
	if view.eggs>=State.Cap then return "full"end
	return "claimed"
end
-- Inside the claim write (Hatching.mailClaim): c = {items = {{op, from, at}, ...} (the Mailbox's `inv:` items, frozen),
-- friends = {[tostring(from)] = true | false} (missing: unknown), day (the game day string), now, self (the claimer's user id)}.
-- -> ok, info = {decisions = {{op, from, outcome}, ...}, changed} | false, "NoChange" (nothing to write: every op is a
-- removal by receipt or waits) | false, "InvalidClaim". A field that is not a table is never written: every op reads
-- capped (fails closed). A bad gotDay is repaired to today in the write (so it pays from the next day).
function State.claim(state,c)
	if type(state)~="table"or type(c)~="table"or type(c.items)~="table"then return false,"InvalidClaim"end
	local today=dayNumber(c.day)
	if not today or type(c.now)~="number"then return false,"InvalidClaim"end
	local view=State.read(state)
	local decisions={}
	local changed=false
	for _,item in ipairs(c.items)do
		if type(item)=="table"and type(item.op)=="string"and State.validId(item.from)then
			local answer=if type(c.friends)=="table"then c.friends[string.format("%d",item.from)]else nil
			local friends=if answer==true then true elseif answer==false then false else nil
			local outcome=State.decide(view,item,friends,today,c.now,c.self)
			if outcome=="claimed"then
				view.eggs+=1
				table.insert(view.got,item.from)
				if #view.got>=State.GotCap then view.gotFull=true end
				view.gotDay=today;view.gotDayBad=nil
				changed=true
			end
			table.insert(decisions,{op=item.op,from=item.from,outcome=outcome})
		end
	end
	local repair=view.gotDayBad==true and view.writable
	if not view.writable or(not changed and not repair)then return false,"NoChange",decisions end
	local field=fieldOf(state)
	if changed then
		field.eggs=view.eggs
		field.got=view.got
		field.gotDay=tostring(today)
	else
		field.gotDay=tostring(today) -- the repair only: waits today, pays from tomorrow
	end
	state.invite=field
	return true,{decisions=decisions,changed=changed}
end

-- The rack's `friend` bank (RackState.apply, bank "friend", the Outfit Egg only): one banked Friend Egg.
function State.canSpend(state)
	local view=State.read(state)
	return view.writable and view.eggs>=1
end
function State.spend(state)
	if not State.canSpend(state)then return false,"NoFreeEgg"end
	local view=State.read(state)
	local field=fieldOf(state)
	field.eggs=view.eggs-1
	state.invite=field
	return true
end
-- The latest source of a banked egg (the snapshot's name): the last friend the inviter was paid for, else this save's
-- own inviter once its egg was credited. -> a user id or nil.
function State.source(view)
	if #view.got>0 then return view.got[#view.got]end
	if view.by and has(view.paid,State.Bits.me)then return view.by end
	return nil
end
-- The snapshot (`public.invite`): {eggs, line (the offers' egg line: the switch on and fewer than GotCap paid), from?
-- (a display name the host resolved, or nil)}. nil while the switch is off and nothing is banked (a banked egg stays
-- spendable and shown with the switch off, the days bank's rule).
function State.public(state,on,fromName)
	local view=State.read(state)
	if not on and view.eggs<1 then return nil end
	return {eggs=math.min(view.eggs,State.StoredCap),line=on==true and not view.gotFull,
		from=if type(fromName)=="string"and fromName~=""then fromName else nil}
end
-- Test command (`/invite age`, beta place or Studio, owner): the record's `at` 16 h back and its day one back, so the
-- send is due at the next check. -> ok, reason.
function State.betaAge(state)
	local view=State.read(state)
	if not view.by or not view.writable then return false,"NoInvite"end
	local field=fieldOf(state)
	field.at=math.max(0,view.at-State.SendSeconds)
	local d=dayNumber(view.day)
	if d then field.day=tostring(d-1)end
	state.invite=field
	return true
end

-- The owner's beta commands: "/invite from <userId or player name> [returning]", "/invite clear" and (slice 10)
-- "/invite age". -> {kind = "from", who = number|string, returning = bool} | {kind = "clear"} | {kind = "age"} | nil.
function State.parse(message)
	if type(message)~="string"or #message>80 then return nil end
	local text=string.lower(message)
	if string.match(text,"^%s*/invite%s+clear%s*$")then return {kind="clear"}end
	if string.match(text,"^%s*/invite%s+age%s*$")then return {kind="age"}end
	local who,rest=string.match(message,"^%s*/[Ii][Nn][Vv][Ii][Tt][Ee]%s+[Ff][Rr][Oo][Mm]%s+(%S+)%s*(%a*)%s*$")
	if not who then return nil end
	rest=string.lower(rest or "")
	if rest~=""and rest~="returning"then return nil end
	local id=tonumber(who)
	return {kind="from",who=if id and id==id and id%1==0 then id else who,returning=rest=="returning"}
end
return State
