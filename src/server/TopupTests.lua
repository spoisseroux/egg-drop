-- Batch 2 lane C owner tests (beta place or Studio; init.server's owner block, replies through TestReply):
--   /rarelook             the rare look's switch, the level top-up's, the store's x3 listing, and the shown pet's
--                         rarest worn thing and the tier the garden twinkles it at (RareLook, the published token)
--   /level <stat> <n>     the shown pet's stat at exactly level n (HatchProgress.betaLevel): 75 / 99 name pieces, the
--                         medal on the name and the level-99 line (a crossing of 99 sends it once)
--   /store hatch3 own     Hatch x3 as if bought, this session only (2026-12-19: only /unlockall gave the pass, and that
--                         owns every pick too, so the x3 button could never be seen); "unown" takes it back
-- Pure parsers and words; the caller does the write and the reply.
local Shared=game:GetService("ReplicatedStorage").Shared
local Tests={}

-- -> {kind="rarelook"} | {kind="level", stat, n} | {kind="own", value} | nil (not one of these).
function Tests.parse(message)
	if type(message)~="string"then return nil end
	local lower=string.lower(message)
	if string.match(lower,"^%s*/rarelook%s*$")then return {kind="rarelook"}end
	local verb=string.match(lower,"^%s*/store%s+hatch3%s+(%a+)%s*$")
	if verb=="own"or verb=="unown"then return {kind="own",value=verb=="own"}end
	local stat,n=string.match(lower,"^%s*/level%s+(%a+)%s+(%d+)%s*$")
	if stat then
		local Stats=require(Shared.StatCatalog)
		n=tonumber(n)
		if not Stats.ById[stat]or not n or n<1 or n>Stats.MaxLevel then return {kind="level",bad=true}end
		return {kind="level",stat=stat,n=n}
	end
	if string.match(lower,"^%s*/level%f[%A]")then return {kind="level",bad=true}end
	return nil
end
-- The /rarelook line. switches: {rarelook, topup, hatch3} (booleans); token: the shown pet's appearance (the public
-- PetAppearance entry); petId.
function Tests.describe(switches,petId,token)
	local RareLook=require(Shared.RareLook)
	local function onOff(v)return if v==true then "on"else "off"end
	local parts={"[RareLook] rarelook "..onOff(switches.rarelook),"levels topup "..onOff(switches.topup),"store hatch3 "..onOff(switches.hatch3)}
	local rarest=RareLook.of(petId,token)
	if rarest then
		local signal=RareLook.signal(rarest.tier,nil,false,nil)
		table.insert(parts,tostring(petId)..": rarest "..tostring(rarest.name).." ("..rarest.kind..", "..rarest.tier..")"
			..(if signal then ", twinkles as "..signal else ", no twinkle (Glimmer's own look)"))
	else
		table.insert(parts,tostring(petId)..": nothing Epic or rarer worn")
	end
	return table.concat(parts,"; ")
end
return Tests
