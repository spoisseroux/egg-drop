-- Invites (retention slice 7, artifacts/retention-2026-12-03/SLICE7-PLAN.md 7.1, its Fable calls and the architect table
-- 7.1-7.7, which wins). Shared and pure: the client's prompt labels, the server's join read and the `invite` analytics
-- action's whitelist. Slice 7 pays nothing: no Friend Egg, no Mailbox, no reward copy (that is slice 10).
--
-- Identity comes ONLY from Player:GetJoinData().ReferredByPlayerId (server), taken through Invite.refOf. LaunchData can be
-- forged by anyone, so it is an analytics label and never an identity (Invite.parseLaunch: a whitelist, nothing else).
--
-- The Creator Hub notification string (Spencer creates it: Creator Hub > the experience > Engagement > Notifications >
-- Create a Notification String, the text containing {experienceName}, then Actions > Copy Asset ID). FILL IN HERE, one id
-- per universe; nil leaves ExperienceInviteOptions.InviteMessageId unset, so Roblox's default text is used.
local Places=require(script.Parent.Places)
local Invite={}
Invite.MessageIds=table.freeze({
	beta=nil, -- Pocket Pals Beta, universe 10777916361 (Places.Beta)
	live=nil, -- Hatch a Handheld Pal, universe 10774758591 (Places.Live)
})
-- Where an invite was offered (the prompt's LaunchData `w`, and field 2 of the client's stages). Fable's optional fourth
-- offer (`daily`, the friends board's empty state) is not built in this slice.
Invite.Where=table.freeze({pal=true,park=true,menu=true})
-- What the client may report (the server logs `joined` and `recorded` itself).
Invite.ClientStages=table.freeze({shown=true,sent=true,closed=true})
Invite.StageCap=6        -- each client stage at most this many times a session (the server's cap)
Invite.MaxRecipients=20  -- `n` on a client report, 0..this
Invite.IdLimit=2^53      -- a user id is a positive integer below this
Invite.LaunchKind="inv"
Invite.LaunchMax=200     -- Roblox's LaunchData limit (characters)

-- The notification string's asset id for this place, or nil (Roblox's default text).
function Invite.messageId(placeId)
	local id=if placeId==Places.Beta then Invite.MessageIds.beta elseif placeId==Places.Live then Invite.MessageIds.live else nil
	return if type(id)=="string"and id~=""then id else nil
end
-- The prompt's LaunchData for an offer: {"k":"inv","w":"<where>"} (no user id: a label only), or nil for an unknown place.
function Invite.launchData(where)
	if not Invite.Where[where]then return nil end
	return '{"k":"'..Invite.LaunchKind..'","w":"'..where..'"}'
end
-- The whitelisted label in a join's LaunchData (`pal`, `park` or `menu`), or nil for anything else.
function Invite.parseLaunch(s)
	if type(s)~="string"or s==""or #s>Invite.LaunchMax then return nil end
	local ok,data=pcall(function()return game:GetService("HttpService"):JSONDecode(s)end)
	if not ok or type(data)~="table"or data.k~=Invite.LaunchKind then return nil end
	return if type(data.w)=="string"and Invite.Where[data.w]then data.w else nil
end
-- Pure: is `id` a real user id (a positive integer below 2^53)?
function Invite.validId(id)
	return type(id)=="number"and id==id and id%1==0 and id>0 and id<Invite.IdLimit
end
-- The inviter on a join, from GetJoinData's table: -> inviterId, or nil and a reason: "none" (no referral: missing or 0),
-- "self" (the player's own id), "bad" (anything that is not a user id).
function Invite.refOf(joinData,selfId)
	local raw=type(joinData)=="table"and joinData.ReferredByPlayerId or nil
	if raw==nil or raw==0 then return nil,"none"end
	if not Invite.validId(raw)then return nil,"bad"end
	if raw==selfId then return nil,"self"end
	return raw,nil
end
-- The `invite` client action ({stage, where, n}): -> {stage, where, n} with n a whole number 0..MaxRecipients, or nil.
function Invite.clientEvent(value)
	if type(value)~="table"then return nil end
	local stage,where,n=value.stage,value.where,value.n
	if type(stage)~="string"or not Invite.ClientStages[stage]then return nil end
	if type(where)~="string"or not Invite.Where[where]then return nil end
	if n==nil then n=0 end
	if type(n)~="number"or n~=n or n%1~=0 or n<0 or n>Invite.MaxRecipients then return nil end
	return {stage=stage,where=where,n=n}
end
-- The `Invite` event (value, fields) for a client stage: the value is the recipients for `sent`, else 1.
function Invite.clientFields(e)
	return if e.stage=="sent"then math.max(1,e.n)else 1,{e.stage,e.where}
end
return table.freeze(Invite)
