local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local DisplayAssets=require(script.Parent.HatchDisplayAssets)
local MusicTracks=require(script.Parent.MusicTracks)

local Audio = {}
Audio.__index = Audio

-- Only IDs for the original WAVs in assets/audio belong here.
local assetIds = {
	aim = 78319039170839,
	drop = 125552140473053,
	land = 114394270790206,
	bank = 137957843347780,
	merge_bubble = 132946666827827,
	merge_jelly = 100118672776397,
	merge_chain = 72145493661024,
	charge = 101582196091552,
	hatch_rise = 108923415809497,
	hatch = 124797289860370,
	pet = 104178433438245,
	puddle = 79464813520035,
	wick = 73790979677763,
	orbit = 105659319683342,
	overflow = 101342613025976,
	retry = 80753325038930,
	menu = 74679010378287,
	-- Hatch rarity stings (QA v735 H3, approved by Spencer 2026-11-15): synthesised from
	-- scratch by scripts/synth_hatch_rarity.py; masters in assets/audio/custom/.
	rarity_common = 103455905961997,
	rarity_uncommon = 121273502108143,
	rarity_rare = 87043456244614,
	-- v2 Rare jackpot layer, under the Rare sting (scripts/synth_hatch_jackpot.py, uploaded
	-- 2026-11-19; V2-HATCH-REDESIGN R1.1). The calm layer plays under Reduced Motion.
	hatch_jackpot = 125080180187325,
	hatch_jackpot_calm = 125229335467544,
}
-- PLACEHOLDER sounds (assets/audio/placeholder/, uploaded 2026-11-13). Spencer's own
-- audio replaces these; see assets/audio/placeholder/PLACEHOLDER-AUDIO.md.
local placeholderIds = {
	count_blip = 108647439201867, danger_enter = 71704518273465, danger_clear = 86858776986054, danger_tick = 122357660151659,
	deck_boot = 121880800893112, quest_complete = 112750571745350, bear_boop = 110282522210689,
	reveal_hush = 75961612982659, spot_on = 93433115588030, streak_whoosh = 122156273335998,
	reveal_shimmer = 71554174288583, tag_slam = 90906080983451, name_slam = 131679952336458,
	desc_tick = 75005899109415, spin_whoosh = 88149004355893, shimmer_loop = 120156969856514,
	reveal_out = 88912365203095, goal_tick = 103058048084589, row_flip = 135375361476574,
	star_land = 134977919634272, stars_total = 86488710361812, new_best = 130207329583484,
	egg_ready = 84150737933826, meter_fill = 71482588822934, win = 118201763537475,
	lose = 103783283368544, egg_wobble = 103643084989292, egg_crack_glint = 73765307779351,
	egg_select = 133779589657893,
}
for cue, id in pairs(placeholderIds) do assetIds[cue] = id end
-- v2 Stat Snack feeding (V2-FEEDING-RUNES-ONBOARDING 3.3): synthesized by scripts/synth_feeding_sfx.py,
-- uploaded 2026-11-19 (artifacts/v2-feeding-runes-2026-11-19/sfx/asset-ids.json). Not heard by Spencer yet.
local snackIds = {
	snack_nom_a = 118900084273341, snack_nom_b = 126750068296693, snack_nom_c = 116046377032257,
	snack_crunch_feast = 130468203740981, snack_gulp = 94280129016754, snack_happy_squeak = 118931768213631,
	snack_happy_coo = 108894686063251, snack_boost_sparkle = 71807243055819, snack_sniff = 129720431098904,
	snack_refuse_hm = 130546625018025,
}
-- Suggested gains from the SFX README.
Audio.SnackGain = table.freeze({ snack_nom_a = .7, snack_nom_b = .7, snack_nom_c = .7, snack_crunch_feast = .85, snack_gulp = .5,
	snack_happy_squeak = .6, snack_happy_coo = .65, snack_boost_sparkle = .7, snack_sniff = .45, snack_refuse_hm = .55 })
for cue, id in pairs(snackIds) do assetIds[cue] = id end
-- Stars bought with Robux (Spencer 2026-11-22), synthesised by scripts/synth_stars_bought.py (candidate A,
-- Fable; assets/audio/custom/egg_drop_stars_bought.wav). Not heard by Spencer yet.
assetIds.stars_bought = 105056947696236
Audio.StarsBoughtGain = .7
-- Garden Dash finish cues (RACE-AND-MUSIC-LOOK 1.1, 2.3 to 2.5; Spencer 2026-11-25 "race finish song"). PLACEHOLDERS:
-- original synthesis by scripts/synth_dash_stings.py (assets/audio/custom/egg_drop_dash_*.wav, egg_drop_star_land.wav,
-- egg_drop_stars_total.wav), uploaded 2026-11-25, not heard by Spencer yet. Only where Dash is built (its ceiling: the
-- beta place and Studio): the live game makes no voice for them and keeps the old star_land / stars_total placeholders.
Audio.DashIds = table.freeze({ dash_line = 125779668709193, dash_win = 137026770315578, dash_place = 98686110410220,
	dash_best = 137334804716055, star_land = 138573712497210, stars_total = 83819844607705 })
Audio.DashCues = table.freeze({ "dash_line", "dash_win", "dash_place", "dash_best" })
-- Spec seam: the ceiling is read once, when this module loads.
function Audio.dashCeiling()
	local ok, on = pcall(function()
		return require(game:GetService("ReplicatedStorage"):WaitForChild("Shared", 5):WaitForChild("Dash", 5)).ceiling()
	end)
	return ok and on == true
