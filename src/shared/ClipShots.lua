-- Clip director v1 (artifacts/handoff-2026-12/CLIP-DIRECTOR-PLAN.md, Revision 1 wins; Fable's CLIP-DIRECTOR-BRIEF.md gives
-- every number). The owner's `/clip` takes as data: each sequence's hour, shapes, payoff guis and beats, Fable's camera
-- rules as pure checks (scripts/ClipShots.spec.lua), the reel order and the command's parse. Pure and shared: ClipHost
-- (the server's cues) and ClipDirector (the owner's camera and clean feed) read the same table. A test tool only: it is
-- on the launch strip list (scripts/launch/strip_test_content.lua) and nothing here touches a save.
--
-- Times: a beat's t0 / t1 are seconds after the 1.2 s handle (Fable: "timings exclude the handles"). The take is
--   [pre-roll] handle (a still on the first beat's start pose) | beats 0 .. length | tail (a still on the last pose)
-- A beat's cue fires at t0 + (cueAt or 0); a negative cueAt on the first beat fires during the handle, or earlier (the
-- wishing star's fall comes 16.5 s after its call: its cue is sent 11.5 s before 0, a pre-roll the edit cuts).
-- A shot: {move, subject, size (fraction of the frame), by ("height" | "width"), dist (studs, in place of size), fov,
--   fovTo (RACK), sizeTo / distTo (PUSH), push (studs along the lens), yaw / yawTo (degrees round the subject from its
--   face; 0 = the look at the camera), height (studs off the eye line, never above it), rise (CRANE studs), subjectTo
--   (TILT, WHIP), whip (WHIP seconds), ease ("inout" | "land")}.
--   LOCK / STILL  solved once at the beat's start, zero drift      HOLD  the previous beat's end pose, exactly
--   PUSH / ORBIT / CRANE / RACK  one eased move over the beat      FOLLOW  re-solved every frame on the live subject
--   TILT  the camera stays, the aim moves to subjectTo             WHIP  to the new framing in `whip` s, then held
--   DECK  no camera writes (the deck's own frozen camera)          GAME  no camera writes (the game's own reveal framing)
local Shots={}
Shots.Handle=1.2   -- s still before the first beat (brief section 2 rule 6)
Shots.Tail=1.0     -- s still after the last beat
Shots.Gap=2.0      -- s between reel takes: Fade to black, the stage set in the black, Fade up
Shots.Fade=.4
Shots.FovMin=25
Shots.FovMax=60
Shots.WhipMax=.3   -- s: a WHIP is a fast move, never a drift
-- Garden hour values for `/hour at` (brief: Day 950, Golden 2600, Dusk 2900, Night 3100)
Shots.Hours=table.freeze({day=950,golden=2600,dusk=2900,night=3100})
Shots.Shapes=table.freeze({["9x16"]=9/16,["16x9"]=16/9})
Shots.Moves=table.freeze({LOCK=true,STILL=true,HOLD=true,PUSH=true,ORBIT=true,CRANE=true,RACK=true,FOLLOW=true,TILT=true,
	WHIP=true,DECK=true,GAME=true})
-- Moves that write no camera (and so carry no lens).
Shots.Hands=table.freeze({DECK=true,GAME=true})
-- Cue names: `side` is who runs it. Client cues run on the owner's client (ClipDirector); server cues are asked of the
-- server (ClipHost), which runs only those the take's own beats name, each once. `arg`: the cue takes ":<name>".
Shots.Cues=table.freeze({
	deliver=table.freeze({side="client"}),   -- the machine's crank and emerge, then the staged reveal (hatch)
	celebrate=table.freeze({side="client"}), -- the rare-hatch garden party on this client only (glimmer showcase)
	grow=table.freeze({side="client"}),      -- the next growth moment, display only (grow)
	pot=table.freeze({side="client"}),       -- the pot's five looks stepped (pot)
	deck=table.freeze({side="client"}),      -- the Pocket Deck up (merge)
	replay=table.freeze({side="client"}),    -- the recorded window starts to play (replay)
	triple=table.freeze({side="client"}),    -- three deliveries in turn, each reveal shut before the next crank (triple)
	walk=table.freeze({side="client"}),      -- the avatar sets off along the path, or goes on (dusk)
	stay=table.freeze({side="client"}),      -- the avatar stops where it is (dusk)
	moment=table.freeze({side="server",arg=true}), -- garden.moments:force (helmet, cute)
	golden=table.freeze({side="server"}),    -- garden.guestDirector:goldenNow (golden, Studio only)
	wish=table.freeze({side="server"}),      -- garden.findsHost:wishNow (wish, Studio only)
})
Shots.Moments=table.freeze({copycat=true,sneeze=true,helmet=true,butterfly=true,hiccups=true,hatgust=true,splash=true})
Shots.Moments2=table.freeze({hatgust=true,splash=true,peeker=true}) -- PetMoments.Batch2: they need `moments2` too
-- Honesty rule 4: a staged hatch result is Common or Uncommon, never Rare or above.
Shots.StagedRarities=table.freeze({common=true,uncommon=true})
function Shots.stagedOk(rarity)return type(rarity)=="string"and Shots.StagedRarities[string.lower(rarity)]==true end

local function beat(t0,t1,shot,cue,cueAt)
	return table.freeze({t0=t0,t1=t1,shot=if table.isfrozen(shot)then shot else table.freeze(shot),cue=cue,cueAt=cueAt})
end

-- The v1 sequences (Revision 1): hatch, glimmer (showcase), helmet, cute, grow, pot, merge, golden and wish.
Shots.Sequences=table.freeze({
	-- 1. The ASMR hatch (14 s, Day). The machine's own crank, roll and crack; a staged Common Paint Egg reveal (display only).
	hatch=table.freeze({id="hatch",length=14,hour="day",shapes={"9x16","16x9"},payoff={"EggDropGiftStage"},
		staged={egg="paint",rarity="common"},beats={
		beat(0,3,{move="LOCK",subject="handle",dist=3.2,fov=30,yaw=25,height=0},"deliver",-Shots.Handle),
		beat(3,5.5,{move="TILT",subject="handle",subjectTo="egg",fov=30,ease="land"}),
		beat(5.5,9.5,{move="PUSH",subject="egg",dist=5,distTo=3,fov=30,yaw=0,ease="land"}),
		beat(9.5,11,{move="LOCK",subject="egg",dist=3,fov=30,yaw=0}),
		beat(11,14,{move="GAME"}),
	}}),
	-- 2. The rare one, showcase mode (18 s, Dusk): no crank, no crack, no stamp; the garden party on this client.
	glimmer=table.freeze({id="glimmer",length=18,hour="dusk",shapes={"9x16","16x9"},payoff={},beats={
		beat(0,3.5,{move="LOCK",subject="pal",size=.62,by="width",fov=32,yaw=20,height=-.05}),
		beat(3.5,4,{move="WHIP",subject="pal",size=.32,fov=50,yaw=160,height=-.1,whip=.2},"celebrate"),
		beat(4,9,{move="CRANE",subject="pal",size=.32,fov=50,yaw=160,height=-.1,rise=6,ease="inout"}),
		beat(9,13,{move="STILL",subject="pal",size=.27,fov=50,yaw=25,height=-.1}),
		beat(13,18,{move="ORBIT",subject="pal",size=.45,fov=35,yaw=20,yawTo=60,height=0,ease="inout"}),
	}}),
	-- 3. The egg-shell hat (10 s, 9:16, Day): /moment helmet, let it shake off by itself.
	helmet=table.freeze({id="helmet",length=10,hour="day",shapes={"9x16"},payoff={},beats={
		beat(0,4,{move="FOLLOW",subject="pal",dist=5,fov=40,yaw=75,height=-.15},"moment:helmet",-Shots.Handle),
		beat(4,7,{move="LOCK",subject="pal",size=.45,fov=35,yaw=25,height=-.1}),
		beat(7,10,{move="PUSH",subject="pal",dist=4,distTo=3,fov=32,yaw=0,height=-.05,ease="land"}),
	}}),
	-- 8. Three little moments (15 s, 9:16, Day), hard cuts; `/clip cute <name>` plays one alone (5 s).
	cute=table.freeze({id="cute",length=15,hour="day",shapes={"9x16"},payoff={},parts={"butterfly","splash","hiccups"},beats={
		beat(0,5,{move="PUSH",subject="pal",size=.65,sizeTo=.7,by="width",fov=30,yaw=20,height=-.05,ease="land"},"moment:butterfly",-Shots.Handle),
		beat(5,10,{move="STILL",subject="pal",size=.4,fov=35,yaw=15,height=-.1},"moment:splash",-.5),
		beat(10,15,{move="PUSH",subject="pal",size=.45,sizeTo=.6,fov=32,yaw=20,height=-.05,ease="inout"},"moment:hiccups",-.5),
	}}),
	-- 7. Growing up (15 s, 9:16, Day): one locked frame, three puffs (Newborn to Scamp, Big little, Old pal), display only.
	grow=table.freeze({id="grow",length=15,hour="day",shapes={"9x16"},payoff={},growStages={1,3,4,5},beats={
		beat(0,3,{move="LOCK",subject="pal",size=.3,fov=35,yaw=20,height=0}),
		beat(3,6,{move="HOLD"},"grow"),
		beat(6,9,{move="HOLD"},"grow"),
		beat(9,12,{move="HOLD"},"grow"),
		beat(12,15,{move="PUSH",push=1,ease="land"}),
	}}),
	-- 10. The golden fruit (12 s, 9:16, Golden): the five looks stepped on the pot, display only.
	pot=table.freeze({id="pot",length=12,hour="golden",shapes={"9x16"},payoff={},beats={
		beat(0,6,{move="LOCK",subject="pot",dist=2.4,fov=30,yaw=0,height=0},"pot"),
		beat(6,10,{move="PUSH",push=-3,fov=30,fovTo=35,ease="inout"}),
		beat(10,12,{move="HOLD"}),
	}}),
	-- 4. The Pocket Deck chain (12 s, Day), live: Spencer plays a real round; the deck's own camera, its guis kept.
	merge=table.freeze({id="merge",length=12,hour="day",shapes={"9x16","16x9"},live=true,
		payoff={"EggDrop","EggDropDeck","EggDropBleed","EggDropOverlays"},beats={
		beat(0,5,{move="DECK"},"deck",-Shots.Handle),
		beat(5,6,{move="DECK"}),
		beat(6,9,{move="DECK"}),
		beat(9,12,{move="DECK"}),
	}}),
	-- 5. The golden guest arrives (16 s, Golden). Studio only in v1; no hello beat (Nursery.goldenHello saves).
	golden=table.freeze({id="golden",length=16,hour="golden",shapes={"16x9","9x16"},payoff={},studio=true,beats={
		beat(0,4,{move="RACK",subject="guest",dist=16,fov=50,fovTo=44,yaw=30,height=0,ease="inout"},"golden",-Shots.Handle),
		beat(4,10,{move="FOLLOW",subject="guest",dist=6,fov=45,yaw=80,height=0}),
		beat(10,14,{move="ORBIT",subject="guest",size=.45,fov=35,yaw=30,yawTo=0,height=0,ease="land"}),
		beat(14,16,{move="STILL",subject="guest",size=.35,fov=35,yaw=20,height=0}),
	}}),
	-- 6. The wishing star (17 s, Night). Studio only in v1 (wishNow places a real claimable find). Sent early: the fall
	-- comes 16.5 s after the call and lands on 5.0.
	wish=table.freeze({id="wish",length=17,hour="night",shapes={"9x16","16x9"},payoff={},studio=true,beats={
		beat(0,5,{move="TILT",subject="pal",subjectTo="sky",dist=3.2,fov=32,yaw=20,height=-.1,ease="inout"},"wish",-11.5),
		beat(5,9,{move="STILL",subject="pal",size=.25,fov=55,yaw=30,height=-.1}),
		beat(9,13,{move="FOLLOW",subject="pal",dist=6,fov=45,yaw=180,height=-.1}),
		beat(13,17,{move="PUSH",subject="pal",size=.4,sizeTo=.55,fov=35,yaw=20,height=-.05,ease="land"}),
	}}),
	-- 4b. The best chain of the round on the deck, played again (12 s): the same round, checked to its hash (ClipReplay).
	replay=table.freeze({id="replay",length=12,hour="day",shapes={"9x16","16x9"},live=true,reel=false,prepare=30,
		payoff={"EggDrop","EggDropDeck","EggDropBleed","EggDropOverlays"},beats={
		beat(0,12,{move="DECK"},"replay"),
	}}),
	-- 11. Three eggs back to back (24 s, Day): the machine's own camera, three staged Commons (the Paint Egg has no
	-- Uncommon colour, and a Common is never shown as one). Not in the reel until Spencer's call (honesty rule 7).
	triple=table.freeze({id="triple",length=24,hour="day",shapes={"9x16","16x9"},payoff={"EggDropGiftStage"},reel=false,
		staged={egg="paint",rarity="common",count=3},beats={
		beat(0,24,{move="GAME"},"triple"),
	}}),
	-- 9. The walk home (12 s, Dusk): the only take with the avatar in it (`alone`: the pal only). The avatar walks the
	-- arrival path from the dais, stops on the plaza, goes on.
	dusk=table.freeze({id="dusk",length=12,hour="dusk",shapes={"16x9","9x16"},payoff={},avatar=true,options={"alone"},prepare=10,exposure=-.4,beats={
		beat(0,6,{move="FOLLOW",subject="pal",dist=7,fov=45,yaw=145,height=-.2},"walk"),
		beat(6,9,{move="FOLLOW",subject="pal",dist=5,fov=45,yaw=25,height=-.1},"stay",-.6),
		beat(9,12,{move="CRANE",subject="pal",dist=13,fov=50,yaw=170,height=-.1,rise=4,ease="inout"},"walk"),
	}}),
})
-- 2b. `glimmer armed`: the garden after a real Epic, Legendary or Glimmer reveal. No celebrate cue: what plays is real.
Shots.Armed=table.freeze({id="glimmer",part="armed",length=14,hour="dusk",shapes={"9x16","16x9"},payoff={},beats={
	beat(0,5,{move="CRANE",subject="pal",size=.32,fov=50,yaw=160,height=-.1,rise=6,ease="inout"}),
	beat(5,9,{move="STILL",subject="pal",size=.27,fov=50,yaw=25,height=-.1}),
	beat(9,14,{move="ORBIT",subject="pal",size=.45,fov=35,yaw=20,yawTo=60,height=0,ease="inout"}),
}})
Shots.ArmedRarities=table.freeze({epic=true,legendary=true,glimmer=true})
-- Pure: does this reveal set off the armed cameras? A clip's own staged record never does.
function Shots.armedOn(rarity,recordId)
	if type(recordId)=="string"and string.sub(recordId,1,5)=="clip:"then return false end
	return type(rarity)=="string"and Shots.ArmedRarities[string.lower(rarity)]==true
