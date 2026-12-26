-- The info card's words (INFO-CARD-BRIEF, qa-2026-11-29-beta52; Alive `infocard`). Pure: every card is built from a
-- small context the caller reads at runtime (prices from the catalogues and the snapshot, counts from the save), so no
-- number is ever typed into copy. The client half (InfoCard) draws what these return:
--   {id, title, tagline, status = {text, state = nil | "good"}, facts = {{icon, text}} (2 to 4), hero, primary, more}
--   hero     {kind = "nest" | "egg" | "icon", shell (egg), icon, tint (icon), ground = "grass" | "floor"}
--   primary  {text, action = "close" | "go" | "hatch", off}      more {text, set} (a How it works set behind "More")
-- Every fact here was checked against the build on 2026-11-29 (see the build report for the chips that changed).
local Shared=script.Parent
local UICopy=require(Shared.UICopy)
local Cards={}
Cards.Feature="infocard"
Cards.MinFacts,Cards.MaxFacts=2,4
-- Every egg that can be on the Hatch eggs list (EggHatchView's liveOrder with the rack tiles, RackShop.order).
-- paint: the colour system (rack_colours); name: the Names Egg (beta 57, RackShop.NamesTile).
Cards.EggOrder=table.freeze({"toy","toycolour","outfit","look","deck","stat","paint","name","pal"})
-- Things to do, in the brief's order (section 5). ThingsPage.InfoOrder is this list.
Cards.ThingOrder=table.freeze({"gift","deck","customize","dress","stats","dash","park","finds","quests","book","style"})
-- The garden's activities stand on grass in their hero window; the deck's, the book's and the closet's on a floor.
Cards.Grass=table.freeze({gift=true,customize=true,dress=true,stats=true,dash=true,park=true,finds=true})
-- Countdown and pressure words no card may carry (the Bonus Egg's own nap is the one clock, its status line).
Cards.Pressure=table.freeze({"hurry","limited","hour","minute","tomorrow","ends ","only today","last chance"})

local function get(key,vars)return UICopy.get(key,vars)end
local function fact(icon,key,vars)return {icon=icon,text=get(key,vars)}end
local function count(n)n=tonumber(n);return if n and n==n then math.max(0,math.floor(n))else nil end

-- ── The Bonus Egg ──────────────────────────────────────────────────────────────────────────────────────────────
-- ctx: {hours (Nest.Hours), live (the clock line: "Hatches in 8 h · Egg 1 of 7" or "Hatch me!"), ready,
--       gift = {kind, item (its name, nil for Stars or while the gift chain keeps it secret), kindName, stars}}
function Cards.insideText(gift)
	gift=type(gift)=="table"and gift or {}
	local stars=count(gift.stars)or 0
	if type(gift.item)=="string"and gift.item~=""then return get("info.nest.inside",{item=gift.item,stars=stars})end
	if type(gift.kindName)=="string"and gift.kindName~=""then return get("info.nest.insideKind",{kind=gift.kindName,stars=stars})end
	return get("info.nest.insideStars",{stars=stars})
end
function Cards.nest(ctx)
	ctx=type(ctx)=="table"and ctx or {}
	local ready=ctx.ready==true
	return{id="nest",kind="nest",title=get("onb3.nest.help.title"),tagline=get("info.nest.tagline"),
		status={text=ctx.live or "",state=if ready then "good"else nil},
		facts={fact("clock","info.nest.naps",{hours=count(ctx.hours)or 8}),{icon="gift",text=Cards.insideText(ctx.gift)},
			fact("star","info.nest.free"),fact("egg","info.nest.next")},
		hero={kind="nest",ground="grass"},
		primary={text=get(if ready then "info.hatch"else "info.gotIt"),action=if ready then "hatch"else "close"}}
end

-- ── The eggs ───────────────────────────────────────────────────────────────────────────────────────────────────
-- ctx: {name (the tile's own name, so the paint switch's Paint Egg / Snack Egg follow it), price, free (the gift's
--       tile in gift mode), left (toys not owned yet), charms (charms still missing), pity (StatEggCatalog.PityAt),
--       restricted (paid random items restricted), next ("Next: ..." for a restricted player), shell, daily (the Toy
--       Egg is the daily Toy Egg: toy_daily). The Names Egg: left (pieces still to find), restricted (fixed mode),
--       (beta 62's refund is gone: beta (63) row 8, a repeat gives nothing back)}. The Pal Egg: price 0 (the first
--       pal), all (every pal found).
function Cards.egg(id,ctx)
	ctx=type(ctx)=="table"and ctx or {}
	local price=if ctx.free then {icon="star",text=get("info.free")}else fact("star","info.price",{price=count(ctx.price)or 0})
	local restricted=ctx.restricted==true
	local facts,status={},nil
	local function add(f)if f then table.insert(facts,f)end end
	if id=="toy"and ctx.daily==true then
		-- beta 54 note 5 (toy_daily): the daily Toy Egg, today's toys in colours (no "toys left": colours come too)
		add(fact("ball","info.egg.toyDaily.per"));add(price);add(fact("sparkle","info.egg.daily"))
	elseif id=="toy"then
		local left=count(ctx.left)
		add(fact("egg","info.egg.toy.per"));add(price)
		if left and left>1 then add(fact("sparkle","info.egg.toy.left",{count=left}))
		elseif left==1 then add(fact("sparkle","info.egg.toy.leftOne"))end
		if left==0 then status={text=get("info.egg.toy.all")}end
	elseif id=="toycolour"then
		add(fact("ball","info.egg.toycolour.per"));add(price);add(fact("sparkle","info.egg.daily"))
	elseif id=="outfit"then
		add(fact("shirt","info.egg.outfit.per"));add(price);add(fact("sparkle","info.egg.daily"));add(fact("target","info.egg.outfit.see"))
	elseif id=="look"then
		add(fact("drop","info.egg.look.per"));add(price)
		-- the charm chance is 0 once every charm is owned (LookEggCatalog.odds)
		if(count(ctx.charms)or 0)>0 then add(fact("sparkle","info.egg.look.charm"))end
		if not restricted then add(fact("bars","info.egg.look.odds"))end
	elseif id=="deck"then
		add(fact("faceplate","info.egg.deck.per"));add(price);add(fact("sparkle","info.egg.daily"))
	elseif id=="paint"then
		-- the colour system's Paint Egg (rack_colours): today's colours, shines and the missing charms
		add(fact("drop","info.egg.paint.per"));add(price);add(fact("sparkle","info.egg.daily"));add(fact("target","info.egg.paint.see"))
		-- slice R1 (FABLE-BRIEFS 3.2): while the Glimmer row is on the egg, its status pill states the flat 1 in 500
		if ctx.glimmer==true and not restricted then status={text=get("colours.glimmer.info")}end
	elseif id=="name"then
		-- the Names Egg (beta 57): one piece; the pieces left while it rolls (a restricted player's next piece is the
		-- Next line in the pill). Beta (62) row 8 (Spencer: "we should not be guaranteed to get a new piece every
		-- time"): a random egg can repeat one you have; the fixed order never repeats. Beta (63) row 8 (Spencer: "repeats
		-- with no refunds" / "and rarities for names too"): a repeat gives nothing back, and the pieces have rarities (the
		-- random card's third fact; the pieces left move to its status pill so the card stays at four facts).
		local left=count(ctx.left)
		add(fact("egg","info.egg.name.per"));add(price)
		if restricted then
			add(fact("sparkle","info.egg.name.never"))
			add(fact("paw","info.egg.name.every"))
		else
			add(fact("bars","info.egg.name.rarity"))
			add(fact("sparkle","info.egg.name.dup"))
			if left and left>0 then status={text=get("info.egg.name.left",{count=left})}end
		end
		if left==0 then status={text=get("info.egg.name.all")}end
	elseif id=="stat"then
		add(fact("egg","info.egg.stat.per"));add(price);add(fact("bars","info.egg.stat.xp"))
		-- the random mode's Feast promise; a restricted player's cycle is its own (the Next line says what comes)
		if not restricted and count(ctx.pity)then add(fact("trophy","info.egg.stat.feast",{count=count(ctx.pity)}))end
	elseif id=="pal"then
		-- the Pal Egg: price 0 is the first pal; `all`: none left to find
		local first=ctx.free~=true and count(ctx.price)==0
		add(fact("paw","info.egg.pal.per"));add(fact("sparkle","info.egg.pal.never"))
		if ctx.all==true then status={text=get("info.egg.pal.all")}
		else add(if first then fact("star","info.egg.pal.first")else price);add(fact("bars","info.egg.pal.price"))end
	else
		return nil
	end
	if restricted and type(ctx.next)=="string"and ctx.next~=""then status={text=ctx.next}end
	local tagline=if id=="toy"and ctx.daily==true then get("info.egg.toyDaily.tagline")else get("info.egg."..id..".tagline")
	return{id="egg:"..id,kind="egg",title=ctx.name or id,tagline=tagline,status=status,facts=facts,
		hero={kind="egg",shell=ctx.shell or id,ground="floor"},primary={text=get("info.gotIt"),action="close"}}
end

-- ── Things to do ───────────────────────────────────────────────────────────────────────────────────────────────
-- ctx: the page's context (ThingsPage.rows' ctx: learn, playDate, finds, dash, prizes, saved) plus the row itself
--      (row = {name, line, icon, tint, button, off}) and closet (Deck style is a closet: the Deck Egg), rack (the
--      Outfit Egg is on), paint (the Paint Egg's pots), eggs = {look, outfit, deck} (their tile names).
-- The status pill is the row's own live line, only where it adds to the facts (a race on, finds waiting).
function Cards.thing(id,ctx)
	ctx=type(ctx)=="table"and ctx or {}
	local row=type(ctx.row)=="table"and ctx.row or {}
	local eggs=type(ctx.eggs)=="table"and ctx.eggs or {}
	local learn=type(ctx.learn)=="table"and ctx.learn or {}
	local facts,status,more={},nil,nil
	local function add(f)if f then table.insert(facts,f)end end
	if id=="gift"then
		add(fact("gift","info.thing.gift.where"));add(fact("star","info.free"))
	elseif id=="deck"then
		add(fact("ball","info.thing.deck.merge"));add(fact("star","info.thing.deck.stars"));add(fact("trophy","info.thing.deck.best"))
	elseif id=="customize"then
		add(fact("drop","info.thing.customize.pot"));add(fact("sparkle","info.thing.customize.shine"))
		if ctx.paint~=false then add(fact("egg","info.thing.customize.from",{egg=eggs.look or get("hatch.egg.look.name")}))end
	elseif id=="dress"then
		add(fact("shirt","info.thing.dress.wear"))
		if ctx.rack==true then add(fact("egg","info.thing.dress.from",{egg=eggs.outfit or get("hatch.egg.outfit.name")}))
		else add(fact("star","info.thing.dress.buy"))end
	elseif id=="stats"then
		add(fact("bars","info.thing.stats.which"));add(fact("egg","info.thing.stats.snacks"))
	elseif id=="dash"then
		add(fact("trophy","info.thing.dash.run"));add(fact("paw","info.thing.dash.others"))
		local saved=ctx.saved
		if ctx.prizes==true and type(saved)=="table"and type(saved.limit)=="number"then
			add(fact("star","info.thing.dash.prizes",{done=count(saved.paid)or 0,total=count(saved.limit)or 0}))
		end
		local dash=type(ctx.dash)=="table"and ctx.dash or {}
		if dash.phase=="gather"or dash.phase=="live"then status={text=row.line}end
		more={text=get("info.more"),set="dash"}
	elseif id=="park"then
		local date=type(ctx.playDate)=="table"and ctx.playDate or {}
		local target=count(date.target)or 3
		add(fact("paw","info.thing.park.meet"))
		add(fact("smiley","info.thing.park.dates",{count=math.clamp(count(date.count)or 0,0,target),target=target}))
		add(fact("star","info.thing.park.pay"))
		more={text=get("info.more"),set="park"}
	elseif id=="finds"then
		add({icon="sparkle",text=row.line or get("things.finds.later")});add(fact("target","info.thing.finds.trail"))
		local finds=type(ctx.finds)=="table"and ctx.finds or {}
		if(count(finds.waiting)or 0)>0 and row.line then status={text=row.line}end
	elseif id=="quests"then
		local q=type(learn.quests)=="table"and learn.quests or {}
		add(fact("quests","info.thing.quests.today",{done=count(q.count)or 0,total=count(q.total)or 0}))
		add(fact("star","info.thing.quests.pay"));add(fact("sparkle","info.thing.quests.miss"))
	elseif id=="book"then
		local b=type(learn.book)=="table"and learn.book or {}
		add(fact("book","info.thing.book.found",{percent=count(b.percent)or 0}));add(fact("trophy","info.thing.book.pages"))
	elseif id=="style"then
		local s=type(learn.style)=="table"and learn.style or {}
		add(fact("faceplate","info.thing.style.owned",{owned=count(s.owned)or 0,total=count(s.total)or 0}))
		if ctx.closet==true then add(fact("egg","info.thing.style.from",{egg=eggs.deck or get("hatch.egg.deck.name")}))
		else add(fact("star","info.thing.style.buy"))end
	else
		return nil
	end
	return{id="things:"..id,kind="thing",title=row.name or id,tagline=get("info.thing."..id..".tagline"),status=status,facts=facts,
		hero={kind="icon",icon=row.icon or "sparkle",tint=row.tint,ground=if Cards.Grass[id]then "grass"else "floor"},
		primary={text=row.button or get("things.show"),action="go",off=row.off==true},more=more}
end

-- Pure (specs): every word a card shows, joined.
function Cards.words(card)
	local out={card.title or "",card.tagline or "",card.status and card.status.text or "",card.primary and card.primary.text or "",
		card.more and card.more.text or ""}
	for _,f in ipairs(card.facts or {})do table.insert(out,f.text)end
	return table.concat(out," | ")
end
-- Pure (specs): the pressure word a card's words hold, or nil.
function Cards.pressure(card)
	local words=string.lower(Cards.words(card))
	for _,word in ipairs(Cards.Pressure)do if string.find(words,word,1,true)then return word end end
	return nil
end
return Cards