end
-- Deck v2 stamps and tension (Fable, scripts/synth_deck_v2_stamps.py, original synthesis; uploaded 2026-12-02,
-- artifacts/deck-difficulty-2026-12-02/audio/asset-ids.json). The pitch steps are baked in: play each at pitch 1.
Audio.DeckIds = table.freeze({ deck_stamp_1 = 114998979683660, deck_stamp_2 = 86333728644297, deck_stamp_3 = 131925979254329,
	deck_stamp_perfect = 70427863114219, deck_jackpot = 139322963094157, deck_phew = 70381599421605,
	deck_big_one = 132508337245741, deck_tidy_relight = 86261322697910 })
-- Fable's suggested playback volumes.
Audio.DeckGain = table.freeze({ deck_stamp_1 = .5, deck_stamp_2 = .5, deck_stamp_3 = .52, deck_stamp_perfect = .45,
	deck_jackpot = .6, deck_phew = .32, deck_big_one = .38, deck_tidy_relight = .28 })
for cue, id in pairs(Audio.DeckIds) do assetIds[cue] = id end
-- Dedicated voice pool reuses the existing80ms body; no new asset or loop.
assetIds.hatch_finish=placeholderIds.goal_tick
Audio.PlaceholderIds = placeholderIds
local cues = {
	"aim", "drop", "land", "bank", "merge_bubble", "merge_jelly", "merge_chain",
	"charge", "hatch_rise", "hatch", "pet", "puddle", "wick", "orbit", "retry", "menu",
	"deck_boot", "quest_complete",
	-- Round danger (UI-SPEC-REDESIGN-MENUS 6.3): one soft entry cue when the stack
	-- goes over the fill line and a short chime when it clears. They replace the
	-- repeating `overflow` blip.
	"danger_enter", "danger_clear", "danger_tick",
	-- Celebrations (UI-SPEC-REDESIGN-CELEBRATIONS 1.7, 2.9; CelebrationKit.Cues) and the
	-- Hatch eggs preview. Placeholder sounds until Spencer's land.
	"bear_boop", "reveal_hush", "spot_on", "streak_whoosh", "reveal_shimmer", "tag_slam", "name_slam",
	"desc_tick", "spin_whoosh", "shimmer_loop", "reveal_out", "goal_tick", "row_flip", "star_land",
	"stars_total", "new_best", "egg_ready", "meter_fill", "win", "lose",
	"egg_wobble", "egg_crack_glint", "egg_select",
	-- Item reveal: one sting per rarity tier (HatchRarityCue.events).
	"rarity_common", "rarity_uncommon", "rarity_rare", "hatch_jackpot", "hatch_jackpot_calm",
	-- Results count-up: one very short blip per +1 Star, each cut by the next
	-- (batch 2026-11-13 R1). No id yet; the coordinator uploads a placeholder.
	"count_blip",
	-- v2 Stat Snack feeding.
	"snack_nom_a", "snack_nom_b", "snack_nom_c", "snack_crunch_feast", "snack_gulp", "snack_happy_squeak",
	"snack_happy_coo", "snack_boost_sparkle", "snack_sniff", "snack_refuse_hm",
	-- Stars bought with Robux (PurchaseCue).
	"stars_bought",
	-- Deck v2 stamps and tension.
	"deck_stamp_1", "deck_stamp_2", "deck_stamp_3", "deck_stamp_perfect", "deck_jackpot", "deck_phew", "deck_big_one",
	"deck_tidy_relight",
}
-- Cues named by the UI spec whose sound files are not delivered yet
-- (AUDIO-HANDOFF.md). They have no voice, so play() is a quiet no-op.
Audio.PendingCues = {}
-- World music voice volume. Was 0.13 for the -38 LUFS v3 texture; Spencer's garden
-- loop is mastered about 6 dB over the -24 dBFS RMS loop target, so it sits lower.
-- Spencer 2026-11-21: "turn up the music a bit in the world": .07 -> .088 (about +2 dB).
Audio.MusicVolume = 0.088
local fieldCues={"aim","drop","land","bank","merge_bubble","merge_jelly","merge_chain"}
table.insert(cues,"hatch_finish")
if Audio.dashCeiling() then
	for cue, id in pairs(Audio.DashIds) do assetIds[cue] = id end
	for _, cue in ipairs(Audio.DashCues) do table.insert(cues, cue) end
end
-- Only newly reviewed v3 timestamped SFX are eligible here. Rejected/held
-- music and superseded 6s/4s bursts are never mapped by this owner.
-- Beta 12 S2: the new-tip chime's slot (TipChime). No voice until it has an id: play() answers false.
do
 -- Beta 14 Q6: six kalimba variants, tip_chime_1..6 (TipChime.SoundIds); an empty slot has no voice.
 local Chime=require(script.Parent.TipChime)
 for i=1,Chime.Count do
  local cue=Chime.cue(i)
  Audio.PendingCues[cue]=true
  local id=Chime.SoundIds[i]
  if id then assetIds[cue]=id;table.insert(cues,cue)end
 end
end
-- The egg corner's machine (EggMachineClient; EGG-CORNER-LOOK 2, the capsule shot CAPSULE-AND-HUD-LOOK U5). Original
-- synthesis (scripts/synth_machine_sounds.py, assets/audio/custom/egg_drop_<cue>.wav), uploaded 2026-11-25, not heard by
-- Spencer yet. Each file peaks at -3 dBFS; Machine.Volume sets the level. The landing thud is `land`. Only where the
-- machine can exist (the onboarding v3 ceiling: the beta place and Studio): the live game makes no voice for them, and
-- a cue without a voice is a quiet no-op.
Audio.MachineIds=table.freeze({
 crank_click_1=80145630517471,crank_click_2=103028779427056,crank_click_3=95185845064038,
 egg_tok_1=115718671572041,egg_tok_2=133278151407385,egg_tok_3=116348629619722,
 crank_clunk=126573816533590,egg_roll=131591846822206,
 screen_tuck=98215509809194,screen_rise=123805069909569,cup_shine=88645313518761,
})
function Audio.machineCeiling()
 local ok,on=pcall(function()
  return require(game:GetService("ReplicatedStorage"):WaitForChild("Shared",5):WaitForChild("EggCorner",5)).ceiling()
 end)
 return ok and on==true