end
-- Fable's reel order (brief section 4). A sequence with reel = false is shot alone (triple, replay).
Shots.FableOrder=table.freeze({"hatch","helmet","merge","cute","grow","triple","pot","golden","dusk","wish","glimmer"})
Shots.Alone=table.freeze({"replay","triple"}) -- listed after the reel's

-- Pure: the reel's ids in Fable's order.
function Shots.reel()
	local out={}
	for _,id in ipairs(Shots.FableOrder)do
		local seq=Shots.Sequences[id]
		if seq and seq.reel~=false then table.insert(out,id)end
	end
	return out
end
-- Pure: one sequence, or `cute`'s one part as a 5 s sequence of its own (cue at the handle). nil for anything else.
function Shots.sequence(id,part)
	local seq=Shots.Sequences[id]
	if not seq then return nil end
	if part==nil then return seq end
	if id=="glimmer"and part=="armed"then return Shots.Armed end
	if seq.options and table.find(seq.options,part)then
		local out=table.clone(seq)
		out.part=part
		if part=="alone"then out.avatar=false end
		return out
	end
	if not seq.parts then return nil end
	local at=table.find(seq.parts,part)
	if not at then return nil end
	local b=seq.beats[at]
	local shift=b.t0
	local one=beat(0,b.t1-shift,b.shot,b.cue,-Shots.Handle)
	return {id=seq.id,part=part,length=b.t1-shift,hour=seq.hour,shapes=seq.shapes,payoff=seq.payoff,beats={one}}
