-- Pings (retention slice 8, artifacts/handoff-2026-12/PLAN-RETENTION.md row 8, which wins over Fable's brief
-- FABLE-BRIEFS-RETENTION 3). Shared and pure: the numbers, the queue value, the due-time rule, the client's UTC offset,
-- the launch data whitelist and the notification string ids. No service is asked here except HttpService's JSON decode.
-- Ships DARK: Onboard `pings` is off everywhere (Studio and the beta too) and, even switched on, nothing is asked or
-- queued while this place's two string ids below are nil. "We do not ask a player for permission to send a thing we
-- cannot send."
--
-- The Creator Hub notification strings (Spencer creates them, public text: Creator Hub > the experience > Engagement >
-- Notifications > Create a Notification String, then Actions > Copy Asset ID). One pair per universe. FILL IN HERE:
--   pal  "Your new pal is ready to hatch!"     (egg 1 of the nest holds the night-one pal)
--   egg  "Your Bonus Egg is ready to hatch!"   (every later nest egg)
-- Docs (2026-12-15): at most 99 characters; {experienceName} is optional (the experience's title is the notification's
-- title already); no parameters are used (a pet name is never in a ping).
local Places=require(script.Parent.Places)
local Pings={}
-- Code review 5: a conservative server-side age gate (PolicyService, docs 2026-12-15). Nothing is queued unless the
-- player's policy says immersive ads may show (13+ only) AND, when the key exists, photo-to-avatar is allowed (its docs:
-- "reflects age (for example, users under 13)"). Anything missing, false or an error: no queue (fail closed).
function Pings.policyAllows(info)
	if type(info)~="table"then return false end
	if info.AreAdsAllowed~=true then return false end
	if info.IsPhotoToAvatarAllowed~=nil and info.IsPhotoToAvatarAllowed~=true then return false end
	return true