end
do
 local built=Audio.machineCeiling()
 for _,cue in ipairs({"egg_tok_1","egg_tok_2","egg_tok_3","crank_click_1","crank_click_2","crank_click_3","crank_clunk","egg_roll",
  "screen_tuck","screen_rise","cup_shine"})do
  Audio.PendingCues[cue]=true
  if built then assetIds[cue]=Audio.MachineIds[cue];table.insert(cues,cue)end
 end
end
-- The ASMR hatch (HatchAsmr; ASMR-AND-SCALE-LOOK 1): settle, two cracks, creaks, the pop, flakes and the exhale, 24
-- one-shots. Original synthesis (scripts/synth_asmr.py, assets/audio/custom/egg_drop_<cue>.wav), not heard by Spencer
-- yet. TODO(upload): the coordinator uploads each file and puts its asset id here; 0 = not uploaded = no voice (play()
-- answers false, quietly; the buzz still plays). Only where the switch can be on (Alive "asmr": the beta place and
-- Studio): the live game makes no voice for them.
Audio.AsmrIds=table.freeze({ -- uploaded 2026-11-25 (scripts/synth_asmr.py), artifacts/qa-2026-11-26-beta18/asmr-sounds/asset-ids.json
 asmr_egg_set_a=91020394353931,asmr_egg_set_b=104868695089653,asmr_egg_set_c=74341448004566,
 asmr_crack1_a=100082344769041,asmr_crack1_b=116139382558903,asmr_crack1_c=132946195308632,
 asmr_crack2_a=138539714613953,asmr_crack2_b=108722985448276,asmr_crack2_c=99067855392633,
 asmr_creak_a=126603149907488,asmr_creak_b=72365513392085,asmr_creak_c=102137827815721,
 asmr_creak_long_a=93250848249221,asmr_creak_long_b=123124469154959,
 asmr_pop_a=116724339672082,asmr_pop_b=101514901903620,asmr_pop_c=95490790955615,
 asmr_flake_a=100519844449210,asmr_flake_b=140450768912203,asmr_flake_c=131572750296508,asmr_flake_d=129417574885837,asmr_flake_e=103272400540919,
 asmr_exhale_a=87983689729719,asmr_exhale_b=118403792986106,
})
function Audio.asmrCeiling()
 local ok,on=pcall(function()
  return require(game:GetService("ReplicatedStorage"):WaitForChild("Shared",5):WaitForChild("Alive",5)).ceiling("asmr")
 end)
 return ok and on==true
end
do
 local built=Audio.asmrCeiling()
 for _,cue in ipairs(require(script.Parent.HatchAsmr).cues())do
  Audio.PendingCues[cue]=true
  local id=Audio.AsmrIds[cue]
  if built and type(id)=="number"and id>0 then assetIds[cue]=id;table.insert(cues,cue)end
 end
end
-- Onboarding v2 step 2 (FirstHatchStory.Sounds, ONBOARDING-V2.md): the stork's soft cloth whooshes, its two woody beak
-- clicks and the blanket's rustle, to synthesise with scripts/synth_asmr.py. EMPTY SLOTS: 0 = not made or uploaded yet =
-- no voice (play() answers false, quietly). Put each uploaded asset id here. Beta 42 note 12 (POINTER-STORK-BRIEF 2b):
-- the recipes are in scripts/synth_asmr.py (assets/audio/custom/stork_*.wav, blanket_rustle.wav), plus the coo
-- (stork_coo: "hoo-roo", once as the glide ends and again at the nod).
Audio.StorkIds=table.freeze({stork_flap_a=102190849490099,stork_flap_b=120255031193805,stork_flap_c=97824823079535,stork_clack=73181136590449,blanket_rustle=129056850979947,stork_coo=99129633711149,
 -- Fable's cathartic crack (AERO-JUICE-BRIEF 4, FirstHatchStory.Takes): new takes, EMPTY SLOTS until synthesised and
 -- uploaded. tap_knuckle (dry fingernail on shell, 40 ms), shell_scatter (a dry clatter tail, 0.6 s), crumb_bounce,
 -- asmr_crack3 (thicker, stage 3).
 tap_knuckle_a=0,tap_knuckle_b=0,tap_knuckle_c=0,shell_scatter_a=0,shell_scatter_b=0,
 crumb_bounce_a=0,crumb_bounce_b=0,crumb_bounce_c=0,asmr_crack3_a=0,asmr_crack3_b=0})
for cue,id in pairs(Audio.StorkIds)do
 Audio.PendingCues[cue]=true
 if type(id)=="number"and id>0 then assetIds[cue]=id;table.insert(cues,cue)end
