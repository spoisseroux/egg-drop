-- Server-wide rare hatch (2026-11-30). Spencer: "something quick to build and push to live is server wide rare hatch
-- notifications etc". When a player hatches something rare from an egg, every player in the server who may see random
-- egg odds reads one coloured chat line, e.g. "✨ Sky hatched an EPIC Pebble Charm! (1.961%)", and a short star burst
-- pops over the hatcher's character. Live and beta alike (never gated to a place id).
-- Pure and shared: the rule, the words, the queue and the switch's values. The server (HatchAnnounceHost) decides and
-- sends; the client (HatchAnnounceClient) only formats what the server sent and draws the burst.
--
--   what announces  a random roll (never a restricted player's fixed pick, never a replay, never a duplicate Names
--                   piece) whose exact chance, read from the odds the egg showed before the roll, is
--                     <= TopMaxPercent (8%) at the Epic or Sparkle tier, or
--                     <= AnyMaxPercent (8%) at the Rare tier and up (the Names Egg's Rare at 1.2%).
--                   Spencer 2026-12-01 ("i pulled a rare and it didnt show up in chat? bc it was only 7% rare? ... with
--                   only 12 people per server it shouldnt fill that bad?"): was 5% / 2%, so the daily racks' Rares (about
--                   4.5 to 11%) stayed quiet; now those at 8% or rarer say it too. The Snack Egg's Feast (10%, with pity),
--                   Rares above 8%, and Epic or Sparkle on a pool the player has nearly emptied (a 30% "Epic") stay quiet.
--                   The limits below still cap a server at 6 lines a minute.
--   the line        UICopy rareHatch.say.<word> with {player} (the server's DisplayName), {item} (rareHatch.item.<kind>
--                   over the catalogue name) and {chance} (OddsText.precise: "1%", "0.4%", "2.152%").
--   the limits      per player: one line every PlayerGap (20 s), the rarest held one winning; each line waits Hold
--                   (7 s) after its hatch so the hatcher's own reveal comes first. Per server: one line every
--                   ServerGap (4 s) and at most ServerMax (6) a ServerWindow (60 s). A held line older than Stale is
--                   dropped.
--   the switches    FeatureFlags.RareHatchAnnounce (the build kill switch, default on) and ConfigService
--                   `rare_hatch_say` = false (HatchAnnounceConfig, no publish needed). Missing or malformed = on.
-- Slice R1 (artifacts/handoff-2026-12/PLAN-G2-M1-R1.md R1, FABLE-BRIEFS 3): the word `glimmer` (the Paint Egg's Glimmer
-- finish, a flat 0.2%: always eligible), and any rarity this build does not know is read as legendary ("sparkle"),
-- never dropped. Two more switches on the same publisher, each its own workspace attribute (Announce.Extras):
--   party   rare_hatch_party: the garden celebrates on every viewer's client (RareHatchParty, from the same packet;
--           no wire change). `/rarehatch party on|off|clear`.
--   share   rare_hatch_share: the hatcher's Photo pill after an Epic, Sparkle or Glimmer hatch (RarePhoto).
--           `/rarehatch share on|off|clear`.
-- Both: a ConfigService boolean decides; missing or malformed is ON in the beta place and in Studio and OFF on the live
-- place (the V1 `guests` pattern, Alive.BetaDefaults); a place that is neither keeps both closed.
local RunService=game:GetService("RunService")
local Flags=require(script.Parent.FeatureFlags)
local Odds=require(script.Parent.OddsText)
local Places=require(script.Parent.Places)
local Announce={}

Announce.Remote="HatchAnnounce" -- ReplicatedStorage.Remotes, S->C: the packet below
Announce.Attribute="RareHatch_on"
Announce.Key="rare_hatch_say"
Announce.TopMaxPercent=8
Announce.AnyMaxPercent=8
Announce.Hold=7
Announce.PlayerGap=20
Announce.ServerGap=4
Announce.ServerMax=6
Announce.ServerWindow=60
Announce.Stale=45
Announce.MaxName=40   -- a DisplayName's length (DashAnnounce.MaxName)
Announce.MaxItem=60   -- a catalogue name's length
-- The rarity words the game's tiers map to (UICopy rarity.legendary is "Sparkle"; PaintRack's sparkle tier is "legendary").
Announce.Words=table.freeze({common="common",uncommon="uncommon",rare="rare",epic="epic",legendary="sparkle",sparkle="sparkle",
	glimmer="glimmer"})