end
-- Pure: the cue's base name and argument ("moment:helmet" -> "moment", "helmet").
function Shots.cueName(cue)
	if type(cue)~="string"then return nil end
	local name,arg=string.match(cue,"^(%a+):(%a+)$")
	if name then return name,arg end
	return string.match(cue,"^(%a+)$"),nil
end
-- Pure: is this cue one this build knows (and its argument a known moment)?
function Shots.knownCue(cue)
	local name,arg=Shots.cueName(cue)
	local row=name and Shots.Cues[name]
	if not row then return false end
	if row.arg then return arg~=nil and Shots.Moments[arg]==true end
	return arg==nil
end
-- Pure: the cues the server runs for a sequence ({[cue] = true}).
function Shots.serverCues(seq)
	local out={}
	for _,b in ipairs(seq.beats)do
		local name=Shots.cueName(b.cue)
		if name and Shots.Cues[name]and Shots.Cues[name].side=="server"then out[b.cue]=true end
	end
	return out
end
-- Pure: the Alive switches a sequence needs on, before anything changes.
function Shots.needs(seq)
	local out,seen={},{}
	local function need(name)if not seen[name]then seen[name]=true;table.insert(out,name)end end
	for _,b in ipairs(seq.beats)do
		local name,arg=Shots.cueName(b.cue)
		if name=="moment"then need("moments");if Shots.Moments2[arg]then need("moments2")end
		elseif name=="golden"then need("guests");need("guests_golden")
		elseif name=="wish"then need("wish")
		elseif name=="grow"then need("grow")
		elseif name=="pot"then need("sprout")end
	end
	return out
