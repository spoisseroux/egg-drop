-- The rare-hatch party (slice R1, artifacts/handoff-2026-12/FABLE-BRIEFS.md 3.1, PLAN-G2-M1-R1.md R1; switch
-- rare_hatch_party). Client only, on HatchAnnounceClient's packet (no wire change: the same packet, queue, limits and
-- audience as the chat line, so the hatcher's own reveal comes first). Every part is local to this client: the pets only
-- change here (PetReactions, the visual's own wave), nothing replicates, nobody is rewarded.
--
--   Rare     today's burst, silent
--   Epic     the burst, a star fountain over the hatcher (40 stars up 10 studs over 1.6 s in the tier's colour), every
--            free pet within 60 studs of the viewer hops once (pleased face), the hops rippling 0.05 s per 10 studs from
--            the hatcher; from the hatcher's spot, 3D to 120 studs: reveal_shimmer .25 and tip_chime_1 +7 semitones .2
--   Sparkle  Epic's with 60 stars up 14 studs in gold, two hops, 20 pale petals round the viewer, and tip_chime_2 a fifth
--            above (+14) and cup_shine .2
--   Glimmer  the fountain in Glimmer's three colours, a shooting star over the hatcher, 40 petals, the pets hop then
--            wave; garden_glimmer_bell .30 alone (AUDIO-NOTES: it replaces the stand-in cues)
--   The hatcher's own pet (theirs, as every viewer sees it) does the double hop and a wave.
-- Gates: a viewer who is not free (the deck, focus, a reveal, the dash, a menu or an onboarding beat: init's free()) gets
-- the chat line only. Reduced Motion: the line and one chime. AliveBudget 2: the line and the burst. At most 12 pets; a
-- pet that is held, cared for, petted, focused or busy with a toy never hops. One party voice at a time: a second party
-- inside 4 s is silent. The viewer's camera is never touched.
-- Off (rare_hatch_party off, or anything here failing): HatchAnnounceClient's burst exactly as before.
local Shared=game:GetService("ReplicatedStorage").Shared
local Announce=require(Shared.HatchAnnounce)
local Party={}
Party.Near=60        -- studs from the viewer: pets nearer react
Party.MaxPets=12
Party.Ripple=.05     -- s per 10 studs from the hatcher
Party.SoundGap=4     -- s: a party inside this of the last one is silent
Party.SoundRange=120 -- studs: the party's sound rolls off to nothing
Party.WaveAfter=.6   -- s after the hop: Glimmer's wave
Party.Folder="EggDropRareParty"
Party.Gold=Color3.fromHex("#FFD66B")
Party.Petal=Color3.fromHex("#F6E7EF")
local function tier(t)return table.freeze(t)end
local function cue(name,gain,semitones)return table.freeze({cue=name,gain=gain,semitones=semitones or 0})end
Party.Tiers=table.freeze({
	rare=tier({length=1}),
	epic=tier({length=2.5,fountain=table.freeze({count=40,height=10,time=1.6}),hops=1,
		sounds=table.freeze({cue("reveal_shimmer",.25),cue("tip_chime_1",.2,7)})}),
	sparkle=tier({length=3.5,fountain=table.freeze({count=60,height=14,time=1.6,gold=true}),hops=2,petals=20,
		sounds=table.freeze({cue("reveal_shimmer",.25),cue("tip_chime_1",.2,7),cue("tip_chime_2",.2,14),cue("cup_shine",.2)})}),
	glimmer=tier({length=6,fountain=table.freeze({count=60,height=14,time=1.6,glimmer=true}),hops=1,wave=true,petals=40,shooting=true,
		sounds=table.freeze({cue("garden_glimmer_bell",.3)})}),
})
-- Reduced Motion's one chime per word.
Party.Chime=table.freeze({epic=cue("tip_chime_1",.2,7),sparkle=cue("tip_chime_1",.2,7),glimmer=cue("garden_glimmer_bell",.3)})

-- Pure ---------------------------------------------------------------------------------------------------------------
-- What this viewer draws for one packet's word. nil: the party is off (the caller draws today's burst). ctx = {on (the
-- switch), free (the viewer is in the garden, nothing up), reduced (Reduced Motion), budget (AliveBudget level)}.
-- -> {word, burst, fountain?, hops, wave, petals, shooting, sounds = {cue...}, length}
function Party.plan(word,ctx)
	ctx=ctx or {}
	if ctx.on~=true then return nil end
	word=Announce.word(word) -- an unknown rarity is legendary ("sparkle")
	local t=word and Party.Tiers[word]
	if not t then return nil end
	local out={word=word,burst=false,hops=0,wave=false,petals=0,shooting=false,sounds={},length=t.length}
	if ctx.free~=true then return out end -- the chat line only
	if ctx.reduced==true then
		local chime=Party.Chime[word]
		if chime then out.sounds={chime}end
		return out
	end
	out.burst=true
	if(tonumber(ctx.budget)or 0)>=2 then return out end
	out.fountain=t.fountain;out.hops=t.hops or 0;out.wave=t.wave==true;out.petals=t.petals or 0;out.shooting=t.shooting==true
	out.sounds=t.sounds or {}
	return out
end
-- Pure: may a party speak now (one voice at a time: nothing in the last SoundGap s)?
function Party.mayVoice(last,now)
	return type(now)=="number"and(type(last)~="number"or now-last>=Party.SoundGap)
end
-- Pure: may this pet visual hop (free: not held, cared for, petted, focused, posed for a reveal or busy with a toy)?
function Party.petFree(v)
	if type(v)~="table"or v.destroyed then return false end
	if v.careState or v.petting or v.focusPose or v.gardenFocus or v.focused or v.held or v.cuddle or v.revealPose then return false end
	local a=v.gardenAction
	if a=="toyReturn"or a=="greet"or a=="shove"or a=="focus"or a=="race"or a=="park"then return false end
	return v.worldContext~=false
end
-- Pure: the pets that hop and when. list = {{id, viewer (studs from the viewer), hatcher (studs from the hatcher),
-- free}}. -> {{id, delay}} nearest the viewer first, within Near, free only, at most MaxPets; delay = Ripple per 10 studs
-- from the hatcher.
function Party.hoppers(list)
	local near={}
	for _,p in ipairs(type(list)=="table"and list or {})do
		if type(p)=="table"and p.free==true and type(p.viewer)=="number"and p.viewer<=Party.Near then table.insert(near,p)end
	end
	table.sort(near,function(a,b)return a.viewer<b.viewer end)
	local out={}
	for i=1,math.min(Party.MaxPets,#near)do
		local p=near[i]
		table.insert(out,{id=p.id,delay=Party.Ripple*math.max(0,tonumber(p.hatcher)or 0)/10})
	end
	return out
end
-- Pure: a fountain's colours (a ColorSequence's keypoints as {time, Color3}).
function Party.colours(word,spec)
	if spec and spec.glimmer then
		local c=Announce.GlimmerColours
		return {{0,c[1]},{.5,c[2]},{1,c[3]}}
	end
	local tint=if spec and spec.gold then Party.Gold else(Announce.Colours[word]or Party.Gold)
	return {{0,tint},{1,tint}}
end

-- The game's half ----------------------------------------------------------------------------------------------------
-- init.client gives the gates once (Party.setGate): free() (the viewer is free for a party), pets() -> {visual...} (my
-- own pet and the visitors' and guests' in the garden), own(userId) -> visual or nil (that player's pet as I see it).
local gate={}
function Party.setGate(g)if type(g)=="table"then gate=g end end
local lastVoice=nil
local warned=false
local function warnOnce(problem)if not warned then warned=true;warn("[RareParty] "..tostring(problem))end end
local function reducedMotion()
	local ok,on=pcall(function()return game:GetService("GuiService").ReducedMotionEnabled end)
	return ok and on==true
end
-- The plan for a packet as this client is now. nil = off (draw today's burst).
function Party.planFor(packet)
	if type(packet)~="table"or not Announce.extraOn("party")then return nil end
	local free=false
	if gate.free then local ok,yes=pcall(gate.free);free=ok and yes==true end
	local budget=0
	pcall(function()budget=require(script.Parent.AliveBudget).level()end)
	return Party.plan(packet.word,{on=true,free=free,reduced=reducedMotion(),budget=budget})
end
local function folder()
	local found=workspace:FindFirstChild(Party.Folder)
	if found then return found end
	local made=Instance.new("Folder");made.Name=Party.Folder;made.Parent=workspace
	return made
end
local function anchor(at,life)
	local part=Instance.new("Part")
	part.Name="RarePartyAnchor"
	part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch,part.CastShadow=true,false,false,false,false
	part.Transparency=1;part.Size=Vector3.new(.2,.2,.2);part.CFrame=CFrame.new(at)
	part.Parent=folder()
	game:GetService("Debris"):AddItem(part,life)
	return part
end
local function sequence(points)
	local keys={}
	for _,p in ipairs(points)do table.insert(keys,ColorSequenceKeypoint.new(p[1],p[2]))end
	return ColorSequence.new(keys)
end
local Spark="rbxasset://textures/particles/sparkles_main.dds"
local function fountain(at,word,spec)
	local part=anchor(at,spec.time+2)
	local e=Instance.new("ParticleEmitter")
	e.Texture=Spark;e.Rate=0;e.Color=sequence(Party.colours(word,spec))
	e.LightEmission,e.LightInfluence=1,0
	e.Lifetime=NumberRange.new(spec.time*.8,spec.time)
	-- rising `height` studs over `time` s against a little drag
	local speed=spec.height/spec.time*1.35
	e.Speed=NumberRange.new(speed*.85,speed)
	e.EmissionDirection=Enum.NormalId.Top;e.SpreadAngle=Vector2.new(16,16);e.Drag=.6
	e.Acceleration=Vector3.new(0,-speed*.35,0)
	e.Rotation=NumberRange.new(0,360);e.RotSpeed=NumberRange.new(-90,90)
	e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.55),NumberSequenceKeypoint.new(.7,.45),NumberSequenceKeypoint.new(1,0)})
	e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.8,.15),NumberSequenceKeypoint.new(1,1)})
	e.Parent=part
	e:Emit(spec.count)