Announce.Top=table.freeze({epic=true,sparkle=true,glimmer=true})
Announce.Said=table.freeze({rare=true,epic=true,sparkle=true,glimmer=true}) -- the words rareHatch.say has a line for
-- The item phrases (rareHatch.item.<kind>); anything else reads rareHatch.item.item ("{name}").
Announce.Kinds=table.freeze({outfit=true,toy=true,plate=true,ball=true,colour=true,mat=true,charm=true,name=true,item=true})
-- The burst's colour per word (the reveal's Rare violet, the garden gold for Sparkle).
Announce.Colours=table.freeze({rare=Color3.fromHex("#8E7CFF"),epic=Color3.fromHex("#E845C8"),sparkle=Color3.fromHex("#FFD66B"),
	glimmer=Color3.fromHex("#9FF3E6")})
Announce.ChatColours=table.freeze({rare="#B9A9FF",epic="#FF8FE0",sparkle="#FFD166",glimmer="#9FF3E6"})
-- Slice R1 (FABLE-BRIEFS 3.3): Glimmer's three colours, aqua, lilac and pale gold.
Announce.GlimmerColours=table.freeze({Color3.fromHex("#9FF3E6"),Color3.fromHex("#C9B8FF"),Color3.fromHex("#FFE9A6")})

local function finite(x)return type(x)=="number"and x==x and x>-math.huge and x<math.huge end
local function text(value,limit)return type(value)=="string"and value~=""and #value<=limit end

-- The word for a tier ("epic", "sparkle", ...); slice R1 (architect row 4): a rarity text this build does not know is
-- legendary ("sparkle"), never dropped. Anything but text (or empty text) is nil.
function Announce.word(rarity)
	if type(rarity)~="string"or rarity==""then return nil end
	return Announce.Words[string.lower(rarity)]or "sparkle"
end
-- Pure: whether a hatch at this tier and exact chance (percent, 0-100) announces.
function Announce.eligible(rarity,percent)
	local word=Announce.word(rarity)
	if not word or not finite(percent)or percent<=0 or percent>=100 then return false end
	if Announce.Top[word]and percent<=Announce.TopMaxPercent+1e-9 then return true end
	return percent<=Announce.AnyMaxPercent+1e-9 and Announce.Said[word]==true
end
-- The chance as the odds sheets write an exact value (OddsText.precise).
function Announce.chance(percent)
	if not finite(percent)or percent<=0 then return nil end
	return(Odds.precise(percent))
end