end
-- Pure: when the take's clock starts, before 0 (the handle or an earlier cue). <= -Handle.
function Shots.preroll(seq)
	local at=-Shots.Handle
	for _,b in ipairs(seq.beats)do
		if b.cue then at=math.min(at,b.t0+(b.cueAt or 0))end
	end
	return at
end
-- Pure: the whole take in seconds, pre-roll to the end of the tail.
function Shots.total(seq)return seq.length+Shots.Tail-Shots.preroll(seq)end
-- Pure: "hatch 14 s, glimmer 18 s, ..." for /clip list (the take's length without its handles).
function Shots.listText(studio)
	local parts={}
	local ids=Shots.reel()
	for _,id in ipairs(Shots.Alone)do table.insert(ids,id)end
	for _,id in ipairs(ids)do
		local seq=Shots.Sequences[id]
		local text=id.." "..seq.length.." s"
		if seq.studio and not studio then text..=" (Studio only)"end
		if seq.live then text..=" (live deck)"end
		table.insert(parts,text)
	end
	return "[Clip] "..table.concat(parts,", ").."; cute parts: "..table.concat(Shots.Sequences.cute.parts,", ").."; glimmer armed (the next real Epic or better); dusk alone"
end

-- ── Fable's rules as checks (the spec runs them on every sequence and part) ─────────────────────────────────────────
-- Pure: nil when the sequence keeps every rule, else the first broken one.
function Shots.check(seq)
	if type(seq)~="table"or type(seq.beats)~="table"or #seq.beats==0 then return "no beats"end
	if not(type(seq.length)=="number"and seq.length>0)then return "no length"end
	if seq.hour~=nil and Shots.Hours[seq.hour]==nil then return "unknown hour "..tostring(seq.hour)end
	if type(seq.shapes)~="table"or #seq.shapes==0 then return "no shapes"end
	for _,shape in ipairs(seq.shapes)do if not Shots.Shapes[shape]then return "unknown shape "..tostring(shape)end end
	local whips=0
	local at=0
	for i,b in ipairs(seq.beats)do
		if math.abs(b.t0-at)>1e-9 then return string.format("beat %d starts at %.2f, not %.2f",i,b.t0,at)end
		if not(b.t1>b.t0)then return string.format("beat %d is empty",i)end
		at=b.t1
		local s=b.shot
		if type(s)~="table"or not Shots.Moves[s.move]then return string.format("beat %d: unknown move %s",i,tostring(s and s.move))end
		if s.move=="WHIP"then
			whips+=1
			if not(type(s.whip)=="number"and s.whip>0 and s.whip<=Shots.WhipMax and s.whip<=b.t1-b.t0)then return "a WHIP longer than "..Shots.WhipMax.." s"end
		end
		if i==1 and(s.move=="HOLD"or s.move=="WHIP"or s.push~=nil or(s.move=="TILT"and(s.subject==nil or(s.dist==nil and s.size==nil))))then
			return "the first beat needs a pose of its own"
		end
		if not Shots.Hands[s.move]and s.move~="HOLD"then
			for _,key in ipairs({"fov","fovTo"})do
				local f=s[key]
				if f~=nil and not(type(f)=="number"and f>=Shots.FovMin and f<=Shots.FovMax)then return string.format("beat %d: %s %s outside %d-%d",i,key,tostring(f),Shots.FovMin,Shots.FovMax)end
			end
			if s.subject~=nil and s.fov==nil then return string.format("beat %d: no lens",i)end
			if s.height~=nil and s.height>0 then return string.format("beat %d: the camera above the eye line",i)end
			if s.fovTo~=nil and s.move~="RACK"and s.move~="PUSH"then return string.format("beat %d: a zoom that is not a RACK",i)end
		end
		if b.cue~=nil then
			if not Shots.knownCue(b.cue)then return string.format("beat %d: unknown cue %s",i,tostring(b.cue))end
			if b.cueAt~=nil and(b.cueAt>0 or(i>1 and b.t0+b.cueAt<0))then return string.format("beat %d: cue time %s",i,tostring(b.cueAt))end
		end
	end
	if whips>1 then return "more than one WHIP"end
	if math.abs(at-seq.length)>1e-9 then return string.format("the beats end at %.2f, not %.2f",at,seq.length)end
	if Shots.Handle<1.2 or Shots.Tail<1.0 then return "the handles are short"end
	if seq.staged and not Shots.stagedOk(seq.staged.rarity)then return "a staged Rare or above"end
	if seq.payoff and type(seq.payoff)~="table"then return "payoff"end
	return nil
end

-- ── The command ─────────────────────────────────────────────────────────────────────────────────────────────────────
-- Pure: "/clip ..." ->
--   {kind="list"} | {kind="stop"} | {kind="take", id, part?, shape?} | {kind="reel", from?}
--   {kind="arm"} ("/clip glimmer armed") | {kind="clean", on} | {kind="frame", mode = "9x16" | "16x9" | "hold" | "off"}
-- nil for anything else (an unknown id, junk): TestReply answers "not done".
function Shots.parse(message)
	if type(message)~="string"then return nil end
	local rest=string.match(string.lower(message),"^%s*/clip%f[%s%z](.*)$")
	if rest==nil then return nil end
	local words={}
	for w in string.gmatch(rest,"%S+")do table.insert(words,w)end
	local a,b,c,d=words[1],words[2],words[3],words[4]
	if a==nil or d~=nil then return nil end
	if a=="list"and b==nil then return {kind="list"}end
	if a=="stop"and b==nil then return {kind="stop"}end
	if a=="clean"and c==nil and(b=="on"or b=="off")then return {kind="clean",on=b=="on"}end
	if a=="frame"and c==nil and(Shots.Shapes[b]or b=="hold"or b=="off")then return {kind="frame",mode=b}end
	if a=="reel"then
		if b==nil then return {kind="reel"}end
		if b=="from"and c~=nil and c~="reel"and table.find(Shots.reel(),c)then return {kind="reel",from=c}end
		return nil
	end
	if a=="glimmer"and b=="armed"then return if c==nil then {kind="arm"}else nil end
	local seq=Shots.Sequences[a]
	if not seq then return nil end
	local part,shape=nil,nil
	for _,w in ipairs({b,c})do
		if Shots.Shapes[w]and shape==nil then shape=w
		elseif((seq.parts and table.find(seq.parts,w))or(seq.options and table.find(seq.options,w)))and part==nil and shape==nil then part=w
		else return nil end
	end
	if shape and not table.find(seq.shapes,shape)then return nil end
	return {kind="take",id=a,part=part,shape=shape}
end

return table.freeze(Shots)