end
-- Deck juice (AERO-JUICE-BRIEF 2 P1, AeroJuice): the merge's sparkle (three glass ticks, chain 2 and up) and sub (a
-- soft thump, tiers IV, V and clears). EMPTY SLOTS: 0 = not made or uploaded yet = no voice of their own; until then
-- each layer plays its stand-in from the ids above (AeroStandIns: cue, speed, gain scale), so the layer is heard now.
-- Deck feel 2 (DECK-FEEL2-PLAN 6, Fable's call 5; DeckFeel2.Slots): the sounds Fable will make, EMPTY SLOTS the same way:
-- six dry crunches, the glass thunk (tier V), the low bloom (V's sub), the chain riser (5b, not played yet). Until then
-- the crunch and the thunk play DeckFeel2.StandIns (playLayer); the bloom and the riser stay silent.
Audio.AeroIds=table.freeze({merge_glass_tick_a=0,merge_glass_tick_b=0,merge_glass_tick_c=0,merge_thump=0,
 merge_crunch_a=0,merge_crunch_b=0,merge_crunch_c=0,merge_crunch_d=0,merge_crunch_e=0,merge_crunch_f=0,
 merge_glass_thunk=0,merge_bloom=0,chain_riser=0})
-- The sparkle's stand-in is today's chain accent at about today's level (.18 x 2).
Audio.AeroStandIns=table.freeze({merge_glass_tick=table.freeze({"merge_chain",1,2}),merge_thump=table.freeze({"land",.62,1})})
for cue,id in pairs(Audio.AeroIds)do
 Audio.PendingCues[cue]=true
 if type(id)=="number"and id>0 then assetIds[cue]=id;table.insert(cues,cue)end
end
for _,kind in ipairs({"bear","toy","hue","material","feature"})do
 local id=DisplayAssets.Audio["hatch_"..kind]
 if id then local cue="hatch_display_"..kind;assetIds[cue]=id;table.insert(cues,cue)end
end
-- Slice R1 (artifacts/handoff-2026-12/AUDIO-NOTES.md): the Glimmer finish's sting (HatchRarityCue.Sting.Glimmer) and the
-- garden party's Glimmer bell (RareHatchParty, 3D from the hatcher).
assetIds.rarity_glimmer=97475046676981;table.insert(cues,"rarity_glimmer")
assetIds.garden_glimmer_bell=75839178316972;table.insert(cues,"garden_glimmer_bell")
-- Slice M1 (AUDIO-NOTES.md): the pet sneeze (MomentsClient: the family pitch, its "chi" .20 s in, volume .40).
assetIds.pet_sneeze=91186131622103;table.insert(cues,"pet_sneeze")

function Audio.uri(cue)
	local id = assetIds[cue]
	if id then
		return "rbxassetid://" .. id
	elseif RunService:IsStudio() and game.PlaceId == 0 then
		return "rbxasset://sounds/egg-drop-polish/egg_drop_" .. cue .. ".wav"
	end
	return nil
end

function Audio.new()
	local group = Instance.new("SoundGroup")
	group.Name = "EggDropSFX"
	group.Volume = 0
	group.Parent = SoundService
	local self = setmetatable({ voices = {}, indices = {}, group = group,
		musicEnabled = true, deviceActive = true, ducks = {}, connections = {} }, Audio)
	-- Music: Spencer's original garden loop (assets/audio/music/garden-loop.wav, 2026-11-16).
	for name, id in pairs({ Music = 70486364707324, Purr = 80835586668229 }) do
		local loopGroup = Instance.new("SoundGroup")
		loopGroup.Name, loopGroup.Volume, loopGroup.Parent = "EggDrop" .. name, 0, SoundService
		local voice = Instance.new("Sound")
		voice.Name, voice.SoundId = "EggDrop_" .. name, "rbxassetid://" .. id
		voice.Looped, voice.Volume, voice.SoundGroup, voice.Parent = true, 0, loopGroup, SoundService
		self[string.lower(name)] = { voice = voice, group = loopGroup, ready = false }
	end
	table.insert(self.connections, UserInputService.WindowFocusReleased:Connect(function()
		self:setDeviceActive(false)
	end))
	table.insert(self.connections, UserInputService.WindowFocused:Connect(function()
		self:setDeviceActive(true)
	end))
	-- Beta (44) note 2: a WindowFocused that never comes (alt-tab back by a click) left every effect muted. Any input
	-- means the player is here again.
	table.insert(self.connections, UserInputService.InputBegan:Connect(function()
		if self.deviceActive == false then self:setDeviceActive(true) end
	end))
	local warmup = {}
	local missing = {}
	for _, cue in ipairs(cues) do
		local uri = Audio.uri(cue)
		if uri then
			local count = if cue == "merge_bubble" or cue == "merge_jelly" then 3 else 1
			local voices = {}
			for index = 1, count do
				local voice = Instance.new("Sound")
				voice.Name = "EggDrop_" .. cue
				voice.SoundId = uri
				voice.SoundGroup = group
				voice.Parent = SoundService
				voices[index] = voice
			end
			self.voices[cue] = voices
			table.insert(warmup, voices[1])
		elseif not Audio.PendingCues[cue] then
			table.insert(missing, cue)
		end
	end
	if #missing > 0 then
		warn("Egg Drop has no audio asset IDs for " .. table.concat(missing, ", "))
	end
	if #warmup > 0 then
		task.spawn(function()
			local failed = {}
			local ok = pcall(function() ContentProvider:PreloadAsync(warmup, function(id, status)
				if status ~= Enum.AssetFetchStatus.Success then
					table.insert(failed, id)
				end
			end) end)
			self.warmupDone = true
			if not self.destroyed and (not ok or #failed > 0) then
				warn("Egg Drop could not load audio " .. table.concat(failed, ", "))
			end
		end)
	end
	for _, loop in ipairs({ self.music, self.purr }) do
		task.spawn(function()
			local success = true
			local ok = pcall(function()
				ContentProvider:PreloadAsync({loop.voice}, function(_, status)
					if status ~= Enum.AssetFetchStatus.Success then success = false end
				end)
			end)
			if self.destroyed then return end
			loop.ready = ok and success and loop.voice.IsLoaded
			if not loop.ready then warn("Egg Drop could not load " .. loop.voice.Name) end
			-- Only music is eligible for a deferred start. Purr needs a new gesture.
			self:refreshLoops()
		end)
	end
	return self
end

function Audio:fade(loop, volume, complete)
	loop.epoch = (loop.epoch or 0) + 1
	local epoch = loop.epoch
	if loop.tween then loop.tween:Cancel(); loop.tween = nil end
	if self.tween then
		self.tween(loop.voice, volume, function()
			if not self.destroyed and loop.epoch == epoch and complete then complete() end
		end)
		return
	end
	local tween = TweenService:Create(loop.voice, TweenInfo.new(0.06), {Volume = volume})
	loop.tween = tween
	tween.Completed:Once(function(state)
		if not self.destroyed and loop.epoch == epoch and state == Enum.PlaybackState.Completed then
			loop.tween = nil
			if complete then complete() end
		end
	end)
	tween:Play()
end

function Audio:refreshLoops()
	if self.destroyed or not self.music then return end
	local master = self.master or 0
	local duck = 1
	for _, gain in pairs(self.ducks) do duck = math.min(duck, gain) end
	self.music.group.Volume = master * duck
	self.purr.group.Volume = master
	local music = self.music
	-- MUSIC-BRIEF 3 (Alive music2): once the day and night pair has loaded, it plays in today's loop's place.
	local two = self.garden2
	if two and two.ready then
		music.voice.Volume, music.paused = 0, false
		if music.voice.IsPlaying then music.voice:Stop() end
		self:playGarden2(master > 0 and self.musicEnabled, self.deviceActive)
		return
	end
	if master > 0 and self.musicEnabled and self.deviceActive and music.ready then
		music.voice.Volume = Audio.MusicVolume
		-- QA Q2.6: back in focus, the world music carries on from where it paused.
		if music.paused then music.paused = false; music.voice:Resume()
		elseif not music.voice.IsPlaying then music.voice:Play() end
	elseif master > 0 and self.musicEnabled and music.ready and not self.deviceActive then
		-- Window unfocused: pause (keeps TimePosition) instead of Stop (rewinds to 0).
		music.voice.Volume = 0
		if music.voice.IsPlaying then music.voice:Pause(); music.paused = true end
	else
		music.voice.Volume = 0
		music.paused = false
		music.voice:Stop()
	end
end

-- MUSIC-BRIEF 3 (Alive music2; AmbientAudio drives it, MusicTracks holds the rules): the garden's day and night
-- voices, both in the world music's own group, so the master, every duck (deck round, race, hill zone, hatch, boot,
-- display), the music toggle and focus reach both exactly as they reach today's loop. Started together at the same
-- second, paused and resumed together, the night voice running whenever the garden hour runs; the crossfade is
-- equal power on the night weight w (stepGarden2). spec = {day = id, night = id}; nil puts today's loop back.
function Audio:setGarden2(spec)
	if self.destroyed or not self.music then return false end
	local two = self.garden2
	if two then
		self.garden2 = nil
		for _, voice in ipairs({ two.day, two.night }) do voice:Stop(); voice:Destroy() end
	end
	if spec then
		local function voice(name, id)
			local made = Instance.new("Sound")
			made.Name, made.SoundId = "EggDrop_" .. name, "rbxassetid://" .. id
			made.Looped, made.Volume, made.SoundGroup, made.Parent = true, 0, self.music.group, SoundService
			return made
		end
		two = { day = voice("GardenDay", spec.day), night = voice("GardenNight", spec.night), ready = false, w = 0,
			hour = false, check = 0, paused = false }
		self.garden2 = two
		task.spawn(function()
			local fine = true
			local ok = pcall(function()
				ContentProvider:PreloadAsync({ two.day, two.night }, function(_, status)
					if status ~= Enum.AssetFetchStatus.Success then fine = false end
				end)
			end)
			if self.destroyed or self.garden2 ~= two then return end
			if ok and fine and two.day.IsLoaded and two.night.IsLoaded then
				two.ready = true
				self:refreshLoops()
			else
				-- Never silent: a pair that will not load gives the garden back to today's loop for the session.
				warn("Egg Drop could not load the v2 garden music; today's loop plays")
				self.garden2Failed = true
				self:setGarden2(nil)
			end
		end)
	end
	self:refreshLoops()
	return true
end
function Audio:levelGarden2()
	local two = self.garden2
	local day, night = MusicTracks.gains(two.w, MusicTracks.Exponent)
	two.day.Volume = Audio.MusicVolume * day
	two.night.Volume = Audio.MusicVolume * MusicTracks.NightLevel * night
	return day, night
end
-- refreshLoops' half for the pair: `enabled` = some master and the music toggle on; `active` = the window in focus.
function Audio:playGarden2(enabled, active)
	local two = self.garden2
	local day, night = two.day, two.night
	if enabled and active then
		self:levelGarden2()
		if two.paused then
			-- Back in focus: both carry on from where they paused, in the same frame.
			two.paused = false
			day:Resume()
			if night.IsPaused == true then night:Resume() end
			two.check = 0
		elseif not day.IsPlaying then
			-- Start together, at the same second (joining at night takes w from the clock at once).
			day.TimePosition, night.TimePosition = 0, 0
			day:Play()
			if two.hour then night:Play() end
			two.check = 0
		end
	elseif enabled then
		-- Window unfocused: pause both (keeps the second) instead of Stop (rewinds).
		day.Volume, night.Volume = 0, 0
		if day.IsPlaying then
			day:Pause()
			if night.IsPlaying then night:Pause() end
			two.paused = true
		end
	else
		day.Volume, night.Volume, two.paused = 0, 0, false
		day:Stop(); night:Stop()
	end
end
-- Every frame from AmbientAudio: w = the night weight (MusicTracks.nightWeight), hour = the garden hour runs. The
-- night voice runs only while the hour does; it joins at the day voice's second. Every CheckEvery seconds (and at
-- once after a start or resume) the quieter voice is re-aligned to the louder past MusicTracks.Drift.
function Audio:stepGarden2(dt, w, hour)
	local two = self.garden2
	if self.destroyed or not two then return end
	-- Kept while it loads too, so the first start already has the hour's weight and night voice (joining at night).
	two.w = if type(w) == "number" and w == w then math.clamp(w, 0, 1) else 0
	two.hour = hour == true
	if not two.ready then return end
	local day, night = two.day, two.night
	if not day.IsPlaying then return end
	local dayGain, nightGain = self:levelGarden2()
	if two.hour and not night.IsPlaying then
		night.TimePosition = day.TimePosition
		night:Play()
		two.check = 0
	elseif not two.hour and night.IsPlaying then
		night:Stop()
	end
	two.check -= dt or 0
	if two.check <= 0 then
		two.check = MusicTracks.CheckEvery
		if night.IsPlaying then MusicTracks.sync(day, night, dayGain, nightGain) end
	end
end

function Audio:isMusicEnabled() return self.musicEnabled == true end
function Audio:setDeviceActive(active)
	if self.destroyed then return end
	if self.deviceActive~=(active==true)then self.deviceEpoch=(self.deviceEpoch or 0)+1 end
	self.deviceActive = active == true
	if not self.deviceActive then
		for voice in pairs(self.voiceOwners or {})do voice:Stop()end
		self.voiceOwners=nil
		self:cancelBoot();self:stopField();self:silencePurr()
	end
	self:refreshLoops()
end
function Audio:setMusicEnabled(enabled)
	if self.destroyed then return end
	self.musicEnabled = enabled == true
	self:refreshLoops()
end

function Audio:setPurr(active)
	local loop = self.purr
	if self.destroyed or not loop then return false end
	if active then
		if loop.active then return true end
		if not loop.ready or (self.master or 0) == 0 or not self.deviceActive then return false end
		loop.active = true
		loop.voice.Volume = 0
		loop.voice.TimePosition = 0
		loop.voice:Play()
		self:fade(loop, 0.24)
		return true
	end
	if not loop.active then return false end
	loop.active = false
	self:fade(loop, 0, function() loop.voice:Stop() end)
	return false
end

-- pet2 (PetCuddleUI): the purr loop's pitch follows the Happy heart (.9 to 1.15); 1 puts it back.
function Audio:setPurrPitch(speed)
	local loop=self.purr
	if self.destroyed or not loop then return false end
	speed=math.clamp(tonumber(speed)or 1,.5,2)
	if math.abs(loop.voice.PlaybackSpeed-speed)>.004 then loop.voice.PlaybackSpeed=speed end
	return true
end

function Audio:silencePurr()
	if self.destroyed then return end
	local loop = self.purr
	if not loop then return end
	loop.active, loop.epoch = false, (loop.epoch or 0) + 1
	if loop.tween then loop.tween:Cancel(); loop.tween = nil end
	loop.voice.Volume = 0
	loop.voice:Stop()
end

function Audio:duck(name, duration, gain)
	if not self.music or self.destroyed then return end
	self.duckEpochs = self.duckEpochs or {}
	local epoch = (self.duckEpochs[name] or 0) + 1
	self.duckEpochs[name], self.ducks[name] = epoch, gain
	self:refreshLoops()
	local schedule = self.schedule or task.delay
	schedule(duration, function()
		if self.destroyed or self.duckEpochs[name] ~= epoch then return end
		self.ducks[name] = nil
		self:refreshLoops()
	end)
end

function Audio:play(name, speed, volume, owner)
	local voices = self.voices[name]
	if self.destroyed or not voices or self.group.Volume == 0 or self.deviceActive==false then
		return false
	end
	local index = (self.indices[name] or 0) % #voices + 1
	local voice = voices[index]
	if not voice or voice.IsLoaded==false then
		-- Beta (44) note 2: a cue that never loaded (after the warm-up) was silent with no trace. Studio says so, once per cue.
		if voice and self.warmupDone and RunService:IsStudio() then
			self.unloadedWarned = self.unloadedWarned or {}
			if not self.unloadedWarned[name] then
				self.unloadedWarned[name] = true
				warn("Egg Drop audio cue " .. name .. " is not loaded (" .. tostring(voice.SoundId) .. ")")
			end
		end
		return false
	end
	if name == "hatch_rise" then self:duck("hatch", 1.2, 0.22)
	elseif name == "hatch" then self:duck("hatch", 0.9, 0.22) end
	self.indices[name] = index
	-- A pooled voice still fading its tail from an earlier owner is taken back cleanly.
	local fading = self.fades and self.fades[voice]
	if fading then self.fades[voice] = nil; fading:Cancel() end
	voice.PlaybackSpeed = speed or 1
	voice.Volume = volume or 0.72
	voice.TimePosition = 0
	if owner~=nil then
		self.voiceOwners=self.voiceOwners or {};self.voiceOwners[voice]=owner
	elseif self.voiceOwners then self.voiceOwners[voice]=nil end
	voice:Play()
	return true
end

-- Fade one cue's playing voices out (boot skip: 60 ms). Safe with no voices.
function Audio:fadeCue(name, seconds)
	local voices = self.voices[name]
	if self.destroyed or not voices then return false end
	for _, voice in ipairs(voices) do
		if voice.IsPlaying then
			local tween = TweenService:Create(voice, TweenInfo.new(seconds or 0.06), { Volume = 0 })
			tween.Completed:Connect(function() voice:Stop() end)
			tween:Play()
		end
	end
	return true
end

-- Ownership is attached to an existing pooled voice, never to a new Sound.
-- A later ordinary or owned play replaces the tag before starting that voice.
function Audio:stopOwner(owner)
 self:setDisplayDuck(owner,false)
	local stopped=0
	for voice,token in pairs(self.voiceOwners or {})do
		if token==owner then voice:Stop();self.voiceOwners[voice]=nil;stopped+=1 end
	end
	return stopped
end
-- One bounded recovery connection for all reveal owners. Every refresh still
-- takes the minimum of surviving boot/round/reveal gains and current settings.
function Audio:stepDisplayDucks(dt)
 local recovering=false
 for owner,entry in pairs(self.displayDucks or {})do
  if not entry.active then
   entry.elapsed=math.min(.6,entry.elapsed+math.clamp(dt or 0,0,.25))
   local gain=entry.from+(1-entry.from)*entry.elapsed/.6
   if entry.elapsed>=.6 then self.ducks[entry]=nil;self.displayDucks[owner]=nil
   else self.ducks[entry]=gain;recovering=true end
  end
 end
 self:refreshLoops()
 if not recovering and self.displayRecovery then self.displayRecovery:Disconnect();self.displayRecovery=nil end
end
function Audio:setDisplayDuck(owner,active)
 if self.destroyed or owner==nil then return end
 self.displayDucks=self.displayDucks or {};self.ducks=self.ducks or {}
 local entry=self.displayDucks[owner]
 if active then
  if entry and entry.active then return end
  entry=entry or {};entry.active=true;entry.elapsed=0
  self.displayDucks[owner]=entry;self.ducks[entry]=10^(-6/20);self:refreshLoops()
 else
  if not entry or not entry.active then return end
  entry.active=false;entry.elapsed=0;entry.from=self.ducks[entry]or 10^(-6/20)
  if not self.manualDisplayDucks and not self.displayRecovery then
   self.displayRecovery=RunService.Heartbeat:Connect(function(dt)self:stepDisplayDucks(dt)end)
  end
 end
end
function Audio:clearDisplayDucks()
 for _,entry in pairs(self.displayDucks or {})do self.ducks[entry]=nil end
 self.displayDucks=nil
 if self.displayRecovery then self.displayRecovery:Disconnect();self.displayRecovery=nil end
end

-- Results flourish (QA 2026-11-13): when the count-up finishes on its own, its
-- voices keep playing to their natural end; the owner only lets go of them.
function Audio:releaseOwner(owner)
	local released = 0
	for voice, token in pairs(self.voiceOwners or {}) do
		if token == owner then self.voiceOwners[voice] = nil; released += 1 end
	end
	return released
end
-- An interrupted count-up (skip, Replay, the results closing) fades its voices over
-- `seconds` instead of cutting them. A voice replayed meanwhile is left alone.
function Audio:fadeOwner(owner, seconds)
	local faded = 0
	self.fades = self.fades or {}
	for voice, token in pairs(self.voiceOwners or {}) do
		if token == owner then
			self.voiceOwners[voice] = nil
			if voice.IsPlaying then
				local old = self.fades[voice]
				if old then old:Cancel() end
				local tween = TweenService:Create(voice, TweenInfo.new(seconds or 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Volume = 0 })
				self.fades[voice] = tween
				tween.Completed:Connect(function(state)
					if state == Enum.PlaybackState.Completed and self.fades and self.fades[voice] == tween then
						self.fades[voice] = nil
						voice:Stop()
					end
				end)
				tween:Play()
				faded += 1
			end
		end
	end
	return faded
end

function Audio:stopField()
	if self.destroyed then return end
	for _,name in ipairs(fieldCues)do
		for _,voice in ipairs(self.voices[name]or {})do voice:Stop()end
	end
end
function Audio:petSpeechBusy(exceptOwner)
 for _,name in ipairs({"pet","puddle","wick","orbit","hatch","hatch_rise"})do
  for _,voice in ipairs(self.voices[name]or {})do
   if voice.IsPlaying and(not self.voiceOwners or self.voiceOwners[voice]~=exceptOwner)then return true end
  end
 end
 return false
end

-- Only the accepted action owner calls this. The same token may cross widgets,
-- but never hover/layout/server-ack handlers. Muted actions are consumed too.
function Audio:ui(kind,token)
	if self.destroyed then return false end
	-- QA v775 note 10: equip is a soft rising pop with a bright tick landing on it (the
	-- thing snaps into place); unequip is a lower, softer card flip. Both reuse loaded cues
	-- ({cue, pitch, volume}); without their cue they fall back to the menu click, repitched.
	local variants={confirm={1.06,.65},tab={1.12,.52},back={.84,.35},
		equip={1.3,.6,cue={"egg_select",1,.62},tail={"goal_tick",1.26,.3,.07}},
		unequip={.72,.4,cue={"row_flip",.84,.55}}}
	local variant=variants[kind]
	local validToken=(type(token)=="string"and #token>0 and #token<=128)
		or(type(token)=="number"and token==token and token%1==0 and token>=0 and token<math.huge)
	if not variant or not validToken then return false end
	self.uiTokens,self.uiRing=self.uiTokens or {},self.uiRing or {}
	if self.uiTokens[token]then return false end
	self.uiCursor=(self.uiCursor or 0)%64+1
	local old=self.uiRing[self.uiCursor];if old~=nil then self.uiTokens[old]=nil end
	self.uiRing[self.uiCursor],self.uiTokens[token]=token,true
	if self.deviceActive==false or self.group.Volume==0 or not self.voices.menu then return false end
	-- Drop unavailable cues now; never replay them when preload later finishes.
	if self.voices.menu[1].IsLoaded==false then return false end
	local own=variant.cue
	if own and self.voices[own[1]]and self:play(own[1],own[2],own[3])then
		local tail=variant.tail
		if tail and self.voices[tail[1]]then
			local schedule=self.schedule or task.delay
			schedule(tail[4],function()if not self.destroyed then self:play(tail[1],tail[2],tail[3])end end)
		end
		return true
	end
	self:play("menu",variant[1]*Audio.MenuLift(),variant[2])
	return true
end

-- G1 (QA 2026-11-16): every chain step climbs one note of a major scale, up to an
-- octave at chain 8 (was 0 / +3 / +5 and flat from chain 3). Same cues, pitched.
Audio.ChainSemitones=table.freeze({0,2,4,5,7,9,11,12})
function Audio:mergePitch(chain,id)
	chain=if type(chain)=="number"and chain==chain and chain<math.huge then math.max(1,math.floor(chain))else 1
	id=if type(id)=="number"and id==id and math.abs(id)<math.huge then math.floor(id)else 0
	local semitones=Audio.ChainSemitones[math.min(chain,#Audio.ChainSemitones)]
	return 2^(semitones/12)*(1+(id%5)*.0025)
end
-- G1: the chain accent gets louder with the chain (0.30 at chain 2, 0.50 from chain 7).
function Audio.chainAccentVolume(chain)
	chain=if type(chain)=="number"and chain==chain then chain else 1
	return math.clamp(.30+.04*(chain-2),.30,.50)
end

-- Deck juice: one merge layer (AeroJuice.mergeLayers). A cue with no voice of its own (an empty AeroIds slot) plays
-- its stand-in; false when neither can play.
function Audio:playLayer(cue,speed,gain)
	if self.voices[cue] then return self:play(cue,speed,gain)end
	-- Deck feel 2: the crunch and thunk stand-ins by full name; a take over 0.15 s becomes a first crack at 1.4.
	local Feel2=require(script.Parent.DeckFeel2)
	if Feel2.StandIns[cue] then
		local first=Feel2.StandIns[cue][1]
		local voices=self.voices[first]
		local length=0
		if voices and voices[1] then pcall(function()length=voices[1].TimeLength end)end
		self.crunchSwap=(self.crunchSwap or 0)%3+1
		local standCue,standSpeed,standGain=Feel2.standIn(cue,length,self.crunchSwap)
		if standCue and self.voices[standCue] then return self:play(standCue,(speed or 1)*standSpeed,(gain or .5)*standGain)end
		return false
	end
	local stand=Audio.AeroStandIns[string.gsub(cue,"_[abc]$","")]
	if stand and self.voices[stand[1]] then return self:play(stand[1],(speed or 1)*stand[2],(gain or .5)*stand[3])end
	return false
end
-- Deck juice P5: the menu click a lift higher on release (AeroUI sets it; 1 = today).
Audio.MenuLift=function()return 1 end

function Audio:setVolume(volume)
	if self.destroyed then return end
	self.master = volume
	self.group.Volume = volume
	if volume == 0 then
		self:stop()
		self:silencePurr()
	end
	self:refreshLoops()
end

function Audio:cancelBoot()
	self.bootEpoch=(self.bootEpoch or 0)+1
	if self.bootVoice then self.bootVoice:Stop();self.bootVoice:Destroy();self.bootVoice=nil end
	if self.ducks then
		self.ducks.boot = nil
		if self.duckEpochs then self.duckEpochs.boot = (self.duckEpochs.boot or 0) + 1 end
		self:refreshLoops()
	end
end
function Audio:boot(owns)
	if self.destroyed or self.deviceActive==false then return end
	self:cancelBoot()
	local token=self.bootEpoch
	local source=self.voices.charge and self.voices.charge[1]
	if not source or source.IsLoaded==false or (owns and not owns()) then return end
	local voice=source:Clone()
	voice.Name,voice.Volume,voice.Parent="EggDrop_Boot",.20,SoundService
	self.bootVoice=voice
	self:duck("boot", 0.65, 0.22)
	local schedule=self.schedule or task.delay
	for index,pitch in ipairs({.88,1.10,1.32}) do
		schedule((index-1)*.09,function()
			if not self.destroyed and self.deviceActive~=false and voice.IsLoaded~=false
				and self.bootEpoch==token and self.group.Parent and (not owns or owns()) and self.group.Volume>0 then
				voice.PlaybackSpeed,voice.TimePosition=pitch,0
				voice:Play()
			end
		end)
	end
end
function Audio:stop()
	if self.destroyed then return end
	self:cancelBoot()
 self:clearDisplayDucks()
	self:setPurr(false)
	if self.ducks then
		self.ducks.hatch = nil
		if self.duckEpochs then self.duckEpochs.hatch = (self.duckEpochs.hatch or 0) + 1 end
		self:refreshLoops()
	end
	for _, voices in pairs(self.voices) do
		for _, voice in ipairs(voices) do
			voice:Stop()
		end
	end
	self.voiceOwners=nil
end

function Audio:destroy()
	if self.destroyed then return end
	self.destroyed = true
 self:clearDisplayDucks()
	self.voiceOwners=nil
	self.uiTokens,self.uiRing=nil,nil
	self:cancelBoot()
	for _, connection in ipairs(self.connections or {}) do connection:Disconnect() end
	if self.garden2 then
		for _, voice in ipairs({ self.garden2.day, self.garden2.night }) do voice:Stop(); voice:Destroy() end
		self.garden2 = nil
	end
	for _, loop in ipairs({self.music, self.purr}) do
		if loop.tween then loop.tween:Cancel() end
		loop.voice:Stop(); loop.voice:Destroy(); loop.group:Destroy()
	end
	for _, voices in pairs(self.voices) do for _, voice in ipairs(voices) do voice:Stop(); voice:Destroy() end end
	self.group:Destroy()
end

return Audio