-- A rack egg's hit (DailyRack.view shape: items + optional sparkle, units / total) for the id it gave, or nil when the
-- id is not on the view, the view is fixed (a restricted player's next pick) or it had no odds. `kind`: the item phrase
-- (the row's own kind when it has one: Deck plate / ball, Paint colour / mat / charm), else `default`.
function Announce.fromView(view,id,default)
	if type(view)~="table"or type(id)~="string"or view.mode~="random"then return nil end
	if view.egg=="pal"then return nil end -- the Pal Egg says nothing in chat in its first build (pals PLAN.md, architect review)
	local total=tonumber(view.total)
	if not finite(total)or total<=0 then return nil end
	local function hit(row,rarity)
		local units=tonumber(row.units)
		if not finite(units)or units<=0 then return nil end
		local kind=if type(row.kind)=="string"and Announce.Kinds[row.kind]then row.kind else default
		return {rarity=rarity,percent=units/total*100,item=row.name,kind=if Announce.Kinds[kind]then kind else "item"}
	end
	for _,row in ipairs(type(view.items)=="table"and view.items or {})do
		if type(row)=="table"and row.id==id then return hit(row,row.rarity)end
	end
	local s=view.sparkle
	if type(s)=="table"and s.id==id then return hit(s,"legendary")end
	-- slice R1: the Paint Egg's Glimmer row
	local g=view.glimmer
	if type(g)=="table"and g.id==id then return hit(g,"glimmer")end
	return nil
end

-- The packet the server sends (nil for anything that must not announce). `name` is the player's DisplayName.
function Announce.packet(userId,name,hit)
	if type(hit)~="table"or not Announce.eligible(hit.rarity,hit.percent)then return nil end
	if type(userId)~="number"or not text(name,Announce.MaxName)or not text(hit.item,Announce.MaxItem)then return nil end
	return {kind="hatch",userId=userId,name=name,item=hit.item,itemKind=if Announce.Kinds[hit.kind]then hit.kind else "item",
		word=Announce.word(hit.rarity),percent=hit.percent}
end
-- The client's read of a packet: the UICopy key and its vars ({player, name, kind, chance}), or nil for anything
-- malformed or not rare enough (a packet is re-checked on the client too).
function Announce.words(packet)
	if type(packet)~="table"or packet.kind~="hatch"then return nil end
	local word=Announce.word(packet.word)
	if not word or not Announce.Said[word]or not Announce.eligible(word,packet.percent)then return nil end
	if not text(packet.name,Announce.MaxName)or not text(packet.item,Announce.MaxItem)then return nil end
	local kind=if type(packet.itemKind)=="string"and Announce.Kinds[packet.itemKind]then packet.itemKind else "item"
	return "rareHatch.say."..word,{player=packet.name,name=packet.item,kind="rareHatch.item."..kind,chance=Announce.chance(packet.percent)},word
end
-- The line in words: format(key, vars) is the client's translator-aware formatter (DashAnnounce.format), UICopy.get by
-- default. The item phrase first ("{name} Charm"), then the line. -> text, key, word (or nil).
function Announce.text(packet,format)
	if type(packet)=="table"and packet.kind=="level99"then return Announce.level99Text(packet,format)end -- batch 2 lane C
	if type(packet)=="table"and packet.kind=="golden"then return Announce.goldenText(packet,format)end -- batch 2 lane B
	if type(packet)=="table"and packet.kind=="potGolden"then return Announce.potGoldenText(packet,format)end -- the pot's golden fruit
	local key,vars,word=Announce.words(packet)
	if not key then return nil end
	format=format or function(k,v)return require(script.Parent.UICopy).get(k,v)end
	local item=format(vars.kind,{name=vars.name})
	return format(key,{player=vars.player,item=item,chance=vars.chance}),key,word
end

-- The queue (server): one per server. offer(userId, hit, now) holds a hit (the rarest per player wins); take(now)
-- answers the one {userId, hit} that may go now, or nil; forget(userId) on leave. Every rule is a number above.
local Queue={}
Queue.__index=Queue
Announce.Queue=Queue
function Queue.new(config)
	return setmetatable({c=config or Announce,held={},sent={},recent={},last=-math.huge},Queue)
end
function Queue:offer(userId,hit,now)
	if type(userId)~="number"or type(hit)~="table"or not Announce.eligible(hit.rarity,hit.percent)then return false end
	local c=self.c
	local held=self.held[userId]
	if held then
		-- the rarest wins; a later rarer one waits for its own reveal
		if hit.percent<held.hit.percent then self.held[userId]={hit=hit,at=now,ready=math.max(held.ready,now+c.Hold)}end
		return true
	end
	self.held[userId]={hit=hit,at=now,ready=now+c.Hold}
	return true
end
function Queue:forget(userId)self.held[userId]=nil;self.sent[userId]=nil end
function Queue:pending()return next(self.held)~=nil end
function Queue:take(now)
	local c=self.c
	-- the server window: drop sends older than it
	local kept={}
	for _,at in ipairs(self.recent)do if now-at<c.ServerWindow then table.insert(kept,at)end end
	self.recent=kept
	for userId,held in pairs(self.held)do if now-held.at>c.Stale then self.held[userId]=nil end end
	if now-self.last<c.ServerGap or #self.recent>=c.ServerMax then return nil end
	local best,bestId=nil,nil
	for userId,held in pairs(self.held)do
		local free=now>=held.ready and now-(self.sent[userId]or-math.huge)>=c.PlayerGap
		-- across players the rarest goes first; a tie: the one held longest
		if free and(best==nil or held.hit.percent<best.hit.percent or(held.hit.percent==best.hit.percent and held.at<best.at))then
			best,bestId=held,userId
		end
	end
	if not best then return nil end
	self.held[bestId]=nil
	self.sent[bestId]=now
	self.last=now
	table.insert(self.recent,now)
	return {userId=bestId,hit=best.hit}
end

-- The switch (the CatchupConfig pattern). The build ceiling: FeatureFlags.RareHatchAnnounce (no place gate: this
-- ships live). env = {flags} for specs.
function Announce.ceiling(env)
	env=env or {}
	return(env.flags or Flags).RareHatchAnnounce==true
end
-- Pure: a switch value. Anything but a boolean (missing, malformed) is the shipped default, on.
function Announce.resolve(configValue,override,ceiling)
	if ceiling==nil then ceiling=Announce.ceiling()end
	if not ceiling then return false end
	if type(override)=="boolean"then return override end
	if type(configValue)=="boolean"then return configValue end
	return true
end
-- Server only (HatchAnnounceConfig): the resolved value. On (with the ceiling) until the config says otherwise, so a
-- ConfigService outage never silences it; `rare_hatch_say` = false turns it off within the config's refresh.
local switch=true
function Announce.setSwitch(value)
	if not RunService:IsServer()then return false end
	switch=value==true
	return true
end
function Announce.on()return Announce.ceiling()and switch end

-- Slice R1: the party and share switches (see the header). env = {flags, place, studio} for specs; the game passes nil.
Announce.Extras=table.freeze({
	party=table.freeze({attribute="RareHatchParty_on",key="rare_hatch_party"}),
	share=table.freeze({attribute="RareHatchShare_on",key="rare_hatch_share"}),
})
local function studioOf(env)
	local studio=env and env.studio
	if studio==nil then studio=RunService:IsStudio()end
	return studio==true
end
-- The beta place or Studio (where a missing value is on).
function Announce.beta(env)
	local place=env and env.place
	if place==nil then place=game.PlaceId end
	return studioOf(env)or place==Places.Beta
end
-- The ceiling: the rare hatch build flag, on the beta or live place or in Studio.
function Announce.extraCeiling(feature,env)
	if Announce.Extras[feature]==nil or not Announce.ceiling(env)then return false end
	return Places.on(env and env.place)or studioOf(env)
end
-- Pure: a party / share value. Anything but a boolean is the place's default: on in the beta place and Studio, off live.
function Announce.resolveExtra(feature,configValue,override,ceiling,beta)
	if ceiling==nil then ceiling=Announce.extraCeiling(feature)end
	if not ceiling then return false end
	if type(override)=="boolean"then return override end
	if type(configValue)=="boolean"then return configValue end
	if beta==nil then beta=Announce.beta()end
	return beta==true
end
-- Is party / share on right now (anyone may ask: the server writes the attribute, a missing one is off)?
function Announce.extraOn(feature)
	local extra=Announce.Extras[feature]
	return extra~=nil and Announce.extraCeiling(feature)and workspace:GetAttribute(extra.attribute)==true
end

-- ── Batch 2 lane C: the level-99 line (FABLE-BRIEFS-2 4.3, PLAN-2 "Level top-up") ────────────────────────────────────
-- "🌸 Sky's Bear reached Speed 99!" in the stat's colour, through this queue (its Hold, gaps and server cap), to every
-- player in the server. The server fires it from the 99 medal's award itself (HatchAnnounceHost.level99: a starbloom
-- crossing seen between two snapshots of the same save, no save field), only while Levels.topup() and medals are on.
-- packet: {kind="level99", userId, name (DisplayName), pet (pet id), stat (StatCatalog id)}. The queue holds it under its
-- own key (-userId: never replacing that player's held rare hatch) as an Epic hit at Level99.percent (8: eligible, and a
-- real rare hatch, always rarer or equal, goes first across the server). A second 99 while one is held: the first one.
Announce.Level99=table.freeze({percent=8,perPet=6,
	sounds=table.freeze({table.freeze({cue="tip_chime_1",gain=.2,semitones=0}),table.freeze({cue="tip_chime_2",gain=.2,semitones=7})})})
function Announce.level99Packet(userId,name,petId,stat)
	local Stats=require(script.Parent.StatCatalog)
	if type(userId)~="number"or not text(name,Announce.MaxName)or type(petId)~="string"or #petId>32 or not Stats.ById[stat]then return nil end
	return {kind="level99",userId=userId,name=name,pet=petId,stat=stat}
end
-- The queue's hit for one: an Epic at Level99.percent (so Queue:offer takes it), carrying the packet.
function Announce.level99Hit(packet)
	return {rarity="epic",percent=Announce.Level99.percent,level99=packet}
end
-- The line: -> text, key, word ("level99:<stat>"), or nil.
function Announce.level99Text(packet,format)
	local Stats=require(script.Parent.StatCatalog)
	local Pets=require(script.Parent.PetCatalog)
	if type(packet)~="table"or packet.kind~="level99"or not text(packet.name,Announce.MaxName)or not Stats.ById[packet.stat]then return nil end
	local pet=Pets.byId[packet.pet or ""]
	if not pet then return nil end
	format=format or function(k,v)return require(script.Parent.UICopy).get(k,v)end
	local key="levelTopup.say99"
	local statName=format("stats.name."..packet.stat,nil)
	return format(key,{player=packet.name,species=pet.name,stat=statName}),key,"level99:"..packet.stat
end
-- The chat colour of a word: the tier's (ChatColours), or a level-99 line's stat colour ("#RRGGBB").
function Announce.chatColour(word)
	if type(word)~="string"then return nil end
	if word=="golden"then return Announce.Golden.colour end -- batch 2 lane B
	if word=="potGolden"then return Announce.PotGolden.colour end
	local stat=string.match(word,"^level99:(%a+)$")
	if stat then
		local row=require(script.Parent.StatCatalog).ById[stat]
		return if row then "#"..row.color:ToHex()else nil
	end
	return Announce.ChatColours[word]
end

-- ── Batch 2 lane B: the golden guest's arrival line (FABLE-BRIEFS-2 6.1, 6.3) ────────────────────────────────────────
-- "✨ A golden guest is visiting the garden!" in #FFD66B, through this queue (its gaps and server cap) to every player in
-- the server. Not a hatch: no name, no odds, no burst or party (HatchAnnounceClient.celebrate passes it by). Held under
-- its own key (Golden.key: no player's) as an Epic hit, so the queue takes it.
Announce.Golden=table.freeze({percent=8,colour="#FFD66B",key=0})
function Announce.goldenPacket()return {kind="golden"}end
function Announce.goldenHit(packet)return {rarity="epic",percent=Announce.Golden.percent,golden=packet}end
-- The line: -> text, key, word ("golden"), or nil.
function Announce.goldenText(packet,format)
	if type(packet)~="table"or packet.kind~="golden"then return nil end
	format=format or function(k,v)return require(script.Parent.UICopy).get(k,v)end
	return format("golden.chat",nil),"golden.chat","golden"
end

-- ── The sprout pot's golden fruit (FABLE-BRIEFS-2 5.5; FABLE-COPY-REVIEW-2 item 4) ───────────────────────────────────
-- "🍊 Sky's pal grew a golden fruit!" in the fruit's gold, through this queue (its Hold, so it lands after the eating,
-- its gaps and server cap), to every player in the server, as the level-99 line goes (not about paid random items; no
-- odds: the golden fruit is a count). The server fires it from an accepted golden pick (PotHost -> HatchAnnounceHost.potGolden),
-- so it is said once per golden fruit and never replayed. Held under its own key (PotGolden.key: never replacing that
-- player's held rare hatch or level-99 line) as an Epic hit at PotGolden.percent. The garden reacts as for a level 99
-- (HatchAnnounceClient.level99: free pets within 60 studs turn and hop once). packet: {kind="potGolden", userId, name}.
Announce.PotGolden=table.freeze({percent=8,colour="#F4C542",offset=2^40})
function Announce.potGoldenKey(userId)return -(userId+Announce.PotGolden.offset)end
function Announce.potGoldenPacket(userId,name)
	if type(userId)~="number"or not text(name,Announce.MaxName)then return nil end
	return {kind="potGolden",userId=userId,name=name}
end
function Announce.potGoldenHit(packet)return {rarity="epic",percent=Announce.PotGolden.percent,potGolden=packet}end
-- The line: -> text, key, word ("potGolden"), or nil.
function Announce.potGoldenText(packet,format)
	if type(packet)~="table"or packet.kind~="potGolden"or not text(packet.name,Announce.MaxName)then return nil end
	format=format or function(k,v)return require(script.Parent.UICopy).get(k,v)end
	return format("pot.goldenChat",{player=packet.name}),"pot.goldenChat","potGolden"
end

return table.freeze(Announce)