end
Pings.MessageIds=table.freeze({
	beta=table.freeze({pal=nil,egg=nil}), -- Pocket Pals Beta, universe 10777916361 (Places.Beta)
	live=table.freeze({pal=nil,egg=nil}), -- Hatch a Handheld Pal, universe 10774758591 (Places.Live)
})
-- What a queue entry is about (the value's last digit). 0 is never written. `treat` waits for slice 11 v2 (its own string).
Pings.Kinds=table.freeze({pal=1,egg=2,treat=3})
Pings.KindNames=table.freeze({[1]="pal",[2]="egg",[3]="treat"})
-- Launch data: a label, never an identity (Invite.parseLaunch's rule). What each kind opens on a tap.
Pings.LaunchOf=table.freeze({pal="nest",egg="nest",treat="treat"})
Pings.Launches=table.freeze({nest=true,treat=true})
Pings.LaunchMax=200          -- Roblox's launch data limit (bytes)
-- The queue (PingHost): OrderedDataStore Store/Scope, key Prefix..userId, value = due minute (UTC, minutes since the
-- epoch) * 10 + kind. Written only at leave, deleted at join and by the sender (the Worker, workers/pings).
Pings.Store="Pings_v1"
Pings.Scope="global"
Pings.Prefix="u_"
-- The rules (Fable's numbers; PLAN-RETENTION row 8).
Pings.DailyCap=1             -- a ping a day (Roblox's own limit; one queue key per user)
Pings.WeeklyCap=3            -- pings queued per week (UTC weeks from Monday)
Pings.Unanswered=3           -- never 3 pings with no join between them. Structural: an entry is written only at leave and
                             -- consumed by the send, and the next join deletes what is left, so at most 1 can go out per
                             -- absence (PingHost keeps one plan per session); see PingServer.spec
Pings.QuietFrom=21           -- no ping from 21:00 ...
Pings.QuietTo=8              -- ... to 08:00, the player's local time
Pings.LateMinutes=30         -- the sender sends an entry at most this late, else deletes it unsent (the cron runs every
                             -- 15 min). With the last due at 20:30 local, a ping never lands in the quiet hours although
                             -- the entry carries no offset (the brief's 24 h stale window would allow 21:00-08:00 sends)
Pings.LastMinute=Pings.QuietFrom*60-Pings.LateMinutes -- 20:30: the latest local due minute
Pings.MinAway=3600           -- an egg already ready at leave is pinged no sooner than this after the leave
Pings.OffsetMin=-12*60       -- the UTC offset a client may report, in MINUTES (code review 3: +5:30, -3:30 and +5:45
Pings.OffsetMax=14*60        -- zones are real), a multiple of OffsetStep
Pings.OffsetStep=15
Pings.AskMax=2               -- the ask: at most twice per save ...
Pings.AskGapDays=3           -- ... at least this many game days apart ...
Pings.NoMax=2                -- ... never again after the second "No thanks"
Pings.AskSeconds=12          -- the card closes by itself (counts as not asked)

local function integer(v,low,high)return type(v)=="number"and v==v and v%1==0 and v>=low and v<=high end
Pings.integer=integer

-- Spec seam (Studio only, as Onboard.inject): {ids = {pal, egg}} stands in for this place's ids.
local injected=nil
function Pings.inject(env)
	if not game:GetService("RunService"):IsStudio()then return false end
	injected=if type(env)=="table"then table.clone(env)else nil
	return true
end
-- The string id for a kind ("pal" | "egg") on this place (placeId nil: the running place), or nil.
function Pings.messageId(kind,placeId)
	local ids
	if injected and injected.ids then ids=injected.ids
	else
		local id=if placeId==nil then game.PlaceId else placeId
		ids=if id==Places.Beta then Pings.MessageIds.beta elseif id==Places.Live then Pings.MessageIds.live else nil
	end
	local value=type(ids)=="table"and ids[kind]or nil
	return if type(value)=="string"and value~=""then value else nil
end
-- Both strings exist for this place: only then may a player be asked or queued.
function Pings.idsReady(placeId)
	return Pings.messageId("pal",placeId)~=nil and Pings.messageId("egg",placeId)~=nil
end
-- The switch AND the strings (the one gate every ask and every queue write reads). `on` (specs) stands in for the switch.
function Pings.sendable(on,placeId)
	if on==nil then
		local ok,value=pcall(function()return require(script.Parent.Onboard).on("pings")end)
		on=ok and value==true
	end
	return on==true and Pings.idsReady(placeId)
end

-- The queue key for a user id, or nil.
function Pings.key(userId)
	if not integer(userId,1,2^53)then return nil end
	return Pings.Prefix..string.format("%d",userId)
end
-- The user id in a key, or nil.
function Pings.userOf(key)
	local digits=type(key)=="string"and string.match(key,"^"..Pings.Prefix.."(%d+)$")
	local n=digits and tonumber(digits)
	return if n and integer(n,1,2^53)then n else nil
end
-- value = due minute * 10 + kind.
function Pings.encode(dueMinute,kind)
	if not integer(dueMinute,1,2^40)or not Pings.KindNames[kind]then return nil end
	return dueMinute*10+kind
end
-- -> due minute, kind | nil (junk, kind 0 or unknown)
function Pings.decode(value)
	if not integer(value,10,2^44)then return nil end
	local kind=value%10
	if not Pings.KindNames[kind]then return nil end
	return (value-kind)/10,kind
end
-- The UTC day and the (Monday) week of a minute.
function Pings.dayOfMinute(minute)return math.floor(minute/1440)end
function Pings.weekOfDay(day)return math.floor((day+3)/7)end -- 1970-01-01 was a Thursday

function Pings.validOffset(off)return integer(off,Pings.OffsetMin,Pings.OffsetMax)and off%Pings.OffsetStep==0 end
-- The client's UTC offset in minutes from DateTime's ToLocalTime() and ToUniversalTime() parts ({Year, Month, Day,
-- Hour, Minute}), rounded to the nearest 15 minutes (the parts are read a moment apart), or nil.
function Pings.offset(localParts,utcParts)
	local function parts(p)
		if type(p)~="table"then return nil end
		for _,k in ipairs({"Year","Month","Day","Hour","Minute"})do if not integer(p[k],0,100000)then return nil end end
		return p
	end
	local l,u=parts(localParts),parts(utcParts)
	if not l or not u then return nil end
	local lk,uk=l.Year*10000+l.Month*100+l.Day,u.Year*10000+u.Month*100+u.Day
	local dayDiff=if lk==uk then 0 elseif lk>uk then 1 else -1
	local minutes=dayDiff*1440+(l.Hour*60+l.Minute)-(u.Hour*60+u.Minute)
	local step=Pings.OffsetStep
	local off=math.floor(minutes/step+.5)*step
	return if Pings.validOffset(off)then off else nil
end

-- The due minute (UTC minutes since the epoch) for an egg ready at `readyAt` (s), left at `now` (s), with the player's
-- UTC `offset` in minutes: the egg's ready time (at least MinAway after the leave), moved to the next 08:00 local when it
-- falls in the night (after 20:30 or before 08:00). nil for bad input.
function Pings.due(readyAt,now,offset)
	if type(readyAt)~="number"or readyAt~=readyAt or type(now)~="number"or now~=now or not Pings.validOffset(offset)then return nil end
	local t=math.max(readyAt,now+Pings.MinAway)
	local m=math.ceil(t/60)
	local mod=(m+offset)%1440
	local open,last=Pings.QuietTo*60,Pings.LastMinute
	if mod>=open and mod<=last then return m end
	if mod<open then return m+(open-mod)end
	return m+(1440-mod)+open
end
-- The local hour:minute of a UTC minute for an offset in minutes ("08:00"), for the owner's /ping due line.
function Pings.localClock(minute,offset)
	local mod=(minute+(offset or 0))%1440
	return string.format("%02d:%02d",mod//60,mod%60)
end

-- The launch data a kind's ping carries ({"k":"nest"}), or nil.
function Pings.launchData(kind)
	local label=Pings.LaunchOf[kind]
	return if label then '{"k":"'..label..'"}'else nil
end
-- The whitelisted label in a join's LaunchData ("nest" or "treat"), or nil for anything else (an invite's, junk).
function Pings.parseLaunch(s)
	if type(s)~="string"or s==""or #s>Pings.LaunchMax then return nil end
	local ok,data=pcall(function()return game:GetService("HttpService"):JSONDecode(s)end)
	if not ok or type(data)~="table"then return nil end
	return if type(data.k)=="string"and Pings.Launches[data.k]then data.k else nil
end
return Pings