end
local function petals(count)
	local camera=workspace.CurrentCamera
	if not camera or count<=0 then return end
	local at=camera.Focus.Position+Vector3.new(0,9,0)
	local part=anchor(at,7)
	part.Size=Vector3.new(16,.2,16)
	local e=Instance.new("ParticleEmitter")
	local texture=nil
	pcall(function()texture=require(Shared.LifeArt).Petal end)
	e.Texture=texture or Spark;e.Rate=0;e.Color=ColorSequence.new(Party.Petal)
	e.Shape=Enum.ParticleEmitterShape.Box;e.EmissionDirection=Enum.NormalId.Bottom
	e.Lifetime=NumberRange.new(3.5,5);e.Speed=NumberRange.new(1,2);e.Acceleration=Vector3.new(.6,-.8,.3)
	e.Rotation=NumberRange.new(0,360);e.RotSpeed=NumberRange.new(-60,60)
	e.Size=NumberSequence.new(.22);e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.1),NumberSequenceKeypoint.new(.85,.2),NumberSequenceKeypoint.new(1,1)})
	e.Parent=part
	e:Emit(count)
end
-- One shooting star over the hatcher: a bright Beam streak across the sky, by day too (LifeScene's star, brighter).
local function shootingStar(at)
	local part=anchor(at+Vector3.new(0,46,0),2)
	local a0,a1=Instance.new("Attachment"),Instance.new("Attachment")
	a0.Position=Vector3.new(-30,6,0);a1.Position=Vector3.new(-30,6,0)
	a0.Parent=part;a1.Parent=part
	local beam=Instance.new("Beam")
	beam.Attachment0,beam.Attachment1=a0,a1
	beam.Color=sequence(Party.colours("glimmer",{glimmer=true}))
	beam.LightEmission,beam.LightInfluence=1,0
	beam.Width0,beam.Width1=.9,0
	beam.FaceCamera=true;beam.Segments=1
	beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,1)})
	beam.Parent=part
	local Tween=game:GetService("TweenService")
	local head=Tween:Create(a0,TweenInfo.new(.7,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Position=Vector3.new(30,-6,0)})
	local tail=Tween:Create(a1,TweenInfo.new(.9,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Position=Vector3.new(30,-6,0)})
	head:Play();task.delay(.12,function()tail:Play()end)
end
local function voice(at,sounds)
	local now=os.clock()
	if #sounds==0 or not Party.mayVoice(lastVoice,now)then return end
	lastVoice=now
	local Audio=require(script.Parent.BoardAudio)
	local part=anchor(at,8)
	local group=game:GetService("SoundService"):FindFirstChild("EggDropSFX")
	for _,s in ipairs(sounds)do
		local uri=Audio.uri(s.cue)
		if uri then
			local sound=Instance.new("Sound")
			sound.SoundId=uri;sound.Volume=s.gain;sound.PlaybackSpeed=2^((s.semitones or 0)/12)
			sound.RollOffMode=Enum.RollOffMode.InverseTapered;sound.RollOffMinDistance=12;sound.RollOffMaxDistance=Party.SoundRange
			if group then sound.SoundGroup=group end
			sound.Parent=part
			sound:Play()
		end
	end
end
local function hop(visual,times,wave)
	local Reactions=require(script.Parent.PetReactions)
	if Reactions.trigger(visual,if times>=2 then "win"else "cheer",os.clock())then
		visual.poseDirty=true
		if wave and visual.greet then task.delay(Party.WaveAfter,function()if not visual.destroyed then pcall(visual.greet,visual)end end)end
	end
end
-- Draws one plan for one packet (the caller has drawn the burst when plan.burst). Every step is protected.
function Party.play(packet,plan)
	if type(plan)~="table"or type(packet)~="table"then return end
	local Players=game:GetService("Players")
	local player=Players:GetPlayerByUserId(packet.userId)
	local character=player and player.Character
	local root=character and(character:FindFirstChild("HumanoidRootPart")or character:FindFirstChild("Head"))
	local at=if root and root:IsA("BasePart")then root.Position else nil
	if at then
		local ok,problem=pcall(voice,at,plan.sounds or {})
		if not ok then warnOnce(problem)end
	end
	if not plan.burst or not at then return end
	if plan.fountain then local ok,problem=pcall(fountain,at+Vector3.new(0,2,0),plan.word,plan.fountain);if not ok then warnOnce(problem)end end
	if plan.shooting then pcall(shootingStar,at)end
	if plan.petals>0 then pcall(petals,plan.petals)end
	if plan.hops>0 then
		local ok,problem=pcall(function()
			local camera=workspace.CurrentCamera
			local me=Players.LocalPlayer.Character
			local mine=me and me:FindFirstChild("HumanoidRootPart")
			local from=(mine and mine.Position)or(camera and camera.Focus.Position)or at
			local hatcherPet=gate.own and gate.own(packet.userId)or nil
			local list,byId={},{}
			for i,v in ipairs(gate.pets and gate.pets()or {})do
				if v~=hatcherPet and type(v)=="table"and typeof(v.origin)=="Vector3"then
					byId[i]=v
					table.insert(list,{id=i,viewer=(v.origin-from).Magnitude,hatcher=(v.origin-at).Magnitude,free=Party.petFree(v)})
				end
			end
			for _,h in ipairs(Party.hoppers(list))do
				local v=byId[h.id]
				task.delay(h.delay,function()if Party.petFree(v)then hop(v,plan.hops,plan.wave)end end)
			end
			-- the hatcher's own pet: the double hop and a wave on every viewer's screen
			if hatcherPet and Party.petFree(hatcherPet)then hop(hatcherPet,2,true)end
		end)
		if not ok then warnOnce(problem)end
	end
end

return Party
